#!/usr/bin/env python3
"""Rigs the sculpted hero models for the game.

The source models (one .glb per class) are static: a shared human body mesh, posed per
class, with clothes, armour, a weapon and sometimes a mount, at 250k-650k triangles and
with no skeleton. This tool turns each one into a light, skinned .glb the game can animate
with its existing HeroRig:

  * finds the joints from the body mesh (the same mesh, vertex for vertex, in every file,
    so limbs are labelled once by distance over the skin and reused by vertex number);
  * gives every vertex bone weights: the body by those labels, clothes from the body under
    them, rigid props from whatever they sit on, weapons from the hand that holds them,
    mount legs and wings from their own parts;
  * drops body skin hidden under clothes and thins the meshes to a game-sized budget;
  * mirrors the model so the weapon is in the hand the game's moves expect, and scales it
    to game units;
  * writes assets/heroes/<class>.glb and one assets/heroes/rigs.json with the joints.

Usage:  python3 tools/rig_heroes.py <source_dir> [class ...]
Needs:  numpy, scipy, fast-simplification
"""
import json
import os
import struct
import sys

import numpy as np
from scipy.sparse import coo_matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hero_extras as extras
import hero_hands
from scipy.sparse.csgraph import dijkstra
from scipy.spatial import cKDTree

import fast_simplification

OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "heroes")
DENSITY = 4500.0        # triangles kept per square metre of the source model
SCALE = 0.455            # source metres -> game units (a 1.76 m figure stands 0.8 tall)
REF = "monk"             # the pose the limb labels are measured on
# Body extremities on the reference mesh (vertex numbers), named for the game's sides
# after mirroring: head top, right and left fingertips, right and left toes.
TIPS = {"head": 881, "hand_r": 2422, "hand_l": 31043, "foot_r": 29024, "foot_l": 11556}
# Where the joints are, as distance over the skin from the tip of the limb (source metres),
# and how wide the bend is spread.
ELBOW, ELBOW_B = 0.375, 0.045
SHOULDER, SHOULDER_B = 0.635, 0.05
KNEE, KNEE_B = 0.58, 0.05
HIP, HIP_B = 0.97, 0.06
NECK, NECK_B = 0.37, 0.035
SPINE_A, SPINE_B = 0.74, 0.98     # from the head: where the trunk hands over to the hips

BONES = ["hips", "torso", "head", "uarm_l", "farm_l", "uarm_r", "farm_r", "weapon", "weapon_l",
         "thigh_l", "shin_l", "thigh_r", "shin_r", "mount", "mleg0", "mleg1", "mleg2", "mleg3", "wing_l", "wing_r"]
BI = {n: i for i, n in enumerate(BONES)}

CLASSES = ["archer", "brigand", "cleric", "dancer", "fighter", "knight", "mage", "monk", "myrmidon",
           "pirate", "shaman", "thief", "cavalier", "troubadour", "pegasus_knight", "wyvern_rider"]
MOUNT_OF = {"cavalier": "warhorse", "troubadour": "palfrey", "pegasus_knight": "pegasus", "wyvern_rider": "wyvern"}
MOUNT_KIND = {"cavalier": "horse", "troubadour": "horse", "pegasus_knight": "pegasus", "wyvern_rider": "wyvern"}
# Cloth and soft armour that bends with the body under it.
SOFT = {"tunictop", "tunicskirt", "sleeve", "trousers", "robe", "robetop", "under", "boot", "shoe", "gaunt",
        "skirt", "cowl", "hood", "panel", "ribbon"}
# Which garment lies over which: only an outer layer hides an inner one.
# Classes whose held prop is part of the sculpt, not a weapon the game swaps.
UNARMED = {"dancer"}
RANK = {"under": 1, "trousers": 2, "shoe": 3, "boot": 3, "tunictop": 4, "robetop": 4, "sleeve": 5, "tunicskirt": 5,
        "skirt": 5, "robe": 5, "gaunt": 6, "panel": 6, "cowl": 7, "hood": 7, "ribbon": 7}
TO_HEAD = {"hair", "hairlong", "beard", "horn", "plume"}
TO_TORSO = {"cape"}
LOWER = ["hips", "torso", "thigh_l", "shin_l", "thigh_r", "shin_r"]
ARMS = ["torso", "uarm_l", "farm_l", "uarm_r", "farm_r"]
# Which bones a garment may follow (anything not listed may follow all of them).
ALLOW = {"tunicskirt": LOWER, "skirt": LOWER, "panel": LOWER, "robe": LOWER, "trousers": LOWER, "boot": LOWER, "shoe": LOWER,
         "tunictop": ["hips", "torso"], "robetop": ["hips", "torso"], "cowl": ["torso", "head"], "hood": ["torso", "head"],
         "sleeve": ARMS, "gaunt": ARMS}
WING_PARTS = {"wingarm", "feather", "warm", "warm2", "finger", "membrane"}
LEG_PARTS = {"leg", "hoof"}
FACETED = {"horsebody", "horsehead", "horseneck", "leg", "ear", "wyvbody", "wyvneck", "skull", "jaw", "wleg", "warm", "warm2",
           "finger", "membrane", "wingarm"}

# ---------------------------------------------------------------- reading


def _load(path):
    d = open(path, "rb").read()
    clen, = struct.unpack("<I", d[12:16])
    return json.loads(d[20:20 + clen]), d[20 + clen + 8:]


def _acc(j, b, i):
    a = j["accessors"][i]
    bv = j["bufferViews"][a["bufferView"]]
    n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    dt = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}[a["componentType"]]
    off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.frombuffer(b, dt, a["count"] * n, off).reshape(-1, n)


