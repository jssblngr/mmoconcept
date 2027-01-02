"""The Halfling woman: what the figure needs, and five faces. How to write one of these: docs/art/looks/faces/README.md."""
from face_person import WARM, by_colour, person

# Small people with big ears that come to a point like a leaf, round heads, and room in the face for a smile.
KIND = {"ears/{}-ear-shape-pointed": .9, "ears/{}-ear-scale-incr": .55, "ears/{}-ear-scale-vert-incr": .5, "ears/{}-ear-wing-incr": .45, "ears/{}-ear-lobe-decr": .4,
        "head/head-round": .45, "cheek/{}-cheek-volume-incr": .35, "chin/chin-height-decr": .35, "eyes/{}-eye-scale-incr": .35, "nose/nose-volume-incr": .25,
        "forehead/forehead-scale-vert-decr": .15,
        "neck/neck-scale-horiz-decr": .35, "neck/neck-scale-depth-decr": .35}

BODY = dict(
    swell=.005,
    title="the Halfling woman",
    eyes=(.016, .9776, -.075),           # between the eyeballs, on the worked head
    neck=(.006, -.003, .046),            # middle of the collar (x, z) and how thick the neck is, on the figure
    over=.008,                           # the head stands over it; the painted one is 8 mm to the side, and its neck leans
    rest={"Chest": (0, .56729, .00196), "Head": (0, .86685, .03271)},
    cut=by_colour((.006, -.003, .046), .860, .795, .72),
    scraps=.72,
    tall=1.10,
)

