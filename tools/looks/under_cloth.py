"""The linen of a bare body, and the trousers worn over it with no tunic or boots (under.py): pieces of cloth of their own.

Each is rings of corners from one edge to the other, so that a hem is a line and stays one. How wide and how deep they are is
painted (docs/art/concepts/bodies/flat), and they never come closer to the skin than cloth can. All of it in the painted
stance and in metres. Each edge is turned in to the skin, so that nobody can look down behind it.
"""
import cv2
import numpy as np
from scipy import ndimage
from scipy.spatial import ConvexHull, cKDTree

from under_fit import curve, smooth
from under_sheets import LINEN

ROUND = 40


def linen(fig, view):
    """Which dots of a painted figure are cloth: nearer in colour to the middle of the shorts than to the belly."""
    m, v = fig.marks, fig.views[view] if view in fig.views else None
    mid = int(v["mid"]) if v else int(fig.side[m["waist"]].mean())
    lab = cv2.cvtColor((cv2.GaussianBlur(fig.picture.astype(np.float32), (0, 0), 1.6) / 255), cv2.COLOR_RGB2LAB)
    # From the side an arm hangs in front of the shorts, so there it is the seat that counts.
    a, b = (mid - 60, mid + 60) if v else (int(fig.side[m["crotch"] - 60, 0]) + 22, int(fig.side[m["crotch"] - 60, 0]) + 60)
    cloth = np.median(lab[m["waist"] + 60:m["crotch"] - 30, a:b].reshape(-1, 3), 0)
    skin = np.median(lab[m["knee"] - 30:m["ankle"] - 60][:, (slice(int(v["leg0"][m["knee"], 0]) + 12, int(v["leg0"][m["knee"], 1]) - 12) if v else slice(mid - 25, mid + 25))].reshape(-1, 3), 0)
    k = np.array([.25, 1, 1])
    line = (cloth - skin) * k * k
    on = ((lab - (cloth * .55 + skin * .45)) @ line) > 0
    on[:m["pit"] + 20] = False
    on[m["hem"] + 40:] = False
    return ndimage.binary_opening(ndimage.binary_closing(on, iterations=4), iterations=4)


def read_off(paint, view):
    """The same for those whose linen was read by eye: between its edges, inside the outline and off the arms."""
    f, m = paint.fig, paint.marks
    v = f.views[view]
    own = f.own[view]
    row, col = np.mgrid[0:own.shape[0], 0:own.shape[1]]
    s = np.clip(abs(col - v["mid"]) / (paint.half("trunk", paint.at["waist"]) / paint.metre) / .82, 0, 1) ** 2
    between = lambda a, b: (row > a[0] + (a[1] - a[0]) * s + 4) & (row < b[0] + (b[1] - b[0]) * s - 2)
    waist, *band = LINEN[paint.body][view]
    on = between(waist, (m["hem"] + 10, m["hem"]))
    if band:
        on |= between(*band)
    wide = np.where(np.arange(own.shape[0]) < m["crotch"] - 7, v["trunk"].T, np.stack([v["leg0"][:, 0], v["leg1"][:, 1]]))
    return on & own & (col > wide[0][:, None] - 5) & (col < wide[1][:, None] + 5)


