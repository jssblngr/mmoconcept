"""The mail armour: hauberk, leggings, gloves, boots and coif (docs/art/concepts/equipment/mail.jpg).

The rings are not taken from the painting, which has them only where it looks straight on. Every piece of mail is laid out flat
without stretching, in metres and with whole columns round (laid(), grid()), and finish() draws one pattern of wire on that, in the
colours of the painting: so there is no smear anywhere and nothing changes between the front, the side and the back.
"""
from functools import lru_cache
from pathlib import Path

import cv2
import meshoptimizer
import numpy as np
from scipy import ndimage, sparse
from scipy.sparse.linalg import spsolve
from scipy.spatial import cKDTree

import wear as W
from face_glb import surfaces
from lib import A, pm
from under_fit import smooth
from wear_hand import ACROSS, ALONG, ROOM, Hands, frame
from wear_leg import boot, pair, trousers
from wear_paint import swollen

COL, ROW = .0145, .0165                                  # One column of wire, and one wave of it, on the Human man.
BELT, SLIT, HEM, LINEN = 1.008, .895, .692, .618         # Heights on the drawn man: the belt, the slit's end, the two hems.
MAIL = dict(metal=.45, rough=.62, crease=180.)
CLOTH = dict(rough=.93, crease=100.)
HIDE = dict(rough=.72, crease=60.)


# ---------------------------------------------------------------- laying it out flat

def laid(p, tris, key, up, meet=None, there=None):
    """A flat layout of a surface in metres, rows across and columns along up, as nearly without stretching as it goes.
    key: by triangle and corner, a number for each corner of the layout: two numbers for one place cut it there. up: by triangle,
    which way the columns run. meet: which places on a cut meet again after whole columns (all).
    there: the same places as a figure stands at rest, arms out. Gives corners and layout."""
    ids, corner = np.unique(key, return_inverse=True)
    corner = corner.reshape(-1, 3)
    m = W.unit(np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]]))
    v = W.unit(up - m * (up * m).sum(1, keepdims=True))
    u = np.cross(v, m)
    rows, cols, vals, to = [], [], [], []
    n = 0
    for a, b in ((0, 1), (1, 2), (2, 0)):
        d = p[tris[:, b]] - p[tris[:, a]]
        far = np.maximum(np.linalg.norm(d, axis=1), 1e-5) ** .5
        i = np.arange(len(tris)) + n
        rows += [i, i]
        cols += [corner[:, b], corner[:, a]]
        vals += [1 / far, -1 / far]
        to.append(np.stack([(d * u).sum(1), (d * v).sum(1)], 1) / far[:, None])
        n += len(tris)
    one = W.together(p)
    of = np.zeros(len(ids), int)
    of[corner] = one[tris]
    # Corners of the layout that are one place.
    order = np.argsort(of, kind="stable")
    two = np.nonzero(np.diff(of[order]) == 0)[0]
    two = np.stack([order[two], order[two + 1]], 1)
    if meet is not None:
        first = np.zeros(len(ids), int)
        first[corner] = tris
        two = two[meet(p[first[two[:, 0]]])]

    def solve(more):
        r, c, x, y = list(rows), list(cols), list(vals), list(to)
        k = n
        if more is not None and len(two):
            i = np.arange(len(two)) + k
            r += [i, i]
            c += [two[:, 1], two[:, 0]]
            x += [np.full(len(two), 300.), np.full(len(two), -300.)]
            y.append(more * 300)
            k += len(two)
        a = sparse.coo_matrix((np.concatenate(x), (np.concatenate(r), np.concatenate(c))), (k, len(ids))).tocsr()
        y = np.concatenate(y)
        q = (a.T @ a + sparse.eye(len(ids)) * 1e-7).tocsc()
        return np.stack([spsolve(q, a.T @ y[:, j]) for j in (0, 1)], 1)
    uv = solve(None)
    if len(two):
        gap = uv[two[:, 1]] - uv[two[:, 0]]
        many = np.sign(gap[:, :1]) * max(round(np.median(abs(gap[:, 0])) / COL), 1) * COL
        uv = solve(np.c_[many, np.zeros(len(gap))])
    # In the pit of an arm no layout goes round without squeezing: those few triangles are laid down by themselves.
    there = p if there is None else there
    long = lambda q: np.stack([np.linalg.norm(q[:, b] - q[:, a], axis=1) for a, b in ((0, 1), (1, 2), (2, 0))], 1)
    r = long(uv[corner]) / np.maximum(long(there[tris]), .004)
    bad = np.nonzero((r.max(1) > 1.8) | ((r < .5) & (long(there[tris]) > .012)).any(1))[0]
    if len(bad):
        t = one[tris[bad]]
        a = sparse.coo_matrix((np.ones(3 * len(bad)), (np.repeat(np.arange(len(bad)), 3), t.ravel())), (len(bad), one.max() + 1)).tocsr()
        n, of = sparse.csgraph.connected_components(a @ a.T, directed=False)
        for k in range(n):
            i = bad[of == k]
            way = W.unit(np.cross(there[tris[i, 1]] - there[tris[i, 0]], there[tris[i, 2]] - there[tris[i, 0]]).sum(0))
            y = v[i].mean(0)
            y = W.unit(y - way * (y @ way)) if np.linalg.norm(y - way * (y @ way)) > .05 else W.unit(np.cross(way, [1., 0, 0]))
            used, c = np.unique(tris[i], return_inverse=True)
            corner[i] = c.reshape(-1, 3) + len(uv)
            uv = np.r_[uv, np.stack([there[used] @ np.cross(y, way), there[used] @ y], 1)]
    return corner, uv


def grid(rows, closed=True, flip=False, columns=None):
    """W.sewn() with a whole number of columns round it."""
    p, t, c, uv = W.sewn(rows, closed, flip)
    wide = np.ptp(uv[:, 0])
    uv[:, 0] = (uv[:, 0] - uv[:, 0].min()) * ((columns or max(round(wide / COL), 1)) * COL / wide)
    return p, t, c, uv


# ---------------------------------------------------------------- pieces

def inside(g, body, c, v):
    """The skin that has mail over it on every side: none of that is drawn, or it shows in the crease of an arm."""
    i = np.nonzero(np.isin(np.arange(len(v)), g.tris[g.face["group"] <= 3]))[0]
    far, j = cKDTree(v[i]).query(c)
    y = g.p[i[j], 1]
    return (far < .06 * W.stand(body)[3]) & (y > 1.165) & (y < np.where((abs(g.p[i[j], 0]) < .07) & (g.p[i[j], 2] < 0), 1.485, 1.44))


def calm(g, body, v):
    """No corner pushed far from where it was carried, when those beside it weren't: an arm's web or a thumb is no reason for a spike."""
    was, k = W.moved(g, body)[0], W.stand(body)[3]
    one = W.together(g.p)
    q = np.zeros((one.max() + 1, 3))
    q[one] = v - was
    most = np.zeros(len(q))
    most[one] = np.where(g.of["arm"] > .9, .014, np.where(g.of["hang"] > 0, .030 + .030 * smooth(.76, .84, g.p[:, 1]), .030)) * k
    near = W.links(g.tris, len(v), one)
    far = np.linalg.norm(q, axis=1)
    wild = far > most
    for _ in range(8):
        q[wild] = (near @ q)[wild]
    far = np.linalg.norm(q, axis=1)
    q *= np.minimum(1, most / np.maximum(far, 1e-9))[:, None]
    return was + q[one]


def upper():
    """The body of the hauberk above the belt, sleeves and all: places, triangles, arm and gap; and the trunk to lie on."""
    b = W.base()
    p, y = b.p, b.p[:, 1]
    neck = 1.500 + .035 * smooth(-.06, .05, p[:, 2])
    f = np.minimum(np.where(b.arm > .5, y - 1.128, y - BELT), neck - y)
    q, t, c, uv, cut, (n, arm, along) = W.clipped(p, b.tris, b.corner, b.uvs, f, (b.n, b.arm, b.along))
    t = t[W.joined_up(q, t, 1)]
    used, t = np.unique(t, return_inverse=True)
    q, n, arm, along, t = q[used], n[used], arm[used], along[used], t.reshape(-1, 3)
    gap = .012 + .004 * smooth(.4, .8, arm)
    q = W.relaxed(q + n * gap[:, None], t, b.skin, gap, 34)
    q = swollen(q, t, "mail", part="trunk", only=smooth(.45, .15, arm))
    q = swollen(q, t, "mail", part="arm", only=smooth(.55, .85, arm) * smooth(.35, .7, along))
    q = W.relaxed(q, t, b.skin, gap, 8, .35)
    pit = (q[:, 1] < 1.365) & (q[:, 1] > 1.26) & (abs(q[:, 0]) < .195) & (arm > .15) & (arm < .85)
    # In the pit of the arm nothing says which way is out: it stays where it is carried, and the skin there isn't drawn.
    q, t, (arm, gap) = halved(q, t, 1330, arm, np.where(pit, .003, gap))
    return q, t, arm, gap


