"""The common dress: plain linen to the ankles, short sleeves and a low round neck, for the women of every people, in any dye
(docs/art/concepts/equipment/dress.jpg).

The bodice is cut from the body and carried over as the fine shirt is (wear_shirt.py). The skirt hangs from its waist on each of them
anew, as the long skirt does (wear_clothes.py), with the painter's own folds. It is worn where a shirt is, and reaches so far down that
nothing worn on the legs is drawn with it: "dress" in about.json tells the game so (traveler.gd, worn.gd).

There is no skin under the linen band round her chest (under.py), and every people's band was painted a little higher or lower. So on
each of them the neck is cut just as low as that band lets it.
"""
import cv2
import numpy as np
from scipy import ndimage
from scipy.sparse.csgraph import connected_components
from scipy import sparse
from scipy.spatial import cKDTree

import wear as W
import wear_clothes as C
from under_fit import smooth
from wear_clothes import CLOTH, COLUMNS, hangs, inside, inward, turns, under_her, unrolled
from wear_mail import flat_places
from wear_moves import swung
from wear_paint import swollen
from wear_plate import noise

NAME = "common_dress"
SHEET = "dress"
WAIST, HEM = 1.090, .140                                 # The seam at her waist and where it ends, as painted.
SLEEVE = .60                                             # How far down the upper arm the sleeves end, of 1.
ENDS = 1.240                                             # How high their hems are in the middle: well inside the painted ones.
NECK, WIDE, LOW, BEHIND = 1.458, .1155, 1.327, 1.424      # The neckline: how high it begins, half its width there, and its lowest before and behind.
C.CUT[SHEET] = dict(rows=20, deep=.0155, stays=.07, room=.016, top=WAIST, hem=HEM, arm=.47, seam=.955, thighs=.30, low=lambda new, k: new["BootL"][1] + .066 * k)
OVERLAP = .007                                           # How far the skirt goes up inside the bodice.


def neck_mid(b):
    """Between before and behind, where the neck of it begins."""
    return np.median(b.p[(abs(b.p[:, 1] - 1.47) < .012) & (b.arm < .1), 2])


def neckline(p, mid):
    """Below 0 inside the neck: a round scoop in front, a shallow curve behind."""
    front = smooth(mid + .02, mid - .02, p[:, 2])
    low = LOW * front + BEHIND * (1 - front)
    down = (NECK - p[:, 1]).clip(0) / (NECK - low)
    return (((abs(p[:, 0]) / WIDE) ** 2.5 + down ** 2.1) ** (1 / 2.3) - 1) * WIDE


def round_it(t, one, some):
    """The open edges of a surface whose corners are all some, each as a closed ring: places by number (one), in order."""
    e = one[W.rims(t, one)]
    e = e[some[e].all(1)]
    after = dict(e.tolist())
    rings = []
    while after:
        a, b = after.popitem()
        ring = [a, b]
        while ring[-1] in after:
            ring.append(after.pop(ring[-1]))
        if ring[0] == ring[-1] and len(ring) > 8:
            rings.append(np.array(ring[:-1]))
    return rings


def even(x, soft):
    """Values round a ring, evened out."""
    return ndimage.gaussian_filter1d(x, soft, axis=0, mode="wrap")


def drawn(q, m, ring, to, far, only=None, rounds=10, lift=None):
    """The places of a ring moved to others, and the cloth near by after them."""
    near, i = cKDTree(q[ring]).query(q)
    share = smooth(far, 0, near) * (1 if only is None else only)
    q = q + (to - q[ring])[i] * share[:, None]
    q[ring] = to
    for _ in range(rounds):
        q += (m @ q - q) * (.5 * np.minimum(share * 1.6, 1))[:, None]
        q[ring] = to
        if lift:
            q = lift(q, share)
            q[ring] = to
    return q


