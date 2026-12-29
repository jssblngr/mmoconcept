"""The Upper Lakes, from the Notch to Longreach, in east/north metres. SPOILERS (docs/upper-lakes.md).

The land round Crosswind, Mudpool and the south of Longreach, and the way back down the
east of Keg Lake. The lakes themselves are frontier.py's and stay as they were drawn.

frontier.py asks here how far inside the open ground every place lies (signed), how high it
is (hills) and what country covers it (country). landscape.py asks for the ponds, build_world.py
for the roads and wilds.py for what no tree may stand on. What stands there is
upper_places.py's, and who lives there upper_dens.json's.

Arrays here are frontier.py's: a value every eight metres, south at row zero.
"""
import math

import numpy as np

if __package__:
    from .deep import ease, to_line
else:
    from deep import ease, to_line

BOX = (3400,6144,7504,10752)          # west, south, east, north of all of it
# The open country, lakes and all. Its edge wanders, and past it all is rock and tangle.
ZONE = [(4640,7690),(4330,7710),(4050,7760),(3810,7920),(3650,8200),(3580,8600),(3640,9000),(3790,9350),(4050,9600),
        (4400,9750),(4750,9860),(5000,10050),(5060,10290),(5130,10520),(5400,10580),(5700,10520),(6000,10560),(6250,10400),
        (6440,10240),(6500,10080),(6720,10040),(6830,10170),(7000,10250),(7150,10200),(7250,10050),(7100,9700),
        (6950,9350),(6850,8950),(6750,8600),(6400,8420),(6130,8380),(5960,8150),(6010,7920),(6250,7800),(6600,7650),
        (6720,7300),(6700,6900),(6560,6600),(6300,6390),(6130,6340),(6060,6480),(6000,6760),(5900,6980),(5760,7380),
        (5668,7560),(5610,7625),(5555,7700),(5400,7860),(5000,7850),(4900,7770),(4760,7710)]

# The Long Carry, the one road in. The gap in the ridge is the Notch.
CARRY = [(4230,7180),(4420,7330),(4620,7420),(4690,7545),(4610,7700),(4520,7880),(4565,8070),(4490,8260),(4470,8470),
         (4550,8660),(4690,8850),(4880,8965),(5080,8990),(5280,8960),(5430,9050),(5405,9260),(5470,9430),(5620,9575),
         (5800,9640),(5960,9615),(6110,9640)]
NOTCH = CARRY[1:6]                     # how far it is a gap
# Over the bridge and home down the other side, under the Blackspruce.
DARK_SHORE = [(6110,9640),(6190,9572),(6250,9535),(6365,9535),(6425,9450),(6440,9280),(6460,9080),(6390,8860),(6210,8720),
              (5960,8680),(5700,8735),(5540,8770),(5445,8800),(5405,8620),(5375,8420),(5330,8250),(5440,8105),(5600,7990),
              (5715,7850),(5745,7700),(5800,7590),(5960,7605),(6200,7580),(6390,7400),(6435,7150),(6420,6950),(6290,6740),
              (6120,6560),(5985,6330)]
# Over the Jam, the one short cut between them.
JAM_WAY = [(5280,8960),(5305,8880),(5318,8800),(5445,8800)]
SAY_WAY = [(6110,9640),(6160,9720),(6225,9850),(6250,9990)]
BENCH_WAY = [(6250,9990),(6085,10105),(5950,10262),(5760,10262),(5560,10282)]
PARDON_WAY = [(6425,9450),(6560,9530),(6740,9640),(6850,9790),(6862,9880)]
KETTLES_WAY = [(6110,9640),(6010,9690),(5890,9755)]
# Up over the Bald Downs and round by Lodge Flats.
DOWNS_WAY = [(4490,8260),(4200,8330),(3960,8480),(3790,8650),(3850,8860),(4000,9110),(4250,9350),(4520,9470),(4800,9430),
             (5060,9390),(5280,9300),(5405,9260)]
ROADS = {"LongCarry":(CARRY,3.2)}
TRAILS = {"DarkShore":(DARK_SHORE,2.0),"JamWay":(JAM_WAY,2.0),"SayWay":(SAY_WAY,1.9),"BenchWay":(BENCH_WAY,1.8),
          "PardonWay":(PARDON_WAY,1.8),"KettlesWay":(KETTLES_WAY,1.9),"DownsWay":(DOWNS_WAY,1.9)}
