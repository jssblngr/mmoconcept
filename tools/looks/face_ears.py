"""Long ears, like a leaf that stands out sideways: the Elves'."""
import numpy as np


def leaf(c, q, p, ear, tip=(16.5, -1.6, -13.0), high=5.0, belly=.55, cup=.7, thin=1.35, pull=1., thick=.15, sag=0., hang=1., bow=0.):
    """p with both ears drawn out to a point. c: the average man's places, q: quads, ear: which places are ears'.
    tip: where the point is, from between the eyes (centimetres: outward, up, forward). high: how tall it is where it
    leaves the head. thin: how soon it narrows. cup: how hollow it is.
    sag: how far its middle dips before it rises to the point. hang: how much of it is under that line, to one part over it.
    bow: how far it bends back on the way out. Its rim is put on that outline, its root stays
    where it was, and the skin between is bent as little as can be, so the folds inside are stretched along with it."""
    from collections import defaultdict
    from scipy.sparse import coo_matrix, diags
    from scipy.sparse.csgraph import connected_components, dijkstra
    from scipy.sparse.linalg import spsolve
    out = p.copy()
    for side in (1, -1):
        mine = ear & (c[:, 0] * side > 0)
        f = q[mine[q].all(1)]
        e = np.concatenate([f[:, [k, (k + 1) % 4]] for k in range(4)])
        pairs, n = np.unique(np.sort(e, 1), axis=0, return_counts=True)
        root = np.zeros(len(c), bool)
        root[pairs[n == 1]] = True
        near, faces = defaultdict(set), defaultdict(list)
        for a in f:
            for k in range(4):
                near[a[k]] |= {a[k - 1], a[(k + 1) % 4]}
                faces[a[k]].append(set(a))
        # The rim: from the hindmost place straight on along the edges, both ways, to the root.
        i = np.nonzero(mine)[0]
        start = i[np.argmin(c[i, 2])]
        arms = []
        for go in near[start]:
            path = [start, go]
            while not root[path[-1]] and len(near[path[-1]]) == 4:
                beside = set().union(*[a for a in faces[path[-1]] if path[-2] in a])
                path.append((near[path[-1]] - beside).pop())
            if root[path[-1]] and len(path) > 5:
                arms.append(path)
        top, low = sorted(arms, key=lambda a: -c[a[3], 1])
        flip = np.array([side, 1, 1.])
        P = p * flip
        foot = P[root].mean(0)
        way = np.array(tip) - foot
        long = np.hypot(way[0], way[2])
        out_ = np.array([way[0], 0, way[2]]) / long          # along the ear, level
        face = np.array([-out_[2], 0, out_[0]])               # the way it faces: forward, a little outward
        goal = {}
        for arm, up in ((top, 1), (low, -1)):
            at = P[arm]
            t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(at, axis=0), axis=1))]
            t = 1 - t / t[-1]                                  # 0 at the root, 1 at the point
            a, b = at[-1], np.array(tip)
            t0 = np.clip(((a - foot) @ out_) / long, 0, .3)
            u = t0 + (1 - t0) * t
            wide = high * (1 if up > 0 else hang) / (1 + hang) * ((1 - u) ** thin * (1 + belly * u * 2.2))
            mid = foot[1] + (tip[1] - foot[1]) * u - sag * np.sin(np.pi * u)
            g = foot + out_ * (long * u)[:, None]
            g[:, 1] = mid + up * wide
            g -= face * (bow * np.sin(np.pi * u))[:, None]
            g += face * (cup * np.sin(np.pi * np.clip(u, 0, 1) ** .7) * (1 - .4 * u))[:, None]
            w = np.clip(t / .25, 0, 1)[:, None]                # it leaves the head where it did
            g = at * (1 - w) + g * w
            for v, x in zip(arm, g):
                goal[v] = x
        goal[start] = np.array(tip)
        ids = np.nonzero(mine)[0]
        back = np.full(len(c), -1)
        back[ids] = range(len(ids))
        a, b = back[pairs].T
        w = 1 / np.linalg.norm(P[pairs[:, 0]] - P[pairs[:, 1]], axis=1).clip(.05)
        W = coo_matrix((np.r_[w, w], (np.r_[a, b], np.r_[b, a])), (len(ids),) * 2).tocsr()
        d = np.asarray(W.sum(1)).ravel()
        k = diags(d) - W
        m = (k @ diags(1 / d) @ k + pull * k).tocsr()         # as skin over a frame: smooth, and never past the rim
        move = np.zeros((len(ids), 3))
        held = root[ids].copy()
        for v, x in goal.items():
            move[back[v]] = x - P[v]
            held[back[v]] = True
        move[back[np.nonzero(root)[0]]] = 0
        free = ~held
        move[free] = spsolve(m[free][:, free].tocsc(), -(m[free][:, held] @ move[held]))
        # The front goes a little forward and the back a little back, so that the edge is round and never folds through.
        rim = np.zeros(len(ids), bool)
        rim[[back[v] for v in goal]] = True
        open_ = ~rim[a] & ~rim[b]
        part = connected_components(coo_matrix((np.ones(open_.sum()), (a[open_], b[open_])), (len(ids),) * 2), False)[1]
        ahead = part == np.bincount(part).argmax()                 # with all its folds the front has the most places
        far = dijkstra(W > 0, indices=np.nonzero(root[ids])[0], unweighted=True, min_only=True)
        move += (face * thick * np.where(rim, 0, np.where(ahead, 1, -1))[:, None]) * np.clip((far - 1) / 3, 0, 1)[:, None]
        out[ids] = (P[ids] + move) * flip
    return out
