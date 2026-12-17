"""Gear and trim added to the sculpted heroes by tools/rig_heroes.py.

The sculpts arrive with a staff in every caster's hand and a cutlass on the pirate. This
swaps those for what the game's classes carry (a tome each for mage, monk and shaman, two
axes for the pirate) and gives each of them something of their own to be told apart by:
a pointed hat, a halo, antlers, a striped shirt over a broad chest. Everything here is
built from simple solids in the model's own space and handed back as parts like the
sculpt's own, so it is thinned, lit and skinned the same way.
"""
import numpy as np
from scipy.spatial import cKDTree

X, Y, Z = np.eye(3)


# ---------------------------------------------------------------- solids


def _closed(v, f):
    """Turns the faces outward (positive volume)."""
    v = np.asarray(v, float)
    f = np.asarray(f, np.int64)
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    if (a * np.cross(b, c)).sum() < 0:
        f = f[:, ::-1]
    return v, np.ascontiguousarray(f)


def _perp(axis):
    axis = axis / np.linalg.norm(axis)
    u = np.cross(axis, X if abs(axis[0]) < 0.8 else Y)
    u /= np.linalg.norm(u)
    return axis, u, np.cross(axis, u)


def frustum(a, b, r0, r1, seg=12):
    """A capped cone section from a (radius r0) to b (radius r1)."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    ax, u, w = _perp(b - a)
    ang = np.linspace(0, 2 * np.pi, seg, endpoint=False)
    ring = np.cos(ang)[:, None] * u + np.sin(ang)[:, None] * w
    v = np.vstack([a + ring * max(r0, 1e-5), b + ring * max(r1, 1e-5), [a], [b]])
    f = []
    for i in range(seg):
        k = (i + 1) % seg
        f += [(i, k, seg + i), (k, seg + k, seg + i), (2 * seg, k, i), (2 * seg + 1, seg + i, seg + k)]
    return _closed(v, f)


def box(c, half, rot=None):
    rot = np.eye(3) if rot is None else rot
    s = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], float) * half
    v = s @ rot.T + c
    f = [(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)]
    return _closed(v, f)


def ball(c, r, rot=None, seg=10, rings=6):
    """An ellipsoid: r is one radius or three."""
    r = np.ones(3) * r
    v = [[0, 1, 0]]
    for i in range(1, rings):
        t = np.pi * i / rings
        for k in range(seg):
            p = 2 * np.pi * k / seg
            v.append([np.sin(t) * np.cos(p), np.cos(t), np.sin(t) * np.sin(p)])
    v.append([0, -1, 0])
    f = []
    for k in range(seg):
        f.append((0, 1 + k, 1 + (k + 1) % seg))
        f.append((len(v) - 1, 1 + (rings - 2) * seg + (k + 1) % seg, 1 + (rings - 2) * seg + k))
    for i in range(rings - 2):
        for k in range(seg):
            a, b = 1 + i * seg + k, 1 + i * seg + (k + 1) % seg
            f += [(a, a + seg, b), (b, a + seg, b + seg)]
    v = np.array(v) * r
    if rot is not None:
        v = v @ rot.T
    return _closed(v + c, f)


def torus(c, normal, big, small, seg=20, tube=6, squash=1.0):
    """A ring about `normal`; squash flattens it along the second in-plane axis."""
    ax, u, w = _perp(np.asarray(normal, float))
    v, f = [], []
    for i in range(seg):
        a = 2 * np.pi * i / seg
        out = np.cos(a) * u + np.sin(a) * w * squash
        mid = np.asarray(c, float) + out * big
        rad = out / np.linalg.norm(out)
        for k in range(tube):
            b = 2 * np.pi * k / tube
            v.append(mid + (np.cos(b) * rad + np.sin(b) * ax) * small)
    for i in range(seg):
        for k in range(tube):
            a, b = i * tube + k, i * tube + (k + 1) % tube
            a2, b2 = ((i + 1) % seg) * tube + k, ((i + 1) % seg) * tube + (k + 1) % tube
            f += [(a, a2, b), (b, a2, b2)]
    return _closed(v, f)


def slab(outline, origin, ex, ey, thick):
    """A flat plate: a 2-D outline (star-shaped about its middle) in the plane ex, ey."""
    outline = np.asarray(outline, float)
    ez = np.cross(ex, ey)
    n = len(outline)
    mid = outline.mean(0)
    v, f = [], []
    for side in (-0.5, 0.5):
        for p in outline:
            v.append(origin + ex * p[0] + ey * p[1] + ez * thick * side)
        v.append(origin + ex * mid[0] + ey * mid[1] + ez * thick * side)
    for i in range(n):
        k = (i + 1) % n
        f += [(n, i, k), (2 * n + 1, n + 1 + k, n + 1 + i), (i, n + 1 + i, k), (k, n + 1 + i, n + 1 + k)]
    return _closed(v, f)


def join(*solids):
    vs, fs, base = [], [], 0
    for v, f in solids:
        vs.append(v)
        fs.append(f + base)
        base += len(v)
    return np.vstack(vs), np.vstack(fs)


def frame(up, fwd):
    """Columns x, y, z with y along `up` and z as near `fwd` as that allows."""
    y = np.asarray(up, float) / np.linalg.norm(up)
    z = np.asarray(fwd, float) - y * (np.asarray(fwd, float) @ y)
    z /= np.linalg.norm(z)
    return np.column_stack([np.cross(y, z), y, z])


# ---------------------------------------------------------------- the kit


class Kit:
    """Collects new parts and materials for one class."""

    def __init__(self, gj, smooth_normals, scale):
        self.gj = gj
        self.sn = smooth_normals
        self.s = scale
        self.parts = []

    def mat(self, name, rgb, metal=0.0, rough=0.8, glow=None):
        for i, m in enumerate(self.gj["materials"]):
            if m.get("name") == name:
                return i
        m = {"name": name, "pbrMetallicRoughness": {"baseColorFactor": list(rgb) + [1.0], "metallicFactor": metal, "roughnessFactor": rough}}
        if glow is not None:
            m["emissiveFactor"] = list(glow)
        self.gj["materials"].append(m)
        return len(self.gj["materials"]) - 1

    def add(self, name, solid, mat, bone, crease=50.0):
        v, f = solid
        v2, n2, f2 = self.sn(v, f, crease)
        self.parts.append({"name": name, "base": name, "group": "", "mat": mat, "V": v2, "N": n2, "F": f2, "bone": bone})


def head_box(body, bw, head_col):
    """Top of the skull, its middle and its half-widths, from the body's head vertices."""
    hv = body["V"][bw[:, head_col] > 0.9]
    top = hv[:, 1].max()
    crown = hv[hv[:, 1] > top - 0.1 * (top - hv[:, 1].min()) * 4.0]
    lo, hi = crown.min(0), crown.max(0)
    return top, (lo + hi) / 2, (hi - lo) / 2


