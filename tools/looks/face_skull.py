"""The skull every face of a body shares, so that any hairstyle fits any face.

    python3 tools/looks/face_skull.py <folder of bald heads> human_m ...

The hair is cut to one bald head per body (tools/looks/hair_heads.py, <body>_bald.glb). This reads that head once
into face_skulls.npz: how far the skull stands from its middle, all round, with the ears smoothed away, and the
hairline. Flat places on a head are az, the way round in degrees (0 in front), and rho, how far down from the crown
in metres, exactly as the hair tools have them.
"""
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
FILE = HERE / "face_skulls.npz"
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
    def __init__(self, body):
        z = np.load(FILE, allow_pickle=False)
        self.C, self.R, self.line, self.ear = (z[body + "_" + k] for k in ("c", "r", "line", "ear"))
        self.scale, self.yaw = z[body + "_set"] if body + "_set" in z else (1., 0.)

    def radius(self, az, rho):
        from scipy.ndimage import map_coordinates
        x = (np.asarray(az) + 180) / 360 * NA - .5
        return map_coordinates(self.R, [np.clip(np.asarray(rho) / DEEP * NR - .5, 0, NR - 1), x], order=1, mode="grid-wrap")

    def inside(self, az, rho):
        """Centimetres into the hair from the hairline; negative on the face and neck."""
        a = np.r_[self.line[-1, 0] - 360, self.line[:, 0], self.line[0, 0] + 360]
        r = np.r_[self.line[-1, 1], self.line[:, 1], self.line[0, 1]]
        return (np.interp(az, a, r) - rho) * 100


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
    ear = spec["ear"]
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
    kept = dict(np.load(FILE)) if FILE.exists() else {}
    for body in sys.argv[2:]:
        got = read(folder, body, heads.HEADS[body])
        kept.update({body + "_" + k: v for k, v in got.items()})
        print(body, "skull", got["r"][0].mean().round(4), "brow", got["r"][40, NA // 2].round(4), "back", got["r"][60, 0].round(4))
    np.savez_compressed(FILE, **kept)