def sleeves(v, t, edge, arm, new, k, skin, gap, high=None):
    """Each sleeve ends in one level ring, square to the arm, as wide as it was there and hardly wider than a hand's breadth above.
    high: how high the middle of it is, if not where it was."""
    one = W.together(v)
    q = np.zeros((one.max() + 1, 3))
    q[one] = v
    m = W.links(t, len(v), one)
    of = np.zeros(len(q))
    of[one] = arm
    end = np.zeros(len(q), bool)
    end[one[edge == 3]] = True
    for ring in round_it(t, one, end):
        side = "L" if q[ring, 0].mean() < 0 else "R"
        a, b = new["Arm" + side], new["Elbow" + side]
        way = W.unit(b - a)
        mine = np.sign(q[:, 0]) == np.sign(q[ring, 0].mean())
        p = q[ring]
        at = ((p - a) @ way).mean() if high is None else (high - a[1]) / way[1]
        mid = a + way * at
        x = W.unit(np.cross(way, [0, 0, 1.]))
        y = np.cross(way, x)
        flat = np.stack([(p - mid) @ x, (p - mid) @ y], 1)
        c = (flat.min(0) + flat.max(0)) / 2
        turn = np.unwrap(np.arctan2(*(flat - c).T[::-1]))
        # As many steps round it as there are corners, all alike, and the outline an even one.
        on = np.linspace(0, 1, 181)[:-1] * 2 * np.pi
        order = np.argsort(turn % (2 * np.pi))
        r = np.interp(on, (turn % (2 * np.pi))[order], np.linalg.norm(flat - c, axis=1)[order], period=2 * np.pi)
        r = even(r, 14)
        # Above it the sleeve is narrower. It may widen, but doesn't stand out like a trumpet.
        up = mine & (of > .6) & (abs((q - a) @ way - at + .05 * k) < .012 * k)
        if up.sum() > 6:
            f = np.stack([(q[up] - mid) @ x, (q[up] - mid) @ y], 1) - c
            r = np.minimum(r, np.linalg.norm(f, axis=1).mean() * 1.05 + .5 * np.maximum(r - r.mean(), 0))
            r = even(r, 6)
        here = np.interp(turn % (2 * np.pi), on, r, period=2 * np.pi)
        to = mid + x * (c[0] + here * np.cos(turn))[:, None] + y * (c[1] + here * np.sin(turn))[:, None]
        d, out = skin.out(to)
        to += out * np.maximum(.006 * k - d, 0)[:, None]
        g = np.zeros(len(q))
        g[one] = gap

        def lift(q, share):
            i = np.nonzero(share > .01)[0]
            d, out = skin.out(q[i])
            q[i] += out * np.maximum(np.minimum(g[i], .008 * k) - d, 0)[:, None]
            return q
        q = drawn(q, m, ring, to, .085 * k, only=mine * smooth(.35, .7, of), lift=lift)
    return q[one]


def bust(v, t, edge, arm, new, k, skin):
    """Cloth goes straight over the small forms of a chest. Evened there, and not shrunk by it (Taubin)."""
    one = W.together(v)
    q = np.zeros((one.max() + 1, 3))
    q[one] = v
    m = W.links(t, len(v), one)
    of = np.zeros(len(q))
    of[one] = arm
    high, low = new["ArmL"][1], v[edge == 2, 1].mean()
    at = (q[:, 1] - low) / (high - low)
    share = smooth(.06, .25, at) * smooth(1.05, .85, at) * smooth(0, -.03 * k, q[:, 2] - new["Chest"][2]) * smooth(.4, .1, of)
    for _ in range(36):
        for pull in (.5, -.53):
            q += (m @ q - q) * (pull * share)[:, None]
    i = np.nonzero(share > .01)[0]
    d, out = skin.out(q[i])
    q[i] += out * np.maximum(.0015 * k - d, 0)[:, None]
    for _ in range(2):
        for pull in (.5, -.53):
            q += (m @ q - q) * (pull * share)[:, None]
    return q[one]


