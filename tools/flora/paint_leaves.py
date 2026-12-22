"""Paints the sheet every tree of the wild woods is drawn from:
game/art/flora/trees.png, 2048 x 1024.

The left 768 px hold six strips of bark, 128 px wide, that repeat up and
round a trunk. The right 1280 px hold 5 x 4 sprays of 256 px. One sheet and
one material mean a whole tree is one draw.

Bark comes from CC0 photographs (tools/flora_sources.json, downloaded and
checked by tools/flora/sources.py); birch bark and every leaf are drawn here.

    python tools/flora/paint_leaves.py [preview.png]
"""
import math
import pathlib
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).parent))
from brush import (Sheet, blade, curve, fill, leaf, mix, noise, outline, pen, ramp, rgb, save, straight)  # noqa: E402
import sources  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "game/art/flora/trees.png"
CELL = 256
STRIP = 128
TALL = 1024

OAK = [rgb(x) for x in ("1f2a10", "36481a", "566a24", "7d8c34", "a4a044")]
BIRCH = [rgb(x) for x in ("28350f", "43571f", "667c2e", "8e9a40", "b9ad52")]
ALDER = [rgb(x) for x in ("142213", "24391d", "3a5628", "587238", "7d8f4a")]
WILLOW = [rgb(x) for x in ("1f2d16", "384b28", "566a38", "74834a", "989c60")]
SPRUCE = [rgb(x) for x in ("142012", "24381f", "3a522c", "567038", "7f8e48")]
PINE = [rgb(x) for x in ("14221a", "264030", "3e5c3e", "61794c", "8c9a5e")]
CORN = [rgb(x) for x in ("4a3d1c", "80703a", "b09c58", "d8c684", "f2e8b8")]     # tinted by crop (world/harvest.gd)
TWIG = rgb("3c2c1e")


def broadleaf(seed, colors, shape, leaves=120, length=.15, wide=.5, gold=.05, droop=.0, spread=1.15):
    """A leafy spray: twigs fanning up from the foot, leaves from the back and
    dark to the front and bright."""
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    twigs = []
    for i in range(7):
        a = math.pi / 2 + (i - 3) / 3 * spread + r.normal(0, .08)
        long = r.uniform(.40, .52) * (1 - .22 * abs(i - 3) / 3)
        end = (.5 + math.cos(a) * long, .30 + math.sin(a) * long * .82 - droop * abs(math.cos(a)) * .2)
        bend = (.5 + math.cos(a) * long * .45, .22 + math.sin(a) * long * .55)
        twigs.append(((.5, .06), bend, end))
        curve(s.c, twigs[-1], TWIG * r.uniform(.8, 1.2), .012)
    items = []
    for n in range(leaves):
        foot, bend, end = twigs[r.integers(len(twigs))]
        t = r.uniform(.22, 1.) ** .8
        x = (1 - t) ** 2 * foot[0] + 2 * t * (1 - t) * bend[0] + t * t * end[0]
        y = (1 - t) ** 2 * foot[1] + 2 * t * (1 - t) * bend[1] + t * t * end[1]
        out = math.atan2(y - .34, x - .5)
        items.append((r.random(), x + r.normal(0, .045), y + r.normal(0, .045), out + r.normal(0, .75)))
    items.sort()
    for depth, x, y, a in items:
        size = length * r.uniform(.75, 1.15)
        x2, y2 = x + math.cos(a) * size, y + math.sin(a) * size
        if not (.02 < x2 < .98 and .03 < y2 < .98):
            continue
        tone = .10 + .62 * depth + .22 * (y - .3) + r.normal(0, .06)
        color = ramp(colors, tone)
        if r.random() < gold:
            color = mix(color, rgb("b98a34"), .6)
        leaf(s.c, x, y, a, size, size * wide * r.uniform(.7, 1.), shape, color, .16)
    return s.array()


