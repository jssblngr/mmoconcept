"""The plate armour of the frontier: harness, leg plates, gauntlets, sabatons and helm (docs/art/concepts/equipment/plate.jpg).

Plates are grids laid round the trunk, an arm or a leg, each with an edge as thick as steel, over quilted linen that is cut from the
body. What must not bend brings its own weights (add(bones=...)): a cup goes half with the one bone and half with the other. The
plates of the Requited are the same ones with another finish (wear_requited.py).
"""
from functools import lru_cache

import cv2
import meshoptimizer
import numpy as np
from scipy import ndimage
from scipy.spatial import ConvexHull, cKDTree

import wear as W
from under_fit import smooth
from wear_hand import Hands, frame
from wear_head import heads, middle_of
from wear_leg import boot, pair, trousers

# Half as wide, how far forward and how far back the harness is at each height, off the painting.
PROFILE = np.array([(.76, .207, -.140, .150), (.92, .200, -.140, .163), (1.00, .176, -.137, .141), (1.05, .156, -.131, .124), (1.09, .148, -.130, .121), (1.17, .153, -.141, .137),
                    (1.24, .160, -.134, .151), (1.34, .152, -.123, .163), (1.40, .142, -.108, .157), (1.47, .125, -.072, .130), (1.52, .110, -.060, .110)])
STEEL = dict(metal=1., rough=.42, crease=40)
LINEN = dict(rough=.95)


# ---------------------------------------------------------------- shapes

def thinned(p, t, c, uv, many, extra=()):
    """The same surface with about so many triangles, its edges where they were. extra: values by corner of the shape."""
    key = np.c_[t.reshape(-1), c.reshape(-1)]
    pair, i = np.unique(key, axis=0, return_inverse=True)
    i = i.reshape(-1).astype(np.uint32)
    q = p[pair[:, 0]].astype(np.float32)
    out = np.zeros(len(i), np.uint32)
    n = meshoptimizer.simplify(out, i, np.ascontiguousarray(q), target_index_count=many * 3, target_error=.05, options=meshoptimizer.SIMPLIFY_LOCK_BORDER)
    k = pair[out[:n]].reshape(-1, 3, 2)
    used, t2 = np.unique(k[..., 0], return_inverse=True)
    flat, c2 = np.unique(k[..., 1], return_inverse=True)
    return p[used], t2.reshape(-1, 3), c2.reshape(-1, 3), uv[flat], [np.asarray(v)[used] for v in extra]


@lru_cache(None)
def cloud(part):
    """Places on the bare base body: the trunk, his right arm or his right leg."""
    b = W.base()
    if part == "trunk":
        i = b.arm < .35
    else:
        i = ((b.arm > .5) if part == "arm" else (b.arm < .3)) & (b.sign > 0)
    return W.sprinkle(b.p, b.tris[i[b.tris].all(1)], size=.003)[0]


def ringed(q, mid, turns=72):
    """The hull of flat places round a middle, by turn: 0 in front, on round his right."""
    a = np.arange(turns) * 2 * np.pi / turns
    d = q - mid
    r = (np.outer(np.sin(a), d[:, 0]) - np.outer(np.cos(a), d[:, 1])).max(1)
    return np.convolve(np.r_[r[-2:], r, r[:2]], [.1, .2, .4, .2, .1], "valid")


@lru_cache(None)
def rings(part):
    """How far the trunk or the leg reaches at every height, and round which middle (x, z)."""
    q = cloud(part)
    ys = np.arange(1.0, 1.50, .01) if part == "trunk" else np.arange(.10, .84, .01)
    ys = np.arange(.74, 1.50, .01) if part == "trunk" else ys
    mids, far = [], []
    for y in ys:
        s = q[abs(q[:, 1] - y) < .007]
        if part == "trunk":
            s = s[abs(s[:, 0]) < np.interp(y, [1.2, 1.26, 1.40], [1, .16, .13])]
            mid = np.array([0, np.interp(y, PROFILE[:, 0], PROFILE[:, 2:].mean(1))])
        else:
            mid = (np.percentile(s, 1, 0) + np.percentile(s, 99, 0))[[0, 2]] / 2
        mids.append(mid), far.append(ringed(s[:, [0, 2]], mid))
    smooth_ = lambda v: np.array([np.convolve(np.r_[[c[0]] * 2, c, [c[-1]] * 2], np.ones(5) / 5, "valid") for c in np.array(v).T]).T
    return ys, smooth_(mids), smooth_(far)


def round_at(part, a, y, out):
    """Places round the trunk or a leg: turns a (degrees, 0 in front, 90 on his right), heights y, and how far off the skin."""
    a, y = np.broadcast_arrays(np.asarray(a, float), np.asarray(y, float))
    ys, mids, far = rings(part)
    f = np.clip((y - ys[0]) / (ys[1] - ys[0]), 0, len(ys) - 1.001)
    i, u = f.astype(int), f % 1
    turn = np.mod(a, 360) / 5
    j, v = turn.astype(int) % 72, turn % 1
    r = sum(w * far[i + di, (j + dj) % 72] for di, dj, w in ((0, 0, (1 - u) * (1 - v)), (1, 0, u * (1 - v)), (0, 1, (1 - u) * v), (1, 1, u * v)))
    mid = mids[i] * (1 - u)[..., None] + mids[i + 1] * u[..., None]
    r = r + out
    s, c = np.sin(np.radians(a)), np.cos(np.radians(a))
    if part == "trunk":
        w, zf, zb = (np.interp(y, PROFILE[:, 0], PROFILE[:, k]) for k in (1, 2, 3))
        deep = np.where(c > 0, mid[..., 1] - zf, zb - mid[..., 1])
        e = 2.25
        r = np.maximum(r, (abs(s / w) ** e + abs(c / deep) ** e) ** (-1 / e) + out - .010)
    x = mid[..., 0] + r * s
    if part == "trunk":                                    # Right in the middle neither side would speak for it (wear.py moved()).
        x = np.where(abs(x) < .0045, .0045, x)
    return np.stack([x, y, mid[..., 1] - r * c], -1)


@lru_cache(None)
def limb(lower):
    """His right upper arm or forearm, as rings at every hundredth of its length."""
    j = W.base().joints
    a, b = (j[1], j[2]) if lower else (j[0], j[1])
    at = np.linspace(-.3, 1.3, 81)
    return at, W.round_limb(a, b, at, np.zeros(81), turns=72, read=(-.02, .98) if lower else (.16, 1.1)), a, b


def round_arm(lower, a, at, out):
    """Places round his right arm: turns a (0 in front, 90 on the outside), at along the bone, and how far off the skin."""
    a, at, out = np.broadcast_arrays(np.asarray(a, float), np.asarray(at, float), np.asarray(out, float))
    along, rows, p0, p1 = limb(lower)
    f = np.clip((at - along[0]) / (along[1] - along[0]), 0, 79.99)
    i, u = f.astype(int), (f % 1)[..., None]
    t = np.mod(a, 360) / 5
    j, v = t.astype(int) % 72, (t % 1)[..., None]
    p = rows[i, j] * (1 - u) * (1 - v) + rows[i + 1, j] * u * (1 - v) + rows[i, (j + 1) % 72] * (1 - u) * v + rows[i + 1, (j + 1) % 72] * u * v
    mid = p0 + (p1 - p0) * at[..., None]
    return p + W.unit(p - mid) * out[..., None]


