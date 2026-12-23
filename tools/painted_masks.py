"""Where a painted human's cloak, hair and skin are, so residents can differ (0.58).

    python3 tools/painted_masks.py game/art/painted human_m human_f

Every painted figure is one picture for body and clothes. For the human
residents, who share two figures between twenty-odd people, this writes
<id>_mask.png beside it: red for the cloak and mantle, green for hair, blue for
skin. It reads the figure's own mesh to tell the head and hands from the rest
and the picture's own colours for what is what. game/art/painted_dyed.gdshader
uses it. Needs numpy, Pillow and SciPy.
"""
import json, struct, sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

SIZE = 1024
# The pictures are warm all over, so a dye shows only against that: how much
# green (or blue) there is beside the red where the cloak's cloth begins and is
# sure, measured on the pictures.
CLOAK = {"human_m": (1, .775, .835), "human_f": (2, .72, .82)}
# Where hair must be, in metres on the resting figure, since sunlit hair is as
# warm and bright as a cheek: above the hairline; above the ears and behind the
# temples; and behind the ears, down to the nape. Between these, darkness tells
# it from skin. The last is how far back a tail of hair begins, or None.
HAIR = {"human_m": (1.738, 1.676, -.050, .022, 1.618, None), "human_f": (1.720, 1.655, -.078, -.016, 1.592, .070)}
KINDS = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def load(path):
    data = path.read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    doc = json.loads(data[20:20 + size])
    blob = data[28 + size:]

    def read(index):
        a = doc["accessors"][index]
        view = doc["bufferViews"][a["bufferView"]]
        kind, wide = KINDS[a["componentType"]], WIDE[a["type"]]
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        step = view.get("byteStride", 0) or np.dtype(kind).itemsize * wide
        raw = np.frombuffer(blob, np.uint8, step * (a["count"] - 1) + np.dtype(kind).itemsize * wide, start)
        rows = np.lib.stride_tricks.as_strided(raw, (a["count"], np.dtype(kind).itemsize * wide), (step, 1))
        out = np.ascontiguousarray(rows).view(kind).reshape(a["count"], wide).astype(np.float64)
        return out / np.iinfo(kind).max if a.get("normalized") else out

    for node in doc["nodes"]:
        if "mesh" in node and doc["meshes"][node["mesh"]]["name"] == "Outfit" or node.get("name") == "Outfit":
            part = doc["meshes"][node["mesh"]]["primitives"][0]
            joints = [doc["nodes"][i]["name"] for i in doc["skins"][node["skin"]]["joints"]]
            at = part["attributes"]
            return (read(at["TEXCOORD_0"]), read(at["JOINTS_0"]).astype(int), read(at["WEIGHTS_0"]),
                    read(part["indices"]).astype(int).reshape(-1, 3), joints, read(at["POSITION"]))
    sys.exit("No Outfit in %s" % path)


