"""What a Frosk may wear along the head in place of a fin: python3 frosk_crest.py [thoom_m] [thoom_f] [31 33 34]

  31  a row of soft bumps, brow to nape
  33  a short fringe of skin
  34  the two folds that run back from a common frog's eyes

They keep the numbers of three fins that go, because saved travellers hold numbers. Each piece has two shapes: as it
lies on the painted head (number 0) and, as "Even", on the middle one of the five Frosk crowns. frosk_build.py asks
`fit()` for the small move from there to each head. Coloured by the same grey sheet and one tint as the fins
(hair_crest.py). Needs numpy, scipy and bpy, and the painted figures in the game folder.
"""
import sys
from functools import lru_cache

import numpy as np
from scipy.optimize import least_squares
from scipy.spatial import cKDTree

from face_glb import meshes
from lib import A, pm

N_ = 41                                     # places along a line over the head
BESIDE = (-.045, 0., .045)                  # the lines a crown is known by: how far aside, in metres
# On a Frosk's own head, in its centimetres: the middle of the turn, and the angles a crest runs between: 0 ahead, 90 up.
TURN = dict(at=(0., -1.0, -2.6), first=62, last=176)
SKIN = (0, 416, 320, 96)                    # smooth skin on crest.png
SHEET = 512.


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def step(x, a, b):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Crown:
    """A line over the middle of a head, brow to nape, and the skin beside it, in the game's metres."""

    def __init__(self, line, up, side, onto):
        self.line, self.side, self.onto = line, side, onto
        self.up = up
        self.along = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]

    def at(self, t, aside):
        """Places on the skin, straight out of it, and back along the head: t 0 at the brow, 1 at the nape."""
        t, aside = np.broadcast_arrays(np.asarray(t, float), np.asarray(aside, float))
        k = t * (N_ - 1)
        get = lambda q: np.stack([np.interp(k, np.arange(N_), q[:, i]) for i in range(3)], -1)
        up = unit(get(self.up))
        p, n = self.onto(get(self.line) + aside[..., None] * self.side, up)
        back = get(np.gradient(self.line, axis=0))
        back = unit(back - (back * n).sum(-1, keepdims=True) * n)
        return p, n, back


@lru_cache(None)
def painted(name):
    """The painted head's crown. It looks a little aside, and the woman's is what is left when her fin is taken off."""
    from hair_crest import Crest
    c = Crest(name)
    a, b = c.h.spec["ridge"]
    P, N, _, _ = c.along(a, min(b, 172), N_)
    line, up, side = c.h.back(P), unit(c.h.way(N)), unit(c.h.way(np.array([[1., 0, 0]])))[0]
    path = A / "hair" / (name + "_bald.glb")
    skull = [(p, t) for _, p, t in meshes(path)] if path.exists() else [(lambda m: (m[5], m[3]))(pm.load(A / (name + ".glb")))]
    P, Q = [], []
    w = np.random.default_rng(0).dirichlet((1, 1, 1), 12)
    for p, t in skull:
        n = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
        P.append(np.einsum("kc,tcu->tku", w, p[t]).reshape(-1, 3))
        Q.append(np.repeat(unit(n), 12, 0))
    P, Q = np.concatenate(P), np.concatenate(Q)
    tree = cKDTree(P)

    def onto(p, up):
        shape = p.shape
        p, up = p.reshape(-1, 3).copy(), up.reshape(-1, 3)
        for _ in range(5):
            d, i = tree.query(p, 24)
            w = np.exp(-(d / .006) ** 2 / 2) * np.maximum((Q[i] * up[:, None]).sum(-1), .02) + 1e-9
            w /= w.sum(1, keepdims=True)
            n = unit((Q[i] * w[..., None]).sum(1))
            p -= n * (((p[:, None] - P[i]) * n[:, None]).sum(-1) * w).sum(1)[:, None]
        return p.reshape(shape), n.reshape(shape)
    return Crown(line, up, side, onto)


def frosk(F, body):
    """The crown of one Frosk, whose two sides are alike."""
    size, at, turn = .01 * body.get("size", 1.0), np.array(body["at"]), np.array([-1, 1, -1.])
    a = np.radians(np.linspace(TURN["first"], TURN["last"], 200))
    way = np.stack([0 * a, np.sin(a), np.cos(a)], 1)
    near, far = np.zeros(200), np.full(200, 30.)
    for _ in range(40):
        mid = (near + far) / 2
        out = F.inside(np.array(TURN["at"]) + way * mid[:, None]) > 0
        near, far = np.where(out, near, mid), np.where(out, mid, far)
    p = np.array(TURN["at"]) + way * near[:, None]
    long = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    p = np.stack([np.interp(np.linspace(0, long[-1], N_), long, p[:, k]) for k in range(3)], 1)
    line = p * turn * size + at

    def onto(q, up):
        shape = q.shape
        q = F.onto(((q.reshape(-1, 3) - at) / size) * turn, turns=6)
        return (q * turn * size + at).reshape(shape), unit(F.slope(q) * turn).reshape(shape)
    return Crown(line, unit(F.slope(p) * turn), np.array([1., 0, 0]), onto)


