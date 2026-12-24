"""Writes a Fen's head for the game: as face_glb.py writes the others', but hung on four bones, since a Fen's ears move."""
import json
import struct

import numpy as np


def write(path, places, tris, uv, normal, tangent, weights, rest, tuck):
    """uv, normal and tangent are per corner. weights: for each place, how much it follows each bone of `rest`, in that
    order. rest: the bones' places at rest on the figure. tuck: how far each place goes to make room for a raised hood."""
    corner = np.c_[tris.reshape(-1, 1), np.round(uv.reshape(-1, 2), 5), np.round(normal.reshape(-1, 3), 2), tangent.reshape(-1, 4)[:, 3:]]
    _, first, index = np.unique(corner, axis=0, return_index=True, return_inverse=True)
    index = index.reshape(-1)
    order = np.argsort(first)                                      # neighbours stay neighbours
    place = np.empty(len(order), int)
    place[order] = range(len(order))
    index, first = place[index], first[order]
    v = tris.reshape(-1)[first]
    tan = np.stack([np.bincount(index, tangent.reshape(-1, 4)[:, k], len(first)) for k in range(3)], 1)
    tan = np.c_[tan / np.maximum(np.linalg.norm(tan, axis=1), 1e-9)[:, None], tangent.reshape(-1, 4)[first, 3]]
    w = weights[v] / weights[v].sum(1)[:, None]
    joints = np.tile(np.arange(4, dtype=np.uint8), (len(v), 1))
    joints[w <= 0] = 0                                             # a bone that does nothing is written as the first
    data = {
        "POSITION": (places[v].astype("<f4"), "VEC3", 5126),
        "NORMAL": (normal.reshape(-1, 3)[first].astype("<f4"), "VEC3", 5126),
        "TANGENT": (tan.astype("<f4"), "VEC4", 5126),
        "TEXCOORD_0": ((uv.reshape(-1, 2)[first] * [1, -1] + [0, 1]).astype("<f4"), "VEC2", 5126),
        "JOINTS_0": (joints, "VEC4", 5121),
        "WEIGHTS_0": (w.astype("<f4"), "VEC4", 5126),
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
    shape = {"targets": [{"POSITION": put(tuck[v].astype("<f4"), "VEC3", 5126, 34962, True)}]}
    faces = put(index.astype("<u2"), "SCALAR", 5123, 34963)
    names = list(rest)
    bind = []
    for j in names:
        m = np.eye(4)
        m[3, :3] = -np.array(rest[j])
        bind.append(m)
    inverse = put(np.array(bind).reshape(-1, 16).astype("<f4"), "MAT4", 5126)
    n = len(names)
    doc = {
        "asset": {"version": "2.0", "generator": "tools/looks/fen_build.py"}, "scene": 0, "scenes": [{"nodes": [n + 1]}],
        "nodes": [{"name": j, "translation": list(rest[j])} for j in names] + [{"name": "Face", "mesh": 0, "skin": 0}, {"name": "FaceRig", "children": list(range(n + 1))}],
        "meshes": [{"name": "Face", "primitives": [{"attributes": at, "indices": faces, "material": 0, **shape}], "weights": [0.0], "extras": {"targetNames": ["HoodTuck"]}}],
        "materials": [{"name": "Skin", "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": .85}}],
        "skins": [{"joints": list(range(n)), "inverseBindMatrices": inverse}],
        "bufferViews": views, "accessors": acc, "buffers": [{"byteLength": len(blob)}],
    }
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text
                     + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    return len(first), len(index) // 3
