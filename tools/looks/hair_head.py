"""The bald heads: every haired painted figure with a clean skull under its hair.

    python3 tools/looks/hair_head.py map human_m ...    # flat maps to draw a hairline on
    python3 tools/looks/hair_head.py bald human_m ...   # <body>_bald.glb and its scalp picture

A head is measured in its own flat coordinates: az, the way round (0 is where the
face looks, degrees), and rho, how far down from the crown (metres: over the
skull as far as the level of C, then straight down the neck). HEADS holds, for
each body, the centre, the skull that fits inside the hair, and the outline
drawn by eye round the face and ears that stay as painted. Everything outside it
is taken off and replaced by one smooth shell that meets the painted skin edge
to edge, coloured by carrying the painted skin on across it.
Needs numpy, scipy, Pillow and bpy.
"""
import json, struct, sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage, sparse
from scipy.sparse.linalg import spsolve
from scipy.spatial import Delaunay, cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import painted_masks as pm

GAME = Path(__file__).resolve().parents[2] / "game"
ART = GAME / "art/painted"
OUT = ART / "hair"
TURN = .14      # rho at the level of C
DEEP = .34      # rho at the bottom of the map
NA, NR = 720, 340

from hair_heads import HEADS

step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


class Head:
    def __init__(self, body):
        self.body = body
        self.spec = s = HEADS[body]
        self.uv, self.J, self.W, self.tris, self.bones, self.P = pm.load(ART / (body + ".glb"))
        self.pic = np.asarray(Image.open(ART / (body + "_color.jpg")).convert("RGB")).astype(np.float32) / 255
        self.C = np.array(s["c"], float)
        # Every head is worked on facing straight ahead and as big as a human's, then put back.
        a = np.radians(s.get("yaw", 0.)); self.scale = s.get("scale", 1.)
        self.R = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
        self.P = self.C + (self.P - self.C) @ self.R.T / self.scale
        self.lean = s.get("lean", .25)
        self.N, self.tuck, self.has_tuck = extras(body, len(self.P)); self.N = self.N @ self.R.T; self.tuck = self.tuck @ self.R.T / self.scale
        self.head = (self.W * (self.J == self.bones.index("Head"))).sum(1)

    def back(self, P):
        """Points of the worked head, put back on the figure."""
        return self.C + (np.asarray(P) - self.C) @ self.R * self.scale

    def way(self, V):
        """Directions, likewise."""
        return np.asarray(V) @ self.R

    # ---- flat coordinates
    def axis(self, y):
        """The middle of the head, then of the neck, at a height."""
        down = np.maximum(self.C[1] - y, 0)
        return np.stack([np.full_like(y, self.C[0]), np.maximum(y, 0) * 0 + np.minimum(y, self.C[1]) , self.C[2] + self.lean * down], -1)

    def flat(self, P):
        P = np.asarray(P, float)
        q = P - self.C
        up = q[..., 1] > 0
        A = self.axis(P[..., 1])
        h = P - A
        flat_r = np.hypot(h[..., 0], h[..., 2])
        az = np.degrees(np.arctan2(h[..., 0], -h[..., 2]))
        el = np.arctan2(q[..., 1], np.hypot(q[..., 0], q[..., 2]))
        rho = np.where(up, (1 - el / (np.pi / 2)) * TURN, TURN - q[..., 1])
        r = np.where(up, np.linalg.norm(q, axis=-1), flat_r)
        return az, rho, r

    def ray(self, az, rho):
        """Where a flat point's ray starts and which way it looks out."""
        a = np.radians(az)
        up = rho < TURN
        el = np.where(up, (1 - rho / TURN) * np.pi / 2, 0)
        d = np.stack([np.sin(a) * np.cos(el), np.sin(el), -np.cos(a) * np.cos(el)], -1)
        y = np.where(up, self.C[1], self.C[1] - (rho - TURN))
        o = self.axis(y)
        return o, d

    def solid(self, az, rho, r):
        o, d = self.ray(np.asarray(az, float), np.asarray(rho, float))
        return o + d * np.asarray(r)[..., None]

    # ---- maps
    def grid(self):
        az = -180 + 360 * (np.arange(NA) + .5) / NA
        rho = DEEP * (np.arange(NR) + .5) / NR
        return np.meshgrid(az, rho)

    def scan(self, P=None, tris=None, uv=None):
        """Outermost surface on the map: colour (given uv, or for the figure itself), radius, NaN where nothing is."""
        import bpy
        from mathutils import Vector
        from mathutils.bvhtree import BVHTree
        if P is None:
            P, uv, tris = self.P, self.uv, self.tris[self.head[self.tris].mean(1) > .02]
        own = uv is not None
        tree = BVHTree.FromPolygons(P.tolist(), tris.tolist())
        AZ, RHO = self.grid()
        o, d = self.ray(AZ, RHO)
        R = np.full((NR, NA), np.nan); UV = np.zeros((NR, NA, 2))
        far = .5
        for i in range(NR):
            for j in range(NA):
                hit = tree.ray_cast(Vector(o[i, j] + d[i, j] * far), Vector(-d[i, j]), far)
                if hit[0] is None:
                    continue
                R[i, j] = far - hit[3]
                if own:
                    f = tris[hit[2]]
                    UV[i, j] = bary(np.array(hit[0]), P[f]) @ uv[f]
        if not own:
            return R
        color = look(self.pic, UV); self.seen = UV          # where on the figure's pictures each place is
        color[np.isnan(R)] = 0
        return color, R

    def rings(self, name):
        """The outlines drawn in hair_heads.py with their corners rounded."""
        out = []
        for ring in self.spec.get(name, []):
            g = np.array(ring, float)
            for _ in range(3):
                n = np.roll(g, -1, 0)
                g = np.stack([g * .75 + n * .25, g * .25 + n * .75], 1).reshape(-1, 2)
            out.append(g)
        return out

    def polygon(self, name):
        """A hand-drawn outline as a map mask. Points may run past +-180."""
        AZ, RHO = self.grid()
        out = np.zeros((NR, NA), bool)
        for ring in self.rings(name):
            for shift in (-360, 0, 360):
                im = Image.new("L", (NA * 2, NR * 2)); dr = ImageDraw.Draw(im)
                dr.polygon([((a + shift + 180) / 360 * NA * 2, r / DEEP * NR * 2) for a, r in ring], fill=255)
                out |= np.asarray(im.resize((NA, NR), Image.BOX)) > 127
        return out

    def inside(self, name, az, rho):
        """How far inside an outline each point is, in metres (negative outside)."""
        from matplotlib.path import Path as P2
        S = np.array([.085 * np.pi / 180, 1.0])       # degrees to metres at ear height
        best = np.full(np.shape(az), -1.0)
        for g in self.rings(name):
            for shift in (-360, 0, 360):
                v = (g + [shift, 0]) * S
                p = np.stack([az, rho], -1).reshape(-1, 2) * S
                a, b = v, np.roll(v, -1, 0)
                e = b - a
                t = np.clip(((p[:, None] - a) * e).sum(-1) / ((e * e).sum(-1) + 1e-12), 0, 1)
                dist = np.sqrt((((a + t[..., None] * e) - p[:, None]) ** 2).sum(-1)).min(1)
                ins = P2(v).contains_points(p)
                best = np.maximum(best, np.where(ins, dist, -dist).reshape(np.shape(az)))
        return best


