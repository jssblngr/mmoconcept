"""More to meet between the places people live (0.77).

wilds.py settled the frontier 112 m apart and gave the first corner only gentle
animals, so somebody could run for ten minutes and meet nothing. This puts one
more den wherever there is room between those, most of them hunters.

    python3 tools/penobay/prowl.py roll     choose them afresh, into prowl.json
    python3 tools/penobay/prowl.py patch    write them into the tiles as they are

Then bake: cd game && godot --headless -s world/rebake.gd. A full build
(build_world.py) places them from prowl.json last of all, when the woods are
planted, so they move no tree. A den in the tiles that somebody made by hand is
never touched: these are the ones called Prowl.

Rolling needs Godot 4.7.2 on PATH (or GODOT=/path/to/godot), numpy and scipy.
"""
import hashlib
import json
import math
import os
import random
import re
import subprocess
import sys
import tempfile
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
GAME = HERE.parents[1]/"game"
ROWS = HERE/"prowl.json"
TILE = 192
MARKER = "res://world/markers/den.tscn"

APART = 66              # metres from any other den
ROAD = 85               # hunters keep this far from the supply road and from people
HOME = 420              # and this far from Pebblewick, where everybody begins
GENTLE = .2             # share of them that hurt nobody,
BEGIN = .3              # and nearer to Pebblewick than 650 m

# The first corner gets harder with the walk from Pebblewick, in step with what
# somebody has learned by then (tests/prey.gd, docs/hunting.md): inside HOME what
# a newcomer can beat, to 650 m what a first evening can, to 1050 m the open
# country's hunters with one fewer to a den, and past that whole packs.
NEAR = {
    "land":[("rat","barn_rat",2,3,4),("beetle","dor_beetle",1,2,3),("hare","jack_hare",1,2,2),("stoat","reed_stoat",1,1,2),("newt","pond_newt",1,2,2)],
    "water":[("crab","shingle_crab",1,3,4),("newt","pond_newt",1,3,4)],
}
FIRST = {
    "land":[("stoat","reed_stoat",2,3,4),("bristleback","bristleback: 4, rust_bristleback: 1",1,1,3.5),("beetle","dor_beetle",2,3,2.5),("stoat","dusk_stoat",1,1,2),("rat","barn_rat",3,4,1.5),("newt","pond_newt: 2, spotted_newt: 1",1,2,2)],
    "water":[("newt","pond_newt: 2, spotted_newt: 1",1,2,4),("crab","shingle_crab: 3, cove_crab: 1, blue_crab: 1",1,2,3),("stoat","reed_stoat",2,3,2)],
}
TIMID = ("rat","hare")  # these only bite when cornered, and may live near the road

