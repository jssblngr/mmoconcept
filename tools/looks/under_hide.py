"""Fur and hide for the bare bodies of the Minou and the Frosk (under.py), in the parts the game colours them from.

A skin has one colour, and the paintings could be laid on as they are. These have a coat or a hide, a colour for markings and one
for pale parts, and eight patterns to choose from (guises.json). So the paintings are taken apart: where they are pale, where they
are marked, and how light or dark they are beside that. Each part goes on the body by itself, from the front, the back and the
side (under.View), and the game's own colours go through it (painted_guise.gdshaderinc), as on the heads and the clothed figures.

Writes into game/art/painted/under: <body>_color.jpg, as the first of the five faces is coloured. _look.png, green where there is
coat or hide, the fourth channel its light and grain without markings. <body>_<pattern>.jpg, dark for a marking, mid grey for the
coat, white for its pale parts. And _relief.jpg.
Where neck and head meet, each pattern goes on from what the heads have there. A Frosk's hands and feet are the clothed figure's
own, and keep what is painted on them.
"""
import json

import cv2
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree

import under_cloth
import under_neck
from lib import A, pm
from under_fit import depth, smooth

COATS = ["plain", "points", "shirtfront", "rosettes", "tiger", "spots", "patches", "smoke"]
HIDES = ["plain", "bands", "speckles", "blotches", "stripe", "net", "dipped", "rings"]
# The pattern each Minou was painted in: that one is the painting's own.
PAINTED = {"fen_f": "rosettes", "fen_m": "tiger"}
GREY = np.array([.299, .587, .114])
# For wandering that must not show the grid it is made on.
TURNED = np.linalg.qr(np.random.default_rng(4).standard_normal((3, 3)))[0]


def noise(p, size, seed):
    """Smooth wandering in space, about -1 to 1. The same as in patterns.py, so that markings go on from body to head."""
    grid = np.random.default_rng(seed).standard_normal((40, 40, 40)).astype(np.float32)
    return ndimage.map_coordinates(grid, ((p / size + 1000) % 40).T, order=2, mode="grid-wrap")


def lay(under, over, how):
    return under * (1 - how) + over * how


def scatter(p, gap, seed, tries=50000):
    """Places about evenly spread over the skin."""
    r = np.random.default_rng(seed)
    some = p[r.permutation(len(p))[:tries]]
    taken, out = np.ones(len(some), bool), []
    tree = cKDTree(some)
    for i in range(len(some)):
        if taken[i]:
            out.append(some[i])
            taken[tree.query_ball_point(some[i], gap)] = False
    return np.array(out)


def strands(p, way, long, wide, seed):
    """Hair: fine noise drawn out along the way it lies, about -1 to 1. It has no seams, since it is made in space."""
    grid = np.random.default_rng(seed).standard_normal((96, 96, 96)).astype(np.float32)
    out = np.zeros(len(p), np.float32)
    steps = np.linspace(-.5, .5, 11)
    for s in steps:
        out += np.float32(np.cos(np.pi * s) ** 2 * (1 + .6 * s)) * ndimage.map_coordinates(grid, (((p + way * (s * long)) / wide) % 96).T.astype(np.float32), order=1, mode="grid-wrap")
    return out / out.std()


# ---- the paintings, taken apart ----------------------------------------------------------------------------------------
def apart(P, name, on, fur):
    """One painted view as three pictures: how pale it is, how marked, and its light beside a coat like that."""
    raw = P.fig.picture.astype(np.float32) / 255
    light = raw @ GREY.astype(np.float32)
    grow = lambda m, n: ndimage.binary_dilation(m, iterations=n)
    soft = cv2.GaussianBlur(light, (0, 0), 1.2)
    # How light it is where it isn't marked, round about: the bright end of what is near.
    small = cv2.resize(np.where(on, 0, soft), None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA)
    near = cv2.dilate(cv2.morphologyEx(small, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13)))
    near = cv2.resize(cv2.GaussianBlur(near, (0, 0), 4), (light.shape[1], light.shape[0]), interpolation=cv2.INTER_CUBIC)
    share = soft / np.maximum(near, .05)
    if fur:
        mark = smooth(.70, .52, share)
    else:
        # Spots are olive: yellower than the hide, and no line drawn round a limb is.
        blue = raw[..., 2] / np.maximum(raw[..., 1], .05)
        mark = smooth(.86, .72, share) * smooth(.62, .50, blue)
    # A line is no marking: it is thinner.
    mark = cv2.GaussianBlur(cv2.morphologyEx(mark.astype(np.float32), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7))), (0, 0), .8)
    hole = grow(cv2.GaussianBlur(mark.astype(np.float32), (0, 0), 1.5) > .22, 4) | grow(on, 9)
    at = ndimage.distance_transform_edt(hole, return_distances=False, return_indices=True)
    clean = raw[at[0], at[1]]
    clean = np.where(hole[..., None], cv2.GaussianBlur(clean, (0, 0), 6), clean)
    wide = cv2.GaussianBlur(clean, (0, 0), 7)
    if fur:
        pale = smooth(.56, .36, (wide.max(-1) - wide.min(-1)) / wide.max(-1))
    else:
        pale = smooth(-.075, -.010, wide[..., 0] - wide[..., 1]) * smooth(.52, .64, wide @ GREY)
    clean_light = clean @ GREY
    body = np.zeros_like(light, bool)
    m = P.marks
    body[m["pit"]:m["ankle"]] = True
    body &= P.fig.own[name] & ~hole
    is_ = lambda q: float(np.median(clean_light[body & q])) if (body & q).sum() > 500 else .5
    coat, belly = is_(pale < .1), is_(pale > .9)
    ratio = clean_light / (coat + (belly - coat) * pale)
    # The line drawn round everything is no shade.
    edge = ndimage.distance_transform_edt(ndimage.binary_erosion(P.fig.own[name], iterations=1))
    ratio = lay(1., ratio, smooth(4, 16, edge))
    mark = mark * smooth(5, 15, edge)
    ratio = cv2.GaussianBlur(ratio.astype(np.float32), (0, 0), 2.6 if fur else 1.1)
    return np.dstack([pale, np.where(on, 0, mark), ratio]).astype(np.float32)


