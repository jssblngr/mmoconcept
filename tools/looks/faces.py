# Throwaway study, 24 December: run from a scratch folder with PYTHONPATH=tools/looks. See docs/looks.md.
from lib import *
import os
PWD=os.getcwd()
def g(q,c,r): return np.exp(-(((q-np.array(c))/np.array(r))**2).sum(1))
# landmarks: nose tip, eye line, mouth, chin heights and front depth, found on the mesh
def marks(n):
    uv,J,W,t,B,P=pm.load(A/(n+".glb")); hw=(W*(J==B.index("Head"))).sum(1)>.6; H=P[hw]; x0=(H[:,0].min()+H[:,0].max())/2 if n[:3]!="hum" else .008
    mid=H[np.abs(H[:,0]-x0)<.012]; nose=mid[mid[:,2].argmin()]
    return P,(W*(J==B.index("Head"))).sum(1),nose
def warp(n,tag,jaw=0,chin=0,nose_w=0,nose_l=0,nose_o=0,cheek=0,brow=0,lips=0,eyes=0,long=0,ear=0):
    P,hw,N=marks(n); q=P-N; ax=np.abs(q[:,0]); sx=np.sign(q[:,0]); V=np.zeros_like(P)
    k=1.0 if n[:3]=="hum" else .95
    front=1/(1+np.exp((q[:,2]-.095)/.012))
    V[:,0]+=sx*jaw*np.exp(-((ax-.055)/.025)**2-((q[:,1]+.065)/.032)**2)*front
    V[:,1]+=-chin*g(q,(0,-.09,.02),(.035,.03,.05)); V[:,2]+=-chin*.6*g(q,(0,-.09,.02),(.03,.025,.05))
    V[:,0]+=sx*nose_w*np.exp(-((ax-.014)/.012)**2-((q[:,1])/.016)**2-((q[:,2]-.012)/.02)**2)
    V[:,1]+=-nose_l*g(q,(0,0,0),(.018,.016,.02)); V[:,2]+=-nose_o*g(q,(0,.012,.005),(.013,.025,.02))
    V[:,0]+=sx*cheek*np.exp(-((ax-.055)/.02)**2-((q[:,1]-.012)/.022)**2)*front; V[:,2]+=-cheek*.6*np.exp(-((ax-.045)/.02)**2-((q[:,1]-.01)/.02)**2)*front
    V[:,2]+=-brow*np.exp(-((ax-.028)/.028)**2-((q[:,1]-.052)/.013)**2)*front; V[:,1]+=-brow*.5*np.exp(-((ax-.028)/.028)**2-((q[:,1]-.05)/.013)**2)*front
    m=np.exp(-(ax/.03)**2-((q[:,1]+.034)/.014)**2)*front; V[:,1]+=lips*m*np.sign(q[:,1]+.034)*np.minimum(np.abs(q[:,1]+.034)/.008,1); V[:,2]+=-lips*.8*m
    e=np.exp(-((ax-.031)/.016)**2-((q[:,1]-.036)/.012)**2)*front; V[:,1]+=eyes*e*(q[:,1]-.036); V[:,0]+=sx*eyes*e*(ax-.031)
    V[:,1]+=long*np.clip(-(q[:,1]-.02),0,.12)*front
    put_positions(A/(n+".glb"),f"{n}_f{tag}.glb",P+V*np.clip(hw*1.4-.4,0,1)[:,None]*k); return dict(id=n,mesh=f"{PWD}/{n}_f{tag}.glb",turn=205)
S=[dict(jaw=.013,chin=.008,brow=.009,nose_w=.006),dict(jaw=-.013,chin=.004,nose_l=.008,nose_o=.011,long=.12,cheek=.004),dict(cheek=.010,jaw=.004,nose_w=.007,lips=.005,long=-.12,chin=-.006),dict(eyes=.35,jaw=-.010,chin=-.005,nose_w=-.004,nose_l=-.007,lips=.003)]
it=[]
for n in("human_m","human_f"):
    it+=[dict(id=n,turn=205)]+[warp(n,str(i),**s) for i,s in enumerate(S)]
json.dump(dict(cols=5,cell=400,items=it),open("j4.json","w"))
