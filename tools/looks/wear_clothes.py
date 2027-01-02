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
from scipy.spatial import cKDTree

import wear as W
from under_fit import smooth
from wear_mail import COL, edges, flat_places, halved, laid, other, put, rim_far
from wear_moves import hull_far, pokes, slices, swung
from wear_paint import sheet as painting, swollen
from wear_plate import noise, skull

CLOTH = dict(dye=1, rough=.93, crease=100.)
ARMS = [i for i, n in enumerate(W.NAMES) if n[-1] in "LR" and not n.startswith(("Thigh", "Shin", "Boot"))]      # Fingers and all.
ROUND, DOWN = 1440, 512                                  # The unrolled picture: turns from behind over his right, and heights.


# ---------------------------------------------------------------- the skirts

BAND = 1.043, .990                                        # Her waistband as painted: its top and where the cloth begins.
# top, hem: from where to where it hangs on her as painted. arm: how far down the picture a hand hangs before it. low: its hem on anybody.
# thighs: how far above its hem they are still seen. A dress has its own line (wear_dress.py).
CUT = {"skirt_short": dict(rows=13, deep=.0125, stays=-.015, room=.026, top=BAND[1], hem=.535, arm=.66, seam=.944, thighs=.030, low=lambda new, k: new["ShinL"][1] + .066 * k),
       "skirt_long": dict(rows=17, deep=.0155, stays=.07, room=.016, top=BAND[1], hem=.165, arm=.40, seam=.944, thighs=.30, low=lambda new, k: new["BootL"][1] + .075 * k)}
COLUMNS = 72


def turns(n=COLUMNS):
    """Ways round, from behind on over her right, and flat arrows for them: what W.sewn() wants."""
    a = np.pi - np.arange(n) * 2 * np.pi / n
    return a, np.stack([np.sin(a), -np.cos(a)], 1)


@lru_cache(None)
def unrolled(name):
    """The painted skirt laid out flat below its band: colours (DOWN, ROUND, 3), and how far out its folds stand, -1 to 1 or so.
    Also how far from the middle it is painted, by height and way."""
    s, c_ = painting(name, "human_f"), CUT[name]
    a, _ = turns(ROUND)
    got, weight = np.zeros((DOWN, ROUND, 3)), np.zeros((DOWN, ROUND))
    v = np.linspace(0, 1, DOWN)
    outline = {}
    for view in ("front", "side", "back"):
        x, y = s.metres(view)
        lab = s.lab
        cloth = s.own[view] & (lab[..., 1] < 7.5) & (lab[..., 0] > 40) & (y > .10) & (y < c_["top"] - .004)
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
        first = s.P.marks["sole"] - c_["top"] / s.P.metre + s.slid[view][1] + 6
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
    end, seam = c_["arm"], c_["seam"]
    i = np.arange(ROUND)
    i = np.minimum(i, ROUND - i)[None]
    y = v[:, None] + .02 * np.sin(i / 23.)
    arm = smooth(190, 235, i) * smooth(560, 515, i) * smooth(end + .03, end - .03, y)
    hem = smooth(seam, seam + .006, v)[:, None] * np.ones((1, ROUND))
    x = np.broadcast_to(np.arange(ROUND, dtype=np.float32), arm.shape)
    again = lambda to: cv2.remap(full.astype(np.float32), x, np.broadcast_to(to * (DOWN - 1), arm.shape).astype(np.float32), cv2.INTER_LINEAR)
    full = full * (1 - arm[..., None]) + again(end + .02 + (end - v[:, None]).clip(0) * .22 / end) * arm[..., None]
    full = full * (1 - hem[..., None]) + again(seam - .039 - (v[:, None] - seam).clip(0)) * hem[..., None]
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
    ys = np.linspace(c["top"], c["hem"], 24)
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


def under_her(body, low, dressed=True, high=.24):
    """What a skirt hangs round: the skin and the linen from the waist to its hem, as many places with weights."""
    _, (p, t, uv, flag, limb, deep) = W.under(body)
    to, _, w, k, new = W.stand(body)
    tris = W.BODIES["tris"].astype(int)
    ok = (to[tris][..., 1].max(1) < new["Hips"][1] + high * k) & (to[tris][..., 1].min(1) > max(low - .10 * k, new["BootL"][1] + .02 * k)) & (W.BODIES["arm"][tris].max(1) < .3)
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
    low = c["hem"]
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
        need = np.maximum(r - far + .005 * k, 0)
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
        # Where it goes slim under a shirt it goes straight in, all folds alike, or one would cross the next.
        m_ = len(all_)
        grid_ = v[n0:n0 + m_ * COLUMNS].reshape(m_, COLUMNS, 3)
        out_ = W.unit((grid_ - grid_.mean(1, keepdims=True)) * [1, 0, 1])
        share = np.zeros(len(v))
        share[n0:n0 + m_ * COLUMNS] = np.repeat(np.r_[.92 * smooth(.95, .55, np.linspace(0, 1, m_ - 2)), 0, 0], COLUMNS)
        flat_ = np.zeros_like(v)
        flat_[n0:n0 + m_ * COLUMNS] = out_.reshape(-1, 3)
        one_ = W.unit(whole)
        whole = np.where(share[:, None] > 0, W.unit(one_ * (1 - share)[:, None] + flat_ * share[:, None]), one_)
        hangs_ = (g.face["group"] == 2) & outer
        n[hangs_] = whole[g.tris[hangs_]]
        n[~outer] = W.unit(whole[of[g.tris[~outer]]])
        return n.reshape(-1, 3)
    rows0 = rows
    c_ = g.tris
    outer = ~((c_ < 2 * COLUMNS).any(1) | ((c_ >= n0 + len(rows) * COLUMNS) & (c_ < n0 + len(all_) * COLUMNS)).any(1))
    g.light = light

    g.hide = lambda body, mid, v: inside(name, body, g.hung)
    g.deep = 1.7
    g.spares = hands
    g.finish = lambda m: colours(g, name, m)
    return g


