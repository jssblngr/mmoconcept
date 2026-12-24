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
    chin=True,                           # his hangs out over the collar: keep the neck from pulling at it
    leaf=dict(tip=(18.8, 1.0, -14.2), high=5.5, belly=.15, thin=1.4, cup=1.2, sag=.5, hang=1.6, bow=.8),
)

# His skull is broad at the temples, where every face must meet it, and his neck comes forward out of a high collar.
MEET = [((6.0, 1.3, -3.4), 1.9, (.55, 0, .2)), ((0, -13.0, -13.0), 3.2, (0, 0, 1.6)), ((3.5, -13.0, -11.5), 2.6, (-.3, 0, 1.0)), ((0, -18.6, -13), 4.0, (0, -2.6, 0))]

# The skin of the open throat goes on down inside the collar, so that nobody sees where it turns under.
MEET += [((0, -25.0, -2.5), 3.6, (0, -1.8, 0)), ((6.0, -24.5, -3.5), 3.4, (0, -1.4, 0))]

# Red and yellow (Lab a, b) in the dark, middle and light parts of the painted Elf man's face.
GOLD = ((14, 21), (18, 26), (15, 22))

PEOPLE = {
    # The man of the painting, set upright: straight dark brows, hollow cheeks, and a look that has not decided about you.
    1: person(
        "The man of the painting",
        "male", KIND, {"head/head-oval": .4, "cheek/{}-cheek-bones-incr": 1.0, "cheek/{}-cheek-volume-decr": .1, "cheek/{}-cheek-inner-decr": .1, "chin/chin-prominent-incr": .5, "chin/chin-width-decr": .7, "chin/chin-triangle": .2, "chin/chin-bones-incr": .15, "chin/chin-height-decr": .05, "head/head-scale-vert-decr": .15,
                 "nose/nose-scale-vert-decr": .25, "nose/nose-trans-up": .2, "mouth/mouth-trans-up": .35, "nose/nose-width1-decr": .15, "nose/nose-width2-decr": .35, "nose/nose-width3-decr": .5, "nose/nose-point-width-decr": .55, "nose/nose-volume-decr": .35, "nose/nose-hump-incr": .25, "nose/nose-scale-depth-incr": .15,
                 "eyes/{}-eye-scale-incr": .75, "eyes/{}-eye-trans-out": .3, "eyes/{}-eye-corner2-up": .25, "eyes/{}-eye-eyefold-down": .5, "eyebrows/eyebrows-trans-down": .55, "eyebrows/eyebrows-trans-forward": .2,
                 "mouth/mouth-upperlip-volume-decr": .05, "mouth/mouth-lowerlip-volume-incr": .3, "mouth/mouth-cupidsbow-incr": .5, "mouth/mouth-scale-horiz-decr": .05,
                 "asym/asym-brown-1-r": .3, "asym/asym-mouth-1-l": .25, "asym/asym-nose-3-l": .25, "asym/asym-eye-2-r": .25},
        {"mouth-corner-puller": .16, "eye-{}-slit": .18, "eyebrows-{}-down": .1},
        MEET + [((4.7, -7.2, -1.6), 3.0, (-.6, 0, 0))],
        people={"caucasian": 1.0}, age=.06, muscle=.56, weight=.32, drop=.1090, shut=.05, folds="young", deep=1.6,
        skin=dict(base=(.80, .585, .45), like="human_m_3", blush=.6, hair=(.70, .67, .62), scalp=.30, stubble=(.45, .37, .31), crease=(.70, .50, .42), upper=(.60, .345, .29), lower=(.69, .42, .36), wet=(.68, .36, .32), mottle=.03),
        brows=dict(like="human_m_2", col=(.27, .185, .145), vary=.04, n=1150, thick=.9, up=-.22, soft=.65, long=.65), stubble=(3000, .11, .3), shadow=.05,
        lash=(.09, .06, .045), iris=((.20, .20, .13), (.54, .55, .38)), white=(.75, .70, .64), glint=-.06, bright=.515, warm=GOLD, own=dict(style=8, tint="a0958a")),
    # Of West African forebears, twenty or so, long as a heron, with a smile that arrives before he does.
    2: person(
        "Of African forebears, about 20",
        "male", KIND, {"head/head-oval": .6, "head/head-scale-vert-incr": .2, "cheek/{}-cheek-bones-incr": .85, "cheek/{}-cheek-volume-decr": .1, "chin/chin-prominent-incr": .45, "chin/chin-width-incr": .35, "chin/chin-bones-incr": .75,
                 "nose/nose-width1-decr": .4, "nose/nose-width2-decr": .2, "nose/nose-point-up": .25, "nose/nose-trans-forward": .2, "nose/nose-scale-vert-incr": .1,
                 "eyes/{}-eye-scale-incr": .35, "eyes/{}-eye-corner2-up": .35, "mouth/mouth-scale-horiz-incr": .55, "mouth/mouth-cupidsbow-incr": .45,
                 "asym/asym-brown-1-l": .3, "asym/asym-mouth-1-r": .35, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .25},
        {"mouth-corner-puller": .85, "eye-{}-slit": .10, "eyebrows-{}-up": .2},
        MEET + [((0, -19.4, -5.0), 2.6, (0, 0, -.5)), ((3.6, -2.8, .7), 1.7, (.06, .22, .28)), ((0, 1.6, 2.4), 1.6, (0, -.10, .10)), ((4.7, -7.0, -1.6), 2.0, (.05, 0, 0))],
        people={"african": 1.0}, age=.0, muscle=.55, weight=.36, drop=.1130, shut=.045, folds="young", deep=1.7, dusk=True,
        skin=dict(base=(.335, .205, .145), like="human_m_1", stubble=(.09, .065, .055), beard=.5, mottle=.04, upper=(.27, .14, .12), lower=(.40, .205, .175), wet=(.47, .235, .205)),
        brows=dict(like="human_m_1", n=1050, thick=1.15, up=-.1), stubble=(6000, .12, 1.2), shadow=.26,
        lash=(.04, .028, .024), iris=((.14, .075, .04), (.34, .18, .09)), white=(.76, .69, .62), glint=-.06, bright=.315, warm=WARM["dark"], leaf=dict(tip=(19.0, 1.5, -14.0)), own=dict(style=11, tint="1d1614")),
    # Of East Asian forebears and very old: spare, dry, clear-eyed, and quite aware of what you are up to.
    3: person(
        "Of East Asian forebears, past 80",
        "male", KIND, {"head/head-oval": .35, "head/head-diamond": .25, "head/head-age-incr": .4, "head/head-fat-decr": .5, "cheek/{}-cheek-bones-incr": 1.0, "cheek/{}-cheek-volume-decr": .55, "cheek/{}-cheek-inner-decr": .35, "chin/chin-prominent-incr": .55, "chin/chin-width-decr": .1, "chin/chin-bones-incr": .4, "chin/chin-height-incr": .1,
                 "nose/nose-trans-forward": .4, "nose/nose-scale-depth-incr": .3, "nose/nose-hump-incr": .3, "nose/nose-scale-vert-incr": .2, "nose/nose-point-width-incr": .15,
                 "eyes/{}-eye-epicanthus-in": .3, "eyes/{}-eye-eyefold-convex": .4, "eyes/{}-eye-eyefold-down": .3, "eyes/{}-eye-corner2-up": .2, "eyes/{}-eye-bag-incr": .4, "eyes/{}-eye-scale-incr": .4,
                 "mouth/mouth-upperlip-volume-decr": .35, "mouth/mouth-scale-horiz-incr": .35,
                 "asym/asym-brown-2-l": .8, "asym/asym-mouth-2-r": .75, "asym/asym-nose-1-l": .3, "asym/asym-eye-5-l": .35},
        {"mouth-corner-puller": .42, "eye-{}-slit": .15, "eyebrows-left-up": .3},
        MEET + [((3.6, -2.8, .7), 1.5, (.04, .12, .18)), ((4.6, -5.8, -.6), 1.7, (-.3, 0, -.2)), ((4.7, -7.4, -1.6), 1.9, (-.3, 0, 0))],
        people={"asian": 1.0}, age=.92, muscle=.48, weight=.22, drop=.1130, shut=.10, folds="old", deep=.72, spots=.5, hoary=True, slim=.96,
        skin=dict(base=(.80, .605, .45), like="human_m_2", blush=.55, hair=(.84, .82, .78), stubble=(.82, .80, .77), scalp=.12, beard=.5, crease=(.68, .49, .41), mottle=.05),
        brows=dict(like="human_m_3", col=(.66, .63, .58), n=620, long=1.15, thick=.85, soft=.2), wiry=True, stubble=(1500, .18, .3), shadow=.02,
        lash=(.17, .12, .10), iris=((.12, .075, .045), (.31, .19, .11)), white=(.78, .73, .66), glint=-.10, bright=.495, warm=WARM["tan"], leaf=dict(tip=(18.8, -.4, -14.2), sag=.4), own=dict(style=9, tint="aaa69e")),
    # Of South Asian forebears, about fifty: broader than most Elves, grey at the temples, patient and kind.
    4: person(
        "Of South Asian forebears, about 50",
        "male", KIND, {"head/head-oval": .2, "head/head-square": .2, "head/head-scale-horiz-decr": .0, "head/head-fat-decr": .0, "head/head-fat-incr": .15, "cheek/{}-cheek-bones-incr": .55, "cheek/{}-cheek-volume-incr": .3, "cheek/{}-cheek-volume-decr": .0, "chin/chin-prominent-incr": .4, "chin/chin-width-incr": .25, "chin/chin-bones-incr": .3,
                 "nose/nose-scale-vert-incr": .25, "nose/nose-hump-incr": .55, "nose/nose-volume-incr": .3, "nose/nose-point-down": .2, "nose/nose-scale-depth-incr": .3, "nose/nose-width3-incr": .1,
                 "eyes/{}-eye-scale-incr": .5, "eyes/{}-eye-corner2-down": .2, "eyes/{}-eye-bag-incr": .5, "eyes/{}-eye-eyefold-down": .3, "mouth/mouth-scale-horiz-incr": .4, "mouth/mouth-lowerlip-volume-incr": .2, "mouth/mouth-cupidsbow-incr": .3,
                 "asym/asym-brown-1-l": .35, "asym/asym-mouth-1-r": .3, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .3},
        {"mouth-corner-puller": .7, "eye-{}-slit": .10, "eyebrows-{}-inner-up": .2},
        MEET + [((3.6, -2.9, .7), 1.7, (.08, .2, .26)), ((3.2, 1.7, 1.6), 1.5, (0, -.10, .16))],
        [([(4.7, -.2), (5.3, -.9), (5.6, -1.8)], .025, .10)],
        people={"caucasian": .85, "african": .15}, age=.48, muscle=.6, weight=.56, drop=.1130, shut=.055, folds="middle", deep=1.35, moles=True,
        skin=dict(base=(.56, .37, .25), like="human_m_2", blush=.55, hair=(.16, .13, .12), scalp=.5, stubble=(.24, .20, .185), beard=.75, crease=(.66, .48, .41), upper=(.44, .235, .195), lower=(.52, .295, .25), wet=(.56, .29, .25), mottle=.045),
        brows=dict(like="human_m_2", col=(.085, .065, .058), vary=.06, n=1250, soft=.55, thick=1.2, long=.8), stubble=(6500, .14, .4), shadow=.24,
        lash=(.05, .035, .03), iris=((.13, .075, .04), (.33, .195, .10)), white=(.75, .68, .60), glint=-.08, bright=.405, warm=WARM["brown"], leaf=dict(tip=(18.4, .6, -14.2), high=5.7), own=dict(style=6, tint="37302d")),
    # From the far north, about thirty-five: copper hair, freckles, a nose that was broken once, and no patience at all.
    5: person(
        "From the far north, about 35",
        "male", KIND, {"head/head-oval": .1, "head/head-rectangular": .4, "head/head-scale-horiz-decr": .05, "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-decr": .3, "chin/chin-prominent-incr": .7, "chin/chin-width-incr": .35, "chin/chin-bones-incr": .7, "chin/chin-cleft-incr": .35, "chin/chin-height-incr": .1,
                 "nose/nose-hump-incr": .7, "nose/nose-width2-incr": .35, "nose/nose-volume-incr": .1, "nose/nose-scale-vert-incr": .1, "nose/nose-scale-depth-incr": .1,
                 "eyes/{}-eye-scale-incr": .2, "eyes/{}-eye-eyefold-down": .35, "eyebrows/eyebrows-trans-forward": .45, "eyebrows/eyebrows-trans-down": .35, "mouth/mouth-upperlip-volume-decr": .3, "mouth/mouth-scale-horiz-incr": .2, "mouth/mouth-angles-down": .2,
                 "asym/asym-brown-2-r": .5, "asym/asym-mouth-2-l": .35, "asym/asym-nose-1-r": .85, "asym/asym-nose-4-r": .5, "asym/asym-eye-5-r": .3},
        {"eye-{}-slit": .22, "eyebrows-{}-down": .4},
        MEET + [((3.2, 1.7, 1.6), 1.5, (0, -.14, .2)), ((4.6, -5.9, -.4), 1.7, (-.12, 0, -.15))],
        [([(2.15, 1.9), (2.6, 2.6), (2.95, 3.4)], .03, .06)],
        people={"caucasian": 1.0}, age=.22, muscle=.75, weight=.42, drop=.1130, shut=.055, folds="firm", deep=1.35,
        skin=dict(base=(.845, .64, .525), like="human_m_3", blush=.95, hair=(.55, .27, .13), scalp=.5, stubble=(.60, .34, .19), beard=.6, crease=(.70, .48, .41), upper=(.64, .38, .33), lower=(.70, .43, .38), mottle=.05),
        freckles=.42, brows=dict(like="human_m_2", col=(.42, .22, .115), vary=.07, n=1050, soft=.5, thick=1.05, up=-.15, long=.75), stubble=(6500, .15, .3), shadow=.10,
        lash=(.28, .15, .09), iris=((.14, .20, .24), (.42, .54, .60)), white=(.78, .72, .66), glint=-.07, bright=.515, warm=WARM["fair"], leaf=dict(tip=(18.4, 1.2, -14.6), sag=.7), own=dict(style=4, tint="8a4420")),
}