def made_of(name, slot, looks, *a, **k):
    """A garment of plates. looks: what finish() is told besides."""
    g = W.Garment(name, slot, *a, **k)
    g.looks, g.lines, g.plain, g.belts, g.coarse = looks, {}, [], [], True
    g.finish = lambda m: finish(m, g, **g.looks)
    return g


def plate(g, rows, closed=False, thick=.005, both=False, middle=None, bones=None, some=None, pole=False, straps=True, room=.75, floor=.0095, **look):
    """A grid of places as a plate, with an edge as thick as steel all round. both: his left one too. room: how much of its distance
    from the skin it keeps on everybody."""
    p, t, c, uv = W.sewn(rows, closed)
    t, c = W.facing(p, t, c, p.mean(0) if middle is None else np.asarray(middle, float))
    n, faces = len(p), len(t)
    e = W.rims(t, W.together(p))
    if pole:                                               # The first row is no edge but the middle.
        some = np.arange(len(p)) >= np.shape(rows)[1]
        e = e[some[e].all(1)]
    line = np.concatenate([p[e[:, 0]] * (1 - s) + p[e[:, 1]] * s for s in np.arange(0, 1, .02)])
    p, t, c, more = W.turned_in(p, t, c, thick, some=some)
    skin = W.base().skin
    gap = np.maximum(skin.out(p, near=.3)[0] * room, floor)
    # Its inner edge must never be the reason to move.
    gap[n:] = np.minimum(gap[n:], .003)
    look = {**STEEL, **look}
    of = lambda v: v if np.ndim(v) == 0 else np.r_[np.ravel(v), np.ravel(v)[more]]
    bones = {k: of(v) for k, v in bones.items()} if bones else None
    for q in ((p, t, c, uv), W.mirrored(p, t, c, uv))[:2 if both else 1]:
        g.add(*q, gap=gap, bones=bones, rim=np.arange(len(t)) >= faces, **look)
        g.lines[g.groups] = line * (1 if q[0] is p else [-1, 1, 1])
        if not straps:
            g.plain.append(g.groups)


def grid(a, v):
    """Turns by column and shares by row, as two grids."""
    return np.meshgrid(a, v)


# ---------------------------------------------------------------- how it is painted

def noise(p, size, seed=0):
    """Something between -1 and 1 that changes from place to place, about every size metres."""
    q = p / size
    r = np.random.default_rng(seed)
    table = r.uniform(-1, 1, 4096)
    i = np.floor(q).astype(np.int64)
    f = q - i
    f = f * f * (3 - 2 * f)
    out = 0
    for c in np.ndindex(2, 2, 2):
        w = np.prod(np.where(np.array(c), f, 1 - f), -1)
        j = i + np.array(c)
        out = out + w * table[(j[..., 0] * 73 + j[..., 1] * 179 + j[..., 2] * 283) % 4096]
    return out


def stitched(p, arm):
    """Quilting, by place: how near the middle between two seams it is, 0 on a seam and 1 between. Seams run down a sleeve, a leg and
    the trunk, 24 mm apart or so."""
    j = W.base().joints
    s = np.where(p[..., 0] < 0, -1, 1)
    q = p * np.stack([s, 0 * s + 1, 0 * s + 1], -1)
    y = q[..., 1]
    ax, az = (np.interp(y, j[::-1, 1], j[::-1, k]) for k in (0, 2))
    ys, mids, _ = rings("leg")
    leg = (y < .915) & ~arm
    mx = np.where(arm, ax, np.where(leg, np.interp(y, ys, mids[:, 0]), 0))
    mz = np.where(arm, az, np.where(leg, np.interp(y, ys, mids[:, 1]), .015))
    many = np.where(arm, 14, np.where(leg, 20, 40))
    turn = np.arctan2(q[..., 0] - mx, -(q[..., 2] - mz)) / (2 * np.pi) * many
    return abs(np.sin(np.pi * turn)) ** .5


def leather(p, y, half):
    """A strap or a belt by place: y is how far a dot is from its middle, half how wide it is to either side. Gives where it is, and its colour:
    grained, darker at the edges, with a line pressed in along each."""
    on = smooth(half + .0004, half - .0004, abs(y))
    tone = 1 + .10 * noise(p, .012, 31) + .08 * noise(p * [1, 3, 1], .005, 32) + .09 * noise(p, .045, 34)
    edge = smooth(half - .0032, half - .0004, abs(y))
    line = np.exp(-((abs(y) - half * .72) / max(half * .06, .0007)) ** 2)
    return on, np.array([88., 55, 36]) * (tone * (1 - .45 * edge) * (1 - .30 * line))[..., None]


STRAPS = (.704, .602, .494)                              # How high the straps behind a leg are.


def steel(m, light, warm=1.):
    """Hammered steel as nobody painted it: grey, a little uneven, browner here and there."""
    p = m["place"]
    tone = light * (1 + .07 * noise(p, .035) + .05 * noise(p, .012, 1) + .10 * noise(p, .09, 2))
    brown = np.clip(noise(p, .05, 3) - .25, 0, 1)[..., None] * warm
    return tone[..., None] * (np.array([1., 1., 1.01]) * (1 - brown * .5) + np.array([1.06, .98, .88]) * brown * .5)


