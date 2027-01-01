"""What people have built past the old frontier (0.48), and what they left.

Three settlements ten minutes and more from Pebblewick and from each other,
the crossings on the way, and something to come upon every two minutes or so
along the roads between. frontier.py holds the lie of the land.

place(prop, marker, land, water) is called by build_world.py.
"""
import math
import random

import numpy as np

if __package__:
    from . import frontier, wilds
else:
    import frontier, wilds

TILE = 192


def place(prop, marker, land, water):
    wet = np.asarray(water)

    def p(what, e, n, yaw=0., size=1., name=None, y=None, **extras):
        prop(f"res://props/{wilds.model(what)}.tscn", e, n, yaw, size, name, y, extras or None)

    def soft(what, e, n, yaw=0., size=1.):
        p(what, e, n, yaw, size, walk_through=True)

    def someone(who, name, e, n):
        marker("resident", e, n, name, 0, {"resident":who})

    def region(which, *points):
        for k,(e,n) in enumerate(points):
            marker("region", e, n, f"Reg{which.title().replace('_','')}{k+1}", 0, {"region":which})

    def spring(e, n, name):
        """A font: somewhere to rest, and where the fallen of this country wake."""
        marker("font", e, n, name, extras={"raised_basin":True})
        p("village/fountain", e, n, 0, 1., name+"Basin", walk_through=True)

    def deck(name, n, e0, e1, width, style, y=None):
        """A straight crossing due east, cut at tile seams and every 48 m. Always
        on whole metres: a joint in the middle of one leaves it open water."""
        cuts = [float(e0)]
        while cuts[-1]<e1-.01:
            here = cuts[-1]
            seam = (math.floor(here/TILE+1e-6)+1)*TILE
            end = min(seam,e1)
            parts = max(1,math.ceil((end-here)/48))
            cuts.append(end if parts==1 else round(here+(end-here)/parts))
        extras = {"width":width}
        if style=="pier":
            extras |= {"above":.55,"posts":2,"ropes":0}
        for k,(a,b) in enumerate(zip(cuts,cuts[1:])):
            p("grey/pier" if style=="pier" else "upper/jam" if style=="jam" else "grey/bridge", (a+b)/2, n, 90, 1., f"{name}{k+1}",
              y if y is not None else (.35 if style in ("pier","jam") else .5), length=math.floor((b-a)*100-3)/100, **extras)

    def along(name, e, n0, n1, width=2.6, y=.35):
        """The same, running north."""
        p("grey/pier", e, (n0+n1)/2, 0, 1., name, y, length=math.floor((n1-n0)*100-3)/100, width=width, above=.55, posts=2, ropes=0)

    def wall(what, e, n, yaw, count, step, size=1.):
        a = math.radians(yaw)
        for i in range(count):
            p(what, e+i*step*math.cos(a), n+i*step*math.sin(a), yaw, size)

    def lamp(e, n):
        p("village/torch", e, n, (e*31+n*17)%360)

    def stones(e, n, count, r, lean=0., size=1.):
        for k in range(count):
            a = k*math.tau/count+lean
            p("rocks/standing_stone_"+"ab"[k%2], e+r*math.cos(a), n+r*math.sin(a), math.degrees(a)+k*23, size*(1+.18*math.sin(k*2.6)))

    def cairn(e, n, size=1.):
        for k,(a,b,s,kind) in enumerate([(0,0,1.,"shale_round"),(1.1,.5,.7,"shale_flat"),(-.8,.9,.6,"shale_round"),(.2,-1.1,.55,"shale_flat")]):
            p("rocks/"+kind, e+a*size, n+b*size, k*77+e%90, s*size)

    def fire(e, n, lit=True, seats=3):
        p("village/lit_campfire" if lit else "village/campfire", e, n, 0, 1.3)
        for k in range(seats):
            a = 1.9+k*1.7
            p("wood/stump_a" if k%2 else "village/stool", e+2.6*math.cos(a), n+2.6*math.sin(a), k*70, .8 if k%2 else 1.1)

    def camp(e, n, tents=2, lit=False, turn=0.):
        fire(e, n, lit)
        for k in range(tents):
            a = math.radians(100+turn+k*62)
            p("village/tent_"+"ab"[k%2], e+6.2*math.cos(a), n+6.2*math.sin(a), math.degrees(a)-90, 1.55)
        p("goods/crate_a", e+4.4, n+1.2, 20, 1.2)
        p("goods/barrel_a", e+4.9, n+2.6, 50, 1.2)

    def timber(e, n, count=3, yaw=0., size=1.4):
        a = math.radians(yaw)
        for i in range(count):
            p("wood/timber_stack", e+i*4.2*math.cos(a), n+i*4.2*math.sin(a), yaw+90, size*.78, number=i%3+1)

    def boards(e, n, yaw=0., number=1, size=1.1):
        p("wood/board_stack", e, n, yaw, size, number=number)

    def ruin(e, n, yaw=0., size=1.):
        a = math.radians(yaw)
        p("ruins/arch", e, n, yaw, size)
        for k,(u,v,s) in enumerate([(-6.5,1.,1.),(6.8,-.6,1.1),(-9.4,-4.2,1.),(8.8,-5.4,.9)]):
            p("walls/drystone", e+u*math.cos(a)-v*math.sin(a), n+u*math.sin(a)+v*math.cos(a), yaw+(0 if k<2 else 90), s*1.2)
        for k in range(5):
            p("rocks/mossy_rock_"+"abcde"[k], e+(k*3.7-7)*math.cos(a+.4), n+(k*3.7-7)*math.sin(a+.4)-5.5, k*71, .8+.1*k)

    def sign(e, n, yaw):
        p("village/signpost", e, n, yaw, 1.35)

    def load(e, n, yaw, size=2.1):
        """A cart drawn up beside the supply road, and what it carries."""
        a = math.radians(yaw)
        p("village/cart", e, n, yaw, size)
        for k,(what,u,v,s) in enumerate([("crate_a",3.2,.5,1.5),("crate_b",4.5,-.3,1.5),("barrel_a",3.9,1.8,1.35),("barrel_b",5.3,1.2,1.35)]):
            p("goods/"+what, e+u*math.cos(a)-v*math.sin(a), n+u*math.sin(a)+v*math.cos(a), yaw+k*67, s)

    # ---------------------------------------------------------------- bridges
    for name,(n,e0,e1,width,style) in frontier.CROSSINGS.items():
        deck(name, n, e0, e1, width, style)

    # ---------------------------------------------------------------- the old roadblocks, long since pulled aside
    p("buildings/palisade_wall", 2408, 3914, 78, 1., "EastFrontierGate")
    p("buildings/palisade_wall", 2405, 3888, 104, 1.)
    p("village/signpost", 2396, 3908.5, -90, 1.2, "EastRoadSign")
    p("wood/log_fallen", 2399, 3888, 15)
    p("wood/log_fallen", 2291, 5063, -40, 1.2, "NEFrontierBarricade")
    p("buildings/palisade_wall", 2316, 5072, -42, 1.)
    p("village/signpost", 2280, 5040, -45, 1.2, "NERoadSign")
    p("buildings/palisade_wall", 2366, 2661, 40, 1.)
    p("village/signpost", 2331, 2694, 45, 1.2, "SERoadSign")
    for k in range(6):
        p("plants/marsh_reeds", 2338+k*4., 2660+(k%2)*5., k*40)

    # ================================================================ CEDARHEARTH
    # A hilltop cleared to the last tree: watchtower, stone ring, sawpits.
    x,n = frontier.CEDARHEARTH
    spring(x, n, "CedarhearthSpring")
    stones(x, n, 5, 7.4, .5, .62)
    p("buildings/tavern", x-12.5, n+31, 6, 1.65, "FelledCrown")
    p("village/picnic_table", x-11, n+20.5, 10, 1.1)
    p("village/picnic_table", x-20, n+18.5, -8, 1.1)
    p("goods/wine_barrel", x-27, n+22.5, 0, 1.3)
    p("buildings/watchtower", x+15, n+38, 12, 1.9, "CedarhearthWatch")
    p("buildings/sawmill", x+54, n+34, 28, 1.5, "CedarhearthSawmill")
    timber(x+40, n+18, 3, 30)
    timber(x+62, n+16, 3, 18)
    p("wood/log_fallen", x+47, n+24, 40, 1.4)
    for e,m,yaw,kind,size in [(-46,24,24,"cabin_log",1.5),(-60,4,38,"cabin_log",1.5),(-48,-20,52,"cottage_c",1.6),
                              (34,46,-6,"cabin_log",1.45),(38,-18,-24,"cabin_log",1.5),(-26,-38,8,"cottage_a",1.55),
                              (24,-46,-16,"cabin_log",1.45),(-34,46,14,"cabin_log",1.4)]:
        p("buildings/"+kind, x+e, n+m, yaw, size)
        p("wood/timber_stack", x+e-5.4, n+m-3.2, yaw+80, 1.1)
        p("wood/stump_a", x+e+4.6, n+m-4.6, e*7%360, .9)
    p("village/market_stall", x+18, n+15, -32, 1.3)
    p("village/cart", x+24, n+7, 70, 1.4)
    p("goods/crate_b", x+15.5, n+18.4, 12, 1.3)
    p("goods/barrel_b", x+21.6, n+18, 40, 1.2)
    p("village/well", x-24, n-12, 0, 1.2)
    p("wood/axe_a", x+44, n+12, 30, 1.6, walk_through=True)
    p("wood/stump_tall", x+43.4, n+11.2, 0, 1.6)
    # A yard that works for its living: log benches facing the spring, a day's
    # splitting half done, cut boards waiting for the cart.
    for deg,r in [(35,11.5),(95,11),(150,11.8),(215,11.2),(325,11.6)]:
        q = math.radians(deg)
        p("wood/log_thin", x+r*math.cos(q), n+r*math.sin(q), 90-deg, 1.25)
        p("wood/stump_b", x+(r+.4)*math.cos(q+.26), n+(r+.4)*math.sin(q+.26), deg*3, .7)
    p("wood/stump_a", x+13.5, n-14.5, 10, 1.35, "ChoppingBlock")
    soft("wood/axe_b", x+13.9, n-13.9, 40, 1.5)
    timber(x+17.5, n-18, 2, -34)
    for e,m,yaw in [(11.6,-16.2,20),(15.4,-13,110),(12.2,-12.6,65),(14.6,-16.8,150)]:
        soft("wood/branches", x+e, n+m, yaw, .8)
    p("village/grindstone", x+8.5, n-18.5, 70, 1.25)
    timber(x-17.5, n+6.5, 2, 78)
    timber(x-18.5, n-2.5, 2, 84)
    p("goods/crate_a", x-15, n+11.5, 24, 1.25)
    p("goods/crate_b", x-16.6, n+12.4, -8, 1.2)
    p("goods/barrel_a", x-14.6, n+13.2, 0, 1.2)
    p("goods/barrel_b", x-21.2, n-10.2, 30, 1.2)
    p("goods/bucket_a", x-22.4, n-9.6, 0, 1.3)
    p("goods/basket_lidded", x+27.6, n+9.4, 50, 1.3)
    p("goods/crate_a", x+27, n+4.6, 74, 1.2)
    p("wood/log_fallen", x-9, n-20, 12, 1.25)
    p("wood/log_fallen", x+1.5, n-21.5, 6, 1.2)
    fire(x-3, n+17.5)
    # The ring the first loggers would not fell round.
    stones(x-80, n-34, 9, 10.5, .2, 1.05)
    fire(x-80, n-34)
    for a in range(20,340,40):
        if a not in (100,260):
            lamp(x+25*math.cos(math.radians(a)), n+25*math.sin(math.radians(a)))
    sign(x+5, n-27, 20)
    sign(x+30, n-9, -60)
    someone("sawyer","Hob",x+31,n+21)
    someone("alewife","Marra",x-15,n+17)
    someone("watchman","Tam",x+11,n+30)
    # The hill all round, a year of stumps deep.
    rng = random.Random(9001)
    for _ in range(330):
        a,r = rng.uniform(0,math.tau),rng.uniform(70,330)
        e,m = x+r*1.15*math.cos(a),n+r*.85*math.sin(a)
        if frontier.sample(FELLED,e,m)<.45 or near_road(e,m,7) or math.hypot(e-x+80,m-n+34)<20:
            continue
        what = rng.choice(["wood/stump_a","wood/stump_b","wood/stump_a","wood/stump_tall","wood/log_fallen","wood/branches","wood/log_thin"])
        p(what, e, m, rng.randrange(360), rng.uniform(.8,1.35))
    for e,m,c,yaw in [(118,-58,4,28),(-128,18,3,64),(70,96,4,-12),(-60,92,3,12),(150,30,3,80),(-30,-96,3,-20)]:
        timber(x+e, n+m, c, yaw)

    # ================================================================ THE LOGGING CAMP on Talon Bend
    x,n = frontier.CAMP
    camp(x, n, 3, True, 10)
    p("buildings/cabin_log", x-22, n+16, 20, 1.5, "CampBunkhouse")
    p("buildings/cabin_log", x-31, n+2, 44, 1.4)
    p("buildings/sawmill", x+22, n+21, 10, 1.4, "CampSawpit")
    timber(x+16, n-15, 5, 8)
    timber(x+36, n+2, 4, 60)
    timber(x-10, n+33, 5, 4)
    p("village/cart", x+10, n+10, 120, 1.45)
    p("village/grindstone", x-9, n-9, 20, 1.2)
    p("wood/axe_b", x-8, n-7.4, 0, 1.5, walk_through=True)
    for a in (40,150,230,320):
        lamp(x+15*math.cos(math.radians(a)), n+15*math.sin(math.radians(a)))
    someone("logboss","Brannoch",x+5,n-5)
    edge = shore(wet, x, n-14)
    deck("CampBoom", n-14, edge-5, edge+31, 3.2, "pier")
    # Rafts of timber waiting for high water.
    for k in range(13):
        p("wood/log_fallen", edge+13+(k%5)*3.4+k%3, n-24-(k//5)*5.4-(k%2)*1.1, 86+k*5%13, 1.5, y=-.25, walk_through=True)
    p("coastal/rowboat_a", edge+22, n-9.6, 80, 1.6, y=-.35, walk_through=True)

    # ================================================================ FORT ROSTOCK
    # Floated down as Cedarhearth's timber, and never once stormed.
    x,n = frontier.ROSTOCK
    spring(x, n, "RostockWell")
    # A high stockade with its step inside, broken by four gates, and a
    # blockhouse standing out from each corner to shoot along the walls.
    side = [(-41,-41,41,-41),(46,-36,46,36),(41,41,-41,41),(-46,36,-46,-36)]
    gates = {0:-6.,1:17.,2:-4.5,3:0.}      # the second looks at the trees (deep.py)
    for k,(ax,an,bx,bn) in enumerate(side):
        long = math.hypot(bx-ax,bn-an)
        ux,un = (bx-ax)/long,(bn-an)/long
        yaw = math.degrees(math.atan2(un,ux))
        spans = [(0.,long)]
        if k in gates:
            o = long/2+gates[k]*(ux if abs(ux)>.5 else un)
            p("buildings/stockade_gate", x+ax+ux*o, n+an+un*o, yaw, 1.)
            spans = [(0.,o-5.95),(o+5.95,long)]
        for t0,t1 in spans:
            count = max(1,round((t1-t0)/9))
            for i in range(count):
                t = t0+(i+.5)*(t1-t0)/count
                p("walls/stockade", x+ax+ux*t, n+an+un*t, yaw, 1., length=round((t1-t0)/count,2), number=(i*3+k)%4+1)
    for e,m,yaw in [(-45,40,0),(45,40,0),(45,-40,90),(-45,-40,0)]:
        p("buildings/blockhouse", x+e, n+m, yaw, 1.)
    p("buildings/blockhouse", x+27, n+27, 0, 1.12, "RostockKeep")
    p("buildings/smithy", x+31, n+5, -20, 1.3, "RostockForge")
    p("buildings/tavern", x-22, n+27, 8, 1.6, "RostockHall")
    for e,m,yaw in [(7,31.5,0),(-35,-13,70),(33,-16,-74),(25.2,-32.4,16),(16,-30,-10)]:
        p("buildings/cabin_log", x+e, n+m, yaw, 1.4)
    # The gaol (0.108), in the quiet corner by the south gate. It stands square to the
    # world: server/gaol.gd and tests/gaol.gd count on the cells being where they are.
    p("buildings/gaol", x-30.2, n-28.6, 0, 1., "RostockGaol")
    p("village/archery_range", x+23, n-20, -90, .9)
    p("village/anvil_bench", x+22, n+3, 20, 1.2)
    p("village/grindstone", x+22, n+7, 0, 1.2)
    # The last of the raft timber, and boards from the mill, never put away.
    timber(x-31, n+13, 2, 80)
    p("wood/log_fallen", x+15.5, n+31, 30, 1.6)
    p("village/market_stall", x-15, n+13, 40, 1.25)
    p("goods/crate_a", x-12, n+16, 30, 1.2)
    p("goods/barrel_a", x-18, n+16.5, 0, 1.2)
    p("goods/barrel_b", x-19.6, n+15.7, 0, 1.2)
    p("village/cart", x-21, n-10, 25, 1.4)
    fire(x+11, n-10)
    # The drill square, and what is always being mended round it.
    for e,m,yaw in [(-7,-20,8),(1,-21.5,-6),(37,-3,-88)]:
        p("village/spear_rack", x+e, n+m, yaw, 1.15)
    for k,(e,m,yaw) in enumerate([(-27,18.5,78),(-31,20,84),(8,20,12),(12.6,22,-6),(-6,-33,2)]):
        boards(x+e, n+m, yaw, k%3+1)
    timber(x+34, n-31, 2, 0)
    p("wood/axe_b", x-26, n+13.6, 40, 1.5, walk_through=True)
    p("wood/stump_a", x-25.4, n+13, 0, 1.)
    for e,m,yaw in [(27,-3,20),(-27,-19,96)]:
        p("village/cart", x+e, n+m, yaw, 1.4)
    for k,(e,m) in enumerate([(29,-5.5),(30.2,-4.4),(-30,-1.5),(-31.2,-.4),(-30,.9),(5,26),(6.2,27),(-37,24)]):
        p("goods/barrel_"+"ab"[k%2], x+e, n+m, k*50, 1.2)
    for k,(e,m) in enumerate([(27.2,-7),(-32.5,-3),(3.4,27.4),(-36,26.2),(-37.4,26.6)]):
        p("goods/crate_"+"ab"[k%2], x+e, n+m, k*37, 1.25)
    p("village/cauldron", x+15, n-13, 0, 1.4)
    p("village/picnic_table", x+6.5, n-14.5, 24, 1.4)
    p("village/bench", x-9, n+18, 200, 1.4)
    p("village/well", x-20, n-1, 0, 1.4)
    fire(x-12, n-12)
    for a in range(30,390,60):
        lamp(x+18*math.cos(math.radians(a)), n+18*math.sin(math.radians(a)))
    for e,m in [(-51,9),(-51,-7),(12,46),(-14,-46)]:
        lamp(x+e, n+m)
    sign(x-57, n+8, -80)
    # Sharpened stakes and a ditch of stumps on the side that faces the trees.
    for k in range(15):
        if abs(k*6.2-61)>6:         # but not before the gate
            p("wood/stump_tall", x+56+4*math.sin(k*1.9), n-44+k*6.2, k*50, 1.2)
    someone("sergeant","Rook",x-38,n+4.5)
    someone("armourer","Petra",x+20,n+11)
    someone("quartermaster","Oswin",x-12,n+9.5)
    someone("fortshield","Brin",x+42,n+6.8)
    someone("fortbow","Hale",x+3,n-16)
    someone("gaoler","Gaoler",x-24.7,n-25.35)
    someone("gaolbars","Bars",x-25.95,n-30.5)
    someone("gaolward","Ward",x-32.35,n-29.8)

    # ================================================================ TAMARAK
    # Stilts and boardwalks on an island of peat between the lake and the river.
    x,n = frontier.TAMARAK
    spring(x, n+8, "TamarakSpring")
    for e,m,yaw,size in [(-18,17,24,1.5),(-8,30,6,1.6),(13,33,-10,1.5),(24,6,-30,1.5),(-24,-15,40,1.5),(5,-24,8,1.55),(27,-26,-20,1.45)]:
        p("buildings/stilt_hut", x+e, n+m, yaw, size)
        lamp(x+e+5.2, n+m-4.4)
    p("village/market_stall", x+9, n+16, -18, 1.25)
    p("coastal/fish_rack", x-9, n+15, 70, 1.6)
    p("coastal/fish_rack", x-12, n+12, 60, 1.6)
    p("village/cauldron", x+12, n-7, 0, 1.3)
    p("village/drying_line", x-10, n-15, 12, 1.1)
    p("goods/basket_lidded", x+13.6, n+13, 0, 1.4)
    p("goods/barrel_a", x+5.6, n+18, 0, 1.2)
    fire(x+4, n-5)
    # Side walks off the west boardwalk, to huts that stand in the lake.
    walk = frontier.CROSSINGS["TamarakWestWalk"][0]
    for k,(e,m,hut) in enumerate([(4334,30,1),(4304,-28,-1),(4262,27,1),(4231,-24,-1)]):
        if wet[int(walk+m),int(e)]:
            a,b = sorted((walk+math.copysign(1.7,m),walk+m))
            along(f"HutWalk{k+1}", e, a, b)
            h = walk+m+hut*4.6
            if wet[int(h),int(e)]:
                p("buildings/stilt_hut", e, h, 0 if hut>0 else 180, 1.5, y=-.4)
    for e in range(4138,4366,24):
        p("goods/lantern", e, walk+1.55, 0, 1.6, y=.9)
    for e,m in [(4210,8),(4290,9),(4342,-9)]:
        p("coastal/rowboat_b", e, walk+m, 70+e%40, 1.6, y=-.35, walk_through=True)
    sign(4112, walk+5, -90)
    someone("boatwright","Isk",x-7,n+10)
    someone("herbwife","Nettie",x+9,n-9)
    someone("eelcatcher","Dov",4322.,walk)

    # The drowned length of the walk over the Shallows: a hidden way, and what
    # is left of the old piles for a careful eye to follow.
    fn,f0,f1 = frontier.FORD
    marker("way", (f0+f1)/2, fn, "CattailFord", 0, {"rank":1,"length":float(f1-f0),"width":4.2})
    for k,(e,m,size) in enumerate([(4629,3.4,1.0),(4637,-3.7,.8),(4646,3.6,.9),(4655,-3.4,1.05),(4664,3.7,.8),(4672,-3.6,.95)]):
        p("rocks/mossy_rock_"+"be"[k%2], e, fn+m, k*71, size*[.55,.8][k%2], y=-.62)

    # ================================================================ THE CROSSINGS
    x,n = 4640,3850
    # The fort's supplies pass here by cart, so nothing stands in the road and
    # the gateway takes a loaded one.
    p("buildings/stockade_gate", x-9, n, 90, 1.25, "TollGateway")
    p("buildings/cottage_c", x-23, n+19, 10, 1.6, "TollHouse")
    p("buildings/cabin_log", x-34, n-18, 60, 1.4)
    p("village/market_stall", x-20, n-12.5, 160, 1.3)
    load(x-50, n+9, 25)
    p("village/cart", x-37, n+10, 15, 1.4)
    p("goods/crate_b", x-14, n+9, 10, 1.3)
    p("goods/barrel_a", x-15.6, n+10.4, 10, 1.3)
    p("village/bench", x-27, n+9.6, 0, 1.4)
    fire(x-29, n+2+9)
    for e,m in [(-14,-8.5),(-14,8.5),(4,-5),(4,5),(16.4,-4.4),(16.4,4.4),(219,5),(219,-5)]:
        lamp(x+e, n+m)
    p("buildings/cabin_log", 4880, n+13, -20, 1.4)
    sign(4876, n-7, 90)
    someone("tollkeeper","Tolliver",x+5.,n+8.4)
    # The captain's bar stands where the bridge leaves the bank, so nobody goes
    # round. data/gates.json says who may pass, and what the rest are charged.
    marker("gate", x+20, n, "TollGate", 0, {"gate":"chums_toll","width":8.4})
    p("village/toll_bar", x+20, n, 90, 1., "TollBar", y=.8, width=6.)
    someone("tollcaptain","Edda",x+17.2,n+2.1)
    someone("tollspear","Gil",x+18.8,n-1.3)
    someone("tollshield","Ansel",x+13.4,n-2.6)
    someone("tollbow","Wen",x+24.5,n+2.2)
    p("village/spear_rack", x+8, n-7.4, 4, 1.1)
    p("village/stool", x+6.6, n+9.2, 0, 1.1)
    p("goods/chest", x+3.6, n+9.4, 160, 1.2, "TollChest")
    fire(x+1.5, n-9.5)

    # Across the bridge and a little upstream: where the logs came ashore. The
    # camp's timber rode down Saint Jonn's River and Aroo's River to a boom at
    # this bend, up the skids, through the saw, and on by cart to build Fort
    # Rostock. It still works, for smaller orders.
    n = 3944
    edge = bank(wet, 4850, n)
    p("coastal/log_landing", edge+4.5, n, -90, 1.05, "RostockLanding", y=.55)
    p("buildings/lumber_mill", edge+42, n+13, 8, 1.15, "RostockMill")
    for k,(e,m,yaw) in enumerate([(-13,3,84),(-14,12,96),(-22,5,88),(-23,14.5,79)]):
        p("coastal/log_raft", edge+e, n+m, yaw, 1., f"Raft{k+1}", y=-.32, number=k%3+1)
    # The boom: a string of logs from bank to bank of the bend to turn them in.
    for k in range(9):
        t = k/8
        p("wood/log_fallen", edge-3-34*math.sin(t*1.5), n-11-1.5+30*t*t, 160-78*t, 1.5, y=-.28, walk_through=True)
    timber(edge+15, n+14, 4, 90)
    timber(edge+22, n-13, 4, 0)
    timber(edge+61, n+1, 3, 70)
    for k,(e,m,yaw) in enumerate([(56,17,6),(56.4,19.6,2),(61,18,8),(31,22,80),(34,22.6,84)]):
        boards(edge+e, n+m, yaw, k%3+1, 1.15)
    p("village/cart", edge+36, n-3, 100, 1.5)
    p("village/cart", edge+30, n-22, 60, 1.5)
    p("buildings/cabin_log", edge+20, n+36, 10, 1.45, "SawyersHut")
    p("wood/axe_b", edge+17, n-8, 0, 1.5, walk_through=True)
    p("wood/stump_a", edge+18, n-8.6, 0, 1.)
    for e,m in [(12,-7),(12,7),(34,2),(52,-1),(30,-28)]:
        lamp(edge+e, n+m)
    sign(4914, 3870, 30)
    someone("millwright","Greta",edge+39.5,n+3.5)

    x,n = 3090,5176
    p("buildings/shrine_gazebo", x-17, n+15, 20, 1.5, "SaintJonnsShrine")
    stones(x-17, n+15, 6, 8.5, .4, .8)
    p("village/bench", x-10, n+8.5, 10, 1.4)
    for e,m in [(-3,5.4),(-3,-5.4),(292,5.4),(292,-5.4)]:
        lamp(x+e, n+m)
    camp(3404, n-20, 2, False, 40)
    sign(x-16, n-8, 60)
    someone("bridgewarden","Aldous",x-8,n+6.6)

    # ================================================================ ALONG THE NORTH ROAD
    ruin(3570, 5628, 14, 1.1)                     # the chapel that outlived its road
    p("rocks/burrow_mound", 3590, 5660, 30, 1.3)
    stones(3868, 5992, 3, 5.5, .8, 1.35)          # three that lean together
    sign(3812, 6020, 30)
    timber(3921, 6490, 4, 70)
    p("village/cart", 3884, 6478, 200, 1.45)

    # ALONG THE EAST ROAD
    p("village/cart", 2938, 3962, 160, 1.5)       # a carrier's camp, quit in a hurry
    camp(2952, 3976, 1, False, 0)
    p("goods/crate_b", 2929, 3969, 70, 1.3); p("goods/basket_lidded", 2932, 3972, 0, 1.4)
    stones(3452, 3792, 11, 15, .1, 1.5)           # the Kingstones, up on the down
    p("rocks/burrow_mound", 3452, 3792, 60, 2.)
    # Halfway House: one lamp in the window, six minutes from anywhere.
    p("buildings/cottage_a", 3768, 3892, 12, 1.65, "HalfwayHouse")
    p("buildings/cabin_log", 3750, 3896, 20, 1.35)
    wall("village/fence_wood", 3782, 3884, 78, 5, 3.)
    p("village/well", 3757, 3880, 0, 1.2)
    p("village/picnic_table", 3772, 3879, 10, 1.1)
    p("village/lit_campfire", 3764, 3876, 0, 1.2)
    lamp(3757, 3869); lamp(3781, 3878)
    load(3741, 3866, 24)
    for k in range(3):
        for i in range(4):
            soft("plants/fern_a", 3787+1.5*i, 3896+k*2.6, i*40, 1.5)
    someone("halfway","Mab",3767,3882)
    ruin(4022, 3982, -20, 1.)
    ruin(5168, 3935, 58, 1.15)                    # the old customs post, beside the road
    load(2232, 3916.5, 0)                         # carts for the fort, at rest
    load(5040, 3829, 14)

    # ALONG THE SOUTH ROAD
    sign(2768, 2392, 30)
    stones(2782, 2404, 2, 2.6, .3, 1.2)
    ruin(3246, 2296, 8, 1.2)
    p("buildings/watchtower", 3262, 2306, 25, 1.7, "BurntTower")
    camp(3716, 2132, 2, True, 20)                 # reed cutters
    for k in range(5):
        p("plants/marsh_reeds", 3706+k*2.2, 2142, k*50, 1.5)
    sign(4004, 1804, -40)
    for a,b in [(4030,1789),(4066,1778),(4100,1769)]:
        p("goods/lantern", a, b+4.6, 0, 1.7)

    # UNDER THE BLACKSPRUCE
    for k in range(7):                            # webbed hollow
        p("rocks/standing_stone_b", 5452+9*math.cos(k*.9), 3646+8*math.sin(k*.9), k*50, .7+.1*(k%3))
    p("buildings/watchtower", 5548, 3138, -20, 1.7, "HuntersPerch")
    camp(5560, 3126, 1, False, 60)
    for k in range(5):
        p("rocks/mossy_slab", 5566+k*4.4, 2604+3*math.sin(k*2.2), k*63, 1.7-.12*k)
    ruin(5346, 1934, -30, 1.)
    for a,b in [(4966,1728),(4902,1722),(4846,1720)]:
        p("goods/lantern", a, b, 0, 1.7)

    # THE TIMBER ROAD
    p("wood/log_fallen", 4664, 5752, 25, 2.1); p("wood/log_mossy_a", 4636, 5722, 80, 1.6)
    camp(5360, 5398, 1, False, 10)
    p("wood/log_fallen", 5458, 5206, -20, 2.4)
    p("wood/timber_stack", 5470, 5192, 60, 1.1)
    p("village/cart", 5326, 4962, 220, 1.5)       # its team never came back
    p("wood/timber_stack", 5320, 4972, 20, 1.)
    for k in range(4):                            # where the wolves sing
        p("rocks/glacial_a", 5322+k*7, 4584+5*math.sin(k*1.7), k*81, 1.3+.35*(k==1))

    # OFF THE ROADS
    for e,m,s in [(3178,4262,2.4),(3204,4248,1.8),(3160,4238,2.)]:
        p("rocks/burrow_mound", e, m, e%180, s)   # the barrows on Long Downs
    stones(3182, 4236, 4, 8, .5, 1.)
    camp(2262, 1682, 1, True, 30)                 # the charcoal burner
    for k in range(3):
        p("rocks/burrow_mound", 2280+k*8, 1696-k*3, 40*k, 1.4)
    someone("collier","Wynn",2258,1677)
    p("rocks/mossy_slab", 1538, 1424, 0, 1.8)
    p("rocks/mossy_rock_a", 1530, 1428, 80, 1.6)
    stones(1535, 1420, 5, 7, .2, .7)
    for a,b in frontier.MOOR[1:-1]:
        cairn(a+5, b+6, 1.4)
    p("rocks/standing_stone_a", 2172, 6872, 20, 2.4, "SeaStone")
    p("village/bench", 2182, 6866, 160, 1.4)
    p("buildings/watchtower", 4240, 7192, 30, 1.7, "NorthLookout")
    for a,b,yaw in [(3472,1428,30),(3484,1434,-20),(3492,1424,-80),(3464,1418,95)]:
        p("rocks/rock_face_a", a, b, yaw, 2.1)    # Old Marrow's den
    for k,(a,b,s) in enumerate([(5764,3572,2.1),(5778,3560,1.6),(5752,3556,1.4),(5786,3580,1.3)]):
        p("rocks/redjaw", a, b, k*66, s, f"FarHive{k+1}")
    # Round the lakes.
    e = shore(wet, 4690, 6452)
    deck("OldJetty", 6452, e-5, e+22, 2.6, "pier")
    p("coastal/rowboat_a", e+9, 6447.5, 85, 1.6, y=-.35, walk_through=True)
    p("village/bench", e-10, 6457, -60, 1.4)
    camp(5078, 7010, 1, False, 70)
    p("coastal/rowboat_b", shore(wet,5110,7006)-1.5, 7004, 40, 1.6)
    stones(4960, 7434, 5, 7.5, .3, 1.2)
    stones(5752, 6606, 1, 0., 0, 1.8)
    p("village/bench", 5745, 6601, -30, 1.4)

    # ---------------------------------------------------------------- what each country is called
    region("cedarhearth", frontier.CEDARHEARTH, (3870,6560), (3960,6760))
    region("logging_camp", (4640,6170))
    region("fort_rostock", frontier.ROSTOCK)
    region("tamarak", (4418,1770), (4250,1764))
    region("cattail", (4660,1712), (4900,1716), (4110,1800), (3900,1720), (5080,1560), (4250,2230))
    region("chums_toll", (4640,3850), (4870,3850))
    region("rostock_mill", (4850,3945))
    region("jonns_bridge", (3090,5176), (3390,5176))
    region("halfway", (3768,3880))
    region("long_downs", (2640,3960), (3060,4300), (3420,3740), (3560,4250), (4180,3960), (2900,4760), (4320,3560))
    region("low_meads", (2700,3000), (3340,3060), (3980,2960), (4440,3100), (2900,2420), (3600,2560), (4320,2500), (4860,2780))
    region("south_wood", (1500,1500), (2050,1500), (2650,1700), (3250,1700), (3480,1420), (2100,1900))
    region("north_moor", (2300,6500), (2700,6900), (3200,6800), (2200,6900), (3000,6300))
    region("north_road", (3500,5300), (3580,5750), (3900,6150), (4250,5600), (2500,6050), (3000,5800))
    region("north_wood", (4100,7100), (4600,7000), (4700,7280), (3500,7200), (4500,6700))
    region("talon_bend", (4720,6450), (4850,5850), (5650,5750), (5990,6250))
    region("keg_lake", (5080,6950), (5100,7300), (5750,6590), (5250,6600))
    region("blackspruce", (5480,3640), (5560,3120), (5580,2590), (5400,2000), (5400,5100), (5420,4600), (5650,5300), (4000,4850), (4700,5000))


FELLED = frontier.country()["felled"]
_ROADS = None


def near_road(e, n, clear):
    global _ROADS
    if _ROADS is None:
        _ROADS = np.concatenate([np.asarray(frontier.wind(line,1,0.)) for line,_ in frontier.ROADS+frontier.TRAILS])
    return (np.hypot(_ROADS[:,0]-e,_ROADS[:,1]-n)<clear+8).any()


def bank(wet, e, n):
    """The last water due west of a point."""
    row = wet[int(n),int(e)-300:int(e)]
    return int(e)-300+int(np.flatnonzero(row)[-1])+1


def shore(wet, e, n):
    """The first water due east of a point."""
    row = wet[int(n),int(e):int(e)+700]
    return int(e)+int(np.argmax(row>0))
