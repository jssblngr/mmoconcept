"""The grid every Thoom's head is laid on, both bodies and all their faces: 80 lines run from the lips back to the neck,
and 60 rings cross them. Rings of their own go round each eye and nostril. Because they all share it they share one picture
layout, and so the eight markings.

    python3 tools/looks/thoom_mesh.py        # lays the layout out once and keeps it in tools/looks/people/thoom.npz

Half a head is worked, from the line over the crown to the line under the throat, and then mirrored.
"""
import os
import sys
from pathlib import Path

import numpy as np
from scipy.sparse import coo_matrix, csr_matrix, diags, identity, vstack

from scipy.spatial import cKDTree

from thoom_shape import Form, bump, step, unit

HERE = Path(__file__).resolve().parent
KEPT = HERE / "people" / "thoom.npz"
CACHE = Path(os.environ.get("FACES_CACHE", "/tmp"))
RINGS, LINES, CORNER = 60, 40, 24               # rings from lips to neck; lines on half a head; the one at the corner of the mouth
EYE = (9, 25, 6, 20)                           # rings and lines the eye's own rings replace
NOSE = (4, 8, 1, 5)
LIDS, WINGS = 10, 4                             # rings from the grid in to the edge of the lids, and of the nostril
TUCK = 3                                        # rings that turn in under a lid
AHEAD = 8                                       # where round the eye its box begins: a little above straight ahead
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


def globe(r, j, F):
    """Where a crossing of the grid lies on a globe round the head: the rings close in on the mouth at one end and on the
    neck at the other, long over the crown and short under the throat."""
    zm, zk = np.tan(np.radians(-28) / 2), np.tan(np.radians(-118) / 2)       # both poles in the middle plane, seen from behind
    u = np.interp(r / SHOULDER, [0, .12, .40, .75, 1], [-1.75, -1.15, -.25, .40, 1.05])
    turn = np.pi * np.interp(j, [0, CORNER, LINES], [0, .60, 1])
    w = np.exp(u + 1j * turn)
    z = (zm - w * zk) / (1 - w + 1e-9)
    # Back from the plane to the globe: the real line is the middle plane, ahead at 0 and up for positive.
    d = 1 + np.abs(z) ** 2
    ahead, up, across = (1 - np.abs(z) ** 2) / d, 2 * z.real / d, 2 * np.abs(z.imag) / d
    return np.stack([across, up, ahead], -1)