def inside(name, body, hung):
    """The skin and linen that would come through the cloth at any step. All the rest of them stays, whoever looks from below.
    A Frosk's stride takes her feet out in front of a long hem: without her shins they would float."""
    c, (who, rows, w) = CUT[name], hung
    assert who == body
    p, t, held, _ = shape(W.A / "under" / (body + ".glb"))
    _, _, _, k, new = W.stand(body)
    low = rows[-1, :, 1].min()
    one = W.together(p, 4)
    some = (p[:, 1] < rows[0, :, 1].min() - .004 * k) & (p[:, 1] > low + (c["stays"] + (.22 if c["thighs"] > .1 and body == "thoom_f" else 0)) * k) & (held[:, -1] < .15) & (held[:, ARMS].sum(1) < .1)
    bad = np.zeros(one.max() + 1, bool)
    bad[one[np.nonzero(some)[0][pokes(body, p[some], held[some, :-1], rows, w, .0035 * k)]]] = True
    near = W.links(t, len(p), one)
    bad = (near @ bad.astype(float) > 0) | bad                            # And those beside them.
    within = np.zeros(len(p), bool)
    within[some] = True
    # And the waistband of her linen, which is as high as this one.
    y = p[t][..., 1]
    sort = W.under(body)[1][3][:, 1]
    # Nor the outside of her shorts: under a shirt the skirt is slimmer than they are. Between her legs they stay.
    q, _ = under_her(body, low, False)
    ways = turns()[1]
    mid_ = (rows[0].min(0) + rows[0].max(0)) / 2
    ys = np.linspace(low, rows[0, :, 1].max(), 40)
    far = slices(q, mid_[[0, 2]], ys, ways, .012 * k)
    d = p - mid_
    turn = (np.pi - np.arctan2(d[:, 0], -d[:, 2])) / (2 * np.pi) * COLUMNS
    edge = ndimage.map_coordinates(far, [np.interp(p[:, 1], ys, np.arange(40)), turn % COLUMNS], order=1, mode="grid-wrap")
    outside = np.hypot(d[:, 0], d[:, 2]) > edge - .008 * k
    high = p[:, 1] > low + c["thighs"] * k          # And of her thighs, for the same reason.
    return outside[t].any(1) & ((sort == 1) | high[t].all(1)) & within[t].all(1) | (bad[one] & within)[t].any(1) & within[t].all(1) | (sort == 1) & (y.max(1) < rows[0, :, 1].max() + .03 * k) & (y.max(1) > rows[0, :, 1].min() - .07 * k)


@lru_cache(None)
def tops():
    """How high everything ends that is worn over a skirt, by its folder and body, at rest. painted: the tunics."""
    out = {}
    for path in [None, *sorted(p.parent for p in W.OUT.glob("*/about.json"))]:
        if path and ((told := json.loads((path / "about.json").read_text()))["slot"] != "Shirt" or told.get("dress") or not all((path / (b + ".glb")).exists() for b in W.WOMEN)):
            continue
        told = out[path.name if path else "painted"] = {}
        for body in W.WOMEN:
            _, _, _, k, new = W.stand(body)
            if path:
                p, t, w, _ = shape(path / (body + ".glb"))
                p = p[w[:, ARMS].sum(1) < .2]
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


# ---------------------------------------------------------------- the quilted coat

LOW, HIPS_, SLEEVE = .628, 1.03, .905                     # Its hem, where it begins to hang, and how high the sleeves end on the drawn arm.
AROUND = 48


def below_the_waist(body, low):
    """What a coat hangs round: skin, linen and the plain trousers, as places with weights."""
    p, t, held, _ = shape(W.A / "under" / (body + ".glb"))
    _, _, _, k, new = W.stand(body)
    sort = W.under(body)[1][3][:, 1]
    arm = held[:, ARMS].sum(1)
    ok = (sort < 4) & (held[t][..., -1].max(1) < .1) & (arm[t].max(1) < .1)
    y = p[t][..., 1]
    ok &= (y.max(1) < new["Hips"][1] + .24 * k) & (y.min(1) > max(low - .10 * k, new["BootL"][1]))
    q, _, w = W.sprinkle(p, t[ok], size=.011 * k, extra=(held[:, :-1],))
    return q, w / w.sum(1, keepdims=True)


