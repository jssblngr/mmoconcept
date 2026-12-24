"""The Fen's shared picture layout: which part of the head lies where in the picture. One for all ten faces and both
bodies, so that one set of coat patterns serves them.

    python3 tools/looks/fen_layout.py          # after fen_form.py; writes layout.npz in FEN_CACHE (about a minute)

Seven patches: the face with cheeks and throat; the back of the head and nape, whose edge runs down behind each ear the way
the hair lies; each ear's inside and back; and what is under the collar. The corners that are left over hold the eyes, the
whiskers and the woman's ear rings (fen_game.py).
"""
import sys

import numpy as np

import fen_form as A

EYES_AT = ((.074, .262), (.925, .085))                      # her left eye, her right: the middle of each patch, v upward
EYE_HALF = .068
PARTS = 7
HEM = -13.6                                                 # below this the neck is a patch of its own, mostly inside the collar
PLAIN_AT = {"whisker": (.84, .20), "gold": (.88, .20), "garnet": (.92, .20), "mouth": (.96, .20)}     # small dabs of one colour


def parts(p, t):
    """For each triangle: 0 the head, 1 and 2 the inside and back of the left ear, 3 and 4 of the right, 5 the neck under
    the collar, 6 the back of the head."""
    A.base(p[:1])
    c = p[t].mean(1)
    far = A._field(c, *A._kept["base"])
    _, at, s, d = A.sheet(c)
    ear = far > .34
    neck = c[:, 1] < HEM
    before = (d > 0) & (np.abs(c[:, 0]) > 2.4) & (c[:, 1] > -.6)                       # in the open cup of an ear: that is still the face's
    edge = np.where(c[:, 1] > 1.5, np.interp(np.abs(c[:, 0]), [0, 2.75, 8.0], [-6.4, -6.0, -10.7]), np.interp(c[:, 1], [HEM, 1.5], [-9.8, -10.7]))
    return np.where(ear, np.where(d > 0, 1, 2) + np.where(c[:, 0] > 0, 0, 2), np.where(neck, 5, np.where((c[:, 2] < edge) & ~before, 6, 0)))


def tidy(t, label):
    """No crumbs: a triangle most of whose neighbours are of another part goes with them."""
    from scipy.sparse import coo_matrix
    e = np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1)
    _, i = np.unique(e, axis=0, return_inverse=True)
    n = len(t)
    m = coo_matrix((np.ones(3 * n), (i.ravel(), np.tile(np.arange(n), 3)))).tocsr()
    side = (m.T @ m).tocsr()
    side.setdiag(0)
    for _ in range(12):
        votes = np.stack([np.asarray(side @ (label == k).astype(float)).ravel() for k in range(PARTS)], 1)
        most = votes.argmax(1)
        label = np.where(votes.max(1) >= 2, most, label)
    from scipy.sparse.csgraph import connected_components
    for k in range(PARTS):
        mine = np.nonzero(label == k)[0]
        n, piece = connected_components(side[mine][:, mine], False)
        size = np.bincount(piece)
        for j in np.nonzero(size < size.max())[0]:
            q = mine[piece == j]
            around = np.unique(side[q].indices)
            around = around[label[around] != k]
            if len(around):
                label[q] = np.bincount(label[around]).argmax()
    return label


def worth(p):
    """How much of the picture a centimetre gets. The face most, the crown and cheeks less, the back of the head and the
    neck least."""
    q = np.c_[np.abs(p[:, 0]), p[:, 1:]]
    near = lambda at, wide: np.exp(-(((q - at) / wide) ** 2).sum(1))
    d = np.sqrt((p[:, 0] / 5.2) ** 2 + ((p[:, 1] + 2.0) / 6.0) ** 2 + (np.minimum(p[:, 2] - .5, 0) / 5.5) ** 2)
    much = np.clip(1.25 - d * .36, .44, .95) + .75 * near([3.4, 0, .3], [2.6, 1.9, 3]) + .85 * near([0, -4.8, 4.2], [2.9, 2.3, 3.2])
    return np.where(p[:, 1] < HEM, .36, np.where(p[:, 2] < -3.4, much + (.40 - much) * A.step(p[:, 1], -8.0, -10.5), much))


def calmed(p, t, rounds=60):
    """The head with lids, nostrils and lips smoothed open, so that their walls get a place in the picture as well."""
    from scipy.sparse import coo_matrix
    e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]])
    e = np.concatenate([e, e[:, ::-1]])
    w = coo_matrix((np.ones(len(e)), e.T), (len(p),) * 2).tocsr()
    w.data[:] = 1
    n = np.asarray(w.sum(1)).ravel()[:, None]
    q = np.c_[np.abs(p[:, 0]), p[:, 1:]]
    much = np.maximum(np.exp(-(np.linalg.norm((q - [3.4, -.1, .3]) / [2.4, 1.5, 2.4], axis=1)) ** 4), np.exp(-(np.linalg.norm((q - [.9, -4.6, 4.5]) / [2.6, 2.4, 2.4], axis=1)) ** 4))[:, None]
    for _ in range(rounds):
        p = p + .6 * much * (w @ p / n - p)
    return p


