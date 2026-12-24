"""The colour of each one's skin, and the hairs that lie on it."""
import numpy as np

from face_bodies import BODIES
from face_field import bump, cells, noise, spline, step
from face_men import MEN, trait
from face_skin import Hairs, beard_area, ellipse, front, grow, hairline, lip_edges, lips

rgb = lambda *a: np.array(a, float)

SKIN = {
    "human_m_1": dict(base=rgb(.535, .345, .235), brow=rgb(.50, .32, .205), flush=rgb(.60, .315, .21), deep=rgb(.33, .185, .135),
                      jaw=rgb(.47, .30, .215), upper=rgb(.41, .225, .18), lower=rgb(.45, .245, .195), wet=rgb(.49, .24, .20), crease=rgb(.66, .54, .50),
                      blush=.55, mottle=.05, line=(6.6, 5.4, -10.5, 0), hair=rgb(.075, .055, .05), scalp=.62, beard=.75, stubble=rgb(.10, .07, .06)),
    "human_m_2": dict(base=rgb(.80, .60, .435), brow=rgb(.79, .60, .42), flush=rgb(.80, .485, .35), deep=rgb(.57, .37, .29),
                      jaw=rgb(.70, .545, .43), upper=rgb(.62, .37, .31), lower=rgb(.73, .45, .385), wet=rgb(.70, .36, .33), crease=rgb(.70, .50, .42),
                      blush=.6, mottle=.04, line=(6.9, 5.5, -10.5, .15), hair=rgb(.09, .075, .07), scalp=.34, beard=.8, stubble=rgb(.17, .145, .14)),
    "human_m_3": dict(base=rgb(.845, .645, .53), brow=rgb(.85, .655, .52), flush=rgb(.80, .435, .355), deep=rgb(.62, .37, .33),
                      jaw=rgb(.79, .62, .54), upper=rgb(.66, .40, .36), lower=rgb(.71, .45, .40), wet=rgb(.68, .36, .34), crease=rgb(.68, .44, .37),
                      blush=.85, mottle=.06, line=(7.6, 5.6, -10.5, 1.0), hair=rgb(.86, .83, .78), scalp=.10, beard=.75, stubble=rgb(.88, .86, .83)),
}
COLOURS = ("base", "brow", "flush", "deep", "jaw", "upper", "lower", "wet")


def tones(base, like, **own):
    """A whole skin from one colour: the other places differ from it as they do on one of the three men."""
    k = SKIN[like]
    out = {q: np.clip(rgb(*base) * k[q] / k["base"], .02, .95) for q in COLOURS}
    out.update({q: k[q] for q in k if q not in COLOURS})
    out.update({q: rgb(*v) if isinstance(v, tuple) else v for q, v in own.items()})
    return out


for who, m in MEN.items():
    if "skin" in m:
        SKIN[who] = tones(**m["skin"])


def over(a, b, w):
    return a + (b - a) * np.clip(w, 0, 1)[:, None]


