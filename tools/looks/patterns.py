"""Coats for Fen and markings for Thoom (24 December).

    python3 tools/looks/patterns.py [figure ...]

Each is one small grey picture beside its figure, <figure>_<pattern>.jpg: black
where the markings are, mid grey for the coat's own colour, white for its pale
parts. painted_guise.gdshader lays the chosen colours through it and puts the
painted fur or skin back on top. Everything is drawn from where a texel is on
the resting figure, so nothing breaks at a seam in the picture. Needs what
masks.py needs, and uses its maps.
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree
sys.path.insert(0, str(Path(__file__).resolve().parent))
from lib import A, pic, pm
from masks import BONES, FULL, LIGHT, maps, smooth, unroll
import heads

COATS = ["plain", "points", "shirtfront", "rosettes", "tiger", "spots", "patches", "smoke"]
MARKS = ["plain", "bands", "speckles", "blotches", "stripe", "net", "dipped", "rings"]
# In the unrolled head: middle of the muzzle and its half size; the top of the skull.
MUZZLE = {"fen_m": (688, 572, 112, 66), "fen_f": (712, 562, 92, 60)}
SIZE = {"fen_m": 2048}


def noise(p, size, seed):
    """Smooth wandering in space, about -1 to 1."""
    r = np.random.default_rng(seed)
    grid = r.standard_normal((40, 40, 40)).astype(np.float32)
    q = (p / size + 1000) % 40
    return ndimage.map_coordinates(grid, q.T, order=2, mode="grid-wrap")


def scatter(p, gap, seed, tries=60000):
    """Points about evenly spread over the surface itself."""
    r = np.random.default_rng(seed)
    some = p[r.permutation(len(p))[:tries]]
    taken = np.ones(len(some), bool)
    tree = cKDTree(some)
    out = []
    for i in range(len(some)):
        if taken[i]:
            out.append(some[i])
            taken[tree.query_ball_point(some[i], gap)] = False
    return np.array(out)


class Figure:
    def __init__(self, n):
        self.n = n
        m = maps(n)
        look = Image.open(A / (n + "_look.png")).split()[1].resize((FULL, FULL), Image.BILINEAR)
        # A little past the edge, so that nothing thins out at a collar.
        self.on = ndimage.binary_dilation(np.asarray(look) > 20, iterations=6)
        t = m[self.on]
        self.p = t[:, :3].astype(np.float64)
        self.b = {k: t[:, 3 + i] for i, k in enumerate(BONES)}
        x, y = unroll(m, None)
        self.x, self.y = x[self.on], y[self.on]
        self.head = self.b["head"] > .5
        self.im = pic(n)[self.on]
        self.light = self.im @ LIGHT
        p, b = self.p, self.b
        self.palm = np.zeros(len(p))
        for half in (p[:, 0] < 0, p[:, 0] >= 0):
            at = np.median(p[(b["hand"] > .95) & half], 0)
            self.palm[half] = np.linalg.norm(p[half] - at, axis=1)
        self.arm = (b["arm"] + b["hand"] > .5)
        self.leg = (b["foot"] + b["knee"] > .5)
        self.tail = b["tail"] > .3
        self.along = self.down() if self.tail.any() else None
        self.trunk = ~(self.head | self.arm | self.leg | self.tail)

    def down(self):
        """How far down the tail, 0 to 1."""
        _, j, w, _, bones, places = pm.load(A / (self.n + ".glb"))
        line = np.array([int(b[4:]) if b.startswith("Tail") else 0 for b in bones])
        share = (w * (line[j] > 0)).sum(1)
        want = share > .3
        at = (w * line[j]).sum(1)[want] / share[want]
        _, near = cKDTree(places[want]).query(self.p, k=3)
        return (at[near].mean(1) - 1) / max(line.max() - 1, 1)

    def eyes(self):
        """Distance to the nearer eye, in eye widths."""
        d = [np.hypot((self.p[:, 0] - cx) / 1.7, self.p[:, 1] - cy) for cx, cy in heads.IRIS[self.n][:2]]
        return np.where(self.head & (self.p[:, 2] < 0), np.minimum(*d) / heads.IRIS[self.n][2], 99)

    def save(self, name, tone):
        out = np.full((FULL, FULL), .5, np.float32)
        out[self.on] = np.clip(tone, 0, 1)
        near = ndimage.distance_transform_edt(~self.on, return_distances=False, return_indices=True)
        out = ndimage.gaussian_filter(out[near[0], near[1]], .8)
        size = SIZE.get(self.n, 1024)
        i = Image.fromarray((out * 255 + .5).astype(np.uint8)).resize((size, size), Image.BOX)
        i.save(A / ("%s_%s.jpg" % (self.n, name)), quality=88, optimize=True)


def lay(under, over, how):
    return under * (1 - how) + over * how


def fen(n):
    f = Figure(n)
    p, x, y, head = f.p, f.x, f.y, f.head
    tall = .27 / .25
    cx, cy, rx, ry = MUZZLE[n]
    wobble = noise(p, .012, 1)
    big = noise(p, .045, 2) + .4 * noise(p, .018, 3)
    muzzle = head * smooth(1.25, .8, np.hypot((x - cx) / rx, (y - cy) / ry) + .09 * wobble)
    chin = head * (p[:, 2] < 0) * smooth(590, 640, y) * smooth(260, 170, np.abs(x - cx))
    inner = np.zeros(len(p))
    # The inside of an ear faces forward and is already pale and bare.
    ear = head * smooth({"fen_m": 1.782, "fen_f": 1.728}[n], {"fen_m": 1.80, "fen_f": 1.75}[n], p[:, 1]) * (np.abs(p[:, 0]) > .02)
    inner = ear * (f.light > .40) * (p[:, 2] < {"fen_m": .02, "fen_f": .05}[n])
    throat = (f.trunk | head) * smooth(.012, -.012, p[:, 2]) * smooth(.050, .024, np.abs(p[:, 0] - .006) + .010 * wobble) * smooth(610, 660, y)
    eye = f.eyes()
    # Rims round the eyes, the mouth and the nostrils stay dark in any coat.
    rim = smooth(2.3, 1.7, eye) * smooth(.30, .20, f.light)
    rim = np.maximum(rim, head * smooth(.24, .16, f.light) * smooth(1.0, .7, np.hypot((x - cx) / rx, (y - cy) / ry / 1.2)))
    halo = smooth(3.4, 2.6, eye) * smooth(.45, .55, f.light)
    under = np.maximum.reduce([muzzle, chin, throat])
    paw = f.arm * smooth(.115, .075, f.palm + .006 * wobble)
    tail = f.along if f.along is not None else np.zeros(len(p))
    back = smooth(-.02, .07, p[:, 2])
    base = np.full(len(p), .5)

    def finish(t, pale=.92):
        t = lay(t, pale, np.maximum(inner * .8, halo * .7))
        return lay(t, .0, rim)

    def rings(gap, thin):
        r = np.abs(((tail * gap + .06 * wobble) % 1) - .5) * 2
        return f.tail * smooth(thin, thin + .22, r)

    def spots(gap, size, seed, where, soft=.25):
        c = cKDTree(scatter(p[where], gap, seed))
        d, i = c.query(p)
        r = size * (1 + .3 * np.random.default_rng(seed).standard_normal(c.n))[i]
        return smooth(1 + soft, 1 - soft, d / np.maximum(r, size * .5) + .22 * wobble) * where, d, i

    out = {}
    out["plain"] = finish(lay(base, .72, under * .7))
    mask = head * smooth(1.55, .7, np.hypot((x - cx) / rx / 1.5, (y - cy + 40) / ry / 2.1) + .08 * wobble)
    dark = np.maximum.reduce([mask, ear * .98, f.arm * smooth(.30, .07, f.palm), f.tail * smooth(.0, .35, tail)])
    out["points"] = finish(lay(np.full(len(p), .62), .0, np.clip(dark, 0, 1) * .97), .7)
    blaze = head * (p[:, 2] < -.03) * (y < cy) * (y > 215) * smooth(1.2, .8, np.abs(x - cx) / (14 + 34 * smooth(300, 480, y)) + .10 * wobble)
    white = np.maximum.reduce([muzzle, chin, throat, blaze, paw, f.tail * smooth(.80, .86, tail + .02 * wobble)])
    out["shirtfront"] = finish(lay(np.full(len(p), .06), 1.0, white), .5)
    crown = head * (y < 330) * (np.abs(x - 720) < 170)
    broad = ~(head & ((eye < 3.6) | (muzzle > .3) | (np.abs(x - 720) < 200) & (y > 200))) & ~f.tail & (paw < .5)
    a, d, i = spots(.030, .0125, 5, broad)
    hole = smooth(.55, .40, d / .0125 + .15 * wobble)
    broken = smooth(-.55, -.2, noise(p, .009, 8))
    small, _, _ = spots(.013, .0034, 6, head & ~broad & (eye > 2.6) & (muzzle < .35))
    t = lay(lay(base, .72, under), .0, np.clip(a * (1 - hole) * broken + small, 0, 1))
    t = lay(t, .36, a * hole)
    out["rosettes"] = finish(lay(t, .0, np.maximum(rings(5.5, .45), f.tail * smooth(.93, .97, tail))))
    # A tiger: bars across cheeks, crown, neck and arms, in from the edges.
    side = np.abs(x - 720) / 4
    bars = np.where(head, np.where(crown, side * .19 + .012 * (330 - y), y / 46 + side * .012), 0)
    bars = np.where(f.trunk, p[:, 1] / .026, bars)
    bars = np.where(f.arm, f.palm / .030, bars) + .45 * noise(p, .030, 9)
    line = np.abs((bars % 1) - .5) * 2
    width = np.where(head, .50 + .16 * smooth(110, 30, side) * ~crown, .46)
    tiger = smooth(width, width + .22, line + .10 * wobble) * (1 - paw) * ~f.tail
    tiger *= np.where(head & ~crown, smooth(25, 45, side) * (muzzle < .2) * (eye > 3.0), 1)
    out["tiger"] = finish(lay(lay(base, .95, under), .0, np.maximum(tiger, rings(7, .40))))
    a, _, _ = spots(.0165, .0052, 11, ~f.tail & (paw < .4) & (muzzle < .2) & (eye > 3.0), .18)
    # A cheetah's tear lines: from the inner corner of each eye to the mouth.
    tear = np.zeros(len(p))
    for ex, ey in heads.IRIS[n][:2]:
        near = head & (p[:, 2] < -.03) & (np.hypot(p[:, 0] - ex, p[:, 1] - ey) < .009)
        ax, ay = x[near].mean(), y[near].mean()
        t = np.clip((y - ay) / (cy + 14 - ay), 0, 1)
        way = cx + (ax - cx) * (.47 + .20 * t * t)
        tear = np.maximum(tear, head * smooth(9, 5, np.abs(x - way) + 4 * wobble) * (y > ay) * smooth(cy + 24, cy + 4, y))
    out["spots"] = finish(lay(lay(base, .85, under), .0, np.maximum.reduce([a, tear, rings(6, .52) * smooth(.35, .5, tail)])))
    a = noise(p, .040, 21) + .12 * noise(p, .014, 22)
    b = noise(p, .046, 23) + .12 * noise(p, .014, 24)
    t = lay(base, 1.0, np.maximum(smooth(.05, .16, a), under))
    out["patches"] = finish(lay(t, .0, smooth(.32, .43, b) * (1 - under * .9)), .8)
    shade = np.where(head, smooth(140, 640, y + .55 * np.minimum(180 - np.abs(np.abs(x - 720) - 0) * .25, 180) * 0) * .9 - .25 * smooth(200, 620, np.abs(x - 720)), .25)
    shade = np.where(f.arm, smooth(.34, .05, f.palm) * .8, shade)
    shade = np.where(f.trunk, .15 + .75 * smooth(.05, -.06, p[:, 2]), shade)
    shade = np.where(f.tail, .75 * tail, shade)
    out["smoke"] = finish(np.clip(shade + .10 * big, 0, 1) * (1 - under) + under * .95)
    for k in COATS:
        f.save(k, out[k])
    return n


def thoom(n):
    f = Figure(n)
    p, x, y, head = f.p, f.x, f.y, f.head
    wobble = noise(p, .016, 31)
    big = noise(p, .05, 32)
    # Away from the eyeballs, which keep their own colour and want a clean lid.
    lid = np.min([np.hypot((x - a) / (rx + 26), (y - b) / (ry + 26)) for a, b, rx, ry in heads.EYEBALLS[n]], 0)
    lid = smooth(1.0, 1.22, lid) * head + ~head
    low = {"thoom_m": 430, "thoom_f": 520}[n]
    belly = head * smooth(low, low + 130, y) * smooth(715, 600, y) * smooth(.03, -.02, p[:, 2]) * .45
    base = .5 + .5 * belly
    limb = np.where(f.arm, f.palm, np.where(f.leg, p[:, 1], 0))

    def spots(gap, size, seed, where, spread_=.35, soft=.18):
        c = cKDTree(scatter(p[where], gap, seed))
        d, i = c.query(p)
        r = size * np.clip(1 + spread_ * np.random.default_rng(seed).standard_normal(c.n), .45, 1.9)[i]
        return smooth(1 + soft, 1 - soft, d / r + .20 * wobble) * where, d / r

    every = np.ones(len(p), bool)
    out = {"plain": base}
    over = np.where(head, np.where(p[:, 2] < -.02, (p[:, 2] + .55 * p[:, 1]) / .036, (p[:, 1] - .7 * p[:, 2]) / .040), p[:, 1] / .040)
    over = np.where(f.arm, f.palm / .042, np.where(f.leg, p[:, 1] / .040, over)) + .28 * big
    line = np.abs((over % 1) - .5) * 2
    out["bands"] = lay(base, .0, smooth(.52, .66, line + .08 * wobble) * lid * (1 - belly))
    a, _ = spots(.0125, .0040, 33, every)
    out["speckles"] = lay(base, .0, a * lid)
    m = noise(p, .052, 35) + .3 * noise(p, .018, 36)
    out["blotches"] = lay(lay(base, .0, smooth(.12, .22, m) * lid * (1 - belly)), 1.0, smooth(.05, .09, m) * smooth(.19, .15, m) * lid * .8)
    mid = {"thoom_m": .02, "thoom_f": -.002}[n]
    if n == "thoom_m":
        # His head is turned and bowed: the line follows the ridge of his snout.
        mid = np.interp(p[:, 2], [-.30, -.12, .0, .10], [.075, .045, .015, .0])
    # It narrows away under the chin instead of stopping.
    ridge = np.where(head | f.trunk & (p[:, 2] > .0), np.abs(p[:, 0] - mid), 1.0) + .08 * head * (p[:, 2] < .03) * smooth(low - 190, low + 40, y) + .003 * wobble
    top = smooth(.026, .021, ridge)
    edge = smooth(.041, .036, ridge) * smooth(.026, .030, ridge)
    outside = f.arm | f.leg
    around = np.zeros(len(p))
    if outside.any():
        around = outside * smooth(.012, .024, np.where(f.arm, np.abs(p[:, 0]) - np.interp(f.palm, [0, .1, .45], [0, 0, 0]) - np.median(np.abs(p[f.arm][:, 0])), p[:, 2]))
    t = lay(lay(base, 1.0, edge * lid), .0, top * lid)
    out["stripe"] = lay(t, .0, around * (limb > .06) * smooth(-.6, .1, noise(p, .03, 40)))
    c = cKDTree(scatter(p, .024, 41))
    d, _ = c.query(p + .004 * np.stack([noise(p, .02, s) for s in (42, 43, 44)], 1), k=2)
    out["net"] = lay(base, .0, smooth(.0042, .0022, d[:, 1] - d[:, 0]) * lid)
    snout = {"thoom_m": (-.13, -.27), "thoom_f": (-.10, -.20)}[n]
    dip = np.where(head, smooth(*snout, p[:, 2] + .014 * wobble), np.where(f.arm, smooth(.16, .07, f.palm + .02 * wobble), np.where(f.leg, smooth(.16, .06, p[:, 1] + .02 * wobble), 0)))
    dip = np.maximum(dip, head * smooth(.05, .10, p[:, 2] + .012 * wobble) * smooth(260, 120, y) * .0)
    out["dipped"] = lay(base, .0, dip)
    a, d = spots(.036, .0145, 47, every, .25)
    out["rings"] = lay(lay(base, .0, a * lid * (1 - belly)), .85, smooth(.62, .50, d + .1 * wobble) * a * lid * (1 - belly))
    for k in MARKS:
        f.save(k, out[k])
    return n


def go(n):
    return (fen if n.startswith("fen") else thoom)(n)


if __name__ == "__main__":
    with ProcessPoolExecutor(4) as pool:
        for done in pool.map(go, sys.argv[1:] or ["thoom_m", "thoom_f", "fen_m", "fen_f"]):
            print(done, flush=True)