def spread(uv, tris, values):
    """Paint per-corner values into the picture's own layout."""
    out = np.full((SIZE, SIZE, values.shape[1]), -1.0)
    corners = uv[tris] * SIZE
    for t, tri in enumerate(corners):
        low = np.maximum(np.floor(tri.min(0) - 1), 0).astype(int)
        high = np.minimum(np.ceil(tri.max(0) + 1), SIZE - 1).astype(int)
        if (high < low).any():
            continue
        x, y = np.meshgrid(np.arange(low[0], high[0] + 1), np.arange(low[1], high[1] + 1))
        a, b, c = tri
        area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(area) < 1e-9:
            continue
        px, py = x + .5, y + .5
        v = ((px - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (py - a[1])) / area
        w = ((b[0] - a[0]) * (py - a[1]) - (px - a[0]) * (b[1] - a[1])) / area
        inside = (v > -.12) & (w > -.12) & (v + w < 1.12)
        got = values[tris[t]]
        u = 1 - v - w
        out[y[inside], x[inside]] = (u[..., None] * got[0] + v[..., None] * got[1] + w[..., None] * got[2])[inside]
    return out


def step(low, high, x):
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def mask(folder, name):
    uv, joints, weights, tris, bones, places = load(folder / (name + ".glb"))
    limb = ("Hand", "Thumb", "Index", "Middle", "Ring", "Little")
    head = np.array([b == "Head" for b in bones])
    neck = np.array([b == "Neck" for b in bones])
    hand = np.array([b[:-1].rstrip("0123456789") in limb for b in bones])
    cape = np.array([b.startswith("Drape") or b == "Cape" for b in bones])
    share = np.stack([(weights * group[joints]).sum(1) for group in (head, neck, hand, cape)], 1)
    where = spread(uv, tris, np.concatenate([share, places], 1))
    known = where[..., 0] >= 0
    near = ndimage.distance_transform_edt(~known, return_distances=False, return_indices=True)
    where = where[near[0], near[1]]
    picture = Image.open(folder / (name + "_color.jpg")).convert("RGB").resize((SIZE, SIZE), Image.LANCZOS)
    rgb = np.asarray(picture.filter(ImageFilter.MedianFilter(5)), float) / 255
    top, low = rgb.max(2), rgb.min(2)
    sat = (top - low) / np.maximum(top, 1e-6)
    channel, low_dye, high_dye = CLOAK[name]
    soft = np.stack([ndimage.gaussian_filter(rgb[..., i], 1.6) for i in range(3)], 2)
    dye = step(low_dye, high_dye, soft[..., channel] / np.maximum(soft[..., 0], .02))
    dye = np.maximum(dye, step(.4, .7, ndimage.uniform_filter(dye, 11)))
    cloak = np.maximum(dye * (1 - step(.45, .6, where[..., 2])), step(.35, .75, where[..., 3]))
    # Pale linen and gold thread keep their own colours.
    light = rgb @ np.array([.299, .587, .114])
    cloak *= 1 - step(.33, .43, light)
    # Dark hair is as cool as the cloth.
    cloak *= 1 - step(.5, .8, where[..., 0])
    face = np.maximum(where[..., 0], where[..., 1])
    flesh = np.maximum(face, where[..., 2])
    warm = 1 - step(.72, .79, rgb[..., 1] / np.maximum(rgb[..., 0], .02))
    skin = step(.35, .6, flesh) * warm * step(.27, .40, top) * step(.25, .38, sat)
    skin = ndimage.gaussian_filter(skin, 1.0)
    line, ear, temple, back, nape, tail = HAIR[name]
    tall, deep = where[..., 5], where[..., 6]
    sure = np.maximum(step(line - .006, line + .010, tall), step(back, back + .012, deep) * step(nape - .008, nape + .008, tall))
    sure = np.maximum(sure, step(ear, ear + .012, tall) * step(temple, temple + .014, deep))
    sure *= step(.4, .7, where[..., 0])
    if tail is not None:
        sure = np.maximum(sure, step(tail, tail + .012, deep) * step(1.40, 1.43, tall) * (1 - dye))
    # Not the ribbon it is tied with.
    sure *= (1 - step(.84, .98, soft[..., 2] / np.maximum(soft[..., 0], .02)))
    skin *= 1 - sure
    hair = np.maximum(sure, step(.4, .7, face) * (1 - step(.26, .38, top)) * (1 - skin)) * (1 - cloak)
    out = np.stack([cloak * (1 - skin), hair, skin], 2)
    out = np.stack([ndimage.gaussian_filter(out[..., i], .8) for i in range(3)], 2)
    Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(folder / (name + "_mask.png"), optimize=True)
    # How bright each part is now (linear), so a new colour can take its place.
    light = np.where(rgb <= .04045, rgb / 12.92, ((rgb + .055) / 1.055) ** 2.4) @ np.array([.299, .587, .114])
    means = [float((light * out[..., i]).sum() / max(out[..., i].sum(), 1)) for i in range(3)]
    print("%s: cloak %.0f%%, hair %.0f%%, skin %.0f%%; brightness %s" % (
        (name,) + tuple(out[..., i].mean() * 100 for i in range(3)) + (", ".join("%.3f" % m for m in means),)))


if __name__ == "__main__":
    for figure in sys.argv[2:]:
        mask(Path(sys.argv[1]), figure)
