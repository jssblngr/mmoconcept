"""The banks of Saint Jonn's River and the Aroostook (0.98), and of the thoroughfare between
Talon Bend and Keg Lake (0.99), in east/north metres.

The creator, 28 December: "you shouldn't be able to bring your canoe ashore just
anywhere. Some riverbanks are too high or deeply forested." So a river that bends has
a high cut bank on the outside, shingle on the inside where one can land, and between
them stretches where alder and spruce stand down to the water. What isn't named here
stays open as it was: the bridges and the mill, the point where the two rivers meet, two long
quiet reaches, and the still water above Tamarak. landscape.py asks this for the ground
and wilds.py for the trees.

Stretches go by metres along the middle of the river (landscape.py JONN, then AROO), from
where it leaves Talon Bend. "right" is the bank on the right hand of whoever goes down it.
A cut bank may say how high it stands. The thoroughfare goes the same way from Talon Bend up
to Keg Lake (frontier.py NARROWS), beginning in the lake itself.

    python3 tools/penobay/banks.py      says how much is open and how much is shut, and
                                        writes the same down for game/tests/banks.gd
"""
import json
import math
from pathlib import Path

import numpy as np

RIGHT = [(130,290,"cut"),(320,440,"gravel"),(442,500,"wood"),(502,606,"gravel"),(610,720,"wood"),(740,840,"gravel"),
         # A quiet reach, then the gate: high on both hands.
         (1190,1325,"cut",3.0),(1345,1430,"gravel"),(1450,1560,"wood"),
         # Past the point where the two rivers meet, down to the mill and Chum's bridge.
         (1960,2075,"wood"),(2120,2200,"gravel"),(2310,2405,"wood"),
         (2700,2775,"gravel"),(2795,2975,"cut",3.0),(2995,3080,"gravel"),
         # Half a kilometre of nothing at all, and the long bend.
         (3550,3670,"wood"),(3690,3768,"gravel"),(3960,4070,"wood"),(4090,4170,"gravel"),(4230,4360,"wood")]
LEFT = [(80,170,"wood"),(176,264,"gravel"),(270,322,"wood"),(450,610,"cut"),(622,726,"gravel"),(740,860,"cut"),
        (1060,1170,"wood"),(1195,1320,"cut"),(1330,1390,"wood"),(1410,1500,"gravel"),
        (2060,2280,"cut"),(2300,2380,"gravel"),
        (2650,2760,"wood"),(2790,2880,"gravel"),(2905,3010,"wood"),
        (3700,3935,"cut",2.6),(3960,4045,"gravel"),(4200,4320,"wood")]
