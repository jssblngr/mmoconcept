"""The eight markings on a Thoom's new head: one small grey picture each, shared by the five faces of a body.

    python3 tools/looks/thoom_marks.py [thoom_f thoom_m]      # writes game/art/painted/faces/<body>_face_<pattern>.jpg

They are the painted body's own markings (patterns.py thoom) carried on: the same sizes in metres, the same wandering, drawn
from where a place is on the figure. Dark for a marking, mid grey for the hide, white for its pale parts. A face alone knows
its own eyes and mouth, so here they are drawn for the common head and kept a little clear of the lids.
"""
import sys

import cv2
import numpy as np
from scipy.spatial import cKDTree

import thoom_mesh as M
from face_field import Dots
from patterns import MARKS, lay, noise, scatter, smooth
from thoom_build import OUT, body_of, fine_uv, person
from thoom_shape import Form, step
from thoom_skin import Places

SMALL = 512


def tones(name_or_body, k, only=None):
    """Every marking, at places k (thoom_skin.Places on the common head), 0 marking to .5 hide to 1 pale."""
    who, body = person(name_or_body + "_1")
    scale = body.get("size", 1.0) * .01
    c = k.c
    p = c * np.array([-1, 1, -1]) * scale + np.array(body["at"])          # on the resting figure, in metres
    cm = c * scale / .01                                                   # centimetres as large as they are on the figure
    x, y, z = c.T
    a = np.abs(x)
    wobble, big = noise(p, .016, 31), noise(p, .05, 32)
    lid = step(k.past, .15, .7) + (k.off > 2.5) * 1.0
    lid = np.clip(np.where(k.off < 2.5, step(k.past, .15, .7), 1), 0, 1)
    under = step(k.F.parting(z) - y + .25 * wobble, .2, 2.4) * step(z, -1.5, 5)       # the jaw below the lips
    throat = step(-y, 12.5, 15.5) * step(z, -2.2, 1.0)
    belly = np.maximum(under, throat) * .48
    base = .5 + .5 * belly
    r = np.random.default_rng(3)

    def spots(gap, size, seed, spread_=.35, soft=.18, thin=None):
        s = cKDTree(scatter(p, gap, seed))
        d, i = s.query(p, workers=-1)
        q = size * np.clip(1 + spread_ * np.random.default_rng(seed).standard_normal(s.n), .45, 1.9)[i]
        return smooth(1 + soft, 1 - soft, d / q + .20 * wobble), d / q

    out = {}
    want = lambda n: only is None or n in only
    if want("plain"):
        out["plain"] = base
    if want("bands"):
        ahead = (cm[:, 2] * -1 + .55 * cm[:, 1]) / 3.6 + .5            # so that no band ends as a patch on the tip of the nose
        behind = (cm[:, 1] + .7 * cm[:, 2]) / 4.0
        over = behind + (ahead - behind) * step(z, -3, 7) + .28 * big
        line = np.abs((over % 1) - .5) * 2
        out["bands"] = lay(base, .0, smooth(.52, .66, line + .08 * wobble) * lid * (1 - belly))
    if want("speckles"):
        s, _ = spots(.0125, .0040, 33)
        out["speckles"] = lay(base, .0, s * lid)
    if only and "scholar" in only:
        # The painted woman's own: large dark leaves over the crown to both sides of the crest, and down the neck.
        s, d = spots(.0265, .0100, 51, .45, .13)
        t, _ = spots(.0135, .0042, 54, .5, .16)
        crown = step(y + .30 * a, 3.6, 5.2) * step(a, .7, 1.6) * (1 - step(z, 8.5, 11.5))
        neck = step(k.ring, 36, 43) * step(-z, -3.0, -.5)
        where = np.maximum(crown, neck) * step(noise(c, 4.5, 52), -.75, -.35)
        out["scholar"] = lay(base, .0, np.maximum(s * step(noise(p, .0060, 53), -1.3, -.8), .8 * t * step(noise(c, 3.0, 55), -.1, .3)) * where * .94)
    if only and "sailor" in only:
        # The painted man's: smaller ones, thinly scattered over the crown, the nape and the sides of the neck.
        s, d = spots(.0290, .0088, 61, .55, .13)
        t, _ = spots(.0210, .0036, 62, .5, .16)
        where = np.maximum(step(y + .25 * a, 4.5, 6.5) * (1 - step(z, 9, 12)), step(k.ring, 32, 40) * step(-z, -2.0, .5))
        out["sailor"] = lay(base, .0, np.maximum(s, .75 * t * step(noise(c, 3.0, 63), -.2, .2)) * where * .90)
    if want("blotches"):
        m = noise(p, .052, 35) + .3 * noise(p, .018, 36)
        out["blotches"] = lay(lay(base, .0, smooth(.12, .22, m) * lid * (1 - belly)), 1.0, smooth(.05, .09, m) * smooth(.19, .15, m) * lid * .8)
    if want("stripe"):
        # Down the ridge of the snout, over the crown and the nape; two finer ones from each eye back to the neck.
        w = .25 * wobble
        wide = np.interp(k.ring, [0, 8, 30, 60], [.6, 1.7, 2.5, 2.0])
        top = step(M.CORNER * .8 - k.line, 0, 3)
        t = lay(base, 1.0, smooth(wide + 1.5, wide + 1.1, a + w) * smooth(wide + .1, wide + .4, a + w) * top * lid)
        t = lay(t, .0, smooth(wide + .2, wide - .2, a + w) * top)
        side = np.abs(k.line - np.interp(k.ring, [26, 36, 60], [13.5, 16, 17]) + .7 * wobble)
        t = lay(t, .0, smooth(1.5, .9, side) * step(k.ring, 27, 32) * lid)
        out["stripe"] = lay(t, 1.0, smooth(2.6, 2.2, side) * smooth(1.6, 1.9, side) * step(k.ring, 27, 32) * lid * .9)
    if want("net"):
        s = cKDTree(scatter(p, .024, 41))
        d, _ = s.query(p + .004 * np.stack([noise(p, .02, i) for i in (42, 43, 44)], 1), k=2, workers=-1)
        out["net"] = lay(base, .0, smooth(.0042, .0022, d[:, 1] - d[:, 0]) * lid)
    if want("dipped"):
        out["dipped"] = lay(base, .0, step(z + 1.3 * wobble - .35 * y, 14.5, 21.5))
    if want("rings"):
        s, d = spots(.036, .0145, 47, .25)
        t = lay(base, .0, s * lid * (1 - belly))
        out["rings"] = lay(t, .85, smooth(.62, .50, d + .1 * wobble) * s * lid * (1 - belly))
    return out


def common(size=1024):
    """The dots of the shared layout, and what is known of each on the common head."""
    uv, canon, _ = M.layout()
    q, m, face, spot = M.fine(2)
    ring, line, seen = M.lines_and_rings()
    dots = Dots(q, fine_uv(uv, face, spot), size)
    k = Places(Form(), m @ canon, m @ canon, m @ ring, m @ line, m @ seen)
    return dots, k.take(dots.of)


def main(bodies):
    dots, k = common()
    for body in bodies:
        for n, t in tones(body, k).items():
            pic = cv2.GaussianBlur(dots.picture(np.clip(t, 0, 1).astype(np.float32)), (0, 0), .8)
            pic = cv2.resize(pic, (SMALL, SMALL), interpolation=cv2.INTER_AREA)
            cv2.imwrite(str(OUT / ("%s_face_%s.jpg" % (body, n))), (pic * 255 + .5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 90])
        print(body, "markings", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:] or ["thoom_f", "thoom_m"])
