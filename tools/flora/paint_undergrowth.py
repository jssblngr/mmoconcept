"""Paints the sheet of low plants the ground is dressed with:
game/art/flora/undergrowth.png, 2048 x 1024, 8 x 4 cards of 256 px, each
standing on its lower edge. All drawn here; no photographs.

Which card grows where is decided in game/meadow.gd.

    python tools/flora/paint_undergrowth.py [preview.png]
"""
import math
import pathlib
import sys

import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).parent))
from brush import Sheet, blade, curve, fill, leaf, mix, pen, ramp, rgb, save, straight  # noqa: E402

import skia  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "game/art/flora/undergrowth.png"
CELL = 256

TURF = [rgb(x) for x in ("22300f", "3b5219", "5c7a28", "86a03c", "b4bd5c")]
DRY = [rgb(x) for x in ("3d3517", "6b5c28", "98843e", "c2ab5e", "ddca86")]
SEDGE = [rgb(x) for x in ("18281a", "2c4628", "4a6a38", "76904c", "a5ac64")]
MARRAM = [rgb(x) for x in ("333c1f", "5b6a38", "8a9553", "b3b470", "d6cc92")]
FERN = [rgb(x) for x in ("172a10", "2c4a1b", "4b7028", "749438", "a0b254")]
WOOD = [rgb(x) for x in ("14230f", "26401b", "3f602a", "62803a", "8fa050")]


def grass(s, r, count, colors, low=.45, high=.85, lean=.26, width=.026, spread=.36, foot=.03, tone=(.25, .8), dead=0.):
    """A clump of blades, back to front."""
    blades = []
    for k in range(count):
        x = r.normal(0, .5) * spread
        x = max(min(x, .44), -.44)
        blades.append((r.random(), x))
    blades.sort()
    tips = []
    for depth, x in blades:
        tall = r.uniform(low, high) * (1 - .9 * x * x / .25 * .45)
        bend = x * .55 + r.normal(0, lean * .5)
        bend = max(min(bend, .46 - x), -.46 - x)
        set_ = DRY if r.random() < dead else colors
        t = tone[0] + (tone[1] - tone[0]) * depth + r.normal(0, .06)
        # Seen from above, a tuft stands on an oval: the back blades root higher.
        root = foot + .15 * (1 - depth) * math.sqrt(max(1 - (x / .45) ** 2, 0)) + .05 * (x / .4) ** 2 + r.uniform(-.012, .02)
        tips.append(blade(s.c, .5 + x, root, tall * (1 - root * .6), bend, width * r.uniform(.7, 1.25), ramp(set_, t), ramp(set_, min(t + .3, 1.))))
    return tips


def turf(seed, count=80, **k):
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    grass(s, r, count, k.pop("colors", TURF), **k)
    return s.array()


def dot(s, x, y, size, color):
    s.c.drawCircle(x, y, size, fill(color))


def flower(s, r, x, y, size, petals, color, heart, n=6):
    a0 = r.uniform(0, math.tau)
    for k in range(n):
        a = a0 + math.tau * k / n
        leaf(s.c, x, y, a, size, size * .62, "ovate", np.asarray(color) * r.uniform(.86, 1.08), .10, False)
    dot(s, x, y, size * .30, heart)


