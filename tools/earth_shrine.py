"""The Earth's shrine: an altar made out of an old man, with a tree growing
from his back (creator, December). Two of it: `whole`, and `broken`, where
somebody felled the tree for a beam.

    python tools/earth_shrine.py [whole|broken ...]

Writes game/art/props/shrine/<name>.glb with two parts: Stone, coloured by
vertex for art/statue.gdshader, and Tree, from the wild woods' own leaf sheet
(tools/flora) for art/flora/trees.tres, so it has the seasons, the wind and
the snow of every other tree. Needs numpy, scipy, scikit-image, trimesh and
fast-simplification. Metres, Y up, he looks along +z. Original work.
"""
import math
import pathlib
import sys

import fast_simplification
import numpy as np
import trimesh
from skimage.measure import marching_cubes

HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "flora")]
from earth_statue import ball, cut, join, limb, noise, norm, stone  # noqa: E402
import grow  # noqa: E402
import trees as wood  # noqa: E402

OUT = HERE.parent / "game/art/props/shrine"
K = 1.46                                   # how much larger than the plain statue
BACK = np.array([0, -.15, -1.12])
NECK = 1.99                                # where the head broke off, in his own measure


def box(p, c, h, r):
    q = np.abs(p - np.asarray(c)) - np.asarray(h) + r
    return norm(np.maximum(q, 0)) + np.minimum(q.max(-1), 0) - r


def his(p):
    return (p - BACK) / K


def there(q):
    return np.asarray(q, float) * K + BACK


def turned(p, c, angle, axis):
    """Points as they were before turning by `angle` about `c`."""
    q = p - np.asarray(c)
    i, j = {"x": (1, 2), "y": (2, 0), "z": (0, 1)}[axis]
    out = q.copy()
    ca, sa = math.cos(angle), math.sin(angle)
    out[..., i] = q[..., i] * ca + q[..., j] * sa
    out[..., j] = -q[..., i] * sa + q[..., j] * ca
    return out + np.asarray(c)


# ------------------------------------------------------------ the old man

LOCKS = [(-.17, .235, 1.36, .060), (-.115, .30, 1.16, .066), (-.05, .355, 1.02, .070), (.02, .37, .93, .072), (.085, .345, 1.08, .068), (.145, .285, 1.22, .062), (.19, .22, 1.42, .056)]


