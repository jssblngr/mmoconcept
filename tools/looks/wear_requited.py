"""The Requited's: the frontier's harness, leg plates and sabatons in paler, cleaner steel with a gilt edge, and the sun tabard
(docs/art/concepts/equipment/requited.jpg).

The tabard goes where a cloak would. It is laid over the harness on every body, and lies closer when nothing as thick is under it
(Garment.slim; game/worn.gd says when). Its sun is drawn here and not painted. The rays point at the disc.
"""
from functools import lru_cache

import cv2
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree

import wear as W
import wear_plate as P
from under_fit import smooth

GILT = (201., 160, 78)
THREAD = (170., 118, 38)                                 # The gold on the wool.
LOOK = dict(edge=GILT, clean=.85, pale=1.08)
WAIST, HEM, SLIT = 1.082, .565, .963                    # Where the skirts begin, how low they hang, and where the back opens.
SUN = np.array([0., 1.252])                              # The middle of the disc, on chest and back.
DISC, TIP, TAIL = .043, .054, .114                      # Its size, and where the rays begin and end, from there.


def chest():
    return P.harness("requited_chest", **LOOK)


def legs():
    return P.leg_plates("requited_legs", **LOOK)


def boots():
    return P.sabatons("requited_boots", **LOOK)


# ---------------------------------------------------------------- the tabard

@lru_cache(None)
def plates():
    """The harness and the leg plates of the frontier on the base, and which of their triangles a tabard goes over."""
    h, l = P.harness().done(), P.leg_plates().done()
    # Breast, back, hip plates, collar, belt: neither linen nor shoulders nor arms.
    a = np.isin(h.face["group"], [*range(2, 10), *range(24, 27)])
    b = l.face["metal"] > .5
    return h, a, l, b


@lru_cache(None)
def steel(body):
    """All that is under it, as one surface on a body, or on the base as drawn (None)."""
    h, a, l, b = plates()
    p = [g.p if body is None else (g.fit(body) if g.fit else W.fitted(g, body))[0] for g in (h, l)]
    return W.Surface(np.concatenate(p), np.concatenate([h.tris[a], l.tris[b] + len(p[0])]), size=.004 * (1 if body is None else W.stand(body)[3]))


@lru_cache(None)
def cloth(body):
    """All that may be under it when no plate is: skin, the painted tunic and trousers, and the fine shirt."""
    here = W.under(body)[0]
    shirt = W.made("shirt")[0]
    v = W.fitted(shirt, body)[0]
    own = (shirt.face["hidden"] == 0) & (shirt.of["arm"][shirt.tris].max(1) < .4)
    all_ = [here[n] for n in ("trunk", "legL", "legR")] + [W.Surface(v, shirt.tris[own])] + [here[n] for n in ("hose", "tunic") if n in here]
    out = W.Surface.__new__(W.Surface)
    out.q, out.n = np.concatenate([s.q for s in all_]), np.concatenate([s.n for s in all_])
    # A sleeve is no part of it, nor what else hangs on an arm.
    arm = np.minimum(*(here[n].tree.query(out.q)[0] for n in ("armL", "armR")))
    keep = np.min([here[n].tree.query(out.q)[0] for n in ("trunk", "legL", "legR")], 0) < arm + .004
    out.q, out.n = out.q[keep], out.n[keep]
    out.tree = cKDTree(out.q)
    return out


