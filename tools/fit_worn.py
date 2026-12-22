#!/usr/bin/env python3
"""Makes the belts, sashes, straps and trim on the sculpted heroes lie on the body and move with it.

They were modelled as round tubes standing off the waist, bound to the hips alone. From the
game's camera that read as a tyre, and when a stance leaned the body moved away inside a hoop
that stayed put. For each piece listed in PIECES, in place in assets/heroes/<class>.glb, this:

  1. flattens a belt's tube into a band (same height, about a third as thick);
  2. wraps the piece onto the body: every vertex moves toward the nearest point of the
     clothes or skin under it until the piece's inner face sits GAP off that surface;
  3. brings a belt or sash that sits inside the clothes out onto them (a tunic bloused over
     its belt showed the belt in pieces), and seats a fur collar on the garment where it was
     sculpted sunk under it;
  4. gives every vertex the skin weights of the body under it, so the piece bends with what
     it lies on. Small things that ride on something else (RIDERS: buckles on belts, gold
     trim on tabards) get step 4 only, from whatever they touch;
  5. on every class, takes the hips and legs out of the weights of anything on the upper
     chest or above (collars and tabard tops the rig's falloff left tied to the seat).

    python3 tools/fit_worn.py            # every piece listed
    python3 tools/fit_worn.py archer     # one class
    python3 tools/fit_worn.py --dry-run  # say what it would do, write nothing

Safe to run twice: a band is not thinned again, and a piece already on the body or already
brought out onto the clothes does not move. Riders are bound afresh every run to whatever
they touch at the time, so name the classes whose sculpt changed rather than running it over
models tools/fit_layers.py has already been through.
Rerun it after a sculpt is rebuilt, then `godot --headless --path . --import`, then
tools/check_clipping.py, whose "worn" lines are the test for this.
Needs: numpy, scipy
"""
import json
import os
import struct
import sys

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
DIR = os.path.join(HERE, "..", "assets", "heroes")
CM = 0.00455
# class, material, vertices in the piece (to tell it from boots and pouches of the same leather)
PIECES = [("fighter", "leather-#2a1a10", 400), ("fighter", "leather-#2a1a10", 341),
          ("brigand", "leather-#2a1a10", 400),
          ("pirate", "sash", 400), ("pirate", "leather-#20140c", 400),
          ("myrmidon", "sash", 341), ("myrmidon", "leather-#2a1a10", 204),
          ("archer", "leather-#2a1a10", 208), ("thief", "leather-#2a1a10", 156),
          ("shaman", "leather-#2a1a10", 219),
          # fur collars sculpted as a roll standing on the shoulders: they read as a brown ring
          ("fighter", "fur-#4a3a2c", 553), ("brigand", "fur-#3a2e24", 637), ("shaman", "fur-#4a3e30", 536)]
# class, material, lowest and highest centimetre up the figure: every small piece of that
# material in that band rides on something (a buckle on a belt, gold trim on a tabard) and
# takes the weights of whatever it touches, without being reshaped
RIDERS = [("pirate", "metal-#a8823a-0.3", 90, 115), ("fighter", "metal-#a8823a-0.3", 95, 115),
          ("brigand", "metal-#a8823a-0.3", 105, 125), ("archer", "metal-#a8823a-0.3", 95, 112),
          ("archer", "leather-#3a2418", 90, 150), ("thief", "metal-#4a4c52-0.5", 90, 105),
          ("shaman", "plain-#d8d0bc-0.6-0.0-0.0", 95, 105),
          ("cavalier", "metal-#a8823a-0.3", 186, 230), ("pegasus_knight", "metal-#a8823a-0.3", 173, 213),
          ("wyvern_rider", "metal-#a8823a-0.3", 181, 221),
          # the knight's hem trim was bound to one thigh and swung out with that leg
          ("knight", "metal-#a8823a-0.3", 80, 150), ("knight", "metal-#d8dde4-0.22", 85, 110),
          # the steel bar of the cross on his tabard stayed with the chest while the cloth swung
          ("knight", "metal-#d8dde4-0.22", 115, 150),
          # the mail collar of a helm lies on the shoulders, not the head
          ("cavalier", "mail-#6a6c70", 240, 250),
          ("pegasus_knight", "mail-#6a6c70", 222, 232), ("wyvern_rider", "mail-#6a6c70", 231, 241)]
