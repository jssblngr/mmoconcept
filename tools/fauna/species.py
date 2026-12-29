"""The animals and monsters themselves, one function each. See clay.py.

Bone names are read by game/beast.gd: root (over the hips), spine, chest,
neck, head, jaw, tail1.., ear_L/R, leg<pair>a/b/c/t_L/R (pair 0 in front),
wing1/2_L/R (spread) and fold_L/R (folded against the body).
"""
import math

import numpy as np

from grafted import grafted
from clay import Clay, FUR, LEG, FEATHER, SKIN, SHELL, HORN, EYE, SIDES, ease, hexed, mix, noise, turned, unit


def up(n):
    return n[:,1]


def limbs(c,pair,points,radii,colors,parent,hoof=None,paw=None,kind=LEG,fur=.35,bulk=None):
    """Clay round a pair of legs. hoof and paw are colours for the foot."""
    c.limb(pair,points,parent)
    p = [np.asarray(q,float) for q in points]
    for s,tag in SIDES:
        q = [a*np.array([s,1,1]) for a in p]
        names = [f"leg{pair}{seg}{tag}" for seg in "abc"]
        if bulk:
            c.ball(q[0]+np.array(bulk[0])*[s,1,1],bulk[1],(parent),colors[0],FUR if kind==LEG else kind,fur)
        for i in range(3):
            end = q[i+1] if i<2 or not (hoof or paw) else q[3]+np.array([0,.028 if hoof else radii[3]*.8,0])
            c.cone(q[i],end,radii[i],radii[i+1],names[i],colors[min(i,len(colors)-1)],kind if i or kind!=LEG else FUR,fur,k=c.soft*(.8 if i==0 else .35),tag=f"leg{pair}")
        if hoof:
            w = radii[3]
            for t in (-1,1):
                c.cone(q[3]+[t*w*.42,w*.95,-w*.1],q[3]+[t*w*.5,w*.35,-w*.75],w*.62,w*.5,names[2],hoof,HORN,.1,k=.004,tag="hoof")
        if paw:
            w = radii[3]
            c.ball(q[3]+[0,w*.75,-w*.55],(w*1.15,w*.78,w*1.75),names[2],paw,kind,fur*.7,k=c.soft*.3,tag="paw")
            for t in (-1,0,1):
                c.ball(q[3]+[t*w*.68,w*.5,-w*(1.85-.25*abs(t))],(w*.4,w*.48,w*.62),names[2],paw,kind,fur*.5,k=.006,tag="paw")


def claws(c,pair,tip,w,color,long=.05,count=3):
    for s,tag in SIDES:
        for t in range(count):
            x = (t-(count-1)/2)*w*.68
            at = np.array([tip[0]*s+x,w*.42,tip[2]-w*2.2])
            c.tube([at,at+[0,.004,-long*.6],at+[0,-w*.38,-long]],[w*.22,w*.18,.001],f"leg{pair}c{tag}",color,HORN,.05,sides=4,steps=2)


def spots(p,seed,cell):
    return noise(p,cell,seed)


# ------------------------------------------------------------------ hooved

def boar():
    c = Clay("boar",vox=.014,tris=1500,soft=.10,skin=.05)
    B,D,L = "4d3828","2b1f19","6d5138"
    c.bone("root",(0,.66,.36)); c.bone("spine",(0,.72,.06),"root"); c.bone("chest",(0,.74,-.26),"spine")
    c.bone("neck",(0,.72,-.46),"chest"); c.bone("head",(0,.64,-.68),"neck"); c.bone("jaw",(0,.53,-.74),"head")
    c.bone("tail1",(0,.76,.62),"root"); c.bone("tail2",(0,.62,.73),"tail1")
    c.ball((0,.65,.34),(.22,.27,.31),"root",B); c.cone((0,.65,.28),(0,.68,-.18),.25,.30,("root","chest"),B,sx=.84)
    c.ball((0,.80,-.22),(.20,.30,.34),"chest",B); c.ball((0,.52,-.02),(.21,.20,.42),"spine",D)
    c.cone((0,.74,-.36),(0,.65,-.70),.25,.165,("chest","head"),B,sx=.86)
    c.cone((0,.64,-.70),(0,.47,-1.02),.15,.072,"head",L,k=.06,sx=.86,fur=.45); c.ball((0,.545,-.72),(.135,.13,.14),"head",B)
    c.cone((0,.462,-1.03),(0,.452,-1.075),.068,.072,"head","7a5b50",SKIN,.0,k=.012,tag="snout")
    c.cone((0,.51,-.76),(0,.415,-1.00),.075,.040,"jaw",L,k=.03,fur=.4)
    for s in (-1,1):
        c.ball((s*.028,.458,-1.086),(.016,.02,.02),"head","20110f",SKIN,0,k=.008,carve=True)
        c.ball((s*.10,.64,-.80),(.05,.05,.06),"head",B,k=.05)
    limbs(c,0,[(.15,.64,-.28),(.165,.43,-.19),(.155,.21,-.27),(.155,0,-.29)],[.14,.082,.045,.040],[B,D,D],"chest",hoof="1b1512",bulk=((.0,.02,.0),(.10,.20,.17)))
    limbs(c,1,[(.13,.64,.38),(.155,.43,.27),(.145,.24,.46),(.145,0,.42)],[.17,.088,.044,.038],[B,D,D],"root",hoof="1b1512",bulk=((.0,-.02,.0),(.10,.22,.2)))
    def paint(p,n,k,t):
        g = noise(p*[1,1,.45],.05,3)
        k = k*(.78+.5*g)[:,None]
        k = mix(k,hexed("7d6044"),ease(.35,.95,up(n))*ease(.7,.98,p[:,1])*.45)
        k = mix(k,hexed("8d7257"),ease(.62,.5,p[:,1])*ease(-.7,-.82,p[:,2])*.35)
        return k
    c.paint = paint; c.model()
    c.twin(lambda s,tag,m: c.ear(m((.085,.77,-.68)),m((.175,.95,-.63)),.062,"head",B,"5a4137",m((.45,.1,-1))))
    for s,tag in SIDES:
        c.tube([(s*.055,.455,-.93),(s*.112,.452,-.965),(s*.125,.53,-.985),(s*.098,.59,-.965)],[.021,.02,.015,.002],"jaw","efe6cf",HORN,0,sides=5,steps=5)
        c.tube([(s*.058,.50,-.95),(s*.098,.50,-.975),(s*.10,.54,-.985)],[.016,.013,.002],"head","e6dcc2",HORN,0,sides=4,steps=3)
        c.eye((s*.112,.675,-.83),.021,"head","1a0f0a","6a3516",(s,.15,-.55))
    ridge = lambda p,n: ease(.09,.0,np.abs(p[:,0]))*ease(.2,.7,up(n))*ease(.42,.05,p[:,2])*ease(-.82,-.66,p[:,2])
    c.tufts(ridge,(0,.1,1),lambda p: .10+.13*np.exp(-((p[:,2]+.28)/.3)**2),.020,95,color="241914",tip="8a6744",lift=.62,seed=2)
    c.tufts(lambda p,n: (p[:,1]>.42)*(p[:,2]>-.66)*(np.abs(p[:,0])>.05)*.8,(0,-.55,1),.10,.021,170,tip=None,lift=.22,seed=3)
    c.tufts(lambda p,n: ease(.62,.5,p[:,1])*ease(-.6,-.72,p[:,2])*(p[:,2]>-.95),(0,-.8,.6),.075,.016,40,tip="a08565",lift=.3,seed=4)
    c.tube([(0,.77,.60),(0,.72,.70),(0,.60,.745),(0,.50,.735)],[.026,.018,.013,.01],["root","tail1","tail2"],D,LEG,.3,sides=5,steps=4)
    for k in range(6):
        a = k*math.tau/6
        c.tube([(0,.52,.735),(.03*math.cos(a),.40,.745+.03*math.sin(a))],[.014,.001],"tail2","1d1511",FUR,.8,sides=3,steps=1)
    return c


def antler(c,s,base,beam,tines,r,color="b39a78",tip="efe6d2"):
    at = lambda p: (p[0]*s,p[1],p[2])
    c.tube([at(p) for p in [base]+beam],[r*1.25]+[r*(1-.7*i/len(beam)) for i in range(len(beam)-1)]+[.002],"head",color,HORN,.25,sides=5,steps=2*len(beam),tip=tip)
    for a,b,q in tines:
        m = (np.asarray(a,float)+np.asarray(b,float))/2+np.array([.012,-.018,0])
        c.tube([at(a),at(m),at(b)],[q,q*.75,.001],"head",color,HORN,.25,sides=4,steps=3,tip=tip)


def deer(stag=False):
    c = Clay("stag" if stag else "doe",vox=.0125,tris=1750,soft=.075,skin=.045)
    G = 1.12 if stag else 1.
    B,P,D = ("7a4e2e","d9c3a0","4a3122") if stag else ("99683f","ead9bb","5f4128")
    c.bone("root",(0,.92,.36)); c.bone("spine",(0,.93,.04),"root"); c.bone("chest",(0,.92,-.28),"spine")
    c.bone("neck",(0,.98,-.42),"chest"); c.bone("neck2",(0,1.20,-.56),"neck"); c.bone("head",(0,1.42,-.66),"neck2"); c.bone("jaw",(0,1.375,-.70),"head")
    c.bone("tail1",(0,1.0,.56),"root")
    c.ball((0,.90,.34),(.155,.185,.24),"root",B); c.cone((0,.89,.28),(0,.87,-.24),.165,.175,("root","chest"),B,sx=.82)
    c.ball((0,.875,-.25),(.135,.22,.21),"chest",B); c.ball((0,.97,-.02),(.10,.075,.30),"spine",B); c.ball((0,.77,-.02),(.115,.12,.30),"spine",P)
    thick = 1.3 if stag else 1.
    c.cone((0,.96,-.34),(0,1.20,-.55),.125*thick,.078*thick,("chest","neck"),B,sx=.8); c.cone((0,1.20,-.55),(0,1.41,-.66),.078*thick,.066,("neck2","head"),B,sx=.85)
    c.ball((0,1.44,-.685),(.068,.072,.095),"head",B,k=.04); c.cone((0,1.42,-.73),(0,1.345,-.915),.058,.034,"head",B,k=.03,sx=.9,fur=.35)
    c.cone((0,1.383,-.73),(0,1.325,-.895),.036,.022,"jaw",P,k=.018,fur=.3); c.ball((0,1.352,-.945),(.026,.021,.016),"head","1c1512",SKIN,0,k=.008,tag="nose")
    limbs(c,0,[(.085,.86,-.30),(.10,.63,-.23),(.092,.34,-.275),(.092,0,-.29)],[.105,.050,.027,.024],[B,B,D],"chest",hoof="17110e",bulk=((0,-.02,0),(.065,.17,.12)))
    limbs(c,1,[(.085,.90,.36),(.105,.64,.25),(.092,.41,.475),(.092,0,.43)],[.13,.066,.026,.024],[B,B,D],"root",hoof="17110e",bulk=((0,-.05,0),(.065,.19,.15)))
    def paint(p,n,k,t):
        x,y,z = p.T
        body = ease(.45,.62,y)
        k = mix(k,hexed(P),ease(-.15,-.8,up(n))*body*ease(1.2,1.0,y)*.95)          # belly
        k = mix(k,hexed(P),ease(.40,.62,z)*ease(-.02,.5,n[:,2])*ease(.10,.05,np.abs(x))*ease(.6,.72,y))  # rump patch
        k = mix(k,hexed(P),ease(.045,.0,np.abs(x))*ease(-.3,-.8,n[:,2])*ease(1.36,1.28,y)*ease(1.02,1.12,y)*.9)  # throat
        k = mix(k,hexed(P),ease(-.86,-.89,z)*ease(-.935,-.92,z)*.8)                  # muzzle band
        k = mix(k,hexed(D),ease(.035,0,np.abs(x))*ease(.5,.9,up(n))*body*.45)       # back stripe
        k = mix(k,hexed(P),ease(.5,.8,np.abs(n[:,0]))*0)
        if not stag:
            s = noise(p,.052,9)
            k = mix(k,hexed("f3e8d0"),ease(.70,.80,s)*ease(.82,.92,y)*ease(1.10,1.04,y)*ease(-.3,-.1,z)*ease(.2,.55,np.abs(n[:,0]))*.0)
        else:
            k = mix(k,hexed("4b2f1e"),ease(-.30,-.42,z)*ease(1.38,1.25,y)*ease(.80,.92,y)*.75)  # dark ruff
        return k*(.90+.22*noise(p,.06,2))[:,None]
    c.paint = paint; c.model()
    c.twin(lambda s,tag,m: (c.bone("ear"+tag,m((.05,1.475,-.645)),"head"),c.ear(m((.048,1.47,-.645)),m((.185,1.575,-.60)),.052,"ear"+tag,B,"d8b9a0",m((.35,.1,-1)))))
    for s,tag in SIDES:
        c.eye((s*.057,1.44,-.745),.0165,"head","120b08",None,(s,.12,-.5))
        if stag:
            antler(c,s,(.035,1.50,-.65),[(.09,1.62,-.58),(.21,1.78,-.52),(.29,1.97,-.60),(.25,2.14,-.72)],
                   [((.055,1.56,-.63),(.10,1.66,-.80),.013),((.13,1.68,-.55),(.19,1.80,-.74),.013),((.25,1.86,-.54),(.36,2.00,-.46),.012),((.29,1.98,-.61),(.38,2.12,-.66),.011)],.021)
    c.tube([(0,1.0,.50),(0,.985,.60),(0,.84,.655)],[.04,.045,.006],"tail1",B,FUR,.8,sides=6,steps=4,flat=.5,face=(0,.6,1),back="f6efe0")
    c.tufts(lambda p,n: ease(.40,.55,p[:,2])*ease(.7,.8,p[:,1])*(np.abs(p[:,0])<.11),(0,-1,.3),.06,.014,26,lift=.2,seed=5)
    if stag:
        c.tufts(lambda p,n: ease(-.34,-.46,p[:,2])*ease(1.36,1.28,p[:,1])*ease(.78,.9,p[:,1])*ease(.4,-.2,n[:,2]),(0,-1,.1),.10,.019,75,tip="8a5d3c",lift=.25,seed=6)
    if G!=1:
        grow(c,G)
    return c