def views(body, fit, tailor, at, arm, way, view_class, fur):
    """Those three for every place on the body."""
    P, k = fit.paint, fit.k
    masks = dict(tailor.edges.masks)
    f, m = P.fig, P.marks
    # From the side the linen is what is between its edges and not under the arm.
    side = np.zeros_like(masks["front"])
    side[m["waist"] - 12:m["hem"] + 10] = True
    masks["side"] = side
    out, weight = 0, 0
    front = smooth(-.12, .12, -way[..., 2] + .25 * np.maximum(way[..., 1], 0))
    outer = smooth(.55, .80, way[..., 0] * np.sign(at[..., 0]))
    legs = smooth(.66, .88, way[..., 0] * np.sign(at[..., 0])) * (arm < .3) * smooth(P.at["hem"] - .01 * k, P.at["hem"] - .05 * k, at[..., 1]) * smooth(P.at["ankle"] + .01 * k, P.at["ankle"] + .06 * k, at[..., 1])
    arms = outer * smooth(.45, .75, arm) * smooth(P.at["wrist"], P.at["wrist"] + .03 * k, at[..., 1]) * smooth(P.at["shoulder"] + .005 * k, P.at["shoulder"] - .05 * k, at[..., 1])
    beside = np.maximum(legs, arms)
    for name, share in (("front", front * (1 - beside)), ("back", (1 - front) * (1 - beside)), ("side", beside)):
        v = view_class.__new__(view_class)
        v.paint, v.name, v.v, v.on = P, name, f.views.get(name), masks[name]
        got = apart(P, name, masks[name], fur)
        if name == "side":
            q, T = fit.cloud(fit.p), fit.at_
            ys = np.arange(P.at["wrist"] - .02 * k, P.at["shoulder"] + .02 * k, .006 * k)
            v.deep = ys, *depth(q, T["arm"] > .5, ys)
        row, col = v.spot(at, arm, way[..., 0], way[..., 1])
        read = v.read(got, row, col)
        # The hollow of an armpit is drawn as a line.
        out = out + share[..., None] * read
    return out[..., 0].clip(0, 1), out[..., 1].clip(0, 1), out[..., 2].clip(.6, 1.35)


# ---- the patterns ------------------------------------------------------------------------------------------------------
class Coat:
    """What every pattern asks of the places it is on. here: on the figure, at: as painted, both in metres."""

    def __init__(self, here, at, part, arm, down, pale, mark, marks_, rest, P, k, rough):
        self.p, self.at, self.k, self.pale, self.mark, self.rough = here, at, k, pale, mark, rough
        self.tail, self.arm, self.down = part == 3, (arm > .5) | (part == 1), down
        self.leg = ~self.tail & ~self.arm & (at[:, 1] < P.at["crotch"] + .01 * k)
        self.trunk = ~(self.tail | self.arm | self.leg)
        # How far from the palm, and how high above the ground.
        self.palm = np.min([np.linalg.norm(here - rest["Hand" + s] - (rest["Hand" + s] - rest["Elbow" + s]) * .35, axis=1) for s in "LR"], 0)
        self.high = here[:, 1]
        self.big = noise(here, .045, 2) + .4 * noise(here, .018, 3)
        self.back = smooth(-.03, .05, at[:, 2] - marks_)
        self.x = abs(at[:, 0])
        self.outer = np.zeros(len(at))

    def spots(self, gap, size, seed, spread=.3, soft=.2, p=None):
        p = self.p if p is None else p
        c = cKDTree(scatter(p, gap, seed))
        d, i = c.query(p, workers=-1)
        r = size * np.clip(1 + spread * np.random.default_rng(seed).standard_normal(c.n), .45, 1.9)[i]
        return smooth(1 + soft, 1 - soft, d / r + .22 * self.rough), d / r

    def bars(self, across, wide, soft=.18):
        """Lines wherever across passes a whole number."""
        return smooth(wide, wide + soft, abs((across % 1) - .5) * 2 + .10 * self.rough)