def man(p):
    q = his(p)
    d = np.maximum(stone(q), -box(q, [0, 1.36, 1.05], [1.0, .24, .42], .05))
    s = np.stack([np.abs(q[..., 0]), q[..., 1], q[..., 2]], -1)
    # A wide robe closes every gap between the arms and the body. With gaps he
    # is a skull from afar.
    robe = ball(q, [0, 1.36, -.06], [.88, .82, .50])
    robe = join(robe, limb(s, [.58, 1.66, -.04], [.74, 1.12, .40], .25, .22), .10)
    robe = join(robe, limb(s, [.36, 1.55, .10], [.42, 1.00, .40], .26, .24), .10)
    fold = np.abs(np.sin(q[..., 0] * 13 + 1.6 * np.sin(q[..., 1] * 2.3) + q[..., 2] * 3))
    robe = robe + .034 * (1 - fold) ** 2 * np.clip((1.78 - q[..., 1]) * 3, 0, 1)
    d = join(d, robe, .04)
    # Eyes open: a ball between two lids, under a brow like a ledge.
    d = cut(d, ball(s, [.125, 2.335, .43], [.105, .062, .10]), .02)
    d = join(d, ball(s, [.122, 2.325, .305], [.075, .046, .052]), .008)
    d = join(d, limb(s, [.055, 2.283, .345], [.19, 2.288, .30], .017, .014), .012)
    d = join(d, limb(s, [.03, 2.462, .335], [.235, 2.425, .25], .047, .036), .015)
    d = join(d, limb(q, [0, 2.42, .34], [.01, 2.235, .43], .036, .066), .02)
    # Wrinkles: across the forehead, out from the eyes, down the cheeks.
    for y in (2.515, 2.565, 2.615):
        d = d + .016 * np.exp(-((q[..., 1] - y - .012 * np.sin(q[..., 0] * 16)) / .010) ** 2) * (q[..., 2] > .1) * np.clip(1.4 - np.abs(q[..., 0]) * 5, 0, 1)
    for a, b in (([.21, 2.33, .25], [.29, 2.37, .13]), ([.21, 2.31, .25], [.29, 2.29, .13]), ([.07, 2.27, .36], [.16, 2.17, .33])):
        d = cut(d, limb(s, a, b, .010, .006), .008)
    # The beard: seven heavy locks, no two alike.
    low = 1e9
    for k, (x, z, end, r) in enumerate(LOCKS):
        a, bend = np.array([x * .8, 2.13, z]), .05 * math.sin(k * 2.1)
        mid, tip = np.array([x * 1.25 + bend, (2.13 + end) / 2, z + .10]), np.array([x * 1.5 - bend, end, z + .19])
        lock = join(limb(q, a, mid, r, r * 1.12), limb(q, mid, tip, r * 1.12, r * .42), .02)
        low = np.minimum(low, lock)
    low = join(low, ball(q, [0, 1.75, .27], [.23, .42, .13]), .03)
    low = low + .009 * np.sin(q[..., 0] * 95 + 4 * np.sin(q[..., 1] * 5))
    d = join(d, low, .012)
    for a, b in (([.02, 2.20, .435], [.15, 2.14, .40]), ([.15, 2.14, .40], [.23, 1.95, .35])):
        d = join(d, limb(s, a, b, .045, .034), .01)
    # Hands as big as a mason would make them, lying open on his knees: a palm,
    # four fingers that hardly curl, a thumb, knuckles and nails.
    wrist = join(limb(s, [.70, 1.22, .40], [.63, 1.17, .74], .150, .105), ball(s, [.62, 1.02, .84], [.22, .16, .30]), .06)
    hand = join(wrist, ball(s, [.62, 1.165, .90], [.185, .075, .19]), .04)
    hand = cut(hand, ball(s, [.62, 1.262, .90], [.125, .065, .13]), .03)
    for x, long in ((-.135, .20), (-.047, .25), (.045, .24), (.132, .18)):
        a, b, c = [.62 + x, 1.17, 1.02], [.62 + x * 1.12, 1.175, 1.03 + long * .55], [.62 + x * 1.10, 1.215, 1.03 + long]
        hand = join(hand, join(limb(s, a, b, .049, .044), limb(s, b, c, .044, .034), .004), .008)
        hand = join(hand, ball(s, b, [.049, .050, .042]), .004)
        hand = cut(hand, ball(s, [c[0], c[1] + .030, c[2] + .012], [.022, .014, .024]), .003)
    hand = join(hand, limb(s, [.47, 1.17, .84], [.375, 1.225, 1.00], .056, .040), .02)
    d = join(d, hand, .03)
    # He is laid down in layers, like a cliff.
    layer = q[..., 1] * 1.0 + .05 * np.sin(q[..., 0] * 2.1 + 1) + .04 * noise(q * 1.7, 31)
    d = d + .007 * np.sin(layer * 62) * np.clip(1.2 - np.abs(np.sin(layer * 7)) * .6, 0, 1)
    return (d + .020 * noise(q * 2.3 + 11, 1) + .013 * noise(q * 6 + 3, 2) + .008 * noise(q * 15, 3)) * K


def broke(q):
    """Where he broke: through the neck, and the beard went with the head."""
    return NECK + .05 * noise(q * 4, 61) + .10 * q[..., 0] - np.clip((q[..., 2] - .12) * 2.2, 0, .50) * np.clip(1.9 - np.abs(q[..., 0]) * 5.5, 0, 1)


def headless(p):
    q = his(p)
    return np.maximum(man(p), (q[..., 1] - broke(q)) * K * .6)


HEAD_AT = np.array([2.42, .46, 1.55])


def lying(p):
    """Where that point of the fallen head was when he still wore it."""
    q = turned(turned(p, HEAD_AT, -.15, "y"), HEAD_AT, .95, "z")
    return q - HEAD_AT + there([0, 2.33, .08])


def fallen(p):
    """His head, lying on its cheek beside him in the grass."""
    was = lying(p)
    h = his(was)
    shape = np.maximum((broke(h) - h[..., 1]) * K * .6, norm((h - [0, 2.15, .14]) * [1, .72, 1]) * K - .66)
    return np.maximum(man(was), shape)


# ------------------------------------------------------------ the altar

