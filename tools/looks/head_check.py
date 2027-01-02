"""How far a face comes out through what is worn on the head: python3 tools/looks/head_check.py zo_m [plate_helm ...]

Helm, coif and hat are made round the first five faces of a body (wear_head.py). A later face has to fit in them as they are:
look at it in each, and run this, which finds what a picture from one side does not show. Needs bpy, as the builders do.

    python3 tools/looks/head_check.py zo_m plate_helm --ease    # and moves the plate out over what came through

Easing is for a millimetre or two. More than that is a face that is too wide for its people.
"""
import json
import struct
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
    found = []
    for path in sorted((A / "faces").glob(body + "_[1-9].glb")):
        v = drawn(path)[0] + placed(body)
        worst, where, many = 0, None, 0
        out = []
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
                out.append((p, r - far))
                if r - far > worst:
                    worst, where = r - far, p
        if many:
            print("%s on %s: %d places outside, %.1f mm at most, at %s" % (item, path.stem, many, worst * 1000, np.round(where, 3)), flush=True)
        found += out
    print("%s %s looked at" % (body, item), flush=True)
    return found


def ease(body, item, found, over=.0015, wide=.030):
    """Moves the plates straight out, as far as the face came through and a little more, and less and less round about. Both sides alike."""
    path = A.parent / "worn" / item / (body + ".glb")
    data = bytearray(path.read_bytes())
    size = struct.unpack("<I", data[12:16])[0]
    doc, base = json.loads(data[20:20 + size]), 28 + size
    a = doc["accessors"][doc["meshes"][0]["primitives"][0]["attributes"]["POSITION"]]
    v = doc["bufferViews"][a["bufferView"]]
    assert a["componentType"] == 5126 and v.get("byteStride", 12) == 12
    q = np.frombuffer(data, "<f4", a["count"] * 3, base + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, 3)
    p = q.astype(float)
    mid = (p.max(0) + p.min(0)) / 2
    move = np.zeros(len(p))
    for at, deep in found:
        for side in (1, -1):
            far = np.linalg.norm(p - at * [side, 1, 1], axis=1)
            move = np.maximum(move, (deep + over) * np.exp(-(far / wide) ** 2))
    move[move < 1e-5] = 0
    way = (p - mid) * [1, 0, 1]
    way /= np.maximum(np.linalg.norm(way, axis=1), 1e-9)[:, None]
    new = (p + way * move[:, None]).astype("<f4")
    # In place, so that nothing else in the file is touched. What lay within its bounds may now stand a hair outside them.
    start = base + v.get("byteOffset", 0) + a.get("byteOffset", 0)
    data[start:start + new.nbytes] = new.tobytes()
    a["min"], a["max"] = new.min(0).tolist(), new.max(0).tolist()
    head = json.dumps(doc, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    body_of = bytes(data[20 + size:])
    path.write_bytes(data[:8] + struct.pack("<I", 20 + len(head) + len(body_of)) + struct.pack("<I", len(head)) + data[16:20] + head + body_of)
    print("%s %s: %d places moved, %.1f mm at most" % (body, item, (move > 0).sum(), move.max() * 1000), flush=True)


if __name__ == "__main__":
    import bpy  # noqa: brings mathutils
    args = [a for a in sys.argv[1:] if a != "--ease"]
    for item in args[1:] or ITEMS:
        found = outside(args[0], item)
        if found and "--ease" in sys.argv:
            ease(args[0], item, found)
            outside(args[0], item)
