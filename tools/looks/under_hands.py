"""The hands of a bare body (under.py): the clothed figure's own, cut straight where a sleeve hid the rest and sewn to the arms.

They were made to end in a sleeve, in tatters. So a little further out, where a hand is whole all round, it is cut straight
through, the arm of the anatomy a little above that, and between the two goes a skin of its own that turns the one into the
other. With the shirt off the figure's hands are left out, and these are seen in their place: the same hands, on the same bones.
"""
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree

from under_fit import smooth
from under_neck import joined, sliced

MANY = 24          # Corners round a wrist.


def open_edges(tris):
    """Where a skin ends: from each corner to the next along edges with one side only."""
    e = np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]])
    there = set(map(tuple, e.tolist()))
    return {a: b for a, b in there if a != b and (b, a) not in there}


def rim(tris, first, turn, reach):
    """The new corners along a cut, by how far round they are. Of what lies inside another nothing is taken."""
    ids = np.unique(tris[tris >= first])
    ids = ids[np.argsort(turn[ids])]
    near = np.array([reach[ids][abs((turn[ids] - a + 180) % 360 - 180) < 25].max() for a in turn[ids]])
    return ids[reach[ids] > .72 * near]


def closed(tris, ring, most=16):
    """Triangles for the small holes of a skin, and for those that a cut went through (ring: the corners along the cut)."""
    after, out = open_edges(tris), []
    beside = {}
    for a, b in zip(ring, np.roll(ring, -1)):
        beside[a], beside[b, 0] = b, a
    while after:
        a, b = next(iter(after.items()))
        chain = [a]
        while b in after and b != a and len(chain) < 400:
            chain.append(b)
            b = after[b]
        chain.append(b)
        whole = b == a
        for x in chain:
            after.pop(x, None)
        if whole:
            on = [i for i, x in enumerate(chain[:-1]) if x in beside]
            if not on:
                parts = [chain[:-1]]
            else:                                   # Round the cut: what goes from one of its corners to another by old ones.
                c = chain[:-1]
                c = c[on[0]:] + c[:on[0]] + [c[on[0]]]
                on = [i for i, x in enumerate(c) if x in beside]
                parts = [c[i:j + 1] for i, j in zip(on, on[1:]) if j - i > 1]
        else:
            parts = [chain]
        for q in parts:
            if 3 <= len(q) <= most:
                out += [(q[0], q[i + 1], q[i]) for i in range(1, len(q) - 1)]
    return np.array(out, int).reshape(-1, 3)


def turned(ring, turn):
    """A ring started at the back (-180 degrees) and going up from there, with how far round each of its corners is."""
    if np.sum((np.roll(turn[ring], -1) - turn[ring] + 180) % 360 - 180) < 0:
        ring = ring[::-1]
    ring = np.roll(ring, -int(np.argmin(turn[ring])))
    a = np.maximum.accumulate(turn[ring])
    return ring, a + np.arange(len(a)) * 1e-6


def zipped(la, ta):
    """Two rings of corners sewn together by how far round each lies. Triangles of (which ring, which corner)."""
    n, m = len(la), len(ta)
    la, ta = np.r_[la, la[0] + 360], np.r_[ta, ta[0] + 360]
    i = j = 0
    out = []
    while i < n or j < m:
        if j == m or (i < n and la[i + 1] <= ta[j + 1]):
            out.append(((0, i), (0, i + 1), (1, j)))
            i += 1
        else:
            out.append(((0, i), (1, j + 1), (1, j)))
            j += 1
    return out


