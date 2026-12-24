"""Who the new faces are: their bones and their folds. The Halflings are in face_halflings.py, with their skin.

"shape" and "mood" are weights on MakeHuman's own targets (face_shape.py). "push" moves soft places by hand:
(where, how wide, which way), canon centimetres, both sides alike when the place is off the middle.
"""
import numpy as np

from face_field import bump, cells, noise, step
from face_halflings import HALFLINGS
from face_skin import Hairs, Lines, beard_area, ellipse, front, grow, hairline, lip_edges, lips

MEN = {
    # West African, about thirty-five: broad brow, high round cheeks, a wide soft nose, full lips, warm.
    "human_m_1": {
        "folds": "firm", "people": {"african": 1.0}, "age": .0, "drop": .1185, "shut": .045, "muscle": .62, "weight": .5,
        "shape": {
            "head/head-oval": .15, "head/head-scale-horiz-incr": .45, "head/head-scale-vert-decr": .12, "head/head-scale-depth-decr": .1,
            "forehead/forehead-scale-vert-decr": .3, "forehead/forehead-temple-incr": .3,
            "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-decr": .15,
            "chin/chin-width-incr": .3, "chin/chin-prominent-incr": .5, "chin/chin-bones-incr": .55, "chin/chin-height-incr": .15,
            "nose/nose-scale-vert-decr": .1, "nose/nose-width1-decr": .3, "nose/nose-width2-decr": .2, "nose/nose-point-up": .3, "nose/nose-trans-forward": .2,
            "nose/nose-flaring-incr": .15, "eyes/{}-eye-scale-incr": .3, "eyes/{}-eye-corner2-up": .35,
            "mouth/mouth-lowerlip-volume-incr": .1, "mouth/mouth-cupidsbow-incr": .5, "mouth/mouth-scale-horiz-incr": .35,
            "ears/{}-ear-scale-decr": .25, "neck/neck-scale-horiz-incr": .35, "neck/neck-scale-depth-incr": .3,
            "asym/asym-brown-1-l": .3, "asym/asym-mouth-1-r": .3, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .3, "asym/asym-jaw-1-r": .3},
        "mood": {"mouth-corner-puller": .5, "eye-{}-slit": .22},
        "push": [((0, 9.5, -7), 4.5, (0, .5, 0)), ((0, 1.6, 2.4), 1.6, (0, -.12, .12)), ((3.2, 1.7, 1.6), 1.5, (0, -.18, .15)), ((3.6, -3.0, .6), 1.8, (.05, .15, .25)), ((5.2, 3.0, -1.6), 1.6, (.15, 0, .1))],
    },
    # East Asian, middle forties: wide cheekbones, square jaw, low bridge, single lids, watchful.
    "human_m_2": {
        "folds": "middle", "people": {"asian": 1.0}, "age": .38, "drop": .1185, "shut": .085, "muscle": .7, "weight": .42,
        "shape": {
            "head/head-square": .3, "head/head-diamond": .4, "head/head-scale-horiz-incr": .3, "head/head-fat-decr": .3,
            "head/head-back-scale-depth-decr": .5,
            "cheek/{}-cheek-bones-incr": .95, "cheek/{}-cheek-trans-up": .3, "cheek/{}-cheek-volume-decr": .6, "cheek/{}-cheek-inner-decr": .35,
            "chin/chin-width-incr": .35, "chin/chin-prominent-incr": .6, "chin/chin-bones-incr": .7, "chin/chin-height-incr": .35,
            "nose/nose-scale-vert-incr": .35, "nose/nose-trans-forward": .35, "nose/nose-width2-incr": .2, "nose/nose-nostrils-width-incr": .25, "nose/nose-hump-incr": .35, "nose/nose-scale-depth-incr": .3,
            "eyes/{}-eye-corner2-up": .3, "eyes/{}-eye-epicanthus-in": .3, "eyes/{}-eye-eyefold-convex": .5, "eyes/{}-eye-scale-incr": .3, "eyes/{}-eye-bag-incr": .3,
            "mouth/mouth-scale-horiz-incr": .5, "mouth/mouth-lowerlip-volume-incr": .2, "mouth/mouth-cupidsbow-incr": .3,
            "eyebrows/eyebrows-trans-forward": .3, "eyebrows/eyebrows-angle-up": .3, "ears/{}-ear-lobe-incr": .4,
            "neck/neck-scale-horiz-incr": .6, "neck/neck-scale-depth-incr": .5,
            "asym/asym-brown-2-r": .35, "asym/asym-mouth-2-l": .3, "asym/asym-nose-1-r": .3, "asym/asym-eye-5-r": .3, "asym/asym-cheek-1-l": .3},
        "mood": {"mouth-corner-puller": .28, "eyebrows-{}-down": .25, "eye-{}-slit": .15},
        "push": [((4.5, -6.0, .0), 1.7, (-.18, 0, -.35)), ((4.6, -2.0, .3), 1.4, (.1, .05, .2)), ((3.2, 1.7, 1.6), 1.5, (0, -.12, .22)), ((5.4, -8.6, -3), 1.8, (-.2, .1, 0))],
    },
    # A fisherman from the cold north, past seventy: long bones, a big hooked nose, everything let down.
    "human_m_3": {
        "folds": "old", "people": {"caucasian": 1.0}, "age": 1.0, "drop": .1205, "shut": .06, "muscle": .42, "weight": .34,
        "shape": {
            "head/head-rectangular": .4, "head/head-age-incr": .5, "head/head-scale-vert-incr": .12, "head/head-fat-decr": .25,
            "forehead/forehead-temple-decr": .6, "head/head-back-scale-depth-incr": .2,
            "cheek/{}-cheek-bones-incr": .55, "cheek/{}-cheek-volume-decr": .55, "cheek/{}-cheek-inner-decr": .3,
            "chin/chin-prominent-incr": .5, "chin/chin-height-incr": .2, "chin/chin-cleft-incr": .3, "chin/chin-width-incr": .25,
            "nose/nose-scale-vert-incr": .28, "nose/nose-hump-incr": .5, "nose/nose-point-down": .1, "nose/nose-width2-incr": .15, "nose/nose-width3-incr": .05, "nose/nose-volume-incr": .1, "nose/nose-scale-depth-decr": .55,
            "eyes/{}-eye-corner2-down": .45, "eyes/{}-eye-bag-incr": .75, "eyes/{}-eye-eyefold-down": .5, "eyes/{}-eye-scale-incr": .1, "eyes/{}-eye-push2-in": .2,
            "mouth/mouth-upperlip-volume-decr": .5, "mouth/mouth-lowerlip-volume-decr": .15, "mouth/mouth-scale-horiz-incr": .12, "mouth/mouth-scale-depth-decr": .2,
            "eyebrows/eyebrows-trans-down": .3, "eyebrows/eyebrows-trans-forward": .5,
            "ears/{}-ear-scale-vert-incr": .7, "ears/{}-ear-scale-incr": .35, "ears/{}-ear-lobe-incr": .45, "ears/{}-ear-wing-incr": .45,
            "neck/neck-double-incr": .25, "neck/neck-scale-horiz-incr": .2,
            "asym/asym-brown-1-r": .4, "asym/asym-mouth-1-l": .4, "asym/asym-nose-3-l": .4, "asym/asym-eye-2-r": .4, "asym/asym-ear-1-l": .4, "asym/asym-cheek-2-r": .4},
        "mood": {"mouth-corner-puller": .5, "eye-{}-slit": .15, "eyebrows-{}-inner-up": .15},
        "push": [((0, -3.8, 4), 1.5, (0, .1, -.55)), ((0, -1.4, 2.6), 1.1, (0, 0, -.25)), ((4.5, -9.3, -1.4), 1.2, (.12, -.3, .1)),
                 ((4.6, -5.6, -.4), 1.6, (-.15, 0, -.3)), ((5.4, 2.4, -1.8), 1.7, (-.25, 0, -.2)), ((0, -12.5, -2.4), 1.0, (0, -.25, .3)), ((0, 10.5, -11.5), 5.0, (0, -1.3, .3))],
    },
}

