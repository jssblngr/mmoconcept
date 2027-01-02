"""The laced shirt: what the plain shirts of the game are cut from, for everybody, in any dye (docs/art/concepts/equipment/laced_shirt.jpg).

It took the place of the shirts that were painted on the fourteen figures, which were torn where the old heads, plaits and pouches
had been cut off them. In order: cut the body where the cloth ends and where it opens at the throat, draw it taut and out to the
painted outline, hang the skirt of it from the belt round both legs, and put on the band at the neck and the belt.
Behind the laces is linen and not skin: that would have been the painter's, on everybody.
"""
import cv2
import numpy as np
from scipy import ndimage
from scipy.spatial import ConvexHull, cKDTree

import wear as W
from under_fit import smooth
from wear_clothes import ARMS, below_the_waist, shape
from wear_moves import swung
from wear_paint import swollen
from wear_shirt import ironed, laid

CUFF, HEM = .890, .785        # How high the cuffs end on the drawn arm, and the skirt.
OPEN = 1.434                  # How far down the throat is open. Below that the laces begin.
BELT = .021                   # Half as wide as the belt.


def waist(z):
    """The middle of the belt, which sits higher behind."""
    return 1.016 + .028 * smooth(-.11, .11, z)


def neck_line(p):
    """Where the neck leaves the shirt: lower in front, and open there down to the laces."""
    return 1.463 + .044 * smooth(-.06, .05, p[:, 2])


def opening(p):
    """Above 0 outside the opening at the throat, which is a little narrower at its foot."""
    wide = .015 + .006 * smooth(OPEN, 1.450, p[:, 1]) + .012 * smooth(1.449, 1.460, p[:, 1])      # Behind the band it ends before that does.
    out = np.maximum(abs(p[:, 0]) - wide, OPEN - p[:, 1] + .35 * np.maximum(abs(p[:, 0]) - .008, 0))
    return np.where((p[:, 2] < 0) & (p[:, 1] > 1.38), out, 9.)


def band(b, g, shirt):
    """A low stand round the neck, open in front. Rows go from inside its foot over the top and down to where it lies on the shirt."""
    turn = np.radians(np.linspace(21, 339, 57))
    front = (1 + np.cos(turn)) / 2                                             # 1 in front, 0 behind.
    mid = np.array([0, np.median(b.p[(abs(b.p[:, 1] - 1.49) < .01) & (b.arm < .1), 2])])
    neck = lambda y: np.interp(np.degrees(turn), np.arange(73) * 5., np.r_[r := W.round_the(b.p[b.arm < .1], mid, y, 72, .010), r[0]])
    foot = 1.502 - .049 * front ** 1.7
    top = foot + .027
    at = lambda r, y: np.stack([mid[0] + r * np.sin(turn), np.broadcast_to(y, turn.shape), mid[1] - r * np.cos(turn)], 1)
    low, high = np.minimum(neck(1.485), neck(1.505) + .004), neck(1.520)
    r = lambda u: (low * (1 - u) + high * u) + .012 * front ** 3 * (1 - u)
    rows = np.array([at(r(0) + .005, foot - .008), at(r(.5) + .006, (foot + top) / 2), at(r(1) + .007, top - .002), at(r(1) + .0095, top),
                     at(r(1) + .012, top - .002), at(r(.66) + .0135, top - .010), at(r(.33) + .015, top - .019), at(r(0) + .017, foot - .002)])
    for i in range(5, 8):                                                      # Its foot lies on the shirt.
        for _ in range(3):
            d, way = shirt.out(rows[i])
            rows[i] += way * np.maximum(.0035 - d, 0)[:, None]
    d, way = shirt.out(rows[7])
    rows[7] -= way * np.maximum(d - .0035, 0)[:, None] * .7
    last = rows[7] + (rows[6] - rows[7]) * .1
    d, way = shirt.out(last)
    last -= way * np.maximum(d + .001, 0)[:, None]
    p, t, c, uv = W.sewn(np.concatenate([rows, last[None]]), closed=False, flip=True)
    # Its two ends are closed, inside to outside.
    n = len(turn)
    ends = []
    for col, way in ((0, 1), (n - 1, -1)):
        ring = [(i * n + col, j * n + col) for i, j in ((0, 7), (1, 6), (2, 5), (3, 4))]
        for (a, d), (e, h) in zip(ring, ring[1:]):
            ends += [(a, e, d)[::way], (e, h, d)[::way]]
    t, c = np.r_[t, ends], np.r_[c, ends]
    at_ = g.add(p, t, c, uv, gap=.004, reach=.05, arm=0, dye=1, rough=.92, crease=80, cloaked=False)
    g.band = at_, len(turn)

    def mend(body, v, w):
        g.worn = laid(g, body, ironed(g, body, draped(g, body, level(g, body, v)), at_, len(turn)), at_, len(turn))
        return g.worn, striding(g, body, g.worn, w)
    g.mend = mend


