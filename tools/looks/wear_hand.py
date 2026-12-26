"""Gloves: the leather lies on every figure's own hands (wear.py), webbed or clawed as they are, and goes with every finger.

    g.hand = Hands(g, thick=.0022)          # the hands themselves
    g.add(...)                              # a cuff, a plate on the back of the hand: made on the base like anything else

One picture serves all hands. A place on a hand has the same dot on it whoever's it is: how far along it is from the wrist to
the knuckles, how far across from the little finger to the forefinger, and whether it faces out from the back or the palm.
"""
import json
import struct
from functools import lru_cache

import numpy as np

import wear as W
from lib import A

ROOM = dict(back=(.01, .01), palm=(.01, .505))          # Where the two sides lie on the picture, each .485 by .485 of it.
ALONG, ACROSS = (-.75, 2.35), (-1.35, 2.45)               # As much of either as there is of anybody's hand.


@lru_cache(None)
def frame(body, side):
    """The wrist, the ways along, across and out of the back of a hand, and the size of its palm, on a figure at rest."""
    new = W.stand(body)[4]
    at = new["Hand" + side]
    a = new["Middle1" + side] - at
    long = np.linalg.norm(a)
    a = a / long
    b = new["Index1" + side] - new["Little1" + side]
    foot = new["Little1" + side]
    b = b - a * (b @ a)
    wide = np.linalg.norm(b)
    b = b / wide
    c = np.cross(a, b) * (1 if side == "L" else -1)
    return at, foot, a, b, c, long, wide


def flat(body, side, p, n):
    """By triangle and corner: where on the picture. p, n: places and ways by triangle and corner."""
    at, foot, a, b, c, long, wide = frame(body, side)
    u, v = (p - at) @ a / long, (p - foot) @ b / wide
    q = np.stack([(v - ACROSS[0]) / (ACROSS[1] - ACROSS[0]), (u - ALONG[0]) / (ALONG[1] - ALONG[0])], -1).clip(0, 1) * .485
    back = (n.mean(1) @ c) > 0
    return q + np.where(back[:, None, None], ROOM["back"], ROOM["palm"]), back


@lru_cache(None)
def own(body):
    """The figure's own hands off its bare body: places, triangles, ways, weights, and which triangles are the left's."""
    data = (A / "under" / (body + ".glb")).read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    doc, base = json.loads(data[20:20 + size]), 28 + size
    prim = doc["meshes"][0]["primitives"][0]
    names = [doc["nodes"][i]["name"] for i in doc["skins"][0]["joints"]]

    def rows(i):
        q = doc["accessors"][i]
        v = doc["bufferViews"][q["bufferView"]]
        t = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}[q["componentType"]]
        m = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[q["type"]]
        return np.frombuffer(data, t, q["count"] * m, base + v.get("byteOffset", 0) + q.get("byteOffset", 0)).reshape(-1, m)
    p, n, j, w = (rows(prim["attributes"][k]) for k in ("POSITION", "NORMAL", "JOINTS_0", "WEIGHTS_0"))
    t = rows(prim["indices"]).astype(int).reshape(-1, 3)
    full = np.zeros((len(p), len(W.NAMES)))
    for c in range(4):
        i = np.array([W.NAMES.index(names[q]) if names[q] in W.NAMES else 0 for q in j[:, c]])
        np.add.at(full, (np.arange(len(p)), i), w[:, c])
    of = lambda s: full[:, [i for i, q in enumerate(W.NAMES) if q[-1] == s and q.startswith(("Hand", "Index", "Middle", "Ring", "Little", "Thumb"))]].sum(1)
    out = []
    for s in "LR":
        at, _, a, _, _, long, _ = frame(body, s)
        held = of(s) + full[:, W.NAMES.index("Roll2" + s)] * .0
        mine = (held > .30) & ((p - at) @ a > -.10 * long)
        out.append(np.nonzero(mine[t].all(1))[0])
    which = np.concatenate(out)
    t = t[which]
    left = np.arange(len(t)) < len(out[0])
    used, i = np.unique(t, return_inverse=True)
    p, n, full = p[used].astype(float), n[used].astype(float), full[used]
    one = W.together(p, 4)
    whole = np.zeros((one.max() + 1, 3))
    np.add.at(whole, one, n)
    return p, i.reshape(-1, 3), W.unit(whole)[one], full / full.sum(1, keepdims=True), left, which


class Hands:
    def __init__(self, g, thick=.0022, dye=0., metal=0., rough=.8, most=None):
        """most: how many triangles both hands together may have, or as many as the body's own. Puts the anatomy's own hands on the garment, for the painter only: put_on() has each figure's own instead."""
        b = W.base(g.on)
        self.most = most
        self.thick, self.look = thick, dict(dye=dye, metal=metal, rough=rough)
        rest = W.stand(g.on)[0]
        away = b.along > 1.93
        t = b.tris[away[b.tris].all(1)]
        self.t = t
        used, i = np.unique(t, return_inverse=True)
        self.first = len(g.tris)
        g.add(b.p[used] + b.n[used] * thick, i.reshape(-1, 3), *W.flatten(b.p[used], i.reshape(-1, 3)), gap=thick, arm=1, **self.look)
        self.many = len(t)
        n = W.normals(rest, b.tris)
        side = np.where(b.sign[t].mean(1) < 0, "L", "R")
        self.uv = np.zeros((len(t), 3, 2))
        for s in "LR":
            self.uv[side == s] = flat(g.on, s, rest[t[side == s]], n[t[side == s]])[0]

    def rest_(self, g):
        i = np.ones(len(g.tris), bool)
        i[self.first:self.first + self.many] = False
        return i

    def pack(self, g):
        """The hands where they always are, and everything else on the right half of the picture."""
        i = self.rest_(g)
        uv = np.zeros((len(g.tris), 3, 2))
        # pack() lays things on a square; two of them, one above the other, fill what is left.
        if i.any():
            rest = W.pack(g.tris[i], g.corner[i], g.uvs, g.p, g.face["dense"][i], .012)
            uv[i] = rest * .5 + [.5, 0]
        uv[~i] = self.uv
        return uv

    def put_on(self, g, body, v, t, uv, n, w, more):
        i = self.rest_(g)
        p, ht, hn, hw, left, _ = own(body)
        if self.most and len(ht) > self.most:
            lefts = np.zeros(len(p), bool)
            lefts[ht[left]] = True
            _, ht, _, _, kept = W.thinned(p, ht, ht, np.zeros((len(p), 2)), self.most)
            p, hn, hw, left = p[kept], hn[kept], hw[kept], lefts[kept][ht[:, 0]]
        k = W.stand(body)[3]
        q = p + hn * self.thick * (.55 + .45 * k)
        huv = np.zeros((len(ht), 3, 2))
        for s, m in (("L", left), ("R", ~left)):
            huv[m] = flat(body, s, p[ht[m]], hn[ht[m]])[0]
        return (np.r_[v, q], np.r_[t[i], ht + len(v)], np.concatenate([uv[i], huv]), np.concatenate([n[i], hn[ht]]), np.r_[w, hw], np.concatenate([more[i], np.zeros((len(ht), 3, more.shape[2]))]))

    def under(self, body, many):
        """Which triangles of the bare body the leather lies on."""
        out = np.zeros(many, bool)
        out[own(body)[5]] = True
        return out
