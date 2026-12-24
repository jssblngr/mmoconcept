"""The Frosk man (his files keep the old id): what the figure needs, and his five faces. How these are made:
docs/art/looks/faces/README.md, "The Frosk"."""
import importlib.util
from pathlib import Path

import numpy as np

import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from frosk_shape import BULL, COMMON, HORNED, vary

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
    title="the Frosk man",
    at=(.0, 1.198, -.084), size=1.46,
    neck=(.006, -.008, .09),
    rest={"Chest": (0, .7031, .0024), "Head": (0, 1.0917, -.0982)},
    # Down inside the hood behind and at the sides, which stands well off from his neck, and on to the linen in front.
    # Down inside the hood behind, which stands well off from his neck; at the sides and in front it fills the collar.
    foot=((0, 1.112, .064, .45), (45, 1.115, .076, .45), (90, 1.100, .092, .42), (120, 1.058, .090, .15), (150, 1.012, .078, 0), (180, .982, .066, 0)),
    meet=(72, 100), most=(.0, .016), spread=(80, 105), deep=[(150, 190), (-190, -150)],
    follow=1.17,
    cut=cut, scraps=.97, top=1.17, tall=1.44,
)

# A man's bones, whatever his kind: a broad heavy jaw, a thick neck, an eardrum as large as his eye.
HIM = dict(neck=[(2, -2.8, 8.4, 7.4), (-4, -3.4, 8.0, 7.6), (-8, -4.3, 6.9, 6.8), (-12, -4.7, 6.2, 6.0), (-16, -4.8, 5.5, 5.3)], drum=dict(at=(2.0, -4.8), r=2.6), nape=5.5)

PEOPLE = {
    # His eyes look two ways. The creator adores that, 24 December: exactly one of the ten has it.
    1: dict(who="A bullfrog, about 20", form=vary(vary(BULL, **HIM), eye=dict(r=3.9, at=(7.2, 7.1, 1.9), high=0, low=2, wide=74)), gazes={1: (47, -13), -1: (9, 21)}, age=.1, smile=.7, lift=.2, seed=11,
            hide="Mossy stone", pattern="Speckles", eyes="Copper", comes={}),
    # A wall with opinions.
    2: dict(who="A bullfrog, about 50", form=vary(vary(BULL, **HIM), wide=14.8, long=10.0, back=9.2, deep=7.2, chin=5.3, high=5.1, blunt=2.6, cheek=1.6, mouth=dict(arch=-.6, sag=.15, peak=.40),
                                             eye=dict(at=(7.6, 6.0, 1.9), high=30, low=10, tilt=10, lid=.80, r=3.35, gaze=(30, 5))), age=.5, smile=0, seed=12,
            hide="Storm", pattern="Bands", eyes="Ruby", comes={}),
    # Long, lean, and up to something.
    3: dict(who="A common frog, about 30", form=vary(vary(COMMON, **HIM), wide=9.9, long=12.8, back=8.2, high=5.6, tip=3.3, deep=3.9, chin=2.5, blunt=1.95, drum=dict(r=2.2),
                                             mouth=dict(arch=2.4, sag=.15, peak=-.40), eye=dict(high=31, low=24, tilt=3, gaze=(38, 0))), age=.3, smile=.8, lift=-.55, seed=13,
            hide="Duckweed", pattern="Stripe", mark="Bark", eyes="Gold", comes={}),
    # So old that the green has gone out of him.
    4: dict(who="A common frog, past 90", form=vary(vary(COMMON, **HIM), wide=10.8, long=11.2, high=5.4, deep=4.4, drum=dict(r=2.4), mouth=dict(arch=1.0, sag=.35, peak=-.10),
                                             eye=dict(high=33, low=16, tilt=-12, lid=.90, r=3.3, gaze=(30, -5)), also=dict(grow=[((8.2, 3.4, -4.6), (2.4, 2.4, 2.6), -.7), ((3.4, 6.0, -1.0), (1.4, 1.2, 3.4), .35)])),
            age=1.0, smile=.3, seed=14, level=.84, hide="Chalk", pattern="Plain", eyes="Amber",
            scars=[((-3.4, 5.6, 7.6), (-6.6, 3.4, 6.6), .13), ((-4.6, 5.2, 7.4), (-5.6, 3.2, 7.4), .10), ((5.4, 6.4, -4.4), (8.2, 4.4, -5.6), .14)], comes={}),
    # As broad as a door, and as talkative.
    5: dict(who="A horned frog, about 45", form=vary(vary(HORNED, **HIM), drum=dict(r=1.9, at=(1.2, -5.6)), eye=dict(high=22, low=14, tilt=9, gaze=(32, -2)),
                                             # No points: two heavy blunt brows.
                                             also=dict(bars=[([(4.0, 9.7, 4.7), (6.4, 11.3, 3.9), (9.0, 11.3, 2.5), (10.9, 9.3, .2)], (.70, 1.20, 1.20, .60), .9)])),
            age=.45, smile=0, seed=15, bumps=1.0, size=1.7, hide="Newt", pattern="Blotches", eyes="Lime", comes={}),
}
