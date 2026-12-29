"""Sinners Refuge, in east/north metres: the houses, the green, the Kettles and the fence
over the bridge. SPOILERS (docs/upper-lakes.md). upper_places.py calls place().

What only stands here is made in game/world/pieces/refuge.gd and overdue.gd. Who lives
here is in game/data (residents, voices, routines, refuge).
"""
import math

CENTRE = (6110,9640)
OVERDUE = (6146,9656,1.65)             # e, n, size: it stands square, for the spots inside it
STATUE = (6106,9659)                   # data/earth.json has it too
KETTLES = (5870,9780)
# What is trodden bare: e, n, radius (landscape.py).
YARDS = [(6112,9640,9.5),(6120,9645,7),(6134,9645,7),(6146,9646,7.5),(6157,9647,5),(6106,9652,5),(6099,9632,6),(6101,9623,4.5),
         (6147,9625,8.5),(6156,9620,6),(6084,9665,4.5),(6071,9644,5.5),(6080,9612,5),(6073,9601,4.5),(6120,9666,4.5),(6100,9672,4),
         (6052,9629,5),(6119,9608,4.5),(6091,9640,4),(6170,9640,5),
         (5870,9771,6),(5862,9776,5),(5878,9778,5),(5866,9785,4)]
# Laid with stone, where it can't be seen, so that no grass comes through a floor or up out of a pool.
PAVED = [(6139.6,9656,3.9),(6141.8,9656,3.9),(6144.,9656,3.9),(6146.2,9656,3.9),(6148.4,9656,3.9),(6150.6,9656,3.9),(6152.4,9656,3.9),
         (5870,9783,3.4),(5859.5,9777,2.6),(5880.5,9779.5,2.9),(5864.5,9791.5,2.3),(5877,9791,2.6)]
POOLS = [(5870,9783,3.2),(5859.5,9777,2.4),(5880.5,9779.5,2.7),(5864.5,9791.5,2.1),(5877,9791,2.4)]