def bodice():
    """The upper part on her as painted: places, triangles, corners, layout, and by place how far off the skin it is, which arm it is on, and
    which of its edges it lies on: 1 the neck, 2 the waist, 3 a sleeve."""
    b = W.base("human_f")
    p, y = b.p, b.p[:, 1]
    mid = neck_mid(b)
    f = np.minimum(np.where(b.arm > .5, (SLEEVE - b.along) * .21, y - WAIST), neckline(p, mid))
    q, t, c, uv, cut, (n, arm, along) = W.clipped(p, b.tris, b.corner, b.uvs, f, (b.n, b.arm, b.along))
    keep = W.joined_up(q, t, 1)
    t, c = t[keep], c[keep]
    used, t = np.unique(t, return_inverse=True)
    q, n, arm, along, cut, t = q[used], n[used], arm[used], along[used], cut[used], t.reshape(-1, 3)
    # Twice as many corners round the neck, or it is a polygon there.
    for a, d in W.rims(t, W.together(q)):
        if min(abs(neckline(q[[a, d]], mid))) < .002 and (arm[[a, d]] < .5).all() and q[[a, d], 1].min() > WAIST + .05:
            i = np.nonzero((t == a).any(1) & (t == d).any(1))[0][0]
            at, to = int(np.nonzero(t[i] == a)[0][0]), int(np.nonzero(t[i] == d)[0][0])
            half, flat = t[i].copy(), c[i].copy()
            t[i, to] = half[at] = len(q)
            uv = np.r_[uv, uv[c[i][[at, to]]].mean(0)[None]]
            c[i, to] = flat[at] = len(uv) - 1
            t, c = np.r_[t, half[None]], np.r_[c, flat[None]]
            q, n = (np.r_[x, x[[a, d]].mean(0)[None]] for x in (q, n))
            arm, along = (np.r_[x, x[[a, d]].mean()] for x in (arm, along))
            cut = np.r_[cut, True]
    edge = np.where(cut, np.where((arm > .5) & (along > SLEEVE - .02), 3, np.where(abs(q[:, 1] - WAIST) < .002, 2, 1)), 0)
    # Close on the shoulders and round the neck, looser down the sleeves.
    gap = .0062 + .0075 * smooth(.45, .8, arm) * smooth(.15, SLEEVE, along) - .0022 * smooth(.02, 0, abs(neckline(q, mid)))
    q = W.relaxed(q + n * gap[:, None], t, b.skin, gap, 24, edge_y=False, hold=(edge > 0) * .6)
    q[edge == 2, 1] = WAIST
    q = swollen(q, t, SHEET, on="human_f", part="arm", only=smooth(.55, .85, arm) * smooth(.15, .5, along))
    q = W.relaxed(q, t, b.skin, gap, 5, .35, edge_y=False, hold=(edge > 0) * .8)
    q[edge == 2, 1] = WAIST
    joints = dict(W.stand("human_f")[4])                  # Her arms hang a little differently in the painting.
    for s in "LR":
        joints["Arm" + s], joints["Elbow" + s] = (b.joints[:2] * [-1 if (b.joints[0, 0] > 0) == (s == "L") else 1, 1, 1])
    q = sleeves(q, t, edge, arm, joints, 1., b.skin, gap, high=ENDS)
    q = bust(q, t, edge, arm, joints, 1., b.skin)
    return q, t, c, uv, gap, arm, edge


def band_top(body):
    """How high the linen round her chest goes in front, by x: a function. And which triangles of her are that linen."""
    _, (p, t, uv, flag, limb, _) = W.under(body)
    k, new = W.stand(body)[3:]
    one = W.together(p, 4)
    bare = flag[:, 1] == 0
    e = np.concatenate([one[t[bare][:, [0, 1]]], one[t[bare][:, [1, 2]]]])
    piece = connected_components(sparse.coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (one.max() + 1,) * 2), directed=False)[1]
    of = piece[one[t[:, 0]]]
    found = None
    for i in np.unique(of[bare]):
        some = bare & (of == i)
        q = p[np.unique(t[some])]
        wide = np.ptp(q[:, 0]) > .12 * k and np.ptp(q[:, 2]) > .10 * k       # It goes all round her, and nothing else there does.
        if wide and q[:, 1].min() > new["Hips"][1] + .10 * k and q[:, 1].max() < new["ArmL"][1] + .03 * k and np.ptp(q[:, 1]) < .25 * k:
            found = some if found is None or p[t[some]][..., 1].mean() > p[t[found]][..., 1].mean() else found      # Her waist is a piece of its own too.
    assert found is not None, body
    q = p[np.unique(t[found])]
    q = q[q[:, 2] < np.median(q[:, 2])]
    xs = np.linspace(-.08, .08, 17) * k
    high = np.array([q[abs(q[:, 0] - x) < .016 * k, 1].max() for x in xs])
    return (lambda x: np.interp(x, xs, high)), found