def quilted_coat():
    b = W.base()
    p, y = b.p, b.p[:, 1]
    # The neck is cut close round it, where the collar's foot will lie.
    mid = np.array([0, np.median(p[(abs(y - 1.49) < .01) & (b.arm < .1), 2])])
    round_ = W.round_the(p[b.arm < .1], mid, 1.490, 72, .010)
    d = p[:, [0, 2]] - mid
    a = np.arctan2(d[:, 0], -d[:, 1]) % (2 * np.pi)
    near = np.hypot(*d.T) - np.interp(a, np.arange(73) * np.pi / 36, np.r_[round_, round_[0]]) - .006
    low = 1.482 - .034 * ((1 + np.cos(a)) / 2) ** 2
    f = np.minimum(np.where(b.arm > .5, y - SLEEVE, y - HIPS_), np.maximum(near, low - y))
    q, t, c, uv, cut, (n, arm, along) = W.clipped(p, b.tris, b.corner, b.uvs, f, (b.n, b.arm, b.along))
    keep = W.joined_up(q, t, 1)
    t, c = t[keep], c[keep]
    pit = (q[:, 1] < 1.365) & (q[:, 1] > 1.26) & (abs(q[:, 0]) < .195) & (arm > .15) & (arm < .85)
    gap = np.where(pit, .006, .0115 + .001 * smooth(.3, .7, arm) - .003 * smooth(1.7, 1.95, along) * smooth(.4, .7, arm))
    q = W.relaxed(q + n * gap[:, None], t, b.skin, gap, 34)
    q = swollen(q, t, "mail", part="trunk", only=smooth(.45, .15, arm) * .8)
    q = W.relaxed(q, t, b.skin, gap, 8, .35)
    # The armhole is one clean cut, and each side is the other's mirror.
    one = W.together(q)
    hole = np.zeros(one.max() + 1)
    hole[one] = arm
    near = W.links(t, len(q), one)
    for _ in range(12):
        hole = .5 * hole + .5 * (near @ hole)
    parts, sleeve = [], []
    for s_, many in ((-1, 1000), (1, 480)):
        a_, b_, _, _, _, more = W.clipped(q, t, t, q[:, :2], s_ * (hole[one] - .52), (arm, gap))
        a_, b_, more = halved(a_, b_, many, *more)
        n_ = sum(len(x[0]) for x in parts)
        parts.append((a_, b_ + n_, np.maximum(more[0], .001 * (s_ > 0)), more[1]))
        sleeve.append(np.full(len(b_), s_ > 0))
    q, t, arm, gap = (np.concatenate([x[i] for x in parts]) for i in range(4))
    sleeve = np.concatenate(sleeve)
    g = W.Garment("quilted_coat", "Shirt", "mail", over={"hose": lambda g: np.where(g.of["arm"] > .3, -9, .006)})
    g.kind = {}
    # Laid out flat as it would be cut: a front, two halves of a back that meet behind, and one sleeve for both sides.
    rest = W.Garment("rest", "Shirt", "mail")
    rest.add(q, t, gap=gap, arm=arm)
    rest = W.moved(rest, "human_m")[0]
    mid_ = q[t].mean(1)
    face = W.unit(np.cross(q[t[:, 1]] - q[t[:, 0]], q[t[:, 2]] - q[t[:, 0]]))
    side, behind = np.sign(mid_[:, 0]), face[:, 2] > 0
    key = np.zeros_like(t)
    for j in range(3):
        v = t[:, j]
        under = (q[v, 1] < 1.30) & (abs(q[v, 0]) > .02)
        key[:, j] = v * 4 + np.where(under & ~behind, np.where(q[v, 0] > 0, 1, 2), np.where(behind, np.where(side > 0, 1, 2), 0))
    trunk = ~sleeve
    corner, flat = laid(q, t[trunk], key[trunk], np.tile([0, 1., 0], (trunk.sum(), 1)), lambda x: (abs(x[:, 0]) < .07) & (x[:, 2] > 0), rest)
    put(g, q, t[trunk], corner, flat, "trunk", gap=gap * .85, arm=arm, **CLOTH)
    shoulder, elbow = b.joints[0], b.joints[1]
    axis = W.unit(shoulder - elbow)
    i = np.nonzero(sleeve & (side > 0))[0]
    line = np.stack([np.interp(q[:, 1], b.joints[::-1, 1], b.joints[::-1, j]) for j in range(3)], 1)       # It hangs from shoulder, elbow and wrist.
    off = q - line
    key = t[i] * 2 + np.where(off[t[i], 0] > 0, 0, (off[t[i]].mean(1)[:, 2] > 0)[:, None])
    way = np.where(mid_[i, 1:2] > elbow[1], axis, W.unit(elbow - b.joints[2])) + np.array([-1., 0, 0]) * (2.5 * smooth(.25, .85, abs(face[i][:, 1])) * smooth(elbow[1] + .1, shoulder[1], mid_[i, 1]))[:, None]
    cc, uu = laid(q, t[i], key, way, lambda x: x[:, 1] < 1.29, rest)
    put(g, q, t[i], cc, uu, "sleeve", gap=gap * .85, arm=arm, **CLOTH)
    other(g)
    edges(g, .016, lambda p: (abs(p[:, 1] - SLEEVE) < .006) & (abs(p[:, 0]) > .15))
    # What hangs, from the hips on.
    loop = W.rim_loop(q, t, (arm < .5) & (abs(q[:, 1] - HIPS_) < .003))
    a = np.pi - np.arange(AROUND) * 2 * np.pi / AROUND
    mid = (loop.min(0) + loop.max(0)) / 2
    have = np.arctan2(loop[:, 0], -(loop[:, 2] - mid[2]))
    i = np.argsort(have)
    ring = np.stack([np.interp(a, np.r_[have[i[-1]] - 2 * np.pi, have[i], have[i[0]] + 2 * np.pi], np.r_[loop[i[-1:], j], loop[i, j], loop[i[:1], j]]) for j in range(3)], 1)
    rows = W.hung(ring + [0, .022, 0], LOW, "mail", rows=9, gap=.022, fall=.35)
    r = rows - rows.mean(1, keepdims=True)
    rows[0] = rows[0] - W.unit(r[0] * [1, 0, 1]) * .004   # It begins a little inside of what it hangs from.
    m = len(rows)
    all_ = np.concatenate([rows, rows[-1:] + inward(rows) * .011 + [0, .001, 0], (rows[-1:] + rows[-2:-1]) / 2 + inward(rows) * .012])
    p2, t2, c2, uv2 = W.sewn(all_)
    uv2[:, 0] *= 34 * QUILT / np.ptp(uv2[:, 0])
    t2, c2 = W.facing(p2, t2, c2, np.array([0, .8, 0]))
    at = g.add(p2, t2, c2, uv2, gap=np.r_[np.linspace(.010, .016, m).repeat(AROUND), np.full(2 * AROUND, .004)], arm=0, hang=np.r_[np.linspace(0, .3, m), .3, .3].repeat(AROUND), reach=.07,
               rim=(t2.max(1) >= m * AROUND).astype(float), **CLOTH)
    g.kind[g.groups] = "skirts"
    stand(b, g, W.Surface(q, t))
    # Five buttons of horn, down to the waist.
    on = cKDTree(q[:, :2] + 9 * (q[:, 2:] > 0))
    nq = W.normals(q, t)
    first = g.p[g.tris[g.face["group"] == 1]]             # The front of the coat, on which they are sewn.
    sewn_on = []
    for high in np.linspace(1.425, 1.075, 5):
        j = on.query([-.004, high], k=6)[1]
        spot, way = q[j].mean(0), W.unit(nq[j].mean(0))
        far, away = W.Surface(q, t).out(spot[None])
        spot = np.array([-.004, high, spot[2]]) + way * .003
        pb, tb = button(spot, way, .0095)
        g.kind[g.groups + 1] = "button"
        tri = np.nonzero(g.face["group"] == 1)[0]
        c_ = first.mean(1)
        sewn_on.append((len(g.p), len(pb), g.tris[tri[np.argmin(((c_ - [-.004, high, 0]) ** 2 * [1, 1, 0]).sum(1) + (c_[:, 2] > 0))]], np.array([-.004, high])))
        g.add(pb, tb, gap=-9, arm=0, rigid=True, own=(.30, .23, .16), rough=.5, dense=1.2, crease=40)

    def mend(body, v, w):
        """The skirts go with the legs, each body's own."""
        k = W.stand(body)[3]
        n = m * AROUND
        own = v[at:at + n].reshape(m, AROUND, 3)
        own = own.copy()
        own[1:, :, 1] = ndimage.gaussian_filter1d(own[1:, :, 1], 3, axis=1, mode="wrap")
        r = own - own.mean(1, keepdims=True)
        far = np.hypot(r[..., 0], r[..., 2])
        wide = np.maximum(ndimage.gaussian_filter(far, (.6, 1), mode=("nearest", "wrap")), far)
        for i in range(4, m):                              # It doesn't draw in again on the way down.
            wide[i] = np.maximum(wide[i], wide[i - 1] * .995)
        wide[0] = far[0]
        own[..., [0, 2]] = own.mean(1, keepdims=True)[..., [0, 2]] + r[..., [0, 2]] * (wide / far)[..., None]
        # Its top lies inside of what it hangs from.
        above = W.Surface(v, g.tris[g.face["group"] == 1])
        for i in (0, 1):
            d, way_ = above.out(own[i])
            much = np.maximum(d + (.005 if i == 0 else .0015) * k, 0) * (abs(d) < .03 * k)
            own[i] -= way_ * much[:, None] * [1, 0, 1]
        q, qw = below_the_waist(body, own[-1, :, 1].min())
        held = w[at:at + AROUND]
        new, *g.told_ = swung(body, own, held, q, qw, (.006 + .012 * np.linspace(0, 1, m)) * k)
        new = new.reshape(m, AROUND, -1)
        full = np.concatenate([own, own[-1:] + inward(own) * .011 * k, (own[-1:] + own[-2:-1]) / 2 + inward(own) * .012 * k])
        v, w = v.copy(), w.copy()
        v[at:at + len(p2)] = full.reshape(-1, 3)
        w[at:at + len(p2)] = np.concatenate([new, new[-1:], (new[-1:] + new[-2:-1]) / 2]).reshape(-1, w.shape[1])
        front_ = W.sprinkle(v, g.tris[g.face["group"] == 1], size=.003 * k)
        for a_, n_, tri, spot in sewn_on:                  # Wherever that place of the cloth went.
            u = g.p[tri][:, :2]
            share = np.linalg.solve(np.c_[u, np.ones(3)].T, np.r_[spot, 1]).clip(0, 1)
            share = share / share.sum()
            here = share @ v[tri]
            fold = np.linalg.norm(front_[0] - here, axis=1) < .030 * k      # It lies across a fold, not in it.
            way_ = W.unit(front_[1][fold].mean(0) * [.3, .5, 1])
            here = here + way_ * np.percentile((front_[0][np.linalg.norm(front_[0] - here, axis=1) < .012 * k] - here) @ way_, 90)
            v[a_:a_ + n_] = button(here + way_ * .0012 * k, way_, .0095 * (.4 + .6 * k))[0]
            w[a_:a_ + n_] = share @ w[tri]
        g.hung = body, own, new
        return v, w
    g.mend = mend
    g.face["dye"] = (g.face["own"] == 0).astype(float)

    def hide(body, mid, v):
        """What comes through the skirts, all round the seam at the waist, and whatever has the coat right on it well inside its edges."""
        p, t, held, _ = shape(W.A / "under" / (body + ".glb"))
        k, new = W.stand(body)[3:]
        rows = g.hung[1]
        arm, y = held[:, ARMS].sum(1), p[:, 1]
        waist = (arm < .1) & (y < rows[0, :, 1].max() + .07 * k) & (y > rows[1, :, 1].min() - .06 * k)
        cloth = np.isin(g.face["group"], [n for n, x in g.kind.items() if x in ("trunk", "sleeve")])
        q = W.sprinkle(v, g.tris[cloth], size=.006 * k)[0]
        near = cKDTree(q).query(p)[0] < .022 * k
        ends = np.concatenate([v[i] for i in (np.nonzero(abs(g.p[:, 1] - SLEEVE) < .012)[0], g.tris[g.face["group"] == [n for n, x in g.kind.items() if x == "collar"][0]].ravel())])
        near &= (cKDTree(ends).query(p)[0] > .030 * k) & (held[:, -1] < .15)
        return shows(body, g.hung) | (waist | near)[t].all(1)
    g.hide, g.hose = hide, True
    g.spares = hands
    g.finish = lambda m: quilted(g, m)
    return g


