"""Rough sketches of the Earth's shrine, for the creator to choose from.

    python tools/earth_shrine.py cap out.glb      # or tree; libraries as in earth_statue.py
"""
import sys, numpy as np, trimesh, fast_simplification
from skimage.measure import marching_cubes
from earth_statue import ball,limb,join,cut,noise,stone,norm
kind,out=sys.argv[1],sys.argv[2]
rng=np.random.default_rng(3)
K=1.22; BACK=np.array([0,.10,-.95])     # the man: larger, further back, on his steps
def box(p,c,h,r):
    q=np.abs(p-np.asarray(c))-np.asarray(h)+r
    return norm(np.maximum(q,0))+np.minimum(q.max(-1),0)-r
def man(p):
    q=(p-BACK)/K
    d=stone(q)
    s=np.stack([np.abs(q[...,0]),q[...,1],q[...,2]],-1)
    # eyes open: a slit that looks out under the lids
    d=cut(d,limb(s,[.075,2.345,.365],[.155,2.338,.335],.017,.012),.008)
    face=np.clip(1-np.abs(q[...,1]-2.38)/.34,0,1)*(q[...,2]>.05)
    d=d+.007*np.sin(q[...,1]*85+4*noise(q*4,31))*face
    # brows like ledges
    d=join(d,limb(s,[.03,2.455,.375],[.235,2.425,.27],.045,.032),.015)
    # beard goes to roots
    # the beard runs out into roots that lie on the slab and hang over its edge
    for x1,z1,r in [(-.80,1.30,.042),(-.42,1.62,.050),(.05,1.72,.055),(.50,1.60,.048),(.86,1.25,.040)]:
        a=np.array([x1*.06,1.42,.46]); m=np.array([x1*.45,1.03,.46+(z1-.46)*.42]); e=np.array([x1*.92,.985,z1-.12]); t=np.array([x1,.55,z1+.10])
        w=.05*np.sin(q[...,2]*9+x1*7); qq=q.copy(); qq[...,0]=q[...,0]+w
        d=join(d,join(join(limb(qq,a,m,r*1.5,r),limb(qq,m,e,r,r*.8),.03),limb(qq,e,t,r*.8,r*.35),.03),.025)
    d=d+.026*noise(q*2.3+11,1)+.018*noise(q*6+3,2)+.010*noise(q*15,3)+.012*(np.abs(noise(q*7.5+19,5))*2-.6)
    return d*K
def slab(p):
    d=box(p,[0,1.10,.62],[1.42,.17,.72],.07)
    d=cut(d,ball(p,[0,1.36,.60],[.72,.26,.46]),.05)
    d=join(d,box(p,[0,.52,.35],[1.05,.55,.62],.12),.05)
    return d+.03*noise(p*2.1+4,41)+.018*noise(p*6,42)
def steps(p):
    d=1e9
    for r,h in [(3.0,.13),(2.45,.28),(1.95,.43)]:
        c=np.sqrt(p[...,0]**2+(p[...,2]*1.12-.25)**2)-r-.12*noise(p*1.1+r,43)
        e=np.maximum(c,p[...,1]-h+.05*np.exp(-(p[...,0]**2)/.35)*(p[...,2]>.8))
        d=np.minimum(d,e)
    return d+.02*noise(p*4,44)
def uprights(p):
    d=1e9
    for sx,t in [(-1,.05),(1,-.09)]:
        q=p.copy(); q[...,0]=q[...,0]-sx*1.62-t*(p[...,1]-1.5)
        d=np.minimum(d,box(q,[0,1.62,-1.35],[.40-.0,1.9,.46],.18))
    return d+.10*noise(p*1.2+3,45)+.04*noise(p*4,46)
def cap(p):
    q=p.copy(); q[...,1]=q[...,1]-.10*(p[...,2]+1.2)-.05*p[...,0]
    return box(q,[0,3.72,-1.30],[2.35,.33,1.10],.24)+.13*noise(p*.9+8,47)+.045*noise(p*3.4,48)
