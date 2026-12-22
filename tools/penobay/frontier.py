"""The open frontier of the Reach (0.46), in east/north metres.

Everything east, north and south of the first playable corner: where the land
ends, the winding roads between the settlements, the lie of the hills, and
which country (wood, spruce, marsh, heath, open grass) covers each place.
landscape.py paints from this and build_world.py furnishes it.

Arrays here are one value every eight metres, south at row zero, over the
whole 6912 x 8448 m canvas. Requires numpy and scipy.
"""
import math

import numpy as np
from PIL import Image, ImageDraw
from scipy.interpolate import CubicSpline
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates

WIDTH, HEIGHT = 6912, 8448
CELL = 8
COLS, ROWS = WIDTH//CELL, HEIGHT//CELL
TILE = 192

# The first playable corner (0.42 to 0.45). Its hills, fields, dens and paths
# are kept exactly as they were.
OLD = [(2,14,9,14),(4,14,14,19),(5,14,19,22),(4,14,22,27),(4,11,27,34)]

# Where the land can no longer be walked: high ground north and east, the
# broken edge of the southern woods, and the sea.
BORDER = [(500,1190),(1500,1130),(2300,1215),(3100,1110),(3900,1165),(4700,1075),
          (5300,1130),(5740,1260),(5870,1700),(5790,2300),(5930,2900),(5830,3500),
          (5960,4100),(5860,4700),(5940,5300),(6020,5750),(6110,6150),(6130,6480),
          (6190,6640),(5900,6900),(5420,7040),(5190,7300),(4980,7330),(4760,7480),
          (4420,7480),(4180,7520),(3600,7400),(2900,7540),(2250,7460),
          (1500,7480),(300,7480)]

# The five lakes that feed Saint Jonn's River, each several times as wide as
# the river itself (which is 130 to 170 m). Outlines run round the shore; coves
# and points are added at the scale of a walk. Talon Bend and the near shores
# of Keg Lake and Crosswind can be walked; the rest is seen across the water.
LAKES = {
    "Talon Bend":[(5070,5730),(4965,5800),(4900,5905),(4850,6010),(4765,6100),(4745,6225),(4800,6330),
                  (4760,6455),(4775,6585),(4930,6655),(5085,6585),(5120,6450),(5200,6365),(5300,6395),
                  (5400,6480),(5560,6530),(5725,6490),(5860,6385),(5915,6225),(5850,6085),(5710,6010),
                  (5610,5900),(5465,5850),(5335,5760),(5200,5705)],
    "Keg Lake":[(5330,6770),(5480,6695),(5640,6730),(5800,6665),(5990,6690),(6170,6790),(6300,6950),
                (6265,7120),(6340,7270),(6225,7430),(6040,7500),(5860,7460),(5690,7530),(5500,7480),
                (5340,7400),(5245,7260),(5290,7110),(5205,6980),(5225,6855)],
    "Crosswind":[(5075,7280),(4930,7225),(4780,7310),(4630,7300),(4490,7400),(4420,7560),(4510,7700),
                 (4480,7850),(4620,7960),(4800,7920),(4905,7790),(5040,7730),(5120,7600),(5065,7480),(5130,7380)],
    "Mudpool":[(5170,7745),(5350,7665),(5530,7705),(5700,7640),(5880,7715),(5985,7865),(5890,8000),
               (5640,8080),(5480,8045),(5300,8095),(5130,8000),(5105,7865)],
    "Longreach":[(5900,8060),(5760,8150),(5600,8180),(5420,8150),(5250,8215),(5060,8190),(4880,8265),
                 (4690,8235),(4520,8335),(4380,8520),(5890,8520),(5960,8390),(6085,8335),(6190,8400),
                 (6250,8520),(6990,8520),(6990,8250),(6740,8150),(6560,8175),(6420,8065),(6260,8095),
                 (6130,7965),(5990,7955)],
}
# Wooded islands: x, n, half width, half depth.
ISLANDS = [(5470,6205,66,44),(5610,6290,30,22),(5020,6060,34,48),(5800,7060,86,58),(5560,7230,40,55),
           (4720,7620,44,62),(5480,7880,38,24),(6500,8330,90,52)]
