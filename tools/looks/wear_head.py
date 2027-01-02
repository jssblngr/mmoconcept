"""What has to fit into a hat, a coif or a helm: the five faces of a body with their ears laid flat, and all of its hair drawn in,
as Face.tuck (game/face.gd) leaves them.

    q, hair = heads("elf_f")        # places all over the faces, and all over every hair, on the figure at rest
    middle, eye, k = middle_of("elf_f")  # the middle of the skull, the point between the eyes, and how large the head is (1: a Human man's)
"""
import json
import struct
from functools import lru_cache

import numpy as np

import wear as W
from face_bodies import BODIES as FACES
from lib import A


def opened(path):
    """What a .glb says of itself, and how to read a list of numbers in it."""
    data = path.read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    doc, base = json.loads(data[20:20 + size]), 28 + size

    def read(a, view, kind, n):
        v, t = doc["bufferViews"][view["bufferView"]], {5126: "<f4", 5123: "<u2", 5125: "<u4"}[kind]
        return np.frombuffer(data, t, a["count"] * n, base + v.get("byteOffset", 0) + view.get("byteOffset", 0)).reshape(-1, n)

    def rows(i):
        a = doc["accessors"][i]
        n = {"SCALAR": 1, "VEC3": 3}[a["type"]]
        out = read(a, a, a["componentType"], n).astype(float) if "bufferView" in a else np.zeros((a["count"], n))
        if "sparse" in a:          # A shape in which little moves says only what does (hair_shirt.py).
            few = a["sparse"]
            out[read(few, few["indices"], few["indices"]["componentType"], 1)[:, 0]] = read(few, few["values"], a["componentType"], n)
        return out
    return doc, rows


def drawn(path):
    """Places of the first mesh of a .glb with HoodTuck all the way, the same made even, and triangles."""
    doc, rows = opened(path)
    m = doc["meshes"][0]
    p = m["primitives"][0]
    names = m.get("extras", {}).get("targetNames", [])
    move = {n: rows(t["POSITION"]) for n, t in zip(names, p.get("targets", []))}
    q = rows(p["attributes"]["POSITION"]) + move.get("HoodTuck", 0)
    return q, q + move.get("Even", 0), rows(p["indices"]).astype(int).reshape(-1, 3)


def placed(body):
    """A new face rests on bones of its own, and in the game it hangs on the figure's: how far that moves it."""
    return np.array(W.stand(body)[4]["Head"], float) - np.array(FACES[body]["rest"]["Head"], float)


@lru_cache(None)
def heads(body):
    faces, hair = [], []
    told = json.loads((A / "faces" / (body + ".json")).read_text())
    for f in range(1, 6):
        q, _, t = drawn(A / "faces" / ("%s_%d.glb" % (body, f)))
        faces.append(W.sprinkle(q, t, size=.004)[0])
    hang = np.array(next((v["hang"] for v in told.values() if isinstance(v, dict) and "hang" in v), np.eye(4)[:3].ravel())).reshape(3, 4)
    for path in sorted((A / "hair").glob(body + "_*.glb")):
        if path.stem.split("_")[-1].isdigit():
            q, even, t = drawn(path)
            q = even @ hang[:, :3].T + hang[:, 3]
            hair.append(W.sprinkle(q, t, size=.006)[0])
    return np.concatenate(faces) + placed(body), np.concatenate(hair) + placed(body)


@lru_cache(None)
def middle_of(body):
    B = FACES[body]
    k = W.stand(body)[3]
    q = heads(body)[0]
    top = q[:, 1].max()
    crown = q[q[:, 1] > top - .05 * k]
    return crown.mean(0), np.array(B["eyes"]) + placed(body), top
