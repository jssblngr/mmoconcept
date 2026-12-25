"""The bare bodies and everything half worn, as the game shows them, to judge by eye. From the root, after an import:

    python3 tools/looks/under_board.py out.jpg MODE [bodies...]

whole, chest, hips, feet: each beside its painting, from the front, between, the side and the back. necks: from four sides.
faces: all five of each body. hands: hanging, from three sides each. mixed: trousers in boots, boots alone, a tunic alone and
over trousers. cloaks: all four over nothing. moves: running and swinging. A new garment is not done before its own mixes look
right in all of these, and from the game's camera (camera).
"""
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent)]
from face_bodies import BODIES  # noqa: E402
from under_sheets import MARKS, TALL, Figure, sheet  # noqa: E402

BARE = [""] * 5                    # Cloak, head, shirt, trousers, boots.
# How much of a figure a picture shows and where its middle is, in heights.
CUT = {"whole": (1.10, .50), "chest": (.34, .70), "hips": (.34, .42), "feet": (.22, .09)}
CHIN = {"dwarf_m": .80, "dwarf_f": .82, "halfling_m": .79, "halfling_f": .79, "thoom_m": .78, "thoom_f": .83}
# As tall as the game has them (painted.gd CAST), where the painted heads are others than theirs.
HIGH = {**TALL, "fen_m": 1.85, "fen_f": 1.80, "thoom_m": 1.44, "thoom_f": 1.52}
HANDS = {"fen_m": .50, "fen_f": .50, "thoom_m": .34, "thoom_f": .43}


