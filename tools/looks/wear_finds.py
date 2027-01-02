"""The four finds (docs/equipment.md, "Four things to keep for life"): the Knuckle gloves, the Bishop's pin and Hanna's wraps.
Nell's coat is a cloak and is made by wear_seal.py.

There is no painting of them: shape and picture are both made here. Every piece brings a few numbers of its own for each corner
(put()), and the picture is drawn from those (drawn()): what it is made of, how far along it a dot is, how far across.
Fur is real tufts, a triangle each, all with one of a few small pictures: they give the outline its shag, and cost little.
"""
import json
import struct
from functools import lru_cache

import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree

import wear as W
from face_glb import surfaces
from lib import A, pm
from under_fit import smooth
from wear_hand import ACROSS, ALONG, Hands, frame, own
from wear_head import placed

HAND, FUR, TUFT, CLAW, HIDE, THONG, SILVER, CORD = range(8)
FINGERS = ("Index", "Middle", "Ring", "Little")


# ---------------------------------------------------------------- for all of them

def put(g, kind, p, t, c, uv, marks, **look):
    """Garment.add, with what the picture needs: marks is two numbers for each corner of the flat layout, along and across."""
    if not hasattr(g, "marks"):
        g.marks = np.zeros((len(g.uvs), 3))
    g.marks = np.r_[g.marks, np.c_[np.asarray(marks, float), np.full(len(uv), float(kind))]]
    return g.add(p, t, c, uv, **look)


def drawn(g):
    """The marks as a picture: along, across, and the kind of thing each dot is."""
    m = g.marks[g.corner].reshape(-1, 3)
    got = pm.spread(g.uv.reshape(-1, 2) * [1, -1] + [0, 1], np.arange(len(m)).reshape(-1, 3), np.c_[m, np.ones(len(m))])
    on = got[..., -1] > 0
    near = ndimage.distance_transform_edt(~on, return_distances=False, return_indices=True)
    got = got[near[0], near[1]]
    return got[..., 0], got[..., 1], np.round(got[..., 2]).astype(int)


def rough(size, wide, tall, seed):
    """Even noise, -1 to 1, drawn out sideways or up and down, in dots."""
    a = ndimage.gaussian_filter(np.random.default_rng(seed).standard_normal((size, size)), (tall, wide), mode="wrap")
    return np.clip(a / a.std() / 2.2, -1, 1)


def read(noise, u, v):
    """Noise looked up by marks and not by where a dot lies, so that hair lies along what it grows on. u, v: 0 to 1."""
    n = noise.shape[0]
    return ndimage.map_coordinates(noise, [(u * n).ravel(), (v * n).ravel()], order=1, mode="grid-wrap").reshape(u.shape)


def tufts(g, root, along, out, wide, long, lift, seed, kind=TUFT, spread=.35, **look):
    """Locks of fur standing on a surface. root: where, along: which way they lie, out: away from the skin, all by lock; wide and
    long in metres; lift: how far they stand off, as a share of their length."""
    r = np.random.default_rng(seed)
    n = len(root)
    side = W.unit(np.cross(along, out))
    way = W.unit(along + side * r.uniform(-spread, spread, n)[:, None])
    size = r.uniform(.7, 1.25, n)[:, None]
    half = side * wide * .5 * size
    tip = root + way * long * size + out * (np.broadcast_to(lift, n) * r.uniform(.6, 1.4, n))[:, None] * long
    p = np.stack([root - half, root + half, tip], 1)
    # They face away from the skin.
    m = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
    turned = (m * out).sum(1) < 0
    p[turned] = p[turned][:, [1, 0, 2]]
    pick = r.integers(0, 4, n)
    c = np.arange(3)[None] + 3 * pick[:, None]
    # Four small pictures for all of them, each as large as a lock.
    uv = np.concatenate([np.array([[0, 0], [wide, 0], [wide / 2, long]]) + [i * 3 * wide, 0] for i in range(4)])
    marks = np.concatenate([np.array([[0, i], [0, i + .9], [1, i + .45]]) for i in range(4)])
    return put(g, kind, p.reshape(-1, 3), np.arange(3 * n).reshape(-1, 3), c, uv, marks, stiff=0., crease=20., **look)


def alike(g, last, first):
    """What was added last takes the picture of what was added first and is made just like it. Both as so_far() was before each."""
    many = len(g.tris) - last[0]
    g.corner[last[0]:] -= last[1] - first[1]
    assert many and g.corner[last[0]:].max() < last[1]


def so_far(g):
    return len(g.tris), len(g.uvs)


def round_marks(rows, cols):
    """Marks for sewn() rows that close: along by row, across by turn."""
    a, b = np.meshgrid(np.linspace(0, 1, rows), np.linspace(0, 1, cols + 1), indexing="ij")
    return np.c_[a.ravel(), b.ravel()]


# ---------------------------------------------------------------- the Knuckle gloves

@lru_cache(None)
def back_of(body, side):
    """The figure's own hand: places on it, and the ways along, across and out of its back."""
    p, t, n, w, left, _ = own(body)
    mine = np.unique(t[left if side == "L" else ~left])
    return p[mine], n[mine]


