"""Penobay geography, in east/north metres. Draw once, then cut at tile seams.
Requires Pillow, numpy and scipy. The canvas here has south at row zero.
"""
import math

import numpy as np
from PIL import Image, ImageDraw
from scipy.interpolate import PchipInterpolator, CubicSpline
from scipy.ndimage import distance_transform_edt, map_coordinates

GRASS, EARTH, COBBLES, SAND, WATER, CLIFF = range(6)
PALETTE = [(90,140,50), (140,95,55), (160,160,160), (230,210,140), (40,80,200), (60,55,50)]
WIDTH, HEIGHT = 6912, 8448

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
    # WendFord is on a separate floodplain. Keep the 35 m narrows straight
    # across the concealed way, with broad reed-fringed pools on either side.
    channel(draw,[(2108,3820,74),(2064,3795,63),(2040,3756,47),(2039,3720,35),
                  (2041,3690,42),(2093,3620,66),(2090,3510,54),(2145,3380,65),
                  (2100,3270,83),(2130,3120,62),(2190,3050,103),(2180,2920,99)])
    for pts in [[(2240,3110),(2290,3140),(2400,3030),(2330,3000),(2300,3065)],
                [(1960,3150),(1990,3200),(2060,3150),(1990,3110)],
                [(2220,2870),(2288,2930),(2370,2890),(2320,2830)]]:
        shore(draw,pts)
    # Connected headwaters on the distant canvas. These are not playable tiles.
    channel(draw,[(5120,5780,54),(5360,6300,48),(4990,6880,54),(5400,7350,45),(5680,7870,55)])
    for pts in [
        [(4860,5720),(4910,5910),(5240,5830),(5490,5900),(5450,5670),(5130,5710)],
        [(5050,6240),(5130,6410),(5380,6480),(5620,6340),(5470,6080),(5260,6160)],
        [(4870,6750),(4800,6980),(4980,7070),(5170,6930),(5110,6760)],
        [(5230,7270),(5320,7440),(5560,7490),(5590,7320),(5400,7220)],
        [(5540,7790),(5390,7970),(4890,8160),(5200,8150),(5460,8110),(5620,8310),
         (5710,8080),(5940,7950),(6360,8250),(6180,7950),(5820,7830),(5660,7650)],
        [(4020,1850),(4240,2200),(4500,2140),(4310,1850),(4480,1570),(4260,1430),(4200,1690)]
    ]:
        shore(draw,pts)
    channel(draw,[(4660,2140,65),(4540,1920,76),(4600,1640,48),(4800,1470,64)])
    return mask


def ease(a,b,v):
    t = np.clip((v-a)/(b-a),0,1)
    return t*t*(3-2*t)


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
    return np.round(np.clip(z,0,63)*65535/64).astype(np.uint16)


class Landscape:
    def __init__(self, roads, keys):
        water = water_mask()
        self.height = relief(water)
        self.posts = self.height.astype(float)*(64/65535)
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
        for x,y in [(1510,4370),(1740,4620),(1520,3450),(1750,3210)]:
            oval(draw,x,y,12,EARTH)
            oval(crops,x,y,19,0)
        for x,y in [(1640,4945),(1652,4952),(1665,4938),(1810,4960),
                    (1825,4950),(1838,4966),(1846,2946)]:
            oval(draw,x,y,5,EARTH)
            oval(crops,x,y,6,0)
        # Rocky arms of the cove, with the path entering from the northeast.
        for line in [[(890,2007),(918,1999),(946,2010),(954,2043)],
                     [(900,2072),(920,2081),(939,2073)]]:
            path(draw,line,5,CLIFF)
        # Distant mountain silhouettes rather than a rectangular cliff wall.
        peaks = Image.fromarray(np.uint8((self.posts>39) & (np.arange(WIDTH//8)*8>5150))*255).resize((WIDTH,HEIGHT),0)
        self.ground.paste(CLIFF,mask=peaks)
        wet = water.point(lambda k: 255 if k else 0)
        self.ground.paste(WATER,mask=wet)
        self.macro = self.ground.resize((WIDTH//4,HEIGHT//4),0)
        # Stage limits are collision only on authored tiles. Never dam a river.
        for gx,gy in keys:
            x,y = gx*192,gy*192
            for dx,dy in [(0,1),(0,-1),(1,0),(-1,0)]:
                if (gx+dx,gy+dy) not in keys:
                    draw.rectangle((x+max(dx,0)*177,y+max(dy,0)*177,
                                    x+191+min(dx,0)*177,y+191+min(dy,0)*177),fill=CLIFF)
        for box in [(2418,1750,2688,5150),(1980,5070,2688,5400),
                    (1880,1700,2688,2640),(768,6480,2112,6528),(384,1728,2688,1870)]:
            draw.rectangle(box,fill=CLIFF)
        self.ground.paste(WATER,mask=wet)
        self.crops.paste(0,mask=wet)

    def elevation(self,x,n):
        # Match Ground.relief_at's cubic B-spline without prefiltering.
        return map_coordinates(self.posts,[[n/8-.5],[x/8-.5]],prefilter=False,mode="nearest")[0]

    @staticmethod
    def rgb(image):
        return Image.fromarray(np.array(PALETTE,dtype=np.uint8)[np.asarray(image)[::-1]])

    def tile(self,gx,gy):
        x,y = gx*192,gy*192
        return self.rgb(self.ground.crop((x,y,x+192,y+192)))

    def save(self,world):
        macro = self.rgb(self.macro)
        macro.save(world/"macro_ground.png")
        z = self.height[::-1]
        Image.fromarray(np.stack([z>>8,z&255,z>>8],axis=2).astype(np.uint8)).save(world/"relief.png")
        self.crops.crop((1152,2688,2112,4992)).transpose(Image.Transpose.FLIP_TOP_BOTTOM).save(world/"crops.png")
        return macro
