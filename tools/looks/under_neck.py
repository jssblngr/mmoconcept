"""Where the neck of a bare body meets the five faces it may wear (under.py).

A face has a throat of its own, made to vanish in a collar. What shows of it without one is the jaw. So the anatomy's own neck
goes on up from the shoulders and narrows to exactly what the heads are along a line under the jaw, round behind the ears and
up to the hair. Above that it draws in, out of sight.
"""
import sys
from pathlib import Path

import numpy as np
from scipy import ndimage

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent)]
from gear_mend import FOOT, NECKS, let_out, surfaces  # noqa: E402
from lib import A as ART, doc  # noqa: E402
from under_fit import smooth  # noqa: E402

TURNS, STEP = 72, .004
EVERY = np.arange(-180, 181, 5.)
# How far above the chin the line runs, by degrees from the front, on somebody of 1.80 m.
RISE = ([0, 25, 50, 75, 100, 125, 150, 180], [-.003, .000, .010, .028, .044, .054, .060, .064])


def thick(p, t, many, seed=0):
    w = np.random.default_rng(seed).dirichlet((1, 1, 1), many)
    return np.einsum("kc,tcu->tku", w, p[t]).reshape(-1, 3)


def polar(q, mid):
    """How far round (degrees, 0 in front, + to its right) and how far out places are from an axis given by height."""
    x, z = q[:, 0] - mid(q[:, 1])[0], q[:, 2] - mid(q[:, 1])[1]
    return np.degrees(np.arctan2(x, -z)), np.hypot(x, z)


def hung(path):
    """How much of each corner of a face hangs on the head and not on the chest."""
    j, d, base = doc(path)
    at = j["meshes"][0]["primitives"][0]["attributes"]

    def read(name):
        a = j["accessors"][at[name]]
        v = j["bufferViews"][a["bufferView"]]
        kind = {5121: np.uint8, 5123: np.uint16, 5126: np.float32}[a["componentType"]]
        size = np.dtype(kind).itemsize * 4
        first = base + v.get("byteOffset", 0) + a.get("byteOffset", 0)
        rows = np.arange(a["count"])[:, None] * (v.get("byteStride", 0) or size) + np.arange(size)
        out = np.frombuffer(np.frombuffer(bytes(d), np.uint8)[first + rows].tobytes(), kind).reshape(-1, 4)
        return out / np.iinfo(kind).max if a.get("normalized") else out
    names = np.array([j["nodes"][n]["name"] in ("Head", "EarL", "EarR") for n in j["skins"][0]["joints"]])
    return (read("WEIGHTS_0") * names[read("JOINTS_0").astype(int)]).sum(1)


def bones(path):
    """Where the head and the chest are at rest for whatever hangs on them in a file."""
    j, d, base = doc(path)
    skin = next((j["skins"][n["skin"]] for n in j["nodes"] if n.get("name") == "Outfit" and "skin" in n), j["skins"][0])
    a = j["accessors"][skin["inverseBindMatrices"]]
    v = j["bufferViews"][a["bufferView"]]
    m = np.frombuffer(bytes(d), "<f4", 16 * a["count"], base + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, 4, 4)
    at = {j["nodes"][n]["name"]: np.linalg.inv(m[i].T.astype(float))[:3, 3] for i, n in enumerate(skin["joints"])}
    return np.array([at["Head"], at["Chest"]])


def lowered(body):
    """How much lower the game sets this one's head on the shoulders (game/face.gd NECKS)."""
    return NECKS[body]["low"] if body in NECKS else 0


def head_of(body, f):
    """One of the five heads where the game has it on the clothed figure: places, triangles, picture corners, and how much of
    each place hangs on the head. They were made for the painted figure, whose own head bone is up to 5 cm from there."""
    path = ART / "faces" / ("%s_%d.glb" % (body, f))
    p, t, uv = surfaces(path)[0][:3]
    h = hung(path)
    move = bones(ART / (body + "_gear.glb")) - bones(path)
    if body in NECKS:
        p = let_out(p, 1 - h, **NECKS[body])
    p = p + (1 - h)[:, None] * FOOT.get(body, (0, 0, 0))
    return p + h[:, None] * move[0] + (1 - h)[:, None] * move[1], t, uv, h


