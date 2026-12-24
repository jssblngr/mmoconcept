"""What women wear in their hair: the picture they share and the small pieces they are put together from.

    python3 tools/looks/hair_ornaments.py       # game/art/painted/ornaments/sheet.png and pieces.glb

Everything is painted and shaped by this script. game/ornament.gd puts the pieces together at the places
hair_places.py finds on each hairstyle. A piece looks along +z, stands along +y and is in metres on a
human head. Needs numpy, scipy and Pillow."""
import json, struct
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

OUT = Path(__file__).resolve().parents[2] / "game/art/painted/ornaments"
SIZE, UP = 512, 4
SHEET = {"petal": (0, 0, 96, 128), "heart": (96, 0, 64, 64), "white": (160, 0, 64, 64), "blue": (224, 0, 64, 64), "pink": (288, 0, 64, 64), "leaf": (96, 64, 64, 128), "leaves": (160, 64, 128, 96),
         "gold": (0, 480, 512, 32), "stone": (352, 0, 64, 64), "weave": (0, 440, 512, 40), "ribbon": (416, 0, 96, 128), "comb": (288, 64, 128, 128), "silver": (0, 416, 512, 24),
         "drop": (0, 192, 48, 64), "drop2": (48, 192, 48, 64), "sprung": (96, 192, 48, 96), "disc": (144, 192, 96, 96), "ear": (240, 192, 64, 160), "feather": (304, 192, 72, 216), "berry": (376, 192, 32, 32), "bead": (408, 192, 64, 32), "ring": (408, 224, 64, 32)}
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255.


class Tile:
    """A patch of the sheet, painted large. u runs -1..1 across, v 0..1 down."""
    def __init__(self, name, seed):
        self.w, self.h = (n * UP for n in SHEET[name][2:]); self.rng = np.random.default_rng(seed); self.name = name
        self.y, self.x = np.mgrid[0:self.h, 0:self.w].astype(float) + .5; self.u = self.x / self.w * 2 - 1; self.v = self.y / self.h
        self.c = np.zeros((self.h, self.w, 3)); self.a = np.zeros((self.h, self.w))

    def noise(self, sx, sy=None):
        n = ndimage.gaussian_filter(self.rng.normal(size=(self.h, self.w)), (sy or sx, sx), mode="wrap"); return n / n.std()

    def lay(self, inside, color, value=1.):
        """Paint over. inside: 0..1. value: light, a number or a map."""
        k = np.clip(inside, 0, 1); new = np.clip(np.asarray(color) * np.asarray(value * np.ones_like(k))[..., None], 0, 1); a = k + self.a * (1 - k)
        self.c = np.where(a[..., None] > 1e-5, (new * k[..., None] + self.c * (self.a * (1 - k))[..., None]) / np.maximum(a, 1e-5)[..., None], self.c); self.a = a

    def edge(self, d, soft=1.6): return np.clip(d / soft * self.w / 2 + .5, 0, 1)          # d in half widths, positive inside

    def onto(self, sheet):
        x, y, w, h = SHEET[self.name]; k = lambda m: m.reshape(h, UP, w, UP, *m.shape[2:]).mean((1, 3)); A = k(self.a); C = k(self.c * self.a[..., None]) / np.maximum(A, 1e-4)[..., None]
        near = ndimage.distance_transform_edt(A < .03, return_distances=False, return_indices=True); sheet[y:y + h, x:x + w, :3] = C[near[0], near[1]]; sheet[y:y + h, x:x + w, 3] = A


def petal():
    """One petal of a poppy, its foot at the bottom."""
    t = Tile("petal", 1); v = 1 - t.v; wide = .16 + .80 * step(0, .62, v) * (1 - step(.66, 1.02, v) ** 2.2); top = .93 + .035 * np.sin(t.u * 7 + 1) + .02 * np.sin(t.u * 15)
    d = np.minimum(wide - np.abs(t.u), (top - v) * 1.6); veins = np.sin((t.u / np.maximum(wide, .1)) * 17 + .6 * t.noise(26, 70)); light = .80 + .30 * step(.1, .9, v) + .05 * veins + .06 * t.noise(9, 30) - .16 * np.abs(t.u / np.maximum(wide, .1)) ** 3
    t.lay(t.edge(d), rgb("d8452c"), light); t.lay(t.edge(d) * step(.86, 1., v + .10 * np.abs(t.u)) * .55, rgb("f08a5a"), 1.); t.lay(t.edge(d) * step(.34, .10, v), rgb("3a1016"), 1.); return t