def finish(m, g, edge=None, clean=0., bare=0., pale=1.):
    """Linen is painted anew, and steel wherever the sheet shows something else or nothing. Every plate gets its edge: a worn bright rim
    and a dark line inside it. edge: a colour for the rim. clean: how much less worn, 0 to 1. bare: the light of steel that is on no sheet.
    pale: how much lighter the steel is than painted."""
    lab = cv2.cvtColor((m["colour"] / 255).clip(0, 1).astype(np.float32), cv2.COLOR_RGB2LAB)
    linen, plates = m["rough"] > .93, m["metal"] > .9
    soft = lambda v, s=2: cv2.GaussianBlur(v.astype(np.float32), (0, 0), s)
    hide = (lab[..., 1] > 6.5) & (lab[..., 2] > 9) & (lab[..., 0] < 52)
    hide = cv2.morphologyEx(hide.astype(np.uint8), cv2.MORPH_OPEN, np.ones((7, 7), np.uint8)) > 0
    seen = m["seen"] & (not bare)
    hide = hide & (not bare)
    # Steel.
    # Straps of another piece, or half of one, are no use to a shoulder or a knee.
    stray = cv2.dilate((hide & np.isin(m["group"], g.plain)).astype(np.uint8), np.ones((9, 9), np.uint8)) > 0
    hide = hide & ~stray
    cream = (lab[..., 2] > 11) & ~hide | stray
    good = np.clip(soft(cv2.erode((seen & ~cream).astype(np.uint8), np.ones((5, 5), np.uint8)), 3) * 1.6 - .5, 0, 1)[..., None]
    painted = m["colour"].mean(-1)
    usual = bare or np.median(painted[plates & m["on"] & seen & ~cream & ~hide])
    made = steel(m, usual * 1.04, 1 - clean)
    strap = hide & seen & plates
    grey = m["colour"] * (1 - .95 * clean) + (usual + (painted[..., None] - usual) * (1 - .35 * clean)) * np.array([.99, 1., 1.02]) * .95 * clean
    m["colour"] = np.where(plates[..., None], np.where(strap[..., None], m["colour"], grey * good + made * (1 - good)), m["colour"])
    soft_strap = soft(strap, 1)
    m["metal"] = np.where(plates, .88 * (1 - soft_strap), m["metal"])
    m["rough"] = np.where(plates, (.42 + .10 * noise(m["place"], .02, 5) + .08 * noise(m["place"], .07, 6) - .07 * clean) * (1 - soft_strap) + .8 * soft_strap, m["rough"])
    m["high"] = m["high"] + np.where(plates, (.5 * noise(m["place"], .016, 7) + .5 * noise(m["place"], .027, 8)) * 1.3 * (1 - .6 * clean), 0)
    m["raise"] = np.where(plates, .8, 1.)
    # Linen.
    if linen.any():
        p = m["place"]
        arm = m["group_arm"] if "group_arm" in m else (abs(p[..., 0]) > np.interp(p[..., 1], [.90, 1.1, 1.25, 1.33, 1.5], [.205, .165, .150, .165, .4]))
        q = stitched(p, arm)
        tone = .60 + .40 * smooth(.0, .75, q) + .05 * noise(p, .03, 11) + .05 * noise(p * [1, .25, 1], .012, 12)
        cloth = np.array([188., 166, 136]) * np.clip(tone, 0, 1.06)[..., None]
        # The straps that hold the leg plates, right across from plate to plate.
        b, hue = np.zeros(linen.shape), np.zeros((*linen.shape, 3))
        for at in STRAPS if g.slot == "Pants" else ():
            on, c = leather(p, p[..., 1] - at, .0085)
            b, hue = np.maximum(b, on), np.where(on[..., None] > 0, c, hue)
        cloth = cloth * (1 - .35 * np.maximum(*(ndimage.shift(b, (s, 0), order=0) for s in (3, -3))) * (1 - b))[..., None]
        b = b[..., None]
        m["colour"] = np.where(linen[..., None], cloth * (1 - b) + hue * b, m["colour"])
        m["high"] = np.where(linen, q * 5 * (1 - b[..., 0]) + 6 * b[..., 0], m["high"])
        m["raise"] = np.where(linen, .2, m["raise"])
    # The belt, drawn all round.
    for i in g.belts:
        on = m["group"] == i
        m["colour"] = np.where(on[..., None], leather(m["place"], m["place"][..., 1] - 1.0815, .0195)[1], m["colour"])
        m["raise"], m["high"] = np.where(on, .5, m["raise"]), np.where(on, .5 * noise(m["place"], .004, 33), m["high"])
    # Edges.
    far = np.full(plates.shape, 1.)
    for i, line in g.lines.items():
        k = (m["group"] == i) & m["on"]
        if k.any():
            far[k] = cKDTree(line).query(m["place"][k])[0]
    far = np.where(plates, far, 1.)
    rim, groove = smooth(.0042, .0026, far), smooth(.0080, .0060, far) * smooth(.0036, .0050, far)
    m["colour"] = m["colour"] * (1 - .38 * groove * (1 - soft_strap))[..., None]
    if edge is None:
        m["colour"] = m["colour"] * (1 - rim[..., None] * .75) + np.array([150., 151, 152]) * rim[..., None] * .75
    else:
        m["colour"] = m["colour"] * (1 - rim[..., None]) + np.array(edge) * (1 + .1 * noise(m["place"], .01, 9))[..., None] * rim[..., None]
        m["rough"] = m["rough"] * (1 - rim) + .36 * rim
    m["high"] = m["high"] + 4 * rim
    # At play distance only the light on it is left, and that has to be grey and not chrome.
    m["colour"] = m["colour"] * np.where(plates & ~strap, (.87 + .13 * clean) * pale * (1 - rim) + rim * (.87 if edge is None else 1), 1)[..., None]


# ---------------------------------------------------------------- the harness

@lru_cache(None)
def bend():
    """How the trunk bends: heights, and how much of the skin there hangs on the chest and not on the hips."""
    b = W.base()
    w = W.stand("human_m")[2]
    chest, hips = w[:, W.NAMES.index("Chest")], w[:, W.NAMES.index("Hips")]
    ys = np.arange(.86, 1.50, .02)
    mid = (b.arm < .1) & (abs(b.p[:, 0]) < .11)
    share = [np.average((chest / np.maximum(chest + hips, 1e-6))[i], weights=(chest + hips)[i] + 1e-6) for i in (mid & (abs(b.p[:, 1] - y) < .02) for y in ys)]
    return ys, np.convolve(np.r_[share[0], share, share[-1]], [.25, .5, .25], "valid")


def trunk(y):
    """The weights of steel round the trunk: nothing of an arm or a leg."""
    c = np.interp(y, *bend())
    return {"Chest": c, "Hips": 1 - c}


def armhole(y):
    """How far out breast and back reach at a height."""
    return np.interp(y, [1.20, 1.235, 1.28, 1.34, 1.40, 1.50], [.3, .165, .134, .114, .106, .104])


def tops(a, high):
    """How high breast and back go at each turn: up to the armhole, or to high under the collar."""
    out = []
    for x in np.atleast_1d(a):
        ys = np.arange(1.20, high, .004)
        q = round_at("trunk", np.full(len(ys), x), ys, .012)
        over = np.nonzero(abs(q[:, 0]) > armhole(ys))[0]
        out.append(ys[over[0]] if len(over) else high)
    return np.convolve(np.r_[out[0], out, out[-1]], [.2, .6, .2], "valid")


def cuirass(g):
    for front in (True, False):
        a = np.r_[np.linspace(-91, -52, 5), np.linspace(-42, 42, 9), np.linspace(52, 91, 5)]
        mid = 0 if front else 180
        top = tops(a + mid, 1.455)
        A, V = grid(a, np.r_[0, np.linspace(.12, 1, 10)])
        Y = 1.076 + (top - 1.076) * V
        out = .013 + (.007 if front else .003) * np.exp(-(A / 9) ** 2) * smooth(1.07, 1.15, Y)
        # Close to the body at the armholes, where the shoulder plates go over it.
        out = out - .004 * smooth(.6, 1, V) * smooth(35, 50, abs(A))
        # It ends under the collar, which lies on it.
        out = out - .013 * smooth(1.385, 1.43, Y) * (abs(A) < 45)
        plate(g, round_at("trunk", A + mid, Y, out), middle=(0, 1.25, .015), arm=0, reach=.08, bones=trunk(Y), room=.95, floor=.011, crease=75)


def fauld(g):
    a = np.arange(0, 360, 10.)
    front = (1 + np.cos(np.radians(a))) / 2
    for i, (hi, lo, o0, o1) in enumerate(((1.078, 1.022, .010, .019), (1.034, .972, .013, .023))):
        point = .010 * np.exp(-((a - 180) / 16) ** 2) + (.0 if i == 0 else -.012 * front ** 6)
        A, V = grid(a, [0, .5, 1])
        Y = hi + (lo - point - hi) * V
        plate(g, round_at("trunk", A, Y, o0 + (o1 - o0) * V), closed=True, middle=(0, 1.03, 0), arm=0, reach=.08, bones=trunk(Y))
    # The last goes only round behind.
    A, V = grid(np.linspace(72, 288, 23), [0, .5, 1])
    Y = .986 + (.918 - .010 * np.exp(-((A - 180) / 16) ** 2) - .986) * V
    plate(g, round_at("trunk", A, Y, .016 + .013 * V), middle=(0, .95, -.1), arm=0, reach=.08, bones=trunk(Y))


