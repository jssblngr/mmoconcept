"""Makes hairstyles: python3 tools/looks/hair_build.py human_m:1,7 elf_f ..."""
import sys, time
from hair_styles import *
from hair_styles_women import *
from hair_styles_peoples import *


def build(body, only=None):
    from hair_list import WEARS
    for style in only or WEARS[body]:
        t = time.time(); g = Groom(body, seed=style * 101 + 7)
        g.full |= style in FULL; fn = STYLES[style]; fn(g)
        info = g.finish(OUT / ("%s_%d.glb" % (body, style)))
        print("%s %2d %-14s %4d triangles, %4d points, %3.0f KB, top %.3f (%.1fs)" % (body, style, fn.__name__, info["tris"], info["verts"], info["kb"], info["top"], time.time() - t), flush=True)


if __name__ == "__main__":
    for a in sys.argv[1:]:
        body, _, only = a.partition(":")
        build(body, [int(x) for x in only.split(",")] if only else None)
