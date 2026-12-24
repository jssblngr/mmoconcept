"""Builds a clean bald head. Called by hair_head.py, which explains the maps."""
import json, struct
from types import SimpleNamespace
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage, sparse
from scipy.interpolate import LinearNDInterpolator, NearestNDInterpolator
from scipy.optimize import least_squares
from scipy.sparse.linalg import spsolve
from scipy.spatial import Delaunay, cKDTree

from hair_head import *

HERE = Path(__file__).resolve().parent
SIDE = 1024
REACH = .335      # rho at the rim of the scalp picture
EAR_AT = np.array([88.0, .172])      # where MakeHuman's ear sits on its own map


class Plain(Head):
    """MakeHuman's skull on the same kind of map, without its ears."""
    def __init__(self):
        z = np.load(HERE / "hair_skull.npz")
        self.C = np.zeros(3); self.lean = .25; self.spec = {}
        self.S, self.ST = z["skull"].astype(float), z["skull_tris"]
        self.E, self.ET = z["ear"].astype(float), z["ear_tris"]
        cache = Path("/tmp") / "hair_plain.npy"
        if cache.exists(): self.R = np.load(cache)
        else: self.R = self.scan(self.S, self.ST); np.save(cache, self.R)
        AZ, RHO = self.grid()
        off = np.zeros((NR, NA), bool)
        for side in (-1, 1):
            off |= ((AZ - side * 97) / 30) ** 2 + ((RHO - .172) / .050) ** 2 < 1
        self.R = fill(np.where(np.isnan(self.R), .06, self.R), ~off & ~np.isnan(self.R), 0)


def lap(n, m):
    """Second differences on a map that closes round the head."""
    i = np.arange(n * m).reshape(n, m)
    rows, cols, vals = [], [], []
    for di, dj in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        j = np.roll(i, -dj, 1) if dj else i[np.clip(np.arange(n) + di, 0, n - 1)]
        rows += [i.ravel(), i.ravel()]; cols += [i.ravel(), j.ravel()]
        vals += [np.full(n * m, 1.), np.full(n * m, -1.)]
    return sparse.csr_matrix((np.concatenate(vals), (np.concatenate(rows), np.concatenate(cols))), (n * m, n * m))


