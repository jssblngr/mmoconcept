"""Who lives round the Upper Lakes (0.100), in east/north metres. SPOILERS (docs/upper-lakes.md).

    python3 tools/penobay/upper_wild.py      choose them afresh, into upper_dens.json

Then build_world.py --upper, which places them, and rebake. What has a reason to be where it
is stands in CHOSEN. The rest is chosen by the country round each open spot, as wilds.py and
prowl.py do it: gentle along the Long Carry and round Sinners Refuge, hard under the
Blackspruce. Reads the baked tiles, so bake before this whenever the land has changed.
"""
import json
import math
import random
from collections import Counter
from pathlib import Path

import numpy as np
from scipy.ndimage import distance_transform_edt, label

import frontier
import reach
import upper

BAKED = reach.BAKED
OUT = Path(__file__).with_name("upper_dens.json")
APART = 82                      # metres from any other den
SHY = 58                        # hunters keep this far from the Long Carry
FAR = 150                       # and what lives under the Blackspruce keeps this far from it
ASIDE = 32                      # and this far from the Dark Shore's own path: one hears it first
HOME = 190                      # and this far from Sinners Refuge
GENTLE = .34                    # share of them that hurt nobody, on the bright side
# creature, variants, fewest, most, share
HUNTERS = {
    "bright":[("bristleback","pale_bristleback: 3, moss_bristleback: 1",1,2,3),("stoat","dusk_stoat: 3, white_stoat: 1",2,3,2),("lynx","wood_lynx",1,1,2.5),("bear","brown_bear",1,1,2.5),
              ("beetle","horned_beetle",1,2,2),("moose","cow_moose: 2, bull_moose: 1",1,2,2),("wolf","grey_wolf",2,3,1.5),("boar","sow: 2, tusker: 1",1,3,1.5)],
    "hemlock":[("wolf","grey_wolf: 2, white_wolf: 2",2,4,2.5),("lynx","wood_lynx: 2, shade_lynx: 1",1,1,2.5),("moose","cow_moose: 2, bull_moose: 1",1,2,3),("gulon","gulon",1,1,2.5),
               ("bear","brown_bear: 3, old_bear: 1",1,1,2),("mossback","mossback: 1, lichen_mossback: 2",1,1,1.5),("beetle","midnight_beetle: 1, horned_beetle: 2",1,2,1.5),("stoat","white_stoat",2,4,1.5)],
    "downs":[("wolf","white_wolf",3,4,2),("gulon","gulon: 1, hoary_gulon: 2",1,1,2.5),("strider","white_strider: 3, grey_strider: 1",1,2,3),("stoat","white_stoat",2,4,2.5),
             ("beetle","rust_beetle",1,3,1.5),("mossback","lichen_mossback",1,1,1.5)],
    "wet":[("newt","spotted_newt: 3, red_newt: 1",2,4,3),("moose","cow_moose: 2, bull_moose: 1",1,2,2.5),("toad","bog_toad: 3, king_toad: 1",2,3,2.5),("strider","grey_strider: 1, crested_strider: 1",1,2,1.5)],
    "dark":[("hound","gloam_hound",2,3,3.6),("wolf","black_wolf",2,4,3),("bristleback","black_bristleback",2,3,3),("lynx","shade_lynx",1,1,2.5),("bear","old_bear: 2, brown_bear: 1",1,1,2.5),
            ("gulon","hoary_gulon",1,1,2),("beetle","midnight_beetle",1,2,1.5),("moose","bull_moose",1,1,1.5),("mossback","elder_mossback: 1, lichen_mossback: 2",1,1,1.2)],
    "shore":[("newt","spotted_newt: 4, red_newt: 1",2,4,3),("toad","bog_toad: 2, red_toad: 1",2,3,2),("strider","crested_strider: 1, grey_strider: 2",1,2,2),("moose","cow_moose",1,2,1.5)],
}
QUIET = {
    "bright":[("deer","doe: 5, stag: 1",3,6,4),("hare","field_hare: 2, white_hare: 2",2,4,3),("grouse","wood_grouse",3,5,3),("fox","red_fox",1,1,2.5)],
    "hemlock":[("deer","stag: 2, doe: 3",2,4,3),("grouse","wood_grouse",3,4,3),("fox","black_fox: 2, red_fox: 1",1,1,2),("hare","white_hare",2,3,2)],
    "downs":[("marmot","moor_marmot: 3, hoary_marmot: 1",4,6,4),("grouse","moor_grouse",4,7,4),("fox","moor_fox",1,1,2),("hare","white_hare: 2, dune_hare: 1",3,4,3)],
    "wet":[("heron","grey_heron: 2, night_heron: 1",1,2,4),("deer","doe: 3, stag: 1",2,4,1)],
    "dark":[("deer","stag",1,2,1),("grouse","wood_grouse",2,3,1),("fox","black_fox",1,1,1)],
    "shore":[("heron","grey_heron: 3, night_heron: 1",1,2,4),("piper","shore_piper: 1, grey_piper: 1",4,6,2.5),("gull","herring_gull",3,4,2)],
}
# Spots by which there is a pocket behind rocks and roots that nobody can walk to, and one of a
# den could turn up in it. The game says so (tests/reach.gd): the metres here are too coarse.
POCKETS = set()
# Where each has a reason to be: name, x, n, creature, variants, how many, and what sort of
# place it wants, or none: "brink" is dry ground at the water, "top" is the very spot.
CHOSEN = [
    # So that the Long Carry is quiet and not empty: somebody by the way every minute and a half or so.
    ("CarryTusks",4474.5,7905.5,"bristleback","pale_bristleback: 3, moss_bristleback: 1",2),("CarryWolves",4488.5,8200.5,"wolf","grey_wolf",2),
    ("CarryBoar",4655.5,8855.5,"boar","sow: 2, tusker: 1",2),("CarryLynx",4970.5,9002.5,"lynx","wood_lynx",1),
    ("CarryBear",5478.5,9085.5,"bear","brown_bear",1),("CarryWinter",5520.5,9548.5,"wolf","grey_wolf: 2, white_wolf: 2",2),
    # Near enough to see who goes by. The lone wolf is there for the herd.
    ("CarryTrail",4494.5,8398.5,"wolf","grey_wolf",1),("CarryStoats",4838.5,8930.5,"stoat","dusk_stoat: 3, white_stoat: 1",2),
    ("CarryGulon",5215.5,8985.5,"gulon","gulon",1),("CarryNotch",5442.5,9290.5,"bristleback","pale_bristleback",2),
    ("DownsStoats",4055.5,9190.5,"stoat","white_stoat",3),("DownsBeetles",3848.5,8830.5,"beetle","rust_beetle",2),
    # And on the Dark Shore, where chance had left it quiet for too long.
    ("DarkWolves",6450.5,8911.5,"wolf","black_wolf",3),("DarkHounds",5996.5,8714.5,"hound","gloam_hound",2),("DarkNarrows",5420.5,8545.5,"wolf","black_wolf",2),
    ("DarkBear",6119.5,7632.5,"bear","old_bear",1),("DarkLast",6300.5,6811.5,"wolf","black_wolf",3),
    # Lights among the trees across the water, after dark, for whoever looks over from the Refuge.
    ("UpperLights1",6640.5,9330.5,"wisp","far_wisp",3),("UpperLights2",6450.5,8800.5,"wisp","far_wisp",3),
    ("UpperLights3",5760.5,8380.5,"wisp","far_wisp",2),("UpperLights4",6560.5,7230.5,"wisp","far_wisp",3),
    ("UpperLights5",6060.5,7760.5,"wisp","far_wisp",2),
    # The great herd of the Bald Downs. Where it walks is in game/data/herds.json.
    ("DownsHerd1",4010.5,8500.5,"caribou","caribou: 5, caribou_bull: 1",12),("DownsHerd2",3990.5,8510.5,"caribou","caribou: 5, caribou_bull: 1",12),
    ("DownsHerd3",3970.5,8530.5,"caribou","caribou: 5, caribou_bull: 1",12),("DownsHerd4",3960.5,8560.5,"caribou","caribou: 5, caribou_bull: 1",9),
    # A pair on every lake, and more on the two big ones, so that each has another to answer it.
    ("LoonsKegWest",5270.5,7330.5,"loon","loon",2,"brink"),("LoonsKegEast",6290.5,7130.5,"loon","loon",1,"brink"),
    ("LoonsCrosswindSouth",5060.5,7830.5,"loon","loon",2,"brink"),("LoonsCrosswindWest",4745.5,8315.5,"loon","loon",2,"brink"),
    ("LoonsCrosswindEast",5330.5,8300.5,"loon","loon",1,"brink"),("LoonsMudpoolSouth",5960.5,8760.5,"loon","loon",2,"brink"),
    ("LoonsMudpoolNorth",5760.5,9540.5,"loon","loon",1,"brink"),("LoonsSaying",6130.5,10060.5,"loon","loon",2,"brink"),
    ("LoonsLongreachEast",6760.5,10010.5,"loon","loon",2,"brink"),("LoonsLongreachWest",5640.5,10330.5,"loon","loon",2,"brink"),
    # The Lodge Flats are theirs.
    ("LodgeSouth",5060.5,9170.5,"beaver","beaver",2,"brink"),("LodgeMiddle",5130.5,9260.5,"beaver","beaver",3,"brink"),
    ("LodgeNorth",5240.5,9330.5,"beaver","beaver",2,"brink"),("LodgeLongreach",5720.5,10190.5,"beaver","beaver",2,"brink"),
    # Where the water moves a little.
    ("OttersJam",5300.5,8760.5,"otter","otter",3,"brink"),("OttersMudpool",5930.5,9560.5,"otter","otter",4,"brink"),
    ("OttersKeg",5620.5,7560.5,"otter","otter",3,"brink"),("OttersPardon",6560.5,9820.5,"otter","otter",3,"brink"),
    # Where people have sat and eaten.
    ("JaysOpenCamp",4556.5,8640.5,"camp_jay","camp_jay",2),("JaysDriveCamp",6066.5,8684.5,"camp_jay","camp_jay",2),
    ("JaysRefuge",6030.5,9690.5,"camp_jay","camp_jay",2),("JaysKettles",5870.5,9790.5,"camp_jay","camp_jay",1),
    # One to a hill, and the Three Rounds are theirs. They go sixteen metres from the top.
    ("SlantbackRound1",3905.5,8655.5,"slantback","slantback",1,"top"),("SlantbackRound2",4120.5,8890.5,"slantback","old_slantback",1,"top"),
    ("SlantbackRound3",4075.5,8560.5,"slantback","slantback",1,"top"),
    # Somebody weeping, well off the road, among hemlocks and spruces.
    ("SorryCarry",4790.5,8720.5,"sorry","sorry",1),("SorryFlats",5530.5,9280.5,"sorry","sorry",1),("SorryBench",5760.5,9930.5,"sorry","sorry",1),
    ("SorryPardon",6640.5,9700.5,"sorry","sorry",1),("SorryDark",6540.5,9010.5,"sorry","sorry",1),("SorryKeg",6490.5,7360.5,"sorry","sorry",1),
    # The Bailiff's end of the Long Carry. The road he walks is in game/data/named.json.
    ("Bailiff",4686.5,7558.5,"bailiff","bailiff",1,"top"),
    # Pale things on the trunks along the Dark Shore. Each lot is a torch gone early.
    ("MothsBridge",6462.5,9380.5,"candle_moth","candle_moth",5),("MothsFlight",6440.5,9130.5,"candle_moth","candle_moth",6),
    ("MothsCamp",6240.5,8700.5,"candle_moth","candle_moth",5),("MothsJam",5580.5,8730.5,"candle_moth","candle_moth",5),
    ("MothsCrosswind",5400.5,8330.5,"candle_moth","candle_moth",6),("MothsKeg",6060.5,7690.5,"candle_moth","candle_moth",6),
    ("MothsOutlet",6440.5,7060.5,"candle_moth","candle_moth",5),
]