def hands(body):
    """The triangles of somebody's hands, which hang beside what is on the hips and are never under it."""
    _, t, held, _ = shape(W.A / "under" / (body + ".glb"))
    return held[:, [i for i in ARMS if not W.NAMES[i].startswith(("Arm", "Elbow", "Roll"))]].sum(1)[t].mean(1) > .5


def shows(body, hung):
    """Which triangles of the skin come through something that hangs, in any pose."""
    who, rows, w = hung
    assert who == body
    p, t, held, _ = shape(W.A / "under" / (body + ".glb"))
    k = W.stand(body)[3]
    one = W.together(p, 4)
    arm = held[:, ARMS].sum(1)
    inside = (p[:, 1] < rows[0, :, 1].min()) & (p[:, 1] > rows[-1, :, 1].min() + .03 * k) & (held[:, -1] < .15) & (arm < .1)
    bad = np.zeros(one.max() + 1, bool)
    bad[one[np.nonzero(inside)[0][pokes(body, p[inside], held[inside, :-1], rows, w, .003 * k)]]] = True
    bad = (W.links(t, len(p), one) @ bad.astype(float) > 0) | bad
    return (bad[one] & inside)[t].any(1) & inside[t].all(1)


def stand(b, g, coat):
    """A low padded collar, open a hand's breadth in front."""
    turn = np.radians(np.linspace(9, 351, 41))
    front = (1 + np.cos(turn)) / 2
    mid = np.array([0, np.median(b.p[(abs(b.p[:, 1] - 1.49) < .01) & (b.arm < .1), 2])])
    ring = lambda y: np.interp(np.degrees(turn), np.arange(73) * 5., np.r_[r := W.round_the(b.p[b.arm < .1], mid, y, 72, .010), r[0]])
    r0, r1 = np.minimum(ring(1.490), ring(1.512) + .006), ring(1.520)
    foot, top = 1.482 - .034 * front ** 2, 1.530 - .044 * front ** 1.6
    near = np.minimum(turn, 2 * np.pi - turn)
    top = top - .012 * smooth(np.radians(24), np.radians(9), near)                 # Rounded where it ends.
    at = lambda r, y: np.stack([mid[0] + r * np.sin(turn), np.broadcast_to(y, turn.shape), mid[1] - .012 * front - r * np.cos(turn)], 1)
    rows = np.array([at(r0 + .030, foot - .020), at(r0 * .7 + r1 * .3 + .020, foot * .8 + top * .2), at(r1 + .017, foot * .25 + top * .75), at(r1 + .0135, top + .001), at(r1 + .008, top), at(r1 + .0045, top - .010), at(r0 + .006, foot - .004)])
    d, way = coat.out(rows[1])
    rows[1] += way * np.maximum(.005 - d, 0)[:, None]
    for _ in range(3):                                     # Its foot lies flat on the coat, all round.
        d, way = coat.out(rows[0])
        rows[0] -= way * np.clip(d - .0022, -.02, .02)[:, None]
    rows[0] = ndimage.gaussian_filter1d(rows[0], 1., axis=0, mode="nearest")
    p, t, c, uv = W.sewn(rows, closed=False, flip=True)
    uv[:, 0] *= 1.5
    g.kind[g.groups + 1] = "collar"
    g.add(p, t, c, uv, gap=.004, reach=.05, arm=0, cloaked=False, **{**CLOTH, "crease": 80.})