# creature, variants, fewest, most, share, from tier. In the first corner the tier is
# the walk from Pebblewick (650, 1050 and 1500 m); past it, from the nearest font.
STOATS = ("stoat","reed_stoat: 3, dusk_stoat: 1",2,4)
HUNTERS = {
    "meadow":[(*STOATS,3,0),("bristleback","bristleback: 3, pale_bristleback: 1, rust_bristleback: 1",1,2,3,0),("strider","grey_strider: 3, crested_strider: 1, white_strider: 1",1,2,3,1),
              ("hound","holt_hound",2,3,2.5,1),("boar","sow: 3, tusker: 1, red_boar: 1",1,3,2,1),("beetle","horned_beetle: 3, rust_beetle: 2",1,2,2.5,1),
              ("hound","surf_hound",1,2,1.2,2),("wolf","grey_wolf",3,4,1.5,2),("lynx","wood_lynx",1,1,1.2,2)],
    "broad":[("bristleback","bristleback: 3, pale_bristleback: 2, moss_bristleback: 3",1,3,3,0),("stoat","dusk_stoat",2,3,2,0),("beetle","horned_beetle: 3, midnight_beetle: 1",1,2,2.5,1),
             ("boar","sow: 3, tusker: 1, red_boar: 1",2,4,3,1),("hound","holt_hound",2,3,2.5,1),("lynx","wood_lynx: 3, shade_lynx: 1",1,1,3,1),
             ("bristleback","pale_bristleback: 2, black_bristleback: 1, moss_bristleback: 2",2,3,2,2),("wolf","grey_wolf",3,4,2,2),("bear","brown_bear",1,1,1.5,2)],
    "spruce":[("bristleback","pale_bristleback: 1, black_bristleback: 1, moss_bristleback: 1",1,3,2.5,0),("hound","gloam_hound: 1, holt_hound: 1",2,3,2.5,1),
              ("wolf","grey_wolf: 3, black_wolf: 1",3,5,3,1),("lynx","wood_lynx: 1, shade_lynx: 2",1,1,3,1),("gulon","gulon: 3, hoary_gulon: 1",1,1,2.5,1),
              ("stoat","dusk_stoat: 2, white_stoat: 1",2,4,2,0),("bear","brown_bear: 2, old_bear: 1",1,1,1.5,2),("moose","cow_moose: 2, bull_moose: 1",1,2,1.5,1)],
    "marsh":[("toad","bog_toad: 3, king_toad: 1, red_toad: 2",2,4,3.5,1),("newt","spotted_newt: 3, red_newt: 1",2,4,4,0),("strider","grey_strider: 1, crested_strider: 1, white_strider: 1",1,2,2.5,1),
             ("stoat","reed_stoat: 1, dusk_stoat: 2",2,4,2,0),("bristleback","moss_bristleback",1,3,2,1),("moose","cow_moose: 2, bull_moose: 1",1,2,1.5,1)],
    "heath":[("strider","grey_strider: 1, crested_strider: 1, white_strider: 2",1,2,3,1),("stoat","dusk_stoat: 1, white_stoat: 2",2,4,2.5,0),("wolf","grey_wolf: 1, white_wolf: 2",3,4,2,2),
             ("gulon","gulon: 2, hoary_gulon: 1",1,1,2.5,1),("hound","ash_hound",2,3,2.5,1),("hound","surf_hound",1,2,1,2),
             ("bristleback","rust_bristleback: 3, black_bristleback: 1",1,2,2.5,1),("beetle","rust_beetle: 2, midnight_beetle: 1",1,3,2,1),("boar","sow: 2, tusker: 1",1,2,1,1)],
    "felled":[("boar","sow: 2, red_boar: 2, tusker: 1",1,3,2.5,0),("stoat","dusk_stoat",2,4,2,0),("beetle","horned_beetle: 1, rust_beetle: 2",1,3,2.5,1),("hound","ash_hound: 2, holt_hound: 1",2,3,3,1),
              ("bristleback","rust_bristleback",1,2,2,1),("gulon","gulon",1,1,2,1),("strider","grey_strider",1,2,1,1),("bear","brown_bear",1,1,1,2)],
    "beach":[("crab","shingle_crab: 3, cove_crab: 1, blue_crab: 2",2,4,4,0),("stoat","reed_stoat",2,3,1.5,0),("hound","surf_hound",1,2,2,2),("strider","grey_strider: 1, white_strider: 1",1,1,1.5,1)],
    "shore":[("newt","spotted_newt: 4, red_newt: 1",2,4,3.5,0),("toad","bog_toad: 2, red_toad: 1",2,3,2.5,1),("strider","grey_strider: 2, crested_strider: 1",1,2,2,1),
             ("stoat","reed_stoat: 2, dusk_stoat: 1",2,3,2,0),("crab","shingle_crab: 2, cove_crab: 1, blue_crab: 1",2,3,1,0)],
}
QUIET = {
    "meadow":[("deer","doe: 5, stag: 1",3,6,4),("hare","field_hare: 4, jack_hare: 1",3,4,4),("grouse","meadow_grouse",4,6,3),("fox","red_fox",1,1,3)],
    "broad":[("deer","doe: 5, stag: 1",3,6,4),("fox","red_fox: 5, black_fox: 1",1,1,3),("grouse","wood_grouse",3,5,3)],
    "spruce":[("deer","stag: 2, doe: 3",2,4,3),("grouse","wood_grouse",3,4,2),("fox","black_fox",1,1,1)],
    "marsh":[("heron","grey_heron",1,2,1),("deer","doe: 3, stag: 1",2,4,1)],
    "heath":[("marmot","moor_marmot",4,6,3),("grouse","moor_grouse",4,6,3),("fox","moor_fox",1,1,2),("hare","white_hare: 2, jack_hare: 1",3,4,3)],
    "felled":[("hare","field_hare",2,4,3),("fox","red_fox: 3, black_fox: 1",1,1,2),("grouse","wood_grouse",3,5,2)],
    "beach":[("gull","herring_gull",3,5,1),("piper","shore_piper",4,6,1)],
    "shore":[("heron","grey_heron",1,2,2),("piper","shore_piper",4,6,1)],
}


