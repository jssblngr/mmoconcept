"""The Thoom woman: what the figure needs, and her five faces. How these are made: docs/art/looks/faces/README.md, "The Thoom".
A person here is not a mix of a human anatomy's controls: "form" changes the outline in thoom_shape.py, the rest what
thoom_skin.py sculpts and paints."""
from pathlib import Path

import sys

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from thoom_shape import BASE, vary


def hide(body):
    """How much of each of the figure's triangles is hide or crest, by the picture that says where each part is."""
    import cv2
    from lib import A, pm
    uv, _, _, tris, _, _ = pm.load(A / (body + ".glb"))
    look = cv2.imread(str(A / (body + "_look.png")), -1)[..., 1:3].max(2) / 255
    at = np.einsum("kc,tcu->tku", np.random.default_rng(0).dirichlet((1, 1, 1), 30), uv[tris]) % 1 * (look.shape[0] - 1)
    return (look[at[..., 1].astype(int), at[..., 0].astype(int)] > .5).mean(1)


def cut(c, tint, head):
    """Her head, crest and neck, eyes and teeth with them, down to the linen of her collar."""
    near = (c[:, 1] > 1.13) & (np.abs(c[:, 0]) < .2)
    # Shadowed neck that no mask had: olive, where linen is tan and the cape is blue.
    olive = (tint[:, 1] > .90 * tint[:, 0]) & (tint[:, 1] > 1.12 * tint[:, 2]) & (np.hypot(c[:, 0], c[:, 2]) < .085)
    return near & ((hide("thoom_f") > .3) | olive) | (head > .5) & (c[:, 1] > 1.26)


BODY = dict(
    title="the Thoom woman",
    at=(.002, 1.405, -.018),               # the middle of the worked head, on the figure
    neck=(.002, -.006, .045),              # the middle of the neck in the collar (x, z), and how thick it is
    rest={"Chest": (0, .8953, .0021), "Head": (0, 1.2284, .0082)},
    # Where her collar begins, measured where the painted neck met it: degrees round from the nape to the throat, height,
    # how far from the middle of the neck, and how much it follows the head there.
    foot=((0, 1.228, .044, .33), (45, 1.224, .044, .33), (90, 1.206, .047, .18), (125, 1.187, .048, .06), (155, 1.168, .050, 0), (180, 1.156, .056, 0)),
    deep=[(70, 155)],                      # where her collar stands off and one can look down past the neck
    spread=(95, 125),                      # and where, in front, the skin of her throat spreads out to the linen
    flare=.034,                            # from this high up her neck widens towards the linen
    follow=1.275,                          # from this height up the neck goes with the head alone
    cut=cut, scraps=1.13, top=1.26, tall=1.52,
)

# Her own proportions, as changes to the common head: a slim neck that starts under a round skull, soft rolls for lids, nostrils
# like slanted commas.
HER = dict(neck=[(4, -2.0, 4.8, 4.2), (-4, -1.9, 4.6, 4.2), (-9, -1.6, 3.9, 3.7), (-14, -1.3, 3.5, 3.5), (-18, -1.1, 3.75, 3.8), (-22, -.8, 4.3, 4.6), (-26, -.5, 4.7, 5.0), (-32, -.3, 5.0, 5.3)],
           nape=3.2, eye=dict(BASE["eye"], lid=.68), nostril=(1.95, -7.9, .78, .40), slant=32)