def clump(seed, colors, shape, wide=.5, leaves=420, length=.075):
    """A whole mass of leaves, for crowns seen from far off."""
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    lobes = [(r.uniform(.24, .76), r.uniform(.26, .74), r.uniform(.15, .24)) for _ in range(9)] + [(.5, .5, .3)]
    items = []
    for n in range(leaves):
        x, y, w = lobes[r.integers(len(lobes))]
        a, d = r.uniform(0, math.tau), math.sqrt(r.random()) * w
        px, py = x + math.cos(a) * d, y + math.sin(a) * d
        # Each lobe is a ball: lit above, dark below.
        lift = math.sin(a) * d / w
        items.append((r.random() * .5 + .5 * d / w, px, py, a, lift))
    items.sort(key=lambda i: i[0])
    for depth, x, y, a, lift in items:
        size = length * r.uniform(.8, 1.3)
        if not (.03 < x < .97 and .03 < y < .97):
            continue
        a += r.normal(0, .5)
        x2, y2 = x + math.cos(a) * size, y + math.sin(a) * size
        if not (.02 < x2 < .98 and .02 < y2 < .98):
            continue
        leaf(s.c, x, y, a, size, size * wide, shape, ramp(colors, .36 + .36 * lift + r.normal(0, .09)), .15, False)
    return s.array()


def needles(c, r, points, length, colors, light, step=.006, lean=.9, width=.0045):
    """Needles both sides of a twig given as a list of points."""
    total = 0.
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        d = math.hypot(x1 - x0, y1 - y0)
        a = math.atan2(y1 - y0, x1 - x0)
        for k in range(max(int(d / step), 1)):
            t = k * step / max(d, 1e-6)
            for side in (-1, 1):
                b = a + side * (lean + r.normal(0, .16))
                long = length * r.uniform(.75, 1.15)
                x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
                color = ramp(colors, light + .16 * (side * math.cos(a) > 0) + r.normal(0, .08))
                c.drawLine(x, y, x + math.cos(b) * long, y + math.sin(b) * long, pen(color, width))
        total += d


def bough(seed, colors, long=.052):
    """A flat spruce bough seen from above: a stem with side twigs that
    shorten to the tip, tips paler with new growth."""
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    twigs = []
    stem = [(.5, .03), (.5 + r.normal(0, .02), .5), (.5 + r.normal(0, .03), .93)]
    for i in range(13):
        t = .06 + .86 * i / 12
        for side in (-1, 1):
            x, y = .5, .03 + .9 * t
            reach = (.44 * math.sin(math.pi * min(t * .85 + .22, 1.)) ** .8 + .03) * r.uniform(.82, 1.08)
            a = math.pi / 2 - side * r.uniform(.78, 1.0)
            mid = (x + math.cos(a) * reach * .55, y + math.sin(a) * reach * .5)
            end = (x + math.cos(a) * reach, y + math.sin(a) * reach * .78 - .02)
            twigs.append((r.random() * .5 + .3 * t, [(x, y), mid, end]))
    twigs.sort(key=lambda t: t[0])
    curve(s.c, stem, TWIG, .014)
    for depth, pts in twigs:
        pts = [(min(max(x, .05), .95), min(max(y, .04), .94)) for x, y in pts]
        curve(s.c, pts, TWIG * 1.1, .008)
        needles(s.c, r, pts[:2], long, colors, .20 + .45 * depth, lean=.8)
        needles(s.c, r, pts[1:], long * .9, colors, .34 + .5 * depth, lean=.62)
    needles(s.c, r, stem, long * .9, colors, .60, lean=.6)
    return s.array()