def round_flower(name, seed, petals, color, tip, heart, notch=.0, fat=1.):
    t = Tile(name, seed); X, Y = t.u, t.v * 2 - 1; r = np.hypot(X, Y); th = np.arctan2(Y, X); wob = seed * .7
    for layer, (turn, reach, dim) in enumerate(((.5, .93, .80), (0., .88, 1.))):
        k = (th / (2 * np.pi) * petals + turn + wob) % 1 * 2 - 1; along = np.clip(r / reach, 0, 1.2); half = fat * np.sqrt(np.clip(np.sin(np.clip(along, 0, 1) * np.pi * .84 + .32), 0, 1)) * .98
        d = np.minimum((half - np.abs(k)) * r * np.pi / petals, reach * (1 - notch * (1 - np.abs(k))) - r); light = dim * (.74 + .34 * along - .10 * k ** 2 + .05 * np.sin(k * 9) + .03 * t.noise(8))
        t.lay(t.edge(d), rgb(color) * (1 - step(.5, 1., along))[..., None] + rgb(tip) * step(.5, 1., along)[..., None], light)
    dots = .5 + .5 * np.sin(X * 60) * np.sin(Y * 60); t.lay(t.edge(.25 - r), rgb(heart), .78 + .30 * dots - .25 * np.clip(Y + X * .4, -1, 1)); return t


def heart():
    """The dark eye of the poppy, ringed with yellow."""
    t = Tile("heart", 5); X, Y = t.u, t.v * 2 - 1; r = np.hypot(X, Y); th = np.arctan2(Y, X)
    t.lay(t.edge(.93 + .06 * np.sin(th * 23) - r), rgb("e8b83a"), .75 + .35 * (.5 + .5 * np.sin(th * 23 + r * 9))); t.lay(t.edge(.60 - r), rgb("2c1418"), 1.); t.lay(t.edge(.42 - r), rgb("6d7d3a"), .8 + .5 * np.clip(-(X + Y) * .8, -1, 1)); return t


def leaf():
    t = Tile("leaf", 6); v = 1 - t.v; wide = .88 * np.sin(np.clip(v, 0, 1) ** .8 * np.pi) ** .85; d = wide - np.abs(t.u + .06 * np.sin(v * 5)); rib = np.abs(((v * 7 - np.abs(t.u) * 2.2) % 1) - .5)
    t.lay(t.edge(d), rgb("5f7d38"), .70 + .22 * v + .22 * (t.u < 0) + .30 * rib - .10 + .05 * t.noise(8)); t.lay(t.edge(np.minimum(d, .055 - np.abs(t.u))), rgb("93a45a"), .95); return t


def leaves():
    """Three small leaves on a twig, lying along it."""
    t = Tile("leaves", 7); A = t.w / t.h; X, Y = t.u * A, t.v * 2 - 1
    for cx, cy, an, L, tone in ((-.55, .28, 2.55, .95, .80), (.10, -.30, -.35, .98, .92), (.55, .32, .42, .88, 1.06), (-.42, -.28, -2.7, .80, .98)):
        ca, sa = np.cos(an), np.sin(an); p, q = (X - cx) * ca + (Y - cy) * sa, -(X - cx) * sa + (Y - cy) * ca; s = np.clip((p + L * .5) / L, 0, 1); d = np.minimum(.34 * np.sin(s ** .8 * np.pi) - np.abs(q), np.minimum(p + L * .5, L * .5 - p) * 2)
        t.lay(t.edge(d), rgb("5f7d38"), tone * (.78 + .26 * (q < 0) + .06 * np.sin(p * 40))); t.lay(t.edge(np.minimum(d, .03 - np.abs(q))), rgb("a9b86a"), 1.)
    return t


