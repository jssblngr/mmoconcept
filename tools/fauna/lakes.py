"""The animals of the Upper Lakes: caribou, loon, beaver, otter and camp jay
(docs/upper-lakes.md). Same clay and helpers as species.py, which lists them."""
import math

import numpy as np
from clay import Clay, ease, mix, hexed, noise, turned, FUR, LEG, FEATHER, SKIN, SHELL, HORN, SIDES
from clay import unit as up_
from species import up, limbs, antler, wing, folded, perch, tailfan


# ------------------------------------------------------------------ caribou

def caribou(bull=False):
    """Heavier and lower than a deer, with a pale neck hung with hair, a square
    muzzle and dark legs in white socks. Cows carry antlers too, small ones."""
    c = Clay("caribou_bull" if bull else "caribou",vox=.0145,tris=1500 if bull else 1350,soft=.085,skin=.05)
    B,D,P,W = ("55412f","33261d","e6dccb","f4eee2") if bull else ("77604a","41332a","d3c6b2","efe8da")
    c.bone("root",(0,.96,.44)); c.bone("spine",(0,.98,.06),"root"); c.bone("chest",(0,.96,-.32),"spine")
    c.bone("neck",(0,1.00,-.48),"chest"); c.bone("neck2",(0,1.12,-.68),"neck"); c.bone("head",(0,1.26,-.86),"neck2"); c.bone("jaw",(0,1.20,-.92),"head")
    c.bone("tail1",(0,1.05,.68),"root")
    c.ball((0,.94,.42),(.185,.215,.28),"root",B); c.cone((0,.93,.34),(0,.91,-.28),.205,.225,("root","chest"),B,sx=.84)
    c.ball((0,.91,-.30),(.175,.27,.25),"chest",B); c.ball((0,1.10,-.26),(.10,.10,.22),"chest",B,k=.10); c.ball((0,.80,.0),(.155,.15,.36),"spine",B)
    thick = 1.25 if bull else 1.
    c.cone((0,.98,-.40),(0,1.11,-.68),.165*thick,.120*thick,("chest","neck"),P,sx=.78); c.cone((0,1.11,-.68),(0,1.26,-.86),.120*thick,.088,("neck2","head"),P,sx=.82)
    c.ball((0,1.285,-.90),(.080,.086,.115),"head",B,k=.05); c.cone((0,1.26,-.96),(0,1.145,-1.17),.072,.056,"head",B,k=.04,sx=.88,fur=.35)
    c.cone((0,1.205,-.95),(0,1.112,-1.13),.044,.034,"jaw",P,k=.02,fur=.3); c.ball((0,1.150,-1.205),(.043,.040,.026),"head","2a211c",SKIN,0,k=.012,tag="nose")
    limbs(c,0,[(.11,.90,-.33),(.12,.62,-.25),(.11,.33,-.30),(.11,0,-.315)],[.125,.064,.036,.034],[B,D,D],"chest",hoof="17110e",bulk=((0,-.02,0),(.085,.20,.15)))
    limbs(c,1,[(.11,.93,.44),(.13,.65,.32),(.11,.41,.56),(.11,0,.505)],[.155,.078,.036,.034],[B,D,D],"root",hoof="17110e",bulk=((0,-.05,0),(.085,.22,.19)))
    def paint(p,n,k,t):
        x,y,z = p.T
        body = ease(.55,.72,y)
        k = mix(k,hexed(W),ease(.50,.66,z)*ease(-.05,.45,n[:,2])*ease(.70,.82,y))                  # rump
        k = mix(k,hexed(P),ease(-.1,-.75,up(n))*body*ease(.05,.25,z)*.8)                           # belly, behind
        k = mix(k,hexed(P),ease(-.24,-.44,z)*ease(.86,.98,y)*ease(-.86,-.80,z)*.9)                 # neck, onto the shoulder
        k = mix(k,hexed(P),ease(.055,.0,np.abs(y-.84-.05*np.sin(z*5)))*ease(.5,.8,np.abs(n[:,0]))*ease(-.30,-.18,z)*ease(.42,.30,z)*.65)  # a pale line along the side
        k = mix(k,hexed(D),ease(.88,.74,y)*ease(-.2,-.6,up(n))*ease(.1,-.1,z)*body*.6)
        k = mix(k,hexed(W),ease(.15,.10,y)*ease(.055,.075,y)*.9)                                   # socks
        k = mix(k,hexed(W),ease(-1.12,-1.15,z)*ease(-1.195,-1.175,z)*.75)                          # muzzle
        k = mix(k,hexed(D),ease(-.94,-1.0,z)*ease(-1.13,-1.08,z)*ease(0,.5,up(n))*.55)
        return k*(.88+.26*noise(p,.075,2))[:,None]
    c.paint = paint; c.model()
    c.twin(lambda s,tag,m: (c.bone("ear"+tag,m((.066,1.325,-.845)),"head"),c.ear(m((.062,1.32,-.845)),m((.185,1.365,-.79)),.044,"ear"+tag,B,"cbb8a4",m((.35,.1,-1)))))
    # Antlers go back, out and then forward again, in one long bow.
    H,T = ("8c6a48","e8dac0") if bull else ("9b7d5c","e2d3b8")
    for s,tag in SIDES:
        c.eye((s*.068,1.300,-.965),.0185,"head","120b08",None,(s,.12,-.5))
        g = lambda p,s=s: (p[0]*s,p[1],p[2])
        if bull:
            antler(c,s,(.040,1.36,-.88),[(.13,1.52,-.70),(.30,1.76,-.56),(.43,2.02,-.60),(.40,2.25,-.82)],
                   [((.10,1.47,-.76),(.17,1.50,-1.02),.022),((.28,1.73,-.57),(.38,1.76,-.38),.017),((.42,1.98,-.59),(.50,2.14,-.44),.019),((.43,2.10,-.66),(.30,2.30,-.62),.018),((.42,2.20,-.76),(.52,2.38,-.80),.017)],.032,H,T)
            c.tube([g((.42,2.06,-.61)),g((.42,2.22,-.74)),g((.36,2.36,-.94))],[.03,.062,.008],"head",H,HORN,.2,sides=5,steps=3,flat=.35,face=(s,.1,.2),tip=T)
        else:
            antler(c,s,(.034,1.36,-.88),[(.09,1.48,-.76),(.18,1.62,-.70),(.23,1.76,-.76)],
                   [((.075,1.45,-.79),(.11,1.49,-.93),.013),((.19,1.64,-.70),(.25,1.72,-.60),.011)],.019,H,T)
    if bull:
        # The shovel over the brow, on one side only.
        c.tube([(.05,1.40,-.90),(.045,1.43,-1.05),(.02,1.40,-1.16)],[.022,.055,.03],"head",H,HORN,.2,sides=5,steps=3,flat=.25,face=(1,0,0),tip=T)
    c.tube([(0,1.06,.62),(0,1.05,.71),(0,.94,.75)],[.045,.05,.006],"tail1",B,FUR,.8,sides=6,steps=3,flat=.5,face=(0,.6,1),back=W)
    c.tufts(lambda p,n: ease(-.44,-.54,p[:,2])*ease(-.86,-.76,p[:,2])*ease(.35,-.3,n[:,1])*(p[:,1]>.8),(0,-1,.05),.20 if bull else .13,.026,58 if bull else 34,tip=W,lift=.16,seed=6)
    return c


