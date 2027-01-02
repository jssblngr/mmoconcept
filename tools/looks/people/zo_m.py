"""The Ghorak Zo man: what the figure needs, and five faces. How to write one of these: docs/art/looks/faces/README.md."""
import numpy as np
from face_person import WARM, person

# Giants: a heavy brow, a broad jaw, a large strong nose, and a thick neck that runs straight into the shoulders.
KIND = {"head/head-square": .55, "head/head-scale-horiz-incr": .45,
        "chin/chin-width-incr": .9, "chin/chin-bones-incr": .8, "chin/chin-prominent-incr": .9, "chin/chin-prognathism-incr": .45, "chin/chin-height-incr": .25, "mouth/mouth-trans-forward": .3,
        "nose/nose-volume-incr": .5, "nose/nose-width2-incr": .35, "nose/nose-width3-incr": .3, "nose/nose-scale-depth-incr": .4,
        "eyebrows/eyebrows-trans-forward": .1, "eyebrows/eyebrows-trans-down": .35, "forehead/forehead-temple-incr": .5,
        "neck/neck-scale-horiz-incr": .35, "neck/neck-scale-depth-incr": .4}

# The join of new neck to bare painted shoulder (face_join.py): high at the nape, low at the throat.
JOIN = [(0, 1.872), (25, 1.877), (-25, 1.877), (50, 1.892), (-50, 1.892), (90, 1.915), (-90, 1.912), (135, 1.918), (-135, 1.916), (180, 1.918)]
A, Y = np.array(sorted(JOIN)).T


def cut(c, tint, head):
    """All above the join. No cloth reaches so high on him."""
    az = np.degrees(np.arctan2(c[:, 0], .035 - c[:, 2]))
    line = np.interp(az, np.r_[A[-2] - 360, A], np.r_[Y[-1], Y])
    return (c[:, 1] > line + .007) & (np.hypot(c[:, 0], c[:, 2] - .035) < .25)


BODY = dict(
    title="the Zo man",
    eyes=(0, 2.032, -.0675),              # between the eyeballs, on the worked head
    neck=(0, .035, .078),                # middle of the neck (x, z) and how thick it is, on the figure
    over=0,
    crown=[(50, .108), (55, .096), (61, .082), (69, .068), (80, .060), (100, .059), (122, .065), (146, .077), (162, .089), (175, .096)],
    swell=.0005,                         # his cropped hair is thin and his crown bare: the skull may not swell into it
    rest={"Chest": (0, 1.30028, .00352), "Head": (0, 1.9164, -.0058)},
    cut=cut, join=JOIN,
    scraps=1.95,
    tall=2.13,
)

# Red and yellow in the dark, middle and light parts, measured off his painted face, crown and arms.
ZO = ((18, 26), (21, 30), (20, 31))