class Edges:
    """The upper and lower edges of the shorts and of the band, front and back, as heights."""

    def __init__(self, paint):
        f, m = paint.fig, paint.marks
        self.paint = paint
        self.masks = {v: read_off(paint, v) if paint.body in LINEN else linen(f, v) for v in ("front", "back")}
        # From the middle of a side to the other, as shares of half the width there.
        self.at = np.linspace(-.82, .82, 15)
        self.waist, self.band = {}, {}
        if paint.body in LINEN:
            line = lambda q: self.paint.y(q[0] + (q[1] - q[0]) * (self.at / .82) ** 2)
            for v, (waist, *band) in LINEN[paint.body].items():
                self.waist[v] = line(waist)
                if band:
                    self.band[v] = tuple(line(q) for q in band)
            return
        for v, on in self.masks.items():
            mid = f.views[v]["mid"]
            half = paint.half("trunk", paint.at["waist"]) / paint.metre
            col = lambda s, h: on[:, int(mid + s * h) - 3:int(mid + s * h) + 4].mean(1) > .5
            tops = []
            for s in self.at:
                c = col(s, half)
                y = m["waist"] + 50
                while c[y - 1] and y > m["waist"] - 120:
                    y -= 1
                tops.append(y)
            self.waist[v] = self.even(tops)
            if paint.body.endswith("_f"):
                lo, hi = m["pit"] + 25, m["waist"] - 60
                half = paint.half("trunk", paint.y((lo + hi) / 2)) / paint.metre * .97
                up, down = [], []
                for s in self.at:
                    y = np.nonzero(col(s, half)[lo:hi])[0] + lo
                    up.append(np.percentile(y, 1) if len(y) else np.nan), down.append(np.percentile(y, 99) if len(y) else np.nan)
                self.band[v] = self.even(up), self.even(down)

    def even(self, rows):
        """Alike on both sides, and a line rather than a coastline."""
        r = np.array(rows, float)
        ok = np.isfinite(r)
        r = np.interp(self.at, self.at[ok], r[ok])
        r = (r + r[::-1]) / 2
        r = ndimage.median_filter(r, 5, mode="nearest")
        c = np.polyfit(self.at ** 2, r, 2)
        return self.paint.y(np.polyval(c, self.at ** 2))

    def read(self, pair, turn):
        """An edge all round: turn in radians, 0 in front."""
        s = np.abs(np.sin(turn)).clip(0, .82)
        half = lambda e: np.interp(s, self.at[7:], e[7:])
        back = smooth(.35, -.35, np.cos(turn))
        return half(pair["front"]) * (1 - back) + half(pair["back"]) * back


def ring_of(q, mid, turns=ROUND, hull=False):
    """How far out a cloud of places reaches in each direction from a middle (x, z)."""
    x, z = q[:, 0] - mid[0], q[:, 2] - mid[1]
    a = np.arange(turns) * 2 * np.pi / turns
    if hull:
        c = np.stack([x, z], 1)
        h = c[ConvexHull(c).vertices]
        d = np.stack([np.sin(a), -np.cos(a)], 1)
        n = np.roll(h, -1, 0) - h
        n = np.stack([n[:, 1], -n[:, 0]], 1)
        n /= np.linalg.norm(n, axis=1)[:, None]
        n *= np.sign((n * h).sum(1))[:, None]
        far = (n * h).sum(1)[None] / np.maximum(d @ n.T, 1e-6)
        return np.where(d @ n.T > 1e-6, far, 9).min(1)
    t = np.arctan2(x, -z)
    r = np.hypot(x, z)
    out = np.full(turns, np.nan)
    j = np.round(t / (2 * np.pi) * turns).astype(int) % turns
    np.fmax.at(out, j, r)
    ok = np.isfinite(out)
    return np.interp(a, a[ok], out[ok], period=2 * np.pi) if ok.any() else np.zeros(turns)


def oval(a, b, turn, n=2.35):
    """How far out a squarish oval is, a half wide and b half deep."""
    return ((np.abs(np.sin(turn)) / a) ** n + (np.abs(np.cos(turn)) / b) ** n) ** (-1 / n)


class Piece:
    """Corners in rings, sewn together."""

    def __init__(self):
        self.p, self.flat, self.tris, self.corner = [], [], [], []

    def add(self, rows):
        at = sum(map(len, self.p))
        self.p.append(np.asarray(rows, float).reshape(-1, 3))
        return at + np.arange(np.prod(np.shape(rows)[:-1])).reshape(np.shape(rows)[:-1])

    def sew(self, grid, closed=True, flip=False):
        """grid: rows of corner numbers. Closed rows are laid flat with a seam. flip: for rows that run the other way round."""
        g = np.asarray(grid)
        if closed:
            g = np.hstack([g, g[:, :1]])
        P = np.concatenate(self.p)
        q = P[g]
        u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=1), axis=2).mean(0))]
        v = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=2).mean(1))]
        at = len(self.flat)
        self.flat += [(a, b) for b in v for a in u]
        n = g.shape[1]
        i = (np.arange(g.shape[0] - 1)[:, None] * n + np.arange(n - 1)[None]).ravel()
        quads = np.concatenate([np.stack([i, i + 1, i + n + 1], 1), np.stack([i, i + n + 1, i + n], 1)])
        if flip:
            quads = quads[:, ::-1]
        self.tris.append(g.ravel()[quads])
        self.corner.append(quads + at)

    def done(self):
        return np.concatenate(self.p), np.concatenate(self.tris), np.concatenate(self.corner), np.array(self.flat)


