#!/usr/bin/env python3
"""Measures the sculpted heroes so gear pieces can be fitted to them.

Reads every assets/heroes/<class>.glb and writes assets/heroes/fit.json: for each class the
box of the vertices that ride each bone, and for each (material, bone) pair its box, centre
mean outward normal and its highest, foremost and rearmost points; how wide and deep the trunk
is at the hem, waist, chest and collar; and the box of a cape if the sculpt wears one.
src/view/hero_kit.gd places plumes, pauldrons, mantles, shield bosses and barding from these
numbers instead of from guesses.

Run after tools/rig_heroes.py changes a model:   python3 tools/fit_heroes.py
Needs: numpy
"""
import glob
import json
import os
import struct

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
DIR = os.path.join(HERE, "..", "assets", "heroes")
CT = {5120: "b", 5121: "B", 5122: "h", 5123: "H", 5125: "I", 5126: "f"}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
MIN_VERTS = 8


def load(path):
    d = open(path, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    off = 20 + n
    bn = struct.unpack("<I", d[off:off + 4])[0]
    return j, d[off + 8:off + 8 + bn]


def acc(j, b, i):
    a = j["accessors"][i]
    bv = j["bufferViews"][a["bufferView"]]
    o = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    dt = np.dtype("<" + CT[a["componentType"]])
    nc = NC[a["type"]]
    st = bv.get("byteStride", 0)
    if st and st != dt.itemsize * nc:
        return np.array([np.frombuffer(b, dt, nc, o + k * st) for k in range(a["count"])])
    return np.frombuffer(b, dt, a["count"] * nc, o).reshape(a["count"], nc)


def r(v):
    return [round(float(x), 4) for x in v]


MANES = ("black", "greymane", "whitemane", "feather", "membrane", "leather-")
EYES = {"horse": ("plain-#0a0806", "plain-#0e0a08"), "pegasus": ("plain-#0a0806", "plain-#0e0a08"),
        "wyvern": ("plain-#ffb040", "plain-#0a0606")}


def measure_mount(parts, hide, rig):
    """Where a mount's face, chest and rump are, for its barding. hide: every vertex of the
    animal's own skin and trappings (manes, wings and tack left out)."""
    kind = rig.get("kind", "horse")
    eye_m, nose_m = EYES.get(kind, EYES["horse"])
    eye = next((p for p in parts if p["b"] == "mount" and p["m"].startswith(eye_m)), None)
    nose = next((p for p in parts if p["b"] == "mount" and p["m"].startswith(nose_m)), None)
    if eye is None or nose is None or len(hide) == 0:
        return None
    e = np.array([0.0, eye["c"][1], eye["c"][2]])
    n = np.array([0.0, nose["c"][1], nose["c"][2]])
    along = (n - e) / np.linalg.norm(n - e)
    face = np.array([0.0, along[2], -along[1]])
    if face[1] < 0:
        face = -face
    mid = hide[np.abs(hide[:, 0]) < 0.02]
    t = (mid - e) @ along
    on = mid[(t > -0.05) & (t < np.linalg.norm(n - e))]
    ridge = float(((on - e) @ face).max()) if len(on) else 0.03
    head = mid[mid[:, 2] > e[2] - 0.12]
    poll = head[head[:, 1].argmax()] if len(head) else e
    legs = rig.get("legs", [])
    wings = rig.get("wings", [])
    if legs:
        fz = max(l[2] for l in legs)
        hz = min(l[2] for l in legs)
        fy = max(l[1] for l in legs)
    else:
        fz = wings[0][2] + 0.1
        hz = wings[0][2] - 0.32
        fy = wings[0][1] - 0.16
    band = mid[(mid[:, 1] > fy - 0.04) & (mid[:, 1] < fy + 0.07) & (mid[:, 2] > fz) & (mid[:, 2] < fz + 0.2)]
    chest = band[band[:, 2].argmax()] if len(band) else np.array([0.0, fy + 0.04, fz + 0.08])
    near = hide[(np.abs(hide[:, 2] - (chest[2] - 0.06)) < 0.025) & (np.abs(hide[:, 1] - chest[1]) < 0.08)]
    chest_w = float(np.abs(near[:, 0]).max()) if len(near) else 0.1
    back = mid[np.abs(mid[:, 2] - (hz - 0.02)) < 0.03]
    rump = back[back[:, 1].argmax()] if len(back) else np.array([0.0, fy + 0.25, hz])
    wide = hide[(np.abs(hide[:, 2] - rump[2]) < 0.03) & (hide[:, 1] > rump[1] - 0.1)]
    rump_w = float(np.abs(wide[:, 0]).max()) if len(wide) else 0.12
    return {"eye": r(e), "nose": r(n), "poll": r([0.0, poll[1], poll[2]]), "ridge": round(ridge, 4),
            "face_w": round(float(eye["hi"][0] - eye["lo"][0]) * 0.5, 4), "chest": r([0.0, chest[1], chest[2]]),
            "chest_w": round(chest_w, 4), "rump": r([0.0, rump[1], rump[2]]), "rump_w": round(rump_w, 4)}


def ornament(mat, lo, hi):
    """Whether a part of the head stands on the skull or helm rather than being it."""
    if mat in ("antler", "halo-gold", "hat-felt", "hat-band", "iris", "pupil", "lash", "browhair", "lip"):
        return True
    if mat.startswith(("eye-", "plain-")):
        return True
    return mat.startswith("cloth-") and hi[0] - lo[0] < 0.03   # a crest


def measure(path, joints, rig):
    j, b = load(path)
    trunk = []
    hide = []
    skull = []
    names = [j["nodes"][n]["name"] for n in j["skins"][0]["joints"]]
    bones = {}
    parts = []
    for m in j["meshes"]:
        for p in m["primitives"]:
            at = p["attributes"]
            pos = acc(j, b, at["POSITION"]).astype(float)
            nrm = acc(j, b, at["NORMAL"]).astype(float) if "NORMAL" in at else np.zeros_like(pos)
            jn = acc(j, b, at["JOINTS_0"])
            wt = acc(j, b, at["WEIGHTS_0"]).astype(float)
            dom = jn[np.arange(len(pos)), wt.argmax(1)]
            mat = j["materials"][p["material"]]["name"]
            for bi in np.unique(dom):
                sel = dom == bi
                q = pos[sel]
                name = names[bi]
                lo, hi = q.min(0), q.max(0)
                if name in bones:
                    bones[name] = (np.minimum(bones[name][0], lo), np.maximum(bones[name][1], hi))
                else:
                    bones[name] = (lo, hi)
                if len(q) < MIN_VERTS:
                    continue
                n = nrm[sel].mean(0)
                ln = float(np.linalg.norm(n))
                part = {"m": mat, "b": name, "k": int(len(q)), "lo": r(lo), "hi": r(hi), "c": r(q.mean(0)),
                        "n": r(n / ln) if ln > 1e-6 else [0, 0, 0], "top": r(q[q[:, 1].argmax()]),
                        "front": r(q[q[:, 2].argmax()]), "back": r(q[q[:, 2].argmin()])}
                parts.append(part)
                if name == "head" and not ornament(mat, lo, hi):
                    skull.append(q)
                if name == "mount" and not mat.startswith(MANES) and not mat.startswith("plain-"):
                    hide.append(q)
                if name in ("torso", "hips"):
                    # A cape hangs well behind the spine and runs a long way down.
                    caped = name == "torso" and lo[2] < joints["neck"][2] - 0.1 and hi[1] - lo[1] > 0.28
                    if caped:
                        part["cape"] = True
                    else:
                        trunk.append(q)
    out = {"bones": {k: [r(v[0]), r(v[1])] for k, v in sorted(bones.items())}, "parts": parts}
    capes = [p for p in parts if p.get("cape")]
    if capes:
        out["cape"] = [r(np.min([p["lo"] for p in capes], 0)), r(np.max([p["hi"] for p in capes], 0))]
    # The trunk's reach at a few heights: [x min, x max, z min, z max] of what rides the torso
    # and hips there, capes left out.
    if trunk:
        q = np.concatenate(trunk)
        sh = (joints["shoulder_l"][1] + joints["shoulder_r"][1]) * 0.5
        waist = joints["waist"][1]
        levels = {"hem": float(q[:, 1].min()) + 0.05, "waist": waist, "chest": waist + (sh - waist) * 0.6, "collar": sh + 0.012}
        girth = {}
        for key, y in levels.items():
            band = q[np.abs(q[:, 1] - y) < 0.012]
            if len(band) >= 8:
                # Trimmed, so a strap end or a scabbard doesn't count as the body.
                x0, x1 = np.percentile(band[:, 0], [3, 97])
                z0, z1 = np.percentile(band[:, 2], [3, 97])
                girth[key] = r([x0, x1, z0, z1, y])
        out["girth"] = girth
    # The skull or helm without what stands on it: its top, and its reach at the brow and
    # a little above ([x min, x max, z min, z max, y]), for bands, crowns and crests.
    if skull:
        q = np.concatenate(skull)
        hy = joints["head"][1]
        head = {"top": r(q[q[:, 1].argmax()])}
        for key, y in (("brow", hy + 0.016), ("crown", hy + 0.04)):
            y = min(y, float(q[:, 1].max()) - 0.012)
            band = q[np.abs(q[:, 1] - y) < 0.008]
            if len(band) >= 8:
                head[key] = r([band[:, 0].min(), band[:, 0].max(), band[:, 2].min(), band[:, 2].max(), y])
        out["head"] = head
    if hide and rig:
        mount = measure_mount(parts, np.concatenate(hide), rig)
        if mount:
            out["mount"] = mount
    return out


def main():
    out = {}
    rigs = json.load(open(os.path.join(DIR, "rigs.json")))
    for path in sorted(glob.glob(os.path.join(DIR, "*.glb"))):
        cls = os.path.splitext(os.path.basename(path))[0]
        out[cls] = measure(path, rigs[cls]["joints"], rigs[cls].get("mount_rig"))
    with open(os.path.join(DIR, "fit.json"), "w") as f:
        json.dump(out, f, separators=(",", ":"), sort_keys=True)
        f.write("\n")
    print("measured %d heroes" % len(out))


if __name__ == "__main__":
    main()
