"""Clothes: a short and a long skirt, the quilted coat, the felt hat and the ankle wraps (docs/clothing.md, "Clothes").

The skirts are after docs/art/concepts/equipment/skirt_short.jpg and skirt_long.jpg. The painting is unrolled round the skirt first
(unrolled()): that gives the picture, and where it is dark there is a fold, so the folds in the cloth are the painter's. What hangs is
hung on each body anew, and follows its legs by weights worked out from its own walk and run (wear_moves.py).
"""
import json
import struct
from functools import lru_cache

import cv2
import numpy as np
from scipy import ndimage

import wear as W
from under_fit import smooth
from wear_mail import flat_places
from wear_moves import pokes, slices, swung
from wear_paint import sheet as painting
from wear_plate import noise

CLOTH = dict(dye=1, rough=.93, crease=100.)
ROUND, DOWN = 1440, 512                                  # The unrolled picture: turns from behind over his right, and heights.


# ---------------------------------------------------------------- the skirts

BAND = 1.043, .990                                        # Her waistband as painted: its top and where the cloth begins.
CUT = {"skirt_short": dict(rows=13, deep=.0125, stays=-.015, room=.026, low=lambda new, k: new["ShinL"][1] + .066 * k),
       "skirt_long": dict(rows=17, deep=.0155, stays=.07, room=.016, low=lambda new, k: new["BootL"][1] + .075 * k)}
COLUMNS = 72


def turns(n=COLUMNS):
    """Ways round, from behind on over her right, and flat arrows for them: what W.sewn() wants."""
    a = np.pi - np.arange(n) * 2 * np.pi / n
    return a, np.stack([np.sin(a), -np.cos(a)], 1)