def slab(p):
    d = box(p, [0, 1.10, .62], [1.62, .17, .78], .07)
    d = cut(d, ball(p, [0, 1.36, .72], [.70, .26, .40]), .05)
    d = join(d, box(p, [0, .52, .35], [1.22, .55, .66], .12), .05)
    d = d + .008 * np.sin(p[..., 1] * 55 + 2 * noise(p * 1.5, 40))
    return d + .03 * noise(p * 2.1 + 4, 41) + .018 * noise(p * 6, 42)


def cracked(p):
    split = p[..., 0] - .38 - .16 * np.sin(p[..., 2] * 4) - .06 * noise(p * 5, 62)
    left = np.maximum(slab(p), split + .03)
    q = turned(p, [.4, .3, .6], -.16, "z") + np.array([-.10, .10, 0])
    right = np.maximum(slab(q), -(q[..., 0] - .38 - .16 * np.sin(q[..., 2] * 4) - .06 * noise(q * 5, 62)) + .03)
    return np.minimum(left, right)


def steps(p):
    """Old paving, sunk in the turf: nobody has ground to climb it by."""
    d = 1e9
    for r, h in ((3.2, .10), (2.65, .13), (2.1, .16)):
        c = np.sqrt(p[..., 0] ** 2 + (p[..., 2] * 1.10 - .25) ** 2) - r - .12 * noise(p * 1.1 + r, 43)
        # Worn hollow in the middle, where everybody goes up.
        d = np.minimum(d, np.maximum(c, p[..., 1] - h + .04 * np.exp(-(p[..., 0] ** 2) / .35) * (p[..., 2] > .8)))
    return d + .02 * noise(p * 4, 44)


def soil(p):
    return ball(p, [0, 1.13, .72], [.66, .13, .37]) - .03 * noise(p * 8, 51)


def bowl(p):
    return cut(ball(p, [-1.16, 1.36, 1.02], [.16, .11, .16]), ball(p, [-1.16, 1.43, 1.02], [.125, .10, .125]), .01)


BASE = {"man": (.55, .51, .44), "head": (.55, .51, .44), "slab": (.45, .43, .38), "steps": (.41, .395, .355), "soil": (.27, .175, .105), "clay": (.55, .30, .17)}
GREEN = np.array([.23, .31, .11])


