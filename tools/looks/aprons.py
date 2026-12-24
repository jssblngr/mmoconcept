"""An apron for each painted figure, tucked under the belt (game/garb.gd).

    python3 tools/looks/aprons.py            # game/art/painted/folk/<body>_apron.glb, all fourteen
    python3 tools/looks/aprons.py dwarf_m

A sheet of thirteen threads by twelve laid over the front of the resting figure, smoothed so that it hangs
over folds and pouches as cloth would, and carried by whatever carries what is beneath it. About 260
triangles. Its cloth is a square of wear.jpg and its colour the resident's own. The numbers are in metres,
judged by eye: where the belt ends, how far down it hangs, and how wide it is at the top and the hem.
"""
import json
import struct
import sys

import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree

import cloth_masks as cm
import painted_masks as pm

CUT = {  # belt, hem, half as wide at the belt, at the hem, middle
    "human_m": (1.105, .60, .125, .150, .0), "human_f": (1.112, .60, .115, .150, .0),
    "elf_m": (1.225, .66, .110, .130, .0), "elf_f": (1.170, .62, .105, .130, .0),
    "dwarf_m": (.768, .36, .150, .185, .0), "dwarf_f": (.800, .38, .110, .135, .0),
    "halfling_m": (.520, .235, .105, .125, .0), "halfling_f": (.565, .245, .090, .115, .0),
    "zo_m": (1.335, .72, .165, .195, .0), "zo_f": (1.340, .70, .160, .215, .0),
    "thoom_m": (.705, .30, .145, .170, .0), "thoom_f": (.900, .43, .080, .130, .0),
    "fen_m": (1.150, .64, .110, .140, .0), "fen_f": (1.150, .66, .105, .155, .0),
}
ACROSS, DOWN = 13, 12
CELL = .005


