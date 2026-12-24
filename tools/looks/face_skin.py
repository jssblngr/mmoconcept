"""Sculpts and paints a man onto the shared head. All places are canon centimetres (face_mesh.py).

Sculpting gives a height in centimetres at every fine vertex or dot. Painting gives a colour at every dot.
"""
import numba
import numpy as np
from scipy.spatial import cKDTree

from face_field import bump, cells, noise, spline, step



class Surface:
    """The average man's skin, to lay lines on: fine places and normals, and the dots' own."""
    def __init__(self, fine, normal):
        self.p, self.n = fine, normal
        front = (normal[:, 2] > -.1) & (fine[:, 2] > -7.5)
        self.f = np.nonzero(front)[0]
        self.tree = cKDTree(fine[self.f, :2])
        self.all = cKDTree(fine)

    def lay(self, points):
        """Points given as (x, y) seen from the front, or as a rough (x, y, z), brought to the skin."""
        out = []
        for a in points:
            if len(a) == 2:
                d, i = self.tree.query(a, k=24)
                i = self.f[i]
                i = i[self.p[i, 2] > self.p[i, 2].max() - .8]
                w = 1 / (np.linalg.norm(self.p[i, :2] - a, axis=1) + .02)
                out.append((self.p[i] * w[:, None]).sum(0) / w.sum())
            else:
                out.append(self.p[self.all.query(a)[1]])
        return np.array(out)


def mirror(line):
    return [(-a[0],) + tuple(a[1:]) for a in line]


