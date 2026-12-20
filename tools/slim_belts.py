#!/usr/bin/env python3
"""Flattens the tube-like belts and sashes on the sculpted heroes into bands.

The belt on the fighter and brigand and the sash on the pirate and myrmidon were modelled as
round tubes standing off the waist, which read as tyres from the game's camera. This draws
each one's outer surface in toward its inner one, in place in assets/heroes/<class>.glb, so
it lies against the body as a strap: same height, about a third as thick.

    python3 tools/slim_belts.py            # all the belts listed in BELTS
    python3 tools/slim_belts.py --dry-run  # say what it would do

Safe to run twice: a belt already thinner than THIN of its radius is left alone.
Needs: numpy, scipy
"""
import json
import os
import struct
import sys

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

HERE = os.path.dirname(os.path.abspath(__file__))
DIR = os.path.join(HERE, "..", "assets", "heroes")
# class, material, vertices in the ring (to tell it from boots and straps of the same leather)
BELTS = [("fighter", "leather-#2a1a10", 400), ("brigand", "leather-#2a1a10", 400),
         ("pirate", "sash", 400), ("myrmidon", "sash", 341)]
KEEP = 0.35     # how much of the tube's radial thickness stays
THIN = 0.09     # radial thickness over outer radius below which a belt counts as done


def main():
    dry = "--dry-run" in sys.argv
    for cls, mat, count in BELTS:
        path = os.path.join(DIR, cls + ".glb")
        d = bytearray(open(path, "rb").read())
        n = struct.unpack("<I", d[12:16])[0]
        j = json.loads(d[20:20 + n])
        bin0 = 20 + n + 8
        done = False
        for p in j["meshes"][0]["primitives"]:
            if j["materials"][p["material"]]["name"] != mat:
                continue
            acc = j["accessors"][p["attributes"]["POSITION"]]
            bv = j["bufferViews"][acc["bufferView"]]
            assert acc["componentType"] == 5126 and not bv.get("byteStride"), "plain float positions expected"
            off = bin0 + bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
            v = np.frombuffer(bytes(d[off:off + acc["count"] * 12]), "<f4").reshape(-1, 3).astype(np.float64)
            ia = j["accessors"][p["indices"]]
            ibv = j["bufferViews"][ia["bufferView"]]
            ioff = bin0 + ibv.get("byteOffset", 0) + ia.get("byteOffset", 0)
            it = {5121: "u1", 5123: "<u2", 5125: "<u4"}[ia["componentType"]]
            f = np.frombuffer(bytes(d[ioff:ioff + ia["count"] * np.dtype(it).itemsize]), it).reshape(-1, 3).astype(np.int64)
            _, inv = np.unique(np.round(v / 1e-5).astype(np.int64), axis=0, return_inverse=True)
            inv = inv.ravel()
            g = inv[f]
            m = coo_matrix((np.ones(len(g) * 3), (np.r_[g[:, 0], g[:, 1], g[:, 2]], np.r_[g[:, 1], g[:, 2], g[:, 0]])),
                           shape=(inv.max() + 1,) * 2)
            _, lab = connected_components(m, directed=False)
            for c in np.unique(lab):
                sel = np.flatnonzero(lab[inv] == c)
                if len(sel) != count:
                    continue
                lo, hi = v[sel].min(0), v[sel].max(0)
                ctr, half = (lo + hi) / 2, (hi - lo) / 2
                if half[1] > 0.5 * min(half[0], half[2]):
                    continue        # not a ring lying flat
                # Each vertex by how far out it is, 1 at the outer edge of the ring.
                u = (v[sel, 0] - ctr[0]) / half[0]
                w = (v[sel, 2] - ctr[2]) / half[2]
                rho = np.hypot(u, w)
                inner = rho.min()
                if 1.0 - inner < THIN:
                    print("%s %s: already a band (%.0f%% thick)" % (cls, mat, (1 - inner) * 100))
                    done = True
                    continue
                new = inner + (rho - inner) * KEEP
                v[sel, 0] = ctr[0] + u / rho * new * half[0]
                v[sel, 2] = ctr[2] + w / rho * new * half[2]
                print("%s %s: %.1f cm thick tube drawn in to %.1f cm" % (cls, mat, (1 - inner) * min(half[0], half[2]) / 0.00455, (1 - inner) * KEEP * min(half[0], half[2]) / 0.00455))
                done = True
                if not dry:
                    d[off:off + acc["count"] * 12] = v.astype("<f4").tobytes()
        if not done:
            print("%s %s: no ring of %d vertices found" % (cls, mat, count))
        elif not dry:
            open(path, "wb").write(bytes(d))


if __name__ == "__main__":
    main()
