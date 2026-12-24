"""Paints the one sheet of tufts that every beard is made from.

    python3 tools/looks/beard_paint.py        # game/art/painted/beards/beard.png and undergrowth.png

As the hair's sheet (hair_paint.py) and with its brushes: grey, all light and shadow, and coloured by the same shader. A beard
is coarser and curlier than hair, and shorter, so it needs tufts of its own. Nothing is traced or taken from a painting: every
stroke is laid by this script. Needs numpy, scipy and Pillow.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

from hair_paint import UP, Canvas, cord, down, metal, noise, oil, ringlets, step

OUT = Path(__file__).resolve().parents[2] / "game/art/painted/beards/beard.png"
SIZE = 1024
# Where each thing is: x, y, width, height. Hair runs down, root at the top.
SHEET = {
    "tuft0": (0, 0, 128, 384), "tuft1": (128, 0, 128, 384), "tuft2": (256, 0, 128, 384), "tuft3": (384, 0, 128, 384),
    "wisp0": (512, 0, 64, 384), "wisp1": (576, 0, 64, 384), "tash0": (640, 0, 96, 384), "tash1": (736, 0, 96, 384), "leaf0": (832, 0, 96, 192), "leaf1": (928, 0, 96, 192),
    "leaf2": (832, 192, 96, 192), "leaf3": (928, 192, 96, 192),
    "long0": (0, 384, 128, 640), "long1": (128, 384, 128, 640), "long2": (256, 384, 128, 640),
    "bed": (384, 384, 256, 256), "short": (640, 384, 256, 256), "edge": (384, 640, 384, 128), "ring": (384, 768, 256, 128), "band": (640, 768, 128, 128),
    "cord": (896, 384, 64, 256), "knot": (960, 384, 64, 128), "bead": (960, 512, 64, 128), "curls": (768, 640, 256, 256), "bristle": (384, 896, 384, 128),
    "coil0": (768, 896, 128, 128), "coil1": (896, 896, 128, 128),
}


def tuft(w, h, seed, clumps=4, strands=70, wave=.10, turns=1.35, hook=.16, thin=1., ragged=.34, taper=.55, bed=True, root=.03, sheen=(.36, .17), apart=.35):
    """A tuft of beard: a few clumps that wind about one another and end in points that curl. apart: how far each keeps a wave of its own."""
    rng = np.random.default_rng(seed)
    c = Canvas(w, h)
    H, W = c.h, c.w
    t = np.arange(H) / H
    body = W * .40 * thin * (1 - .16 * step(.14, 0, t)) * (1 - taper * step(.36, 1.02, t) ** 1.1)
    phase = rng.random()
    at = np.clip(np.linspace(-1, 1, clumps) + rng.normal(0, .3 / clumps, clumps), -.96, .96)
    rng.shuffle(at)
    ends = np.clip(1 - ragged * rng.random(clumps) * (.30 + .70 * np.abs(at)), .52, .985)
    ends[np.argmin(np.abs(at))] = .985
    bright = 1 + np.clip(rng.normal(0, .10, clumps), -.16, .13)
    peak = sheen[0] + rng.normal(0, .07, clumps)
    line = []
    for k in range(clumps):
        own = np.sin(2 * np.pi * (t * turns * rng.uniform(.85, 1.15) + phase + apart * rng.normal(0, .5)))
        curl = np.clip((t - ends[k] + .26) / .26, 0, 1.2) ** 2 * hook * W * (1 if rng.random() < .62 else -1)
        weave = .26 * np.sin(2 * np.pi * (t * rng.uniform(.8, 1.3) + rng.random())) * step(0, .3, t)
        line.append(W / 2 + np.clip(at[k] + weave, -1.02, 1.02) * body * .80 + wave * W * own * step(0, .22, t) + curl)
    girth = body / clumps * 1.62

    def light(k, off):
        return (.52 + .48 * step(0, .20, t)) * (1 + .36 * np.exp(-((t - peak[k] - off) / sheen[1]) ** 2) + .18 * np.exp(-((t - .78 - off) / .11) ** 2)) * bright[k]
    order = np.argsort(-np.abs(at))
    if bed:
        for k in order:
            s = root * (.4 + 1.2 * rng.random())
            wide = girth * 1.12 * (1 - step(ends[k] - .34, ends[k], t) ** 1.1 * .97)
            c.stroke(line[k], np.maximum(wide * (.2 + .8 * step(s, s + .06, t)), .6), .36 * bright[k], int(s * H), int(ends[k] * H), soft=2.4)
    # One clump after another, the middle one last, so that each has an edge in shadow against the next.
    for k in order:
        gather = 1 - .80 * step(ends[k] - .40, ends[k], t)
        s0 = root * rng.uniform(.2, 1.)
        if bed:
            wide = girth * gather
            c.stroke(line[k], np.maximum(wide * 1.10 * (.3 + .7 * step(s0, s0 + .05, t)), .6), .27, int(s0 * H), int((ends[k] - .02) * H), soft=5., opacity=.75)
        laid = sorted((rng.normal(0, 1) - 1.5 * abs(u), u) for u in np.clip(rng.normal(0, .52, int(strands * 3.1 / clumps) + 6), -1.08, 1.08))
        for _, u in laid:
            whole = rng.random() < .30
            s = s0 * abs(rng.normal(0, 1)) if whole or rng.random() < .25 else rng.uniform(0, .72 * ends[k])
            e = min(ends[k] + rng.normal(-.02, .035), 1.) if whole else min(s + rng.uniform(.24, .55), ends[k] + rng.normal(-.02, .035), 1.)
            if e - s < .08:
                continue
            q = np.clip((t - s) / (e - s), 0, 1)
            x = line[k] + np.clip(u + rng.normal(0, .36) * (q - .5) + .08 * noise(rng, H, H * .07), -1.14, 1.14) * girth * gather
            width = rng.uniform(.9, 3.0) * UP * w / 128
            half = width * np.minimum(step(0, .28, q) if s > .03 else .6 + .4 * q, 1) * (1 - step(.55, 1, q) * .93) + .25
            lit = light(k, rng.normal(0, .02)) * (1.14 - .54 * np.minimum(np.abs(u), 1) ** 1.7 - .12 * u) * (1 + rng.normal(0, .055))
            c.stroke(x, half, .50 * lit, int(s * H), int(e * H), edge=.05, soft=2.4, opacity=.9)
        for i in range(max(int(strands * .30 / clumps), 1)):
            s = rng.uniform(.04, .6)
            e = min(s + rng.uniform(.14, .32), ends[k])
            if e - s < .06:
                continue
            q = np.clip((t - s) / (e - s), 0, 1)
            x = line[k] + (rng.normal(-.14, .28) + rng.normal(0, .25) * (q - .5)) * girth * gather
            c.stroke(x, UP * rng.uniform(.4, .85) * np.sin(np.pi * q) + .1, np.clip(.68 * light(k, 0), 0, .94), int(s * H), int(e * H), opacity=.6, soft=1.8)
    return c.done()


def leaf(w, h, seed):
    """One strand of a plait where it comes over the others: a fat bundle of hairs that bow outward and draw together again, dark
    where it goes under at either end and along its edges, with some hairs astray."""
    rng = np.random.default_rng(seed)
    c = Canvas(w, h)
    H, W = c.h, c.w
    t = np.arange(H) / H
    bow = .74 + .26 * np.sin(np.pi * np.clip(t * .94 + .03, 0, 1)) ** .8
    c.stroke(W / 2, W * .43 * bow, .25, 0, H, soft=5)
    clumps = np.sort(rng.uniform(-.85, .85, 5))
    tone = 1 + rng.normal(0, .10, 5)
    for i in sorted(range(210), key=lambda k: rng.normal()):
        k = rng.integers(5)
        u = np.clip(clumps[k] + rng.normal(0, .20), -1.02, 1.02)
        s, e = (0, 1) if rng.random() < .45 else sorted(rng.uniform(-.1, 1.1, 2))
        if e - s < .25:
            continue
        q = np.clip((t - s) / (e - s), 0, 1)
        x = W / 2 + (u + rng.normal(0, .16) * (q - .5) + .05 * noise(rng, H, H * .10)) * W * .43 * bow
        lit = (.40 + .60 * step(0, .30, t) * step(1.02, .72, t)) * (1 + .44 * np.exp(-((t - .42) / .17) ** 2)) * (1.16 - .66 * abs(u) ** 1.8 - .16 * u) * tone[k]
        c.stroke(x, UP * rng.uniform(.6, 1.9) * (.35 + .65 * np.sin(np.pi * np.clip(q, .04, .96))) + .2, .53 * lit * (1 + rng.normal(0, .09)), int(max(s, 0) * H), int(min(e, 1) * H), edge=.05, soft=2.2, opacity=.9)
    for i in range(12):
        side = 1 if i % 2 else -1
        s = rng.uniform(.05, .5)
        e = s + rng.uniform(.25, .45)
        q = np.clip((t - s) / (e - s), 0, 1)
        c.stroke(W / 2 + side * W * .43 * bow * (.92 + rng.uniform(.05, .16) * np.sin(np.pi * q)), UP * .55 * np.sin(np.pi * q) + .12, .42, int(s * H), int(min(e, 1) * H), opacity=.9, soft=1.8)
    return c.done()


def wrapped(w, h, seed, long=(18, 46), count=900, lean=.22, wide=(.5, 1.5), dark=.24, light=.46, holes=0.):
    """Hair that repeats both ways: the dark body of a beard, or a short one."""
    rng = np.random.default_rng(seed)
    H, W = h * UP, w * UP
    v, a = np.full((H, W), dark), np.zeros((H, W))
    mass = ndimage.gaussian_filter(rng.normal(size=(H, W)), (UP * 12, UP * 5), mode="wrap")
    mass /= mass.std()
    way = ndimage.gaussian_filter(rng.normal(size=(H, W)), UP * 13, mode="wrap")
    way /= way.std()
    yy, xx = np.mgrid[0:H, 0:W]
    for i in range(count):
        px, py = rng.random() * W, rng.random() * H
        n = int(UP * rng.uniform(*long))
        half, val = UP * rng.uniform(*wide), light * (1 + rng.normal(0, .18))
        x, bend = px, rng.normal(0, .010)
        d = lean * way[int(py), int(px)]
        deep = rng.random()
        for s in range(n):
            f = s / n
            d += bend / UP
            x += d
            y = int(py + s) % H
            w2 = half * np.sin(np.pi * np.clip(f * .92 + .06, 0, 1)) ** .7
            i0 = np.arange(int(np.floor(x - w2)), int(np.ceil(x + w2)) + 1)
            k = np.clip(w2 + .5 - np.abs(i0 + .5 - x), 0, 1) * .85
            j = i0 % W
            q = (i0 + .5 - x) / max(w2, .5)
            v[y, j] = v[y, j] * (1 - k) + val * (.70 + .42 * np.sin(np.pi * f)) * (1 - .22 * q ** 2) * k
            a[y, j] = np.maximum(a[y, j], (.3 + .7 * deep) * k)
    v = v * (1 + .13 * mass)
    if holes:
        a = ndimage.gaussian_filter(a, .8, mode="wrap")
        return ndimage.gaussian_filter(v, .7, mode="wrap"), (1 - holes) + holes * a / a.max()
    return ndimage.gaussian_filter(v, .8, mode="wrap"), np.ones_like(a)


def edge(w, h, seed, count=420, early=.42, thick=(.4, 1.15)):
    """Where a beard begins on the cheek: hairs of its own at the top, a thick growth at the bottom. Repeats across."""
    rng = np.random.default_rng(seed)
    c = Canvas(w, h)
    H, W = c.h, c.w
    t = np.arange(H) / H
    many = 46
    tuft_, ahead, lean_ = rng.uniform(0, 1, many), np.clip(rng.normal(.20, .12, many), .02, early), rng.normal(.0, .10, many)
    for i in range(count):
        if i % 6:
            k = rng.integers(many)
            x0, s, lean = (tuft_[k] + rng.normal(0, .008)) * W, np.clip(ahead[k] + abs(rng.normal(0, .17)), .01, .8), lean_[k] + rng.normal(0, .04)
        else:
            x0, s, lean = rng.random() * W, np.clip(.16 + abs(rng.normal(0, .25)), .06, .85), rng.normal(0, .09)
        e = 1. if rng.random() < .7 else min(s + rng.uniform(.3, .6), 1.)
        q = np.clip((t - s) / max(e - s, .05), 0, 1)
        bend, val = rng.normal(0, .8), .52 * (1 + rng.normal(0, .20))
        for off in (-W, 0, W):
            c.stroke(off + x0 + lean * H * (t - s) + bend * W * .010 * np.sin(q * 3.), UP * rng.uniform(*thick) * step(0, .30, q) * (1 - step(.75, 1, q) * (e < 1)) + .14, val * (.86 + .16 * t), int(s * H), int(e * H), opacity=.95)
    return c.done()


def engraved(w, h, seed, color):
    """A broad gold ring of the Dwarf's painting: a raised rim above and below, and a band of leaves between. Repeats across."""
    rng = np.random.default_rng(seed)
    H, W = h * UP, w * UP
    y, x = np.mgrid[0:H, 0:W].astype(float)
    u, v = (x + .5) / W, (y + .5) / H * 2 - 1
    s = np.full((H, W), .56)
    for at, wide in ((.86, .11), (.62, .045)):
        d = (np.abs(v) - at) / wide
        s += .42 * np.exp(-(d - .25 * np.sign(-v)) ** 2 * 2.5) - .30 * np.exp(-((np.abs(v) - at + wide * 1.5 * np.sign(.8 - at)) / (wide * .5)) ** 2)
    n = 3
    p = (u * n) % 1 * 2 - 1
    stem = np.exp(-(p / .045) ** 2) * (np.abs(v) < .46)
    leaves = np.zeros_like(s)
    for k, at in enumerate((-.30, -.08, .14, .34)):
        bow = v - at + .42 * np.abs(p) ** 1.1
        leaves = np.maximum(leaves, np.exp(-(bow / .055) ** 2) * (np.abs(p) < (.66 - .11 * k)))
    s += .46 * np.maximum(stem, leaves) - .22 * np.exp(-((np.abs(p) - .93) / .05) ** 2) * (np.abs(v) < .5) - .06 * (np.abs(v) < .50)
    # Worn: a few dents, dark above and bright below, and scratches.
    for i in range(7):
        cx, cy, r = rng.random(), rng.uniform(-.8, .8), rng.uniform(.030, .055)
        q = np.hypot(((u - cx + .5) % 1 - .5) * W / H * 2, v - cy) / (r * 4)
        s += np.exp(-(q * 1.5) ** 2) * .34 * np.clip((v - cy) / (r * 4) * 1.6, -1, 1)
    for i in range(16):
        cx, cy, d = rng.random(), rng.uniform(-.9, .9), rng.normal(0, .35)
        far = np.abs(((u - cx + .5) % 1 - .5) - d * (v - cy) * .1) * W
        s += np.exp(-(far / UP) ** 2) * (np.abs(v - cy) < rng.uniform(.06, .2)) * rng.choice([-.16, .20])
    grain = ndimage.gaussian_filter(rng.normal(size=(H, W)), UP * 1.6, mode=("nearest", "wrap"))
    glow = 1.0 + .40 * np.exp(-((v + .28) / .34) ** 2)
    s = ndimage.gaussian_filter(s * (1 + .10 * grain / grain.std()) * glow, 1.)
    return np.clip(s[..., None] * np.array(color) * (1 + .16 * np.clip(s - .8, 0, 1)[..., None]), 0, 1), np.ones((H, W))