# north, from, to, width, style (frontier.py CROSSINGS)
CROSSINGS = {"RefugeBridge":(9535,6262,6350,4.4,"bridge"),"TheJam":(8800,5330,5426,7.0,"jam")}

REFUGE = (6110,9640)
# Three round hills: x, n, how far up, how wide.
ROUNDS = [(3905,8655,24.,88),(4120,8890,19.,78),(4075,8560,15.,66)]
ARGUMENT = (4640,8330)
FLATS = (5120,9240,250,150)            # Lodge Flats: x, n, half width, half depth
# Beaver ponds there: x, n, radius. Each a cluster of rounds.
PONDS = [(5060,9225,27),(5095,9240,30),(5128,9222,24),(5178,9262,28),(5210,9248,24),(5012,9180,17),(5250,9200,15),(5140,9308,15)]
# The islands: one may land on every one of them. x, n, radius.
ISLETS = [(6640,10110,96),(5960,9190,60),(4990,8270,62),(5800,7060,96),(5560,7230,64)]
# Tiles of nothing but water, so that a canoe can cross the middle of every lake, and one that
# Longreach's mist takes instead (game/canoe/glide.gd UNBUILT).
OVER_WATER = [(28,36),(31,36),(31,37),(27,40),(26,44),(33,53),(32,54),(33,54)]
IN_THE_MIST = [(27,55)]
# From the old lake path along the north of Keg Lake to its outlet, where one looks up the way
# to Crosswind and can go no further without a canoe. No feet have worn it.
UNWORN = [(5190,7400),(5330,7466),(5470,7530),(5570,7562),(5602,7524),(5598,7575),(5596,7612),(5550,7638),(5512,7668)]
# Kept open whatever the edge does: x, n, radius.
CLEARINGS = [(4690,7545,52),(4640,8330,60),(4560,8650,40),(6110,9640,130),(5870,9780,62),(6262,9990,40),(6862,9885,44),
             (5560,10288,40),(6050,8690,46),(6400,9500,48),(5300,8930,40),(5455,8790,34)]
# No tree at all: x, n, half width, half depth, how many of these reach towards the camera.
OPEN = [(4690,7548,17,13),(4640,8330,20,15),(4560,8640,13,11),(6110,9640,66,56),(6040,9600,30,24),(6180,9605,30,22),
        (5870,9780,24,20),(6262,9987,17,17),(6862,9883,17,17),(6872,9864,15,16),(5918,9192,15,8),(5560,10290,12,11),(6050,8690,23,18),(6405,9500,17,34),
        (5310,8820,16,30),(5440,8800,16,22),(5085,9180,90,20),
        # Where the great herd comes down to the lake over the road (game/data/herds.json): it is there to be seen.
        (4330,8496,50,17),(4410,8489,48,21),(4488,8478,46,26),(4566,8469,46,22),(4640,8459,44,24)]


_wound = {}
def wound(points):
    """The line as it runs: straight over the bridges."""
    import frontier
    key = tuple(points)
    if key not in _wound:
        _wound[key] = frontier.laid(points,700+int(points[1][0]+points[1][1])%90,1.5)
    return _wound[key]


def lines():
    """Every way here: name, points, half width."""
    return [(k,wound(line),r) for k,(line,r) in {**ROADS,**TRAILS}.items()]


