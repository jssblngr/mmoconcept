"""The crowns a Frosk woman may choose, on any of her heads: python3 frosk_crown.py [paint] [31 32 33 34 35 67 68 69 70 71]

  31  pearls: a row of round bumps from brow to nape, and a small one over each eye
  32  tall horns, with pale gold tips. Imperious comes with them
  33  a brow fringe: soft points of skin from eye to eye
  34  short horns. Feisty comes with them
  35  curled horns, back and round like a ram's, with pale gold tips
  67  antlers, a tine for every year, tipped with gold
  68  bulrushes: three stalks over each eye with a plump gold head, that nod as she walks
  69  fronds behind the eyes, soft and fine like a newt's gills
  70  thorns over the back of the head from eye to eye, tipped with gold
  71  a water lily over each eye, gold in the middle
  30  none (game/hair.gd)

Creator decision, 24 December: crowns are for the women only. They take the places of the fins the Thoom had, and hang on a
head as hairstyles do (game/face.gd). Each piece has two shapes: as it lies on the painted head (number 0) and, as "Even", on
the middle one of the five Frosk heads. frosk_build.py asks `fit()` for the small move from there to each head. They are
coloured by the fins' grey sheet and one tint, but for the gold tips, which `paint` puts on a corner of that sheet nobody
used. Needs numpy, scipy, Pillow and bpy, and the painted figure in the game folder.
"""
import sys
from functools import lru_cache

import numpy as np
from scipy.optimize import least_squares
from scipy.spatial import cKDTree

from face_glb import meshes
from lib import A

WHO = "thoom_f"
N_ = 41                                     # places along the line over the head
# On a Frosk's own head, in its centimetres: the middle of the turn, and the angles the line runs between: 0 ahead, 90 up.
TURN = dict(at=(0., -1.0, -2.6), first=48, last=176)
SHEET, SKIN, HORN, GOLD = 512., (0, 416, 320, 96), (320, 256, 64, 256), (384, 384, 128, 128)     # places on crest.png


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def step(x, a, b):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Head:
    """Where things are on a head, in the game's metres: along a line over its middle, or about an eye."""

    def __init__(self, line, up, side, eyes, r, onto):
        self.line, self.up, self.side, self.eyes, self.r, self.onto = line, up, side, eyes, r, onto
        self.back = np.cross(side, [0, 1, 0]) * 1.0
        self.back *= np.sign(self.back[2])

    def axes(self):
        """Its own right, up and back, as columns."""
        return np.stack([self.side, [0, 1., 0], self.back], 1)

    def middle(self, t, aside=0.):
        """On the skin at t along the line, 0 at the brow and 1 at the nape, and straight out of it."""
        k = t * (N_ - 1)
        get = lambda q: np.array([np.interp(k, np.arange(N_), q[:, i]) for i in range(3)])
        u = unit(get(self.up))
        return self.onto((get(self.line) + aside * self.side)[None], u[None])

    def lid(self, side, high, turn):
        """On the skin about an eye: high in degrees above level, turn 0 outward, 90 ahead, 180 towards the other eye."""
        h, a = np.radians(high), np.radians(turn)
        d = np.cos(h) * (np.cos(a) * side * self.side - np.sin(a) * self.back) + np.sin(h) * np.array([0, 1., 0])
        return self.onto((self.eyes[side] + d * self.r)[None], d[None])

    def place(self, where):
        p, n = getattr(self, where[0])(*where[1:])
        return p[0], n[0]


