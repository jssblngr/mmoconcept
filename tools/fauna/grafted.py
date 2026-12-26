"""The thing in the Blackspruce: a cracked stone wrapped in roots, on arms that
were never meant for it. Its stones are separate pieces with a bone each, so it
can come apart. game/grafted.gd moves it. See clay.py.

Limbs, in the order the game bends them: front left, front right (the long one),
back left, back right (the short one), one that grows out of the back and only
feels about, and one that is dead and drags behind.
"""
import math

import numpy as np
from scipy.spatial import ConvexHull, HalfspaceIntersection

from clay import Clay, STONE, BARK, WOOD, HORN, curve, ease, hexed, mix, noise, unit

MID = np.array([0,.50,.02])
HALF = np.array([.245,.20,.32])
LIMBS = [
    ("leg0","_L",[(-.17,.50,-.20),(-.45,.55,-.27),(-.46,.11,-.50),(-.48,0,-.57)],[.060,.047,.031]),
    ("leg0","_R",[(.17,.52,-.18),(.56,.67,-.30),(.60,.13,-.93),(.62,0,-1.02)],[.068,.052,.034]),
    ("leg1","_L",[(-.18,.46,.21),(-.47,.50,.40),(-.38,.10,.50),(-.39,0,.43)],[.058,.044,.029]),
    ("leg1","_R",[(.18,.44,.17),(.38,.47,.10),(.36,.10,.33),(.38,0,.26)],[.052,.040,.027]),
    ("leg2","_L",[(-.07,.67,.10),(-.22,.90,.05),(-.27,.80,-.30),(-.28,.75,-.38)],[.038,.027,.019]),
    ("leg2","_R",[(.10,.42,.27),(.22,.26,.50),(.25,.045,.80),(.27,.012,.88)],[.042,.033,.022]),
]


def cells(rng):
    """The boulder, cracked: its hull cut into cells that stand a little apart."""
    seeds = np.array([(-.12,.09,-.17),(.11,.10,-.13),(-.13,.02,.03),(.02,.15,.03),(.15,.0,.06),(-.08,.08,.19),
                      (.10,.07,.21),(.0,-.11,-.10),(.0,-.10,.13)])
    n = unit(rng.normal(size=(34,3)))
    hull = [(d,np.linalg.norm(d*HALF)*rng.uniform(.93,1.04)) for d in n]
    out = []
    for i,s in enumerate(seeds):
        planes = [np.r_[d,-h] for d,h in hull]
        for j,t in enumerate(seeds):
            if i!=j:
                d = unit(t-s)
                planes.append(np.r_[d,-(d@(s+t)/2-.0075)])
        inside = s*.8
        hs = HalfspaceIntersection(np.array(planes),inside)
        p = np.unique(np.round(hs.intersections,4),axis=0)
        # Knock the corners off: every corner becomes one point per edge.
        h = ConvexHull(p)
        mid = p.mean(0)
        q = []
        for a,b in {tuple(sorted(e)) for f in h.simplices for e in ((f[0],f[1]),(f[1],f[2]),(f[0],f[2]))}:
            if np.linalg.norm(p[a]-p[b])>.055:
                q += [p[a]+(p[b]-p[a])*.16,p[b]+(p[a]-p[b])*.16]
        q = np.array(q) if len(q)>8 else p
        q = q[farthest(q,18)]
        out.append((mid,q))
    return out


def farthest(p,count):
    """So many of the points, spread as widely as they go."""
    if len(p)<=count:
        return np.arange(len(p))
    take = [int(np.argmax(np.linalg.norm(p-p.mean(0),axis=1)))]
    d = np.linalg.norm(p-p[take[0]],axis=1)
    while len(take)<count:
        take.append(int(np.argmax(d)))
        d = np.minimum(d,np.linalg.norm(p-p[take[-1]],axis=1))
    return np.array(take)


