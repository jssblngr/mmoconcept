"""What a gear body needs to wear the faces, skins and coats of today (docs/clothing.md).

    python3 tools/looks/gear.py <folder> [body ...]

A gear body is the same person as the painted one in shirt, trousers and boots, on the same bones, but it was modelled
apart: its picture is laid out differently, and it has the painted head on. The folder is game/art/painted as it is on the
branch character-quality-pass, whose tone maps (<body>_gear_tone.png: red skin, green hair) are used here and nowhere in
the game. This writes, into game/art/painted:
    <body>_gear.glb, _color.jpg, _relief.jpg, _dye.png   the figure with its shirt made good (gear_mend.py)
    <body>_gear_look.png        green for bare skin or fur. On Thoom and Fen the fourth channel is the skin's own light with
                                the painted markings lifted out, brought over from <body>_look.png
    <body>_gear_<pattern>.jpg   a Thoom's or Fen's markings, brought over the same way
    faces/<body>_<n>_neck_color.jpg   for a body with a new neck: its faces with that neck in one tone
    <body>_crown.glb            the circlet, fitted to the heads of today (gear_crown.py)
    faces/<body>_gear_cut.png   which triangles are the old head and neck (face_cut.py says how it is read)
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import cv2
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from face_cut import colours, dots
from gear_crown import fit
from gear_mend import EVEN, NECKS, even_necks, match, mend, repaint
from lib import A, pic, pm

SIZE = 1024
ALL = [k + s for k in "human elf dwarf halfling zo thoom fen".split() for s in ("_m", "_f")]
PATTERNS = {"thoom": "bands blotches dipped net plain rings speckles stripe".split(),
            "fen": "patches plain points rosettes shirtfront smoke spots tiger".split()}


def places(name):
    """Where on the resting figure each texel is, and which texels are on it at all."""
    pm.SIZE = SIZE
    uv, joints, weights, tris, bones, p = pm.load(A / (name + ".glb"))
    m = pm.spread(uv, tris, np.column_stack([p, np.ones(len(p))]))
    return m[..., :3], m[..., 3] > 0


def filled(picture, on):
    """The colour of the nearest texel that has one, so that no seam shows."""
    near = ndimage.distance_transform_edt(~on, return_distances=False, return_indices=True)
    return picture[near[0], near[1]]


def bring(body, skin):
    """The painted body's markings and its skin's own light, to the same places on the gear body."""
    look = cv2.resize(cv2.imread(str(A / (body + "_look.png")), -1), (SIZE, SIZE), interpolation=cv2.INTER_AREA)
    if body == "fen_m":                                  # his two bodies are one, picture and all
        near = None
    else:
        p, on = places(body)
        q, there = places(body + "_gear")
        bare = on & (look[..., 1] > 150)
        want = there & (skin > 0)
        far, i = cKDTree(p[bare]).query(q[want], k=4, workers=1)
        share = 1 / np.maximum(far, 5e-4) ** 2
        share /= share.sum(1, keepdims=True)
        print("%s: skin is %.1f mm from the painted skin, 95%% within %.1f" % (body, np.median(far[:, 0]) * 1000, np.percentile(far[:, 0], 95) * 1000))
        near = (bare, want, i, share)

    def over(picture):
        if near is None:
            return picture
        bare, want, i, share = near
        out = np.zeros((SIZE, SIZE), np.float32)
        out[want] = (picture[bare].astype(np.float32)[i] * share).sum(1)
        return filled(out, want).round().astype(np.uint8)

    for kind in PATTERNS[body.split("_")[0]]:
        picture = cv2.imread(str(A / ("%s_%s.jpg" % (body, kind))), 0)
        if near is not None:
            picture = cv2.resize(picture, (SIZE, SIZE), interpolation=cv2.INTER_AREA)
            cv2.imwrite(str(A / ("%s_gear_%s.jpg" % (body, kind))), over(picture), [cv2.IMWRITE_JPEG_QUALITY, 88])
    return over(look[..., 3])


def paints(body, skin):
    skin = cv2.resize(skin, (SIZE, SIZE), interpolation=cv2.INTER_CUBIC)
    out = np.zeros((SIZE, SIZE, 3), np.uint8)
    out[..., 1] = skin
    if body.split("_")[0] in PATTERNS:
        out = np.dstack([out, bring(body, skin)])
    cv2.imwrite(str(A / (body + "_gear_look.png")), out, [cv2.IMWRITE_PNG_COMPRESSION, 9])


def spread(uv, tris, values, size):
    pm.SIZE = size
    return pm.spread(uv, tris, values)


def one(job):
    body, src = job
    name = body + "_gear"
    picture, relief = (cv2.imread(str(src / (name + x))) for x in ("_color.jpg", "_relief.jpg"))
    garment = cv2.cvtColor(cv2.imread(str(src / (name + "_dye.png")), -1), cv2.COLOR_BGRA2RGBA)
    tone = cv2.imread(str(src / (name + "_tone.png")))[..., ::-1]            # red skin, green hair
    b, gone, lay, moved, again, rule = mend(body, src, colours, tone / 255., None, garment[..., :3] / 255.)
    b.save(A / (name + ".glb"), moved, again)
    picture, relief, garment, tone = repaint(b, lay, gone, rule, spread, picture, relief, garment, tone.copy())
    if body in EVEN:
        picture, relief, garment, tone = match(b, body, gone, spread, picture, relief, garment, tone)
    if body in NECKS:
        even_necks(body, spread)
    if lay.any() or body in EVEN:
        cv2.imwrite(str(A / (name + "_color.jpg")), picture, [cv2.IMWRITE_JPEG_QUALITY, 90])
        cv2.imwrite(str(A / (name + "_relief.jpg")), relief, [cv2.IMWRITE_JPEG_QUALITY, 88])
        cv2.imwrite(str(A / (name + "_dye.png")), cv2.cvtColor(garment, cv2.COLOR_RGBA2BGRA), [cv2.IMWRITE_PNG_COMPRESSION, 9])
    print("%s: %d triangles drawn into the shirt, %d corners moved" % (body, lay.sum(), moved.sum()))
    dots(A / "faces" / (name + "_cut.png"), b.uv[b.tris].mean(1), gone)
    paints(body, tone[..., 0])
    fit(body, src)


if __name__ == "__main__":
    src, *who = sys.argv[1:]
    with ProcessPoolExecutor(4) as pool:
        list(pool.map(one, [(b, Path(src)) for b in who or ALL]))
