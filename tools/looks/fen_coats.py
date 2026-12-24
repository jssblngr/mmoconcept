"""The eight coat patterns on the new Fen heads, and where every face is pale, dark or bare (24 December).

    python3 tools/looks/fen_coats.py [fen_f fen_m]     # after fen_fur.py; one set for each body, coats_<body>.npz

As on the body (patterns.py): black where the markings are, mid grey for the coat's own colour, white for its pale parts.
They are drawn on the shared head, so the five faces of a body can use the same eight. Every edge is laid down hair by
hair (fen_fur.py), so a stripe ends in fur and not in a line. Whatever the pattern, a Fen has pale brushes over the
eyes, a pale muzzle and throat, and dark backs to the ears, each with its pale eye spot.
"""
import sys

import numpy as np
from scipy.spatial import cKDTree

import fen_form as A
import fen_fur as G
import fen_layout as L
from face_field import noise, spline, step

COATS = ["plain", "points", "shirtfront", "rosettes", "tiger", "spots", "patches", "smoke"]
_head = {}


def head():
    if not _head:
        p, t, uv, label = L.load()
        _head.update(p=p, tree=cKDTree(p))
    return _head


def on(points):
    """Places given roughly, brought to the skin."""
    h = head()
    return h["p"][h["tree"].query(np.array(points, float))[1]]


def far(c, points, both=True):
    """How far from a smooth line on the skin, and how far along it (0 to 1)."""
    q = spline(on(points), 160) if len(points) > 1 else on(points)
    if len(q) > 1:
        q = on(q)
    out = cKDTree(q).query(np.c_[np.abs(c[:, 0]), c[:, 1:]] if both else c, workers=-1)
    return out[0], out[1] / max(len(q) - 1, 1)


class Skin:
    """What every pattern asks of a place on the head."""
    def __init__(self, c, label, man=False):
        """man: less dark about his eyes, and none drawn out past the corner, where it looked like paint."""
        self.c, self.label, self.man = c, label, man
        self.rough = noise(c, .8, 1, 2)
        self.big = noise(c, 4, 2) + .4 * noise(c, 1.6, 3)
        x, y, z = np.abs(c[:, 0]), c[:, 1], c[:, 2]
        self.x, self.y, self.z = x, y, z
        _, self.at, self.s, _ = A.sheet(c)
        self.inside, self.back = np.isin(label, (1, 3)), np.isin(label, (2, 4))
        self.ear = self.inside | self.back
        self.eye = np.linalg.norm((np.c_[x, y, z] - [3.6, -.05, -.2]) / [1.35, 1., 1.6], axis=1) + 9 * self.ear
        w = .22 * self.rough
        e = lambda at, r: 1 - step(np.linalg.norm((np.c_[x, y, z] - at) / r, axis=1) + w * .5, .50, 1.30)
        bare = ~self.ear
        self.muzzle = np.maximum(e([1.10, -5.75, 3.9], [2.7, 1.70, 3.2]) ** 1.25, e([0, -7.6, 3.0], [2.8, 2.3, 2.7])) * bare
        self.throat = step(z + .25 * self.rough, -8.2, -5.2) * step(y + .35 * self.rough, -8.4, -9.6) * (1 - step(x + .5 * self.rough, 2.6, 4.4) * step(y, -18, -13)) * bare
        self.under = np.maximum(self.throat, step(y + .3 * self.rough, -8.2, -9.2) * step(z, -5, -3) * (1 - step(x, 3.2, 5.0)) * bare)
        self.brow = self.line([(1.75, .55, 1.1), (2.6, 1.35, .7), (3.8, 1.50, .2), (5.0, 1.20, -.9)], .34, .55)
        self.pouch = self.line([(1.95, -1.55, 1.7), (3.0, -1.65, .9), (4.2, -1.5, .2), (5.2, -.95, -.7)], .34, .28)
        # Pale streaks where the whiskers lie back along the cheek, as in the painting.
        self.streaks = np.maximum.reduce([self.line(q, .085, .10, taper=.6, rough=.03) for q in (
            [(3.3, -4.75, 2.4), (4.9, -4.35, .5), (6.6, -4.0, -2.2)], [(3.5, -5.15, 2.2), (5.0, -4.95, .1), (6.6, -4.75, -2.8)],
            [(3.6, -5.55, 2.0), (4.9, -5.55, .0), (6.2, -5.5, -3.0)], [(3.6, -5.95, 1.8), (4.7, -6.15, -.2), (5.7, -6.3, -3.0)])])
        self.pale = np.maximum.reduce([self.muzzle, self.under, .85 * self.brow, .75 * self.pouch])
        # The dark round the eyes: along the rim, down beside the nose, out at the corner. It is there in every coat.
        r = G.rim(c)[1]
        self.liner = np.maximum.reduce([step(r, np.where(y > np.interp(x, A.SLIT_X, (A.SLIT_UP + A.SLIT_LOW) / 2), .13 if man else .25, .12), .03) * bare, self.line([(1.98, -.86, .9), (1.80, -1.2, 1.6), (1.78, -1.8, 2.2), (1.92, -2.4, 2.6)], .17, .20, taper=.95, rough=.03),
                                        self.line([(5.30, .46, -.8), (6.0, .72, -1.7), (7.0, .78, -3.1)], .25, .18, taper=.85, rough=.04) if not man else .7 * self.line([(5.25, .40, -.7), (5.75, .50, -1.4)], .12, .22, taper=.9, rough=.03)])
        self.lips = step(self.near([(0, -5.6, 4.8), (0, -6.22, 4.6), (.7, -6.45, 4.5), (1.5, -6.62, 4.1), (2.4, -6.58, 3.1), (3.2, -6.30, 2.1)]), .17, .05) * bare

    def near(self, points):
        return far(self.c, points)[0]

    def line(self, points, wide, soft=.16, taper=0., rough=.10):
        """1 on a line, fading over `soft` at its edges. taper: how much narrower it is at its end."""
        d, t = far(self.c, points)
        w = wide * (1 - taper * t ** 1.5) + rough * self.rough
        return step(w - d, -soft / 2, soft / 2) * ~self.ear