def on_back(u, v, out):
    """Places over the back of his right hand as drawn: u from the wrist (0) to the knuckles (1), v from the little finger (0) to the
    forefinger (1). What wear_hand.py calls the back is the palm."""
    b = W.base()
    rest = W.stand("human_m")[0]
    at, foot, a, bb, c, long, wide = frame("human_m", "R")
    n = W.normals(rest, b.tris)
    i = (b.sign > 0) & (b.arm > .5) & (b.along > 1.80) & (n @ c < -.25)
    U, V, p, n = (rest[i] - at) @ a / long, (rest[i] - foot) @ bb / wide, b.p[i], b.n[i]
    d = (U - np.asarray(u, float)[..., None]) ** 2 + (V - np.asarray(v, float)[..., None]) ** 2 * .7
    w = np.exp(-d / .012) + 1e-9 * np.exp(-d)
    w /= w.sum(-1, keepdims=True)
    return (w[..., None] * p).sum(-2) + W.unit((w[..., None] * n).sum(-2)) * np.asarray(out, float)[..., None]


LONG, SIDES, RINGS = .076, 7, 7


def claw(at, along, out, long, thick):
    """A bear's claw: it rises from the knuckle, arches over and comes down to its point. Rings for sewn(), its tip last."""
    side = np.cross(along, out)
    rows = []
    for s in np.r_[-.03, .04, .18, .38, .62, .84, 1.]:
        mid = at + along * long * (s - .02) + out * long * (.40 * np.sin(np.pi * (.10 + .74 * s)) - .40 * np.sin(np.pi * .10) - .10 * s ** 2)
        r = thick * (1 - max(s, 0) ** 1.7) ** .8 * (.35 if s < 0 else 1.) + .0004      # Its root is round: a fist shows it.
        a = np.arange(SIDES) * 2 * np.pi / SIDES
        rows.append(mid + r * (np.outer(np.cos(a), out) * 1.18 + np.outer(np.sin(a), side) * .82))
    return np.array(rows)


def claws_on(body):
    """The eight claws where that body's knuckles are, three locks of fur over the root of each, and the finger both go with."""
    new = W.stand(body)[4]
    big = (frame(body, "R")[5] / frame("human_m", "R")[5]) ** .8
    got, locks, bones = [], [], []
    for s in "LR":
        c = -frame(body, s)[4]
        p, _ = back_of(body, s)
        for f in FINGERS:
            a, b = new[f + "1" + s], new[f + "2" + s]
            d = W.unit(b - a)
            o = W.unit(c - d * (c @ d))
            q = p - a
            near = (abs(q @ np.cross(d, o)) < .007 * big) & (abs(q @ d) < .012 * big)
            top = np.percentile((q @ o)[near], 96) if near.sum() > 2 else .008 * big
            small = .84 if f == "Little" else 1.
            rows = claw(a - d * .001 * big + o * (top + .0010 * big), d, o, LONG * big * small, .0086 * big * small)
            got.append(rows if s == "R" else rows[:, ::-1])
            bones.append(f + "1" + s)
            x = np.cross(d, o)
            for u in (-1, 0, 1):
                r = a - d * .008 * big + o * (top - .001 * big) + x * u * .0055 * big
                e = W.unit(x - o * u * .8) * .0062 * big
                three = np.array([r - e, r + e, r + (d * (.022 - .003 * abs(u)) + o * (.0125 - .006 * abs(u)) + x * u * .004) * big])
                m = np.cross(three[1] - three[0], three[2] - three[0]) @ (o + x * u * .8)
                locks.append(three if m > 0 else three[[1, 0, 2]])
    return got, np.concatenate(locks), bones