def tassets(g):
    """The hip plates: four lames in one, hanging from the hips and going along with the thigh."""
    a = np.linspace(0, 1, 9)
    high = np.array([1.004, .957, .949, .905, .897, .853, .845, .800, .770])
    out = np.array([.027, .033, .028, .035, .030, .037, .032, .038, .038])
    A, V = np.meshgrid(a, np.arange(9))
    H = high[V]
    inner = np.interp(H, [.77, .90, 1.004], [22, 19, 17])
    T = inner + (108 - inner) * A
    # Down to a point a little to the outside of the middle, and the last edge follows it.
    low = smooth(.86, .77, H)
    H = H + low * (.045 * abs(A - .62) ** 1.3 / .62 - .002)
    share = smooth(1.0, .80, H)
    plate(g, round_at("trunk", T, H, out[V]), both=True, middle=(.05, .9, 0), arm=0, bones={"Hips": 1 - .72 * share, "Thigh": .72 * share}, room=.8)


def gorget(g):
    """The collar and the plate that spreads from it over breast, back and shoulders, seen from a place inside the chest."""
    b = W.base()
    c = np.array([0, 1.36, .040])
    i = (b.arm < .75) & (b.p[:, 1] > 1.30) & (b.p[:, 1] < 1.60) & (abs(b.p[:, 0]) < .19)
    q = W.sprinkle(b.p, b.tris[i[b.tris].all(1)], size=.004)[0]
    a = np.arange(0, 360, 15.)
    s, k = np.sin(np.radians(a)), np.cos(np.radians(a))
    # Its lower edge: a point in front and a smaller one behind, high over the shoulders.
    edge = np.where(k > 0, np.interp(abs(np.degrees(np.arcsin(s))), [0, 12, 35, 60, 90], [1.384, 1.394, 1.425, 1.462, 1.487]),
                    np.interp(abs(np.degrees(np.arcsin(s))), [0, 12, 35, 60, 90], [1.402, 1.412, 1.440, 1.468, 1.487]))
    wide = np.where(k > 0, .112, .112)
    end = np.stack([s * wide, edge, np.where(k > 0, -.105 * k, .150 * -k) + .02 * abs(s)], 1)
    neck = q[abs(q[:, 1] - 1.532) < .008]
    mid = (neck.min(0) + neck.max(0)) / 2
    r = np.interp(np.arange(0, 360, 15) / 5, np.arange(73), np.minimum(np.r_[f := ringed(neck[:, [0, 2]], mid[[0, 2]]), f[0]], .072))
    collar = lambda y, o: np.stack([mid[0] + (r + o) * s, np.broadcast_to(y, a.shape), mid[2] - (r + o) * k], 1)
    top, foot = 1.534 - .014 * (1 + k) / 2 + .004 * (k < 0), 1.499 - .020 * (1 + k) / 2
    rows = [collar(top, .013), collar(top - .002, .017), collar((top + foot) / 2, .016), collar(foot, .018)]
    d0, d1 = W.unit(rows[-1] - c), W.unit(end - c)
    for u in (.25, .5, .75, .93, 1):
        d = W.unit(d0 * (1 - u) + d1 * u)
        far = []
        for x in d:
            along = (q - c) @ x
            off = np.linalg.norm((q - c) - along[:, None] * x, axis=1)
            near = (off < .022) & (along > 0)
            far.append(np.percentile(along[near], 85) if near.any() else np.nan)
        far = np.array(far)
        ok = np.isfinite(far)
        far = np.interp(np.arange(len(a)), np.nonzero(ok)[0], far[ok])
        far = np.convolve(np.r_[far[-2:], far, far[:2]], [.1, .2, .4, .2, .1], "valid")
        far = np.maximum(far + .019 + .003 * (u > .9), np.linalg.norm(rows[-1] - c, axis=1) * (1 - u) + (far + .02) * u if u < .3 else 0)
        rows.append(c + d * far[:, None])
    plate(g, np.array(rows), closed=True, middle=(0, 1.42, .03), arm=0, reach=.06, bones=trunk(np.array(rows)[..., 1]), crease=60, straps=False, cloaked=False)


def pauldron(g):
    """The great shoulder plate, seen from the shoulder joint, and three lames below it."""
    c = np.array([.168, 1.395, .035])
    pole = W.unit(np.array([.62, .76, .06]))
    q = np.concatenate([cloud("arm"), cloud("trunk")])
    q = q[(q[:, 0] > .080) & (q[:, 1] > 1.25) & (q[:, 1] < 1.52)]
    edge = np.array([(.098, 1.50, .035), (.094, 1.485, -.02), (.100, 1.44, -.065), (.112, 1.39, -.085), (.140, 1.345, -.085), (.185, 1.322, -.070), (.232, 1.352, -.035), (.252, 1.366, .035),
                     (.232, 1.352, .105), (.185, 1.322, .150), (.135, 1.330, .175), (.096, 1.37, .175), (.084, 1.44, .150), (.088, 1.485, .090)])
    u = W.unit(np.cross(pole, [0, 0, 1.]))
    v = np.cross(pole, u)
    d = W.unit(edge - c)
    turn, lean = np.arctan2(d @ v, d @ u), np.arccos(np.clip(d @ pole, -1, 1))
    o = np.argsort(turn)
    ways = np.arange(26) * 2 * np.pi / 26 - np.pi
    lean = np.interp(ways, np.r_[turn[o] - 2 * np.pi, turn[o], turn[o] + 2 * np.pi], np.tile(lean[o], 3))
    rows = []
    for s in (.004, .25, .48, .70, .88, 1):
        L = lean * s
        w = pole * np.cos(L)[:, None] + (u * np.cos(ways)[:, None] + v * np.sin(ways)[:, None]) * np.sin(L)[:, None]
        far = []
        for x in w:
            along = (q - c) @ x
            off = np.linalg.norm((q - c) - along[:, None] * x, axis=1)
            near = (off < .025) & (along > 0)
            far.append(np.percentile(along[near], 90) if near.any() else .06)
        far = np.array(far)
        for _ in range(3):
            far = np.convolve(np.r_[far[-1:], far, far[:1]], [.25, .5, .25], "valid")
        rows.append(c + w * np.maximum(far + .026 + .003 * (s > .95) + .010 * smooth(.75, .35, w @ pole) + .007 * smooth(-.35, -.6, w[:, 2]), .062)[:, None])
    plate(g, np.array(rows), closed=True, both=True, middle=c, pole=True, straps=False, arm=.6, reach=.06, bones={"Chest": .42, "Arm": .58}, crease=75, cloaked=False)
    for i in range(3):
        A, V = grid(np.linspace([8, 0, -14][i], 188, 12), [0, .55, 1])
        hi, lo = .06 + .14 * i, .215 + .15 * i
        T = hi + (lo - hi) * V + .025 * np.exp(-((A - 90) / 22) ** 2) * V
        plate(g, round_arm(False, A, T, .010 + (.017 - .003 * i) * V), both=True, middle=c - [0, .08, 0], arm=1, bones={"Chest": [.38, .24, .10][i], "Arm": [.62, .76, .90][i]}, cloaked=False)