# ------------------------------------------------------------------ on the water

def loon():
    """Black and white and very neat: a collar of stripes, a chequered back, a
    red eye and a bill like a dagger. It lies low; the water comes to 0.12."""
    c = Clay("loon",vox=.0092,tris=900,soft=.04,skin=.02,detail=2.4)
    K,W = "15191c","f3f1ea"
    c.bone("root",(0,.13,.06)); c.bone("neck",(0,.20,-.20),"root"); c.bone("neck2",(0,.30,-.255),"neck"); c.bone("head",(0,.395,-.265),"neck2"); c.bone("jaw",(0,.385,-.315),"head")
    c.ball((0,.140,.03),(.150,.105,.300),"root",K,FEATHER); c.ball((0,.125,-.14),(.115,.100,.150),"root",W,FEATHER); c.cone((0,.13,.22),(0,.145,.36),.085,.030,"root",K,FEATHER)
    c.cone((0,.17,-.20),(0,.29,-.255),.080,.052,("root","neck"),K,FEATHER); c.cone((0,.29,-.255),(0,.385,-.265),.052,.048,("neck2","head"),K,FEATHER)
    c.ball((0,.405,-.280),(.051,.049,.070),"head",K,FEATHER,k=.02)
    def paint(p,n,k,t):
        x,y,z = p.T
        back = ease(.15,.40,up(n))*ease(.155,.170,y)*ease(-.17,-.13,z)*ease(.32,.29,z)
        k = mix(k,hexed(K),back*.95)
        k = mix(k,hexed(W),ease(.150,.115,y)*ease(-.30,-.24,-np.abs(z-.0)*0+z)*.9)
        breast = ease(-.13,-.19,z)*ease(.205,.185,y)
        k = mix(k,hexed(W),breast)
        k = mix(k,hexed(K),ease(.20,.215,y)*ease(-.05,-.12,z))
        green = ease(.33,.40,y)*ease(-.1,.7,up(n))
        return mix(k,hexed("1f3a34"),green*.55)
    c.paint = paint; c.model()
    # White squares in rows down the back, and stripes round the neck: too small to paint
    # on so few corners, so each is laid on by itself.
    def patch(at,n,side,wide,long,bone):
        n = up_(n); e = up_(np.cross(side,n)); w = up_(np.cross(n,e))
        v = [at-w*wide-e*long,at+w*wide-e*long,at+w*wide+e*long,at-w*wide+e*long]
        f = np.array([(0,1,2),(0,2,3)])
        if np.dot(np.cross(v[1]-v[0],v[2]-v[0]),n)<0:
            f = f[:,::-1]
        c.piece(v,[n]*4,f,np.tile(hexed(W),(4,1)),FEATHER,.2,c.weigh(bone,4))
    for i in range(10):
        z = -.105+i*.040
        for x in ([-.105,-.063,-.021,.021,.063,.105] if i%2 else [-.084,-.042,0,.042,.084]):
            if abs(x)>.115-max(0,z-.12)*.35:
                continue
            q = np.array([[x,y,z] for y in np.linspace(.30,.12,90)])
            y = q[np.argmax(c.field(q)<0)][1]
            size = .0085+.0045*max(0,1-abs(z-.06)/.2)
            patch(np.array([x,y+.004+.030*float(ease(.050,.075,abs(x))),z]),(x*3,1,0),(1,0,0),size,size,"root")
    for a in np.linspace(-1.9,1.9,11):
        d = np.array([math.sin(a),0,-math.cos(a)])
        q = np.array([np.array([0,.272,-.247])+d*r for r in np.linspace(0,.12,90)])
        patch(q[np.argmax(c.field(q)>0)]+d*.003,d,np.cross(d,[0,1,0]),.0055,.022,"neck")
    c.tube([(0,.405,-.335),(0,.400,-.400),(0,.388,-.475)],[.021,.015,.002],"head","20242a",HORN,0,sides=5,steps=3); c.tube([(0,.390,-.330),(0,.384,-.445)],[.013,.002],"jaw","2b3036",HORN,0,sides=4,steps=1)
    for s,tag in SIDES:
        c.eye((s*.043,.418,-.312),.0115,"head","180604","b3231a",(s,.12,-.35))
        wing(c,s,tag,(.075,.205,-.08),(.32,.215,-.13),(.70,.205,.00),.150,K,W,"0f1113","2a2f34")
        folded(c,s,tag,(.115,.175,-.08),(.045,.165,.30),.066,"262c30",W,"0f1113")
    tailfan(c,(0,.145,.33),0,.09,.028,5,40,K,"2a2f34",pitch=-2)
    perch(c,(.055,.125,.16),(.070,.070,.23),(.070,.012,.20),(.070,0,.14),[.028,.010,.009],"3a4148",K,.055,web="3a4148")
    return c