def tuft(seed, colors):
    """Pine: a few shoots ending in brushes of long needles."""
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    shoots = []
    for i in range(9):
        a = math.pi / 2 + (i - 4) / 4 * 1.25 + r.normal(0, .1)
        d = r.uniform(.20, .46)
        shoots.append((r.random(), .5 + math.cos(a) * d, .20 + math.sin(a) * d * 1.05, a))
        curve(s.c, [(.5, .04), (.5 + math.cos(a) * d * .4, .18 + math.sin(a) * d * .4), shoots[-1][1:3]], TWIG, .012)
    shoots.sort()
    for depth, x, y, a in shoots:
        for n in range(84):
            t = r.uniform(-.9, .2)
            b = a + r.normal(0, .85)
            long = r.uniform(.13, .20)
            x0, y0 = x + math.cos(a) * t * .13, y + math.sin(a) * t * .13
            x1, y1 = x0 + math.cos(b) * long, y0 + math.sin(b) * long
            if .02 < x1 < .98 and .02 < y1 < .98:
                s.c.drawLine(x0, y0, x1, y1, pen(ramp(colors, .1 + .5 * depth + .3 * math.sin(b) + r.normal(0, .13)), .0072))
    return s.array()


def strands(seed):
    """Willow: hanging withies. The card hangs from its foot, so it grows
    upward here and is laid pointing down."""
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    lines = []
    for i in range(10):
        x = .5 + (i - 4.5) / 4.5 * .42 + r.normal(0, .02)
        lines.append((r.random(), x, r.uniform(.50, .96)))
    lines.sort()
    for depth, x, top in lines:
        foot = .5 + (x - .5) * .55
        curve(s.c, [(foot, .02), (x, .4), (x, top)], ramp(WILLOW, .3), .007)
        for t in np.arange(.02, 1., .036):
            y = .02 + (top - .02) * t
            px = foot + (x - foot) * min(t * 1.6, 1.)
            for side in (-1, 1):
                a = math.pi / 2 + side * r.uniform(.25, .6)
                leaf(s.c, px, y, a, r.uniform(.080, .125), .019, "lance", ramp(WILLOW, .12 + .62 * depth + r.normal(0, .08)), .14, False)
    return s.array()


def bracken(seed, dry=0.):
    """A bracken frond: long side leaflets, each a small comb."""
    r = np.random.default_rng(seed)
    colors = [mix(rgb(a), rgb(b), dry) for a, b in (("1d3312", "3a2410"), ("35541f", "6b431c"), ("587a2c", "9a6826"), ("8aa03e", "c79440"))]
    s = Sheet(CELL)
    curve(s.c, [(.5, .02), (.5, .5), (.52, .97)], rgb("6d6a2c"), .012)
    for i in range(11):
        t = i / 10
        y = .14 + .78 * t
        for side in (-1, 1):
            reach = (.44 * (1 - t) ** .75 + .02) * r.uniform(.9, 1.05)
            a = math.pi / 2 - side * (1.22 - .35 * t)
            x1, y1 = .5 + math.cos(a) * reach, y + math.sin(a) * reach
            n = max(int(reach / .024), 2)
            for k in range(n + 1):
                u = k / n
                px, py = .5 + (x1 - .5) * u, y + (y1 - y) * u
                long = .042 * (1 - u) ** .6 + .012
                for sub in (-1, 1):
                    leaf(s.c, px, py, a + sub * .95, long, .022, "ovate", ramp(colors, .30 + .35 * u + .22 * (sub * side < 0) + r.normal(0, .07)), .1, False)
            curve(s.c, [(.5, y), (x1, y1)], colors[1] * .9, .005)
    return s.array()