def arms(g):
    # The upper arm, open on the inside.
    A, V = grid(np.linspace(-56, 204, 15), [0, .3, .7, 1])
    plate(g, round_arm(False, A, .48 + .38 * V, .0145 + .003 * V ** 3), both=True, middle=(.215, 1.21, .04), arm=1, bones={"Arm": 1.}, room=.8)
    # The elbow: a cup behind, a wing on the outside.
    a = np.linspace(18, 262, 17)
    A, V = grid(a, np.linspace(0, 1, 8))
    wing = np.exp(-((A - 48) / 26) ** 2)
    hi = .235 * (1 - .15 * wing) * np.interp(a, [18, 40, 80, 170, 262], [.55, 1.05, .85, 1.1, .6])
    lo = .255 * np.interp(a, [18, 40, 80, 170, 262], [.55, 1.05, .85, 1.1, .6])
    T = 1 - hi + (hi + lo) * V
    bump = np.cos(np.clip((V - .5) * np.pi, -np.pi / 2, np.pi / 2)) ** 1.2
    out = .017 + .020 * bump * np.exp(-((A - 160) / 52) ** 2) + .016 * wing + .004 * abs(V - .5) * 2
    P = np.where((T < 1)[..., None], round_arm(False, A, np.minimum(T, 1), out), round_arm(True, A, np.maximum(T - 1, 0), out))
    plate(g, P, both=True, middle=(.23, 1.137, .03), arm=1, bones={"Arm": .5, "Elbow": .5}, crease=60, room=.8)
    # The forearm is closed.
    A, V = grid(np.arange(0, 360, 15.), [0, .08, .35, .6, .8, 1])
    plate(g, round_arm(True, A, .24 + .72 * V, .0125 + .003 * (V == 0)), closed=True, both=True, middle=(.243, 1.0, .01), arm=1, reach=.06, stiff=1, room=.7)


def belt(g):
    a = np.arange(0, 360, 10.)
    rows = [round_at("trunk", a, y, o) for y, o in ((1.100, .017), (1.099, .0265), (1.063, .0270), (1.062, .018))]
    p, t, c, uv = W.sewn(rows)
    t, c = W.facing(p, t, c, (0, 1.08, 0))
    g.add(p, t, c, uv, gap=np.repeat([.016, .0265, .027, .016], 36), arm=0, reach=.08, bones=trunk(p[:, 1]), rough=.75, crease=50)
    g.belts.append(g.groups)
    # The buckle and the end that hangs from the knot.
    x = round_at("trunk", np.array([8., 0, -6, -14]), 1.081, .0275)
    box = lambda a, h, o: round_at("trunk", *np.meshgrid(a, h), o)
    plate(g, box([1., 5.5, 10], [1.103, 1.081, 1.059], .0315), middle=(0, 1.08, 0), thick=.007, arm=0, reach=.08, bones=trunk(1.08), rough=.5, metal=.8, room=1.)
    tail = box([-10., -15.], [1.098, 1.06, 1.03, .995], np.array([[.0335], [.0345], [.038], [.042]]))
    plate(g, tail, middle=(0, 1.08, 0), thick=.004, arm=0, reach=.08, bones=trunk(1.07), rough=.75, metal=0, own=(.33, .20, .13), straps=False, room=1.)


def quilting(g):
    """The padded linen underneath: sleeves, collar, and what shows at the armpits and the fork."""
    b = W.base()
    p, y = b.p, b.p[:, 1]
    neck = 1.548 - .016 * smooth(.03, -.06, p[:, 2])
    f = np.minimum(np.where(b.arm > .5, y - .902, y - .915), neck - y)
    q, t, c, uv, cut, (n, arm, along) = W.clipped(p, b.tris, b.corner, b.uvs, f, (b.n, b.arm, b.along))
    keep = W.joined_up(q, t, 1)
    t, c = t[keep], c[keep]
    gap = np.full(len(q), .0065)
    q = W.relaxed(q + n * .0065, t, b.skin, gap, 24)
    # Nobody ever sees what is under breast and back.
    m, a = q[t].mean(1), arm[t].mean(1)
    j = b.joints
    fore = (a > .5) & (m[:, 1] < j[1, 1] + (j[2, 1] - j[1, 1]) * .34)
    # Nor under the plate of the upper arm.
    along_ = (m[:, 1] - j[0, 1]) / (j[1, 1] - j[0, 1])
    fore |= (a > .7) & (along_ > .52) & (along_ < .83) & (abs(m[:, 0]) > np.interp(m[:, 1], j[::-1, 1], j[::-1, 0]) - .004)
    inside = fore | (a < .12) & (((m[:, 1] > .985) & (m[:, 1] < 1.20)) | ((m[:, 1] > 1.19) & (m[:, 1] < 1.44) & (abs(m[:, 0]) < armhole(m[:, 1]) - .035)))
    t, c = t[~inside], c[~inside]
    q, t, c, uv, (arm,) = thinned(q, t, c, uv, 2100, (arm,))
    k = len(q)
    q, t, c, more = W.turned_in(q, t, c, .007, some=(q[:, 1] > 1.51) | (abs(q[:, 1] - .915) < .003))
    # Under a cloak nobody sees its collar, nor the shoulder blades.
    f = q[t].mean(1)
    shown = np.where((f[:, 1] > 1.27) & (f[:, 2] > .02) & (abs(f[:, 0]) < .17), -1, 1) * (q[t][..., 1].max(1) < 1.485)
    g.add(q, t, c, uv, gap=np.r_[np.full(k, .0045), np.full(len(more), .0008)], arm=np.r_[arm, arm[more]], cloaked=shown, **LINEN)


def clear(g, v, k):
    """Breast and back out over the linen wherever it would come through, evenly. Changes v."""
    # Not the sleeves, which hang beside it, and measured from the face of the plate and not from its edge.
    lin = g.tris[(g.face["group"] == 1) & (g.of["arm"][g.tris].max(1) < .35)]
    steel_ = g.tris[np.isin(g.face["group"], (2, 3)) & (g.face["rim"] == 0)]
    edge = g.tris[np.isin(g.face["group"], (2, 3)) & (g.face["rim"] > 0)]
    under = W.Surface(v, lin, size=.003 * k)
    m = W.links(g.tris, len(v), g.one)
    e = np.unique(np.sort(g.one[np.concatenate([steel_[:, [0, 1]], steel_[:, [1, 2]], steel_[:, [2, 0]]])], 1), axis=0)
    mine = np.zeros(g.one.max() + 1, bool)
    mine[g.one[steel_]] = mine[g.one[edge]] = True
    many = np.bincount(g.one)[:, None]
    gather = lambda a: np.stack([np.bincount(g.one, c) for c in a.T], 1) / many
    q = gather(v)
    for _ in range(4):
        way = W.unit(gather(W.normals(q[g.one], g.tris)))
        need = np.zeros(len(q))
        for at in (q[e[:, 0]], q[e[:, 1]], q[e].mean(1)):
            # Only what lies right under it: beside its edge there is nothing to be clear of.
            far, i = under.tree.query(at, k=12)
            d = under.q[i] - at[:, None]
            n = W.unit(way[e].sum(1))
            up = np.einsum("nij,nj->ni", d, n)
            side = np.linalg.norm(d - up[..., None] * n[:, None], axis=2)
            lack = np.where((side < .008 * k) & (abs(up) < .02 * k), up + .003 * k, 0).max(1)
            for c in (0, 1):
                np.maximum.at(need, e[:, c], lack)
        if need.max() < .0005:
            break
        for _ in range(6):
            need = np.where(mine, np.maximum(need, m @ need), 0)
        q = q + way * need[:, None]
    new = q[g.one]
    i = np.unique(np.r_[steel_, edge])
    v[i] = new[i]


