"""Makes beards: python3 tools/looks/beard_build.py dwarf_m:7,9 human_m ...     (needs numpy, scipy, Pillow, numba and bpy)

Reads who wears what from game/beard.gd. Then import: godot --headless --path game --import
"""
import re
import sys
import time

from beard_chin import MEN, ROOT, Chin
from beard_groom import OUT, Beard
from beard_styles import STYLES


def wears(body):
    text = (ROOT / "game/beard.gd").read_text()
    return [int(n) for n, who in re.findall(r'^\t(\d+): \{.*"bodies": (\w+)', text, re.M) if int(n) in STYLES and (who == "MEN" or body == "dwarf_m")]


def build(body, only=None):
    chin = Chin(body)
    for n in only or wears(body):
        t = time.time()
        b = Beard(chin, seed=n * 31 + 5)
        more = STYLES[n](b) or {}
        got = b.finish(OUT / ("%s_%d.glb" % (body, n)), **more)
        print("%-10s %2d %-14s %4d triangles, %4d points, %3.0f KB, ends %.0f cm below the chin, %.0f cm wide (%.1fs)" % (body, n, STYLES[n].__name__, got["tris"], got["verts"], got["kb"], got["low"] * 100, got["wide"] * 100, time.time() - t), flush=True)


if __name__ == "__main__":
    for a in sys.argv[1:] or MEN:
        body, _, only = a.partition(":")
        build(body, [int(x) for x in only.split(",")] if only else None)
