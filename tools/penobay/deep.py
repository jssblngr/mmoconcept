"""The deep Blackspruce, east of Fort Rostock, in east/north metres. SPOILERS.

One way in, through the hollow behind the fort's east gate. Then about 1.3 km of
forest that never runs straight, a belt of dead trees, and three rows of low
ridges with three passes, each of which ends at a curtain of threads.

What closes the ways between is always rock and tangle: ground painted as cliff,
with trees on it. frontier.py asks here how far inside the open ground every
place lies (signed) and how high it is (hills); wilds.py what grows there and
what never does; places.py's neighbour deep_places.py says what stands there.
game/deep.gd has the same depth() for what a traveller sees and hears.

Arrays here are frontier.py's: a value every eight metres, south at row zero.
"""
import math

import numpy as np

GATE = (5566.,4197.)          # just outside the fort's east gate
NECK = 5700                   # east of here the land is this file's. The meadow before it one gets to round the fort as well
# Where the forest may be. Outside it the old mountains stay.
ZONE = [(5590,4150),(5590,4250),(5690,4262),(5770,4330),(5820,4500),(5900,4760),(6020,4930),(6250,5020),(6600,5040),
        (6950,5010),(7250,5030),(7560,4990),(7560,3330),(7200,3300),(6900,3290),(6500,3310),(6200,3400),(6060,3540),
        (6010,3760),(5950,3920),(5840,4020),(5760,4095),(5690,4125)]

# Everybody comes this way.
MOUTH = [(5560,4197),(5604,4196),(5660,4184),(5740,4176),(5815,4190)]
# The broadest and the easiest to walk.
MIDDLE = [(5815,4190),(5900,4236),(5975,4195),(6010,4095),(6090,4040),(6180,4075),(6210,4170),(6290,4235),(6380,4200),
          (6420,4100),(6500,4040),(6600,4070),(6640,4160),(6730,4200),(6830,4150),(6900,4080),(7000,4100),(7090,4125)]
NORTH = [(5815,4190),(5850,4290),(5900,4380),(5990,4400),(6040,4500),(5990,4610),(6060,4700),(6170,4690),(6230,4590),
         (6340,4560),(6420,4640),(6410,4750),(6490,4840),(6600,4830),(6660,4730),(6770,4700),(6850,4780),(6930,4850),(7030,4830),(7090,4825)]
SOUTH = [(5815,4190),(5855,4105),(5930,4040),(5990,3950),(6015,3845),(6090,3770),(6190,3800),(6260,3725),(6230,3620),(6300,3520),
         (6420,3495),(6490,3590),(6580,3640),(6680,3590),(6700,3480),(6790,3420),(6900,3450),(6960,3540),(7040,3560),(7090,3540)]
# On between the ridges.
# Each turns north at its end, so that whoever comes to the curtain sees it.
PASS_MIDDLE = [(7090,4125),(7165,4140),(7245,4112),(7325,4122),(7376,4166),(7386,4225),(7384,4310)]
PASS_NORTH = [(7090,4825),(7140,4852),(7185,4805),(7240,4772),(7300,4800),(7342,4840),(7349,4890)]
CRACK = [(7349,4890),(7346,4912),(7352,4938)]      # what is left of it behind its curtain
PASS_SOUTH = [(7090,3540),(7130,3490),(7185,3428),(7250,3440),(7285,3515),(7320,3580),(7372,3562),(7424,3592),(7434,3650),(7430,3742)]
# From one to another, and some that lead nowhere.
ACROSS = [[(6040,4500),(6095,4390),(6200,4330),(6290,4235)],
          [(6090,4040),(6135,3920),(6190,3800)],
          [(6420,4640),(6450,4500),(6395,4350),(6380,4200)],
          [(6500,4040),(6475,3900),(6530,3760),(6580,3640)],
          [(6770,4700),(6805,4550),(6755,4390),(6730,4200)],
          [(6830,4150),(6795,4000),(6860,3850),(6815,3640),(6790,3420)],
          [(6010,4095),(5930,4040)]]