@lru_cache(None)
def middle(name):
    """The middle one of the five crowns, and the move that brings the painted crown to it."""
    from frosk_build import form_of, person
    five = [frosk(form_of(*person("%s_%d" % (name, k))), person("%s_%d" % (name, k))[1]) for k in range(1, 6)]
    line, up = np.mean([c.line for c in five], 0), unit(np.mean([c.up for c in five], 0))

    def onto(p, u):
        # The middle of the five skins, straight out of the middle line.
        got = [c.onto(p, u) for c in five]
        return p + u * np.mean([((g[0] - p) * u).sum(-1) for g in got], 0)[..., None], unit(np.mean([g[1] for g in got], 0))
    mean = Crown(line, up, np.array([1., 0, 0]), onto)
    was = painted(name)
    return mean, best(was, mean, stiff=1000)


def lines(c):
    t = np.linspace(.03, .97, 28)
    got = [c.at(t, a) for a in BESIDE]
    return np.stack([g[0] for g in got], 1).reshape(-1, 3), np.stack([g[1] for g in got], 1).reshape(-1, 3)


def best(a, b, stiff):
    """The turn, the shift and the size that bring crown a to crown b: a 3 x 3 and what is added. How far a place is off
    the skin counts; how far along it, hardly."""
    (p, _), (q, n) = lines(a), lines(b)
    from scipy.spatial.transform import Rotation
    mid = p.mean(0)
    rough = np.arctan2(a.side[2], a.side[0])

    def move(x):
        # Along, up and across may differ in size and lean a little: a flatter crown wants a flatter piece.
        s = np.array([[1 + x[6], 0, 0], [0, 1 + x[7], x[9]], [0, x[9], 1 + x[8]]])
        m = s @ Rotation.from_rotvec(x[:3] / 10).as_matrix() @ Rotation.from_rotvec([0, rough, 0]).as_matrix()
        return m, mid + x[3:6] - m @ mid

    def miss(x):
        m, t = move(x)
        d = (p @ m.T + t - q) * 1000
        return np.r_[(d * n).sum(1), d.ravel() * .12, unit(m @ a.side)[1:] * 1000, x[6:] * 12 * stiff]
    m, t = move(least_squares(miss, np.zeros(10)).x)
    return m, t


def fit(F, body, name):
    """For face.gd: three rows of four that bring every piece from the painted head to this one."""
    mean, (m, t) = middle(name)
    own = frosk(F, body)
    r, s = best(mean, own, stiff=1)
    T = np.linspace(.10, .94, 30)
    left = [np.abs(((mean.at(T, a)[0] @ r.T + s - own.at(T, a)[0]) * own.at(T, a)[1]).sum(-1)) * 1000 for a in BESIDE]
    print("crests: along the middle they miss the crown by %.1f mm at most, beside it by %.1f" % (left[1].max(), max(left[0].max(), left[2].max())))
    return np.c_[r @ m, r @ t + s]


# ---- the pieces ------------------------------------------------------------------------------------------------

class Piece:
    """Places told by where on the crown they are, so that the same piece can be laid on any head."""

    def __init__(self):
        self.t, self.aside, self.off, self.way, self.tri, self.uv, self.shade, self.sway, self.n = [], [], [], [], [], [], [], [], 0

    def add(self, t, aside, off, way, tri, uv, shade, sway=0.):
        """off and way: across the head, straight out of it, and back along it. off in metres."""
        k = len(off)
        x, y, w, h = SKIN
        self.t.append(np.broadcast_to(t, k)), self.aside.append(np.broadcast_to(aside, k)), self.off.append(np.array(off, float)), self.way.append(unit(np.array(way, float)))
        uv = np.array(uv, float)
        self.uv.append(np.c_[(x + 2 + (w - 4) * (uv[:, 0] % 1.0001)) / SHEET, (y + h - 2 - (h - 4) * np.clip(uv[:, 1], 0, 1)) / SHEET])
        self.shade.append(np.broadcast_to(shade, k)), self.sway.append(np.broadcast_to(sway, k)), self.tri.append(np.array(tri, int) + self.n)
        self.n += k

    def on(self, crown):
        t, aside, off, way = np.concatenate(self.t), np.concatenate(self.aside), np.concatenate(self.off), np.concatenate(self.way)
        p, n, back = crown.at(t, aside)
        across = unit(np.cross(back, n)) * np.sign((np.cross(back, n) * crown.side).sum(-1, keepdims=True))
        turn = lambda q: q[:, :1] * across + q[:, 1:2] * n + q[:, 2:] * back
        return p + turn(off), unit(turn(way)), p


