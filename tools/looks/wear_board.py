"""What is worn, as the game shows it, to judge by eye. From the root, after an import:

    python3 tools/looks/wear_board.py out.jpg BODIES --wear=mantle,head,shirt,pants,boots,gloves[/another...] [--cut=chest] [--turns=180,90,0]
                                      [--walk=5] [--clip=Swing@.25] [--hold=Sword] [--cell=600] [--per=2]

BODIES: names, or all, women, shod (who can wear boots), crowned (hats). --cut: whole, chest, hips, legs, feet, hands, head, or tall,middle in heights.
Every body once for each outfit, from each turn (180 is the front). --walk: metres a second, so that cloth moves. A garment isn't done before
it has been looked at on everybody, close up, beside the painted clothes and bare skin, in every cloak, running and swinging.
"""
import sys
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent)]
import under_board as B  # noqa: E402
import wear as W  # noqa: E402

CUTS = {"whole": "1.1,.5", "chest": ".42,.72", "hips": ".40,.48", "legs": ".62,.27", "feet": ".24,.10", "hands": ".30,.46", "head": ".26,.90"}
WHO = {"all": W.EVERYBODY, "women": W.WOMEN, "shod": W.SHOD, "crowned": W.CROWNED}


def main():
    names = [a for a in sys.argv[1:] if not a.startswith("--")]
    o = dict((a[2:].split("=", 1) + ["1"])[:2] for a in sys.argv[1:] if a.startswith("--"))
    cell = int(o.get("cell", 600))
    tall, mid = [float(x) for x in CUTS.get(o.get("cut", "whole"), o.get("cut")).split(",")]
    items = []
    for b in [b for n in names[1:] for b in WHO.get(n, [n])]:
        for worn in o.get("wear", "").split("/"):
            one = dict(body=b, worn=(worn.split(",") + [""] * 6)[:6], views=[B.view(b, int(t), tall, mid) for t in o.get("turns", "180,135,90,0").split(",")])
            if "walk" in o:
                one["walk"] = float(o["walk"])
            if "hold" in o:
                one["hold"] = o["hold"]
            if "clip" in o:
                one["clip"], at = o["clip"].split("@")
                one["at"] = float(at)
            items.append(one)
    crop = cell // 5 if tall > .9 else 0
    rows = []
    for got in B.shoot(items, cell):
        row = Image.new("RGB", ((cell - 2 * crop) * len(got), cell))
        for i, im in enumerate(got):
            row.paste(im.crop((crop, 0, cell - crop, cell)), (i * (cell - 2 * crop), 0))
        rows.append(row)
    per = int(o.get("per", 1))
    board = Image.new("RGB", (rows[0].width * per, cell * -(-len(rows) // per)))
    for i, row in enumerate(rows):
        board.paste(row, (i % per * row.width, i // per * cell))
    board.save(names[0], quality=90)
    print(names[0], board.size)


if __name__ == "__main__":
    main()
