#!/usr/bin/env python3
"""The pictures in the schoolhouse's books (0.122), from docs/art/school to game/art/books.

    python3 tools/school/pictures.py

Each is cut to what is drawn on it, its paper made quite white and its edges let out into
that white. The book lays them on its page by multiplying (book.gd), so white becomes the
colour of the page and no edge shows. The manual's has most of its colour taken out.
"""
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
FROM = ROOT/"docs/art/school"
TO = ROOT/"game/art/books"
WIDE = 880          # twice as wide as on the page, for a fine screen
COLOUR = {"manual_scales": .30}


def paper(image):
    """White where the paper is: every channel stretched up to what the corners are."""
    w, h = image.size
    spots = [image.crop(box) for box in [(4, 4, 40, 40), (w-40, 4, w-4, 40), (4, h-40, 40, h-4), (w-40, h-40, w-4, h-4)]]
    tone = [min(sorted(s.getchannel(c).tobytes())[200] for s in spots) for c in range(3)]
    return Image.merge("RGB", [image.getchannel(c).point(lambda v, t=tone[c]: min(255, round(v*255/(t-3)))) for c in range(3)])


def drawn(image):
    dark = ImageChops.invert(image.convert("L")).point(lambda v: 255 if v > 14 else 0).filter(ImageFilter.MedianFilter(5))
    l, t, r, b = dark.getbbox()
    return image.crop((max(0, l-10), max(0, t-10), min(image.width, r+10), min(image.height, b+10)))


def let_out(image):
    """The outermost dots go to white, so that a cut edge never shows as a line."""
    mask = Image.new("L", image.size, 0)
    ImageDraw.Draw(mask).rectangle((9, 9, image.width-10, image.height-10), fill=255)
    return Image.composite(image, Image.new("RGB", image.size, "white"), mask.filter(ImageFilter.GaussianBlur(4)))


def main():
    for path in sorted(FROM.glob("*.jpg")):
        if not path.with_suffix(".json").exists():
            continue            # a render, not a painting
        image = let_out(drawn(paper(Image.open(path).convert("RGB"))))
        if image.width > WIDE:
            image = image.resize((WIDE, round(image.height*WIDE/image.width)), Image.LANCZOS)
        image = ImageEnhance.Color(image).enhance(COLOUR.get(path.stem, .94))
        image.save(TO/path.name, quality=86, optimize=True)
        print(path.stem, image.size, (TO/path.name).stat().st_size//1024, "KB")


if __name__ == "__main__":
    main()