class Heads:
    """How far out the five faces are, by height and direction."""

    def __init__(self, body, chin, x, z, k):
        self.chin, self.k, self.x, self.z, self.low_by = chin, k, x, z, lowered(body)
        self.straight = False
        self.low, many = chin - .10 * k, int(.24 * k / STEP)
        self.grids, self.spread, hold = [], [], []
        for f in range(1, 6):
            p, t, _, h = head_of(body, f)
            q = thick(p, t, 40)
            h = thick(np.repeat(h[:, None], 3, 1), t, 40)[:, 0]
            near = np.hypot(q[:, 0] - x, q[:, 2] - z) < .10 * k
            hold.append([np.median(h[i]) if (i := near & (abs(q[:, 1] - y) < STEP)).sum() > 9 else np.nan for y in self.low + (np.arange(many) + .5) * STEP])
            turn, far = polar(q, lambda y: (x, z))
            i, j = np.floor((q[:, 1] - self.low) / STEP).astype(int), np.floor((turn + 180) / 360 * TURNS).astype(int) % TURNS
            ok = (i >= 0) & (i < many) & (far < .13 * k)
            g = np.full((many, TURNS), np.nan)
            order = np.argsort(far[ok])
            g[i[ok][order], j[ok][order]] = far[ok][order]      # The outermost stays.
            hole = np.isnan(g)
            near = ndimage.distance_transform_edt(np.hstack([hole] * 3), return_distances=False, return_indices=True)[:, :, TURNS:2 * TURNS]
            g = g[near[0], near[1] % TURNS]
            # Ears are no neck: whatever stands out over less than an eighth of the way round, behind the jaw.
            wide = np.hstack([g, g, g])
            flat = ndimage.maximum_filter1d(ndimage.minimum_filter1d(wide, 11, axis=1), 11, axis=1)[:, TURNS:2 * TURNS]
            turns = abs((np.arange(TURNS) + .5) * 360 / TURNS - 180)
            g = np.where((turns > 80) & (turns < 165), np.minimum(g, flat + .001 * k), g)
            # Nor is what some have below, spread out to meet a collar.
            many_ = int(.040 * k / STEP)
            calm = ndimage.minimum_filter1d(g, many_, axis=0, origin=-(many_ // 2), mode="nearest")
            self.spread.append(np.where(turns > 60, g - calm, 0))
            g = np.where(turns > 60, np.minimum(g, calm + .002 * k), g)
            self.grids.append(ndimage.gaussian_filter(ndimage.median_filter(np.hstack([g[:, -2:], g, g[:, :2]]), (3, 3), mode="nearest")[:, 2:-2], (.6, .6), mode=("nearest", "wrap")))
        self.grids = np.array(self.grids)
        # By height, how much of them hangs on the head: the neck has to move with them.
        self.heights = self.low + (np.arange(many) + .5) * STEP
        hold = np.array(hold)
        none = np.isnan(hold).all(0)
        hold[:, none] = 0
        self.hold = np.maximum.accumulate(np.nanmedian(hold, 0))

    def out(self, turn, y, g):
        """How far out a grid is there."""
        at = [(np.asarray(y) - self.low) / STEP - .5, (np.asarray(turn) + 180) / 360 * TURNS - .5]
        return ndimage.map_coordinates(np.hstack([g[:, -3:], g, g[:, :3]]), [at[0], at[1] + 3], order=1, mode="nearest")

    def line(self):
        """How high the skin of the body goes, by direction (EVERY): under the jaw, round behind it, and at the back up to the
        hair. One line for all five, so that no slit is left on any."""
        k = self.k
        rise = self.chin + np.interp(abs(EVERY), *RISE) * k
        ys = np.arange(self.chin - .06 * k, self.chin + .05 * k, STEP / 2)
        folds, tops = [], []
        for g, spread in zip(self.grids, self.spread):
            # In front, where a throat turns out into the jaw.
            r = np.array([self.out(np.full(len(ys), t), ys, g) for t in EVERY])
            jut = r > np.minimum.accumulate(r, 1) + .006 * k
            folds.append([ys[np.argmax(j)] if j.any() else ys[-1] for j in jut])
            # Behind, above whatever spreads.
            over = np.array([self.out(np.full(len(ys), t), ys, spread) for t in EVERY]) > .004 * k
            tops.append([ys[len(ys) - 1 - np.argmax(o[::-1])] if o.any() else -9 for o in over])
        fold, top = np.median(folds, 0), np.max(tops, 0)
        fold = np.clip(ndimage.median_filter((fold + fold[::-1]) / 2, 5, mode="nearest"), rise - .018 * k, rise)
        share = smooth(105, 75, abs(EVERY))
        top = ndimage.maximum_filter1d(np.maximum(top, top[::-1]), 3) + .006 * k
        out = fold * share + np.maximum(rise, np.minimum(top, self.chin + .066 * k)) * (1 - share)
        return ndimage.gaussian_filter1d(out, 2.0, mode="nearest")

    def throat(self):
        """The five heads as one, without their jaws: going up in front, never further out than it was below."""
        g = np.median(self.grids, 0)
        first = int((self.chin - .075 * self.k - self.low) / STEP)
        thin = g.copy()
        thin[first:] = np.minimum.accumulate(g[first:], 0)
        turn = (np.arange(TURNS) + .5) * 360 / TURNS - 180
        share = smooth(75, 110, abs(turn))[None]
        out = thin * (1 - share) + g * share
        # Both sides alike.
        return ndimage.gaussian_filter((out + out[:, ::-1]) / 2, (1.0, 1.0), mode=("nearest", "wrap"))


def struck(p, tris, at, way, many=400):
    """The outermost of a surface from each place along its level direction: how far, which triangle and where on it. Nothing: 0."""
    a, e, f = p[tris[:, 0]], p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]]
    far, which, where = np.zeros(len(at)), np.zeros(len(at), int), np.zeros((len(at), 3))
    for i in range(0, len(at), many):
        o, d = at[i:i + many, None], way[i:i + many, None]
        h = np.cross(d, f)
        det = (e * h).sum(-1)
        inv = 1 / np.where(abs(det) > 1e-14, det, 1)
        s = o - a
        q = np.cross(s, e)
        u, v, t = (s * h).sum(-1) * inv, (d * q).sum(-1) * inv, (f * q).sum(-1) * inv
        t = np.where((abs(det) > 1e-14) & (u >= 0) & (v >= 0) & (u + v <= 1) & (t > 0), t, 0)
        j, row = t.argmax(1), np.arange(len(t))
        far[i:i + many], which[i:i + many] = t[row, j], j
        where[i:i + many] = np.stack([1 - u[row, j] - v[row, j], u[row, j], v[row, j]], 1)
    return far, which, where


