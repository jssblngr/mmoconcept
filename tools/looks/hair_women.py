"""Boards of the women's hair and what is worn in it, as the game wears them:
    python3 tools/looks/hair_women.py out.jpg halfling_f:1 --styles 22,24 [--ornaments 0,1] [--views front,three,side,back] [--cell 420]
A row for every look and a column for every view. Import once first. GODOT is the 4.7.2 editor."""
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
    from_ = {"human_f": .12, "elf_f": .10, "zo_f": .10, "dwarf_f": .18, "halfling_f": .20}; w, h = int(cell * .42), int(cell * .36); f = font(15); bar = 26; o = Image.new("RGB", (len(picks) * w * up, len(many) * (h * up + 4) + bar), "#1e2a2d"); d = ImageDraw.Draw(o)
    for c, (s, orn) in enumerate(picks): d.text((c * w * up + 8, 5), STYLES[s][0] if not orn else LISTS["ornaments"][orn - 1], fill="#f0c878", font=f)
    for r, (b, *_) in enumerate(many):
        for c in range(len(picks)):
            x, y = c * cell + cell // 2 - w // 2, r * cell + int(cell * from_[b]); one = im.crop((x, y, x + w, y + h)); at = (c * w * up, bar + r * (h * up + 4)); o.paste(one.resize((w * up, h * up), 0), at); o.paste(one.crop((w // 2 - 14, 0, w // 2 + 14, 34)), at)
    return o


if __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("out"); a.add_argument("who"); a.add_argument("--styles", default="0"); a.add_argument("--ornaments", default="0"); a.add_argument("--views", default="front,three,side,back"); a.add_argument("--cell", type=int, default=420)
    a.add_argument("--tone", type=int, default=0); a.add_argument("--wide", type=float); a.add_argument("--up", type=float); n = a.parse_args(); more = {k: v for k, v in (("wide", n.wide), ("up", n.up)) if v is not None}
    o = sheet(looks(n.who.split(","), [int(x) for x in n.styles.split(",")], [int(x) for x in n.ornaments.split(",")], n.views.split(","), n.tone, **more), n.cell); Path(n.out).parent.mkdir(parents=True, exist_ok=True); o.save(n.out, quality=86); print(n.out, o.size)
