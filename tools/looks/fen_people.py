"""Who the new Fen are: five women and five men, each a list of moves on the shared head (fen_shape.py) and the coat they came in.

What a person holds:
    who, name   for the boards, and one word for the mirror
    shape       the moves
    comes       coat, pattern, marking colour and eyes, by their names in game/data/guises.json (mark None: the coat's own)
    nose, inner the bare leather of the nose, and the skin inside the ears
    pupil       half its width and half its height, centimetres; iris: its radius
    lid         how far the upper lid's shadow falls over the eye
    whiskers    how long, and how far they droop; tufts: longer hair at cheek, chin and ear tip, as shares of the usual
    grey        a frosted muzzle and brows, 0 to 1; age: folds about the eyes and hollows, 0 to 1
    own         instead of a coat from the list: markings, coat, pale parts and eyes as (red, green, blue), for a face that
                goes with the figure as painted
    rings       the ear rings: "garnet" (as in the painting), "gold" or None, for the left ear and the right
"""


def fen(who, name, comes, shape=(), nose=(.60, .33, .27), inner=(.70, .47, .38), pupil=(.42, .47), iris=1.02, lid=0., whiskers=(1., 0.), tufts=(1., 1., 1.), grey=0., age=0.,
        rings=(None, None), light=1., own=None):
    return dict(locals())


# Creator direction, 24 December: "lets make the male fen's jaw wider, or some way to be able to visually differentiate
# between male and female". So every man starts from these bones, whatever else he is: a jaw as wide as his cheekbones, a
# square chin, a broad heavy muzzle and bridge, a brow that stands out over smaller eyes, and a thick neck.
MAN = [
    ("skull", (.02, .0, .10)),
    ("move", (5.6, -5.4, -4.6), (3.2, 2.6, 4.6), (.95, -.30, .05)), ("move", (4.6, -7.2, -3.4), (2.8, 1.8, 4.0), (.75, -.50, .10)),       # the corner of the jaw below the ear, and its edge
    ("grow", (0, -8.2, 2.4), (3.2, 2.0, 2.8), (.42, .14, .08)), ("move", (0, -8.6, 3.0), (3.0, 1.6, 2.4), (0, -.35, .25)),          # a square chin
    ("grow", (1.4, -5.4, 2.8), (3.2, 1.9, 3.0), (.20, .06, .06)), ("grow", (0, -2.6, 3.6), (2.8, 3.0, 3.0), (.20, .0, .05)),        # muzzle and bridge
    ("line", [(1.1, 1.05, .6), (2.8, 1.60, .4), (4.6, 1.60, -.6), (6.0, 1.0, -2.2)], 1.35, .52),                                     # brow
    ("grow", (3.5, -.15, .0), (2.4, 1.3, 2.4), (-.07, -.16, .0)), ("neck", .18), ("grow", (0, -9.5, -8.5), (7, 3.0, 6.5), (.10, .0, .05)),
]

