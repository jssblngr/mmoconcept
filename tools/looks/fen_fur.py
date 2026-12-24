"""The coat that grows on every new Fen head (24 December): which way each hair lies, how long it is, and all of them drawn.

    python3 tools/looks/fen_fur.py             # after fen_layout.py; writes groom.npz in FEN_CACHE, about 20 seconds

About a quarter of a million hairs, each a tapering stroke that follows the lie of the coat: away from the nose, up the
bridge and brow, back along the cheek, down the neck, up the ears. Hairs lean together into locks with a pointed end,
and those nearer the nose lie over those behind them. Kept for every dot of the picture: how bright the hair is beside
its neighbours, how high it lies, and where the hair on top is rooted, so that a coat pattern can end in hairs too.
"""
import sys

import numba
import numpy as np
from scipy.spatial import cKDTree

import fen_form as A
import fen_layout as L
from face_field import _raster, noise, step

SIZE = 2048

# Which way hair lies, on the left half: where, and the way it points.
LIE = np.array([
    # bridge, forehead, crown, back of the head and nape
    (0, -3.0, 5.3, 0, .6, -.8), (0, -1.5, 3.9, 0, .72, -.7), (0, .5, 2.0, 0, .75, -.65), (0, 2.5, .7, 0, .85, -.5), (0, 4.6, -.7, 0, .65, -.75),
    (0, 6.6, -4, 0, .3, -.95), (0, 7.3, -8, 0, -.1, -1), (0, 5.5, -12.5, 0, -.8, -.6), (0, 0, -14.8, 0, -1, -.1), (0, -6, -14.8, 0, -1, 0), (0, -12, -13.8, 0, -1, 0), (0, -19, -14, 0, -1, 0),
    # beside the bridge and round the eye
    (1.6, -2.9, 3.6, .55, .45, -.7), (1.8, -1.4, 2.0, .45, .55, -.7), (1.6, .8, 1.6, .15, .85, -.5), (2.1, 1.7, 1.2, .25, .9, -.35), (3.4, 1.5, .5, .4, .8, -.45), (4.9, 1.5, -.6, .5, .55, -.65),
    (6.0, .7, -2.0, .4, .25, -.88), (2.6, -1.5, 1.2, .7, -.10, -.7), (3.7, -1.6, .6, .75, -.12, -.65), (5.0, -1.1, -.4, .62, .0, -.78), (6.2, -.5, -2.2, .4, .05, -.9),
    # forehead's side, temple, before and behind the ear
    (2.4, 4.4, -.8, .12, .75, -.65), (4.6, 4.2, -2.2, .2, .62, -.75), (4.2, 6.0, -4.5, .15, .45, -.88), (6.6, 2.6, -4.2, .15, .3, -.93), (7.4, 1.2, -7.5, .1, -.05, -1),
    (6.8, -.5, -11.5, .0, -.65, -.75), (4.6, 2.5, -13.0, .1, -.85, -.5), (3.0, 5.6, -11.0, .15, -.45, -.88),
    # cheek and jaw
    (3.4, -3.2, 1.9, .72, -.05, -.7), (5.2, -3.1, -.6, .55, -.18, -.82), (7.0, -2.4, -3.2, .3, -.22, -.93), (7.9, -2.0, -6.5, .0, -.35, -.93), (6.8, -4.8, -4.5, .12, -.55, -.82), (6.6, -4.5, -8.5, -.1, -.75, -.66),
    (5.0, -7.0, -3.5, .1, -.7, -.72), (4.6, -7.4, -7.0, -.05, -.88, -.45),
    # whisker pads, lips and chin
    (.6, -5.3, 4.8, .8, -.45, -.4), (1.6, -4.6, 4.3, .8, .02, -.6), (1.8, -5.6, 4.3, .82, -.22, -.55), (3.2, -5.0, 2.7, .68, -.08, -.74), (3.6, -6.0, 1.6, .6, -.2, -.78),
    (0, -7.2, 4.5, 0, -1, -.1), (0, -8.6, 4.1, 0, -.9, -.5), (1.6, -7.6, 3.9, .5, -.75, -.45), (2.8, -7.4, 2.0, .45, -.45, -.78), (4.2, -6.7, -.5, .3, -.45, -.85), (0, -9.7, 1.8, 0, -.25, -1), (2.0, -9.2, -.5, .15, -.35, -.93), (0, -9.2, -3.0, 0, -.5, -.85),
    # neck
    (0, -11, -4.4, 0, -1, 0), (0, -18, -4.4, 0, -1, .1), (4.0, -12, -6.5, .02, -1, -.05), (5.0, -14, -9, 0, -1, 0), (4.2, -12, -12, 0, -1, 0)], float)