def smoother(free, mids, much):
    """A solver that evens the free places out among their neighbours, much at a time."""
    from scipy.sparse.linalg import splu
    w = near().tolil()
    # Behind the corner of the mouth a ring would pull itself forward over the ones before it. There it hardly pulls at all.
    for r in range(4, RINGS):
        for c in range(max(CORNER - 14, 0), min(CORNER + 14, LINES)):
            a, b = GRID[r, c], GRID[r, c + 1]
            if a >= 0 and b >= 0:
                w[a, b] = w[b, a] = 1 - .97 * np.exp(-((c + .5 - CORNER) / 6) ** 2) * np.exp(-(max(r - 4, 0) / 13) ** 2)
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
    p[GRID[0]] = np.r_[F.lips(CORNER), F.lips(LINES - CORNER)[::-1][1:]]
    p[GRID[-1]] = F.foot(np.pi * np.linspace(0, 1, LINES + 1))
    m = eye.shape[1]
    phi = AHEAD - 360 * np.arange(m) / m                    # from ahead, down, back and up
    p[eye[LIDS]] = F.rim(phi, np.full(m, F.r + F.d["eye"]["lid"] * .8))
    at_, way = F.nose()
    side = unit(np.cross([0, 1, 0], way))
    up, k = np.cross(way, side), nose.shape[1]
    b = np.radians(225 + 360 * np.arange(k) / k)             # its box starts below, on the inner side
    w, h = F.d["nostril"][2:4]
    # A slanted comma: long and low, its outer end higher and drawn out thin.
    lean, x, y = np.radians(F.d.get("slant", 0)), np.cos(b) * w, np.sin(b) * h
    y = y * (1 - .45 * step(x, 0, w)) + .22 * h * step(x, -.2 * w, w)
    p[nose[WINGS]] = F.onto(at_ + (np.cos(lean) * x - np.sin(lean) * y)[:, None] * side + (np.sin(lean) * x + np.cos(lean) * y)[:, None] * up)
    # Three rings round the lips, each a little further off, fanned out round the corner: evened out by itself the grid
    # would fold there.
    line = p[GRID[0]]
    c = np.arange(LINES + 1)
    way = np.gradient(line, axis=0) * np.where(c <= CORNER, 1, -1)[:, None]
    way[CORNER] = line[CORNER] - (line[CORNER - 1] + line[CORNER + 1]) / 2
    way[[0, -1]] = (1, 0, 0)
    n = unit(F.slope(line + unit(F.slope(line)) * .02))
    n[:, 1] *= .3                                            # a lip rolls in; the cheek beside it does not
    n = unit(n)
    way = unit(way - n * (way * n).sum(1)[:, None])
    up = np.cross(n, way)
    up *= np.sign(up[:, 1])[:, None]
    fan = np.radians(np.interp(np.abs(c - CORNER), [0, 1, 2, 3, 4], [0, 48, 78, 88, 90])) * np.where(c <= CORNER, 1, -1)
    for i, far in enumerate(((.40, .16), (.88, .34), (1.45, .55))):
        d = np.interp(np.abs(c - CORNER), [0, 9], far[::-1])[:, None]
        q = F.onto(line + (np.cos(fan)[:, None] * way + np.sin(fan)[:, None] * up) * d, 5, .5)
        q[[0, -1], 0] = 0
        p[GRID[i + 1]] = q
        fixed[GRID[i + 1]] = True
    for i in (GRID[0], GRID[-1], eye[LIDS], nose[WINGS]):
        fixed[i] = True
    return p, fixed


SHOULDER = 51              # from this ring on the grid simply runs down the neck


def lay(F, turns=26):
    """The grid laid evenly over a form. Returns the places of half a head."""
    p, fixed = places(F)
    eye, nose, lip = LOOPS["eye"], LOOPS["nose"], LOOPS["lip"]
    r, c = np.nonzero(GRID >= 0)
    way = globe(r, c, F)
    o = np.array([0, -4.0, 5.0])
    lo, hi = np.full(len(r), 1.0), np.full(len(r), 32.0)
    first = F.inside(o + way * 32.0) > 0
    for x in np.linspace(32, 1, 63):                         # the outermost skin along each line from the middle
        hit = first & (F.inside(o + way * x) < 0)
        lo[hit], first[hit] = x, False
    q = np.zeros((N, 3))
    q[GRID[r, c]] = o + way * lo[:, None]
    # The neck: level rings, from a tilted one under the jaw.
    from thoom_shape import at
    a = np.pi * c / LINES
    foot, s = F.foot(a), np.clip((r - SHOULDER) / (RINGS - SHOULDER), 0, 1)
    nape, throat = F.d["shoulder"]
    y = ((nape + throat) / 2 + (nape - throat) / 2 * np.cos(a)) * (1 - s) + foot[:, 1] * s
    mid, rx, rz = at(F.column, y).T
    ring = np.c_[np.sin(a) * rx, y, mid - np.cos(a) * rz]
    ring += (foot - ring) * step(s, .5, 1)[:, None]
    k = step(r, SHOULDER - 9, SHOULDER)[:, None]
    q[GRID[r, c]] = q[GRID[r, c]] * (1 - k) + ring * k
    # The first rings follow this one's own lips.
    pull = (p[GRID[3]] - q[GRID[3]])[c] * np.exp(-(np.maximum(r - 3, 0) / 9.0) ** 2)[:, None]
    q[GRID[r, c]] = F.onto(q[GRID[r, c]] + pull, 3, 3.0)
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
    # Only a little evening out: left to itself the grid would slip off the crown like a rubber band off a ball.
    ease = smoother(free, mids, 1.0)
    for i in range(turns):
        p[free] = ease(p)[free]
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
    corner = free & (r >= 4) & (r <= 16) & (c >= CORNER - 9) & (c <= CORNER + 9)
    for some, times in ((here, 50), (there, 25), (corner, 60)):
        ease = smoother(some, mids, 3.0)
        for _ in range(times):
            p[some] = ease(p)[some]
            p[mids, 0] = 0
            p[some] = F.onto(p[some], 1, 2.0)
            p[mids, 0] = 0
    p = unfolded(F, p)
    p[free] = F.onto(p[free], 4)
    p[mids, 0] = 0
    # In the crease behind the corner of the mouth "onto the skin" jumps from one wall to the other. There it is evened out freely.
    a, b = np.nonzero(GRID >= 0)
    crease = np.exp(-((b - CORNER) / 7.0) ** 2) * step(a, 7, 11) * (1 - step(a, 40, 50))
    w = near().tocsr()
    w = diags(1 / np.asarray(w.sum(1)).ravel()) @ w
    here = GRID[a, b][free[GRID[a, b]]]
    much = np.zeros(N)
    much[GRID[a, b]] = crease
    for _ in range(14 if F.d.get("even") else 0):              # only for one who needs it
        p[here] += ((w @ p)[here] - p[here]) * (.6 * much[here])[:, None]
    p[mids, 0] = 0
    return turned_in(F, p)


