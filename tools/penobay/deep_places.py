"""What stands in the deep Blackspruce. SPOILERS (deep.py has the ground).

place() is called by build_world.py. Everything a player can come upon there is in this
file. Nothing has a name, a sign or a word on it, and there is no body anywhere: the
armour is empty. What each place is about is in docs/deep-forest.md.

A suit, a coat rail or a face looks at the camera, which stands to the south-south-east,
when it is turned by about 210 degrees (suits) or 30 (the rest).
"""
import math
import random

if __package__:
    from . import deep, frontier
else:
    import deep
    import frontier

# name, x, n, how wide, how high, turned
CURTAINS = [("CurtainNorth",7348,4890,30.,6.2,4),("CurtainMiddle",7385,4224,54.,7.6,4),("CurtainSouth",7434,3652,38.,6.2,4)]
EAST = 270          # which way a suit is turned to look there
WEST = 90
CAMERA = 210


def along(line, metres):
    """(x, n, unit vector on) so far along a line."""
    left = metres
    for a,b in zip(line,line[1:]):
        long = math.dist(a,b)
        if left<=long:
            t = left/long
            return a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,((b[0]-a[0])/long,(b[1]-a[1])/long)
        left -= long
    return (*line[-1],(1.,0.))


def inward(a):
    """Turn for a suit at angle a (radians, from east to north) of a ring, to face its middle."""
    return math.degrees(math.atan2(math.cos(a),-math.sin(a)))