def extras(body, count):
    """What painted_masks.load leaves out: normals and the hood's tuck."""
    d = (ART / (body + ".glb")).read_bytes(); n = struct.unpack("<I", d[12:16])[0]
    doc = json.loads(d[20:20 + n]); blob = d[28 + n:]
    part = doc["meshes"][[x for x in doc["nodes"] if x.get("name") == "Outfit"][0]["mesh"]]["primitives"][0]
    def vec(i):
        a = doc["accessors"][i]; out = np.zeros((a["count"], 3), np.float32)
        def raw(view, off, kind, wide, num):
            v = doc["bufferViews"][view]
            return np.frombuffer(blob, kind, wide * num, v.get("byteOffset", 0) + off).reshape(num, wide)
        if "bufferView" in a: out = raw(a["bufferView"], a.get("byteOffset", 0), "<f4", 3, a["count"]).copy()
        if "sparse" in a:
            s = a["sparse"]; kind = {5121: "u1", 5123: "<u2", 5125: "<u4"}[s["indices"]["componentType"]]
            at = raw(s["indices"]["bufferView"], s["indices"].get("byteOffset", 0), kind, 1, s["count"])[:, 0]
            out[at] = raw(s["values"]["bufferView"], s["values"].get("byteOffset", 0), "<f4", 3, s["count"])
        return out.astype(float)
    has = "targets" in part
    return vec(part["attributes"]["NORMAL"]), vec(part["targets"][0]["POSITION"]) if has else np.zeros((count, 3)), has


def look(im, uv):
    """The picture at uv, blended between its four nearest dots."""
    n = im.shape[0]
    p = np.clip(uv * n - .5, 0, n - 1.001)
    i = p.astype(int); f = p - i
    x, y, fx, fy = i[..., 0], i[..., 1], f[..., :1], f[..., 1:]
    return ((im[y, x] * (1 - fx) + im[y, x + 1] * fx) * (1 - fy) + (im[y + 1, x] * (1 - fx) + im[y + 1, x + 1] * fx) * fy)


def bary(p, tri):
    a, b, c = tri
    v0, v1, v2 = b - a, c - a, p - a
    d00, d01, d11, d20, d21 = v0 @ v0, v0 @ v1, v1 @ v1, v2 @ v0, v2 @ v1
    den = d00 * d11 - d01 * d01 + 1e-20
    v, w = (d11 * d20 - d01 * d21) / den, (d00 * d21 - d01 * d20) / den
    return np.array([1 - v - w, v, w])


def draw_map(body, folder):
    h = Head(body)
    color, R = h.scan()
    np.savez_compressed(folder / ("map_%s.npz" % body), color=color, R=R)
    k = 3
    big = Image.fromarray((color * 255).astype(np.uint8)).resize((NA * k, NR * k), Image.LANCZOS)
    dr = ImageDraw.Draw(big)
    for a in range(-180, 181, 15):
        x = (a + 180) / 360 * NA * k
        dr.line([(x, 0), (x, NR * k)], fill=(255, 255, 0) if a % 90 == 0 else (120, 120, 60)); dr.text((x + 2, 2), str(a), fill=(255, 255, 0))
    for m in range(0, 340, 20):
        y = m / 1000 / DEEP * NR * k
        dr.line([(0, y), (NA * k, y)], fill=(0, 200, 200) if m == 140 else (70, 110, 110)); dr.text((2, y + 1), "%.2f" % (m / 1000), fill=(0, 255, 255))
    for name, tint in (("keep", (0, 255, 0)), ("skin", (255, 0, 255)), ("ears", (0, 160, 255))):
        for ring in h.rings(name):
            for s in (-360, 0, 360):
                dr.line([((a + s + 180) / 360 * NA * k, r / DEEP * NR * k) for a, r in ring], fill=tint, width=3)
    big.save(folder / ("map_%s.png" % body))


if __name__ == "__main__":
    what, bodies = sys.argv[1], sys.argv[2:]
    if what == "map":
        for b in bodies:
            draw_map(b, Path.cwd())
    if what == "bald":
        import hair_bald
        for b in bodies:
            hair_bald.bald(b)