def necked(body, v, g, edge, was, t):
    """The neck in front as low as the linen under it lets it be, and no lower. What is moved slides over her skin."""
    k = W.stand(body)[3]
    skin = W.under(body)[0]["skin"]
    top, band = band_top(body)
    chest = W.Surface(*(lambda p, tris: (p, tris[~band]))(*W.under(body)[1][:2]))          # The linen's upper edge is a ledge, and the neck isn't to lie on that.
    front = (was[:, 2] < 0) & (g.of["arm"] < .5)
    rim = (edge == 1) & front
    low = rim & (abs(was[:, 0]) < .03)
    much = top(v[low, 0]).max() + .0035 * k - v[low, 1].mean()
    # All of it at the lowest place, none at the shoulders, and below it less and less.
    line = np.nonzero(rim)[0]
    far, i = cKDTree(was[line][:, :2]).query(was[:, :2])
    deep = smooth(NECK - .012, LOW + .025, was[line][:, 1])
    share = deep[i] * smooth(.115, 0, far) * front * smooth(.5, .2, g.of["arm"])
    share[line] = deep
    off = skin.out(v)[0]
    v = v.copy()
    for _ in range(6):
        v[:, 1] += much / 6 * share
        d, way = skin.out(v)
        v += way * (np.minimum(off, .020 * k) - d).clip(-.02 * k, .02 * k)[:, None] * (share > .002)[:, None] * smooth(0, .15, share)[:, None]
    # One even line, nowhere below the linen, and close on her.
    n = t.max() + 1                                       # Without what is turned in.
    one = W.together(was[:n])
    q = np.zeros((one.max() + 1, 3))
    q[one] = v[:n]
    m = W.links(t, n, one)
    neck = np.zeros(len(q), bool)
    neck[one[edge[:n] == 1]] = True
    ring, = round_it(t, one, neck)
    of = np.zeros(len(q))
    of[one] = g.of["arm"][:n]
    to = even(q[ring], 2.2)
    ahead = to[:, 2] < new_mid(body)
    to[ahead, 1] = np.maximum(to[ahead, 1], to[ahead, 1].min() + 4.4 / k * to[ahead, 0] ** 2)       # Round at its lowest, too.
    for _ in range(4):
        x = to[:, 0]
        before = (to[:, 2] < new_mid(body)) & (abs(x) < .085 * k)
        lack = np.where(before, np.maximum(top(x) + .0025 * k - to[:, 1], 0), 0)
        to[:, 1] += np.maximum(even(ndimage.maximum_filter1d(lack, 5, mode="wrap"), 2.5), 0)
        to = even(to, 1.)
        d, way = chest.out(to)
        to += way * (.0032 * k - d)[:, None]

    def lift(q, share):
        i = np.nonzero(share > .01)[0]
        d, way = skin.out(q[i])
        q[i] += way * np.maximum(.0045 * k - d, 0)[:, None]
        return q
    q = drawn(q, m, ring, to, .045 * k, only=smooth(.5, .2, of), lift=lift)
    v[:n] = q[one]
    return v, much


def rehung(body, v, w, t, edge, arm):
    """Its edges were moved over her skin, and go with the skin they lie on now. A sleeve only ever goes with its arm."""
    k = W.stand(body)[3]
    p, _, held, _ = C.shape(W.A / "under" / (body + ".glb"))
    on_arm, head = held[:, C.ARMS].sum(1), held[:, -1] > .5
    held = held[:, :w.shape[1]] / np.maximum(held[:, :w.shape[1]].sum(1, keepdims=True), 1e-6)
    w = w.copy()

    def near(i, some):
        far, at = cKDTree(p[some]).query(v[i], k=6)
        part = 1 / (far + .004 * k) ** 2
        return (held[some][at] * (part / part.sum(1, keepdims=True))[..., None]).sum(1)
    for kind, far, some in ((1, .055, ~head), (3, .10, on_arm > .6)):
        rim = v[edge == kind]
        for side in ((-1, 1) if kind == 3 else (0,)):
            d = cKDTree(rim[rim[:, 0] * side >= 0]).query(v)[0]
            share = smooth(far * k, far * k * .4, d) * (smooth(.3, .6, arm) * (v[:, 0] * side > 0) if kind == 3 else smooth(.6, .3, arm))
            i = np.nonzero(share > .005)[0]
            new = near(i, some & (p[:, 0] * side >= 0))
            w[i] += (new - w[i]) * share[i][:, None]
    return w / w.sum(1, keepdims=True)