QUILT = 2 * COL                                          # One channel. laid() makes whole columns meet behind.


def quilted(g, m):
    """Linen stitched in channels that run down it, and buttoned over to one side."""
    p, group = m["place"], m["group"]
    x, y = p[..., 0], p[..., 1]
    of = lambda *kinds: np.isin(group, [k for k, n in g.kind.items() if n in kinds])
    flat, wide = flat_places(g, m)
    u = flat[..., 0] / QUILT
    q = abs(np.sin(np.pi * u)) ** .5
    arm, collar, hangs_ = of("sleeve"), of("collar"), of("skirts")
    body = of("trunk", "skirts")
    j = W.base().joints
    puff = .70 + .30 * smooth(.0, .60, q)
    hole = np.where(of("trunk"), rim_far(g, m, [k for k, n in g.kind.items() if n == "trunk"][:1]), rim_far(g, m, [k for k, n in g.kind.items() if n == "sleeve"][:2]))
    # Creases across it at the elbows and the waist, where it bends.
    crease = noise(p * [.35, 1.6, .35], .020, 41) * (.5 + .5 * noise(p, .07, 42))
    bent = np.where(arm, np.exp(-((y - j[1, 1]) / .05) ** 2), np.exp(-((y - 1.09) / .05) ** 2))
    tone = puff + .045 * noise(p, .035, 43) + .035 * noise(p * [1, .25, 1], .010, 44) + .02 * noise(p, .004, 45) + .16 * crease * bent
    # Laps over to his right, sewn along the edge.
    ahead = body & (p[..., 2] < 0)
    lap = x - .026
    tone = tone * np.where(ahead, 1 - .55 * smooth(.0024, .0008, abs(lap)) - .20 * smooth(.010, 0, lap) * (lap > 0), 1)
    dash = np.sin(y * 2 * np.pi / .0085) > -.25
    flat = np.where(ahead, smooth(.036, .029, abs(x + .003)), 0)
    even = .93 + .04 * noise(p, .03, 46) + .03 * noise(p, .005, 47)
    tone = np.where(ahead, tone * (1 - flat) + np.where(abs(lap) < .0024, tone, even) * flat, tone)
    tone = tone * np.where(ahead & dash, 1 - .35 * smooth(.0016, .0007, abs(lap + .008)), 1)
    # A bound hem, cuffs and armholes.
    def seam(at, wide=.0010):
        return smooth(wide * 2.2, wide, abs(at))
    tone = tone * np.where(hangs_, 1 - .45 * seam(y - (LOW + .022)), 1) * np.where(arm, 1 - .45 * seam(y - (SLEEVE + .028)), 1)
    tone = tone * np.where(of("trunk", "sleeve"), 1 - .42 * smooth(.0035, .0010, hole), 1)
    tone = tone * np.where(hangs_ & (y < LOW + .004) | arm & (y < SLEEVE + .003), .80, 1)
    worn = np.array([197., 176, 142]) * (1 + np.array([.02, 0, -.05]) * noise(p, .08, 48)[..., None])
    plain = m["own"] == 0
    m["colour"] = np.where(plain[..., None], worn * np.clip(tone, .3, 1.08)[..., None], m["colour"] * (1 + .15 * noise(p, .004, 35))[..., None])
    m["high"] = np.where(plain, q * 5.5 * (1 - flat) + 5 * flat + 2 * crease * bent, 0)
    m["raise"] = np.where(plain, .25, 1.)
    m["on"] |= wide


# ---------------------------------------------------------------- the felt hat

WAYS = 30


