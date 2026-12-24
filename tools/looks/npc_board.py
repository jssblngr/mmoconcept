"""Boards of residents for the documents: rows of pictures with names beneath.

    from npc_board import board; board([[("Sella", image), ...], ...], "out.jpg", rows=["Before", "After"])
"""
from PIL import Image, ImageDraw, ImageFont

BACK, INK, GOLD = (31, 43, 45), (232, 228, 214), (240, 205, 120)


def font(size):
    for path in ("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", "DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(path, size)
        except OSError:
            pass
    return ImageFont.load_default(size)


def board(lines, path, rows=(), under=30, quality=88):
    side = 90 if rows else 0
    wide = side + max(sum(image.width for _, image in line) for line in lines)
    high = sum(line[0][1].height + (under if any(n for n, _ in line) else 0) for line in lines)
    out = Image.new("RGB", (wide, high), BACK)
    draw = ImageDraw.Draw(out)
    y = 0
    for i, line in enumerate(lines):
        x = side
        for name, image in line:
            out.paste(image, (x, y))
            if name:
                draw.text((x + image.width / 2, y + image.height + under / 2 - 1), name, INK, font(16), "mm")
            x += image.width
        if i < len(rows) and rows[i]:
            draw.text((side / 2, y + line[0][1].height / 2), rows[i], GOLD, font(18), "mm")
        y += line[0][1].height + (under if any(n for n, _ in line) else 0)
    out.save(path, quality=quality)


def cut(path, wide, tall):
    """The pictures of a sheet npc_shot.sh made."""
    sheet = Image.open(path).convert("RGB")
    return [sheet.crop((x, y, x + wide, y + tall)) for y in range(0, sheet.height, tall) for x in range(0, sheet.width, wide)]