def new_mid(body):
    """Between before and behind, at somebody's neck."""
    return W.stand(body)[4]["Chest"][2]


def bare(body, v, t, edge):
    """Which triangles of her are seen in the neck of it, whatever is close to them (wear.py takes what lies near an armpit for hidden)."""
    k = W.stand(body)[3]
    p, tris = W.under(body)[1][:2]
    c = p[tris].mean(1)
    q = v[:len(edge)][edge == 1]
    q = q[q[:, 2] < new_mid(body)]
    order = np.argsort(q[:, 0])
    line = np.interp(c[:, 0], q[order, 0], q[order, 1])
    seen = (c[:, 2] < new_mid(body)) & (c[:, 0] > q[:, 0].min()) & (c[:, 0] < q[:, 0].max()) & (c[:, 1] > line + .003 * k)
    # And her arms, from just inside the sleeves down.
    held = C.shape(W.A / "under" / (body + ".glb"))[2]
    arm = held[:, C.ARMS].sum(1)[tris].mean(1) > .6
    new = W.stand(body)[4]
    for side, sign in (("L", -1), ("R", 1)):
        a = new["Arm" + side]
        way = W.unit(new["Elbow" + side] - a)
        end = v[:len(edge)][(edge == 3) & (v[:len(edge), 0] * sign > 0)]
        seen |= arm & (c[:, 0] * sign > 0) & ((c - a) @ way > ((end - a) @ way).mean() - .014 * k)
    return seen


def ring_of(v, w, t_edge, k):
    """Where the waist of the bodice is, as so many places round her from behind on over her right, with their weights."""
    i = np.nonzero(t_edge == 2)[0]
    q = v[i]
    mid = (q.min(0) + q.max(0)) / 2
    have = np.arctan2(q[:, 0] - mid[0], -(q[:, 2] - mid[2]))
    order = np.argsort(have)
    i, have = i[order], have[order]
    a = turns()[0]
    at = np.r_[have[-1] - 2 * np.pi, have, have[0] + 2 * np.pi]
    line = lambda x: np.stack([np.interp(a, at, np.r_[x[-1:], x, x[:1]][:, j]) for j in range(x.shape[1])], 1)
    ring, held = line(v[i]), line(w[i])
    return ring, held / held.sum(1, keepdims=True), i, have


def turned(rows, k):
    """With the hem turned in and up."""
    return np.concatenate([rows, rows[-1:] + inward(rows) * .012 * k + [0, .004 * k, 0], (rows[-1:] + rows[-2:-1]) / 2 + inward(rows) * .007 * k])