def body_part(b):
    """Chest and back in one with the straps, cut from the body and drawn taut over the steel."""
    p = b.p
    x, y, z = abs(p[:, 0]), p[:, 1], p[:, 2]
    hole = np.interp(y, [1.215, 1.245, 1.29, 1.35, 1.42, 1.60], [.40, .152, .131, .117, .107, .106])
    deep = .090 + (.050 - .090) * smooth(-.02, .06, z)
    neck = np.where(y > 1.515, x - .076, (np.hypot(x / .076, (y - 1.515) / deep) - 1) * .06)
    f = np.minimum(np.minimum(y - WAIST, hole - x), np.minimum(neck, np.where(b.arm > .75, -1, 1)))
    q, t, c, uv, _, (n,) = W.clipped(p, b.tris, b.corner, b.uvs, f, (b.n,))
    keep = W.joined_up(q, t, 1)
    t, c = t[keep], c[keep]
    under = steel(None)
    q = q + n * .022
    q = W.relaxed(q, t, under, .006, 60, .5)
    q = W.relaxed(q, t, under, .005, 10, .35, edge_y=False)
    # The straps lie smooth.
    one = W.together(q)
    m, s = W.links(t, len(q), one), np.zeros((one.max() + 1, 3))
    s[one] = q
    for _ in range(12):
        s = s + (m @ s - s) * (.5 * smooth(1.42, 1.48, s[:, 1]))[:, None]
    q = s[one]
    # A little fuller over the belt.
    n = W.normals(q, t)
    q = q + n * (.007 * np.exp(-((q[:, 1] - 1.135) / .030) ** 2))[:, None]
    # Welded, and laid flat as a front and a back, so that the sun has straight lines.
    one = W.together(q)
    _, i = np.unique(one, return_index=True)
    q, t = q[i], one[t]
    q, t, _, _, _ = P.thinned(q, t, t, q[:, :2], 1300)
    back = q[t].mean(1)[:, 2] > np.interp(q[t].mean(1)[:, 1], [1.2, 1.48], [.010, .035])
    turn = np.where(back[:, None], np.arctan2(-q[t][..., 0], q[t][..., 2] - .01), np.arctan2(q[t][..., 0], -(q[t][..., 2] - .01)))
    side = np.where(back[:, None], .15 - q[t][..., 2], q[t][..., 2] + .13)
    flat = np.stack([turn * .15, q[t][..., 1] + .8 * side * smooth(1.36, 1.46, q[t][..., 1])], -1)
    corner, at = np.unique(np.c_[t.ravel(), np.repeat(back, 3)], axis=0, return_inverse=True)
    uv = np.zeros((len(corner), 2))
    uv[at.reshape(-1)] = flat.reshape(-1, 2)
    return q, t, at.reshape(-1, 3), uv


@lru_cache(None)
def around():
    """How far steel and legs reach round the hips and thighs at every height, by turn, for the skirts to hang clear of."""
    b = W.base()
    q = np.concatenate([steel(None).q, P.cloud("trunk")])
    ys = np.arange(HEM - .02, 1.12, .01)
    out = []
    for y in ys:
        s = q[abs(q[:, 1] - y) < .010][:, [0, 2]]
        out.append(P.ringed(np.r_[s, s * [-1, 1]], np.array([0, .010])))
    # As wide as painted, and never narrower further down.
    a = np.radians(np.arange(72) * 5.)
    wide = np.interp(ys, [HEM, .80, .95, 1.03, 1.08], [.222, .212, .196, .165, .150])
    front, back = np.interp(ys, [HEM, .80, 1.0, 1.08], [.175, .160, .142, .130]), np.interp(ys, [HEM, .80, .92, 1.0, 1.08], [.182, .176, .165, .142, .118])
    oval = np.array([1 / np.sqrt((np.sin(a) / w) ** 2 + (np.cos(a) / np.where(np.cos(a) > 0, f, k)) ** 2) for w, f, k in zip(wide, front, back)])
    r = np.maximum(np.array(out) + .010, oval)
    r = np.maximum.accumulate(r[::-1], 0)[::-1]
    return ys, ndimage.gaussian_filter(r, (1.5, 1), mode=("nearest", "wrap"))


def skirt():
    """The right half below the belt, from the slit in front round to the one behind."""
    u = np.r_[0, .012, np.linspace(.05, .95, 19), .988, 1]
    v = np.r_[0, .04, .10, .18, np.linspace(.27, 1, 9)]
    U, V = np.meshgrid(u, v)
    Y = WAIST + (HEM - WAIST) * V
    # Open in front all the way, and behind from a hand below the belt.
    first = 1.0 + 7.0 * smooth(1.06, HEM, Y)
    last = 180 - 7.0 * smooth(SLIT, HEM, Y) * (Y < SLIT + .001)
    A = first + (last - first) * U
    ys, r = around()
    f = np.clip((Y - ys[0]) / .01, 0, len(ys) - 1.001)
    i, s = f.astype(int), f % 1
    t = A / 5
    j, w = t.astype(int) % 72, t % 1
    R = (r[i, j] * (1 - w) + r[i, (j + 1) % 72] * w) * (1 - s) + (r[i + 1, j] * (1 - w) + r[i + 1, (j + 1) % 72] * w) * s
    # Folds, from the belt down.
    R = R + .0075 * smooth(.02, .35, V) * (np.sin(np.radians(A * 9 + 20)) + .5 * np.sin(np.radians(A * 17 + 70)))
    a = np.radians(A)
    rows = np.stack([R * np.sin(a), Y, .010 - R * np.cos(a)], -1)
    rows[..., 0] = np.where(U == 1, np.where(Y >= SLIT, 0, rows[..., 0]), rows[..., 0])
    # It goes along with the thigh a little more than the hip plates under it.
    # Behind, where the hip plates stay with the hips, that begins lower down.
    share = ((.84 * smooth(1.04, .82, Y) + .14 * smooth(.86, .74, Y)) * smooth(120, 80, A) + .82 * smooth(.93, .72, Y) * smooth(80, 120, A)) * np.where(Y > SLIT - .001, 1 - smooth(120, 178, A), 1 - .25 * smooth(130, 178, A))
    return rows, share


