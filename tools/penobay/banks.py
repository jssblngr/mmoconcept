"""The banks of Saint Jonn's River, in east/north metres (0.97).

The creator, 28 December: "you shouldn't be able to bring your canoe ashore just
anywhere. Some riverbanks are too high or deeply forested." So a river that bends has
a high cut bank on the outside, gravel on the inside where one can land, and between
them stretches where alder and spruce stand down to the water. What isn't named here
stays open as it was. landscape.py asks this for the ground and wilds.py for the trees.

Stretches go by metres along the middle of the river (landscape.py JONN), from where it
leaves Talon Bend. "right" is the bank on the right hand of whoever goes down it.

    python3 tools/penobay/banks.py      says how much is open and how much is shut
"""
import math

import numpy as np

RIGHT = [(130,290,"cut"),(320,440,"gravel"),(442,500,"wood"),(502,606,"gravel"),(610,720,"wood"),(740,840,"gravel")]
LEFT = [(80,170,"wood"),(176,264,"gravel"),(270,322,"wood"),(450,610,"cut"),(622,726,"gravel"),(740,860,"cut")]
SPAN = (60,860)            # what has been gone over so far
SHUT = ("cut","wood")
BOX = (4760,4880,5300,5800)  # west, south, east, north of all that
HIGH = 2.1                 # metres a cut bank stands over the land behind the beach
FACE = 2.7                 # metres from the water to the brink
FADES = (9,46)             # and from where to where it goes down again inland
THICK = (1.2,10.5)         # metres from the water between which the thickets stand
GRAVEL = 12.               # how wide a landing is
TREES = [("trees/alder_a",4),("trees/willow_a",1.0),("trees/spruce_a",1.3),("trees/spruce_b",1.5),("trees/spruce_c",1.0),("trees/birch_b",.5),("trees/snag_a",.3)]
STONES = [("rocks/shore_rocks_a",2),("rocks/scree_a",1.6),("rocks/shale_flat",1.6),("wood/log_fallen",.35),("wood/branches",.5)]
_kept = {}


def ease(a,b,v):
    t = np.clip((v-a)/(b-a),0,1)
    return t*t*(3-2*t)


def middle():
    """Points down the river every two metres, each with how far down it is."""
    if "middle" not in _kept:
        from scipy.interpolate import CubicSpline
        if __package__:
            from .landscape import JONN
        else:
            from landscape import JONN
        pts = np.asarray(JONN,float)
        t = np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts[:,:2],axis=0),axis=1))]
        fine = CubicSpline(t,pts)(np.arange(0,t[-1],2.))[:,:2]
        _kept["middle"] = fine,np.r_[0,np.cumsum(np.linalg.norm(np.diff(fine,axis=0),axis=1))]
    return _kept["middle"]


def where(x,n):
    """Metres down the river, and whether that is the right bank."""
    from scipy.spatial import cKDTree
    line,along = middle()
    _,k = cKDTree(line).query(np.stack([np.ravel(x),np.ravel(n)],1))
    k = np.clip(k,1,len(line)-2)
    way = line[k+1]-line[k-1]
    off = np.stack([np.ravel(x),np.ravel(n)],1)-line[k]
    right = way[:,0]*off[:,1]-way[:,1]*off[:,0]<0
    return along[k].reshape(np.shape(x)),right.reshape(np.shape(x))


def share(s,right,kind,soft=0.):
    """How much each place belongs to such a stretch: 0 outside, 1 within, easing over soft metres."""
    out = np.zeros(np.shape(s))
    for side,stretches in ((True,RIGHT),(False,LEFT)):
        for a,b,k in stretches:
            if k==kind:
                w = ease(a,a+soft,s)*(1-ease(b-soft,b,s)) if soft else ((s>=a)&(s<b)).astype(float)
                out = np.maximum(out,np.where(right==side,w,0))
    return out


def shape(wet):
    """All of it at once, a metre to a cell: distance from the water, and each kind's share."""
    if "shape" not in _kept:
        from scipy.ndimage import distance_transform_edt
        x0,n0,x1,n1 = BOX
        room = 60
        near = np.asarray(wet.crop((x0-room,n0-room,x1+room,n1+room)))>0
        off = distance_transform_edt(~near)[room:-room,room:-room]
        n,x = np.mgrid[n0:n1,x0:x1]+.5
        s,right = where(x,n)
        # Only this river's banks, and no pool behind them.
        line,_ = middle()
        from scipy.spatial import cKDTree
        far,_ = cKDTree(line).query(np.stack([x.ravel(),n.ravel()],1))
        mine = far.reshape(x.shape)<150
        _kept["shape"] = off,s,right,mine,x,n
    return _kept["shape"]


def sculpt(ground,detail,wet,kinds):
    """The ground: brinks, faces, turf and gravel. detail is landscape.py's, 255 for four metres."""
    from PIL import Image
    grass,sand,water,cliff = kinds
    x0,n0,x1,n1 = BOX
    off,s,right,mine,x,n = shape(wet)
    # Bitten rather than drawn.
    ragged = np.sin(x/5.3+1.7*np.sin(n/7.1))+np.sin(n/4.1+2.1*np.sin(x/9.7))+.7*np.sin(x/1.9+n/2.3)
    cut = share(s,right,"cut",16.)*mine
    brink = FACE+.34*ragged
    lift = cut*(HIGH+.16*ragged)*ease(.2,1.,off/brink)*(1-ease(FADES[0]+2*ragged,FADES[1],off))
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


def touches(ox,oy,size):
    x0,n0,x1,n1 = BOX
    return ox<x1 and ox+size>x0 and oy<n1 and oy+size>n0


def thicket(x,n,wet):
    """How likely a trunk is, of those tried so closely: where the woods come down to the water."""
    s,right = where(x,n)
    stand = share(s,right,"wood",5.)
    return np.where((wet>THICK[0])&(wet<THICK[1]),.97*stand,0)


def landing(x,n,wet):
    """And a stone or a stick of driftwood."""
    s,right = where(x,n)
    return np.where((wet>1.5)&(wet<GRAVEL-1),.10*share(s,right,"gravel",8.),0)


def figures(stretches=((RIGHT,"right"),(LEFT,"left"))):
    a,b = SPAN
    shut = []
    for rows,name in stretches:
        m = np.zeros(b-a,bool)
        for f,t,k in rows:
            if k in SHUT:
                m[max(f-a,0):t-a] = True
        shut.append(m)
        print(f"{name}: {m.sum()} m shut of {b-a}, landings "+", ".join(f"{f} to {t}" for f,t,k in rows if k=="gravel"))
    both = shut[0]&shut[1]
    runs,here = [],0
    for v in np.r_[both,False]:
        if v: here += 1
        elif here: runs.append(here); here = 0
    print(f"open {100-50*(shut[0].mean()+shut[1].mean()):.0f} in 100, both shut at most {max(runs,default=0)} m in one go")


if __name__=="__main__":
    figures()