def surface(places, tris, box):
    """How far forward the figure comes at each place of a grid seen from the front (forward is -z)."""
    x0, x1, y0, y1 = box
    wide, high = int((x1 - x0) / CELL) + 1, int((y1 - y0) / CELL) + 1
    out = np.full((high, wide), np.inf)
    for t in places[tris]:
        if t[:, 1].max() < y0 or t[:, 1].min() > y1 or t[:, 0].max() < x0 or t[:, 0].min() > x1:
            continue
        a, b, c = t
        area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(area) < 1e-10:
            continue
        i0, i1 = max(0, int((t[:, 0].min() - x0) / CELL)), min(wide - 1, int((t[:, 0].max() - x0) / CELL) + 1)
        j0, j1 = max(0, int((t[:, 1].min() - y0) / CELL)), min(high - 1, int((t[:, 1].max() - y0) / CELL) + 1)
        px, py = np.meshgrid(x0 + np.arange(i0, i1 + 1) * CELL, y0 + np.arange(j0, j1 + 1) * CELL)
        v = ((px - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (py - a[1])) / area
        w = ((b[0] - a[0]) * (py - a[1]) - (px - a[0]) * (b[1] - a[1])) / area
        k = (v >= -.05) & (w >= -.05) & (v + w <= 1.05)
        z = a[2] + v * (b[2] - a[2]) + w * (c[2] - a[2])
        part = out[j0:j1 + 1, i0:i1 + 1]
        part[k] = np.minimum(part[k], z[k])
    return out


def make(body):
    uv, joints, weights, tris, bones, places = pm.load(cm.FOLDER / (body + ".glb"))
    belt, hem, top, low, middle = CUT[body]
    # Hands and sleeves hang beside it, not under it.
    whose = np.array([cm.group(b) in ("arm", "hand", "tail", "drape") for b in bones])
    aside = (weights * whose[joints]).sum(1) > .4
    tris = tris[~aside[tris].any(1)]
    box = (-.32, .32, hem - .06, belt + .04)
    deep = surface(places, tris, box)
    empty = ~np.isfinite(deep)
    near = ndimage.distance_transform_edt(empty, return_distances=False, return_indices=True)
    deep = deep[near[0], near[1]]
    # A cloth lies on what stands out, and does not follow every fold: a pouch comes through in front of it.
    deep = ndimage.median_filter(deep, 13)
    deep = ndimage.gaussian_filter(ndimage.minimum_filter(deep, 9), 3.0)
    u, v = np.meshgrid(np.linspace(-1, 1, ACROSS), np.linspace(0, 1, DOWN))
    half = top + (low - top) * v ** .8
    x = middle + u * half
    y = belt + (hem - belt) * v + .018 * u * u * v - .0 * u
    z = ndimage.map_coordinates(deep, [(y - box[2]) / CELL, (x - box[0]) / CELL], order=1, mode="nearest")
    # Folds that open toward the hem, and corners that fall back a little.
    # A Minou woman's dress falls open in front, and its edges stand out.
    z -= (.030 if body == "fen_f" else .015) + .007 * v + .0055 * v * np.sin(u * 6.2 + .8) - .006 * u ** 4 * v
    grid = np.stack([x, y, z], 2)
    tree = cKDTree(places[np.unique(tris)][:, :2] * [1, 1])
    ids = np.unique(tris)
    front = ids[places[ids][:, 2] < np.median(places[ids][:, 2])]
    tree = cKDTree(places[front])
    far, at = tree.query(grid.reshape(-1, 3), k=24)
    pull = 1 / (far + .02) ** 2
    full = np.zeros((len(at), len(bones)))
    for n in range(4):
        np.add.at(full, (np.arange(len(at))[:, None], joints[front][at][:, :, n]), weights[front][at][:, :, n] * pull)
    full = full.reshape(DOWN, ACROSS, -1)
    full = ndimage.gaussian_filter(full, (1.2, 1.6, 0), mode="nearest").reshape(len(at), -1)
    # It hangs from the body and swings with the legs. No arm or cloak may pull at it.
    full *= [b.startswith(("Hips", "Chest", "Thigh", "Shin")) for b in bones]
    best = np.argsort(-full, 1)[:, :4]
    share = np.take_along_axis(full, best, 1)
    share /= share.sum(1, keepdims=True)
    index = []
    for j in range(DOWN - 1):
        for i in range(ACROSS - 1):
            a, b, c, d = j * ACROSS + i, j * ACROSS + i + 1, (j + 1) * ACROSS + i, (j + 1) * ACROSS + i + 1
            index += [a, c, b, b, c, d]
    index = np.array(index)
    flat = grid.reshape(-1, 3)
    t = flat[index.reshape(-1, 3)]
    n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    normal = np.zeros_like(flat)
    for k in range(3):
        np.add.at(normal, index.reshape(-1, 3)[:, k], n)
    normal /= np.linalg.norm(normal, axis=1, keepdims=True)
    if normal[:, 2].mean() > 0:
        normal, index = -normal, index.reshape(-1, 3)[:, ::-1].reshape(-1)
    # Darker where it goes under the belt and in the folds, a hem turned up at the edge.
    fold = np.sin(u * 6.2 + .8) * v
    shade = .5 * (1 - .38 * np.exp(-v / .06) + .09 * fold - .16 * (v > .97) - .10 * (np.abs(u) > .95))
    colour = np.repeat(np.clip(shade, 0, 1).reshape(-1, 1), 4, 1)
    colour[:, 3] = 1
    square = np.stack([.5 + .02 + .46 * (u * .5 + .5), .5 + .02 + .46 * v], 2).reshape(-1, 2)
    used = sorted(set(best.reshape(-1)))
    place = {b: i for i, b in enumerate(used)}
    joint = np.vectorize(place.get)(best).astype(np.uint8)
    names = [bones[b] for b in used]
    write(cm.FOLDER / "folk" / (body + "_apron.glb"), flat, normal, square, colour, joint, share, index, names, rests(body, names))
    return len(index) // 3, names


def rests(body, names):
    """Where those bones are at rest: the inverse binds the figure itself has."""
    data = (cm.FOLDER / (body + ".glb")).read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    doc = json.loads(data[20:20 + size])
    blob = data[28 + size:]
    node = next(n for n in doc["nodes"] if n.get("name") == "Outfit" or "mesh" in n and doc["meshes"][n["mesh"]]["name"] == "Outfit")
    skin = doc["skins"][node["skin"]]
    a = doc["accessors"][skin["inverseBindMatrices"]]
    view = doc["bufferViews"][a["bufferView"]]
    at = view.get("byteOffset", 0) + a.get("byteOffset", 0)
    binds = np.frombuffer(blob, "<f4", a["count"] * 16, at).reshape(-1, 4, 4)
    order = [doc["nodes"][j]["name"] for j in skin["joints"]]
    return np.stack([binds[order.index(n)] for n in names])


def write(path, places, normal, uv, colour, joint, share, index, names, binds):
    blob, views, acc = b"", [], []

    def put(a, kind, comp, target=None, bounds=False, norm=False):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4)
        raw = a.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), **({"target": target} if target else {})})
        blob += raw
        e = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": kind}
        if bounds:
            e["min"], e["max"] = a.min(0).tolist(), a.max(0).tolist()
        if norm:
            e["normalized"] = True
        acc.append(e)
        return len(acc) - 1

    at = {"POSITION": put(places.astype("<f4"), "VEC3", 5126, 34962, True), "NORMAL": put(normal.astype("<f4"), "VEC3", 5126, 34962),
          "TEXCOORD_0": put(uv.astype("<f4"), "VEC2", 5126, 34962), "COLOR_0": put((colour * 255).astype(np.uint8), "VEC4", 5121, 34962, norm=True),
          "JOINTS_0": put(joint, "VEC4", 5121, 34962), "WEIGHTS_0": put(share.astype("<f4"), "VEC4", 5126, 34962)}
    faces = put(index.astype("<u2"), "SCALAR", 5123, 34963)
    inverse = put(binds.astype("<f4"), "MAT4", 5126)
    nodes = [{"name": "Apron", "mesh": 0, "skin": 0}]
    for i, n in enumerate(names):
        rest = np.linalg.inv(binds[i].T)
        nodes.append({"name": n, "matrix": rest.T.reshape(-1).round(7).tolist()})
    doc = {"asset": {"version": "2.0", "generator": "tools/looks/aprons.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes,
           "meshes": [{"name": "Apron", "primitives": [{"attributes": at, "indices": faces, "mode": 4}]}],
           "skins": [{"joints": list(range(1, len(nodes))), "inverseBindMatrices": inverse}],
           "buffers": [{"byteLength": len(blob)}], "bufferViews": views, "accessors": acc}
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text
                     + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


if __name__ == "__main__":
    for body in sys.argv[1:] or cm.BODIES:
        print(body, *make(body))
