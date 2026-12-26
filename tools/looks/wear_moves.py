"""Cloth that hangs round both legs, on bones alone (wear_clothes.py). There is no live cloth in it, only up to four weights a corner,
so those are worked out from the movements themselves: for every step of a walk and a run and every part of a swing it's
reckoned where cloth would lie over the legs, and each corner gets the weights that bring it nearest to that in all of them.

    python3 tools/looks/wear_moves.py          # writes tools/looks/wear_moves.npz, only after the clips or a body's bones changed

names, <body>_poses (their names) and <body>_at (pose, bone, 3 x 4): from where a bone rests to where it is then.
"""
import json
import os
import subprocess
import sys
import tempfile
from functools import lru_cache
from itertools import combinations
from pathlib import Path

import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree

import wear as W

KEPT = Path(__file__).resolve().parent / "wear_moves.npz"
HOLD = ("Hips", "ThighL", "ThighR", "ShinL", "ShinR")      # What a skirt may hang on.
TURNS = 72


@lru_cache(None)
def moves(body):
    d = np.load(KEPT)
    return [str(n) for n in d["names"]], [str(n) for n in d[body + "_poses"]], d[body + "_at"].astype(float)


def posed(p, w, body):
    """Places with weights (as wear.py has them) in every pose: (pose, corner, 3)."""
    names, _, at = moves(body)
    m = np.zeros((len(p), len(names)))
    for i, n in enumerate(names):
        m[:, i] = w[:, W.NAMES.index(n)]
    m[:, names.index("Chest")] += 1 - m.sum(1)
    return np.einsum("vb,pbij,vj->pvi", m, at, np.c_[p, np.ones(len(p))], optimize=True)


def hull_far(q, ways):
    """How far the hull of flat places round the middle (0, 0) reaches in each direction."""
    a = np.arange(48) * 2 * np.pi / 48
    m = np.stack([np.sin(a), -np.cos(a)], 1)
    far = (q @ m.T).max(0)
    g = ways @ m.T
    return np.where(g > .05, np.maximum(far, .01)[None] / np.maximum(g, .05), 9).min(1)


def flesh_far(q, ways):
    """How far places reach in each direction by themselves, with nothing between two legs."""
    r = np.linalg.norm(q, axis=1)
    c = (q @ ways.T) / np.maximum(r, 1e-6)[:, None]
    return np.where(c > .9955, r[:, None] * c, 0).max(0)


def slices(q, mid, ys, ways, thick, how=None):
    """The hull of a cloud at each of some heights: (height, way), 0 where there is nothing."""
    out = np.zeros((len(ys), len(ways)))
    i = np.argsort(q[:, 1])
    q = q[i]
    lo, hi = np.searchsorted(q[:, 1], ys - thick), np.searchsorted(q[:, 1], ys + thick)
    for n, (a, b) in enumerate(zip(lo, hi)):
        if b - a > 3:
            out[n] = (how or hull_far)(q[a:b][:, [0, 2]] - mid, ways)
    return out


def drape(top, hull, free, step, slack=1.06):
    """How far out cloth lies, by height below its ring (rows) and way (columns): never inside of hull, as wide as free where nothing
    is in its way, taut from the ring to whatever pushes it out, and hanging nearly straight down from there. It has only so much width."""
    n, c = hull.shape
    r = np.maximum(hull, 0)
    down = np.arange(n) * step
    # Taut from the ring down to where it is pushed out.
    for j in range(c):
        best, at = r[:, j].copy(), 0
        while at < n - 1:
            slope = (r[at + 1:, j] - best[at]) / (down[at + 1:] - down[at])
            k = int(np.argmax(slope)) + at + 1
            if slope[k - at - 1] <= -.25:
                best[at + 1:] = np.maximum(best[at + 1:], best[at] - .25 * (down[at + 1:] - down[at]))
                break
            best[at + 1:k + 1] = np.maximum(best[at + 1:k + 1], best[at] + slope[k - at - 1] * (down[at + 1:k + 1] - down[at]))
            at = k
        r[:, j] = best
    r = np.maximum(ndimage.gaussian_filter(r, (2, 1.5), mode=("nearest", "wrap")), hull)
    r[0] = top
    wide = np.maximum(r, free)
    # No wider all round than it was cut.
    a = 2 * np.pi / c
    round_ = lambda q: np.sqrt(q ** 2 + np.roll(q, -1, 1) ** 2 - 2 * q * np.roll(q, -1, 1) * np.cos(a)).sum(1)
    most, share = round_(free) * slack, np.ones(n)
    lo, hi = np.zeros(n), np.ones(n)
    for _ in range(12):
        share = (lo + hi) / 2
        big = round_(r + (wide - r) * share[:, None]) > most
        hi, lo = np.where(big, share, hi), np.where(big, lo, share)
    share = ndimage.gaussian_filter1d(np.where(round_(wide) <= most, 1, lo), 2, mode="nearest")
    return r + (wide - r) * share[:, None]