@lru_cache(None)
def painted():
    """The painted woman's head without her fin. It looks a little aside."""
    import cv2
    from hair_crest import Crest
    from lib import pm
    c = Crest(WHO)
    a, b = c.h.spec["ridge"]
    P, N, _, _ = c.along(a, min(b, 172), N_)
    line, up, side = c.h.back(P), unit(c.h.way(N)), unit(c.h.way(np.array([[1., 0, 0]])))[0]
    P, Q = [], []
    w = np.random.default_rng(0).dirichlet((1, 1, 1), 12)
    for _, p, t in meshes(A / "hair" / (WHO + "_bald.glb")):
        n = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
        P.append(np.einsum("kc,tcu->tku", w, p[t]).reshape(-1, 3))
        Q.append(np.repeat(unit(n), 12, 0))
    P, Q = np.concatenate(P), np.concatenate(Q)
    tree = cKDTree(P)
    # Her eyes: where the picture's map says iris.
    uv, _, _, t, _, p = pm.load(A / (WHO + ".glb"))
    look = cv2.imread(str(A / (WHO + "_look.png")), -1)
    m = uv[t].mean(1)
    iris = look[np.clip((m[:, 1] % 1) * look.shape[0], 0, look.shape[0] - 1).astype(int), np.clip((m[:, 0] % 1) * look.shape[1], 0, look.shape[1] - 1).astype(int), 0] > 60
    c_ = p[t].mean(1)[iris]
    c_ = c_[c_[:, 1] > line[:, 1].max() - .20]
    across = (c_ - line.mean(0)) @ side
    eyes = {}
    for s in (1, -1):
        e = np.median(c_[across * s > 0], 0)
        eyes[s] = e - .022 * side * s + np.array([0, .004, 0])

    def onto(p, u):
        p = p.copy()
        for _ in range(5):
            d, i = tree.query(p, 24)
            w = np.exp(-(d / .006) ** 2 / 2) * np.maximum((Q[i] * u[:, None]).sum(-1), .02) + 1e-9
            w /= w.sum(1, keepdims=True)
            n = unit((Q[i] * w[..., None]).sum(1))
            p -= n * (((p[:, None] - P[i]) * n[:, None]).sum(-1) * w).sum(1)[:, None]
        return p, n
    return Head(line, up, side, eyes, .040, onto)


def frosk(F, body):
    """One Frosk's head, whose two sides are alike."""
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

    def onto(q, u):
        q = F.onto(((q - at) / size) * turn, turns=6)
        return q * turn * size + at, unit(F.slope(q) * turn)
    eyes = {s: F.eye * [s, 1, -1] * size + at for s in (1, -1)}
    return Head(p * turn * size + at, unit(F.slope(p) * turn), np.array([1., 0, 0]), eyes, (F.r + F.d["eye"]["lid"]) * size, onto)


class Mean:
    """The middle one of several heads."""

    def __init__(self, heads):
        self.heads, self.side, self.back = heads, heads[0].side, heads[0].back

    def axes(self):
        return self.heads[0].axes()

    def place(self, where):
        got = [h.place(where) for h in self.heads]
        return np.mean([g[0] for g in got], 0), unit(np.mean([g[1] for g in got], 0))


@lru_cache(None)
def middle():
    """The middle one of the five, and the turn and shift that bring the painted head to it."""
    from frosk_build import form_of, person
    five = Mean([frosk(form_of(*person("%s_%d" % (WHO, k))), person("%s_%d" % (WHO, k))[1]) for k in range(1, 6)])
    was = painted()
    m = five.axes() @ was.axes().T
    marks = [("middle", t) for t in np.linspace(.1, .9, 9)]
    t = np.mean([five.place(k)[0] - m @ was.place(k)[0] for k in marks], 0)
    return five, (m, t)


LIDS = [("lid", s, h, a) for s in (1, -1) for h, a in ((88, 0), (62, 0), (62, 180), (62, -90), (55, 90), (30, -60))]
LINE = [("middle", float(t)) for t in np.linspace(.06, .92, 16)]


