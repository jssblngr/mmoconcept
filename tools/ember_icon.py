"""Draw game/icons/own/ember.svg, the Healer's ember (0.62). Ours, CC0.

    python3 tools/ember_icon.py

One white shape on nothing, like the rest of game/icons, so the game can tint it.
"""

import math
import pathlib

OUT = pathlib.Path(__file__).resolve().parent.parent / "game" / "icons" / "own" / "ember.svg"
CX, CY = 256, 286


def at(deg, r, squash=.86):
    a = math.radians(deg)
    return CX + math.sin(a) * r, CY - math.cos(a) * r * squash


def shape(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "z"


def crack(points, wide):
    """A crooked gap that narrows to nothing at both ends."""
    left, right = [], []
    for i, (x, y) in enumerate(points):
        a = points[max(i - 1, 0)]
        b = points[min(i + 1, len(points) - 1)]
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        n = (-(b[1] - a[1]) / d, (b[0] - a[0]) / d)
        w = wide * math.sin(math.pi * i / (len(points) - 1))
        left.append((x + n[0] * w, y + n[1] * w))
        right.append((x - n[0] * w, y - n[1] * w))
    return shape(left + right[::-1])


lump = [at(d, r) for d, r in [(8, 150), (46, 162), (82, 150), (112, 166), (150, 150), (186, 160),
                              (222, 148), (256, 164), (292, 150), (330, 158)]]
paths = [shape(lump),
         crack([(176, 214), (214, 250), (206, 292), (250, 318), (262, 366), (304, 392)], 13),
         crack([(330, 206), (304, 244), (318, 280), (288, 300), (284, 322)], 11),
         crack([(136, 306), (170, 316), (188, 346)], 8)]
for d, r in [(-72, 232), (-48, 250), (-24, 262), (0, 268), (24, 262), (48, 250), (72, 232)]:
    a, b, c = at(d - 4.2, 186, .95), at(d, r, .95), at(d + 4.2, 186, .95)
    paths.append(shape([a, b, c]))
OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><path fill="#ffffff" fill-rule="evenodd" d="{"".join(paths)}"/></svg>\n')