def knuckle_gloves():
    b = W.base()
    g = W.Garment("knuckle_gloves", "Gloves", "leather", who=W.EVERYBODY)
    g.hand = Hands(g, thick=.0026, rough=.62, most=2250)
    g.marks = np.zeros((len(g.uvs), 3))                  # The hands are drawn by where they lie on the picture.
    wrist, elbow = b.joints[2], b.joints[1]
    up = W.unit(elbow - wrist)
    # The cuff: a thick roll of fur, turned in at the elbow.
    at = np.array([-.12, -.02, .12, .28, .42, .48, .44, .34])
    out = np.array([.0040, .0100, .0175, .0245, .0280, .0240, .0150, .0100])
    rows = W.round_limb(wrist, elbow, at, out, read=(.03, 1), turns=20)
    p, t, c, uv = W.sewn(rows)
    mid = wrist + (elbow - wrist) * .2
    outer = t.max(1) < 20 * 5
    if not np.array_equal(W.facing(p, t[outer], c[outer], mid)[0], t[outer]):
        t, c = t[:, ::-1], c[:, ::-1]
    first = so_far(g)
    for q in ((p, t, c, uv), W.mirrored(p, t, c, uv)):
        last = so_far(g)
        put(g, FUR, *q, round_marks(8, 20), gap=np.repeat(out * .8, 20), arm=1, rough=.8, crease=80)
    alike(g, last, first)
    # Locks all over it, lying toward the hand, those of the upper edge standing up the arm.
    r = np.random.default_rng(3)
    roots, ways, outs, longs = [], [], [], []
    ring = lambda a, o, n, shift: W.round_limb(wrist, elbow, [a], [o], read=(.03, 1), turns=n)[0]
    for a, o, n, way, long in ((.45, .021, 22, 1, .022), (.47, .026, 22, -1, .030), (.38, .027, 18, -1, .034), (.27, .024, 18, -1, .036), (.13, .017, 16, -1, .036), (0, .010, 14, -1, .034)):
        q = ring(a, o, n, 0)
        c0 = q.mean(0)
        q = q + up * r.uniform(-.006, .006, n)[:, None]
        roots.append(q), ways.append(np.tile(up * way, (n, 1))), outs.append(W.unit(q - c0)), longs.append(np.full(n, long))
    # The back of the hand, from the wrist to the knuckles.
    u = np.concatenate([np.full(6, x) for x in (.02, .20, .38, .56, .72, .86)])
    v = np.tile(np.linspace(-.02, 1.02, 6), 6) + np.repeat([0, .08, 0, .08, 0, .08], 6)
    q, q1 = on_back(u, v, np.full(36, .004)), on_back(u + .10, v, np.full(36, .004))
    o = W.unit(on_back(u, v, np.full(36, .010)) - q)
    roots.append(q), ways.append(W.unit(q1 - q)), outs.append(o), longs.append(np.full(36, .026))
    first = so_far(g)
    for s in (1, -1):
        last = so_far(g)
        k = [s, 1, 1]
        for i, (q, w, o, long) in enumerate(zip(roots, ways, outs, longs)):
            tufts(g, q * k, w * k, o * k, .0165 if i < 6 else .0145, long[0], .34 if i < 6 else .22, 20 + i, gap=.003, arm=1, rough=.8, reach=.03, bones={"Hand": 1.} if i == 6 else None)
    # Under them the hide of the back of the hand is raised a little, so that no skin of the glove is seen between.
    A, V = np.meshgrid(np.linspace(-.04, .90, 5), np.linspace(-.08, 1.08, 7), indexing="ij")
    edge = np.maximum(abs(V - .5) * 2 / 1.16, 0) ** 4
    pad = on_back(A, V, .0052 - .0046 * np.maximum(edge, (A > .85) * .8))
    p, t, c, uv = W.sewn(pad, closed=False)
    t, c = W.facing(p, t, c, on_back(np.array(.4), np.array(.5), np.array(-.02)))
    a, d = np.meshgrid(np.linspace(0, 1, 5), np.linspace(0, .45, 7), indexing="ij")
    first = so_far(g)
    for q in ((p, t, c, uv), W.mirrored(p, t, c, uv)):
        last = so_far(g)
        put(g, FUR, *q, np.c_[a.ravel(), d.ravel()], gap=.002, arm=1, rough=.8, bones={"Hand": 1.})
    alike(g, last, first)
    # The claws. They are where each body has its knuckles, so they are put there again for each.
    got, locks, held = claws_on("human_m")
    start = len(g.p)
    first = so_far(g)
    for i, rows in enumerate(got):
        p, t, c, uv = W.sewn(rows)
        t, c = W.facing(p, t, c, rows[1].mean(0) * .5 + rows[3].mean(0) * .5)
        last = so_far(g)
        put(g, CLAW, p, t, c, uv, round_marks(RINGS, SIDES), gap=-1, arm=1, rough=.42, crease=70, dense=1.6, bones={held[i]: 1.})
        if i:
            alike(g, last, first)
    many = len(locks) // 3
    uv = np.concatenate([np.array([[0, 0], [.012, 0], [.006, .024]]) + [i * .03, 0] for i in range(4)])
    put(g, TUFT, locks, np.arange(3 * many).reshape(-1, 3), np.arange(3)[None] + 3 * (np.arange(many) % 4)[:, None], uv, np.concatenate([np.array([[0, i], [0, i + .9], [1, i + .45]]) for i in range(4)]),
        gap=-1, arm=1, rough=.8, crease=20)
    for i, name in enumerate(held):
        g.bones[len(g.p) - 3 * many + 9 * i:len(g.p) - 3 * many + 9 * i + 9, W.NAMES.index(name)] = 1
    end = len(g.p)

    def fit(body):
        v, w = W.fitted(g, body)
        claws, locks, _ = claws_on(body)
        v[start:end] = np.concatenate([r.reshape(-1, 3) for r in claws] + [locks])
        w[start:end] = g.bones[start:end]
        return v, w
    g.fit = fit
    g.finish = lambda m: finish_gloves(g, m)
    return g


BLACK = np.array([33., 29., 28.])


def fur(u, v, seed, fine=46.):
    """How light each dot of some fur is, 0 to 1, with hair along u. fine: how many locks across."""
    thin, thick = rough(512, 1.1, 26, seed), rough(512, 5, 40, seed + 1)
    bent = v + .010 * read(thick, u * .5, v * .7)
    return (.5 + .30 * read(thin, u * .9, bent * fine / 46) + .22 * read(thick, u * .7, bent * 1.3)).clip(0, 1)


def finish_gloves(g, m):
    u, v, kind = drawn(g)
    n = g.size
    row, col = np.mgrid[0:n, 0:n] / n
    x, y = col, 1 - row                                    # As uv.
    hands = (x < .5) & (m["group"] == 1)
    kind = np.where(hands, HAND, kind)
    # A hand on the picture: across to the right, along upward. Its back lies above the palm (on_back()).
    along = np.where(y > .5, y - .505, y - .01) / .485 * (ALONG[1] - ALONG[0]) + ALONG[0]
    grain = rough(n, 1.4, 1.4, 5) * .5 + rough(n, 5, 5, 6) * .5
    skin = 1.05 + .22 * grain + .10 * rough(n, 26, 26, 7)
    # A seam and some wear where fingers bend.
    skin = skin * (1 - .16 * np.exp(-((along - 1.42) / .03) ** 2) - .14 * np.exp(-((along - 1.02) / .035) ** 2))
    c = BLACK * 1.22 * skin[..., None]
    # The back of the hand is fur down to the knuckles, also where a lock leaves a gap.
    lock = fur(y * 1.6, x * 2.2, 11)
    coat = smooth(1.05, .92, along + .10 * (lock - .5)) * (y > .5)
    hair = lambda k: BLACK * (.42 + 1.5 * k ** 1.6)[..., None] + np.array([26., 20., 16.]) * (np.maximum(k - .62, 0) * 2)[..., None]
    c = c * (1 - coat[..., None]) + hair(lock) * coat[..., None]
    f = fur(u, v, 13)
    c = np.where((kind == FUR)[..., None], hair(f), c)
    t = fur(u * .8, v * .55, 17, 60)
    c = np.where((kind == TUFT)[..., None], hair((t * .8 + .35 * u).clip(0, 1.1)), c)
    # The claws: horn, darker at the root, with lines along them and a paler back.
    line = read(rough(512, 2, 60, 19), u * .3, v)
    horn = np.array([190., 172., 136.]) * (1 + .09 * line)[..., None] * (.62 + .38 * smooth(.02, .30, u))[..., None]
    horn = horn * (1 - .30 * smooth(.80, 1., u))[..., None]
    c = np.where((kind == CLAW)[..., None], horn, c)
    m["colour"] = c
    m["rough"] = np.where(kind == CLAW, .40, np.where(kind == HAND, np.where(coat > .5, .80, .60), .78))
    m["raise"] = np.where(kind == CLAW, .5, 1.6)


