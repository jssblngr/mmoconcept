"""The Thoom man: what the figure needs, and his five faces. How these are made: docs/art/looks/faces/README.md, "The Thoom"."""
import importlib.util
from pathlib import Path

import numpy as np

import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from thoom_shape import BASE, vary

_spec = importlib.util.spec_from_file_location("people_thoom_f_", Path(__file__).with_name("thoom_f.py"))
_f = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_f)


def cut(c, tint, head):
    """His head and neck, down to the linen in his open hood."""
    # The rope edge of his hood stands off from the neck, and is tan or blue.
    off = np.hypot(c[:, 0] - .01, c[:, 2] - .005)
    wool = (tint[:, 1] < .845 * tint[:, 0]) | (tint[:, 2] > .78 * tint[:, 1])
    rope = (c[:, 1] < 1.185) & (c[:, 2] > -.085) & ((off > .083) & wool | (off > .135))
    near = (c[:, 1] > .97) & (np.abs(c[:, 0]) < .16)
    olive = (tint[:, 1] > .90 * tint[:, 0]) & (tint[:, 1] > 1.12 * tint[:, 2]) & (np.hypot(c[:, 0], c[:, 2] + .03) < .12)
    # Shards of shadowed neck on the linen's edge that neither has: yellower than any linen.
    g, y, r = tint[:, 1] / tint[:, 0], tint[:, 1] / tint[:, 2], np.hypot(c[:, 0] - .006, c[:, 2] + .008)
    low = (c[:, 1] > 1.02) & (c[:, 1] < 1.2) & ~rope
    olive |= low & (((c[:, 2] < 0) & (r < .126) & (g > .785) & (y > 1.48)) | ((r < .15) & (((g > .80) & (y > 1.62)) | ((g > .9) & (y > 1.2)))))
    # Eyes and teeth are no hide, and his hood follows his head a little: what is high, or far ahead, is he.
    return near & ((_f.hide("thoom_m") > .15) | olive & ~rope) | (head > .5) & ((c[:, 1] > 1.165) | (c[:, 2] < -.19)) & ~rope


BODY = dict(
    title="the Thoom man",
    at=(.0, 1.285, -.125), size=1.2,
    neck=(.006, -.008, .09),
    rest={"Chest": (0, .7031, .0024), "Head": (0, 1.0917, -.0982)},
    # Down inside the hood behind and at the sides, which stands well off from his neck, and on to the linen in front.
    # Down inside the hood behind, which stands well off from his neck; at the sides and in front it fills the collar.
    foot=((0, 1.112, .064, .45), (45, 1.115, .076, .45), (90, 1.100, .092, .42), (120, 1.058, .090, .15), (150, 1.012, .078, 0), (180, .982, .066, 0)),
    meet=(72, 100), most=(.0, .016), spread=(80, 105), deep=[(150, 190), (-190, -150)],
    follow=1.21,
    cut=cut, scraps=.97, top=1.17, tall=1.44,
)

# His own proportions, in 1.2 centimetres: a higher crown, a deep jaw, a thick neck that comes forward out of his hood.
MAN = dict(
 crown=[(-14, 9.0, 1.0, -5.0, 7.6), (-5, 10.0, .8, -6.0, 9.2), (2, 11.0, .2, -8, 9.8), (6, 10.0, -.6, -10.0, 9.4), (9.5, 7.6, -2.4, -11.0, 8.4),
        (13, 4.9, -5.0, -11.8, 7.4), (17, 2.4, -6.8, -12.8, 6.7), (21, .3, -7.8, -13.4, 5.9), (27, -1.5, -8.6, -13.8, 5.0)],
 back=(1.0, 9.0), tip=(18.2, 6.0),
 jaw=[(-6, -6, -9, -13, 6.0), (0, -6, -10.5, -17.4, 7.6), (5, -6.5, -11, -19.0, 7.8), (10, -8, -12, -19.6, 7.2), (14, -9, -12.8, -19.4, 6.3), (19, -10, -13.4, -18.4, 5.2), (25, -10.5, -13.8, -17.8, 4.4)],
 chin=(15.4, 6.2), hinge=(2.0, 8.0),
 neck=[(4, -2.0, 6.0, 5.6), (-3, -4.4, 6.9, 6.6), (-8, -7.0, 7.1, 7.3), (-13, -8.6, 7.6, 7.0), (-19, -9.2, 7.6, 6.8), (-26, -9.6, 6.8, 5.8)], shoulder=(-6.5, -20.6),
 mouth=[(27, -12.6), (23, -12.9), (20, -13.2), (17, -13.1), (14, -12.5), (12, -11.7), (10.4, -10.8), (9, -9.8)], corner=11.2,
 nostril=(2.35, -8.4, .92, .50),
 nape=4.0, slant=26, join=4.4, sack=(3.4, 2.2),
 eye=dict(BASE['eye'], at=(10.9, -.1, 8.3), r=4.95, lid=.85, wide=80, iris=39),
 grow=[((6.4, -3.4, 15.0), (1.7, 2.4, 3.0), -.6), ((3.2, 2.4, 15.0), (1.2, 1.4, 4.4), .28), ((8.2, -8.6, 7.6), (2.2, 1.8, 2.8), .5), ((0, -4.5, 22.4), (3.0, 2.8, 2.4), .3)],
)