def gold():
    """A band of worked gold: a twisted cord above and below, and waves chased between them. Repeats along."""
    t = Tile("gold", 8); v = t.v * 2 - 1; n = 32; ph = t.x / t.w * n * 2 * np.pi; body = .62 + .30 * np.exp(-((v + .28) / .22) ** 2) - .12 * step(.3, .8, v)
    wave = np.abs(v - .30 * np.sin(ph * .5)) ; s = body - .32 * np.exp(-((wave - .02) / .07) ** 2) + .26 * np.exp(-((wave + .0 - .12) / .06) ** 2)
    cord = np.abs(np.abs(v) - .82) < .17; s = np.where(cord, .52 + .46 * np.sin(ph * 2 + np.sign(v) * v * 9) ** 2, s); s = s - .30 * np.exp(-((np.abs(v) - .62) / .035) ** 2)
    t.lay(np.ones_like(v), rgb("e3b45a"), np.clip(s + .03 * t.noise(5), .2, 1.15)); return t


def stone():
    """A drop of sea-green glass in a gold rim."""
    t = Tile("stone", 9); X, Y = t.u, t.v * 2 - 1; r = np.hypot(X, Y); t.lay(t.edge(.97 - r), rgb("e3b45a"), .72 + .38 * np.clip(-(X + Y), -1, 1)); t.lay(t.edge(.78 - r), rgb("1c3f3c"), 1.)
    t.lay(t.edge(.70 - r), rgb("2f8f86"), .62 + .55 * step(-.6, .9, X * .5 + Y)); t.lay(t.edge(.17 - np.hypot(X + .26, Y + .32)) * .9, rgb("effff8"), 1.); return t


def weave():
    """A woven headband: madder, with a cream zigzag between two gold lines. Repeats along."""
    t = Tile("weave", 10); v = t.v * 2 - 1; n = 24; ph = (t.x / t.w * n) % 1; zig = np.abs(np.abs(ph - .5) * 2 - .5) * 1.0; c = np.broadcast_to(rgb("9c2f2a"), (t.h, t.w, 3)).copy(); d = np.abs(v - (zig * 1.5 - .37)); lay = lambda k, col: c.__setitem__(slice(None), c * (1 - k[..., None]) + rgb(col) * k[..., None])
    lay(step(.17, .11, d), "ecdcb4"); lay(step(.09, .05, np.abs(np.abs(v) - .68)), "dca63c"); lay(step(.88, .93, np.abs(v)), "5a1a1c"); thread = .90 + .10 * np.sin(t.x * .9) * np.sin(t.y * .9) + .04 * t.noise(3) - .10 * v * v
    t.lay(np.ones_like(v), c, thread); return t


def ribbon():
    """Woven wool ribbon, a dull blue, its threads showing and a darker line along either edge."""
    t = Tile("ribbon", 11); fold = np.sin(t.u * 4.2 + .8) * .5 + np.sin(t.u * 9 + t.v * 1.6) * .22; edge = step(.74, .80, np.abs(t.u)) * step(.96, .90, np.abs(t.u)); x, y = t.x / t.w * 96, t.v * 128
    thread = .10 * np.sin(x * 2 * np.pi / 4.2) * np.sin(y * 2 * np.pi / 4.2) + .05 * np.sin(y * 2 * np.pi / 2.1 + np.sin(x * .8))
    t.lay(np.ones_like(t.u), rgb("6a9fbd") * (1 - edge)[..., None] + rgb("3f6a86") * edge[..., None], .92 + .15 * fold + thread + .05 * t.noise(6, 40)); return t