class Lines:
    """Folds and wrinkles. Each is a soft valley with a fine crease at its foot, and may have a roll of skin beside it."""
    def __init__(self, surface, seed=0):
        self.s, self.r = surface, np.random.default_rng(seed)
        self.pts, self.val, self.side = [], [], []

    def add(self, line, depth, width, rim=.3, both=False, wobble=.05, ends=(.3, .4), roll=0, reach=.5):
        """roll: how high skin hangs over the line on its outer (or upper) side, `reach` centimetres wide."""
        for k in ((0, 1) if both else (0,)):
            pts = [tuple(np.array(a) + np.r_[self.r.normal(0, wobble, 2), np.zeros(len(a) - 2)]) for a in line]
            if k:
                pts = mirror(pts)
            q = spline(self.s.lay(pts), 160)
            q = self.s.p[self.s.all.query(q)[1]]
            for _ in range(6):
                q[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4
            t = np.linspace(0, 1, len(q))
            fade = step(t, 0, ends[0]) * step(1 - t, 0, ends[1])
            fade = fade * (1 + .3 * np.sin(t * self.r.uniform(7, 13) + self.r.uniform(0, 6)) * step(depth, 0, .02))
            d = depth * self.r.uniform(.8, 1.2)
            # Outer or upper side of the line, along the skin.
            n = self.s.n[self.s.all.query(q)[1]]
            side = np.cross(np.gradient(q, axis=0), n)
            side /= np.maximum(np.linalg.norm(side, axis=1), 1e-9)[:, None]
            m = side.mean(0)
            away = np.sign(q[:, 0].mean()) * m[0] if abs(m[0]) > abs(m[1]) else m[1]
            self.pts.append(q)
            self.side.append(side * (1 if away > 0 else -1))
            self.val.append(np.stack([d * fade, np.full(len(q), width), np.full(len(q), rim), roll * fade, np.full(len(q), reach)], 1))

    def at(self, c):
        """Height and how deep in a crease (0..1) each place is."""
        h, dark = np.zeros(len(c)), np.zeros(len(c))
        # Each line by itself, so crossing folds add up.
        for q, v, side in zip(self.pts, self.val, self.side):
            m = max(v[:, 1].max() * 5, v[:, 4].max() * 2.6 if v[:, 3].max() > 0 else 0)
            near = np.nonzero(((c > q.min(0) - m) & (c < q.max(0) + m)).all(1))[0]
            if not len(near):
                continue
            d, i = cKDTree(q).query(c[near], distance_upper_bound=m, workers=-1)
            ok = np.isfinite(d)
            near, d, i = near[ok], d[ok], i[ok]
            dep, wid, rim, roll, reach = v[i].T
            h[near] += dep * (-np.exp(-(d / wid) ** 1.25) + rim * bump(d - 2.2 * wid, 1.4 * wid))
            if roll.max() > 0:
                s = ((c[near] - q[i]) * side[i]).sum(1)
                h[near] += roll * np.where(s > 0, (s / reach) ** .7 * np.exp(1 - (np.maximum(s, 0) / reach) ** 1.4) * .85, 0)
            dark[near] = np.maximum(dark[near], np.minimum(1, dep / .09) * np.exp(-d / (wid * .55)))
        return h, dark


def ellipse(c, at, r, both=True):
    x = np.abs(c[:, 0]) if both else c[:, 0]
    q = np.stack([x - at[0], c[:, 1] - at[1]] + ([c[:, 2] - at[2]] if len(at) > 2 else []), 1) / np.array(r)
    # Places given from the front only are on the front only.
    return np.exp(-(q ** 2).sum(1)) * (1 if len(at) > 2 else step(c[:, 2], -8, -4))


# ---- lips, lids, brows and hair: where they are on the average man ----
def lip_edges(x):
    a = np.abs(x)
    line = -7.24 - .02 * a - .05 * bump(a - .0, .5) + .06 * bump(a - 1.0, .7)
    t = np.clip(1 - (a / 2.42) ** 2, 0, 1)
    up = line + .98 * t ** .62 * (1 - .16 * bump(a, .26)) + .05 * bump(a - .5, .3)
    low = line - 1.22 * t ** .55
    return line, up, low


def lips(c):
    """1 on the lips, and signed place: +1 at the upper edge, 0 at the parting, -1 at the lower edge."""
    line, up, low = lip_edges(c[:, 0])
    y = c[:, 1]
    s = np.where(y > line, (y - line) / np.maximum(up - line, .03), -(line - y) / np.maximum(line - low, .03))
    on = (np.abs(c[:, 0]) < 2.5) & (c[:, 2] > .3)
    return step(1.12 - np.abs(s), 0, .24) * on, s, on


def front(c):
    return step(c[:, 2], -6.5, -2.5)


def hairline(c, high=7.0, temple=5.7, back=-10.5, recede=0):
    """1 where head hair grows, 0 on the face and neck."""
    x, y, z = np.abs(c[:, 0]), c[:, 1], c[:, 2]
    # Distance above a line that crosses the brow, drops at the temples, runs in front of the ear and round the nape.
    ang = np.arctan2(x, z + 7.5)           # 0 in front, pi behind
    f = np.interp(ang, np.radians([0, 18, 32, 41, 47, 54, 62, 72, 84, 96, 112, 130, 180]),
                  [high, high - .1, high - .35 + recede * 1.6, temple + 1.0 + recede * 1.3, temple - .2 + recede * .4, 2.6, 1.2, -1.4, -1.5, 1.2, -3.2, -7.2, back + 1.3])
    return step(y - f - .35 * noise(c, .5, 5, 2), -.45, .55), y - f


def beard_area(c, fade=0):
    """Where a man's beard grows: lip, chin, jaw and the upper throat. fade: 1 thins it out over 3 cm up the cheek, and on
    the upper lip, where 0 ends in a line."""
    x, y, z = np.abs(c[:, 0]), c[:, 1], c[:, 2]
    ang = np.arctan2(x, z + 7.5)
    top = np.interp(ang, np.radians([0, 12, 18, 26, 36, 48, 58, 66, 74]), [-5.4, -5.5, -6.0, -7.3, -7.4, -6.3, -4.6, -2.4, -1.4])
    low = np.interp(ang, np.radians([0, 30, 50, 65, 80]), [-12.6, -12.3, -11.0, -8.8, -7.5])
    a = step(top + 1.4 * fade - y, -.3, .5 + 2.8 * fade) * (1 - .4 * fade * step(y, -6.4, -5.7) * step(2.6 - x, 0, .8)) * step(y - low, -.8, 1.2) * step(np.radians(76) - ang, 0, .08)
    a *= 1 - .75 * bump(x - 1.35, .5) * bump(y + 8.9, .7)       # the bare places beside the chin tuft
    a *= 1 - .92 * step(-y, 10.9, 11.7) * step(3.4 - x, 0, 1.2)       # not under the chin, where it would read as a tuft
    return a


@numba.njit(cache=True)
def _stroke(rgb, a, hgt, pts, wid, col, alpha, rise, y0s):
    h, w = a.shape
    n, k = pts.shape[0], pts.shape[1]
    for s in range(n):
        m = wid[s].max() + 1.5
        xa, xb = max(int(pts[s, :, 0].min() - m), 0), min(int(pts[s, :, 0].max() + m) + 1, w - 1)
        ya, yb = max(int(pts[s, :, 1].min() - m), 0), min(int(pts[s, :, 1].max() + m) + 1, h - 1)
        if xb - xa > 400 or yb - ya > 400:
            continue
        for y in range(ya, yb + 1):
            for x in range(xa, xb + 1):
                best = 0.
                for j in range(k - 1):
                    ax, ay = pts[s, j, 0], pts[s, j, 1]
                    dx, dy = pts[s, j + 1, 0] - ax, pts[s, j + 1, 1] - ay
                    t = ((x + .5 - ax) * dx + (y + .5 - ay) * dy) / (dx * dx + dy * dy + 1e-9)
                    t = min(max(t, 0.), 1.)
                    ex, ey = x + .5 - ax - t * dx, y + .5 - ay - t * dy
                    r = wid[s, j] * (1 - t) + wid[s, j + 1] * t
                    d = np.sqrt(ex * ex + ey * ey)
                    # A hair thinner than a dot covers only part of it.
                    v = min(max(r - d + .5, 0.), 1.) * min(1., 2 * r)
                    if v > best:
                        best = v
                if best > 0:
                    v = best * alpha[s]
                    for i in range(3):
                        rgb[y, x, i] = rgb[y, x, i] * (1 - v) + col[s, i] * v
                    a[y, x] = a[y, x] + (1 - a[y, x]) * v
                    hgt[y, x] = max(hgt[y, x], best * rise)


class Hairs:
    """Draws single hairs that lie on the skin straight into the picture."""
    def __init__(self, dots, C):
        self.d, self.C = dots, C
        n = dots.size
        self.rgb = np.zeros((n, n, 3), np.float32)
        self.a = np.zeros((n, n), np.float32)
        self.h = np.zeros((n, n), np.float32)
        pic = dots.picture(C.astype(np.float32))
        gx, gy = np.gradient(pic, axis=1), np.gradient(pic, axis=0)
        self.gx, self.gy = dots.take(gx), dots.take(gy)
        self.tree = cKDTree(C, balanced_tree=False, compact_nodes=False)

    def place(self, p):
        """Dots of the picture for places on the skin."""
        i = self.tree.query(p.reshape(-1, 3), workers=-1)[1]
        e = p.reshape(-1, 3) - self.C[i]
        gx, gy = self.gx[i], self.gy[i]
        a, b, c = (gx * gx).sum(1), (gx * gy).sum(1), (gy * gy).sum(1)
        u, v = (e * gx).sum(1), (e * gy).sum(1)
        det = np.maximum(a * c - b * b, 1e-12)
        dx, dy = np.clip((c * u - b * v) / det, -3, 3), np.clip((a * v - b * u) / det, -3, 3)
        out = np.stack([self.d.x[i] + .5 + dx, self.d.y[i] + .5 + dy], 1)
        return out.reshape(p.shape[:-1] + (2,)), np.sqrt(a).reshape(p.shape[:-1])

    def draw(self, paths, width, colour, alpha, rise=.012):
        """paths (n, k, 3) canon centimetres; width in centimetres at the root, thinning to the tip."""
        p, size = self.place(paths)
        k = paths.shape[1]
        jump = np.linalg.norm(np.diff(p, axis=1), axis=2).max(1)
        ok = jump < 60
        taper = np.linspace(1, .25, k)[None] * np.asarray(width).reshape(-1, 1)
        w = (taper / np.maximum(size, 1e-3) / 2)
        _stroke(self.rgb, self.a, self.h, p[ok].astype(np.float64), np.broadcast_to(w, p.shape[:2])[ok].astype(np.float64),
                np.broadcast_to(colour, (len(p), 3))[ok].astype(np.float64), np.broadcast_to(alpha, len(p))[ok].astype(np.float64), rise, 0)


def grow(surface, r, roots, way, length, bend, k=6, lift=0):
    """Hairs from roots on the skin, combed along `way`, curling by `bend` radians; all follow the surface."""
    i = surface.all.query(roots)[1]
    p, out = surface.p[i].copy(), []
    n = surface.n[i]
    d = way - (way * n).sum(1)[:, None] * n
    d /= np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None]
    for j in range(k):
        out.append(p.copy())
        p = p + d * (length / (k - 1))[:, None]
        i = surface.all.query(p)[1]
        n = surface.n[i]
        p = p - ((p - surface.p[i]) * n).sum(1)[:, None] * n
        s = np.cross(n, d)
        d = d + s * (bend / (k - 1))[:, None]
        d -= (d * n).sum(1)[:, None] * n
        d /= np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None]
    return np.stack(out, 1)