SPAN = (60,4800)           # from the lake to where the river lets go
SHUT = ("cut","wood")
BOX = (4150,2100,5422,5796)  # west, south, east, north of all that
# From Talon Bend: the banks begin at 49 m and end at 247 m, and both mouths stay open.
KEG_RIGHT = [(61,111,"wood"),(121,161,"gravel"),(171,224,"wood")]
KEG_LEFT = [(94,174,"cut",2.8),(184,239,"gravel")]
KEG_SPAN = (49,247)
KEG_BOX = (5470,6490,5730,6760)
# The three above it (0.100), each upstream, from lake to lake. Between Crosswind and Mudpool
# lies the Jam: a landing on both hands before it and after it, since nothing floats under it.
FOOT_RIGHT = [(70,130,"wood"),(150,200,"gravel"),(215,262,"cut",2.6)]
FOOT_LEFT = [(60,112,"cut",2.6),(124,196,"gravel"),(206,262,"wood")]
FOOT_SPAN,FOOT_BOX = (50,275),(5440,7440,5800,7780)
HEAD_RIGHT = [(22,56,"gravel"),(112,152,"gravel"),(168,232,"cut",2.8),(254,306,"wood")]
HEAD_LEFT = [(20,54,"gravel"),(114,150,"gravel"),(164,228,"wood"),(240,300,"gravel")]
HEAD_SPAN,HEAD_BOX = (24,330),(5230,8670,5700,9000)
GATE_RIGHT = [(64,124,"cut",2.6),(138,186,"wood"),(252,306,"gravel")]
GATE_LEFT = [(60,112,"wood"),(126,186,"gravel"),(246,300,"wood")]
GATE_SPAN,GATE_BOX = (52,312),(6070,9330,6470,9710)
STONY = (4150,2100,6446,9700)  # all of them, in whole PIXELs, for world/shingle.png
HIGH = 2.1                 # metres a cut bank stands over the land behind the beach
FACE = 2.7                 # metres from the water to the brink
FADES = (9,46)             # and from where to where it goes down again inland
THICK = (1.2,10.5)         # metres from the water between which the thickets stand
GRAVEL = 12.               # how wide a landing is
# Whoever walks in a thicket is to be seen: crowns stand well apart and never on the side
# of the camera, which looks from the south-east. The rest are bare trunks.
CROWNS = [("trees/alder_a",4),("trees/willow_a",.8),("trees/spruce_a",.8),("trees/spruce_b",1.),("trees/spruce_c",.6),("trees/birch_b",.5)]
BARE = [("deep/pole_a",1.6),("deep/pole_b",1.6),("deep/pole_c",1),("deep/pole_d",1.2),("trees/snag_a",.7),("trees/snag_b",1.4),("trees/sapling_a",2.6)]
SPREAD = 5.2               # metres between two crowns
STONES = [("rocks/shore_rocks_a",2),("rocks/scree_a",2.4),("rocks/shale_flat",2.2),("wood/log_fallen",.35),("wood/branches",.5)]
PIXEL = 8                  # metres to one of world/shingle.png
def ease(a,b,v):
    t = np.clip((v-a)/(b-a),0,1)
    return t*t*(3-2*t)


