"""What a Frosk's and a Minou's bare body has that no other has (under.py): a Minou's paws and the root of the tail, and the
lower line that both their heads meet the body along.

Paws: the figures have only ever worn boots. A paw is made as the heads of these people were (fen_form.py): solid masses that
melt into each other, heel, instep and four toes, each with its claw. It stands where the boot stands, and is as long as painted.
It is sewn on as a hand is (under_hands.py), and so are the webbed feet of the Frosk, which are the clothed figure's own.
Tails: the clothed figure's own too. It was made to come out of a slit in the tunic, up to 10 cm behind the back. With the
tunic off it goes on from there to the seat.
Besides what under.py needs: pip install scikit-image meshoptimizer xatlas.
"""
import numpy as np
from scipy import ndimage
from scipy.interpolate import CubicHermiteSpline

import under_neck
from face_bodies import BODIES
from under_fit import smooth
from under_hands import closed, rim, turned, zipped
from under_neck import EVERY, STEP, TURNS, bones, head_of, joined, polar, sliced, thick

PEOPLE = ("fen_m", "fen_f", "thoom_m", "thoom_f")
# How high the body goes up to meet the head, in metres, by degrees from the front: down where all five faces of a body still have
# the same neck and it doesn't bend yet. The Frosk's heads end higher at the nape than in front. ease: over how much height above
# that a face comes to the neck.
LINES = {"fen_f": (((0, 1.532), (60, 1.538), (110, 1.552), (180, 1.562)), .035), "fen_m": (((0, 1.585), (60, 1.590), (110, 1.602), (180, 1.612)), .035),
         "thoom_f": (((0, 1.163), (25, 1.173), (55, 1.192), (90, 1.211), (135, 1.229), (180, 1.233)), .016),
         "thoom_m": (((0, .996), (30, 1.030), (60, 1.066), (90, 1.086), (115, 1.104), (150, 1.119), (180, 1.118)), .030)}
# How steeply the body runs out from there, across for each metre down.
SLOPE = {"fen_f": ((0, .25), (180, .25)), "fen_m": ((0, .4), (90, .7), (180, .4)), "thoom_f": ((0, .3), (180, .3)), "thoom_m": ((0, .1), (55, .2), (85, .7), (150, .8), (180, .3))}


class Heads(under_neck.Heads):
    """The five heads where they meet such a body."""

    def __init__(self, body, k):
        x, z, _ = BODIES[body]["neck"]
        table, self.ease = LINES[body]
        high = np.interp(abs(EVERY), *np.array(table).T)
        self.high = ndimage.gaussian_filter1d(high, 1.5, mode="nearest")
        self.k, self.x, self.z, self.low_by, self.straight, self.slope = k, x, z, 0, True, np.interp(abs(EVERY), *np.array(SLOPE[body]).T)
        # The neck of the body turns about the middle of theirs all along the line (under_neck.join).
        self.chin, self.pit = self.high.min() + .03 * k, self.high.min() - .06 * k
        self.low, many = self.high.min() - .02, int((np.ptp(self.high) + .05) / STEP) + 1
        reach, hold = [], []
        for f in range(1, 6):
            p, t, _, h = head_of(body, f)
            q, h = thick(p, t, 60), thick(np.repeat(h[:, None], 3, 1), t, 60)[:, 0]
            turn, far = polar(q, lambda y: (x, z))
            ring = np.full(TURNS, np.nan)
            for i in range(TURNS):
                a = (i + .5) * 360 / TURNS - 180
                near = (abs((turn - a + 180) % 360 - 180) < 7) & (abs(q[:, 1] - np.interp(a, EVERY, self.high) - .004) < .005) & (far < .20)
                ring[i] = np.percentile(far[near], 85) if near.sum() > 5 else np.nan
            ok = np.isfinite(ring)
            reach.append(np.interp(np.arange(TURNS), np.nonzero(ok)[0], ring[ok], period=TURNS))
            hold.append([np.median(h[i]) if (i := (abs(q[:, 1] - y) < STEP) & (far < .16)).sum() > 9 else np.nan for y in self.low + (np.arange(many) + .5) * STEP])
        self.each = np.array(reach)
        # Halfway between the slimmest and the thickest, a little nearer the most of them. The broad heads of some Frosk women hang
        # over a neck as slim as the others'.
        ring = (np.median(reach, 0) * 2 + np.min(reach, 0) + np.max(reach, 0)) / 4 if body != "thoom_f" else np.minimum(np.min(reach, 0), .052)
        ring = ndimage.gaussian_filter1d((ring + ring[::-1]) / 2, 1.2, mode="wrap")
        self.ring = np.tile(ring, (many, 1))
        self.heights = self.low + (np.arange(many) + .5) * STEP
        hold = np.array(hold)
        none = np.isnan(hold).all(0)
        hold[:, none] = 0
        self.hold = np.maximum.accumulate(np.nanmedian(hold, 0))

    def line(self):
        return self.high

    def throat(self):
        return self.ring