def brimmed(body):
    """The hat on one body, as rings of places: its crown with the inside of its edge, the top of the brim, its underside, and the cord."""
    c, eye, u, n, far = skull(body)
    k = W.stand(body)[3]
    a = np.pi - np.arange(WAYS) * 2 * np.pi / WAYS         # From behind on over the right, as W.sewn() wants it.
    front = (1 + np.cos(a)) / 2
    side = np.sin(a) ** 2
    lean = np.radians(np.arange(-40, 91, 2.))

    def reach(e):
        d = np.stack([np.sin(a)[None] * np.cos(e)[:, None], np.broadcast_to(np.sin(e)[:, None], (len(e), WAYS)), -np.cos(a)[None] * np.cos(e)[:, None]], -1)
        g = d @ n.T
        return d, np.where(g > .05, (far + .005 + .0015 * k) / np.maximum(g, .05), 9).min(-1)
    d, r = reach(lean)
    r = np.maximum(ndimage.gaussian_filter(r, (2, 1.5), mode=("nearest", "wrap")), r)
    p = c + d * r[..., None]
    # Where it sits: over the brow, and lower behind.
    low = eye + (.052 * front - .012 * (1 - front) + .006 * side) * u
    top = p[-1, :, 1].max()
    at = lambda y: np.stack([[np.interp(y[j], p[:, j, 1], p[:, j, i]) for i in range(3)] for j in range(WAYS)])
    rows = []
    mid = c * [1, 0, 1]
    for s, out in ((0, 0), (.18, .0005), (.38, .001), (.58, .003), (.76, .005), (.89, .005)):
        q = at(low + (top - low) * s)
        # Felt keeps a wall of its own: nearly upright, and not round like a skull.
        way = W.unit((q - mid) * [1, 0, 1])
        rows.append(q + way * out * u)
    wall = np.array(rows)
    flat = lambda q: np.linalg.norm((q - mid) * [1, 0, 1], axis=-1)
    for i in range(1, len(wall)):
        want = flat(wall[0]) * (1 - .20 * (i / 5) ** 1.8)
        way = W.unit((wall[i] - mid) * [1, 0, 1])
        wall[i] = wall[i] + way * np.maximum(want - flat(wall[i]), 0)[:, None]
    # The top, with a soft dent from front to back.
    crown = []
    height = top + .007 * u
    wall[-1, :, 1] += .002 * u
    for s, y in ((.78, .62), (.42, .97)):
        q = mid + (wall[-1] - mid) * [s, 0, s]
        x = (q[:, 0] - c[0]) / u
        q[:, 1] = wall[-1, :, 1].mean() * (1 - y) + height * y - .005 * u * np.exp(-(x / .022) ** 2) * y
        q[:, 1] = np.maximum(q[:, 1], [np.interp(flat(q[j:j + 1])[0], flat(p[::-1, j]), p[::-1, j, 1]) + .003 for j in range(WAYS)])
        crown.append(q)
    tip = np.concatenate(crown).reshape(2, WAYS, 3)[-1].mean(0)
    shell = np.concatenate([wall, crown])
    # A broad soft brim, turned up in front so that a face is seen from above, and hanging a little at the sides.
    way = W.unit((wall[0] - mid) * [1, 0, 1])
    wide = (.038 * front ** 1.5 + .092 * (1 - front ** 1.5)) * u
    wave = .004 * np.sin(3 * a + .7) + .003 * np.sin(5 * a + 2.)
    brim = []
    for s in (0, .33, .68, 1):
        lift = (.036 * front ** 3 * s ** 1.3 - .020 * side ** 1.5 * s ** 1.6 + .004 * (1 - front) ** 2 * s ** 2 + wave * s ** 2 + .003 * s) * u
        brim.append(wall[0] + way * (wide * s)[:, None] + np.stack([0 * a, lift, 0 * a], 1))
    brim = np.array(brim)
    thick = np.array([0, .0045, 0]) * u
    lower = brim[[3, 1, 0]] - thick
    lower[-1] -= way * .004 * u
    inner = lower[-1:] + [0, .016 * u, 0] - way * .002 * u                                     # Up into the hat, where nobody looks.
    lip = brim[-1:] + way * .003 * u - thick / 2
    under = np.concatenate([brim[-1:], lip, lower, inner])
    # A cord round the crown.
    q = wall[0] * .72 + wall[1] * .28
    out = way * .0065 * u
    y = np.array([0, .0048, 0]) * u
    cord = np.array([q - y + way * .0002, q - y * .6 + out, q + y * .6 + out, q + y + way * .0002]) + way * .001
    return shell, tip, brim, under, cord, (c, eye, u)


def felt_hat():
    g = W.Garment("felt_hat", "Head", "mail", who=W.CROWNED, size=512, under_cloak=False)
    g.kind = {}
    parts = []

    def places(body):
        shell, tip, brim, under, cord, _ = brimmed(body)
        # A knot in the cord, on the left, and its two ends.
        j = int(round(WAYS * .75))
        q, way = cord[1:3, j].mean(0), W.unit((cord[2, j] - cord[2].mean(0)) * [1, 0, 1])
        u = _[2]
        knot = button(q + way * .001 * u, way, .0085 * u)[0]
        return [np.r_[shell.reshape(-1, 3), tip[None]], brim.reshape(-1, 3), under.reshape(-1, 3), cord.reshape(-1, 3), knot]
    shell, tip, brim, under, cord, (c, eye, u) = brimmed("human_m")
    all_ = places("human_m")
    look = dict(gap=0, arm=0, bones={"Head": 1.})
    p, t, cc, uv = W.sewn(shell)
    n = len(p)
    last = np.arange(n - WAYS, n)
    tip_t = np.stack([last, np.roll(last, -1), np.full(WAYS, n)], 1)
    m = len(uv)
    e = np.arange(m - WAYS - 1, m - 1)
    uv = np.r_[uv, (uv[e] + uv[e + 1]) / 2 + [0, uv[1, 1] * 0 - .02]]
    t, cc = np.r_[t, tip_t], np.r_[cc, np.stack([e, e + 1, m + np.arange(WAYS)], 1)]
    f = np.cross(all_[0][t[:, 1]] - all_[0][t[:, 0]], all_[0][t[:, 2]] - all_[0][t[:, 0]])
    bad = (f * (all_[0][t].mean(1) - c)).sum(1) < 0
    t[bad], cc[bad] = t[bad][:, ::-1], cc[bad][:, ::-1]
    g.add(all_[0], t, cc, uv, **look, **{**CLOTH, "rough": .97, "crease": 180.})
    g.kind[1] = "crown"
    for q, name in ((brim, "brim"), (under, "under"), (cord, "cord")):
        p, t, cc, uv = W.sewn(q)
        f = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
        up = f[:, 1].sum() if name != "cord" else (f * (p[t].mean(1) - c) * [1, 0, 1]).sum()
        if (up < 0) != (name == "under"):
            t, cc = t[:, ::-1], cc[:, ::-1]
        if name == "cord":
            g.add(p, t, cc, uv, own=(.27, .20, .14), rough=.8, crease=180., dense=1.4, **look)
        else:
            g.add(p, t, cc, uv, dense=1. if name == "brim" else .8, **look, **{**CLOTH, "rough": .97, "crease": 180. if name == "brim" else 80.})
        g.kind[g.groups] = name
    g.add(all_[4], button(np.zeros(3), np.array([1., 0, 0]))[1], own=(.27, .20, .14), rough=.8, crease=60., **look)
    g.kind[g.groups] = "knot"
    weights = np.zeros((len(g.p), len(W.NAMES)))
    weights[:, W.NAMES.index("Head")] = 1
    g.fit = lambda body: (np.concatenate(places(body)), weights)

    def felt(m):
        """Grey-brown felt, brushed and a little worn, with a sewn edge."""
        p, group = m["place"], m["group"]
        tone = 1 + .07 * noise(p, .030, 51) + .06 * noise(p, .009, 52) + .05 * noise(p, .0035, 53) + .07 * noise(p * [1, .5, 1], .07, 54)
        d = np.hypot(p[..., 0] - c[0], p[..., 2] - c[2])
        kind = lambda *n: np.isin(group, [i for i, x in g.kind.items() if x in n])
        a = np.arctan2(p[..., 0] - c[0], -(p[..., 2] - c[2])) % (2 * np.pi)
        rim = np.interp(a, *(lambda e, r: (np.sort(e), r[np.argsort(e)]))(np.arctan2(brim[-1, :, 0] - c[0], -(brim[-1, :, 2] - c[2])) % (2 * np.pi), np.hypot(brim[-1, :, 0] - c[0], brim[-1, :, 2] - c[2])), period=2 * np.pi)
        inside = np.interp(a, *(lambda e, r: (np.sort(e), r[np.argsort(e)]))(np.arctan2(brim[0, :, 0] - c[0], -(brim[0, :, 2] - c[2])) % (2 * np.pi), np.hypot(brim[0, :, 0] - c[0], brim[0, :, 2] - c[2])), period=2 * np.pi)
        on = kind("brim")
        tone = tone * np.where(on, 1 - .28 * smooth(.012, 0, d - inside) - .30 * smooth(.0016, .0008, abs(rim - d - .007)) * (np.sin(a * 150) > -.3) + .06 * smooth(.006, 0, rim - d), 1)
        tone = tone * np.where(kind("under"), .84 - .16 * smooth(.03, 0, d - inside), 1)
        # The crease in the top is darker, its shoulders are rubbed.
        x, y = p[..., 0] - c[0], p[..., 1]
        high = smooth(shell[4, :, 1].mean(), shell[6, :, 1].mean(), y)
        tone = tone * np.where(kind("crown"), 1 - .16 * np.exp(-(x / .014) ** 2) * high + .07 * np.exp(-((abs(x) - .05) / .02) ** 2) * high - .20 * smooth(.022, .004, y - np.interp(a, *(lambda e, r: (np.sort(e), r[np.argsort(e)]))(np.arctan2(shell[0, :, 0] - c[0], -(shell[0, :, 2] - c[2])) % (2 * np.pi), shell[0, :, 1]), period=2 * np.pi)), 1)
        cloth = m["own"] == 0
        m["colour"] = np.where(cloth[..., None], np.array([128., 108, 84]) * tone[..., None], m["colour"] * (1 + .35 * np.sin(a * 210 + y * 900) * .5)[..., None])
        m["high"] = np.where(cloth, np.clip(.45 * noise(p, .005, 55) + .35 * noise(p, .02, 56), -2, 2), 1.5 * np.sin(a * 210 + y * 900))
        m["raise"] = np.full(cloth.shape, .3)
    g.finish = felt
    return g


