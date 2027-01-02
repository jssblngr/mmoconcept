"""The review boards: a body's painted face and its new ones, as the game wears them, same light, same scale.

    GODOT=<4.7.2> python3 tools/looks/face_board.py human_m ...     # writes docs/art/looks/faces/<body>.jpg and <body>-worn.jpg
    GODOT=<4.7.2> python3 tools/looks/face_board.py later           # later.jpg: the sixth, seventh and eighth of every body

Needs the faces built (face_build.sh) and the project imported once.
"""
import json
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from face_bodies import BODIES

ROOT = Path(__file__).resolve().parents[2]
HERE, OUT = ROOT / "tools/looks", ROOT / "docs/art/looks/faces"
INK, PALE, BACK = (243, 213, 138), (214, 222, 220), (31, 43, 47)
PITCH = 34          # game/motion.gd
C = 560


def font(size):
    for f in ("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", "/System/Library/Fonts/Helvetica.ttc"):
        if Path(f).exists():
            return ImageFont.truetype(f, size)
    return ImageFont.load_default(size)


def shoot(items, cols, cell):
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        (d / "jobs.json").write_text(json.dumps(dict(cols=cols, cell=cell, items=items)))
        subprocess.run(["sh", str(HERE / "face_worn.sh"), str(d / "jobs.json"), str(d / "out.png")], check=True, capture_output=True)
        return Image.open(d / "out.png").convert("RGB")


def board(path, title, names, rows):
    """rows: [(caption, image)], each image as many faces wide as there are names."""
    head, line, width = 96, 40, C * len(names)
    out = Image.new("RGB", (width, head + sum(line + im.height for _, im in rows)), BACK)
    d = ImageDraw.Draw(out)
    d.text((24, 14), title, INK, font(30))
    for i, n in enumerate(names):
        d.text((24 + i * C, 60), n, PALE, font(21))
    y = head
    for caption, im in rows:
        d.text((24, y + 8), caption, INK, font(20))
        out.paste(im, ((width - im.width) // 2, y + line))
        y += line + im.height
    most = 2800 if len(names) < 8 else 3240
    if width > most:
        out = out.resize((most, out.height * most // width), Image.LANCZOS)
    out.save(path, quality=88)
    print(path.relative_to(ROOT), out.size)


def play(body, n, zoom):
    """The size the game shows them on a window 1080 lines tall, which is `zoom` metres high, at the game's own tilt."""
    return shoot([dict(body=body, guise=[k] + [0] * 8, turn=200, pitch=PITCH, full=True) for k in range(n)], n, round(1080 / zoom * BODIES[body]["tall"] * 1.15))


def main(body):
    who, new = BODIES[body]["title"], [p["who"] for p in BODIES[body]["people"].values()]
    names = ["The painted face (0)"] + ["%d · %s" % (i + 1, w) for i, w in enumerate(new)]
    n = len(names)
    row = lambda **a: shoot([dict(body=body, guise=[k] + [0] * 8, **a) for k in range(n)], n, C)
    OUT.mkdir(parents=True, exist_ok=True)
    board(OUT / (body + ".jpg"), "New faces for %s, beside the painted one" % who, names,
          [(c, row(turn=t, pitch=p, wide=1.62 if "leaf" in BODIES[body] else 1.4)) for c, t, p in (("Front", 180, 0), ("Three-quarter", 215, 0), ("Side", 270, 0), ("Back", 0, 0), ("From above", 205, 50))])
    rows = [("On the full body, standing", row(turn=200, full=True)), ("Running", row(turn=215, full=True, clip="Run", at=.2)),
            ("Swinging", row(turn=215, wide=2.2, up=.2, clip="Swing", at=.35)), ("With the painted hood raised", row(turn=195, hood=True, wide=1.7))]
    for z in (18, 11):
        im = play(body, n, z)
        c, m = im.height, 3 if z == 18 else 2
        wide = Image.new("RGB", (C * n, c * m), (39, 54, 58))
        big = im.resize((im.width * m, im.height * m), Image.NEAREST)
        for k in range(n):
            wide.paste(im.crop((k * c, 0, k * c + c, c)), (k * C + 10, c * (m - 1) // 2))
            wide.paste(big.crop((k * c * m, 0, k * c * m + c * m, c * m)), (k * C + c + 20, 0))
        rows.append(("At play zoom %d on a 1080 line window: true size, then the same dots %s times larger" % (z, "three" if m == 3 else "two"), wide))
    board(OUT / (body + "-worn.jpg"), "The same faces on the body, and as small as they are in play", names, rows)


# How each body is framed, in heads (face_worn.gd), and what its people are called.
NEAR = dict(elf_f=(1.62, .42), elf_m=(1.62, .42), thoom_f=(1.75, .34), thoom_m=(1.95, .28), fen_f=(2.0, .50), fen_m=(2.45, .50))
PEOPLES = dict(human="Human", elf="Alder", dwarf="Dwarf", halfling="Halfling", zo="Knott", thoom="Frosk", fen="Minou")


def later(first=6, c=400):
    names = json.loads((ROOT / "game/data/guises.json").read_text())["faces"]
    who = [(p + "_" + s, k) for p in PEOPLES for s in "fm" for k in range(first, len(names[p + "_" + s]) + 1)]
    cols = len(who) // len(PEOPLES)
    im = shoot([dict(body=b, guise=[k] + [0] * 9, turn=197, wide=NEAR.get(b, (1.4, .42))[0], up=NEAR.get(b, (1.4, .42))[1]) for b, k in who], cols, c)
    line = 34
    out = Image.new("RGB", (cols * c, len(PEOPLES) * (c + line)), BACK)
    d = ImageDraw.Draw(out)
    for i, (b, k) in enumerate(who):
        x, y = i % cols * c, i // cols * (c + line)
        out.paste(im.crop((x, i // cols * c, x + c, i // cols * c + c)), (x, y + line))
        d.text((x + 10, y + 6), names[b][k - 1], INK, font(20))
        if i % cols == 0:
            d.text((x + c - 10, y + 6), PEOPLES[b[:-2]], PALE, font(20), anchor="ra")
    out.save(OUT / "later.jpg", quality=88)
    print("docs/art/looks/faces/later.jpg", out.size)


if __name__ == "__main__":
    if sys.argv[1:] == ["later"]:
        later()
    else:
        for b in sys.argv[1:] or BODIES:
            main(b)