def ankles(feet, new, k, ankle):
    """Where the figure's own shins are, from a cloud of places on each of its bare feet: a line through the middle of each from its
    narrowest slice up, read at the ankle of the painting (ankle: how high that is) and at the knee."""
    out = {}
    for s, own in zip("LR", feet):
        ys = np.arange(.07, new["Shin" + s][1] * .66, .006)
        cuts = [own[abs(own[:, 1] - y) < .004] for y in ys]
        i = int(np.argmin([np.ptp(c[:, 2]) + np.ptp(c[:, 0]) if len(c) > 30 else 9 for c in cuts]))
        i = min(i, len(ys) - 6)
        middle = np.array([(c.min(0) + c.max(0)) / 2 for c in cuts[i:]])
        x, z = np.polyfit(ys[i:], middle[:, 0], 1), np.polyfit(ys[i:], middle[:, 2], 1)
        for name, y in (("Boot", ankle), ("Shin", new["Shin" + s][1])):
            out[name + s] = np.array([np.polyval(x, y), y, np.polyval(z, y)])
    return out


# ---- paws -------------------------------------------------------------------------------------------------------------
def ball(q, at, r):
    """How far outside an egg, about."""
    d = (q - at) / r
    n = np.linalg.norm(d, axis=-1)
    return n * (n - 1) / np.maximum(np.linalg.norm(d / r, axis=-1), 1e-9)


def rod(q, a, b, ra, rb, flat=1.):
    """And outside a tapering rod with round ends. flat: how much lower than wide it is."""
    s = np.array([1, 1 / flat, 1])
    a, b, q = np.asarray(a, float) * s, np.asarray(b, float) * s, q * s
    u = b - a
    t = np.clip((q - a) @ u / (u @ u), 0, 1)
    return (np.linalg.norm(q - a - t[..., None] * u, axis=-1) - (ra + (rb - ra) * t)) * min(1, flat)