def remove_staff(parts, body, hand, s):
    """Drops the long staff in `hand` and every ornament fixed to it."""
    tree = cKDTree(body["V"])
    staff = [p for p in parts if p["base"] == "tube" and np.linalg.norm(p["V"].max(0) - p["V"].min(0)) > 0.6 * s
             and np.linalg.norm(p["V"][:, [0, 2]].mean(0) - hand[[0, 2]]) < 0.25 * s]
    if not staff:
        return parts
    gone = {id(p) for p in staff}
    # Sample along the shaft: a tube mesh only has vertices at its ends.
    pts = []
    for p in staff:
        lo, hi = p["V"][np.argmin(p["V"][:, 1])], p["V"][np.argmax(p["V"][:, 1])]
        pts.append(lo + (hi - lo) * np.linspace(0, 1, 60)[:, None])
    pts = np.vstack(pts)
    grown = True
    while grown:
        grown = False
        near = cKDTree(pts)
        for p in parts:
            if id(p) in gone or p["base"] == "mhbody" or len(p["V"]) > 4000:
                continue
            if tree.query(p["V"])[0].mean() < 0.06 * s:
                continue
            if near.query(p["V"])[0].min() < 0.04 * s:
                gone.add(id(p))
                pts = np.vstack([pts, p["V"]])
                grown = True
    return [p for p in parts if id(p) not in gone]


