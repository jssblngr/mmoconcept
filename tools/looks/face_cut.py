"""Which triangles of a painted body are its old head, neck and bare throat, for game/face.gd to leave out.

    python3 tools/looks/face_cut.py human_m ...

Writes game/art/painted/faces/<body>_cut.png: one white dot for every triangle that goes, at the middle of its place
in the body's own picture. Each body has a rule of its own, because each collar is cut differently.
"""
import sys
from pathlib import Path

import cv2
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from face_bodies import BODIES
from lib import A, pic, pm

WIDE = 2048


def colours(picture, uv):
    """The middle colour of each triangle, from twenty places on it."""
    w = np.random.default_rng(0).dirichlet((1, 1, 1), 20)
    at = np.einsum("kc,tcu->tku", w, uv)
    n = picture.shape[0]
    return picture[(at[..., 1] * (n - 1)).astype(int) % n, (at[..., 0] * (n - 1)).astype(int) % n].mean(1)


def human_m(c, tint, head):
    """His neck stands clear of his collar all round: skin ends 77 mm from the neck's axis and cloth begins at 82.
    Low in front the open collar is a little wider, and pieces of cloth reach in there. Above the collar all is head."""
    out = np.hypot(c[:, 0] - .008, c[:, 2] - .018)
    front = c[:, 2] < -.02
    top = (c[:, 1] > 1.605) | (c[:, 1] > 1.562) & front
    low = (c[:, 1] < 1.505) & front
    cloth = ~((tint[:, 0] > .42) & (tint[:, 0] / tint[:, 1] > 1.2))
    kept = cloth & (c[:, 1] < 1.505) & ~((out < .0755) & (c[:, 1] > 1.492))
    return np.where(top, out < .16, (c[:, 1] > 1.452) & (out < np.where(low, .088, .0795)) & ~kept)


def by_colour(neck, brow, throat, tails=9):
    """The Halflings' necks touch their collars, so below the brow line skin, hair and kerchief are told from wool and
    linen by their colour. Above it there is no cloth. tails: how far down a kerchief hangs outside the cloak."""
    def rule(c, tint, head):
        r, g, b = tint.T
        cloth = (g / r > .725) | (b / r < .36) & (r > .22)
        near = np.hypot(c[:, 0] - .02, c[:, 2] - .02) < .10
        red = (g / r < .60) & (r > .16) & (c[:, 1] > tails) & (c[:, 2] > .085)
        inner = np.hypot(c[:, 0] - neck[0], c[:, 2] - neck[1]) < neck[2]          # a lid of cloth across the neck
        return (c[:, 1] > brow) | (c[:, 1] > throat) & (near & ~cloth | inner) | red
    return rule


RULES = {"human_m": human_m, "halfling_m": by_colour(BODIES["halfling_m"]["neck"], .927, .835), "halfling_f": by_colour(BODIES["halfling_f"]["neck"], .860, .795, .72)}


SCRAPS = {"halfling_m": .84, "halfling_f": .72}      # above here, a piece of cloth that hangs on to nothing goes


def agree(p, tris, gone, body):
    """A triangle whose neighbours nearly all go another way goes with them: colour alone leaves crumbs."""
    if body == "human_m":
        return gone
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    key = np.unique(p.round(5), axis=0, return_inverse=True)[1].ravel()[tris]
    e = np.sort(np.concatenate([key[:, [0, 1]], key[:, [1, 2]], key[:, [2, 0]]]), 1)
    _, i = np.unique(e, axis=0, return_inverse=True)
    n = len(tris)
    m = coo_matrix((np.ones(3 * n), (i.ravel(), np.tile(np.arange(n), 3)))).tocsr()
    side = (m.T @ m).tocsr()
    side.setdiag(0)
    many = np.asarray(side.sum(1)).ravel()
    for _ in range(3):
        share = np.where(many > 0, side @ gone.astype(float) / np.maximum(many, 1), gone)
        gone = np.where(share > .6, True, np.where(share < .4, False, gone))
    # Scraps left hanging in the air go too.
    c = p[tris].mean(1)
    left = np.nonzero(~gone)[0]
    k, piece = connected_components(side[left][:, left], False)
    small = np.bincount(piece)[piece] < 40
    gone[left[small & (c[left, 1] > SCRAPS[body])]] = True
    return gone


def collar(body, p, tris):
    """How far the cloth stands from the middle of the neck, all round and at every height: a new neck stays inside it."""
    x, z, thick = BODIES[body]["neck"]
    w = np.random.default_rng(0).dirichlet((1, 1, 1), 60)
    s = np.einsum("kc,tcu->tku", w, p[tris]).reshape(-1, 3)
    r = np.hypot(s[:, 0] - x, s[:, 2] - z)
    top = SCRAPS[body] + .13
    s, r = s[(r < .16) & (s[:, 1] < top)], r[(r < .16) & (s[:, 1] < top)]
    turn = np.degrees(np.arctan2(s[:, 0] - x, -(s[:, 2] - z)))
    out = np.full((104, 72), .20)                       # 3 mm of height, 5 degrees
    i, j = ((s[:, 1] - top + .24) / .003).astype(int), ((turn + 180) / 5).astype(int) % 72
    ok = (i >= 0) & (i < 80)
    np.minimum.at(out, (i[ok], j[ok]), r[ok])
    # It narrows towards the cloth gently, from above and from the sides, so the skin shows no step.
    for _ in range(104):
        side = np.minimum(np.roll(out, 1, 1), np.roll(out, -1, 1)) + .0035
        near = np.minimum(np.r_[out[1:], out[-1:]], np.r_[out[:1], out[:-1]]) + .0024
        out = np.minimum(out, np.minimum(side, near))
    path = Path(__file__).with_name("face_collars.npz")
    kept = dict(np.load(path)) if path.exists() else {}
    kept[body] = np.maximum(out, thick * .8).astype(np.float32)
    kept[body + "_low"] = np.array(top - .24)
    np.savez_compressed(path, **kept)


def cut(body):
    uv, joints, weights, tris, bones, p = pm.load(A / (body + ".glb"))
    head = (weights * (joints == bones.index("Head"))).sum(1)[tris].mean(1)
    gone = agree(p, tris, RULES[body](p[tris].mean(1), colours(pic(body), uv[tris]), head), body)
    at = (uv[tris].mean(1) * WIDE).astype(int).clip(0, WIDE - 1)
    keep = np.zeros((WIDE, WIDE), bool)
    dots = np.zeros((WIDE, WIDE), np.uint8)
    keep[at[~gone, 1], at[~gone, 0]] = True
    clash = keep[at[gone, 1], at[gone, 0]].sum()
    # A dot a little wide of the mark still counts, where nothing that stays is near.
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            y, x = (at[gone, 1] + dy).clip(0, WIDE - 1), (at[gone, 0] + dx).clip(0, WIDE - 1)
            ok = ~keep[y, x]
            dots[y[ok], x[ok]] = 255
    dots[at[gone, 1], at[gone, 0]] = 255
    if "neck" in BODIES[body]:
        collar(body, p, tris[~gone])
    path = A / "faces" / (body + "_cut.png")
    cv2.imwrite(str(path), dots, [cv2.IMWRITE_PNG_COMPRESSION, 9])
    print("%s: %d of %d triangles go, %d dots shared with one that stays, %d KB" % (body, gone.sum(), len(tris), clash, path.stat().st_size // 1024))


if __name__ == "__main__":
    for body in sys.argv[1:] or RULES:
        cut(body)
