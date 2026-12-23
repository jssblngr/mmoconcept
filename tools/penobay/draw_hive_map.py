"""The whole Redjaw Hive on one sheet, in ink and wash like the other maps in
docs/art/concepts/maps. Spoils the Queen and the hidden way in.

    python3 tools/penobay/draw_hive_map.py [--out=file.jpg]

Everything on it is where build_hive.py digs it: chambers, tunnels, doorways,
what grows and who lives there. Only the widths are drawn a little generous.
Requires Pillow, numpy and scipy, like build_hive.py.
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter

import build_hive as hive

HERE = Path(__file__).resolve().parents[2]
W, H = 3000, 4500
K = 3.5                     # pixels to a metre
FINE = 2                    # ink is drawn this much larger
INK = (62, 42, 28)
SHEETS = {                  # where each deck's north-west corner lies, its numeral and name
    "Runs": ((140, 836), "The Runs", "the first floor"), "Gardens": ((1516, 836), "The Gardens", "the second floor"),
    "Warrens": ((140, 2266), "The Warrens", "the third floor"), "Brood": ((1516, 2266), "The Brood", "the deepest floor"),
    "OldCut": ((210, 3660), "The Old Cut", "")}
#        the earth about it, the floor, the shade at the walls
WASH = {"Runs": ((198, 160, 116), (247, 226, 186), (190, 140, 88)), "Gardens": ((156, 164, 130), (226, 234, 204), (110, 140, 104)),
        "Warrens": ((190, 128, 106), (246, 214, 192), (176, 90, 70)), "Brood": ((206, 162, 92), (251, 228, 166), (198, 138, 56)),
        "OldCut": ((168, 158, 146), (228, 220, 204), (130, 118, 104))}
# The two sides of every doorway share a number.
DOORS = {"MouthBelow": 1, "WestFall": 2, "WestRise": 2, "LowFall": 3, "MidRise": 3, "EastFall": 4, "EastRise": 4, "CutAbove": 5, "CutBelow": 5,
         "WestSink": 6, "WestStair": 6, "EastSink": 7, "EastStair": 7, "QueensRoad": 8, "Descent": 8, "BoneWell": 9, "BoneFoot": 9, "CrackBelow": 10}
NAMES = {"QueensChamber": "The Queen’s Chamber", "EggChamber": "The Egg Chamber", "GreatGarden": "The Great Garden", "NookN": "", "NookE": "", "NookW": "", "NookS": ""}
dice = random.Random("hive map")
grain = np.random.default_rng(49)


def face(size, style="Bold"):
    for name in (f"LiberationSerif-{style}.ttf", {"Bold": "Times New Roman Bold.ttf", "Italic": "Times New Roman Italic.ttf", "BoldItalic": "Times New Roman Bold Italic.ttf"}[style], "DejaVuSerif-Bold.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default()


def cloud(shape, wide, k=1.0):
    """Smooth noise about 0, mostly within -1 to 1."""
    step = max(1, int(wide / 3))
    small = gaussian_filter(grain.standard_normal((shape[0] // step + 3, shape[1] // step + 3)), wide / step)
    small /= small.std() * 2.2
    return k * np.asarray(Image.fromarray(small.astype(np.float32)).resize((shape[1], shape[0]), Image.BICUBIC))


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def tint(page, where, colour, much):
    """A wash: it darkens the paper as paint does, and never covers it."""
    a = (much * np.ones(page.shape[:2]))[..., None] if where is None else (where * much)[..., None]
    page *= 1 - a * (1 - np.array(colour, np.float32) / 255)


# ------------------------------------------------------------------- the pen

class Sheet:
    """Ink and body colour, in the page's own pixels, drawn larger."""
    def __init__(self, w, h):
        self.im = Image.new("RGBA", (w * FINE, h * FINE), (*INK, 0))
        self.d = ImageDraw.Draw(self.im)

    def line(self, pts, wide=2.4, colour=INK, shaky=.5):
        pts = [(p[0] + dice.gauss(0, shaky), p[1] + dice.gauss(0, shaky)) for p in pts]
        big = [(x * FINE, y * FINE) for x, y in pts]
        w = max(1, round(wide * FINE))
        self.d.line(big, fill=colour, width=w, joint="curve")
        r = w / 2
        for x, y in (big[0], big[-1]):
            self.d.ellipse((x - r, y - r, x + r, y + r), fill=colour)

    def shape(self, pts, fill, wide=2.4, colour=INK):
        self.d.polygon([(x * FINE, y * FINE) for x, y in pts], fill=fill)
        if wide:
            self.line(list(pts) + [pts[0]], wide, colour, 0)

    def oval(self, x, y, rx, ry=None, turn=0.0, fill=None, wide=2.4, shaky=.03, colour=INK):
        pts = ring(x, y, rx, ry if ry else rx, turn, shaky)
        if fill:
            self.shape(pts, fill, wide, colour)
        else:
            self.line(pts + [pts[0]], wide, colour, 0)
        return pts


def ring(x, y, rx, ry, turn=0.0, shaky=.03, n=40):
    a, b = dice.uniform(0, 6), dice.uniform(0, 6)
    out = []
    for i in range(n):
        t = i / n * math.tau
        r = 1 + shaky * (math.sin(2 * t + a) + .6 * math.sin(3 * t + b))
        u, v = math.cos(t) * rx * r, math.sin(t) * ry * r
        out.append((x + u * math.cos(turn) - v * math.sin(turn), y + u * math.sin(turn) + v * math.cos(turn)))
    return out


def curve(*pts, n=14):
    """Through every point, smoothly."""
    pts = [pts[0], *pts, pts[-1]]
    out = []
    for p, q, r, s in zip(pts, pts[1:], pts[2:], pts[3:]):
        for i in range(n):
            t = i / n
            out.append(tuple(.5 * (2 * q[k] + (r[k] - p[k]) * t + (2 * p[k] - 5 * q[k] + 4 * r[k] - s[k]) * t * t + (3 * q[k] - p[k] - 3 * r[k] + s[k]) * t ** 3) for k in (0, 1)))
    return out + [pts[-1]]


