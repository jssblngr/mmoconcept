"""The Human man: what the figure needs, and five faces. The skin, brows and eyes of the first three are in the tables of
face_paint.py and face_build.py, because others are described by likeness to them. Those three were built before the round
neck and the even skull (neck, below): the models in the game are as the creator approved them. Building them again gives
them both."""
import numpy as np

from face_person import WARM, person


def cut(c, tint, head):
    """His neck stands clear of his collar all round: skin ends 77 mm from the neck's axis and cloth begins at 82.
    Low in front the open collar is a little wider, and pieces of cloth reach in there. Above the collar all is head."""
    out = np.hypot(c[:, 0] - .008, c[:, 2] - .018)
    front = c[:, 2] < -.02
    top = (c[:, 1] > 1.605) | (c[:, 1] > 1.562) & front
    low = (c[:, 1] < 1.505) & front
    cloth = ~((tint[:, 0] > .42) & (tint[:, 0] / tint[:, 1] > 1.2))
    kept = cloth & (c[:, 1] < 1.505) & ~((out < .0755) & (c[:, 1] > 1.492))
    # A spike of the collar's lining leans into the neck, a dark notch in the middle of the opening: three triangles.
    spike = (np.abs(c - (-.0015, 1.4895, -.0577)) < (.0045, .0025, .0040)).all(1)
    return np.where(top, out < .16, (c[:, 1] > 1.452) & (out < np.where(low, .088, .0795)) & ~kept) | spike


BODY = dict(
    title="the Human man",
    neck=(.008, .018, .068),             # middle of the collar (x, z) and how thick the neck is
    top=1.56,
    eyes=(.008, 1.692, -.0715),
    rest={"Chest": (0, 1.0921545, .0027481), "Head": (0, 1.5730705, .0243588)},
    cut=cut,
    tall=1.80,
)