def tabard():
    b = W.base()
    g = W.Garment("sun_tabard", "Mantle", "requited", under_cloak=False, open_below=True)
    g.level = .6
    g.mine = lambda view, s, x, y: (y > HEM - .02) & (y < 1.46) & (s.lab[..., 0] > 58) & (s.lab[..., 2] > 9) & (s.lab[..., 2] < 34) & (s.lab[..., 1] < 9)
    q, t, c, uv = body_part(b)
    wool = dict(rough=.96, crease=180)
    g.add(q, t, c, uv, gap=.012, arm=0, reach=.08, bones=P.trunk(q[:, 1]), dense=1.45, **wool)
    rim = lambda p, t: (lambda e: np.concatenate([p[e[:, 0]] * (1 - s) + p[e[:, 1]] * s for s in np.arange(0, 1, .1)]))(W.rims(t, W.together(p)))
    line = [rim(q, t)]
    rows, share = skirt()
    halves = []
    p, t, c, uv = W.sewn(rows, closed=False)
    t, c = W.facing(p, t, c, (0, .8, .01))
    share = share.ravel()
    for s, m in ((1, (p, t, c, uv)), (-1, W.mirrored(p, t, c, uv))):
        # What is under the skirts is seen when somebody runs, so they hide nothing.
        at = g.add(*m, gap=.012, arm=0, reach=.09, hang=.6, bones={"Hips": 1 - share, "Thigh": share}, cloaked=False, **wool)
        line.append(rim(m[0], m[1]))
        halves.append(at + np.arange(rows.size // 3).reshape(rows.shape[:2]))
    line = np.concatenate(line)
    # Not at the belt, nor where the two halves meet behind.
    line = line[(abs(line[:, 1] - WAIST) > .012) & ~((abs(line[:, 0]) < .003) & (line[:, 2] > 0) & (line[:, 1] < 1.2))]
    g.tree = cKDTree(line)
    strap(g)
    first = np.zeros(len(g.p), bool)
    first[np.unique(g.tris[g.face["group"] > 3])] = True
    high = g.p[:, 1]
    want = np.interp(high, [HEM, .85, 1.05, 1.2, 1.5], [.040, .026, .009, .010, .011]) + .006 * first

    def even(m, a, rounds, up=False):
        for _ in range(rounds):
            a = np.maximum(a, m @ a) if up else .4 * a + .6 * (m @ a)
        return a

    @lru_cache(None)
    def laid(body):
        """As one sheet: carried over, and moved out along even ways as far as what is under it reaches. Gives places, how far over
        steel and over cloth it can draw in from there, both along those ways."""
        k = W.stand(body)[3]
        v = W.moved(g, body)[0]
        one = g.one
        many = np.bincount(one)[:, None]
        gather = lambda a: np.stack([np.bincount(one, c) for c in np.atleast_2d(a.T)], 1) / many
        m = W.links(g.tris, len(v), one)
        wool = ~(np.bincount(one, first) > 0)
        way = W.unit(even(m, W.unit(gather(W.normals(v, g.tris))), 12))
        q, thin = gather(v), gather(want[:, None])[:, 0] * (.45 + .55 * k)
        top = gather(high[:, None])[:, 0] > 1.465
        low = gather(high[:, None])[:, 0] < 1.04
        tight = body == "thoom_f"                           # Her hands hang against her hips.
        thin = np.where(low & tight, np.minimum(thin, .010 * k), thin)
        over = []
        for s, room, pouch in ((steel(body), np.where(top, .004, np.where(low, .005 if tight else .021, .010)) * k, False), (cloth(body), thin, True)):
            high_ = np.full(len(q), np.nan)
            for i, near in enumerate(s.tree.query_ball_point(q, .10 * k)):
                if wool[i] and near:
                    d = s.q[near] - q[i]
                    up = d @ way[i]
                    ok = (np.linalg.norm(d - up[:, None] * way[i], axis=1) < .010 * k) & (s.n[near] @ way[i] > .1)
                    if pouch and top[i]:
                        # Cloth lies lower than the harness that goes over it: what doesn't is the neck beside the strap.
                        ok &= (up < over[0][i] - .004 * k) & (s.n[near] @ way[i] > .7)
                    if ok.any():
                        # A strap lies on the shoulder, whatever collar stands beside it.
                        high_[i] = np.percentile(up[ok], 72) if pouch and top[i] else up[ok].max()
            # Where nothing is under it, it goes by what is round about.
            far = cKDTree(q[np.isfinite(high_)]).query(q)[1]
            a = high_[np.isfinite(high_)][far]
            # A pouch stands out of it and hangs over the wool. And the side of a strap by the neck stands no higher than the other.
            for _ in range(2 * pouch):
                a = np.minimum(a, even(m, a, 14) + np.where(top, .002, .021) * k)
            over.append(a + room)
        reach = []
        for a in over:
            # As far as the furthest of its neighbours, or an edge between two of them would come through.
            most = np.asarray((m > 0).multiply(a[None] + 1).tocsr().max(1).todense()).ravel() - 1
            a = np.maximum(a, most)
            reach.append(even(m, np.maximum(even(m, a, 3, True), a), 2))
        # Skirts hang: nowhere narrower than further up.
        for at in halves:
            i = one[at]
            level = (q[i] - q[i].mean((0, 1)) * [0, 1, 1]) * [1, 0, 1]
            wide = np.linalg.norm(level, axis=2)
            for a in reach:
                full = np.maximum.accumulate(wide + a[i], 0) + (0 if tight else .012) * k * np.linspace(0, 1, len(i))[:, None]
                a[i.ravel()] = (full - wide).ravel()
        out = np.clip(np.maximum(*reach), -.05 * k, .085 * k)
        sit = [np.clip(out - np.maximum(a, out - .088 * k), 0, None) for a in reach]
        # The belt goes with the wool under it.
        near = cKDTree(q[wool]).query(q[~wool], k=4)[1]
        out[~wool] = out[wool][near].max(1) + .010 * k
        for a in sit:
            a[~wool] = a[wool][near].min(1)
        return (q + way * out[:, None])[one], [a[one] for a in sit], way[one]
    g.laid = laid
    g.fit = lambda body: (laid(body)[0], g.bones)
    g.slim = lambda body, v: laid(body)[1]

    def facing(body, n):
        """A strap is too narrow to say which way it faces, and has to draw in all as one."""
        own = smooth(1.40, 1.46, high[g.tris])[..., None] * (g.face["group"] == 1)[:, None, None]
        return W.unit(n * (1 - own) + laid(body)[2][g.tris] * own)
    g.facing = facing
    g.finish = finish(g)
    return g


def strap(g):
    """Its belt, with the buckle, and the end that hangs from the knot."""
    a = np.arange(0, 360, 10.)
    ys, r = around()
    far = np.interp(a / 5, np.arange(73), np.r_[(r_ := r[np.argmin(abs(ys - WAIST))]), r_[0]])
    ring = lambda y, o, t=a, far=far: np.stack([(far + o) * np.sin(np.radians(t)), np.broadcast_to(y, np.shape(t)), .010 - (far + o) * np.cos(np.radians(t))], -1)
    rows = np.array([ring(1.103, .002), ring(1.102, .010), ring(1.062, .010), ring(1.061, .002)])
    p, t, c, uv = W.sewn(rows)
    t, c = W.facing(p, t, c, (0, WAIST, .01))
    g.add(p, t, c, uv, gap=np.repeat([.012, .019, .019, .012], 36), arm=0, reach=.08, bones=P.trunk(p[:, 1]), rough=.75, crease=50)
    at = lambda t, y, o: ring(y, o, np.asarray(t, float), np.interp(np.mod(t, 360) / 5, np.arange(73), np.r_[r_, r_[0]]))
    for turns, heights, o, look in (((1., 5.5, 10), (1.108, 1.082, 1.056), .013, dict(metal=.8, rough=.45, own=(.72, .55, .26))), ((-10., -15.), (1.10, 1.06, 1.03, .995), .016, dict(rough=.75, own=(.36, .22, .12)))):
        rows = np.array([at(turns, y, o + (.006 if y < 1.05 and len(heights) > 3 else 0)) for y in heights])
        p, t, c, uv = W.sewn(rows, closed=False)
        t, c = W.facing(p, t, c, (0, WAIST, .01))
        p, t, c, _ = W.turned_in(p, t, c, .004)
        g.add(p, t, c, uv, gap=.022, arm=0, reach=.08, bones=P.trunk(1.08), crease=50, **look)


def sun(x, y):
    """The sun by place, from its middle: how much gold, how dark the line round it is, and how it is lit. Twelve rays, tips inward."""
    r, a = np.hypot(x, y), np.arctan2(x, y)
    step = np.pi / 6
    a = (a + step / 2) % step - step / 2
    u, v = r * np.cos(a), abs(r * np.sin(a))                     # Along a ray and across it.
    # Distance inside each shape, below 0 outside: a head that widens outward from its tip, a shaft, and two feathers at the end.
    head = np.minimum((u - TIP) * .72 - v, TIP + .0185 - u)
    shaft = np.minimum(np.minimum(u - TIP - .010, TAIL - .006 - u), .0032 - v)
    out = (u - (TAIL - .019)) / .019
    feather = np.minimum(np.minimum(u - (TAIL - .019) - v * .55, TAIL - .009 + v * 1.1 - u), .0088 - v)
    inside = np.maximum(np.maximum(DISC - r, head), np.maximum(shaft, feather))
    gold = smooth(-.0004, .0004, inside)
    line = smooth(-.0018, -.0006, inside) * (1 - smooth(.0002, .0012, inside))
    ball = r < DISC
    light = np.where(ball, 1.12 - .30 * np.clip(np.hypot(x + .012, y - .014) / DISC, 0, 1.4) ** 1.6, .98)
    return gold, line, light


def finish(g):
    def paint(m):
        p = m["place"]
        wool = m["group"] <= 3
        # Its folds from the painting, without what else is painted there.
        light = m["colour"].mean(-1)
        lab = cv2.cvtColor((m["colour"] / 255).clip(0, 1).astype(np.float32), cv2.COLOR_RGB2LAB)
        chest = wool & (np.hypot(p[..., 0], p[..., 1] - SUN[1]) < TAIL + .012)
        good = (m["seen"] & m["on"] & wool & (abs(m["way"][..., 2]) > .62) & ~chest & (lab[..., 2] < 24) & (lab[..., 0] > 60)).astype(np.float32)
        usual = np.median(light[good > 0])
        blur = lambda a, s: cv2.GaussianBlur(a.astype(np.float32), (0, 0), s)
        near = blur(light * good, 5) / np.maximum(blur(good, 5), 1e-3)
        sure = np.clip(blur(good, 16) * 2 - 1, 0, 1)
        fold = np.clip((near / usual) * sure + (1 - sure), .72, 1.12)
        weave = 1 + .020 * P.noise(p, .004, 41) + .035 * P.noise(p * [1, .3, 1], .030, 42)
        # Deeper than it was painted: noon in the game takes anything paler to white, and white is the healers'.
        cream = np.array([184., 156, 106])
        colour = cream * (fold * weave)[..., None]
        # A band of gold along every edge, with a line on its inner side.
        far = np.full(wool.shape, 1.)
        i = wool & m["on"]
        far[i] = g.tree.query(p[i])[0]
        band = smooth(.0125, .0115, far)
        seam = smooth(.0145, .0130, far) * (1 - smooth(.0118, .0108, far))
        gilt = np.array(THREAD) * (.95 + .06 * P.noise(p, .006, 43))[..., None]
        gold, line, lit = sun(p[..., 0], p[..., 1] - SUN[1])
        flat = smooth(.12, .3, abs(m["way"][..., 2])) * chest
        gold, line = gold * flat, line * flat
        colour = colour * (1 - gold[..., None]) + gilt * (lit * gold)[..., None]
        colour = colour * (1 - band[..., None]) + gilt * band[..., None]
        colour = colour * (1 - .55 * np.maximum(line * (1 - band), seam))[..., None]
        m["colour"] = np.where(wool[..., None], colour, m["colour"])
        m["rough"] = np.where(wool, .96 - .34 * np.maximum(gold, band), m["rough"])
        m["metal"] = np.where(wool, .35 * np.maximum(gold, band), m["metal"])
        m["raise"] = np.where(wool, .25, m["raise"])
        m["high"] = np.where(wool, 2.2 * np.maximum(gold, band) + .35 * P.noise(p, .003, 44), m["high"])
        # The belt, drawn all round.
        belt = m["group"] == 4
        m["colour"] = np.where(belt[..., None], P.leather(p, p[..., 1] - WAIST, .0205)[1], m["colour"])
        m["high"] = np.where(belt, .5 * P.noise(p, .004, 45), m["high"])
    return paint


GARMENTS = [chest, legs, boots, tabard]
