"""Painted maps for the fine-detail character trial (tools/fine.py). NumPy only.

Every piece of the figure owns a rectangle of one 2048 px atlas. A Canvas is
that rectangle measured in metres of cloth, so patterns are written at their
real size: a 3 mm weave, a 2 cm trim band, a fold 8 mm deep. From each canvas
the atlas keeps colour, height, roughness, metal and alpha. Heights become the
normal map, and they also shade the colour a little, as a painter would.

Two files are written: <name>_albedo.png (sRGB colour, alpha for hair) and
<name>_normal.png (normal X and Y, roughness in blue, metal in alpha).
"""

import struct
import zlib
from pathlib import Path

import numpy as np

import paintskin
from finegeo import ATLAS, smooth


def rgb(code):
    return np.array([b / 255 for b in bytes.fromhex(code)])


# ---------------------------------------------------------------- noise

def lattice(ix, iy, seed):
    """A repeatable random number in 0..1 for every integer cell."""
    h = np.sin(ix * 127.1 + iy * 311.7 + seed * 74.7) * 43758.5453
    return h - np.floor(h)


def value_noise(x, y, seed=0):
    ix, iy = np.floor(x), np.floor(y)
    fx, fy = x - ix, y - iy
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b = lattice(ix, iy, seed), lattice(ix + 1, iy, seed)
    c, d = lattice(ix, iy + 1, seed), lattice(ix + 1, iy + 1, seed)
    return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy


def fbm(x, y, freq, seed=0, octaves=4, gain=.5):
    """Layered noise, about 0..1, `freq` features to the metre."""
    out, amp, total = 0.0, 1.0, 0.0
    for k in range(octaves):
        out = out + amp * value_noise(x * freq * 2 ** k, y * freq * 2 ** k, seed + 17 * k)
        total += amp
        amp *= gain
    return out / total


def worley(x, y, pitch, seed=0):
    """Distance to the nearest and second nearest of scattered points, in cells."""
    gx, gy = x / pitch, y / pitch
    ix, iy = np.floor(gx), np.floor(gy)
    f1 = np.full(np.shape(gx), 9.0)
    f2 = np.full(np.shape(gx), 9.0)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            cx = ix + dx + lattice(ix + dx, iy + dy, seed)
            cy = iy + dy + lattice(ix + dx, iy + dy, seed + 5)
            d = np.hypot(gx - cx, gy - cy)
            f2 = np.where(d < f1, f1, np.minimum(f2, d))
            f1 = np.minimum(f1, d)
    return f1, f2


def blur(a, radius):
    """Box blur, twice, by running sums. Edges hold."""
    if radius < 1:
        return a
    r = int(radius)
    for axis in (0, 1):
        for _ in range(2):
            pad = [(0, 0)] * a.ndim
            pad[axis] = (r + 1, r)
            c = np.cumsum(np.pad(a, pad, mode="edge"), axis)
            n = a.shape[axis]
            hi = np.take(c, np.arange(2 * r + 1, 2 * r + 1 + n), axis)
            lo = np.take(c, np.arange(0, n), axis)
            a = (hi - lo) / (2 * r + 1)
    return a


# ---------------------------------------------------------------- canvas

class Canvas:
    """One rectangle of the atlas, measured in metres: x across, y down."""

    def __init__(self, rect, width, height, base, rough=.9):
        _, _, self.w, self.h = rect
        self.rect, self.size = rect, (width, height)
        self.s, self.t = np.meshgrid((np.arange(self.w) + .5) / self.w, (np.arange(self.h) + .5) / self.h)
        self.x, self.y = self.s * width, self.t * height
        self.rgb = np.broadcast_to(np.asarray(base, float), (self.h, self.w, 3)).copy()
        self.height = np.zeros((self.h, self.w))
        self.rough = np.full((self.h, self.w), rough)
        self.metal = np.zeros((self.h, self.w))
        self.alpha = np.ones((self.h, self.w))
        # Parts of the canvas the baked contact shadow must not darken.
        self.lit = np.zeros((self.h, self.w))

    def tint(self, colour, mask):
        m = np.clip(mask, 0, 1)[..., None]
        self.rgb = self.rgb * (1 - m) + np.asarray(colour, float) * m

    def shade(self, factor):
        self.rgb = self.rgb * np.asarray(factor)[..., None]

    def relief(self, reach=.006, depth=30.0):
        """Shade the colour from the height: hollows darker, crests lighter."""
        px = reach * self.w / self.size[0]
        cavity = (self.height - blur(self.height, px)) * depth
        self.shade(np.clip(1 + cavity, .55, 1.25))

    def thread(self, mask, colour, raise_by=.0005, rough=.55, metal=0.0):
        """Embroidery: coloured, raised and a little glossier than the cloth."""
        m = np.clip(mask, 0, 1)
        self.tint(colour, m)
        self.height += m * raise_by
        self.rough = self.rough * (1 - m) + rough * m
        self.metal = self.metal * (1 - m) + metal * m