def turf(p): return cap(p-np.array([0,.13,-.05]))+.02+.05*noise(p*5,49)
def trunk(p):
    path=[([0,.6,-1.9],.62),([-.12,2.0,-1.95],.46),([.10,3.3,-1.85],.38),([-.05,4.3,-1.55],.30)]
    d=1e9
    for (a,ra),(b,rb) in zip(path,path[1:]): d=join(d,limb(p,a,b,ra,rb),.15)
    for b,c,r in [([-1.3,4.75,-1.2],[-2.3,4.55,-.75],.17),([1.2,4.9,-1.25],[2.2,4.6,-.85],.17),([.1,5.1,-1.0],[.3,5.2,-.35],.16),([-.6,5.2,-2.0],[-1.2,5.6,-2.5],.14),([.8,5.2,-2.1],[1.5,5.5,-2.6],.14)]:
        d=join(d,join(limb(p,[-.05,4.2,-1.55],b,.24,r),limb(p,b,c,r,.06),.05),.12)
    # roots over his shoulders and down his back
    for a,b,c in [([-.3,2.1,-1.7],[-.95,2.25,-1.05],[-1.18,1.45,-.75]),([.3,2.0,-1.7],[.98,2.2,-1.0],[1.22,1.35,-.7]),([-.4,.9,-1.9],[-1.3,.5,-1.6],[-1.9,.25,-1.1]),([.4,.9,-1.9],[1.35,.5,-1.6],[1.95,.25,-1.0])]:
        d=join(d,join(limb(p,a,b,.17,.11),limb(p,b,c,.11,.05),.04),.06)
    a=np.arctan2(p[...,0],p[...,2]+1.8)
    return d+.022*np.sin(a*17+3*np.sin(p[...,1]*2.1))+.02*noise(p*5,50)
def soil(p): return ball(p,[0,1.13,.60],[.68,.13,.43])-.03*noise(p*8,51)
def gifts(p):
    bowl=cut(ball(p,[-1.02,1.36,.98],[.15,.10,.15]),ball(p,[-1.02,1.42,.98],[.12,.09,.12]),.01)
    return bowl
parts=[('man',man,.024,[(-1.75,1.75),(-.1,3.5),(-2.75,1.5)],15000),('slab',slab,.04,[(-1.7,1.7),(-.15,1.5),(-.6,1.6)],1500),('steps',steps,.05,[(-3.5,3.5),(-.2,.6),(-3.1,3.3)],1600),('soil',soil,.04,[(-.8,.8),(.9,1.4),(.05,1.15)],500),('clay',gifts,.018,[(-1.25,-.8),(1.2,1.55),(.75,1.2)],300)]
if kind=='cap': parts+=[('rock',uprights,.05,[(-2.5,2.5),(-.4,3.8),(-2.1,-.6)],1600),('rock',cap,.05,[(-2.8,2.8),(3.0,4.5),(-2.8,.2)],1500),('turf',turf,.05,[(-2.8,2.8),(3.1,4.8),(-2.8,.2)],1200)]
else: parts+=[('bark',trunk,.045,[(-2.6,2.6),(0,5.9),(-3.0,.1)],5000)]
P,F,C=[],[],[];n0=0
def put(p,f,c):
    global n0
    P.append(p);F.append(f+n0);C.append(c);n0+=len(p)
for name,f,st,b,tri in parts:
    ax=[np.arange(l,h,st) for l,h in b]
    g=np.stack(np.meshgrid(*ax,indexing='ij'),-1)
    v=np.stack([f(x) for x in g]); v=np.pad(v,1,constant_values=1)
    p,t,_,_=marching_cubes(v,0,spacing=(st,)*3); p=p-st+np.array([q[0] for q in b])
    m=trimesh.Trimesh(p,t,process=True); p,t=fast_simplification.simplify(m.vertices.astype('f4'),m.faces,target_count=min(tri,len(m.faces)))
    m=trimesh.Trimesh(p,t,process=True)
    if m.volume<0: m.invert()
    p,nn=np.array(m.vertices),np.array(m.vertex_normals)
    o=sum(np.clip(f(p+nn*r)/r,0,1) for r in (.05,.13,.3,.55))/4
    sh=(.32+.68*o**1.2)[:,None]; gr=(1+noise(p*8,21)*.12+noise(p*2,22)*.12)[:,None]
    base={'man':[.52,.485,.42],'slab':[.44,.42,.375],'steps':[.40,.385,.35],'rock':[.43,.425,.41],'turf':[.25,.36,.12],'bark':[.27,.21,.155],'soil':[.27,.175,.105],'clay':[.55,.30,.17]}[name]
    c=np.array(base)*gr
    if name in('man','slab','rock','steps','bark'):
        mo=np.clip((nn[:,1]-.35)*1.5+noise(p*3.1,24)*.9-(.35 if name!='man' else .15),0,1)
        if name=='man':
            q=(p-BACK)/K; bro=np.clip(1-norm((np.stack([np.abs(q[:,0]),q[:,1],q[:,2]],-1)-[.13,2.45,.33])/[.13,.045,.10]),0,1)
            mo=np.maximum(mo*(~((q[:,1]>2.05)&(q[:,2]>.12))),np.clip(bro*2.2,0,1))
        if name=='steps': mo*=np.clip((np.abs(p[:,0])-.5)*1.5,0,1)
        c=c*(1-mo[:,None])+np.array([.23,.31,.11])*gr*mo[:,None]
    put(p,np.array(m.faces),np.clip(c*sh,0,1))