PEOPLE = {
    1: dict(who="The sailor of the painting", form=vary(MAN, tipped=1.10, blunt=1.12, hump=.35, hump_at=17, eye=dict(high=24, low=14, tilt=-14, loose=2.0),
                                             grow=[((11.8, 4.5, 6.8), (3.4, 1.5, 3.2), .55)]), age=.5, slack=.35, neck_gap=2.5, smile=.6, seed=11, scales=.7, warts=.25,
            painted="sailor", coat=((.33, .30, .12), (.545, .572, .378), (.80, .74, .52)), iris=(.45, .52, .12), part=.34, lift=.45, comes={}),
    2: dict(who="A deckhand of 18 who has never been told no", form=vary(MAN, snout=.78, droop=-.9, broad=.92, tipped=1.10, deep=.86, hump=-.6, hump_at=13, jaw=.62, arch=.6, skull=.88, thick=.68,
                                             eye=dict(r=5.4, at=(11.9, .3, 8.6), iris=44, wide=88)),
            gazes={1: (6, 14), -1: (26, -8)}, age=.05, slack=.15, smile=.9, seed=12, scales=.5, creases=.55, warts=0, hide="Mustard", pattern="Bands", eyes="Turquoise", part=.5, comes=dict(hair=33, tone=10)),
    # Very old and weathered with it: sunk at the temples and cheeks, jowls, bags, sad lids, a dewlap, crusted all over like a hull.
    3: dict(who="A net mender, past 90", form=vary(MAN, snout=1.08, droop=2.7, broad=.96, tipped=.98, deep=1.08, hump=1.4, hump_at=15.5, jaw=.84, hang=2.4, arch=-1.5, skull=.95, thick=.84,
                                             eye=dict(r=4.35, at=(10.9, -.7, 8.2), high=50, low=23, tilt=-14, wide=78, lid=1.0, iris=40, gaze=(26, -7), loose=2.8),
                                             grow=[((0, -20.5, 8.0), (1.5, 3.2, 5.0), 2.6), ((7.0, -14.6, 9.0), (1.7, 2.8, 2.4), 1.5), ((11.4, -6.4, 8.2), (2.8, 1.3, 2.8), 1.0),
                                                   ((8.4, 3.6, -.5), (2.4, 2.8, 3.2), -.9), ((7.0, -6.8, 13.0), (1.7, 2.4, 3.0), -1.0), ((11.0, 5.2, 7.4), (3.2, 1.3, 3.0), .5)]),
            age=1.0, slack=1.4, smile=.2, seed=13, scales=1.1, creases=2.0, warts=1.6, crust=1.0, bite=1.15, level=.96, hide="Storm", pattern="Plain", eyes="Pearl", part=0, comes=dict(hair=31, tone=9)),
    4: dict(who="A harpooner built like a barrel, about 45", form=vary(MAN, snout=.76, droop=-.4, broad=1.32, tipped=1.52, deep=.92, jaw=1.34, hang=2.0, chin=1.3, arch=.5, flare=.6, skull=1.08, thick=1.18, blunt=1.25, even=True,
                                             eye=dict(r=4.5, at=(11.7, .7, 8.0), high=36, low=12, tilt=10, wide=80, iris=42),
                                             grow=[((8.8, -12.5, 6.5), (3.0, 3.2, 4.0), 1.5), ((0, -20.0, 8.0), (5.5, 2.8, 5.5), 1.4)]),
            age=.5, slack=.8, smile=.8, seed=14, scales=1.1, warts=.8, hide="Salamander", pattern="Blotches", eyes="Lime", part=.55, comes=dict(hair=32, tone=10)),
    5: dict(who="A card player, about 35", form=vary(MAN, snout=1.22, droop=.4, broad=.70, tipped=.62, deep=.76, jaw=.70, arch=.5, skull=.84, thick=.90,
                                             eye=dict(r=4.15, at=(9.4, .2, 8.2), high=42, low=31, tilt=4, wide=82, iris=41, gaze=(32, 2))),
            age=.3, slack=.3, smile=.7, seed=15, scales=.9, warts=.1, hide="Poppy", pattern="Stripe", mark="Ink", eyes="Gold", part=.18, lift=-.9, comes=dict(hair=34, tone=8)),
}
