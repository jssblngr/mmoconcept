#!/usr/bin/env python3
"""Model the animals into game/art/fauna. Names on the command line build
only those. Needs numpy, scikit-image, fast-simplification and Pillow.

    python3 tools/fauna/build.py [boar wolf ...]
    godot --headless --path game --import
"""
import sys
sys.dont_write_bytecode = True
import time
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0,str(Path(__file__).parent))
import species

OUT = Path(__file__).resolve().parents[2]/"game/art/fauna"


def make(name):
    begin = time.time()
    clay = species.ALL[name]()
    tris,verts,bones = clay.finish(OUT/f"{name}.glb")
    return f"{name:12s} {tris:5d} triangles {verts:5d} vertices {bones:3d} bones {time.time()-begin:4.1f} s"


def wave(size,rng,fx,fy,power):
    """Tileable noise: random waves up to fx by fy to a tile."""
    f = np.fft.fft2(rng.standard_normal((size,size)))
    y,x = np.meshgrid(np.fft.fftfreq(size,1/size),np.fft.fftfreq(size,1/size),indexing="ij")
    r = np.hypot(x/fx,y/fy)
    f *= np.exp(-(r**2))*np.where(r>0,np.maximum(r,.05)**-power,0)
    a = np.real(np.fft.ifft2(f))
    a = (a-a.mean())/a.std()
    return np.clip(.5+a*.21,0,1)


def coat():
    """R hair (long down the picture), G barbs of feathers, B pebbled hide,
    A broad mottling. One 256 px picture for every animal."""
    rng = np.random.default_rng(46)
    s = 256
    hair = np.clip(.6*wave(s,rng,60,7,.2)+.4*wave(s,rng,22,4,.2),0,1)
    y,x = np.mgrid[0:s,0:s]/s
    rows = 16
    v = y*rows
    u = x*rows/2+.5*(np.floor(v)%2)
    du = np.abs(u%1-.5)*2
    edge = (v%1)-(1-np.sqrt(np.clip(1-du*du,0,1)))*.6
    feather = np.clip(.35+.75*np.clip(edge%1,0,1)-.35*np.exp(-(du/.07)**2),0,1)*(.8+.2*np.sin((u*9+v*5)*np.pi*2))
    pts = rng.random((420,2))
    d = np.full((s,s,2),9.)
    for px,py in pts:
        q = np.hypot((x-px+.5)%1-.5,(y-py+.5)%1-.5)
        a = np.minimum(d[...,0],q)
        d[...,1] = np.where(q<d[...,0],d[...,0],np.minimum(d[...,1],q)); d[...,0] = a
    pebble = np.clip((d[...,1]-d[...,0])*34,0,1)**.6
    out = np.stack([hair,np.clip(feather,0,1),pebble,wave(s,rng,5,5,.3)],-1)
    Image.fromarray(np.round(out*255).astype(np.uint8)).save(OUT/"coat.png",optimize=True)


if __name__=="__main__":
    OUT.mkdir(parents=True,exist_ok=True)
    names = sys.argv[1:] or list(species.ALL)
    if not sys.argv[1:] or not (OUT/"coat.png").exists():
        coat()
    with ProcessPoolExecutor(2) as pool:
        for line in pool.map(make,names):
            print(line,flush=True)