# ---------------------------------------------------------------- Hanna's wraps

TOP, LOW, TURNS, COILS = .372, .098, 20, 5


@lru_cache(None)
def shin():
    """How far his right leg reaches from its middle, as drawn, by height and turn (0 in front, on over the outside)."""
    b = W.base()
    mine = (b.arm < .3) & (b.sign > 0)
    q = W.sprinkle(b.p, b.tris[mine[b.tris].all(1)], size=.0025)[0]
    ys = np.linspace(.080, .42, 40)
    mids, far = [], []
    a = np.arange(72) * 2 * np.pi / 72
    for y in ys:
        s = q[abs(q[:, 1] - y) < .005][:, [0, 2]]
        # The foot in front of the ankle isn't part of the leg.
        back = s[:, 1].max()
        s = s[s[:, 1] > back - .118]
        mid = (s.min(0) + s.max(0)) / 2
        d = s - mid
        far.append([np.max(d @ [np.sin(t), -np.cos(t)]) for t in a])
        mids.append(mid)
    return ys, ndimage.gaussian_filter1d(np.array(mids), 2, axis=0), ndimage.gaussian_filter(np.array(far), (1.5, 1), mode=("nearest", "wrap"))


def on_shin(turn, y, out):
    """Places on that leg, so far off the skin."""
    ys, mids, far = shin()
    turn, y, out = np.broadcast_arrays(np.asarray(turn, float), np.asarray(y, float), np.asarray(out, float))
    i = np.interp(y, ys, np.arange(len(ys)))
    r = ndimage.map_coordinates(np.c_[far, far[:, :1]], [i.ravel(), ((turn / (2 * np.pi)) % 1 * 72).ravel()], order=1, mode="nearest").reshape(turn.shape) + out
    mx, mz = np.interp(y, ys, mids[:, 0]), np.interp(y, ys, mids[:, 1])
    return np.stack([mx + r * np.sin(turn), y, mz - r * np.cos(turn)], -1)