def rock(c,name,mid,q,rng):
    h = ConvexHull(q)
    v,n,k = [],[],[]
    tone = rng.uniform(.70,.96)
    for f,e in zip(h.simplices,h.equations):
        a = q[f]
        if np.cross(a[1]-a[0],a[2]-a[0])@e[:3]<0:
            a = a[::-1]
        for p in a:
            out = unit(p-mid)
            v.append(p+MID); n.append(unit(e[:3]+out*.35))
    v,n = np.array(v),np.array(n)
    col = np.tile(hexed("98805a"),(len(v),1))*tone
    col = mix(col,hexed("735d40"),ease(.45,.7,noise(v,.11,3)))
    # Lichen above, damp and dirt below.
    col = mix(col,hexed("a19f82"),ease(.55,.75,noise(v,.07,8))*ease(.1,.7,n[:,1])*.75)
    col = mix(col,hexed("625c30"),ease(.40,.62,noise(v,.13,12))*ease(.15,.8,n[:,1])*.8)
    col = mix(col,hexed("3d3a36"),ease(.0,-.7,n[:,1])*.7)
    c.piece(v,n,np.arange(len(v)).reshape(-1,3),col,STONE,.6,c.weigh(name,len(v)))


def gnarl(part,r,seed):
    """Lumps, hollows and a ridge that winds round: nothing in it is straight."""
    v = part["v"]
    lump = noise(v,.055,seed)-.5
    part["v"] = v+part["n"]*(lump*r*.95)[:,None]
    part["c"] = np.clip(part["c"]*(.72+.62*noise(v,.045,seed+3))[:,None],0,1)


def on(a,b,r=1.02):
    """A point on the stone, by angle round and height: 0 is the front, 90 the right."""
    a,b = math.radians(a),math.radians(b)
    d = np.array([math.sin(a)*math.cos(b),math.sin(b),-math.cos(a)*math.cos(b)])
    return MID+d/np.linalg.norm(d/HALF)*r


def hand(c,bone,wrist,tip,out,size,color,nail,fingers=4,flat=True):
    """Too long in the finger, and one finger too few."""
    wrist,tip,out = (np.asarray(q,float) for q in (wrist,tip,out))
    go = unit(out*[1,0,1]) if flat else unit(out)
    side = unit(np.cross(go,[0,1,0]))
    palm = wrist*.35+tip*.65+np.array([0,.012,0])
    c.tube([wrist,palm,palm+go*size*.25],[size*.20,size*.27,size*.20],bone,color,BARK,.5,sides=5,steps=2,flat=.6,face=(0,1,0))
    for i in range(fingers):
        t = i/(fingers-1)*2-1
        a = go*math.cos(t*.85)+side*math.sin(t*.85)
        long = size*(1.0-.22*abs(t+.25))
        root = palm+go*size*.10+side*t*size*.18
        knuckle = root+a*long*.5+np.array([0,size*.20,0])
        end = root+a*long
        end[1] = max(.004,tip[1]-.004) if flat else end[1]-size*.15
        c.tube([root,knuckle,end],[size*.085,size*.075,.004],bone,color,BARK,.4,sides=4,steps=2,tip=nail)
    if flat:                    # the thumb, set too far back
        root = wrist*.5+tip*.5
        c.tube([root,root-side*size*.42+go*size*.08+[0,-root[1]*.8,0]],[size*.075,.004],bone,color,BARK,.4,sides=4,steps=1,tip=nail)


