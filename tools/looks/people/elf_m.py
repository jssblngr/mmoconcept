"""The Elf man: what the figure needs, and five faces. How to write one of these: docs/art/looks/faces/README.md."""
from face_person import WARM, person

# Tall narrow people: long fine-boned faces, high cheekbones, long necks, and ears that stand out sideways like a leaf.
KIND = {"ears/{}-ear-lobe-decr": .5, "head/head-oval": .3, "forehead/forehead-temple-incr": .6, "head/head-fat-decr": .3, "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-decr": .2,
        "neck/neck-scale-horiz-decr": .3, "neck/neck-scale-depth-decr": .3, "neck/neck-back-scale-depth-decr": .6}


def cut(c, tint, head):
    """Skin and silver hair are lighter than the plum cloak and the grey collar, and all three are greyish."""
    r, g, b = tint.T
    throat = (abs(c[:, 0] - .001) < .05) & (c[:, 2] < -.03) & (r > .38) & (g / r < .80) & (c[:, 1] > 1.545)
    neck = (c[:, 1] > 1.605) & ((c[:, 0]) ** 2 + (c[:, 2] + .015) ** 2 < .068 ** 2) & (r > .42)
    tail = (c[:, 2] > .055) & (abs(c[:, 0] - .015) < .075) & (c[:, 1] > 1.36) & (r > .38) & (g / r > .70)
    # Slips of the painted neck and of the collar's lining stood up along its edge like teeth.
    far = ((c[:, 0]) ** 2 + (c[:, 2] + .040) ** 2) ** .5
    teeth = (c[:, 2] < -.05) & (c[:, 1] > 1.56) & (c[:, 1] < 1.606) & ((far < .0465) | (far < .0505) & (abs(c[:, 0]) < .012))
    return (c[:, 1] > 1.668) | throat | neck | tail | teeth


def mended(c, tint):
    """Where the painted plait was one piece with the cloak, and the hair tools' cloth is worn instead."""
    return (c[:, 1] < 1.655) & (c[:, 2] > .028)


def laid(c, tint):
    """How much of theirs is needed: the painted neckline above it is whole."""
    return mended(c, tint) & (c[:, 1] < 1.600)


def spoilt(c, tint):
    """The painted cloth that goes there. Beside the plait, and dark behind it, it is still good, and stays over the new."""
    r, g, b = tint.T
    plum = (r < .345) & (g / r < .715)                   # the cloak's own dark cloth, wherever it is
    torn = (c[:, 2] > .108) & (c[:, 1] > 1.565) & (c[:, 1] < 1.59)        # but for teeth it had round the plait
    return mended(c, tint) & (~plum | torn) & ((c[:, 0] > -.0045) & (c[:, 0] < .038) | (c[:, 1] > 1.612))


BODY = dict(
    title="the Elf man",
    eyes=(.0, 1.775, -.132),             # between the eyeballs, on the worked head
    neck=(.0, -.040, .044),              # middle of the collar (x, z) and how thick the neck is, on the figure
    over=.0,
    rest={"Chest": (0, 1.14123, .00287), "Head": (0, 1.64562, .02337)},
    cut=cut,
    mended=(laid, spoilt),
    fold=dict(turns=(84, 276), low=1.602, top=1.655, out=.010, wool=(1, (-.055, -.005), (1.14, 1.21))),
    hem=False,                           # his throat goes on down by itself (MEET)
    scraps=1.60,
    tall=1.88,
    ear=(93, .142, .92, .9, 0),          # the painted ears' root, which the hair is cut round (hair_heads.py gives none)
    slide=.022,
    jaw=dict(wide=.87, deep=.95),        # a slim neck, set well in under the jaw
    chin=True,                           # his hangs out over the collar: keep the neck from pulling at it
    leaf=dict(tip=(18.8, 1.0, -14.2), high=5.5, belly=.15, thin=1.4, cup=1.2, sag=.5, hang=1.6, bow=.8),
)

# His skull is broad at the temples, where every face must meet it, and his neck comes forward out of a high collar.
MEET = [((6.0, 1.3, -3.4), 1.9, (.55, 0, .2)), ((0, -18.6, -13), 4.0, (0, -2.6, 0))]

# The skin of the open throat goes on down inside the collar, so that nobody sees where it turns under.
MEET += [((0, -25.0, -2.5), 3.6, (0, -1.8, 0)), ((6.0, -24.5, -3.5), 3.4, (0, -1.4, 0))]


