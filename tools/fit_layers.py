#!/usr/bin/env python3
"""Tucks each layer of a sculpted hero's clothing under the layer worn over it.

The sculpts wear their clothes as separate shells laid one on another: skin, mail, a jerkin,
a cloak. Where two shells lie closer than a finger they were modelled through each other, so
the under layer showed on the outside in blotches, and wherever the two were bound to the
bones a little differently the under layer broke through as the hero moved. In place, in
assets/heroes/<class>.glb, this:

  1. pairs every vertex with the nearest spot of another piece facing the same way within
     REACH, and for each two pieces takes the one in front at most of their shared spots as
     the outer one (layers);
  2. moves every under-layer vertex back along its normal until it lies MARGIN behind the
     layer over it, and deeper (up to DEEP more) the further it is from the edge of what
     covers it, so there is room before it can show (tuck);
  3. puts the inside sheet of a cape back behind its outside sheet where the two were
     modelled through each other (linings).

    python3 tools/fit_layers.py [class ...]   # every class by default
    python3 tools/fit_layers.py --dry-run     # say what it would do, write nothing

Nothing is removed and no surface is opened, so tools/check_clipping.py still measures against
whole bodies; its "layers" line is the test for this. A second run moves a vertex or two at
most. Rerun after a sculpt is rebuilt or tools/fit_worn.py has run (this one goes last: the
two trade half a dozen vertices of the Brigand's collar), then `godot --headless --path . --import`.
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
MOST = 3.5 * CM       # no vertex moves further than this
BESIDE = 0.6 * CM    # a spot counts as straight in front when it is no further than this to the side
LOCAL = 12.0 * CM    # which of two pieces is the outer one is settled by the spots within this
SHELL = 1.5 * CM     # the two sheets of a cape lie no further apart than this
LINING = 0.15 * CM   # an inside sheet lies at least this far behind its outside sheet
ALIGNED = 0.5         # cosine between two normals that face the same way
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


def layers(pos, nrm, lab, worn, faces):
    """For each worn vertex that lies under or over another piece, the spot of that piece
    straight in front of or behind it: a vertex or the middle of a face, facing the same way,
    within REACH along the normal and BESIDE across it. Returns the vertices, where their
    partners are, how far in front those lie (negative: behind), and which vertices belong
    to the under layer of the two."""
    idx = np.flatnonzero(worn)
    ff = faces[worn[faces].all(1)]
    fn = np.cross(pos[ff[:, 1]] - pos[ff[:, 0]], pos[ff[:, 2]] - pos[ff[:, 0]])
    fn /= np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-12)
    flip = (fn * nrm[ff].mean(1)).sum(1) < 0
    fn[flip] *= -1
    spot = np.vstack([pos[idx], pos[ff].mean(1)])
    snrm = np.vstack([nrm[idx], fn])
    slab = np.r_[lab[idx], lab[ff[:, 0]]]
    dist, nb = cKDTree(spot).query(pos[idx], k=32, distance_upper_bound=REACH)
    nbc = np.where(nb < len(spot), nb, 0)
    off = spot[nbc] - pos[idx][:, None, :]
    along = (off * nrm[idx][:, None, :]).sum(2)
    beside = np.sqrt(np.maximum((off * off).sum(2) - along * along, 0.0))
    good = ((nb < len(spot)) & (slab[nbc] != lab[idx][:, None]) & (beside < BESIDE)
            & ((snrm[nbc] * nrm[idx][:, None, :]).sum(2) > ALIGNED))
    has = good.any(1)
    first = good.argmax(1)[has]
    p = idx[has]
    q = nbc[has, first]
    gap = along[has, first]
    # Of two pieces, the outer one at any place is the one in front at most of the spots they
    # share round it (within LOCAL): a jerkin lies over the shirt on the chest, and its strap
    # may still pass under the shirt's collar.
    a, b = lab[p].astype(np.int64), slab[q].astype(np.int64)
    lo, hi = np.minimum(a, b), np.maximum(a, b)
    vote = np.where((gap < 0) == (a == lo), 1.0, -1.0)       # +1: the lower-numbered piece is in front
    under = np.zeros(len(p), bool)
    order = np.argsort(lo * 1000003 + hi, kind="stable")
    cuts = np.flatnonzero(np.diff((lo * 1000003 + hi)[order])) + 1
    for grp in np.split(order, cuts):
        if len(grp) < 20:
            continue
        near = cKDTree(pos[p[grp]]).query_ball_point(pos[p[grp]], LOCAL)
        mood = np.array([vote[grp[k]].mean() for k in near])
        under[grp] = np.where(a[grp] == lo[grp], mood < 0, mood > 0)
    corners = np.vstack([np.repeat(idx[:, None], 3, 1), ff])     # the vertices each spot rides on
    return p, corners[q], gap, under


def facing_out(pos, nrm, owner):
    """A garment is a shell with an inside sheet facing the wearer. Only the sheets that face
    out are layers: seen from an inside sheet the order of everything is reversed. owner: the
    bone each vertex follows most."""
    out = np.zeros(len(pos), bool)
    for b in np.unique(owner):
        mine = owner == b
        out[mine] = ((pos[mine] - pos[mine].mean(0)) * nrm[mine]).sum(1) > 0
    return out


def linings(pos, nrm, lab, cloth, out):
    """A cape is two sheets, back to back. Where the inside sheet was modelled through the
    outside one it shows on the cape's back as blots of its own darker cloth. Returns the
    inside-sheet vertices that stand out of their own piece's outside sheet, the direction
    back in, and how far out they stand."""
    inner, outer = np.flatnonzero(cloth & ~out), np.flatnonzero(cloth & out)
    if not len(inner) or not len(outer):
        return inner[:0], np.zeros((0, 3)), np.zeros(0)
    dist, nb = cKDTree(pos[outer]).query(pos[inner], k=8, distance_upper_bound=SHELL)
    nbc = np.where(nb < len(outer), nb, 0)
    off = pos[inner][:, None, :] - pos[outer[nbc]]
    stands = (off * nrm[outer[nbc]]).sum(2)
    beside = np.sqrt(np.maximum((off * off).sum(2) - stands * stands, 0.0))
    good = ((nb < len(outer)) & (lab[outer[nbc]] == lab[inner][:, None]) & (beside < BESIDE)
            & ((nrm[outer[nbc]] * nrm[inner][:, None, :]).sum(2) < -ALIGNED))
    has = good.any(1)
    first = good.argmax(1)[has]
    return inner[has], -nrm[outer[nbc[has, first]]], stands[has, first]


def process(cls, dry):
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
        p, back, stands = linings(pos, nrm, lab, worn, out)
        step = np.clip(stands + LINING, 0.0, MOST)
        step[stands < 0.0] = 0.0
        if not (step > 0).any():
            break
        take = step > 0
        pos[p[take]] += back[take] * step[take, None]
        moved[p[take]] += step[take]
        lined = max(lined, int(take.sum()))
    worn &= out

    start = pos.copy()
    for _ in range(6):          # a chain of layers settles from the outside in
        p, _, gap, under = layers(pos, nrm, lab, worn, faces)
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
        step = np.minimum(step, MOST - moved[p]).clip(0.0)
        # One move for every vertex at a place, the largest any of them needs.
        most = np.zeros(same.max() + 1)
        np.maximum.at(most, same[p], step)
        take = most[same] > 0
        if not take.any():
            break
        pos[take] -= nrm[take] * most[same][take, None]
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
        process(cls, "--dry-run" in sys.argv)


if __name__ == "__main__":
    main()
