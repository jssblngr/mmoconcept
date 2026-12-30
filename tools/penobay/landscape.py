"""Penobay geography, in east/north metres. Draw once, then cut at tile seams.
Requires Pillow, numpy and scipy. The canvas here has south at row zero.
"""
import math

import numpy as np
from PIL import Image, ImageDraw
from scipy.interpolate import PchipInterpolator, CubicSpline
from scipy.ndimage import binary_closing, binary_dilation, distance_transform_edt, map_coordinates

if __package__:
    from . import banks, deep, frontier, refuge, upper
else:
    import banks
    import deep
    import frontier
    import refuge
    import upper

GRASS, EARTH, COBBLES, SAND, WATER, CLIFF = range(6)
PALETTE = [(90,140,50), (140,95,55), (160,160,160), (230,210,140), (40,80,200), (60,55,50)]
WIDTH, HEIGHT = frontier.WIDTH, frontier.HEIGHT

# Trace the major capes first. The narrow beach at the pier and the
# LowTide landing are survey points, kept independent of shore roughness.
COAST = [
    (0,750),(580,960),(910,865),(1220,1030),(1570,807),(1710,733),
    (1850,790),(1950,887),(2005,894),(2038,884),(2070,901),(2150,1025),
    (2280,1072),(2380,978),(2470,962),(2570,825),(2650,812),(2800,917),
    (2890,984),(3020,866),(3160,898),(3270,1010),(3390,1160),(3460,1110),
    (3530,1170),(3600,1100),(3670,1080),(3720,1165),(3800,1280),
    (3900,1319),(3960,1310),(4030,1248),(4110,1100),(4170,977),
    (4224,986),(4300,922),(4440,1010),(4550,1055),(4640,1042),
    (4790,894),(4880,876),(4990,820),(5100,869),(5180,835),(5320,953),
    (5480,928),(5690,843),(5790,881),(5880,938),(6040,977),
    (6190,1045),(6360,1350),(6480,1570),(6710,1780),(6890,1940),
    (7000,1910),(7280,2270),(7520,2190),(7960,2470),(8448,2650),
    (9100,2570),(9900,2880),(10752,2760),
]
# Gentle bends with distinctly different widths at confluences and narrows.
AROO = [(1600,5920,254),(1790,5730,219),(1970,5650,231),(2150,5480,192),
        (2460,5360,204),(2780,5330,186),(3070,5280,168),(3260,5180,174),
        (3400,4820,205),(3650,4550,176),(4290,4340,218),(4610,4140,216),
        (4750,3840,185),(4660,3560,204),(4730,3300,220),(5040,2920,194),
        (5110,2570,212),(4930,2200,236),(4650,1750,285),(4800,1470,236),
        (5140,1300,207),(5460,960,254),(5570,540,216),(5910,-70,292)]
JONN = [(5130,5780,128),(5050,5550,134),(5130,5290,144),
        (4990,5060,131),(4670,4840,149),(4510,4600,157),(4290,4340,167)]