# The thoroughfares between them, 55 to 75 m wide: x, n, width.
NARROWS = [[(5600,6780,72),(5615,6640,58),(5570,6480,74)],
           [(5080,7360,70),(5190,7395,56),(5320,7360,74)],
           [(5230,7900,64),(5060,7850,55),(4840,7830,68)],
           [(5960,8020,72),(5880,7985,58),(5790,7930,70)]]

# Settlements: centre, and how far the ground is levelled for them.
CEDARHEARTH = (3860,6720)
ROSTOCK = (5520,4180)
TAMARAK = (4418,1762)
TOLL = (4640,3850)
JONNS = (3090,5176)
CAMP = (4640,6170)          # the logging camp east of Cedarhearth
LEVEL = [(3860,6720,34.0,95,230),(5520,4180,13.0,80,190),(4640,6170,17.0,45,130)]

# Bridges run due east so that each length stays inside its own tile.
# north, from, to, width, style
CROSSINGS = {
    "SaintJonnsBridge":(5176,3096,3378,5.6,"bridge"),
    "ChumsTollBridge":(3850,4650,4850,6.4,"bridge"),
    "LogBridge":(5420,5018,5184,4.4,"bridge"),
    "TamarakWestWalk":(1764,4126,4366,3.4,"pier"),
    "CattailWalkA":(1712,4500,4578,3.0,"pier"),
    "CattailWalkB":(1712,4612,4682,3.0,"pier"),
    "CattailWalkC":(1712,4716,4806,3.0,"pier"),
}
# Gravel bars in the Shallows, between the lengths of boardwalk.
BARS = [(4595,1712,24,46),(4699,1712,22,58),(4640,1660,16,30),(4730,1784,15,28),(4570,1786,14,26)]

# The roads past the old frontier, on from the last point inside it.
NORTH = [(2560,5118),(2800,5150),(3000,5150),(3090,5176),(3386,5176),
         (3480,5206),(3596,5370),(3548,5600),(3660,5836),(3836,6010),(3792,6260),
         (3900,6470),(3862,6640),(3860,6700)]
EAST = [(2640,3972),(2920,3950),(3190,3800),(3480,3742),(3740,3862),(4010,3952),
        (4270,3868),(4470,3806),(4640,3850),(4858,3850),
        (5010,3812),(5170,3900),(5236,4060),(5360,4160),(5470,4180)]
SOUTH = [(2560,2570),(2760,2380),(3010,2420),(3230,2270),(3440,2060),(3700,2110),
         (3890,1950),(4010,1790),(4118,1764),(4374,1764),(4418,1762)]
# Under the Blackspruce, from Fort Rostock down to the Shallows.
RIM = [(5510,4090),(5590,3880),(5480,3640),(5600,3380),(5530,3120),(5640,2860),
       (5540,2590),(5620,2330),(5500,2100),(5330,1900),(5110,1800),(4940,1716),
       (4812,1712),(4492,1712),(4440,1745)]
# The timber road from Cedarhearth past the camp and down the far bank.
TIMBER = [(3960,6680),(4130,6590),(4270,6420),(4440,6330),(4600,6220),(4650,6090),
          (4720,5930),(4650,5740),(4760,5560),(4900,5440),(5014,5420),(5190,5420),
          (5330,5380),(5440,5190),(5340,4980),(5450,4760),(5360,4560),(5470,4400),(5510,4270)]
# Footpaths, for those who leave the roads.
DOWNS = [(3190,3800),(3090,4010),(3180,4230),(3040,4470),(3060,4720),(2900,4930),(2800,5150)]
SOUTHWOOD = [(2760,2380),(2660,2130),(2700,1890),(2480,1700),(2250,1660),(2010,1500),
             (1740,1540),(1530,1400),(1330,1480),(1250,1700),(1235,1900),(1195,2080),(1150,2190),(1104,2262)]
MOOR = [(3830,6760),(3620,6860),(3390,6790),(3120,6930),(2860,6830),(2620,6900),(2390,6800),(2180,6860)]
NORTHWOOD = [(3880,6790),(3960,6930),(3890,7080),(4060,7200),(4230,7180)]
HOLLOW = [(3440,2060),(3400,1840),(3240,1700),(3290,1500),(3480,1420)]
PASS = [(5600,3380),(5730,3440),(5770,3560)]
# Round the lakes: from the logging camp along Talon Bend and Keg Lake to
# Crosswind and home through the north wood, and up the quiet eastern shore.
LAKESIDE = [(4640,6170),(4655,6330),(4665,6500),(4710,6690),(4950,6745),(5085,6830),(5095,7000),
            (5040,7140),(4890,7140),(4700,7200),(4480,7220),(4230,7180)]