def _node_mat(n):
    m = np.eye(4)
    if "matrix" in n:
        return np.array(n["matrix"]).reshape(4, 4).T
    x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                  [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    m[:3, :3] = r * np.array(n.get("scale", [1, 1, 1]))[None, :]
    m[:3, 3] = n.get("translation", [0, 0, 0])
    return m


def read_parts(path):
    """Every mesh in the file in world space, mirrored in X: dicts of name, base (name
    without its number), group (the weapon root it hangs from), mat, V, N, F."""
    j, b = _load(path)
    out = []

    def walk(i, m, group):
        n = j["nodes"][i]
        m2 = m @ _node_mat(n)
        name = n.get("name", "")
        if name.endswith("root"):
            group = name
        if "mesh" in n:
            for p in j["meshes"][n["mesh"]]["primitives"]:
                v = _acc(j, b, p["attributes"]["POSITION"]).astype(np.float64)
                nr = _acc(j, b, p["attributes"]["NORMAL"]).astype(np.float64)
                f = _acc(j, b, p["indices"]).reshape(-1, 3).astype(np.int64)
                vw = v @ m2[:3, :3].T + m2[:3, 3]
                nw = nr @ np.linalg.inv(m2[:3, :3])
                nw /= np.linalg.norm(nw, axis=1, keepdims=True) + 1e-12
                if np.linalg.det(m2[:3, :3]) < 0:
                    f = f[:, ::-1]
                # Mirror: the sculpts hold weapons in the hand the game calls left.
                vw = vw * [-1, 1, 1]
                nw = nw * [-1, 1, 1]
                f = f[:, ::-1]
                out.append({"name": name, "base": name.split(".")[0], "group": group, "mat": p.get("material", 0),
                            "V": vw, "N": nw, "F": np.ascontiguousarray(f)})
        for c in n.get("children", []):
            walk(c, m2, group)

    for r in j["scenes"][j.get("scene", 0)]["nodes"]:
        walk(r, np.eye(4), "")
    return j, out


# ---------------------------------------------------------------- the body's labels


def _graph(v, f):
    e = np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
    e = np.unique(np.sort(e, axis=1), axis=0)
    w = np.linalg.norm(v[e[:, 0]] - v[e[:, 1]], axis=1)
    n = len(v)
    return coo_matrix((np.r_[w, w], (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), shape=(n, n)).tocsr()


def despike(v, f, w):
    """A lone vertex that follows a different bone from everything around it drags a spike
    out of the surface when that bone moves. Gives such a vertex its neighbours' weights."""
    w = np.array(w, dtype=np.float64)
    if len(f) == 0 or w.ndim != 2:
        return w
    # Vertices at one place count as one (normals split them), so seams don't hide a spike.
    _, weld = np.unique(np.round(v / 1e-5).astype(np.int64), axis=0, return_inverse=True)
    weld = weld.ravel()
    e = np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
    a = np.r_[weld[e[:, 0]], weld[e[:, 1]]]
    b = np.r_[weld[e[:, 1]], weld[e[:, 0]]]
    nw = weld.max() + 1
    for _ in range(2):
        ww = np.zeros((nw, w.shape[1]))
        np.add.at(ww, weld, w)
        ww /= np.maximum(ww.sum(1, keepdims=True), 1e-9)
        dom = ww.argmax(1)
        same = np.zeros(nw)
        np.add.at(same, a, (dom[a] == dom[b]).astype(np.float64))
        count = np.zeros(nw)
        np.add.at(count, a, 1.0)
        mean = np.zeros_like(ww)
        np.add.at(mean, a, ww[b])
        lone = (count >= 3) & (same == 0)
        # Only where the neighbours barely know the bone at all: a blend seam is not a spike.
        share = mean[np.arange(nw), dom] / np.maximum(mean.sum(1), 1e-9)
        lone &= share < 0.2
        if not lone.any():
            break
        fix = lone[weld]
        w[fix] = (mean / np.maximum(mean.sum(1, keepdims=True), 1e-9))[weld[fix]]
    return w


def _smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def body_labels(src_dir):
    """Per body vertex: bone weights, and the distance fields used to find joints."""
    _, parts = read_parts(os.path.join(src_dir, REF + ".glb"))
    body = [p for p in parts if p["base"] == "mhbody"][0]
    v, f = body["V"], body["F"]
    names = ["head", "hand_l", "hand_r", "foot_l", "foot_r"]
    d = dict(zip(names, dijkstra(_graph(v, f), indices=[TIPS[k] for k in names])))
    dh = d["head"]
    cuts = {}
    # The left arm hangs straight in the reference pose; the right is bent round a staff
    # with the fingers curled, so its cuts are set where the distance from the head
    # matches the left's.
    for joint, c in [("elbow", ELBOW), ("shoulder", SHOULDER)]:
        cuts[joint + "_l"] = c
        want = dh[np.abs(d["hand_l"] - c) < 0.012].mean()
        best = min(np.arange(c - 0.12, c + 0.12, 0.004), key=lambda x: abs(dh[np.abs(d["hand_r"] - x) < 0.012].mean() - want))
        cuts[joint + "_r"] = float(best)
    for joint, c in [("knee", KNEE), ("hip", HIP)]:
        cuts[joint + "_l"] = c
        want = dh[np.abs(d["foot_l"] - c) < 0.012].mean()
        best = min(np.arange(c - 0.06, c + 0.06, 0.004), key=lambda x: abs(dh[np.abs(d["foot_r"] - x) < 0.012].mean() - want))
        cuts[joint + "_r"] = float(best)
    w = np.zeros((len(v), len(BONES)))
    for s in ["l", "r"]:
        a = d["hand_" + s]
        farm = 1.0 - _smooth(cuts["elbow_" + s] - ELBOW_B, cuts["elbow_" + s] + ELBOW_B, a)
        arm = 1.0 - _smooth(cuts["shoulder_" + s] - SHOULDER_B, cuts["shoulder_" + s] + SHOULDER_B, a)
        w[:, BI["farm_" + s]] = farm
        w[:, BI["uarm_" + s]] = arm - farm
        leg = d["foot_" + s]
        shin = 1.0 - _smooth(cuts["knee_" + s] - KNEE_B, cuts["knee_" + s] + KNEE_B, leg)
        whole = 1.0 - _smooth(cuts["hip_" + s] - HIP_B, cuts["hip_" + s] + HIP_B, leg)
        w[:, BI["shin_" + s]] = shin
        w[:, BI["thigh_" + s]] = whole - shin
    w[:, BI["head"]] = 1.0 - _smooth(NECK - NECK_B, NECK + NECK_B, dh)
    rest = np.clip(1.0 - w.sum(1), 0.0, 1.0)
    hips = _smooth(SPINE_A, SPINE_B, dh)
    w[:, BI["hips"]] = rest * hips
    w[:, BI["torso"]] = rest * (1.0 - hips)
    w /= w.sum(1, keepdims=True)
    return {"w": w, "d": d, "cuts": cuts, "count": len(v)}


def joints(lab, v):
    """Joint positions for a body in any pose (same vertex numbers as the reference)."""
    d, cuts = lab["d"], lab["cuts"]
    j = {}

    def ring(field, at, half=0.015):
        return v[np.abs(d[field] - at) < half].mean(0)

    for s in ["l", "r"]:
        j["shoulder_" + s] = ring("hand_" + s, cuts["shoulder_" + s] - 0.03)
        j["elbow_" + s] = ring("hand_" + s, cuts["elbow_" + s])
        j["hand_" + s] = v[d["hand_" + s] < 0.10].mean(0)
        knee = ring("foot_" + s, cuts["knee_" + s])
        top = ring("foot_" + s, cuts["hip_" + s] - 0.06)
        j["knee_" + s] = knee
        j["hip_" + s] = top + (top - knee) / np.linalg.norm(top - knee) * 0.07
        j["foot_" + s] = ring("foot_" + s, 0.27, 0.03)
    j["neck"] = ring("head", NECK)
    j["head"] = v[d["head"] < 0.2].mean(0)
    mid = (j["hip_l"] + j["hip_r"]) * 0.5
    spine = j["neck"] - mid
    j["pelvis"] = mid
    j["waist"] = mid + spine * 0.2
    return j


# ---------------------------------------------------------------- mesh helpers


def thin(v, f, density):
    """Thins a mesh to about `density` triangles per square metre of the source (never
    below a floor that keeps small ornaments round). Returns vertices, faces, changed."""
    area = 0.5 * np.linalg.norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), axis=1).sum() / (SCALE * SCALE)
    target = max(area * density, 96.0)
    if target >= len(f) * 0.9:
        return v, f, False
    v2, f2 = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_reduction=float(1.0 - target / len(f)))
    return v2.astype(np.float64), f2.astype(np.int64), True


