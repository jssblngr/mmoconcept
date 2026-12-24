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
    ("move", (4.7, -6.9, -4.0), (2.3, 1.9, 3.4), (1.35, -.55, .25)),                    # the corner of the jaw, out and down
    ("grow", (3.6, -7.2, -1.6), (3.4, 2.2, 3.6), (.16, .10, .0)),
    ("move", (7.0, -1.6, -5.0), (2.4, 2.2, 3.6), (-.15, .0, .0)),                       # not the cheeks: they stay, so that the jaw is what is wide
    ("grow", (0, -8.2, 2.4), (3.4, 2.1, 2.8), (.34, .16, .08)), ("move", (0, -8.6, 3.0), (3.0, 1.6, 2.4), (0, -.35, .25)),          # a square chin
    ("grow", (1.4, -5.2, 2.8), (3.2, 2.0, 3.0), (.24, .08, .08)), ("grow", (0, -2.4, 3.6), (2.8, 3.0, 3.0), (.26, .0, .05)),        # muzzle and bridge
    ("line", [(1.1, 1.35, .5), (2.8, 1.9, .3), (4.6, 1.8, -.8), (5.9, 1.1, -2.2)], .95, .50),                                       # brow
    ("grow", (3.5, -.1, .0), (2.3, 1.3, 2.4), (-.05, -.17, .0)), ("neck", .20), ("grow", (0, -9.5, -8.5), (7, 3.0, 6.5), (.12, .0, .05)),
]

