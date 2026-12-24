"""The Halfling man: what the figure needs, and five faces. How to write one of these: docs/art/looks/faces/README.md."""
from face_person import WARM, by_colour, person

# Small people with big ears that come to a point like a leaf, round heads, and room in the face for a smile.
KIND = {"ears/{}-ear-shape-pointed": .9, "ears/{}-ear-scale-incr": .55, "ears/{}-ear-scale-vert-incr": .5, "ears/{}-ear-wing-incr": .45, "ears/{}-ear-lobe-decr": .4,
        "head/head-round": .45, "cheek/{}-cheek-volume-incr": .35, "chin/chin-height-decr": .35, "eyes/{}-eye-scale-incr": .35, "nose/nose-volume-incr": .25,
        "forehead/forehead-scale-vert-decr": .15}

BODY = dict(
    swell=.005,
    title="the Halfling man",
    eyes=(.013, 1.0262, -.070),          # between the eyeballs, on the worked head
    neck=(.017, .005, .052),             # middle of the collar (x, z) and how thick the neck is, on the figure
    rest={"Chest": (0, .57867, .00215), "Head": (0, .93324, -.00424)},
    cut=by_colour((.017, .005, .052), .927, .835, locks=.875),
    scraps=.84,
    tall=1.14,
)

PEOPLE = {
    # The man of the painting, set upright: about fifty, a fine big nose, deep laughing cheeks, tufted brows.
    1: person(
        "The man of the painting, about 50",
        "male", KIND, {"head/head-square": .3, "head/head-scale-horiz-incr": .25, "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-incr": .65, "chin/chin-width-incr": .7, "chin/chin-prominent-incr": .5, "chin/chin-bones-incr": .4,
                 "nose/nose-volume-incr": .95, "nose/nose-width2-incr": .6, "nose/nose-width3-incr": .75, "nose/nose-point-width-incr": 1.0, "nose/nose-scale-depth-incr": .35, "nose/nose-scale-vert-incr": .2, "nose/nose-hump-incr": .2,
                 "eyes/{}-eye-bag-incr": .5, "eyes/{}-eye-eyefold-down": .2, "eyes/{}-eye-corner2-down": .1, "eyes/{}-eye-scale-incr": .5, "mouth/mouth-scale-horiz-incr": .6, "mouth/mouth-upperlip-volume-decr": .3,
                 "eyebrows/eyebrows-trans-forward": .4, "asym/asym-brown-1-r": .35, "asym/asym-mouth-1-l": .3, "asym/asym-nose-3-l": .3, "asym/asym-eye-2-r": .3},
        {"mouth-corner-puller": 1.0, "eye-{}-slit": .05},
        [((3.6, -2.9, .7), 1.7, (.15, .28, .45)), ((0, -3.9, 4), 1.2, (0, 0, .22)), ((3.2, 1.7, 1.6), 1.5, (0, -.12, .2))],
        [([(3.5, -2.6), (4.2, -4.0), (4.5, -5.6), (4.1, -7.2)], .05, .20), ([(4.7, -.2), (5.3, -1.0), (5.5, -2.0)], .025, .10)],
        people={"caucasian": 1.0}, age=.55, muscle=.6, weight=.68, drop=.1120, shut=.06, folds="middle", deep=1.6,
        skin=dict(base=(.80, .575, .43), like="human_m_3", blush=.95, hair=(.40, .25, .16), scalp=.30, stubble=(.42, .34, .29), beard=.6, crease=(.62, .40, .32), mottle=.085),
        brows=dict(like="human_m_3", col=(.26, .175, .125), vary=.07, n=820, w=.021, long=.95, thick=1.05, soft=.3), wiry=True, spots=.35, stubble=(6500, .16, .3), shadow=.14,
        lash=(.16, .095, .07), iris=((.17, .125, .07), (0.41, 0.30, 0.16)), white=(0.77, 0.70, 0.63), glint=-.10, bright=.475, warm=WARM["tan"], own=dict(style=18, tint="5f3a22")),
    # Not yet twenty-five: ginger and freckled all over, snub nose, ears he has not grown into.
    2: person(
        "Ginger and freckled, not yet 25",
        "male", KIND, {"head/head-oval": .3, "cheek/{}-cheek-bones-incr": .3, "chin/chin-width-incr": .15, "chin/chin-prominent-incr": .5, "chin/chin-bones-incr": .35, "chin/chin-height-decr": .15,
                 "nose/nose-point-up": .75, "nose/nose-scale-vert-decr": .45, "nose/nose-volume-incr": .25, "nose/nose-width1-decr": .2, "nose/nose-curve-concave": .5, "nose/nose-point-width-incr": .3,
                 "eyes/{}-eye-scale-incr": .6, "eyes/{}-eye-corner2-up": .2, "eyebrows/eyebrows-trans-forward": .35, "mouth/mouth-scale-horiz-incr": .45, "ears/{}-ear-wing-incr": .8, "ears/{}-ear-scale-incr": .7,
                 "asym/asym-brown-2-r": .35, "asym/asym-mouth-2-l": .4, "asym/asym-nose-1-r": .3, "asym/asym-eye-5-r": .25},
        {"mouth-corner-puller": .5, "eyebrows-{}-up": .25},
        [((3.4, -3.1, .6), 1.6, (.05, .08, .15))],
        people={"caucasian": 1.0}, age=.0, muscle=.48, weight=.45, drop=.1085, shut=.05, folds="young",
        skin=dict(base=(.86, .665, .545), like="human_m_3", blush=.8, hair=(.60, .27, .11), scalp=.6, stubble=(.70, .42, .25), beard=.45, crease=(.72, .52, .45), upper=(.70, .42, .37), lower=(.76, .48, .42)),
        freckles=.85, brows=dict(like="human_m_2", col=(.47, .235, .115), vary=.07, n=800, soft=.4, thick=1.0), stubble=(4200, .13, .3), shadow=.05,
        lash=(.33, .17, .09), iris=((.13, .20, .10), (0.38, 0.50, 0.26)), white=(0.80, 0.75, 0.68), glint=-.05, bright=.545, warm=WARM["fair"], own=dict(style=2, tint="7e4422")),
    # Of African forebears, about forty: a round, broad, open face with a great smile, first grey in the beard.
    3: person(
        "Of African forebears, about 40",
        "male", KIND, {"head/head-round": .7, "head/head-fat-incr": .35, "cheek/{}-cheek-bones-incr": .55, "cheek/{}-cheek-volume-incr": .75, "chin/chin-width-incr": .5, "chin/chin-prominent-incr": .4, "chin/chin-bones-incr": .2,
                 "nose/nose-width1-decr": .2, "nose/nose-point-up": .2, "nose/nose-flaring-incr": .35, "nose/nose-volume-incr": .45, "nose/nose-trans-forward": .2, "nose/nose-scale-depth-incr": .2,
                 "eyes/{}-eye-scale-incr": .4, "eyes/{}-eye-corner2-up": .2, "mouth/mouth-scale-horiz-incr": .6, "mouth/mouth-cupidsbow-incr": .4, "mouth/mouth-lowerlip-volume-incr": .1,
                 "asym/asym-brown-1-l": .3, "asym/asym-mouth-1-r": .35, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .3},
        {"mouth-corner-puller": 1.0, "eye-{}-slit": .10},
        [((3.6, -2.8, .7), 1.8, (.1, .25, .32)), ((0, 1.6, 2.4), 1.6, (0, -.10, .12)), ((3.2, 1.7, 1.6), 1.5, (0, -.12, .15))],
        [([(4.7, -.2), (5.3, -.9), (5.6, -1.8)], .025, .10)],
        people={"african": 1.0}, age=.18, muscle=.6, weight=.7, drop=.1120, shut=.05, folds="firm", deep=1.35, dusk=True, moles=True,
        skin=dict(base=(.475, .295, .195), like="human_m_1", stubble=(.13, .10, .09), beard=.85),
        brows=dict(like="human_m_1", n=900), stubble=(9500, .15, 1.2), shadow=.34,
        lash=(.055, .035, .03), iris=((.15, .075, .04), (0.36, 0.19, 0.10)), white=(0.73, 0.65, 0.57), glint=-.08, bright=.375, warm=WARM["dark"], own=dict(style=10, tint="2e211a")),
    # Past seventy, brown as a nut, white curls, brows like hedges.
    4: person(
        "Brown as a nut, past 70",
        "male", KIND, {"head/head-oval": .3, "head/head-age-incr": .5, "head/head-fat-decr": .2, "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-incr": .0, "cheek/{}-cheek-volume-decr": .25, "chin/chin-prominent-incr": .55, "chin/chin-width-incr": .2, "chin/chin-height-incr": .1, "chin/chin-height-decr": .0,
                 "nose/nose-hump-incr": .45, "nose/nose-point-down": .2, "nose/nose-volume-incr": .45, "nose/nose-width3-incr": .3, "nose/nose-scale-vert-incr": .25, "nose/nose-point-width-incr": .4,
                 "eyes/{}-eye-bag-incr": .7, "eyes/{}-eye-eyefold-down": .5, "eyes/{}-eye-corner2-down": .3, "eyes/{}-eye-scale-incr": .25, "mouth/mouth-upperlip-volume-decr": .35, "mouth/mouth-scale-horiz-incr": .4,
                 "eyebrows/eyebrows-trans-forward": .6, "eyebrows/eyebrows-trans-down": .2, "neck/neck-double-incr": .2, "ears/{}-ear-scale-vert-incr": .8, "ears/{}-ear-lobe-decr": .0, "ears/{}-ear-lobe-incr": .3,
                 "asym/asym-brown-1-l": .4, "asym/asym-mouth-1-r": .35, "asym/asym-nose-2-l": .35, "asym/asym-eye-3-l": .35, "asym/asym-cheek-1-l": .3},
        {"mouth-corner-puller": .65, "eye-{}-slit": .2, "eyebrows-{}-inner-up": .15},
        [((3.6, -2.9, .7), 1.6, (.06, .18, .22)), ((0, 10.5, -11.5), 5.0, (0, -.6, .2))],
        people={"caucasian": .75, "african": .25}, age=.95, muscle=.42, weight=.36, drop=.1140, shut=.06, folds="old", deep=.9, spots=.7, hoary=True,
        skin=dict(base=(.615, .415, .285), like="human_m_3", blush=.55, hair=(.86, .83, .78), stubble=(.86, .84, .80), beard=.7, crease=(.62, .46, .40), upper=(.47, .275, .225), lower=(.52, .31, .255), mottle=.085),
        brows=dict(like="human_m_3", n=820, long=1.45, thick=1.15), wiry=True, stubble=(7000, .20, .3), shadow=.05,
        lash=(.18, .12, .10), iris=((.12, .07, .04), (0.32, 0.19, 0.11)), white=(0.75, 0.68, 0.61), glint=-.14, bright=.425, warm=WARM["brown"], own=dict(style=18, tint="b8b2a6")),
    # About thirty, from high country: broad strong cheekbones, a proud nose, black hair, a quick eye.
    5: person(
        "From high country, about 30",
        "male", KIND, {"head/head-diamond": .4, "head/head-round": .25, "head/head-scale-horiz-incr": .2, "cheek/{}-cheek-bones-incr": 1.0, "cheek/{}-cheek-volume-incr": .1, "chin/chin-width-incr": .3, "chin/chin-prominent-incr": .45, "chin/chin-bones-incr": .45,
                 "nose/nose-hump-incr": .5, "nose/nose-volume-incr": .2, "nose/nose-trans-forward": .4, "nose/nose-scale-depth-incr": .35, "nose/nose-point-width-incr": .3, "nose/nose-width2-incr": .2, "nose/nose-scale-vert-incr": .15,
                 "eyes/{}-eye-scale-incr": .4, "eyes/{}-eye-corner2-up": .4, "eyes/{}-eye-eyefold-convex": .3, "mouth/mouth-scale-horiz-incr": .5, "mouth/mouth-lowerlip-volume-incr": .2, "mouth/mouth-cupidsbow-incr": .5,
                 "asym/asym-brown-2-l": .5, "asym/asym-mouth-2-r": .45, "asym/asym-nose-1-l": .3, "asym/asym-eye-5-l": .3},
        {"mouth-corner-puller": .42, "eye-{}-slit": .12},
        [((4.6, -2.0, .3), 1.4, (.12, .08, .2)), ((3.2, 1.7, 1.6), 1.5, (0, -.15, .18))],
        people={"asian": .6, "caucasian": .4}, age=.08, muscle=.65, weight=.48, drop=.1125, shut=.07, folds="firm", deep=1.0,
        skin=dict(base=(.695, .475, .325), like="human_m_2", blush=.6, hair=(.09, .075, .07), scalp=.75, beard=.7, stubble=(.15, .12, .11)),
        brows=dict(like="human_m_2", col=(.085, .06, .05), n=980, soft=.5, thick=1.15, long=.7), stubble=(3400, .16, .3), shadow=.16,
        lash=(.06, .04, .035), iris=((.13, .07, .04), (0.32, 0.18, 0.10)), white=(0.77, 0.70, 0.63), glint=-.05, bright=.455, warm=WARM["brown"], own=dict(style=6, tint="1f1713")),
}
