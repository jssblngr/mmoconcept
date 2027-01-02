"""The Frosk woman (her files keep the old id): what the figure needs, and her five faces. How these are made:
docs/art/looks/faces/README.md, "The Frosk". A person here is not a mix of a human anatomy's controls: "form" changes the outline
in frosk_shape.py, the rest what frosk_skin.py sculpts and paints."""
from pathlib import Path

import sys

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from frosk_shape import BULL, COMMON, HORNED, vary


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
    title="the Frosk woman",
    at=(.002, 1.284, -.024), size=1.26,    # the middle of the worked head, on the figure
    neck=(.002, -.006, .045),              # the middle of the neck in the collar (x, z), and how thick it is
    rest={"Chest": (0, .8953, .0021), "Head": (0, 1.2284, .0082)},
    # Where her collar begins, measured where the painted neck met it: degrees round from the nape to the throat, height,
    # how far from the middle of the neck, and how much it follows the head there.
    foot=((0, 1.228, .044, .33), (45, 1.224, .044, .33), (90, 1.206, .047, .18), (125, 1.187, .048, .06), (155, 1.168, .050, 0), (180, 1.156, .056, 0)),
    deep=[(70, 155)],                      # where her collar stands off and one can look down past the neck
    spread=(95, 125),                      # and where, in front, the skin of her throat spreads out to the linen
    still=.022,                            # so much above its end it stays with her chest, as her collar does
    flare=.030,                            # from this high up her neck widens towards the linen
    follow=1.262,                          # from this height up the neck goes with the head alone
    cut=cut, scraps=1.13, top=1.26, tall=1.44,
)

# A woman's bones, whatever her kind: a finer jaw, a slim neck, an eardrum smaller than her eye.
HER = dict(neck=[(2, -2.6, 4.6, 4.4), (-3, -2.2, 4.3, 4.2), (-6, -1.7, 3.8, 3.9), (-10, -1.45, 3.7, 4.2)], drum=dict(at=(2.0, -4.2), r=1.35))

PEOPLE = {
    # Clever, amused, and a step ahead of you.
    1: dict(who="A common frog, about 35", form=vary(vary(COMMON, **HER), eye=dict(high=12, low=10, tilt=-3, gaze=(27, 3))), age=.3, smile=.8, lift=.28, seed=1,
            hide="Mustard", pattern="Stripe", mark="Bark", eyes="Copper", comes={}),
    # Just let loose on the world: nearly all of her is eyes.
    2: dict(who="A common frog, just 18", form=vary(vary(COMMON, **HER), wide=9.9, long=10.2, back=8.0, high=5.7, deep=3.7, tip=3.6, mouth=dict(corner=-1.8, arch=1.7, peak=-.35),
                                             eye=dict(at=(6.2, 6.5, 2.0), r=4.0, high=0, low=6, gaze=(26, 5), wide=72)), age=.05, smile=.7, seed=2,
            hide="Cornflower", pattern="Speckles", mark="Ink", eyes="Gold", comes={}),
    # Used to being waited for.
    3: dict(who="A horned frog, past 60", form=vary(vary(HORNED, **HER), wide=13.6, long=10.2, high=7.4, deep=5.2, drum=dict(r=0), mouth=dict(arch=-.9, sag=.15, peak=.45),
                                             eye=dict(high=30, low=8, tilt=5, gaze=(30, -4))),
            age=.65, smile=.1, seed=3, bumps=.7, size=1.4, hide="Salamander", pattern="Blotches", eyes="Pearl", crown=32, comes={}),
    # Ready to be cross with you, and to share her dinner.
    4: dict(who="A horned frog, about 28", form=vary(vary(HORNED, **HER), wide=14.6, long=9.2, deep=5.8, drum=dict(r=0), eye=dict(r=3.3, high=5, low=14, tilt=-9, gaze=(28, 4))),
            age=.2, smile=0, seed=4, bumps=1.0, size=1.6, flecks=.55, hide="Poppy", pattern="Plain", eyes="Gold", crown=34, comes={}),
    # Has seen it all and slept through some of it.
    5: dict(who="A bullfrog, past 70", form=vary(vary(BULL, **HER), wide=12.6, high=5.5, deep=5.6, drum=dict(r=1.6), mouth=dict(arch=2.4, sag=.15, peak=-.55),
                                             eye=dict(high=34, low=22, tilt=-7, lid=.85, gaze=(28, -4))), age=.85, smile=.9, seed=5,
            hide="Persimmon", pattern="Dipped", mark="Rust", eyes="Amber", comes={}),
    # Can't keep a secret, or still, and is about to tell you why that is all right.
    6: dict(who="A bullfrog, about 22", form=vary(vary(BULL, **HER), wide=11.4, long=9.2, back=8.4, high=5.9, deep=5.0, tip=3.9, chin=3.0, drum=dict(r=1.5), mouth=dict(corner=-2.6, arch=2.7, sag=.15, peak=-.70),
                                             eye=dict(at=(6.9, 6.9, 1.9), r=3.9, high=6, low=18, tilt=-5, gaze=(25, 5))), age=.08, smile=1.0, lift=.25, seed=6,
            hide="Mint", pattern="Rings", mark="Teal", eyes="Ruby", comes={}),
    # Counts the spoons before you come, and again when you have gone.
    7: dict(who="A common frog, about 50", form=vary(vary(COMMON, **HER), wide=9.6, long=12.4, back=8.2, high=6.1, deep=4.0, tip=3.2, chin=2.5, blunt=1.9, mouth=dict(corner=-2.9, arch=.3, sag=.10, peak=.15),
                                             eye=dict(at=(5.5, 6.4, 2.0), r=3.35, high=30, low=14, tilt=-2, gaze=(33, -3))), age=.5, smile=0, seed=7,
            hide="Duckweed", pattern="Bands", mark="Ink", eyes="Lime", crown=31, comes={}),
    # Has fed half the delta from one pot, and will hear no more about it.
    8: dict(who="A horned frog, about 45", form=vary(vary(HORNED, **HER), wide=13.9, long=10.0, high=6.6, deep=6.2, chin=4.6, drum=dict(r=0), mouth=dict(corner=-2.6, arch=1.3, sag=.15, peak=-.25),
                                             eye=dict(r=3.2, high=16, low=20, tilt=-10, gaze=(29, 2))),
            age=.45, smile=.9, seed=8, bumps=.45, size=1.3, hide="Newt", pattern="Dipped", mark="Bark", eyes="Turquoise", crown=35, comes={}),
}