@lru_cache(None)
def bare(body):
    """The bare body as the game has it: its skin's places and weights, by the names in W.NAMES."""
    data = (A / "under" / (body + ".glb")).read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    doc, base = json.loads(data[20:20 + size]), 28 + size
    prim = doc["meshes"][0]["primitives"][0]
    names = [doc["nodes"][i]["name"] for i in doc["skins"][0]["joints"]]

    def rows(i):
        a = doc["accessors"][i]
        v = doc["bufferViews"][a["bufferView"]]
        t, n = {5126: "<f4", 5123: "<u2", 5121: "u1"}[a["componentType"]], {"VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(data, t, a["count"] * n, base + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, n).astype(float)
    p, j, w, flag = (rows(prim["attributes"][k]) for k in ("POSITION", "JOINTS_0", "WEIGHTS_0", "TEXCOORD_1"))
    full = np.zeros((len(p), len(W.NAMES)))
    for c in range(4):
        i = np.array([W.NAMES.index(names[int(q)]) if names[int(q)] in W.NAMES else 0 for q in j[:, c]])
        np.add.at(full, (np.arange(len(p)), i), w[:, c])
    skin = np.floor(flag[:, 1] * 8 + .1) == 0
    return p[skin], full[skin] / full[skin].sum(1, keepdims=True)


def on_frosk(g, body):
    """A Frosk's shin isn't where the anatomy has it, so the wraps are laid round their own: every corner keeps its turn, how far
    along it is and how far off the skin."""
    ys, mids, far = shin()
    p, k, new = g.p, W.stand(body)[3], W.stand(body)[4]
    q = p.copy()
    q[:, 0] = abs(q[:, 0])
    dx, dz = q[:, 0] - np.interp(q[:, 1], ys, mids[:, 0]), q[:, 2] - np.interp(q[:, 1], ys, mids[:, 1])
    turn = np.arctan2(dx, -dz)
    out = np.linalg.norm(q - on_shin(turn, q[:, 1], 0), axis=1) * np.sign(np.hypot(dx, dz) - np.linalg.norm((on_shin(turn, q[:, 1], 0) - q + np.c_[dx, 0 * dx, dz]), axis=1))
    share = .10 + (q[:, 1] - LOW) / (TOP - LOW) * .66
    skin, weights = bare(body)
    here = W.under(body)[0]
    v, w = np.zeros_like(p), np.zeros((len(p), len(W.NAMES)))
    for s, side in (("L", -1), ("R", 1)):
        # By height: the bones of a Frosk's shin don't run through the middle of it.
        a, d = np.array([0, new["Boot" + s][1], 0]), np.array([0, 1., 0])
        long = new["Shin" + s][1] - a[1]
        ahead, aside = np.array([0, 0, -1.]), np.array([float(side), 0, 0])
        held = weights[:, [W.NAMES.index(n + s) for n in ("Thigh", "Shin", "Boot")]].sum(1) > .5
        cloud = W.sprinkle(*leg_of(body, s), size=.003)[0]
        at = np.linspace(-.05, .95, 26)
        mid, r = [], []
        ways = np.arange(48) * 2 * np.pi / 48
        circle = np.c_[np.sin(ways), np.cos(ways)]
        for x in at:
            c = cloud - a
            c = c[abs(c @ d - x * long) < .006]
            f = np.c_[c @ aside, c @ ahead]
            # The foot in front of the ankle isn't shin.
            f = f[f[:, 1] < f[:, 1].min() + (.092 + .25 * smooth(.15, .4, x)) * k]
            m = (f.min(0) + f.max(0)) / 2
            mid.append(m), r.append([np.max((f - m) @ w_) for w_ in circle])
        mid, r = ndimage.gaussian_filter1d(np.array(mid), 1.5, axis=0), ndimage.gaussian_filter(np.array(r), (1.2, 1), mode=("nearest", "wrap"))
        mine = np.sign(p[:, 0]) == side
        i = np.interp(share[mine], at, np.arange(len(at)))
        rad = ndimage.map_coordinates(np.c_[r, r[:, :1]], [i, (turn[mine] / (2 * np.pi)) % 1 * 48], order=1, mode="nearest") + out[mine] * .92
        mx = np.stack([np.interp(share[mine], at, mid[:, c]) for c in (0, 1)], 1)
        v[mine] = a + np.outer(share[mine] * long, d) + np.outer(mx[:, 0] + rad * np.sin(turn[mine]), aside) + np.outer(mx[:, 1] + rad * np.cos(turn[mine]), ahead)
        dist, j = cKDTree(skin[held]).query(v[mine], k=8)
        near = np.exp(-(dist - dist[:, :1]) / .008)
        w[mine] = (weights[held][j] * near[..., None]).sum(1) / near.sum(1)[:, None]
    w[w < .02] = 0
    # Trousers go into its upper edge.
    if "hose" in here:
        top = (share > .10 + .66 * .80) & (g.of["gap"] > .004)
        for _ in range(3):
            d, way = here["hose"].out(v[top])
            v[top] += way * np.maximum(.004 * k - d, 0)[:, None]
    # Corners in one place go together.
    held = np.zeros((g.one.max() + 1, w.shape[1]))
    np.add.at(held, g.one, w)
    return v, (held / held.sum(1, keepdims=True))[g.one]


def leg_of(body, s):
    """One bare leg's skin as places and triangles."""
    p, t, _, flag, limb, _ = W.under(body)[1]
    return p, t[(flag[:, 1] == 0) & (limb == (3 if s == "L" else 4))]


def low_edge(turn):
    """Lower over the instep than behind, where the heel is bare."""
    return LOW + .014 * (1 - np.cos(turn)) / 2


def coil(turn, y):
    """Which winding a place is on, and how far down it (0 at its upper edge, which lies under the one above, to 1)."""
    s = (TOP - y) / (TOP - LOW) * COILS + turn / (2 * np.pi)
    return s


def hannas_wraps():
    g = W.Garment("hannas_wraps", "Boots", "leather", who=W.EVERYBODY, over={"hose": lambda g: np.where((g.p[:, 1] > TOP - .055) & (g.of["gap"] > .004), .0045, -9.)})
    g.barefoot = 1, 2
    turn = np.arange(TURNS) * 2 * np.pi / TURNS
    share = np.linspace(0, 1, 15)
    rows, gaps, marks = [], [], []
    inner = on_shin(turn, TOP - .016, .004)
    rows.append(inner), gaps.append(np.full(TURNS, .002))
    for s in share:
        y = TOP + (low_edge(turn) - TOP) * s
        down = coil(turn, y) % 1
        out = .0065 + .0045 * down + .009 * smooth(.16, 0, s)
        rows.append(on_shin(turn, y, out)), gaps.append(out * .8)
    rows.append(on_shin(turn, low_edge(turn) + .008, .0015)), gaps.append(np.full(TURNS, .001))
    rows, gaps = np.array(rows), np.array(gaps)
    p, t, c, uv = W.sewn(rows)
    full = np.r_[turn, 2 * np.pi]
    ys = np.c_[rows[..., 1], rows[:, 0, 1]]
    marks = np.c_[coil(np.tile(full, (len(rows), 1)), ys).ravel(), np.tile(full / (2 * np.pi), len(rows))]
    outer = (t >= TURNS).all(1) & (t < TURNS * (len(rows) - 1)).all(1)
    if not np.array_equal(W.facing(p, t[outer], c[outer], p.mean(0))[0], t[outer]):
        t, c = t[:, ::-1], c[:, ::-1]
    first = so_far(g)
    for q in ((p, t, c, uv), W.mirrored(p, t, c, uv)):
        last = so_far(g)
        put(g, HIDE, *q, marks, gap=gaps.ravel(), arm=0, rough=.86, crease=75, stiff=.8)
    alike(g, last, first)
    # Fur along the lower edge of every winding, round the top and round the ankle.
    r = np.random.default_rng(8)
    locks = []
    for n in range(1, COILS + 1):
        a = np.linspace(0, 2 * np.pi, 17)[:-1] + r.uniform(-.1, .1, 16)
        y = TOP - (n - a / (2 * np.pi)) / COILS * (TOP - LOW)
        ok = (y > low_edge(a) + .012) & (y < TOP - .03)
        locks.append((a[ok], y[ok], .0095, -1, .020, .30))
    a = np.linspace(0, 2 * np.pi, 27)[:-1]
    locks += [(a, np.full(26, TOP - .004), .015, 1, .021, .45), (a + .12, np.full(26, TOP - .006), .0165, -1, .034, .32), (a, low_edge(a) + .006, .0095, -1, .021, .42)]
    ribbon = ribbons()
    for s in (1, -1):
        k = [s, 1, 1]
        for i, (a, y, o, way, long, lift) in enumerate(locks):
            q = on_shin(a, y, o)
            tufts(g, q * k, (on_shin(a, y + .01 * way, o) - q) / .01 * k, W.unit(on_shin(a, y, o + .01) - q) * k, .0165, long, lift, 40 + i, gap=.0045, arm=0, rough=.86, reach=.03)
    first = so_far(g)
    for s in (1, -1):
        last = so_far(g)
        for p, t, c, uv, mark in ribbon:
            q = (p, t, c, uv) if s == 1 else W.mirrored(p, t, c, uv)
            put(g, THONG, *q, mark, gap=.012, arm=0, rough=.7, dense=1.3, reach=.03)
    alike(g, last, first)
    g.finish = lambda m: finish_wraps(g, m)

    def fit(body):
        if body.startswith("thoom"):
            return on_frosk(g, body)
        v, w = W.fitted(g, body)
        if body.startswith("dwarf"):
            # Their trousers end so low that no skin is drawn above the heel with those on: there the edge comes down to it.
            ys, mids, _ = shin()
            k = W.stand(body)[3]
            back = smooth(-.03, .03, g.p[:, 2] - np.interp(g.p[:, 1], ys, mids[:, 1]))
            v[:, 1] -= .030 * k * back * smooth(LOW + .10, LOW + .01, g.p[:, 1])
            low = g.p[:, 1] < LOW + .10
            for s, side in (("L", -1), ("R", 1)):
                i = low & (np.sign(g.p[:, 0]) == side)
                d, way = W.under(body)[0]["leg%s_own" % s].out(v[i])
                v[i] += way * np.maximum(np.minimum(g.of["gap"][i], .008) * k - d, 0)[:, None]
        return v, w
    g.fit = fit
    return g


def ribbons():
    """The thong: down from the outside of the knee, twice round one way and twice the other, so that it crosses in front and behind."""
    out = []
    n = 34
    for way, start, lift in ((1, 0, .0142), (-1, 0, .0150)):
        s = np.linspace(0, 1, n)
        a = start + way * s * 2 * np.pi * 2
        y = TOP - .040 + (LOW + .034 - TOP + .040) * s
        d = .0036
        rows = np.stack([on_shin(a, y + d, lift - .003), on_shin(a, y, lift + .0010), on_shin(a, y - d, lift - .003)], 1)
        p, t, c, uv = W.sewn(rows, closed=False)
        mid = np.array([shin()[1][:, 0].mean(), y.mean(), shin()[1][:, 1].mean()])
        t, c = W.facing(p, t, c, mid)
        x, z = np.meshgrid(np.linspace(0, 1, n), [0, .5, 1], indexing="ij")
        out.append((p, t, c, uv, np.c_[x.ravel(), z.ravel()]))
    return out


IVORY = np.array([147., 127., 97.])


def finish_wraps(g, m):
    u, v, kind = drawn(g)
    n = g.size
    grain = rough(n, 1.6, 1.6, 31) * .5 + rough(n, 8, 8, 32) * .5
    down = u % 1
    # Hide, in the shade under the winding above it and worn pale along its lower edge.
    light = .97 + .09 * grain - .36 * smooth(.20, 0, down) + .06 * smooth(.6, .95, down)
    c = IVORY * light[..., None]
    f = fur(down * .6, v * 1.0, 33, 90)
    edge = smooth(.74, .90, down + .16 * (f - .5))
    coat = np.array([161., 141., 112.]) * (.62 + .62 * f)[..., None]
    c = c * (1 - edge[..., None]) + coat * edge[..., None]
    t = fur(u * .8, v * .55, 37, 60)
    c = np.where((kind == TUFT)[..., None], np.array([163., 143., 114.]) * (.55 + .55 * t + .22 * u)[..., None], c)
    thong = np.array([74., 50., 33.]) * (1 + .20 * read(rough(512, 3, 20, 35), u * 3, v) - .35 * abs(v - .5) * 2)[..., None]
    c = np.where((kind == THONG)[..., None], thong, c)
    m["colour"] = c
    m["raise"] = np.where(kind == THONG, .8, 1.4)
    on = m["on"] & (kind != THONG)
    print("Hanna's wraps: how light %.3f" % float((c[on] @ [.299, .587, .114]).mean() / 255))


# ---------------------------------------------------------------- the Bishop's pin

CROPPED = 1, 4, 14, 21, 22, 44, 52, 53, 57                         # Hair too short to hold a pin (hair.gd STYLES): a cord round the head does.
SHAFT = .0052


def loose(path):
    """A face or a hairstyle as it is worn, nothing drawn in: places, evened as on the new faces, and triangles."""
    data = path.read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    doc, base = json.loads(data[20:20 + size]), 28 + size

    def rows(i):
        a = doc["accessors"][i]
        v = doc["bufferViews"][a["bufferView"]]
        t, n = {5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]], {"SCALAR": 1, "VEC3": 3}[a["type"]]
        return np.frombuffer(data, t, a["count"] * n, base + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, n).astype(float)
    m = doc["meshes"][0]
    p = m["primitives"][0]
    move = {n: rows(t["POSITION"]) for n, t in zip(m.get("extras", {}).get("targetNames", []), p.get("targets", []))}
    return rows(p["attributes"]["POSITION"]) + move.get("Even", 0), rows(p["indices"]).astype(int).reshape(-1, 3)