EASTSHORE = [(5330,5380),(5430,5570),(5590,5760),(5750,5895),(5920,5990),(6010,6150),(5985,6330),
             (5900,6480),(5760,6595)]
ROADS = [(NORTH,4.5),(EAST,5.0),(SOUTH,4.0),(RIM,3.0),(TIMBER,3.6)]
TRAILS = [(DOWNS,2.0),(SOUTHWOOD,2.0),(MOOR,2.0),(NORTHWOOD,2.0),(HOLLOW,1.9),(PASS,1.8),
          (LAKESIDE,2.2),(EASTSHORE,1.9)]

# Trodden and paved ground: x, n, radius, kind (landscape.py's numbers).
_EARTH,_COBBLES = 1,2
YARDS = [(3860,6720,27,_EARTH),(3860,6720,5.5,_COBBLES),(3822,6746,15,_EARTH),(3903,6740,14,_EARTH),
         (3890,6690,16,_EARTH),
         (5520,4180,33,_EARTH),(5520,4180,5.5,_COBBLES),(5476,4181,9,_EARTH),
         (4640,6170,24,_EARTH),(4668,6148,13,_EARTH),
         (4416,1764,15,_EARTH),(4438,1786,10,_EARTH),(4440,1738,10,_EARTH),
         (4632,3850,13,_EARTH),(4868,3850,10,_EARTH),(3078,5176,11,_EARTH),(3398,5178,9,_EARTH)]


def ease(a,b,v):
    t = np.clip((v-a)/(b-a),0,1)
    return t*t*(3-2*t)


def grid():
    """East and north of the middle of every cell."""
    n,x = np.mgrid[CELL/2:HEIGHT:CELL,CELL/2:WIDTH:CELL]
    return x,n


def noise(x,n,scale,seed):
    """Smooth value noise, 0 to 1, the same on every machine."""
    u,v = np.asarray(x)/scale,np.asarray(n)/scale
    i,j = np.floor(u).astype(np.int64),np.floor(v).astype(np.int64)
    fu,fv = u-i,v-j
    fu,fv = fu*fu*(3-2*fu),fv*fv*(3-2*fv)
    def at(a,b):
        h = (a*374761393+b*668265263+seed*2147483647) & 0xFFFFFFFF
        h = ((h^(h>>13))*1274126177) & 0xFFFFFFFF
        return ((h^(h>>16)) & 0xFFFF)/65535.
    return (at(i,j)*(1-fu)+at(i+1,j)*fu)*(1-fv)+(at(i,j+1)*(1-fu)+at(i+1,j+1)*fu)*fv


def fbm(x,n,scale,seed,octaves=4):
    total,weight,amount = 0.,0.,1.
    for k in range(octaves):
        total = total+amount*noise(x,n,scale/2**k,seed+17*k)
        weight += amount
        amount *= .5
    return total/weight


def hill(x,n,e,y,w,h):
    return np.exp(-(((x-e)/w)**2+((n-y)/h)**2))


def raster(points,x0=0,n0=0,cols=COLS,rows=ROWS,cell=CELL):
    picture = Image.new("L",(cols,rows))
    ImageDraw.Draw(picture).polygon([((a-x0)/cell,(b-n0)/cell) for a,b in points],fill=1)
    return np.asarray(picture)>0


def wind(points,seed,amount=1.):
    """Round the corners of a road and let it wander a few metres, so that no
    long stretch runs dead straight. The given points are kept."""
    pts = np.asarray(points,float)
    out = []
    for i in range(len(pts)-1):
        a,b = pts[i],pts[i+1]
        before = pts[max(i-1,0)]; after = pts[min(i+2,len(pts)-1)]
        long = np.hypot(*(b-a))
        steps = max(1,int(long/16))
        for s in range(steps):
            t = s/steps
            # Catmull-Rom, then a sway that dies away at each given point.
            p = .5*(2*a+(b-before)*t+(2*before-5*a+4*b-after)*t*t+(3*a-before-3*b+after)*t**3)
            side = np.array([-(b-a)[1],(b-a)[0]])/max(long,1)
            sway = (fbm(np.array(p[0]),np.array(p[1]),70,seed)-.5)*26*amount*math.sin(math.pi*t)*min(1,long/120)
            p = p+side*sway
            out.append((round(float(p[0]),1),round(float(p[1]),1)))
    out.append(tuple(map(float,points[-1])))
    return out


