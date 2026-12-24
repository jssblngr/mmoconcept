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
from face_bodies import BODIES, measure
from lib import A, pic, pm

WIDE = 2048


def colours(picture, uv):
    """The middle colour of each triangle, from twenty places on it."""
    w = np.random.default_rng(0).dirichlet((1, 1, 1), 20)
    at = np.einsum("kc,tcu->tku", w, uv)
    n = picture.shape[0]
    return picture[(at[..., 1] * (n - 1)).astype(int) % n, (at[..., 0] * (n - 1)).astype(int) % n].mean(1)


def agree(p, tris, gone, body):
    """A triangle whose neighbours nearly all go another way goes with them: colour alone leaves crumbs."""
    if "scraps" not in BODIES[body]:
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
    # So do spikes on the new edge that hang on by one side only, and scraps left in the air.
    c = p[tris].mean(1)
    for _ in range(4):
        holds = np.asarray(side @ (~gone).astype(float)).ravel()
        gone |= (c[:, 1] > BODIES[body]["scraps"]) & (holds <= 1) & (np.asarray(side @ gone.astype(float)).ravel() > 0)
    left = np.nonzero(~gone)[0]
    k, piece = connected_components(side[left][:, left], False)
    small = np.bincount(piece)[piece] < 40
    gone[left[small & (c[left, 1] > BODIES[body]["scraps"])]] = True
    return gone


def collar(body, p, tris):
    """How far the cloth stands from the middle of the neck, all round and at every height: a new neck stays inside it."""
    x, z, thick = BODIES[body]["neck"]
    w = np.random.default_rng(0).dirichlet((1, 1, 1), 60)
    s = np.einsum("kc,tcu->tku", w, p[tris]).reshape(-1, 3)
    r = np.hypot(s[:, 0] - x, s[:, 2] - z)
    top = BODIES[body].get("top") or BODIES[body]["scraps"] + .13
    s, r = s[(r < .16) & (s[:, 1] < top)], r[(r < .16) & (s[:, 1] < top)]
    turn = np.degrees(np.arctan2(s[:, 0] - x, -(s[:, 2] - z)))
    out = np.full((104, 72), .20)                       # 3 mm of height, 5 degrees
    i, j = ((s[:, 1] - top + .24) / .003).astype(int), ((turn + 180) / 5).astype(int) % 72
    ok = (i >= 0) & (i < 80)
    np.minimum.at(out, (i[ok], j[ok]), r[ok])
    # It narrows towards the cloth gently, from above and from the sides, so the skin shows no step.
    for _ in range(104):
        side = np.minimum(np.roll(out, 1, 1), np.roll(out, -1, 1)) + .0026
        near = np.minimum(np.r_[out[1:], out[-1:]], np.r_[out[:1], out[:-1]]) + .0014
        out = np.minimum(out, np.minimum(side, near))
    measure(body, collar=np.maximum(out, thick * .8).astype(np.float32), collar_low=np.array(top - .24))


def mended(body, p, tris, uv, where):
    """A tail painted over the cloak was one piece with it. The hair tools took it off and made the cloth beneath
    (hair_head.py, <body>_bald.glb: what is left of the figure, then its scalp and the new cloth). Which triangles of the
    painted figure they took from there, and where their cloth lies, as dots in the scalp's picture for face.gd."""
    from scipy.spatial import cKDTree
    from face_glb import surfaces
    lay, take = where if isinstance(where, tuple) else (where, where)       # the new cloth may lie under a little of the old
    left, new = surfaces(A / "hair" / (body + "_bald.glb"))[:2]
    c = p[tris].mean(1)
    far = cKDTree(left[0][left[1]].mean(1)).query(c)[0]
    tint = colours(cv2.imread(str(A / "hair" / (body + "_scalp.jpg")))[..., ::-1] / 255, new[2][new[1]])
    dots(A / "faces" / (body + "_back_cut.png"), new[2][new[1]].mean(1), lay(new[0][new[1]].mean(1), tint))
    return (far > .0004) & take(c, colours(pic(body), uv[tris]))


def dots(path, uv, gone):
    """One white dot for every triangle that goes, at the middle of its place in the picture."""
    at = (uv * WIDE).astype(int).clip(0, WIDE - 1)
    keep = np.zeros((WIDE, WIDE), bool)
    out = np.zeros((WIDE, WIDE), np.uint8)
    keep[at[~gone, 1], at[~gone, 0]] = True
    clash = keep[at[gone, 1], at[gone, 0]].sum()
    # A dot a little wide of the mark still counts, where nothing that stays is near.
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            y, x = (at[gone, 1] + dy).clip(0, WIDE - 1), (at[gone, 0] + dx).clip(0, WIDE - 1)
            ok = ~keep[y, x]
            out[y[ok], x[ok]] = 255
    out[at[gone, 1], at[gone, 0]] = 255
    cv2.imwrite(str(path), out, [cv2.IMWRITE_PNG_COMPRESSION, 9])
    print("%s: %d of %d triangles, %d dots shared with one that stays, %d KB" % (path.name, gone.sum(), len(gone), clash, path.stat().st_size // 1024))


def cut(body):
    uv, joints, weights, tris, bones, p = pm.load(A / (body + ".glb"))
    head = (weights * (joints == bones.index("Head"))).sum(1)[tris].mean(1)
    gone = agree(p, tris, BODIES[body]["cut"](p[tris].mean(1), colours(pic(body), uv[tris]), head), body)
    if "mended" in BODIES[body]:
        gone |= mended(body, p, tris, uv, BODIES[body]["mended"])
    if "join" in BODIES[body]:
        import face_join
        face_join.measure_skin(body, p, tris, uv, (weights * (joints == bones.index("Head"))).sum(1), pic(body))
    elif "neck" in BODIES[body]:
        flesh = BODIES[body].get("flesh")
        bare = flesh(p[tris].mean(1), colours(pic(body), uv[tris]), head) if flesh else np.zeros(len(tris), bool)
        collar(body, p, tris[~gone & ~bare])
    dots(A / "faces" / (body + "_cut.png"), uv[tris].mean(1), gone)


if __name__ == "__main__":
    for body in sys.argv[1:] or BODIES:
        cut(body)