def solved(G, h, k):
    """Weights, none below 0 and together 1, that come nearest: G (n, k, k), h (n, k)."""
    best, out = np.full(len(G), np.inf), np.zeros((len(G), k))
    for m in range(1, min(k, 4) + 1):
        for some in combinations(range(k), m):
            s = list(some)
            a = np.zeros((len(G), m + 1, m + 1))
            a[:, :m, :m] = G[:, s][:, :, s] + np.eye(m) * 1e-9
            a[:, m, :m] = a[:, :m, m] = 1
            y = np.linalg.solve(a, np.c_[h[:, s], np.ones(len(G))][..., None])[:, :m, 0]
            err = np.einsum("ni,nij,nj->n", y, G[:, s][:, :, s], y) - 2 * (y * h[:, s]).sum(1)
            ok = (y > -1e-9).all(1) & (err < best)
            best[ok] = err[ok]
            out[ok] = 0
            out[np.nonzero(ok)[0][:, None], s] = np.maximum(y[ok], 0)
    return out / out.sum(1, keepdims=True)


def through(now, body_far, step, room):
    """How far legs come through cloth: now (pose, row, round, 3), at its corners and halfway between them. Gives that by corner, below 0 where
    there is room, and which way and how far each corner has to go."""
    P, R, C = now.shape[:3]
    lack, move = np.full((P, R, C), -1.), np.zeros((P, R, C, 3))
    for q, (c, top, far) in enumerate(body_far):
        a = now[q] - c * [1, 0, 1]
        b = np.roll(a, -1, 1)
        n = W.unit(np.stack([(b - a)[..., 2], 0 * a[..., 0], -(b - a)[..., 0]], -1))
        n = n * np.sign((n * a).sum((1, 2), keepdims=True))
        for s in (0., .33, .67):
            m = a * (1 - s) + b * s
            r = np.hypot(m[..., 0], m[..., 2])
            turn = np.arctan2(m[..., 0], -m[..., 2]) / (2 * np.pi) * TURNS
            i = (top - m[..., 1]) / step
            f = ndimage.map_coordinates(far, [i.clip(0, len(far) - 1), turn % TURNS], order=1, mode="grid-wrap")
            f = np.where((f > .02) & (i < len(far) - 1), f, -1)
            d = f + room[:, None] - r
            # Straight out of the cloth is nearer than straight away from the middle.
            slant = np.clip((n * m).sum(-1) / np.maximum(r, 1e-6), .15, 1)
            d = np.where(f > 0, d * np.where(d > 0, slant, 1), -1)
            for to in (0, 1) if s else (0,):
                e, w = np.roll(d, to, 1), np.roll(n, to, 1)
                more = e > lack[q]
                lack[q] = np.where(more, e, lack[q])
                move[q] = np.where(more[..., None], w * np.maximum(e, 0)[..., None], move[q])
    return lack, move


