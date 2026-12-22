"""Paints the floors of the regions, eight tiling squares of 8 m by 8 m, into
game/art/flora/floors.webp (1024 x 8192, one above the other; Godot imports it
as a texture array). Alpha is how high each point stands, so where two floors
meet the leaves lie over the grass and the puddles under it. All drawn here.

    python tools/flora/paint_floors.py [preview.png] [layer ...]
"""
import math
import pathlib
import sys

import numpy as np
import skia
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import brush  # noqa: E402
from brush import Sheet, curve, fill, leaf, mix, noise, pen, ramp, rgb  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "game/art/flora/floors.webp"
N = 1024
M = 1 / 8.      # one metre, in sheet units
brush.SCALE = 2


class Floor(Sheet):
    """A sheet that wraps: whatever crosses an edge comes in at the other."""

    def __init__(self, ground, seed):
        super().__init__(N)
        self.r = np.random.default_rng(seed)
        a = np.clip(ground, 0, 1)
        a = np.kron(a, np.ones((2, 2, 1))) if a.shape[0] == N else a
        rgba = np.concatenate([a, np.ones(a.shape[:2] + (1,))], 2)
        im = skia.Image.fromarray((rgba * 255).astype(np.uint8).copy(), colorType=skia.kRGBA_8888_ColorType)
        self.c.save()
        self.c.resetMatrix()
        self.c.drawImage(im, 0, 0)
        self.c.restore()

    def put(self, x, y, reach, draw):
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                if -reach < x + dx < 1 + reach and -reach < y + dy < 1 + reach:
                    draw(x + dx, y + dy)

    def finish(self, height=None):
        a = self.array()[..., :3]
        lum = a @ np.array([.3, .55, .15])
        soft = ndimage.gaussian_filter(lum, 1.2, mode="wrap")
        h = (soft - np.percentile(soft, 2)) / (np.percentile(soft, 98) - np.percentile(soft, 2))
        h = np.clip(h, 0, 1)
        if height is not None:
            h = np.clip(h * .55 + height * .45, 0, 1)
        return np.dstack([np.clip(a, 0, 1), h])


def cloud(colors, scale, seed, octaves=6, gain=.6):
    n = noise(N, scale, seed, octaves, gain)[..., None]
    out = np.zeros((N, N, 3))
    k = len(colors) - 1
    for i in range(k):
        t = np.clip(n * k - i, 0, 1)
        seg = (n * k >= i)
        out = np.where(seg, mix(colors[i], colors[i + 1], t), out)
    return out


def strokes(f, count, colors, long, width, lean=.5, tone=None, spread=.9):
    r = f.r
    xs, ys = r.random(count), np.sort(r.random(count))[::-1]
    for k in range(count):
        x, y = xs[k], ys[k]
        # Neighbours lie much the same way.
        a = math.pi / 2 + lean * math.sin(math.tau * (x * 2 + y)) + r.normal(0, spread * .5)
        l = long * r.uniform(.6, 1.3)
        t = r.random() if tone is None else min(max(tone[int((1 - y) * N) % N, int(x * N) % N] + r.normal(0, .16), 0), 1)
        color = ramp(colors, t)
        f.put(x, y, long * 1.4, lambda u, v: f.c.drawLine(u, v, u + math.cos(a) * l, v + math.sin(a) * l, pen(color, width * r.uniform(.7, 1.2))))


def leaves(f, count, colors, size, shapes=("ovate", "oak", "ovate", "round"), mask=None, wide=.55):
    r = f.r
    done = 0
    while done < count:
        x, y = r.random(), r.random()
        if mask is not None and mask[int((1 - y) * N) % N, int(x * N) % N] < r.random():
            done += .25
            continue
        done += 1
        a, s = r.uniform(0, math.tau), size * r.uniform(.65, 1.35)
        color = ramp(colors, done / count * .45 + r.random() * .55)
        shape = shapes[r.integers(len(shapes))]

        def draw(u, v):
            leaf(f.c, u + .05 * s, v - .10 * s, a, s, s * wide, shape, np.array([.055, .042, .028]), 0., False)
            leaf(f.c, u, v, a, s, s * wide, shape, color, .13)
        f.put(x, y, s * 1.2, draw)