def bumps(name, rng):
    """Soft bumps, never two alike: large ones along the middle and small ones strewn beside them."""
    c, k = Piece(), 1.25 if name == "thoom_m" else 1.
    long = painted(name).along[-1]

    def bump(t, aside, r, tall, sides):
        rings = [(1.0, -.45), (.93, .16), (.62, .72)]
        a = np.arange(sides) * 2 * np.pi / sides + rng.uniform(0, 6)
        egg = 1 + .10 * np.sin(2 * a + rng.uniform(0, 6))
        off, way, uv, shade = [], [], [], []
        at = rng.uniform(0, .8, 2)
        for q, h in rings:
            off.append(np.stack([np.sin(a) * r * q * egg, 0 * a + h * tall, np.cos(a) * r * q * 1.18 + .20 * r * max(h, 0)], 1))
            way.append(np.stack([np.sin(a), 0 * a + (.35 if h < .5 else 1.1), np.cos(a)], 1))
            uv.append(np.stack([at[0] + .16 * np.sin(a) * q, .5 + .4 * np.cos(a) * q], 1))
            shade.append(np.full(sides, .62 if h < 0 else .88 if h < .5 else 1.1))
        off.append([[0, tall, .22 * r]]), way.append([[0, 1, .1]]), uv.append([[at[0], .5]]), shade.append([1.2])
        tri = []
        for j in range(2):
            for i in range(sides):
                p, q = j * sides + i, j * sides + (i + 1) % sides
                tri += [[p, q, q + sides], [p, q + sides, p + sides]]
        tri += [[2 * sides + i, 2 * sides + (i + 1) % sides, 3 * sides] for i in range(sides)]
        c.add(t, aside, np.concatenate(off), np.concatenate(way), tri, np.concatenate(uv), np.concatenate(shade))
    n = 12
    for i in range(n):
        f = i / (n - 1)
        big = (.0050 + .0052 * np.sin(np.pi * (.10 + .80 * f)) ** 1.2) * k * rng.uniform(.88, 1.12)
        bump(.05 + .90 * f + rng.uniform(-.008, .008), rng.uniform(-.0012, .0012) * k, big, big * .95, 9)
    for i in range(18):
        f = rng.uniform(.06, .94)
        big = rng.uniform(.0022, .0038) * k
        bump(f, (1 if i % 2 else -1) * rng.uniform(.013, .026) * k, big, big * .8, 6)
    return c


def fringe(name, rng):
    """A low fold of skin with soft lobes, each falling a little to one side and back."""
    c, k = Piece(), 1.25 if name == "thoom_m" else 1.
    n = 17
    for i in range(n):
        f = i / (n - 1)
        swell = np.sin(np.pi * (.10 + .80 * f)) ** .9
        tall, half, thick = (.008 + .012 * swell) * k * rng.uniform(.82, 1.15), (.0050 + .0022 * swell) * k, .0024 * k
        side, back = (1 if i % 2 else -1) * rng.uniform(.25, .60), rng.uniform(.30, .65)
        rows, sides = 7, 8
        a = np.arange(sides) * 2 * np.pi / sides
        off, way, uv, shade, sway = [], [], [], [], []
        mid, at = np.array([0, -.0045 * k, 0]), rng.uniform(0, .8)
        for j in range(rows):
            v = (j / (rows - 1)) ** .8
            up = unit(np.array([side * v * 1.1, 1.0, back * (.35 + v)]))
            if j:
                mid = mid + up * (tall + .0045 * k) / (rows - 1)
            wide = half * np.sqrt(max(1 - (max(v - .66, 0) / .345) ** 2, 0)) * (1 - .20 * step(v, .0, .4) + .34 * step(v, .4, .8))   # broad at the root, a round end
            across = unit(np.cross(up, [0, 0, 1.0]))
            along = np.cross(across, up)
            t = thick * (1 - .45 * v) * (1 if j < rows - 1 else .3)
            o = np.sin(a)[:, None] * across * t + np.cos(a)[:, None] * along * max(wide, .0005)
            off.append(mid + o), way.append(np.sin(a)[:, None] * across * 1.0 + np.cos(a)[:, None] * along * .45 + up * .25)
            uv.append(np.stack([at + .10 * np.cos(a), np.full(sides, .06 + .88 * v)], 1)), shade.append(np.full(sides, .58 + .62 * v)), sway.append(np.full(sides, .30 * v ** 1.6))
        tri = []
        for j in range(rows - 1):
            for m in range(sides):
                p, q = j * sides + m, j * sides + (m + 1) % sides
                tri += [[p, q, q + sides], [p, q + sides, p + sides]]
        tri += [[(rows - 1) * sides, (rows - 1) * sides + m, (rows - 1) * sides + m + 1] for m in range(1, sides - 1)]
        c.add(.05 + .90 * f, 0., np.concatenate(off), np.concatenate(way), tri, np.concatenate(uv), np.concatenate(shade), np.concatenate(sway))
    return c


