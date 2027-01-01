#!/usr/bin/env python3
"""How far can a traveller go? Run by travel_map.sh, which says what it needs.

routes: floods the land in half-metre steps from the arrival point, by the
rule in motion.gd clear_spot, and finds the shortest ways to a few places and
from town to town.
record: keeps what the painted maps need (painted_maps.py), once the game has run
those ways: walk.json, walk.png and walk_far.png.
draw: lays that over the overhead pictures the game took.
"""
import json
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from numba import njit
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

import deep

ROOT = Path(__file__).resolve().parents[2]
INDEX = json.loads((ROOT/"game/world/baked/index.json").read_text())
OUT = ROOT/"docs/art"
WORK = Path(sys.argv[2])
TILES = json.loads((WORK/"tiles.json").read_text())
STEP, TILE, DEEP = .5, 192, 64
WATER, CLIFF, DECK, NONE = 4, 5, 6, 255
WAYS = {w["name"]:w for w in INDEX["ways"]}
SEAMS = {s["name"]:s for s in INDEX["seams"]}
# What opens as a traveller learns: concealed ways, then the shared lagoon.
TAUGHT = [w for w in WAYS if "site" not in WAYS[w]]
SHARED = [w for w in WAYS if "site" in WAYS[w]]


class Sheet:
    """One stretch of tiles as half-metre cells. Row 0 is the south edge."""

    def __init__(self, wanted):
        keys = [tuple(map(int,k)) for k in TILES["tiles"]]
        mine = [(i,k) for i,k in enumerate(keys) if wanted(k)]
        x0,y0 = min(k[0] for _,k in mine),min(k[1] for _,k in mine)
        x1,y1 = max(k[0] for _,k in mine)+1,max(k[1] for _,k in mine)+1
        ground = np.memmap(WORK/"kinds.bin",np.uint8,"r").reshape(-1,TILE,TILE)
        self.kinds = np.full(((y1-y0)*TILE,(x1-x0)*TILE),NONE,np.uint8)
        for i,(x,y) in mine:
            self.kinds[(y-y0)*TILE:(y-y0+1)*TILE,(x-x0)*TILE:(x-x0+1)*TILE] = ground[i][::-1]
        self.east,self.north = x0*TILE,y0*TILE
        self.open = np.repeat(np.repeat(~np.isin(self.kinds,(WATER,CLIFF,NONE)),2,0),2,1)
        for x,n,r in np.fromfile(WORK/"circles.bin",np.float32).reshape(-1,3).astype(float):
            self.stamp(self.open,(x,n),(x,n),r,False)
        for a,b,c,d,r in np.fromfile(WORK/"runs.bin",np.float32).reshape(-1,5).astype(float):
            self.stamp(self.open,(a,b),(c,d),r,False)

    def cell(self, p):
        return int((p[1]-self.north)/STEP),int((p[0]-self.east)/STEP)

    def stamp(self, cells, a, b, r, value):
        """Everything within r of the line from a to b."""
        h,w = cells.shape
        i0,i1 = max(int((min(a[0],b[0])-r-self.east)/STEP)-1,0),min(int((max(a[0],b[0])+r-self.east)/STEP)+2,w)
        j0,j1 = max(int((min(a[1],b[1])-r-self.north)/STEP)-1,0),min(int((max(a[1],b[1])+r-self.north)/STEP)+2,h)
        if i0>=i1 or j0>=j1:
            return
        x = self.east+(np.arange(i0,i1)+.5)*STEP-a[0]
        n = (self.north+(np.arange(j0,j1)+.5)*STEP-a[1])[:,None]
        dx,dn = b[0]-a[0],b[1]-a[1]
        length = dx*dx+dn*dn
        t = np.clip((x*dx+n*dn)/length,0,1) if length else 0
        cells[j0:j1,i0:i1][np.hypot(x-t*dx,n-t*dn)<r-.001] = value


