"""Review boards: python3 tools/looks/hair_board.py out.jpg body[,body] [--styles 1,3] [--views front,side,back] [--cell 420] [--across 5] [--tint hex]
Each style in a column of views, the painted figure first, named under each other."""
import argparse, json, re, subprocess, sys, tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent; GAME = HERE.parents[1] / "game"
text = (GAME / "hair.gd").read_text()
STYLES = {int(a): (b, re.findall(r'"(\w+)"', c)) for a, b, c in re.findall(r'^\t(\d+): \{"title": "([^"]+)".*?"bodies": \[([^\]]*)\]', text, re.M)}
NATURAL = dict(re.findall(r'"(\w+)": Color\("(\w+)"\)', text))
VIEWS = {"front": dict(turn=180), "three": dict(turn=213, pitch=2), "side": dict(turn=272, pitch=3), "rear": dict(turn=318, pitch=6), "back": dict(turn=0, pitch=6), "above": dict(turn=205, pitch=50)}


def font(size):
    for f in ("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf"):
        if Path(f).exists(): return ImageFont.truetype(f, size)
    return ImageFont.load_default(size)


def shoot(items, cols, cell):
    with tempfile.TemporaryDirectory() as d:
        j, p = Path(d) / "j.json", Path(d) / "p.png"; j.write_text(json.dumps(dict(cols=cols, cell=cell, items=items)))
        r = subprocess.run(["sh", str(HERE / "hair_shot.sh"), str(j), str(p)], capture_output=True, text=True)
        if not p.exists(): sys.exit(r.stdout + r.stderr)
        for l in (r.stdout + r.stderr).split("\n"):
            if "SCRIPT ERROR" in l or "ERROR: " in l: print(l)
        return Image.open(p).convert("RGB")


def board(body, styles, views, cell, across, tint=None, title=None, extra={}):
    styles = styles or [s for s, (_, b) in STYLES.items() if body in b]
    cols = [0] + [s for s in styles if s]; tint = tint or NATURAL.get(body, "5a4030"); f = font(max(cell // 18, 13)); blocks = []
    for i in range(0, len(cols), across):
        part = cols[i:i + across]
        items = [dict(id=body, style=s, tint=tint, **VIEWS[v], **extra) for v in views for s in part]
        im = shoot(items, len(part), cell); o = Image.new("RGB", (cell * across, im.height + cell // 10), "#1e2a2d"); o.paste(im, (0, cell // 10)); d = ImageDraw.Draw(o)
        for k, s in enumerate(part): d.text((k * cell + 10, cell // 50), "As painted" if s == 0 else STYLES[s][0], fill="#f0c878", font=f)
        blocks.append(o)
    out = Image.new("RGB", (cell * across, sum(b.height for b in blocks) + (cell // 7 if title else 0)), "#1e2a2d"); y = 0
    if title: ImageDraw.Draw(out).text((10, cell // 40), title, fill="#ffffff", font=font(cell // 13)); y = cell // 7
    for b in blocks: out.paste(b, (0, y)); y += b.height
    return out


if __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("out"); a.add_argument("bodies"); a.add_argument("--styles", default=""); a.add_argument("--views", default="three,side,back"); a.add_argument("--cell", type=int, default=420)
    a.add_argument("--across", type=int, default=5); a.add_argument("--tint"); a.add_argument("--title"); n = a.parse_args()
    parts = [board(b, [int(x) for x in n.styles.split(",") if x], n.views.split(","), n.cell, n.across, n.tint, n.title) for b in n.bodies.split(",")]
    o = Image.new("RGB", (max(p.width for p in parts), sum(p.height for p in parts))); y = 0
    for p in parts: o.paste(p, (0, y)); y += p.height
    Path(n.out).parent.mkdir(parents=True, exist_ok=True); o.save(n.out, quality=84)
