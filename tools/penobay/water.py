"""Work out how the Reach's water moves, from its own banks (0.45).

    python3 tools/penobay/water.py

Reads the painted ground (every tile's picture, and the regional one beyond
them) and writes game/world/water.png, one pixel every two metres:

  red, green  the river current, metres a second east and north
  blue        distance to the shore, up to 47 m out and 16 m up the beach
  alpha       below 128 how broken the river is (rapids and their wakes),
              above 128 how open the coast is to the ocean

Rivers are solved as steady shallow water: what goes in comes out, deeper
water runs faster, and a narrow place runs faster still. Nothing is drawn by
hand, so a repainted bank only needs this run again. Players never load the
solver, only its picture. Requires Pillow, numpy and scipy.
"""
import re
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter, label, map_coordinates
from scipy.sparse import coo_matrix
from scipy.sparse.linalg import spsolve

from landscape import RAPIDS

ROOT = Path(__file__).resolve().parents[2]
WORLD = ROOT / "game" / "world"
PALETTE = np.array([(90,140,50), (140,95,55), (160,160,160), (230,210,140), (40,80,200), (60,55,50)], float)
WATER = 4
TILE, GRID_W, GRID_H = 192, 36, 44
STEP = 2
# The part of the Reach that has water and can be walked, in metres.
WEST, EAST, SOUTH, NORTH = 384, 2496, 1728, 6528
OUT, UP = 47.75, 16.0          # how far the distance to shore is kept
FASTEST = 4.0                  # metres a second at the ends of the scale

# Each river: where it rises and where it leaves (circles), the box it is
# solved in, and how fast its quicker water runs.
RIVERS = [
    # Moonpool's northern breach feeds the Aroo, which leaves to the east.
    # The pool is deep and slow. A sandbar joins Seren's islet to the shore.
    dict(name="Aroo", rise=(1010,6215,60), leave=(2690,5345,130), box=(940,5000,2700,6420), quick=3.1,
         pools=[(1420,6060,330,90,9.)], bar=(1440,6020,34)),
    # The Wend rises in the pool below the east road and ends in the marsh.
    dict(name="Wend", rise=(2106,3816,22), leave=(2186,2925,40), box=(1920,2820,2440,3880), quick=3.3),
]
# Water that keeps still whatever the ocean does: Moonpool, where the stones
# and the spring move the water themselves. x, n, radius, edge.
CALM = [(1330,6020,330,70)]
# Harbours break the swell. x, n, radius, edge, what is left of it.
HARBOURS = [(1296,3930,46,46,.38)]


def kinds():
    """The whole region at 1 m, south at row zero. Only water matters here."""
    macro = np.asarray(Image.open(WORLD/"macro_ground.png").convert("RGB")).astype(float)
    wet = np.argmin(((macro[:,:,None]-PALETTE)**2).sum(-1),-1)==WATER
    wet = np.repeat(np.repeat(wet[::-1],4,0),4,1)
    for path in sorted((WORLD/"tiles").glob("*_ground.png")):
        at = re.fullmatch(r"(\d+)_(\d+)_ground",path.stem)
        if not at:
            continue
        gx,gy = int(at[1]),int(at[2])
        a = np.asarray(Image.open(path).convert("RGB")).astype(float)
        tile = np.argmin(((a[:,:,None]-PALETTE)**2).sum(-1),-1)==WATER
        wet[gy*TILE:(gy+1)*TILE,gx*TILE:(gx+1)*TILE] = tile[::-1]
    return wet


def ease(a, b, v):
    t = np.clip((v-a)/(b-a),0,1)
    return t*t*(3-2*t)