class Atlas:
    def __init__(self, rects, size=ATLAS):
        self.rects, self.size = rects, size
        self.rgb = np.full((size, size, 3), .5)
        self.alpha = np.ones((size, size))
        self.normal = np.zeros((size, size, 2))
        self.rough = np.full((size, size), .9)
        self.metal = np.zeros((size, size))
        self.lit = np.zeros((size, size))
        self.shadow = None

    def canvas(self, name, width, height, base, rough=.9):
        return Canvas(self.rects[name], width, height, base, rough)

    def put(self, c):
        x0, y0, w, h = c.rect
        box = (slice(y0, y0 + h), slice(x0, x0 + w))
        self.rgb[box], self.alpha[box], self.rough[box], self.metal[box] = c.rgb, c.alpha, c.rough, c.metal
        self.lit[box] = c.lit
        # Slopes in metres per metre. Image rows run down, V runs up.
        gx = np.gradient(c.height, axis=1) * w / c.size[0]
        gy = np.gradient(c.height, axis=0) * h / c.size[1]
        n = np.stack([-gx, gy, np.ones_like(gx)], -1)
        n /= np.linalg.norm(n, axis=-1, keepdims=True)
        self.normal[box] = n[..., :2]

    def save(self, stem):
        colour = np.clip(self.rgb, 0, 1)
        if self.shadow is not None:
            # Contact shadow, warm and never black, as in the paintings.
            ao = np.clip(blur(self.shadow, 1), 0, 1)
            ao = 1 - (1 - ao) * (1 - self.lit)
            depth = (1 - ao)[..., None]
            colour = colour * (.3 + .7 * ao[..., None] ** .9) * (1 - depth * np.array([0, .05, .09]))
        rgba = np.concatenate([colour, self.alpha[..., None]], -1)
        write_png(str(stem) + "_albedo.png", to_bytes(rgba))
        packed = np.concatenate([self.normal * .5 + .5, self.rough[..., None], self.metal[..., None]], -1)
        write_png(str(stem) + "_normal.png", to_bytes(packed))


def to_bytes(a):
    return (np.clip(a, 0, 1) * 255).round().astype(np.uint8)


def write_png(path, rgba):
    """A plain, deterministic RGBA PNG without extra libraries."""
    h, w, _ = rgba.shape
    raw = b"".join(b"\x00" + rgba[y].tobytes() for y in range(h))

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xffffffff)

    Path(path).write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
                           + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


# ---------------------------------------------------------------- patterns

def weave(x, y, pitch):
    """Plain weave: height 0..1, threads `pitch` metres apart."""
    over = (np.floor(x / pitch) + np.floor(y / pitch)) % 2
    a = np.abs(np.sin(np.pi * x / pitch)) ** .6
    b = np.abs(np.sin(np.pi * y / pitch)) ** .6
    return np.where(over > 0, a * (.55 + .45 * b), b * (.55 + .45 * a) * .9)


def twill(x, y, pitch):
    """Diagonal ribs."""
    return .5 + .5 * np.sin(2 * np.pi * (x + y) / pitch) * (.7 + .3 * np.sin(2 * np.pi * (x - y) / (pitch * .5)))