def smooth_normals(v, f, crease_deg=55.0):
    """Area-weighted vertex normals; vertices are split where faces meet sharper than the
    crease angle so edges stay crisp. Returns v, n, f (v may grow)."""
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    area = np.linalg.norm(fn, axis=1, keepdims=True) + 1e-20
    unit = fn / area
    n = np.zeros_like(v)
    for k in range(3):
        np.add.at(n, f[:, k], fn)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-20
    # Corners whose face disagrees with the smooth normal get their own vertex and normal.
    cosv = np.cos(np.radians(crease_deg))
    new_v, new_n = [v], [n]
    f = f.copy()
    base = len(v)
    extra = {}
    for k in range(3):
        bad = np.where((unit * n[f[:, k]]).sum(1) < cosv)[0]
        for fi in bad:
            vi = f[fi, k]
            key = (vi, tuple(np.round(unit[fi], 1)))
            if key not in extra:
                extra[key] = base + len(extra)
                new_v.append(v[vi][None])
                new_n.append(unit[fi][None])
            f[fi, k] = extra[key]
    return np.vstack(new_v), np.vstack(new_n), f


def subdivide(v, n, f):
    """Splits every triangle in four."""
    edges = {}
    v, n = list(v), list(n)

    def mid(a, b):
        key = (min(a, b), max(a, b))
        if key not in edges:
            edges[key] = len(v)
            v.append((v[a] + v[b]) / 2)
            m = n[a] + n[b]
            n.append(m / (np.linalg.norm(m) + 1e-12))
        return edges[key]

    out = []
    for a, b, c in f:
        ab, bc, ca = mid(a, b), mid(b, c), mid(c, a)
        out += [(a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca)]
    return np.array(v), np.array(n), np.array(out, dtype=np.int64)


def axis_of(pts):
    """Principal axis of a point cloud: centre, unit direction, lowest and highest reach."""
    c = pts.mean(0)
    _, _, vt = np.linalg.svd(pts - c, full_matrices=False)
    ax = vt[0]
    t = (pts - c) @ ax
    return c, ax, t.min(), t.max()


def samples(pts, n=80):
    """The points plus a run along their long axis (tubes only have vertices at the ends)."""
    c, ax, lo, hi = axis_of(pts)
    return np.vstack([pts, c + ax[None, :] * np.linspace(lo, hi, n)[:, None]])


# ---------------------------------------------------------------- one class


