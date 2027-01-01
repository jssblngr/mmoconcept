#!/usr/bin/env python3
"""Letters the painted maps, and lays the fog. Needs numpy, scipy, Pillow, fonttools and brotli.

    python3 tools/penobay/painted_maps.py [reach] [travel] [times] [world]

Without a name it draws them all.

The paintings hold no words (docs/art/concepts/maps/painted/README.md). Every
name, line and patch of fog is put on here, from where things are in the game:
  reach   the Penobay Reach, to scale, with what is still to be built
  travel  how far a traveller can go today. walk.png and walk.json are written
          by travel_map.sh, which runs the ways with the game's own feet
  times   how long it takes to get there: the Reach with a line for every minute
          from Pebblewick, and the minutes from town to town. walk_far.png holds
          how far everything is, from travel_map.sh too
  world   the whole land, under fog but for what is in the game. Needs
          private/land.jpg, which the creator keeps
"""
import json
import math
import sys
from io import BytesIO
from pathlib import Path

import numpy as np
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT/"docs/art"
PAINTED = ART/"concepts/maps/painted"
PRIVATE = ROOT/"private/land.jpg"   # the land with no fog on it. Never in Git: the repository is public
WALK = json.loads((ROOT/"tools/penobay/walk.json").read_text())
WIDE, HIGH = 7680, 10752            # the Reach, in metres
OVER = 192                          # reach.jpg has this much more on its left and right
BOX = (403,429,326,457)             # the Reach in land.jpg, on a canvas of 2400 by 1800
INK, PAPER, SEPIA, BLUE = (58,38,22), (244,231,203), (74,48,28), (38,78,122)
GOLD, ORANGE = (196,140,36), (190,84,30)
RED, WASH = (150,34,30), (168,52,74)
# Names on the Reach: metres east and north, size, and how far turned.
WATERS = {"Longreach":(6090,10240,33,-26),"Mudpool":(5880,9480,28,0),"Crosswind":(5030,8330,30,-62),"Keg Lake":(5760,7390,34,0),"Talon Bend":(5300,5930,34,0),
          "Moonpool Basin":(1760,6500,30,0),"Aroo’s River":(3560,4700,30,-24),"Saint Jonn’s River":(4960,5010,28,44),"Aroo’s River ":(5120,3020,28,-72)}
TOWNS = {"Pebblewick":(2330,4190,48),"Cedarhearth":(3900,7330,48),"Fort Rostock":(5660,4640,46),"Tamarak":(4420,1290,48)}
PLACES = {"Lighthouse":(1010,4590,26),"North Farms":(1800,4900,32),"South Farms":(1560,2960,32),"Saint Jonn’s Bridge":(3190,5560,30),
          "Logging camp":(4020,6090,26),"Chum’s Toll":(4130,3590,32),"Cattail Shallows":(5330,1870,28),"North Moor":(2620,6830,34),"The Southern Forest":(2600,760,40)}
_face = TTFont(ART/"classes/map/alegreya-latin-700-normal.woff2")
_face.flavor = None
_bytes = BytesIO()
_face.save(_bytes)


def font(size):
    return ImageFont.truetype(BytesIO(_bytes.getvalue()),size)