def halved(q, t, many, *more):
    """One half in about so many triangles, and its mirror, so that what is there twice can have one picture."""
    q, t, _, _, _, more = W.clipped(q, t, t, q[:, :2], q[:, 0] + 1e-6, more)
    q[abs(q[:, 0]) < 1e-3, 0] = 0
    q, t, more = fewer(q, t, many, *more)
    n = len(q)
    q, t = np.r_[q, q * [-1, 1, 1]], np.r_[t, t[:, ::-1] + n]
    _, first, one = np.unique(np.round(q, 6), axis=0, return_index=True, return_inverse=True)
    q, t = q[first], one.reshape(-1)[t]
    t = t[(q[t][..., 0] != 0).any(1)]
    return q, t, [np.r_[v, v][first] for v in more]


def fewer(p, tris, many, *more):
    """The same shape in about so many triangles. Its edges stay as they are."""
    one = W.together(p)
    first = np.zeros(one.max() + 1, int)
    first[one] = np.arange(len(p))
    q, t = p[first], one[tris]
    out = np.zeros(t.size, np.uint32)
    n = meshoptimizer.simplify(out, t.astype(np.uint32).ravel(), q.astype(np.float32), target_index_count=many * 3, target_error=.02, options=meshoptimizer.SIMPLIFY_LOCK_BORDER)
    used, t = np.unique(out[:n], return_inverse=True)
    return q[used], t.reshape(-1, 3).astype(int), [v[first][used] for v in more]


def lies(mid, ways, p, tris):
    """How far a surface is from a place inside it, in each of some directions (the outermost), or nan."""
    a, e, f = p[tris[:, 0]] - mid, p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]]
    out = np.full(len(ways), np.nan)
    for i, d in enumerate(ways):
        h = np.cross(d, f)
        k = (e * h).sum(1)
        k = np.where(abs(k) < 1e-12, 1e-12, k)
        u = -(a * h).sum(1) / k
        q = np.cross(-a, e)
        v, s = (q @ d) / k, (f * q).sum(1) / k
        ok = (u > -1e-6) & (v > -1e-6) & (u + v < 1 + 1e-6) & (s > 0)
        if ok.any():
            out[i] = s[ok].max()
    return out


def mantle(q, tris, wide, front, back, rows, foot=.066, turns=48, mid=(0, 1.36, .012), top=1.50, turn=None):
    """Rows of places that lie on a surface round the neck, from the neck out to an oval edge: wide to the sides, and so far down in
    front and behind (heights)."""
    mid = np.array(mid, float)
    if turn is None:                                                     # From the back on over his right, 0 in front.
        turn = np.pi + np.arange(turns) * 2 * np.pi / turns
        # As many places on every stretch of its edge.
        edge = mantle(q, tris, wide, front, back, 2, foot, turns, mid, top, turn)[-1]
        d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.r_[edge, edge[:1]], axis=0), axis=1))]
        turn = np.interp(np.arange(turns) * d[-1] / turns, d, np.r_[turn, 3 * np.pi])
    collar_ = 1.492 - .040 * ((1 + np.cos(turn)) / 2) ** 2
    lift = np.radians(np.linspace(-40, 86, 64))
    ways = np.stack([np.cos(lift)[None] * np.sin(turn)[:, None], np.broadcast_to(np.sin(lift), (turns, 64)), -np.cos(lift)[None] * np.cos(turn)[:, None]], -1)
    far = lies(mid, ways.reshape(-1, 3), q, tris).reshape(turns, 64)
    lines = []
    for i in range(turns):
        ok = np.isfinite(far[i])
        c = mid + ways[i][ok] * far[i][ok][:, None]
        low = front + (back - front) * smooth(-.05, .07, c[:, 2])
        s = np.sqrt((c[:, 0] / wide) ** 2 + (np.maximum(top - c[:, 1], 0) / (top - low)) ** 2)
        r = np.hypot(c[:, 0], c[:, 2] - mid[2])
        # From the edge up to the neck.
        inside = np.nonzero((s < 1) & (r > foot) & ((c[:, 1] < collar_[i]) | (r > foot + .034)))[0]
        a = c[inside[0]:inside[-1] + 1]
        if inside[0] > 0:
            k = inside[0]
            x = (s[k - 1] - 1) / max(s[k - 1] - s[k], 1e-6)
            a = np.r_[(c[k - 1] * (1 - x) + c[k] * x)[None], a]
        d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(a, axis=0), axis=1))]
        lines.append(np.stack([np.interp(np.linspace(d[-1], 0, rows), d, a[:, j]) for j in range(3)], 1))
    out = np.array(lines).transpose(1, 0, 2)
    for _ in range(3):
        out = .5 * out + .25 * (np.roll(out, 1, 1) + np.roll(out, -1, 1))
    return out


def strip(path, side, wide, thick, face):
    """A flat strap along a path: side and face are the ways across it and out of it, one or one for each place."""
    path = np.asarray(path, float)
    side, face = np.broadcast_to(side, path.shape), np.broadcast_to(face, path.shape)
    ring = [path + side * wide / 2, path + side * wide / 2 + face * thick, path - side * wide / 2 + face * thick, path - side * wide / 2]
    rows = np.stack(ring, 1)
    p, t, c, uv = W.sewn(rows)
    t, c = W.facing(p, t, c, np.repeat(rows.mean(1)[:-1], 4, 0)[None].repeat(2, 0).reshape(-1, 3))
    n = len(p)
    ends = np.array([[0, 1, 2], [0, 2, 3], [n - 4, n - 2, n - 3], [n - 4, n - 1, n - 2]])
    out = np.cross(p[ends[:, 1]] - p[ends[:, 0]], p[ends[:, 2]] - p[ends[:, 0]])
    flip = (out * (p[ends].mean(1) - p.mean(0))).sum(1) < 0
    ends[flip] = ends[flip][:, ::-1]
    return p, np.r_[t, ends], np.r_[c, c[[0, 0, -1, -1]]], uv


def belt(g, ring, high):
    """Leather round a ring of places: four rows, turned in above and below."""
    mid = ring.mean(0)
    out = W.unit((ring - mid) * [1, 0, 1])
    rows = np.array([ring + out * o + [0, y, 0] for o, y in ((-.004, high / 2), (.010, high / 2 - .001), (.010, -high / 2 + .001), (-.004, -high / 2))])
    p, t, c, uv = W.sewn(rows)
    t, c = W.facing(p, t, c, mid)
    m = len(ring)
    g.add(p, t, c, uv, gap=np.repeat([.012, .024, .024, .012], m), reach=.11, arm=0, hang=.35, stiff=.8, **HIDE)
    g.kind[g.groups] = "belt"
    return rows


def buckle(g, rows):
    """An iron buckle a little to his right, and the end of the belt hanging from it on his left."""
    front = rows[1:3].mean(0)
    line = front[front[:, 2] < front[:, 2].mean()]
    line = line[np.argsort(line[:, 0])]
    at = lambda x: np.array([np.interp(x, line[:, 0], line[:, j]) for j in range(3)])
    out = lambda x: W.unit(np.cross(at(x + .01) - at(x - .01), [0, 1., 0]) * [1, 0, 1]) * (1 if np.cross(at(x + .01) - at(x - .01), [0, 1., 0])[2] < 0 else -1)
    x0 = .012
    c, f = at(x0), out(x0)
    s = W.unit(np.cross([0, 1., 0], f))
    y = np.array([0, 1., 0])
    w, h = .013, .026
    c = c + f * .005
    corners = [c + s * w + y * h, c - s * w + y * h, c - s * w - y * h, c + s * w - y * h]
    pieces = [strip([corners[i], corners[(i + 1) % 4]], W.unit(corners[(i + 1) % 4] - corners[i])[[1, 0, 2]] * 0 + (s if i % 2 else y), .006, .005, f) for i in range(4)]
    pieces.append(strip([c - s * w + f * .004, c + s * (w + .004) + f * .004], y, .004, .004, f))
    g.rigids += 1
    for q in pieces:
        g.add(*q, gap=.020, reach=.11, arm=0, hang=.35, rigid=g.rigids, metal=.8, rough=.45, crease=30, own=(.34, .34, .35), dense=.8)
    # The end goes through, folds over the belt and hangs down in front.
    path = [at(-.004) + out(-.004) * .004, at(-.020) + out(-.020) * .010, at(-.034) + out(-.034) * .013 + [0, -.006, 0], at(-.040) + out(-.04) * .014 + [0, -.030, 0]]
    x = path[-1]
    return path, x