# How long: where, centimetres.
LONG = np.array([
    (0, -3, 5.3, .22), (0, -1, 3.4, .34), (0, 2, 1, .50), (0, 5, -1, .72), (0, 7.3, -7, .90), (0, 3, -14, 1.3), (0, -6, -14.8, 1.7), (0, -14, -13.8, 1.8),
    (1.8, -2, 2.4, .32), (2.5, -1.6, 1.3, .30), (3.6, 1.2, .5, .32), (3.6, -1.6, .6, .36), (5.6, .5, -1.4, .48), (4, 4.5, -1.8, .72), (6.8, 2, -4.5, .85),
    (.8, -5.2, 4.8, .26), (1.8, -5.2, 4.2, .42), (3.2, -5, 2.6, .60), (5, -3, -.3, .80), (7.2, -2.4, -3.4, 1.15), (7.8, -2.6, -7, 1.7), (6.6, -5, -5, 1.6), (5, -7.2, -5, 1.6),
    (0, -7, 4.4, .34), (0, -8.8, 4, .75), (2, -8, 3.4, .75), (0, -9.6, 1, 1.0), (3.5, -8, -1, 1.1), (0, -11, -4.3, 1.5), (4, -13, -6, 1.7), (6.5, 0, -11, 1.4)], float)


class Dots:
    """Every painted dot of the picture: which fine triangle it is on, and where on it."""
    def __init__(self, t, uv, size=SIZE):
        self.size = size
        u = uv.copy()
        u[..., 1] = 1 - u[..., 1]
        tri = np.full((size, size), -1, np.int32)
        a, b = np.zeros((size, size), np.float32), np.zeros((size, size), np.float32)
        _raster(u * size, size, tri, a, b)
        self.tri, self.hit = tri, tri >= 0
        self.y, self.x = np.nonzero(self.hit)
        self.v = t[tri[self.hit]]
        b1, c1 = a[self.hit], b[self.hit]
        self.w = np.stack([1 - b1 - c1, b1, c1], 1)

    def of(self, values):
        got = values[self.v]
        return (got * (self.w if got.ndim == 2 else self.w[..., None])).sum(1)

    def picture(self, values, fill=True):
        out = np.zeros((self.size, self.size) + values.shape[1:], np.float32)
        out[self.y, self.x] = values
        if fill:
            if not hasattr(self, "_near"):
                from scipy.ndimage import distance_transform_edt
                self._near = distance_transform_edt(~self.hit, return_distances=False, return_indices=True)
            out = out[self._near[0], self._near[1]]
        return out

    def take(self, picture):
        return picture[self.y, self.x]


def among(c, at, values, sharp=2.2):
    """What the listed places say, mixed by how near each is."""
    q = np.c_[np.abs(c[:, 0]), c[:, 1:]]
    d, i = cKDTree(at).query(q, k=6, workers=-1)
    w = 1 / (d ** 2 + .15) ** sharp
    return (values[i] * w[..., None]).sum(1) / w.sum(1)[:, None]


def ear_frame():
    """The left ear's own ways: across to its outer edge, and up to its tip."""
    a, b = A.EAR_IN, A.EAR_OUT
    w = (b - a) / np.linalg.norm(b - a)
    up = A.EAR_TIP - (a + b) / 2
    up = up - (up @ w) * w
    return w, up / np.linalg.norm(up)