def paint(name, c, d):
    """Skin alone, before any hair. c: canon places, d: how deep in a crease."""
    k = SKIN[name]
    old = MEN[name].get("age", 0)
    x, y, z = c.T
    a = np.abs(x)
    f = front(c)
    e = lambda at, r, both=True: ellipse(c, at, r, both)
    p = np.repeat(k["base"][None], len(c), 0)
    # The three bands of a face: yellower brow, redder middle, greyer jaw.
    p = over(p, k["brow"], step(y, .8, 3.4) * (1 - .4 * step(y, 8, 10)))
    p = over(p, k["jaw"], .8 * step(-5.6 - y, 0, 2.8) * step(y, -13, -10.5) * f)
    wander = .5 + .5 * noise(c, 1.1, 41, 3)
    red = 1.0 * e((3.6, -2.9), (1.9, 1.35)) + .95 * e((0, -3.9, 3.6), (1.5, 1.2, 1.8), False) + .7 * e((1.6, -4.1), (.6, .6)) \
        + .35 * e((0, -10.0), (1.4, 1.0), False) * f + .3 * e((0, 1.0), (1.0, .8), False) * f + .30 * e((2.9, .55), (1.3, .35))
    red = np.clip(red, 0, 1) * (.65 + .6 * wander)
    ear = step(a, 6.9, 7.7) * step(z, -10.2, -9) * step(-5.6 - z, 0, .8) * step(y, -5.4, -4.6) * step(1.2 - y, 0, .6)
    if "leaf" in BODIES[name.rsplit("_", 1)[0]]:       # a long ear's rim is most of it
        ear = step(a, 6.9, 7.3) * step(z, -11.4, -10.6) * step(-5.6 - z, 0, .8) * step(y, -5.8, -5.0) * step(1.6 - y, 0, .6)
    p = over(p, k["flush"], k["blush"] * (.62 * red + .38 * ear * (.7 + .5 * wander)))
    # Blue and brown round the eyes, and the thin red skin of the lids.
    under = e((2.75, -1.15), (1.35, .55)) + .8 * e((1.45, -.35), (.45, .6))
    p = over(p, k["deep"], (.36 + .1 * old) * np.clip(under, 0, 1))
    p = over(p, k["deep"], .30 * e((2.9, .5), (1.7, .42)) + .16 * e((1.3, .7), (.5, .8)))
    lid = np.sqrt(((a - 3.15) / 1.32) ** 2 + ((y + .2) / .50) ** 2)
    p = over(p, k["flush"] * .92, .55 * bump(lid - 1.08, .16) * f)
    # Creases hold darker, redder skin.
    p *= 1 + (k["crease"] - 1) * (np.clip(d, 0, 1) * (.5 + .2 * old))[:, None]
    # Uneven colour at several sizes: blood, sun, and the hand of a painter.
    m1, m2, m3 = noise(c, 2.6, 42, 3), noise(c, .8, 43, 3), noise(c * [1, .6, 1], .22, 44, 2)
    p *= 1 + k["mottle"] * (m1[:, None] * [.9, 1.1, 1.0] + m2[:, None] * [.45, 1.0, 1.1] + .55 * m3[:, None])
    aged = trait(name, "spots", 1 if name == "human_m_3" else 0)
    if aged:
        # Broken veins on cheeks and nose, age spots on brow, temples and scalp.
        v = np.abs(noise(c, .42, 45, 3))
        p = over(p, rgb(.68, .26, .24), .42 * aged * bump(v, .045) * np.clip(red * 1.2 - .25, 0, 1))
        q, i = cells(c, 1.15, 46, 1)
        q, i = q.ravel(), i.ravel()
        r = np.random.default_rng(3)
        big = r.random(i.max() + 1)
        size = np.where(big > .66, .07 + .34 * r.random(len(big)) ** 2, 0)[i]
        spot = step(size * 1.15 + .16 * noise(c, .3, 47, 3) - q, -.08, .13) * (size > 0)
        where = np.clip(step(y, 1.5, 4) + step(a, 4.4, 5.6) * .8 + .15, 0, 1) * (1 - step(-y, 11, 13) * .5)
        p = over(p, p * [.84, .73, .63], .42 * aged * spot * where * (.35 + .9 * np.clip(.5 + noise(c, 1.7, 52, 2), 0, 1)))
        # A paler patch here and there on the crown, as pale as the skin itself allows.
        p = over(p, np.clip(p * [1.02, 1.15, 1.25], 0, .95), .25 * aged * step(noise(c, .5, 48, 2), .1, .6) * step(y, 6, 9))
    much = trait(name, "freckles", 0)
    if much:
        # Freckles: many, small and uneven, thickest over nose and cheekbones, on the brow too.
        where = np.clip(1.1 * e((2.6, -1.9), (2.6, 1.5)) + .9 * e((0, -2.0, 3), (2.0, 1.6, 2), False) + .5 * e((1.8, 4.0), (3.0, 2.2)) + .35 * f * step(-y, -2, 4) * step(9.5 + y, 0, 3), 0, 1)
        for size, seed, few in ((.33, 53, .40), (.19, 54, .25)):
            q, i = cells(c, size, seed, 1)
            r = np.random.default_rng(seed)
            big = r.random(i.max() + 1)[i.ravel()]
            spot = step(.46 * np.clip((big - few) / (1 - few), 0, 1) ** .7 + .10 * noise(c, .12, 55, 2) - q.ravel(), -.10, .16)
            p = over(p, p * [.68, .49, .37], np.clip(much * spot * where * (.35 + .6 * big), 0, .85))
    if name == "human_m_1" or trait(name, "moles"):
        q, i = cells(c, .9, 49, 1)
        r = np.random.default_rng(5)
        big = r.random(i.max() + 1)[i.ravel()]
        spot = step(.055 * (big > .72) - q.ravel(), -.012, .012)
        p = over(p, rgb(.19, .11, .085), .55 * spot * (e((3.4, -1.9), (2.2, 1.5)) + .15 * f))
    if name == "human_m_2":
        # Years of sun over the cheekbones, one mole.
        q, i = cells(c, .34, 50, 1)
        r = np.random.default_rng(6)
        big = r.random(i.max() + 1)[i.ravel()]
        spot = step(.22 * (big > .5) * big - q.ravel(), -.06, .08)
        p = over(p, rgb(.60, .39, .26), .30 * spot * np.clip(e((3.7, -1.9), (1.9, 1.1)) + .6 * e((0, -1.5), (1.3, 1.4), False), 0, 1))
        p = over(p, rgb(.24, .15, .12), .9 * bump(np.sqrt((x + 2.15) ** 2 + (y + 8.95) ** 2 + (z - 1.5) ** 2 * .1), .11))
    dirt = trait(name, "grime", 0)
    if dirt:
        # Smudges where a hand has wiped a face, more on one side, and a neck that is a shade darker than it should be.
        rub = step(noise(c * [.7, 1.2, 1], 2.1, 56, 2) + .18 * noise(c * [.5, 1.4, 1], .5, 57, 2), -.35, .75)
        where = .85 * e((3.3, -4.4), (2.1, 2.1), False) + .5 * e((-3.0, 4.6), (2.4, 1.4), False) + .55 * e((-1.8, -9.4), (2.0, 1.3), False) + .3 * e((0, -3.2, 3), (.9, 1.4, 2), False)
        p = over(p, p * [.50, .49, .47], dirt * .62 * rub * np.clip(where, 0, 1) * f)
        p = over(p, p * [.66, .64, .60], dirt * .40 * step(-y, 11.5, 14.5) * (.6 + .4 * rub))
    # Lips: darker above, fuller colour below, a moist line, soft edges broken by the skin's own creases.
    on, s, near = lips(c)
    t = noise(c * [1, .2, .4], .16, 51, 2)
    both = np.where((s > 0)[:, None], k["upper"], k["lower"]) * (1 + .09 * t[:, None])
    both = over(both, k["wet"], .5 * bump(s + .16, .22))
    both = over(both, k["base"] * 1.03, .30 * bump(s + .62, .22) * bump(a, 1.0))
    p = over(p, both, on * (.86 - .22 * old) * step(2.42 - a, 0, .35))
    p = over(p, k["deep"] * [.55, .42, .42], .85 * bump(s, .06) * near * step(2.5 - a, 0, .3))
    p = over(p, k["deep"], .45 * e((2.45, -7.28), (.35, .28)) * f)
    # Nostrils, and the shadow in the ear.
    return np.clip(p, .01, 1)