class Stone:
    def __init__(self):
        self.p, self.f, self.c, self.n = [], [], [], 0

    def put(self, p, f, c):
        self.p.append(np.asarray(p, float))
        self.f.append(np.asarray(f) + self.n)
        self.c.append(np.asarray(c, float))
        self.n += len(p)

    def cast(self, name, f, step, bounds, triangles, moss=0.):
        axes = [np.arange(a, b, step) for a, b in bounds]
        grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
        v = np.pad(np.stack([f(x) for x in grid]), 1, constant_values=1)
        p, t, _, _ = marching_cubes(v, 0, spacing=(step,) * 3)
        p = p - step + np.array([b[0] for b in bounds])
        m = trimesh.Trimesh(p, t, process=True)
        p, t = fast_simplification.simplify(m.vertices.astype("f4"), m.faces, target_count=min(triangles, len(m.faces)))
        m = trimesh.Trimesh(p, t, process=True)
        if m.volume < 0:
            m.invert()
        p, n = np.array(m.vertices), np.array(m.vertex_normals)
        flesh = name in ("man", "head")
        open_ = sum(np.clip(f(p + n * r) / r, 0, 1) for r in (.05, .13, .3, .55)) / 4
        fine = np.clip(f(p + n * .028) / .028, 0, 1.3)
        shade = ((.56 + .44 * open_ ** 1.1) if flesh else (.36 + .64 * open_ ** 1.2)) * (.62 + .38 * fine if flesh else 1)
        speck = (1 + noise(p * 8, 21) * .12 + noise(p * 2, 22) * .12)[:, None]
        c = np.array(BASE[name]) * speck
        if flesh:
            # The layers show as bands, warm and cold.
            band = np.sin(p[:, 1] / K * 31 + 1.5 * noise(p * 1.2, 31))
            c = c * (1 + .035 * band[:, None] * np.array([1.2, 1., .5]))
        if name in ("man", "head", "slab", "steps"):
            grown = np.clip((n[:, 1] - .35) * 1.5 + noise(p * 3.1, 24) * .9 - (.20 if flesh else .35) + moss, 0, 1)
            if name == "man":
                q = his(p)
                s = np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], -1)
                brow = np.clip(1 - norm((s - [.13, 2.46, .31]) / [.14, .045, .10]), 0, 1)
                face = (q[:, 1] > 2.05) & (q[:, 2] > .12)
                hand = (q[:, 2] > .72) & (np.abs(q[:, 0]) > .36)
                grown = np.maximum(grown * ~face * np.where(hand, .35 + moss, 1.), np.clip(brow * 2.4, 0, 1))
            if name == "head":
                was = his(lying(p))
                sides = np.stack([np.abs(was[:, 0]), was[:, 1], was[:, 2]], -1)
                grown *= ~((was[:, 1] > 2.05) & (was[:, 2] > .12))
                grown = np.maximum(grown, np.clip((1 - norm((sides - [.13, 2.46, .31]) / [.14, .045, .10])) * 2.4, 0, 1))
                c = np.where((norm((sides - [.122, 2.330, .335]) / [.070, .018, .06]) < 1)[:, None], .32, 1) * c
            if name == "steps":
                grown *= np.clip((np.abs(p[:, 0]) - .5) * 1.5 + moss * 2, 0, 1)
            c = c * (1 - grown[:, None]) + GREEN * speck * grown[:, None]
        self.put(p, m.faces, np.clip(c * shade[:, None], 0, 1))

    def small(self, m, c):
        up = .75 + .25 * np.clip(np.array(m.vertex_normals)[:, 1:2], 0, 1)
        self.put(m.vertices, m.faces, np.tile(np.array(c, float), (len(m.vertices), 1)) * up)

    def eyes(self):
        """What looks out between the lids: dark, and lying on the stone."""
        for side in (-1, 1):
            u, w = np.meshgrid(np.linspace(-1, 1, 13), np.linspace(-1, 1, 5), indexing="ij")
            q = np.stack([side * (.122 + u * .072), 2.330 + w * .018 * np.sqrt(1 - u * u * .96) - .006 * u, np.full(u.shape, .60)], -1).reshape(-1, 3)
            for _ in range(80):
                q[:, 2] -= np.clip(man(q * K + BACK) / K, -.02, .02) * .6
            q[:, 2] += .007
            i = np.arange(12 * 5).reshape(12, 5)[:, :4].ravel()
            f = np.concatenate([np.stack([i, i + 5, i + 6], 1), np.stack([i, i + 6, i + 1], 1)])
            self.put(q * K + BACK, f if side > 0 else f[:, ::-1], np.tile(np.array([.085, .07, .055]), (len(q), 1)))

    def gifts(self):
        turn = trimesh.transformations.rotation_matrix
        for x, z, h in ((1.16, 1.02, .17), (1.29, .90, .11), (1.05, 1.16, .07)):
            m = trimesh.creation.cylinder(.048, h, sections=10)
            m.apply_transform(turn(math.pi / 2, [1, 0, 0]))
            m.apply_translation([x, 1.27 + h / 2, z])
            self.small(m, (.86, .80, .62))
        apple = there([.62, 1.235, .90])
        for at, r, c in ((apple, .075, (.46, .13, .07)), ((-.82, 1.30, 1.22), .036, (.42, .27, .12)), ((-.74, 1.30, 1.16), .036, (.46, .30, .13)), ((-.79, 1.30, 1.11), .034, (.40, .25, .11))):
            m = trimesh.creation.icosphere(1, r)
            m.apply_translation(at)
            self.small(m, c)
        # A wreath gone brown, leaning on the foot of the altar, and one small shoe.
        m = trimesh.creation.torus(.21, .045, major_sections=16, minor_sections=5)
        m.vertices += .02 * np.random.default_rng(4).normal(0, 1, m.vertices.shape)
        m.apply_transform(turn(-.35, [1, 0, 0]))
        m.apply_translation([-.62, .37, 1.14])
        self.small(m, (.36, .25, .12))
        for at, size in (((.70, .20, 1.30), (.055, .045, .11)), ((.70, .245, 1.235), (.05, .06, .05))):
            m = trimesh.creation.icosphere(1, 1.)
            m.apply_scale(size)
            m.apply_translation(at)
            self.small(m, (.40, .22, .12))


# ------------------------------------------------------------ the tree