def on_bridge(a,b):
    return any(abs(a[1]-n)<1 and abs(b[1]-n)<1 and min(a[0],b[0])<e1+12 and max(a[0],b[0])>e0-12
               for n,e0,e1,_,_ in CROSSINGS.values())


def laid(points,seed,amount=1.):
    """wind(), but straight over the bridges."""
    out = []
    run = [points[0]]
    for a,b in zip(points,points[1:]):
        if on_bridge(a,b):
            if len(run)>1:
                out += wind(run,seed,amount)
            else:
                out.append(tuple(map(float,a)))
            out.append(tuple(map(float,b)))
            run = [b]
        else:
            run.append(b)
    if len(run)>1:
        out += wind(run,seed,amount)
    keep = [out[0]]
    for p in out[1:]:
        if p!=keep[-1]:
            keep.append(p)
    return keep


def old_tiles():
    return {(x,y) for x0,x1,y0,y1 in OLD for y in range(y0,y1) for x in range(x0,x1)}


def near_old():
    """1 well inside the frontier, 0 in and within 40 m of the first corner."""
    old = np.zeros((ROWS,COLS),bool)
    k = TILE//CELL
    for gx,gy in old_tiles():
        old[gy*k:(gy+1)*k,gx*k:(gx+1)*k] = True
    return ease(40,260,distance_transform_edt(~old)*CELL),old


def walkable():
    """Inside the border, whose line wanders like a real tree line."""
    x,n = grid()
    inside = raster(BORDER)
    signed = np.where(inside,distance_transform_edt(inside),-distance_transform_edt(~inside))*CELL
    signed = signed+(fbm(x,n,210,5)-.5)*150
    return signed>0,signed


