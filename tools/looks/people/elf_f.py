"""The Elf woman: what the figure needs, and five faces. How to write one of these: docs/art/looks/faces/README.md."""
from face_person import WARM, person

# Tall narrow people: long fine-boned faces, high cheekbones, long necks, and ears that stand out sideways like a leaf.
KIND = {"ears/{}-ear-lobe-decr": .5, "head/head-oval": .5, "head/head-scale-horiz-decr": .2, "head/head-fat-decr": .3, "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-decr": .2,
        "chin/chin-height-incr": .15, "forehead/forehead-scale-vert-incr": .15, "neck/neck-scale-horiz-decr": .3, "neck/neck-scale-depth-decr": .3}


def cut(c, tint, head):
    """Skin and silver hair are greyer than the rust-red cloak, whose blue is a third of its red. The tail hangs outside it."""
    r, g, b = tint.T
    pale = b / r > .44
    near = (abs(c[:, 0] - .002) < .085) & (c[:, 2] < .06) & (c[:, 2] > -.125)
    inner = ((c[:, 0]) ** 2 + (c[:, 2] + .022) ** 2) ** .5 < .045
    tail = (c[:, 2] > .055) & (abs(c[:, 0] - .02) < .085) & (c[:, 1] > 1.355)
    return (c[:, 1] > 1.622) | (c[:, 1] > 1.525) & near & pale | (c[:, 1] > 1.56) & inner | tail & pale


def mended(c, tint):
    """Where the painted tail was one piece with the cloak, and the hair tools' cloth is worn instead."""
    return (c[:, 1] < 1.606) & (c[:, 2] > .030)


BODY = dict(
    title="the Elf woman",
    eyes=(.0125, 1.738, -.105),          # between the eyeballs, on the worked head
    neck=(.0, -.022, .047),              # middle of the collar (x, z) and how thick the neck is, on the figure
    over=.0,
    rest={"Chest": (0, 1.13018, .00280), "Head": (0, 1.60981, .00504)},
    cut=cut,
    mended=mended,
    fold=dict(turns=(62, 292), low=1.572, top=1.612, out=.030, wool=(1, (-.05, .09), (1.47, 1.53))),
    hem=False,                           # her throat goes on down by itself (HEM), and is seen all round
    scraps=1.53,
    tall=1.84,
    ear=(94, .160, .92, .9, 0),          # the painted ears' root, which the hair is cut round (hair_heads.py gives none)
    slide=.022,                          # they stand further back than a Human's
    leaf=dict(tip=(17.3, -.7, -14.0), high=5.8, belly=.15, thin=1.35, cup=1.2, sag=.5, hang=1.5, bow=.5),
)

# Their necks are long and the collar behind is low: the nape goes further down into it.
NAPE = [((0, -18.6, -13), 4.0, (0, -3.2, 0)), ((5.5, -18.6, -9.5), 3.0, (0, -2.4, 0))]

# The skin of the open throat goes on down inside the cloak, so that nobody sees where it ends and turns under.
HEM = [((0, -25.0, -2.5), 3.6, (0, -2.4, 0)), ((6.5, -24.5, -3.5), 3.6, (0, -2.0, 0))]

# Red and yellow (Lab a, b) in the dark, middle and light parts of the painted Elf woman's face: pinker than the Halflings.
ROSE = ((15, 20), (18, 23), (15, 20))

