"""Boards of beards, as the game wears them: GODOT=<4.7.2> python3 tools/looks/beard_board.py [first ...]     # docs/art/looks/beards

Needs the beards built (beard_build.py) and the project imported.
"""
import json
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageDraw

from face_board import BACK, INK, PALE, font

ROOT = Path(__file__).resolve().parents[2]
HERE, OUT = ROOT / "tools/looks", ROOT / "docs/art/looks/beards"
FACES = json.loads((ROOT / "game/data/guises.json").read_text())["faces"]
WHO = {"human_m": "Human", "elf_m": "Alder", "halfling_m": "Halfling", "zo_m": "Knott", "dwarf_m": "Dwarf"}
TALL = {"human_m": 1.80, "elf_m": 1.88, "halfling_m": 1.14, "zo_m": 2.13, "dwarf_m": 1.40}


def shoot(items, cell):
    """One picture for each item, three runs of the game at a time."""
    n = max(1, min(3, len(items) // 4))
    parts = [items[k::n] for k in range(n)]

    def one(part):
        with tempfile.TemporaryDirectory() as d:
            d = Path(d)
            (d / "jobs.json").write_text(json.dumps(dict(cols=len(part), cell=cell, items=part)))
            subprocess.run(["sh", str(HERE / "beard_shot.sh"), str(d / "jobs.json"), str(d / "out.png")], check=True, capture_output=True)
            im = Image.open(d / "out.png").convert("RGB")
            return [im.crop((k * cell, 0, (k + 1) * cell, cell)) for k in range(len(part))]
    with ThreadPoolExecutor(n) as pool:
        got = list(pool.map(one, parts))
    return [got[k % n][k // n] for k in range(len(items))]


def far(body, guise, zoom, times, cell, **more):
    """As small as it is played, on a window 1080 lines tall that is zoom metres high: true size, and the same dots larger."""
    c = round(1080 / zoom * TALL[body] * 1.15)
    return dict(body=body, guise=guise, turn=205, pitch=34, full=True, **more), c, times


def small(items, cell):
    """items: what far() gives. One cell for each: true size at the left, larger beside it."""
    out = []
    for (item, c, m) in items:
        im = shoot([item], c)[0]
        tile = Image.new("RGB", (cell, cell), (39, 54, 58))
        big = im.resize((c * m, c * m), Image.NEAREST)
        top = big.crop((int(c * m * .16), 0, int(c * m * .84), min(c * m, cell)))
        one = im.crop((int(c * .25), 0, int(c * .75), c))
        tile.paste(one, (4, (cell - c) // 2))
        tile.paste(top, (cell - top.width, max(0, (cell - top.height) // 2)))
        out.append(tile)
    return out


def board(name, title, rows, cell, width=2400, label=270):
    """rows: [(name, note, [pictures])]"""
    cols = max(len(r[2]) for r in rows)
    out = Image.new("RGB", (label + cols * cell, 70 + len(rows) * (cell + 6)), BACK)
    d = ImageDraw.Draw(out)
    d.text((18, 18), title, INK, font(30))
    y = 70
    for who, note, pics in rows:
        d.text((18, y + 14), who, INK, font(26))
        d.multiline_text((18, y + 52), note, PALE, font(18), spacing=6)
        for k, im in enumerate(pics):
            out.paste(im, (label + k * cell, y))
        y += cell + 6
    if out.width > width:
        out = out.resize((width, out.height * width // out.width), Image.LANCZOS)
    OUT.mkdir(parents=True, exist_ok=True)
    out.save(OUT / (name + ".jpg"), quality=88)
    print("docs/art/looks/beards/%s.jpg" % name, out.size)


def first():
    c = 420
    men = [("human_m", 2, 7), ("human_m", 3, 7), ("zo_m", 2, 7), ("dwarf_m", 1, 9), ("dwarf_m", 5, 9)]
    items, tiny = [], []
    for body, face, n in men:
        g = [face, 0, 0, 0, 0, 0, 0, 0, 0]
        near = dict(wide=2.3, up=-.30) if n == 9 else dict(wide=1.75, up=.22)
        for t in (180, 215, 270):
            items.append(dict(body=body, guise=g, beard=n, turn=t, **near))
        items.append(dict(body=body, guise=g, beard=n, turn=210, do="run", at=.85, **near))
        items.append(dict(body=body, guise=g, beard=n, turn=195, do="swing", at=.24, **near))
        tiny.append(far(body, g, 11, 2, c, beard=n))
    pics = shoot(items, c)
    tiny = small(tiny, c)
    rows = [(FACES[b][f - 1], "%s, %d\n%s" % (WHO[b], f, "Full" if n == 7 else "Two plaits"), pics[k * 5:k * 5 + 5] + [tiny[k]]) for k, (b, f, n) in enumerate(men)]
    board("first", "The first two beards: front, three-quarter, side, running, swinging, and as small as they are in play (true size, and the same dots twice as large)", rows, c)


if __name__ == "__main__":
    for a in sys.argv[1:] or ["first"]:
        globals()[a]()
