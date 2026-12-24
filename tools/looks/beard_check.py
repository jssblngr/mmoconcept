"""Does every beard sit on every face? python3 tools/looks/beard_check.py     (as beard_build.py)

For each beard on each of the five faces: how much of what should be seen has sunk into the skin. A tuft's root is meant to be a little inside, so only its middle and its tip count.
--bare leaves the faces' shapes off, to see that the measure can tell: then it must find plenty.
"""
import sys

import numpy as np

from beard_build import wears
from beard_chin import MEN, Chin
from beard_groom import Beard
from beard_styles import STYLES

DEEP = .002         # metres


def seen(part):
    """Which points of a piece should show: the middle and the tip of a tuft, and the middle of a knot of curls."""
    n = len(part[0])
    if n == 9:
        return np.arange(9) == 4
    if n % 3 == 0 and 12 <= n <= 30 and part[9].max() == 0:
        return np.arange(n) >= 6
    return np.zeros(n, bool)


def main(bodies):
    import bpy  # noqa: brings mathutils
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    worst = 0
    for body in bodies:
        c = Chin(body)
        skins = [BVHTree.FromPolygons(p.tolist(), t.tolist()) for p, t in c.heads]
        for n in wears(body):
            b = Beard(c, seed=n * 31 + 5)
            STYLES[n](b)
            # What finish() does with them.
            V = np.concatenate([p[0] for p in b.parts])
            lie = np.concatenate([p[8] for p in b.parts])
            tuft = np.concatenate([seen(p) for p in b.parts])
            assert tuft.sum() > 20, "nothing to measure"
            _, k = b.weigh(V, (.030, .150))
            row = []
            for f in range(1, 6):
                P = V + b.carried(V, f, np.where(np.isnan(lie), 1 - k, lie)) * ("--bare" not in sys.argv)
                near = [skins[f - 1].find_nearest(Vector(q)) for q in P[tuft]]
                d = np.array([(np.array(q) - np.array(h[0])) @ np.array(h[1]) if h[3] < .02 * c.size else 1 for q, h in zip(P[tuft], near)])
                row.append((d < -DEEP).mean() * 100)
            worst = max(worst, *row)
            print("%-10s %2d %-14s sunk: %s %%" % (body, n, STYLES[n].__name__, "  ".join("%4.1f" % q for q in row)), flush=True)
    print("worst %.1f %%" % worst)


if __name__ == "__main__":
    main([a for a in sys.argv[1:] if a in MEN] or MEN)