def fit(F, body, name):
    """For face.gd: three rows of four that bring every crown from the painted head to this one. The lids count wholly, the
    middle of the head by how far off the skin it is."""
    if name != WHO:
        return np.eye(3, 4)
    mean, (m, t) = middle()
    own = frosk(F, body)
    a, b = [[h.place(k) for k in LIDS + LINE] for h in (mean, own)]
    p, q, n = np.array([k[0] for k in a]), np.array([k[0] for k in b]), np.array([k[1] for k in b])
    lids = np.arange(len(p)) < len(LIDS)
    mid = q.mean(0) * [0, 1, 1]

    def move(x):
        r = np.array([[1 + x[0], 0, 0], [0, 1 + x[1], x[2]], [0, x[3], 1 + x[4]]])
        return r, mid + [0, x[5], x[6]] - r @ mid

    def miss(x):
        r, s = move(x)
        d = (p @ r.T + s - q) * 1000
        return np.r_[d[lids].ravel(), (d * n).sum(1)[~lids] * 1.3, d[~lids].ravel() * .1, x[:5] * 25]
    r, s = move(least_squares(miss, np.zeros(7)).x)
    d = (p @ r.T + s - q) * 1000
    say = np.linalg.norm(d[lids], axis=1), np.abs((d * n).sum(1))[~lids]
    print("crowns: they miss her lids by %.1f mm (%.1f at most), the middle of her head by %.1f (%.1f)" % (say[0].mean(), say[0].max(), say[1].mean(), say[1].max()))
    return np.c_[r @ m, r @ t + s]


# ---- the pieces ------------------------------------------------------------------------------------------------

class Piece:
    """Points told by a place on the head and how far they stand off it, so that the same piece can be laid on any head."""

    def __init__(self):
        self.root, self.off, self.way, self.tri, self.uv, self.shade, self.gold, self.sway, self.local, self.n = [], [], [], [], [], [], [], [], [], 0

    def add(self, root, off, way, tri, uv, shade, gold=0., sway=0., local=True, tile=SKIN):
        """off and way: right, up and back as the head has them or, with local, across the head, out of its skin and back along it."""
        k, (x, y, w, h) = len(off), tile
        uv = np.array(uv, float)
        self.root.append((root, k)), self.off.append(np.array(off, float)), self.way.append(unit(np.array(way, float)))
        self.uv.append(np.c_[(x + 2 + (w - 4) * np.clip(uv[:, 0], 0, 1)) / SHEET, (y + h - 2 - (h - 4) * np.clip(uv[:, 1], 0, 1)) / SHEET])
        for box, v in ((self.shade, shade), (self.gold, gold), (self.sway, sway), (self.local, float(local))):
            box.append(np.broadcast_to(v, k).astype(float))
        self.tri.append(np.array(tri, int) + self.n)
        self.n += k

    def on(self, head):
        P, N, R = [], [], []
        ax = head.axes()
        for (root, k), off, way, local in zip(self.root, self.off, self.way, self.local):
            p, n = head.place(root)
            f = ax
            if local[0]:
                back = unit(ax[:, 2] - (ax[:, 2] @ n) * n) if abs(ax[:, 2] @ n) < .93 else unit(-ax[:, 1] + (ax[:, 1] @ n) * n)
                f = np.stack([np.cross(n, back), n, back], 1)
            P.append(p + off @ f.T), N.append(way @ f.T), R.append(np.tile(p - n * .006, (k, 1)))
        return np.concatenate(P), unit(np.concatenate(N)), np.concatenate(R)


def tube(c, root, path, thick, sides=9, flat=1., gold=None, local=False, skin=False, sway=0.):
    """A horn or a soft point: a path of places, how thick it is at each, and from which ring on it is gold."""
    path, thick = np.array(path, float), np.array(thick, float)
    n = len(path)
    ahead = unit(np.gradient(path, axis=0))
    u = unit(np.cross(ahead[0], [.13, .2, 1.]))
    a = np.arange(sides + 1) * 2 * np.pi / sides
    rings = []
    for i in range(n):
        u = unit(u - (u @ ahead[i]) * ahead[i])
        v = np.cross(ahead[i], u)
        o = np.cos(a)[:, None] * u + np.sin(a)[:, None] * v * flat
        slope = (thick[max(i - 1, 0)] - thick[min(i + 1, n - 1)]) / np.linalg.norm(path[min(i + 1, n - 1)] - path[max(i - 1, 0)])
        rings.append((path[i] + o * thick[i], np.cos(a)[:, None] * u + np.sin(a)[:, None] * v / max(flat, .3) + ahead[i] * slope))
    long = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
    f = long / long[-1]
    for part, first, last in ((0, 0, gold if gold else n - 1), (1, gold, n - 1)):
        if first is None:
            continue
        m = last - first + 1
        tri = [t for i in range(m - 1) for k in range(sides) for t in ([i * (sides + 1) + k, i * (sides + 1) + k + 1, (i + 1) * (sides + 1) + k + 1], [i * (sides + 1) + k, (i + 1) * (sides + 1) + k + 1, (i + 1) * (sides + 1) + k])]
        t = np.repeat(f[first:last + 1], sides + 1)
        round_ = np.tile(.5 + .46 * np.cos(a), m)
        height = (t - f[first]) / max(f[last] - f[first], 1e-6) if part else t
        shade = np.interp(t, [0, .12, .35, 1], [.60, .88, 1.05, 1.22]) if not part else np.full(len(t), 1.0)
        c.add(root, np.concatenate([r[0] for r in rings[first:last + 1]]), np.concatenate([r[1] for r in rings[first:last + 1]]), tri,
              np.c_[round_, height], shade, gold=part, sway=sway * t ** 1.5, local=local, tile=GOLD if part else SKIN if skin else HORN)