def corner(much, lean=.0):
    """A corner of jaw below the ear, as the painted man has it: without one a long face on a slim neck is a wedge. lean: how
    far the jaw draws in between there and the chin."""
    return [((5.3, -7.0, -4.6), 1.7, (much, -.05, .1)), ((4.3, -9.3, -1.8), 1.7, (-lean, .05, 0))]


# Red and yellow (Lab a, b) in the dark, middle and light parts of the painted Elf man's face.
GOLD = ((14, 21), (18, 26), (15, 22))

PEOPLE = {
    # The man of the painting, set upright: straight dark brows, hollow cheeks, and a look that has not decided about you.
    1: person(
        "The man of the painting",
        "male", KIND, {"head/head-oval": .3, "cheek/{}-cheek-bones-incr": .8, "cheek/{}-cheek-volume-decr": .3, "cheek/{}-cheek-inner-decr": .1, "chin/chin-prominent-incr": .4, "chin/chin-width-decr": .15, "chin/chin-bones-incr": .5, "chin/chin-height-decr": .1,
                 "nose/nose-scale-vert-decr": .3, "nose/nose-scale-depth-decr": .35, "nose/nose-trans-up": .1, "nose/nose-hump-decr": .2, "mouth/mouth-trans-up": .2, "nose/nose-width1-decr": .2, "nose/nose-width2-decr": .35, "nose/nose-width3-decr": .45, "nose/nose-point-width-decr": .3, "nose/nose-volume-decr": .3,
                 "eyes/{}-eye-scale-incr": .6, "eyes/{}-eye-trans-out": .2, "eyes/{}-eye-corner2-up": .3, "eyes/{}-eye-eyefold-down": .35, "eyebrows/eyebrows-trans-down": .4, "eyebrows/eyebrows-trans-forward": .25,
                 "mouth/mouth-lowerlip-volume-incr": .25, "mouth/mouth-cupidsbow-incr": .45, "mouth/mouth-scale-horiz-incr": .25,
                 "asym/asym-brown-1-r": .2, "asym/asym-mouth-1-l": .15, "asym/asym-nose-3-l": .1, "asym/asym-eye-2-r": .15},
        {"mouth-corner-puller": .14, "eye-{}-slit": .14, "eyebrows-{}-down": .1},
        MEET + corner(.24, .30),
        people={"caucasian": 1.0}, age=.06, muscle=.56, weight=.32, drop=.1090, shut=.05, folds="young", deep=1.3,
        skin=dict(base=(.80, .585, .45), like="human_m_3", blush=.6, hair=(.70, .67, .62), scalp=.30, stubble=(.45, .37, .31), crease=(.70, .50, .42), upper=(.62, .385, .32), lower=(.69, .445, .38), wet=(.66, .38, .33), mottle=.03),
        brows=dict(like="human_m_2", col=(.27, .185, .145), vary=.04, n=1150, thick=.9, up=-.22, soft=.65, long=.65), stubble=(4500, .11, .3), shadow=.10,
        lash=(.09, .06, .045), iris=((.20, .20, .13), (.54, .55, .38)), white=(.75, .70, .64), glint=-.06, bright=.515, warm=GOLD, own=dict(style=8, tint="a0958a")),
    # Of West African forebears, twenty or so, long as a heron, with a smile that arrives before he does.
    2: person(
        "Of African forebears, about 20",
        "male", KIND, {"head/head-oval": .5, "head/head-scale-vert-incr": .1, "cheek/{}-cheek-bones-incr": .85, "cheek/{}-cheek-volume-decr": .2, "chin/chin-prominent-incr": .35, "chin/chin-width-incr": .15, "chin/chin-bones-incr": .6,
                 "nose/nose-width1-decr": .4, "nose/nose-width2-decr": .3, "nose/nose-width3-decr": .25, "nose/nose-point-up": .2, "nose/nose-trans-forward": .2, "nose/nose-scale-vert-decr": .1, "nose/nose-volume-decr": .2,
                 "eyes/{}-eye-scale-incr": .6, "eyes/{}-eye-corner2-up": .4, "mouth/mouth-scale-horiz-incr": .35, "mouth/mouth-cupidsbow-incr": .45,
                 "asym/asym-brown-1-l": .25, "asym/asym-mouth-1-r": .2, "asym/asym-nose-2-l": .15, "asym/asym-eye-3-l": .15},
        {"mouth-corner-puller": .6, "eye-{}-slit": .08, "eyebrows-{}-up": .15},
        MEET + corner(.14, .18) + [((3.6, -2.8, .7), 1.7, (.06, .18, .2)), ((0, 1.6, 2.4), 1.6, (0, -.10, .10))],
        people={"african": 1.0}, age=.0, muscle=.55, weight=.36, drop=.1130, shut=.045, folds="young", deep=1.7, dusk=True,
        skin=dict(base=(.335, .205, .145), like="human_m_1", stubble=(.09, .065, .055), beard=.5, mottle=.04, upper=(.27, .14, .12), lower=(.40, .205, .175), wet=(.47, .235, .205)),
        brows=dict(like="human_m_1", n=1050, thick=1.15, up=-.1), stubble=(6000, .12, 1.2), shadow=.26,
        lash=(.04, .028, .024), iris=((.14, .075, .04), (.34, .18, .09)), white=(.76, .69, .62), glint=-.06, bright=.315, warm=WARM["dark"], leaf=dict(tip=(19.0, 1.5, -14.0)), own=dict(style=11, tint="1d1614")),
    # Of East Asian forebears and very old: spare, dry, clear-eyed, and quite aware of what you are up to.
    3: person(
        "Of East Asian forebears, past 80",
        "male", KIND, {"head/head-oval": .35, "head/head-diamond": .15, "head/head-fat-decr": .3, "cheek/{}-cheek-bones-incr": 1.0, "cheek/{}-cheek-volume-decr": .25, "chin/chin-prominent-incr": .45, "chin/chin-bones-incr": .65,
                 "nose/nose-trans-forward": .35, "nose/nose-scale-depth-incr": .2, "nose/nose-hump-incr": .15, "nose/nose-width2-decr": .15, "nose/nose-width3-decr": .2,
                 "eyes/{}-eye-epicanthus-in": .3, "eyes/{}-eye-eyefold-convex": .15, "eyes/{}-eye-corner2-up": .65, "eyes/{}-eye-bag-decr": .15, "eyes/{}-eye-scale-incr": .6,
                 "mouth/mouth-upperlip-volume-decr": .1, "mouth/mouth-scale-horiz-incr": .3, "mouth/mouth-cupidsbow-incr": .2,
                 "asym/asym-brown-2-l": .35, "asym/asym-mouth-2-r": .2, "asym/asym-nose-1-l": .15, "asym/asym-eye-5-l": .15},
        {"mouth-corner-puller": .58, "eye-{}-slit": .16, "eyebrows-left-up": .2, "eyebrows-{}-down": .2},
        MEET + corner(.16, .22) + [((3.6, -2.8, .7), 1.5, (.04, .12, .18))],
        people={"asian": 1.0}, age=.60, muscle=.55, weight=.33, drop=.1130, shut=.12, folds="old", deep=.38, inked=.42, spots=.5, hoary=True, slim=.96,
        skin=dict(base=(.80, .605, .45), like="human_m_2", blush=.55, hair=(.84, .82, .78), stubble=(.82, .80, .77), scalp=.12, beard=.5, crease=(.68, .49, .41), mottle=.05),
        brows=dict(like="human_m_3", col=(.66, .63, .58), n=620, long=1.15, thick=.85, soft=.2), wiry=True, stubble=(1500, .18, .3), shadow=.02,
        lash=(.17, .12, .10), iris=((.12, .075, .045), (.31, .19, .11)), white=(.78, .73, .66), glint=-.10, bright=.495, warm=WARM["tan"], leaf=dict(tip=(18.8, -.4, -14.2), sag=.4), own=dict(style=9, tint="aaa69e")),
    # Of South Asian forebears, about fifty: broader than most Elves, grey at the temples, patient and kind.
    4: person(
        "Of South Asian forebears, about 50",
        "male", KIND, {"head/head-oval": .15, "head/head-square": .2, "head/head-fat-decr": .1, "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-incr": .1, "cheek/{}-cheek-volume-decr": .0, "chin/chin-prominent-incr": .4, "chin/chin-width-incr": .2, "chin/chin-bones-incr": .6,
                 "nose/nose-hump-incr": .25, "nose/nose-scale-vert-decr": .15, "nose/nose-scale-depth-decr": .1, "nose/nose-width2-decr": .15, "nose/nose-width3-decr": .2, "nose/nose-point-width-decr": .2,
                 "eyes/{}-eye-scale-incr": .65, "eyes/{}-eye-bag-incr": .15, "eyes/{}-eye-eyefold-down": .15, "mouth/mouth-scale-horiz-incr": .35, "mouth/mouth-lowerlip-volume-incr": .25, "mouth/mouth-cupidsbow-incr": .35,
                 "asym/asym-brown-1-l": .25, "asym/asym-mouth-1-r": .2, "asym/asym-nose-2-l": .15, "asym/asym-eye-3-l": .15},
        {"mouth-corner-puller": .42, "eye-{}-slit": .08, "eyebrows-{}-inner-up": .12},
        MEET + corner(.32, .04) + [((3.6, -2.9, .7), 1.7, (.06, .15, .2))],
        [([(4.7, -.2), (5.3, -.9), (5.6, -1.8)], .018, .10)],
        people={"caucasian": .85, "african": .15}, age=.36, muscle=.6, weight=.46, drop=.1130, shut=.055, folds="middle", deep=.95, inked=.75, moles=True,
        skin=dict(base=(.56, .37, .25), like="human_m_2", blush=.55, hair=(.16, .13, .12), scalp=.5, stubble=(.24, .20, .185), beard=.75, crease=(.66, .48, .41), upper=(.44, .235, .195), lower=(.52, .295, .25), wet=(.56, .29, .25), mottle=.045),
        brows=dict(like="human_m_2", col=(.085, .065, .058), vary=.06, n=1250, soft=.55, thick=1.2, long=.8), stubble=(6500, .14, .4), shadow=.24,
        lash=(.05, .035, .03), iris=((.13, .075, .04), (.33, .195, .10)), white=(.75, .68, .60), glint=-.08, bright=.405, warm=WARM["brown"], leaf=dict(tip=(18.4, .6, -14.2), high=5.7), own=dict(style=6, tint="37302d")),
    # From the far north, about thirty-five: copper hair, freckles, a nose that was broken once, and no patience at all.
    5: person(
        "From the far north, about 35",
        "male", KIND, {"head/head-oval": .15, "head/head-rectangular": .15, "cheek/{}-cheek-bones-incr": .8, "cheek/{}-cheek-volume-decr": .3, "chin/chin-prominent-incr": .45, "chin/chin-width-incr": .2, "chin/chin-bones-incr": .7, "chin/chin-cleft-incr": .3,
                 "nose/nose-hump-incr": .25, "nose/nose-width2-incr": .1, "nose/nose-width3-decr": .25, "nose/nose-point-width-decr": .15, "nose/nose-scale-vert-decr": .3, "nose/nose-scale-depth-decr": .35,
                 "eyes/{}-eye-scale-incr": .55, "eyes/{}-eye-corner2-up": .25, "eyes/{}-eye-eyefold-down": .2, "eyebrows/eyebrows-trans-forward": .3, "eyebrows/eyebrows-trans-down": .3, "mouth/mouth-scale-horiz-incr": .35, "mouth/mouth-lowerlip-volume-incr": .25, "mouth/mouth-cupidsbow-incr": .3,
                 "asym/asym-brown-2-r": .35, "asym/asym-mouth-2-l": .3, "asym/asym-nose-1-r": .45, "asym/asym-eye-5-r": .15},
        {"mouth-corner-puller": .2, "eye-{}-slit": .16, "eyebrows-{}-down": .2},
        MEET + corner(.28, .22),
        [([(2.15, 1.9), (2.6, 2.6), (2.95, 3.4)], .02, .06)],
        people={"caucasian": 1.0}, age=.10, muscle=.70, weight=.40, drop=.1130, shut=.055, folds="firm", deep=.85,
        skin=dict(base=(.845, .64, .525), like="human_m_3", blush=.95, hair=(.55, .27, .13), scalp=.5, stubble=(.60, .34, .19), beard=.6, crease=(.70, .48, .41), upper=(.64, .38, .33), lower=(.70, .43, .38), mottle=.05),
        freckles=.42, brows=dict(like="human_m_2", col=(.42, .22, .115), vary=.07, n=1050, soft=.5, thick=1.05, up=-.15, long=.75), stubble=(6500, .15, .3), shadow=.10,
        lash=(.28, .15, .09), iris=((.14, .20, .24), (.42, .54, .60)), white=(.78, .72, .66), glint=-.07, bright=.515, warm=WARM["fair"], leaf=dict(tip=(18.4, 1.2, -14.6), sag=.7), own=dict(style=4, tint="8a4420")),
    # From the dry valleys of the west, twenty-five or so: a brow like still water, and the last to hear his own name called.
    6: person(
        "From the dry western valleys, about 25",
        "male", KIND, {"head/head-oval": .55, "head/head-diamond": .3, "cheek/{}-cheek-bones-incr": 1.0, "cheek/{}-cheek-volume-decr": .1, "chin/chin-prominent-incr": 0.45, "chin/chin-width-decr": 0.1, "chin/chin-triangle": .15, "chin/chin-bones-incr": 0.45,
                 "nose/nose-hump-incr": .45, "nose/nose-trans-forward": .35, "nose/nose-scale-depth-incr": .3, "nose/nose-width2-decr": .05, "nose/nose-scale-vert-incr": .1, "nose/nose-point-width-incr": .1,
                 "eyes/{}-eye-scale-incr": .95, "eyes/{}-eye-corner2-up": .2, "eyes/{}-eye-eyefold-down": .45, "eyes/{}-eye-eyefold-convex": .2, "mouth/mouth-cupidsbow-incr": .55, "mouth/mouth-lowerlip-volume-incr": 0.15, "mouth/mouth-upperlip-volume-incr": 0.0, "eyebrows/eyebrows-trans-up": .15,
                 "asym/asym-brown-1-l": .3, "asym/asym-mouth-1-r": .25, "asym/asym-nose-2-l": .25, "asym/asym-eye-3-l": .25},
        {"mouth-corner-puller": .28, "eye-{}-slit": .26, "eyebrows-{}-up": .2},
        MEET + [((3.6, -2.8, .7), 1.5, (.02, .08, .14)), ((4.7, -7.2, -1.6), 2.4, (-.35, 0, 0))],
        people={"asian": .6, "caucasian": .4}, age=.0, muscle=0.6, weight=.38, drop=.1120, shut=.06, folds="young", deep=1.3,
        skin=dict(base=(.685, .46, .315), like="human_m_2", blush=.7, hair=(.08, .06, .055), scalp=.5, stubble=(.14, .11, .10), beard=.5, upper=(.53, .285, .235), lower=(.62, .35, .295), mottle=.04),
        brows=dict(like="human_m_2", col=(.085, .06, .05), n=1000, thick=.85, up=.08, soft=.5, long=.65), stubble=(900, .10, .3), shadow=.05, lashes=1.3, lid=.35,
        lash=(.05, .035, .03), iris=((.14, .08, .04), (.36, .22, .11)), white=(.78, .72, .65), glint=-.05, bright=.45, warm=WARM["brown"], leaf=dict(tip=(18.9, 1.8, -14.0)), own=dict(style=7, tint="1e1714")),
    # Of West African forebears and older than most songs: hollow-cheeked, grave, white as frost at the brow.
    7: person(
        "Of African forebears, past 80",
        "male", KIND, {"head/head-oval": .45, "head/head-rectangular": .25, "head/head-age-incr": .35, "head/head-fat-decr": .5, "cheek/{}-cheek-bones-incr": 1.15, "cheek/{}-cheek-volume-decr": .5, "cheek/{}-cheek-inner-decr": .35, "chin/chin-prominent-incr": .5, "chin/chin-width-incr": .05, "chin/chin-bones-incr": .55, "chin/chin-height-incr": .15,
                 "nose/nose-width1-decr": .3, "nose/nose-width2-decr": .1, "nose/nose-scale-vert-incr": .25, "nose/nose-trans-forward": .25, "nose/nose-hump-incr": .25, "nose/nose-flaring-incr": .1,
                 "eyes/{}-eye-scale-incr": .4, "eyes/{}-eye-eyefold-down": .5, "eyes/{}-eye-bag-incr": .5, "eyes/{}-eye-corner2-down": .1, "mouth/mouth-upperlip-volume-decr": .35, "mouth/mouth-lowerlip-volume-decr": .1, "mouth/mouth-scale-horiz-incr": .25, "mouth/mouth-angles-down": .15, "eyebrows/eyebrows-trans-forward": .25,
                 "asym/asym-brown-1-r": .4, "asym/asym-mouth-1-l": .3, "asym/asym-nose-3-l": .3, "asym/asym-eye-2-r": .35},
        {"mouth-corner-puller": .12, "eye-{}-slit": .15, "eyebrows-{}-inner-up": .15},
        MEET + [((3.7, -2.5, .7), 1.5, (.04, .08, .12)), ((4.6, -5.8, -.6), 1.7, (-.25, 0, -.2)), ((0, 1.6, 2.4), 1.6, (0, -.06, .12))],
        people={"african": .9, "caucasian": .1}, age=.9, muscle=.5, weight=.24, drop=.1145, shut=.06, folds="old", deep=.68, spots=.25, hoary=True, dusk=True, slim=.96,
        skin=dict(base=(.315, .20, .145), like="human_m_1", blush=.45, hair=(.84, .82, .79), scalp=.14, stubble=(.78, .76, .73), beard=.5, mottle=.05, crease=(.60, .48, .44)),
        brows=dict(like="human_m_3", col=(.72, .70, .66), n=700, long=.95, thick=.75, soft=.2, vary=.10), stubble=(1800, .13, 1.1), shadow=.03,
        lash=(.06, .045, .04), iris=((.15, .09, .05), (.40, .25, .13)), white=(.70, .63, .56), glint=-.11, bright=.30, warm=WARM["dark"], leaf=dict(tip=(18.8, -.8, -14.4), sag=.35), own=dict(style=16, tint="bcb7ae")),
    # A courtier once, from the green south, near sixty: everything about him is raised, his brows first.
    8: person(
        "From the green south, about 60",
        "male", KIND, {"head/head-oval": .25, "head/head-invertedtriangular": .2, "head/head-fat-decr": .15, "cheek/{}-cheek-bones-incr": .55, "cheek/{}-cheek-volume-decr": .25, "chin/chin-prominent-incr": .15, "chin/chin-width-decr": .45, "chin/chin-height-decr": .15, "chin/chin-bones-incr": .0, "forehead/forehead-scale-vert-incr": .2,
                 "nose/nose-scale-vert-incr": .4, "nose/nose-scale-depth-incr": .55, "nose/nose-hump-incr": .5, "nose/nose-width1-decr": .35, "nose/nose-width2-decr": .35, "nose/nose-width3-decr": .25, "nose/nose-point-down": .1, "nose/nose-nostrils-angle-up": .3,
                 "eyes/{}-eye-scale-incr": .55, "eyes/{}-eye-eyefold-down": .6, "eyes/{}-eye-bag-incr": .55, "eyes/{}-eye-corner2-down": .25, "mouth/mouth-upperlip-volume-decr": .3, "mouth/mouth-scale-horiz-decr": .1, "mouth/mouth-cupidsbow-incr": .5, "eyebrows/eyebrows-trans-up": .45, "eyebrows/eyebrows-angle-up": .2, "neck/neck-double-incr": .1,
                 "asym/asym-brown-2-l": .55, "asym/asym-mouth-2-r": .6, "asym/asym-nose-1-l": .2, "asym/asym-eye-5-l": .3},
        {"mouth-corner-puller": .38, "eyebrows-{}-up": .5, "eye-{}-slit": .1},
        MEET + [((3.6, -2.8, .7), 1.5, (.03, .08, .14)), ((4.7, -7.0, -1.6), 2.2, (-.3, 0, 0))],
        people={"caucasian": 1.0}, age=.62, muscle=.42, weight=.44, drop=.1125, shut=.06, folds="middle", deep=1.25, spots=.2,
        skin=dict(base=(.845, .645, .525), like="human_m_3", blush=.85, hair=(.52, .46, .40), scalp=.35, stubble=(.58, .53, .47), beard=.4, crease=(.70, .50, .42), upper=(.64, .375, .33), lower=(.71, .44, .385), mottle=.05),
        brows=dict(like="human_m_2", col=(.36, .29, .235), vary=.07, n=900, thick=.75, up=.35, soft=.4, long=.65), stubble=(1500, .11, .3), shadow=.04,
        lash=(.16, .11, .085), iris=((.18, .17, .10), (.46, .44, .28)), white=(.77, .71, .64), glint=-.08, bright=.525, warm=WARM["fair"], leaf=dict(tip=(18.6, .9, -14.2)), own=dict(style=3, tint="7d6c5c")),
}