def grow(c,g):
    for b in c.bones:
        c.at[b] = c.at[b]*g
    for p in [c.body]+c.pieces:
        p["v"] = p["v"]*g


# ------------------------------------------------------------------ dogs

def canine(name,B,back,P,D,leg=1.,bulk=1.,ruff=0,tris=1700,tail=1.,socks=None,brush=None,head=1.,snout=1.,ears=1.,eyes="c88a2c",shag=60,mark=None):
    """Wolf proportions, 0.86 m at the shoulder. The hound is leaner."""
    c = Clay(name,vox=.0125,tris=tris,soft=.065,skin=.04)
    y = lambda v: v*leg if v<.55 else .55*leg+(v-.55)
    c.bone("root",(0,y(.75),.36)); c.bone("spine",(0,y(.76),.06),"root"); c.bone("chest",(0,y(.75),-.24),"spine")
    c.bone("neck",(0,y(.82),-.38),"chest"); c.bone("head",(0,y(.99),-.58),"neck"); c.bone("jaw",(0,y(.94),-.63),"head")
    c.bone("tail1",(0,y(.78),.52),"root"); c.bone("tail2",(0,y(.68),.70),"tail1"); c.bone("tail3",(0,y(.55),.84),"tail2")
    k = bulk
    c.ball((0,y(.73),.34),(.125*k,.155*k,.20),"root",B); c.cone((0,y(.74),.28),(0,y(.72),-.2),.125*k,.165*k,("root","chest"),B,sx=.84)
    c.ball((0,y(.70),-.24),(.135*k,.20*k,.20),"chest",B); c.ball((0,y(.62),-.12),(.10*k,.12*k,.24),"chest",P)
    c.cone((0,y(.79),-.32),(0,y(.97),-.56),.145*k,.095*k,("chest","neck"),B,sx=.85)
    c.ball((0,y(1.0),-.60),(.092*head,.088*head,.105),"head",B,k=.05); c.cone((0,y(.975),-.66),(0,y(.93),-.66-.20*snout),.062*head,.034*head,"head",B,k=.035,sx=.92,fur=.3)
    c.cone((0,y(.935),-.66),(0,y(.905),-.655-.175*snout),.036,.020,"jaw",P,k=.018,fur=.3); c.ball((0,y(.945),-.665-.205*snout),(.021,.018,.017),"head","110d0c",SKIN,0,k=.006,tag="nose")
    for s in (-1,1):
        c.ball((s*.055*head,y(.955),-.60),(.045*head,.055*head,.07),"head",P,k=.04)
    f = [(.085,y(.68),-.26),(.10,.47*leg,-.17),(.092,.17*leg,-.225),(.092,0,-.245)]
    h = [(.08,y(.72),.36),(.10,.50*leg,.25),(.09,.27*leg,.45),(.09,0,.40)]
    S = socks or P
    limbs(c,0,f,[.095*k,.050,.031,.032],[B,B,S],"chest",paw=S,bulk=((0,-.0,0),(.06*k,.15,.11)))
    limbs(c,1,h,[.12*k,.062,.030,.032],[B,B,S],"root",paw=S,bulk=((0,-.05,0),(.06*k,.17,.13)))
    def paint(p,n,q,t):
        q = mix(q,hexed(back),ease(.1,.75,up(n))*ease(.5*leg,.62*leg,p[:,1])*.85)
        q = mix(q,hexed(P),ease(-.1,-.75,up(n))*ease(.3*leg,.5*leg,p[:,1])*.9)
        q = mix(q,hexed(D),ease(-.70-.05*snout,-.72-.13*snout,p[:,2])*ease(-.1,.5,up(n))*.55)
        q = mix(q,hexed(back),ease(.03,.0,np.abs(p[:,0]))*ease(-.66,-.60,p[:,2])*ease(.3,.8,up(n))*(p[:,2]<-.5)*.6)
        if mark:
            q = mark(p,n,q)
        return q*(.86+.30*noise(p*[1,1,.5],.045,4))[:,None]
    c.paint = paint; c.model()
    e = ears
    c.twin(lambda s,tag,m: (c.bone("ear"+tag,m((.055,y(1.07),-.585)),"head"),
        c.ear(m((.052,y(1.055),-.585)),m((.088,y(1.055)+.135*e,-.565)),.046*(.6+.4*e),"ear"+tag,back,"9a7b69",m((.25,0,-1)))))
    for s,tag in SIDES:
        c.eye((s*.050*head,y(1.012)+.004*(head-1),-.683),.0155*head,"head","0f0b09",eyes,(s*.55,.15,-.8))
    if ruff:
        c.tufts(lambda p,n: ease(-.20,-.32,p[:,2])*ease(-.62,-.54,p[:,2])*ease(y(.55),y(.68),p[:,1]),(0,-.55,1),.11,.022,ruff,tip=None,lift=.3,seed=7)
    if shag:
        c.tufts(lambda p,n: ease(-.2,.05,p[:,2])*ease(.52*leg,.62*leg,p[:,1])*ease(-.8,.2,up(n)),(0,-.45,1),.075,.020,shag,lift=.18,seed=8)
        c.tufts(lambda p,n: ease(.06,0,np.abs(p[:,0]))*ease(.5,.9,up(n))*(p[:,2]>-.5),(0,.15,1),.075,.017,34,color=D,lift=.42,seed=9)
    if tail:
        c.tube([(0,y(.80),.48),(0,y(.75),.62),(0,y(.64),.76),(0,y(.47),.86),(0,y(.36),.89)],[.035,.035+.027*tail,.075*tail,.055*tail,.004],["root","tail1","tail2","tail3"],back,FUR,.9,sides=7,steps=7,back=B,tip=brush or D,face=(0,1,.6))
    return c


def wolf():
    return canine("wolf","857a6c","4b4138","d6c8ae","27211d",bulk=1.16,snout=.92,head=1.12,tail=1.12,ruff=110,shag=60,tris=1450)


def hound():
    """A lean forest hound: tan, dark along the back, amber eyes."""
    c = canine("hound","83633f","4a3524","b89a6e","1c1512",bulk=.86,snout=1.12,ears=1.15,tail=.55,shag=26,eyes="f0a838",tris=1450)
    grow(c,.93)
    return c


def fox():
    c = canine("fox","b35c26","9c4a1d","f0e2cb","f3e8d6",leg=.82,bulk=.86,snout=1.05,ears=1.5,tail=1.55,shag=0,ruff=26,socks="231915",brush="f6eee0",tris=1050,eyes="d89a30")
    grow(c,.56); c.detail = 1.7
    return c


def moose():
    c = Clay("moose",vox=.021,tris=1700,soft=.13,skin=.075)
    B,D,P = "4a3425","2b1d16","a08a72"
    c.bone("root",(0,1.50,.60)); c.bone("spine",(0,1.55,.08),"root"); c.bone("chest",(0,1.60,-.42),"spine")
    c.bone("neck",(0,1.72,-.66),"chest"); c.bone("head",(0,1.86,-1.02),"neck"); c.bone("jaw",(0,1.72,-1.10),"head"); c.bone("tail1",(0,1.62,.88),"root")
    c.ball((0,1.45,.56),(.26,.33,.40),"root",B); c.cone((0,1.46,.45),(0,1.45,-.35),.29,.33,("root","chest"),B,sx=.82)
    c.ball((0,1.50,-.40),(.25,.42,.36),"chest",B); c.ball((0,1.82,-.40),(.12,.17,.26),"chest",D,k=.12)
    c.cone((0,1.66,-.55),(0,1.84,-.98),.25,.17,("chest","neck"),B,sx=.75)
    c.ball((0,1.90,-1.04),(.135,.14,.19),"head",B,k=.08); c.cone((0,1.86,-1.14),(0,1.66,-1.50),.115,.105,"head",B,k=.06,sx=.85,fur=.4)
    c.ball((0,1.60,-1.555),(.10,.115,.10),"head","5d4736",k=.05,fur=.3); c.cone((0,1.74,-1.12),(0,1.52,-1.46),.075,.055,"jaw",B,k=.04,fur=.4)
    for s in (-1,1):
        c.ball((s*.055,1.60,-1.645),(.024,.03,.03),"head","120d0b",SKIN,0,k=.012,carve=True)
    limbs(c,0,[(.17,1.42,-.42),(.18,.98,-.32),(.165,.52,-.385),(.165,0,-.40)],[.17,.085,.05,.046],[B,D,P],"chest",hoof="17110e",bulk=((0,.02,0),(.12,.30,.2)))
    limbs(c,1,[(.16,1.45,.60),(.19,1.02,.44),(.165,.66,.76),(.165,0,.68)],[.22,.10,.052,.046],[B,D,P],"root",hoof="17110e",bulk=((0,-.05,0),(.12,.32,.25)))
    def paint(p,n,k,t):
        k = mix(k,hexed("6d5138"),ease(.2,.9,up(n))*ease(1.5,1.8,p[:,1])*.6)
        k = mix(k,hexed(D),ease(0,-.8,up(n))*ease(.9,1.1,p[:,1])*.5)
        k = mix(k,hexed(P),ease(.80,.62,p[:,1])*.7*(p[:,1]>.12))
        return k*(.82+.36*noise(p*[1,1,.5],.09,2))[:,None]
    c.paint = paint; c.model()
    c.twin(lambda s,tag,m: (c.bone("ear"+tag,m((.10,1.99,-.98)),"head"),c.ear(m((.10,1.98,-.98)),m((.33,2.06,-.90)),.075,"ear"+tag,B,"8d7460",m((.3,.1,-1)))))
    for s,tag in SIDES:
        c.eye((s*.112,1.91,-1.16),.029,"head","120b08",None,(s,.1,-.45))
        # A broad palm on a short beam, cupped to the sky, tines along its edge.
        g = lambda p,s=s: (p[0]*s,p[1],p[2])
        c.tube([g((.06,2.00,-1.02)),g((.24,2.04,-1.0))],[.036,.033],"head","8a6f50",HORN,.3,sides=6,steps=2)
        c.tube([g((.22,2.04,-1.0)),g((.42,2.10,-.96)),g((.62,2.24,-.88)),g((.78,2.44,-.76))],[.035,.12,.17,.05],"head","a98c66",HORN,.35,sides=8,steps=5,flat=.16,face=(-.35*s,1,.05),cup=-.1,back="8a6f50")
        for a,b in [((.36,2.08,-1.05),(.42,2.26,-1.24)),((.50,2.16,-1.05),(.62,2.36,-1.22)),((.64,2.27,-1.0),(.80,2.50,-1.10)),((.76,2.40,-.86),(.95,2.62,-.88)),((.72,2.40,-.68),(.88,2.60,-.58)),((.34,2.07,-1.06),(.30,2.16,-1.30))]:
            m = (np.array(a)+b)/2+[.02,-.03,0]
            c.tube([g(a),g(m),g(b)],[.034,.026,.001],"head","b79b74",HORN,.2,sides=4,steps=2,tip="eadfc6")
    c.tufts(lambda p,n: ease(.16,0,np.abs(p[:,0]))*ease(.2,.7,up(n))*ease(.05,-.15,p[:,2])*ease(-.95,-.8,p[:,2]),(0,.1,1),.17,.018,90,color=D,tip="5d4431",lift=.30,seed=2)
    c.tufts(lambda p,n: ease(-.5,-.8,up(n))*ease(-.55,-.7,p[:,2])*ease(-1.1,-.95,p[:,2]),(0,-1,.1),.17,.03,34,color=D,tip="50392a",lift=.3,seed=3)
    c.tube([(0,1.70,-1.12),(0,1.55,-1.13),(0,1.36,-1.09)],[.055,.045,.004],"jaw",D,FUR,.8,sides=5,steps=3)
    c.tube([(0,1.64,.92),(0,1.56,.99),(0,1.46,1.0)],[.05,.04,.005],"tail1",B,FUR,.7,sides=5,steps=2)
    return c


