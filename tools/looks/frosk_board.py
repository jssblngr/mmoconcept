"""Boards of the Frosk's heads, as the game wears them.

    GODOT=<4.7.2> python3 tools/looks/frosk_board.py thoom_f [heads worn hides crowns]

heads: every face from every side, and as outlines. worn: standing, running and at play size (swinging: frosk_moves.gd). hides: every marking and
many hides, on every face. crowns: every crown on every woman's face. They go to docs/art/looks/faces/<body>[-<board>].jpg. Needs the faces built and the project imported.
"""
import sys

import numpy as np
from PIL import Image

from face_board import C, OUT, board, play, shoot
from face_bodies import BODIES

VIEWS = (("Front", 180, 0), ("Three-quarter", 215, 0), ("Side", 270, 0), ("Back", 0, 0), ("From above", 205, 50))
NEAR = dict(wide=1.75, up=.34)
FAR = dict(wide=1.95, up=.28)
#        hide, markings, eyes
DRESS = ((2, 3, 11), (7, 8, 18), (5, 2, 12), (6, 4, 14), (1, 5, 11), (8, 6, 9), (4, 7, 17), (12, 1, 13))


def dressed(face, k):
    hide, marks, eyes = DRESS[k]
    return [face, hide, 0, 0, 0, 0, marks, eyes, 0]


def small(body, n, zoom, times):
    """As small as they are in play, and the same dots larger."""
    im = play(body, n, zoom)
    c = im.height
    wide = Image.new("RGB", (C * n, c * times), (39, 54, 58))
    big = im.resize((im.width * times, c * times), Image.NEAREST)
    for k in range(n):
        wide.paste(im.crop((k * c, 0, k * c + c, c)), (k * C + 10, c * (times - 1) // 2))
        wide.paste(big.crop((k * c * times, 0, (k + 1) * c * times, c * times)), (k * C + c + 20, 0))
    return wide


def black(im):
    """The same pictures as shapes alone. If two of these look alike, so do their owners from across a square."""
    a = np.asarray(im).astype(int)
    from scipy.ndimage import binary_fill_holes
    back = ~binary_fill_holes(np.abs(a - a[2, 2]).max(2) >= 9)
    return Image.fromarray(np.where(back[..., None], (214, 206, 188), (24, 24, 26)).astype(np.uint8))


def main(body, which):
    near = FAR if body.endswith("_m") else NEAR
    people = BODIES[body]["people"]
    title, n = BODIES[body]["title"], len(people) + 1
    names = ["The painted head it replaces"] + ["%d · %s" % (k, p["who"]) for k, p in people.items()]
    row = lambda **a: shoot([dict(body=body, guise=[k] + [0] * 8, **a) for k in range(n)], n, C)
    if "heads" in which:
        seen = [(c, row(turn=t, pitch=p, **near)) for c, t, p in VIEWS]
        board(OUT / (body + ".jpg"), "New faces for %s, beside the painted one" % title, names, seen + [("The same in outline, from the front and the side", black(seen[0][1])), ("", black(seen[2][1]))])
    if "worn" in which:
        rows = [("On the full body, standing", row(turn=200, full=True)), ("Running", row(turn=215, full=True, clip="Run", at=.2)),
                ("From behind, running", row(turn=20, pitch=25, wide=2.2, up=.2, clip="Run", at=.4))]
        rows += [("At play zoom %d on a 1080 line window: true size, then the same dots %s times larger" % (z, "three" if m == 3 else "two"), small(body, n, z, m)) for z, m in ((18, 3), (11, 2))]
        board(OUT / (body + "-worn.jpg"), "The same faces on the body, and as small as they are in play", names, rows)
    if "crowns" in which:           # the women's: once hair.gd offers them
        near = dict(wide=1.9, up=.46)
        rows = []
        for h, name in ((32, "Tall horns: Imperious comes with these"), (34, "Short horns: Feisty comes with these"), (35, "Curled horns"), (33, "Brow fringe"), (31, "Pearls"), (67, "Antlers"), (68, "Bulrushes"), (69, "Fronds"), (70, "Thorns"), (71, "Water lilies"), (30, "None")):
            shots = [dict(body=body, guise=[f, 0, h] + [0] * 6, turn=t, pitch=p, **near) for t, p in ((180, 0), (212, 35)) for f in range(1, n)]
            rows.append((name, shoot(shots, 2 * (n - 1), C)))
        board(OUT / (body + "-crowns.jpg"), "Crowns for the Frosk women, in the colour of the hide they are on", (names[1:] + [""] * (n - 1)), rows)
    if "hides" in which:
        board(OUT / (body + "-hides.jpg"), "Every marking, in many hides, on every face", names[1:],
              [("%s" % ("Speckles", "Rings", "Bands", "Blotches", "Stripe", "Net", "Dipped", "Plain")[k], shoot([dict(body=body, guise=dressed(f, k), turn=212, **near) for f in range(1, n)], n - 1, C)) for k in range(8)])


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:] or ["heads", "worn", "hides"])
