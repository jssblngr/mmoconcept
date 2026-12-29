"""What one comes upon round the Upper Lakes, but for Sinners Refuge itself (refuge.py), in
east/north metres. SPOILERS (docs/upper-lakes.md). upper_places.py calls place().

The things are game/props/upper, made by game/world/pieces/upper.gd. One turned by nought
looks at the camera, which stands to the south-south-east; so whatever is tall stands on the
north side of where people walk. What of it answers somebody (the fire, the two stones, what
lies in Mudpool) is game/upper.gd's, with its places in game/data/upper.json: change both.
"""
import math
import random

if __package__:
    from . import upper
else:
    import upper

# The seven pines of the Argument, about its middle: east, north, which way the wind had it.
PINES = [(-9.5,-3.0,250),(-5.2,5.6,320),(1.4,8.6,15),(7.6,5.0,75),(10.2,-2.4,120),(3.4,-7.4,170),(-4.2,-8.2,215)]
# Which of them are strung to which.
STRUNG = [(0,1),(1,2),(2,3),(3,4),(4,5),(5,6),(6,0),(1,3),(0,5)]
# The dams one can walk along: from, to. Water lies on both sides.
# One tile ends at 9216, and no dam may reach over that.
DAMS = [((5086,9203),(5086,9215.96)),((5086,9216.04),(5086,9249)),((5086,9249),(5106,9301)),((5179,9238),(5174,9296)),((5019,9196),(5012,9161)),((5226,9192),(5262,9192))]
LODGES = [(5076.5,9229,1.15),(5111,9284,1.25),(5166,9263,1.05),(5025,9178,.9),(5247,9201.5,1.)]


