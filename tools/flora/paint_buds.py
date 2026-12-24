"""Paints what the broadleaf trees wear in spring, before their leaves are out:
game/art/flora/buds.png, 1024 x 1024. All of it is drawn here.

Four kinds from left to right: oak, birch, alder and willow. From the top down:
twigs in bud, the same with their first small leaves, and both again as a mass
of finer twigs for crowns seen from far off. The trees themselves are the ones
of trees.png; game/art/flora.gdshader swaps the sheets for a while.

    python tools/flora/paint_buds.py [preview.png]
"""
import math
import pathlib
import sys

import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).parent))
from brush import Sheet, curve, fill, leaf, mix, pen, ramp, rgb, save, straight  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "game/art/flora/buds.png"
CELL = 256

# twig, bud from its scales to its tip, first leaves from dark to light
OAK = ("66543f", ("70543a", "98a052"), ("5a6c22", "7d9030", "a5b04c"), "oak")
BIRCH = ("6a4a3e", ("7c7234", "aabd4e"), ("5c7624", "86a036", "b0c058"), "ovate")
ALDER = ("5f4f44", ("7a5054", "a0a45e"), ("456430", "66863a", "90a852"), "round")
WILLOW = ("8f7a38", ("8d8460", "c9c8a4"), ("6c7a36", "94a048", "bac070"), "lance")
KINDS = (OAK, BIRCH, ALDER, WILLOW)


def along(line, t):
    (x0, y0), (x1, y1), (x2, y2) = line
    a, b, c = (1 - t) ** 2, 2 * t * (1 - t), t * t
    way = math.atan2((1 - t) * (y1 - y0) + t * (y2 - y1), (1 - t) * (x1 - x0) + t * (x2 - x1))
    return a * x0 + b * x1 + c * x2, a * y0 + b * y1 + c * y2, way


def inside(x, y):
    return .03 < x < .97 and .03 < y < .97


def bud(c, x, y, way, long, wide, colors, light):
    """Scales below and a paler tip that begins to open."""
    tone = mix(rgb(colors[0]), rgb(colors[1]), light)
    leaf(c, x, y, way, long, wide, "ovate", tone, .20, False)
    tip = .52 * long
    leaf(c, x + math.cos(way) * tip, y + math.sin(way) * tip, way, long * .52, wide * .62, "ovate", mix(tone, rgb(colors[1]), .8) * 1.12, .10, False)


def dress(c, r, lines, kind, size, step, open_):
    """Buds, or first leaves, both sides of every twig and one at its end."""
    _, buds, leaves, shape = kind
    items = []
    for depth, line, start in lines:
        length = math.dist(line[0], line[1]) + math.dist(line[1], line[2])
        n = max(int(length * (1 - start) / step), 1)
        for k in range(n + 1):
            t = start + (1 - start) * k / n
            x, y, way = along(line, t)
            side = 0 if k == n else (1 if k % 2 else -1)
            items.append((depth + r.uniform(-.15, .15), x, y, way + side * r.uniform(.45, .8), k == n))
    items.sort(key=lambda i: i[0])
    for depth, x, y, way, last in items:
        big = size * r.uniform(.8, 1.2) * (1.25 if last else 1.)
        light = min(max(.25 + .6 * depth + r.normal(0, .12), 0), 1)
        if not inside(x + math.cos(way) * big * 1.5, y + math.sin(way) * big * 1.5):
            continue
        if not open_:
            bud(c, x, y, way, big, big * .44, buds, light)
            continue
        for spread in ((-.55, .55, 0.) if last else (-.35, .40)):
            long = big * r.uniform(1.5, 2.3)
            leaf(c, x, y, way + spread, long, long * (.26 if shape == "lance" else .56), shape, ramp([rgb(v) for v in leaves], light), .16, False)