def coats(c, body):
    """The eight of the Minou. The sizes are a little larger than on the head, as on any cat."""
    n, base = len(c.p), np.full(len(c.p), .5)
    open_ = 1 - smooth(.25, .8, c.pale)
    soft = lay(base, .93, .92 * c.pale) * np.where(c.tail, 1, 1)
    rings = lambda gap, thin: c.tail * c.bars(c.down * gap + .06 * c.rough, thin, .22)
    tip = c.tail * smooth(.93, .97, c.down)
    along = np.where(c.arm, c.palm, c.high)
    out = {"plain": soft + .04 * c.big * open_}
    dark = np.maximum.reduce([c.arm * smooth(.36, .08, c.palm + .02 * c.rough), c.leg * smooth(.42, .08, c.high + .02 * c.rough), c.tail * smooth(.0, .35, c.down)])
    out["points"] = lay(lay(np.full(n, .62), .72, .5 * c.pale), .02, dark * .97)
    white = np.maximum.reduce([smooth(.35, .75, c.pale + .10 * c.rough) * ~c.arm * ~c.leg, c.arm * smooth(.115, .085, c.palm + .008 * c.rough), c.leg * smooth(.135, .105, c.high + .010 * c.rough), c.tail * smooth(.80, .86, c.down + .02 * c.rough)])
    out["shirtfront"] = lay(np.full(n, .10), 1.0, white)
    # Broken rings, smaller and whole toward the ends of the limbs.
    a, d = c.spots(.046, .0180, 5)
    hole = smooth(.62, .46, d + .2 * c.rough)
    broken = smooth(-.55, -.20, noise(c.p, .012, 8))
    b, _ = c.spots(.030, .0082, 6)
    far = np.maximum(c.arm * smooth(.30, .20, c.palm), c.leg * smooth(.48, .34, c.high))
    t = lay(soft, .0, lay(a * (1 - hole) * broken, b, far) * open_)
    t = lay(t, .36, a * hole * (1 - far) * open_)
    out["rosettes"] = lay(t, .0, np.maximum(rings(8, .45), tip))
    # A tiger: bars down from the spine and in from the sides, rings round the limbs, each narrowing toward the pale fur.
    wander = .55 * noise(c.p, .055, 9) + .12 * c.rough
    turn = np.where(c.trunk, (c.at[:, 1] + .42 * c.x * np.where(c.back > .5, 1, .4)) / .050, np.where(c.arm, c.palm / .046, c.high / .052)) + wander
    # Some bars split, and some stop halfway.
    some = .16 * noise(c.p, .06, 12)
    tiger = c.bars(turn, .40 + some + .30 * smooth(.0, .7, c.pale), .20) * smooth(.85, .35, c.pale) * smooth(.05, .11, np.where(c.arm, c.palm, np.where(c.leg, c.high, 1)))
    spine = c.trunk * smooth(.012, .006, c.x + .004 * c.rough) * smooth(.5, .9, c.back)
    out["tiger"] = lay(lay(soft, .95, .9 * c.pale), .0, np.maximum.reduce([tiger * ~c.tail, spine, rings(10, .42), tip]))
    a, _ = c.spots(.0300, .0088, 11, .25, .18)
    out["spots"] = lay(soft, .0, np.maximum.reduce([a * ~c.tail * (1 - .85 * c.pale), rings(8, .52) * smooth(.30, .45, c.down), a * c.tail * smooth(.45, .30, c.down)]))
    a = noise(c.p, .085, 21) + .15 * noise(c.p, .025, 22) + .05 * c.rough
    b = noise(c.p, .090, 23) + .15 * noise(c.p, .025, 24) + .05 * c.rough
    t = lay(base, 1.0, np.maximum(smooth(.05, .13, a), smooth(.5, .9, c.pale)))
    out["patches"] = lay(t, .0, smooth(.32, .40, b) * (1 - c.pale * .9))
    shade = np.where(c.trunk, .16 + .45 * (1 - c.back), np.where(c.arm, .20 + .45 * smooth(.35, .05, c.palm), np.where(c.leg, .20 + .45 * smooth(.7, .1, c.high), .70 * c.down)))
    out["smoke"] = lay(np.clip(shade + .08 * c.big, 0, 1), .95, c.pale)
    if body in PAINTED:
        # As they were painted, but for the tail, which is not on the painting, and the flanks and the hollows under the arms, which
        # neither view shows well: there the painter's lines would be taken for markings.
        name = PAINTED[body]
        flank = c.trunk * smooth(.50, .72, abs(c.outer))
        if name == "tiger":
            more = c.bars((c.at[:, 1] - .35 * c.at[:, 2]) / .050 + .20 * noise(c.p, .06, 15) + .10 * noise(c.p, .02, 17), .52 + some, .20) * smooth(.70, .25, c.pale)
        else:
            more, _ = c.spots(.0370, .0092, 16, .25, .22, c.p * [1, .72, 1])
            more = more * smooth(.75, .30, c.pale)
        own = lay(soft, .0, lay(c.mark * lay(1., .4, smooth(.45, .85, c.pale)), more, flank) * ~c.tail)
        out[name] = lay(own, .0, np.maximum(rings(10 if name == "tiger" else 8, .42), tip))
    # A marking is not one flat dark, and no hair in it quite like the next.
    dark = np.clip(.12 + .10 * noise(c.p, .025, 51) + .10 * c.rough, .02, .45)
    # And the pale fur is off-white, a little uneven.
    off = np.clip(.20 + .07 * noise(c.p, .03, 52) - .12 * c.rough, .0, .5)
    return {n: np.clip(v + np.maximum(.5 - v, 0) * dark - np.maximum(v - .5, 0) * off, 0, 1) for n, v in out.items()}


