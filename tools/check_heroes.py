#!/usr/bin/env python3
"""Tests the rigged hero models for collisions in motion.

Reads the bone poses written by tools/hero_poses.gd, skins each model on the CPU and, for
idle, a walk cycle and the attack, measures how deep the weapon, the forearms (with shield
or held prop) and a mount's wings sink into the body, and whether anything goes under the
ground. A depth is how far a point sits behind the nearest body surface, in source
centimetres; the pose at rest is the baseline, since a sculpt may rest a hand on a hip.

Usage: python3 tools/check_heroes.py poses.json <source_dir> [class ...] [--all] [--tune]
  --all   list every pose that goes deeper than rest
  --tune  set how far each arm swings on the walk (rewrites assets/heroes/rigs.json)
  --wings set how far a mount's wings may beat (rewrites assets/heroes/rigs.json)
"""
import json
import os
import sys

import numpy as np
from scipy.spatial import cKDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rig_heroes as R

HERE = R.OUT_DIR
CM = R.SCALE / 100.0


def load(cls):
    j, b = R._load(os.path.join(HERE, cls + ".glb"))
    vs, ns, js, ws, fs, mats = [], [], [], [], [], []
    base = 0
    for p in j["meshes"][0]["primitives"]:
        v = R._acc(j, b, p["attributes"]["POSITION"]).astype(np.float64)
        vs.append(v)
        ns.append(R._acc(j, b, p["attributes"]["NORMAL"]).astype(np.float64))
        js.append(R._acc(j, b, p["attributes"]["JOINTS_0"]).astype(np.int64))
        ws.append(R._acc(j, b, p["attributes"]["WEIGHTS_0"]).astype(np.float64))
        fs.append(R._acc(j, b, p["indices"]).reshape(-1, 3).astype(np.int64) + base)
        mats.append(np.full(len(v), len(mats)))
        base += len(v)
    names = [m.get("name", "") for m in j["materials"]]
    return np.vstack(vs), np.vstack(ns), np.vstack(js), np.vstack(ws), np.vstack(fs), np.concatenate(mats), names


def skin(v, n, jn, w, pose):
    m = np.array(pose).reshape(-1, 4, 3)          # per bone: x, y, z columns, origin
    out = np.zeros_like(v)
    on = np.zeros_like(n)
    for k in range(4):
        b = m[jn[:, k]]
        rot = b[:, 0] * v[:, :1] + b[:, 1] * v[:, 1:2] + b[:, 2] * v[:, 2:3]
        out += w[:, k:k + 1] * (rot + b[:, 3])
        on += w[:, k:k + 1] * (b[:, 0] * n[:, :1] + b[:, 1] * n[:, 1:2] + b[:, 2] * n[:, 2:3])
    on /= np.linalg.norm(on, axis=1, keepdims=True) + 1e-12
    return out, on


def edge_points(v, f, steps=5):
    """Points along every edge of the faces, so long thin shafts are covered."""
    t = np.linspace(0.0, 1.0, steps)[None, :, None]
    out = [v[np.unique(f)]]
    for a, b in ((0, 1), (1, 2), (2, 0)):
        out.append((v[f[:, a]][:, None, :] * (1 - t) + v[f[:, b]][:, None, :] * t).reshape(-1, 3))
    return np.vstack(out)


def winding(pts, tri):
    """Generalised winding number of each point about a triangle soup: about 1 inside a
    closed surface, about 0 outside, and still a fair answer where the surface has holes."""
    out = np.zeros(len(pts))
    for i in range(0, len(pts), 256):
        p = pts[i:i + 256][:, None, :]
        a, b, c = tri[None, :, 0] - p, tri[None, :, 1] - p, tri[None, :, 2] - p
        la, lb, lc = (np.linalg.norm(x, axis=2) for x in (a, b, c))
        num = (a * np.cross(b, c)).sum(2)
        den = la * lb * lc + (a * b).sum(2) * lc + (b * c).sum(2) * la + (c * a).sum(2) * lb
        out[i:i + 256] = np.arctan2(num, den).sum(1) / (2 * np.pi)
    return out


_BODY = {}


def solid_body(cls, src, lab, legs):
    """The whole body under the clothes, thinned, with its weights: the solid to test against."""
    if cls not in _BODY:
        body = R.load_sculpt(cls, src, lab)[2]
        v = body["V"]
        v2, f2 = R.fast_simplification.simplify(v.astype(np.float32), body["F"].astype(np.int32), target_reduction=0.975)
        v2 = v2.astype(np.float64)
        w = lab["w"]
        if not legs:
            w = w.copy()
            for b in ["thigh_l", "shin_l", "thigh_r", "shin_r"]:
                w[:, R.BI["hips"]] += w[:, R.BI[b]]
                w[:, R.BI[b]] = 0.0
        _, near = cKDTree(v).query(v2)
        _BODY[cls] = (v2, f2.astype(np.int64), w[near], v, w)
    return _BODY[cls]


