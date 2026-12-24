"""Writes one skinned piece the way the painted hoods are written: loose joints named as the body's bones are."""
import json
import struct

import numpy as np


def write(path, name, places, tris, uv, normal, tangent, head, rest, tuck=None):
    """uv, normal and tangent are per corner; head is how much each vertex follows the Head bone (the others, Chest).
    rest: where those two bones are at rest on its body (face_bodies.py). tuck: how far each vertex goes to make room
    for a raised hood, as a shape called HoodTuck."""
    corner = np.c_[tris.reshape(-1, 1), np.round(uv.reshape(-1, 2), 5), tangent.reshape(-1, 4)[:, 3:]]
    _, first, index = np.unique(corner, axis=0, return_index=True, return_inverse=True)
    index = index.reshape(-1)
    # Keep the order corners are met in, so neighbours stay neighbours.
    order = np.argsort(first)
    place = np.empty(len(order), int)
    place[order] = range(len(order))
    index, first = place[index], first[order]
    v = tris.reshape(-1)[first]
    # Normals are smooth already; tangents are shared by the corners that meet.
    tan = np.stack([np.bincount(index, tangent.reshape(-1, 4)[:, k], len(first)) for k in range(3)], 1)
    tan = np.c_[tan / np.maximum(np.linalg.norm(tan, axis=1), 1e-9)[:, None], tangent.reshape(-1, 4)[first, 3]]
    data = {
        "POSITION": (places[v].astype("<f4"), "VEC3", 5126),
        "NORMAL": (normal.reshape(-1, 3)[first].astype("<f4"), "VEC3", 5126),
        "TANGENT": (tan.astype("<f4"), "VEC4", 5126),
        "TEXCOORD_0": ((uv.reshape(-1, 2)[first] * [1, -1] + [0, 1]).astype("<f4"), "VEC2", 5126),
        "JOINTS_0": (np.tile(np.array([0, 1, 0, 0], np.uint8), (len(v), 1)), "VEC4", 5121),
        "WEIGHTS_0": (np.c_[1 - head[v], head[v], 0 * head[v], 0 * head[v]].astype("<f4"), "VEC4", 5126),
    }
    blob, views, acc, at = b"", [], [], {}

    def put(a, kind, comp, target=None, bounds=False):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4)
        raw = a.tobytes()
        view = {"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw)}
        if target:
            view["target"] = target
        views.append(view)
        blob += raw
        e = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": kind}
        if bounds:
            e["min"], e["max"] = a.min(0).tolist(), a.max(0).tolist()
        acc.append(e)
        return len(acc) - 1
    for k, (a, kind, comp) in data.items():
        at[k] = put(a, kind, comp, 34962, k == "POSITION")
    shapes, names = {}, {}
    if tuck is not None:
        shapes = {"targets": [{"POSITION": put(tuck[v].astype("<f4"), "VEC3", 5126, 34962, True)}]}
        names = {"weights": [0.0], "extras": {"targetNames": ["HoodTuck"]}}
    faces = put(index.astype("<u2"), "SCALAR", 5123, 34963)
    joints = list(rest)
    bind = []
    for j in joints:
        m = np.eye(4)
        m[3, :3] = -np.array(rest[j])
        bind.append(m)
    inverse = put(np.array(bind).reshape(-1, 16).astype("<f4"), "MAT4", 5126)
    doc = {
        "asset": {"version": "2.0", "generator": "tools/looks/face_build.py"}, "scene": 0, "scenes": [{"nodes": [3]}],
        "nodes": [{"name": j, "translation": list(rest[j])} for j in joints] + [{"name": name, "mesh": 0, "skin": 0}, {"name": name + "Rig", "children": [0, 1, 2]}],
        "meshes": [{"name": name, "primitives": [{"attributes": at, "indices": faces, "material": 0, **shapes}], **names}],
        "materials": [{"name": "Skin", "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": .85}}],
        "skins": [{"joints": [0, 1], "inverseBindMatrices": inverse}],
        "bufferViews": views, "accessors": acc, "buffers": [{"byteLength": len(blob)}],
    }
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text
                     + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


def surfaces(path):
    """Places, triangles and picture corners of everything in a .glb that has a picture."""
    return [(p, t, uv) for _, p, t, uv in meshes(path, True) if uv is not None]


def meshes(path, pictured=False):
    """Names, places and triangles of everything drawn in a .glb."""
    data = path.read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    doc, base = json.loads(data[20:20 + size]), 28 + size
    out = []

    def rows(i):
        a = doc["accessors"][i]
        v = doc["bufferViews"][a["bufferView"]]
        t = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}[a["componentType"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        w = np.dtype(t).itemsize * n
        step = v.get("byteStride", 0) or w
        at = base + v.get("byteOffset", 0) + a.get("byteOffset", 0)
        raw = np.frombuffer(data, np.uint8, step * (a["count"] - 1) + w, at)
        return np.lib.stride_tricks.as_strided(raw, (a["count"], w), (step, 1)).copy().view(t).reshape(-1, n)
    for m in doc["meshes"]:
        for p in m["primitives"]:
            one = (m["name"], rows(p["attributes"]["POSITION"]).astype(float), rows(p["indices"]).astype(int).reshape(-1, 3))
            uv = p["attributes"].get("TEXCOORD_0")
            out.append(one + (None if uv is None else rows(uv).astype(float),) if pictured else one)
    return out


def skinned(path, name, places, tris, uv, normal, joints, weights, names, rest):
    """A piece that any of the figure's bones may carry, up to four to a place, all of it per vertex and as the game has
    it. names: all the bones, rest: where each is at rest."""
    used = np.unique(joints[weights > 0])
    slot = np.zeros(len(names), int)
    slot[used] = range(len(used))
    data = (("POSITION", places.astype("<f4"), "VEC3", 5126), ("NORMAL", normal.astype("<f4"), "VEC3", 5126), ("TEXCOORD_0", uv.astype("<f4"), "VEC2", 5126),
            ("JOINTS_0", np.where(weights > 0, slot[joints], 0).astype("u1"), "VEC4", 5121), ("WEIGHTS_0", weights.astype("<f4"), "VEC4", 5126))
    blob, views, acc, at = b"", [], [], {}

    def put(a, kind, comp, bounds=False):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes})
        blob += a.tobytes()
        acc.append({"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": kind, **({"min": a.min(0).tolist(), "max": a.max(0).tolist()} if bounds else {})})
        return len(acc) - 1
    for key, a, kind, comp in data:
        at[key] = put(a, kind, comp, key == "POSITION")
    faces = put(tris.reshape(-1).astype("<u2"), "SCALAR", 5123)
    bind = np.tile(np.eye(4, dtype="<f4"), (len(used), 1, 1))
    for i, j in enumerate(used):
        bind[i, 3, :3] = -np.array(rest[names[j]])
    binds = put(bind.reshape(-1, 16), "MAT4", 5126)
    nodes = [{"name": names[j], "translation": [float(v) for v in rest[names[j]]]} for j in used] + [{"name": name, "mesh": 0, "skin": 0}]
    doc = {"asset": {"version": "2.0", "generator": "tools/looks"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes,
           "meshes": [{"name": name, "primitives": [{"attributes": at, "indices": faces}]}], "skins": [{"joints": list(range(len(used))), "inverseBindMatrices": binds}],
           "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
