"""The two shapes every set needs for the legs, to build on: a pair of close trousers, and a boot (wear.py).

Trousers stay inside the plain ones from the hips up (gap 8 mm or less there), because every tunic, jerkin and shirt is made to lie
clear of those. Below, they go into any boot by themselves (Garment.tuck). A boot ends between wear.LOW and 0.42 m on the base.

    rows, gaps, ys = boot(b, "leather", .36)
    pair(g, rows, gaps, rough=.7)
"""
import numpy as np
from scipy.spatial import ConvexHull

import wear as W
from under_fit import smooth
from wear_paint import sheet as painting, swollen


def trousers(b, sheet, low=.112, high=1.02, gap=.007, hips=.006, swell=1.):
    """Places, triangles, corners, layout and gap of a pair of trousers, turned in at the ankles and the waist. swell: how far they
    follow the painted outline, by height if a function."""
    p, y = b.p, b.p[:, 1]
    f = np.minimum(np.where(b.arm > .3, -1, high - y), y - low)
    q, t, c, uv, _, (n, side) = W.clipped(p, b.tris, b.corner, b.uvs, f, (b.n, b.sign))
    keep = W.joined_up(q, t, 1)
    t, c = t[keep], c[keep]
    g = gap + (hips - gap) * smooth(.80, .92, q[:, 1])
    q = W.relaxed(q + n * g[:, None], t, b.skin, g, 24)
    leg = smooth(.80, .70, q[:, 1])
    q = swollen(q, t, sheet, b.name, "leg", only=leg * (swell(q[:, 1]) if callable(swell) else swell))
    q = W.relaxed(q, t, b.skin, g, 5, .35)
    q2, t2, c2, more = W.turned_in(q, t, c, .008)
    return q2, t2, c2, uv, np.r_[g * .8, np.full(len(more), .001)]


def boot(b, sheet, top=.36, gap=.006, toe=.012, sole=.016, wide=1., turns=36, lip=.012):
    """One boot for his right foot, as rows of places all round from the inside of its top down to the ground: rows, gap and how high up
    each row is. W.sewn(rows) sews it, ground() closes it below, and W.mirrored() makes the other. The shaft is as wide as painted (wide: how
    much of that), the foot goes round all toes in one. gap: off the skin. toe: how much room there is over the toes."""
    s = painting(sheet, b.name)
    mine = (b.arm < .3) & (b.sign > 0)
    q = W.sprinkle(b.p, b.tris[mine[b.tris].all(1)], size=.0025)[0]
    a = np.arange(turns) * 2 * np.pi / turns
    a = a - .25 * np.sin(2 * a)                                             # More of them round the toes and the heel, which are far out.
    way = np.stack([np.sin(a), -np.cos(a)], 1)                              # 0 in front, on round his right.
    front = (1 + np.cos(a)) / 2
    ys = np.r_[np.linspace(top, .13, 7), .105, .085, .070, .058, .047, .037, .028, sole, sole - .001, 0]

    def slice_(y, r=.004):
        n = q[abs(q[:, 1] - y) < r][:, [0, 2]]
        mid = (n.min(0) + n.max(0)) / 2
        return n, mid

    def hull(n, mid):
        h = n[ConvexHull(n).vertices]
        d = np.roll(h, -1, 0) - h
        m = W.unit(np.stack([d[:, 1], -d[:, 0]], 1))
        far = ((h - mid) * m).sum(1)
        m, far = m * np.sign(far)[:, None], abs(far)
        g = way @ m.T
        return np.where(g > 1e-6, far[None] / np.maximum(g, 1e-6), 9).min(1)
    rows = []
    for i, y in enumerate(ys):
        # The upper comes down to the toes a little higher than they are.
        n, mid = slice_(max(min(y, 9) - toe * float(smooth(.085, .055, y)), .006))
        r = hull(n, mid)
        out = np.full(turns, gap)
        if y > .10:
            x = [q_ for v in ("front", "back") for q_ in s.edges(v, y) if q_[0] > .02]
            if x:
                e = np.median([(q_[1] - q_[0]) / 2 for q_ in x]) - np.ptp(n[:, 0]) / 2
                out += np.clip(e * wide - gap, 0, .05) * float(smooth(.10, .14, y))
        r = r + out + .004 * (y <= sole)
        # Evened out, but never so that a heel comes through.
        r = np.maximum(np.convolve(np.r_[r[-2:], r, r[:2]], [.1, .2, .4, .2, .1], "valid"), r - .002)
        rows.append(np.stack([mid[0] + r * way[:, 0], np.full(turns, y), mid[1] + r * way[:, 1]], 1))
    rows = np.array(rows)
    # Its top is turned in, so that nobody looks down behind it.
    inner = rows[:1] - np.stack([way[:, 0], 0 * a, way[:, 1]], 1)[None] * lip + [0, -.014, 0]
    rows = np.concatenate([inner, rows])
    ys = np.r_[top - .014, ys]
    return rows, np.where(ys < .06, -1, gap * .7), ys


def ground(rows):
    """The flat of the sole: closes the last of some rows."""
    ring = rows[-1]
    p = np.r_[ring, ring.mean(0)[None]]
    n = len(ring)
    t = np.stack([np.arange(n), np.full(n, n), (np.arange(n) + 1) % n], 1)
    return p, t[:, ::-1], t[:, ::-1], p[:, [0, 2]]


def pair(g, rows, gaps, **look):
    """A boot and its mirror on a garment, soles and all. Gives the first corner of each of the four pieces."""
    p, t, c, uv = W.sewn(rows)
    t, c = W.facing(p, t, c, p.mean(0))
    at = []
    for q in ((p, t, c, uv), W.mirrored(p, t, c, uv)):
        at.append(g.add(*q, gap=np.repeat(gaps, rows.shape[1]), arm=0, **look))
    for q in (ground(rows), W.mirrored(*ground(rows))):
        at.append(g.add(*q, gap=-1, arm=0, dense=.3, **look))
    return at
