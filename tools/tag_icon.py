"""Draw game/icons/own/tag.svg, the luggage tag from the Marigold's first crossing
(0.101). Ours, CC0.

    python3 tools/tag_icon.py

White shapes on nothing, like the rest of game/icons, so the game can tint them. What
is cut out of the brass shows the socket behind it: a ship on two waves.
"""

import math
import pathlib

OUT = pathlib.Path(__file__).resolve().parent.parent / "game" / "icons" / "own"


def shape(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "z"


def ring(cx, cy, r):
    return shape([(cx + math.cos(math.radians(a)) * r, cy + math.sin(math.radians(a)) * r) for a in range(0, 360, 10)])


def cord(points, wide):
    left, right = [], []
    for i, (x, y) in enumerate(points):
        a, b = points[max(i - 1, 0)], points[min(i + 1, len(points) - 1)]
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        n = (-(b[1] - a[1]) / d * wide, (b[0] - a[0]) / d * wide)
        left.append((x + n[0], y + n[1]))
        right.append((x - n[0], y - n[1]))
    return shape(left + right[::-1])


def corner(cx, cy, r, start):
    return [(cx + math.cos(math.radians(start + a)) * r, cy + math.sin(math.radians(start + a)) * r) for a in range(0, 91, 15)]


# A plate with its upper corners cut off, as a label has them.
plate = [(206, 190), (306, 190), (376, 260)] + corner(350, 458, 26, 0) + corner(162, 458, 26, 90) + [(136, 260)]

hull = [(182, 366), (330, 366), (304, 410), (208, 410)]
sail = [(262, 268), (262, 354), (322, 354)]
jib = [(250, 284), (250, 354), (200, 354)]


def wave(y):
    top = [(170 + i * 4, y + math.sin(i / 43 * math.tau * 2.5) * 7) for i in range(44)]
    return shape(top + [(x, v + 12) for x, v in top[::-1]])


# Up round the neck and back to the eye.
loop = [(256 + math.sin(t) * 150 * math.sin(t / 2) ** .8, 203 - (1 - math.cos(t)) * 84) for t in
        (math.tau * i / 60 for i in range(1, 60))]

paths = [shape(plate), ring(256, 228, 17), shape(hull), shape(sail), shape(jib), wave(428), cord(loop, 9)]
(OUT / "tag.svg").write_text(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><path fill="#ffffff" fill-rule="evenodd" '
    f'd="{"".join(paths[:-1])}"/><path fill="#ffffff" d="{paths[-1]}"/></svg>\n')
