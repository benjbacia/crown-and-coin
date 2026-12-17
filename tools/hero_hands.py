"""Closes the sculpted heroes' hands round what they hold.

The sculpts' hands are relaxed, or shut in a fist much tighter than the game's hafts with
the thumb standing clear, so a weapon put in one swallows the fingers. This finds the
fingers on the body mesh (the same mesh in every sculpt, so the fingertips are known
vertex numbers and a finger's joints are the same rings of vertices in every pose), bends
each finger at its three joints until it lies on a haft of the game's thickness, and lays
the thumb over from the other side. It reports where the haft then runs through the hand.
"""
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra

# Fingertips on the body mesh (vertex numbers), forefinger to little finger, by the game's sides.
FINGERS = {"l": [8594, 31043, 31191, 49040], "r": [42724, 2232, 2422, 2616]}
THUMB = {"l": 24591, "r": 42526}
# The sculpts whose hands hang open enough to measure the fingers on.
OPEN = {"l": "fighter", "r": "dancer"}
HAND = 0.185             # from the longest fingertip back to the wrist, on a hand of the usual size
PALM = 0.105             # from the wrist to the knuckles, on the same hand
# Where a finger's joints are, as a share of its length from tip to web: last joint, middle
# joint, knuckle; and how wide the bend at each is spread.
JOINTS = (0.33, 0.68, 1.22)
BAND = (0.1, 0.12, 0.2)
THUMB_JOINTS = (0.4, 0.83, 1.4)
THUMB_BAND = (0.12, 0.16, 0.3)
# The line of a held haft in the palm's frame: (across, forward, out of the palm).
LINE = (0.91, 0.34, -0.23)


def _graph(v, f, keep):
    loc = -np.ones(len(v), np.int64)
    loc[keep] = np.arange(len(keep))
    e = np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
    e = np.unique(np.sort(e[(loc[e] >= 0).all(1)], axis=1), axis=0)
    w = np.linalg.norm(v[e[:, 0]] - v[e[:, 1]], axis=1)
    a, b = loc[e[:, 0]], loc[e[:, 1]]
    n = len(keep)
    return coo_matrix((np.r_[w, w], (np.r_[a, b], np.r_[b, a])), shape=(n, n)).tocsr(), loc, e


def _unit(x):
    return x / (np.linalg.norm(x) + 1e-12)


def _rot(axis, ang):
    """Rotation matrices about `axis` by each angle in `ang` (n, 3, 3)."""
    ang = np.atleast_1d(ang)
    k = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
    return np.eye(3)[None] + np.sin(ang)[:, None, None] * k[None] + (1 - np.cos(ang))[:, None, None] * (k @ k)[None]


def _about(p, c, axis, ang):
    """Each point turned about the line through c along axis by its own angle."""
    return c + np.einsum("nij,nj->ni", _rot(axis, ang), p - c)


def _signed(a, b, axis):
    """The angle from a to b about axis."""
    a = a - axis * (a @ axis)
    b = b - axis * (b @ axis)
    return float(np.arctan2(np.cross(a, b) @ axis, a @ b))


def _turn(a, b):
    """Axis and angle of the smallest rotation taking direction a onto b."""
    a, b = _unit(a), _unit(b)
    ax = np.cross(a, b)
    n = np.linalg.norm(ax)
    if n < 1e-8:
        return np.array([1.0, 0.0, 0.0]), 0.0
    return ax / n, float(np.arctan2(n, a @ b))


def _smooth(x):
    x = np.clip(x, 0.0, 1.0)
    return x * x * (3 - 2 * x)