def harness(name="plate_chest", sheet="plate", **looks):
    g = made_of(name, "Shirt", looks, sheet, over={"hose": lambda g: np.where((g.p[:, 1] < 1.06) & (g.of["arm"] < .5), .004, -9.)})
    g.thick = True
    quilting(g), cuirass(g), fauld(g), tassets(g), gorget(g), pauldron(g), arms(g), belt(g)

    def fit(body):
        v, w = W.fitted(g, body)
        clear(g, v, W.stand(body)[3])
        if body == "thoom_f":
            # Her hands hang against her hips, and would be inside the hip plates.
            k, here = W.stand(body)[3], W.under(body)[0]
            i = np.zeros(len(v), bool)
            i[np.unique(g.tris[np.isin(g.face["group"], (7, 8))])] = True
            for name, side in (("legL", v[:, 0] < 0), ("legR", v[:, 0] >= 0)):
                j = np.nonzero(i & side)[0]
                d, way = here[name].out(v[j], near=.2)
                v[j] -= way * (np.clip(d - .012 * k, 0, None) * .62 * smooth(.055, .095, abs(v[j, 0])))[:, None]
        return v, w
    g.fit = fit
    return g


# ---------------------------------------------------------------- the legs

def leg_plates(name="plate_legs", sheet="plate", **looks):
    b = W.base()
    # A knee goes over the painted boots as well.
    g = made_of(name, "Pants", looks, sheet, over={"boots" + s: (lambda g, i=i: np.where((g.bones.sum(1) > 0) & (g.p[:, 1] < .52) & (g.p[:, 0] * i > 0), .002, -9.)) for s, i in (("L", -1), ("R", 1))})
    q, t, c, uv, gap = trousers(b, "leather", low=.112, gap=.0065, swell=0.)
    q, t, c, uv, (gap,) = thinned(q, t, c, uv, 3000, (gap,))
    # Nobody sees it under the thigh plate.
    m = q[t].mean(1)
    ys, mids, _ = rings("leg")
    turn = np.degrees(np.arctan2(abs(m[:, 0]) - np.interp(m[:, 1], ys, mids[:, 0]), -(m[:, 2] - np.interp(m[:, 1], ys, mids[:, 1]))))
    inside = (m[:, 1] > .58) & (m[:, 1] < .725) & (turn > -36) & (turn < 128)
    g.add(q, t[~inside], c[~inside], uv, gap=gap, **LINEN)
    # The thigh: front and outside, cut away on the inside.
    a = np.linspace(-58, 152, 15)
    A, V = grid(a, [0, .06, .3, .6, .85, 1])
    top = np.interp(a, [-58, -38, -5, 30, 95, 152], [.690, .752, .782, .790, .806, .768])
    Y = top + (.556 - top) * V
    plate(g, round_at("leg", A, Y, .0150 + .003 * (V == 0) + .003 * np.exp(-(A / 10) ** 2)), both=True, middle=(.10, .68, 0), reach=.07, stiff=1, room=.7)
    # The knee: a pointed lame above, the cup with its wing, another below.
    a = np.linspace(-72, 78, 13)
    for hi, lo, o0, o1, tip, w in ((.598, .520, .016, .027, .014, dict(Thigh=.75, Shin=.25)), (.488, .408, .012, .024, -.016, dict(Thigh=.2, Shin=.8))):
        A, V = grid(a, [0, .5, 1])
        peak = tip * np.maximum(1 - abs(A) / 60, 0)
        up = tip > 0
        Y = hi + (lo - hi) * V + peak * (1 - V if up else V)
        O = o0 + (o1 - o0) * V if not up else o1 - .002 + (o0 + .004 - o1) * (1 - V)
        plate(g, round_at("leg", A, Y, O), both=True, middle=(.115, .48, .03), bones=w, room=.8, under="stays" if up else "gone")
    a = np.r_[np.linspace(-76, 76, 13), 88, 100, 114, 128, 140]
    A, V = grid(a, np.linspace(0, 1, 8))
    # The wing is a heart: narrow where it leaves the cup, and notched behind.
    half = np.interp(a, [-76, -50, 0, 50, 76, 88, 100, 114, 128, 140], [.034, .046, .053, .046, .032, .034, .046, .056, .050, .018])
    Y = .493 + half * (1 - 2 * V)
    bump = np.cos((V - .5) * np.pi * .96)
    wing = smooth(76, 112, A)
    O = .021 + .022 * bump * np.exp(-(A / 46) ** 2) + .004 * np.exp(-(A / 7) ** 2) * bump + wing * (.020 - .008 * bump)
    plate(g, round_at("leg", A, Y, O), both=True, middle=(.115, .49, .03), bones=dict(Thigh=.5, Shin=.5), room=.8, straps=False, under="stays")
    return g


# ---------------------------------------------------------------- the hands

@lru_cache(None)
def hand_places():
    """His right hand: how far along, across and out of its back every corner is at rest, and where it is as drawn."""
    b = W.base()
    rest = W.stand("human_m")[0]
    at, foot, a, _, _, long, wide = frame("human_m", "R")
    _, _, _, bb, c, _, _ = frame("human_m", "R")
    i = (b.sign > 0) & (b.arm > .5) & (b.along > 1.80)
    n = W.normals(rest, b.tris)[i]
    p = rest[i]
    # What wear_hand.py has as out of the back of a hand is out of its palm.
    return (p - at) @ a / long, (p - foot) @ bb / wide, -(n @ c), b.p[i], b.n[i]


def on_hand(u, v, out):
    """Places over the back of his right hand: u from the wrist (0) to the knuckles (1), v from the little finger (0) to the forefinger (1)."""
    U, V, N, p, n = hand_places()
    back = N > .25
    U, V, p, n = U[back], V[back], p[back], n[back]
    d = (U - np.asarray(u)[..., None]) ** 2 + (V - np.asarray(v)[..., None]) ** 2 * .7
    w = np.exp(-d / .012) + 1e-9 * np.exp(-d)
    w /= w.sum(-1, keepdims=True)
    way = W.unit((w[..., None] * n).sum(-2))
    return (w[..., None] * p).sum(-2) + way * np.asarray(out)[..., None]


def gauntlets(name="plate_gloves", sheet="plate", **looks):
    b = W.base()
    g = made_of(name, "Gloves", looks, sheet, who=W.EVERYBODY)
    g.hand = Hands(g, thick=.0026, rough=.75)
    wrist, elbow = b.joints[2], b.joints[1]
    at = np.array([-.16, -.10, -.02, .06, .16, .28, .40, .455])
    out = np.array([.007, .0085, .0095, .010, .014, .022, .032, .036])
    rows = W.round_limb(wrist, elbow, np.r_[at, .452, .33], np.r_[out, .031, .017], read=(.03, 1), turns=24)
    middle = wrist + (elbow - wrist) * .2
    p, t, c, uv = W.sewn(rows)
    out_ = t.max(1) < 24 * len(at)
    if not np.array_equal(W.facing(p, t[out_], c[out_], middle)[0], t[out_]):
        t, c = t[:, ::-1], c[:, ::-1]
    gap = np.repeat(np.r_[out, .027, .013] * .8, 24)
    for q in ((p, t, c, uv), W.mirrored(p, t, c, uv)):
        g.add(*q, gap=gap, arm=1, reach=.06, **STEEL)
        g.lines[g.groups] = np.concatenate([(rows[j] * (1 - u) + np.roll(rows[j], -1, 0) * u) * (1 if q[0] is p else np.array([-1, 1, 1])) for j in (0, 7) for u in np.arange(0, 1, .1)])
    # Three lames over the back of the hand, the last with the knuckles.
    a = np.linspace(-.12, 1.12, 8)
    for u0, u1, o0, o1 in ((-.10, .36, .0065, .0095), (.30, .68, .0055, .0085), (.62, 1.06, .0050, .0085)):
        A, V = grid(a, [0, .5, 1])
        round_ = .004 * (2 * abs(A - .5)) ** 3
        last = .006 * abs(np.sin(np.pi * 2 * (A + .12) / 1.24 * 1)) * V ** 3 * (u1 > 1)
        plate(g, on_hand(u0 + (u1 - u0) * V - .05 * (2 * abs(A - .5)) ** 2 * V, A, o0 + (o1 - o0) * V - round_ + last), both=True, thick=.0025, floor=.003, middle=hand_places()[3].mean(0), bones={"Hand": 1.}, room=.7)
    return g


