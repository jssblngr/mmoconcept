#!/usr/bin/env python3
"""Can everything be reached on foot? (0.48)

Paints the whole baked region at one metre to the pixel: ground, bridges, and
every trunk, rock and wall a traveller's body cannot pass. Then floods it from
the font at Pebblewick and names every den, resident, font and gate left dry.
Coarser than the feet in motion.gd, so a gap under about two metres may count
as closed. Reads only game/world/baked; needs NumPy and SciPy.

    python3 tools/penobay/reach.py
"""
import json
import re
import sys
from pathlib import Path

import numpy as np
from scipy.ndimage import label

BAKED = Path(__file__).resolve().parents[2]/"game"/"world"/"baked"
TILE = 192
BODY = .42                          # half the width of a traveller
FONT = (1440.0, 3936.0)
LETTERS = {c:i for i,c in enumerate("gecswxd")}
SHUT = {"w","x"}


def rows(packed):
    """192 rows from the north, runs such as 40g3w."""
    out = np.zeros((TILE,TILE),bool)          # True where the ground is open
    for j,row in enumerate(packed):
        i = 0
        for n,c in re.findall(r"(\d*)([a-z])",row):
            n = int(n or 1)
            out[j,i:i+n] = c not in SHUT
            i += n
    return out[::-1]                          # south first, like the world


def main():
    tiles = [json.loads(p.read_text()) for p in sorted(BAKED.glob("*_*.json"))]
    x0 = min(t["tile"][0] for t in tiles); y0 = min(t["tile"][1] for t in tiles)
    x1 = max(t["tile"][0] for t in tiles)+1; y1 = max(t["tile"][1] for t in tiles)+1
    open_ = np.zeros(((y1-y0)*TILE,(x1-x0)*TILE),bool)
    for t in tiles:
        a,b = (t["tile"][0]-x0)*TILE,(t["tile"][1]-y0)*TILE
        open_[b:b+TILE,a:a+TILE] = rows(t["ground"])
    solid = 0
    for t in tiles:
        for cx,cn,r in t["circles"]:
            solid += 1
            r += BODY
            u,v = cx-x0*TILE,cn-y0*TILE
            i0,i1,j0,j1 = int(u-r),int(u+r)+1,int(v-r),int(v+r)+1
            n,e = np.mgrid[max(j0,0):j1,max(i0,0):i1]+.5
            spot = open_[max(j0,0):j1,max(i0,0):i1]
            spot &= (e-u)[:spot.shape[0],:spot.shape[1]]**2+(n-v)[:spot.shape[0],:spot.shape[1]]**2>r*r
    parts,_ = label(open_)
    first = parts[int(FONT[1])-y0*TILE-6,int(FONT[0])-x0*TILE]
    assert first, "the font stands on open ground"
    # The hidden fords and tide paths (ways) join what the water keeps apart.
    joined = {first}
    size = np.bincount(parts.ravel())
    ways = [[w["a"],w["b"]] for t in tiles for w in t.get("ways",[])]
    # So do the doorways of the hive (0.49): in at one, out at the other.
    doors = {d["name"]:d for t in tiles for d in t.get("seams",[])}
    ways += [[d["at"],doors[d["to"]]["at"]] for d in doors.values()]
    for _ in ways:
        before = set(joined)
        for line in ways:
            ends = set()
            for x,n in (line[0],line[-1]):
                i,j = int(x)-x0*TILE,int(n)-y0*TILE
                ends |= set(np.unique(parts[max(j-14,0):j+15,max(i-14,0):i+15]))-{0}
            if ends&joined:
                joined |= {k for k in ends if size[k]>400}
        if joined==before:
            break
    home = np.isin(parts,list(joined))
    dry = []
    seen = 0
    for t in tiles:
        for group in ("dens","residents","fonts","gates","arrivals"):
            for m in t.get(group,[]):
                seen += 1
                i,j = int(m["at"][0])-x0*TILE,int(m["at"][1])-y0*TILE
                if not (home[max(j-5,0):j+6,max(i-5,0):i+6]).any():
                    dry.append(f"{group[:-1]} {m['name']} at {m['at'][0]:.0f}, {m['at'][1]:.0f} (on {np.bincount(parts[max(j-5,0):j+6,max(i-5,0):i+6].ravel())[1:].size and (parts==parts[j,i]).sum()} square metres of its own)")
    walked = int(home.sum())
    print(f"{len(tiles)} tiles, {solid} solid circles, {walked/1e6:.1f} square kilometres to walk, "
          f"{int(open_.sum())/1e6:.1f} open; {seen} markers, {len(dry)} out of reach")
    for line in dry:
        print("FAIL",line)
    return 1 if dry else 0


if __name__=="__main__":
    sys.exit(main())