def swung(body, rows, held, cloud, cloud_w, gap, soft=.004, rounds=40, hard=200.):
    """Weights for rows of cloth (rows, round, 3) that hang from their first one, which keeps its own (held). cloud: what is under it, with
    weights: none that hangs out below it at rest. gap: how far off that it stays, by row. Gives weights, and how deep something comes through
    in any pose (row, round), in metres."""
    names, labels, at = moves(body)
    R, C = rows.shape[:2]
    mid = (rows[0].min(0) + rows[0].max(0)) / 2
    d = (rows[0] - mid)[:, [0, 2]]
    ways0 = W.unit(d)
    inner = posed(cloud, cloud_w, body)
    ring = posed(rows[0], held, body)
    long = np.r_[np.zeros((1, C)), np.cumsum(np.linalg.norm(np.diff(rows, axis=0), axis=2), 0)]
    r0 = ((rows - mid)[..., [0, 2]] * ways0).sum(-1)
    step = .015
    n = int(np.ceil(long[-1].max() / step)) + 2
    free = np.stack([np.interp(np.arange(n) * step, rows[0, j, 1] - rows[:, j, 1], r0[:, j]) for j in range(C)], 1)
    goal, side = np.zeros((len(at), R, C, 3)), np.zeros((len(at), C, 2))
    hips = names.index("Hips")
    body_far = []
    a = np.arange(TURNS) * 2 * np.pi / TURNS
    compass = np.stack([np.sin(a), -np.cos(a)], 1)
    for q in range(len(at)):
        m = at[q, hips]
        c = m[:, :3] @ mid + m[:, 3]
        w = np.stack([ways0[:, 0], 0 * ways0[:, 0], ways0[:, 1]], 1) @ m[:, :3].T
        w = W.unit(w[:, [0, 2]])
        side[q] = w
        ys = ring[q][:, 1].mean() - np.arange(n) * step
        far = slices(inner[q], c[[0, 2]], ys, w, .012)
        body_far.append((c, ys[0], slices(inner[q], c[[0, 2]], ys, compass, .012, flesh_far)))
        g = np.interp(np.arange(n) * step, long.mean(1), gap)[:, None]
        top = ((ring[q][:, [0, 2]] - c[[0, 2]]) * w).sum(1)
        r = drape(top, np.where(far > 0, far + g, 0), free, step)
        for j in range(C):
            line = np.r_[0, np.cumsum(np.hypot(np.diff(r[:, j]), step))]
            u = np.interp(long[:, j], line, r[:, j])
            goal[q, :, j, [0, 2]] = (c[[0, 2]] + w[j] * u[:, None]).T
            goal[q, :, j, 1] = ring[q, j, 1] - np.interp(long[:, j], line, np.arange(n) * step)
    goal[:, 0] = ring
    # The weights.
    use = [names.index(b) for b in HOLD]
    x = np.concatenate([rows, np.ones((R, C, 1))], -1).reshape(-1, 4)
    A = np.einsum("pbij,vj->vpib", at[:, use], x)                # Corner, pose, axis, bone.
    y = goal.transpose(1, 2, 0, 3).reshape(R * C, len(at), 3)
    stand = np.array([4. if s.startswith("stand") else 1. for s in labels])
    much = np.broadcast_to(stand, (R * C, len(at))).copy()
    first = held[:, [W.NAMES.index(b) for b in HOLD]]
    first = first / np.maximum(first.sum(1, keepdims=True), 1e-6)
    # To begin with it goes with the leg it is nearest to, and is let go from there as far as nothing comes through.
    new = W.stand(body)[4]
    x_, y_ = (rows[..., 0] - mid[0]).ravel(), rows[..., 1].ravel()
    on = W.smooth(new["Hips"][1] + .02, new["Hips"][1] - .30 * (new["Hips"][1] - new["ShinL"][1]), y_)
    low = W.smooth(new["ShinL"][1] + .02, new["ShinL"][1] - .5 * (new["ShinL"][1] - new["BootL"][1]), y_)
    right = W.smooth(-.6, .6, x_ / abs(new["ThighL"][0]))
    w = np.stack([1 - on, on * (1 - right) * (1 - low), on * right * (1 - low), on * (1 - right) * low, on * right * low], 1)
    y0 = y
    share = (.3 + .7 * np.linspace(0, 1, R))[:, None, None]
    for turn in range(rounds + 1):
        if turn:                                          # First only a look at how it is.
            G0 = np.einsum("vp,vpib,vpic->vbc", much, A, A, optimize=True)
            h0 = np.einsum("vp,vpib,vpi->vb", much, A, y, optimize=True)
            size = much.sum(1) * soft
            for _ in range(4):
                v = w.reshape(R, C, -1)
                up, dn = np.r_[v[:1], v[:-1]], np.r_[v[1:], v[-1:]]
                near = (np.roll(v, 1, 1) + np.roll(v, -1, 1) + up + dn).reshape(R * C, -1) / 4
                w = solved(G0 + np.eye(len(HOLD)) * size[:, None, None], h0 + near * size[:, None], len(HOLD))
                w = w.reshape(R, C, -1)
                w[0] = first
                w = w.reshape(R * C, -1)
        # Evened out along the cloth, most round its hem.
        v = even = w.reshape(R, C, -1)
        for _ in range(3):
            even = ndimage.gaussian_filter(even, (.5, 1., 0), mode=("nearest", "wrap", "nearest"))
            even[0] = v[0]
        w = (v * (1 - share) + even * share).reshape(R * C, -1)
        now = np.einsum("vpib,vb->pvi", A, w).reshape(len(at), R, C, 3)
        lack, move = through(now, body_far, step, .3 * gap)
        # Wherever a leg comes through, that corner has to be further out in that pose, whatever it costs in the others.
        short = lack.transpose(1, 2, 0).reshape(R * C, -1)
        there = (now + move * 1.4).transpose(1, 2, 0, 3).reshape(R * C, len(at), 3)
        near_ = short > -.004
        much = np.where(short > 0, hard, np.where(near_, 4., stand))
        y = np.where(near_[..., None], there, y0)
    v = w.reshape(R, C, -1).copy()
    v = np.where(v < .012, 0, v)
    if len(HOLD) > 4:                                     # Four at most.
        np.put_along_axis(v, np.argsort(v, -1)[..., :len(HOLD) - 4], 0, -1)
    w = (v / v.sum(-1, keepdims=True)).reshape(R * C, -1)
    now = np.einsum("vpib,vb->pvi", A, w).reshape(len(at), R, C, 3)
    lack = through(now, body_far, step, 0 * gap)[0]
    out = np.zeros((R * C, len(W.NAMES)))
    out[:, [W.NAMES.index(b) for b in HOLD]] = w
    out[:C] = held
    return out, lack, now, goal