def load_sculpt(cls, src_dir, lab):
    """A class's sculpt at game scale, standing on the ground, reshaped and re-posed as the
    game wears it. Returns the glTF json, every part, the body, its weights and its joints."""
    gj, parts = read_parts(os.path.join(src_dir, cls + ".glb"))
    for p in parts:
        p["V"] = p["V"] * SCALE
    body = [p for p in parts if p["base"] == "mhbody"][0]
    assert len(body["V"]) == lab["count"], "body mesh differs from the reference"
    if cls not in MOUNT_OF:
        # Some sculpts stand a little below the ground plane: lift them onto it.
        sink = min(p["V"][:, 1].min() for p in parts if p["base"] in ("mhbody", "boot", "shoe"))
        for p in parts:
            p["V"] = p["V"] - [0.0, sink, 0.0]
    extras.before(cls, parts, SCALE)
    bw = lab["w"]
    j = joints({"d": lab["d"], "cuts": lab["cuts"]}, body["V"] / SCALE)
    j = {k: p * SCALE for k, p in j.items()}
    extras.repose(cls, parts, body, bw, BI, j, SCALE)
    return gj, parts, body, bw, j


def rig_class(cls, src_dir, lab):
    gj, parts, body, bw, j = load_sculpt(cls, src_dir, lab)
    bv = body["V"]
    others = [p for p in parts if p is not body]
    info = {"mount": MOUNT_KIND.get(cls, ""), "main": "l" if cls == "archer" else "r"}
    # Class gear the sculpt didn't come with: tomes, axes, hats (see hero_extras.py).
    others, extra_info = extras.dress(cls, gj, others, body, bw, BI, j, smooth_normals, SCALE)

    # Which parts are the mount: the ones that also appear in the mount's own file.
    mount_parts = []
    if cls in MOUNT_OF:
        _, mp = read_parts(os.path.join(src_dir, MOUNT_OF[cls] + ".glb"))
        keys = cKDTree(np.array([p["V"].mean(0) * SCALE for p in mp]))
        sizes = [len(p["V"]) for p in mp]
        for p in others:
            dist, i = keys.query(p["V"].mean(0))
            if dist < 0.004 and sizes[i] == len(p["V"]):
                mount_parts.append(p)
        mids = set(id(p) for p in mount_parts)
        others = [p for p in others if id(p) not in mids]

    robed = any(p["base"] == "robe" for p in others) or (cls == "dancer")
    seated = cls in MOUNT_OF
    if robed:
        # A long robe hides the legs and the game glides these classes: legs stay with the hips.
        bw = bw.copy()
        for b in ["thigh_l", "shin_l", "thigh_r", "shin_r"]:
            bw[:, BI["hips"]] += bw[:, BI[b]]
            bw[:, BI[b]] = 0.0
    tree = cKDTree(bv)
    # A stiff chest piece sculpted flush with the skin would sink into the thinned body:
    # lift it just clear.
    for p in others:
        if p["base"] == "shell":
            for _ in range(2):       # finer first, so its flat facets can follow the body's curve
                p["V"], p["N"], p["F"] = subdivide(p["V"], p["N"], p["F"])
            dist, idx = tree.query(p["V"])
            out_by = ((p["V"] - bv[idx]) * body["N"][idx]).sum(1)
            p["V"] = p["V"] + body["N"][idx] * np.clip(0.017 * SCALE - out_by, 0.0, None)[:, None]

    def soft_weights(pts, normals=None, allow=None):
        """Weights for cloth from the body under it. Skin facing the same way as the cloth
        counts for more, so a tunic's side doesn't pick up the arm hanging next to it;
        `allow` limits which bones a garment may follow at all."""
        k = 32
        dist, idx = tree.query(pts, k=k)
        sig = dist[:, :1] * 0.6 + 0.012
        g = np.exp(-((dist - dist[:, :1]) / sig) ** 2)
        if normals is not None:
            facing = (body["N"][idx] * normals[:, None, :]).sum(2)
            g = g * (0.02 + np.clip(facing, 0.0, 1.0) ** 2)
        w = (bw[idx] * g[:, :, None]).sum(1)
        if allow is not None:
            mask = np.zeros(len(BONES))
            mask[[BI[b] for b in allow]] = 1.0
            w = w * mask + 1e-6 * mask
        return w / w.sum(1, keepdims=True)

    def rigid_bone(pts):
        w = soft_weights(pts).mean(0)
        return int(np.argmax(w))

    hands = {"l": j["hand_l"], "r": j["hand_r"]}
    main = info["main"]

    # Things held in a hand: weapon groups, and long loose props (staves, bows, crooks).
    held = {}     # key -> {"parts": [...], "bone": name}
    for p in others:
        ext = np.linalg.norm(p["V"].max(0) - p["V"].min(0))
        key = p["group"] or (p["name"] if ext > 0.6 * SCALE and p["base"] in ("tube", "bow", "crook") else "")
        if key and not p.get("bone"):
            held.setdefault(key, {"parts": []})["parts"].append(p)
    for key in list(held):
        h = held[key]
        pts = samples(np.vstack([p["V"] for p in h["parts"]]))
        dl = np.linalg.norm(pts - hands["l"], axis=1).min()
        dr = np.linalg.norm(pts - hands["r"], axis=1).min()
        side = "l" if dl < dr else "r"
        if min(dl, dr) > 0.1 * SCALE and not key.endswith("root"):
            del held[key]      # a scabbard, a quiver's arrows: not in a hand
            continue
        if key.startswith("shield"):
            h["bone"] = "farm_" + side
        elif side == main:
            h["bone"] = "weapon"
        else:
            h["bone"] = "farm_" + side
        h["side"] = side
        h["pts"] = pts
    # The archer's bow: note the tips for the game's own string, and drop the sculpted one.
    drop = set()
    for key, h in held.items():
        if any(p["base"] == "bow" for p in h["parts"]):
            bowp = [p for p in h["parts"] if p["base"] == "bow"][0]
            c, ax, lo, hi = axis_of(bowp["V"])
            ends = [c + ax * lo, c + ax * hi]
            ends.sort(key=lambda e: -e[1])
            info["bow"] = [ends[0].tolist(), ends[1].tolist()]
            for p in others:
                if p["base"] == "tube" and p["group"] == "":
                    e = np.linalg.norm(p["V"].max(0) - p["V"].min(0))
                    c2, ax2, lo2, hi2 = axis_of(p["V"])
                    a, b = c2 + ax2 * lo2, c2 + ax2 * hi2
                    near = min(np.linalg.norm(a - ends[0]) + np.linalg.norm(b - ends[1]), np.linalg.norm(a - ends[1]) + np.linalg.norm(b - ends[0]))
                    if e > 0.7 * (hi - lo) and near < 0.08 * SCALE * 4:
                        drop.add(id(p))
    # Ornaments ride the prop they sit on (a staff's head, a lantern ring): anything clear
    # of the body that touches a held prop, or touches something that does.
    grown = True
    taken = {id(p) for h in held.values() for p in h["parts"]}
    while grown:
        grown = False
        for p in others:
            if id(p) in taken or id(p) in drop or p.get("bone") or p["base"] in SOFT or p["base"] in TO_HEAD or p["base"] in TO_TORSO:
                continue
            if tree.query(p["V"])[0].mean() < 0.06 * SCALE:
                continue
            for h in held.values():
                if cKDTree(h["pts"]).query(p["V"])[0].min() < 0.035 * SCALE:
                    h["parts"].append(p)
                    h.setdefault("extra", []).append(p)
                    h["pts"] = np.vstack([h["pts"], p["V"]])
                    taken.add(id(p))
                    grown = True
                    break
    if "bow" in info:
        # An arrow sculpted into the draw hand goes: the game nocks and looses its own.
        for key in [k for k, h in held.items() if h["side"] != main and not k.startswith("shield")]:
            drop.update(id(p) for p in held[key]["parts"])
            print("  %s: dropped %s from the draw hand" % (cls, key))
            del held[key]
    held_ids = {id(p): h for h in held.values() for p in h["parts"]}
    main_held = [h for h in held.values() if h["bone"] == "weapon"]
    if main_held:
        h = max(main_held, key=lambda x: len(x["pts"]))
        pts = np.vstack([p["V"] for p in h["parts"]])
        c, ax, lo, hi = axis_of(pts)
        # Which end is the business end: where the head, blade or ornament is; failing
        # that, the end further from the hand.
        t0 = (hands[main] - c) @ ax
        tops = [p for p in h["parts"] if p["base"] in ("tip", "axebit", "blade", "poll")] or h.get("extra", [])
        if tops:
            if (np.vstack([p["V"] for p in tops]).mean(0) - c) @ ax < t0:
                ax = -ax
        elif hi - t0 < t0 - lo:
            ax = -ax
        if any(p["base"] == "bow" for p in h["parts"]) and ax[1] < 0:
            ax = -ax      # a bow is carried upper limb up
        info["w_dir"] = ax.tolist()
        edge = np.array([0.0, 0.0, 1.0])
        heads = [p for p in h["parts"] if p["base"] in ("axebit", "blade")]
        if heads:
            hp = np.vstack([p["V"] for p in heads])
            if heads[0]["base"] == "axebit":
                off = hp.mean(0) - c
                edge = off - ax * (off @ ax)
            else:
                _, _, vt = np.linalg.svd(hp - hp.mean(0), full_matrices=False)
                edge = vt[1] if vt[1][2] > 0 else -vt[1]
            edge = edge / (np.linalg.norm(edge) + 1e-9)
        info["w_edge"] = edge.tolist()

    info.update(extra_info)
    # Close the hands on what they hold (see hero_hands.py), then measure from the new skin.
    bw = bw.copy()
    hero_hands.grip(cls, body, others, bw, BI, j, info, lab["hands"])
    bv = body["V"]
    tree = cKDTree(bv)
    hands = {"l": j["hand_l"], "r": j["hand_r"]}
    out = []     # (material, V, N, F, W)

    def add(p, v, n, f, w):
        w = despike(v, f, w)
        if "stripe" in p:
            # Hoops of a second colour: cut the cloth along level lines and deal the bands out.
            band, other = p["stripe"]
            v, n, w, f, which = extras.slice_bands(v, n, w, f, band)
            for mat, sel in ((p["mat"], which % 2 == 0), (other, which % 2 == 1)):
                if sel.any():
                    out.append((mat,) + compact_w(v, n, f[sel], w))
            return
        out.append((p["mat"], v, n, f, w))

    def compact_w(v, n, f, w):
        used = np.unique(f)
        remap = -np.ones(len(v), np.int64)
        remap[used] = np.arange(len(used))
        return v[used], n[used], remap[f], w[used]

    def one_bone(n_verts, bone):
        w = np.zeros((n_verts, len(BONES)))
        w[:, BI[bone] if isinstance(bone, str) else bone] = 1.0
        return w

    # Layers: skin under clothes, hose under a skirt, mail under a tabard. What another
    # garment covers is dropped, so thinning can't make the lower layer poke through.
    soft_parts = [p for p in others if p["base"] in SOFT]

    def outside(q, part):
        """Whether garment `q` lies over garment `part` where the two overlap (two skirts)."""
        dist, idx = cKDTree(q["V"]).query(part["V"])
        near = dist < 0.03 * SCALE
        if near.sum() < 50:
            return False
        return float(np.median(((q["V"][idx] - part["V"]) * part["N"]).sum(1)[near])) > 0.0

    def uncovered(part, reach):
        """Faces of `part` not hidden under a garment worn over it within `reach`."""
        rank = RANK.get(part["base"], 0)
        covers = [q["V"] for q in soft_parts if q is not part and (RANK.get(q["base"], 0) > rank or
                  (RANK.get(q["base"], 0) == rank and part is not body and outside(q, part)))]
        f = part["F"]
        if not covers:
            return f
        ctree = cKDTree(np.vstack(covers))
        v = part["V"]
        dist, idx = ctree.query(v)
        along = ((ctree.data[idx] - v) * part["N"]).sum(1)
        # Under the outer layer, or so close to it that the two would flicker through each other.
        covered = ((dist < reach) & (along > 0.5 * dist)) | (dist < 0.008 * SCALE)
        # Keep a margin: a vertex only counts as covered if its neighbours are too.
        unc = np.zeros(len(v), bool)
        for k in range(3):
            np.logical_or.at(unc, f[:, k], ~covered[f].all(1))
        covered &= ~unc
        return f[~covered[f].all(1)]

    def compact(v, n, f):
        used = np.unique(f)
        remap = -np.ones(len(v), np.int64)
        remap[used] = np.arange(len(used))
        return v[used], n[used], remap[f]

    f = uncovered(body, 0.03 * SCALE)
    used = np.unique(f)
    remap = -np.ones(len(bv), np.int64)
    remap[used] = np.arange(len(used))
    v2, f2, changed = thin(bv[used], remap[f], DENSITY)
    v2, n2, f2 = smooth_normals(v2, f2, 180.0)
    _, near = tree.query(v2)
    add(body, v2, n2, f2, bw[near])

    for p in others:
        if id(p) in drop:
            continue
        v, n, f = p["V"], p["N"], p["F"]
        base = p["base"]
        if base in SOFT:
            f = uncovered(p, 0.02 * SCALE)
            if len(f) == 0:
                continue
            v, n, f = compact(v, n, f)
        v2, f2, changed = thin(v, f, DENSITY)
        if changed:
            v2, n2, f2 = smooth_normals(v2, f2, 180.0 if base in SOFT or base == "bandana" else 55.0)
        else:
            v2, n2, f2 = v, n, f
        to = p.get("bone") or (held_ids[id(p)]["bone"] if id(p) in held_ids else "")
        if to in ("weapon", "weapon_l") and cls not in UNARMED:
            continue     # the game builds the weapon itself, in the tier the hero carries
        if to:
            w = one_bone(len(v2), to)
        elif base in TO_HEAD:
            w = one_bone(len(v2), "head")
        elif base in TO_TORSO:
            w = one_bone(len(v2), "torso")
        elif base in SOFT:
            w = soft_weights(v2, n2, ALLOW.get(base))
        else:
            w = one_bone(len(v2), rigid_bone(v))
        add(p, v2, n2, f2, w)

    # The mount: legs and wings on their own bones, the rest still.
    if mount_parts:
        legs = [p for p in mount_parts if p["base"] == "leg"]
        mount = {"kind": info["mount"], "legs": [], "wings": []}
        leg_piv = []
        if info["mount"] != "wyvern":
            for p in legs:
                top = p["V"][p["V"][:, 1] > p["V"][:, 1].max() - 0.12 * SCALE].mean(0)
                leg_piv.append(top)
            # Game order: front left, front right, back left, back right (left is -X).
            order = sorted(range(len(legs)), key=lambda i: (0 if leg_piv[i][2] > np.mean([q[2] for q in leg_piv]) else 1, leg_piv[i][0]))
            leg_piv = [leg_piv[i] for i in order]
            legs = [legs[i] for i in order]
            mount["legs"] = [q.tolist() for q in leg_piv]
        wing_parts = [p for p in mount_parts if p["base"] in WING_PARTS]
        if wing_parts:
            for sx in (-1.0, 1.0):
                pts = np.vstack([p["V"] for p in wing_parts])
                pts = pts[pts[:, 0] * sx > 0]
                inner = pts[np.abs(pts[:, 0]) < np.abs(pts[:, 0]).min() + 0.05 * SCALE]
                mount["wings"].append(inner.mean(0).tolist())
        wing_tree = cKDTree(np.vstack([p["V"] for p in wing_parts])) if wing_parts else None
        for p in mount_parts:
            v, n, f = p["V"], p["N"], p["F"]
            base = p["base"]
            if wing_tree is not None and base in ("blob", "ring", "tube") and abs(v[:, 0].mean()) > 0.2 * SCALE \
                    and wing_tree.query(v)[0].min() < 0.03 * SCALE:
                base = "membrane"     # a knuckle or claw on the wing goes with the wing
            # The animal itself is cut to planes, each face its own facet; its tack stays round.
            facet = p["base"] in FACETED
            v2, f2, changed = thin(v, f, DENSITY * (0.16 if facet else 0.6))
            if facet:
                v2, n2, f2 = smooth_normals(v2, f2, 9.0)
            elif changed:
                v2, n2, f2 = smooth_normals(v2, f2)
            else:
                v2, n2, f2 = v, n, f
            w = one_bone(len(v2), "mount")
            if base in LEG_PARTS and leg_piv:
                c = v.mean(0)
                i = int(np.argmin([np.hypot(c[0] - q[0], c[2] - q[2]) for q in leg_piv]))
                w = one_bone(len(v2), "mleg%d" % i)
            elif base in WING_PARTS:
                left = v2[:, 0] < 0
                w = np.zeros((len(v2), len(BONES)))
                w[left, BI["wing_l"]] = 1.0
                w[~left, BI["wing_r"]] = 1.0
            add(p, v2, n2, f2, w)
        info["mount_rig"] = mount

    # Solids for the game to keep hands, forearms and weapons out of, measured from the
    # finished model with its clothes on: the trunk (or the whole robe) and each leg as a
    # stack of overlapping ellipsoids, the head, and a mount sliced along its length.
    allv = np.vstack([o[1] for o in out])
    allw = np.vstack([o[4] for o in out])
    dom = np.argmax(allw, axis=1)
    shapes = []

    def stack(mask, axis, lo, hi, step, turns, pad=1.06):
        """Slices the masked points along `axis` between lo and hi into ellipsoids."""
        if hi - lo < step * 0.5:
            return
        n = max(1, int(round((hi - lo) / step)))
        h = (hi - lo) / n
        others = [a for a in range(3) if a != axis]
        for i in range(n):
            a0, a1 = lo + i * h, lo + (i + 1) * h
            pts = allv[mask & (allv[:, axis] >= a0 - h * 0.25) & (allv[:, axis] <= a1 + h * 0.25)]
            if len(pts) < 12:
                continue
            c, r = np.zeros(3), np.zeros(3)
            c[axis], r[axis] = (a0 + a1) / 2, h * 1.1
            for o in others:
                l, u = np.percentile(pts[:, o], 1.5), np.percentile(pts[:, o], 98.5)
                c[o], r[o] = (l + u) / 2, max((u - l) / 2 * pad, 0.01)
            shapes.append({"c": c.tolist(), "r": r.tolist(), "torso": bool(turns and c[1] > j["waist"][1])})

    leg_b = [BI[b] for b in ("thigh_l", "shin_l", "thigh_r", "shin_r")]
    trunk = np.isin(dom, [BI["torso"], BI["hips"]] + (leg_b if robed else []))
    inner = np.abs(allv[:, 0] - j["waist"][0]) < abs(j["shoulder_l"][0] - j["shoulder_r"][0]) * 0.5
    step = 0.075 * SCALE
    crotch = 0.0 if robed else (j["hip_l"][1] - 0.04 * SCALE)
    stack(trunk & (inner | (allv[:, 1] < j["waist"][1])), 1, crotch, j["neck"][1], step, True)
    head = (dom == BI["head"]) & (np.linalg.norm(allv - j["head"], axis=1) < 0.16 * SCALE)
    if head.sum() >= 20:
        lo, hi = np.percentile(allv[head], 2, axis=0), np.percentile(allv[head], 98, axis=0)
        shapes.append({"c": ((lo + hi) / 2).tolist(), "r": ((hi - lo) / 2).tolist(), "torso": True})
    if not robed:
        for s_ in ["l", "r"]:
            leg = np.isin(dom, [BI["thigh_" + s_], BI["shin_" + s_]])
            if leg.any():
                stack(leg, 1, float(allv[leg][:, 1].min()), crotch + step, step * 1.3, False, 1.0)
    mnt = dom == BI["mount"]
    if mnt.sum() > 50:
        stack(mnt, 2, float(np.percentile(allv[mnt][:, 2], 1)), float(np.percentile(allv[mnt][:, 2], 99)), 0.13 * SCALE, False, 1.0)
    info["shape"] = shapes
    # How freely each arm may swing on the walk: an arm resting against the body, or one
    # carrying a shield, would sweep through it.
    half = max([sh["r"][0] for sh in shapes if abs(sh["c"][1] - j["waist"][1]) < 0.12 * SCALE] or [0.09])
    for s_ in ["l", "r"]:
        # Hanging at the side an arm swings freely; a hand held in front of the body can't.
        out_by = (abs(j["hand_" + s_][0] - j["waist"][0]) - half) / SCALE
        swing = float(np.clip(0.15 + out_by / 0.04, 0.15, 1.0))
        if any(h["bone"] == "farm_" + s_ for h in held.values()):
            swing = min(swing, 0.25)
        info["swing_" + s_] = swing
    # Points on each forearm, hand and whatever is strapped to it (a shield, a second
    # blade) for the game to keep clear of the solids: [x, y, z, margin].
    rigid_v = allw.max(axis=1) > 0.999
    for s_ in ["l", "r"]:
        el, hd = j["elbow_" + s_], j["hand_" + s_]
        probes = [list(el + (hd - el) * t) + [r * SCALE] for t, r in ((0.45, 0.034), (0.8, 0.03), (1.08, 0.03))]
        pv = allv[rigid_v & (dom == BI["farm_" + s_])]
        if len(pv):
            ab = hd - el
            t = np.clip((pv - el) @ ab / (ab @ ab), 0.0, 1.15)
            far = np.linalg.norm(pv - (el + t[:, None] * ab), axis=1)
            pv = pv[far > 0.06 * SCALE]
            if len(pv) > 10:
                # Farthest-point sampling: a few points spread over the prop.
                pick = [int(np.argmax(far[far > 0.06 * SCALE]))]
                dmin = np.linalg.norm(pv - pv[pick[0]], axis=1)
                for _ in range(9):
                    pick.append(int(np.argmax(dmin)))
                    dmin = np.minimum(dmin, np.linalg.norm(pv - pv[pick[-1]], axis=1))
                pv = pv[pick]
            probes += [list(q) + [0.006 * SCALE] for q in pv]
        info["probe_" + s_] = [[float(x) for x in q] for q in probes]
    if not robed and not seated:
        # Toe and heel of each foot, so the game can keep the whole sole on the ground.
        for s_ in ["l", "r"]:
            fv = allv[dom == BI["shin_" + s_]]
            if len(fv):
                low = fv[fv[:, 1] < fv[:, 1].min() + 0.02 * SCALE]
                info["sole_" + s_] = [low[np.argmax(low[:, 2])].tolist(), low[np.argmin(low[:, 2])].tolist()]
    if "w_dir" in info and (dom == BI["weapon"]).any():
        wv = allv[dom == BI["weapon"]]
        t = (wv - hands[main]) @ np.array(info["w_dir"])
        info["w_span"] = [float(t.min()), float(t.max())]
    info["joints"] = {k: p.tolist() for k, p in j.items()}
    info["legs"] = not robed
    info["seated"] = seated
    tris = sum(len(o[3]) for o in out)
    write_glb(os.path.join(OUT_DIR, cls + ".glb"), gj, out)
    return info, tris