def bear():
    c = Clay("bear",vox=.0185,tris=1600,soft=.13,skin=.065)
    B,D,T = "3f2b1e","241812","94704c"
    c.bone("root",(0,.78,.48)); c.bone("spine",(0,.82,.08),"root"); c.bone("chest",(0,.82,-.34),"spine")
    c.bone("neck",(0,.86,-.56),"chest"); c.bone("head",(0,.92,-.82),"neck"); c.bone("jaw",(0,.84,-.90),"head"); c.bone("tail1",(0,.86,.84),"root")
    c.ball((0,.77,.46),(.30,.33,.36),"root",B); c.cone((0,.78,.36),(0,.80,-.28),.33,.35,("root","chest"),B,sx=.88)
    c.ball((0,.80,-.32),(.29,.35,.32),"chest",B); c.ball((0,1.06,-.32),(.16,.14,.24),"chest",B,k=.14); c.ball((0,.58,.05),(.24,.18,.42),"spine",D)
    c.cone((0,.88,-.50),(0,.94,-.80),.26,.19,("chest","neck"),B,sx=.9)
    c.ball((0,.97,-.86),(.175,.165,.18),"head",B,k=.08); c.cone((0,.935,-.96),(0,.90,-1.14),.095,.062,"head",T,k=.05,fur=.4); c.cone((0,.875,-.94),(0,.845,-1.09),.06,.04,"jaw",T,k=.03,fur=.4)
    c.ball((0,.925,-1.185),(.036,.028,.022),"head","0f0b0a",SKIN,0,k=.01,tag="nose")
    limbs(c,0,[(.20,.76,-.34),(.225,.44,-.25),(.21,.13,-.33),(.21,0,-.35)],[.20,.125,.088,.092],[B,B,D],"chest",paw=D,fur=.7,bulk=((0,0,0),(.11,.24,.2)))
    limbs(c,1,[(.19,.76,.48),(.225,.42,.34),(.205,.16,.54),(.205,0,.50)],[.24,.14,.09,.092],[B,B,D],"root",paw=D,fur=.7,bulk=((0,-.03,0),(.11,.25,.23)))
    def paint(p,n,k,t):
        k = mix(k,hexed("6b4a30"),ease(.1,.9,up(n))*ease(.75,1.05,p[:,1])*.7)
        k = mix(k,hexed(T),ease(-1.0,-1.06,p[:,2])*.6*(1-t.get("nose",0)))
        return k*(.76+.48*noise(p*[1,1,.5],.075,2))[:,None]
    c.paint = paint; c.model()
    c.twin(lambda s,tag,m: (c.bone("ear"+tag,m((.115,1.09,-.80)),"head"),c.ear(m((.11,1.07,-.80)),m((.165,1.20,-.79)),.066,"ear"+tag,B,"5c4331",m((.15,0,-1)),round_=True)))
    for s,tag in SIDES:
        c.eye((s*.075,.985,-1.005),.0165,"head","140c08","4a2a14",(s*.5,.15,-.8))
    claws(c,0,(.21,0,-.35),.092,"b5a486",.085); claws(c,1,(.205,0,.50),.092,"b5a486",.055)
    c.tufts(lambda p,n: ease(.42,.6,p[:,1])*ease(.9,.4,up(n))*(p[:,2]>-.75),(0,-.6,1),.11,.032,150,tip=None,lift=.16,seed=2)
    c.tufts(lambda p,n: ease(.18,0,np.abs(p[:,0]))*ease(.3,.8,up(n))*(p[:,2]>-.75)*(p[:,2]<.2),(0,.05,1),.10,.03,40,tip="8a6242",lift=.35,seed=3)
    c.tube([(0,.88,.80),(0,.84,.90)],[.07,.01],"tail1",B,FUR,.8,sides=5,steps=2)
    return c


# ------------------------------------------------------------------ small

def marmot():
    c = Clay("marmot",vox=.0078,tris=850,soft=.055,skin=.028,detail=2.4)
    B,D,P = "7d6143","33261d","b58a5c"
    c.bone("root",(0,.155,.13)); c.bone("spine",(0,.165,.03),"root"); c.bone("chest",(0,.165,-.08),"spine")
    c.bone("neck",(0,.18,-.14),"chest"); c.bone("head",(0,.205,-.20),"neck"); c.bone("jaw",(0,.185,-.225),"head")
    c.bone("tail1",(0,.12,.25),"root"); c.bone("tail2",(0,.10,.33),"tail1")
    c.ball((0,.155,.11),(.122,.125,.155),"root",B); c.cone((0,.155,.08),(0,.16,-.09),.118,.095,("root","chest"),B)
    c.cone((0,.17,-.10),(0,.20,-.19),.085,.062,("chest","neck"),B); c.ball((0,.215,-.215),(.060,.055,.068),"head",B,k=.03)
    c.cone((0,.203,-.255),(0,.193,-.292),.034,.024,"head",P,k=.02,fur=.3); c.ball((0,.184,-.26),(.026,.018,.03),"jaw",P,k=.012,fur=.3); c.ball((0,.203,-.316),(.012,.010,.008),"head","15100e",SKIN,0,k=.004)
    limbs(c,0,[(.062,.13,-.09),(.080,.075,-.055),(.074,.022,-.088),(.074,0,-.095)],[.044,.030,.018,.018],[B,D,D],"chest",paw=D)
    limbs(c,1,[(.072,.13,.12),(.098,.075,.055),(.090,.024,.125),(.090,0,.10)],[.066,.038,.02,.02],[B,D,D],"root",paw=D)
    def paint(p,n,k,t):
        k = mix(k,hexed(P),ease(.0,-.7,up(n))*ease(.05,.08,p[:,1])*.8)
        k = mix(k,hexed("cdbb9a"),ease(.45,.62,noise(p*[1,1,.4],.016,3))*ease(.1,.6,up(n))*.5)
        k = mix(k,hexed(D),ease(-.17,-.205,p[:,2])*ease(.225,.245,p[:,1])*.75)
        return k*(.85+.3*noise(p,.03,5))[:,None]
    c.paint = paint; c.model()
    c.twin(lambda s,tag,m: (c.bone("ear"+tag,m((.042,.255,-.20)),"head"),c.ear(m((.040,.250,-.20)),m((.060,.283,-.195)),.018,"ear"+tag,B,"6a5040",m((.3,0,-1)),round_=True)))
    for s,tag in SIDES:
        c.eye((s*.043,.228,-.258),.0092,"head","0d0908",None,(s*.8,.2,-.5))
    c.tube([(0,.13,.23),(0,.11,.30),(0,.085,.40)],[.026,.036,.005],["root","tail1","tail2"],"5b4532",FUR,.9,sides=6,steps=4,tip=D)
    c.tufts(lambda p,n: ease(-.2,.5,up(n))*(p[:,2]>-.14),(0,-.3,1),.038,.012,70,tip="c4ad88",lift=.2,seed=4)
    return c


def rodent():
    c = Clay("rodent",vox=.0056,tris=720,soft=.035,skin=.02,detail=3.2)
    B,D,P,S = "5a4a3e","352c27","86705c","a87f74"
    c.bone("root",(0,.075,.085)); c.bone("spine",(0,.085,.02),"root"); c.bone("chest",(0,.075,-.05),"spine")
    c.bone("neck",(0,.075,-.09),"chest"); c.bone("head",(0,.082,-.13),"neck"); c.bone("jaw",(0,.066,-.15),"head")
    c.bone("tail1",(0,.062,.155),"root"); c.bone("tail2",(0,.035,.25),"tail1"); c.bone("tail3",(0,.022,.35),"tail2")
    c.ball((0,.078,.075),(.062,.066,.085),"root",B); c.cone((0,.080,.06),(0,.070,-.06),.062,.046,("root","chest"),B)
    c.cone((0,.074,-.07),(0,.082,-.125),.042,.034,("chest","neck"),B); c.ball((0,.084,-.135),(.033,.030,.040),"head",B,k=.018)
    c.cone((0,.078,-.155),(0,.066,-.205),.022,.0095,"head",P,k=.012,fur=.3); c.ball((0,.066,-.216),(.0075,.007,.006),"head",S,SKIN,0,k=.003); c.cone((0,.064,-.155),(0,.058,-.19),.012,.006,"jaw",P,k=.006)
    limbs(c,0,[(.034,.062,-.06),(.044,.038,-.045),(.041,.012,-.064),(.041,0,-.068)],[.022,.013,.0085,.0085],[B,D,S],"chest",paw=S)
    limbs(c,1,[(.040,.070,.075),(.056,.042,.035),(.050,.014,.085),(.050,0,.070)],[.034,.021,.0095,.0095],[B,D,S],"root",paw=S)
    def paint(p,n,k,t):
        k = mix(k,hexed(D),ease(.2,.85,up(n))*ease(.06,.1,p[:,1])*.7)
        k = mix(k,hexed(P),ease(0,-.7,up(n))*ease(.02,.035,p[:,1])*.8)
        return k*(.85+.3*noise(p,.016,5))[:,None]
    c.paint = paint; c.model()
    c.twin(lambda s,tag,m: (c.bone("ear"+tag,m((.024,.108,-.122)),"head"),c.ear(m((.022,.104,-.122)),m((.046,.140,-.112)),.020,"ear"+tag,B,"b98c80",m((.35,.05,-1)),round_=True)))
    for s,tag in SIDES:
        c.eye((s*.0225,.095,-.160),.0066,"head","0c0807",None,(s*.8,.3,-.5))
    c.tube([(0,.068,.148),(0,.045,.21),(0,.024,.30),(0,.018,.38),(.012,.014,.46)],[.013,.011,.008,.0055,.001],["root","tail1","tail2","tail3"],S,SKIN,.3,sides=5,steps=8)
    c.tufts(lambda p,n: ease(0,.5,up(n))*(p[:,2]>-.10),(0,-.2,1),.022,.0065,46,lift=.22,seed=4)
    return c


def hopper():
    c = Clay("hopper",vox=.0085,tris=900,soft=.055,skin=.03,detail=2.2)
    B,D,P = "8d6c49","4c3725","efe4cf"
    c.bone("root",(0,.20,.14)); c.bone("spine",(0,.22,.03),"root"); c.bone("chest",(0,.20,-.10),"spine")
    c.bone("neck",(0,.22,-.16),"chest"); c.bone("head",(0,.30,-.225),"neck"); c.bone("jaw",(0,.265,-.25),"head"); c.bone("tail1",(0,.205,.255),"root")
    c.ball((0,.195,.13),(.095,.12,.135),"root",B); c.cone((0,.205,.09),(0,.185,-.10),.105,.075,("root","chest"),B,sx=.88)
    c.ball((0,.165,-.10),(.062,.085,.075),"chest",B); c.cone((0,.20,-.13),(0,.29,-.215),.062,.044,("chest","neck"),B)
    c.ball((0,.305,-.235),(.050,.050,.066),"head",B,k=.028); c.cone((0,.293,-.27),(0,.276,-.312),.032,.021,"head",P,k=.02,fur=.3); c.ball((0,.266,-.275),(.02,.014,.028),"jaw",P,k=.01); c.ball((0,.282,-.334),(.0095,.008,.006),"head","6d4a40",SKIN,0,k=.003)
    limbs(c,0,[(.045,.155,-.10),(.050,.095,-.075),(.042,.028,-.115),(.042,0,-.120)],[.036,.021,.014,.015],[B,B,P],"chest",paw=P)
    limbs(c,1,[(.060,.185,.13),(.085,.115,.045),(.072,.045,.175),(.072,0,.115)],[.082,.046,.020,.018],[B,B,P],"root",paw=P,bulk=((.0,-.035,-.01),(.045,.085,.085)))
    def paint(p,n,k,t):
        k = mix(k,hexed(P),ease(-.1,-.7,up(n))*ease(.05,.09,p[:,1])*.9)
        k = mix(k,hexed(D),ease(.50,.66,noise(p*[1,1,.45],.02,3))*ease(-.2,.5,up(n))*.5)
        k = mix(k,hexed(P),ease(.22,.255,p[:,2])*.6)
        r = np.hypot(np.hypot(np.abs(p[:,0])-.045,p[:,1]-.318),p[:,2]+.25)
        k = mix(k,hexed(P),ease(.026,.016,r)*.7)
        return k*(.88+.24*noise(p,.03,5))[:,None]
    c.paint = paint; c.model()
    c.twin(lambda s,tag,m: (c.bone("ear"+tag,m((.022,.345,-.215)),"head"),c.ear(m((.020,.335,-.215)),m((.062,.525,-.150)),.028,"ear"+tag,B,"c79f86",m((.55,.0,-1))),
        c.tube([m((.055,.488,-.158)),m((.064,.532,-.146))],[.0145,.001],"ear"+tag,"231913",FUR,.4,sides=4,steps=1)))
    for s,tag in SIDES:
        c.eye((s*.0430,.318,-.255),.0115,"head","1b0f08","8a5620",(s,.15,-.3))
    c.tube([(0,.205,.245),(0,.235,.285),(0,.265,.295)],[.030,.036,.006],"tail1","f7f1e4",FUR,.9,sides=6,steps=3)
    c.tufts(lambda p,n: ease(-.3,.3,up(n))*(p[:,2]>-.14),(0,-.3,1),.035,.011,60,lift=.18,seed=4)
    return c