def grain(seed, colors):
    """A sheaf of standing corn."""
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    stalks = sorted([(r.random(), .5 + max(min(r.normal(0, .17), .38), -.38)) for _ in range(34)])
    for depth, x in stalks:
        foot = .5 + (x - .5) * .8
        root = .02 + .12 * (1 - depth)
        top = r.uniform(.62, .92) - .30 * (abs(x - .5) / .38) ** 2 * r.uniform(.4, 1.)
        lean = (x - .5) * .22 + r.normal(0, .02)
        end = (min(max(x + lean, .05), .95), top)
        curve(s.c, [(foot, root), (x, top * .6), end], ramp(colors, .15 + .4 * depth), .010)
        if r.random() < .6:
            blade(s.c, foot, root, top * r.uniform(.4, .7), r.normal(0, .12), .016, ramp(colors, .2 + .35 * depth))
        a = math.pi / 2 - lean * 1.6 + r.normal(0, .12)
        for j in range(11):
            f = j / 10
            px, py = end[0] + math.cos(a) * .15 * f, end[1] - .05 + math.sin(a) * .15 * f
            for side in (-1, 1):
                leaf(s.c, px, py, a + side * .5, .042, .017, "ovate", ramp(colors, .42 + .4 * depth + .1 * side + r.normal(0, .05)), .16, False)
                s.c.drawLine(px, py, px + math.cos(a + side * .25) * .085, min(py + math.sin(a + side * .25) * .085, .985), pen(ramp(colors, .8), .0035))
    return s.array()