def hauberk():
    b = W.base()
    g = W.Garment("mail_chest", "Shirt", "mail", over={"hose": .008, "skin": lambda g: np.where(g.of["gap"] < -8, g.of["stiff"] * .015 - 9 * (g.of["stiff"] < .9), -9)})
    g.thick = True
    g.skirted = True
    g.cloaked = lambda body, v, way, *cuts: cloaked_mail(g, body, v, way, *cuts)
    g.hide = lambda body, c, v: inside(g, body, c, v)
    g.mend = lambda body, v, w: (calm(g, body, v), w)
    g.kind, g.finish = {}, lambda m: finish(g, m)
    q, t, arm, gap = upper()
    rest = W.Garment("rest", "Shirt", "mail")
    rest.add(q, t, gap=gap, arm=arm)
    rest = W.moved(rest, "human_m")[0]
    c = q[t].mean(1)
    m = W.unit(np.cross(q[t[:, 1]] - q[t[:, 0]], q[t[:, 2]] - q[t[:, 0]]))
    # The mantle first: what it covers for certain is left out below it.
    cape = laid_on(mantle(q, t, .160, 1.345, 1.392, 7), q, t, .010)
    sleeve = arm[t].mean(1) > .5
    shoulder, elbow = b.joints[0], b.joints[1]
    low = 1.30                                                           # Where the arms part from the trunk.
    side = np.sign(c[:, 0])
    # The trunk is cut down the back, and over the shoulders where the mantle lies.
    back = m[:, 2] > 0
    group = np.where(back, np.where(side > 0, 1, 2), 0)
    key = np.zeros_like(t)
    for j in range(3):
        v = t[:, j]
        # Below the arms the front and the back are one.
        joined = (q[v, 1] < low) & (abs(q[v, 0]) > .02)
        key[:, j] = v * 4 + np.where(joined & ~back, np.where(q[v, 0] > 0, 1, 2), group)
    e = np.sqrt((c[:, 0] / .160) ** 2 + (np.maximum(1.50 - c[:, 1], 0) / (1.50 - (1.345 + .047 * smooth(-.05, .07, c[:, 2])))) ** 2)
    trunk = ~sleeve & ((e > .45) | (abs(c[:, 0]) < .08) & (c[:, 2] < 0))         # In an open cloak the mantle isn't drawn, and one looks in.
    corner, uv = laid(q, t[trunk], key[trunk], np.tile([0, 1., 0], (trunk.sum(), 1)), lambda x: (abs(x[:, 0]) < .07) & (x[:, 2] > 0), rest)
    put(g, q, t[trunk], corner, uv, "mail", gap=gap, arm=arm, **MAIL)
    # Both sleeves have one picture: the left is the right one's mirror.
    axis = W.unit(shoulder - elbow)
    i = np.nonzero(sleeve & (side > 0))[0]
    mid = elbow + axis * ((c[i] - elbow) @ axis)[:, None]
    half = (c[i] - mid)[:, 2] > 0
    at = q[t[i]] - (elbow + axis * ((q[t[i]] - elbow) @ axis)[..., None])
    key = t[i] * 2 + np.where(at[..., 0] > 0, 0, half[:, None])
    way = axis + np.array([-1., 0, 0]) * (2.5 * smooth(.25, .85, abs(m[i][:, 1])))[:, None]
    cc, uu = laid(q, t[i], key, way, lambda x: x[:, 1] < 1.29, rest)
    put(g, q, t[i], cc, uu, "mail", gap=gap, arm=np.maximum(arm, .5), **MAIL)
    other(g)
    # The sleeves' and the waist's edges are turned in.
    edges(g, .010, lambda p: (abs(p[:, 1] - 1.128) < .02) & (abs(p[:, 0]) > .15))
    skirts(g, q, t, arm)
    forearms(g)
    # And the mantle with its collar.
    drape(g, cape)
    collar(g, W.Surface(*W.sewn(cape)[:2]))
    return g


def laid_on(rows, q, tris, much):
    """Rows of places lifted off a surface."""
    n = W.Surface(q, tris)
    for i, r in enumerate(rows):
        d, way = n.out(r)
        rows[i] = r + way * np.maximum(much - d, 0)[:, None]
    return rows


def drape(g, cape, stiff=1.):
    """A mantle of mail. More rings in every row further out, as a smith would."""
    cape = np.concatenate([cape, cape[-1:] * [.985, 1, .985] + [0, -.004, 0]])
    down = np.cumsum(np.r_[np.zeros((1, cape.shape[1])), np.linalg.norm(np.diff(cape, axis=0), axis=2)], 0)
    down = (down - down[-1]).T                                           # The rows run along its edge, however far that is from the neck.
    for i, j in ((0, 3), (2, 5), (4, len(cape))):
        p, tt, cc, uv = grid(cape[i:j])
        uv[:, 1] = -np.r_[down, down[:1]][:, i:j].T.ravel()
        g.add(p, tt, cc, uv, gap=-9, stiff=stiff, reach=.08,       # Clear of the arms too: hauberk().
               arm=0, cloaked=False, **MAIL)
        g.kind[g.groups] = "mail"


def put(g, p, tris, corner, uv, kind, gap, arm, **look):
    """Part of a surface, without the corners it doesn't use."""
    used, t = np.unique(tris, return_inverse=True)
    full = lambda v: np.broadcast_to(np.asarray(v, float), (len(p),))[used]
    at = g.add(p[used], t.reshape(-1, 3), corner, uv, gap=full(gap), arm=full(arm), **look)
    g.kind[g.groups] = kind
    return at


def other(g):
    """The last piece once more on his other side, with the same picture."""
    k = g.groups
    i = g.face["group"] == k
    used, t = np.unique(g.tris[i], return_inverse=True)
    c, n = g.corner[i][:, ::-1], len(g.uvs)
    g.add(g.p[used] * [-1, 1, 1], t.reshape(-1, 3)[:, ::-1], np.zeros_like(c), np.zeros((1, 2)), **{x: g.of[x][used] for x in ("gap", "reach", "arm", "hang", "stiff")},
          **{x: g.face[x][i][0] for x in ("dense", "crease", "metal", "rough")})
    g.uvs = g.uvs[:n]
    g.corner[-len(c):] = c
    if k in g.kind:
        g.kind[g.groups] = g.kind[k]


def edges(g, deep, where):
    """The open edges of what is there so far turned in, where so."""
    one = W.together(g.p)
    p, t, c, ids = W.turned_in(g.p, g.tris, g.corner, deep, some=where(g.p))
    if not len(ids):
        return
    n = len(g.tris)
    new = t[n:]
    kind = g.kind[g.groups]
    used, nt = np.unique(new, return_inverse=True)
    old = np.where(used < len(g.p), used, ids[np.maximum(used - len(g.p), 0)])
    k = g.groups
    # The same corners of the picture as the edge itself.
    at = len(g.p)
    g.add(p[used], nt.reshape(-1, 3), np.zeros_like(new), np.zeros((1, 2)), gap=np.where(used < len(g.p), g.of["gap"][old], .002), arm=g.of["arm"][old], hang=g.of["hang"][old], reach=g.of["reach"][old],
          **{x: g.face[x][0] for x in ("metal", "rough", "crease")})
    g.uvs = g.uvs[:-1]
    g.corner[-len(new):] = c[n:]
    g.kind[g.groups] = kind


def skirts(g, q, t, arm):
    """Mail and linen that hang from the belt round both legs, slit in front."""
    loop = W.rim_loop(q, t, (arm < .5) & (abs(q[:, 1] - BELT) < .003))
    turns = 48
    # As many places round, and one of them right in front.
    mid = np.array([0, (loop[:, 2].min() + loop[:, 2].max()) / 2])
    a = np.arctan2(loop[:, 0], -(loop[:, 2] - mid[1])) % (2 * np.pi)
    i = np.argsort(a)
    to = (np.pi + np.arange(turns) * 2 * np.pi / turns) % (2 * np.pi)
    loop = np.stack([np.interp(to, np.r_[a[i][-1] - 2 * np.pi, a[i], a[i][0] + 2 * np.pi], np.r_[loop[i[-1], j], loop[i, j], loop[i[0], j]]) for j in range(3)], 1)
    rows = W.hung(loop, HEM, "mail", rows=7, gap=.022, fall=.45)
    rows = widening(rows)
    # Slit up the front: the place in front is two, that draw apart below.
    f = turns // 2
    open_ = lambda y: .034 * smooth(SLIT, HEM, y) ** .8 + .0
    wide = np.concatenate([rows[:, f:f + 1], rows[:, f + 1:], rows[:, :f], rows[:, f:f + 1]], 1)      # From the slit all round to it.
    for r in wide:
        o = open_(r[0, 1]) / 2
        for k, s in ((0, 1.), (1, .55), (2, .2)):
            r[k, 0] += np.sign(r[3, 0]) * o * s
            r[-1 - k, 0] += np.sign(r[-4, 0]) * o * s
    hem = wide[-1:] * [.972, 1, .972] + [0, .003, 0]
    p, tt, c, uv = grid(np.concatenate([wide, hem]), closed=False)
    tt, c = W.facing(p, tt, c, np.array([0, .85, mid[1]]))
    k = wide.shape[1]
    hang = np.repeat(np.r_[[.35, .26, .18], np.full(len(wide) - 3, .13), .13], k)
    g.add(p, tt, c, uv, gap=np.r_[np.r_[np.full(2 * k, .012), np.full((len(wide) - 2) * k, .027)], np.full(k, .019)], reach=.11, arm=0, stiff=1., hang=hang, **MAIL)
    g.kind[g.groups] = "mail"
    # The quilted linen under it, seen below the hem and through the slit.
    inner = W.hung(loop * [.98, 1, .98], LINEN, "mail", rows=9, gap=.013, fall=.45)
    inner = widening(inner)[4:]
    # Well inside the mail as far as that goes.
    away = W.unit((inner - inner.mean(1, keepdims=True)) * [1, 0, 1])
    inner = inner - away * (.009 * smooth(LINEN, HEM, inner[..., 1]))[..., None]
    p, tt, c, uv = W.sewn(np.concatenate([inner, inner[-1:] * [.965, 1, .965] + [0, .004, 0]]))
    tt, c = W.facing(p, tt, c, np.array([0, .75, mid[1]]))
    y = p[tt].mean(1)[:, 1]
    seen = (y < HEM + .055) | ((abs(p[tt].mean(1)[:, 0]) < .045) & (p[tt].mean(1)[:, 2] < mid[1]))
    r = len(inner)
    hang = np.repeat(np.r_[np.linspace(.07, .16, r), .16], turns)
    g.add(p, tt[seen], c[seen], uv, gap=np.r_[np.full(r * turns, .016), np.full(turns, .004)], reach=.11, arm=0, stiff=1., hang=hang, dense=.75, **CLOTH)
    g.kind[g.groups] = "linen"
    rows = belt(g, (loop + rows[1] * 0) + W.unit((loop - loop.mean(0)) * [1, 0, 1]) * .002, .040)
    path, x = buckle(g, rows)
    # What hangs of the belt lies on the mail.
    lie = W.Surface(wide.reshape(-1, 3), W.sewn(wide, closed=False)[1])
    down = [x + [0, -d, 0] for d in (.03, .06, .09, .115)]
    full = np.array(path + down)
    skin = cKDTree(wide.reshape(-1, 3))
    for i in range(4, len(full)):
        near = wide.reshape(-1, 3)[skin.query(full[i], k=4)[1]]
        full[i, 2] = near[:, 2].min() - .008
    q = strip(full, np.r_[np.tile([[0, 1., 0]], (2, 1)), [[.6, .8, 0]], np.tile([[1., 0, 0]], (len(full) - 3, 1))], .030, .0035, [0, 0, -1.])
    g.rigids += 1
    g.add(*q, gap=.012, reach=.11, arm=0, hang=.35, rigid=g.rigids, **HIDE)
    g.kind[g.groups] = "belt"


