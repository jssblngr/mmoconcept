"""The Dwarf man: what the figure needs, and his faces, all of them shaved. How to write one of these: docs/art/looks/faces/README.md."""
from pathlib import Path

import numpy as np
from face_person import WARM, person

# Built low and wide: a deep heavy brow, a broad strong nose, wide cheekbones, a square deep jaw, a short thick neck.
KIND = {"head/head-square": .45, "head/head-scale-horiz-incr": .55, "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-incr": .3,
        "chin/chin-width-incr": .75, "chin/chin-bones-incr": .7, "chin/chin-prominent-incr": .6, "chin/chin-height-incr": .1,
        "nose/nose-volume-incr": .6, "nose/nose-width2-incr": .5, "nose/nose-width3-incr": .5, "nose/nose-scale-vert-decr": .35, "nose/nose-scale-depth-incr": .25,
        "eyebrows/eyebrows-trans-down": .35, "eyebrows/eyebrows-trans-forward": .3, "forehead/forehead-scale-vert-decr": .15,
        "mouth/mouth-scale-horiz-incr": .4, "neck/neck-scale-horiz-incr": .5, "neck/neck-scale-depth-incr": .4}

# The beard, its plaits and their gold rings are one skin with his tunic and cloak, so the front of the tunic goes with them,
# from seam to seam, and is made new by dwarf_mend.py. The seams, and above them the cloak's edges, on his right and on his
# left: (height, across), in metres.
RIGHT = [(.870, .092), (1.075, .098), (1.090, .086), (1.120, .088), (1.135, .093), (1.150, .098), (1.180, .104), (1.300, .110)]
LEFT = [(.870, -.095), (1.090, -.097), (1.100, -.086), (1.130, -.088), (1.160, -.096), (1.180, -.104), (1.300, -.110)]


def side(line, y):
    return np.interp(y, *np.array(line).T)


def stained(c, tint):
    """Where the beard's red was painted on over the cloak beside it. That goes too, and lies there again in clean wool."""
    r, g, _ = tint.T
    x, y, z = c.T
    red = (g / r < .745) & (z < .02) & (y > 1.125) & (y < 1.192) & (np.hypot(x, z + .012) > .108)
    return red & ((x < side(LEFT, y)) & (x > -.150) & (y - 1.13 > (-x - .10) * .3) | (x > side(RIGHT, y)) & (x < .130) & (y > 1.145))


def cut(c, tint, head):
    """The head, all of the beard, and the front of the tunic."""
    r, g, b = tint.T
    x, y, z = c.T
    foot = np.where((x < .018) & (x > -.044), .898, .881)              # the lacing runs on down behind the buckle
    front = (z < -.045) & (y > foot) & (x < side(RIGHT, y)) & (x > side(LEFT, y))
    wool = g / r > .745
    near = np.hypot(x, z + .012) < np.where(z > .03, .092, .125)       # behind, the hair only touches the collar
    inner = np.hypot(x, z + .012) < .066
    return front | (y > 1.222) | (y > 1.13) & (near & ~wool | inner) | stained(c, tint)


def temples(much):
    """His skull is narrow at the temples, and the width of these faces is in the cheekbones. The wider the head, the more the
    outer end of the brow is drawn in, or it stands out past the hair."""
    return [((5.9, 1.0, -.4), 1.7, (-much, 0, -much / 2)), ((4.6, 4.2, .6), 2.0, (-.35, 0, -.35))]


BODY = dict(
    swell=.005, slide=.022,
    title="the Dwarf man",
    eyes=(.004, 1.300, -.084),           # between the eyeballs, on the worked head
    neck=(0, -.012, .072),               # middle of the collar (x, z) and how thick the neck is, on the figure
    over=0,
    rest={"Chest": (0, .7479, .00237), "Head": (0, 1.18652, -.00578)},
    cut=cut, seams=(RIGHT[:2], LEFT[:2]), stained=stained,
    scraps=1.10,
    tall=1.40,
)