def unfolded(F, p, turns=160):
    """Winslow's way of evening a grid out, which cannot fold it at a sharp turn: used round the corner of the mouth."""
    # The other half's places come after this half's, so that the middle lines have neighbours on both sides.
    g = np.c_[GRID[:, 1] + N * (GRID[:, 1] >= 0), GRID, GRID[:, LINES - 1] + N * (GRID[:, LINES - 1] >= 0)]
    patches = []
    for top, low, left, times in ((2, 15, CORNER - 13, turns), (2, 50, CORNER - 4, turns)):
        r, c = np.nonzero(GRID >= 0)
        k = (r >= top) & (r <= low) & (c >= left) & (c <= (CORNER + 13 if low < 20 else LINES))
        r, c = r[k], c[k] + 1
        all_ = [(a, b) for a in (-1, 0, 1) for b in (-1, 0, 1)]
        whole_ = np.all([g[r + a, c + b] >= 0 for a, b in all_], 0)
        r, c = r[whole_], c[whole_]
        patches.append(tuple(g[r + a, c + b] for a, b in ((0, 0), (-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1))) + (times,))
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
    """What lies out of sight: the lids' edge rolled in against the eyeball, the lips rolled in behind each other, the pits of
    the nose."""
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
    out *= np.sign((out * (line - [0, 0, 8])).sum(1) + 1e-9)[:, None]
    out[0], out[-1] = (0, 0, 1), (0, 0, 1)
    out[CORNER] = unit(np.array([.7, 0, .7]))
    turn = np.where(np.arange(LINES + 1) < CORNER, 1, -1) * (np.arange(LINES + 1) != CORNER)
    # Near the corner there is less room.
    room = np.minimum(np.abs(np.arange(LINES + 1) - CORNER) / 5, 1)
    for i, (deep, rise) in enumerate(((.30, .06), (.75, .40), (1.5, .85))):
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
# What else is in the picture, as the middle and half the size of each square (v upward): her left eye, her right, and the
# strip of teeth and gums as left, low, right, high.
SHRINK, LEAN = .982, -42.0
EYES = ((.8936, .3193), (.8936, .1064))
EYE_HALF = .104
TEETH = (.906, .60, .991, .995)


def layout():
    z = np.load(KEPT)
    return z["uv"].astype(float), z["canon"].astype(float), z["quads"]


def unroll():
    """The shared layout: the hide laid flat like a rug, cut along the throat, and kept beside the bodies."""
    import bpy
    F = Form()
    v, q, of, side = whole(lay(F))
    # The neck needs less of the picture than the face does.
    low = np.maximum(-14.0 - v[:, 1], 0)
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
