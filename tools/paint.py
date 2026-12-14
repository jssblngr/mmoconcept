"""Bake the approach and original cutout foliage. Run with Python from any directory."""
from pathlib import Path
from random import Random
from math import sin, cos, pi

import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "game/art"
N = 2048
rng = np.random.default_rng(262)
r = Random(262)
u = r.uniform


def wash(size):
    a = rng.normal(size=(size, size)).astype('f')
    return np.asarray(Image.fromarray(a).resize((N, N), Image.Resampling.BICUBIC))


def ramp(a):
    return np.clip(a, 0, 1)


def mix(a, b, t):
    return a + (b-a)*t[..., None]


def ground():
    # Orthographic paint coordinates in metres, increasing north.
    n, x = np.mgrid[:N, :N].astype('f')*48/N
    n += 4
    x -= 24
    big, mid, small, speck, grit = [wash(k) for k in (10, 38, 136, 530, N)]
    dry = ramp(.45+.22*big+.22*mid+.18*small+.14*speck)
    meadow = mix(np.array([48,64,39],'f'), np.array([145,130,61],'f'), dry)
    meadow *= (1+.09*small+.085*speck+.072*grit)[...,None]
    road = x+.24*np.sin(.43*n)+.13*mid+.07*small+.05*speck
    edge = abs(road)+.17*small+.1*speck+.07*grit+.18*mid
    earth = np.array([164,127,86],'f')*(1+.08*mid+.08*small+.09*speck+.08*grit)[...,None]
    # Warped courses of salvaged limestone. Round off corners, lift sunward lips.
    y = (n+.028*small+.012*speck+.006*grit+.06*mid)/.37
    row = np.floor(y).astype(int)
    a = (x+.042*small+.014*speck+.007*grit)/.49*rng.uniform(.83,1.18,160).astype('f')[row]+row*.51
    value = rng.normal(size=(160,160)).astype('f')[row,np.floor(a).astype(int)]
    dx, dy = abs(a%1-.5), abs(y%1-.5)
    d = .49-(dx**5+dy**5)**.2
    h = ramp((d+.02)*8)
    relief = np.gradient(h,axis=0)-np.gradient(h,axis=1)
    paving = mix(np.array([89,72,51],'f'),np.array([186,159,125],'f'),.32*ramp(d*24)+.68*h)
    paving *= (1+.11*value+.06*small+.07*speck+.057*grit+.28*relief)[...,None]
    survival = ramp((1.34-edge+.28*mid+.18*value+.17*small)*3)
    paint = mix(meadow, mix(earth,paving,survival),ramp((2.08-edge)*2))
    # Grounding washes around foundations, broken wall runs and tree root plates.
    # Keep broad pools of light down the route. Cool falloff beyond the ruined walls.
    shade = 1-.21*ramp((abs(x)+big+mid-4)/7)
    for cx,cy in [(3.6,36),(-3.6,45)]:
        opening = ramp((3.3-np.hypot(x-cx,n-cy)+.22*small)/2)
        paint = mix(paint, np.array([148,133,83],'f')*(1+.07*speck+.09*mid)[...,None], .63*opening)
    for cx, cy, radius in [(-8,19,3.2),(11,25,3.7),(-6,40,2.7),(6,9,2.6),
                           (-2.6,27,1.58),(2.6,27,1.58)]:
        shade *= 1-.58*ramp(1.32-np.hypot(x-cx,n-cy)/radius+.075*small)
    for lo, hi in [(27,33),(37,43),(47,48)]:
        shade *= 1-.56*ramp(1.28-np.hypot(abs(x)-7,n-np.clip(n,lo,hi))/1.65+.09*small)
    paint *= (shade*(1+.056*big+.033*mid))[...,None]
    Image.fromarray(np.clip(paint,0,255).astype('uint8')).save(OUT/'causeway.png')


def foliage():
    atlas = Image.new('RGBA',(1024,512))
    for tile in range(8):
        im = Image.new('RGBA',(256,256))
        pen = ImageDraw.Draw(im)

        def color(rgb, light):
            return tuple(max(0,min(255,int(c*light))) for c in rgb)

        def leaf(x,y,a,s,w,tint):
            vx,vy = cos(a)*s,sin(a)*s
            tip = (x+vx,y+vy)
            for side in (-1,1):
                pen.polygon([(x,y),(x+.42*vx-vy*w*side,y+.42*vy+vx*w*side),tip],
                            color(tint,1+.15*side))

        if tile < 4:
            for i in range(86):
                x = u(24,232)
                height = u(22,145)*(1-abs(x-128)/196)
                bend = (x-128)*.32+u(-36,36)
                base = u(191,253)
                tint = r.choice([(145,142,64),(181,151,65),(92,113,53)])
                pen.polygon([(x-4,base),(x+4,base),(x+bend*.32,base-height*.66)],
                            color(tint,.56))
                leaf(x,base-height*.36,-pi/2+bend/85,height*.72,.061,color(tint,u(.62,1.38)))
            if tile:
                for i in range(18):
                    x,y = u(29,227),u(30,141)
                    pen.line((128+u(-70,70),235,x,y),(110,124,42),3)
                    for j in range(3):
                        angle = j*2.4
                        if tile==2:
                            y -= 7
                        for k in range(5):
                            leaf(x,y,angle+k*1.257,u(7,15),.47,
                                 [(0,0,0),(255,246,185),(190,133,237),(255,190,23)][tile])
                        pen.ellipse((x-3,y-3,x+3,y+3),fill=(222,119,23))
                        if tile!=2:
                            break
        else:
            # Nested sprays, shaded at the collar, with individually split leaf planes.
            base = [(126,116,47),(76,93,47),(117,123,49),(54,76,46)][tile-4]
            for j in range(34):
                a = u(-pi,pi)
                dist = u(16,101)
                x,y = 128+dist*cos(a),134+dist*sin(a)*.77
                pen.line((128,160,x,y),(66,55,26),3)
                for k in range(22):
                    angle = u(-pi,pi)
                    size = u(8,23) if tile!=7 else u(12,32)
                    light = (.46+.57*j/34+.46*(130-y)/100)*u(.69,1.29)
                    leaf(x+u(-13,13),y+u(-12,12),angle,size,.31 if tile!=7 else .14,
                         color(base,light))
        atlas.paste(im,(tile%4*256,tile//4*256))
    atlas.save(OUT/'sprays.png')


if __name__ == '__main__':
    ground()
    foliage()