def draped(g, body, v):
    """Linen hangs from the chest to the belt and from the shoulder blades to the belt. Fitted to the skin it went in under both and had
    every small point of the body in it. What it covers isn't drawn, so nothing comes through where it lies closer now."""
    k, new = W.stand(body)[3:]
    one_, tris = W.together(g.p), g.tris[g.face["group"] == 1]
    mine = np.zeros(len(v), bool)
    mine[tris.ravel()] = True
    q, arm = np.zeros((one_.max() + 1, 3)), np.ones(one_.max() + 1)
    q[one_[mine]], arm[one_[mine]] = v[mine], g.of["arm"][mine]
    waist_ = v[g.face_of(3)][:, 1]
    low, high = np.percentile(waist_, 97), new["Arm" + "L"][1] + .02 * k
    some = np.zeros(len(q), bool)
    some[one_[mine]] = True
    there = some * smooth(.30, .08, arm) * smooth(low + .004 * k, low + .035 * k, q[:, 1]) * smooth(high + .02 * k, high - .05 * k, q[:, 1])
    was = q.copy()
    # From each place on the chest straight down to the belt, in front and behind, on a grid round the trunk.
    mid = np.array([np.median(q[there > .5][:, 0]), (q[there > .5][:, 2].min() + q[there > .5][:, 2].max()) / 2])
    way, far = np.arctan2(q[:, 0] - mid[0], -(q[:, 2] - mid[1])), np.hypot(q[:, 0] - mid[0], q[:, 2] - mid[1])
    turns, ys = np.radians(np.arange(-180, 180, 6)), np.linspace(low - .01 * k, high, 36)
    i = np.nonzero(some & (arm < .25) & (q[:, 1] > low - .03 * k) & (q[:, 1] < high + .03 * k))[0]
    flat = lambda a, y: np.c_[np.sin(a) * .15 * k, np.cos(a) * .15 * k, y]
    A, Y = np.meshgrid(turns, ys)
    d, j = cKDTree(flat(way[i], q[i, 1])).query(flat(A.ravel(), Y.ravel()), k=4)
    w = 1 / np.maximum(d, .002 * k)
    r = ((far[i][j] * w).sum(1) / w.sum(1)).reshape(A.shape)
    hull = r.copy()
    for c in range(len(turns)):                                                # What a string from the top to the belt would touch.
        for a in range(len(ys)):
            b = np.arange(a + 2, len(ys))
            if len(b):
                t = (np.arange(a + 1, len(ys))[None] - a) / (b[:, None] - a)
                line = np.where(t < 1, r[a, c] * (1 - t) + r[b, c][:, None] * t, -9)
                hull[a + 1:, c] = np.maximum(hull[a + 1:, c], line.max(0))
    for a in range(len(ys)):                                                   # And what one round her would.
        q_ = np.c_[np.sin(turns), np.cos(turns)] * hull[a][:, None]
        e = ConvexHull(q_).equations
        u = np.c_[np.sin(turns), np.cos(turns)] @ e[:, :2].T
        tight = np.where(u > 1e-6, -e[:, 2] / np.maximum(u, 1e-6), 9).min(1)
        hull[a] += (tight - hull[a]).clip(0, .05 * k)
    # Linen is softer than that: no edge where a string would touch, and no point of the body.
    share = np.where(np.cos(turns) > 0, .75, .55)
    even = ndimage.gaussian_filter(r + (hull - r) * share, (3.2, 2.2), mode=("nearest", "wrap"))
    lost = ndimage.gaussian_filter((r - even).clip(0), (5, 4), mode=("nearest", "wrap"))
    even = even + 1.5 * lost + .001 * k
    u, x = np.interp(q[:, 1], ys, np.arange(len(ys))), (np.degrees(way) + 180) / 6
    to = ndimage.map_coordinates(np.hstack([even, even[:, :1]]), [u, x % 60], order=1, mode="nearest")
    out = (to - far) * there * smooth(.20, .55, abs(np.cos(way)))
    q[:, 0] += np.sin(way) * out
    q[:, 2] -= np.cos(way) * out
    v = v.copy()
    v[mine] += (q - was)[one_[mine]]
    return v


