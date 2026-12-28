"""A map of the deep Blackspruce as it is built, for whoever may know. SPOILERS.

    python3 tools/penobay/deep_map.py      docs/art/deep/map.jpg

Reads the painted ground of the tiles, the lie of the land and the baked list of dens.
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

import deep
import deep_places
import frontier

ROOT = Path(__file__).resolve().parents[2]
WORLD = ROOT/"game/world"
X0,N0,X1,N1 = 5440,3230,7600,5060
NAMES = {"stumps":"The last stumps","supper":"Eleven for supper","kneeling":"The kneeling company","noon":"The noon chapel","row":"The digger's row",
         "washing":"The washing","listening":"The listening wood","west":"The one who turned round","lanterns":"The last lantern","shelf":"Four on a log",
         "nook":"The stool","camp":"Four beds","end_n":"The sledge","end_s":"Supper again","stones_n":"Only stones","stones_s":"The tent"}


def main():
    ground = np.zeros((N1-N0,X1-X0,3),np.uint8)
    for gx in range(X0//192,X1//192+1):
        for gy in range(N0//192,N1//192+1):
            path = WORLD/f"tiles/{gx}_{gy}_ground.png"
            tile = np.asarray(Image.open(path).convert("RGB"))[::-1] if path.exists() else np.full((192,192,3),(60,55,50),np.uint8)
            x,n = gx*192,gy*192
            a,b,c,d = max(x,X0),min(x+192,X1),max(n,N0),min(n+192,N1)
            if a<b and c<d:
                ground[c-N0:d-N0,a-X0:b-X0] = tile[c-n:d-n,a-x:b-x]
    im = np.asarray(Image.open(WORLD/"relief.png").convert("RGB")).astype(float)[::-1]
    z = ((im[...,0]*256+im[...,1])*64/65535)[N0//8:N1//8+1,X0//8:X1//8+1]
    z = np.asarray(Image.fromarray(np.float32(z)).resize((X1-X0,N1-N0),Image.Resampling.BICUBIC))
    gn,gx_ = np.gradient(z)
    lit = np.clip(1+(gx_-gn)*-.9,.5,1.6)[...,None]
    n,x = np.mgrid[N0:N1,X0:X1]
    far = deep.depth(x,n)
    dark = deep.ease(400,1000,far)[...,None]
    pale = (deep.ease(6880,6990,x)*(far>0))[...,None]
    g = ground.astype(float)
    turf = (g[...,1]>g[...,0]*1.15)[...,None]
    earth = (g[...,0]>120)[...,None]&(g[...,2]<90)[...,None]
    wood = np.array((74,104,58.))*(1-dark)+np.array((38,56,44.))*dark
    wood = wood*(1-pale)+np.array((132,140,140.))*pale
    rock = np.array((104,99,90.))*(1-.35*dark)
    out = np.where(turf,wood,np.where(earth,np.array((150,108,70.))*(1-.35*dark),rock))
    chart = Image.fromarray(np.uint8(np.clip(out*lit,0,255)[::-1]))
    d = ImageDraw.Draw(chart,"RGBA")
    at = lambda x,n: (x-X0,N1-n)
    for q in json.loads((WORLD/"baked/index.json").read_text())["dens"]:
        px = at(*q["at"])
        if not (X0<q["at"][0]<X1 and N0<q["at"][1]<N1):
            continue
        if q["creature"]=="grafted":
            d.ellipse((px[0]-5,px[1]-5,px[0]+5,px[1]+5),fill=(190,60,50,255),outline=(20,10,10,255))
        elif q["creature"]=="wisp":
            d.ellipse((px[0]-3,px[1]-3,px[0]+3,px[1]+3),fill=(255,240,170,255))
    font = lambda size: ImageFont.load_default(size)
    def say(px,words,size=25,anchor="mm",fill=(255,246,220)):
        d.text(px,words,font=font(size),fill=fill,stroke_width=4,stroke_fill=(20,18,14),anchor=anchor)
    for _,cx,cn,wide,_,_ in deep_places.CURTAINS:
        a,b = at(cx-wide/2,cn),at(cx+wide/2,cn)
        d.line((*a,*b),fill=(255,255,255,255),width=7)
    for k,(name,(px,pn,_)) in enumerate(deep.CLEARINGS.items()):
        p = at(px,pn)
        d.ellipse((p[0]-8,p[1]-8,p[0]+8,p[1]+8),outline=(255,226,150,255),width=4)
        say((p[0],p[1]-22),NAMES[name])
    say(at(*frontier.ROSTOCK),"Fort Rostock",30)
    say(at(6990,4640),"The white belt",28)
    for words,x,n in (("The Narrow One",7270,4960),("The Easy One",7440,4060),("The Long One",7330,3380)):
        say(at(x,n),words,28)
    y = N1-N0-40
    d.rectangle((60,y,560,y+8),fill=(255,246,220,255))
    say((310,y-20),"500 m, about 1 1/4 minutes at a run",22)
    say((640,y-4),"red: stones    yellow: lost lights    white: curtains of threads",22,"lm")
    to = ROOT/"docs/art/deep/map.jpg"
    to.parent.mkdir(parents=True,exist_ok=True)
    chart.resize(((X1-X0)*4//5,(N1-N0)*4//5),Image.Resampling.LANCZOS).save(to,quality=88)
    print(to)


if __name__=="__main__":
    main()
