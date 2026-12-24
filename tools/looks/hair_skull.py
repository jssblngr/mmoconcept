"""A plain skull and a pair of ears to build the bald heads from.

    python3 tools/looks/hair_skull.py base.obj      # writes tools/looks/hair_skull.npz

base.obj is MakeHuman's base mesh, released CC0 by its authors (see
game/CREDITS.md). Only the back of the skull and one ear are used: the skull as
a hint of what lies under painted hair, the ear because no painted figure has a
whole one once its hair is lifted. Needs bpy, numpy and scipy.
"""
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent


def main(path):
    import bpy
    V, F, group = [], [], ""
    for line in open(path):
        if line.startswith("v "): V.append([float(x) for x in line.split()[1:4]])
        elif line.startswith("g "): group = line.split()[1]
        elif line.startswith("f ") and group == "body": F.append([int(x.split("/")[0]) - 1 for x in line.split()[1:]])
    V = np.array(V) * [-.1, .1, -.1]          # metres, facing -z
    head = [f for f in F if V[f][:, 1].mean() > .585]
    V = V - [0, .738, -.056]
    bpy.ops.wm.read_factory_settings(use_empty=True)

    def smooth(faces, levels, ratio=None):
        me = bpy.data.meshes.new("m"); me.from_pydata(V.tolist(), [], faces); me.update()
        o = bpy.data.objects.new("m", me); bpy.context.scene.collection.objects.link(o)
        s = o.modifiers.new("s", "SUBSURF"); s.levels = s.render_levels = levels
        t = o.modifiers.new("t", "TRIANGULATE")
        if ratio:
            d = o.modifiers.new("d", "DECIMATE"); d.ratio = ratio
        e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        P = np.array([v.co[:] for v in e.vertices]); T = np.array([p.vertices[:] for p in e.polygons])
        used, inv = np.unique(T, return_inverse=True)
        return P[used], inv.reshape(-1, 3)

    P, T = smooth(head, 0)
    # The ear stands off the skull: faces near it, well out to the side.
    def is_ear(f):
        c = V[f].mean(0)
        return c[0] > .058 and -.082 < c[1] < .022 and -.022 < c[2] < .060
    ear = [f for f in head if is_ear(f)]
    print("skull", len(T), "ear faces", len(ear))
    EP, ET = trim(*smooth(ear, 2))
    print("ear", len(ET))
    LP, LT = lighter(*trim(*smooth(ear, 2)), 290)
    shade = hollow(EP, ET, P, T)
    np.savez_compressed(HERE / "hair_skull.npz", skull=P.astype(np.float32), skull_tris=T.astype(np.int32),
        ear=EP.astype(np.float32), ear_tris=ET.astype(np.int32), ear_shade=shade.astype(np.float32),
        low=LP.astype(np.float32), low_tris=LT.astype(np.int32))
    print("low ear", len(LT))


def lighter(P, T, want):
    """Fewer triangles, keeping the rim and the folds."""
    import bpy
    me = bpy.data.meshes.new("e"); me.from_pydata(P.tolist(), [], T.tolist()); me.update()
    o = bpy.data.objects.new("e", me); bpy.context.scene.collection.objects.link(o)
    d = o.modifiers.new("d", "DECIMATE"); d.ratio = want / len(T)
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles()
    return np.array([v.co[:] for v in e.vertices]), np.array([t.vertices[:] for t in e.loop_triangles])


def trim(P, T):
    """Only the ear and a narrow ring of skin round it, seen from the side."""
    f, d = P[:, 2] - .002, -P[:, 1] - .031
    u = f * np.cos(.22) + d * np.sin(.22); v = -f * np.sin(.22) + d * np.cos(.22)
    near = np.sqrt(((u - .003) / .0235) ** 2 + ((v - .003) / .0400) ** 2)
    T = T[near[T].max(1) < 1]
    used, inv = np.unique(T, return_inverse=True)
    return P[used], inv.reshape(-1, 3)


def hollow(P, T, SP, ST, rays=96):
    """How open each point of the ear is to the light, 0 to 1."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromPolygons(P.tolist(), T.tolist())
    n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); N = np.zeros_like(P)
    for k in range(3): np.add.at(N, T[:, k], n)
    N /= np.linalg.norm(N, axis=1, keepdims=True)
    rng = np.random.default_rng(3); D = rng.normal(size=(rays, 3)); D /= np.linalg.norm(D, axis=1, keepdims=True)
    out = np.zeros(len(P))
    for i, (p, m) in enumerate(zip(P, N)):
        d = D + m * 1.02; d /= np.linalg.norm(d, axis=1, keepdims=True)
        o = Vector(p + m * .0004)
        out[i] = np.mean([tree.ray_cast(o, Vector(x), .03)[0] is None for x in d])
    return out


if __name__ == "__main__":
    main(sys.argv[1])
