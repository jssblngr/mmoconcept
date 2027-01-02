"""The chins a beard is made for: the new faces of a body as so many maps of the one picture layout they share.

    from beard_chin import Chin;  c = Chin("dwarf_m")

A place on a face is a place in that picture, (across, up), 0 to 1, as in docs/art/looks/faces/README.md. at() gives it in
metres on the mean man, whose two sides are made alike, and shift() how far it is from there on one of them. So a beard is
grown once for a body, on a man with an even jaw, and then carried to every jaw. That man is the mean of the first FIVE and the chest
before him has the neck of whichever of those is thickest: faces added later are only carried to, and change no beard there is. The clothes are the figure's own, as the game
draws them under a new face.
"""
import json
import struct
from pathlib import Path

import numba
import numpy as np
from PIL import Image
from scipy import ndimage

from face_glb import meshes, surfaces

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "game/art/painted"
G = 512
FIVE = 5             # the faces there were when the beards were cut
MEN = {"human_m": "Human", "elf_m": "Alder", "halfling_m": "Halfling", "zo_m": "Knott", "dwarf_m": "Dwarf"}
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))


@numba.njit(cache=True)
def _raster(uv, p, out, seen):
    n = out.shape[0]
    for t in range(len(uv)):
        ax, ay = uv[t, 0]
        bx, by = uv[t, 1]
        cx, cy = uv[t, 2]
        d = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
        if abs(d) < 1e-9:
            continue
        for y in range(max(int(min(ay, by, cy)) - 1, 0), min(int(max(ay, by, cy)) + 2, n)):
            for x in range(max(int(min(ax, bx, cx)) - 1, 0), min(int(max(ax, bx, cx)) + 2, n)):
                qx, qy = x + .5 - ax, y + .5 - ay
                b, c = (qx * (cy - ay) - (cx - ax) * qy) / d, ((bx - ax) * qy - qx * (by - ay)) / d
                if b >= -1e-6 and c >= -1e-6 and b + c <= 1 + 1e-6:
                    seen[y, x] = True
                    for k in range(out.shape[2]):
                        out[y, x, k] = p[t, 0, k] * (1 - b - c) + p[t, 1, k] * b + p[t, 2, k] * c


def smooth_normals(p, t):
    key = np.unique(p.round(5), axis=0, return_inverse=True)[1].reshape(-1)
    n = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    out = np.zeros((key.max() + 1, 3))
    for k in range(3):
        np.add.at(out, key[t[:, k]], n)
    return unit(out)[key]


def chart(path):
    """One head as a picture of its places and one of which way they face, up the picture rather than down."""
    p, t, uv = surfaces(path)[0]
    q = np.zeros((G, G, 6))
    seen = np.zeros((G, G), bool)
    _raster((uv * [1, -1] + [0, 1])[t] * G, np.c_[p, smooth_normals(p, t)][t], q, seen)
    near = ndimage.distance_transform_edt(~seen, return_distances=False, return_indices=True)
    return q[near[0], near[1]], (p, t)