def tome(kit, hand, cover, trim, glow, name="tome"):
    """An open book resting on the casting hand, a mote of its magic over the pages.
    Returns the direction the pages face and the direction of the spine."""
    s = kit.s * 1.25
    up = np.array([0.0, 0.86, -0.5])          # the pages face up and back, toward the reader
    rot = frame(up, [0.0, 0.5, 0.86])
    ex, ey, ez = rot[:, 0], rot[:, 1], rot[:, 2]
    c = hand + np.array([0.0, 0.036, 0.02]) * s
    leather = kit.mat(name + "-cover", cover, 0.0, 0.7)
    metal = kit.mat(name + "-trim", trim, 0.7, 0.35)
    paper = kit.mat("tome-pages", (0.62, 0.54, 0.36), 0.0, 0.9)
    light = kit.mat(name + "-glow", glow, 0.0, 0.4, glow)
    covers, pages, corners = [], [], []
    for side in (-1.0, 1.0):
        tilt = np.radians(14.0) * side      # the two halves rise a little from the spine
        r2 = rot @ np.array([[np.cos(tilt), -np.sin(tilt), 0], [np.sin(tilt), np.cos(tilt), 0], [0, 0, 1]])
        mid = c + r2[:, 0] * side * 0.072 * s
        covers.append(box(mid, np.array([0.074, 0.006, 0.105]) * s, r2))
        pages.append(box(mid + r2[:, 1] * 0.013 * s - r2[:, 0] * side * 0.004 * s, np.array([0.066, 0.009, 0.097]) * s, r2))
        for end in (-1.0, 1.0):
            corners.append(box(mid + r2[:, 0] * side * 0.062 * s + r2[:, 2] * end * 0.093 * s, np.array([0.014, 0.008, 0.014]) * s, r2))
    covers.append(frustum(c - ez * 0.105 * s - ey * 0.004 * s, c + ez * 0.105 * s - ey * 0.004 * s, 0.011 * s, 0.011 * s, 8))
    kit.add(name, join(*covers), leather, "weapon")
    kit.add(name + "pages", join(*pages), paper, "weapon")
    # A ribbon marker down the gutter and over the lower edge.
    corners.append(box(c + ey * 0.02 * s - ez * 0.05 * s, np.array([0.004, 0.002, 0.07]) * s, rot))
    kit.add(name + "trim", join(*corners), metal, "weapon")
    kit.add(name + "glow", ball(c + ey * 0.085 * s, np.array([0.02, 0.026, 0.02]) * s, rot, 8, 5), light, "weapon", 180.0)
    return ey, ez


def axe(kit, hand, direction, edge, bone, name):
    """A broad-bladed boarding axe gripped at `hand`, head toward `direction`, bit toward `edge`."""
    s = kit.s
    d = np.asarray(direction, float) / np.linalg.norm(direction)
    e = np.asarray(edge, float) - d * (np.asarray(edge, float) @ d)
    e /= np.linalg.norm(e)
    wood = kit.mat("axe-haft", (0.09, 0.045, 0.02), 0.0, 0.8)
    steel = kit.mat("axe-steel", (0.34, 0.37, 0.42), 0.9, 0.3)
    wrap = kit.mat("axe-wrap", (0.03, 0.02, 0.015), 0.0, 0.9)
    butt, top = hand - d * 0.12 * s, hand + d * 0.44 * s
    kit.add(name + "haft", join(frustum(butt, top, 0.013 * s, 0.015 * s, 8), ball(butt, 0.02 * s, None, 8, 5)), wood, bone)
    kit.add(name + "wrap", join(*[torus(hand + d * t * s, d, 0.0155 * s, 0.004 * s, 10, 5) for t in (-0.05, -0.025, 0.0, 0.025, 0.05)]), wrap, bone, 180.0)
    # The head: a bearded bit sweeping out from the eye, and a short back spike.
    at = top - d * 0.06 * s
    bit = [(-0.045, 0.012), (-0.02, 0.03), (0.0, 0.125), (-0.03, 0.14), (-0.075, 0.135), (-0.125, 0.115), (-0.105, 0.07), (-0.07, 0.03), (-0.06, 0.012)]
    bit = [(x + 0.06, y) for x, y in bit]
    head = [slab(np.array(bit) * s, at, d, e, 0.012 * s), frustum(at - d * 0.025 * s, at + d * 0.065 * s, 0.021 * s, 0.021 * s, 8),
            frustum(at + d * 0.02 * s - e * 0.015 * s, at + d * 0.02 * s - e * 0.07 * s, 0.014 * s, 0.002 * s, 6)]
    kit.add(name + "head", join(*head), steel, bone, 35.0)
    return d, e


