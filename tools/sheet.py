"""Tile review frames into one labelled contact sheet. Needs Pillow.

    python3 tools/sheet.py out.jpg [--cols 6] [--crop WxH+X+Y] [--scale .5]
                           [--zoom 3] [--label "text"] frame.png ...

Frames come from game/tests/characters.gd. --crop cuts every frame first,
--scale shrinks it, and --zoom enlarges with square pixels, for play-size
frames. A frame given as "-" leaves its cell empty.
"""

import argparse
import sys

from PIL import Image, ImageDraw


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("frames", nargs="+")
    ap.add_argument("--cols", type=int, default=6)
    ap.add_argument("--crop")
    ap.add_argument("--scale", type=float, default=1.0)
    ap.add_argument("--zoom", type=int, default=1)
    ap.add_argument("--label", default="")
    ap.add_argument("--quality", type=int, default=88)
    a = ap.parse_args()
    cells = []
    for path in a.frames:
        if path == "-":
            cells.append(None)
            continue
        img = Image.open(path).convert("RGB")
        if a.crop:
            size, _, offset = a.crop.partition("+")
            w, h = map(int, size.split("x"))
            x, y = map(int, offset.split("+")) if offset else ((img.width - w) // 2, (img.height - h) // 2)
            img = img.crop((x, y, x + w, y + h))
        if a.scale != 1:
            img = img.resize((round(img.width * a.scale), round(img.height * a.scale)), Image.LANCZOS)
        if a.zoom != 1:
            img = img.resize((img.width * a.zoom, img.height * a.zoom), Image.NEAREST)
        cells.append(img)
    w, h = next(c for c in cells if c).size
    rows = -(-len(cells) // a.cols)
    top = 18 if a.label else 0
    sheet = Image.new("RGB", (w * min(a.cols, len(cells)), h * rows + top), (26, 34, 36))
    for i, c in enumerate(cells):
        if c:
            sheet.paste(c, ((i % a.cols) * w, top + (i // a.cols) * h))
    if a.label:
        ImageDraw.Draw(sheet).text((6, 3), a.label, fill=(230, 230, 220))
    sheet.save(a.out, quality=a.quality)
    print(a.out, sheet.size)


if __name__ == "__main__":
    sys.exit(main())
