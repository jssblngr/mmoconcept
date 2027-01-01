#!/usr/bin/env python3
"""Draws the creator's map of Pebblewick: landmarks, rat dens, and where to hunt by rank.

    python3 tools/penobay/hunting_map.py [OUT.jpg]

Needs numpy, scipy, Pillow, fonttools and brotli. The two paintings hold no
words (docs/art/hunting/README.md). Names, rings and dens are put on here:
  dens    from game/world/baked/index.json, so they follow the game by themselves
  rings   from the table in docs/hunting.md. Change them in both places
  places  written down below, in metres east and north
Spoilers: the map is for docs/hunting.md, never for the player guide.
"""
import json
import math
import sys
from io import BytesIO
from pathlib import Path

import numpy as np
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT/"docs/art/hunting"
FACES = ROOT/"docs/art/classes/map"
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else ART/"pebblewick.jpg"


def face(f):
    t=TTFont(FACES/f); t.flavor=None; b=BytesIO(); t.save(b); return b.getvalue()
F={'t':face('alegreya-latin-700-normal.woff2'),'r':face('open-sans-latin-400-normal.woff2'),'b':face('open-sans-latin-700-normal.woff2')}
C={}
def font(k,s):
    if (k,s) not in C: C[k,s]=ImageFont.truetype(BytesIO(F[k]),s)
    return C[k,s]
INK,PAPER,SEPIA=(52,34,20),(247,236,210),(70,44,26)
FONT=(1440,3936); K=1.2; X0,N1=750,5200; MW,MH=2400,3000
def P(x,n): return (x-X0)*K,(N1-n)*K
RINGS=[(250,(38,150,110)),(420,(222,190,40)),(650,(238,128,28)),(1050,(200,48,44)),(9999,(122,58,168))]
RANKS=['0–30','0–50','10–100','50–250','200–600']

base=Image.open(ART/'land.jpg').convert('RGB').resize((MW,MH),Image.LANCZOS)
wat=np.asarray(Image.open(ART/'water.png').convert('L').resize((MW,MH)))>127
wat=nd.binary_opening(nd.binary_closing(wat,iterations=5),iterations=4)
land=nd.gaussian_filter((~wat).astype(float),1.5)
yy,xx=np.mgrid[0:MH,0:MW]; fx,fy=P(*FONT); rr=np.hypot(xx-fx,yy-fy)/K
a=np.asarray(base).astype(float)
lo=0
for hi,c in RINGS:
    m=np.clip((rr-lo)/3+.5,0,1)*np.clip((hi-rr)/3+.5,0,1)*land if lo else np.clip((hi-rr)/3+.5,0,1)*land
    # deeper at a ring's own outer edge, so each reads as a band
    k=.30+.10*np.clip(1-(hi-rr)/60,0,1) if hi<9000 else .46
    mul=a*np.array(c)/255*1.25
    a=a*(1-(m*k)[...,None])+np.clip(.45*mul+.55*np.array(c),0,255)*(m*k)[...,None]; lo=hi
im=Image.fromarray(np.clip(a,0,255).astype('uint8')); d=ImageDraw.Draw(im,'RGBA')
def ring(r,c,cx=fx,cy=fy,w=6,dash=26,gap=16,clip=True):
    n=max(8,int(2*math.pi*r*K/(dash+gap)))
    for i in range(n):
        t0=2*math.pi*i/n; t1=t0+2*math.pi/n*dash/(dash+gap)
        p=[(cx+math.cos(t0+(t1-t0)*j/6)*r*K,cy+math.sin(t0+(t1-t0)*j/6)*r*K) for j in range(7)]
        mx,my=int(p[3][0]),int(p[3][1])
        if clip and not(25<=mx<MW and 0<=my<MH and not wat[my,mx]): continue
        d.line(p,fill=PAPER+(230,),width=w+5,joint='curve'); d.line(p,fill=c,width=w,joint='curve')
dark=lambda c:tuple(int(v*.72) for v in c)
for r,c in RINGS[:-1]: ring(r,dark(c))

