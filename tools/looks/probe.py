# Throwaway study, 24 December: run from a scratch folder with PYTHONPATH=tools/looks. See docs/looks.md.
from lib import *
from scipy import ndimage
import trimesh
from concurrent.futures import ProcessPoolExecutor
L=lambda c:(c*[.299,.587,.114]).sum(-1,keepdims=True)
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
hexc=lambda s:np.array([int(s[i:i+2],16) for i in (0,2,4)])/255
def save(n,im): Image.fromarray((np.clip(im,0,1)*255).astype(np.uint8)).save(n,quality=93)
def mask(n): return np.asarray(Image.open(A/(n+"_mask.png")).convert("RGB").resize((2048,2048),Image.BILINEAR)).astype(np.float32)/255
def human(n,tag,hair=None,skin=None):
    im=pic(n); m=mask(n); l=L(im); out=im.copy()
    if skin:
        k=hexc(skin); ref=np.median(l[m[...,2]>.8]); d=l/ref
        f=k*d**(.9); flush=(im/np.maximum(l,.02))/np.median((im/np.maximum(l,.02))[m[...,2]>.8],0)
        out=out*(1-m[...,2:3])+np.clip(f*(.4+.6*flush),0,1)*m[...,2:3]
    if hair:
        k=hexc(hair); ref=np.median(l[m[...,1]>.8]); d=l/ref
        out=out*(1-m[...,1:2])+np.clip(k*d**.95,0,1)*m[...,1:2]
    save(f"{n}_{tag}.png",out); return dict(id=n,picture=f"{PWD}/{n}_{tag}.png",turn=205)
import os; PWD=os.getcwd()
def thoom(n,tag,base,crest=None,mark=None):
    im=pic(n); M=np.load(f"map_{n}.npy"); h,s,v=rgb2hsv(im)
    hw=M[...,3:4]>.3
    green=(sm(.088,.108,h)*sm(.2,.28,s))[...,None]
    # keep the eyes: strong green iris and pale whites
    eye=np.zeros(h.shape); 
    p=M[...,:3]
    iris=sm(.62,.75,s)*(v>.3)
    iris=ndimage.gaussian_filter(ndimage.binary_dilation(ndimage.binary_opening(iris>.5,iterations=2),iterations=5).astype(float),2)
    green=green*(1-np.clip(iris,0,1))[...,None]
    l=L(im); sel=(green[...,0]>.5)&hw[...,0]; ref=np.median(l[sel])
    out=im.copy(); a=green*hw
    new=hexc(base)*(l/ref)**1.0
    if mark:
        dark=sm(.72,.5,l/ref); new=new*(1-dark)+hexc(mark)*(.6+.6*l/ref)*dark
    out=out*(1-a)+new*a
    if crest:
        r=((h<.035)|(h>.95)); c=(r*sm(.3,.4,s))[...,None]*hw*(p[...,1:2]>1.36)
        c=ndimage.gaussian_filter(c.astype(float),(1,1,0)); lr=np.median(l[c[...,0]>.5]) if (c>.5).any() else .5
        out=out*(1-c)+hexc(crest)*(l/lr)*c
    save(f"{n}_{tag}.png",out); return dict(id=n,picture=f"{PWD}/{n}_{tag}.png",turn=205)
def fen(n,tag,dark,base,pale,pattern=None):
    im=pic(n); M=np.load(f"map_{n}.npy"); h,s,v=rgb2hsv(im); hw=M[...,3:4]>.3; p=M[...,:3]
    l=L(im)[...,0]
    eye=((h>.12)&(h<.45)&(s>.2)&(p[...,2]<-.06)); eye=ndimage.gaussian_filter(ndimage.binary_dilation(ndimage.binary_opening(eye),iterations=4).astype(float),1.5)
    nose=((h<.045)&(s>.3)&(p[...,2]<-.09)).astype(float); nose=ndimage.gaussian_filter(nose,1.5)
    fine=l-ndimage.gaussian_filter(l,14)
    if pattern:   # paint anew from the place on the head; keep only the fur's fine grain
        q=p-np.array([0,p[...,1][hw[...,0]].mean(),0]); t=pattern(p,l)
        g=t+fine*1.1
    else: g=l
    c=np.where((g<.38)[...,None],hexc(dark)+(hexc(base)-hexc(dark))*sm(.13,.38,g)[...,None],hexc(base)+(hexc(pale)-hexc(base))*sm(.45,.72,g)[...,None])
    c=c*(1+fine[...,None]*1.5)
    a=hw*(1-np.clip(eye+nose,0,1))[...,None]
    save(f"{n}_{tag}.png",im*(1-a)+c*a); return dict(id=n,picture=f"{PWD}/{n}_{tag}.png",turn=205)
def solid(p,l): return np.full(l.shape,.40)+.25*(l>.62)*0
def points(p,l):  # colourpoint: dark muzzle and ears
    y=p[...,1]; z=p[...,2]
    d=np.maximum(sm(-.085,-.115,z)*sm(1.735,1.70,y),sm(1.745,1.765,y))
    return .66-.5*d
def tux(p,l):
    y=p[...,1]; x=np.abs(p[...,0]-.007); z=p[...,2]
    w=np.maximum(sm(1.70,1.685,y+0*x)*sm(.0,-.05,z), sm(.012,.006,x-.12*(1.735-y).clip(0,.1))*sm(-.02,-.06,z)*sm(1.745,1.735,y))
    return .14+.6*w
jobs=[lambda:dict(id="human_f",turn=205),lambda:human("human_f","a","b5562c","eab896"),lambda:human("human_f","b","d8b46a","d79c70"),lambda:human("human_f","c","1c1a1e","5a3524"),lambda:human("human_f","d","a9a6a4","94603c"),
 lambda:dict(id="thoom_f",turn=215),lambda:thoom("thoom_f","a","6fb3b8","f0a13a"),lambda:thoom("thoom_f","b","9a86c4","f3d25a","4a2f6e"),lambda:thoom("thoom_f","c","e08a4a","3f8fb0","7a2f1c"),lambda:thoom("thoom_f","d","d9d6c4","b13a5a","3a3a40"),
 lambda:dict(id="fen_f",turn=205),lambda:fen("fen_f","a","1b1c22","77808c","e6e8ea"),lambda:fen("fen_f","b","4a2b1c","d8b98c","f6ead6",points),lambda:fen("fen_f","c","15151a","3a3a42","f2f0ec",tux),lambda:fen("fen_f","d","7a5a3a","e9dcc2","ffffff")]
def run(i): return jobs[i]()
if __name__=="__main__":
    with ProcessPoolExecutor(4) as ex: it=list(ex.map(run,range(len(jobs))))
    json.dump(dict(cols=5,cell=380,items=it),open("j2.json","w"))