def stoat():
    c = Clay("stoat",vox=.0098,tris=1050,soft=.045,skin=.035,detail=1.6)
    B,D,P = "9c6433","5e3a1e","f1e3c0"
    c.bone("root",(0,.205,.30)); c.bone("spine",(0,.225,.08),"root"); c.bone("chest",(0,.20,-.15),"spine")
    c.bone("neck",(0,.215,-.25),"chest"); c.bone("head",(0,.285,-.385),"neck"); c.bone("jaw",(0,.258,-.41),"head")
    c.bone("tail1",(0,.215,.40),"root"); c.bone("tail2",(0,.20,.53),"tail1"); c.bone("tail3",(0,.19,.66),"tail2")
    c.ball((0,.20,.27),(.078,.088,.14),"root",B); c.cone((0,.205,.24),(0,.215,.05),.080,.070,("root","spine"),B); c.cone((0,.215,.05),(0,.195,-.17),.070,.080,("spine","chest"),B)
    c.cone((0,.20,-.18),(0,.28,-.36),.072,.056,("chest","neck"),B); c.ball((0,.292,-.395),(.058,.048,.072),"head",B,k=.03)
    c.cone((0,.28,-.44),(0,.268,-.485),.032,.021,"head",B,k=.02,fur=.3); c.cone((0,.262,-.42),(0,.252,-.475),.020,.013,"jaw",P,k=.01); c.ball((0,.276,-.508),(.011,.009,.008),"head","1a1110",SKIN,0,k=.003)
    limbs(c,0,[(.052,.165,-.16),(.066,.10,-.125),(.060,.032,-.165),(.060,0,-.172)],[.044,.027,.018,.019],[B,B,D],"chest",paw=D)
    limbs(c,1,[(.054,.175,.28),(.076,.105,.21),(.068,.038,.305),(.068,0,.28)],[.062,.036,.019,.020],[B,B,D],"root",paw=D)
    def paint(p,n,k,t):
        k = mix(k,hexed(D),ease(.45,.95,up(n))*ease(.15,.22,p[:,1])*.45)
        edge = .185+.10*ease(-.18,-.36,p[:,2])+.008*np.sin(p[:,2]*60)
        k = mix(k,hexed(P),ease(edge,edge-.030,p[:,1])*ease(.4,-.25,up(n))*ease(.10,.13,p[:,1]))
        return k*(.88+.22*noise(p*[1,1,.4],.03,5))[:,None]
    c.paint = paint; c.model()
    c.twin(lambda s,tag,m: (c.bone("ear"+tag,m((.042,.325,-.365)),"head"),c.ear(m((.040,.318,-.365)),m((.063,.357,-.355)),.023,"ear"+tag,B,"d9b796",m((.3,0,-1)),round_=True)))
    for s,tag in SIDES:
        c.eye((s*.036,.303,-.445),.0095,"head","0d0807",None,(s*.6,.25,-.7))
    c.tube([(0,.215,.38),(0,.20,.50),(0,.185,.63),(0,.19,.74),(0,.20,.83)],[.030,.030,.034,.036,.002],["root","tail1","tail2","tail3"],B,FUR,.8,sides=6,steps=8,tip="16100e")
    return c


# ------------------------------------------------------------------ hide and shell

def toad():
    c = Clay("toad",vox=.0125,tris=1250,soft=.08,skin=.045)
    B,D,P,W = "6a6a34","3d4022","cdbf86","8f8642"
    c.bone("root",(0,.30,.22)); c.bone("spine",(0,.34,.05),"root"); c.bone("chest",(0,.36,-.12),"spine")
    c.bone("neck",(0,.38,-.20),"chest"); c.bone("head",(0,.42,-.28),"neck"); c.bone("jaw",(0,.36,-.24),"head"); c.bone("throat",(0,.29,-.30),"chest")
    c.ball((0,.30,.16),(.29,.26,.30),"root",B,SKIN,pitch=18); c.ball((0,.34,-.10),(.27,.23,.26),"chest",B,SKIN,pitch=18); c.ball((0,.20,.02),(.27,.17,.32),"spine",P,SKIN)
    c.ball((0,.44,-.32),(.225,.115,.20),"head",B,SKIN,k=.06); c.ball((0,.355,-.33),(.215,.075,.19),"jaw",P,SKIN,k=.03); c.ball((0,.285,-.28),(.17,.11,.16),"throat",P,SKIN,k=.05)
    for s in (-1,1):
        c.ball((s*.135,.545,-.30),(.075,.072,.085),"head",B,SKIN,k=.03); c.ball((s*.17,.49,-.12),(.055,.05,.12),"head",W,SKIN,k=.02,yaw=-12*s,tag="gland")
    limbs(c,0,[(.20,.26,-.16),(.33,.20,-.06),(.30,.05,-.22),(.29,0,-.27)],[.10,.062,.045,.03],[B,B,B],"chest",kind=SKIN,paw=B)
    limbs(c,1,[(.20,.22,.24),(.42,.31,-.02),(.37,.06,.26),(.40,0,.08)],[.13,.10,.055,.032],[B,B,B],"root",kind=SKIN,paw=B,bulk=((.10,.05,-.12),(.12,.12,.19)))
    rng = np.random.default_rng(5)
    for i in range(46):
        a,b = rng.uniform(-1.05,1.05),rng.uniform(-.8,.95)
        x,z = math.sin(a)*.27*math.sqrt(1-b*b*.75),b*.42+.06
        y = .30+.235*math.cos(a)*math.sqrt(max(0,1-b*b*.75))-.10*(z-.02)
        c.ball((x,y,z),rng.uniform(.018,.04),"root" if z>.12 else "spine" if z>-.05 else "chest",W,SKIN,k=.02,tag="wart")
    def paint(p,n,k,t):
        m = noise(p,.10,4)
        k = mix(k,hexed(D),ease(.52,.66,m)*ease(-.3,.2,up(n))*.8)
        k = mix(k,hexed(W),np.clip(t.get("wart",0)+t.get("gland",0),0,1)*.75)
        k = mix(k,hexed(P),ease(-.2,-.7,up(n))*.85)
        k = mix(k,hexed("b8a64e"),ease(.028,.008,np.abs(p[:,0]))*ease(.5,.9,up(n))*.8)
        return k*(.9+.2*noise(p,.04,8))[:,None]
    c.paint = paint; c.model(); c.body["fur"][:] = .7
    for s,tag in SIDES:
        c.eye((s*.168,.565,-.325),.045,"head","120d06","e0a92c",(s*.85,.25,-.5))
        for pair,at,reach,turn in ((0,(.29,.012,-.27),.13,8),(1,(.40,.012,.08),.20,-14)):
            for a in (-44,-4,36) if pair==0 else (-52,-24,4,32):
                d = turned([0,0,-1],yaw=a-turn*s)
                o = np.array([at[0]*s,at[1]+.012,at[2]+.03])
                c.tube([o,o+d*reach*.6,o+d*reach],[.026,.017,.021],f"leg{pair}c{tag}",B,SKIN,.4,sides=5,steps=2,flat=.6,face=(0,1,0))
        c.tube([(s*.02,.392,-.525),(s*.13,.395,-.47),(s*.205,.41,-.32),(s*.215,.42,-.20)],[.006,.008,.008,.002],"head",D,SKIN,0,sides=4,steps=5)
    return c


def mossback():
    c = Clay("mossback",vox=.022,tris=2300,soft=.09,skin=.05)
    S,D,M,K = "666545","33352a","64792f","6d674a"
    c.bone("root",(0,.42,.12)); c.bone("spine",(0,.46,.02),"root"); c.bone("chest",(0,.40,-.40),"spine")
    c.bone("neck",(0,.38,-.66),"chest"); c.bone("head",(0,.46,-.98),"neck"); c.bone("jaw",(0,.40,-1.02),"head"); c.bone("tail1",(0,.26,.86),"root")
    c.ball((0,.42,.06),(.80,.52,.86),"root",S,SHELL,k=.05,tag="shell"); c.ball((0,.30,.06),(.86,.13,.94),"root",D,SHELL,k=.05,tag="rim"); c.ball((0,.22,.04),(.66,.12,.76),"root","9a9068",SHELL,k=.05)
    # Scutes: five down the middle, four either side, and a scalloped rim.
    plates = [(0,-.56),(0,-.24),(0,.08),(0,.40),(0,.70)]+[(t*x,z) for t in (-1,1) for x,z in [(.40,-.42),(.50,-.06),(.50,.30),(.38,.62)]]
    crown = lambda x,z: .42+.52*np.sqrt(np.maximum(.03,1-(x/.80)**2-((z-.06)/.86)**2))
    for x,z in plates:
        h = float(crown(x,z)); n = unit([x/.64,(h-.42)/.27,(z-.06)/.74])
        c.ball((x-n[0]*.034,h-n[1]*.034,z-n[2]*.034),(.165,.078,.165),"root",S,SHELL,k=.03,tag="shell",pitch=math.degrees(math.atan2(n[2],n[1])),roll=-math.degrees(math.asin(np.clip(n[0],-1,1))))
    for t in (-1,1):
        for i in range(9):
            a = math.radians(-72+i*18)
            c.ball((t*math.cos(a)*.87,.285,.06+math.sin(a)*.94),(.085,.042,.085),"root",S,SHELL,k=.015,tag="rim")
    c.cone((0,.36,-.62),(0,.46,-.95),.155,.12,("chest","neck"),K,SKIN); c.ball((0,.49,-1.03),(.135,.115,.17),"head",K,SKIN,k=.05); c.cone((0,.475,-1.13),(0,.43,-1.235),.075,.03,"head","3d3a2c",HORN,k=.03)
    c.ball((0,.405,-1.07),(.10,.05,.13),"jaw",K,SKIN,k=.02)
    for s in (-1,1):
        c.ball((s*.095,.545,-1.06),(.05,.03,.07),"head","4e4c36",SKIN,k=.02)
    for pair,z,k in ((0,-.52,"chest"),(1,.62,"root")):
        limbs(c,pair,[(.46,.32,z),(.62,.23,z+(.07 if pair==0 else -.06)),(.60,.10,z-.02),(.60,0,z-.04)],[.17,.145,.125,.125],[K,K,K],k,kind=SKIN)
        for s,tag in SIDES:
            c.ball((s*.60,.055,z-.04),(.135,.065,.15),f"leg{pair}c{tag}",K,SKIN,k=.03)
    def paint(p,n,k,t):
        dome,rim = np.clip(t.get("shell",0),0,1),np.clip(t.get("rim",0),0,1)
        shell = np.clip(dome+rim,0,1)
        q = np.array(plates)
        d = np.hypot((p[:,0,None]-q[:,0])*1.0,(p[:,2,None]-q[:,1])*1.15)
        near = np.sort(d,1)
        groove = ease(.13,.05,near[:,1]-near[:,0])
        ring = .5+.5*np.cos(near[:,0]*2*math.pi/.062)
        k = mix(k,hexed("aa9d63"),dome*ease(.19,.05,near[:,0])*.85)
        k = mix(k,hexed("2a2c20"),dome*(groove*.97+(1-groove)*ring*.30))
        k = mix(k,hexed("77744c"),rim*(1-dome)*ease(.2,.7,up(n))*.7)
        g = noise(p,.20,4)*.7+noise(p,.06,6)*.3+.16*groove
        k = mix(k,hexed(M),shell*ease(.56,.68,g)*ease(.25,.8,up(n))*.9)
        k = mix(k,hexed("9aa856"),shell*ease(.70,.80,g)*ease(.4,.9,up(n))*.7)
        return k*(.84+.32*noise(p,.045,8))[:,None]
    c.paint = paint; c.model(); c.body["fur"][:] = np.maximum(c.body["fur"],.65)
    for s,tag in SIDES:
        c.eye((s*.118,.515,-1.085),.021,"head","140f08","d8b448",(s,.15,-.4))
        for pair,z in ((0,-.52),(1,.62)):
            for t in (-1,0,1):
                c.tube([(s*(.60+t*.07),.05,z-.15),(s*(.60+t*.075),.012,z-.235)],[.026,.002],f"leg{pair}c{tag}","b9ac84",HORN,0,sides=4,steps=1)
    moss = lambda p,n: ease(.55,.8,up(n))*ease(.6,.74,p[:,1])*ease(.56,.66,noise(p,.20,4)*.7+noise(p,.06,6)*.3)
    c.tufts(moss,(0,1,.2),.075,.018,110,color="566b2a",tip="9cab54",lift=.85,seed=3,jitter=.5)
    c.tufts(lambda p,n: ease(.74,.84,p[:,1]),(0,1,0),.17,.020,10,color="4f6428",tip="93a34e",lift=.7,seed=8,jitter=.55)
    c.tube([(0,.28,.82),(0,.24,.98),(.03,.18,1.12)],[.085,.05,.004],"tail1",K,SKIN,.6,sides=6,steps=4)
    return c


