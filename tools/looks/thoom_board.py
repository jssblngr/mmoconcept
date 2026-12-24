"""Boards of the new Thoom heads, as the game wears them.

    GODOT=<4.7.2> python3 tools/looks/thoom_board.py thoom_f [first heads worn hides crests]

first: face 1 alone beside the painted one, from every side, in other hides, and at play size. heads: every face from every
side. worn: standing, running, swinging and at play size. hides: every marking and many hides. crests: every crest. They go to
docs/art/looks/faces/<body>[-<board>].jpg. Needs the faces built and the project imported.
"""
import sys

import numpy as np
from PIL import Image

from face_board import C, OUT, board, play, shoot
from face_bodies import BODIES

VIEWS = (("Front", 180, 0), ("Three-quarter", 215, 0), ("Side", 270, 0), ("Back", 0, 0), ("From above", 205, 50))
NEAR = dict(wide=2.0, up=.44)
FAR = dict(wide=2.45, up=.30)                   # the man holds his head far out ahead of him
#        hide, crest, its colour, markings, eyes
DRESS = ((2, 34, 0, 3, 11), (7, 32, 2, 8, 18), (5, 31, 8, 2, 12), (6, 33, 10, 4, 14), (13, 30, 0, 5, 0), (8, 33, 0, 6, 9), (4, 34, 1, 7, 0), (14, 32, 0, 1, 13))


def dressed(face, k):
    hide, crest, tone, marks, eyes = DRESS[k]
    return [face, hide, crest, tone, 0, 0, marks, eyes, 0]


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
    names = ["The painted face (0)"] + ["%d · %s" % (k, p["who"]) for k, p in people.items()]
    row = lambda **a: shoot([dict(body=body, guise=[k] + [0] * 8, **a) for k in range(n)], n, C)
    if "first" in which:
        five = lambda k: shoot([dict(body=body, guise=[k] + [0] * 8, turn=t, pitch=p, **near) for _, t, p in VIEWS], 5, C)
        others = shoot([dict(body=body, guise=dressed(1, k), turn=212, **near) for k in (0, 1, 2, 3, 4)], 5, C)
        size = Image.new("RGB", (C * 5, max(small(body, 2, z, t).height for z, t in ((18, 3), (11, 2)))), (39, 54, 58))
        for i, (z, t) in enumerate(((18, 3), (11, 2))):
            size.paste(small(body, 2, z, t), (int(i * C * 2.4), 0))
        board(OUT / (body + "-first.jpg"), "The first new face for %s" % title, [v[0] for v in VIEWS],
              [("The painted head (0)", five(0)), ("The new head (1), in the painting's own colours", five(1)), ("The same new head in other hides, markings, eyes and crests from the mirror", others),
               ("As small as they are in play, painted and new: at zoom 18 (left) and 11 (right) on a 1080 line window, then the same dots larger", size)])
    if "heads" in which:
        seen = [(c, row(turn=t, pitch=p, **near)) for c, t, p in VIEWS]
        board(OUT / (body + ".jpg"), "New faces for %s, beside the painted one" % title, names, seen + [("The same in outline, from the front and the side", black(seen[0][1])), ("", black(seen[2][1]))])
    if "worn" in which:
        rows = [("On the full body, standing", row(turn=200, full=True)), ("Running", row(turn=215, full=True, clip="Run", at=.2)),
                ("Swinging", row(turn=215, wide=2.2, up=.2, clip="Swing", at=.35)), ("From behind, running", row(turn=20, pitch=25, wide=2.2, up=.2, clip="Run", at=.4))]
        rows += [("At play zoom %d on a 1080 line window: true size, then the same dots %s times larger" % (z, "three" if m == 3 else "two"), small(body, n, z, m)) for z, m in ((18, 3), (11, 2))]
        board(OUT / (body + "-worn.jpg"), "The same faces on the body, and as small as they are in play", names, rows)
    if "hides" in which:
        board(OUT / (body + "-hides.jpg"), "Every marking, in many hides, on every face", names[1:],
              [("%s" % ("Speckles", "Rings", "Bands", "Blotches", "Stripe", "Net", "Dipped", "Plain")[k], shoot([dict(body=body, guise=dressed(f, k), turn=212, **near) for f in range(1, n)], n - 1, C)) for k in range(8)])
    if "crests" in which:
        board(OUT / (body + "-crests.jpg"), "Every crest, on every face", names[1:],
              [(("Low ridge", "Sail", "Spines", "Swept back")[c - 31], shoot([dict(body=body, guise=[f, 0, c] + [0] * 6, turn=t, pitch=p, **near) for f in range(1, n)], n - 1, C))
               for c in (31, 32, 33, 34) for t, p in ((225, 0),)])


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:] or ["heads", "worn", "hides", "crests"])
