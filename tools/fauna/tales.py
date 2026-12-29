"""What the loggers tell of, and it's all true: the animals of the upper lakes that no
book has. One function each, as in species.py. Drawn as animals, never as jokes."""
import math

import numpy as np

from clay import Clay, FUR, LEG, FEATHER, SKIN, HORN, SIDES, ease, hexed, mix, noise, unit
from species import claws, limbs, up

# How much higher its left feet stand than its right, half each way. beast.gd "slant" is
# the slope on which that puts it upright.
SLANT = .082


def slantback():
    """A goat as heavy as a bear, in a coat to its knees. The legs on its left are short,
    because that is where the hill is."""
    c = Clay("slantback",vox=.0185,tris=1250,soft=.12,skin=.06)
    B,D,P = "5b4f43","2b2420","a89a82"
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
        k = mix(k,hexed(P),ease(-.35,.5,up(n))*ease(.75,1.10,p[:,1])*ease(-.22,.0,p[:,2])*.85)
        k = mix(k,hexed("3f362e"),ease(.95,.70,p[:,1])*ease(.45,.7,p[:,1])*.55)
        k = mix(k,hexed(D),ease(.05,0,np.abs(p[:,0]))*ease(.5,.9,up(n))*(p[:,2]>-.6)*.45)       # a dark line down its back
        k = mix(k,hexed(D),ease(-.92,-.99,p[:,2])*ease(.3,.8,up(n))*.35)
        return k*(.76+.46*noise(p*[1,.45,1],.07,5))[:,None]
    c.paint = paint; c.model()
    c.twin(lambda s,tag,m: (c.bone("ear"+tag,m((.11,1.36,-.78)),"head"),c.ear(m((.10,1.36,-.78)),m((.29,1.29,-.74)),.050,"ear"+tag,B,"8d7460",m((.1,-.2,-1)))))
    for s,tag in SIDES:
        c.eye((s*.096,1.355,-.925),.021,"head","120d08","b98a34",(s,.12,-.42))
        # Heavy horns: up, back and out, ridged by the years.
        c.tube([(s*.055,1.42,-.80),(s*.13,1.60,-.72),(s*.22,1.62,-.52),(s*.29,1.45,-.40),(s*.32,1.25,-.50),(s*.35,1.20,-.70),(s*.40,1.30,-.80)],[.072,.070,.064,.056,.044,.028,.002],"head","97815c",HORN,.45,sides=6,steps=13,tip="c9b48c")
    down = lambda p: np.stack([np.sign(p[:,0])*.12,-np.ones(len(p)),np.full(len(p),.18)],-1)
    # The coat: long locks all round, hanging, and longest along the belly.
    c.tufts(lambda p,n: ease(.72,.86,p[:,1])*ease(1.18,.96,p[:,1])*ease(.15,.6,np.abs(n[:,0])+.5*np.abs(n[:,2]))*(p[:,2]>-.62),down,.30,.036,190,tip=None,lift=.10,seed=2,jitter=.16)
    c.tufts(lambda p,n: ease(.9,.7,p[:,1])*ease(-.1,-.7,up(n))*(p[:,1]>.55),(0,-1,.2),.24,.036,60,color="3f362e",tip="5f5447",lift=.4,seed=3,jitter=.16)
    c.tufts(lambda p,n: ease(.16,0,np.abs(p[:,0]))*ease(.3,.8,up(n))*(p[:,2]>-.7)*(p[:,2]<.6),(0,.1,1),.15,.032,46,tip="4a4038",lift=.42,seed=4)
    c.tufts(lambda p,n: ease(.2,.7,np.abs(n[:,0]))*(p[:,1]>.34)*(p[:,1]<.72),(0,-1,.1),.15,.026,60,tip="4d443a",lift=.14,seed=5)
    c.tufts(lambda p,n: ease(0,-.7,up(n)-.3*n[:,2])*(p[:,2]<-.5)*(p[:,2]>-.78)*(p[:,1]>.95),(0,-1,.1),.26,.034,34,color="332b25",tip="5b4f43",lift=.25,seed=6)
    c.tube([(0,1.14,-.98),(0,.98,-1.02),(0,.80,-.99)],[.050,.036,.003],"jaw","332b25",FUR,.8,sides=5,steps=3,tip="5b4f43")
    c.tube([(0,1.14,.72),(0,1.17,.85),(0,1.05,.93)],[.06,.05,.005],"tail1",B,FUR,.8,sides=5,steps=3)
    return c