def inside(g, body, c):
    """The trunk from the belt to the shoulders, which the cloth goes all round."""
    k, new = W.stand(body)[3:]
    belt_ = g.worn[g.face_of(3)]
    p, t, held, _ = shape(W.A / "under" / (body + ".glb"))
    trunk = held[:, ARMS].sum(1)[t].max(1) < .25                               # Whatever an arm doesn't take along.
    throat = g.worn[g.band[0]:][:, 1].min() - .035 * k
    return (c[:, 1] > np.percentile(belt_[:, 1], 50)) & (c[:, 1] < min(throat, new["ArmL"][1] - .01 * k)) & trunk & (abs(c[:, 2] - new["Chest"][2]) < .30 * k)


def level(g, body, v):
    """The skirt of it as it was cut: it was carried over by the seat and the thighs, and its hem went up and down with those."""
    at, rows, n = g.skirt
    k, skin = W.stand(body)[3], W.under(body)[0]
    v = v.copy()
    q = v[at:at + rows * n].reshape(rows, n, 3)
    even = lambda a, s: ndimage.gaussian_filter1d(a, s, axis=1, mode="wrap")
    share = smooth(0, 3, np.arange(rows))[:, None]
    q[..., 1] += (even(q[..., 1], n / 7) - q[..., 1]) * share
    mid = q.mean(1, keepdims=True) * [1, 0, 1]
    out = (q - mid) * [1, 0, 1]
    far = np.linalg.norm(out, axis=2, keepdims=True)
    wide = np.maximum(even(ndimage.maximum_filter1d(far, 5, axis=1, mode="wrap"), 2.5), far)
    q += out / far * (wide - far) * share[..., None]
    v[at:at + rows * n] = q.reshape(-1, 3)
    return v


def striding(g, body, v, w):
    """The skirt of it goes with the legs, each body's own: on the skin's weights alone a thigh came through its front at a run."""
    at, rows, n = g.skirt
    k = W.stand(body)[3]
    own = v[at:at + (rows - 1) * n].reshape(rows - 1, n, 3)
    q, qw = below_the_waist(body, own[-1, :, 1].min())
    new, *g.told_ = swung(body, own, w[at:at + n], q, qw, (.005 + .009 * np.linspace(0, 1, rows - 1)) * k)
    share = np.repeat(smooth(1, 6, np.arange(rows - 1)), n)[:, None]           # Under the belt it goes with what it lies on.
    new = w[at:at + len(new)] * (1 - share) + new * share
    w = w.copy()
    w[at:at + rows * n] = np.r_[new, new[-n:]]
    return w