def flat(p, t, scale, rounds=40):
    """Lays a patch flat, each triangle kept as near as can be to its own shape and the size it is given: first the map
    that keeps angles, then round by round every triangle is turned to fit and the whole is solved again."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.linalg import splu
    n, m = len(p), len(t)
    a, b, c = (p[t[:, i]] for i in range(3))
    ab, ac = b - a, c - a
    lab = np.maximum(np.linalg.norm(ab, axis=1), 1e-9)
    e = ab / lab[:, None]
    x = (ac * e).sum(1)
    y = np.maximum(np.linalg.norm(ac - x[:, None] * e, axis=1), 1e-3 * lab)
    q = np.stack([np.zeros((m, 2)), np.c_[lab, np.zeros(m)], np.c_[x, y]], 1) * scale[:, None, None]       # its own shape, flat
    # Cotangents of the corner opposite each side.
    cot = np.empty((m, 3))
    for i in range(3):
        u, v = q[:, (i + 1) % 3] - q[:, i], q[:, (i + 2) % 3] - q[:, i]
        cot[:, i] = (u * v).sum(1) / np.maximum(np.abs(u[:, 0] * v[:, 1] - u[:, 1] * v[:, 0]), 1e-9)
    cot = np.clip(cot, .03, 20)
    rows, cols, vals = [], [], []
    for i in range(3):
        j, k = t[:, (i + 1) % 3], t[:, (i + 2) % 3]
        w = cot[:, i]
        rows += [j, k, j, k]
        cols += [k, j, j, k]
        vals += [-w, -w, w, w]
    lap = coo_matrix((np.concatenate(vals), (np.concatenate(rows), np.concatenate(cols))), (n, n)).tocsc()
    # Angles first (Levy's least squares), held at two places far apart.
    area = np.sqrt(np.abs((q[:, 1, 0] - q[:, 0, 0]) * (q[:, 2, 1] - q[:, 0, 1])))
    r, k_, re, im = [], [], [], []
    for i in range(3):
        w = (q[:, (i + 2) % 3] - q[:, (i + 1) % 3]) / area[:, None]
        r.append(np.arange(m)), k_.append(t[:, i]), re.append(w[:, 0]), im.append(w[:, 1])
    r, k_, re, im = (np.concatenate(v) for v in (r, k_, re, im))
    A_ = coo_matrix((np.r_[re, im, -im, re], (np.r_[r, r + m, r, r + m], np.r_[k_, k_, k_ + n, k_ + n])), (2 * m, 2 * n)).tocsc()
    far = np.linalg.norm(p - p.mean(0), axis=1).argmax()
    other = np.linalg.norm(p - p[far], axis=1).argmax()
    pins = np.array([far, other, far + n, other + n])
    held = np.array([0, np.linalg.norm(p[far] - p[other]), 0, 0.])
    free = np.setdiff1d(np.arange(2 * n), pins)
    B = A_[:, free]
    got = splu((B.T @ B + 1e-9 * coo_matrix((np.ones(len(free)), (np.arange(len(free)),) * 2))).tocsc()).solve(-(B.T @ (A_[:, pins] @ held)))
    uv = np.empty(2 * n)
    uv[free], uv[pins] = got, held
    uv = uv.reshape(2, n).T
    if np.sum((uv[t[:, 1], 0] - uv[t[:, 0], 0]) * (uv[t[:, 2], 1] - uv[t[:, 0], 1]) - (uv[t[:, 2], 0] - uv[t[:, 0], 0]) * (uv[t[:, 1], 1] - uv[t[:, 0], 1])) < 0:
        uv[:, 0] *= -1
    solve = splu((lap + 1e-9 * coo_matrix((np.ones(n), (np.arange(n),) * 2))).tocsc())
    for _ in range(rounds):
        s = np.zeros((m, 2, 2))
        for i in range(3):
            j, k = (i + 1) % 3, (i + 2) % 3
            s += cot[:, i, None, None] * (uv[t[:, j]] - uv[t[:, k]])[:, :, None] * (q[:, j] - q[:, k])[:, None, :]
        # The nearest turn, without a mirror in it.
        th = np.arctan2(s[:, 1, 0] - s[:, 0, 1], s[:, 0, 0] + s[:, 1, 1])
        R = np.stack([np.stack([np.cos(th), -np.sin(th)], 1), np.stack([np.sin(th), np.cos(th)], 1)], 1)
        rhs = np.zeros((n, 2))
        for i in range(3):
            j, k = (i + 1) % 3, (i + 2) % 3
            v = cot[:, i, None] * np.einsum("tab,tb->ta", R, q[:, j] - q[:, k])
            for d in range(2):
                rhs[:, d] += np.bincount(t[:, j], v[:, d], n) - np.bincount(t[:, k], v[:, d], n)
        uv = solve.solve(rhs)
    return uv


def unwrap(p, t, label):
    uv = np.zeros((len(t), 3, 2))
    big = worth(p)
    c = p[t].mean(1)
    p = calmed(p, t)
    for k in range(PARTS):
        mine, q, w = t[label == k], p, big
        if k == 5:                                                    # the collar's ring is opened at the back
            slit = np.nonzero((np.abs(p[:, 0]) < 1e-6) & (p[:, 2] < -9) & np.isin(np.arange(len(p)), mine))[0]
            twin = np.arange(len(p))
            twin[slit] = len(p) + np.arange(len(slit))
            mine = np.where((c[label == k][:, 0] < 0)[:, None], twin[mine], mine)
            q, w = np.r_[p, p[slit]], np.r_[big, big[slit]]
        use, to = np.unique(mine, return_inverse=True)
        to = to.reshape(-1, 3)
        got = flat(q[use], to, w[mine].mean(1) * (1.25 if k in (1, 2, 3, 4) else 1.))
        uv[label == k] = got[to]
        d, e = got[to[:, 1]] - got[to[:, 0]], got[to[:, 2]] - got[to[:, 0]]
        print("patch %d: %d of %d triangles lie the wrong way round" % (k, (d[:, 0] * e[:, 1] - d[:, 1] * e[:, 0] <= 0).sum(), len(to)))
    return uv


# Where each patch goes: how it is turned, its middle and its size in the picture for each centimetre (0: as wide as fits).
# The ears lie on their long outer edges, point up and point down by turns.
PLACE = {0: (0, .3740, .6428, .0375), 1: (-90, .150, .106, .038), 2: (-90, .309, .106, .038), 3: (90, .490, .106, .038), 4: (90, .649, .106, .038),
         5: (0, .8201, .8649, .024, True), 6: (80, .8314, .4470, .035, True)}               # True: turned from how it was laid, not from upright


def upright(p, t, uv, label):
    uv = uv.copy()
    for k in range(PARTS):
        m = label == k
        u, q = uv[m].reshape(-1, 2), p[t[m]].reshape(-1, 3)
        near = np.exp(-((q[:, 0]) ** 2 + (q[:, 1] + 1) ** 2 + (np.minimum(q[:, 2], 0) * 2) ** 2) / 30) if k == 0 else np.ones(len(q))
        w = near / near.sum()
        cu, cp = (u * w[:, None]).sum(0), (q * w[:, None]).sum(0)
        g = ((u - cu) * (w * (q[:, 1] - cp[1]))[:, None]).sum(0)
        extra, x, y, s = PLACE[k][:4]
        a = np.radians(extra) + (np.arctan2(g[0], g[1]) if len(PLACE[k]) == 4 else 0)
        u = (u - cu) @ np.array([[np.cos(a), -np.sin(a)], [np.sin(a), np.cos(a)]]).T
        lo, hi = u.min(0), u.max(0)
        s = s or min(.992 / (hi[0] - lo[0]), .80 / (hi[1] - lo[1]))
        y = y if y is not None else .996 - s * (hi[1] - lo[1]) / 2
        uv[m] = ((u - (lo + hi) / 2) * s + [x, y]).reshape(-1, 3, 2)
        print("patch %d: %6d triangles, %.1f by %.1f, scale %.4f, %s to %s" % (k, m.sum(), *(hi - lo), s, uv[m].reshape(-1, 2).min(0).round(3), uv[m].reshape(-1, 2).max(0).round(3)))
    return uv


def build(again=True):
    z = np.load(A.CACHE / "clay.npz")
    p, t = z["p"], z["t"]
    if again:
        label = tidy(t, parts(p, t))
        raw = unwrap(p, t, label)
        np.savez(A.CACHE / "raw_uv.npz", uv=raw, label=label)
    else:
        z = np.load(A.CACHE / "raw_uv.npz")
        raw, label = z["uv"], z["label"]
    uv = upright(p, t, raw, label)
    np.savez(A.CACHE / "layout.npz", p=p, t=t, uv=uv, label=label)


def load():
    z = np.load(A.CACHE / "layout.npz")
    return z["p"], z["t"], z["uv"], z["label"]


if __name__ == "__main__":
    build("place" not in sys.argv)
