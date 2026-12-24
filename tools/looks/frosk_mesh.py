"""The grid every Frosk's head is laid on, both bodies and all their faces: 80 lines run from the lips back to the neck,
and 60 rings cross them. Rings of their own go round each eye and nostril. Because they all share it they share one picture
layout, and so the eight markings.

    python3 tools/looks/frosk_mesh.py        # lays the layout out once and keeps it in tools/looks/people/frosk.npz

Half a head is worked, from the line over the crown to the line under the throat, and then mirrored.
"""
import os
import sys
from pathlib import Path

import numpy as np
from scipy.sparse import coo_matrix, csr_matrix, diags, identity, vstack

from scipy.spatial import cKDTree

from frosk_shape import Form, step, unit

HERE = Path(__file__).resolve().parent
KEPT = HERE / "people" / "frosk.npz"
CACHE = Path(os.environ.get("FACES_CACHE", "/tmp"))
RINGS, LINES, CORNER = 60, 40, 24               # rings from lips to neck; lines on half a head; the one at the corner of the mouth
EYE = (10, 26, 4, 18)                          # rings and lines the eye's own rings replace
NOSE = (4, 8, 1, 5)
LIDS, WINGS = 10, 4                             # rings from the grid in to the edge of the lids, and of the nostril
TUCK = 3                                        # rings that turn in under a lid
AHEAD = 8                                       # where round the eye its box begins: a little above straight ahead
HOLD = .10                                      # how firmly the grid is tied to its first place when it is evened out
SPACED = (np.arange(0, 61, 5) / 60, (0, .0244, .0519, .0832, .1186, .1632, .2164, .2803, .3569, .4568, .5946, .8015, 1))    # how far out each ring lies
ALONG = ((0, 4, 11, 18, 24), (0, 2.6, 8.2, 13.5, 24))     # where along the lips each line over the head begins: closer where the eye is
INNER = 3                                       # rings that turn in behind the lips


def half():
    """The grid of half a head: how many places, the quads, and what each place is."""
    n = 0
    grid = -np.ones((RINGS + 1, LINES + 1), int)
    def hole(r, c, box):
        return box[0] < r < box[1] and box[2] < c < box[3]
    for r in range(RINGS + 1):
        for c in range(LINES + 1):
            if not hole(r, c, EYE) and not hole(r, c, NOSE):
                grid[r, c] = n
                n += 1
    quads = []
    for r in range(RINGS):
        for c in range(LINES):
            if not any(b[0] <= r < b[1] and b[2] <= c < b[3] for b in (EYE, NOSE)):
                quads.append((grid[r, c], grid[r, c + 1], grid[r + 1, c + 1], grid[r + 1, c]))
    loops = {}
    for name, box, many in (("eye", EYE, LIDS + TUCK), ("nose", NOSE, WINGS + 2)):
        a, b, c, d = box
        # Round the box from its corner ahead, down, back, up: the same way for every ring inside.
        ring = [grid[a, k] for k in range(c, d)] + [grid[k, d] for k in range(a, b)] + [grid[b, k] for k in range(d, c, -1)] + [grid[k, c] for k in range(b, a, -1)]
        rings = [np.array(ring)]
        for _ in range(many):
            rings.append(np.arange(n, n + len(ring)))
            n += len(ring)
        for o, i in zip(rings, rings[1:]):
            for k in range(len(ring)):
                j = (k + 1) % len(ring)
                quads.append((o[k], o[j], i[j], i[k]))
        loops[name] = np.array(rings)
    # The bottom of a nostril is closed.
    last = loops["nose"][-1]
    loops["pit"] = n
    n += 1
    m = len(last)
    for k in range(0, m, 2):
        quads.append((last[k], last[(k + 1) % m], last[(k + 2) % m], n - 1))
    # Behind the lips: the upper and the lower turn in apart from each other, and meet at the corner.
    lip = [grid[0]]
    for _ in range(INNER):
        lip.append(np.arange(n, n + LINES + 1))
        n += LINES + 1
    for o, i in zip(lip, lip[1:]):
        for c in range(LINES):
            quads.append((i[c], i[c + 1], o[c + 1], o[c]))
    loops["lip"] = np.array(lip)
    return n, np.array(quads), grid, loops