class Tailor:
    def __init__(self, fit):
        self.fit, self.paint, self.k = fit, fit.paint, fit.k
        self.edges = Edges(self.paint)
        self.turn = np.arange(ROUND) * 2 * np.pi / ROUND
        q, T = fit.cloud(fit.p), fit.at_
        self.body = q[T["arm"] < .25]
        self.chest = q[T["arm"] < .30]
        self.leg = [q[(T["leg"] > .3) & ((q[:, 0] < 0) == s)] for s in (True, False)]

    def skin(self, y, mid, leg=None, hull=False, wide=.008):
        q = (self.chest if hull else self.body) if leg is None else self.leg[leg]
        q = q[abs(q[:, 1] - y) < wide * self.k]
        return ring_of(q, mid, hull=hull)

    def place(self, r, mid, y):
        return np.stack([mid[0] + r * np.sin(self.turn), np.broadcast_to(y, r.shape), mid[1] - r * np.cos(self.turn)], -1)

    def tube(self, low, high, wide, mid, loose, rows, hull, even=(1.0, 1.6)):
        """Rings between two edges (heights all round): as wide as painted, and clear of the skin by loose."""
        share = np.linspace(0, 1, rows)[:, None]
        y = high + (low - high) * share
        skin, r = np.zeros((rows, ROUND)), np.zeros((rows, ROUND))
        for i in range(rows):
            levels = np.linspace(y[i].min(), y[i].max(), 5) if np.ptp(y[i]) > .004 else [y[i].mean()]
            table = np.array([self.skin(h, mid(h), hull=hull) for h in levels])
            drawn = np.array([oval(*wide(h), self.turn) if wide else 0 * self.turn for h in levels])
            for j in range(ROUND):
                skin[i, j] = np.interp(y[i, j], levels, table[:, j]) if len(levels) > 1 else table[0, j]
                r[i, j] = np.interp(y[i, j], levels, drawn[:, j]) if len(levels) > 1 else drawn[0, j]
        r = np.maximum(r, skin + loose)
        r = ndimage.gaussian_filter(r, even, mode=("nearest", "wrap"))
        r = np.maximum(r, skin + loose * .7)
        mids = np.array([[mid(h) for h in row] for row in y])
        P = lambda f: np.stack([mids[..., 0] + f * np.sin(self.turn), y, mids[..., 1] - f * np.cos(self.turn)], -1)
        return P(r), P(skin - .004 * self.k)

    def lined(self, piece, rows, inner):
        """Sews a tube whose upper and lower edge are turned in to the skin."""
        lid = np.concatenate([inner[:1], rows[:1]])
        g = piece.add(rows)
        top, low = piece.add(inner[:1]), piece.add(inner[-1:])
        piece.sew(g)
        piece.sew(np.concatenate([top, g[:1]]))
        piece.sew(np.concatenate([g[-1:], low]))
        return g, lid

    def band(self):
        """Round the chest of the women, straight across from one breast to the other."""
        P, k = self.paint, self.k
        up = {v: e[0] for v, e in self.edges.band.items()}
        down = {v: e[1] for v, e in self.edges.band.items()}
        high, low = self.edges.read(up, self.turn), self.edges.read(down, self.turn)
        mid = lambda y: (0, (P.side(y, True) + P.side(y, False)) / 2)
        rows, inner = self.tube(low, high, None, mid, .005 * k, 7, True, (1.0, 1.9))
        # The skin itself is not as straight as that, and its edges lie on it.
        skin, _ = self.tube(low, high, None, mid, .0025 * k, 7, False, (.6, .8))
        for i in (0, -1):
            rows[i] += (skin[i] - rows[i]) * .35
        # No wider than the painted chest, or its corners would stand out under the arms.
        wide = P.half("trunk", np.minimum(rows[..., 1], P.at["split"] - .01 * k)) + .003 * k
        rows[..., 0] = np.where(abs(rows[..., 0]) > wide, np.sign(rows[..., 0]) * np.maximum(wide, abs(inner[..., 0]) + .006 * k), rows[..., 0])
        piece = Piece()
        self.lined(piece, rows, inner)
        self.band_edges = low, high
        return piece.done()

    def legs(self, cuts, waist, wide_leg, depth_leg, loose, ease_hem):
        """Shorts or trousers: a tube down to where the legs part and a tube for each. cuts: heights of the rings of a leg."""
        P, k, at = self.paint, self.k, self.paint.at
        high = waist
        fork = at["crotch"] + .012 * k
        mid = lambda y: (0, (P.side(y, True) + P.side(y, False)) / 2)
        wide = lambda y: (float(P.half("trunk", max(y, at["crotch"] + .03 * k))), (P.side(y, False) - P.side(y, True)) / 2)
        low = np.full(ROUND, fork + .020 * k)
        rows, inner = self.tube(low, high, wide, mid, loose, 9, False)
        piece = Piece()
        g = piece.add(rows)
        top = piece.add(inner[:1])
        piece.sew(np.concatenate([top, g]))
        # Under the crotch, from front to back.
        half, many = ROUND // 2, 7
        f, b = rows[-1][0], rows[-1][half]
        t = np.linspace(0, 1, many + 2)[1:-1]
        dip = np.stack([0 * t, f[1] + (b[1] - f[1]) * t - .030 * k * np.sin(np.pi * t) ** .6, f[2] + (b[2] - f[2]) * t], 1)
        under = piece.add(dip)
        ends = []
        for s in (0, 1):                    # The figure's left (x < 0), then its right.
            sign = -1 if s == 0 else 1
            outer = [g[-1][(-j) % ROUND] for j in range(half + 1)] if s == 0 else [g[-1][j] for j in range(half + 1)]
            loop = np.array(outer + list(under[::-1]))
            start = np.concatenate(piece.p)[loop]
            n = len(loop)
            rings = [loop]
            c0 = lambda y: (sign * float(wide_leg(y)[0] + wide_leg(y)[1]) / 2, sum(depth_leg(y)) / 2)
            want = np.linspace(0, 1, n, endpoint=False)
            cm = c0(cuts[0])
            first = np.unwrap(np.arctan2(sign * (start[:, 0] - cm[0]), -(start[:, 2] - cm[1])))
            first = np.maximum.accumulate(np.where(first < -2.2, first + 2 * np.pi, first))
            # Where each corner goes round the leg: as they come from above, then evenly.
            zero = first[0]
            even = zero + want * 2 * np.pi
            grid, lids = [], []
            for i, y in enumerate(cuts):
                w = smooth(-1, 5, i)
                a = first + (even - first) * w
                m, (x0, x1), (z0, z1) = c0(y), wide_leg(y), depth_leg(y)
                q = self.leg[s][abs(self.leg[s][:, 1] - y) < .008 * k]
                q = q * [sign, 1, 1]
                skin = ring_of(q, (abs(m[0]), m[1]))
                skin = np.interp(a, self.turn, skin, period=2 * np.pi)
                r = oval((x1 - x0) / 2, (z1 - z0) / 2, a, 2.2)
                r = np.maximum(r, skin + (loose if i < len(cuts) - 1 else ease_hem))
                grid.append((r, skin, a, m, y))
            r = np.array([x[0] for x in grid])
            r = ndimage.gaussian_filter(r, (.8, 1.0), mode=("nearest", "wrap"))
            r = np.maximum(r, np.array([x[1] for x in grid]) + loose * .7)
            for i, (_, skin, a, m, y) in enumerate(grid):
                e = r[i]
                rings.append(piece.add(np.stack([sign * (abs(m[0]) + e * np.sin(a)), np.full(n, y), m[1] - e * np.cos(a)], 1)))
            _, skin, a, m, y = grid[-1]
            lip = (r[-1] * .35 + (skin - .002 * k) * .65)
            hem = piece.add(np.stack([sign * (abs(m[0]) + lip * np.sin(a)), np.full(n, y + .012 * k), m[1] - lip * np.cos(a)], 1))
            ends.append((np.array(rings), hem))
        P_ = np.concatenate(piece.p)
        # What is sewn where the legs part is drawn even, the painted outline kept.
        links = [np.array(rings) for rings, _ in ends]
        near = {}
        for grid in links + [g]:
            m_ = grid.shape[1]
            for i in range(grid.shape[0]):
                for j in range(m_):
                    a = grid[i, j]
                    near.setdefault(a, set()).add(grid[i, (j + 1) % m_]), near.setdefault(a, set()).add(grid[i, j - 1])
                    if i:
                        near.setdefault(a, set()).add(grid[i - 1, j]), near.setdefault(grid[i - 1, j], set()).add(a)
        soft = [a for a in near if fork - .07 * k < P_[a, 1] < fork + .05 * k]
        for _ in range(10):
            q = P_.copy()
            for a in soft:
                w = .5 * smooth(.07 * k, .02 * k, abs(P_[a, 1] - fork + .01 * k)) * smooth(.11 * k, .05 * k, abs(P_[a, 0]))
                q[a] += (P_[list(near[a])].mean(0) - P_[a]) * w
            P_ = q
        piece.p = [P_]
        return piece, ends

    def waistline(self, more=0):
        return self.edges.read(self.edges.waist, self.turn) + more

    def shorts(self):
        P, k, at = self.paint, self.k, self.paint.at
        lo = at["hem"]
        wide = lambda y: (float(P.half("leg", min(y, at["crotch"] - .03 * k), 0)) * 1.0 if y < at["crotch"] - .03 * k else .004 * k, float(P.half("leg", min(y, at["crotch"] - .03 * k), 1)))
        # The painted legs of the shorts end at the linen: no lower than that is measured.
        safe = lo + .012 * k
        w = lambda y: wide(max(y, safe))
        d = lambda y: (float(P.side(max(y, safe), True)), float(P.side(max(y, safe), False)))
        cuts = np.linspace(at["crotch"] - .022 * k, lo, 6)
        piece, ends = self.legs(cuts, self.waistline(), w, d, .009 * k, .012 * k)
        for s, (rings, hem) in enumerate(ends):
            piece.sew(np.vstack([rings, hem[None]]), flip=s == 0)
        self.hem = lo
        return piece.done()

    def trousers(self, cuff, split=None):
        """One pair, in two lengths where there are boots: what shows above one, and what is left out in it. Gives the piece, which
        triangles are the lower length, and the ring of corners of each leg between the two."""
        P, k, at = self.paint, self.k, self.paint.at
        fork = at["crotch"] - .03 * k
        skin_x = lambda y: (float(P.half("leg", y, 0)), float(P.half("leg", y, 1)))
        thigh = at["hem"] + .012 * k

        def w(y):
            a = (float(P.half("leg", max(y, thigh), 0)), float(P.half("leg", max(y, thigh), 1))) if y > thigh else None
            s = skin_x(min(max(y, at["ankle"] + .01 * k), at["hem"] - .02 * k))
            ease = .014 * k + .006 * k * smooth(at["knee"], at["ankle"], y)
            b = max(s[0] - ease, .004 * k), s[1] + ease
            t = smooth(at["knee"] + .02 * k, thigh + .05 * k, y)
            top = (float(P.half("leg", max(min(y, fork), thigh), 0)), float(P.half("leg", max(min(y, fork), thigh), 1)) - .006 * k)
            return tuple(b[i] * (1 - t) + top[i] * t for i in (0, 1))

        def d(y):
            q = np.concatenate(self.leg)
            q = q[(abs(q[:, 1] - y) < .010 * k)]
            z0, z1 = q[:, 2].min(), q[:, 2].max()
            ease = .012 * k + .006 * k * smooth(at["knee"], at["ankle"], y)
            t = smooth(at["knee"] + .02 * k, thigh + .05 * k, y)
            return (z0 - ease) * (1 - t) + float(P.side(max(y, thigh), True)) * t, (z1 + ease) * (1 - t) + float(P.side(max(y, thigh), False)) * t
        cuts = np.linspace(at["crotch"] - .022 * k, cuff, 15)
        at_ = None
        if split is not None and cuff + .02 * k < split < cuts[2]:
            at_ = int(np.argmin(abs(cuts - split)))
            cuts = np.r_[np.linspace(cuts[0], split, at_ + 1), np.linspace(split, cuff, 15 - at_)[1:]]
        piece, ends = self.legs(cuts, self.waistline(.004 * k), w, d, .010 * k, .012 * k)
        if at_ is None:
            for s, (rings, hem) in enumerate(ends):
                piece.sew(np.vstack([rings, hem[None]]), flip=s == 0)
            out = piece.done()
            return out, np.zeros(len(out[1]), bool), []
        for s, (rings, hem) in enumerate(ends):
            piece.sew(rings[:at_ + 2], flip=s == 0)
        many = sum(map(len, piece.tris))
        for s, (rings, hem) in enumerate(ends):
            piece.sew(np.vstack([rings[at_ + 1:], hem[None]]), flip=s == 0)
        out = piece.done()
        return out, np.arange(len(out[1])) >= many, [rings[at_ + 1] for rings, _ in ends]