def beaver():
    """A round back, small round ears, orange teeth, and the tail."""
    c = Clay("beaver",vox=.0125,tris=1250,soft=.075,skin=.045,detail=1.5)
    B,D,P,T = "5e3e28","35241a","86613f","3a332e"
    c.bone("root",(0,.215,.26)); c.bone("spine",(0,.235,.06),"root"); c.bone("chest",(0,.215,-.14),"spine")
    c.bone("neck",(0,.225,-.24),"chest"); c.bone("head",(0,.255,-.34),"neck"); c.bone("jaw",(0,.215,-.39),"head")
    c.bone("tail1",(0,.15,.46),"root"); c.bone("tail2",(0,.115,.62),"tail1"); c.bone("tail3",(0,.09,.78),"tail2")
    c.ball((0,.225,.24),(.175,.180,.235),"root",B); c.cone((0,.225,.18),(0,.205,-.12),.175,.140,("root","chest"),B); c.ball((0,.20,-.14),(.125,.135,.15),"chest",B)
    c.cone((0,.21,-.20),(0,.245,-.33),.120,.092,("chest","neck"),B); c.ball((0,.262,-.365),(.092,.085,.115),"head",B,k=.04)
    c.ball((0,.240,-.455),(.060,.052,.052),"head",P,k=.035); c.ball((0,.205,-.420),(.044,.030,.050),"jaw",P,k=.018); c.ball((0,.268,-.503),(.021,.017,.012),"head","140f0d",SKIN,0,k=.006)
    c.cone((0,.17,.40),(0,.135,.50),.085,.042,("root","tail1"),B)
    limbs(c,0,[(.080,.155,-.16),(.102,.095,-.12),(.094,.030,-.170),(.094,0,-.180)],[.058,.034,.022,.022],[B,D,D],"chest",paw=D)
    limbs(c,1,[(.095,.175,.25),(.140,.105,.17),(.125,.036,.27),(.125,0,.225)],[.090,.052,.026,.028],[B,D,D],"root",paw=D,bulk=((0,-.02,-.02),(.07,.10,.11)))
    def paint(p,n,k,t):
        k = mix(k,hexed(D),ease(.55,.95,up(n))*.35)
        k = mix(k,hexed(P),ease(-.1,-.7,up(n))*ease(.10,.15,p[:,1])*.6)
        return k*(.84+.32*noise(p*[1,1,.45],.035,5))[:,None]
    c.paint = paint; c.model()
    c.twin(lambda s,tag,m: (c.bone("ear"+tag,m((.066,.330,-.335)),"head"),c.ear(m((.062,.322,-.335)),m((.088,.368,-.325)),.024,"ear"+tag,D,"8f6a4c",m((.3,0,-1)),round_=True)))
    for s,tag in SIDES:
        c.eye((s*.062,.290,-.435),.0115,"head","0d0807",None,(s,.3,-.6))
        c.tube([(s*.011,.226,-.497),(s*.011,.193,-.500)],[.011,.009],"head","e08a2e",HORN,0,sides=4,steps=1)
    # The tail: a paddle of dark scales.
    c.tube([(0,.150,.44),(0,.122,.56),(0,.100,.70),(0,.085,.84),(0,.080,.93)],[.050,.095,.122,.105,.030],["tail1","tail1","tail2","tail3","tail3"],T,SHELL,.45,sides=8,steps=9,flat=.17,face=(0,1,0),back="2a2521",tip="4a423b")
    c.tufts(lambda p,n: ease(-.1,.5,up(n))*ease(-.2,.0,p[:,2])*ease(.42,.34,p[:,2]),(0,-.3,1),.055,.013,70,tip="8a6442",lift=.14,seed=4)
    return c