# class, material: every small piece of it on an arm is a band on bare skin (an armlet, a
# bangle) and takes the weights of the skin under it; bound to one bone it sank into the arm
# wherever the skin bent with the shoulder or the elbow
BANDS = [("dancer", "metal-#a8823a-0.3")]
ARM = ("uarm_l", "uarm_r", "farm_l", "farm_r")
RIDER_MAX = 1100   # a rider has at most this many vertices
TRUNK = ("hips", "torso", "thigh_l", "thigh_r")   # bones a piece may take weights from
BODY_MIN = 1500   # a connected part with at least this many vertices is body or garment
KEEP = 0.35       # how much of a tube's radial thickness stays
THIN = 0.09       # radial thickness over outer radius below which a belt counts as a band
SUNK = 4.0 * CM   # a collar is never brought further out of the garment than this
PART = 0.4        # with more of a piece than this sunk inside the clothes, it is brought out
SETTLED = 0.5 * CM  # a piece standing no further than this past GAP off the clothes is in place
CLEAR = 2.5 * CM  # clothes further than this outside a belt hang clear of it
GAP = 0.4 * CM    # how far off the body a piece's inner face sits
NEAR = 2.5 * CM   # vertices this close together share one inner face
BINS = 36         # angle steps round the waist for measuring a belt's thickness
CHEST = 25 * CM   # from this far under the head and up, a vertex cannot follow the hips or a leg
WAIST = 25 * CM   # and from this much further down, a shin
LOWER = ("hips", "thigh_l", "thigh_r", "shin_l", "shin_r")
KINDS = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}


def span(j, bin0, index):
    acc = j["accessors"][index]
    bv = j["bufferViews"][acc["bufferView"]]
    assert not bv.get("byteStride"), "tightly packed attributes expected"
    return bin0 + bv.get("byteOffset", 0) + acc.get("byteOffset", 0), np.dtype(KINDS[acc["componentType"]]), acc["count"]


def read(j, d, bin0, index, width):
    off, dt, count = span(j, bin0, index)
    return off, dt, np.frombuffer(bytes(d[off:off + count * width * dt.itemsize]), dt).reshape(-1, width).copy()


def thin(v, sel, label):
    """Flattens a tube lying flat round the waist into a band. Leaves anything else alone."""
    lo, hi = v[sel].min(0), v[sel].max(0)
    ctr, half = (lo + hi) / 2, (hi - lo) / 2
    if half[1] > 0.5 * min(half[0], half[2]):
        return                  # a strap across the chest, not a ring lying flat
    u, w = (v[sel, 0] - ctr[0]) / half[0], (v[sel, 2] - ctr[2]) / half[2]
    rho = np.hypot(u, w)
    # Thickness by angle, so a belt already wrapped onto an uneven waist still measures true.
    bn = np.floor((np.arctan2(w, u) + np.pi) / (2 * np.pi) * BINS).astype(int) % BINS
    ratio = [1.0 - rho[bn == k].min() / rho[bn == k].max() for k in range(BINS) if (bn == k).any()]
    if np.median(ratio) < THIN:
        return
    inner = rho.min()
    new = inner + (rho - inner) * KEEP
    v[sel, 0] = ctr[0] + u / rho * new * half[0]
    v[sel, 2] = ctr[2] + w / rho * new * half[2]
    print("%s: %.1f cm thick tube flattened to %.1f cm"
          % (label, (1 - inner) * min(half[0], half[2]) / CM, (1 - inner) * KEEP * min(half[0], half[2]) / CM))