def seal():
    c = Clay("seal",vox=.0145,tris=1150,soft=.08,skin=.055)
    B,D,P = "7b7f82","34383c","c9c6ba"
    c.bone("root",(0,.21,.28)); c.bone("spine",(0,.235,.02),"root"); c.bone("chest",(0,.235,-.26),"spine")
    c.bone("neck",(0,.26,-.44),"chest"); c.bone("head",(0,.35,-.62),"neck"); c.bone("jaw",(0,.315,-.68),"head")
    c.bone("tail1",(0,.15,.54),"root"); c.bone("tail2",(0,.11,.74),"tail1")
    c.ball((0,.225,-.08),(.245,.215,.40),"spine",B,SKIN); c.cone((0,.215,.05),(0,.14,.55),.20,.095,("spine","tail1"),B,SKIN); c.cone((0,.14,.55),(0,.09,.80),.09,.05,("tail1","tail2"),B,SKIN)
    c.ball((0,.225,-.28),(.215,.20,.24),"chest",B,SKIN); c.cone((0,.245,-.36),(0,.345,-.60),.175,.115,("chest","neck"),B,SKIN)
    c.ball((0,.365,-.655),(.105,.098,.12),"head",B,SKIN,k=.04)
    for s in (-1,1):
        c.ball((s*.035,.338,-.755),(.044,.036,.045),"head",P,SKIN,k=.02)
    c.ball((0,.315,-.72),(.045,.028,.06),"jaw",P,SKIN,k=.015); c.ball((0,.368,-.792),(.022,.016,.012),"head","0f0d0d",SKIN,0,k=.006)
    def paint(p,n,k,t):
        k = mix(k,hexed("4f555a"),ease(.0,.8,up(n))*.7)
        k = mix(k,hexed(P),ease(.1,-.6,up(n))*.8)
        g = noise(p*[1,1.2,.8],.045,7)
        k = mix(k,hexed(D),ease(.60,.70,g)*ease(-.5,.1,up(n))*.8*ease(-.62,-.5,p[:,2]))
        k = mix(k,hexed("aeb0aa"),ease(.36,.26,g)*ease(-.3,.3,up(n))*.5)
        return k
    c.paint = paint; c.model(); c.body["fur"][:] = .15
    for s,tag in SIDES:
        c.bone("flip"+tag,(s*.17,.13,-.24),"chest"); c.bone("hind"+tag,(s*.03,.09,.78),"tail2")
        c.tube([(s*.15,.14,-.24),(s*.26,.06,-.19),(s*.36,.018,-.08)],[.055,.075,.03],"flip"+tag,"4a4f53",SKIN,.1,sides=8,steps=3,flat=.24,face=(.35*s,1,0))
        c.tube([(s*.02,.10,.74),(s*.07,.075,.88),(s*.15,.05,1.02)],[.035,.055,.03],"hind"+tag,"4a4f53",SKIN,.1,sides=8,steps=3,flat=.24,face=(-.6*s,1,.1))
        c.eye((s*.068,.392,-.735),.021,"head","0b0808",None,(s*.6,.25,-.75))
        for k in range(3):
            c.tube([(s*.05,.335-.012*k,-.775),(s*(.115+.012*k),.325-.026*k,-.785)],[.0035,.0008],"head","e9e4d6",HORN,0,sides=3,steps=1)
    return c


# ------------------------------------------------------------------ birds

def wing(c,s,tag,shoulder,wrist,tip,chord,top,under,end,flight,fingers=5,back=.35,plain=False):
    """An open wing: an arm of small feathers, then long ones fanned from arm
    and hand. Rests level; game/beast.gd beats it."""
    m = lambda p: np.array([p[0]*s,p[1],p[2]],float)
    a,b,t = m(shoulder),m(wrist),m(tip)
    c.bone("wing1"+tag,a,"root"); c.bone("wing2"+tag,b,"wing1"+tag)
    c.tube([a,(a+b)/2+[0,.0,-chord*.08],b,(b*.35+t*.65)],[chord*.24,chord*.26,chord*.17,chord*.05],["wing1"+tag,"wing1"+tag,"wing2"+tag,"wing2"+tag],top,FEATHER,.6,sides=4 if plain else 6,steps=2 if plain else 5,flat=.24,face=(0,1,0),back=under)
    def vane(root,dir,l,w,bone,color,color2):
        d = unit(dir)
        c.tube([root,root+d*l*.55+[0,.012*l,0],root+d*l],[w*.55,w,w*.34],bone,color,FEATHER,.45,sides=4,steps=1 if plain else 2,flat=.07,face=(0,1,0),back=under if color2 is None else color2,tip=color2)
    for i in range(2 if plain else 4):
        f = i/(1. if plain else 3.)
        vane(a+(b-a)*(f*.94)+[0,-.004,chord*.10],[s*(.05+.12*f),0,1],chord*(.80+.05*math.sin(f*9)),chord*(.36 if plain else .29),"wing1"+tag,top,flight)
    for i in range(fingers):
        f = i/(fingers-1.)
        ang = math.radians(78-68*f)    # from straight back to nearly along the hand
        l = np.linalg.norm(t-b)
        vane(b+(t-b)*f*.30+[0,-.002*i,chord*.06*(1-f)],[s*math.cos(ang),0,math.sin(ang)+back*(1-f)*.2],l*(.62+.36*f),chord*.19,"wing2"+tag,flight if i else top,end)


def folded(c,s,tag,at,tip,wide,top,flight,end,plain=False):
    """The same wing shut against the side."""
    m = lambda p: np.array([p[0]*s,p[1],p[2]],float)
    a,t = m(at),m(tip)
    c.bone("fold"+tag,a,"root")
    c.tube([a+[0,0,-wide*.35],a*.62+t*.38,t*.8+a*.2],[wide*.45,wide,wide*.45],"fold"+tag,top,FEATHER,.8,sides=4 if plain else 6,steps=2 if plain else 4,flat=.30,face=(s,.45,0))
    for k in range(1 if plain else 3):
        o = np.array([0,-wide*.18*k,-wide*.45*k])
        c.tube([a*.45+t*.55+o,t+o],[wide*.42,wide*.12],"fold"+tag,flight,FEATHER,.6,sides=4,steps=1,flat=.22,face=(s,.6,0),tip=end)


def perch(c,hip,heel,foot,toe,radii,color,thigh,toes=.05,web=None,sides=5):
    """A bird's legs: thigh to the backward heel, heel to the foot, toes."""
    c.limb(0,[hip,heel,foot,toe],"root")
    for s,tag in SIDES:
        q = [np.array(p,float)*[s,1,1] for p in (hip,heel,foot,toe)]
        n = lambda k: f"leg0{k}{tag}"
        c.tube([q[0],q[0]*.55+q[1]*.45],[radii[0],radii[1]*1.2],n("a"),thigh,FEATHER,.6,sides=6,steps=2)
        c.tube([q[0]*.55+q[1]*.45,q[1]],[radii[1],radii[1]*1.05],n("a"),color,SHELL,.3,sides=sides,steps=1)
        c.tube([q[1],q[2]],[radii[1]*1.1,radii[2]],n("b"),color,SHELL,.3,sides=sides,steps=1)
        base = q[2]
        ends = [base+turned([0,0,-toes],yaw=a)+[0,-base[1]+radii[2]*.35,0] for a in (-32,0,32)]
        for e in ends+[base+[0,-base[1]+radii[2]*.35,toes*.5]]:
            c.tube([base,e],[radii[2]*.95,radii[2]*.3],n("c"),color,SHELL,.3,sides=min(4,sides),steps=1)
        if web:
            c.piece(np.array([base]+ends),np.tile([0,1.,0],(4,1)),[(0,2,1),(0,3,2),(0,1,2),(0,2,3)],np.tile(hexed(web),(4,1)),SHELL,.3,c.weigh(n("c"),4))


def tailfan(c,root,back,l,w,n,spread,color,end,pitch=0.,band=None):
    r = np.array(root,float)
    c.bone("tail1",r,"root")
    for i in range(n):
        a = (i-(n-1)/2)*spread/(max(1,n-1))
        d = turned([0,0,1],yaw=a,pitch=pitch)
        c.tube([r+[0,.002*abs(i-(n-1)/2),0],r+d*l*.6,r+d*l*(1-.05*abs(i-(n-1)/2))],[w*.6,w,w*.55],"tail1",color,FEATHER,.6,sides=4,steps=2,flat=.10,face=(0,1,0),tip=end)


def wader(name,body,back,pale,legs,bill,crest,G,strider=False):
    c = Clay(name,vox=.0115,tris=800,soft=.05,skin=.035,detail=1.5)
    c.bone("root",(0,.74,.05)); c.bone("neck",(0,.80,-.15),"root"); c.bone("neck2",(0,.93,-.23),"neck"); c.bone("head",(0,1.13,-.24),"neck2"); c.bone("jaw",(0,1.118,-.28),"head")
    fat = 1.15 if strider else 1.
    c.ball((0,.74,.02),(.115*fat,.115*fat,.235),"root",body,FEATHER,pitch=14); c.ball((0,.71,-.06),(.095*fat,.10*fat,.15),"root",pale,FEATHER,pitch=18)
    c.cone((0,.78,-.11),(0,.855,-.245),.068*fat,.044,("root","neck"),pale,FEATHER); c.cone((0,.855,-.245),(0,.98,-.215),.043,.034,("neck","neck2"),pale,FEATHER); c.cone((0,.98,-.215),(0,1.115,-.235),.034,.034,("neck2","head"),pale,FEATHER)
    c.ball((0,1.135,-.255),(.042,.042,.066),"head",pale,FEATHER,k=.02)
    def paint(p,n,k,t):
        x,y,z = p.T
        k = mix(k,hexed(back),ease(0,.7,up(n))*ease(.70,.76,y)*ease(-.16,-.05,z)*.9)
        if not strider:
            k = mix(k,hexed("20242c"),ease(1.135,1.155,y)*ease(-.31,-.27,z)*.95)
            k = mix(k,hexed("3b4048"),ease(.022,.008,np.abs(x))*ease(-.25,-.27,z)*ease(1.08,1.03,y)*(noise(p,.02,3)>.45)*.8)
        else:
            k = mix(k,hexed("5a636c"),ease(1.10,1.0,y)*ease(.80,.90,y)*.8)
            k = mix(k,hexed(crest),ease(1.155,1.17,y)*.9)
        return k*(.9+.2*noise(p,.03,5))[:,None]
    c.paint = paint; c.model()
    c.tube([(0,1.14,-.30),(0,1.128,-.40),(0,1.108,-.50)] if not strider else [(0,1.14,-.30),(0,1.142,-.385),(0,1.09,-.455)],[.021,.014,.001] if not strider else [.03,.024,.002],"head",bill,HORN,.1,sides=5,steps=3,tip="3a3020")
    c.tube([(0,1.122,-.29),(0,1.112,-.39),(0,1.106,-.475 if not strider else -.42)],[.014,.009,.001],"jaw",bill,HORN,.1,sides=4,steps=2)
    for s,tag in SIDES:
        c.eye((s*.036,1.146,-.285),.0095,"head","0c0a08","f0c030",(s,.12,-.35))
        wing(c,s,tag,(.075,.80,-.10),(.40,.82,-.13),(.88,.80,-.02),.26,back,body,"23272e","3a414b" if not strider else "4d565f")
        folded(c,s,tag,(.095*fat,.775,-.10),(.045,.70,.34),.105,back,"4d5764","23272e")
    if strider:
        for k in range(6):
            c.tube([(0,1.165,-.27+.016*k),(0,1.235-.012*k,-.20+.035*k),(0,1.25-.030*k,-.135+.05*k)],[.013,.014,.002],"head",crest,FEATHER,.4,sides=4,steps=2,flat=.35,face=(1,0,0))
    else:
        for s in (-1,1):
            c.tube([(s*.014,1.155,-.235),(s*.02,1.135,-.12),(s*.018,1.07,-.02)],[.010,.007,.001],"head",crest,FEATHER,.2,sides=4,steps=3)
        c.tufts(lambda p,n: ease(-.05,-.14,p[:,2])*ease(.84,.78,p[:,1])*ease(.2,-.4,n[:,2]),(0,-1,.05),.13,.011,26,color="c6ccd2",tip="eceff0",lift=.12,seed=2,kind=FEATHER)
    tailfan(c,(0,.71,.21),0,.17,.035,5,34,back,"2d333b",pitch=-16)
    perch(c,(.055,.70,.03),(.060,.45,.10),(.060,.022,.035),(.060,0,-.07),[.045,.0145,.0115],legs,body,.115)
    c.tufts(lambda p,n: ease(0,.6,up(n))*ease(-.02,.1,p[:,2]),(0,-.2,1),.10,.017,30,color=back,tip="8b97a5",lift=.12,seed=5,kind=FEATHER)
    if G!=1:
        grow(c,G); c.detail /= G
    return c


def heron():
    return wader("heron","a09f9c","74787c","e6dfce","8a7a48","d89a34","1c2028",1.0)


def strider():
    return wader("strider","949693","5b6268","bcb8aa","c2a14a","c98f2c","c8582c",1.62,True)