ASTRAY = [[(6170,4690),(6200,4800),(6290,4880),(6330,4960)],
          [(6260,3725),(6370,3740),(6420,3820),(6380,3920),(6290,3950)],
          [(6660,4730),(6600,4640),(6580,4520),(6620,4420)],
          [(6090,3770),(6120,3660),(6110,3560)],
          [(6420,3495),(6470,3420),(6560,3380)],
          [(6860,3850),(6950,3880),(7000,3800),(6990,3700)],
          [(6930,4850),(6990,4930),(7040,4950)]]
# x, n, radius: the clearings, each with a place in it (deep_places.py), and glades.
CLEARINGS = {"stumps":(5715,4186,34),"supper":(5958,4338,27),"kneeling":(6322,4292,24),"noon":(6446,4486,24),
             "row":(6262,3570,26),"washing":(6560,3700,24),"listening":(6772,4470,52),"west":(6905,3868,20),
             "lanterns":(6290,3950,20),"stones_n":(6330,4950,24),"stones_s":(6110,3552,24),"shelf":(6562,3384,22),
             "nook":(6622,4412,20),"camp":(6198,4046,22),"end_n":(7040,4950,20),"end_s":(6990,3696,20)}
# How far from its middle each may be walked.
HALF = [(MOUTH,24),(MIDDLE,22),(NORTH,16),(SOUTH,17),(PASS_MIDDLE,20),(PASS_NORTH,10.5),(CRACK,7.0),(PASS_SOUTH,13)]
BELT = (6905,7075)            # the dead trees, from and to
RIDGES = [(7130,30.),(7262,34.),(7392,38.)]     # their middles, and how high
QUIET = 480                   # no beast has its den further in than this, less its own ground
BOX = (5500,3000,7680,5300)


def ease(a,b,v):
    t = np.clip((v-a)/(b-a),0,1)
    return t*t*(3-2*t)


def depth(x,n):
    """Metres from the fort's gate, for whoever is in the deep forest, or 0."""
    far = np.hypot(np.asarray(x,float)-GATE[0],np.asarray(n,float)-GATE[1])
    inside = (np.asarray(x)>5960) & (np.asarray(n)>3250) & (np.asarray(n)<5100)
    return np.where(inside,far,0.)


def to_line(x,n,points):
    best = np.full(np.shape(x),1e9)
    for (ax,an),(bx,bn) in zip(points,points[1:]):
        dx,dn = bx-ax,bn-an
        t = np.clip(((x-ax)*dx+(n-an)*dn)/max(dx*dx+dn*dn,1e-9),0,1)
        best = np.minimum(best,np.hypot(x-ax-t*dx,n-an-t*dn))
    return best


_wound = {}
def wound(points):
    """The line as it runs (frontier.wind)."""
    import frontier
    key = tuple(points)
    if key not in _wound:
        _wound[key] = frontier.wind(points,900+int(points[1][0]+points[1][1])%90,1.5)
    return _wound[key]


