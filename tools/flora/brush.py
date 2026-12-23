"""Shared drawing helpers for the flora tools: leaves, blades and stems with
Skia, and the sheet they are laid out on.

Needs Python 3.11, numpy, scipy, pillow and skia-python.
"""
import math

import numpy as np
import skia
from PIL import Image
from scipy import ndimage

SCALE = 3  # drawn this much larger, then reduced


def rgb(value):
    """'5b6a2a' -> float rgb 0..1"""
    return np.array([int(value[i:i + 2], 16) for i in (0, 2, 4)]) / 255.


def mix(a, b, t):
    return np.asarray(a) * (1 - t) + np.asarray(b) * t


def ramp(stops, t):
    t = min(max(t, 0.), 1.) * (len(stops) - 1)
    i = min(int(t), len(stops) - 2)
    return mix(stops[i], stops[i + 1], t - i)


def ink(color, alpha=1.):
    r, g, b = (float(min(max(c, 0.), 1.)) for c in color)
    return skia.Color4f(r, g, b, alpha)


def fill(color, alpha=1.):
    return skia.Paint(AntiAlias=True, Color4f=ink(color, alpha))


def pen(color, width, alpha=1.):
    return skia.Paint(AntiAlias=True, Color4f=ink(color, alpha), Style=skia.Paint.kStroke_Style,
                      StrokeWidth=float(width), StrokeCap=skia.Paint.kRound_Cap,
                      StrokeJoin=skia.Paint.kRound_Join)