# Boulders standing in the rivers, where the current is quick (0.45). water.py
# splits the current round them. The concealed ford at 3720 north stays clear.
# x, n, radius, prop
RAPIDS = [
    (2031,3776,2.2,"mossy_rock_b"),(2042,3771,1.7,"pitted_boulder"),(2026,3767,1.6,"mossy_rock_e"),
    (2036,3761,2.4,"pitted_boulder"),
    (2030,3689,1.7,"pitted_boulder"),(2040,3682,2.3,"mossy_rock_b"),(2033,3675,1.6,"mossy_rock_e"),
    (2046,3669,1.9,"pitted_boulder"),(2036,3664,2.4,"mossy_rock_b"),(2042,3656,1.7,"mossy_rock_e"),
    (2053,3647,2.0,"pitted_boulder"),(2070,3553,2.1,"mossy_rock_b"),(2082,3546,1.7,"pitted_boulder"),
    (2073,3537,2.5,"mossy_rock_b"),(2091,3539,1.8,"mossy_rock_e"),
]
# Every field in South Farms is sown but one (0.105): somebody lies asleep under it. It
# is one of FIELDS all the same, so that the hedges stand round it and no tree in it.
# FALLOW is where the hump in it stands (game/data/fallow.json has it too).
FALLOW_FIELD = [(1597,3450),(1703,3422),(1742,3314),(1648,3292)]
FALLOW = (1668,3378)
LONG_GRASS = 4               # in crops.png (game/world/harvest.gd LONG)
# Field corners follow the farm lanes. Opposite sides need not be parallel.
# The first edge sets the plough direction.
FIELDS = [
    [(1360,4330),(1504,4260),(1532,4326),(1434,4420)],
    [(1542,4276),(1628,4247),(1660,4332),(1577,4330)],
    [(1664,4325),(1650,4228),(1800,4262),(1767,4341)],
    [(1430,4438),(1587,4412),(1647,4520),(1485,4570)],
    [(1494,4589),(1652,4540),(1722,4657),(1574,4712)],
    [(1611,4390),(1755,4374),(1830,4477),(1677,4524)],
    [(1704,4552),(1836,4501),(1894,4561),(1880,4660),(1772,4648)],
    [(1592,4723),(1732,4676),(1814,4775),(1681,4845)],
    [(1424,4660),(1531,4733),(1608,4853),(1478,4820)],
    [(1428,3540),(1375,3642),(1456,3670),(1504,3553)],
    [(1524,3554),(1498,3658),(1615,3701),(1671,3596)],
    [(1572,3496),(1535,3540),(1681,3582),(1747,3454)],
    [(1388,3417),(1497,3468),(1541,3361),(1433,3300)],
    [(1462,3498),(1351,3600),(1288,3517),(1369,3426)],
    [(1564,3454),(1607,3352),(1557,3308),(1532,3376)],
    [(1597,3450),(1703,3422),(1742,3314),(1648,3292)],
    [(1717,3424),(1804,3403),(1873,3233),(1770,3299)],
    [(1444,3283),(1619,3361),(1655,3236),(1492,3176)],
    [(1506,3158),(1657,3213),(1719,3087),(1569,3020)],
    [(1696,3231),(1780,3268),(1854,3101),(1766,3072)],
    [(1577,3003),(1738,3072),(1802,2971),(1650,2917)],
    [(1794,3056),(1886,3091),(1894,2986),(1856,2972)],
    [(1690,2909),(1817,2953),(1861,2894),(1754,2837)],
]