def candle_moth():
    """A moth as big as two hands, the grey-green and white of what grows on bark. Bones
    wing<1 fore, 2 hind>_L/R turn at the shoulder; there are no legs to speak of."""
    c = Clay("candle_moth",vox=.0045,tris=420,soft=.018,skin=.012,detail=3.)
    W,G,D = "d6cfb6","a59f88","625a4a"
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


def sorry():
    """A small thing in a skin two sizes too large for it, with warts and hardly any hair.
    Its eyes are good. Somebody should tell it."""
    c = Clay("sorry",vox=.0070,tris=1800,soft=.040,skin=.024,detail=2.2)
    B,D,P = "85766a","8a6058","b88f80"
    c.bone("root",(0,.215,.13)); c.bone("spine",(0,.235,.02),"root"); c.bone("chest",(0,.240,-.09),"spine")
    c.bone("neck",(0,.255,-.15),"chest"); c.bone("head",(0,.315,-.225),"neck"); c.bone("jaw",(0,.285,-.255),"head"); c.bone("tail1",(0,.22,.27),"root")
    def flesh(a,b,ra,rb,bone,col=B,**k):
        c.cone(a,b,ra,rb,bone,col,SKIN,.55,**k)
    c.ball((0,.205,.12),(.135,.135,.145),"root",B,SKIN,.55); flesh((0,.215,.09),(0,.225,-.09),.130,.112,("root","chest"))
    # The slack of it: a belly that nearly touches, rolls at the rump, bags at the neck.
    c.ball((0,.118,.03),(.122,.076,.158),"spine",P,SKIN,.5,k=.03)
    for z,y,r in ((.245,.190,.118),(.195,.205,.142),(.140,.215,.156)):
        c.ball((0,y,z),(r,r*.98,.030),"root",B,SKIN,.6,k=.007,pitch=-22)
    for z,y,r,o in ((.075,.215,.152,"root"),(.012,.212,.147,"spine"),(-.050,.215,.139,"spine")):
        c.ball((0,y,z),(r,r*.96,.030),o,B,SKIN,.6,k=.007,pitch=12)
    for z,y,r,o in ((-.112,.226,.133,"chest"),(-.152,.236,.128,"neck"),(-.190,.250,.114,"neck")):
        c.ball((0,y,z),(r,r*1.02,.026),o,B,SKIN,.6,k=.006,pitch=30)
    flesh((0,.265,-.14),(0,.305,-.22),.085,.078,("chest","neck"))
    c.ball((0,.330,-.245),(.083,.074,.080),"head",B,SKIN,.5,k=.03); flesh((0,.306,-.285),(0,.279,-.372),.052,.040,"head","a88a7c",k=.022,sx=1.10)
    flesh((0,.272,-.262),(0,.250,-.348),.043,.028,"jaw",P,k=.012); c.ball((0,.300,-.412),(.031,.024,.018),"head","1f1717",SKIN,.1,k=.008,tag="nose")
    for s in (-1,1):
        c.ball((s*.055,.262,-.285),(.026,.044,.036),"head",P,SKIN,.55,k=.010,roll=s*8)     # jowls
        c.ball((s*.045,.362,-.292),(.030,.012,.022),"head",B,SKIN,.5,k=.008,roll=s*20,pitch=-12)   # a worried brow
    for pair,parent,pts,radii in ((0,"chest",[(.080,.190,-.10),(.098,.115,-.075),(.094,.040,-.10),(.094,0,-.112)],(.060,.044,.034,.036)),
            (1,"root",[(.085,.190,.14),(.112,.120,.095),(.100,.045,.165),(.100,0,.150)],(.078,.054,.036,.038))):
        c.limb(pair,pts,parent)
        for s,tag in SIDES:
            q = [np.array([p[0]*s,p[1],p[2]]) for p in pts]; names = [f"leg{pair}{seg}{tag}" for seg in "abc"]
            for i in range(3):
                end = q[i+1] if i<2 else q[3]+[0,.026,0]
                c.cone(q[i],end,radii[i],radii[i+1],names[i],(B,B,D)[i],SKIN,.55,k=.022,tag="leg")
            c.ball(q[2]+[0,.018,.004],(.041,.014,.040),names[1],B,SKIN,.6,k=.007)              # a stocking come down
            c.ball(q[3]+[0,.021,-.018],(.040,.022,.050),names[2],D,SKIN,.4,k=.012)
            for t in (-1,0,1):
                c.ball(q[3]+[t*.024,.015,-.062+.008*abs(t)],(.013,.013,.017),names[2],D,SKIN,.3,k=.005)
    rng = np.random.default_rng(12)
    spots = []
    def paint(p,n,k,t):
        k = mix(k,hexed(D),ease(.45,.72,noise(p,.060,6))*.50)
        k = mix(k,hexed(P),ease(-.1,-.8,up(n))*.45)
        k = mix(k,hexed("ece4d8"),ease(.030,.014,np.abs(p[:,0]))*ease(.315,.345,p[:,1])*ease(-.21,-.26,p[:,2])*(1-t.get("nose",0))*.9)      # a white blaze
        return k*(.80+.36*noise(p,.022,3))[:,None]
    c.paint = paint; c.model()
    b = c.body
    # Warts, each on the skin where it grows, and some with a hair.
    ok = np.where((up(b["n"])>-.15)&(b["v"][:,1]>.13)&(b["v"][:,2]>-.335))[0]
    for i in rng.permutation(ok):
        if len(spots)>=30: break
        v = b["v"][i]
        if all(np.linalg.norm(v-q)>.036 for q in spots) and (abs(v[0])>.02 or v[2]>-.2):
            spots.append(v); r = rng.uniform(.0065,.0135); n = b["n"][i]
            bone = c.bones[int(np.argmax(b["w"][i]))]
            c.tube([v-n*r*.5,v+n*r*.30,v+n*r*.62],[r*1.2,r*1.0,r*.55],bone,"9a7266",SKIN,.5,sides=6,steps=2,tip="c08d80"); c.pieces[-1]["w"][:] = b["w"][i]
            if rng.random()<.22:
                d = unit(n+rng.normal(0,.3,3))
                c.tube([v+n*r*.4,v+d*.026+[0,-.006,0]],[.0013,.0003],bone,"3a322a",FUR,.3,sides=3,steps=1); c.pieces[-1]["w"][:] = b["w"][i]
    for s,tag in SIDES:
        c.bone("ear"+tag,(s*.066,.362,-.215),"head")
        c.ear((s*.062,.362,-.215),(s*.112,.185,-.245),.052,"ear"+tag,"76605a","a9786e",(-s*.95,-.1,-.3),kind=SKIN,round_=True,cup=.25)
        c.eye((s*.043,.338,-.303),.0225,"head","1a120e","6b4a2c",(s*.45,.25,-.85))
    c.bone("tail2",(.02,.10,.36),"tail1")
    c.tube([(0,.225,.250),(.004,.165,.315),(.03,.075,.385),(.10,.032,.455),(.20,.026,.455)],[.030,.025,.020,.014,.004],["tail1","tail2"],"857068",SKIN,.5,sides=6,steps=8)
    c.tufts(lambda p,n: ease(.03,0,np.abs(p[:,0]))*ease(.5,.9,up(n))*(p[:,2]<-.18)*(p[:,1]>.37),(0,.3,.6),.050,.004,11,color="cfc6ba",tip="f0eae0",lift=.7,seed=3,jitter=.4)
    return c


