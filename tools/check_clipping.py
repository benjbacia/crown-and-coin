#!/usr/bin/env python3
"""Tests the hero models for clipping in motion, from the files in the repo alone.

tools/check_heroes.py measures against the bare body under the clothes, which needs the
sculpt sources. This one needs only assets/heroes/<class>.glb and the poses written by
tools/hero_poses.gd, so it runs anywhere, CI included:

    godot --headless --path . -s tools/hero_poses.gd -- --out=/tmp/poses.json
    python3 tools/check_clipping.py /tmp/poses.json [class ...] [--all] [--limit=1.5]

For the stance, a walk cycle and the attack it skins the model on the CPU and measures how
deep each of these sinks into the rest of the figure (body, clothes and mount together):

    weapon   whatever the game put in the hands (the pose dump carries its triangles)
    hand_l, hand_r   the forearm and hand, with a shield or a held prop
    wings    a mount's wings
    ground   how far anything goes under the ground

A point counts as inside when the nearest surface faces away from it and the winding number
of the whole surface about it agrees; its depth is the distance back out to that surface
(sampled every 0.4 cm),
in centimetres on a 1.76 m figure. A sculpt may rest a hand on a hip or couch a lance in the
saddle, so every point's depth in the sculpt's own resting pose is taken off first: what is
reported is how much deeper a pose goes than the sculptor left it.

Exits 1 if any pose goes deeper than --limit (default 1.5 cm), so it can gate a change.
--all lists every pose over 0.3 cm, not only each group's worst.
Needs: numpy, scipy
"""
import json
import os
import struct
import sys

import numpy as np
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
DIR = os.path.join(HERE, "..", "assets", "heroes")
CM = 0.455 / 100.0          # game units per source centimetre (rig_heroes.SCALE)
CT = {5120: "b", 5121: "B", 5122: "h", 5123: "H", 5125: "I", 5126: "f"}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
ARMS = ("uarm_l", "farm_l", "uarm_r", "farm_r")
WEAPONS = ("weapon", "weapon_l")
WINGS = ("wing_l", "wing_r")
MOUNT_LEGS = ("mleg0", "mleg1", "mleg2", "mleg3")
REACH = 14 * CM             # points further than this from any surface are not looked at


