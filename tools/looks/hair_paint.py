"""Paints the one sheet of locks that every hairstyle is made from.

    python3 tools/looks/hair_paint.py        # game/art/painted/hair/locks.png

Hair is painted grey, all light and shadow and no colour: the game's tint does
the rest. Ties, pins and cloth on the same sheet keep the colours they have here.
Alpha is where a lock frays into nothing. Nothing is traced: every stroke is
laid by this script, thick to thin, dark between and light on top, to sit with
the oil look of the painted figures. Needs numpy, scipy and Pillow.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

OUT = Path(__file__).resolve().parents[2] / "game/art/painted/hair/locks.png"
SIZE = 1024
UP = 3          # painted large, then brought down
# Where each thing is: x, y, width, height in the 1024 sheet. Hair runs down, root at the top.
SHEET = {
    "lock0": (0, 0, 112, 640), "lock1": (112, 0, 112, 640), "lock2": (224, 0, 112, 640),
    "wave0": (336, 0, 112, 640), "wave1": (448, 0, 112, 640),
    "wisp0": (560, 0, 64, 640), "wisp1": (624, 0, 64, 640),
    "slick": (688, 0, 144, 640), "loc": (832, 0, 48, 640), "plait": (880, 0, 80, 640), "twist": (960, 0, 64, 640),
    "curl0": (0, 640, 128, 256), "curl1": (128, 640, 128, 256), "coil": (256, 640, 256, 256), "crop": (512, 640, 256, 256),
    "cloth": (768, 640, 96, 256), "cord": (864, 640, 64, 256), "gold": (928, 640, 96, 96), "bead": (928, 736, 96, 96), "wood": (928, 832, 96, 64),
    "shade": (0, 896, 128, 128), "band": (128, 896, 128, 128), "fringe": (256, 896, 256, 128), "curls": (512, 896, 256, 128), "spare": (768, 896, 256, 128),
}
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def noise(rng, n, smooth):
    v = ndimage.gaussian_filter1d(rng.normal(size=n + 8 * int(smooth + 1)), smooth, mode="wrap")[:n]
    return v / (v.std() + 1e-9)


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w * UP, h * UP
        self.v = np.zeros((self.h, self.w)); self.a = np.zeros((self.h, self.w))
        self.x = np.arange(self.w) + .5

    def stroke(self, cx, half, value, start=0, end=None, opacity=1., soft=1.3, edge=.0):
        """One hair-stroke down the sheet: cx, half width and value for every row it crosses."""
        end = self.h if end is None else end
        rows = np.arange(max(start, 0), min(end, self.h))
        if not len(rows): return
        cx, half, value = (np.broadcast_to(q, (self.h,))[rows] for q in (cx, half, value))
        lo = max(int((cx - half).min() - 3), 0); hi = min(int((cx + half).max() + 4), self.w)
        if hi <= lo: return
        d = np.abs(self.x[None, lo:hi] - cx[:, None])
        a = np.clip((half[:, None] - d) / soft + .5, 0, 1) * opacity
        # Paint is a little thicker, and lighter, down one side of a stroke.
        side = (self.x[None, lo:hi] - cx[:, None]) / np.maximum(half[:, None], .5)
        v = value[:, None] * (1 - .04 * side - edge * side ** 2)
        V = self.v[rows[0]:rows[-1] + 1, lo:hi]; A = self.a[rows[0]:rows[-1] + 1, lo:hi]
        A2 = a + A * (1 - a)
        V[:] = np.where(A2 > 1e-6, (v * a + V * A * (1 - a)) / np.maximum(A2, 1e-6), V); A[:] = A2

    def done(self):
        return self.v, self.a


def down(img, k=UP):
    h, w = img.shape[:2]
    return img.reshape(h // k, k, w // k, k, *img.shape[2:]).mean((1, 3))


def lock(w, h, seed, clumps=4, strands=84, wave=0., turns=0., thin=1., ragged=.30, root=.04, fill=True, taper=.62, sheen=(.30, .16)):
    """A lock of hair: sub-clumps that gather strands, dark between, light along their backs."""
    rng = np.random.default_rng(seed); c = Canvas(w, h); H, W = c.h, c.w
    t = np.arange(H) / H
    mid = W / 2 + W * .012 * noise(rng, H, H * .16)
    body = W * .47 * thin * (1 - .10 * step(.12, 0, t)) * (1 - taper * step(.42, 1.02, t) ** 1.15)
    swing = wave * W * np.sin(2 * np.pi * (t * turns + rng.random())) * step(0, .25, t)
    at = np.sort(np.linspace(-1, 1, clumps) + rng.normal(0, .5 / clumps, clumps)); at = np.clip(at, -.98, .98)
    drift = [np.clip(a + .20 * noise(rng, H, H * .13) * step(0, .5, t), -1.05, 1.05) for a in at]
    bright = 1 + rng.normal(0, .13, clumps); ends = np.clip(1 - ragged * rng.random(clumps) * (.35 + .65 * np.abs(at)), .5, .995)
    ends[clumps // 2] = .998
    peak = sheen[0] + rng.normal(0, .06, clumps)
    def light(k, off):
        return (.60 + .40 * step(0, .16, t)) * (1 + .42 * np.exp(-((t - peak[k] - off) / sheen[1]) ** 2) + .16 * np.exp(-((t - .74 - off) / .13) ** 2)) * bright[k]
    # A dark bed first, so gaps between strokes are hair in shadow and not holes.
    if fill:
        for k in range(clumps):
            wide = body / clumps * 1.75 * (1 - step(ends[k] - .30, ends[k], t) ** 1.2 * .97)
            s = root * (.4 + 1.2 * rng.random())
            c.stroke(mid + swing + drift[k] * body * .84, np.maximum(wide * (.12 + .88 * step(s, s + .055, t)), .6), .40 * bright[k], int(s * H), int(ends[k] * H), soft=2.2)
    # Then the hair: strokes that start and lift off anywhere along the lock, each drifting a
    # little across the others. What light one catches depends on where on the clump it is.
    order = []
    for i in range(int(strands * 3.4)):
        k = rng.integers(clumps); u = np.clip(rng.normal(0, .5), -1.1, 1.1); order.append((rng.normal(0, 1) - 1.3 * abs(u), k, u))
    order.sort()
    for depth, k, u in order:
        gather = 1 - .74 * step(ends[k] - .36, ends[k], t)      # strands draw together toward the tip
        whole = rng.random() < .22; s = root * abs(rng.normal(0, 1)) * 1.1 if whole or rng.random() < .25 else rng.uniform(0, .78 * ends[k])
        e = min(ends[k] + rng.normal(-.03, .045), 1.) if whole else min(s + rng.uniform(.22, .55), ends[k] + rng.normal(-.02, .04), 1.)
        if e - s < .08: continue
        q = np.clip((t - s) / (e - s), 0, 1); u_ = np.clip(u + rng.normal(0, .42) * (q - .5) + .10 * noise(rng, H, H * .08), -1.15, 1.15)
        x = mid + swing + drift[k] * body * .84 + u_ * body / clumps * 1.55 * gather
        width = rng.uniform(.7, 2.9) * UP * w / 112
        half = width * np.minimum(step(0, .30, q) if s > .03 else .6 + .4 * q, 1) * (1 - step(.55, 1, q) * .92) + .25
        lit = light(k, rng.normal(0, .02)) * (1.10 - .46 * np.minimum(np.abs(u_), 1) ** 1.8 - .10 * u_) * (1 + rng.normal(0, .05))
        c.stroke(x, half, .50 * lit, int(s * H), int(e * H), edge=.04, soft=2.6, opacity=.88)
    # A few bright hairs and a few dark partings, drawn last with the fine brush.
    for i in range(int(strands * .34)):
        k = rng.integers(clumps); u = rng.normal(-.12, .30); s = rng.uniform(.03, .6); e = min(s + rng.uniform(.14, .34), ends[k])
        if e - s < .06: continue
        q = np.clip((t - s) / (e - s), 0, 1); gather = 1 - .74 * step(ends[k] - .36, ends[k], t)
        x = mid + swing + drift[k] * body * .84 + (u + rng.normal(0, .3) * (q - .5)) * body / clumps * 1.4 * gather
        c.stroke(x, UP * rng.uniform(.35, .75) * np.sin(np.pi * q) + .1, np.clip(.66 * light(k, 0), 0, .92), int(s * H), int(e * H), opacity=.6, soft=1.8)
    for i in range(int(strands * .16)):
        k = rng.integers(clumps); s = rng.uniform(.05, .6); e = min(s + rng.uniform(.15, .4), ends[k] - .02)
        if e - s < .06: continue
        q = np.clip((t - s) / (e - s), 0, 1)
        x = mid + swing + (drift[k] + (1 if rng.random() < .5 else -1) / clumps * .95) * body * .84 + W * .02 * rng.normal() * (q - .5)
        c.stroke(x, UP * rng.uniform(.5, 1.1) * np.sin(np.pi * q) + .1, .22, int(s * H), int(e * H), opacity=.6, soft=2.)
    return c.done()


def slick(w, h, seed):
    """Hair drawn flat against the head: fine, close, even, ragged only where it begins."""
    rng = np.random.default_rng(seed); c = Canvas(w, h); H, W = c.h, c.w; t = np.arange(H) / H
    n = 230
    for i in range(24):
        x = (i + .5) / 24 * W; s = abs(rng.normal(0, .02)) + .03
        c.stroke(x + W * .01 * noise(rng, H, H * .2), W / 24 * .95, .30, int(s * H), H, soft=6)
    big = 1 + .17 * noise(rng, W, W * .035) + .05 * noise(rng, W, W * .012)
    for i in range(int(n * 2.2)):
        x0 = rng.random() * W; whole = i < n * .7; s = abs(rng.normal(0, .034)) if whole or rng.random() < .15 else rng.uniform(0, .8); e = 1.3 if whole and rng.random() < .3 else min(s + rng.uniform(.25, .6), 1.3)
        q = np.clip((t - s) / (e - s), 0, 1); x = x0 + W * rng.normal(0, .035) * (q - .5) + W * .006 * noise(rng, H, H * .10)
        lift = .62 + .38 * step(0, .10, t); band = 1 + .36 * np.exp(-((t - .30 - rng.normal(0, .02)) / .13) ** 2) + .15 * np.exp(-((t - .72) / .12) ** 2)
        lit = np.interp(x, np.arange(W), big)
        c.stroke(x, UP * rng.uniform(.7, 1.9) * (step(0, .25, q) if s > .05 else .35 + .65 * step(0, .1, q)) * (1 - .9 * step(.6, 1, q)) + .2, .50 * lift * band * lit * (1 + rng.normal(0, .055)), int(s * H), int(min(e, 1.) * H), edge=.04, soft=2.2, opacity=.9)
    for i in range(46):
        x0 = rng.random() * W; s = rng.uniform(0, .7); e = min(s + rng.uniform(.15, .4), 1.); q = np.clip((t - s) / (e - s), 0, 1)
        c.stroke(x0 + W * rng.normal(0, .02) * (q - .5), UP * .55 * np.sin(np.pi * q) + .1, .72 if i % 3 else .22, int(s * H), int(e * H), opacity=.5, soft=1.8)
    return c.done()


def plait(w, h, seed, turns=9):
    """Three strands over and under, seen from the front. Repeats down the sheet."""
    rng = np.random.default_rng(seed); H, W = h * UP, w * UP
    y, x = np.mgrid[0:H, 0:W].astype(float); x = (x + .5) / W * 2 - 1; t = y / H * turns
    v = np.zeros((H, W)); a = np.zeros((H, W)); z = np.full((H, W), -9.)
    fine = ndimage.gaussian_filter1d(rng.normal(size=(8, 4096)), 5, axis=1); fine /= fine.std()
    for side in (-1, 1):
        for k in range(-2, turns + 2):
            # One leaf: from the outside edge down to the middle and past it.
            ty = t - (k + (.0 if side < 0 else .5))
            u = x * side                     # 1 outside, -1 far side
            cx = .40 ; d = ty - (.95 - 1.15 * (u + .25))       # the leaf's own middle line, sloping in and down
            span = .60 * np.sqrt(np.clip(1 - ((u - cx) / .60) ** 2, 0, 1)) * .98
            inside = np.abs(d) < span
            across = np.where(span > 0, d / np.maximum(span, 1e-6), 0)
            along = np.clip((u + .2) / 1.2, 0, 1)
            height = np.sqrt(np.clip(1 - across ** 2, 0, 1)) * (1 - .35 * np.abs(along - .45)) - .62 * step(.55, 0, along) - .001 * k
            s = fine[(k + (4 if side > 0 else 0)) % 8][np.clip(((across + 1) * .5 * 900 + along * 180 * 0).astype(int), 0, 4095)]
            tone = (.24 + .42 * np.sqrt(np.clip(1 - across ** 2, 0, 1))) * (1 + .15 * s) * (.52 + .62 * step(.0, .55, along)) * (1 - .30 * step(.86, 1.0, along)) * (1 + .25 * np.exp(-((across + .25) / .28) ** 2))
            put = inside & (height > z)
            v[put] = tone[put]; z[put] = height[put]; a[put] = 1
    a = np.maximum(a, (np.abs(x) < .55).astype(float)); v = np.where((a > 0) & (v == 0), .15, v)
    v = ndimage.gaussian_filter(v, 1.1)
    return v, ndimage.gaussian_filter(a, 1.)


def loc(w, h, seed):
    """A matted rope of hair: soft wound texture, rounded, a little uneven."""
    rng = np.random.default_rng(seed); H, W = h * UP, w * UP
    y, x = np.mgrid[0:H, 0:W].astype(float); x = (x + .5) / W * 2 - 1
    n = rng.normal(size=(H, W)); wound = np.zeros((H, W))
    for ang, size, much in ((.55, (2.2, 9), .5), (-.35, (1.8, 7), .35), (.8, (4, 20), .5)):
        m = ndimage.rotate(ndimage.gaussian_filter(rng.normal(size=(int(H * 1.6), int(H * 1.6) // 3)), size, mode="wrap"), np.degrees(ang), reshape=False, mode="wrap", order=1)
        m = m[H // 4:H // 4 + H, (m.shape[1] - W) // 2:(m.shape[1] - W) // 2 + W]; wound += m / m.std() * much
    ring = ndimage.gaussian_filter(rng.normal(size=(H, 1)), (UP * 5, 0)); ring /= ring.std()
    round_ = np.sqrt(np.clip(1 - x ** 2, 0, 1))
    v = (.20 + .34 * round_) * (1 + .17 * wound + .10 * ring) * (1 + .22 * np.exp(-((x + .28) / .3) ** 2))
    t = y / H
    edge = .86 + .06 * ndimage.gaussian_filter(rng.normal(size=(H, 1)), (UP * 4, 0)) / .05 * .05 + .05 * ndimage.gaussian_filter1d(rng.normal(size=(H, 1)), UP * 2, axis=0) * 3
    a = np.clip((edge - np.abs(x)) * W / 5 + .5, 0, 1)
    return v, a


def twist(w, h, seed, turns=11):
    """Two strands wound round each other. Repeats down the sheet."""
    rng = np.random.default_rng(seed); H, W = h * UP, w * UP
    y, x = np.mgrid[0:H, 0:W].astype(float); x = (x + .5) / W * 2 - 1; t = y / H * turns
    ph = (t - x * .55) % 1; across = ph * 2 - 1
    fine = ndimage.gaussian_filter1d(rng.normal(size=2048), 4, mode="wrap"); fine /= fine.std()
    s = fine[((ph * 1000 + np.floor(t - x * .55) * 331) % 2048).astype(int)]
    v = (.20 + .42 * np.sqrt(np.clip(1 - across ** 2, 0, 1))) * (1 + .13 * s) * (.62 + .42 * np.sqrt(np.clip(1 - x ** 2, 0, 1))) * (1 + .2 * np.exp(-((across + .3) / .3) ** 2))
    edge = .80 + .13 * np.sqrt(np.clip(1 - across ** 2, 0, 1))
    return ndimage.gaussian_filter(v, 1), np.clip((edge - np.abs(x)) * W / 5 + .5, 0, 1)


def ringlets(w, h, seed, coils, size, thick, bed=0., wrap=False):
    """A mass of small curls: rings and hooks of hair painted one over another. wrap: repeats both ways."""
    rng = np.random.default_rng(seed); H, W = h * UP, w * UP
    v = np.full((H, W), .16); a = np.zeros((H, W))
    y, x = np.mgrid[0:H, 0:W].astype(float)
    cx, cy = W / 2, H / 2
    if bed:
        q = np.hypot((x - cx) / (W * bed), (y - cy) / (H * bed)); wob = ndimage.gaussian_filter(rng.normal(size=(H, W)), UP * 9); wob /= wob.std()
        a = np.clip((1 - q + .07 * wob) * 14, 0, 1)
    pts = []
    for i in range(coils):
        ang = rng.random() * 2 * np.pi; rad = np.sqrt(rng.random()) * (.98 if bed else .8)
        pts.append((rad, ang))
    pts.sort(key=lambda p: -p[0] + rng.normal(0, .25))
    if wrap:
        a[:] = 1; one = [(rng.random() * W, rng.random() * H, int(rng.integers(1 << 30))) for _ in range(coils)]
        pts = [(x_ + ox, y_ + oy, sd) for x_, y_, sd in one for ox in (-W, 0, W) for oy in (-H, 0, H)]
    for p_ in pts:
        if wrap: px, py, sd = p_; rad = .35; rng = np.random.default_rng(sd)
        else: rad, ang = p_; px = cx + np.cos(ang) * rad * W * (bed or .36) * .93; py = cy + np.sin(ang) * rad * H * (bed or .40) * .93
        R = size * UP * rng.uniform(.7, 1.25); turn = rng.random() * 2 * np.pi; sweep = rng.uniform(1.15, 1.9) * np.pi; sq = rng.uniform(.62, 1.); tilt = rng.random() * np.pi
        wide = thick * UP * rng.uniform(.8, 1.2)
        m = int(R + wide + 4); x0, x1, y0, y1 = max(int(px) - m, 0), min(int(px) + m, W), max(int(py) - m, 0), min(int(py) + m, H)
        if x1 <= x0 or y1 <= y0: continue
        X = x[y0:y1, x0:x1] - px; Y = y[y0:y1, x0:x1] - py
        X, Y = X * np.cos(tilt) + Y * np.sin(tilt), (-X * np.sin(tilt) + Y * np.cos(tilt)) / sq
        r = np.hypot(X, Y); th = (np.arctan2(Y, X) - turn) % (2 * np.pi)
        on = th < sweep; s = th / sweep
        Rr = R * (1 - .34 * s); w2 = wide * (1 - .75 * step(.6, 1, s)) * (.6 + .4 * step(0, .15, s))
        d = (r - Rr) / np.maximum(w2, .5)
        al = np.clip((1 - np.abs(d)) * w2 / 1.6 + .3, 0, 1) * on * (np.abs(d) < 1.25)
        ridges = 1 + .13 * np.sin(d * 7 + rng.random() * 6) + .09 * np.sin(d * 13 + rng.random() * 6)
        toplight = 1 + .42 * np.clip(-np.sin(np.arctan2(y[y0:y1, x0:x1] - py, x[y0:y1, x0:x1] - px) + .5), -.6, 1)
        col = (.22 + .30 * np.sqrt(np.clip(1 - d ** 2, 0, 1))) * ridges * toplight * (1.06 - .42 * rad) * rng.uniform(.85, 1.15)
        dark = np.clip((1.75 - np.abs(d)) * 1.2, 0, 1) * on * .5
        V = v[y0:y1, x0:x1]; A = a[y0:y1, x0:x1]
        V[:] = V * (1 - dark * (A > .5)) + .12 * dark * (A > .5)
        V[:] = V * (1 - al) + col * al; A[:] = np.maximum(A, al)
    return v, a


def crop(w, h, seed, strokes=5200):
    """Cropped hair: short strokes all leaning one way. The game fades it with alpha."""
    rng = np.random.default_rng(seed); H, W = h * UP, w * UP
    v = np.full((H, W), .27); level = np.zeros((H, W))
    for i in range(strokes):
        px, py = rng.random() * W, rng.random() * H; L = UP * rng.uniform(5, 11); lean = rng.normal(0, .34); wide = UP * rng.uniform(.45, .85); val = np.clip(rng.normal(.47, .12), .16, .85)
        n = int(L); hgt = rng.random()
        for s in range(0, n):
            f = s / n; xx = (px + lean * s) ; yy = (py + s)
            half = wide * (1 - .7 * f)
            x0 = int(np.floor(xx - half)); x1 = int(np.ceil(xx + half))
            idx = np.arange(x0, x1 + 1) % W; row = int(yy) % H
            v[row, idx] = v[row, idx] * .25 + (val * (.72 + .45 * f)) * .75
            level[row, idx] = np.maximum(level[row, idx], .35 + .65 * hgt)
    level = ndimage.gaussian_filter(level, .8, mode="wrap")
    return ndimage.gaussian_filter(v, .7, mode="wrap"), .46 + .54 * level / level.max()


def fringe(w, h, seed):
    """Fine hairs growing out of the skin along a hairline: in tufts, no two starting level, with a
    few short ones that lie across the skin on their own. Repeats across."""
    rng = np.random.default_rng(seed); c = Canvas(w, h); H, W = c.h, c.w; t = np.arange(H) / H
    tuft = rng.uniform(0, 1, 34); ahead = np.clip(rng.normal(.17, .13, 34), .02, .42); lean_ = rng.normal(.05, .09, 34)
    def draw(x0, s, lean, thick, v, bend, e=1.):
        q = np.clip((t - s) / max(e - s, .05), 0, 1)
        for off in (-W, 0, W):
            c.stroke(off + x0 + lean * H * t + bend * W * .02 * np.sin(q * 3.0) + W * .003 * noise(rng, H, H * .3), UP * thick * step(0, .35, q) * (1 - step(.8, 1, q) * (e < 1)) + .12, v * (.75 + .4 * t), int(s * H), int(e * H), opacity=.95)
    for i in range(330):
        if i % 5: k = rng.integers(34); x0 = (tuft[k] + rng.normal(0, .010)) * W; s = np.clip(ahead[k] + abs(rng.normal(0, .15)), .01, .8); lean = lean_[k] + rng.normal(0, .03)
        else: x0 = rng.random() * W; s = np.clip(.18 + abs(rng.normal(0, .25)), .1, .85); lean = rng.normal(.04, .07)
        draw(x0, s, lean, rng.uniform(.30, .95), .34 * (1 + rng.normal(0, .18)), rng.normal(0, .5))
    for i in range(26):          # the small ones
        s = rng.uniform(.0, .22); draw(rng.random() * W, s, rng.normal(.10, .28), rng.uniform(.22, .42), .30, rng.normal(0, 1.4), min(s + rng.uniform(.22, .5), 1.))
    return c.done()


def cloth(w, h, seed, color, weave=2.2):
    rng = np.random.default_rng(seed); H, W = h * UP, w * UP
    y, x = np.mgrid[0:H, 0:W].astype(float); u = (x + .5) / W * 2 - 1
    fold = ndimage.gaussian_filter(rng.normal(size=(1, W)), (0, W * .05)); fold /= fold.std()
    slow = ndimage.gaussian_filter(rng.normal(size=(H, W)), (H * .06, W * .06)); slow /= slow.std()
    thread = .05 * np.sin(y / UP * weave) * np.sin(x / UP * weave)
    v = np.clip(.80 + .16 * fold + .08 * slow + thread, .2, 1.3)[..., None] * np.array(color)
    a = np.clip((.94 - np.abs(u)) * W / 5 + .5, 0, 1)
    return np.clip(v, 0, 1), a


def woven(w, h, seed):
    """A headscarf's cloth, along the way it is wound: saffron, a madder border with a dark line in it, and
    small dyed marks between. Folds run along the band. Repeats down the sheet."""
    rng = np.random.default_rng(seed); H, W = h * UP, w * UP
    y, x = np.mgrid[0:H, 0:W].astype(float); u = (x + .5) / W; t = y / H
    ground, madder, dark, pale = (np.array(c) for c in ((.635, .425, .195), (.47, .165, .125), (.17, .19, .23), (.80, .68, .45)))
    c = np.broadcast_to(ground, (H, W, 3)).copy(); wob = .010 * np.sin(2 * np.pi * t * 2) + .006 * np.sin(2 * np.pi * t * 5 + 1)
    def lay(where, color, much=1.): c[:] = c * (1 - where[..., None] * much) + color * where[..., None] * much
    bar = lambda a, b: step(a - .012, a, u + wob) * (1 - step(b, b + .012, u + wob))
    lay(bar(.70, .90), madder); lay(bar(.755, .785), dark); lay(bar(.815, .845), pale, .8); lay(bar(.055, .10), madder, .9)
    n = 12          # marks: small lozenges, printed by hand and not quite level
    for k in range(n):
        for row, (cu, size) in enumerate(((.27, .052), (.50, .052))):
            cy = (k + .5 * row + .06 * rng.normal()) / n; d = np.abs(u + wob - cu - .006 * rng.normal()) / size + np.abs((t - cy + .5) % 1 - .5) * h / w / size
            lay(np.clip((1 - d) * 5, 0, 1), madder if row else dark, .62); lay(np.clip((.42 - d) * 7, 0, 1), pale, .55)
    fold = noise(rng, W, W * .055) * .55 + noise(rng, W, W * .02) * .25; slow = ndimage.gaussian_filter(rng.normal(size=(H, W)), (H * .10, W * .05), mode="wrap"); slow /= slow.std()
    thread = .035 * np.sin(y / UP * 2.4) * np.sin(x / UP * 2.4); light = .86 + .15 * fold + .08 * slow + thread
    return np.clip(c * np.clip(light, .35, 1.25)[..., None], 0, 1), np.ones((H, W))


def cord(w, h, seed, color, turns=16):
    rng = np.random.default_rng(seed); H, W = h * UP, w * UP
    y, x = np.mgrid[0:H, 0:W].astype(float); u = (x + .5) / W * 2 - 1; ph = (y / H * turns + u * .35) % 1 * 2 - 1
    n = ndimage.gaussian_filter(rng.normal(size=(H, W)), (UP * .6, UP * 3)); n /= n.std()
    v = (.30 + .85 * np.sqrt(np.clip(1 - ph ** 2, 0, 1))) * (1 + .12 * n) * (.65 + .4 * np.sqrt(np.clip(1 - u ** 2, 0, 1)))
    return np.clip(v[..., None] * np.array(color), 0, 1), np.ones((H, W))


def metal(w, h, seed, color, star=False):
    rng = np.random.default_rng(seed); H, W = h * UP, w * UP
    y, x = np.mgrid[0:H, 0:W].astype(float); u = (x + .5) / W * 2 - 1; v = (y + .5) / H * 2 - 1
    n = ndimage.gaussian_filter(rng.normal(size=(H, W)), UP * 2.5); n /= n.std()
    if star:
        r = np.hypot(u, v); th = np.arctan2(v, u)
        s = .62 + .30 * (np.abs(r - .84) < .07) - .34 * (np.abs(r - .72) < .035) + .42 * (np.cos(th * 8) * .5 + .5) ** 6 * (r < .68) + .3 * (r < .14)
        s = s + .22 * np.clip(-(u + v) * .5, -1, 1)
    else:
        s = .42 + .62 * np.exp(-((u + .30) / .22) ** 2) + .18 * np.exp(-((u - .55) / .16) ** 2) - .30 * (np.abs(np.abs(v) - .80) < .05) - .22 * (np.abs(v) < .035)
    # A pin's head is round.
    return np.clip(ndimage.gaussian_filter(s * (1 + .10 * n), 1)[..., None] * np.array(color), 0, 1), np.clip((.97 - np.hypot(u, v)) * W / 6 + .5, 0, 1) if star else np.ones((H, W))


def oil(v, a, amount=1.):
    """A brush's edge: flats and ridges where a pencil would leave noise."""
    m = ndimage.gaussian_filter(ndimage.median_filter(v, (9, 5)), (3., .9)); s = ndimage.gaussian_filter(m, 5)
    return np.clip(m + (m - s) * .35 * amount, 0, 1)