def outermost(body, ctr, which=False):
    """The body points nothing else covers, seen from the axis through ctr: a belt goes over
    the mail and the jerkin, not onto the skin under them."""
    r = np.hypot(body[:, 0] - ctr[0], body[:, 2] - ctr[2])
    a = np.floor((np.arctan2(body[:, 2] - ctr[2], body[:, 0] - ctr[0]) + np.pi) / (2 * np.pi) * 48).astype(np.int64) % 48
    y = np.floor(body[:, 1] / (0.6 * CM)).astype(np.int64)
    key = (y - y.min()) * 48 + a
    top = np.zeros(key.max() + 1)
    np.maximum.at(top, key, r)
    keep = r >= top[key] - 0.6 * CM
    return keep if which else body[keep]


def wrap(v, sel, body):
    """Moves the piece v[sel] onto the body's surface points. Returns the largest move."""
    tree = cKDTree(body)
    most = 0.0
    for _ in range(3):
        p = v[sel]
        dist, idx = tree.query(p)
        toward = (body[idx] - p) / np.maximum(dist, 1e-9)[:, None]
        # A vertex on the outer face keeps its place in the piece: it moves as far as the
        # inner face next to it has to, not all the way down to the body.
        local = cKDTree(p).query_ball_point(p, NEAR)
        inner = np.array([dist[k].min() for k in local])
        move = np.maximum(inner - GAP, 0.0)
        move = np.array([move[k].mean() for k in local])
        move[move < 0.15 * CM] = 0.0        # already on the body: do not creep on every run
        v[sel] = p + toward * move[:, None]
        most = max(most, float(move.max()))
    return most


def seat(v, sel, cover, facing, measure=False):
    """Brings the parts of a collar that were sculpted sunk under the garment out onto it:
    each stretch of the piece (what lies within NEAR) moves along the garment's own normal
    until its deepest vertex sits GAP outside the surface. A fur collar ran under the mail at
    the neck and through the jerkin at the shoulders, so the two showed through each other in
    scraps. Whole stretches move, never single vertices, so the piece keeps its shape.
    Returns the largest move; with measure, moves nothing and returns how far off the garment
    the piece's stretches stand, in the middle, and the share of them sunk into it."""
    tree = cKDTree(cover)
    total = np.zeros(len(sel))
    for _ in range(3):
        p = v[sel]
        dist, idx = tree.query(p)
        height = ((p - cover[idx]) * facing[idx]).sum(1)
        height[dist > SUNK] = SUNK          # nowhere near the garment: nothing to say here
        local = cKDTree(p).query_ball_point(p, NEAR)
        if measure:
            low = np.array([height[k].min() for k in local])
            return float(np.median(low)), float((low < GAP - SETTLED).mean())
        move = np.array([GAP - height[k].min() for k in local]).clip(0.0)
        move = np.array([move[k].mean() for k in local])
        move[move < 0.15 * CM] = 0.0
        move = np.minimum(move, SUNK - total)
        way = np.array([facing[idx[k]].mean(0) for k in local])
        way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
        v[sel] = p + way * move[:, None]
        total += move
    return float(total.max())