def widening(rows):
    """Rows that hang, the last few never narrower than those above them."""
    rows = rows.copy()
    mid = rows.mean(1, keepdims=True) * [1, 0, 1]
    r = np.linalg.norm((rows - mid) * [1, 0, 1], axis=2)
    for i in range(len(rows) - 3, len(rows)):
        k = np.maximum(r[i - 1] / r[i], 1)
        rows[i] = mid[i] + (rows[i] - mid[i]) * np.stack([k, 0 * k + 1, k], 1)
        r[i] *= k
    return rows


def forearms(g):
    """Quilted linen from inside the sleeve to the wrist, as wide as it is painted."""
    b = W.base()
    elbow, wrist = b.joints[1], b.joints[2]
    at = np.array([-.13, -.03, .12, .30, .50, .68, .80, .875])
    out = np.array([.007, .008, .012, .014, .013, .011, .009, .008])
    rows = W.round_limb(elbow, wrist, np.r_[at, .868], np.r_[out, .001], turns=22)
    p, t, c, uv = W.sewn(rows)
    t, c = W.facing(p, t, c, np.repeat(rows.mean(1)[:-1], 22, 0)[None].repeat(2, 0).reshape(-1, 3))
    gap = np.repeat(np.r_[out * .75, .0008], 22)
    # Whole channels round it.
    uv[:, 0] *= round(np.ptp(uv[:, 0]) / g.quilt) * g.quilt / np.ptp(uv[:, 0])
    g.add(p, t, c, uv, gap=gap, arm=1, dense=.75, **CLOTH)
    g.kind[g.groups] = "linen"
    other(g)


def collar(g, on):
    """The stand of mail round the neck, open in front, with its lining showing along the top."""
    b = W.base()
    turn = np.radians(np.linspace(9, 351, 35))
    front = (1 + np.cos(turn)) / 2
    mid = np.array([0, np.median(b.p[(abs(b.p[:, 1] - 1.49) < .01) & (b.arm < .1), 2])])
    ring = lambda y: np.interp(np.degrees(turn), np.arange(73) * 5., np.r_[r := W.round_the(b.p[b.arm < .1], mid, y, 72, .010), r[0]])
    r0, r1 = np.minimum(ring(1.495), ring(1.515) + .006), ring(1.522)
    foot, top = 1.488 - .040 * front ** 2, 1.542 - .046 * front ** 1.6
    # Beside the opening it falls away.
    near = np.minimum(turn, 2 * np.pi - turn)
    top = top - .018 * smooth(np.radians(26), np.radians(9), near)
    at = lambda r, y: np.stack([mid[0] + r * np.sin(turn), np.broadcast_to(y, turn.shape), mid[1] - .012 * front - r * np.cos(turn)], 1)
    out = np.array([at(r0 + .026, foot - .010), at(r0 * .6 + r1 * .4 + .020, foot * .55 + top * .45), at(r1 + .017, top - .004), at(r1 + .016, top)])
    p, t, c, uv = grid(out, closed=False, flip=True)
    t, c = W.facing(p, t, c, np.array([mid[0], 1.51, mid[1]]))
    look = dict(gap=.014, reach=.05, arm=0, cloaked=False)
    g.add(p, t, c, uv, **look, **MAIL)
    g.kind[g.groups] = "mail"
    lining = np.array([at(r1 + .0175, top - .005), at(r1 + .0165, top + .003), at(r1 + .010, top + .003), at(r1 + .009, top - .012), at(r0 + .012, foot + .002)])
    p, t, c, uv = W.sewn(lining, closed=False, flip=True)
    t = t if (np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])[:, 1]).sum() > 0 else t[:, ::-1]
    g.add(p, t, c, uv, gap=.006, reach=.05, arm=0, cloaked=False, dense=.6, own=(.36, .30, .21), **CLOTH)
    # Its two front edges have a border of the same.
    for e in (0, -1):
        line = out[1:, e][::-1]
        q = strip(line, W.unit(np.array([1., 0, .4]) * [1 if e == 0 else -1, 1, 1]), .007, .004, [0, 0, -1.])
        g.add(*q, own=(.36, .30, .21), dense=.6, **look, **CLOTH)


# ---------------------------------------------------------------- the other pieces

KNEE = .476                                               # How high the middle of a knee is.


def leggings():
    b = W.base()
    g = W.Garment("mail_legs", "Pants", "mail")
    g.kind, g.finish = {}, lambda m: finish(g, m)
    q, t, c, uv, gap = trousers(b, "mail", swell=lambda y: .5 * smooth(.63, .58, y) * smooth(.40, .47, y))   # Slim below the knee, to go into any boot.
   
    t = t[(gap[t] > .0012).all(1)]                        # Without what is turned in, for now.
    used, t = np.unique(t, return_inverse=True)
    q, t, (gap,) = halved(q[used], t.reshape(-1, 3), 930, gap[used])
    rest = W.Garment("rest", "Pants", "mail")
    rest.add(q, t, gap=gap)
    rest = W.moved(rest, "human_m")[0]
    c = q[t].mean(1)
    m = W.unit(np.cross(q[t[:, 1]] - q[t[:, 0]], q[t[:, 2]] - q[t[:, 0]]))
    i = c[:, 0] > 0
    line = lambda y: np.interp(y, [.1, .5, .8, 1.0], [.115, .105, .10, .09])
    # One leg and half of the hips is one piece, cut along the inside of the leg.
    key = t[i] * 2 + np.where(q[t[i], 0] > line(q[t[i], 1]), 0, (m[i][:, 2] > 0)[:, None])
    corner, flat = laid(q, t[i], key, np.tile([0, 1., 0], (i.sum(), 1)), lambda x: x[:, 1] < .74, rest)
    put(g, q, t[i], corner, flat, "mail", gap=gap, arm=0, **MAIL)
    other(g)
    edges(g, .008, lambda p: (p[:, 1] < .13) | (p[:, 1] > .99))
    on = W.Surface(q, t)
    # A strap round the knee, and a cap of leather sewn to it.
    hip, foot = np.array([.108, .60, 0]), np.array([.118, .35, .005])
    at = (.60 - (KNEE - np.array([-.004, -.0035, .0125, .013]) - .006)) / .25
    rows = W.round_limb(hip, foot, at, [.007, .0125, .0125, .007], arm=False, turns=26)
    p, tt, cc, uu = W.sewn(rows)
    tt, cc = W.facing(p, tt, cc, rows.mean((0, 1)))
    g.add(p, tt, cc, uu, gap=.004, stiff=2., **HIDE)
    g.kind[g.groups] = "strap"
    other(g)
    g.of["stiff"][-len(p):] = 3
    front = b.p[(abs(b.p[:, 1] - KNEE) < .01) & (b.arm < .3) & (b.sign > 0)]
    mid = np.array([.118, KNEE - .012, front[:, 2].min()])
    turn = np.arange(20) * 2 * np.pi / 20
    rows = []
    for r, up in ((1.0, .0045), (1.0, .0085), (.86, .0115), (.60, .0165), (.28, .0195)):
        x, y = .043 * r * np.cos(turn), .050 * r * np.sin(turn)
        # It is bent round the knee.
        rows.append(np.stack([mid[0] + x, mid[1] + y, mid[2] + 5.2 * x ** 2 + 2.6 * y ** 2 - up - .009], 1))
    p, tt, cc, uu = W.sewn(np.array(rows))
    n = len(p)
    p = np.r_[p, p[-20:].mean(0)[None] - [0, 0, .0006]]
    fan = np.stack([np.arange(20) + n - 20, (np.arange(20) + 1) % 20 + n - 20, np.full(20, n)], 1)
    tt = np.r_[tt, fan]
    out = np.cross(p[tt[:, 1]] - p[tt[:, 0]], p[tt[:, 2]] - p[tt[:, 0]])
    tt = tt if out[:, 2].sum() < 0 else tt[:, ::-1]
    fix = np.cross(p[tt[-20:, 1]] - p[tt[-20:, 0]], p[tt[-20:, 2]] - p[tt[-20:, 0]])[:, 2].sum() > 0
    if fix:
        tt[-20:] = tt[-20:, ::-1]
    g.rigids += 1
    g.add(p, tt, tt, (p[:, :2] - mid[:2]), gap=.009, rigid=g.rigids, stiff=2., dense=1.2, rough=.6, crease=50)
    g.kind[g.groups] = "cap"
    g.middle = mid
    other(g)
    g.rigids += 1
    g.of["rigid"][-len(p):] = g.rigids
    g.of["stiff"][-len(p):] = 3
    g.mend = lambda body, v, w: (ankles(g, v), w)
    return g