# Sea cliffs at the three high viewpoints (0.44). The fixed camera looks thirty
# degrees west of north, so only a face turned to the south or east is ever
# seen, and the brink you stand on hides whatever lies closer than about a
# hundred metres. Two headlands therefore hook round a cove: you stand at its
# head and see the whole of the far wall, with the open sea beyond.
#   edge  the line where the drop is halfway, land on its right hand
#   sea   closes the outline round the low ground at the foot
#   tops  (x, n, height, reach) the land rises to at least this near the edge
#   low   height of the ground at the foot
#   land, cove  ground added to the sea, then water let into the land
#   stacks (x, n, radius, height) of rock left standing offshore
#   view  where to stand, kept clear of trees
CLIFFS = [
    dict(view=(1030,4312),low=1.2,
         edge=[(1006,4196),(988,4222),(976,4252),(956,4290),(944,4322),(936,4355),
               (931,4390),(934,4420),(944,4445),(962,4464),(984,4474),(1003,4476),
               (1010,4466),(1004,4455),(988,4446),(972,4432),(963,4412),(966,4388),
               (976,4366),(992,4348),(1010,4335),(1026,4329),(1041,4328),(1051,4343),
               (1055,4372),(1062,4402),(1075,4430),(1096,4456)],
         sea=[(1070,4530),(890,4530),(880,4200)],
         tops=[(1056,4296,32,95),(956,4356,25,76),(956,4428,20,62),(990,4464,17,46)],
         land=[(934,4310),(925,4350),(920,4390),(923,4425),(935,4454),(957,4475),
               (984,4485),(1009,4487),(1021,4469),(1012,4450),(990,4420),(990,4360)],
         cove=[(1026,4458),(1037,4432),(1046,4398),(1043,4366),(1035,4343),(1024,4342),
               (1008,4350),(990,4364),(979,4384),(975,4404),(983,4422),(998,4436),
               (1014,4448)],
         stacks=[(1021,4493,8,15),(1011,4507,5,8)]),
    dict(view=(907,5156),low=1.2,
         edge=[(925,5062),(910,5092),(892,5122),(866,5143),(845,5163),(830,5188),
               (821,5220),(820,5248),(832,5272),(854,5284),(876,5288),(886,5279),
               (880,5268),(862,5259),(853,5244),(854,5222),(862,5204),(872,5188),
               (886,5177),(898,5171),(912,5172),(921,5190),(929,5212),(946,5234),
               (972,5258)],
         sea=[(960,5340),(790,5340),(790,5060)],
         tops=[(934,5160,25,85),(858,5184,19,56),(836,5236,16,54),(862,5276,14,40)],
         land=[(848,5138),(831,5157),(818,5184),(808,5220),(810,5252),(823,5279),
               (850,5294),(878,5299),(898,5282),(889,5262),(866,5236),(872,5200)],
         cove=[(905,5276),(921,5248),(914,5212),(908,5188),(899,5183),(886,5188),
               (871,5202),(863,5222),(864,5238),(873,5249),(892,5261)],
         stacks=[(897,5304,8,13),(888,5317,5,7)]),
    # The third looks down on the smugglers' fire instead of across a cove.
    dict(view=(1033,1994),low=3.0,
         edge=[(958,1884),(952,1920),(953,1960),(962,1995),(973,2026),(985,2046),
               (999,2045),(1011,2028),(1021,2011),(1035,2004),(1050,2012),(1061,2032),
               (1077,2054),(1104,2074),(1136,2086)],
         sea=[(1110,2150),(1010,2110),(960,2085),(880,2085),(880,1884)],
         tops=[(1050,1984,33,95),(980,2010,27,50)],
         land=None,cove=None,
         stacks=[(941,2172,10,15),(920,2198,6,8)]),
]


def oval(draw, x, y, r, color):
    draw.ellipse((x-r,y-r,x+r,y+r), fill=color)


def path(draw, points, radius, color):
    draw.line(points, fill=color, width=max(1,round(2*radius)), joint="curve")
    for x,y in points:
        oval(draw,x,y,radius,color)


def channel(draw, controls):
    pts = np.asarray(controls)
    t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts[:,:2],axis=0),axis=1))]
    for x,y,w in CubicSpline(t,pts)(np.arange(0,t[-1],4)):
        oval(draw,x,y,w/2,1)


def shore(draw, points, wet=True):
    # Smooth closed outlines with small outcrops at the scale of a walk.
    pts = np.asarray(points + points[:1])
    t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]
    p = np.arange(0,t[-1],3)
    curve = CubicSpline(t,pts,bc_type="periodic")(p)
    curve += 1.6*np.sin(curve[:,::-1]/9)
    draw.polygon(list(map(tuple,curve)),fill=int(wet))