def words(im,at,text,size,colour=SEPIA,anchor='mm',k='t',halo=None,turn=0):
    f=font(k,size); halo=halo if halo is not None else max(4,size//7)
    l,t,r,b=f.getbbox(text,anchor='ls'); pad=halo*3+4
    asc=int(size*.95); h=int(size*1.3)
    sh=Image.new('RGBA',(r-l+2*pad,h+2*pad),PAPER+(0,)); g=Image.new('L',sh.size,0)
    ImageDraw.Draw(g).text((pad-l,pad+asc),text,font=f,fill=255,anchor='ls',stroke_width=halo)
    g=g.filter(ImageFilter.GaussianBlur(halo*.5)).point(lambda v:min(255,int(v*1.3))); sh.putalpha(g.point(lambda v:int(v*.9)))
    ImageDraw.Draw(sh).text((pad-l,pad+asc),text,font=f,fill=colour+(255,),anchor='ls')
    if turn: sh=sh.rotate(turn,Image.Resampling.BICUBIC,expand=True)
    x=at[0]-{'l':pad,'m':sh.width/2,'r':sh.width-pad}[anchor[0]]
    im.paste(sh,(round(x),round(at[1]-sh.height/2)),sh)
def label(x,n,t,sub=None,dx=0,dy=0,size=50,anchor='mm',sz=30,colour=SEPIA):
    X,Y=P(x,n); words(im,(X+dx,Y+dy),t,size,colour,anchor)
    if sub:
        for i,s in enumerate(sub.split('\n')): words(im,(X+dx,Y+dy+size*.62+sz*.45+i*sz*1.15),s,sz,(60,42,28),anchor,'b',halo=5)
def badge(draw,at,n,c,r=34,size=None):
    x,y=at; draw.ellipse((x-r-4,y-r-4,x+r+4,y+r+4),fill=PAPER); draw.ellipse((x-r,y-r,x+r,y+r),fill=dark(c),outline=INK,width=3)
    draw.text((x,y+1),str(n),font=font('b',size or int(r*1.2)),fill=(255,255,255),anchor='mm')
# rats: every den of them, where it is
def rat(draw,x,y,c,s=1.):
    draw.ellipse((x-15*s,y-10*s,x+13*s,y+10*s),fill=c,outline=PAPER,width=max(2,int(3*s)))
    draw.ellipse((x+6*s,y-9*s,x+22*s,y+5*s),fill=c,outline=PAPER,width=max(2,int(2*s)))
    draw.ellipse((x-15*s,y-10*s,x+13*s,y+10*s),fill=c); draw.ellipse((x+8*s,y-7*s,x+20*s,y+3*s),fill=c)
    draw.ellipse((x+4*s,y-13*s,x+12*s,y-5*s),fill=c)
    draw.line([(x-13*s,y+4*s),(x-24*s,y+8*s),(x-32*s,y+2*s)],fill=PAPER,width=int(7*s)); draw.line([(x-13*s,y+4*s),(x-24*s,y+8*s),(x-32*s,y+2*s)],fill=c,width=max(2,int(4*s)))
TAME,BITE=(92,84,74),(128,40,24)
DENS=json.loads((ROOT/'game/world/baked/index.json').read_text())['dens']
rats=[q for q in DENS if q['creature'] in('rat','mill_rat') and math.dist(q['at'],FONT)<1000]
for q in rats:
    if math.dist(q['at'],FONT)>140: rat(d,*P(*q['at']),TAME,1.15)
# places with a danger of their own
def pocket(x,n,r,c): 
    X,Y=P(x,n); d.ellipse((X-r*K,Y-r*K,X+r*K,Y+r*K),fill=c+(70,)); ring(r,dark(c),X,Y,w=7,dash=14,gap=11,clip=False)
V=(104,44,140)
pocket(2302,3672,150,V); pocket(1760,4945,118,(238,128,28)); pocket(950,4378,46,(200,48,44)); pocket(1549,4008,60,(168,64,40))

label(1430,3934,'Pebblewick',None,dx=-366,dy=-14,size=84,colour=(92,40,24))
words(im,(P(1430,3934)[0]-366,P(1430,3934)[1]+46),'close-up at right',28,(60,42,28),'mm','b',halo=5)
label(1530,3992,'The rat sheds','biting rats, back in 20 seconds',dx=104,dy=-20,size=48,anchor='lm',sz=28)
label(1066,4284,'The Lighthouse','Cobb · climb it',dx=34,dy=-46,size=50,anchor='lm',sz=28)
label(950,4378,'wild boar',None,dx=-64,dy=0,size=38,anchor='rm',colour=(120,24,22))
label(1402,4112,'The Wickless','a cave. Bring a torch',dx=-52,dy=-64,size=46,anchor='mm',sz=27)
label(1660,4570,'North Farms',None,dx=-10,dy=20,size=60)
label(1680,3250,'South Farms',None,dx=-40,dy=-10,size=60)
label(1668,3378,'The Fallow','Moll · sleep here undisturbed',dx=58,dy=-16,size=50,anchor='lm',sz=28)
label(1752,4970,'The Redjaw Hive','its mouth: from about 100 ranks.\nDeeper down: parties of\n200 to 600 ranks',dx=160,dy=-96,size=56,anchor='lm',sz=29)
label(2260,3910,'East Crossroads','Wenna',dx=-10,dy=-76,size=48,anchor='mm',sz=28)
label(2302,3672,'Danger','gloam hounds and an\nelder mossback. Far\nharder than its ring',dx=0,dy=-62,size=58,sz=29,colour=(70,20,90))
words(im,(P(1000,4730)[0]-130,P(1000,4730)[1]),'North Beach',48,(30,66,104))
words(im,(P(930,3190)[0]-60,P(930,3190)[1]),'South Beach',48,(30,66,104))
for (x,n),t,turn in (((2560,5130),'to Cedarhearth',8),((2618,3996),'to Chum’s Toll',4),((2110,2812),'to Tamarak',-31),((1010,5040),'to Moonpool Basin',80)):
    words(im,P(x,n),t,32,(96,58,30),'mm','t',halo=5,turn=turn)
# which ring is which, twice over
def tag(r0,r1,deg,i):
    r=(r0+r1)/2; t=math.radians(deg); x,y=fx+math.sin(t)*r*K,fy-math.cos(t)*r*K
    w=font('b',34).getlength(RANKS[i]+' ranks'); c=RINGS[i][1]
    d.rounded_rectangle((x-w/2-52,y-31,x+w/2+34,y+31),30,fill=PAPER+(235,),outline=dark(c),width=4)
    badge(d,(x-w/2-24,y),i+1,c,26); d.text((x+14,y+1),RANKS[i]+' ranks',font=font('b',34),fill=INK,anchor='mm')
tag(150,190,163,0); tag(250,420,140,1); tag(420,650,62,2); tag(650,1050,47,3); tag(1270,1310,60,4)
tag(650,1050,178,3); tag(420,650,158,2); tag(1150,1190,166,4)
# scale and north
sx,sy=90,MH-90
for i in range(4): d.rectangle((sx+i*60,sy,sx+i*60+60,sy+13),fill=INK if i%2==0 else PAPER,outline=INK,width=2)
words(im,(sx+120,sy-30),'200 metres',30,INK)
cx,cy=190,2010
for i in range(8):
    t=math.radians(i*45); L=92 if i%2==0 else 50
    for s,col in((-1,(150,104,60)),(1,(236,218,180))):
        b=t+s*math.radians(45 if i%2==0 else 24); q=18
        d.polygon([(cx,cy),(cx+math.sin(b)*q,cy-math.cos(b)*q),(cx+math.sin(t)*L,cy-math.cos(t)*L)],fill=col,outline=INK)
words(im,(cx,cy-118),'N',44,INK)

# ---- the sheet
PW=1400; M=60; GAP=56; W=M+MW+GAP+PW+M; H=M+MH+M
rng=np.random.default_rng(3); g=nd.zoom(rng.standard_normal((H//24+2,W//24+2)),24,order=1)[:H,:W]*2.2+rng.standard_normal((H,W))*1.3
sheet=Image.fromarray(np.uint8(np.clip(np.array((240,226,194))+g[...,None],0,255))); s=ImageDraw.Draw(sheet,'RGBA')
sheet.paste(im,(M,M)); s.rectangle((M-4,M-4,M+MW+3,M+MH+3),outline=INK,width=6)
px=M+MW+GAP; y=M+6
s.text((px+PW/2,y+52),'Pebblewick and around',font=font('t',112),fill=(92,40,24),anchor='mm'); y+=124
s.text((px+PW/2,y+14),'Landmarks, and where to hunt as you grow',font=font('t',52),fill=INK,anchor='mm'); y+=66
# the village
v=Image.open(ART/'village.jpg').convert('RGB'); vh=round(PW*162/288); v=v.resize((PW,vh),Image.LANCZOS); vd=ImageDraw.Draw(v,'RGBA'); k=PW/288
def Q(x,n): return (x-1278)*k,(4022-n)*k
for q in DENS:
    if q['creature'] in('rat','mill_rat') and 1278<q['at'][0]<1566 and 3860<q['at'][1]<4022:
        X,Y=Q(*q['at']); rat(vd,X,Y+(0 if q['creature']=='rat' else 10),BITE if q['creature']=='mill_rat' else TAME,1.25)
VILL=[((1440,3925),'The font · Sella','go to her to become a Healer'),
 ((1459,3944),'Ena, Tovin and Maud','they teach Healers'),
 ((1494,3918),'The Fighter’s Yard','Kest, Orla and Hale teach Fighters. Linnet lends bows'),
 ((1471.5,3934),'Varn, at the yard gate','go to him to become a Fighter'),
 ((1474,3882),'Bram, by the tents','teaches everybody Fitness'),
 ((1485,3984),'The Copper Kettle','the tavern: Orris, and your sea chest'),
 ((1406,3919),'Nib’s stall','buys and sells; torches'),
 ((1441,3879),'Vey, the clothier','in the thatched cottage'),
 ((1424,3993),'The mayor’s house',''),
 ((1316,3938),'The West Pier','Tarn: larger packs'),
 ((1500,3985),'The malt yard','granary rats, harmless. Start here'),
 ((1533,4013),'The grain sheds','mill rats and vicious rats. They bite')]
TEACH,PLACE,RATC=(36,92,140),(120,76,40),(128,40,24)
cl=[TEACH,TEACH,TEACH,TEACH,TEACH,PLACE,PLACE,PLACE,PLACE,PLACE,RATC,RATC]
for i,(p,_,_) in enumerate(VILL):
    X,Y=Q(*p); vd.ellipse((X-27,Y-27,X+27,Y+27),fill=PAPER); vd.ellipse((X-23,Y-23,X+23,Y+23),fill=cl[i],outline=INK,width=2); vd.text((X,Y),str(i+1),font=font('b',29),fill=(255,255,255),anchor='mm')
sheet.paste(v,(px,y)); s.rectangle((px-3,y-3,px+PW+2,y+vh+2),outline=INK,width=5); y+=vh+30
def fit(t,k,size,w):
    while font(k,size).getlength(t)>w: size-=1
    return font(k,size)
for i,(_,t,u) in enumerate(VILL):
    X=px+(i//6)*(PW//2+6); Y=y+(i%6)*92
    s.ellipse((X,Y+10,X+54,Y+64),fill=cl[i],outline=INK,width=2); s.text((X+27,Y+37),str(i+1),font=font('b',31),fill=(255,255,255),anchor='mm')
    s.text((X+68,Y+(22 if u else 37)),t,font=font('t',46),fill=INK,anchor='lm')
    if u: s.text((X+68,Y+62),u,font=fit(u,'r',31,PW//2-76),fill=(70,50,34),anchor='lm')
y+=6*92+22; s.line((px,y,px+PW,y),fill=INK,width=3); y+=22
s.text((px,y+24),'Where to hunt, by your ranks',font=font('t',62),fill=(92,40,24),anchor='lm'); y+=72
ROWS=[('Town, the sheds and the Wickless','Granary rats for your first minutes, then mill rats to about 30 ranks','and vicious rats to about 50. One at a time: they hurt.'),
 ('The first fields and the near shore','Barn rats, shingle crabs, old jack hares, dor beetles, single reed stoats,','and the first two bristlebacks.'),
 ('The near farms, the Lighthouse and the Fallow','Reed stoats in twos and threes, bristlebacks, newts, crabs,','and the first dusk stoats.'),
 ('The far fields, the crossroads, the roads out','Dusk stoats, pale bristlebacks, grey striders, sows, a few holt hounds.','Go with a friend at the lower end.'),
 ('Out past the farms, every way','Packs of holt and surf hounds, black bristlebacks, wolves, tuskers.','Go in company.')]
for i,(t,u,w) in enumerate(ROWS):
    c=RINGS[i][1]; s.rounded_rectangle((px,y,px+PW,y+194),16,fill=tuple(int(.30*a+.70*b) for a,b in zip(c,(247,236,210)))+(255,),outline=dark(c),width=4)
    badge(s,(px+68,y+97),i+1,c,46)
    s.text((px+138,y+42),t,font=fit(t,'t',52,PW-138-290),fill=INK,anchor='lm'); s.text((px+PW-24,y+42),RANKS[i]+' ranks',font=font('b',40),fill=dark(dark(c)),anchor='rm')
    for j,q in enumerate((u,w)): s.text((px+138,y+100+j*48),q,font=fit(q,'r',35,PW-165),fill=(56,40,28),anchor='lm')
    y+=210
y+=6
rat(s,px+40,y+28,TAME,1.3); s.text((px+84,y+28),'granary and barn rats',font=font('r',34),fill=INK,anchor='lm')
rat(s,px+500,y+28,BITE,1.3); s.text((px+544,y+28),'mill and vicious rats',font=font('r',34),fill=INK,anchor='lm')
X=px+968; s.ellipse((X-26,y+2,X+26,y+54),fill=V+(70,),outline=dark(V),width=5); s.text((X+42,y+28),'its own danger',font=font('r',34),fill=INK,anchor='lm'); y+=70
for q in ('Ranks are all your ranks together, for somebody hunting alone. In company you can go further out.',
          'Creatures wander 20 to 60 metres from where they live, so no place is ever quite the same twice.',
          'Places and creatures from the game itself, 0.106.0. Painted by Google Nano Banana, lettered by script.'):
    s.text((px,y+18),q,font=fit(q,'r',31,PW),fill=(86,64,44),anchor='lm'); y+=44
assert y<=H-M,'the words at the right run off the sheet'
s.rectangle((18,18,W-19,H-19),outline=INK,width=3); s.rectangle((28,28,W-29,H-29),outline=(150,110,70),width=2)
sheet.save(OUT,quality=90); print(OUT,W,H)
