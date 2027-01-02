"""The four boards beside the one for each body: python3 tools/looks/hair_review.py [best motion play colours]
They show the best and weakest styles closer, movement and hoods, the size of play, and other colours."""
import sys

from hair_board import *

OUT = HERE.parents[1] / "docs/art/looks/hair"


def sheet(rows, cell, name, left=0):
    """rows: (caption, items). One line of pictures each, captioned above."""
    f = font(max(cell // 15, 14)); bar = max(cell // 9, 24); n = max(len(i) for _, i in rows); im = shoot([x for _, i in rows for x in i + [i[-1]] * (n - len(i))], n, cell)
    o = Image.new("RGB", (n * cell, len(rows) * (cell + bar)), "#1e2a2d"); d = ImageDraw.Draw(o)
    for k, (text_, items) in enumerate(rows):
        o.paste(im.crop((0, k * cell, len(items) * cell, (k + 1) * cell)), (0, k * (cell + bar) + bar)); d.text((10, k * (cell + bar) + bar // 5), text_, fill="#f0c878", font=f)
    o.save(OUT / name, quality=84); print(name, o.size)


def look(b, s, **more): return dict(id=b, style=s, tint=NATURAL.get(b, "5a4030"), **more)


def best():
    a = lambda b, s: [look(b, s, **VIEWS[v], wide=.88) for v in ("three", "side", "back", "above")]
    sheet([("Best · Long and loose, human woman", a("human_f", 7)), ("Best · Kerchief, halfling woman", a("halfling_f", 19)), ("Best · Tight coils, human man", a("human_m", 10)), ("Best · Forge plaits, dwarf man", a("dwarf_m", 17)), ("Best · Half up, elf man", a("elf_m", 16)),
           ("Weakest · Loose waves, dwarf woman", a("dwarf_f", 6)), ("Weakest · Shorn side, human woman", a("human_f", 23)), ("Weakest · Locs, dwarf man", a("dwarf_m", 11)), ("Weakest · Long and loose, Zo man", a("zo_m", 7))], 460, "best-and-weakest.jpg")


def motion():
    rows = []
    for b, s in (("human_f", 7), ("elf_m", 8), ("dwarf_m", 17), ("halfling_f", 13), ("human_m", 11)):
        w = dict(wide=1.4, up=-.12); h = dict(hood=True)
        rows.append((STYLES[s][0] + " · still, walk, run, run, swing, then with the hood up", [look(b, s, turn=325, **w), look(b, s, turn=325, clip="Walk", at=1.3, speed=1.4, **w), look(b, s, turn=325, clip="Run", at=1.1, speed=4, **w), look(b, s, turn=270, clip="Run", at=1.25, speed=4, **w),
                     look(b, s, turn=20, clip="Swing", at=.35, **w), look(b, s, turn=205, **h), look(b, s, turn=300, **h)]))
    sheet(rows, 330, "motion-and-hoods.jpg")


def play():
    pick = [("human_m", (0, 1, 4, 6, 8, 11)), ("human_f", (0, 5, 7, 9, 10, 15)), ("elf_f", (0, 6, 12, 13, 9, 16)), ("dwarf_m", (0, 2, 7, 9, 17, 11)), ("halfling_f", (0, 5, 8, 18, 19, 13)), ("zo_f", (0, 1, 7, 13, 20, 11)), ("thoom_f", (0, 30, 31, 32, 33, 34))]
    for zoom, cell in ((18, 141), (11, 231)): sheet([("Zoom %d on a 1080 line window · %s" % (zoom, b.replace("_m", " man").replace("_f", " woman")), [look(b, s, full=True, turn=t, pitch=36) for t in (330, 205) for s in ss]) for b, ss in pick], cell, "play-%d.jpg" % zoom)
    a, b = (Image.open(OUT / ("play-%d.jpg" % z)) for z in (18, 11)); o = Image.new("RGB", (b.width, a.height + b.height), "#1e2a2d"); o.paste(b, (0, 0)); o.paste(a, (0, b.height)); o.save(OUT / "play-size.jpg", quality=88)
    for z in (18, 11): (OUT / ("play-%d.jpg" % z)).unlink()


def colours():
    hues = ["17120f", "3a2418", "6b3f22", "9a3d18", "b98a4a", "d9c08a", "8f8d8a", "e6e2da"]
    sheet([(STYLES[s][0], [dict(id=b, style=s, tint=c, wide=.95, **VIEWS["three"]) for c in hues]) for b, s in (("human_f", 6), ("human_m", 3), ("halfling_f", 10), ("dwarf_f", 13), ("zo_m", 11))] +
          [("Crest in other colours", [dict(id="thoom_f", style=32, tint=c, wide=.95, **VIEWS["three"]) for c in ("a9564c", "c98a2e", "4f7d3a", "2f7f86", "3f5aa0", "7a4c92", "d8cfb8", "2c2a2a")])], 300, "colours.jpg")


if __name__ == "__main__":
    for name in sys.argv[1:] or ["best", "motion", "play", "colours"]: globals()[name]()