def pokes(body, p, w, rows, rows_w, room):
    """Which places of a body come out through cloth that hangs (rows, round, 3), in any pose, or have less room than that under it. What is
    beyond its open edge isn't meant."""
    R, C = rows.shape[:2]
    a, b = posed(rows.reshape(-1, 3), rows_w.reshape(R * C, -1), body), posed(p, w, body)
    out = np.zeros(len(p), bool)
    for q in range(len(a)):
        v = a[q].reshape(R, C, 3)
        right, down = np.roll(v, -1, 1) - np.roll(v, 1, 1), np.gradient(v, axis=0)
        n = np.cross(right, down)
        mid = v.mean((0, 1))
        n = W.unit(n * np.sign((n * (v - mid) * [1, 0, 1]).sum()))
        # Twice as many each way, so that a fold is one.
        two = lambda x: np.concatenate([x, (x + np.roll(x, -1, 1)) / 2], 1)
        v, n = two(v), two(n)
        v, n = np.concatenate([v, (v[1:] + v[:-1]) / 2]), np.concatenate([n, (n[1:] + n[:-1]) / 2])
        row = np.repeat(np.r_[np.arange(R), np.arange(R - 1) + .5], 2 * C)
        v, n = v.reshape(-1, 3), W.unit(n.reshape(-1, 3))
        far, i = cKDTree(v).query(b[q])
        d = ((b[q] - v[i]) * n[i]).sum(1)
        out |= (d > -room) & (row[i] < R - 1) & (far < .30)
    return out


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as d:
        game = Path(__file__).resolve().parents[2] / "game"
        subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "-s", "../tools/looks/wear_moves.gd", "--", d + "/moves.json"], cwd=game, check=True, env={**os.environ, "XDG_DATA_HOME": d})
        got = json.loads(Path(d, "moves.json").read_text())
    names = got.pop("names")
    np.savez_compressed(KEPT, names=np.array(names), **{b + "_poses": np.array(list(v)) for b, v in got.items()},
                        **{b + "_at": np.array(list(v.values()), "f4").reshape(len(v), len(names), 3, 4) for b, v in got.items()})
    print(KEPT.name, "%.0f KB" % (KEPT.stat().st_size / 1e3), {b: len(v) for b, v in got.items()})
