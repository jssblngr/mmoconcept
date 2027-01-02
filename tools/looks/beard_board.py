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


def titles():
    import re
    return {int(n): t for n, t in re.findall(r'^\t(\d+): \{"title": "([^"]+)"', (ROOT / "game/beard.gd").read_text(), re.M)}


def guise(face, beard=0, skin=0, tone=0, chin=0):
    return [face, skin, 0, tone, beard, chin, 0, 0, 0, 0]


def shared():
    """Every shared beard on every people, another man each time."""
    c, t = 340, titles()
    order = {"human_m": (2, 4, 5, 5, 3, 4, 2, 4, 1), "elf_m": (1, 2, 3, 4, 5, 1, 4, 3, 2), "halfling_m": (1, 2, 5, 4, 4, 1, 2, 4, 3), "zo_m": (1, 3, 5, 4, 5, 1, 4, 4, 2), "dwarf_m": (1, 2, 3, 4, 5, 1, 3, 4, 2)}
    ns = (1, 2, 3, 4, 5, 6, 7, 8, 15)
    items = [dict(body=b, guise=guise(f, n), turn=207, wide=1.6, up=.17) for b, fs in order.items() for n, f in zip(ns, fs)]
    pics = shoot(items, c)
    note = lambda b: "\n".join("%d %s on %s" % (n, t[n], FACES[b][f - 1]) for n, f in zip(ns, order[b]))
    board("shared", "The beards that five peoples share", [(WHO[b], note(b), pics[k * 9:k * 9 + 9]) for k, b in enumerate(order)], c, label=330, width=2800)


def dwarves():
    """What only Dwarves may have: front, three-quarter, side, hooded, whole, and small."""
    c, t = 400, titles()
    who = {9: 1, 10: 5, 11: 5, 12: 3, 13: 4, 14: 2}
    items = []
    for n, f in who.items():
        near = dict(body="dwarf_m", guise=guise(f, n), wide=2.6, up=-.46)
        items += [dict(near, turn=180), dict(near, turn=215), dict(near, turn=262), dict(near, turn=200, hood=True), dict(near, turn=200, full=True)]
    pics = shoot(items, c)
    tiny = small([far("dwarf_m", guise(f, n), 11, 3, c) for n, f in who.items()], c)
    board("dwarves", "What only Dwarves may have, 9 to 14: front, three-quarter, side, under a hood, whole, and as small as in play", [("%d %s" % (n, t[n]), "on " + FACES["dwarf_m"][f - 1], pics[k * 5:k * 5 + 5] + [tiny[k]]) for k, (n, f) in enumerate(who.items())], c, width=2600)


def arrive():
    """The Dwarves as they come, beside the painted one."""
    c, n = 420, len(FACES["dwarf_m"]) + 1
    a = [dict(body="dwarf_m", guise=guise(f), turn=195, wide=2.6, up=-.42) for f in range(n)]
    b = [dict(body="dwarf_m", guise=guise(f), turn=200, full=True) for f in range(n)]
    pics = shoot(a + b, c)
    board("arrive", "The Dwarves as they come: painted, " + ", ".join(FACES["dwarf_m"]), [("Close", "", pics[:n]), ("Whole", "", pics[n:])], c, label=130)


def colours():
    c = 250
    items = [dict(body="human_m", guise=guise(4, 7, skin=s, tone=t), turn=200, wide=1.35, up=.2) for s in (1, 12) for t in range(1, 19)]
    pics = shoot(items, c)
    board("colours", "All eighteen colours on the palest and the darkest skin", [("Palest" if k < 2 else "Darkest", "", pics[k * 9:k * 9 + 9]) for k in range(4)], c, label=130)


def moving():
    c, t = 330, titles()
    acts = (("Running", dict(do="run", at=.8, turn=207)), ("Turning", dict(do="turn", at=.35, turn=190)), ("Swinging", dict(do="swing", at=.20, turn=195)), ("Falling", dict(do="fall", at=.45, turn=210)), ("Head bent", dict(do="nod", at=1.2, turn=215)),
            ("Over his shoulder", dict(do="look", at=1.2, turn=200)), ("Leaning", dict(do="lean", at=1.6, turn=240)))
    men = [("dwarf_m", 1, 9), ("dwarf_m", 5, 10), ("dwarf_m", 5, 11), ("dwarf_m", 3, 12), ("dwarf_m", 4, 13), ("dwarf_m", 2, 14), ("human_m", 4, 8), ("zo_m", 4, 8)]
    items = [dict(body=b, guise=guise(f, n), wide=2.5 if b == "dwarf_m" else 2.0, up=-.34 if b == "dwarf_m" else .02, **a) for b, f, n in men for _, a in acts]
    pics = shoot(items, c)
    board("moving", "On the move: " + ", ".join(a.lower() for a, _ in acts), [(t[n], "%s, %s" % (FACES[b][f - 1], WHO[b]), pics[k * 7:k * 7 + 7]) for k, (b, f, n) in enumerate(men)], c, label=250)


def small_():
    """Every beard as small as it is played, at the ordinary view and the nearest one."""
    t = titles()
    rows = []
    for zoom, m in ((18, 3), (11, 2)):
        for body, men in (("human_m", {n: 4 for n in (1, 2, 3, 4, 5, 6, 7, 8, 15)}), ("dwarf_m", {9: 1, 10: 5, 11: 5, 12: 3, 13: 4, 14: 2})):
            ns = list(men)
            c = round(1080 / zoom * TALL[body] * 1.15)
            ims = shoot([far(body, guise(men[n], n), zoom, m, 0)[0] for n in ns], c)
            top = [im.crop((int(c * .2), 0, int(c * .8), int(c * .62))) for im in ims]
            one = top[0].width
            w, h = one * m + one + 6, top[0].height * m
            strip = Image.new("RGB", (w * len(ims), h), (39, 54, 58))
            for k, im in enumerate(top):
                strip.paste(im, (k * w + 2, 6))
                strip.paste(im.resize((im.width * m, im.height * m), Image.NEAREST), (k * w + one, 0))
            rows.append(("%s, %s" % (WHO[body], "the ordinary view" if zoom == 18 else "the nearest view"), ", ".join(t[n] for n in ns), strip))
    wide = max(r[2].width for r in rows)
    out = Image.new("RGB", (wide, 60 + sum(r[2].height + 62 for r in rows)), BACK)
    d = ImageDraw.Draw(out)
    d.text((14, 12), "As small as they are in play, on a window 1080 lines tall: true size, and the same dots larger", INK, font(26))
    y = 60
    for who, note, strip in rows:
        d.text((14, y + 4), who, INK, font(22))
        d.text((14, y + 32), note, PALE, font(17))
        out.paste(strip, (0, y + 58))
        y += strip.height + 62
    out.save(OUT / "play-size.jpg", quality=90)
    print("docs/art/looks/beards/play-size.jpg", out.size)


def first():
    c = 420
    men = [("human_m", 2, 7), ("human_m", 3, 7), ("zo_m", 2, 7), ("dwarf_m", 1, 9), ("dwarf_m", 5, 9)]
    items, tiny = [], []
    for body, face, n in men:
        g = guise(face)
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
    for a in sys.argv[1:] or ["shared", "dwarves", "arrive", "colours", "moving", "small_"]:
        globals()[a]()
