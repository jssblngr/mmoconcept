"""Draw the regional comparison from the checked-in Godot data (no generator).
Run after the bake. Requires numpy, scipy, Pillow and DejaVu fonts.
"""
import json
import re
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
WORLD = ROOT / "game/world"
ART = ROOT / "docs/art"
INDEX = json.loads((WORLD/"baked/index.json").read_text())
PAPER = "#fff1ce"
INK = "#152e32"
GOLD = "#ffcf65"
SCALE = 1248 / 8448


def font(size, serif=False):
    return ImageFont.truetype("DejaVuSerif-Bold.ttf" if serif else "DejaVuSans-Bold.ttf",size)


def read():
    # 4 m base. Replace the authored area with the server's own RLE ground.
    raw = np.asarray(Image.open(WORLD/"macro_ground.png"))
    base = np.zeros(raw.shape[:2],np.uint8)
    for i,r in enumerate([90,140,160,230,40,60]):
        base[raw[:,:,0]==r] = i
    active = np.zeros_like(base)
    props = []
    for x,y in INDEX["tiles"]:
        stem = f"{x}_{y}"
        data = json.loads((WORLD/f"baked/{stem}.json").read_text())
        tile = np.array([[k for count,letter in re.findall(r"(\d*)([gecswxd])",row)
                          for k in ["gecswxd".index(letter)]*int(count or 1)]
                         for row in data["ground"]],np.uint8)
        assert tile.shape==(192,192)
        j,i = (43-y)*48,x*48
        active[j:j+48,i:i+48]=1
        base[j:j+48,i:i+48]=tile[2::4,2::4]
        scene = (WORLD/f"tiles/{stem}.tscn").read_text()
        ids = {key:cat for cat,key in re.findall(r'path="res://props/(trees|buildings)/[^"]+" id="([^"]+)"',scene)}
        for key,t in re.findall(r'instance=ExtResource\("([^"]+)"\)\]\ntransform = Transform3D\(([^)]+)',scene):
            if key in ids:
                u,_,v = map(float,t.split(",")[-3:])
                props.append((x*192+u,y*192-v,ids[key]))
    return base,active,props


def relief(base):
    # Colour and shade are cartographic. Depth tint shows distance to land.
    h = np.asarray(Image.open(WORLD/"relief.png")).astype(float)
    z = (256*h[:,:,0]+h[:,:,1])*64/65535
    z = np.asarray(Image.fromarray(z.astype("f")).resize((1728,2112),Image.Resampling.BICUBIC))
    dy,dx = np.gradient(gaussian_filter(z,1.8))
    light = np.clip((dx+dy)*.47,-.28,.29)
    low = np.array([143,166,99])
    high = np.array([212,190,132])
    rgb = low+(high-low)*np.minimum(1,z[:,:,None]/34)
    rgb[base==1]=[202,149,82]
    # Crop colour follows the actual planting mask. Integrate over the 4 m
    # sample to avoid beating against the six metre spacing of the rows.
    field = np.asarray(Image.open(WORLD/"crops.png"))
    field = field.reshape(576,4,240,4).max(axis=(1,3))
    belt = rgb[864:1440,288:528]
    for i,col in enumerate([[227,187,92],[193,178,90],[200,142,69]],1):
        belt[field==i] = col
    rgb[base==2]=[165,143,108]
    rgb[base==3]=[230,204,152]
    rgb[base==5]=[112,101,83]
    rgb[base==6]=[109,72,35]
    rgb *= 1+light[:,:,None]
    sea = base==4
    distance = distance_transform_edt(sea)
    edge = np.exp(-distance/18)+.24*np.exp(-distance/2)
    rgb[sea] = [39,94,118]+edge[sea,None]*[80,89,70]
    rgb[(distance>0)&(distance<=1)]=[190,217,185]
    rgb += np.random.default_rng(42).normal(0,3.1,z.shape)[:,:,None]
    return rgb