def scalp(name, p, c, into):
    """A shaved head: the ghost of the hairline, so hair pieces sit on something believable."""
    k = SKIN[name]
    w = step(into - .3 * noise(c, .5, 5, 2), -.45, .55)
    fleck = .75 + .5 * noise(c, .10, 61, 2)
    ear = step(np.abs(c[:, 0]), 6.75, 7.1) * step(c[:, 2], -10, -9.2) * step(-6 - c[:, 2], 0, .6) * step(1.0 - c[:, 1], 0, .5) * step(c[:, 1], -5.2, -4.6)
    return over(p, over(p, k["stubble"], np.full(len(p), .5)) * .92 if not trait(name, "hoary", name == "human_m_3") else over(p, rgb(.80, .72, .66), np.full(len(p), .7)),
                w * (1 - ear) * k["scalp"] * np.clip(fleck, 0, 1.3))


def field(points, x):
    """Read a smooth line of (x, value) at x."""
    q = np.array(points, float)
    return np.interp(x, q[:, 0], q[:, 1])


BROWS = {
    # Lower edge, upper edge, how many hairs, colour, how much it varies, length, thickness, curl, how solid beneath.
    "human_m_1": dict(low=[(.85, .95), (2, 1.12), (3.4, 1.42), (4.4, 1.35), (5.3, .9)], high=[(.85, 1.85), (2, 2.1), (3.4, 2.32), (4.4, 2.02), (5.5, 1.15)],
                      n=1000, col=rgb(.10, .072, .06), vary=.03, long=.5, w=.018, curl=.9, soft=.5),
    "human_m_2": dict(low=[(.95, 1.0), (2, 1.15), (3.3, 1.45), (4.4, 1.5), (5.4, 1.15)], high=[(.95, 1.75), (2, 1.98), (3.3, 2.22), (4.4, 2.1), (5.7, 1.4)],
                      n=760, col=rgb(.17, .125, .10), vary=.05, long=.75, w=.018, curl=.15, soft=.34),
    "human_m_3": dict(low=[(.7, .85), (2, 1.05), (3.3, 1.35), (4.3, 1.25), (5.4, .55)], high=[(.7, 1.95), (2, 2.15), (3.3, 2.45), (4.3, 2.15), (5.6, 1.0)],
                      n=640, col=rgb(.76, .72, .66), vary=.17, long=1.25, w=.021, curl=1.0, soft=.16),
}
for who, m in MEN.items():
    if "brows" in m:
        b = m["brows"]
        BROWS[who] = dict(BROWS[b["like"]], **{q: rgb(*v) if q == "col" else v for q, v in b.items() if q not in ("like", "thick", "up")})
        # thick: how much of the pattern's height; up: how far it is raised.
        low, high = np.array(BROWS[who]["low"]), np.array(BROWS[who]["high"])
        lift, thick = b.get("up", 0), b.get("thick", 1)
        mid = (low[:, 1] + high[:, 1]) / 2
        BROWS[who].update(low=np.c_[low[:, 0], mid + (low[:, 1] - mid) * thick + lift].tolist(), high=np.c_[high[:, 0], mid + (high[:, 1] - mid) * thick + lift].tolist())


