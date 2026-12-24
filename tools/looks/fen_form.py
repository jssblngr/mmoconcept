"""The Fen's own anatomy: one clean, even cat person's head, from which every new Fen face is shaped (24 December).

    python3 tools/looks/fen_form.py            # makes the shared fine head in FEN_CACHE

There is no free anatomy to start a Fen from, so this is one: bone and muscle as solid masses that melt into each
other, then planes, creases and lids cut into them, then a fine even mesh over the whole. Its measures were set beside
the painted Fen woman (how long, how wide, where the eyes are); none of her surface is in it.

Places are centimetres from the point between the eyes, on the figure's own scale: x to the person's left, y up, z
forward. Everything is made on the left half and mirrored, so the skull is even.
"""
import os
from pathlib import Path

import numba
import numpy as np

CACHE = Path(os.environ.get("FEN_CACHE", "/tmp/fen"))
BALL, ROD, LINE = 0, 1, 2                                  # an ellipsoid, a tapering rod, a line of points
JOIN, CUT, SWELL = 0, 1, 2                                 # melt on, take out, raise or press in along a line

EYE = np.array([3.46, -.12, -1.92])                        # the middle of the left eyeball
EYE_R = 2.02
# The opening of the lids, seen from in front: across from the inner corner to the outer, and how high each lid stands.
SLIT_X = np.array([2.02, 2.22, 2.52, 2.96, 3.5, 4.06, 4.56, 4.94, 5.20])
SLIT_UP = np.array([-.80, -.44, -.03, .40, .63, .70, .62, .47, .32])
SLIT_LOW = np.array([-.80, -.95, -1.01, -1.01, -.95, -.80, -.48, -.08, .32])

# An ear: its two feet on the skull and its tip.
EAR_IN, EAR_OUT, EAR_TIP = np.array([2.75, 7.0, -5.6]), np.array([8.0, 1.7, -10.6]), np.array([9.6, 14.3, -8.2])


def turn(pitch=0, yaw=0, roll=0):
    a, b, c = np.radians([pitch, yaw, roll])
    x = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    y = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]])
    z = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
    return y @ x @ z


class Clay:
    def __init__(self):
        self.ops, self.pts = [], []

    def ball(self, at, r, melt, how=JOIN, both=True, **angle):
        self.ops.append([BALL, how, melt, both, *at, *r, *turn(**angle).T.ravel()])

    def rod(self, a, b, ra, rb, melt, how=JOIN, both=True, flat=1.):
        """flat: how much wider it is across than it is deep."""
        self.ops.append([ROD, how, melt, both, *a, *b, ra, rb, flat])

    def line(self, points, much, wide, both=True, only=None, sharp=0.):
        """Raises (or with less than 0, presses in) the surface along a line; points may each have their own share as a
        fourth number. sharp: from a soft swelling (0) to a crease (1)."""
        p = np.array([list(q) + [1.] * (4 - len(q)) for q in points], float)
        self.ops.append([LINE, SWELL, wide, both, len(self.pts), len(p), much, sharp])
        self.pts.extend(p.tolist())

    def arrays(self):
        return np.array([o + [0] * (24 - len(o)) for o in self.ops], float), np.array(self.pts or [[0] * 4], float)


@numba.njit(cache=True, fastmath=True)
def _melt(a, b, k):
    if k <= 0:
        return min(a, b)
    h = max(k - abs(a - b), 0.) / k
    return min(a, b) - h * h * h * k / 6.


