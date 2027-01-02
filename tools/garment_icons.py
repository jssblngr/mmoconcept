"""Draw game/icons/own/{sun-tabard,skirt-long,dress,coif,shirt-fine,pin}.svg. Ours, CC0.

    python3 tools/garment_icons.py

The six things to wear game-icons.net has nothing close to. White on transparent for
tinting, like the rest: the seams are cut out of the shape. Each is drawn large
with OpenCV and its outline traced, so a curve is many short straight lines.
"""
import pathlib

import cv2
import numpy as np

OUT = pathlib.Path(__file__).resolve().parents[1] / "game/icons/own"
K = 4                       # drawn at 2048, written at 512
SEAM = 13


def curve(*points, steps=24):
    """A smooth line through the points (Catmull-Rom)."""
    p = np.array(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    t = np.linspace(0, 1, steps, endpoint=False)[:, None]
    out = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2
                         + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack(out + [p[-2:-1]])


def mirror(line):
    return np.column_stack([512 - line[:, 0], line[:, 1]])[::-1]


class Picture:
    def __init__(self):
        self.at = np.zeros((512 * K, 512 * K), np.uint8)

    def _px(self, line):
        return np.round(np.asarray(line) * K).astype(np.int32)

    def fill(self, *lines, on=255):
        cv2.fillPoly(self.at, [self._px(np.vstack(lines))], on)

    def both(self, half, on=255):
        """A shape given by its left side, top to bottom."""
        self.fill(half, mirror(half), on=on)

    def cut(self, line, wide=SEAM):
        cv2.polylines(self.at, [self._px(line)], False, 0, round(wide * K), cv2.LINE_8)

    def dot(self, x, y, r, on=0):
        cv2.circle(self.at, (round(x * K), round(y * K)), round(r * K), on, -1)

    def write(self, name):
        found, _ = cv2.findContours(self.at, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)
        path = ""
        for c in found:
            if cv2.contourArea(c) < 60 * K * K / 4:
                continue
            c = cv2.approxPolyDP(c, .35 * K, True)[:, 0] / K
            path += "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in c) + "z"
        svg = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">'
               f'<path fill="#ffffff" fill-rule="evenodd" d="{path}"/></svg>\n')
        (OUT / f"{name}.svg").write_text(svg)


def tabard():
    p = Picture()
    p.both(np.vstack([curve((206, 40), (150, 58), (112, 84)), curve((112, 84), (132, 200), (136, 300), (104, 478))]))
    p.fill(curve((196, 30), (214, 92), (256, 112), (298, 92), (316, 30)), on=0)
    p.cut([(120, 268), (392, 268)], 15)                      # the belt
    p.cut([(120, 306), (392, 306)], 15)
    p.cut([(256, 306), (256, 500)], 15)                      # the slit it rides with
    c = np.array([256, 188])                                 # the sun
    p.dot(*c, 23)
    for i in range(12):
        a = i * np.pi / 6
        d, n = np.array([np.sin(a), -np.cos(a)]), np.array([np.cos(a), np.sin(a)])
        far = 66 if i % 2 == 0 else 58                       # The Requited's rays point inward.
        p.fill([c + d * far - n * 10, c + d * 33, c + d * far + n * 10], on=0)
    p.write("sun-tabard")


def skirt():
    p = Picture()
    p.both(np.vstack([[(196, 34), (194, 76)], curve((194, 76), (170, 170), (146, 300), (104, 462)),
                      curve((104, 462), (150, 480), (204, 476), (256, 486))]))
    p.cut([(180, 80), (332, 80)])                            # the band
    for x, y, u, v in [(226, 118, 196, 478), (256, 150, 256, 490)]:
        line = curve((x, y), ((x + u) / 2 + 3, (y + v) / 2), (u, v))
        p.cut(line, 11)
        if x != 256:
            p.cut(mirror(line), 11)
    p.write("skirt-long")


