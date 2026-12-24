"""The skull every face of a body shares, so that any hairstyle fits any face.

    python3 tools/looks/face_skull.py <folder of bald heads> human_m ...

The hair is cut to one bald head per body (tools/looks/hair_heads.py, <body>_bald.glb). This reads that head once
into people/<body>.npz: how far the skull stands from its middle, all round, with the ears smoothed away, and the
hairline. Flat places on a head are az, the way round in degrees (0 in front), and rho, how far down from the crown
in metres, exactly as the hair tools have them.
"""
import sys
from pathlib import Path

import numpy as np

from face_bodies import BODIES, measure, measured

HERE = Path(__file__).resolve().parent
TURN, DEEP, NA, NR = .14, .34, 360, 170


def axis(y, C, lean=.25):
    down = np.maximum(C[1] - y, 0)
    return np.stack([np.full_like(y, C[0]), np.minimum(y, C[1]), C[2] + lean * down], -1)


def flat(P, C, lean=.25):
    q = P - C
    h = P - axis(P[:, 1], C, lean)
    az = np.degrees(np.arctan2(h[:, 0], -h[:, 2]))
    el = np.arctan2(q[:, 1], np.hypot(q[:, 0], q[:, 2]))
    up = q[:, 1] > 0
    return az, np.where(up, (1 - el / (np.pi / 2)) * TURN, TURN - q[:, 1]), np.where(up, np.linalg.norm(q, axis=1), np.hypot(h[:, 0], h[:, 2]))


def ray(az, rho, C, lean=.25):
    a, up = np.radians(az), rho < TURN
    el = np.where(up, (1 - rho / TURN) * np.pi / 2, 0)
    d = np.stack([np.sin(a) * np.cos(el), np.sin(el), -np.cos(a) * np.cos(el)], -1)
    return axis(np.where(up, C[1], C[1] - (rho - TURN)), C, lean), d


class Skull:
    """even: with both its sides alike. The painted heads are lopsided and so are the skulls bent to meet them; a new
    face needn't be. The hair is then moved to match (move: a 3 x 4 matrix about C), as nearly as one move can."""
    def __init__(self, body, even=False):
        z = measured(body)
        self.C, self.R, self.line, self.ear = (z[k] for k in ("c", "r", "line", "ear"))
        self.scale, self.yaw = z.get("set", (1., 0.))
        self.move, self.own = np.eye(3, 4), self.R
        if even:
            self.R, self.move = z["even"], z["move"]

    def radius(self, az, rho):
        from scipy.ndimage import map_coordinates
        x = (np.asarray(az) + 180) / 360 * NA - .5
        return map_coordinates(self.R, [np.clip(np.asarray(rho) / DEEP * NR - .5, 0, NR - 1), x], order=1, mode="grid-wrap")

    def under(self, P):
        """Centimetres into the hair for places on the head, where the hair is once it is moved."""
        q = (np.asarray(P) - self.C - self.move[:, 3]) @ np.linalg.inv(self.move[:, :3]).T + self.C
        return self.inside(*flat(q, self.C)[:2])

    def edge(self, P, crown):
        """For places on a head with a bare crown: how far in centimetres from the nearest hair.
        crown: how far down from the top the hair begins, all round, as (degrees, metres); the hair tools' own line."""
        from scipy.spatial import cKDTree
        az, rho = (v.ravel() for v in np.meshgrid(-180 + (np.arange(NA) + .5) * 360 / NA, np.arange(.02, .24, .0015)))
        c = np.array(crown, float)
        c = np.concatenate([np.c_[-c[::-1, 0], c[::-1, 1]], c])
        hair = (self.inside(az, rho) > 0) & (np.abs(az) >= c[c[:, 0] > 0][0, 0]) & (rho > np.interp(az, c[:, 0], c[:, 1]))
        o, d = ray(az[hair], rho[hair], self.C)
        x = (az[hair] + 180) / 360 * NA - .5
        from scipy.ndimage import map_coordinates
        own = map_coordinates(self.own, [np.clip(rho[hair] / DEEP * NR - .5, 0, NR - 1), x], order=1, mode="grid-wrap")
        Q = o + d * own[:, None] - self.C
        Q = Q @ self.move[:, :3].T + self.move[:, 3] + self.C
        return cKDTree(Q).query(np.asarray(P), workers=-1)[0] * 100

    def inside(self, az, rho):
        """Centimetres into the hair from the hairline; negative on the face and neck."""
        a = np.r_[self.line[-1, 0] - 360, self.line[:, 0], self.line[0, 0] + 360]
        r = np.r_[self.line[-1, 1], self.line[:, 1], self.line[0, 1]]
        return (np.interp(az, a, r) - rho) * 100