def brows(name, surface, hairs, r):
    k = BROWS[name]
    wiry = trait(name, "wiry", name == "human_m_3")
    for side in (1, -1):
        n = k["n"]
        x = r.uniform(k["low"][0][0], k["low"][-1][0], n)
        t = r.beta(1.7, 1.5, n)
        lo, hi = field(k["low"], x), field(k["high"], x)
        y = lo + (hi - lo) * t + r.normal(0, .06, n)
        edge = step(x, k["low"][0][0] - .1, k["low"][0][0] + 1.1) * (1 - k.get("tail", .6) * step(x, 4.6 - 1.6 * (k.get("tail", .6) > .6), 5.6))
        keep = r.random(n) < .30 + .70 * edge
        x, y, t = x[keep] + r.normal(0, .05, keep.sum()), y[keep], t[keep]
        roots = surface.lay(np.stack([x * side, y], 1))
        # Up at the inner end, outward along the arch, the upper hairs combed down and the lower up.
        u = np.clip((x - k["low"][0][0]) / (k["low"][-1][0] - k["low"][0][0]), 0, 1)
        ang = np.interp(u, [0, .15, .4, .7, 1], [82, 58, 26, 6, -20]) + (.5 - t) * 46 + r.normal(0, 24 if wiry else 12, len(u))
        ang = np.radians(ang)
        way = np.stack([np.cos(ang) * side, np.sin(ang), np.full(len(u), -.15)], 1)
        length = k["long"] * r.uniform(.6, 1.15, len(u)) * (.75 + .4 * np.sin(np.pi * np.clip(u, .1, .95)))
        paths = grow(surface, r, roots, way, length, -side * k["curl"] * r.uniform(.2, 1, len(u)))
        # A soft mass beneath, then the hairs one by one.
        col = np.clip(k["col"] + r.normal(0, k["vary"], (len(u), 1)), .02, 1)
        if wiry:
            col = np.where(r.random((len(u), 1)) < .16, rgb(.46, .40, .35), col)
        hairs.draw(paths, np.full(len(u), k["w"] * 5), np.clip(col * (.9 if wiry else 1.4), 0, 1), k["soft"] * .16 * np.sin(np.pi * t) ** .6, 0)
        hairs.draw(paths, k["w"] * r.uniform(.8, 1.4, len(u)), col, r.uniform(.55, .95, len(u)) * (.45 + .55 * edge[keep]) * (.4 + .6 * np.sin(np.pi * t) ** .6), .022)