def darker(c, k):
    return tuple(int(v * k) for v in c[:3])


# --------------------------------------------------------- what is to be found

def mushroom(s, x, y, r, cap=(122, 178, 158), lean=0.0):
    s.shape([(x - r * .20, y), (x - r * .15 + lean, y - r * .8), (x + r * .15 + lean, y - r * .8), (x + r * .22, y)], (240, 230, 205), 1.8)
    top = [(x + lean + math.cos(t) * r * .72, y - r * .72 - math.sin(t) * r * .66) for t in np.linspace(0, math.pi, 16)]
    under = [(x + lean - r * .3, y - r * .60), (x + lean + r * .3, y - r * .60)]
    s.shape(top + under, cap, 2.0)
    for t, k in ((2.2, .5), (1.4, .62), (.8, .45)):
        q = r * .10
        cx, cy = x + lean + math.cos(t) * r * k, y - r * .74 - math.sin(t) * r * k * .8
        s.d.ellipse([v * FINE for v in (cx - q, cy - q, cx + q, cy + q)], fill=(236, 246, 226))


def fungus(s, x, y, r):
    for dx, dy, k in ((-.75, -.10, .72), (.72, -.14, .66), (-.1, -.35, .95), (.35, .28, .6), (-.42, .32, .52)):
        mushroom(s, x + dx * r, y + dy * r + r * .35, r * k, dice.choice([(118, 176, 158), (138, 188, 150), (104, 164, 160)]), dice.uniform(-2, 2))


def glowcaps(s, x, y, r):
    for dx, dy, k in ((-.5, 0, .55), (.45, .05, .5), (0, -.2, .72)):
        mushroom(s, x + dx * r, y + dy * r + r * .3, r * k, (128, 206, 210))


def eggs(s, x, y, r):
    for dx, dy in ((-.62, -.28), (0, -.52), (.62, -.25), (-.34, .12), (.34, .14), (0, .50)):
        cx, cy, a = x + dx * r, y + dy * r, dice.uniform(-.5, .5)
        s.oval(cx, cy, r * .27, r * .38, a, (253, 240, 208), 2.0)
        s.line([(cx + r * .12, cy - r * .14), (cx + r * .16, cy + r * .08), (cx + r * .08, cy + r * .24)], 1.4, (190, 140, 80))


def amber(s, x, y, r):
    pts = [(x, y - r * .95), (x + r * .55, y - r * .25), (x + r * .42, y + r * .55), (x - r * .1, y + r * .8), (x - r * .55, y + r * .35), (x - r * .48, y - r * .3)]
    s.shape(pts, (240, 172, 58), 2.2)
    s.line([pts[0], (x - r * .05, y), pts[3]], 1.4, (168, 100, 24))
    s.line([pts[1], (x - r * .05, y), pts[5]], 1.4, (168, 100, 24))
    s.shape([(x - r * .38, y - r * .25), (x - r * .08, y - r * .68), (x - r * .14, y - r * .15)], (255, 226, 150), 0)


def resin(s, x, y, r):
    pts = curve((x - r * .8, y - r * .5), (x - r * .3, y - r * .8), (x + r * .4, y - r * .75), (x + r * .85, y - r * .4), (x + r * .66, y + r * .35), (x + r * .45, y - r * .05), (x + r * .15, y + r * .85), (x - r * .1, y + r * .02), (x - r * .45, y + r * .5), (x - r * .62, y - r * .05), (x - r * .8, y - r * .5), n=6)
    s.shape(pts, (196, 62, 44), 2.2)
    s.line([(x - r * .5, y - r * .48), (x + r * .1, y - r * .58)], 2.4, (246, 168, 140))


def larder(s, x, y, r):
    for dx, dy, k in ((-.45, .2, .42), (.45, .22, .40), (0, -.22, .5)):
        cx, cy, q = x + dx * r, y + dy * r, r * k
        s.oval(cx, cy + q * .1, q, q * .95, 0, (206, 164, 104), 2.0, .05)
        s.shape([(cx - q * .3, cy - q * .75), (cx - q * .42, cy - q * 1.25), (cx + q * .1, cy - q * 1.1), (cx + q * .45, cy - q * 1.3), (cx + q * .3, cy - q * .75)], (222, 186, 128), 1.8)
        s.line([(cx - q * .5, cy + q * .3), (cx, cy + q * .5), (cx + q * .5, cy + q * .25)], 1.3, (140, 96, 52))


def husk(s, x, y, r):
    for i, k in enumerate((.36, .46, .50, .44, .32)):
        t = -2.4 + i * .72
        cx, cy = x + math.cos(t) * r * .55, y + math.sin(t) * r * .5 + r * .1
        s.oval(cx, cy, r * k * .62, r * k * .8, t, (238, 214, 176), 1.8)
    for t in (-2.6, -1.5, -.3):
        s.line([(x + math.cos(t) * r * .7, y + math.sin(t) * r * .6), (x + math.cos(t) * r * 1.15, y + math.sin(t) * r * .95 - 2)], 1.5)


def pillar(s, x, y, r):
    s.shape(curve((x - r * .62, y + r * .75), (x - r * .32, y + r * .1), (x - r * .36, y - r * .8), (x + r * .36, y - r * .84), (x + r * .3, y + r * .1), (x + r * .66, y + r * .75), n=6), (196, 172, 144), 2.2)
    for k in (.05, .2, .34):
        s.line([(x + r * k, y - r * .6), (x + r * (k - .04), y + r * .1), (x + r * (k + .12), y + r * .6)], 1.3)


def roots(s, x, y, r):
    for a, k in ((-.9, 1.0), (-.2, 1.2), (.5, 1.05), (1.1, .8)):
        tip = (x + math.sin(a) * r * k, y - r * .7 + math.cos(a) * r * 1.35 * k)
        mid = (x + math.sin(a) * r * .35 + dice.uniform(-3, 3), y - r * .1)
        s.line(curve((x + a * r * .2, y - r * .9), mid, tip, n=8), 3.2, (112, 76, 46))
        s.line([mid, (mid[0] + math.sin(a + .9) * r * .5, mid[1] + r * .45)], 1.8, (112, 76, 46))