def comb():
    """Carved from bone: a high back of three waves with a round window in each, over a row of teeth."""
    t = Tile("comb", 12); x, y = t.u, 1 - t.v; crest = .60 + .32 * np.exp(-(x / .30) ** 2) + .20 * np.exp(-((np.abs(x) - .58) / .20) ** 2); d = np.minimum(crest - y, .96 - np.abs(x)); teeth = (np.abs((x * 6.5) % 1 - .5) < .27) & (np.abs(x) < .90); inside = np.where(y < .30, np.where(teeth, .3, -.3), d)
    holes = np.minimum.reduce([np.hypot(x - cx, y - cy) - r for cx, cy, r in ((0, .70, .12), (-.56, .58, .085), (.56, .58, .085), (-.28, .52, .055), (.28, .52, .055))]); inside = np.minimum(inside, holes)
    line = np.exp(-((d - .10) / .022) ** 2) + np.exp(-((holes - .055) / .018) ** 2) + np.exp(-((y - .34) / .014) ** 2); t.lay(t.edge(inside), rgb("efe2c0"), .96 - .34 * np.clip(line, 0, 1) + .07 * np.clip(-(x * .3 - y + .6), -1, 1) + .035 * t.noise(5, 30)); return t


def silver():
    t = Tile("silver", 13); v = t.v * 2 - 1; t.lay(np.ones_like(v), rgb("d5dde2"), .52 + .46 * np.exp(-((v + .30) / .25) ** 2) - .20 * step(.4, .9, v) + .10 * np.sin(t.x / t.w * 2 * np.pi * 64 + v * 3)); return t


def sprung():
    """A leaf beaten out of silver."""
    t = Tile("sprung", 14); v = 1 - t.v; wide = .86 * np.sin(np.clip(v * .96 + .02, 0, 1) ** .75 * np.pi) ** .8; d = wide - np.abs(t.u); vein = np.abs(((v * 6 - np.abs(t.u) * 1.8) % 1) - .5)
    t.lay(t.edge(d), rgb("55636f"), 1.); t.lay(t.edge(d - .13), rgb("dbe4e8"), .66 + .30 * (t.u < 0) + .24 * vein - .08 + .10 * v); t.lay(t.edge(np.minimum(d, .08 - np.abs(t.u))), rgb("5f6d78"), 1.); return t


def drop(name, seed, color, light):
    """Sea glass, worn soft, in a loop of wire."""
    t = Tile(name, seed); X, Y = t.u, (t.v * 2 - 1) * t.h / t.w; r = np.hypot(X, (Y - .30) * (1 - .22 * np.clip(-(Y - .3), 0, 1))); t.lay(t.edge(.14 - np.abs(np.hypot(X, Y + .98) - .20)), rgb("e3b45a"), 1.); d = .90 - r
    t.lay(t.edge(d), rgb(color), .62 + .60 * step(-.7, 1.1, X * .4 + Y)); t.lay(t.edge(.26 - np.hypot(X + .30, (Y - .02) * .8)) * .75, rgb(light), 1.); return t


def disc():
    """A gold boss like the brooch at the shoulder: a wheel of eight, hammered, in a corded rim."""
    t = Tile("disc", 17); X, Y = t.u, t.v * 2 - 1; r = np.hypot(X, Y); th = np.arctan2(Y, X); s = .60 + .28 * (np.abs(r - .86) < .085) * (.55 + .45 * np.sin(th * 40)) - .30 * np.exp(-((r - .74) / .03) ** 2) + .40 * (np.cos(th * 8) * .5 + .5) ** 5 * (r < .70) * step(.16, .26, r) + .34 * step(.20, .14, r) - .3 * np.exp(-((r - .22) / .025) ** 2)
    t.lay(t.edge(.97 - r), rgb("e6b858"), s + .20 * np.clip(-(X + Y) * .7, -1, 1) + .05 * t.noise(5)); return t