def paint():
    sheet = np.zeros((SIZE, SIZE, 4))
    def put(name, v, a):
        x, y, w, h = SHEET[name]
        if v.ndim == 2: v = np.repeat(oil(v, a)[..., None], 3, 2)
        A = down(a); C = down(v * a[..., None]) / np.maximum(A, 1e-4)[..., None]
        # Colour runs on past the edge, so a lock seen small does not grow a halo.
        near = ndimage.distance_transform_edt(A < .02, return_distances=False, return_indices=True); C = C[near[0], near[1]]
        sheet[y:y + h, x:x + w, :3] = np.clip(C, 0, 1); sheet[y:y + h, x:x + w, 3] = np.clip(A, 0, 1)
    s = lambda n: SHEET[n][2:]
    put("lock0", *lock(*s("lock0"), 11)); put("lock1", *lock(*s("lock1"), 12, clumps=3, ragged=.42, taper=.72)); put("lock2", *lock(*s("lock2"), 13, clumps=5, ragged=.5, taper=.5))
    put("wave0", *lock(*s("wave0"), 21, wave=.085, turns=2.6, thin=.80, clumps=4)); put("wave1", *lock(*s("wave1"), 22, wave=.10, turns=3.4, thin=.78, clumps=3, ragged=.45))
    put("wisp0", *lock(*s("wisp0"), 31, clumps=3, strands=18, fill=False, thin=.8, ragged=.6)); put("wisp1", *lock(*s("wisp1"), 32, clumps=2, strands=11, fill=False, wave=.12, turns=2.2, thin=.7, ragged=.5))
    put("slick", *slick(*s("slick"), 41)); put("loc", *loc(*s("loc"), 51)); put("plait", *plait(*s("plait"), 61)); put("twist", *twist(*s("twist"), 71))
    put("curl0", *ringlets(*s("curl0"), 81, 80, 17, 4.6, .40)); put("curl1", *ringlets(*s("curl1"), 82, 60, 21, 5.2, .36))
    put("coil", *ringlets(*s("coil"), 83, 190, 19., 5.2, .45)); put("curls", *ringlets(*s("curls"), 84, 260, 11.5, 3.3, wrap=True)); put("crop", *crop(*s("crop"), 91))
    put("cloth", *woven(*s("cloth"), 101)); put("cord", *cord(*s("cord"), 102, (.45, .27, .15)))
    put("gold", *metal(*s("gold"), 103, (.80, .64, .34), True)); put("bead", *metal(*s("bead"), 104, (.84, .66, .34))); put("wood", *metal(*s("wood"), 105, (.46, .30, .18)))
    x, y, w, h = SHEET["shade"]; rng = np.random.default_rng(5)
    n = ndimage.gaussian_filter(rng.normal(size=(h, w)), (10, .9), mode="wrap"); sheet[y:y + h, x:x + w, :3] = np.clip(.25 + .07 * n / n.std(), .08, .5)[..., None]; sheet[y:y + h, x:x + w, 3] = 1
    put("fringe", *fringe(*s("fringe"), 6)); put("band", *cloth(*s("band"), 108, (.62, .24, .20))); put("spare", *cloth(*s("spare"), 107, (.62, .24, .20)))
    OUT.parent.mkdir(exist_ok=True)
    Image.fromarray((np.clip(sheet, 0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(OUT, optimize=True)
    hair = [n for n in SHEET if n[:4] in ("lock", "wave", "slic")]
    tot = num = 0
    for n in hair:
        x, y, w, h = SHEET[n]; q = sheet[y:y + h, x:x + w]; lin = ((q[..., 0] + .055) / 1.055) ** 2.4; tot += (lin * q[..., 3]).sum(); num += q[..., 3].sum()
    m = tot / num; print("mean light of the hair on the sheet: %.3f linear, %.3f as a grey, %.0f KB" % (m, 1.055 * m ** (1 / 2.4) - .055, OUT.stat().st_size / 1024))


if __name__ == "__main__":
    paint()