def current(wet, river):
    """Steady flow by the diffusive form of the shallow water equations:
    div(K grad level) = 0, where K = depth^(5/3) / (roughness sqrt(slope))."""
    x0,n0,x1,n1 = river["box"]
    n,x = np.mgrid[n0+STEP/2:n1:STEP,x0+STEP/2:x1:STEP]
    # A cell is water when most of it is.
    part = wet[n0:n1,x0:x1].reshape(len(n),STEP,-1,STEP).mean((1,3))>.5
    for a,b,r,_ in RAPIDS:
        part &= np.hypot(x-a,n-b)>r
    rise = np.hypot(x-river["rise"][0],n-river["rise"][1])<river["rise"][2]
    leave = np.hypot(x-river["leave"][0],n-river["leave"][1])<river["leave"][2]
    pools,_ = label(part)
    pool = np.bincount(pools[rise & part]).argmax()
    here = pools==pool
    assert (here & leave).any(), river["name"]+" does not reach where it should leave"
    bank = distance_transform_edt(here)*STEP
    depth = .15+np.minimum(bank*.13,2.6)
    for a,b,r,edge,deep in river.get("pools",[]):
        depth += deep*(1-ease(r-edge,r,np.hypot(x-a,n-b)))*ease(0,40,bank)
    if "bar" in river:
        a,b,r = river["bar"]
        depth = np.where(np.hypot(x-a,n-b)<r,.05,depth)
    index = np.full(here.shape,-1)
    index[here] = np.arange(here.sum())
    size = here.sum()
    give = np.where(rise & here,1.,0.)
    give /= give.sum()
    take = leave & here
    K = depth**(5/3)
    for _ in range(5):
        rows,cols,vals = [],[],[]
        diagonal = np.where(take[here],1e3,0.)
        for a,b in [((slice(None),slice(None,-1)),(slice(None),slice(1,None))),
                    ((slice(None,-1),slice(None)),(slice(1,None),slice(None)))]:
            both = here[a] & here[b]
            k = (2*K[a]*K[b]/(K[a]+K[b]))[both]
            i,j = index[a][both],index[b][both]
            rows += [i,j]; cols += [j,i]; vals += [-k,-k]
            diagonal += np.bincount(i,k,size)+np.bincount(j,k,size)
        rows.append(np.arange(size)); cols.append(np.arange(size)); vals.append(diagonal)
        A = coo_matrix((np.concatenate(vals),(np.concatenate(rows),np.concatenate(cols))),(size,size)).tocsc()
        level = np.zeros(here.shape)
        level[here] = spsolve(A,give[here])
        # Slopes across the cell walls, never through a bank.
        east = np.zeros(here.shape); north = np.zeros(here.shape); ways = np.zeros(here.shape); up = np.zeros(here.shape)
        e = here[:,:-1] & here[:,1:]; d = np.where(e,level[:,:-1]-level[:,1:],0)/STEP
        east[:,:-1] += d*.5; east[:,1:] += d*.5
        e = here[:-1] & here[1:]; d = np.where(e,level[:-1]-level[1:],0)/STEP
        north[:-1] += d*.5; north[1:] += d*.5
        slope = np.hypot(east,north)
        fresh = depth**(5/3)/np.sqrt(np.maximum(slope,slope[here].mean()*.02))
        K = np.where(here,np.sqrt(K*fresh/ (fresh[here].mean()/K[here].mean())),0)+1e-12
    u,v = K*east/depth*here,K*north/depth*here
    speed = np.hypot(u,v)
    # Judge the pace away from the pools at either end.
    clear = here & ~rise & ~leave
    scale = river["quick"]/np.percentile(speed[clear],95)
    u,v,speed = u*scale,v*scale,speed*scale
    top = np.maximum(speed/(FASTEST*.97),1)
    u,v,speed = u/top,v/top,speed/top
    # Where the water tears past a rock or a bank it breaks, and the broken
    # water is carried off downstream, fading as it goes.
    shear = np.hypot(np.hypot(*np.gradient(u,STEP)),np.hypot(*np.gradient(v,STEP)))
    near = np.zeros(here.shape)
    for a,b,r,_ in RAPIDS:
        near = np.maximum(near,1-ease(r,r+5,np.hypot(x-a,n-b)))
    source = np.clip(ease(.9,2.4,speed)*(near*1.25+ease(.30,.9,shear)*.35),0,1)*here
    broken = source.copy()
    row,col = np.mgrid[:here.shape[0],:here.shape[1]].astype(float)
    dt = .5
    for _ in range(26):
        broken = np.maximum(source,.945*map_coordinates(broken,[row-v*dt/STEP,col-u*dt/STEP],order=1)*here)
    broken = gaussian_filter(broken,.7)
    # Carry the current on under the rocks and banks, so that reading between
    # pixels never finds a hole in it.
    whole = gaussian_filter(here.astype(float),1.6)+1e-6
    soft = here+(1-here)*ease(.0,.35,whole)
    u = np.where(here,u,gaussian_filter(u,1.6)/whole*soft)
    v = np.where(here,v,gaussian_filter(v,1.6)/whole*soft)
    broken = np.where(here,broken,gaussian_filter(broken,1.6)/whole*soft)
    print("%s: %d cells, quickest %.1f m/s, middle %.1f, broken %.1f%%" % (river["name"],size,speed.max(),np.median(speed[clear]),100*(broken[here]>.3).mean()))
    return x,n,u,v,broken,here,whole>.02