def bead(c, root, r, sides=10, sink=.35, rng=None):
    """A round bump, most of it out of the skin."""
    a = np.arange(sides) * 2 * np.pi / sides
    off, way, uv, shade = [], [], [], []
    at = rng.uniform(.1, .9)
    for e in np.radians([-38, -8, 24, 56]):
        o = np.stack([np.cos(e) * np.sin(a), 0 * a + np.sin(e), np.cos(e) * np.cos(a)], 1)
        off.append(o * r + [0, r * (1 - 2 * sink) * .9, 0]), way.append(o)
        uv.append(np.c_[at + .035 * np.sin(a) * np.cos(e), .5 + .12 * np.cos(a) * np.cos(e)]), shade.append(np.full(sides, np.interp(np.degrees(e), [-38, -8, 24, 56], [.52, .82, 1.06, 1.24])))
    off.append([[0, r + r * (1 - 2 * sink) * .9, 0]]), way.append([[0, 1, 0]]), uv.append([[at, .5]]), shade.append([1.34])
    tri = [t for j in range(3) for i in range(sides) for t in ([j * sides + i, j * sides + (i + 1) % sides, (j + 1) * sides + (i + 1) % sides], [j * sides + i, (j + 1) * sides + (i + 1) % sides, (j + 1) * sides + i])]
    tri += [[3 * sides + i, 3 * sides + (i + 1) % sides, 4 * sides] for i in range(sides)]
    c.add(root, np.concatenate(off), np.concatenate(way), tri, np.concatenate(uv), np.concatenate(shade))


def pearls(rng):
    c = Piece()
    size = [.0088, .0112, .0134, .0150, .0156, .0146, .0128, .0106, .0084]
    at = np.cumsum([0] + [(a + b) for a, b in zip(size, size[1:])])
    for t, r in zip(.08 + .80 * at / at[-1], size):
        bead(c, ("middle", float(t)), r, rng=rng)
    for s in (1, -1):
        for turn, r in ((165, .0072), (-155, .0092), (-105, .0108), (-55, .0092), (-15, .0072)):
            bead(c, ("lid", s, 62, turn), r, sides=9, rng=rng)
    return c


def curve(points, n):
    """A smooth path through some places."""
    from scipy.interpolate import CubicSpline
    p = np.array(points, float)
    k = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    return CubicSpline(k, p)(np.linspace(0, k[-1], n))


def both(c, root, points, thick, n, **more):
    """The same horn over either eye. Places are outward, up and back from its root."""
    path = curve(points, n)
    r = np.interp(np.linspace(0, 1, n), *np.array(thick, float).T)
    for s in (1, -1):
        tube(c, ("lid", s) + root, path * [s, 1, 1], r, **more)


def tall(rng):
    c = Piece()
    both(c, (74, -40), [(-.006, -.018, -.002), (.002, .004, .000), (.015, .030, .003), (.029, .055, .012), (.034, .082, .027)],
         [(0, .0270), (.18, .0235), (.30, .0180), (.50, .0128), (.75, .0078), (.92, .0036), (1, .0005)], 15, sides=10, flat=.84, gold=9)
    return c