def hides(c):
    """The eight of the Frosk, as patterns.py and frosk_marks.py have them: the same sizes and the same wandering."""
    p = c.p
    wobble, big = noise(p, .016, 31), noise(p, .05, 32)
    belly = c.pale * .48 * np.where(c.arm, smooth(.06, .13, c.palm), 1)
    base = .5 + .5 * np.clip(belly * (1 + .16 * noise(p, .020, 38) + .07 * noise(p, .007, 39)), 0, 1)
    clear = 1 - smooth(.10, .34, belly)
    c.rough = wobble * .9
    out = {"plain": base}
    along = np.where(c.arm, c.palm / .042, np.where(c.leg, c.high / .046, (c.at[:, 1] + .25 * c.x) / .046)) + .30 * big
    out["bands"] = lay(base, .0, smooth(.50, .64, abs((along % 1) - .5) * 2 + .08 * wobble) * clear)
    s, _ = c.spots(.0170, .0034, 33, .55, .18)
    t, _ = c.spots(.0340, .0085, 34, .40, .18)
    some = np.clip(smooth(-.35, .45, noise(p, .035, 37) + .45 * (c.back * 2 - 1)), 0, 1)
    out["speckles"] = lay(base, .0, np.maximum(s * some, t) * clear)
    m = noise(p, .052, 35) + .3 * noise(p, .018, 36)
    out["blotches"] = lay(lay(base, .0, smooth(.12, .22, m) * (1 - belly)), 1.0, smooth(.05, .09, m) * smooth(.19, .15, m) * .8)
    # A pale line down the spine, and a dark one along each side from the shoulder, and down the outside of the limbs.
    w = .0025 * wobble + .003 * big
    line = c.trunk * smooth(.0062, .0036, c.x + w) * smooth(.4, .8, c.back)
    t = lay(base, 1.0, line * .9)
    side = np.interp(c.at[:, 1], [c.crotch, c.waist, c.top], [.105, .100, .118]) * c.k
    dark = c.trunk * smooth(.020 * c.k, .012 * c.k, abs(c.x - side + .10 * c.k * c.back * 0) + 2 * w) * smooth(.2, .6, c.back)
    limb = (c.arm | c.leg) * smooth(.35, .75, c.outer) * smooth(-.5, .0, noise(p @ TURNED, .034, 40) + .18 * noise(p @ TURNED, .015, 41)) * smooth(.06, .12, np.where(c.arm, c.palm, c.high))
    out["stripe"] = lay(t, .0, np.maximum(dark, limb))
    s = cKDTree(scatter(p, .027, 41))
    d, _ = s.query(p + .004 * np.stack([noise(p, .02, i) for i in (42, 43, 44)], 1), k=2, workers=-1)
    out["net"] = lay(base, .0, smooth(.0046, .0024, d[:, 1] - d[:, 0]))
    out["dipped"] = lay(base, .0, np.maximum(c.arm * smooth(.16, .07, c.palm + .02 * wobble), c.leg * smooth(.17, .06, c.high + .02 * wobble)))
    s, d = c.spots(.040, .0155, 47, .25, .18)
    t = lay(base, .0, s * clear)
    out["rings"] = lay(t, .85, smooth(.62, .50, d + .1 * wobble) * s * clear)
    return {n: np.clip(v, 0, 1) for n, v in out.items()}


