"""The eight markings on a Frosk's head: one small grey picture each, shared by the five faces of a body.

    python3 tools/looks/frosk_marks.py [thoom_f thoom_m]      # writes game/art/painted/faces/<body>_face_<pattern>.jpg

They are the painted body's own markings (patterns.py thoom) carried on: the same sizes in metres, the same wandering, drawn
from where a place is on the figure. Dark for a marking, mid grey for the hide, white for its pale parts. A face alone knows
its own eyes and mouth, so here they are drawn for the common head and kept a little clear of the lids.
"""
import sys

import cv2
import numpy as np
from scipy.spatial import cKDTree

import frosk_mesh as M
from face_field import Dots
from patterns import MARKS, lay, noise, scatter, smooth
from frosk_build import OUT, body_of, fine_uv, person
from frosk_shape import Form, step
from frosk_skin import Places, apart

SMALL = 512


def tones(name_or_body, k, only=None):
    """Every marking, at places k (frosk_skin.Places on the common head), 0 marking to .5 hide to 1 pale."""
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
    under = step(k.F.parting(z) - y + .25 * wobble, .3, 2.2) * step(z, -5, 0)       # the jaw below the lips
    throat = step(-y, 3.8, 6.0) * step(z, -3.5, 0)
    belly = np.maximum(under, throat) * .48
    # The throat is pale, and pale in clouds.
    base = .5 + .5 * np.clip(belly * (1 + .34 * noise(p, .020, 38) + .18 * noise(p, .007, 39)), 0, 1)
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
        # Bars across the back of the head and the lids, and shorter ones down the lips.
        high = y - k.F.parting(z)
        bar = np.abs(((z + .30 * a + 1.5 * big + .5 * wobble) / 3.3 % 1) - .5) * 2
        lip = np.abs(((k.along * 7.5 + .35 * big) % 1) - .5) * 2
        t = np.maximum(smooth(.50, .62, bar) * step(high, 2.6, 3.6), smooth(.52, .64, lip) * (1 - step(high + .5 * wobble, 1.5, 2.2)) * step(high, -.4, -.1) * step(z, -4.5, -3.0) * (k.ring < 26))
        out["bands"] = lay(base, .0, t * lid * (1 - step(belly, .08, .30)))
    if want("speckles"):
        # Small and large, thick on the back of the head, thin on the face, none under the jaw.
        s, _ = spots(.0150, .0031, 33, .55)
        t, _ = spots(.0300, .0078, 34, .40)
        some = np.clip(step(noise(p, .035, 37) + .45 * step(-z, -7, 3), -.35, .45), 0, 1)
        out["speckles"] = lay(base, .0, np.maximum(s * some, t) * lid * (1 - step(belly, .08, .30)))
    if want("blotches"):
        m = noise(p, .052, 35) + .3 * noise(p, .018, 36)
        out["blotches"] = lay(lay(base, .0, smooth(.12, .22, m) * lid * (1 - belly)), 1.0, smooth(.05, .09, m) * smooth(.19, .15, m) * lid * .8)
    if want("stripe"):
        # A fine pale line down the back, from between the eyes. On each side the mask a frog has: from the nostril under the eye and
        # over the eardrum, with a pale edge above it.
        w = .10 * wobble + .10 * big
        top = step(M.CORNER * .8 - k.line, 0, 3)
        t = lay(base, 1.0, smooth(.52, .26, a + .5 * w) * top * step(-z, -6.0, -2.0) * .9)
        q = np.c_[a, y, z]
        path = [((1.6, 3.0, 10.4), .35), ((5.2, 3.3, 7.8), .75), ((8.8, 3.0, 4.2), 1.0), ((10.6, 2.6, -.6), 1.25), ((10.4, 1.7, -4.6), 1.7), ((9.2, .3, -7.0), .5)]
        d = np.min([apart(q, p0, p1) - (w0 + (w1 - w0) * np.clip(((q - p0) @ (np.array(p1) - p0)) / ((np.array(p1) - p0) @ (np.array(p1) - p0)), 0, 1))
                    for (p0, w0), (p1, w1) in zip(path, path[1:])], 0) + w
        side = smooth(.16, -.16, d)
        t = lay(t, 1.0, smooth(.62, .30, d) * step(y - np.interp(z, [-8, -4, 2, 8], [0, 1.8, 2.8, 3.2]), -.2, .6) * lid * .75)
        out["stripe"] = lay(t, .0, side * lid)
    if want("net"):
        s = cKDTree(scatter(p, .024, 41))
        d, _ = s.query(p + .004 * np.stack([noise(p, .02, i) for i in (42, 43, 44)], 1), k=2, workers=-1)
        out["net"] = lay(base, .0, smooth(.0042, .0022, d[:, 1] - d[:, 0]) * lid)
    if want("dipped"):
        out["dipped"] = lay(base, .0, step(z + 1.1 * wobble - .30 * y, 3.0, 8.0))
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