# ---------------------------------------------------------------- writing


def write_glb(path, src_json, pieces):
    """One skinned mesh, a primitive per material, and a flat skeleton of identity bones."""
    by_mat = {}
    for mat, v, n, f, w in pieces:
        by_mat.setdefault(mat, []).append((v, n, f, w))
    blob = bytearray()
    views, accs, prims = [], [], []

    def push(arr, target=None):
        while len(blob) % 4:
            blob.append(0)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": arr.nbytes, **({"target": target} if target else {})})
        blob.extend(arr.tobytes())
        return len(views) - 1

    def acc(arr, ctype, kind, target=None, minmax=False, normalized=False):
        a = {"bufferView": push(arr, target), "componentType": ctype, "count": len(arr), "type": kind}
        if minmax:
            a["min"] = arr.min(0).tolist()
            a["max"] = arr.max(0).tolist()
        if normalized:
            a["normalized"] = True
        accs.append(a)
        return len(accs) - 1

    mats = []
    for mat in sorted(by_mat):
        vs, ns, fs, ws = [], [], [], []
        base = 0
        for v, n, f, w in by_mat[mat]:
            vs.append(v)
            ns.append(n)
            fs.append(f + base)
            ws.append(w)
            base += len(v)
        v = np.vstack(vs).astype(np.float32)
        n = np.vstack(ns).astype(np.float32)
        f = np.vstack(fs).astype(np.uint32)
        w = np.vstack(ws)
        # The four strongest bones per vertex.
        top = np.argsort(-w, axis=1)[:, :4]
        tw = np.take_along_axis(w, top, axis=1)
        tw[tw < 0.02] = 0.0
        tw /= tw.sum(1, keepdims=True)
        top[tw == 0.0] = 0
        prims.append({"attributes": {"POSITION": acc(v, 5126, "VEC3", 34962, True), "NORMAL": acc(n, 5126, "VEC3", 34962),
                                     "JOINTS_0": acc(top.astype(np.uint8), 5121, "VEC4", 34962),
                                     "WEIGHTS_0": acc(tw.astype(np.float32), 5126, "VEC4", 34962)},
                      "indices": acc(f.reshape(-1), 5125, "SCALAR", 34963), "material": len(mats)})
        m = dict(src_json["materials"][mat])
        m.pop("extensions", None)
        mats.append(m)
    ibm = np.tile(np.eye(4, dtype=np.float32).reshape(1, 16), (len(BONES), 1))
    ibm_acc = acc(ibm, 5126, "MAT4")
    accs[ibm_acc]["type"] = "MAT4"
    nodes = [{"name": "hero", "children": [1, 2]}, {"name": "body", "mesh": 0, "skin": 0},
             {"name": "rig", "children": list(range(3, 3 + len(BONES)))}]
    nodes += [{"name": b} for b in BONES]
    doc = {"asset": {"version": "2.0", "generator": "crown-and-coin rig_heroes"}, "scene": 0, "scenes": [{"nodes": [0]}],
           "nodes": nodes, "meshes": [{"name": "body", "primitives": prims}], "materials": mats,
           "skins": [{"joints": list(range(3, 3 + len(BONES))), "inverseBindMatrices": ibm_acc, "skeleton": 2}],
           "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    js = json.dumps(doc, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    while len(blob) % 4:
        blob.append(0)
    with open(path, "wb") as fh:
        fh.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(js) + 8 + len(blob)))
        fh.write(struct.pack("<I4s", len(js), b"JSON"))
        fh.write(js)
        fh.write(struct.pack("<I4s", len(blob), b"BIN\0"))
        fh.write(blob)


