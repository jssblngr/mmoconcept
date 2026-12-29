"""Woods, rocks and living things past the old frontier (0.48).

settle() makes dens for each kind of country. grow() then plants the woods
round them, one Stand node to a tile (world/pieces/stand.gd), so a thousand
trees cost a scene no more than a thousand rows of numbers.
"""
import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, label, map_coordinates

if __package__:
    from . import banks, deep, frontier, upper
else:
    import banks
    import deep
    import frontier
    import upper

TILE = 192
GRASS, EARTH, COBBLES, SAND, WATER, CLIFF = range(6)
DENS = Path(__file__).with_name("dens.json")
F = frontier.country()
OLD = frontier.old_tiles()


def at(name, x, n):
    return map_coordinates(F[name],[np.asarray(n)/8-.5,np.asarray(x)/8-.5],order=1,mode="nearest")


# ---------------------------------------------------------------- creatures

# creature, variants, fewest, most, share, nearest and farthest tier. The tier
# grows with the walk from the nearest font: 0 within sight of home, 3 deep.
DEER = ("deer","doe: 5, stag: 1",3,6)
TABLES = {
    "meadow":[(*DEER,5,0,3),("hare","field_hare: 4, jack_hare: 1",3,4,4,0,3),("grouse","meadow_grouse",4,6,4,0,3),
              ("fox","red_fox",1,1,3,0,3),("stoat","reed_stoat: 3, dusk_stoat: 1",2,3,1.5,0,2),
              ("bristleback","bristleback: 3, pale_bristleback: 1",1,2,2,0,2),("strider","grey_strider: 2, crested_strider: 1",1,2,2,1,3),
              ("hound","surf_hound",1,2,1.5,1,3),("boar","sow: 2, tusker: 1",1,3,1.5,1,3),("wolf","grey_wolf",3,4,1,2,3)],
    "broad":[("boar","sow: 2, tusker: 1",2,4,5,0,3),(*DEER,4,0,3),("fox","red_fox",1,1,3,0,3),("bear","brown_bear",1,1,2.5,1,3),
             ("wolf","grey_wolf",3,4,2,1,3),("bristleback","pale_bristleback: 2, black_bristleback: 1",2,3,3,1,3),
             ("grouse","wood_grouse",3,5,2.5,0,3),("mossback","mossback: 3, elder_mossback: 1",1,1,1.5,1,3),("hound","holt_hound",2,3,1.5,1,3)],
    "spruce":[("wolf","grey_wolf: 3, black_wolf: 1",3,5,4,0,3),("hound","gloam_hound",2,3,3,1,3),("bristleback","black_bristleback",2,3,3.5,0,3),
              ("bear","brown_bear: 2, old_bear: 1",1,1,2,1,3),("moose","cow_moose: 2, bull_moose: 1",1,2,2,0,3),("deer","stag: 2, doe: 3",2,4,2.5,0,3),
              ("mossback","lichen_mossback: 2, elder_mossback: 1",1,1,2,1,3),("grouse","wood_grouse",3,4,2,0,3)],
    "marsh":[("heron","grey_heron",1,2,4,0,3),("toad","bog_toad: 3, king_toad: 1",2,4,5,0,3),("wisp","marsh_wisp",3,5,3.5,0,3),
             ("moose","cow_moose: 2, bull_moose: 1",1,2,2.5,0,3),("strider","grey_strider: 1, crested_strider: 1",1,2,2,0,3),
             ("stoat","reed_stoat: 1, dusk_stoat: 2",2,3,2,0,2)],
    "heath":[("marmot","moor_marmot",4,6,5,0,3),("grouse","moor_grouse",4,7,4,0,3),("fox","moor_fox",1,1,2,0,3),("hare","jack_hare: 1, dune_hare: 2",3,4,2,0,3),
             ("deer","stag: 1, doe: 3",4,7,3,0,3),("strider","crested_strider",1,2,2,1,3),("mossback","lichen_mossback",1,1,2,1,3),
             ("wolf","grey_wolf: 2, black_wolf: 1",3,5,1.5,1,3)],
    "felled":[("hare","field_hare",2,4,3,0,3),("fox","red_fox",1,1,2,0,3),("grouse","wood_grouse",3,5,2,0,3),("boar","sow: 3, tusker: 1",1,2,1.5,0,3),
              ("stoat","dusk_stoat",2,3,1,0,3)],
    "beach":[("piper","shore_piper",5,7,5,0,3),("seal","grey_seal",3,5,3.5,0,3),("gull","herring_gull",3,5,3,0,3),("crab","shingle_crab: 3, cove_crab: 1",2,3,1.5,0,3)],
    "shore":[("heron","grey_heron",1,2,5,0,3),("piper","shore_piper",4,6,2.5,0,3),("gull","herring_gull",3,4,2,0,3),("toad","bog_toad",1,3,1,0,3)],
}
# Placed by hand: where each has a reason to be.
CHOSEN = [
    ("FarHiveScouts",5744,3536,"redjaw","redjaw_scout",4),("FarHiveWarriors",5756,3588,"redjaw","redjaw_warrior",4),
    ("OldMarrow",3480,1420,"bear","old_marrow",1),("SingingStones",5333,4602,"wolf","black_wolf: 1, grey_wolf: 2",5),
    ("WebbedHollow",5452,3646,"bristleback","black_bristleback",4),("BarrowMossback",3192,4252,"mossback","elder_mossback",1),
    ("CampRats",4668,6182,"rat","barn_rat",4),("MillRats",4893,3970,"rat","barn_rat",4),
    ("LastWalkWisps",4952,1690,"wisp","marsh_wisp",5),("NarrowsMoose",5700,6560,"moose","bull_moose",1),
    ("KingstonesDeer",3428,3770,"deer","stag: 1, doe: 4",6),
    # Lights in the Blackspruce, after dark: well off the road and from anybody's
    # door, one here and there along its edge and more the further in.
    ("Lights29_26",5720.5,5048.5,"wisp","far_wisp",3),("Lights30_19",5800.5,3776.5,"wisp","far_wisp",3),("Lights29_24",5624.5,4608.5,"wisp","far_wisp",3),
    ("Lights29_28",5584.5,5400.5,"wisp","far_wisp",3),("Lights29_10",5688.5,2016.5,"wisp","far_wisp",3),("Lights30_28",5944.5,5520.5,"wisp","far_wisp",2),
    ("Lights27_20",5336.5,3880.5,"wisp","far_wisp",2),("Lights27_15",5336.5,2880.5,"wisp","far_wisp",2),("Lights29_8",5688.5,1696.5,"wisp","far_wisp",2),
    ("Lights27_19",5368.5,3648.5,"wisp","far_wisp",2),("Lights27_12",5216.5,2400.5,"wisp","far_wisp",1),("Lights27_26",5240.5,5080.5,"wisp","far_wisp",1),
    ("Lights27_9",5280.5,1760.5,"wisp","far_wisp",1),("Lights27_16",5304.5,3256.5,"wisp","far_wisp",1),
]