def gull():
    c = Clay("gull",vox=.0072,tris=560,soft=.03,skin=.022,detail=2.6)
    W,G = "f4eee0","96979a"
    c.bone("root",(0,.225,.03)); c.bone("neck",(0,.27,-.09),"root"); c.bone("head",(0,.345,-.135),"neck"); c.bone("jaw",(0,.334,-.17),"head")
    c.ball((0,.225,.0),(.072,.074,.155),"root",W,FEATHER,pitch=12); c.cone((0,.20,.06),(0,.205,.19),.055,.022,"root",W,FEATHER); c.cone((0,.25,-.09),(0,.335,-.135),.056,.040,("root","neck"),W,FEATHER); c.ball((0,.35,-.145),(.039,.038,.050),"head",W,FEATHER,k=.015)
    c.paint = lambda p,n,k,t: mix(k,hexed(G),ease(.2,.75,up(n))*ease(.24,.27,p[:,1])*ease(-.09,-.05,p[:,2])*ease(.20,.14,p[:,2])*.9)
    c.model()
    c.tube([(0,.35,-.185),(0,.347,-.222),(0,.332,-.246)],[.0155,.0125,.002],"head","e0ab35",HORN,0,sides=5,steps=3); c.tube([(0,.337,-.18),(0,.330,-.228)],[.010,.004],"jaw","d09428",HORN,0,sides=4,steps=1)
    for s,tag in SIDES:
        c.eye((s*.030,.360,-.170),.0062,"head","15110c","e8d9a0",(s,.1,-.35))
        wing(c,s,tag,(.045,.262,-.06),(.29,.275,-.10),(.68,.265,.0),.155,G,W,"1a1c1f",G)
        folded(c,s,tag,(.060,.245,-.06),(.022,.218,.27),.062,G,"7d8791","16181b")
    tailfan(c,(0,.205,.17),0,.105,.024,5,40,W,"eae7dc",pitch=-3)
    perch(c,(.032,.185,.02),(.035,.105,.045),(.035,.012,.02),(.035,0,-.03),[.022,.0072,.0066],"d79a86",W,.048,web="d79a86")
    return c


def piper():
    c = Clay("piper",vox=.0062,tris=240,soft=.02,skin=.014,detail=4.5)
    B,W = "8c7355","f4efe2"
    c.bone("root",(0,.125,.01)); c.bone("neck",(0,.15,-.045),"root"); c.bone("head",(0,.185,-.068),"neck"); c.bone("jaw",(0,.182,-.09),"head")
    c.ball((0,.128,.0),(.041,.042,.078),"root",B,FEATHER,pitch=14); c.cone((0,.143,-.045),(0,.178,-.068),.031,.024,("root","neck"),B,FEATHER); c.ball((0,.188,-.073),(.0235,.0225,.028),"head",B,FEATHER,k=.01)
    def paint(p,n,k,t):
        k = mix(k,hexed("4e3c2b"),ease(.48,.60,noise(p,.011,3))*ease(0,.5,up(n))*.8)
        return mix(k,hexed(W),ease(.15,-.35,up(n))*.95)
    c.paint = paint; c.model()
    c.tube([(0,.187,-.095),(0,.183,-.128),(0,.174,-.156)],[.0062,.0042,.0012],"head","2b241d",HORN,0,sides=4,steps=2)
    for s,tag in SIDES:
        c.eye((s*.0185,.193,-.086),.0042,"head","0c0908",None,(s,.1,-.3))
        wing(c,s,tag,(.027,.142,-.03),(.115,.147,-.045),(.235,.143,.005),.062,B,W,"3a2f25","6a5844",fingers=2,plain=True)
        folded(c,s,tag,(.034,.135,-.025),(.012,.120,.105),.031,B,"6a5844","2f261e",plain=True)
    tailfan(c,(0,.115,.066),0,.04,.012,3,26,"6a5844","3a2f25",pitch=-6)
    perch(c,(.018,.10,.005),(.019,.062,.018),(.019,.007,.004),(.019,0,-.018),[.012,.0042,.0036],"3b3a30",W,.024,sides=3)
    return c


def grouse():
    c = Clay("grouse",vox=.0078,tris=620,soft=.035,skin=.022,detail=2.8)
    B,D,P = "7d5b3c","2c1f17","d8c6a2"
    c.bone("root",(0,.185,.03)); c.bone("neck",(0,.235,-.085),"root"); c.bone("head",(0,.325,-.125),"neck"); c.bone("jaw",(0,.316,-.15),"head")
    c.ball((0,.185,.01),(.098,.095,.145),"root",B,FEATHER,pitch=14); c.ball((0,.18,-.06),(.082,.085,.085),"root",B,FEATHER); c.cone((0,.225,-.08),(0,.315,-.122),.060,.036,("root","neck"),B,FEATHER); c.ball((0,.332,-.130),(.032,.030,.040),"head",B,FEATHER,k=.012)
    def paint(p,n,k,t):
        bar = .5+.5*np.sin((p[:,2]*.7+p[:,1]*.9+.02*noise(p,.03,2))*2*math.pi/.030)
        k = mix(k,hexed(D),ease(.5,.8,bar)*.6*(p[:,1]<.31)); k = mix(k,hexed(P),ease(.55,.2,bar)*ease(.3,-.5,up(n))*.85)
        k = mix(k,hexed(D),ease(-.05,-.075,p[:,2])*ease(.23,.25,p[:,1])*ease(.295,.27,p[:,1])*.7)
        return k*(.88+.24*noise(p,.02,5))[:,None]
    c.paint = paint; c.model()
    c.tube([(0,.332,-.163),(0,.330,-.180),(0,.318,-.192)],[.0105,.008,.001],"head","3a332b",HORN,0,sides=4,steps=2)
    for s,tag in SIDES:
        c.eye((s*.0255,.342,-.150),.0056,"head","0c0908",None,(s,.1,-.35))
        c.tube([(s*.022,.352,-.158),(s*.025,.357,-.135)],[.0065,.004],"head","c8402c",SKIN,.2,sides=4,steps=1)
        wing(c,s,tag,(.062,.225,-.05),(.20,.235,-.07),(.40,.228,.02),.15,B,P,D,"8a6d4b",fingers=5)
        folded(c,s,tag,(.080,.205,-.055),(.045,.165,.165),.068,B,"8a6d4b",D)
    for k in range(3):
        c.tube([(0,.358,-.128+.012*k),(0,.385-.004*k,-.108+.018*k)],[.007,.001],"head",B,FEATHER,.3,sides=3,steps=1)
    tailfan(c,(0,.185,.13),0,.155,.026,9,96,"94744e",D,pitch=6)
    perch(c,(.045,.13,.01),(.048,.075,.04),(.048,.012,.015),(.048,0,-.035),[.034,.0095,.008],"8c7a60",P,.045)
    return c


# ------------------------------------------------------------------ many legs

def bugleg(c,pair,points,radii,colors,parent,joints=1.25,bristle=None,sides=5):
    c.limb(pair,points,parent)
    for s,tag in SIDES:
        q = [np.array(p,float)*[s,1,1] for p in points]
        for i,seg in enumerate("abc"):
            r0,r1 = radii[i],radii[i+1]
            mid = (q[i]+q[i+1])/2+[0,r0*.35,0]
            c.tube([q[i],mid,q[i+1]],[r0*.8,r0*joints,r1],f"leg{pair}{seg}{tag}",colors[i],SHELL,.35,sides=sides,steps=2 if i<2 else 1,tip=colors[i+1])
        if bristle:
            for t in (.3,.55,.8):
                at = q[0]*(1-t)+q[1]*t
                c.tube([at+[0,radii[0]*.5,0],at+[s*.03,.115,.03]],[.011,.001],f"leg{pair}a{tag}",bristle,HORN,.3,sides=3,steps=1)


def weaver():
    """The bristleback: a dark spider banded in ember orange, spines along
    its back and eyes that hold the light."""
    c = Clay("weaver",vox=.0155,tris=1150,soft=.07,skin=.045)
    D,E,O,Y = "2b1c2a","8b3a22","d9702b","e9a552"
    c.bone("root",(0,.52,-.06)); c.bone("tail1",(0,.54,.12),"root"); c.bone("head",(0,.50,-.30),"root"); c.bone("jaw_L",(-.055,.43,-.45),"head"); c.bone("jaw_R",(.055,.43,-.45),"head")
    c.ball((0,.52,-.10),(.21,.15,.25),"root",E,SHELL); c.ball((0,.52,-.33),(.145,.12,.15),"head",E,SHELL,k=.05)
    c.ball((0,.66,.42),(.31,.28,.39),"tail1",D,SHELL,k=.05,pitch=-12); c.cone((0,.54,.06),(0,.58,.22),.07,.10,"tail1",D,SHELL,k=.05); c.cone((0,.60,.76),(0,.56,.88),.08,.025,"tail1",D,SHELL,k=.05)
    def paint(p,n,k,t):
        x,y,z = p.T
        band = .5+.5*np.sin((z+.32*np.abs(x)-.05)*2*math.pi/.155)
        rear = ease(.10,.20,z)
        k = mix(k,hexed(O),rear*ease(.55,.75,band)*ease(-.15,.35,up(n)))
        k = mix(k,hexed(Y),rear*ease(.80,.95,band)*ease(.35,.7,up(n))*.85)
        k = mix(k,hexed(D),(1-rear)*ease(.045,.02,np.abs(np.abs(x)-.07))*ease(.3,.7,up(n))*.7)
        k = mix(k,hexed(D),ease(.0,-.6,up(n))*.7)
        return k*(.82+.36*noise(p,.05,4))[:,None]
    c.paint = paint; c.model(); c.body["fur"][:] = .45
    legs = [[(.13,.50,-.24),(.52,.86,-.55),(.80,.34,-.94),(.86,0,-1.02)],[(.17,.50,-.14),(.66,.90,-.26),(1.05,.34,-.44),(1.14,0,-.48)],
            [(.17,.50,-.02),(.66,.90,.12),(1.05,.34,.30),(1.14,0,.34)],[(.13,.50,.08),(.54,.88,.42),(.84,.34,.90),(.92,0,1.0)]]
    for i,q in enumerate(legs):
        bugleg(c,i,q,[.052,.037,.024,.007],[E,O,D,D],"root",bristle="3a2632")
    c.tufts(lambda p,n: ease(.15,.6,up(n))*ease(.14,.26,p[:,2]),(0,.3,1),.23,.020,46,color=D,tip="f0b060",lift=.72,seed=2,kind=HORN)
    c.tufts(lambda p,n: ease(.1,.7,up(n))*ease(.14,.05,p[:,2]),(0,.3,1),.10,.013,38,color=D,tip="b05a30",lift=.6,seed=3)
    for s,tag in SIDES:
        for x,y,z,r in [(.036,.555,-.462,.030),(.090,.560,-.430,.022),(.045,.605,-.425,.016),(.115,.595,-.375,.014)]:
            c.eye((s*x,y,z),r,"head","ff9a30","fff0a0",(s*x*4,.35,-.8))
        c.tube([(s*.055,.46,-.44),(s*.062,.40,-.50),(s*.030,.29,-.485)],[.042,.034,.003],"jaw"+tag,E,SHELL,.3,sides=5,steps=4,tip="140c10")
        c.tube([(s*.10,.47,-.40),(s*.17,.50,-.55),(s*.13,.36,-.64)],[.022,.020,.012],"jaw"+tag,D,SHELL,.3,sides=4,steps=3,tip=O)
    return c


