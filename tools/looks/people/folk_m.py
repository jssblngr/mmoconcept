"""Three residents whose heads the barber doesn't have (docs/art/looks/npcs): two brothers in Pebblewick, Chum and Tibb,
and the monk at Mab's fire. They are on the Human man's figure, so all it needs of a head is his. The brothers have the same
bones: MakeHuman's average man, who is an equal part of every people it knows, with next to nothing done to him. Tibb's are
those bones at ten years old, so they are like as brothers are. child.py then puts him on a figure of his own size. None is
a likeness of anybody."""
import importlib.util
from pathlib import Path

from face_person import person

_of = importlib.util.spec_from_file_location("people_human", Path(__file__).with_name("human_m.py"))
_human = importlib.util.module_from_spec(_of)
_of.loader.exec_module(_human)
BODY = dict(_human.BODY, title="three residents", figure="human_m")

EVERYBODY = {"caucasian": 1 / 3, "asian": 1 / 3, "african": 1 / 3}
FAMILY = {"head/head-oval": .15, "nose/nose-point-up": .15, "chin/chin-prominent-incr": .15, "ears/{}-ear-wing-incr": .2}
SKIN = dict(base=(.715, .505, .385), like="human_m_3", hair=(.27, .185, .125), scalp=.5, jaw=(.68, .485, .375), crease=(.70, .50, .42))
BROWS = dict(like="human_m_2", low=[(1.0, 1.35), (2.1, 1.55), (3.1, 1.72), (4.2, 1.66), (5.0, 1.2)], high=[(1.0, 1.95), (2.1, 2.22), (3.2, 2.34), (4.3, 2.12), (5.4, 1.3)],
             col=(.27, .185, .13), vary=.06, soft=.5, tail=.75)
HAIR = "553f2d"
UNWASHED = "46331f"        # the same, dark with grease
EYES = dict(iris=((.16, .12, .075), (.33, .255, .165)), white=(.75, .69, .62), warm=((16, 22), (21, 28), (19, 27)))

PEOPLE = {
    # A man you have met, getting on for forty. Middling in everything, he sits all day, and he hasn't washed.
    1: person(
        "Anybody, about 38", "male", FAMILY,
        {"head/head-fat-incr": .55, "head/head-square": .15, "cheek/{}-cheek-volume-incr": .55, "cheek/{}-cheek-trans-down": .2, "chin/chin-width-incr": .35, "chin/chin-prominent-decr": .15,
         "nose/nose-width2-incr": .15, "nose/nose-volume-incr": .15, "mouth/mouth-upperlip-volume-decr": .3, "eyes/{}-eye-bag-incr": .7, "eyes/{}-eye-eyefold-down": .35, "eyes/{}-eye-corner2-down": .15,
         "neck/neck-double-incr": .7, "neck/neck-scale-horiz-incr": .35, "asym/asym-brown-1-l": .25, "asym/asym-mouth-1-r": .3},
        {"eye-{}-slit": .34, "mouth-corner-puller": .03}, people=EVERYBODY, age=.40, muscle=.45, weight=.88, drop=.1165, shut=.05, folds="middle", deep=1.0,
        skin=dict(SKIN, blush=.85, stubble=(.135, .096, .074), beard=1.05, mottle=.085), brows=dict(BROWS, n=1150, thick=1.0, long=.95),
        stubble=(30000, .28, .8), patchy=.55, grime=1.35, shadow=.40, fade=1, lid=.6, shine=.45, lash=(.10, .07, .055), glint=-.07, bright=.440,
        own=dict(tint=UNWASHED), **EYES),
    # His brother, about ten: the same bones, young.
    2: person(
        "His brother, about 10", "male", FAMILY,
        {"cheek/{}-cheek-volume-incr": .30, "eyes/{}-eye-scale-incr": .25, "asym/asym-brown-1-l": .15, "asym/asym-mouth-1-r": .1},
        {"mouth-corner-puller": .16}, people=EVERYBODY, child=1.0, age=.0, muscle=.45, weight=.5, drop=.0985, shut=.05, folds="young", deep=.35,
        skin=dict(SKIN, blush=.62, mottle=.035), brows=dict(BROWS, n=620, thick=.7, long=.6), lid=.25, shine=.45, slim=.86,
        lash=(.11, .075, .055), glint=-.05, bright=.480, own=dict(tint=HAIR), **EYES),
    # The shivering monk at Mab's fire. No kin of theirs, only on the same figure. From high valleys, about thirty, and
    # thin: a long face chapped by cold, eyes a little too wide, and a smile that gets there before the rest of him.
    3: person(
        "From the high valleys, about 30", "male", {},
        {"head/head-oval": .45, "head/head-scale-horiz-decr": .25, "head/head-fat-decr": .55, "forehead/forehead-scale-vert-incr": .2, "forehead/forehead-temple-decr": .35,
         "cheek/{}-cheek-bones-incr": .65, "cheek/{}-cheek-volume-decr": .75, "cheek/{}-cheek-inner-decr": .45, "chin/chin-width-decr": .35, "chin/chin-height-incr": .25, "chin/chin-prominent-incr": .3,
         "nose/nose-scale-vert-incr": .35, "nose/nose-width2-decr": .35, "nose/nose-hump-incr": .45, "nose/nose-point-down": .15, "nose/nose-trans-forward": .2,
         "eyes/{}-eye-scale-incr": .75, "eyes/{}-eye-height2-incr": .45, "eyes/{}-eye-bag-incr": .45, "mouth/mouth-scale-horiz-incr": .55, "mouth/mouth-upperlip-volume-decr": .35,
         "ears/{}-ear-wing-incr": .55, "ears/{}-ear-scale-incr": .2, "eyebrows/eyebrows-angle-up": .15, "asym/asym-brown-2-r": .35, "asym/asym-mouth-2-l": .4, "asym/asym-nose-1-r": .3},
        {"mouth-corner-puller": .62, "eyebrows-{}-inner-up": .45}, people={"caucasian": .60, "asian": .15, "african": .25}, age=.12, muscle=.40, weight=.12, drop=.1175, shut=.06, folds="middle", deep=.55,
        skin=dict(base=(.760, .555, .430), like="human_m_3", blush=1.35, hair=(.22, .13, .08), scalp=.8, stubble=(.24, .15, .10), beard=.6, mottle=.08, jaw=(.70, .52, .42), upper=(.55, .35, .34), lower=(.60, .39, .37), crease=(.66, .45, .38)),
        brows=dict(like="human_m_2", col=(.23, .135, .085), vary=.06, n=820, long=.7, soft=.35, tail=.7), stubble=(9000, .16, .5), shadow=.12, fade=1, freckles=.35,
        lid=.4, shine=.75, lash=(.12, .07, .05), iris=((.11, .075, .045), (.27, .18, .10)), white=(.76, .67, .61), glint=-.05, bright=.480, warm=((17, 21), (23, 26), (21, 25)), own=dict(tint="5a3420")),
}