# How many hairs, how long, how curled. Who is not here has none.
STUBBLE = {"human_m_1": (9000, .13, 1.2), "human_m_2": (5200, .20, .3), "human_m_3": (7000, .22, .3)}
STUBBLE.update({who: m["stubble"] for who, m in MEN.items() if "stubble" in m})


def stubble(name, surface, hairs, c, r):
    """A day or two of beard: thousands of short hairs."""
    k = SKIN[name]
    if name not in STUBBLE:
        return
    w = beard_area(c, trait(name, "fade", 0))
    want, long, coil = STUBBLE[name]
    if name == "human_m_2":
        # Sparse on the cheek, thicker on lip and chin.
        w = w * (.22 + .9 * ellipse(c, (0, -10.2), (2.2, 1.9), False) + .8 * ellipse(c, (1.2, -5.9), (1.3, .7)))
    w = w * (1 - lips(c)[0]) * np.clip(.7 + .6 * noise(c, .7, 71, 2), .1, 1.4)
    if trait(name, "patchy", 0):            # it never did grow in evenly
        w = w * (1 - trait(name, "patchy", 0) * (1 - .06 - .94 * step(noise(c, 1.5, 74, 2), -.22, .28)))
    i = r.choice(len(c), want, p=w / w.sum())
    roots = c[i]
    side = np.sign(roots[:, 0])
    out = np.clip(np.abs(roots[:, 0]) / 5, 0, 1)
    way = np.stack([side * (.25 + .3 * out), np.full(len(i), -1.), np.zeros(len(i))], 1) + r.normal(0, .35, (len(i), 3))
    paths = grow(surface, r, roots, way, long * r.uniform(.5, 1.3, len(i)), r.normal(0, coil, len(i)), 3)
    col = np.clip(k["stubble"] * r.uniform(.75, 1.2, (len(i), 1)), 0, 1)
    if name == "human_m_2":
        col = np.where(r.random((len(i), 1)) < .22, rgb(.55, .52, .5), col)
    if trait(name, "hoary", name == "human_m_3"):
        col = np.where(r.random((len(i), 1)) < .15, rgb(.45, .38, .33), col)
    hairs.draw(paths, .017, col, r.uniform(.25, .75, len(i)) * k["beard"], .006)
    many, long = trait(name, "burns", (0, 0))
    if many:
        # Whiskers down in front of the ears: longer, darker and closer than the rest.
        w = sideburns(c)
        i = r.choice(len(c), many, p=w / w.sum())
        side = np.sign(c[i, 0])
        way = np.stack([side * .1, np.full(many, -1.), np.full(many, .35)], 1) + r.normal(0, .3, (many, 3))
        paths = grow(surface, r, c[i], way, long * r.uniform(.5, 1.3, many), r.normal(0, coil + .4, many), 5)
        hairs.draw(paths, .020, np.clip(k["stubble"] * r.uniform(.6, 1.1, (many, 1)), 0, 1), r.uniform(.45, .9, many), .010)


