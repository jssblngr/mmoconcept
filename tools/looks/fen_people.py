"""Who the new Fen are: five women and five men, each a list of moves on the shared head (fen_shape.py) and the coat they came in.

What a person holds:
    who, name   for the boards, and one word for the mirror
    shape       the moves
    comes       coat, pattern, marking colour and eyes, by their names in game/data/guises.json (mark None: the coat's own)
    nose, inner the bare leather of the nose, and the skin inside the ears
    pupil       half its width and half its height, centimetres; iris: its radius
    gaze        how far the eyes look aside, centimetres to the right as you see them, and up
    lid         how far the upper lid's shadow falls over the eye
    whiskers    how long, and how far they droop; tufts: longer hair at cheek, chin and ear tip, as shares of the usual
    grey        a frosted muzzle and brows, 0 to 1; age: folds about the eyes and hollows, 0 to 1
    own         instead of a coat from the list: markings, coat, pale parts and eyes as (red, green, blue), for a face that
                goes with the figure as painted
    rings       the ear rings: "garnet" (as in the painting), "gold" or None, for the left ear and the right
"""


def fen(who, name, comes, shape=(), nose=(.60, .33, .27), inner=(.70, .47, .38), pupil=(.42, .47), iris=1.02, lid=0., whiskers=(1., 0.), tufts=(1., 1., 1.), grey=0., age=0.,
        rings=(None, None), light=1., own=None, gaze=(0., 0.)):
    return dict(locals())


# The hollow between chin and jaw, filled on everybody: from in front the chin stood before it with an edge, and side light
# made a crease of that from the corner of the mouth down.
SOFT = [("line", [(3.5, -6.5, 1.2), (3.5, -7.2, .6), (3.3, -7.9, .2)], 1.05, .42)]


def eyes(upper=0., lower=0., outer=0.):
    """How far up the upper lid, the lower lid and the outer corner go."""
    return [("move", (3.5, .75, .2), (2.0, .60, 1.6), (0, upper, .04)), ("move", (3.6, -.95, .2), (2.0, .60, 1.6), (0, lower, .06)), ("move", (5.2, .35, -.8), (1.4, 1.0, 1.8), (0, outer, 0))]


def brow(inner=0., middle=0., outer=0.):
    """The set of the brow: up at its inner end is worry or wonder, down is a frown."""
    return [("move", (1.6, 1.75, .8), (1.1, 1.1, 1.6), (0, inner, 0)), ("move", (3.4, 2.1, .3), (1.4, 1.2, 1.6), (0, middle, 0)), ("move", (5.2, 1.8, -.9), (1.3, 1.2, 1.8), (0, outer, 0))]


# Creator direction, 24 December: "lets make the male fen's jaw wider, or some way to be able to visually differentiate
# between male and female". So every man starts from these bones, whatever else he is: a jaw about as wide as his cheekbones,
# a strong chin, a brow that stands out over smaller eyes, and a thick neck that the jaw turns over into.
def man(corner=(5.6, -5.4, -4.6), reach=(3.2, 2.6, 4.6), jaw=.95, drop=.12, edge=.65, chin=.42, long=.35, muzzle=.20, brow=.52, neck=.18):
    """corner: where the jaw's corner is; reach: how round it is; jaw, drop: how far out and down; edge: the same for the jaw's
    lower edge; chin, long: how much wider and deeper the chin; muzzle: how much broader."""
    x, y, z = corner
    return SOFT + [
        ("skull", (.02, .0, .10)),
        ("move", corner, reach, (jaw, -drop, .05)), ("move", (x - 1.0, y - 1.8, z + 1.2), (reach[0] * .9, reach[1] * .75, reach[2] * .9), (edge, -.12 * edge, .10)),
        ("move", (x - .6, y - 4.0, z - 1.6), (3.0, 2.6, 4.6), (.36 * jaw + .30 * edge, .25, .10)),                                   # below it the neck comes out to meet it
        ("grow", (0, -8.2, 2.4), (3.2, 2.0, 2.8), (chin, .14, .08)), ("move", (0, -8.6, 3.0), (3.0, 1.6, 2.4), (0, -long, .25)),
        ("grow", (1.4, -5.4, 2.8), (3.2, 1.9, 3.0), (muzzle, .06, .06)), ("grow", (0, -2.6, 3.6), (2.8, 3.0, 3.0), (muzzle, .0, .05)),
        ("line", [(1.1, 1.05, .6), (2.8, 1.60, .4), (4.6, 1.60, -.6), (6.0, 1.0, -2.2)], 1.35, brow),
        ("grow", (3.5, -.15, .0), (2.4, 1.3, 2.4), (-.07, -.16, .0)), ("neck", neck), ("grow", (0, -9.5, -8.5), (7, 3.0, 6.5), (.10, .0, .05)),
    ]