@lru_cache(None)
def unrolled(name):
    """The painted skirt laid out flat below its band: colours (DOWN, ROUND, 3), and how far out its folds stand, -1 to 1 or so.
    Also how far from the middle it is painted, by height and way."""
    s = painting(name, "human_f")
    a, _ = turns(ROUND)
    got, weight = np.zeros((DOWN, ROUND, 3)), np.zeros((DOWN, ROUND))
    v = np.linspace(0, 1, DOWN)
    outline = {}
    for view in ("front", "side", "back"):
        x, y = s.metres(view)
        lab = s.lab
        cloth = s.own[view] & (lab[..., 1] < 7.5) & (lab[..., 0] > 40) & (y > .10) & (y < BAND[1] - .004)
        cloth = ndimage.binary_opening(cloth, iterations=2)
        named, n = ndimage.label(cloth)
        cloth = named == np.argmax(np.bincount(named.ravel())[1:]) + 1
        rows_, cols = np.nonzero(cloth)
        # Its lowest dot in every column, and its two edges at every height.
        low = np.full(cloth.shape[1], np.nan)
        for c in np.unique(cols):
            low[c] = rows_[cols == c].max()
        use = np.unique(cols)
        middle = s.mid[view] + s.slid[view][0]
        top = np.nonzero(s.own[view])[0].min()
        first = s.P.marks["sole"] - BAND[1] / s.P.metre + s.slid[view][1] + 6
        seen = ndimage.binary_erosion(cloth, iterations=5)
        near = ndimage.distance_transform_edt(~seen, return_distances=False, return_indices=True)
        picture = cv2.GaussianBlur(s.rgb[near[0], near[1]], (0, 0), .8)
        # The edges, from the hem's height up.
        spans = {}
        for r in np.unique(rows_):
            c = cols[rows_ == r]
            spans[r] = c.min(), c.max()
        r = np.array(sorted(spans))
        e = np.array([spans[i] for i in r])
        hem_r = np.nanmedian(low[use])
        if view == "side":
            # An arm hangs before it. What is behind and before the arm is all there.
            pass
        lo, hi = (ndimage.median_filter(e[:, i], 15) for i in (0, 1))
        rr = first + v * (hem_r - first)
        lo, hi = np.interp(rr, r, lo), np.interp(rr, r, hi)
        if view == "side":
            c0 = (lo + hi) / 2
            half = (hi - lo) / 2
            outline["side"] = c0, half
        else:
            c0 = np.full(DOWN, float(middle))
            half = (hi - lo) / 2
            outline.setdefault("front", (c0, half))
        turn = {"front": np.sin(a) * -1, "back": np.sin(a), "side": np.cos(a)}[view]            # Across the picture, -1 to 1.
        face = {"front": np.cos(a), "back": -np.cos(a), "side": np.sin(a)}[view]
        if view == "side":
            face = abs(face)                              # Her left has her right side's picture.
        col = c0[:, None] + turn[None] * half[:, None] * .985
        end = np.interp(col, use, ndimage.median_filter(low[use], 9))
        row = first + v[:, None] * (end - 3 - first)
        pick = lambda im: cv2.remap(im.astype(np.float32), col.astype(np.float32), row.astype(np.float32), cv2.INTER_LINEAR)
        ok = pick(seen) > .6
        w = smooth(.62, .80, np.broadcast_to(face, ok.shape)) * ok if view != "side" else smooth(.56, .74, np.broadcast_to(face, ok.shape)) * ok
        got += pick(picture) * w[..., None]
        weight += w
    # Where an arm was, the cloth below or beside it goes on: folds run down it.
    have = weight > .05
    got = got / np.maximum(weight, 1e-6)[..., None]
    wrap = lambda m: np.concatenate([m[:, -120:], m, m[:, :120]], 1)
    h = wrap(have)
    near = ndimage.distance_transform_edt(~h, sampling=(.25, 1), return_distances=False, return_indices=True)
    full = wrap(got)[near[0], near[1]]
    soft = cv2.GaussianBlur(full, (0, 0), 6, sigmaY=14)
    share = cv2.GaussianBlur(h.astype(np.float32), (0, 0), 4)[..., None]
    full = np.where(h[..., None], full, soft)
    full = (full * share + soft * (1 - share))[:, 120:-120]
    # But a hand leaves its shadow and its outline: from there up it's the folds below it, once more upside down. And under the seam
    # of the hem, where the painted edge waves, the cloth from above the seam.
    end = {"skirt_short": .66, "skirt_long": .40}[name]
    i = np.arange(ROUND)
    i = np.minimum(i, ROUND - i)[None]
    y = v[:, None] + .02 * np.sin(i / 23.)
    arm = smooth(190, 235, i) * smooth(560, 515, i) * smooth(end + .03, end - .03, y)
    hem = smooth(.944, .950, v)[:, None] * np.ones((1, ROUND))
    x = np.broadcast_to(np.arange(ROUND, dtype=np.float32), arm.shape)
    again = lambda to: cv2.remap(full.astype(np.float32), x, np.broadcast_to(to * (DOWN - 1), arm.shape).astype(np.float32), cv2.INTER_LINEAR)
    full = full * (1 - arm[..., None]) + again(end + .02 + (end - v[:, None]).clip(0) * .22 / end) * arm[..., None]
    full = full * (1 - hem[..., None]) + again(.905 - (v[:, None] - .944).clip(0)) * hem[..., None]
    # Broad shadows towards the painted outlines aren't the cloth's own.
    light = full.mean(-1)
    pad = lambda m: np.concatenate([m[:, -400:], m, m[:, :400]], 1)
    broad = cv2.GaussianBlur(pad(light), (0, 0), 85, sigmaY=60)[:, 400:-400]
    full = full * (np.median(light) / broad)[..., None] ** .85
    light = full.mean(-1)
    fold = cv2.GaussianBlur(pad(light), (0, 0), 7, sigmaY=30)[:, 400:-400] - cv2.GaussianBlur(pad(light), (0, 0), 48, sigmaY=50)[:, 400:-400]
    fold = np.clip(fold / (np.percentile(abs(fold), 90) + 1e-6), -1.4, 1.1)
    return full, fold, outline, s.P.metre