def main():
    src = sys.argv[1]
    want = sys.argv[2:] or CLASSES
    os.makedirs(OUT_DIR, exist_ok=True)
    lab = body_labels(src)
    lab["hands"] = {}
    for side, cls in hero_hands.OPEN.items():
        ref = [p for p in read_parts(os.path.join(src, cls + ".glb"))[1] if p["base"] == "mhbody"][0]
        lab["hands"][side] = hero_hands.labels(ref["V"], ref["F"], lab["d"]["hand_" + side], lab["cuts"], side)
    print("cuts", {k: round(v, 3) for k, v in lab["cuts"].items()})
    rigs_path = os.path.join(OUT_DIR, "rigs.json")
    rigs = json.load(open(rigs_path)) if os.path.exists(rigs_path) else {}
    for cls in want:
        info, tris = rig_class(cls, src, lab)
        old = rigs.get(cls, {})
        if old.get("swing_tuned"):
            # The arm swing found by tools/check_heroes.py --tune outlives a re-rig.
            info.update(swing_l=old["swing_l"], swing_r=old["swing_r"], swing_tuned=True)
        if "wing_range" in old:
            info["wing_range"] = old["wing_range"]
        rigs[cls] = info
        print("%-15s %6d triangles, %4d KB" % (cls, tris, os.path.getsize(os.path.join(OUT_DIR, cls + ".glb")) // 1024))

    def rnd(x):
        if isinstance(x, float):
            return round(x, 4)
        if isinstance(x, list):
            return [rnd(i) for i in x]
        if isinstance(x, dict):
            return {k: rnd(v) for k, v in x.items()}
        return x

    with open(rigs_path, "w") as fh:
        json.dump(rnd(rigs), fh, indent=1, sort_keys=True)
        fh.write("\n")


if __name__ == "__main__":
    main()