def boucle(x, y, pitch, seed):
    """Nubby wool: a field of small soft bumps of uneven size."""
    f1, f2 = worley(x, y, pitch, seed)
    return np.clip(1 - f1 * 1.25, 0, 1) ** 1.3, f2 - f1


def swirl(x, y, scale, seed, width=.09):
    """Thin curling lines, like a tone-on-tone brocade or tooled leather."""
    wx = fbm(x, y, 1 / scale, seed) * 2 - 1
    wy = fbm(x, y, 1 / scale, seed + 3) * 2 - 1
    v = np.sin((x + scale * 1.6 * wx) * 2 * np.pi / (scale * .55)) * np.sin((y + scale * 1.6 * wy) * 2 * np.pi / (scale * .55))
    return 1 - smooth(np.abs(v), 0, width)


def line(d, at, width, soft=.25):
    """A stripe `width` wide centred `at` along distance d (all metres)."""
    return 1 - smooth(np.abs(d - at), width * (.5 - soft * .5), width * (.5 + soft * .5))


def border(d, along, width, kind, pitch=None):
    """An embroidered band whose outer edge is at d = 0. Returns a thread mask.

    Two rails with a running figure between them: `knot` two crossing waves,
    `zigzag`, `lattice` of small diamonds, or `chain` of diamonds with a dot.
    """
    pitch = pitch or width * 1.1
    rail = width * .09
    mask = np.maximum(line(d, width * .12, rail), line(d, width * .88, rail))
    v = (d - width * .5) / (width * .26)      # -1..1 between the rails
    u = along / pitch
    f = u - np.floor(u)
    inside = (np.abs(v) < 1.15)
    th = .2
    if kind == "knot":
        w1, w2 = np.sin(2 * np.pi * u), np.sin(2 * np.pi * u + np.pi)
        fig = np.maximum(1 - smooth(np.abs(v - .8 * w1), th * .6, th * 1.3), 1 - smooth(np.abs(v - .8 * w2), th * .6, th * 1.3))
    elif kind == "zigzag":
        tri = 2 * np.abs(2 * f - 1) - 1
        fig = 1 - smooth(np.abs(v - .85 * tri), th * .7, th * 1.5)
        fig = np.maximum(fig, 1 - smooth(np.hypot((f - .5) * 2.2, v + .45), .12, .3))
    elif kind == "lattice":
        a, b = (u + v * .5) % 1, (u - v * .5) % 1
        fig = np.maximum(1 - smooth(np.abs(a - .5), .07, .16), 1 - smooth(np.abs(b - .5), .07, .16))
    else:
        dia = np.abs(f - .5) * 2 + np.abs(v) * .9
        fig = np.maximum(1 - smooth(np.abs(dia - .72), .08, .2), 1 - smooth(np.hypot((f - .5) * 2, v), .1, .26))
    return np.maximum(mask, fig * inside)


def stitches(d, along, at, pitch=.006, length=.6, width=.0012):
    """A row of running stitches at distance `at` from an edge."""
    dash = (along / pitch) % 1 < length
    return line(d, at, width) * dash


def star(x, y, cx, cy, r, rays=8):
    """A small embroidered star: four long rays, four short, a bright heart."""
    dx, dy = np.abs(x - cx) / r, np.abs(y - cy) / r
    long_ = np.clip(1 - (np.sqrt(dx) + np.sqrt(dy)), 0, 1)
    out = smooth(long_, 0, .12)
    if rays == 8:
        ex, ey = np.abs(dx - dy) * .7071 / .55, (dx + dy) * .7071 / .55
        out = np.maximum(out, smooth(np.clip(1 - (np.sqrt(ex) + np.sqrt(ey)), 0, 1), 0, .12))
    return np.maximum(out, 1 - smooth(np.hypot(dx, dy), .12, .22))


def segment(x, y, a, b, width, dash=None):
    """A stitched line from a to b, optionally dotted (`dash` metres a dot)."""
    ax, ay = a
    bx, by = b
    length = max(np.hypot(bx - ax, by - ay), 1e-9)
    tx, ty = (bx - ax) / length, (by - ay) / length
    t = (x - ax) * tx + (y - ay) * ty
    d = np.abs((x - ax) * ty - (y - ay) * tx)
    m = (1 - smooth(d, width * .4, width)) * (t > 0) * (t < length)
    if dash:
        m = m * ((t / dash) % 1 < .5)
    return m


