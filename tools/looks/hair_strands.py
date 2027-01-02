"""Paints the one sheet of locks that every hairstyle is made from, hair by hair.

    python3 tools/looks/hair_strands.py        # game/art/painted/hair/locks.png

Where it is hair, the sheet has no colour and is not a picture of one: red is how light it is,
green which hair it is (the game breaks up the gloss by that, and varies the colour a little), blue
how far down the lock. Ties, pins and cloth keep the colours they have here. Alpha is where a lock
frays into nothing. Nothing is traced: every hair is laid by this script, the deep ones first
and in shadow. Needs numpy, scipy and Pillow.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

from hair_paint import noise, step

OUT = Path(__file__).resolve().parents[2] / "game/art/painted/hair/locks.png"
SIZE = 1024     # what SHEET is measured in
RES = 2048      # dots across the picture itself
UP = 4          # dots to one of SHEET while it is painted
# How light each is on the whole, as the eye sees it. hair.gdshader takes LIGHT for hair as it is coloured.
LIGHT = .46
ON_THE_WHOLE = dict(loc=.46, plait=.54, twist=.47, curl0=.34, curl1=.34, coil=.34, curls=.31, crop=.31, fringe=.34, shade=.20)
# Where each thing is: x, y, width, height. Hair runs down, root at the top.
SHEET = {
    "lock0": (0, 0, 112, 640), "lock1": (112, 0, 112, 640), "lock2": (224, 0, 112, 640),
    "wave0": (336, 0, 112, 640), "wave1": (448, 0, 112, 640),
    "wisp0": (560, 0, 64, 640), "wisp1": (624, 0, 64, 640),
    "slick": (688, 0, 144, 640), "loc": (832, 0, 48, 640), "plait": (880, 0, 80, 640), "twist": (960, 0, 64, 640),
    "curl0": (0, 640, 128, 256), "curl1": (128, 640, 128, 256), "coil": (256, 640, 256, 256), "crop": (512, 640, 256, 256),
    "cloth": (768, 640, 96, 256), "cord": (864, 640, 64, 256), "gold": (928, 640, 96, 96), "bead": (928, 736, 96, 96), "wood": (928, 832, 96, 64),
    "shade": (0, 896, 128, 128), "free": (128, 896, 128, 128), "fringe": (256, 896, 256, 128), "curls": (512, 896, 256, 128), "spare": (768, 896, 256, 128),
}


class Strands:
    """A lock painted hair by hair. Three things are kept of each: how light it is, which one it is (the
    game breaks up the gloss with that, and varies the colour) and how much it covers."""
    def __init__(self, w, h, seed):
        self.rng = np.random.default_rng(seed); self.w, self.h = w * UP, h * UP; self.t = np.arange(self.h) / self.h
        self.v, self.i, self.a = (np.zeros((self.h, self.w)) for _ in range(3)); self.i += .5

    def hair(self, cx, half, value, s=0., e=1., one=.5, cover=1., shade=.34):
        """cx and half (in units of the sheet) and value for every row; s and e: where it begins and ends."""
        H, W = self.h, self.w; r0, r1 = max(int(s * H), 0), min(int(e * H), H)
        if r1 - r0 < 4: return
        rows = np.arange(r0, r1); cx, half, value = (np.broadcast_to(q, (H,))[rows] for q in (cx, np.asarray(half) * UP, value))
        for wide, dark in ((2.6, True), (1., False)) if shade else ((1., False),):
            m = int(np.ceil(half.max() * wide + 1)); off = np.arange(-m, m + 1); c = np.round(cx).astype(int)[:, None] + off[None]; d = (c + .5 - cx[:, None]) / np.maximum(half[:, None] * wide, .3)
            a = np.clip((1 - np.abs(d)) * half[:, None] * wide + .35, 0, 1) * (np.abs(d) < 1.6); ok = (c >= 0) & (c < W); R = np.broadcast_to(rows[:, None], c.shape)[ok]; C = c[ok]; a = a[ok]
            if dark:          # what lies under it is a little darker beside it
                self.v[R, C] *= 1 - shade * a * .6; continue
            a = a * cover; v = (value[:, None] * (1.06 - .30 * d ** 2 - .05 * d))[ok]; A = self.a[R, C]; A2 = a + A * (1 - a)
            for M, x in ((self.v, v), (self.i, one)): M[R, C] = (x * a + M[R, C] * A * (1 - a)) / np.maximum(A2, 1e-6)
            self.a[R, C] = A2

    def done(self): return self.v, self.a, self.i


def lock(w, h, seed, clumps=4, strands=230, wave=0., turns=0., thin=1., ragged=.20, root=.030, bed=.86, gather=.66, spread=1., loose=.05, fine=1., width=(.28, .64)):
    """A lock of hair. Its hairs belong to a few small clumps, which part toward the ends and each draw to a
    point; a few go their own way. bed: how far down there is something dark behind the hairs."""
    S = Strands(w, h, seed); rng, H, W, t = S.rng, S.h, S.w, S.t
    mid = W / 2 + W * .018 * noise(rng, H, H * .18) + wave * W * np.sin(2 * np.pi * (t * turns + rng.random())) * step(0, .25, t)
    at = np.linspace(-1, 1, clumps) * (1 - .5 / clumps) + rng.normal(0, .22 / clumps, clumps); reach = W * .47 * thin
    drift = [a * (1 - .16 * step(.35, 1., t)) + .13 * noise(rng, H, H * .16) * step(.05, .6, t) for a in at]
    ends = np.clip(1 - ragged * rng.random(clumps) ** 1.3 * (.35 + .65 * np.abs(at)), .5, .995); ends[np.argmin(np.abs(at))] = .998
    tone = 1 + rng.normal(0, .09, clumps); big = 1.55 / clumps
    for k in range(clumps * 9 if bed else 0):          # the bed: hair in shadow, and not a hole
        u = ((k // clumps) - 4) / 4.6; k = k % clumps; q = np.clip(t / ends[k], 0, 1); half = reach * big * .15 * (1 - step(bed * .55, bed, q)) / UP; s = root * rng.uniform(.3, 2.1)
        S.hair(mid + (drift[k] * .80 + u * big * .80 * (1 - .5 * step(.3, 1., q))) * reach, np.maximum(half * step(s, s + .06, t), .05), .25 * tone[k] * (1 - .15 * abs(u)), s, ends[k] * bed * rng.uniform(.85, 1.1), .5, 1., 0.)
    n = int(strands * fine); order = []
    for i in range(n):
        k = int(rng.integers(clumps)); u = np.clip(rng.normal(0, .50), -1.25, 1.25); stray = rng.random() < loose; order.append((rng.random() - .35 * abs(u) + .25 * stray, k, u, stray))
    order.sort()
    for j, (_, k, u, stray) in enumerate(order):
        deep = j / n; whole = rng.random() < .72; s = root * abs(rng.normal(0, .8)) if whole else rng.uniform(.0, .45); e = ends[k] * (1 - abs(rng.normal(0, .055))) if rng.random() < .8 else ends[k] * rng.uniform(.55, .95)
        if e - s < .15: continue
        q = np.clip(t / ends[k], 0, 1); own = np.clip((t - s) / (e - s), 0, 1); draw = 1 - gather * step(.30, 1., q) ** 1.15
        if stray: draw = .55 + .45 * draw; u = u * 1.7
        x = mid + drift[k] * reach * .80 + (u * draw + .10 * noise(rng, H, H * .09) * (1 + 1.5 * stray) * (1 - .6 * q)) * reach * big * spread
        half = rng.uniform(*width) * (.55 + .45 * step(0, .12, own)) * (1 - step(.55, 1., own) * .78)
        lit = (.58 + .42 * deep ** .8) * (1.08 - .30 * min(abs(u), 1.) ** 2) * tone[k] * (1 + rng.normal(0, .12)) * (.82 + .18 * step(0, .08, t))
        S.hair(x, half, .60 * lit, s, e, np.clip(rng.normal(.5, .24), 0, 1), .96, .26)
    return S.done()


def slick(w, h, seed):
    """Hair drawn flat against the head: fine, close, even, ragged only where it begins."""
    S = Strands(w, h, seed); rng, H, W, t = S.rng, S.h, S.w, S.t; n = 560
    for i in range(30):
        x = (i + .5) / 30 * W; S.hair(x + W * .008 * noise(rng, H, H * .2), W / 30 * .95 / UP, .26, abs(rng.normal(0, .02)) + .025, 1., .5, 1., 0.)
    big = 1 + .10 * noise(rng, W, W * .030) + .05 * noise(rng, W, W * .010)          # a few hairs together catch the light, and the next few do not
    for i in range(n):
        x0 = rng.random() * W; whole = rng.random() < .6; s = abs(rng.normal(0, .030)) if whole or rng.random() < .2 else rng.uniform(0, .7); e = 1. if whole else min(s + rng.uniform(.3, .7), 1.); own = np.clip((t - s) / (e - s), 0, 1); last = e < 1.
        x = x0 + W * rng.normal(0, .030) * (own - .5) + W * .006 * noise(rng, H, H * .12); lit = np.interp(x, np.arange(W), big) * (.46 + .54 * (i / n) ** .8) * (1 + rng.normal(0, .11)) * (.64 + .36 * step(0, .08, t))
        S.hair(x, rng.uniform(.40, .90) * (.5 + .5 * step(0, .12, own)) * (1 - step(.6, 1., own) * .8 * last), .60 * lit, s, e, np.clip(rng.normal(.5, .24), 0, 1), .96)
    return S.done()


def plait(w, h, seed, turns=9):
    """Three strands over and under, seen from the front. Repeats down the sheet. Every leaf shows its hairs."""
    rng = np.random.default_rng(seed); H, W = h * UP, w * UP
    y, x = np.mgrid[0:H, 0:W].astype(float); x = (x + .5) / W * 2 - 1; t = y / H * turns
    v = np.zeros((H, W)); a = np.zeros((H, W)); z = np.full((H, W), -9.); one = np.full((H, W), .5)
    for side in (-1, 1):
        for k in range(-2, turns + 2):
            # One leaf: from the outside edge down to the middle and past it.
            ty = t - (k + (.0 if side < 0 else .5)); u = x * side; cx = .40; d = ty - (.95 - 1.15 * (u + .25))
            span = .60 * np.sqrt(np.clip(1 - ((u - cx) / .60) ** 2, 0, 1)) * .98; inside = np.abs(d) < span; across = np.where(span > 0, d / np.maximum(span, 1e-6), 0); along = np.clip((u + .2) / 1.2, 0, 1)
            height = np.sqrt(np.clip(1 - across ** 2, 0, 1)) * (1 - .35 * np.abs(along - .45)) - .62 * step(.55, 0, along) - .001 * k
            r = np.random.default_rng(seed * 31 + (k % turns) * 2 + (side > 0)); n = 40; hairs = ndimage.gaussian_filter1d(r.normal(size=n * 12), 2.4, mode="wrap"); hairs /= hairs.std(); ids = np.clip(r.normal(.5, .24, n), 0, 1)
            q = np.clip((across * (1 - .25 * along) + 1) * .5, 0, .999); s = hairs[(q * n * 12).astype(int)]
            tone = (.20 + .44 * np.sqrt(np.clip(1 - across ** 2, 0, 1))) * (1 + .17 * s) * (.46 + .66 * step(.0, .55, along)) * (1 - .34 * step(.84, 1.0, along)); put = inside & (height > z)
            v[put] = tone[put]; z[put] = height[put]; a[put] = 1; one[put] = ids[(q * n).astype(int)][put]
    a = np.maximum(a, (np.abs(x) < .55).astype(float)); v = np.where((a > 0) & (v == 0), .13, v)
    return ndimage.gaussian_filter(v, .8), ndimage.gaussian_filter(a, 1.), one


def twist(w, h, seed, turns=11):
    """Two strands wound round each other. Repeats down the sheet."""
    rng = np.random.default_rng(seed); H, W = h * UP, w * UP
    y, x = np.mgrid[0:H, 0:W].astype(float); x = (x + .5) / W * 2 - 1; t = y / H * turns; ph = (t - x * .55) % 1; across = ph * 2 - 1
    fine = ndimage.gaussian_filter1d(rng.normal(size=2048), 3, mode="wrap"); fine /= fine.std(); ids = np.clip(rng.normal(.5, .24, 2048), 0, 1); q = np.floor(t - x * .55) % turns
    at = ((ph * 420 + q * 331) % 2048).astype(int); v = (.16 + .46 * np.sqrt(np.clip(1 - across ** 2, 0, 1))) * (1 + .17 * fine[at]) * (.62 + .42 * np.sqrt(np.clip(1 - x ** 2, 0, 1)))
    edge = .80 + .13 * np.sqrt(np.clip(1 - across ** 2, 0, 1)); return v, np.clip((edge - np.abs(x)) * W / 5 + .5, 0, 1), ids[((ph * 42 + q * 33) % 2048).astype(int)]


def ringlets(w, h, seed, coils, size, thick, bed=0., wrap=False, hairs=9, ragged=.10):
    """A mass of small curls: rings and hooks, each a few hairs that keep together, one over another. wrap: repeats both ways."""
    rng = np.random.default_rng(seed); H, W = h * UP, w * UP; v = np.full((H, W), .13); a = np.zeros((H, W)); one = np.full((H, W), .5); y, x = np.mgrid[0:H, 0:W].astype(float); cx, cy = W / 2, H / 2
    if bed:
        q = np.hypot((x - cx) / (W * bed), (y - cy) / (H * bed)); wob = ndimage.gaussian_filter(rng.normal(size=(H, W)), UP * 7); wob /= wob.std(); a = np.clip((.86 - q + ragged * wob) * 7, 0, 1)
    pts = sorted([(np.sqrt(rng.random()) * (1. if bed else .8), rng.random() * 2 * np.pi) for _ in range(coils)], key=lambda p: -p[0] + rng.normal(0, .3))
    if wrap: a[:] = 1; pts = [(x_ + ox, y_ + oy, sd) for x_, y_, sd in [(rng.random() * W, rng.random() * H, int(rng.integers(1 << 30))) for _ in range(coils)] for ox in (-W, 0, W) for oy in (-H, 0, H)]
    for j, p_ in enumerate(pts):
        if wrap: px, py, sd = p_; rad = .35; rng = np.random.default_rng(sd)
        else: rad, ang = p_; px = cx + np.cos(ang) * rad * W * (bed or .36) * .95; py = cy + np.sin(ang) * rad * H * (bed or .40) * .95
        R = size * UP * rng.uniform(.6, 1.3); turn = rng.random() * 2 * np.pi; sweep = rng.uniform(1.2, 1.95) * np.pi; sq = rng.uniform(.45, 1.); tilt = rng.random() * np.pi; wide = thick * UP * rng.uniform(.7, 1.3); m = int(R + wide * 2 + 4)
        x0, x1, y0, y1 = max(int(px) - m, 0), min(int(px) + m, W), max(int(py) - m, 0), min(int(py) + m, H)
        if x1 <= x0 or y1 <= y0: continue
        X = x[y0:y1, x0:x1] - px; Y = y[y0:y1, x0:x1] - py; X, Y = X * np.cos(tilt) + Y * np.sin(tilt), (-X * np.sin(tilt) + Y * np.cos(tilt)) / sq
        r = np.hypot(X, Y); th = (np.arctan2(Y, X) - turn) % (2 * np.pi); on = th < sweep; s = th / sweep; w2 = wide * (1 - .70 * step(.55, 1, s)) * (.55 + .45 * step(0, .18, s)); d = (r - R * (1 - .36 * s)) / np.maximum(w2, .5)
        lines = rng.normal(0, 1, hairs + 2); i = np.clip(((d + 1) * .5 * hairs), 0, hairs - .01); edge = np.abs(i - np.floor(i) - .5) * 2; al = np.clip((1 - np.abs(d)) * w2 / 1.6 + .3, 0, 1) * on * (np.abs(d) < 1.25) * (1 - .55 * edge ** 3 * step(.5, 1, s))
        top = 1 + .34 * np.clip(-np.sin(np.arctan2(y[y0:y1, x0:x1] - py, x[y0:y1, x0:x1] - px) + .5), -.7, 1); col = (.20 + .34 * np.sqrt(np.clip(1 - d ** 2, 0, 1))) * (1 + .14 * lines[i.astype(int)] - .20 * edge ** 2) * top * (1.06 - .34 * rad) * rng.uniform(.85, 1.15)
        dark = np.clip((1.9 - np.abs(d)) * 1.1, 0, 1) * on * .55; V = v[y0:y1, x0:x1]; A = a[y0:y1, x0:x1]; I = one[y0:y1, x0:x1]
        V[:] = V * (1 - dark) + .08 * dark; V[:] = V * (1 - al) + col * al; I[:] = I * (1 - al) + np.clip(.5 + .24 * lines[i.astype(int)], 0, 1) * al; A[:] = np.maximum(A, al)
    return v, a, one


def crop(w, h, seed, strokes=11000):
    """Cropped hair: short strokes all leaning one way. The game fades it with alpha."""
    rng = np.random.default_rng(seed); H, W = h * UP, w * UP; v = np.full((H, W), .22); level = np.zeros((H, W)); one = np.full((H, W), .5)
    for i in range(strokes):
        px, py = rng.random() * W, rng.random() * H; n = int(UP * rng.uniform(5, 12)); lean = rng.normal(0, .30); wide = UP * rng.uniform(.30, .55); val = np.clip(rng.normal(.47, .11), .16, .85) * (.5 + .5 * i / strokes); hgt = rng.random(); which = np.clip(rng.normal(.5, .24), 0, 1)
        f = np.arange(n) / n; off = np.arange(-3, 4); c = px + lean * np.arange(n); d = np.abs(np.round(c)[:, None] + off - c[:, None]); al = np.clip(wide * (1 - .75 * f)[:, None] - d + .5, 0, 1); R = np.broadcast_to(((py + np.arange(n)).astype(int) % H)[:, None], al.shape); C = (np.round(c).astype(int)[:, None] + off) % W
        v[R, C] = v[R, C] * (1 - al) + (val * (.72 + .45 * f))[:, None] * al; one[R, C] = one[R, C] * (1 - al) + which * al; level[R, C] = np.maximum(level[R, C], (.35 + .65 * hgt) * (al > .4))
    level = ndimage.gaussian_filter(level, 1., mode="wrap"); return v, .46 + .54 * level / level.max(), one


def fringe(w, h, seed):
    """Fine hairs growing out of the skin along a hairline: each on its own and no two starting level,
    few at the edge and thick where the hair begins. Repeats across."""
    S = Strands(w, h, seed); rng, H, W, t = S.rng, S.h, S.w, S.t; big = noise(rng, W, W * .05)          # here they start a little sooner, there a little later
    def draw(x0, s, lean, thick, v, bend, e=1.):
        q = np.clip((t - s) / max(e - s, .05), 0, 1); which = np.clip(rng.normal(.5, .24), 0, 1); path = lean * H * (t - s) + bend * W * .012 * np.sin(q * 2.6)
        for off in (-W, 0, W): S.hair(off + x0 + path, thick * (.25 + .75 * step(0, .55, q)) * (1 - step(.7, 1, q) * (e < 1)) + .02, v * (.74 + .4 * t), s, e, which, .95, .12)
    for i in range(1500):
        x0 = rng.random() * W; s = np.clip(.06 + .62 * rng.beta(1.5, 1.5) + .05 * np.interp(x0, np.arange(W), big), .01, .9); draw(x0, s, rng.normal(.06, .09), rng.uniform(.14, .34), .44 * (1 + rng.normal(0, .15)), rng.normal(0, .6))
    return S.done()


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
    """A headscarf's cloth, along the way it is wound. It is dyed in the game (hair.gdshader), so this says only how light it
    is (red), where its pattern is (green) and where its dark lines are (blue): a broad pale border, a narrow one, and
    a row of lozenges between. Folds run along the band. Repeats down the sheet."""
    rng = np.random.default_rng(seed); H, W = h * UP, w * UP
    y, x = np.mgrid[0:H, 0:W].astype(float); u = (x + .5) / W; t = y / H
    pale, dark = np.zeros((H, W)), np.zeros((H, W)); wob = .010 * np.sin(2 * np.pi * t * 2) + .006 * np.sin(2 * np.pi * t * 5 + 1)
    bar = lambda a, b: step(a - .012, a, u + wob) * (1 - step(b, b + .012, u + wob))
    pale = np.maximum(pale, bar(.76, .87)); pale = np.maximum(pale, bar(.070, .105)); dark = np.maximum(dark, bar(.70, .735)); dark = np.maximum(dark, bar(.895, .925))
    n = 9           # lozenges, printed by hand and not quite level, each with a heart of the ground
    for k in range(n):
        cy = (k + .10 * rng.normal()) / n; d = np.abs(u + wob - .40 - .006 * rng.normal()) / .135 + np.abs((t - cy + .5) % 1 - .5) * h / w / .105
        pale = np.maximum(pale, np.clip((1 - d) * 5, 0, 1)); pale *= 1 - np.clip((.48 - d) * 7, 0, 1)
    fold = noise(rng, W, W * .055) * .55 + noise(rng, W, W * .02) * .25; slow = ndimage.gaussian_filter(rng.normal(size=(H, W)), (H * .10, W * .05), mode="wrap"); slow /= slow.std()
    thread = .035 * np.sin(y / UP * 2.4) * np.sin(x / UP * 2.4); light = .90 + .15 * fold + .08 * slow + thread
    return np.stack([np.clip(light, .35, 1.25) * .72, pale * .92, dark * .8], -1), np.ones((H, W))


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


def down(img, k=UP * SIZE // RES):
    h, w = img.shape[:2]
    return img.reshape(h // k, k, w // k, k, *img.shape[2:]).mean((1, 3))


REPEATS = ("crop", "curls", "loc", "plait", "twist")          # laid end to end: no end of these is a root


def paint():
    sheet = np.zeros((RES, RES, 4)); k = RES // SIZE
    def put(name, v, a, one=None):
        x, y, w, h = (q * k for q in SHEET[name])
        if v.ndim == 2: v = np.stack([v, np.full(v.shape, .5) if one is None else one, np.full(v.shape, .5) if name in REPEATS else np.broadcast_to(np.linspace(0, 1, len(v))[:, None], v.shape)], -1)
        A = down(a); C = down(v * a[..., None]) / np.maximum(A, 1e-4)[..., None]
        want = ON_THE_WHOLE.get(name, LIGHT if name[:4] in ("lock", "wave", "wisp", "slic") else None)
        if want:
            lin = lambda q: np.where(q <= .04045, q / 12.92, ((q + .055) / 1.055) ** 2.4)
            for _ in range(4): C[..., 0] = np.clip(C[..., 0] * (lin(np.array(want)) / ((lin(C[..., 0]) * A).sum() / A.sum())) ** .45, 0, 1)
        # Colour runs on past the edge, so a lock seen small does not grow a halo.
        near = ndimage.distance_transform_edt(A < .02, return_distances=False, return_indices=True); C = C[near[0], near[1]]
        sheet[y:y + h, x:x + w, :3] = np.clip(C, 0, 1); sheet[y:y + h, x:x + w, 3] = np.clip(A, 0, 1)
    s = lambda n: SHEET[n][2:]
    put("lock0", *lock(*s("lock0"), 11)); put("lock1", *lock(*s("lock1"), 12, clumps=3, ragged=.34)); put("lock2", *lock(*s("lock2"), 13, clumps=5, ragged=.40, loose=.08))
    put("wave0", *lock(*s("wave0"), 21, wave=.050, turns=2.2, thin=.88, clumps=4)); put("wave1", *lock(*s("wave1"), 22, wave=.055, turns=3.0, thin=.80, clumps=3, ragged=.38, loose=.08))
    put("wisp0", *lock(*s("wisp0"), 31, clumps=3, strands=34, bed=0, thin=.9, ragged=.45, gather=.62, loose=.2, width=(.30, .56))); put("wisp1", *lock(*s("wisp1"), 32, clumps=2, strands=27, bed=0, wave=.08, turns=2.2, thin=.8, ragged=.35, gather=.66, loose=.2, width=(.30, .56)))
    put("slick", *slick(*s("slick"), 41)); put("loc", *loc(*s("loc"), 51)); put("plait", *plait(*s("plait"), 61)); put("twist", *twist(*s("twist"), 71))
    put("curl0", *ringlets(*s("curl0"), 81, 120, 15, 3.6, .40)); put("curl1", *ringlets(*s("curl1"), 82, 90, 19, 4.2, .36))
    put("coil", *ringlets(*s("coil"), 83, 620, 11., 2.1, .40, hairs=4, ragged=.22)); put("curls", *ringlets(*s("curls"), 84, 420, 10., 2.3, wrap=True, hairs=5)); put("crop", *crop(*s("crop"), 91))
    put("cloth", *woven(*s("cloth"), 101)); put("cord", *cord(*s("cord"), 102, (.45, .27, .15)))
    put("gold", *metal(*s("gold"), 103, (.80, .64, .34), True)); put("bead", *metal(*s("bead"), 104, (.84, .66, .34))); put("wood", *metal(*s("wood"), 105, (.46, .30, .18)))
    x, y, w, h = (q * k for q in SHEET["shade"]); rng = np.random.default_rng(5); n = ndimage.gaussian_filter(rng.normal(size=(h, w)), (22, .9), mode="wrap"); n /= n.std(); m = ndimage.gaussian_filter(rng.normal(size=(h, w)), (9, .7), mode="wrap"); m /= m.std()
    sheet[y:y + h, x:x + w, 0] = np.clip(.20 + .05 * n, .05, .5); sheet[y:y + h, x:x + w, 1] = np.clip(.5 + .2 * n, 0, 1); sheet[y:y + h, x:x + w, 3] = np.clip(.72 + .20 * m, .46, 1)          # solid as it is, and where the game fades it, it goes hair by hair
    put("fringe", *fringe(*s("fringe"), 6))
    OUT.parent.mkdir(exist_ok=True); Image.fromarray((np.clip(sheet, 0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(OUT, optimize=True)


if __name__ == "__main__":
    paint()