def fogged(easts, norths):
    """Whether each place lies past Fort Rostock's east gate. Those woods stay in the fog on
    purpose (docs/world-map.md): no gold, no ways, no picture. Their outline is deep.py's own."""
    past = deep.past_gate()
    return past[np.clip((norths/8).astype(int),0,past.shape[0]-1)][:,np.clip((easts/8).astype(int),0,past.shape[1]-1)]


def middles(low, count, step):
    return low+(np.arange(count)+.5)*step


def reach(land, hive, ways, toll):
    """What can be walked to on the surface and below, with these ways open."""
    up,down = land.open.copy(),hive.open.copy()
    up &= ~fogged(middles(land.east,up.shape[1],STEP),middles(land.north,up.shape[0],STEP))
    for w in (WAYS[name] for name in ways):
        below = w["tile"][0]>=DEEP
        (hive if below else land).stamp(down if below else up,w["a"],w["b"],w["r"],True)
    if not toll:
        for g in INDEX["gates"]:
            # Two cells, just short of the bar. Every gate so far faces east.
            assert g["along"]==[1.0,0.0]
            j0,i = land.cell((g["at"][0],g["at"][1]-g["half"]))
            j1,_ = land.cell((g["at"][0],g["at"][1]+g["half"]))
            up[j0:j1+1,i-1:i+1] = False
    marks = {land:ndimage.label(up)[0],hive:ndimage.label(down)[0]}

    def patch(seam):
        p = [seam["at"][k]-1.5*seam["in"][k] for k in (0,1)]
        sheet = hive if p[0]>=DEEP*TILE else land
        return sheet,marks[sheet][sheet.cell(p)]
    seen = {(land,marks[land][land.cell(TILES["start"])])}
    while True:
        more = {patch(SEAMS[s["to"]]) for s in SEAMS.values() if patch(s) in seen}-seen
        if not more:
            break
        seen |= more
    return [np.isin(marks[s],[m for sheet,m in seen if sheet is s and m]) for s in (land,hive)]


MOVES = np.array([(1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1),
                  (2,1),(2,-1),(-2,1),(-2,-1),(1,2),(1,-2),(-1,2),(-1,-2)])
COST = np.array([10]*4+[14]*4+[22]*8)
SAVES = 300                 # metres the toll has to save between two towns to be worth naming