def constellation(c, stars, links, colour, scale=1.0):
    """Stars joined by dotted thread. Positions in metres on the canvas."""
    m = np.zeros_like(c.x)
    for a, b in links:
        m = np.maximum(m, segment(c.x, c.y, stars[a][:2], stars[b][:2], .0016 * scale, .0075) * .8)
    for sx, sy, r in stars:
        m = np.maximum(m, star(c.x, c.y, sx, sy, r * scale, 8 if r > .009 else 4))
    c.thread(m, colour, .0005, .5, .15)
    return m


def leather(c, base, seed, grain=.0035, tooling=0.0, wear=None):
    """Worn, grained leather over the whole canvas."""
    x, y = c.x, c.y
    mottle = fbm(x, y, 22, seed, 5)
    c.rgb[:] = np.asarray(base) * (.72 + .5 * mottle[..., None])
    f1, f2 = worley(x, y, grain, seed + 1)
    crack = smooth(f2 - f1, 0, .28)
    c.height += (crack - 1) * .00035
    c.shade(.82 + .18 * crack)
    crease = fbm(x, y, 55, seed + 2, 3)
    c.height += (crease - .5) * .0012
    if tooling:
        tool = swirl(x, y, .03, seed + 4, .12)
        c.height -= tool * .0005 * tooling
        c.shade(1 - .22 * tool * tooling)
    c.rough[:] = .58 - .16 * mottle + .12 * (1 - crack)
    if wear is not None:
        # Rubbed pale on the high places, polished there too.
        w = np.clip(wear, 0, 1) * (.5 + .5 * fbm(x, y, 70, seed + 6, 3))
        c.tint(np.asarray(base) * 1.5 + .06, w * .55)
        c.rough -= .12 * w


def cloth(c, base, seed, pitch=.0028, kind="weave", depth=.00035, vary=.16, slub=.5):
    """Dyed woven cloth with uneven threads and soft blotches of wear."""
    x, y = c.x, c.y
    blot = fbm(x, y, 9, seed, 4)
    fine = fbm(x, y, 140, seed + 1, 2)
    c.rgb[:] = np.asarray(base) * (1 - vary + 2 * vary * blot[..., None]) * (.93 + .14 * fine[..., None])
    if kind == "weave":
        h = weave(x + .0006 * np.sin(y * 310), y, pitch)
    elif kind == "twill":
        h = twill(x, y, pitch)
    else:
        h = boucle(x, y, pitch, seed + 2)[0]
    # Slubs: thicker threads here and there, along the weft.
    s = fbm(x * .12, y, 420, seed + 3, 2)
    h = h * (1 - slub * .3) + slub * .3 * smooth(s, .55, .8)
    c.height += (h - .5) * depth
    c.shade(.86 + .2 * h)
    c.rough[:] = .96
    return h


def folds(c, kind, depth, count, seed, sharp=1.0, at=None):
    """Add fold relief in metres. `vertical` folds run down the canvas,
    `swag` folds hang in curves between the two sides."""
    x, y = c.x, c.y
    width, height = c.size
    if kind == "vertical":
        wob = (fbm(x, y, 3.0, seed, 3) - .5) * width / count * 1.6
        phase = (x + wob) / width * count * 2 * np.pi
        h = np.sin(phase) * .6 + np.sin(phase * 2.3 + 1.7 + 2 * fbm(x, y, 2, seed + 1)) * .4
    else:
        sag = (1 - (2 * c.s - 1) ** 2)
        wob = (fbm(x, y, 4.0, seed, 3) - .5) * .5
        phase = (c.t * count - sag * .55 * count * (at or .35) + wob) * 2 * np.pi
        h = np.sin(phase) * .7 + np.sin(phase * 1.9 + 1.1) * .3
    h = np.sign(h) * np.abs(h) ** (1 / sharp)
    return h * depth


# ---------------------------------------------------------------- skin