PEOPLE = {
    # The woman of the painting: level eyes, a straight broad bridge, a mouth that has just been polite to you.
    "fen_f_1": fen("The woman of the painting, about 30", "Regal", ("Barley", "rosettes", None, "Gold"), rings=("garnet", "garnet"), nose=(.50, .30, .235), inner=(.62, .43, .33), iris=1.17, pupil=(.40, .45), lid=.14,
                   own=((.205, .145, .100), (.615, .430, .245), (.830, .745, .640), (.50, .385, .165))),
    # Not yet grown into her ears: a small short face, great round eyes, a pointed chin, sand cat and serval.
    "fen_f_2": fen("Not yet 20, from the dunes", "Nimble", ("Sand", "tiger", None, "Green"), [
        ("skull", (-.05, .0, -.05)), ("grow", (0, -5.0, 2.6), (3.6, 3.2, 3.4), (-.20, -.08, -.12)), ("move", (0, -4.9, 4.0), (3.6, 3.4, 3.6), (0, .45, -1.75)), ("move", (0, 4.6, -.8), (5.0, 3.0, 3.6), (0, .45, .55)), ("move", (0, -8.4, 2.6), (2.8, 1.8, 2.6), (0, .75, -.45)),
        ("move", (5.0, -6.2, -4.0), (3.0, 2.6, 4.0), (-.85, .45, .0)), ("grow", (3.5, -.1, .0), (2.4, 1.9, 2.4), (.20, .34, .06)), ("move", (3.5, .0, .0), (2.4, 1.9, 2.6), (.18, .05, .10)),
        ("neck", -.12), ("ear", dict(long=.24, wide=.22, out=9, twist=6, apart=.15))]),
    # Past seventy: hollow temples, a bitten ear, a long sagging ruff, a lynx's tufts, and every opinion she ever had.
    "fen_f_3": fen("From the snow line, past 70", "Venerable", ("Silver", "smoke", None, "Ice"), [
        ("line", [(5.9, 2.9, -3.0), (6.9, 1.8, -5.6)], 1.7, -.70), ("line", [(3.2, -3.4, 1.3), (5.0, -3.9, -.8), (6.4, -4.2, -3.4)], 1.0, -.60), ("line", [(3.0, -2.2, .8), (4.9, -1.8, -.8), (6.8, -1.1, -3.6)], .8, .34),
        ("line", [(1.2, 1.35, .5), (2.8, 1.9, .3), (4.6, 1.8, -.8)], .7, .26), ("move", (3.6, .75, .2), (1.9, .55, 1.6), (0, -.30, .05)), ("move", (5.2, .8, -.6), (1.5, 1.0, 1.8), (.05, -.42, .0)), ("line", [(2.4, -1.2, 1.4), (3.4, -1.75, .8), (4.7, -1.5, -.1)], .5, .16), ("line", [(1.5, .3, 1.5), (1.35, 1.6, 1.0), (1.2, 2.6, .6)], .35, -.18), ("move", (5.4, -5.6, -4.6), (2.8, 2.6, 3.6), (.10, -.95, .0)), ("move", (6.8, -3.2, -6.2), (2.2, 2.6, 2.6), (.55, -.35, .0)),
        ("line", [(2.2, -1.4, 1.4), (3.2, -1.65, .8), (4.4, -1.4, .0)], .40, -.18), ("move", (3.2, -6.4, 1.8), (1.4, 1.2, 1.8), (.1, -.45, .0)), ("grow", (0, -3.8, 4.4), (2.0, 1.6, 2.2), (.12, .08, .06)),
        ("line", [(0, -.6, 3.0), (0, -2.0, 4.2)], .9, .42), ("move", (0, -5.0, 4.4), (3.0, 2.2, 2.6), (0, -.35, .10)), ("move", (0, -8.0, 3.0), (3.0, 1.8, 2.4), (0, .10, .75)),
        ("neck", -.06), ("ear", dict(long=-.04, wide=-.04, out=12, ahead=-5)), ("nick", -1, .55, 1, 1.3, 1.25)], grey=.8, age=1., tufts=(1.6, 1.3, 2.2), nose=(.34, .245, .235), inner=(.58, .47, .45), pupil=(.34, .38), lid=.18, light=.80),
    # Broad, round and well fed: small ears set wide apart, a wide flat nose, and glad to see you.
    "fen_f_4": fen("An innkeeper, about 45", "Bountiful", ("Cream", "patches", "Rust", "Gold"), [
        ("skull", (.12, -.02, .02)), ("grow", (4.8, -3.4, -4.4), (4.4, 4.2, 5.0), (.0, .05, .0)), ("move", (6.4, -3.6, -3.6), (3.2, 3.0, 4.0), (1.15, -.10, .35)), ("move", (3.6, -8.0, -1.6), (3.4, 2.0, 3.6), (.55, -.45, .15)),
        ("grow", (0, -4.0, 4.0), (2.6, 2.0, 2.6), (.30, -.04, -.04)), ("move", (0, -4.6, 4.2), (3.6, 3.4, 3.4), (0, .20, -1.55)), ("grow", (1.4, -5.3, 2.8), (3.2, 2.0, 3.2), (.22, .06, .0)),
        ("move", (3.2, -6.3, 1.8), (1.5, 1.2, 2.0), (.30, .42, -.05)), ("move", (3.5, -.1, .0), (2.4, 1.6, 2.4), (.34, .0, .0)), ("neck", .16), ("ear", dict(long=-.24, wide=-.04, out=11, apart=.75, up=-.45, round=.6))], tufts=(1., 1., .6)),
    # Long, lean and dry: a narrow wedge of a face, eyes set aslant, a caracal's tall black ears.
    "fen_f_5": fen("From the red hills, about 40", "Sardonic", ("Cinnamon", "plain", "Bark", "Lime"), [
        ("skull", (-.10, .03, .03)), ("move", (5.8, -2.6, -4.0), (3.4, 3.6, 4.6), (-.95, .10, .0)), ("move", (4.4, -6.2, -3.6), (3.0, 2.6, 4.0), (-.80, .10, .0)), ("line", [(3.2, -1.9, .7), (5.0, -1.5, -.8), (6.8, -.8, -3.4)], .8, .40),
        ("grow", (0, -5.0, 2.8), (3.6, 3.4, 3.6), (-.18, .10, .10)), ("move", (0, -4.6, 4.2), (3.4, 3.6, 3.8), (0, -.75, 1.55)), ("move", (0, -8.2, 2.8), (3.0, 1.8, 2.6), (0, -.35, .15)),
        ("line", [(0, .4, 2.2), (0, -1.6, 3.9)], 1.1, .40), ("move", (0, 4.8, -1.0), (5.0, 2.8, 3.4), (0, -.35, -.55)),
        ("move", (5.2, .35, -.8), (1.5, 1.2, 1.8), (.10, .48, .0)), ("move", (3.6, .65, .2), (1.8, .5, 1.6), (0, -.20, .0)), ("grow", (3.5, -.1, .0), (2.2, 1.4, 2.4), (.04, -.12, .0)),
        ("one", 1, ("move", (3.2, -6.3, 1.8), (1.4, 1.1, 1.8), (.15, .38, .0))), ("neck", -.10), ("ear", dict(long=.30, wide=-.14, out=-5, ahead=4))], tufts=(1., 1., 2.6)),

    # The man of the painting: a tiger's stripes, green eyes half shut, in no hurry at all.
    "fen_m_1": fen("The man of the painting, about 35", "Unhurried", ("Russet", "tiger", None, "Green"), nose=(.42, .235, .17), inner=(.56, .39, .30), iris=1.12, pupil=(.27, .46), lid=.24, whiskers=(1.1, .1),
                   own=((.150, .112, .092), (.485, .300, .178), (.735, .620, .490), (.40, .46, .22)), shape=MAN + [
        ("skull", (-.05, .0, .02)), ("grow", (1.2, -6.0, 2.6), (3.6, 2.6, 3.4), (-.17, .0, .0)), ("line", [(3.4, -3.8, 1.3), (5.2, -4.2, -.8), (6.6, -4.2, -3.4)], 1.1, -.40), ("move", (3.6, .55, .2), (2.0, .5, 1.6), (0, -.08, .0)),
        ("line", [(3.0, -2.2, .8), (4.9, -1.8, -.8), (6.8, -1.1, -3.6)], .8, .22), ("ear", dict(long=-.17, wide=-.02, out=2, round=.30))]),
    # All ears, neck and elbows: a serval of nineteen, with a jaw he has only just been given.
    "fen_m_2": fen("From the tall grass, 19", "Gangly", ("Barley", "spots", "Bark", "Gold"), nose=(.44, .25, .20), shape=MAN + [
        ("skull", (-.08, .02, .0)), ("move", (5.0, -5.8, -4.2), (3.2, 3.0, 4.2), (-.55, .15, .0)), ("grow", (0, -5.0, 2.6), (3.4, 3.0, 3.4), (-.14, .0, .0)), ("move", (0, -4.9, 4.0), (3.4, 3.2, 3.4), (0, .25, -.90)), ("grow", (3.5, -.1, .0), (2.3, 1.7, 2.4), (.12, .28, .0)),
        ("line", [(1.2, 1.05, .6), (2.8, 1.60, .4), (4.6, 1.60, -.6)], .95, -.35), ("neck", -.18), ("ear", dict(long=.36, wide=.20, out=-3, twist=-4, up=.2))]),
    # A snow leopard who has been hit by most things: a flat broken nose, one ear hanging, no wish to discuss it.
    "fen_m_3": fen("A mountain guide, past 70", "Grim", ("Snow", "rosettes", "Ink", "Grey"), nose=(.42, .28, .27), inner=(.60, .48, .45), light=.90, shape=MAN + [
        ("line", [(6.0, 2.8, -3.0), (7.0, 1.7, -5.6)], 1.7, -.70), ("line", [(3.4, -3.4, 1.3), (5.2, -3.9, -.8), (6.6, -4.0, -3.4)], 1.0, -.55), ("line", [(1.2, 1.35, .5), (2.8, 1.9, .3), (4.6, 1.8, -.8)], 1.2, .30),
        ("move", (3.6, .8, .2), (1.9, .55, 1.6), (0, -.40, .05)), ("one", 1, ("move", (.4, -2.2, 4.2), (1.5, 1.5, 1.8), (.45, .0, -.15))), ("one", -1, ("move", (.4, -2.2, 4.2), (1.5, 1.5, 1.8), (-.45, .0, .05))),
        ("move", (0, -1.4, 3.8), (2.2, 1.2, 2.0), (0, -.10, -.75)), ("move", (0, -4.6, 4.6), (2.8, 2.0, 2.6), (0, -.25, -.55)), ("move", (0, -7.8, 3.0), (3.2, 2.0, 2.6), (0, .15, .70)),
        ("move", (6.0, -6.8, -5.2), (2.6, 2.4, 3.2), (.45, -1.0, .0)), ("move", (3.2, -6.4, 1.8), (1.5, 1.2, 1.8), (.10, -.55, .0)), ("ear", dict(long=-.22, wide=.0, out=10, round=.35)), ("fold", 1, .58, 125)],
        grey=.7, age=1., tufts=(1., 1.3, .8)),
    # A jaguar of a man, as wide as he is deep, with a small ear at each corner and a slow warm smile.
    "fen_m_4": fen("A ferryman, about 50", "Burly", ("Midnight", "shirtfront", None, "Amber"), nose=(.36, .215, .20), inner=(.50, .37, .35), shape=MAN + [
        ("skull", (.16, .0, .04)), ("move", (6.6, -4.0, -4.0), (3.4, 3.6, 4.4), (1.15, -.15, .3)), ("move", (4.6, -7.4, -3.4), (3.0, 2.2, 3.8), (.65, -.55, .2)), ("grow", (0, -5.4, 3.0), (3.8, 3.6, 3.6), (.22, .16, .02)), ("move", (0, 4.6, -.6), (5.0, 3.0, 3.4), (0, -.45, -.85)),
        ("move", (3.3, -6.3, 1.8), (1.6, 1.2, 2.0), (.30, .50, .0)), ("grow", (3.5, -.1, .0), (2.4, 1.5, 2.4), (-.08, -.04, .0)), ("move", (0, -8.9, 3.6), (3.2, 1.7, 2.2), (0, .55, -.85)), ("neck", .10), ("ear", dict(long=-.30, wide=-.04, out=12, apart=.95, up=-.55, round=.9))], tufts=(1., 1.2, .5)),
    # A puma: a long level profile, a small high head on a long neck, and one brow that knows better.
    "fen_m_5": fen("Nobody knows where from, about 40", "Furtive", ("Bark", "points", None, "Blue"), nose=(.215, .150, .140), shape=MAN + [
        ("skull", (-.10, -.04, .06)), ("move", (6.0, -2.4, -4.2), (3.2, 3.2, 4.4), (-.75, .05, .0)), ("move", (0, -4.4, 4.2), (3.4, 3.6, 3.8), (0, -.55, 1.75)), ("move", (0, 4.8, -1.0), (5.0, 2.8, 3.6), (0, -.45, -.40)), ("grow", (0, -2.0, 3.0), (2.4, 3.2, 3.0), (-.18, .0, .0)),
        ("line", [(3.2, -1.9, .7), (5.0, -1.5, -.8), (6.8, -.8, -3.4)], .8, .42), ("move", (5.2, .35, -.8), (1.5, 1.1, 1.8), (.08, .30, .0)), ("one", 1, ("move", (3.8, 1.8, .2), (2.0, .9, 1.6), (0, .38, .05))),
        ("grow", (3.5, -.1, .0), (2.2, 1.3, 2.4), (.02, -.14, .0)), ("neck", -.12), ("ear", dict(long=-.02, wide=-.18, out=-6, ahead=-6))]),
}