@numba.njit(cache=True, fastmath=True)
def _op(o, pts, x, y, z):
    kind = int(o[0])
    if kind == 0:
        dx, dy, dz = x - o[4], y - o[5], z - o[6]
        a = (o[10] * dx + o[11] * dy + o[12] * dz) / o[7]
        b = (o[13] * dx + o[14] * dy + o[15] * dz) / o[8]
        c = (o[16] * dx + o[17] * dy + o[18] * dz) / o[9]
        k0 = np.sqrt(a * a + b * b + c * c)
        k1 = np.sqrt((a / o[7]) ** 2 + (b / o[8]) ** 2 + (c / o[9]) ** 2)
        return k0 * (k0 - 1.) / max(k1, 1e-6)
    if kind == 1:
        f = o[12]
        ax, ay, az, bx, by, bz = o[4] / f, o[5], o[6], o[7] / f, o[8], o[9]
        px, py, pz = x / f - ax, y - ay, z - az
        bx, by, bz = bx - ax, by - ay, bz - az
        t = (px * bx + py * by + pz * bz) / max(bx * bx + by * by + bz * bz, 1e-9)
        t = min(max(t, 0.), 1.)
        return np.sqrt((px - t * bx) ** 2 + (py - t * by) ** 2 + (pz - t * bz) ** 2) - (o[10] + (o[11] - o[10]) * t)
    s, n = int(o[4]), int(o[5])
    best, share = 1e9, 0.
    for i in range(s, s + max(n - 1, 1)):
        j = min(i + 1, s + n - 1)
        bx, by, bz = pts[j, 0] - pts[i, 0], pts[j, 1] - pts[i, 1], pts[j, 2] - pts[i, 2]
        px, py, pz = x - pts[i, 0], y - pts[i, 1], z - pts[i, 2]
        t = (px * bx + py * by + pz * bz) / max(bx * bx + by * by + bz * bz, 1e-9)
        t = min(max(t, 0.), 1.)
        d = (px - t * bx) ** 2 + (py - t * by) ** 2 + (pz - t * bz) ** 2
        if d < best:
            best, share = d, pts[i, 3] + (pts[j, 3] - pts[i, 3]) * t
    d = np.sqrt(best) / o[2]
    soft = np.exp(-d * d)
    keen = np.exp(-1.8 * d)
    return o[6] * share * (soft + (keen - soft) * o[7])


@numba.njit(parallel=True, cache=True, fastmath=True)
def _field(p, ops, pts):
    out = np.empty(len(p))
    for i in numba.prange(len(p)):
        x, y, z = p[i, 0], p[i, 1], p[i, 2]
        f = 1e3
        for k in range(len(ops)):
            o = ops[k]
            d = _op(o, pts, x, y, z)
            how = int(o[1])
            if o[3]:
                e = _op(o, pts, -x, y, z)
                if how == 2:
                    lim = o[6] if o[6] != 0 else 1.
                    d = (d / lim + e / lim - (d / lim) * (e / lim)) * lim
                else:
                    d = _melt(d, e, o[2])
            if how == 0:
                f = _melt(f, d, o[2])
            elif how == 1:
                f = -_melt(-f, d, o[2])
            else:
                f -= d
        out[i] = f
    return out