def shoot(items, cell):
    """Pictures of every item from each of its views, in four processes at once."""
    out, order = [None] * len(items), sorted(range(len(items)), key=lambda i: items[i]["body"])
    k = min(4, len(items))
    parts = [order[i * len(items) // k:(i + 1) * len(items) // k] for i in range(k)]
    with tempfile.TemporaryDirectory() as d:
        runs = []
        for i, part in enumerate(parts):
            Path(d, "%d.json" % i).write_text(json.dumps({"items": [items[j] for j in part], "cols": 1, "cell": cell, "back": "808080"}))
            runs.append(subprocess.Popen(["sh", str(HERE / "gear_worn.sh"), "%s/%d.json" % (d, i), "%s/%d.png" % (d, i)],
                                         stdout=open("%s/%d.log" % (d, i), "w"), stderr=subprocess.STDOUT, env=dict(os.environ)))
        [r.wait() for r in runs]
        for i, part in enumerate(parts):
            wrong = {line.strip()[:160] for line in open("%s/%d.log" % (d, i)) if "ERROR" in line}
            if wrong:
                print(*sorted(wrong), sep="\n")
            im, y = Image.open("%s/%d.png" % (d, i)).convert("RGB"), 0
            for j in part:
                out[j] = []
                for _ in items[j]["views"]:
                    out[j].append(im.crop((0, y, cell, y + cell)))
                    y += cell
    return out


def view(b, turn, tall, mid, **more):
    hips = BODIES[b]["rest"]["Head"][1]
    head = HIGH[b] - hips
    return dict(turn=turn, wide=TALL[b] * tall / head, up=(TALL[b] * mid - hips) / head, **more)


def painted(b, turn, tall, mid, cell):
    f, m, im = Figure(b), MARKS[b], Image.open(sheet(b))
    px, y = TALL[b] * tall / f.metre, m["sole"] - TALL[b] * mid / f.metre
    x = f.views["front" if turn == 180 else "back"]["mid"] if turn != 90 else float(f.side[int(m["waist"])].mean())
    return im.crop((int(x - px / 2), int(y - px / 2), int(x + px / 2), int(y + px / 2))).resize((cell, cell), Image.LANCZOS)


def rows(mode, who, cell):
    full = lambda t: dict(turn=t, full=True)
    if mode in CUT:
        items = [dict(body=b, worn=BARE, views=[view(b, t, *CUT[mode]) for t in (180, 135, 90, 0)]) for b in who]
        for b, got in zip(who, shoot(items, cell)):
            p = [painted(b, t, *CUT[mode], cell) for t in (180, 90, 0)]
            row = [p[0], got[0], got[1], p[1], got[2], p[2], got[3]]
            # Whole figures are tall and narrow.
            yield [im.crop((cell // 4, 0, cell * 3 // 4, cell)) for im in row] if mode == "whole" else row
        return
    each = []
    for b in who:
        mid = CHIN.get(b, .855)
        if mode == "necks":
            each.append([dict(worn=BARE, views=[view(b, t, .21, mid) for t in (180, 135, 90, 20)])])
        elif mode == "faces":
            each.append([dict(worn=BARE, guise=[f] + [0] * 9, views=[view(b, t, .17, mid) for t in (180, 90)]) for f in range(1, 6)])
        elif mode == "hands":
            each.append([dict(worn=BARE, views=[view(b, t, .24, HANDS.get(b, .47), aside=s * (.27 if b == "thoom_m" else .24 if b in HANDS else .21) * TALL[b] / 1.8 / (HIGH[b] - BODIES[b]["rest"]["Head"][1])) for s, turns in ((-1, (180, 270, 0)), (1, (180, 90, 0))) for t in turns])])
        elif mode == "mixed":
            worn = ((["", "", "", "slate", "hide"], ((180, .34, .24), (60, .34, .24))), (["", "", "", "", "hide"], ((180, .34, .24), (60, .34, .24))),
                    (["", "", "rust", "", ""], ((180, .36, .46), (90, .36, .46), (20, .36, .46))), (["", "", "rust", "slate", ""], ((150, .36, .46),)))
            each.append([dict(worn=w, views=[view(b, *v) for v in vs]) for w, vs in worn])
        elif mode == "cloaks":
            each.append([dict(worn=[c, "", "", "", ""], views=[view(b, t, .62, .66) for t in turns]) for c, turns in
                         (("fern", (180, 60)), ("tide", (140, 20)), ("ember", (180, 60)), ("dusk", (140, 20)))])
        elif mode == "moves":
            each.append([dict(worn=["fern", "", "", "", ""], walk=5., views=[full(150), full(40)]), dict(worn=["ember", "", "", "", ""], walk=5., views=[full(90)]),
                         dict(worn=["tide", "", "", "", ""], clip="Swing", at=.25, hold="Sword", views=[full(150), full(20)]),
                         dict(worn=["", "", "rust", "", ""], walk=5., views=[full(120)]), dict(worn=["", "", "", "slate", "hide"], walk=5., views=[full(120)]),
                         dict(worn=["", "", "", "slate", ""], walk=5., views=[full(120)])])
        elif mode == "camera":
            each.append([dict(worn=w, views=[dict(turn=t, pitch=34, wide=TALL[b] * 1.7 / (HIGH[b] - BODIES[b]["rest"]["Head"][1]), up=-(TALL[b] * .5) / (HIGH[b] - BODIES[b]["rest"]["Head"][1]) + 0 * t) for t in (180, 60)])
                         for w in (BARE, ["", "", "", "slate", "hide"], ["", "", "rust", "", ""], ["ember", "", "", "", ""])])
        else:
            sys.exit(__doc__)
    flat = [dict(i, body=b) for b, items in zip(who, each) for i in items]
    got = iter(shoot(flat, cell))
    for items in each:
        yield [im for _ in items for im in next(got)]


if __name__ == "__main__":
    out, mode, *who = sys.argv[1:]
    cell = {"whole": 340, "necks": 300, "camera": 260}.get(mode, 280)
    board = list(rows(mode, who or list(MARKS), cell))
    wide = board[0][0].width
    sheet = Image.new("RGB", (wide * len(board[0]), cell * len(board)))
    for y, row in enumerate(board):
        for x, im in enumerate(row):
            sheet.paste(im, (x * wide, y * cell))
    sheet.save(out, quality=90)
    print(sheet.size)
