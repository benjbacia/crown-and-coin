#!/usr/bin/env python3
"""Measures each sculpted hero's face and writes it to assets/heroes/fit.json as "face".

The sculpts carry eyes, lashes and brows as slivers a few millimetres across, which break up
into specks at the size the game draws a head. HeroKit._face draws clean features over them
instead, and needs to know where: this reads the places off the sculpt itself.

    python3 tools/fit_faces.py            # every class in fit.json
    python3 tools/fit_faces.py mage monk  # only these

For each class: the centre and size of each eyeball, the line of each brow, the tip of the
nose (found on the skin's own profile down the middle of the face) and the mouth under it, and the
colours of iris, brow and skin. Which classes hide a feature behind a helm, a mask or a beard
is HeroKit's to say (FACELESS, MOUTHLESS). Rerun after a sculpt changes. Needs: numpy
"""
import json
import os
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
DIR = os.path.join(HERE, "..", "assets", "heroes")
KINDS = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def load(cls):
    d = open(os.path.join(DIR, cls + ".glb"), "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    bin0 = 20 + n + 8
    out = {}
    for p in j["meshes"][0]["primitives"]:
        acc = j["accessors"][p["attributes"]["POSITION"]]
        bv = j["bufferViews"][acc["bufferView"]]
        off = bin0 + bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
        v = np.frombuffer(d[off:off + acc["count"] * 12], "<f4").reshape(-1, 3).astype(np.float64)
        mat = j["materials"][p["material"]]
        col = mat.get("pbrMetallicRoughness", {}).get("baseColorFactor", [1, 1, 1, 1])[:3]
        name = mat["name"]
        if name in out:
            out[name] = (np.vstack([out[name][0], v]), col)
        else:
            out[name] = (v, col)
    return out


def named(parts, stem):
    for name, (v, col) in parts.items():
        if name == stem or name.startswith(stem + "-"):
            return v, col
    return None, None


def measure(cls):
    parts = load(cls)
    eyes, _ = named(parts, "eye")
    if eyes is None:
        return None
    mid = float(np.median(eyes[:, 0]))
    out = {}
    side = {}
    for s, pick in (("l", eyes[:, 0] > mid), ("r", eyes[:, 0] <= mid)):
        e = eyes[pick]
        c = (e.min(0) + e.max(0)) / 2
        side[s] = [float(c[0]), float(c[1]), float(e[:, 2].max())]
        out["eye_" + s] = [round(x, 4) for x in side[s]]
    ipd = abs(side["l"][0] - side["r"][0])
    eye_y = (side["l"][1] + side["r"][1]) / 2
    cx = (side["l"][0] + side["r"][0]) / 2
    out["eye_r"], out["eye_l"] = out["eye_r"], out["eye_l"]
    out["ipd"] = round(ipd, 4)
    brows, brow_col = named(parts, "browhair")
    if brows is not None:
        out["brow_y"] = round(float(np.median(brows[:, 1])), 4)
        out["brow_color"] = [round(c, 3) for c in brow_col]
    iris, iris_col = named(parts, "iris")
    if iris is not None:
        out["iris_color"] = [round(c, 3) for c in iris_col]
    skin, skin_col = named(parts, "skin")
    out["skin_color"] = [round(c, 3) for c in skin_col]
    # Down the middle of the face: the nose is where the skin stands furthest forward under the
    # eyes, the mouth the first hollow under that.
    strip = skin[(np.abs(skin[:, 0] - cx) < ipd * 0.12) & (skin[:, 1] < eye_y) & (skin[:, 1] > eye_y - ipd * 1.6)
                 & (skin[:, 2] > side["l"][2] - ipd)]
    ys = np.linspace(eye_y - ipd * 0.25, eye_y - ipd * 1.5, 26)
    prof = np.array([strip[np.abs(strip[:, 1] - y) < ipd * 0.06][:, 2].max(initial=-1e9) for y in ys])
    ok = prof > -1e8
    nose_i = int(np.argmax(np.where(ok & (ys > eye_y - ipd * 0.9), prof, -1e9)))
    out["nose"] = [round(cx, 4), round(float(ys[nose_i]), 4), round(float(prof[nose_i]), 4)]
    # The mouth and the nostrils are pockets in the skin: skin that lies behind the face's own
    # front surface. The mouth is the fullest row of pocket under the nose, the nostrils the
    # pocket at the nose's base.
    mid = skin[(np.abs(skin[:, 0] - cx) < ipd * 0.3) & (skin[:, 2] > side["l"][2] - ipd * 0.6)]
    rows = np.linspace(float(ys[nose_i]) + ipd * 0.1, float(ys[nose_i]) - ipd * 1.2, 53)
    step = abs(rows[1] - rows[0])
    count, fronts = [], []
    for y in rows:
        row = mid[np.abs(mid[:, 1] - y) < step]
        fz = row[:, 2].max() if len(row) else -1e9
        fronts.append(fz)
        count.append(int(((row[:, 2] < fz - 0.0025) & (row[:, 2] > fz - 0.02)).sum()) if len(row) else 0)
    count = np.array(count)
    low = rows < float(ys[nose_i]) - ipd * 0.35
    if count[low].max(initial=0) >= 4:
        mi = int(np.flatnonzero(low)[np.argmax(count[low])])
        mouth_y = float(rows[mi])
    else:
        mouth_y = float(ys[nose_i]) - ipd * 0.6
    high = ~low
    ni = int(np.flatnonzero(high)[np.argmax(count[high])])
    out["nostril"] = [round(cx, 4), round(float(rows[ni]), 4), round(float(fronts[ni]), 4)]
    lips = skin[(np.abs(skin[:, 0] - cx) < ipd * 0.1) & (np.abs(skin[:, 1] - mouth_y) < ipd * 0.1)
                & (skin[:, 2] > side["l"][2] - ipd)]
    mz = float(lips[:, 2].max()) if len(lips) else float(prof[nose_i]) - ipd * 0.3
    out["mouth"] = [round(cx, 4), round(mouth_y, 4), round(mz, 4)]
    lip, _ = named(parts, "lip")
    if lip is not None:
        # The sculpt has the line of the lips as its own sliver: the mouth is exactly there.
        out["mouth"] = [round(float((lip[:, 0].min() + lip[:, 0].max()) / 2), 4), round(float(np.median(lip[:, 1])), 4),
                        round(float(lip[:, 2].max()), 4)]
        out["mouth_w"] = round(float(lip[:, 0].max() - lip[:, 0].min()) / 2, 4)
    return out


def main():
    path = os.path.join(DIR, "fit.json")
    fit = json.load(open(path))
    for cls in sys.argv[1:] or sorted(fit):
        face = measure(cls)
        if face is None:
            print("%s: no eyes in the sculpt" % cls)
            continue
        fit[cls]["face"] = face
        print("%-15s eyes %.1f cm apart, nose %.1f cm proud, mouth %.1f cm under the eyes"
              % (cls, face["ipd"] / 0.00455, (face["nose"][2] - face["eye_l"][2]) / 0.00455,
                 ((face["eye_l"][1] + face["eye_r"][1]) / 2 - face["mouth"][1]) / 0.00455))
    json.dump(fit, open(path, "w"), separators=(",", ":"))


if __name__ == "__main__":
    main()