PEOPLE = {
    # The man of the painting as he would look shaved: about fifty, a brow that has frowned into a forge for thirty years.
    1: person(
        "The man of the painting, about 50",
        "male", KIND, {"head/head-scale-horiz-incr": .35, "head/head-square": .5, "cheek/{}-cheek-bones-incr": 1.15, "cheek/{}-cheek-volume-incr": .0, "cheek/{}-cheek-volume-decr": .35, "cheek/{}-cheek-inner-decr": .4, "chin/chin-width-incr": .95, "chin/chin-bones-incr": 1.0, "chin/chin-prominent-incr": .85, "chin/chin-cleft-incr": .45,
                 "nose/nose-volume-incr": .75, "nose/nose-width1-decr": .35, "nose/nose-width2-incr": .5, "nose/nose-width3-incr": 1.1, "nose/nose-point-width-incr": .7, "nose/nose-scale-vert-decr": .7, "nose/nose-trans-up": 1.05, "nose/nose-point-up": .45, "nose/nose-hump-incr": .85, "nose/nose-greek-incr": .3, "nose/nose-flaring-incr": .55, "nose/nose-scale-depth-incr": .0,
                 "eyes/{}-eye-bag-incr": .75, "eyes/{}-eye-eyefold-down": .75, "eyes/{}-eye-corner2-down": .1, "eyes/{}-eye-trans-out": .35, "mouth/mouth-trans-up": 1.2, "mouth/mouth-scale-horiz-incr": .65, "mouth/mouth-upperlip-volume-decr": .45, "mouth/mouth-lowerlip-volume-decr": .15, "mouth/mouth-angles-down": .4,
                 "eyebrows/eyebrows-angle-down": .35, "eyebrows/eyebrows-trans-down": .45, "eyebrows/eyebrows-trans-forward": .55,
                 "asym/asym-brown-1-r": .35, "asym/asym-mouth-1-l": .3, "asym/asym-nose-3-l": .3, "asym/asym-nose-1-l": .55, "asym/asym-eye-2-r": .3},
        {"eyebrows-{}-down": .6, "mouth-compression": .25},
        [((5.9, 1.0, -.4), 1.7, (-.10, 0, -.10)), ((4.4, 4.6, .6), 1.9, (-.28, 0, -.35)), ((6.3, -2.9, -2.9), 1.9, (.95, 0, .1)), ((5.4, -8.0, -2.2), 1.9, (.40, -.1, .1)), ((4.7, -1.9, .1), 1.4, (.22, .05, .22)), ((4.6, -5.2, .4), 1.6, (-.16, 0, -.18)), ((0, -3.5, 4.4), .9, (0, .22, -.24)), ((0, 4.6, 1.2), 2.4, (0, 0, .2)), ((0, -10.0, 1.8), 1.7, (0, -.10, .28)), ((2.2, -9.7, .8), 1.5, (.14, -.05, .14)), ((1.5, 1.6, 2.4), 1.0, (-.10, -.10, .18))],
        [([(.62, .5), (.55, 1.4), (.66, 2.5), (.90, 3.3)], .15, .15), ([(1.05, 1.5), (1.10, 2.2), (1.35, 3.0)], .05, .12), ([(4.7, -.2), (5.3, -1.0), (5.5, -2.0)], .045, .10), ([(4.7, .1), (5.4, .5), (5.9, .9)], .040, .08),
         ([(-3.9, 3.5), (-2.0, 3.95), (0, 3.7), (2.0, 4.0), (3.9, 3.4)], .055, .13), ([(-3.6, 4.9), (-1.8, 5.25), (.1, 5.0), (1.9, 5.3), (3.5, 4.8)], .050, .13), ([(2.0, -1.9), (3.0, -2.5), (4.1, -2.4)], .045, .20), ([(3.5, -2.8), (4.1, -4.3), (4.2, -5.9), (3.8, -7.4)], .045, .22), ([(2.6, -7.5), (2.95, -8.4), (2.9, -9.3)], .05, .14)],
        people={"caucasian": 1.0}, age=.66, muscle=.9, weight=.45, drop=.1000, shut=.07, folds="middle", deep=1.75,
        skin=dict(base=(.80, .51, .395), brow=(.80, .485, .375), jaw=(.775, .49, .38), flush=(.73, .355, .265), like="human_m_3", blush=.95, hair=(.62, .30, .13), scalp=.35, stubble=(.44, .215, .12), beard=.9, crease=(.56, .36, .29), mottle=.09),
        freckles=.15, spots=.8, brows=dict(like="human_m_3", col=(.58, .25, .095), vary=.11, n=1050, w=.019, long=1.1, soft=.36, tail=.95,
                   low=[(.80, .95), (1.70, 1.40), (2.75, 1.50), (3.79, 1.42), (4.7, 1.20)], high=[(.85, 1.95), (1.77, 2.38), (2.83, 2.52), (3.89, 2.42), (5.05, 1.70)]), wiry=True, stubble=(15000, .17, .3), shadow=.32, shine=.45,
        lash=(.24, .13, .08), iris=((.20, .25, .26), (.50, .57, .58)), white=(.74, .66, .58), glint=-.12, bright=.485, warm=((24, 26), (26, 29), (21, 24)), own=dict(style=17, tint="955832")),
    # Of African forebears, just past twenty: his first season at the big forge, and he can't believe his luck.
    2: person(
        "Of African forebears, about 22",
        "male", KIND, {"head/head-round": .5, "head/head-square": .0, "head/head-scale-horiz-incr": .5, "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-incr": .6, "cheek/{}-cheek-trans-up": .3, "chin/chin-width-incr": .35, "chin/chin-bones-incr": .15, "chin/chin-prominent-incr": .55,
                 "nose/nose-volume-incr": .7, "nose/nose-width1-decr": .0, "nose/nose-width2-incr": .6, "nose/nose-width3-incr": .75, "nose/nose-flaring-incr": .6, "nose/nose-point-width-incr": .5, "nose/nose-scale-vert-decr": .8, "nose/nose-trans-up": .7, "nose/nose-point-up": .4, "nose/nose-scale-depth-incr": .0, "nose/nose-trans-forward": .2,
                 "eyes/{}-eye-scale-incr": .75, "eyes/{}-eye-corner2-up": .3, "eyebrows/eyebrows-trans-down": .15, "eyebrows/eyebrows-trans-forward": .55, "eyebrows/eyebrows-angle-up": .1,
                 "mouth/mouth-trans-up": .8, "mouth/mouth-scale-horiz-incr": .55, "mouth/mouth-cupidsbow-incr": .4, "mouth/mouth-dimples-in": .4,
                 "asym/asym-brown-2-l": .35, "asym/asym-mouth-2-r": .35, "asym/asym-nose-1-l": .25, "asym/asym-eye-5-l": .25},
        {"mouth-corner-puller": 1.0, "eyebrows-{}-up": .25, "eye-{}-slit": .05},
        temples(.50) + [((6.2, -3.4, -2.8), 2.2, (.45, 0, .1)), ((5.2, -8.2, -2.0), 2.4, (-.08, .10, 0)), ((3.8, -2.5, .7), 1.6, (.14, .28, .32)), ((0, 4.6, 1.2), 2.4, (0, 0, .15)), ((2.6, 1.9, 2.0), 1.5, (0, -.05, .28))],
        people={"african": 1.0}, age=.0, muscle=.85, weight=.62, drop=.1010, shut=.05, folds="young", deep=1.2, dusk=True, moles=True,
        skin=dict(base=(.465, .29, .195), like="human_m_1", mottle=.055, stubble=(.12, .09, .08), beard=.6, hair=(.07, .055, .05)),
        brows=dict(like="human_m_1", n=900, thick=1.25, up=.05, soft=.42, vary=.045, tail=.8), stubble=(2600, .12, 1.2), shadow=.16, shine=.3,
        lash=(.045, .03, .025), lashes=1.3, iris=((.15, .08, .04), (.37, .20, .10)), white=(.78, .70, .63), glint=-.05, bright=.375, warm=WARM["dark"], own=dict(style=11, tint="2a1d17")),
    # From the high plateaus of the east, past seventy: he has heard this one before, and is waiting for the good part.
    3: person(
        "From the eastern heights, past 70",
        "male", KIND, {"head/head-diamond": .7, "head/head-square": .0, "head/head-scale-horiz-incr": .45, "head/head-age-incr": .4, "cheek/{}-cheek-bones-incr": 1.1, "cheek/{}-cheek-trans-up": .3, "cheek/{}-cheek-volume-incr": .0, "cheek/{}-cheek-volume-decr": .4, "cheek/{}-cheek-inner-decr": .35, "chin/chin-width-incr": .5, "chin/chin-bones-incr": .25, "chin/chin-prominent-incr": .6,
                 "nose/nose-volume-incr": .5, "nose/nose-width1-incr": .2, "nose/nose-width2-incr": .6, "nose/nose-width3-incr": .7, "nose/nose-point-width-incr": .7, "nose/nose-scale-vert-decr": .55, "nose/nose-trans-up": .6, "nose/nose-point-up": .15, "nose/nose-scale-depth-incr": .1, "nose/nose-trans-forward": .3,
                 "eyes/{}-eye-epicanthus-in": .35, "eyes/{}-eye-eyefold-convex": .4, "eyes/{}-eye-eyefold-down": .5, "eyes/{}-eye-bag-incr": .75, "eyes/{}-eye-corner2-down": .2, "eyes/{}-eye-scale-incr": .3, "eyebrows/eyebrows-trans-down": .05, "eyebrows/eyebrows-trans-forward": .25, "eyebrows/eyebrows-angle-up": .1,
                 "mouth/mouth-trans-up": .8, "mouth/mouth-upperlip-volume-decr": .3, "mouth/mouth-scale-horiz-incr": .5, "neck/neck-double-incr": .15, "ears/{}-ear-lobe-incr": .5, "ears/{}-ear-scale-vert-incr": .4,
                 "asym/asym-brown-1-l": .6, "asym/asym-mouth-1-r": .5, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .3},
        {"mouth-corner-puller": .62, "eye-{}-slit": .18, "eyebrows-left-up": .35, "eyebrows-{}-inner-up": .2},
        temples(.42) + [((6.2, -3.6, -3.2), 2.0, (.35, 0, .1)), ((5.2, -8.0, -2.0), 2.3, (-.10, 0, 0)), ((4.6, -5.4, .3), 1.6, (-.18, 0, -.15)), ((4.5, -2.1, .3), 1.5, (.18, .14, .28)), ((0, 4.6, 1.2), 2.4, (0, 0, .12))],
        people={"asian": 1.0}, age=.95, muscle=.65, weight=.48, drop=.1015, shut=.10, folds="old", deep=.75, spots=.6, hoary=True,
        skin=dict(base=(.72, .505, .355), like="human_m_3", blush=.95, brow=(.72, .505, .36), jaw=(.70, .50, .365), hair=(.86, .84, .80), scalp=.12, stubble=(.86, .84, .80), beard=.7, crease=(.64, .46, .37), upper=(.56, .335, .27), lower=(.62, .385, .315), mottle=.08),
        brows=dict(like="human_m_3", n=520, long=1.75, thick=1.0, up=.05, vary=.13), wiry=True, stubble=(3000, .20, .3), shadow=.04,
        lash=(.16, .11, .09), iris=((.12, .07, .04), (.31, .18, .10)), white=(.75, .68, .61), glint=-.13, bright=.47, warm=((19, 24), (22, 29), (20, 28)), own=dict(style=9, tint="c9c5bb")),
    # From the dry mountains of the south, about thirty-five: a nose to split stone with, and he doesn't say things twice.
    4: person(
        "From the southern mountains, about 35",
        "male", KIND, {"head/head-square": .35, "head/head-rectangular": .5, "head/head-scale-horiz-incr": .3, "cheek/{}-cheek-bones-incr": .75, "cheek/{}-cheek-volume-incr": .0, "cheek/{}-cheek-volume-decr": .5, "cheek/{}-cheek-inner-decr": .4, "chin/chin-width-incr": .7, "chin/chin-bones-incr": 1.1, "chin/chin-height-incr": .3, "chin/chin-cleft-incr": .8,
                 "nose/nose-volume-incr": .8, "nose/nose-hump-incr": 1.0, "nose/nose-point-down": .35, "nose/nose-width1-incr": .1, "nose/nose-width2-incr": .7, "nose/nose-width3-incr": .75, "nose/nose-point-width-incr": .6, "nose/nose-flaring-incr": .3, "nose/nose-scale-vert-decr": .0, "nose/nose-scale-depth-incr": .4, "nose/nose-trans-up": .5, "nose/nose-greek-incr": .3,
                 "eyes/{}-eye-scale-incr": .35, "eyes/{}-eye-eyefold-down": .35, "eyes/{}-eye-corner2-up": .1, "eyes/{}-eye-bag-incr": .25, "eyebrows/eyebrows-trans-down": .6, "eyebrows/eyebrows-trans-forward": .65,
                 "mouth/mouth-trans-up": .65, "mouth/mouth-scale-horiz-incr": .35, "mouth/mouth-lowerlip-volume-incr": .1, "mouth/mouth-cupidsbow-incr": .3,
                 "asym/asym-brown-2-r": .45, "asym/asym-mouth-2-l": .3, "asym/asym-nose-1-r": .35, "asym/asym-eye-5-r": .25},
        {"eyebrows-{}-down": .3, "mouth-corner-puller": .08, "eye-{}-slit": .05},
        [((5.9, 1.0, -.4), 1.7, (-.10, 0, -.10)), ((4.4, 4.6, .6), 1.9, (-.28, 0, -.35)), ((6.3, -2.9, -2.9), 1.9, (.95, 0, .1)), ((5.5, -8.1, -2.4), 1.7, (.50, -.15, .1)), ((4.4, -2.2, .3), 1.4, (.14, .05, .16)), ((0, 4.6, 1.2), 2.4, (0, 0, .15)), ((2.6, 1.9, 2.0), 1.5, (0, -.12, .25))],
        [([(.75, .7), (.62, 1.5), (.70, 2.3)], .045, .13), ([(-3.9, 3.3), (-3.6, 2.3), (-3.75, 1.2)], .05, .07), ([(-3.7, -1.3), (-3.9, -2.4), (-3.7, -3.6)], .045, .07)],
        people={"caucasian": .9, "asian": .1}, age=.18, muscle=.85, weight=.45, drop=.1030, shut=.06, folds="firm", deep=1.35, moles=True,
        skin=dict(base=(.665, .455, .32), like="human_m_2", blush=.75, jaw=(.60, .425, .315), hair=(.07, .055, .05), scalp=.6, stubble=(.12, .10, .095), beard=.75, crease=(.64, .46, .38), upper=(.52, .29, .24), lower=(.60, .35, .29), mottle=.055),
        brows=dict(like="human_m_2", col=(.135, .085, .06), n=1000, w=.016, soft=.30, vary=.05, long=.95, tail=.95, low=[(.55, 1.1), (1.5, 1.25), (2.8, 1.55), (4.1, 1.65), (5.2, 1.15)], high=[(.55, 2.05), (1.5, 2.4), (2.8, 2.6), (4.1, 2.35), (5.5, 1.3)]), stubble=(5200, .15, .3), shadow=.26, lid=.55,
        lash=(.045, .032, .028), lashes=1.3, iris=((.15, .085, .04), (.37, .23, .11)), white=(.77, .70, .63), glint=-.07, bright=.44, warm=WARM["brown"], own=dict(style=8, tint="1f1714")),
    # Of South Asian forebears, about sixty: heavy, comfortable, and first to laugh at his own jokes.
    5: person(
        "Of South Asian forebears, about 60",
        "male", KIND, {"head/head-round": .7, "head/head-square": .15, "head/head-fat-incr": .7, "head/head-scale-horiz-incr": .45, "cheek/{}-cheek-bones-incr": .3, "cheek/{}-cheek-volume-incr": 1.0, "cheek/{}-cheek-trans-down": .3, "chin/chin-width-incr": .35, "chin/chin-bones-incr": .0, "chin/chin-prominent-incr": .55,
                 "nose/nose-volume-incr": 1.0, "nose/nose-width2-incr": .55, "nose/nose-width3-incr": .7, "nose/nose-point-width-incr": 1.0, "nose/nose-scale-vert-decr": .3, "nose/nose-trans-up": .4, "nose/nose-hump-incr": .15, "nose/nose-point-down": .1, "nose/nose-scale-depth-incr": .2, "nose/nose-flaring-incr": .35,
                 "eyes/{}-eye-scale-incr": .6, "eyes/{}-eye-eyefold-down": .35, "eyes/{}-eye-bag-incr": .8, "eyes/{}-eye-corner2-down": .25, "eyebrows/eyebrows-trans-down": .1, "eyebrows/eyebrows-angle-up": .35, "eyebrows/eyebrows-trans-forward": .55,
                 "mouth/mouth-trans-up": .65, "mouth/mouth-scale-horiz-incr": .55, "mouth/mouth-lowerlip-volume-incr": .1, "neck/neck-double-incr": .8, "ears/{}-ear-lobe-incr": .4,
                 "asym/asym-brown-1-r": .4, "asym/asym-mouth-1-l": .4, "asym/asym-nose-3-l": .3, "asym/asym-eye-2-r": .3},
        {"mouth-corner-puller": 1.05, "eye-{}-slit": .2, "eyebrows-{}-inner-up": .4},
        temples(.42) + [((6.2, -3.4, -2.8), 2.2, (.25, 0, .1)), ((3.7, -2.9, .6), 1.7, (.10, .20, .36)), ((0, 4.6, 1.2), 2.4, (0, 0, .15)), ((5.0, -6.6, -.9), 2.2, (.55, -.2, .2))],
        [([(4.7, -.2), (5.3, -1.0), (5.5, -2.0)], .03, .10), ([(3.5, -2.8), (4.2, -4.2), (4.5, -5.8), (4.1, -7.4)], .04, .20)],
        people={"caucasian": .8, "african": .2}, age=.62, muscle=.6, weight=.95, drop=.1025, shut=.05, folds="middle", deep=1.35, spots=.3,
        skin=dict(base=(.60, .395, .265), like="human_m_1", blush=.7, jaw=(.565, .375, .26), hair=(.42, .39, .36), scalp=.18, stubble=(.44, .41, .38), beard=.65, crease=(.62, .46, .40), upper=(.46, .25, .20), lower=(.54, .305, .245), mottle=.07),
        brows=dict(like="human_m_3", col=(.27, .24, .22), vary=.09, n=900, w=.019, long=1.45, thick=1.35, up=.05, soft=.24), wiry=True, stubble=(6000, .16, .4), shadow=.12, lid=.45,
        lash=(.07, .05, .04), iris=((.14, .075, .04), (.34, .19, .10)), white=(.74, .66, .58), glint=-.10, bright=.435, warm=WARM["brown"], own=dict(style=21, tint="6f6a66")),
    # From the islands of the far south, about forty-five: built like the anvil, moved about as often.
    6: person(
        "From the far southern islands, about 45",
        "male", KIND, {"head/head-square": .55, "head/head-round": .25, "head/head-fat-incr": .35, "head/head-scale-horiz-incr": .5, "cheek/{}-cheek-bones-incr": .8, "cheek/{}-cheek-volume-incr": .45, "chin/chin-width-incr": .8, "chin/chin-bones-incr": .6, "chin/chin-prominent-incr": .5,
                 "nose/nose-volume-incr": .85, "nose/nose-width1-incr": .15, "nose/nose-width2-incr": .7, "nose/nose-width3-incr": 1.0, "nose/nose-flaring-incr": .5, "nose/nose-point-width-incr": .8, "nose/nose-scale-vert-decr": .55, "nose/nose-trans-up": .6, "nose/nose-scale-depth-incr": .05, "nose/nose-trans-forward": .2,
                 "eyes/{}-eye-scale-incr": .35, "eyes/{}-eye-eyefold-down": .45, "eyes/{}-eye-eyefold-convex": .2, "eyes/{}-eye-bag-incr": .4, "eyebrows/eyebrows-trans-down": .4, "eyebrows/eyebrows-trans-forward": .6,
                 "mouth/mouth-trans-up": .75, "mouth/mouth-scale-horiz-incr": .5, "mouth/mouth-lowerlip-volume-incr": .1, "mouth/mouth-cupidsbow-incr": .2, "neck/neck-double-incr": .25,
                 "asym/asym-brown-1-l": .35, "asym/asym-mouth-1-r": .3, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .3},
        {"mouth-corner-puller": .15, "eyebrows-{}-down": .15, "eye-{}-slit": .15},
        temples(.45) + [((6.2, -3.2, -2.8), 2.1, (.50, 0, .1)), ((5.4, -7.9, -2.2), 2.1, (.30, -.1, .1)), ((3.7, -2.7, .6), 1.6, (.08, .10, .18)), ((0, 4.6, 1.2), 2.4, (0, 0, .15)), ((2.6, 1.9, 2.0), 1.5, (0, -.08, .25))],
        [([(.66, .7), (.58, 1.5), (.68, 2.4)], .035, .13)],
        people={"asian": .5, "african": .5}, age=.34, muscle=.9, weight=.78, drop=.1015, shut=.06, folds="middle", deep=1.1, moles=True,
        skin=dict(base=(.53, .345, .23), like="human_m_2", blush=.55, jaw=(.49, .32, .22), hair=(.08, .06, .055), scalp=.5, stubble=(.13, .10, .09), beard=.75, crease=(.64, .48, .42), upper=(.41, .225, .185), lower=(.50, .28, .235), mottle=.06),
        brows=dict(like="human_m_2", col=(.075, .055, .048), n=1250, w=.019, soft=.4, thick=1.25, up=-.05, long=.85, tail=.85), stubble=(5600, .15, .8), shadow=.22, lid=.3,
        lash=(.045, .032, .028), iris=((.13, .07, .04), (.32, .18, .09)), white=(.74, .67, .59), glint=-.08, bright=.395, warm=WARM["brown"], own=dict(style=10, tint="211915")),
    # A northerner of twenty-eight: straw-haired, sunburnt, and that nose is not his first.
    7: person(
        "From the northern screes, about 28",
        "male", KIND, {"head/head-square": .5, "head/head-oval": .1, "head/head-scale-horiz-incr": .4, "cheek/{}-cheek-bones-incr": .8, "cheek/{}-cheek-volume-incr": .05, "cheek/{}-cheek-inner-decr": .15, "chin/chin-width-incr": .55, "chin/chin-bones-incr": .75, "chin/chin-prominent-incr": .9, "chin/chin-cleft-incr": .5,
                 "nose/nose-volume-incr": .45, "nose/nose-hump-incr": .55, "nose/nose-width1-incr": .1, "nose/nose-width2-incr": .75, "nose/nose-width3-incr": .5, "nose/nose-point-width-incr": .5, "nose/nose-point-up": .55, "nose/nose-scale-vert-decr": .6, "nose/nose-trans-up": .6, "nose/nose-scale-depth-incr": .1,
                 "eyes/{}-eye-scale-incr": .5, "eyes/{}-eye-corner2-down": .05, "eyebrows/eyebrows-trans-down": .3, "eyebrows/eyebrows-trans-forward": .55, "mouth/mouth-trans-up": .7, "mouth/mouth-scale-horiz-incr": .6, "mouth/mouth-upperlip-volume-decr": .2, "ears/{}-ear-wing-incr": .5,
                 "asym/asym-brown-2-r": .5, "asym/asym-mouth-2-l": .75, "asym/asym-nose-1-r": .95, "asym/asym-nose-4-r": .6, "asym/asym-eye-5-r": .3},
        {"mouth-corner-puller": .7, "eyebrows-right-down": .3, "eyebrows-left-up": .35, "eye-{}-slit": .1},
        temples(.40) + [((6.2, -3.0, -2.8), 2.0, (.45, 0, .1)), ((5.3, -8.0, -2.2), 1.9, (.25, -.1, .1)), ((3.6, -2.7, .7), 1.5, (.05, .16, .2)), ((0, 4.6, 1.2), 2.4, (0, 0, .15)), ((2.6, 1.9, 2.0), 1.5, (0, -.06, .25))],
        [([(2.9, 1.1), (3.15, 1.9), (3.3, 2.8)], .05, .07), ([(-1.5, -9.0), (-1.0, -9.6), (-.7, -10.3)], .045, .07)],
        people={"caucasian": 1.0}, age=.06, muscle=.85, weight=.5, drop=.1010, shut=.05, folds="firm", deep=1.2,
        skin=dict(base=(.84, .61, .485), like="human_m_3", blush=1.15, flush=(.80, .40, .31), jaw=(.80, .585, .47), hair=(.66, .48, .26), scalp=.4, stubble=(.66, .50, .30), beard=.55, crease=(.72, .50, .43), upper=(.66, .385, .33), lower=(.73, .45, .39), mottle=.065),
        freckles=.4, brows=dict(like="human_m_2", col=(.50, .345, .185), vary=.07, n=1100, w=.018, soft=.4, thick=1.15, long=.8, tail=.8), stubble=(5200, .15, .3), shadow=.08,
        lash=(.28, .18, .10), iris=((.12, .20, .27), (.36, .54, .66)), white=(.79, .73, .67), glint=-.06, bright=.515, warm=((19, 23), (22, 28), (19, 26)), own=dict(style=4, tint="a07a42")),
    # Of West African forebears, past seventy: has buried three forges and a great many arguments.
    8: person(
        "Of African forebears, past 70",
        "male", KIND, {"head/head-square": .3, "head/head-oval": .2, "head/head-age-incr": .35, "head/head-scale-horiz-incr": .4, "cheek/{}-cheek-bones-incr": 1.0, "cheek/{}-cheek-volume-incr": .0, "cheek/{}-cheek-volume-decr": .25, "chin/chin-width-incr": .6, "chin/chin-bones-incr": .5, "chin/chin-prominent-incr": .6,
                 "nose/nose-volume-incr": .8, "nose/nose-width2-incr": .55, "nose/nose-width3-incr": .85, "nose/nose-flaring-incr": .45, "nose/nose-point-width-incr": .7, "nose/nose-scale-vert-decr": .5, "nose/nose-trans-up": .6, "nose/nose-scale-depth-incr": .05, "nose/nose-trans-forward": .2,
                 "eyes/{}-eye-scale-incr": .4, "eyes/{}-eye-eyefold-down": .5, "eyes/{}-eye-bag-incr": .65, "eyes/{}-eye-corner2-down": .3, "eyebrows/eyebrows-trans-down": .1, "eyebrows/eyebrows-trans-forward": .55, "mouth/mouth-trans-up": .7, "mouth/mouth-scale-horiz-incr": .5, "mouth/mouth-upperlip-volume-decr": .3, "ears/{}-ear-lobe-incr": .45, "ears/{}-ear-scale-vert-incr": .3,
                 "asym/asym-brown-2-l": .4, "asym/asym-mouth-2-r": .35, "asym/asym-nose-1-l": .3, "asym/asym-eye-5-l": .35},
        {"mouth-corner-puller": .5, "eyebrows-{}-inner-up": .4, "eye-{}-slit": .15},
        temples(.42) + [((6.2, -3.4, -3.0), 2.0, (.40, 0, .1)), ((5.3, -8.0, -2.0), 2.2, (.05, 0, 0)), ((3.6, -2.7, .6), 1.6, (.06, .12, .2)), ((0, 4.6, 1.2), 2.4, (0, 0, .15))],
        people={"african": 1.0}, age=.92, muscle=.7, weight=.5, drop=.1020, shut=.05, folds="old", deep=.8, spots=.25, hoary=True, dusk=True, moles=True,
        skin=dict(base=(.385, .24, .165), like="human_m_1", blush=.55, hair=(.84, .82, .78), scalp=.14, stubble=(.82, .80, .77), beard=.7, crease=(.60, .48, .44), mottle=.06),
        brows=dict(like="human_m_3", col=(.72, .69, .65), n=780, long=1.35, thick=1.0, vary=.12, soft=.22), wiry=True, stubble=(4200, .17, 1.1), shadow=.04,
        lash=(.07, .05, .045), iris=((.12, .065, .04), (.31, .18, .10)), white=(.70, .62, .54), glint=-.11, bright=.33, warm=WARM["dark"], own=dict(style=8, tint="c2bdb3")),
}
