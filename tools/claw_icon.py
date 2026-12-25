"""Draw game/icons/own/claw.svg and claw-cord.svg, Old Marrow's claw loose and
on its cord (0.74). Ours, CC0.

    python3 tools/claw_icon.py

White shapes on nothing, like the rest of game/icons, so the game can tint them.
"""

import math
import pathlib

OUT = pathlib.Path(__file__).resolve().parent.parent / "game" / "icons" / "own"


def shape(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "z"


def claw(cx, cy, size, start, bend, thick):
    """A hook that narrows to a point: outer edge one way, inner edge back."""
    outer, inner = [], []
    for i in range(33):
        t = i / 32
        a = math.radians(start + bend * t)
        w = thick * (1 - t) ** .62 * (1 + .14 * math.sin(min(t * 9, math.pi)))
        for edge, r in ((outer, size + w), (inner, size - w * .8)):
            edge.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return outer + inner[::-1]


def ridge(cx, cy, size, start, bend, wide):
    """The groove along its side."""
    out, back = [], []
    for i in range(25):
        t = .2 + .5 * i / 24
        a = math.radians(start + bend * t)
        w = wide * math.sin(math.pi * i / 24)
        for edge, r in ((out, size + w + 10 * (1 - t)), (back, size - w + 10 * (1 - t))):
            edge.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return out + back[::-1]


def cord(points, wide):
    left, right = [], []
    for i, (x, y) in enumerate(points):
        a, b = points[max(i - 1, 0)], points[min(i + 1, len(points) - 1)]
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        n = (-(b[1] - a[1]) / d * wide, (b[0] - a[0]) / d * wide)
        left.append((x + n[0], y + n[1]))
        right.append((x - n[0], y - n[1]))
    return shape(left + right[::-1])


def write(name, paths):
    (OUT / name).write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><path fill="#ffffff" fill-rule="evenodd" d="{"".join(paths)}"/></svg>\n')


loose = (292, 300, 168, 262, -178, 74)
write("claw.svg", [shape(claw(*loose)), shape(ridge(*loose[:5], 9))])

hung = (300, 330, 104, 262, -172, 50)
loop = [(256 + math.sin(math.radians(d)) * 168 * (1 if abs(d) > 60 else .98),
         196 - math.cos(math.radians(d)) * 168 * (.92 if abs(d) < 90 else 1)) for d in range(-168, 169, 6)]
write("claw-cord.svg", [shape(claw(*hung)), shape(ridge(*hung[:5], 6)), cord(loop, 11),
                        shape([(232, 186 + 168), (292, 186 + 168), (300, 206 + 168), (224, 206 + 168)])])
