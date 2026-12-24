"""Crests for the Thoom: python3 tools/looks/hair_crest.py [paint] [thoom_m:31,32 ...]

Paints game/art/painted/hair/crest.png and builds the crests from it. A crest
stands on the middle line of the head, brow to nape. Grey like the hair, so one
tint colours it. Needs numpy, scipy, Pillow and bpy.
"""
import sys, time

import numpy as np
from PIL import Image
from scipy import ndimage

import hair_groom
from hair_groom import *
from hair_paint import Canvas, down, oil, noise, step, UP

CREST = OUT / "crest.png"
SIDE_ = 512
PLACE = {"fin": (0, 0, 512, 256), "plume": (0, 256, 320, 160), "spine": (320, 256, 64, 256), "scute": (384, 256, 128, 128), "root": (384, 384, 128, 128), "skin": (0, 416, 320, 96)}


def membrane(w, h, seed, rays, peaks=.16, fine=26, lean=0.):
    """Skin stretched between rays: the base at the bottom, a scalloped edge above. Root to tip is up."""
    rng = np.random.default_rng(seed); H, W = h * UP, w * UP; y, x = np.mgrid[0:H, 0:W].astype(float); x = (x + .5) / W; t = 1 - (y + .5) / H     # t: 0 at the root
    ph = x * rays - lean * t; near = np.abs(ph - np.round(ph)) * 2                                                                            # 0 on a ray, 1 between
    wob = ndimage.gaussian_filter1d(rng.normal(size=W), UP * 5, mode="wrap"); wob /= wob.std()
    tops = 1 - .04 - peaks * near ** 1.5 - .018 * wob[None, :] * (.3 + near); a = np.clip((tops - t) * h * .8 + .5, 0, 1)
    slow = ndimage.gaussian_filter(rng.normal(size=(H, W)), (UP * 20, UP * 9), mode="wrap"); slow /= slow.std()
    vein = ndimage.gaussian_filter(rng.normal(size=(H, W)), (UP * 11, UP * .8), mode="wrap"); vein /= vein.std()
    cup = np.sin(np.pi * near / 2)                                                                       # it sags a little between rays
    v = (.40 + .13 * t) * (1 + .07 * slow + .07 * vein) * (1.05 - .20 * cup * (1 - .5 * t))
    ray = np.exp(-(near / (.17 - .08 * t)) ** 2); side = np.sign(ph - np.round(ph)); v = v * (1 - .52 * np.exp(-((near - .16) / .11) ** 2) * (.5 + .5 * side)) + ray * (.17 + .10 * t) * (1 + .10 * vein)
    v *= .50 + .50 * step(0, .24, t)                                                                    # deep at the root
    edge = np.clip((tops - t) / .07, 0, 1); v = v * (1 + .34 * (1 - edge) ** 1.5)                          # light through the thin edge
    for i in range(rays * 3):                                                                           # old nicks and flecks
        cx, cy, s = rng.random(), rng.uniform(.25, .9), rng.uniform(.004, .013); v *= 1 - .22 * np.exp(-(((x - cx) / s) ** 2 + ((t - cy) * h / w / s) ** 2))
    return np.clip(v, 0, 1), a


def spine(w, h, seed):
    rng = np.random.default_rng(seed); H, W = h * UP, w * UP; y, x = np.mgrid[0:H, 0:W].astype(float); u = (x + .5) / W * 2 - 1; t = 1 - (y + .5) / H
    n = ndimage.gaussian_filter(rng.normal(size=(H, W)), (UP * 16, UP * .9)); n /= n.std(); ring = np.sin(t * 46 + 1.5 * np.sin(t * 9)) * (1 - step(.55, .9, t))
    v = (.32 + .30 * np.sqrt(np.clip(1 - u ** 2, 0, 1))) * (1 + .09 * n + .10 * ring) * (.52 + .50 * step(0, .22, t)) * (1 + .40 * step(.55, 1, t)) * (1 + .22 * np.exp(-((u + .3) / .25) ** 2))
    return np.clip(v, 0, 1), np.ones((H, W))


def scute(w, h, seed):
    rng = np.random.default_rng(seed); H, W = h * UP, w * UP; y, x = np.mgrid[0:H, 0:W].astype(float); u = (x + .5) / W * 2 - 1; t = 1 - (y + .5) / H
    n = ndimage.gaussian_filter(rng.normal(size=(H, W)), UP * 2.2); n /= n.std(); grow = np.sin((t - .10 * (1 - u ** 2)) * 30)
    v = (.36 + .24 * t) * (1 + .07 * n + .09 * grow) * (.55 + .45 * step(0, .3, t)) * (1.1 - .30 * u ** 2)
    return np.clip(v, 0, 1), np.ones((H, W))