def hangs(name, body, ring, cloud, k, low, room):
    """Rows of cloth below a ring of places, on somebody who stands at rest: as wide beyond what is under them as painted, with folds."""
    _, fold, outline, metre = unrolled(name)
    c = CUT[name]
    a, ways = turns()
    mid = (ring.min(0) + ring.max(0)) / 2
    top = ring[:, 1].mean()
    v = np.linspace(0, 1, c["rows"] + 1)
    v = v ** .9
    ys = top + (low - top) * v
    far = slices(cloud, mid[[0, 2]], ys, ways, .012 * k)
    # How far it stands off her, painted. The same on everybody, by size.
    off = np.stack([np.interp(v, np.linspace(0, 1, DOWN), e) for e in painted_off(name)], 1)
    side = abs(np.sin(a))
    need = np.where(np.cos(a) > 0, off[:, :1], off[:, 1:2]) * (1 - side ** 2) + off[:, 2:] * side ** 2
    r0 = ((ring - mid)[:, [0, 2]] * ways).sum(1)
    r = far + need * k + room
    # Never narrower on the way down.
    r[0] = r0
    for i in range(1, len(r)):
        r[i] = np.maximum(r[i], r[i - 1] + (.004 * k if i < 3 else .001))
    r = ndimage.gaussian_filter(r, (.7, 1.6), mode=("nearest", "wrap"))
    r[0] = r0
    at = [np.broadcast_to(v[:, None] * (DOWN - 1), r.shape), np.broadcast_to(np.arange(COLUMNS) * ROUND / COLUMNS, r.shape)]
    f = ndimage.map_coordinates(fold, at, order=1, mode="grid-wrap")
    r = r + f * c["deep"] * k * smooth(0, .75, v)[:, None] ** .8
    rows = np.stack([mid[0] + r * ways[:, 0], np.broadcast_to(ys[:, None], r.shape), mid[2] + r * ways[:, 1]], -1)
    rows[0] = ring
    return rows


