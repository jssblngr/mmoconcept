"""What stands in the Redjaw Hive and what its clay looks like (0.49 art pass).

    python3 tools/hive_art.py                    (everything)
    python3 tools/hive_art.py models eggs amber  (some of the models)
    python3 tools/hive_art.py surfaces           (the clay, from CC0 scans)
    godot --headless --path game --import

Models are sculpted here, in numbers: soft shapes are pressed together in a
block of distances, a skin is drawn over them and thinned out, and every corner
is painted by where it lies, how hidden it is and how thin the wax is there.
Combs, eggs, caps and threads are turned or folded directly. The same numbers
come out every time. Written to game/art/hive/<kind>_<n>.glb, one mesh each,
drawn by game/art/hive_piece.gdshader, which reads a corner as

    COLOR  paint as seen, and in alpha how open it is to the light
    UV     what it is made of (KINDS, a sixteenth each) and how thin it is
    UV2    how much it glows, 1 = a quarter, and a number of its own

Requires numpy, scipy, scikit-image, fast-simplification and Pillow.
"""
import hashlib
import json
import math
import struct
import sys
import urllib.request
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "game/art/hive"
CACHE = Path.home() / ".cache/mmoconcept/hive"
TAU = math.tau

# What a corner is made of. Earth takes its colour from the deck it stands in.
KINDS = dict(earth=0, dull=1, wax=2, honey=3, egg=4, fungus=5, shell=6, root=7)


# ---------------------------------------------------------------- numbers

def rng(seed):
    return np.random.default_rng(seed)


_lattice = rng(4049).random((64, 64, 64)).astype(np.float32)


def noise(p, scale, seed=0):
    """Soft lumps about `scale` metres across, 0 to 1."""
    q = np.asarray(p, np.float32) / scale + np.array([seed * 7.13, seed * 3.71, seed * 5.39], np.float32)
    i = np.floor(q).astype(np.int64)
    f = q - i
    f = f * f * (3 - 2 * f)
    out = 0
    for c in range(8):
        o = np.array([c & 1, c >> 1 & 1, c >> 2 & 1])
        w = np.prod(np.where(o, f, 1 - f), axis=-1)
        k = (i + o) & 63
        out = out + w * _lattice[k[..., 0], k[..., 1], k[..., 2]]
    return out


def fbm(p, scale, seed=0, octaves=3):
    return sum(noise(p, scale / 2 ** o, seed + o) * .5 ** o for o in range(octaves)) / sum(.5 ** o for o in range(octaves))


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255


def mix(a, b, t):
    t = np.asarray(t, np.float32)
    return a + (b - a) * (t[..., None] if t.ndim else t)


def turn(axis, angle):
    x, y, z = np.asarray(axis, float) / np.linalg.norm(axis)
    c, s = math.cos(angle), math.sin(angle)
    k = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3) + s * k + (1 - c) * k @ k


def upright(to):
    """Turns up into `to`."""
    to = np.asarray(to, float) / np.linalg.norm(to)
    axis = np.cross([0, 1, 0], to)
    n = np.linalg.norm(axis)
    return np.eye(3) if n < 1e-6 else turn(axis, math.atan2(n, to[1]))


# ---------------------------------------------------------------- shapes, as distances

def ball(c, r):
    """An ellipsoid (or a sphere), near enough a distance."""
    c, r = np.asarray(c, np.float32), np.broadcast_to(np.asarray(r, np.float32), 3)

    def f(p):
        q = (p - c) / r
        k0 = np.linalg.norm(q, axis=-1)
        k1 = np.linalg.norm(q / r, axis=-1)
        return np.where(k0 > 1e-4, k0 * (k0 - 1) / np.maximum(k1, 1e-5), -r.min())
    return f, c - r, c + r


def rod(a, b, ra, rb):
    a, b = np.asarray(a, np.float32), np.asarray(b, np.float32)
    ab = b - a

    def f(p):
        t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-9), 0, 1)
        return np.linalg.norm(p - a - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)
    r = max(ra, rb)
    return f, np.minimum(a, b) - r, np.maximum(a, b) + r


class Block:
    """Distances to a shape, in a box of points `step` apart."""

    def __init__(self, lo, hi, step):
        self.lo, self.step = np.asarray(lo, np.float32), step
        self.n = np.ceil((np.asarray(hi) - self.lo) / step).astype(int) + 1
        self.d = np.full(self.n, 1.0, np.float32)
        self.who = np.zeros(self.n, np.int16)

    def points(self, cut):
        ax = [self.lo[i] + np.arange(cut[i].start, cut[i].stop, dtype=np.float32) * self.step for i in range(3)]
        return np.stack(np.meshgrid(*ax, indexing="ij"), -1)

    def window(self, lo, hi, near):
        a = np.clip(np.floor((lo - near - self.lo) / self.step).astype(int), 0, self.n - 1)
        b = np.clip(np.ceil((hi + near - self.lo) / self.step).astype(int) + 1, 1, self.n)
        return tuple(slice(i, max(i + 1, j)) for i, j in zip(a, b))

    def add(self, shape, k=.0, who=0, rough=None):
        f, lo, hi = shape
        cut = self.window(lo, hi, .12 + k)
        p = self.points(cut)
        d = f(p)
        if rough:
            d = d + rough(p)
        old = self.d[cut]
        self.who[cut] = np.where(d < old, who, self.who[cut])
        if k > 0:
            h = np.clip(.5 + .5 * (old - d) / k, 0, 1)
            self.d[cut] = old + (d - old) * h - k * h * (1 - h)
        else:
            self.d[cut] = np.minimum(old, d)
        return self

    def all(self, change):
        cut = tuple(slice(0, n) for n in self.n)
        self.d = change(self.points(cut), self.d).astype(np.float32)
        return self

    def cut_away(self, shape, k=.0):
        f, lo, hi = shape
        cut = self.window(lo, hi, .1 + k)
        d = -f(self.points(cut))
        old = self.d[cut]
        h = np.clip(.5 - .5 * (old - d) / k, 0, 1) if k else (d > old).astype(np.float32)
        self.d[cut] = old + (d - old) * h + k * h * (1 - h)
        return self

    def at(self, p):
        from scipy.ndimage import map_coordinates
        q = (np.asarray(p, np.float32) - self.lo) / self.step
        return map_coordinates(self.d, q.reshape(-1, 3).T, order=1, mode="nearest").reshape(q.shape[:-1])

    def whose(self, p):
        q = np.clip(np.rint((p - self.lo) / self.step).astype(int), 0, self.n - 1)
        return self.who[q[:, 0], q[:, 1], q[:, 2]]

    def skin(self, triangles):
        from skimage.measure import marching_cubes
        import fast_simplification
        d = np.pad(self.d, 1, constant_values=1.0)
        v, f, _, _ = marching_cubes(d, 0.0)
        v = (v - 1) * self.step + self.lo
        if len(f) > triangles:
            v, f = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_count=int(triangles), agg=5)
        e = self.step * .75
        n = np.stack([self.at(v + np.eye(3)[i] * e) - self.at(v - np.eye(3)[i] * e) for i in range(3)], -1)
        # Corners out of the light's order are turned to face the way the clay does.
        g = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        if (g * n[f].mean(1)).sum() < 0:
            f = f[:, ::-1]
        return v.astype(np.float32), f, unit(n)


def unit(n):
    return n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)


# ---------------------------------------------------------------- meshes

def normals(v, f):
    g = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    n = np.zeros_like(v)
    for i in range(3):
        np.add.at(n, f[:, i], g)
    return unit(n)


def lathe(profile, sides, base=np.eye(3), at=(0, 0, 0), wobble=0.0, seed=0):
    """Turned about its own up: profile is (radius, height) from the foot up.
    Returns corners, triangles, and how far up the profile each corner is."""
    r = np.asarray(profile, float)
    a = np.arange(sides) / sides * TAU
    ring = np.stack([np.cos(a), np.zeros(sides), np.sin(a)], -1)
    v, up = [], []
    for i, (q, y) in enumerate(r):
        w = 1 + wobble * (noise(ring * 1.3 + [0, y * 3, 0], .8, seed) - .5) * 2
        v.append(ring * (q * w)[:, None] + [0, y, 0])
        up.append(np.full(sides, i / (len(r) - 1)))
    f = []
    for i in range(len(r) - 1):
        for j in range(sides):
            a0, a1 = i * sides + j, i * sides + (j + 1) % sides
            b0, b1 = a0 + sides, a1 + sides
            if r[i][0] > 1e-5:
                f.append([a0, b0, a1] if r[i + 1][0] <= 1e-5 else [a0, b1, a1])
            if r[i + 1][0] > 1e-5:
                f.append([a0, b0, b1])
    v = np.concatenate(v) @ np.asarray(base).T + np.asarray(at)
    return v.astype(np.float32), np.array(f), np.concatenate(up)


def tube(points, radii, sides=6, cap=True):
    p = np.asarray(points, float)
    r = np.broadcast_to(np.asarray(radii, float), len(p))
    t = unit(np.gradient(p, axis=0))
    side = np.cross(t[0], [1, 0, 0] if abs(t[0][0]) < .8 else [0, 1, 0])
    v, up = [], []
    a = np.arange(sides) / sides * TAU
    for i in range(len(p)):
        side = side - t[i] * (side @ t[i])
        side /= np.linalg.norm(side)
        other = np.cross(t[i], side)
        v.append(p[i] + r[i] * (np.cos(a)[:, None] * side + np.sin(a)[:, None] * other))
        up.append(np.full(sides, i / (len(p) - 1)))
    f = []
    for i in range(len(p) - 1):
        for j in range(sides):
            a0, a1 = i * sides + j, i * sides + (j + 1) % sides
            f += [[a0, a1, a1 + sides], [a0, a1 + sides, a0 + sides]]
    n = len(p) * sides
    v = np.concatenate(v)
    up = np.concatenate(up)
    if cap:
        v = np.concatenate([v, p[:1] - t[0] * r[0] * .5, p[-1:] + t[-1] * r[-1] * .7])
        up = np.concatenate([up, [0, 1]])
        for j in range(sides):
            f.append([n, (j + 1) % sides, j])
            f.append([n + 1, n - sides + j, n - sides + (j + 1) % sides])
    return v.astype(np.float32), np.array(f), up


