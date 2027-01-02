"""Boards of the women's hair and what is worn in it, as the game wears them:
    python3 tools/looks/hair_women.py out.jpg halfling_f:1 --styles 22,24 [--ornaments 0,1] [--views front,three,side,back] [--cell 420] [--wear plate_chest,flax,slate]
A row for every look and a column for every view. Import once first. GODOT is the 4.7.2 editor.
    python3 tools/looks/hair_women.py boards [bodies ornaments play motion scarves hats]      # those in docs/art/looks/hair"""
import argparse, json, os, re, subprocess, sys, tempfile
from pathlib import Path

from PIL import Image, ImageDraw

from hair_board import font, STYLES
from hair_heads import HEADS

HERE = Path(__file__).resolve().parent; GAME = HERE.parents[1] / "game"
PEOPLE = {"human": "Human", "elf": "Alder", "dwarf": "Dwarf", "halfling": "Halfling", "zo": "Knott"}
LISTS = json.loads((GAME / "data/guises.json").read_text())
# turn 0 looks them in the face; the light comes from their right, a little above.
VIEWS = {"front": dict(turn=0), "three": dict(turn=36, pitch=4), "other": dict(turn=-36, pitch=4), "side": dict(turn=90, pitch=3), "far": dict(turn=-90, pitch=3), "rear": dict(turn=145, pitch=8), "back": dict(turn=180, pitch=6), "above": dict(turn=28, pitch=48),
         "body": dict(turn=20, full=True, pitch=6), "behind": dict(turn=200, full=True, pitch=6),
         "run": dict(turn=62, run=.72, wide=2.6, up=.1, pitch=6), "swing": dict(turn=24, swing=.16, wide=2.6, up=.1, pitch=6), "flee": dict(turn=150, run=.95, wide=2.6, up=.1, pitch=10), "hood": dict(turn=36, pitch=4, hood=True),
         "play": dict(turn=35, pitch=36, zoom=18), "played": dict(turn=205, pitch=36, zoom=18), "near": dict(turn=35, pitch=36, zoom=11), "nearer": dict(turn=205, pitch=36, zoom=11)}