class Sheet:
    """A square canvas in cell units: x 0..1 left to right, y 0..1 from the
    bottom up, reduced to `size` pixels when finished."""

    def __init__(self, size=256, wide=1.):
        self.size, self.wide = size, wide
        n = size * SCALE
        self.surface = skia.Surface(int(n * wide), n)
        self.c = self.surface.getCanvas()
        self.c.clear(skia.Color4f(0, 0, 0, 0))
        self.c.translate(0, n)
        self.c.scale(n, -n)

    def array(self):
        # skia's snapshot: premultiplied RGBA8
        a = self.surface.makeImageSnapshot().toarray(colorType=skia.kRGBA_8888_ColorType,
                                                      alphaType=skia.kPremul_AlphaType) if False else \
            np.array(self.surface.makeImageSnapshot().convert(alphaType=skia.kPremul_AlphaType,
                                                              colorType=skia.kRGBA_8888_ColorType))
        a = a.astype(np.float32) / 255.
        k = SCALE
        h, w = a.shape[:2]
        a = a.reshape(h // k, k, w // k, k, 4).mean((1, 3))
        return a


def straight(a, spread=True):
    """Premultiplied to straight alpha, with colour carried out under the
    clear pixels so that mipmaps never pick up a dark rim."""
    alpha = a[..., 3]
    out = a.copy()
    out[..., :3] = a[..., :3] / np.maximum(alpha, 1e-4)[..., None]
    if spread:
        solid = alpha > .35
        if solid.any():
            near = ndimage.distance_transform_edt(~solid, return_distances=False, return_indices=True)
            blur = out[..., :3][near[0], near[1]]
            out[..., :3] = np.where(solid[..., None], out[..., :3], blur)
    return np.clip(out, 0, 1)


# --- leaves ---------------------------------------------------------------

def outline(shape):
    """Half outline of a leaf: (along 0..1, half width) from stalk to tip."""
    t = np.linspace(0, 1, 15)
    if shape == "oak":
        body = np.sin(np.pi * np.clip(t, 0, 1) ** .8) ** .7 * (.55 + .45 * t)
        w = body * (.74 + .36 * np.cos(t * math.tau * 3.6 + .9))
    elif shape == "round":
        w = np.sin(np.pi * t ** .85) ** .6
    elif shape == "ovate":
        w = np.sin(np.pi * t ** .62) ** .9
    elif shape == "lance":
        w = np.sin(np.pi * t ** .8) ** .8
    elif shape == "toothed":
        w = np.sin(np.pi * t ** .6) ** .8 * (1 + .16 * np.where(np.arange(15) % 2, 1, -1))
    else:
        raise KeyError(shape)
    w[0] = w[-1] = 0
    return t, np.maximum(w, 0)


def leaf(c, x, y, angle, length, width, shape, color, lit=.18, rib=True):
    """One leaf from its stalk, angle in radians (0 right, up positive). One
    half catches the light and the other falls away, with a paler midrib."""
    t, w = outline(shape)
    ca, sa = math.cos(angle), math.sin(angle)

    def at(along, off):
        return x + ca * along * length - sa * off * width, y + sa * along * length + ca * off * width

    # The half that faces up and left is the lit one.
    side = 1. if (-sa * -.5 + ca * .8) > 0 else -1.
    for half, shade in ((-side, 1. - lit), (side, 1. + lit)):
        p = skia.Path()
        p.moveTo(*at(0, 0))
        for a, b in zip(t, w):
            p.lineTo(*at(a, b * half))
        p.lineTo(*at(1, 0))
        p.close()
        c.drawPath(p, fill(np.asarray(color) * shade))
    if rib:
        c.drawLine(*at(0, 0), *at(.86, 0), pen(np.asarray(color) * 1.28 + .03, width * .10, .75))


def blade(c, x, y, tall, lean, width, color, tip=None, curl=0.):
    """A blade of grass from its root, tapering to a point and bending over."""
    tip = np.asarray(color) * 1.35 if tip is None else np.asarray(tip)
    n = 7
    pts = []
    for i in range(n + 1):
        t = i / n
        pts.append((x + lean * t * t + curl * t ** 3, y + tall * t * (1 - .18 * abs(lean) / max(tall, .01) * t)))
    left, right = [], []
    for i, (px, py) in enumerate(pts):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, n)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        s = math.hypot(dx, dy) or 1
        w = width * .5 * (1 - (i / n) ** 1.7)
        left.append((px - dy / s * w, py + dx / s * w))
        right.append((px + dy / s * w, py - dx / s * w))
    shader = skia.GradientShader.MakeLinear(
        [skia.Point(x, y), skia.Point(x, y + tall)],
        [ink(np.asarray(color) * .55), ink(color), ink(tip)], [0., .45, 1.])
    p = skia.Path()
    p.moveTo(*left[0])
    for q in left[1:] + right[::-1]:
        p.lineTo(*q)
    p.close()
    c.drawPath(p, skia.Paint(AntiAlias=True, Shader=shader))
    return pts[-1]


def curve(c, points, color, width):
    p = skia.Path()
    p.moveTo(*points[0])
    if len(points) == 3:
        p.quadTo(*points[1], *points[2])
    else:
        for q in points[1:]:
            p.lineTo(*q)
    c.drawPath(p, pen(color, width))


def noise(n, scale, seed, octaves=4, gain=.5):
    """Tiling cloud noise, n x n, 0..1, `scale` waves across."""
    out, amp, total = np.zeros((n, n)), 1., 0.
    for o in range(octaves):
        k = int(scale * 2 ** o)
        if k > n // 2:
            break
        r = np.random.default_rng(seed * 131 + o).random((k, k))
        grid = np.arange(n) * k / n
        i = grid.astype(int)
        f = grid - i
        f = f * f * (3 - 2 * f)
        a, b = r[i % k], r[(i + 1) % k]
        rows = a * (1 - f[:, None]) + b * f[:, None]
        a, b = rows[:, i % k], rows[:, (i + 1) % k]
        out += amp * (a * (1 - f) + b * f)
        total += amp
        amp *= gain
    out /= total
    lo, hi = np.percentile(out, [1, 99])
    return np.clip((out - lo) / (hi - lo), 0, 1)


def save(array, path):
    Image.fromarray((np.clip(array, 0, 1) * 255 + .5).astype(np.uint8)).save(path, optimize=True)