def folds(name, rng):
    """Two soft ridges, from behind the eyes to the nape, drawing together as they go."""
    c, k = Piece(), 1.25 if name == "thoom_m" else 1.
    n, a = 34, np.radians([-100, -62, -25, 25, 62, 100])
    t = np.linspace(.20, .97, n)
    f = np.linspace(0, 1, n)
    ends = step(f, 0, .12) * (1 - step(f, .80, 1))
    bead = 1 + .10 * np.sin(f * 41) + .06 * np.sin(f * 67 + 1)
    for side in (-1, 1):
        aside = side * (.052 - .016 * f) * k
        half, tall = (.0036 + .0046 * ends) * k, (.0008 + .0068 * ends * bead) * k
        off = np.stack([np.sin(a)[None] * half[:, None], np.cos(a)[None] * tall[:, None] - .0015 * k, np.zeros((n, len(a)))], -1)
        way = np.stack([np.broadcast_to(np.sin(a), (n, len(a))), np.broadcast_to(np.cos(a) + .3, (n, len(a))), np.zeros((n, len(a)))], -1)
        uv = np.stack([np.broadcast_to((.05 + .9 * f)[:, None], (n, len(a))), np.broadcast_to(np.linspace(.1, .9, len(a)), (n, len(a)))], -1)
        shade = np.broadcast_to(np.array([.60, .92, 1.14, 1.14, .92, .60]), (n, len(a)))
        m = len(a)
        tri = [q for i in range(n - 1) for j in range(m - 1) for q in ([i * m + j, i * m + j + 1, i * m + j + m + 1], [i * m + j, i * m + j + m + 1, i * m + j + m])]
        c.add(np.repeat(t, m), np.repeat(aside, m), off.reshape(-1, 3), way.reshape(-1, 3), tri, uv.reshape(-1, 2), shade.ravel())
    return c


PIECES = {31: bumps, 33: fringe, 34: folds}


def write(name, style):
    from hair_groom import OUT, Head, write_piece
    piece = PIECES[style](name, np.random.default_rng(style))
    h = Head(name)
    old, ways, root = piece.on(painted(name))
    mean, (m, t) = middle(name)
    new = (piece.on(mean)[0] - t) @ np.linalg.inv(m).T              # where it must lie on the painted head for the move to bring it there
    # hair_groom writes from the head's own space: undo what it will do.
    e = np.eye(3)
    M, o = np.stack([h.back(e[k:k + 1])[0] - h.back(np.zeros((1, 3)))[0] for k in range(3)], 1), h.back(np.zeros((1, 3)))[0]
    back = np.linalg.inv(M)
    V = (old - o) @ back.T
    T = np.concatenate(piece.tri)
    face = np.cross(old[T[:, 1]] - old[T[:, 0]], old[T[:, 2]] - old[T[:, 0]])
    turned = (face * ways[T].sum(1)).sum(1) < 0
    T[turned] = T[turned][:, ::-1]
    n = len(V)
    W = np.zeros((n, len(h.bones)))
    W[:, h.bones.index("Head")] = 1
    col = np.stack([np.clip(np.concatenate(piece.shade) / 1.5, 0, 1), np.ones(n), np.zeros(n), np.concatenate(piece.sway)], 1)
    path = OUT / ("%s_%d.glb" % (name, style))
    write_piece(h, V, T, unit(ways @ back.T), np.concatenate(piece.uv), W, col, (root - old) @ back.T * .6, path, even=(new - old) @ back.T)
    print("%s %d %-7s %4d triangles, %4d points, %3.0f KB, moved %.1f mm at most for the Frosk" % (name, style, PIECES[style].__name__, len(T), n, path.stat().st_size / 1024, np.linalg.norm(new - old, axis=1).max() * 1000))


if __name__ == "__main__":
    names = [a for a in sys.argv[1:] if a.startswith("thoom")] or ["thoom_m", "thoom_f"]
    which = [int(a) for a in sys.argv[1:] if a.isdigit()] or list(PIECES)
    for name in names:
        for style in which:
            write(name, style)