def melt(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def paw(long, wide, ankle, thick_, budget=900):
    """A cat's hind foot flat on the ground: x outward, y up and z back, from the middle of the ankle. long, wide: as painted.
    ankle: how high that is, and thick_: how thick, across and from front to back. Gives places, triangles, corners laid flat, and the claws: from where to where, and how thick at both ends."""
    from skimage.measure import marching_cubes
    import xatlas
    s, w = long / .25, wide / .112
    cell = .0024 * s
    axes = [np.arange(-.075 * w, .080 * w, cell), np.arange(-.006, ankle + .085, cell), np.arange(-.205 * s, .085 * s, cell)]
    q = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    a, b = thick_
    at = lambda x, y, z: np.array([x * w, y * s, z * s])
    column = q / np.array([a, 1, b])
    d = np.maximum((np.hypot(column[..., 0], column[..., 2]) - 1) * min(a, b), -9)
    d = np.maximum(d, .045 * s - q[..., 1])
    # Heel, instep and ball.
    d = melt(d, ball(q, at(0, .031, .032), np.array([.031 * w, .035 * s, .036 * s])), .030 * s)
    d = melt(d, rod(q, at(0, .060, .000), at(.002, .036, -.080), .034 * w, .036 * w, .86), .034 * s)
    d = melt(d, rod(q, at(.006, .024, .020), at(.004, .022, -.085), .026 * w, .030 * w, .72), .020 * s)
    d = melt(d, ball(q, at(.002, .026, -.095), np.array([.050 * w, .026 * s, .046 * s])), .022 * s)
    claws = []
    for x, z, r in ((-.0405, -.133, .0155), (-.0150, -.149, .0170), (.0135, -.148, .0168), (.0405, -.130, .0152)):
        toe = rod(q, at(x * .86, .030, z + .046), at(x * .98, .033, z + .014), .0130 * w, r * w * .98)
        toe = melt(toe, rod(q, at(x * .98, .033, z + .014), at(x * 1.03, .0165, z - .004), r * w * .98, r * w * .94), .008 * s)
        d = melt(d, toe, .0055 * s)
        claws.append((at(x * 1.03, .021, z - .013), at(x * 1.05, .0095, z - .0275), .0046 * w, .0012 * w))
        d = melt(d, rod(q, *claws[-1]), .0022 * s)
    # Flat underneath, a little rounded at the edge.
    d = -melt(-d, q[..., 1], .008)
    d = np.where(q[..., 1] > ankle + .080, np.maximum(d, q[..., 1] - ankle - .080), d)
    p, t, _, _ = marching_cubes(np.pad(d, 1, constant_values=1.), 0., spacing=(cell,) * 3)
    p = p - cell + [x[0] for x in axes]
    if np.einsum("ij,ij->i", np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]), p[t].mean(1) - p.mean(0)).sum() < 0:
        t = t[:, ::-1]
    p, t = fewer(p, t, budget)
    atlas, how = xatlas.Atlas(), xatlas.ChartOptions()
    how.max_cost, how.normal_deviation_weight, how.max_iterations = 9., 1.0, 4
    atlas.add_mesh(p.astype(np.float32), t.astype(np.uint32))
    atlas.generate(chart_options=how)
    many, index, uv = atlas[0]
    return p[many], index.astype(int), uv.astype(float), claws


def fewer(p, t, budget):
    """The same with fewer triangles, more of them where it turns: meshoptimizer (MIT licence), as in fen_build.py."""
    import ctypes as ct
    from meshoptimizer._loader import lib
    n = np.zeros_like(p)
    f = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    for i in range(3):
        np.add.at(n, t[:, i], f)
    n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]
    size = np.ptp(p, 0).max()
    ints, floats = ct.POINTER(ct.c_uint), ct.POINTER(ct.c_float)
    call = lib.meshopt_simplifyWithAttributes
    call.argtypes = [ints, ints, ct.c_size_t, floats, ct.c_size_t, ct.c_size_t, floats, ct.c_size_t, floats, ct.c_size_t, ct.c_void_p, ct.c_size_t, ct.c_float, ct.c_uint, floats]
    call.restype = ct.c_size_t
    index, places, more, much = t.astype(np.uint32).ravel(), np.ascontiguousarray((p / size).astype(np.float32)), np.ascontiguousarray((n * .035).astype(np.float32)), np.ones(3, np.float32)
    out = np.empty_like(index)
    many = call(out.ctypes.data_as(ints), index.ctypes.data_as(ints), len(index), places.ctypes.data_as(floats), len(places), 12,
                more.ctypes.data_as(floats), 12, much.ctypes.data_as(floats), 3, None, budget * 3, 1.0, 0, None)
    used, t = np.unique(out[:many], return_inverse=True)
    return p[used], t.reshape(-1, 3)