def shoot(items, cols, cell, back="27363a"):
    """One sheet of pictures. Split between two at once when there are many."""
    items = [dict(i, skull=HEADS[i["body"]]["c"]) for i in items]; n = len(items); parts = [items] if n < 12 else [items[:(n // cols + 1) // 2 * cols], items[(n // cols + 1) // 2 * cols:]]; run = []
    with tempfile.TemporaryDirectory() as d:
        for i, part in enumerate(p for p in parts if p):
            j, p = Path(d) / ("%d.json" % i), Path(d) / ("%d.png" % i); j.write_text(json.dumps(dict(cols=cols, cell=cell, back=back, items=part)))
            env = dict(os.environ, XDG_DATA_HOME=tempfile.mkdtemp(dir=d))
            run.append((p, subprocess.Popen(["xvfb-run", "-a", os.environ.get("GODOT", "godot"), "--audio-driver", "Dummy", "--rendering-driver", "opengl3", "-s", str(HERE / "hair_worn.gd"), "--", str(j), str(p)], cwd=GAME, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)))
        out = []
        for p, q in run:
            said = q.communicate()[0]
            for l in said.split("\n"):
                if "SCRIPT ERROR" in l: sys.exit(said[said.index("SCRIPT ERROR"):][:900])
                if "ERROR: " in l: print(l, file=sys.stderr)
            if not p.exists(): sys.exit(said)
            out.append(Image.open(p).convert("RGB"))
    o = Image.new("RGB", (out[0].width, sum(p.height for p in out))); y = 0
    for p in out: o.paste(p, (0, y)); y += p.height
    return o


def guise(face, style, ornament=0, tone=0, skin=0): return [face, skin, style, tone, 0, 0, 0, 0, 0, ornament]


def named(body, face, style, ornament=0):
    b, sex = body.split("_"); face_ = LISTS["faces"][body][face - 1] if face else "as painted"
    return "%s %s · %s%s" % (PEOPLE[b], face_, STYLES[style][0] if style else "as she came", " · " + LISTS["ornaments"][ornament - 1] if ornament else "")


def sheet(rows, cell, left=True):
    """rows: (caption, items). A line of pictures each, captioned above."""
    n = max(len(i) for _, i in rows); f = font(max(cell // 17, 13)); bar = max(cell // 12, 20)
    im = shoot([x for _, i in rows for x in i + [i[-1]] * (n - len(i))], n, cell); o = Image.new("RGB", (n * cell, len(rows) * (cell + bar)), "#1e2a2d"); d = ImageDraw.Draw(o)
    for k, (said, i) in enumerate(rows): o.paste(im.crop((0, k * cell, len(i) * cell, (k + 1) * cell)), (0, k * (cell + bar) + bar)); d.text((10, k * (cell + bar) + bar // 6), said, fill="#f0c878", font=f)
    return o


def looks(who, styles, ornaments, views, tone=0, **more):
    rows = []
    for w in who:
        body, _, face = w.partition(":"); face = int(face or 0)
        for s in styles:
            for o in ornaments: rows.append((named(body, face, s, o), [dict(body=body, guise=guise(face, s, o, tone), **{**VIEWS[v], **more}) for v in views]))
    return rows


def play(who, picks, zoom=18, up=4, turns=(35, 205), cell=112):
    """As many dots as there are in the game on a window 1080 lines tall, at the usual zoom (18) or the closest (11): beside each
    other as they are, and the same enlarged. picks: (style, ornament)."""
    cell = cell * 18 // zoom // 2 * 2; many = [(b, f, t) for b, f in who for t in turns]; im = shoot([dict(body=b, guise=guise(f, s, o), turn=t, pitch=36, zoom=zoom) for b, f, t in many for s, o in picks], len(picks), cell)
    from_ = {"human_f": .12, "elf_f": .09, "zo_f": .02, "dwarf_f": .17, "halfling_f": .20}; w, h = int(cell * .42), int(cell * .36); f = font(15); bar = 26; o = Image.new("RGB", (len(picks) * w * up, len(many) * (h * up + 4) + bar), "#1e2a2d"); d = ImageDraw.Draw(o)
    for c, (s, orn) in enumerate(picks): d.text((c * w * up + 8, 5), STYLES[s][0] if not orn else LISTS["ornaments"][orn - 1], fill="#f0c878", font=f)
    for r, (b, *_) in enumerate(many):
        for c in range(len(picks)):
            x, y = c * cell + cell // 2 - w // 2, r * cell + int(cell * from_[b]); one = im.crop((x, y, x + w, y + h)); at = (c * w * up, bar + r * (h * up + 4)); o.paste(one.resize((w * up, h * up), 0), at); o.paste(one.crop((w // 2 - 14, 0, w // 2 + 14, 34)), at)
    return o


DOCS = HERE.parents[1] / "docs/art/looks/hair"
WHO = ["human_f", "elf_f", "dwarf_f", "halfling_f", "zo_f"]


def grid(looks_, cols, cell, title=None):
    """looks_: (caption, items), several looks to a line, every one with as many pictures."""
    n = len(looks_[0][1]); f = font(max(cell // 15, 13)); bar = max(cell // 11, 20); im = shoot([x for _, i in looks_ for x in i], n * cols, cell); rows = -(-len(looks_) // cols); top = bar + 10 if title else 0
    o = Image.new("RGB", (n * cols * cell, rows * (cell + bar) + top), "#1e2a2d"); d = ImageDraw.Draw(o)
    if title: d.text((10, 6), title, fill="#ffffff", font=font(max(cell // 11, 16)))
    for k, (said, _) in enumerate(looks_):
        r, c = divmod(k, cols); o.paste(im.crop((c * n * cell, r * cell, (c + 1) * n * cell, (r + 1) * cell)), (c * n * cell, top + r * (cell + bar) + bar)); d.text((c * n * cell + 10, top + r * (cell + bar) + bar // 6), said, fill="#f0c878", font=f)
    return o


def bodies():
    """Every style of each woman, going round her five faces."""
    from hair_list import WEARS
    for b in WHO:
        rows = [("%d  %s" % (s, STYLES[s][0]), [dict(body=b, guise=guise(k % 5 + 1, s), wide=1.88, up=.47, **VIEWS[v]) for v in ("front", "three", "side", "back")]) for k, s in enumerate(sorted(WEARS[b]))]
        grid(rows, 2, 250, "%s woman" % PEOPLE[b[:-2]]).save(DOCS / (b + ".jpg"), quality=82); print(b)


def ornaments():
    behind = dict(turn=150, pitch=8, wide=1.9); ends = dict(turn=24, pitch=4, wide=2.7, up=-.12)
    pick = [("human_f", 2, 6, 1, {}), ("elf_f", 2, 27, 2, {}), ("halfling_f", 2, 13, 3, {}), ("dwarf_f", 3, 8, 4, behind), ("human_f", 3, 15, 5, behind), ("human_f", 1, 10, 6, {}), ("elf_f", 5, 13, 7, ends), ("human_f", 4, 24, 8, {}), ("elf_f", 1, 28, 9, {}), ("dwarf_f", 1, 40, 10, {}), ("halfling_f", 5, 26, 11, {}), ("zo_f", 2, 41, 12, {})]
    grid([(named(b, f, s, o).split(" · ", 1)[0] + " · " + LISTS["ornaments"][o - 1], [dict(dict(body=b, guise=guise(f, s, o), wide=1.75), **v) for v in (dict(VIEWS["front"], **more) if more is ends else VIEWS["front"], dict(VIEWS["three"], **more), VIEWS["back"])]) for b, f, s, o, more in pick], 3, 300).save(DOCS / "women-ornaments.jpg", quality=84)


def playing():
    from hair_list import WEARS
    parts = [play([(b, f)], [(s, 0) for s in sorted(WEARS[b])], 18, 3) for b, f in zip(WHO, (2, 2, 1, 2, 2))] + [play([(b, f)], [(s, o) for o in [0] + LISTS["adorned"][b]], 18, 4) for b, f, s in (("human_f", 4, 24), ("elf_f", 2, 13), ("dwarf_f", 1, 13), ("halfling_f", 5, 13), ("zo_f", 5, 13))]
    o = Image.new("RGB", (max(p.width for p in parts), sum(p.height for p in parts)), "#1e2a2d"); y = 0
    for p in parts: o.paste(p, (0, y)); y += p.height
    o.save(DOCS / "women-play.jpg", quality=86)


def motion():
    pick = [("human_f", 5, 24, 7), ("halfling_f", 2, 13, 5), ("elf_f", 5, 29, 7), ("elf_f", 1, 38, 9), ("dwarf_f", 1, 17, 10), ("zo_f", 4, 20, 12), ("human_f", 1, 37, 8), ("elf_f", 3, 28, 5)]
    grid([(named(b, f, s, o), [dict(body=b, guise=guise(f, s, o), **v) for v in (dict(turn=62, run=.72, wide=2.6, up=-.05, pitch=6), dict(turn=155, run=.95, wide=2.8, up=-.25, pitch=8), dict(VIEWS["swing"], up=-.05), dict(VIEWS["hood"], wide=1.6))]) for b, f, s, o in pick], 2, 290).save(DOCS / "women-motion.jpg", quality=84)


def scarves():
    """One headscarf in madder, and dyed in some of the hair colours."""
    tones = (0, 1, 3, 6, 8, 12, 14, 15, 16, 17)
    sheet([("%s  ·  %s" % (PEOPLE[b[:-2]], ", ".join(["Madder"] + [LISTS["hairs"][t - 1][0] for t in tones[1:]])), [dict(body=b, guise=guise(f, 36, 0, t), turn=30, pitch=12, wide=1.9, up=.36) for t in tones]) for b, f in (("human_f", 2), ("dwarf_f", 2), ("halfling_f", 4), ("zo_f", 3))], 230).save(DOCS / "women-scarves.jpg", quality=84)


def hats():
    """The tallest hair and what is worn in it, then the same under the soldiers' helm and under the hood, where she has one."""
    pick = [("human_f", 1, 10, 1), ("human_f", 4, 9, 8), ("elf_f", 2, 27, 9), ("elf_f", 5, 29, 7), ("dwarf_f", 1, 25, 10), ("dwarf_f", 2, 36, 1), ("halfling_f", 5, 26, 11), ("halfling_f", 2, 25, 3), ("zo_f", 2, 27, 12), ("zo_f", 5, 10, 3)]
    on = dict(hat="helm")
    grid([(named(b, f, s, o), [dict(body=b, guise=guise(f, s, o), wide=1.9, up=.42, **v) for v in (VIEWS["three"], dict(VIEWS["front"], **on), dict(VIEWS["three"], **on), dict(VIEWS["rear"], **on), dict(VIEWS["hood"]))]) for b, f, s, o in pick], 2, 230).save(DOCS / "women-under-a-hat.jpg", quality=84)


if __name__ == "__main__" and sys.argv[1:2] == ["boards"]:
    for name in sys.argv[2:] or ["bodies", "ornaments", "playing", "motion", "scarves", "hats"]: globals()[{"play": "playing"}.get(name, name)]()
elif __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("out"); a.add_argument("who"); a.add_argument("--styles", default="0"); a.add_argument("--ornaments", default="0"); a.add_argument("--views", default="front,three,side,back"); a.add_argument("--cell", type=int, default=420)
    a.add_argument("--tone", type=int, default=0); a.add_argument("--wide", type=float); a.add_argument("--up", type=float)
    a.add_argument("--wear", help="cut,shirt,legs,boots as traveler.gd's dress takes them, to see the hair lie on it"); n = a.parse_args(); more = {k: v for k, v in (("wide", n.wide), ("up", n.up), ("wear", n.wear and n.wear.split(","))) if v is not None}
    o = sheet(looks(n.who.split(","), [int(x) for x in n.styles.split(",")], [int(x) for x in n.ornaments.split(",")], n.views.split(","), n.tone, **more), n.cell); Path(n.out).parent.mkdir(parents=True, exist_ok=True); o.save(n.out, quality=86); print(n.out, o.size)