def spoil(s, x, y, r):
    s.shape(curve((x - r, y + r * .45), (x - r * .55, y - r * .15), (x - r * .05, y - r * .5), (x + r * .5, y - r * .1), (x + r, y + r * .45), n=6), (178, 138, 98), 2.2)
    for dx, dy in ((-.4, .22), (.05, .05), (.45, .24), (-.05, .32)):
        s.oval(x + dx * r, y + dy * r, r * .16, r * .12, 0, (212, 180, 140), 1.5)


def lantern(s, x, y, r):
    s.shape([(x + r * .2, y + r * .75), (x + r * .2, y), (x + r * 1.1, y), (x + r * 1.1, y + r * .75)], (184, 136, 86), 2.0)
    s.line([(x + r * .2, y), (x + r * 1.1, y + r * .75)], 1.5)
    s.shape([(x - r * .62, y + r * .75), (x - r * .55, y - r * .15), (x - r * .12, y - r * .15), (x - r * .05, y + r * .75)], (255, 214, 110), 2.0)
    s.line(curve((x - r * .5, y - r * .15), (x - r * .33, y - r * .6), (x - r * .16, y - r * .15), n=5), 1.8)


DRAW = dict(fungus_bed=fungus, glowcaps=glowcaps, eggs=eggs, amber=amber, resin=resin, larder=larder, husk=husk, pillar=pillar, roots=roots, spoil=spoil, lantern=lantern)
BIG = dict(pillar=1.0, fungus_bed=1.0, eggs=.95, larder=1.0, husk=1.0)

# How long each of them is, how broad in the head, and how red.
CASTES = {hive.F: (30, .8, (206, 140, 92)), hive.W: (34, .9, (196, 112, 70)), hive.S: (36, .72, (216, 170, 78)), hive.J: (44, 1.15, (182, 58, 42)), hive.M: (46, 1.25, (134, 84, 116)),
          hive.G: (56, 1.35, (128, 54, 48)), hive.D: (66, 1.4, (104, 40, 48)), hive.B: (22, .8, (240, 200, 146)), hive.Q: (166, 1.0, (156, 44, 36))}


def ant(s, x, y, kind, turn):
    """Seen from above. turn is the way it faces, from east, down the page."""
    long, broad, paint = CASTES[kind]
    c, n = math.cos(turn), math.sin(turn)
    at = lambda u, v: (x + (u * c - v * n) * long, y + (u * n + v * c) * long)
    queen = kind == hive.Q
    pen = max(1.5, long * .035) if not queen else 2.6
    for side in (-1, 1):
        for u, out, back in ((.14, .40, .22), (.06, .46, .0), (-.02, .42, -.26)):
            if queen:
                s.line(curve(at(u, side * .05), at(u + back * .3 + .05, side * out * .62), at(u + back * 1.1, side * out * 1.05), n=6), pen * 1.7, (112, 34, 30), 0)
                continue
            s.line([at(u, side * .06), at(u + back * .5, side * out * .62), at(u + back, side * out)], pen * 1.15, INK, 0)
        s.line([at(.40, side * .06), at(.56, side * .20), at(.74 if kind == hive.S else .66, side * .26)], pen * .8, INK, 0)
    if queen:
        body = ring(*at(-.34, 0), long * .36, long * .20, turn, .01)
        s.shape(body, (226, 158, 78), pen)
        for u in (-.58, -.48, -.38, -.28, -.18, -.09):
            v = .19 * math.sqrt(max(0, 1 - ((u + .34) / .36) ** 2))
            s.line(curve(at(u, -v), at(u - .03, 0), at(u, v), n=6), 4.5, (170, 74, 44), 0)
    else:
        s.oval(*at(-.27, 0), long * .23, long * .155, turn, paint, pen, .01)
        s.line([at(-.30, -.13), at(-.33, 0), at(-.30, .13)], pen * .8, darker(paint, .55), 0)
    s.oval(*at(.05, 0), long * .14, long * .085, turn, darker(paint, .92), pen, .01)
    s.oval(*at(.30, 0), long * .125, long * .12 * broad, turn, paint, pen, .01)
    for side in (-1, 1):
        k = broad * (1.0 if kind != hive.M else 1.25)
        s.shape([at(.39, side * .10 * k), at(.52, side * .15 * k), at(.62, side * .03), at(.53, side * .075 * k), at(.42, side * .03)], (206, 48, 36), pen * .8)
    if queen:
        for u, v in ((.30, -.05), (.30, .05), (.25, 0)):
            s.oval(*at(u, v), long * .012, None, 0, (250, 206, 110), 1.6)


# --------------------------------------------------------------------- decks

def tall(name):
    d = decks[name]
    return d.h


def spot(name, x, n):
    ox, oy = SHEETS[name][0]
    return ox + x * K, oy + (tall(name) - n) * K


def dug(name):
    """How far inside the walls every pixel of a deck's picture lies."""
    d = decks[name]
    solid = distance_transform_edt(d.open) - distance_transform_edt(~d.open)
    solid = gaussian_filter(solid.astype(np.float32), .9) + .9
    py, px = d.py, d.px
    for r in d.plan["chambers"].values():
        wide = r[5] if len(r) > 5 else 1.0
        solid = np.maximum(solid, r[2] + 2.6 - np.hypot((px - r[0]) / wide, py - r[1]))
    big = Image.fromarray(solid[::-1].astype(np.float32)).resize((int(d.w * K), int(d.h * K)), Image.BICUBIC)
    big = gaussian_filter(np.asarray(big), 3) * K
    return big + cloud(big.shape, 16, 3.4) + cloud(big.shape, 5, 1.1)