def undergrowth():
    """The shadow of a beard in the skin under it, for every new head at once, since they share one picture: red the upper lip, green the
    chin, blue the jaw and cheeks, alpha the throat. The game takes as much of each as the beard has (beard.gd)."""
    n = 512
    y, x = np.mgrid[0:n, 0:n].astype(float)
    u, v = np.abs((x + .5) / n - .5) + .5, 1 - (y + .5) / n
    rng = np.random.default_rng(17)

    def inside(pts, soft):
        from PIL import ImageDraw
        im = Image.new("L", (n * 2, n * 2))
        for flip in (False, True):
            ImageDraw.Draw(im).polygon([((1 - a if flip else a) * n * 2, (1 - b) * n * 2) for a, b in pts], fill=255)
        return np.clip(ndimage.gaussian_filter(np.asarray(im).astype(float) / 255, soft * 2)[::2, ::2] * 1.0, 0, 1)
    lip = inside([(.5, .456), (.5, .485), (.535, .484), (.565, .478), (.590, .466), (.612, .445), (.628, .415), (.620, .398), (.606, .404), (.601, .428), (.585, .448), (.555, .458), (.530, .458)], 2.2)
    chin = inside([(.5, .378), (.515, .378), (.530, .372), (.565, .378), (.600, .394), (.622, .398), (.628, .37), (.624, .33), (.60, .300), (.56, .282), (.5, .275)], 3.5)
    jaw = inside([(.614, .418), (.640, .428), (.672, .455), (.705, .505), (.735, .580), (.750, .655), (.760, .720), (.773, .720), (.776, .620), (.782, .520), (.772, .440), (.735, .366), (.680, .318), (.61, .296), (.618, .36)], 3.5)
    throat = inside([(.5, .278), (.60, .296), (.68, .318), (.735, .366), (.772, .43), (.775, .40), (.745, .318), (.68, .262), (.60, .240), (.5, .232)], 5.)
    hairs = np.zeros((n * 2, n * 2))
    for i in range(26000):
        px, py = rng.random() * n * 2, rng.random() * n * 2
        d, L = rng.normal(0, .35) + np.sign(px - n) * .25, rng.uniform(5, 11)
        for s in range(int(L)):
            hairs[int(py + s) % (n * 2), int(px + d * s) % (n * 2)] = max(hairs[int(py + s) % (n * 2), int(px + d * s) % (n * 2)], 1 - s / L * .6)
    hairs = hairs.reshape(n, 2, n, 2).mean((1, 3))
    grain = np.clip(.34 + 1.25 * hairs, 0, 1)
    pic = np.stack([m * grain * .96 for m in (lip, chin, jaw, throat)], -1)
    Image.fromarray((np.clip(pic, 0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(OUT.parent / "undergrowth.png", optimize=True)


def paint():
    sheet = np.zeros((SIZE, SIZE, 4))

    def put(name, v, a, brush=1.):
        x, y, w, h = SHEET[name]
        if v.ndim == 2:
            v = np.repeat((oil(v, a, brush) if brush else v)[..., None], 3, 2)
        A, C = down(a), down(v * a[..., None])
        C = C / np.maximum(A, 1e-4)[..., None]
        near = ndimage.distance_transform_edt(A < .02, return_distances=False, return_indices=True)
        C = C[near[0], near[1]]
        sheet[y:y + h, x:x + w, :3], sheet[y:y + h, x:x + w, 3] = np.clip(C, 0, 1), np.clip(A, 0, 1)
    s = lambda n: SHEET[n][2:]
    put("tuft0", *tuft(*s("tuft0"), 11))
    put("tuft1", *tuft(*s("tuft1"), 12, clumps=3, ragged=.46, turns=1.6, wave=.12))
    put("tuft2", *tuft(*s("tuft2"), 13, clumps=5, ragged=.42, taper=.42, turns=1.2))
    put("tuft3", *tuft(*s("tuft3"), 14, clumps=3, ragged=.30, taper=.68, turns=1.0, wave=.13, hook=.22))
    put("wisp0", *tuft(*s("wisp0"), 21, clumps=2, strands=22, bed=False, wave=.15, thin=.75, ragged=.6))
    put("wisp1", *tuft(*s("wisp1"), 22, clumps=3, strands=26, bed=False, wave=.12, turns=1.8, thin=.85, ragged=.6))
    put("tash0", *tuft(*s("tash0"), 31, clumps=4, strands=84, wave=.035, turns=.8, hook=.10, taper=.80, ragged=.16, sheen=(.34, .20), apart=.15))
    put("tash1", *tuft(*s("tash1"), 32, clumps=3, strands=80, wave=.05, turns=1.0, hook=.14, taper=.72, ragged=.34, sheen=(.30, .18), apart=.2))
    for k in range(4):
        put("leaf%d" % k, *leaf(*s("leaf0"), 41 + k))
    put("long0", *tuft(*s("long0"), 51, clumps=4, strands=104, wave=.085, turns=2.3, ragged=.30, taper=.50, hook=.14, sheen=(.24, .13)))
    put("long1", *tuft(*s("long1"), 52, clumps=3, strands=96, wave=.11, turns=2.8, ragged=.42, taper=.60, hook=.18, sheen=(.24, .13)))
    put("long2", *tuft(*s("long2"), 53, clumps=5, strands=110, wave=.075, turns=2.0, ragged=.46, taper=.40, sheen=(.24, .13)))
    put("bed", *wrapped(*s("bed"), 61, count=1500, dark=.19, light=.37))
    put("short", *wrapped(*s("short"), 62, long=(9, 20), count=5200, lean=.30, wide=(.45, 1.1), dark=.26, light=.48, holes=.58))
    put("edge", *edge(*s("edge"), 71))
    put("bristle", *edge(*s("bristle"), 72, count=700, early=.30, thick=(.35, .8)))
    put("ring", *engraved(*s("ring"), 81, (.92, .69, .38)))
    put("band", *metal(*s("band"), 82, (.78, .60, .30)))
    put("bead", *metal(*s("bead"), 83, (.84, .66, .34)))
    put("cord", *cord(*s("cord"), 84, (.42, .25, .14)))
    put("knot", *cord(*s("knot"), 85, (.42, .25, .14), turns=7))
    # Tight curls, as the hair's: a tile of them, and clumps with an edge.
    v, a = ringlets(*s("curls"), 91, 430, 12.5, 3.7, wrap=True)
    put("curls", np.clip(.11 + v * 1.17, 0, 1), a)
    for k in range(2):
        v, a = ringlets(*s("coil0"), 92 + k, 120, 13., 3.9, .42)
        put("coil%d" % k, np.clip(.11 + v * 1.17, 0, 1), a)
    OUT.parent.mkdir(exist_ok=True)
    Image.fromarray((np.clip(sheet, 0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(OUT, optimize=True)
    tot = num = 0
    for n in SHEET:
        if n[:4] in ("tuft", "long", "tash", "leaf"):
            x, y, w, h = SHEET[n]
            q = sheet[y:y + h, x:x + w]
            tot, num = tot + (q[..., 0] * q[..., 3]).sum(), num + q[..., 3].sum()
    print("mean grey of the hair on the sheet: %.3f, %.0f KB" % (tot / num, OUT.stat().st_size / 1024))


if __name__ == "__main__":
    if "under" not in sys.argv[1:]:
        paint()
    undergrowth()
