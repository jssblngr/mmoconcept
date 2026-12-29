"""What the loggers tell of, and it's all true: the animals of the upper lakes that no
book has. One function each, as in species.py. Drawn as animals, never as jokes."""
import math

import numpy as np

from clay import Clay, FUR, LEG, FEATHER, SKIN, HORN, SIDES, ease, hexed, mix, noise, unit
from species import limbs, up

# How much higher its left feet stand than its right, half each way. beast.gd "slant" is
# the slope on which that puts it upright.
SLANT = .082


def slantback():
    """A goat as heavy as a bear, in a coat to its knees. The legs on its left are short,
    because that is where the hill is."""
    c = Clay("slantback",vox=.0185,tris=1250,soft=.12,skin=.06)
    B,D,P = "938467","3f342a","c9baa0"
    c.bone("root",(0,1.00,.42)); c.bone("spine",(0,1.03,.06),"root"); c.bone("chest",(0,1.04,-.32),"spine")
    c.bone("neck",(0,1.12,-.54),"chest"); c.bone("head",(0,1.30,-.80),"neck"); c.bone("jaw",(0,1.22,-.88),"head"); c.bone("tail1",(0,1.12,.76),"root")
    c.ball((0,.99,.40),(.28,.32,.34),"root",B); c.cone((0,1.00,.32),(0,1.01,-.28),.32,.34,("root","chest"),B,sx=.86)
    c.ball((0,1.02,-.32),(.27,.36,.30),"chest",B); c.ball((0,1.27,-.30),(.13,.13,.22),"chest",B,k=.14); c.ball((0,.80,.03),(.24,.18,.42),"spine",B)
    c.cone((0,1.12,-.46),(0,1.29,-.78),.25,.155,("chest","neck"),B,sx=.82)
    c.ball((0,1.33,-.82),(.115,.125,.15),"head",B,k=.07); c.cone((0,1.30,-.90),(0,1.13,-1.13),.095,.062,"head",P,k=.05,sx=.86,fur=.35)
    c.cone((0,1.21,-.88),(0,1.085,-1.08),.060,.040,"jaw",P,k=.03,fur=.35); c.ball((0,1.13,-1.175),(.046,.036,.024),"head","3a2c26",SKIN,0,k=.012,tag="nose")
    # Each leg by itself: left and right are not the same length.
    for pair,parent,pts,radii in ((0,"chest",[(.19,.94,-.33),(.205,.54,-.24),(.195,.19,-.32),(.195,0,-.34)],(.19,.105,.066,.064)),
            (1,"root",[(.18,.96,.42),(.215,.56,.29),(.195,.25,.50),(.195,0,.46)],(.22,.115,.066,.062))):
        for s,tag in SIDES:
            high = SLANT*-s
            q = []
            for i,p in enumerate(pts):
                q.append(np.array([p[0]*s,p[1]+high*(0,.55,.9,1)[i],p[2]]))
            last,names = parent,[]
            for seg,p in zip("abct",q):
                last = c.bone(f"leg{pair}{seg}{tag}",p,last); names.append(last)
            c.ball(q[0],(.11,.24,.20),parent,B,FUR,.7)
            for i in range(3):
                end = q[3]+[0,.03,0] if i==2 else q[i+1]
                c.cone(q[i],end,radii[i],radii[i+1],names[i],(B,B,D)[i],FUR if i<2 else LEG,.6,k=c.soft*(.8 if i==0 else .35),tag="leg")
            for t in (-1,1):
                w = radii[3]
                c.cone(q[3]+[t*w*.42,w*.95,-w*.1],q[3]+[t*w*.5,w*.35,-w*.75],w*.62,w*.5,names[2],"1b1512",HORN,.1,k=.004,tag="hoof")
    def paint(p,n,k,t):
        k = mix(k,hexed(P),ease(.2,.95,up(n))*ease(1.05,1.35,p[:,1])*.55)
        k = mix(k,hexed("6f6353"),ease(.95,.70,p[:,1])*ease(.45,.7,p[:,1])*.55)
        k = mix(k,hexed(D),ease(.05,0,np.abs(p[:,0]))*ease(.5,.9,up(n))*(p[:,2]>-.6)*.45)       # a dark line down its back
        k = mix(k,hexed(D),ease(-.92,-.99,p[:,2])*ease(.3,.8,up(n))*.35)
        return k*(.76+.46*noise(p*[1,.45,1],.07,5))[:,None]
    c.paint = paint; c.model()
    c.twin(lambda s,tag,m: (c.bone("ear"+tag,m((.11,1.36,-.78)),"head"),c.ear(m((.10,1.36,-.78)),m((.29,1.29,-.74)),.050,"ear"+tag,B,"8d7460",m((.1,-.2,-1)))))
    for s,tag in SIDES:
        c.eye((s*.096,1.355,-.925),.021,"head","120d08","b98a34",(s,.12,-.42))
        # Heavy horns: up, back and out, ridged by the years.
        c.tube([(s*.055,1.42,-.80),(s*.13,1.62,-.70),(s*.24,1.68,-.46),(s*.36,1.58,-.26),(s*.42,1.44,-.20)],[.062,.056,.046,.030,.002],"head","6d5c47",HORN,.35,sides=6,steps=9,tip="3a2f25")
    down = lambda p: np.stack([np.sign(p[:,0])*.12,-np.ones(len(p)),np.full(len(p),.18)],-1)
    # The coat: long locks all round, hanging, and longest along the belly.
    c.tufts(lambda p,n: ease(.72,.86,p[:,1])*ease(1.18,.96,p[:,1])*ease(.15,.6,np.abs(n[:,0])+.5*np.abs(n[:,2]))*(p[:,2]>-.62),down,.30,.036,190,tip="b7a888",lift=.10,seed=2,jitter=.16)
    c.tufts(lambda p,n: ease(.9,.7,p[:,1])*ease(-.1,-.7,up(n))*(p[:,1]>.55),(0,-1,.2),.24,.036,60,color="7d705d",tip="a4977f",lift=.4,seed=3,jitter=.16)
    c.tufts(lambda p,n: ease(.16,0,np.abs(p[:,0]))*ease(.3,.8,up(n))*(p[:,2]>-.7)*(p[:,2]<.6),(0,.1,1),.15,.032,46,tip="efe6d2",lift=.42,seed=4)
    c.tufts(lambda p,n: ease(.2,.7,np.abs(n[:,0]))*(p[:,1]>.34)*(p[:,1]<.72),(0,-1,.1),.15,.026,60,tip="8d806b",lift=.14,seed=5)
    c.tufts(lambda p,n: ease(0,-.7,up(n)-.3*n[:,2])*(p[:,2]<-.5)*(p[:,2]>-.78)*(p[:,1]>.95),(0,-1,.1),.26,.034,34,tip="efe6d2",lift=.25,seed=6)
    c.tube([(0,1.14,-.98),(0,.98,-1.02),(0,.80,-.99)],[.050,.036,.003],"jaw",P,FUR,.8,sides=5,steps=3,tip="efe6d2")
    c.tube([(0,1.14,.72),(0,1.17,.85),(0,1.05,.93)],[.06,.05,.005],"tail1",B,FUR,.8,sides=5,steps=3)
    return c


