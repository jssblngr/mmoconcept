"""The white threads of the deep Blackspruce, drawn by sum: game/art/deep/threads.png.

    python3 tools/penobay/deep_art.py

Four squares side by side: threads on bark, threads over the ground, a sheet hung from
trunk to trunk, and a heavy curtain. Red is how white, alpha where there is any.
Original work of this project. Requires Pillow and numpy.
"""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2]/"game/art/deep/threads.png"
S = 512
K = 2          # drawn larger, then brought down


def sheet():
    return Image.new("L",(S*K,S*K))


def thread(draw, x, y, angle, long, wide, dice, wander=.35, forks=.05, pull=None, depth=0):
    while long>0:
        step = 9*K
        nx,ny = x+math.cos(angle)*step,y+math.sin(angle)*step
        draw.line((x,y,nx,ny),fill=int(dice.uniform(170,255)),width=max(1,round(wide)))
        x,y = nx,ny
        angle += dice.uniform(-wander,wander)
        if pull is not None:
            angle += (pull-angle)*.12
        wide = max(1,wide*.985)
        long -= step
        if depth<4 and dice.random()<forks:
            thread(draw,x,y,angle+dice.choice((-1,1))*dice.uniform(.4,1.0),long*.6,wide*.75,dice,wander,forks,pull,depth+1)


def bark():
    im,dice = sheet(),random.Random(1)
    d = ImageDraw.Draw(im)
    for _ in range(34):       # up out of the ground, spreading
        thread(d,dice.uniform(.12,.88)*S*K,S*K*1.0,-math.pi/2+dice.uniform(-.3,.3),dice.uniform(.25,.95)*S*K*dice.uniform(.5,1),dice.uniform(2,6),dice,.30,.09,-math.pi/2)
    for _ in range(40):       # and across
        y = dice.betavariate(2,1.4)*S*K
        thread(d,dice.uniform(.05,.8)*S*K,y,dice.uniform(-.4,.4),dice.uniform(.1,.35)*S*K,dice.uniform(1.5,3),dice,.25,.05)
    return im


def ground():
    im,dice = sheet(),random.Random(2)
    d = ImageDraw.Draw(im)
    for _ in range(46):       # out from the left edge's middle, where the trunk stands
        a = dice.uniform(-1.35,1.35)
        thread(d,0,S*K*.5+a*20,a,dice.uniform(.4,1.05)*S*K,dice.uniform(2.5,7),dice,.28,.11,a)
    return im


def linen(seed, ropes, fine):
    im,dice = sheet(),random.Random(seed)
    d = ImageDraw.Draw(im)
    for k in range(ropes):    # slung from side to side
        a,b = dice.uniform(0,.9)*S*K,dice.uniform(0,.9)*S*K
        if k<4:
            a = b = 6+k*9
        sag = dice.uniform(.02,.28)*S*K
        pts = [(t/24*S*K,a+(b-a)*t/24+sag*4*(t/24)*(1-t/24)+dice.uniform(-3,3)) for t in range(25)]
        d.line(pts,fill=int(dice.uniform(180,255)),width=dice.choice((2,3,4,6) if k>=4 else (6,7,8)),joint="curve")
    for _ in range(fine):     # hanging down
        x = dice.uniform(0,1)*S*K
        y = dice.uniform(0,.6)*S*K
        thread(d,x,y,math.pi/2,dice.uniform(.1,.62)*S*K,dice.uniform(1.4,3.6),dice,.13,.05,math.pi/2)
    return im


def main():
    squares = [bark(),ground(),linen(3,30,90),linen(4,46,230)]
    out = Image.new("RGBA",(S*4,S))
    for k,im in enumerate(squares):
        haze = im.filter(ImageFilter.GaussianBlur(5*K))
        a = np.asarray(im,float)+np.asarray(haze,float)*(.55 if k<3 else .95)
        a = Image.fromarray(np.uint8(np.clip(a,0,255))).resize((S,S),Image.Resampling.LANCZOS)
        white = Image.fromarray(np.uint8(np.clip(np.asarray(a.filter(ImageFilter.GaussianBlur(2)),float)*.45+150,0,255)))
        out.paste(Image.merge("RGBA",(white,white,white,a)),(k*S,0))
    # Threads run out of a square's edges into nothing, not into its neighbour.
    px = np.asarray(out).copy()
    for k in range(4):
        px[:,k*S:(k*S+2),3] = px[:,(k+1)*S-2:(k+1)*S,3] = 0
    OUT.parent.mkdir(exist_ok=True)
    Image.fromarray(px).save(OUT,optimize=True)
    print(OUT.name,OUT.stat().st_size//1024,"KB")


if __name__=="__main__":
    main()