def otter():
    """Long, sleek and dark, a broad flat head, a pale throat and a rudder."""
    c = Clay("otter",vox=.0115,tris=1150,soft=.055,skin=.04,detail=1.4)
    B,D,P = "5a3d29","33221a","cbb391"
    c.bone("root",(0,.235,.34)); c.bone("spine",(0,.255,.08),"root"); c.bone("chest",(0,.235,-.18),"spine")
    c.bone("neck",(0,.25,-.29),"chest"); c.bone("head",(0,.315,-.445),"neck"); c.bone("jaw",(0,.283,-.485),"head")
    c.bone("tail1",(0,.225,.46),"root"); c.bone("tail2",(0,.195,.64),"tail1"); c.bone("tail3",(0,.175,.82),"tail2")
    c.ball((0,.23,.31),(.098,.105,.17),"root",B); c.cone((0,.235,.28),(0,.245,.05),.098,.090,("root","spine"),B); c.cone((0,.245,.05),(0,.225,-.20),.090,.098,("spine","chest"),B)
    c.cone((0,.235,-.22),(0,.305,-.42),.088,.070,("chest","neck"),B); c.ball((0,.325,-.460),(.080,.056,.088),"head",B,k=.035)
    c.ball((0,.308,-.532),(.050,.034,.036),"head",P,k=.028); c.ball((0,.284,-.505),(.036,.018,.040),"jaw",P,k=.012); c.ball((0,.322,-.568),(.018,.013,.010),"head","120d0c",SKIN,0,k=.004)
    c.cone((0,.225,.44),(0,.195,.64),.066,.044,("tail1","tail2"),B); c.cone((0,.195,.64),(0,.175,.92),.044,.014,("tail2","tail3"),B)
    limbs(c,0,[(.064,.19,-.19),(.084,.115,-.145),(.076,.036,-.195),(.076,0,-.205)],[.052,.033,.022,.025],[B,D,D],"chest",paw=D)
    limbs(c,1,[(.068,.20,.32),(.096,.12,.24),(.086,.042,.345),(.086,0,.31)],[.074,.043,.023,.027],[B,D,D],"root",paw=D)
    def paint(p,n,k,t):
        k = mix(k,hexed(P),ease(-.20,-.34,p[:,2])*ease(.25,-.35,up(n))*ease(.13,.17,p[:,1])*.95)
        k = mix(k,hexed("7d6048"),ease(-.1,-.8,up(n))*ease(-.2,.0,p[:,2])*.5)
        return k*(.86+.24*noise(p*[1,1,.4],.035,5))[:,None]
    c.paint = paint; c.model()
    c.twin(lambda s,tag,m: (c.bone("ear"+tag,m((.066,.358,-.425)),"head"),c.ear(m((.064,.352,-.425)),m((.088,.380,-.418)),.019,"ear"+tag,B,"a98c70",m((.3,0,-1)),round_=True)))
    for s,tag in SIDES:
        c.eye((s*.046,.348,-.520),.0105,"head","0d0807",None,(s*.6,.35,-.7))
        for a,b in ((.312,.010),(.302,-.012)):
            c.tube([(s*.040,a,-.548),(s*.115,a+b,-.560)],[.0022,.0004],"head","e6dcc8",HORN,0,sides=3,steps=1)
    return c