# ---------------------------------------------------------------- reshaping


def burly(parts, s):
    """Broadens the pirate: a deep chest, a thick middle and heavy arms on the same height."""
    for p in parts:
        v = p["V"]
        y = v[:, 1] / s
        keep = np.clip((y - 1.46) / 0.1, 0.0, 1.0)            # the head stays its own size
        legs = np.clip((0.9 - y) / 0.5, 0.0, 1.0)             # and the legs thicken less
        wide = 1.0 + 0.17 * (1 - keep) * (1 - 0.55 * legs)
        deep = 1.0 + 0.24 * (1 - keep) * (1 - 0.6 * legs)
        z0 = 0.02 * s
        gut = np.exp(-((y - 1.12) / 0.16) ** 2) * 0.1 * (v[:, 2] > z0)
        out = v.copy()
        out[:, 0] = v[:, 0] * wide
        out[:, 2] = z0 + (v[:, 2] - z0) * (deep + gut)
        p["V"] = out


def slice_bands(v, n, w, f, band):
    """Cuts a mesh along the level planes y = k * band, so each face lies in one band.
    Returns the new arrays and, per face, the number of its band."""
    v, n, w, f = list(v), list(n), list(w), [tuple(t) for t in f]
    ys = np.array(v)[:, 1]
    for k in range(int(np.floor(ys.min() / band)) + 1, int(np.floor(ys.max() / band)) + 1):
        y0 = k * band
        cache, out = {}, []

        def cut(a, b):
            key = (min(a, b), max(a, b))
            if key not in cache:
                t = (y0 - v[a][1]) / (v[b][1] - v[a][1])
                cache[key] = len(v)
                v.append(v[a] + (v[b] - v[a]) * t)
                m = n[a] + (n[b] - n[a]) * t
                n.append(m / (np.linalg.norm(m) + 1e-12))
                w.append(w[a] + (w[b] - w[a]) * t)
            return cache[key]

        for tri in f:
            up = [v[i][1] >= y0 for i in tri]
            if all(up) or not any(up):
                out.append(tri)
                continue
            lone = up.index(True) if sum(up) == 1 else up.index(False)
            a, b, c = tri[lone], tri[(lone + 1) % 3], tri[(lone + 2) % 3]
            if min(abs(v[a][1] - y0), abs(v[b][1] - y0), abs(v[c][1] - y0)) < 1e-9:
                out.append(tri)
                continue
            p, q = cut(a, b), cut(a, c)
            out += [(a, p, q), (p, b, c), (p, c, q)]
        f = out
    v, n, w, f = np.array(v), np.array(n), np.array(w), np.array(f, dtype=np.int64)
    return v, n, w, f, np.floor(v[f][:, :, 1].mean(1) / band).astype(int)


# ---------------------------------------------------------------- the classes


def before(cls, parts, scale):
    """Changes to the sculpt's own shape, before anything is measured from it."""
    if cls == "pirate":
        burly(parts, scale)


