"""The Thoom woman: what the figure needs, and her five faces. How these are made: docs/art/looks/faces/README.md, "The Thoom".
A person here is not a mix of a human anatomy's controls: "form" changes the outline in thoom_shape.py, the rest what
thoom_skin.py sculpts and paints."""
from pathlib import Path

import numpy as np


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
    follow=1.275,                          # from this height up the neck goes with the head alone
    cut=cut, scraps=1.13, top=1.26, tall=1.52,
)

PEOPLE = {
    # Curious, and pleased about it. In the painting's own sage and olive, so her hands stay as they were painted.
    1: dict(who="The scholar of the painting", form=dict(eye=dict(high=3, low=2, tilt=-2)), age=.3, slack=.25, smile=.8, seed=1, scales=.8, warts=.10,
            painted="scholar", coat=((.345, .35, .15), (.585, .588, .390), (.80, .765, .555)), iris=(.47, .555, .12), part=.52, lift=.35, level=.97, comes=dict(hair=32)),
}
