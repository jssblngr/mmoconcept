"""A body's five new faces bare, and with the lower half covered as a beard would, to see that they stay five different people.

    GODOT=<4.7.2> python3 tools/looks/face_covered.py dwarf_m        # writes docs/art/looks/faces/<body>-covered.jpg
"""
import json
import sys

import numpy as np
from PIL import Image

import face_board as B
from face_bodies import BODIES

LINE = .585         # how far down the picture the cover begins: just under the nose


def main(body):
    names = json.loads((B.ROOT / "game/data/guises.json").read_text())["faces"][body]
    n, rows = len(names), []
    for title, turn in (("Front", 180), ("Three-quarter", 218)):
        im = B.shoot([dict(body=body, guise=[k] + [0] * 8, wide=1.45, up=.32, turn=turn) for k in range(1, n + 1)], n, B.C)
        dots = np.array(im)[:int(B.C * (LINE + .035))]
        dots[int(B.C * LINE):] = (43, 60, 64)
        rows += [(title, im), (title + ", with all a beard could hide covered", Image.fromarray(dots))]
    B.board(B.OUT / (body + "-covered.jpg"), "New faces for %s, bare and with the lower half covered as a beard would" % BODIES[body]["title"], ["%d · %s" % (k + 1, w) for k, w in enumerate(names)], rows)


if __name__ == "__main__":
    for b in sys.argv[1:]:
        main(b)
