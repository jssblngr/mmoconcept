#!/usr/bin/env python3
"""Draws layout.jpg: the land east of Fort Rostock on today's chart, and a proposal.

    python3 docs/art/concepts/deep/layout.py

Coordinates are the game's own, in metres east and north. Only a sketch: it changes
nothing in the game. Needs Pillow and numpy.
"""
import pathlib, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = pathlib.Path(__file__).resolve().parents[4]
FONT = str(ROOT/"docs/art/classes/map/alegreya-latin-700-normal.woff2")
M = 4                                   # metres to a pixel of the chart
W, E, S, N = 4330, 7680, 2000, 5900     # what is shown
Z = 1.45
FORT, TOLL = (5520,4180), (4640,3850)
random.seed(7)

chart = Image.open(ROOT/"docs/art/penobay-overview.png").convert("RGB")
def cut(w,e,s,n): return chart.crop((w//M,(10752-n)//M,e//M,(10752-s)//M))
def at(p): return ((p[0]-W)/M*Z,(N-p[1])/M*Z)
def font(s): return ImageFont.truetype(FONT,s)
now = cut(W,E,S,N)
# The chart's own word for the fort would be cut in half: cover it with the ground below.
box = ((5200-W)//M,(N-4125)//M,(5850-W)//M,(N-4005)//M)
under = now.crop((box[0],box[3],box[2],2*box[3]-box[1])).transpose(Image.Transpose.FLIP_TOP_BOTTOM)
now.paste(under,box[:2])
edge = (5690-W)//M                      # the rock's edge there, from the rows above
now.paste(now.crop((edge,2*box[1]-box[3],box[2],box[1])).transpose(Image.Transpose.FLIP_TOP_BOTTOM),(edge,box[1]))
ImageDraw.Draw(now).line([((x-W)/M,(N-y)/M) for x,y in ((5214,4060),(5222,4085),(5250,4112),(5310,4137))],fill=(158,84,54),width=2)
size = (round(now.width*Z),round(now.height*Z))

# The proposal: the forest of the chart's own north-east laid over the grey.
a = np.asarray(now).astype(int)
rock = Image.fromarray(((a[...,0]>=a[...,1])*255).astype("uint8"))
ImageDraw.Draw(rock).rectangle((0,0,(5480-W)//M,now.height),fill=0)
ImageDraw.Draw(rock).rectangle(((5760-W)//M,(N-5640)//M,now.width,now.height),fill=255)
rock = rock.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(5))
wood = cut(6420,7660,6500,8000)
tile = Image.new("RGB",now.size)
for i in range(0,now.width//wood.width+1):
    for j in range(0,now.height//wood.height+1):
        t = wood
        if i%2: t = t.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        if j%2: t = t.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
        tile.paste(t,(i*wood.width,j*wood.height))
new = Image.composite(tile,now,rock)
now, new = (i.resize(size,Image.LANCZOS) for i in (now,new))

def curve(points,k=14):
    """A smooth line through the points."""
    p = [points[0]]+list(points)+[points[-1]]; out = []
    for i in range(1,len(p)-2):
        for s in range(k):
            t = s/k; q = []
            for c in (0,1):
                a,b,d,e = (p[i+m][c] for m in (-1,0,1,2))
                q.append(.5*(2*b+(d-a)*t+(2*a-5*b+4*d-e)*t*t+(3*b-a-3*d+e)*t**3))
            out.append(tuple(q))
    return out+[points[-1]]

d = ImageDraw.Draw(new,"RGBA")
# Deeper is darker.
shade = Image.new("L",new.size,0); sd = ImageDraw.Draw(shade)
for x in range(5650,E,8):
    a0,a1 = at((x,0))[0],at((x+8,0))[0]
    sd.rectangle((a0,0,a1,new.height),fill=int(min(1,(x-5650)/1100)*110))
new = Image.composite(Image.new("RGB",new.size,"#0b1c1a"),new,shade)
d = ImageDraw.Draw(new,"RGBA")

# Ridges: long low backs, lying north to south, with three gaps.
PASSES = {"North pass":5080,"Middle pass":4080,"South pass":2960}
gaps = sorted(PASSES.values())
def ridge(x,s,n,wide):
    mid = [(x+random.uniform(-50,50),s+(n-s)*i/6) for i in range(7)]
    line = curve(mid); L = len(line)
    def side(sign): return [(p[0]+sign*wide*(1-abs(2*i/(L-1)-1)**3)*random.uniform(.88,1.08),p[1]) for i,p in enumerate(line)]
    left,right = side(-1),side(1)
    d.polygon([at((p[0]+22,p[1]-26)) for p in left+right[::-1]],fill=(5,14,13,150))
    d.polygon([at(p) for p in left+right[::-1]],fill="#8a857b",outline="#3d3a35")
    d.polygon([at(p) for p in left+line[::-1]],fill="#a8a397")
    for i in range(3,L-3,4):
        d.line([at(line[i]),at((right[i][0]*.8+line[i][0]*.2,right[i][1]-20))],fill="#5b574f",width=2)
    d.line([at(p) for p in line],fill="#e2ddd0",width=3)
edges = [1700]+gaps+[6300]
for i in range(4):
    s,n = edges[i]+(75 if i else 0),edges[i+1]-(75 if i<3 else 0)
    ridge(6900,s,n,95); ridge(7180,s+40,n-40,110); ridge(7460,s-10,n+10,100)

# The grey belt of dead trees along the foot.
for _ in range(150):
    x,y = at((random.gauss(6690,45),random.uniform(S,N)))
    d.line((x,y,x+random.uniform(-3,3),y-random.uniform(7,13)),fill="#b9b6a6",width=2)

# Pressed lanes, mouth to fort wall.
MOUTHS = [(7055,5110),(7330,4060),(7040,2930)]
LANES = [[MOUTHS[0],(6800,5080),(6400,4930),(6050,4600),(5800,4350),(5620,4230)],
         [MOUTHS[1],(7050,4090),(6780,4080),(6400,4180),(6050,4150),(5630,4180)],
         [MOUTHS[2],(6780,2960),(6450,3200),(6150,3600),(5850,3950),(5620,4130)]]
def dashes(points,on,off,colour,width):
    line = [at(p) for p in curve(points,40)]; run = 0
    for p,q in zip(line,line[1:]):
        step = ((p[0]-q[0])**2+(p[1]-q[1])**2)**.5
        if run%(on+off)<on: d.line((p,q),fill=colour,width=width)
        run += step
for l in LANES: dashes(l,13,8,"#d9b98a",4)
# Lost lights, more of them the deeper you go.
for _ in range(60):
    x = 5750+(random.random()**.6)*880; y = random.uniform(2300,5500)
    px,py = at((x,y)); d.ellipse((px-5,py-5,px+5,py+5),fill=(255,240,190,60)); d.ellipse((px-2,py-2,px+2,py+2),fill="#fff3c4")
for p in MOUTHS:
    x,y = at(p); d.ellipse((x-17,y-12,x+17,y+12),fill="#ffffff70"); d.ellipse((x-12,y-8,x+12,y+8),fill="black",outline="white",width=2)

def word(d,p,t,s=25,fill="#fff4d8",anchor="mm"):
    d.text(p,t,font=font(s),fill=fill,anchor=anchor,stroke_width=4,stroke_fill="#14201c")
def spot(d,p,t):
    x,y = at(p); d.ellipse((x-7,y-7,x+7,y+7),fill="white",outline="black",width=2); word(d,(x,y-24),t)
word(d,(at((6150,0))[0],at((0,5560))[1]),"The deep Blackspruce",32)
word(d,at((7180,4600)),"Low ridges",27)
for n,y in PASSES.items(): word(d,at((6640,y+95)),n,24)
for p in MOUTHS: x,y = at(p); word(d,(x,y+30),"mouth",22,"#d8e6ee")
word(d,at((7650,3470)),"To the high mountain",23,anchor="rm"); word(d,at((7650,3400)),"and the monastery, further east",23,anchor="rm")
x0,y0 = at((FORT[0],2330)); x1,_ = at((6800,2330))
d.line((x0,y0,x1,y0),fill="white",width=3)
for x in (x0,x1): d.line((x,y0-9,x,y0+9),fill="white",width=3)
word(d,((x0+x1)/2,y0+24),"1.3 km, about 3½ minutes straight",22)
b = ImageDraw.Draw(now)
word(b,at((6750,4600)),"Bare grey rock",32); word(b,at((6750,4480)),"starts about 100 m from the fort",25)
for c in (b,d): spot(c,FORT,"Fort Rostock")

top,foot,gap = 96,150,24
out = Image.new("RGB",(size[0]*2+gap*3,size[1]+top+foot),"#1b1a18"); o = ImageDraw.Draw(out)
for i,(im,t) in enumerate(((now,"The game's map today"),(new,"Proposal, not decided"))):
    x = gap+i*(size[0]+gap); out.paste(im,(x,top)); o.text((x+size[0]/2,top/2),t,font=font(44),fill="#e8c987",anchor="mm")
y = top+size[1]+42
o.line((gap+4,y,gap+64,y),fill="#d9b98a",width=5); o.text((gap+80,y),"lanes pressed by heavy bodies",font=font(27),fill="#cfc8ba",anchor="lm")
o.ellipse((gap+520,y-5,gap+530,y+5),fill="#fff3c4"); o.text((gap+545,y),"lost lights, more the deeper you go",font=font(27),fill="#cfc8ba",anchor="lm")
o.ellipse((gap+1060,y-9,gap+1086,y+9),fill="black",outline="white",width=2); o.text((gap+1100,y),"a way under the ridge",font=font(27),fill="#cfc8ba",anchor="lm")
for i in range(5): o.line((gap+1450+i*12,y+8,gap+1452+i*12,y-9),fill="#b9b6a6",width=3)
o.text((gap+1525,y),"belt of dead trees",font=font(27),fill="#cfc8ba",anchor="lm")
o.text((gap+4,y+52),"North is up. Both halves are at the same true scale. Today the walkable land ends about 450 m east of the fort.",font=font(27),fill="#cfc8ba",anchor="lm")
out.save(pathlib.Path(__file__).with_name("layout.jpg"),quality=88,optimize=True,progressive=True); print(out.size)