class Model:
    def __init__(self):
        self.parts = []

    def add(self, v, f, colour, kind, n=None, open_=1.0, thin=0.0, glow=0.0, own=0.0):
        v, f = np.asarray(v, np.float32), np.asarray(f, np.int64)
        full = lambda x: np.broadcast_to(np.asarray(x, np.float32), len(v))
        colour = np.broadcast_to(np.asarray(colour, np.float32), (len(v), 3))
        code = KINDS[kind] if isinstance(kind, str) else kind
        self.parts.append(dict(v=v, f=f, n=normals(v, f) if n is None else n, c=colour, a=full(open_),
                               k=full(code / 16 + 1 / 32), t=full(thin), g=full(glow), o=full(own)))
        return self.parts[-1]

    def count(self):
        return sum(len(p["f"]) for p in self.parts)

    def bend(self, change):
        for p in self.parts:
            p["v"] = change(p["v"]).astype(np.float32)
            p["n"] = normals(p["v"], p["f"])

    def join(self, other, base=np.eye(3), at=(0, 0, 0), size=1.0):
        for p in other.parts:
            q = dict(p)
            q["v"] = (p["v"] * size @ np.asarray(base).T + np.asarray(at)).astype(np.float32)
            q["n"] = p["n"] @ np.asarray(base).T
            self.parts.append(q)
        return self

    def light(self, lamps, gain=1.0, reach=.2, only=None):
        """What glowing places give the parts round them, worked in once."""
        lamps = np.asarray(lamps, np.float32)
        for p in self.parts:
            if only is not None and int(p["k"][0] * 16) not in only:
                continue
            total = np.zeros(len(p["v"]), np.float32)
            for l in lamps:
                to = l[:3] - p["v"]
                d = np.linalg.norm(to, axis=1)
                facing = np.clip((p["n"] * to).sum(1) / np.maximum(d, 1e-4) * .6 + .4, 0, 1)
                total += l[3] * facing / (1 + (d / reach) ** 2) ** 1.5
            p["g"] = p["g"] + gain * total * (.35 + .65 * p["a"])

    def save(self, name):
        """One GLB with one mesh, written by hand: nothing else is needed."""
        cat = lambda k: np.concatenate([p[k] for p in self.parts])
        v, n = cat("v").astype("<f4"), unit(cat("n")).astype("<f4")
        base = np.cumsum([0] + [len(p["v"]) for p in self.parts])
        idx = np.concatenate([p["f"] + b for p, b in zip(self.parts, base)]).astype("<u4").ravel()
        byte = lambda x: (np.clip(x, 0, 1) * 255 + .5).astype("u1")
        short = lambda x: (np.clip(x, 0, 1) * 65535 + .5).astype("<u2")
        col = byte(np.concatenate([cat("c"), cat("a")[:, None]], 1))
        uv = short(np.stack([cat("k"), cat("t")], 1))
        uv2 = short(np.stack([cat("g") * .25, cat("o") % 1.0], 1))
        small = len(v) < 65536
        idx = idx.astype("<u2") if small else idx
        chunks, views, blob = [v, n, col, uv, uv2, idx], [], b""
        for i, c in enumerate(chunks):
            raw = c.tobytes()
            views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": 34963 if i == 5 else 34962})
            blob += raw + b"\0" * (-len(raw) % 4)
        acc = lambda i, t, kind, **k: {"bufferView": i, "componentType": t, "count": len(v), "type": kind, **k}
        doc = {"asset": {"version": "2.0", "generator": "tools/hive_art.py"}, "scene": 0, "scenes": [{"nodes": [0]}],
               "nodes": [{"mesh": 0, "name": name}], "buffers": [{"byteLength": len(blob)}], "bufferViews": views,
               "accessors": [acc(0, 5126, "VEC3", min=v.min(0).tolist(), max=v.max(0).tolist()), acc(1, 5126, "VEC3"),
                             acc(2, 5121, "VEC4", normalized=True), acc(3, 5123, "VEC2", normalized=True), acc(4, 5123, "VEC2", normalized=True),
                             {"bufferView": 5, "componentType": 5123 if small else 5125, "count": len(idx), "type": "SCALAR"}],
               "meshes": [{"name": name, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2, "TEXCOORD_0": 3, "TEXCOORD_1": 4}, "indices": 5}]}]}
        text = json.dumps(doc, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        OUT.mkdir(parents=True, exist_ok=True)
        path = OUT / f"{name}.glb"
        path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text
                         + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
        return path


def hidden(p, n, fields, reach=.3, floor=True):
    """How open a corner is to the light, by feeling outward from it."""
    total = np.zeros(len(p), np.float32)
    for share, w in ((.12, .40), (.3, .28), (.6, .20), (1.0, .12)):
        h = reach * share
        q = p + n * h
        d = np.full(len(p), h, np.float32)
        for f in fields:
            d = np.minimum(d, f(q))
        if floor:
            d = np.minimum(d, np.maximum(q[:, 1], 0))
        total += w * np.clip((h - d) / h, 0, 1)
    return np.clip(1 - total * 1.15, .08, 1)


def thinness(block, p, n, most):
    """1 where light would come through, 0 where it is `most` thick."""
    return np.clip(1 - np.stack([-block.at(p - n * most * s) / (most * s) for s in (.35, .7, 1.0)]).mean(0), 0, 1)


# ---------------------------------------------------------------- eggs

_t = np.linspace(0, 1, 11)
_y = (1 - np.cos(_t * math.pi)) / 2
EGG = np.c_[.80 * np.sin(_t * math.pi) * (1.06 - .26 * (_y - .4)), _y]
EGG[[0, -1], 0] = 0


def egg(m, at, tall, lean, own, rings=None, sides=14, fields=(), tone="e2a662"):
    prof = EGG * [tall * .47, tall]
    v, f, up = lathe(prof, sides, lean, at, .05, int(own * 90))
    n = normals(v, f)
    shell = mix(rgb(tone), rgb("f3d6a2"), smooth(.35, 1.0, up)) * (.92 + .16 * noise(v, .11, 3))[:, None]
    m.add(v, f, shell, "egg", n, hidden(v, n, fields, .22), thin=up, glow=.9, own=own)


def eggs(which):
    """A clutch in its nest of chewed wax, each with something curled in it."""
    r = rng(100 + which)
    m = Model()
    spots = []
    big = 3 if which % 2 else 4
    for i in range(big):
        a = i * TAU / big + r.uniform(-.3, .3) + which
        q = .20 + .05 * r.random()
        spots.append((math.cos(a) * q, math.sin(a) * q, r.uniform(.52, .68), .16))
    for i in range(6):
        a = i * TAU / 6 + r.uniform(-.25, .25) + which * .6
        q = .47 + .07 * r.random()
        spots.append((math.cos(a) * q, math.sin(a) * q, r.uniform(.28, .46), .42))
    nest = Block((-1.0, -.12, -1.0), (1.0, .5, 1.0), .021)
    lumps = lambda p: .045 * (fbm(p, .16, which) - .5) + .02 * (noise(p, .05, 5) - .5)
    nest.add(ball((0, -.03, 0), (.74, .15, .74)), 0, 0, lumps)
    for i in range(17):
        a = i * TAU / 17 + r.uniform(-.2, .2)
        q = r.uniform(.60, .80)
        nest.add(ball((math.cos(a) * q, -.02, math.sin(a) * q), (r.uniform(.09, .20), r.uniform(.05, .10), r.uniform(.09, .20))), .10, 0, lumps)
    for i in range(9):
        a = i * TAU / 9 + r.uniform(-.3, .3)
        q = r.uniform(.80, .92)
        nest.add(ball((math.cos(a) * q, -.03, math.sin(a) * q), (r.uniform(.05, .10), r.uniform(.045, .065), r.uniform(.05, .10))), .08)
    shapes, set_ = [], []
    for x, z, tall, lean in spots:
        out = np.array([x, 0, z]) / max(math.hypot(x, z), 1e-3)
        base = upright(np.array([0, 1, 0]) + out * lean + r.normal(0, .05, 3))
        foot = np.array([x, .02 + .03 * r.random(), z])
        c = foot + base @ [0, tall * .47, 0]
        set_.append((foot, tall, base))
        shapes.append(ball(c, tall * .40))
        # Wax drawn up round the foot of each.
        nest.add(ball(foot + [0, .03, 0], (tall * .42, .12, tall * .42)), .09, 0, lumps)
        for k in range(3):
            a = r.uniform(0, TAU)
            d = np.array([math.cos(a), 0, math.sin(a)])
            nest.add(rod(foot + d * tall * .44, c + d * tall * .33 + [0, tall * r.uniform(-.1, .12), 0], .032, .010), .05, 0, lumps)
    fields = [s[0] for s in shapes]
    v, f, n = nest.skin(2300)
    keep = f[(v[f][:, :, 1] > -.03).any(1)]
    ao = .42 + .58 * hidden(v, n, [nest.at] + fields, .26)
    thin = thinness(nest, v, n, .09)
    tone = mix(rgb("a0662e"), rgb("ecba6a"), .2 + .8 * fbm(v, .12, 7)) * (.7 + .5 * smooth(0, .22, v[:, 1]))[:, None]
    m.add(v, keep, tone, "wax", n, ao, thin * .8, 0, .3)
    for i, (foot, tall, base) in enumerate(set_):
        egg(m, foot, tall, base, (i * .381 + which * .17) % 1, sides=20 if tall > .5 else 14,
            fields=[g for k, g in enumerate(fields) if k != i] + [nest.at], tone="dd9a52" if i % 3 else "e8b070")
    # Threads of silk from shell to shell.
    for i in range(9):
        a, b = r.choice(len(set_), 2, replace=False)
        p = set_[a][0] + set_[a][2] @ [0, set_[a][1] * r.uniform(.45, .8), 0]
        q = set_[b][0] + set_[b][2] @ [0, set_[b][1] * r.uniform(.45, .8), 0]
        s = np.linspace(0, 1, 6)[:, None]
        line = p + (q - p) * s - np.array([0, 1, 0]) * (np.sin(s * math.pi) * .05)
        v, f, _ = tube(line, .007, 3, False)
        m.add(v, f, rgb("d8c49a"), "wax", None, .8, 1.0, .1)
    m.light([(*(foot + base @ [0, tall * .45, 0]), .55) for foot, tall, base in set_], 1.0, .16, {KINDS["wax"]})
    return m


def broodling(which):
    """One great egg on its own: something will come out of it."""
    r = rng(150 + which)
    m = Model()
    nest = Block((-.75, -.1, -.75), (.75, .6, .75), .019)
    lumps = lambda p: .04 * (fbm(p, .13, 3 + which) - .5)
    shape = ball((0, .46, 0), (.315, .43, .315))
    for i in range(7):
        a = i * TAU / 7 + r.uniform(-.2, .2)
        d = np.array([math.cos(a), 0, math.sin(a)])
        nest.add(ball(d * r.uniform(.40, .50) - [0, .02, 0], (r.uniform(.10, .15), r.uniform(.06, .10), r.uniform(.10, .15))), .09, 0, lumps)
        nest.add(rod(d * .32 + [0, .08, 0], d * .30 + [0, r.uniform(.30, .52), 0], .055, .012), .05, 0, lumps)
    nest.add(ball((0, .0, 0), (.44, .12, .44)), .08, 0, lumps)
    v, f, n = nest.skin(1300)
    keep = f[(v[f][:, :, 1] > -.03).any(1)]
    tone = mix(rgb("946030"), rgb("e4ae62"), fbm(v, .10, 9)) * (.8 + .5 * smooth(0, .35, v[:, 1]))[:, None]
    m.add(v, keep, tone, "wax", n, hidden(v, n, [nest.at, shape[0]], .2), thinness(nest, v, n, .08) * .8, 0, .3)
    v, f, up = lathe(EGG * [.42, .92], 22, np.eye(3), (0, .0, 0), .04, which)
    n = normals(v, f)
    m.add(v, f, mix(rgb("d8924a"), rgb("f2cd92"), smooth(.3, 1, up)), "egg", n, hidden(v, n, [nest.at], .2), up, 1.0, .21 + which * .3)
    m.light([(0, .42, 0, 1.3)], 1.0, .28, {KINDS["wax"]})
    return m


# ---------------------------------------------------------------- comb

HEX = [(math.cos(math.radians(30 + 60 * i)), math.sin(math.radians(30 + 60 * i))) for i in range(6)]


def hexes(r, inside):
    """Middles of six-sided cells r from middle to corner, points up."""
    out = []
    for j in range(-40, 41):
        for i in range(-40, 41):
            x, y = (i + .5 * (j % 2)) * r * math.sqrt(3), j * r * 1.5
            if inside(x, y):
                out.append((x, y))
    return out


def comb(cells, r, seed, deep=None, edge=.06, full=.55, capped=.22, grubs=.06, slab=2600, thick=.30):
    """A sheet of cells in the flat, x across, y up and z out, to be bent
    afterwards. Returns the model and what shines in it."""
    q = rng(seed)
    m = Model()
    deep = deep or r * 1.5
    cells = np.array(cells)
    lamps = []
    two = math.sqrt(3) / 2
    ring = []
    for i in range(6):
        a, b = np.array(HEX[i]), np.array(HEX[(i + 1) % 6])
        ring += [a, (a + b) / 2]
    ring = np.array(ring)
    arc = unit(ring)
    # Which are full goes by patches, as bees and redjaws fill them.
    patch = noise(np.c_[cells, np.zeros(len(cells))], r * 5, seed)
    order = np.argsort(np.argsort(patch + q.random(len(cells)) * .35)) / max(1, len(cells) - 1)
    for i, (x, y) in enumerate(cells):
        what = "honey" if order[i] > 1 - full else "cap" if order[i] > 1 - full - capped else "bare"
        lift = q.uniform(-.10, .10) * r
        tone = q.uniform(.86, 1.1)
        # From the shared rim over a rounded lip and down the throat.
        rows = [(ring * r * 1.005, 0.0 - .06 * r, 1.0, "c8883e"), (ring * r * .93, lift + .10 * r, 1.0, "f0c47c"),
                ((ring * .35 + arc * two * .62) * r * .92, lift + .05 * r, .85, "d89a4a"),
                (arc * r * .72, lift - .22 * r, .55, "a8682a")]
        if what == "bare":
            rows += [(arc * r * .64, -deep * .7, .16, "4a260e")]
        v = np.concatenate([np.c_[p + [x, y], np.full(12, z)] for p, z, _, _ in rows])
        c = np.concatenate([np.repeat(rgb(h)[None] * tone, 12, 0) for *_, h in rows])
        a = np.concatenate([np.full(12, o) for _, _, o, _ in rows])
        f = []
        for k in range(len(rows) - 1):
            for j in range(12):
                a0, a1 = k * 12 + j, k * 12 + (j + 1) % 12
                f += [[a0, a1, a1 + 12], [a0, a1 + 12, a0 + 12]]
        m.add(v, f, c, "wax", None, a, np.r_[np.full(12, .4), np.full(24, .9), np.full(len(v) - 36, .6)], 0, q.random())
        # And what is in it.
        if what == "honey":
            z = lift - r * q.uniform(.10, .30)
            v = np.concatenate([np.c_[arc * r * .74 + [x, y], np.full(12, z + .05 * r)], np.c_[arc * r * .42 + [x, y], np.full(12, z - .02 * r)], [[x, y, z - .035 * r]]])
            f = [[j, (j + 1) % 12, 12 + (j + 1) % 12] for j in range(12)] + [[j, 12 + (j + 1) % 12, 12 + j] for j in range(12)] + [[12 + j, 12 + (j + 1) % 12, 24] for j in range(12)]
            hue = q.random()
            rich = mix(rgb("ff9a1e"), rgb("ffc850"), hue)
            bright = q.uniform(1.1, 2.1)
            m.add(v, f, np.concatenate([np.repeat(rich[None] * .62, 12, 0), np.repeat(rich[None] * .95, 12, 0), rich[None]]), "honey", None, 1.0,
                  np.r_[np.full(12, .25), np.full(13, .9)], np.r_[np.full(12, .35), np.full(12, .85), [1.0]] * bright, hue)
            lamps.append((x, y, z + r * .35, bright * .42))
        elif what == "cap":
            z = lift + r * .02
            rows = [(arc * r * .76, z), (arc * r * .55, z + r * q.uniform(.08, .16)), (arc * r * .25, z + r * q.uniform(.12, .24))]
            v = np.concatenate([np.c_[p * (1 + .06 * (q.random((12, 1)) - .5)) + [x, y], h + r * .05 * (q.random(12) - .5)] for p, h in rows] + [[[x, y, rows[2][1]]]])
            f = []
            for k in range(2):
                for j in range(12):
                    a0, a1 = k * 12 + j, k * 12 + (j + 1) % 12
                    f += [[a0, a1, a1 + 12], [a0, a1 + 12, a0 + 12]]
            f += [[24 + j, 24 + (j + 1) % 12, 36] for j in range(12)]
            tone = mix(rgb("c08a48"), rgb("e6bd80"), q.random())
            m.add(v, f, np.r_[np.repeat(tone[None] * .7, 12, 0), np.repeat(tone[None], 25, 0)], "wax", None, np.r_[np.full(12, .55), np.full(25, 1)], .8, .16, q.random())
        else:
            m.add(np.r_[np.c_[arc * r * .66 + [x, y], np.full(12, -deep * .68)], [[x, y, -deep * .75]]], [[j, (j + 1) % 12, 12] for j in range(12)],
                  rgb("2e1507"), "wax", None, .14, .3, 0, q.random())
            if q.random() < grubs / max(.05, 1 - full - capped):
                # A pale grub, curled up asleep.
                a = np.linspace(.4, TAU * .82, 9) + q.uniform(0, TAU)
                line = np.c_[x + np.cos(a) * r * .34, y + np.sin(a) * r * .34, -.30 * r + .08 * r * np.sin(a * 2)]
                v, f, up = tube(line, r * .235 * np.sin(np.linspace(.45, math.pi - .3, 9)) ** .6, 7)
                m.add(v, f, mix(rgb("f4e2bc"), rgb("d8b27c"), np.abs(np.sin(up * 25)) * .7), "wax", None, .8, .9, .22, q.random())
    # The wax they are sunk in: thick at the edge, running down in drips.
    lo, hi = cells.min(0) - r * 2.6, cells.max(0) + r * 2.6
    step = max(.022, r * .13)
    b = Block((lo[0], lo[1] - r * 3.2, -thick - .12), (hi[0], hi[1], .16), step)

    def body(p, _):
        from scipy.ndimage import distance_transform_edt, gaussian_filter
        face = p[:, :, 0]
        near = np.full(face.shape[:-1], 9.0, np.float32)
        for x, y in cells:
            near = np.minimum(near, np.hypot(face[..., 0] - x, face[..., 1] - y))
        held = near < r
        out = gaussian_filter((distance_transform_edt(~held) - distance_transform_edt(held)) * step, .8)[..., None]
        out = out - edge * (1.5 * fbm(p * [1, 1, .4], r * 2.6, seed) - .35)
        flat = np.abs(p[..., 2] + thick * .5 + .45 * r) - thick * .5
        d = np.hypot(np.maximum(out + .05, 0), np.maximum(flat + .05, 0)) + np.minimum(np.maximum(out + .05, flat + .05), 0) - .05
        lip = np.hypot(out - edge * .10, p[..., 2] + .02) - edge * (.55 + .7 * noise(p, r * 1.7, seed + 3))
        k = .05
        h = np.clip(.5 + .5 * (d - lip) / k, 0, 1)
        d = d + (lip - d) * h - k * h * (1 - h)
        return d + .012 * (noise(p, .06, 2) - .5)
    b.all(body)
    low = cells[cells[:, 1] < cells[:, 1].min() + (np.ptp(cells[:, 1]) * .5)]
    for x, y in low[q.permutation(len(low))[:max(3, len(low) // 3)]]:
        if any(np.hypot(*(np.array([x, y - r * 1.6]) - c)) < r * .9 for c in cells):
            continue
        y -= r * 1.1
        long = r * q.uniform(.8, 3.0)
        b.add(rod((x, y, -.04), (x + q.uniform(-.1, .1) * r, y - long, -.02), edge * .8, edge * .28), .05)
        b.add(ball((x, y - long, -.02), (edge * .42, edge * .62, edge * .42)), .04)
    v, f, n = b.skin(slab)
    ao = hidden(v, n, [b.at], .18, False)
    thin = thinness(b, v, n, .12)
    tone = mix(rgb("8a5020"), rgb("e8b060"), .15 + .85 * fbm(v, .20, seed)) * (.8 + .3 * thin)[:, None]
    m.add(v, f, tone, "wax", n, ao, thin, 0, .5)
    m.light(lamps, .9, r * 1.15, {KINDS["wax"]})
    return m, lamps


def amber(which):
    """Comb grown out from the wall, some of it full, some sealed, some bare."""
    q = rng(200 + which)
    r = [.150, .135, .165][which % 3]
    lobes = [[(0, .95, .80, .72), (.55, .62, .52, .50), (-.62, .55, .46, .42)],
             [(-.30, 1.05, .62, .82), (.45, .75, .58, .62)],
             [(0, .78, 1.02, .60), (.30, 1.35, .48, .42)]][which % 3]
    cells = hexes(r, lambda x, y: y > r * 1.1 and any(((x - a) / c) ** 2 + ((y - b) / d) ** 2 < 1 + .25 * (noise(np.array([x, y, 0]), .5, which) - .5) for a, b, c, d in lobes))
    m, _ = comb(cells, r, 210 + which, full=[.52, .60, .42][which % 3], grubs=.08, slab=2200)
    wide = 1.3
    m.bend(lambda v: np.c_[v[:, 0], v[:, 1] + .03 * np.sin(v[:, 0] * 3), v[:, 2] + .26 - .22 * (v[:, 0] / wide) ** 2 + .14 * np.sin(v[:, 1] * 1.6 + which) + .05 * np.sin(v[:, 0] * 4 + which)])
    # What has run down lies at its foot.
    foot = Block((-1.5, -.1, -.4), (1.5, .4, 1.0), .028)
    for i in range(9):
        x, z = q.uniform(-1.0, 1.0), q.uniform(.1, .5)
        foot.add(ball((x, -.02, z), (q.uniform(.12, .32), q.uniform(.05, .11), q.uniform(.10, .22))), .08, 0, lambda p: .03 * (fbm(p, .1, which) - .5))
    v, f, n = foot.skin(700)
    keep = f[(v[f][:, :, 1] > -.02).any(1)]
    sweet = smooth(.45, .62, noise(v, .35, which + 2))
    m.add(v, keep, mix(rgb("9a6228"), rgb("ffb03c"), sweet), "wax", n, hidden(v, n, [foot.at], .15), .5 + .4 * sweet, .06 + .34 * sweet * (.6 + .8 * noise(v, .07, 4)), .1)
    return m


def patch(which):
    """A smaller comb for hanging on the walls between."""
    r = [.125, .14, .115][which % 3]
    a, b = [(.62, .42), (.38, .66), (.82, .34)][which % 3]
    cells = hexes(r, lambda x, y: (x / a) ** 2 + (y / b) ** 2 < 1 + .5 * (noise(np.array([x, y, 0]), .35, which + 4) - .5))
    m, _ = comb(cells, r, 260 + which, full=[.35, .5, .25][which % 3], capped=.3, slab=900, thick=.22, edge=.05)
    m.bend(lambda v: np.c_[v[:, :2], v[:, 2] + .16 - .20 * (v[:, 0] / a) ** 2 * .6])
    return m


def throne(_):
    """The great comb the Queen lies before: sheets of it one behind another,
    grown up the wall like the pipes of an organ, held in ribs of her own shell."""
    q = rng(300)
    m = Model()
    r = .34
    great = hexes(r, lambda x, y: y > .55 and (x / 3.05) ** 2 + ((y - 2.35) / 2.95) ** 2 < 1 + .30 * (noise(np.array([x, y, 0]), 1.2, 3) - .5))
    middle, lamps = comb(great, r, 301, full=.66, capped=.18, grubs=.05, slab=5200, edge=.12, thick=.5)
    middle.bend(lambda v: np.c_[v[:, 0], v[:, 1], v[:, 2] - .55 - .085 * v[:, 0] ** 2 * .4 - .10 * (v[:, 1] - 2.4) + .10 * np.sin(v[:, 0] * 2.1)])
    m.join(middle)
    for side, tall, x, z, yaw, seed in ((-1, 2.3, -3.55, -.9, .52, 302), (1, 2.5, 3.5, -.9, -.50, 303), (-1, 1.35, -4.75, -.35, .95, 304), (1, 1.25, 4.7, -.4, -.98, 305)):
        s = .25
        cells = hexes(s, lambda a, b: b > .4 and (a / (1.0 + .1 * tall)) ** 2 + ((b - tall * .52) / (tall * .62)) ** 2 < 1 + .4 * (noise(np.array([a, b, 0]), .7, seed) - .5))
        wing, _ = comb(cells, s, seed, full=.5, capped=.25, grubs=.10, slab=1800, edge=.09, thick=.36)
        wing.bend(lambda v: np.c_[v[:, 0], v[:, 1], v[:, 2] - .14 * v[:, 0] ** 2 + .08 * np.sin(v[:, 1] * 2)])
        m.join(wing, turn([0, 1, 0], yaw), (x, 0, z))
    # Ribs, curving up and in, dark and polished.
    for i in range(11):
        a = -1.32 + 2.64 * i / 10
        x = math.sin(a) * 5.15
        z = -1.35 + math.cos(a) * 1.55
        tall = 2.0 + 2.5 * abs(math.sin(a)) ** 1.5 + q.uniform(-.25, .25) if i != 5 else 1.0
        if abs(x) < 2.2:
            tall *= .42
        s = np.linspace(0, 1, 11)
        lean = -.30 * math.copysign(1, x) if abs(x) > .3 else 0
        line = np.c_[x + lean * tall * s ** 2.2 + .12 * np.sin(s * 4 + i), -.2 + tall * s, z + .35 * np.sin(s * 2.6) - .55 * s ** 2]
        thick = (.27 if abs(x) > 2.2 else .17) * (1 - s ** 1.4 * .93) * (1 + .13 * np.sin(s * 34))
        v, f, up = tube(line, thick, 9)
        m.add(v, f, mix(rgb("55201a"), rgb("d0683c"), smooth(.1, 1, up) * .8 + .2 * noise(v, .2, i)), "shell", None, .35 + .65 * smooth(0, .25, up), smooth(.6, 1, up), .02, q.random())
    # Wax gathered at its foot, honey standing in the hollows.
    b = Block((-5.6, -.2, -2.4), (5.6, 1.5, 1.4), .062)
    lumps = lambda p: .10 * (fbm(p, .35, 8) - .5)
    for i in range(46):
        a = q.uniform(-1.4, 1.4)
        x, z = math.sin(a) * q.uniform(1.5, 5.0), -1.15 + math.cos(a) * q.uniform(.3, 1.65)
        w = q.uniform(.25, .75)
        b.add(ball((x, -.05, z), (w, q.uniform(.12, .46) * (1.3 - z * .35), w * q.uniform(.6, 1))), .22, 0, lumps)
    for i in range(16):
        x = q.uniform(-4.2, 4.2)
        tall = q.uniform(.35, 1.25)
        z = -1.25 + q.uniform(0, .5)
        b.add(rod((x, 0, z), (x + q.uniform(-.1, .1), tall, z - .1), .16, .06), .14, 0, lumps)
    v, f, n = b.skin(5200)
    keep = f[(v[f][:, :, 1] > -.04).any(1)]
    sweet = smooth(.50, .60, noise(v, .8, 5)) * smooth(.55, .95, n[:, 1])
    tone = mix(mix(rgb("6e3a14"), rgb("c88a42"), fbm(v, .4, 6)), rgb("ffae38"), sweet)
    m.add(v, keep, tone, "wax", n, hidden(v, n, [b.at], .4), .35 + .5 * sweet, .08 + .8 * sweet, .4)
    m.light([(x, y, z - .45, w * .8) for x, y, z, w in lamps], .55, .55, {KINDS["wax"], KINDS["shell"]})
    # Her own eggs, close under it.
    for i, (x, z) in enumerate(((-2.35, .15), (-1.75, .38), (-2.05, .52), (2.2, .2), (1.72, .45), (2.62, .40), (-2.9, .32), (3.05, .15))):
        tall = q.uniform(.5, .8)
        egg(m, np.array([x, .10, z]), tall, upright([q.normal(0, .16), 1, q.normal(.1, .12)]), q.random(), sides=14, fields=[b.at])
    return m


# ---------------------------------------------------------------- resin

def resin(which):
    """Red resin, welled out of the wall in runs and set hard, still hot inside."""
    q = rng(400 + which)
    b = Block((-1.35, -.12, -.6), (1.35, 1.75, .95), .024)
    lumps = lambda p: .06 * (fbm(p * [1, .5, 1], .20, which) - .5)
    crown = lambda x: (1.35 - .55 * abs(x + .2 * math.sin(which)) ** 1.3) * (.80 + .4 * noise(np.array([x, 0, 0]), .32, which))
    # A sheet against the wall, thin at the top and thick below.
    for x in np.linspace(-.85, .85, 12):
        tall = float(crown(x)) * q.uniform(.75, 1.0)
        b.add(rod((x, tall, -.42), (x * 1.08, .05, -.22), .05, .15), .12, 0, lumps)
    for i in range(12):
        x = q.uniform(-.80, .80)
        p = np.array([x, float(crown(x)) * q.uniform(.55, 1.05), -.36])
        w = q.uniform(.035, .075)
        while p[1] > .08:
            to = p + [q.uniform(-.045, .045), -q.uniform(.10, .20), q.uniform(.01, .055)]
            b.add(rod(p, to, w, w * 1.10), .06, 0, lumps)
            w = min(w * 1.10, .17)
            p = to
            if q.random() < .12 and p[1] > .25:     # some set as they hung
                b.add(ball(p - [0, w * .8, 0], (w * 1.05, w * 1.5, w * 1.05)), .03)
                break
        else:
            b.add(ball((p[0], -.01, p[2] + .05), (w * 2.1, .09, w * 1.9)), .14, 0, lumps)
    for i in range(7):
        a = q.uniform(.15, math.pi - .15)
        x, z = math.cos(a) * q.uniform(.45, 1.0), .05 + math.sin(a) * q.uniform(.15, .5)
        tall = q.uniform(.08, .34)
        b.add(rod((x, -.03, z), (x + q.uniform(-.04, .04), tall, z - .02), .10, .035), .10, 0, lumps)
    for i in range(24):
        x, z = q.uniform(-1.0, 1.0), q.uniform(-.1, .60)
        s = q.uniform(.03, .085)
        b.add(ball((x, s * .55, z), s), .02)
    v, f, n = b.skin(3200)
    keep = f[(v[f][:, :, 1] > -.03).any(1)]
    thin = thinness(b, v, n, .16)
    ao = hidden(v, n, [b.at], .22)
    flow = fbm(v * [1, .22, 1], .11, which + 3)
    tone = mix(rgb("4a0806"), rgb("d8301a"), np.clip(thin * .8 + .45 * flow, 0, 1))
    tone = mix(tone, rgb("ff8a3c"), smooth(.70, 1.0, thin * .7 + .45 * flow))
    # Hottest in the folds between the runs, where it is newest.
    heat = (.12 + 1.5 * smooth(.95, .35, ao)) * (.35 + .9 * smooth(.35, .75, flow)) + .55 * thin ** 2
    m = Model()
    m.add(v, keep, tone, "honey", n, .35 + .65 * ao, .3 + .7 * thin, heat * (1.1 - .5 * smooth(.3, 1.4, v[:, 1])), .7)
    return m


def drip(which):
    """The same, on the wall between."""
    q = rng(440 + which)
    b = Block((-.65, -1.3, -.3), (.65, .35, .35), .016)
    lumps = lambda p: .04 * (fbm(p, .15, which) - .5)
    for i in range(3 + which % 2):
        x = q.uniform(-.34, .34)
        p = np.array([x, q.uniform(-.1, .15), -.04])
        w = q.uniform(.055, .085)
        b.add(ball(p, (w * 3.2, w * 1.8, w * 1.2)), .08, 0, lumps)
        for k in range(int(q.integers(3, 7))):
            to = p + [q.uniform(-.03, .03), -q.uniform(.10, .2), q.uniform(-.005, .02)]
            b.add(rod(p, to, w, w * .72), .04, 0, lumps)
            p, w = to, max(w * .72, .017)
        b.add(ball(p, (w * 1.8, w * 2.6, w * 1.8)), .03)
    v, f, n = b.skin(900)
    thin = thinness(b, v, n, .10)
    flow = fbm(v * [1, .3, 1], .10, which)
    m = Model()
    m.add(v, f, mix(rgb("7a1a10"), rgb("ff5a2c"), np.clip(thin * .8 + .4 * flow, 0, 1)), "honey", n, hidden(v, n, [b.at], .15, False), .3 + .7 * thin, .50 + .55 * smooth(.45, .8, flow) + .6 * thin * smooth(-.15, -.8, v[:, 1]), .7)
    return m


# ---------------------------------------------------------------- what grows

CAP = np.array([(1.0, -.10), (1.06, .02), (.98, .18), (.80, .38), (.55, .55), (.28, .65), (0, .69)])
GILL = np.array([(.13, .16), (.42, .10), (.78, .00), (1.0, -.10)])


def toadstool(m, foot, tall, wide, lean, own, sides=12, pale="9af2e0", deep="1f8f92"):
    q = rng(int(own * 1e4) + 3)
    foot = np.asarray(foot, float)
    s = np.linspace(0, 1, 6)
    bend = np.asarray(lean, float)
    line = foot + np.outer(s, [0, tall, 0]) + np.outer(s ** 2, bend * tall)
    w = wide * .16
    v, f, up = tube(line, w * (1.35 - .65 * s + .25 * s ** 4), 7, False)
    m.add(v, f, mix(rgb("2c5450"), rgb("a8d8c8"), smooth(.1, 1, up)), "fungus", None, .4 + .6 * smooth(0, .4, up), .7, .10 + .55 * smooth(.45, 1, up) ** 2, own)
    base = upright(np.array([0, 1, 0]) + bend * 1.6)
    head = line[-1]
    flat = q.uniform(.8, 1.25)
    v, f, up = lathe(CAP * [wide, wide * flat], sides, base, head, .10, int(own * 77))
    spots = smooth(.66, .78, noise(v, wide * .34, int(own * 50)))
    tone = mix(mix(rgb(pale), rgb(deep), smooth(.0, .75, up)), rgb("d8fff4"), spots * .8)
    m.add(v, f, tone, "fungus", None, 1.0, 1 - .7 * up, .30 + 1.25 * (1 - smooth(0, .55, up)) + .6 * spots, own)
    v, f, up = lathe(GILL * [wide, wide * flat], sides, base, head, .10, int(own * 77))
    m.add(v, f[:, ::-1] if normals(v, f)[:, 1].mean() > 0 else f, mix(rgb("c8fff0"), rgb("58d8c8"), up), "fungus", None, .8, .9, 1.5 - .5 * up, own)


def glowcaps(which):
    q = rng(500 + which)
    m = Model()
    b = Block((-.75, -.1, -.75), (.75, .3, .75), .026)
    for i in range(9):
        a = q.uniform(0, TAU)
        d = .42 * math.sqrt(q.random())
        b.add(ball((math.cos(a) * d, -.03, math.sin(a) * d), (q.uniform(.12, .28), q.uniform(.06, .14), q.uniform(.12, .28))), .07, 0, lambda p: .05 * (fbm(p, .08, which) - .5))
    v, f, n = b.skin(520)
    keep = f[(v[f][:, :, 1] > -.03).any(1)]
    moss = fbm(v, .10, which)
    m.add(v, keep, mix(rgb("22281c"), rgb("4e7058"), moss), "dull", n, hidden(v, n, [b.at], .16), .3, .10 * moss, .2)
    lamps = []
    spots = []
    for i in range(13):
        a = i * 2.4 + which
        d = .115 * math.sqrt(i) + q.uniform(-.02, .03)
        tall = [.72, .56, .60, .44, .36, .40, .26, .30, .20, .24, .15, .18, .12][i] * q.uniform(.85, 1.2)
        wide = tall * q.uniform(.24, .34) + .025
        foot = (math.cos(a) * d, .02, math.sin(a) * d)
        out = np.array([math.cos(a), 0, math.sin(a)]) * (.10 + .55 * d) + q.normal(0, .06, 3) * [1, 0, 1]
        toadstool(m, foot, tall, wide, out, (i * .137 + which * .31) % 1, 14 if i < 4 else 10)
        lamps.append((*(np.array(foot) + [out[0] * tall, tall * .8, out[2] * tall]), wide * 5))
    m.light(lamps, .5, .16, {KINDS["dull"]})
    return m


def sprig(which):
    """A few small ones for the foot of a wall."""
    q = rng(540 + which)
    m = Model()
    for i in range(5 + which % 3):
        a = i * 2.4 + which
        d = .07 * math.sqrt(i) * 1.4
        tall = q.uniform(.07, .24)
        toadstool(m, (math.cos(a) * d * 1.6, -.02, math.sin(a) * d), tall, tall * .30 + .014, np.array([math.cos(a) * .3, 0, math.sin(a) * .3 + .15]), q.random(), 8)
    return m


def fungus_bed(which):
    """A bed of chewed leaf, with what the redjaws grow on it."""
    q = rng(560 + which)
    m = Model()
    b = Block((-1.55, -.12, -1.3), (1.55, .5, 1.3), .036)
    lumps = lambda p: .10 * (fbm(p, .20, which) - .5) + .03 * (noise(p, .06, 1) - .5)
    for i in range(20):
        a, d = q.uniform(0, TAU), math.sqrt(q.random())
        b.add(ball((math.cos(a) * d * 1.0, -.02, math.sin(a) * d * .78), (q.uniform(.22, .44), q.uniform(.08, .20) * (1.25 - .7 * d), q.uniform(.2, .4))), .10, 0, lumps)
    v, f, n = b.skin(1500)
    keep = f[(v[f][:, :, 1] > -.03).any(1)]
    mould = smooth(.45, .70, fbm(v, .22, which + 9))
    tone = mix(mix(rgb("443c26"), rgb("7c7a48"), fbm(v, .07, 3)), rgb("a8c4ac"), mould * .75)
    m.add(v, keep, tone, "dull", n, hidden(v, n, [b.at], .18), .2, .05 + .16 * mould, .2)
    # Scraps of leaf that have not gone down yet.
    for i in range(26):
        a, d = q.uniform(0, TAU), math.sqrt(q.random()) * 1.12
        x, z = math.cos(a) * d * 1.12, math.sin(a) * d * .9
        y = 0
        for h in np.linspace(.45, 0, 24):
            if b.at(np.array([[x, h, z]]))[0] < 0:
                y = h
                break
        s, yaw = q.uniform(.07, .16), q.uniform(0, TAU)
        flat = np.array([(-1, 0, 0), (-.35, .16, .42), (.4, .10, .36), (1, .02, 0), (.4, .10, -.36), (-.35, .16, -.42), (0, .02, 0)]) * [s, s * .6, s]
        v = flat @ (turn([0, 1, 0], yaw) @ turn([1, 0, 0], q.normal(0, .3))).T + [x, y + .012, z]
        ring = np.array([[6, k, (k + 1) % 6] for k in range(6)])
        if normals(v, ring)[:, 1].mean() < 0:
            ring = ring[:, ::-1]
        m.add(v, ring, [rgb("5c6a2a"), rgb("7a6a2c"), rgb("46552a"), rgb("6a4a22")][i % 4] * q.uniform(.7, 1.15), "dull", None, .85, .6, 0, q.random())
    lamps = []
    for i in range(44):
        a, d = i * 2.39996, math.sqrt((i + .5) / 44)
        x, z = math.cos(a) * d * 1.08 + q.normal(0, .04), math.sin(a) * d * .84 + q.normal(0, .04)
        y = 0
        for h in np.linspace(.45, 0, 40):
            if b.at(np.array([[x, h, z]]))[0] < .004:
                y = h
                break
        tall = q.uniform(.14, .44) * (1.2 - .55 * d)
        w = q.uniform(.017, .030)
        s = np.linspace(0, 1, 6)
        lean = np.array([math.cos(a) * d * .22 + q.normal(0, .08), 0, math.sin(a) * d * .22 + q.normal(0, .08)])
        line = np.array([x, y - .02, z]) + np.outer(s, [0, tall, 0]) + np.outer(s ** 2, lean * tall * 2)
        v, f, up = tube(line, w * (1.0 - .25 * np.sin(s * 3) + 1.15 * smooth(.62, .92, s)), 6)
        tip = "8ff0dc" if i % 4 else "e8fff0"
        m.add(v, f, mix(rgb("8f9676"), rgb(tip), smooth(.45, .95, up)), "fungus", None, .35 + .65 * smooth(0, .5, up), .5 + .5 * up, .05 + .95 * smooth(.6, 1, up), q.random())
        lamps.append((*line[-1], .5))
        if i % 9 == 0:
            toadstool(m, (x + .09, y - .02, z), tall * .7, tall * .22, (lean + [.1, 0, 0]), q.random(), 9, "bff8e4", "3aa89a")
    m.light(lamps, .22, .13, {KINDS["dull"]})
    return m


def glowworms(which):
    """Threads let down from a web under the roof, a drop of light on each."""
    q = rng(600 + which)
    m = Model()
    tops = []
    for i in range(15):
        x, z = q.uniform(-1.0, 1.0), q.uniform(-.55, .22)
        top = q.uniform(2.55, 3.15) + .25 * z
        tops.append(np.array([x, top, z]))
        low = top - q.uniform(.45, 1.75)
        s = np.linspace(0, 1, 7)
        line = np.c_[x + .03 * np.sin(s * 7 + i), top + (low - top) * s, z + .02 * np.cos(s * 5 + i)]
        v, f, up = tube(line, .0055 + .003 * s, 3, False)
        m.add(v, f, mix(rgb("55603a"), rgb("c8e89a"), up), "wax", None, 1, 1, .12 + .5 * up ** 2, q.random())
        for k in range(int(q.integers(3, 6))):
            y = low + (top - low) * k * q.uniform(.13, .22)
            w = (.034 if k == 0 else .021 - .002 * k) * q.uniform(.85, 1.25)
            sx = line[np.argmin(np.abs(line[:, 1] - y))]
            v, f, up = lathe([(0, -1.5 * w), (.75 * w, -.9 * w), (w, -.1 * w), (.62 * w, .8 * w), (0, 1.7 * w)], 7, np.eye(3), (sx[0], y, sx[2]))
            m.add(v, f, mix(rgb("f4ffcf"), rgb("b4e070"), up), "honey", None, 1, .9, 2.6 if k == 0 else 1.6, q.random())
    # The web they hang from.
    for i in range(26):
        a, b = q.choice(len(tops), 2, replace=False)
        if np.linalg.norm(tops[a] - tops[b]) > .9:
            continue
        s = np.linspace(0, 1, 5)[:, None]
        v, f, _ = tube(tops[a] + (tops[b] - tops[a]) * s - np.array([0, .06, 0]) * np.sin(s * math.pi), .006, 3, False)
        m.add(v, f, rgb("a8a878"), "wax", None, .9, 1, .08)
    return m


def branch(m, q, p, way, w, long, depth, wall, tones, sides=6):
    """A root: it wanders, thins, and sends out smaller ones."""
    n = max(4, int(long / .11))
    line, r = [np.array(p, float)], [w]
    d = np.array(way, float)
    for i in range(n):
        d = unit(d + q.normal(0, .20, 3) + np.array([0, -.10, 0]))
        nxt = line[-1] + d * long / n
        nxt[2] = max(nxt[2], wall(nxt[1]))
        line.append(nxt)
        r.append(w * (1 - .80 * (i + 1) / n) + .0025)
        if depth and i > 0 and q.random() < .34:
            side = unit(d + q.normal(0, .75, 3) * [1, .6, .5])
            branch(m, q, line[-1], side, r[-1] * .62, long * q.uniform(.28, .55) * (1 - .5 * i / n), depth - 1, wall, tones, max(3, sides - 2))
    v, f, up = tube(line, np.array(r) * (1 + .12 * np.sin(np.arange(len(r)) * 2.1)), sides)
    m.add(v, f, mix(tones[0], tones[1], np.clip(noise(v, .07, 4) * .8 + up * .3, 0, 1)), "root", None, .55 + .45 * smooth(0, .5, up), .5 * up, 0, q.random())


def roots(which):
    q = rng(700 + which)
    m = Model()
    tones = (rgb("4a3626"), rgb("b48e60"))
    for i in range(6):
        x = -1.0 + 2.0 * i / 5 + q.uniform(-.15, .15)
        branch(m, q, (x, 3.35, -.62), unit(np.array([q.uniform(-.3, .3), -1, .35])), q.uniform(.035, .085), q.uniform(1.5, 3.3), 2, lambda y: -.62 + .34 * smooth(3.4, 2.4, y), tones, 7)
    return m


def rootfall(which):
    """A few, for the lip of a wall. Nought is where the wall's top edge is."""
    q = rng(740 + which)
    m = Model()
    tones = (rgb("463324"), rgb("aa8558"))
    for i in range(3 + which % 2):
        branch(m, q, (q.uniform(-.45, .45), .08, -.35), unit(np.array([q.uniform(-.4, .4), -.25, 1.0])), q.uniform(.022, .05), q.uniform(.9, 1.9), 1,
               lambda y: .06 + .10 * smooth(0, -.5, y) if y < .02 else -.4, tones, 5)
    return m


# ---------------------------------------------------------------- clay

CLAY = (rgb("8c8c8c"), rgb("d8d8d8"))


def clay(v, seed=0):
    """Earth is painted in greys: the deck it stands in gives it its colour."""
    return mix(CLAY[0], CLAY[1], np.clip(.15 + .8 * fbm(v, .22, seed), 0, 1))


def pellets(b, q, spots, lo, hi, k=.02, seed=0):
    for x, y, z in spots:
        s = q.uniform(lo, hi)
        b.add(ball((x, y, z), s * q.uniform(.8, 1.15, 3)), k, 0, lambda p: s * .30 * (noise(p, s * .9, seed) - .5))


def spoil(which):
    """What was dug out, carried here a mouthful at a time."""
    q = rng(800 + which)
    b = Block((-1.15, -.12, -1.15), (1.15, .85, 1.15), .027)
    b.add(ball((0, -.05, 0), (.74, .42, .74)), 0, 0, lambda p: .08 * (fbm(p, .2, which) - .5))
    spots = []
    for i in range(150):
        a, d = q.uniform(0, TAU), q.random() ** .5 * .98
        y = max(.03, .40 * math.sqrt(max(0, 1 - (d / .80) ** 2)))
        spots.append((math.cos(a) * d, y, math.sin(a) * d))
    pellets(b, q, spots, .045, .12, .016, which)
    v, f, n = b.skin(3400)
    keep = f[(v[f][:, :, 1] > -.03).any(1)]
    m = Model()
    m.add(v, keep, clay(v, which) * (.72 + .32 * noise(v, .13, which + 5))[:, None], "earth", n, hidden(v, n, [b.at], .16), 0, 0, .1)
    return m


def rubble(which):
    """The same, fallen at the foot of a wall. +z is out from it."""
    q = rng(820 + which)
    b = Block((-.8, -.1, -.6), (.8, .5, .6), .024)
    spots = []
    for i in range(26 + 6 * which):
        x, z = q.normal(0, .32), -.28 + abs(q.normal(0, .26))
        spots.append((np.clip(x, -.66, .66), .02 + max(0, .16 - .34 * max(0, z + .2) - .12 * abs(x)) * q.random(), min(z, .5)))
    pellets(b, q, spots, .035, .15, .02, which)
    b.add(ball((0, -.05, -.4), (.62, .20, .30)), .08, 0, lambda p: .08 * (fbm(p, .15, which) - .5))
    v, f, n = b.skin(850)
    keep = f[(v[f][:, :, 1] > -.02).any(1)]
    m = Model()
    m.add(v, keep, clay(v, which + 3) * (.75 + .3 * noise(v, .16, which))[:, None], "earth", n, hidden(v, n, [b.at], .16), 0, 0, .1)
    return m


def spur(which):
    """Clay heaped against a wall and worked into a point, as jaws leave it."""
    q = rng(840 + which)
    tall = [1.9, 1.35, 2.3, 1.0][which % 4]
    b = Block((-.75, -.15, -.8), (.75, tall + .25, .65), .034)
    lumps = lambda p: .10 * (fbm(p, .30, which) - .5) + .035 * (noise(p * [1, 2.2, 1], .11, which) - .5)
    for i in range(3 + which % 2):
        x, z = q.uniform(-.36, .36), q.uniform(-.38, -.05)
        h = tall * (1.0 if i == 0 else q.uniform(.35, .7))
        p = np.array([x, -.1, z])
        w = .26 if i == 0 else .19
        for s in np.linspace(.16, 1, 7):
            to = np.array([x * (1 - .3 * s) + .05 * math.sin(s * 5 + i), h * s, z - .20 * s])
            b.add(rod(p, to, w, w * .80), .08, 0, lumps)
            p, w = to, w * .80
    b.add(ball((0, -.05, -.25), (.62, .22, .46)), .14, 0, lumps)
    v, f, n = b.skin(1000)
    keep = f[(v[f][:, :, 1] > -.03).any(1)]
    m = Model()
    m.add(v, keep, clay(v, which + 6), "earth", n, hidden(v, n, [b.at], .25), 0, 0, .1)
    return m


def pillar(which):
    """Clay left standing from floor to roof, waisted, fluted by many small jaws.
    Its top goes into the dark as the cut tops of the walls do."""
    q = rng(860 + which)
    top = 3.75
    b = Block((-1.5, -.3, -1.5), (1.5, top + .1, 1.5), .042)

    def body(p, _):
        y = p[..., 1]
        u = y / top
        lean = .10 * np.sin(u * 4 + which)
        x, z = p[..., 0] - lean, p[..., 2] - .08 * np.cos(u * 3 + which * 2)
        a = np.arctan2(z, x)
        w = .50 + .40 * np.clip(1 - u * 2.6, 0, 1) ** 2 + .46 * np.clip(u * 1.9 - .95, 0, 1) ** 2
        flutes = .055 * np.abs(np.sin(a * 5 + which + 1.6 * np.sin(u * 5) + 2 * noise(p, .8, which))) * np.clip(1.4 - np.abs(u - .5) * 1.6, 0, 1)
        courses = .020 * np.sin(y * 21 + 3 * noise(p, .5, which))
        return (np.hypot(x, z) - w + flutes + courses - .16 * (fbm(p, .42, which) - .5) - .04 * (noise(p, .10, 3) - .5)) * .8
    b.all(body)
    for i in range(9):
        a = i * TAU / 9 + q.uniform(-.3, .3)
        b.add(rod((math.cos(a) * q.uniform(.85, 1.05), -.05, math.sin(a) * q.uniform(.85, 1.05)), (math.cos(a) * .42, q.uniform(.5, 1.2), math.sin(a) * .42), .15, .10), .16, 0,
              lambda p: .07 * (fbm(p, .2, which) - .5))
    b.all(lambda p, d: np.maximum(d, p[..., 1] - top))
    v, f, n = b.skin(4600)
    keep = f[(v[f][:, :, 1] > -.05).any(1)]
    # Dimmer as it rises, and cut across like the walls: a broken rim of raw
    # earth, and then nothing.
    cut = smooth(top - .06, top - .01, v[:, 1])
    from_axis = np.hypot(v[:, 0] - .10 * math.sin(4 + which), v[:, 2] - .08 * math.cos(3 + which * 2))
    dark = (.80 + .20 * smooth(top - .1, top - 2.1, v[:, 1])) * (1 - cut) + cut * (.42 + .42 * smooth(.30, .80, from_axis))
    m = Model()
    ao = .30 + .70 * hidden(v, n, [b.at], .35)
    m.add(v, keep, clay(v, which + 8) * (.82 + .25 * noise(v * [1, 3, 1], .3, which))[:, None] * dark[:, None], "earth", n, ao, 0, 0, .1)
    return m


def pebbles(which):
    """Crumbs for the floor."""
    q = rng(880 + which)
    m = Model()
    for i in range(9 + 3 * which):
        a, d = q.uniform(0, TAU), .85 * math.sqrt(q.random())
        s = q.uniform(.018, .062) if i else .085
        v, f, _ = lathe([(0, -.4), (.8, -.35), (1, .1), (.62, .62), (0, .78)], 6, turn([0, 1, 0], q.uniform(0, 6)) @ np.diag([s * q.uniform(.8, 1.4), s * .8, s]), (math.cos(a) * d, s * .25, math.sin(a) * d), .3, i)
        m.add(v, f, clay(v, i) * q.uniform(.7, 1.15), "earth", None, np.clip(.35 + v[:, 1] / s * .7, .3, 1), 0, 0, .1)
    return m


# ---------------------------------------------------------------- stores, shells, timber

def larder(which):
    """Seed, leaf and a farmer's lost barley, packed together."""
    q = rng(900 + which)
    b = Block((-1.2, -.12, -1.2), (1.2, 1.05, 1.2), .024)
    b.add(ball((0, -.08, 0), (.80, .62, .80)), 0, 0, lambda p: .10 * (fbm(p, .25, which) - .5))
    tones = [rgb(c) for c in ("6a4a24", "e0b858", "c8843c", "8a9a48", "a85c34", "d8cc92")]
    for i in range(170):
        a, d = q.uniform(0, TAU), math.sqrt(q.random()) * 1.0
        y = max(.03, .56 * math.sqrt(max(0, 1 - (d / .84) ** 2)))
        s = q.uniform(.045, .115)
        way = unit(q.normal(0, 1, 3) * [1, .5, 1]) * s * .8
        c = np.array([math.cos(a) * d, y, math.sin(a) * d])
        b.add(rod(c - way, c + way, s * .62, s * .40), .008, 1 + int(q.integers(0, 5)))
    v, f, n = b.skin(4200)
    keep = f[(v[f][:, :, 1] > -.03).any(1)]
    who = b.whose(v - n * .012)
    m = Model()
    m.add(v, keep, np.stack(tones)[who] * (.78 + .4 * noise(v, .05, which))[:, None], "dull", n, hidden(v, n, [b.at], .14), .15, 0, .4)
    # Ears of barley, sticking out as they were dragged in.
    for i in range(9):
        a = q.uniform(0, TAU)
        d = q.uniform(.25, .75)
        p = np.array([math.cos(a) * d, .50 * math.sqrt(max(0, 1 - (d / .9) ** 2)), math.sin(a) * d])
        way = unit(np.array([math.cos(a) * .8, q.uniform(.4, 1.1), math.sin(a) * .8]))
        long = q.uniform(.28, .5)
        s = np.linspace(-.3, 1, 6)[:, None]
        v, f, _ = tube(p + way * long * s - np.array([0, .10, 0]) * np.clip(s, 0, 1) ** 2, .008, 4)
        m.add(v, f, rgb("c8a050"), "dull", None, .9, .5, 0, .4)
        for k in range(12):
            c = p + way * long * (.55 + .045 * k) - np.array([0, .10, 0]) * (.55 + .045 * k) ** 2
            out = unit(np.cross(way, [math.cos(k * 2.1), .3, math.sin(k * 2.1)]))
            v, f, _ = lathe([(0, 0), (.011, .012), (.013, .026), (0, .055)], 4, upright(way * .8 + out * .8), c)
            m.add(v, f, mix(rgb("d8a848"), rgb("f0d080"), q.random()), "dull", None, .95, .6, 0, .4)
    return m


def husk(which):
    """The shell of a redjaw that has grown out of it, split down the back."""
    q = rng(920 + which)
    m = Model()

    def shell(c, r, base, gap, seed, tone):
        # Half a hollow plate: turned, opened along the top, with a thick lip.
        rows, sides = 7, 13
        v, up = [], []
        for layer, s in ((0, 1.0), (1, .86)):
            for i in range(rows):
                t = -1 + 2 * i / (rows - 1)
                w = math.sqrt(max(.02, 1 - (t * .97) ** 2))
                for j in range(sides):
                    a = math.pi / 2 + gap + (TAU - 2 * gap) * j / (sides - 1) + .10 * math.sin(i * 2.3 + seed) * (1 if j in (0, sides - 1) else 0)
                    v.append((math.cos(a) * w * r[0] * s, math.sin(a) * w * r[1] * s, t * r[2] * (1 if not layer else .97)))
                    up.append(1 - layer)
        v = np.array(v) @ base.T + c
        f = []
        for layer in (0, 1):
            o = layer * rows * sides
            for i in range(rows - 1):
                for j in range(sides - 1):
                    a0 = o + i * sides + j
                    quad = [[a0, a0 + 1, a0 + sides + 1], [a0, a0 + sides + 1, a0 + sides]]
                    f += quad if layer else [t[::-1] for t in quad]
        o = rows * sides
        for i in range(rows - 1):
            for j, flip in ((0, False), (sides - 1, True)):
                a0, b0 = i * sides + j, i * sides + j + o
                quad = [[a0, a0 + sides, b0 + sides], [a0, b0 + sides, b0]]
                f += [t[::-1] for t in quad] if flip else quad
        up = np.array(up)
        band = .5 + .5 * np.sin(v @ base[:, 2] * 34)
        paint = mix(mix(rgb("a04a2c"), rgb("f0a878"), noise(v, .12, seed) * .7 + .3 * band), rgb("8a4028"), (1 - up) * .55)
        m.add(v, f, paint * tone, "shell", None, np.where(up > 0, .9, .75), .75, 0, q.random())

    yaw = q.uniform(0, TAU)
    way = turn([0, 1, 0], yaw)
    along = way @ [0, 0, 1]
    roll = way @ turn([0, 0, 1], q.uniform(-.5, .5))
    shell(np.array([0, .19, 0]) + along * .42, (.27, .23, .36), roll, .55, 1, 1.0)
    shell(np.array([0, .17, 0]) - along * .02, (.17, .16, .22), roll @ turn([1, 0, 0], .15), .7, 2, .92)
    shell(np.array([0, .15, 0]) - along * .38 + way @ [q.uniform(-.1, .1), 0, 0], (.18, .14, .19), roll @ turn([0, 1, 0], q.uniform(-.5, .5)), .45, 3, 1.05)
    for side in (-1, 1):
        # Jaws, and legs folded or lying where they dropped.
        root = np.array([0, .10, 0]) - along * .52 + way @ [side * .08, 0, 0]
        s = np.linspace(0, 1, 6)
        bend = np.outer(s, -along * .24) + np.outer(np.sin(s * math.pi), way @ [side * .08, 0, 0])
        v, f, up = tube(root + bend, .034 * (1 - .75 * s), 6)
        m.add(v, f, mix(rgb("a0452a"), rgb("f49a60"), up), "shell", None, .9, .5, 0, q.random())
        for i in range(3):
            hip = np.array([0, .13, 0]) + along * (-.12 + .13 * i) + way @ [side * .13, 0, 0]
            knee = hip + way @ [side * q.uniform(.14, .24), q.uniform(.06, .20), q.uniform(-.1, .1)]
            foot = knee + way @ [side * q.uniform(.12, .26), 0, q.uniform(-.2, .2)]
            foot[1] = .015
            v, f, up = tube(np.array([hip, (hip + knee) / 2 + [0, .02, 0], knee, (knee * .4 + foot * .6), foot]), [.022, .026, .020, .013, .006], 5)
            m.add(v, f, mix(rgb("a85638"), rgb("e09a72"), up), "shell", None, .85, .6, 0, q.random())
    for i in range(7):
        a, d = q.uniform(0, TAU), q.uniform(.55, .95)
        s = q.uniform(.05, .13)
        v = np.array([(-1, 0, 0), (-.2, .3, .6), (.8, .15, .4), (1, 0, -.2), (.1, .25, -.6), (0, .42, 0)]) * [s, s * .7, s] @ turn([0, 1, 0], q.uniform(0, 6)).T + [math.cos(a) * d, .008, math.sin(a) * d]
        ring = np.array([[5, k, (k + 1) % 5] for k in range(5)])
        if normals(v, ring)[:, 1].mean() < 0:
            ring = ring[:, ::-1]
        m.add(v, ring, mix(rgb("7a2c1a"), rgb("c87048"), q.random()), "shell", None, .8, .7, 0, q.random())
    return m


def shards(which):
    """Bits of old shell trodden into the floor."""
    q = rng(960 + which)
    m = Model()
    for i in range(6 + which):
        a, d = q.uniform(0, TAU), .7 * math.sqrt(q.random())
        s = q.uniform(.03, .10)
        v = np.array([(-1, 0, 0), (-.2, .3, .6), (.8, .15, .4), (1, 0, -.2), (.1, .25, -.6), (0, .42, 0)]) * [s, s * .7, s] @ turn([0, 1, 0], q.uniform(0, 6)).T + [math.cos(a) * d, .006, math.sin(a) * d]
        ring = np.array([[5, k, (k + 1) % 5] for k in range(5)])
        if normals(v, ring)[:, 1].mean() < 0:
            ring = ring[:, ::-1]
        m.add(v, ring, mix(rgb("5c1c10"), rgb("b85c38"), q.random()), "shell", None, .8, .7, 0, q.random())
    return m


def timbers(_):
    """Pit props: two posts, braces and a cap across the way, rough hewn."""
    m = Model()

    def beam(a, b, w, seed, sides=8):
        a, b = np.array(a, float), np.array(b, float)
        s = np.linspace(0, 1, 9)
        wear = 1 + .10 * np.sin(s * 17 + seed) + .06 * np.cos(s * 41 + seed * 2)
        v, f, up = tube(a + np.outer(s, b - a) + np.outer(np.sin(s * math.pi), [.02 * math.sin(seed), 0, .02]), w * wear, sides)
        streak = noise(v @ np.linalg.inv(np.stack([unit(np.cross(b - a, [.3, .2, 1])), unit(np.cross(b - a, np.cross(b - a, [.3, .2, 1]))), unit(b - a) * .12], 1)).T, .05, seed)
        split = smooth(.70, .80, streak)
        tone = mix(mix(rgb("3e2c1c"), rgb("a07c50"), streak), rgb("1c120a"), split * .8)
        ends = (up < .001) | (up > .999)
        m.add(v, f, np.where(ends[:, None], rgb("b08c5c") * .9, tone), "root", None, np.clip(.45 + v[:, 1] * .5, .45, 1), 0, 0, .3)
    for side in (-1.0, 1.0):
        beam((side * 1.58, -.3, 0), (side * 1.38, 2.32, 0), .125, 3 + side)
        beam((side * 1.46, 1.42, 0), (side * .80, 2.28, 0), .070, 7 + side, 7)
        for k in range(3):
            v, f, _ = tube([(side * 1.42 - .13, 2.10 + k * .035, -.10 + .02 * k), (side * 1.42, 2.12 + k * .035, .15), (side * 1.42 + .13, 2.10 + k * .035, -.10)], .016, 5)
            m.add(v, f, rgb("a89060"), "root", None, .8, 0, 0, .2)
    beam((-2.0, 2.42, .02), (2.0, 2.34, -.02), .145, 11, 9)
    beam((-1.7, 2.62, -.10), (1.75, 2.60, .12), .060, 13, 6)
    return m


def find(_):
    """Queen's amber where it fell: a drop as long as a forearm, broken clean
    on one side, with something small and dark held in it."""
    m = Model()
    b = Block((-.55, -.05, -.45), (.55, .85, .45), .013)
    lumps = lambda p: .03 * (fbm(p, .14, 2) - .5)
    for c, r in (((0, .34, 0), (.25, .34, .21)), ((.05, .16, .03), (.27, .18, .23)), ((.27, .12, .08), (.13, .13, .12)), ((-.23, .10, .14), (.11, .10, .11)), ((-.16, .07, -.16), (.10, .08, .09))):
        b.add(ball(c, r), .05, 0, lumps)
    for way, far in (((.82, .30, .48), .245), ((-.55, .55, .62), .33), ((.2, .86, -.46), .60), ((-.9, .1, -.42), .24)):
        n = unit(np.array(way))
        b.all(lambda p, d: np.maximum(d, (p - [0, .05, 0]) @ n - far))
    v, f, n = b.skin(4200)
    thin = thinness(b, v, n, .16)
    core = np.exp(-(((v - [0, .32, 0]) / [.10, .17, .10]) ** 2).sum(1))
    m.add(v, f, mix(rgb("c8640c"), rgb("ffc044"), np.clip(thin * 1.1, 0, 1)), "honey", n, hidden(v, n, [b.at], .15), .35 + .65 * thin, 1.1 + 1.3 * thin - .3 * core, .9)
    return m


MODELS = dict(eggs=(eggs, 4), broodling=(broodling, 2), amber=(amber, 3), patch=(patch, 3), throne=(throne, 1), resin=(resin, 3), drip=(drip, 3), glowcaps=(glowcaps, 3), sprig=(sprig, 2),
              fungus_bed=(fungus_bed, 3), glowworms=(glowworms, 3), roots=(roots, 3), rootfall=(rootfall, 3), spoil=(spoil, 2), rubble=(rubble, 3), spur=(spur, 4), pillar=(pillar, 3),
              pebbles=(pebbles, 2), larder=(larder, 3), husk=(husk, 3), shards=(shards, 2), timbers=(timbers, 1), find=(find, 1))


def build(job):
    kind, n = job
    m = MODELS[kind][0](n)
    path = m.save(f"{kind}_{n}")
    v = np.concatenate([p["v"] for p in m.parts])
    return f"{path.name:18} {m.count():6} triangles {len(v):6} corners {path.stat().st_size // 1024:4} KB  {np.round(v.min(0), 2)} {np.round(v.max(0), 2)}"


# ---------------------------------------------------------------- the clay itself

# Poly Haven scans, all CC0: metres a side is as the scanner gave it.
SCANS = dict(
    floor=dict(asset="mud_cracked_dry_03", pull=.55),
    rubble=dict(asset="brown_mud_dry", pull=.85),
    wall=dict(asset="rock_pitted_mossy", pull=.75))
SIDE = 512


def surfaces():
    """Each scan becomes one picture: red and green lean, blue shade, alpha height."""
    from PIL import Image
    record = ROOT / "tools/hive_sources.json"
    known = json.loads(record.read_text()) if record.exists() else {}
    head = {"User-Agent": "generic-texture-tool"}
    ask = lambda url: urllib.request.urlopen(urllib.request.Request(url, headers=head), timeout=60).read()
    CACHE.mkdir(parents=True, exist_ok=True)
    for name, scan in SCANS.items():
        entry = known.get(name)
        if not entry or entry["asset"] != scan["asset"]:
            files, info = json.loads(ask(f"https://api.polyhaven.com/files/{scan['asset']}")), json.loads(ask(f"https://api.polyhaven.com/info/{scan['asset']}"))
            entry = dict(asset=scan["asset"], name=info["name"], page=f"https://polyhaven.com/a/{scan['asset']}", authors=info["authors"], licence="CC0 1.0",
                         metres=round(info["dimensions"][0] / 1000, 2), files={k: dict(url=files[a]["1k"]["jpg"]["url"]) for k, a in (("colour", "Diffuse"), ("lean", "nor_gl"), ("height", "Displacement"), ("open", "AO"))})
        maps = {}
        for k, file in entry["files"].items():
            path = CACHE / file["url"].rsplit("/", 1)[1]
            if not path.exists():
                path.write_bytes(ask(file["url"]))
            digest = hashlib.sha256(path.read_bytes()).hexdigest()
            if file.setdefault("sha256", digest) != digest:
                sys.exit(f"{path.name} is not the file that was recorded")
            maps[k] = np.asarray(Image.open(path).convert("RGB").resize((SIDE, SIDE), Image.LANCZOS), np.float32) / 255
        lum = maps["colour"] @ [.3, .59, .11] * (.35 + .65 * maps["open"][..., 0])
        # Broad stains go, so that it can be laid again and again unnoticed.
        k = np.fft.fft2(lum)
        fy, fx = np.meshgrid(np.fft.fftfreq(SIDE), np.fft.fftfreq(SIDE), indexing="ij")
        broad = np.real(np.fft.ifft2(k * np.exp(-2 * (math.pi * SIDE / 9) ** 2 * (fx ** 2 + fy ** 2))))
        lum = lum / np.maximum(broad, .05) - 1
        shade = np.clip(.5 + lum * scan["pull"] / max(2.2 * lum.std(), .05) * .5, 0, 1)
        high = maps["height"][..., 0]
        high = np.clip((high - np.percentile(high, 1)) / max(np.ptp(np.percentile(high, (1, 99))), .01), 0, 1)
        img = np.dstack([maps["lean"][..., 0], maps["lean"][..., 1], shade, high])
        OUT.mkdir(parents=True, exist_ok=True)
        Image.fromarray((img * 255 + .5).astype("u1"), "RGBA").save(OUT / f"{name}.png", optimize=True)
        known[name] = entry
        print(f"{name}: {entry['name']}, {entry['metres']} m a side, {(OUT / f'{name}.png').stat().st_size // 1024} KB")
    record.write_text(json.dumps(known, indent=1) + "\n")


def main():
    words = sys.argv[1:]
    if not words or "surfaces" in words:
        surfaces()
    if not words or "models" in words:
        some = [w for w in words if w in MODELS] or list(MODELS)
        jobs = [(k, n) for k in some for n in range(MODELS[k][1])]
        from concurrent.futures import ProcessPoolExecutor
        with ProcessPoolExecutor() as pool:
            for line in pool.map(build, jobs):
                print(line)


if __name__ == "__main__":
    main()
