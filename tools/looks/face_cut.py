"""Which triangles of a painted body are its old head, neck and bare throat, for game/face.gd to leave out.

    python3 tools/looks/face_cut.py human_m ...

Writes game/art/painted/faces/<body>_cut.png: one white dot for every triangle that goes, at the middle of its place
in the body's own picture. Each body has a rule of its own, because each collar is cut differently.
"""
import sys
from pathlib import Path

import cv2
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from lib import A, pic, pm

WIDE = 2048


def colours(picture, uv):
    """The middle colour of each triangle, from twenty places on it."""
    w = np.random.default_rng(0).dirichlet((1, 1, 1), 20)
    at = np.einsum("kc,tcu->tku", w, uv)
    n = picture.shape[0]
    return picture[(at[..., 1] * (n - 1)).astype(int) % n, (at[..., 0] * (n - 1)).astype(int) % n].mean(1)


def human_m(c, tint, head):
    """His neck stands clear of his collar all round: skin ends 77 mm from the neck's axis and cloth begins at 82.
    Low in front the open collar is a little wider, and pieces of cloth reach in there. Above the collar all is head."""
    out = np.hypot(c[:, 0] - .008, c[:, 2] - .018)
    front = c[:, 2] < -.02
    top = (c[:, 1] > 1.605) | (c[:, 1] > 1.562) & front
    low = (c[:, 1] < 1.505) & front
    cloth = ~((tint[:, 0] > .42) & (tint[:, 0] / tint[:, 1] > 1.2))
    kept = cloth & (c[:, 1] < 1.505) & ~((out < .0755) & (c[:, 1] > 1.492))
    return np.where(top, out < .16, (c[:, 1] > 1.452) & (out < np.where(low, .088, .0795)) & ~kept)


RULES = {"human_m": human_m}


def cut(body):
    uv, joints, weights, tris, bones, p = pm.load(A / (body + ".glb"))
    head = (weights * (joints == bones.index("Head"))).sum(1)[tris].mean(1)
    gone = RULES[body](p[tris].mean(1), colours(pic(body), uv[tris]), head)
    at = (uv[tris].mean(1) * WIDE).astype(int).clip(0, WIDE - 1)
    keep = np.zeros((WIDE, WIDE), bool)
    dots = np.zeros((WIDE, WIDE), np.uint8)
    keep[at[~gone, 1], at[~gone, 0]] = True
    clash = keep[at[gone, 1], at[gone, 0]].sum()
    # A dot a little wide of the mark still counts, where nothing that stays is near.
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            y, x = (at[gone, 1] + dy).clip(0, WIDE - 1), (at[gone, 0] + dx).clip(0, WIDE - 1)
            ok = ~keep[y, x]
            dots[y[ok], x[ok]] = 255
    dots[at[gone, 1], at[gone, 0]] = 255
    path = A / "faces" / (body + "_cut.png")
    cv2.imwrite(str(path), dots, [cv2.IMWRITE_PNG_COMPRESSION, 9])
    print("%s: %d of %d triangles go, %d dots shared with one that stays, %d KB" % (body, gone.sum(), len(tris), clash, path.stat().st_size // 1024))


if __name__ == "__main__":
    for body in sys.argv[1:] or RULES:
        cut(body)