def evened(k, swell=None):
    """The same skull with both sides alike, and the one move that brings hair cut for the old one on to it."""
    from scipy.interpolate import LinearNDInterpolator
    from scipy.ndimage import gaussian_filter
    az, rho = (v.ravel() for v in np.meshgrid(-180 + 360 * (np.arange(NA) + .5) / NA, DEEP * (np.arange(NR) + .5) / NR))
    o, d = ray(az, rho, k.C)
    into = k.inside(az, rho)
    hair = (into > -.6) & (rho < .235)
    P = o + d * k.R.ravel()[:, None] - k.C
    want = (k.R + k.R[:, ::-1]) / 2
    # Places near the hairline count most: that is where hair that stands off the skin would show.
    w = np.sqrt(np.sin(np.clip(rho / TURN, .02, 1) * np.pi / 2) * np.where(np.abs(into) < 1.5, 4, 1))[hair, None]
    Q = o + d * want.ravel()[:, None] - k.C
    a = np.c_[P[hair], np.ones(hair.sum())]
    X = np.linalg.lstsq(a * w, Q[hair] * w, rcond=None)[0]
    g = np.c_[P, np.ones(len(P))] @ X + k.C
    az2, rho2, r2 = flat(g, k.C)
    m = (rho2 < DEEP - .004) & (rho2 > .002)
    at = np.stack([np.concatenate([az2[m] - 360, az2[m], az2[m] + 360]), np.tile(rho2[m], 3) * 1000], 1)
    near = (at[:, 0] > -200) & (at[:, 0] < 200)
    moved = LinearNDInterpolator(at[near], np.tile(r2[m], 3)[near])(np.c_[az, rho * 1000]).reshape(k.R.shape)
    moved = np.where(np.isfinite(moved), moved, k.R)
    # Under the hair it may shrink from the bigger side as it likes. At the hairline it may swell a little on the smaller;
    # deeper in it may not, or the scalp comes through cornrows and locs. ("swell" in BODY: so much everywhere.)
    low = np.minimum(moved, moved[:, ::-1])
    deep = np.clip((into.reshape(k.R.shape) + .2) / 1.0, 0, 1)
    deep = deep * deep * (3 - 2 * deep)
    more = swell if swell is not None else .003 * (1 - deep) - .0007 * deep
    want = np.minimum((moved + moved[:, ::-1]) / 2, low + more)
    want = gaussian_filter(want, 2.5, mode=("nearest", "wrap"))
    want = (want + want[:, ::-1]) / 2
    off = (moved - want).ravel()[hair] * 1000
    print("   even skull: hair stands %.1f mm off it (5%% %.1f, 95%% %.1f); near the hairline 5%% %.1f, 95%% %.1f" % (np.median(off), *np.percentile(off, [5, 95]), *np.percentile((moved - want).ravel()[hair & (np.abs(into) < 1.5)] * 1000, [5, 95])))
    return want.astype(np.float32), X.T


def read(folder, body, spec):
    import bpy  # noqa: F401  (brings mathutils)
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    sys.path.insert(0, str(HERE))
    from face_glb import meshes
    parts = meshes(Path(folder) / (body + "_bald.glb"))
    P, T, n = [], [], 0
    for _, p, t in parts[:2]:
        P.append(p), T.append(t + n)
        n += len(p)
    # As the hair tools work on it: turned to face straight ahead, and as big as a Human's.
    a, scale = np.radians(spec.get("yaw", 0.)), spec.get("scale", 1.)
    turn = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    P = [spec["c"] + (p - spec["c"]) @ turn.T / scale for p in P]
    tree = BVHTree.FromPolygons(np.concatenate(P).tolist(), np.concatenate(T).tolist())
    C = np.array(spec["c"], float)
    lean = spec.get("lean", .25)
    az, rho = np.meshgrid(-180 + 360 * (np.arange(NA) + .5) / NA, DEEP * (np.arange(NR) + .5) / NR)
    o, d = ray(az.ravel(), rho.ravel(), C, lean)
    far = .30
    r = np.full(len(o), np.nan)
    for k in range(len(o)):
        hit = tree.ray_cast(Vector(o[k] + d[k] * far), Vector(-d[k]), far)[0]
        if hit is not None:
            r[k] = np.linalg.norm(np.array(hit) - o[k])
    r = r.reshape(NR, NA)
    # Not the ears, nor cloth beside the neck.
    ear = spec.get("ear") or BODIES[body]["ear"]        # the hair tools kept the Elves' own ears, and give no place for one
    off = np.zeros(r.shape, bool)
    for side in (-1, 1):
        off |= ((az - side * (ear[0] + 7)) / (27 + 700 * ear[4])) ** 2 + ((rho - ear[1] - .004 + ear[4]) / (.046 * ear[2] ** 2 + ear[4])) ** 2 < 1
    known = np.isfinite(r) & ~off & (r < .125)
    from scipy.ndimage import distance_transform_edt, gaussian_filter
    wide = np.concatenate([r, r, r], 1)
    k3 = np.concatenate([known] * 3, 1)
    near = distance_transform_edt(~k3, return_distances=False, return_indices=True)
    fill = wide[near[0], near[1]]
    for _ in range(400):
        fill = np.where(k3, wide, gaussian_filter(fill, 2.0, mode="nearest"))
    if ear[4]:       # a pointed ear leaves a wide hole to fill, and its rim must not show
        fill = gaussian_filter(fill, 1.6, mode="nearest")
    out = fill[:, NA:2 * NA]
    return dict(c=C, r=out.astype(np.float32), line=np.array(spec["line"], float), ear=np.array(ear, float), set=np.array([scale, spec.get("yaw", 0.)]))


if __name__ == "__main__":
    import importlib.util
    folder = Path(sys.argv[1])
    s = importlib.util.spec_from_file_location("hair_heads", folder / "hair_heads.py")
    heads = importlib.util.module_from_spec(s)
    s.loader.exec_module(heads)
    for body in sys.argv[2:]:
        got = read(folder, body, heads.HEADS[body])
        k = Skull.__new__(Skull)
        k.C, k.R, k.line, k.ear = got["c"], got["r"], got["line"], got["ear"]
        got["even"], got["move"] = evened(k, BODIES[body].get("swell"))
        measure(body, **got)
        print(body, "skull", got["r"][0].mean().round(4), "brow", got["r"][40, NA // 2].round(4), "back", got["r"][60, 0].round(4))