def candle_moth():
    """A moth as big as two hands, the grey-green and white of what grows on bark. Bones
    wing<1 fore, 2 hind>_L/R turn at the shoulder; there are no legs to speak of."""
    c = Clay("candle_moth",vox=.0045,tris=420,soft=.018,skin=.012,detail=3.)
    W,G,D = "c4c3ae","8f9a80","55584a"
    c.bone("root",(0,0,0)); c.bone("head",(0,.004,-.045),"root"); c.bone("tail1",(0,0,.03),"root")
    c.ball((0,.004,-.018),(.026,.024,.034),"root",W,FUR,.9); c.ball((0,.004,-.058),(.017,.016,.016),"head",W,FUR,.7)
    c.cone((0,0,.012),(0,-.004,.098),.022,.009,("root","tail1"),W,fur=.8)
    c.paint = lambda p,n,k,t: mix(k,hexed(D),.55*ease(.35,.8,np.sin(p[:,2]*190)*.5+.5)*ease(.01,.03,p[:,2]))
    c.model()
    def lichen(q,s,seed,edge):
        """Blots with a dark rim, as on the bark it sleeps on, and one pale eye to a wing."""
        v = q["v"]; n = noise(v*[1,0,1],.036,seed); m = noise(v*[1,0,1],.014,seed+3)
        k = mix(np.tile(hexed(W),(len(v),1)),hexed(G),ease(.42,.62,n)*.85)
        k = mix(k,hexed(D),ease(.10,.02,np.abs(n-.44))*.75)
        k = mix(k,hexed(D),ease(.62,.8,m)*.35)
        d = np.linalg.norm((v-np.array(edge)*[s,1,1])[:,[0,2]],axis=1)
        k = mix(k,hexed(D),ease(.030,.022,d)*ease(.010,.015,d)); k = mix(k,hexed("fffaf0"),ease(.013,.008,d))
        q["c"] = k
    for s,tag in SIDES:
        c.bone("wing1"+tag,(s*.016,.012,-.026),"root"); c.bone("wing2"+tag,(s*.016,.008,.002),"root")
        c.tube([(s*.014,.012,-.024),(s*.085,.014,-.044),(s*.160,.015,-.062),(s*.232,.013,-.052)],[.020,.056,.080,.074,.030],"wing1"+tag,W,FEATHER,.35,sides=8,steps=10,flat=.045,face=(0,1,0))
        lichen(c.pieces[-1],s,4,(.150,0,-.058))
        c.tube([(s*.012,.007,.006),(s*.070,.007,.036),(s*.128,.006,.070),(s*.160,.004,.096)],[.024,.056,.066,.050,.018],"wing2"+tag,W,FEATHER,.35,sides=8,steps=8,flat=.045,face=(0,1,0))
        lichen(c.pieces[-1],s,9,(.105,0,.058))
        c.bone("ant"+tag,(s*.008,.012,-.068),"head")
        c.tube([(s*.008,.012,-.068),(s*.030,.018,-.104),(s*.062,.020,-.122)],[.003,.013,.002],"ant"+tag,D,FEATHER,.6,sides=4,steps=4,flat=.2,face=(0,1,0))
        c.eye((s*.014,.007,-.066),.0055,"head","120d0a")
    c.tufts(lambda p,n: (p[:,2]<.004)*(p[:,2]>-.05)*ease(-.3,.3,n[:,1]),(0,.2,1),.026,.006,46,tip="fffdf4",lift=.5,seed=2)
    return c


ALL = {"slantback":slantback,"candle_moth":candle_moth}
