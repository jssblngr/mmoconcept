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
EYES = dict(iris=((.16, .12, .075), (.33, .255, .165)), white=(.75, .69, .62), warm=((16, 22), (21, 28), (19, 27)))

PEOPLE = {
    # A man you have met. Middling in everything, and he hasn't washed.
    1: person(
        "Anybody, about 33", "male", FAMILY,
        {"head/head-fat-incr": .25, "cheek/{}-cheek-volume-incr": .20, "chin/chin-prominent-decr": .15, "nose/nose-width2-incr": .1, "mouth/mouth-upperlip-volume-decr": .15, "eyes/{}-eye-bag-incr": .35, "neck/neck-double-incr": .15, "asym/asym-brown-1-l": .15, "asym/asym-mouth-1-r": .2},
        {"eye-{}-slit": .22, "mouth-corner-puller": .06}, people=EVERYBODY, age=.10, muscle=.42, weight=.60, drop=.1130, shut=.05, folds="firm", deep=.9,
        skin=dict(SKIN, blush=.60, stubble=(.185, .130, .098), beard=.90, mottle=.075), brows=dict(BROWS, n=1000, thick=.9, long=.85),
        stubble=(17000, .25, .8), patchy=1.0, grime=1.0, shadow=.14, fade=1, lid=.45, shine=.35, lash=(.10, .07, .055), glint=-.07, bright=.450,
        own=dict(tint=HAIR), **EYES),
    # His brother, about ten: the same bones, young.
    2: person(
        "His brother, about 10", "male", FAMILY,
        {"cheek/{}-cheek-volume-incr": .30, "eyes/{}-eye-scale-incr": .25, "asym/asym-brown-1-l": .15, "asym/asym-mouth-1-r": .1},
        {"mouth-corner-puller": .16}, people=EVERYBODY, child=1.0, age=.0, muscle=.45, weight=.5, drop=.0985, shut=.05, folds="young", deep=.35,
        skin=dict(SKIN, blush=.62, mottle=.035), brows=dict(BROWS, n=620, thick=.7, long=.6), lid=.25, shine=.45, slim=.86,
        lash=(.11, .075, .055), glint=-.05, bright=.480, own=dict(tint=HAIR), **EYES),
}