def sunk(body, p, tris, hangs, arm, rings, head, heads, seam, lines):
    """For somebody whose chin hangs in front of his chest (under.py SUNK). The neck p tris was made to end at a line (join) that in
    front lies across his lips. It goes on up in there, where nobody sees it, and his heads end where their own throats go into the
    skin: never higher than that line, which is right behind his ears. hangs: how much of each corner hangs on the head. rings: the
    top of the neck (join). Gives what under.gd needs and the line anew."""
    every, line, mid = lines
    k, around = heads.k, np.arange(72) * 5. - 180
    ring_p, ring_t, rim = rings[0], rings[1], rings[5]
    tris = np.concatenate([tris, np.where(ring_t < len(rim), rim[np.minimum(ring_t, len(rim) - 1)], ring_t - len(rim) + len(p))])
    p, hangs, arm = np.concatenate([p, ring_p]), np.r_[hangs, rings[4][:, head]], np.r_[arm, np.zeros(len(ring_p))]
    near = tris[(arm[tris] < .5).all(1) & (np.hypot(p[:, 0] - heads.x, p[:, 2] - heads.z)[tris] < .2 * k).all(1)]
    way = np.stack([np.sin(np.radians(around)), 0 * around, -np.cos(np.radians(around))], 1)
    ys = np.arange(heads.chin - .11 * k, line.max() + .004 * k, .0015 * k)
    at, ways = np.stack([np.full(72 * len(ys), heads.x), np.tile(ys, 72), np.full(72 * len(ys), heads.z)], 1), np.repeat(way, len(ys), 0)
    skin = struck(p, near, at, ways)[0]
    ends = []
    for f in range(1, 6):
        q, t = head_of(body, f)[:2]
        t = t[(q[t][..., 1].max(1) > ys[0]) & (q[t][..., 1].min(1) < ys[-1])]
        inside = (skin >= struck(q, t, at, ways)[0]).reshape(72, -1)
        ends.append(ys[len(ys) - 1 - np.argmax(inside[:, ::-1], 1)])
    end = np.median(ends, 0)
    end = np.minimum((end + np.roll(end[::-1], 1)) / 2, np.interp(around, every, line))
    end = ndimage.gaussian_filter1d(end, 1.2, mode="wrap")
    far, i, share = struck(p, near, np.stack([np.full(72, heads.x), end, np.full(72, heads.z)], 1), way)
    m = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]])
    lit = np.zeros_like(p)
    for c in range(3):
        np.add.at(lit, tris[:, c], m)
    lit = np.einsum("ij,ijc->ic", share, lit[near[i]] / np.maximum(np.linalg.norm(lit[near[i]], axis=2), 1e-12)[..., None])
    lit = ndimage.gaussian_filter1d(lit, 1.0, axis=0, mode="wrap")
    lit /= np.linalg.norm(lit, axis=1)[:, None]
    far = ndimage.gaussian_filter1d(far, .6, mode="wrap")
    return ({**seam, "line": end, "reach": far + .0006 * k, "hold": (share * hangs[near[i]]).sum(1), "normal": lit}, (every, np.r_[end, end[0]], mid))