PEOPLE = {
    # The woman of the painting: level eyes, a straight broad bridge, a mouth that has just been polite to you.
    "fen_f_1": fen("The woman of the painting, about 30", "Regal", ("Barley", "rosettes", None, "Gold"), rings=("garnet", "garnet"), nose=(.50, .30, .235), inner=(.62, .43, .33), iris=1.17, pupil=(.40, .45), lid=.14, shape=SOFT,
                   own=((.205, .145, .100), (.615, .430, .245), (.830, .745, .640), (.50, .385, .165))),
    # Not yet grown into her ears: a small short face, great round eyes, a pointed chin, sand cat and serval.
    "fen_f_2": fen("Not yet 20, from the dunes", "Nimble", ("Sand", "tiger", None, "Green"), pupil=(.50, .54), lid=-.12, shape=SOFT + eyes(.34, -.06, -.10) + brow(.22, .30, .05) + [("one", 1, m) for m in brow(.05, .28, .12)] + [
        ("skull", (-.05, .0, -.05)), ("grow", (0, -5.0, 2.6), (3.6, 3.2, 3.4), (-.20, -.08, -.12)), ("move", (0, -4.9, 4.0), (3.6, 3.4, 3.6), (0, .45, -1.75)), ("move", (0, 4.6, -.8), (5.0, 3.0, 3.6), (0, .45, .55)), ("move", (0, -8.4, 2.6), (2.8, 1.8, 2.6), (0, .75, -.45)),
        ("move", (5.0, -6.2, -4.0), (3.0, 2.6, 4.0), (-.85, .45, .0)), ("grow", (3.5, -.1, .0), (2.4, 1.9, 2.4), (.20, .34, .06)), ("move", (3.5, .0, .0), (2.4, 1.9, 2.6), (.18, .05, .10)),
        ("neck", -.12), ("ear", dict(long=.24, wide=.22, out=9, twist=6, apart=.15))]),
    # Past seventy: hollow temples, a bitten ear, a long sagging ruff, a lynx's tufts, and every opinion she ever had.
    "fen_f_3": fen("From the snow line, past 70", "Venerable", ("Silver", "smoke", None, "Ice"), SOFT + eyes(-.12, -.08, -.22) + [
        ("line", [(5.9, 2.9, -3.0), (6.9, 1.8, -5.6)], 1.7, -.70), ("line", [(3.2, -3.4, 1.3), (5.0, -3.9, -.8), (6.4, -4.2, -3.4)], 1.1, -.88), ("line", [(3.0, -2.2, .8), (4.9, -1.8, -.8), (6.8, -1.1, -3.6)], .8, .34),
        ("line", [(1.2, 1.35, .5), (2.8, 1.9, .3), (4.6, 1.8, -.8)], .7, .26), ("move", (3.6, .75, .2), (1.9, .55, 1.6), (0, -.30, .05)), ("move", (5.2, .8, -.6), (1.5, 1.0, 1.8), (.05, -.42, .0)), ("line", [(2.4, -1.2, 1.4), (3.4, -1.75, .8), (4.7, -1.5, -.1)], .5, .16), ("line", [(1.5, .3, 1.5), (1.35, 1.6, 1.0), (1.2, 2.6, .6)], .35, -.18), ("move", (5.4, -5.6, -4.6), (2.8, 2.6, 3.6), (.10, -.95, .0)), ("move", (6.8, -3.6, -6.0), (2.4, 2.6, 2.8), (1.15, -.75, .0)), ("move", (0, 5.2, -2.0), (6.0, 2.8, 4.2), (0, -.75, -.10)), ("move", (4.6, 4.0, -2.0), (2.4, 2.0, 2.4), (-.35, -.20, .0)),
        ("line", [(2.2, -1.4, 1.4), (3.2, -1.65, .8), (4.4, -1.4, .0)], .40, -.18), ("move", (3.2, -6.4, 1.8), (1.4, 1.2, 1.8), (.1, -.45, .0)), ("grow", (0, -3.8, 4.4), (2.0, 1.6, 2.2), (.12, .08, .06)),
        ("line", [(0, -.6, 3.0), (0, -2.0, 4.2)], .9, .42), ("move", (0, -4.8, 4.4), (2.6, 1.6, 2.4), (0, -.45, .20)), ("move", (2.0, -6.0, 3.2), (1.7, 1.0, 2.0), (.12, -.60, -.10)), ("grow", (0, -6.6, 3.6), (3.6, 1.6, 3.0), (-.12, .0, .0)), ("move", (0, -6.6, 3.8), (3.0, 1.2, 2.4), (0, .0, -.65)), ("move", (0, -8.1, 3.0), (2.6, 1.6, 2.4), (0, .15, .85)),
        ("neck", -.06), ("ear", dict(long=-.04, wide=-.04, out=12, ahead=-5)), ("nick", -1, .55, 1, 1.3, 1.25)], grey=.8, age=1., tufts=(1.6, 1.3, 2.2), nose=(.34, .245, .235), inner=(.58, .47, .45), pupil=(.34, .38), lid=.18, light=.80),
    # Broad, round and well fed: small ears set wide apart, a wide flat nose, and glad to see you.
    "fen_f_4": fen("An innkeeper, about 45", "Bountiful", ("Cream", "patches", "Rust", "Gold"), pupil=(.46, .50), shape=SOFT + eyes(.10, .30, -.16) + brow(.28, .16, -.10) + [
        ("skull", (.12, -.02, .02)), ("grow", (4.8, -3.4, -4.4), (4.4, 4.2, 5.0), (.0, .05, .0)), ("move", (6.4, -3.6, -3.6), (3.2, 3.0, 4.0), (1.15, -.10, .35)), ("move", (3.6, -8.0, -1.6), (3.4, 2.0, 3.6), (.55, -.45, .15)),
        ("grow", (0, -4.0, 4.0), (2.6, 2.0, 2.6), (.42, -.10, -.04)), ("move", (0, -4.6, 4.2), (3.6, 3.4, 3.4), (0, .35, -1.85)), ("grow", (1.4, -5.3, 2.8), (3.2, 2.0, 3.2), (.32, .12, .0)),
        ("move", (3.2, -6.3, 1.8), (1.5, 1.2, 2.0), (.30, .42, -.05)), ("move", (3.5, -.1, .0), (2.4, 1.6, 2.4), (.34, .0, .0)), ("neck", .16), ("ear", dict(long=-.24, wide=-.04, out=11, apart=.75, up=-.45, round=.6))], tufts=(1., 1., .6)),
    # Long, lean and dry: a narrow wedge of a face, eyes set aslant, a caracal's tall black ears.
    "fen_f_5": fen("From the red hills, about 40", "Sardonic", ("Cinnamon", "plain", "Bark", "Lime"), SOFT + [
        ("skull", (-.10, .03, .03)), ("move", (5.8, -2.6, -4.0), (3.4, 3.6, 4.6), (-.95, .10, .0)), ("move", (4.4, -6.2, -3.6), (3.0, 2.6, 4.0), (-.80, .10, .0)), ("line", [(3.2, -1.9, .7), (5.0, -1.5, -.8), (6.8, -.8, -3.4)], .8, .40),
        ("grow", (0, -5.0, 2.8), (3.6, 3.4, 3.6), (-.27, .12, .10)), ("move", (0, -4.6, 4.2), (3.4, 3.6, 3.8), (0, -.75, 1.55)), ("move", (0, -8.2, 2.8), (3.0, 1.8, 2.6), (0, -.35, .15)),
        ("line", [(0, .4, 2.2), (0, -1.6, 3.9)], 1.1, .40), ("move", (0, 4.8, -1.0), (5.0, 2.8, 3.4), (0, -.35, -.55)),
        ("move", (5.2, .35, -.8), (1.5, 1.2, 1.8), (.10, .48, .0)), ("move", (3.6, .65, .2), (1.8, .5, 1.6), (0, -.20, .0)), ("grow", (3.5, -.1, .0), (2.2, 1.4, 2.4), (.04, -.12, .0)),
        ("one", 1, ("move", (3.2, -6.3, 1.8), (1.4, 1.1, 1.8), (.15, .38, .0))), ("neck", -.10), ("ear", dict(long=.30, wide=-.14, out=-5, ahead=4))], tufts=(1., 1., 2.6)),

    # The man of the painting: a tiger's stripes, green eyes half shut, in no hurry at all.
    "fen_m_1": fen("The man of the painting, about 35", "Unhurried", ("Russet", "tiger", None, "Green"), nose=(.42, .235, .17), inner=(.56, .39, .30), iris=1.12, pupil=(.27, .46), lid=.24, whiskers=(1.1, .1),
                   own=((.150, .112, .092), (.485, .300, .178), (.735, .620, .490), (.40, .46, .22)), shape=man(chin=.34, muzzle=.06) + eyes(.0, .0, -.26) + brow(.26, .06, -.20) + [
        ("skull", (-.05, .0, .02)), ("line", [(3.4, -3.8, 1.3), (5.2, -4.2, -.8), (6.6, -4.2, -3.4)], 1.1, -.40), ("move", (3.6, .55, .2), (2.0, .5, 1.6), (0, -.08, .0)),
        ("line", [(3.0, -2.2, .8), (4.9, -1.8, -.8), (6.8, -1.1, -3.6)], .8, .22), ("ear", dict(long=-.17, wide=-.02, out=2, round=.30))]),
    # All ears, neck and elbows: a serval of nineteen, with a jaw he has only just been given.
    "fen_m_2": fen("From the tall grass, 19", "Gangly", ("Barley", "spots", "Bark", "Gold"), nose=(.44, .25, .20), pupil=(.50, .54), lid=-.14, shape=man(corner=(5.4, -4.6, -5.0), reach=(2.8, 2.2, 4.0), jaw=.85, drop=.05, edge=.55, chin=.18, long=.10, muzzle=.10, brow=.30, neck=.10) + eyes(.42, -.14, -.16) + brow(.46, .42, .10) + [
        ("skull", (-.08, .02, .0)), ("grow", (0, -5.0, 2.6), (3.4, 3.0, 3.4), (-.12, .0, .0)), ("move", (0, -4.9, 4.0), (3.4, 3.2, 3.4), (0, .25, -.90)), ("grow", (3.5, -.1, .0), (2.3, 1.7, 2.4), (.12, .28, .0)),
        ("neck", -.10), ("ear", dict(long=.36, wide=.20, out=-3, twist=-4, up=.2))]),
    # A snow leopard who has been hit by most things: a flat broken nose, one ear hanging, no wish to discuss it.
    "fen_m_3": fen("A mountain guide, past 70", "Grim", ("Snow", "rosettes", "Ink", "Grey"), nose=(.42, .28, .27), inner=(.60, .48, .45), light=.90, shape=man(corner=(5.9, -5.9, -4.4), reach=(2.5, 2.2, 4.0), jaw=1.10, drop=.12, edge=.60, chin=.48, long=.05, muzzle=.24, neck=.20) + [
        ("skull", (.08, -.05, .0)), ("line", [(3.6, -4.6, 1.0), (5.0, -5.0, -.6), (6.2, -4.9, -2.6)], 1.0, -.45),
        ("line", [(6.0, 2.8, -3.0), (7.0, 1.7, -5.6)], 1.7, -.70), ("line", [(3.4, -3.4, 1.3), (5.2, -3.9, -.8), (6.6, -4.0, -3.4)], 1.0, -.55), ("line", [(1.2, 1.35, .5), (2.8, 1.9, .3), (4.6, 1.8, -.8)], 1.2, .30),
        ("move", (3.6, .8, .2), (1.9, .55, 1.6), (0, -.40, .05)), ("bent", [(-.9, 2.6), (-2.2, 2.6), (-3.6, 2.4), (-5.2, 2.6)], (.10, .85, .30, -.45)),
        ("move", (0, -1.7, 3.8), (2.2, 1.2, 2.0), (0, -.10, -.85)), ("move", (0, -4.6, 4.6), (3.4, 3.4, 3.2), (0, .10, -1.25)), ("move", (0, -7.8, 3.0), (3.2, 2.0, 2.6), (0, .15, .25)),
        ("move", (6.0, -6.8, -5.2), (2.6, 2.4, 3.2), (.30, -.35, .0)), ("move", (3.2, -6.4, 1.8), (1.5, 1.2, 1.8), (.10, -.55, .0)), ("ear", dict(long=-.22, wide=.0, out=10, round=.35)), ("fold", 1, .58, 125)],
        grey=.7, age=1., tufts=(1., 1.3, .8)),
    # A jaguar of a man, as wide as he is deep, with a small ear at each corner and a slow warm smile.
    "fen_m_4": fen("A ferryman, about 50", "Burly", ("Midnight", "shirtfront", None, "Amber"), nose=(.36, .215, .20), inner=(.50, .37, .35), shape=man(corner=(5.4, -6.2, -4.0), reach=(4.2, 3.4, 5.0), jaw=.85, drop=.12, edge=.75, chin=.46, long=.20, muzzle=.26, neck=.20) + eyes(.08, .24, -.20) + brow(.32, .12, -.12) + [
        ("skull", (.16, .0, .04)), ("move", (6.6, -4.0, -4.0), (3.4, 3.6, 4.4), (1.15, -.15, .3)), ("move", (4.6, -7.4, -3.8), (3.4, 3.2, 4.4), (.60, -.10, .1)), ("grow", (0, -5.4, 3.0), (3.8, 3.6, 3.6), (.26, .18, .0)), ("move", (0, -4.6, 4.2), (3.6, 3.8, 3.4), (0, .15, -.85)), ("grow", (0, -4.0, 4.2), (2.2, 1.4, 2.2), (.18, -.08, .0)), ("move", (0, 4.6, -.6), (5.0, 3.0, 3.4), (0, -.45, -.85)),
        ("move", (3.3, -6.3, 1.8), (1.6, 1.2, 2.0), (.30, .50, .0)), ("grow", (3.5, -.1, .0), (2.4, 1.5, 2.4), (-.08, -.04, .0)), ("move", (0, -8.7, 3.8), (3.4, 1.9, 2.4), (0, .50, -1.15)), ("neck", .10), ("ear", dict(long=-.30, wide=-.04, out=12, apart=.95, up=-.55, round=.9))], tufts=(1., 1.2, .5)),
    # A puma: a long level profile, a small high head on a long neck, and one brow that knows better.
    "fen_m_5": fen("Nobody knows where from, about 40", "Furtive", ("Bark", "points", None, "Blue"), nose=(.215, .150, .140), gaze=(.20, .0), shape=man(corner=(5.4, -4.4, -5.6), reach=(2.7, 2.4, 3.8), jaw=1.05, drop=.10, edge=.60, chin=.10, long=.95, muzzle=.0, neck=.14) + [
        ("skull", (-.10, -.04, .06)), ("move", (6.0, -2.4, -4.2), (3.2, 3.2, 4.4), (-.75, .05, .0)), ("move", (0, -4.4, 4.2), (3.4, 3.6, 3.8), (0, -.55, 1.75)), ("move", (0, 4.8, -1.0), (5.0, 2.8, 3.6), (0, -.45, -.40)), ("grow", (0, -3.6, 3.2), (3.4, 4.0, 3.4), (-.20, .04, .0)), ("move", (3.5, .0, .0), (2.4, 1.8, 2.4), (-.28, .0, .10)),
        ("line", [(3.2, -1.9, .7), (5.0, -1.5, -.8), (6.8, -.8, -3.4)], .8, .42), ("move", (5.2, .35, -.8), (1.5, 1.1, 1.8), (.08, .30, .0)), ("one", 1, ("move", (3.8, 1.8, .2), (2.0, .9, 1.6), (0, .38, .05))),
        ("grow", (3.5, -.1, .0), (2.2, 1.3, 2.4), (.02, -.14, .0)), ("neck", -.12), ("ear", dict(long=-.02, wide=-.18, out=-6, ahead=-6))]),

    # The second three of each, 2 January.
    # Wrapped in her own cloud: a flat round face sunk in long white fur, a button of a nose, and cream only, please.
    "fen_f_6": fen("A perfumer's daughter, about 24", "Coddled", ("Snow", "points", "Bark", "Blue"), SOFT + eyes(.20, .10, -.24) + brow(.18, .22, -.06) + [
        ("skull", (.06, -.03, .02)), ("move", (0, -4.6, 4.2), (3.8, 3.6, 3.6), (0, .55, -2.35)), ("grow", (0, -4.0, 3.6), (2.6, 2.0, 2.8), (-.10, -.14, .0)), ("move", (0, -2.4, 4.0), (2.2, 1.6, 2.2), (0, .55, -.45)), ("grow", (1.4, -5.3, 2.6), (3.0, 1.9, 3.0), (.22, .04, .0)),
        ("move", (6.2, -3.6, -3.8), (3.2, 3.2, 4.0), (.75, -.10, .25)), ("move", (4.4, -6.8, -2.6), (3.0, 2.4, 3.6), (.25, -.10, .15)), ("move", (0, -8.3, 2.6), (2.8, 1.8, 2.6), (0, .55, .10)), ("grow", (3.5, -.1, .0), (2.4, 1.9, 2.4), (.16, .22, .04)), ("move", (0, 4.6, -.8), (5.0, 3.0, 3.6), (0, .25, .35)),
        ("move", (3.2, -6.3, 1.8), (1.4, 1.1, 1.8), (.05, -.12, .0)), ("neck", .12), ("ear", dict(long=-.26, wide=.02, out=14, apart=.55, up=-.35, round=.35))], nose=(.62, .37, .34), inner=(.74, .54, .48), pupil=(.48, .52), iris=1.06, lid=.04, tufts=(1.7, 1.5, 1.1)),
    # A tigress and the captain of something: a broad low brow, a heavy bridge, and both eyes on you.
    "fen_f_7": fen("From the cane brakes, about 35", "Fierce", ("Ember", "tiger", "Ink", "Gold"), SOFT + eyes(-.06, .06, .34) + brow(-.34, -.10, .26) + [
        ("skull", (.06, -.02, .03)), ("grow", (0, -2.4, 3.2), (2.8, 3.2, 3.2), (.22, .0, .05)), ("line", [(0, .6, 2.1), (0, -1.6, 3.8)], 1.1, .30), ("grow", (0, -5.2, 2.8), (3.4, 2.6, 3.4), (.14, .04, .06)), ("grow", (0, -3.7, 4.2), (2.0, 1.6, 2.2), (.22, .04, .0)),
        ("line", [(3.2, -2.0, .8), (5.0, -1.6, -.8), (6.8, -.9, -3.5)], .9, .40), ("move", (5.0, -5.8, -3.8), (3.0, 2.6, 4.0), (.30, .0, .10)), ("move", (0, -8.2, 2.8), (3.0, 1.8, 2.6), (0, -.15, .35)), ("line", [(1.3, 1.25, .5), (2.8, 1.8, .3), (4.6, 1.9, -.8)], .8, .20),
        ("move", (3.2, -6.3, 1.8), (1.4, 1.1, 1.8), (.05, -.28, .0)), ("neck", .06), ("ear", dict(long=-.16, wide=.04, out=8, round=.55))], nose=(.58, .31, .25), inner=(.68, .47, .38), pupil=(.28, .46), iris=1.08, lid=.14, whiskers=(1.1, .0), tufts=(1.25, 1.1, .8)),
    # A black panther from the wet woods: sleek, small-eared and soundless, and already behind you.
    "fen_f_8": fen("From the wet woods, about 28", "Stealthy", ("Midnight", "plain", "Ink", "Lime"), SOFT + eyes(-.14, .12, .30) + brow(-.08, -.06, .24) + [
        ("skull", (-.07, -.03, .05)), ("move", (5.8, -2.6, -4.0), (3.4, 3.6, 4.6), (-.45, .05, .0)), ("move", (4.6, -6.0, -3.6), (3.0, 2.6, 4.0), (-.50, .15, .0)), ("line", [(3.2, -1.9, .7), (5.0, -1.5, -.8), (6.8, -.8, -3.4)], .9, .46), ("line", [(3.2, -3.6, 1.2), (5.0, -3.9, -.8), (6.4, -4.0, -3.2)], 1.1, -.35),
        ("grow", (0, -5.0, 2.8), (3.6, 3.2, 3.6), (-.10, -.04, .0)), ("move", (0, -4.6, 4.2), (3.4, 3.6, 3.8), (0, .10, .35)), ("grow", (0, -3.7, 4.2), (2.0, 1.5, 2.2), (.10, .0, .0)), ("move", (0, -8.2, 2.6), (2.8, 1.8, 2.6), (0, .30, .20)), ("move", (0, 4.8, -1.0), (5.0, 2.8, 3.4), (0, -.40, -.30)),
        ("one", 1, ("move", (3.2, -6.3, 1.8), (1.4, 1.1, 1.8), (.12, .26, .0))), ("neck", -.06), ("ear", dict(long=-.20, wide=-.06, out=4, round=.75, apart=.20))], nose=(.30, .19, .18), inner=(.46, .34, .33), pupil=(.24, .48), iris=1.12, lid=.20, whiskers=(1.05, .05), tufts=(.8, .8, .5)),

    # Nobody's cat and everybody's: a ginger tom with a torn ear, a thick neck and a fish behind his back.
    "fen_m_6": fen("A harbour stray, about 30", "Rakish", ("Apricot", "tiger", "Rust", "Green"), nose=(.64, .38, .33), inner=(.74, .51, .43), pupil=(.44, .50), shape=man(corner=(5.8, -5.2, -4.4), reach=(3.2, 2.8, 4.4), jaw=1.05, drop=.05, edge=.55, chin=.24, long=.05, muzzle=.16, brow=.30, neck=.20) + eyes(.20, .22, -.10) + brow(.12, .20, .06) + [
        ("one", 1, m) for m in brow(.10, .36, .22)] + [("skull", (.05, -.03, .0)), ("move", (0, -4.7, 4.0), (3.5, 3.4, 3.5), (0, .30, -1.45)), ("grow", (1.4, -5.3, 2.8), (3.2, 1.9, 3.0), (.10, .04, .0)), ("move", (6.2, -3.8, -3.6), (3.0, 2.8, 3.8), (.55, .0, .20)),
        ("move", (3.2, -6.3, 1.8), (1.5, 1.2, 1.9), (.14, .30, .0)), ("one", -1, ("move", (3.2, -6.3, 1.8), (1.5, 1.2, 1.9), (.14, .34, .0))), ("grow", (3.5, -.1, .0), (2.3, 1.6, 2.4), (.06, .10, .0)), ("ear", dict(long=-.08, wide=.02, out=6)), ("nick", 1, .62, 1, 1.4, 1.35)], whiskers=(1.1, .0), tufts=(1.0, .9, .7)),
    # A lion past his roaring years, mane and all. He sat down here once, and it became his chair.
    "fen_m_7": fen("From the yellow plains, about 58", "Leonine", ("Sand", "plain", "Bark", "Amber"), nose=(.46, .28, .235), inner=(.64, .47, .38), iris=1.02, pupil=(.30, .38), lid=.20, grey=.25, age=.45, whiskers=(1.0, .15), tufts=(1.9, 2.0, .6), shape=man(corner=(5.5, -6.0, -4.4), reach=(3.0, 2.6, 4.6), jaw=.90, drop=.15, edge=.70, chin=.50, long=.95, muzzle=.24, brow=.62, neck=.24) + eyes(-.06, .10, -.10) + brow(-.10, .0, -.06) + [
        ("skull", (.04, .03, .05)), ("grow", (0, -2.2, 3.2), (2.9, 3.6, 3.2), (.26, .06, .06)), ("line", [(0, .8, 2.0), (0, -1.6, 3.8)], 1.3, .36), ("move", (0, -4.5, 4.2), (3.4, 3.6, 3.6), (0, -.45, .85)), ("grow", (0, -3.7, 4.3), (2.1, 1.6, 2.2), (.28, .08, .0)), ("line", [(3.4, -3.4, 1.3), (5.2, -3.9, -.8), (6.6, -4.0, -3.4)], 1.1, -.38),
        ("move", (0, 4.8, -1.0), (5.0, 2.8, 3.6), (0, -.25, -.20)), ("ear", dict(long=-.32, wide=-.02, out=13, apart=.70, up=-.55, round=.95))]),
    # Blue-grey, close-furred and brushed to a shine, with copper eyes and an opinion of your boots.
    "fen_m_8": fen("A tailor's model, about 26", "Dapper", ("Rain", "plain", "Ink", "Copper"), nose=(.30, .235, .25), inner=(.54, .44, .44), iris=1.16, pupil=(.36, .48), lid=.10, whiskers=(.9, -.05), tufts=(.7, .7, .6), shape=man(corner=(5.5, -4.8, -4.8), reach=(2.9, 2.4, 4.2), jaw=.80, drop=.05, edge=.55, chin=.16, long=.20, muzzle=.06, brow=.36, neck=.12) + eyes(.04, .06, .16) + brow(-.04, .16, .22) + [
        ("skull", (-.05, .03, .02)), ("grow", (0, -5.0, 2.8), (3.5, 3.1, 3.5), (-.10, .0, .0)), ("move", (0, -4.6, 4.1), (3.4, 3.4, 3.6), (0, .20, -.45)), ("line", [(3.2, -2.0, .8), (5.0, -1.6, -.8), (6.8, -.9, -3.5)], .9, .30), ("line", [(3.4, -3.8, 1.2), (5.0, -4.2, -.8), (6.4, -4.2, -3.2)], 1.0, -.25),
        ("grow", (3.5, -.1, .0), (2.3, 1.6, 2.4), (.10, .10, .0)), ("one", 1, ("move", (3.2, 2.1, .3), (1.8, 1.0, 1.6), (0, .22, .04))), ("one", -1, ("move", (3.2, -6.3, 1.8), (1.4, 1.1, 1.8), (.10, .28, .0))), ("neck", -.04), ("ear", dict(long=.06, wide=.02, out=0, round=.12, twist=2))]),
}