N, QUADS, GRID, LOOPS = half()


def near():
    """Each place's neighbours, evenly weighed."""
    e = np.concatenate([QUADS[:, [i, (i + 1) % 4]] for i in range(4)])
    e = np.r_[e, e[:, ::-1]]
    w = (coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (N, N)).tocsr() > 0).astype(float)
    return w


def within(p, line):
    """Which places lie inside a closed outline."""
    a, b = line, np.roll(line, -1, 0)
    x, y = p[:, 0:1], p[:, 1:2]
    cross = (a[:, 1] > y) != (b[:, 1] > y)
    return ((cross & (x < (b[:, 0] - a[:, 0]) * (y - a[:, 1]) / (b[:, 1] - a[:, 1] + 1e-15) + a[:, 0])).sum(1) % 2) == 1


def flattened(F, gap=2.6):
    """Half the skin laid flat on the grid's rectangle: places on it, triangles, and the ring and line each place gets. Every inner
    place is the middle of its neighbours, so nothing can fold (Tutte). The lips are its near edge, slit open; the collar is the
    far edge; the lines over the crown and under the throat are its sides."""
    from scipy.sparse.linalg import spsolve
    from scipy.spatial import Delaunay
    o = np.array([0, -1.0, F.d["middle"]])

    def disk(p):
        """A way out from the middle of the head, as a place on a disk: its rim is the middle line, its centre the ear."""
        w = unit(p - o)
        a = np.arccos(np.clip(w[:, 0], -1, 1)) / (np.pi / 2)
        b = np.arctan2(w[:, 1], w[:, 2])
        return np.c_[a * np.cos(b), a * np.sin(b)]

    def way(q):
        a, b = np.hypot(*q.T) * np.pi / 2, np.arctan2(q[:, 1], q[:, 0])
        return np.c_[np.cos(a), np.sin(a) * np.sin(b), np.sin(a) * np.cos(b)]
    lips = F.lips(110)
    ends = F.foot(np.pi * np.linspace(0, 1, 90))
    L, E = disk(lips), disk(ends)
    L[0] /= np.hypot(*L[0])
    E[[0, -1]] /= np.hypot(*E[[0, -1]].T)[:, None]
    size = np.radians(gap) / (np.pi / 2)
    g = np.stack(np.meshgrid(np.arange(-1, 1, size), np.arange(-1, 1, size * .87)), -1)
    g[1::2, :, 0] += size / 2
    g = g.reshape(-1, 2)
    b = np.linspace(0, 2 * np.pi, int(4 / size * 1.6), False)
    rim = np.c_[np.cos(b), np.sin(b)]
    near = lambda q, much: cKDTree(np.r_[L, E]).query(q)[0] > size * much
    fine_ = L[-1] + np.concatenate([np.c_[np.cos(b_), np.sin(b_)] * size * k for k, b_ in ((.35, np.arange(0, 6.2, .7)), (.8, np.arange(0, 6.2, .5)), (1.4, np.arange(0, 6.2, .35)))])
    g = np.r_[g[(np.hypot(*g.T) < 1 - size * .55) & (cKDTree(L[-1:]).query(g)[0] > size * 1.8)], fine_]
    q = np.r_[L, E, rim[near(rim, .6)], g[near(g, .55)]]
    # Away with what lies beyond the collar.
    a0, a1 = np.arctan2(E[-1, 1], E[-1, 0]), np.arctan2(E[0, 1], E[0, 0])
    arc = np.linspace(a1, a0 if a0 > a1 else a0 + 2 * np.pi, 60)
    under = np.r_[E[::-1], np.c_[np.cos(arc), np.sin(arc)] * 1.2]
    m = len(L) + len(E)
    keep = np.r_[np.ones(m, bool), ~within(q[m:], under)]
    q = q[keep]
    t = Delaunay(q).simplices
    mid = q[t].mean(1)
    u, v = q[t[:, 1]] - q[t[:, 0]], q[t[:, 2]] - q[t[:, 0]]
    area = u[:, 0] * v[:, 1] - u[:, 1] * v[:, 0]
    t = t[(np.abs(area) > 1e-9) & ~within(mid, under)]
    # Each place out on the skin.
    w = way(q)
    P = np.zeros((len(q), 3))
    P[:len(L)], P[len(L):m] = lips, ends
    x = np.linspace(30, 1, 291)
    f = np.stack([F.inside(o + w[m:] * k) for k in x])
    k = np.argmax(f < 0, 0)
    a, b_ = f[np.maximum(k - 1, 0), np.arange(len(k))], f[k, np.arange(len(k))]
    P[m:] = o + w[m:] * (x[np.maximum(k - 1, 0)] + (x[k] - x[np.maximum(k - 1, 0)]) * np.clip(a / np.maximum(a - b_, 1e-9), 0, 1))[:, None]
    # The slit: what touches the lips from below gets lips of its own.
    n, nl = len(q), len(L)
    c = q[t].mean(1)
    d, i = cKDTree(L).query(c)
    v = np.gradient(L, axis=0)[i]
    below = (v[:, 0] * (c - L[i])[:, 1] - v[:, 1] * (c - L[i])[:, 0]) > 0
    if np.mean(P[t].mean(1)[below & (d < size * 2), 1]) > np.mean(P[t].mean(1)[~below & (d < size * 2), 1]):
        below = ~below
    t = t.copy()
    swap = below[:, None] & (t < nl - 1)
    t[swap] += n
    P, both = np.r_[P, lips[:-1]], np.r_[q, L[:-1]]
    N_ = len(P)
    # Weights by the shape of the triangles, never below a little.
    w = {}
    e = []
    for a in range(3):
        i, j, k = t[:, a], t[:, (a + 1) % 3], t[:, (a + 2) % 3]
        u, v = P[i] - P[k], P[j] - P[k]
        cot = (u * v).sum(1) / np.maximum(np.linalg.norm(np.cross(u, v), axis=1), 1e-9)
        e.append(np.c_[i, j, np.clip(cot, .08, 6)])
    e = np.concatenate(e)
    W = coo_matrix((np.r_[e[:, 2], e[:, 2]], (np.r_[e[:, 0], e[:, 1]].astype(int), np.r_[e[:, 1], e[:, 0]].astype(int))), (N_, N_)).tocsr()
    A = diags(np.asarray(W.sum(1)).ravel()) - W

    def solve(fixed, value):
        free = np.ones(N_, bool)
        free[fixed] = False
        out = np.zeros(N_)
        out[fixed] = value
        out[free] = spsolve(A[free][:, free].tocsc(), -(A[free] @ out))
        return out
    at_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(lips, axis=0), axis=1))]
    at_ /= at_[-1]
    upper, lower, collar = np.arange(nl), n + np.arange(nl - 1), nl + np.arange(len(E))
    ring = solve(np.r_[upper, lower, collar], np.r_[np.zeros(nl + nl - 1), np.full(len(E), 1.0)])
    edge = np.nonzero((np.hypot(*both.T) > 1 - 1e-6))[0]
    edge = edge[(edge >= m) & (edge < n)]
    lip_y, neck_front = P[0, 1], P[collar[-1], 1]
    a = np.arctan2(both[edge, 1], both[edge, 0])
    under_ = (P[edge, 1] < lip_y) & (P[edge, 2] > (P[collar[0], 2] + P[collar[-1], 2]) / 2)
    over_ = edge[~under_]
    under_ = edge[under_]
    line = solve(np.r_[upper, lower, collar, over_, under_], np.r_[at_ * CORNER, LINES - at_[:-1] * (LINES - CORNER), np.linspace(0, 1, len(E)) * LINES, np.zeros(len(over_)), np.full(len(under_), float(LINES))])
    return P, t, ring, line