def labels(v, f, d_ref, cuts, side):
    """Which finger each vertex of an open hand belongs to and how far along it lies.
    Measured once, over the skin of a sculpt whose hand hangs open; the numbers hold for
    the same vertices in every other pose."""
    cut = cuts["elbow_" + side]
    arm = np.where(d_ref < cut + 0.012)[0]
    g, loc, e = _graph(v, f, arm)
    de = dijkstra(g, indices=loc[np.where(np.abs(d_ref - cut) < 0.012)[0]], min_only=True)
    de[~np.isfinite(de)] = 0.0
    dist = dijkstra(g, indices=loc[FINGERS[side] + [THUMB[side]]])
    finger = np.argmin(dist, axis=0)
    # A finger's length: from its tip to the nearest web with a neighbour.
    ea, eb = loc[e[:, 0]], loc[e[:, 1]]
    cross = finger[ea] != finger[eb]
    length = np.zeros(5)
    for k in range(5):
        m = cross & ((finger[ea] == k) | (finger[eb] == k))
        length[k] = np.minimum(dist[k][ea[m]], dist[k][eb[m]]).min()
    s = float(length[:4].mean()) / 0.0735         # this sculpt's size against the usual
    wrist = de.max() - HAND * s
    keep = de > wrist - 0.06 * s
    other = np.sort(dist[:4], axis=0)[0]
    return {"idx": arm[keep], "up": (de[keep] - wrist) / s, "finger": np.where(de[keep] < wrist, -1, finger[keep]),
            "t": dist.min(0)[keep] / length[finger[keep]],
            # Between thumb and forefinger the skin belongs a little to both.
            "thumb": _smooth((other - dist[4])[keep] / (0.3 * length[4]) + 0.5)}


class Hand:
    """One hand of a body in whatever pose it is in: its joints and the palm's frame."""

    def __init__(self, lab, v, side):
        self.lab, self.side = lab, side
        self.idx, self.finger, self.t = lab["idx"], lab["finger"], lab["t"]
        self.measure(v)

    def ring(self, v, k, at, half=0.07):
        return v[self.idx[(self.finger == k) & (np.abs(self.t - at) < half)]].mean(0)

    def measure(self, v):
        self.wrist = v[self.idx[np.abs(self.lab["up"]) < 0.006]].mean(0)
        self.j = [[self.ring(v, k, 0.1)] + [self.ring(v, k, a) for a in JOINTS] for k in range(4)]
        self.tj = [self.ring(v, 4, 0.1)] + [self.ring(v, 4, a) for a in THUMB_JOINTS]
        self.knuckles = np.array([j[3] for j in self.j])
        # The palm is the flat of the hand past the fingers: its thin way is its normal.
        flat = (self.finger >= 0) & (self.finger < 4) & (self.t > 1.3) & (self.lab["up"] > 0.015)
        pv = v[self.idx[flat]]
        self.mid = pv.mean(0)
        n = np.linalg.svd(pv - self.mid, full_matrices=False)[2][2]
        fwd = self.knuckles.mean(0) - self.wrist
        self.s = float(np.linalg.norm(fwd)) / PALM       # game units to this hand's source metre
        self.fwd = _unit(fwd - n * (fwd @ n))
        self.across = _unit(self.knuckles[0] - self.knuckles[3])
        self.across = _unit(self.across - self.fwd * (self.across @ self.fwd))
        # No sculpt's fingers bend backwards: the palm is the side the fingertips lean to.
        n = np.cross(self.across, self.fwd)
        self.palm = n * np.sign(sum((j[0] - j[3]) @ n for j in self.j))
        self.hinge = np.cross(self.fwd, self.palm)

    def bends(self):
        out = []
        for j in self.j:
            segs = [self.fwd, j[2] - j[3], j[1] - j[2], j[0] - j[1]]
            out.append([np.degrees(_signed(segs[i], segs[i + 1], self.hinge)) for i in (2, 1, 0)])
        return np.array(out)       # per finger: last joint, middle joint, knuckle

    def seat(self, radius):
        """Where a haft of this radius lies in the hand: against the palm, in the crook of the knuckles."""
        return self.knuckles.mean(0) + self.palm * (radius + 0.012 * self.s)

    def line(self):
        """The line a haft takes through a fist: slantwise over the palm, as the sculpts held theirs."""
        return _unit(self.across * LINE[0] + self.fwd * LINE[1] + self.palm * LINE[2])


def curl(hand, v, want):
    """Bends the four fingers to the angles in `want` (per finger: last joint, middle joint,
    knuckle, in degrees). Returns the body's new vertices."""
    for _ in range(3):         # bending moves the joints a little: bend, measure, bend again
        v = v.copy()
        now = hand.bends()
        p = v[hand.idx]
        for k in range(4):
            mine = hand.finger == k
            for i in range(3):       # the last joint first: each turn is about a joint not yet moved
                ang = np.radians(want[k][i] - now[k][i])
                w = np.where(mine, 1.0 - _smooth((hand.t - JOINTS[i] + BAND[i]) / (2 * BAND[i])), 0.0)
                sel = w > 0
                p[sel] = _about(p[sel], hand.j[k][i + 1], hand.hinge, w[sel] * ang)
        v[hand.idx] = p
        hand = Hand(hand.lab, v, hand.side)
    return v


