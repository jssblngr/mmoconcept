#!/usr/bin/env python3
"""The picture of the Marigold while a new traveller sleeps (game/voyage/voyage.gd, sleep).

    python3 tools/landfall.py

Google's Nano Banana painted it (docs/art/passage/landfall/README.md). Two things are put right
here by hand, so that nobody has to pay for another picture: the flag at her stern had a hole
in it, and the lit windows ashore were too faint to see at the size the game shows them.
Writes game/art/landfall.jpg. Needs Pillow and NumPy.
"""
import pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parent.parent
FROM = ROOT / "docs/art/passage/landfall"
OUT = ROOT / "game/art/landfall.jpg"
FLAG = (420, 680)                      # where flag.png was cut out of another take of the same painting
ROUND = (55, 35, 205, 165)             # what is taken of it: the flag, and not the captain
ASHORE = (2000, 660, 2560, 880)        # the village and the lantern on its pier


def main():
    picture = Image.open(FROM / "painting.jpg").convert("RGB")
    flag = Image.open(FROM / "flag.png").convert("RGB")
    soft = Image.new("L", flag.size, 0)
    ImageDraw.Draw(soft).rounded_rectangle(ROUND, 14, fill=255)
    picture.paste(flag, FLAG, soft.filter(ImageFilter.GaussianBlur(5)))

    # Lamplight spreads a little. Only what is bright and warm gives any: windows and lanterns.
    a = np.asarray(picture).astype(float) / 255
    x0, y0, x1, y1 = ASHORE
    lit = np.zeros(a.shape[:2])
    part = a[y0:y1, x0:x1]
    lit[y0:y1, x0:x1] = np.clip((part[..., 0] - .62) * 4, 0, 1) * np.clip((part[..., 0] - part[..., 2] - .28) * 5, 0, 1)
    lamp = Image.fromarray((lit * 255).astype("uint8"))
    for wide, much in [(3, .9), (9, 2.6), (26, 5.0)]:
        glow = np.asarray(lamp.filter(ImageFilter.GaussianBlur(wide))).astype(float)[..., None] / 255
        a = 1 - (1 - a) * (1 - np.clip(glow * much, 0, 1) * np.array([1.0, .70, .30]))
    Image.fromarray((a * 255).round().astype("uint8")).save(OUT, quality=93, subsampling=0)
    print("Wrote %s, %d x %d" % (OUT.relative_to(ROOT), *picture.size))


if __name__ == "__main__":
    main()