def ear():
    """An ear of barley, its beard spread at the top."""
    t = Tile("ear", 18); v = 1 - t.v; H = t.h / t.w
    for k in range(-6, 7): x = t.u - (k / 6) * .82 * step(.36, 1.0, v) - k * .012; t.lay(t.edge(np.minimum(.030 * (1.15 - v) + .012, .03) - np.abs(x)) * (v > .34) * (v < 1 - .010 * k * k * .5), rgb("e3c478"), .92)
    t.lay(t.edge(.05 - np.abs(t.u)) * (v < .30), rgb("a99a4e"), .95)
    for i in range(9):
        for sd in (-1, 1, 0):
            cy = .16 + i * .050 + .022 * (sd == 0); cx = sd * .27 * (1 - .07 * i); a = -sd * .5; X, Y = t.u - cx, (v - cy) * H * 2; p, q = X * np.cos(a) - Y * np.sin(a), X * np.sin(a) + Y * np.cos(a); d = 1 - np.hypot(p / .19, q / .20); t.lay(np.clip(d * 6, 0, 1), rgb("dba942"), .70 + .42 * np.clip(d, 0, 1) + .14 * (p < 0))
    return t


def feather():
    """A cock pheasant's, from the tail: long, russet and gold, barred with dark brown. Its foot is bound in green."""
    t = Tile("feather", 19); v = 1 - t.v; x = t.u + .10 * np.sin(v * 2.6); wide = np.interp(v, [0, .12, .22, .60, .86, 1.], [.05, .06, .46, .62, .40, .02]); nick = .10 * (np.sin(v * 41 + np.sign(x) * 2) > .93); d = wide * (1 - nick) - np.abs(x); barb = .92 + .09 * np.sin((v * 1.0 - np.abs(x) * .22) * 190)
    dark = np.clip(.92 * step(.55, .85, np.sin((v - np.abs(x) * .10) * 52)) * (v > .22), 0, 1); gold_ = step(.30, .0, np.abs(x))[..., None]; t.lay(t.edge(d), (rgb("b8602a") * (1 - gold_) + rgb("e0a850") * gold_) * (1 - dark)[..., None] + rgb("3a2218") * dark[..., None], barb - .10 * (x > 0)); t.lay(t.edge(.05 - np.abs(x)) * (v < .95), rgb("f0d8a0"), 1.); t.lay(t.edge(.17 - np.abs(x)) * (v > .03) * (v < .17), rgb("3f7a3c"), .75 + .3 * np.sin(v * 230)); return t


def berry():
    t = Tile("berry", 20); X, Y = t.u, t.v * 2 - 1; r = np.hypot(X, Y); t.lay(t.edge(.92 - r), rgb("c22a26"), .62 + .55 * np.clip(-(X + Y) * .7 + .2, -.5, 1)); t.lay(t.edge(.18 - np.hypot(X + .3, Y + .35)), rgb("ffd9c8"), 1.); return t


def band_of(name, seed, color, lines=0):
    """What goes round a bead or a ring: light from above, dark at its ends."""
    t = Tile(name, seed); v = t.v * 2 - 1; s = .58 + .52 * np.exp(-((v + .30) / .24) ** 2) - .30 * step(.45, 1., np.abs(v)); s = s - .28 * np.exp(-((np.abs(v) - .55) / .06) ** 2) * lines; t.lay(np.ones_like(v), rgb(color), s + .04 * t.noise(4)); return t