def tiles(water):
    """Every tile a traveller can reach or stand near, and the first corner."""
    open_,_ = walkable()
    wet = np.asarray(water)[CELL//2::CELL,CELL//2::CELL]>0
    dry = open_ & ~wet
    # Land seen across the water, and room for the view past the border.
    reach = distance_transform_edt(~dry)*CELL<56
    k = TILE//CELL
    keys = set(old_tiles())
    for gy in range(HEIGHT//TILE):
        for gx in range(WIDTH//TILE):
            if reach[gy*k:(gy+1)*k,gx*k:(gx+1)*k].any():
                keys.add((gx,gy))
    return keys


def country():
    """How much of each kind of country covers each cell, 0 to 1."""
    x,n = grid()
    f = {}
    warp = (fbm(x,n,420,11)-.5)*420
    wx,wn = x+warp,n+(fbm(x,n,420,12)-.5)*420
    # The Blackspruce: the whole east, thinning onto the river flats.
    spruce = ease(5180,5480,wx)*ease(1500,2000,wn)*(1-ease(6300,6900,wn)*.35)
    # Past the lakes it never ends.
    spruce = np.maximum(spruce,ease(4300,5100,wx)*ease(6900,7500,wn)*.9)
    spruce = np.maximum(spruce,.95*hill(wx,wn,3990,4830,430,350))
    spruce = np.maximum(spruce,.9*hill(wx,wn,4700,5000,230,330))
    spruce = np.maximum(spruce,.85*hill(wx,wn,2560,4560,240,330))
    spruce = np.maximum(spruce,.8*hill(wx,wn,3260,5980,330,360))
    # The great wood along the south, and the one north of Cedarhearth.
    broad = ease(1860,1560,wn)*(1-ease(5150,5500,wx)*.6)
    broad = np.maximum(broad,1-ease(.7,1.25,np.hypot((wx-4560)/620,(wn-7080)/420)))
    broad = np.maximum(broad,.95*hill(wx,wn,2700,3330,330,240))
    broad = np.maximum(broad,.9*hill(wx,wn,3650,3260,280,330))
    broad = np.maximum(broad,.85*hill(wx,wn,2900,2060,330,250))
    broad = np.maximum(broad,.8*hill(wx,wn,4330,4080,190,150))
    # Copses on the open grass.
    copse = ease(.66,.74,fbm(x,n,190,31))*ease(2300,2700,x)
    broad = np.maximum(broad,.85*copse*(1-spruce))
    marsh = np.maximum(1-ease(.72,1.2,np.hypot((wx-4400)/720,(wn-1830)/520)),
                       1-ease(.7,1.2,np.hypot((wx-5080)/330,(wn-1560)/330)))
    marsh = np.maximum(marsh,.9*(1-ease(.6,1.1,np.hypot((x-2090)/210,(n-3080)/360))))
    marsh = np.maximum(marsh,.75*(1-ease(.6,1.1,np.hypot((wx-4640)/170,(wn-5700)/260))))
    heath = ease(6250,6650,wn)*ease(3700,3250,wx)
    heath = np.maximum(heath,.9*hill(wx,wn,3080,4380,330,280))
    heath = np.maximum(heath,.8*hill(x,n,1460,5230,260,240))
    # Everything near Cedarhearth has been felled, and the camp's hill too.
    felled = np.maximum(1-ease(.75,1.15,np.hypot((wx-3870)/430,(wn-6690)/330)),
                        .95*(1-ease(.7,1.15,np.hypot((wx-4620)/230,(wn-6190)/200))))
    broad *= 1-marsh; spruce *= 1-marsh*.9
    broad *= 1-felled; spruce *= 1-felled
    heath *= (1-felled)*(1-np.maximum(broad,spruce))
    # Glades: every wood has clearings.
    glade = ease(.60,.70,fbm(x,n,130,47))
    f["glade"] = glade
    f["broad"] = np.clip(broad*(1-.85*glade),0,1)
    f["spruce"] = np.clip(spruce*(1-.75*glade),0,1)
    f["marsh"] = np.clip(marsh,0,1)
    f["heath"] = np.clip(heath,0,1)
    f["felled"] = np.clip(felled,0,1)
    return f


def lakes(draw,channel):
    """Draw the northern lakes. channel is landscape.py's."""
    for k,pts in enumerate(LAKES.values()):
        p = np.asarray(pts,float)
        t = np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.r_[p,p[:1]],axis=0),axis=1))]
        at = np.arange(0,t[-1],4)
        curve = CubicSpline(t,np.r_[p,p[:1]],bc_type="periodic")
        line,way = curve(at),curve(at,1)
        out = np.stack([way[:,1],-way[:,0]],-1)/np.linalg.norm(way,axis=1)[:,None]
        x,n = line.T
        # Coves and points, bays between them, and a broken edge.
        bite = (fbm(x,n,150,301+k,2)-.5)*92+(noise(x,n,47,321+k)-.5)*30+(noise(x,n,15,341+k)-.5)*8
        draw.polygon(list(map(tuple,line+out*bite[:,None])),fill=1)
    for x,n,w,h in ISLANDS:
        a = np.linspace(0,math.tau,60,endpoint=False)
        r = 1+.24*np.sin(3*a+x)+.13*np.sin(5*a+n)+.05*np.sin(11*a)
        draw.polygon(list(zip(x+w*r*np.cos(a),n+h*r*np.sin(a))),fill=0)
    for line in NARROWS:
        channel(draw,line)


def pools(draw_blob):
    """Small still waters all over the marsh, clear of the roads."""
    x,n = grid()
    marsh = country()["marsh"]
    fresh,_ = near_old()
    roads = Image.new("L",(COLS,ROWS))
    draw = ImageDraw.Draw(roads)
    for line,_ in ROADS+TRAILS:
        draw.line([(a/CELL,b/CELL) for a,b in line],fill=1,width=3)
    draw.ellipse([(TAMARAK[0]-85)/CELL,(TAMARAK[1]-85)/CELL,(TAMARAK[0]+85)/CELL,(TAMARAK[1]+85)/CELL],fill=1)
    far = distance_transform_edt(np.asarray(roads)==0)*CELL
    want = (marsh>.5) & (fresh>.9) & (far>34) & (fbm(x,n,88,71,3)>.585)
    # Trace each as a cluster of overlapping rounds, larger in the middle.
    inside = distance_transform_edt(want)*CELL
    for j,i in np.argwhere(want & (inside>4)):
        if (i*7+j*13)%3:
            continue
        r = min(6+inside[j,i]*.75,22)
        draw_blob(x[j,i]+3*math.sin(j*2.1),n[j,i]+3*math.sin(i*1.7),r)


