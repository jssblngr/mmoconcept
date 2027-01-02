"""The Human woman: what the figure needs, and five faces. How to write one of these: docs/art/looks/faces/README.md.

The cloak the hair tools mended ("mended") was tried and is not used: it leaves scraps of her ribbon, and two holes that
STUBS closes.
"""
import numpy as np

from face_person import WARM, person


STUBS = (((-.015, 1.480, .094), .030), ((.092, 1.476, .112), .042))


def pit(c):
    """Three triangles of her own throat, right of the middle, that stay: from her left one could see in behind them."""
    return np.linalg.norm(c - (-.011, 1.484, -.0595), axis=1) < .0105


def cut(c, tint, head):
    """Her neck stands clear of the hood, and her tied hair hangs behind it without touching. Only in the open throat
    are skin and shirt told apart by colour."""
    x, y, z = c.T
    r, g, b = tint.T
    out = np.hypot(x + .0025, z + .0265)
    tail = (y > 1.462) & (z > .050 + .73 * (1.53 - y)) & (np.abs(x) < .115)
    # It has grown into the hood at two places. A little of it stays there, as a dark fold, or there would be two holes.
    for at, wide in STUBS:
        tail &= np.linalg.norm(c - at, axis=1) > wide
    skin = (g / r < .70) & (r > .16)
    # Her shoulders stay and the new neck rises out of them. Behind, a strip of the old one stays at each side, inside the
    # new one, or one could see down between neck and hood. In front it would lie over the new skin like scales.
    ahead = np.abs(x) < -(z + .026) * .70
    side = ~ahead & (np.abs(x) > .018) & (z > -.070) & (y < np.where(z < np.where(x > 0, -.034, -.045), 1.5025, np.where(x > 0, 1.533, 1.522))) & (y > 1.45) & (out > .030)
    throat = (y > 1.448) & (out < np.where(ahead, .095, .046)) & skin
    return (y > 1.562) | tail | ((y > 1.50) & (out < .050) | throat) & ~side & ~pit(c)


BODY = dict(
    title="the Human woman",
    eyes=(.010, 1.6546, -.103),
    neck=(-.0025, -.0265, .0495),
    over=.001,                           # the painted face looks out from here; its skull and hair lean 9 mm to one side
    rest={"Chest": (0, 1.07641792, .00268702), "Head": (0, 1.53321183, .06618281)},
    cut=cut,
    # Her shoulders are no collar: the new neck goes straight down into them, and only the clothes hold it in.
    flesh=lambda c, tint, head: (tint[:, 2] / tint[:, 0] < .56) & (tint[:, 0] > .35) & (np.hypot(c[:, 0], c[:, 2] + .026) < .10) & (c[:, 1] > 1.44),
    scraps=1.43,
    tall=1.76,
)

# Grown women with ears of an ordinary size, a neck that is long and round, and nothing pointed.
KIND = {"ears/{}-ear-scale-decr": .2, "ears/{}-ear-wing-decr": .15, "neck/neck-scale-horiz-decr": .1, "neck/neck-scale-depth-decr": .2}