def cloth(c,bone,top,quads,color,trim=None,face=(0,0,1)):
    """Something hung by its top edge: flat quads (x0,x1,y0,y1 below the top, in metres),
    with a front and a back and a little belly in it. trim colours the hems."""
    z = unit(np.asarray(face,float)); x = unit(np.cross([0,1,0],z)); o = np.asarray(top,float)
    v,n,f,k = [],[],[],[]
    for x0,x1,y0,y1 in quads:
        for side in (1,-1):
            b = len(v)
            for i in range(4):
                for j in range(3):
                    a,d = x0+(x1-x0)*j/2,y0+(y1-y0)*i/3
                    v.append(o+x*a-[0,d,0]+z*(.03*math.sin(a*19+d*7)+.05*d+.004*side)); n.append(unit(z*side+x*.35*math.cos(a*19)*side))
                    k.append(hexed(trim) if trim and i==3 else hexed(color)*(.92+.16*(j==1)))
            for i in range(3):
                for j in range(2):
                    q = b+i*3+j
                    t = [(q,q+3,q+1),(q+1,q+3,q+4)]
                    f += t if side>0 else [(p[0],p[2],p[1]) for p in t]
    f,v = np.array(f),np.array(v)
    w = np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
    flip = np.einsum("ij,ij->i",w,np.array(n)[f].mean(1))<0
    f[flip] = f[flip][:,::-1]
    c.piece(v,n,f,np.array(k),FEATHER,.05,c.weigh(bone,len(v)))