@lru_cache(None)
def heads(body):
    """The five faces, each hairstyle by its number, and what hair a face has of its own, all where they are on the figure at rest."""
    told = json.loads((A / "faces" / (body + ".json")).read_text())
    to = placed(body)
    faces = [W.sprinkle(*loose(A / "faces" / ("%s_%d.glb" % (body, f))), size=.004)[0] + to for f in range(1, 6)]
    hang = np.array(next((v["hang"] for v in told.values() if isinstance(v, dict) and "hang" in v), np.eye(4)[:3].ravel())).reshape(3, 4)
    hair = {}
    for path in sorted((A / "hair").glob(body + "_*.glb")):
        if path.stem.split("_")[-1].isdigit():
            q, t = loose(path)
            hair[int(path.stem.split("_")[-1])] = W.sprinkle(q @ hang[:, :3].T + hang[:, 3], t, size=.005)[0] + to
    own_ = [W.sprinkle(*loose(p), size=.005)[0] + to for p in sorted((A / "faces").glob(body + "_?_hair.glb"))]
    return faces, hair, own_


def band(body):
    """The cord: a ring of places on the skull along the line of the circlet, over cropped hair, from the back on over his right, and its
    way out at each."""
    c = surfaces(A / (body + "_crown.glb"))[0][0]
    mid = (c.min(0) + c.max(0)) / 2
    turn = np.arctan2(c[:, 0] - mid[0], c[:, 2] - mid[2])
    back, front = c[abs(turn) < .3].mean(0), c[abs(turn) > 2.9]
    front = front[front[:, 1] < front[:, 1].min() + .006].mean(0)
    faces, hair, _ = heads(body)
    n = W.unit(np.cross(front - back, [1., 0, 0]))
    n = n * np.sign(n[1])
    ahead = W.unit(back - front)
    q = np.concatenate(faces + [hair[s] for s in CROPPED if s in hair]) - mid
    q = q[abs((q - (back - mid)) @ n) < .006]
    a = np.arange(20) * 2 * np.pi / 20
    ways = np.outer(np.cos(a), ahead) + np.outer(np.sin(a), [1., 0, 0])
    far = np.array([np.percentile((q @ w)[(q @ w) > .97 * np.linalg.norm(q, axis=1)], 88) for w in ways])
    far = np.maximum(np.convolve(np.r_[far[-1:], far, far[:1]], [.25, .5, .25], "valid"), far - .001)
    up = n * ((back - mid) @ n)
    return mid + up + ways * far[:, None], ways, n