def tucked(ring, p, low, top, way, boot, k):
    """The end of a trouser leg that goes into a boot: from a ring of corners above it, drawn in to the shaft and down inside.
    low, top: the ankle, and how high the boot is. way: down the shin. boot: a cloud of places on it. Rows of places."""
    side = np.array([1., 0, 0]) - way * way[0]
    side /= np.linalg.norm(side)
    up = np.cross(way, side)

    def round_(q):
        d = q - low
        out = d - np.outer(d @ way, way)
        return np.arctan2(out @ up, out @ side), np.linalg.norm(out, axis=1)
    turn, reach = round_(p[ring])
    b = boot[(boot[:, 1] < top - .008 * k) & (boot[:, 1] > top - .060 * k)]
    bt, br = round_(b)
    shaft = np.array([np.percentile(br[i], 10) if (i := abs((bt - a + np.pi) % (2 * np.pi) - np.pi) < .35).sum() > 5 else np.nan for a in turn])
    shaft = np.where(np.isfinite(shaft), shaft, np.nanmedian(shaft))
    shaft = ndimage.gaussian_filter1d(shaft, 1.5, mode="wrap") - .004 * k
    rows = []
    for h, share in ((.026, .25), (.013, .72), (.001, 1.), (-.030, 1.), (-.065, 1.06)):
        r = reach + (np.minimum(shaft, reach) - reach) * min(share, 1) - .06 * shaft * (share > 1)
        # Down the shin to that height.
        along = (top + h * k - low[1]) / way[1]
        rows.append(low + np.outer(np.full(len(ring), along), way) + np.outer(np.cos(turn) * r, side) + np.outer(np.sin(turn) * r, up))
    return np.array(rows)


