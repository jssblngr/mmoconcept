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
RIGHT = [(.870, .092), (1.075, .098), (1.090, .084), (1.120, .083), (1.150, .088), (1.180, .100), (1.300, .110)]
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


# His forehead is narrow and his skull with it: the width is in the cheekbones. Without this the brow stands out past the hair.
TEMPLES = [((5.9, 1.0, -.4), 1.7, (-.80, 0, -.40)), ((4.6, 4.2, .6), 2.0, (-.35, 0, -.35))]
JAW = [((6.2, -3.4, -2.8), 2.2, (.60, 0, .1)), ((5.2, -8.2, -2.0), 2.2, (.55, -.15, .1))]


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
        "male", KIND, {"head/head-scale-horiz-incr": .8, "head/head-square": .7, "cheek/{}-cheek-volume-incr": .5, "chin/chin-width-incr": 1.0, "chin/chin-bones-incr": .9,
                 "nose/nose-volume-incr": .8, "nose/nose-width1-decr": .2, "nose/nose-width2-incr": .8, "nose/nose-width3-incr": 1.3, "nose/nose-point-width-incr": 1.0, "nose/nose-scale-vert-decr": .9, "nose/nose-trans-up": 1.0, "nose/nose-point-up": .75, "nose/nose-hump-incr": .6, "nose/nose-flaring-incr": .5, "nose/nose-scale-depth-incr": .0, "nose/nose-scale-depth-decr": .45,
                 "eyes/{}-eye-bag-incr": .5, "eyes/{}-eye-eyefold-down": .7, "eyes/{}-eye-corner2-down": .15, "eyes/{}-eye-trans-out": .1, "mouth/mouth-trans-up": 1.2, "mouth/mouth-upperlip-volume-decr": .3, "eyebrows/eyebrows-angle-down": .2, "eyebrows/eyebrows-trans-down": .8, "eyebrows/eyebrows-trans-forward": .45,
                 "asym/asym-brown-1-r": .3, "asym/asym-mouth-1-l": .3, "asym/asym-nose-3-l": .25, "asym/asym-eye-2-r": .3},
        {"eyebrows-{}-down": .45, "mouth-corner-puller": .15},
        TEMPLES + JAW + [((3.8, -2.2, .7), 1.5, (.12, .2, .22)), ((0, -3.5, 4.4), .9, (0, .10, -.45)), ((0, 4.6, 1.2), 2.4, (0, 0, .15))],
        [([(.80, .6), (.62, 1.5), (.74, 2.6)], .075, .16), ([(4.7, -.2), (5.3, -1.0), (5.5, -2.0)], .025, .10)],
        people={"caucasian": 1.0}, age=.5, muscle=.9, weight=.62, drop=.0985, shut=.06, folds="middle", deep=1.1,
        skin=dict(base=(.80, .545, .42), like="human_m_3", blush=1.3, hair=(.62, .30, .13), scalp=.35, stubble=(.56, .30, .17), beard=.6, crease=(.64, .42, .34), mottle=.07),
        brows=dict(like="human_m_3", col=(.60, .30, .14), vary=.07, n=1500, w=.021, long=.90, soft=.45, tail=.75,
                   low=[(.64, 1.15), (1.55, 1.42), (2.7, 1.52), (3.65, 1.60), (4.5, 1.45)], high=[(.66, 2.1), (1.47, 2.62), (2.75, 2.85), (3.8, 2.75), (4.7, 1.75)]), wiry=True, spots=.3, stubble=(6500, .14, .3), shadow=.10,
        lash=(.30, .16, .10), iris=((.22, .27, .29), (.52, .60, .62)), white=(.77, .70, .63), glint=-.10, bright=.49, warm=((22, 26), (24, 30), (20, 26)), own=dict(style=2, tint="955832")),
    # Of African forebears, just past twenty: his first season at the big forge, and he can't believe his luck.
    2: person(
        "Of African forebears, about 22",
        "male", KIND, {"head/head-round": .5, "head/head-square": .2, "head/head-scale-horiz-incr": .6, "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-incr": .55, "chin/chin-width-incr": .75, "chin/chin-bones-incr": .55, "chin/chin-prominent-incr": .5,
                 "nose/nose-volume-incr": .7, "nose/nose-width1-decr": .0, "nose/nose-width2-incr": .6, "nose/nose-width3-incr": .75, "nose/nose-flaring-incr": .6, "nose/nose-point-width-incr": .5, "nose/nose-scale-vert-decr": .8, "nose/nose-trans-up": .7, "nose/nose-point-up": .4, "nose/nose-scale-depth-incr": .0, "nose/nose-trans-forward": .2,
                 "eyes/{}-eye-scale-incr": .75, "eyes/{}-eye-corner2-up": .3, "eyebrows/eyebrows-trans-down": .15, "eyebrows/eyebrows-trans-forward": .55, "eyebrows/eyebrows-angle-up": .1,
                 "mouth/mouth-trans-up": .8, "mouth/mouth-scale-horiz-incr": .55, "mouth/mouth-cupidsbow-incr": .4, "mouth/mouth-dimples-in": .4,
                 "asym/asym-brown-2-l": .35, "asym/asym-mouth-2-r": .35, "asym/asym-nose-1-l": .25, "asym/asym-eye-5-l": .25},
        {"mouth-corner-puller": 1.0, "eyebrows-{}-up": .25, "eye-{}-slit": .05},
        TEMPLES + JAW + [((3.6, -2.7, .7), 1.6, (.10, .24, .30)), ((0, 4.6, 1.2), 2.4, (0, 0, .15)), ((2.6, 1.9, 2.0), 1.5, (0, -.05, .28))],
        people={"african": 1.0}, age=.0, muscle=.85, weight=.62, drop=.1010, shut=.05, folds="young", deep=1.2, dusk=True, moles=True,
        skin=dict(base=(.465, .29, .195), like="human_m_1", mottle=.055, stubble=(.12, .09, .08), beard=.6, hair=(.07, .055, .05)),
        brows=dict(like="human_m_1", n=1500, thick=1.3, up=.05, soft=.6), stubble=(2600, .12, 1.2), shadow=.16, shine=.3,
        lash=(.045, .03, .025), lashes=1.3, iris=((.15, .08, .04), (.37, .20, .10)), white=(.78, .70, .63), glint=-.05, bright=.375, warm=WARM["dark"], own=dict(style=11, tint="2a1d17")),
    # From the high plateaus of the east, past seventy: he has heard this one before, and is waiting for the good part.
    3: person(
        "From the eastern heights, past 70",
        "male", KIND, {"head/head-diamond": .35, "head/head-square": .3, "head/head-age-incr": .4, "cheek/{}-cheek-bones-incr": 1.1, "cheek/{}-cheek-trans-up": .3, "cheek/{}-cheek-volume-incr": .1, "cheek/{}-cheek-inner-decr": .2, "chin/chin-width-incr": .7, "chin/chin-bones-incr": .5, "chin/chin-prominent-incr": .6,
                 "nose/nose-volume-incr": .5, "nose/nose-width1-incr": .2, "nose/nose-width2-incr": .6, "nose/nose-width3-incr": .7, "nose/nose-point-width-incr": .7, "nose/nose-scale-vert-decr": .55, "nose/nose-trans-up": .6, "nose/nose-point-up": .15, "nose/nose-scale-depth-incr": .1, "nose/nose-trans-forward": .3,
                 "eyes/{}-eye-epicanthus-in": .35, "eyes/{}-eye-eyefold-convex": .4, "eyes/{}-eye-eyefold-down": .5, "eyes/{}-eye-bag-incr": .75, "eyes/{}-eye-corner2-down": .2, "eyes/{}-eye-scale-incr": .3, "eyebrows/eyebrows-trans-down": .05, "eyebrows/eyebrows-trans-forward": .25, "eyebrows/eyebrows-angle-up": .1,
                 "mouth/mouth-trans-up": .8, "mouth/mouth-upperlip-volume-decr": .3, "mouth/mouth-scale-horiz-incr": .5, "neck/neck-double-incr": .15, "ears/{}-ear-lobe-incr": .5, "ears/{}-ear-scale-vert-incr": .4,
                 "asym/asym-brown-1-l": .6, "asym/asym-mouth-1-r": .5, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .3},
        {"mouth-corner-puller": .62, "eye-{}-slit": .18, "eyebrows-left-up": .35, "eyebrows-{}-inner-up": .2},
        TEMPLES + JAW + [((4.4, -2.1, .4), 1.5, (.16, .14, .26)), ((0, 4.6, 1.2), 2.4, (0, 0, .12))],
        people={"asian": 1.0}, age=.95, muscle=.65, weight=.48, drop=.1015, shut=.10, folds="old", deep=.75, spots=.6, hoary=True,
        skin=dict(base=(.72, .505, .355), like="human_m_3", blush=.95, brow=(.72, .505, .36), jaw=(.70, .50, .365), hair=(.86, .84, .80), scalp=.12, stubble=(.86, .84, .80), beard=.7, crease=(.64, .46, .37), upper=(.56, .335, .27), lower=(.62, .385, .315), mottle=.08),
        brows=dict(like="human_m_3", n=560, long=1.7, thick=.95, up=.05), wiry=True, stubble=(3000, .20, .3), shadow=.04,
        lash=(.16, .11, .09), iris=((.12, .07, .04), (.31, .18, .10)), white=(.75, .68, .61), glint=-.13, bright=.47, warm=((19, 24), (22, 29), (20, 28)), own=dict(style=9, tint="c9c5bb")),
    # From the dry mountains of the south, about thirty-five: a nose to split stone with, and he doesn't say things twice.
    4: person(
        "From the southern mountains, about 35",
        "male", KIND, {"head/head-square": .45, "head/head-rectangular": .25, "head/head-scale-horiz-incr": .65, "cheek/{}-cheek-bones-incr": .75, "cheek/{}-cheek-volume-incr": .0, "cheek/{}-cheek-volume-decr": .25, "cheek/{}-cheek-inner-decr": .25, "chin/chin-width-incr": .8, "chin/chin-bones-incr": .85, "chin/chin-cleft-incr": .5,
                 "nose/nose-volume-incr": .8, "nose/nose-hump-incr": 1.0, "nose/nose-point-down": .35, "nose/nose-width1-incr": .1, "nose/nose-width2-incr": .7, "nose/nose-width3-incr": .75, "nose/nose-point-width-incr": .6, "nose/nose-flaring-incr": .3, "nose/nose-scale-vert-decr": .0, "nose/nose-scale-depth-incr": .4, "nose/nose-trans-up": .5, "nose/nose-greek-incr": .3,
                 "eyes/{}-eye-scale-incr": .35, "eyes/{}-eye-eyefold-down": .35, "eyes/{}-eye-corner2-up": .1, "eyes/{}-eye-bag-incr": .25, "eyebrows/eyebrows-trans-down": .6, "eyebrows/eyebrows-trans-forward": .65,
                 "mouth/mouth-trans-up": .65, "mouth/mouth-scale-horiz-incr": .35, "mouth/mouth-lowerlip-volume-incr": .1, "mouth/mouth-cupidsbow-incr": .3,
                 "asym/asym-brown-2-r": .45, "asym/asym-mouth-2-l": .3, "asym/asym-nose-1-r": .35, "asym/asym-eye-5-r": .25},
        {"eyebrows-{}-down": .3, "mouth-corner-puller": .08, "eye-{}-slit": .05},
        TEMPLES + JAW + [((4.4, -2.2, .3), 1.4, (.10, .08, .16)), ((0, 4.6, 1.2), 2.4, (0, 0, .15)), ((2.6, 1.9, 2.0), 1.5, (0, -.12, .25))],
        [([(.75, .7), (.62, 1.5), (.70, 2.3)], .045, .13), ([(-3.9, 3.3), (-3.6, 2.3), (-3.75, 1.2)], .05, .07), ([(-3.7, -1.3), (-3.9, -2.4), (-3.7, -3.6)], .045, .07)],
        people={"caucasian": .9, "asian": .1}, age=.18, muscle=.85, weight=.45, drop=.1030, shut=.06, folds="firm", deep=1.35, moles=True,
        skin=dict(base=(.665, .455, .32), like="human_m_2", blush=.75, jaw=(.60, .425, .315), hair=(.07, .055, .05), scalp=.6, stubble=(.12, .10, .095), beard=.75, crease=(.64, .46, .38), upper=(.52, .29, .24), lower=(.60, .35, .29), mottle=.055),
        brows=dict(like="human_m_2", col=(.065, .047, .04), n=2300, soft=.7, long=.8, tail=.8, low=[(.45, 1.1), (1.5, 1.25), (2.8, 1.5), (4.1, 1.55), (5.2, 1.0)], high=[(.45, 2.0), (1.5, 2.4), (2.8, 2.7), (4.1, 2.45), (5.5, 1.2)]), stubble=(5200, .15, .3), shadow=.26, lid=.55,
        lash=(.045, .032, .028), lashes=1.3, iris=((.15, .085, .04), (.37, .23, .11)), white=(.77, .70, .63), glint=-.07, bright=.44, warm=WARM["brown"], own=dict(style=8, tint="1f1714")),
    # Of South Asian forebears, about sixty: heavy, comfortable, and first to laugh at his own jokes.
    5: person(
        "Of South Asian forebears, about 60",
        "male", KIND, {"head/head-round": .7, "head/head-square": .15, "head/head-fat-incr": .7, "cheek/{}-cheek-bones-incr": .5, "cheek/{}-cheek-volume-incr": .85, "chin/chin-width-incr": .7, "chin/chin-bones-incr": .3, "chin/chin-prominent-incr": .5,
                 "nose/nose-volume-incr": 1.0, "nose/nose-width2-incr": .55, "nose/nose-width3-incr": .7, "nose/nose-point-width-incr": 1.0, "nose/nose-scale-vert-decr": .3, "nose/nose-trans-up": .4, "nose/nose-hump-incr": .15, "nose/nose-point-down": .1, "nose/nose-scale-depth-incr": .2, "nose/nose-flaring-incr": .35,
                 "eyes/{}-eye-scale-incr": .6, "eyes/{}-eye-eyefold-down": .35, "eyes/{}-eye-bag-incr": .8, "eyes/{}-eye-corner2-down": .25, "eyebrows/eyebrows-trans-down": .1, "eyebrows/eyebrows-angle-up": .35, "eyebrows/eyebrows-trans-forward": .55,
                 "mouth/mouth-trans-up": .65, "mouth/mouth-scale-horiz-incr": .55, "mouth/mouth-lowerlip-volume-incr": .1, "neck/neck-double-incr": .5, "ears/{}-ear-lobe-incr": .4,
                 "asym/asym-brown-1-r": .4, "asym/asym-mouth-1-l": .4, "asym/asym-nose-3-l": .3, "asym/asym-eye-2-r": .3},
        {"mouth-corner-puller": 1.05, "eye-{}-slit": .2, "eyebrows-{}-inner-up": .4},
        TEMPLES + JAW + [((3.7, -2.7, .6), 1.7, (.12, .28, .36)), ((0, 4.6, 1.2), 2.4, (0, 0, .15)), ((5.0, -5.6, -.8), 2.0, (.35, -.1, .15))],
        [([(4.7, -.2), (5.3, -1.0), (5.5, -2.0)], .03, .10), ([(3.5, -2.8), (4.2, -4.2), (4.5, -5.8), (4.1, -7.4)], .04, .20)],
        people={"caucasian": .8, "african": .2}, age=.62, muscle=.6, weight=.95, drop=.1025, shut=.05, folds="middle", deep=1.35, spots=.3,
        skin=dict(base=(.60, .395, .265), like="human_m_1", blush=.7, jaw=(.565, .375, .26), hair=(.42, .39, .36), scalp=.18, stubble=(.44, .41, .38), beard=.65, crease=(.62, .46, .40), upper=(.46, .25, .20), lower=(.54, .305, .245), mottle=.07),
        brows=dict(like="human_m_3", col=(.27, .24, .22), vary=.09, n=1400, long=1.3, thick=1.35, up=.05, soft=.35), wiry=True, stubble=(6000, .16, .4), shadow=.12, lid=.45,
        lash=(.07, .05, .04), iris=((.14, .075, .04), (.34, .19, .10)), white=(.74, .66, .58), glint=-.10, bright=.435, warm=WARM["brown"], own=dict(style=21, tint="6f6a66")),
}