def _glb(path):
    d = open(path, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    off = 20 + n
    bn = struct.unpack("<I", d[off:off + 4])[0]
    return j, d[off + 8:off + 8 + bn]


def _acc(j, b, i):
    a = j["accessors"][i]
    bv = j["bufferViews"][a["bufferView"]]
    o = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    dt = np.dtype("<" + CT[a["componentType"]])
    nc = NC[a["type"]]
    st = bv.get("byteStride", 0)
    if st and st != dt.itemsize * nc:
        return np.array([np.frombuffer(b, dt, nc, o + k * st) for k in range(a["count"])])
    return np.frombuffer(b, dt, a["count"] * nc, o).reshape(a["count"], nc)


def load(cls):
    """The model's vertices, normals, four joints and weights a vertex, and faces."""
    j, b = _glb(os.path.join(DIR, cls + ".glb"))
    vs, ns, js, ws, fs = [], [], [], [], []
    base = 0
    for p in j["meshes"][0]["primitives"]:
        v = _acc(j, b, p["attributes"]["POSITION"]).astype(np.float64)
        vs.append(v)
        ns.append(_acc(j, b, p["attributes"]["NORMAL"]).astype(np.float64))
        js.append(_acc(j, b, p["attributes"]["JOINTS_0"]).astype(np.int64))
        ws.append(_acc(j, b, p["attributes"]["WEIGHTS_0"]).astype(np.float64))
        fs.append(_acc(j, b, p["indices"]).reshape(-1, 3).astype(np.int64) + base)
        base += len(v)
    w = np.vstack(ws)
    w = w / np.maximum(w.sum(1, keepdims=True), 1e-9)
    return np.vstack(vs), np.vstack(ns), np.vstack(js), w, np.vstack(fs)


def skin(v, n, jn, w, pose):
    """Linear blend skinning: pose is, a bone, the three basis rows and the origin."""
    m = np.array(pose, np.float64).reshape(-1, 4, 3)
    out = np.zeros_like(v)
    on = np.zeros_like(n)
    for k in range(4):
        t = m[jn[:, k]]
        wk = w[:, k:k + 1]
        out += wk * (t[:, 0] * v[:, :1] + t[:, 1] * v[:, 1:2] + t[:, 2] * v[:, 2:3] + t[:, 3])
        on += wk * (t[:, 0] * n[:, :1] + t[:, 1] * n[:, 1:2] + t[:, 2] * n[:, 2:3])
    ln = np.linalg.norm(on, axis=1, keepdims=True)
    return out, on / np.maximum(ln, 1e-9)


def edge_points(v, f, steps):
    """Corners and points along every edge of the faces, so long thin shafts are covered."""
    t = np.linspace(0.0, 1.0, steps)[None, 1:-1, None]
    out = [v[np.unique(f)]]
    for a, b in ((0, 1), (1, 2), (2, 0)):
        out.append((v[f[:, a]][:, None, :] * (1 - t) + v[f[:, b]][:, None, :] * t).reshape(-1, 3))
    return np.vstack(out)


def winding(pts, tri):
    """Generalised winding number of each point about a triangle soup: 1 or more inside a
    closed surface (clothes over a body count twice), about 0 outside."""
    out = np.zeros(len(pts))
    step = max(1, 2_000_000 // max(len(tri), 1))
    for i in range(0, len(pts), step):
        p = pts[i:i + step][:, None, :]
        a, b, c = tri[None, :, 0] - p, tri[None, :, 1] - p, tri[None, :, 2] - p
        la, lb, lc = (np.linalg.norm(x, axis=2) for x in (a, b, c))
        num = (a * np.cross(b, c)).sum(2)
        den = la * lb * lc + (a * b).sum(2) * lc + (b * c).sum(2) * la + (c * a).sum(2) * lb
        out[i:i + step] = np.arctan2(num, den).sum(1) / (2 * np.pi)
    return out


def sample_plan(v, faces, spacing):
    """Which face and where on it each surface sample lies: about one every `spacing`, so
    the distance to the nearest sample is the distance to the surface, big flat faces too."""
    tri = v[faces]
    area = 0.5 * np.linalg.norm(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]), axis=1)
    count = np.clip(np.ceil(area / (spacing * spacing)).astype(int), 1, 600)
    fi = np.repeat(np.arange(len(faces)), count)
    rng = np.random.default_rng(1)
    r1, r2 = np.sqrt(rng.random(len(fi))), rng.random(len(fi))
    bary = np.stack([1 - r1, r1 * (1 - r2), r1 * r2], 1)
    first = np.r_[0, np.cumsum(count)[:-1]]
    bary[first] = 1.0 / 3.0                                # every face keeps its centre
    return fi, bary


def surface(sv, faces, plan):
    """The samples of sample_plan on the posed mesh, with the face normal at each."""
    fi, bary = plan
    tri = sv[faces]
    fn = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    fn /= np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-12)
    return (tri[fi] * bary[:, :, None]).sum(1), fn[fi], tri


def depths(pts, surf):
    """How deep each point sits inside the surface, and the face nearest to it."""
    sp, sn, tri = surf
    out = np.zeros(len(pts))
    dist, near = cKDTree(sp).query(pts)
    behind = ((pts - sp[near]) * sn[near]).sum(1) < 0.0
    cand = np.flatnonzero(behind & (dist < REACH) & (dist > 0.3 * CM))
    if len(cand):
        wn = winding(pts[cand], tri)
        inside = cand[np.abs(wn) > 0.6]
        out[inside] = dist[inside]
    return out, near