SKIN = rgb("8c664f")          # sun-browned, as the sheet paints him
HAIR = rgb("958a7b")          # ash grey, warm in the light
HAIR_ROOT = rgb("6c6357")


def skin(atlas, body, marks, skins, pieces):
    """Paint the head and hands from the mesh: every texel knows where on the
    body it lies, so the face is painted in real measurements."""
    x0, y0, size, _ = atlas.rects["skin"]
    tri_uv, tri_p, tri_n = [], [], []
    for piece in skins:
        pieces.triangles(piece, tri_uv, tri_p, tri_n)
    pos, nor, hit = paintskin.rasterise(tri_uv, tri_p, tri_n, size)
    colour, rough, haired = face(pos, nor, hit, marks, pieces)
    img = np.concatenate([colour, np.ones((size, size, 1))], -1)
    img[~hit] = 0
    img, grown = paintskin.dilate(img, hit, 10)
    img[~grown, :3] = SKIN * .9
    canvas = atlas.canvas("skin", 1, 1, SKIN, .56)
    canvas.rgb[:] = img[..., :3]
    canvas.rough[:] = np.where(hit, rough, .56)
    # The painted hairline lies under the hair's leading edge: baked shadow
    # there would show through the strands as a dark rim.
    canvas.lit[:] = np.where(hit, .9 * haired, 0)
    eye = iris(int((pieces.EYE_RECT[2] - pieces.EYE_RECT[0]) * size))
    ex, ey = int(pieces.EYE_RECT[0] * size), int((1 - pieces.EYE_RECT[3]) * size)
    n = len(eye)
    canvas.rgb[ey:ey + n, ex:ex + n] = eye
    canvas.rough[ey:ey + n, ex:ex + n] = .12
    canvas.lit[ey:ey + n, ex:ex + n] = .6
    atlas.put(canvas)


def near_curve(p, pts):
    """Distance from every texel to a set of 3D points."""
    best = np.full(p.shape[:-1], 1e9)
    for q in pts:
        best = np.minimum(best, np.linalg.norm(p - q, axis=-1))
    return best