PEOPLE = {
    # Curious, and pleased about it. In the painting's own sage and olive, so her hands stay as they were painted.
    1: dict(who="The scholar of the painting", form=vary(HER, snout=1.10, tipped=.90, eye=dict(high=5, low=4, tilt=-3, loose=2.0)), age=.3, slack=.25, smile=.8, seed=1, scales=.8, warts=.10,
            painted="scholar", coat=((.345, .35, .15), (.585, .588, .390), (.80, .765, .555)), iris=(.47, .555, .12), part=.40, lift=.35, level=.97, comes=dict(hair=34)),
    # Hardly out of the egg: all eyes, a short nose turned up, and no idea of danger. A gecko among Thoom.
    2: dict(who="A pond girl, just 18", form=vary(HER, snout=.66, droop=-1.6, broad=1.06, tipped=1.22, deep=.86, hump=-.9, hump_at=12.5, jaw=.76, arch=1.1, skull=.90, thick=.76,
                                             eye=dict(r=5.45, at=(11.0, -1.7, 8.4), iris=46, wide=88, gaze=(17, 5))),
            age=.05, slack=.1, smile=.7, seed=2, scales=.45, creases=.55, warts=0, hide="Lagoon", pattern="Speckles", eyes="Gold", part=0, comes=dict(hair=33)),
    # Very old. The snout has sunk and hooks over the lower lip, the cheeks have fallen in, the lids are half down over bags and the
    # throat hangs. Her muzzle has gone white, as an old dog's does. She has read everything.
    3: dict(who="A keeper of tide tables, past 90", form=vary(HER, snout=1.10, droop=2.7, broad=.90, tipped=.84, deep=1.04, hump=1.0, hump_at=15, jaw=.90, hang=1.2, arch=-.8, skull=.96, thick=.92,
                                             eye=dict(r=4.5, at=(9.6, -1.9, 8.2), high=47, low=20, tilt=-9, wide=80, lid=.90, iris=39, gaze=(24, -6), loose=2.6),
                                             grow=[((0, -17.4, 5.6), (1.1, 3.0, 5.4), 2.3), ((10.0, -7.6, 8.2), (2.8, 1.3, 2.6), .85), ((6.6, -6.6, 12.4), (1.6, 2.2, 2.8), -.75),
                                                   ((8.4, 2.6, -.5), (2.2, 2.6, 3.0), -.7), ((5.4, -12.6, 11.5), (1.5, 1.6, 3.0), .6)]),
            age=1.0, slack=1.25, smile=.35, seed=3, scales=.9, creases=1.8, warts=.7, crust=.9, bite=1.15, level=.90, calm=.20, hide="Mossy stone", pattern="Dipped", mark="Bone", eyes="Amber", part=0, comes=dict(hair=31, tone=9)),
    # Broad and heavy, a mouth from ear to ear if she had ears. Feeds everybody.
    4: dict(who="A ferry cook, about 50", form=vary(HER, snout=.80, droop=.0, broad=1.34, tipped=1.50, deep=.90, jaw=1.30, hang=2.6, arch=2.3, flare=.8, skull=1.10, thick=1.45, blunt=1.2, even=True,
                                             eye=dict(r=4.6, at=(10.8, -.7, 8.2), high=16, low=36, tilt=-6, wide=82, iris=42, gaze=(20, 0)),
                                             grow=[((7.6, -10.2, 5.5), (2.8, 2.6, 3.6), 1.3), ((0, -16.4, 7.0), (4.5, 2.4, 5.0), 1.2)]),
            age=.5, slack=.7, smile=1.0, seed=4, scales=.8, warts=.5, hide="Newt", pattern="Rings", eyes="Lime", part=.62, comes=dict(hair=32, tone=1)),
    # Lean and long, narrow as a blade, looks down all of it at you. A monitor's head.
    5: dict(who="A pilot of the outer reefs, about 40", form=vary(HER, snout=1.20, droop=.9, broad=.72, tipped=.60, deep=.80, hump=.35, hump_at=12, jaw=.74, arch=-.2, skull=.84, thick=.96,
                                             eye=dict(r=4.2, at=(8.3, -1.0, 8.0), high=45, low=14, tilt=11, wide=82, iris=40, gaze=(24, -3)),
                                             grow=[((8.4, 3.6, 9.0), (2.2, 1.1, 3.2), .7)]),
            age=.35, slack=.2, smile=.15, seed=5, level=.92, calm=.14, scales=1.0, warts=.1, hide="Plum", pattern="Stripe", mark="Bone", eyes="Copper", part=0, comes=dict(hair=32, tone=5)),
}
