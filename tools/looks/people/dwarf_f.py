"""The Dwarf woman: what the figure needs, and her faces. How to write one of these: docs/art/looks/faces/README.md."""
from face_person import WARM, by_colour, person

# Broad and strong: wide jaws and cheekbones, short wide noses, brows that mean it.
KIND = {"head/head-square": .2, "head/head-round": .2, "head/head-scale-horiz-incr": .35, "cheek/{}-cheek-bones-incr": .6, "cheek/{}-cheek-volume-incr": .5, "chin/chin-width-incr": .3,
        "chin/chin-prominent-incr": .4, "chin/chin-bones-incr": .2, "chin/chin-height-decr": .25, "nose/nose-volume-incr": .3, "nose/nose-width2-incr": .3,
        "nose/nose-scale-vert-decr": .2, "eyes/{}-eye-scale-incr": .3, "forehead/forehead-scale-vert-decr": .2, "ears/{}-ear-scale-decr": .1}

BODY = dict(
    swell=.005,
    title="the Dwarf woman",
    eyes=(.009, 1.270, -.064),           # between the eyeballs, on the worked head
    neck=(.010, .002, .056),             # middle of the collar (x, z) and how thick the neck is, on the figure
    rest={"Chest": (0, .75181, .00235), "Head": (0, 1.16892, .11319)},
    cut=by_colour((.010, .002, .052), 1.172, 1.085, tails=1.11, cloth=lambda r, g, b: b / r > .535),
    scraps=1.09,
    tall=1.37,
)