_kept = {}
def _shape():
    """(how far inside the open ground, how far inside the zone), over frontier.py's grid."""
    if _kept:
        return _kept["open"],_kept["zone"]
    import frontier
    from scipy.ndimage import distance_transform_edt, map_coordinates
    x,n = frontier.grid()
    # The outline as drawn, bent so that no stretch of it runs straight.
    line = frontier.raster(ZONE)
    j,i = np.mgrid[0:frontier.ROWS,0:frontier.COLS]
    bend = [((frontier.fbm(x,n,380,930+k,2)-.5)*190+(frontier.fbm(x,n,130,932+k,2)-.5)*80)*ease(5800,6000,x)/8 for k in (0,1)]
    inside = map_coordinates(line.astype(float),[j+bend[0],i+bend[1]],order=1,mode="nearest")>.5
    zone = np.where(inside,distance_transform_edt(inside),-distance_transform_edt(~inside))*8.
    box = (slice(BOX[1]//8,BOX[3]//8),slice(BOX[0]//8,BOX[2]//8))
    bx,bn = x[box],n[box]
    ways = np.full(bx.shape,-400.)
    for line,half in HALF:
        ways = np.maximum(ways,half-to_line(bx,bn,wound(line)))
    for line in ACROSS:
        ways = np.maximum(ways,14-to_line(bx,bn,wound(line)))
    for line in ASTRAY:
        ways = np.maximum(ways,12.5-to_line(bx,bn,wound(line)))
    for a,b,r in CLEARINGS.values():
        ways = np.maximum(ways,r+6-np.hypot(bx-a,bn-b))
    # Between them the forest is open too, in stretches, so that nobody has to keep to a lane.
    wild = (frontier.fbm(bx,bn,115,911,3)-.527)*330
    wild = np.minimum(wild,30)
    # Not among the ridges, nor close enough to the edge to be anybody's way round.
    foot = BELT[1]+(frontier.fbm(bx,bn,170,915,3)-.5)*105
    wild = np.minimum(wild,(foot-bx)*1.0)
    # The belt is open from end to end, but for its fallen trunks.
    belt = np.minimum(np.minimum(bx-BELT[0]+14+(frontier.fbm(bx,bn,140,916,2)-.5)*110,foot-6-bx),(frontier.fbm(bx,bn,60,913,2)-.33)*170)
    wild = np.maximum(wild,np.minimum(belt,34))
    z = zone[box]
    wild = np.minimum(wild,z-26)
    open_ = np.maximum(wild,ways)
    # The way in is no wider than the hollow, and is not to be missed.
    hollow = np.minimum(z,34-abs(bn-4188+(bx-5700)*.02))
    t = ease(5760,5860,bx)
    open_ = np.maximum(hollow+(open_-hollow)*t,np.where(bx>5575,ways,-400.))
    # A curtain hangs from wall to wall, and behind it the pass goes on a little way.
    whole = np.full(x.shape,-400.)
    whole[box] = open_
    _kept.update(open=whole,zone=zone)
    return whole,zone


def signed(before):
    """frontier.walkable(): the open ground there was, and this."""
    import frontier
    open_,zone = _shape()
    x,_ = frontier.grid()
    # In the way in, the slopes on both sides are no part of it.
    return np.where((zone>-56)&(x>NECK),open_,np.maximum(before,open_))


def past_gate():
    """The woods one gets to by the fort's east gate, over frontier.py's grid. For the maps
    players see, which leave it in the fog (travel_map.py)."""
    import frontier
    open_,zone = _shape()
    x,_ = frontier.grid()
    return (x>NECK) & ((zone>-56)|(open_>0))


def rock(before):
    """frontier.bare_rock(): none where the forest is now."""
    _,zone = _shape()
    return before & (zone<0)


def hills(out):
    """frontier.hills(): the forest floor, which sinks slowly as it goes, the outcrops and the ridges."""
    import frontier
    from scipy.ndimage import gaussian_filter
    x,n = frontier.grid()
    open_,zone = _shape()
    fbm = frontier.fbm
    floor = 14.+4*ease(5650,5850,x)-9.*ease(5900,6900,x)
    floor = floor+(9*(fbm(x,n,240,921)-.5)+4*(fbm(x,n,90,922)-.5))*ease(5640,5900,x)*(1-.6*ease(6900,7050,x))
    shut = np.maximum(-open_,0)
    # Behind the curtains: the broad way goes down, the long one climbs.
    beyond = lambda e,m,far: ease(m+2,m+far,n)*(1-ease(m+far+40,m+far+90,n))*(1-ease(34,60,abs(x-e)))
    floor = floor-(floor-.6)*beyond(7384,4224,62)
    floor = floor+21*beyond(7432,3652,74)
    # Rock between the ways: hummocks, higher the wider they are.
    floor = floor+np.minimum(shut*.32,6.5)*ease(5700,5800,x)*(.6+.8*fbm(x,n,60,923))
    # Long worn backs with their steep sides west, and a dip from one to the next.
    back = np.zeros(x.shape)
    for k,(middle,high) in enumerate(RIDGES):
        d = x+(fbm(x,n,300,924+k,2)-.5)*100-middle
        back = np.maximum(back,high*np.where(d<0,ease(-58,-14,d),1-ease(4,62,d))*(.45+.95*fbm(x,n,110,944+k,3)))
    back = np.maximum(back,40*ease(7450,7600,x))
    floor = floor+back*ease(7,24,shut)      # not into the lane: nobody walks on the wall
    t = ease(-85,-4,zone)
    # A little past the open ground everything gives way to the mountains there were.
    land = out+(floor-out)*t
    # The camera stands to the south and south-east and looks down at 34 degrees. Nothing that
    # way may stand higher than it sees over, or whoever walks behind would be hidden.
    walk = open_>-2
    cap = np.full(x.shape,1e3)
    for turn in (0,22,45):
        for d in range(8,136,8):
            e,m = round(d*math.sin(math.radians(turn))/8),round(d*math.cos(math.radians(turn))/8)
            high = np.where(walk,land+1.5+.46*d,1e3)
            moved = np.full(x.shape,1e3)
            moved[:x.shape[0]-m,e:] = high[m:,:x.shape[1]-e]
            cap = np.minimum(cap,moved)
    near = (x>5640)
    land = np.where(near & ~walk,np.minimum(land,np.maximum(cap,3.)),land)
    return np.where(near & (zone>-150),gaussian_filter(land,.7),land)


def floor(x,n,broad,spruce):
    """frontier.biome_picture(): needles everywhere, and turf under the one hole in the roof."""
    _,zone = _shape()
    into = ease(-40,30,zone)*ease(5760,5920,x)
    noon = 1-ease(10,19,np.hypot(x-NOON[0],n-NOON[1]))
    return broad*(1-into),np.maximum(spruce,into)*(1-noon)


def early():
    """The outer lanes as far as feet have kept them bare: about 450 m."""
    out = []
    for line in (NORTH,SOUTH):
        run = [p for p in wound(line) if math.dist(p,GATE)<430]
        out.append((run,2.0))
    return out


def roads():
    """What is trodden to bare earth, for build_world.py ALL_ROADS."""
    return [(wound(MOUTH),3.0),(wound(MIDDLE),3.4),(wound(PASS_MIDDLE),4.2)]+early()


def clear_lines():
    """Where no tree stands, painted or not: (line, half width)."""
    out = [(wound(line),r) for line,r in ((MOUTH,5),(MIDDLE,5.2),(NORTH,3.6),(SOUTH,3.6),(PASS_MIDDLE,9),(PASS_NORTH,5),(PASS_SOUTH,6))]
    return out+[(wound(line),2.4) for line in ACROSS+ASTRAY]


def press(detail):
    """Something heavy goes along these ways: the ground beside them is pushed up a little.
    detail is landscape.py's, a metre to a cell, 255 for four metres."""
    x0,n0,x1,n1 = BOX
    n,x = np.mgrid[n0+1:n1:2,x0+1:x1:2].astype(np.float32)
    up = np.zeros(x.shape,np.float32)
    for line,r in ((NORTH,2.3),(SOUTH,2.3),(MIDDLE,3.8)):
        d = to_line(x,n,wound(line))
        up = np.maximum(up,.62*np.exp(-((d-r-1.9)/1.5)**2)*ease(5790,5900,x))
    up = np.repeat(np.repeat(up,2,0),2,1)
    box = (slice(n0,n1),slice(x0,x1))
    detail[box] = np.maximum(detail[box],np.round(up*255/4).astype(np.uint8))
    # The digger's row: a low swell of ground, and eight places where it has gone down.
    x1,n1 = ROW[-1][0],3570
    row = (slice(n1-14,n1+16),slice(ROW[0][0]-14,x1+14))
    m,e = np.mgrid[row]
    edge = np.maximum(np.maximum(ROW[0][0]-2-e,e-x1-2),np.maximum(n1-4-m,m-n1-5))
    swell = .62*(1-ease(0,10,edge))
    for k,(a,b) in enumerate(ROW):
        # A post of the land takes the four squares round it. The grave is two posts long.
        swell[(e>=a-1)&(e<a+1)&(m>=b-1)&(m<b+3)] *= SUNK[k]
    detail[row] = np.maximum(detail[row],np.round(swell*255/4).astype(np.uint8))


def tidy(ground,cliff):
    """Whatever nobody can get to from the fort is rock as well."""
    from PIL import Image
    from scipy.ndimage import label
    x0,n0,x1,n1 = BOX
    here = np.asarray(ground.crop((x0,n0,x1,n1)))
    pieces,_ = label(here<4)
    main = pieces[int(GATE[1])-n0,int(GATE[0])-x0]
    lost = (pieces!=main) & (here<4)
    lost[:,:5800-x0] = False
    ground.paste(cliff,(x0,n0),Image.fromarray(np.uint8(lost)*255))


# ---------------------------------------------------------------- what grows

NEAR = [("trees/spruce_tall_a",3),("trees/spruce_tall_b",3),("trees/spruce_a",1),("trees/spruce_b",1),("trees/spruce_c",1),("trees/pine_tall_a",.8),("trees/pine_tall_b",.7),("trees/snag_b",.5)]
FAR = [("trees/spruce_tall_a",4),("trees/spruce_tall_b",4),("trees/spruce_b",.3),("trees/pine_tall_a",1.3),("trees/pine_tall_b",1.2),("trees/snag_a",.7),("trees/snag_b",1.1)]
BY_STONES = [("trees/pine_tall_a",3),("trees/pine_tall_b",3)]
SEEN_THROUGH = [("deep/pole_a",3),("deep/pole_b",3),("deep/pole_d",2),("trees/snag_b",1)]
DEAD = [("trees/snag_a",4),("trees/snag_b",4),("wood/stump_tall",.5)]
UNDER = [("wood/log_mossy_a",.4),("wood/log_mossy_b",.4),("wood/stump_mossy",.9),("rocks/mossy_rock_b",.7),("rocks/mossy_rock_e",.8),("rocks/glacial_b",.5),("deep/log_a",1.7),("deep/log_b",1.7),("deep/roots_a",2.2),("deep/roots_b",2.2),("deep/litter_a",2.6),("deep/litter_b",2.6)]
BARE = [("wood/log_fallen",2.2),("wood/branches",2.),("rocks/glacial_b",.7),("rocks/scree_a",.5),("wood/log_thin",1.4)]
# Half a trunk at knee height, for one of size 1.
TRUNK = {"trees/spruce_tall_a":.31,"trees/spruce_tall_b":.31,"trees/spruce_a":.30,"trees/spruce_b":.28,"trees/spruce_c":.28,
         "trees/pine_tall_a":.30,"trees/pine_tall_b":.32,"trees/snag_a":.33,"trees/snag_b":.28}
# How much of each is really open: trees stand right up to it. The rest only says how far
# the ground may be walked.
OPEN = {"stumps":22,"supper":10.5,"kneeling":6.2,"noon":7.6,"washing":6.0,"west":3.4,"lanterns":4.5,"stones_n":7.0,
        "stones_s":5.0,"shelf":4.2,"nook":4.6,"camp":6.0,"end_n":4.5,"end_s":6.0}
# The graves: whole and even, where the land has its posts. A row, but laid out by one tired man.
ROW = [(6244,3570),(6248,3570),(6252,3572),(6256,3570),(6262,3570),(6266,3568),(6270,3570),(6274,3570)]
SUNK = [.24,.40,.05,.86,.30,.12,.46,.08]          # how much of the swell is left in each: the fourth is hardly more than a dip
LISTENING = (6772,4470,46)    # broken trunks, and what is in them (deep_places.py)


def edge_of_belt(x,n):
    import frontier
    return x-(BELT[0]+(frontier.fbm(np.asarray(x,float),np.asarray(n,float),90,961,2)-.5)*110)


def trees(x,n):
    """What stands at one place."""
    far = float(depth(x,n))
    if before_a_place(x,n):
        return SEEN_THROUGH
    if any(math.dist((x,n),g)<19 for g in glades()):
        return BY_STONES
    if math.dist((x,n),LISTENING[:2])<LISTENING[2] or edge_of_belt(x,n)>0 or x>BELT[1]-10:
        return DEAD
    return FAR if far>620 else NEAR


def by_row(x,n):
    """Metres from the digger's row."""
    return np.hypot(np.maximum(abs(np.asarray(x,float)-6260)-16,0),np.asarray(n,float)-3570.5)


def before_a_place(x,n):
    """Between a place and the camera, where a crown would hide it: only bare trunks there."""
    spots = [(CLEARINGS[k][0],CLEARINGS[k][1],r) for k,r in OPEN.items() if k!="stumps"]
    spots += [(a,b+1,3.) for a,b in ROW]+[(6276,3571,3.)]
    for a,b,r in spots:
        toward = (x-a)*.5-(n-b)*.866
        if -2<toward<r+19 and abs((x-a)*.866+(n-b)*.5)<r+2.5:
            return True
    return False


def growing(x,n,chance):
    """How likely a tree is, given how likely it was."""
    far = depth(x,n)
    late = ease(450,1000,far)
    # The needles close: fewer glades the further in.
    out = np.where(far>0,np.maximum(chance,.80*late),chance)
    out = np.where((far>0)&(x>BELT[1]-10),.10,out)
    out = np.where((edge_of_belt(x,n)>0)&(x>BELT[0]-90)&(far>0),.50,out)
    # Close round every place, so that one comes out of the trees and is in it.
    for k,(a,b,r) in CLEARINGS.items():
        if k in OPEN and k!="stumps" and a<BELT[0]-60:
            out = np.where(np.hypot(x-a,n-b)<OPEN[k]+13,np.maximum(out,.9),out)
    out = np.where(by_row(x,n)<12,np.maximum(out,.92),out)
    for g in glades():
        away = np.hypot(x-g[0],n-g[1])
        out = np.where(away<19,np.where(away<6.5,0.,.62),out)
    return np.where(np.hypot(x-LISTENING[0],n-LISTENING[1])<LISTENING[2],.42,out)


def threaded(rows,dice):
    """White threads on the east side of the trunks, from about 600 m in: rows to add."""
    out = []
    for kind,x,n,_,size in rows:
        far = float(depth(x,n))
        if kind not in TRUNK or far<600 or x>BELT[1]+30:
            continue
        if dice.random()<.10+.75*ease(600,1150,far):
            out.append((f"plants/threads_{'abc'[dice.integers(3)]}",x,n,int(dice.integers(-24,25)),TRUNK[kind]*size/.31))
    # And from trunk to trunk, like linen, in the belt.
    dead = [r for r in rows if r[0] in ("trees/snag_a","trees/snag_b") and edge_of_belt(r[1],r[2])>0 and r[1]<BELT[1]+10]
    held = {}
    for i,a in enumerate(dead):
        for j in range(i+1,len(dead)):
            b = dead[j]
            long = math.dist(a[1:3],b[1:3])
            if 3.2<long<8.5 and held.get(i,0)<2 and held.get(j,0)<2 and dice.random()<.5:
                held[i] = held.get(i,0)+1; held[j] = held.get(j,0)+1
                turn = math.degrees(math.atan2(b[2]-a[2],b[1]-a[1]))
                out.append((f"plants/linen_{'ab'[dice.integers(2)]}",(a[1]+b[1])/2,(a[2]+b[2])/2,int(round(turn)),long/5.))
    return out


# ---------------------------------------------------------------- where the stones lie

_glades = []
def glades():
    """Small open places with bare pines round them, for what lies there (stones.py): from
    where the birds stop to the last living trees, closer together the further in. None by
    the places that are for looking at, but for the noon chapel, nor in the way itself."""
    if _glades:
        return _glades
    import frontier
    open_,_ = _shape()
    found = []
    main = [wound(l) for l in (MIDDLE,NORTH,SOUTH)]
    for n in range(3300,5060,9):
        for x in range(5980,BELT[0]-40,9):
            room = float(frontier.sample(open_,x,n))
            far = float(depth(x,n))
            if room<15 or far<QUIET:
                continue
            # Room all round, so that nobody has their back to a rock.
            if any(float(frontier.sample(open_,x+23*math.cos(a*.785),n+23*math.sin(a*.785)))<7 for a in range(8)):
                continue
            kept = min(math.dist((x,n),(a,b))-r for k,(a,b,r) in CLEARINGS.items() if k!="noon")
            if kept<34 or not (math.dist((x,n),NOON[:2])>30) or math.dist((x,n),LISTENING[:2])<LISTENING[2]+45:
                continue
            lane = float(min(to_line(np.array(float(x)),np.array(float(n)),l) for l in main))
            if lane<17:
                continue
            # Best where somebody passes it without seeing it.
            found.append((abs(lane-27)*.02+float(frontier.noise(x,n,7,977))-(.8 if math.dist((x,n),NOON[:2])<48 else 0),x+.5,n+.5,far))
    found.sort()
    for _,x,n,far in found:
        apart = 200-78*float(ease(500,1250,far))
        if all(math.dist((x,n),q)>=apart for q in _glades):
            _glades.append((x,n))
    return _glades


NOON = CLEARINGS["noon"]


def cairns():
    """The candle road along the middle lane: (x, n), first every ten steps, then further and further apart."""
    way = wound(MIDDLE)
    out,metres = [],72.
    for k,gap in enumerate([8,8,8,9,8,9,9,10,14,20,27,30,30,34,40,46,62,80]):
        left = metres
        for a,b in zip(way,way[1:]):
            long = math.dist(a,b)
            if left<=long:
                t = left/long
                side = 5.4 if k%2 else -5.4
                out.append((a[0]+(b[0]-a[0])*t-(b[1]-a[1])/long*side,a[1]+(b[1]-a[1])*t+(b[0]-a[0])/long*side))
                break
            left -= long
        metres += gap
    return out


# Where the candle road goes on without candles (0.97): further along the lane, off it to the
# north, round the rock and in to the kneeling company. The last is at the edge of their clearing.
ONWARD = [(6188,4112),(6226,4157),(6243,4204),(6262,4238),(6251,4268),(6251,4302),(6279,4321),(6302,4306)]


def poles(x,n):
    """How likely a dead young trunk is, in among the trees."""
    far = depth(x,n)
    out = .62*ease(330,700,far)*(edge_of_belt(x,n)<0)
    for k,(a,b,r) in CLEARINGS.items():
        if k in OPEN and k!="stumps" and a<BELT[0]-60:
            out = np.where(np.hypot(x-a,n-b)<OPEN[k]+9,.95,out)
    out = np.where(by_row(x,n)<9,.95,out)
    out = np.where(np.hypot(x-LISTENING[0],n-LISTENING[1])<LISTENING[2],.30,out)
    for g in glades():
        out = np.where(np.hypot(x-g[0],n-g[1])<11,.12,out)
    return np.where(far>0,out,0.)


def shapes():
    """What stays clear of trees round each place: (x, n, half width, half depth)."""
    out = []
    for k,r in OPEN.items():
        x,n,_ = CLEARINGS[k]
        out.append((x,n,r,r))
        out.append((x+r*.45,n-r*.95,r*.62,r*.45))          # and a gap toward the camera
    out += [(6259,3570.5,17.5,3.3),(6275.5,3571,3,3.5)]
    x,n,_ = CLEARINGS["west"]
    out.append((x+6,n,8,2.2))
    return out


def across(gx, gy, dice):
    """Roots over the ways, for one tile: rows as in wilds.py grow()."""
    out = []
    for line in (MIDDLE,NORTH,SOUTH)+tuple(ACROSS):
        way = wound(line)
        long = 0.
        for a,b in zip(way,way[1:]):
            long += math.dist(a,b)
            if long<9:
                continue
            long = 0.
            x,n = b
            keep = float(math.sin(x*12.9+n*78.2)*43758.5%1)
            far = float(depth(x,n))
            if int(x//192)!=gx or int(n//192)!=gy or far<330 or x>BELT[0]-20 or keep>.62:
                continue
            turn = int(math.degrees(math.atan2(b[1]-a[1],b[0]-a[0])))+90+int(dice.integers(-25,26))
            out.append((f"deep/roots_{'ab'[int(keep*100)%2]}",x,n,turn%360,float(dice.uniform(.9,1.35))))
    return out