def grafted():
    rng = np.random.default_rng(11)
    c = Clay("grafted",detail=1.4)
    B,D,W = "6e4f3a","46332a","b9925f"
    c.bone("root",MID); c.bone("husk",MID,"root"); c.bone("core",MID,"husk")
    c.bone("neck",(-.03,.50,-.28),"root"); c.bone("head",(-.045,.455,-.375),"neck")
    stones = cells(rng)
    for i,(m,q) in enumerate(stones):
        c.bone(f"stone{i}",m+MID,"root")
    for pair,tag,p,_ in LIMBS:
        last = "root"
        for seg,at in zip("abct",p):
            last = c.bone(pair+seg+tag,at,last)
    for i,(m,q) in enumerate(stones):
        rock(c,f"stone{i}",m,q,rng)
    # What shows between the stones: dark, and roots all through.
    core = ConvexHull(unit(rng.normal(size=(26,3))))
    pts = core.points*HALF*.84
    f = np.array([t if np.cross(pts[t[1]]-pts[t[0]],pts[t[2]]-pts[t[0]])@pts[t[0]]>0 else t[::-1] for t in core.simplices])
    c.piece(pts+MID,unit(pts),f,np.tile(hexed("211a17"),(len(pts),1)),BARK,1.,c.weigh("core",len(pts)))
    # Roots over the stone. They start where the limbs do.
    ways = [
        [(-42,4),(-62,34),(-105,48),(-150,36),(170,12)],
        [(40,8),(52,40),(92,56),(140,40),(160,6)],
        [(-30,2),(-8,34),(20,66),(150,62),(178,30)],
        [(40,8),(14,20),(-26,30),(-58,22),(-92,6),(-126,-8)],
        [(-146,-4),(-120,26),(-96,60),(20,74),(78,40),(96,6)],
        [(130,-8),(104,16),(66,20),(34,-14),(0,-24)],
        [(-92,6),(-70,-20),(-20,-32),(30,-40),(80,-34),(124,-14)],
        [(-150,36),(-172,48),(165,40),(140,20)],
    ]
    for i,w in enumerate(ways):
        p = [on(a,b,1.03+.03*math.sin(i*2.1+j*1.7)) for j,(a,b) in enumerate(w)]
        r = [.027,.022,.018,.014,.008] if i<5 else [.018,.015,.012,.006]
        c.tube(p,r,"husk",B if i%2 else "7a5942",BARK,.8,sides=5 if i<4 else 4,steps=len(p)*2-2,back=D)
    # A few ends that never took hold.
    for a,b,l in [(-70,40,.13),(118,38,.12),(170,24,.15),(30,52,.09)]:
        s = on(a,b); o = unit(s-MID)
        c.tube([s,s+o*l*.6+[0,l*.15,0],s+o*l+[l*.25,l*.5,0]],[.011,.007,.001],"husk",B,BARK,.6,sides=3,steps=2)
    # Arms. Each long bone is knotted and bent the wrong way in the middle.
    for k,(pair,tag,p,r) in enumerate(LIMBS):
        p = [np.array(q,float) for q in p]
        for i,seg in enumerate("ab"):
            a,b = p[i],p[i+1]
            d = b-a
            long = np.linalg.norm(d)
            off = unit(np.cross(d,[.3*(-1)**k,1,.2]))*long
            up = unit(np.cross(d,off))*long
            r0,r1 = r[i],r[i+1]
            # The forearm is broken a hand's breadth below the elbow and has
            # grown on crooked. That's where it bends; the joint hardly shows.
            way = ([a,a+d*.24+off*.09,a+d*.52+up*.05,a+d*.78-off*.05,b] if i==0 else
                [a-unit(d)*r0*.7,a+d*.22-off*.13,a+d*.45+up*.06+off*.05,a+d*.74+off*.02,b])
            fat = ([1.18,.80,1.02,.74,1.12,.95] if i==0 else [.95,1.16,.70,.92,.62,.66])
            rr = [(r0+(r1-r0)*j/5)*f for j,f in enumerate(fat)]
            c.tube(way,rr,pair+seg+tag,B if k%2 else "775741",BARK,.9,sides=6 if k<4 else 5,steps=6 if k<4 else 5,back=D,face=(0,1,0),flat=.80)
            gnarl(c.pieces[-1],r0,k*7+i)
        e = p[1]; o = unit(p[1]-(p[0]+p[2])/2)
        if k>3:
            c.tube([e-o*.02,e+o*.06],[r[1]*.8,.002],pair+"a"+tag,B,BARK,.7,sides=4,steps=1)      # snags on the two that carry nothing
        out = p[3]-p[2] if k!=4 else np.array([-.15,-.2,-1.])
        hand(c,pair+"c"+tag,p[2],p[3],out,[.25,.31,.22,.19,.20,.19][k],B,"3a2b24",fingers=[4,4,3,3,4,3][k],flat=k!=4)
    # The neck, two roots gone round each other, and the head: crown down.
    n0,h0 = c.at["neck"],c.at["head"]
    for s in (-1,1):
        c.tube([n0+[s*.05,.02,.05],n0+[-s*.025,.0,-.03],h0+[s*.012,-.01,0]],[.026,.018,.014],["neck","neck","head"],B,BARK,.8,sides=4,steps=4)
    head(c,h0,W)
    # Shelves of fungus, all on one side.
    for i,(a,b,w) in enumerate([(-128,52,.085),(-112,34,.105),(-134,24,.09),(-98,56,.06),(-152,42,.07),(-118,12,.075),(-86,30,.055)]):
        at = on(a,b,.99)
        near = int(np.argmin([np.linalg.norm(q+MID-at,axis=1).min() for _,q in stones]))
        shelf(c,f"stone{near}",at,unit((at-MID)/HALF**2),w,i)
    return c