def common_dress():
    b = W.base("human_f")
    q, t, c, uv, gap, arm, edge = bodice()
    g = W.Garment(NAME, "Shirt", SHEET, on="human_f", who=W.WOMEN, open_below=True)
    g.told["dress"] = True
    g.thick = True                                         # Its skirt is so wide that a tabard has to lie further out.
    g.told["yoke"] = True                                  # On the shoulders it is thin.
    # Neck and sleeves are turned in to the skin.
    p1, t1, c1, more = W.turned_in(q, t, c, np.where(edge == 3, .010, .0050)[np.unique(W.rims(t, W.together(q))[(edge[W.rims(t, W.together(q))] != 2).all(1)])], some=edge != 2)
    full = lambda v, new: np.r_[v, new]
    g.sinks = .012
    g.add(p1, t1, c1, uv, rim=(np.arange(len(t1)) >= len(t)).astype(float), gap=full(gap, np.full(len(more), .0006)), arm=full(arm, arm[more]), **CLOTH)
    n0 = len(g.p)
    edges = np.r_[edge, np.zeros(len(more), int)]
    alone = W.Garment(NAME, "Shirt", SHEET, on="human_f")  # The bodice by itself is carried over as a shirt is.
    alone.add(p1, t1, c1, uv, gap=g.of["gap"], arm=g.of["arm"])
    alone.one = W.together(alone.p)
    was = alone.p
    # What hangs, on her as she is painted.
    cloud = W.sprinkle(b.p, b.tris[(b.arm < .3)[b.tris].all(1)], size=.004)[0]
    ring = ring_of(was, np.ones((len(was), 1)), edges, 1.)[0]
    begin = lambda ring, k: ring + inward(ring[None])[0] * .0035 * k + [0, OVERLAP * k, 0]
    rows = hangs(SHEET, "human_f", begin(ring, 1.), cloud, 1., HEM, .006)
    all_ = turned(rows, 1.)
    p2, t2, c2, _ = W.sewn(all_)
    t2, c2 = W.facing(p2, t2, c2, np.array([0, .6, 0]))
    cut = C.CUT[SHEET]
    long = WAIST - HEM
    v = np.linspace(0, 1, cut["rows"] + 1) ** .9
    round_ = lambda r: np.linalg.norm(np.diff(np.r_[r, r[:1]], axis=0), axis=1).sum()
    wide = round_(rows[-1]) * .7 + round_(rows[0]) * .3
    down = np.r_[-v * long, -long - .006, -long - .012]
    uv2 = np.stack([np.tile(np.linspace(0, 1, COLUMNS + 1), len(down)) * wide, np.repeat(down, COLUMNS + 1)], 1)
    g.add(p2, t2, c2, uv2, gap=-1, arm=0, rim=(t2.max(1) >= len(rows) * COLUMNS).astype(float), **CLOTH)
    m = len(all_) * COLUMNS

    def fit(body):
        k, new = W.stand(body)[3:]
        v0, w0 = W.fitted(alone, body)
        skin = W.under(body)[0]["skin"]
        v0[:len(q)] = bust(v0[:len(q)], t, edge, arm, new, k, skin)
        v0[:len(q)] = sleeves(v0[:len(q)], t, edge, arm, new, k, skin, gap * (.45 + .55 * k))
        v0, g.moved = necked(body, v0, alone, edges, was, t)
        w0[:len(q)] = rehung(body, v0[:len(q)], w0[:len(q)], t, edge, arm)
        # What is turned in goes with the edge it belongs to.
        ends = np.arange(len(q), len(v0))
        v0[ends] = v0[more] + tucked_in(v0, t1, more) * (np.where(edge[more] == 3, .010, .0050) * (.45 + .55 * k))[:, None]
        w0[ends] = w0[more]
        ring, held, at, _ = ring_of(v0, w0, edges, k)
        # Her waist is one seam, straight round her.
        level = ndimage.gaussian_filter1d(ring[:, 1], 9, mode="wrap")
        ring[:, 1] = level
        a = turns()[0]
        mid = (ring.min(0) + ring.max(0)) / 2
        turn = np.arctan2(v0[at, 0] - mid[0], -(v0[at, 2] - mid[2]))
        v0[at, 1] = np.interp(turn, np.sort(a), level[np.argsort(a)], period=2 * np.pi)
        low = cut["low"](new, k)
        cloud_, cloud_w = under_her(body, low, high=(ring[:, 1].mean() - new["Hips"][1]) / k)
        rows = hangs(SHEET, body, begin(ring, k), cloud_, k, low, .010 * k)
        room = (.008 + cut["room"] * np.linspace(0, 1, len(rows)) ** 2) * k
        w, *_ = swung(body, rows, held, cloud_, cloud_w, room)
        w = w.reshape(len(rows), COLUMNS, -1)
        g.hung, g.bared = (body, rows, w), (v0, t, edge)
        return np.concatenate([v0, turned(rows, k).reshape(-1, 3)]), np.concatenate([w0, w.reshape(-1, w.shape[-1]), w[-1], (w[-1] + w[-2]) / 2])
    g.fit = fit

    def light(v, n):
        """What is turned in at the hem faces as the outside beside it does, or it would come out where that draws in under a cloak."""
        n = n.reshape(-1, 3, 3).copy()
        hem = (g.face["group"] == 2) & (g.tris.max(1) >= n0 + len(rows) * COLUMNS)
        whole = W.normals(v, g.tris[~hem])
        of = np.arange(len(v))
        last = n0 + len(rows) * COLUMNS
        for i in range(2):
            of[last + i * COLUMNS:last + (i + 1) * COLUMNS] -= (i + 1) * COLUMNS
        n[hem] = W.unit(whole[of[g.tris[hem]]])
        return n.reshape(-1, 3)
    g.light = light

    def hide(body, mid, v):
        """Her legs as under the long skirt, all the linen, and whatever has the bodice right on it well inside its edges."""
        p, tris, held, _ = C.shape(W.A / "under" / (body + ".glb"))
        k, new = W.stand(body)[3:]
        rows = g.hung[1]
        arm_, y = held[:, C.ARMS].sum(1), p[:, 1]
        waist = (arm_ < .1) & (y < rows[0, :, 1].max() + .07 * k) & (y > rows[1, :, 1].min() - .03 * k) & (held[:, -1] < .15)
        cloth = W.sprinkle(v, g.tris[g.face["group"] == 1], size=.006 * k)[0]
        near = cKDTree(cloth).query(p)[0] < .024 * k
        e = W.rims(t, W.together(q))
        e = e[(edge[e] != 2).all(1)]
        ends = np.concatenate([v[e[:, 0]] * (1 - s) + v[e[:, 1]] * s for s in (0, .33, .67)])
        near &= (cKDTree(ends).query(p)[0] > .022 * k) & (held[:, -1] < .15)
        return inside(SHEET, body, g.hung) | (waist | near)[tris].all(1) | band_top(body)[1]
    g.hide = hide
    g.deep = 1.7
    g.spares = lambda body: C.hands(body) | bare(body, *g.bared)
    g.finish = lambda m_: colours(g, m_, wide, long)
    return g