def lay_wash(page, name):
    x0, y0 = SHEETS[name][0]
    inside = dug(name)
    pad = 60
    inside = np.pad(inside, pad, mode="linear_ramp", end_values=-200)
    out = distance_transform_edt(inside < 0)
    ys, xs = y0 - pad, x0 - pad
    cut = page[ys:ys + inside.shape[0], xs:xs + inside.shape[1]]
    inside, out = inside[:cut.shape[0], :cut.shape[1]], out[:cut.shape[0], :cut.shape[1]]
    shape = inside.shape
    earth, floor, shade = WASH[name]
    rock = (out > 0).astype(np.float32)
    # Earth: laid on wet, further out in some places than in others, with the
    # paint gathered where it dried.
    rim = 44 + cloud(shape, 34, 17) + cloud(shape, 9, 5)
    laid = rock * step(0, 16, rim - out)
    tint(cut, laid * (.80 + cloud(shape, 26, .20) + cloud(shape, 3, .07)), earth, .95)
    tint(cut, laid * np.exp(-((rim - out - 5) / 4.5) ** 2), shade, .34)
    tint(cut, laid * np.exp(-out / 9), darker(shade, .72), .62)
    # Floor: hardly any paint, but for the shade the near walls throw.
    clear = 1 - rock
    tint(cut, clear, floor, .9)
    shifted = np.roll(np.roll(inside, 9, 0), 5, 1)
    tint(cut, clear * step(13, -4, shifted), shade, .60)
    tint(cut, clear * np.exp(-np.maximum(inside, 0) / 5), shade, .32)
    tint(cut, clear * np.clip(cloud(shape, 14, .5), 0, 1), shade, .22)
    return inside, out, (xs, ys)