class Water:
    """One water with banks: its middle, its stretches, and how far from the middle they reach."""
    def __init__(self,name,line,right,left,span,box,wide):
        self.name,self.line,self.right,self.left,self.span,self.box,self.wide = name,line,right,left,span,box,wide
        self.kept = {}

    def middle(self):
        """Points down it every two metres, each with how far down it is."""
        if "middle" not in self.kept:
            fine = self.line()
            self.kept["middle"] = fine,np.r_[0,np.cumsum(np.linalg.norm(np.diff(fine,axis=0),axis=1))]
        return self.kept["middle"]

    def where(self,x,n):
        """Metres down it, whether that is the right bank, and how far from the middle."""
        from scipy.spatial import cKDTree
        line,along = self.middle()
        far,k = cKDTree(line).query(np.stack([np.ravel(x),np.ravel(n)],1))
        k = np.clip(k,1,len(line)-2)
        way = line[k+1]-line[k-1]
        off = np.stack([np.ravel(x),np.ravel(n)],1)-line[k]
        right = way[:,0]*off[:,1]-way[:,1]*off[:,0]<0
        return along[k].reshape(np.shape(x)),right.reshape(np.shape(x)),far.reshape(np.shape(x))

    def share(self,s,right,kind,soft=0.,tall=False):
        """How much each place belongs to such a stretch: 0 outside, 1 within, easing over soft metres."""
        out = np.zeros(np.shape(s))
        for side,stretches in ((True,self.right),(False,self.left)):
            for a,b,k,*high in stretches:
                if k==kind:
                    w = (high[0]/HIGH if high and tall else 1)*(ease(a,a+soft,s)*(1-ease(b-soft,b,s)) if soft else ((s>=a)&(s<b)).astype(float))
                    out = np.maximum(out,np.where(right==side,w,0))
        return out

    def stands(self,x,n,kind,soft):
        """The same for places, and nothing round the corner on a lake's own shore."""
        s,right,far = self.where(x,n)
        return self.share(s,right,kind,soft)*(far<self.wide[0])

    def sculpt(self,ground,detail,wet,kinds):
        """The ground: brinks, faces, turf and gravel. detail is landscape.py's, 255 for four metres."""
        from PIL import Image
        from scipy.ndimage import distance_transform_edt
        grass,sand,water,cliff = kinds
        x0,n0,x1,n1 = self.box
        room = 60
        near = np.asarray(wet.crop((x0-room,n0-room,x1+room,n1+room)))>0
        off = distance_transform_edt(~near)[room:-room,room:-room]
        n,x = np.mgrid[n0:n1,x0:x1]+.5
        s,right,far = self.where(x,n)
        mine = far<self.wide[1](s)      # only this water's banks, and no pool behind them
        share = self.share
        # Bitten rather than drawn.
        ragged = np.sin(x/5.3+1.7*np.sin(n/7.1))+np.sin(n/4.1+2.1*np.sin(x/9.7))+.7*np.sin(x/1.9+n/2.3)
        cut = share(s,right,"cut",16.)*mine
        brink = FACE+.34*ragged
        # The wall begins a metre out, or its foot would lift the water's edge.
        lift = share(s,right,"cut",16.,True)*mine*(HIGH+.16*ragged)*ease(0,1.,(off-1.1)/(brink-1.1))*(1-ease(FADES[0]+2*ragged,FADES[1],off))
        box = (slice(n0,n1),slice(x0,x1))
        detail[box] = np.maximum(detail[box],np.round(np.clip(lift,0,4)*255/4).astype(np.uint8))
        now = np.asarray(ground.crop((x0,n0,x1,n1))).copy()
        dry = (now!=water)&(off>0)&mine
        wood = share(s,right,"wood",6.)*mine
        now[dry&(now==sand)&((cut>.35)|(wood>.5))&(off<14)] = grass
        now[dry&(cut*HIGH>.75)&(off<brink)] = cliff
        gravel = share(s,right,"gravel",10.)*mine
        now[dry&(now==grass)&(gravel>.3)&(off<GRAVEL*gravel+.8*ragged)] = sand
        ground.paste(Image.fromarray(now),(x0,n0))

    def figures(self):
        a,b = self.span
        shut = []
        for rows,name in ((self.right,"right"),(self.left,"left")):
            m = np.zeros(b-a,bool)
            for f,t,k,*_ in rows:
                if k in SHUT:
                    m[max(f-a,0):t-a] = True
            shut.append(m)
            print(f"{self.name}, {name}: {m.sum()} m shut of {b-a}, landings "+", ".join(f"{r[0]} to {r[1]}" for r in rows if r[2]=="gravel"))
        runs,here = [],0
        for v in np.r_[shut[0]&shut[1],False]:
            if v: here += 1
            elif here: runs.append(here); here = 0
        km = min(1000,b-a)
        most = np.convolve(shut[0]+shut[1].astype(float),np.ones(km)/(2*km),"valid").max()
        print(f"open {100-50*(shut[0].mean()+shut[1].mean()):.0f} in 100, in the closest {km} m {100-100*most:.0f}, both shut at most {max(runs,default=0)} m in one go")

    def written(self):
        """What game/tests/banks.gd goes by: a place every five metres, and the stretches."""
        line,along = self.middle()
        points = []
        for s in range(self.span[0],min(self.span[1],int(along[-1])-4),5):
            k = int(np.clip(np.searchsorted(along,s),2,len(line)-3))
            way = line[k+2]-line[k-2]
            way = way/np.hypot(*way)
            points.append([s,*(round(float(v),3) for v in (*line[k],*way))])
        return {"name":self.name,"plan":[self.right,self.left],"points":points}


def smooth(points):
    from scipy.interpolate import CubicSpline
    pts = np.asarray(points,float)
    t = np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts[:,:2],axis=0),axis=1))]
    return CubicSpline(t,pts)(np.arange(0,t[-1],2.))[:,:2]