TRUNK = [((0, .4, -1.98), .95), ((.05, 1.5, -2.02), .80), ((.24, 2.6, -2.12), .66), ((.58, 3.6, -2.30), .56), ((.92, 4.5, -2.38), .50), ((.98, 5.15, -2.32), .46)]
# Where the crown is, like an open hand held over him: nothing in the middle in
# front, where the camera looks in.
PALM = [(-4.0, 6.0, -.3, 1.0), (-3.2, 6.25, -1.7, 1.15), (-3.7, 5.95, -2.9, 1.0), (-2.0, 6.45, -2.7, 1.2), (-1.9, 6.2, -4.1, 1.05), (-.5, 6.55, -3.3, 1.2), (.4, 6.3, -4.6, 1.05),
        (1.2, 6.6, -2.8, 1.25), (2.3, 6.35, -4.0, 1.1), (2.9, 6.45, -2.2, 1.2), (4.2, 6.1, -2.9, 1.05), (4.3, 6.1, -1.2, 1.1), (4.7, 5.85, .1, .95), (3.4, 6.0, .55, .85), (-3.3, 5.9, .75, .85), (-1.0, 6.5, -2.0, 1.0), (.9, 6.5, -1.9, .95)]
OVER = [                                             # roots, over his shoulders and down into the slab
    [(.10, 2.95, -1.85), (.55, 3.02, -1.45), (.98, 2.72, -.98), (1.27, 2.12, -.62), (1.36, 1.66, -.16), (1.44, 1.30, .34), (1.62, .95, .70), (1.68, .40, .92)],
    [(-.35, 2.65, -1.75), (-.68, 2.82, -1.45), (-1.04, 2.62, -.98), (-1.32, 2.05, -.62), (-1.38, 1.62, -.14), (-1.46, 1.30, .38), (-1.66, .92, .62), (-1.74, .40, .80)],
    [(.45, 2.4, -1.75), (.92, 2.50, -1.35), (1.30, 1.95, -1.05), (1.52, 1.25, -.80), (1.72, .60, -.45), (2.05, .28, -.05)],
    [(-.45, 2.2, -1.80), (-.95, 2.42, -1.35), (-1.34, 1.85, -1.05), (-1.55, 1.2, -.85), (-1.78, .55, -.50), (-2.15, .28, -.15)],
    [(.55, 1.2, -2.1), (1.25, .75, -2.2), (1.95, .30, -1.95), (2.6, .05, -1.6)], [(-.55, 1.2, -2.1), (-1.25, .7, -2.2), (-1.95, .30, -2.0), (-2.7, .05, -1.7)],
    [(-.2, 1.0, -2.6), (-.5, .45, -3.1), (-.9, .02, -3.7)], [(.4, 1.0, -2.6), (.8, .45, -3.1), (1.4, .02, -3.6)],
    [(.05, 2.75, -1.75), (.34, 2.72, -1.35), (.66, 2.45, -.75), (.80, 2.05, -.42), (.98, 1.72, -.05)], [(-.15, 2.7, -1.7), (-.42, 2.68, -1.35), (-.72, 2.35, -.72), (-.98, 1.95, -.45)]]


def smooth(points, n):
    """A rounder line through the same points."""
    a = np.asarray(points, float)
    t = np.linspace(0, len(a) - 1, n)
    b = np.vstack([2 * a[0] - a[1], a, 2 * a[-1] - a[-2]])
    out = []
    for x in t:
        i = min(int(x), len(a) - 2)
        f = x - i
        p0, p1, p2, p3 = b[i:i + 4]
        out.append(.5 * (2 * p1 + (p2 - p0) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f * f + (3 * p1 - p0 - 3 * p2 + p3) * f ** 3))
    return out


def hugged(line, radii, f, sink=.25):
    """Lay a root on what it grows over, a little way in."""
    out = []
    for q, w in zip(line, radii):
        q = q.copy()
        for _ in range(24):
            here = float(f(q[None])[0])
            if abs(here) > .75:
                break
            slope = np.array([float(f((q + e)[None])[0]) - here for e in np.eye(3) * .02]) / .02
            q -= slope / max(np.linalg.norm(slope), .3) * np.clip(here - w * sink, -.08, .08) * .7
        out.append(q)
    return out