def wall_ink(s, name, inside, out, at):
    """The outline, and the short strokes of the earth behind it."""
    gy, gx = np.gradient(gaussian_filter(inside, 2.5))
    rows, cols = np.nonzero(np.abs(inside) < .75)
    order = grain.permutation(len(rows))
    seen = set()
    for i in order:                       # the line itself, as touching dabs of uneven weight
        y, x = rows[i], cols[i]
        r = 1.35 + .75 * math.sin(x * .021 + y * .017) * math.sin(y * .013 - x * .008)
        if gy[y, x] < 0:
            r += .55
        cx, cy = (x + at[0]) * FINE, (y + at[1]) * FINE
        s.d.ellipse((cx - r * FINE, cy - r * FINE, cx + r * FINE, cy + r * FINE), fill=INK)
    for i in order:
        y, x = rows[i], cols[i]
        cell = (y // 9, x // 9)
        if cell in seen:
            continue
        seen.add(cell)
        nx, ny = -gx[y, x], -gy[y, x]
        l = math.hypot(nx, ny)
        if l < 1e-3:
            continue
        nx, ny = nx / l, ny / l
        a = dice.gauss(0, .16)
        nx, ny = nx * math.cos(a) - ny * math.sin(a), nx * math.sin(a) + ny * math.cos(a)
        long = dice.uniform(6, 13) if (x // 40 + y // 40) % 3 else dice.uniform(10, 21)
        ex, ey = int(x + nx * long), int(y + ny * long)
        if not (0 <= ey < out.shape[0] and 0 <= ex < out.shape[1]) or out[ey, ex] < long * .7:
            continue
        s.line([(x + at[0] + nx * 3, y + at[1] + ny * 3), (x + at[0] + nx * long, y + at[1] + ny * long)], 1.25, (*INK, 205), .4)
    # Stones in the earth, and grit on the floor.
    for _ in range(900 if name != "OldCut" else 200):
        y, x = dice.randrange(out.shape[0]), dice.randrange(out.shape[1])
        if 17 < out[y, x] < 38:
            r = dice.uniform(2.5, 6.5)
            s.oval(x + at[0], y + at[1], r, r * .72, dice.uniform(-.5, .5), None, 1.2, .06, (*INK, 170))
        elif inside[y, x] > 7:
            s.line([(x + at[0], y + at[1]), (x + at[0] + dice.uniform(1, 6), y + at[1] + dice.uniform(-2, 2))], 1.1, (*INK, 120), 0)


def comb(s, name, inside, at):
    """Six-sided cells along the walls of the great wax chambers."""
    r = 11.5
    for row in range(int(inside.shape[0] / (r * 1.5))):
        for col in range(int(inside.shape[1] / (r * 1.732))):
            x, y = (col + .5 * (row % 2)) * r * 1.732, row * r * 1.5
            if not (0 <= int(y) < inside.shape[0] and 0 <= int(x) < inside.shape[1]):
                continue
            deep = inside[int(y), int(x)]
            if not 9 < deep < 30 + 9 * math.sin(x * .03) * math.sin(y * .04):
                continue
            if not any(math.dist((x + at[0], y + at[1]), spot(name, *q[:2])) < (q[2] * (q[5] if len(q) > 5 else 1) + 4) * K for k, q in decks[name].plan["chambers"].items() if q[2] >= 11):
                continue
            pts = [(x + at[0] + math.sin(i * math.pi / 3) * r * .9, y + at[1] + math.cos(i * math.pi / 3) * r * .9) for i in range(6)]
            full = dice.random()
            s.shape(pts, (238, 178, 70) if full < .35 else (222, 158, 74) if full < .5 else (250, 222, 150), 1.4, (134, 84, 34))


def doorway(s, name, seam):
    """Where a tunnel leaves the floor: a dark end and a numbered seal."""
    _, at, into, _, half, _, _ = seam
    x, y = spot(name, *at)
    return x + into[0] * 26, y - into[1] * 26


def furnish(s, name):
    d = decks[name]
    rooms = d.plan["chambers"]
    for room, r in rooms.items():
        x, y = spot(name, r[0], r[1])
        reach = (r[2] + 1.0) * K
        wide = r[5] if len(r) > 5 else 1.0
        things = list(dict.fromkeys(d.plan["props"].get(room, [])))
        if name == "OldCut" and "Camp" in room:
            things = ["lantern"]
        dens = d.plan["dens"].get(room, [])
        castes = []
        for v, count, _, _ in dens:
            if v not in castes:
                castes.append(v)
        castes.sort(key=lambda v: -CASTES[v][0])
        if room == "QueensChamber":
            for i in range(12):
                t = i / 12 * math.tau + .26
                (eggs if i % 3 else amber)(s, x + math.cos(t) * reach * wide * .80, y + math.sin(t) * reach * .76, 24)
            for side in (-1, 1):
                ant(s, x + side * reach * .66, y + 58, hive.D, math.pi / 2 - side * .5)
            ant(s, x, y + 2, hive.Q, math.pi / 2)
            continue
        if room == "EggChamber":
            for i in range(17):
                t = i / 17 * math.tau + .1
                k = .78 if i % 2 else .52
                eggs(s, x + math.cos(t) * reach * wide * k, y + math.sin(t) * reach * k * .95, 24)
            ant(s, x - 34, y - 6, hive.G, .5)
            ant(s, x + 40, y + 8, hive.G, 3.6)
            continue
        if room == "GreatGarden":
            s.shape(ring(x, y, 25, 21, 0, .05), (126, 176, 190), 2.2)
            for q in (.45, .72):
                s.line(ring(x, y, 25 * q, 21 * q, 0, .04)[3:17], 1.3, (236, 246, 240), 0)
            for i in range(10):
                t = i / 10 * math.tau + .3
                k = .62 if i % 2 else .82
                fungus(s, x + math.cos(t) * reach * wide * k, y + math.sin(t) * reach * k * .92, 20)
            ant(s, x - 44, y + 4, hive.W, -.6)
            ant(s, x + 46, y - 10, hive.S, 2.4)
            continue
        if room == "Muster":
            for i in range(4):
                t = i / 4 * math.tau + .78
                pillar(s, x + math.cos(t) * reach * 1.02, y + math.sin(t) * reach * .72, 18)
            for u, v, k, a in ((-.52, -.1, hive.J, .3), (.5, .16, hive.J, 3.5), (-.2, .5, hive.J, -.8), (.12, -.55, hive.J, 2.2), (0, -.02, hive.G, 1.2)):
                ant(s, x + u * reach, y + v * reach, k, a)
            continue
        # One thing the chamber is known by at the back, and who lives there.
        big = 17 + max(0, reach - 34) * .45
        shown = things[:2] if reach > 36 else things[:1]
        if castes and castes[0] == hive.B:
            castes = castes[1:]
        spots = [(-.42, -.40), (.46, -.36)] if len(shown) > 1 else [(-.30 if castes else 0, -.38 if castes else -.05)]
        for what, (u, v) in zip(shown, spots):
            DRAW[what](s, x + u * reach * wide, y + v * reach, big * BIG.get(what, .85))
        k = .30 if len(shown) > 1 else .22
        for i, v in enumerate(castes[:2] if reach > 40 or not shown else castes[:1]):
            pair = len(castes[:2]) > 1 and (reach > 40 or not shown)
            ant(s, x + ((-.42 if i else .42) if pair else (.30 if shown and len(shown) < 2 else 0)) * reach, y + k * reach + (0 if shown else -4), v, dice.choice([-.5, .4, 2.7, 3.6, 1.2]))


# ----------------------------------------------------------- the land on top

def field(s, x, y, w, h, lean, paint):
    pts = [(x, y), (x + w, y - lean), (x + w + h * .35, y + h - lean), (x + h * .35, y + h)]
    s.shape(pts, paint, 2.4)
    for i in range(1, 9):
        t = i / 9
        s.line([(x + w * t, y - lean * t), (x + w * t + h * .35, y + h - lean * t)], 1.6, darker(paint, .72))


def tuft(s, x, y, r=8, colour=(92, 108, 58)):
    for a in (-.5, -.1, .35):
        s.line([(x + a * r * .5, y), (x + a * r * 1.3, y - r)], 1.6, colour, .3)


def tree(s, x, y, r):
    s.shape([(x - r * .12, y), (x - r * .09, y - r * .7), (x + r * .09, y - r * .7), (x + r * .13, y)], (150, 108, 70), 1.8)
    lumps = [(-.42, -.85, .42), (.42, -.88, .40), (0, -1.25, .5), (0, -.8, .45)]
    for u, v, k in lumps:
        s.oval(x + u * r, y + v * r, r * k, r * k * .9, 0, (116, 140, 82), 2.2, .07)
    for u, v, k in lumps:
        s.oval(x + u * r, y + v * r, r * k * .86, r * k * .76, 0, (132, 156, 92), 0, .07)
        s.line(ring(x + u * r, y + v * r, r * k * .6, r * k * .5)[2:14], 1.3, (84, 106, 58), .4)


def hut(s, x, y, r):
    s.shape([(x - r, y), (x - r, y - r * .7), (x + r * .3, y - r * .7), (x + r * .3, y)], (224, 200, 160), 2.2)
    s.shape([(x + r * .3, y), (x + r * .3, y - r * .7), (x + r, y - r * .85), (x + r, y - r * .18)], (196, 164, 122), 2.2)
    s.shape([(x - r * 1.15, y - r * .62), (x - r * .72, y - r * 1.35), (x + r * .62, y - r * 1.5), (x + r * .42, y - r * .64)], (182, 134, 84), 2.2)
    s.shape([(x + r * .42, y - r * .64), (x + r * .62, y - r * 1.5), (x + r * 1.15, y - r * .82)], (150, 104, 64), 2.2)
    s.shape([(x - r * .5, y), (x - r * .5, y - r * .42), (x - r * .18, y - r * .42), (x - r * .18, y)], (120, 80, 52), 1.8)


def crag(s, x, y, w, h):
    top = curve((x - w * .5, y), (x - w * .44, y - h * .62), (x - w * .15, y - h), (x + w * .22, y - h * .92), (x + w * .46, y - h * .5), (x + w * .5, y), n=3)
    s.shape(top, (204, 192, 170), 2.6)
    s.shape([(x + w * .05, y), (x + w * .1, y - h * .45), (x + w * .22, y - h * .90), (x + w * .46, y - h * .5), (x + w * .5, y)], (166, 150, 130), 2.0)
    for i in range(5):
        k = i / 5
        s.line([(x + w * (.14 + k * .30), y - h * (.72 - k * .42)), (x + w * (.12 + k * .32), y - h * (.36 - k * .3))], 1.4)
    for i in range(6):
        u = dice.uniform(-.38, .02)
        s.line([(x + w * u, y - h * dice.uniform(.45, .7)), (x + w * (u + .02), y - h * dice.uniform(.12, .38))], 1.2, (*INK, 150))
    s.shape(curve((x - w * .40, y - h * .66), (x - w * .15, y - h * 1.02), (x + w * .22, y - h * .95), (x + w * .05, y - h * .80), (x - w * .2, y - h * .78), (x - w * .40, y - h * .66), n=4), (134, 152, 92), 1.8)


def land(page, s):
    """The two ways in, as seen in the fields above."""
    for (cx, cy, rx, ry) in ((560, 520, 420, 200), (2440, 520, 420, 200)):
        y, x = np.mgrid[cy - 260:cy + 260, cx - 500:cx + 500]
        far = np.hypot((x - cx) / rx, (y - cy) / ry) + cloud(x.shape, 30, .16) + cloud(x.shape, 7, .05)
        cut = page[cy - 260:cy + 260, cx - 500:cx + 500]
        laid = step(1.12, .86, far)
        tint(cut, laid * (.82 + cloud(x.shape, 24, .2) + cloud(x.shape, 3, .05)), (190, 200, 138), .95)
        tint(cut, laid * np.exp(-((far - .93) / .035) ** 2), (120, 140, 84), .35)
        tint(cut, laid * np.clip(cloud(x.shape, 18, .6), 0, 1), (150, 160, 96), .5)
    # The mouth in the North Farms.
    field(s, 210, 440, 180, 84, 10, (226, 198, 112))
    field(s, 250, 550, 165, 80, 6, (212, 176, 108))
    field(s, 760, 470, 150, 78, 14, (222, 190, 104))
    hut(s, 850, 420, 42)
    tree(s, 235, 415, 40)
    tree(s, 925, 640, 42)
    skirt = curve((330, 668), (392, 600), (430, 560), (470, 580), (560, 640), (700, 590), (762, 548), (800, 600), (862, 672), (760, 700), (580, 712), (420, 700), (330, 668), n=8)
    s.shape(skirt, (158, 170, 104), 2.6)
    hill = curve((392, 654), (428, 556), (470, 498), (512, 436), (566, 414), (604, 424), (650, 414), (700, 462), (738, 530), (770, 590), (794, 656), n=9)
    s.shape(hill + [(794, 656), (700, 684), (580, 692), (470, 682), (392, 654)], (190, 142, 96), 3.0)
    s.shape(curve((640, 420), (700, 462), (738, 530), (770, 590), (794, 656), (720, 676), (712, 600), (690, 520), (640, 420), n=8), (158, 110, 74), 0)
    for top, foot, bow in (((512, 440), (440, 640), -16), ((560, 418), (500, 520), -10), ((610, 428), (640, 520), 8), ((655, 424), (742, 640), 18), ((696, 470), (776, 648), 14)):
        mid = ((top[0] + foot[0]) / 2 + bow, (top[1] + foot[1]) / 2)
        s.line(curve(top, mid, foot, n=10), 2.0, (112, 74, 48), .8)
    for i in range(120):
        t = dice.random()
        x = 408 + 372 * t
        y = 672 - (236 * math.sin(math.pi * min(.93, max(.07, t))) ** .8) * dice.uniform(.05, .95)
        if math.hypot((x - 588) / 100, (y - 600) / 74) > 1:
            lean = (x - 590) * .07
            s.line([(x, y), (x + lean, y + dice.uniform(8, 20))], 1.3, (*INK, 165), .4)
    s.oval(588, 604, 92, 64, 0, (166, 112, 70), 2.8, .06)
    for i in range(26):
        t = i / 26 * math.tau
        s.line([(588 + math.cos(t) * 88, 604 + math.sin(t) * 60), (588 + math.cos(t) * 72, 607 + math.sin(t) * 47)], 1.5, (96, 60, 40), .6)
    s.oval(588, 610, 68, 45, 0, (84, 52, 36), 2.4, .05)
    s.oval(588, 617, 56, 35, 0, (44, 28, 22), 0, .05)
    for x, y, r in ((452, 690, 26), (738, 700, 30), (690, 712, 20), (410, 706, 18)):
        spoil(s, x, y, r)
    ant(s, 592, 648, hive.J, 1.4)
    ant(s, 520, 716, hive.F, 2.7)
    ant(s, 640, 728, hive.W, .3)
    ant(s, 846, 706, hive.F, .5)
    # The crack in the South Farms.
    field(s, 2090, 590, 170, 76, 8, (222, 190, 104))
    field(s, 2680, 450, 150, 80, -6, (214, 180, 110))
    tree(s, 2140, 520, 44)
    tree(s, 2790, 640, 40)
    for x, y, w, h in ((2300, 520, 140, 120), (2570, 510, 150, 130), (2420, 500, 150, 170), (2500, 505, 130, 150), (2250, 620, 150, 130), (2640, 620, 160, 130), (2366, 640, 130, 160), (2546, 640, 130, 165)):
        crag(s, x, y, w, h)
    for x, y in ((2230, 628), (2316, 650), (2400, 656), (2508, 656), (2590, 650), (2672, 632), (2180, 610), (2720, 616)):
        for _ in range(3):
            tuft(s, x + dice.uniform(-26, 26), y + dice.uniform(2, 18), 11)
    s.shape(curve((2436, 660), (2441, 560), (2455, 470), (2466, 560), (2478, 660), n=6), (40, 28, 24), 2.6)
    for _ in range(46):
        x, y = dice.choice([(560, 520), (2440, 520)])
        a, k = dice.uniform(0, math.tau), dice.uniform(.72, .92)
        tuft(s, x + math.cos(a) * 420 * k, y + math.sin(a) * 200 * k)


# ---------------------------------------------------------- frame and letters

def frame(s):
    brown, pale = (112, 74, 46), (214, 182, 138)
    for m, w in ((46, 3), (60, 8), (78, 2.5)):
        s.line([(m, m), (W - m, m), (W - m, H - m), (m, H - m), (m, m)], w, brown, 0)
    for sx, sy in ((0, 0), (1, 0), (0, 1), (1, 1)):
        p = lambda x, y: (W - x if sx else x, H - y if sy else y)
        s.shape([p(34, 34), p(330, 34), p(292, 92), p(118, 92), p(92, 118), p(92, 292), p(34, 330)], pale, 4, brown)
        s.shape([p(48, 48), p(296, 48), p(280, 78), p(104, 78), p(78, 104), p(78, 280), p(48, 296)], (232, 208, 166), 2.2, brown)
        for i in range(6):                # a plait along both arms
            for q in (0, 1):
                c = 120 + i * 28
                x, y = (c, 63) if q else (63, c)
                a, b = p(x, y)
                s.oval(a, b, 18 if q else 10, 10 if q else 18, 0, None, 3, 0, brown)
        a, b = p(74, 74)
        s.oval(a, b, 22, None, 0, (190, 142, 92), 3, 0, brown)
        s.shape([(a, b - 15), (a + 15, b), (a, b + 15), (a - 15, b)], (236, 214, 172), 2.2, brown)


def compass(s, x, y, r):
    brown, pale = (104, 70, 46), (236, 214, 172)
    for k, w in ((.80, 5), (.74, 2), (.50, 2), (.46, 4)):
        s.oval(x, y, r * k, None, 0, None, w, 0, brown)
    for i in range(32):
        a = i / 32 * math.tau
        s.line([(x + math.cos(a) * r * .74, y + math.sin(a) * r * .74), (x + math.cos(a) * r * .80, y + math.sin(a) * r * .80)], 2, brown, 0)
    for turn, long, wide in ((math.pi / 4, .72, .13), (0, 1.0, .15)):
        for i in range(4):
            a = turn + i * math.pi / 2 - math.pi / 2
            tip = (x + math.cos(a) * r * long, y + math.sin(a) * r * long)
            for side, paint in ((-1, (176, 124, 80)), (1, pale)):
                b = a + side * math.pi / 4
                s.shape([tip, (x + math.cos(b) * r * wide * 1.3, y + math.sin(b) * r * wide * 1.3), (x, y)], paint, 2.4, brown)
    s.oval(x, y, r * .11, None, 0, (196, 148, 98), 3, 0, brown)


def words(page, x, y, text, size, style="Bold", colour=INK, halo=(246, 230, 194), anchor="mm", soft=5):
    """Letters with the paper left clear about them, as on the other maps."""
    d = ImageDraw.Draw(page)
    f = face(size, style)
    if halo:
        for w in (soft, max(1, soft - 2)):
            d.multiline_text((x, y), text, font=f, fill=halo, anchor=anchor, stroke_width=w, stroke_fill=halo, align="center", spacing=2)
    d.multiline_text((x, y), text, font=f, fill=colour, anchor=anchor, align="center", spacing=2)


def ribbon(s, x, y, w, h):
    pale, dark, brown = (240, 220, 178), (206, 170, 120), (104, 70, 46)
    for side in (-1, 1):
        s.shape([(x + side * (w - 40), y - h * .30), (x + side * (w + 96), y - h * .30), (x + side * (w + 62), y + h * .20), (x + side * (w + 96), y + h * .72), (x + side * (w - 40), y + h * .72)], dark, 3.4, brown)
        s.shape([(x + side * (w - 40), y + h * .72), (x + side * w, y + h * .5), (x + side * (w - 40), y + h * .5)], (140, 100, 64), 3, brown)
    s.shape([(x - w, y - h * .5), (x + w, y - h * .5), (x + w, y + h * .5), (x - w, y + h * .5)], pale, 4, brown)
    s.line([(x - w + 14, y - h * .5 + 12), (x + w - 14, y - h * .5 + 12)], 1.8, brown, 0)
    s.line([(x - w + 14, y + h * .5 - 12), (x + w - 14, y + h * .5 - 12)], 1.8, brown, 0)


def seal(s, x, y, hidden):
    s.oval(x, y, 27, None, 0, (222, 208, 236) if hidden else (250, 236, 200), 3.4, .015)
    s.oval(x, y, 21.5, None, 0, None, 1.5, .01)


def main():
    out = HERE / "docs/art/concepts/maps/redjaw-hive.jpg"
    for word in sys.argv[1:]:
        if word.startswith("--out="):
            out = Path(word[6:])
    global decks
    decks = {n: hive.Deck(n, hive.DECKS[n]) for n in SHEETS}
    # Paper.
    page = np.ones((H, W, 3), np.float32) * (np.array((244, 228, 194), np.float32) / 255)
    tint(page, np.clip(cloud((H, W), 160, .5) + .3, 0, 1), (226, 196, 146), .40)
    tint(page, np.clip(cloud((H, W), 45, .5), 0, 1), (222, 192, 144), .26)
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    rim = np.minimum(np.minimum(x, W - x), np.minimum(y, H - y)) + cloud((H, W), 60, 34)
    tint(page, step(210, 0, rim), (186, 138, 88), .55)
    s = Sheet(W, H)
    for name in SHEETS:
        inside, far, at = lay_wash(page, name)
        for seam in decks[name].plan["seams"].values():          # tunnels go on into the dark
            a, into = seam[1], seam[2]
            sx, sy = spot(name, *a)
            cut = (slice(max(0, int(sy) - 90), int(sy) + 90), slice(max(0, int(sx) - 90), int(sx) + 90))
            yy, xx = np.mgrid[cut]
            beyond = (xx - sx) * into[0] - (yy - sy) * into[1]
            beyond = np.where(np.abs((xx - sx) * into[1] + (yy - sy) * into[0]) < 7 * K, beyond, -99)
            beyond = np.where(beyond < 14 * K, beyond, -99)
            ins = inside[cut[0].start - at[1]:cut[0].stop - at[1], cut[1].start - at[0]:cut[1].stop - at[0]]
            h, w = min(ins.shape[0], yy.shape[0]), min(ins.shape[1], yy.shape[1])
            tint(page[cut][:h, :w], (step(-26, 22, beyond)[:h, :w] * (ins[:h, :w] > 0)).astype(np.float32), (70, 48, 34), .85)
        wall_ink(s, name, inside, far, at)
        if name == "Brood":
            comb(s, name, inside, at)
        furnish(s, name)
    land(page, s)
    frame(s)
    compass(s, 1500, 548, 158)
    ribbon(s, 1500, 232, 520, 150)
    for name, (at, title, _) in SHEETS.items():
        for key, seam in decks[name].plan["seams"].items():
            seal(s, *doorway(s, name, seam), key in ("CrackBelow",))
    seal(s, 300, 296, False)
    seal(s, 2150, 270, True)
    legend(s)
    # Together, with the tooth of the paper over all of it.
    ink = np.asarray(s.im.resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    a = ink[..., 3:] * (.94 + cloud((H, W), 2.2, .05)[..., None])
    page = page * (1 - a) + ink[..., :3] * a
    im = Image.fromarray((np.clip(page, 0, 1) * 255).astype(np.uint8))
    letter(im)
    page = np.asarray(im).astype(np.float32) / 255
    tooth = 1 + cloud((H, W), 1.2, .020) + cloud((H, W), 5, .014)
    for at, across in ((W // 2, 1), (H // 3, 0), (2 * H // 3, 0)):              # where it was folded
        line = np.abs((x if across else y) - at - cloud((H, W), 120, 3))
        tooth = tooth - .10 * np.exp(-(line / 1.8) ** 2) + .035 * np.exp(-((line - 7) / 5) ** 2)
    page = np.clip(page * tooth[..., None], 0, 1)
    im = Image.fromarray((page * 255).astype(np.uint8))
    out.parent.mkdir(parents=True, exist_ok=True)
    im.save(out, quality=86, optimize=True, subsampling=0)
    print(out, im.size, out.stat().st_size // 1024, "KB")


LIVES = [(hive.F, "forager"), (hive.W, "worker"), (hive.S, "scout"), (hive.J, "warrior"), (hive.M, "maw"), (hive.G, "guard"), (hive.D, "warden")]
THINGS = [(larder, "stores"), (fungus, "fungus bed"), (resin, "resin"), (amber, "amber"), (eggs, "eggs"), (husk, "shed skins"), (lantern, "old camp")]


def legend(s):
    brown = (104, 70, 46)
    s.shape([(1060, 3742), (2830, 3742), (2830, 4356), (1060, 4356)], (246, 230, 194), 4, brown)
    s.line([(1074, 3756), (2816, 3756), (2816, 4342), (1074, 4342), (1074, 3756)], 1.8, brown, 0)
    for i, (kind, _) in enumerate(LIVES):
        ant(s, 1176 + i * 246, 3900, kind, -.35)
    for i, (what, _) in enumerate(THINGS):
        what(s, 1176 + i * 246, 4056, 30)
    seal(s, 1140, 4222, False)
    seal(s, 1140, 4290, True)
    # A hundred metres.
    x, y = 2330, 4286
    for i in range(4):
        s.shape([(x + i * 25 * K, y), (x + (i + 1) * 25 * K, y), (x + (i + 1) * 25 * K, y + 13), (x + i * 25 * K, y + 13)], (92, 62, 42) if i % 2 == 0 else (244, 226, 188), 2)


def letter(im):
    cream = (250, 236, 202)
    words(im, 1500, 230, "The Redjaw Hive", 116, halo=None, colour=(74, 44, 28))
    words(im, 1500, 368, "N", 46, halo=cream)
    words(im, 606, 296, "The mouth, North Farms", 46, halo=cream)
    words(im, 2446, 270, "The crack, South Farms", 46, halo=cream)
    words(im, 300, 295, "1", 34, halo=None)
    words(im, 2150, 269, "10", 32, halo=None)
    for name, (at, title, under) in SHEETS.items():
        x, y = at[0] + tall(name) * K / 2, at[1] - 26
        if name == "OldCut":
            words(im, x, y + 16, title, 66, halo=cream, colour=(84, 48, 30))
        else:
            words(im, x, y - 40, title, 78, halo=cream, colour=(84, 48, 30), soft=7)
            words(im, x, y + 12, under, 34, "Italic", halo=cream)
        for room, r in decks[name].plan["chambers"].items():
            text = NAMES.get(room)
            if text is None:
                text = "".join(" " + c if c.isupper() and i else c for i, c in enumerate(room))
            if not text:
                continue
            cx, cy = spot(name, r[0], r[1])
            great = room in ("QueensChamber", "EggChamber", "GreatGarden", "Muster")
            drop = (r[2] + 2.6) * K
            words(im, cx, cy + drop + (10 if not great else 26), text, 44 if great else 32, halo=cream, soft=5)
        for key, seam in decks[name].plan["seams"].items():
            px, py = doorway(None, name, seam)
            words(im, px, py - 1, str(DOORS[key]), 34 if DOORS[key] < 10 else 32, halo=None)
        for way in decks[name].plan.get("ways", []):
            px, py = spot(name, *way[1])
            words(im, px + 10, py - 78, "a fall of earth,\npathfinders only", 28, "BoldItalic", (92, 60, 120), cream)
    for i, (_, name) in enumerate(LIVES):
        words(im, 1176 + i * 246, 3964, name, 34, "Italic", halo=None)
    for i, (_, name) in enumerate(THINGS):
        words(im, 1176 + i * 246, 4122, name, 34, "Italic", halo=None)
    words(im, 1945, 3806, "Who lives there, and what they keep", 44, halo=None, colour=(84, 48, 30))
    words(im, 1140, 4222, "2", 34, halo=None)
    words(im, 1140, 4290, "10", 32, halo=None)
    words(im, 1190, 4222, "The same number on two floors is the same doorway.", 36, "Italic", halo=None, anchor="lm")
    words(im, 1190, 4290, "Only pathfinders find this way in.", 36, "Italic", halo=None, anchor="lm")
    words(im, 2505, 4256, "100 metres", 34, "Italic", halo=None)


if __name__ == "__main__":
    main()
