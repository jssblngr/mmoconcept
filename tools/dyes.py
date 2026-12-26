"""Five dyes and what comes of dipping cloth in them: a trial for docs/clothing.md, nothing the game uses.

    python3 tools/dyes.py madder madder woad ...      the colour after each dip
    python3 tools/dyes.py search                      the fewest dips to black, for somebody who knows the recipe

Dye takes light away. Each dip soaks in less than the one before, because the cloth fills up. So no dip can make
anything lighter, the first ones say most about the colour, and a mistake can hardly be put right later.
"""
import sys
from itertools import combinations_with_replacement
from math import exp, log

LINEN = (0.918, 0.851, 0.682)
# What each does to linen at full strength, about three dips.
DYES = {"madder": "c8391e", "gale": "ecc834", "woad": "2966b5", "hemlock": "95643c", "whelk": "7a2a86"}
FULL = 3.3          # how much a cloth can ever hold, in full strengths
TAKES = .11         # how much of the room left one dip fills
BLACK = .09         # as dark as this, and as grey, is called black


def takes(name):
    return [-log(int(DYES[name][i:i + 2], 16) / 255 / LINEN[i // 2]) if int(DYES[name][i:i + 2], 16) / 255 < LINEN[i // 2] else 0 for i in (0, 2, 4)]


SOAK = {k: takes(k) for k in DYES}


def dipped(dips):
    held, room = [0, 0, 0], FULL
    for d in dips:
        a = room * TAKES
        room -= a
        held = [h + a * s for h, s in zip(held, SOAK[d])]
    return [c * exp(-h) for c, h in zip(LINEN, held)]


def hexed(c):
    return "%02x%02x%02x" % tuple(round(255 * x) for x in c)


def black(c):
    return max(c) < BLACK


if __name__ == "__main__":
    if sys.argv[1:] == ["search"]:
        for n in range(6, 19):
            # In turn, so that no dye has all the early dips.
            good = []
            for mix in combinations_with_replacement(DYES, n) :
                left, order = {k: mix.count(k) for k in DYES}, []
                while len(order) < n:
                    k = max(left, key=lambda k: left[k] / max(mix.count(k), 1))
                    left[k] -= 1
                    order.append(k)
                good.append((max(dipped(order)), {k: mix.count(k) for k in DYES if mix.count(k)}))
            if good:
                best = min(good, key=lambda g: g[0])
                print(n, "%.3f" % best[0], best[1], "BLACK" if best[0] < BLACK else "")
        for name, ring in (("three in turn", ["woad", "madder", "gale"]), ("woad and hemlock in turn", ["woad", "hemlock"]), ("woad alone", ["woad"]), ("all five in turn", list(DYES))):
            n = next((n for n in range(1, 200) if black(dipped([ring[i % len(ring)] for i in range(n)]))), None)
            print(name, n)
    else:
        for i in range(1, len(sys.argv)):
            print(i, sys.argv[i], hexed(dipped(sys.argv[1:i + 1])))