def shelf(c,bone,at,out,w,seed):
    out = unit(out*[1,.35,1])
    side = unit(np.cross(out,[0,1,0])); up = np.cross(side,out)
    v,n,k = [],[],[]
    seg = 6
    for ring,(r,y,col) in enumerate([(0,.30,"6d573c"),(.62,.26,"9c8258"),(1,.05,"cfbd92"),(.55,-.16,"7d6a4c")]):
        for j in range(seg+1):
            a = math.pi*j/seg
            rr = r*w*(1+.10*math.sin(j*2.3+seed))
            v.append(at+side*math.cos(a)*rr*1.15+out*(math.sin(a)*rr-.012)+up*y*w)
            n.append(unit(up*(1 if ring<2 else .2 if ring==2 else -1)+(out*math.sin(a)+side*math.cos(a))*(.2 if ring<2 else .8)))
            k.append(hexed(col))
    f = []
    for ring in range(3):
        for j in range(seg):
            a = ring*(seg+1)+j; b = a+seg+1
            f += [(a,b,a+1),(a+1,b,b+1)] if ring else [(a,b,b+1)]
    f,v = np.array(f),np.array(v)
    q = np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
    if np.sum(np.einsum("ij,ij->i",q,np.array(n)[f].mean(1)))<0:
        f = f[:,::-1]
    c.piece(v,n,f,np.array(k),HORN,.25,c.weigh(bone,len(v)))


def head(c,at,color):
    """An egg of worn wood, its wide end down, split where a mouth would be if
    it hung the right way up. Nothing else on it."""
    seg = 12
    tall,wide,deep = .27,.095,.088
    rings = [.02,.12,.24,"crack",.44,.60,.76,.89,.975]
    v,n,k,f = [],[],[],[]
    def ring(t,jag=0.,shrink=1.,dark=0.):
        first = len(v)
        r = math.sin(math.pi*t**.80)**.72*shrink
        for j in range(seg):
            a = math.tau*j/seg
            front = max(0,-math.cos(a))
            y = -t*tall+jag*(1 if j%2 else -1)*(.35+front)
            p = np.array([math.sin(a)*wide*r,y+.012,math.cos(a)*deep*r-.02*math.sin(math.pi*t)])
            v.append(at+p)
            n.append(unit([math.sin(a),(.5-t)*2.2*(1 if t<.12 or t>.6 else .35),math.cos(a)]))
            q = mix(hexed(color),hexed("8a673f"),np.asarray(ease(.4,.75,float(noise(np.array(p*[1,.18,1]),.022,5)))*.7))
            q = q*(1-.35*ease(.75,1.,t))
            k.append(mix(q,hexed("15100d"),np.asarray(dark)))
        return first
    last = None
    def join(a,b):
        for j in range(seg):
            i = (j+1)%seg
            f.extend([(a+j,b+j,a+i),(a+i,b+j,b+i)])
    for t in rings:
        if t=="crack":
            a = ring(.315,.011); join(last,a)
            b = ring(.325,.011,.90,1.); join(a,b)
            d = ring(.345,.011,.90,1.); join(b,d)
            now = ring(.355,.011); join(d,now)
        else:
            now = ring(t)
            if last is not None:
                join(last,now)
        last = now
    for end,t in ((0,0.),(last,1.)):
        v.append(at+np.array([0,-t*tall+.012,0])); n.append(np.array([0,1-2*t,0])); k.append(hexed(color)*.7)
        for j in range(seg):
            f.append((len(v)-1,end+j,end+(j+1)%seg) if t==0 else (len(v)-1,end+(j+1)%seg,end+j))
    f,v = np.array(f),np.array(v)
    q = np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
    flip = np.einsum("ij,ij->i",q,np.array(n)[f].mean(1))<0
    f[flip] = f[flip][:,::-1]
    c.piece(v,n,f,np.array(k),WOOD,.35,c.weigh("head",len(v)))
