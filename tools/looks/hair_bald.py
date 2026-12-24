"""Builds a clean bald head. Called by hair_head.py, which explains the maps."""
import json, struct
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
        self.R = np.load(cache) if cache.exists() else self.scan(self.S, self.ST)
        np.save(cache, self.R)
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
        s = h.spec.get("scale", 1.)
        d3 = np.array([(p[0] - s) / .03, (p[1] - s) / .04, (p[2] - s) / .05, p[3] / .010, p[4] / .010, p[5] / .006]) * .7
        return np.concatenate([d1, d2, d3])
    s = h.spec.get("scale", 1.)
    fit = least_squares(miss, [s, s, s, 0, 0, 0], diff_step=.01, max_nfev=6)
    print("   skull fit", fit.x.round(3), "cost %.2f" % fit.cost)
    f = shaped(fit.x)
    prior = f(AZ / 57.3 * .08, RHO)
    return np.where(np.isnan(prior), ndimage.generic_filter(np.nan_to_num(prior), np.max, 9), prior)


def cut(h, sd):
    """Take off every triangle outside the outline, splitting those across it.
    Returns points (as mixes of old vertices), triangles and the cut's edges."""
    P, T = h.P, h.tris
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


def bald(body):
    print(body)
    h = Head(body); plain = Plain()
    color, R = h.scan()
    AZ, RHO = h.grid()
    sd = h.inside("keep", AZ, RHO)
    known = ~np.isnan(R)
    strip = (sd > .0) & (sd < h.spec.get("strip", .009)) & known
    R0 = np.where(known, R, .06)
    # ---- shape: MakeHuman's skull, bent smoothly onto the painted skin
    prior = skull(h, R0, strip, (sd < -.004) & known, plain)
    r = prior + fill(R0 - prior, strip, 1.2e-5)
    r = np.where(sd > .009, R0, r)
    hair_gap = (R0 - r)[(sd < -.01) & known & (RHO < .2)]
    print("   hair stands %.1f mm off the skull, %.0f%% under it" % (np.median(hair_gap) * 1e3, (hair_gap < 0).mean() * 100))
    # ---- colour: the skin's own, carried on
    soft = np.zeros_like(color); w = ndimage.gaussian_filter(strip.astype(float), 4, mode=("nearest", "wrap"))
    for c in range(3):
        soft[..., c] = ndimage.gaussian_filter(np.where(strip, color[..., c], 0), 4, mode=("nearest", "wrap")) / np.maximum(w, 1e-6)
    crown = np.median(color[strip & (RHO < .15)], 0) if "tone" not in h.spec else np.array(h.spec["tone"])
    base = crown + fill(np.where(strip[..., None], soft - crown, 0), strip, .0016, smooth=False)
    fine = fill(np.where(strip[..., None], color - soft, 0), strip, .6, smooth=False)
    far = np.maximum(-sd, 0)
    # ---- cut the figure
    az, rho, rad = h.flat(h.P)
    vs = h.inside("keep", az, rho)
    keep, made, edges = cut(h, vs)
    a, b, wa, wb = (np.array(x) for x in zip(*made)); a = a.astype(int); b = b.astype(int)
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
    from matplotlib.path import Path as P2
    raz, rrho, rr = h.flat(P[ring]); edge2 = disc(raz, rrho)
    gap = h.spec.get("gap", .0125)
    gx, gy = np.meshgrid(np.arange(-.34, .34, gap), np.arange(-.34, .34, gap * .866)); gx = gx + (np.arange(gx.shape[0]) % 2)[:, None] * gap / 2
    g = np.stack([gx.ravel(), gy.ravel()], -1)
    path = P2(edge2)
    g = g[path.contains_points(g)]; g = g[cKDTree(edge2).query(g)[0] > gap * .55]
    pts = np.vstack([edge2, g]); tri = Delaunay(pts).simplices
    tri = tri[path.contains_points(pts[tri].mean(1))]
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
    SUV = .5 + pts / REACH * .5
    # Painted skin and shell share their normals along the join.
    both = SN[:m] + N[ring]; both /= np.linalg.norm(both, axis=1, keepdims=True); SN[:m] = both
    same = {}
    for k, v in enumerate(ring): same[at[v]] = both[k]
    for v in range(n0, len(P)):
        if at[v] in same: N[v] = same[at[v]]
    # ---- the scalp picture
    q = (np.stack(np.meshgrid(np.arange(SIDE), np.arange(SIDE)), -1) + .5) / SIDE
    paz, prho = undisc((q - .5) * 2 * REACH)
    inside = np.clip(prho, 0, DEEP - .001)
    skin = sample(base, paz, inside); near = sample(np.where(sd > 0, 0, far), paz, inside)
    grain = mottle((SIDE, SIDE), 7)
    pic = skin * (1 + grain * step(0, .02, near))[..., None] + sample(fine, paz, inside)
    # ---- ears
    sets = [(S, tri, SN, SUV, WS, np.zeros_like(S))]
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
            flat = h.solid(eaz[idx], erho[idx], sample(r, eaz[idx], erho[idx]) + .0005 + (hi[idx]) * .22)
            sets.append((V[idx], T2, EN, U2, we, flat - V[idx]))
            # paint it: this head's skin at the root, open or hollow, red where it is thin
            f, d, hi = ear_frame(plain, EP); _, eaz, erho = seat(h, r, side, f, d, hi)
            root = look(pic, .5 + disc(eaz, erho) / REACH * .5)
            mid = sample(base, np.array([side * (h.spec["ear"][0] - 26)]), np.array([h.spec["ear"][1]]))[0]
            k = step(.001, .006, hi)[:, None]
            warm = np.array(h.spec.get("ear_warm", (1.06, .86, .80)))
            lit = (.36 + .74 * shade ** .8)[:, None]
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
    dark = h.spec.get("dim", 1.)
    OUT.mkdir(exist_ok=True)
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
    np.savez_compressed(Path("/tmp") / ("hair_%s_skull.npz" % body), r=r, sd=sd, tone=mid if "ear" in h.spec else crown)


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