def start(F, r, c):
    """Where each crossing of the grid lies on a form, read back from its skin laid flat."""
    P, t, ring, line = flattened(F)
    want = np.interp(r / RINGS, *SPACED)
    x, y = np.clip(want, 1e-5, 1 - 1e-5), np.clip(np.where(c <= CORNER, np.interp(c, *ALONG), c), 1e-3, LINES - 1e-3)
    A = np.c_[ring[t[:, 0]], line[t[:, 0]]]
    u, v = np.c_[ring[t[:, 1]], line[t[:, 1]]] - A, np.c_[ring[t[:, 2]], line[t[:, 2]]] - A
    d = u[:, 0] * v[:, 1] - u[:, 1] * v[:, 0]
    d = np.where(np.abs(d) < 1e-14, 1e-14, d)
    w0, w1 = x[:, None] - A[:, 0], y[:, None] - A[:, 1]
    b1, b2 = (w0 * v[:, 1] - w1 * v[:, 0]) / d, (u[:, 0] * w1 - u[:, 1] * w0) / d
    least = np.minimum(np.minimum(b1, b2), 1 - b1 - b2)
    k = np.argmax(least, 1)
    row = np.arange(len(x))
    b1, b2, lost = b1[row, k], b2[row, k], least[row, k] < -1e-3
    T = t[k]
    q = P[T[:, 0]] * (1 - b1 - b2)[:, None] + P[T[:, 1]] * b1[:, None] + P[T[:, 2]] * b2[:, None]
    if lost.any():
        q[lost] = P[cKDTree(np.c_[ring * LINES, line]).query(np.c_[x, y][lost] * [LINES, 1])[1]]
    return q