def face(pos, nor, hit, marks, pieces):
    p = pos
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    ax = np.abs(x)
    tone = np.broadcast_to(SKIN, p.shape).copy()
    rough = np.full(x.shape, .56)
    # Uneven, living colour: broad blotches and a fine mottle.
    broad = paintskin.noise(p, 55, 2)
    fine = paintskin.noise(p, 260, 5)
    tone *= 1 + .03 * broad[..., None] + .018 * fine[..., None]
    front = smooth(y, marks["eye_y"] - .05, marks["eye_y"] - .01)
    eye_z, nose, mouth = marks["eye_z"], marks["nose"], marks["mouth"]
    mz = mouth["centre"][2]
    # The planes of the head, painted in as the sheet paints them: a soft light
    # from above and a little to his right, so the brow shades the eyes, the
    # nose has sides and the jaw turns under. The sun still lights him; this
    # only keeps the face from going flat when it does so head on.
    key = np.array([.3, .62, .72]) / np.linalg.norm([.3, .62, .72])
    wrap = .5 + .5 * (nor @ key)
    form = .66 + .34 * smooth(wrap, .3, .92)
    head = smooth(z, marks["ear_floor"] - .1, marks["ear_floor"] - .06)
    tone *= (1 - head * (1 - form))[..., None] * (1 + .05 * head * (1 - form))[..., None] ** np.array([1, 0, -1])
    # Blood near the surface: cheeks, the nose, the chin, and above all the ears.
    cheek = sum(np.exp(-((x - c[0]) / .026) ** 2 - ((z - c[2] - .004) / .02) ** 2) for c in marks["cheeks"]) * front
    nose_tip = np.exp(-(np.linalg.norm(p - nose, axis=-1) / .016) ** 2)
    bridge = np.exp(-(x / .012) ** 2 - ((z - eye_z + .012) / .02) ** 2) * front
    chin = np.exp(-(x / .02) ** 2 - ((z - mz + .034) / .013) ** 2) * front
    ear = smooth(ax, marks["skull"] - .012, marks["skull"] + .02) * (z > marks["ear_floor"] - .02) * (z < eye_z + .09)
    tip = smooth(ax, marks["skull"] + .02, marks["skull"] + .075) * ear
    flush = np.clip(.5 * cheek + .55 * nose_tip + .25 * bridge + .22 * chin + .5 * ear + .5 * tip, 0, 1.3)[..., None]
    tone *= 1 + flush * np.array([.06, -.09, -.11])
    # The hollow under each cheekbone, which gives the long face its planes.
    hollow = sum(np.exp(-((x - c[0] * 1.08) / .02) ** 2 - ((z - c[2] + .034) / .017) ** 2) for c in marks["cheeks"]) * front
    tone *= 1 - hollow[..., None] * np.array([.15, .19, .19])
    # The sides of the nose, the groove above the lip and the shade below it.
    sides = sum(np.exp(-((x - s_ * .0125) / .006) ** 2) for s_ in (-1, 1)) \
        * smooth(z, nose[2] - .004, nose[2] + .012) * (1 - smooth(z, eye_z - .012, eye_z + .004)) * front
    tone *= 1 - sides[..., None] * np.array([.1, .13, .13])
    ridge_light = np.exp(-(x / .0042) ** 2) * smooth(z, nose[2] + .004, nose[2] + .02) * (1 - smooth(z, eye_z - .01, eye_z + .006)) * front
    tone *= 1 + .07 * ridge_light[..., None]
    under_nose = np.exp(-(x / .014) ** 2 - ((z - nose[2] + .014) / .005) ** 2) * front
    tone *= 1 - under_nose[..., None] * np.array([.14, .17, .17])
    under_lip = np.exp(-(x / .016) ** 2 - ((z - mz + mouth["lower"] * 1.75) / .0045) ** 2) * front
    tone *= 1 - under_lip[..., None] * np.array([.13, .16, .16])
    cheek_light = sum(np.exp(-((x - c[0] * 1.02) / .017) ** 2 - ((z - c[2] - .012) / .008) ** 2) for c in marks["cheeks"]) * front
    tone *= 1 + .05 * cheek_light[..., None]
    # Paler across the brow, cooler and a shade darker along the shaved jaw.
    brow = np.exp(-(x / .05) ** 2 - ((z - eye_z - .05) / .022) ** 2) * front
    tone *= 1 + .05 * brow[..., None]
    jaw = smooth(mz + .016 - z, 0, .02) * smooth(z, mz - .075, mz - .05) * (y > marks["jaw_back"])
    lip_shadow = np.exp(-((z - mz - .013) / .006) ** 2) * (ax < mouth["width"] * .62) * front
    shaved = np.clip(jaw + lip_shadow, 0, 1) * (.75 + .25 * paintskin.noise(p, 1400, 9))
    tone *= 1 - shaved[..., None] * np.array([.075, .06, .035])
    # A few freckles over the nose and cheekbones.
    r = np.random.default_rng(23)
    spots = np.zeros(x.shape)
    area = hit & (y > marks["eye_y"] - .03) & (np.abs(z - eye_z + .025) < .04)
    for _ in range(140):
        fx, fz = r.normal(0, .034), eye_z - .024 + r.normal(0, .011)
        size = r.uniform(.0006, .0012)
        d2 = (x[area] - fx) ** 2 + (z[area] - fz) ** 2
        spots[area] = np.maximum(spots[area], r.uniform(.4, 1) * np.exp(-d2 / size ** 2))
    tone *= 1 - .16 * spots[..., None] * np.array([.55, .95, 1.1])
    # Eyes: a warm socket, a lid crease, a dark lash line that lifts at the
    # outer corner, a finer one below, and pink at the inner corner.
    for eye in marks["eyes"]:
        c = eye["centre"]
        side = np.sign(c[0])
        d = p - c
        near = (np.linalg.norm(d, axis=-1) < .05) & hit
        socket = np.exp(-((d[..., 0] / .026) ** 2 + ((d[..., 2] - .004) / .014) ** 2)) * front
        tone *= 1 - socket[..., None] * np.array([.2, .26, .26])
        # Deepest by the bridge of the nose, under the inner end of the brow.
        inner_shade = np.exp(-(((d[..., 0] * side + .017) / .008) ** 2 + ((d[..., 2] - .004) / .011) ** 2)) * front
        tone *= 1 - inner_shade[..., None] * np.array([.12, .15, .15])
        under = np.exp(-((d[..., 0] / .016) ** 2 + ((d[..., 2] + .013) / .006) ** 2)) * front
        tone *= 1 - under[..., None] * np.array([.05, .08, .06])
        upper = np.full(x.shape, 1.0)
        lower = np.full(x.shape, 1.0)
        upper[near] = near_curve(p[near], eye["upper"])
        lower[near] = near_curve(p[near], eye["lower"])
        out = smooth(d[..., 0] * side, -.004, .014)
        lash = np.exp(-(upper / (.0016 + .0012 * out)) ** 2) * (d[..., 2] > -.004)
        lash = np.clip(lash * 1.25, 0, 1)
        tone = tone * (1 - .88 * lash[..., None]) + np.array([.1, .07, .06]) * .88 * lash[..., None]
        tone *= 1 - .4 * np.exp(-(lower / .0011) ** 2)[..., None]
        crease = np.exp(-((upper - .0058) / .0016) ** 2) * (d[..., 2] > .002) * (np.abs(d[..., 0]) < .019)
        tone *= 1 - .28 * crease[..., None]
        lid = np.exp(-((upper - .0034) / .003) ** 2) * (d[..., 2] > .001) * (np.abs(d[..., 0]) < .018)
        tone *= 1 + .05 * lid[..., None]
        inner = np.exp(-(((d[..., 0] * side + .0145) / .003) ** 2 + (d[..., 2] / .003) ** 2)) * front
        tone *= 1 + inner[..., None] * np.array([.02, -.16, -.14])
        # The brow: a heavy, nearly straight bar set low over the eye, lowest
        # by the nose, of strokes that thin toward the tail.
        u = (d[..., 0] * side + .021) / .051          # 0 by the nose, 1 at the tail
        top = eye["upper"][:, 2].max()
        ridge = top + .0044 + .0038 * np.clip(u, 0, 1) ** .8 - .003 * np.clip(u - .7, 0, 1) ** 2 * 11
        thick = .0064 * (1 - .62 * np.clip(u, 0, 1) ** 1.8) * smooth(u, -.06, .1)
        across = (z - ridge) / np.maximum(thick, 1e-5)
        body_ = (1 - smooth(np.abs(across), .55, 1.15)) * (u > -.06) * (u < 1.02) * front
        # Strokes lean outward and upward by the nose, flatter toward the tail.
        lean = .9 - .7 * np.clip(u, 0, 1)
        strand = paintskin.noise(np.stack([(d[..., 0] * side - (z - ridge) * lean) * 1.0, y * 0, (z - ridge) * .12], -1), 2100, 31)
        hairs = body_ * np.clip(.84 + .18 * strand, 0, 1) * (1 - .35 * smooth(np.abs(across), .2, 1))
        tone = tone * (1 - hairs[..., None]) + np.array([.17, .14, .12]) * hairs[..., None]
        rough = np.where(hairs > .3, .7, rough)
    # Lips: muted, the upper thinner and darker, a soft light on the lower.
    half = mouth["width"] / 2
    across = np.clip(1 - (ax / half) ** 2.4, 0, 1)
    dz = z - (mouth["line"][0] + mouth["line"][1] * np.minimum(ax, half) ** 2)
    bow = 1 - .22 * np.exp(-(x / (.1 * mouth["width"])) ** 2)
    up = np.clip(1 - (dz / (mouth["upper"] * bow * (.3 + .7 * across))) ** 2, 0, 1) * (dz >= 0)
    low = np.clip(1 - (dz / (mouth["lower"] * (.35 + .65 * across))) ** 2, 0, 1) * (dz < 0)
    near_mouth = (y > mouth["centre"][1] - .02)
    lips = smooth(up + low, 0, .5) * across ** .4 * near_mouth
    lip_tone = np.array([.56, .33, .29]) * (1 - .14 * (dz >= 0))[..., None] * (1 + .04 * fine[..., None])
    tone = tone * (1 - .82 * lips[..., None]) + lip_tone * .82 * lips[..., None]
    part = np.exp(-(dz / .0008) ** 2) * across ** .5 * near_mouth
    tone *= 1 - .5 * part[..., None]
    full = np.exp(-((dz + .52 * mouth["lower"]) / (.3 * mouth["lower"])) ** 2) * across ** 2 * near_mouth
    tone *= 1 + .1 * full[..., None]
    rough = np.where(lips > .4, .42, rough)
    corner = np.exp(-(((ax - half) / .004) ** 2 + (dz / .003) ** 2)) * near_mouth
    tone *= 1 - .18 * corner[..., None]
    # The scalp is painted as hair, feathering into the brow along a hairline
    # of fine strands, so the modelled hair never ends on bare skin.
    az, el = pieces.spherical(marks, p)
    edge = pieces.hairline(pieces.STYLES[body_name(marks)], az)
    comb = paintskin.noise(np.stack([az * 1.0, el * .04, az * 0], -1), 240, 13) \
        + .6 * paintskin.noise(np.stack([az, el * .1, az * 0], -1), 520, 14)
    grow = smooth(el - edge + .04 * comb, -.04, .045) * (ear < .5) * (z > marks["ear_floor"] - .045)
    strand = paintskin.noise(np.stack([az, el * .06, az * 0], -1), 420, 15)
    # The same colour as the hair that lies over it, a little shadowed at the root.
    hair_tone = HAIR * (.8 + .12 * strand[..., None]) * (.84 + .16 * smooth(el - edge, 0, .25)[..., None])
    tone = tone * (1 - grow[..., None]) + hair_tone * grow[..., None]
    rough = np.where(grow > .5, .62, rough)
    # Hands: redder knuckles and finger ends.
    hand = z < 1.2
    tone[hand] *= 1 + .02 * paintskin.noise(p[hand], 400, 41)[..., None]
    return np.clip(tone, 0, 1), rough, grow