def twigs(f, count, colors, long, width):
    r = f.r
    for k in range(count):
        x, y, a, l = r.random(), r.random(), r.uniform(0, math.tau), long * r.uniform(.4, 1.3)
        b = a + r.normal(0, .5)
        color = ramp(colors, r.random())

        def draw(u, v):
            mid = (u + math.cos(a) * l * .5, v + math.sin(a) * l * .5)
            end = (mid[0] + math.cos(b) * l * .5, mid[1] + math.sin(b) * l * .5)
            curve(f.c, [(u + width * .6, v - width), (mid[0] + width * .6, mid[1] - width), (end[0] + width * .6, end[1] - width)], np.array([.05, .04, .03]), width)
            curve(f.c, [(u, v), mid, end], color, width)
            curve(f.c, [(u, v + width * .2), mid], color * 1.3, width * .3)
        f.put(x, y, l * 1.1, draw)


def pebbles(f, count, colors, size, mask=None):
    r = f.r
    for k in range(count):
        x, y = r.random(), r.random()
        if mask is not None and mask[int((1 - y) * N) % N, int(x * N) % N] < r.random():
            continue
        w = size * r.lognormal(0, .45)
        h, a = w * r.uniform(.6, .9), r.uniform(0, 180)
        color = ramp(colors, r.random())

        def draw(u, v):
            for dx, dy, k_, c in ((.18, -.24, 1.05, np.array([.06, .05, .035])), (0, 0, 1., color * .78), (-.10, .14, .80, color), (-.22, .28, .42, color * 1.18)):
                f.c.save()
                f.c.translate(u + dx * w, v + dy * w)
                f.c.rotate(a)
                f.c.drawOval(skia.Rect.MakeLTRB(-w * k_, -h * k_, w * k_, h * k_), fill(c))
                f.c.restore()
        f.put(x, y, w * 1.6, draw)


GREEN = [rgb(x) for x in ("2c3a14", "465a1e", "647a2a", "86983c", "a8b052")]
MOSS = [rgb(x) for x in ("232f0e", "3b4d16", "5b7022", "7f9234", "a6ac4c")]
FALLEN = [rgb(x) for x in ("38260f", "5c401f", "80592c", "a27a40", "c0a05a")]
NEEDLE = [rgb(x) for x in ("33210f", "573820", "7c5530", "9c7444", "b89664")]
SOIL = [rgb(x) for x in ("1c140c", "33251a", "4b3826")]


def turf():
    n = noise(N, 5, 21, 5)
    f = Floor(cloud([rgb("263212"), rgb("3a4a1a"), rgb("51622a")], 6, 20), 1)
    leaves(f, 700, [rgb("5a4a22"), rgb("8a7434"), rgb("a08a48")], .035 * M, ("lance", "ovate"))
    strokes(f, 26000, GREEN, .125 * M, .013 * M, tone=n * .6 + .1)
    # Clover and low leaves in drifts.
    drift = np.clip((noise(N, 4, 33, 4) - .62) * 5, 0, 1)
    leaves(f, 2600, [rgb("3a5220"), rgb("5a7a2e"), rgb("7d9a44")], .055 * M, ("round",), drift, .9)
    strokes(f, 5200, GREEN[2:], .115 * M, .010 * M, tone=n * .5 + .35)
    for k in range(46):
        x, y = f.r.random(), f.r.random()
        color = [rgb("e8e2cc"), rgb("d8b23c"), rgb("b98ac4")][k % 3]
        f.put(x, y, .02, lambda u, v: f.c.drawCircle(u, v, .014 * M, fill(color)))
    return f.finish(n)


def litter():
    f = Floor(cloud(SOIL, 7, 40), 2)
    leaves(f, 9000, FALLEN[:4], .13 * M)
    twigs(f, 90, [rgb("3b2a1c"), rgb("6b523a"), rgb("8a7458")], .75 * M, .022 * M)
    leaves(f, 4200, FALLEN[1:], .125 * M)
    leaves(f, 520, [rgb("6f7a2c"), rgb("9a9a3a"), rgb("c8a83e")], .11 * M)
    return f.finish()