def wrap(hand, c, line, reach):
    """The bend at each joint that lays a finger round a haft: every bone in turn swings in
    until its far end is `reach` from the haft's middle line."""
    out = np.zeros((4, 3))
    for k, (tip, last, mid, knuckle) in enumerate(hand.j):
        at, heading = knuckle, hand.fwd
        for i, bone in ((2, np.linalg.norm(mid - knuckle)), (1, np.linalg.norm(last - mid)), (0, np.linalg.norm(tip - last))):
            best = (1e9, 0.0, heading)
            for deg in range(0, 106, 1):
                d = _rot(hand.hinge, np.radians(deg))[0] @ heading
                q = at + d * bone - c
                far = np.linalg.norm(q - line * (q @ line))
                if far <= reach:
                    best = (0.0, float(deg), d)
                    break
                if far < best[0]:
                    best = (far, float(deg), d)
            out[k][i] = best[1]
            heading = best[2]
            at = at + heading * bone
    return out


def thumb(hand, v, c, line, reach):
    """Lays the thumb round the haft from the wrist's side, the other way from the fingers:
    its knuckle and both joints on a circle `reach` from the haft's middle line."""
    e1 = _unit(hand.fwd - line * (hand.fwd @ line))
    e2 = _unit(hand.palm - line * (hand.palm @ line) - e1 * (hand.palm @ e1))
    for _ in range(2):
        hand = Hand(hand.lab, v, hand.side)
        tip, last, knuckle, root = hand.tj
        q = root - c
        x, y = q @ e1, q @ e2
        far = np.hypot(x, y)
        l0 = np.linalg.norm(knuckle - root)
        # The knuckle goes where a circle of its bone's length about the root meets the haft's.
        cosv = np.clip((far * far + reach * reach - l0 * l0) / (2 * far * reach), -1.0, 1.0)
        ang = np.arctan2(y, x) - np.arccos(cosv)
        want = []
        for bone in (0.0, np.linalg.norm(last - knuckle), np.linalg.norm(tip - last)):
            ang -= 2 * np.arcsin(min(bone / (2 * reach), 1.0))
            along = (root - c) @ line
            want.append(c + line * along + (e1 * np.cos(ang) + e2 * np.sin(ang)) * reach)
        v = v.copy()
        p = v[hand.idx]
        mine = hand.finger == 4
        joints = [np.array(k) for k in hand.tj]
        for i in (2, 1, 0):
            axis, turn = _turn(joints[i] - joints[i + 1], want[2 - i] - joints[i + 1])
            w = (1.0 - _smooth((hand.t - THUMB_JOINTS[i] + THUMB_BAND[i]) / (2 * THUMB_BAND[i]))) * (hand.lab["thumb"] if i == 2 else mine)
            sel = w > 0
            p[sel] = _about(p[sel], joints[i + 1], axis, w[sel] * turn)
            r = _rot(axis, turn)[0]
            for k in range(i + 1):
                joints[k] = joints[i + 1] + r @ (joints[k] - joints[i + 1])
        v[hand.idx] = p
    return v


def fist(hand, v, radius):
    """Closes the hand round a haft of the given radius (game units). Returns the body's
    new vertices and the middle of the grip."""
    c, line = hand.seat(radius), hand.line()
    reach = radius + 0.0085 * hand.s        # a finger's bone lies half its thickness off the haft
    out = curl(hand, v, wrap(hand, c, line, reach))
    return thumb(hand, out, c, line, reach), c


def flat(hand, v):
    """Opens the hand to carry a book on the palm. Returns the new vertices and where the book rests."""
    out = curl(hand, v, np.tile(np.array([8.0, 12.0, 6.0]), (4, 1)))
    return out, hand.knuckles.mean(0) - hand.fwd * 0.03 * hand.s + hand.palm * 0.014 * hand.s


def _unit_rows(n):
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-20)


def _normals(v, f):
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    n = np.zeros_like(v)
    for k in range(3):
        np.add.at(n, f[:, k], fn)
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-20)