def smoother(free, mids, much):
    """A solver that evens the free places out among their neighbours, much at a time."""
    from scipy.sparse.linalg import splu
    w = near().tolil()
    # On the middle lines the other half's neighbour is one's own, mirrored.
    inner = np.r_[GRID[:, 1], GRID[:, LINES - 1]]
    edge = np.r_[GRID[:, 0], GRID[:, LINES]]
    for a, b in zip(edge, inner):
        if a >= 0 and b >= 0:
            w[a, b] = 2
    w = w.tocsr()
    solve = []
    for held in (True, False, False):                       # across, the middle lines are held where they are
        f = free.copy()
        f[mids] &= not held
        k = diags(f.astype(float)) @ w
        solve.append(splu((identity(N) + much * (diags(np.asarray(k.sum(1)).ravel()) - k)).tocsc()).solve)
    return lambda p: np.stack([solve[k](p[:, k]) for k in range(3)], 1)


def places(F):
    """What is fixed by the form itself: the lips, the lids' edge, the nostrils and the end of the neck."""
    p, fixed = np.zeros((N, 3)), np.zeros(N, bool)
    eye, nose = LOOPS["eye"], LOOPS["nose"]
    lips, t = F.lips(480), np.r_[np.interp(np.arange(CORNER + 1), *ALONG) / CORNER, (LINES - np.arange(CORNER + 1, LINES + 1)) / (LINES - CORNER)]
    p[GRID[0]] = np.stack([np.interp(t, np.linspace(0, 1, 481), lips[:, k]) for k in range(3)], 1)
    p[GRID[-1]] = F.foot(np.pi * np.linspace(0, 1, LINES + 1))
    m = eye.shape[1]
    phi = AHEAD - 360 * np.arange(m) / m                    # from ahead, down, back and up
    p[eye[LIDS]] = F.rim(phi, np.full(m, F.r + F.d["eye"]["lid"] * .8))
    at_, way = F.nose()
    side = unit(np.cross([0, 1, 0], way))
    up, k = np.cross(way, side), nose.shape[1]
    b = np.radians(225 + 360 * np.arange(k) / k)             # its box starts below, on the inner side
    w, h = F.d["nostril"]
    # A slanted comma: long and low, its outer end higher and drawn out thin.
    lean, x, y = np.radians(F.d.get("slant", 0)), np.cos(b) * w, np.sin(b) * h
    y = y * (1 - .45 * step(x, 0, w)) + .22 * h * step(x, -.2 * w, w)
    p[nose[WINGS]] = F.onto(at_ + (np.cos(lean) * x - np.sin(lean) * y)[:, None] * side + (np.sin(lean) * x + np.cos(lean) * y)[:, None] * up)
    for i in (GRID[0], GRID[-1], eye[LIDS], nose[WINGS]):
        fixed[i] = True
    return p, fixed


SHOULDER = 51              # from this ring on the grid simply runs down the neck