def edged(q, at, way, side, low, high, k, turned_in, within, rows=6, lined=None, most_lined=.15, turns=36):
    """A clean edge for a garment of the clothed figure that is torn where another lay over it: a strip of the same cloth just
    outside it, all round, and turned in. q: a cloud of places on it, and the axis it goes round. low, high: from where to
    where along that axis, the edge that shows first. within: what it has to go round. lined: from how far along it lies
    just inside the garment, and shows only through its holes. Gives rows of corners."""
    side = side - way * (side @ way)
    side /= np.linalg.norm(side)
    up = np.cross(way, side)
    ways = np.arange(turns) * 2 * np.pi / turns - np.pi
    levels = np.linspace(low, high, rows)

    def read(q, part):
        d = q - at
        along = d @ way
        out = d - np.outer(along, way)
        turn, reach = np.arctan2(out @ up, out @ side), np.linalg.norm(out, axis=1)
        table = np.full((rows, turns), np.nan)
        for i, h in enumerate(levels):
            here = abs(along - h) < .014 * k
            t, r = turn[here], reach[here]
            for j, a in enumerate(ways):
                near = abs((t - a + np.pi) % (2 * np.pi) - np.pi) < .16
                if near.sum() > 5:
                    table[i, j] = np.percentile(r[near], part)
        return table
    table = read(q, 90 if lined is None else 70)
    # Where it is torn: as it is above or below, then as it is to the sides.
    for j in range(turns):
        ok = np.isfinite(table[:, j])
        if ok.any():
            table[:, j] = np.interp(levels, levels[ok], table[ok, j])
    ok = np.isfinite(table[0])
    table = np.array([np.interp(ways, ways[ok], r[ok], period=2 * np.pi) for r in table])
    # What hangs on it (a pouch, a buckle) is not its shape.
    table = ndimage.median_filter(np.hstack([table] * 3), (3, 9), mode="nearest")[:, turns:2 * turns]
    table = ndimage.gaussian_filter(table, (1.0, 1.1), mode=("nearest", "wrap"))
    # Wide enough for what is under it, and widening to that little by little.
    inside = np.nan_to_num(read(within, 99.5), nan=0) + .007 * k
    more = np.maximum(inside - table, 0)
    if lined is None:
        more = np.maximum(ndimage.gaussian_filter(ndimage.maximum_filter(more, (3, 3), mode=("nearest", "wrap")), (.6, .8), mode=("nearest", "wrap")), more)
        table = table + more + .004 * k
    else:
        near = abs(levels - low)
        most = ndimage.gaussian_filter1d(ndimage.maximum_filter1d(more[near < lined].max(0), 3, mode="wrap"), 1.2, mode="wrap")
        lined = np.clip(most * 14, lined, most_lined * k)
        flare = most[None] * (1 - np.clip(near[:, None] / (lined + .01 * k), 0, 1))
        show = smooth(lined + .035 * k, lined - .035 * k, near[:, None])
        # As it was all round where the two change places, so that no line shows there.
        table = (table + .003 * k * smooth(lined, 0, near[:, None]) + flare) * show + (table - .014 * k) * (1 - show)
    put = lambda h, r: at + np.outer(np.broadcast_to(h, r.shape), way) + np.outer(np.cos(ways) * r, side) + np.outer(np.sin(ways) * r, up)
    into = np.sign(high - low)
    out = [put(low + into * h * k, table[0] - inn * k) for h, inn in turned_in]
    out += [put(h, r) for h, r in zip(levels, table)]
    return np.array(out + [put(high + into * .004 * k, table[-1] - .010 * k)])


