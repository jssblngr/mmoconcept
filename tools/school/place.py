#!/usr/bin/env python3
"""Levels the ground under the schoolhouse and the bunkhouse and treads the paths to their doors (0.125).

    python3 tools/school/place.py

Writes game/world/tiles/7_20_height.png and 7_20_ground.png, both from what the land does by
itself, so it can be run again. Then bake: godot --headless -s world/rebake.gd, in game/.
A tile's own picture can only add to the land (game/world/ground.gd), so each stands
level with the highest corner of its plot and the rest is filled up to it.
"""
import math, pathlib
import numpy as np
from PIL import Image

GAME = pathlib.Path(__file__).resolve().parents[2] / "game"
WEST, NORTH = 1344, 4032          # the tile's north-west corner
# The middle of each floor, metres above the sea, how far out it is level, a little more
# before the door, and the width of the bank round it.
SCHOOL = ((1363.0, 3949.5), 2.50, (6.1, 4.8), 2.6, 9.0)
BUNKHOUSE = ((1377.5, 3951.0), 3.05, (3.7, 3.3), 1.6, 3.8)
EARTH, GRASS = (140, 95, 55), (90, 140, 50)
PATHS = [[(1363, 3946), (1363, 3942), (1362.2, 3938), (1361.4, 3934), (1361.2, 3930)],
         [(1379.2, 3948.6), (1379, 3946), (1376.6, 3944), (1371, 3942.6), (1363, 3942)]]

def relief():
    a = np.asarray(Image.open(GAME / "world/relief.png").convert("RGB")).astype(float)
    return (a[..., 0] * 256 + a[..., 1]) / 65535 * 64

def lie(z, e, n):
    """The land here, as ground.gd relief_at has it."""
    h, w = z.shape
    fx, fy = e / 8 - .5, (h * 8 - n) / 8 - .5
    ix, iy = math.floor(fx), math.floor(fy)
    def part(t):
        return [(1-t)**3/6, (3*t**3-6*t*t+4)/6, (-3*t**3+3*t*t+3*t+1)/6, t**3/6]
    wx, wy = part(fx-ix), part(fy-iy)
    return sum(z[min(max(iy-1+b, 0), h-1), min(max(ix-1+a, 0), w-1)] * wx[a] * wy[b] for a in range(4) for b in range(4))

def main():
    z = relief()
    high = np.zeros((192, 192), int)
    ground = np.asarray(Image.open(GAME / "world/tiles/7_20_ground.png").convert("RGB")).copy()
    for row in range(192):
        for col in range(192):
            e, n = WEST + col + .5, NORTH - row - .5
            for (east, north), level, half, before, bank in (SCHOOL, BUNKHOUSE):
                south = half[1] + (before if n < north else 0)
                away = math.hypot(max(0, abs(e - east) - half[0]), max(0, abs(n - north) - south))
                if away < bank:
                    t = 1 - away / bank
                    high[row, col] = max(high[row, col], round(max(0, level - lie(z, e, n)) * t * t * (3 - 2 * t) / 4 * 765))
            near = 9
            if 1355 < e < 1385 and 3925 < n < 3950:
                near = min(math.dist((e, n), np.add(a, np.subtract(b, a) * k / 8)) for path in PATHS for a, b in zip(path, path[1:]) for k in range(9))
            if near < 1.15 and tuple(ground[row, col]) == GRASS:
                ground[row, col] = EARTH
    # Three channels make three steps of each grey (ground.gd takes their mean).
    grey = np.stack([(high + k) // 3 for k in range(3)], 2).astype(np.uint8)
    Image.fromarray(grey).save(GAME / "world/tiles/7_20_height.png")
    Image.fromarray(ground).save(GAME / "world/tiles/7_20_ground.png")
    print("filled up by at most %.2f m" % (high.max() / 765 * 4))

main()