def ankles(g, v):
    """The ends of the legs evened out: a Frosk's heel is where others have a calf."""
    one = W.together(g.p)
    low = np.zeros(one.max() + 1)
    low[one] = smooth(.24, .15, g.p[:, 1])
    q = np.zeros((len(low), 3))
    q[one] = v
    near = W.links(g.tris, len(v), one)
    for _ in range(14):
        q = q + (near @ q - q) * (.5 * low)[:, None]
    for s in (-1, 1):
        end = np.zeros(len(low), bool)
        end[one[(g.p[:, 1] < .1125) & (np.sign(g.p[:, 0]) == s)]] = True
        rise = np.median(q[end, 1]) - q[end, 1]
        q[end, 1] += rise
    v = q[one]
    # The caps lie on the knees, whatever knees they are.
    cloth = W.Surface(v, g.tris[np.isin(g.face["group"], [k for k, n in g.kind.items() if n == "mail"])], size=.003)
    for r in np.unique(g.of["rigid"][g.of["rigid"] > 0]):
        i = np.nonzero(g.of["rigid"] == r)[0]
        far, way = cloth.out(v[i[:20]])                                  # Its rim.
        v[i] -= W.unit(way.mean(0)) * (np.percentile(far, 35) - .001)
    return v


def boots():
    b = W.base()
    g = W.Garment("mail_boots", "Boots", "mail", who=W.SHOD)
    g.kind, g.finish = {}, lambda m: finish(g, m)
    g.mine = lambda view, s, x, y: (y < .245) & (s.lab[..., 2] > 9)
    rows, gaps, ys = boot(b, "mail", .304)
    for x in pair(g, rows, gaps, rough=.7):
        pass
    # A strip of mail down the front, from under the cuff to the toes.
    lines = []
    for r, y in zip(rows, ys):
        if y > .262 or y < .045:
            continue
        n = len(r)
        i = int(np.argmin(r[:, 2]))
        near = np.array([r[(i + k) % n] for k in range(-7, 8)])
        d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(near, axis=0), axis=1))]
        d -= d[7]
        half = .0155 + .004 * smooth(.10, .05, y)
        lines.append(np.stack([np.interp(np.linspace(-half, half, 5), d, near[:, j]) for j in range(3)], 1))
    lines = np.array(lines)
    p, tt, cc, uu = W.sewn(lines, closed=False)
    n = W.normals(p, tt)
    n = n if n[:, 2].sum() < 0 else -n
    top = p.reshape(lines.shape) + n.reshape(lines.shape) * .006
    base = p.reshape(lines.shape) + n.reshape(lines.shape) * .0002
    ring = np.concatenate([base[:, :1], top, base[:, -1:]], 1)
    p, tt, cc, uu = W.sewn(np.concatenate([ring, ring[-1:] * [1, 1, 1] - n.reshape(lines.shape)[-1:, [0, 0, 1, 2, 3, 4, 4]] * .004]), closed=False)
    tt, cc = W.facing(p, tt, cc, p.mean(0) + [0, 0, .05])
    uu = uu / .72                                         # Finer rings than elsewhere.
    uu[:, 0] -= uu[:, 0].mean()
    g.add(p, tt, cc, uu, gap=.012, arm=0, **{**MAIL, "crease": 70.})
    g.kind[g.groups] = "mail"
    other(g)
    # The top is turned down to a cuff.
    cuff = []
    hi, lo = rows[1], np.array([[np.interp(.243, ys[::-1], rows[::-1, k, j]) for j in range(3)] for k in range(rows.shape[1])])
    mid = hi.mean(0) * [1, 0, 1]
    away = W.unit((hi - mid) * [1, 0, 1])
    for u, o, y in ((0, -.004, -.004), (0, -.002, .012), (0, .006, .013), (.10, .012, 0), (1, .016, 0), (1, .003, 0)):
        cuff.append(hi * (1 - u) + lo * u + away * o + [0, y, 0])
    p, tt, cc, uu = W.sewn(np.array(cuff))
    tt, cc = W.facing(p, tt, cc, p.mean(0))
    g.add(p, tt, cc, uu, gap=np.repeat([.001, .003, .009, .013, .017, .006], rows.shape[1]), arm=0, **HIDE)
    g.kind[g.groups] = "strap"
    other(g)
    return g


def gloves():
    b = W.base()
    g = W.Garment("mail_gloves", "Gloves", "mail")
    g.kind, g.finish = {}, lambda m: finish(g, m)
    g.hand = Hands(g, thick=.0026, rough=.8)
    g.kind[g.groups] = "hand"
    wrist, elbow = b.joints[2], b.joints[1]
    at = np.array([-.10, -.05, .03, .14, .30, .42, .485, .490, .42])
    out = np.array([.0040, .0065, .0080, .0100, .0165, .0205, .0225, .0195, .0130])
    rows = W.round_limb(wrist, elbow, at, out, read=(.03, 1), turns=16)
    p, t, c, uv = W.sewn(rows)
    mid = np.repeat(rows.mean(1)[:-1], rows.shape[1], 0)[None].repeat(2, 0).reshape(-1, 3)
    outer = np.arange(len(t)) % ((len(rows) - 1) * rows.shape[1]) < 5 * rows.shape[1]
    f = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    if ((f * (p[t].mean(1) - mid)).sum(1) * outer).sum() < 0:
        t, c = t[:, ::-1], c[:, ::-1]
    g.add(p, t, c, uv, gap=np.repeat(out * .85, rows.shape[1]), arm=1, **{**HIDE, "crease": 75.})
    g.kind[g.groups] = "strap"
    other(g)
    return g


# ---------------------------------------------------------------- the coif

@lru_cache(None)
def heads():
    return dict(np.load(Path(__file__).with_name("wear_heads.npz")))


@lru_cache(None)
def mailed():
    g = hauberk().done()
    g.g_high = g.p[:, 1]
    return g


