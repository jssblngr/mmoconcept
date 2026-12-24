"""Gives the Human man's figure the belly of somebody who sits all day (Chum).

    python3 tools/looks/belly.py        # writes game/art/painted/heavy_m.glb and its cape's net

The bones, the clips and the clothes' places in the pictures stay as they are, so it needs no pictures of its own. Only
what the body carries is pushed out: most at the belt, more to the front than to the sides, and nothing on the arms.
Needs NumPy.
"""
import json

import numpy as np

import face_imports
from child import ART, MAN, Numbers, read, save

HEAVY = "heavy_m"
WAIST, FRONT, SIDE = 1.085, .082, .026        # how high it is widest, and how far it stands out there, in metres


def out(p):
    """Which way and how far each place goes. The front is -z."""
    way = p * [1, 0, 1] - [0, 0, .012]
    way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-6)
    up = p[:, 1] - WAIST
    high = np.exp(-(up / np.where(up > 0, .190, .125)) ** 2)
    return way * ((SIDE + FRONT * np.clip(-way[:, 2], 0, 1) ** 1.4) * high)[:, None]


def facing(p, tris):
    """Smooth normals, with the corners that share a place taken together."""
    _, same = np.unique(p.round(5), axis=0, return_inverse=True)
    same = same.reshape(-1)
    flat = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]])
    n = np.stack([np.bincount(same[tris].reshape(-1), np.repeat(flat[:, k], 3), same.max() + 1) for k in range(3)], 1)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    return n[same]


def main():
    doc, blob = read(ART / (MAN + ".glb"))
    names = [doc["nodes"][j]["name"] for j in doc["skins"][0]["joints"]]
    limb = np.array([n[:-1].rstrip("0123456789") in ("Arm", "Elbow", "Roll", "Hand", "Thumb", "Index", "Middle", "Ring", "Little", "Shin", "Boot") or n == "Head" for n in names])
    for mesh in doc["meshes"]:
        mesh.pop("weights", None), mesh.pop("extras", None)
        for part in mesh["primitives"]:
            part.pop("targets", None)
    part = doc["meshes"][0]["primitives"][0]
    at = part["attributes"]
    place, normal = Numbers(doc, blob, at["POSITION"]), Numbers(doc, blob, at["NORMAL"])
    joints, weights = Numbers(doc, blob, at["JOINTS_0"]).get().astype(int), Numbers(doc, blob, at["WEIGHTS_0"]).get().astype(float)
    weights /= weights.sum(1, keepdims=True)
    tris = Numbers(doc, blob, part["indices"]).get().reshape(-1, 3).astype(int)
    p, was = place.get(), None
    was = facing(p, tris)
    p = p + out(p) * (1 - (weights * limb[joints]).sum(1))[:, None]
    n = normal.get() + facing(p, tris) - was
    place.put(p)
    normal.put(n / np.linalg.norm(n, axis=1, keepdims=True))
    net = json.loads((ART / (MAN + "_cape_net.json")).read_text())
    rest = np.array(net["rest"])
    rest += out(rest)
    net["rest"] = rest.round(5).tolist()
    nodes = {x["name"]: x for x in doc["nodes"] if x.get("name", "").startswith("Drape")}
    bind = Numbers(doc, blob, doc["skins"][0]["inverseBindMatrices"])
    m = bind.get()
    for i, q in enumerate(rest):
        name = "Drape%d_%d" % divmod(i, net["rows"])
        nodes[name]["translation"] = q.tolist()
        m[names.index(name), 12:15] = -q
    bind.put(m)
    (ART / (HEAVY + "_cape_net.json")).write_text(json.dumps(net))
    save(ART / (HEAVY + ".glb"), doc, blob)
    if not (ART / (HEAVY + ".glb.import")).exists():
        (ART / (HEAVY + ".glb.import")).write_text(face_imports.like(MAN + ".glb"))
    print(HEAVY, "stands out by up to %.0f mm" % (np.linalg.norm(out(p), axis=1).max() * 1000))


if __name__ == "__main__":
    main()