def crab():
    c = Clay("crab",vox=.0115,tris=850,soft=.04,skin=.03)
    B,D,P,R = "8a7458","56473a","dcc9a6","a86a4c"
    c.bone("root",(0,.25,0)); c.bone("eyes",(0,.31,-.20),"root")
    c.ball((0,.27,.0),(.42,.125,.29),"root",B,SHELL); c.ball((0,.22,.0),(.36,.10,.25),"root",P,SHELL,k=.02)
    for s in (-1,1):
        c.ball((s*.17,.355,.02),(.12,.045,.13),"root",B,SHELL,k=.03); c.ball((s*.33,.29,-.09),(.085,.05,.09),"root",B,SHELL,k=.03)
    c.ball((0,.355,.10),(.11,.045,.12),"root",B,SHELL,k=.03)
    def paint(p,n,k,t):
        g = noise(p,.05,4)
        k = mix(k,hexed(D),ease(.52,.66,g)*ease(0,.5,up(n))*.75); k = mix(k,hexed("bfa780"),ease(.40,.28,g)*ease(.2,.7,up(n))*.7)
        k = mix(k,hexed(R),ease(.32,.42,np.abs(p[:,0]))*.5)
        return k*(.88+.24*noise(p,.02,6))[:,None]
    c.paint = paint; c.model(); c.body["fur"][:] = .7
    for i,(z,sp) in enumerate([(-.10,-.22),(-.01,-.05),(.08,.14),(.16,.32)]):
        bugleg(c,i,[(.31,.24,z),(.53,.34,z+sp*.55),(.66,.14,z+sp*.9),(.72,0,z+sp)],[.038,.027,.017,.004],[R,B,D,D],"root",sides=4)
    for s,tag in SIDES:
        for k in range(5):
            a = math.radians(-62+k*17)
            c.tube([(s*(.05+.36*math.cos(a)),.265,.27*math.sin(a)),(s*(.09+.40*math.cos(a)),.275,.31*math.sin(a)-.02)],[.026,.002],"root",R,SHELL,.2,sides=4,steps=1)
        c.bone("claw"+tag,(s*.31,.23,-.18),"root"); c.bone("fist"+tag,(s*.45,.24,-.36),"claw"+tag); c.bone("grip"+tag,(s*.34,.265,-.50),"fist"+tag)
        c.tube([(s*.30,.23,-.17),(s*.40,.26,-.26),(s*.45,.24,-.36)],[.042,.055,.048],"claw"+tag,R,SHELL,.5,sides=6,steps=3)
        g = 1.18 if s>0 else .95     # one claw always bigger
        c.tube([(s*.455,.24,-.34),(s*.42,.245,-.44),(s*.33,.235,-.54*g**.3),(s*.235,.225,-.60*g**.3)],[.05,.105*g,.075*g,.004],"fist"+tag,R,SHELL,.6,sides=7,steps=6,flat=.72,face=(0,1,0),tip="efe0c4",back=P)
        c.tube([(s*.36,.29,-.485),(s*.29,.315,-.575),(s*.215,.27,-.615)],[.044*g,.034*g,.003],"grip"+tag,R,SHELL,.5,sides=5,steps=3,tip="efe0c4")
        c.tube([(s*.075,.32,-.22),(s*.095,.405,-.265)],[.014,.013],"eyes",B,SHELL,.2,sides=4,steps=1)
        c.eye((s*.096,.418,-.272),.022,"eyes","0c0a0a",None,(s*.4,.4,-.8))
    return c


def ant(warrior=False):
    """Redjaw: clay red, jaws like tongs. The scout is slim and quick; the
    warrior carries a head as broad as its body."""
    c = Clay("warrior" if warrior else "scout",vox=.0145,tris=1050,soft=.045,skin=.035)
    B,D,L,J = ("8f3b22","45190f","c4683a","3a1610") if warrior else ("a24b2a","55221a","d08050","4a1d14")
    h = 1.34 if warrior else 1.
    t = 1.25 if warrior else 1.
    c.bone("root",(0,.44,0)); c.bone("tail1",(0,.44,.24),"root"); c.bone("tail2",(0,.46,.36),"tail1"); c.bone("neck",(0,.48,-.24),"root"); c.bone("head",(0,.50,-.33),"neck")
    c.ball((0,.49,-.12),(.125*t,.125*t,.17),"root",B,SHELL); c.ball((0,.45,.09),(.095*t,.095*t,.15),"root",B,SHELL); c.cone((0,.43,.20),(0,.45,.30),.042,.040,("root","tail1"),D,SHELL,k=.02); c.ball((0,.49,.29),(.05,.075,.04),"tail1",B,SHELL,k=.02)
    c.ball((0,.47,.58),(.205,.19,.29),"tail2",D,SHELL,k=.03,pitch=-8); c.cone((0,.44,.80),(0,.42,.90),.07,.012,"tail2",D,SHELL,k=.04)
    c.cone((0,.49,-.22),(0,.50,-.34),.06,.07,("root","neck"),D,SHELL,k=.02)
    c.ball((0,.52,-.46),(.155*h,.125*h**.7,.165*h),"head",B,SHELL,k=.03,pitch=-10)
    for s in (-1,1):
        c.ball((s*.085*h,.545,-.40),(.085*h,.085*h,.10*h),"head",B,SHELL,k=.04)
    if warrior:
        for s in (-1,1):
            c.cone((s*.06,.60,-.02),(s*.09,.74,.10),.035,.006,"root",D,SHELL,k=.02); c.cone((s*.06,.54,.14),(s*.08,.66,.26),.03,.006,"root",D,SHELL,k=.02)
    def paint(p,n,k,q):
        x,y,z = p.T
        ring = .5+.5*np.sin((z-.34)*2*math.pi/.135)
        k = mix(k,hexed(L),ease(.33,.40,z)*ease(.72,.92,ring)*ease(-.3,.3,up(n))*.8)
        k = mix(k,hexed(L),ease(.33,.25,z)*ease(.4,.95,up(n))*.4)
        k = mix(k,hexed(D),ease(-.2,-.8,up(n))*.6)
        return k*(.84+.32*noise(p,.04,4))[:,None]
    c.paint = paint; c.model(); c.body["fur"][:] = .4
    for i,q in enumerate([[(.09,.44,-.20),(.34,.66,-.40),(.50,.26,-.66),(.55,0,-.72)],[(.10,.43,-.04),(.43,.68,-.03),(.68,.26,.0),(.74,0,.0)],[(.09,.42,.08),(.38,.70,.28),(.60,.27,.62),(.66,0,.68)]]):
        q = [(p[0]*(1.1 if warrior else 1),p[1],p[2]) for p in q]
        bugleg(c,i,q,[.040*t,.029*t,.019*t,.006],[B,B,D,D],"root",bristle="5a2417" if warrior else None)
    for s,tag in SIDES:
        c.bone("jaw"+tag,(s*.085*h,.47,-.46-.12*h),"head"); c.bone("ant"+tag,(s*.055*h,.585,-.44-.11*h),"head")
        z = -.45-.12*h; l = 1.7 if warrior else 1.
        c.tube([(s*.085*h,.475,z),(s*(.10*h+.075*l),.465,z-.10*l),(s*(.05*h+.06*l),.455,z-.215*l),(s*.018,.45,z-.265*l)],[.040*l**.6,.042*l**.6,.028*l**.6,.002],"jaw"+tag,J,SHELL,.2,sides=5,steps=6,flat=.7,tip="140806")
        for k in range(3):
            f = .35+.22*k
            at = np.array([s*(.10*h+.075*l-.035*l*k),.46,z-(.10+.05*k)*l])
            c.tube([at,at+[-s*.05*l**.5,0,-.012]],[.014,.001],"jaw"+tag,"24100b",HORN,0,sides=3,steps=1)
        c.tube([(s*.055*h,.585,-.44-.11*h),(s*.16*h,.78,-.55-.11*h)],[.014,.012],"ant"+tag,D,SHELL,.2,sides=4,steps=1)
        c.tube([(s*.16*h,.78,-.55-.11*h),(s*.24*h,.76,-.70-.11*h),(s*.27*h,.66,-.84-.11*h)],[.012,.012,.008],"ant"+tag,B,SHELL,.2,sides=4,steps=3,tip=L)
        c.eye((s*.135*h,.575,-.50-.03*h),.027,"head","0f0908",None,(s,.35,-.45))
    if warrior:
        grow(c,1.12)
    return c


# ------------------------------------------------------------------ 0.77

def lynx():
    """A big short-faced cat: high behind, black tassels on its ears, a ruff
    down its cheeks and hardly any tail."""
    c = Clay("lynx",vox=.0112,tris=2000,soft=.06,skin=.04)
    B,D,P = "9a7650","2a211b","e2d5bd"
    c.bone("root",(0,.66,.32)); c.bone("spine",(0,.66,.05),"root"); c.bone("chest",(0,.62,-.22),"spine")
    c.bone("neck",(0,.68,-.34),"chest"); c.bone("head",(0,.80,-.49),"neck"); c.bone("jaw",(0,.755,-.55),"head"); c.bone("tail1",(0,.70,.48),"root")
    c.ball((0,.64,.30),(.125,.155,.19),"root",B); c.cone((0,.64,.26),(0,.61,-.18),.120,.130,("root","chest"),B,sx=.86)
    c.ball((0,.60,-.21),(.125,.165,.17),"chest",B); c.ball((0,.53,-.05),(.09,.09,.26),"spine",P)
    c.cone((0,.65,-.28),(0,.785,-.47),.110,.085,("chest","neck"),B,sx=.88)
    c.ball((0,.815,-.505),(.105,.092,.10),"head",B,k=.045); c.cone((0,.795,-.56),(0,.775,-.615),.055,.040,"head",P,k=.03,fur=.3)
    c.cone((0,.755,-.55),(0,.745,-.60),.036,.024,"jaw",P,k=.018,fur=.3); c.ball((0,.797,-.652),(.017,.013,.012),"head","6a3b34",SKIN,0,k=.006,tag="nose")
    for s in (-1,1):
        c.ball((s*.078,.765,-.49),(.045,.062,.055),"head",P,k=.04)
        c.ball((s*.024,.775,-.632),(.024,.019,.022),"head",P,k=.012,fur=.3)
    limbs(c,0,[(.080,.58,-.23),(.098,.36,-.15),(.092,.12,-.205),(.092,0,-.23)],[.088,.055,.038,.043],[B,B,B],"chest",paw=P,bulk=((0,0,0),(.055,.14,.10)))
    limbs(c,1,[(.080,.63,.31),(.105,.40,.18),(.092,.20,.40),(.092,0,.345)],[.118,.066,.036,.043],[B,B,B],"root",paw=P,bulk=((0,-.05,0),(.058,.17,.13)))
    def paint(p,n,k,t):
        k = mix(k,hexed("7b5a3c"),ease(.1,.9,up(n))*ease(.45,.6,p[:,1])*.6)
        k = mix(k,hexed(P),ease(-.1,-.75,up(n))*ease(.25,.45,p[:,1])*.9)
        m = noise(p*[1,1,.8],.052,3)
        k = mix(k,hexed(D),ease(.55,.64,m)*ease(-.45,.1,up(n))*ease(.12,.25,p[:,1])*ease(-.44,-.34,p[:,2])*.9)
        k = mix(k,hexed(D),ease(.62,.72,noise(p*[1,2,1],.03,9))*ease(.5,.3,p[:,1])*.6)
        x = np.abs(p[:,0])
        k = mix(k,hexed(D),ease(.012,.004,np.abs(x-.052-.4*(p[:,2]+.56)))*ease(-.55,-.50,p[:,2])*ease(.79,.83,p[:,1])*(p[:,2]<-.44)*.8)
        return k*(.86+.28*noise(p*[1,1,.5],.045,4))[:,None]
    c.paint = paint; c.model()
    def ears(s,tag,m):
        c.bone("ear"+tag,m((.062,.885,-.485)),"head")
        c.ear(m((.060,.870,-.485)),m((.098,.985,-.470)),.045,"ear"+tag,"4b3a2c","c9b196",m((.25,0,-1)))
        c.tube([m((.096,.972,-.470)),m((.106,1.02,-.462)),m((.110,1.065,-.448))],[.008,.007,.001],"ear"+tag,D,FUR,.6,sides=4,steps=2)
        # Cheeks: two long tufts, pale with a dark edge.
        c.tube([m((.092,.795,-.475)),m((.118,.725,-.462)),m((.112,.655,-.455))],[.032,.030,.002],"head",P,FUR,.9,sides=5,steps=3,tip=D,flat=.5)
    c.twin(ears)
    for s,tag in SIDES:
        c.eye((s*.052,.832,-.580),.0165,"head","0d0b08","d8c04a",(s*.5,.12,-.85))
    claws(c,0,(.092,0,-.23),.043,"c9bca2",.028)
    c.tube([(0,.70,.45),(0,.72,.53),(0,.69,.60)],[.040,.040,.012],"tail1",B,FUR,.8,sides=6,steps=3,tip=D)
    c.tufts(lambda p,n: ease(-.15,-.27,p[:,2])*ease(-.50,-.42,p[:,2])*ease(.55,.42,p[:,1]),(0,-1,.4),.07,.018,34,color=P,tip="b9a88c",lift=.3,seed=7)
    c.tufts(lambda p,n: ease(-.2,.1,p[:,2])*ease(.45,.55,p[:,1])*ease(-.6,.2,up(n)),(0,-.4,1),.05,.015,46,lift=.16,seed=8)
    return c