@njit(cache=False,nogil=True)
def spread(cells, sj, si, moves, cost):
    """Shortest way from one cell to every other. Distances in twentieths of a metre."""
    h,w = cells.shape
    far = np.full((h,w),2**31-1,np.int32)
    came = np.zeros((h,w),np.int8)
    ring = 23
    queue = np.zeros((ring,1<<20),np.int64)
    count = np.zeros(ring,np.int64)
    far[sj,si] = 0
    queue[0,0] = sj*w+si
    count[0] = 1
    d = idle = 0
    while idle<ring:
        b = d%ring
        idle = idle+1 if count[b]==0 else 0
        q = 0
        while q<count[b]:
            j,i = divmod(queue[b,q],w)
            q += 1
            if far[j,i]!=d:
                continue
            for m in range(16):
                dj,di = moves[m]
                a,c = j+dj,i+di
                if a<0 or c<0 or a>=h or c>=w or not cells[a,c] or d+cost[m]>=far[a,c]:
                    continue
                # Never across a blocked corner.
                if 4<=m<8 and not (cells[a,i] and cells[j,c]):
                    continue
                if abs(dj)==2 and not (cells[j+dj//2,i] and cells[j+dj//2,c]):
                    continue
                if abs(di)==2 and not (cells[j,i+di//2] and cells[a,i+di//2]):
                    continue
                far[a,c] = d+cost[m]
                came[a,c] = m
                t = (d+cost[m])%ring
                if count[t]>=queue.shape[1]:
                    raise ValueError("too wide a front")
                queue[t,count[t]] = a*w+c
                count[t] += 1
        count[b] = 0
        d += 1
    return far,came


def routes():
    land,hive = Sheet(lambda k: k[0]<DEEP),Sheet(lambda k: k[0]>=DEEP)
    found = {}
    for name,ways,toll in [("first",[],False),("paid",[],True),("taught",TAUGHT,True),("all",TAUGHT+SHARED,True)]:
        found[name],found[name+"_hive"] = reach(land,hive,ways,toll)
        j,i = np.nonzero(found[name][::8,::8])
        if deep.depth(land.east+i*8*STEP,land.north+j*8*STEP).any():
            raise SystemExit("The woods past Fort Rostock would be on the map. See deep.py past_gate.")
        print(f"{name:7s}{found[name].sum()*STEP*STEP/1e6:7.2f} km2 above ground",flush=True)
    fonts = {f["name"]:f["at"] for f in INDEX["fonts"]}
    ends = {"Cedarhearth":fonts["CedarhearthSpring"],"Tamarak":fonts["TamarakSpring"],"Fort Rostock":fonts["RostockWell"],"Sinners Refuge":fonts["SinnersRefugeFont"]}
    start = land.cell(TILES["start"])
    out = {}

    def trace(name, far, came, start, goal, toll):
        points = [goal]
        while points[-1]!=start:
            dj,di = MOVES[came[points[-1]]]
            points.append((points[-1][0]-int(dj),points[-1][1]-int(di)))
        out[name] = {"toll":toll,"metres":int(far[goal])/20,"points":[[land.east+(i+.5)*STEP,land.north+(j+.5)*STEP] for j,i in points[::-1]]}
    towns = {}
    for name,toll in (("first",False),("paid",True)):
        far,came = spread(found[name],*start,MOVES,COST)
        reached = np.where(found[name]&(far<2**31-1),far,-1)
        if not toll:
            ends["farthest"] = None
        for place,p in ends.items():
            if p is None:
                goal = tuple(map(int,np.unravel_index(reached.argmax(),far.shape)))
                ends[place] = [land.east+(goal[1]+.5)*STEP,land.north+(goal[0]+.5)*STEP]
            else:
                j,i = land.cell(p)
                near = far[j-8:j+9,i-8:i+9]
                a,b = np.unravel_index(near.argmin(),near.shape)
                goal = (j-8+int(a),i-8+int(b))
                if place!="farthest":
                    towns[place,toll] = goal
            trace(place+(" by the toll" if toll else ""),far,came,start,goal,toll)
    # How far everything is from Pebblewick by the shortest way, toll or not, every two metres.
    np.save(WORK/"far.npy",np.where(reached<0,np.nan,reached/20)[::4,::4].astype(np.float32))
    del far,came,reached

    def between(job):
        """From one town to each that comes after it, there and back."""
        k,toll = job
        names = [n for n in ends if n!="farthest"]
        far,came = spread(found["paid" if toll else "first"],*towns[names[k],toll],MOVES,COST)
        for other in names[k+1:]:
            name = names[k]+" > "+other+(" by the toll" if toll else "")
            trace(name,far,came,towns[names[k],toll],towns[other,toll],toll)
            out[name+" and back"] = {**out[name],"points":out[name]["points"][::-1]}
    # Each holds the whole land twice over, more than a gigabyte: three at a time.
    with ThreadPoolExecutor(3) as pool:
        list(pool.map(between,[(k,toll) for k in range(len(towns)//2-1) for toll in (False,True)]))
    for name in [n for n in out if " > " in n and "by the toll" in n]:
        if out[name]["metres"]>out[name.replace(" by the toll","")]["metres"]-SAVES:
            del out[name]
    (WORK/"routes.json").write_text(json.dumps(out))
    np.savez(WORK/"reach.npz",**found,kinds=land.kinds,at=[land.east,land.north],hive_at=[hive.east,hive.north])


# ------------------------------------------------------------ the picture

WEST, EAST, SOUTH, NORTH = 160, 7520, 760, 10752       # as FRAME in travel_map.gd
METRES = 2                                            # to the pixel
W, H = (EAST-WEST)//METRES, (NORTH-SOUTH)//METRES
SIDE = 1000
GOLD, BLUE, PINK, WHITE, ORANGE, PURPLE = (255,214,92),(120,235,255),(255,140,215),(255,255,255),(255,150,70),(214,150,255)
INK, PAPER = (16,18,24),(255,246,220)


def font(size, face="Sans-Bold"):
    return ImageFont.truetype(f"DejaVu{face}.ttf",size)


def frame(a, per, data):
    """Averages cells or ground pixels down to the picture's own, as far as it reaches."""
    east,north = data["at"]
    a = a[:,:int(EAST-east)//METRES*per]
    a = a.reshape(a.shape[0]//per,per,a.shape[1]//per,per).mean((1,3))[::-1]
    out = np.zeros((H,W))
    x,y = int(east-WEST)//METRES,H-int(north-SOUTH)//METRES-a.shape[0]
    out[y:y+a.shape[0],x:x+a.shape[1]] = a
    return out


def filled(m, most):
    marks,n = ndimage.label(ndimage.binary_fill_holes(m)&~m)
    return m|np.isin(marks,1+np.flatnonzero(ndimage.sum(marks>0,marks,range(1,n+1))<most))


def area(cells, data):
    """Closed over trunks, houses and fences: the edge is the real limit."""
    m = np.pad(frame(cells,4,data)>.3,12)
    m = ndimage.binary_closing(m,iterations=5)[12:-12,12:-12]
    return filled(m,150)


def timed():
    walked = json.loads((WORK/"walked.json").read_text())
    lost = [k for k,v in walked.items() if not v["arrived"]]
    if lost:
        raise SystemExit("The game could not walk to "+", ".join(lost))
    return walked


def record():
    """For the painted maps (painted_maps.py): the same land, ways and minutes."""
    data,walked = np.load(WORK/"reach.npz"),timed()
    ways = json.loads((WORK/"routes.json").read_text())
    Image.fromarray(np.uint8(area(data["first"],data))*255).resize((W//2,H//2)).convert("1").save(ROOT/"tools/penobay/walk.png",optimize=True)
    # Metres from Pebblewick, eight to the pixel. Where nobody can walk it holds the nearest
    # place where they can, so that no line bends at a trunk or a wall. walk.png says where that is.
    far = frame(np.nan_to_num(np.load(WORK/"far.npy"),nan=-1),1,data)
    far = far[tuple(ndimage.distance_transform_edt(far<=0,return_distances=False,return_indices=True))]
    far = ndimage.gaussian_filter(far,1.5)[:H//4*4,:W//4*4].reshape(H//4,4,W//4,4).mean((1,3))
    Image.fromarray(np.round(far).astype(np.uint16)).save(ROOT/"tools/penobay/walk_far.png",optimize=True)
    alone = [k for k in ways if " > " not in k]
    mean = lambda k:round((walked[k]["minutes"]+walked[k+" and back"]["minutes"])/2,2)
    (ROOT/"tools/penobay/walk.json").write_text(json.dumps({"version":TILES["version"],"frame":[WEST,SOUTH,EAST,NORTH],"km2":round(data["first"].sum()*STEP*STEP/1e6),
        "pace":round(sum(ways[k]["metres"] for k in alone)/sum(walked[k]["minutes"] for k in alone),1),
        "towns":{k:mean(k) for k in sorted(ways) if " > " in k and not k.endswith("and back")},
        "ways":{k:{"minutes":round(walked[k]["minutes"],1),"points":[[round(a) for a in p] for p in ways[k]["points"][::12]+ways[k]["points"][-1:]]} for k in alone}}))


def draw():
    data,walked = np.load(WORK/"reach.npz"),timed()
    built = frame(data["kinds"]!=NONE,2,data)>.5
    picture = Image.open(WORK/"far.png").convert("RGB").resize((W,H),Image.Resampling.BICUBIC)
    near = picture.copy()
    blocks = sorted(WORK.glob("block_*.png"))
    for f in blocks:
        x,y = map(int,f.stem.split("_")[1:])
        im = Image.open(f).convert("RGB")
        im = im.resize((im.width//METRES,im.height//METRES),Image.Resampling.LANCZOS)
        near.paste(im,((x*TILE-WEST)//METRES,(NORTH-y*TILE)//METRES-im.height))
    want = {(x//2,y//2) for x,y in TILES["tiles"] if x<DEEP and x//2*2*TILE<EAST}
    if len(blocks)!=len(want):
        raise SystemExit(f"{len(want)-len(blocks)} overhead pictures are missing. See the logs in {WORK}.")
    picture.paste(near,(0,0),Image.fromarray(built))
    rgb = np.asarray(picture).astype(float)

    # The same quiet water inside and outside the built tiles.
    macro = np.asarray(Image.open(ROOT/"game/world/macro_ground.png").convert("RGB")).astype(int)
    wet = np.abs(macro-(40,80,200)).sum(2)<30
    rows = ((wet.shape[0]*4-NORTH+(np.arange(H)+.5)*METRES)/4).astype(int)
    cols = ((WEST+(np.arange(W)+.5)*METRES)/4).astype(int)
    water = np.where(built,frame(np.isin(data["kinds"],(WATER,DECK)),2,data),wet[rows][:,cols])

    def lasting(m):
        marks,n = ndimage.label(m)
        return np.isin(marks,1+np.flatnonzero(ndimage.sum(m,marks,range(1,n+1))>60))

    first = area(data["first"],data)
    # Past the fort the picture shows bare mountains, as beyond the other cliffs, and nothing of the woods.
    fog = ndimage.distance_transform_edt(~fogged(middles(WEST,W,METRES),middles(SOUTH,H,METRES)[::-1]))
    bare = np.median(rgb[~built&(water<.5)&(fog>100)&(fog<300)],0)
    soft = ndimage.gaussian_filter(((fog<70)&~ndimage.binary_dilation(first,iterations=12)).astype(float),4)[...,None]
    rgb = rgb*(1-soft)+bare*soft
    taught = lasting(area(data["taught"]&~data["first"],data)&~first)
    shared = lasting(area(data["all"]&~data["taught"],data)&~first&~taught)
    size = round(data["first"].sum()*STEP*STEP/1e6)
    for secrets in (False,True):
        zones = [(first,GOLD,3)]+([(taught,BLUE,4),(shared,PINK,4)] if secrets else [])
        im = paint(rgb,water,zones)
        name = "travel-map-secrets.jpg" if secrets else "travel-map.jpg"
        annotate(im,data,walked,size,secrets).resize(((W+secrets*SIDE)*3//4,H*3//4),Image.Resampling.LANCZOS).save(OUT/name,quality=86)
        print("wrote",OUT/name)


def paint(rgb, water, zones):
    lit = ndimage.gaussian_filter(np.any([z for z,_,_ in zones],0).astype(float),1)[...,None]
    dim = (rgb*.45+(rgb@[.3,.59,.11])[...,None]*.55)*.42+(8,14,22)
    sea = ndimage.gaussian_filter(water,1)[...,None]
    dim = dim*(1-sea)+((22,52,72)+(dim-ndimage.gaussian_filter(dim,(25,25,0)))*.35)*sea
    out = dim*(1-lit)+np.clip(rgb*1.12+6,0,255)*lit
    for zone,colour,wide in zones:
        rim = ndimage.binary_dilation(zone,iterations=wide)&~ndimage.binary_erosion(zone)
        rim = ndimage.gaussian_filter(rim.astype(float),.7)[...,None]
        out = out*(1-rim)+np.array(colour)*rim
    return Image.fromarray(np.clip(out,0,255).astype(np.uint8))


def annotate(world, data, walked, size, secrets):
    side = SIDE if secrets else 0
    im = Image.new("RGB",(W+side,H),(12,16,24))
    im.paste(world,(side,0))
    d = ImageDraw.Draw(im)

    def at(e, n):
        return (e-WEST)/METRES+side,(NORTH-n)/METRES

    def text(p, words, size=28, colour=PAPER, anchor="mm", dx=0, dy=0, face="Sans-Bold"):
        x,y = at(*p)
        d.text((x+dx,y+dy),words,font=font(size,face),fill=colour,stroke_width=max(3,size//9),stroke_fill=INK,anchor=anchor)

    def dot(p, colour=WHITE, r=11):
        x,y = at(*p)
        d.ellipse((x-r-3,y-r-3,x+r+3,y+r+3),fill=INK)
        d.ellipse((x-r,y-r,x+r,y+r),fill=colour)

    def place(p, name, under, dx, dy, anchor):
        dot(p)
        text(p,name,42,anchor=anchor,dx=dx,dy=dy)
        for k,line in enumerate(under):
            text(p,line,27,(235,235,235),anchor,dx,dy+38+34*k,"Sans")

    def minutes(name):
        return f"{walked[name]['minutes']:.1f} min"
    ways = json.loads((WORK/"routes.json").read_text())
    for name,colour in (("Fort Rostock",WHITE),("Fort Rostock by the toll",ORANGE),("Tamarak",WHITE),("Cedarhearth",WHITE),("Sinners Refuge",WHITE)):
        line = [at(*p) for p in ways[name]["points"][::6]+ways[name]["points"][-1:]]
        d.line(line,fill=INK,width=9,joint="curve")
        d.line(line,fill=colour,width=5,joint="curve")
    fonts = {f["name"]:f["at"] for f in INDEX["fonts"]}
    place(fonts["PebblewickFont"],"Pebblewick",["you land here"],30,48,"lm")
    place(fonts["CedarhearthSpring"],"Cedarhearth",[minutes("Cedarhearth")],0,-88,"mm")
    place(fonts["TamarakSpring"],"Tamarak",[minutes("Tamarak")],-26,-20,"rm")
    place(fonts["RostockWell"],"Fort Rostock",[minutes("Fort Rostock by the toll")+" by the toll",minutes("Fort Rostock")+" without paying"],24,-40,"lm")
    place(fonts["SinnersRefugeFont"],"Sinners Refuge",[minutes("Sinners Refuge")],-26,-20,"rm")
    gate = INDEX["gates"][0]["at"]
    dot(gate,ORANGE)
    text(gate,"Chum's Toll",30,(255,190,130),dy=40)
    text((3180,5200),"Saint Jonn's Bridge",30,dy=-46)
    text((4640,6170),"Logging camp",anchor="rm",dx=-20)
    text((1620,4520),"North Farms")
    text((1640,3330),"South Farms")
    text((1066,4284),"Lighthouse",28,dy=-34)
    text((1440,6070),"Moonpool Basin",30,(200,232,255),dy=-74,face="Serif-Bold")
    text((5560,7050),"Keg Lake",32,(200,232,255),face="Serif-Bold")
    text((5350,6060),"Talon Bend",32,(200,232,255),face="Serif-Bold")
    text((5030,8250),"Crosswind",32,(200,232,255),face="Serif-Bold")
    text((5960,9040),"Mudpool",32,(200,232,255),face="Serif-Bold")
    text((6200,10330),"Longreach",36,(200,232,255),face="Serif-Bold")
    dot(SEAMS["MouthAbove"]["at"],PURPLE,9)
    text(SEAMS["MouthAbove"]["at"],"Redjaw Hive",28,(226,184,255),"lm",22)
    end = ways["farthest"]["points"][-1]
    toll = minutes("farthest by the toll")
    dot(end,GOLD,9)
    text(end,"farthest walk: "+minutes("farthest")+("" if toll==minutes("farthest") else f" ({toll} by the toll)"),27,(255,226,140),"rm",-18,44)
    if secrets:
        text((835,2038),"Ebbrock",28,(150,240,255),dy=46)
        dot(SEAMS["CrackAbove"]["at"],BLUE,9)
        text(SEAMS["CrackAbove"]["at"],"hidden crack",26,(150,240,255),"lm",22)
    legend(d,size,secrets)
    if secrets:
        floors(im,d,data)
    return im


def legend(d, size, secrets):
    d.text((76,66),"How far a traveller can go",font=font(54 if secrets else 44,"Serif-Bold"),fill=(255,240,205))
    d.text((76,128),f"Thrice Owed {TILES['version']}  ·  overhead view drawn by the game",font=font(24,"Sans"),fill=(210,210,210))
    items = [(GOLD,f"Bright, inside gold: open on day one, {size} km²"),(WHITE,"White line: routes walked, no toll"),
             (ORANGE,"Orange line: the short way, by Chum's Toll"),(PURPLE,"Purple: way down to the hive"),
             ((52,58,62),"Dark: water, cliff, or land not built yet")]
    if secrets:
        items[1:1] = [(BLUE,"Blue: needs Pathfinding"),(PINK,"Pink: only now and then")]
    for k,(colour,words) in enumerate(items):
        y = 196+k*50
        d.rounded_rectangle((78,y,118,y+26),6,fill=colour)
        d.text((138,y+13),words,font=font(27,"Sans"),fill=(240,240,240),anchor="lm")
    y = 246+len(items)*50
    for line in ((78,y,578,y),(78,y-12,78,y+12),(328,y-12,328,y+12),(578,y-12,578,y+12)):
        d.line(line,fill=WHITE,width=6)
    d.text((78,y+22),"1 km  ·  about 2½ minutes at a run",font=font(27,"Sans"),fill=(240,240,240))
    d.polygon([(660,y-46),(640,y),(680,y)],fill=GOLD)
    d.text((660,y+26),"N",font=font(44),fill=WHITE,anchor="mm")


def floors(im, d, data):
    x0,y0 = 76,2400
    d.text((x0,y0),"Underground: the Redjaw Hive",font=font(36,"Serif-Bold"),fill=(255,240,205))
    d.text((x0,y0+50),"All four floors open on day one. Old Cut needs Pathfinding.",font=font(26,"Sans"),fill=(200,200,200))
    left,low = data["hive_at"]
    for k,(name,gx,gy,wide) in enumerate([("Runs",64,20,2),("Gardens",67,20,2),("Warrens",70,20,2),("Brood",73,20,2),("Old Cut",67,18,1)]):
        i,j,n = int((gx*TILE-left)/STEP),int((gy*TILE-low)/STEP),int(wide*TILE/STEP)
        art = np.zeros((n,n,4),np.uint8)
        art[data["all_hive"][j:j+n,i:i+n][::-1]] = (*BLUE,255)
        art[data["first_hive"][j:j+n,i:i+n][::-1]] = (*PURPLE,255)
        art = Image.fromarray(art).resize((n*3//8,n*3//8),Image.Resampling.BOX)
        x,y = x0-20+k%3*290,y0+94+k//3*300
        im.paste(art,(x,y),art)
        d.text((x+art.width/2,y+art.height+(6 if wide==1 else -6)),name,font=font(25),fill=(240,225,255),anchor="mm",stroke_width=3,stroke_fill=INK)


if __name__=="__main__":
    {"routes":routes,"record":record,"draw":draw}[sys.argv[1]]()