def short(rng):
    c = Piece()
    both(c, (72, -30), [(-.004, -.016, .000), (.002, .004, .000), (.012, .024, .001), (.017, .041, .007)],
         [(0, .0260), (.28, .0222), (.50, .0155), (.76, .0086), (.93, .0038), (1, .0005)], 11, sides=10, flat=.86)
    return c


def curled(rng):
    c = Piece()
    # Up from the lid, out and over, down beside the eye and in again: whole from the front, swept back when seen from above.
    both(c, (72, -60), [(-.006, -.018, .000), (.000, .006, .004), (.006, .034, .014), (.026, .054, .024), (.052, .050, .030), (.068, .028, .030), (.062, .004, .024),
                        (.042, -.004, .016), (.030, .010, .010), (.036, .024, .008)],
         [(0, .0225), (.14, .0190), (.35, .0158), (.60, .0118), (.82, .0072), (.95, .0034), (1, .0006)], 30, sides=9, flat=.9, gold=20)
    return c


def fringe(rng):
    c = Piece()
    # From one eye to the other: over each lid, down between them and up again, tallest in the middle.
    spots = [(("lid", s, h, t), l) for s in (1, -1) for h, t, l in ((48, -12, .017), (70, -30, .023), (76, -150, .029), (54, 178, .034))]
    spots += [(("middle", .12, x), l) for x, l in ((-.031, .040), (-.016, .046), (0., .050), (.016, .046), (.031, .040))]
    for root, l in spots:
        l *= rng.uniform(.96, 1.04)
        n = 9
        t = np.linspace(0, 1, n)
        # The brow is a hollow: points straight out of its skin would lean together, so there they stand up and fan out.
        fan = root[2] * .75 if root[0] == "middle" else 0
        path = np.stack([fan * t, -.007 + (l + .007) * np.sin(t * 1.25) / np.sin(1.25), l * .50 * t ** 2], 1)
        w = np.interp(t, [0, .3, .6, .85, 1], [.0098, .0094, .0074, .0040, .0008]) * (l / .040) ** .4
        tube(c, root, path, w, sides=7, flat=.55, local=root[0] == "lid", skin=True, sway=.25)
    return c


def antlers(rng):
    c = Piece()
    # A young stag's: one beam over each eye, and three tines off it, every one tipped with gold.
    beam = [(-.006, -.018, .000), (.004, .008, .004), (.026, .032, .016), (.046, .058, .020), (.050, .088, .010), (.044, .112, -.006)]
    both(c, (72, -50), beam, [(0, .0200), (.14, .0142), (.30, .0104), (.60, .0082), (.85, .0050), (.95, .0028), (1, .0005)], 18, sides=9, flat=.92, gold=14)
    for at, tip, thick in ((.26, (.020, .070, -.022), .0076), (.50, (.082, .078, .020), .0070), (.70, (.028, .106, .034), .0060)):
        a = curve(beam, 60)[int(at * 59)]
        b = np.array(tip)
        both(c, (72, -50), [a, a + (b - a) * .45 + [.002, -.004, 0], b], [(0, thick), (.5, thick * .70), (.85, thick * .36), (1, .0005)], 8, sides=7, gold=5)
    return c


def bulrushes(rng):
    c = Piece()
    # Three stalks over each eye, and on each a plump head like a reed mace: they nod as she walks.
    for root, tip, l in (((70, -150), (-.012, .078, .022), 1.), ((78, -60), (.016, .112, .010), 1.), ((66, -20), (.056, .080, .026), 1.)):
        tip = np.array(tip) * l
        path = curve([(0, -.012, 0), (0, .006, .001), tip * [.35, .48, .35], tip * [.68, .78, .68], tip], 15)
        k = np.linspace(0, 1, 15)
        w = np.interp(k, [0, .10, .24, .60, .655, .70, .78, .88, .94, 1], [.0120, .0074, .0040, .0032, .0034, .0084, .0100, .0094, .0060, .0005])
        for s in (1, -1):
            tube(c, ("lid", s) + root, path * [s, 1, 1], w, sides=8, gold=10, sway=.55)
    return c