# ---------------------------------------------------------------- the ankle wraps

BANDS, STEPS = 8, 16                                       # How often the band goes round, and places to a round.


@lru_cache(None)
def bound(body, right=True):
    """The wrap of one leg on somebody at rest: four lines along the band that is wound up it, and two loops round the foot."""
    p, _, _, k, new = W.stand(body)
    side = "R" if right else "L"
    B = W.BODIES
    mine = (B["arm"] < .3) & (B["leg"] > .3) & ((B["sign"] > 0) == right) & (p[:, 1] < new["Shin" + side][1] + .05 * k)
    tris = B["tris"].astype(int)
    q = W.sprinkle(p, tris[mine[tris].all(1)], size=.003 * k)[0]
    ankle, knee = new["Boot" + side][1], new["Shin" + side][1]
    frosk = body.startswith("thoom")
    low, high = ankle + (.030 if frosk else .012) * k, ankle + (.60 if frosk else .79) * (knee - ankle)
    # The foot in front of the leg is none of it.
    shin = q[abs(q[:, 1] - low - .045 * k) < .006 * k]
    front, back = shin[:, 2].min(), shin[:, 2].max()
    leg = q[(q[:, 1] > low + .045 * k) | (q[:, 2] > front - .006 * k)]
    ys = np.linspace(low - .035 * k, high + .03 * k, 50)
    cut = [leg[abs(leg[:, 1] - y) < .007 * k] for y in ys]
    mid = np.array([[(c[:, 0].min() + c[:, 0].max()) / 2, 0, (c[:, 2].min() + c[:, 2].max()) / 2] for c in cut])
    mid = ndimage.gaussian_filter1d(mid, 2, axis=0, mode="nearest")
    ang = np.arange(48) * 2 * np.pi / 48
    way = np.stack([np.sin(ang), -np.cos(ang)], 1)
    far = np.array([hull_far(c[:, [0, 2]] - m[[0, 2]], way) for c, m in zip(cut, mid)])
    far = np.maximum(ndimage.gaussian_filter(far, (1.5, 1), mode=("nearest", "wrap")), far - .001 * k)
    s = 1 if right else -1
    thick = .45 + .55 * k

    def at(a, y, out):
        i, j = np.interp(y, ys, np.arange(len(ys))), (s * a % (2 * np.pi)) / (2 * np.pi) * 48
        r = ndimage.map_coordinates(far, [i, j], order=1, mode="grid-wrap") + out * thick
        m = np.stack([np.interp(y, ys, mid[:, c]) for c in range(3)], 1)
        return np.stack([m[:, 0] + r * np.sin(s * a), y, m[:, 2] - r * np.cos(a)], 1)
    # One long band wound up the leg, each round over the upper edge of the one below.
    turn = np.linspace(0, BANDS * 2 * np.pi, BANDS * STEPS + 1)
    pitch = (high - low) / BANDS
    y = low + pitch * (turn / (2 * np.pi) - .5) + (.0025 * np.sin(turn + 1) + .002 * np.sin(turn * .37)) * k
    lines = [at(turn + 1.1, np.clip(y + d * pitch, ys[0], high + .008 * k), o) for d, o in ((1.04, np.where(turn > (BANDS - 1.06) * 2 * np.pi, .0050, .0010)), (.5, .0068), (0, .0092), (-.10, .0040))]
    # Twice across the instep and under the arch, which leaves the toes and the heel bare.
    foot = q[q[:, 1] < ankle + .07 * k]
    f = (.55 if frosk else 1.) * k
    slab = lambda z: foot[abs(foot[:, 2] - z) < .006 * k]
    loops = []
    for z0, z1, more in ((front - .002 * k, front - .046 * f, .0045), (front - .070 * f, front - .002 * k, .0068)):
        a_, b_ = slab(z0), slab(z1)
        top = np.array([(a_[:, 0].min() + a_[:, 0].max()) / 2, low + .012 * k if z0 > z1 else a_[:, 1].max(), z0])
        end = np.array([(b_[:, 0].min() + b_[:, 0].max()) / 2, .004 * k, z1])
        long, across = W.unit(top - end), np.array([1., 0, 0]) * s
        ahead, c0 = np.cross(across, long), (top + end) / 2
        ring = []
        for e, o in ((-1.05, .0002), (-.9, more), (.9, more), (1.05, .0002)):
            d = foot - c0 - ahead * e * .0125 * k
            d = d[abs(d @ ahead) < .007 * k]
            u = np.stack([d @ across, d @ long], 1)
            m = (u.min(0) + u.max(0)) / 2
            a = np.arange(18) * 2 * np.pi / 18
            r = hull_far(u - m, np.stack([np.sin(a), np.cos(a)], 1)) + o * thick
            r = np.maximum(ndimage.gaussian_filter1d(r, .8, mode="wrap"), r - .002 * k)
            ring.append(c0 + ahead * e * .0125 * k + across * (m[0] + r * np.sin(a))[:, None] + long * (m[1] + r * np.cos(a))[:, None])
        ring = np.array(ring)
        ring[..., 1] = np.maximum(ring[..., 1], .0005)
        loops.append(ring)
    if frosk:                                              # There is no instep to speak of between that shin and those webs: they go without.
        loops = [np.array(lines).reshape(-1, 3).mean(0) + (x - x.mean((0, 1))) * .12 for x in loops]
    return np.array(lines), loops, (low + pitch * .3, high - pitch)