def hills(z,distance):
    """The frontier's own hills on top of the first survey's."""
    x,n = grid()
    fresh,_ = near_old()
    f = country()
    more = 9*(fbm(x,n,520,81)-.42)+5*(fbm(x,n,190,82)-.5)
    # Downs between the farms and Chum's Toll: long backs with dry hollows.
    more += 13*hill(x,n,3040,4360,330,300)+9*hill(x,n,3560,4180,260,330)+7*hill(x,n,2830,3560,300,230)
    more += 10*hill(x,n,3380,3080,330,260)
    # The moor climbs in steps to the north-west and looks out over the sea.
    more += 24*hill(x,n,2700,6980,620,420)+12*hill(x,n,3280,6700,300,330)+16*hill(x,n,2160,6900,260,330)
    more += 11*ease(.55,.8,fbm(x,n,260,83))*f["heath"]
    # Knolls and gullies through the southern wood.
    more += 9*(fbm(x,n,240,84)-.35)*ease(1900,1500,n)
    # The foot of the Blackspruce rolls before it climbs.
    more += 8*(fbm(x,n,230,85)-.4)*ease(5150,5500,x)
    more *= 1-.93*f["marsh"]
    out = z+more*fresh
    _,signed = walkable()
    # Past the border the land climbs out of reach. Northward and eastward it
    # rears up; to the south it only swells, so the camera never meets it.
    past = np.clip(-signed,0,400)
    rise = np.where(x>5600,34,np.where(n>6300,27,15))*(.7+.6*fbm(x,n,310,86))
    out = out+rise*(1-np.exp(-past/62))*fresh*ease(0,30,past)
    for a,b,level,r0,r1 in LEVEL:
        t = ease(r0,r1,np.hypot(x-a,n-b))
        out = level+(out-level)*t
    out = np.maximum(out,.15*fresh)
    # Banks and beaches meet the water level.
    shore = ease(12,120,distance)
    return np.where(fresh>0,z*(1-fresh)+out*shore*fresh,z)


def bare_rock():
    """Where the mountains stand above the trees: the eastern range only."""
    x,n = grid()
    line = 5620+(fbm(x,n,260,91)-.5)*300
    roads = Image.new("L",(COLS,ROWS))
    draw = ImageDraw.Draw(roads)
    for points,_ in ROADS+TRAILS:
        draw.line([(a/CELL,b/CELL) for a,b in points],fill=1,width=3)
    away = distance_transform_edt(np.asarray(roads)==0)*CELL>60
    return away & (x>line) & (n>1000+(fbm(x,n,200,92)-.5)*260) & (n<5650+(fbm(x,n,200,93)-.5)*300)


def biome_picture():
    """What the ground, the undergrowth and the sounds read (world/biome.png):
    red leaf litter, green needles, blue marsh, alpha heath, 8 m a pixel."""
    f = country()
    x,n = grid()
    broad,spruce = f["broad"],f["spruce"]
    # The first corner's own stands (build_world.py WOODS).
    from build_world import WOODS
    stand = np.zeros((ROWS,COLS))
    for e,y,w,h in WOODS:
        stand = np.maximum(stand,np.exp(-((x-e)/w)**2-((n-y)/h)**2))
    fresh,_ = near_old()
    stand *= 1-fresh
    leafy = (n>2750)&(n<3800)
    broad = np.maximum(broad*fresh,stand*np.where(leafy,.95,.35))
    spruce = np.maximum(spruce*fresh,stand*np.where(leafy,.2,.85))
    layers = np.stack([broad,spruce,f["marsh"],np.maximum(f["heath"],.55*f["felled"])],-1)
    layers = np.stack([gaussian_filter(layers[...,k],1.1) for k in range(4)],-1)
    return Image.fromarray(np.uint8(np.clip(layers[::-1],0,1)*255),"RGBA")


def sample(field,x,n):
    return float(field[min(max(int(n//CELL),0),ROWS-1),min(max(int(x//CELL),0),COLS-1)])


def length(points):
    return sum(math.dist(a,b) for a,b in zip(points,points[1:]))