def turn_of(q, mid):
    return polar(q, mid)[0]


def spread(tris, many, held, moves, free):
    """How far every corner goes when some (held) are moved: the smoothest way, over those that are free to follow."""
    from scipy import sparse
    from scipy.sparse.linalg import splu
    e = np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]])
    near = sparse.coo_matrix((np.ones(2 * len(e)), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), (many, many)).tocsr()
    near.data[:] = 1
    L = sparse.eye(many) - sparse.diags(1 / np.maximum(np.asarray(near.sum(1)).ravel(), 1)) @ near
    Q = (L.T @ L).tocsr()
    out = np.zeros((many, 3))
    out[held] = moves
    free = np.nonzero(free & ~np.isin(np.arange(many), held))[0]
    a = Q[free][:, free] + sparse.eye(len(free)) * 1e-9
    out[free] = splu(a.tocsc()).solve(-(Q[free][:, held] @ moves))
    return out


def ringed(turn, far, at):
    """An outline read off a ring of corners, as they lie, at some directions."""
    return np.interp(at, np.r_[turn - 360, turn, turn + 360], np.tile(far, 3))


def sliced(tris, corner, over, sheet):
    """Triangles cut along where over goes from below nothing to above it. Gives what is left, and the new corners: between which
    two old ones each lies and how far along, first of the skin and then of its flat picture, which has so many (sheet)."""
    skin, flat = {}, {}
    n, m = len(over), sheet
    out_t, out_c = [], []
    up = over[tris] > 0
    many = up.sum(1)
    out_t.append(tris[many == 0]), out_c.append(corner[many == 0])

    def between(t, c, i, j):
        a, b = t[i], t[j]
        key = (a, b) if a < b else (b, a)
        s = over[key[0]] / (over[key[0]] - over[key[1]])
        v = skin.setdefault(key, (n + len(skin), s))[0]
        key = (c[i], c[j]) if a < b else (c[j], c[i])
        return v, flat.setdefault(key, (m + len(flat), s))[0]
    new_t, new_c = [], []
    for t, c, u in zip(tris[(many > 0) & (many < 3)], corner[(many > 0) & (many < 3)], up[(many > 0) & (many < 3)]):
        k = int(np.argmax(u)) if u.sum() == 1 else int(np.argmin(u))
        i, j = (k + 1) % 3, (k + 2) % 3
        (a, ca), (b, cb) = between(t, c, k, i), between(t, c, k, j)
        if u.sum() == 1:
            new_t += [(a, t[i], t[j]), (a, t[j], b)]
            new_c += [(ca, c[i], c[j]), (ca, c[j], cb)]
        else:
            new_t.append((t[k], a, b)), new_c.append((c[k], ca, cb))
    if new_t:
        out_t.append(np.array(new_t)), out_c.append(np.array(new_c))
    ends = lambda d: (np.array([q for q in d], int).reshape(-1, 2), np.array([v[1] for v in d.values()]))
    return np.concatenate(out_t), np.concatenate(out_c), ends(skin), ends(flat)