PEOPLE = {
    # The woman of the painting, set upright: thirty at a glance and then you wonder; a level look, wind-reddened cheeks.
    1: person(
        "The woman of the painting",
        "female", KIND, {"head/head-oval": .3, "head/head-scale-horiz-decr": .45, "cheek/{}-cheek-bones-incr": .9, "cheek/{}-cheek-inner-decr": .1, "cheek/{}-cheek-volume-decr": .1, "chin/chin-height-incr": .0, "chin/chin-height-decr": .35, "chin/chin-prominent-incr": .55, "chin/chin-width-decr": .8, "chin/chin-triangle": .25, "chin/chin-bones-incr": .0, "chin/chin-jaw-drop-decr": .2,
                   "nose/nose-scale-vert-incr": .0, "nose/nose-width2-decr": .3, "nose/nose-width3-decr": .35, "nose/nose-point-width-decr": .35, "nose/nose-hump-incr": .15, "nose/nose-volume-decr": .15, "nose/nose-point-up": .1, "nose/nose-scale-depth-decr": .15, "nose/nose-trans-up": .25,
                   "eyes/{}-eye-scale-incr": .4, "eyes/{}-eye-trans-out": .55, "eyes/{}-eye-corner2-up": .2, "eyes/{}-eye-eyefold-down": .45, "eyebrows/eyebrows-trans-down": .5, 
                   "mouth/mouth-lowerlip-volume-incr": .3, "mouth/mouth-upperlip-volume-incr": .2, "mouth/mouth-cupidsbow-incr": .5, "mouth/mouth-scale-horiz-decr": .0, "mouth/mouth-trans-up": .2,
                   "asym/asym-brown-1-l": .3, "asym/asym-mouth-1-r": .25, "asym/asym-nose-2-l": .25, "asym/asym-eye-3-l": .25},
        {"mouth-corner-puller": .20, "eye-{}-slit": .24},
        NAPE + HEM + [((3.6, -2.9, .7), 1.5, (.02, .10, .18)), ((4.6, -6.4, -1.5), 3.2, (-.22, 0, 0))],
        people={"caucasian": 1.0}, age=.12, muscle=.55, weight=.30, drop=.1030, shut=.045, folds="young", deep=1.5,
        skin=dict(base=(.86, .665, .575), jaw=(0.821, 0.635, 0.549), like="human_m_3", blush=.68, hair=(.72, .69, .64), scalp=.30, stubble=(.66, .60, .54), crease=(.74, .53, .46), upper=(.63, .345, .315), lower=(.73, .43, .39), wet=(.72, .38, .35), mottle=.035),
        freckles=.22, brows=dict(like="human_m_2", col=(.37, .24, .20), vary=.05, n=1000, thick=.95, up=-.30, soft=.6, long=.6), lashes=1.35,
        lash=(.09, .06, .05), iris=((.19, .205, .175), (.55, .58, .50)), white=(.74, .70, .65), glint=-.05, bright=.555, warm=ROSE, own=dict(style=15, tint="a0968c")),
    # Of East African forebears, about forty if she were Human: long, high-browed and glad to see you.
    2: person(
        "Of African forebears, about 40",
        "female", KIND, {"head/head-oval": .7, "head/head-scale-vert-incr": .15, "cheek/{}-cheek-bones-incr": 1.0, "cheek/{}-cheek-volume-incr": .1, "cheek/{}-cheek-volume-decr": .0, "chin/chin-prominent-incr": .4, "chin/chin-width-decr": .5, "chin/chin-bones-incr": .2,
                   "nose/nose-width1-decr": .5, "nose/nose-width2-decr": .4, "nose/nose-width3-decr": .3, "nose/nose-scale-vert-incr": .2, "nose/nose-trans-forward": .25, "nose/nose-point-up": .15, "nose/nose-flaring-decr": .2,
                   "eyes/{}-eye-scale-incr": .8, "eyes/{}-eye-corner2-up": .5, "mouth/mouth-cupidsbow-incr": .5, "mouth/mouth-scale-horiz-incr": .4, "mouth/mouth-lowerlip-volume-decr": .25, "mouth/mouth-upperlip-volume-decr": .35,
                   "asym/asym-brown-1-r": .35, "asym/asym-mouth-1-l": .3, "asym/asym-nose-3-l": .25, "asym/asym-eye-2-r": .25},
        {"mouth-corner-puller": .6, "eye-{}-slit": .10},
        NAPE + HEM + [((3.6, -2.8, .7), 1.6, (.06, .2, .26)), ((0, 1.6, 2.4), 1.6, (0, -.08, .10)), ((4.6, -6.8, -1.5), 2.0, (-.35, 0, 0))],
        [([(4.7, -.2), (5.3, -.8), (5.7, -1.6)], .018, .09)],
        people={"african": .85, "caucasian": .15}, age=.14, muscle=.5, weight=.36, drop=.1110, shut=.045, folds="firm", deep=1.0, dusk=True, moles=True,
        skin=dict(base=(.40, .245, .165), jaw=(0.382, 0.234, 0.158), like="human_m_1", mottle=.045, upper=(.33, .165, .14), lower=(.45, .235, .195), wet=(.50, .25, .215)),
        brows=dict(like="human_m_1", n=820, thick=.5, up=.22, soft=.55), lashes=1.5,
        lash=(.045, .03, .025), iris=((.15, .08, .04), (.38, .21, .10)), white=(.76, .69, .62), glint=-.05, bright=.345, warm=WARM["dark"], leaf=dict(tip=(17.4, -.2, -13.8)), own=dict(style=10, tint="241a17")),
    # Of East Asian forebears, about thirty: a cool, amused eye, and one corner of the mouth that gives her away.
    3: person(
        "Of East Asian forebears, about 30",
        "female", KIND, {"head/head-oval": .75, "head/head-scale-vert-incr": .05, "cheek/{}-cheek-bones-incr": .65, "cheek/{}-cheek-volume-incr": .0, "cheek/{}-cheek-volume-decr": .0, "chin/chin-prominent-incr": .4, "chin/chin-width-decr": .4, "chin/chin-triangle": .25,
                   "nose/nose-trans-forward": .4, "nose/nose-scale-depth-incr": .25, "nose/nose-width2-decr": .25, "nose/nose-width3-decr": .15, "nose/nose-point-width-decr": .15,
                   "eyes/{}-eye-epicanthus-in": .12, "eyes/{}-eye-eyefold-convex": .25, "eyes/{}-eye-corner2-up": .4, "eyes/{}-eye-scale-incr": .8, "head/head-scale-horiz-decr": .4, "mouth/mouth-cupidsbow-incr": .5, "mouth/mouth-scale-horiz-incr": .2, "mouth/mouth-lowerlip-volume-incr": .05, "mouth/mouth-upperlip-volume-decr": .25,
                   "asym/asym-brown-2-l": .5, "asym/asym-mouth-2-r": .35, "asym/asym-nose-1-l": .25, "asym/asym-eye-5-l": .3},
        {"mouth-corner-puller": .4, "eye-{}-slit": .08, "eyebrows-left-up": .25},
        NAPE + HEM + [((0, -24.5, -3.0), 5.0, (0, -1.6, 0)), ((3.6, -2.8, .7), 1.6, (.04, .1, .16)), ((4.8, -6.8, -1.6), 2.0, (-.40, 0, 0))],
        people={"asian": 1.0}, age=.05, muscle=.5, weight=.40, drop=.1080, shut=.085, folds="young", deep=1.1,
        skin=dict(base=(.86, .685, .545), jaw=(0.821, 0.654, 0.520), like="human_m_2", blush=.75, mottle=.03, hair=(.09, .075, .07), scalp=.4, stubble=(.25, .20, .18), upper=(.64, .345, .31), lower=(.74, .44, .39), wet=(.72, .37, .34)),
        brows=dict(like="human_m_2", col=(.13, .095, .08), n=760, thick=.7, up=-.05, soft=.45, long=.55), lashes=1.4,
        lash=(.055, .04, .035), iris=((.13, .075, .045), (.34, .20, .11)), white=(.79, .75, .69), glint=-.06, bright=.585, warm=((15, 21), (17, 25), (13, 22)), leaf=dict(tip=(17.0, -.6, -14.4), sag=.7), own=dict(style=7, tint="1d1a1a")),
    # Older than the harbour wall. Spare and lined, from hot stony country, with eyes as clear as a child's.
    4: person(
        "From stony country, past 80",
        "female", KIND, {"head/head-oval": .45, "head/head-age-incr": .1, "head/head-fat-decr": .35, "eyebrows/eyebrows-trans-backward": .5, "eyebrows/eyebrows-trans-up": .3, "cheek/{}-cheek-bones-incr": 1.0, "cheek/{}-cheek-volume-decr": .3, "cheek/{}-cheek-inner-decr": .2, "chin/chin-prominent-incr": .45, "chin/chin-width-decr": .8, "chin/chin-triangle": .3, "chin/chin-height-decr": .25,
                   "nose/nose-scale-vert-decr": .15, "nose/nose-hump-incr": .25, "nose/nose-width2-decr": .3, "nose/nose-width3-decr": .4, "nose/nose-volume-decr": .3, "nose/nose-point-width-decr": .65, "nose/nose-scale-depth-decr": .1,
                   "eyes/{}-eye-scale-incr": .8, "eyes/{}-eye-trans-out": .2, "eyes/{}-eye-eyefold-down": .15, "eyes/{}-eye-bag-incr": .2, "mouth/mouth-upperlip-volume-incr": .1, "mouth/mouth-lowerlip-volume-incr": .2, "mouth/mouth-cupidsbow-incr": .3, "mouth/mouth-scale-horiz-incr": .1,
                   "asym/asym-brown-1-l": .35, "asym/asym-mouth-1-r": .35, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .3},
        {"mouth-corner-puller": .62, "eye-{}-slit": .05},
        NAPE + HEM + [((3.6, -2.8, .7), 1.5, (.04, .14, .2)), ((4.6, -5.8, -.6), 1.7, (-.3, 0, -.2)), ((4.7, -7.4, -1.6), 1.9, (-.35, 0, 0))],
        people={"caucasian": 1.0}, age=.78, muscle=.42, weight=.36, drop=.1070, shut=.055, folds="old", deep=.32, spots=.45, hoary=True, slim=.94,
        skin=dict(base=(.735, .52, .385), jaw=(0.702, 0.497, 0.368), like="human_m_3", blush=.85, hair=(.86, .84, .80), scalp=.12, stubble=(.84, .82, .78), crease=(.66, .47, .39), upper=(.56, .33, .28), lower=(.64, .39, .33), wet=(.66, .35, .31), mottle=.04),
        brows=dict(like="human_m_2", col=(.46, .42, .38), vary=.10, n=560, thick=.42, up=.08, soft=.3, long=.7), lashes=1.35,
        lash=(.18, .13, .11), iris=((.24, .20, .10), (.60, .50, .26)), white=(.80, .76, .69), glint=-.09, bright=.47, warm=WARM["tan"], leaf=dict(tip=(17.4, -1.9, -13.8), sag=.4), own=dict(style=12, tint="a5a099")),
    # Of South Asian forebears, twenty-five or so: the roundest cheeks an Elf ever had, and all of it laughing.
    5: person(
        "Of South Asian forebears, about 25",
        "female", KIND, {"head/head-oval": .35, "head/head-round": .3, "head/head-fat-decr": .0, "head/head-fat-incr": .15, "cheek/{}-cheek-bones-incr": .55, "cheek/{}-cheek-volume-incr": .5, "cheek/{}-cheek-volume-decr": .0, "chin/chin-prominent-incr": .4, "chin/chin-width-decr": .1, "chin/chin-cleft-incr": .2,
                   "nose/nose-scale-vert-incr": .1, "nose/nose-hump-incr": .25, "nose/nose-width2-decr": .1, "nose/nose-point-width-incr": .15, "nose/nose-scale-depth-incr": .2,
                   "eyes/{}-eye-scale-incr": .85, "eyes/{}-eye-corner2-up": .3, "mouth/mouth-lowerlip-volume-incr": .25, "mouth/mouth-cupidsbow-incr": .5, "mouth/mouth-scale-horiz-incr": .45, "mouth/mouth-dimples-in": .7,
                   "asym/asym-brown-2-r": .35, "asym/asym-mouth-2-l": .3, "asym/asym-nose-1-r": .25, "asym/asym-eye-5-r": .25},
        {"mouth-corner-puller": .95, "eye-{}-slit": .08, "eyebrows-{}-up": .15},
        NAPE + HEM + [((0, -24.0, -3.0), 5.0, (0, -1.0, 0)), ((0, -21.6, -4.2), 2.4, (0, 0, -.55)), ((3.6, -21.4, -4.4), 2.4, (0, 0, -.35)), ((3.6, -2.8, .7), 1.7, (.08, .22, .28))],
        people={"caucasian": .8, "asian": .1, "african": .1}, age=.03, muscle=.46, weight=.56, drop=.1090, shut=.05, folds="young", deep=1.3, moles=True,
        skin=dict(base=(.595, .39, .265), jaw=(0.568, 0.372, 0.253), like="human_m_2", blush=.65, mottle=.04, upper=(.48, .245, .205), lower=(.58, .315, .27), wet=(.62, .31, .27), hair=(.08, .06, .055)),
        brows=dict(like="human_m_2", col=(.07, .05, .045), n=1150, thick=.85, up=.05, soft=.6, long=.6), lashes=1.6,
        lash=(.045, .03, .028), iris=((.13, .075, .04), (.33, .195, .095)), white=(.80, .74, .67), glint=-.05, bright=.42, warm=WARM["brown"], leaf=dict(tip=(16.8, -.4, -13.8), high=6.0), own=dict(style=13, tint="2a1a14")),
}
