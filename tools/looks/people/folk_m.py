"""Two brothers in Pebblewick whose heads the barber doesn't have (docs/art/looks/npcs): Chum and Tibb. They are on the
Human man's figure, so all it needs of a head is his. Both have the same bones: MakeHuman's average man, who is an equal
part of every people it knows, with next to nothing done to him. Tibb's are those bones at ten years old, so they are like
as brothers are. child.py then puts him on a figure of his own size. None is a likeness of anybody."""
import importlib.util
from pathlib import Path

from face_person import person

_of = importlib.util.spec_from_file_location("people_human", Path(__file__).with_name("human_m.py"))
_human = importlib.util.module_from_spec(_of)
_of.loader.exec_module(_human)
BODY = dict(_human.BODY, title="two brothers", figure="human_m")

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
}