def hewn(m, at, wide, bark):
    """The cut: a notch chopped low on the side it fell to, chips struck out all
    round, and a torn hinge standing where it broke."""
    r = np.random.default_rng(8)
    fell = np.array([.86, 0, .50])                    # to his left and forward
    rim, heart = [], []
    for k in range(29):
        a = math.tau * k / 28
        out = np.array([math.cos(a), 0, math.sin(a)])
        lean = float(out @ fell)
        # Down where the axe went in, up at the hinge, uneven everywhere.
        rise = -.30 * max(lean, 0) + .16 * max(-lean, 0) + .055 * (1 if k % 3 else -1) * (.5 + .5 * r.random())
        rim.append(at + out * wide * (1.0 + r.normal(0, .02)) + [0, rise, 0])
        heart.append(at + out * wide * .45 + [0, -.10 * max(lean, 0) + .10 * max(-lean, 0) + r.normal(0, .03), 0])
    rim[28], heart[28] = rim[0], heart[0]
    u = 5.5 * grow.PIXELS / grow.SHEET[0]
    # Bark from the trunk up to the rim, then the pale wood in facets.
    x0, w = bark * grow.PIXELS / grow.SHEET[0], grow.PIXELS / grow.SHEET[0]
    for k in range(28):
        low0, low1 = [q * [1, 0, 1] + [0, at[1] - .42, 0] for q in (rim[k], rim[k + 1])]
        side = grow.unit(rim[k] - at)
        m.add([low0, low1, rim[k + 1], rim[k]], [side] * 4, [(x0 + w * k / 28, 0), (x0 + w * (k + 1) / 28, 0), (x0 + w * (k + 1) / 28, -.05), (x0 + w * k / 28, -.05)], [(.95, 0, .5, .5)] * 4, [0, 2, 1, 0, 3, 2])
        for a, b, c, tone in ((rim[k], rim[k + 1], heart[k], 1.), (rim[k + 1], heart[k + 1], heart[k], .80), (heart[k], heart[k + 1], at + [0, .02, 0], .92)):
            n = grow.unit(np.cross(c - a, b - a))
            n = n if n[1] > 0 else -n
            tone *= r.uniform(.72, 1.)
            m.add([a, b, c], [n] * 3, [(u - .012, .3 + .01 * k), (u + .012, .3 + .01 * k), (u, .34 + .01 * k)], [(tone, 0, .5, .15)] * 3, [0, 1, 2, 0, 2, 1])
    for k in range(5):                                 # the hinge, in splinters
        foot = at - fell * wide * r.uniform(.45, .75) + np.array([-.5, 0, .86]) * r.uniform(-.35, .35)
        m.tube([foot - [0, .1, 0], foot + [r.normal(0, .03), .16, 0], foot + [r.normal(0, .06), r.uniform(.28, .48), r.normal(0, .05)]], [.055, .035, .008], wood.GREY, 4, moss=.1, cap=False)