def joined(v, ends):
    """A list by corner with the new corners' own share added."""
    (i, s) = ends
    s = s.reshape(-1, *[1] * (v.ndim - 1))
    return np.concatenate([v, v[i[:, 0]] * (1 - s) + v[i[:, 1]] * s])


def join(p, tris, corner, sheet, w, head, chest, arm, heads, pit, k):
    """The neck of the anatomy p (in the figure's own stance) drawn to the heads. Gives p, tris, corner, weights, the rings
    that go on inside the head (their corners, triangles, places laid flat, weights, the corners of p they are sewn to, and which one each goes on from),
    what under.gd needs, the line it ends along with the middle of the neck, and which corners are new (sliced)."""
    line, throat = heads.line(), heads.throat()
    L = lambda t: np.interp(t, EVERY, line)
    neck = arm < .5
    # The middle of the neck, from between the shoulders to the head.
    ring = neck & (abs(p[:, 1] - pit) < .012 * k) & (abs(p[:, 0]) < .09 * k)
    low, top = np.array([0, (p[ring, 2].min() + p[ring, 2].max()) / 2]), np.array([heads.x, heads.z])
    chin = heads.chin

    def mid(y):
        s = np.clip((np.asarray(y) - pit) / (chin - .03 * k - pit), 0, 1)
        return low[0] + (top[0] - low[0]) * s, low[1] + (top[1] - low[1]) * s
    # How far out the anatomy is along the line, and how far it has to go. In front its own jaw begins there, so that is
    # measured a little lower, and once more when it has moved.
    some = tris[neck[tris].all(1) & (p[tris][..., 1].max(1) > pit - .05 * k) & (p[tris][..., 1].min(1) < max(chin + .09 * k, line.max() + .02 * k))]
    r_ = np.random.default_rng(2).dirichlet((1, 1, 1), 30)

    def far_at(heights):
        turn, far = polar(q := np.einsum("kc,tcu->tku", r_, p[some]).reshape(-1, 3), mid)
        out = []
        for a, y, m in zip(EVERY, heights, most):
            near = (abs((turn - a + 180) % 360 - 180) < 6) & (abs(q[:, 1] - y) < .005 * k) & (far < (1.6 * m if heads.straight else 9))
            out.append(np.median(far[near]) if near.any() else np.nan)
        ok = np.isfinite(out)
        return ndimage.gaussian_filter1d(np.interp(EVERY, EVERY[ok], np.array(out)[ok]), 1, mode="nearest")
    # How far out the neck may reach at most, so that no shoulder is taken for it.
    most = np.full(len(EVERY), .17 * k)
    if heads.straight:
        most = np.maximum(1.35 * heads.out(EVERY, line, throat), .11 * k) + .16 * k * smooth(65, 40, abs(EVERY))
    M = lambda t: np.interp(t, EVERY, most)
    # Where they meet lower down there is no jaw in the way (under_beast.py).
    front = abs(EVERY) < (0 if heads.straight else 70)
    plain = max(chin - .036 * k, pit + .45 * (chin - pit))
    mine = far_at(np.where(front, np.minimum(line, plain), line))
    # In front no thicker than painted: the jaw closes to it.
    spare = np.maximum(heads.out(EVERY, line, throat) - mine - .002 * k, 0) * smooth(105, 65, abs(EVERY))
    spare = ndimage.gaussian_filter1d((spare + spare[::-1]) / 2, 1.5, mode="nearest") * (not heads.straight)

    def out(t, y):
        return heads.out(t, y, throat) - np.interp(t, EVERY, spare)
    low_ = lambda t: np.minimum(L(t) - .010 * k, 9 if heads.straight else plain + (chin + .002 * k - plain) * smooth(35, 90, abs(t)))
    p = p.copy()
    for turn_ in range(0 if heads.straight else 4):
        gap = out(EVERY, line) - (mine if turn_ == 0 else far_at(low_(EVERY)))
        if turn_:
            gap = gap * smooth(100, 60, abs(EVERY))
        turn, far = polar(p, mid)
        start = pit - .015 * k + .03 * k * smooth(90, 180, abs(turn))
        s = smooth(0, 1, (p[:, 1] - start) / (np.where(abs(turn) < 90, low_(turn), L(turn) - .010 * k) - start)) * smooth(.4, .1, arm) * smooth(.24 * k, .16 * k, far)
        new = np.maximum(far + np.interp(turn, EVERY, gap) * s, 0)
        p[:, 0] += np.sin(np.radians(turn)) * (new - far)
        p[:, 2] -= np.cos(np.radians(turn)) * (new - far)
    # Cut off straight through whatever triangles lie across, low enough that the anatomy has no jaw or ears yet.
    turn, far = polar(p, mid)
    over = np.where((arm < .5) & (far < M(turn)), p[:, 1] - low_(turn), -1)
    top_ = line.max() + .03 * k if heads.straight else chin + .08 * k
    over = np.where(p[:, 1] > top_, 1, over)
    over = np.where(abs(over) < 1e-7, 1e-7, over)
    tris, corner, skin, flat = sliced(tris, corner, over, sheet)
    first = len(p)
    p, w, arm = joined(p, skin), joined(w, skin), joined(arm, skin)
    # Skin from under a jaw that was drawn in past the middle of the neck would lie across it, inside.
    within = (arm < .5) & (polar(p, mid)[1] < .020 * k) & (p[:, 1] > pit) & (not heads.straight)
    out_ = ~within[tris].any(1)
    tris, corner = tris[out_], corner[out_]
    rim = np.unique(tris[tris >= first])
    rim = rim[(p[rim, 1] < top_ - .001 * k) & (arm[rim] < .5)]
    turn, far = polar(p, mid)
    rim = rim[np.argsort(turn[rim])]
    a = turn[rim]
    own = ndimage.gaussian_filter1d(ringed(a, far[rim], EVERY), 1.0, mode="wrap")
    place = lambda t, y, r: np.stack([mid(y)[0] + r * np.sin(np.radians(t)), y, mid(y)[1] - r * np.cos(np.radians(t))], 1)
    if heads.straight:
        # The end is brought to the heads, and the skin below follows as evenly as it can, down over the shoulders.
        own = out(EVERY, line) + .010 * k * heads.slope
        goal = place(a, low_(a), np.interp(a, EVERY, own))
        free = np.isin(np.arange(len(p)), tris) & (arm < .5) & (p[:, 1] > L(turn_of(p, mid)) - .19 * k) & (polar(p, mid)[1] < M(turn_of(p, mid)) + .13 * k)
        p = p + spread(tris, len(p), rim, goal - p[rim], free)
    p[rim] = place(a, low_(a), np.interp(a, EVERY, own))
    # From there an even skin of its own goes up to the line, and on inside the head, out of sight.
    many = 36
    t = np.arange(many) * 360. / many - 180
    want = out(t, L(t)) + .0004 * k
    foot = np.interp(t, EVERY, own)
    rings = []
    for s_ in (.34, .67, 1.):
        rings.append(place(t, low_(t) + (L(t) - low_(t)) * s_, foot + (want - foot) * (1 - (1 - s_) ** 1.7)))
    for up, inn in ((.007, -.0012), (.016, -.0085), (.032, -.022)):
        rings.append(place(t, L(t) + up * k, want + inn * k))
    rows, n = len(rings), len(rim)
    rings = np.concatenate(rings)
    # Sewn to the cut edge, whose corners lie as they fall, then ring to ring. The seam is at the back.
    top_, low_ids = [*range(n, n + many), n], [*range(n), 0]
    ta, la = np.r_[t, 180.], np.r_[a, a[0] + 360]
    i = j = 0
    sewn = []
    while i < n or j < many:
        if j == many or (i < n and la[i + 1] <= ta[j + 1]):
            sewn.append((low_ids[i], low_ids[i + 1], top_[j]))
            i += 1
        else:
            sewn.append((low_ids[i], top_[j + 1], top_[j]))
            j += 1
    ring_t, ring_c = list(sewn), []
    # The same, laid flat with a seam.
    i = j = 0
    while i < n or j < many:
        if j == many or (i < n and la[i + 1] <= ta[j + 1]):
            ring_c.append((i, i + 1, n + 1 + j))
            i += 1
        else:
            ring_c.append((i, n + 1 + j + 1, n + 1 + j))
            j += 1
    for q in range(rows - 1):
        for j in range(many):
            u, v = n + q * many + j, n + q * many + (j + 1) % many
            fu = n + 1 + q * (many + 1) + j
            ring_t += [(u, v, v + many), (u, v + many, u + many)]
            ring_c += [(fu, fu + 1, fu + many + 2), (fu, fu + many + 2, fu + many + 1)]
    girth = 2 * np.pi * .06 * k / 360
    heights = np.r_[0, np.cumsum([.018, .018, .018, .010, .012, .018])] * k
    laid = np.concatenate([np.stack([(la + 180) * girth, 0 * la], 1)] + [np.stack([(ta + 180) * girth, 0 * ta + h], 1) for h in heights[1:]])
    ring_t, quads = np.array(ring_t)[:, ::-1], np.array(ring_c)[:, ::-1]          # Facing out.
    # All of it moves as the heads do, which hang partly on the chest that far down.
    near_ = np.array([np.argmin(abs((a - x + 180) % 360 - 180)) for x in t])
    heads_ = lambda y: np.interp(y, heads.heights, heads.hold)

    def hang(w, y, share):
        want = np.zeros_like(w)
        want[:, head] = heads_(y)
        want[:, chest] = 1 - want[:, head]
        return w * (1 - share)[:, None] + want * share[:, None]
    turn, far = polar(p, mid)
    share = smooth(L(turn) - .075 * k, L(turn) - .020 * k, p[:, 1]) * smooth(.3, .05, arm) * smooth(.15 * k, .10 * k, far)
    w = hang(w, p[:, 1], share)
    new_w = hang(np.tile(w[rim[near_]], (rows, 1)), np.minimum(rings[:, 1], np.tile(L(t), rows)), np.repeat([.5, .85] + [1.] * (rows - 2), many))
    # Which way this skin faces along the line, as if it did not turn in there: the heads are lit alike.
    outer = ring_t[(ring_t < n + 3 * many).all(1)]
    corners = np.concatenate([p[rim], rings])
    m = np.cross(corners[outer[:, 1]] - corners[outer[:, 0]], corners[outer[:, 2]] - corners[outer[:, 0]])
    lit = np.zeros_like(corners)
    for i in range(3):
        np.add.at(lit, outer[:, i], m)
    lit = lit[n + 2 * many:n + 3 * many]
    lit = ndimage.gaussian_filter1d(lit / np.linalg.norm(lit, axis=1)[:, None], 1.0, axis=0, mode="wrap")
    lit /= np.linalg.norm(lit, axis=1)[:, None]
    # Where every face ends: on the line, on this skin.
    around = np.arange(72) * 5. - 180
    end = place(around, L(around), out(around, L(around)) + .0006 * k) - [heads.x, 0, heads.z]
    seam = dict(line=L(around) + heads.low_by * heads_(L(around)), reach=np.hypot(end[:, 0], end[:, 2]), hold=heads_(L(around)), x=heads.x, z=heads.z,
                normal=np.stack([np.interp(around, np.r_[t, 180.], np.r_[lit[:, i], lit[0, i]]) for i in range(3)], 1), row=(2 * many, 3 * many), lit=lit)
    # Drawn as it is seen. The bone lowers a head that sits low, and all that hangs on it.
    p[:, 1] += heads.low_by * w[:, head] * (arm < .5)
    rings[:, 1] += heads.low_by * new_w[:, head]
    return p, tris, corner, w, (rings, ring_t, quads, laid, new_w, rim, rim[np.tile(near_, rows)]), seam, (EVERY, line, mid), (skin, flat)