def tucked_in(v, t, ids):
    """Which way is in, at some corners."""
    one = W.together(v[:t.max() + 1])
    whole = np.zeros((one.max() + 1, 3))
    np.add.at(whole, one, W.normals(v[:t.max() + 1], t))
    return -W.unit(whole)[one][ids]


def without_arms(full):
    """The unrolled picture without what her arms and hands left in it: an elbow's outline under the waist, and a dark line down each side
    of the back. What takes the place of the first are the folds right below, upside down."""
    full = full.astype(np.float32)
    down, round_ = np.mgrid[:C.DOWN, :C.ROUND].astype(np.float32)
    beside = np.minimum(round_, C.ROUND - round_)          # From the middle of the back.
    other = lambda to: cv2.remap(full, round_, to.astype(np.float32), cv2.INTER_LINEAR)
    share = smooth(140, 156, beside) * smooth(238, 222, beside) * smooth(64, 46, down)
    full = full * (1 - share[..., None]) + other(64 + (64 - down).clip(0) * 1.4) * share[..., None]
    share = smooth(520, 535, beside) * smooth(580, 565, beside) * smooth(418, 430, down) * smooth(480, 474, down)
    full = full * (1 - share[..., None]) + other(420 - (down - 420).clip(0)) * share[..., None]
    light = np.concatenate([full, full, full], 1).mean(-1)
    near, wide = (cv2.GaussianBlur(light, (0, 0), s, sigmaY=25)[:, C.ROUND:-C.ROUND] for s in (7, 42))
    share = smooth(150, 180, beside) * smooth(262, 232, beside)
    return full * (1 + (np.maximum(wide / near, 1) ** .8 - 1) * share)[..., None]


def plain(q, look, arm, bad):
    """Its colours without the broad shadows of the painting: each view has its own light, and where two meet there would be a line. Folds
    and seams stay, but none of them is black. arm: how much it is on an arm. bad: how much the painting is of no use here, 0 to 1: that
    gets the plain colour of what is round about."""
    look = np.maximum(look, 1)
    good = np.nonzero(bad < .05)[0]
    few = np.random.default_rng(3).choice(good, min(6000, len(good)), replace=False)
    usual = np.median(look[few], 0)
    at = np.c_[q, arm * .05]                               # A sleeve lies beside her, and isn't the same cloth.
    some = np.random.default_rng(4).choice(len(q), min(6000, len(q)), replace=False)
    d = (at[some] ** 2).sum(1)[:, None] + (at[few] ** 2).sum(1)[None] - 2 * at[some] @ at[few].T
    d -= d.min(1, keepdims=True)                           # Where nothing good is near, the nearest there is.
    w = np.exp(-d / (2 * .030 ** 2))
    broad = (w @ look[few]) / w.sum(1, keepdims=True)
    far, i = cKDTree(at[some]).query(at, k=6)
    near = 1 / (far + .002)
    broad = (broad[i] * near[..., None]).sum(1) / near.sum(1)[:, None]
    look = look * (1 - bad)[:, None] + broad * bad[:, None]
    look = look * (usual / broad) ** .8
    return look * (np.maximum(.82 * usual.mean() / look.mean(-1), 1) ** .6)[:, None]