PEOPLE = {
    # The woman of the painting: level eyes, a straight broad bridge, a mouth that has just been polite to you.
    "fen_f_1": fen("The woman of the painting, about 30", "Regal", ("Barley", "rosettes", None, "Gold"), rings=("garnet", "garnet"), nose=(.50, .30, .235), inner=(.62, .43, .33), iris=1.17, pupil=(.40, .45), lid=.14,
                   own=((.205, .145, .100), (.615, .430, .245), (.830, .745, .640), (.50, .385, .165))),
    # The rest are bones only so far: rough shapes to choose between, their coats a first thought.
    # Not yet grown into her ears: a small short face, great round eyes, a pointed chin, sand cat and serval.
    "fen_f_2": fen("Not yet 20, from the dunes", "Nimble", ("Sand", "spots", None, "Green"), [
        ("skull", (-.05, .0, -.05)), ("grow", (0, -5.0, 2.6), (3.6, 3.2, 3.4), (-.20, -.08, -.12)), ("move", (0, -4.6, 4.2), (3.0, 2.6, 3.0), (0, .35, -.85)), ("move", (0, -8.4, 2.6), (2.8, 1.8, 2.6), (0, .75, -.45)),
        ("move", (5.0, -6.2, -4.0), (3.0, 2.6, 4.0), (-.85, .45, .0)), ("grow", (3.5, -.1, .0), (2.4, 1.9, 2.4), (.20, .34, .06)), ("move", (3.5, .0, .0), (2.4, 1.9, 2.6), (.18, .05, .10)),
        ("neck", -.12), ("ear", dict(long=.24, wide=.22, out=9, twist=6, apart=.15))]),
    # Past seventy: hollow temples, a bitten ear, a long sagging ruff, a lynx's tufts, and every opinion she ever had.
    "fen_f_3": fen("From the snow line, past 70", "Venerable", ("Rain", "smoke", None, "Ice"), [
        ("line", [(5.9, 2.9, -3.0), (6.9, 1.8, -5.6)], 1.7, -.70), ("line", [(3.2, -3.4, 1.3), (5.0, -3.9, -.8), (6.4, -4.2, -3.4)], 1.0, -.60), ("line", [(3.0, -2.2, .8), (4.9, -1.8, -.8), (6.8, -1.1, -3.6)], .8, .34),
        ("line", [(1.2, 1.35, .5), (2.8, 1.9, .3), (4.6, 1.8, -.8)], .7, .26), ("move", (3.6, .75, .2), (1.9, .55, 1.6), (0, -.34, .05)), ("move", (5.4, -5.6, -4.6), (2.8, 2.6, 3.6), (.10, -.95, .0)), ("move", (6.8, -3.2, -6.2), (2.2, 2.6, 2.6), (.55, -.35, .0)),
        ("line", [(2.2, -1.4, 1.4), (3.2, -1.65, .8), (4.4, -1.4, .0)], .40, -.18), ("move", (3.2, -6.4, 1.8), (1.4, 1.2, 1.8), (.1, -.45, .0)), ("grow", (0, -3.8, 4.4), (2.0, 1.6, 2.2), (.12, .08, .06)),
        ("neck", -.06), ("ear", dict(long=-.04, wide=-.04, out=12, ahead=-5)), ("nick", -1, .55, 1, 1.3, 1.25)], grey=.8, age=1., tufts=(1.6, 1.3, 2.2), nose=(.42, .27, .23)),
    # Broad, round and well fed: small ears set wide apart, a wide flat nose, and glad to see you.
    "fen_f_4": fen("An innkeeper, about 45", "Bountiful", ("Cream", "patches", "Rust", "Copper"), [
        ("skull", (.12, -.02, .02)), ("grow", (4.8, -3.4, -4.4), (4.4, 4.2, 5.0), (.0, .05, .0)), ("move", (6.4, -3.6, -3.6), (3.2, 3.0, 4.0), (1.15, -.10, .35)), ("move", (3.6, -8.0, -1.6), (3.4, 2.0, 3.6), (.55, -.45, .15)),
        ("grow", (0, -4.0, 4.0), (2.6, 2.0, 2.6), (.30, -.04, -.04)), ("move", (0, -4.4, 4.4), (3.0, 3.0, 3.0), (0, .10, -.75)), ("grow", (1.4, -5.3, 2.8), (3.2, 2.0, 3.2), (.22, .06, .0)),
        ("move", (3.2, -6.3, 1.8), (1.5, 1.2, 2.0), (.30, .42, -.05)), ("move", (3.5, -.1, .0), (2.4, 1.6, 2.4), (.34, .0, .0)), ("neck", .16), ("ear", dict(long=-.24, wide=-.04, out=11, apart=.75, up=-.45, round=.6))], tufts=(1.4, 1., .6)),
    # Long, lean and dry: a narrow wedge of a face, eyes set aslant, a caracal's tall black ears.
    "fen_f_5": fen("From the red hills, about 40", "Sardonic", ("Cinnamon", "plain", "Ink", "Lime"), [
        ("skull", (-.10, .03, .03)), ("move", (5.8, -2.6, -4.0), (3.4, 3.6, 4.6), (-.95, .10, .0)), ("move", (4.4, -6.2, -3.6), (3.0, 2.6, 4.0), (-.80, .10, .0)), ("line", [(3.2, -1.9, .7), (5.0, -1.5, -.8), (6.8, -.8, -3.4)], .8, .40),
        ("grow", (0, -5.0, 2.8), (3.6, 3.4, 3.6), (-.18, .10, .10)), ("move", (0, -4.2, 4.6), (2.8, 3.0, 3.0), (0, -.65, .75)), ("move", (0, -8.0, 2.8), (3.0, 2.0, 2.6), (0, -.70, .35)),
        ("move", (5.2, .35, -.8), (1.5, 1.2, 1.8), (.10, .48, .0)), ("move", (3.6, .65, .2), (1.8, .5, 1.6), (0, -.20, .0)), ("grow", (3.5, -.1, .0), (2.2, 1.4, 2.4), (.04, -.12, .0)),
        ("one", 1, ("move", (3.2, -6.3, 1.8), (1.4, 1.1, 1.8), (.15, .38, .0))), ("neck", -.10), ("ear", dict(long=.30, wide=-.14, out=-5, ahead=4))], tufts=(1., 1., 2.6)),

    # The man of the painting: a tiger's stripes, green eyes half shut, in no hurry at all.
    "fen_m_1": fen("The man of the painting, about 35", "Unhurried", ("Russet", "tiger", None, "Green"), MAN + [("move", (3.6, .7, .2), (1.9, .5, 1.6), (0, -.18, .0)), ("ear", dict(long=-.08, wide=.02))]),
    # All ears, neck and elbows: a serval of nineteen, with a jaw he has only just been given.
    "fen_m_2": fen("From the tall grass, 19", "Eager", ("Barley", "spots", None, "Hazel"), MAN + [
        ("skull", (-.08, .02, .0)), ("move", (5.0, -5.8, -4.2), (3.2, 3.0, 4.2), (-.55, .15, .0)), ("grow", (0, -5.0, 2.6), (3.4, 3.0, 3.4), (-.14, .0, .0)), ("grow", (3.5, -.1, .0), (2.3, 1.7, 2.4), (.12, .28, .0)),
        ("line", [(1.2, 1.4, .5), (2.8, 1.95, .3), (4.6, 1.85, -.8)], .95, -.30), ("neck", -.18), ("ear", dict(long=.36, wide=.20, out=-3, twist=-4, up=.2))]),
    # A snow leopard who has been hit by most things: a flat broken nose, one ear hanging, no wish to discuss it.
    "fen_m_3": fen("A mountain guide, past 70", "Dour", ("Snow", "rosettes", "Bark", "Pearl"), MAN + [
        ("line", [(6.0, 2.8, -3.0), (7.0, 1.7, -5.6)], 1.7, -.70), ("line", [(3.4, -3.4, 1.3), (5.2, -3.9, -.8), (6.6, -4.0, -3.4)], 1.0, -.55), ("line", [(1.2, 1.35, .5), (2.8, 1.9, .3), (4.6, 1.8, -.8)], .8, .35),
        ("move", (3.6, .8, .2), (1.9, .55, 1.6), (0, -.40, .05)), ("one", 1, ("move", (.4, -2.2, 4.2), (1.5, 1.5, 1.8), (.45, .0, -.15))), ("one", -1, ("move", (.4, -2.2, 4.2), (1.5, 1.5, 1.8), (-.45, .0, .05))),
        ("move", (6.0, -6.8, -5.2), (2.6, 2.4, 3.2), (.45, -1.0, .0)), ("move", (3.2, -6.4, 1.8), (1.5, 1.2, 1.8), (.10, -.55, .0)), ("ear", dict(long=-.22, wide=.0, out=10, round=.35)), ("fold", 1, .50, 100)],
        grey=.7, age=1., tufts=(1.7, 1.3, .8)),
    # A jaguar of a man, as wide as he is deep, with a small ear at each corner and a slow warm smile.
    "fen_m_4": fen("A ferryman, about 50", "Burly", ("Ember", "rosettes", None, "Gold"), MAN + [
        ("skull", (.16, .0, .04)), ("move", (6.6, -4.0, -4.0), (3.4, 3.6, 4.4), (1.15, -.15, .3)), ("move", (4.6, -7.4, -3.4), (3.0, 2.2, 3.8), (.65, -.55, .2)), ("grow", (0, -4.6, 3.4), (3.6, 3.0, 3.4), (.24, .06, .08)),
        ("move", (3.3, -6.3, 1.8), (1.6, 1.2, 2.0), (.30, .50, .0)), ("grow", (3.5, -.1, .0), (2.4, 1.5, 2.4), (-.08, -.04, .0)), ("move", (0, -8.9, 3.6), (3.2, 1.7, 2.2), (0, .55, -.85)), ("neck", .10), ("ear", dict(long=-.30, wide=-.04, out=12, apart=.95, up=-.55, round=.9))], tufts=(1.3, 1.2, .5)),
    # A puma: a long level profile, a small high head on a long neck, and one brow that knows better.
    "fen_m_5": fen("Nobody knows where from, about 40", "Furtive", ("Slate", "points", "Ink", "Amber"), MAN + [
        ("skull", (-.10, -.04, .06)), ("move", (6.0, -2.4, -4.2), (3.2, 3.2, 4.4), (-.75, .05, .0)), ("move", (0, -3.8, 4.6), (3.0, 3.4, 3.2), (0, -.35, 1.0)), ("grow", (0, -2.0, 3.0), (2.4, 3.2, 3.0), (-.18, .0, .0)),
        ("line", [(3.2, -1.9, .7), (5.0, -1.5, -.8), (6.8, -.8, -3.4)], .8, .42), ("move", (5.2, .35, -.8), (1.5, 1.1, 1.8), (.08, .30, .0)), ("one", 1, ("move", (3.8, 1.8, .2), (2.0, .9, 1.6), (0, .38, .05))),
        ("grow", (3.5, -.1, .0), (2.2, 1.3, 2.4), (.02, -.14, .0)), ("neck", -.12), ("ear", dict(long=-.02, wide=-.18, out=-6, ahead=-6))]),
}