def the_river():
    if __package__:
        from .landscape import AROO,JONN
    else:
        from landscape import AROO,JONN
    down = smooth(AROO)
    meet = np.argmin(np.hypot(*(down-JONN[-1][:2]).T))
    ends = np.argmax(down[:,1]<1885)
    return np.r_[smooth(JONN),down[meet:ends+1]]


def the_thoroughfare(which=0,turned=True):
    if __package__:
        from .frontier import NARROWS
    else:
        from frontier import NARROWS
    return smooth(NARROWS[which][::-1] if turned else NARROWS[which])


WATERS = [Water("river",the_river,RIGHT,LEFT,SPAN,BOX,(np.inf,lambda s: np.where(s<900,150,172))),
          Water("thoroughfare",the_thoroughfare,KEG_RIGHT,KEG_LEFT,KEG_SPAN,KEG_BOX,(46.,lambda s: 78.)),
          Water("foot of Crosswind",lambda: the_thoroughfare(1),FOOT_RIGHT,FOOT_LEFT,FOOT_SPAN,FOOT_BOX,(46.,lambda s: 72.)),
          Water("way to Mudpool",lambda: the_thoroughfare(2,False),HEAD_RIGHT,HEAD_LEFT,HEAD_SPAN,HEAD_BOX,(46.,lambda s: 72.)),
          Water("way to Longreach",lambda: the_thoroughfare(3,False),GATE_RIGHT,GATE_LEFT,GATE_SPAN,GATE_BOX,(46.,lambda s: 72.))]


def sculpt(ground,detail,wet,kinds):
    for w in WATERS:
        w.sculpt(ground,detail,wet,kinds)


def touches(ox,oy,size,waters=None):
    return any(ox<x1 and ox+size>x0 and oy<n1 and oy+size>n0 for x0,n0,x1,n1 in (w.box for w in waters or WATERS))


def stands(x,n,kind,soft):
    return np.maximum.reduce([w.stands(x,n,kind,soft) for w in WATERS])


def stony():
    """Where sand is shingle: world/shingle.png, north at the top. The ground shader reads it."""
    from PIL import Image
    x0,n0,x1,n1 = STONY
    n,x = np.mgrid[n0+PIXEL/2:n1:PIXEL,x0+PIXEL/2:x1:PIXEL]
    out = np.zeros(x.shape)
    for w in WATERS:
        a,b,c,d = w.box
        out = np.maximum(out,w.stands(x,n,"gravel",10.)*((x>a)&(x<c)&(n>b)&(n<d)))
    return Image.fromarray(np.uint8(np.round(255*out))[::-1])


def thicket(x,n,wet):
    """How likely a trunk is, of those tried so closely: where the woods come down to the water."""
    return np.where((wet>THICK[0])&(wet<THICK[1]),.97*stands(x,n,"wood",5.),0)


def crown(x,n,wet):
    """Whether a crown may stand here at all, or would hide the thicket from the camera."""
    w = min(WATERS,key=lambda w: w.where(np.array([x]),np.array([n]))[2][0])
    line,along = w.middle()
    s = w.where(np.array([x]),np.array([n]))[0]
    mid = line[np.argmin(abs(along-s[0]))]
    toward = (mid[0]-x)*.5-(mid[1]-n)*.866      # the water lies towards the camera
    return wet>5.5 if toward>0 else wet<7.


def landing(x,n,wet):
    """And a stone or a stick of driftwood."""
    return np.where((wet>1.5)&(wet<GRAVEL-1),.17*stands(x,n,"gravel",8.),0)


if __name__=="__main__":
    for w in WATERS:
        w.figures()
    (Path(__file__).resolve().parents[2]/"game/tests/banks.json").write_text(json.dumps([w.written() for w in WATERS],separators=(",",":")))
