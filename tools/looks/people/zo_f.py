"""The Ghorak Zo woman: what the figure needs, and five faces. How to write one of these: docs/art/looks/faces/README.md."""
from pathlib import Path

import numpy as np
from face_person import WARM, person

# Giants: strong brows and cheekbones, a broad jaw and a wide mouth, a strong straight nose, a long powerful neck.
KIND = {"head/head-square": .4, "head/head-scale-horiz-incr": .3,
        "chin/chin-width-incr": .75, "chin/chin-bones-incr": .55, "chin/chin-prominent-incr": .6, "chin/chin-height-incr": .2,
        "nose/nose-volume-incr": .35, "nose/nose-width2-incr": .2, "nose/nose-scale-depth-incr": .3,
        "eyebrows/eyebrows-trans-forward": .3, "forehead/forehead-temple-incr": .3,
        "neck/neck-scale-horiz-incr": .5, "neck/neck-scale-depth-incr": .4}

# The join of new neck to bare painted skin (face_join.py): just above the cloak behind, down to the hollow of the throat.
# It dips where her front plaits hung and at the nape: there was no skin painted under them.
JOIN = [(0, 1.800), (25, 1.801), (40, 1.797), (55, 1.791), (75, 1.799), (95, 1.821), (112, 1.840), (135, 1.850), (155, 1.838), (180, 1.827),
        (-25, 1.799), (-50, 1.784), (-75, 1.790), (-95, 1.806), (-115, 1.838), (-135, 1.850), (-155, 1.838)]
A, Y = np.array(sorted(JOIN)).T


def cut(c, tint, head):
    """All above the join, and her plaits down to their ends: whatever the hair session took off to make her bald. The cloth
    where they lay is made new by face_mend.py, sewn to the edges this leaves."""
    from face_glb import meshes
    from scipy.spatial import cKDTree
    _, p, t = meshes(Path(__file__).resolve().parents[3] / "game/art/painted/hair/zo_f_bald.glb")[0]
    plait = cKDTree(p[t].mean(1)).query(c)[0] > 1e-4
    # Under the ends of the long ones her tunic is painted, zigzag and all. It stays.
    plait &= ~((c[:, 1] < 1.30) & (c[:, 2] > .1) & (tint.max(1) > .36) & ((c[:, 1] < 1.205) | (c[:, 2] < .19)))
    # And what is left of those ends goes: all that stands off her belt and skirt there, or is as dark as hair.
    back_ = np.interp(c[:, 1], [1.20, 1.25, 1.28, 1.30, 1.32, 1.34, 1.40], [.190, .182, .172, .157, .140, .124, .108])
    plait |= (c[:, 0] > -.035) & (c[:, 0] < .080) & (c[:, 1] > 1.22) & (c[:, 1] < 1.41) & (c[:, 2] > .13) & ((c[:, 2] > back_) | (tint.max(1) < .385))
    # So does the linen they stained, down to the zigzag. It is not as red as the belt.
    skirt_ = np.interp(c[:, 1], [1.15, 1.20, 1.25, 1.28, 1.30, 1.32, 1.34], [.186, .180, .170, .158, .143, .126, .112])
    plait |= (c[:, 0] > -.045) & (c[:, 0] < .14) & (c[:, 1] > 1.155) & (c[:, 1] < 1.335) & (c[:, 2] > skirt_) & (tint.max(1) < np.where(((c[:, 0] > .10) & (c[:, 1] < 1.23)) | ((c[:, 0] < -.01) & (c[:, 1] > 1.27)), .77, .70)) & (tint[:, 0] < 1.5 * tint[:, 1])
    az = np.degrees(np.arctan2(c[:, 0], -.005 - c[:, 2]))
    # Ends of the front plait that still hang in the rip it leaves in the cloak (faces/zo_f_mend.glb covers that).
    rip = (az > -56) & (az < -39) & (c[:, 1] > 1.64) & (c[:, 1] < 1.70)
    plait |= rip & ((np.hypot(c[:, 0], c[:, 2] + .005) > .252) | (tint.max(1) < .28))
    # The same of the other one, hanging out below her brooch.
    plait |= (az > 38) & (az < 57) & (c[:, 1] > 1.65) & (c[:, 1] < 1.699) & (tint.max(1) < .28) & (np.hypot(c[:, 0], c[:, 2] + .005) < .253)
    line = np.interp(az, np.r_[-180, A], np.r_[Y[-1], Y])
    # Three corners of old skin in the plait's shadow, whose tips came through the new neck.
    plait |= (az > 78) & (az < 103) & (c[:, 1] > 1.808) & (c[:, 1] < 1.84) & (np.hypot(c[:, 0], c[:, 2] + .005) < .112)
    return plait | (c[:, 1] > line + .007) & (np.hypot(c[:, 0], c[:, 2] + .005) < .25)


