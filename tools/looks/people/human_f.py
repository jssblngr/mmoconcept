"""The Human woman: what the figure needs, and five faces. How to write one of these: docs/art/looks/faces/README.md.

Two things in human_f.npz are measured a little otherwise than face_skull.py and face_cut.py do it today, and running
those again would undo them. "even": the skull may not swell past the hair where hair covers it, or scalp shows through
cornrows and locs, because her painted skull is 14 mm wider on one side. "collar": measured from cloth alone, without
her bare shoulders, or the new neck keeps clear of them and leaves a dark slit. Both are with the builder's owner.
"""
import numpy as np

from face_person import WARM, person


STUBS = (((-.015, 1.480, .094), .030), ((.092, 1.476, .112), .042))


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
    # Her shoulders stay and the new neck rises out of them. A strip of the old one stays at each side, mostly hidden
    # inside it: it closes the notches in the new neck's lower edge.
    ahead = np.abs(x) < -(z + .026) * 1.2
    side = (np.abs(x) > .028) & (z > -.052) & (y < np.where(x > 0, 1.533, 1.522)) & (y > 1.470) & (out > .034)
    throat = (y > 1.448) & (out < np.where(ahead, .095, .046)) & skin
    return (y > 1.562) | tail | ((y > 1.50) & (out < .050) | throat) & ~side


BODY = dict(
    title="the Human woman",
    eyes=(.010, 1.6546, -.103),
    neck=(-.0025, -.0265, .0495),
    over=.001,                           # the painted face looks out from here; its skull and hair lean 9 mm to one side
    rest={"Chest": (0, 1.07641792, .00268702), "Head": (0, 1.53321183, .06618281)},
    cut=cut,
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
        "female", KIND, {"head/head-scale-horiz-decr": .1, "head/head-diamond": .15, "head/head-fat-decr": .25, "cheek/{}-cheek-bones-incr": .85, "cheek/{}-cheek-volume-decr": .35, "chin/chin-prominent-incr": .4, "chin/chin-bones-incr": .2,
                   "nose/nose-scale-vert-decr": .4, "nose/nose-width1-decr": .35, "nose/nose-width2-decr": .2, "nose/nose-trans-forward": .2, "nose/nose-point-up": .65, "nose/nose-trans-up": .25, "nose/nose-volume-incr": .15, "nose/nose-point-width-incr": .25,
                   "eyes/{}-eye-trans-out": .32, "eyes/{}-eye-scale-incr": .8, "eyebrows/eyebrows-angle-up": .5, "eyes/{}-eye-corner2-up": 1.5, "eyes/{}-eye-eyefold-down": .4, "eyes/{}-eye-eyefold-angle-up": 1.0,
                   "mouth/mouth-angles-up": .15, "mouth/mouth-cupidsbow-incr": .6, "mouth/mouth-trans-up": .15, "mouth/mouth-upperlip-volume-incr": .2, "mouth/mouth-lowerlip-volume-decr": .15,
                   "asym/asym-brown-1-l": .3, "asym/asym-mouth-1-r": .2, "asym/asym-nose-2-l": .2, "asym/asym-eye-3-l": .2},
        {"mouth-corner-puller": .22, "eye-{}-slit": .3, "eyebrows-{}-extern-up": .3},
        [((3.7, -2.7, .6), 1.6, (.05, .1, .15))],
        people={"african": .55, "caucasian": .45}, age=.05, muscle=.55, weight=.4, drop=.1005, shut=.06, folds="young", deep=1.1,
        skin=dict(base=(.60, .355, .232), like="human_m_1", brow=(.60, .355, .23), jaw=(.575, .335, .215), blush=.7, mottle=.04, deep=(.36, .205, .145), upper=(.42, .215, .17), lower=(.49, .25, .195), wet=(.58, .29, .24), scalp=.35),
        freckles=.2, brows=dict(like="human_m_2", col=(.13, .09, .07), n=1500, soft=.7, long=.6,
                                low=[(1.0, .84), (2, 1.12), (3.3, 1.70), (4.4, 1.98), (5.4, 1.80)], high=[(1.0, 1.72), (2, 2.02), (3.3, 2.46), (4.4, 2.52), (5.7, 2.05)]), lashes=1.6,
        lash=(.045, .03, .025), iris=((.12, .07, .04), (0.33, 0.20, 0.10)), white=(.66, .585, .51), glint=-.05, bright=.425, warm=((18.5, 24), (23.5, 30), (22.5, 29.5)), own=dict(style=14, tint="2a1d16")),
}