def check(cls, data, show_all, limit):
    v, n, jn, w, f = load(cls)
    bones = data["bones"]
    dom = np.array(bones)[jn[np.arange(len(v)), np.argmax(w, axis=1)]]
    fdom = dom[f]                                         # each face's three owners
    any_of = lambda names: np.isin(fdom, names).any(1)
    all_of = lambda names: np.isin(fdom, names).all(1)
    loose = any_of(ARMS + WEAPONS + WINGS)
    # What things sink into: the trunk, head, legs, clothes and the mount.
    solid_f = f[~loose]
    solid = (solid_f, sample_plan(v, solid_f, 0.4 * CM))
    # A weapon may lie along the arm that holds it, so only the forearms are left out for it.
    wsolid_f = f[~any_of(("farm_l", "farm_r") + WEAPONS + WINGS)]
    wsolid = (wsolid_f, sample_plan(v, wsolid_f, 0.4 * CM))
    rest_pose = np.tile(np.array([1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0], np.float64), len(bones))
    order = {b: i for i, b in enumerate(bones)}

    groups = []   # name, rest-space points, their joints and weights, what they may sink into
    for bone, flat in data.get("arms", {}).items():
        tri = np.array(flat, np.float64).reshape(-1, 3, 3)
        tri = tri[::max(1, len(tri) // 1500)]
        pts = edge_points(tri.reshape(-1, 3), np.arange(len(tri) * 3).reshape(-1, 3), 7)
        pts = pts[::max(1, len(pts) // 900)]
        pj = np.tile([order[bone], 0, 0, 0], (len(pts), 1))
        pw = np.tile([1.0, 0, 0, 0], (len(pts), 1))
        groups.append((bone, pts, pj, pw, wsolid))
    for s in ("l", "r"):
        sel = np.flatnonzero(dom == "farm_" + s)
        if len(sel):
            sel = sel[::max(1, len(sel) // 700)]
            groups.append(("hand_" + s, v[sel], jn[sel], w[sel], solid))
    if any_of(WINGS).any():
        # A wing grows out of the body: only the vertices a wing bone moves alone, past its root.
        sel = np.flatnonzero(np.isin(dom, WINGS) & (w.max(1) > 0.999))
        if len(sel):
            sel = sel[::max(1, len(sel) // 700)]
            groups.append(("wings", v[sel], jn[sel], w[sel], solid))

    sv0, sn0 = skin(v, n, jn, w, rest_pose)
    base = {}
    for name, pts, pj, pw, into in groups:
        p0, _ = skin(pts, pts, pj, pw, rest_pose)
        base[name] = depths(p0, surface(sv0, *into))[0]
    floor0 = sv0[:, 1].min()

    rows = []
    worst_floor = (0.0, "")
    for pose_name in sorted(data["poses"]):
        pose = data["poses"][pose_name]
        sv, sn = skin(v, n, jn, w, pose)
        low = sv[:, 1].min()
        surfs = {}
        for name, pts, pj, pw, into in groups:
            p, _ = skin(pts, pts, pj, pw, pose)
            if id(into) not in surfs:
                surfs[id(into)] = surface(sv, *into)
            deep, near = depths(p, surfs[id(into)])
            extra = np.maximum(deep - base[name], 0.0) / CM
            rows.append((name, pose_name, float(extra.max()), int((extra > 0.3).sum()), float(base[name].max() / CM),
                         str(dom[into[0][into[1][0][near[extra.argmax()]], 0]])))
            if name in WEAPONS:
                low = min(low, p[:, 1].min())
        under = (floor0 - low) / CM
        if under > worst_floor[0]:
            worst_floor = (under, pose_name)

    bad = False
    print(cls)
    for name in [g[0] for g in groups]:
        mine = sorted((r for r in rows if r[0] == name), key=lambda r: -r[2])
        top = mine[0]
        flag = "  <-- clips" if top[2] > limit else ""
        bad = bad or top[2] > limit
        idle = next(r for r in mine if r[1] == "idle")
        into = (" into the " + top[5]) if top[2] > 0.3 else ""
        print("  %-9s stance %4.1f cm   worst %4.1f cm at %-9s (%d points%s)   rests %4.1f cm deep in the sculpt%s"
              % (name, idle[2], top[2], top[1], top[3], into, top[4], flag))
        if show_all:
            for r in sorted(mine, key=lambda r: r[1]):
                if r[2] > 0.3:
                    print("      %-9s %4.1f cm (%d points into the %s)" % (r[1], r[2], r[3], r[5]))
    flag = "  <-- under the ground" if worst_floor[0] > limit else ""
    bad = bad or worst_floor[0] > limit
    print("  %-9s worst %4.1f cm %s%s" % ("ground", worst_floor[0], ("at " + worst_floor[1]) if worst_floor[1] else "", flag))
    return bad


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    limit = 1.5
    for a in sys.argv[1:]:
        if a.startswith("--limit="):
            limit = float(a[8:])
    poses = json.load(open(args[0]))
    want = args[1:] or sorted(poses)
    bad = [c for c in want if check(c, poses[c], "--all" in sys.argv, limit)]
    if bad:
        print("\nclipping over %.1f cm: %s" % (limit, ", ".join(bad)))
        sys.exit(1)
    print("\nno pose goes more than %.1f cm deeper than the sculpt rests" % limit)


if __name__ == "__main__":
    main()