def lie(c, n, label):
    """Which way the hair points at each place, along the surface."""
    side = np.where(c[:, 0] < 0, -1., 1.)
    d = among(c, LIE[:, :3], LIE[:, 3:])
    across, up = ear_frame()
    _, at, s, _ = A.sheet(c)
    tip = A.EAR_TIP - np.c_[np.abs(c[:, 0]), c[:, 1:]]
    tip /= np.linalg.norm(tip, axis=1)[:, None] + 1e-6
    inside = tip * .75 + across * (.75 * (1 - step(s, -.5, .9)) - .25 * step(s, .3, 1.))[:, None]        # combed over from the inner edge
    inside = inside + up * .35
    back = tip * .8 + up * .3 + across * (.30 * s)[:, None]
    leaf = np.where(np.isin(label, (1, 3))[:, None], inside, back)
    ear = np.isin(label, (1, 2, 3, 4))
    d = np.where(ear[:, None], leaf, d)
    # The skull's coat turns into the ear's at its root.
    root = np.zeros(len(c))
    if ear.any():
        root = ~ear * step(cKDTree(c[ear][::5]).query(c, distance_upper_bound=1.2, workers=-1)[0].clip(0, 1.2), .9, .05)
    d = d * (1 - .7 * root[:, None]) + back * (.7 * root)[:, None]
    d = d * np.c_[side, np.ones((len(c), 2))]
    d = d - (d * n).sum(1)[:, None] * n
    return d / np.maximum(np.linalg.norm(d, axis=1), 1e-9)[:, None]


def long(c, label):
    out = among(c, LONG[:, :3], LONG[:, 3:], 1.6)[:, 0]
    _, at, s, _ = A.sheet(c)
    inside = .75 + 1.5 * step(-s, -.2, .8) * step(at, .95, .5) - .3 * step(at, .6, 1)
    back = .55 + .35 * step(at, .35, 0)
    return np.where(np.isin(label, (1, 3)), inside, np.where(np.isin(label, (2, 4)), back, out))