def colours(g, m, wide, long):
    """The painter's picture: straight on for the bodice, unrolled for what hangs, with a weave in both."""
    full = without_arms(unrolled(SHEET)[0])
    flat, _ = flat_places(g, m)
    p, group = m["place"], m["group"]
    weave = 1 + .020 * noise(p, .004, 31) + .025 * noise(p * [1, .3, 1], .012, 32) + .02 * noise(p, .05, 33)
    i = group == 2
    u, v = (flat[..., 0] / wide) % 1., -flat[..., 1] / long
    at = [v[i].clip(0, 1) * (C.DOWN - 1), u[i] * C.ROUND]
    look = np.stack([ndimage.map_coordinates(full[..., c], at, order=1, mode="grid-wrap") for c in range(3)], -1)
    # Gathered under the seam, also where an arm was in the way of the painter: fine folds that run out a hand's breadth below.
    deep = v[i] * long
    x = u[i] * 2 * np.pi
    pleat = np.sin(x * 46 + 1.3 * np.sin(x * 5 + 1) + .8 * np.sin(x * 11)) * smooth(.115, .005, deep)
    m["colour"][i] = look * (weave[i] * (1 - .24 * smooth(.011, .002, deep)) * (1 + .075 * pleat))[:, None]
    m["raise"][i] = .8
    i = group == 1
    look = m["colour"][i]
    q = p[i]
    # The very edge is painted in the shadow on her skin. It gets what is just inside of it, as light as all the rest, and a hem.
    b = W.base("human_f")
    neck = neckline(q, neck_mid(b))
    sleeve = np.full(len(q), 9.)
    for side in (-1, 1):
        a, e = b.joints[:2] * [side * np.sign(b.joints[0, 0]), 1, 1]
        way = W.unit(e - a)
        sleeve = np.minimum(sleeve, np.where((q[:, 0] * side > .12) & (b.arm[b.tree.query(q)[1]] > .5), (ENDS - a[1]) / way[1] - (q - a) @ way, 9))
    edge, inner = (neck < .020) | (sleeve < .026), (neck > .012) & (neck < .035) | (sleeve > .018) & (sleeve < .042)
    usual = np.median(look.mean(-1))
    some = look[inner] * (usual / np.maximum(look[inner].mean(-1), 1))[:, None]
    share = np.maximum(smooth(.020, .011, neck), smooth(.026, .017, sleeve))[edge][:, None]
    look[edge] = look[edge] * (1 - share) + some[cKDTree(q[inner]).query(q[edge], k=24)[1]].mean(1) * share
    # And under her arms, where the painter's view from the side has an arm and its shadow, there is plain cloth, and nowhere skin.
    cloth = np.median(look, 0)
    pink = look[:, 0] / np.maximum(look[:, 2], 1) / (cloth[0] / cloth[2])
    pit = smooth(.112, .132, abs(q[:, 0])) * smooth(1.13, 1.17, q[:, 1]) * smooth(1.35, 1.31, q[:, 1]) * (sleeve > 1)
    pit = np.maximum(pit, smooth(1.12, 1.24, pink))
    line = lambda far, at: smooth(.0016, .0005, abs(far - at))
    hem = 1 - .15 * np.maximum(line(neck, .0085), line(sleeve, .0145))
    m["colour"][i] = plain(q, look, b.arm[b.tree.query(q, k=8)[1]].mean(1), pit) * (weave[i] * hem)[:, None]
    m["colour"][i] *= np.median(m["colour"][group == 2], 0) / np.median(m["colour"][i], 0)     # All of it is one cloth.
    # The seam she is sewn together at.
    m["colour"][i] *= (1 - .32 * smooth(.0052, .0018, p[i][:, 1] - WAIST))[:, None]
    # Unbleached: a healer's linen is the only white there is.
    m["colour"] = m["colour"] * [.90, .865, .79]


GARMENTS = [common_dress]