MEN.update(HALFLINGS)


def trait(name, key, other=None):
    return MEN[name].get(key, other)


# ---- folds -------------------------------------------------------------------------------------------------------


def folds(name, surface):
    """Every man's own lines: (which kind is used by the paint, how deep, how wide)."""
    big, fine = Lines(surface, 11), Lines(surface, 12)
    r = np.random.default_rng(len(name) + ord(name[-1]))
    kind = MEN[name]["folds"]
    if kind == "firm":
        big.add([(1.75, -3.6), (2.35, -4.9), (2.95, -6.2), (3.15, -7.2)], .045, .16, both=True)
        big.add([(1.75, -.75), (2.3, -1.25), (3.0, -1.5), (3.7, -1.45)], .022, .16, .2, both=True)
        fine.add([(1.6, .15), (2.2, .62), (3.0, .74), (3.8, .5), (4.45, .05)], .03, .055, .4, both=True, wobble=.02)
        fine.add([(4.7, -.35), (5.2, -.25), (5.7, 0)], .016, .05, both=True)
        fine.add([(4.6, -.6), (5.1, -.8), (5.6, -.95)], .014, .05, both=True)
        for y in (4.2, 5.3):
            fine.add([(-3.4, y - .1), (-1.6, y + .25), (0, y + .05), (1.6, y + .25), (3.4, y - .1)], .010, .09)
        big.add([(-1.3, -9.35), (0, -9.15), (1.3, -9.35)], .035, .22, .2)
    elif kind == "young":
        big.add([(1.75, -3.7), (2.3, -4.9), (2.8, -6.0)], .022, .2, both=True)
        big.add([(1.75, -.75), (2.3, -1.25), (3.0, -1.5), (3.7, -1.45)], .012, .16, .2, both=True)
        fine.add([(1.6, .15), (2.2, .60), (3.0, .74), (3.8, .5), (4.45, .05)], .026, .055, .4, both=True, wobble=.02)
        big.add([(-1.2, -9.35), (0, -9.15), (1.2, -9.35)], .025, .22, .2)
    elif kind == "middle":
        big.add([(1.75, -3.5), (2.3, -4.7), (2.9, -6.0), (3.3, -7.6)], .07, .15, both=True)
        big.add([(1.6, -.7), (2.2, -1.35), (3.0, -1.75), (3.9, -1.65)], .035, .15, .3, both=True)
        fine.add([(1.9, -.75), (2.6, -.98), (3.4, -1.0), (4.1, -.75)], .02, .05, both=True)
        fine.add([(2.0, .12), (2.5, .42), (3.1, .5), (3.8, .36), (4.5, -.02)], .022, .05, .3, both=True, wobble=.02)
        for a, b in (((5.6, .45), .03), ((5.9, 0), .034), ((5.75, -.5), .03), ((5.4, -1.0), .02)):
            fine.add([(4.62, -.22), (5.05, a[1] * .45 - .15), a], b, .05, both=True)
        for y, d in ((3.6, .022), (4.6, .03), (5.6, .02)):
            fine.add([(-3.9, y - .3), (-2, y + .2), (0, y), (1.9, y + .22), (3.8, y - .2)], d, .08)
        fine.add([(.5, .9), (.62, 1.5), (.55, 2.2)], .035, .07, both=True)
        big.add([(-1.4, -9.3), (0, -9.05), (1.4, -9.3)], .05, .2, .25)
        fine.add([(2.75, -7.7), (3.0, -8.5), (2.9, -9.2)], .025, .08, both=True)
        for y in (-13.0, -15.2):
            big.add([(-3.4, y + .8), (0, y), (3.4, y + .8)], .03, .12)
    else:
        # Forehead: rolls of skin more than lines. Frown. Crow's feet.
        for y, d, w in ((3.2, .030, .15), (4.05, .050, .19), (4.95, .058, .20), (5.9, .042, .18), (6.7, .02, .16)):
            j = r.uniform(-.2, .2, 5)
            big.add([(-4.6, y - .75 + j[0]), (-2.5, y + .18 + j[1]), (-.1, y - .16 + j[2]), (2.4, y + .22 + j[3]), (4.5, y - .7 + j[4])], d, w, .55, ends=(.35, .35))
        fine.add([(-3.4, 4.5), (-1.9, 4.62), (-.5, 4.45)], .014, .08)
        fine.add([(.6, 5.4), (2.0, 5.55), (3.3, 5.25)], .014, .08)
        big.add([(.62, .85), (.74, 1.5), (.62, 2.4)], .06, .15, .5, both=True)
        fine.add([(.15, 1.1), (.14, 1.7), (.2, 2.2)], .015, .08)
        big.add([(-.95, .42), (0, .22), (.95, .42)], .035, .12)
        for e, d in (((6.0, 1.05), .018), ((6.4, .45), .028), ((6.5, -.25), .03), ((6.2, -.95), .025), ((5.7, -1.6), .018)):
            fine.add([(4.6, -.3), (5.1, e[1] * .4 - .2), (5.8, e[1] * .8 - .1), e], d, .085, .5, both=True, wobble=.09, ends=(.25, .7))
        # Hooded lids, bags hanging under the eyes, the hollow below them.
        big.add([(1.75, .30), (2.3, .66), (3.1, .62), (4.0, .28), (4.75, -.35)], .04, .09, .2, both=True, wobble=.02, roll=.07, reach=.35)
        big.add([(1.65, -.7), (2.2, -1.45), (3.0, -1.95), (3.9, -1.95), (4.7, -1.45)], .05, .20, .2, both=True, wobble=.04, roll=.05, reach=.38)
        big.add([(1.5, -.95), (2.2, -2.1), (3.2, -2.9), (4.4, -2.8)], .03, .3, .2, both=True)
        fine.add([(1.9, -.72), (2.6, -1.0), (3.4, -1.1), (4.2, -.85)], .016, .06, both=True, wobble=.03)
        for k_ in range(6):
            x = 2.0 + k_ * .48
            fine.add([(x, -1.0), (x + .25, -1.4), (x + .5, -1.75)], .008, .06, both=True, wobble=.1)
        # The cheek hangs over the fold from nose to mouth; the jowl over the one from mouth to chin.
        big.add([(1.75, -3.35), (2.35, -4.5), (3.05, -5.8), (3.45, -7.2), (3.45, -8.4)], .085, .21, .1, both=True, roll=.13, reach=.75, ends=(.2, .45))
        big.add([(2.6, -7.6), (2.95, -8.5), (3.1, -9.5), (2.9, -10.4)], .06, .20, .1, both=True, roll=.12, reach=.85, ends=(.3, .35))
        big.add([(4.1, -3.1), (4.65, -4.6), (4.75, -6.3), (4.3, -8.0)], .028, .22, .4, both=True, wobble=.2, roll=.04, reach=.5)
        big.add([(5.35, -3.6), (5.5, -5.2), (5.2, -7.0), (4.7, -8.4)], .022, .2, .4, both=True, wobble=.2)
        for k_ in range(18):
            y, x = r.uniform(-7.2, -2.0), r.uniform(3.7, 5.7)
            fine.add([(x, y), (x + r.uniform(-.1, .4), y - .6), (x + r.uniform(-.3, .3), y - 1.3)], r.uniform(.005, .012), .07, both=True, wobble=.2)
        for x in (.12, .55, .95, 1.4, 1.8, 2.15):
            for side in (1, -1):
                w = r.uniform(-.1, .1)
                fine.add([(side * (x + w) * 1.05, -5.7 - r.uniform(0, .35)), (side * (x + w), -6.1), (side * (x + w) * .96, -6.6)], r.uniform(.006, .017), .07, .5, wobble=.05, ends=(.6, .15))
        big.add([(-1.8, -9.4), (-.8, -9.02), (0, -8.95), (.8, -9.02), (1.8, -9.4)], .06, .26, .25)
        # In front of the ears, and the neck: rings and slack cords.
        big.add([(6.7, -.6, -6.2), (6.6, -2.4, -6.2), (6.3, -4.6, -6.0)], .03, .13, both=True)
        for y, d in ((-12.7, .035), (-14.1, .055), (-15.8, .05)):
            big.add([(-4.5, y + 1.7), (-2.4, y + .5), (0, y), (2.4, y + .5), (4.5, y + 1.7)], d, .2, .5, wobble=.12)
        for x in (.8, 1.9):
            big.add([(x, -11.9), (x * 1.05, -14), (x * 1.25, -16), (x * 1.5, -18)], -.16, .30, .3, both=True, ends=(.35, .3))
        for k_ in range(22):
            x, y = r.uniform(-4.2, 4.2), r.uniform(-18, -12)
            fine.add([(x, y), (x + r.uniform(.4, .9), y + r.uniform(-.4, .4)), (x + r.uniform(1, 1.6), y + r.uniform(-.6, .6))], r.uniform(.006, .014), .08, wobble=.1)
        for k_ in range(14):
            x, y = r.uniform(4.6, 6.4), r.uniform(-1.8, 1.2)
            fine.add([(x, y), (x + .35, y + r.uniform(-.3, .3)), (x + .75, y + r.uniform(-.5, .5))], r.uniform(.004, .010), .07, both=True, wobble=.1)
    for line, depth, wide in MEN[name].get("lines", []):        # what is this one's own
        big.add(line, depth, wide, .3, both=line[0][0] > .3)
    return big, fine