def tree(broken):
    r = np.random.default_rng(11)
    m = grow.Mesh()
    bark = wood.OAK
    if broken:
        # Felled for a beam: a broad stump in his back.
        cut_ = [q for q, _ in TRUNK[:3]] + [(.42, 3.10, -2.2)]
        m.tube(smooth(cut_, 7), np.interp(np.linspace(0, 1, 7), [0, .4, 1], [.95, .86, .80]), bark, 14, moss=1., flare=(6, .35, 1.6), cap=False)
        hewn(m, np.array([.42, 3.10, -2.2]), .80, bark)
    else:
        line = smooth([q for q, _ in TRUNK], 12)
        thick = np.interp(np.linspace(0, 5, 12), range(6), [w for _, w in TRUNK])
        m.tube(line, thick, bark, 12, moss=.8, flare=(6, .35, 1.6), cap=False)
    for k, root in enumerate(OVER):
        line = [q + r.normal(0, .025, 3) for q in smooth(root, len(root) * 2)]
        start = .25 if k < 2 else .22 if k < 4 else .30 if k < 8 else .13
        radii = wood.taper(start, .045 if k < 8 else .03, len(line), .85)
        if k < 4 or k > 7:
            keep = 3 if k < 4 else 1
            body = headless if broken else man
            line = line[:keep] + hugged(line[keep:], radii[keep:], lambda p: np.minimum(body(p), slab(p)))
        m.tube(line, radii, bark, 7, moss=1. if broken else .55, cap=False)
    if broken:
        return m
    top = np.array(TRUNK[-1][0])
    balls = [(np.array(q[:3]), q[3]) for q in PALM]
    # Six old limbs, low and wide, and a branch from the nearest to each mass.
    limbs = []
    for goal in ((-3.3, 5.75, -.7), (-2.6, 5.85, -3.0), (.2, 5.9, -4.0), (2.6, 5.85, -3.4), (3.9, 5.6, -1.0), (1.0, 6.2, -2.4)):
        goal = np.array(goal)
        start = top - np.array([0, r.uniform(.0, .5), 0])
        line = smooth([start, start + (goal - start) * .35 + [0, .42, 0], start + (goal - start) * .7 + [0, .22, 0] + r.normal(0, .12, 3), goal], 8)
        m.tube(line, wood.taper(.31, .09, 8, .8), bark, 7, moss=.5, sway=(0, .2), cap=False)
        limbs += line[2:]
    for at, big in balls:
        near = min(limbs, key=lambda q: np.linalg.norm(q - at))
        m.tube(smooth([near, (near + at) / 2 + r.normal(0, .12, 3), at], 4), wood.taper(.09, .03, 4), bark, 4, sway=(.2, .5), cap=False)
    crown = wood.Crown(balls, (.4, 5.4, -2.2), 4.8, 4.6, 7.4)
    first = len(m.p)
    crown.near(m, r, [wood.OAK_A, wood.BIRCH_A, wood.BIRCH_A, wood.OAK_B], 1500, 1.02)
    # A little lighter than the woods round it.
    m.c[first:] = [(min(c[0] * 1.18 + .06, 1.), c[1], .35 + .65 * c[2], c[3]) for c in m.c[first:]]
    # Vines in a ring round the altar, parted in front.
    for k in range(46):
        a = math.radians(58 + 244 * (k + r.uniform(-.3, .3)) / 45)        # 0 is the front
        far = r.uniform(3.0, 3.7)
        at = np.array([math.sin(a) * far * 1.12, 5.75 + r.normal(0, .15), math.cos(a) * far - 1.0])
        # Long at the sides, short where they would stand before his face.
        long = r.uniform(1.4, 2.6) if r.random() < .45 else r.uniform(3.4, 5.1)
        out = np.array([math.sin(a), 0, math.cos(a)])
        pieces = max(1, round(long / 1.7))
        for j in range(pieces):
            m.card(at - [0, long * j / pieces, 0], -wood.UP, grow.cross_to(wood.UP, out) + r.normal(0, .5, 3) * [1, 0, 1],
                   long / pieces * 1.08, .62, wood.WITHY, grow.unit(out * .7 + wood.UP * 1.2), 1., .8, r.uniform(.6, 1), 0., r.random() < .5)
    return m


# ------------------------------------------------------------ out

def build(name):
    broken = name == "broken"
    s = Stone()
    s.cast("man", headless if broken else man, .026, [(-1.75, 1.75), (.35, 3.95), (-2.1, .75)], 10500 if not broken else 9000, .45 if broken else 0.)
    s.cast("slab", cracked if broken else slab, .04, [(-2.0, 2.1), (-.1, 1.6), (-.5, 1.7)], 2600, .55 if broken else 0.)
    s.cast("steps", steps, .055, [(-3.6, 3.6), (-.3, .6), (-3.1, 3.5)], 1500, .5 if broken else 0.)
    if broken:
        s.cast("head", fallen, .026, [(1.2, 3.7), (-.5, 1.5), (.4, 2.8)], 3200, .12)
    else:
        s.cast("soil", soil, .04, [(-.8, .8), (.95, 1.35), (.25, 1.2)], 260)
        s.cast("clay", bowl, .02, [(-1.4, -.9), (1.2, 1.55), (.8, 1.25)], 260)
        s.eyes()
        s.gifts()
    p, f, c = np.concatenate(s.p), np.concatenate(s.f), np.concatenate(s.c)
    m = trimesh.Trimesh(p, f, process=False)
    body = grow.Mesh()
    body.add(p, m.vertex_normals, np.zeros((len(p), 2)), np.concatenate([c, np.ones((len(c), 1))], 1), f.ravel())
    leaves = tree(broken)
    OUT.mkdir(parents=True, exist_ok=True)
    grow.write(OUT / (name + ".glb"), [("Stone", body), ("Tree", leaves)])
    print(name, body.triangles, "stone +", leaves.triangles, "tree =", body.triangles + leaves.triangles, "triangles", m.bounds.round(1).tolist())


if __name__ == "__main__":
    for which in sys.argv[1:] or ["whole", "broken"]:
        build(which)