# ---- where they meet the heads -----------------------------------------------------------------------------------------
class Heads:
    """The pictures of the heads, read at places on the neck of the body."""

    def __init__(self, body, line):
        self.body = body
        q, t, uv, _ = under_neck.head_of(body, 1)
        c = np.random.default_rng(0).dirichlet((1, 1, 1), 60)
        self.at, self.uv = np.einsum("kc,tcu->tku", c, q[t]).reshape(-1, 3), np.einsum("kc,tcu->tku", c, uv[t]).reshape(-1, 2)
        near = self.at[:, 1] < line[1].max() + .03
        self.at, self.uv = self.at[near], self.uv[near]
        self.tree = cKDTree(self.at)

    def read(self, picture, p):
        """What a picture of theirs has nearest to these places."""
        d, i = self.tree.query(p, k=3, workers=-1)
        h, w = picture.shape[:2]
        got = picture[(self.uv[i, 1] * h).astype(int) % h, (self.uv[i, 0] * w).astype(int) % w].astype(np.float32)
        w = 1 / np.maximum(d, 5e-4)
        w /= w.sum(1, keepdims=True)
        return (got * (w if got.ndim == 2 else w[..., None])).sum(1)


def hollow(p, n, tris, k):
    """How deep in a fold every corner lies: how much of what is near stands out in front of it."""
    r = np.random.default_rng(1)
    c = r.dirichlet((1, 1, 1), 10)
    cloud = np.einsum("kc,tcu->tku", c, p[tris]).reshape(-1, 3)
    size = np.repeat(np.linalg.norm(np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]]), axis=1)[None], 10, 0).T.reshape(-1)
    pick = r.choice(len(cloud), 60000, p=size / size.sum())
    cloud = cloud[pick]
    out = np.zeros(len(p))
    for wide, much in ((.012 * k, .5), (.035 * k, .5)):
        d, i = cKDTree(cloud).query(p, k=40, distance_upper_bound=wide, workers=-1)
        ok = np.isfinite(d)
        to = cloud[np.where(ok, i, 0)] - p[:, None]
        up = np.einsum("ijk,ik->ij", to, n) / np.maximum(d, .15 * wide)
        out += much * np.where(ok, np.clip(up, 0, 1), 0).sum(1) / np.maximum(ok.sum(1), 1)
    return out