def spray(seed, kind, open_):
    """Close up: a few forked twigs from the foot of the card."""
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    twig = rgb(kind[0])
    lines = []
    for i in range(5):
        a = math.pi / 2 + (i - 2) / 2 * .95 + r.normal(0, .08)
        long = r.uniform(.74, .90) * (1 - .16 * abs(i - 2) / 2)
        end = (.5 + math.cos(a) * long * .54, .05 + math.sin(a) * long)
        main = ((.5, .02), (.5 + math.cos(a) * long * .20, .05 + math.sin(a) * long * .55), end)
        depth = r.random()
        lines.append((depth, main, .34, .013))
        for k in range(4):
            t = .30 + .15 * k + r.uniform(-.04, .04)
            x, y, way = along(main, t)
            b = way + (1 if k % 2 else -1) * r.uniform(.5, .85)
            reach = r.uniform(.15, .26) * (1.15 - .5 * t)
            tip = (x + math.cos(b) * reach, y + math.sin(b) * reach + .02)
            lines.append((depth + r.uniform(-.1, .1), ((x, y), (x + math.cos(b) * reach * .5, y + math.sin(b) * reach * .45), tip), .35, .009))
    lines.sort(key=lambda v: v[0])
    for depth, line, start, thick in lines:
        curve(s.c, line, twig * (.72 + .5 * depth), thick)
    dress(s.c, r, [v[:3] for v in lines], kind, .040, .095, open_)
    if kind is ALDER and not open_:
        # Catkins, out before any leaf.
        for depth, line, start, thick in lines[::4]:
            x, y, _ = along(line, 1.)
            if inside(x, y - .13):
                curve(s.c, [(x, y), (x + .008, y - .06), (x + r.normal(0, .01), y - .12)], mix(rgb("8d6a34"), rgb("c9a552"), r.random()), .020)
    return s.array()


def withies(seed, open_):
    """Willow: hanging withies, laid pointing down as in paint_leaves.strands."""
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    lines = []
    for i in range(9):
        x = .5 + (i - 4) / 4 * .41 + r.normal(0, .02)
        top = r.uniform(.55, .95)
        lines.append((r.random(), ((.5 + (x - .5) * .55, .02), (x, .4), (x, top)), .08, .009))
    lines.sort(key=lambda v: v[0])
    for depth, line, start, thick in lines:
        curve(s.c, line, rgb(WILLOW[0]) * (.75 + .5 * depth), thick)
    dress(s.c, r, [v[:3] for v in lines], WILLOW, .032, .070, open_)
    return s.array()


def mass(seed, kind, open_):
    """From far off: a whole bunch of twigs, drawn coarser so they last."""
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    lines = []
    for i in range(24):
        a = math.pi / 2 + r.uniform(-1.9, 1.9)
        x0, y0 = .5 + r.normal(0, .09), .30 + r.normal(0, .10)
        long = r.uniform(.26, .46)
        x2, y2 = x0 + math.cos(a) * long, y0 + math.sin(a) * long + .08
        x2, y2 = min(max(x2, .06), .94), min(max(y2, .06), .94)
        lines.append((r.random(), ((x0, y0), ((x0 + x2) / 2 + r.normal(0, .03), (y0 + y2) / 2 + r.normal(0, .03)), (x2, y2)), .25))
    lines.sort(key=lambda v: v[0])
    for depth, line, start in lines:
        curve(s.c, line, rgb(kind[0]) * (.72 + .5 * depth), .013)
    dress(s.c, r, lines, kind, .040, .095, open_)
    return s.array()


def main():
    sheet = np.zeros((CELL * 4, CELL * 4, 4), np.float32)
    for column, kind in enumerate(KINDS):
        for row in range(4):
            open_ = row % 2 == 1
            seed = 700 + column * 10 + row // 2
            a = mass(seed, kind, open_) if row > 1 else withies(seed, open_) if kind is WILLOW else spray(seed, kind, open_)
            sheet[row * CELL:(row + 1) * CELL, column * CELL:(column + 1) * CELL] = straight(a)
    save(sheet, OUT)
    if len(sys.argv) > 1:
        a = sheet[..., 3:]
        save(sheet[..., :3] * a + np.array([.30, .32, .26]) * (1 - a), sys.argv[1])
    print(OUT, OUT.stat().st_size)


if __name__ == "__main__":
    main()
