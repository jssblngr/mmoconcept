"""What a collar has inside a jaw is left out.

    python3 tools/looks/wear_jaw.py [garments]    # of the garments there are (wear.py does the same as it makes one)

A Dwarf man's chin hangs down in front of his collars (under.py SUNK), and some of them stand up inside it. Nobody sees that as long
as he stands still, but at a run head and chest go different ways and a rim came through his chin. So whatever lies inside the jaw
of every one of his faces isn't there. Of a stiff ring round the neck, as the plate's is, nothing stays that goes into it: it would
be left in splinters. Only triangles go: what there is of a garment stays as it was made.
"""
import json
import struct
import sys

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

import under
from face_glb import surfaces
from lib import A
from under_neck import head_of, struck

WIDE = 75            # How far round from the front a jaw goes, in degrees. Behind that come the ears, which nothing is inside of.
DEEP = {"leather_chest": -.003}          # How far in a corner has to be, if not a millimetre. That collar runs along the narrowest chin.
STIFF = {"plate_chest", "requited_chest"}


def rings(v, t, turn, near):
    """Which triangles are of a piece that goes round the neck from one side of the jaw to the other."""
    one = np.unique(np.round(v, 5), axis=0, return_inverse=True)[1].reshape(-1)[t]
    m = one.max() + 1
    piece = connected_components(coo_matrix((np.ones(3 * len(t)), (one.ravel(), np.roll(one, -1, 1).ravel())), (m, m)), directed=False)[1][one[:, 0]]
    out = np.zeros(len(t), bool)
    for n in np.unique(piece[near[t].any(1)]):
        way = turn[np.unique(t[piece == n])][near[np.unique(t[piece == n])]]
        if way.min() < -40 and way.max() > 40:
            out |= piece == n
    return out


def swallowed(name, body, v, t):
    """Which triangles t of something worn lie inside the jaw, whichever face it is."""
    if body not in under.SUNK:
        return np.zeros(len(t), bool)
    by = json.loads((under.OUT / (body + ".json")).read_text())
    out = np.stack([v[:, 0] - by["x"], 0 * v[:, 0], v[:, 2] - by["z"]], 1)
    far = np.maximum(np.linalg.norm(out, axis=1), 1e-6)
    turn = np.degrees(np.arctan2(out[:, 0], -out[:, 2]))
    line = np.interp(turn, np.arange(73) * 5. - 180, np.r_[by["line"], by["line"][0]])
    near = np.nonzero((abs(turn) < WIDE) & (v[:, 1] > line) & (v[:, 1] < line + .15) & (far < .15))[0]
    at = np.stack([np.full(len(near), by["x"]), v[near, 1], np.full(len(near), by["z"])], 1)
    jaw = np.full(len(near), 9.)
    faces = len(json.loads((A.parents[1] / "data/guises.json").read_text())["faces"][body])
    for f in range(1, faces + 1):
        q, s = head_of(body, f)[:2]
        s = s[(q[s][..., 1].max(1) > at[:, 1].min()) & (q[s][..., 1].min(1) < at[:, 1].max())] if len(near) else s
        jaw = np.minimum(jaw, struck(q, s, at, (out / far[:, None])[near])[0])
    inside, close = np.zeros(len(v), bool), np.zeros(len(v), bool)
    inside[near], close[near] = far[near] < jaw - DEEP.get(name, .001), True
    gone = inside[t].all(1)
    if name in STIFF and gone.any():
        inside[near] = far[near] < jaw
        gone |= inside[t].any(1) & rings(v, t, turn, close)
    return gone


def thinned(path, gone):
    """A garment without some of its triangles, everything else in its file left as it is."""
    data = path.read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    told, rest = json.loads(data[20:20 + size]), bytearray(data[20 + size + 8:])
    a = told["accessors"][told["meshes"][0]["primitives"][0]["indices"]]
    view = told["bufferViews"][a["bufferView"]]
    index = np.frombuffer(bytes(rest), {5123: "<u2", 5125: "<u4"}[a["componentType"]], a["count"], view["byteOffset"]).reshape(-1, 3)[~gone].tobytes()
    rest[view["byteOffset"]:view["byteOffset"] + view["byteLength"]] = index + b"\0" * (view["byteLength"] - len(index))
    a["count"], view["byteLength"] = int((~gone).sum() * 3), len(index)
    text = json.dumps(told, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(rest)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(rest), b"BIN\0") + rest)


if __name__ == "__main__":
    for body in under.SUNK:
        for path in sorted((A.parent / "worn").glob("*/%s.glb" % body)):
            if sys.argv[1:] and path.parent.name not in sys.argv[1:]:
                continue
            v, t = surfaces(path)[0][:2]
            gone = swallowed(path.parent.name, body, v, t)
            if gone.any():
                thinned(path, gone)
            print("%-16s %4d of %5d triangles are inside his jaw" % (path.parent.name, gone.sum(), len(t)))