def fronds(rng):
    c = Piece()
    # Three soft plumes behind each eye, like a newt's gills: a stem, and fine points down either side of it.
    for root, tip, l in (((58, -88), (.022, .078, .044), 1.), ((30, -84), (.062, .046, .052), 1.06), ((2, -80), (.070, .002, .046), .92)):
        tip = np.array(tip) * l
        stem = curve([(-.004, -.010, -.004), tip * .10, tip * .5 + [0, .012, .006], tip], 12)
        for s in (1, -1):
            tube(c, ("lid", s) + root, stem * [s, 1, 1], np.interp(np.linspace(0, 1, 12), [0, .2, .7, 1], [.0098, .0066, .0042, .0006]), sides=6, skin=True, sway=.5)
        ahead = unit(tip)
        aside = unit(np.cross(ahead, unit(np.cross(ahead, [0, 1., -.6]))))
        for j, k in enumerate(np.linspace(.20, .92, 8)):
            a = np.array([np.interp(k, np.linspace(0, 1, 12), stem[:, i]) for i in range(3)])
            for w in (1, -1):
                long = .034 * l * np.sin(np.pi * (.22 + .66 * k)) * rng.uniform(.92, 1.08)
                b = a + (aside * w * .80 + ahead * .62) * long
                path = np.array([a, a + (b - a) * .5 + ahead * -.002, b + ahead * .004])
                for s in (1, -1):
                    tube(c, ("lid", s) + root, path * [s, 1, 1], [.0038, .0030, .0004], sides=4, flat=.6, skin=True, sway=.5 + .3 * k)
    return c


def thorns(rng):
    c = Piece()
    # Over the back of the head from eye to eye, as some toads and lizards have them: the longest in the middle, and all a little swept back.
    for x in np.linspace(-.064, .064, 9):
        k = abs(x) / .064
        l = (.056 - .022 * k) * rng.uniform(.97, 1.03)
        path = np.stack([np.linspace(0, 1, 11) * x * .42, -.012 + (l + .012) * np.linspace(0, 1, 11), .55 * l * np.linspace(0, 1, 11) ** 1.7], 1)
        tube(c, ("middle", .50 - .10 * k, x), path, np.interp(np.linspace(0, 1, 11), [0, .25, .6, .88, 1], [.0150, .0112, .0068, .0030, .0005]) * (1.05 - .25 * k), sides=8, flat=.86, gold=7, local=False)
    return c


def lily(rng):
    c = Piece()
    # A water lily open over each eye: two rounds of broad pointed petals, and gold in the middle of it.
    for count, tilt, l, w, first in ((8, 78, .060, .0215, 0.), (6, 44, .050, .0180, .5)):
        for j in range(count):
            a = 2 * np.pi * (j + first) / count
            out = np.array([np.cos(a), 0, np.sin(a)])
            t = np.linspace(0, 1, 7)
            lean = np.radians(tilt) * (1 - .45 * t)          # cupped: out at first, and up again at the tip
            step_ = (out * np.sin(lean)[:, None] + [0, 1, 0] * np.cos(lean)[:, None]) * l / 6
            path = np.array([0, .001, 0]) + out * .006 + np.concatenate([[np.zeros(3)], np.cumsum(step_[1:], 0)])
            wide = np.interp(t, [0, .22, .5, .8, 1], [.45, .88, 1., .55, .03]) * w * rng.uniform(.95, 1.05)
            for s in (1, -1):
                petal(c, ("lid", s, 74, -30), path * [s, 1, 1], wide, out * [s, 1, 1])
    for s in (1, -1):
        tube(c, ("lid", s, 74, -30), [(0, -.014, 0), (0, .003, 0), (0, .016, 0), (0, .023, 0), (0, .025, 0)], [.0160, .0135, .0120, .0078, .0005], sides=9, gold=1)
    return c