def line(body):
    """Where the pin goes on that body: its middle, the way it points, and how far it reaches to the raven and to its point."""
    k = W.stand(body)[3]
    faces, hair, own_ = heads(body)
    if body.startswith(("thoom", "fen")):
        # Through the loose fold at the back of the neck, whichever face it is.
        head = np.concatenate(faces)
        rest = W.stand(body)[4]["Head"]
        if body.startswith("fen"):
            y = rest[1] + .035 * k
        else:
            y = float(np.mean([f[f[:, 2] > np.percentile(f[:, 2], 99.8), 1].mean() for f in faces])) + (.045 if body == "thoom_m" else 0)
        z = min(f[(abs(f[:, 1] - y) < .006) & (abs(f[:, 0]) < .012), 2].max() for f in faces)
        mid = np.array([0, y, z - (.011 if body.startswith("fen") else .015) * k])
    else:
        ring, _, _ = band(body)
        mid = ring[0] - [0, 0, .0060]                   # In the hair and not on it.
    all_ = np.concatenate(faces + list(hair.values()) + own_)
    # The outline of everybody at once, from the front: how far it reaches at each height on either side.
    ys = np.arange(all_[:, 1].min(), all_[:, 1].max() + .30, .004)
    side = np.zeros((2, len(ys)))
    i = ((all_[:, 1] - ys[0]) / .004).astype(int)
    for s, sign in enumerate((1, -1)):
        np.maximum.at(side[s], i, sign * all_[:, 0])
    side = ndimage.maximum_filter1d(side, 9, axis=1)
    best = None
    for tilt in np.radians(np.arange(24, 47, 2)):
        reach = []
        for s, sign in enumerate((1, -1)):
            t = np.arange(.05, .40, .002)
            x, y = t * np.cos(tilt), mid[1] + sign * t * np.sin(tilt)
            out = x - np.interp(y, ys, side[s], left=0)
            inside = np.nonzero(out < 0)[0]
            reach.append(t[inside[-1]] if len(inside) else t[0])
        if best is None or sum(reach) < sum(best[1]) - .004:
            best = tilt, reach
    tilt, (right, left) = best
    return mid, np.array([np.cos(tilt), np.sin(tilt), 0]), right + .012, max(left + .030 * (.5 + .5 * k), .13 * k), .5 + .5 * k


