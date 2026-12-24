"""The Fen woman: what the figure needs of a new head. Her five faces are shaped in fen_people.py, because the Fen's anatomy
is their own (docs/art/looks/faces/README.md, "The Fen'Neko")."""
import numpy as np

from lib import A, doc, pm


def cut(c, tint, head):
    """Everything with fur on it from the open collar up, and her ear rings. Which dots are fur is known (masks.py)."""
    import cv2
    uv, _, _, tris, _, p = pm.load(A / "fen_f.glb")
    fur = cv2.imread(str(A / "fen_f_look.png"), -1)[..., 1] / 255.
    w = np.random.default_rng(0).dirichlet((1, 1, 1), 20)
    at = np.einsum("kc,tcu->tku", w, uv[tris])
    n = fur.shape[0]
    fur = fur[(at[..., 1] * n).astype(int) % n, (at[..., 0] * n).astype(int) % n].mean(1)
    gone = (head > .55) | (fur > .5) & (np.abs(c[:, 0]) < .13) & (c[:, 1] > 1.42)
    # In the open collar her chest was one piece with the linen. The linen's own band stays, to the left of a line down
    # to the point of the V; what is pale on the near side of it was fur. So were the tatters that stand up from the collar.
    x, y, ahead = -(c[:, 0] - .0055) * 100, (c[:, 1] - 1.669) * 100, -(c[:, 2] + .052) * 100 > -8
    r, g, b = tint.T
    pale = (tint.min(1) > .30) & (r - b < .32)
    gone |= pale & ahead & (x < np.interp(y, [-24, -23, -22, -20, -18, -16, -14], [1.95, 1.75, 1.95, 2.95, 3.9, 4.55, 4.9])) & (y > -24.1) & (x > -6.5)
    # Two tatters of linen at the shoulders, and the rag at the point of the V.
    gone |= (tint.min(1) > .26) & (g / np.maximum(r, .01) > .68) & (y > -15.4) & (np.abs(x) > 3.3) & (np.abs(x) < 8)
    gone |= ahead & (x > .8) & (x < 2.45) & (y < -22.1) & (y > -24.6)
    top = (p[tris][..., 1].max(1) - 1.669) * 100
    return gone | ((y > -14.75) | (top > -14.2)) & (np.abs(c[:, 0]) < .10) & (g / np.maximum(r, .01) > .60)


BODY = dict(
    title="the Minou woman",
    rest={"Chest": (0, 1.15841, .00274), "Head": (0, 1.54882, .04591), "EarL": (-.06301, 1.73649, 0), "EarR": (.06301, 1.73649, 0)},
    origin=(.0055, 1.669, -.052),       # where the point between the eyes stands on the figure
    neck=(.0055, .037, .050),
    cut=cut,
    throat=((1.39, 1.42, 1.44, 1.46, 1.48, 1.50, 1.52, 1.55), (.110, .099, .087, .077, .065, .057, .051, .046)),       # how far out her throat stands in the open collar, by height
    follow=(1.525, 1.615),              # between these heights the neck passes from the chest to the head
    scraps=1.40,
    tall=1.80,
)
PEOPLE = {}
