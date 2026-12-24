"""The review boards: the painted man and the three new ones, same light, same scale.

    GODOT=<4.7.2> python3 tools/looks/face_board.py          # writes docs/art/looks/faces/*.jpg

Needs the heads (face_build.py) and their review hair (face_hair.py), and the project imported once.
"""
import json
import subprocess
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
HERE, OUT = ROOT / "tools/looks", ROOT / "docs/art/looks/faces"
NAMES = ["The painted man (today)", "1 · West African, about 35", "2 · East Asian, about 45", "3 · Northern fisherman, past 70"]
# The colour of hands and arms on the body, to go with each face (painted_dyed.gdshader).
SKIN = [None, (.37, .25, .18), (.60, .43, .31), (.64, .45, .35)]
INK, PALE, BACK = (243, 213, 138), (214, 222, 220), (31, 43, 47)


def font(size):
    for f in ("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", "/System/Library/Fonts/Helvetica.ttc"):
        if Path(f).exists():
            return ImageFont.truetype(f, size)
    return ImageFont.load_default(size)


def shoot(items, cols, cell):
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        mask = np.asarray(Image.open(ROOT / "game/art/painted/human_m_mask.png")).copy()
        mask[..., :2] = 0            # only his skin changes, not his cloak
        Image.fromarray(mask).save(d / "skin.png")
        for i in items:
            if "mask" in i:
                i["mask"] = str(d / "skin.png")
        (d / "jobs.json").write_text(json.dumps(dict(cols=cols, cell=cell, items=items)))
        subprocess.run(["sh", str(HERE / "face_shot.sh"), str(d / "jobs.json"), str(d / "out.png")], check=True, capture_output=True)
        return Image.open(d / "out.png").convert("RGB")


def man(k, hair=True, **a):
    d = dict(id="human_m", **a)
    if k:
        d.update(face="human_m_%d" % k, mask="", skin=SKIN[k])
        if hair:
            d["hair"] = str(HERE / "face_hair" / ("human_m_%d_hair" % k))
    return d


def board(path, title, rows, width, note=None):
    """rows: [(caption, image)], each image four men wide."""
    head, line = 96, 40
    tall = head + sum(line + im.height for _, im in rows) + (44 if note else 0)
    out = Image.new("RGB", (width, tall), BACK)
    d = ImageDraw.Draw(out)
    d.text((24, 14), title, INK, font(30))
    for i, n in enumerate(NAMES):
        d.text((24 + i * width // 4, 60), n, PALE, font(21))
    y = head
    for caption, im in rows:
        d.text((24, y + 8), caption, INK, font(20))
        out.paste(im, ((width - im.width) // 2, y + line))
        y += line + im.height
    if note:
        d.text((24, y + 10), note, PALE, font(19))
    out.save(path, quality=90)
    print(path.relative_to(ROOT), out.size)


def play(zoom):
    """The size the game shows them on a window 1080 lines tall, which is `zoom` metres high, at the game's own tilt."""
    cell = round(1080 / zoom * 2.0)
    return shoot([man(k, turn=t, pitch=PITCH, full=True) for t in (200, 20) for k in range(4)], 8, cell)


PITCH = 34          # game/motion.gd


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    c = 620
    rows = [(n, shoot([man(k, turn=t, pitch=p, up=1.668, tall=.345) for k in range(4)], 4, c))
            for n, t, p in (("Front", 180, 0), ("Three-quarter", 215, 0), ("Side", 270, 0), ("Back", 0, 0), ("From above", 205, 50))]
    board(OUT / "heads.jpg", "Three new faces for the human man, beside the painted one", rows, c * 4)
    rows = [("On the full body, standing", shoot([man(k, turn=200, full=True) for k in range(4)], 4, c)),
            ("Running and swinging, to test the neck", shoot([man(k, turn=215, full=True, clip=a, at=b) for k, (a, b) in enumerate((("Run", .2), ("Run", .2), ("Swing", .35), ("Run", .45)))], 4, c))]
    rows.append(("With the painted hood raised", shoot([man(k, turn=195, up=1.65, tall=.42, hood=True) for k in range(4)], 4, c)))
    for z in (18, 11):
        im = play(z)
        n, m = im.width // 8, 3 if z == 18 else 2
        wide = Image.new("RGB", (c * 4, n * m), (39, 54, 58))
        big = im.resize((im.width * m, im.height * m), Image.NEAREST)
        for k in range(4):
            wide.paste(im.crop((k * n, 0, k * n + n, n)), (k * c + 10, n * (m - 1) // 2))
            wide.paste(big.crop((k * n * m, 0, k * n * m + n * m, n * m)), (k * c + n + 20, 0))
        rows.append(("At play zoom %d on a 1080 line window: true size, then the same dots %s times larger" % (z, "three" if m == 3 else "two"), wide))
    board(OUT / "bodies.jpg", "The same four on the body, and as small as they are in play", rows, c * 4)
    rows = [("Bald, ready for any hairstyle", shoot([man(k, False, turn=205, up=1.668, tall=.345) for k in range(4)], 4, c)),
            ("Close, as in a conversation", shoot([man(k, turn=200, up=1.665, tall=.25) for k in range(4)], 4, c))]
    board(OUT / "close.jpg", "Without hair, and close", rows, c * 4)