def _turn(a, b):
    """The smallest rotation taking direction a onto direction b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    ax = np.cross(a, b)
    sn, cs = np.linalg.norm(ax), float(a @ b)
    if sn < 1e-8:
        return np.eye(3)
    ax /= sn
    k = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]])
    return np.eye(3) + sn * k + (1 - cs) * (k @ k)


def repose(cls, parts, body, bw, bones, j, s):
    """Moves a limb of the sculpt itself to a new resting pose, before gear is hung on it."""
    if cls != "pirate":
        return
    # The sculpt rests its off hand on the belly, where an axe would lie across the chest:
    # carry that arm like the main one instead, forearm forward at the hip.
    from scipy.spatial import cKDTree
    flip = np.array([-1.0, 1.0, 1.0])
    sh, el, hd = j["shoulder_l"], j["elbow_l"], j["hand_l"]
    el2 = sh + _unit((j["elbow_r"] - j["shoulder_r"]) * flip) * np.linalg.norm(el - sh)
    hd2 = el2 + _unit((j["hand_r"] - j["elbow_r"]) * flip) * np.linalg.norm(hd - el)
    r1 = _turn(el - sh, el2 - sh)
    r2 = _turn(r1 @ (hd - el), hd2 - el2) @ r1
    tree = cKDTree(body["V"].copy())
    wu_all, wf_all = bw[:, bones["uarm_l"]], bw[:, bones["farm_l"]] + (bw[:, bones["weapon_l"]] if "weapon_l" in bones else 0.0)
    bn = body["N"].copy()
    for p in parts:
        if p is body:
            wu, wf = wu_all[:, None], wf_all[:, None]
        elif p["base"] != "sleeve":
            continue    # the sash, coat and shirt front the arm lay against stay where they are
        else:
            # A sleeve follows the skin under it that faces the same way.
            dist, idx = tree.query(p["V"], k=24)
            g = np.exp(-((dist - dist[:, :1]) / (dist[:, :1] * 0.6 + 0.012)) ** 2)
            g = g * (0.02 + np.clip((bn[idx] * p["N"][:, None, :]).sum(2), 0.0, 1.0) ** 2)
            g /= g.sum(1, keepdims=True)
            wu, wf = (wu_all[idx] * g).sum(1), (wf_all[idx] * g).sum(1)
            # A sleeve is all arm, one side or the other: none of it stays with the trunk.
            arms = (bw[:, [bones[b] for b in ("uarm_l", "farm_l", "uarm_r", "farm_r")]].sum(1)[idx] * g).sum(1) + 1e-6
            # (except the cap of the shoulder, which has to keep meeting the shirt)
            k = np.clip((np.linalg.norm(p["V"] - sh, axis=1) - 0.09 * s) / (0.12 * s), 0.0, 1.0)
            wu, wf = wu * (1 - k) + wu / arms * k, wf * (1 - k) + wf / arms * k
            # Stray cuff points that matched the belly instead go with their neighbours.
            f = p["F"]
            e = np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
            e = np.vstack([e, e[:, ::-1]])
            deg = np.maximum(np.bincount(e[:, 0], minlength=len(wu)), 1)
            for _ in range(4):
                mu = np.bincount(e[:, 0], wu[e[:, 1]], len(wu)) / deg
                mf = np.bincount(e[:, 0], wf[e[:, 1]], len(wf)) / deg
                low = (mu + mf) > (wu + wf)
                wu, wf = np.where(low, mu, wu), np.where(low, mf, wf)
            # And everything round the forearm itself is forearm.
            t = ((p["V"] - el) @ (hd - el)) / ((hd - el) @ (hd - el))
            near = np.linalg.norm(p["V"] - (el + np.clip(t, 0, 1.3)[:, None] * (hd - el)), axis=1) < 0.075 * s
            cuff = near & (t > 0.3)
            wu, wf = np.where(cuff, 0.0, wu), np.where(cuff, 1.0, wf)
            wu, wf = wu[:, None], wf[:, None]
        v, n = p["V"], p["N"]
        p["V"] = v * (1 - wu - wf) + (sh + (v - sh) @ r1.T) * wu + (el2 + (v - el) @ r2.T) * wf
        n = n * (1 - wu - wf) + (n @ r1.T) * wu + (n @ r2.T) * wf
        p["N"] = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    j["elbow_l"], j["hand_l"] = el2, hd2


def _unit(v):
    return v / np.linalg.norm(v)


def dress(cls, gj, parts, body, bw, bones, j, smooth_normals, scale):
    """Swaps and adds gear. Returns the new part list and what to note in rigs.json."""
    s = scale
    kit = Kit(gj, smooth_normals, s)
    info = {}
    hand_r, hand_l = j["hand_r"], j["hand_l"]
    top, mid, half = head_box(body, bw, bones["head"])
    bone_white = (0.62, 0.56, 0.44)
    gold = (0.55, 0.36, 0.08)

    if cls in ("mage", "monk", "shaman"):
        parts = remove_staff(parts, body, hand_r, s)
        look = {"mage": ((0.22, 0.02, 0.015), gold, (1.0, 0.45, 0.1)),
                "monk": ((0.58, 0.52, 0.4), gold, (1.0, 0.85, 0.4)),
                "shaman": ((0.05, 0.012, 0.07), bone_white, (0.35, 1.0, 0.25))}[cls]
        up, spine = tome(kit, hand_r, look[0], look[1], look[2], cls + "-tome")
        info.update(w_dir=up.tolist(), w_edge=spine.tolist(), moves=cls + "_tome")

    if cls == "mage":
        # A tall pointed hat in place of the hood: brim, bent crown, a gold band and buckle.
        parts = [p for p in parts if not (p["base"] == "hood" or (p["base"] == "blob" and gj["materials"][p["mat"]].get("name") == "navyhood"))]
        felt = kit.mat("hat-felt", (0.012, 0.02, 0.07), 0.0, 0.85)
        band = kit.mat("hat-band", gold, 0.8, 0.35)
        c = np.array([mid[0], top - 0.03 * s, mid[2] - 0.015 * s])
        tilt = frame([0.0, 1.0, -0.2], Z)
        ax = tilt[:, 1]
        k1 = c + ax * 0.15 * s
        k2 = k1 + (ax * 0.1 + np.array([0, 0, -0.07])) * s
        k3 = k2 + np.array([0.01, 0.03, -0.085]) * s
        hat = [frustum(c - ax * 0.014 * s, c + ax * 0.012 * s, 0.19 * s, 0.11 * s, 18), frustum(c, k1, 0.112 * s, 0.062 * s, 14),
               frustum(k1, k2, 0.062 * s, 0.03 * s, 10), frustum(k2, k3, 0.03 * s, 0.004 * s, 8)]
        kit.add("hat", join(*hat), felt, "head", 60.0)
        kit.add("hatband", join(torus(c + ax * 0.02 * s, ax, 0.108 * s, 0.009 * s, 18, 5),
                                box(c + ax * 0.02 * s + tilt[:, 2] * 0.112 * s, np.array([0.016, 0.016, 0.005]) * s, tilt)), band, "head")
        # Gold cuffs of light at the collar: a clasp on the chest.
        chest = body["V"][(np.abs(body["V"][:, 0] - mid[0]) < 0.03 * s) & (np.abs(body["V"][:, 1] - 1.4 * s) < 0.03 * s)]
        kit.add("clasp", ball(np.array([mid[0], 1.4 * s, chest[:, 2].max() + 0.045 * s]), np.array([0.022, 0.022, 0.008]) * s, None, 8, 5), band, "torso", 180.0)

    if cls == "monk":
        # A halo of beaten gold behind the head, rays between its two rings, and a sun on the chest.
        sun = kit.mat("halo-gold", (0.75, 0.5, 0.1), 0.6, 0.3, (0.5, 0.33, 0.06))
        c = np.array([mid[0], top - 0.075 * s, mid[2] - half[2] - 0.035 * s])
        rays = []
        for i in range(12):
            a = 2 * np.pi * i / 12
            d = np.array([np.cos(a), np.sin(a), 0.0])
            rays.append(frustum(c + d * 0.118 * s, c + d * (0.215 if i % 2 == 0 else 0.18) * s, 0.013 * s, 0.002 * s, 5))
        kit.add("halo", join(torus(c, Z, 0.118 * s, 0.012 * s, 24, 6), torus(c, Z, 0.085 * s, 0.006 * s, 20, 5), *rays), sun, "head", 40.0)
        chest = body["V"][(np.abs(body["V"][:, 0] - mid[0]) < 0.03 * s) & (np.abs(body["V"][:, 1] - 1.2 * s) < 0.03 * s)]
        pc = np.array([mid[0], 1.2 * s, chest[:, 2].max() + 0.04 * s])
        pend = [ball(pc, np.array([0.028, 0.028, 0.007]) * s, None, 10, 5)]
        for i in range(8):
            a = 2 * np.pi * i / 8
            d = np.array([np.cos(a), np.sin(a), 0.0])
            pend.append(frustum(pc + d * 0.026 * s, pc + d * 0.046 * s, 0.006 * s, 0.001 * s, 4))
        kit.add("sun", join(*pend), sun, "torso", 40.0)

    if cls == "shaman":
        # Antlers through the hood, a skull at the belt, and a spray of feathers at the shoulder.
        horn = kit.mat("antler", (0.42, 0.36, 0.26), 0.0, 0.6)
        dark = kit.mat("socket", (0.005, 0.005, 0.005), 0.0, 0.9)
        feather = kit.mat("feather", (0.02, 0.05, 0.035), 0.0, 0.8)
        beams = []
        for sx in (-1.0, 1.0):
            m = np.array([sx, 1.0, 1.0])
            p0 = np.array([mid[0], top - 0.03 * s, mid[2] - 0.01 * s]) + np.array([0.065 * sx, 0, 0]) * s
            p1 = p0 + np.array([0.075, 0.075, -0.015]) * m * s
            p2 = p1 + np.array([0.04, 0.095, 0.02]) * m * s
            p3 = p2 + np.array([-0.03, 0.085, 0.04]) * m * s
            beams += [frustum(p0, p1, 0.024 * s, 0.02 * s, 7), frustum(p1, p2, 0.02 * s, 0.015 * s, 7), frustum(p2, p3, 0.015 * s, 0.003 * s, 6),
                      frustum(p1, p1 + np.array([0.015, 0.07, 0.06]) * m * s, 0.015 * s, 0.003 * s, 6),
                      frustum(p2, p2 + np.array([0.075, 0.04, 0.0]) * m * s, 0.014 * s, 0.003 * s, 6),
                      frustum(p0 + (p1 - p0) * 0.5, p0 + (p1 - p0) * 0.5 + np.array([0.01, 0.01, 0.065]) * m * s, 0.014 * s, 0.003 * s, 6),
                      ball(p1, 0.021 * s, None, 6, 4), ball(p2, 0.016 * s, None, 6, 4)]
        kit.add("antlers", join(*beams), horn, "head", 60.0)
        robe = np.vstack([p["V"] for p in parts if p["base"] in ("robe", "robetop")])
        at = np.array([-0.13 * s, 0.9 * s, 0.0])
        near = robe[(np.abs(robe[:, 0] - at[0]) < 0.03 * s) & (np.abs(robe[:, 1] - at[1]) < 0.03 * s)]
        at[2] = near[:, 2].max() + 0.03 * s
        kit.add("skull", join(ball(at, np.array([0.034, 0.038, 0.036]) * s, None, 10, 6), box(at + np.array([0, -0.038, 0.012]) * s, np.array([0.02, 0.012, 0.018]) * s),
                              frustum(at + np.array([0, 0.035, 0]) * s, at + np.array([0, 0.11, -0.02]) * s, 0.004 * s, 0.004 * s, 5)), horn, "hips", 60.0)
        kit.add("sockets", join(ball(at + np.array([-0.013, 0.004, 0.03]) * s, 0.009 * s, None, 6, 4), ball(at + np.array([0.013, 0.004, 0.03]) * s, 0.009 * s, None, 6, 4)), dark, "hips", 180.0)
        sh = j["shoulder_l"]
        plumes = []
        for i, lean in enumerate((-0.5, -0.15, 0.2)):
            d = np.array([-0.35 + 0.1 * i, 1.0, lean])
            d /= np.linalg.norm(d)
            root = sh + np.array([-0.01 + 0.012 * i, 0.03, -0.02 + 0.02 * i]) * s
            plumes.append(slab(np.array([(0, -0.012), (0.05, -0.02), (0.13, -0.012), (0.16, 0.0), (0.13, 0.012), (0.05, 0.02), (0, 0.012)]) * s * 1.7,
                               root, d, np.cross(d, X) / np.linalg.norm(np.cross(d, X)), 0.004 * s))
        kit.add("feathers", join(*plumes), feather, "torso", 30.0)

    if cls == "pirate":
        # Two axes for the cutlass, a tied bandana for the cap, stripes on the shirt.
        cap = [p for p in parts if p["base"] == "blob" and gj["materials"][p["mat"]].get("name", "").startswith("cloth-")]
        red = cap[0]["mat"] if cap else kit.mat("bandana", (0.25, 0.01, 0.01))
        parts = [p for p in parts if not p["group"].endswith("root") and not any(p is q for q in cap)]
        d, e = axe(kit, hand_r, [0.05, 0.82, 0.57], [0.0, -0.57, 0.82], "weapon", "axe")
        info.update(w_dir=d.tolist(), w_edge=e.tolist())
        d, e = axe(kit, hand_l, [-0.16, 0.8, 0.57], [0.0, -0.57, 0.82], "weapon_l", "axel")
        info.update(w_dir_l=d.tolist(), w_edge_l=e.tolist())
        # The bandana: the top of the skull itself, lifted a finger's width, knotted behind.
        bv, bn, bf = body["V"], body["N"], body["F"]
        line = top - 0.082 * s + 0.36 * (bv[:, 2] - mid[2])
        under = (bw[:, bones["head"]] > 0.9) & (bv[:, 1] > line)
        faces = bf[under[bf].all(1)]
        used = np.unique(faces)
        remap = np.full(len(bv), -1)
        remap[used] = np.arange(len(used))
        kit.parts.append({"name": "bandana", "base": "bandana", "group": "", "mat": red, "bone": "head",
                          "V": bv[used] + bn[used] * 0.016 * s, "N": bn[used], "F": remap[faces]})
        knot = np.array([mid[0] + 0.02 * s, top - 0.125 * s, mid[2] - half[2] - 0.02 * s])
        kit.add("knot", join(ball(knot, np.array([0.03, 0.022, 0.022]) * s, None, 8, 5),
                             ball(knot + np.array([-0.035, -0.012, -0.01]) * s, np.array([0.02, 0.016, 0.016]) * s, None, 8, 5)), red, "head", 180.0)
        for p in parts:
            if p["base"] == "hair":
                hl = top - 0.082 * s + 0.36 * (p["V"][:, 2] - mid[2]) - 0.012 * s
                keep = p["F"][(p["V"][:, 1] < hl)[p["F"]].all(1)]
                used = np.unique(keep)
                remap = np.full(len(p["V"]), -1)
                remap[used] = np.arange(len(used))
                p["V"], p["N"], p["F"] = p["V"][used], p["N"][used], remap[keep]
        navy = kit.mat("shirt-stripe", (0.015, 0.03, 0.1), 0.0, 0.85)
        for p in parts:
            if gj["materials"][p["mat"]].get("name") == "shirt":
                p["stripe"] = (0.045 * s, navy)

    return [p for p in parts if len(p["F"])] + kit.parts, info