def fill(value, known, pull=0., smooth=True, coarse=2):
    """Carry known map values over the unknown part without a crease."""
    v = np.asarray(value, float); k = known
    c = coarse
    V = v.reshape(NR // c, c, NA // c, c, *v.shape[2:]); K = k.reshape(NR // c, c, NA // c, c)
    w = K.sum((1, 3)); extra = v.ndim - 2
    KK = K.reshape(K.shape + (1,) * extra)
    small = np.where(KK, V, 0).sum((1, 3)) / np.maximum(w, 1).reshape(w.shape + (1,) * extra)
    n, m = w.shape; L = lap(n, m)
    A = (L.T @ L if smooth else L)
    known_s = (w >= c * c / 2).ravel()
    D = sparse.diags(np.where(known_s, 1e3, pull))
    B = small.reshape(n * m, -1) * np.where(known_s, 1e3, 0)[:, None]
    X = spsolve((A + D).tocsc(), B).reshape(small.shape)
    big = ndimage.zoom(np.concatenate([X[:, -4:], X, X[:, :4]], 1), (c, c) + (1,) * extra, order=1, grid_mode=True, mode="nearest")[:, 4 * c:-4 * c]
    out = np.where(k.reshape(k.shape + (1,) * extra), v, big)
    return out


def sample(M, az, rho):
    """A map's value at flat points, closing round the back."""
    az, rho = np.broadcast_arrays(np.asarray(az, float), np.asarray(rho, float))
    if az.ndim == 0:
        return sample(M, az[None], rho[None])[0]
    j = (az + 180) / 360 * NA - .5; i = rho / DEEP * NR - .5
    pad = np.concatenate([M[:, -3:], M, M[:, :3]], 1)
    ij = [np.clip(i, 0, NR - 1), np.mod(j + .5, NA) - .5 + 3]
    if M.ndim == 2:
        return ndimage.map_coordinates(pad, ij, order=1)
    return np.stack([ndimage.map_coordinates(pad[..., c], ij, order=1) for c in range(M.shape[2])], -1)


def skull(h, R, strip, hairy, plain):
    """MakeHuman's skull stretched to meet the painted skin and stay under the hair."""
    AZ, RHO = h.grid()
    see = np.zeros_like(strip); see[::6, ::9] = True
    a = strip & np.isin(np.arange(NR * NA).reshape(NR, NA) % 5, 0); b = hairy & see & (RHO < .2)
    V = plain.solid(AZ, RHO, plain.R)[::8, ::12].reshape(-1, 3)

    def shaped(p):
        q = V * p[:3] + h.C + [p[5], p[3], p[4]]
        az, rho, r = h.flat(q)
        pts = np.stack([np.concatenate([az - 360, az, az + 360]) / 57.3 * .08, np.tile(rho, 3)], 1)
        return LinearNDInterpolator(pts, np.tile(r, 3))

    def miss(p):
        f = shaped(p)
        d1 = np.nan_to_num(f(AZ[a] / 57.3 * .08, RHO[a]) - R[a]) / .004 / np.sqrt(a.sum())
        gap = f(AZ[b] / 57.3 * .08, RHO[b]) - (R[b] - .007)
        d2 = np.maximum(np.nan_to_num(gap), 0) / .003 / np.sqrt(b.sum())
        s = 1.
        d3 = np.array([(p[0] - s) / .03, (p[1] - s) / .04, (p[2] - s) / .05, p[3] / .010, p[4] / .010, p[5] / .006]) * .7
        return np.concatenate([d1, d2, d3])
    s = 1.
    fit = least_squares(miss, [s, s, s, 0, 0, 0], diff_step=.01, max_nfev=6)
    print("   skull fit", fit.x.round(3), "cost %.2f" % fit.cost)
    f = shaped(fit.x)
    prior = f(AZ / 57.3 * .08, RHO)
    return np.where(np.isnan(prior), ndimage.generic_filter(np.nan_to_num(prior), np.max, 9), prior)


def outline(h, az, rho):
    """How far inside the painted part that stays a point is (negative: replaced)."""
    if "fin" in h.spec:                  # a crest standing on the middle line, brow to nape
        p = disc(az, rho); line = np.array(h.spec["mid"], float); off = np.abs(p[..., 0] - np.interp(p[..., 1], line[:, 0], line[:, 1])) - h.spec["fin"]
        return np.maximum(off, np.maximum(line[0, 0] - p[..., 1], p[..., 1] - line[-1, 0]))
    d = kept(h, az, rho)
    return np.maximum(d, h.inside("own", az, rho)) if "own" in h.spec else d


def kept(h, az, rho):
    """The same without an elf's own ears. Dabs of painted hair on a jaw or a neck come out as well."""
    d = -h.inside("take", az, rho) if "take" in h.spec else h.inside("keep", az, rho)
    return np.minimum(d, -h.inside("dabs", az, rho)) if "dabs" in h.spec else d


def roots(h, az, rho):
    """Where hair grows, 0 to 1: the skin is a little darker there."""
    def ring_(name):
        q = np.array(h.spec[name], float); a = np.concatenate([q[:, 0] - 360, q[:, 0], q[:, 0] + 360]); o = np.argsort(a); return np.interp(np.mod(az + 180, 360) - 180, a[o], np.tile(q[:, 1], 3)[o])
    if "line" not in h.spec: return np.zeros(np.shape(az))
    out = step(.0035, -.007, rho - ring_("line"))
    if "crown" in h.spec: out = out * step(-.002, .010, rho - ring_("crown")) * step(44, 50, np.abs(np.mod(az + 180, 360) - 180))
    return out


# What hangs from the painted hair over the clothes: a box on the figure (metres), how wide a
# thing standing off the cloth may be to count (degrees), and what its colour is like.
warm = lambda r, g, b: (r > .30) & (g > .24) & (b > .19)
SHED = {
    "human_f": [((-.10, 1.34, .045), (.13, 1.64, .30), 0, lambda r, g, b: r < 0)],
    "elf_m": [((-.045, 1.20, .05), (.055, 1.66, .30), 0, warm)],
    "elf_f": [((-.09, 1.14, .04), (.11, 1.62, .30), 45, lambda r, g, b: (b > .20)), ((-.09, 1.14, .04), (.11, 1.62, .30), 0, lambda r, g, b: (b > .33) & (r - b < .26))],
    "dwarf_f": [((-.10, 1.07, .06), (.17, 1.25, .30), 75, None), ((-.10, 1.11, .035), (.15, 1.25, .30), 0, lambda r, g, b: (r > .27) & (r - b > .15) & (r < .62))],
    "halfling_m": [((-.08, .885, .06), (.12, .97, .25), 0, lambda r, g, b: r < .50), ((-.15, .87, .0), (.17, .985, .25), 0, lambda r, g, b: r < .40)],
    "halfling_f": [((-.09, .74, .045), (.17, .95, .25), 60, None), ((-.06, .76, .055), (.14, .93, .25), 0, lambda r, g, b: (r > g * 1.32))],
    "zo_f": [((-.14, 1.0, .03), (.14, 1.95, .40), 0, lambda r, g, b: (r < .235) & (r - b < .075)), ((-.13, 1.20, .03), (.13, 1.90, .40), 50, lambda r, g, b: r - b < .09),
             ((-.25, 1.25, -.35), (.25, 1.92, .02), 0, lambda r, g, b: (r < .235) & (r - b < .075))],
}


# Tails and plaits traced down the figure: places along the middle of each (metres) and how thick
# it is there. Everything inside comes away, but for what the last rule keeps.
skin_ = lambda r, g, b: (r - b > .20) & (r > .36) & (g > r * .50) & (g < r * .76)
TRACED = {
    "human_f": [([(.020, 1.68, .080), (.022, 1.64, .105), (.022, 1.60, .125), (.018, 1.56, .142), (.015, 1.52, .142), (.015, 1.485, .140)], (.055, .064, .068, .068, .066, .050), None),
                ([(.040, 1.68, .110), (.065, 1.63, .130), (.080, 1.58, .150), (.088, 1.54, .160)], (.030, .032, .034, .030), None), ([(-.020, 1.68, .100), (-.045, 1.62, .130), (-.055, 1.58, .150)], (.03, .03, .025), None)],
    "elf_f": [([(.003, 1.67, .075), (.016, 1.62, .060), (.019, 1.58, .085), (.020, 1.54, .100), (.014, 1.50, .110), (.016, 1.46, .130), (.022, 1.42, .145), (.030, 1.37, .142)], (.045, .055, .058, .060, .062, .062, .062, .045), None)],
    "elf_m": [([(.012, 1.66, .070), (.009, 1.60, .107), (.015, 1.56, .134), (.022, 1.52, .142), (.020, 1.48, .146), (.025, 1.44, .155), (.028, 1.37, .155)], (.045, .036, .030, .028, .028, .034, .030), None)],
    "zo_f": [([(-.097, 1.95, -.038), (-.100, 1.90, -.047), (-.115, 1.85, -.061), (-.139, 1.80, -.087), (-.157, 1.75, -.128), (-.168, 1.70, -.170), (-.182, 1.65, -.205), (-.190, 1.60, -.225), (-.197, 1.52, -.245)], (.036,) * 9, skin_),
             ([(.099, 1.95, -.010), (.102, 1.90, -.030), (.120, 1.85, -.052), (.136, 1.80, -.080), (.158, 1.75, -.125), (.176, 1.70, -.168), (.184, 1.65, -.190), (.190, 1.60, -.205), (.200, 1.52, -.225)], (.036,) * 9, skin_),
             ([(-.026, 1.95, .085), (-.022, 1.90, .115), (-.020, 1.85, .140), (-.020, 1.80, .170), (-.022, 1.75, .190), (-.015, 1.70, .200), (.000, 1.65, .200)], (.045, .045, .048, .050, .050, .050, .050), skin_),
             ([(.045, 1.95, .075), (.034, 1.90, .100), (.030, 1.85, .137), (.036, 1.80, .170), (.045, 1.75, .190), (.035, 1.70, .195), (.033, 1.65, .200), (.029, 1.60, .185), (.032, 1.50, .188), (.033, 1.40, .200), (.040, 1.35, .210), (.030, 1.30, .220), (.025, 1.20, .215), (.025, 1.10, .205)],
              (.045, .045, .048, .050, .052, .052, .052, .052, .050, .050, .055, .062, .066, .060), None)],
}


unit_ = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def traced(h, c, soft):
    """Which triangles lie inside a traced tail."""
    out = np.zeros(len(c), bool)
    for line, thick, but in TRACED.get(h.body, []):
        line = np.array(line); thick = np.array(thick); t = np.linspace(0, len(line) - 1, 160); q = np.stack([np.interp(t, np.arange(len(line)), line[:, k]) for k in range(3)], 1)
        d, i = cKDTree(q).query(c); hit = d < np.interp(t, np.arange(len(line)), thick)[i]
        if but is not None: hit &= ~but(soft[:, 0], soft[:, 1], soft[:, 2])
        out |= hit
    if h.body == "zo_f": out &= ~((np.hypot(c[:, 0] - .152, c[:, 1] - 1.738) < .060) & (c[:, 2] < -.108))      # not her brooch
    return out


def shed(h, T):
    """Which triangles are painted hair (or its ribbon) lying over the clothes."""
    import bpy
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    out = np.zeros(len(T), bool); W = h.back(h.P); c = W[T].mean(1)
    soft = np.mean([look(h.pic, h.uv[T[:, k]]) for k in range(3)] + [look(h.pic, h.uv[T].mean(1))], 0)
    for lo, hi, wide, like in SHED.get(h.body, []):
        hit = ((c > lo) & (c < hi)).all(1)
        if like is not None: hit &= like(soft[:, 0], soft[:, 1], soft[:, 2])
        if wide:
            # How far it stands off the cloth, once anything narrower than wide is planed away.
            tree = BVHTree.FromPolygons(h.P.tolist(), T.tolist()); az = np.arange(-180, 180, 3.); y = h.C[1] - np.arange(.06, .78, .008); R = np.zeros((len(y), len(az)))
            for i, yy in enumerate(y):
                o = h.axis(np.array(yy)); o[2] = min(o[2], h.C[2] + h.lean * .20)
                for j, a in enumerate(np.radians(az)):
                    d = np.array([np.sin(a), 0, -np.cos(a)]); q = tree.ray_cast(Vector(o + d * .6), Vector(-d), .6); R[i, j] = .6 - q[3] if q[0] is not None else 0
            n = int(wide / 3) | 1; flat_ = ndimage.gaussian_filter(ndimage.grey_opening(R, (1, n), mode="wrap"), (1.5, 1.5), mode=("nearest", "wrap"))
            p = h.P[T].mean(1); oz = np.minimum(h.C[2] + h.lean * np.maximum(h.C[1] - p[:, 1], 0), h.C[2] + h.lean * .20); x, z = p[:, 0] - h.C[0], p[:, 2] - oz
            i = np.clip((h.C[1] - .06 - p[:, 1]) / .008, 0, len(y) - 1); j = (np.degrees(np.arctan2(x, -z)) + 180) / 3
            hit &= np.hypot(x, z) > ndimage.map_coordinates(np.concatenate([flat_, flat_[:, :1]], 1), [i, j], order=1) + .011
        out |= hit
    if not out.any(): return traced(h, c, soft)
    # Tidy: a stray triangle goes with its neighbours, whichever way most of them go.
    key = np.unique(h.P.round(5), axis=0, return_inverse=True)[1].reshape(-1)[T]; n = key.max() + 1
    for _ in range(4):
        sum_ = np.zeros(n); num = np.zeros(n)
        for k in range(3): np.add.at(sum_, key[:, k], out); np.add.at(num, key[:, k], 1)
        share = (sum_ / np.maximum(num, 1))[key].mean(1); out = share > np.where(out, .34, .55)
    # Then one ring more, so no edge of painted hair is left round the hole.
    inside_ = np.zeros(len(T), bool)
    for lo, hi, *_ in SHED[h.body]: inside_ |= ((c > lo) & (c < hi)).all(1)
    for _ in range({"elf_f": 2, "zo_f": 2}.get(h.body, 1)):
        hot = np.zeros(n, bool); hot[key[out]] = True; out = out | (hot[key].sum(1) >= 2) & inside_
    return out | traced(h, c, soft)


def loose(h, T, P):
    """Crumbs: small pieces the cut left standing by themselves."""
    from scipy.sparse.csgraph import connected_components
    key = np.unique(P.round(5), axis=0, return_inverse=True)[1].reshape(-1)[T]; n = key.max() + 1
    e = np.vstack([key[:, [0, 1]], key[:, [1, 2]]]); lab = connected_components(sparse.coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(n, n)), directed=False)[1][key[:, 0]]
    num = np.bincount(lab); mid = P[T].mean(1); near_ = (h.flat(mid)[1] < .30) & (h.head[np.minimum(T, len(h.P) - 1)].mean(1) > .1)
    for lo, hi, *_ in SHED.get(h.body, []): near_ |= ((h.back(mid) > lo) & (h.back(mid) < hi)).all(1)
    return (num[lab] < 90) & near_