def needles():
    n = noise(N, 6, 51, 5)
    f = Floor(cloud([rgb("352516"), rgb("4a3521"), rgb("5e462d")], 7, 50), 3)
    strokes(f, 30000, NEEDLE, .085 * M, .0075 * M, lean=1.4, tone=n * .7 + .1, spread=2.6)
    twigs(f, 170, [rgb("3a2a1e"), rgb("6a503a"), rgb("8c7458")], .5 * M, .016 * M)
    leaves(f, 520, [rgb("6b4220"), rgb("8f6134"), rgb("b08450")], .085 * M, ("ovate",), None, .5)    # cones and scales
    strokes(f, 9000, NEEDLE[1:], .08 * M, .007 * M, lean=1.4, tone=n * .5 + .3, spread=2.6)
    return f.finish(n)


def peat():
    n = noise(N, 5, 61, 5)
    pools = np.clip((n - .30) * 6, 0, 1)
    ground = cloud([rgb("17150f"), rgb("2c2618"), rgb("433a22"), rgb("565027")], 5, 61, 5)
    f = Floor(ground, 4)
    tone = np.clip(n * 1.1 - .15, 0, 1)
    keep = np.clip((n - .34) * 7, 0, 1)
    r = f.r
    for colors, count, long, width in ((MOSS, 13000, .06 * M, .018 * M), ([rgb("3a3a1a"), rgb("6a6a2c"), rgb("95904a"), rgb("b5a765")], 7000, .17 * M, .009 * M)):
        ys = np.sort(r.random(count))[::-1]
        for y in ys:
            x = r.random()
            if keep[int((1 - y) * N) % N, int(x * N) % N] < r.random():
                continue
            a = math.pi / 2 + r.normal(0, .8)
            l = long * r.uniform(.6, 1.3)
            color = ramp(colors, tone[int((1 - y) * N) % N, int(x * N) % N] + r.normal(0, .14))
            f.put(x, y, l * 1.2, lambda u, v: f.c.drawLine(u, v, u + math.cos(a) * l, v + math.sin(a) * l, pen(color, width)))
    out = f.finish()
    out[..., 3] = np.clip(out[..., 3] * .35 + pools * .65, 0, 1)
    return out


def heath():
    n = noise(N, 5, 71, 5)
    f = Floor(cloud([rgb("2f271b"), rgb("4d412f"), rgb("6d5f48")], 8, 70), 5)
    pebbles(f, 5200, [rgb("5b554a"), rgb("857c6a"), rgb("a79d86")], .026 * M)
    keep = np.clip((n - .36) * 5, 0, 1)
    r = f.r
    dry = [rgb("3c3a1a"), rgb("62602c"), rgb("8d8244"), rgb("b4a262")]
    for y in np.sort(r.random(17000))[::-1]:
        x = r.random()
        if keep[int((1 - y) * N) % N, int(x * N) % N] < r.random():
            continue
        a, l = math.pi / 2 + r.normal(0, .75), .12 * M * r.uniform(.6, 1.3)
        color = ramp(dry, n[int((1 - y) * N) % N, int(x * N) % N] * .7 + r.normal(.1, .15))
        f.put(x, y, l * 1.2, lambda u, v: f.c.drawLine(u, v, u + math.cos(a) * l, v + math.sin(a) * l, pen(color, .010 * M)))
    bloom = np.clip((noise(N, 6, 75, 4) - .66) * 6, 0, 1)
    leaves(f, 5200, [rgb("5a3a4c"), rgb("80567a"), rgb("a67ca0")], .032 * M, ("ovate",), bloom, .6)
    pebbles(f, 150, [rgb("6b6659"), rgb("948c7a"), rgb("b2a994")], .062 * M)
    return f.finish(n)