PEOPLE = {
    # The woman of the painting, set upright: about forty, ruddy from the forge, freckled, square and sure of herself.
    1: person(
        "The woman of the painting, about 40",
        "female", KIND, {"cheek/{}-cheek-volume-incr": .15, "cheek/{}-cheek-bones-incr": .85, "chin/chin-bones-incr": .45, "eyes/{}-eye-scale-incr": .5, "eyes/{}-eye-eyefold-down": .2, "nose/nose-hump-incr": .2, "nose/nose-point-up": .1, "nose/nose-point-width-incr": .35, "eyes/{}-eye-corner2-up": .15, "eyes/{}-eye-bag-incr": .2, "mouth/mouth-scale-horiz-incr": .3, "mouth/mouth-cupidsbow-incr": .4,
                         "asym/asym-brown-1-l": .4, "asym/asym-mouth-1-r": .35, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .25},
        {"mouth-corner-puller": .58, "eyebrows-{}-down": .15},
        [((3.6, -2.9, .7), 1.6, (.06, .12, .18)), ((3.2, 1.7, 1.6), 1.5, (0, -.08, .12))],
        people={"caucasian": 1.0}, age=.50, muscle=.75, weight=.48, drop=.0860, shut=.05, folds="middle", deep=1.25,
        skin=dict(base=(.80, .585, .455), like="human_m_3", blush=1.05, hair=(.42, .20, .10), scalp=.4, stubble=(.40, .20, .12), crease=(.72, .50, .42), upper=(.64, .33, .28), lower=(.72, .40, .345), wet=(.72, .38, .35), jaw=(.79, .57, .44), mottle=.08),
        freckles=.4, brows=dict(like="human_m_2", col=(.34, .165, .09), vary=.06, n=1200, thick=1.1, up=.05, soft=.5, long=.65), lashes=1.4,
        lash=(.12, .065, .045), iris=((.16, .15, .09), (.38, .36, .22)), white=(.78, .72, .65), glint=-.05, bright=.535, warm=((18, 22), (21, 27), (18, 26)), own=dict(style=17, tint="63311d")),
    # Of African forebears, about thirty: a wide warm smile, high round cheeks, coils piled up out of the forge's way.
    2: person(
        "Of African forebears, about 30",
        "female", KIND, {"head/head-round": .45, "cheek/{}-cheek-bones-incr": .75, "cheek/{}-cheek-volume-incr": .45, "chin/chin-bones-incr": .25, "nose/nose-width1-decr": .2, "nose/nose-width2-incr": .0, "nose/nose-point-up": .25,
                         "eyes/{}-eye-scale-incr": .6, "eyes/{}-eye-corner2-up": .35, "mouth/mouth-scale-horiz-incr": .45, "mouth/mouth-cupidsbow-incr": .45, "mouth/mouth-dimples-in": .4, "neck/neck-scale-horiz-incr": .5, "neck/neck-scale-depth-incr": .3,
                         "asym/asym-brown-1-r": .35, "asym/asym-mouth-1-l": .35, "asym/asym-nose-3-l": .25, "asym/asym-eye-2-r": .25},
        {"mouth-corner-puller": .85, "eye-{}-slit": .08},
        [((3.6, -2.8, .7), 1.7, (.08, .2, .28)), ((0, 1.6, 2.4), 1.6, (0, -.08, .10))],
        people={"african": 1.0}, age=.05, muscle=.68, weight=.62, drop=.0870, shut=.045, folds="firm", deep=1.1, dusk=True, moles=True, slim=1.14,
        skin=dict(base=(.455, .28, .185), like="human_m_1", mottle=.06, jaw=(.435, .27, .18), upper=(.37, .185, .15), lower=(.50, .26, .21), wet=(.54, .27, .23)),
        brows=dict(like="human_m_1", n=850, thick=.72, up=.12, soft=.55), lashes=1.5,
        lash=(.045, .03, .025), iris=((.15, .08, .04), (.36, .20, .10)), white=(.76, .68, .61), glint=-.06, bright=.385, warm=WARM["dark"], own=dict(style=10, tint="2a1c16")),
    # Past seventy, with iron in her plaits and in her look: the one you ask before you dig.
    3: person(
        "Iron-grey and stern, past 70",
        "female", KIND, {"head/head-square": .35, "head/head-age-incr": .45, "head/head-fat-decr": .2, "cheek/{}-cheek-bones-incr": .8, "cheek/{}-cheek-volume-incr": .0, "cheek/{}-cheek-volume-decr": .2, "chin/chin-width-incr": .4, "chin/chin-bones-incr": .35,
                         "nose/nose-scale-vert-decr": .0, "nose/nose-hump-incr": .4, "nose/nose-point-down": .15, "nose/nose-volume-incr": .45, "nose/nose-point-width-incr": .35,
                         "eyes/{}-eye-eyefold-down": .4, "eyes/{}-eye-bag-incr": .55, "eyes/{}-eye-corner2-down": .15, "mouth/mouth-upperlip-volume-decr": .35, "mouth/mouth-scale-horiz-incr": .25, "eyebrows/eyebrows-trans-forward": .3, "neck/neck-double-incr": .15,
                         "asym/asym-brown-1-l": .5, "asym/asym-mouth-1-r": .35, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .3},
        {"mouth-corner-puller": .22, "eyebrows-{}-down": .35},
        [((3.6, -2.9, .7), 1.5, (.03, .08, .1))],
        people={"caucasian": 1.0}, age=.95, muscle=.6, weight=.42, drop=.0890, shut=.06, folds="old", deep=.72, spots=.45, hoary=True, slim=.98,
        skin=dict(base=(.80, .605, .49), like="human_m_3", blush=.85, jaw=(.785, .59, .475), hair=(.70, .68, .64), stubble=(.72, .70, .67), scalp=.25, crease=(.70, .50, .43), mottle=.08, upper=(.64, .375, .335), lower=(.70, .43, .385)),
        brows=dict(like="human_m_2", col=(.42, .38, .34), vary=.10, n=760, thick=.9, soft=.3, long=.75), wiry=True, lashes=.8,
        lash=(.24, .16, .13), iris=((.16, .21, .24), (.42, .50, .54)), white=(.76, .70, .64), glint=-.12, bright=.52, warm=((17, 21), (20, 26), (18, 25)), own=dict(style=12, tint="8f8b85")),
    # From the eastern steppe, about forty-five and heavy: round as a loaf, and laughing already.
    4: person(
        "From the eastern steppe, about 45",
        "female", KIND, {"head/head-square": .0, "head/head-round": .8, "head/head-fat-incr": .5, "cheek/{}-cheek-bones-incr": .85, "cheek/{}-cheek-volume-incr": .85, "chin/chin-width-incr": .25, "chin/chin-bones-incr": .0, "chin/chin-prominent-incr": .25,
                         "nose/nose-scale-vert-decr": .3, "nose/nose-trans-forward": .3, "nose/nose-point-width-incr": .3, "eyes/{}-eye-epicanthus-in": .3, "eyes/{}-eye-eyefold-convex": .4, "eyes/{}-eye-corner2-up": .25, "eyes/{}-eye-scale-incr": .35, "neck/neck-double-incr": .25,
                         "mouth/mouth-scale-horiz-incr": .4, "mouth/mouth-dimples-in": .3,
                         "asym/asym-brown-2-r": .35, "asym/asym-mouth-2-l": .35, "asym/asym-nose-1-r": .25, "asym/asym-eye-5-r": .25},
        {"mouth-corner-puller": .95, "eye-{}-slit": .18},
        [((3.7, -2.7, .6), 1.8, (.12, .25, .34))],
        people={"asian": 1.0}, age=.32, muscle=.5, weight=.85, drop=.0850, shut=.05, folds="middle", deep=.95,
        skin=dict(base=(.785, .57, .42), like="human_m_2", blush=1.0, jaw=(.77, .56, .415), hair=(.09, .07, .065), scalp=.5, mottle=.075, upper=(.62, .34, .285), lower=(.70, .41, .35)),
        brows=dict(like="human_m_2", col=(.10, .07, .06), n=720, thick=.7, up=.12, soft=.42, long=.55), lashes=1.2,
        lash=(.07, .045, .04), iris=((.14, .08, .045), (.32, .19, .11)), white=(.77, .71, .64), glint=-.08, bright=.51, warm=((17, 23), (21, 28), (19, 28)), own=dict(style=13, tint="241a16")),
    # Dark-browed, not yet twenty-five, from the southern passes: a proud nose, and never the first to look away.
    5: person(
        "From the southern passes, not yet 25",
        "female", KIND, {"head/head-square": .1, "head/head-oval": .3, "head/head-round": .0, "cheek/{}-cheek-bones-incr": .75, "cheek/{}-cheek-volume-incr": .1, "chin/chin-bones-incr": .35, "nose/nose-scale-vert-decr": .0, "nose/nose-scale-vert-incr": .1, "nose/nose-hump-incr": .45,
                         "nose/nose-width2-incr": .0, "nose/nose-scale-depth-incr": .25, "eyes/{}-eye-scale-incr": .75, "eyes/{}-eye-corner2-up": .4, "mouth/mouth-lowerlip-volume-incr": .3, "mouth/mouth-cupidsbow-incr": .5, "mouth/mouth-scale-horiz-incr": .15, "neck/neck-scale-horiz-incr": .6, "neck/neck-scale-depth-incr": .3, "chin/chin-width-incr": .4,
                         "asym/asym-brown-2-l": .5, "asym/asym-mouth-2-r": .3, "asym/asym-nose-1-l": .25, "asym/asym-eye-5-l": .25},
        {"mouth-corner-puller": .28, "eyebrows-{}-down": .22},
        [((3.7, -2.7, .6), 1.6, (.05, .08, .12))],
        people={"caucasian": .85, "asian": .15}, age=.0, muscle=.7, weight=.46, drop=.0880, shut=.05, folds="young", deep=1.1, moles=True, slim=1.14,
        skin=dict(base=(.70, .485, .345), like="human_m_2", blush=.65, jaw=(.69, .475, .335), mottle=.06, upper=(.55, .285, .24), lower=(.63, .35, .30), wet=(.64, .33, .29), hair=(.07, .055, .05), scalp=.6),
        brows=dict(like="human_m_2", col=(.06, .042, .036), n=1350, thick=1.15, soft=.6, long=.65), lashes=1.6,
        lash=(.045, .032, .028), iris=((.17, .10, .04), (.40, .26, .11)), white=(.78, .72, .65), glint=-.05, bright=.475, warm=WARM["brown"], own=dict(style=4, tint="211713")),
    # From the northern screes, about twenty-two: barley hair, pink cheeks, and up before the forge is lit.
    6: person(
        "From the northern screes, about 22",
        "female", KIND, {"head/head-round": 0.35, "head/head-square": 0.2, "head/head-fat-incr": .15, "cheek/{}-cheek-bones-incr": 0.75, "cheek/{}-cheek-volume-incr": 0.45, "chin/chin-width-incr": 0.3, "chin/chin-bones-incr": 0.3, "chin/chin-prominent-incr": 0.55, "chin/chin-cleft-incr": .35,
                         "nose/nose-scale-vert-decr": .45, "nose/nose-point-up": 0.5, "nose/nose-curve-concave": 0.15, "nose/nose-width2-incr": .15, "nose/nose-point-width-incr": .3,
                         "eyes/{}-eye-scale-incr": 0.7, "eyes/{}-eye-corner2-up": .2, "mouth/mouth-scale-horiz-incr": .4, "mouth/mouth-dimples-in": .7, "mouth/mouth-cupidsbow-incr": .5, "mouth/mouth-lowerlip-volume-incr": .1,
                         "asym/asym-brown-1-r": .3, "asym/asym-mouth-1-l": .35, "asym/asym-nose-3-l": .2, "asym/asym-eye-2-r": .2},
        {"mouth-corner-puller": .8, "eyebrows-{}-up": .3},
        [((3.6, -2.9, .7), 1.8, (.10, .22, .30))],
        people={"caucasian": 1.0}, age=0.1, muscle=.62, weight=0.58, drop=.0850, shut=.05, folds="young", deep=1.1,
        skin=dict(base=(.875, .675, .56), like="human_m_3", blush=1.15, flush=(.86, .50, .41), jaw=(.865, .655, .54), hair=(.68, .50, .28), scalp=.35, stubble=(.70, .54, .34), crease=(.76, .55, .49), upper=(.72, .395, .36), lower=(.79, .46, .42), wet=(.78, .41, .39), mottle=.055),
        freckles=.25, brows=dict(like="human_m_2", col=(.48, .33, .18), vary=.05, n=900, thick=1.0, up=.15, soft=.42, long=.55), lashes=1.6,
        lash=(.20, .13, .08), iris=((.12, .19, .26), (.38, .54, .66)), white=(.80, .76, .71), glint=-.04, bright=.575, warm=((17, 22), (21, 27), (18, 25)), own=dict(style=40, tint="a67d3f")),
    # Of South Asian forebears, about fifty-five: a grey streak for every apprentice, and the hammer hand is still hers.
    7: person(
        "Of South Asian forebears, about 55",
        "female", KIND, {"head/head-square": .1, "head/head-oval": .35, "head/head-round": .05, "cheek/{}-cheek-bones-incr": .85, "cheek/{}-cheek-volume-incr": .05, "cheek/{}-cheek-volume-decr": .1, "chin/chin-width-incr": .2, "chin/chin-bones-incr": .2, "chin/chin-prominent-incr": .5,
                         "nose/nose-scale-vert-decr": .0, "nose/nose-scale-vert-incr": .1, "nose/nose-hump-incr": .65, "nose/nose-volume-incr": .45, "nose/nose-point-down": .25, "nose/nose-scale-depth-incr": .35, "nose/nose-width2-incr": .15, "nose/nose-point-width-incr": .2,
                         "eyes/{}-eye-scale-incr": .8, "eyes/{}-eye-eyefold-down": .4, "eyes/{}-eye-bag-incr": .6, "eyes/{}-eye-corner2-up": .1, "mouth/mouth-scale-horiz-incr": .2, "mouth/mouth-lowerlip-volume-incr": .3, "mouth/mouth-cupidsbow-incr": .4, "neck/neck-double-incr": .15,
                         "asym/asym-brown-2-l": .5, "asym/asym-mouth-2-r": .4, "asym/asym-nose-1-l": .3, "asym/asym-eye-5-l": .3},
        {"mouth-corner-puller": .3, "eyebrows-{}-down": .2, "eye-{}-slit": .18},
        [((3.6, -2.8, .7), 1.5, (.03, .08, .12)), ((3.2, 1.7, 1.6), 1.5, (0, -.06, .10))],
        [([(.64, .7), (.56, 1.5), (.66, 2.3)], .035, .11), ([(4.7, -.2), (5.3, -.9), (5.6, -1.8)], .025, .09)],
        people={"caucasian": .85, "african": .15}, age=.54, muscle=.68, weight=.5, drop=.0885, shut=.055, folds="middle", deep=1.15, moles=True, dusk=True,
        skin=dict(base=(.475, .305, .205), like="human_m_2", blush=.55, jaw=(.46, .295, .20), mottle=.06, upper=(.37, .185, .155), lower=(.47, .245, .21), wet=(.52, .26, .225), hair=(.14, .12, .11), scalp=.35, crease=(.64, .48, .42)),
        brows=dict(like="human_m_2", col=(.085, .065, .057), n=1150, thick=1.05, soft=.5, long=.65), lashes=1.25,
        lash=(.04, .028, .024), iris=((.12, .065, .035), (.30, .17, .085)), white=(.72, .65, .57), glint=-.08, bright=.385, warm=WARM["dark"], lid=.6, shine=.5, own=dict(style=39, tint="4b4441")),
    # Of West African forebears, past seventy: small, round and soft-spoken, and her pockets are full of honeycomb.
    8: person(
        "Of African forebears, past 70",
        "female", KIND, {"chin/chin-triangle": 0.2, "head/head-round": .6, "head/head-square": .05, "head/head-age-incr": .25, "head/head-fat-incr": .2, "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-incr": .5, "chin/chin-width-incr": 0.0, "chin/chin-bones-incr": .05, "chin/chin-prominent-incr": .3,
                         "nose/nose-width2-incr": 0.0, "nose/nose-flaring-incr": .15, "nose/nose-point-up": .2, "nose/nose-scale-vert-decr": .25, "nose/nose-trans-forward": .2,
                         "eyes/{}-eye-scale-incr": 1.1, "eyes/{}-eye-eyefold-down": .3, "eyes/{}-eye-bag-incr": .5, "eyes/{}-eye-corner2-down": 0.0, "mouth/mouth-scale-horiz-incr": .35, "mouth/mouth-upperlip-volume-decr": 0.0, "mouth/mouth-dimples-in": .3, "neck/neck-double-incr": .35,
                         "asym/asym-brown-1-l": .35, "asym/asym-mouth-1-r": .3, "asym/asym-nose-2-l": .25, "asym/asym-eye-3-l": .3},
        {"mouth-corner-puller": .8, "eye-{}-slit": .15, "eyebrows-{}-inner-up": .35},
        [((3.6, -2.7, .7), 1.7, (.08, .2, .28)), ((0, 1.6, 2.4), 1.6, (0, -.06, .08))],
        people={"african": 1.0}, age=0.76, muscle=0.35, weight=.66, drop=.0865, shut=.05, folds="old", deep=0.42, spots=.2, hoary=True, dusk=True, moles=True,
        skin=dict(base=(.415, .26, .175), like="human_m_1", blush=.6, jaw=(.40, .25, .168), hair=(.82, .80, .77), stubble=(.76, .74, .72), scalp=.16, crease=(.60, .48, .44), mottle=.055, upper=(.35, .175, .15), lower=(.46, .24, .20), wet=(.52, .26, .225)),
        brows=dict(like="human_m_1", col=(.56, .54, .51), vary=.09, n=640, thick=0.42, up=.12, soft=.32, long=.55), lashes=1.4,
        lash=(.055, .04, .034), iris=((.13, .07, .04), (.32, .18, .10)), white=(.72, .64, .57), glint=-.10, bright=.355, warm=WARM["dark"], own=dict(style=25, tint="b7b2a9")),
}
