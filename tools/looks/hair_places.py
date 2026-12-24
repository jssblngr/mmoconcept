"""Where a hairstyle has room for something worn in it: over the brow, by the ear, at the knot, at the ends.

    python3 tools/looks/hair_places.py [human_f:22,24 ...]      # game/art/painted/ornaments/places.json

It feels round the finished pieces of hair_build.py for the outside of the hair, as they lie on the
painted skull and on the even one of the new faces. GIVES says which places a style has: what is not
there is not offered (game/ornament.gd goes()). Run hair_head.py bald first, as for the hair."""
import json, sys, time

from hair_styles import *
from hair_styles_women import *

PLACES = ART / "ornaments/places.json"
BODIES = ["human_f", "elf_f", "dwarf_f", "halfling_f", "zo_f"]
RING = 28          # points round the head

# What each style gives, and where it differs from the usual. brow: how far down from the crown the ring runs in
# front (less than 0: that far behind the hairline), at the sides and behind, and how far off the skull it may
# stand (hair that stands higher covers it). ear: which side (-1 her left, which the mirror shows), the way round, how
# far down. Two rows: how the flower looks out, a little forward, and how the head itself does.
USUAL = {"brow": (-.004, .108, .120, .030), "ear": (-1, 74, .112)}
GIVES = {22: {"brow": (), "ear": ()}, 24: {"brow": (), "ear": ()}, 36: {"ear": (-1, 62, .094)}}


class Feel:
    """The outside of the hair and of the head beneath, as one."""
    def __init__(self, g, style, even):
        from mathutils.bvhtree import BVHTree
        h = self.h = g.h; self.g = g; P, T, moved = hair(OUT / ("%s_%d.glb" % (g.body, style)), even); self.at = [(BVHTree.FromPolygons((h.C + (P - h.C) @ h.R.T / h.scale).tolist(), T.tolist()), 1.)]
        if even:          # every new face of this body, moved to where the hair lies
            for n, was in json.loads((ART / "faces" / (g.body + ".json")).read_text()).items():
                F, FT, *_ = read_glb(ART / "faces" / ("%s_%s.glb" % (g.body, n))); m = np.array(was.get("hang", [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0]), float).reshape(3, 4); X = (F - m[:, 3]) @ np.linalg.inv(m[:, :3]).T; self.at.append((BVHTree.FromPolygons((h.C + (X - h.C) @ h.R.T / h.scale).tolist(), FT.tolist()), 0.))
        else: self.at.append((BVHTree.FromPolygons(g.P.tolist(), g.solid_tris.tolist()), 0.))

    def out(self, az, rho, skin=False):
        """How far out from the middle of the head hair or skin reaches there."""
        from mathutils import Vector
        o, d = self.h.ray(np.array(float(az)), np.array(float(rho))); best = 0.
        for tree, is_hair in self.at:
            if skin and is_hair: continue
            q = tree.ray_cast(Vector(o + d * .30), Vector(-d), .30)
            if q[0] is not None: best = max(best, .30 - q[3])
        return best


def hair(path, even):
    """The points of a piece as they lie, on the painted skull or the even one."""
    d = path.read_bytes(); n = struct.unpack("<I", d[12:16])[0]; j = json.loads(d[20:20 + n]); blob = d[28 + n:]; p = j["meshes"][0]["primitives"][0]
    def get(i, kind="<f4", wide=3): a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; return np.frombuffer(blob, kind, a["count"] * wide, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, wide).astype(float)
    P = get(p["attributes"]["POSITION"]); T = get(p["indices"], "<u2", 1).astype(int).reshape(-1, 3); names = j["meshes"][0]["extras"]["targetNames"]
    if even and "Even" in names: P = P + get(p["targets"][names.index("Even")]["POSITION"])
    return P, T, names


def brow(f, front, side, back, most):
    """A ring round the head, close over the hair, as something stiff would lie: never following a dip."""
    g = f.g; az = -180 + 360. * np.arange(RING) / RING; a = np.abs(az); front = g.line(0.) + front if front < 0 else front; rho = front + (side - front) * step(0, 95, a) + (back - side) * step(85, 180, a)
    skin = np.array([f.out(q, r, True) for q, r in zip(az, rho)]); hair_ = np.array([max(f.out(q + da, r + dr) for da in (-4, 0, 4) for dr in (-.005, 0, .005)) for q, r in zip(az, rho)]); R = np.minimum(np.maximum(hair_, skin + .0015), skin + most)
    t = np.radians(az); x, z = np.sin(t) * R, -np.cos(t) * R; from scipy.spatial import ConvexHull
    H = ConvexHull(np.stack([x, z], 1)).equations; tight = np.min([-e[2] / np.maximum(e[0] * np.sin(t) - e[1] * np.cos(t), 1e-6) + 9. * (e[0] * np.sin(t) - e[1] * np.cos(t) <= 1e-6) for e in H], 0)          # stretched over the high places
    R = np.minimum(tight, R + .009); R = np.maximum(ndimage.gaussian_filter1d(R, .8, mode="wrap"), np.minimum(R, tight)); P = f.h.solid(az, rho, R + .0012)
    c = P.mean(0); up = np.cross(P[RING * 3 // 4] - P[RING // 4], P[RING // 2] - P[0]); up = unit(up * np.sign(up[1])); D = unit(np.roll(P, -1, 0) - np.roll(P, 1, 0)); N = unit(np.cross(up, D)); N *= np.sign(((P - c) * N).sum(1, keepdims=True)); lean = f.h.ray(az, rho)[1]; N = unit(N * .7 + lean * .3); return P, N


def ear(f, side, az, rho):
    """Where a stem goes in over the ear: the flower lies on the hair just before it."""
    g = f.g; rr = [f.out(side * (az + da), rho + dr) for da in (-14, -7, 0, 7, 14) for dr in (-.018, 0., .018)]; o, d = f.h.ray(np.array(side * float(az)), np.array(float(rho))); P = o + d * (np.percentile(rr, 50) - .003); return np.stack([P, P]), unit(np.stack([d + np.array([0, .24, -.50]), d]))


def find(body, styles):
    g = Groom(body, seed=1); out = {}
    for style in styles:
        t = time.time(); both = [Feel(g, style, e) for e in (False, True)]; row = {}
        for name, own in GIVES[style].items():
            fn = {"brow": brow, "ear": ear}[name]; (P, N), (P2, N2) = (fn(f, *(own or USUAL[name])) for f in both); P, N, P2, N2 = g.h.back(P), g.h.way(N), g.h.back(P2), g.h.way(N2)
            row[name] = [[round(float(x), 4) for x in (*p, *n, *q, *m)] for p, n, q, m in zip(P, N, P2, N2)]
        out[str(style)] = row; print(body, style, ", ".join(row), "%.1fs" % (time.time() - t), flush=True)
    return out, g.h.scale


if __name__ == "__main__":
    from hair_list import WEARS
    PLACES.parent.mkdir(exist_ok=True); had = json.loads(PLACES.read_text()) if PLACES.exists() else {}
    for a in sys.argv[1:] or BODIES:
        body, _, only = a.partition(":"); got, size = find(body, [int(x) for x in only.split(",")] if only else [s for s in sorted(WEARS[body]) if s in GIVES]); had.setdefault(body, {}).update(got); had[body]["size"] = round(size, 4)
    PLACES.write_text(json.dumps(had, separators=(",", ":"))); print("places.json %.0f KB" % (PLACES.stat().st_size / 1024))
