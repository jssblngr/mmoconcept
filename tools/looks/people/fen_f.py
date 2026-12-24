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
    return (head > .55) | (fur > .5) & (np.abs(c[:, 0]) < .13) & (c[:, 1] > 1.42)


BODY = dict(
    title="the Fen'Neko woman",
    rest={"Chest": (0, 1.15841, .00274), "Head": (0, 1.54882, .04591), "EarL": (-.06301, 1.73649, 0), "EarR": (.06301, 1.73649, 0)},
    origin=(.0055, 1.669, -.052),       # where the point between the eyes stands on the figure
    neck=(.0055, .037, .050),
    cut=cut,
    throat=((1.42, 1.44, 1.46, 1.48, 1.50, 1.52, 1.55), (.090, .081, .071, .060, .054, .050, .046)),       # how far out her throat stands in the open collar, by height
    follow=(1.525, 1.615),              # between these heights the neck passes from the chest to the head
    scraps=1.40,
    tall=1.80,
)
PEOPLE = {}