def roll():
    from scipy.spatial import cKDTree
    import frontier
    import wilds
    with tempfile.NamedTemporaryFile(suffix=".json") as spots:
        subprocess.run([os.environ.get("GODOT","godot"),"--headless","-s",str(HERE/"prowl.gd"),"--",spots.name],cwd=GAME,check=True,stdout=subprocess.DEVNULL)
        spots = json.loads(Path(spots.name).read_text())
    index = json.loads((GAME/"world/baked/index.json").read_text())
    home = next(f["at"] for f in index["fonts"] if f["name"]=="PebblewickFont")
    fonts = [f["at"] for f in index["fonts"]]
    # Dens of an earlier roll are about to be replaced.
    taken = [tuple(d["at"]) for d in index["dens"] if not d["name"].startswith("Prowl")]
    calm = [(*f,95) for f in fonts]+[(*r["at"],48) for r in index["residents"]]
    calm += [(*q["at"],40) for name in ("arrivals","gates","seams","sites","targets") for q in index[name]]
    grid = {}
    def put(p):
        grid.setdefault((int(p[0]//APART),int(p[1]//APART)),[]).append(p)
    for p in taken:
        put(p)
    def crowded(p):
        i,j = int(p[0]//APART),int(p[1]//APART)
        return any(math.dist(p,q)<APART for a in (-1,0,1) for b in (-1,0,1) for q in grid.get((i+a,j+b),()))
    calm_tree = cKDTree([c[:2] for c in calm])
    dice = random.Random(7272)
    dice.shuffle(spots)
    spots.sort(key=lambda s: not s[3])      # the water's edge is narrow: it chooses first
    rows,letters,kinds = [],Counter(),Counter()
    for x,n,_,wet,sand,quiet in spots:
        p = (x,n)
        if quiet<30 or crowded(p) or any(math.dist(p,calm[i][:2])<calm[i][2] for i in calm_tree.query_ball_point(p,95)):
            continue
        tile = int(x//TILE),int(n//TILE)
        if wilds.deep.depth(x,n)>0:     # nothing hunts there but what does already
            continue
        old = tile in wilds.OLD
        share = {name:float(wilds.sample(name,x,n)) for name in ("broad","spruce","marsh","heath","felled")}
        country = max(share,key=share.get)
        if old:
            country = "heath" if share["heath"]>.4 else "marsh" if share["marsh"]>.35 else "broad" if wilds.old_wood(x,n)>.35 else "meadow"
        elif share[country]<.34:
            country = "meadow"
        if wet:
            country = "beach" if sand else "shore" if country=="meadow" else country
        walk = math.dist(p,home) if old else min(math.dist(p,f) for f in fonts)
        tier = sum(walk>=w for w in ((650,1050,1500) if old else (0,700,1500)))
        home_far = math.dist(p,home)
        gentle = dice.random()<(BEGIN if old and tier==0 else GENTLE)
        if home_far<HOME:
            pool = NEAR["water" if wet else "land"]
            if quiet<ROAD:
                pool = [r for r in pool if r[0] in TIMID]
            if gentle or not pool:
                pool = QUIET[country]
        elif not gentle and quiet<ROAD:
            if dice.random()<.7:
                continue
            pool = QUIET[country]
        elif gentle:
            pool = QUIET[country]
        elif old and tier==0:
            pool = FIRST["water" if wet or country=="marsh" else "land"]
        else:
            pool = [r for r in HUNTERS[country] if r[5]<=tier]
        if not wet:
            pool = [r for r in pool if r[0]!="heron"]
        kind,variant,low,high,*_ = dice.choices(pool,[r[4] for r in pool])[0]
        if old and tier==1 and high>1 and pool is not QUIET[country]:
            low,high = max(1,low-1),high-1
        name = f"Prowl{tile[0]}_{tile[1]}{chr(97+letters[tile])}"
        letters[tile] += 1
        put(p)
        rows.append([name,x,n,kind,variant,dice.randint(low,high)])
        kinds[kind] += rows[-1][5]
    rows.sort(key=lambda r:(int(r[1]//TILE),int(r[2]//TILE),r[0]))
    ROWS.write_text("[\n"+",\n".join(json.dumps(r) for r in rows)+"\n]\n")
    print("dens",len(rows),"creatures",sum(kinds.values()),dict(kinds.most_common()))


def rows():
    return json.loads(ROWS.read_text())


def place(builders):
    """For build_world.py, once everything else stands."""
    for name,x,n,kind,variant,many in rows():
        b = builders.get((int(x//TILE),int(n//TILE)))
        if b:
            b.add_marker("den",x,n,name,extras={"creature":kind,"variant":variant,"count":many})


def number(text):
    """As build_world.py stable_node_id."""
    return int(hashlib.md5(text.encode()).hexdigest()[:8],16)%2000000000+1000


def patch():
    """Into the tiles as they stand, leaving everything else in them alone."""
    with tempfile.NamedTemporaryFile(suffix=".json") as spots:
        subprocess.run([os.environ.get("GODOT","godot"),"--headless","-s",str(HERE/"prowl.gd"),"--",spots.name],cwd=GAME,check=True,stdout=subprocess.DEVNULL)
        high = {(s[0],s[1]):s[2] for s in json.loads(Path(spots.name).read_text())}
    wanted = {}
    for r in rows():
        wanted.setdefault((int(r[1]//TILE),int(r[2]//TILE)),[]).append(r)
    uid = re.search(r'uid="(uid://\w+)"',(GAME/"world/markers/den.tscn").read_text()).group(1)
    changed = 0
    for path in sorted((GAME/"world/tiles").glob("*_*.tscn")):
        gx,gy = map(int,path.stem.split("_"))
        text = before = path.read_text()
        text = re.sub(r'\n\[node name="Prowl\w+" [^\n]*parent="Markers"[^\n]*\n(?:[^\[\n][^\n]*\n)+',"",text)
        mine = wanted.get((gx,gy),[])
        if mine:
            found = re.search(r'\[ext_resource [^\n]*path="'+re.escape(MARKER)+r'" id="([^"]+)"\]',text)
            if found:
                den = found.group(1)
            else:
                last = [m for m in re.finditer(r'\[ext_resource [^\n]*\]\n',text)][-1]
                den = "prowl_den"
                text = text[:last.end()]+f'[ext_resource type="PackedScene" uid="{uid}" path="{MARKER}" id="{den}"]\n'+text[last.end():]
            if '[node name="Markers" ' not in text:
                text += f'\n[node name="Markers" type="Node3D" parent="." unique_id={number(f"markers:{gx}_{gy}")}]\n'
            for name,x,n,kind,variant,many in mine:
                text += (f'\n[node name="{name}" type="Node3D" parent="Markers" unique_id={number(f"m:{gx}_{gy}:{name}")} instance=ExtResource("{den}")]\n'
                         f'transform = Transform3D(1.00000, 0, 0.00000, 0, 1, 0, -0.00000, 0, 1.00000, {x-gx*TILE:.2f}, {high[(x,n)]:.2f}, {-(n-gy*TILE):.2f})\n'
                         f'creature = "{kind}"\nvariant = "{variant}"\ncount = {many}\n')
        if text!=before:
            path.write_text(text)
            changed += 1
    print("tiles changed",changed)


if __name__=="__main__":
    {"roll":roll,"patch":patch}[sys.argv[1]]()