def gulon():
    """The old books' glutton: a small bear with a bush of a tail, a pale band
    down each side and a mask. Low, broad and in no hurry."""
    c = Clay("gulon",vox=.0118,tris=1450,soft=.075,skin=.045)
    B,D,P = "33231a","17100d","b98f58"
    c.bone("root",(0,.40,.30)); c.bone("spine",(0,.43,.05),"root"); c.bone("chest",(0,.40,-.21),"spine")
    c.bone("neck",(0,.42,-.33),"chest"); c.bone("head",(0,.45,-.48),"neck"); c.bone("jaw",(0,.405,-.535),"head")
    c.bone("tail1",(0,.42,.48),"root"); c.bone("tail2",(0,.37,.63),"tail1"); c.bone("tail3",(0,.30,.76),"tail2")
    c.ball((0,.40,.28),(.165,.175,.20),"root",B); c.cone((0,.41,.24),(0,.40,-.18),.170,.150,("root","chest"),B)
    c.ball((0,.385,-.20),(.150,.155,.17),"chest",B); c.ball((0,.50,.04),(.10,.09,.20),"spine",B,k=.10)
    c.cone((0,.40,-.27),(0,.455,-.46),.125,.095,("chest","neck"),B)
    c.ball((0,.470,-.500),(.100,.083,.105),"head",B,k=.05); c.cone((0,.452,-.565),(0,.430,-.655),.056,.036,"head",D,k=.03,fur=.4)
    c.cone((0,.410,-.55),(0,.400,-.635),.036,.022,"jaw",D,k=.018,fur=.4); c.ball((0,.447,-.692),(.022,.017,.015),"head","0c0908",SKIN,0,k=.006,tag="nose")
    limbs(c,0,[(.110,.36,-.21),(.140,.21,-.14),(.128,.065,-.20),(.128,0,-.215)],[.105,.070,.050,.052],[B,D,D],"chest",paw=D,fur=.7,bulk=((0,0,0),(.05,.12,.10)))
    limbs(c,1,[(.110,.37,.29),(.145,.21,.20),(.130,.08,.33),(.130,0,.30)],[.130,.080,.050,.052],[B,D,D],"root",paw=D,fur=.7,bulk=((0,-.03,0),(.05,.13,.12)))
    def paint(p,n,k,t):
        x,y,z = np.abs(p[:,0]),p[:,1],p[:,2]
        # The band runs from the shoulder along the flank and up over the rump.
        mid = .43+.09*ease(.10,.42,z)-.03*ease(-.05,-.25,z)
        band = ease(.055,.025,np.abs(y-mid))*ease(-.30,-.20,z)*ease(.05,.10,x)
        k = mix(k,hexed(P),np.clip(band,0,1)*.95)
        k = mix(k,hexed("d6b98a"),ease(.485,.510,y)*ease(-.565,-.545,z)*ease(-.45,-.48,z)*ease(.02,.05,x)*.9)
        k = mix(k,hexed(P),ease(.030,.012,np.abs(y-.36))*ease(-.30,-.34,z)*ease(-.46,-.42,z)*ease(.06,.02,x)*.8)
        return k*(.78+.44*noise(p*[1,1,.5],.05,4))[:,None]
    c.paint = paint; c.model()
    c.twin(lambda s,tag,m: (c.bone("ear"+tag,m((.070,.535,-.465)),"head"),c.ear(m((.068,.525,-.465)),m((.098,.582,-.455)),.036,"ear"+tag,D,"6b4c36",m((.2,0,-1)),round_=True)))
    for s,tag in SIDES:
        c.eye((s*.046,.486,-.590),.0125,"head","0f0a07","6e3c18",(s*.5,.15,-.8))
        c.tube([(s*.030,.425,-.640),(s*.031,.405,-.648),(s*.029,.388,-.644)],[.008,.007,.001],"head","efe6d0",HORN,0,sides=4,steps=2)
    claws(c,0,(.128,0,-.215),.052,"d9ccb0",.060); claws(c,1,(.130,0,.30),.052,"d9ccb0",.036)
    c.tube([(0,.43,.44),(0,.40,.56),(0,.33,.70),(0,.24,.82),(0,.18,.87)],[.045,.075,.095,.080,.004],["root","tail1","tail2","tail3"],B,FUR,1.,sides=7,steps=7,back=P,tip=D,face=(0,1,.6))
    c.tufts(lambda p,n: ease(.24,.36,p[:,1])*ease(.8,.2,up(n))*(p[:,2]>-.38),(0,-.7,1),.085,.022,120,lift=.18,seed=2)
    c.tufts(lambda p,n: ease(.10,0,np.abs(p[:,0]))*ease(.3,.8,up(n))*(p[:,2]>-.42)*(p[:,2]<.35),(0,.1,1),.07,.018,34,color=D,tip="5b4030",lift=.38,seed=3)
    return c


def newt():
    """A newt as long as a man is tall: black, wet and spotted like a warning."""
    c = Clay("newt",vox=.0112,tris=1400,soft=.055,skin=.035)
    B,D,Y = "24262a","121316","e3a52a"
    c.bone("root",(0,.165,.26)); c.bone("spine",(0,.175,.03),"root"); c.bone("chest",(0,.170,-.20),"spine")
    c.bone("neck",(0,.175,-.31),"chest"); c.bone("head",(0,.180,-.41),"neck"); c.bone("jaw",(0,.145,-.42),"head")
    c.bone("tail1",(0,.150,.42),"root"); c.bone("tail2",(0,.120,.66),"tail1"); c.bone("tail3",(0,.090,.90),"tail2")
    c.ball((0,.165,.22),(.115,.092,.20),"root",B,SKIN); c.cone((0,.170,.18),(0,.170,-.18),.108,.104,("root","chest"),B,SKIN); c.ball((0,.165,-.18),(.120,.092,.14),"chest",B,SKIN)
    c.cone((0,.170,-.24),(0,.180,-.38),.092,.088,("chest","neck"),B,SKIN)
    c.ball((0,.190,-.455),(.128,.062,.120),"head",B,SKIN,k=.04); c.ball((0,.180,-.54),(.092,.044,.070),"head",B,SKIN,k=.035); c.ball((0,.140,-.47),(.110,.032,.125),"jaw",Y,SKIN,k=.02)
    c.cone((0,.155,.32),(0,.120,.62),.088,.060,("tail1","tail2"),B,SKIN,k=.05,sx=.8); c.cone((0,.120,.62),(0,.085,.98),.060,.014,("tail2","tail3"),B,SKIN,k=.05,sx=.6)
    limbs(c,0,[(.095,.150,-.19),(.225,.155,-.135),(.250,.045,-.215),(.255,0,-.240)],[.050,.036,.028,.026],[B,B,B],"chest",kind=SKIN,paw=B)
    limbs(c,1,[(.095,.150,.25),(.235,.160,.190),(.260,.045,.285),(.265,0,.245)],[.060,.042,.030,.027],[B,B,B],"root",kind=SKIN,paw=B)
    def paint(p,n,k,t):
        x,y,z = np.abs(p[:,0]),p[:,1],p[:,2]
        # Two broken rows of spots down the back, and a bright belly.
        row = ease(.050,.022,np.abs(x-.058+.03*ease(.3,.9,z)))*ease(.1,.55,up(n))
        blot = ease(.46,.58,noise(np.stack([np.sign(p[:,0])*2.,0*y,z],-1)*[.2,1,1],.085,6))
        k = mix(k,hexed(Y),np.clip(row*blot,0,1)*.98)
        k = mix(k,hexed(Y),ease(.60,.70,noise(p,.055,11))*ease(.6,.1,np.abs(up(n)))*.75)
        k = mix(k,hexed("b9561c"),ease(-.35,-.8,up(n))*.85)
        return k*(.88+.24*noise(p,.04,8))[:,None]
    c.paint = paint; c.model(); c.body["fur"][:] = .45
    # A low crest, highest over the tail.
    for a,b,bones in [((-.10,.250),(.30,.262),["chest","spine","root"]),((.30,.255),(.92,.130),["root","tail1","tail2","tail3"])]:
        n = 5
        pts = [(0,a[1]+(b[1]-a[1])*i/n+.018*math.sin(math.pi*i/n),a[0]+(b[0]-a[0])*i/n) for i in range(n+1)]
        c.tube(pts,[.006,.030,.040,.036,.026,.002],bones,D,SKIN,.3,sides=4,steps=8,flat=.18,face=(1,0,0),tip=Y)
    for s,tag in SIDES:
        c.eye((s*.090,.232,-.485),.024,"head","0e0b06","f0c030",(s*.85,.45,-.4))
        for pair,at,reach in ((0,(.255,.010,-.240),.075),(1,(.265,.010,.245),.085)):
            for a in (-40,0,38):
                d = turned([0,0,-1],yaw=a-24*s)
                o = np.array([at[0]*s,at[1]+.008,at[2]])
                c.tube([o,o+d*reach*.6,o+d*reach],[.013,.010,.009],f"leg{pair}c{tag}",B,SKIN,.3,sides=4,steps=2,tip=Y)
    return c


def beetle():
    """A beetle the size of a calf with a horn like a plough: a long ridged
    shell close to the ground on six short legs."""
    c = Clay("beetle",vox=.0140,tris=1500,soft=.045,skin=.030)
    B,D,L,H = "34402b","14120e","8b9850","c9a868"
    c.bone("root",(0,.34,.04)); c.bone("tail1",(0,.38,.16),"root"); c.bone("tail2",(0,.36,.46),"tail1"); c.bone("neck",(0,.36,-.30),"root"); c.bone("head",(0,.33,-.50),"neck")
    c.ball((0,.36,.30),(.290,.225,.50),"tail1",B,SHELL,k=.02,pitch=-4); c.ball((0,.26,.18),(.23,.10,.46),"root",D,SHELL,k=.03)
    # The two halves of the shell part along the back, with a ridge on each.
    c.cone((0,.605,-.10),(0,.555,.62),.020,.016,"tail1",D,SHELL,k=.018,carve=True)
    for s in (-1,1):
        for x,h in ((.105,.565),(.200,.475)):
            c.cone((s*x,h,-.06),(s*x*.8,h-.075,.62),.020,.012,"tail1",L,SHELL,k=.022)
    c.ball((0,.37,-.26),(.275,.200,.20),"root",B,SHELL,k=.015,pitch=-8); c.ball((0,.53,-.28),(.07,.05,.12),"root",B,SHELL,k=.05)
    for s in (-1,1):
        c.cone((s*.17,.47,-.30),(s*.235,.56,-.44),.050,.010,"root",H,SHELL,k=.03)
    c.ball((0,.31,-.50),(.165,.115,.150),"head",D,SHELL,k=.02)
    def paint(p,n,k,t):
        x,y,z = np.abs(p[:,0]),p[:,1],p[:,2]
        k = mix(k,hexed(D),ease(-.045,-.055,z)*ease(-.085,-.070,z)*.9)
        k = mix(k,hexed(L),ease(.5,.98,up(n))*ease(-.44,-.36,z)*.30)
        k = mix(k,hexed(D),ease(.022,.008,x)*ease(-.05,.0,z)*ease(.1,.4,up(n))*.95)
        k = mix(k,hexed(H),ease(.25,.05,up(n))*ease(.07,.03,np.abs(y-.30))*ease(-.02,.06,z)*.55)
        k = mix(k,hexed(D),ease(-.1,-.7,up(n))*.7)
        return k*(.88+.24*noise(p,.07,4))[:,None]
    c.paint = paint; c.model(); c.body["fur"][:] = .12
    for i,q in enumerate([[(.19,.27,-.28),(.36,.33,-.44),(.42,.13,-.58),(.45,0,-.66)],[(.23,.26,.04),(.44,.33,.02),(.54,.13,.09),(.59,0,.11)],[(.21,.26,.32),(.41,.33,.48),(.50,.13,.70),(.54,0,.80)]]):
        bugleg(c,i,q,[.066,.054,.036,.014],[D,D,D,D],"root",bristle="5a4830")
    # The horn, long and forked at the end, sweeping up from between the eyes.
    c.tube([(0,.36,-.56),(0,.37,-.76),(0,.47,-.98),(0,.68,-1.12)],[.088,.068,.052,.038],"head",D,HORN,.1,sides=8,steps=7,tip=H)
    for s,tag in SIDES:
        c.tube([(0,.64,-1.095),(s*.075,.74,-1.150),(s*.160,.84,-1.130)],[.036,.028,.002],"head",H,HORN,.1,sides=5,steps=3,tip="efe0b8")
        c.bone("jaw"+tag,(s*.07,.27,-.60),"head"); c.bone("ant"+tag,(s*.12,.33,-.58),"head")
        c.tube([(s*.07,.27,-.60),(s*.120,.26,-.69),(s*.05,.25,-.75)],[.028,.024,.002],"jaw"+tag,D,SHELL,.1,sides=5,steps=3)
        c.tube([(s*.12,.33,-.58),(s*.23,.39,-.67),(s*.31,.37,-.75)],[.011,.010,.022],"ant"+tag,"5a4428",SHELL,.2,sides=4,steps=3)
        c.eye((s*.138,.355,-.565),.026,"head","0c0908",None,(s,.3,-.4))
    return c


# ------------------------------------------------------------------ list

ALL = {
    "rodent":rodent,"weaver":weaver,"hopper":hopper,"crab":crab,"stoat":stoat,"strider":strider,"hound":hound,"mossback":mossback,
    "boar":boar,"doe":deer,"stag":lambda: deer(True),"moose":moose,"bear":bear,"wolf":wolf,"fox":fox,"marmot":marmot,"seal":seal,
    "heron":heron,"piper":piper,"grouse":grouse,"toad":toad,"scout":ant,"warrior":lambda: ant(True),"gull":gull,
    "lynx":lynx,"gulon":gulon,"newt":newt,"beetle":beetle,"grafted":grafted,
}

# The Upper Lakes (lakes.py)
import lakes
ALL.update({"caribou":lakes.caribou,"caribou_bull":lambda: lakes.caribou(True),"loon":lakes.loon,"beaver":lakes.beaver,
    "otter":lakes.otter,"camp_jay":lakes.camp_jay})
# What the loggers tell of (tales.py). Last, because it borrows from what is above.
import tales
ALL.update(tales.ALL)