def settle(builders, land, roads):
    ground = np.asarray(land.ground)
    wet = np.asarray(land.water)>0
    taken,quiet = [],[]
    fonts = []
    for b in builders.values():
        for name,rp,x,_,n,*_ in b.markers:
            p = b.ox+x,b.oy+n
            if rp.endswith("/den.tscn"):
                taken.append(p)
            elif rp.endswith("/font.tscn"):
                fonts.append(p); quiet.append((*p,95))
            elif rp.endswith("/resident.tscn"):
                quiet.append((*p,48))
            elif not rp.endswith("/region.tscn"):
                quiet.append((*p,40))
    props = np.array([(b.ox+x,b.oy+n) for b in builders.values() for _,rp,x,_,n,*_ in b.props if "/plants/" not in rp])
    lanes = Image.new("L",(frontier.WIDTH//2,frontier.HEIGHT//2))
    draw = ImageDraw.Draw(lanes)
    for line,_ in roads:
        draw.line([(x/2,n/2) for x,n in line],fill=1,width=2)
    lane = distance_transform_edt(np.asarray(lanes)==0)*2
    rock = distance_transform_edt(np.isin(ground[::2,::2],(WATER,CLIFF))==0)*2
    water = distance_transform_edt(~wet[::2,::2])*2
    _,signed = frontier.walkable()
    # Only land with people or a font on it. The rest is skerries nobody can
    # reach, and nothing lives there for travellers to look at and never meet.
    pieces,_ = label(~np.isin(ground[::2,::2],(WATER,CLIFF)))
    peopled = {pieces[int(n)//2,int(x)//2] for x,n,_ in quiet}-{0}
    count = {}

    def den(name, x, n, kind, variant, many):
        b = builders.get((int(x//TILE),int(n//TILE)))
        if not b or pieces[int(n)//2,int(x)//2] not in peopled:
            return False
        b.add_marker("den", x, n, name, extras={"creature":kind,"variant":variant,"count":many})
        taken.append((x,n))
        count[kind] = count.get(kind,0)+many
        return True

    for name,x,n,kind,variant,many in CHOSEN:
        if not den(name,x,n,kind,variant,many):
            raise ValueError(f"{name} is outside the world")
    # The dens rolled for 0.48 are kept in dens.json, so that adding one place
    # by hand does not move every animal in the region (0.56). One that a
    # place made since would crowd is left out. --roll rolls them all afresh.
    if DENS.exists() and "--roll" not in sys.argv:
        by_hand = list(taken)
        for name,x,n,kind,variant,many in json.loads(DENS.read_text()):
            if min(math.dist((x,n),q) for q in by_hand)>=62 and all(math.dist((x,n),q[:2])>=q[2] for q in quiet):
                den(name,x,n,kind,variant,many)
        print("dens",len(taken),"creatures added",dict(sorted(count.items())),sum(count.values()),flush=True)
        return
    rolled = []
    rng = random.Random(4646)
    spots = {}
    def near(x, n, clear):
        i,j = int(x//160),int(n//160)
        return any(math.dist((x,n),q)<clear for a in (-1,0,1) for c in (-1,0,1) for q in spots.get((i+a,j+c),()))
    for p in taken:
        spots.setdefault((int(p[0]//160),int(p[1]//160)),[]).append(p)
    order = [(k,t) for t in range(26) for k in sorted(builders)]
    for (gx,gy),attempt in order:
        x,n = gx*TILE+rng.randrange(6,186)+.5,gy*TILE+rng.randrange(6,186)+.5
        old = (gx,gy) in OLD
        j,i = int(n)//2,int(x)//2
        k = ground[int(n),int(x)]
        coast = k==SAND and water[j,i]<14
        # The first corner keeps its own monsters: it gains only gentle ones.
        if near(x,n,(62 if coast else 74) if old else 100 if coast else 112):
            continue
        if deep.depth(x,n)>0:       # deep_places.py settles those
            continue
        if any(math.dist((x,n),q[:2])<q[2] for q in quiet) or lane[j,i]<(9 if attempt%3 else 22):
            continue
        if len(props) and np.hypot(props[:,0]-x,props[:,1]-n).min()<5:
            continue
        if not old and signed[int(n)//8,int(x)//8]<26:
            continue
        if coast:
            table = "beach" if x<1900 and n<6300 or x<2300 and n>=6300 else "shore"
        elif k!=GRASS or rock[j,i]<11:
            continue
        else:
            share = {name:sample(name,x,n) for name in ("broad","spruce","marsh","heath","felled")}
            table = max(share,key=share.get)
            if old:
                table = "heath" if share["heath"]>.4 else "marsh" if share["marsh"]>.35 else "broad" if old_wood(x,n)>.35 else "meadow"
            elif share[table]<.34:
                table = "meadow"
            if water[j,i]<34 and table in ("meadow","spruce","broad") and rng.random()<.45:
                table = "shore"
        walk = min(math.dist((x,n),f) for f in fonts)
        tier = 0 if walk<420 else 1 if walk<900 else 2 if walk<1500 else 3
        gentle = {"deer","grouse","fox","heron","piper","seal","gull","marmot","hare"}
        pool = [r for r in TABLES[table] if r[5]<=tier<=r[6] and (not old or r[0] in gentle or (r[0] in ("toad","boar") and tier>1))]
        if not pool:
            continue
        kind,variant,low,high,*_ = rng.choices(pool,[r[4] for r in pool])[0]
        name,many = f"{table.title()}{gx}_{gy}{chr(97+attempt)}",rng.randint(low,high)
        if den(name,x,n,kind,variant,many):
            spots.setdefault((int(x//160),int(n//160)),[]).append((x,n))
            rolled.append([name,x,n,kind,variant,many])
    DENS.write_text("[\n"+",\n".join(json.dumps(d) for d in rolled)+"\n]\n")
    print("dens",len(taken),"creatures added",dict(sorted(count.items())),sum(count.values()),flush=True)


def sample(name, x, n):
    return frontier.sample(F[name],x,n)


def old_wood(x, n):
    if __package__:
        from .build_world import WOODS
    else:
        from build_world import WOODS
    return max(math.exp(-((x-e)/w)**2-((n-y)/h)**2) for e,y,w,h in WOODS)


# ---------------------------------------------------------------- woods

GAME = frontier.__file__.rsplit("/tools/",1)[0]+"/game/"
BROAD = [("trees/oak_a",3),("trees/oak_b",3),("trees/birch_b",1.4),("trees/birch_c",1.2),("trees/birch_a",.8),("trees/sapling_a",1.2),("trees/snag_a",.25)]
SPRUCE = [("trees/spruce_tall_a",3),("trees/spruce_tall_b",3),("trees/spruce_a",1),("trees/spruce_b",1),("trees/spruce_c",1),("trees/pine_tall_a",.8),("trees/pine_tall_b",.7),("trees/snag_b",.5)]
MARSH = [("trees/alder_a",3),("trees/willow_a",2),("trees/snag_a",1),("trees/snag_b",1),("trees/birch_b",.6)]
HEATH = [("trees/pine_tall_a",1),("trees/birch_c",1),("trees/spruce_c",.6),("trees/sapling_a",1.2)]
OPEN = [("trees/oak_a",2),("trees/oak_b",1.6),("trees/birch_b",1),("trees/birch_a",1),("trees/sapling_a",.8)]
UNDER = {
    "broad":[("plants/bracken_a",5),("plants/bramble_a",2),("wood/log_mossy_a",.8),("wood/log_mossy_b",.8),("wood/stump_mossy",.5),("rocks/mossy_rock_a",.4),("rocks/mossy_rock_b",.5),("rocks/mossy_rock_e",.6),("plants/shrub_b",1.4)],
    "spruce":[("wood/log_mossy_a",1.3),("wood/log_mossy_b",1.3),("wood/stump_mossy",.8),("rocks/mossy_rock_b",.8),("rocks/mossy_rock_e",.9),("rocks/glacial_b",.4),("plants/fern_b",2),("plants/bracken_a",1)],
    "marsh":[("plants/cattails_a",5),("plants/sedge_a",5),("plants/marsh_reeds",3),("wood/log_mossy_b",.6)],
    "heath":[("plants/heather_a",7),("rocks/glacial_a",.9),("rocks/glacial_b",.9),("rocks/scree_a",.6),("rocks/pitted_boulder",.5),("plants/shrub_b",.5)],
    "meadow":[("plants/shrub_b",1.4),("plants/bramble_a",.7),("rocks/glacial_b",.35),("rocks/pitted_boulder",.5),("rocks/mossy_rock_e",.5),("plants/seed_spikes",.8)],
    "felled":[("wood/stump_a",3),("wood/stump_b",3),("plants/bramble_a",2),("wood/branches",1),("plants/bracken_a",1.5)],
}
EDGE = [("rocks/glacial_a",1.4),("rocks/glacial_b",1.4),("rocks/scree_a",1),("rocks/mossy_rock_a",.6)]
# Until a new model exists the nearest old one stands in for it.
STAND_IN = {"oak":"trees/birch_a","birch":"trees/birch_a","spruce_tall":"trees/spruce_a","pine_tall":"trees/pine","willow":"trees/birch_a","alder":"trees/birch_a",
            "sapling":"plants/shrub_a","snag":"wood/stump_tall","log_mossy":"wood/log_fallen","stump_mossy":"wood/stump_a","glacial_a":"rocks/pitted_boulder",
            "glacial_b":"rocks/mossy_rock_b","scree":"rocks/shale_flat","bracken":"plants/fern_a","heather":"plants/shrub_b","cattails":"plants/marsh_reeds",
            "sedge":"plants/grass_clump_a","bramble":"plants/shrub_b"}
_known = {}


def model(kind):
    if kind not in _known:
        import os
        _known[kind] = kind if os.path.exists(f"{GAME}props/{kind}.tscn") else next(v for k,v in STAND_IN.items() if k in kind)
    return _known[kind]


def tree_chance(f, wet, reach=1.):
    """How likely each place is to hold a tree. reach fades what is not wood:
    single trees, and the alders of the marsh and the banks."""
    wood = np.maximum(f["broad"],f["spruce"])
    chance = np.maximum(.016*reach,.86*np.clip(wood*1.25-.12,0,1))
    chance = np.maximum(chance,.17*f["marsh"]*reach)
    chance = np.where(f["heath"]>.4,np.maximum(.02*reach,.86*np.clip(wood*1.25-.3,0,1)),chance)
    chance = np.where(f["felled"]>.4,.006*reach,chance)
    # Alder and willow follow the water.
    chance = np.where((wet>8)&(wet<20),np.maximum(chance,.17*reach),chance)
    return np.where(wet<5,0,chance)


def under_chance(f, reach=1.):
    """The same for logs, ferns and stones, with the country each belongs to."""
    share = np.stack([f[k] for k in ("broad","spruce","marsh","heath","felled")])
    top = share.argmax(0); high = share.max(0)
    chance = np.where(high>.3,np.array([.30,.24,.34,.40,.16])[top],.05)
    return np.where((high>.3)&(top<2),chance,chance*reach),top,high


def by_the_channels(rows, ground, ox, oy, model):
    """Chance leaves a gap in a thicket now and then that a canoe gets into, and three trunks on
    a landing now and then that none does. On the short channels up the lakes (0.100) one of
    either is a tenth of the bank, so there it is put right: canoe/trip.gd refuses."""
    solid = lambda r: any(part in r[0] for part in ("trees/","deep/","rocks/","wood/"))
    rng = np.random.default_rng(980000+oy+ox//TILE)
    room = 12
    around = ground[oy-room:oy+TILE+room,ox-room:ox+TILE+room]
    off = distance_transform_edt(around!=WATER)[room:-room,room:-room]
    n,x = np.mgrid[oy:oy+TILE,ox:ox+TILE]+.5
    wood,gravel = banks.stands(x,n,"wood",5.)>.99,banks.stands(x,n,"gravel",8.)>0
    kept = []
    for r in rows:
        i,j = int(r[1]-ox),int(r[2]-oy)
        if solid(r) and gravel[j,i] and off[j,i]<11 and any(solid(q) and math.hypot(q[1]-r[1],q[2]-r[2])<8.8 for q in kept):
            continue
        kept.append(r)
    stand = [(r[1],r[2]) for r in kept if solid(r)]
    grass = ground[oy:oy+TILE,ox:ox+TILE]==GRASS
    inner = np.zeros_like(grass); inner[1:-1,1:-1] = True
    may = np.argwhere(grass&inner&(off>1.1)&(off<7)&wood)+.5
    for j,i in np.argwhere(grass&wood&(off<4.2)):
        here = (i+.5+ox,j+.5+oy)
        while sum(math.dist(here,q)<3.7 for q in stand)<3 and len(may):
            d = np.hypot(may[:,1]+ox-here[0],may[:,0]+oy-here[1])
            near = [k for k in np.argsort(d)[:24] if d[k]<3.2 and all(math.hypot(may[k,1]+ox-a,may[k,0]+oy-b)>1. for a,b in stand)]
            if not near:
                break
            v,u = may[near[int(rng.integers(min(len(near),5)))]]
            which = [k for k,_ in banks.BARE][int(rng.integers(len(banks.BARE)))]
            stand.append((u+ox,v+oy))
            kept.append((model(which),u+ox,v+oy,int(rng.integers(360)),float(rng.uniform(.8,1.2))))
    return kept


def grow(builders, land, roads, planted=None):
    """planted: the tiles to plant, or every one."""
    planted = None if planted is None else set(planted)
    ground = np.asarray(land.ground)
    clear = Image.new("L",land.ground.size)
    draw = ImageDraw.Draw(clear)
    for line,r in roads:
        draw.line(line,fill=1,width=int(2*r+7),joint="curve")
    for line,r in deep.clear_lines():
        draw.line(line,fill=1,width=int(2*r),joint="curve")
    for x,n in deep.cairns()+deep.ONWARD:
        draw.ellipse((x-3,n-3,x+3,n+3),fill=1)
        draw.polygon([(x-3,n),(x+3,n),(x+9,n-11),(x+1,n-11)],fill=1)      # nothing between it and the camera
    for x,n in deep.glades():
        draw.ellipse((x-6,n-6,x+6,n+6),fill=1)
    for x,n,w,h in deep.shapes()+upper.shapes():
        draw.ellipse((x-w,n-h,x+w,n+h),fill=1)
    if __package__:
        from .landscape import CLIFFS, FIELDS
    else:
        from landscape import CLIFFS, FIELDS
    for pts in FIELDS:
        draw.polygon(pts,fill=1)
    for x,n,r in [(1440,3936,104),(1655,3995,113),(1780,3860,45),(1440,6020,65),(2039,3720,45),(874,2038,39),
                  (1680,2910,75),(1308,3928,52),(1460,5260,25),(1400,4112,29),(1752,4968,27),(1846,2960,17),(1066,4284,50),(1090,4246,34),(1110,4214,26),
                  *[(s["view"][0]+q*.5,s["view"][1]-q*.866,34) for s in CLIFFS for q in (-45,-10,25)],
                  (*frontier.CEDARHEARTH,70),(*frontier.ROSTOCK,66),(*frontier.TAMARAK,46),(4640,3850,36),(3078,5182,20),
                  (4862,3944,46),(4640,6170,40),(3452,3792,24),(3768,3886,22),(3870,5992,10),
                  (2653,1693.6,12.5),(2650,1702,8.5),(2662.5,1709.5,7.5)]:          # light falls on the shrine in the wood
        draw.ellipse((x-r,n-r,x+r,n+r),fill=1)
    for b in builders.values():
        for _,rp,lx,_,ln,_,_,*rest in [(*q,None) for q in b.props+b.markers]:
            x,n = b.ox+lx,b.oy+ln
            r = 3.2 if rp.endswith("/region.tscn") else 15 if rp.endswith("/den.tscn") else 14 if "/markers/" in rp else 9 if "buildings/" in rp else 5 if "walls/" in rp else 3.4
            draw.ellipse((x-r,n-r,x+r,n+r),fill=1)
    clear = np.asarray(clear)
    water = distance_transform_edt(ground[::2,::2]!=WATER)*2
    _,signed = frontier.walkable()
    reach,broad,spruce = frontier.blend()
    _,first = frontier.near_old()
    touched = np.where(first,np.maximum(reach,np.maximum(broad,spruce)),np.maximum(abs(broad-F["broad"]),abs(spruce-F["spruce"])))>.01
    near = lambda field,x,n: map_coordinates(field,[np.asarray(n)/8-.5,np.asarray(x)/8-.5],order=1,mode="nearest")
    def blended(f, x, n):
        """The frontier's woods as far as they reach here (blend())."""
        return {**f,"broad":near(broad,x,n),"spruce":near(spruce,x,n)}
    total = 0
    for (gx,gy),b in sorted(builders.items()):
        if planted is not None and (gx,gy) not in planted:
            continue
        rng = np.random.default_rng(777000+gy*100+gx)
        old = (gx,gy) in OLD
        ox,oy = b.ox,b.oy
        rows = []
        here = np.s_[max(oy//8-1,0):(oy+TILE)//8+1,max(ox//8-1,0):(ox+TILE)//8+1]
        crossing = False                # planting blend()'s woods among what already grows
        def scatter(cell, choose, soft_only=False):
            m = int(TILE//cell)
            v,u = np.mgrid[0:m,0:m]
            step = TILE/m
            x = ox+(u+rng.uniform(.06,.94,u.shape))*step
            n = oy+(v+rng.uniform(.06,.94,v.shape))*step
            x,n = np.clip(x.ravel(),ox+1.5,ox+TILE-1.5),np.clip(n.ravel(),oy+1.5,oy+TILE-1.5)
            i,j = x.astype(int),n.astype(int)
            kind = ground[j,i]
            edge = signed[j//8,i//8] if not old else np.full(x.shape,99.)
            free = clear[j,i]==0
            f = {name:at(name,x,n) for name in ("broad","spruce","marsh","heath","felled","glade")}
            if crossing:
                f = {**blended(f,x,n),"before":f}
            elif old:
                e = np.array([old_wood(a,c) for a,c in zip(x,n)])
                leafy = (n>2750)&(n<3800)
                f["broad"] = e*np.where(leafy,.95,.3); f["spruce"] = e*np.where(leafy,.15,.9)
                f["marsh"] = f["marsh"]*1.; f["felled"] = np.zeros_like(e)
            choose(x,n,kind,edge,free,f,water[j//2,i//2],rng.random(x.shape),rng.random(x.shape))
        def add(which, x, n, size):
            rows.append((model(which),x,n,rng.integers(360),size))
        def pick(table):
            w = np.array([t[1] for t in table]); return table[rng.choice(len(table),p=w/w.sum())][0]
        spots = []
        def apart(x, n, clear):
            taken = np.array(spots) if spots else np.full((1,2),-1e9)
            return np.hypot(taken[:,:1]-x,taken[:,1:]-n).min(0)>=clear
        def trees(x,n,kind,edge,free,f,wet,p,q):
            open_ = (kind==GRASS)&free&(edge>=0)
            wood = np.maximum(f["broad"],f["spruce"])
            chance = upper.growing(x,n,deep.growing(x,n,tree_chance(f,wet,near(reach,x,n) if crossing else 1.)))
            # Trunks in the beavers' ponds, and no crowns.
            open_ |= (kind==WATER)&free&upper.drowned(x,n)&(not crossing)
            if crossing:
                open_ &= apart(x,n,2.6)
                if not old:
                    chance = chance-tree_chance(f["before"],wet)
            elif old:
                chance = np.where(wood<.3,.004,chance*.62)
            # The tangle past the border: too thick to walk into.
            wall = (kind==CLIFF)&(edge<0)&(edge>-46)&(wet>5)&(not crossing)
            for k in np.flatnonzero((open_&(p<chance))|(wall&(p<np.where(x>7060,np.where((n>3250)&(n<5100),.13,.62),.62)))):
                a = f["broad"][k]; c = f["spruce"][k]
                table = (HEATH if f["heath"][k]>.4 and wood[k]<.3 else MARSH if f["marsh"][k]>.4 or (wet[k]<20 and wood[k]<.5) else
                         SPRUCE if c>a and c>.12 else BROAD if a>.12 else EDGE if wall[k] else OPEN)
                far = deep.depth(x[k],n[k])>0
                if far:
                    table = deep.trees(x[k],n[k])
                elif not old and not wall[k]:
                    table = upper.trees(x[k],n[k],table)
                which = pick(table)
                if wall[k] and q[k]<.2:
                    which = pick(EDGE)
                size = rng.uniform(.82,1.28)
                if which.startswith("rocks/"):
                    size *= 1.2
                add(which,x[k],n[k],size)
                spots.append((x[k],n[k]))
        scatter(6.4 if not old else 6.8,trees)
        def dead(x,n,kind,edge,free,f,wet,p,q):
            for k in np.flatnonzero((kind==GRASS)&free&(p<deep.poles(x,n))):
                if apart(x[k:k+1],n[k:k+1],2.0)[0]:
                    add("deep/pole_"+"abcd"[int(q[k]*3.99)],x[k],n[k],rng.uniform(.85,1.25))
                    spots.append((x[k],n[k]))
        def under(x,n,kind,edge,free,f,wet,p,q):
            open_ = (kind==GRASS)&free&(edge>=-6)
            chance,top,high = under_chance(f,near(reach,x,n) if crossing else 1.)
            chance = np.where(deep.depth(x,n)>deep.QUIET-60,.42,chance)
            if crossing and not old:
                chance = chance-under_chance(f["before"])[0]
            elif old and not crossing:
                chance = chance*.35
            for k in np.flatnonzero(open_&(p<chance)&apart(x,n,1.9)):
                if deep.depth(x[k],n[k])>deep.QUIET-60:
                    add(pick(deep.BARE if deep.edge_of_belt(x[k],n[k])>0 else deep.UNDER),x[k],n[k],rng.uniform(.8,1.5))
                    continue
                name = ("broad","spruce","marsh","heath","felled")[top[k]] if high[k]>.3 else "meadow"
                add(pick(UNDER[name]),x[k],n[k],rng.uniform(.8,1.5))
            if crossing:
                return
            # Reeds in the shallows and rocks along the lake shores.
            for k in np.flatnonzero((kind==SAND)&free&(wet<8)&(x>1800)&(p<.42)):
                add(pick([("plants/cattails_a",4),("plants/sedge_a",3),("plants/marsh_reeds",3),("rocks/mossy_rock_e",1.2),("rocks/glacial_b",.5)]),x[k],n[k],rng.uniform(.8,1.4))
        many = len(rows)
        scatter(7.2,under)
        if deep.depth(ox+TILE-1,oy+TILE/2)>0:
            # Its own dice, so that the rest of the world stays as it was.
            before,rng = rng,np.random.default_rng(595000+gy*100+gx)
            scatter(4.6,dead)
            scatter(6.1,under)
            rows += deep.across(gx,gy,rng)
            rng = before
        if banks.touches(ox,oy,TILE):
            # The thickets by the river and what lies on its landings, with dice of their own.
            before,rng = rng,np.random.default_rng(970000+gy*100+gx)
            crowns = [r for r in spots]
            def by_the_river(x,n,kind,edge,free,f,wet,p,q):
                for k in np.flatnonzero((kind==GRASS)&free&(p<banks.thicket(x,n,wet))):
                    if apart(x[k:k+1],n[k:k+1],1.45)[0]:
                        leafy = banks.crown(x[k],n[k],wet[k]) and all(math.hypot(x[k]-a,n[k]-b)>banks.SPREAD for a,b in crowns)
                        if leafy:
                            crowns.append((x[k],n[k]))
                        add(pick(banks.CROWNS if leafy else banks.BARE),x[k],n[k],rng.uniform(.8,1.2))
                        spots.append((x[k],n[k]))
            def washed_up(x,n,kind,edge,free,f,wet,p,q):
                for k in np.flatnonzero((kind==SAND)&free&(p<banks.landing(x,n,wet))):
                    if apart(x[k:k+1],n[k:k+1],3.4)[0]:
                        add(pick(banks.STONES),x[k],n[k],rng.uniform(.5,.95))
                        spots.append((x[k],n[k]))
            scatter(2.05,by_the_river)
            scatter(4.0,washed_up)
            rng = before
        # Both sides of the old border (0.58.1). What grew before keeps its
        # place: the first corner only gains, the frontier also thins.
        rng = np.random.default_rng(581000+gy*100+gx)
        if not old and touched[here].any() and rows:
            x = np.array([r[1] for r in rows]); n = np.array([r[2] for r in rows])
            i,j = x.astype(int),n.astype(int)
            f = {name:at(name,x,n) for name in ("broad","spruce","marsh","heath","felled")}
            thin = blended(f,x,n)
            wet = water[j//2,i//2]
            left = np.where(np.arange(len(rows))<many,tree_chance(thin,wet)/np.maximum(tree_chance(f,wet),1e-9),
                            under_chance(thin)[0]/under_chance(f)[0])
            stay = (ground[j,i]!=GRASS)|(rng.random(len(rows))<left)
            rows = [r for r,keep in zip(rows,stay) if keep]
            spots = [s for s,keep in zip(spots,stay) if keep]
        if touched[here].any():
            crossing = True
            scatter(6.4,trees)
            scatter(7.2,under)
        rows += deep.threaded(rows,np.random.default_rng(590000+gy*100+gx))
        if banks.touches(ox,oy,TILE,banks.WATERS[2:]):
            rows = by_the_channels(rows,ground,ox,oy,model)
        if not rows:
            continue
        kinds = sorted({r[0] for r in rows})
        x = np.array([r[1] for r in rows]); n = np.array([r[2] for r in rows])
        y = map_coordinates(land.posts,[n/8-.5,x/8-.5],prefilter=False,mode="nearest")+land.detail[n.astype(int),x.astype(int)]*(4/255)
        flat = ", ".join(f"{kinds.index(k)}, {a-ox-96:.1f}, {h-.04:.2f}, {-(c-oy-96):.1f}, {t}, {s:.2f}" for (k,a,c,t,s),h in zip(rows,y))
        names = ", ".join(f'"{k}"' for k in kinds)
        b.add_prop("res://props/plants/stand.tscn",ox+96.,oy+96.,name="Wild",y_override=0.,
                   extras={"kinds":f"PackedStringArray({names})","things":f"PackedFloat32Array({flat})"})
        total += len(rows)
    print("things growing",total,flush=True)