def paint():
    sheet = np.zeros((SIZE, SIZE, 4))
    for t in (petal(), heart(), round_flower("white", 2, 9, "e9e2cc", "fbf6e6", "e2a62c"), round_flower("blue", 3, 5, "4a63b8", "7f9ae0", "f0d060", notch=.10, fat=1.1), round_flower("pink", 4, 6, "c8487c", "ef9ab8", "f3dc7a", notch=.06), leaf(), leaves(), gold(), stone(), weave(), ribbon(), comb(), silver(), sprung(),
              drop("drop", 15, "3fa39a", "e8fff8"), drop("drop2", 16, "3a6fa8", "e2f0ff"), disc(), ear(), feather(), berry(), band_of("bead", 21, "38b4d0"), band_of("ring", 22, "ecc060", 1)): t.onto(sheet)
    OUT.mkdir(parents=True, exist_ok=True); Image.fromarray((np.clip(sheet, 0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(OUT / "sheet.png", optimize=True); print("sheet.png %.0f KB" % ((OUT / "sheet.png").stat().st_size / 1024))


# ---- the pieces

unit = lambda v: np.asarray(v, float) / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


class Piece:
    def __init__(self): self.V, self.N, self.U, self.S, self.T = [], [], [], [], []

    def grid(self, at, tile, m, n, shade=1.):
        """A patch m by n: at(a, b) gives a point and the way it faces, a and b from 0 to 1 across and up."""
        k = len(self.V); x, y, w, h = SHEET[tile]
        for j in range(n + 1):
            for i in range(m + 1):
                p, q = at(i / m, j / n); self.V.append(p); self.N.append(unit(q)); self.S.append(shade(i / m, j / n) if callable(shade) else shade); self.U.append(((x + 1 + (w - 2) * i / m) / SIZE, (y + 1 + (h - 2) * (1 - j / n)) / SIZE))
        for j in range(n):
            for i in range(m): a = k + j * (m + 1) + i; b, c, d = a + 1, a + m + 1, a + m + 2; self.T += [[a, b, d], [a, d, c]] if (i + j) % 2 else [[a, b, c], [b, d, c]]

    def arrays(self): return tuple(np.array(q, float) for q in (self.V, self.N, self.U, self.S)) + (np.array(self.T, int),)


def bloom(p, tile, size, dome=.25, at=(0, 0, 0), turn=0.):
    """A small flower on a card, its middle standing out."""
    ca, sa = np.cos(turn), np.sin(turn)
    def f(a, b): x, y = (a - .5) * 2, (b - .5) * 2; r2 = min(x * x + y * y, 2.); u, w = x * ca - y * sa, x * sa + y * ca; return np.array(at) + np.array([u, w, 0]) * size / 2 + [0, 0, dome * size * (.5 - r2 * .5)], np.array([u * .9, w * .9, 1.])
    p.grid(f, tile, 2, 2)


def poppy():
    """An open poppy, 7 cm across."""
    p = Piece(); rng = np.random.default_rng(4)
    for ring, (n, reach, tilt, wide, lift, dim) in enumerate(((5, .040, .42, .040, .0, .92), (4, .031, .95, .033, .003, 1.06))):
        for k in range(n):
            an = 2 * np.pi * (k + .5 * ring) / n + rng.normal(0, .06); r_ = np.array([np.cos(an), np.sin(an), 0]); sd = np.array([-np.sin(an), np.cos(an), 0]); reach_ = reach * rng.uniform(.93, 1.07)
            def f(a, b): bend = tilt + .75 * (1 - b) - .55 * b * b; out = b * reach_; return r_ * out * np.cos(tilt * .8) + sd * (a - .5) * wide * (1.05 if b else .6) + np.array([0, 0, lift + out * np.sin(tilt * .8) - .010 * b * b + .0045 * (2 * a - 1) ** 2 * b]), np.array([0, 0, 1.]) * .8 - r_ * np.sin(bend) * .7 + sd * (a - .5) * .5
            p.grid(f, "petal", 2, 2, shade=lambda a, b, dim=dim: dim * (.72 + .30 * b))
    bloom(p, "heart", .022, .30, at=(0, 0, .0095))
    return p


def stem():
    """The poppy's two leaves, lying on the hair behind it: one back along the head, one down toward the ear."""
    p = Piece()
    for an, L, wide in ((.35, .064, .030), (-1.15, .052, .026)):
        r_ = np.array([np.cos(an), np.sin(an), 0]); sd = np.array([-np.sin(an), np.cos(an), 0]); p.grid(lambda a, b: (r_ * (.004 + b * L) + sd * (a - .5) * wide + np.array([0, 0, .001 - .010 * b * b + .004 * abs(2 * a - 1)]), np.array([0, 0, 1.]) + sd * (a - .5) * .8 + r_ * b * .4), "leaf", 2, 3, shade=lambda a, b: .80 + .22 * b)
    return p


def small(tile, size):
    p = Piece(); bloom(p, tile, size); return p


def sprig():
    """Leaves that lie along a wreath between its flowers."""
    p = Piece(); p.grid(lambda a, b: (np.array([(a - .5) * .050, (b - .5) * .034, .004 - .010 * (2 * a - 1) ** 2]), np.array([(a - .5), (b - .5), 1.])), "leaves", 2, 1, shade=.96); return p


def gem():
    """The stone at the front of a circlet, and the gold that rises to it."""
    p = Piece()
    def f(a, b):
        x, y = (a - .5) * 2, (b - .5) * 2; k = max(abs(x), abs(y)); q = np.hypot(x, y); u, w = (x * k / q, y * k / q) if q else (0., 0.); up = np.sqrt(max(1 - .86 * k * k, 0)); return np.array([u * .0145, w * .0145, .0095 * up - .003]), np.array([u, w, .35 + up])
    x, y, w, h = SHEET["stone"]; m = 4; p.grid(f, "stone", m, m)
    # Its picture is round and so is the piece now: read it as far out as the point lies.
    for i, (v, _) in enumerate(zip(p.V, p.U)): p.U[i] = ((x + w * (.5 + v[0] / .0145 * .485)) / SIZE, (y + h * (.5 - v[1] / .0145 * .485)) / SIZE)
    return p


def high_comb():
    """The comb: 10 cm across, bent to the head, its teeth in the hair and its back standing 3 cm out of it."""
    p = Piece(); p.grid(lambda a, b: (np.array([np.sin((a - .5) * 1.25) * .088, (b - .40) * .070, (np.cos((a - .5) * 1.25) - 1) * .088 - .009 * b]), np.array([np.sin((a - .5) * 1.25), .15, np.cos((a - .5) * 1.25)])), "comb", 6, 3); p.pale = 1.; return p


def loops():
    """A flat bow: two loops lying to either side, each folded back under itself, and the knot between them."""
    p = Piece()
    for sd in (1., -1.):
        def f(a, b): out = np.sin(b * np.pi) ** .85; fore = np.cos(b * np.pi); wide = .011 + .032 * out; return np.array([sd * .060 * out, (a - .5) * wide + .007 * out + .003 * fore * out, .0065 + .0055 * fore + .0030 * out]), np.array([sd * (.35 - .5 * out * (fore < 0)), (a - .5) * .9, 1. if fore > -.2 else -1.])
        p.grid(f, "ribbon", 2, 8, shade=lambda a, b: (.62 + .40 * np.sin(b * np.pi)) * (1. if b < .55 else .72) * (1.04 - .16 * abs(2 * a - 1)))
    p.grid(lambda a, b: (np.array([np.cos((a - .5) * 3.0 + np.pi / 2) * .0100, (b - .5) * .020, .006 + np.sin((a - .5) * 3.0 + np.pi / 2) * .0095]), np.array([-(a - .5) * 1.6, 0, 1.])), "ribbon", 4, 1, shade=1.02); return p


def standing(tile, wide, tall, back=.0, bend=.0, m=2, n=3, shade=1.):
    """Something that stands up from its foot: a leaf, a feather, an ear of barley."""
    p = Piece(); p.grid(lambda a, b: (np.array([(a - .5) * wide, b * tall, back * b * tall + bend * b * b * tall - .10 * wide * (2 * a - 1) ** 2]), np.array([(a - .5) * .9, .1, 1.])), tile, m, n, shade); return p


def hanging(tile, wide, tall):
    p = Piece(); p.grid(lambda a, b: (np.array([(a - .5) * wide, (b - 1) * tall, .10 * wide * (1 - (2 * a - 1) ** 2) + .002]), np.array([(a - .5) * 1.1, .1, 1.])), tile, 2, 1); return p


def boss():
    """A domed gold disc, 5 cm across."""
    p = Piece(); R = .026; m = 5
    def f(a, b): x, y = (a - .5) * 2, (b - .5) * 2; k = max(abs(x), abs(y)); q = np.hypot(x, y); u, w = (x * k / q, y * k / q) if q else (0., 0.); return np.array([u * R, w * R, .012 * (1 - k * k) - .002]), np.array([u * .9, w * .9, .8])
    p.grid(f, "disc", m, m); x, y, w, h = SHEET["disc"]
    for i, v in enumerate(p.V): p.U[i] = ((x + w * (.5 + v[0] / R * .485)) / SIZE, (y + h * (.5 - v[1] / R * .485)) / SIZE)
    return p


def bead(tile, long_=1., fat=1.18, sides=8):
    """A bead round a plait of radius 1, which is along y: put() stretches it to fit."""
    p = Piece(); p.grid(lambda a, b: (np.array([np.sin(a * 2 * np.pi) * fat * (1 - .16 * (2 * b - 1) ** 2), (b - .5) * 2 * long_, np.cos(a * 2 * np.pi) * fat * (1 - .16 * (2 * b - 1) ** 2)]), np.array([np.sin(a * 2 * np.pi), (b - .5) * .8, np.cos(a * 2 * np.pi)])), tile, sides, 2); return p


PIECES = {"poppy": poppy, "stem": stem, "white": lambda: small("white", .036), "blue": lambda: small("blue", .030), "pink": lambda: small("pink", .034), "sprig": sprig, "gem": gem, "comb": high_comb, "bow": loops,
          "silver": lambda: standing("sprung", .027, .048, back=.04, bend=-.34, n=3), "drop": lambda: hanging("drop", .021, .029), "drop2": lambda: hanging("drop2", .018, .025), "boss": boss, "barley": lambda: standing("ear", .040, .105, bend=.12), "feather": lambda: standing("feather", .040, .200, bend=.24, n=5),
          "berry": lambda: small("berry", .015), "daisy": lambda: small("white", .040), "bead": lambda: bead("bead", .85, 1.32), "ring": lambda: bead("ring", .62, 1.26)}


def write(path):
    """One mesh for each piece, by name. Vertex colour: red is its shade, green whether it takes light from above on either side."""
    out = bytearray(); views, accs, meshes, nodes = [], [], [], []
    def add(arr, kind, comp, target, norm=False, bounds=False):
        while len(out) % 4: out.append(0)
        views.append({"buffer": 0, "byteOffset": len(out), "byteLength": arr.nbytes, "target": target}); out.extend(arr.tobytes()); accs.append({"bufferView": len(views) - 1, "componentType": comp, "count": len(arr), "type": kind, **({"normalized": True} if norm else {}), **({"min": [float(x) for x in arr.min(0)], "max": [float(x) for x in arr.max(0)]} if bounds else {})}); return len(accs) - 1
    for name, make in PIECES.items():
        p = make(); V, N, U, S, T = p.arrays(); c = np.clip(S / 1.5, 0, 1); C = np.stack([c, np.full_like(c, getattr(p, "pale", 0.)), 0 * c, np.ones_like(c)], 1); print("%-8s %3d triangles" % (name, len(T)))
        at = {"POSITION": add(V.astype("<f4"), "VEC3", 5126, 34962, bounds=True), "NORMAL": add(N.astype("<f4"), "VEC3", 5126, 34962), "TEXCOORD_0": add(U.astype("<f4"), "VEC2", 5126, 34962), "COLOR_0": add(np.round(C * 255).astype("u1"), "VEC4", 5121, 34962, norm=True)}
        meshes.append({"name": name, "primitives": [{"attributes": at, "indices": add(T.reshape(-1).astype("<u2"), "SCALAR", 5123, 34963)}]}); nodes.append({"name": name, "mesh": len(meshes) - 1})
    while len(out) % 4: out.append(0)
    doc = {"asset": {"version": "2.0", "generator": "tools/looks/hair_ornaments.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(out)}]}
    j = json.dumps(doc, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4); path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(out)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(out), b"BIN\0") + bytes(out)); print(path.name, "%.0f KB" % (path.stat().st_size / 1024))


if __name__ == "__main__": paint(); write(OUT / "pieces.glb")