def paint(body, fit, tailor, heads, line, p, spots, normal, drawn, tris, uv, layer, arm, part, down, rest, worn, seam, claws):
    import under
    from under import OUT, SIZE, View, dressed, raised
    P, k, fur = fit.paint, fit.k, body.startswith("fen")
    skin_t = tris[layer == 0]
    deep = np.zeros(len(p))
    used = np.unique(skin_t)
    deep[used] = hollow(p[used], normal[used], np.searchsorted(used, skin_t), k)
    # Which way hair lies: down, along every limb, and forward over the feet. Down the tail along the tail.
    lie = np.tile([0, -1., 0], (len(p), 1))
    foot = part == 2
    lie[foot] = np.where((p[foot, 1] < .075 * k)[:, None], [0, -.35, -1.], [0, -1., -.25])
    of = part == 3
    if of.any():
        bins = np.linspace(down[of].min(), 1, 26)
        middle = np.array([p[of][abs(down[of] - b) < .05].mean(0) if (abs(down[of] - b) < .05).any() else [np.nan] * 3 for b in bins])
        ok = np.isfinite(middle[:, 0])
        middle = np.stack([ndimage.gaussian_filter1d(np.interp(bins, bins[ok], middle[ok, i]), 1.) for i in range(3)], 1)
        way_ = np.gradient(middle, axis=0)
        lie[of] = np.stack([np.interp(down[of], bins, way_[:, i]) for i in range(3)], 1)
    lie -= normal * (lie * normal).sum(1)[:, None]
    lie /= np.maximum(np.linalg.norm(lie, axis=1), 1e-6)[:, None]
    t = len(tris)
    pm.SIZE = SIZE
    flat = uv.reshape(-1, 2) * [1, -1] + [0, 1]
    c = tris.reshape(-1)
    m = pm.spread(flat, np.arange(3 * t).reshape(-1, 3), np.column_stack([p[c], spots[c], normal[c], drawn[c], lie[c], np.repeat(layer, 3), arm[c], np.repeat(part[tris].max(1), 3), down[c], deep[c], np.ones(3 * t)]))
    on = m[..., -1] > 0
    near = ndimage.distance_transform_edt(~on, return_distances=False, return_indices=True)
    m = m[near[0], near[1]].astype(np.float32)
    here, at, face, way, hair = (m[..., i:i + 3] for i in (0, 3, 6, 9, 12))
    lay_, arm, part, down, deep = np.round(m[..., 15]), m[..., 16], np.round(m[..., 17]), m[..., 18], m[..., 19]
    unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-6)
    face, way, hair = unit(face), unit(way), unit(hair)
    pale, mark, shade = views(body, fit, tailor, at, arm, way, View, fur)
    # Nor is the line along an edge of the linen a marking.
    e, y = tailor.edges, at[..., 1]
    turn = np.arctan2(at[..., 0], -(at[..., 2] - (P.side(y, True) + P.side(y, False)) / 2))
    lines = [e.read(e.waist, turn), np.full_like(y, tailor.hem)] + [e.read({v: q[i] for v, q in e.band.items()}, turn) for i in (0, 1) if e.band]
    mark = mark * lay(1., np.min([smooth(.008 * k, .024 * k, abs(y - q)) for q in lines], 0), arm < .4)
    limb_ = np.maximum(smooth(.3, .6, arm), smooth(P.at["crotch"] + .02 * k, P.at["hem"], at[..., 1]))
    if fur:
        pale = smooth(.08, .92, pale) * lay(1., .62, limb_)
    else:
        # What shines on the back is wet and not pale.
        pale = smooth(.10, .95, pale) * lay(1., .60, limb_) * lay(1., .15, smooth(.0, .5, way[..., 2]) * (1 - limb_))
    is_skin = lay_ == 0
    # Hands, feet and tail are not where the paintings have them: they begin as the limb ends, all round, and that fades out.
    ends = (part == 3).astype(np.float32)
    hue_ = np.ones_like(here) if fur else painted_hue(P, fit, tailor, at, arm, way, View).astype(np.float32)
    for kind, joint, before in ((1, "Hand", "Elbow"), (2, "Boot", "Shin")):
        both = [rest[joint + s] for s in "LR"]
        side = np.linalg.norm(here - both[0], axis=-1) < np.linalg.norm(here - both[1], axis=-1)
        for s, mine in (("L", side), ("R", ~side)):
            axis = rest[joint + s] - rest[before + s]
            axis = axis / np.linalg.norm(axis)
            if kind == 2:                       # Down, whatever the bone says.
                axis = np.array([0, -1., 0])
            along = (here - rest[joint + s]) @ axis
            flat_ = here - along[..., None] * axis
            new_ = on & is_skin & (part == kind) & mine
            cut = np.percentile(along[new_], .5)
            limb_end = on & is_skin & (part == 0) & mine & (along > cut - .022 * k) & (along < cut + .004 * k) & ((arm > .5) == (kind == 1))
            i = cKDTree(flat_[limb_end]).query(flat_[new_], k=6, workers=-1)[1]
            a = along[new_] - cut
            pale[new_], shade[new_] = pale[limb_end][i].mean(1), shade[limb_end][i].mean(1)
            hue_[new_] = hue_[limb_end][i].mean(1)
            mark[new_] = mark[limb_end][i].mean(1) * smooth(.03 * k, .0, a)
            ends[new_] = smooth(.0, .085 * k, a)
    shade = lay(shade, 1., ends)
    pale = lay(pale, np.where(part == 1, .10, np.where(part == 2, .12, .30 * smooth(.2, .8, -face[..., 1]))) * (1 if fur else .4), ends)
    q = is_skin
    hq, aq, fq = here[q].astype(np.float64), at[q].astype(np.float64), hair[q].astype(np.float64)
    # The way of the hair wanders.
    if fur:
        fq = fq + .28 * np.stack([noise(hq, .05, s) for s in (71, 72, 73)], 1)
        fq /= np.linalg.norm(fq, axis=1)[:, None]
        fine, locks = strands(hq, fq, .030, .0022, 1), strands(hq, fq, .055, .0060, 2)
        rough = np.clip(.75 * locks + .45 * fine, -2.2, 2.2) * .55
    else:
        rough = noise(hq, .012, 1)
    middle_z = ((P.side(aq[:, 1], True) + P.side(aq[:, 1], False)) / 2)
    coat = Coat(hq, aq, part[q], arm[q], down[q], pale[q], mark[q], middle_z, rest, P, k, rough)
    coat.outer = (way[q][:, 0] * np.sign(aq[:, 0]))
    coat.crotch, coat.waist, coat.top = P.at["crotch"], P.at["waist"], P.at["shoulder"]
    if fur:
        # Every hair has the tone of where it grows, so an edge ends in hairs.
        coat.pale = np.clip(coat.pale + .22 * rough * coat.pale * (1 - coat.pale) * 2, 0, 1)
        coat.mark = smooth(.18, .82, coat.mark + .16 * rough * smooth(.02, .4, coat.mark) * smooth(.98, .6, coat.mark))
    tones = coats(coat, body) if fur else hides(coat)
    # The neck takes over what the heads have there.
    top = Heads(body, line)
    every, high, mid = line
    turn, far = under_neck.polar(hq, mid)
    under_ = np.interp(turn, every, high) - hq[:, 1]
    reach = .050 if fur else .024
    share = smooth(reach, reach * .25, under_) * smooth(.20 * k, .13 * k, far) * (arm[q] < .3) * (part[q] == 0)
    close = share > 0
    level = np.ones(q.sum())
    each = []
    for f in range(1, 6):
        looks = top.read(cv2.imread(str(A / "faces" / ("%s_%d_look.png" % (body, f))), -1)[..., 3], hq[close]) / 255
        theirs = 1 + (looks - .5) * 1.25 if fur else looks * 2
        ring = np.array([np.median(theirs[i]) if (i := (abs((turn[close] - a + 180) % 360 - 180) < 14) & (under_[close] < .012)).sum() > 20 else np.nan for a in range(-180, 180, 15)])
        ok = np.isfinite(ring)
        each.append(ndimage.gaussian_filter1d(np.interp(np.arange(24), np.nonzero(ok)[0], ring[ok], period=24), 1., mode="wrap"))
    ring = np.mean(each, 0)
    print("  %s: beside the neck the heads are %s as light" % (body, ring[::3].round(2)))
    down_ = smooth((.075 if fur else .14) * k, .0, under_) * smooth(.30 * k, .13 * k, far) * (arm[q] < .5) * (part[q] == 0)
    level = lay(1., np.interp(turn, np.arange(-180, 180, 15), ring, period=360), down_)
    for name in tones:
        picture = cv2.imread(str(A / "faces" / ("%s_face_%s.jpg" % (body, name))), 0)
        tones[name][close] = lay(tones[name][close], top.read(picture, hq[close]) / 255, share[close])
    # Its light: the painter's, and the folds of the body.
    folds = 1 - (.95 if fur else .75) * np.clip(deep[q] - .10, 0, .5)
    grain = lay(shade[q], 1., np.maximum(share, 0)) * folds * level
    known = json.loads((A / "faces" / (body + ".json")).read_text())["1"]
    colour = {n: np.array(known[n]) for n in ("skin", "mark", "pale")}
    keep = np.ones(q.sum())                 # What takes the chosen colours. Claws and pads don't.
    hue = np.ones((q.sum(), 3))
    if fur:
        grain = grain * (1 + .050 * np.clip(fine, -2.5, 2.5) + .034 * np.clip(locks, -2.5, 2.5) + .015 * noise(hq, .03, 55))
        horn = np.full(q.sum(), 9.)
        for a, b, ra, rb in claws:
            u = np.clip((hq - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
            horn = np.minimum(horn, np.where(part[q] == 2, np.linalg.norm(hq - a - u[:, None] * (b - a), axis=1) - (ra + (rb - ra) * u), 9))
        horn = smooth(.0012, .0002, horn)
        pads = (part[q] == 2) * smooth(-.72, -.88, face[q][:, 1]) * smooth(.012, .006, hq[:, 1])
        keep = (1 - horn) * (1 - pads)
    else:
        # What is painted on the clothed figure's own hands and feet: creases, nails and the webs between the toes.
        own, g_grain, g_hue = figure(body, hq, part[q])
        fade = own * smooth(.25, .95, ends[q])
        grain = lay(grain, g_grain, fade)
        hue = lay(hue, g_hue, fade[:, None])
        hue = lay(hue, hue_[q], (1 - fade[:, None]) * (1 - ends[q][:, None]) * (1 - share[:, None]))
        grain = grain * (1 + .022 * noise(hq, .0045, 56) + .016 * noise(hq, .011, 57))
        grain = np.clip(grain, .4, 1.6)
    whole = np.full(on.shape, 1.)
    whole[q] = grain
    OUT.mkdir(exist_ok=True)

    def through(tone):
        """As the game will colour it."""
        t = tone[:, None]
        c = np.where(t < .5, colour["mark"] + (colour["skin"] - colour["mark"]) * t * 2, colour["skin"] + (colour["pale"] - colour["skin"]) * (t * 2 - 1))
        return c * grain[:, None]
    skin = np.zeros((*on.shape, 3))
    if fur:
        dots = through(tones[PAINTED[body]])
        # The first of the faces is shown just as it is painted, and so is the neck beside it.
        first = cv2.imread(str(A / "faces" / (body + "_1_color.jpg")))[..., ::-1]
        dots[close] = lay(dots[close], top.read(first, hq[close]) / 255, share[close][:, None])
        dots = lay(dots, np.array([.40, .27, .235]) * grain[:, None], pads[:, None])
        dots = lay(dots, np.array([.20, .165, .14]) * (1 + .5 * np.clip(face[q][:, 1], 0, 1))[:, None], horn[:, None])
    else:
        dots = colour["skin"] * hue * grain[:, None]
    skin[q] = dots * 255
    cloth = linen(P, k, tailor, at, arm, way, lay_, View)
    out = dressed(P, k, here, at[..., 1], way, lay_, skin, cloth, worn)
    cv2.imwrite(str(OUT / (body + "_color.jpg")), out.clip(0, 255)[..., ::-1].astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 92, cv2.IMWRITE_JPEG_SAMPLING_FACTOR, cv2.IMWRITE_JPEG_SAMPLING_FACTOR_444])
    look = np.zeros((SIZE, SIZE, 4), np.float32)
    look[q, 1] = keep
    look[..., 3] = .5
    look[q, 3] = np.clip(.5 + (grain - 1) / 1.25 if fur else grain / 2, 0, 1)
    cv2.imwrite(str(OUT / (body + "_look.png")), (look[..., [2, 1, 0, 3]] * 255 + .5).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])
    for name, tone in tones.items():
        g = np.full(on.shape, .5, np.float32)
        g[q] = tone
        cv2.imwrite(str(OUT / ("%s_%s.jpg" % (body, name))), (g * 255 + .5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 88])
    plain = np.where(q[..., None], whole[..., None] * 140, out)
    raised(body, plain, np.where(q, .020 if fur else .016, .018))
    # How light each of the five is beside the neck, against the middle of them: the shader makes that good (under.gd).
    return [np.clip(e / ring, .6, 1.5) for e in each]


