"""The Ghorak Zo woman: what the figure needs, and five faces. How to write one of these: docs/art/looks/faces/README.md."""
from pathlib import Path

import numpy as np
from face_person import WARM, person

# Giants, and women: broad across the cheekbones, then rounding in to the chin. Large eyes with the outer corner lifted, a
# smooth brow, full lips with a bow. Their strength is in the neck, the cheekbones and the width, not in a square jaw.
KIND = {"head/head-square": .25, "head/head-scale-horiz-incr": .2,
        "chin/chin-width-incr": .4, "chin/chin-prominent-incr": .5, "chin/chin-height-incr": .1,
        "nose/nose-volume-incr": .1, "nose/nose-scale-depth-incr": .2,
        "eyebrows/eyebrows-trans-backward": .2, "forehead/forehead-temple-incr": .3,
        "eyes/{}-eye-scale-incr": 1.2, "eyes/{}-eye-corner2-up": .9, "eyes/{}-eye-trans-out": .3,
        "mouth/mouth-cupidsbow-incr": .7, "mouth/mouth-upperlip-volume-incr": .35, "mouth/mouth-lowerlip-volume-incr": .3,
        "neck/neck-scale-horiz-incr": .4, "neck/neck-scale-depth-incr": .3}
# Brows that sweep: strong at the inner end, highest past the middle, drawn out to a point.
SWEEP = dict(low=[(1.1, 1.15), (2.1, 1.40), (3.2, 1.72), (4.3, 1.92), (5.1, 1.80), (5.9, 1.45)], high=[(1.1, 1.85), (2.1, 2.18), (3.2, 2.48), (4.4, 2.52), (5.2, 2.12), (6.0, 1.52)])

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
        "female", KIND, {"head/head-square": .35, "cheek/{}-cheek-bones-incr": .95, "chin/chin-width-incr": .5, "chin/chin-bones-incr": .15,
                 "nose/nose-point-width-incr": .2, "nose/nose-hump-incr": .15, "nose/nose-width1-decr": .2,
                 "eyes/{}-eye-corner2-up": 1.1, "mouth/mouth-scale-horiz-incr": .55, "mouth/mouth-trans-up": .1,
                 "asym/asym-brown-1-l": .2, "asym/asym-mouth-1-r": .25, "asym/asym-nose-2-l": .2, "asym/asym-eye-3-l": .15},
        {"mouth-corner-puller": .42, "eye-{}-slit": .18},
        [((3.7, -2.7, .7), 1.6, (.10, .14, .18)), ((4.6, -9.4, -.3), 1.9, (-.12, .08, 0))],
        [([(4.7, -.2), (5.3, -.8), (5.6, -1.5)], .015, .09)],
        people={"caucasian": .5, "asian": .3, "african": .2}, age=.15, muscle=.5, weight=.55, drop=.1185, shut=.05, folds="firm", deep=.85,
        skin=dict(base=(.77, .50, .335), jaw=(.765, .492, .328), like="human_m_3", flush=(.80, .42, .30), blush=1.05, brow=(.76, .50, .345), hair=(.15, .11, .09), scalp=.06, stubble=(.17, .13, .11), crease=(.68, .48, .40), upper=(.66, .335, .285), lower=(.76, .42, .36), wet=(.74, .36, .32), mottle=.05),
        brows=dict(like="human_m_2", col=(.11, .078, .064), n=1250, soft=.6, long=.55, **SWEEP), lashes=1.5,
        lash=(.045, .03, .025), iris=((.14, .09, .05), (0.36, 0.24, 0.13)), white=(0.77, 0.70, 0.62), glint=-.07, bright=.45, warm=ZO, own=dict(style=20, tint="45362a"), shine=.6, lid=.8),
    # Barely twenty, from the cold north: wind-red and freckled, arms like a smith, and laughing already.
    2: person(
        "Young northerner, about 20",
        "female", KIND, {"head/head-round": .25, "cheek/{}-cheek-volume-incr": .3, "cheek/{}-cheek-bones-incr": .6, "chin/chin-cleft-incr": .15, "chin/chin-width-incr": .3,
                 "nose/nose-volume-incr": .1, "nose/nose-point-up": .7, "nose/nose-point-width-incr": .2, "nose/nose-scale-vert-decr": .3, "nose/nose-width1-decr": .2,
                 "eyes/{}-eye-scale-incr": 1.35, "eyes/{}-eye-corner2-up": .6, "mouth/mouth-scale-horiz-incr": .65, "mouth/mouth-dimples-in": .5,
                 "asym/asym-brown-2-l": .3, "asym/asym-mouth-2-r": .35, "asym/asym-nose-1-l": .25, "asym/asym-eye-5-l": .2},
        {"mouth-corner-puller": .85, "eyebrows-{}-up": .2, "eye-{}-slit": .1},
        [((3.6, -2.9, .7), 1.7, (.10, .20, .28)), ((4.6, -9.4, -.3), 1.9, (-.12, .08, 0))],
        people={"caucasian": 1.0}, age=.0, muscle=.5, weight=.62, drop=.1160, shut=.05, folds="young", deep=1.2,
        skin=dict(base=(.86, .64, .52), jaw=(.855, .63, .51), like="human_m_3", flush=(.85, .49, .40), blush=1.15, brow=(.86, .645, .525), hair=(.52, .25, .12), scalp=.06, stubble=(.60, .36, .23), crease=(.74, .54, .47), upper=(.72, .375, .345), lower=(.80, .45, .41), wet=(.78, .40, .38), mottle=.055),
        freckles=.7, brows=dict(like="human_m_2", col=(.42, .19, .145), vary=.06, n=1000, soft=.45, long=.55, **SWEEP), lashes=1.5,
        lash=(.18, .10, .06), iris=((.15, .20, .15), (0.43, 0.50, 0.38)), white=(0.80, 0.76, 0.70), glint=-.05, bright=.535, warm=WARM["fair"], own=dict(style=13, tint="8a4a24"), shine=.5, lid=.5),
    # Of African forebears, about forty-five: long cheekbones, a level brow, used to being listened to.
    3: person(
        "Of African forebears, about 45",
        "female", KIND, {"head/head-oval": .3, "cheek/{}-cheek-bones-incr": 1.1, "cheek/{}-cheek-volume-incr": .05, "chin/chin-width-incr": .2, "chin/chin-prominent-incr": .35,
                 "nose/nose-width3-incr": .15, "nose/nose-flaring-incr": .15, "nose/nose-width1-decr": .4, "nose/nose-width2-decr": .3, "nose/nose-scale-vert-decr": .15,
                 "eyes/{}-eye-scale-incr": 1.5, "eyes/{}-eye-corner2-up": 1.1, "mouth/mouth-scale-horiz-incr": .3, "mouth/mouth-cupidsbow-incr": .8,
                 "asym/asym-brown-1-r": .25, "asym/asym-mouth-1-l": .25, "asym/asym-nose-3-l": .2, "asym/asym-eye-2-r": .2},
        {"eye-{}-slit": .18, "mouth-corner-puller": .2, "eyebrows-{}-up": .2},
        [((3.7, -2.4, .6), 1.5, (.10, .16, .2)), ((0, 1.6, 2.4), 1.6, (0, -.05, .04)), ((4.6, -9.4, -.3), 1.9, (-.14, .08, 0))],
        [([(4.7, -.2), (5.3, -.8), (5.6, -1.6)], .018, .09)],
        people={"african": 1.0}, age=.2, muscle=.48, weight=.48, drop=.1180, shut=.045, folds="firm", deep=1.0, dusk=True, moles=True,
        skin=dict(base=(.40, .245, .163), jaw=(.397, .242, .160), like="human_m_1", flush=(.50, .235, .165), blush=.95, hair=(.09, .07, .06), scalp=.06, stubble=(.11, .08, .07), mottle=.05, upper=(.385, .16, .145), lower=(.49, .235, .205), wet=(.53, .25, .225)),
        brows=dict(like="human_m_1", n=1150, soft=.6, long=.5, **SWEEP), lashes=1.5,
        lash=(.03, .02, .016), iris=((.13, .065, .035), (0.33, 0.17, 0.09)), white=(0.74, 0.66, 0.58), glint=-.07, bright=.345, warm=WARM["dark"], own=dict(style=14, tint="2a211d"), shine=.9, lid=.9),
    # A grandmother from the islands, close on seventy: raised nine children and could still lift any of them.
    4: person(
        "Island grandmother, about 70",
        "female", KIND, {"head/head-round": .45, "head/head-square": .1, "head/head-fat-incr": .3, "cheek/{}-cheek-bones-incr": .9, "cheek/{}-cheek-volume-incr": .4, "chin/chin-width-incr": .05, "chin/chin-prominent-incr": .3,
                 "nose/nose-width1-decr": .45, "nose/nose-width2-decr": .35, "nose/nose-volume-incr": 0, "nose/nose-scale-depth-incr": .1, "nose/nose-scale-vert-decr": .35, "nose/nose-point-up": .45,
                 "eyes/{}-eye-scale-incr": 1.65, "eyes/{}-eye-corner2-up": .85, "eyes/{}-eye-eyefold-down": .1, "mouth/mouth-scale-horiz-incr": .4, "mouth/mouth-upperlip-volume-incr": .5, "neck/neck-double-incr": .7, "head/head-age-incr": .1,
                 "asym/asym-brown-2-r": .3, "asym/asym-mouth-2-l": .3, "asym/asym-nose-1-r": .2, "asym/asym-eye-5-r": .2},
        {"mouth-corner-puller": .85, "eye-{}-slit": .15, "eyebrows-{}-up": .3},
        [((3.7, -2.7, .6), 1.7, (.12, .24, .34)), ((4.6, -9.4, -.3), 1.9, (-.12, .06, .05))],
        # Laughing has drawn these: about the eyes, down the cheeks and beside the mouth.
        [([(4.65, -.22), (5.4, .28), (6.15, .80)], .026, .075), ([(4.7, -.35), (5.5, -.18), (6.4, .02)], .030, .08), ([(4.65, -.5), (5.4, -.9), (6.0, -1.5)], .026, .08),
         ([(1.9, -1.2), (2.9, -1.8), (4.0, -1.65)], .035, .17), ([(4.0, -3.2), (4.6, -4.8), (4.6, -6.5)], .022, .22), ([(2.7, -7.6), (3.05, -8.7), (3.0, -9.7)], .028, .17)],
        people={"asian": .45, "african": .35, "caucasian": .2}, age=.62, muscle=.4, weight=.8, drop=.1165, shut=.055, folds="middle", deep=.95, spots=.4, hoary=True,
        skin=dict(base=(.62, .41, .28), jaw=(.615, .405, .275), like="human_m_2", flush=(.70, .355, .265), blush=1.0, brow=(.62, .41, .285), hair=(.80, .78, .74), scalp=.06, stubble=(.82, .80, .77), crease=(.64, .47, .40), upper=(.57, .235, .215), lower=(.70, .32, .29), wet=(.68, .29, .27), mottle=.06),
        brows=dict(like="human_m_2", col=(.30, .26, .23), vary=.12, n=900, soft=.45, long=.55, **SWEEP), lashes=1.4,
        lash=(.045, .03, .026), iris=((.12, .07, .04), (0.31, 0.19, 0.11)), white=(0.77, 0.70, 0.62), glint=-.10, bright=.435, warm=WARM["brown"], own=dict(style=13, tint="aca79e"), shine=.5, lid=.8),
    # East Asian, about thirty: a wrestler with a nose that was set by an amateur, and an opinion about you.
    5: person(
        "East Asian wrestler, about 30",
        "female", KIND, {"head/head-diamond": .3, "cheek/{}-cheek-bones-incr": 1.0, "cheek/{}-cheek-trans-up": .2, "cheek/{}-cheek-volume-incr": .1, "chin/chin-width-incr": .4,
                 "nose/nose-width2-incr": .2, "nose/nose-hump-incr": .65, "nose/nose-volume-incr": .2, "nose/nose-width1-decr": .1, "nose/nose-scale-vert-decr": .15,
                 "eyes/{}-eye-epicanthus-in": .35, "eyes/{}-eye-eyefold-convex": .35, "eyes/{}-eye-corner2-up": 1.1, "eyes/{}-eye-scale-incr": 1.3, "mouth/mouth-scale-horiz-incr": .5,
                 "asym/asym-brown-1-l": .5, "asym/asym-mouth-1-r": .6, "asym/asym-nose-1-l": .8, "asym/asym-nose-4-r": .3, "asym/asym-eye-3-l": .2},
        {"mouth-corner-puller": .45, "eye-{}-slit": .22, "eyebrows-left-up": .4},
        [((4.4, -2.2, .3), 1.5, (.12, .12, .22)), ((4.6, -9.4, -.3), 1.9, (-.12, .08, 0))],
        people={"asian": 1.0}, age=.04, muscle=.52, weight=.58, drop=.1165, shut=.06, folds="young", deep=1.1,
        skin=dict(base=(.80, .59, .435), jaw=(.795, .582, .428), like="human_m_2", flush=(.82, .475, .355), blush=1.0, brow=(.80, .59, .44), hair=(.08, .065, .06), scalp=.06, stubble=(.12, .10, .09), upper=(.70, .375, .325), lower=(.80, .465, .405), wet=(.76, .39, .35), mottle=.05),
        brows=dict(like="human_m_2", col=(.075, .055, .05), n=1050, soft=.5, long=.55, **SWEEP), lashes=1.5,
        lash=(.03, .022, .02), iris=((.13, .075, .045), (0.32, 0.19, 0.11)), white=(0.78, 0.72, 0.65), glint=-.06, bright=.485, warm=WARM["tan"], own=dict(style=7, tint="1d1714"), shine=.6, lid=.8),
    # From the southern mountains, about thirty-five: black brows, a hawk's nose, and thunder kept on a short rope.
    6: person(
        "From the southern mountains, about 35",
        "female", KIND, {"mouth/mouth-lowerlip-volume-incr": 0.2, "head/head-square": 0.1, "head/head-diamond": .25, "head/head-fat-decr": .2, "cheek/{}-cheek-bones-incr": 1.05, "cheek/{}-cheek-volume-decr": .2, "cheek/{}-cheek-inner-decr": .15, "chin/chin-width-incr": 0.05, "chin/chin-prominent-incr": 0.45, "chin/chin-bones-incr": 0.05,
                 "nose/nose-hump-incr": .8, "nose/nose-scale-vert-incr": .2, "nose/nose-scale-depth-incr": .45, "nose/nose-point-down": .2, "nose/nose-width1-decr": .15, "nose/nose-volume-incr": .25, "nose/nose-flaring-incr": .2,
                 "eyes/{}-eye-scale-incr": 1.4, "eyes/{}-eye-corner2-up": .9, "eyes/{}-eye-eyefold-down": .25, "eyebrows/eyebrows-trans-down": .3, "eyebrows/eyebrows-trans-backward": .0, "eyebrows/eyebrows-trans-forward": .15, "mouth/mouth-scale-horiz-incr": .15, "mouth/mouth-angles-down": .15,
                 "asym/asym-brown-2-l": .35, "asym/asym-mouth-2-r": .25, "asym/asym-nose-1-l": .25, "asym/asym-eye-5-l": .2},
        {"eyebrows-{}-down": .4, "mouth-corner-puller": .08, "eye-{}-slit": .15},
        [((3.7, -2.5, .7), 1.5, (.06, .08, .12)), ((4.6, -9.4, -.3), 1.9, (-.10, .08, 0))],
        [([(.68, .7), (.58, 1.4), (.68, 2.1)], .03, .11), ([(3.3, -3.0), (3.9, -4.0), (4.2, -5.2)], .045, .07)],
        people={"caucasian": 1.0}, age=.12, muscle=0.42, weight=.46, drop=.1190, shut=.05, folds="firm", deep=1.05, moles=True,
        skin=dict(base=(.685, .475, .335), jaw=(.68, .468, .33), like="human_m_2", flush=(.74, .40, .295), blush=.8, brow=(.685, .475, .34), hair=(.06, .048, .044), scalp=.06, stubble=(.10, .08, .07), crease=(.66, .47, .40), upper=(.56, .275, .24), lower=(.66, .35, .305), wet=(.68, .33, .30), mottle=.05),
        brows=dict(like="human_m_2", col=(.05, .036, .032), n=1700, soft=.65, long=.65, low=[(.9, .85), (2.0, 1.15), (3.2, 1.55), (4.3, 1.80), (5.2, 1.65), (6.0, 1.3)], high=[(.9, 1.75), (2.0, 2.12), (3.2, 2.52), (4.4, 2.58), (5.3, 2.12), (6.1, 1.4)]), lashes=1.5,
        lash=(.03, .022, .018), iris=((.15, .09, .04), (.40, .26, .11)), white=(.77, .71, .64), glint=-.07, bright=.445, warm=WARM["brown"], own=dict(style=41, tint="191413"), shine=.6, lid=.9),
    # From the cold north, near seventy: all bone and weather. She built the house, and then the harbour.
    7: person(
        "From the cold north, near 70",
        "female", KIND, {"mouth/mouth-cupidsbow-incr": 0.45, "head/head-oval": 0.25, "head/head-rectangular": 0.15, "head/head-square": 0.0, "head/head-age-incr": 0.1, "head/head-fat-decr": .35, "cheek/{}-cheek-bones-incr": 1.15, "cheek/{}-cheek-volume-decr": .4, "cheek/{}-cheek-inner-decr": .3, "chin/chin-width-incr": 0.05, "chin/chin-prominent-incr": 0.5, "chin/chin-bones-incr": 0.05, "chin/chin-height-incr": .2,
                 "nose/nose-scale-vert-incr": .15, "nose/nose-hump-incr": .35, "nose/nose-volume-incr": 0.0, "nose/nose-width1-decr": .2, "nose/nose-point-width-incr": 0.0, "nose/nose-scale-depth-incr": .25,
                 "eyes/{}-eye-scale-incr": 1.3, "eyes/{}-eye-corner2-up": .45, "eyes/{}-eye-eyefold-down": 0.25, "eyes/{}-eye-bag-incr": .4, "mouth/mouth-scale-horiz-incr": .45, "mouth/mouth-upperlip-volume-incr": 0.15, "mouth/mouth-lowerlip-volume-incr": 0.2,
                 "asym/asym-brown-1-l": .4, "asym/asym-mouth-1-r": .4, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .3},
        {"mouth-corner-puller": .35, "eye-{}-slit": .2, "eyebrows-left-up": .25},
        [((3.7, -2.4, .6), 1.5, (.05, .10, .14)), ((4.6, -9.4, -.3), 1.9, (-.08, .06, 0)), ((4.6, -5.6, -.4), 1.7, (-.15, 0, -.18))],
        people={"caucasian": 1.0}, age=0.72, muscle=0.36, weight=.36, drop=.1200, shut=.055, folds="old", deep=0.45, spots=.5, hoary=True,
        skin=dict(base=(.83, .625, .51), jaw=(.815, .61, .495), like="human_m_3", flush=(.80, .43, .35), blush=1.0, brow=(.83, .63, .51), hair=(.84, .82, .78), scalp=.06, stubble=(.84, .82, .79), crease=(.70, .50, .43), upper=(.66, .37, .335), lower=(.73, .44, .395), wet=(.72, .39, .36), mottle=.065),
        brows=dict(like="human_m_2", col=(.50, .46, .41), vary=.10, n=900, soft=.32, long=.65, **SWEEP), lashes=1.3,
        lash=(.20, .14, .11), iris=((.15, .21, .25), (.44, .54, .60)), white=(.76, .71, .65), glint=-.10, bright=.515, warm=WARM["fair"], own=dict(style=8, tint="b5b0a7"), shine=.4, lid=.3),
    # Of African forebears, about twenty: dimples you could lose a coin in, and a laugh that starts in the boots.
    8: person(
        "Of African forebears, about 20",
        "female", KIND, {"head/head-round": .45, "head/head-square": .1, "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-incr": .5, "chin/chin-width-incr": .15, "chin/chin-prominent-incr": .35, "chin/chin-triangle": .1,
                 "nose/nose-width1-decr": .3, "nose/nose-width2-decr": .1, "nose/nose-width3-incr": .1, "nose/nose-point-up": .35, "nose/nose-scale-vert-decr": .35, "nose/nose-trans-forward": .15,
                 "eyes/{}-eye-scale-incr": 1.55, "eyes/{}-eye-corner2-up": .8, "mouth/mouth-scale-horiz-incr": 0.5, "mouth/mouth-dimples-in": .9, "mouth/mouth-cupidsbow-incr": .6, "mouth/mouth-upperlip-volume-incr": .1, "mouth/mouth-lowerlip-volume-incr": .1,
                 "asym/asym-brown-1-r": .3, "asym/asym-mouth-1-l": .4, "asym/asym-nose-3-l": .2, "asym/asym-eye-2-r": .2},
        {"mouth-corner-puller": .95, "eyebrows-{}-up": .35, "eye-{}-slit": .05},
        [((3.6, -2.8, .7), 1.8, (.10, .24, .32)), ((0, 1.6, 2.4), 1.6, (0, -.05, .06)), ((4.6, -9.4, -.3), 1.9, (-.12, .08, 0))],
        people={"african": 1.0}, age=.0, muscle=.48, weight=.62, drop=.1145, shut=.045, folds="young", deep=1.2, dusk=True,
        skin=dict(base=(.475, .295, .195), jaw=(.47, .29, .19), like="human_m_1", flush=(.57, .275, .19), blush=.9, hair=(.08, .06, .052), scalp=.06, stubble=(.10, .075, .065), mottle=.045, upper=(.42, .185, .16), lower=(.55, .27, .23), wet=(.58, .28, .245)),
        brows=dict(like="human_m_1", n=1000, soft=.55, long=.5, thick=.8, up=.1, **SWEEP), lashes=1.6,
        lash=(.03, .02, .016), iris=((.14, .07, .035), (.36, .20, .10)), white=(.79, .72, .65), glint=-.05, bright=.39, warm=WARM["dark"], own=dict(style=27, tint="221813"), shine=.8, lid=.6),
}