def sideburns(c):
    """In front of the ear, from the hair above it down to the corner of the jaw, narrowing upward."""
    x, y, z = np.abs(c[:, 0]), c[:, 1], c[:, 2]
    ang = np.degrees(np.arctan2(x, z + 7.5))
    fore = np.interp(y, [-8.5, -6.5, -3, 1.2], [44, 46, 50, 54])
    return step(ang - fore, -2, 5) * step(np.interp(y, [-8.5, -3], [72, 66]) - ang, 0, 7) * step(y, -8.4, -6.0) * step(-.2 - y, 0, 1.6) * np.clip(.7 + .7 * noise(c, .6, 73, 2), .05, 1.4)


def shadow_of_beard(name, c):
    """How much of the stubble's colour shows through shaved skin."""
    if name not in STUBBLE:
        return np.zeros(len(c))
    w = beard_area(c, trait(name, "fade", 0)) * (1 - lips(c)[0]) * (.75 + .35 * noise(c, .5, 72, 2))
    if name == "human_m_2":
        w = w * (.35 + .8 * ellipse(c, (0, -9.5), (2.6, 2.2), False) + .7 * ellipse(c, (1.2, -5.9), (1.4, .8)))
    w = np.clip(w * trait(name, "shadow", {"human_m_1": .34, "human_m_2": .16, "human_m_3": .06}.get(name, .12)), 0, 1)
    return np.clip(np.maximum(w, .36 * sideburns(c)) if trait(name, "burns") else w, 0, 1)


def fringe(name, hairs, c, far):
    """The hair thins out on to a bare crown in a soft shade, so that it has no hard edge. It is dyed with the hair. Drawn
    as a shade and not as single hairs, which the few dots behind the head turn into spots."""
    k = trait(name, "own", {}).get("tint")
    col = rgb(*(int(k[i:i + 2], 16) / 255 for i in (0, 2, 4))) if k else SKIN[name]["hair"]
    col = np.clip(col + rgb(.045, -.004, .075) * (1 - col.mean()) ** 4, 0, 1)        # dark hair would go green in finish()
    fleck = np.clip(.85 + .45 * noise(c, .16, 74, 2) + .25 * noise(c, .7, 75, 2), .3, 1.3)
    a = trait(name, "fringe", .50) * np.exp(-(far / 1.0) ** 1.6) * step(c[:, 1], .5, 2.5) * fleck
    a = hairs.d.picture(np.clip(a, 0, .9).astype(np.float32))
    hairs.rgb = hairs.rgb * (1 - a[..., None]) + a[..., None] * col.astype(np.float32)
    hairs.a = 1 - (1 - hairs.a) * (1 - a)


def rim_distance(c, rings):
    """How far each place is from the rim of the nearer eye, and whether it is on the upper lid."""
    from scipy.spatial import cKDTree
    d, up, along = np.full(len(c), 9.), np.zeros(len(c)), np.zeros(len(c))
    for ring in rings:
        near = np.nonzero(((c > ring.min(0) - 1.2) & (c < ring.max(0) + 1.2)).all(1))[0]
        loop = np.concatenate([ring, ring[:1]])
        q = np.concatenate([loop[i] + (loop[i + 1] - loop[i]) * np.linspace(0, 1, 9)[:-1, None] for i in range(len(ring))])
        dd, i = cKDTree(q).query(c[near], workers=-1)
        d[near] = dd
        a = np.abs(q[:, 0])
        # The two corners lie a little below the middle, the inner one lower.
        mid = np.interp(a, [2.04, 4.24], [-.36, -.20])
        up[near] = (q[:, 1] > mid)[i]
        along[near] = ((a - 2.04) / 2.2)[i]
    return d, up, along


