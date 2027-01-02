"""Brushes for hair painted as the figures are, in oils: thick to thin, dark between and light on top.

The crowns and the beards are still painted with these (hair_crest.py, beard_paint.py). Hair itself is laid
hair by hair now (hair_strands.py). Nothing is traced. Needs numpy, scipy and Pillow.
"""
import numpy as np
from PIL import Image
from scipy import ndimage

UP = 3          # painted large, then brought down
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