SHIRT = [(-.17,.17,0,.46),(-.33,-.17,.02,.34),(.17,.33,.02,.34)]
UNDERSUIT = [(-.17,.17,0,.40),(-.32,-.17,.02,.36),(.17,.32,.02,.36),(-.17,-.02,.40,.86),(.02,.17,.40,.86)]
TOWEL = [(-.13,.13,0,.50)]
SOCK = [(-.045,.045,0,.26),(-.045,.12,.22,.31)]


def bailiff():
    """The front of a bear and the back of a moose, a rack as wide as a cart, and on it
    what has gone missing from people's lines."""
    c = Clay("bailiff",vox=.0235,tris=1380,soft=.15,skin=.08)
    B,D,T,M,P = "33241a","1d1510","8a6a4a","6b5442","a08a72"
    c.bone("root",(0,1.46,.66)); c.bone("spine",(0,1.42,.14),"root"); c.bone("chest",(0,1.34,-.38),"spine")
    c.bone("neck",(0,1.40,-.68),"chest"); c.bone("head",(0,1.50,-1.00),"neck"); c.bone("jaw",(0,1.40,-1.09),"head"); c.bone("tail1",(0,1.56,.96),"root")
    # Behind: narrow, high and long in the leg.
    c.ball((0,1.42,.62),(.27,.34,.40),"root",M); c.cone((0,1.42,.52),(0,1.34,-.10),.29,.37,("root","spine"),M,sx=.84)
    # Before: all shoulder.
    c.cone((0,1.32,.02),(0,1.28,-.36),.36,.42,("spine","chest"),B,sx=.90); c.ball((0,1.27,-.42),(.38,.44,.36),"chest",B)
    c.ball((0,1.62,-.38),(.21,.19,.30),"chest",B,k=.16); c.ball((0,1.06,-.06),(.28,.22,.44),"spine",D)
    c.cone((0,1.40,-.60),(0,1.51,-.97),.31,.225,("chest","neck"),B,sx=.9)
    c.ball((0,1.55,-1.04),(.205,.195,.21),"head",B,k=.09); c.cone((0,1.51,-1.15),(0,1.46,-1.38),.115,.075,"head",T,k=.05,fur=.4); c.cone((0,1.435,-1.13),(0,1.395,-1.32),.072,.048,"jaw",T,k=.03,fur=.4)
    c.ball((0,1.49,-1.44),(.044,.034,.027),"head","0f0b0a",SKIN,0,k=.012,tag="nose")
    limbs(c,0,[(.27,1.20,-.42),(.30,.68,-.30),(.28,.18,-.40),(.28,0,-.43)],[.25,.155,.108,.112],[B,B,D],"chest",paw=D,fur=.7,bulk=((0,0,0),(.14,.30,.25)))
    limbs(c,1,[(.17,1.42,.66),(.20,1.00,.50),(.175,.64,.82),(.175,0,.74)],[.23,.105,.055,.048],[M,D,P],"root",hoof="17110e",bulk=((0,-.05,0),(.13,.33,.26)))
    def paint(p,n,k,t):
        k = mix(k,hexed("5d4330"),ease(.1,.9,up(n))*ease(1.3,1.65,p[:,1])*ease(.25,-.1,p[:,2])*.6)
        k = mix(k,hexed("86705a"),ease(.2,.9,up(n))*ease(.15,.5,p[:,2])*.5)
        k = mix(k,hexed(P),ease(.80,.62,p[:,1])*ease(.3,.45,p[:,2])*(p[:,1]>.12)*.7)
        k = mix(k,hexed(T),ease(-1.22,-1.30,p[:,2])*.5*(1-t.get("nose",0)))
        return k*(.76+.46*noise(p*[1,1,.5],.09,2))[:,None]
    c.paint = paint; c.model()
    c.twin(lambda s,tag,m: (c.bone("ear"+tag,m((.150,1.70,-.96)),"head"),c.ear(m((.145,1.67,-.96)),m((.215,1.82,-.94)),.075,"ear"+tag,B,"5c4331",m((.15,0,-1)),round_=True)))
    lift = np.array([0,-.30,-.02])
    for s,tag in SIDES:
        c.eye((s*.088,1.575,-1.215),.021,"head","140c08","6a3a18",(s*.5,.12,-.8))
        g = lambda p,s=s: ((p[0]*1.08+.02)*s,p[1]+lift[1],p[2]+lift[2])
        c.tube([g((.05,2.02,-.99)),g((.24,2.07,-.99))],[.044,.040],"head","7b6248",HORN,.3,sides=6,steps=2)
        c.tube([g((.22,2.07,-.99)),g((.44,2.13,-.95)),g((.68,2.28,-.87)),g((.86,2.50,-.75))],[.040,.135,.19,.055],"head","96794f",HORN,.35,sides=8,steps=5,flat=.16,face=(-.35*s,1,.05),cup=-.1,back="7b6248")
        for a,b in [((.38,2.11,-1.05),(.45,2.31,-1.26)),((.54,2.20,-1.05),(.68,2.42,-1.24)),((.70,2.32,-1.0),(.89,2.57,-1.10)),((.84,2.46,-.86),(1.05,2.70,-.88)),((.79,2.45,-.68),(.97,2.67,-.56))]:
            m = (np.array(a)+b)/2+[.02,-.03,0]
            c.tube([g(a),g(m),g(b)],[.037,.028,.001],"head","a88b64",HORN,.2,sides=4,steps=2,tip="e2d5bb")
    claws(c,0,(.28,0,-.43),.112,"b5a486",.10)
    c.tufts(lambda p,n: ease(.5,.75,p[:,1])*ease(.9,.4,up(n))*ease(.2,-.05,p[:,2])*(p[:,2]>-.95),(0,-.7,1),.17,.040,150,tip=None,lift=.16,seed=2)
    c.tufts(lambda p,n: ease(.24,0,np.abs(p[:,0]))*ease(.3,.8,up(n))*(p[:,2]>-.9)*(p[:,2]<.1),(0,.05,1),.15,.038,44,tip="6d4f36",lift=.38,seed=3)
    c.tube([(0,1.58,1.00),(0,1.50,1.07),(0,1.40,1.08)],[.05,.04,.005],"tail1",M,FUR,.7,sides=5,steps=2)
    # Other people's washing. The undersuit is the one that comes off (beast.gd washing).
    for name,at,quads,col,trim,face in (("wash1",(-.66,1.88,-1.00),UNDERSUIT,"b3231a","7f1610",(.15,0,-1)),("wash2",(.60,1.87,-1.03),SHIRT,"e6dcc4","cbbd9c",(-.2,0,-1)),
            ("wash3",(-.93,2.13,-.80),SOCK,"5c6a78","d8cdb6",(.5,0,-1)),("wash4",(.93,2.12,-.78),TOWEL,"7d93a6","e6dcc4",(-.5,0,-1))):
        c.bone(name,at,"head"); cloth(c,name,at,quads,col,trim,face)
    return c


ALL = {"slantback":slantback,"candle_moth":candle_moth,"sorry":sorry,"bailiff":bailiff}