def leaves(at,wide,size,tone):
    n=len(at); c=at+rng.normal(0,1,(n,3))*wide
    a=rng.normal(0,1,(n,3)); a/=norm(a)[:,None]; b=np.cross(a,rng.normal(0,1,(n,3))); b/=norm(b)[:,None]
    s=size*rng.uniform(.7,1.3,(n,1)); v=np.concatenate([c-a*s,c+b*s*.55,c+a*s,c-b*s*.55]); i=np.arange(n)
    f=np.concatenate([np.stack([i,i+n,i+2*n],1),np.stack([i,i+2*n,i+3*n],1)]); f=np.concatenate([f,f[:,::-1]])
    t=np.tile(np.array(tone)*rng.uniform(.6,1.35,(n,1)),(4,1)); put(v,f,np.clip(t,0,1))
def vine(a,b,sag,n=60,size=.075):
    t=np.linspace(0,1,n)[:,None]; at=np.array(a)*(1-t)+np.array(b)*t; at[:,1]-=sag*4*(t*(1-t))[:,0]; at[:,0]+=.06*np.sin(t[:,0]*14)
    leaves(at,.045,size,[.20,.36,.10])
if kind=='cap':
    for x,l in [(-2.0,1.5),(-1.55,.8),(-1.15,1.9),(-.75,.45),(.7,.5),(1.05,1.2),(1.5,2.2),(1.95,1.1)]: vine([x,3.62,-.20-.05*abs(x)],[x+.08,3.62-l,-.22],0,int(28*l)+8)
    vine([-1.6,.5,-.8],[-1.5,3.5,-.75],0,80); vine([1.95,.3,-.95],[1.6,3.5,-.8],0,80)
else:
    for c,w,n in [([-1.7,4.95,-1.0],[.62,.34,.5],520),([1.6,5.0,-1.1],[.62,.34,.5],520),([.1,5.45,-1.1],[.75,.33,.45],620),([-.9,5.5,-2.2],[.6,.35,.5],420),([1.0,5.5,-2.3],[.6,.35,.5],420)]: leaves(np.tile(np.array(c,float),(n,1)),np.array(w),.17,[.22,.36,.10])
    for x,z,l in [(-2.2,-.75,1.7),(-1.7,-.6,1.0),(-1.2,-.7,2.3),(1.3,-.7,1.9),(1.8,-.75,1.1),(2.15,-.85,1.6)]: vine([x,4.55,z],[x+.05,4.55-l,z],0,int(28*l)+8)
vine([-1.15,2.1,-.75],[-.95,1.45,.25],-.05,45,.06); vine([1.2,2.0,-.8],[1.35,1.25,.35],.05,50,.06)
def small(m,c): put(np.array(m.vertices),np.array(m.faces),np.tile(np.array(c,float),(len(m.vertices),1))*(.75+.25*np.clip(np.array(m.vertex_normals)[:,1:2],0,1)))
for x,z,h in [(1.02,.98,.16),(1.14,.86,.10),(.92,1.12,.07)]: 
    m=trimesh.creation.cylinder(.045,h,sections=10); m.apply_transform(trimesh.transformations.rotation_matrix(np.pi/2,[1,0,0])); m.apply_translation([x,1.29+h/2,z]); small(m,[.86,.80,.62])
m=trimesh.creation.icosphere(2,.075); m.apply_translation([.74,1.62,.06]); small(m,[.62,.12,.07])
p=np.concatenate(P).astype('f4');f=np.concatenate(F);c=np.concatenate(C)
m=trimesh.Trimesh(p,f,process=False); m.visual=trimesh.visual.ColorVisuals(m,vertex_colors=(np.concatenate([c,np.ones((len(c),1))],1)*255).astype('u1')); m.export(out); print(kind,len(f),'triangles',m.bounds.round(1).tolist())
