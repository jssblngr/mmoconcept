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
    return (c[:, 1] < 1.606) & (c[:, 2] > .045)


BODY = dict(
    title="the Elf woman",
    eyes=(.0125, 1.738, -.115),          # between the eyeballs, on the worked head
    neck=(.0, -.022, .047),              # middle of the collar (x, z) and how thick the neck is, on the figure
    over=.0,
    rest={"Chest": (0, 1.13018, .00280), "Head": (0, 1.60981, .00504)},
    cut=cut,
    mended=mended,
    scraps=1.53,
    tall=1.84,
    ear=(94, .160, .92, .9, 0),          # the painted ears' root, which the hair is cut round (hair_heads.py gives none)
    slide=.022,                          # they stand further back than a Human's
    leaf=dict(tip=(17.3, -1.7, -14.0), high=5.4, belly=.15, thin=1.35, cup=1.2),
)

PEOPLE = {
    # The woman of the painting, set upright: hard to put an age to, thirty at a glance; a level look, wind-reddened cheeks.
    1: person(
        "The woman of the painting",
        "female", KIND, {"cheek/{}-cheek-bones-incr": .85, "cheek/{}-cheek-inner-decr": .1, "chin/chin-prominent-incr": .3, "chin/chin-width-decr": .15, "chin/chin-bones-incr": .25,
                   "nose/nose-scale-vert-incr": .3, "nose/nose-width2-decr": .2, "nose/nose-point-width-decr": .1, "nose/nose-hump-incr": .1, "nose/nose-volume-decr": .1,
                   "eyes/{}-eye-scale-incr": .35, "eyes/{}-eye-corner2-up": .3, "eyes/{}-eye-eyefold-down": .15, "mouth/mouth-lowerlip-volume-incr": .3, "mouth/mouth-upperlip-volume-incr": .1, "mouth/mouth-cupidsbow-incr": .4,
                   "asym/asym-brown-1-l": .3, "asym/asym-mouth-1-r": .25, "asym/asym-nose-2-l": .25, "asym/asym-eye-3-l": .25},
        {"mouth-corner-puller": .12, "eye-{}-slit": .15},
        [((3.6, -2.9, .7), 1.5, (.05, .10, .2))],
        people={"caucasian": 1.0}, age=.12, muscle=.52, weight=.34, drop=.1110, shut=.045, folds="young", deep=1.4,
        skin=dict(base=(.86, .665, .56), like="human_m_3", blush=1.1, hair=(.72, .69, .64), scalp=.30, stubble=(.66, .60, .54), crease=(.74, .53, .46), upper=(.66, .37, .33), lower=(.74, .44, .39), wet=(.72, .38, .35), mottle=.075),
        freckles=.35, brows=dict(like="human_m_2", col=(.25, .18, .135), vary=.06, n=820, thick=.72, up=.02, soft=.45, long=.6), lashes=1.35,
        lash=(.10, .065, .05), iris=((.17, .17, .11), (.45, .44, .30)), white=(.79, .75, .69), glint=-.05, bright=.50, warm=WARM["fair"], own=dict(style=16, tint="a8a09a")),
}