def evened(w, shape):
    """Weights of corners in rows all round, evened out along the cloth."""
    w = w.reshape(*shape, -1)
    w = ndimage.gaussian_filter(w, (1.5, 1.5, 0), mode=("nearest", "wrap", "nearest"))
    w = w.reshape(shape[0] * shape[1], -1)
    return w / np.maximum(w.sum(1, keepdims=True), 1e-9)


def strip(rows, at, facing):
    """Rows of corners all round, sewn: triangles, and the same laid flat."""
    n, m = rows.shape[:2]
    g = at + np.arange(n * m).reshape(n, m)
    g = np.hstack([g, g[:, :1]])
    i = (np.arange(n - 1)[:, None] * (m + 1) + np.arange(m)[None]).ravel()
    quads = np.concatenate([np.stack([i, i + 1, i + m + 2], 1), np.stack([i, i + m + 2, i + m + 1], 1)])
    t = g.ravel()[quads]
    p = rows.reshape(-1, 3)
    a = t - at
    f = np.cross(p[a[:, 1]] - p[a[:, 0]], p[a[:, 2]] - p[a[:, 0]])
    if (f * (p[a].mean(1) - facing)).sum() < 0:
        t, quads = t[:, ::-1], quads[:, ::-1]
    q = np.concatenate([rows, rows[:, :1]], 1)
    u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=1), axis=2).mean(0))]
    v = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=2).mean(1))]
    return t, quads, np.array([(x, y) for y in v for x in u])


def held(p, skin_p, skin_w, tris, skin_all, k, times=14):
    """Cloth hangs on the bones of the skin under it, evened out along the cloth. Where it lies close on the skin (a waist, a
    band) it goes just as that does (skin_all: with the share of the arms), or the skin would come through in a bend."""
    from scipy import sparse
    far, i = cKDTree(skin_p).query(p, k=6)
    w = 1 / np.maximum(far, 1e-3)
    out = np.einsum("ij,ijk->ik", w / w.sum(1, keepdims=True), skin_w[i])
    near = np.einsum("ij,ijk->ik", w / w.sum(1, keepdims=True), skin_all[i])
    close = smooth(.030 * k, .015 * k, far[:, 0])[:, None]
    e = np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]])
    n = len(p)
    m = sparse.coo_matrix((np.ones(2 * len(e)), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), (n, n)).tocsr()
    m.data[:] = 1
    many = np.maximum(np.asarray(m.sum(1)), 1)
    for _ in range(times):
        out = .5 * out + .5 * np.asarray(m @ out) / many
    out = out / out.sum(1, keepdims=True)
    return out * (1 - close) + near / near.sum(1, keepdims=True) * close