def lay(F, turns=6):
    """The grid laid evenly over a form. Returns the places of half a head."""
    p, fixed = places(F)
    eye, nose, lip = LOOPS["eye"], LOOPS["nose"], LOOPS["lip"]
    r, c = np.nonzero(GRID >= 0)
    q = np.zeros((N, 3))
    q[GRID[r, c]] = start(F, r, c)
    q[fixed] = p[fixed]
    p = q
    mids = np.r_[GRID[:, 0], GRID[:, LINES]]
    mids = mids[mids >= 0]
    # Draw the grid over until the gaps left for eye and nostril lie where this one has them.
    shown = GRID[GRID >= 0]
    shown = shown[~fixed[shown]]
    for ring, goal, wide in ((eye[0], F.eye + F.axis * F.r * .5, 9.0), (nose[0], p[nose[WINGS]].mean(0), 3.2)):
        for _ in range(12):
            mid = p[ring].mean(0)
            w = np.exp(-((p[shown] - mid) ** 2).sum(1) / wide ** 2) * step(cKDTree(p[GRID[0]]).query(p[shown])[0], .3, 5 if wide > 4 else 3)
            p[shown] = F.onto(p[shown] + (goal - mid) * .3 * w[:, None], 1, 2.0)
            p[mids, 0] = 0
    for rings, many in ((eye, LIDS), (nose, WINGS)):
        for i in range(1, many):
            s = i / many
            p[rings[i]] = p[rings[0]] * (1 - s) + p[rings[many]] * s
    hidden = np.zeros(N, bool)
    for i in (eye[LIDS + 1:], nose[WINGS + 1:], lip[1:], LOOPS["pit"]):
        hidden[i] = True
    free = ~fixed & ~hidden
    mids = np.r_[GRID[:, 0], GRID[:, LINES]]
    mids = mids[mids >= 0]
    # Only a little evening out, and tied to where it began: left to itself the grid would slip off the head like a rubber band
    # off a ball, forward over the corners of the mouth.
    first, tie = p.copy(), HOLD
    ease = smoother(free, mids, .5)
    for i in range(turns):
        p[free] = (ease(p) * (1 - tie) + first * tie)[free]
        p[mids, 0] = 0
        p[free] = F.onto(p[free], 2, 4.0)
        p[mids, 0] = 0
    # Round the nostrils and the eyes it may settle fully: the grid about them holds it in place.
    r, c = np.full(N, 99), np.full(N, 99)
    a, b = np.nonzero(GRID >= 0)
    r[GRID[a, b]], c[GRID[a, b]] = a, b
    here = free & (r <= 12) & (c <= 11)
    here[nose[1:WINGS]] = True
    there = np.zeros(N, bool)
    there[eye[1:LIDS]] = True
    there |= free & (r >= EYE[0] - 3) & (r <= EYE[1] + 2) & (c >= EYE[2] - 3) & (c <= EYE[3] + 3)
    for some, times in ((here, 30), (there, 25)):
        ease = smoother(some, mids, 3.0)
        for _ in range(times):
            p[some] = (ease(p) * (1 - tie) + first * tie)[some]
            p[mids, 0] = 0
            p[some] = F.onto(p[some], 1, 2.0)
            p[mids, 0] = 0
    p = unfolded(F, p)
    p[free] = F.onto(p[free], 4)
    p[mids, 0] = 0
    for foot, way, wide in F.d["horns"]:                      # soft points of skin over the eyes
        foot, way = np.array(foot, float), np.array(way, float)
        w, c = way / np.linalg.norm(way), p - foot
        d = np.linalg.norm(c - (c @ w)[:, None] * w, axis=1)
        k = np.clip(1 - d / wide, 0, 1) ** 1.25 * (np.linalg.norm(c, axis=1) < wide * 2.2) * free
        p = p + way * k[:, None]
    for line, way, wide in F.d.get("brows", []):              # a heavy blunt ridge: the skin along a line lifted, with no point to it
        line, d = np.array(line, float), np.full(len(p), 1e3)
        for a, b in zip(line, line[1:]):
            h = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
            d = np.minimum(d, np.linalg.norm(p - a - h[:, None] * (b - a), axis=1))
        p = p + np.array(way, float) * (np.maximum(1 - (d / wide) ** 2, 0) ** 1.6 * free)[:, None]
    return turned_in(F, p)