def on_head(body, at, off, foot=None, beard=.55):
    """Where cloth lies on somebody's head (wear_heads.py). at: turn and level of every corner, off: how far off the hull.
    foot: turns and places of a ring round the neck that it falls to."""
    H, k = heads(), W.stand(body)[3]
    p = H[body].astype(float)
    if foot is not None:
        # From the back of the head and the cheeks it falls straight to that, and not in to the neck.
        turn = np.arange(p.shape[1]) / (p.shape[1] - 1)
        end = np.stack([np.interp(turn, np.r_[foot[0][-1] - 1, foot[0], foot[0][0] + 1], np.r_[foot[1][-1:, j], foot[1][:, j], foot[1][:1, j]]) for j in range(3)], 1)
        level = np.linspace(0, 3, len(p))
        high = int(np.argmin(abs(level - 1.75)))
        for i in range(int(np.ceil(.55 / 3 * (len(p) - 1))), high):
            c = p[i].mean(0)
            u = np.clip((p[i, 0, 1] - end[:, 1]) / (p[high, 0, 1] - end[:, 1]), 0, 1)
            line = end * (1 - u)[:, None] + p[high] * u[:, None]
            r, to = np.linalg.norm((p[i] - c) * [1, 0, 1], axis=1), np.linalg.norm((line - c) * [1, 0, 1], axis=1)
            sag = .010 * k * np.sin(np.pi * u) + .003 * k
            grow = np.maximum(r, to - sag) / r
            side = smooth(.17, .27, abs(turn - .5)) if level[i] > .98 else 1.
            grow = 1 + (grow - 1) * side
            p[i, :, 0], p[i, :, 2] = c[0] + (p[i, :, 0] - c[0]) * grow, c[2] + (p[i, :, 2] - c[2]) * grow
    way = np.cross(np.gradient(p, axis=1), np.gradient(p, axis=0))
    way[:, [0, -1]] = way[:, [0]] + way[:, [-1]]
    way[-1] = [0, 1, 0]
    mid = p.mean(1, keepdims=True)
    mid[p[:, 0, 1] > mid[len(p) // 3 * 2, 0, 1]] = mid[len(p) // 3 * 2]
    way = W.unit(way * np.sign((way * (p - mid)).sum(-1, keepdims=True)))
    where = [at[:, 1] / 3 * (p.shape[0] - 1), (at[:, 0] % 1.) * (p.shape[1] - 1)]
    of = lambda a: ndimage.map_coordinates(a.astype(float), where, order=1, mode="nearest")
    q = np.stack([of(p[..., i]) for i in range(3)], 1)
    n = W.unit(np.stack([of(way[..., i]) for i in range(3)], 1))
    room = beard * of(H[body + "_beard"]) * smooth(.06, .16, abs(at[:, 0] % 1. - .5))      # A beard itself hangs out in front.
    return q + n * (off * (.45 + .55 * k) + room)[:, None]


def coif():
    b = W.base()
    g = W.Garment("mail_coif", "Head", "mail", who=W.CROWNED)
    g.kind, g.finish = {}, lambda m: finish(g, m)
    # It has to lie over the hauberk, mantle, collar and all.
    q, t, _, _ = upper()
    cape = laid_on(mantle(q, t, .160, 1.345, 1.392, 7), q, t, .010)
    under = [(q, t), W.sewn(cape)[:2]]
    p = np.concatenate([x for x, _ in under])
    tt = np.r_[under[0][1], under[1][1] + len(q)]
    turns = 48
    rows = laid_on(mantle(p, tt, .176, 1.312, 1.358, 6, foot=.074), p, tt, .009)
    drape(g, np.concatenate([rows, rows[-1:] * [.985, 1, .985] + [0, -.004, 0]]))
    # Up round the collar's outside, and over the head.
    first = rows[0]
    a = np.arctan2(first[:, 0], first[:, 2]) % (2 * np.pi) / (2 * np.pi)              # As wear_heads.py has it.
    a[0] = 1.
    turn = 1 - np.arange(turns) / turns
    levels = np.r_[.95, 1.12, 1.30, 1.50, 1.70, 1.88, 2.05, 2.18, 2.30, 2.42, 2.54, 2.65, 2.75, 2.84, 2.92, 2.97]
    front = (1 - np.cos(turn * 2 * np.pi)) / 2
    foot, top = 1.488 - .040 * front ** 2, 1.542 - .046 * front ** 1.6
    mid = np.array([0, np.median(b.p[(abs(b.p[:, 1] - 1.49) < .01) & (b.arm < .1), 2])])
    ring = W.round_the(b.p[b.arm < .1], mid, 1.522, 72, .010)
    way = np.stack([np.sin(turn * 2 * np.pi), 0 * turn, np.cos(turn * 2 * np.pi)], 1)
    r1 = np.interp((turn * 2 * np.pi - np.pi) % (2 * np.pi), np.arange(73) * np.pi / 36, np.r_[ring, ring[0]])
    at = lambda r, y: np.stack([way[:, 0] * r, np.broadcast_to(y, r.shape), mid[1] - .012 * front + way[:, 2] * r], 1)
    neck = [at(r1 + .036, foot * .5 + top * .5), at(r1 + .027, top + .006)]
    lift = np.array([0, .037, -.007])                                   # From where he is drawn to where he stands.
    skull = [on_head("human_m", np.c_[turn, np.full(turns, s)], np.full(turns, .006)) - lift for s in levels]
    all_ = np.array([first, *neck, *skull])
    level = np.r_[-1, -.6, -.2, levels]
    tl = np.stack([np.broadcast_to(turn, (len(all_), turns)), np.broadcast_to(level[:, None], (len(all_), turns))], -1)
    # The crown closes on one place.
    crown = on_head("human_m", np.array([[0., 3.]]), np.array([.006]))[0] - lift
    g.head = []
    # Fewer columns the smaller it gets, a few rows at a time.
    cuts = [0, 3, 6, 9, 12, 14, 16, len(all_) - 1]
    H = heads()["human_m_marks"]
    y0, y1 = H[1] - .006 - lift[1], H[3] + .72 * (H[3] - H[2]) - lift[1]
    open_ = lambda x: np.where(x[:, 2] < -.02, (abs(x[:, 0]) / .064) ** 2.3 + (abs(x[:, 1] - (y0 + y1) / 2) / ((y1 - y0) / 2)) ** 2.3 - 1, 1.)
    for i, j in zip(cuts, cuts[1:]):
        p, tt, cc, uv = grid(all_[i:j + 1])
        tt, cc = W.facing(p, tt, cc, all_[i:j + 1].mean((0, 1)))
        f = tl[i:j + 1].reshape(-1, 2)
        # The two ends of the last column are one place, but not one turn.
        if j == len(all_) - 1:
            n = len(p)
            wide = np.ptp(uv[:, 0])
            p, f = np.r_[p, crown[None]], np.r_[f, [[0, 3.]]]
            last = np.arange(n - turns, n)
            nxt = np.roll(last, -1)
            flat = len(uv)
            uv = np.r_[uv, uv[flat - turns - 1:flat - 1] + [wide / turns / 2, uv[:, 1].min() - uv[0, 1] - .010]]
            tip = np.stack([last, nxt, np.full(turns, n)], 1)
            tc = np.stack([np.arange(flat - turns - 1, flat - 1), np.arange(flat - turns, flat), np.arange(flat, flat + turns)], 1)
            if np.cross(p[tip[0, 1]] - p[tip[0, 0]], p[tip[0, 2]] - p[tip[0, 0]])[1] < 0:
                tip, tc = tip[:, ::-1], tc[:, ::-1]
            tt, cc = np.r_[tt, tip], np.r_[cc, tc]
        o = open_(p) if i else np.ones(len(p))
        if (o < 0).any():
            # Cut in turn and level, which is what every other head is worked out from.
            p, tt, cc, uv, _, (f,) = W.clipped(p, tt, cc, uv, o, (f,))
        g.add(p, tt, cc, uv, gap=-9, arm=0, reach=.05, **MAIL)
        g.kind[g.groups] = "mail"
        g.head.append((len(g.p) - len(p), f, np.full(len(p), .006)))
    edge = np.concatenate([g.p[x:x + len(f)] for x, f, _ in g.head]), np.concatenate([f for _, f, _ in g.head])
    lips(g, *edge, open_, lift)
    g.mend = lambda body, v, w: headed(g, body, v, w, level)
    g.cloaked = lambda body, v, way, cuts=("cloak_short", "cloak_long", "cloak_tails"): under_cloak(g, body, v, cuts)
    g.light = lambda v, n: neck_out(g, v, n)
    # The neck, which goes far up into the head on some, is all under it.
    g.hide = lambda body, c, v: (c[:, 1] > neck_of(g, v)) & (np.hypot(c[:, 0], c[:, 2] - W.stand(body)[4]["Head"][2]) < .16 * W.stand(body)[3])
    return g


def neck_of(g, v):
    """How high the coif begins to go round the neck."""
    at, f, _ = g.head[0]
    return np.median(v[at + np.nonzero(f[:, 1] < -.9)[0], 1])


def lips(g, p, f, open_, lift):
    """The edge round the face, bound in cloth."""
    ring = np.nonzero(abs(open_(p)) < 2e-2)[0]
    _, i = np.unique(np.round(p[ring], 5), axis=0, return_index=True)
    ring = ring[i]
    c = np.array([.5, 1.62])
    d = (f[ring] - c) * [1, .22]
    ring = ring[np.argsort(np.arctan2(d[:, 1], d[:, 0]))]
    a = f[ring]
    # As many places all round.
    u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.r_[p[ring], p[ring[:1]]], axis=0), axis=1))]
    to = np.linspace(0, u[-1], 40, endpoint=False)
    a = np.stack([np.interp(to, u, np.r_[a[:, k], a[:1, k]]) for k in range(2)], 1)
    rows = [(1.09, .0068), (1.085, .0088), (.99, .0090), (.965, .0050), (1.0, .0004)]
    at = np.array([c + (a - c) * s for s, _ in rows])
    off = np.repeat([o for _, o in rows], 40)
    q = on_head("human_m", at.reshape(-1, 2), off) - lift
    q, t, cc, uv = W.sewn(q.reshape(len(rows), 40, 3))
    n = np.cross(q[t[:, 1]] - q[t[:, 0]], q[t[:, 2]] - q[t[:, 0]])
    if n[(q[t].mean(1)[:, 1] < 1.57) & (np.arange(len(t)) % 160 < 80)][:, 2].sum() > 0:
        t, cc = t[:, ::-1], cc[:, ::-1]
    g.add(q, t, cc, uv, gap=-9, arm=0, own=(.30, .235, .165), dense=.7, **CLOTH)
    g.head.append((len(g.p) - len(q), at.reshape(-1, 2), off))