# ------------------------------------------------------------------ by the fire

def camp_jay():
    """A grey bird as round as a mitten, white in the face, with a dark cap
    pushed back and a long tail."""
    c = Clay("camp_jay",vox=.0062,tris=560,soft=.028,skin=.016,detail=3.6)
    G,W,D,P = "555b63","dcd8ce","24282d","98938a"
    c.bone("root",(0,.150,.015)); c.bone("neck",(0,.195,-.055),"root"); c.bone("head",(0,.240,-.080),"neck"); c.bone("jaw",(0,.234,-.108),"head")
    c.ball((0,.155,.0),(.066,.070,.098),"root",P,FEATHER,pitch=22); c.ball((0,.155,-.035),(.060,.062,.062),"root",P,FEATHER); c.cone((0,.185,-.05),(0,.235,-.078),.052,.044,("root","neck"),P,FEATHER); c.ball((0,.248,-.085),(.043,.040,.046),"head",W,FEATHER,k=.015)
    def paint(p,n,k,t):
        x,y,z = p.T
        k = mix(k,hexed(G),ease(.0,.5,up(n)+n[:,2]*.6)*ease(.225,.205,y))
        k = mix(k,hexed(W),ease(.200,.215,y)*ease(-.055,-.075,z))
        k = mix(k,hexed(D),ease(-.092,-.076,z)*ease(.236,.246,y)*ease(.215,.23,y))
        return k
    c.paint = paint; c.model()
    c.tube([(0,.250,-.124),(0,.246,-.147),(0,.238,-.163)],[.0100,.0070,.0012],"head","22252a",HORN,0,sides=5,steps=2); c.tube([(0,.240,-.120),(0,.235,-.152)],[.0065,.001],"jaw","22252a",HORN,0,sides=4,steps=1)
    for s,tag in SIDES:
        c.eye((s*.0365,.256,-.106),.0078,"head","0c0908",None,(s,.15,-.4))
        wing(c,s,tag,(.040,.180,-.040),(.165,.188,-.065),(.33,.182,.00),.098,G,P,"4a5058","8a8f94",fingers=4,plain=True)
        folded(c,s,tag,(.056,.170,-.035),(.026,.125,.140),.046,G,"4a5058","a9adb0")
    tailfan(c,(0,.135,.085),0,.135,.020,5,16,"565c63","b9bcbd",pitch=-14)
    perch(c,(.026,.110,.010),(.028,.062,.026),(.028,.010,.006),(.028,0,-.022),[.020,.0058,.0052],"23262a",P,.034,sides=4)
    return c