def water_mask():
    mask = Image.new("L",(WIDTH,HEIGHT))
    draw = ImageDraw.Draw(mask)
    n = np.arange(HEIGHT)
    x = PchipInterpolator(*zip(*COAST))(n)
    detail = 12*np.sin(n/32)+6*np.sin(n/13)+2*np.sin(n/4.7)
    x += detail*np.minimum(1,np.minimum(abs(n-3930)/80,abs(n-2038)/48))
    draw.polygon([(0,0),*zip(x,n),(0,HEIGHT)],fill=1)
    # Moonpool's northern breach, western hook, east arm and southern spit.
    shore(draw,[(895,6180),(1150,6240),(1320,6380),(1560,6344),(1730,6280),
                (1810,6100),(1740,5930),(1570,5820),(1514,5920),(1476,6017),
                (1440,6005),(1404,6017),(1330,5844),(1210,5780),(1070,5890),
                (1040,6070)])
    channel(draw,AROO)
    channel(draw,JONN)
    shore(draw,[(1410,6039),(1470,6040),(1530,6100),(1500,6170),(1430,6200),
                (1360,6150),(1366,6090)],False)
    shore(draw,[(984,6165),(1010,6230),(1130,6282),(1080,6210)],False)
    for x,y,r in [(1620,5840,22),(1663,5810,15),(1715,5798,9),(1683,5875,11)]:
        oval(draw,x,y,r,0)
    shore(draw,[(861,2038),(824,2081),(766,2105),(698,2064),(685,2013),
                (745,1981),(816,2001)],False)
    for x,y,r in [(822,1963,9),(675,2080,10),(719,2114,7),(849,1985,5)]:
        oval(draw,x,y,r,0)
    for site in CLIFFS:
        if site["cove"]:
            shore(draw,site["land"],False)
            shore(draw,site["cove"])
    # WendFord is on a separate floodplain. Keep the 35 m narrows straight
    # across the concealed way, with broad reed-fringed pools on either side.
    channel(draw,[(2108,3820,74),(2064,3795,63),(2040,3756,47),(2039,3720,35),
                  (2041,3690,42),(2093,3620,66),(2090,3510,54),(2145,3380,65),
                  (2100,3270,83),(2130,3120,62),(2190,3050,103),(2180,2920,99)])
    for pts in [[(2240,3110),(2290,3140),(2400,3030),(2330,3000),(2300,3065)],
                [(1960,3150),(1990,3200),(2060,3150),(1990,3110)],
                [(2220,2870),(2288,2930),(2370,2890),(2320,2830)]]:
        shore(draw,pts)
    frontier.lakes(draw,channel)
    # The still water round Tamarak.
    shore(draw,[(4020,1850),(4240,2200),(4500,2140),(4310,1850),(4480,1570),(4260,1430),(4200,1690)])
    channel(draw,[(4660,2140,65),(4540,1920,76),(4600,1640,48),(4800,1470,64)])
    for x,y,w,h in frontier.BARS:
        shore(draw,[(x+w*math.cos(a*math.tau/9),y+h*math.sin(a*math.tau/9)) for a in range(9)],False)
    frontier.pools(lambda x,y,r: oval(draw,x,y,r,1))
    return mask


def ease(a,b,v):
    t = np.clip((v-a)/(b-a),0,1)
    return t*t*(3-2*t)