def painted_hue(P, fit, tailor, at, arm, way, view_class):
    """How the hide turns from green to gold to blue in the paintings, beside its usual colour there."""
    out = 0
    front = smooth(-.12, .12, -way[..., 2])[..., None]
    for name, share in (("front", front), ("back", 1 - front)):
        v = view_class.__new__(view_class)
        v.paint, v.name, v.v = P, name, P.fig.views[name]
        raw = cv2.GaussianBlur(P.fig.picture.astype(np.float32), (0, 0), 4)
        on = tailor.edges.masks[name]
        near = ndimage.distance_transform_edt(ndimage.binary_dilation(on, iterations=9), return_distances=False, return_indices=True)
        raw = raw[near[0], near[1]]
        turn = raw / np.maximum(raw @ GREY, 1)[..., None]
        wide = cv2.GaussianBlur(turn, (0, 0), 90)
        row, col = v.spot(at, arm, way[..., 0], way[..., 1])
        out = out + share * v.read((turn / wide).astype(np.float32), row, col)
    return out.clip(.8, 1.25)


def figure(body, p, part):
    """The clothed figure's hands and feet as painted: which places are theirs, their light and grain, and their hue."""
    uv, joints, weights, tris, bones, q = pm.load(A / (body + "_gear.glb"))
    size = pm.SIZE
    pm.SIZE = 1024
    m = pm.spread(uv, tris, np.column_stack([q, np.ones(len(q))]))
    pm.SIZE = size
    look = cv2.resize(cv2.imread(str(A / (body + "_gear_look.png")), -1), (1024, 1024), interpolation=cv2.INTER_AREA)
    im = cv2.resize(cv2.imread(str(A / (body + "_gear_color.jpg")))[..., ::-1], (1024, 1024), interpolation=cv2.INTER_AREA) / 255.
    on = (m[..., 3] > 0) & (look[..., 1] > 200)
    tree = cKDTree(m[on][:, :3])
    ours = np.isin(part, (1, 2))
    own, grain, hue = np.zeros(len(p)), np.ones(len(p)), np.ones((len(p), 3))
    d, i = tree.query(p[ours], k=3, workers=-1)
    w = 1 / np.maximum(d, 3e-4) ** 2
    w /= w.sum(1, keepdims=True)
    own[ours] = d[:, 0] < .006
    grain[ours] = (look[on][:, 3][i] / 127.5 * w).sum(1)
    turn = im[on] / np.maximum(im[on] @ GREY, .02)[:, None]
    turn = turn / np.median(turn, 0)
    hue[ours] = (turn[i] * w[..., None]).sum(1).clip(.7, 1.4)
    return own, grain, hue