def place(prop, marker, land):
    def p(kind, x, n, yaw=0., scale=1., y=None, walk=None, **extras):
        if walk is not None:
            extras["walk_through"] = walk
        count[0] += 1
        prop("res://props/%s.tscn" % (kind if "/" in kind else "deep/"+kind),x,n,yaw,scale,f"Deep{kind.split('/')[-1].title().replace('_','')}{count[0]}",
             None if y is None else land.elevation(x,n)+y,extras or None)
    count = [0]
    def suit(x, n, pose, yaw, strung=0, y=None, scale=1.):
        p("suit",x,n,yaw,scale,y,pose=pose,number=strung)
    def den(name, x, n, kind, variant, many):
        marker("den",x,n,name,0,{"creature":kind,"variant":variant,"count":many})
    dice = random.Random(1311)
    at = {k:(x,n) for k,(x,n,_) in deep.CLEARINGS.items()}

    # So that whoever falls or opens the ledger is told no more than that they are in the Blackspruce.
    for k,(x,n) in enumerate([(5700,4185),(5975,4260),(6010,3850),(6060,4650),(6290,4230),(6300,3560),(6420,4700),(6560,3700),
                              (6640,4160),(6780,4480),(6880,3860),(6800,3440),(6950,4830),(7000,4100),(7010,3560),(7240,4115),(7240,4775),(7280,3500)]):
        marker("region",x,n,f"RegDeep{k+1}",0,{"region":"blackspruce"})

    # What lives in the Blackspruce comes in as far as the birds sing.
    den("DeepDeer",5862.5,4322.5,"deer","stag: 1, doe: 3",4)
    den("DeepGrouse",5905.5,4262.5,"grouse","wood_grouse",4)
    den("DeepLynx",5872.5,4078.5,"lynx","shade_lynx",1)
    den("DeepBristles",5925.5,4395.5,"bristleback","black_bristleback",2)
    # Well off the lane (0.97): whoever keeps to it by day is mostly left alone.
    den("DeepWolves",5990.5,4360.5,"wolf","black_wolf",3)

    # ------------------------------------------------ 1. the last stumps
    way = deep.wound(deep.MOUTH)
    set_ = []
    while len(set_)<34:
        x,n = dice.uniform(5608,5800),dice.uniform(4158,4216)
        lane = float(deep.to_line(deep.np.array(x),deep.np.array(n),way))
        if lane>4.6 and lane<27 and all(math.dist((x,n),q)>5 for q in set_):
            set_.append((x,n))
            t = (x-5608)/192
            p("stump",x,n,dice.randrange(360),dice.uniform(.85,1.1),size=round(.30+1.75*t**1.7+dice.uniform(-.08,.12),2),number=len(set_)%7)
    # The last two were never finished.
    p("trees/spruce_tall_a",5806,4207,40,1.1)
    p("wood/axe_b",5805.1,4205.6,70,1.4,walk=True)
    p("deep/log_a",5772,4168.5,12,1.4)
    p("sledge",5752,4203,64)

    # ------------------------------------------------ 2. eleven for supper
    x,n = at["supper"]
    p("table",x,n)
    p("bench",x+.1,n-.80,-1,number=1)
    p("bench",x-.7,n+1.95,8,number=2)          # half of them got up to look at something
    p("coats",x-1.5,n+7.4,3)
    p("trees/spruce_tall_b",x+8.4,n+5.0,0,1.15)
    p("saw",x+8.4,n+5.0,-14,1.05,y=.02,walk=True)
    p("hearth",x-7.4,n+1.2)
    p("deep/log_b",x-8.2,n+4.4,70)
    p("deep/log_a",x+7.6,n-4.4,16,1.2)
    p("deep/log_b",x+7.2,n-5.3,21,1.2)
    p("deep/log_a",x+8.0,n-6.1,14,1.05)
    p("sledge",x-7.6,n-4.6,-30)
    p("wood/axe_a",x+7.1,n-3.0,40,1.4,walk=True)
    p("boots",x+3.4,n+3.6,8,walk=True,number=1)

    # ------------------------------------------------ 3. the candle road
    road = deep.cairns()
    for k,(x,n) in enumerate(road):
        # What is scratched on it looks at the camera.
        p("cairn",x,n,18+dice.uniform(-14,14),1.35,pose="candle" if k<15 else "",number=k)

    # ------------------------------------------------ 4. the lanterns
    way = deep.wound(deep.ASTRAY[1])
    for k,(m,high) in enumerate([(16,1.75),(52,1.95),(88,2.3),(124,2.75),(166,3.3),(210,4.0),(258,4.9)]):
        x,n,(ux,un) = along(way,m)
        side = -3.6 if k%2 else 3.6
        x,n = x-un*side,n+ux*side
        p("trees/pine_tall_"+"ab"[k%2],x,n,k*70,1.12)
        p("lantern",x+.18,n,-30 if ux>0 else 200,y=0,size=high,number=k)
    x,n = at["lanterns"]
    p("lantern",x,n,20,size=2.9,pose="thread",number=9)

    # ------------------------------------------------ 5. the kneeling company
    x,n = at["kneeling"]
    p("hearth",x,n,30)
    for k in range(13):
        if k==0:
            continue                 # room for one more, and it is on your side
        a = math.radians(-62+k*360/13)
        r = 3.35+.12*math.sin(k*2.2)
        suit(x+r*math.cos(a),n+r*math.sin(a),"kneel_"+"abcabacbabca"[k-1],inward(a)+dice.uniform(-6,6),k)
        if k in (2,3,6,7,9,12):
            p("sword",x+(r-.72)*math.cos(a),n+(r-.72)*math.sin(a),k*40,walk=True,number=k)

    # ------------------------------------------------ 6. the noon chapel
    x,n = at["noon"]
    p("dial",x,n)
    for k in range(34):
        a,r = dice.uniform(0,math.tau),dice.choice([dice.uniform(1.2,3.2),dice.uniform(3.9,8.5)])
        p("plants/"+dice.choice(["celandine","dandelions","dandelions"]),x+r*math.cos(a),n+r*math.sin(a),dice.randrange(360),dice.uniform(1.5,2.1),walk=True)

    # ------------------------------------------------ 7. the digger's row
    x,n = at["row"]
    for k,(a,b) in enumerate(deep.ROW):
        p("grave",a,b+1,dice.uniform(-3,3),number=k,pose="open" if k==7 else "",walk=True)
    p("heap",x+12.6,n-1.6,70,1.0,number=1)
    x,n = x+3.6,n+1.2
    p("trees/pine_tall_b",x+11.6,n+3.4,0,1.2)
    suit(x+11.55,n+2.72,"sit",CAMERA-6)
    p("spade",x+11.75,n+2.22,24,y=.40)
    p("lantern",x+11.35,n+2.33,0,y=.20,size=.17,pose="set")
    p("litter_a",x+11.8,n+1.9,30,.8,walk=True)

    # ------------------------------------------------ 8. the washing
    x,n = at["washing"]
    for k,(e,m,long,turn) in enumerate([(-3.4,4.6,7.6,4),(3.6,1.2,6.6,-5),(-2.6,-2.6,5.6,2)]):
        p("washing",x+e,n+m,turn,size=long,number=k)
        for s in (-1,1):
            a = math.radians(turn)
            p("pole_"+"abca"[k+(s>0)],x+e+s*(long*.5+.12)*math.cos(a),n+m+s*(long*.5+.12)*math.sin(a),k*90,1.15)
    p("goods/basket_lidded",x-4.4,n-.6,20,1.3)

    # ------------------------------------------------ 9. the listening wood
    x,n = at["listening"]
    faces = [(-9,7),(3,14),(14,5),(8,-8),(-4,-12),(-20,-4),(-15,20),(22,-14),(20,22),(-27,10),(1,28)]
    for k,(e,m) in enumerate(faces):
        p("swallowed" if k in (4,8) else "sleeper",x+e*.72,n+m*.72,26+dice.uniform(-16,18),dice.uniform(1.0,1.2),number=k)
    p("village/stool",x-5.2,n+2.9,30,1.2)      # somebody sat down to listen

    # ------------------------------------------------ 10. the one who turned round
    x,n = at["west"]
    suit(x,n,"prone",WEST,2)
    p("furrow",x+.7,n,0,size=11.)

    # ------------------------------------------------ 12. the passes, each shut from wall to wall
    for name,cx,cn,wide,high,yaw in CURTAINS:
        prop("res://props/deep/curtain.tscn",cx,cn,yaw,1.0,name,y=land.elevation(cx,cn)-.3,extras={"width":wide,"high":high})
    # Behind the long one, the foot of a stair.
    for k in range(9):
        prop("res://props/rocks/shale_flat.tscn",7433-.3*k,3660+4.2*k,k*37%23-11,1.5+.1*(k%3),f"DeepStep{k+1}",y=land.elevation(7433-.3*k,3660+4.2*k)+.05)
    # Before the broad one they took off their boots.
    x,n = CURTAINS[1][1:3]
    for k in range(11):
        p("boots",x-6+k*1.15,n-5.2+.25*math.sin(k*2.6),dice.uniform(-9,9),walk=True,number=k%4)
    suit(CURTAINS[0][1]-2.2,CURTAINS[0][2]-3.4,"kneel_a",4,5)
    p("sword",CURTAINS[2][1]+1.5,CURTAINS[2][2]-4.,0,number=4)
    p("lantern",CURTAINS[2][1]-1.0,CURTAINS[2][2]-4.6,0,size=.17,pose="set")

    # ------------------------------------------------ and between them
    x,n = at["camp"]                           # four beds, all laid the same way
    p("hearth",x,n)
    for k,(e,m) in enumerate([(3.4,1.9),(3.9,-.6),(3.1,-3.0),(-.4,3.8)]):
        p("roll",x+e,n+m,-90+dice.uniform(-4,4),1.15,y=.05,number=k)
        p("boots",x+e-1.4,n+m+.3,-90,walk=True,number=k)
    x,n = at["shelf"]                          # side by side on a log, waiting
    p("wood/log_mossy_a",x,n+.3,90,1.35)
    for k in range(4):
        suit(x+.05,n-2.0+k*1.05,"sit_up",EAST+dice.uniform(-5,5),k%2*(k+1))
    x,n = at["nook"]                           # a stool set before a tree
    p("sleeper",x,n+4.2,28,1.1,number=2)
    p("village/stool",x+1.3,n+1.8,0,1.2)
    p("cairn",x-1.6,n+2.7,20,.8,pose="candle",number=2)
    x,n = at["end_n"]                          # one of them had got as far as this, on a sledge
    p("sledge",x,n,EAST)
    suit(x+.1,n,"supine",EAST+180,4,y=.20)
    p("furrow",x-10.5,n,0,size=9.)
    x,n = at["end_s"]                          # supper again
    p("table",x,n,4)
    p("bench",x,n-.85,4,number=3)
    p("bench",x-.1,n+.85,4,number=4)
    for e,m,turn,long in [(-1.2,.3,10,1.0),(1.4,-.2,-14,.9)]:
        p("plants/linen_a",x+e,n+m,turn,long,y=-.7,walk=True)
    x,n = at["stones_n"]                       # these are only stones
    for k in range(9):
        a = k*math.tau/9
        p("rocks/mossy_rock_"+"abc"[k%3],x+5.2*math.cos(a),n+5.2*math.sin(a),k*77,.75)
    x,n = at["stones_s"]
    p("village/tent_b",x,n+3.0,25)
    p("boots",x+2.0,n-.6,170,walk=True,number=2)
    p("hearth",x-3.6,n-2.4)

    # Whoever fell. Near the fort any way at all; the deeper, the more of them look east.
    taken = list(at.values())+[c[1:3] for c in CURTAINS]
    lines = [deep.wound(l) for l in (deep.NORTH,deep.MIDDLE,deep.SOUTH)]
    fallen = 0
    for i,line in enumerate(lines):
        long = frontier.length(line)
        m = 190.+40*i
        while m<long-10:
            x,n,(ux,un) = along(line,m)
            off = dice.choice((-1,1))*dice.uniform(6,10)
            x,n = x-un*off,n+ux*off
            m += dice.uniform(105,165)
            if min(math.dist((x,n),q) for q in taken)<32 or min(math.dist((x,n),g) for g in deep.glades())<16:
                continue
            far = float(deep.depth(x,n))
            east = dice.random()<deep.ease(450,1050,far)
            pose = dice.choice(["side","supine","prone","sit"] if far<800 else ["kneel_a","kneel_c","sit","sit_up","kneel_b"])
            yaw = EAST+dice.uniform(-12,12) if east else dice.uniform(0,360)
            suit(x,n,pose,yaw,fallen%6+1 if far>700 else 0)
            if pose=="sit":              # against something
                a = math.radians(yaw)
                p("trees/pine_tall_a",x+.72*math.sin(a),n-.72*math.cos(a),fallen*50,1.15)
            elif pose=="sit_up":
                p("wood/stump_a",x,n,0,.95,y=-.02)
            elif dice.random()<.5:
                p("sword",x+.9,n+.5,fallen*70,walk=True,number=fallen)
            taken.append((x,n))
            fallen += 1
    # And their lights, by night: now and then one where the birds stop, a dozen far in.
    lights,m = [],0
    for k in range(4000):
        x,n = dice.uniform(6010,7060),dice.uniform(3300,5000)
        far = float(deep.depth(x,n))
        apart = 205-95*float(deep.ease(480,1300,far))
        if far<470 or any(land.ground.getpixel((int(x)+i,int(n)+j))>3 for i in (-3,0,3) for j in (-3,0,3)) or any(math.dist((x,n),q)<apart for q in lights):
            continue
        lights.append((x,n))
    lights += [(7098,4128),(7150,4140),(7205,4124),(7262,4112),(7312,4122),(7352,4150),(7376,4190)]
    for k,(x,n) in enumerate(lights):
        den(f"DeepLights{k+1}",round(x)+.5,round(n)+.5,"wisp","lost_wisp",1+(float(deep.depth(x,n))>800)+(float(deep.depth(x,n))>1150))
    # And without candles on to the kneeling company. On the last there is the sun, over and over.
    for k,(x,n) in enumerate(deep.ONWARD):
        last = k==len(deep.ONWARD)-1
        p("cairn",x,n,18+(k*37)%27-13,1.35+.4*last,pose="over" if last else "",number=len(road)+k)
    print("the deep forest:",count[0],"things,",fallen,"fallen by the way,",len(lights),"lots of lights",flush=True)
