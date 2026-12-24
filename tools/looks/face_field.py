"""Finely divided heads and the bridge between places on them and dots in the picture."""
import os

import numba
import numpy as np
from scipy.spatial import cKDTree

import face_mesh as M
import face_shape as S

SIZE = int(os.environ.get("FACES_SIZE", 2048))


def fine(points, tag=None):
    """Blender's smooth subdivision of the shared quads: places, quads and picture corners."""
    import bpy
    L = M.build()
    path = M.CACHE / ("fine_%s.npz" % tag) if tag else None
    if path and path.exists():
        z = np.load(path)
        return z["p"], z["q"], z["uv"]
    me = bpy.data.meshes.new("f")
    me.from_pydata(points.tolist(), [], L["quads"].tolist())
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", L["uv"].astype(np.float32).ravel())
    ob = bpy.data.objects.new("f", me)
    bpy.context.scene.collection.objects.link(ob)
    md = ob.modifiers.new("s", "SUBSURF")
    md.levels = md.render_levels = M.FINE
    md.uv_smooth = "NONE"
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    m = ev.to_mesh()
    p = np.zeros(len(m.vertices) * 3, np.float32)
    m.vertices.foreach_get("co", p)
    q = np.zeros(len(m.loops), np.int32)
    m.loops.foreach_get("vertex_index", q)
    uv = np.zeros(len(m.loops) * 2, np.float32)
    m.uv_layers[0].data.foreach_get("uv", uv)
    out = p.reshape(-1, 3).astype(np.float64), q.reshape(-1, 4), uv.reshape(-1, 4, 2).astype(np.float64)
    ev.to_mesh_clear()
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    if path:
        np.savez(path, p=out[0], q=out[1], uv=out[2])
    return out


@numba.njit(cache=True)
def _raster(uv, size, tri, wa, wb):
    for t in range(uv.shape[0]):
        ax, ay, bx, by, cx, cy = uv[t, 0, 0], uv[t, 0, 1], uv[t, 1, 0], uv[t, 1, 1], uv[t, 2, 0], uv[t, 2, 1]
        d = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
        if abs(d) < 1e-12:
            continue
        x0, x1 = max(int(min(ax, bx, cx) - .5), 0), min(int(max(ax, bx, cx) + .5), size - 1)
        y0, y1 = max(int(min(ay, by, cy) - .5), 0), min(int(max(ay, by, cy) + .5), size - 1)
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                px, py = x + .5 - ax, y + .5 - ay
                b = (px * (cy - ay) - (cx - ax) * py) / d
                c = ((bx - ax) * py - px * (by - ay)) / d
                if b >= -.001 and c >= -.001 and b + c <= 1.001:
                    tri[y, x], wa[y, x], wb[y, x] = t, b, c


def triangles(q):
    return np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])


class Dots:
    """Every painted dot of the picture: which fine triangle it is on, and where."""
    def __init__(self, q, uv, size=SIZE):
        self.size = size
        self.tris = triangles(q)
        t = np.concatenate([uv[:, [0, 1, 2]], uv[:, [0, 2, 3]]]).copy()
        t[..., 1] = 1 - t[..., 1]
        tri = np.full((size, size), -1, np.int32)
        a, b = np.zeros((size, size), np.float32), np.zeros((size, size), np.float32)
        _raster(t * size, size, tri, a, b)
        self.hit = tri >= 0
        self.y, self.x = np.nonzero(self.hit)
        self.v = self.tris[tri[self.hit]]
        b1, c1 = a[self.hit], b[self.hit]
        self.w = np.stack([1 - b1 - c1, b1, c1], 1)

    def of(self, values):
        """Bring something known at the fine vertices to the dots."""
        got = values[self.v]
        return (got * (self.w if got.ndim == 2 else self.w[..., None])).sum(1)

    def picture(self, values, fill=True):
        """Dots back to a picture, spread outward past the edges of each patch."""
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


def normals(p, q):
    n = np.cross(p[q[:, 2]] - p[q[:, 0]], p[q[:, 3]] - p[q[:, 1]])
    out = np.zeros_like(p)
    for i in range(4):
        for a in range(3):
            out[:, a] += np.bincount(q[:, i], n[:, a], len(p))
    return out / np.maximum(np.linalg.norm(out, axis=1), 1e-12)[:, None]


_grad = np.array([[1, 1, 0], [-1, 1, 0], [1, -1, 0], [-1, -1, 0], [1, 0, 1], [-1, 0, 1], [1, 0, -1], [-1, 0, -1],
                  [0, 1, 1], [0, -1, 1], [0, 1, -1], [0, -1, -1]], np.float64)


@numba.njit(parallel=True, cache=True)
def _perlin(p, perm, grad):
    out = np.empty(len(p))
    for k in numba.prange(len(p)):
        i = np.floor(p[k])
        f = p[k] - i
        s = f * f * f * (f * (f * 6 - 15) + 10)
        v = 0.
        for c in range(8):
            dx, dy, dz = c & 1, (c >> 1) & 1, (c >> 2) & 1
            h = perm[(perm[(perm[(int(i[0]) + dx) & 255] + int(i[1]) + dy) & 255] + int(i[2]) + dz) & 255] % 12
            g = grad[h]
            v += ((s[0] if dx else 1 - s[0]) * (s[1] if dy else 1 - s[1]) * (s[2] if dz else 1 - s[2])
                  * (g[0] * (f[0] - dx) + g[1] * (f[1] - dy) + g[2] * (f[2] - dz)))
        out[k] = v
    return out


def noise(p, size, seed=0, octaves=1, rough=.5):
    """Smooth lumps about `size` centimetres across, roughly -1 to 1."""
    out, amp, total = 0, 1., 0
    for o in range(octaves):
        r = np.random.default_rng(seed * 31 + o)
        perm = r.permutation(256).astype(np.int64)
        out = out + amp * _perlin(np.ascontiguousarray(p / size * 2 ** o + r.uniform(0, 99, 3)), perm, _grad)
        total += amp
        amp *= rough
    return out / total * 1.7


def cells(p, size, seed=0, k=2):
    """Distances to the nearest scattered points, in units of `size`: pores, cracks between skin cells, freckles."""
    lo, hi = p.min(0) - size, p.max(0) + size
    r = np.random.default_rng(seed)
    # Only scatter near the surface.
    grid = np.unique(np.floor((p[::7] - lo) / size).astype(np.int64), axis=0)
    pts = np.concatenate([(grid + r.random(grid.shape)) * size + lo for _ in range(1)])
    d, i = cKDTree(pts).query(p, k=k, workers=-1)
    return d / size, i


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bump(d, w):
    return np.exp(-(d / w) ** 2)


def spline(points, n=120):
    """A smooth line through the points."""
    from scipy.interpolate import CubicSpline
    p = np.array(points, float)
    if len(p) == 2:
        return p[0] + (p[1] - p[0]) * np.linspace(0, 1, n)[:, None]
    t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    return CubicSpline(t / t[-1], p)(np.linspace(0, 1, n))
