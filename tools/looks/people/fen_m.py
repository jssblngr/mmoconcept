"""The Fen man: what the figure needs of a new head. His five faces are shaped in fen_people.py (see fen_f.py)."""
import numpy as np

from lib import A, pm


def cut(c, tint, head):
    """Everything with fur on it from the open collar up. Which dots are fur is known (masks.py)."""
    import cv2
    uv, _, _, tris, _, p = pm.load(A / "fen_m.glb")
    fur = cv2.imread(str(A / "fen_m_look.png"), -1)[..., 1] / 255.
    w = np.random.default_rng(0).dirichlet((1, 1, 1), 20)
    at = np.einsum("kc,tcu->tku", w, uv[tris])
    n = fur.shape[0]
    fur = fur[(at[..., 1] * n).astype(int) % n, (at[..., 0] * n).astype(int) % n].mean(1)
    gone = (head > .55) | (fur > .5) & (np.abs(c[:, 0]) < .13) & (c[:, 1] > 1.48)
    # His throat between the blue edges of the collar is as orange as the cape: traced from in front, in centimetres about
    # the eyes. And the figure is stopped up with a lid of cloth across the neck, which the new neck goes through.
    x, y, z = -(c[:, 0] - .0045) * 100, (c[:, 1] - 1.7215) * 100, -(c[:, 2] + .097) * 100
    vee = np.array([(-5.2, -14.4), (-4.1, -15.9), (-2.6, -17.3), (-1.0, -18.6), (.9, -19.85), (3.1, -19.85), (4.7, -18.7), (5.6, -17.0), (6.1, -15.3), (6.1, -14.4)])
    inside = np.zeros(len(x), bool)
    for (a, b), (e, f) in zip(vee, np.roll(vee, -1, 0)):
        inside ^= ((b > y) != (f > y)) & (x < (e - a) * (y - b) / (f - b + 1e-9) + a)
    blue = tint[:, 2] > tint[:, 0] * .62
    gone |= inside & (z > -9.5) & ~blue
    return gone | (np.hypot(c[:, 0] - .0045, c[:, 2] + .004) < .050) & (y > -19) & ~blue


BODY = dict(
    title="the Fen'Neko man",
    rest={"Chest": (.00416, 1.07674, -.01109), "Head": (.00416, 1.65876, .00554), "EarL": (-.04434, 1.76963, -.00554), "EarR": (.05404, 1.76963, -.00554)},
    origin=(.0045, 1.7215, -.097),      # where the point between the eyes stands on the figure
    neck=(.0045, -.004, .054),
    cut=cut,
    throat=((1.45, 1.48, 1.50, 1.52, 1.54, 1.56, 1.60), (.110, .099, .087, .077, .068, .062, .056)),
    follow=(1.605, 1.675),              # between these heights the neck passes from the chest to the head
    scraps=1.46,
    tall=1.85,
)
PEOPLE = {}