def linen(P, k, tailor, at, arm, way, lay_, view_class):
    """The shorts and the band as painted: as in under.paint."""
    e, y = tailor.edges, at[..., 1]
    turn = np.arctan2(at[..., 0], -(at[..., 2] - (P.side(y, True) + P.side(y, False)) / 2))
    top, low = e.read(e.waist, turn), np.full_like(y, tailor.hem)
    if e.band:
        up, down = ({v: q[i] for v, q in e.band.items()} for i in (0, 1))
        top, low = np.where(lay_ == 3, e.read(up, turn), top), np.where(lay_ == 3, e.read(down, turn), low)
    edge, run = 13 * P.metre, 48 * P.metre
    drawn = np.minimum(y, top) - edge * np.clip(1 - (top - y) / run, 0, 1)
    drawn = np.maximum(drawn, low) + edge * np.clip(1 - (y - low) / run, 0, 1)
    front = smooth(-.30, .30, -way[..., 2] + .35 * np.maximum(way[..., 1], 0))[..., None]
    out = 0
    for name, share in (("front", front), ("back", 1 - front)):
        view = view_class.__new__(view_class)
        view.paint, view.name, view.v, view.on = P, name, P.fig.views[name], e.masks[name]
        raw = P.fig.picture.astype(np.float32)
        view.cloth = view_class.even(view_class.over(raw, ~ndimage.binary_erosion(view.on, iterations=8)), .7, 44)
        row, col = view.spot(np.stack([at[..., 0], drawn, at[..., 2]], -1), arm, 0 * way[..., 0], 0 * way[..., 1], start=.35)
        out = out + share * view.read(view.cloth, row, col)
    return out