def headed(g, body, v, w, level):
    """What is on the head goes where this body has one, and with it. The neck goes over from the shoulders to that."""
    v, w, k = W.moved(g, body)[0], w.copy(), W.stand(body)[3]
    one, near = g.one, W.links(g.tris, len(v), g.one)
    # Over the hauberk as this body has it, or over a painted tunic.
    m = mailed()
    own = np.isin(m.face["group"], [k_ for k_, n in m.kind.items() if n == "mail"]) & (m.g_high[m.tris].min(1) > 1.2)
    hv = calm(m, body, W.fitted(m, body)[0])
    below = [W.sprinkle(hv, m.tris[own], size=.004)[0]] + [W.under(body)[0][x].q for x in ("skin", "tunic") if x in W.under(body)[0]]
    below[1] = below[1][below[1][:, 1] < neck_of(g, v)]                   # The skin above that isn't drawn.
    below[2:] = [c[c[:, 1] < neck_of(g, v) + .03 * k] for c in below[2:]]
    if (W.OUT / "fine_shirt" / (body + ".glb")).exists():               # And over the collar of a fine shirt, if that is made already.
        q, tq, _ = surfaces(W.OUT / "fine_shirt" / (body + ".glb"))[0]
        high = q[tq].mean(1)[:, 1] > np.percentile(v[:, 1], 5) - .05
        below.append(W.sprinkle(q, tq[high], size=.004)[0])
    below = np.concatenate(below)
    q = np.zeros((one.max() + 1, 3))
    q[one] = v
    low = np.zeros(len(q), bool)
    low[one] = True
    for at, f, _ in g.head:
        low[one[at:at + len(f)][f[:, 1] > .9]] = False
    q = raised(q, low, below, near, k)
    v = q[one]
    here = W.NAMES.index("Head")
    at, f, _ = g.head[0]
    ring = np.nonzero(abs(f[:, 1] + .2) < .01)[0]
    ring = ring[np.argsort(f[ring, 0])]
    foot = f[ring, 0], v[at + ring]
    for at, f, off in g.head:
        i = slice(at, at + len(f))
        up = f[:, 1]
        put_ = on_head(body, np.c_[f[:, 0], np.clip(up, 0, 3)], off, foot)
        share = smooth(.55, .95, up)[:, None]
        v[i] = v[i] * (1 - share) + put_ * share
        hold = np.zeros(w.shape[1])
        hold[here] = 1
        s = smooth(.6, 1.35, up)[:, None] * .8 + .2 * share
        w[i] = w[i] * (1 - s) + hold * s
    # Where the neck becomes the head it is evened out, and clear of a broad back.
    level = np.full(len(q), -1.)
    for at, f, off in g.head[:-1]:
        level[one[at:at + len(f)]] = f[:, 1]
    q[one] = v
    band = (level > -.7) & (level < 1.75)
    rim = np.zeros(len(q), bool)
    rim[one[W.rims(g.tris[g.face["own"] == 0], one)].ravel()] = True
    much = (smooth(-.7, .1, level) * smooth(1.75, 1.35, level) * band * ~rim)[:, None]
    for _ in range(5):
        q = q + (near @ q - q) * .5 * much
    q = raised(q, much[:, 0] ** .5, below, near, k)
    return q[one], w


def neck_out(g, v, n):
    """Round the neck a coif faces straight out, and its foot a little up, so that it goes in and down behind a collar."""
    level = np.full(len(v), 3.)
    for at, f, _ in g.head[:-1]:
        level[at:at + len(f)] = f[:, 1]
    round_ = (level > -.7) & (level < 1.6)
    mid = v[round_].mean(0)
    way = W.unit((v - mid) * [1, 0, 1])
    way = W.unit(way + np.array([0, 1., 0]) * (.15 + .75 * (level < .3))[:, None])
    c = g.tris.ravel()
    return np.where(round_[c][:, None], way[c], n.reshape(-1, 3)).reshape(n.shape)


def middle(q, k):
    """A place between the shoulders from which all of a coif is seen from inside."""
    return np.array([0, np.percentile(q[:, 1], 30) - .07 * k, np.median(q[:, 2])])


def under_cloak(g, body, v, cuts):
    """How far a coif draws in for a cloak's collar to go round it, and what of it is too far out for that. What the open front of
    a cloak lets one see stays as it is."""
    k, one = W.stand(body)[3], g.one
    q = np.zeros((one.max() + 1, 3))
    q[one] = v
    mid, need, there = middle(q, k), np.zeros(len(q)), np.ones(len(q), bool)
    d = q - mid
    rd = np.linalg.norm(d, axis=1)
    d = d / rd[:, None]
    for cut in cuts:
        p, t, _ = surfaces(A / ("%s_%s.glb" % (body, cut)))[0]
        c = W.sprinkle(p, t, size=.004)[0] - mid
        r = np.linalg.norm(c, axis=1)
        tree = cKDTree(c / r[:, None])
        got = np.zeros(len(q), bool)
        for i in np.nonzero(rd < r.max() + .05 * k)[0]:
            j = tree.query_ball_point(d[i], .05)
            if len(j) > 4:
                need[i] = max(need[i], rd[i] - np.percentile(r[j], 4) + .005 * k)
                got[i] = True
        there &= got
    near = W.links(g.tris, len(v), one)
    # The head is beyond a collar and nothing of it is in one.
    level = np.full(len(q), 3.)
    level[one[:g.head[0][0]]] = -1
    for at, f, _ in g.head:
        level[one[at:at + len(f)]] = f[:, 1]
    need *= smooth(1., .3, level)
    # What falls from the head to the shoulders lies close to the head instead.
    snug = np.zeros(len(q))
    for at, f, off in g.head[:-1]:
        i = one[at:at + len(f)]
        close = on_head(body, np.c_[f[:, 0], np.clip(f[:, 1], .95, 3)], off)
        r = lambda a: np.hypot(a[:, 0], a[:, 2] - W.stand(body)[4]["Head"][2])
        snug[i] = np.maximum(r(q[i]) - r(close), 0) * smooth(1.8, 1.5, f[:, 1])
    need = np.where(abs(level + .2) < .05, np.maximum(need, .05 * k), need)
    low = there & (level < .35)
    for _ in range(3):
        low = (near @ low.astype(float) > 0) & (level < .35)
    out = low.astype(float)
    for _ in range(3):
        need = np.maximum(need, near @ need) * smooth(1., .3, level)
    need = np.where(level > -.25, np.maximum(need, snug), need)
    need = np.minimum(need, .5 * np.hypot(q[:, 0], q[:, 2] - W.stand(body)[4]["Head"][2]))
    return (np.minimum(need, .088 * k) / (W.DEEP * k))[one], (out > 0)[one]


def cloaked_mail(g, body, v, way, cuts=("cloak_short", "cloak_long", "cloak_tails")):
    """As W.drawn_in(), but the mouths of the sleeves stay open, and the pits of the arms aren't drawn."""
    into, lost = W.drawn_in(g, body, v, way, cuts)
    arm = g.of["arm"] > .6
    into = into * np.where(arm, .55 + .45 * smooth(1.16, 1.24, g.p[:, 1]), 1)
    pit = np.zeros(g.one.max() + 1)
    np.maximum.at(pit, g.one, (g.of["gap"] == .003).astype(float))
    near = W.links(g.tris, len(v), g.one)
    pit = np.maximum(pit, near @ pit > .3)
    return into, lost | (pit[g.one] > 0)


def raised(q, some, below, near, k):
    """Cloth lifted off all that is under it, straight out from a place between the shoulders. q: places. some: which of them, or how much.
    below: a cloud of what is under it. near: W.links()."""
    mid = middle(q, k)
    c, d = below - mid, q - mid
    rc, rd = np.linalg.norm(c, axis=1), np.linalg.norm(d, axis=1)
    c, d = c / rc[:, None], d / rd[:, None]
    ok = rc < rd.max() * 1.2
    tree, rc = cKDTree(c[ok]), rc[ok]
    need = np.zeros(len(q))
    for i in np.nonzero(some)[0]:
        j = tree.query_ball_point(d[i], .055)
        if j:
            need[i] = max(np.percentile(rc[j], 96) + .008 * k - rd[i], 0)
    top = need
    for _ in range(4):
        need = np.maximum(top, near @ need)
    return q + d * (np.minimum(need, .06 * k) * some)[:, None]


# ---------------------------------------------------------------- the picture

WIRE, DARK = np.array([158., 157, 153]), np.array([33., 32, 32])


def wires(u, v):
    """The mail at a place of the layout, in metres: how light it is, 0 to 1, and how high, 0 to 1."""
    x, y = u / COL, v / ROW
    wave = lambda y: .30 * (np.sin(2 * np.pi * y) + .13 * np.sin(6 * np.pi * y)) / .90
    lean = lambda y: .30 * 2 * np.pi * (np.cos(2 * np.pi * y) + .39 * np.cos(6 * np.pi * y)) / .90 * COL / ROW
    d = x - wave(y)
    d = abs(d - np.round(d)) / np.sqrt(1 + (.75 * lean(y)) ** 2)
    top = np.clip(1 - (d / .20) ** 2, 0, 1)
    # The rings behind, that lean the other way and hold these together.
    e = x - .5 + wave(y)
    e = abs(e - np.round(e)) / np.sqrt(1 + (.75 * lean(y)) ** 2)
    under = np.clip(1 - (e / .17) ** 2, 0, 1)
    shade = .80 + .20 * np.sin(2 * np.pi * y + .6)                       # Lighter where the wire turns up to the light.
    light = np.maximum(top ** .6 * shade, under ** .7 * .34)
    return light, np.maximum(top ** .5, under ** .5 * .45)