def openness(wet):
    """How much open ocean lies to windward of each place, 0 to 1."""
    coarse = 16
    sea = wet[:GRID_H*TILE,:GRID_W*TILE].reshape(GRID_H*TILE//coarse,coarse,-1,coarse).mean((1,3))>.5
    row,col = np.mgrid[:sea.shape[0],:sea.shape[1]].astype(float)
    total = np.zeros(sea.shape); weight = 0
    for k in range(16):
        angle = k*np.pi/8
        # The swell comes out of the west.
        w = max(0,-np.cos(angle))**.7
        if w<.05:
            continue
        clear = np.ones(sea.shape); far = np.zeros(sea.shape)
        for step in range(1,46):
            at = [row+np.sin(angle)*step,col+np.cos(angle)*step]
            # Past the western edge of the picture there is only sea.
            clear *= map_coordinates(sea.astype(float),at,order=1,mode="nearest")>.5
            far += clear
        total += w*np.clip(far/45,0,1); weight += w
    return total/weight


def main():
    wet = kinds()
    shape = ((NORTH-SOUTH)//STEP,(EAST-WEST)//STEP)
    n,x = np.mgrid[SOUTH+STEP/2:NORTH:STEP,WEST+STEP/2:EAST:STEP]
    flow = np.zeros(shape+(2,)); broken = np.zeros(shape)
    for river in RIVERS:
        a,b,u,v,t,here,near = current(wet,river)
        rows = ((b[:,0]-SOUTH)//STEP).astype(int); cols = ((a[0]-WEST)//STEP).astype(int)
        ok = (cols>=0)&(cols<shape[1]); r0,c0 = rows[0],cols[0]
        box = (slice(r0,r0+len(rows)),slice(c0,c0+ok.sum()))
        flow[box][near[:,ok]] = np.stack([u,v],-1)[:,ok][near[:,ok]]
        broken[box] = np.maximum(broken[box],t[:,ok])
    # Distance at one metre, read at the middle of each pixel.
    part = wet[SOUTH-64:NORTH+64,WEST-64:EAST+64]
    signed = np.where(part,distance_transform_edt(part)-.5,.5-distance_transform_edt(~part))
    at = [(n-SOUTH+64-.5),(x-WEST+64-.5)]
    signed = map_coordinates(signed,at,order=1)
    signed = gaussian_filter(signed,.8)
    # Only water the ocean reaches has surf and tide.
    pools,_ = label(wet[::4,::4])
    ocean = pools==pools[4000//4,8]
    reach = distance_transform_edt(~ocean)*4
    reach = map_coordinates(reach,[n/4,x/4],order=1)<34
    open_ = map_coordinates(gaussian_filter(openness(wet),1.2),[n/16-.5,x/16-.5],order=1)
    open_ = np.clip(open_*1.45,.16,1)*reach
    for a,b,r,edge in CALM:
        open_ *= ease(r,r+edge,np.hypot(x-a,n-b))
    # The river mouth is river. East of Moonpool no swell arrives.
    open_ *= 1-ease(1180,1330,x)*(n>5700)*(n<6420)
    open_ *= 1-ease(1560,1640,x)
    for a,b,r,edge,left in HARBOURS:
        open_ *= left+(1-left)*ease(r,r+edge,np.hypot(x-a,n-b))
    # Rivers give way to the sea where they meet it.
    quiet = 1-ease(.0,.25,open_)
    flow *= quiet[...,None]; broken *= quiet
    out = np.zeros(shape+(4,),np.uint8)
    out[...,0] = np.clip(np.round(128+flow[...,0]*127/FASTEST),0,255)
    out[...,1] = np.clip(np.round(128+flow[...,1]*127/FASTEST),0,255)
    out[...,2] = np.clip(np.round((np.clip(signed,-UP,OUT)+UP)*4),0,255)
    out[...,3] = np.clip(np.round(128+open_*127-broken*127),1,255)
    Image.fromarray(out[::-1]).save(WORLD/"water.png",optimize=True)
    print("water.png %d x %d, %.0f KB" % (shape[1],shape[0],(WORLD/"water.png").stat().st_size/1024))


if __name__ == "__main__":
    main()