def ground():
    """(open to walk, in reach of Pebblewick, water, sand) at a metre, over the new land's box."""
    x0,n0,x1,n1 = upper.BOX
    west,south = x0//192,n0//192
    shape = ((n1//192-south+1)*192,(x1//192-west+1)*192)
    open_,wet,sand = (np.zeros(shape,bool) for _ in range(3))
    circles = []
    for path in BAKED.glob("*_*.json"):
        gx,gy = map(int,path.stem.split("_"))
        if not (west<=gx<west+shape[1]//192 and south<=gy<south+shape[0]//192):
            continue
        t = json.loads(path.read_text())
        a,b = (gx-west)*192,(gy-south)*192
        open_[b:b+192,a:a+192] = reach.rows(t["ground"])
        letters = np.full((192,192),"x")
        for j,row in enumerate(t["ground"]):
            i = 0
            for many,c in reach.re.findall(r"(\d*)([a-z])",row):
                many = int(many or 1); letters[191-j,i:i+many] = c; i += many
        wet[b:b+192,a:a+192] = letters=="w"; sand[b:b+192,a:a+192] = letters=="s"
        circles += t["circles"]
    for cx,cn,r in circles:
        i,j = int(cx-west*192),int(cn-south*192)
        k = max(1,round(r))
        open_[max(j-k,0):j+k+1,max(i-k,0):i+k+1] = False
    parts,_ = label(open_)
    size = np.bincount(parts.ravel()); size[0] = 0
    return west*192,south*192,distance_transform_edt(open_),parts,parts[7180-south*192,4230-west*192],distance_transform_edt(~wet),sand


def main():
    west,south,room,parts,_,water,sand = ground()
    # The two sides hang together by the bridge and the Jam: whatever is big is in reach (reach.py says so).
    size = np.bincount(parts.ravel()); size[0] = 0
    big = size>40000
    index = json.loads((BAKED/"index.json").read_text())
    calm = [(*f["at"],110) for f in index["fonts"]]+[(*r["at"],50) for r in index["residents"]]
    calm += [(*q["at"],40) for k in ("arrivals","gates","seams","sites","targets") for q in index[k]]
    calm = [c for c in calm if c[1]>6000]
    taken = [tuple(d["at"]) for d in index["dens"] if d["at"][1]>6000 and not d["name"].startswith("Upper")]
    ways = {name:np.array(points) for name,points,_ in upper.lines()}
    def off(names,x,n):
        return min(float(upper.to_line(np.array(x),np.array(n),ways[k])) for k in names)
    dice = random.Random(100100)
    f = frontier.country()
    # Those with a reason stand on the nearest ground that suits them to where they were wanted.
    known = json.loads((BAKED.parents[1]/"data/creatures.json").read_text())["creatures"]
    fair = {"":(room>=4)&big[parts],"brink":(room>=1.5)&big[parts]&(water<3.2),"top":(room>=1)&big[parts]}
    rows = []
    for name,x,n,kind,variant,many,*sort in CHOSEN:
        if kind not in known:
            print("nobody knows a",kind,"yet:",name)
            continue
        j,i = int(n-south),int(x-west)
        a,b = max(j-160,0),max(i-160,0)
        js,is_ = np.nonzero(fair[sort[0] if sort else ""][a:j+160,b:i+160])
        far = np.hypot(js+a-j,is_+b-i)
        k = far.argmin()
        rows.append([name,float(is_[k]+b+west)+.5,float(js[k]+a+south)+.5,kind,variant,many])
        if far[k]>12:
            print(name,"stands at",rows[-1][1:3],"%.0f m from where it was wanted"%far[k])
    taken += [(r[1],r[2]) for r in rows]
    x0,n0,x1,n1 = upper.BOX
    kinds,letters = Counter(),Counter()
    spots = [(dice.randrange(x0,x1)+.5,dice.randrange(n0,10740)+.5) for _ in range(60000)]
    spots.sort(key=lambda p: water[int(p[1]-south),int(p[0]-west)]>14)       # the shores are narrow: they choose first
    for x,n in spots:
        j,i = int(n-south),int(x-west)
        if room[j,i]<4 or not big[parts[j,i]] or upper.inside(x,n)<12 or frontier.sample(upper._kept["new"],x,n)<.9:
            continue
        if any(math.dist((x,n),q)<APART for q in taken) or any(math.dist((x,n),q[:2])<q[2] for q in calm):
            continue
        lane = off(ways,x,n)
        if lane<9 or any(math.dist((x,n),q[:2])<max(q[2:4])+8 for q in upper.OPEN):
            continue
        g = {k:frontier.sample(f[k],x,n) for k in ("spruce","broad","marsh","heath")}
        dark = float(upper.country_of(np.array(x),np.array(n))["dark"])>.5
        home = math.dist((x,n),upper.REFUGE)
        carry = off(["LongCarry"],x,n)
        if dark and carry>FAR and home>FAR:
            which = "dark"
        elif water[j,i]<14:
            which = "wet" if upper.drowned(x,n) else "shore"
        elif g["marsh"]>.4:
            which = "wet"
        elif g["heath"]>.4:
            which = "downs"
        else:
            which = "hemlock" if g["spruce"]>g["broad"] and n>9000 else "bright"
        # Dice of its own for each spot, so that a change to the land changes only who lives there.
        own = random.Random(int(x)*20011+int(n))
        gentle = own.random()<(.16 if which=="dark" else GENTLE) or home<HOME
        if not gentle and which!="dark" and carry<SHY:
            if own.random()<.35:
                continue
            gentle = True
        if not gentle and which=="dark" and lane<ASIDE:
            continue
        pool = (QUIET if gentle else HUNTERS)[which]
        kind,variant,low,high,_ = own.choices(pool,[r[4] for r in pool])[0]
        tile = int(x//192),int(n//192)
        name = f"Upper{tile[0]}_{tile[1]}{chr(97+letters[tile])}"
        letters[tile] += 1
        many = own.randint(low,high); taken.append((x,n))
        if (x,n) in POCKETS:
            continue
        rows.append([name,x,n,kind,variant,many])
        kinds[(which,kind)] += rows[-1][5]
    rows.sort(key=lambda r:(int(r[1]//192),int(r[2]//192),r[0]))
    OUT.write_text("[\n"+",\n".join(json.dumps(r) for r in rows)+"\n]\n")
    print("dens",len(rows),"creatures",sum(r[5] for r in rows))
    for which in HUNTERS:
        print(which,{k[1]:v for k,v in kinds.items() if k[0]==which})


if __name__=="__main__":
    main()