def bark(name, grade, light=1., crush=1., height=None):
    """A strip from a photograph: the middle of it, faded into itself so it
    closes round the trunk, reduced and pulled toward the wood's colours."""
    im = Image.open(sources.path(name)).convert("RGB")
    a = np.asarray(im, np.float32) / 255.
    k = 256 if not height else height
    im = Image.fromarray((a * 255).astype(np.uint8)).resize((k, k), Image.LANCZOS)
    a = np.asarray(im, np.float32) / 255.
    if k > STRIP + 32:
        lap = 32
        strip = a[:, 40:40 + STRIP + lap].copy()
        w = np.linspace(0, 1, lap)[None, :, None]
        strip[:, :lap] = strip[:, :lap] * w + strip[:, STRIP:STRIP + lap] * (1 - w)
        a = strip[:, :STRIP]
    else:
        a = a[:, :STRIP]
    a = np.tile(a, (TALL // k, 1, 1))
    lum = a @ np.array([.3, .55, .15])
    soft = np.array([lum]).mean()
    lum = np.clip(.5 + (lum - soft) * 1.5 * crush, 0, 1)
    tone = np.stack([np.interp(lum, np.linspace(0, 1, len(grade)), [g[i] for g in grade]) for i in range(3)], -1)
    return np.clip((tone * .78 + a * .22) * light, 0, 1)


def birch_bark():
    n = 1024
    r = np.random.default_rng(5)
    s = Sheet(STRIP)
    base = noise(n, 6, 3)[:, :STRIP]
    a = mix(rgb("b9b19c"), rgb("e6dfcb"), .5)[None, None] * (.80 + .28 * base[..., None])
    a = np.repeat(a[:, :, :1] * 0, 3, 2) + a
    streak = noise(n, 4, 9)
    for k in range(230):      # fine lenticels
        y, x, w = r.integers(n), r.integers(STRIP), r.integers(6, 30)
        h = r.integers(1, 3)
        rows = (np.arange(h) + y) % n
        a[np.ix_(rows, (np.arange(w) + x) % STRIP)] *= r.uniform(.45, .75)
    for k in range(26):       # black scars
        y, x, w, h = r.integers(n), r.integers(STRIP), r.integers(14, 52), r.integers(4, 15)
        yy, xx = np.mgrid[-h:h + 1, -w // 2:w // 2 + 1]
        shape = np.clip(1.4 - np.hypot(yy / h, xx / (w / 2)) - .5 * r.random(yy.shape), 0, 1)[..., None]
        ix = np.ix_((yy[:, 0] + y) % n, (xx[0] + x) % STRIP)
        a[ix] = a[ix] * (1 - shape) + rgb("2b2622") * shape
    return np.clip(a, 0, 1)


def grey_wood():
    n = 1024
    r = np.random.default_rng(15)
    fine = np.stack([np.roll(np.interp(np.arange(n), np.linspace(0, n, 33), np.append(v := r.random(32), v[0])), 0) for _ in range(STRIP)], 1)
    from scipy import ndimage
    g = ndimage.gaussian_filter(r.random((n, STRIP)), (22, .8), mode="wrap")
    g = (g - g.min()) / (g.max() - g.min())
    crack = ndimage.gaussian_filter(r.random((n, STRIP)), (46, .6), mode="wrap")
    crack = np.clip((np.percentile(crack, 14) - crack) / crack.std() * 1.4, 0, 1)
    t = np.clip(g * .8 + .1 * fine, 0, 1)[..., None]
    a = rgb("4d453c") * (1 - t) + rgb("a89c89") * t
    return a * (1 - .72 * crack[..., None])


BARKS = [
    lambda: bark("bark_brown_02", [rgb(x) for x in ("1a150f", "473a2b", "76644a", "a3906d")], 1.0, 1.25),      # 0 oak
    birch_bark,                                                                                                # 1 birch
    lambda: bark("pine_bark", [rgb(x) for x in ("241a13", "54402f", "7f624a", "a88868")], 1.0, 1.35),           # 2 pine
    lambda: bark("japanese_cedar_bark", [rgb(x) for x in ("1d1610", "43342a", "6b5646", "95806a")], 1.05, 2.0),  # 3 spruce
    lambda: bark("bark_willow", [rgb(x) for x in ("1c1814", "453b30", "6f6250", "9a8c72")], 1.05, 1.9),          # 4 willow, alder
    grey_wood,                                                                                                 # 5 dead wood
]

# Order on the sheet, left to right, top to bottom (tools/flora/trees.py).
SPRAYS = [
    lambda: broadleaf(11, OAK, "oak", 210, .135, .60, .08),
    lambda: broadleaf(12, OAK, "oak", 220, .13, .60, .03, spread=1.35),
    lambda: broadleaf(21, BIRCH, "ovate", 300, .082, .60, .07, droop=.5),
    lambda: broadleaf(22, BIRCH, "ovate", 280, .084, .60, .14, droop=.8, spread=1.3),
    lambda: broadleaf(31, ALDER, "round", 220, .10, .74, .0),
    lambda: bough(41, SPRUCE),
    lambda: bough(42, SPRUCE, .046),
    lambda: tuft(51, PINE),
    lambda: tuft(52, PINE),
    lambda: strands(61),
    lambda: clump(71, OAK, "oak", .62, 560, .070),
    lambda: clump(72, BIRCH, "ovate", .6, 520, .062),
    lambda: clump(73, ALDER, "round", .7, 560, .062),
    lambda: clump(74, WILLOW, "lance", .22, 620, .10),
    lambda: grain(81, CORN),
    lambda: bracken(91),
    lambda: bracken(92, .75),
    lambda: broadleaf(93, [rgb(x) for x in ("16240f", "28401b", "3e5a24", "61792f", "8b933e")], "toothed", 120, .135, .66, .10),   # bramble
    lambda: broadleaf(94, [rgb(x) for x in ("4a2a10", "7c4517", "ab6a20", "cf952f", "e3b94c")], "oak", 200, .13, .60, .0),        # turned
    lambda: grain(82, CORN),
]


def main():
    sheet = np.zeros((TALL, 2048, 4), np.float32)
    for i, make in enumerate(BARKS):
        sheet[:, i * STRIP:(i + 1) * STRIP, :3] = make()
        sheet[:, i * STRIP:(i + 1) * STRIP, 3] = 1.
    for i, make in enumerate(SPRAYS):
        x, y = 768 + (i % 5) * CELL, (i // 5) * CELL
        sheet[y:y + CELL, x:x + CELL] = straight(make())
    OUT.parent.mkdir(parents=True, exist_ok=True)
    save(sheet, OUT)
    if len(sys.argv) > 1:
        a = sheet[..., 3:]
        save(sheet[..., :3] * a + np.array([.36, .40, .28]) * (1 - a), sys.argv[1])
    print(OUT, OUT.stat().st_size)


if __name__ == "__main__":
    main()