# Colours round a gap that are not its cloth: bare skin, gilt edges.
NOT_CLOTH = {"human_f": lambda r, g, b: (r - b > .10) | (r + g + b > 1.25), "halfling_f": lambda r, g, b: (r - b > .24) | (r + g + b > 1.15) | (r > g * 1.35)}


def clone(col, ok, gap):
    """Close a gap in a picture with what lies to either side of it, mirrored in from both edges at
    the same height, so hems, belts and checks run on across it."""
    n, m = ok.shape; ok = ndimage.binary_erosion(ok, iterations=1, border_value=1); x = np.arange(m); left, right = np.zeros(n), np.zeros(n)
    near = ndimage.distance_transform_edt(~ok, return_distances=False, return_indices=True); full = col[near[0], near[1]]
    for q in range(n):
        lab, k = ndimage.label(~ok[q]); best = max(range(1, k + 1), key=lambda v: ((lab == v) & gap[q]).sum()) if k and gap[q].any() else 0
        left[q], right[q] = (x[lab == best][0], x[lab == best][-1]) if best else (np.nan, np.nan)
    good = ~np.isnan(left)
    if not good.any(): return full
    left, right = (np.interp(np.arange(n), np.arange(n)[good], v[good]) for v in (left, right))
    left = ndimage.gaussian_filter1d(ndimage.minimum_filter1d(left, 11), 4.); right = ndimage.gaussian_filter1d(ndimage.maximum_filter1d(right, 11), 4.)
    # How much whole cloth there is beside the gap at each height, to go back and forth over.
    run = np.zeros((2, n))
    for q in range(n):
        p = int(left[q]) - 1; r = 0
        while p - r >= 0 and ok[q, p - r]: r += 1
        run[0, q] = r; p = int(np.ceil(right[q])) + 1; r = 0
        while p + r < m and ok[q, p + r]: r += 1
        run[1, q] = r
    has = run > 3; run = np.array([ndimage.gaussian_filter1d(ndimage.minimum_filter1d(np.where(v > 3, v, 60.), 9), 3.) for v in run]).clip(4, 60)
    row = np.arange(n)[:, None]; sway = lambda d, r: r - np.abs(np.mod(d, 2 * r) - r)
    a = np.clip(np.round(left[:, None] - 1 - sway(np.abs(x - left[:, None]), run[0][:, None])), 0, m - 1).astype(int); b = np.clip(np.round(right[:, None] + 1 + sway(np.abs(right[:, None] - x), run[1][:, None])), 0, m - 1).astype(int)
    # A source that is itself missing gives way to the other side.
    wa, wb = ok[row, a] * (has[0][:, None] + .02) + .001, ok[row, b] * (has[1][:, None] + .02) + .001; t = np.clip((x - left[:, None]) / np.maximum(right - left, 1)[:, None], 0, 1); k = step(.38, .62, t); wa, wb = wa * (1 - k) + 1e-5, wb * k + 1e-5
    made = (full[row, a] * wa[..., None] + full[row, b] * wb[..., None]) / (wa + wb)[..., None]
    soft = ndimage.gaussian_filter(ok.astype(float), 1.5)[..., None]; soft = np.where(ok[..., None], np.clip(soft * 2 - 1, 0, 1), 0)
    return np.clip(full * soft + made * (1 - soft), 0, 1)


def room(used, w, t):
    """A place on the scalp's picture where nothing is drawn yet: a corner if there is one. Takes it."""
    if not hasattr(used, "full"):
        i = Image.new("L", (SIDE, SIDE)); d = ImageDraw.Draw(i)
        for uv, tris in used.drawn:
            for f in uv[tris] * SIDE: d.polygon([tuple(q) for q in f], fill=255, outline=255)
        used.full = ndimage.binary_dilation(np.asarray(i) > 0, iterations=5)
    lay = [(156, 6), (156, SIDE - 232), (SIDE - 238, 6), (SIDE - 238, SIDE - 232)] + [(x, y) for y in range(6, SIDE - t - 6, 8) for x in range(6, SIDE - w - 6, 8)]
    x, y = next(q for q in lay if not used.full[q[1]:q[1] + t, q[0]:q[0] + w].any()); used.full[max(y - 5, 0):y + t + 5, max(x - 5, 0):x + w + 5] = True
    return x, y


