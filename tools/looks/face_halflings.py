"""The Halflings: five men and five women. Same measures as the three men in face_men.py, and everything about a person
in one place: bones, folds, skin, brows, eyes, and the hairstyle they come with (game/hair.gd).

skin: one colour, and the man of the first three whose skin behaves most like it. deep: how much of the folds shows.
own: a hairstyle's number and its colour. bright, warm, glint: see face_build.py.
"""
WARM = {"dark": ((14, 18), (18, 24), (18, 25)), "brown": ((15, 21), (19, 27), (19, 28)), "tan": ((17, 22), (20, 28), (18, 28)), "fair": ((18, 20), (20, 25), (17, 24))}


def person(sex, shape, mood, push=(), lines=(), **more):
    """Small people with big ears that come to a point like a leaf, round heads, and room in the face for a smile."""
    ears = {"ears/{}-ear-shape-pointed": .9, "ears/{}-ear-scale-incr": .55, "ears/{}-ear-scale-vert-incr": .5, "ears/{}-ear-wing-incr": .45, "ears/{}-ear-lobe-decr": .4}
    base = dict(ears, **{"head/head-round": .45, "cheek/{}-cheek-volume-incr": .35, "chin/chin-height-decr": .35, "eyes/{}-eye-scale-incr": .35, "nose/nose-volume-incr": .25,
                         "forehead/forehead-scale-vert-decr": .15})
    for k, v in shape.items():
        base[k] = v
    return dict(sex=sex, shape=base, mood=mood, push=list(push), lines=list(lines), **more)