def paint():
    sheet = np.zeros((SIDE_, SIDE_, 4))
    def put(name, v, a):
        x, y, w, h = PLACE[name]; v = oil(v, a, .8); A = down(a); C = down(v * a) / np.maximum(A, 1e-4)
        near = ndimage.distance_transform_edt(A < .02, return_distances=False, return_indices=True); C = C[near[0], near[1]]; sheet[y:y + h, x:x + w, :3] = C[..., None]; sheet[y:y + h, x:x + w, 3] = A
    put("fin", *membrane(512, 256, 1, 13)); put("plume", *membrane(320, 160, 2, 5, peaks=.30, lean=.0)); put("spine", *spine(64, 256, 3)); put("scute", *scute(128, 128, 4))
    rng = np.random.default_rng(5); n = ndimage.gaussian_filter(rng.normal(size=(128 * UP, 128 * UP)), UP * 3, mode="wrap"); put("root", np.clip(.30 + .05 * n / n.std(), 0, 1), np.ones_like(n)); n = ndimage.gaussian_filter(rng.normal(size=(96 * UP, 320 * UP)), UP * 3, mode="wrap"); put("skin", np.clip(.42 + .05 * n / n.std(), 0, 1), np.ones_like(n))
    Image.fromarray((np.clip(sheet, 0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(CREST, optimize=True); m = sheet[:256, :, 0][sheet[:256, :, 3] > .5].mean(); print("crest.png %.0f KB, fin grey %.3f" % (CREST.stat().st_size / 1024, m))


class Crest:
    """The middle line of a head and what is set on it."""
    def __init__(self, body, seed=1):
        self.h = h = Head(body); self.rng = np.random.default_rng(seed); self.parts = []; self.size = h.scale
        z = CACHE / ("hair_%s_skull.npz" % body)
        if z.exists(): R = np.load(z)["r"]
        else: _, R = h.scan(); R = np.where(np.isnan(R), .08, R)
        # A smoothed profile from brow to nape: angle round the middle, 0 ahead, 90 the crown, then down the neck.
        th = np.arange(0., 236, 2.); front = th < 90; el = np.where(front, th, np.clip(180 - th, 0, 90)); rho = np.where(th <= 180, (1 - el / 90) * TURN, TURN + (th - 180) / 90 * TURN)
        az = np.where(front, 0., 180.); self.th = th
        if "mid" in h.spec: line = np.array(h.spec["mid"], float); az = np.degrees(np.arctan2(np.interp(np.where(front, rho, -rho), line[:, 0], line[:, 1]), np.where(front, rho, -rho)))
        P = h.solid(az, rho, sample(R, az, rho))
        if "mid" not in h.spec: P[:, 0] = h.C[0]
        P = ndimage.gaussian_filter1d(P, 1.5, axis=0, mode="nearest"); D = unit(np.gradient(P, axis=0)); N = np.stack([0 * th, -D[:, 2], D[:, 1]], -1); N = N * np.sign((N * (P - h.C)).sum(1))[:, None]
        self.P, self.N, self.D = P, N, D; self.L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])

    def along(self, a, b, n):
        """n points evenly from angle a to angle b: place, straight out, and back along the head."""
        s = np.linspace(np.interp(a, self.th, self.L), np.interp(b, self.th, self.L), n); f = lambda Q: np.stack([np.interp(s, self.L, Q[:, k]) for k in range(3)], 1); return f(self.P), unit(f(self.N)), unit(f(self.D)), s

    def add(self, V, T, N, U, shade=1., sway=0.):
        n = len(V); self.parts.append((np.array(V), np.array(T, int), unit(np.array(N, float)), np.array(U), np.ones(n) * shade, np.ones(n), np.zeros(n), np.ones(n) * sway))

    def uv(self, name, u, v):
        x, y, w, h = PLACE[name]; return ((x + 1 + (w - 2) * u) / SIDE_, (y + h - 1 - (h - 2) * v) / SIDE_)

    def fin(self, P, N, D, tall, lean, name="fin", u=(0., 1.), rows=4, thick=.0035, wave=.0, sway=.35, sink=.006, curl=0.):
        """A sheet standing on the line, a little thicker at the root. tall, lean: per point."""
        n = len(P); X = np.array([1., 0, 0])
        for side in (1., -1.):
            V, U, Q, S, H, T = [], [], [], [], [], []
            for i in range(n):
                up = unit(N[i] * np.cos(lean[i]) + D[i] * np.sin(lean[i])); f = i / (n - 1)
                for j in range(rows):
                    v = j / (rows - 1); arch = D[i] * curl * v * v * tall[i]; w = thick * (1 - v) ** 1.4 + .0004; sag = X * wave * np.sin(f * 17 + v * 2.4) * v
                    V.append(P[i] - N[i] * sink * (1 - v) + up * tall[i] * v + arch + X * side * w + sag); U.append(self.uv(name, u[0] + (u[1] - u[0]) * f, v)); Q.append(X * side * .75 + N[i] * .55); S.append(v ** 2 * sway); H.append(.80 + .28 * v)
            for i in range(n - 1):
                for j in range(rows - 1):
                    a = i * rows + j; b = a + 1; c = a + rows; d = c + 1; q = [[a, c, b], [b, c, d]] if (i + j) % 2 else [[a, c, d], [a, d, b]]; T += q if side > 0 else [t[::-1] for t in q]
            self.add(V, T, Q, U, np.array(H), np.array(S))

    def quill(self, p, n, d, tall, lean, radius, bend=.35, sides=5, segs=4, sway=.4, flat=.7):
        X = np.array([1., 0, 0]); V, U, Q, S, T = [], [], [], [], []
        for i in range(segs + 1):
            t = i / segs; a = lean + bend * t; mid = p - n * .006 + (n * np.sin(lean + 1.5708) + d * np.sin(lean)) * 0 + sum((unit(n * np.cos(lean + bend * q) + d * np.sin(lean + bend * q)) * tall / 12 for q in np.linspace(0, t, max(int(12 * t), 1))), np.zeros(3)) * (1 if i else 0)
            up = unit(n * np.cos(a) + d * np.sin(a)); f = unit(np.cross(X, up)); r = radius * (1 - t) ** .8 + .0003
            for k in range(sides + 1):
                an = 2 * np.pi * k / sides; o = X * np.cos(an) * flat + f * np.sin(an); V.append(mid + o * r); Q.append(o + n * .15); U.append(self.uv("spine", .5 + .46 * np.cos(an / 2 * 2) * (1 if k < sides else 1), t)); S.append(t ** 1.5 * sway)
        for i in range(segs):
            for k in range(sides): a = i * (sides + 1) + k; c = a + sides + 1; T += [[a, c, c + 1], [a, c + 1, a + 1]]
        self.add(V, T, Q, U, 1., np.array(S))

    def finish(self, path):
        base = 0; cols = [[] for _ in range(8)]
        for p in self.parts:
            for k in range(8): cols[k].append(p[k] + base if k == 1 else p[k])
            base += len(p[0])
        V, T, N, U, S, F, M, Y = [np.concatenate(c) for c in cols]; h = self.h; W = np.zeros((len(V), len(h.bones))); W[:, h.bones.index("Head")] = 1
        flat_ = np.stack([V[:, 0] * 0 + h.C[0], *(np.stack([self.P[np.argmin(((self.P - v) ** 2).sum(1))][1:] for v in V]).T)], -1)
        write_piece(h, V, T, N, U, W, np.stack([np.clip(S / 1.5, 0, 1), F, M, np.clip(Y, 0, 1)], 1), (flat_ - V) * .85, path)
        return dict(tris=len(T), verts=len(V), kb=path.stat().st_size / 1024, top=h.back(V)[:, 1].max())


def swell(t, first=.12, last=.9): return np.sin(np.pi * np.clip(t, 0, 1) ** .8) ** .8


def low_ridge(c):
    """A row of small overlapping scutes, brow to nape."""
    a, b = c.h.spec["ridge"]; n = 13; P, N, D, _ = c.along(a, b, n); X = np.array([1., 0, 0]); k = c.h.scale * (1.15 if c.h.body == "thoom_m" else 1.)
    for i in range(n):
        f = i / (n - 1); big = (.0065 + .0115 * np.sin(np.pi * (.08 + .84 * f)) ** 1.1) * k; long_ = .0135 * k + big * .45; wide = .0062 * k + big * .30; V, U, Q = [], [], []
        # A keeled scale: broad at the root, its point thrown back.
        rim = [(-1., 0.), (-.35, 1.), (.55, .82), (1., 0.), (.55, -.82), (-.35, -1.)]; tip = P[i] + N[i] * big + D[i] * long_ * .95; mid = P[i] + N[i] * big * .82 + D[i] * long_ * .15
        pts = [P[i] + D[i] * long_ * q + X * wide * w - N[i] * .003 for q, w in rim]; ring_ = pts; V = []; T = []
        for m in range(6):
            p, q = ring_[m], ring_[(m + 1) % 6]; top = tip if m in (1, 2, 3, 4) else mid; j = len(V); V += [p, q, mid, tip]; nn = unit(np.cross(q - p, mid - p)); nn = nn * np.sign(nn @ (((p + q) / 2 - P[i]) + N[i] * .004))
            Q += [nn, nn, unit(nn + N[i]), unit(nn + N[i] * .6)]; U += [c.uv("scute", .1 + .8 * (m / 6), .02), c.uv("scute", .1 + .8 * ((m + 1) / 6), .02), c.uv("scute", .5, .75), c.uv("scute", .5, .98)]; T += [[j, j + 1, j + 2]] + ([[j + 1, j + 3, j + 2]] if m == 2 else [[j, j + 2, j + 3]] if m == 3 else [])
        c.add(V, T, Q, U, 1.05)


def sail(c):
    """One tall fin, rounded like a full sail."""
    a, b = c.h.spec["ridge"]; k = 1.12 if c.h.body == "thoom_m" else 1.; P, N, D, s = c.along(a - 4, b + 4, 27); t = np.linspace(0, 1, 27); tall = (.010 + .070 * np.sin(np.pi * t ** .86) ** .62) * k; tall[0] = .006; lean = np.radians(8 + 34 * t)
    c.fin(P, N, D, tall, lean, rows=5, wave=.0035, sway=.30)


def spines(c):
    """A row of quills, webbed at the root."""
    a, b = c.h.spec["ridge"]; k = 1.15 if c.h.body == "thoom_m" else 1.; n = 11; P, N, D, s = c.along(a + 2, b - 2, n); t = np.linspace(0, 1, n)
    P2, N2, D2, _ = c.along(a - 2, b + 2, 23); t2 = np.linspace(0, 1, 23); c.fin(P2, N2, D2, (.008 + .020 * np.sin(np.pi * t2) ** .7) * k, np.radians(20 + 20 * t2), rows=3, u=(.04, .96), sway=.05)
    for i in range(n): c.quill(P[i], N[i], D[i], (.026 + .058 * np.sin(np.pi * (.12 + .76 * t[i])) ** 1.1) * k * c.rng.uniform(.92, 1.08), np.radians(24 + 22 * t[i]), .0050 * k * (.75 + .35 * np.sin(np.pi * t[i])))


def swept(c):
    """Low at the brow, growing as it goes back, and streaming out behind."""
    a, b = c.h.spec["ridge"]; k = 1.15 if c.h.body == "thoom_m" else 1.; n = 23; P, N, D, s = c.along(a, min(b - 34, 150), n); t = np.linspace(0, 1, n)
    tall = (.008 + .150 * t ** 1.9) * k; lean = np.radians(38 + 22 * t); c.fin(P, N, D, tall, lean, rows=6, wave=.006, sway=.95, curl=.10, u=(0., .92))
    for i in range(6): j = int(n * (.40 + .118 * i)); j = min(j, n - 1); c.quill(P[j], N[j], D[j], tall[j] * 1.06, lean[j] - .05, .0040 * k, bend=.20, segs=5, sides=4, sway=.95)


CRESTS = {31: low_ridge, 32: sail, 33: spines, 34: swept}
if __name__ == "__main__":
    args = sys.argv[1:]
    if "paint" in args: paint()
    for a in args:
        if a == "paint": continue
        body, _, only = a.partition(":")
        for style in ([int(x) for x in only.split(",")] if only else CRESTS):
            t = time.time(); c = Crest(body, seed=style); CRESTS[style](c); i = c.finish(OUT / ("%s_%d.glb" % (body, style)))
            print("%s %2d %-14s %4d triangles, %4d points, %3.0f KB, top %.3f (%.1fs)" % (body, style, CRESTS[style].__name__, i["tris"], i["verts"], i["kb"], i["top"], time.time() - t))