def sculpt(name, lines, c):
    """Height in centimetres, and the depth of creases for the paint."""
    old = MEN[name].get("age", 0)
    h1, d1 = lines[0].at(c)
    h2, d2 = lines[1].at(c)
    if old > .8:
        h1, h2 = h1 * 1.25, h2 * 1.5
    h1, h2 = (h * MEN[name].get("deep", 1) for h in (h1, h2))
    h = h1 + h2
    x, y, z = c.T
    a = np.abs(x)
    on, s, near = lips(c)
    f = front(c)
    # The rim of the lips, the two little ridges under the nose, the parting pressed shut.
    lipm = np.clip(1 - (a / 2.35) ** 2, 0, 1) * (z > .5)
    h += .022 * (1 - .6 * old) * bump(s - 1.12, .12) * near * lipm
    h -= .05 * bump(s, .10) * near * lipm ** .3
    h += .03 * (1 - .5 * old) * bump(a - .36, .13) * step(-4.9 - y, 0, .3) * step(y + 6.3, 0, .3) * f
    h -= .025 * bump(a, .16) * step(-4.9 - y, 0, .3) * step(y + 6.3, 0, .3) * f
    h += on * .010 * noise(c * [1, .16, .4], .13, 3, 2)
    # The corner of the mouth tucks in.
    h -= .05 * ellipse(c, (2.45, -7.25), (.28, .22)) * f
    # Softer lumps: no face is as smooth as a computer's.
    h += (.016 + .02 * old) * noise(c, 1.5, 21, 2) * f + .008 * noise(c, .55, 22, 2)
    if old > .3:
        h += .012 * old * noise(c * [1, .55, 1], .32, 23, 3) * step(-y, -1, 6)
    return h, np.maximum(d1, d2)


def grain(name, c, d):
    """Pores and the finest creases, in centimetres. Too small for the mesh; used only for the relief."""
    old = MEN[name].get("age", 0)
    f = front(c)
    nose = np.clip(ellipse(c, (0, -3.6, 3), (1.9, 1.8, 2.2), False) * 1.2, 0, 1)
    cheek = np.clip(ellipse(c, (2.7, -3.0), (1.6, 1.6)), 0, 1)
    p, _ = cells(c, .105, 5)
    pore = -bump(p[:, 0], .34) * (.0035 + .007 * nose + .005 * cheek + .003 * old) * f
    q, _ = cells(c * [1, 1.35, 1], .085, 6)
    skin = -.003 * (1 + 1.4 * old) * bump(q[:, 1] - q[:, 0], .16)
    return pore + skin + .003 * noise(c, .16, 7, 2)