def chart(base,active,props,detail):
    if detail:
        x0,north,step,w,h = 0,6624,2,1450,2500
    else:
        x0,north,step,w,h = 0,8448,1/SCALE,round(6912*SCALE),1248
    def loc(x,n):
        return (round((x-x0)/step),round((north-n)/step))
    rgb = relief(base)
    rgb[active==0] = rgb[active==0]*.58+[6,14,18]
    im = Image.fromarray(np.clip(rgb,0,255).astype('uint8'))
    im = im.crop((0,(8448-north)//4,round(w*step/4),round((8448-north+h*step)/4)))
    im = im.resize((w,h),Image.Resampling.LANCZOS)
    d = ImageDraw.Draw(im)
    # Small tree symbols follow actual prop positions. Exaggerate the crowns
    # and cottage roofs enough to remain visible at the regional scale.
    for x,y,cat in sorted(props,key=lambda p:-p[1]):
        u,v = loc(x,y)
        if cat=="trees":
            r = 3 if detail else 1
            d.ellipse((u-r,v-r,u+r,v+r),fill="#3a623c")
            if detail:
                d.ellipse((u-2,v-3,u+1,v),fill="#678440")
        else:
            r = 4 if detail else 2
            d.rectangle((u-r,v-r,u+r,v+r),fill="#984830",outline="#402e22")
    keys = set(map(tuple,INDEX["tiles"]))
    for x,y in keys:
        for a,b in [(0,1),(0,-1),(1,0),(-1,0)]:
            if (x+a,y+b) not in keys:
                start = loc(192*(x+max(a,0)),192*(y+max(b,0)))
                end = loc(192*(x+1+min(a,0)),192*(y+1+min(b,0)))
                d.line([start,end],fill=GOLD,width=3 if detail else 2)
    def label(name,x,y,size=17,water=False):
        d.text(loc(x,y),name,font=font(round(size*(1.55 if detail else 1)),water),
               fill="#c5f4f7" if water else PAPER,stroke_width=3 if detail else 2,
               stroke_fill=INK,anchor="mm")
    def mark(text,at,offset):
        u,v = loc(*at)
        a,b = loc(*offset)
        r = 7 if detail else 5
        d.line([(u,v),(a,b)],fill=INK,width=4)
        d.line([(u,v),(a,b)],fill=PAPER,width=2)
        d.ellipse((u-r,v-r,u+r,v+r),fill=GOLD,outline=INK,width=2)
        d.text((a-6 if a<u else a+6,b),text,font=font(28 if detail else 16),
               fill=PAPER,stroke_fill=INK,stroke_width=3 if detail else 2,
               anchor="rm" if a<u else "lm")
    marks = {r["name"]:r["at"] for r in INDEX["regions"]}
    if detail:
        for den in INDEX["dens"]:
            u,v=loc(*den["at"])
            d.ellipse((u-5,v-5,u+5,v+5),fill="#ff914b",outline=INK,width=2)
        for way in INDEX["ways"]:
            d.line([loc(*way["a"]),loc(*way["b"])],fill="#ebafff",width=7)
        mark("Oda’s circle", (1460,5260), (1060,5360))
        mark("Redjaw", marks["RegNorthFarmsBurrows"], (1910,4860))
        mark("Hidden crack", (1846,2946), (1650,2790))
        mark("WendFord", (2039,3720), (2230,3550))
        mark("East gate",(2406,3900),(2470,4050))
        mark("NE gate",(2305,5060),(2420,5160))
        mark("SE gate",(2358,2668),(2430,2580))
        label("Aroo’s River",2120,5560,18,True)
        label("North Beach",525,4800,17,True)
        label("South Beach",520,3170,17,True)
    else:
        label("Longreach",5680,7570,16,True)
        label("Cedarhearth",3860,6740)
        label("Fort Rostock",5350,3840)
        label("Tamarak",4280,1640)
        label("Saint Jonn’s River",5210,4960,16,True)
        label("Aroo’s River",3180,4900,17,True)
        label("The Blackspruce",6000,2850,15)
    mark("Moonpool Basin", (1440,6100), (1670,6430))
    mark("North Farms",marks["RegNorthFarms"], (1910,4430))
    mark("Pebblewick",INDEX["fonts"][0]["at"], (1080,3820))
    mark("South Farms",marks["RegSouthFarms"], (1480,3160))
    mark("Smuggler’s Rest",marks["RegSmugglersRest"], (1150,2200))
    mark("Ebbrock",marks["RegEbbrock"], (745,1900))
    return im


def sheet(left,right,title,subtitle,scale,dest):
    w,h = left.width+right.width+60,right.height
    image = Image.new("RGB",(w,h+204),INK)
    image.paste(left,(24,106))
    image.paste(right,(36+left.width,106))
    d = ImageDraw.Draw(image)
    d.text((24,15),"The Penobay Reach",font=font(37,True),fill=PAPER)
    d.text((24,70),"CONCEPT   /   REGIONAL PAINTING",font=font(17),fill="#a3c9be")
    d.text((36+left.width,70),title,font=font(17),fill=GOLD)
    d.text((w-24,29),"STAGE  1     /     236  TILES     /     NORTH  ↑",font=font(16),fill=PAPER,anchor="ra")
    d.text((24,h+126),subtitle,font=font(18),fill=PAPER)
    d.text((24,h+163),"Gold boundary   ·   Authored tiles     /     Dimmed   ·   Distant terrain only     /     Map "+INDEX["digest"][:12],font=font(15),fill="#a3c9be")
    length = round(1000*scale)
    x = w-length-34
    y = h+166
    d.line([(x,y-7),(x,y),(x+length,y),(x+length,y-7)],fill=PAPER,width=3)
    d.text((x+length//2,y-12),"1 km",font=font(17),anchor="mb",fill=PAPER)
    image.save(ART/dest,quality=94,subsampling=0)


if __name__=="__main__":
    data = read()
    ref = Image.open(ART/"concepts/maps/penobay-reach.png").convert("RGB")
    sheet(ref,chart(*data,False),"GAME   /   FULL REGIONAL CANVAS",
          "6,912 × 8,448 m     •     Shaded relief, ground, trees and buildings from the game files",
          SCALE,"penobay-comparison.jpg")
    crop = ref.crop((43,302,466,1030)).resize((1453,2500),Image.Resampling.LANCZOS)
    sheet(crop,chart(*data,True),"GAME   /   WESTERN REACH",
          "Orange dots   ·   Dens     /     Lilac   ·   Concealed crossings     /     Tree crowns and roofs enlarged for legibility",
          .5,"penobay-west.jpg")