def skin_full(v, w, pose, order):
    """Skins with a full weight matrix whose columns are R.BONES; `order` maps them to the pose's bones."""
    m = np.array(pose).reshape(-1, 4, 3)
    out = np.zeros_like(v)
    for col, b in enumerate(R.BONES):
        if b not in order or not w[:, col].any():
            continue
        t = m[order[b]]
        out += w[:, col:col + 1] * (t[0] * v[:, :1] + t[1] * v[:, 1:2] + t[2] * v[:, 2:3] + t[3])
    return out


def dense(v, w, order, bones):
    """A full weight matrix (columns R.BONES) from a model's four-influence weights."""
    out = np.zeros((len(v), len(R.BONES)))
    for k in range(4):
        np.add.at(out, (np.arange(len(v)), [R.BI[bones[i]] for i in w[0][:, k]]), w[1][:, k])
    return out


ARMS = ("uarm_l", "farm_l", "uarm_r", "farm_r")
LOOSE = ARMS + ("weapon", "weapon_l", "wing_l", "wing_r", "mleg0", "mleg1", "mleg2", "mleg3")


def check(cls, data, src, lab, rigs, verbose=False):
    v, n, jn, w, f, mat, mat_names = load(cls)
    bones = data["bones"]
    order = {b: i for i, b in enumerate(bones)}
    # The weapons are built by the game, not stored in the model: the pose dump carries them.
    for bone, flat in data.get("arms", {}).items():
        tri = np.array(flat, np.float64).reshape(-1, 3, 3)
        tri = tri[::max(1, len(tri) // 2500)]
        pts = tri.reshape(-1, 3)
        f = np.vstack([f, np.arange(len(pts)).reshape(-1, 3) + len(v)])
        v = np.vstack([v, pts])
        n = np.vstack([n, np.tile([0.0, 1.0, 0.0], (len(pts), 1))])
        jn = np.vstack([jn, np.tile([order[bone], 0, 0, 0], (len(pts), 1))])
        w = np.vstack([w, np.tile([1.0, 0, 0, 0], (len(pts), 1))])
        mat = np.concatenate([mat, np.zeros(len(pts), mat.dtype)])
    dom = jn[np.arange(len(v)), np.argmax(w, axis=1)]
    name = np.array(bones)[dom]
    fdom = name[f[:, 0]]
    rigid = np.abs(w[f[:, 0]].max(1) - 1.0) < 1e-6
    bv, bf, bw, dv, dw = solid_body(cls, src, lab, rigs[cls].get("legs", True))
    arm_w = bw[:, [R.BI[b] for b in ARMS]].sum(1)
    farm_w = bw[:, [R.BI[b] for b in ("farm_l", "farm_r")]].sum(1)
    trunk_f = bf[(arm_w[bf] < 0.5).all(1)]            # bare body without arms
    noforearm_f = bf[(farm_w[bf] < 0.5).all(1)]       # bare body without forearms and hands
    d_trunk = dw[:, [R.BI[b] for b in ARMS]].sum(1) < 0.5
    d_nofore = dw[:, [R.BI[b] for b in ("farm_l", "farm_r")]].sum(1) < 0.5
    # The clothes and the mount: everything that isn't an arm, a weapon, a wing or a mount's leg.
    cf = f[~np.isin(fdom, LOOSE)]
    used = np.unique(cf)
    remap = np.full(len(v), -1)
    remap[used] = np.arange(len(used))
    cv, cfi = v[used], remap[cf]
    keep = 1.0 - min(1.0, 4000.0 / max(len(cfi), 1))
    if keep > 0.05:
        sv_, sf_ = R.fast_simplification.simplify(cv.astype(np.float32), cfi.astype(np.int32), target_reduction=keep)
        sv_ = sv_.astype(np.float64)
        _, near = cKDTree(cv).query(sv_)
    else:
        sv_, sf_, near = cv, cfi, np.arange(len(cv))
    sf_ = sf_.astype(np.int64)
    s_jn, s_w = jn[used][near], w[used][near]
    # What is tested against what: (name, points, bare-body faces, dense bare-body mask, with clothes).
    tests = []
    if np.isin(fdom, ["weapon", "weapon_l"]).any():
        tests.append(("weapon", ("mesh", f[np.isin(fdom, ["weapon", "weapon_l"])]), noforearm_f, d_nofore, True))
    for s_ in ("l", "r"):
        fv = np.unique(bf[(bw[bf][:, :, R.BI["farm_" + s_]] > 0.8).all(1)])
        tests.append(("hand_" + s_, ("body", fv), trunk_f, d_trunk, True))
        prop = (fdom == "farm_" + s_) & rigid
        if prop.any():
            tests.append(("prop_" + s_, ("mesh", f[prop]), trunk_f, d_trunk, True))
    if np.isin(fdom, ["wing_l", "wing_r"]).any():
        tests.append(("wings", ("mesh", f[np.isin(fdom, ["wing_l", "wing_r"])]), bf, np.ones(len(dv), bool), False))
    rows = []
    low = 0.0
    base = {}
    for pose_name in ["idle"] + sorted(k for k in data["poses"] if k != "idle" and k.startswith(_CTX.get("only", ""))):
        pose = data["poses"][pose_name]
        sv, _ = skin(v, n, jn, w, pose)
        sb = skin_full(bv, bw, pose, order)
        sd = skin_full(dv, dw, pose, order)
        sc, _ = skin(sv_, sv_, s_jn, s_w, pose)
        cloth_dense = sv[used]
        low = min(low, sv[:, 1].min())
        for g, (kind, sel), target, dmask, clothed in tests:
            pts = edge_points(sv, sel, 6) if kind == "mesh" else sb[sel]
            if len(pts) > 300:
                pts = pts[:: len(pts) // 300 + 1]
            surf = np.vstack([sd[dmask], cloth_dense]) if clothed else sd[dmask]
            dist, _ = cKDTree(surf).query(pts)
            near_ = dist < 16 * CM
            inside = np.zeros(len(pts), bool)
            if near_.any():
                wn = winding(pts[near_], sb[target])
                if clothed:
                    wn = np.maximum(wn, winding(pts[near_], sc[sf_]))
                inside[near_] = wn > 0.5
            depth = float(dist[inside].max() / CM) if inside.any() else 0.0
            where = ""
            if inside.any():
                deepest = pts[inside][np.argmax(dist[inside])]
                where = "y=%.2f" % (deepest[1] / R.SCALE)
            if pose_name == "idle":
                base[g] = depth
            rows.append((g, pose_name, depth, depth - base.get(g, 0.0), int(inside.sum()), where))
    out = {}
    for g in [t[0] for t in tests]:
        rs = [r for r in rows if r[0] == g]
        out[g] = max(rs, key=lambda r: r[3])
        if verbose:
            line = " ".join("%s:%.0f" % (r[1].replace("attack", "a").replace("walk", "w"), r[2]) for r in rs if r[3] > 0.5)
            if line:
                print("     %-7s rest %.1f | %s" % (g, base.get(g, 0.0), line))
    return out, low / CM, base


_CTX = {}


def _one(cls):
    import contextlib
    import io
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        res, low, base = check(cls, _CTX["poses"][cls], _CTX["src"], _CTX["lab"], _CTX["rigs"], _CTX["verbose"])
    return cls, res, low, base, buf.getvalue()


def run(want):
    from multiprocessing import Pool
    report = {}
    with Pool(min(4, len(want))) as pool:
        for cls, res, low, base, text in pool.imap(_one, want):
            report[cls] = {"low": low, "text": text}
            for g, r in res.items():
                report[cls][g] = {"flag": bool(r[2] > 1.0 and r[3] > 0.7), "pose": r[1], "depth": r[2], "rest": base[g], "where": r[5]}
    return report


def tune(want, poses_path):
    """Finds how far each arm may swing on the walk: steps the swing down until the hand,
    whatever is strapped to the forearm and the weapon stay clear, and writes it to rigs.json."""
    import subprocess
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    rigs_path = os.path.join(HERE, "rigs.json")
    _CTX["only"] = "walk"
    for cls in want:
        for s_ in "lr":
            _CTX["rigs"][cls]["swing_" + s_] = 1.0
        _CTX["rigs"][cls]["swing_tuned"] = True
    todo = list(want)
    for step in range(7):
        json.dump(_CTX["rigs"], open(rigs_path, "w"), indent=1, sort_keys=True)
        subprocess.run(["godot", "--headless", "--path", root, "-s", "tools/hero_poses.gd", "--", "--out=" + poses_path,
                        "--classes=" + ",".join(todo)], capture_output=True)
        _CTX["poses"] = json.load(open(poses_path))
        rep = run(todo)
        again = []
        for cls in todo:
            rig = _CTX["rigs"][cls]
            for s_ in "lr":
                groups = ["hand_" + s_, "prop_" + s_] + (["weapon"] if rig.get("main", "r") == s_ else [])
                if any(rep[cls].get(g, {}).get("flag") for g in groups) and rig["swing_" + s_] > 0.0:
                    rig["swing_" + s_] = round(rig["swing_" + s_] * 0.6, 3) if rig["swing_" + s_] > 0.1 else 0.0
                    if cls not in again:
                        again.append(cls)
        print("pass %d: still adjusting %s" % (step, ", ".join(again) or "nothing"), flush=True)
        todo = again
        if not todo:
            break
    json.dump(_CTX["rigs"], open(rigs_path, "w"), indent=1, sort_keys=True)
    for cls in want:
        print("%-15s swing l %.2f  r %.2f" % (cls, _CTX["rigs"][cls]["swing_l"], _CTX["rigs"][cls]["swing_r"]))


def tune_wings(want):
    """Finds how far a mount's wings may beat down and up before they cut into the mount or
    the rider, and writes it to rigs.json as wing_range (degrees)."""
    rigs_path = os.path.join(HERE, "rigs.json")
    for cls in want:
        rig = _CTX["rigs"][cls]
        pivots = rig.get("mount_rig", {}).get("wings", [])
        if len(pivots) < 2:
            continue
        v, n, jn, w, f, mat, mat_names = load(cls)
        dom = np.array(R.BONES)[jn[np.arange(len(v)), np.argmax(w, axis=1)]]
        fdom = dom[f[:, 0]]
        solid_f = f[~np.isin(fdom, ("wing_l", "wing_r", "weapon", "weapon_l"))]
        used = np.unique(solid_f)
        remap = np.full(len(v), -1)
        remap[used] = np.arange(len(used))
        sv, sf = R.fast_simplification.simplify(v[used].astype(np.float32), remap[solid_f].astype(np.int32),
                                                target_reduction=1.0 - min(1.0, 6000.0 / len(solid_f)))
        tri = sv.astype(np.float64)[sf.astype(np.int64)]
        tree = cKDTree(v[used])

        def depth(deg):
            worst = 0.0
            for i, bone in enumerate(("wing_l", "wing_r")):
                pts = edge_points(v, f[fdom == bone], 4)
                pts = pts[:: len(pts) // 500 + 1]
                a = np.radians(deg) * (-1.0 if i == 0 else 1.0)
                c, s_ = np.cos(a), np.sin(a)
                q = pts - np.array(pivots[i])
                pts = np.c_[q[:, 0] * c - q[:, 1] * s_, q[:, 0] * s_ + q[:, 1] * c, q[:, 2]] + np.array(pivots[i])
                dist, _ = tree.query(pts)
                near = dist < 16 * CM
                if near.any():
                    inside = winding(pts[near], tri) > 0.5
                    if inside.any():
                        worst = max(worst, float(dist[near][inside].max() / CM))
            return worst

        rest = depth(0.0)
        lo = hi = 0.0
        for deg in range(-4, -61, -4):
            if depth(deg) > rest + 1.5:
                break
            lo = float(deg)
        for deg in range(4, 61, 4):
            if depth(deg) > rest + 1.5:
                break
            hi = float(deg)
        rig["wing_range"] = [lo, hi]
        print("%-15s wings may beat %.0f down to %.0f up (rest depth %.1f cm)" % (cls, lo, hi, rest), flush=True)
    json.dump(_CTX["rigs"], open(rigs_path, "w"), indent=1, sort_keys=True)


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    poses = json.load(open(args[0]))
    src = args[1]
    want = args[2:] or [c for c in R.CLASSES if c in poses]
    _CTX.update(poses=poses, src=src, lab=R.body_labels(src), verbose="--all" in sys.argv,
                rigs=json.load(open(os.path.join(HERE, "rigs.json"))))
    if "--wings" in sys.argv:
        tune_wings(want)
        return
    if "--tune" in sys.argv:
        tune(want, args[0])
        return
    bad = 0
    report = run(want)
    for cls in want:
        parts = []
        for g, r in report[cls].items():
            if g in ("low", "text"):
                continue
            bad += r["flag"]
            if r["flag"] or r["rest"] > 1.0:
                parts.append("%s%s %.1f cm @%s %s (rest %.1f)" % ("!" if r["flag"] else " ", g, r["depth"], r["pose"], r["where"], r["rest"]))
        print("%-15s lowest %5.1f cm | %s" % (cls, report[cls]["low"], " | ".join(parts) or "clear"), flush=True)
        if report[cls]["text"]:
            print(report[cls]["text"], end="", flush=True)
    print("flagged:", bad)


if __name__ == "__main__":
    main()
