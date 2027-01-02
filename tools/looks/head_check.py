"""How far a face comes out through what is worn on the head: python3 tools/looks/head_check.py zo_m [plate_helm ...]

Helm, coif and hat are made round the first five faces of a body (wear_head.py). A later face has to fit in them as they are:
look at it in each, and run this, which finds what a picture from one side does not show. Needs bpy, as the builders do.
"""
import sys

import numpy as np

from wear_head import A, drawn, placed

ITEMS = ["plate_helm", "mail_coif", "felt_hat"]


def outside(body, item):
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    q, _, t = drawn(A.parent / "worn" / item / (body + ".glb"))
    plates = BVHTree.FromPolygons(q.tolist(), t.tolist())
    mid = (q.max(0) + q.min(0)) / 2
    for path in sorted((A / "faces").glob(body + "_[1-9].glb")):
        v = drawn(path)[0] + placed(body)
        worst, where, many = 0, None, 0
        for p in v:
            way = Vector((p[0] - mid[0], 0, p[2] - mid[2]))
            r = way.length
            if r < .02:
                continue
            way.normalize()
            start = at = Vector((mid[0], p[1], mid[2]))
            far = 0
            for _ in range(8):          # the outermost plate that way
                hit = plates.ray_cast(at, way)[0]
                if hit is None:
                    break
                far, at = (hit - start).length, hit + way * 1e-4
            if far and r > far:
                many += 1
                if r - far > worst:
                    worst, where = r - far, p
        if many:
            print("%s on %s: %d places outside, %.1f mm at most, at %s" % (item, path.stem, many, worst * 1000, np.round(where, 3)), flush=True)
    print("%s %s looked at" % (body, item), flush=True)


if __name__ == "__main__":
    import bpy  # noqa: brings mathutils
    for item in sys.argv[2:] or ITEMS:
        outside(sys.argv[1], item)