BODY = dict(
    title="the Zo woman",
    eyes=(0, 1.996, -.100),              # between the eyeballs, on the worked head
    neck=(0, -.005, .075),               # middle of the neck (x, z) and how thick it is, on the figure
    over=0,
    crown=[(46, .066), (50, .050), (60, .038), (90, .035), (111, .046), (126, .058), (136, .070), (146, .087), (156, .100), (168, .109), (175, .113)],
    swell=.0005,                         # her cropped hair is thin and her crown bare: the skull may not swell into it
    rest={"Chest": (0, 1.28484, .00346), "Head": (0, 1.86396, .01673)},
    cut=cut, join=JOIN,
    scraps=1.90,
    tall=2.09,
)

# Red and yellow in the dark, middle and light parts, measured off her painted face and arms.
ZO = ((18, 26), (22, 30), (21, 30))

PEOPLE = {
    # The woman of the painting, set upright: about forty, level and sure of herself, half a smile.
    1: person(
        "The woman of the painting, about 40",
        "female", KIND, {"cheek/{}-cheek-bones-incr": .95, "cheek/{}-cheek-volume-incr": .1,
                 "nose/nose-point-width-incr": .35, "nose/nose-width3-incr": .2, "nose/nose-hump-incr": .15,
                 "eyes/{}-eye-scale-incr": .25, "eyes/{}-eye-corner2-up": .4, "eyes/{}-eye-bag-incr": .25, "mouth/mouth-scale-horiz-incr": .75, "mouth/mouth-cupidsbow-incr": .35, "mouth/mouth-lowerlip-volume-incr": .15,
                 "eyebrows/eyebrows-angle-up": .4, "asym/asym-brown-1-l": .3, "asym/asym-mouth-1-r": .35, "asym/asym-nose-2-l": .25, "asym/asym-eye-3-l": .25},
        {"mouth-corner-puller": .42, "eyebrows-{}-down": .25},
        [((3.6, -2.8, .7), 1.5, (.08, .15, .18)), ((5.0, -7.8, -1.8), 2.0, (.15, -.05, 0))],
        [([(4.7, -.2), (5.3, -.8), (5.6, -1.5)], .015, .09)],
        people={"caucasian": .5, "asian": .3, "african": .2}, age=.25, muscle=.8, weight=.5, drop=.1200, shut=.05, folds="firm", deep=1.2,
        skin=dict(base=(.77, .50, .335), jaw=(0.747, 0.477, 0.318), like="human_m_3", blush=.9, brow=(.76, .50, .345), hair=(.15, .11, .09), scalp=.06, stubble=(.17, .13, .11), crease=(.68, .48, .40), upper=(.68, .40, .325), lower=(.72, .43, .35), wet=(.70, .36, .30), mottle=.05),
        brows=dict(like="human_m_2", col=(.125, .088, .072), n=1050, thick=.95, up=-.05, soft=.38, long=.65), lashes=1.3,
        lash=(.06, .04, .035), iris=((.14, .09, .05), (0.36, 0.24, 0.13)), white=(0.77, 0.70, 0.62), glint=-.07, bright=.45, warm=ZO, own=dict(style=20, tint="45362a")),
    # Barely twenty, from the cold north: wind-red and freckled, arms like a smith, and laughing already.
    2: person(
        "Young northerner, about 20",
        "female", KIND, {"head/head-round": .35, "head/head-square": .3, "cheek/{}-cheek-volume-incr": .45, "cheek/{}-cheek-bones-incr": .45, "chin/chin-bones-incr": .4, "chin/chin-cleft-incr": .3,
                 "nose/nose-volume-incr": .45, "nose/nose-point-up": .45, "nose/nose-width2-incr": .3, "nose/nose-point-width-incr": .5, "nose/nose-scale-vert-decr": .25, "nose/nose-hump-incr": .2,
                 "eyes/{}-eye-scale-incr": .45, "eyes/{}-eye-corner2-up": .1, "mouth/mouth-scale-horiz-incr": .8, "mouth/mouth-dimples-in": .5, "mouth/mouth-cupidsbow-incr": .3,
                 "asym/asym-brown-2-l": .35, "asym/asym-mouth-2-r": .4, "asym/asym-nose-1-l": .3, "asym/asym-eye-5-l": .25},
        {"mouth-corner-puller": .85, "eyebrows-{}-up": .15, "eye-{}-slit": .08},
        [((3.6, -2.9, .7), 1.7, (.10, .20, .28)), ((5.0, -7.8, -1.8), 2.0, (.10, -.05, 0))],
        people={"caucasian": 1.0}, age=.0, muscle=.8, weight=.6, drop=.1180, shut=.05, folds="young", deep=1.4,
        skin=dict(base=(.86, .64, .52), jaw=(0.834, 0.611, 0.494), like="human_m_3", blush=1.15, brow=(.86, .645, .525), hair=(.52, .25, .12), scalp=.06, stubble=(.60, .36, .23), crease=(.74, .54, .47), upper=(.70, .39, .35), lower=(.77, .46, .41), wet=(.75, .41, .38), mottle=.055),
        freckles=.8, brows=dict(like="human_m_2", col=(.38, .20, .11), vary=.06, n=1000, thick=1.05, up=.05, soft=.45, long=.65), lashes=1.3,
        lash=(.26, .14, .08), iris=((.15, .20, .15), (0.43, 0.50, 0.38)), white=(0.80, 0.76, 0.70), glint=-.05, bright=.535, warm=WARM["fair"], own=dict(style=13, tint="8a4a24")),
    # Of African forebears, about forty-five: long cheekbones, a level brow, used to being listened to.
    3: person(
        "Of African forebears, about 45",
        "female", KIND, {"head/head-oval": .35, "head/head-square": .2, "cheek/{}-cheek-bones-incr": 1.0, "cheek/{}-cheek-volume-decr": .1, "chin/chin-width-incr": .55, "chin/chin-bones-incr": .5, "chin/chin-prominent-incr": .5,
                 "nose/nose-width1-decr": .2, "nose/nose-width3-incr": .3, "nose/nose-flaring-incr": .3, "nose/nose-trans-forward": .3, "nose/nose-hump-incr": .15, "nose/nose-volume-incr": .4,
                 "eyes/{}-eye-scale-incr": .4, "eyes/{}-eye-corner2-up": .4, "eyes/{}-eye-bag-incr": .3, "eyes/{}-eye-eyefold-down": .15, "mouth/mouth-scale-horiz-incr": .5, "mouth/mouth-cupidsbow-incr": .5,
                 "asym/asym-brown-1-r": .4, "asym/asym-mouth-1-l": .3, "asym/asym-nose-3-l": .25, "asym/asym-eye-2-r": .25},
        {"eyebrows-{}-down": .3, "eye-{}-slit": .12, "mouth-corner-puller": .1},
        [((3.7, -2.4, .6), 1.5, (.08, .14, .2)), ((0, 1.6, 2.4), 1.6, (0, -.08, .10))],
        [([(4.7, -.2), (5.3, -.8), (5.6, -1.6)], .018, .09), ([(.75, .9), (.62, 1.5), (.70, 2.2)], .04, .13)],
        people={"african": 1.0}, age=.3, muscle=.75, weight=.42, drop=.1205, shut=.045, folds="firm", deep=1.6, dusk=True, moles=True,
        skin=dict(base=(.40, .245, .163), jaw=(0.388, 0.234, 0.155), like="human_m_1", hair=(.09, .07, .06), scalp=.06, stubble=(.11, .08, .07), mottle=.055, upper=(.33, .17, .14), lower=(.45, .24, .20), wet=(.50, .26, .22)),
        brows=dict(like="human_m_1", n=950, thick=.8, up=.0, soft=.5), lashes=1.3,
        lash=(.045, .03, .025), iris=((.13, .065, .035), (0.33, 0.17, 0.09)), white=(0.74, 0.66, 0.58), glint=-.07, bright=.345, warm=WARM["dark"], own=dict(style=14, tint="2a211d")),
    # A grandmother from the islands, close on seventy: raised nine children and could still lift any of them.
    4: person(
        "Island grandmother, about 70",
        "female", KIND, {"head/head-round": .5, "head/head-square": .25, "head/head-age-incr": .3, "head/head-fat-incr": .2, "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-incr": .45, "chin/chin-width-incr": .6, "chin/chin-bones-incr": .3,
                 "nose/nose-width3-incr": .5, "nose/nose-flaring-incr": .4, "nose/nose-volume-incr": .55, "nose/nose-point-width-incr": .6, "nose/nose-scale-vert-decr": .2, "nose/nose-trans-forward": .25,
                 "eyes/{}-eye-scale-incr": .3, "eyes/{}-eye-bag-incr": .5, "eyes/{}-eye-eyefold-down": .3, "eyes/{}-eye-corner2-down": .1, "mouth/mouth-scale-horiz-incr": .75, "mouth/mouth-upperlip-volume-decr": .1, "neck/neck-double-incr": .3,
                 "asym/asym-brown-2-r": .35, "asym/asym-mouth-2-l": .3, "asym/asym-nose-1-r": .25, "asym/asym-eye-5-r": .3},
        {"mouth-corner-puller": .85, "eye-{}-slit": .20, "eyebrows-{}-inner-up": .15},
        [((3.7, -2.7, .6), 1.7, (.12, .22, .30)), ((5.0, -8.0, -1.8), 2.0, (.10, -.1, 0))],
        people={"asian": .45, "african": .35, "caucasian": .2}, age=.9, muscle=.6, weight=.75, drop=.1190, shut=.055, folds="old", deep=.75, spots=.45, hoary=True,
        skin=dict(base=(.60, .40, .275), jaw=(0.582, 0.382, 0.261), like="human_m_2", blush=.7, brow=(.60, .40, .28), hair=(.80, .78, .74), scalp=.06, stubble=(.82, .80, .77), crease=(.64, .47, .40), upper=(.45, .25, .21), lower=(.53, .31, .26), wet=(.56, .30, .26), mottle=.065),
        brows=dict(like="human_m_2", col=(.42, .38, .34), vary=.12, n=700, thick=.85, up=.05, soft=.3, long=.7), lashes=.8,
        lash=(.12, .08, .07), iris=((.12, .07, .04), (0.31, 0.19, 0.11)), white=(0.75, 0.68, 0.60), glint=-.12, bright=.425, warm=WARM["brown"], own=dict(style=15, tint="aca79e")),
    # East Asian, about thirty: a wrestler with a nose that has been set by an amateur, and an opinion about you.
    5: person(
        "East Asian wrestler, about 30",
        "female", KIND, {"head/head-diamond": .35, "head/head-square": .35, "cheek/{}-cheek-bones-incr": .9, "cheek/{}-cheek-trans-up": .2, "cheek/{}-cheek-volume-incr": .15, "chin/chin-bones-incr": .6, "chin/chin-width-incr": .65,
                 "nose/nose-width2-incr": .85, "nose/nose-hump-incr": .7, "nose/nose-volume-incr": .55, "nose/nose-trans-forward": .35, "nose/nose-point-width-incr": .4, "nose/nose-scale-vert-decr": .1,
                 "eyes/{}-eye-epicanthus-in": .35, "eyes/{}-eye-eyefold-convex": .45, "eyes/{}-eye-corner2-up": .35, "eyes/{}-eye-scale-incr": .25, "mouth/mouth-scale-horiz-incr": .75, "mouth/mouth-cupidsbow-incr": .1, "mouth/mouth-lowerlip-volume-decr": .3, "mouth/mouth-upperlip-volume-decr": .3,
                 "asym/asym-brown-1-l": .7, "asym/asym-mouth-1-r": .75, "asym/asym-nose-1-l": 1.0, "asym/asym-nose-4-r": .4, "asym/asym-eye-3-l": .25},
        {"mouth-corner-puller": .45, "eye-{}-slit": .18, "eyebrows-left-up": .4, "eyebrows-right-down": .2},
        [((4.6, -2.0, .3), 1.4, (.12, .08, .2)), ((5.0, -7.8, -1.8), 2.0, (.12, -.05, 0))],
        people={"asian": 1.0}, age=.08, muscle=.85, weight=.5, drop=.1190, shut=.07, folds="firm", deep=1.1,
        skin=dict(base=(.80, .59, .435), jaw=(0.776, 0.563, 0.413), like="human_m_2", blush=.8, brow=(.80, .59, .44), hair=(.08, .065, .06), scalp=.06, stubble=(.12, .10, .09), upper=(.78, .49, .41), lower=(.81, .53, .45), wet=(.75, .43, .37), mottle=.05),
        brows=dict(like="human_m_2", col=(.075, .055, .05), n=950, thick=.9, up=.0, soft=.5, long=.65), lashes=1.2,
        lash=(.055, .04, .035), iris=((.13, .075, .045), (0.32, 0.19, 0.11)), white=(0.78, 0.72, 0.65), glint=-.06, bright=.485, warm=WARM["tan"], own=dict(style=1, tint="1d1714")),
}