def pin_rows(body):
    """The pin and its raven's head as rings, the cord, all on that body at rest."""
    mid, d, right, left, k = line(body)
    side = np.array([0, 0, 1.])
    up = np.cross(side, d)
    beak = W.unit(np.array([.93, -.16, 0]) + d * .12)
    a = np.arange(6) * 2 * np.pi / 6
    ring = lambda at, u, r, s=1.: at + np.outer(np.cos(a), u) * r + np.outer(np.sin(a), side) * r * s
    # The shaft swells a little where the neck comes out of it.
    rows = [ring(mid - d * left, up, .0006)]
    rows += [ring(mid - d * (left - .05), up, SHAFT * .85 * k), ring(mid + d * (right - .012 * k), up, SHAFT * 1.15 * k)]
    neck = mid + d * right
    rows += [ring(neck, up, .0100 * k), ring(neck + d * .008 * k, up, .0088 * k)]
    # The head: over the crown and down the beak, whose rings turn with it.
    k = k * .98                                            # Small enough for a pin, and still a raven from a few steps away.
    crown = neck + d * .024 * k
    turn = np.cross(side, beak)
    rows += [ring(crown, W.unit(up * .80 - beak * .25), .0172 * k, .84), ring(crown + d * .012 * k + beak * .010 * k, W.unit(turn + up * .4), .0150 * k, .80)]
    at = crown + d * .008 * k
    rows += [ring(at + beak * .025 * k, turn, .0088 * k, .66), ring(at + beak * .040 * k - turn * .0006, turn, .0066 * k, .60),
             ring(at + beak * .054 * k + np.array([0, -.0065, 0]) * k, turn, .0007)]
    rows = np.array(rows)
    if body.startswith(("thoom", "fen")):
        return rows, np.tile(mid, (3, 20, 1))              # No cord: nothing to see of it.
    at, out, n = band(body)
    # It goes over the pin at the back.
    near = np.abs((at - mid) @ d)
    lift = .0010 + .0040 * k * smooth(.034, .012, near) * (at[:, 2] > mid[2] - .03)
    at = at + out * lift[:, None]
    r = .0034 * k
    b = np.array([.5, 7 / 6, 11 / 6]) * np.pi              # Three-sided, one side to the skull.
    cord = np.array([at + out * r * (1 + np.sin(x)) * .8 + n * r * np.cos(x) * 1.5 for x in b])
    return rows, cord


def bishops_pin():
    g = W.Garment("bishops_pin", "Head", "leather", who=W.EVERYBODY, under_cloak=False, open_below=True, size=512)
    g.tuck = "hair"                                      # The cord is left out in hair that holds a pin by itself (worn.gd).
    rows, cord = pin_rows("human_m")
    p, t, c, uv = W.sewn(rows)
    t, c = outward(p, t, c, rows)
    marks = np.c_[np.repeat(np.arange(len(rows)) / (len(rows) - 1.), 7), np.tile(np.linspace(0, 1, 7), len(rows))]
    # Its last stretch is worth looking at, and its shaft isn't.
    put(g, SILVER, p, t, c, uv, marks, gap=-1, arm=0, metal=1, rough=.32, crease=40, dense=np.where(t.max(1) >= 6 * 5, 9., 1.), bones={"Head": 1.})
    q = np.concatenate([cord, cord[:1]])
    p2, t2, c2, uv2 = W.sewn(q)
    t2 = t2 % (3 * 20)                                     # The third side is the first again.
    t2, c2 = W.facing(p2[:60], t2, c2, p2.mean(0))
    a, b = np.meshgrid(np.linspace(0, 1, 4), np.linspace(0, 1, 21), indexing="ij")
    put(g, CORD, p2[:60], t2, c2, uv2, np.c_[a.ravel(), b.ravel()], gap=-1, arm=0, rough=.8, crease=80, bones={"Head": 1.}, under="gone")
    w = np.zeros((len(g.p), len(W.NAMES)))
    w[:, W.NAMES.index("Head")] = 1

    def fit(body):
        rows, cord = pin_rows(body)
        return np.r_[rows.reshape(-1, 3), cord.reshape(-1, 3)], w
    g.fit = fit
    g.finish = lambda m: finish_pin(g, m)
    return g


def outward(p, t, c, rows):
    """Turned so that it faces away from the middle of its rings."""
    mid = np.repeat(rows.mean(1), rows.shape[1], 0)
    m = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    return (t[:, ::-1], c[:, ::-1]) if (m * (p - mid)[t].mean(1)).sum() < 0 else (t, c)


def finish_pin(g, m):
    u, v, kind = drawn(g)
    n = g.size
    i = u * 9                                              # Which ring.
    # Its head is old silver, blackened, and the shaft is worn bright.
    silver = (np.array([176., 182., 190.]) - np.array([92., 94., 94.]) * smooth(4.0, 4.6, i)[..., None] * smooth(7.6, 6.6, i)[..., None]) * (1 + .10 * rough(n, 3, 3, 51) + .06 * rough(n, 1, 1, 52))[..., None]
    # Feathers in rows over the head, blackened as old silver is, an eye on either side, and the line of the beak.
    row = (i - 4) * 2.6
    feather = abs(((v * 12 + .5 * np.floor(row)) % 1) - .5) * 2
    dark = (i > 4) * (i < 6.2) * smooth(.45, .95, np.hypot(feather, row % 1)) * .28
    eye = np.zeros_like(u)
    for side in (.25, .75):
        d = np.hypot((i - 6.15) * 1.0, (v - side + .02) * 6 * 1.5)
        eye = np.maximum(eye, smooth(.30, .22, d))
    mouth = (i > 7) * smooth(.030, .012, np.minimum(abs(v - .32), abs(v - .68)))
    collar = (i > 2.7) * (i < 4.1) * .4 * (np.sin(i * 40) > .2)
    c = silver * (1 - .62 * np.maximum.reduce([dark, mouth, collar]))[..., None]
    c = c * (1 - eye[..., None]) + np.array([16., 16., 20.]) * eye[..., None]
    cord = np.array([58., 42., 32.]) * (1 + .35 * np.sin((v * 160 + u * 6) * 2 * np.pi))[..., None]
    m["colour"] = np.where((kind == CORD)[..., None], cord, c)
    m["metal"] = np.where(kind == CORD, 0, 1 - eye)
    m["rough"] = np.where(kind == CORD, .85, .30 + .3 * dark)
    m["raise"] = np.full_like(u, .9)


GARMENTS = [knuckle_gloves, hannas_wraps, bishops_pin]