def place(prop, marker, land):
    count = [0]

    def p(kind, x, n, yaw=0., scale=1., y=None, walk=None, **extras):
        if walk is not None:
            extras["walk_through"] = walk
        count[0] += 1
        prop("res://props/%s.tscn" % (kind if "/" in kind else "upper/"+kind),x,n,yaw,scale,f"Upper{kind.split('/')[-1].title().replace('_','')}{count[0]}",
             None if y is None else y,extras or None)

    dice = random.Random(1412)
    dry = lambda x,n: all(land.ground.getpixel((int(x)+i,int(n)+j))<=3 for i in (-2,0,2) for j in (-2,0,2))

    # ------------------------------------------------ 1. the Put-Down
    x,n = 4690,7545
    p("door",x-5.6,n+3.4,8,1.1)
    p("bath",x-7.6,n-1.6,14)
    p("spinet",x-8.8,n+5.8,20,1.05)
    p("clock",x-3.4,n+7.6,-4,1.1)
    p("anvil",x+6.0,n+4.6,30,1.1)
    p("anchor",x+7.4,n-1.2,-24,1.2)
    p("trunk",x+5.2,n+7.4,-12,1.1,number=0)
    p("trunk",x+6.5,n+8.0,40,1.,number=1)
    p("trunk",x-6.2,n+8.6,24,1.,number=2)
    p("village/grindstone",x+9.6,n+3.2,50,1.2)
    p("village/loom",x+9.0,n+7.2,-20,1.1)
    p("goods/wine_barrel",x-10.6,n+1.6,70,1.2)
    p("goods/barrel_a",x-9.8,n-4.2,20,1.1)
    p("goods/crate_a",x+8.8,n-3.8,30,1.2)
    p("village/stool",x-7.6,n+4.4,40,1.2)
    p("village/cart",x-10.4,n+9.4,64,1.4)
    p("deep/boots",x+4.4,n-2.6,160,1.1,walk=True,number=2)
    p("goods/lantern",x+4.6,n+2.8,0,1.1)
    p("wood/log_thin",x-6.6,n-5.2,12,1.1)       # and somewhere to sit, having done it
    # What fell off on the way up, and on the way down.
    p("goods/basket_lidded",4623,7424.4,30,1.2)
    p("deep/roll",4660,7489,30,1.1,walk=True,number=3)
    p("goods/bucket_b",4638,7646,20,1.2)

    # ------------------------------------------------ 2. the Argument
    x,n = upper.ARGUMENT
    for k,(e,m,wind) in enumerate(PINES):
        # A bent pine leans to its own -z, which is north; turned by -wind it leans that way.
        p("pine_bent_"+"abc"[k%3],x+e,n+m,-wind,1.+.06*(k%3-1))
    for k,(a,b) in enumerate(STRUNG):
        (e0,n0,_),(e1,n1,_) = PINES[a],PINES[b]
        long = math.hypot(e1-e0,n1-n0)
        h0,h1 = land.elevation(x+e0,n+n0),land.elevation(x+e1,n+n1)
        p("cords",x+(e0+e1)/2,n+(n0+n1)/2,math.degrees(math.atan2(n1-n0,e1-e0)),1.,y=(h0+h1)/2,walk=True,size=round(long,2),number=k,pose="%.2f" % (h1-h0))
    p("rocks/mossy_rock_b",x+1.0,n+.6,20,1.1)

    # ------------------------------------------------ 3. the Open Camp
    x,n = 4560,8640
    p("leanto",x,n+2.2,0)
    p("fire_ring",x,n-2.6,0)
    p("wood/log_stack",x+4.8,n+1.6,82,1.1)
    p("wood/stump_a",x+4.2,n-2.2,10,1.)
    p("wood/axe_a",x+4.25,n-2.0,30,1.4,walk=True)
    p("deep/log_a",x-2.9,n-3.4,68,.8)
    p("wood/branches",x+3.3,n-3.2,40,.8,walk=True)
    p("village/stool",x+2.3,n-3.4,200,1.2)

    # ------------------------------------------------ 5. Lodge Flats
    for k,((x0,n0),(x1,n1)) in enumerate(DAMS):
        p("dam",(x0+x1)/2,(n0+n1)/2,math.degrees(math.atan2(x0-x1,n1-n0)),1.,y=.22,
          length=round(math.hypot(x1-x0,n1-n0),2),width=1.7)
    for k,(x,n,s) in enumerate(LODGES):
        p("lodge",x,n,k*67,s,y=-.42,number=k)
    set_ = []
    for _ in range(4000):
        x,n = dice.uniform(5000,5250),dice.uniform(9165,9335)
        if len(set_)<22 and dry(x,n) and any(not dry(x+e,n+m) for e,m in ((9,0),(-9,0),(0,9),(0,-9))) and all(math.dist((x,n),q)>6 for q in set_):
            set_.append((x,n))
            p("gnawed",x,n,dice.randrange(360),dice.uniform(.8,1.15),number=len(set_)%6)
            if len(set_)%3==0:
                p("deep/log_b",x+2.6,n+1.1,dice.randrange(180),.75)

    # ------------------------------------------------ 6. the Jam: upper.py CROSSINGS, and what grows on it
    y = .60
    grown = [[],[]]
    for k in range(230):
        x = dice.uniform(5334,5422)
        if abs(x-5376)<1:
            continue
        side = dice.choice((-1,1))
        n = 8800+side*(dice.uniform(1.1,3.6) if k%3 else dice.uniform(2.6,3.7))
        grown[x>5376].append((dice.choice([0,0,1,2,3,4]),x,n,dice.randrange(360),dice.uniform(.8,1.3)))
    # All of it in a few draws (plants/stand.tscn, as the woods are).
    kinds = ["grass_clump_a","seed_spikes","fern_a","dandelions","sedge_a"]
    for k,rows in enumerate(grown):
        x0 = (5353,5401)[k]
        p("plants/stand",x0,8800,0,1.,y=0.,kinds="PackedStringArray(%s)" % ", ".join(f'"plants/{w}"' for w in kinds),
          things="PackedFloat32Array(%s)" % ", ".join(f"{w}, {a-x0:.1f}, {y:.2f}, {8800-c:.1f}, {t}, {s:.2f}" for w,a,c,t,s in rows))
    for x,n,s in [(5347,8803.4,.7),(5363,8803.6,.85),(5391,8803.3,.75),(5409,8803.5,.6)]:
        p("trees/sapling_a",x,n,x*7%360,s,y=y-.1)
    p("village/stool",5366.5,8802.3,20,1.2,y=y)
    p("goods/lantern",5367.6,8802.6,0,1.,y=y)
    marker("resident",5381,8801,"Drury",0,{"resident":"drury"})

    # ------------------------------------------------ 11. Say and Pardon
    for k,(x,n) in enumerate([(6262,9990),(6862,9888)]):
        p("greatstone",x,n,-14 if k==0 else 10,1.12 if k==0 else 1.,number=k)
        for j in range(5):
            a = math.radians(20+j*36)
            p("rocks/mossy_rock_"+"abcde"[j],x+3.6*math.cos(a),n+3.0*math.sin(a),j*77+k*30,.45+.08*(j%3))

    # ------------------------------------------------ 7. the island. See game/upper.gd, and nowhere else.
    p("snout",5902.6,9209.4,-20,1.,y=-.72,number=0)
    p("snout",5899.0,9206.0,-34,.95,y=-.72,number=1)

    # ------------------------------------------------ 12. the Last Bench
    # The way gives up fifty metres short of the water, and somebody has put stones from there.
    x,n = 5562,10337
    for k in range(8):
        p("rocks/shale_flat",5560.4+.5*math.sin(k*2.1),10287+6.3*k,k*53,.7,walk=True)
    p("village/bench",x-1.6,n-.4,0,1.3)
    p("blank",x+2.4,n+.8,58,1.1)
    p("wood/stump_b",x-4.4,n-1.4,30,.8)
    p("goods/bucket_a",x-3.5,n+.4,30,1.1)

    # ------------------------------------------------ 13. the drive camp
    x,n = 6050,8690
    p("bootwall",x,n+5.4,0)
    p("stove",x+.4,n+1.0,-8,1.1)
    for k,(e,m,turn) in enumerate([(-6.0,3.6,2),(-6.1,.6,-2),(-6.0,-2.5,1),(6.0,3.5,-3),(6.1,.4,2)]):
        p("bunk",x+e,n+m,turn,1.,number=k)
    p("lowwall",x-7.4,n+.9,90,1.,size=8.0,number=0)
    p("lowwall",x+7.4,n+1.8,90,1.,size=6.0,number=1)
    p("lowwall",x-5.0,n-4.8,0,1.,size=4.0,number=1)
    p("deep/bench",x+.5,n-1.4,4,.62,number=6)
    p("village/stool",x-1.9,n+1.4,60,1.2)
    p("deep/boots",x+4.8,n-3.6,200,1.,walk=True,number=1)      # the pair that is missing
    p("coastal/log_landing",x+15.0,n+7.0,30,.9)
    p("wood/log_stack",x-11.6,n-2.0,80,1.2)
    p("deep/sledge",x-10.6,n+3.6,20,1.1)
    p("goods/barrel_b",x+8.8,n+4.6,30,1.1)

    # ------------------------------------------------ 4. the Three Rounds: always the same way about
    for k,(cx,cn,_,wide) in enumerate(upper.ROUNDS):
        r = wide*.62
        p("pile",cx,cn,k*50,1.25-.12*k,number=k)
        # A fence that somebody put across it, and what became of it. Sunwise, seen from above.
        for a,pose in [(-70-20*k,"flat"),(-64-20*k,"")][:1 if k==2 else 2]:
            q = math.radians(a)
            off = 0 if pose else 5.0
            p("rails",cx+(r+off)*math.cos(q),cn+(r+off)*math.sin(q),a,1.1,number=k,**({"pose":"flat","walk":True} if pose else {}))
        q = math.radians(-118+30*k)
        p("rubbed",cx+(r-2.1)*math.cos(q),cn+(r-2.1)*math.sin(q),math.degrees(q)-48,1.1,number=k)
    print("round the Upper Lakes:",count[0],"things",flush=True)
