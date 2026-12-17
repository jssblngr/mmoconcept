"""Geometry helpers for the fine-detail character trial (tools/fine.py). NumPy only.

Clothing here is built as grids of rings wrapped around the posed body, so
every piece has an even quad mesh and a plain rectangle of the atlas: across
the cloth is U, down it is V. The painters in tools/finepaint.py work in that
rectangle, which is why a trim band can follow a hem exactly.

Angles around the body: 0 is the front, pi/2 the character's right (+X), pi
the back.
"""

import numpy as np

from bodies import BONES

B = {n: i for i, n in enumerate(BONES)}
ATLAS = 2048


def smooth(x, a, b):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def unit_rows(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def lerp(a, b, t):
    return a + (b - a) * t


def blur_wrap(x, k, axis, wrap):
    """Box-smooth k times along an axis, wrapping or holding the ends."""
    x = np.asarray(x, float)
    for _ in range(k):
        if wrap:
            x = (np.roll(x, 1, axis) + 2 * x + np.roll(x, -1, axis)) / 4
        else:
            a = np.swapaxes(x, 0, axis)
            pad = np.concatenate([a[:1], a, a[-1:]])
            x = np.swapaxes((pad[:-2] + 2 * pad[1:-1] + pad[2:]) / 4, 0, axis)
    return x


def rect_uv(rect, s, t):
    """Atlas UV (V up, as Blender has it) of a place in a pixel rectangle.
    s runs left to right and t top to bottom, both 0..1."""
    x0, y0, w, h = rect
    return np.stack([(x0 + np.asarray(s) * w) / ATLAS, 1 - (y0 + np.asarray(t) * h) / ATLAS], -1)


class Part:
    """A mesh with one atlas UV and one set of bone weights per vertex.

    `twin` marks a mirrored copy that shares its atlas rectangle with the
    original: it is left out when contact shadow is baked into the atlas.
    """

    def __init__(self, name, twin=False):
        self.name, self.twin = name, twin
        self.points, self.faces, self.uv, self.weights = [], [], [], []
        self.n = 0

    def add(self, points, faces, uv, weights):
        points = np.asarray(points, float).reshape(-1, 3)
        base = self.n
        self.points.append(points)
        self.uv.append(np.asarray(uv, float).reshape(-1, 2))
        weights = np.asarray(weights, float)
        self.weights.append(np.broadcast_to(weights, (len(points), len(BONES))) if weights.ndim == 1
                            else weights.reshape(-1, len(BONES)))
        self.faces.extend([[base + i for i in f] for f in faces])
        self.n += len(points)
        return base

    def grid(self, p, uv, weights, inside=None, flip=False, skip=None):
        """A sheet of quads from rows x cols points. `inside` is a point the
        sheet faces away from; without it, `flip` chooses the facing. `skip`
        is a rows-1 x cols-1 mask of quads to leave out."""
        rows, cols = p.shape[:2]
        if inside is not None:
            a, b = p[:-1, :-1], p[1:, 1:]
            n = np.cross(p[:-1, 1:] - a, p[1:, :-1] - a)
            flip = ((n * ((a + b) / 2 - inside)).sum(-1)).sum() < 0
        faces = []
        for r in range(rows - 1):
            for c in range(cols - 1):
                if skip is not None and skip[r, c]:
                    continue
                q = [r * cols + c, r * cols + c + 1, (r + 1) * cols + c + 1, (r + 1) * cols + c]
                faces.append(q[::-1] if flip else q)
        return self.add(p, faces, uv, weights)

    def arrays(self):
        return (np.concatenate(self.points), self.faces, np.concatenate(self.uv), np.concatenate(self.weights))

    def mirrored(self, name=None):
        """The same piece on the other side of the body, sharing its UVs."""
        out = Part(name or self.name + "L", True)
        p, faces, uv, w = self.arrays()
        swap = [BONES.index(n[:-1] + ("L" if n[-1] == "R" else "R")) if n[-1] in "LR" and n[:-1] in
                ("Thigh", "Shin", "Boot", "Arm", "Elbow", "Hand") else i for i, n in enumerate(BONES)]
        out.add(p * [-1, 1, 1], [f[::-1] for f in faces], uv, w[:, swap])
        return out

    def triangles(self):
        return sum(len(f) - 2 for f in self.faces)


def convex_hull(pts):
    """Andrew's monotone chain. Counter-clockwise, no repeated end."""
    pts = np.unique(np.round(pts, 6), axis=0)
    if len(pts) < 3:
        return pts
    pts = pts[np.lexsort((pts[:, 1], pts[:, 0]))]

    def half(seq):
        out = []
        for q in seq:
            while len(out) >= 2 and (out[-1][0] - out[-2][0]) * (q[1] - out[-2][1]) \
                    - (out[-1][1] - out[-2][1]) * (q[0] - out[-2][0]) <= 0:
                out.pop()
            out.append(q)
        return out[:-1]

    return np.array(half(pts) + half(pts[::-1]))


def ray_hull(hull, d):
    """Distance from the origin to a convex outline along each unit direction."""
    a, e = hull, np.roll(hull, -1, 0) - hull
    den = d[:, None, 0] * e[None, :, 1] - d[:, None, 1] * e[None, :, 0]
    den = np.where(np.abs(den) < 1e-12, 1e-12, den)
    t = (a[:, 0] * e[:, 1] - a[:, 1] * e[:, 0])[None] / den
    s = (a[None, :, 0] * d[:, None, 1] - a[None, :, 1] * d[:, None, 0]) / den
    ok = (t > 0) & (s >= -1e-6) & (s <= 1 + 1e-6)
    return np.where(ok, t, np.inf).min(1)


class Cloud:
    """The posed body as a dense set of points with their bone weights."""

    def __init__(self, body):
        ids = sorted({i for f in body.groups["body"] for i in body.faces[f][1]})
        index = {v: k for k, v in enumerate(ids)}
        p, w = body.points[ids], body.bone_weights[ids]
        quads = np.array([[index[i] for i in body.faces[f][1]] for f in body.groups["body"]
                          if len(body.faces[f][1]) == 4])
        # Face centres and edge middles close the gaps between vertices.
        extra = [p[quads].mean(1)] + [(p[quads[:, k]] + p[quads[:, (k + 1) % 4]]) / 2 for k in range(4)]
        extra_w = [w[quads].mean(1)] + [(w[quads[:, k]] + w[quads[:, (k + 1) % 4]]) / 2 for k in range(4)]
        self.p = np.concatenate([p] + extra)
        self.w = np.concatenate([w] + extra_w)
        col = lambda *names: sum(self.w[:, B[n]] for n in names)  # noqa: E731
        self.arm = {k: col("Arm" + k, "Elbow" + k, "Hand" + k) for k in "LR"}
        self.leg = {k: col("Thigh" + k, "Shin" + k, "Boot" + k) for k in "LR"}
        self.arms = self.arm["L"] + self.arm["R"]
        self.legs = self.leg["L"] + self.leg["R"]
        self.head = self.w[:, B["Head"]]
        self.trunk = (self.arms < .5) & (self.head < .6)

    def ring(self, centre, normal, e1, band, angles, mask=None, recentre=True):
        """The convex outline of the body where a plane cuts it.

        Returns the centre used and the radius along each angle, measured in
        the plane from e1 toward normal x e1. A cloth drawn on that outline
        spans the hollows as real cloth does.
        """
        p = self.p if mask is None else self.p[mask]
        normal = normal / np.linalg.norm(normal)
        e1 = e1 - normal * e1.dot(normal)
        e1 /= np.linalg.norm(e1)
        e2 = np.cross(normal, e1)
        rel = p - centre
        near = np.abs(rel @ normal) < band
        if near.sum() < 3:
            return centre, np.full(len(angles), np.nan), e1, e2
        q = np.column_stack([rel[near] @ e1, rel[near] @ e2])
        hull = convex_hull(q)
        shift = np.zeros(2)
        if recentre:
            shift = (hull.max(0) + hull.min(0)) / 2
        d = np.column_stack([np.cos(angles), np.sin(angles)])
        r = ray_hull(hull - shift, d)
        return centre + e1 * shift[0] + e2 * shift[1], r, e1, e2

    def weights_at(self, q, mask=None, k=6):
        """Bone weights of the body under each point."""
        p, w = (self.p, self.w) if mask is None else (self.p[mask], self.w[mask])
        out = np.zeros((len(q), w.shape[1]))
        for a in range(0, len(q), 256):
            d = np.linalg.norm(p[None] - q[a:a + 256, None], axis=2)
            i = np.argpartition(d, k, 1)[:, :k]
            near = np.take_along_axis(d, i, 1)
            g = 1 / (near + 2e-3) ** 2
            out[a:a + 256] = (w[i] * g[..., None]).sum(1) / g.sum(1, keepdims=True)
        return prune(out)

    def nearest(self, q, mask=None):
        """Distance from each point to the body."""
        p = self.p if mask is None else self.p[mask]
        out = np.zeros(len(q))
        for a in range(0, len(q), 256):
            out[a:a + 256] = np.linalg.norm(p[None] - q[a:a + 256, None], axis=2).min(1)
        return out


def prune(w, most=4):
    """At most four bones a vertex, normalised."""
    w = np.array(w, float)
    keep = np.argsort(-w, 1)[:, :most]
    mask = np.zeros_like(w, bool)
    np.put_along_axis(mask, keep, True, 1)
    w[~mask] = 0
    w[w < .02] = 0
    return w / np.maximum(w.sum(1, keepdims=True), 1e-9)


def around(n, start=0.0, closed=True):
    """n + 1 angles round the body from `start`, the last meeting the first."""
    return start + np.linspace(0, 2 * np.pi, n + 1)


def direction(a):
    """Unit vector at angle a round the body: 0 front, pi/2 the right."""
    a = np.asarray(a, float)
    return np.stack([np.sin(a), np.cos(a), np.zeros_like(a)], -1)


def tube(centres, radii, e1, e2, angles):
    """Points of a tube: one ring per centre. radii is rings x angles; e1 and
    e2 are either one frame or one per ring."""
    e1, e2 = np.broadcast_to(e1, centres.shape), np.broadcast_to(e2, centres.shape)
    c, s = np.cos(angles), np.sin(angles)
    return centres[:, None] + radii[..., None] * (c[None, :, None] * e1[:, None] + s[None, :, None] * e2[:, None])


def box(c, size, uv, weights, part):
    """An axis-aligned block, every face on one texel patch."""
    c, h = np.asarray(c, float), np.asarray(size, float) / 2
    corners = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) * h + c
    faces = [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
    part.add(corners, faces, np.broadcast_to(uv, (8, 2)), weights)


def frame_of(axis, side=(1, 0, 0)):
    """Two unit vectors across an axis, the first nearest `side`."""
    axis = np.asarray(axis, float) / np.linalg.norm(axis)
    e1 = np.asarray(side, float) - axis * np.dot(side, axis)
    e1 /= np.linalg.norm(e1)
    return axis, e1, np.cross(axis, e1)