def place(prop, marker, land):
    def p(what, e, n, yaw=0., size=1., name=None, y=None, **extras):
        prop(f"res://props/{what}.tscn", e, n, yaw, size, name, y, extras or None)

    def soft(what, e, n, yaw=0., size=1.):
        p(what, e, n, yaw, size, walk_through=True)

    def someone(who, name, e, n):
        marker("resident", e, n, name, 0, {"resident":who})

    def lamp(e, n):
        p("village/torch", e, n, (e*31+n*17)%360)

    def fence(e, n, yaw, count, step=3.05, size=1.):
        a = math.radians(yaw)
        for i in range(count):
            p("village/fence_wood", e+i*step*math.cos(a), n+i*step*math.sin(a), yaw, size)

    # Somewhere to rest, and where the fallen of this country wake.
    marker("font",6122,9640.5,"SinnersRefugeFont",0,{"raised_basin":True})
    p("village/fountain",6122,9640.5,0,1.,"SinnersRefugeBasin",walk_through=True)

    # ---------------------------------------------------------------- the green
    x,n,size = OVERDUE
    p("refuge/overdue",x,n,0,size,"TheOverdue")
    p("village/bench",6160.5,9652,-60,1.4)
    p("goods/barrel_a",6159,9656.5,0,1.25)
    p("goods/barrel_b",6158.9,9658.2,40,1.2)
    p("goods/bucket_a",6134,9651.2,0,1.3)
    p("village/picnic_table",6139,9643.6,12,1.1)
    p("village/lit_campfire",6131.5,9644,0,1.2)
    for e,m,k in [(6129.4,9645.6,0),(6133.4,9642.2,1),(6129.8,9641.9,0)]:
        p("wood/stump_a" if k else "village/stool",e,m,e*40%360,.8 if k else 1.1)
    # He faces the houses. Somebody knits to his measure.
    e,m = STATUE
    y = land.elevation(e,m)-.08
    p("shrine/whole",e,m,25,1.,"EarthsShrineRefuge",y=y)
    prop("res://props/refuge/shawl.tscn",e,m,25,1.,"EarthsShawl",y,{"walk_through":True})
    p("refuge/slate",6098,9626,8,1.15,"TheSlate")
    p("village/stool",6103.6,9624.4,30,1.1)

    # ---------------------------------------------------------------- seven cabins
    for k,e,m,yaw,s in [(1,6087,9669,10,1.5),(2,6070,9650,14,1.5),(3,6100.5,9678,-4,1.5),(4,6119.5,9672,-10,1.55),
                        (5,6069,9605,-28,1.5),(6,6082,9619,6,1.5),(7,6118.5,9615,-14,1.5)]:
        p(f"refuge/cabin_{k}",e,m,yaw,s,f"RefugeCabin{k}")
    for e,m,yaw in [(6076.8,9643.8,70),(6112.5,9611,96),(6087,9613.6,84),(6094,9675,88)]:
        p("wood/timber_stack",e,m,yaw,.62,number=1+int(e)%3)
    p("wood/stump_a",6089.4,9610.8,0,1.2)
    soft("wood/axe_b",6089.8,9611.2,40,1.4)
    for e,m,yaw in [(6088,9609.6,20),(6091.2,9612.2,110)]:
        soft("wood/branches",e,m,yaw,.75)
    for what,e,m,yaw,s in [("goods/basket_lidded",6078.6,9666.6,0,1.3),("goods/crate_a",6124.4,9667,15,1.2),("goods/barrel_a",6066.2,9644.8,0,1.2),
                           ("goods/bucket_b",6076.4,9613.4,0,1.3),("village/cauldron",6093.5,9664,0,1.3),("village/bench",6104.6,9672.8,180,1.3),
                           ("goods/crate_b",6065.6,9599.4,40,1.2),("village/grindstone",6152.5,9628.8,30,1.15)]:
        p(what,e,m,yaw,s)
    # A length of line wherever there were two posts.
    for e,m,yaw,length,number in [(6093.5,9669.6,-8,6.5,2),(6078,9657.4,24,6.,5),(6088.6,9606.6,-6,7.,1),(6110.6,9671,-24,6.,7),(6128,9611.4,12,7.,4),(6078.4,9633.6,-6,6.5,3)]:
        p("refuge/washing",e,m,yaw,1.,length=length,number=number)
    # Out of doors by choice.
    p("refuge/heap",6100,9606.5,10,1.45,"LateRisersBed")

    # ---------------------------------------------------------------- canoes, on the way to the water
    p("refuge/boat_shed",6153,9624.5,-8,1.35,"CanoeShed")
    p("refuge/half_canoe",6143.6,9620.2,16,1.3,"HalfACanoe")
    p("coastal/canoe",6160.6,9617.6,60,1.4,"TheirCanoe")
    p("village/market_stall",6168,9643,-24,1.25,"MarlsStall")
    p("goods/crate_a",6171.4,9641,20,1.2)
    p("goods/crate_b",6165.2,9640.4,-10,1.2)
    p("goods/chest",6170.6,9645.4,200,1.2)

    # ---------------------------------------------------------------- the gate, and the fences nobody finished
    p("refuge/gate",6050,9629.4,48,1.2,"RefugeGate")
    p("refuge/rails",6045.4,9638.6,100,1.,length=8.,number=3)
    p("refuge/rails",6051.6,9617.6,118,1.,length=9.,number=4)
    fence(6160,9661,62,4)
    fence(6172,9651,20,3)
    fence(6094,9600,-8,4)
    for a,b in [(6055.4,9633.2),(6091.5,9632.6),(6106,9645.8),(6130,9650.5),(6158,9645.6),(6137.4,9627.2),(6161,9627),(6113,9668.5),(6074.6,9638.6),(6103.6,9612)]:
        lamp(a,b)
    # What was left standing, and what has been stuck in the ground since.
    for what,e,m,s in [("trees/birch_a",6094.5,9684,1.),("trees/birch_c",6111,9687,1.1),("trees/spruce_a",6077,9676,1.05),("trees/birch_b",6128,9683,.95),
                       ("trees/spruce_c",6056,9660,.95),("trees/birch_a",6163,9668,1.05),("trees/spruce_b",6139,9671,.9),("trees/sapling_a",6152,9667,1.1)]:
        p(what,e,m,(e*17)%360,s)
    fence(6063,9641,14,3); fence(6060.6,9643.4,100,3)
    fence(6072.6,9613.6,96,3)
    for k,(e,m) in enumerate([(6064.8,9646.6),(6063.6,9644.4),(6080.4,9668.6),(6114.2,9668.4),(6125.6,9669.6),(6090.2,9618.2),(6075.4,9616.4),(6161.8,9655),(6124.4,9611.6),(6063.4,9604.2)]):
        soft("plants/"+["shrub_a","fern_b","shrub_b","celandine"][k%4],e,m,k*47,1.4+.1*(k%3))
    # Down to the bridge one can find in the dark.
    for a,b in [(6196,9575),(6256,9540),(6256,9530),(6355,9540)]:
        lamp(a,b)

    # ---------------------------------------------------------------- the Kettles
    x,n = KETTLES
    for k,(e,m,r) in enumerate(POOLS):
        p("refuge/pool",e,m,[0,24,-26,12,-10][k],1.,f"Kettle{k+1}",length=r,number=k+1)
    p("village/bench",5873.8,9771.4,170,1.35)
    p("refuge/washing",5852.4,9770.4,30,1.,length=5.,number=6)
    p("goods/bucket_a",5866.4,9773.6,0,1.25)
    lamp(5865.6,9769.2); lamp(5884.8,9773.6)
    for e,m,k,s in [(5852,9784,"a",1.3),(5888,9786.6,"c",1.2),(5870.6,9797.4,"e",1.4),(5855.6,9790.4,"b",1.1)]:
        p(f"rocks/mossy_rock_{k}",e,m,e*13%360,s)
    for k in range(9):
        a = k*.7
        soft("plants/fern_"+"abc"[k%3],5870+15.5*math.cos(a),9784+12.5*math.sin(a),k*50,1.4)

    # ---------------------------------------------------------------- what they hang on the far fence, over the bridge
    # It runs down the side of the wood, with a gap where the way goes through. The front is the outside.
    line = [(6394,9562),(6397.5,9540),(6399,9518),(6400,9499)]
    k = 0
    for run in (line,[(6403,9482),(6406,9462),(6404,9444)]):
        for (ax,an),(bx,bn) in zip(run,run[1:]):
            long = math.hypot(bx-ax,bn-an)
            parts = round(long/9.5)
            yaw = math.degrees(math.atan2(bn-an,bx-ax))+180
            for i in range(parts):
                t = (i+.5)/parts
                k += 1
                p("refuge/blanket_rails",ax+(bx-ax)*t,an+(bn-an)*t,yaw,1.,f"BlanketFence{k}",length=round(long/parts,2),number=k)

    # ---------------------------------------------------------------- who lives here
    for who,name,e,m in PEOPLE:
        someone(who,name,e,m)


def inside(x, z):
    """A place in the Overdue's own metres, on the map."""
    e,n,s = OVERDUE
    return round(e+x*s,2),round(n-z*s,2)


# Where each is when they are nowhere else (routines.json has the rest of the day).
PEOPLE = [("nance","Nance",*inside(-3.5,-1.2)),("anders","Anders",*inside(2.55,.29)),("bartle","Bartle",*inside(4.95,2.88)),
          ("una","Una",6104.2,9622.6),("fenn","Fenn",6143.2,9617.4),("teague","Teague",6162.6,9614.6),("marl","Marl",6167.2,9640.),
          ("pell","Pell",6099.,9605.4),("osk","Osk",6101.3,9605.0),("lull","Lull",6053.6,9632.2),("josune","Josune",6109.6,9655.4)]
