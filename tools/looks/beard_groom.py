"""Grows a beard on a chin and writes it out as one skinned piece that fits all the faces of a body.

A style (beard_styles.py) says how the beard hangs as a whole: where it begins on the cheek, how far below the jaw it reaches, how
wide it is on the way and how far it stands out. That is its form. Then come a dark closed body just inside the form, so that
nothing shows through, tufts laid on it in rows from the bottom up, each over the ones below it like tiles, and short hairs where
it begins on the skin. Everything is done on his left and mirrored, so that a beard is as even as the faces are.

Lengths are in metres on the Human man; every head is worked at its own size (Chin.size).
"""
import json
import struct

import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree

from beard_chin import ART, FIVE, G, Chin, step, unit
from beard_paint import SHEET, SIZE as PAGE

OUT = ART / "beards"
DOWN = np.array([0., -1, 0])


def curve(points, t):
    """A soft line through (t, value, ...) points."""
    p = np.array(points, float)
    return np.stack([smooth_interp(p[:, 0], p[:, k], t) for k in range(1, p.shape[1])], -1)


def smooth_interp(x, y, t):
    from scipy.interpolate import PchipInterpolator
    return PchipInterpolator(x, y)(np.clip(t, x[0], x[-1]))


# Across the beard, 0 the middle of the chin and 1 the front of the ear: the edge on the cheek, and the edge of the jaw below it.
CHEEK = [(0, .500, .384), (.12, .540, .376), (.22, .577, .381), (.32, .608, .400), (.42, .636, .432), (.55, .676, .478), (.70, .712, .552), (.85, .745, .645), (1., .771, .728)]
JAW = [(0, .500, .312), (.12, .540, .313), (.22, .580, .320), (.32, .622, .333), (.42, .660, .352), (.55, .705, .388), (.70, .752, .440), (.85, .783, .490), (1., .800, .540)]
THROAT = [(0, .500, .236), (.22, .590, .244), (.42, .690, .290), (.55, .745, .335), (.70, .786, .400), (.85, .800, .465), (1., .803, .535)]