def tucked_in(g, body, v, w):
    """Under a skirt (either, they have the same band): no belt, no skirt of its own, and the cloth goes down inside her waistband, a little
    full above it. Told that it hung out over the skirts, the creator wanted it in."""
    k = W.stand(body)[3]
    p, t, held, _ = shape(W.OUT / "skirt_long" / (body + ".glb"))
    q, _, qw = W.sprinkle(p, t[p[t][..., 1].min(1) > p[:, 1].max() - .09 * k], size=.003 * k, extra=(held[:, :-1],))
    mid = (q.min(0) + q.max(0)) / 2
    round_ = lambda p: (np.degrees(np.arctan2(p[:, 0] - mid[0], -(p[:, 2] - mid[2]))) + 180) / 5
    far = lambda p: np.hypot(p[:, 0] - mid[0], p[:, 2] - mid[2])
    i, r = round_(q).astype(int) % 72, far(q)
    even = lambda a: ndimage.gaussian_filter1d(a, 1.2, mode="wrap")
    top = even(np.array([q[i == a, 1].max() for a in range(72)]))
    out = even(np.array([r[(i == a) & (q[:, 1] > top[a] - .022 * k)].max() for a in range(72)]))
    at = lambda a, u: np.interp(u, np.arange(-1, 74) + .5, np.r_[a[-1:], a, a[:2]])
    group = np.zeros(len(v), int)
    group[g.tris.ravel()] = np.repeat(g.face["group"], 3)
    cloth = (group < 3) & (g.of["arm"] < .3)
    u, r = round_(v), far(v)
    h = (v[:, 1] - at(top, u)) / k
    most = at(out, u) + k * np.where(h < 0, -.008, -.003 + .018 * (1 - np.exp(-h.clip(0) / .007)) + .9 * h.clip(0))
    to = np.where(cloth, np.minimum(r, most), r) / np.maximum(r, 1e-6)
    v = v.copy()
    v[:, [0, 2]] = mid[[0, 2]] + (v[:, [0, 2]] - mid[[0, 2]]) * to[:, None]
    share = (smooth(.06, .005, h) * cloth)[:, None]                            # There it goes wherever the band does.
    w = w * (1 - share) + qw[cKDTree(q).query(v)[1]] * share
    return v, w, (group[g.tris[:, 0]] != 3) & ~(cloth[g.tris].all(1) & (h[g.tris].max(1) < -.022))


def belt(g):
    """A strap round the waist, over the cloth. Its buckle and its end are the painter's."""
    q = W.sprinkle(g.p, g.tris[g.of["arm"][g.tris].max(1) < .3], size=.003)[0]
    q = q[abs(q[:, 1] - waist(q[:, 2])) < .06]
    q[:, 1] -= waist(q[:, 2])
    mid = np.array([0., (q[:, 2].min() + q[:, 2].max()) / 2])
    turns = 64
    r = np.max([W.round_the(q, mid, y, turns, .008) for y in (-.014, 0, .014)], 0)
    r = np.convolve(np.r_[r[-2:], r, r[:2]], [.1, .2, .4, .2, .1], "valid")
    turn = np.arange(turns) * 2 * np.pi / turns

    def at(out, up):
        x, z = (r + out) * np.sin(turn), mid[1] - (r + out) * np.cos(turn)
        return np.stack([x, waist(z) + up, z], 1)
    rows = np.array([at(-.003, BELT - .001), at(.0035, BELT), at(.0055, BELT - .004), at(.0055, 0), at(.0055, .004 - BELT), at(.0035, -BELT), at(-.003, .001 - BELT)])
    p, t, c, uv = W.sewn(rows)
    t, c = W.facing(p, t, c, np.array([0, 1.03, mid[1]]))
    g.add(p, t, c, uv, gap=np.repeat([.005, .011, .013, .013, .013, .011, .005], turns), reach=.06, arm=0, hang=.15, stiff=1, dye=0, rough=.62, crease=50)


def throat_of(g, body):
    """The skin in the opening is always drawn, or there would be holes in it: whatever is between the two ends of the band, and a little
    beside and below."""
    at, n = g.band
    k = W.stand(body)[3]
    p, t = W.under(body)[1][:2]
    c = p[t].mean(1)
    a, b = (g.worn[at:at + 9 * n].reshape(9, n, 3)[:, i] for i in (0, -1))
    lo, hi = sorted((a[:, 0].mean(), b[:, 0].mean()))
    return (c[:, 0] > lo - .002 * k) & (c[:, 0] < hi + .002 * k) & (c[:, 2] < np.r_[a, b][:, 2].max() + .03 * k) & (c[:, 1] > np.r_[a, b][:, 1].min() - .020 * k)


def leather(s):
    """Brown, and darker than any skin in the light: the belt, the laces. The lines round the cloth are like it, so say where as well."""
    return (s[..., 0] < 50) & (s[..., 1] > 7) & (s[..., 2] > 9)


def skin(s):
    return (s[..., 1] > 9.5) & (s[..., 0] >= 44)


def mine(view, s, x, y):
    strap = (y > .965) & (y < 1.095)
    hand = ndimage.binary_opening(skin(s.lab) & ~strap, iterations=2)
    return ~hand & (y > HEM - .004) & (y < 1.55) & ((abs(x) < .197) | (y > .874) | (view == "side"))


