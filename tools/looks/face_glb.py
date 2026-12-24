"""Writes one skinned piece the way the painted hoods are written: loose joints named as the body's bones are."""
import json
import struct

import numpy as np

# Where the painted man's two bones rest (game/art/painted/human_m.glb).
REST = {"Chest": (0.0, 1.0921545, 0.0027481), "Head": (0.0, 1.5730705, 0.0243588)}


def write(path, name, places, tris, uv, normal, tangent, head, rest=REST):
    """uv, normal and tangent are per corner; head is how much each vertex follows the Head bone (the rest, Chest)."""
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
        "meshes": [{"name": name, "primitives": [{"attributes": at, "indices": faces, "material": 0}]}],
        "materials": [{"name": "Skin", "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": .85}}],
        "skins": [{"joints": [0, 1], "inverseBindMatrices": inverse}],
        "bufferViews": views, "accessors": acc, "buffers": [{"byteLength": len(blob)}],
    }
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text
                     + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


def meshes(path):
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
            out.append((m["name"], rows(p["attributes"]["POSITION"]).astype(float), rows(p["indices"]).astype(int).reshape(-1, 3)))
    return out