def meadow_flowers(seed, kind):
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    grass(s, r, 58, TURF, .30, .62, .2)
    spots = []
    for k in range(9 if kind != "yarrow" else 6):
        x = .5 + r.uniform(-.38, .38)
        spots.append((r.random(), x, r.uniform(.52, .90) - abs(x - .5) * .3))
    spots.sort()
    for depth, x, y in spots:
        foot = .5 + (x - .5) * .45
        curve(s.c, [(foot, .04), (foot + (x - foot) * .3, y * .6), (x, y)], ramp(TURF, .45 + .3 * depth), .010)
        if kind == "daisy":
            flower(s, r, x, y, .062, 9, rgb("f3eede") * (.85 + .15 * depth), rgb("dba528"), 9)
        elif kind == "gold":
            flower(s, r, x, y, .050, 5, ramp([rgb("d99a1c"), rgb("f5cf3e")], depth), rgb("b87812"), 6)
        elif kind == "blue":
            for j in range(9):
                a = r.uniform(0, math.tau)
                leaf(s.c, x, y, a, .058, .024, "ovate", ramp([rgb("37489e"), rgb("6f86d8")], r.random()), .12, False)
            dot(s, x, y, .013, rgb("3b2a63"))
        elif kind == "violet":      # tall spikes, like the lupins of the orchard painting
            for j in range(16):
                f = j / 15
                w = .040 * (1 - f * .8)
                for side in (-1, 1):
                    leaf(s.c, x, y - .17 + .22 * f, math.pi / 2 - side * 1.05, w + .012, .022, "ovate", ramp([rgb("6a3f8e"), rgb("9a68c0"), rgb("c9a0dd")], .25 + .5 * depth + .25 * f + r.normal(0, .1)), .14, False)
        elif kind == "yarrow":
            for j in range(34):
                a, d = r.uniform(0, math.pi), r.random() ** .5 * .075
                dot(s, x + math.cos(a) * d * 1.2, y + math.sin(a) * d * .42, .0125, ramp([rgb("cfc8ae"), rgb("f4efde")], r.random()))
        elif kind == "red":
            for j in range(5):
                a = math.pi / 2 + (j - 2) * .62
                leaf(s.c, x, y - .02, a, .072, .062, "round", ramp([rgb("9c2a17"), rgb("d4482a")], .3 + .5 * r.random()), .12, False)
            dot(s, x, y + .006, .013, rgb("2b1a16"))
        elif kind == "clover":
            for j in range(24):
                a, d = r.uniform(0, math.tau), r.random() ** .5 * .042
                dot(s, x + math.cos(a) * d, y + math.sin(a) * d, .012, ramp([rgb("a8567c"), rgb("dda0b8")], .5 + .5 * math.sin(a)))
    return s.array()


def seed_heads(seed, colors=TURF):
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    grass(s, r, 52, colors, .35, .66, .2, dead=.12)
    for k in range(15):
        x = .5 + r.uniform(-.30, .30)
        top = r.uniform(.70, .95)
        lean = (x - .5) * .5 + r.normal(0, .05)
        end = (min(max(x + lean, .05), .95), top)
        curve(s.c, [(x, .04), (x + lean * .3, top * .6), end], ramp(DRY, .55), .007)
        a = math.atan2(top * .4, lean * .7)
        for j in range(12):
            f = j / 11
            px, py = end[0] - math.cos(a) * .15 * (1 - f), end[1] - math.sin(a) * .15 * (1 - f)
            for side in (-1, 1):
                leaf(s.c, px, py, a + side * .45, .040, .013, "lance", ramp(DRY, .50 + .3 * r.random()), .1, False)
    return s.array()


def rosette(seed, colors, shape="ovate", n=26, size=.24, wide=.5, flat=.62):
    """Broad low leaves from one root, seen a little from above."""
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    items = []
    for k in range(n):
        a = r.uniform(.12, math.pi - .12)
        items.append((r.random(), a))
    items.sort()
    for depth, a in items:
        long = size * r.uniform(.7, 1.25)
        x0, y0 = .5 + math.cos(a) * .06, .05 + r.uniform(0, .10)
        x1, y1 = x0 + math.cos(a) * long * .8, y0 + math.sin(a) * long * flat * 1.4
        curve(s.c, [(.5, .03), (x0, y0 + .03), (x1, y1)], ramp(colors, .35), .008)
        leaf(s.c, x1, y1, a + r.normal(0, .35), long * .8, long * wide, shape, ramp(colors, .2 + .55 * depth + .12 * math.sin(a)), .16)
    return s.array()