@lru_cache(None)
def painted_off(name):
    """How far a painted skirt stands off her legs in front, behind and at the side, by height."""
    _, _, outline, metre = unrolled(name)
    b = W.base("human_f")
    q = W.sprinkle(b.p, b.tris[(b.arm < .3)[b.tris].all(1)], size=.004)[0]
    c = CUT[name]
    low = {"skirt_short": .535, "skirt_long": .165}[name]
    ys = np.linspace(BAND[1], low, 24)
    a, ways = turns()
    far = slices(q, np.zeros(2), ys, ways, .012)
    at = lambda e: np.interp(np.linspace(0, 1, 24), np.linspace(0, 1, DOWN), e)
    half = at(outline["front"][1]) * metre
    deep = at(outline["side"][1]) * metre
    x = far[:, [COLUMNS // 4, 3 * COLUMNS // 4]].mean(1)
    z = (far[:, 0] + far[:, COLUMNS // 2]) / 2
    f, s = np.clip(deep - z, .004, .16), np.clip(half - x, .004, .13)
    big = np.linspace(0, 1, DOWN)
    even = lambda e: np.interp(big, np.linspace(0, 1, 24), ndimage.gaussian_filter1d(np.maximum.accumulate(e * .999), 1.5))
    return even(f), even(f), even(s)


def band(name):
    """The band alone, on her as painted: rows of places from inside its top down to where the cloth begins."""
    b = W.base("human_f")
    q = W.sprinkle(b.p, b.tris[(b.arm < .3)[b.tris].all(1)], size=.0035)[0]
    _, ways = turns()
    mid = np.array([0, 0, np.median(q[abs(q[:, 1] - 1.01) < .02, 2])])
    ys = np.array([BAND[0] - .010, BAND[0], BAND[0] - .003, (BAND[0] + BAND[1]) / 2, BAND[1]])
    out = np.array([.001, .0045, .0075, .0085, .0090])
    r = slices(q, mid[[0, 2]], ys, ways, .008)
    r = np.maximum(r, r[1]) * .6 + r * .4
    r = ndimage.gaussian_filter1d(r, 1.2, axis=1, mode="wrap") + out[:, None]
    return np.stack([mid[0] + r * ways[:, 0], np.broadcast_to(ys[:, None], r.shape), mid[2] + r * ways[:, 1]], -1), out


def button(at, out, size=.0076):
    """A round button of horn: places and triangles. at: its middle on the cloth."""
    out = W.unit(out)
    x = W.unit(np.cross([0, 1., 0], out))
    y = np.cross(out, x)
    a = np.arange(9) * 2 * np.pi / 9
    ring = lambda r, h: at + out * h + r * (np.cos(a)[:, None] * x + np.sin(a)[:, None] * y)
    p, t, _, _ = W.sewn(np.array([ring(size * .4, .0030), ring(size, .0040), ring(size * 1.03, -.0010)]))
    t = np.r_[t, [[0, i, i + 1] for i in range(1, 8)]]
    m = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    flip = (m * (p[t].mean(1) - at + out * .004)).sum(1) < 0
    t[flip] = t[flip][:, ::-1]
    return p, t


def on_band(rings, j, y):
    """A place on the band, y of the way down it, and which way it faces there."""
    line = rings[2:5]
    at = lambda i: np.array([np.interp(y * 2, [0, 1, 2], line[:, i % COLUMNS, c]) for c in range(3)])
    way = np.cross(at(j + 1) - at(j - 1), line[0, j] - line[2, j])
    return at(j), W.unit(way * np.sign(way @ ((at(j) - rings[2].mean(0)) * [1, 0, 1])))


def under_her(body, low, dressed=True):
    """What a skirt hangs round: the skin and the linen from the waist to its hem, as many places with weights."""
    _, (p, t, uv, flag, limb, deep) = W.under(body)
    to, _, w, k, new = W.stand(body)
    tris = W.BODIES["tris"].astype(int)
    ok = (to[tris][..., 1].max(1) < new["Hips"][1] + .24 * k) & (to[tris][..., 1].min(1) > max(low - .10 * k, new["BootL"][1] + .02 * k)) & (W.BODIES["arm"][tris].max(1) < .3)
    q, _, ws = W.sprinkle(to, tris[ok], size=.011 * k, extra=(w,))
    # Linen is thicker than skin, and a boot than a shin.
    n = W.sprinkle(to, tris[ok], W.normals(to, tris), size=.011 * k)[1]
    boot = float(W.BODIES[body + "_boots"])
    if dressed and boot:
        q = q + n * (.016 * k * (q[:, 1] < boot + .03 * k))[:, None]
    if not dressed:
        return q, ws / ws.sum(1, keepdims=True)
    lin = p[t[flag[:, 1] == 1]].reshape(-1, 3)
    lin = lin[lin[:, 1] < new["Hips"][1] + .2 * k]
    q = q + n * (.008 * k * (q[:, 1] > lin[:, 1].min()))[:, None]
    return q, ws / ws.sum(1, keepdims=True)


def skirt(name):
    g = W.Garment(name, "Pants", name, on="human_f", who=W.WOMEN, open_below=True)
    c = CUT[name]
    a, ways = turns()
    b = W.base("human_f")
    top, out = band(name)
    around = np.linalg.norm(np.diff(np.r_[top[-1], top[-1][:1]], axis=0), axis=1).sum()

    def flat(p, t, corner, v):
        """Laid out by how far round and how far down each place is, in metres of the band: finish() reads that again."""
        return np.stack([np.tile(np.linspace(0, 1, COLUMNS + 1), len(v)), np.repeat(v, COLUMNS + 1)], 1)
    p, t, corner, _ = W.sewn(top)
    t, corner = W.facing(p, t, corner, top.mean((0, 1)))
    uv = flat(p, t, corner, np.array([.012, .002, 0, -.026, -.053])) * [around * 1.15, 1.6]
    g.add(p, t, corner, uv, gap=np.repeat(out * .8, COLUMNS), arm=0, reach=.06, stiff=.8, hang=.35, **CLOTH)
    # What hangs, on her as she is painted.
    cloud = W.sprinkle(b.p, b.tris[(b.arm < .3)[b.tris].all(1)], size=.004)[0]
    low = {"skirt_short": .535, "skirt_long": .165}[name]
    rows = hangs(name, "human_f", top[-1], cloud, 1., low, .006)
    turned = lambda rows, k: np.concatenate([rows, rows[-1:] + inward(rows) * .012 * k + [0, .004 * k, 0], (rows[-1:] + rows[-2:-1]) / 2 + inward(rows) * .007 * k])
    all_ = turned(rows, 1.)
    p, t, corner, _ = W.sewn(all_)
    t, corner = W.facing(p, t, corner, np.array([0, .6, 0]))
    long = BAND[1] - low
    v = np.linspace(0, 1, c["rows"] + 1) ** .9
    wide = np.linalg.norm(np.diff(np.r_[rows[-1], rows[-1][:1]], axis=0), axis=1).sum()
    uv = flat(p, t, corner, np.r_[-v * long, -long - .006, -long - .012]) * [(wide * .7 + around * .3), 1]
    g.add(p, t, corner, uv, gap=-1, arm=0, rim=(t.max(1) >= len(rows) * COLUMNS).astype(float), **CLOTH)
    n0 = len(top) * COLUMNS
    # Two buttons on her left, in front.
    spots = []
    j = int(round(COLUMNS * (.5 + .118)))                    # Turns go from behind over her right.
    for y in (.27, .73):
        q, way = on_band(top, j, y)
        p, t = button(q + way * .0022, way)
        spots.append((len(g.p), len(p), j, y))
        g.add(p, t, gap=-1, arm=0, own=(.33, .26, .19), rough=.55, dense=1.3, crease=40)
    g.where = dict(around=around * 1.15, wide=wide * .7 + around * .3, long=long)

    alone = W.Garment(name, "Pants", name, on="human_f")     # The band by itself is carried over as anything else is.
    p, t, corner, uv = W.sewn(top)
    t, corner = W.facing(p, t, corner, top.mean((0, 1)))
    alone.add(p, t, corner, uv, gap=np.repeat(out * .8, COLUMNS), arm=0, reach=.06, stiff=.8, hang=.35)
    alone.one = W.together(alone.p)
    alone.over = {"hose": lambda g_: np.repeat(np.array([-9, .0005, .003, .004, .004]), COLUMNS)}

    def fit(body):
        k, new = W.stand(body)[3:]
        v0, w0 = W.fitted(alone, body)
        rings = v0.reshape(len(top), COLUMNS, 3)
        # A band is one straight piece of cloth, whatever navel or crease is under it.
        rings[..., 1] = ndimage.gaussian_filter1d(rings[..., 1], 5, axis=1, mode="wrap")
        r = np.hypot(*((rings - rings.mean((0, 1)))[..., [0, 2]]).transpose(2, 0, 1))
        to = np.maximum(ndimage.gaussian_filter1d(r, 2, axis=1, mode="wrap"), r)
        rings[1:, :, [0, 2]] = (rings.mean((0, 1))[[0, 2]] + (rings[..., [0, 2]] - rings.mean((0, 1))[[0, 2]]) * (to / r)[..., None])[1:]
        v0 = rings.reshape(-1, 3)
        low_ = c["low"](new, k)
        q, qw = under_her(body, low_)
        rows = hangs(name, body, rings[-1], q, k, low_, .010 * k)
        held = w0.reshape(len(top), COLUMNS, -1)[-1]
        gap = (.008 + c["room"] * np.linspace(0, 1, len(rows)) ** 2) * k
        w, *g.told_ = swung(body, rows, held, q, qw, gap)
        w = w.reshape(len(rows), COLUMNS, -1)
        g.hung = body, np.concatenate([rings[1:-1], rows]), np.concatenate([w0.reshape(len(top), COLUMNS, -1)[1:-1], w])
        out_p = [v0, turned(rows, k).reshape(-1, 3)]
        out_w = [w0, w.reshape(-1, w.shape[-1]), w[-1], (w[-1] + w[-2]) / 2]
        for at, n, j, y in spots:
            m, way = on_band(rings, j, y)
            out_p.append(button(m + way * .0022 * k, way, .0076 * (.4 + .6 * k))[0])
            out_w.append(np.tile(w0.reshape(len(top), COLUMNS, -1)[3, j], (n, 1)))
        return np.concatenate(out_p), np.concatenate(out_w)
    g.fit = fit
    g.told["tops"] = tops()

    def tucks(body, v):
        """How far it is off her hips, or off both her thighs in one."""
        k = W.stand(body)[3]
        n = len(top) * COLUMNS
        out_ = np.zeros(len(v))
        out_[:n] = np.maximum(W.under(body)[0]["skin"].out(v[:n])[0] - .0035 * k, 0)
        m = (len(all_)) * COLUMNS
        rows = v[n:n + m].reshape(-1, COLUMNS, 3)
        mid = (rows[0].min(0) + rows[0].max(0)) / 2
        q, _ = under_her(body, rows[..., 1].min(), False)
        far = slices(q, mid[[0, 2]], rows[..., 1].mean(1), ways, .012 * k)
        r = ((rows - mid)[..., [0, 2]] * ways).sum(-1)
        need = np.maximum(r - far - .001 * k, 0)
        need[-2:] = need[-3]                                  # What is turned in goes with the hem.
        out_[n:n + m] = need.ravel()
        out_[n + m:] = .02 * k                                # The buttons.
        return out_
    g.tucks = tucks

    def light(v, n):
        """What is turned in at the waist and the hem faces as the outside beside it does, or it would come out where that draws in."""
        n = n.reshape(-1, 3, 3).copy()
        whole = W.normals(v, g.tris[outer])
        of = np.arange(len(v))
        of[:COLUMNS] += 2 * COLUMNS
        of[COLUMNS:2 * COLUMNS] += COLUMNS
        last = len(top) * COLUMNS + len(rows0) * COLUMNS
        for i in range(2):
            of[last + i * COLUMNS:last + (i + 1) * COLUMNS] -= (i + 1) * COLUMNS
        n[~outer] = W.unit(whole[of[g.tris[~outer]]])
        return n.reshape(-1, 3)
    rows0 = rows
    c_ = g.tris
    outer = ~((c_ < 2 * COLUMNS).any(1) | ((c_ >= n0 + len(rows) * COLUMNS) & (c_ < n0 + len(all_) * COLUMNS)).any(1))
    g.light = light

    def hide(body, mid, v):
        """The skin and linen that would come through the cloth at any step. All the rest of them stays, whoever looks from below."""
        who, rows, w = g.hung
        assert who == body
        p, t, held, _ = shape(W.A / "under" / (body + ".glb"))
        _, _, _, k, new = W.stand(body)
        low = rows[-1, :, 1].min()
        one = W.together(p, 4)
        some = (p[:, 1] < rows[0, :, 1].min() - .004 * k) & (p[:, 1] > low + c["stays"] * k) & (held[:, -1] < .15) & (held[:, [i for i, n in enumerate(W.NAMES) if n.startswith(("Hand", "Elbow", "Arm", "Roll"))]].sum(1) < .1)
        bad = np.zeros(one.max() + 1, bool)
        bad[one[np.nonzero(some)[0][pokes(body, p[some], held[some, :-1], rows, w, .0035 * k)]]] = True
        near = W.links(t, len(p), one)
        bad = (near @ bad.astype(float) > 0) | bad                            # And those beside them.
        inside = np.zeros(len(p), bool)
        inside[some] = True
        # And the waistband of her linen, which is as high as this one.
        y = p[t][..., 1]
        sort = W.under(body)[1][3][:, 1]
        # Nor the outside of her shorts: under a shirt the skirt is slimmer than they are. Between her legs they stay.
        q, _ = under_her(body, low, False)
        mid_ = (rows[0].min(0) + rows[0].max(0)) / 2
        ys = np.linspace(low, rows[0, :, 1].max(), 40)
        far = slices(q, mid_[[0, 2]], ys, ways, .012 * k)
        d = p - mid_
        turn = (np.pi - np.arctan2(d[:, 0], -d[:, 2])) / (2 * np.pi) * COLUMNS
        edge = ndimage.map_coordinates(far, [np.interp(p[:, 1], ys, np.arange(40)), turn % COLUMNS], order=1, mode="grid-wrap")
        outside = np.hypot(d[:, 0], d[:, 2]) > edge - .008 * k
        return outside[t].any(1) & (sort == 1) & inside[t].all(1) | (bad[one] & inside)[t].any(1) & inside[t].all(1) | (sort == 1) & (y.max(1) < rows[0, :, 1].max() + .03 * k) & (y.max(1) > rows[0, :, 1].min() - .07 * k)
    g.hide = hide
    g.deep = 1.7
    g.finish = lambda m: colours(g, name, m)
    return g


@lru_cache(None)
def tops():
    """How high everything ends that is worn over a skirt, by its folder and body, at rest. painted: the tunics."""
    out = {}
    for path in [None, *sorted(p.parent for p in W.OUT.glob("*/about.json"))]:
        if path and json.loads((path / "about.json").read_text())["slot"] != "Shirt":
            continue
        told = out[path.name if path else "painted"] = {}
        for body in W.WOMEN:
            _, _, _, k, new = W.stand(body)
            if path:
                p, t, w, _ = shape(path / (body + ".glb"))
                p = p[w[:, [i for i, n in enumerate(W.NAMES) if n[-1] in "LR" and not n.startswith(("Thigh", "Shin", "Boot"))]].sum(1) < .2]
            else:
                p = W.under(body)[0]["tunic"].q
            q = p[(p[:, 1] < new["Hips"][1] + .12 * k) & (abs(p[:, 0]) < abs(new["HandL"][0]) - .02 * k)]
            way = ((np.arctan2(q[:, 0], -q[:, 2]) / (2 * np.pi) + .5) * 24).astype(int) % 24
            low = [q[way == i, 1].min() for i in range(24) if (way == i).any()]
            told[body] = round(float(np.percentile(low, 5 if path else 25)) - .012 * k, 3) if len(low) > 12 and (path or body != "fen_f") else round(new["Hips"][1] + .10 * k, 3)
    return out


def shape(path):
    """A garment that is made already: places, triangles and weights by names' order."""
    data = path.read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    doc, at = json.loads(data[20:20 + size]), 28 + size
    prim = doc["meshes"][0]["primitives"][0]

    def rows(i):
        a, v = doc["accessors"][i], doc["bufferViews"][doc["accessors"][i]["bufferView"]]
        t = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}[a["componentType"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(data, t, a["count"] * n, at + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, n)
    p = rows(prim["attributes"]["POSITION"]).astype(float)
    i, w = rows(prim["attributes"]["JOINTS_0"]).astype(int), rows(prim["attributes"]["WEIGHTS_0"]).astype(float)
    w = w / w.sum(1, keepdims=True)
    names = [doc["nodes"][j]["name"] for j in doc["skins"][0]["joints"]]
    where = np.array([W.NAMES.index(n) if n in W.NAMES else len(W.NAMES) for n in names])            # The last is a tail.
    full = np.zeros((len(p), len(W.NAMES) + 1))
    np.add.at(full, (np.repeat(np.arange(len(p)), 4), where[i.ravel()]), w.ravel())
    return p, rows(prim["indices"]).astype(int).reshape(-1, 3), full, rows(prim["attributes"]["TEXCOORD_0"]) / 65535.


def inward(rows):
    d = rows[-1:] - rows[-1:].mean(1, keepdims=True)
    return -W.unit(d * [1, 0, 1])


def colours(g, name, m):
    """The painter's picture, unrolled, with a weave in it; the band is plain cloth with a seam."""
    full, fold, _, _ = unrolled(name)
    flat, _ = flat_places(g, m)
    group, w = m["group"], g.where
    p = m["place"]
    tone = np.median(full.reshape(-1, 3), 0)
    weave = 1 + .020 * noise(p, .004, 31) + .025 * noise(p * [1, .3, 1], .012, 32) + .02 * noise(p, .05, 33)
    i = group == 2
    u, v = (flat[..., 0] / w["wide"]) % 1., -flat[..., 1] / w["long"]
    at = [v[i].clip(0, 1) * (DOWN - 1), u[i] * ROUND]
    look = np.stack([ndimage.map_coordinates(full[..., c], at, order=1, mode="grid-wrap") for c in range(3)], -1)
    m["colour"][i] = look * weave[i][:, None]
    deep = (v[i] - .0) * w["long"]
    # Dark right under the band, where it is gathered.
    m["colour"][i] *= (1 - .30 * smooth(.010, 0, deep))[:, None]
    m["raise"][i] = .8
    i = group == 1
    y = flat[..., 1] / 1.6
    c = tone * 1.0 * (weave + .05 * noise(p * [.35, 1, .35], .012, 34))[..., None]
    line = lambda at, wide=.0007: smooth(wide * 2, wide, abs(y - at))
    dash = np.sin(flat[..., 0] * 2 * np.pi / .0075) > -.3
    c = c * (1 - .28 * (line(-.005) + line(-.047)) * dash - .35 * smooth(-.0505, -.053, y) - .22 * smooth(-.0015, .001, y))[..., None]
    # Where it laps over, by the buttons.
    x = flat[..., 0] / w["around"] - .5
    c = c * (1 - .45 * smooth(.0020, .0008, abs((x - .142) * w["around"])))[..., None]
    m["colour"][i] = c[i]
    m["colour"][~np.isin(group, (1, 2))] *= (1 + .15 * noise(p, .004, 35))[~np.isin(group, (1, 2))][:, None]
    # Unbleached: a healer's linen is the only white there is.
    j = m["own"] == 0
    m["colour"][j] = m["colour"][j] * [.90, .865, .79]


def skirt_short():
    return skirt("skirt_short")


def skirt_long():
    return skirt("skirt_long")


GARMENTS = [skirt_short, skirt_long]