def along(p, t):
    """How far each place is from the nose over the skin: hair nearer the nose lies on top."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import dijkstra
    e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]])
    far = np.linalg.norm(p[e[:, 0]] - p[e[:, 1]], axis=1)
    g = coo_matrix((far, e.T), (len(p),) * 2).tocsr()
    return dijkstra(g, directed=False, indices=int(np.linalg.norm(p - [0, -4, 5.6], axis=1).argmin()))


@numba.njit(cache=True)
def _draw(x, y, me_, home_, much, wide, px, flow, lift, lum, dark, wander, tilt, off, hold, bright, height, root, island, opaque):
    """Lays every hair down, in the order given. flow: which way to go in the picture for one centimetre along the lie."""
    size = bright.shape[0]
    for i in range(len(x)):
        fx, fy = x[i], y[i]
        me, home = me_[i], home_[i]
        n = 9
        ds = much[i] / n
        ca, sa = np.cos(tilt[i]), np.sin(tilt[i])
        lx, ly = fx, fy
        for k in range(1, n + 1):
            a, b = int(fy), int(fx)
            if a < 0 or b < 0 or a >= size or b >= size:
                break
            u, v = flow[a, b, 0], flow[a, b, 1]
            u, v = u * ca - v * sa, u * sa + v * ca
            t = k / n
            fx += u * ds
            fy += v * ds
            # Leaning to the middle of the lock.
            g = hold * (2 * k - 1) / (n * n)
            fx -= off[i, 0] * g
            fy -= off[i, 1] * g
            ca, sa = ca - sa * wander[i] / n, sa + ca * wander[i] / n
            w = max(wide[i] * px[i] * (1.05 - t ** 2.2), .35) * .5 + .25
            x0, x1, y0, y1 = min(lx, fx) - w - 1, max(lx, fx) + w + 1, min(ly, fy) - w - 1, max(ly, fy) + w + 1
            dx, dy = fx - lx, fy - ly
            dd = max(dx * dx + dy * dy, 1e-6)
            tone = lum[i] * (dark[i] + (1.10 - dark[i]) * min(t * 1.7, 1.))
            for a in range(max(int(y0), 0), min(int(y1) + 1, size)):
                for b in range(max(int(x0), 0), min(int(x1) + 1, size)):
                    if island[a, b] != me:
                        continue
                    qx, qy = b + .5 - lx, a + .5 - ly
                    s = (qx * dx + qy * dy) / dd
                    if (s < 0 and k > 1) or s > 1:
                        s = min(max(s, 0.), 1.)
                    r = np.sqrt((qx - s * dx) ** 2 + (qy - s * dy) ** 2)
                    c = min(max(w - r + .25, 0.), 1.) * opaque
                    if c <= 0:
                        continue
                    round_ = 1. - .16 * min(r / w, 1.) ** 2
                    bright[a, b] += (tone * round_ - bright[a, b]) * c
                    h = lift[i] * (.35 + .65 * np.sin(np.pi * min(t * .75 + .1, 1.))) * round_
                    height[a, b] += (h - height[a, b]) * c
                    if c > .45:
                        root[a, b] = home
            lx, ly = fx, fy


def over_seams(hair, go, c, lab, d, way_to, px):
    """Hair rooted near the edge of one patch goes on into the next: the same hair once more, rooted as far outside that
    patch as it is on the head."""
    more = [hair]
    for k in range(L.PARTS):
        there = np.nonzero(lab == k)[0]
        others = [j for j in range(L.PARTS) if j != k and {j, k} not in ({1, 2}, {3, 4})]
        mine = np.nonzero(np.isin(lab[go], others))[0]
        far, near = cKDTree(c[there]).query(c[go[mine]], distance_upper_bound=2.2, workers=-1)
        ok = far < np.minimum(hair["much"][mine] * 1.15, 2.2)
        i, j = mine[ok], there[near[ok]]
        step_ = way_to(j, c[go[i]] - c[j])
        long_ = np.linalg.norm(step_, axis=1)
        step_ *= np.minimum(1, 2.2 * px[j] / np.maximum(long_, 1e-6))[:, None]
        new = {key: v[i].copy() for key, v in hair.items()}
        new["off"] *= (px[j] / px[go[i]])[:, None]
        new.update(x=d.x[j] + .5 + step_[:, 0], y=d.y[j] + .5 + step_[:, 1], me=np.full(len(i), k + 1), px=px[j])
        more.append(new)
    return {key: np.concatenate([m[key] for m in more]) for key in hair}


def groom(seed=3):
    p, t, uv, label = L.load()
    d = Dots(t, uv)
    n = A.normals(p, t)
    c, nn, lab = d.of(p), d.of(n), label[d.tri[d.hit]]
    nn /= np.linalg.norm(nn, axis=1)[:, None]
    far = d.of(along(p, t))
    way = lie(c, nn, lab)
    # It wanders a little, as hair does.
    turn = np.radians(13) * noise(c, 1.7, 5, 2) + np.radians(7) * noise(c, .55, 6)
    way = way * np.cos(turn)[:, None] + np.cross(nn, way) * np.sin(turn)[:, None]
    # From the head to the picture: where one centimetre along the lie leads, in dots.
    a, b, e = (p[t[:, i]] for i in range(3))
    u = uv * d.size
    u[..., 1] = d.size - u[..., 1]
    e1, e2, u1, u2 = b - a, e - a, u[:, 1] - u[:, 0], u[:, 2] - u[:, 0]
    g11, g12, g22 = (e1 * e1).sum(1), (e1 * e2).sum(1), (e2 * e2).sum(1)
    det = np.maximum(g11 * g22 - g12 ** 2, 1e-12)
    tri = d.tri[d.hit]

    def way_to(i, v):
        """Where in the picture, from dot i, a step v along the skin leads."""
        j = tri[i]
        w1, w2 = (v * e1[j]).sum(1), (v * e2[j]).sum(1)
        k1, k2 = (g22[j] * w1 - g12[j] * w2) / det[j], (g11[j] * w2 - g12[j] * w1) / det[j]
        return k1[:, None] * u1[j] + k2[:, None] * u2[j]
    flow = way_to(np.arange(len(c)), way)
    # Dots a centimetre, evened out: a few triangles in the folds of lids and lips are badly squeezed.
    from scipy.ndimage import gaussian_filter
    F = d.picture(flow.astype(np.float32))
    ear = d.picture((lab > 0).astype(np.float32))
    calm = lambda q: np.dstack([gaussian_filter(q[..., i], 7) for i in (0, 1)])
    F = np.where(ear[..., None] > .5, calm(np.where(ear[..., None] > .5, F, 0)) / np.maximum(gaussian_filter(ear, 7), .05)[..., None],
                 calm(np.where(ear[..., None] > .5, 0, F)) / np.maximum(gaussian_filter(1 - ear, 7), .05)[..., None])
    size = np.linalg.norm(F, axis=2)
    F *= (np.clip(size, 4, 90) / np.maximum(size, 1e-6))[..., None]
    px = np.linalg.norm(d.take(F), axis=1)
    r = np.random.default_rng(seed)
    much = long(c, lab)
    bare = skin(c, lab)
    bright, height = np.full((d.size, d.size), .66, np.float32), np.zeros((d.size, d.size), np.float32)
    root = (np.arange(d.size ** 2).reshape(d.size, d.size)).astype(np.int64)
    island = np.where(d.hit, np.where(d.tri >= 0, label[d.tri], 0) + 1, 0).astype(np.int32)
    # Where hair from the patch before should lie over the roots, but its strokes end at the seam, no dark roots may show.
    y, x = (np.clip((np.c_[d.y, d.x] - .55 * much[:, None] * d.take(F)[:, ::-1]).astype(int), 0, d.size - 1)).T
    hem = (island[y, x] != island[d.y, d.x]) & (bare < .02) & np.isin(lab, (1, 3))
    hem = d.take(gaussian_filter(d.picture(hem.astype(np.float32), False), 5)) > .15
    area = 1 / px ** 2                                                   # square centimetres a dot stands for
    for layer, (cover, wide, short, dark, spread_, light, opaque) in enumerate([
            (3.0, .050, .85, .50, .10, .86, .9), (3.2, .036, 1.0, .58, .13, 1.0, .85), (.55, .030, 1.18, .80, .10, 1.17, .75)]):
        thick = wide * np.interp(much, [.2, .5, 1.0, 1.8], [.72, .9, 1.25, 1.6])
        chance = cover / (thick * much * short * .7) * area * (1 - bare)
        go = np.nonzero(r.random(len(c)) < chance)[0]
        # A lock: the hairs nearest one middle, leaning towards it.
        gap = np.interp(much, [.2, .5, 1.0, 1.8], [.16, .26, .42, .62])
        locks = r.permutation(len(c))[: int((area / (gap ** 2 * .8)).sum())]
        locks = locks[r.random(len(locks)) < 1.]
        # Drawn by how much skin a dot stands for, or the face would get them all.
        pick = r.choice(len(c), len(locks), replace=False, p=area / gap ** 2 / (area / gap ** 2).sum())
        tree = cKDTree(np.c_[c[pick] * 1., lab[pick] * 50.])
        near, which = tree.query(np.c_[c[go], lab[go] * 50.], workers=-1)
        off = np.c_[d.x[go] - d.x[pick[which]], d.y[go] - d.y[pick[which]]].astype(float)
        lim = 1.2 * gap[go] * px[go]
        size = np.linalg.norm(off, axis=1)
        off *= np.minimum(1, lim / np.maximum(size, 1e-6))[:, None]
        edge = np.clip(near / gap[go] / .6, 0, 1)
        shade = 1 + .11 * r.standard_normal(len(pick))
        lum = light * shade[which] * (1 - .16 * edge ** 2) * (1 + spread_ * r.standard_normal(len(go)))
        lum *= 1 + .07 * noise(c[go], 1.1, 8, 2)
        hair = dict(x=d.x[go] + r.random(len(go)), y=d.y[go] + r.random(len(go)), me=lab[go] + 1, home=d.y[go] * d.size + d.x[go], much=much[go] * short * r.uniform(.75, 1.2, len(go)),
                    wide=thick[go] * r.uniform(.8, 1.25, len(go)), px=px[go], lift=np.sqrt(much[go]) * (1 - .35 * edge), lum=np.clip(lum, .45, 1.6), dark=np.where(hem[go], .92, dark),
                    wander=r.normal(0, .35, len(go)), tilt=r.normal(0, .12, len(go)), off=off, order=-(far[go] + .25 * r.random(len(go)) * much[go]))
        hair = over_seams(hair, go, c, lab, d, way_to, px)
        i = np.argsort(hair["order"])
        h = {k_: v[i] for k_, v in hair.items()}
        _draw(h["x"], h["y"], h["me"].astype(np.int32), h["home"].astype(np.int64), h["much"], h["wide"], h["px"], F.astype(np.float64), h["lift"], h["lum"], h["dark"], h["wander"], h["tilt"], h["off"], .62, bright, height, root, island, opaque)
        print("layer %d: %d hairs in %d locks" % (layer, len(go), len(pick)))
    d.picture(px.astype(np.float32))
    bright, height = bright[d._near[0], d._near[1]], height[d._near[0], d._near[1]]          # nothing dark may bleed in over an edge
    np.savez(A.CACHE / "groom.npz", bright=bright, height=height, root=root.astype(np.int32), flow=F.astype(np.float32), px=d.picture(px.astype(np.float32)))
    return bright


def skin(c, label):
    """Where no hair grows: nose leather, lids, lips."""
    return np.maximum(leather(c), np.maximum(rim(c)[0], lip(c)))


def leather(c, start=-.05, full=.05):
    """1 on the bare leather of the nose, rising from `start` to `full` centimetres within its edge."""
    from fen_form import LEATHER
    q = np.array(LEATHER)
    ang = lambda x, y: np.arctan2(y + 4.35, x)
    a, r = ang(q[:, 0], q[:, 1]), np.hypot(q[:, 0], q[:, 1] + 4.35)
    i = np.argsort(a)
    x, y = np.abs(c[:, 0]), c[:, 1]
    edge = np.interp(ang(x, y), a[i], r[i])
    d = edge - np.hypot(x, y + 4.35)
    return step(d, start, full) * (c[:, 2] > 3.0)


def rim(c):
    """The bare rim of the lids (1 on it), and how far outside the opening each place is, in centimetres; less than 0
    is within."""
    x, y = np.abs(c[:, 0]), c[:, 1]
    up, low = np.interp(x, A.SLIT_X, A.SLIT_UP), np.interp(x, A.SLIT_X, A.SLIT_LOW)
    past = np.maximum(A.SLIT_X[0] - x, x - A.SLIT_X[-1])
    far = np.where(past > 0, np.hypot(np.maximum(past, 0), np.maximum(np.maximum(y - up, low - y), 0)), np.maximum(y - up, low - y) * .9)
    far = np.where(c[:, 2] > -3.2, far, 9.)
    return step(far, .16, .06), far


def lip(c):
    x, y = np.abs(c[:, 0]), c[:, 1]
    q = np.array([m[:2] for m in A.MOUTH])
    line = np.interp(x, q[:, 0], q[:, 1])
    low = .10 + .16 * step(x, 1.6, .2)
    d = np.where(y > line, (y - line) / .09, (line - y) / low)
    return step(d, 1.4, .8) * step(x, 3.3, 2.7) * (c[:, 2] > .5)


if __name__ == "__main__":
    groom()
