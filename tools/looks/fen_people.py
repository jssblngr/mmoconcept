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
    "fen_f_1": fen("The woman of the painting, about 30", "Regal", ("Barley", "rosettes", None, "Gold"), rings=("garnet", "garnet"), nose=(.50, .30, .235), inner=(.62, .43, .33), iris=1.12, pupil=(.48, .52), lid=.16,
                   own=((.205, .145, .100), (.615, .430, .245), (.830, .710, .560), (.50, .385, .165))),
}