PEOPLE = {
    # The woman of the painting, set upright: middle forties, freckled by weather, a dry smile.
    1: person(
        "The woman of the painting, about 45",
        "female", KIND, {"head/head-oval": .45, "head/head-round": .0, "head/head-fat-decr": .35, "cheek/{}-cheek-bones-incr": .95, "cheek/{}-cheek-volume-incr": .0, "cheek/{}-cheek-volume-decr": .35, "cheek/{}-cheek-inner-decr": .15, "chin/chin-prominent-incr": .45, "chin/chin-width-incr": .1, "chin/chin-bones-incr": .3,
                   "nose/nose-scale-vert-incr": .25, "nose/nose-hump-incr": .3, "nose/nose-volume-incr": .35, "nose/nose-point-width-incr": .35, "nose/nose-scale-depth-incr": .2,
                   "eyes/{}-eye-scale-incr": .45, "eyes/{}-eye-corner2-up": .25, "eyes/{}-eye-eyefold-down": .15, "eyes/{}-eye-bag-incr": .35, "mouth/mouth-scale-horiz-incr": .65, "mouth/mouth-upperlip-volume-decr": .15, "mouth/mouth-cupidsbow-incr": .4,
                   "asym/asym-brown-1-l": .4, "asym/asym-mouth-1-r": .45, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .3},
        {"mouth-corner-puller": .65, "eye-{}-slit": .08},
        [((3.6, -2.9, .7), 1.5, (.06, .16, .2))],
        [([(4.7, -.2), (5.3, -.8), (5.6, -1.5)], .02, .09)],
        people={"caucasian": 1.0}, age=.52, muscle=.55, weight=.28, drop=.1090, shut=.05, folds="middle", deep=1.2,
        skin=dict(base=(.80, .575, .435), like="human_m_3", blush=.8, hair=(.24, .16, .11), scalp=.34, stubble=(.24, .17, .13), crease=(.72, .50, .42), upper=(.64, .345, .29), lower=(.71, .405, .345), wet=(.70, .36, .32), mottle=.08),
        freckles=.75, brows=dict(like="human_m_2", col=(.155, .095, .065), vary=.05, n=760, thick=.72, up=.15, soft=.42, long=.6), lashes=1.35,
        lash=(.09, .055, .04), iris=((.16, .12, .06), (0.41, 0.31, 0.14)), white=(0.79, 0.74, 0.66), glint=-.05, bright=.475, warm=WARM["tan"], own=dict(style=19, tint="4a3020")),
    # Twenty, round and rosy, dimpled, with strawberry plaits.
    2: person(
        "Rosy, about 20",
        "female", KIND, {"head/head-round": .7, "head/head-fat-incr": .3, "cheek/{}-cheek-volume-incr": .75, "cheek/{}-cheek-bones-incr": .2, "chin/chin-width-decr": .2, "chin/chin-triangle": .2, "chin/chin-prominent-incr": .2,
                   "nose/nose-point-up": .8, "nose/nose-scale-vert-decr": .5, "nose/nose-curve-concave": .4, "nose/nose-volume-incr": .1, "nose/nose-width1-decr": .2, "nose/nose-point-width-incr": .2,
                   "eyes/{}-eye-scale-incr": .85, "eyes/{}-eye-corner2-up": .15, "mouth/mouth-dimples-in": .6, "mouth/mouth-cupidsbow-incr": .5, "mouth/mouth-lowerlip-volume-incr": .15, "mouth/mouth-scale-horiz-incr": .25,
                   "asym/asym-brown-2-l": .25, "asym/asym-mouth-2-r": .3, "asym/asym-nose-1-l": .25, "asym/asym-eye-5-l": .2},
        {"mouth-corner-puller": .55, "eyebrows-{}-up": .15},
        [((3.6, -3.0, .7), 1.7, (.08, .15, .25))],
        people={"caucasian": 1.0}, age=.0, muscle=.42, weight=.62, drop=.1025, shut=.045, folds="young",
        skin=dict(base=(.88, .685, .575), like="human_m_3", blush=1.05, hair=(.62, .34, .17), scalp=.45, stubble=(.66, .42, .28), crease=(.76, .56, .50), upper=(.74, .40, .37), lower=(.80, .47, .43), wet=(.78, .42, .40), mottle=.065),
        freckles=.3, brows=dict(like="human_m_2", col=(.44, .255, .15), vary=.05, n=560, thick=.62, up=.2, soft=.32, long=.55), lashes=1.5,
        lash=(.22, .12, .08), iris=((.14, .20, .23), (0.43, 0.55, 0.60)), white=(0.80, 0.78, 0.73), glint=-.04, bright=.56, warm=WARM["fair"], even=False, own=dict(style=13, tint="96653a")),
    # Of African forebears, about thirty-five: high smooth cheeks, full mouth, a level amused look.
    3: person(
        "Of African forebears, about 35",
        "female", KIND, {"head/head-oval": .3, "head/head-round": .35, "cheek/{}-cheek-bones-incr": .85, "cheek/{}-cheek-volume-incr": .35, "chin/chin-prominent-incr": .45, "chin/chin-bones-incr": .25, "chin/chin-width-incr": .05,
                   "nose/nose-width1-decr": .35, "nose/nose-width2-decr": .15, "nose/nose-point-up": .3, "nose/nose-volume-incr": .1, "nose/nose-trans-forward": .2, "nose/nose-scale-vert-decr": .15,
                   "eyes/{}-eye-scale-incr": .6, "eyes/{}-eye-corner2-up": .5, "mouth/mouth-cupidsbow-incr": .55, "mouth/mouth-scale-horiz-incr": .3, "mouth/mouth-lowerlip-volume-incr": .1,
                   "asym/asym-brown-1-r": .45, "asym/asym-mouth-1-l": .35, "asym/asym-nose-3-l": .25, "asym/asym-eye-2-r": .25},
        {"mouth-corner-puller": .5, "eye-{}-slit": .12},
        [((3.6, -2.8, .7), 1.7, (.06, .16, .22)), ((0, 1.6, 2.4), 1.6, (0, -.08, .10))],
        people={"african": 1.0}, age=.05, muscle=.5, weight=.5, drop=.1065, shut=.045, folds="young", deep=1.4, dusk=True, moles=True,
        skin=dict(base=(.425, .26, .17), like="human_m_1", mottle=.06, upper=(.35, .175, .145), lower=(.47, .245, .20), wet=(.52, .26, .22)),
        brows=dict(like="human_m_1", n=820, thick=.68, up=.15, soft=.55), lashes=1.5,
        lash=(.045, .03, .025), iris=((.14, .07, .04), (0.34, 0.18, 0.09)), white=(0.76, 0.68, 0.61), glint=-.05, bright=.355, warm=WARM["dark"], even=False, own=dict(style=10, tint="2a1e18")),
    # A grandmother of East Asian forebears, about seventy-five: every line of it from smiling.
    4: person(
        "East Asian grandmother, about 75",
        "female", KIND, {"head/head-round": .55, "head/head-age-incr": .4, "cheek/{}-cheek-bones-incr": .8, "cheek/{}-cheek-volume-incr": .2, "cheek/{}-cheek-inner-decr": .1, "chin/chin-prominent-incr": .4, "chin/chin-width-incr": .15,
                   "nose/nose-scale-vert-decr": .15, "nose/nose-trans-forward": .3, "nose/nose-volume-incr": .3, "nose/nose-point-width-incr": .3, "nose/nose-scale-depth-incr": .2,
                   "eyes/{}-eye-epicanthus-in": .3, "eyes/{}-eye-eyefold-convex": .4, "eyes/{}-eye-eyefold-down": .3, "eyes/{}-eye-corner2-down": .1, "eyes/{}-eye-bag-incr": .5, "eyes/{}-eye-scale-incr": .3,
                   "mouth/mouth-upperlip-volume-decr": .3, "mouth/mouth-scale-horiz-incr": .4, "neck/neck-double-incr": .15, "neck/neck-scale-horiz-decr": .1, "neck/neck-scale-depth-decr": .3, "neck/neck-back-scale-depth-decr": .8,
                   "asym/asym-brown-2-r": .35, "asym/asym-mouth-2-l": .3, "asym/asym-nose-1-r": .25, "asym/asym-eye-5-r": .3},
        {"mouth-corner-puller": .7, "eye-{}-slit": .18},
        [((3.7, -2.7, .6), 1.6, (.1, .2, .26))],
        people={"asian": 1.0}, age=.95, muscle=.42, weight=.46, drop=.1060, shut=.055, folds="old", deep=.72, spots=.4, hoary=True, slim=.94,
        skin=dict(base=(.80, .605, .45), like="human_m_2", blush=.8, hair=(.80, .78, .74), stubble=(.82, .80, .77), scalp=.12, crease=(.70, .50, .42), mottle=.085),
        brows=dict(like="human_m_2", col=(.44, .40, .36), vary=.10, n=460, thick=.62, up=.1, soft=.22, long=.6), lashes=.8,
        lash=(.20, .14, .12), iris=((.13, .075, .045), (0.32, 0.19, 0.11)), white=(0.77, 0.72, 0.64), glint=-.12, bright=.495, warm=WARM["tan"], even=False, own=dict(style=15, tint="b3aea5")),
    # About thirty, dark strong brows, a long proud nose, brown eyes that miss nothing.
    5: person(
        "Dark and proud, about 30",
        "female", KIND, {"head/head-oval": .5, "head/head-round": .15, "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-incr": .2, "chin/chin-prominent-incr": .4, "chin/chin-width-decr": .1, "chin/chin-bones-incr": .3,
                   "nose/nose-scale-vert-incr": .25, "nose/nose-hump-incr": .4, "nose/nose-volume-incr": .1, "nose/nose-scale-depth-incr": .3, "nose/nose-point-down": .1, "nose/nose-width2-decr": .1,
                   "eyes/{}-eye-scale-incr": .75, "eyes/{}-eye-corner2-up": .35, "mouth/mouth-lowerlip-volume-incr": .3, "mouth/mouth-cupidsbow-incr": .5, "mouth/mouth-scale-horiz-incr": .3,
                   "asym/asym-brown-1-l": .4, "asym/asym-mouth-1-r": .3, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .25},
        {"mouth-corner-puller": .38},
        [((3.7, -2.7, .6), 1.6, (.05, .1, .15))],
        people={"caucasian": .8, "asian": .2}, age=.05, muscle=.52, weight=.45, drop=.1080, shut=.05, folds="young", deep=1.2, moles=True,
        skin=dict(base=(.635, .425, .29), like="human_m_2", blush=.55, mottle=.06, upper=(.52, .27, .225), lower=(.60, .33, .28), wet=(.62, .31, .27), hair=(.08, .06, .055)),
        brows=dict(like="human_m_2", col=(.065, .045, .04), n=1150, thick=.95, up=.1, soft=.6, long=.65), lashes=1.5,
        lash=(.05, .035, .03), iris=((.14, .08, .04), (0.36, 0.22, 0.10)), white=(0.79, 0.73, 0.65), glint=-.05, bright=.435, warm=WARM["brown"], even=False, own=dict(style=6, tint="1b1412")),
    # Of South Asian forebears, about twenty-two: bright-eyed, dimpled, and the jam was like that already.
    6: person(
        "Of South Asian forebears, about 22",
        "female", KIND, {"head/head-round": .35, "head/head-oval": .25, "cheek/{}-cheek-volume-incr": .5, "cheek/{}-cheek-bones-incr": .45, "chin/chin-width-decr": .35, "chin/chin-triangle": .3, "chin/chin-prominent-incr": .25, "chin/chin-height-decr": .4,
                   "nose/nose-scale-vert-decr": .1, "nose/nose-hump-incr": .1, "nose/nose-width1-decr": .2, "nose/nose-point-width-incr": .2, "nose/nose-scale-depth-incr": .15, "nose/nose-point-up": .2, "nose/nose-volume-incr": .15,
                   "eyes/{}-eye-scale-incr": 1.15, "eyes/{}-eye-corner2-up": .4, "mouth/mouth-dimples-in": .8, "mouth/mouth-cupidsbow-incr": .6, "mouth/mouth-lowerlip-volume-incr": .25, "mouth/mouth-scale-horiz-incr": .4,
                   "asym/asym-brown-1-l": .5, "asym/asym-mouth-1-r": .75, "asym/asym-nose-2-l": .2, "asym/asym-eye-3-l": .2},
        {"mouth-corner-puller": .85, "eyebrows-left-up": .45, "eye-{}-slit": .05},
        [((3.6, -2.9, .7), 1.7, (.08, .2, .28))],
        people={"caucasian": .8, "african": .1, "asian": .1}, age=.0, muscle=.42, weight=.5, drop=.1040, shut=.05, folds="young", deep=1.2, moles=True,
        skin=dict(base=(.52, .335, .225), like="human_m_2", blush=.65, mottle=.05, upper=(.42, .21, .18), lower=(.53, .28, .24), wet=(.58, .29, .25), hair=(.08, .06, .055)),
        brows=dict(like="human_m_2", col=(.07, .05, .043), n=1050, thick=.85, up=.12, soft=.55, long=.55), lashes=1.6, lid=.4,
        lash=(.04, .028, .024), iris=((.13, .07, .035), (.34, .195, .09)), white=(.80, .74, .67), glint=-.04, bright=.40, warm=WARM["brown"], even=False, own=dict(style=24, tint="221713")),
    # About fifty, broad, pink and unhurried: there is a second kettle, and it is already on.
    7: person(
        "Broad and comfortable, about 50",
        "female", KIND, {"mouth/mouth-upperlip-volume-incr": 0.1, "head/head-round": .8, "head/head-fat-incr": 0.45, "cheek/{}-cheek-volume-incr": .9, "cheek/{}-cheek-bones-incr": .35, "chin/chin-width-incr": 0.0, "chin/chin-prominent-incr": .25, "chin/chin-bones-incr": .0,
                   "nose/nose-point-up": .35, "nose/nose-volume-incr": .45, "nose/nose-point-width-incr": .5, "nose/nose-scale-vert-decr": .25, "nose/nose-width3-incr": .1,
                   "eyes/{}-eye-scale-incr": 0.85, "eyes/{}-eye-bag-incr": .45, "eyes/{}-eye-eyefold-down": .15, "eyes/{}-eye-corner2-down": .1, "mouth/mouth-scale-horiz-incr": .35, "mouth/mouth-dimples-in": .35, "mouth/mouth-cupidsbow-incr": 0.5, "neck/neck-double-incr": .85, "neck/neck-scale-horiz-decr": .1, "neck/neck-scale-depth-decr": .1,
                   "asym/asym-brown-2-r": .35, "asym/asym-mouth-2-l": .3, "asym/asym-nose-1-r": .2, "asym/asym-eye-5-r": .25},
        {"mouth-corner-puller": .65, "eye-{}-slit": .15, "eyebrows-{}-inner-up": .2},
        [((3.6, -2.9, .7), 1.9, (.14, .2, .34)), ((4.6, -7.0, -1.0), 2.0, (.04, -.12, .15))],
        people={"caucasian": 1.0}, age=.48, muscle=.38, weight=.96, drop=.1045, shut=.05, folds="middle", deep=.85,
        skin=dict(base=(.86, .65, .53), like="human_m_3", blush=1.1, flush=(.83, .46, .375), hair=(.44, .33, .22), scalp=.3, stubble=(.50, .40, .30), crease=(.74, .53, .46), upper=(.68, .375, .335), lower=(.76, .45, .40), wet=(.75, .40, .37), mottle=.06),
        freckles=.15, brows=dict(like="human_m_2", col=(.36, .26, .175), vary=.06, n=700, thick=.7, up=.1, soft=.38, long=.55), lashes=1.4,
        lash=(.16, .105, .075), iris=((.18, .14, .07), (.44, .36, .18)), white=(.78, .73, .67), glint=-.06, bright=.545, warm=WARM["fair"], even=False, own=dict(style=12, tint="7a5a36")),
    # Of East African forebears, close on eighty: small as a wren, and she will be at the top of the hill before you.
    8: person(
        "Of East African forebears, near 80",
        "female", KIND, {"mouth/mouth-cupidsbow-incr": 0.45, "head/head-oval": .5, "head/head-round": .1, "head/head-age-incr": 0.15, "head/head-fat-decr": .4, "cheek/{}-cheek-bones-incr": 1.1, "cheek/{}-cheek-volume-incr": .0, "cheek/{}-cheek-volume-decr": 0.12, "cheek/{}-cheek-inner-decr": 0.1, "chin/chin-prominent-incr": 0.35, "chin/chin-width-decr": 0.75, "chin/chin-triangle": .2,
                   "nose/nose-width1-decr": .35, "nose/nose-width2-decr": 0.35, "nose/nose-scale-vert-incr": .1, "nose/nose-trans-forward": .25, "nose/nose-hump-incr": .2,
                   "eyes/{}-eye-scale-incr": 1.35, "eyes/{}-eye-eyefold-down": .25, "eyes/{}-eye-bag-incr": .4, "eyes/{}-eye-corner2-up": .2, "mouth/mouth-upperlip-volume-decr": 0.05, "mouth/mouth-scale-horiz-incr": .45, "mouth/mouth-dimples-in": .3,
                   "asym/asym-brown-1-r": .45, "asym/asym-mouth-1-l": .35, "asym/asym-nose-3-l": .25, "asym/asym-eye-2-r": .3},
        {"mouth-corner-puller": .85, "eyebrows-{}-up": .35, "eye-{}-slit": .08},
        [((3.7, -2.5, .7), 1.5, (.06, .16, .22)), ((4.6, -5.8, -.5), 1.7, (-.2, 0, -.18))],
        people={"african": .9, "caucasian": .1}, age=0.78, muscle=0.34, weight=0.34, drop=.1075, shut=.05, folds="old", deep=0.42, spots=.2, hoary=True, dusk=True, slim=.94,
        skin=dict(base=(.37, .23, .158), like="human_m_1", blush=.55, hair=(.84, .82, .79), stubble=(.78, .76, .74), scalp=.14, crease=(.60, .48, .44), mottle=.055, upper=(.31, .155, .135), lower=(.42, .215, .185), wet=(.48, .24, .21)),
        brows=dict(like="human_m_1", col=(.60, .58, .55), vary=.09, n=560, thick=0.42, up=.18, soft=.3, long=.55), lashes=1.45,
        lash=(.055, .04, .034), iris=((.13, .07, .04), (.33, .19, .10)), white=(.73, .66, .58), glint=-.09, bright=.335, warm=WARM["dark"], even=False, own=dict(style=10, tint="b4afa7")),
}