def unfolded(F, p):
    """Winslow's way of evening a grid out, which cannot fold it: used on the rings round eye and nostril."""
    patches = []
    for loops, many in ((LOOPS["eye"], LIDS), (LOOPS["nose"], WINGS)):
        i = np.arange(1, many)
        o = lambda a, b: np.roll(loops, -b, 1)[i + a].ravel()
        patches.append(tuple(o(a, b) for a, b in ((0, 0), (-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1))) + (40,))
    # The seam between the grid and the eye's own rings goes to the middle of its neighbours, in between.
    seam, w = LOOPS["eye"][0], near()
    w = diags(1 / np.asarray(w.sum(1)).ravel()) @ w
    for _ in range(5):
        for *who, times in patches:
            winslow(F, p, *who, times // 4)
        for _ in range(3):
            p[seam] += ((w @ p)[seam] - p[seam]) * .7
            p[seam] = F.onto(p[seam], 1, 1.0)
    return p


def winslow(F, p, me, u, d, l, q, ul, uq, dl, dq, turns):
    mid = np.zeros(N, bool)
    m = np.r_[GRID[:, 0], GRID[:, LINES]]
    mid[m[m >= 0]] = True
    mid = me[mid[me]]
    for i in range(turns):
        P = np.r_[p, p * [-1, 1, 1]]
        x, y = (P[d] - P[u]) / 2, (P[q] - P[l]) / 2
        aa, bb, cc = (y * y).sum(1), (x * y).sum(1), (x * x).sum(1)
        new = (aa[:, None] * (P[d] + P[u]) + cc[:, None] * (P[q] + P[l]) - bb[:, None] / 2 * (P[dq] - P[dl] - P[uq] + P[ul])) / (2 * (aa + cc))[:, None]
        p[me] += (new - p[me]) * .6
        p[mid, 0] = 0
        if i % 4 == 3:
            p[me] = F.onto(p[me], 1, 1.0)
            p[mid, 0] = 0


def folded(F, p):
    """How many quads of half a head lie with their backs outward."""
    q = QUADS[~np.isin(QUADS, np.r_[LOOPS["eye"][LIDS + 1:].ravel(), LOOPS["nose"][WINGS + 1:].ravel(), LOOPS["lip"][1:].ravel(), LOOPS["pit"]]).any(1)]
    n = np.cross(p[q[:, 2]] - p[q[:, 0]], p[q[:, 3]] - p[q[:, 1]])
    s = (n * F.slope(p[q].mean(1))).sum(1)
    bad = s * np.sign(np.median(s)) <= 0
    return int(bad.sum()), p[q[bad]].mean(1).round(1)


def turned_in(F, p):
    """What lies out of sight: the lids' edge rolled in against the eyeball, the pits of the nose, and the lips, each rolled in and
    past the other, so that no crack between them shows the inside of the head."""
    eye, nose, lip, lid = LOOPS["eye"], LOOPS["nose"], LOOPS["lip"], F.d["eye"]["lid"]
    m = eye.shape[1]
    phi = AHEAD - 360 * np.arange(m) / m
    edge = np.full(m, lid * .8)
    for i, (deep, less) in enumerate(((.38, -.8), (.02, -4.5), (-.25, -13))):
        p[eye[LIDS + 1 + i]] = F.rim(phi, F.r + (edge if deep > 0 else lid) * deep, less)
    at_, way = F.nose()
    edge = p[nose[WINGS]]
    mid = edge.mean(0)
    back = unit(np.array([way[0] * .6, -.12, way[2]]))
    p[nose[WINGS + 1]] = mid + (edge - mid) * .84 - back * .40
    p[nose[WINGS + 2]] = mid + (edge - mid) * .60 - back * 1.15
    p[LOOPS["pit"]] = mid - back * 1.6
    line = p[lip[0]]
    out = np.gradient(line, axis=0)
    out = unit(np.c_[-out[:, 2], 0 * out[:, 0], out[:, 0]] + 1e-9)
    out *= np.sign((out * (line - [0, 0, F.d["middle"] - 4])).sum(1) + 1e-9)[:, None]
    out[0], out[-1] = (0, 0, 1), (0, 0, 1)
    out[CORNER] = unit(out[CORNER - 1] + out[CORNER + 1])
    turn = np.where(np.arange(LINES + 1) < CORNER, -1, 1) * (np.arange(LINES + 1) != CORNER)
    # Near the corner there is less room.
    room = np.minimum(np.abs(np.arange(LINES + 1) - CORNER) / 5, 1)
    for i, (deep, rise) in enumerate(((.16, .10), (.42, .34), (.95, .70))):
        q = line - out * deep * (.35 + .65 * room)[:, None]
        q[:, 1] += turn * rise * room
        q[[0, -1], 0] = 0
        p[lip[i + 1]] = q
    return p


def lines_and_rings():
    """For each place of the joined halves: its ring and line on the grid, and how much it is out in the open (0 where it is
    rolled in out of sight)."""
    ring, line, seen = np.zeros(N), np.zeros(N), np.ones(N)
    r, c = np.nonzero(GRID >= 0)
    ring[GRID[r, c]], line[GRID[r, c]] = r, c
    for name, box, many in (("eye", EYE, LIDS), ("nose", NOSE, WINGS)):
        loops = LOOPS[name]
        for i in range(1, len(loops)):
            s = min(i / many, 1)
            ring[loops[i]] = ring[loops[0]] * (1 - s) + (box[0] + box[1]) / 2 * s
            line[loops[i]] = line[loops[0]] * (1 - s) + (box[2] + box[3]) / 2 * s
        seen[loops[many + 1:]] = 0
    ring[LOOPS["pit"]], line[LOOPS["pit"]], seen[LOOPS["pit"]] = (NOSE[0] + NOSE[1]) / 2, (NOSE[2] + NOSE[3]) / 2, 0
    for i in range(1, INNER + 1):
        ring[LOOPS["lip"][i]], line[LOOPS["lip"][i]], seen[LOOPS["lip"][i]] = -i, np.arange(LINES + 1), 0
    _, _, of, _ = whole(np.zeros((N, 3)))
    return ring[of], line[of], seen[of]


def finer(q, n):
    """One step of Catmull and Clark: the new quads, and a matrix that makes the new places (or anything else known at the old
    ones) from the old."""
    e = np.sort(np.concatenate([q[:, [i, (i + 1) % 4]] for i in range(4)]), 1)
    e, back, count = np.unique(e, axis=0, return_inverse=True, return_counts=True)
    back = back.ravel().reshape(4, -1).T                          # each quad's four edges
    f, m = len(q), len(e)
    faces = csr_matrix((np.full(4 * f, .25), (np.repeat(np.arange(f), 4), q.ravel())), (f, n))
    ends = csr_matrix((np.full(2 * m, .5), (np.repeat(np.arange(m), 2), e.ravel())), (m, n))
    touch = csr_matrix((np.ones(4 * f), (back.ravel(), np.repeat(np.arange(f), 4))), (m, f))
    rim = count == 1
    edges = diags(np.where(rim, 1, .5)) @ ends + diags(np.where(rim, 0, .25)) @ touch @ faces
    of_f = csr_matrix((np.ones(4 * f), (q.ravel(), np.repeat(np.arange(f), 4))), (n, f))
    of_e = csr_matrix((np.ones(2 * m), (e.ravel(), np.repeat(np.arange(m), 2))), (n, m))
    k = np.maximum(np.asarray(of_f.sum(1)).ravel(), 1)
    inner = diags(1 / k ** 2) @ of_f @ faces + diags(2 / k ** 2) @ of_e @ ends + diags((k - 3) / k)
    edge = np.zeros(n, bool)
    edge[e[rim]] = True
    outer = .5 * diags(np.ones(n)) + .5 * diags(1 / np.maximum(np.asarray((of_e @ diags(rim.astype(float))).sum(1)).ravel(), 1)) @ of_e @ diags(rim.astype(float)) @ ends
    old = diags((~edge).astype(float)) @ inner + diags(edge.astype(float)) @ outer
    new = np.stack([np.stack([q[:, i], n + back[:, i], n + m + np.arange(f), n + back[:, (i - 1) % 4]], 1) for i in range(4)], 1).reshape(-1, 4)
    return new, vstack([old, edges, faces]).tocsr()


def fine(levels=3):
    """The whole head's quads finely divided, with the matrix from the places of the joined halves to the fine ones, and, for
    pictures, which old quad each new one is in and where its corners are in it."""
    v, q, of, side = whole(np.zeros((N, 3)))
    n, m = len(v), None
    face, spot = np.arange(len(q)), np.tile(np.array([[0, 0], [1, 0], [1, 1], [0, 1.]]), (len(q), 1, 1))
    for _ in range(levels):
        q, a = finer(q, n)
        n, m = a.shape[0], a if m is None else (a @ m).tocsr()
        c = spot
        mid = c.mean(1, keepdims=True)
        half_ = (c + np.roll(c, -1, 1)) / 2
        spot = np.stack([np.stack([c[:, i], half_[:, i], mid[:, 0], half_[:, i - 1]], 1) for i in range(4)], 1).reshape(-1, 4, 2)
        face = np.repeat(face, 4)
    return q, m, face, spot


def whole(p):
    """Both halves joined: places, quads, and for each place which one of the half it came from and on which side."""
    mid = np.zeros(N, bool)
    m = np.r_[GRID[:, 0], GRID[:, LINES], LOOPS["lip"][:, 0], LOOPS["lip"][:, LINES]]
    mid[m[m >= 0]] = True
    other = np.where(mid, np.arange(N), 0)
    other[~mid] = N + np.arange((~mid).sum())
    of = np.r_[np.arange(N), np.nonzero(~mid)[0]]
    side = np.r_[np.where(mid, 0, 1), -np.ones((~mid).sum(), int)]
    q = np.r_[QUADS, other[QUADS][:, ::-1]]
    v = p[of] * np.c_[np.where(side < 0, -1, 1), np.ones(len(of)), np.ones(len(of))]
    return v, q, of, side


# ---- the picture layout ------------------------------------------------------------------------------------------
# What else is in the picture, as the middle and half the size of each square (v upward): the left eye and the right.
SHRINK, LEAN = .982, -42.0
EYES = ((.874, .372), (.874, .124))
EYE_HALF = .122


def layout():
    z = np.load(KEPT)
    return z["uv"].astype(float), z["canon"].astype(float), z["quads"]


def unroll():
    """The shared layout: the hide laid flat like a rug, cut along the throat, and kept beside the bodies."""
    import bpy
    F = Form()
    v, q, of, side = whole(lay(F))
    # The neck needs less of the picture than the face does.
    low = np.maximum(-5.0 - v[:, 1], 0)
    w = v.copy()
    w[:, 1] += low * .15
    k = 1 - .22 * step(low, 0, 5)
    w[:, 0] *= k
    w[:, 2] = -1 + (w[:, 2] + 1) * k
    bpy.ops.wm.read_factory_settings(use_empty=True)
    me = bpy.data.meshes.new("m")
    me.from_pydata(w.tolist(), [], q.tolist())
    ob = bpy.data.objects.new("m", me)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    throat = np.zeros(len(v), bool)
    throat[np.r_[GRID[:, LINES], LOOPS["lip"][:, LINES]]] = True
    for e in me.edges:
        e.use_seam = bool(throat[e.vertices[0]] and throat[e.vertices[1]])
    me.uv_layers.new(name="UVMap")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.unwrap(method="MINIMUM_STRETCH", fill_holes=False, margin=0, iterations=200)
    bpy.ops.object.mode_set(mode="OBJECT")
    uv = np.zeros(len(me.loops) * 2, np.float32)
    me.uv_layers[0].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 4, 2).astype(float)
    a, b = uv[:, 2] - uv[:, 0], uv[:, 3] - uv[:, 1]
    turned = (a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0])
    print("%d quads turned over, %.0f%% of the square used" % ((turned * np.sign(np.median(turned)) <= 0).sum(), 50 * np.abs(turned).sum()))
    # Turned so that the snout lies one way whatever way it came out, and up against the left and lower edges; v runs upward.
    at_ = lambda place: uv.reshape(-1, 2)[np.argmax(q.ravel() == place)]
    way = at_(GRID[RINGS, 0]) - at_(GRID[0, 0])
    a = np.radians(LEAN) - np.arctan2(way[1], way[0])
    uv = uv @ np.array([[np.cos(a), np.sin(a)], [-np.sin(a), np.cos(a)]])
    low, high = uv.reshape(-1, 2).min(0), uv.reshape(-1, 2).max(0)
    uv = (uv - low) / (high - low).max() * SHRINK + .004
    np.savez_compressed(KEPT, uv=uv.astype(np.float32), canon=v.astype(np.float32), quads=q.astype(np.int32))


if __name__ == "__main__":
    unroll()