def mend(h, keep, gone, P, N, WT, UV, pic, used):
    """Where hair was painted into the cloth, lifting it leaves a hole. Each is closed with a smooth
    sheet laid just under the edges, that carries on the cloth round it: its shape, colour and weave."""
    import bpy
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    from scipy.interpolate import RBFInterpolator
    top = h.C[1] - .20; low = lambda y: np.stack([np.full_like(y, h.C[0]), y, h.C[2] + h.lean * np.minimum(np.maximum(h.C[1] - y, 0), .20)], -1)
    arms = np.isin(np.arange(WT.shape[1]), [i for i, n in enumerate(h.bones) if n.startswith(("Elbow", "Hand", "Roll", "Thumb", "Index", "Middle", "Ring", "Little"))])
    whole = keep[WT[keep][..., arms].sum(-1).max(1) < .4]; tree = BVHTree.FromPolygons(P.tolist(), whole.tolist())
    high = .118 if h.body == "elf_m" else .16      # his plait came out of the collar itself
    da, dy = 3., .010; A = np.arange(-180, 180, da); Y = h.C[1] - np.arange(high, .95, dy); R = np.full((len(Y), len(A)), np.nan)
    def out_(yv, aa, far=.6):
        o = low(np.array(yv)); d = np.array([np.sin(aa), 0, -np.cos(aa)]); q = tree.ray_cast(Vector(o + d * far), Vector(-d), far)
        return (far - q[3], q) if q[0] is not None else (np.nan, q)
    for i, yv in enumerate(Y):
        for j, aa in enumerate(np.radians(A)): R[i, j] = out_(yv, aa)[0]
    # Where the hair lay.
    mark = np.zeros(R.shape, bool); c = np.concatenate([P[gone].mean(1), P[gone].reshape(-1, 3)]); d = c - low(c[:, 1]); az = np.degrees(np.arctan2(d[:, 0], -d[:, 2]))
    i = np.round((h.C[1] - high - c[:, 1]) / dy).astype(int); j = np.round((az + 180) / da).astype(int) % len(A); ok = (i >= 0) & (i < len(Y)); mark[i[ok], j[ok]] = True
    mark = ndimage.binary_dilation(ndimage.binary_closing(np.concatenate([mark] * 3, 1), iterations=2), iterations=1)[:, len(A):2 * len(A)]
    lab, n = ndimage.label(np.concatenate([mark, mark], 1)); out = []; seen = np.zeros_like(mark)
    for k in 1 + np.argsort(-np.bincount(lab.ravel(), minlength=n + 1)[1:]):      # whole ones before those the map's edge cuts
        ii, jj = np.where(lab == k); jm = jj % len(A)
        if len(ii) < 8 or seen[ii, jm].any(): continue
        seen[ii, jm] = True; i0, i1, j0, j1 = max(ii.min() - 9, 0), min(ii.max() + 10, len(Y)), jj.min() - 9, jj.max() + 10
        wrap = np.arange(j0, j1) % len(A); sub = R[i0:i1][:, wrap]; hole = mark[i0:i1][:, wrap]
        ang = np.radians(-180 + da * np.arange(j0, j1)); yy = Y[i0:i1]; mean = np.nanmedian(sub); known = ~hole & ~np.isnan(sub) & (np.abs(sub - ndimage.median_filter(np.nan_to_num(sub, nan=mean), 5)) < .012)
        if known.sum() < 30 or (~hole).sum() < 30: continue
        X, YY = np.meshgrid(ang * mean, yy); at = np.stack([X[known], YY[known]], -1); val = sub[known]; pick = np.random.default_rng(2).permutation(len(at))[:420]
        fit = RBFInterpolator(at[pick], val[pick], kernel="thin_plate_spline", smoothing=3e-3); want = fit(np.stack([X.ravel(), YY.ravel()], -1)).reshape(X.shape)
        want = np.clip(want, np.nanmin(val) - .01, np.nanmax(val) + .02)
        real = np.where(np.cos(ang) > .1, .050, .010)[None]          # in front, bare shoulders lie behind a plait
        if h.body == "zo_f": hole = hole & ~((yy[:, None] > h.C[1] - .235) & (np.cos(ang) > .1)[None])      # above her shawl it was only plait, with her own shoulders behind
        need = hole & (np.isnan(sub) | (sub < want - real)); need = ndimage.binary_closing(need, iterations=1) | need
        if need.sum() < 3: continue
        sheet = ndimage.binary_dilation(need, iterations=2); r_ = want - .0022 * ~need
        # The sheet follows the edge it goes under.
        r_ = np.where(sheet & ~need & ~np.isnan(sub), np.minimum(r_, sub - .002), r_)
        idx = -np.ones(sheet.shape, int); corners = ndimage.binary_dilation(sheet, structure=np.ones((2, 2)), origin=(0, 0)); idx[corners] = np.arange(corners.sum()); T = []
        for q, w in zip(*np.where(sheet[:-1, :-1])):
            a_, b_, c_, d_ = idx[q, w], idx[q, w + 1], idx[q + 1, w], idx[q + 1, w + 1]
            if min(a_, b_, c_, d_) >= 0: T += [[a_, c_, d_], [a_, d_, b_]]
        if not T: continue
        T = np.array(T); gi, gj = np.where(corners); V = low(yy[gi]) + np.stack([np.sin(ang[gj]), 0 * ang[gj], -np.cos(ang[gj])], -1) * r_[gi, gj][:, None]
        cc = V[T].mean(1); nn = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]); f = (nn * (cc - low(cc[:, 1]))).sum(1) < 0; T[f] = T[f][:, ::-1]
        use = np.unique(whole); near_, who = cKDTree(P[use]).query(V, k=8); w_ = 1 / (near_ + .006) ** 2; w_ /= w_.sum(1, keepdims=True); we = (WT[use][who] * w_[..., None]).sum(1)
        # Paint it from the cloth beside it.
        lo_x, hi_x, lo_y, hi_y = X[corners].min(), X[corners].max(), -YY[corners].max(), -YY[corners].min(); W_, H_ = 82, 226; px = max((hi_x - lo_x) / (W_ - 8), (hi_y - lo_y) / (H_ - 8)); m = 60
        gx = lo_x + (np.arange(-m, W_ + m) - 4) * px; gy = lo_y + (np.arange(-m, H_ + m) - 4) * px; col = np.zeros((len(gy), len(gx), 3)); ok = np.zeros(col.shape[:2], bool)
        target = ndimage.map_coordinates(want, np.meshgrid((yy[0] + gy) / dy, (gx / mean - ang[0]) / np.radians(da), indexing="ij"), order=1, mode="nearest")
        for q, yv in enumerate(gy):
            for w, xv in enumerate(gx):
                rr, hit = out_(-yv, xv / mean)
                if np.isnan(rr) or not -.045 < rr - target[q, w] < .070: continue
                if h.body == "zo_f":        # her bare arms and chest are no cloth
                    at_ = h.back(np.array(hit[0])[None])[0]
                    if abs(at_[0]) > .14 and at_[1] < 1.82 or np.cos(xv / mean) > .1:
                        t3 = whole[hit[2]]; c3_ = look(h.pic, (bary(np.array(hit[0]), P[t3]) @ UV[t3])[None])[0]
                        if skin_(*c3_): continue
                t3 = whole[hit[2]]; col[q, w] = look(h.pic, (bary(np.array(hit[0]), P[t3]) @ UV[t3])[None])[0]; ok[q, w] = True
        inhole = ndimage.map_coordinates(ndimage.binary_dilation(hole, iterations=1).astype(float), np.meshgrid((yy[0] + gy) / dy, (gx / mean - ang[0]) / np.radians(da), indexing="ij"), order=1, mode="nearest") > .4; ok &= ~inhole
        if h.body in NOT_CLOTH:
            even_ = ndimage.gaussian_filter(np.where(ok[..., None], col, 0), (3, 3, 0)) / np.maximum(ndimage.gaussian_filter(ok.astype(float), 3), 1e-3)[..., None]
            ok &= ~ndimage.binary_dilation(ndimage.binary_opening(ok & NOT_CLOTH[h.body](even_[..., 0], even_[..., 1], even_[..., 2]), iterations=2), iterations=5)
        done = clone(col, ok, inhole)[m:-m, m:-m]; x0, y0 = room(used, W_, H_); pic[y0:y0 + H_, x0:x0 + W_] = done
        uv = np.stack([(x0 + 4 + (ang[gj] * mean - lo_x) / px) / SIDE, (y0 + 4 + (-yy[gi] - lo_y) / px) / SIDE], -1)
        h.patches.append((x0, y0, W_, H_, look(h.mask, UV[use][who].mean(1))[:, 0].mean() > .5 if h.mask is not None else False))
        out.append((V, T, normals(V, T), uv, we, np.zeros_like(V))); print("   mended %.0f by %.0f cm of cloth, %d triangles" % ((hi_x - lo_x) * 100, (hi_y - lo_y) * 100, len(T)))
    return out


def backing(h, r, R0, cover, P, WT, used, reach):
    """Skin a few millimetres behind the join down the sides of a neck. Where a plait hung there the
    figure is open, its edges are ragged, and a chink would show the dark inside."""
    a0, a1, r0, r1 = h.spec["behind"]; AZ, RHO = h.grid(); wrap = ("nearest", "wrap")
    near = ndimage.gaussian_filter(ndimage.binary_dilation(np.concatenate([~cover] * 3, 1), structure=np.ones((21, 41)))[:, cover.shape[1]:2 * cover.shape[1]].astype(float), 1.)
    deep = ndimage.gaussian_filter(ndimage.minimum_filter(np.minimum(r, R0), 9, mode=wrap), 2., mode=wrap) - .0025
    if "neck" in h.spec: k = int(.225 / DEEP * NR); deep[k:] = np.minimum.accumulate(deep[k:], 0)      # a neck, that never spreads over the collar
    out = []
    for side in (-1, 1):
        a = side * np.arange(a0, a1 + .1, 8.); q = np.arange(r0, r1 + .001, .0165); A, Q = np.meshgrid(a, q); n, m = A.shape; on = sample(near, A.ravel(), Q.ravel()).reshape(n, m) > .1
        V = h.solid(A.ravel(), Q.ravel(), sample(deep, A.ravel(), Q.ravel())); i = np.arange(n * m).reshape(n, m)
        cell = (on[:-1, :-1] | on[1:, :-1] | on[:-1, 1:] | on[1:, 1:]).ravel(); a_, b_, c_, d_ = (x.ravel()[cell] for x in (i[:-1, :-1], i[:-1, 1:], i[1:, :-1], i[1:, 1:]))
        T = np.vstack([np.stack([a_, c_, d_], -1), np.stack([a_, d_, b_], -1)]); c3 = V[T].mean(1); nn = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
        flip = (nn * (c3 - h.axis(c3[:, 1]))).sum(1) < 0; T[flip] = T[flip][:, ::-1]
        far, who = cKDTree(P[used]).query(V, k=6); w = 1 / (far + .004) ** 2; w /= w.sum(1, keepdims=True); we = (WT[used][who] * w[..., None]).sum(1)
        use, inv = np.unique(T, return_inverse=True); T = inv.reshape(-1, 3); V = V[use]
        out.append((V, T, normals(V, T), .5 + disc(A.ravel(), Q.ravel())[use] / reach * .5, we[use], np.zeros_like(V)))
    print("   backed the sides of the neck, %d triangles" % sum(len(x[1]) for x in out))
    return out