PEOPLE = {
    # The woman of the painting, set upright and even: about thirty, brown, sun on her cheekbones, a level look. Her
    # width, jaw, eyes, nose and mouth were measured on the painted figure.
    1: person(
        "The woman of the painting, about 30",
        "female", KIND, {"neck/neck-scale-horiz-decr": 0, "neck/neck-scale-horiz-incr": .25, "head/head-triangular": .06, "head/head-square": .12, "head/head-oval": .12, "cheek/{}-cheek-bones-incr": .85, "cheek/{}-cheek-volume-incr": .2, "chin/chin-prominent-incr": .5, "chin/chin-bones-incr": .15,
                   "nose/nose-scale-vert-decr": .3, "nose/nose-width1-decr": .35, "nose/nose-nostrils-width-incr": .3, "nose/nose-trans-forward": .2, "nose/nose-point-up": .9, "nose/nose-trans-up": .15, "nose/nose-volume-incr": .1, "nose/nose-point-width-incr": .3,
                   "eyes/{}-eye-trans-out": .78, "eyes/{}-eye-scale-incr": 1.45, "eyes/{}-eye-corner2-up": 1.3, "eyes/{}-eye-eyefold-down": .1, "eyes/{}-eye-eyefold-angle-up": .8,
                   "mouth/mouth-angles-up": .1, "mouth/mouth-cupidsbow-incr": .8, "mouth/mouth-trans-up": .12, "mouth/mouth-scale-horiz-decr": .2, "mouth/mouth-upperlip-volume-incr": .3, "mouth/mouth-lowerlip-volume-decr": .3,
                   "asym/asym-brown-1-l": .15, "asym/asym-mouth-1-r": .15, "asym/asym-nose-2-l": .2, "asym/asym-eye-3-l": .15},
        {"mouth-corner-puller": .16, "eye-{}-slit": .42},
        [((3.7, -2.7, .6), 1.6, (.04, .08, .12))],
        people={"african": .55, "caucasian": .45}, age=.05, muscle=.45, weight=.5, drop=.0985, shut=.06, folds="young", deep=1.1,
        skin=dict(base=(.60, .355, .232), like="human_m_1", brow=(.60, .355, .23), jaw=(.575, .335, .215), flush=(.635, .335, .22), blush=.6, mottle=.04, deep=(.475, .28, .195), upper=(.42, .215, .17), lower=(.56, .285, .235), wet=(.60, .30, .255), scalp=.35),
        freckles=.2, brows=dict(like="human_m_2", col=(.085, .058, .045), n=1500, soft=.8, long=.5,
                                low=[(1.2, 1.06), (2.08, 1.13), (3.05, 1.20), (4.15, 1.33), (4.9, 1.48), (5.6, 1.50)], high=[(1.2, 1.88), (2.07, 2.08), (3.17, 2.29), (4.46, 2.50), (5.05, 2.32), (5.75, 1.66)]), lashes=1.25,
        lash=(.03, .02, .016), iris=((.12, .07, .04), (0.33, 0.20, 0.10)), white=(.52, .46, .405), glint=-.05, bright=.435, warm=((18.5, 23), (23.5, 28.5), (22.5, 27)), own=dict(style=10, tint="2a1d16"), shine=1., lid=1.),
    # From the far north, just past twenty: long-faced, wind-pinked and freckled, about to laugh.
    2: person(
        "From the far north, about 21",
        "female", KIND, {"head/head-scale-horiz-decr": .15, "head/head-diamond": .4, "head/head-fat-decr": .1, "cheek/{}-cheek-bones-incr": .75, "cheek/{}-cheek-volume-incr": .25, "chin/chin-prominent-incr": .3, "chin/chin-width-decr": .3, "chin/chin-triangle": .15,
                   "nose/nose-width1-decr": .5, "nose/nose-width2-decr": .4, "nose/nose-width3-decr": .3, "nose/nose-greek-incr": .3, "nose/nose-point-up": .6, "nose/nose-scale-depth-incr": .15,
                   "eyes/{}-eye-scale-incr": 1.05, "eyes/{}-eye-corner2-up": .2, "eyes/{}-eye-trans-out": .3,
                   "mouth/mouth-scale-horiz-incr": .5, "mouth/mouth-dimples-in": .5, "mouth/mouth-cupidsbow-incr": .4, "mouth/mouth-upperlip-volume-incr": .1, "mouth/mouth-lowerlip-volume-incr": .1,
                   "asym/asym-brown-2-l": .3, "asym/asym-mouth-2-r": .35, "asym/asym-nose-1-l": .3, "asym/asym-eye-5-l": .25},
        {"mouth-corner-puller": .7, "eyebrows-{}-up": .15, "eye-{}-slit": .15},
        [((3.6, -3.0, .7), 1.6, (.06, .16, .22))],
        people={"caucasian": 1.0}, age=.0, muscle=.42, weight=.45, drop=.1035, shut=.055, folds="young", deep=1.2,
        skin=dict(base=(.89, .70, .595), like="human_m_3", jaw=(.875, .67, .56), flush=(.86, .55, .46), blush=.75, hair=(.70, .54, .34), scalp=.30, stubble=(.72, .58, .42), crease=(.76, .56, .50), upper=(.74, .42, .38), lower=(.80, .49, .44), wet=(.78, .42, .40), mottle=.05),
        freckles=.36, brows=dict(like="human_m_2", col=(.50, .36, .21), vary=.05, n=800, soft=.4, long=.55, low=[(1.0, 1.2), (2, 1.55), (3.3, 1.95), (4.4, 1.95), (5.4, 1.55)], high=[(1.0, 1.8), (2, 2.15), (3.3, 2.5), (4.4, 2.35), (5.6, 1.75)]), lashes=1.5,
        lash=(.24, .155, .10), iris=((.16, .22, .27), (0.46, 0.56, 0.62)), white=(0.80, 0.77, 0.72), glint=-.04, bright=.60, warm=((17, 22), (20.5, 27), (17.5, 25)), own=dict(style=9, tint="a8834c"), shine=.5, lid=.3),
    # From the islands, about forty: broad and heavy, with a smile that uses all of her face.
    3: person(
        "From the Pacific islands, about 40",
        "female", KIND, {"head/head-fat-incr": .6, "forehead/forehead-temple-incr": .5, "cheek/{}-cheek-volume-incr": .55, "cheek/{}-cheek-bones-incr": .8, "chin/chin-width-incr": .1, "chin/chin-prominent-incr": .35,
                   "nose/nose-width2-incr": .1, "nose/nose-nostrils-width-incr": .45, "nose/nose-volume-incr": .2, "nose/nose-point-width-incr": .5, "nose/nose-scale-vert-decr": .15, "nose/nose-trans-forward": .2, "nose/nose-point-up": .3,
                   "eyes/{}-eye-scale-incr": 1.0, "eyes/{}-eye-corner2-up": .5, "eyes/{}-eye-trans-out": .3,
                   "mouth/mouth-scale-horiz-incr": .55, "mouth/mouth-cupidsbow-incr": .45, "mouth/mouth-upperlip-volume-incr": .25, "mouth/mouth-lowerlip-volume-incr": .15, "neck/neck-double-incr": .8,
                   "asym/asym-brown-1-r": .35, "asym/asym-mouth-1-l": .35, "asym/asym-nose-3-l": .25, "asym/asym-eye-2-r": .25},
        {"mouth-corner-puller": .75, "eye-{}-slit": .2, "eyebrows-{}-up": .15},
        [((3.7, -2.8, .7), 1.8, (.06, .16, .26)), ((4.6, -7.2, -1.2), 2.0, (.15, -.1, .15))],
        [([(4.7, -.2), (5.3, -.7), (5.7, -1.3)], .02, .09)],
        people={"asian": .45, "african": .30, "caucasian": .25}, age=.12, muscle=.4, weight=.93, drop=.1045, shut=.055, folds="firm", deep=.7,
        skin=dict(base=(.69, .465, .31), like="human_m_2", jaw=(.665, .44, .29), flush=(.72, .42, .285), blush=.65, mottle=.045, upper=(.51, .265, .215), lower=(.62, .335, .28), wet=(.62, .31, .27), hair=(.07, .055, .05), scalp=.35),
        brows=dict(like="human_m_2", col=(.10, .07, .055), n=1200, soft=.6, long=.6, low=[(1.0, 1.05), (2, 1.45), (3.3, 1.9), (4.4, 1.95), (5.4, 1.55)], high=[(1.0, 1.75), (2, 2.15), (3.3, 2.55), (4.4, 2.45), (5.7, 1.8)]), lashes=1.3,
        lash=(.045, .03, .025), iris=((.12, .065, .035), (0.32, 0.18, 0.09)), white=(.60, .53, .46), glint=-.05, bright=.485, warm=((17.5, 24), (22, 29), (20.5, 28.5)), own=dict(style=6, tint="1d1512"), shine=.85, lid=.6),
    # From southern Asia, past fifty: a proud nose, great shadowed eyes, half a smile; she has heard this story before.
    4: person(
        "From southern Asia, about 52",
        "female", KIND, {"head/head-scale-horiz-decr": .15, "head/head-diamond": .5, "cheek/{}-cheek-bones-incr": .8, "cheek/{}-cheek-volume-incr": .1, "chin/chin-prominent-incr": .25, "chin/chin-width-decr": .35, "chin/chin-triangle": .1,
                   "nose/nose-scale-vert-incr": .15, "nose/nose-hump-incr": .45, "nose/nose-scale-depth-incr": .25, "nose/nose-point-down": .1, "nose/nose-width1-decr": .4, "nose/nose-width2-decr": .2, "nose/nose-nostrils-width-incr": .1,
                   "eyes/{}-eye-scale-incr": 1.35, "eyes/{}-eye-eyefold-down": .35, "eyes/{}-eye-bag-incr": .45, "eyes/{}-eye-corner2-up": .35, "eyes/{}-eye-trans-out": .25,
                   "mouth/mouth-scale-horiz-incr": .2, "mouth/mouth-upperlip-volume-incr": .1, "mouth/mouth-lowerlip-volume-incr": .3, "mouth/mouth-cupidsbow-incr": .6,
                   "asym/asym-brown-1-l": .7, "asym/asym-mouth-1-r": .8, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .3},
        {"mouth-corner-puller": .5, "eye-{}-slit": .3, "eyebrows-left-up": .5},
        [((3.6, -2.8, .7), 1.5, (.04, .10, .15))],
        people={"caucasian": .75, "asian": .15, "african": .1}, age=.5, muscle=.38, weight=.55, drop=.1040, shut=.055, folds="middle", deep=1.05,
        skin=dict(base=(.455, .285, .185), like="human_m_2", jaw=(.44, .27, .175), blush=.45, mottle=.05, upper=(.35, .17, .145), lower=(.46, .23, .195), wet=(.50, .245, .21), hair=(.12, .10, .095), scalp=.3, deep=(.23, .13, .095)),
        moles=True, dusk=True, brows=dict(like="human_m_2", col=(.10, .075, .065), n=950, soft=.5, long=.55, low=[(1.0, 1.15), (2, 1.6), (3.3, 2.1), (4.4, 2.05), (5.4, 1.5)], high=[(1.0, 1.8), (2, 2.2), (3.3, 2.62), (4.4, 2.42), (5.6, 1.68)]), lashes=1.3,
        lash=(.04, .025, .02), iris=((.10, .055, .035), (0.28, 0.155, 0.08)), white=(.56, .49, .42), glint=-.07, bright=.35, warm=WARM["dark"], own=dict(style=15, tint="3a3331"), shine=.9, lid=.8),
    # An elder of the high plains, past seventy: great cheekbones, a hawk's nose, and nothing left to prove.
    5: person(
        "Elder of the high plains, past 70",
        "female", KIND, {"head/head-age-incr": .3, "head/head-diamond": .4, "cheek/{}-cheek-bones-incr": 1.1, "cheek/{}-cheek-volume-decr": .25, "cheek/{}-cheek-inner-decr": .3, "chin/chin-prominent-incr": .45, "chin/chin-width-decr": .15,
                   "nose/nose-scale-vert-incr": .1, "nose/nose-hump-incr": .55, "nose/nose-width1-decr": .2, "nose/nose-volume-incr": .1, "nose/nose-scale-depth-incr": .25, "nose/nose-trans-forward": .3, "nose/nose-nostrils-width-incr": .15,
                   "eyes/{}-eye-epicanthus-in": .15, "eyes/{}-eye-eyefold-convex": .2, "eyes/{}-eye-eyefold-down": .45, "eyes/{}-eye-eyefold-angle-up": .5, "eyes/{}-eye-bag-incr": .4, "eyes/{}-eye-scale-incr": .7, "eyes/{}-eye-trans-out": .4, "eyes/{}-eye-corner2-up": .5,
                   "mouth/mouth-upperlip-volume-decr": .2, "mouth/mouth-scale-horiz-incr": .4, "mouth/mouth-cupidsbow-incr": .3,
                   "asym/asym-brown-2-r": .35, "asym/asym-mouth-2-l": .3, "asym/asym-nose-1-r": .3, "asym/asym-eye-5-r": .3},
        {"eyebrows-{}-extern-up": .3, "eye-{}-slit": .24, "mouth-corner-puller": .3},
        [((4.4, -2.0, .4), 1.5, (.10, .08, .2))],
        people={"asian": .7, "caucasian": .3}, age=.92, muscle=.4, weight=.46, drop=.1050, shut=.06, folds="old", deep=.72, spots=.35, hoary=True,
        skin=dict(base=(.66, .445, .31), like="human_m_2", jaw=(.635, .425, .295), blush=.65, hair=(.66, .64, .61), stubble=(.70, .68, .65), scalp=.12, crease=(.66, .47, .39), mottle=.075),
        brows=dict(like="human_m_2", col=(.34, .31, .285), vary=.09, n=620, soft=.28, long=.6, low=[(1.0, .85), (2, 1.25), (3.3, 1.75), (4.4, 1.9), (5.4, 1.65)], high=[(1.0, 1.5), (2, 1.9), (3.3, 2.32), (4.4, 2.35), (5.6, 1.85)]), lashes=.9,
        lash=(.14, .10, .085), iris=((.11, .065, .04), (0.29, 0.17, 0.10)), white=(.62, .56, .49), glint=-.12, bright=.45, warm=((17, 23), (21.5, 28), (20, 27)), own=dict(style=7, tint="9a9691"), shine=.4, lid=.3),
    # Of East Asian forebears, about twenty: a small round chin, a quick dark eye, and whatever it was, she did it.
    6: person(
        "Of East Asian forebears, about 20",
        "female", KIND, {"head/head-round": .55, "head/head-fat-incr": .1, "head/head-scale-vert-decr": .1, "cheek/{}-cheek-volume-incr": .5, "cheek/{}-cheek-bones-incr": .35, "chin/chin-width-decr": .45, "chin/chin-triangle": .35, "chin/chin-height-decr": .3, "chin/chin-prominent-incr": .15,
                   "nose/nose-scale-vert-decr": .4, "nose/nose-trans-forward": .3, "nose/nose-point-up": .5, "nose/nose-width2-decr": .15, "nose/nose-width3-decr": .2, "nose/nose-scale-depth-incr": .1, "nose/nose-point-width-incr": .1,
                   "eyes/{}-eye-epicanthus-in": .2, "eyes/{}-eye-eyefold-convex": .3, "eyes/{}-eye-corner2-up": .55, "eyes/{}-eye-scale-incr": 1.15, "eyes/{}-eye-trans-out": .2,
                   "mouth/mouth-scale-horiz-decr": .05, "mouth/mouth-cupidsbow-incr": .7, "mouth/mouth-upperlip-volume-incr": .05, "mouth/mouth-lowerlip-volume-incr": .2, "mouth/mouth-dimples-in": .6,
                   "asym/asym-brown-1-l": .4, "asym/asym-mouth-1-r": .75, "asym/asym-nose-2-l": .2, "asym/asym-eye-3-l": .2},
        {"mouth-corner-puller": .6, "eyebrows-left-up": .4, "eye-{}-slit": .1},
        [((3.6, -3.0, .7), 1.7, (.06, .14, .22))],
        people={"asian": 1.0}, age=.0, muscle=.4, weight=.52, drop=.0990, shut=.06, folds="young", deep=1.0,
        skin=dict(base=(.86, .68, .535), like="human_m_2", jaw=(.845, .66, .515), flush=(.84, .53, .42), blush=.8, mottle=.035, hair=(.08, .065, .06), scalp=.35, upper=(.68, .36, .32), lower=(.77, .45, .40), wet=(.75, .38, .35)),
        brows=dict(like="human_m_2", col=(.12, .085, .07), n=850, thick=.72, up=.05, soft=.45, long=.5), lashes=1.45,
        lash=(.045, .032, .028), iris=((.12, .065, .035), (.31, .18, .095)), white=(.76, .72, .66), glint=-.04, bright=.565, warm=((16, 22), (19.5, 27), (16, 24.5)), own=dict(style=5, tint="1b1716"), shine=.6, lid=.5),
    # A skipper's daughter and a skipper herself, about forty-five: salt-red, square-jawed, and she has seen worse weather.
    7: person(
        "From the western fishing ports, about 45",
        "female", KIND, {"mouth/mouth-lowerlip-volume-incr": 0.15, "head/head-oval": 0.3, "head/head-square": 0.1, "head/head-rectangular": 0.0, "head/head-fat-decr": .15, "cheek/{}-cheek-bones-incr": .9, "cheek/{}-cheek-volume-decr": .2, "cheek/{}-cheek-inner-decr": .15, "chin/chin-width-incr": 0.05, "chin/chin-prominent-incr": 0.45, "chin/chin-bones-incr": 0.2, "chin/chin-cleft-incr": 0.1,
                   "nose/nose-hump-incr": .45, "nose/nose-scale-depth-incr": .3, "nose/nose-width2-incr": .1, "nose/nose-point-width-incr": .25, "nose/nose-volume-incr": .15, "nose/nose-scale-vert-incr": .05,
                   "eyes/{}-eye-scale-incr": 1.0, "eyes/{}-eye-eyefold-down": .35, "eyes/{}-eye-bag-incr": .35, "eyes/{}-eye-corner2-down": 0.0, "eyes/{}-eye-trans-out": .25, "eyebrows/eyebrows-trans-down": .2,
                   "mouth/mouth-scale-horiz-incr": 0.35, "mouth/mouth-upperlip-volume-decr": 0.05, "mouth/mouth-cupidsbow-incr": 0.5, "neck/neck-scale-horiz-incr": .2,
                   "asym/asym-brown-2-r": .4, "asym/asym-mouth-2-l": .5, "asym/asym-nose-1-r": .45, "asym/asym-eye-5-r": .3},
        {"mouth-corner-puller": .45, "eye-{}-slit": .28, "eyebrows-{}-down": .12},
        [((3.6, -2.8, .7), 1.5, (.03, .10, .14)), ((4.6, -6.0, -.4), 1.7, (-.05, 0, -.1))],
        [([(4.7, -.2), (5.3, -.9), (5.6, -1.7)], .03, .09), ([(4.7, .05), (5.4, .4), (5.9, .8)], .025, .08)],
        people={"caucasian": 1.0}, age=.42, muscle=0.48, weight=0.42, drop=.1075, shut=.055, folds="middle", deep=1.15,
        skin=dict(base=(.83, .61, .495), like="human_m_3", jaw=(.805, .59, .48), flush=(.78, .42, .335), blush=1.1, hair=(.46, .22, .11), scalp=.3, stubble=(.50, .28, .17), crease=(.70, .49, .41), upper=(.64, .345, .30), lower=(.72, .42, .37), wet=(.72, .38, .35), mottle=.075),
        freckles=.6, brows=dict(like="human_m_2", col=(.38, .20, .11), vary=.06, n=950, thick=.9, soft=.42, long=.65), lashes=1.15,
        lash=(.17, .095, .06), iris=((.13, .20, .17), (.36, .50, .43)), white=(.76, .71, .65), glint=-.07, bright=.525, warm=WARM["fair"], own=dict(style=24, tint="6e331c"), shine=.5, lid=.25),
    # Of East African forebears, past sixty: fine bones, silver in her hair, and the room goes quiet by itself.
    8: person(
        "Of East African forebears, past 60",
        "female", KIND, {"chin/chin-triangle": 0.25, "head/head-oval": 0.45, "head/head-scale-horiz-decr": .15, "head/head-fat-decr": .2, "forehead/forehead-scale-vert-incr": .15, "cheek/{}-cheek-bones-incr": 1.15, "cheek/{}-cheek-volume-decr": 0.05, "cheek/{}-cheek-inner-decr": .15, "chin/chin-width-decr": 0.7, "chin/chin-prominent-incr": 0.3, "chin/chin-bones-incr": 0.0,
                   "nose/nose-width1-decr": .5, "nose/nose-width2-decr": .35, "nose/nose-width3-decr": .2, "nose/nose-scale-vert-incr": .15, "nose/nose-trans-forward": .25, "nose/nose-flaring-decr": .1,
                   "eyes/{}-eye-scale-incr": 1.3, "eyes/{}-eye-trans-out": .3, "eyes/{}-eye-corner2-up": .5, "eyes/{}-eye-eyefold-down": .25, "eyes/{}-eye-bag-incr": .3,
                   "mouth/mouth-cupidsbow-incr": .6, "mouth/mouth-scale-horiz-incr": .2, "mouth/mouth-upperlip-volume-decr": 0.0,
                   "asym/asym-brown-1-r": .3, "asym/asym-mouth-1-l": .3, "asym/asym-nose-3-l": .2, "asym/asym-eye-2-r": .25},
        {"mouth-corner-puller": .42, "eye-{}-slit": .22, "eyebrows-{}-up": .15},
        [((3.7, -2.5, .7), 1.5, (.06, .14, .2)), ((0, 1.6, 2.4), 1.6, (0, -.06, .06))],
        [([(4.7, -.2), (5.3, -.8), (5.7, -1.6)], .02, .09)],
        people={"african": .9, "caucasian": .1}, age=0.52, muscle=0.36, weight=0.42, drop=.1060, shut=.05, folds="middle", deep=1.0, dusk=True, moles=True, spots=.2,
        skin=dict(base=(.365, .225, .155), like="human_m_1", jaw=(.355, .215, .148), blush=.6, mottle=.05, hair=(.45, .43, .41), scalp=.25, stubble=(.40, .38, .36), upper=(.31, .155, .135), lower=(.42, .215, .185), wet=(.48, .24, .21)),
        brows=dict(like="human_m_1", col=(.055, .042, .038), vary=.04, n=1150, thick=0.75, up=.2, soft=.45, long=.5), lashes=1.5,
        lash=(.035, .024, .02), iris=((.12, .06, .035), (.30, .165, .09)), white=(.66, .59, .52), glint=-.08, bright=.315, warm=WARM["dark"], own=dict(style=12, tint="8d8782"), shine=.9, lid=.8),
}
