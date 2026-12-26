"""Where the stones lie in the Blackspruce, and the bare pines round them.

    python3 tools/penobay/stones.py          say where they would go
    python3 tools/penobay/stones.py patch    write the dens into the tiles, and the pines

What comes down a trunk head first has to be seen doing it, and the play camera
looks down through the trees: among spruces it shows next to nothing. So their
dens go where it is open, with pines about whose trunks are bare. The list of
pines (game/world/pines.json) is what the server goes by (shun.gd): the baked
tiles know that something stands there, and not what.

Then bake: cd game && godot --headless -s world/rebake.gd. A den made by hand is
never touched: these are the ones called Stones.
"""
import json
import math
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

GAME = Path(__file__).resolve().parents[2]/"game"
TILE = 192
MARKER = "res://world/markers/den.tscn"
WEST, EAST, SOUTH, NORTH = 5560, 6100, 3300, 4700
APART = 105          # metres from one lot of stones to the next
QUIET = 125          # from the supply road, and from people
GATE = (5520, 4175, 190)     # the fort, and how far round it
WIDE = {"pine_tall_a":.27, "pine_tall_b":.27}     # half a trunk at breast height, for one of size 1
LOOKOUT = (5675, 4004, 60)   # where the view opens to the horizon, and nobody looks at the ground
COUNT = 9


def tiles():
    for gx in range(WEST//TILE-1, EAST//TILE+2):
        for gy in range(SOUTH//TILE-1, NORTH//TILE+2):
            path = GAME/f"world/tiles/{gx}_{gy}.tscn"
            if path.exists():
                yield gx, gy, path


def settled():
    """Dens of what bites: [where, how far to keep]. Some never move, such as the redjaws
    by their crack. The others move away from the stones by themselves (country.gd), but
    no further than their marker lets them."""
    index = json.loads((GAME/"world/baked/index.json").read_text())
    kinds = json.loads((GAME/"data/creatures.json").read_text())["creatures"]
    return [(d["at"], 75 if kinds[d["creature"]]["range"] == 0 else 52) for d in index["dens"]
            if kinds[d["creature"]].get("damage", 0) > 0 and kinds[d["creature"]]["lesson"] > 4 and d["creature"] != "grafted"]


def growing():
    out = []
    for gx, gy, path in tiles():
        text = path.read_text()
        for m in re.finditer(r"kinds = PackedStringArray\((.*?)\)\s*things = PackedFloat32Array\((.*?)\)", text, re.S):
            kinds = [k.strip().strip('"') for k in m[1].split(",")]
            n = [float(x) for x in m[2].split(",")]
            for i in range(0, len(n)-5, 6):
                out.append((kinds[int(n[i])], gx*TILE+96+n[i+1], gy*TILE+96-n[i+3], n[i+5]))
    return out


def quiet():
    road = json.loads((GAME/"data/supply_road.json").read_text())
    line = []
    for a, b in zip(road, road[1:]):
        steps = max(1, math.ceil(math.dist(a[:2], b[:2])/10))
        line += [(a[0]+(b[0]-a[0])*k/steps, a[1]+(b[1]-a[1])*k/steps) for k in range(steps)]
    index = json.loads((GAME/"world/baked/index.json").read_text())
    return line+[tuple(r["at"]) for r in index["residents"]]


def walkable():
    """Where a traveller can get to on foot from the trees by the fort (stones_reach.gd)."""
    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp)/"reach.json"
        subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "--path", str(GAME), "-s", str(Path(__file__).with_name("stones_reach.gd")), "--",
                        *map(str, (WEST-80, SOUTH-40, EAST+40, NORTH+40, 5632, 4163)), str(out)], check=True, stdout=subprocess.DEVNULL)
        seen = {tuple(c) for c in json.loads(out.read_text())}
    # Room all round it, so that nobody has their back to a cliff.
    return lambda x, y: all((int((x+dx)//6), int((y+dy)//6)) in seen for dx in (-24, 0, 24) for dy in (-24, 0, 24))


def choose():
    grown = [g for g in growing()]
    trees = [g for g in grown if g[0].startswith("trees/") and "sapling" not in g[0]]
    solid = [g for g in grown if not g[0].startswith("plants/")]
    noisy, open_, fixed = quiet(), walkable(), settled()
    found = []
    for x in range(WEST, EAST, 6):
        for y in range(SOUTH, NORTH, 6):
            if not open_(x, y) or math.dist((x, y), GATE[:2]) < GATE[2] or math.dist((x, y), LOOKOUT[:2]) < LOOKOUT[2] or min(math.dist((x, y), q) for q in noisy) < QUIET or any(math.dist((x, y), q) < far for q, far in fixed):
                continue
            near = [(math.dist((x, y), t[1:3]), t) for t in trees if abs(t[1]-x) < 24 and abs(t[2]-y) < 24]
            if len(near) < 12 or sum(1 for g in solid if math.dist((x, y), g[1:3]) < 3.2):
                continue
            pines = sum(1 for d, t in near if t[0][6:] in WIDE and 4 < d < 17)
            shut = sum(1 for d, t in near if t[0][6:] not in WIDE and (d < 10 or t[2] < y and d < 16))
            if pines >= 2:
                found.append((shut-min(pines, 4)*.6, x+.5, y+.5, pines, shut))
    found.sort()
    out = []
    for f in found:
        if f[4] <= 5 and all(math.dist(f[1:3], o[1:3]) >= APART for o in out):
            out.append(f)
    return out, trees


if __name__ == "__main__":
    dens, trees = choose()
    for score, x, y, pines, shut in dens:
        print(f"{x:.1f}, {y:.1f}   {pines} pines by it, {shut} trees in the way")
    print(len(dens), "lots of stones")
    if sys.argv[1:] == ["patch"]:
        near = [t for t in trees if t[0][6:] in WIDE and any(math.dist(t[1:3], d[1:3]) < 85 for d in dens)]
        rows = sorted([round(t[1], 2), round(t[2], 2), round(WIDE[t[0][6:]]*t[3], 3)] for t in near)
        (GAME/"world/pines.json").write_text("[\n"+",\n".join(json.dumps(r) for r in rows)+"\n]\n")
        for gx, gy, path in tiles():
            text = path.read_text()
            text = re.sub(r'\[node name="Stones\d+_\d+[a-z]".*?(?=\n\[node|\Z)', "", text, flags=re.S)
            text = re.sub(r"\n{3,}", "\n\n", text).rstrip("\n")+"\n"
            mine = [d for d in dens if int(d[1]//TILE) == gx and int(d[2]//TILE) == gy]
            if mine:
                ref = re.search(r'\[ext_resource type="PackedScene"[^\]]*path="'+re.escape(MARKER)+r'" id="([^"]+)"\]', text)
                if not ref:
                    sys.exit(f"{path.name} has no den marker to follow")
                if '[node name="Markers"' not in text:
                    sys.exit(f"{path.name} has no Markers")
                for i, d in enumerate(mine):
                    text += (f'\n[node name="Stones{gx}_{gy}{chr(97+i)}" type="Node3D" parent="Markers" instance=ExtResource("{ref[1]}")]\n'
                             f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {d[1]-gx*TILE:.2f}, 0, {gy*TILE-d[2]:.2f})\n"
                             f'creature = "grafted"\ncount = {COUNT}\n')
            if text != path.read_text():
                path.write_text(text)
        print(len(rows), "pines")