def fern(seed, fronds=9, colors=FERN, droop=.42):
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    order = sorted(range(fronds), key=lambda k: -abs(k - (fronds - 1) / 2) * 0 + r.random())
    for i, k in enumerate(order):
        t = (k - (fronds - 1) / 2) / ((fronds - 1) / 2)
        a = math.pi / 2 - t * 1.12 + r.normal(0, .07)
        long = r.uniform(.66, .80) * (1 - .32 * abs(t))
        depth = i / max(fronds - 1, 1)
        pts = []
        for j in range(20):
            f = j / 19
            pts.append((.5 + math.cos(a) * long * f * (1 - .05 * f), .04 + math.sin(a) * long * f - droop * abs(math.cos(a)) * f ** 2.4 * long + (.06 * f)))
        curve(s.c, pts, ramp(colors, .3), .008)
        for j in range(2, 20):
            f = j / 19
            (x0, y0), (x1, y1) = pts[j - 1], pts[j]
            b = math.atan2(y1 - y0, x1 - x0)
            w = .125 * math.sin(math.pi * (f * .86 + .10)) ** .8
            for side in (-1, 1):
                ang = b + side * 1.12
                leaf(s.c, x1, y1, ang, w, .026, "lance", ramp(colors, .22 + .42 * depth + .20 * (side * math.cos(b) > 0) + .15 * f + r.normal(0, .04)), .12, False)
    return s.array()


