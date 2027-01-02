"""What can be seen of a neck over a collar stays drawn.

    python3 tools/looks/wear_collar.py [garments] [bodies]    # the marks of the shirts there are (wear.py does the same as it makes one)

wear.py looks at a garment from all round, as coarse pictures, and what none of them shows isn't drawn. A bit of a throat just
over the edge of a collar fell through those: a pale chip in the neck. Here every one of them near the collar is looked at from its
own middle.
"""
import sys

import cv2
import numpy as np
from scipy.spatial import cKDTree

UP, ROUND = np.radians([-5, 10, 25, 40]), np.radians(np.arange(0, 360, 15))
WAYS = np.array([[np.sin(r) * np.cos(u), np.sin(u), np.cos(r) * np.cos(u)] for u in UP for r in ROUND])


def struck(at, way, a, b, c, far=9., many=1500):
    """Whether anything of the triangles a b c is in the way, from each place along its direction."""
    out = np.zeros(len(at), bool)
    e, f = b - a, c - a
    for i in range(0, len(at), many):
        o, d = at[i:i + many, None], way[i:i + many, None]
        h = np.cross(d, f)
        det = (e * h).sum(-1)
        ok = abs(det) > 1e-14
        inv = 1 / np.where(ok, det, 1)
        s = o - a
        u = (s * h).sum(-1) * inv
        q = np.cross(s, np.broadcast_to(e, s.shape))
        v = (d * q).sum(-1) * inv
        t = (f * q).sum(-1) * inv
        out[i:i + many] = (ok & (u >= 0) & (v >= 0) & (u + v <= 1) & (t > 1e-5) & (t < far)).any(1)
    return out


def shows(p, t, hidden, v, solid, top, k):
    """Of the body p t, those of the hidden triangles at the neck that can be seen past the garment v solid. top: how high its
    chest is. Skin that has come out through the cloth is none of them."""
    c = p[t].mean(1)
    n = np.cross(p[t][:, 1] - p[t][:, 0], p[t][:, 2] - p[t][:, 0])
    n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]
    i = np.nonzero(hidden & (c[:, 1] > top) & (abs(c[:, 0]) < .13 * k))[0]
    out = np.zeros(len(t), bool)
    if not len(i):
        return out
    near = solid[v[solid][..., 1].max(1) > top - .05 * k]
    a, b, e = v[near].transpose(1, 0, 2)
    i = i[~struck(c[i], -n[i], a, b, e, .020 * k)]
    j, w = np.nonzero(n[i] @ WAYS.T > .25)
    free = np.bincount(j, ~struck(c[i][j] + WAYS[w] * .001, WAYS[w], a, b, e), len(i))
    # One way out is a crease; a few are an opening.
    out[i[free >= 3]] = True
    # And what lies beside it, or the next one in would be the hole.
    if out.any():
        out |= hidden & (c[:, 1] > top) & (cKDTree(c[out]).query(c)[0] < .009 * k)
    return out


def under_collar(q, t, some, cloaks, middle, k):
    """Of these triangles of a shirt, as they lie drawn in, which have the collar of every one of these cloaks over them in front. A
    cloak is open below its collar, and a shirt that ended where its own collar would come out left bare skin there."""
    c = q[t].mean(1)
    i = np.nonzero(some & (c[:, 2] < middle) & (abs(c[:, 0]) < .14 * k))[0]
    if not len(i):
        return np.zeros(len(t), bool)
    over = np.ones(len(i), bool)
    ways = [np.array([np.sin(r) * np.cos(u), np.sin(u), -np.cos(r) * np.cos(u)]) for u in np.radians([30, 45, 60]) for r in np.radians([-30, 0, 30])]
    # A long one may have its middle under there and a corner out above: each of the three counts as well.
    at = [c[i]] + [q[t[i, j]] * .9 + c[i] * .1 for j in range(3)]
    for p, f in cloaks:
        near = f[p[f][..., 1].max(1) > c[i][:, 1].min() - .05 * k]
        a, b, e = p[near].transpose(1, 0, 2)
        for o in at:
            over &= sum(struck(o, np.tile(w, (len(i), 1)), a, b, e, .25 * k).astype(int) for w in ways) >= 6
    out = np.zeros(len(t), bool)
    out[i[over]] = True
    return out


def lies_over(p, t, some, v, solid, top, k):
    """Of some triangles of the body p t above its chest, those with the garment v solid right over them, to the last corner."""
    c = p[t].mean(1)
    n = np.cross(p[t][:, 1] - p[t][:, 0], p[t][:, 2] - p[t][:, 0])
    n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]
    i = np.nonzero(some & (c[:, 1] > top) & (n[:, 2] < 0))[0]
    out = np.zeros(len(t), bool)
    near = solid[v[solid][..., 1].max(1) > top - .05 * k]
    if not len(i) or not len(near):
        return out
    a, b, e = v[near].transpose(1, 0, 2)
    out[i] = True
    for at in [c[i]] + [p[t[i, j]] * .95 + c[i] * .05 for j in range(3)]:
        out[i] &= struck(at - n[i] * .004 * k, n[i], a, b, e, .055 * k)
    return out


if __name__ == "__main__":
    import json

    import wear as W
    from wear_clothes import shape
    items = json.loads((W.A.parents[1] / "data/items.json").read_text())
    shirts = []

    def look(x):
        if isinstance(x, dict):
            if x.get("slot") == "Shirt" and "cut" in x and x["cut"] not in shirts:
                shirts.append(x["cut"])
            [look(y) for y in x.values()]
    look(items)
    args = sys.argv[1:]
    for g in [a for a in args if a in shirts] or shirts:
        for body in [a for a in args if a in W.EVERYBODY] or W.EVERYBODY:
            file = W.OUT / g / (body + "_hides.png")
            marks = cv2.imread(str(file), 0)
            p, t, uv = W.under(body)[1][:3]
            k, new = W.stand(body)[3:]
            v, solid = shape(W.OUT / g / (body + ".glb"))[:2]
            ij = (uv[t].mean(1) * len(marks)).astype(int).clip(0, len(marks) - 1)
            mark = marks[ij[:, 1], ij[:, 0]]
            # White is hidden under a cloak as well, where there is no collar: that stays.
            bare = shows(p, t, (mark > 51) & (mark < 200), v, solid, new["Chest"][1], k)
            marks[ij[bare, 1], ij[bare, 0]] = 0
            cv2.imwrite(str(file), marks, [cv2.IMWRITE_PNG_COMPRESSION, 9] + ([] if ((marks > 0) & (marks < 200)).any() else [cv2.IMWRITE_PNG_BILEVEL, 1]))
            print(g, body, "shows", bare.sum(), flush=True)
