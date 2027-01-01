"""Draw game/icons/own/plumb.svg, chalk.svg, thimble.svg and weight.svg: four of the
things people in Pebblewick are missing that the icon library has no picture of (0.109).
Ours, CC0.

    python3 tools/lost_icons.py

White shapes on nothing, like the rest of game/icons, so the game can tint them.
"""

import math
import pathlib

OUT = pathlib.Path(__file__).resolve().parent.parent / "game" / "icons" / "own"


def ring(cx, cy, r, squash=1.0):
    return shape([(cx + math.cos(i * math.tau / 40) * r, cy + math.sin(i * math.tau / 40) * r * squash) for i in range(40)])


def shape(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "z"


def turned(points, angle, cx=256, cy=256):
    a = math.radians(angle)
    return [(cx + (x - cx) * math.cos(a) - (y - cy) * math.sin(a), cy + (x - cx) * math.sin(a) + (y - cy) * math.cos(a)) for x, y in points]


def write(name, paths):
    (OUT / f"{name}.svg").write_text(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><path fill="#ffffff" fill-rule="evenodd" d="'
        + "".join(paths) + '"/></svg>\n')


# A lead weight on a string: a loop, the line, a collar, and a body that runs to a point.
write("plumb", [
    ring(256, 52, 32), ring(256, 52, 17),
    shape([(247, 82), (265, 82), (265, 226), (247, 226)]),
    shape([(214, 232), (298, 232), (298, 262), (214, 262)]),
    shape([(190, 274), (322, 274), (336, 306), (328, 352), (256, 492), (184, 352), (176, 306)]),
    # The light on one side of it.
    shape([(212, 296), (232, 296), (226, 344), (244, 420), (208, 346), (202, 314)]),
])

# A stub of chalk, worn at one end, and the line it has just drawn.
stub = [(150, 196), (372, 196), (392, 206), (398, 232), (398, 262), (392, 288), (372, 298), (150, 298), (128, 282), (116, 250), (124, 212)]
end = [(364 + math.cos(i * math.tau / 32) * 15, 247 + math.sin(i * math.tau / 32) * 34) for i in range(32)]
write("chalk", [
    shape(turned(stub, -38)), shape(turned(end, -38)),
    shape([(70, 436), (150, 424), (262, 440), (366, 426), (440, 436), (440, 462), (362, 450), (262, 466), (152, 448), (72, 460)]),
])

# A thimble: a rounded top, rows of dimples, a band at the foot.
top = [(256 + math.cos(math.pi + i * math.pi / 24) * 96, 178 + math.sin(math.pi + i * math.pi / 24) * 104) for i in range(25)]
dimples = []
for row in range(5):
    wide = 62 + row * 10
    many = 4 + row % 2
    for k in range(many):
        dimples.append(ring(256 - wide + 2 * wide * k / (many - 1), 148 + row * 46, 12))
write("thimble", [
    shape(top + [(386, 392), (126, 392)]), *dimples,
    shape([(112, 408), (400, 408), (410, 424), (410, 440), (400, 456), (112, 456), (102, 440), (102, 424)]),
])

# A brass weight for a pair of scales: a knob, a neck, a round body and its foot.
write("weight", [
    ring(256, 104, 50, .86),
    shape([(232, 138), (280, 138), (288, 176), (224, 176)]),
    shape([(188, 186), (324, 186), (362, 206), (372, 238), (372, 398), (140, 398), (140, 238), (150, 206)]),
    shape([(170, 236), (192, 226), (192, 372), (170, 372)]),
    shape([(122, 412), (390, 412), (390, 452), (122, 452)]),
])