def petal(c, root, path, wide, out, thick=.0016):
    """A broad petal along a path, hollow on its inner side, seen from both. out: the way it leans from the middle."""
    n, across = len(path), 5
    ahead = unit(np.gradient(path, axis=0))
    side = unit(np.cross(ahead, out))
    face = unit(np.cross(side, ahead))
    u = np.linspace(-1, 1, across)
    for which in (1, -1):
        off = np.concatenate([path[i] + side[i] * (u * wide[i])[:, None] - face[i] * ((1 - u ** 2) * wide[i] * .30 - .5 * thick * which)[:, None] for i in range(n)])
        way = np.concatenate([face[i] * which + side[i] * (u * .5 * -which)[:, None] * -1 for i in range(n)])
        tri = [t for i in range(n - 1) for k in range(across - 1) for t in ([i * across + k, i * across + k + 1, (i + 1) * across + k + 1], [i * across + k, (i + 1) * across + k + 1, (i + 1) * across + k])]
        t = np.repeat(np.linspace(0, 1, n), across)
        c.add(root, off, way, tri, np.c_[np.tile(.5 + .46 * u, n), t], np.interp(t, [0, .3, 1], [.62, .95, 1.30]) * (1 if which > 0 else .92), sway=.12 * t, local=True, tile=HORN)


PIECES = {31: pearls, 32: tall, 33: fringe, 34: short, 35: curled, 67: antlers, 68: bulrushes, 69: fronds, 70: thorns, 71: lily}


def paint():
    """The gold of the tips, on the corner of the fins' sheet that nothing used."""
    from PIL import Image
    from hair_groom import OUT
    from scipy import ndimage
    im = np.array(Image.open(OUT / "crest.png").convert("RGBA"))
    x, y, w, h = GOLD
    rng = np.random.default_rng(3)
    t = 1 - (np.arange(h) + .5) / h
    streak = ndimage.gaussian_filter(rng.normal(size=(h, w)), (16, .9), mode="wrap")
    streak /= streak.std()
    c = np.stack([np.interp(t, [0, .10, .45, 1], v) for v in ([.40, .74, .90, .98], [.27, .54, .72, .88], [.13, .20, .34, .62])], 1)[:, None] * (1 + .06 * streak[..., None])
    im[y:y + h, x:x + w] = np.concatenate([(np.clip(c, 0, 1) * 255 + .5).astype(np.uint8), np.full((h, w, 1), 255, np.uint8)], -1)
    Image.fromarray(im).save(OUT / "crest.png", optimize=True)


def write(style):
    from hair_groom import OUT, Head as Skull, write_piece
    piece = PIECES[style](np.random.default_rng(style))
    old, ways, root = piece.on(painted())
    mean, (m, t) = middle()
    now, ways2, _ = piece.on(mean)
    new, ways = (now - t) @ m, ways2 @ m                             # where it must lie on the painted head for the move to bring it there
    h = Skull(WHO)
    # hair_groom writes from the head's own space: undo what it will do.
    zero = h.back(np.zeros((1, 3)))[0]
    back = np.linalg.inv(np.stack([h.back(np.eye(3)[k:k + 1])[0] - zero for k in range(3)], 1))
    T = np.concatenate(piece.tri)
    face = np.cross(new[T[:, 1]] - new[T[:, 0]], new[T[:, 2]] - new[T[:, 0]])
    turned = (face * ways[T].sum(1)).sum(1) < 0
    T[turned] = T[turned][:, ::-1]
    n = len(old)
    W = np.zeros((n, len(h.bones)))
    W[:, h.bones.index("Head")] = 1
    col = np.stack([np.clip(np.concatenate(piece.shade) / 1.5, 0, 1), np.ones(n), np.concatenate(piece.gold), np.concatenate(piece.sway)], 1)
    path = OUT / ("%s_%d.glb" % (WHO, style))
    # Under a hood it goes away into the head.
    write_piece(h, (old - zero) @ back.T, T, unit(ways @ back.T), np.concatenate(piece.uv), W, col, (root - old) @ back.T, path, even=(new - old) @ back.T)
    print("%d %-7s %4d triangles, %4d points, %3.0f KB" % (style, PIECES[style].__name__, len(T), n, path.stat().st_size / 1024))


if __name__ == "__main__":
    if "paint" in sys.argv[1:]:
        paint()
    for style in [int(a) for a in sys.argv[1:] if a.isdigit()] or PIECES:
        write(style)