def sand():
    n = noise(N, 4, 81, 6, .55)
    y, x = np.mgrid[0:N, 0:N] / N
    wave = noise(N, 3, 82, 3)
    ripple = .5 + .5 * np.sin(math.tau * (x * 6 + y * 20) + (wave - .5) * 11)
    ripple = ripple ** 1.4 * np.clip((noise(N, 3, 83, 3) - .30) * 2.4, 0, 1)
    grit = np.random.default_rng(84).random((N, N))
    grit = ndimage.gaussian_filter(grit, .7, mode="wrap")
    grit = (grit - grit.mean()) / grit.std()
    a = mix(rgb("b39a6c"), rgb("d8c496"), np.clip(n * .72 + .28 * ripple, 0, 1)[..., None])
    a = a * (1 + .028 * grit + .10 * (ripple - .4))[..., None]
    f = Floor(a, 8)
    pebbles(f, 420, [rgb("6e6350"), rgb("9b8a6c"), rgb("c8b894")], .014 * M)
    r = f.r
    for k in range(95):         # shells
        px, py, w, ang = r.random(), r.random(), r.uniform(.026, .050) * M, r.uniform(0, math.tau)
        color = ramp([rgb("c9a58c"), rgb("e9dcc4"), rgb("f3ecdc"), rgb("b7a7b0")], r.random())

        def draw(u, v):
            f.c.drawCircle(u + w * .2, v - w * .25, w * .95, fill(np.array([.30, .25, .17]), .7))
            for j in range(7):
                b = ang + (j - 3) * .30
                leaf(f.c, u - math.cos(ang) * w * .8, v - math.sin(ang) * w * .8, b, w * 1.9, w * .55, "round", color * (.84 + .05 * (j % 2) * 3), .06, False)
        f.put(px, py, w * 2.4, draw)
    twigs(f, 26, [rgb("5a4c38"), rgb("8b7a5c"), rgb("a89a7c")], .30 * M, .014 * M)
    return f.finish(ripple)


def road():
    n = noise(N, 5, 91, 6, .58)
    r = np.random.default_rng(92)
    grit = ndimage.gaussian_filter(r.random((N, N)), .9, mode="wrap")
    grit = (grit - grit.mean()) / grit.std()
    a = cloud([rgb("5a4529"), rgb("705839"), rgb("84694a")], 6, 91, 6, .62) * (1 + .05 * grit)[..., None]
    f = Floor(a, 9)
    pebbles(f, 6000, [rgb("5a4a35"), rgb("85714f"), rgb("a8946e")], .013 * M)
    pebbles(f, 620, [rgb("5f5544"), rgb("8d806a"), rgb("ab9d82")], .030 * M, np.clip((noise(N, 5, 93, 4) - .45) * 3, 0, 1))
    leaves(f, 190, [rgb("6b4a22"), rgb("94703a"), rgb("7d8438")], .05 * M)
    return f.finish(n)


def moss():
    n = noise(N, 9, 101, 5)
    f = Floor(cloud([rgb("1c260c"), rgb("33431a"), rgb("4c6020")], 9, 101), 10)
    r = f.r
    bump = noise(N, 14, 102, 3)
    for y in np.sort(r.random(34000))[::-1]:
        x = r.random()
        a, l = math.pi / 2 + r.normal(0, 1.1), .045 * M * r.uniform(.6, 1.4)
        color = ramp(MOSS, bump[int((1 - y) * N) % N, int(x * N) % N] * .8 + r.normal(.05, .13))
        f.put(x, y, l * 1.2, lambda u, v: f.c.drawLine(u, v, u + math.cos(a) * l, v + math.sin(a) * l, pen(color, .013 * M)))
    leaves(f, 420, FALLEN[1:4], .10 * M)
    return f.finish(bump)


LAYERS = [turf, litter, needles, peat, heath, sand, road, moss]


def main():
    preview = next((a for a in sys.argv[1:] if a.endswith(".png")), None)
    want = [a for a in sys.argv[1:] if not a.endswith(".png")]
    cache = OUT.exists() and want
    out = np.zeros((N * len(LAYERS), N, 4), np.uint8)
    if cache:
        out[:] = np.asarray(Image.open(OUT).convert("RGBA"))
    for i, make in enumerate(LAYERS):
        if not want or make.__name__ in want:
            out[i * N:(i + 1) * N] = (np.clip(make(), 0, 1) * 255 + .5).astype(np.uint8)
            print(make.__name__, out[i * N:(i + 1) * N].reshape(-1, 4).mean(0).round())
    OUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(out).save(OUT, quality=88, method=6, exact=True, alpha_quality=80)
    print(OUT, OUT.stat().st_size)
    if preview:
        sheet = np.concatenate([np.concatenate(list(out[k * 4 * N:(k * 4 + 4) * N, :, :3].reshape(4, N, N, 3)), 1) for k in range(2)], 0)
        Image.fromarray(sheet).resize((2048, 1024), Image.LANCZOS).save(preview)


if __name__ == "__main__":
    main()
