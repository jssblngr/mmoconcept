"""What a bare neck has to know of the faces that came after the first five.

    python3 tools/looks/later_faces.py [human_m ...]           # --check: only says how well the first five come out of it

The plain bodies (under.py), helmets (wear_head.py), collars and beards were fitted to the first five heads of each body. A later
one is made to lie within what those five do, so none of that is made again. What is its own is how its painted throat is coloured,
which the neck under it takes on (game/under.gd): one more entry in "tones" and "meets" of game/art/painted/under/<body>.json. The
entries of the first five are left as they are, and later ones are measured against the middle of those five, as they were.
The Halfling woman also has a picture of each face with her new neck (NECKS in game/face.gd), worn under clothes.
Run it after the faces are in game/art/painted/faces. The beards: beard_build.py. The Minou under a helmet: SKULL in game/headgear.gd.
"""
import json
import sys
from types import SimpleNamespace

import cv2
import numpy as np
from scipy import ndimage

import under
import under_hide
import under_neck
from gear import spread
from gear_mend import NECKS, even_necks, surfaces
from lib import A
from under_neck import EVERY, polar, smooth, thick

FIRST = 5
names = json.loads((A.parents[1] / "data/guises.json").read_text())["faces"]
close_ = lambda r: np.r_[r, r[0]]
r_ = lambda v: np.round(v, 4).tolist()


def seam(body):
    was = json.loads((under.OUT / (body + ".json")).read_text())
    line = np.array(was["line"])
    return was, (EVERY, close_(line), lambda y: (was["x"], was["z"])), SimpleNamespace(k=was["size"], x=was["x"], z=was["z"])


def skinned(body, faces):
    """tones and meets, for the ten bodies with human anatomy."""
    was, line, heads = seam(body)
    # The Halfling woman's body was made before the game set her head lower (NECKS in gear_mend.py), so hers are read where they were.
    if body in under_neck.NECKS:
        under_neck.NECKS[body] = {**under_neck.NECKS[body], "low": 0}
    own = under.tones(body, heads, line, np.array(was["reach"]), faces)
    tone = np.array(under.SKIN[body])
    # The middle as it was when the body was made: a Dwarf's picture has been touched up since.
    middle = under.raw_ratio(np.median(np.reshape(was["meets"][:FIRST], (FIRST, -1, 3)), 0), tone)
    beside = np.array([under.raw_ratio(q[::3], tone) / middle for q in own])
    return [r_(q.ravel()) for q in beside], [r_(q[::3].ravel()) for q in own]


def furred(body, faces):
    """How light each head is where the body meets it, against the first five: hide and fur (under_hide.py paint)."""
    was, line, _ = seam(body)
    fur, k = body.startswith("fen"), was["size"]
    top = under_hide.Heads(body, line)
    p, t = surfaces(under.OUT / (body + ".glb"))[0][:2]
    q = thick(p, t[(p[t][..., 1] > line[1].min() - .12).all(1)], 60)
    turn, far = polar(q, line[2])
    down = np.interp(turn, EVERY, line[1]) - q[:, 1]
    near = (down > 0) & (down < (.0375 if fur else .018)) & (far < .16 * k)
    q, turn, down = q[near], turn[near], down[near]
    each = []
    for f in faces:
        looks = top.read(cv2.imread(str(A / "faces" / ("%s_%d_look.png" % (body, f))), -1)[..., 3], q) / 255
        theirs = 1 + (looks - .5) * 1.25 if fur else looks * 2
        ring = np.array([np.median(theirs[i]) if (i := (abs((turn - a + 180) % 360 - 180) < 14) & (down < .012)).sum() > 20 else np.nan for a in range(-180, 180, 15)])
        ok = np.isfinite(ring)
        each.append(ndimage.gaussian_filter1d(np.interp(np.arange(24), np.nonzero(ok)[0], ring[ok], period=24), 1., mode="wrap"))
    ring = np.mean(each[:FIRST], 0)
    return [r_(np.repeat(np.clip(e / ring, .6, 1.5), 3)) for e in each], None


def main(bodies, check):
    for body in bodies:
        faces = range(1, FIRST + 1 if check else len(names[body]) + 1)
        tones, meets = (furred if body in under.BEASTS else skinned)(body, faces)
        path = under.OUT / (body + ".json")
        was = json.loads(path.read_text())
        off = [np.abs(np.array(new[:FIRST]) - np.array(was[n][:FIRST])).max() for n, new in (("tones", tones), ("meets", meets)) if new]
        print("%-10s the first five are within %s of what is kept" % (body, " and ".join("%.4f" % o for o in off)), flush=True)
        if check:
            continue
        for n, new in (("tones", tones), ("meets", meets)):
            if new:
                was[n] = was[n][:FIRST] + new[FIRST:]
        path.write_text(json.dumps(was, separators=(",", ":")) + "\n")
        if body in NECKS:
            even_necks(body, spread, range(FIRST + 1, len(names[body]) + 1))


if __name__ == "__main__":
    main([a for a in sys.argv[1:] if a != "--check"] or list(names), "--check" in sys.argv)