def paws(body, fit, new, boots, names):
    """Both, where the boots of the clothed figure stand (boots: a cloud of places on each). As a skin for under_hands.hands."""
    P, k = fit.paint, fit.k
    at = P.at
    leg = lambda y: P.half("leg", y, 1) - P.half("leg", y, 0)
    thick_ = float(leg(at["ankle"] + .035 * k)) / 2, float(P.side(at["ankle"] + .06 * k, False) - P.side(at["ankle"] + .06 * k, True)) / 2
    if body == "fen_m":            # From the side his other leg stands ahead of it.
        thick_ = thick_[0], thick_[0] * 1.12
    from under_fit import FOOT
    out, first, all_ = [], 0, []
    for s, sign in (("L", -1), ("R", 1)):
        a, shin = new["Boot" + s], new["Shin" + s]
        q = boots[(sign + 1) // 2]
        q = q[q[:, 1] < .05 * k]
        # Which way it points: along the sole.
        c = q[:, [0, 2]] - q[:, [0, 2]].mean(0)
        way = np.linalg.svd(c, full_matrices=False)[2][0]
        way = way if way[1] < 0 else -way
        p, t, uv, claws = paw(FOOT[body], {"fen_m": .124, "fen_f": .106}[body], a[1], thick_)
        t = t if sign > 0 else t[:, ::-1]
        # Forward is -z; over the ankle it leans with the shin.
        right = np.array([-way[1], way[0]])
        lean = (shin - a) / (shin - a)[1]
        w = np.zeros((len(p), len(names)))
        share = smooth(a[1] - .005, a[1] + .055, p[:, 1])
        w[:, names.index("Boot" + s)], w[:, names.index("Shin" + s)] = 1 - share, share

        def put(p):
            x, up = p[..., 0] * sign, np.maximum(p[..., 1] - a[1], 0)
            return np.stack([a[0] + x * right[0] - p[..., 2] * way[0] + up * lean[0], p[..., 1], a[2] + x * right[1] - p[..., 2] * way[1] + up * lean[2]], -1)
        g = put(p)
        all_ += [(put(c[0]), put(c[1]), *c[2:]) for c in claws]
        out.append((g, t + first, uv, w))
        first += len(p)
    p, t, uv, w = [np.concatenate(v) for v in zip(*out)]
    return p, t, uv, w, all_, np.repeat([-1, 1], [len(o[1]) for o in out])


# ---- tails ------------------------------------------------------------------------------------------------------------
def tail(gear, mine, root, k, around, names, many=16):
    """The clothed figure's tail, cut straight where it is whole and led on to the seat. root: where on the seat it comes out, and
    which way. As one of under_hands.hands()'s, but sewn to nothing: it starts inside the body."""
    gp, gt, guv, gw = gear
    line = np.array([int(n[4:]) if n.startswith("Tail") else 0 for n in names])
    _, one, weld = np.unique(np.round(gp, 5), axis=0, return_index=True, return_inverse=True)
    weld = weld.reshape(-1)
    t, c = weld[gt[mine]], gt[mine]
    good = (t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])
    t, c = t[good], c[good]
    q, w = gp[one], gw[one]
    used = np.unique(t)
    # Straight across, a little below its ragged upper end. Which way it goes there: from the middle of one slice to the next.
    top = np.percentile(q[used, 1], 99.7)
    slices = [q[used][abs(q[used, 1] - y) < .012 * k].mean(0) for y in (top - .050 * k, top - .110 * k)]
    axis = (slices[1] - slices[0]) / np.linalg.norm(slices[1] - slices[0])
    at = slices[0]
    round_ = lambda p: around(p, at, axis, np.array([0, 0, 1.]))
    near = np.linalg.norm(q - at, axis=1) < .30 * k
    over = np.where(near, -round_(q)[0], -1)
    t, c, ends, flat = sliced(t, c, np.where(abs(over) < 1e-6, 1e-6, over), len(guv))
    first = len(q)
    q, w, uv = joined(q, ends), joined(w, ends), joined(guv, flat)
    _, turn, reach, _ = round_(q)
    edge, ta = turned(rim(t, first, turn, reach), turn)
    mend = closed(t, edge)
    mid = q[edge].mean(0)
    wide = np.median(np.linalg.norm(q[edge] - mid, axis=1))
    # From inside the seat out and down to that cut, as one bow, a little thicker at the root.
    start, out_ = root
    far = np.linalg.norm(mid - start)
    path = CubicHermiteSpline([0, 1], np.array([start, mid]), np.array([out_ * far * 1.25, axis * far * 1.05]))
    n_rows = 9
    us = np.linspace(0, 1, n_rows + 1)[:-1]
    ways = np.arange(many) * 360. / many - 180 + 180. / many
    ring = np.stack([np.interp(ways, ta, (q[edge] - mid)[:, i], period=360) for i in range(3)], 1)
    side0 = np.array([0, 0, 1.]) - axis * axis[2]
    side0 /= np.linalg.norm(side0)
    up0 = np.cross(axis, side0)
    rows, weights = [], []
    hips, tail1 = names.index("Hips"), names.index("Tail1")
    edge_w = np.stack([np.interp(ways, ta, w[edge][:, i], period=360) for i in range(w.shape[1])], 1)
    for u in us:
        p_, d = path(u), path(u, 1)
        d = d / np.linalg.norm(d)
        side = side0 - d * (d @ side0)
        side /= np.linalg.norm(side)
        up = np.cross(d, side)
        a = np.radians(ways)
        circle = np.outer(np.cos(a), side) + np.outer(np.sin(a), up)
        own = np.outer(ring @ side0, side) + np.outer(ring @ up0, up)
        r = wide * (1 + .42 * (1 - u) ** 2)
        s = smooth(.35, 1, u)
        rows.append(p_ + circle * r * (1 - s) + own * s)
        h = smooth(.15, 1.05, u)
        first_w = np.zeros(w.shape[1])
        first_w[hips], first_w[tail1] = 1 - min(h * 1.6, 1), min(h * 1.6, 1)
        weights.append(first_w * (1 - h) + edge_w * h)
    used = np.unique(t)
    into = np.full(len(q), -1)
    into[used] = np.arange(len(used))
    m = len(used)
    P, W = np.concatenate([q[used], *rows]), np.concatenate([w[used], *weights])
    rings = [(m + i * many + np.arange(many), ways) for i in range(n_rows)] + [(into[edge], ta)]
    girth = 2 * np.pi * wide / 360
    steps = np.r_[0, np.cumsum([np.linalg.norm(path(b) - path(a)) for a, b in zip(np.r_[us], np.r_[us[1:], 1])])]
    laid = [np.stack([(np.r_[a, a[0] + 360] + 180) * girth, np.full(len(a) + 1, h)], 1) for (_, a), h in zip(rings, steps)]
    starts = np.r_[0, np.cumsum([len(x) for x in laid])]
    T, C = [into[t]], []
    for i in range(n_rows):
        (low, a), (high, b) = rings[i], rings[i + 1]
        z = zipped(a, b)
        T.append(np.array([[(low, high)[g][j % len((low, high)[g])] for g, j in tri] for tri in z]))
        C.append(np.array([[starts[i + g] + j for g, j in tri] for tri in z]))
    if len(mend):
        ab, ac = q[mend[:, 1]] - q[mend[:, 0]], q[mend[:, 2]] - q[mend[:, 0]]
        long_ = np.maximum(np.linalg.norm(ab, axis=1), 1e-5)
        along = (ac * ab).sum(1) / long_
        high = np.sqrt(np.maximum((ac ** 2).sum(1) - along ** 2, (.1 * long_) ** 2))
        flat_mend = np.stack([np.stack([0 * long_, 0 * long_], 1), np.stack([long_, 0 * long_], 1), np.stack([along, high], 1)], 1)
        T.append(into[mend]), C.append(starts[-1] + np.arange(mend.size).reshape(-1, 3)), laid.append(flat_mend.reshape(-1, 2))
    strip_t, strip_c = np.concatenate(T[1:]), np.concatenate(C)
    # Facing out from the bow.
    line_ = path(np.linspace(0, 1, 60))
    from scipy.spatial import cKDTree
    c_ = P[strip_t].mean(1)
    out_way = c_ - line_[cKDTree(line_).query(c_)[1]]
    f = np.cross(P[strip_t[:, 1]] - P[strip_t[:, 0]], P[strip_t[:, 2]] - P[strip_t[:, 0]])
    wrong = (f * out_way).sum(1) < 0
    strip_t[wrong], strip_c[wrong] = strip_t[wrong][:, ::-1], strip_c[wrong][:, ::-1]
    ids = np.unique(c)
    c = np.searchsorted(ids, c)
    # How far down it each place is, 0 at the seat and 1 at the tip.
    length = np.linalg.norm(path(.5) - start) * 2
    share = W[:, line > 0]
    down = (share @ line[line > 0]) / np.maximum(share.sum(1), 1e-6)
    lines = np.r_[(down[:m] - 1) / max(line.max() - 1, 1), np.repeat(us - 1, many) * length / .60]
    return dict(p=P, w=W, t=np.concatenate([T[0], strip_t]), c=np.concatenate([c, strip_c + len(ids)]), flat=np.concatenate([uv[ids], np.concatenate(laid)]),
                palm=np.arange(len(t) + len(strip_t)) < len(t), base=0, along=lines, path=line_)