def melt(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h ** 3 * k / 6


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ---- the head --------------------------------------------------------------------------------------------------------
def masses():
    """Skull, neck, cheekbones, jaw and muzzle. No single one of them is a round ball that shows as one: what makes a
    toy of a cat's head is round cheeks on a round skull, so the planes of brow, bridge, cheekbone and jaw come first."""
    c = Clay()
    c.rod((0, -7.5, -9.2), (0, -13.5, -9.0), 4.65, 4.6, 1, both=False, flat=1.05)                 # neck
    c.rod((0, -13.5, -9.0), (0, -21, -9.4), 4.6, 5.3, 1.5, both=False, flat=1.10)
    c.ball((0, .9, -7.9), (6.8, 6.5, 6.6), 2.5, both=False)                                       # braincase
    c.ball((0, -3.4, -9.3), (6.0, 5.8, 5.6), 3.0, both=False)                                     # back of the head, down to the nape
    c.ball((0, 2.4, -4.5), (5.9, 3.65, 4.7), 2.4, both=False, pitch=-18)                          # forehead
    c.ball((4.45, -2.6, -5.3), (3.8, 3.9, 4.6), 2.8, yaw=6)                                      # cheek: bone above, muscle below
    c.ball((3.1, -4.9, -5.0), (3.0, 3.0, 3.9), 2.6, yaw=8, pitch=8)                               # chewing muscle
    c.ball((4.9, .7, -8.2), (3.0, 3.4, 3.8), 2.2)                                                 # behind the temple, under the ear
    c.rod((0, -1.7, -2.0), (0, -5.1, 1.95), 3.9, 2.55, 2.4, both=False, flat=1.46)                 # snout
    c.rod((0, 2.3, -.75), (0, -3.15, 4.2), 1.30, 1.0, 1.4, both=False, flat=1.55)                 # bridge of the nose, broad and flat on top
    c.ball((.85, -3.0, 3.35), (1.45, .95, 1.6), 1.3, yaw=18, pitch=34)                            # beside the nose: the bridge spreads into it
    c.rod((.75, -8.05, 1.9), (3.1, -6.6, -5.0), 1.50, 2.1, 1.8)                                   # lower jaw
    c.ball((0, -7.85, 2.50), (2.55, 1.7, 1.85), 1.2, both=False)                                   # chin
    c.ball((.75, -6.9, 2.6), (1.75, .75, 1.75), .7, yaw=20)                                       # lower lip
    c.ball((1.45, -5.18, 2.25), (1.78, 1.18, 2.70), 1.3, yaw=24, pitch=12)                           # whisker pads
    return c


def planes(c):
    """What stands out and what falls in between: brow bones, temples, the stop, hollows before the cheekbones."""
    c.line([(1.3, 1.35, .4), (2.7, 1.95, .3), (4.3, 1.95, -.5), (5.7, 1.25, -2.0, .6)], .36, .85)               # brow bone
    c.line([(0, 3.1, .3), (0, 5.2, -1.2)], -.10, 1.2, both=False)                                                # furrow of the forehead
    c.line([(6.2, 2.9, -3.6), (6.8, 1.7, -5.4)], -.30, 1.7)                                                     # temple
    c.line([(1.95, -.6, 1.3), (2.15, -1.7, 1.7), (2.35, -2.9, 2.2)], -.12, .8)                                  # beside the bridge
    c.line([(3.0, -2.3, .8), (4.8, -1.9, -.8), (6.6, -1.2, -3.4, .8), (7.6, -.6, -6.0, .5)], .26, 1.0)          # under the eye, the cheekbone
    c.line([(3.4, -4.0, 1.0), (5.0, -4.3, -.9), (6.2, -4.3, -3.2)], -.12, 1.2)                                  # hollow beneath it
    c.line([(4.9, -6.6, -5.8), (4.2, -7.5, -3.4)], .08, 1.2)                                                    # corner of the jaw
    c.line([(1.7, -9.0, -5.2), (1.8, -14, -5.2), (1.3, -19, -5.2)], .14, 1.0)                                   # cords of the neck
    c.line([(0, -10, -4.3), (0, -18, -4.6)], -.12, .9, both=False)


def lids(p, f):
    """The eyeball's bed, a lid over it, and the opening cut through."""
    side = np.abs(p[:, 0])
    q = np.c_[side, p[:, 1:]] - EYE
    r = np.linalg.norm(q, axis=1)
    f = melt(f, r - (EYE_R + .30), .55)
    # From the middle of the eyeball outward the opening widens a little, so its edge faces forward.
    ahead = np.maximum(q[:, 2] + 1.0, .35) / (EYE_R + 1.0)
    x = EYE[0] + q[:, 0] / ahead ** .35
    y = EYE[1] + q[:, 1] / ahead ** .35
    up, low = np.interp(x, SLIT_X, SLIT_UP), np.interp(x, SLIT_X, SLIT_LOW)
    past = np.maximum(SLIT_X[0] - x, x - SLIT_X[-1])
    gap = np.maximum(np.maximum(y - up, low - y) * .85, past)
    # Over the ball everything goes. Past its inner edge the opening runs down along the nose as a shallow, dark groove.
    deep = .40 + 2.6 * step(q[:, 0], -1.12, -.72)
    open_ = np.maximum(np.maximum(gap, -(q[:, 2] - .15)), np.maximum(-(f + deep), r - (EYE_R + 1.6)))
    f = -melt(-f, open_, .16)
    return f


def sheet(p, feet=(EAR_IN, EAR_OUT), tip=EAR_TIP):
    """An ear as a curved leaf: how far each place is from it."""
    a, b = feet
    q = np.c_[np.abs(p[:, 0]), p[:, 1:]]
    mid = (a + b) / 2
    w = (b - a) / np.linalg.norm(b - a)
    up = tip - mid
    up = up - (up @ w) * w
    tall = np.linalg.norm(up)
    up = up / tall
    n = np.cross(w, up)
    n = n * np.sign(n[2])                                 # the way it opens: ahead and a little out
    q = q - mid
    x, h, d = q @ w, q @ up, q @ n
    half = np.linalg.norm(b - a) / 2
    at = np.clip(h / tall, -.5, 1.06)
    lean = (tip - mid) @ w
    # Its two edges: nearly straight on the inner side, full on the outer.
    rise = np.array([-.5, -.2, 0, .12, .25, .4, .55, .7, .82, .91, .965, 1.0, 1.06])
    inner = np.array([-1.02, -1.02, -1.0, -.94, -.84, -.69, -.525, -.36, -.23, -.14, -.095, -.045, .10])
    outer = np.array([1.05, 1.05, 1.03, 1.02, .98, .89, .75, .555, .37, .225, .145, .055, -.08])
    l = np.interp(at, rise, inner) * half + lean * np.clip(at, 0, 1)
    r = np.interp(at, rise, outer) * half + lean * np.clip(at, 0, 1)
    mx, hw = (l + r) / 2, np.maximum((r - l) / 2, .05)
    s = (x - mx) / hw
    a_ = np.abs(s)
    deep = np.interp(at, [-.5, -.1, .15, .4, .7, 1.0], [2.9, 2.75, 2.35, 1.65, .85, .25])
    # A trough that runs out straight at its edges, so that they are edges and no blades.
    far = np.where(a_ < .75, 1 - (a_ / 1.12) ** 2, 1 - (.75 / 1.12) ** 2 - (a_ - .75) * 2 * .75 / 1.12 ** 2)
    back = -deep * far + .35 * np.clip(at, 0, 1) ** 2
    thick = np.interp(at, [-.5, 0, .3, 1], [.60, .48, .42, .38]) / 2
    slope = np.sqrt(1 + (deep * 2 * np.minimum(a_, .75) / 1.12 ** 2 / hw) ** 2)
    over = np.maximum(np.maximum(l - x, x - r) * .88 * slope, (h - tall) * .8) + thick
    leaf = np.hypot(np.maximum(over, 0), (d - back) / slope) - thick
    return leaf, at, s, d - back


def nose(c):
    """Nose leather and the wings of the nose."""
    c.rod((0, -3.45, 4.95), (0, -4.80, 4.62), .74, .26, .5, both=False, flat=1.50)
    c.ball((.94, -3.74, 4.35), (.58, .46, .95), .55, yaw=26, roll=-20)


# Lines of the face as they are seen from in front: where they lie in depth is asked of the surface itself.
LEATHER = [(0, -3.08), (.7, -3.08), (1.28, -3.28), (1.50, -3.62), (1.26, -4.02), (.78, -4.48), (.34, -4.92), (0, -5.14)]
PARTING = [(0, -5.1), (0, -5.6), (0, -6.1)]
MOUTH = [(0, -6.05), (.6, -6.30), (1.35, -6.55), (2.1, -6.60), (2.7, -6.42, .8), (3.1, -6.24, .4), (3.4, -6.1, .0)]


def ahead(f, points, sink=0.):
    """Places seen from in front, brought to the surface f describes."""
    out = []
    for q in points:
        z = np.linspace(7, -7, 1401)
        v = f(np.c_[np.full(1401, q[0]), np.full(1401, q[1]), z])
        i = int(np.argmax(v < 0))
        at = z[i - 1] + (z[i] - z[i - 1]) * v[i - 1] / (v[i - 1] - v[i])
        out.append((q[0], q[1], at - sink, *(q[2:3] or (1.,))))
    return out


_kept = {}


def base(p):
    """Bones, muscle, nose and ears, before the fine cuts."""
    if "base" not in _kept:
        c = masses()
        planes(c)
        c.ball((3.0, -.25, 1.75), (1.85, 1.08, 1.6), 1.1, CUT, yaw=-16)         # room for the eye beside the nose
        nose(c)
        _kept["base"] = c.arrays()
    return melt(_field(np.ascontiguousarray(p, dtype=float), *_kept["base"]), sheet(p)[0], .95)


def cuts():
    if "cuts" not in _kept:
        d = Clay()
        d.line(ahead(base, LEATHER), -.05, .12, sharp=.5)                       # round the leather a fine step, where fur ends
        # Each nostril a comma, open to the front and curling out to the side.
        a, b, e = (np.array(q[:3]) for q in ahead(base, [(.52, -4.16), (.86, -4.12), (1.14, -3.86)]))
        d.rod(a + [0, 0, .03], a + [.05, .30, -.9], .18, .10, .14, CUT)
        d.line([a, b, [*e, .5]], -.24, .15, sharp=.3)
        d.line(ahead(base, PARTING), -.24, .17, both=False, sharp=.6)           # parting of the upper lip
        d.line(ahead(base, MOUTH), -.40, .20, sharp=.45)
        d.line(ahead(base, [(0, -7.05), (.9, -7.12), (1.7, -7.05, .4)]), .11, .34)   # lower lip
        _kept["cuts"] = d.arrays()
    return _kept["cuts"]


def field(p):
    p = np.ascontiguousarray(p, dtype=float)
    return carve(p, lids(p, base(p)), *cuts())


def carve(p, f, ops, pts):
    """More of the same, on a field that is known already."""
    return _more(p, f, ops, pts)


@numba.njit(parallel=True, cache=True, fastmath=True)
def _more(p, f0, ops, pts):
    out = np.empty(len(p))
    for i in numba.prange(len(p)):
        x, y, z = p[i, 0], p[i, 1], p[i, 2]
        f = f0[i]
        for k in range(len(ops)):
            o = ops[k]
            d = _op(o, pts, x, y, z)
            how = int(o[1])
            if o[3]:
                e = _op(o, pts, -x, y, z)
                if how == 2:
                    lim = o[6] if o[6] != 0 else 1.
                    d = (d / lim + e / lim - (d / lim) * (e / lim)) * lim
                else:
                    d = _melt(d, e, o[2])
            if how == 0:
                f = _melt(f, d, o[2])
            elif how == 1:
                f = -_melt(-f, d, o[2])
            else:
                f -= d
        out[i] = f
    return out


LOW, HIGH = np.array([0, -20.5, -17.5]), np.array([12.2, 15.2, 7.0])


def mesh(cell=.12, of=None):
    """The surface as fine even triangles: first the left half, then its mirror image sewn on."""
    from skimage.measure import marching_cubes
    of = of or field
    n = np.ceil((HIGH - LOW) / cell).astype(int) + 1
    # Only near the surface is it worth asking.
    wide = 6
    m = n // wide + 2
    g = np.stack(np.meshgrid(*[np.arange(k) for k in m], indexing="ij"), -1).reshape(-1, 3)
    far = of(LOW + g * cell * wide + cell * wide / 2).reshape(m)
    near = np.abs(far) < cell * wide * 4                  # generous: beside an ear the field says it is further than it is
    v = np.full(n, 9., np.float32)
    i = np.stack(np.meshgrid(*[np.arange(k) for k in n], indexing="ij"), -1).reshape(-1, 3)
    b = near[tuple((i // wide).T)]
    v[tuple(i.T)] = np.where(far[tuple((i // wide).T)] > 0, 3., -3.)
    v[tuple(i[b].T)] = of(LOW + i[b] * cell)
    v[:, 0, :] = 9.                                       # closed below; the open end is cut away again
    p, t, _, _ = marching_cubes(v, 0., spacing=(cell,) * 3)
    p = p + LOW
    # Onto the true surface.
    thin = 1 - step(_field(p, *_kept["base"]), .10, .45)[:, None]          # a leaf has two sides, and a rim would go to the wrong one
    for _ in range(2):
        d = of(p)
        e = .02
        g = np.stack([(of(p + np.eye(3)[k] * e) - of(p - np.eye(3)[k] * e)) / (2 * e) for k in range(3)], 1)
        g /= np.maximum((g ** 2).sum(1), .2)[:, None]
        go = np.clip(d, -.05, .05)[:, None] * g * thin
        go[p[:, 1] < LOW[1] + cell * 1.5] = 0
        p = p - go
    mid = p[:, 0] < cell * .3
    edge = np.abs(p[:, 0]) < 1e-6
    p[mid, 0] = np.where(edge[mid], 0, p[mid, 0])
    p[p[:, 0] < 1e-4, 0] = 0
    low = p[t][..., 1].max(1) < LOW[1] + cell * 1.6
    t = t[~low]
    use, back = np.unique(t, return_inverse=True)
    p, t = p[use], back.reshape(-1, 3)
    p, t = welded(p, t, cell * .22)
    p = eased(p, t)
    # Mirror and sew.
    k = len(p)
    on = p[:, 0] == 0
    other = np.where(on, np.arange(k), np.cumsum(~on) - 1 + k)
    p = np.r_[p, p[~on] * [-1, 1, 1]]
    t = np.r_[t, other[t][:, ::-1]]
    return p, t


def welded(p, t, short):
    """The grid leaves slivers where the surface passes close by one of its corners. They catch the light wrongly as soon
    as a face is moved, so the shortest edges are drawn together."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    for _ in range(3):
        e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]])
        e = e[np.linalg.norm(p[e[:, 0]] - p[e[:, 1]], axis=1) < short]
        if not len(e):
            break
        n, of = connected_components(coo_matrix((np.ones(len(e)), e.T), (len(p),) * 2), False)
        count = np.bincount(of, minlength=n)
        q = np.stack([np.bincount(of, p[:, k], n) for k in range(3)], 1) / count[:, None]
        q[np.unique(of[p[:, 0] == 0]), 0] = 0                       # what is on the middle line stays on it
        t = of[t]
        t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 2] != t[:, 0])]
        p = q
    use, back = np.unique(t, return_inverse=True)
    return p[use], back.reshape(-1, 3)


def eased(p, t, rounds=20):
    """Takes the stair steps off the rims of ears and lids, where the leaf is hardly thicker than the grid is wide. Smooths
    out and back again (Taubin), so that nothing shrinks."""
    from scipy.sparse import coo_matrix
    e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]])
    e = np.concatenate([e, e[:, ::-1]])
    w = coo_matrix((np.ones(len(e)), e.T), (len(p),) * 2).tocsr()
    w.data[:] = 1
    n = np.asarray(w.sum(1)).ravel()
    far = _field(p, *_kept["base"])
    ear = step(far, .10, .45)
    eye = np.linalg.norm(p - EYE - [-.4, 0, .6], axis=1)
    much = np.maximum(ear, .8 * (1 - step(eye, 2.3, 2.9)))[:, None]
    mid = p[:, 0] == 0
    for _ in range(rounds):
        for k in (.55, -.57):
            p = p + k * much * (w @ p / n[:, None] - p)
            p[mid, 0] = 0
    return p


def normals(p, t):
    n = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    out = np.zeros_like(p)
    for i in range(3):
        for a in range(3):
            out[:, a] += np.bincount(t[:, i], n[:, a], len(p))
    return out / np.maximum(np.linalg.norm(out, axis=1), 1e-12)[:, None]


if __name__ == "__main__":
    import sys
    import time
    T = time.time()
    CACHE.mkdir(parents=True, exist_ok=True)
    p, t = mesh(float(sys.argv[1]) if len(sys.argv) > 1 else .12)
    print("%d places, %d triangles, %.1f s" % (len(p), len(t), time.time() - T))
    np.savez(CACHE / "clay.npz", p=p, t=t)
