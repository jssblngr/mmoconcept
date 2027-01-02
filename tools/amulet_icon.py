"""Draw game/icons/own/amulet.svg, the moonstone amulet of the closed beta (0.114): a
chunk broken off the moon, on a cord. Ours, CC0. Not icons/goods/moonstone.svg, which is
the crystal ball that Healers used to carry.

    python3 tools/amulet_icon.py

White shapes on nothing, like the rest of game/icons, so the game can tint them. The
craters are half see-through, so they are a darker shade of whatever the stone is.
"""

import math
import pathlib

OUT = pathlib.Path(__file__).resolve().parent.parent / "game" / "icons" / "own"


def shape(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "z"


def cord(points, wide):
    left, right = [], []
    for i, (x, y) in enumerate(points):
        a, b = points[max(i - 1, 0)], points[min(i + 1, len(points) - 1)]
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        n = (-(b[1] - a[1]) / d * wide, (b[0] - a[0]) / d * wide)
        left.append((x + n[0], y + n[1]))
        right.append((x - n[0], y - n[1]))
    return shape(left + right[::-1])


def pit(cx, cy, r, squash=1.0, lean=0):
    """A crater seen from above is round, and narrower toward the rim of the moon."""
    a = math.radians(lean)
    ring = [(math.cos(math.tau * i / 40) * r, math.sin(math.tau * i / 40) * r * squash) for i in range(40)]
    return shape([(cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a)) for x, y in ring])


def bitten(points, at, r):
    """The edge from points[at] to the next, with half a crater in the middle of it: the break went through it."""
    (ax, ay), (bx, by) = points[at], points[at + 1]
    mx, my, along = (ax + bx) / 2, (ay + by) / 2, math.atan2(by - ay, bx - ax)
    arc = [(mx - math.cos(along) * r * math.cos(t) - math.sin(along) * r * math.sin(t),
               my - math.sin(along) * r * math.cos(t) + math.cos(along) * r * math.sin(t)) for t in (math.pi * i / 14 for i in range(15))]
    return points[:at + 1] + arc + points[at + 1:]


# The old outside of the moon is round, below and to the left. Everything else is broken.
round_side = [(290 + math.cos(math.radians(d)) * 206, 290 + math.sin(math.radians(d)) * 206) for d in range(70, 206, 5)]
broken = [(128, 164), (186, 148), (208, 116), (256, 128), (304, 112), (336, 154), (392, 166), (378, 222), (430, 276),
          (392, 322), (414, 388), (366, 420)]
# One crater the break went through.
broken = bitten(broken, 7, 21)
stone = round_side + broken

# Up round the neck from a turn of cord about the top of it.
loop = [(256 + math.sin(t) * 140 * math.sin(t / 2) ** .8, 134 - (1 - math.cos(t)) * 58) for t in
        (math.tau * i / 60 for i in range(0, 61))]

pits = [(212, 250, 52), (296, 366, 36), (188, 372, 23, .85, 45), (312, 210, 21), (128, 300, 21, .55, 80),
        (254, 452, 24, .5, 6), (270, 300, 12)]
holes = "".join(pit(*p) for p in pits)
(OUT / "amulet.svg").write_text(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><path fill="#ffffff" fill-rule="evenodd" '
    f'd="{shape(stone)}{holes}"/><path fill="#ffffff" fill-opacity=".45" d="{holes}"/>'
    f'<path fill="#ffffff" d="{cord(loop, 11)}"/></svg>\n')