def laced():
    b = W.base()
    p, y = b.p, b.p[:, 1]
    f = np.minimum(np.where(b.arm > .5, y - CUFF, y - waist(p[:, 2])), neck_line(p) - y)
    f = np.minimum(f, np.where(b.arm < .3, opening(p), 9))
    q, t, c, uv, cut, (n, arm, along) = W.clipped(p, b.tris, b.corner, b.uvs, f, (b.n, b.arm, b.along))
    keep = W.joined_up(q, t, 1)
    t, c = t[keep], c[keep]
    gap = .007 + .006 * smooth(.3, .7, arm) * smooth(2.0, 1.3, along)
    throat = smooth(.030, .008, abs(opening(q)))
    q = W.relaxed(q + n * gap[:, None], t, b.skin, gap, 30, hold=.9 * throat)
    # It hangs from the chest and the shoulders, and isn't drawn in below them.
    q = W.relaxed(q, t, b.skin, gap, 70, .6, hold=np.maximum(.9 * throat, smooth(.2, .5, arm)))
    q = swollen(q, t, "laced_shirt", part="trunk", only=smooth(.45, .15, arm) * smooth(1.50, 1.44, q[:, 1]))
    q = swollen(q, t, "laced_shirt", part="arm", only=smooth(.55, .85, arm) * smooth(.45, .8, along))
    q = W.relaxed(q, t, b.skin, gap, 6, .35, hold=.9 * throat)
    g = W.Garment("laced_shirt", "Shirt", "laced_shirt", over={"hose": lambda g: np.where(g.of["arm"] > .3, -9, np.where(g.of["gap"] > .0095, .013, .005))})      # A wrist hangs beside the hip, and was pushed out through it.
    g.mine, g.finish, g.inside, g.even = mine, finish, 9, True
    g.face_of = lambda i: np.unique(g.tris[g.face["group"] == i])
    g.spares = lambda body: throat_of(g, body)
    g.hide = lambda body, c, v: inside(g, body, c)
    g.told["tucked"] = W.WOMEN
    g.thick = True                                                             # It hangs away from her, and a tabard that drew in went through it.
    g.told["yoke"] = True                                                      # But it lies as close on the shoulders as any shirt.
    g.fills = True
    g.tucked_in = lambda body, v, w: tucked_in(g, body, v, w)
    # Turned in at the wrists and along the opening.
    edge = (arm > .5) & (abs(q[:, 1] - CUFF) < .004) | (arm < .3) & (abs(opening(q)) < .006) & (q[:, 2] < 0)
    p1, t1, c1, more = W.turned_in(q, t, c, .008, some=edge)
    g.add(p1, t1, c1, uv, gap=np.r_[np.full(len(q), .005), np.full(len(more), .0008)], arm=np.r_[arm, arm[more]], dye=1, rough=.92)
    # The skirt, from the belt on, and turned in at the hem.
    loop = W.rim_loop(q, t, (arm < .5) & (abs(q[:, 1] - waist(q[:, 2])) < .006))
    rows = W.hung(loop, HEM, "laced_shirt", rows=10, gap=.013, fall=.35)
    for i in range(4, len(rows)):                                              # Hands beside the hem are no part of it.
        mid = rows[i].mean(0) * [0, 1, 1]
        far, was = (np.linalg.norm((r - mid) * [1, 0, 1], axis=1) for r in (rows[i], rows[i - 1]))
        rows[i] = mid + (rows[i] - mid) * [1, 0, 1] * np.minimum(1, (was + .004) / far)[:, None] + (rows[i] - mid) * [0, 1, 0]
    hem = rows[-1:] * [.965, 1, .965] + [0, .004, 0]
    p2, t2, c2, uv2 = W.sewn(np.concatenate([rows, hem]))
    m = len(loop)
    g.skirt = len(g.p), len(rows) + 1, m
    g.add(p2, t2, c2, uv2, gap=np.r_[np.full(11 * m, .009), np.full(m, .004)], arm=0, hang=np.repeat(np.r_[np.linspace(.1, .45, 11), .45], m), dye=1, rough=.92)
    belt(g)
    band(b, g, W.Surface(q, t))
    return g