def lift(v, sel, body, measure=False):
    """Brings a belt that sits inside the clothes out onto them: wherever the garment at a
    belt vertex's own height and side reaches further out from the belt's axis than GAP
    inside the belt, that stretch of the belt moves out by the shortfall. A tunic bloused over
    its belt showed the belt in pieces. Returns the largest move; with measure, moves nothing
    and returns how far outside the garment the belt's inner face stands, in the middle, and
    the share of the belt sunk inside it."""
    ctr = (v[sel].min(0) + v[sel].max(0)) / 2

    def polar(p):
        r = np.hypot(p[:, 0] - ctr[0], p[:, 2] - ctr[2])
        a = np.floor((np.arctan2(p[:, 2] - ctr[2], p[:, 0] - ctr[0]) + np.pi) / (2 * np.pi) * 48).astype(np.int64) % 48
        return r, a, np.floor(p[:, 1] / (0.6 * CM)).astype(np.int64)

    p = v[sel].copy()
    near = body[(body[:, 1] > p[:, 1].min() - CM) & (body[:, 1] < p[:, 1].max() + CM)]
    if not len(near):
        return (np.inf, 0.0) if measure else 0.0
    br, ba, by = polar(near)
    r, a, y = polar(p)
    # A cloak hanging clear behind is not what the belt is worn on: only what lies within
    # CLEAR of the belt's own outside counts.
    rim = np.zeros(48)
    np.maximum.at(rim, a, r)
    rim[rim == 0] = r.max()
    keep = br <= rim[ba] + CLEAR
    br, ba, by = br[keep], ba[keep], by[keep]
    if not len(br):
        return (np.inf, 0.0) if measure else 0.0
    # Round the belt in 48 stretches: how far out the garment reaches at the belt's own heights
    # there (the middle of what it finds, so a skirt flaring under the belt does not turn the
    # belt into a hoop), against the belt's inner face in that stretch.
    y0 = min(by.min(), y.min())
    top = np.zeros((max(by.max(), y.max()) - y0 + 1, 48))
    np.maximum.at(top, (by - y0, ba), br)
    need = np.zeros(48)
    stand = []
    for k in np.unique(a):
        mine = a == k
        over = top[y[mine].min() - y0:y[mine].max() - y0 + 1, k]
        over = over[over > 0]
        if len(over):
            stand.append(r[mine].min() - np.median(over))
            need[k] = max(GAP - stand[-1], 0.0)
    if measure:
        return (float(np.median(stand)), float((np.array(stand) < GAP - SETTLED).mean())) if stand else (np.inf, 0.0)
    need = (np.roll(need, 1) + 2 * need + np.roll(need, -1)) / 4
    move = need[a]
    move[move < 0.3 * CM] = 0.0
    move = np.minimum(move, 4.0 * CM)
    out = np.column_stack([p[:, 0] - ctr[0], np.zeros(len(p)), p[:, 2] - ctr[2]]) / np.maximum(r, 1e-9)[:, None]
    v[sel] = p + out * move[:, None]
    return float(move.max())