def lay(under, over, how):
    return under * (1 - how) + over * how


def scatter(c, gap, seed, tries=50000):
    r = np.random.default_rng(seed)
    some = c[r.permutation(len(c))[:tries]]
    taken, out = np.ones(len(some), bool), []
    tree = cKDTree(some)
    for i in range(len(some)):
        if taken[i]:
            out.append(some[i])
            taken[tree.query_ball_point(some[i], gap)] = False
    return np.array(out)


def spots(k, gap, size, seed, where, soft=.30, spread=.25, apart=.0):
    at = scatter(k.c[where > .5], gap, seed)
    if apart:                                                       # both sides alike, but not quite
        r = np.random.default_rng(seed + 1)
        half = at[at[:, 0] > 0]
        at = np.r_[half, half * [-1, 1, 1] + apart * r.standard_normal(half.shape)]
    d, i = cKDTree(at).query(k.c, workers=-1)
    r = size * np.clip(1 + spread * np.random.default_rng(seed).standard_normal(len(at)), .5, 1.6)[i]
    return step(d / r + .25 * k.rough, 1 + soft, 1 - soft) * where, d / r


def finish(k, t, pale=.95, ear=.0):
    """What every Fen has, over any pattern."""
    t = lay(t, .5 + .7 * (pale - .5), .42 * k.brow)
    t = lay(t, .5 + .8 * (pale - .5), .52 * k.pouch)
    # Ears: dark behind with their pale eye, pale within, a dark line round the rim.
    ring = np.hypot((k.at - .46) / .180, (k.s - .02) / .55) + .10 * k.rough
    back = lay(np.full(len(t), ear), .96, step(ring, 1.12, .92) * step(ring, .40, .54))
    t = np.where(k.back, lay(back, t, .75 * step(k.at + .06 * k.rough, .12, -.06)), t)
    edge = np.maximum(step(np.abs(k.s) + .06 * k.rough, .74, .92), step(k.at + .04 * k.rough, .84, .93))
    hollow = np.exp(-((k.s - .22 + .12 * k.rough) / .24) ** 2 - ((k.at - .47 + .03 * k.rough) / .13) ** 2)
    t = np.where(k.inside, lay(lay(.93 - .16 * step(k.at, .60, .9) - .66 * hollow, .5, .5 * step(k.at, .12, -.05)), ear + .04, .9 * edge), t)
    return lay(t, .0, np.maximum(k.liner, .9 * k.lips))