# The laces as they were painted: eyelets (height, and how far to each side), and the two ends that hang down.
EYES = ((1.429, .030), (1.392, .025), (1.352, .019), (1.314, .016))
LOOSE = (((.030, 1.429), (.041, 1.402), (.042, 1.345), (.046, 1.306)), ((-.030, 1.429), (-.043, 1.400), (-.044, 1.346), (-.050, 1.318)))
CORD = np.array([104., 68., 46.])
FACING = ((.046, 1.455), (.033, 1.400), (.0285, 1.340), (.028, 1.277), (0., 1.258))       # The border sewn on round the slit, one half of it.


def slit_(y):
    """Half as wide as the slit is at a height."""
    return np.interp(y, [1.296, 1.32, 1.36, 1.40, 1.45], [0, .0022, .0058, .0115, .0215])


def laces(c, x, y, front):
    """Drawn over again, where the painter's would be a few blurred dots, and his skin behind them everybody's: a slit with linen in
    it, in its shadow, and one cord through four pairs of eyelets. Gives the colours, how much of a dot is leather and how high it stands."""
    off = lambda a, b: np.hypot(*(np.stack([x - a[0], y - a[1]]) - np.multiply.outer(np.subtract(b, a), np.clip(
        ((x - a[0]) * (b[0] - a[0]) + (y - a[1]) * (b[1] - a[1])) / ((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2), 0, 1))))
    soft = .0007
    cover = lambda d, wide: np.clip((wide - d) / (2 * soft) + .5, 0, 1) * front
    hide, high = np.zeros(x.shape), np.zeros(x.shape)
    for a, b in zip(FACING, FACING[1:]):                                       # A seam, and a row of stitches inside it.
        for s in (1, -1):
            a_, b_ = (s * a[0], a[1]), (s * b[0], b[1])
            c = c * (1 - .42 * cover(off(a_, b_), .0008) * (y < 1.449))[..., None]
            a_, b_ = ((q[0] - s * .0042 * (q[0] != 0), q[1] + .0042 * (q[1] < 1.3)) for q in (a_, b_))
            along = ((x - a_[0]) * (b_[0] - a_[0]) + (y - a_[1]) * (b_[1] - a_[1])) / np.hypot(b_[0] - a_[0], b_[1] - a_[1])
            c = c * (1 - .40 * cover(off(a_, b_), .0007) * (along % .0075 < .0045) * (y < 1.449))[..., None]
    inside = np.clip((slit_(y) - abs(x)) / (2 * soft) + .5, 0, 1) * front * (y > 1.294) * (y < 1.47)
    rim = np.clip(1 - abs(abs(x) - slit_(y) - .0012) / .0022, 0, 1) * front * (y > 1.294) * (y < 1.47)
    c = c * (1 - .45 * rim[..., None])
    c = c * (1 - .58 * inside * smooth(1.47, 1.43, y))[..., None]
    high -= 1.2 * inside

    def cord(c, d, much=1., wide=.0029):
        edge = cover(d, wide + .0016) * much                                   # Its shadow on the cloth, then itself, round.
        c = c * (1 - .55 * edge[..., None])
        on = cover(d, wide) * much
        round_ = np.sqrt(np.clip(1 - (d / wide) ** 2, 0, 1))
        return c * (1 - on[..., None]) + CORD * (.55 + .60 * round_)[..., None] * on[..., None], on, round_ * on
    strokes = [((s * EYES[0][1], EYES[0][0]), (-s * EYES[1][1], EYES[1][0]), inside) for s in (1, -1)]       # Behind, seen in the slit.
    strokes += [((s * EYES[1][1], EYES[1][0]), (-s * EYES[2][1], EYES[2][0]), 1.) for s in (1, -1)]
    strokes += [((EYES[3][1], EYES[3][0]), (-EYES[3][1], EYES[3][0]), 1.)]
    for line in LOOSE:
        strokes += [(a, b, 1.) for a, b in zip(line, line[1:])]
    for a, b, much in strokes:
        c, on, up = cord(c, off(a, b), much)
        hide, high = np.maximum(hide, on), np.maximum(high * (1 - on), 1.8 * up)
    for line in LOOSE:                                                         # A knot near each end.
        c, on, up = cord(c, np.hypot(x - line[-1][0] - .0006, (y - line[-1][1] - .012) * 1.2), 1., .0042)
        hide, high = np.maximum(hide, on), np.maximum(high, 2.2 * up)
    return c, hide, high


def finish(m):
    """Leather and brass take no dye. Undyed cloth is darker and browner than it was painted, as the fine shirt's."""
    c, at, on = m["colour"], m["place"], m["on"]
    lab = cv2.cvtColor((c / 255).clip(0, 1).astype(np.float32), cv2.COLOR_RGB2LAB)
    x, y, front = at[..., 0], at[..., 1], m["way"][..., 2] < -.2
    strap, ring = m["group"] == 3, m["group"] == 4
    end = front & (x > -.115) & (x < -.030) & (y > .812) & (y < 1.0) & ~strap

    def over(c, wrong, right, even):
        """What is wrong painted over by the nearest of what is right."""
        near = ndimage.distance_transform_edt(~(right & ~wrong), return_distances=False, return_indices=True)
        return np.where(wrong[..., None], cv2.GaussianBlur(c[near[0], near[1]].astype(np.float32), (0, 0), even), c)
    # The belt is a piece of its own, and lies a little beside its painting here and there.
    brown, pin = leather(lab), (lab[..., 2] > 24) & (lab[..., 0] > 42) & front & (abs(x - .005) < .05)
    by = abs(y - waist(at[..., 2])) < .055
    line = ndimage.binary_dilation(brown, iterations=2) & by & ~end & ~strap
    c = over(c, strap & ~ndimage.binary_erosion(brown | pin, iterations=1), strap, 1.5)
    c = over(c, line, ~strap & on & by, 1.5)
    # The painter's shadow inside the collar and the line along its foot are where this one has neither.
    light = cv2.GaussianBlur(lab[..., 0], (0, 0), 1.5)
    dark = ndimage.binary_dilation(light < np.percentile(light[ring & on], 60) - 3, iterations=4)
    c = over(c, ring & dark, ring & on, 3)
    keep = (ring & on).astype(np.float32)
    even = cv2.GaussianBlur((c * keep[..., None]).astype(np.float32), (0, 0), 9) / np.maximum(cv2.GaussianBlur(keep, (0, 0), 9), 1e-3)[..., None]
    c = np.where((ring & on)[..., None], even + (c - cv2.GaussianBlur(c.astype(np.float32), (0, 0), 4)).clip(-4, 4), c)
    # Where the picture from the front ends beside the arm, its strokes ended one by one, like the teeth of a comb.
    body = on & (m["group"] == 1)
    comb = np.exp(-(((abs(x) - .166) / .016) ** 4 + ((y - 1.272) / .032) ** 4)) * body * (at[..., 2] < 0)
    cloth = (body & (np.abs(lab[..., 0] - np.median(lab[..., 0][body])) < 14)).astype(np.float32)
    plain = cv2.GaussianBlur((c * cloth[..., None]).astype(np.float32), (0, 0), 7) / np.maximum(cv2.GaussianBlur(cloth, (0, 0), 7), 1e-3)[..., None]
    c = c * (1 - comb[..., None]) + plain * comb[..., None]
    m["high"] = m["high"] * (1 - comb)
    # The laces.
    lace = body & front & (abs(x) < .064) & (y > 1.245) & (y < 1.47)
    drawn = ndimage.binary_dilation(lace & ((lab[..., 0] < 72) | (lab[..., 1] > 7)), iterations=3) & lace
    c = over(c, drawn, body, 2)
    c, hide, high = laces(c, x, y, front & body)
    m["high"] = m["high"] + high
    m["raise"] = np.where(lace, .4, m["raise"])
    tail = ndimage.binary_opening(end & brown, iterations=1)
    bare = np.clip(strap + hide + cv2.GaussianBlur(tail.astype(np.float32), (0, 0), .7), 0, 1)
    brass = strap & pin
    m["metal"] = np.where(ndimage.binary_opening(brass), .8, m["metal"])
    m["rough"] = np.where(brass, .40, m["rough"] * (1 - bare) + .62 * bare)
    m["dye"] = m["dye"] * (1 - bare)
    m["colour"] = c * (1 - (1 - np.array([.70, .62, .50])) * (1 - bare)[..., None])


GARMENTS = [laced]