PEOPLE = {
    # West African, about thirty-five: broad brow, high round cheeks, a wide soft nose, full lips, warm.
    1: {
        "who": "West African, about 35", "folds": "firm", "people": {"african": 1.0}, "age": .0, "drop": .1185, "shut": .045, "muscle": .62, "weight": .5,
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
    2: {
        "who": "East Asian, about 45", "folds": "middle", "people": {"asian": 1.0}, "age": .38, "drop": .1185, "shut": .085, "muscle": .7, "weight": .42,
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
    3: {
        "who": "Northern fisherman, past 70", "folds": "old", "people": {"caucasian": 1.0}, "age": 1.0, "drop": .1205, "shut": .06, "muscle": .42, "weight": .34,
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
    # The man of the painting, made again: about thirty-five, dark curls, two days' beard, and up to something.
    4: person(
        "The man of the painting, about 35",
        "male", {}, {"head/head-oval": .25, "head/head-square": .15, "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-decr": .5, "cheek/{}-cheek-inner-decr": .3, "chin/chin-width-incr": .1, "chin/chin-height-decr": .3, "chin/chin-prominent-incr": .5, "chin/chin-bones-incr": .55, "chin/chin-cleft-incr": .35,
                     "nose/nose-scale-vert-decr": .8, "nose/nose-trans-up": .2, "nose/nose-scale-horiz-incr": .15, "nose/nose-hump-incr": .25, "nose/nose-width1-decr": .2, "nose/nose-width2-decr": .15, "nose/nose-point-width-decr": .15, "nose/nose-scale-depth-incr": .25, "nose/nose-point-up": .15,
                     "eyes/{}-eye-trans-out": .4, "eyes/{}-eye-scale-incr": 1.0, "eyes/{}-eye-height2-incr": .35, "eyes/{}-eye-bag-incr": .15, "eyes/{}-eye-corner2-up": .1, "mouth/mouth-scale-horiz-incr": .65, "mouth/mouth-trans-up": .65, "mouth/mouth-upperlip-volume-decr": .1, "mouth/mouth-cupidsbow-incr": .3,
                     "eyebrows/eyebrows-trans-down": .4, "eyebrows/eyebrows-trans-forward": .25, "ears/{}-ear-scale-incr": .15, "neck/neck-scale-horiz-incr": .4,
                     "asym/asym-brown-1-l": .3, "asym/asym-mouth-1-r": .5, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .3, "asym/asym-jaw-1-r": .2},
        {"mouth-corner-puller": .72},
        [((3.6, -2.9, .7), 1.6, (.05, .12, .18)), ((3.2, 1.7, 1.6), 1.5, (0, -.04, .16))],
        [([(3.5, -2.8), (4.0, -4.2), (4.1, -5.6), (3.8, -6.8)], .012, .20)],
        people={"caucasian": 1.0}, age=.17, muscle=.78, weight=.31, drop=.1050, shut=.06, folds="middle", deep=.75,
        skin=dict(base=(.765, .54, .405), like="human_m_3", blush=1.0, hair=(.24, .155, .105), scalp=.5, stubble=(.20, .145, .12), beard=.95, jaw=(.71, .50, .38), crease=(.66, .45, .37), mottle=.05),
        # Traced from the painting (face_trace.py): thick, straight and low.
        brows=dict(like="human_m_2", low=[(1.0, 1.15), (2.1, 1.36), (3.1, 1.6), (4.2, 1.62), (5.0, 1.2)], high=[(1.0, 1.95), (2.1, 2.38), (3.2, 2.56), (4.3, 2.38), (5.4, 1.4)],
                   col=(.205, .135, .105), vary=.07, n=1500, soft=.45, long=.80, tail=.85), stubble=(19000, .21, .5), shadow=.26, fade=1, lid=.5, shine=.5,
        lash=(.09, .055, .045), iris=((.17, .15, .09), (.38, .34, .20)), white=(.77, .71, .64), glint=-.07, bright=.475, warm=((16, 21), (22, 28), (20, 26)), own=dict(style=2, tint="402a1c")),
    # A big man from the southern islands, about fifty: broad in every way, slow to speak, impossible to dislike.
    5: person(
        "From the southern islands, about 50",
        "male", {}, {"head/head-square": .35, "head/head-round": .35, "head/head-fat-incr": .45, "head/head-scale-horiz-incr": .35, "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-incr": .6, "chin/chin-width-incr": .6, "chin/chin-prominent-incr": .4, "chin/chin-bones-incr": .3,
                     "nose/nose-width3-incr": .4, "nose/nose-volume-incr": .45, "nose/nose-point-width-incr": .5, "nose/nose-flaring-incr": .25, "nose/nose-trans-forward": .2, "nose/nose-scale-vert-incr": .1,
                     "eyes/{}-eye-scale-incr": .3, "eyes/{}-eye-bag-incr": .3, "eyes/{}-eye-corner2-down": .1, "mouth/mouth-scale-horiz-incr": .45, "mouth/mouth-lowerlip-volume-incr": .1, "mouth/mouth-cupidsbow-incr": .3,
                     "eyebrows/eyebrows-trans-forward": .4, "neck/neck-scale-horiz-incr": .7, "neck/neck-scale-depth-incr": .5, "neck/neck-double-incr": .3,
                     "asym/asym-brown-2-r": .35, "asym/asym-mouth-2-l": .35, "asym/asym-nose-1-r": .3, "asym/asym-eye-5-r": .3},
        {"mouth-corner-puller": .5, "eye-{}-slit": .1},
        [((3.6, -2.8, .7), 1.8, (.08, .16, .24)), ((3.2, 1.7, 1.6), 1.5, (0, -.12, .18))],
        people={"asian": .6, "african": .4}, age=.42, muscle=.75, weight=.85, drop=.1190, shut=.06, folds="middle", deep=1.0, moles=True, slim=1.04,
        skin=dict(base=(.60, .40, .27), like="human_m_2", blush=.6, hair=(.10, .08, .07), scalp=.6, stubble=(.20, .17, .15), beard=.7, mottle=.08, upper=(.47, .27, .22), lower=(.55, .32, .265)),
        brows=dict(like="human_m_2", col=(.08, .058, .05), n=1000, thick=1.0, soft=.5, long=.75), stubble=(4200, .18, .6), shadow=.2,
        lash=(.055, .038, .032), iris=((.13, .07, .04), (.32, .18, .09)), white=(.74, .67, .60), glint=-.09, bright=.43, warm=WARM["brown"], own=dict(style=7, tint="1d1613")),
}