def sprig(seed, colors, shape, n=70, length=.13, wide=.6, tall=.82, stems=6, berry=None):
    """A low bush: a few stems with leaves."""
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    items = []
    for k in range(stems):
        t = (k - (stems - 1) / 2) / (stems / 2)
        a = math.pi / 2 - t * .95
        long = tall * r.uniform(.72, 1.) * (1 - .2 * abs(t))
        end = (.5 + math.cos(a) * long * .80, .04 + math.sin(a) * long)
        mid = (.5 + math.cos(a) * long * .22, .04 + math.sin(a) * long * .55)
        curve(s.c, [(.5, .03), mid, end], rgb("4a3622"), .011)
        for j in range(n // stems):
            f = r.uniform(.25, 1.)
            x = (1 - f) ** 2 * .5 + 2 * f * (1 - f) * mid[0] + f * f * end[0]
            y = (1 - f) ** 2 * .03 + 2 * f * (1 - f) * mid[1] + f * f * end[1]
            items.append((r.random(), x, y, a + r.choice([-1, 1]) * r.uniform(.2, 1.3), f))
    items.sort()
    for depth, x, y, a, f in items:
        x2, y2 = x + math.cos(a) * length, y + math.sin(a) * length
        if not (.02 < x2 < .98 and .01 < y2 < .98):
            continue
        leaf(s.c, x, y, a, length * r.uniform(.75, 1.15), length * wide, shape, ramp(colors, .12 + .5 * depth + .25 * f + r.normal(0, .06)), .16)
        if berry is not None and r.random() < .22:
            dot(s, x, y - .01, .016, berry)
            dot(s, x - .005, y - .004, .005, mix(berry, 1., .5))
    return s.array()


def mushrooms(seed, cap, count=7):
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    grass(s, r, 14, WOOD, .14, .30, .2, spread=.4)
    items = sorted([(r.random(), .5 + r.uniform(-.34, .34), r.uniform(.16, .50), r.uniform(.07, .125)) for _ in range(count)], key=lambda i: -i[2])
    for _, x, y, w in items:
        p = skia.Path()
        p.moveTo(x - w * .26, .03)
        p.lineTo(x - w * .17, y)
        p.lineTo(x + w * .17, y)
        p.lineTo(x + w * .30, .03)
        p.close()
        s.c.drawPath(p, fill(rgb("cdbd9c")))
        s.c.drawRect(skia.Rect.MakeLTRB(x + w * .02, .03, x + w * .2, y), fill(rgb("9a8a6c")))
        s.c.drawOval(skia.Rect.MakeLTRB(x - w, y - w * .24, x + w, y + w * .16), fill(rgb("7e6b50")))
        p = skia.Path()
        p.moveTo(x - w, y - .01)
        p.cubicTo(x - w * .9, y + w * 1.15, x + w * .9, y + w * 1.15, x + w, y - .01)
        p.quadTo(x, y - w * .22, x - w, y - .01)
        s.c.drawPath(p, skia.Paint(AntiAlias=True, Shader=skia.GradientShader.MakeLinear([skia.Point(x - w, y + w), skia.Point(x + w, y)], [ink_(np.asarray(cap) * 1.3), ink_(np.asarray(cap) * .62)])))
        s.c.drawOval(skia.Rect.MakeLTRB(x - w * .55, y + w * .42, x - w * .05, y + w * .72), fill(mix(cap, 1., .35), .6))
    return s.array()


def ink_(c):
    from brush import ink
    return ink(c)


def moss(seed):
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    colors = [rgb(x) for x in ("1d2a0d", "384c14", "5c7220", "8a9a36", "b3b754")]
    for k in range(1500):
        x = r.normal(0, .20)
        if abs(x) > .46:
            continue
        top = .34 * math.sqrt(max(1 - (x / .47) ** 2, 0)) * (.8 + .2 * math.sin(x * 23 + 1))
        y = .02 + r.random() * top
        a = math.pi / 2 + r.normal(0, .7)
        long = r.uniform(.02, .045)
        s.c.drawLine(.5 + x, y, .5 + x + math.cos(a) * long, y + math.sin(a) * long, pen(ramp(colors, .1 + .75 * y / .36 + r.normal(0, .10)), .010))
    for k in range(16):
        x = r.normal(0, .15)
        s.c.drawLine(.5 + x, .22, .5 + x + r.normal(0, .02), .22 + r.uniform(.12, .26), pen(rgb("8a5a2c"), .006))
    return s.array()


def cones(seed):
    """Fallen spruce twigs and cones among needles."""
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    col = [rgb(x) for x in ("3a2414", "6b4222", "9a6833", "c08e50")]
    for k in range(260):
        x, y = .5 + r.normal(0, .19), .03 + abs(r.normal(0, .085))
        a = r.uniform(0, math.pi)
        if .04 < x < .96:
            s.c.drawLine(x, y, min(max(x + math.cos(a) * .07, .02), .98), y + math.sin(a) * .035, pen(ramp(col, r.random()), .006))
    for k in range(4):
        x, y, a = .5 + r.uniform(-.3, .3), r.uniform(.05, .15), r.uniform(-.4, .4)
        for j in range(26):
            f = j / 25
            w = .036 * math.sin(math.pi * (.12 + .8 * f))
            for side in (-1, 0, 1):
                px, py = x + math.cos(a) * f * .17 - math.sin(a) * w * side, y + math.sin(a) * f * .17 + math.cos(a) * w * side
                dot(s, px, py, .011, ramp(col, .25 + .3 * side + .35 * r.random()))
    return s.array()


def seedling(seed):
    """A knee-high spruce."""
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    colors = [rgb(x) for x in ("10201a", "1d3823", "305233", "4d6e3e", "7a9050")]
    curve(s.c, [(.5, .02), (.5, .95)], rgb("4a3524"), .014)
    for lev in range(11):
        f = lev / 10
        y = .10 + .80 * f
        reach = .40 * (1 - f) ** .85 + .03
        for side in (-1, 1, -.45, .45):
            x1, y1 = .5 + side * reach, y - .05 * abs(side) + .03 * f
            for t in np.linspace(.1, 1, int(8 + reach * 46)):
                px, py = .5 + (x1 - .5) * t, y + (y1 - y) * t
                for sgn in (-1, 1):
                    a = math.atan2(y1 - y, x1 - .5) + sgn * .8
                    s.c.drawLine(px, py, px + math.cos(a) * .040, py + math.sin(a) * .040, pen(ramp(colors, .2 + .35 * (sgn > 0) + .35 * t * r.uniform(.6, 1.2)), .006))
    return s.array()


def cattails(seed):
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    grass(s, r, 26, SEDGE, .55, .93, .12, .030, .22, tone=(.2, .75), dead=.12)
    for k in range(5):
        x = .5 + r.uniform(-.22, .22)
        top = r.uniform(.70, .90)
        x1 = x + (x - .5) * .3
        curve(s.c, [(x, .03), (x1, top + .07)], rgb("7d8148"), .011)
        s.c.drawRoundRect(skia.Rect.MakeLTRB(x1 - .020, top - .15, x1 + .020, top), .02, .02, fill(rgb("4a2c18")))
        s.c.drawRoundRect(skia.Rect.MakeLTRB(x1 - .015, top - .145, x1 - .002, top - .005), .01, .01, fill(rgb("7a4c2a")))
    return s.array()


def cotton(seed):
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    grass(s, r, 46, SEDGE, .34, .62, .18, .018, dead=.2)
    for k in range(9):
        x = .5 + r.uniform(-.34, .34)
        top = r.uniform(.62, .88)
        curve(s.c, [(.5 + (x - .5) * .5, .04), (x, top)], rgb("7c7a45"), .007)
        for j in range(26):
            a, d = r.normal(-.6, 1.0), r.uniform(.02, .075)
            s.c.drawLine(x, top, x + math.sin(a) * d * .7, top + math.cos(a) * d - .02, pen(ramp([rgb("c9c5b4"), rgb("f7f4ea")], r.random()), .009))
    return s.array()


def heather(seed, bloom):
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    green = [rgb(x) for x in ("1f2716", "3a4522", "5c6530", "7d8340")]
    sprigs = []
    for k in range(46):
        x = r.normal(0, .19)
        sprigs.append((r.random(), max(min(x, .40), -.40)))
    sprigs.sort()
    for depth, x in sprigs:
        top = (.60 + .24 * r.random()) * math.sqrt(max(1 - (x / .50) ** 2, .1))
        x1 = .5 + x * 1.14
        curve(s.c, [(.5 + x * .6, .03), (x1, top)], ramp([rgb("3b2a1a"), rgb("6b4c30")], depth), .008)
        for j in range(24):
            f = .22 + .78 * j / 23
            px, py = .5 + x * .6 + (x1 - .5 - x * .6) * f, .03 + (top - .03) * f
            for side in (-1, 1):
                if f > .52 + .2 * depth:
                    color = ramp(bloom, .10 + .55 * depth + .25 * f + r.normal(0, .12))
                    leaf(s.c, px, py, math.pi / 2 - side * .8, .026, .013, "ovate", color, .14, False)
                else:
                    leaf(s.c, px, py, math.pi / 2 - side * .85, .030, .010, "lance", ramp(green, .2 + .6 * depth), .1, False)
    return s.array()


def thistle(seed):
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    col = [rgb(x) for x in ("22321f", "3f5636", "667c50", "95a676")]
    for k in range(4):
        x1, top = .5 + (k - 1.5) * .17 + r.normal(0, .02), r.uniform(.62, .84)
        curve(s.c, [(.5, .03), (.5 + (x1 - .5) * .4, top * .5), (x1, top)], ramp(col, .45), .014)
        for j in range(7):
            f = .1 + .75 * j / 6
            px, py = .5 + (x1 - .5) * f * f, .03 + (top - .03) * f
            for side in (-1, 1):
                leaf(s.c, px, py, math.pi / 2 - side * r.uniform(.7, 1.1), .16 * (1 - f * .5), .055, "toothed", ramp(col, .2 + .5 * r.random()), .16)
        dot(s, x1, top, .036, ramp(col, .5))
        for j in range(30):
            a = r.normal(0, .55)
            s.c.drawLine(x1, top + .01, x1 + math.sin(a) * .07, top + .01 + math.cos(a) * .085, pen(ramp([rgb("7c3f86"), rgb("c987c8")], r.random()), .008))
    return s.array()


def pebbles(seed):
    r = np.random.default_rng(seed)
    s = Sheet(CELL)
    items = sorted([(.5 + r.uniform(-.36, .36), r.uniform(.04, .22), r.uniform(.035, .10)) for _ in range(11)], key=lambda i: -i[1])
    for x, y, w in items:
        tone = ramp([rgb("55524a"), rgb("8a8474"), rgb("b0a893")], r.random())
        s.c.drawOval(skia.Rect.MakeLTRB(x - w, y - w * .42, x + w, y + w * .75), fill(tone * .62))
        s.c.drawOval(skia.Rect.MakeLTRB(x - w * .92, y - w * .16, x + w * .82, y + w * .74), fill(tone))
        s.c.drawOval(skia.Rect.MakeLTRB(x - w * .66, y + w * .26, x + w * .2, y + w * .66), fill(tone * 1.2))
    grass(s, r, 12, TURF, .12, .30, .2, spread=.42)
    return s.array()


HEATHER = [rgb(x) for x in ("3c2438", "643c60", "8d5c86", "b88cb0")]
RUST = [rgb(x) for x in ("3f2a18", "6b4526", "946536", "b98f58")]

# Columns across, rows down. The names are the ones meadow.gd uses.
CARDS = [
    # row 0, open meadow
    lambda: turf(1, 95), lambda: turf(2, 80, low=.35, high=.72, lean=.4, spread=.42), lambda: seed_heads(3), lambda: rosette(4, TURF, "round", 34, .20, .62),
    lambda: meadow_flowers(5, "daisy"), lambda: meadow_flowers(6, "violet"), lambda: meadow_flowers(7, "gold"), lambda: meadow_flowers(8, "yarrow"),
    # row 1, more meadow, then broadleaf wood
    lambda: meadow_flowers(9, "blue"), lambda: meadow_flowers(10, "red"), lambda: meadow_flowers(11, "clover"),
    lambda: fern(12), lambda: fern(13, 7, FERN, .3), lambda: sprig(14, WOOD, "ovate", 170, .105), lambda: rosette(15, WOOD, "ovate", 24, .26, .56), lambda: mushrooms(16, rgb("9a5a2c")),
    # row 2, spruce wood, then marsh
    lambda: moss(17), lambda: cones(18), lambda: seedling(19), lambda: mushrooms(20, rgb("b23a22"), 5),
    lambda: turf(21, 85, colors=SEDGE, low=.5, high=.93, lean=.34, width=.018, dead=.12), lambda: turf(22, 60, colors=SEDGE, low=.45, high=.80, lean=.5, width=.020, dead=.3), lambda: cattails(23), lambda: cotton(24),
    # row 3, heath and shore
    lambda: heather(25, HEATHER), lambda: heather(26, RUST), lambda: sprig(27, [rgb(x) for x in ("1c2a14", "36481f", "5a6a2c", "8a5a2c", "b0703a")], "ovate", 330, .064, .62, .66, 11, rgb("2b3358")),
    lambda: turf(28, 74, colors=MARRAM, low=.5, high=.93, lean=.42, width=.017, spread=.26, dead=.2), lambda: turf(29, 46, colors=MARRAM, low=.35, high=.7, lean=.5, width=.018, spread=.3, dead=.3),
    lambda: turf(30, 70, colors=DRY, low=.4, high=.8, lean=.35, width=.016, tone=(.3, .8)), lambda: thistle(31), lambda: pebbles(32),
]


def main():
    sheet = np.zeros((1024, 2048, 4), np.float32)
    for i, make in enumerate(CARDS):
        x, y = (i % 8) * CELL, (i // 8) * CELL
        sheet[y:y + CELL, x:x + CELL] = straight(make())
    OUT.parent.mkdir(parents=True, exist_ok=True)
    save(sheet, OUT)
    if len(sys.argv) > 1:
        a = sheet[..., 3:]
        save(sheet[..., :3] * a + np.array([.30, .34, .20]) * (1 - a), sys.argv[1])
    print(OUT, OUT.stat().st_size)


if __name__ == "__main__":
    main()