def inside(p, c, ring):
    """The turned-in edge of the lips, dark so that nothing pale shows at the corners."""
    from scipy.spatial import cKDTree
    loop = np.concatenate([ring, ring[:1]])
    q = np.concatenate([loop[i] + (loop[i + 1] - loop[i]) * np.linspace(0, 1, 9)[:-1, None] for i in range(len(ring))])
    d = cKDTree(q).query(c, distance_upper_bound=1, workers=-1)[0]
    return over(p, rgb(.30, .13, .105), step(.32 - np.minimum(d, 1), 0, .14))


LASH = {"human_m_1": rgb(.055, .035, .03), "human_m_2": rgb(.09, .06, .05), "human_m_3": rgb(.40, .25, .21)}
LASH.update({who: rgb(*m["lash"]) for who, m in MEN.items() if "lash" in m})


def lids(name, p, c, rings):
    """The moist rim, the dark root of the lashes, and the red inner corner."""
    d, up, t = rim_distance(c, rings)
    corner = 1 - step(t, .02, .16)
    edge = lash_line(up, t)
    dusk = trait(name, "dusk", name == "human_m_1")
    pale = trait(name, "hoary", name == "human_m_3")
    p = over(p, rgb(.62, .30, .26) if not dusk else rgb(.42, .20, .16), step(edge - .06 - d, 0, .07) * (.45 + .4 * corner))
    p = over(p, rgb(.70, .45, .38) if not dusk else rgb(.40, .22, .17), .5 * bump(d - edge + .08, .035) * (1 - up) * (1 - step(t, .55, .8)))
    dark = LASH[name]
    shade = trait(name, "lid", 0)
    if shade:                                       # a brown upper lid, and its line drawn a little past the outer corner
        p = over(p, SKIN[name]["deep"] * [.62, .55, .52], .8 * shade * up * step(1.15 - d, 0, .75) * step(t, -.15, .35))
        p = over(p, dark, .8 * shade * ellipse(c, (4.52, -.10), (.40, .085)))
    p = over(p, dark * 1.6, .75 * step(edge - .02 - d, 0, .07) * step(t, .78, .95))
    p = over(p, dark, up * (.95 if not pale else .75) * bump(d - edge, .065) * step(t, -.06, .22) * (1 - .5 * step(t, .85, 1.1)))
    p = over(p, dark, (1 - up) * (.42 if not pale else .32) * bump(d - edge, .05) * step(t, .15, .6) * (1 - .6 * step(t, .8, 1.0)))
    return p


def lash_line(up, t):
    """How far past the open edge the lashes stand: close in at the outer corner, further along the lid."""
    return np.where(up > .5, np.interp(t, [0, .2, .72, .9, 1.02], [.40, .46, .46, .33, .25]), np.interp(t, [0, .3, .7, .9, 1.02], [.36, .40, .39, .32, .25]))


def lashes(name, surface, hairs, rings, r):
    """Short lashes, drawn on the skin just past the rim."""
    d, up, t = rim_distance(surface.p, rings)
    more = trait(name, "lashes", 1.0)
    for upper, want, long in ((1, int(95 * more), .20 * more), (0, 60, .10 * more)):
        i = np.nonzero((np.abs(d - lash_line(up, t) - .01) < .03) & (up == upper) & (t > .12) & (t < .97) & (surface.n[:, 2] > -.6))[0]
        i = r.choice(i, want * 2)
        roots, side, u = surface.p[i], np.sign(surface.p[i, 0]), np.clip(t[i], 0, 1)
        ang = np.radians(np.interp(u, [0, 1], [105, 20] if upper else [-110, -30]) + r.normal(0, 10, len(i)))
        way = np.stack([np.cos(ang) * side, np.sin(ang), np.zeros(len(i))], 1)
        paths = grow(surface, r, roots, way, long * r.uniform(.6, 1.1, len(i)) * (.6 + .5 * u), np.zeros(len(i)), 4)
        hairs.draw(paths, .018, LASH[name], .8 if upper else .4, .004)