def ankle_wraps():
    g = W.Garment("ankle_wraps", "Boots", "mail", size=512)
    g.barefoot, g.kind = True, {}
    lines, loops, _ = bound("human_m")
    for q, closed, name in ((lines, False, "band"), (loops[0], True, "strap"), (loops[1], True, "strap")):
        p, t, c, uv = W.sewn(q, closed=closed)
        middle = q.mean((0, 1)) if closed else np.stack([0 * p[:, 0] + q[..., 0].mean(), p[:, 1], np.interp(p[:, 1], q[1, ::STEPS, 1], ndimage.uniform_filter1d(q[1, :, 2], STEPS, mode="nearest")[::STEPS])], 1)[t].mean(1)
        t, c = W.facing(p, t, c, middle)
        g.add(p, t, c, uv, gap=-9, arm=0, **CLOTH)
        g.kind[g.groups] = name
        other(g)

    def fit(body):
        out_p, out_w = [], []
        to, _, w, k, _ = W.stand(body)
        sides = [bound(body, r_) for r_ in (True, False)]
        for i in range(3):
            for (lines, loops, _), sign in zip(sides, (1, -1)):
                p = ([lines] + loops)[i].reshape(-1, 3)
                own = np.nonzero((W.BODIES["arm"] < .3) & (W.BODIES["sign"] * sign > 0))[0]
                far, j = cKDTree(to[own]).query(p, k=16)
                share = np.exp(-(far / (.018 * k)) ** 2) + 1e-6
                out_p.append(p)
                out_w.append(np.einsum("nk,nkb->nb", share / share.sum(1, keepdims=True), w[own][j]))
        return np.concatenate(out_p), np.concatenate(out_w)
    g.fit = fit
    g.face["dye"] = np.ones(len(g.tris))

    def hide(body, mid_, v):
        """Skin well inside the winding, and trousers, which are wound in with it: they puff out over its upper edge."""
        p, t, held, _ = shape(W.A / "under" / (body + ".glb"))
        k = W.stand(body)[3]
        sort = W.under(body)[1][3][:, 1]
        out_ = np.zeros(len(t), bool)
        for s in (-1, 1):
            low, top = bound(body, s > 0)[2]
            hose = p[t[(sort == 2) | (sort == 3)]][..., 1].min() < top - .08 * k          # A Frosk's end above it, and stay whole.
            leg = np.sign(p[t].mean(1)[:, 0] - (W.stand(body)[4]["BootL"] + W.stand(body)[4]["BootR"])[0] / 2) == s
            y, lowest = p[t][..., 1].max(1), p[t][..., 1].min(1)       # By whole rows of triangles, or the edge would be ragged.
            out_ |= leg & (held[t][:, :, ARMS].sum(2).max(1) < .1) & (held[t][..., -1].max(1) < .1) & (y < top + (.020 if body.startswith("thoom") else .006) * k) & np.where(sort >= 2, hose, lowest > low + .002 * k)
        return out_
    g.hide, g.hose = hide, True
    # Trousers of their own are wound in too (worn.gd): from where to where, for each body.
    g.told["winds"] = {body: [round(float(np.mean([bound(body, s)[2][i] for s in (True, False)])), 3) for i in (0, 1)] for body in W.EVERYBODY}
    g.finish = lambda m: wound(g, m)
    return g


def wound(g, m):
    """Strips of worn linen: woven along, frayed a little at both edges, creased where they pull."""
    p, group = m["place"], m["group"]
    flat, wide = flat_places(g, m)
    v = -flat[..., 1]
    strap = np.isin(group, [i for i, x in g.kind.items() if x == "strap"])
    long = np.where(strap, .030, np.ptp(g.uvs[g.corner[g.face["group"] == 1].ravel()][:, 1]))
    s = (v - np.where(strap, 0, 0)) / long
    pull = noise(np.stack([flat[..., 0] * .25, v * 1.6, 0 * v], -1), .012, 61)
    tone = .93 + .08 * noise(p, .03, 62) + .05 * noise(p, .008, 63) + .045 * pull + .03 * np.sin(flat[..., 0] * 2 * np.pi / .0032) * np.sin(v * 2 * np.pi / .0032)
    # Dark where the next round lies on it, and light along the edge that lies on top.
    band = ~strap
    tone = tone * np.where(band, 1 - .42 * smooth(.34, .12, s) + .06 * smooth(.62, .80, s) - .45 * smooth(.90, .97, s), 1)
    tone = tone * np.where(strap, 1 - .30 * smooth(.42, .50, abs(s % 1 - .5)), 1)
    m["colour"] = np.array([190., 171, 138]) * np.clip(tone, .25, 1.12)[..., None] * (1 + np.array([.02, 0, -.05]) * noise(p, .06, 64)[..., None])
    m["high"] = .9 * pull + .5 * np.sin(flat[..., 0] * 2 * np.pi / .0032) * np.sin(v * 2 * np.pi / .0032)
    m["raise"] = np.full(strap.shape, .3)
    m["on"] |= wide


GARMENTS = [skirt_short, skirt_long, quilted_coat, felt_hat, ankle_wraps]