def hands(skin, new, gear, hand, around, k, joint="Hand", after="Elbow", steps=(-.016, .034), of=None, side=None):
    """Cuts the arms of the skin, or the legs for feet. gear: a skin with hands on it, and hand: which of its triangles those are.
    side: which half each of its triangles is of (-1 left), if that isn't plain. joint: the bone they turn on, and after: the one before it. steps: where along the arm from there they may be cut. of: which
    of the skin's corners are such a limb, if not the arms. Gives for each side the corners that are new, their triangles (corners of the skin first), the
    same laid flat (a hand as in the figure's own picture), weights by the figure's bones, and which triangles are the hand's."""
    gp, gt, guv, gw = gear
    steps_ = steps
    side = np.where(gp[gt].mean(1)[:, 0] < 0, -1, 1) if side is None else side
    out = []
    of = of or (lambda skin: skin.arm > .5)
    for s in "LR":
        at, axis = new[joint + s], new[joint + s] - new[after + s]
        axis = axis / np.linalg.norm(axis)
        half = -1 if s == "L" else 1
        round_ = lambda q: around(q, at, axis, np.array([0, 0, 1.]))
        r = np.random.default_rng(0).dirichlet((1, 1, 1), 20)
        cloud = lambda t: np.einsum("kc,tcu->tku", r, gp[t]).reshape(-1, 3)
        mine = hand & (side == half)
        # Its narrowest place, and from there on how far up it still goes, every way round. It is cut where it is whole.
        along, turn, reach, _ = round_(cloud(gt[mine]))
        steps = np.arange(*steps_, .004) * k
        wide = [np.median(reach[i]) if (i := abs(along - x) < .004 * k).sum() > 40 else 9 for x in steps]
        cut = steps[int(np.argmin(wide))]
        mine &= round_(gp[gt].mean(1))[0] >= cut
        along, turn, reach, _ = round_(cloud(gt[mine]))
        whole = np.array([along[abs((turn - a + 180) % 360 - 180) < 10].min(initial=9) for a in range(0, 360, 15)])
        end = np.percentile(whole, 95) + .004 * k
        # One skin of it, without the seams of its picture.
        _, one, weld = np.unique(np.round(gp, 5), axis=0, return_index=True, return_inverse=True)
        weld = weld.reshape(-1)
        t, c = weld[gt[mine]], gt[mine]
        good = (t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])
        t, c = t[good], c[good]
        q, w = gp[one], gw[one]
        over = end - round_(q)[0]
        t, c, ends, flat = sliced(t, c, np.where(abs(over) < 1e-6, 1e-6, over), len(guv))
        first = len(q)
        q, w, uv = joined(q, ends), joined(w, ends), joined(guv, flat)
        along, turn, reach, _ = round_(q)
        edge, ta = turned(rim(t, first, turn, reach), turn)
        mend = closed(t, edge)
        # The arm ends a little above, on its way to being as wide as the hand.
        start = end - .040 * k
        a_, turn_, reach_, out_ = round_(skin.p)
        limb = of(skin) & (skin.sign * half > 0) & (a_ > -.25 * k)
        if joint != "Hand":
            # A shin may stand a little beside the foot: it is led there from the knee on.
            near = limb & (abs(a_ - start) < .020 * k)
            off = q[edge].mean(0) - axis * .040 * k - (skin.p[near].min(0) + skin.p[near].max(0)) / 2
            off -= axis * (off @ axis)
            skin.p = skin.p + np.outer(smooth(start - .32 * k, start, a_) * limb, off)
            a_, turn_, reach_, out_ = round_(skin.p)
        i = limb & (abs(a_ - start) < .012 * k)
        table = lambda a, v, wide=14: np.array([np.median(v[j]) if (j := abs((a - x + 180) % 360 - 180) < wide).any() else np.nan for x in np.arange(MANY) * 360 / MANY - 180])
        own, goal = [ndimage.gaussian_filter1d(np.interp(np.arange(MANY), np.nonzero(np.isfinite(v))[0], v[np.isfinite(v)], period=MANY), 1, mode="wrap") for v in (table(turn_[i], reach_[i]), table(ta, reach[edge]))]
        read = lambda v, a: np.interp(a, np.arange(MANY) * 360 / MANY - 180, v, period=360)
        shift = (read(goal, turn_) - read(own, turn_)) * (.55 if joint == "Hand" else .9) * smooth(start - (.10 if joint == "Hand" else .18) * k, start, a_) * limb
        skin.p = skin.p + out_ / np.maximum(reach_, 1e-6)[:, None] * shift[:, None]
        before = len(skin.p)
        a_ = round_(skin.p)[0]
        skin.slice(np.where(limb, np.where(abs(a_ - start) < 1e-6, 1e-6, a_ - start), -1))
        turn_ = round_(skin.p)[1]
        arm, la = turned(rim(skin.tris, before, turn_, round_(skin.p)[2]), turn_)
        # Between them rings of its own, leaving the one and coming to the other along the arm.
        ways = np.arange(MANY) * 360. / MANY - 180 + 180. / MANY
        way = lambda a, v: np.stack([np.interp(ways, a, v[:, i], period=360) for i in range(v.shape[1])], 1)
        A, B, wa, wb = way(la, skin.p[arm]), way(ta, q[edge]), way(la, skin.w[arm]), way(ta, w[edge])
        rows = []
        for u in (.25, .5, .75):
            go = np.outer(((B - A) @ axis), axis)
            rows.append(A * (1 + 2 * u) * (1 - u) ** 2 + go * u * (1 - u) ** 2 + B * u * u * (3 - 2 * u) - go * u * u * (1 - u))
        used = np.unique(t)
        into = np.full(len(q), -1)
        into[used] = np.arange(len(used))
        n, m = len(skin.p), len(used)
        P = np.concatenate([q[used], *rows])
        W = np.concatenate([w[used], *[wa * (1 - u) + wb * u for u in (.25, .5, .75)]])
        rings = [(arm, la)] + [(n + m + i * MANY + np.arange(MANY), ways) for i in range(3)] + [(n + into[edge], ta)]
        girth = 2 * np.pi * np.median(goal) / 360
        T, C, laid, at_ = [into[t] + n], [], [], 0
        for i, (ids, a) in enumerate(rings):
            laid.append(np.stack([(np.r_[a, a[0] + 360] + 180) * girth, np.full(len(a) + 1, i * .010 * k)], 1))
        starts = np.r_[0, np.cumsum([len(x) for x in laid])]
        for i in range(4):
            (low, a), (top, b) = rings[i], rings[i + 1]
            z = zipped(a, b)
            T.append(np.array([[(low, top)[g][j % len((low, top)[g])] for g, j in tri] for tri in z]))
            C.append(np.array([[starts[i + g] + j for g, j in tri] for tri in z]))
        # The holes, each triangle laid flat by itself in its own shape.
        ab, ac = q[mend[:, 1]] - q[mend[:, 0]], q[mend[:, 2]] - q[mend[:, 0]]
        wide = np.maximum(np.linalg.norm(ab, axis=1), 1e-5)
        along_ = (ac * ab).sum(1) / wide
        high = np.sqrt(np.maximum((ac ** 2).sum(1) - along_ ** 2, (.1 * wide) ** 2))
        flat_mend = np.stack([np.stack([0 * wide, 0 * wide], 1), np.stack([wide, 0 * wide], 1), np.stack([along_, high], 1)], 1)
        T.append(into[mend] + n), C.append(starts[-1] + np.arange(mend.size).reshape(-1, 3)), laid.append(flat_mend.reshape(-1, 2))
        strip_t, strip_c = np.concatenate(T[1:]), np.concatenate(C)
        # Facing out, as the arm does.
        pts = np.concatenate([skin.p, P])
        f = np.cross(pts[strip_t[:, 1]] - pts[strip_t[:, 0]], pts[strip_t[:, 2]] - pts[strip_t[:, 0]])
        wrong = (f * round_(pts[strip_t].mean(1))[3]).sum(1) < 0
        strip_t[wrong], strip_c[wrong] = strip_t[wrong][:, ::-1], strip_c[wrong][:, ::-1]
        flat_ids = np.unique(c)
        c = np.searchsorted(flat_ids, c)
        # Where the rings between are on the paintings: straight on from the arm.
        near = np.nonzero(of(skin) & (skin.sign * half > 0) & (abs(round_(skin.p)[0] - start) < .06 * k))[0]
        on, *_ = np.linalg.lstsq(np.c_[skin.p[near], np.ones(len(near))], skin.painted[near], rcond=None)
        skin.ends[s if joint == "Hand" else joint + s] = end
        a_ = round_(skin.p)[0]
        limb = of(skin) & (skin.sign * half > 0) & (a_ > -.25 * k)
        skin.like = np.where(limb, smooth(end - .060 * k, end - .010 * k, a_), skin.like)
        hand_t = len(t)
        out.append(dict(p=P, w=W, t=np.concatenate([T[0], strip_t]), c=np.concatenate([c, strip_c + len(flat_ids)]),
                        flat=np.concatenate([uv[flat_ids], np.concatenate(laid)]), palm=np.arange(hand_t + len(strip_t)) < hand_t, base=n,
                        painted=np.c_[P, np.ones(len(P))] @ on))
    return out