def dress():
    p = Picture()
    p.both(np.vstack([curve((190, 34), (152, 50), (128, 62)), curve((128, 62), (104, 108), (92, 158)), [(92, 158), (150, 174)],
                      curve((150, 174), (166, 140), (172, 118)), curve((172, 118), (184, 160), (186, 206)),
                      curve((186, 206), (152, 320), (104, 470)), curve((104, 470), (150, 486), (204, 482), (256, 490))]))
    p.fill(curve((196, 26), (206, 84), (256, 112), (306, 84), (316, 26)), on=0)          # the low round neck
    for side in (lambda l: l, mirror):
        p.cut(side(curve((148, 56), (164, 90), (172, 124))), 9)                          # the sleeve
        p.cut(side(curve((222, 222), (200, 340), (190, 482))), 11)                       # the folds
    p.cut([(180, 208), (332, 208)])                          # the waist
    p.cut([(256, 226), (256, 492)], 11)
    p.write("dress")


def coif():
    p = Picture()
    p.both(np.vstack([curve((256, 30), (176, 54), (134, 130), (132, 220), (142, 300)),
                      curve((142, 300), (112, 372), (62, 424)), curve((62, 424), (150, 470), (256, 484))]))
    face = curve((256, 122), (204, 142), (182, 206), (194, 272), (256, 318))
    p.fill(face, mirror(face), on=0)
    # The rings, in rows, keeping clear of the face and the edge.
    solid = cv2.erode(p.at, np.ones((K * 34, K * 34), np.uint8))
    for j, y in enumerate(range(60, 470, 27)):
        for x in np.arange(256 - 27 * 9 + (j % 2) * 13.5, 500, 27):
            if 0 <= x < 512 and solid[int(y * K), int(x * K)]:
                p.fill(curve((x - 9, y - 3), (x, y + 6), (x + 9, y - 3)), curve((x + 9, y - 3), (x, y - 1), (x - 9, y - 3)), on=0)
    p.write("coif")


def shirt():
    p = Picture()
    p.both(np.vstack([curve((212, 52), (160, 70), (112, 98)), curve((112, 98), (74, 200), (40, 356)),
                      curve((40, 356), (64, 372), (96, 376)), curve((96, 376), (122, 300), (146, 238)),
                      curve((146, 238), (150, 340), (140, 462)), curve((140, 462), (196, 474), (256, 474))]))
    p.fill([(216, 44), (256, 112), (296, 44)], on=0)
    for side in (lambda l: np.asarray(l, float), lambda l: mirror(np.asarray(l, float))):
        p.fill(side([(208, 40), (178, 74), (212, 138), (252, 116)]))     # the collar
        p.cut(side([(208, 40), (178, 74), (212, 138), (254, 114)]), 10)
        p.cut(side(curve((148, 100), (140, 160), (146, 246))), 11)       # the sleeve
        p.cut(side([(46, 326), (110, 346)]), 11)                         # the cuff
    p.cut([(236, 128), (236, 490)], 10)                      # the placket
    p.cut([(276, 128), (276, 490)], 10)
    for y in (168, 236, 304, 372, 440):
        p.dot(256, y, 8)
    p.write("shirt-fine")


def pin():
    """The Bishop's: long, silver, with a raven's head on the end of it."""
    p = Picture()
    a, b = np.array([86., 446]), np.array([330., 190])        # the point, and where the head sits
    d = (b - a) / np.linalg.norm(b - a)
    n = np.array([-d[1], d[0]])
    p.fill([a, b + n * 13, b - n * 13])
    p.fill([b - d * 30 - n * 26, b - d * 30 + n * 26, b - d * 12 + n * 26, b - d * 12 - n * 26])
    p.fill(curve((318, 204), (300, 150), (326, 98), (380, 82), (424, 106)),               # the crown, and out to the beak
           curve((424, 106), (462, 122), (486, 166)), curve((486, 166), (450, 160), (420, 164)),
           curve((420, 164), (404, 196), (366, 214), (318, 204)))
    p.dot(384, 122, 11)
    p.cut(curve((424, 140), (452, 142), (474, 156)), 7)
    p.write("pin")


if __name__ == "__main__":
    tabard(), skirt(), dress(), coif(), shirt(), pin()