_kept = {}
def _shape():
    """(how far inside the open ground, how far inside the zone), over frontier.py's grid."""
    if _kept:
        return _kept["open"],_kept["zone"]
    import frontier
    from scipy.ndimage import distance_transform_edt, label, map_coordinates
    x,n = frontier.grid()
    line = frontier.raster(ZONE)
    j,i = np.mgrid[0:frontier.ROWS,0:frontier.COLS]
    # Not by Keg Lake and the old shore, where it meets what there was.
    bend = [((frontier.fbm(x,n,420,1030+k,2)-.5)*210+(frontier.fbm(x,n,130,1032+k,2)-.5)*80)/8 for k in (0,1)]
    inside = map_coordinates(line.astype(float),[j+bend[0],i+bend[1]],order=1,mode="nearest")>.5
    zone = np.where(inside,distance_transform_edt(inside),-distance_transform_edt(~inside))*8.
    box = (slice(BOX[1]//8,BOX[3]//8),slice(BOX[0]//8,BOX[2]//8))
    bx,bn = x[box],n[box]
    # Outcrops and tangles inside it, well away from every way.
    ways = np.full(bx.shape,1e9)
    for _,points,_ in lines():
        ways = np.minimum(ways,to_line(bx,bn,points))
    for a,b,r in CLEARINGS:
        ways = np.minimum(ways,np.maximum(np.hypot(bx-a,bn-b)-r+30,0))
    f = country_of(bx,bn)
    # Few on the Downs and in the wet, and none between a way and the lake it looks out on.
    lake = np.zeros(x.shape,bool)
    for points in frontier.LAKES.values():
        lake |= frontier.raster(points)
    lake = distance_transform_edt(~lake)[box]*8
    thick = .585-.03*f["spruce"]+.13*f["heath"]+.12*f["marsh"]+.2*(1-ease(110,210,lake))
    crag = (frontier.fbm(bx,bn,125,1041,3)-thick)*300
    crag = np.minimum(crag,(ways-34)*.6)
    open_ = np.minimum(zone[box],-crag)
    for points,half in [(wound(CARRY),30),(wound(DARK_SHORE),24)]+[(p,20) for _,p,_ in lines()]:
        open_ = np.maximum(open_,half-to_line(bx,bn,points))
    notch = [p for p in wound(CARRY) if 7300<p[1]<7800]
    open_ = np.maximum(open_,46-to_line(bx,bn,notch))
    open_ = np.maximum(open_,30-to_line(bx,bn,UNWORN))
    for a,b,r in CLEARINGS:
        open_ = np.maximum(open_,r-np.hypot(bx-a,bn-b))
    # No pocket in the rock that nobody can get into.
    pieces,_ = label(open_>0)
    sizes = np.bincount(pieces.ravel()); sizes[0] = 0
    open_ = np.where((open_>0)&(pieces!=sizes.argmax()),-8.,open_)
    for a,b,r in ISLETS:
        open_ = np.maximum(open_,r-np.hypot(bx-a,bn-b))
    whole = np.full(x.shape,-400.)
    whole[box] = open_
    far = np.full(x.shape,-400.)
    far[box] = np.maximum(zone[box],np.minimum(open_,40))
    # What was open country before stays as it was, but for a strip along the join.
    old = frontier.before_the_lakes()
    _kept.update(open=whole,zone=far,new=1-ease(-24,56,old),past=1-ease(-80,-8,old))
    return whole,far


def signed(before):
    """frontier.walkable(): the open ground there was, and this."""
    open_,zone = _shape()
    return np.where((zone>0)&(before<0),open_,np.maximum(before,open_))


def country_of(x,n):
    """What the Upper Lakes are like, whoever asks: the names are frontier.country()'s."""
    import frontier
    fbm,hill = frontier.fbm,frontier.hill
    warp = (fbm(x,n,300,1011)-.5)*260
    wx,wn = x+warp,n+(fbm(x,n,300,1012)-.5)*260
    downs = ease(4500,4330,wx)*ease(7980,8160,wn)*(1-ease(9250,9480,wn))
    # Birch and oak on the way up along Crosswind, spruce among it the further north.
    broad = .92*(1-downs)*ease(5150,4950,wx)*(1-ease(8750,9150,wn))
    spruce = np.maximum(ease(9000,9350,wn)*ease(4250,4500,wx),ease(5080,5230,wx))*.97
    spruce = np.maximum(spruce,.55*hill(wx,wn,4560,7960,150,170))
    copse = ease(.70,.78,fbm(x,n,150,1015))*downs
    spruce = np.maximum(spruce,.7*copse)
    a,b,w,h = FLATS
    marsh = 1-ease(.72,1.12,np.hypot((x+warp*.2-a)/w,(n-b)/h))
    # The hollow behind the south-eastern shore of Mudpool is wet as well.
    marsh = np.maximum(marsh,.8*(1-ease(.6,1.1,np.hypot((wx-6250)/150,(wn-8890)/90))))
    # Round the houses the trees went into the houses.
    home = 1-ease(105,185,np.hypot(x-REFUGE[0],(n-REFUGE[1])*1.15))
    bench = 1-ease(28,75,np.hypot(x-5560,n-10300))
    island = 1-ease(60,110,np.hypot(x-ISLETS[0][0],n-ISLETS[0][1]))
    broad = np.maximum(broad,.5*island)
    keep = (1-marsh)*(1-home)*(1-bench)
    glade = ease(.60,.70,fbm(x,n,130,47))
    # The Dark Shore has hardly any: the light is all on the other side.
    dark = ease(5200,5350,x)*(1-ease(9380,9500,n))
    dark = np.maximum(dark,ease(6370,6440,x))
    return {"glade":glade*(1-.8*dark),"broad":np.clip(broad*keep*(1-.85*glade),0,1),
            "spruce":np.clip(spruce*keep*(1-.8*glade*(1-.8*dark)),0,1),"marsh":np.clip(marsh,0,1),
            "heath":np.clip(downs*(1-copse)*(1-marsh),0,1),"felled":np.clip(.45*home*ease(70,110,np.hypot(x-REFUGE[0],n-REFUGE[1])),0,1),
            "dark":dark}


def country(f):
    """frontier.country(): the same with the Upper Lakes in it."""
    import frontier
    x,n = frontier.grid()
    _,zone = _shape()
    box = (slice(BOX[1]//8,BOX[3]//8),slice(BOX[0]//8,BOX[2]//8))
    mine = country_of(x[box],n[box])
    t = ease(-70,40,zone[box])*_kept["new"][box]
    for k in f:
        f[k][box] = f[k][box]*(1-t)+mine[k]*t
    return f


def ponds(blob):
    """What the beavers made of Lodge Flats, for frontier.pools()."""
    for k,(x,n,r) in enumerate(PONDS):
        for a in range(7):
            turn = a*math.tau/7+k
            blob(x+r*.62*math.cos(turn),n+r*.5*math.sin(turn),r*(.42+.12*math.sin(turn*3+k)))
        blob(x,n,r*.62)


def hills(out,distance=None):
    """frontier.hills(): the lie of the land, and nothing tall between any of it and the camera."""
    import frontier
    from scipy.ndimage import gaussian_filter
    fbm,hill = frontier.fbm,frontier.hill
    gx,gn = frontier.grid()
    open_,zone = _shape()
    box = (slice(BOX[1]//8,BOX[3]//8),slice(BOX[0]//8,BOX[2]//8))
    x,n,zone,open_,was = gx[box],gn[box],zone[box],open_[box],out[box]
    f = country_of(x,n)
    floor = 10.+13*(fbm(x,n,460,1021)-.5)+6*(fbm(x,n,170,1022)-.5)
    # The Downs lie high, and on them stand the Rounds.
    downs = ease(4620,4300,x)*ease(7950,8250,n)*(1-ease(9250,9600,n))
    floor = floor+downs*(9+7*(fbm(x,n,240,1023)-.5))
    for a,b,high,wide in ROUNDS:
        far = np.hypot(x-a,n-b)
        floor = np.maximum(floor,floor+(17+high-floor)*(1-ease(wide*.12,wide*1.25,far)))
    # The road climbs to the Notch, and from there one sees the first of the lakes.
    floor = floor+15*hill(x,n,4690,7545,150,135)
    # A ledge for the Argument.
    floor = floor+7*hill(x,n,4610,8330,75,85)
    # The woods north of Mudpool roll and climb.
    floor = floor+(7+11*(fbm(x,n,260,1024)-.4))*ease(9500,9750,n)*ease(5900,5500,x)
    # The other side rises under the Blackspruce.
    floor = floor+(9+12*(fbm(x,n,210,1025)-.4))*f["dark"]*ease(20,140,to_line(x,n,wound(DARK_SHORE)))
    floor = floor-(floor-2.6-1.2*(fbm(x,n,60,1026)-.5))*.93*f["marsh"]
    for a,b,level,r0,r1 in [(*REFUGE,6.5,88,190),(6050,8690,7.,24,70),(5870,9780,9.,20,60),(5560,10288,7.,14,50)]:
        t = ease(r0,r1,np.hypot(x-a,n-b))
        floor = level+(floor-level)*t
    # Rock inside it stands out of it a little.
    shut = np.maximum(-open_,0)
    floor = floor+np.minimum(shut*.3,6)*(zone>20)*(.6+.8*fbm(x,n,60,1027))
    new = _kept["new"][box]
    t = ease(-120,-4,np.maximum(zone,np.minimum(open_,0)))*new
    land = was+(floor-was)*t
    # As deep.hills(): the camera stands to the south and south-east and looks down at 34 degrees.
    walk = open_>-2
    cap = np.full(x.shape,1e3)
    for turn in (0,22,45):
        for d in range(8,136,8):
            e,m = round(d*math.sin(math.radians(turn))/8),round(d*math.cos(math.radians(turn))/8)
            high = np.where(walk,land+1.5+.46*d,1e3)
            moved = np.full(x.shape,1e3)
            moved[:x.shape[0]-m,e:] = high[m:,:x.shape[1]-e]
            cap = np.minimum(cap,moved)
    near = (zone>-150)&(new>.5)
    # Not where one could walk before: it was seen to there.
    land = np.where(near & ~walk,land-np.maximum(land-np.maximum(cap,3.),0)*_kept["past"][box],land)
    land = np.where(near,gaussian_filter(land,.8),land)
    out = out.copy()
    out[box] = land
    return out


def roads():
    """What is trodden to bare earth, for build_world.py ALL_ROADS."""
    return [(points,r) for _,points,r in lines()]


def round_paths():
    """The three paths worn about the Rounds: closed lines."""
    return [[(a+wide*.62*math.cos(k*math.tau/28),b+wide*.62*math.sin(k*math.tau/28)) for k in range(29)] for a,b,_,wide in ROUNDS]


# ---------------------------------------------------------------- what grows

# Birch and rowan on the way up, with a dark spruce here and there: the bright side of the lakes.
BRIGHT = [("trees/birch_a",2.2),("trees/birch_b",2.6),("trees/birch_c",2.4),("trees/oak_a",.7),("trees/spruce_a",.5),("trees/spruce_c",.5),("trees/sapling_a",1.2),("trees/snag_a",.15)]
# North of Mudpool the hemlocks stand so close that nothing grows under them.
TALL = [("trees/spruce_tall_a",3.4),("trees/spruce_tall_b",3.4),("trees/pine_tall_a",1.2),("trees/pine_tall_b",1.),("trees/spruce_b",.6),("trees/birch_c",.35),("trees/snag_b",.3)]
DARK = [("trees/spruce_tall_a",4),("trees/spruce_tall_b",4),("trees/pine_tall_b",.8),("trees/snag_a",.8),("trees/snag_b",1.2),("trees/spruce_b",.3)]
DROWNED = [("trees/snag_a",4),("trees/snag_b",4),("deep/pole_a",2),("deep/pole_b",2),("deep/pole_d",1.4),("wood/stump_tall",1.2)]


def of_mine(x,n):
    """Whether a place is this file's to plant."""
    import frontier
    return frontier.sample(_shape()[1],x,n)>-60 and frontier.sample(_kept["new"],x,n)>.5


def drowned(x,n):
    """In or by the beavers' water."""
    return np.hypot((np.asarray(x)-FLATS[0])/FLATS[2],(np.asarray(n)-FLATS[1])/FLATS[3])<1


def trees(x,n,table):
    """What stands at one place, given what would have."""
    if not of_mine(x,n):
        return table
    if drowned(x,n):
        return DROWNED
    f = country_of(np.array(float(x)),np.array(float(n)))
    if f["dark"]>.5:
        return DARK
    if f["heath"]>.4 or f["marsh"]>.4:
        return table
    return TALL if f["spruce"]>f["broad"] else BRIGHT


def growing(x,n,chance):
    """How likely a tree is, given how likely it was."""
    return np.where(drowned(x,n),np.maximum(chance,.16),chance)


def shapes():
    """What stays clear of trees round each place: (x, n, half width, half depth)."""
    out = []
    for x,n,w,h in OPEN:
        out.append((x,n,w,h))
        out.append((x+w*.45,n-h*.95,w*.62,h*.55))           # and a gap toward the camera
    return out


def mine(gx,gy):
    """Whether a tile is one of these: any that holds or looks out on the new land."""
    import frontier
    _shape()
    if (gx,gy) in OVER_WATER:
        return True
    k = frontier.TILE//8
    s = (slice(max(gy*k-7,0),(gy+1)*k+7),slice(max(gx*k-7,0),(gx+1)*k+7))
    return bool(((_kept["open"][s]>0)&(_kept["new"][s]>.02)).any())


def inside(x,n):
    """Metres inside the open country here, below nought outside it."""
    import frontier
    return frontier.sample(_shape()[1],x,n)