class Beard:
    def __init__(self, chin, seed=1):
        self.cheek, self.jaw, self.throat = CHEEK, JAW, THROAT
        self.c, self.s = chin, chin.size
        self.rng = np.random.default_rng(seed)
        self.parts = []
        # Places on the skin a beard is carried by: those that are the same bit of skin on every man. Where the picture's edge runs, one
        # may have neck and another an ear.
        u, v = (np.arange(G // 2, int(.82 * G), 3) + .5) / G, (np.arange(int(.14 * G), int(.72 * G), 3) + .5) / G
        uv = np.stack(np.meshgrid(u, v), -1).reshape(-1, 2)
        uv = np.vstack([uv, uv * [-1, 1] + [1, 0]])
        moves = np.array([chin.shift(k, uv) for k in chin.faces])
        near = np.linalg.norm(moves, axis=-1) < .030 * chin.size
        same = near[:FIVE].all(0)
        self.moves, self.near, uv = moves[:, same], near[:, same], uv[same]
        self.skin, self.skin_n = chin.at(uv)
        self.skin_tree = cKDTree(self.skin)

    def flip(self, v):
        return v * [-1, 1, 1] + [2 * self.c.mid, 0, 0]

    # ---- the form
    def form(self, hem, wide, out, thick, cheek=CHEEK, jaw=JAW, throat=THROAT, clear=.010, cols=41, rows=48, curl=.35, soft=1.2, whole=True):
        """hem(t): how far below the jaw it reaches. wide(d): how wide it is d below the jaw, beside the jaw. out(d): how far it stands
        forward of the chin there. thick(t): how far it stands off the skin at the jaw. curl: how much of its end turns in under. whole: that it meets in
        the middle, as whiskers do not."""
        c, s = self.c, self.s
        t = np.linspace(0, 1, cols)
        A, B = curve(cheek, t), curve(jaw, t)
        k = np.linspace(0, 1, 28)
        # Down the skin from the cheek to the jaw, standing further off as it goes.
        uv = A[:, None] * (1 - k[None, :, None]) + B[:, None] * k[None, :, None]
        P, N = c.at(uv)
        th = np.array([thick(q) for q in t]) * s
        N = unit(ndimage.gaussian_filter(N, (1.5, 3, 0), mode="nearest"))
        skin = P + N * (th[:, None] * step(-.10, .92, k)[None] + .0006 * s)[..., None]
        # And from there down through the air: the jaw's own outline, made wider or narrower, and brought forward.
        J = skin[:, -1]
        paths = []
        for i, q in enumerate(t):
            h = max(hem(q) * s, 1e-4)
            d = np.linspace(0, h, 40)[1:]
            w = np.array([wide(x / s) for x in d])
            f = np.array([out(x / s) for x in d]) * s
            x = c.mid + (J[i, 0] - c.mid) * w
            z = c.chin[2] - f + (J[i, 2] - c.chin[2]) * (1 - .55 * step(0, .16 * s, d)) - th[0] * 0
            z = J[i, 2] + (z - J[i, 2]) * step(0, .022 * s, d)
            y = J[i, 1] - d
            # It lies on the chest, a little clear of it.
            z = np.minimum(z, np.where(y < c.chin[1] - .030 * s, c.front(x, y) - clear * s, 9))
            # The end turns in under itself.
            turn = np.clip((d / h - (1 - curl)) / max(curl, 1e-3), 0, 1)
            z = z + turn ** 2 * curl * h * .42
            paths.append(np.vstack([skin[i], np.stack([x, y, z], 1)]))
        F, L = [], []
        for p in paths:
            a = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
            u = np.linspace(0, a[-1], rows)
            F.append(np.stack([np.interp(u, a, p[:, j]) for j in range(3)], 1))
            L.append(a[-1])
        F = np.array(F)
        full = np.concatenate([self.flip(F[1:][::-1]), F]) if whole else np.concatenate([np.repeat(F[:1], cols - 1, 0), F])          # both sides, so that the middle is as smooth as the rest
        full = ndimage.gaussian_filter(full, (soft, soft, 0), mode="nearest")
        self.cheek, self.jaw, self.throat = cheek, jaw, throat
        self.F = full[cols - 1:]
        if whole:
            self.F[0, :, 0] = c.mid
        self.L = np.array(L)
        self.t = t
        self.edge_uv, self.jaw_uv = A, B
        e = np.concatenate([self.flip(self.F[1:4][::-1]) if whole else 2 * self.F[:1] - self.F[1:4][::-1], self.F])
        n = np.cross(np.gradient(e, axis=1), np.gradient(e, axis=0))[3:]
        n *= np.sign((n * (self.F - (c.chin + [0, 0, .06 * s]))).sum(-1, keepdims=True) + 1e-12)
        self.FN = unit(ndimage.gaussian_filter(unit(n), (1., 1., 0), mode="nearest"))
        return self

    def on(self, t, a, off=0.):
        """A point on the form: t across (below 0 is his right), a metres down from the edge on the cheek. Past the end it hangs on."""
        t, a = np.broadcast_arrays(np.asarray(t, float), np.asarray(a, float))
        side = np.where(t < 0, -1., 1.)
        q = np.clip(np.abs(t), 0, 1)
        i = q * (len(self.t) - 1)
        L = np.interp(q, self.t, self.L)
        j = np.clip(a / L, 0, 1) * (self.F.shape[1] - 1)
        look = lambda m: np.stack([ndimage.map_coordinates(m[..., k], [i.ravel(), j.ravel()], order=1, mode="nearest") for k in range(3)], -1).reshape(t.shape + (3,))
        p, n = look(self.F), unit(look(self.FN))
        last = look_end = np.stack([np.interp(q, self.t, self.F[:, -1, k] - self.F[:, -6, k]) for k in range(3)], -1)
        over = np.maximum(a - L, 0)
        way = unit(unit(look_end) * .75 + DOWN * .6)
        p = p + way * over[..., None]
        p = p + n * np.broadcast_to(np.asarray(off, float), t.shape)[..., None]
        return np.where(side[..., None] < 0, self.flip(p), p), np.where(side[..., None] < 0, n * [-1, 1, 1], n)

    # ---- pieces
    def add(self, V, T, N, U, shade=1., fade=1., mask=0., sway=0., both=False, lie=None, bare=0.):
        """lie: how much of a jaw's own shape it takes on, if not all (carried())."""
        V, N, U = np.array(V, float).reshape(-1, 3), unit(np.array(N, float).reshape(-1, 3)), np.array(U, float).reshape(-1, 2)
        T = np.array(T, int).reshape(-1, 3)
        n = len(V)
        full = lambda x: np.asarray(x, float) * np.ones(n)
        one = (V, T, N, U, full(shade), full(fade), full(mask), full(sway), np.full(n, np.nan) if lie is None else full(lie), full(bare))
        self.parts.append(one)
        if both:
            self.parts.append((self.flip(V), T[:, ::-1], N * [-1, 1, 1]) + one[3:])

    def uv(self, strip, a, b):
        """Corners in the sheet: a across and b down one of its pictures, 0 to 1."""
        x, y, w, h = SHEET[strip]
        return np.stack([(x + 1 + (w - 2) * np.asarray(a, float)) / PAGE, (y + 1 + (h - 2) * np.asarray(b, float)) / PAGE], -1)

    def ribbon(self, C, N, width, strip, bulge=.20, wide=3, cover=(0., 1.), flip=False, tilt=0., shade=1., sway=0., both=True, sink=.0015, taper=None, lie=None, fade=1., ease=.25):
        """A tuft along a line: domed across, so that it has a thickness, and its root sunk among the others."""
        m = len(C)
        L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))])
        q = L / L[-1]
        D = unit(np.gradient(C, axis=0))
        B = unit(np.cross(D, N))
        N = unit(np.cross(B, D))
        w = np.asarray(width, float) * (np.ones(m) if taper is None else np.interp(q, *taper))
        r = np.asarray(tilt, float) * np.ones(m)
        B, N = B * np.cos(r)[:, None] + N * np.sin(r)[:, None], N * np.cos(r)[:, None] - B * np.sin(r)[:, None]
        across = np.linspace(-1, 1, wide)
        root = np.clip(q / ease, 0, 1)
        V, Q, U = [], [], []
        for i in range(m):
            dome = (1 - across ** 2) * bulge * w[i] * (.35 + .65 * root[i])
            V.append(C[i] + B[i] * (across * w[i] / 2)[:, None] + N[i] * (dome - sink * self.s * (1 - root[i]))[:, None])
            Q.append(N[i] + B[i] * (across * min(2.4 * bulge + .25, .95))[:, None])
            U.append(self.uv(strip, (-across if flip else across) * .5 + .5, np.full(wide, cover[0] + (cover[1] - cover[0]) * q[i])))
        T = [[i * wide + k, i * wide + k + 1, (i + 1) * wide + k] if o == 0 else [i * wide + k + 1, (i + 1) * wide + k + 1, (i + 1) * wide + k] for i in range(m - 1) for k in range(wide - 1) for o in (0, 1)]
        self.add(np.vstack(V), T, np.vstack(Q), np.vstack(U), shade=np.repeat(np.asarray(shade, float) * np.ones(m), wide), sway=np.repeat(q ** 1.5 * sway, wide), both=both, lie=lie, fade=np.repeat(np.asarray(fade, float) * np.ones(m), wide))

    def lay(self, t, a, length, width, strip, segs=4, off=(.0, .0035, .004), drift=0., gather=None, wave=(.0, .03, 0.), middle=False, **k):
        """A tuft on the form, growing down from (t, a). off: how far outside the form its root, middle and tip lie. drift: how far it
        leans across on the way. gather(t, a): where along the beard it is drawn to, if anywhere."""
        s = self.s
        q = np.linspace(0, 1, segs + 1) ** 1.05
        d = a + q * length * s
        across = t + drift * q ** 1.4
        if gather is not None:
            across = gather(across, d / s, q)
        lift = np.interp(q, [0, .45, 1], off) * s
        C, N = self.on(across, d, lift)
        if wave[0]:
            D = unit(np.gradient(C, axis=0))
            C = C + unit(np.cross(D, N)) * (np.sin(2 * np.pi * (q * length / wave[1] + wave[2])) * wave[0] * s * np.clip(q * 2.2, 0, 1))[:, None]
        if middle:
            C[:, 0] = self.c.mid
        self.ribbon(C, N, width * s, strip, both=not middle, **k)

    def laps(self, n, length, tile, shift=0):
        """Where n+1 lines along a sheet of hair, length metres long, fall in a picture tile metres wide that is mirrored to go on. The
        picture always turns on a line and never between two, where both would get the same hair."""
        k = max(int(round(n * tile / max(length, 1e-6))), 1)
        return np.abs(((np.arange(n + 1) + shift) / k + 1) % 2 - 1)

    def across(self, t):
        """How long the beard is from the middle to the ear, halfway down."""
        return np.linalg.norm(np.diff(self.on(t, np.interp(t, self.t, self.L) * .6)[0], axis=0), axis=1).sum()

    def body(self, cols=10, rows=5, off=-.0024, shade=.74, top=.026, tile=.052, end=.95, low=.72, bare=0., strip="bed", bumps=0.):
        """The dark inside: a closed shape, so that a beard has no holes and shows no neck through it."""
        s = self.s
        t = np.linspace(0, 1, cols)
        V, N, U, S, F = [], [], [], [], []
        run, long_ = self.laps(cols - 1, self.across(t), tile * s), self.L.max()
        for i, q in enumerate(t):
            fall = self.laps(rows + 2, long_ * (rows + 2) / rows, tile * s / 2)
            L = np.interp(q, self.t, self.L)
            a = np.linspace(min(.010 * s / L, .5), 1, rows + 1) * L * end
            p, n = self.on(np.full(rows + 1, q), a, off * s * step(0, .012 * s, a))
            p[0] = self.c.at(self.uv_at(q, a[0]))[0] - n[0] * .001 * s
            if bumps:
                w = 170 / s
                p[1:] += n[1:] * (bumps * s * np.sin(p[1:, 0] * w + 2 * np.sin(p[1:, 1] * w * .6)) * np.sin(p[1:, 1] * w * .9 + 1 + 2 * np.sin(p[1:, 2] * w * .5)))[:, None]
            V.append(p), N.append(n)
            U.append(self.uv(strip, np.full(rows + 1, run[i]), fall[:rows + 1]))
            S.append(np.full(rows + 1, shade)), F.append(np.full(rows + 1, 1.) if L > .02 * s else np.zeros(rows + 1))
            # Under, back to the throat.
            r, m = self.c.at(curve(self.throat, np.array(q)))
            r = r - m * .003 * s
            e = p[-1]
            sag = (e + r) / 2 + DOWN * min(np.linalg.norm(e - r) * .10, .008 * s)
            for z, g in ((sag, .5), (r, 1.)):
                V[-1], N[-1] = np.vstack([V[-1], z]), np.vstack([N[-1], unit(DOWN + n[-1] * (1 - g) * .6)])
                U[-1] = np.vstack([U[-1], self.uv(strip, run[i], fall[rows + (1 if g < 1 else 2)])])
                S[-1], F[-1] = np.append(S[-1], shade * low), np.append(F[-1], F[-1][-1])
        k = rows + 3
        T = [q for i in range(cols - 1) for j in range(k - 1) for q in ([i * k + j, i * k + j + 1, (i + 1) * k + j], [i * k + j + 1, (i + 1) * k + j + 1, (i + 1) * k + j])]
        self.add(np.vstack(V), T, np.vstack(N), np.vstack(U), shade=np.concatenate(S), fade=np.concatenate(F), both=True, bare=bare)

    def under(self, ts=(.42, .57, .71, .84, .96), width=.034, strips=("tuft0", "tuft2"), shade=1., end=1.0):
        """Tufts on what is seen of the inside from the side, from the throat to the end."""
        s = self.s
        for i, t in enumerate(ts):
            r, m = self.c.at(curve(self.throat, np.array(t)))
            e, n = self.on(t, np.interp(t, self.t, self.L) * end, -.001 * s)
            q = np.linspace(0, 1, 3)[:, None]
            C = r * (1 - q) + e * q + DOWN * (np.sin(np.pi * q * .9) * min(np.linalg.norm(e - r) * .12, .009 * s))
            out = unit(np.array([n[0] * .8, -.55, .55]))
            self.ribbon(C + out * .0022 * s, np.tile(out, (3, 1)), width * s, strips[i % len(strips)], bulge=.12, shade=shade, flip=i % 2 == 0, sink=.001, cover=(.10, .96))

    def uv_at(self, q, a):
        """The place in the picture that lies a metres below the edge on the cheek."""
        e, j = curve(self.cheek, np.array(q)), curve(self.jaw, np.array(q))
        per = np.linalg.norm(self.c.at(j)[0] - self.c.at(e)[0]) / max(np.linalg.norm(j - e), 1e-6)
        return e + unit(j - e) * a / per

    def clump(self, p, n, size, strip, turn=0., shade=1., bend=.22, both=True, lie=None):
        """A knot of tight curls: a square card on the skin or the form, domed, so that its edge breaks the outline."""
        s = self.s
        n = unit(np.asarray(n, float))
        b = unit(np.cross(np.array([.2, 1., .1]), n))
        u = np.cross(n, b)
        b, u = b * np.cos(turn) + u * np.sin(turn), u * np.cos(turn) - b * np.sin(turn)
        V, N, U = [], [], []
        for j in (-1, 0, 1):
            for i in (-1, 0, 1):
                V.append(p + (b * i + u * j) * size * s / 2 - n * bend * size * s * (i * i + j * j) * .5)
                N.append(n + (b * i + u * j) * .55)
                U.append(self.uv(strip, (i + 1) / 2, (j + 1) / 2))
        T = [q for j in range(2) for i in range(2) for q in ([j * 3 + i, j * 3 + i + 1, j * 3 + i + 3], [j * 3 + i + 1, j * 3 + i + 4, j * 3 + i + 3])]
        self.add(V, T, N, U, shade=shade, both=both, lie=lie)

    def shell(self, lift, strip="short", cols=10, rows=5, shade=1., tile=.060, start=.0, end=1., soft=.010, thin=1., shift=0):
        """A close coat of short hair, lift off the skin at the jaw, that ends softly all round. It is only as wide as the form."""
        s = self.s
        t = np.linspace(0, 1, cols)
        run, fall = self.laps(cols - 1, self.across(t), tile * s, shift), self.laps(rows, self.L.max(), tile * s, shift)
        V, N, U, F = [], [], [], []
        for i, q in enumerate(t):
            L = np.interp(q, self.t, self.L)
            a = np.concatenate([[start * s], np.linspace(max(start * s + soft * s, .10 * L), L * end, rows)])
            p, n = self.on(np.full(rows + 1, q), a, lift * s * np.clip(a / (.02 * s), .25, 1))
            V.append(p), N.append(n), U.append(self.uv(strip, np.full(rows + 1, run[i]), fall))
            f = np.full(rows + 1, thin)
            f[0] = .3 * thin
            F.append(f * (1 if q < .995 else .55))
        k = rows + 1
        T = [z for i in range(cols - 1) for j in range(k - 1) for z in ([i * k + j, i * k + j + 1, (i + 1) * k + j], [i * k + j + 1, (i + 1) * k + j + 1, (i + 1) * k + j])]
        self.add(np.vstack(V), T, np.vstack(N), np.vstack(U), shade=shade, fade=np.concatenate(F), both=True, bare=.7)

    def lock(self, places, width, strip, segs=6, out=None, both=True, clear=.012, **k):
        """A long lock through the air along places, metres (to the side, below the chin, forward of the chin), never into the chest."""
        s, c = self.s, self.c
        p = np.array(places, float) * [-1, -1, -1] * s + [c.mid, c.chin[1], c.chin[2]]
        q = np.linspace(0, 1, 40)
        C = np.stack([smooth_interp(np.linspace(0, 1, len(p)), p[:, j], q) for j in range(3)], 1)
        lie = c.front(C[:, 0], C[:, 1]) - clear * s
        C[:, 2] = np.where(C[:, 1] < c.chin[1] - .03 * s, np.minimum(C[:, 2], lie), C[:, 2])
        C[:, 2] = ndimage.gaussian_filter1d(C[:, 2], 2, mode="nearest")
        N = self.facing(C) if out is None else np.tile(unit(np.array(out, float)), (40, 1))
        i = np.linspace(0, 39, segs + 1).round().astype(int)
        if not both:
            C[:, 0] = c.mid
        self.ribbon(C[i], N[i], width * s, strip, both=both, **k)

    def fringe(self, up=.004, down=.020, cols=12, span=.075, strip="edge", shade=.95, t0=0., t1=1., lift=.0010):
        """Short hairs along the edge on the cheek, few at the top and thick where the beard begins."""
        s = self.s
        t = np.linspace(t0, t1, cols + 1)
        e, j = curve(self.cheek, t), curve(self.jaw, t)
        way = unit(j - e)
        P0, _ = self.c.at(e)
        per = np.linalg.norm(self.c.at(e + way * .02)[0] - P0, axis=1) / .02          # metres to one step in the picture
        run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P0, axis=0), axis=1))]) / (span * s)
        V, N, U = [], [], []
        for i in range(cols + 1):
            for r, v in ((-up, 0.), ((down - up) * .45, .5), (down, 1.)):
                p, n = self.c.at(e[i] + way[i] * r * s / per[i])
                V.append(p + n * (lift + .0022 * max(v - .3, 0)) * s), N.append(n)
                U.append(self.uv(strip, abs((run[i] + 1) % 2 - 1), v))
        T = [q for i in range(cols) for k in range(2) for q in ([i * 3 + k, i * 3 + k + 1, i * 3 + k + 3], [i * 3 + k + 1, i * 3 + k + 4, i * 3 + k + 3])]
        self.add(V, T, N, U, shade=shade, both=True, bare=1.)

    def tash(self, places, tail, width, strip="tash0", segs=7, off=.004, bulge=.30, wide=3, taper=([0, .12, .5, .8, 1], [.62, .92, 1., .8, .5]), shade=1.05, flip=False, tilt=0., lie=None, cover=(.02, 1.), sway=0., sink=.0008, ease=.25):
        """One half of a moustache: along places on the lip in the picture, then through the air along tail, steps in metres as
        (out to the side, up, forward)."""
        s = self.s
        q = np.linspace(0, 1, 24)
        uv = curve([(i / (len(places) - 1), *p) for i, p in enumerate(places)], q)
        P, N = self.c.at(uv)
        P = P + N * (off * s * step(-.25, .5, q))[:, None]
        way = np.array([-1., 1, -1])          # his left is less x, and forward is less z
        if tail:
            n1 = N[-1]
            for d in tail:
                P = np.vstack([P, P[-1] + np.array(d) * way * s])
                n1 = unit(n1 * .9 + np.array([-.25, 0, -.1]))
                N = np.vstack([N, n1])
        L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
        fine = np.linspace(0, L[-1], 60)
        C = ndimage.gaussian_filter1d(np.stack([np.interp(fine, L, P[:, k]) for k in range(3)], 1), 2.5, axis=0, mode="nearest")
        M = unit(ndimage.gaussian_filter1d(np.stack([np.interp(fine, L, N[:, k]) for k in range(3)], 1), 3., axis=0, mode="nearest"))
        i = np.linspace(0, 59, segs + 1).round().astype(int)
        self.ribbon(C[i], M[i], width * s, strip, bulge=bulge, wide=wide, taper=taper, shade=shade, flip=flip, tilt=tilt, cover=cover, sink=sink, lie=lie, sway=sway, ease=ease)

    # ---- plaits
    def line(self, start, points, clear=.012):
        """A line that hangs from start through points (out to the side, down, both from start), lying on the chest."""
        s, c = self.s, self.c
        p = np.array(start, float)
        if len(p) == 2:
            p = np.append(p, c.front(*p) - clear * s)
        pts = [p] + [p + np.array([-x, -y, 0]) * s for x, y in points]
        k = np.linspace(0, 1, 80)
        q = np.stack([smooth_interp(np.linspace(0, 1, len(pts)), np.array(pts)[:, j], k) for j in range(3)], 1)
        lie = c.front(q[:, 0], q[:, 1]) - clear * s
        q[:, 2] = np.where(k > 0, np.minimum(q[:, 2] + (lie - q[:, 2]) * step(0, .35, k), np.where(q[:, 1] < c.chin[1] - .03 * s, lie, 9)), q[:, 2])
        q[:, 2] = ndimage.gaussian_filter1d(q[:, 2], 4, mode="nearest")
        q[:, 2] = np.minimum(q[:, 2], np.where(k > .3, lie, 9))
        L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
        f = np.linspace(0, L[-1], 80)
        return np.stack([np.interp(f, L, q[:, j]) for j in range(3)], 1), L[-1]

    def facing(self, C):
        """Out from the chest along a line."""
        c, e = self.c, .012
        zx = (c.front(C[:, 0] + e, C[:, 1]) - c.front(C[:, 0] - e, C[:, 1])) / (2 * e)
        zy = (c.front(C[:, 0], C[:, 1] + e) - c.front(C[:, 0], C[:, 1] - e)) / (2 * e)
        n = unit(np.stack([np.clip(zx, -.5, .5), np.clip(zy, -.6, .6), -np.ones(len(C))], 1))
        return unit(ndimage.gaussian_filter1d(n, 6, axis=0, mode="nearest"))

    def plait(self, C, length, width, turns, both=True, sway=(0., 0.), shade=1., taper=(1., .82), deep=.62, segs=4, wide=3):
        """Three strands over and under, each time one comes to the front a fat leaf of its own, so that the edge is as knobbly as a
        plait's. C: its line, width: at the top."""
        s = self.s
        N = self.facing(C)
        D = unit(np.gradient(C, axis=0))
        B = unit(np.cross(D, N))
        N = unit(np.cross(B, D))
        L = np.linspace(0, length, len(C))
        at = lambda a: [np.stack([np.interp(a, L, m[:, k]) for k in range(3)], -1) for m in (C, B, N)]
        n = int(turns * 2)
        pitch = length / (turns + .55)
        girth = lambda a: width * s * np.interp(a / length, [0, 1], taper)
        # What is behind them, so that nothing shows between.
        a = np.linspace(0, length, 7)
        c, b, m = at(a)
        g = girth(a)[:, None]
        V = np.stack([c - b * g * .40 - m * g * .18, c + m * g * .10, c + b * g * .40 - m * g * .18, c - m * g * deep * .55], 1).reshape(-1, 3)
        Q = np.stack([unit(-b + m * .3), m, unit(b + m * .3), -m], 1).reshape(-1, 3)
        U = np.stack([self.uv("bed", np.full(7, x), a / length * .9) for x in (0., .3, .6, .9)], 1).reshape(-1, 2)
        T = [q for i in range(6) for k in range(4) for q in ([i * 4 + k, i * 4 + (k + 1) % 4, i * 4 + 4 + k], [i * 4 + (k + 1) % 4, i * 4 + 4 + (k + 1) % 4, i * 4 + 4 + k])]
        q = np.repeat(a / length, 4)
        self.add(V, T, Q, U, shade=.45 * shade, both=both, sway=sway[0] + (sway[1] - sway[0]) * q)
        for k in range(n + 1):
            side = 1 if k % 2 else -1
            top = (k * .5 - .28) * pitch
            if top + .75 * pitch > length:
                break          # the ring has the rest
            f = np.linspace(0, 1, segs + 1)
            # From behind its own edge, over the front, down to the middle and under the next.
            x = side * np.interp(f, [0, .22, .55, 1], [.40, .47, .26, -.16])
            z = np.interp(f, [0, .22, .55, .85, 1], [-.20, .10, .33, .22, .04]) * deep / .62
            y = np.interp(f, [0, .22, .55, 1], [.0, .24, .66, 1.16])
            a = np.clip(top + y * pitch * 1.02, 0, length)
            z = z * np.clip((length - a) / (.8 * pitch) + .15, .15, 1)
            x = x * np.clip((length - a) / (.5 * pitch) + .72, .72, 1)
            c, b, m = at(a)
            g = girth(a)[:, None]
            P = c + b * x[:, None] * g + m * z[:, None] * g
            out = unit(m * .8 + b * x[:, None] * 1.6)
            w = pitch * np.interp(f, [0, .25, .7, 1], [.86, 1.12, 1.06, .74])
            keep = np.interp(top + pitch * .55, [-.1 * pitch, .25 * pitch], [.7, 1.])
            self.ribbon(P, out, w * 1.04, "leaf%d" % self.rng.integers(4), bulge=.27, wide=wide, shade=shade * keep, both=both, sink=0., flip=bool(self.rng.random() < .5), sway=0.)
            last = self.parts[-1 - both]
            last[7][:] = sway[0] + (sway[1] - sway[0]) * np.clip((top + pitch * .5) / length, 0, 1)
            if both:
                self.parts[-1][7][:] = last[7]

    def ring(self, C, at, radius, tall, both=True, sides=10, strip="ring", flat=.80, sway=0., turn=0., shade=1.15):
        """A broad ring round a plait. at: how far along its line."""
        s = self.s
        N = self.facing(C)
        i = at * (len(C) - 1)
        c, n = np.array([np.interp(i, range(len(C)), C[:, k]) for k in range(3)]), unit(np.array([np.interp(i, range(len(C)), N[:, k]) for k in range(3)]))
        d = unit(np.array([np.interp(min(i + 3, len(C) - 1), range(len(C)), C[:, k]) - np.interp(max(i - 3, 0), range(len(C)), C[:, k]) for k in range(3)]))
        b = unit(np.cross(d, n))
        n = unit(np.cross(b, d))
        V, Q, U, S = [], [], [], []
        rows = ((-.5, .90, .0), (-.5, 1.05, .02), (0., 1., .5), (.5, 1.05, .98), (.5, .90, 1.))
        for y, r, v in rows:
            for k in range(sides + 1):
                w = 2 * np.pi * k / sides
                o = b * np.sin(w) + n * np.cos(w) * flat
                V.append(c + d * y * tall * s + o * radius * r * s)
                S.append(shade * (.62 + .52 * np.clip(np.cos(w + .35), 0, 1) ** 1.3) * (1. if r > 1 else .75))
                Q.append(unit(b * np.sin(w) + n * np.cos(w) + d * (.9 * np.sign(y) if r < 1 else .25 * np.sign(y))))
                U.append(self.uv(strip, (k / sides * 2 + turn) % 1 if k < sides else ((k / sides * 2 + turn) - 1e-6) % 1, v))
        # The picture goes round twice, so every face has corners of its own.
        T, V2, Q2, U2, S2 = [], [], [], [], []
        m = sides + 1
        for i in range(len(rows) - 1):
            for k in range(sides):
                a0 = (k / sides * 2) % 1
                a1 = a0 + 2 / sides
                base = len(V2)
                for (r_, k_, a_) in ((i, k, a0), (i, k + 1, a1), (i + 1, k + 1, a1), (i + 1, k, a0)):
                    V2.append(V[r_ * m + k_]), Q2.append(Q[r_ * m + k_]), S2.append(S[r_ * m + k_]), U2.append(self.uv(strip, a_, rows[r_][2]))
                T += [[base, base + 1, base + 3], [base + 1, base + 2, base + 3]]
        self.add(V2, T, Q2, U2, shade=S2, mask=1., both=both, sway=sway)

    def tail(self, C, a, length, radius, strips=("tuft1", "tuft3", "tuft0"), count=6, segs=4, both=True, sway=(0., 0.), shade=1.06, spread=1.5, end=.22, curl=.010, wide=2.0):
        """What is left loose under a ring: a flame of hair, fullest a third of the way down, its ends curling apart. a: where along C
        it begins (0 to 1)."""
        s = self.s
        N = self.facing(C)
        i = a * (len(C) - 1)
        g = np.linspace(0, 1, 16)
        lean = lambda M: np.stack([np.interp(i + g * (len(C) - 1 - i), range(len(C)), M[:, k]) for k in range(3)], 1)
        P, M = lean(C), unit(lean(N))
        D = unit(np.gradient(P, axis=0))
        B = unit(np.cross(D, M))
        full = np.interp(g, [0, .10, .36, .72, 1.], [.60, .95, spread, spread * .62, end]) * radius * s
        for k in sorted(range(count), key=lambda k: np.cos(2 * np.pi * k / count)):
            w = 2 * np.pi * k / count
            o = B * np.sin(w) + M * np.cos(w) * .75
            cut = 1. if k == 0 else .80 + .13 * np.cos(w * 2 + .8)
            hook = curl * s * (np.sin(2 * np.pi * (g * .9 + k * .37)) * .55 * np.clip(g * 2, 0, 1) + (1 if np.sin(w + .2) >= 0 else -1) * g ** 3)
            Q = P + o * full[:, None] * .60 + B * hook[:, None]
            j = np.linspace(0, 15 * cut, segs + 1)
            take = lambda m: np.stack([np.interp(j, range(16), m[:, z]) for z in range(3)], 1)
            c = take(Q)
            c[:, 2] = np.minimum(c[:, 2], self.c.front(c[:, 0], c[:, 1]) - .003 * s)
            self.ribbon(c, unit(take(unit(o + M * .35))), radius * s * wide, strips[k % len(strips)], bulge=.20, both=both, shade=shade * (.72 + .28 * np.clip(np.cos(w) + .3, 0, 1)), flip=k % 2 == 0, sink=0., taper=([0, .3, 1], [.72, 1., 1.]))
            v = np.repeat(sway[0] + (sway[1] - sway[0]) * j / 15, 3)
            for p in self.parts[-1 - both:]:
                p[7][:] = v

    def swell(self, C, u, v, radius, both=False, count=7, sway=(0., 0.), shade=1.05, strips=("leaf0", "leaf1", "leaf2", "leaf3")):
        """Loose hair between two rings: drawn in at both and round between. u and v: where along C the rings are (0 to 1)."""
        s = self.s
        N = self.facing(C)
        g = np.linspace(0, 1, 6)
        i = (u + (v - u) * g) * (len(C) - 1)
        look = lambda M: np.stack([np.interp(i, range(len(C)), M[:, k]) for k in range(3)], 1)
        P, M = look(C), unit(look(N))
        B = unit(np.cross(unit(np.gradient(P, axis=0)), M))
        full = radius * s * np.interp(g, [0, .22, .5, .78, 1], [.66, 1.02, 1.16, 1.02, .66])
        for k in sorted(range(count), key=lambda k: np.cos(2 * np.pi * k / count)):
            w = 2 * np.pi * k / count
            o = B * np.sin(w) + M * np.cos(w) * .80
            c = P + o * full[:, None] * .84
            c[:, 2] = np.minimum(c[:, 2], self.c.front(c[:, 0], c[:, 1]) - .002 * s)
            self.ribbon(c, unit(o), 2 * np.pi * radius * s / count * 1.35, strips[k % len(strips)], bulge=.18, both=both, shade=shade * (.74 + .26 * np.clip(np.cos(w) + .3, 0, 1)), flip=k % 2 == 0, sink=0., taper=(g, full / full.max()))
            q = np.repeat(sway[0] + (sway[1] - sway[0]) * g, 3)
            for p in self.parts[-1 - both:]:
                p[7][:] = q

    # ---- finishing
    soften = .42

    def finish(self, path, hang=(.030, .150), hood=True, lean=.0, dark=.60):
        """Shade it, weigh it, carry it to the faces and write it. hang: how far below the chin it goes over from the head to the chest."""
        from mathutils import Vector
        from mathutils.bvhtree import BVHTree
        c, s = self.c, self.s
        at, T = 0, []
        for p in self.parts:
            T.append(p[1] + at)
            at += len(p[0])
        T = np.vstack(T)
        V, N, U, S, F, M, Y, lie, bare = (np.concatenate([p[k] for p in self.parts]) for k in (0, 2, 3, 4, 5, 6, 7, 8, 9))
        # Wind every triangle to face the way its corners do.
        g = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
        ok = np.linalg.norm(g, axis=1) > 1e-10
        T, g = T[ok], g[ok]
        back = (g * N[T].sum(1)).sum(1) < 0
        T[back] = T[back][:, ::-1]
        # A beard takes light as one round thing, and only a little as so many tufts.
        mid = np.array([c.mid, 0, c.chin[2] + .055 * s])
        whole = V - np.stack([np.full(len(V), mid[0]), np.minimum(V[:, 1] + .010, c.chin[1] + .02), np.where(V[:, 1] < c.chin[1] - .05 * s, V[:, 2] + .07 * s, mid[2])], 1)
        soft = np.where(M > .5, .1, self.soften)[:, None]
        N = unit(N * (1 - soft) + unit(whole) * soft)
        # Light goes through hair: what faces the ground is not black for it.
        down = (M < .5) & (N[:, 1] < -.22)
        N[down, 1] = -.22
        N = unit(N)
        tree = BVHTree.FromPolygons(V.tolist(), T.tolist())
        rng = np.random.default_rng(9)
        D = rng.normal(size=(44, 3))
        D = unit(D)
        O = unit(N + unit(whole) * .5)
        lit = np.zeros(len(V))
        for i in range(len(V)):
            o, hit, tot = V[i] + O[i] * .0022 * s, 0., 0.
            for d in D:
                w = d @ O[i]
                if w < .08:
                    continue
                w *= 1 + .5 * d[1]
                tot += w
                q = tree.ray_cast(Vector(o), Vector(d), .045 * s)
                if q[0] is not None:
                    hit += w * (1 - q[3] / (.045 * s) * .6)
                else:
                    q = c.tree.ray_cast(Vector(o), Vector(d), .06 * s)
                    if q[0] is not None:
                        hit += w * .5
            lit[i] = 1 - hit / max(tot, 1e-6)
        lit = 1 - dark * (1 - np.clip(lit * 1.22, 0, 1)) ** 1.05
        lit = lit + (1 - lit) * bare
        low = step(.0, .30, (c.chin[1] - V[:, 1]) / s)
        S = S * np.where(M > .5, .62 + .38 * lit, lit * (1.02 + .15 * np.clip(N[:, 1], -1, 1)) * (1 - .10 * low))
        W, k = self.weigh(V, hang)
        faces = [self.carried(V, f, np.where(np.isnan(lie), 1 - k, lie)) for f in c.faces]
        tuck = self.tucked(V) if hood else np.zeros_like(V)
        col = np.stack([np.clip(S / 1.5, 0, 1), F, M, np.clip(Y, 0, 1)], 1)
        nod = {"Nod": self.nodded(V, W)} if (k > 0).any() else {}
        shapes = {"HoodTuck": tuck, **nod, **{"Face%d" % f: d for f, d in zip(c.faces, faces)}}
        write(c, V, T, N, U, W, col, shapes, path)
        return dict(tris=len(T), verts=len(V), kb=path.stat().st_size / 1024, low=(c.chin[1] - V[:, 1].min()), wide=np.ptp(V[:, 0]))

    def weigh(self, V, hang):
        """On the head above, and below on whatever it lies on."""
        c, s = self.c, self.s
        names = c.cloth["names"]
        W = np.zeros((len(V), len(names)))
        W[:, names.index("Head")] = 1
        k = step(hang[0] * s, hang[1] * s, c.chin[1] - V[:, 1])
        p, w = c.cloth["p"], c.cloth["w"]
        # Only what is his chest: a plait that took hold of the cloak would be pulled apart by it.
        keep = np.array([n.startswith(("Chest", "Hips", "Spine", "Waist", "Belly")) for n in names])
        use = np.unique(c.cloth["t"])
        use = use[(w[use][:, keep].sum(1) > .6) & (p[use, 2] < c.chin[2] + .10 * s)]
        kd = cKDTree(p[use])
        d, j = kd.query(V[k > 0], k=16)
        g = 1 / (d + .02) ** 2
        f = (w[use[j]] * (g / g.sum(1, keepdims=True))[..., None]).sum(1) * keep
        f /= np.maximum(f.sum(1, keepdims=True), 1e-9)
        W[k > 0] = W[k > 0] * (1 - k[k > 0])[:, None] + f * k[k > 0][:, None]
        return W, k

    def carried(self, V, face, much):
        """How far each point goes to sit on one of the faces as it sits on the mean man."""
        from mathutils import Vector
        from mathutils.bvhtree import BVHTree
        c, s = self.c, self.s
        d, j = self.skin_tree.query(V, k=60)
        # A later face may have neck at the picture's edge where the first five have jaw: such places don't lead.
        w = np.exp(-((d - d[:, :1]) / (.008 * s)) ** 2) * np.maximum(self.near[face - 1][j], 1e-9)
        move = (self.moves[face - 1][j] * (w / w.sum(1, keepdims=True))[..., None]).sum(1) * np.asarray(much)[:, None]
        # Nothing that lay outside the skin may sink into it.
        p, t = c.heads[face - 1]
        tree = BVHTree.FromPolygons(p.tolist(), t.tolist())
        if not hasattr(self, "_gap"):
            q = V - self.skin[j[:, 0]]
            self._gap = (q * self.skin_n[j[:, 0]]).sum(1), d[:, 0]
        gap, far = self._gap
        out = V + move
        for i in np.where((far < .030 * s) & (gap > -.0005))[0]:
            hit = tree.find_nearest(Vector(out[i]))
            n = np.array(hit[1])
            now = (out[i] - np.array(hit[0])) @ n
            want = min(gap[i], .0035 * s) * .85 + .0003
            if abs(now) < .03 * s and now < want:
                out[i] += n * (want - now)
        return out - V

    NOD = .42          # as far as a head is ever bent (game/voyage/manners.gd)

    def nodded(self, V, W):
        """When the head bends down over the chest, a beard that hangs on both would be pressed into it. How far each point comes forward
        to lie on the chest again, with the head bent by NOD. The game takes as much of it as the head is bent."""
        c, s = self.c, self.s
        names = c.cloth["names"]
        w = W[:, names.index("Head")][:, None]
        o = np.linalg.inv(c.cloth["bind"].reshape(-1, 4, 4)[names.index("Head")].T)[:3, 3]
        a = -self.NOD
        R = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
        bent = w * ((V - o) @ R.T + o) + (1 - w) * V
        was = c.front(V[:, 0], V[:, 1]) - V[:, 2]          # how far clear of the chest it lies
        now = c.front(bent[:, 0], bent[:, 1]) - bent[:, 2]
        want = np.clip(was, -.004 * s, .022 * s) + .004 * s
        push = np.where(V[:, 1] < c.chin[1] - .012 * s, np.clip(want - now, 0, .09 * s), 0)
        # Neighbours together, so that no tuft is torn.
        d, j = cKDTree(V).query(V, k=24)
        g = np.exp(-(d / (.014 * s)) ** 2)
        for _ in range(2):
            push = np.maximum((push[j] * g).sum(1) / g.sum(1), push * .8)
        return np.stack([np.zeros(len(V)), np.zeros(len(V)), -push], 1)

    def tucked(self, V):
        """Under a raised hood the sides draw in, so that it closes over them."""
        c, s = self.c, self.s
        x = V[:, 0] - c.mid
        side = step(.052 * s, .085 * s, np.abs(x)) * step(-.030 * s, .02 * s, V[:, 1] - c.chin[1] + .05 * s)
        out = np.zeros_like(V)
        out[:, 0] = -np.sign(x) * side * (np.abs(x) - .052 * s).clip(0) * .55
        return out