# ---------------------------------------------------------------- the feet

def sabatons(name="plate_boots", sheet="plate", **looks):
    b = W.base()
    g = made_of(name, "Boots", looks, sheet, who=W.SHOD, over={"hose" + s: (lambda g, i=i: np.where((g.p[:, 1] > .10) & (g.p[:, 0] * i > 0), .004, -9.)) for s, i in (("L", -1), ("R", 1))})
    rows, gaps, ys = boot(b, "plate", .418, gap=.009, toe=.014, sole=.012, turns=32, wide=.9, lip=.026)
    gaps[0] = .0015                                        # Its lip closes round whatever is in it.
    n = rows.shape[1]
    low = rows[-3]
    mid = low.mean(0)
    # Which way the foot points, and the toe drawn out to a point along it.
    d = low[:, [0, 2]] - mid[[0, 2]]
    axis = np.linalg.svd(d, full_matrices=False)[2][0]
    axis = axis * -np.sign(axis[1])
    for i, y in enumerate(ys):
        e = rows[i][:, [0, 2]] - mid[[0, 2]]
        far = e @ axis
        more = smooth(.02, far.max(), far) * float(smooth(.105, .030, y))
        side = e - far[:, None] * axis
        rows[i][:, [0, 2]] += axis * (.050 * more ** 2)[:, None] - side * (.52 * more ** 1.3)[:, None]
    # The top comes up to a point under the knee.
    peak = np.maximum(1 - abs(np.degrees(np.angle(np.exp(1j * np.arange(n) * 2 * np.pi / n)))) / 70, 0)
    for i, u in ((0, 1), (1, 1), (2, .5)):
        rows[i][:, 1] += .014 * peak * u - .012 * (1 - np.cos(np.arange(n) * 2 * np.pi / n)) / 2 * u
    # The foot of the greave stands out over it.
    k = int(np.argmin(abs(ys - .13)))
    c = rows[k].mean(0)
    out = W.unit((rows[k] - c) * [1, 0, 1])
    lift = np.array([0, .016, 0]) * ((1 + np.cos(np.arange(n) * 2 * np.pi / n)) / 2)[:, None]
    rows[k] += lift + out * .007
    under = rows[k] - out * .0065 + [0, -.003, 0]
    rows = np.concatenate([rows[:k + 1], under[None], rows[k + 1:]])
    gaps = np.r_[gaps[:k + 1], gaps[k], gaps[k + 1:]]
    at = pair(g, rows, gaps, **{**STEEL, "crease": 50})
    for i, s in ((1, 1), (2, -1)):
        g.lines[i] = np.concatenate([(rows[j] * (1 - u) + np.roll(rows[j], -1, 0) * u) * [s, 1, 1] for j in (1, k) for u in np.arange(0, 1, .15)])
    toe = float(((low - mid)[:, [0, 2]] @ axis).max()) + .03

    def feet(m):
        """The lames of a foot, which the sheet shows from one side only."""
        p = m["place"] * np.where(m["place"][..., :1] < 0, [-1, 1, 1], 1)
        f = (p[..., [0, 2]] - mid[[0, 2]]) @ axis
        foot = smooth(.116, .104, p[..., 1])
        tone = steel(m, np.median(m["colour"].mean(-1)[m["on"]]) * 1.12, .6)
        tone = tone * (.80 + .30 * smooth(.0, .09, p[..., 1]))[..., None]
        keel = np.exp(-(((p[..., [0, 2]] - mid[[0, 2]]) @ np.array([-axis[1], axis[0]])) / .007) ** 2) * smooth(-.01, .03, f)
        m["colour"] = m["colour"] * (1 - foot[..., None]) + tone * (1 + .16 * keel)[..., None] * foot[..., None]
        for i in range(5):
            d = f + .7 * (p[..., 1] - .05) - (-.035 + i * .029)
            on = foot * smooth(.012, .018, p[..., 1])
            m["colour"] = m["colour"] * (1 - .55 * on * np.exp(-(d / .0016) ** 2) + .22 * on * np.exp(-((d + .0035) / .0016) ** 2))[..., None]
            m["high"] = m["high"] + 7 * on * smooth(.004, 0, d) * smooth(-.028, -.004, d)
        m["metal"] = np.maximum(m["metal"], .88 * foot * (m["own"] == 0))
        m["rough"] = np.where((foot > .5) & (m["own"] == 0), .44, m["rough"])
        finish(m, g, **looks)
    g.finish = feet
    # The soles are leather.
    under_ = np.isin(g.face["group"], (3, 4)) | (g.p[g.tris][..., 1].max(1) < .0125)
    g.face["metal"][under_], g.face["rough"][under_], g.face["own"][under_] = 0, .9, 1
    g.colours = {1: (.20, .13, .09)}
    return g


# ---------------------------------------------------------------- the head

SKULL = np.r_[np.arange(0, 30, 10.), 30, 37, 41, 45, 50, 58, np.arange(70, 180, 14.)]      # Turns of the columns on his right.


@lru_cache(None)
def skull(body):
    """The hull of everything in the helm on a body: from a place inside, how far out steel has to be in any direction."""
    q, hair = heads(body)
    mid, eye, top = middle_of(body)
    u = (top - eye[1]) / .095
    brow = q[(abs(q[:, 1] - eye[1] - .035 * u) < .006)][:, 2].min()
    q = np.concatenate([q[q[:, 1] > eye[1] - .01 * u], hair[hair[:, 1] > eye[1] + .0 * u]])
    q = q[q[:, 2] > brow - .012 * u]
    # Both sides alike, and straight down from the ears.
    x = (np.percentile(q[:, 0], .5) + np.percentile(q[:, 0], 99.5)) / 2
    q = np.concatenate([q, q * [-1, 1, 1] + [2 * x, 0, 0]])
    low = q[(q[:, 1] < eye[1] + .035 * u)]
    q = np.concatenate([q, low * [1, 0, 1] + [0, eye[1] - .14 * u, 0]])
    c = np.array([x, eye[1] + .022 * u, (q[:, 2].min() + q[:, 2].max()) / 2])
    h = ConvexHull(q)
    return c, eye[1], u, h.equations[:, :3], -h.equations[:, 3] - h.equations[:, :3] @ c


