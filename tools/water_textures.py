"""Paint the one picture the water's surface needs (0.48): foam and clouds.

    python3 tools/water_textures.py

Writes game/art/foam.png, 512 px and seamless on every side. The channels are
separate greys, not a colour:

  red    foam as it lies on real water: a net of bubbles round open holes, the
         threads brightest. Raising how much shows fills the holes in.
  green  the fine froth inside thick foam
  blue   clouds, for the sky the water mirrors
  alpha  broad soft patches, for whatever should not be even

Red, blue and alpha are spread evenly from 0 to 1, so "more than .7" covers three
tenths of the picture. All original. Requires Pillow, numpy and scipy.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

N = 512
OUT = Path(__file__).resolve().parents[1]/"game"/"art"/"foam.png"
rng = np.random.default_rng(49)
row, col = np.mgrid[:N,:N].astype(float)


def even(a):
    """Spread the values evenly over 0 to 1."""
    order = np.argsort(a,axis=None)
    out = np.empty(a.size)
    out[order] = np.linspace(0,1,a.size)
    return out.reshape(a.shape)


def clouds(low, high, slope):
    """Seamless noise made of whole waves across the picture."""
    f = np.hypot(*np.meshgrid(np.fft.fftfreq(N)*N,np.fft.fftfreq(N)*N))
    size = np.where((f>=low)&(f<=high),np.maximum(f,1)**-slope,0)
    return np.real(np.fft.ifft2(size*np.exp(2j*np.pi*rng.random((N,N)))))


def bend(a, amount, low=1, high=9):
    """Push a picture about by soft noise, so that nothing in it is straight."""
    x,y = clouds(low,high,1.6),clouds(low,high,1.6)
    at = [row+amount*y/y.std(),col+amount*x/x.std()]
    return map_coordinates(a,at,order=1,mode="grid-wrap")


def bubbles(count, crowd):
    """0 in the middle of each hole, 1 on the walls between them."""
    # Holes of many sizes: some of the points stand in clusters.
    points = rng.random((count,2))
    near = points[rng.integers(0,count,int(count*crowd))]+rng.normal(0,.03,(int(count*crowd),2))
    points = np.concatenate([points,near])%1*N
    tree = cKDTree(points,boxsize=N)
    d,_ = tree.query(np.stack([row,col],-1).reshape(-1,2),k=2)
    wall = (d[:,1]-d[:,0])/np.maximum(d[:,1]+d[:,0],1e-6)
    return 1-wall.reshape(N,N)


wide = bend(bubbles(46,1.1),9)
middle = bend(bubbles(230,1.),5,2,16)
small = bend(bubbles(1300,.6),2,3,30)
patches = even(clouds(1,7,1.3))
web = wide**5*1.0+middle**5*(.35+.75*patches)+small**4*.34*(.3+patches)
web = even(gaussian_filter(web,.7,mode="wrap")+.55*patches)
froth = gaussian_filter(bend(bubbles(5200,.4),1,6,60)**2,.6,mode="wrap")
froth = np.clip((froth-froth.mean())/froth.std()*.2+.5+.16*(even(clouds(4,40,1.1))-.5),0,1)
# Heaped clouds: soft below, billowing where they are thick.
heap = clouds(2,90,1.55)
heap = even(heap/heap.std()-.45*np.abs(clouds(4,60,1.3)/clouds(4,60,1.3).std()))
picture = np.stack([web,froth,gaussian_filter(heap,1.,mode="wrap"),even(clouds(1,14,1.7))],-1)
Image.fromarray(np.round(picture*255).astype(np.uint8),"RGBA").save(OUT,optimize=True)
print("%s, %.0f KB" % (OUT.name,OUT.stat().st_size/1024))
