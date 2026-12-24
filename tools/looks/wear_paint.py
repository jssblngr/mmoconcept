"""The one small picture that hats, helms and aprons share (game/headgear.gd, game/garb.gd).

    python3 tools/looks/wear_paint.py        # game/art/painted/wear.jpg

Four squares of 256: beaten steel and plaited straw above, knitted wool and plain cloth below. Each is
grey, painted light and dark round .5, and takes its colour from the mesh. Every stroke is laid by this
script. Needs numpy, Pillow and SciPy.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

OUT = Path(__file__).resolve().parents[2] / "game/art/painted/wear.jpg"
N = 256
dice = np.random.default_rng(61)


def cloud(scale, stretch=1.0):
    """Soft noise that meets itself at the edges, about 0, spread about 1."""
    x = ndimage.gaussian_filter(dice.standard_normal((N, N)), (scale, scale * stretch), mode="wrap")
    return x / x.std()


def strokes(count, long, wide, slant=0.0, wander=.4):
    """Brush marks laid over each other, each a little lighter or darker than the last."""
    out = np.zeros((N, N))
    y, x = np.mgrid[0:N, 0:N].astype(float)
    for _ in range(count):
        cx, cy = dice.random(2) * N
        a = slant + dice.standard_normal() * wander
        dx = (x - cx + N / 2) % N - N / 2
        dy = (y - cy + N / 2) % N - N / 2
        u = (dx * np.cos(a) + dy * np.sin(a)) / long
        v = (-dx * np.sin(a) + dy * np.cos(a)) / wide
        k = np.clip(1 - u * u - v * v, 0, 1)
        out = out * (1 - k * .75) + dice.standard_normal() * k * .75
    return out / out.std()


def steel():
    s = .50 + .02 * cloud(34) + .026 * strokes(420, 30, 4, 0, .3) + .014 * cloud(.8, 9)
    # Beaten: shallow dents that catch the light at one side.
    dents = np.zeros((N, N))
    y, x = np.mgrid[0:N, 0:N].astype(float)
    for _ in range(46):
        cx, cy, r = *(dice.random(2) * N), dice.uniform(8, 18)
        dx, dy = (x - cx + N / 2) % N - N / 2, (y - cy + N / 2) % N - N / 2
        k = np.exp(-(dx * dx + dy * dy) / r ** 2)
        dents += k * (dx + dy) / r * dice.uniform(.3, 1)
    s += .034 * dents
    # Old rust in a few places.
    return s - .09 * np.clip(cloud(7) - 1.7, 0, 1)


def straw():
    y, x = np.mgrid[0:N, 0:N].astype(float)
    band = 16.0
    row = np.floor(y / band)
    inside = (y / band) % 1
    # Flat plait, sewn round and round: each row is a line of slanting straws.
    lean = np.where(row % 2 > 0, 1, -1)
    straws = np.sin((x + lean * inside * 14) * 2 * np.pi / 8)
    s = .54 + .085 * straws * np.sin(np.pi * inside) - .20 * (1 - np.sin(np.pi * np.clip(inside, .02, .98))) ** 3
    return s + .035 * strokes(300, 12, 3, 0, .5) + .035 * cloud(20)


def knit():
    y, x = np.mgrid[0:N, 0:N].astype(float)
    wide, high = 16.0, 12.0
    u = (x / wide) % 1 - .5
    # Two slanting legs to a stitch.
    leg = np.abs(u) * 2
    rise = ((y / high) + leg * .8) % 1
    s = .50 + .16 * np.sin(np.pi * rise) * np.sin(np.pi * np.clip(leg, .03, .97)) - .07 * (leg < .12) - .05 * (leg > .92)
    return s + .03 * cloud(1.2) + .035 * cloud(22)


def cloth():
    weave = np.sin(np.arange(N) * 2 * np.pi / 4)
    s = .50 + .016 * weave[None, :] + .016 * weave[:, None] + .020 * strokes(420, 34, 5, np.pi / 2, .12) + .024 * cloud(34) + .012 * cloud(1)
    return s


def main():
    sheet = np.vstack([np.hstack([steel(), straw()]), np.hstack([knit(), cloth()])])
    grey = (np.clip(sheet, .08, .95) * 255).astype(np.uint8)
    Image.merge("RGB", [Image.fromarray(grey)] * 3).save(OUT, quality=90)
    print(OUT, OUT.stat().st_size)


if __name__ == "__main__":
    main()