def cloudy(p, seed, size, rounds=5):
    """Something uneven, -1 to 1 or so, by place."""
    r = np.random.default_rng(seed)
    out = 0
    for _ in range(rounds):
        k = r.normal(size=3)
        k = k / np.linalg.norm(k) * 2 * np.pi / (size * r.uniform(.7, 1.4))
        bend = r.normal(size=3) * 2.5 / size
        out = out + np.sin(p @ k + r.uniform(0, 6) + 1.3 * np.sin(p @ bend + r.uniform(0, 6)))
    return out / rounds ** .5 / .9


def flat_places(g, m):
    """Where on the layout each dot is, in metres, also a little beyond the edge of every piece: there the pattern simply goes on."""
    t = len(g.tris)
    e = np.concatenate([g.corner[:, [0, 1]], g.corner[:, [1, 2]]])
    _, piece = sparse.csgraph.connected_components(sparse.coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (len(g.uvs),) * 2), directed=False)
    of = piece[g.corner[:, 0]]
    at = g.uv.reshape(-1, 2) * [1, -1] + [0, 1]
    pm.SIZE = g.size
    v = np.c_[np.repeat(of, 3), np.ones(3 * t)]
    s = pm.spread(at, np.arange(3 * t).reshape(-1, 3), v)
    on = s[..., -1] > .5
    label = np.where(on, np.round(s[..., 0]), -1).astype(int)
    far, near = ndimage.distance_transform_edt(~on, return_indices=True)
    label = label[near[0], near[1]]
    y, x = np.mgrid[:g.size, :g.size]
    here = np.stack([(x + .5) / g.size, (y + .5) / g.size, np.ones_like(x)], -1)
    out = np.zeros((g.size, g.size, 2))
    for k in np.unique(of):
        i = np.repeat(of == k, 3)
        a, *_ = np.linalg.lstsq(np.c_[at[i], np.ones(i.sum())], g.uvs[g.corner.reshape(-1)[i]], rcond=None)
        j = label == k
        out[j] = here[j] @ a
    return out, far < 7


def rim_far(g, m, groups):
    """How far every dot is from the nearest open edge of some pieces, in metres."""
    i = np.isin(g.face["group"], groups)
    one = W.together(g.p, 4)
    e = W.rims(g.tris[i], one)
    if not len(e):
        return np.full((g.size, g.size), 9.)
    line = np.concatenate([g.p[e[:, 0]] * (1 - s) + g.p[e[:, 1]] * s for s in np.linspace(0, 1, 6)])
    return cKDTree(line).query(m["place"].reshape(-1, 3), workers=-1)[0].reshape(g.size, g.size)


def finish(g, m):
    """All of it is painted here: nothing of the sheet is used but its colours, which have to be the same from every side."""
    of = lambda kind: [k for k, n in g.kind.items() if n == kind]
    flat, wide = flat_places(g, m)
    where = {k: np.isin(m["group"], of(k)) for k in set(g.kind.values())}
    p = m["place"]
    m["raise"][:] = 0
    fold = cloudy(p, 3, .16) * .5 + cloudy(p, 4, .06) * .3
    if "mail" in where:
        i = where["mail"]
        light, high = wires(flat[..., 0], flat[..., 1])
        # Rings that are a little darker or lighter than those beside them, for the hand that made them.
        ring = np.sin(np.floor(flat[..., 0] / COL + .5) * 12.9898 + np.floor(flat[..., 1] / ROW) * 78.233) * 43758.5453
        light = light * (.92 + .16 * (ring - np.floor(ring)))
        shade = (1 + .13 * fold) * g.shade(p) if hasattr(g, "shade") else 1 + .13 * fold
        shade = shade * (1 - .35 * smooth(.007, .001, rim_far(g, m, of("mail"))))
        rust = np.clip(cloudy(p, 9, .09) - .55, 0, 1)[..., None] * [.05, 0, -.06]
        c = (DARK + (WIRE - DARK) * light[..., None]) * shade[..., None] * (1 + rust)
        m["colour"][i], m["high"][i] = c[i], (high * 1.7)[i]
        m["metal"][i] = (.15 + .45 * light)[i]
    if "linen" in where:
        i = where["linen"]
        # Quilted in channels along it.
        u = flat[..., 0] / g.quilt - np.floor(flat[..., 0] / g.quilt)
        seam = np.minimum(u, 1 - u) * g.quilt
        c = np.array([190., 171, 133]) * (1 + .055 * fold + .03 * cloudy(p, 6, .02))[..., None]
        c = c * (1 - .42 * smooth(.0022, .0006, seam) - .12 * smooth(.010, .001, seam))[..., None]
        c = c * (1 - .40 * smooth(.006, .001, rim_far(g, m, of("linen"))))[..., None]
        m["colour"][i], m["high"][i] = c[i], (np.sin(np.pi * u) ** .5 * 3.)[i]
    if "belt" in where:
        i = where["belt"]
        m["colour"][i] = leather(p, rim_far(g, m, of("belt")))[i]
    if g.slot == "Boots":
        # Painted leather where it is seen, and more of the same where it isn't.
        i = ~(where["mail"] | where["strap"])
        seen = cv2.GaussianBlur((m["seen"] | ~i).astype(np.float32), (0, 0), 6)
        tone = np.median(m["colour"][i & m["seen"] & m["on"]], 0)
        sure = smooth(.75, 1., seen)[..., None]
        m["colour"][i] = (m["colour"] * sure + leather(p, 9 + 0 * p[..., 0], tone) * (1 - sure))[i]
        m["raise"][i] = 1
    if "strap" in where:
        i = where["strap"]
        far = rim_far(g, m, of("strap"))
        c = leather(p, far)
        # Sewn along its edge.
        dash = (np.sin(2 * np.pi * flat[..., 0] / .0075) > -.25) * smooth(.0016, .0006, abs(far - .0072))
        c = c * (1 - .5 * dash)[..., None]
        m["colour"][i], m["high"][i] = c[i], (-1.6 * dash)[i]
    if "cap" in where:
        i = where["cap"]
        d = np.hypot(flat[..., 0] / .043, flat[..., 1] / .050)
        c = leather(p, 9 + 0 * d) * (1.12 - .30 * smooth(.2, 1., d) - .35 * smooth(.93, 1., d))[..., None]
        turn = np.arctan2(flat[..., 1], flat[..., 0])
        dash = (np.sin(turn * 26) > -.2) * smooth(.035, .015, abs(d - .86))
        m["colour"][i], m["high"][i] = (c * (1 - .5 * dash)[..., None])[i], (-1.6 * dash)[i]
    if "hand" in where:
        i = where["hand"]
        c = leather(p, 9 + 0 * p[..., 0])
        y, x = np.mgrid[:g.size, :g.size]
        # The backs (they lie where wear_hand.py says palm), on the picture that serves every hand: how far across and along they are (wear_hand.py).
        a = ((x + .5) / g.size - ROOM["palm"][0]) / .485 * (ACROSS[1] - ACROSS[0]) + ACROSS[0]
        b = (1 - (y + .5) / g.size - ROOM["palm"][1]) / .485 * (ALONG[1] - ALONG[0]) + ALONG[0]
        long, wide_ = frame("human_m", "R")[5:]
        u, v = a * wide_ / .72, b * long / .72
        light, high = wires(u, v)
        # A flap of mail from the cuff to the knuckles, ending in whole rings.
        side = np.minimum(a + .02, 1.0 - a) * wide_ - .0016 * np.sin(2 * np.pi * v / ROW)
        end = (1.02 - b) * long - .0016 * np.sin(2 * np.pi * u / COL)
        flap = np.minimum(side, end)
        back = (y < g.size * (1 - ROOM["palm"][1])) & (x < g.size * .5)
        on = smooth(0, .0008, flap) * back
        steel = (DARK + (WIRE - DARK) * light[..., None]) * (1 - .3 * smooth(.004, 0, flap))[..., None]
        c = c * (1 - .45 * smooth(-.004, 0, flap) * back)[..., None]
        c = c * (1 - on[..., None]) + steel * on[..., None]
        m["colour"][i], m["high"][i] = c[i], (high * 1.6 * on + 2.2 * on)[i]
        m["metal"][i], m["rough"][i] = ((.15 + .45 * light) * on)[i], (.8 - .18 * on)[i]
    m["on"] |= wide


def leather(p, edge, tone=(106., 72, 50)):
    c = np.array(tone) * (1 + .10 * cloudy(p, 21, .05) + .06 * cloudy(p, 22, .013))[..., None]
    return c * (1 - .45 * smooth(.004, .0008, edge))[..., None]


W.Garment.quilt = .036

GARMENTS = [hauberk, leggings, gloves, boots, coif]