def words(im, at, text, size, colour=SEPIA, turn=0, spaced=0, halo=None, anchor="mm"):
    """Lettering with a soft edge of paper round it, turned if need be."""
    f = font(size)
    if spaced:
        text = (" "*spaced).join(text)
    halo = halo if halo is not None else max(3,size//8)
    l,t,r,b = f.getbbox(text,anchor="ls",stroke_width=halo)
    pad = halo*3
    sheet = Image.new("RGBA",(r-l+2*pad,b-t+2*pad),PAPER+(0,))
    glow = Image.new("L",sheet.size,0)
    ImageDraw.Draw(glow).text((pad-l,pad-t),text,font=f,fill=255,anchor="ls",stroke_width=halo)
    glow = glow.filter(ImageFilter.GaussianBlur(halo*.6)).point(lambda v:min(255,int(v*1.15)))
    sheet.putalpha(glow.point(lambda v:int(v*.88)))
    ImageDraw.Draw(sheet).text((pad-l,pad-t),text,font=f,fill=colour+(255,),anchor="ls")
    if turn:
        sheet = sheet.rotate(turn,Image.Resampling.BICUBIC,expand=True)
    x = at[0]-{"l":0,"m":sheet.width/2,"r":sheet.width}[anchor[0]]
    im.paste(sheet,(round(x),round(at[1]-sheet.height/2)),sheet)


def compass(im, at, r):
    big = Image.new("RGBA",(r*8,r*8),(0,0,0,0))
    d = ImageDraw.Draw(big)
    c, R = r*4, r*3
    for k,w in ((1.0,10),(.9,4),(.34,6)):
        d.ellipse((c-R*k*.72,c-R*k*.72,c+R*k*.72,c+R*k*.72),outline=INK+(255,),width=w)
    for i in range(16):
        a,long = math.radians(i*22.5),R*(1.0 if i%4==0 else .74 if i%2==0 else .5)
        for side,fill in ((-1,(150,104,60)),(1,(232,214,176))):
            b = a+side*math.radians(45 if i%4==0 else 22)
            d.polygon([(c,c),(c+math.sin(b)*R*.13,c-math.cos(b)*R*.13),(c+math.sin(a)*long,c-math.cos(a)*long)],fill=fill+(255,),outline=INK+(255,))
    big = big.resize((r*2,r*2),Image.Resampling.LANCZOS)
    im.paste(big,(round(at[0]-r),round(at[1]-r)),big)
    words(im,(at[0],at[1]-r*.92),"N",round(r*.3),INK)


def framed(im, margin=64):
    """On a sheet of old paper, with a double line round it."""
    rng = np.random.default_rng(3)
    w,h = im.width+2*margin,im.height+2*margin
    grain = ndimage.zoom(rng.standard_normal((h//24+2,w//24+2)),24,order=1)[:h,:w]*2.4+rng.standard_normal((h,w))*1.6
    y,x = np.mgrid[0:h,0:w]
    edge = np.minimum(np.minimum(x,w-1-x),np.minimum(y,h-1-y))
    dark = np.exp(-edge/22.0)*34
    out = Image.fromarray(np.uint8(np.clip(np.array((236,219,184))+(grain-dark)[...,None],0,255)))
    out.paste(im,(margin,margin))
    d = ImageDraw.Draw(out)
    d.rectangle((margin-3,margin-3,w-margin+2,h-margin+2),outline=INK,width=4)
    d.rectangle((margin-17,margin-17,w-margin+16,h-margin+16),outline=(128,88,52),width=5)
    d.rectangle((margin-25,margin-25,w-margin+24,h-margin+24),outline=INK,width=2)
    return out


def scale(im, at, km, per_km, note):
    d = ImageDraw.Draw(im)
    x,y = at
    for i in range(km*2):
        a = x+i*per_km/2
        d.rectangle((a,y,a+per_km/2,y+11),fill=INK if i%2==0 else PAPER,outline=INK,width=2)
    words(im,(x+km*per_km/2,y-24),note,27,INK)


def title(im, at, under, size=112):
    words(im,at,"THRICE OWED",size,(92,40,24),spaced=1,halo=8)
    words(im,(at[0],at[1]+size*.82),under,round(size*.42),INK)


def fog(size, seed=0):
    f = Image.open(PAINTED/"fog.jpg").convert("RGB").crop((70,70,2266,1682))
    if seed:
        f = f.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    if size[1]>size[0]:
        f = f.crop((0,0,round(f.height*size[0]/size[1]),f.height))
    return f.resize(size,Image.Resampling.LANCZOS)


def veil(size, clear, soft, seed=7):
    """How thick the fog is, 0 to 1: none where clear, ragged at the edge."""
    away = ndimage.distance_transform_edt(~clear)
    rng = np.random.default_rng(seed)
    rough = sum(ndimage.zoom(rng.standard_normal((size[1]//s+3,size[0]//s+3)),s,order=3)[:size[1],:size[0]]*k for s,k in ((round(soft*1.6),.5),(round(soft*.6),.3)))
    t = np.clip(away/soft+rough*np.clip(away/soft,0,1)*np.clip(2.5-away/soft,0,1)-.12*(away<soft),0,1)
    return np.where(away>soft*2.5,1,t*t*(3-2*t))


def misted(im, thick, seed=0):
    a = np.asarray(im).astype(float)
    f = np.asarray(fog(im.size,seed)).astype(float)
    return Image.fromarray(np.uint8(np.clip(a*(1-thick[...,None])+f*thick[...,None],0,255)))


def reach_sheet():
    im = Image.open(PAINTED/"reach.jpg").convert("RGB")
    per = im.height/HIGH
    return im,per,lambda e,n:((e+OVER)*per,(HIGH-n)*per)


def named(im, at, waters, places):
    for text,(e,n,size,turn) in waters.items():
        words(im,at(e,n),text.strip(),size,BLUE,turn)
    for text,(e,n,size) in places.items():
        words(im,at(e,n),text,size)
    words(im,at(6420,2250),"The Blackspruce",42,SEPIA,-24)


def reach():
    im,per,at = reach_sheet()
    named(im,at,WATERS,TOWNS|PLACES)
    title(im,(336,150),"The Penobay Reach",68)
    compass(im,(250,470),112)
    scale(im,(70,im.height-60),1,1000*per,"1 kilometre")
    framed(im).save(ART/"concepts/maps/thrice-owed-reach.jpg",quality=90)


def travel():
    im,per,at = reach_sheet()
    west,south,east,north = WALK["frame"]
    m = Image.open(ROOT/"tools/penobay/walk.png").convert("L").resize((round((east-west)*per),round((north-south)*per)),Image.Resampling.BILINEAR)
    open_ = np.zeros((im.height,im.width),bool)
    x,y = at(west,north)
    open_[round(y):round(y)+m.height,round(x):round(x)+m.width] = np.asarray(m)>127
    near = ndimage.binary_closing(np.pad(open_,60),iterations=48)[60:-60,60:-60]|open_
    thick = veil(im.size,near,95)*.97
    xx = np.arange(im.width)[None,:]
    thick *= np.clip((xx-60)/200,0,1)*.35+.65                 # the open sea is only hazy
    im = misted(im,thick)
    a = np.asarray(im).astype(float)
    rim = ndimage.gaussian_filter((ndimage.binary_dilation(open_,iterations=4)&~ndimage.binary_erosion(open_,iterations=1)).astype(float),.8)[...,None]
    im = Image.fromarray(np.uint8(a*(1-rim)+np.array(GOLD)*rim))
    d = ImageDraw.Draw(im)
    for name,colour in (("Fort Rostock",(250,246,232)),("Fort Rostock by the toll",(232,128,52)),("Tamarak",(250,246,232)),("Cedarhearth",(250,246,232)),("Sinners Refuge",(250,246,232))):
        line = [at(*p) for p in WALK["ways"][name]["points"]]
        d.line(line,fill=INK,width=10,joint="curve")
        d.line(line,fill=colour,width=5,joint="curve")
    mins = lambda k:f"{WALK['ways'][k]['minutes']:.1f} min"
    for name,e,n,under in (("Pebblewick",2400,4330,["you land here"]),("Cedarhearth",3900,7470,[mins("Cedarhearth")]),("Tamarak",4420,1290,[mins("Tamarak")]),("Sinners Refuge",6330,9800,[mins("Sinners Refuge")]),
                           ("Fort Rostock",6080,4820,[mins("Fort Rostock by the toll")+" by the toll",mins("Fort Rostock")+" without paying"])):
        words(im,at(e,n),name,46)
        for i,line in enumerate(under):
            words(im,(at(e,n)[0],at(e,n)[1]+38+30*i),line,27,INK)
    for text,e,n,size,colour in (("Chum’s Toll",4080,3560,32,ORANGE),("Saint Jonn’s Bridge",3190,5580,30,SEPIA),("Logging camp",4010,6090,26,SEPIA),("Lighthouse",1010,4600,26,SEPIA),
                                 ("North Farms",1800,4920,30,SEPIA),("South Farms",1500,2950,30,SEPIA),("Moonpool Basin",1760,6500,30,BLUE),("Talon Bend",5300,5930,32,BLUE),("Keg Lake",5760,7390,32,BLUE),("Crosswind",5080,8250,32,BLUE),("Mudpool",5930,9060,30,BLUE),("Longreach",6200,10330,34,BLUE)):
        words(im,at(e,n),text,size,colour)
    title(im,(430,150),"How far a traveller can go",86)
    y = 318
    for colour,text in ((GOLD,f"Inside the gold line: open on day one, {WALK['km2']} km²"),((250,246,232),"White: ways that were run, no toll"),((232,128,52),"Orange: the short way, by Chum’s Toll"),(None,"Fog: not in the game yet")):
        d = ImageDraw.Draw(im)
        if colour:
            d.rounded_rectangle((66,y-9,108,y+9),6,fill=colour,outline=INK,width=2)
        else:
            d.ellipse((66,y-11,92,y+11),fill=(222,220,206),outline=INK,width=2)
            d.ellipse((82,y-9,108,y+11),fill=(222,220,206),outline=INK,width=2)
        words(im,(118,y),text,25,INK,anchor="lm")
        y += 42
    compass(im,(180,640),92)
    scale(im,(150,im.height-60),1,1000*per,"1 km · about 2½ minutes at a run")
    words(im,(im.width-24,im.height-34),f"as built in {WALK['version']}",24,INK,anchor="rm")
    framed(im).save(ART/"travel-map-painted.jpg",quality=90)


def times():
    im,per,at = reach_sheet()
    west,south,east,north = WALK["frame"]
    size = round((east-west)*per),round((north-south)*per)
    x,y = map(round,at(west,north))
    x0,y0 = max(x,0),max(y,0)

    def laid(picture):
        out = np.zeros((im.height,im.width))
        part = np.asarray(picture.resize(size,Image.Resampling.BILINEAR))[y0-y:,x0-x:][:im.height-y0,:im.width-x0]
        out[y0:y0+part.shape[0],x0:x0+part.shape[1]] = part
        return out
    minutes = laid(Image.fromarray(np.asarray(Image.open(ROOT/"tools/penobay/walk_far.png")).astype(np.float32)))/WALK["pace"]
    land = laid(Image.fromarray(np.asarray(Image.open(ROOT/"tools/penobay/walk.png").convert("L")).astype(np.float32)/255))
    land = np.clip(land*2-.5,0,1)
    a = np.asarray(im).astype(float)
    # One colour, deeper for every five minutes. Near home the paint keeps its own.
    steps = np.array([0,.15,.29,.42,.54])
    wash = (ndimage.gaussian_filter(steps[np.clip(minutes//5,0,4).astype(int)],.7)*land)[...,None]
    a = a*(1-wash)+(a*.25+np.array(WASH)*.75)*wash
    pixel = 1/per/WALK["pace"]                                # minutes to the pixel
    for m in range(1,int(minutes[land>.5].max())+1):
        for half,colour,strength in (((4.2,PAPER,.75),(2.1,RED,1)) if m%5==0 else ((.7,(110,40,26),.55),)):
            k = (np.clip(half+.5-np.abs(minutes-m)/pixel,0,1)*land*strength)[...,None]
            a = a*(1-k)+np.array(colour)*k
    im = Image.fromarray(np.uint8(np.clip(a,0,255)))

    def way(k):
        return f"{WALK['ways'][k]['minutes']:.1f}"
    named(im,at,WATERS|{"Mudpool":(5930,9010,28,0)},PLACES)
    towns = TOWNS|{"Fort Rostock":(5990,4790,46),"Sinners Refuge":(6330,9800,44)}
    under = {k:[way(k)+" min"] for k in towns if k!="Pebblewick"}|{"Pebblewick":["start"],"Fort Rostock":[way("Fort Rostock by the toll")+" min by the toll",way("Fort Rostock")+" min without paying"]}
    for name,(e,n,big) in towns.items():
        words(im,at(e,n),name,big)
        for i,line in enumerate(under[name]):
            words(im,(at(e,n)[0],at(e,n)[1]+40+31*i),line,29,RED)
    # Each number sits on the nearest stretch of its own line.
    d = ImageDraw.Draw(im)
    for m,e,n in ((5,3352,4346),(5,1936,2100),(5,1266,5808),(10,2322,6256),(10,4820,5458),(10,5036,3454),(15,5962,6658),(15,4614,8276),(15,5592,1662),(20,6338,8720)):
        px,py = at(e,n)
        r,c = np.nonzero((np.abs(minutes-m)<pixel)&(land>.9))
        k = np.argmin((c-px)**2+(r-py)**2)
        px,py,wide = int(c[k]),int(r[k]),24 if m<10 else 29
        d.rounded_rectangle((px-wide,py-19,px+wide,py+19),19,fill=PAPER,outline=RED,width=3)
        d.text((px,py+1),str(m),font=font(30),fill=RED,anchor="mm")
    title(im,(336,112),"The Penobay Reach, in minutes at a run",68)
    x,y,wide,high = 52,236,74,44
    order = ["Pebblewick","Cedarhearth","Tamarak","Fort Rostock","Sinners Refuge"]
    for r,to in enumerate(order):
        for c,start in enumerate(order[:r]):
            def told(toll):
                return way(to+toll) if c==0 else f"{WALK['towns'][start+' > '+to+toll]:.1f}"
            short = (c==0 and to=="Fort Rostock") or start+" > "+to+" by the toll" in WALK["towns"]
            text,left = told(" by the toll" if short else ""),x+c*wide
            d.rectangle((left,y+r*high-high/2,left+wide,y+r*high+high/2),fill=PAPER,outline=(150,104,60),width=2)
            d.text((left+wide/2-d.textlength(text,font=font(28))/2,y+r*high+1),text+"*"*short,font=font(28),fill=INK,anchor="lm")
        d.text((x+r*wide+12,y+r*high+1),to,font=font(30),fill=SEPIA,anchor="lm")
    y += len(order)*high+10
    for line in ("* By Chum’s Toll: 12 glints going east, free",f"coming back. Without paying: {way('Fort Rostock')} from",f"Pebblewick, {WALK['towns']['Tamarak > Fort Rostock']:.1f} from Tamarak."):
        d.text((x,y),line,font=font(24),fill=INK,anchor="lm")
        y += 29
    y += 24
    for line,(colour,thick) in {"Every five minutes from Pebblewick":(RED,5),"Every minute":((150,100,80),2),"No lines: can’t be walked to yet":(None,0)}.items():
        if colour:
            d.line((x,y,x+44,y),fill=colour,width=thick)
        else:
            d.rounded_rectangle((x,y-10,x+44,y+10),6,fill=(176,186,84),outline=INK,width=2)
        d.text((x+56,y),line,font=font(24),fill=INK,anchor="lm")
        y += 32
    compass(im,(150,800),92)
    scale(im,(60,im.height-60),1,1000*per,f"1 km · {1000/WALK['pace']:.1f} minutes")
    words(im,(im.width-24,im.height-34),f"as built in {WALK['version']} · shortest way on foot, nothing chasing you",24,INK,anchor="rm")
    framed(im).save(ART/"travel-times.jpg",quality=90)


def world():
    land = Image.open(PRIVATE).convert("RGB").resize((2400,1800),Image.Resampling.LANCZOS)
    bx,by,bw,bh = BOX
    # What is in the game comes from the true map, small.
    im,per,at = reach_sheet()
    left = round(OVER*per)
    small = im.crop((left,0,im.width-left,im.height)).resize((bw,bh),Image.Resampling.LANCZOS)
    west,south,east,north = WALK["frame"]
    k = bh/HIGH
    m = np.asarray(Image.open(ROOT/"tools/penobay/walk.png").convert("L").resize((round((east-west)*k),round((north-south)*k)),Image.Resampling.BILINEAR))>127
    clear = np.zeros((1800,2400),bool)
    x,y = round(bx+west*k),round(by+(HIGH-north)*k)
    clear[y:y+m.shape[0],x:x+m.shape[1]] = m
    clear = ndimage.binary_closing(clear,iterations=14)
    blend = np.zeros((1800,2400))
    blend[by+8:by+bh-8,bx+8:bx+bw-8] = 1
    blend = ndimage.gaussian_filter(blend*np.clip(1-ndimage.distance_transform_edt(~clear)/34,0,1),4)[...,None]
    over = np.asarray(land).astype(float).copy()
    over[by:by+bh,bx:bx+bw] = np.asarray(small)
    base = Image.fromarray(np.uint8(np.asarray(land)*(1-blend)+over*blend))
    return base,clear


def world_sheet(base, clear, most, name):
    out = misted(base,veil(base.size,clear,60,5)*most)
    d = ImageDraw.Draw(out)
    x,y = bx_(1440),by_(3936)
    d.ellipse((x-7,y-7,x+7,y+7),fill=GOLD,outline=INK,width=2)
    words(out,(x-14,y+2),"Pebblewick",36,anchor="rm")
    words(out,(bx_(3300),by_(8900)-34),"The Penobay Reach",36,SEPIA)
    title(out,(1610,190),"The land so far",120)
    compass(out,(2170,1560),130)
    words(out,(1330,1120),"nobody has been here yet",44,(112,92,72),-6,halo=6)
    framed(out,72).save(ART/name,quality=90)


def bx_(e):
    return BOX[0]+e*BOX[3]/HIGH


def by_(n):
    return BOX[1]+(HIGH-n)*BOX[3]/HIGH


if __name__ == "__main__":
    wanted = sys.argv[1:] or ["reach","travel","times","world"]
    for sheet in (reach,travel,times):
        if sheet.__name__ in wanted:
            sheet()
    if "world" not in wanted:
        raise SystemExit
    if not PRIVATE.exists():
        raise SystemExit("private/land.jpg isn't here (the creator has it), so the world map wasn't drawn")
    base,clear = world()
    # Only what lies nearest shows through, and one far peak. The rest is
    # solid, so that no brightening of the picture brings out a coast.
    y,x = np.mgrid[0:1800,0:2400]
    near = np.exp(-(ndimage.distance_transform_edt(~clear)/150)**2)
    peak = np.exp(-(((x-1150)/120)**2+((y-1420)/95)**2))
    world_sheet(base,clear,1-.17*np.where(np.maximum(near,peak)>.04,np.maximum(near,peak),0),"concepts/maps/thrice-owed-world.jpg")