def coats(k):
    x, y, z = k.x, k.y, k.z
    n = len(x)
    base = np.full(n, .5)
    open_ = (1 - k.muzzle) * (1 - k.under) * step(k.eye, 1.45, 1.8) * ~k.ear
    out = {}
    soft = lay(base, .92, .90 * np.maximum(k.muzzle, k.under))
    out["plain"] = finish(k, soft + .05 * k.big * open_, ear=.10)
    # Points: a dark mask that fades up the brow and out over the cheeks, dark ears.
    mask = step(np.linalg.norm((np.c_[x, y, z] - [0, -3.2, 3.0]) / [5.0, 5.4, 6.5], axis=1) + .10 * k.rough, 1.18, .55) * ~k.ear
    out["points"] = finish(k, lay(np.full(n, .62), .02, mask), .72)
    # Shirtfront: near black, a white blaze up the nose, white muzzle, chin and throat.
    blaze = step(x + .16 * k.rough, 1, .75 * 0 + .6) * 0 + step((x + .18 * k.rough) / np.interp(y, [-4.4, -2.9, 0, 2.5, 5.2, 6.2], [2.0, 1.25, .75, .62, .30, .01]), 1.12, .88) * (z > -4) * ~k.ear
    white = np.maximum.reduce([step(k.muzzle, .15, .6), step(k.under, .15, .6), blaze])
    t = lay(np.full(n, .10), 1.0, white)
    q = finish(k, t, .5)
    out["shirtfront"] = np.where(white > .5, np.maximum(q, t * (1 - np.maximum(k.liner, .9 * k.lips))), q)
    # Rosettes: the painted woman's own. Scrolls over the brow, bars on the cheek, broken rings behind.
    t = lay(lay(base, .85, .75 * k.streaks), .98, .97 * np.maximum(k.muzzle, k.under))
    scroll = np.maximum.reduce([
        k.line([(.42, 2.5, .9), (.62, 3.4, .4), (.40, 4.3, -.3), (.62, 5.1, -.9)], .27, taper=.2),                              # beside the middle, up the brow
        k.line([(.62, 5.0, -.8), (1.3, 5.7, -1.6), (2.15, 5.3, -1.6), (2.25, 4.4, -.9), (1.75, 3.8, -.2)], .31, taper=.35),      # and over in a scroll
        k.line([(.25, 5.7, -1.4), (.35, 6.5, -2.8), (.95, 6.9, -4.2)], .26, taper=.3),
        k.line([(1.5, 2.2, .9), (1.72, 3.0, .3)], .22, taper=.3),
        k.line([(2.55, 2.5, .3), (2.75, 3.3, -.2), (3.15, 4.0, -.8)], .34, taper=.45),
        k.line([(3.9, 2.35, -.1), (4.75, 2.75, -1.0), (5.3, 2.4, -1.7)], .30, taper=.4), k.line([(4.1, 3.6, -1.1), (4.5, 4.4, -2.0)], .27, taper=.5),
        k.line([(2.0, 6.3, -3.0), (2.3, 6.8, -4.6)], .30, taper=.4)])
    cheek = np.maximum.reduce([
        k.line([(5.4, .46, -.9)][k.man:] + [(6.3, .66, -2.1), (7.3, .1, -3.6), (7.7, -1.1, -4.6), (7.6, -2.1, -4.6)], .38, taper=.35),      # from the corner of the eye round the cheekbone
        k.line([(4.8, -1.75, -.1), (5.7, -2.15, -1.1), (6.4, -1.7, -2.0), (6.5, -1.1, -2.4)], .30, taper=.4),
        k.line([(5.0, -3.0, -.3), (6.1, -3.35, -1.7), (7.0, -3.1, -3.2)], .29, taper=.45),
        k.line([(5.4, -4.5, -1.1), (6.3, -4.7, -2.7), (6.9, -4.3, -4.2)], .29, taper=.5),
        k.line([(6.6, -5.6, -5.0), (6.6, -4.6, -6.6), (7.2, -3.6, -7.6)], .34, taper=.4)])
    dots = np.zeros(n)
    for hy, zs in ((-4.95, (1.85, 2.4, 2.95, 3.5)), (-5.35, (1.6, 2.15, 2.7, 3.3, 3.85)), (-5.75, (1.8, 2.4, 3.0, 3.6))):       # where the whiskers grow
        for hx in zs:
            dots = np.maximum(dots, step(k.near([(hx, hy, float(np.interp(hx, [1.5, 3.8], [4.3, 1.9])))]), .15, .07))
    behind = step(z + .4 * k.big, -4.6, -6.4) * ~k.ear * step(k.throat, .5, .2)
    a, d = spots(k, 3.0, 1.42, 5, behind, .20, .18, .25)
    hole = step(d + .2 * k.rough, .60, .44)
    broken = step(noise(k.c, 1.2, 8), -.50, -.20)
    t = lay(t, .0, np.maximum.reduce([scroll, cheek, .8 * dots]) * np.maximum(open_, .9 * dots))
    t = lay(t, .0, a * (1 - hole) * broken)
    out["rosettes"] = finish(k, lay(t, .34, a * hole))
    # Tiger: bars in from the sides over cheek, crown and neck, three lines up the brow.
    bars = [(.40, [(0, 2.2, 1.0), (0, 3.8, .1), (0, 5.6, -1.5), (0, 7.2, -5)]), (.46, [(.95, 1.9, 1.1), (1.3, 3.2, .4), (2.3, 4.5, -.8), (3.0, 5.8, -2.8)]),
            (.48, [(2.2, 2.3, .5), (3.2, 3.2, -.3), (4.5, 3.9, -1.9), (5.2, 4.6, -3.4)]), (.38, [(3.8, 2.2, .0), (4.9, 2.6, -1.2), (6.1, 2.7, -3.0)]), (.30, [(.75, 4.9, -.8), (1.3, 5.8, -1.8), (1.6, 6.7, -3.6)]),
            (.40, [(5.6, .5, -1.0)][k.man:] + [(6.6, .4, -2.6), (7.6, .5, -4.8), (7.9, 1.0, -6.8)]), (.48, [(5.2, -1.0, -.5), (6.5, -1.4, -2.2), (7.9, -1.2, -4.8), (8.1, -1.8, -7.4)]), (.28, [(6.4, -.4, -2.2), (7.4, -.4, -4.0)]),
            (.47, [(4.9, -2.5, -.2), (6.2, -3.1, -1.9), (7.4, -3.0, -4.4), (7.5, -3.6, -7.0)]), (.45, [(5.6, -4.3, -1.6), (6.5, -4.9, -3.4), (6.6, -5.2, -5.6), (6.4, -5.6, -7.4)]), (.36, [(4.6, -6.2, -1.0), (5.2, -6.9, -3.2), (5.0, -7.6, -5.6)])]
    tig = np.maximum.reduce([k.line(q, w, .18, taper=.5, rough=.15) for w, q in bars])
    band = (y - .55 * x) / 2.35 + .22 * noise(k.c, 3, 9)
    rear = step(np.abs((band % 1) - .5) * 2 + .10 * k.rough, .60, .42) * step(z + .3 * k.big, -7.4, -9.0) * step(x, .55, .9)
    spine = step(x + .12 * k.rough, .55, .30) * step(z, -9, -11)
    neck = step(np.abs((((y + .25 * x) / 2.6 + .2 * noise(k.c, 3, 10)) % 1) - .5) * 2 + .1 * k.rough, .58, .40) * step(y, -9.0, -10.0) * step(x + .5 * k.rough, 1.9, 3.0)
    t = lay(lay(soft, .85, .6 * k.streaks), .95, .9 * np.maximum(k.muzzle, k.under))
    out["tiger"] = finish(k, lay(t, .0, np.maximum.reduce([tig * open_, rear * ~k.ear, spine * ~k.ear, neck * ~k.ear, .8 * dots])))
    # Spots: small and round all over, and a cheetah's tear lines from eye to mouth.
    some = step(k.eye, 1.6, 1.9) * step(k.muzzle, .5, .3) * ~k.ear
    small, _ = spots(k, 1.25, .36, 11, some * step(z + .4 * k.rough, -1.5, -2.6) * (1 - .9 * step(k.under, .3, .7)), .25, .22, .12)
    fine, _ = spots(k, .82, .20, 12, some * step(z, -2.6, -1.6) * step(y, -4.4, -3.6), .30, .2, .06)
    tear = k.line([(1.78, -.95, 1.5), (1.95, -2.3, 2.5), (2.6, -3.7, 2.7), (3.3, -5.2, 2.2), (3.3, -6.2, 1.9)], .24, .14, taper=.2)
    out["spots"] = finish(k, lay(lay(base, .88, np.maximum(k.muzzle, k.under)), .0, np.maximum.reduce([small, .9 * fine, tear, .8 * dots])))
    # Patchwork: a white face with one patch over an eye, one over the crown and an ear, in two colours.
    a = noise(k.c, 5.0, 23) + .25 * np.sign(k.c[:, 0]) * step(y, -4, 1) + .10 * k.rough
    b = noise(k.c, 4.6, 26) - .10 * np.sign(k.c[:, 0]) + .10 * k.rough
    under = np.maximum(k.muzzle, k.under)
    t = lay(base, 1.0, np.maximum(step(a, -.02, .08), under))
    out["patches"] = finish(k, lay(t, .0, step(b, .26, .36) * (1 - under * .9)), .8)
    # Smoke: dark at the crown and along the spine, clearing toward the face.
    shade = step(np.linalg.norm((np.c_[x, y, z] - [0, -4.5, 3.5]) / [10.5, 11, 15], axis=1) + .06 * k.big, 1.05, .30)
    out["smoke"] = finish(k, lay(.04 + .62 * shade, .96, under))
    return {name: np.clip(v, 0, 1) for name, v in out.items()}