def cut(h, sd):
    """Take off every triangle outside the outline, splitting those across it.
    Returns points (as mixes of old vertices), triangles and the cut's edges."""
    P = h.P; away = shed(h, h.tris); T = h.tris[~away]; h.away = h.tris[away]
    drop = h.head[T].max(1) > .15
    mix = [{i: 1.} for i in range(0)]
    new = {}; keep = []; edges = []
    made = []
    where = np.unique(P.round(6), axis=0, return_inverse=True)[1].reshape(-1)
    def between(i, j):
        k = (min(i, j), max(i, j))
        if k not in new:
            a, b = k; t = sd[a] / (sd[a] - sd[b]); t = min(max(t, .02), .98)
            new[k] = len(P) + len(made); made.append((a, b, 1 - t, t))
        return new[k]
    for f, off in zip(T, drop):
        s = sd[f] >= 0
        if not off or s.all():
            keep.append(f); continue
        if not s.any():
            continue
        k = int(np.argmax(s)) if s.sum() == 1 else int(np.argmin(s))
        a, b, c = f[k], f[(k + 1) % 3], f[(k + 2) % 3]
        p, q = between(a, b), between(a, c)
        if s.sum() == 1:
            keep.append([a, p, q]); edges.append((p, q))
        else:
            keep += [[p, b, c], [p, c, q]]; edges.append((q, p))
    return np.array(keep), made, edges


def loops(edges, at):
    """Chain the cut's edges into rings, joining points that share a place."""
    after = {}
    for a, b in edges:
        a, b = at[a], at[b]
        if a != b:
            after.setdefault(a, []).append(b)
    out = []
    while after:
        a = next(iter(after)); ring = [a]
        while a in after:
            nxt = after[a].pop()
            if not after[a]:
                del after[a]
            if nxt == ring[0]:
                break
            ring.append(nxt); a = nxt
        out.append(ring)
    return sorted(out, key=len, reverse=True)


def disc(az, rho):
    a = np.radians(az)
    return np.stack([np.sin(a) * rho, np.cos(a) * rho], -1)


def undisc(p):
    return np.degrees(np.arctan2(p[..., 0], p[..., 1])), np.hypot(p[..., 0], p[..., 1])


def normals(P, T):
    n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    out = np.zeros_like(P)
    for k in range(3):
        np.add.at(out, T[:, k], n)
    return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)


def ear_frame(plain, P):
    """An ear point as steps back and down from the ear's middle, and height off the skull."""
    az, rho, rad = plain.flat(P)
    return (az - EAR_AT[0]) / 57.3 * .082, rho - EAR_AT[1], np.maximum(rad - sample(plain.R, az, rho), 0)


def seat(h, r, side, f, d, high):
    """Put ear points on this head's skull. spec ear: az, rho, size, spread, point."""
    az0, rho0, size, spread, tip = h.spec["ear"]
    if tip:                          # drawn up and back into a point
        t = np.clip((-d - .010) / .018, 0, 1)
        f = f + t ** 2 * tip * .55; d = d - t ** 1.6 * tip; high = high + t ** 2 * tip * .30
    az = side * (az0 + f * size / .082 * 57.3); rho = rho0 + d * size
    az = az + h.spec.get("turn", 0)
    base = sample(r, az, rho)
    lift = high * size * spread + .0003
    return h.solid(az, rho, base + lift), az, rho


def chart(side, back, f, d):
    """An ear's place in a corner of the scalp picture (its front or its back)."""
    w = 150 / SIDE
    x = np.clip((f + .032) / .064, 0, 1); y = np.clip((d + .052) / .084, 0, 1)
    ox = 1 - w if side > 0 else 0.; oy = 1 - w if back else 0.
    return np.stack([ox + (.02 + .96 * x) * w, oy + (.02 + .96 * y) * w], -1)


def mottle(shape, seed):
    rng = np.random.default_rng(seed)
    out = 0
    for size, much in ((1.2, .020), (4, .026), (14, .034), (40, .030)):
        n = ndimage.gaussian_filter(rng.normal(size=shape), size); out = out + n / n.std() * much
    return out


def mirrored(got, ok):
    """Carry a picture on into a gap by folding what lies beside it over the edge, so its markings
    run on at their own size."""
    ok = ok & (ndimage.gaussian_filter(ok.astype(float), 7) > .90); near = np.array(ndimage.distance_transform_edt(~ok, return_distances=False, return_indices=True)); at = np.indices(ok.shape)
    fold = np.clip(2 * near - at, 0, np.array(ok.shape)[:, None, None] - 1); good = ok[fold[0], fold[1]]; i, j = (np.where(good, f, n) for f, n in zip(fold, near))
    return np.where(ok, got, got[i, j])


def told(h, body, light, paz, prho, cover):
    """What painted_guise.gdshader and painted_dyed.gdshader need to know of the scalp picture: which
    of it is skin and which is cloth made good. light: on Thoom, the skin's own, for the fourth channel."""
    small = lambda a, n=512: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).resize((n, n), Image.BOX)
    skin = np.ones((SIDE, SIDE)); cloak = np.zeros((SIDE, SIDE))
    for x0, y0, w, t, wool in h.patches: skin[y0:y0 + t, x0:x0 + w] = 0; cloak[y0:y0 + t, x0:x0 + w] = wool
    none = small(skin * 0); parts = [none, small(skin), none] + ([small(light)] if light is not None else [])
    Image.merge("RGBA" if light is not None else "RGB", parts).save(OUT / (body + "_scalp_look.png"), optimize=True)
    if h.mask is not None: Image.merge("RGB", [small(cloak), none, small(skin)]).save(OUT / (body + "_scalp_mask.png"), optimize=True)
    if light is None: return
    # Its markings, each carried on from both sides.
    ok = sample(cover.astype(float), paz, np.clip(prho, 0, DEEP - .001)) > .99; ok &= prho < DEEP - .004
    for name in json.loads((GAME / "data/guises.json").read_text())["hide_patterns"]:
        mark = np.asarray(Image.open(GAME / ("art/painted/%s_%s.jpg" % (body, name[1]))).convert("RGB"), float) / 255
        small(mirrored(sample(look(mark, h.seen)[..., 0], paz, np.clip(prho, 0, DEEP - .001)), ok)).save(OUT / ("%s_scalp_%s.jpg" % (body, name[1])), quality=88, optimize=True)