def body_name(marks):
    return marks.get("name", "elf_m")


def iris(n):
    """The eye's front: sclera, a grey-green iris, a dark rim, pupil and glint."""
    g = (np.stack(np.meshgrid(np.arange(n), np.arange(n)), -1) + .5) / n * 2 - 1
    g[..., 1] *= -1
    r = np.linalg.norm(g, axis=-1)
    a = np.arctan2(g[..., 1], g[..., 0])
    iris_r, pupil_r = .5, .17
    veins = fbm(g[..., 0], g[..., 1], 3, 3)
    sclera = np.array([.68, .63, .58]) * (1 - .32 * smooth(r, .5, 1.0))[..., None] * (1 - .05 * veins[..., None])
    sclera *= 1 - .1 * smooth(r, .75, 1.0)[..., None] * np.array([0, .5, .6])
    fibre = fbm(a * 9, r * 3, 1, 7, 3)
    ring = .7 + .55 * smooth(r, pupil_r, iris_r * .75) - .5 * smooth(r, iris_r * .78, iris_r)
    inner = np.array([.5, .4, .22])
    outer = np.array([.3, .33, .22])
    mix = smooth(r, pupil_r, iris_r * .7)[..., None]
    col = (inner * (1 - mix) + outer * mix) * (ring * (.8 + .4 * fibre))[..., None]
    out = sclera.copy()
    edge = smooth(r, iris_r * .96, iris_r * 1.04)[..., None]
    out = col * (1 - edge) + out * edge
    pupil = (1 - smooth(r, pupil_r * .9, pupil_r * 1.1))[..., None]
    out = out * (1 - pupil) + np.array([.03, .025, .025]) * pupil
    # The upper lid's shadow across the top of the eye.
    out *= (1 - .5 * smooth(g[..., 1], -.05, .55))[..., None]
    glint = (1 - smooth(np.linalg.norm(g - [-.15, .17], axis=-1), .035, .07))[..., None]
    return np.clip(out * (1 - glint) + glint, 0, 1)
