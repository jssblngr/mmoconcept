"""How a beard lies over clothes: python3 tools/looks/beard_lie.py <folder of beard_worn.gd> [dwarf_m:9,12 zo_m ...]

Every beard is laid on the chest of the painted figure (beard_chin.py), cloak and all. In clothes the head stands elsewhere over the
chest, up to 3 cm, and a tabard or a breastplate comes further out: a long beard went in under the chin and came out again lower down.
Here it is brought forward until it lies on what is worn, standing and with the head bent, and what that takes goes into the piece
as two more shapes for each kind of garment, "Tabard" and "TabardNod", which beard.gd puts on. The second takes the place of "Nod".
The Dwarf man's chest lies further back and lower than that of the figure he is painted as, and a long beard hung in the air before it:
his swing back from the chin first, all in one, until they touch what is worn, or his bare chest ("Skin").
Run it after beard_build.py and an import, and import again. A beard that nothing comes near stays as it is.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree

from beard_chin import ROOT, Chin, step
from beard_worn import KINDS, Piece, read, seen

OUT = ROOT / "game/art/painted/beards"
SEEN = .003          # Metres. A shape in which nothing goes further than that is left out.
LEAST, MOST = .006, .020          # How far before the cloth a beard's own front lies: as far as it is thick there, between these.
NEAR = .006          # How far round every place a beard gives way with it.
SOFT = .008
ROUND = {"Cloak": 2.}          # So much wider for these: a clasp's strap is narrow, and a beard goes over it in one sweep.
BACK = .03           # It gives way outward from here, so far behind the head's own joint (z 0) in the middle of the neck.
WIDE = .15           # What is counted as so far off when a way round is made flat.
SWINGS = {"dwarf_m"}
STEEP = .5           # How far a beard swings back at the most, by how far below the chin.
REST = .004          # How near its back comes to what it lies on.
UP = (.008, .050)    # Above the chin it holds on to the face: from here less and less, to here.


def round_(p, back):
    """Places as somebody in the middle of the neck sees them: how far round, how high, and how near. And which way out is."""
    way = p * [1, 0, 1] - [0, 0, back]
    far = np.linalg.norm(way, axis=1)
    return np.stack([np.arctan2(way[:, 0], -way[:, 2]) * WIDE, p[:, 1], -far], 1), way / np.maximum(far, 1e-6)[:, None]


def field(front, back, cloth, dot, size, wide):
    """How far out every place of a beard has to come: the same for all that lies there one over another, and on both sides of it."""
    own = front < 9
    want = np.clip(back - front, LEAST * size, MOST * size)
    need = np.where(own & (cloth < 9), np.maximum(front - (cloth - want), 0), 0)
    need = np.maximum(need, need[:, ::-1])          # Or a brooch on one shoulder pulls a beard askew.
    n, soft = int(round(NEAR * wide * size / dot)), SOFT * wide * size / dot
    need = ndimage.maximum_filter(need, footprint=np.hypot(*np.mgrid[-n:n + 1, -n:n + 1]) <= n)
    near = ndimage.maximum_filter(own, size=2 * n + 1).astype(float)
    return ndimage.gaussian_filter(need * near, soft) / np.maximum(ndimage.gaussian_filter(near, soft), .2)


def swung(p, solid, low, size):
    """How far each corner goes back when a beard swings in from the chin until the first of it touches. low: how far below the chin each is."""
    reach = low * low / (low + .02 * size)
    box = ((p.min(0) + p.max(0)) / 2 * [0, 1, 1], max(np.ptp(p[:, 1]) / 2, np.abs(p[:, 0]).max()) + .03)
    cloth = seen(solid, box, 0)[0]
    i = ((p[:, 1::-1] - box[0][1::-1] + box[1]) / (2 * box[1] / len(cloth))).astype(int).clip(0, len(cloth) - 1)
    room = cloth[i[:, 0], i[:, 1]] - p[:, 2] - REST * size
    there = (low > .035 * size) & (room < 1)
    return reach * np.clip(np.percentile(room[there] / reach[there], 2), 0, STEEP) if there.sum() > 50 else 0 * low


def laid(b, hung, cloth, faces, hold, size, wide, low=None):
    """How far each corner comes out on this figure as it stands, whichever face it is on."""
    most, out, back_ = np.zeros(len(b.at)), np.zeros((len(b.at), 3)), 0
    solid = []
    for p, t in cloth:
        q, _ = round_(p, BACK * size)
        solid.append((q, t[np.ptp(q[t][..., 0], 1) < WIDE]))          # Not what goes round behind.
    figures = [round_(b.placed({**hung, "shapes": {"Face%d" % f: 1.}}), BACK * size) for f in faces]
    if low is not None:
        back_ = np.min([swung(p, solid, low, size) for p, _ in figures], 0)
    for p, way in figures:
        p = p + np.outer(back_ * np.ones(len(p)), [0, 0, 1])
        box = ((p.min(0) + p.max(0)) / 2 * [0, 1, 1], max(np.ptp(p[:, 1]) / 2, np.abs(p[:, 0]).max()) + .03)
        front, back = seen([(p, b.tris)], box, 0)
        dot = 2 * box[1] / len(front)
        far = field(front, back, seen(solid, box, 0)[0], dot, size, wide)
        at = (p[:, 1::-1] - box[0][1::-1] + box[1]) / dot - .5
        most, out = np.maximum(most, ndimage.map_coordinates(far, at.T, order=1, mode="nearest")), out + way / len(faces)
    return (most * hold - back_)[:, None] * out


def put(path, shapes):
    """Into the piece as its last shapes: only the corners that move. Whatever this put there before goes first."""
    d = path.read_bytes()
    n = struct.unpack("<I", d[12:16])[0]
    doc, out = json.loads(d[20:20 + n]), bytearray(d[28 + n:])
    mesh = doc["meshes"][0]
    prim, names = mesh["primitives"][0], mesh["extras"]["targetNames"]
    own = [i for i, name in enumerate(names) if name.startswith(tuple(KINDS))]
    if own:
        first = prim["targets"][own[0]]["POSITION"]
        v = doc["accessors"][first]["sparse"]["indices"]["bufferView"]
        del out[doc["bufferViews"][v]["byteOffset"]:], doc["accessors"][first:], doc["bufferViews"][v:], prim["targets"][own[0]:], names[own[0]:], mesh["weights"][own[0]:]

    def view(a):
        while len(out) % 4:
            out.append(0)
        doc["bufferViews"].append({"buffer": 0, "byteOffset": len(out), "byteLength": a.nbytes})
        out.extend(a.tobytes())
        return len(doc["bufferViews"]) - 1
    for name, far in shapes.items():
        i = np.nonzero(np.linalg.norm(far, axis=1) > .0002)[0]
        a = far[i].astype("<f4")
        full = np.vstack([a, np.zeros((1, 3))])
        where = view(i.astype("<u2"))
        doc["accessors"].append({"componentType": 5126, "count": len(far), "type": "VEC3", "min": [float(x) for x in full.min(0)], "max": [float(x) for x in full.max(0)],
                                 "sparse": {"count": len(i), "indices": {"bufferView": where, "componentType": 5123}, "values": {"bufferView": view(a)}}})
        prim["targets"].append({"POSITION": len(doc["accessors"]) - 1})
        names.append(name)
        mesh["weights"].append(0)
    while len(out) % 4:
        out.append(0)
    doc["buffers"][0]["byteLength"] = len(out)
    j = json.dumps(doc, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(out)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(out), b"BIN\0") + bytes(out))


def places(path):
    d = path.read_bytes()
    n = struct.unpack("<I", d[12:16])[0]
    doc = json.loads(d[20:20 + n])
    a = doc["accessors"][doc["meshes"][0]["primitives"][0]["attributes"]["POSITION"]]
    return np.frombuffer(d, "<f4", a["count"] * 3, 28 + n + doc["bufferViews"][a["bufferView"]]["byteOffset"]).reshape(-1, 3).astype(float)


def lie(body, only, folder):
    made, ways = read(folder, body)
    chin = Chin(body)
    for style in only or sorted(int(k[5:]) for k in made if k.startswith("beard")):
        b, path = made["beard%d" % style], OUT / ("%s_%d.glb" % (body, style))
        hold = 1 - step(UP[0] * chin.size, UP[1] * chin.size, b.at[:, 1] - chin.chin[1])
        faces = [int(k[4:]) for k in b.shapes if k.startswith("Face")]
        far, i = cKDTree(b.at).query(places(path))
        assert far.max() < .001, "beard_worn.gd saw another piece than this: import first"
        shapes, said = {}, []
        low = np.maximum(chin.chin[1] - b.at[:, 1], 0) if body in SWINGS else None
        for kind, worn in KINDS.items():
            if kind == "Skin" and low is None:
                continue
            back, much = [], []
            for bent in (False, True):
                mine = [w for w in ways if w["on"] in worn and w["bent"] == bent]
                if not mine:
                    break
                cloth = [q for w in mine for q in w["solid"]]
                hung = mine[0]["beards"][str(style)]
                out = laid(b, hung, cloth, faces, hold, chin.size, ROUND.get(kind, 1.), None if kind == "Cloak" else low)          # Over its collar a beard hangs as it is.
                # As its bones would have it: a step outward on the figure is another one where the piece was made.
                back.append(np.einsum("ni,nij->nj", out, np.linalg.inv(b.turned(hung)[:, :3])))
                much.append(mine[0]["nod"])
            if len(back) < 2:
                continue
            nod = (back[1] - back[0]) / (much[1] - much[0])
            stands = back[0] - much[0] * nod
            most = [np.linalg.norm(a, axis=1).max() for a in (stands, nod)]
            said.append("%s %.0f and %.0f" % (kind, *(m * 1000 for m in most)))
            if max(most) > SEEN:
                shapes.update({kind: stands[i], kind + "Nod": nod[i]})
        put(path, shapes)
        print("%-10s %2d  most, in mm: %s  (%d KB)" % (body, style, ", ".join(said), path.stat().st_size / 1024), flush=True)


if __name__ == "__main__":
    for a in sys.argv[2:] or sorted(p.stem for p in Path(sys.argv[1]).glob("*.json")):
        body, _, only = a.partition(":")
        lie(body, [int(x) for x in only.split(",")] if only else None, sys.argv[1])