def write(c, V, T, N, U, W, col, shapes, path):
    """glTF: one mesh on the figure's own bones, vertex colour for the shader, and a shape for the hood and each face."""
    names, bind = c.cloth["names"], c.cloth["bind"].reshape(-1, 4, 4)
    order = np.argsort(-W, 1)[:, :4]
    w = np.take_along_axis(W, order, 1)
    w = np.where(w < .01, 0, w)
    w /= w.sum(1, keepdims=True)
    w8 = np.round(w * 255).astype(int)
    w8[:, 0] += 255 - w8.sum(1)
    used = np.unique(order[w8 > 0])
    back = np.zeros(W.shape[1], int)
    back[used] = np.arange(len(used))
    jj = back[order]
    jj[w8 == 0] = 0
    out, views, accs = bytearray(), [], []

    def add(arr, kind, comp, target=None, norm=False, bounds=False):
        while len(out) % 4:
            out.append(0)
        views.append({"buffer": 0, "byteOffset": len(out), "byteLength": arr.nbytes, **({"target": target} if target else {})})
        out.extend(arr.tobytes())
        accs.append({"bufferView": len(views) - 1, "componentType": comp, "count": len(arr), "type": kind, **({"normalized": True} if norm else {}),
                     **({"min": [float(x) for x in arr.min(0)], "max": [float(x) for x in arr.max(0)]} if bounds else {})})
        return len(accs) - 1
    vec = lambda a, **k: add(a.astype("<f4"), "VEC3", 5126, 34962, **k)
    at = {"POSITION": vec(V, bounds=True), "NORMAL": vec(N), "TEXCOORD_0": add(U.astype("<f4"), "VEC2", 5126, 34962), "COLOR_0": add(np.round(np.clip(col, 0, 1) * 255).astype("u1"), "VEC4", 5121, 34962, norm=True),
          "JOINTS_0": add(jj.astype("u1"), "VEC4", 5121, 34962), "WEIGHTS_0": add(w8.astype("u1"), "VEC4", 5121, 34962, norm=True)}
    prim = {"attributes": at, "indices": add(T.reshape(-1).astype("<u2"), "SCALAR", 5123, 34963), "targets": [{"POSITION": vec(d, bounds=True)} for d in shapes.values()]}
    joints = [{"name": names[i], "matrix": [float(x) for x in np.linalg.inv(bind[i].T).T.reshape(-1)]} for i in used]
    n = len(joints)
    doc = {"asset": {"version": "2.0", "generator": "tools/looks/beard_groom.py"}, "scene": 0, "scenes": [{"nodes": [n, n + 1]}],
           "nodes": joints + [{"name": "Traveler", "children": list(range(n))}, {"name": "Beard", "mesh": 0, "skin": 0}],
           "meshes": [{"name": "Beard", "primitives": [prim], "extras": {"targetNames": list(shapes)}, "weights": [0] * len(shapes)}],
           "skins": [{"joints": list(range(n)), "inverseBindMatrices": add(bind[used].astype("<f4").reshape(-1, 16), "MAT4", 5126)}], "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": 0}]}
    while len(out) % 4:
        out.append(0)
    doc["buffers"][0]["byteLength"] = len(out)
    j = json.dumps(doc, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    path.parent.mkdir(exist_ok=True)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(out)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(out), b"BIN\0") + bytes(out))
