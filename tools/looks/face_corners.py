"""Takes the black speck out of the corners of the mouth of faces built before face_build.finish() did it (corners()).

    python3 face_corners.py human_m_1 ...            # names; writes <name>_color.jpg and _look.png in faces/ again
    python3 face_corners.py --try human_m_1 ...      # only says what it would change
    python3 face_corners.py --look dwarf_m_1 ...     # only _look.png: for a face that has the cure but not the mark as skin

Only the dots at the corners change. The colours are saved at the quality they were made with, which leaves the rest within
a shade of what it was; it says by how much. The other picture says what is skin, and is saved without loss. Not twice: a
face that has had it needs none.
"""
import sys

import cv2
import numpy as np

import face_field as F
import face_mesh as M
from face_build import OUT, PAGE, as_skin, corners

QUALITY = 93                    # as face_build.game() saves it


def main(names, write=True, colours=True):
    z = M.build()
    d = F.Dots(*F.fine(z["canon"], "canon")[1:], PAGE)
    c = d.of(F.fine(z["canon"], "canon")[0])
    for name in names:
        path = OUT / (name + "_color.jpg")
        was = cv2.imread(str(path))
        assert was.shape == (PAGE, PAGE, 3), (name, was.shape)
        cured = corners(was[..., ::-1].astype(np.float32) / 255, d, c) if colours else was[..., ::-1].astype(np.float32) / 255
        look = cv2.imread(str(OUT / (name + "_look.png")), -1)
        green = as_skin(look[..., 1] / 255, look[..., 2] / 255, cured, d, c)
        marked = np.maximum(look[..., 1], (green * 255 + .5).astype(np.uint8))
        print("%-13s %4d dots marked as skin" % (name, (marked != look[..., 1]).sum()))
        look[..., 1] = marked
        if write:
            cv2.imwrite(str(OUT / (name + "_look.png")), look, [cv2.IMWRITE_PNG_COMPRESSION, 9])
        if not colours:
            continue
        cured = cured[..., ::-1] * 255
        mine = (np.abs(cured - was) > .75).any(2)
        now = np.where(mine[..., None], np.clip(cured + .5, 0, 255), was).astype(np.uint8)
        data = cv2.imencode(".jpg", now, [cv2.IMWRITE_JPEG_QUALITY, QUALITY])[1]
        off = np.abs(cv2.imdecode(data, 1).astype(int) - was).max(2)
        near = cv2.dilate(mine.astype(np.uint8), np.ones((33, 33), np.uint8)) > 0      # a saved block is 16 dots wide
        print("%-13s %4d dots changed, by up to %3d; elsewhere %.2f on average, %d at most" % (name, mine.sum(), np.abs(now.astype(int) - was).max(), off[~near].mean(), off[~near].max()))
        if write and mine.any():
            path.write_bytes(data.tobytes())


if __name__ == "__main__":
    args = sys.argv[1:]
    main([a for a in args if a[:2] != "--"], "--try" not in args, "--look" not in args)