# How thick the haft is where each class holds its own weapon (game units; see gothic_arms.gd).
HAFT = {"fighter": 0.0105, "brigand": 0.0125, "pirate": 0.0095, "knight": 0.0125, "cavalier": 0.0125, "wyvern_rider": 0.0135,
        "pegasus_knight": 0.0105, "cleric": 0.0125, "troubadour": 0.0125, "archer": 0.013, "myrmidon": 0.0095, "thief": 0.0095}
# What may be worn on a hand or wrist and so turns with it.
WORN = ("gaunt", "ring", "under", "sleeve")
BOOK = ("mage", "monk", "shaman")
TWO_HANDED = ("fighter", "brigand")


def grip(cls, body, parts, bw, bones, j, info, labs):
    """Shapes the hands a class holds its weapon with, turns each to the line the weapon is
    carried on, and hands them to the weapon's bone so they turn with it. Changes the body,
    any glove on it, the weights and the hand joints in place; notes the grips in `info`."""
    if cls not in HAFT and cls not in BOOK:
        return
    from scipy.spatial import cKDTree
    main = info["main"]
    jobs = [(main, "weapon", "w_dir", "w_edge")]
    if "w_dir_l" in info:
        jobs.append(("l", "weapon_l", "w_dir_l", "w_edge_l"))
    elif cls in TWO_HANDED:
        jobs.append(("l", "weapon_l", "w_dir", "w_edge"))
    v0 = body["V"].copy()
    v = v0.copy()
    for side, bone, kd, ke in jobs:
        hand = Hand(labs[side], v, side)
        want = _unit(np.array(info[kd]))
        if cls in BOOK:
            v, c = flat(hand, v)
            # Palm up under the book, fingers along its spine.
            have = (hand.palm, hand.fwd)
            to = (want, _unit(np.array(info[ke])))
        else:
            v, c = fist(hand, v, HAFT[cls])
            have = (hand.line(), hand.palm)
            # The off hand of a two-handed grip takes the haft from the other side.
            to = (want, np.array([1.0, 0.0, 0.0]) if bone == "weapon_l" and kd == "w_dir" else None)
        # Turn the whole hand at the wrist onto the weapon's line.
        axis, ang = _turn(have[0], to[0])
        r = _rot(axis, ang)[0]
        if to[1] is not None:
            a = r @ have[1]
            b = to[1] - to[0] * (to[1] @ to[0])
            r = _rot(to[0], _signed(a, b, to[0]))[0] @ r
        up = hand.lab["up"]
        w = _smooth((up + 0.03) / 0.05)
        idx = hand.idx
        pivot = hand.wrist
        rv = pivot + (v[idx] - pivot) @ r.T
        v[idx] = v[idx] * (1 - w[:, None]) + rv * w[:, None]
        c = pivot + r @ (c - pivot)
        j["hand_" + side] = c
        # A plate or cuff on the hand turns with it (the fingers bend under it).
        tree = cKDTree(v0[idx])
        for p in parts:
            if p["base"] not in WORN:
                continue          # a belt or a skirt the hand hung beside stays where it is
            dist, near = tree.query(p["V"])
            close = dist < 0.012 * hand.s
            if p["base"] == "ring" and close.mean() < 0.5:
                continue
            if close.any():
                q = p["V"][close]
                k = w[near[close]][:, None]
                p["V"][close] = q * (1 - k) + (pivot + (q - pivot) @ r.T) * k
                p["N"][close] = _unit_rows(p["N"][close] * (1 - k) + (p["N"][close] @ r.T) * k)
        if cls not in BOOK:
            info["fist_" + side] = True
            if bone == "weapon_l" and kd == "w_dir":
                info["two_hand"] = True
            if to[1] is None:
                # The weapon's edge leads the knuckles.
                e = r @ hand.fwd
                info[ke] = _unit(e - want * (e @ want)).tolist()
        # The hand goes with the weapon; the wrist shares it with the forearm.
        farm = bones["farm_" + side]
        give = _smooth((up + 0.02) / 0.04)
        bw[idx, bones[bone]] = bw[idx, farm] * give
        bw[idx, farm] *= 1 - give
    body["V"] = v
    body["N"] = _normals(v, body["F"])