def process(cls, dry):
    path = os.path.join(DIR, cls + ".glb")
    d = bytearray(open(path, "rb").read())
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    bin0 = 20 + n + 8
    prims = j["meshes"][0]["primitives"]
    names = [j["nodes"][x]["name"] for x in j["skins"][0]["joints"]]
    mats = np.array([j["materials"][p["material"]]["name"] for p in prims])

    # The whole mesh as one list: positions, dense weights, faces, and where each vertex came from.
    pos, nrm, dense, faces, src, offs = [], [], [], [], [], []
    base = 0
    for k, p in enumerate(prims):
        off, _, v = read(j, d, bin0, p["attributes"]["POSITION"], 3)
        _, _, jt = read(j, d, bin0, p["attributes"]["JOINTS_0"], 4)
        _, wdt, wt = read(j, d, bin0, p["attributes"]["WEIGHTS_0"], 4)
        w = wt.astype(np.float64) / (1.0 if wdt.kind == "f" else np.iinfo(wdt).max)
        dn = np.zeros((len(v), len(names)))
        np.add.at(dn, (np.repeat(np.arange(len(v)), 4), jt.ravel().astype(np.int64)), w.ravel())
        pos.append(v.astype(np.float64))
        nrm.append(read(j, d, bin0, p["attributes"]["NORMAL"], 3)[2].astype(np.float64))
        dense.append(dn / np.maximum(dn.sum(1, keepdims=True), 1e-9))
        faces.append(read(j, d, bin0, p["indices"], 1)[2].reshape(-1, 3).astype(np.int64) + base)
        src.append(np.full(len(v), k))
        offs.append(off)
        base += len(v)
    pos, dense, faces, src = np.vstack(pos), np.vstack(dense), np.vstack(faces), np.concatenate(src)
    nrm = np.vstack(nrm)

    _, inv = np.unique(np.round(pos / 1e-5).astype(np.int64), axis=0, return_inverse=True)
    inv = inv.ravel()
    g = inv[faces]
    m = coo_matrix((np.ones(len(g) * 3), (np.r_[g[:, 0], g[:, 1], g[:, 2]], np.r_[g[:, 1], g[:, 2], g[:, 0]])),
                   shape=(inv.max() + 1,) * 2)
    lab = connected_components(m, directed=False)[1][inv]
    size = np.bincount(lab)[lab]
    trunk = np.isin(dense.argmax(1), [names.index(b) for b in TRUNK])

    stray = np.zeros(len(pos), bool)
    # Strays first: nothing on the upper chest or above follows the hips or a leg.
    line = json.load(open(os.path.join(DIR, "fit.json")))[cls]["bones"]["head"][0][1] - CHEST
    low = [names.index(b) for b in LOWER if b in names]
    to = names.index("torso")
    high = np.flatnonzero((pos[:, 1] > line) & (dense[:, low].sum(1) > 0.02) & (dense[:, to] + dense[:, low].sum(1) > 0.5))
    if len(high):
        dense[high, to] += dense[high][:, low].sum(1)
        dense[np.ix_(high, low)] = 0.0
        stray[high] = True
    # ...and nothing above the waist follows a shin (the knight's tabard did, at the chest).
    shins = [names.index(b) for b in ("shin_l", "shin_r") if b in names]
    mid = np.flatnonzero((pos[:, 1] > line - WAIST) & (dense[:, shins].sum(1) > 0.02))
    if len(mid):
        dense[mid, to] += dense[mid][:, shins].sum(1)
        dense[np.ix_(mid, shins)] = 0.0
        stray[mid] = True
        print("%s: %d vertices above the waist let go of the shins (%s)" % (cls, len(mid), ", ".join(sorted(set(mats[src[mid]])))))
        print("%s: %d vertices above the chest let go of the hips and legs (%s)"
              % (cls, len(high), ", ".join(sorted(set(mats[src[high]])))))

    todo = []       # label, vertex indices
    for _, mat, count in [x for x in PIECES if x[0] == cls]:
        found = np.unique(lab[(size == count) & (mats[src] == mat) & trunk])
        if not len(found):
            print("%s %s: no piece of %d vertices found" % (cls, mat, count))
        todo += [("%s %s" % (cls, mat), np.flatnonzero(lab == c)) for c in found]
    taken = np.zeros(len(pos), bool)
    for _, sel in todo:
        taken[sel] = True
    body = trunk & (size >= BODY_MIN) & ~taken
    # The body's surface as points: its vertices and the middle of every face.
    bf = faces[body[faces].all(1)]
    surf = np.vstack([pos[body], pos[bf].mean(1)])
    facing = np.vstack([nrm[body], nrm[bf].mean(1)])
    facing /= np.maximum(np.linalg.norm(facing, axis=1, keepdims=True), 1e-9)
    wtree = cKDTree(pos[body])
    bdense = dense[body]

    def bind(label, sel, tree, weights):
        # Weights from what lies under it, blended over the nearest few so the piece does not crease.
        dist, idx = tree.query(pos[sel], k=min(8, len(weights)))
        near = 1.0 / (dist + 1e-4)
        blend = (weights[idx] * near[:, :, None]).sum(1)
        blend /= blend.sum(1, keepdims=True)
        changed = int((np.abs(blend - dense[sel]).max(1) > 0.02).sum())
        dense[sel] = blend
        print("%s (%d vertices): %d given the weights of what they lie on" % (label, len(sel), changed))

    for label, sel in todo:
        top = outermost(surf, (pos[sel].min(0) + pos[sel].max(0)) / 2, True)
        cover = surf[top]
        belt = pos[sel, 1].max() < line     # a belt or a sash, not a collar or a baldric
        fur = label.split()[1].startswith("fur")
        # Settled by an earlier run: lying on the body, or already brought out onto the clothes.
        stands, sunk = lift(pos, sel, surf, True) if belt else seat(pos, sel, cover, facing[top], True) if fur else (np.inf, 0.0)
        if np.percentile(cKDTree(cover).query(pos[sel])[0], 25) < GAP + 0.3 * CM or stands < GAP + SETTLED:
            print("%s (%d vertices): already lies on the body" % (label, len(sel)))
        else:
            thin(pos, sel, label)
            moved = wrap(pos, sel, cover)
            print("%s (%d vertices): wrapped onto the body, moved by up to %.1f cm" % (label, len(sel), moved / CM))
        raised = 0.0
        if sunk > PART:
            # A belt settles over a few passes: each stretch gives a little to its neighbours.
            raised = sum(lift(pos, sel, surf) for _ in range(3)) if belt else seat(pos, sel, cover, facing[top])
        if raised > 0:
            print("%s (%d vertices): brought out onto the clothes, by up to %.1f cm" % (label, len(sel), raised / CM))
        bind(label, sel, wtree, bdense)

    # Riders last, so a buckle takes the weights its belt has just been given.
    loose = ~np.isin(dense.argmax(1), [names.index(b) for b in TRUNK + ("head", "shin_l", "shin_r")])
    # A rider takes its weights from the body, the garments and the belts, never from another
    # rider, so the order they are met in does not matter and a second run changes nothing.
    riding = np.isin(mats[src], [x[1] for x in RIDERS if x[0] == cls]) & (size <= RIDER_MAX) & ~taken
    for _, mat, lo, hi in [x for x in RIDERS if x[0] == cls]:
        for c in np.unique(lab[(mats[src] == mat) & (size <= RIDER_MAX) & ~taken]):
            sel = np.flatnonzero(lab == c)
            if pos[sel, 1].min() < lo * CM or pos[sel, 1].max() > hi * CM or loose[sel].mean() > 0.2:
                continue
            rest = np.flatnonzero(~loose & ~riding)
            bind("%s %s" % (cls, mat), sel, cKDTree(pos[rest]), dense[rest])
            taken[sel] = True

    on_arm = np.isin(dense.argmax(1), [names.index(b) for b in ARM])
    bare = np.flatnonzero(np.char.startswith(mats[src], "skin"))
    for _, mat in [x for x in BANDS if x[0] == cls]:
        for c in np.unique(lab[(mats[src] == mat) & (size <= RIDER_MAX) & on_arm]):
            sel = np.flatnonzero(lab == c)
            bind("%s %s band" % (cls, mat), sel, cKDTree(pos[bare]), dense[bare])
            taken[sel] = True

    if dry:
        return
    for k, p in enumerate(prims):
        mine = np.flatnonzero(src == k)
        rows = np.flatnonzero(taken[mine] | stray[mine])
        if not len(rows):
            continue
        d[offs[k]:offs[k] + len(mine) * 12] = pos[mine].astype("<f4").tobytes()
        joff, jdt, jt = read(j, d, bin0, p["attributes"]["JOINTS_0"], 4)
        woff, wdt, wt = read(j, d, bin0, p["attributes"]["WEIGHTS_0"], 4)
        dn = dense[mine[rows]]
        top = np.argsort(-dn, axis=1)[:, :4]
        tw = np.take_along_axis(dn, top, 1)
        tw /= tw.sum(1, keepdims=True)
        jt[rows] = np.where(tw > 0, top, 0).astype(jdt)
        wt[rows] = tw.astype(wdt) if wdt.kind == "f" else np.round(tw * np.iinfo(wdt).max).astype(wdt)
        d[joff:joff + jt.size * jdt.itemsize] = jt.tobytes()
        d[woff:woff + wt.size * wdt.itemsize] = wt.tobytes()
    open(path, "wb").write(bytes(d))


def main():
    asked = [a for a in sys.argv[1:] if not a.startswith("--")]
    for cls in asked or sorted(x[:-4] for x in os.listdir(DIR) if x.endswith(".glb")):
        process(cls, "--dry-run" in sys.argv)


if __name__ == "__main__":
    main()