def bald(body):
    print(body); mask = ART / (body + "_mask.png")
    h = Head(body); h.patches = []; h.mask = np.asarray(Image.open(mask).convert("RGB"), float) / 255 if mask.exists() else None; plain = Plain(); reach = REACH if body not in SHED else .40
    AZ, RHO = h.grid()
    # ---- cut the figure
    az, rho, rad = h.flat(h.P)
    vs = outline(h, az, rho)
    if "fin" in h.spec: red = np.zeros(len(h.P), bool); w_ = np.array([[1, 1, 1], [2, 1, 0], [0, 2, 1], [1, 0, 2], [3, 0, 0], [0, 3, 0], [0, 0, 3]]) / 3; tint = look(h.pic, (h.uv[h.tris][:, None] * w_[None, :, :, None]).sum(2)); red[h.tris[(tint[..., 0] > tint[..., 1] * 1.2).any(1)]] = True; vs = np.where(red & (vs < .016) & (rho < .29), np.minimum(vs, -.006), vs)      # the last of its red
    keep, made, edges = cut(h, vs)
    crumbs = loose(h, keep, np.vstack([h.P, np.array([h.P[i] * u + h.P[j] * v for i, j, u, v in made])])); was_head = h.head
    lost = set(map(tuple, np.sort(keep[crumbs], 1).tolist())); gone = set(keep[crumbs].reshape(-1).tolist()); keep = keep[~crumbs]; edges = [e for e in edges if e[0] not in gone]
    a, b, wa, wb = (np.array(x) for x in zip(*made)); a = a.astype(int); b = b.astype(int)
    _, Rall = h.scan()
    # The skin that stays, seen without the hair that hung in front of it.
    P_ = np.vstack([h.P, h.P[a] * wa[:, None] + h.P[b] * wb[:, None]]); uv_ = np.vstack([h.uv, h.uv[a] * wa[:, None] + h.uv[b] * wb[:, None]]); hd_ = np.concatenate([h.head, h.head[a] * wa + h.head[b] * wb])
    color, R = h.scan(P_, keep[hd_[keep].mean(1) > .02], uv_)
    sd = kept(h, AZ, RHO) if "fin" not in h.spec else outline(h, AZ, RHO)
    known = ~np.isnan(R)
    strip = (sd > .0005) & (sd < h.spec.get("strip", .012)) & known
    ends = np.array(h.spec.get("free", []), float)
    full = strip.copy()
    if len(ends):
        lo_, hi_ = ends[0, 0] - 4, ends[-1, 0] + 4; back_ = (AZ >= lo_) & (AZ <= hi_) | (AZ + 360 >= lo_) & (AZ + 360 <= hi_); strip &= ~back_
    R0 = np.where(known, R, .06); Rh = np.where(np.isnan(Rall), .06, Rall)
    # ---- shape: MakeHuman's skull, bent smoothly onto the painted skin
    if "fin" in h.spec:                  # skin beside a crest, but not the glow it casts there
        strip = known & (sd > .001) & (sd < .035) & (RHO < .29) & (color[..., 1] - color[..., 0] < .07); prior = np.zeros_like(R0) + .08
    else: prior = skull(h, np.where(sd < -.004, Rh, R0), strip, (sd < -.004) & ~np.isnan(Rall), plain)
    # Painted skin near the nape counts too, wherever it is really the neck and not a fold of cloth or hair.
    if "fin" not in h.spec: strip |= full & (np.abs(R0 - prior) < .010) & (RHO > .2)
    r = prior + fill(R0 - prior, strip, 1.2e-5 if "fin" not in h.spec else 1e-9)
    r = np.where((sd > .012) & known, R0, r)
    under_hair = r
    if "neck" in h.spec:
        # Her own neck is narrower than any skull bent to her head: below the hairline the skin comes in
        # to meet it. Hair, and every new face, is still shaped on the skull as it was.
        own_ = known & (sd > 0) & (RHO > .235) & (look(np.asarray(Image.open(ART / (body + "_look.png")).split()[1], float)[..., None] / 255, h.seen)[..., 0] > .6)
        r = r + step(*h.spec["neck"], RHO) * fill(np.where(own_, R0 - r, 0), own_, 1e-5)
        k_ = int(h.spec["neck"][1] / DEEP * NR); r[k_:] = np.where(back_[k_:], np.minimum(r[k_:], r[k_]) - .020 * step(RHO[k_, 0], .292, RHO[k_:]), r[k_:])      # and goes straight down inside the collar
    if len(ends):
        # Below the nape it draws in, to go down inside the collar and never over it.
        in_ = back_ * step(.238, .285, RHO) * h.spec.get("draw", .022); under_hair = under_hair - in_; r = r if "neck" in h.spec else r - in_
    hair_gap = (Rh - r)[(sd < -.006) & ~np.isnan(Rall) & (RHO < .2)]
    print("   hair stands %.1f mm off the skull, %.0f%% under it" % (np.median(hair_gap) * 1e3, (hair_gap < 0).mean() * 100))
    # ---- colour: the skin's own, carried on
    soft = np.zeros_like(color); w = ndimage.gaussian_filter(strip.astype(float), 4, mode=("nearest", "wrap"))
    for c in range(3):
        soft[..., c] = ndimage.gaussian_filter(np.where(strip, color[..., c], 0), 4, mode=("nearest", "wrap")) / np.maximum(w, 1e-6)
    brow_ = strip & (RHO < .14) & (np.abs(AZ) < 26); brow_ = strip if "fin" in h.spec else brow_ if brow_.sum() > 50 else strip & (RHO < .13)
    lit_ = color[brow_].sum(-1); crown = np.median(color[brow_][lit_ >= np.percentile(lit_, h.spec.get("fair", 0))], 0) if "tone" not in h.spec else np.array(h.spec["tone"])
    base = crown + fill(np.where(strip[..., None], soft - crown, 0), strip, h.spec.get("pull", .0005), smooth=False)
    fine = fill(np.where(strip[..., None], color - soft, 0), strip, .6, smooth=False)
    far = np.maximum(-sd, 0)
    n0 = len(h.P)
    mixP = h.P[a] * wa[:, None] + h.P[b] * wb[:, None]
    P = np.vstack([h.P, mixP]); UV = np.vstack([h.uv, h.uv[a] * wa[:, None] + h.uv[b] * wb[:, None]])
    N0 = h.N; N = np.vstack([N0, N0[a] * wa[:, None] + N0[b] * wb[:, None]]); N /= np.linalg.norm(N, axis=1, keepdims=True)
    nb = len(h.bones)
    dense = np.zeros((n0, nb)); np.add.at(dense, (np.arange(n0)[:, None], h.J), h.W)
    WT = np.vstack([dense, dense[a] * wa[:, None] + dense[b] * wb[:, None]])
    TK = np.vstack([h.tuck, h.tuck[a] * wa[:, None] + h.tuck[b] * wb[:, None]])
    at = np.unique(P.round(6), axis=0, return_inverse=True)[1].reshape(-1)
    first = np.zeros(at.max() + 1, int); first[at[::-1]] = np.arange(len(at))[::-1]
    rings = loops(edges, at)
    print("   rings", [len(x) for x in rings[:6]])
    ring = first[np.array(rings[0])]
    # ---- the shell
    rim = np.unique(first[np.array([v for r in rings for v in r])]) if len(rings) > 1 else ring
    faces_ = lambda r_: "own" not in h.spec or np.median(h.inside("own", *h.flat(P[first[np.array(r_)]])[:2])) < -.004
    ring = np.array([v for r_ in rings if len(r_) > (4 if "dabs" in h.spec else 8) and faces_(r_) for v in first[np.array(r_)]])
    rims = [first[np.array(r_)] for r_ in rings if len(r_) > 8 and not faces_(r_)]
    raz, rrho, rr = h.flat(P[ring]); edge2 = disc(raz, rrho)
    gap = h.spec.get("gap", .0125)
    gx, gy = np.meshgrid(np.arange(-.34, .34, gap), np.arange(-.34, .34, gap * .866)); gx = gx + (np.arange(gx.shape[0]) % 2)[:, None] * gap / 2
    g = np.stack([gx.ravel(), gy.ravel()], -1); g = g[np.hypot(g[:, 0], g[:, 1]) < .335 - .012]
    out_ = lambda q: kept(h, *undisc(q)) if "fin" not in h.spec else outline(h, *undisc(q))
    # Where nothing painted meets it (inside a collar) the shell simply ends.
    ends = np.array(h.spec.get("free", []), float); free = np.zeros((0, 2))
    if len(ends): free = np.vstack([disc(np.linspace(a[0], b[0], 9), np.linspace(a[1], b[1], 9)) for a, b in zip(ends[:-1], ends[1:])])
    # What the cut really left, which on a big triangle is not quite the outline drawn.
    cover = known & ((np.abs(R0 - r) < .012) | (sd > .012))
    bare = lambda q: (lambda a_, r_: (out_(q) < -.010) | ((out_(q) < .012) & (sample(cover.astype(float), a_, r_) < .5)))(*undisc(q))
    g = g[bare(g) & (out_(g) < .004)]; g = g[cKDTree(np.vstack([edge2, free])).query(g)[0] > gap * .55]
    if len(free): free = free[cKDTree(edge2).query(free)[0] > .004]
    g = np.vstack([free, g])
    pts = np.vstack([edge2, g]); tri = Delaunay(pts).simplices; mid = pts[tri].mean(1)
    size = np.linalg.norm(pts[tri] - np.roll(pts[tri], 1, 1), axis=2).max(1)
    on_edge = (tri < len(edge2)).all(1)
    tri = tri[bare(mid) & (size < gap * 4)]
    if len(ends):
        a_, r_ = undisc(pts[tri].mean(1)); a_ = np.where(a_ < ends[0, 0] - 1, a_ + 360, a_); at_ = (a_ >= ends[0, 0]) & (a_ <= ends[-1, 0]); tri = tri[~(at_ & (r_ > np.interp(a_, ends[:, 0], ends[:, 1]) + .002))]
    gaz, grho = undisc(g)
    S = np.vstack([P[ring], h.solid(gaz, grho, sample(r, gaz, grho))])
    # face outwards
    c3 = S[tri].mean(1); nn = np.cross(S[tri[:, 1]] - S[tri[:, 0]], S[tri[:, 2]] - S[tri[:, 0]])
    flip = (nn * (c3 - h.axis(c3[:, 1]))).sum(1) < 0; tri[flip] = tri[flip][:, ::-1]
    SN = normals(S, tri); m = len(ring)
    WS = np.zeros((len(S), nb)); WS[:m] = WT[ring]
    hb = h.bones.index("Head"); 
    dd, ii = cKDTree(edge2).query(g, k=6); ww = 1 / (dd + 1e-4) ** 2; ww /= ww.sum(1, keepdims=True)
    carried = (WS[:m][ii] * ww[..., None]).sum(1); up = step(.215, .185, grho)[:, None]
    WS[m:] = carried * (1 - up); WS[m:, hb] += up[:, 0]
    SUV = .5 + pts / reach * .5
    # Painted skin and shell share their normals along the join.
    turned = np.sign((N[ring] * SN[:m]).sum(1, keepdims=True) + 1e-9); both = SN[:m] * .5 + N[ring] * turned; both /= np.linalg.norm(both, axis=1, keepdims=True); SN[:m] = both
    same = {}
    for k, v in enumerate(ring): same[at[v]] = both[k] * turned[k]
    for v in range(n0, len(P)):
        if at[v] in same: N[v] = same[at[v]]
    # ---- the scalp picture
    q = (np.stack(np.meshgrid(np.arange(SIDE), np.arange(SIDE)), -1) + .5) / SIDE
    paz, prho = undisc((q - .5) * 2 * reach)
    inside = np.clip(prho, 0, DEEP - .001)
    skin = sample(base, paz, inside); near = sample(np.where(sd > 0, 0, far), paz, inside)
    grain = mottle((SIDE, SIDE), 7)
    pic = skin * (1 + grain * step(0, .02, near))[..., None] + sample(fine, paz, inside)
    pic = pic * (1 - roots(h, paz, inside)[..., None] * [.15, .17, .18])
    light = None
    if body.startswith("thoom"):        # its skin's light without the painted markings (masks.py), carried on in the same way
        a_ = look(np.asarray(Image.open(ART / (body + "_look.png")).split()[3], float)[..., None] / 255, h.seen)[..., 0]
        even_ = ndimage.gaussian_filter(np.where(strip, a_, 0), 4, mode=("nearest", "wrap")) / np.maximum(w, 1e-6); mid_ = np.median(a_[brow_])
        light = sample(mid_ + fill(np.where(strip, even_ - mid_, 0), strip, h.spec.get("pull", .0005), smooth=False), paz, inside) * (1 + grain * step(0, .02, near)) + sample(fill(np.where(strip, a_ - even_, 0), strip, .6, smooth=False), paz, inside)
    # ---- ears
    draw_in = np.zeros_like(S)
    if body == "halfling_f":            # her hood is a tight one: the skull gives a little beneath it
        k = step(-.055, -.025, S[m:, 2] - h.C[2]) * step(.215, .185, grho); draw_in[m:] = unit_(h.C - S[m:]) * (.011 * k)[:, None]
    sets = [(S, tri, SN, SUV, WS, draw_in)]
    for e_, rim_ in enumerate(rims):
        # An ear of the figure's own: carry its root down into the skull, narrowing, in its own colour.
        ea, er, ed = h.flat(P[rim_]); m_a, m_r = np.median(ea), np.median(er); rim_ = np.append(rim_, rim_[0]); n_ = len(rim_); ea, er = np.append(ea, ea[0]), np.append(er, er[0])
        foot = h.solid(ea + (m_a - ea) * .34, er + (m_r - er) * .34, sample(r, ea + (m_a - ea) * .34, er + (m_r - er) * .34) - .003)
        half = P[rim_] * .5 + foot * .5; mid_ = half.mean(0); half = half + (mid_ - half) * .06
        V = np.vstack([P[rim_], half, foot]); T_ = np.array([t for k in range(2) for i in range(n_ - 1) for a_ in [k * n_ + i] for t in ([a_, a_ + 1, a_ + n_], [a_ + 1, a_ + n_ + 1, a_ + n_])])
        far_ = np.linalg.norm(P[rim_[1:]] - P[rim_[:-1]], axis=1) > .03; T_ = T_[~np.tile(np.repeat(far_, 2), 2)]
        nn_ = np.vstack([N[rim_]] * 3); we = np.zeros((2 * n_, nb)); we[:, hb] = 1; tk = np.vstack([TK[rim_], TK[rim_] * .5, np.zeros((n_, 3))])
        u_ = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[rim_], axis=0), axis=1))]); u_ /= u_[-1]; x0, y0 = [(2, 2), (SIDE - 150, 2), (2, SIDE - 66), (SIDE - 150, SIDE - 66)][e_ % 4]
        edge_ = look(h.pic, uv_[rim_]); edge_ = ndimage.gaussian_filter1d(edge_[:-1], max(n_ / 14, 1.), axis=0, mode="wrap"); edge_ = np.vstack([edge_, edge_[:1]]); foot_c = np.repeat(np.median(edge_, 0)[None], n_, 0) * .45 + sample(base, ea, er) * .55
        q_ = np.linspace(0, 1, 148); top_, low_ = (np.stack([np.interp(q_, u_, v_[:, c]) for c in range(3)], 1) for v_ in (edge_, foot_c)); g_ = np.linspace(0, 1, 64)[:, None, None]
        pic[y0:y0 + 64, x0:x0 + 148] = np.clip((top_[None] * (1 - g_) + low_[None] * g_) * (1 - .16 * np.sin(np.pi * g_ * .5) ** 2), 0, 1)
        uu = np.vstack([np.stack([(x0 + 2 + u_ * 144) / SIDE, np.full(n_, (y0 + 2 + 60 * k / 2) / SIDE)], -1) for k in range(3)])
        sets.append((V, T_, nn_, uu, np.vstack([WT[rim_], we]), tk))
    if "ear" in h.spec:
        z = np.load(HERE / "hair_skull.npz")
        LP, LT = z["low"].astype(float), z["low_tris"]; EP, ET, shade = z["ear"].astype(float), z["ear_tris"], z["ear_shade"]
        for side in (1, -1):
            f, d, hi = ear_frame(plain, LP)
            V, eaz, erho = seat(h, r, side, f, d, hi)
            T = LT if side > 0 else LT[:, ::-1]
            plainN = normals(LP, LT); turn = plainN[LT].mean(1)
            out = np.array([1., 0, 0]); back = (turn @ out) < .05
            # two charts: what faces out, what faces the skull
            VV = []; TT = []; UU = []
            for isback in (False, True):
                t = T[back == isback]
                if not len(t): continue
                u, inv = np.unique(t, return_inverse=True)
                TT.append(inv.reshape(-1, 3) + sum(len(x) for x in VV)); VV.append(u); UU.append(chart(side, isback, f[u], d[u]))
            idx = np.concatenate(VV); T2 = np.vstack(TT); U2 = np.vstack(UU)
            EN = normals(V, T)[idx]
            low = 1 - step(.0, .004, hi[idx])      # the ring of skin lies as the skull does
            sn = normals_at(h, r, eaz[idx], erho[idx]); EN = EN * (1 - low[:, None]) + sn * low[:, None]; EN /= np.linalg.norm(EN, axis=1, keepdims=True)
            we = np.zeros((len(idx), nb)); we[:, hb] = 1
            flat = h.solid(eaz[idx], erho[idx], sample(r, eaz[idx], erho[idx]) + (.0005 + hi[idx] * .22 if body != "halfling_f" else -.007 * step(0, .003, hi[idx])))      # her hood would show them
            sets.append((V[idx], T2, EN, U2, we, flat - V[idx]))
            # paint it: this head's skin at the root, open or hollow, red where it is thin
            f, d, hi = ear_frame(plain, EP); _, eaz, erho = seat(h, r, side, f, d, hi)
            root = look(pic, .5 + disc(eaz, erho) / reach * .5)
            mid = sample(base, np.array([side * (h.spec["ear"][0] - 26)]), np.array([h.spec["ear"][1]]))[0]
            k = step(.001, .006, hi)[:, None]
            warm = np.array(h.spec.get("ear_warm", (1.06, .86, .80)))
            lit = (.36 + .74 * shade ** .8)[:, None] * h.spec.get("ear_lit", 1.)
            lit = lit * (1 - k) * 0 + (1 - k) * (1 - .55 * (1 - shade[:, None])) + k * lit
            thin = step(.008, .017, hi)[:, None]
            tone = root * (1 - k) + mid * k
            tone = tone * (1 - k * .55 + k * .55 * warm) * (1 + thin * .10)
            col = np.clip(tone * lit, 0, 1)
            en = normals(EP, ET); bk = (en[ET].mean(1) @ out) < .05
            for isback in (False, True):
                t = ET[bk == isback]
                if not len(t): continue
                pm.SIZE = SIDE
                got = pm.spread(chart(side, isback, f, d), t, col)
                ok = got[..., 0] >= 0
                x0 = SIDE - 150 if side > 0 else 0; y0 = SIDE - 150 if isback else 0
                box = np.zeros_like(ok); box[y0:y0 + 150, x0:x0 + 150] = True
                near_i = ndimage.distance_transform_edt(~(ok & box), return_distances=False, return_indices=True)
                painted = got[near_i[0], near_i[1]]
                pic[box] = painted[box]
    if "behind" in h.spec: sets += backing(h, r, R0, cover, P, WT, np.unique(keep), reach)
    if len(h.away): sets += mend(h, keep, h.away, P, N, WT, UV, pic, SimpleNamespace(drawn=[(q_[3], q_[1]) for q_ in sets]))
    dark = h.spec.get("dim", 1.)
    OUT.mkdir(exist_ok=True); told(h, body, light, paz, prho, cover)
    Image.fromarray((np.clip(pic * dark, 0, 1) * 255 + .5).astype(np.uint8)).save(OUT / (body + "_scalp.jpg"), quality=90, subsampling=0)
    # ---- write
    used, inv = np.unique(keep, return_inverse=True)
    parts = [(P[used], inv.reshape(-1, 3), N[used], UV[used], WT[used], TK[used])]
    V, T, NN, U, WW, D = [], [], [], [], [], []
    base_i = 0
    for v, t, nrm, u, ww, dlt in sets:
        V.append(v); T.append(t + base_i); NN.append(nrm); U.append(u); WW.append(ww); D.append(dlt); base_i += len(v)
    parts.append((np.vstack(V), np.vstack(T), np.vstack(NN), np.vstack(U), np.vstack(WW), np.vstack(D)))
    write(h, parts, OUT / (body + "_bald.glb"), tuck=h.has_tuck)
    was = (h.head[h.tris].mean(1) > .5).sum(); now = (WT[keep][..., hb].mean(1) > .5).sum() + len(parts[1][1])
    print("   head triangles %d -> %d, figure %d -> %d" % (was, now, len(h.tris), len(keep) + len(parts[1][1])))
    np.savez_compressed(Path("/tmp") / ("hair_%s_skull.npz" % body), r=under_hair, sd=sd, tone=crown)


