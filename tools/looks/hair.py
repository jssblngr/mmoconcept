# Throwaway study, 24 December: run from a scratch folder with PYTHONPATH=tools/looks. See docs/looks.md.
from lib import *
from scipy import ndimage
from scipy.spatial import cKDTree
import trimesh, os
from trimesh.visual.material import PBRMaterial
PWD=os.getcwd()
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def smp(im,uv):
    n=im.shape[0]; q=np.clip((uv*n).astype(int),0,n-1); return im[q[:,1],q[:,0]]
def msk(n): return np.asarray(Image.open(A/(n+"_mask.png")).convert("RGB")).astype(np.float32)/255
# skull: centre, radii (x, y, z) under the hair
SK={"human_m":((.009,1.700,-.008),(.074,.088,.093)),"human_f":((.010,1.668,-.020),(.072,.086,.093)),
    "elf_f":((.016,1.745,-.020),(.070,.086,.094)),"dwarf_f":((.012,1.285,-.010),(.078,.080,.094)),"dwarf_m":((.0,1.30,-.03),(.082,.088,.095))}
def hairy(n):
    uv,J,W,t,B,P=pm.load(A/(n+".glb")); im=pic(n); c=smp(ndimage.uniform_filter(im,(7,7,1)),uv); h,s,v=rgb2hsv(c); l=(c*[.299,.587,.114]).sum(1)
    C,R=map(np.array,SK[n]); q=P-C
    if n in("human_m","human_f"):
        g=smp(ndimage.uniform_filter(msk(n),(5,5,1)),uv)[:,1]; g=g>.45
        # not brows: in front, below the hairline
        brow=(q[:,2]<-.05)&(q[:,1]<.045)&(np.abs(q[:,0])<.06); hair=g&~brow
    elif n=="elf_f":
        hair=(s<.36)&(P[:,1]>1.42)&(l>.35)&~((q[:,2]<-.06)&(q[:,1]<.05))
        hair|=(q[:,1]>.06)
    elif n=="dwarf_f":
        up=q[:,1]>.040+.0*q[:,0]; back=(q[:,2]>.005)&(P[:,1]>1.205)&~((np.abs(q[:,0])<.05)&(q[:,1]<-.05)&(q[:,2]<.05))
        side=(q[:,2]>-.055)&(q[:,1]>.005)&(np.abs(q[:,0])>.062)&(l<.40)
        hair=(up|back|side)&(P[:,1]>1.195)
    elif n=="dwarf_m":
        hair=(q[:,1]>.052)|((q[:,2]>.0)&(P[:,1]>1.19))
    near=(np.abs(q[:,0])<.2)&(np.abs(q[:,2])<.3)
    return uv,t,P,hair&near,im
def cut(n,to,tag,tint=None,grow=1.03):
    uv,t,P,hair,im=hairy(n); f=t[hair[t].sum(1)>=2]
    used,inv=np.unique(f,return_inverse=True)
    C,R=map(np.array,SK[n]); C2,R2=map(np.array,SK[to])
    q=(P[used]-C)/R; r=np.linalg.norm(q,axis=1,keepdims=True); q=q*np.maximum(r,1.03)/np.maximum(r,1e-6)
    V=C2+q*R2*grow
    img=im
    if tint is not None:
        L=(im*[.299,.587,.114]).sum(-1,keepdims=True); ref=np.median((smp(im,uv[used])*[.299,.587,.114]).sum(1)); img=np.clip(tint*(L/ref),0,1)
    m=trimesh.Trimesh(V,inv.reshape(-1,3),process=False)
    U=uv[used].copy(); U[:,1]=1-U[:,1]
    mat=PBRMaterial(baseColorTexture=Image.fromarray((img*255).astype(np.uint8)),metallicFactor=0,roughnessFactor=.8,doubleSided=True)
    m.visual=trimesh.visual.TextureVisuals(uv=U,material=mat); m.export(f"hair_{tag}.glb"); print(tag,len(f)); return f"{PWD}/hair_{tag}.glb"
def bald(n):
    uv,t,P,hair,im=hairy(n); C,R=map(np.array,SK[n]); q=(P-C)/R; r=np.linalg.norm(q,axis=1)
    # every hair vertex drops to the skull; neighbours blend
    w=hair.astype(float); key=np.unique(P.round(5),axis=0,return_inverse=True)[1].reshape(-1)
    k=key.max()+1; e=np.vstack([key[t][:,[0,1]],key[t][:,[1,2]],key[t][:,[2,0]]]); e=np.vstack([e,e[:,::-1]])
    W=np.zeros(k); np.maximum.at(W,key,w)
    deg=np.bincount(e[:,0],minlength=k)
    for _ in range(3): W=np.maximum(W,.75*np.bincount(e[:,0],W[e[:,1]],minlength=k)/np.maximum(deg,1))
    w=W[key]*(q[:,1]>-1.6)
    d=q/np.maximum(r,1e-6)[:,None]
    # below the ears the nape narrows to the neck
    tgt=C+d*R; low=sm(-.35,-1.2,q[:,1]); tgt=np.where(low[:,None]>0,tgt*(1-low[:,None])+low[:,None]*np.column_stack([C[0]+d[:,0]*.055,np.maximum(P[:,1],C[1]-.14),C[2]+.02+d[:,2]*.055]),tgt)
    V=P*(1-w[:,None])+tgt*w[:,None]
    put_positions(A/(n+".glb"),f"{n}_bald.glb",V)
    # paint: skin where hair was
    g=pm; g.SIZE=2048
    M=pm.spread(uv,t,np.column_stack([w])); a=ndimage.gaussian_filter(np.clip(M[...,0],0,1),3)[...,None]
    L=(im*[.299,.587,.114]).sum(-1); sk=msk(n) ; sk=np.asarray(Image.fromarray((sk[...,2]*255).astype(np.uint8)).resize((2048,2048)))>200
    tone=np.median(im[sk&(L>np.median(L[sk]))],0); rng=np.random.default_rng(1); grain=ndimage.gaussian_filter(rng.normal(size=L.shape),2)*.06
    out=im*(1-a)+np.clip(tone*(1+grain[...,None]),0,1)*a
    Image.fromarray((out*255).astype(np.uint8)).save(f"{n}_bald.png"); 
    return f"{PWD}/{n}_bald.glb",f"{PWD}/{n}_bald.png"
if __name__=="__main__":
    it=[]
    ref=dict(human_m=.0)
    for n in ("human_m","human_f"):
        mesh,p=bald(n); base=dict(id=n,mesh=mesh,picture=p,relief=f"{PWD}/flat.png")
        im=pic(n); hc=np.array([.22,.15,.10]) if n=="human_m" else np.array([.10,.08,.075])
        it.append([dict(id=n,turn=t) for t in(210,300)]+[dict(base,turn=t) for t in (210,300)])
        for d in [x for x in("human_m","human_f","elf_f","dwarf_f","dwarf_m") if x!=n][:4]:
            g=cut(d,n,f"{d}_on_{n}",hc); it[-1]+=[dict(base,glb=g,turn=t) for t in(210,300)]
    Image.new("RGB",(64,64),(128,128,255)).save("flat.png")
    flat=[x for r in it for x in r]
    json.dump(dict(cols=6,cell=330,items=flat),open("j3.json","w"))