HALFLINGS = {
    # The man of the painting, set upright: about fifty, a fine big nose, deep laughing cheeks, tufted brows.
    "halfling_m_1": person(
        "male", {"head/head-square": .25, "cheek/{}-cheek-bones-incr": .6, "cheek/{}-cheek-volume-incr": .45, "chin/chin-width-incr": .5, "chin/chin-prominent-incr": .5, "chin/chin-bones-incr": .4,
                 "nose/nose-volume-incr": .75, "nose/nose-width2-incr": .45, "nose/nose-width3-incr": .5, "nose/nose-point-width-incr": .7, "nose/nose-scale-depth-incr": .35, "nose/nose-scale-vert-incr": .2, "nose/nose-hump-incr": .2,
                 "eyes/{}-eye-bag-incr": .5, "eyes/{}-eye-eyefold-down": .2, "eyes/{}-eye-corner2-down": .1, "eyes/{}-eye-scale-incr": .5, "mouth/mouth-scale-horiz-incr": .6, "mouth/mouth-upperlip-volume-decr": .3,
                 "eyebrows/eyebrows-trans-forward": .4, "asym/asym-brown-1-r": .35, "asym/asym-mouth-1-l": .3, "asym/asym-nose-3-l": .3, "asym/asym-eye-2-r": .3},
        {"mouth-corner-puller": 1.0, "eye-{}-slit": .05},
        [((3.6, -2.9, .7), 1.7, (.12, .22, .35)), ((0, -3.9, 4), 1.2, (0, 0, .28)), ((3.2, 1.7, 1.6), 1.5, (0, -.12, .2))],
        [([(3.5, -2.6), (4.2, -4.0), (4.5, -5.6), (4.1, -7.2)], .05, .20), ([(4.7, -.2), (5.3, -1.0), (5.5, -2.0)], .025, .10)],
        people={"caucasian": 1.0}, age=.5, muscle=.6, weight=.62, drop=.1120, shut=.06, folds="middle", deep=1.35,
        skin=dict(base=(.80, .575, .43), like="human_m_3", blush=.95, hair=(.40, .25, .16), scalp=.30, stubble=(.42, .34, .29), beard=.6, crease=(.66, .44, .36)),
        brows=dict(like="human_m_3", col=(.26, .175, .125), vary=.07, n=820, w=.021, long=.95, thick=1.05, soft=.3), wiry=True, spots=.35, stubble=(6500, .16, .3), shadow=(.90, .88, .88),
        lash=(.16, .095, .07), iris=((.17, .125, .07), (.34, .25, .13)), white=(.70, .64, .57), glint=-.10, bright=.50, warm=WARM["tan"], own=dict(style=18, tint="6e4227")),
    # Not yet twenty-five: ginger and freckled all over, snub nose, ears he has not grown into.
    "halfling_m_2": person(
        "male", {"head/head-oval": .3, "cheek/{}-cheek-bones-incr": .3, "chin/chin-width-incr": .15, "chin/chin-prominent-incr": .5, "chin/chin-bones-incr": .35, "chin/chin-height-decr": .15,
                 "nose/nose-point-up": .75, "nose/nose-scale-vert-decr": .45, "nose/nose-volume-incr": .25, "nose/nose-width1-decr": .2, "nose/nose-curve-concave": .5, "nose/nose-point-width-incr": .3,
                 "eyes/{}-eye-scale-incr": .6, "eyes/{}-eye-corner2-up": .2, "eyebrows/eyebrows-trans-forward": .35, "mouth/mouth-scale-horiz-incr": .45, "ears/{}-ear-wing-incr": .8, "ears/{}-ear-scale-incr": .7,
                 "asym/asym-brown-2-r": .35, "asym/asym-mouth-2-l": .4, "asym/asym-nose-1-r": .3, "asym/asym-eye-5-r": .25},
        {"mouth-corner-puller": .5, "eyebrows-{}-up": .25},
        [((3.4, -3.1, .6), 1.6, (.05, .08, .15))],
        people={"caucasian": 1.0}, age=.0, muscle=.48, weight=.45, drop=.1085, shut=.05, folds="young",
        skin=dict(base=(.86, .665, .545), like="human_m_3", blush=.8, hair=(.60, .27, .11), scalp=.24, stubble=(.70, .42, .25), beard=.45, crease=(.72, .52, .45), upper=(.70, .42, .37), lower=(.76, .48, .42)),
        freckles=1.1, brows=dict(like="human_m_2", col=(.47, .235, .115), vary=.07, n=800, soft=.4, thick=1.0), stubble=(4200, .13, .3), shadow=(.98, .95, .93),
        lash=(.33, .17, .09), iris=((.13, .20, .10), (.32, .42, .22)), white=(.73, .68, .62), glint=-.05, bright=.58, warm=WARM["fair"], own=dict(style=2, tint="8f4a20")),
    # Of African forebears, about forty: a round, broad, open face with a great smile, first grey in the beard.
    "halfling_m_3": person(
        "male", {"head/head-round": .7, "head/head-fat-incr": .35, "cheek/{}-cheek-bones-incr": .55, "cheek/{}-cheek-volume-incr": .75, "chin/chin-width-incr": .5, "chin/chin-prominent-incr": .4, "chin/chin-bones-incr": .2,
                 "nose/nose-width1-decr": .2, "nose/nose-point-up": .2, "nose/nose-flaring-incr": .35, "nose/nose-volume-incr": .45, "nose/nose-trans-forward": .2, "nose/nose-scale-depth-incr": .2,
                 "eyes/{}-eye-scale-incr": .4, "eyes/{}-eye-corner2-up": .2, "mouth/mouth-scale-horiz-incr": .6, "mouth/mouth-cupidsbow-incr": .4, "mouth/mouth-lowerlip-volume-incr": .1,
                 "asym/asym-brown-1-l": .3, "asym/asym-mouth-1-r": .35, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .3},
        {"mouth-corner-puller": 1.0, "eye-{}-slit": .10},
        [((3.6, -2.8, .7), 1.8, (.1, .25, .32)), ((0, 1.6, 2.4), 1.6, (0, -.10, .12)), ((3.2, 1.7, 1.6), 1.5, (0, -.12, .15))],
        [([(4.7, -.2), (5.3, -.9), (5.6, -1.8)], .025, .10)],
        people={"african": 1.0}, age=.18, muscle=.6, weight=.7, drop=.1120, shut=.05, folds="firm", deep=1.35, dusk=True, moles=True,
        skin=dict(base=(.475, .295, .195), like="human_m_1", stubble=(.13, .10, .09), beard=.85),
        brows=dict(like="human_m_1", n=900), stubble=(9500, .15, 1.2), shadow=(.62, .60, .62),
        lash=(.055, .035, .03), iris=((.15, .075, .04), (.30, .16, .08)), white=(.66, .59, .52), glint=-.08, bright=.385, warm=WARM["dark"], own=dict(style=10, tint="231913")),
    # Past seventy, brown as a nut, white curls, brows like hedges.
    "halfling_m_4": person(
        "male", {"head/head-oval": .3, "head/head-age-incr": .5, "head/head-fat-decr": .2, "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-incr": .0, "cheek/{}-cheek-volume-decr": .25, "chin/chin-prominent-incr": .55, "chin/chin-width-incr": .2, "chin/chin-height-incr": .1, "chin/chin-height-decr": .0,
                 "nose/nose-hump-incr": .45, "nose/nose-point-down": .2, "nose/nose-volume-incr": .45, "nose/nose-width3-incr": .3, "nose/nose-scale-vert-incr": .25, "nose/nose-point-width-incr": .4,
                 "eyes/{}-eye-bag-incr": .7, "eyes/{}-eye-eyefold-down": .5, "eyes/{}-eye-corner2-down": .3, "eyes/{}-eye-scale-incr": .25, "mouth/mouth-upperlip-volume-decr": .35, "mouth/mouth-scale-horiz-incr": .4,
                 "eyebrows/eyebrows-trans-forward": .6, "eyebrows/eyebrows-trans-down": .2, "neck/neck-double-incr": .2, "ears/{}-ear-scale-vert-incr": .8, "ears/{}-ear-lobe-decr": .0, "ears/{}-ear-lobe-incr": .3,
                 "asym/asym-brown-1-l": .4, "asym/asym-mouth-1-r": .35, "asym/asym-nose-2-l": .35, "asym/asym-eye-3-l": .35, "asym/asym-cheek-1-l": .3},
        {"mouth-corner-puller": .65, "eye-{}-slit": .2, "eyebrows-{}-inner-up": .15},
        [((3.6, -2.9, .7), 1.6, (.06, .18, .22)), ((0, 10.5, -11.5), 5.0, (0, -.6, .2))],
        people={"caucasian": .75, "african": .25}, age=.95, muscle=.42, weight=.36, drop=.1140, shut=.06, folds="old", deep=.9, spots=.7, hoary=True,
        skin=dict(base=(.615, .415, .285), like="human_m_3", blush=.55, hair=(.86, .83, .78), stubble=(.86, .84, .80), beard=.7, crease=(.62, .46, .40), upper=(.47, .275, .225), lower=(.52, .31, .255), mottle=.06),
        brows=dict(like="human_m_3", n=820, long=1.45, thick=1.15), wiry=True, stubble=(7000, .20, .3), shadow=(.95, .95, .97),
        lash=(.18, .12, .10), iris=((.12, .07, .04), (.27, .16, .09)), white=(.68, .62, .55), glint=-.14, bright=.44, warm=WARM["brown"], own=dict(style=18, tint="d9d5cc")),
    # About thirty, from high country: broad strong cheekbones, a proud nose, black hair, a quick eye.
    "halfling_m_5": person(
        "male", {"head/head-diamond": .4, "head/head-round": .25, "head/head-scale-horiz-incr": .2, "cheek/{}-cheek-bones-incr": 1.0, "cheek/{}-cheek-volume-incr": .1, "chin/chin-width-incr": .3, "chin/chin-prominent-incr": .45, "chin/chin-bones-incr": .45,
                 "nose/nose-hump-incr": .5, "nose/nose-volume-incr": .2, "nose/nose-trans-forward": .4, "nose/nose-scale-depth-incr": .35, "nose/nose-point-width-incr": .3, "nose/nose-width2-incr": .2, "nose/nose-scale-vert-incr": .15,
                 "eyes/{}-eye-scale-incr": .4, "eyes/{}-eye-corner2-up": .4, "eyes/{}-eye-eyefold-convex": .3, "mouth/mouth-scale-horiz-incr": .5, "mouth/mouth-lowerlip-volume-incr": .2, "mouth/mouth-cupidsbow-incr": .5,
                 "asym/asym-brown-2-l": .5, "asym/asym-mouth-2-r": .45, "asym/asym-nose-1-l": .3, "asym/asym-eye-5-l": .3},
        {"mouth-corner-puller": .42, "eye-{}-slit": .12},
        [((4.6, -2.0, .3), 1.4, (.12, .08, .2)), ((3.2, 1.7, 1.6), 1.5, (0, -.15, .18))],
        people={"asian": .6, "caucasian": .4}, age=.08, muscle=.65, weight=.48, drop=.1125, shut=.07, folds="firm", deep=1.0,
        skin=dict(base=(.695, .475, .325), like="human_m_2", blush=.6, hair=(.09, .075, .07), beard=.7, stubble=(.15, .12, .11)),
        brows=dict(like="human_m_2", col=(.085, .06, .05), n=980, soft=.5, thick=1.15, long=.7), stubble=(3400, .16, .3), shadow=(.86, .85, .85),
        lash=(.06, .04, .035), iris=((.13, .07, .04), (.27, .15, .08)), white=(.70, .64, .57), glint=-.05, bright=.475, warm=WARM["brown"], own=dict(style=6, tint="1f1713")),

    # The woman of the painting, set upright: middle forties, freckled by weather, a dry smile.
    "halfling_f_1": person(
        "female", {"head/head-oval": .35, "head/head-round": .2, "cheek/{}-cheek-bones-incr": .75, "cheek/{}-cheek-volume-incr": .1, "chin/chin-prominent-incr": .45, "chin/chin-width-incr": .1, "chin/chin-bones-incr": .3,
                   "nose/nose-scale-vert-incr": .1, "nose/nose-hump-incr": .2, "nose/nose-volume-incr": .3, "nose/nose-point-width-incr": .35, "nose/nose-scale-depth-incr": .2,
                   "eyes/{}-eye-scale-incr": .45, "eyes/{}-eye-corner2-up": .25, "eyes/{}-eye-eyefold-down": .15, "eyes/{}-eye-bag-incr": .2, "mouth/mouth-scale-horiz-incr": .55, "mouth/mouth-upperlip-volume-decr": .15, "mouth/mouth-cupidsbow-incr": .4,
                   "asym/asym-brown-1-l": .4, "asym/asym-mouth-1-r": .45, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .3},
        {"mouth-corner-puller": .5, "eye-{}-slit": .12},
        [((3.6, -2.9, .7), 1.6, (.06, .14, .2))],
        [([(4.7, -.2), (5.3, -.8), (5.6, -1.5)], .02, .09)],
        people={"caucasian": 1.0}, age=.32, muscle=.55, weight=.42, drop=.1065, shut=.05, folds="middle", deep=.75,
        skin=dict(base=(.80, .575, .435), like="human_m_3", blush=.8, hair=(.24, .16, .11), scalp=.34, stubble=(.24, .17, .13), crease=(.72, .50, .42), upper=(.64, .345, .29), lower=(.71, .405, .345), wet=(.70, .36, .32), mottle=.05),
        freckles=.85, brows=dict(like="human_m_2", col=(.155, .095, .065), vary=.05, n=760, thick=.72, up=.15, soft=.42, long=.6), lashes=1.35,
        lash=(.09, .055, .04), iris=((.16, .12, .06), (.34, .26, .12)), white=(.72, .67, .60), glint=-.05, bright=.52, warm=WARM["tan"], own=dict(style=19, tint="4a3020")),
    # Twenty, round and rosy, dimpled, with strawberry plaits.
    "halfling_f_2": person(
        "female", {"head/head-round": .7, "head/head-fat-incr": .3, "cheek/{}-cheek-volume-incr": .75, "cheek/{}-cheek-bones-incr": .2, "chin/chin-width-decr": .2, "chin/chin-triangle": .2, "chin/chin-prominent-incr": .2,
                   "nose/nose-point-up": .8, "nose/nose-scale-vert-decr": .5, "nose/nose-curve-concave": .4, "nose/nose-volume-incr": .1, "nose/nose-width1-decr": .2, "nose/nose-point-width-incr": .2,
                   "eyes/{}-eye-scale-incr": .85, "eyes/{}-eye-corner2-up": .15, "mouth/mouth-dimples-in": .6, "mouth/mouth-cupidsbow-incr": .5, "mouth/mouth-lowerlip-volume-incr": .15, "mouth/mouth-scale-horiz-incr": .25,
                   "asym/asym-brown-2-l": .25, "asym/asym-mouth-2-r": .3, "asym/asym-nose-1-l": .25, "asym/asym-eye-5-l": .2},
        {"mouth-corner-puller": .55, "eyebrows-{}-up": .15},
        [((3.6, -3.0, .7), 1.7, (.08, .15, .25))],
        people={"caucasian": 1.0}, age=.0, muscle=.42, weight=.62, drop=.1025, shut=.045, folds="young",
        skin=dict(base=(.88, .685, .575), like="human_m_3", blush=1.05, hair=(.62, .34, .17), scalp=.22, stubble=(.66, .42, .28), crease=(.76, .56, .50), upper=(.74, .40, .37), lower=(.80, .47, .43), wet=(.78, .42, .40), mottle=.045),
        freckles=.3, brows=dict(like="human_m_2", col=(.44, .255, .15), vary=.05, n=560, thick=.62, up=.2, soft=.32, long=.55), lashes=1.5,
        lash=(.22, .12, .08), iris=((.14, .20, .23), (.36, .46, .50)), white=(.75, .71, .66), glint=-.04, bright=.60, warm=WARM["fair"], own=dict(style=13, tint="a9622f")),
    # Of African forebears, about thirty-five: high smooth cheeks, full mouth, a level amused look.
    "halfling_f_3": person(
        "female", {"head/head-oval": .3, "head/head-round": .35, "cheek/{}-cheek-bones-incr": .85, "cheek/{}-cheek-volume-incr": .35, "chin/chin-prominent-incr": .45, "chin/chin-bones-incr": .25, "chin/chin-width-incr": .05,
                   "nose/nose-width1-decr": .35, "nose/nose-width2-decr": .15, "nose/nose-point-up": .3, "nose/nose-volume-incr": .1, "nose/nose-trans-forward": .2, "nose/nose-scale-vert-decr": .15,
                   "eyes/{}-eye-scale-incr": .6, "eyes/{}-eye-corner2-up": .5, "mouth/mouth-cupidsbow-incr": .55, "mouth/mouth-scale-horiz-incr": .3, "mouth/mouth-lowerlip-volume-incr": .1,
                   "asym/asym-brown-1-r": .45, "asym/asym-mouth-1-l": .35, "asym/asym-nose-3-l": .25, "asym/asym-eye-2-r": .25},
        {"mouth-corner-puller": .5, "eye-{}-slit": .12},
        [((3.6, -2.8, .7), 1.7, (.06, .16, .22)), ((0, 1.6, 2.4), 1.6, (0, -.08, .10))],
        people={"african": 1.0}, age=.05, muscle=.5, weight=.5, drop=.1065, shut=.045, folds="young", deep=1.4, dusk=True, moles=True,
        skin=dict(base=(.425, .26, .17), like="human_m_1", mottle=.04, upper=(.35, .175, .145), lower=(.47, .245, .20), wet=(.52, .26, .22)),
        brows=dict(like="human_m_1", n=820, thick=.68, up=.15, soft=.55), lashes=1.5,
        lash=(.045, .03, .025), iris=((.14, .07, .04), (.28, .15, .075)), white=(.69, .62, .55), glint=-.05, bright=.36, warm=WARM["dark"], own=dict(style=10, tint="1d1512")),
    # A grandmother of East Asian forebears, about seventy-five: every line of it from smiling.
    "halfling_f_4": person(
        "female", {"head/head-round": .55, "head/head-age-incr": .4, "cheek/{}-cheek-bones-incr": .8, "cheek/{}-cheek-volume-incr": .2, "cheek/{}-cheek-inner-decr": .1, "chin/chin-prominent-incr": .4, "chin/chin-width-incr": .15,
                   "nose/nose-scale-vert-decr": .15, "nose/nose-trans-forward": .3, "nose/nose-volume-incr": .3, "nose/nose-point-width-incr": .3, "nose/nose-scale-depth-incr": .2,
                   "eyes/{}-eye-epicanthus-in": .3, "eyes/{}-eye-eyefold-convex": .4, "eyes/{}-eye-eyefold-down": .3, "eyes/{}-eye-corner2-down": .1, "eyes/{}-eye-bag-incr": .5, "eyes/{}-eye-scale-incr": .3,
                   "mouth/mouth-upperlip-volume-decr": .3, "mouth/mouth-scale-horiz-incr": .4, "neck/neck-double-incr": .15,
                   "asym/asym-brown-2-r": .35, "asym/asym-mouth-2-l": .3, "asym/asym-nose-1-r": .25, "asym/asym-eye-5-r": .3},
        {"mouth-corner-puller": .7, "eye-{}-slit": .18},
        [((3.7, -2.7, .6), 1.6, (.1, .2, .26))],
        people={"asian": 1.0}, age=.95, muscle=.42, weight=.46, drop=.1060, shut=.055, folds="old", deep=.72, spots=.4, hoary=True,
        skin=dict(base=(.80, .605, .45), like="human_m_2", blush=.8, hair=(.80, .78, .74), stubble=(.82, .80, .77), scalp=.12, crease=(.70, .50, .42), mottle=.055),
        brows=dict(like="human_m_2", col=(.44, .40, .36), vary=.10, n=460, thick=.62, up=.1, soft=.22, long=.6), lashes=.8,
        lash=(.20, .14, .12), iris=((.13, .075, .045), (.27, .16, .09)), white=(.70, .65, .58), glint=-.12, bright=.525, warm=WARM["tan"], own=dict(style=15, tint="c9c6bf")),
    # About thirty, dark strong brows, a long proud nose, brown eyes that miss nothing.
    "halfling_f_5": person(
        "female", {"head/head-oval": .5, "head/head-round": .15, "cheek/{}-cheek-bones-incr": .7, "cheek/{}-cheek-volume-incr": .2, "chin/chin-prominent-incr": .4, "chin/chin-width-decr": .1, "chin/chin-bones-incr": .3,
                   "nose/nose-scale-vert-incr": .25, "nose/nose-hump-incr": .4, "nose/nose-volume-incr": .1, "nose/nose-scale-depth-incr": .3, "nose/nose-point-down": .1, "nose/nose-width2-decr": .1,
                   "eyes/{}-eye-scale-incr": .75, "eyes/{}-eye-corner2-up": .35, "mouth/mouth-lowerlip-volume-incr": .3, "mouth/mouth-cupidsbow-incr": .5, "mouth/mouth-scale-horiz-incr": .3,
                   "asym/asym-brown-1-l": .4, "asym/asym-mouth-1-r": .3, "asym/asym-nose-2-l": .3, "asym/asym-eye-3-l": .25},
        {"mouth-corner-puller": .38},
        [((3.7, -2.7, .6), 1.6, (.05, .1, .15))],
        people={"caucasian": .8, "asian": .2}, age=.05, muscle=.52, weight=.45, drop=.1080, shut=.05, folds="young", deep=1.2, moles=True,
        skin=dict(base=(.635, .425, .29), like="human_m_2", blush=.55, mottle=.04, upper=(.52, .27, .225), lower=(.60, .33, .28), wet=(.62, .31, .27), hair=(.08, .06, .055)),
        brows=dict(like="human_m_2", col=(.065, .045, .04), n=1150, thick=.95, up=.1, soft=.6, long=.65), lashes=1.5,
        lash=(.05, .035, .03), iris=((.14, .08, .04), (.30, .18, .08)), white=(.72, .66, .59), glint=-.05, bright=.45, warm=WARM["brown"], own=dict(style=6, tint="1b1412")),
}