def read(path, name):
    """Places, triangles, picture corners, bones and weights of one named mesh in a .glb, on its skeleton at rest."""
    d = path.read_bytes()
    n = struct.unpack("<I", d[12:16])[0]
    j, blob = json.loads(d[20:20 + n]), d[28 + n:]
    kind = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}

    def get(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        dt = np.dtype(kind[a["componentType"]])
        at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        gap = v.get("byteStride", 0) or dt.itemsize * wide
        raw = np.frombuffer(blob, np.uint8, gap * (a["count"] - 1) + dt.itemsize * wide, at)
        x = np.lib.stride_tricks.as_strided(raw, (a["count"], dt.itemsize * wide), (gap, 1)).copy().view(dt).reshape(a["count"], wide)
        return x / np.iinfo(dt).max if a.get("normalized") else x
    node = next(x for x in j["nodes"] if x.get("name") == name and "mesh" in x) if name else next(x for x in j["nodes"] if "mesh" in x)
    prim = j["meshes"][node["mesh"]]["primitives"][0]
    at = prim["attributes"]
    skin = j["skins"][node["skin"]]
    return dict(p=get(at["POSITION"]).astype(float), t=get(prim["indices"]).astype(int).reshape(-1, 3), uv=get(at["TEXCOORD_0"]).astype(float) if "TEXCOORD_0" in at else None,
                joints=get(at["JOINTS_0"]).astype(int), weights=get(at["WEIGHTS_0"]).astype(float), names=[j["nodes"][k]["name"] for k in skin["joints"]],
                bind=get(skin["inverseBindMatrices"]).astype(float))


def clothes(body):
    """The figure without its painted head (face.gd headless()), and whatever was made good beneath it."""
    f = read(ART / (body + ".glb"), "Outfit")
    dots = np.asarray(Image.open(ART / "faces" / (body + "_cut.png")).convert("L"))
    at = (f["uv"][f["t"]].mean(1) * dots.shape[0]).astype(int).clip(0, dots.shape[0] - 1)
    f["t"] = f["t"][dots[at[:, 1], at[:, 0]] < 128]
    dense = np.zeros((len(f["p"]), len(f["names"])))
    np.add.at(dense, (np.arange(len(dense))[:, None], f["joints"]), f["weights"])
    p, t, w = f["p"], f["t"], dense
    more = ART / "faces" / (body + "_mend.glb")
    if more.exists():
        m = read(more, None)
        d2 = np.zeros((len(m["p"]), len(f["names"])))
        to = np.array([f["names"].index(n) for n in m["names"]])
        np.add.at(d2, (np.arange(len(d2))[:, None], to[m["joints"]]), m["weights"])
        p, t, w = np.vstack([p, m["p"]]), np.vstack([t, m["t"] + len(p)]), np.vstack([w, d2])
    return dict(p=p, t=t, w=w, names=f["names"], bind=f["bind"])


class Chin:
    def __init__(self, body):
        self.body = body
        self.faces = range(1, len(json.loads((ROOT / "game/data/guises.json").read_text())["faces"][body]) + 1)
        many = [chart(ART / "faces" / ("%s_%d.glb" % (body, k))) for k in self.faces]
        self.maps = [ndimage.gaussian_filter(m, (1.5, 1.5, 0)) for m, _ in many]
        self.heads = [h for _, h in many]
        mean = np.mean(self.maps[:FIVE], 0)
        # The middle of the head, and both sides made alike.
        self.mid = mean[int(.30 * G):int(.38 * G), G // 2 - 1:G // 2 + 1, 0].mean()
        other = mean[:, ::-1] * [-1, 1, 1, -1, 1, 1] + [2 * self.mid, 0, 0, 0, 0, 0]
        self.mean = (mean + other) / 2
        self.mean[..., 3:] = unit(self.mean[..., 3:])
        self.cloth = clothes(body)
        self._front()
        ear, chin = self.at((.749, .665))[0], self.at((.5, .324))[0]
        self.chin = chin
        # 1 for the Human man: how large this head is.
        self.size = float(np.hypot(*(ear - chin)[1:]) / .098)

    @staticmethod
    def _look(m, uv, order=1):
        uv = np.asarray(uv, float)
        i = [uv[..., 1].ravel() * G - .5, uv[..., 0].ravel() * G - .5]
        return np.stack([ndimage.map_coordinates(m[..., k], i, order=order, mode="nearest") for k in range(m.shape[-1])], -1).reshape(uv.shape[:-1] + (m.shape[-1],))

    def at(self, uv):
        """Where a place is on the mean man, and which way it faces."""
        q = self._look(self.mean, uv)
        return q[..., :3], unit(q[..., 3:])

    def shift(self, face, uv):
        """How far it is from there on one of the faces (from 1)."""
        return self._look(self.maps[face - 1][..., :3] - self.mean[..., :3], uv)

    def _front(self):
        """How far forward the clothes and the neck reach, over a grid of the chest: the shape a long beard lies on."""
        import bpy  # noqa: brings mathutils
        from mathutils import Vector
        from mathutils.bvhtree import BVHTree
        p, t = self.cloth["p"], self.cloth["t"]
        self.tree = BVHTree.FromPolygons(p.tolist(), t.tolist())
        chin = self.mean[int(.324 * G), G // 2, :3]
        # And whichever of the first five has the thickest neck.
        q, f, n = [p], [t], len(p)
        for hp, ht in self.heads[:FIVE]:
            q.append(hp), f.append(ht[(hp[ht][..., 1] < chin[1] - .022).all(1)] + n)
            n += len(hp)
        chest = BVHTree.FromPolygons(np.vstack(q).tolist(), np.vstack(f).tolist())
        self.cell = .005
        self.x0, self.y0 = self.mid - .20, chin[1] - .55
        nx, ny = 81, 124
        z = np.full((ny, nx), np.nan)
        for i in range(ny):
            for j in range(nx):
                hit = chest.ray_cast(Vector((self.x0 + j * self.cell, self.y0 + i * self.cell, chin[2] - .5)), Vector((0, 0, 1)), 1.)
                if hit[0] is not None:
                    z[i, j] = hit[0].z
        gone = np.isnan(z)
        near = ndimage.distance_transform_edt(gone, return_distances=False, return_indices=True)
        z = z[near[0], near[1]]
        # Evened out, and never behind the cloth it stands for.
        soft = ndimage.gaussian_filter(ndimage.minimum_filter(z, 3), 2.)
        self.front_map = np.minimum(soft, ndimage.gaussian_filter(z, .7))
        self.top = chin[1]

    def front(self, x, y):
        """How far forward (z, and forward is less) the chest reaches at a place across and up."""
        x, y = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float))
        return ndimage.map_coordinates(self.front_map, [(y.ravel() - self.y0) / self.cell, (x.ravel() - self.x0) / self.cell], order=1, mode="nearest").reshape(x.shape)


if __name__ == "__main__":
    for b in MEN:
        c = Chin(b)
        print(b, "size %.2f, middle %.4f, chin %s, chest 10 and 20 cm down: %s" % (c.size, c.mid, c.chin.round(3), (c.front(c.mid, c.chin[1] - np.array([.05, .1, .2, .3])) - c.chin[2]).round(3)))
        for n, uv in {"lip": (.5, .468), "corner": (.602, .425), "below": (.5, .366), "chin": (.5, .324), "under": (.5, .28), "jaw": (.683, .376), "angle": (.788, .502), "ear": (.749, .665), "cheek": (.68, .495), "throat": (.5, .211)}.items():
            p, m = c.at(uv)
            print("   %-7s" % n, ((p - c.chin) * 1000).round(0), m.round(2), "moves", np.ptp([c.shift(k, uv) for k in c.faces], 0).__mul__(1000).round(0))
