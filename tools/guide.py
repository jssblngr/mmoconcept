#!/usr/bin/env python3
"""The pictures in docs/beta-guide.md, cut from what game/tests/guide_views.gd renders.

    python3 tools/guide.py FOLDER

FOLDER holds its PNGs and ship.png, which is voyage_views.gd with wide=1600 ship:4:-2.6:11:2:17:1:11.
The places below are for 1600 x 900.
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
TO = ROOT/"docs/art/guide"
# left, top, right, bottom
CUTS = {
    "town": None,
    "ship": (360, 0, 1320, 540),
    "hunt": (340, 200, 1300, 740),
    "ledger": (760, 10, 1600, 830),
    "lucid": (510, 290, 1470, 890),
    "fallow": (400, 60, 1360, 600),
}
# What the numbers in the first picture stand beside.
MARKS = [(365, 64), (256, 788), (585, 847), (1012, 847), (70, 806)]


def marked(image):
    """Small gold numbers, drawn four times as large and brought down, so that they are round."""
    over = Image.new("RGBA", (image.width*4, image.height*4))
    draw = ImageDraw.Draw(over)
    font = ImageFont.load_default(size=100)
    for n, (x, y) in enumerate(MARKS, 1):
        box = [(x-20)*4, (y-20)*4, (x+20)*4, (y+20)*4]
        draw.ellipse(box, fill="#e8b64c", outline="#14211d", width=12)
        draw.text((x*4, y*4), str(n), font=font, fill="#14211d", anchor="mm", stroke_width=3)
    over = over.resize(image.size, Image.LANCZOS)
    return Image.alpha_composite(image.convert("RGBA"), over).convert("RGB")


def main():
    folder = Path(sys.argv[1])
    TO.mkdir(parents=True, exist_ok=True)
    for name, cut in CUTS.items():
        image = Image.open(folder/f"{name}.png").convert("RGB")
        if name == "town":
            image = marked(image)
        if cut:
            image = image.crop(cut)
        image.save(TO/f"{name}.jpg", quality=86, optimize=True)
        print(name, image.size)


main()