def neck(body, tones, c, label):
    """At the collar a pattern takes over what the painted body has there (fen_fit.py says where that is)."""
    return tones


def hairs(root, d, tone):
    """Each dot shows the tone of the place its topmost hair is rooted in."""
    flat = np.zeros(d.size ** 2, np.float32)
    flat[d.y * d.size + d.x] = tone
    return flat[root]


def strayed(d, root, px, label):
    """Single hairs stray: each takes its tone from a place a little off its root, so that the edge of a stripe is
    broken by hairs and is not a line. Also how dark each hair in a marking is: no two quite the same."""
    r = np.random.default_rng(8)
    n = d.size
    home = d.take(root)
    y, x = home // n, home % n
    way = r.standard_normal((n * n, 2)).astype(np.float32)[home] * .13 * d.take(px)[:, None]
    ny, nx = (y + way[:, 0]).astype(int).clip(0, n - 1), (x + way[:, 1]).astype(int).clip(0, n - 1)
    patch = np.where(d.hit, label[d.tri], -1)
    same = patch[ny, nx] == patch[y, x]
    return np.where(same, ny * n + nx, home), (r.random(n * n).astype(np.float32) ** 2)[home]


def make(body):
    p, t, uv, label = L.load()
    d = G.Dots(t, uv)
    c, lab = d.of(p), label[d.tri[d.hit]]
    k = Skin(c, lab, body == "fen_m")
    groom = np.load(A.CACHE / "groom.npz")
    root, faint = strayed(d, groom["root"], groom["px"], label)
    # Long hair would carry a mark a long way from its place and smear it: there less of the edge is the hairs' own.
    own = .88 - .42 * step(G.long(c, lab), .8, 1.6)
    own = own * (1 - step(k.liner, .05, .4)) * (1 - step(.62 - G.rim(c)[1], .0, .3))             # none stray over the lids
    out = {name: hairs(root, d, v).astype(np.float32) * own.astype(np.float32) + (1 - own.astype(np.float32)) * v.astype(np.float32) for name, v in coats(k).items()}
    deep = .03 + .09 * noise(c, 1.6, 51, 2) + .20 * faint                                # a marking is not one flat dark
    for v in out.values():
        v[...] = v + np.maximum(.5 - v, 0) * np.clip(deep, 0, .5) * (1 - k.liner)
    # Bare rims and lips are not hair.
    for v in out.values():
        v[...] = v * (1 - G.rim(c)[0])
    # The pale fur of throat and chest is off-white, a little uneven, and lighter down the middle.
    soft = k.under * (1 - k.muzzle) * step(np.abs(c[:, 0]) + .8 * k.rough, .5, 4.5)
    for v in out.values():
        v[...] = np.where(v > .5, v - (v - .5) * (.12 * k.under + .22 * soft + .10 * k.under * noise(c, 1.3, 61, 2)).clip(0, .5), v)
    np.savez(A.CACHE / ("coats_%s.npz" % body), **{n: (d.picture(v) * 255 + .5).astype(np.uint8) for n, v in out.items()})
    return d, out


if __name__ == "__main__":
    for b in sys.argv[1:] or ("fen_f", "fen_m"):
        make(b)