def normals_at(h, r, az, rho):
    e = .004
    da = e / .08 * 57.3
    p = lambda a, b: h.solid(a, b, sample(r, a, b))
    n = np.cross(p(az, rho + e) - p(az, rho - e), p(az + da, rho) - p(az - da, rho))
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    c = p(az, rho); s = np.sign((n * (c - h.axis(c[:, 1]))).sum(1))
    return n * s[:, None]


def write(h, parts, path, tuck=True):
    """A skinned mesh on this figure's own skeleton, without clips or props."""
    src = (ART / (h.body + ".glb")).read_bytes(); n = struct.unpack("<I", src[12:16])[0]
    d = json.loads(src[20:20 + n]); blob = src[28 + n:]
    skin_node = [x for x in d["nodes"] if x.get("name") == "Outfit"][0]
    skin = dict(d["skins"][skin_node["skin"]])
    acc = d["accessors"][skin["inverseBindMatrices"]]; view = d["bufferViews"][acc["bufferView"]]
    st = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    out = bytearray(); views, accs = [], []

    def add(arr, kind, comp, target=None, norm=False, bounds=False):
        while len(out) % 4: out.append(0)
        views.append({"buffer": 0, "byteOffset": len(out), "byteLength": arr.nbytes, **({"target": target} if target else {})})
        out.extend(arr.tobytes())
        accs.append({"bufferView": len(views) - 1, "componentType": comp, "count": len(arr), "type": kind, **({"normalized": True} if norm else {}),
                     **({"min": [float(x) for x in arr.min(0)], "max": [float(x) for x in arr.max(0)]} if bounds else {})})
        return len(accs) - 1
    prims = []
    for V, T, N, U, W, D in parts:
        V, N, D = h.back(V), h.way(N), h.way(D) * h.scale
        order = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, order, 1); w /= w.sum(1, keepdims=True)
        w16 = np.round(w * 65535).astype(int); w16[:, 0] += 65535 - w16.sum(1); order[w16 == 0] = 0
        at = {"POSITION": add(V.astype("<f4"), "VEC3", 5126, 34962, bounds=True), "NORMAL": add(N.astype("<f4"), "VEC3", 5126, 34962),
              "TEXCOORD_0": add(U.astype("<f4"), "VEC2", 5126, 34962), "JOINTS_0": add(order.astype("u1"), "VEC4", 5121, 34962),
              "WEIGHTS_0": add(w16.astype("<u2"), "VEC4", 5123, 34962, norm=True)}
        p = {"attributes": at, "indices": add(T.reshape(-1).astype("<u2" if len(V) < 65535 else "<u4"), "SCALAR", 5123 if len(V) < 65535 else 5125, 34963)}
        if tuck:
            p["targets"] = [{"POSITION": add(D.astype("<f4"), "VEC3", 5126, 34962, bounds=True)}]
        prims.append(p)
    nodes = []; gone = {}
    for i, x in enumerate(d["nodes"]):
        if "mesh" in x and x is not skin_node: continue
        gone[i] = len(nodes); nodes.append({k: v for k, v in x.items()})
    for x in nodes:
        if "children" in x:
            x["children"] = [gone[c] for c in x["children"] if c in gone]
            if not x["children"]: del x["children"]
        if "mesh" in x: x["mesh"] = 0; x["skin"] = 0
    skin["joints"] = [gone[j] for j in skin["joints"]]
    if "skeleton" in skin: skin["skeleton"] = gone[skin["skeleton"]]
    ibm = np.frombuffer(blob, "<f4", 16 * acc["count"], st).reshape(-1, 16)
    skin["inverseBindMatrices"] = add(ibm, "MAT4", 5126)
    mesh = {"name": "Outfit", "primitives": prims}
    if tuck: mesh["extras"] = {"targetNames": ["HoodTuck"]}; mesh["weights"] = [0]
    doc = {"asset": {"version": "2.0", "generator": "tools/looks/hair_bald.py"}, "scene": 0, "scenes": [{"nodes": [gone[i] for i in d["scenes"][0]["nodes"] if i in gone]}],
           "nodes": nodes, "meshes": [mesh], "skins": [skin], "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(out)}]}
    while len(out) % 4: out.append(0)
    j = json.dumps(doc, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(out)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(out), b"BIN\0") + bytes(out))
    print("   %s %.0f KB" % (path.name, path.stat().st_size / 1024))