def helm_on(body):
    """The pieces of the helm on one body, as grids of places: the skull, the visor and a pivot for his right side."""
    c, eye, u, n, far = skull(body)
    k = W.stand(body)[3]
    gap = .0065 + .002 * k
    side = np.r_[SKULL, 180, 360 - SKULL[:0:-1]]
    lean = np.radians(np.arange(89, -74, -1.5))

    def reach(a, e):
        """How far out the hull is, evened out, from the middle: turns a and leans e as a grid."""
        d = np.stack([np.sin(a) * np.cos(e), np.sin(e), -np.cos(a) * np.cos(e)], -1)
        g = d @ n.T
        return d, np.where(g > .05, (far + gap) / np.maximum(g, .05), 9).min(-1)
    a = np.radians(np.arange(0, 360, 5.))
    A, E = np.meshgrid(a, lean)
    _, R = reach(A, E)
    R = np.hstack([R[:, -8:], R, R[:, :8]])
    R = np.maximum(ndimage.gaussian_filter(R, (3, 1.6), mode="nearest"), R)
    R = ndimage.gaussian_filter(R, (2, 1.6), mode="nearest")[:, 8:-8]
    # A low comb from the brow over the top to the nape.
    curve = lambda t: np.array([np.interp(t % 360, np.arange(0, 361, 5.), np.r_[row, row[0]]) for row in R])

    def column(t, low, rows, out=0.):
        r = curve(t) + out
        t_ = np.radians(t)
        p = np.stack([np.sin(t_) * np.cos(lean) * r, np.sin(lean) * r, -np.cos(t_) * np.cos(lean) * r], 1) + c
        s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
        end = np.interp(-low, -p[:, 1], s)
        return np.stack([np.interp(end * rows, s, p[:, i]) for i in range(3)], 1)
    away = lambda t: abs((t + 180) % 360 - 180)
    edge = np.interp(away(side), [0, 30, 37, 41, 45, 50, 70, 100, 130, 180], np.array([.036, .029, .020, -.020, -.055, -.080, -.086, -.066, -.070, -.084]) * u) + eye
    share = np.array([.003, .16, .30, .45, .60, .74, .87, .95, 1.])
    shell = np.stack([column(t, e, share) for t, e in zip(side, edge)], 1)
    x = shell[..., 0] - c[0]
    comb = np.exp(-(x / (.0075 * u)) ** 2) * smooth(eye + .02 * u, eye + .05 * u, shell[..., 1])
    d = W.unit(shell - c)
    shell = shell + d * (.008 * u * comb)[..., None]
    # The neck guard flares behind, the cheeks a little.
    flare = smooth(.6, 1, share)[:, None] * np.interp(away(side), [40, 60, 110, 180], [0, .003, .010, .022]) * u
    shell = shell + (d * [1, 0, 1]) * flare[..., None]
    # The visor, up: its lower edge over the brow, tilted off the skull, with a point in front.
    t = np.linspace(-82, 82, 17)
    v = np.linspace(0, 1, 6)
    lo = eye + (.040 - .010 * (abs(t) / 82) ** 2) * u
    hi = eye + (.104 - .070 * (abs(t) / 82) ** 2.2) * u
    visor = []
    for q in v:
        ring = np.stack([column(z, l + (h_ - l) * q, np.array([1.]), out=0)[0] for z, l, h_ in zip(t, lo, hi)])
        push = (.0070 + .020 * q * np.cos(np.radians(t)) ** 1.2 + .010 * np.exp(-(t / 16) ** 2) * (1 - .5 * q)) * u
        level = W.unit((ring - c) * [1, .25, 1])
        visor.append(ring + level * push[:, None])
    visor = np.array(visor)[::-1]
    # A round pivot at the temple.
    a0 = np.radians(np.arange(0, 360, 45.))
    at = (visor[2, -2] + visor[3, -2]) / 2 + W.unit((visor[2, -2] - c) * [1, 0, 1]) * .0015
    out = W.unit((at - c) * [1, 0, 1])
    along = np.cross([0, 1., 0], out)
    disc = lambda r, h: at + out * h * u + r * u * (np.cos(a0)[:, None] * along + np.sin(a0)[:, None] * np.array([0, 1., 0]))
    pivot = np.array([disc(.001, .0055), disc(.008, .005), disc(.0105, .002), disc(.0105, -.004)])
    left = pivot * [-1, 1, 1] + [2 * c[0], 0, 0]
    return [(shell, True), (visor, False), (pivot, True), (left[:, ::-1], True)], c


def helm(name="plate_helm", sheet="plate"):
    g = made_of(name, "Head", dict(bare=122.), sheet, who=W.CROWNED, under_cloak=False)
    where = []
    pieces, c = helm_on("human_m")
    for i, (rows, closed) in enumerate(pieces):
        p, t, corner, uv = W.sewn(rows, closed)
        middle = c if i < 2 else rows[1:].mean((0, 1)) - (rows[0].mean(0) - c) * .3
        t, corner = W.facing(p, t, corner, middle)
        n = len(p)
        e = W.rims(t, W.together(p))
        if i < 2:
            e = e[rows.reshape(-1, 3)[e][:, :, 1].mean(1) < rows[..., 1].max() - .012] if i == 0 else e
            p, t, corner, more = W.turned_in(p, t, corner, .005)
        else:
            more = np.zeros(0, int)
        g.add(p, t, corner, uv, gap=0, arm=0, bones={"Head": 1.}, **{**STEEL, "crease": 60 if i else 70})
        if i < 2:
            g.lines[g.groups] = np.concatenate([p[e[:, 0]] * (1 - s) + p[e[:, 1]] * s for s in np.arange(0, 1, .05)])
        where.append((n, t, more))
    weights = np.zeros((len(g.p), len(W.NAMES)))
    weights[:, W.NAMES.index("Head")] = 1

    def fit(body):
        out = []
        for (rows, _), (n, t, more) in zip(helm_on(body)[0], where):
            p = rows.reshape(-1, 3)
            if len(more):
                p = np.r_[p, p[more] - W.normals(p, t[(t < n).all(1)])[more] * .005 * (.45 + .55 * W.stand(body)[3])]
            out.append(p)
        return np.concatenate(out), weights
    g.fit = fit
    _, eye, u, _, _ = skull("human_m")

    def look(m):
        """What no sheet shows: hammered steel, lighter from above, rivets along the brow and the slot in the visor."""
        finish(m, g, **g.looks)
        p, way = m["place"], m["way"]
        worn = .05 * noise(p, .022, 21) + .05 * noise(p, .009, 22) + .14 * noise(p * [1, .45, 1], .050, 23)
        m["colour"] = m["colour"] * ((.96 + .26 * way[..., 1]) * (1 + worn))[..., None] * [1.03, 1., .96]
        m["high"] = m["high"] + 1.5 * noise(p, .014, 24) * (m["metal"] > .5)
        turn = np.degrees(np.arctan2(p[..., 0] - c[0], -(p[..., 2] - c[2])))
        y = (p[..., 1] - eye) / u
        shell, visor = m["group"] == 1, m["group"] == 2
        slot = visor * smooth(.0042, .0028, abs(y - .074 + .030 * (abs(turn) / 82) ** 2.2)) * smooth(50, 47, abs(turn)) * smooth(3.5, 5, abs(turn))
        m["colour"] = m["colour"] * (1 - .88 * slot)[..., None]
        m["metal"], m["rough"], m["high"] = m["metal"] * (1 - slot), np.maximum(m["rough"], .9 * slot), m["high"] - 6 * slot
        # Rivets.
        low = np.interp(abs(turn), [45, 50, 70, 100, 130, 180], np.array([-.055, -.080, -.086, -.066, -.070, -.084]) + .011)
        for on, at, line, step in ((shell, turn, low, 20), (visor, turn, .046 - .010 * (abs(turn) / 82) ** 2, 16)):
            near = np.hypot(((at + step / 2) % step - step / 2) * np.pi / 180 * .09, y - line)
            on = on & ((abs(turn) > 56) if step == 20 else (abs(turn) < 74))
            dot = on * smooth(.0036, .0028, near)
            ring = on * smooth(.0052, .0040, near) * (1 - dot)
            m["colour"] = m["colour"] * (1 + .22 * dot - .5 * ring)[..., None]
            m["high"] = m["high"] + 6 * dot
    g.finish = look
    return g


GARMENTS = [harness, leg_plates, gauntlets, sabatons, helm]