def sculpt(z, x, n):
    """Cut the sea cliffs. Returns the land with its drops, the same land as
    if it ran on level past each edge, and how far each post is inside."""
    level = z.copy()
    for site in CLIFFS:
        e = np.asarray(site["edge"],float)
        lo = np.minimum(e.min(0),np.min(site["sea"],axis=0))-120
        hi = np.maximum(e.max(0),np.max(site["sea"],axis=0))+120
        box = (slice(max(int(lo[1]//8),0),int(hi[1]//8)),slice(max(int(lo[0]//8),0),int(hi[0]//8)))
        bx,bn = x[box],n[box]
        # The foot: everything on the seaward side of the edge.
        foot = Image.new("L",bx.shape[::-1])
        ImageDraw.Draw(foot).polygon([((a-bx[0,0])/8,(b-bn[0,0])/8) for a,b in site["edge"]+site["sea"]],fill=1)
        foot = np.asarray(foot)>0
        back = distance_transform_edt(~foot)*8
        # The drop dies away toward each end of the edge.
        w = 1.
        for a,b in (e[0],e[-1]):
            w = w*ease(6,58,np.hypot(bx-a,bn-b))
        high = z[box].copy()
        for a,b,top,reach in site["tops"]:
            near = 1-ease(.45,1,np.hypot(bx-a,bn-b)/reach)
            high += np.maximum(top-high,0)*near*w
        level[box] = high
        low = np.minimum(z[box],site["low"])
        z[box] = np.where(foot,high+(low-high)*w,high)
    return level


def relief(water):
    # Eight metre posts. Distance to the actual water mask rounds spurs
    # around inlets and keeps the whole navigable shoreline at sea level.
    n,x = np.mgrid[4:HEIGHT:8,4:WIDTH:8].astype(float)
    distance = distance_transform_edt(np.asarray(water)[4::8,4::8]==0)*8
    def hill(e,y,w,h):
        return np.exp(-(((x-e)/w)**2+((n-y)/h)**2))

    z = 9 + 2.2*np.sin(x/167)*np.sin(n/126) + 1.5*np.sin((n+x)/87)
    z += 2.4*np.cos((x-.6*n)/213) + .75*np.sin(n/42)*np.sin(x/55)
    # A ridge shelters North Farms. The stone circle looks across the basin.
    z += 28*hill(1455,5260,245,213) + 18*hill(1120,5170,167,172)
    z += 19*hill(1760,5090,200,125) + 12*hill(1330,4870,172,180)
    z += 16*hill(994,4400,184,211) + 10*hill(2000,4480,220,340)
    z += 14*hill(1140,3270,124,222) + 13*hill(1280,3090,205,267)
    z += 22*hill(1340,2350,310,210) + 26*hill(1130,1950,209,202)
    z += 12*hill(2260,4200,220,174) - 6*hill(2080,3190,380,420)
    z += 26*hill(3850,6750,1100,1150)
    for j in range(10):
        z += 39*hill(5930+260*math.sin(j*1.6),1080+j*493,320,330)
    z *= .23+.77*ease(100,450,np.hypot(x-4320,n-1740))
    # Windward cliffs rise quickly. Lee shores and the farm roads stay gentle.
    cliffs = np.clip(hill(1070,4224,200,150)+hill(948,2790,242,250)
                     +hill(865,4990,240,400)+hill(925,2240,162,160),0,1)
    z = (z+12*cliffs)*ease(15,174-101*cliffs,distance)
    village = np.hypot(x-1440,n-3936)
    t = ease(45,130,village)
    z = z*t + (4+(x-1440)*.015)*(1-t)*ease(14,52,distance)
    meadow = np.hypot(np.maximum(abs(x-1655)-36,0),np.maximum(abs(n-3995)-72,0))
    z = 7+(z-7)*ease(0,65,meadow)
    # A level threshing green below the last field, where the starter pair roams.
    z = 12+(z-12)*ease(35,105,np.hypot(x-1680,n-2910))
    z += 5*hill(767,2040,37,39)*ease(9,40,distance)
    z += 8*hill(1445,6125,50,39)*ease(15,55,distance)
    z *= ease(40,85,np.hypot(x-1440,n-6020))
    z *= ease(45,110,np.hypot(x-912,n-2038))
    z = frontier.hills(z,distance)
    level = sculpt(z,x,n)
    return np.round(np.clip(z,0,63)*65535/64).astype(np.uint16),level


class Landscape:
    def __init__(self, roads, keys):
        water = water_mask()
        self.water = water
        self.height,level = relief(water)
        self.posts = self.height.astype(float)*(64/65535)
        self.level = level
        # Mask for client-side crops, cropped to the farm belt in save().
        self.crops = Image.new("L",(WIDTH,HEIGHT))
        crops = ImageDraw.Draw(self.crops)
        self.ground = Image.new("L",(WIDTH,HEIGHT),GRASS)
        draw = ImageDraw.Draw(self.ground)
        # Variable beach depth. Use the same water outlines for sand, land
        # and collision, including the backs of the barrier islands.
        coast = np.asarray(water)[::2,::2]
        distance = distance_transform_edt(1-coast)*2
        y,x = np.ogrid[0:HEIGHT:2,0:WIDTH:2]
        beach = np.where(x<1800,18+6*np.sin(y/64)+4*np.cos(x/55),7)
        sand = Image.fromarray(np.uint8(distance<beach)*255).resize((WIDTH,HEIGHT),0)
        self.ground.paste(SAND, mask=sand)
        for j,pts in enumerate(FIELDS):
            if pts==FALLOW_FIELD:
                crops.polygon(pts,fill=LONG_GRASS)
                crops.line(pts+pts[:1],fill=0,width=5)
                continue
            draw.polygon(pts,fill=EARTH)
            crops.polygon(pts,fill=1+j%3)
            a,b = pts[:2]
            angle = math.atan2(b[1]-a[1],b[0]-a[0])
            if j%2:
                angle += math.pi/2
            # Inset strips leave a headland along each hedge.
            left,bottom = np.min(pts,axis=0)
            right,top = np.max(pts,axis=0)
            v,u = np.mgrid[bottom:top,left:right]
            inside = np.asarray(self.crops.crop((left,bottom,right,top)))
            rows = (u*math.sin(angle)-v*math.cos(angle))%6 < 3.5
            turf = Image.fromarray(np.uint8(rows & (inside>0))*255)
            self.ground.paste(GRASS,(left,bottom,right,top),turf)
            draw.line(pts+pts[:1],fill=GRASS,width=4)
            crops.line(pts+pts[:1],fill=0,width=9)
        for x,y,r,kind in [(1440,3936,22.5,EARTH),(1440,3936,17.5,GRASS),
                           (1440,3936,5.5,COBBLES),(1451,3944,3.5,COBBLES),
                           (1474,3894,6,EARTH),(1471,3966,5,EARTH),(1416,3903,3,COBBLES),
                           (1492,3928,14,EARTH)]:
            oval(draw,x,y,r,kind)
        path(draw,[(1440,3936),(1446,3940),(1451,3944)],1.5,COBBLES)
        for line,r in roads:
            path(draw,line,r,EARTH)
            path(crops,line,r+3,0)
        for line in upper.round_paths():
            path(draw,line,1.1,EARTH)
        for x,y,r,kind in frontier.YARDS:
            oval(draw,x,y,r,kind)
        for x,y,r in refuge.YARDS:
            oval(draw,x,y,r,EARTH)
        for x,y,r in refuge.PAVED:
            oval(draw,x,y,r,COBBLES)
        # Bare earth under the cave, a little inside its knoll's outline.
        for x,y,r in [(1400,4112,14.5),(1390,4111,7),(1410,4112,7),(1410,4118,6.5),(1405,4101,4)]:
            oval(draw,x,y,r,EARTH)
        # And under the hump in the field nobody ploughs.
        for x,y,r in [(0,0,14.5),(-10,-1,7),(10,0,7),(10,6,6.5),(5,-11,4)]:
            oval(draw,FALLOW[0]+x,FALLOW[1]+y,r,EARTH)
            oval(crops,FALLOW[0]+x,FALLOW[1]+y,r+3,0)
        # Trodden clay in and before the mouth of the hive (0.49).
        for x,y,r in [(1752,4968,14.5),(1744,4967,8),(1761,4968,7.5),(1758,4957,5),(1760,4949,5)]:
            oval(draw,x,y,r,EARTH)
        # The knoll with a crack in it: rock all round a hollow no wider than
        # a tunnel, closed to the south by three metres of it.
        rock = [(1836,2953),(1841,2949.5),(1851,2949.5),(1856.5,2953),(1857,2963),(1853,2971),(1846,2973.5),(1839,2971),(1835.5,2963)]
        draw.polygon(rock,fill=CLIFF)
        draw.rectangle((1844,2953,1847,2968),fill=EARTH)
        for x,y in [(1510,4370),(1740,4620),(1520,3450),(1750,3210)]:
            oval(draw,x,y,12,EARTH)
            oval(crops,x,y,19,0)
        for x,y in [(1640,4945),(1652,4952),(1665,4938),(1810,4960),
                    (1825,4950),(1838,4966),(1859,2951)]:
            oval(draw,x,y,5,EARTH)
            oval(crops,x,y,6,0)
        # Rocky arms of the cove, with the path entering from the northeast.
        for line in [[(890,2007),(918,1999),(946,2010),(954,2043)],
                     [(900,2072),(920,2081),(939,2073)]]:
            path(draw,line,5,CLIFF)
        # Fine height for the tile pictures: 255 is four metres. Only the sea
        # cliffs use it, to keep a crisp lip on ground eight metres coarse.
        self.detail = np.zeros((HEIGHT,WIDTH),np.uint8)
        self.verges = []
        for site in CLIFFS:
            self.face(site,draw)
        deep.press(self.detail)
        # Distant mountain silhouettes rather than a rectangular cliff wall.
        peaks = Image.fromarray(np.uint8((self.posts>39) & frontier.bare_rock())*255).resize((WIDTH,HEIGHT),0)
        self.ground.paste(CLIFF,mask=peaks)
        wet = water.point(lambda k: 255 if k else 0)
        self.ground.paste(WATER,mask=wet)
        self.macro = self.ground.resize((WIDTH//4,HEIGHT//4),0)
        # Past the border the land is broken rock and tangle, along a line that
        # wanders. The regional picture keeps its turf, so the woods and hills
        # beyond still look like woods and hills from a distance.
        _,signed = frontier.walkable()
        fresh,_ = frontier.near_old()
        signed = np.where(fresh>0,signed,40.).astype(np.float32)
        line = np.asarray(Image.fromarray(signed).resize((WIDTH,HEIGHT),Image.Resampling.BILINEAR))
        row,col = np.mgrid[0:HEIGHT,0:WIDTH].astype(np.float32)
        ragged = 3.2*np.sin(col/6.1+1.9*np.sin(row/8.3))+2.6*np.sin(row/5.2+2*np.sin(col/11.))
        self.ground.paste(CLIFF,mask=Image.fromarray(np.uint8(line+ragged<0)*255))
        del row,col,line,ragged
        # Whatever a tile's edge does, nobody walks off the last one.
        for gx,gy in keys:
            x,y = gx*192,gy*192
            for dx,dy in [(0,1),(0,-1),(1,0),(-1,0)]:
                if (gx+dx,gy+dy) not in keys:
                    draw.rectangle((x+max(dx,0)*177,y+max(dy,0)*177,
                                    x+191+min(dx,0)*177,y+191+min(dy,0)*177),fill=CLIFF)
        self.ground.paste(WATER,mask=wet)
        banks.sculpt(self.ground,self.detail,water,(GRASS,SAND,WATER,CLIFF))
        deep.tidy(self.ground,CLIFF)
        self.crops.paste(0,mask=wet)

    def spline(self,posts,x,n):
        return map_coordinates(posts,[n/8-.5,x/8-.5],prefilter=False,mode="nearest")

    def face(self,site,draw):
        """Paint the steep ground as cliff, which nobody can walk on, and
        carry the turf level right up to a ragged brink."""
        pts = np.asarray(site["edge"]+site["sea"])
        x0,n0 = np.round(pts.min(0)-70)
        x1,n1 = pts.max(0)+70
        n,x = np.mgrid[n0:n1,x0:x1].astype(float)+.5
        now = self.spline(self.posts,x,n)
        flat = self.spline(self.level,x,n)
        gn,gx = np.gradient(now)
        steep = np.hypot(gn,gx)
        drop = flat-now
        # Slow and quick wander, so the brink is bitten rather than drawn.
        ragged = np.sin(x/5.3+1.7*np.sin(n/7.1))+np.sin(n/4.1+2.1*np.sin(x/9.7))+.7*np.sin(x/1.9+n/2.3)
        held = np.clip(3.35+.32*ragged,0,3.95)
        # Only the land side of the edge is turf: the foot keeps its own slope.
        foot = Image.new("L",x.shape[::-1])
        ImageDraw.Draw(foot).polygon([(a-x0,b-n0) for a,b in pts],fill=1)
        turf = (drop<held) & (np.asarray(foot)==0)
        cliff = ~turf & (steep>.55)
        # No stray crumbs: a pixel follows most of its neighbours.
        around = sum(np.roll(np.roll(cliff,i,0),j,1).astype(int) for i in (-1,0,1) for j in (-1,0,1))
        cliff = around>=5
        # The camera stands back to the south-east, looking down at thirty-four
        # degrees. Close under a cliff to that side it would be inside the
        # rock, so ground it cannot see is broken rock too: nobody walks where
        # they would lose sight of themselves.
        tall = np.maximum(now,np.where(turf,flat,now))
        blind = np.zeros(now.shape,bool)
        for turn in (0,30,45):
            for d in range(4,40,3):
                dx = round(d*math.sin(math.radians(turn)))
                dn = round(-d*math.cos(math.radians(turn)))
                other = np.full(now.shape,-99.)
                other[-dn:,:other.shape[1]-dx] = tall[:tall.shape[0]+dn,dx:]
                blind |= other>tall+.2+d*math.tan(math.radians(34))
        kept = np.asarray(self.ground.crop((int(x0),int(n0),int(x0)+x.shape[1],int(n0)+x.shape[0])))
        blind = binary_closing(blind,iterations=4) & (kept!=WATER)
        cliff |= blind
        # Where such ground meets open ground, for fallen blocks to mark it.
        verge = blind & binary_dilation(~cliff & (kept!=WATER) & ~turf,iterations=2)
        self.verges.append([(x0+i+.5,n0+j+.5) for j,i in np.argwhere(verge)])
        # Ledges and gullies on the face itself, up to about two metres.
        ledge = (now/4.6+.35*np.sin(x/6)+.35*np.sin(n/7))%1
        gully = .5+.5*np.sin(x/2.7+1.3*np.sin(n/3.9))*np.sin(n/3.1+1.1*np.sin(x/5.1))
        rough = np.where(ledge<.5,ledge*2.4,(1-ledge)*2.4)*(.35+.65*gully)+1.1*gully
        lift = np.where(cliff,np.clip(rough-1.4,-1.4,2)*ease(0,.6,steep),0)
        lift = np.where(~cliff & turf,np.clip(drop,0,4),lift)
        box = (slice(int(n0),int(n0)+x.shape[0]),slice(int(x0),int(x0)+x.shape[1]))
        self.detail[box] = np.maximum(self.detail[box],np.round(np.clip(lift,0,4)*255/4).astype(np.uint8))
        # The beach was laid by distance from the water. Up here it is turf.
        kinds = np.asarray(self.ground.crop((int(x0),int(n0),int(x0)+x.shape[1],int(n0)+x.shape[0])))
        high = (kinds==SAND) & (now>4.5)
        self.ground.paste(GRASS,(int(x0),int(n0)),Image.fromarray(np.uint8(high)*255))
        self.ground.paste(CLIFF,(int(x0),int(n0)),Image.fromarray(np.uint8(cliff)*255))

    def elevation(self,x,n):
        # Match Ground.relief_at's cubic B-spline without prefiltering.
        return map_coordinates(self.posts,[[n/8-.5],[x/8-.5]],prefilter=False,mode="nearest")[0]+self.detail[int(n),int(x)]*(4/255)

    @staticmethod
    def rgb(image):
        return Image.fromarray(np.array(PALETTE,dtype=np.uint8)[np.asarray(image)[::-1]])

    def tile(self,gx,gy):
        x,y = gx*192,gy*192
        return self.rgb(self.ground.crop((x,y,x+192,y+192)))

    def tile_height(self,gx,gy):
        x,y = gx*192,gy*192
        return Image.fromarray(self.detail[y:y+192,x:x+192][::-1]).convert("RGB")

    def save(self,world):
        macro = self.rgb(self.macro)
        macro.save(world/"macro_ground.png")
        z = self.height[::-1]
        Image.fromarray(np.stack([z>>8,z&255,z>>8],axis=2).astype(np.uint8)).save(world/"relief.png")
        frontier.biome_picture().save(world/"biome.png",optimize=True)
        banks.stony().save(world/"shingle.png",optimize=True)
        self.crops.crop((1152,2688,2112,4992)).transpose(Image.Transpose.FLIP_TOP_BOTTOM).save(world/"crops.png")
        return macro