PEOPLE = {
    # The man of the painting, set upright: about fifty, a brow like a lintel, frowning at the weather and not at you.
    1: person(
        "The man of the painting, about 50",
        "male", KIND, {"cheek/{}-cheek-bones-incr": .9, "cheek/{}-cheek-volume-decr": .1, "cheek/{}-cheek-inner-decr": .15, "chin/chin-cleft-incr": .8,
                 "nose/nose-volume-incr": .75, "nose/nose-width2-incr": .8, "nose/nose-width3-incr": 1.0, "nose/nose-point-width-incr": 1.0, "nose/nose-hump-incr": .35, "nose/nose-scale-vert-decr": .45, "nose/nose-scale-depth-incr": .15, "nose/nose-flaring-incr": .35, "nose/nose-point-up": .15,
                 "eyes/{}-eye-bag-incr": .4, "eyes/{}-eye-eyefold-down": .5, "eyes/{}-eye-scale-incr": .15, "mouth/mouth-scale-horiz-incr": .8, "mouth/mouth-upperlip-volume-decr": .25, "mouth/mouth-lowerlip-volume-incr": .1, "eyebrows/eyebrows-angle-down": .45,
                 "asym/asym-brown-1-r": .2, "asym/asym-mouth-1-l": .3, "asym/asym-nose-3-l": .3, "asym/asym-eye-2-r": .3},
        {"eyebrows-{}-down": .6, "mouth-corner-puller": .2},
        [((5.0, -7.8, -1.8), 2.0, (.25, -.1, .1)), ((3.6, -2.7, .7), 1.4, (.08, .1, .15)), ((0, 4.6, 1.2), 2.4, (0, 0, .42)), ((3.0, 4.3, .4), 2.0, (.05, 0, .38)), ((5.0, 1.7, -.3), 1.5, (-.30, -.12, -.20))],
        [([(4.7, -.2), (5.3, -1.0), (5.5, -2.0)], .025, .10), ([(.80, .6), (.62, 1.5), (.74, 2.6)], .075, .16), ([(-3.6, 3.3), (-1.8, 3.8), (0, 3.55), (1.8, 3.8), (3.6, 3.3)], .035, .12), ([(-3.8, 4.7), (-1.9, 5.1), (0, 4.85), (1.9, 5.1), (3.8, 4.6)], .040, .13), ([(-3.0, 6.0), (-1.4, 6.3), (.2, 6.1), (1.8, 6.35), (3.0, 6.0)], .028, .12), ([(3.7, -2.3), (4.4, -3.9), (4.6, -5.8), (4.2, -7.6)], .06, .24)],
        people={"caucasian": .7, "african": .3}, age=.45, muscle=.95, weight=.62, drop=.1240, shut=.06, folds="middle", deep=2.0,
        skin=dict(base=(.76, .49, .325), brow=(.77, .50, .345), like="human_m_3", blush=.75, hair=(.17, .13, .10), scalp=.05, stubble=(.195, .145, .11), beard=.8, crease=(.60, .40, .32), upper=(.62, .37, .29), lower=(.68, .42, .33), mottle=.07), spots=.35,
        brows=dict(like="human_m_3", col=(.235, .145, .145), vary=.05, n=950, w=.020, long=.75, curl=.35, soft=.36, low=[(.70, .95), (1.8, .98), (3.0, .92), (4.0, .45), (4.9, -.15)], high=[(.70, 1.95), (1.8, 2.00), (3.0, 1.88), (4.0, 1.28), (5.0, .20)]), stubble=(10000, .14, .3), shadow=.18, burns=(5200, .42),
        lash=(.09, .06, .05), iris=((.13, .08, .045), (0.32, 0.21, 0.12)), white=(0.74, 0.66, 0.58), glint=-.12, bright=.445, warm=ZO, own=dict(style=1, tint="412f23")),
    # Not much past twenty, from the islands: as broad as a door already, and pleased to see you.
    2: person(
        "Young islander, about 22",
        "male", KIND, {"head/head-round": .35, "head/head-square": .35, "cheek/{}-cheek-bones-incr": .6, "cheek/{}-cheek-volume-incr": .45, "chin/chin-bones-incr": .55, "chin/chin-height-incr": .1,
                 "nose/nose-width1-decr": .1, "nose/nose-width3-incr": .7, "nose/nose-flaring-incr": .5, "nose/nose-point-width-incr": .7, "nose/nose-scale-vert-decr": .35, "nose/nose-trans-forward": .2,
                 "eyes/{}-eye-scale-incr": .45, "eyes/{}-eye-corner2-up": .2, "eyes/{}-eye-eyefold-convex": .25, "eyebrows/eyebrows-trans-down": .1,
                 "mouth/mouth-scale-horiz-incr": .75, "mouth/mouth-lowerlip-volume-incr": .3, "mouth/mouth-cupidsbow-incr": .5, "mouth/mouth-dimples-in": .5,
                 "asym/asym-brown-2-l": .35, "asym/asym-mouth-2-r": .35, "asym/asym-nose-1-l": .25, "asym/asym-eye-5-l": .25},
        {"mouth-corner-puller": .95, "eye-{}-slit": .10, "eyebrows-{}-up": .15},
        [((3.6, -2.8, .7), 1.7, (.10, .24, .34)), ((5.0, -7.8, -1.8), 2.0, (.12, -.05, .05)), ((0, 4.6, 1.2), 2.4, (0, 0, .35)), ((5.0, 1.7, -.3), 1.5, (-.22, -.05, -.16))],
        people={"asian": .45, "african": .35, "caucasian": .2}, age=.0, muscle=.9, weight=.62, drop=.1200, shut=.05, folds="young", deep=1.6,
        skin=dict(base=(.615, .405, .27), like="human_m_2", blush=.6, brow=(.61, .405, .275), hair=(.07, .055, .05), scalp=.06, beard=.55, stubble=(.11, .085, .075), upper=(.47, .26, .215), lower=(.57, .33, .27), wet=(.60, .31, .27), mottle=.05),
        brows=dict(like="human_m_1", col=(.07, .05, .042), vary=.04, n=1400, thick=1.1, soft=.6, long=.6), stubble=(2600, .13, .5), shadow=.13,
        lash=(.05, .035, .03), lashes=1.3, iris=((.13, .075, .04), (0.33, 0.20, 0.11)), white=(0.78, 0.71, 0.64), glint=-.05, bright=.415, warm=WARM["brown"], own=dict(style=10, tint="1f1815")),
    # Of African forebears, about forty-five: the biggest man in any room, and the quietest.
    3: person(
        "Of African forebears, about 45",
        "male", KIND, {"head/head-round": .35, "head/head-square": .4, "head/head-fat-incr": .25, "cheek/{}-cheek-bones-incr": .75, "cheek/{}-cheek-volume-incr": .35, "chin/chin-prognathism-incr": .3, "chin/chin-prominent-incr": .7,
                 "nose/nose-width1-decr": .15, "nose/nose-width3-incr": .45, "nose/nose-flaring-incr": .45, "nose/nose-volume-incr": .7, "nose/nose-scale-vert-decr": .25, "nose/nose-trans-forward": .25,
                 "eyes/{}-eye-scale-incr": .35, "eyes/{}-eye-corner2-down": .15, "eyes/{}-eye-bag-incr": .35, "mouth/mouth-scale-horiz-incr": .6, "mouth/mouth-cupidsbow-incr": .4, "eyebrows/eyebrows-trans-down": .15,
                 "asym/asym-brown-1-l": .3, "asym/asym-mouth-1-r": .3, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .3},
        {"mouth-corner-puller": .5, "eyebrows-{}-inner-up": .25, "eye-{}-slit": .12},
        [((3.6, -2.8, .7), 1.8, (.08, .16, .22)), ((5.0, -8.0, -1.8), 2.0, (.15, -.1, .05)), ((0, 4.6, 1.2), 2.4, (0, 0, .35)), ((5.0, 1.7, -.3), 1.5, (-.22, -.05, -.16))],
        [([(4.7, -.2), (5.3, -.9), (5.6, -1.8)], .025, .10), ([(-3.4, 4.0), (-1.7, 4.4), (0, 4.2), (1.7, 4.4), (3.4, 4.0)], .03, .13)],
        people={"african": 1.0}, age=.28, muscle=.85, weight=.8, drop=.1225, shut=.05, folds="firm", deep=1.6, dusk=True, moles=True,
        skin=dict(base=(.42, .262, .175), like="human_m_1", hair=(.10, .08, .07), scalp=.06, stubble=(.20, .17, .15), beard=.85, mottle=.055),
        brows=dict(like="human_m_1", n=1050, thick=1.05), stubble=(11000, .16, 1.2), shadow=.30, fade=1,
        lash=(.05, .035, .03), iris=((.14, .07, .04), (0.34, 0.18, 0.10)), white=(0.72, 0.64, 0.56), glint=-.09, bright=.325, warm=WARM["dark"], own=dict(style=11, tint="2b2320")),
    # A quarryman from the cold north, past seventy: a nose broken twice, one brow always up.
    4: person(
        "Northern quarryman, past 70",
        "male", KIND, {"head/head-rectangular": .3, "head/head-square": .3, "head/head-age-incr": .45, "cheek/{}-cheek-bones-incr": .75, "cheek/{}-cheek-volume-decr": .3, "chin/chin-cleft-incr": .3, "chin/chin-width-incr": .7, "chin/chin-bones-incr": .5,
                 "nose/nose-volume-incr": .6, "nose/nose-hump-incr": .7, "nose/nose-width2-incr": .6, "nose/nose-width3-incr": .4, "nose/nose-point-width-incr": .6, "nose/nose-scale-vert-incr": .1, "nose/nose-scale-depth-incr": .25,
                 "eyes/{}-eye-bag-incr": .7, "eyes/{}-eye-eyefold-down": .5, "eyes/{}-eye-corner2-down": .3, "eyes/{}-eye-scale-incr": .25, "eyebrows/eyebrows-trans-forward": .45, "eyebrows/eyebrows-trans-down": .25,
                 "mouth/mouth-upperlip-volume-decr": .45, "mouth/mouth-scale-horiz-incr": .6, "neck/neck-double-incr": .2, "ears/{}-ear-scale-incr": .35, "ears/{}-ear-scale-vert-incr": .5, "ears/{}-ear-lobe-incr": .4,
                 "asym/asym-brown-1-l": .75, "asym/asym-mouth-1-r": .7, "asym/asym-nose-1-l": .7, "asym/asym-nose-3-r": .4, "asym/asym-eye-2-r": .35, "asym/asym-cheek-1-l": .3},
        {"mouth-corner-puller": .4, "eye-{}-slit": .15, "eyebrows-left-up": .35, "eyebrows-right-down": .3},
        [((3.6, -2.9, .7), 1.6, (.06, .12, .16)), ((5.0, -7.8, -1.8), 2.0, (.15, -.1, .05)), ((0, 4.6, 1.2), 2.4, (0, 0, .38)), ((5.0, 1.7, -.3), 1.5, (-.22, -.08, -.18)), ((3.0, 4.3, .4), 2.0, (.05, 0, .3))],
        people={"caucasian": 1.0}, age=.95, muscle=.6, weight=.45, drop=.1240, shut=.06, folds="old", deep=.9, spots=.8, hoary=True,
        skin=dict(base=(.835, .615, .495), like="human_m_3", blush=1.0, brow=(.835, .62, .495), hair=(.86, .83, .78), scalp=.06, stubble=(.88, .86, .83), beard=.8, mottle=.06),
        brows=dict(like="human_m_3", n=900, long=1.45, thick=1.1), wiry=True, stubble=(9000, .20, .3), shadow=.05,
        lash=(.40, .27, .22), iris=((.17, .225, .25), (0.42, 0.50, 0.52)), white=(0.75, 0.68, 0.62), glint=-.13, bright=.525, warm=WARM["fair"], own=dict(style=8, tint="b9b4aa")),
    # A herdsman of the high steppe, about thirty-five: wide cheekbones, narrow eyes, not one word more than he needs.
    5: person(
        "Herdsman of the steppe, about 35",
        "male", KIND, {"head/head-diamond": .5, "head/head-square": .25, "head/head-scale-horiz-incr": .55, "cheek/{}-cheek-bones-incr": 1.1, "cheek/{}-cheek-trans-up": .3, "cheek/{}-cheek-volume-decr": .3, "cheek/{}-cheek-inner-decr": .25, "chin/chin-prognathism-incr": .3,
                 "nose/nose-volume-incr": .35, "nose/nose-width2-incr": .3, "nose/nose-hump-incr": .3, "nose/nose-trans-forward": .35, "nose/nose-scale-vert-incr": .1, "nose/nose-nostrils-width-incr": .3,
                 "eyes/{}-eye-epicanthus-in": .35, "eyes/{}-eye-eyefold-convex": .5, "eyes/{}-eye-corner2-up": .45, "eyes/{}-eye-scale-incr": .35, "eyebrows/eyebrows-angle-up": .15,
                 "mouth/mouth-scale-horiz-incr": .55, "mouth/mouth-cupidsbow-incr": .15, "mouth/mouth-lowerlip-volume-decr": .5, "mouth/mouth-upperlip-volume-decr": .45, "mouth/mouth-angles-down": .15,
                 "asym/asym-brown-2-r": .35, "asym/asym-mouth-2-l": .35, "asym/asym-nose-1-r": .3, "asym/asym-eye-5-r": .3},
        {"eyebrows-{}-down": .4, "eye-{}-slit": .08, "mouth-corner-puller": .08},
        [((4.6, -2.0, .3), 1.4, (.16, .10, .24)), ((5.0, -7.8, -1.8), 2.0, (.12, -.05, .05)), ((0, 4.6, 1.2), 2.4, (0, 0, .35)), ((5.0, 1.7, -.3), 1.5, (-.22, -.05, -.16))],
        people={"asian": .85, "caucasian": .15}, age=.14, muscle=.9, weight=.42, drop=.1225, shut=.075, folds="firm", deep=1.5,
        skin=dict(base=(.735, .525, .37), like="human_m_2", blush=.85, brow=(.735, .525, .375), hair=(.08, .065, .06), scalp=.06, beard=.7, stubble=(.14, .115, .105), mottle=.05),
        brows=dict(like="human_m_2", col=(.075, .055, .048), n=1100, thick=1.0, up=-.1, soft=.5, long=.7), stubble=(3200, .17, .3), shadow=.12,
        lash=(.055, .04, .035), iris=((.13, .075, .045), (0.31, 0.185, 0.105)), white=(0.75, 0.69, 0.62), glint=-.07, bright=.465, warm=WARM["tan"], own=dict(style=20, tint="1c1613")),
    # From the cold north, about twenty-five: copper-haired, wind-burnt, and louder than the ferry horn.
    6: person(
        "Young northerner, about 25",
        "male", KIND, {"head/head-square": .5, "head/head-rectangular": .15, "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-decr": .1, "chin/chin-width-incr": .8, "chin/chin-bones-incr": .75, "chin/chin-prominent-incr": 1.0, "chin/chin-cleft-incr": .9, "chin/chin-prognathism-incr": .35,
                 "nose/nose-volume-incr": .4, "nose/nose-width2-incr": .35, "nose/nose-width3-incr": .25, "nose/nose-point-up": .5, "nose/nose-scale-vert-decr": .3, "nose/nose-hump-incr": .15, "nose/nose-point-width-incr": .35,
                 "eyes/{}-eye-scale-incr": .45, "eyes/{}-eye-corner2-down": .1, "eyebrows/eyebrows-trans-down": .2, "mouth/mouth-scale-horiz-incr": .9, "mouth/mouth-upperlip-volume-decr": .2, "mouth/mouth-dimples-in": .4, "mouth/mouth-cupidsbow-incr": .3, "ears/{}-ear-wing-incr": .5,
                 "asym/asym-brown-1-l": .5, "asym/asym-mouth-1-r": .7, "asym/asym-nose-2-l": .35, "asym/asym-eye-3-l": .25},
        {"mouth-corner-puller": .9, "eyebrows-left-up": .4, "eye-{}-slit": .1},
        [((3.6, -2.8, .7), 1.6, (.07, .20, .26)), ((5.0, -7.8, -1.8), 2.0, (.18, -.08, .08)), ((0, 4.6, 1.2), 2.4, (0, 0, .35)), ((5.0, 1.7, -.3), 1.5, (-.22, -.05, -.16))],
        people={"caucasian": 1.0}, age=.0, muscle=.92, weight=.5, drop=.1230, shut=.05, folds="firm", deep=1.4,
        skin=dict(base=(.845, .605, .475), like="human_m_3", blush=1.15, flush=(.81, .40, .305), brow=(.845, .61, .475), jaw=(.80, .575, .46), hair=(.50, .24, .11), scalp=.06, stubble=(.56, .29, .15), beard=.7, crease=(.70, .48, .40), upper=(.66, .38, .32), lower=(.73, .445, .38), mottle=.06),
        freckles=.55, brows=dict(like="human_m_2", col=(.42, .205, .10), vary=.07, n=1200, thick=1.15, up=-.02, soft=.48, long=.75), stubble=(8500, .15, .35), shadow=.14, burns=(2600, .30),
        lash=(.24, .13, .075), iris=((.13, .20, .11), (.38, .52, .30)), white=(.78, .72, .65), glint=-.05, bright=.50, warm=((19, 23), (22, 28), (19, 27)), own=dict(style=7, tint="7d3d1d")),
    # Of African forebears, past seventy: a judge's brow, a white head, and no hurry to pass sentence.
    7: person(
        "Of African forebears, past 70",
        "male", KIND, {"head/head-rectangular": .3, "head/head-square": .35, "head/head-age-incr": .35, "cheek/{}-cheek-bones-incr": 1.05, "cheek/{}-cheek-volume-decr": .35, "cheek/{}-cheek-inner-decr": .25, "chin/chin-width-incr": .75, "chin/chin-bones-incr": .65, "chin/chin-prominent-incr": .7, "chin/chin-prognathism-incr": .25, "chin/chin-height-incr": .3,
                 "nose/nose-width1-decr": .1, "nose/nose-width2-incr": .4, "nose/nose-width3-incr": .45, "nose/nose-flaring-incr": .35, "nose/nose-volume-incr": .65, "nose/nose-hump-incr": .3, "nose/nose-trans-forward": .25,
                 "eyes/{}-eye-scale-incr": .25, "eyes/{}-eye-eyefold-down": .55, "eyes/{}-eye-bag-incr": .6, "eyes/{}-eye-corner2-down": .15, "mouth/mouth-scale-horiz-incr": .5, "mouth/mouth-upperlip-volume-decr": .35, "mouth/mouth-angles-down": .25, "eyebrows/eyebrows-trans-forward": .3, "eyebrows/eyebrows-trans-down": .3, "ears/{}-ear-lobe-incr": .4,
                 "asym/asym-brown-2-r": .35, "asym/asym-mouth-2-l": .3, "asym/asym-nose-1-r": .3, "asym/asym-eye-5-r": .35},
        {"mouth-corner-puller": .05, "eyebrows-{}-down": .25, "eye-{}-slit": .12},
        [((3.6, -2.7, .7), 1.6, (.04, .08, .12)), ((5.0, -7.9, -1.8), 2.0, (.15, -.1, .05)), ((0, 4.6, 1.2), 2.4, (0, 0, .38)), ((5.0, 1.7, -.3), 1.5, (-.22, -.06, -.17)), ((4.6, -5.6, -.3), 1.7, (-.12, 0, -.15))],
        people={"african": 1.0}, age=.9, muscle=.7, weight=.42, drop=.1240, shut=.055, folds="old", deep=.85, spots=.25, hoary=True, dusk=True, moles=True,
        skin=dict(base=(.345, .215, .15), like="human_m_1", blush=.5, hair=(.84, .82, .79), scalp=.06, stubble=(.80, .78, .75), beard=.8, crease=(.60, .48, .44), mottle=.055),
        brows=dict(like="human_m_3", col=(.70, .68, .64), n=900, long=1.15, thick=1.0, vary=.11, soft=.22), wiry=True, stubble=(8000, .17, 1.1), shadow=.05,
        lash=(.06, .045, .04), iris=((.12, .065, .04), (.30, .17, .10)), white=(.68, .60, .52), glint=-.12, bright=.305, warm=WARM["dark"], own=dict(style=1, tint="aaa59c")),
    # From the river country of the south, about forty: as wide as a barn door and as easily annoyed.
    8: person(
        "From the southern rivers, about 40",
        "male", KIND, {"head/head-round": .65, "head/head-square": .2, "head/head-fat-incr": .6, "head/head-scale-horiz-incr": .5, "cheek/{}-cheek-bones-incr": .4, "cheek/{}-cheek-volume-incr": .85, "chin/chin-width-incr": .7, "chin/chin-bones-incr": .25, "chin/chin-prominent-incr": .6, "chin/chin-prognathism-incr": .15, "chin/chin-height-incr": .1,
                 "nose/nose-volume-incr": .75, "nose/nose-point-width-incr": .8, "nose/nose-width2-incr": .35, "nose/nose-width3-incr": .45, "nose/nose-scale-vert-decr": .15, "nose/nose-hump-incr": .1, "nose/nose-point-down": .05,
                 "eyes/{}-eye-scale-incr": .45, "eyes/{}-eye-eyefold-down": .45, "eyes/{}-eye-bag-incr": .5, "eyes/{}-eye-corner2-down": .2, "mouth/mouth-scale-horiz-incr": .5, "mouth/mouth-lowerlip-volume-incr": .2, "mouth/mouth-cupidsbow-incr": .4, "eyebrows/eyebrows-trans-down": .05, "neck/neck-double-incr": .7,
                 "asym/asym-brown-1-r": .3, "asym/asym-mouth-1-l": .3, "asym/asym-nose-3-l": .3, "asym/asym-eye-2-r": .3},
        {"mouth-corner-puller": .5, "eye-{}-slit": .3, "eyebrows-{}-up": .2},
        [((3.6, -2.8, .7), 1.9, (.12, .16, .3)), ((5.0, -7.6, -1.6), 2.2, (.10, -.1, .1)), ((0, 4.6, 1.2), 2.4, (0, 0, .35)), ((5.0, 1.7, -.3), 1.5, (-.22, -.05, -.16))],
        people={"caucasian": .8, "asian": .2}, age=.28, muscle=.75, weight=.98, drop=.1205, shut=.05, folds="firm", deep=1.2, moles=True,
        skin=dict(base=(.52, .34, .235), like="human_m_2", blush=.55, brow=(.52, .345, .235), jaw=(.475, .315, .225), hair=(.08, .065, .06), scalp=.06, stubble=(.12, .10, .09), beard=.85, crease=(.64, .48, .42), upper=(.40, .22, .185), lower=(.49, .28, .24), mottle=.05),
        brows=dict(like="human_m_2", col=(.075, .055, .048), n=1350, thick=1.2, up=.02, soft=.5, long=.75, tail=.8), stubble=(12500, .15, .5), shadow=.30, fade=1, lid=.4,
        lash=(.045, .032, .028), iris=((.13, .07, .035), (.32, .185, .09)), white=(.73, .66, .58), glint=-.08, bright=.385, warm=WARM["brown"], own=dict(style=20, tint="201915")),
}
