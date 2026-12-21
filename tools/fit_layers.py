#!/usr/bin/env python3
"""Tucks each layer of a sculpted hero's clothing under the layer worn over it.

The sculpts wear their clothes as separate shells laid one on another: skin, mail, a jerkin,
a cloak. Where two shells lie closer than a finger they were modelled through each other, so
the under layer showed on the outside in blotches, and wherever the two were bound to the
bones a little differently the under layer broke through as the hero moved. In place, in
assets/heroes/<class>.glb, this:

  1. pairs every vertex with the nearest point of another piece's surface straight in front
     of or behind it, facing the same way within REACH, and settles for each two pieces which is worn over the other: skin is under
     everything, otherwise the one in front at most of the places they share (layers, ranking);
  2. moves every under-layer vertex back along its normal until it lies MARGIN behind the
     layer over it, and deeper (up to DEEP more) the further it is from the edge of what
     covers it, so there is room before it can show (tuck);
  3. puts the inside sheet of a cape back behind its outside sheet where the two were
     modelled through each other (linings).

    python3 tools/fit_layers.py [class ...]   # every class by default
    python3 tools/fit_layers.py --dry-run     # say what it would do, write nothing
    python3 tools/fit_layers.py --linings     # step 3 alone: safe on a model already fitted

Nothing is removed and no surface is opened, so tools/check_clipping.py still measures against
whole bodies; its "layers" line is the test for this. Run it three times on a fresh sculpt: a
vertex moves at most MOST a run, and each run moves fewer (thousands, then hundreds). It does
not settle to nothing, so do not run it again on a model that is already fitted. It goes
after tools/fit_worn.py, and `godot --headless --path . --import` after it.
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
REACH = 3.0 * CM      # how far apart two layers may lie and still be one over the other
MARGIN = 0.35 * CM    # an under layer lies at least this far behind the layer over it
DEEP = 1.2 * CM       # and this much deeper again well inside what covers it
EDGE = 3.0 * CM       # "well inside": this far from the nearest uncovered part of the piece
PROUD = 2.5 * CM     # an under layer further out of its cover than this is left alone
MOST = 3.5 * CM       # no vertex moves further than this
BESIDE = 0.35 * CM   # a spot counts as straight in front when it is no further than this to the side
FAR = 8.0 * CM       # how far out a covering piece is looked for when settling which is the outer one
FEW = 20              # two pieces that share fewer places than this are left alone
EVEN = 0.15           # a vote within this of half and half goes to the smaller piece
GRAIN = 0.4 * CM     # a covering surface is sampled this finely
STEP = 0.2 * CM      # and looked for this often along the normal
SHELL = 1.5 * CM     # the two sheets of a cape lie no further apart than this
LINING = 0.15 * CM   # an inside sheet lies at least this far behind its outside sheet
ALIGNED = 0.8         # cosine between two normals that face the same way: layers lie flat on each other
# Things that are not layers of clothing: hair and feathers hang free, the features of a face
# are slivers laid on it by design, and the mount, the wings and what is held are not worn.
FREE = ("hair", "feather", "browhair", "lash", "eye", "iris", "pupil", "lip", "membrane", "beard")
APART = ("weapon", "weapon_l", "wing_l", "wing_r", "mount", "mleg0", "mleg1", "mleg2", "mleg3")
KINDS = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}


def read(j, d, bin0, index, width):
    acc = j["accessors"][index]
    bv = j["bufferViews"][acc["bufferView"]]
    assert not bv.get("byteStride"), "tightly packed attributes expected"
    off = bin0 + bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    dt = np.dtype(KINDS[acc["componentType"]])
    return off, dt, np.frombuffer(bytes(d[off:off + acc["count"] * width * dt.itemsize]), dt).reshape(-1, width).copy()


def layers(pos, nrm, lab, worn, faces, mats, over=None, reach=None):
    """For each worn vertex that lies under or over another piece, the spot of that piece
    straight in front of or behind it: a point of its surface (sampled every GRAIN, so a
    coarse mantle or a bare arm counts all over and not only at its corners), facing the same
    way, within REACH along the normal. Returns the vertices, the three corners and weights
    their partner spots ride on, how far in front those lie (negative: behind), and which
    vertices belong to the under layer of the two."""
    idx = np.flatnonzero(worn)
    ff = faces[worn[faces].all(1)]
    tri = pos[ff]
    cr = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    area = 0.5 * np.linalg.norm(cr, axis=1)
    fn = cr / np.maximum(2.0 * area[:, None], 1e-12)
    flip = (fn * nrm[ff].mean(1)).sum(1) < 0
    fn[flip] *= -1
    count = np.clip(np.ceil(area / (GRAIN * GRAIN)).astype(int), 1, 400)
    fi = np.repeat(np.arange(len(ff)), count)
    rng = np.random.default_rng(1)
    r1, r2 = np.sqrt(rng.random(len(fi))), rng.random(len(fi))
    bary = np.stack([1 - r1, r1 * (1 - r2), r1 * r2], 1)
    bary[np.r_[0, np.cumsum(count)[:-1]]] = 1.0 / 3.0          # every face keeps its middle
    corners = np.vstack([np.repeat(idx[:, None], 3, 1), ff[fi]])
    weight = np.vstack([np.full((len(idx), 3), 1.0 / 3.0), bary])
    spot = (pos[corners] * weight[:, :, None]).sum(1)
    snrm = np.vstack([nrm[idx], fn[fi]])
    slab = np.r_[lab[idx], lab[ff[fi, 0]]]
    # Walk out and back along each vertex's normal, nearest first, and take the first place
    # where another piece's surface is.
    steps = np.arange(1, int(round((reach or REACH) / STEP)) + 1) * STEP
    steps = np.r_[0.0, np.ravel(np.column_stack([steps, -steps]))]
    found = np.full(len(idx), -1)
    gap_all = np.zeros(len(idx))
    for c in np.unique(lab[idx]):
        mine = np.flatnonzero(lab[idx] == c)
        other = np.flatnonzero(slab != c)
        if not len(other):
            continue
        tree = cKDTree(spot[other])
        todo = mine
        for s in steps:
            if not len(todo):
                break
            at = pos[idx[todo]] + nrm[idx[todo]] * s
            dist, nb = tree.query(at, distance_upper_bound=BESIDE)
            hit = dist < BESIDE
            nbc = other[np.where(hit, nb, 0)]
            hit &= (snrm[nbc] * nrm[idx[todo]]).sum(1) > ALIGNED
            got = todo[hit]
            found[got] = nbc[hit]
            gap_all[got] = ((spot[nbc[hit]] - pos[idx[got]]) * nrm[idx[got]]).sum(1)
            todo = todo[~hit]
    has = found >= 0
    p = idx[has]
    q = found[has]
    gap = gap_all[has]
    a, b = lab[p].astype(np.int64), slab[q].astype(np.int64)
    if over is None:
        return p, a, b, gap
    lo, hi = np.minimum(a, b), np.maximum(a, b)
    lo_over = np.array([over.get(k, 0) for k in zip(lo.tolist(), hi.tolist())])
    under = np.where(a == lo, lo_over < 0, lo_over > 0)
    return p, corners[q], weight[q], gap, under


def ranking(pos, nrm, lab, worn, faces, mats):
    """Which of every two pieces that lie on one another is worn over the other: for each
    pair (lower label, higher label), +1 if the lower-numbered piece is the outer one, -1 if
    the higher. Skin is under whatever lies on it. Otherwise it is the piece in front at most
    of the places they share, looked for out to FAR so that a loose mantle counts where it
    hangs well clear and not only where the two were modelled through each other; and where
    that is close to even, the smaller piece (a strap, a cuff, a buckle) is the outer one."""
    p, a, b, gap = layers(pos, nrm, lab, worn, faces, mats, reach=FAR)
    lo, hi = np.minimum(a, b), np.maximum(a, b)
    lo_front = (gap < 0) == (a == lo)
    size = np.bincount(lab)
    skin = {int(c): str(mats[np.flatnonzero(lab == c)[0]]).startswith("skin") for c in np.unique(np.r_[lo, hi])}
    key = lo * 1000003 + hi
    order = np.argsort(key, kind="stable")
    over = {}
    for grp in np.split(order, np.flatnonzero(np.diff(key[order])) + 1):
        x, y = int(lo[grp[0]]), int(hi[grp[0]])
        if skin[x] != skin[y]:
            over[(x, y)] = -1 if skin[x] else 1
        elif len(grp) >= FEW:
            share = lo_front[grp].mean()
            if abs(share - 0.5) < EVEN and size[x] != size[y]:
                over[(x, y)] = 1 if size[x] < size[y] else -1
            else:
                over[(x, y)] = 1 if share > 0.5 else -1
    return over


def facing_out(pos, nrm, owner):
    """A garment is a shell with an inside sheet facing the wearer. Only the sheets that face
    out are layers: seen from an inside sheet the order of everything is reversed. owner: the
    bone each vertex follows most."""
    out = np.zeros(len(pos), bool)
    for b in np.unique(owner):
        mine = owner == b
        out[mine] = ((pos[mine] - pos[mine].mean(0)) * nrm[mine]).sum(1) > 0
    return out


def linings(pos, nrm, lab, cloth, out, faces):
    """A cape is two sheets, back to back. Where the inside sheet was modelled through the
    outside one it shows on the cape's back as blots of its own darker cloth. Returns the
    inside-sheet vertices that stand out of their own piece's outside sheet (its whole
    surface, sampled every GRAIN), the direction back in, and how far out they stand."""
    inner = np.flatnonzero(cloth & ~out)
    ff = faces[(cloth & out)[faces].all(1)]
    if not len(inner) or not len(ff):
        return inner[:0], np.zeros((0, 3)), np.zeros(0)
    tri = pos[ff]
    cr = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    area = 0.5 * np.linalg.norm(cr, axis=1)
    fn = cr / np.maximum(2.0 * area[:, None], 1e-12)
    fn[(fn * nrm[ff].mean(1)).sum(1) < 0] *= -1
    count = np.clip(np.ceil(area / (GRAIN * GRAIN)).astype(int), 1, 400)
    fi = np.repeat(np.arange(len(ff)), count)
    rng = np.random.default_rng(2)
    r1, r2 = np.sqrt(rng.random(len(fi))), rng.random(len(fi))
    bary = np.stack([1 - r1, r1 * (1 - r2), r1 * r2], 1)
    spot = (pos[ff[fi]] * bary[:, :, None]).sum(1)
    snrm, slab = fn[fi], lab[ff[fi, 0]]
    found = np.zeros(len(inner), bool)
    stands = np.zeros(len(inner))
    # An inside vertex that has come through finds its own outside sheet behind it, toward
    # the wearer: that is the way its own normal looks.
    steps = np.arange(0, int(round(SHELL / STEP)) + 1) * STEP
    for c in np.unique(lab[inner]):
        mine = np.flatnonzero(lab[inner] == c)
        own = np.flatnonzero(slab == c)
        if not len(own):
            continue
        tree = cKDTree(spot[own])
        todo = mine
        for s in steps:
            if not len(todo):
                break
            dist, nb = tree.query(pos[inner[todo]] + nrm[inner[todo]] * s, distance_upper_bound=BESIDE)
            hit = dist < BESIDE
            nbc = own[np.where(hit, nb, 0)]
            hit &= (snrm[nbc] * nrm[inner[todo]]).sum(1) < -0.5
            found[todo[hit]] = True
            stands[todo[hit]] = s
            todo = todo[~hit]
    return inner[found], nrm[inner[found]], stands[found]


def process(cls, dry, only_linings=False):
    path = os.path.join(DIR, cls + ".glb")
    d = bytearray(open(path, "rb").read())
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    bin0 = 20 + n + 8
    prims = j["meshes"][0]["primitives"]
    names = [j["nodes"][x]["name"] for x in j["skins"][0]["joints"]]
    mats = np.array([j["materials"][p["material"]]["name"] for p in prims])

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
    pos, nrm, dense, faces, src = np.vstack(pos), np.vstack(nrm), np.vstack(dense), np.vstack(faces), np.concatenate(src)
    nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-9)

    # Vertices at one place (a seam between two materials, a hard edge) are one point: they
    # belong to one piece and must move together.
    _, same = np.unique(np.round(pos / 1e-5).astype(np.int64), axis=0, return_inverse=True)
    same = same.ravel()
    g = same[faces]
    m = coo_matrix((np.ones(len(g) * 3), (np.r_[g[:, 0], g[:, 1], g[:, 2]], np.r_[g[:, 1], g[:, 2], g[:, 0]])),
                   shape=(same.max() + 1,) * 2)
    lab = connected_components(m, directed=False)[1][same]
    worn = ~np.isin(np.array(names)[dense.argmax(1)], APART) & ~np.array([x.startswith(FREE) for x in mats[src]])
    out = facing_out(pos, nrm, dense.argmax(1))
    moved = np.zeros(len(pos))
    lined = 0
    for _ in range(3):
        p, back, stands = linings(pos, nrm, lab, worn, out, faces)
        step = np.clip(stands + LINING, 0.0, MOST)
        step[stands < 0.0] = 0.0
        if not (step > 0).any():
            break
        # A rim the inside sheet shares with the outside one stays where it is; elsewhere
        # there is one move for every vertex at a place, so a seam stays shut.
        rim = np.zeros(same.max() + 1, bool)
        rim[same[worn & out]] = True
        step[rim[same[p]]] = 0.0
        take = step > 0
        way = np.zeros((same.max() + 1, 3))
        far = np.zeros(same.max() + 1)
        np.add.at(way, same[p[take]], back[take])
        np.maximum.at(far, same[p[take]], step[take])
        way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
        go = far[same] > 0
        pos[go] += way[same][go] * far[same][go, None]
        moved[go] += far[same][go]
        lined = max(lined, int(take.sum()))
    worn &= out

    # Vertices at one place go back the same way, along the mean of their normals: each
    # along its own would pull a hard edge or a seam apart into a crack.
    back = np.zeros((same.max() + 1, 3))
    np.add.at(back, same, nrm)
    back /= np.maximum(np.linalg.norm(back, axis=1, keepdims=True), 1e-9)
    over = ranking(pos, nrm, lab, worn, faces, mats[src])
    for _ in range(0 if only_linings else 6):          # a chain of layers settles from the outside in
        p, _, _, gap, under = layers(pos, nrm, lab, worn, faces, mats[src], over)
        p, gap = p[under], gap[under]
        if not len(p):
            break
        covered = np.zeros(len(pos), bool)
        covered[p] = True
        # How far inside its cover each vertex is: the distance to the piece's nearest open part.
        inside = np.full(len(p), EDGE)
        for c in np.unique(lab[p]):
            mine = lab[p] == c
            bare = np.flatnonzero((lab == c) & ~covered)
            if len(bare):
                inside[mine] = np.minimum(cKDTree(pos[bare]).query(pos[p[mine]])[0], EDGE)
        want = MARGIN + DEEP * inside / EDGE
        step = np.clip(want - gap, 0.0, None)
        step[step < 0.05 * CM] = 0.0
        step[gap < -PROUD] = 0.0        # standing that far out of its cover it was sculpted so
        step = np.minimum(step, MOST - moved[p]).clip(0.0)
        # One move for every vertex at a place, the largest any of them needs.
        most = np.zeros(same.max() + 1)
        np.maximum.at(most, same[p], step)
        take = most[same] > 0
        if not take.any():
            break
        pos[take] -= back[same][take] * most[same][take, None]
        moved[take] += most[same][take]
    changed = moved > 0
    print("%s: %d vertices tucked under the layer over them or back inside their own cape (by up to %.1f cm; %d linings)"
          % (cls, int((moved > 0).sum()), moved.max() / CM, lined))
    if dry or not changed.any():
        return
    for k, p in enumerate(prims):
        mine = np.flatnonzero(src == k)
        if (moved[mine] > 0).any():
            d[offs[k]:offs[k] + len(mine) * 12] = pos[mine].astype("<f4").tobytes()
    open(path, "wb").write(bytes(d))


def main():
    asked = [a for a in sys.argv[1:] if not a.startswith("--")]
    for cls in asked or sorted(x[:-4] for x in os.listdir(DIR) if x.endswith(".glb")):
        process(cls, "--dry-run" in sys.argv, "--linings" in sys.argv)


if __name__ == "__main__":
    main()
