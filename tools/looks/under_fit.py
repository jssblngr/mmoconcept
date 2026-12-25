"""The bare anatomy of a people, fitted to their painting (under.py makes the rest from it).

Three steps, all in metres, y up, facing -z:
1. Whichever build of MakeHuman's CC0 body is nearest: how muscular and how heavy (tools/makehuman.py UNDER).
2. Its landmarks go to the painted ones: heights by one smooth curve, arms by their joints, girth by the painted widths.
3. Then the outline is drawn to the painted one from the front, the side and the back, as one sheet that bends and never
   creases: every correction is spread as evenly over the skin as it can be (bi-Laplacian), so that the anatomy's own round
   shoulders, armpits and muscles stay.
settle() then takes it from the painted stance to the one the figure's bones are at rest in.
"""
import sys
from pathlib import Path

import numpy as np
from scipy import ndimage, sparse
from scipy.interpolate import PchipInterpolator
from scipy.sparse.linalg import splu
from scipy.spatial import cKDTree

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent)]
import bodies  # noqa: E402
import makehuman as mh  # noqa: E402
from under_sheets import ARMS as EDGES, TALL, Figure  # noqa: E402

# Corners of the anatomy that are easy to find in a painting too, all on the middle line but the nipple.
NAVEL, NIPPLE, PIT, CHIN = 4121, 1782, 1524, 5296
# Rows of the paintings, read by eye as those in under_sheets.py: the nipple, or where a band stands out most, and the navel.
ROWS = {"human_m": (511, 695), "human_f": (545, 718), "elf_m": (504, 688), "elf_f": (512, 682), "dwarf_m": (543, 745),
        "dwarf_f": (590, 755), "halfling_m": (595, 805), "halfling_f": (615, 795), "zo_m": (471, 663), "zo_f": (520, 690),
        "fen_m": (500, 683), "fen_f": (505, 686), "thoom_m": (628, 818), "thoom_f": (580, 737)}
# How long the nearer foot is, heel to toe, in metres.
FOOT = {"human_m": .250, "human_f": .234, "elf_m": .266, "elf_f": .256, "dwarf_m": .256, "dwarf_f": .245, "halfling_m": .218,
        "halfling_f": .200, "zo_m": .355, "zo_f": .330, "fen_m": .262, "fen_f": .244, "thoom_m": .300, "thoom_f": .233}
ARMS = ("Arm", "Elbow", "Hand")
LEGS = ("Thigh", "Shin", "Boot")


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def curve(at, to, x):
    """A smooth line through some places, going on straight past the ends."""
    at, to = np.asarray(at, float), np.asarray(to, float)
    o = np.argsort(at)
    at, to = at[o], to[o]
    f = PchipInterpolator(at, to)
    x = np.asarray(x, float)
    a, b = (to[1] - to[0]) / (at[1] - at[0]), (to[-1] - to[-2]) / (at[-1] - at[-2])
    return np.where(x < at[0], to[0] + (x - at[0]) * a, np.where(x > at[-1], to[-1] + (x - at[-1]) * b, f(np.clip(x, at[0], at[-1]))))


class Painting:
    """The outline of a painted figure in metres: one half, evened out over both sides and over front and back."""

    def __init__(self, body):
        self.body, self.fig = body, Figure(body)
        f, m = self.fig, self.fig.marks
        self.metre, self.tall = f.metre, TALL[body]
        self.marks = m
        self.y = lambda row: (m["sole"] - np.asarray(row, float)) * self.metre
        self.row = lambda y: m["sole"] - np.asarray(y, float) / self.metre
        self.split = max(f.views[v]["split"] for v in f.views)
        nip, navel = ROWS[body]
        self.at = {k: float(self.y(v)) for k, v in dict(m, nip=nip, navel=navel, split=self.split).items()}
        # Where the paper is behind the ankle from the side is behind the ankle of the body.
        self.back0 = float(f.side[m["ankle"]].mean())

    def half(self, part, y, end=1):
        """How far from the middle: all, trunk; arm and leg have an outer (1) and an inner (0) edge."""
        row, out = self.row(y), []
        for v in self.fig.views.values():
            mid = v["mid"]
            read = lambda a: np.interp(row, np.arange(len(a)), a)
            if part in ("all", "trunk"):
                a, b = mid - read(v[part][:, 0]), read(v[part][:, 1]) - mid
                # Hair that hangs down one side of the neck is not shoulder.
                hang = row < self.marks["shoulder"]
                out.append(np.where(hang, np.minimum(a, b), (a + b) / 2))
            else:
                left, right = v[part + "0"], v[part + "1"]
                out.append(((mid - read(left[:, 1 - end])) + (read(right[:, end]) - mid)) / 2)
        return np.mean(out, 0) * self.metre

    def beside(self, y):
        """The nearer arm from the side: z of its front edge and of its back edge."""
        t = np.array(EDGES[self.body], float)
        row = self.row(y)
        return tuple(-(np.interp(row, t[:, 0], t[:, c]) - self.back0) * self.metre for c in (2, 1))

    def side(self, y, front):
        """z of the outline from the side."""
        a = self.fig.side[:, 1 if front else 0]
        return -(np.interp(self.row(y), np.arange(len(a)), a) - self.back0) * self.metre


class Anatomy:
    """MakeHuman's body as this people are built, arms lowered as painted, both halves alike."""

    def __init__(self, cache, body, up, fore):
        name = "under_" + body
        mh.BODIES[name], mh.DETAILS[name] = mh.UNDER[body], mh.UNDER_DETAILS.get(body, {})
        bodies.SPEC[name] = {"rig": "human"}
        a = bodies.Body(Path(cache), name)
        keep = a.weights.copy()
        a.pose()
        self.lower(a, up, fore)
        a.to_game()
        turn = lambda v: np.stack([v[..., 0], v[..., 2], -v[..., 1]], -1)
        p = turn(a.points)
        tris, corner = [], []
        for f in a.groups["body"]:
            _, ids, uvs = a.faces[f]
            for k in range(1, len(ids) - 1):
                tris.append((ids[0], ids[k], ids[k + 1]))
                corner.append((uvs[0], uvs[k], uvs[k + 1]))
        tris, corner = np.array(tris), np.array(corner)
        used, t = np.unique(tris, return_inverse=True)
        tris = t.reshape(-1, 3)
        self.index = {int(v): i for i, v in enumerate(used)}
        p, w = p[used], a.game_weights()[used]
        self.names = bodies.BONES
        self.full, self.full_names = keep[used], a.names
        # The other half of each corner, found before thick thighs meet in the middle.
        r = np.array(mh.read_obj(Path(cache) / "data/3dobjs/base.obj")[0])[used]
        self.mirror = cKDTree(r).query(r * [-1, 1, 1])[1]
        swap = [self.names.index(n[:-1] + {"L": "R", "R": "L"}[n[-1]]) if n[-1] in "LR" and n != "Chest" else i for i, n in enumerate(self.names)]
        self.w = (w + w[self.mirror][:, swap]) / 2
        self.p = self.even(p)
        if np.einsum("ij,ij->i", np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]]), p[tris].mean(1) - [0, p[tris].mean((0, 1))[1], 0]).mean() < 0:
            tris, corner = tris[:, ::-1], corner[:, ::-1]
        self.tris, self.corner, self.uvs = tris, corner, np.array(a.uvs)
        self.joints = {n: turn(np.asarray(v)) for n, v in a.joints.items()}
        col = lambda *n: sum(self.w[:, self.names.index(k + s)] for k in n for s in "LR")
        self.arm, self.leg = np.clip(col(*ARMS), 0, 1), np.clip(col(*LEGS), 0, 1)
        self.fore = np.clip(col("Elbow", "Hand") / np.maximum(self.arm, 1e-6), 0, 1)
        self.hand = col("Hand")
        self.sign = np.where(r[:, 0] * np.sign((r[:, 0] * self.p[:, 0]).sum()) < 0, -1., 1.)

    def even(self, p):
        return (p + p[self.mirror] * [-1, 1, 1]) / 2

    @staticmethod
    def lower(a, up, fore):
        """The arms along the painted ones. up and fore: which way the upper arm and the forearm go on its left (x, y, z)."""
        from bodies import align, swing, twist_split, unit
        rot = a.rotations
        for side, s in (("L", 1), ("R", -1)):
            h = lambda b: a.head(b + "." + side)  # noqa: E731
            u0, f0 = h("lowerarm01") - h("upperarm01"), h("wrist") - h("lowerarm01")
            thumb0 = h("finger1-2") - h("wrist")
            u1, f1 = np.array(up) * [s, 1, -1], np.array(fore) * [s, 1, -1]
            u = align(u0, np.cross(u0, f0), u1, np.cross(u1, [0, 0, 1]))
            f = align(f0, thumb0, f1, np.array([-s * .12, 0, 1]))
            rot["shoulder01." + side] = twist_split(swing(u0, u @ u0 * .7 + u0 * .3), unit(u0), 0)
            rot["upperarm01." + side] = twist_split(u, unit(u0), .5)
            rot["upperarm02." + side] = u
            rot["lowerarm01." + side] = twist_split(f, unit(f0), .5)
            rot["lowerarm02." + side] = f
        world, done = {}, set()

        def visit(b):
            if b in done:
                return
            par = a.parent[b]
            if par:
                visit(par)
            done.add(b)
            pr, pt = world[par] if par else (np.eye(3), np.zeros(3))
            hd = a.head(b)
            r = rot.get(b, pr)
            world[b] = (r, pr @ hd + pt - r @ hd)
        for b in a.parent:
            visit(b)
        a.world = world
        posed = np.zeros_like(a.rest)
        for i, n in enumerate(a.names):
            r, t = world[n]
            posed += a.weights[:, i:i + 1] * (a.rest @ r.T + t)
        lone = a.weights.sum(1) == 0
        posed[lone] = a.rest[lone]
        a.posed = posed


class Cloud:
    """Places all over the skin, held to its corners, so that long thin triangles are measured as well as short ones."""

    def __init__(self, tris, p, many=90000):
        r = np.random.default_rng(1)
        area = np.linalg.norm(np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]]), axis=1)
        of = r.choice(len(tris), many, p=area / area.sum())
        self.t, self.w = tris[of], r.dirichlet((1, 1, 1), many)

    def __call__(self, v):
        return np.einsum("ij,ij...->i...", self.w, v[self.t])


def reach(q, some, hs, wide=.005, of=np.max):
    """How far out some places are at each height, holes bridged and evened a little."""
    q = q[some]
    out = np.array([of(abs(q[k, 0])) if (k := abs(q[:, 1] - h) < wide).any() else np.nan for h in hs])
    ok = np.isfinite(out)
    return ndimage.gaussian_filter1d(np.interp(hs, hs[ok], out[ok]), 1, mode="nearest")


def depth(q, some, hs, wide=.005):
    q = q[some]
    out = np.array([(q[k, 2].min(), q[k, 2].max()) if (k := abs(q[:, 1] - h) < wide).any() else (np.nan, np.nan) for h in hs])
    ok = np.isfinite(out[:, 0])
    return np.stack([ndimage.gaussian_filter1d(np.interp(hs, hs[ok], out[ok, c]), 1, mode="nearest") for c in (0, 1)])


def limb(p, a, b, c, to, bend, girth, along):
    """An arm from its three joints a, b, c to three others, drawn out to girth, a function of how far along it is."""
    out = np.zeros_like(p)
    for (s0, e0), (s1, e1), w, k in (((a, b), to[:2], 1 - bend, 0), ((b, c), to[1:], bend, 1)):
        d0, d1 = e0 - s0, e1 - s1
        l0, l1 = np.linalg.norm(d0), np.linalg.norm(d1)
        r = bodies.swing(d0, d1)
        u = d0 / l0
        q = p - s0
        t = q @ u
        across = q - t[:, None] * u
        out += w[:, None] * (((t * l1 / l0)[:, None] * u + across * girth(along)[:, None]) @ r.T + s1)
    return out


class Fit:
    def __init__(self, cache, body, rest, log=print, turns=9):
        self.body, self.paint, self.rest = body, Painting(body), rest
        self.k = k = self.paint.tall / 1.8                  # Every length below is a man's.
        P = self.paint
        s = self.s
        at = P.at
        elbow = np.array([(P.half("arm", at["elbow"], 0) + P.half("arm", at["elbow"], 1)) / 2, at["elbow"], 0])
        wrist = np.array([(P.half("arm", at["wrist"], 0) + P.half("arm", at["wrist"], 1)) / 2, at["wrist"], 0])
        thick = (P.half("arm", at["split"] - .02 * k, 1) - P.half("arm", at["split"] - .02 * k, 0)) / 2
        zs = {n: s(n)[2] - s("Arm")[2] for n in ("Elbow", "Hand")}
        elbow[2], wrist[2] = zs["Elbow"], zs["Hand"]
        ys = np.linspace(at["split"], at["pit"], 80)
        outer = np.maximum.accumulate(P.half("all", ys)[::-1])[::-1]
        over, out = 1.0, 1.0
        for _ in range(2):
            # The joint of the shoulder lies as deep in the painted arm as in the anatomy's own.
            x = P.half("all", at["split"]) - thick
            for _ in range(8):
                y = np.interp(-(x + .25 * thick), -outer, ys) - over * thick
                x = np.interp(y, ys, outer) - out * thick
            shoulder = np.array([x, y, 0])
            u, f = elbow - shoulder, wrist - elbow
            A = self.A = Anatomy(cache, body, u / np.linalg.norm(u), f / np.linalg.norm(f))
            j = A.joints["ArmR"]
            rim = Cloud(A.tris, A.p)(A.p)
            own = rim[(rim[:, 0] > 0) & (abs(rim[:, 1] - j[1] + .11) < .004)]
            arm_ = own[own[:, 0] > j[0] - .035]
            r = np.ptp(arm_[:, 0]) / 2
            over = (rim[abs(rim[:, 0] - j[0] - .25 * r) < .004][:, 1].max() - j[1]) / r
            out = (rim[abs(rim[:, 1] - j[1]) < .004][:, 0].max() - j[0]) / r
        self.to = np.array([shoulder, elbow, wrist])
        self.near = self.ring()
        self.cloud = Cloud(A.tris, A.p)
        self.at_ = {n: self.cloud(getattr(A, n)) for n in ("arm", "leg", "fore", "hand")}
        self.p = self.placed()
        self.draw(log, turns)

    def s(self, n):
        """Where a pair of bones is at rest, the same on both sides."""
        a, b = self.rest[n + "L"], self.rest[n + "R"]
        return np.array([(abs(a[0]) + abs(b[0])) / 2, a[1], (a[2] + b[2]) / 2])

    def ring(self):
        t = self.A.tris
        n = len(self.A.p)
        e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]])
        m = sparse.coo_matrix((np.ones(2 * len(e)), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), (n, n)).tocsr()
        m.data[:] = 1
        return m

    def mark(self, v):
        return self.A.p[self.A.index[v]]

    def placed(self):
        """The anatomy with its landmarks where the painted ones are."""
        A, P, at, k = self.A, self.paint, self.paint.at, self.k
        p, j = A.p, A.joints
        line = (abs(p[:, 0]) < .004) & (A.leg + A.arm < .9) & (p[:, 1] > .5)
        fork = p[line, 1].min()
        mine = [p[:, 1].min(), j["BootL"][1], j["ShinL"][1], fork, self.mark(NAVEL)[1], self.mark(NIPPLE)[1], self.mark(PIT)[1], self.mark(CHIN)[1]]
        his = [0, at["ankle"], at["knee"], at["crotch"] + .035 * k, at["navel"], at["nip"], at["pit"], at["chin"]]
        h = curve(mine, his, p[:, 1])
        hs = np.arange(-.02, 2.0, .01)
        to = curve(mine, his, hs)
        q, T = self.cloud(p), self.at_
        body = T["arm"] < .3
        # The trunk as wide as painted.
        wide = reach(q, body & (T["leg"] < .6), hs)
        neck = reach(q, T["arm"] < .02, hs)
        want = P.half("trunk", to)
        s_arm = self.to[0][0] / abs(j["ArmL"][0])
        ratio = want / wide
        top, low = np.interp([at["split"], at["waist"]], to, hs)
        ratio = np.where(hs > top, s_arm, np.where(hs < low, np.interp(low, hs, ratio), ratio))
        thin = P.half("all", at["chin"] + .45 * (at["pit"] - at["chin"])) / np.interp(np.interp(at["chin"] + .45 * (at["pit"] - at["chin"]), to, hs), hs, neck)
        thin = min(thin, 1.3 * k)
        throat = smooth(self.mark(PIT)[1] - .02, self.mark(PIT)[1] + .045, hs)
        ratio = ndimage.gaussian_filter1d(ratio, 3.5, mode="nearest") * (1 - throat) + thin * throat
        sx = np.interp(p[:, 1], hs, ratio)
        skull = smooth(self.mark(CHIN)[1] - .02, self.mark(CHIN)[1] + .03, p[:, 1])
        sx += (k - sx) * skull
        # And as deep.
        z0, z1 = depth(q, body, hs)
        f, b = P.side(np.minimum(to, at["chin"] + .62 * (at["pit"] - at["chin"])), True), P.side(np.minimum(to, at["chin"]), False)
        sz = ndimage.gaussian_filter1d(np.clip((b - f) / (z1 - z0), .5, 2.5), 4, mode="nearest")
        mid0, mid1 = ndimage.gaussian_filter1d((z0 + z1) / 2, 4), ndimage.gaussian_filter1d((f + b) / 2, 4)
        z = (p[:, 2] - np.interp(p[:, 1], hs, mid0)) * np.interp(p[:, 1], hs, sz) + np.interp(p[:, 1], hs, mid1)
        trunk = np.stack([p[:, 0] * sx, h, z], 1)
        # Each leg about its own middle.
        inner, outer = reach(q, T["leg"] > .6, hs, of=np.min), reach(q, T["leg"] > .6, hs)
        a, b = P.half("leg", np.minimum(to, at["hem"] - .02 * k), 0), P.half("leg", np.minimum(to, at["hem"] - .02 * k), 1)
        ankle = to < at["ankle"] + .03 * k
        size = (b - a) / (outer - inner)
        hold = np.interp(at["ankle"] + .03 * k, to, size)
        size = ndimage.gaussian_filter1d(np.where(ankle, hold, size), 2.5, mode="nearest")
        c0, c1 = (inner + outer) / 2, (a + b) / 2
        c0 = np.where(ankle, np.interp(at["ankle"] + .03 * k, to, c0), c0)
        c1 = np.where(ankle, np.interp(at["ankle"] + .03 * k, to, c1), c1)
        c0, c1 = ndimage.gaussian_filter1d(c0, 2.5, mode="nearest"), ndimage.gaussian_filter1d(c1, 2.5, mode="nearest")
        look = lambda v: np.interp(p[:, 1], hs, v)
        g = look(size)
        zc = look(mid0)
        legs = np.stack([A.sign * (look(c1) + (abs(p[:, 0]) - look(c0)) * g), h, look(mid1) + (p[:, 2] - zc) * g], 1)
        legs[:, 2] += (z - legs[:, 2]) * smooth(at["ankle"], at["ankle"] + .10 * k, h) * .5
        # A foot keeps its own form and is as long as painted.
        sole = q[:, 1] < .05
        long = FOOT[self.body] / np.ptp(q[sole, 2])
        foot = smooth(at["ankle"] + .035 * k, at["ankle"] - .05 * k, h)
        heel = (p[:, 2] - j["BootL"][2]) * long + np.interp(j["BootL"][1], hs, mid1)
        across = A.sign * (look(c1) + (abs(p[:, 0]) - look(c0)) * (long + g) / 2)
        legs[:, 2] += (heel - legs[:, 2]) * foot
        legs[:, 0] += (across - legs[:, 0]) * foot
        low = smooth(fork + .06, fork - .05, p[:, 1])[:, None]
        out = trunk * (1 - low) + legs * low
        # The arms from joint to joint.
        S, E, W = [np.array([abs(j[n + "L"][0]), j[n + "L"][1], j[n + "L"][2]]) for n in ARMS]
        q = p * np.stack([A.sign, np.ones(len(p)), np.ones(len(p))], 1)
        along = np.where(A.fore < .5, np.clip((q - S) @ (E - S) / ((E - S) @ (E - S)), -.3, 1.05), 1 + np.clip((q - E) @ (W - E) / ((W - E) @ (W - E)), 0, 1.2))
        ts = np.arange(.25, 2.0, .05)
        there, q_ = self.cloud(along), self.cloud(q)
        got = np.array([np.ptp(q_[kk, 0]) if (kk := (T["arm"] > .8) & (abs(there - t) < .02)).sum() > 5 else np.nan for t in ts])
        yy = np.where(ts < 1, self.to[0][1] + (self.to[1][1] - self.to[0][1]) * ts, self.to[1][1] + (self.to[2][1] - self.to[1][1]) * (ts - 1))
        ok = yy < at["split"] - .01 * k
        need = P.half("arm", yy, 1) - P.half("arm", yy, 0)
        r = ndimage.gaussian_filter1d(np.interp(ts, ts[ok & np.isfinite(got)], (need / got)[ok & np.isfinite(got)]), 2, mode="nearest")
        self.girth = lambda t: np.interp(t, ts, r)
        to_ = self.to.copy()
        to_[:, 2] += np.interp(self.to[0][1], h[np.argsort(h)], trunk[np.argsort(h), 2]) * 0 + self.shoulder_z(S, p, hs, mid0, sz, mid1)
        self.to = to_
        arm = limb(q, S, E, W, to_, A.fore, self.girth, along)
        arm[:, 0] *= A.sign
        out = out * (1 - A.arm[:, None]) + arm * A.arm[:, None]
        self.along = along
        return A.even(out)

    @staticmethod
    def shoulder_z(S, p, hs, mid0, sz, mid1):
        look = lambda v: np.interp(S[1], hs, v)
        return (S[2] - look(mid0)) * look(sz) + look(mid1)

    def solve(self, pulls, stiff, still):
        """The smoothest way to move everything so that some places go as far as they should. pulls: for x, y and z the
        places of the cloud, how far, and how much each counts. still: how much every corner would rather stay."""
        n = len(self.p)
        many = np.asarray(self.near.sum(1)).ravel()
        L = sparse.eye(n) - sparse.diags(1 / many) @ self.near
        Q = (L.T @ L) * stiff + sparse.eye(n) * still + (L + L.T) * still * 5
        out = np.zeros((n, 3))
        C = self.cloud
        for c, (i, d, w) in enumerate(pulls):
            r = np.repeat(np.arange(len(i)), 3)
            B = sparse.coo_matrix((C.w[i].ravel(), (r, C.t[i].ravel())), (len(i), n)).tocsr()
            out[:, c] = splu((Q + B.T @ sparse.diags(w) @ B).tocsc()).solve(B.T @ (w * d))
        return self.A.even(out)

    def draw(self, log, turns):
        A, P, at, k, T = self.A, self.paint, self.paint.at, self.k, self.at_
        step = .008 * k
        ys = np.arange(at["split"], at["chin"] + .5 * (at["pit"] - at["chin"]), .002)
        slope = np.stack([ndimage.gaussian_filter1d(P.half("all", ys), 2, mode="nearest"), ys], 1)
        tree = cKDTree(slope)
        half = self.cloud(A.sign) < 0
        arm, trunk, leg = T["arm"] > .5, T["arm"] < .25, T["leg"] > .5
        off = [0]
        for turn in range(turns):
            p = self.cloud(self.p)
            stiff = [60, 40, 25, 15, 10, 7, 5, 4, 3][turn]
            pulls = [([], [], []) for _ in range(3)]
            row = np.round(p[:, 1] / step).astype(int)
            order = np.argsort(row, kind="stable")
            first = np.searchsorted(row[order], np.arange(-9, 400))
            at_row = lambda y: order[first[int(round(y / step)) + 9]:first[int(round(y / step)) + 10]]

            def pull(c, i, d, w=1.):
                for a, v in zip(pulls[c], (i, float(d), w)):
                    a.append(v)
            for y in np.arange(at["wrist"] + .01 * k, at["split"] - .015 * k, step):
                near = at_row(y)
                i = near[half[near] & arm[near]]
                if len(i):
                    for end, e in ((1, i[np.argmin(p[i, 0])]), (0, i[np.argmax(p[i, 0])])):
                        pull(0, e, -P.half("arm", p[e, 1], end) - p[e, 0])
                    # As deep as from the side, where it hangs.
                    if P.row(y) > EDGES[self.body][0][0]:
                        f, b = P.beside(y)
                        thin = (b - f - np.ptp(p[i, 2])) / 2
                        pull(2, i[np.argmin(p[i, 2])], -thin), pull(2, i[np.argmax(p[i, 2])], thin)
                i = near[half[near] & trunk[near]]
                if len(i) and y > at["waist"] + .01 * k:
                    e = i[np.argmin(p[i, 0])]
                    pull(0, e, -P.half("trunk", p[e, 1]) - p[e, 0])
            for y in np.arange(at["ankle"] - .005 * k, at["hem"] - .012 * k, step):
                near = at_row(y)
                i = near[half[near] & leg[near]]
                if len(i):
                    for end, e in ((1, i[np.argmin(p[i, 0])]), (0, i[np.argmax(p[i, 0])])):
                        pull(0, e, -P.half("leg", p[e, 1], end) - p[e, 0])
                    # The other leg stands a little ahead, so below the knee only the calf is certain.
                    e = i[np.argmax(p[i, 2])]
                    pull(2, e, P.side(p[e, 1], False) - p[e, 2])
                    if y > at["knee"] + .03 * k:
                        e = i[np.argmin(p[i, 2])]
                        pull(2, e, P.side(p[e, 1], True) - p[e, 2])
            # What the linen hides goes on evenly up from the knee.
            hem = at["hem"] - .02 * k
            for y in np.arange(at["hem"], at["crotch"] - .02 * k, step * 2):
                near = at_row(y)
                i = near[half[near] & leg[near]]
                if len(i):
                    e, t = i[np.argmin(p[i, 0])], y - hem
                    pull(0, e, -min(P.half("leg", hem, 1) + .16 * t, P.half("leg", y, 1) - .016 * k) - p[e, 0], .4)
                    for e, front in ((i[np.argmin(p[i, 2])], True), (i[np.argmax(p[i, 2])], False)):
                        want = P.side(hem, front) + (P.side(y, front) - P.side(hem, front)) * .8 + (.012 if front else -.012) * k * min(t / (.05 * k), 1)
                        pull(2, e, want - p[e, 2], .4)
            # Shoulders and neck: each place on the rim straight to the nearest of the painted line.
            for y in np.arange(at["split"] - .01 * k, at["chin"] + .5 * (at["pit"] - at["chin"]), step * .7):
                near = at_row(y)
                i = near[half[near]]
                if len(i):
                    e = i[np.argmin(p[i, 0])]
                    _, n = tree.query([-p[e, 0], p[e, 1]])
                    if 0 < n < len(slope) - 1:
                        pull(0, e, -slope[n, 0] - p[e, 0]), pull(1, e, slope[n, 1] - p[e, 1])
            # From the side: chest, belly and throat, back and nape.
            for y in np.arange(at["waist"] - .02 * k, at["chin"] + .05 * k, step):
                near = at_row(y)
                i = near[trunk[near] & half[near]]
                if not len(i):
                    continue
                if y < at["chin"] + .38 * (at["pit"] - at["chin"]):
                    e = i[np.argmin(p[i, 2])]
                    pull(2, e, P.side(p[e, 1], True) - p[e, 2])
                e = i[np.argmax(p[i, 2])]
                pull(2, e, P.side(p[e, 1], False) - p[e, 2])
            # Feet stand where they are.
            low = np.nonzero(p[:, 1] < .05 * k)[0][::20]
            for c in range(3):
                for e in low:
                    pull(c, e, 0, .3)
            pulls = [[np.array(v, t) for v, t in zip(c, (int, float, float))] for c in pulls]
            off = np.concatenate([abs(c[1][c[2] > .5]) for c in pulls])
            self.p = self.p + self.solve(pulls, stiff, .002)
        if turns:
            log("  %s: off the painting by %.1f mm in the middle, %.1f at the worst twentieth" % (self.body, 1000 * np.median(off), 1000 * np.percentile(off, 95)))

    def settle(self, clothed, chin, tip):
        """Into the stance the bones are at rest in. clothed: places all over the trunk of the clothed figure. chin: how high
        the chins of its faces are, and tip: how far forward (z)."""
        P, at, k, r = self.paint, self.paint.at, self.k, self.rest
        side = P.fig.side
        up = chin - at["chin"]
        # The shoulders as far under the chin as painted. The knee halfway to where the bones bend: all the way, a Dwarf's calf
        # would be squashed.
        self.up = lambda y: curve([0, at["ankle"], at["knee"], at["crotch"], at["waist"], at["nip"], at["pit"], at["chin"], at["chin"] + .3 * k],
                                  [0, at["ankle"], (self.s("Shin")[1] + at["knee"]) / 2, at["crotch"] + .15 * up, at["waist"] + .4 * up, at["nip"] + .8 * up, at["pit"] + up, chin, chin + .3 * k], y)
        # And over the hips and the chest of the clothed figure, whose cloaks have to fit, and as far behind the chin as painted.
        ys = np.linspace(at["waist"], at["nip"], 14)
        off = []
        for y in ys:
            q = clothed[abs(clothed[:, 1] - self.up(y)) < .01 * k, 2]
            if len(q) > 20:
                off.append((y, np.percentile(q, [2, 98]).mean() - (P.side(y, True) + P.side(y, False)) / 2))
        off = np.array(off)
        shift = float(np.median(off[:, 1]))
        painted_tip = -(side[P.marks["chin"] - 26:P.marks["chin"] - 6, 1].max() - P.back0) * P.metre
        neck = tip - painted_tip
        self.limits = shift, neck
        out = []
        for s in "LR":
            knee, foot = r["Shin" + s], r["Boot" + s]
            middle = lambda y: (P.half("leg", y, 0) + P.half("leg", y, 1)) / 2
            sign = -1 if s == "L" else 1
            dx = [sign * foot[0] - middle(at["ankle"] + .03 * k), sign * foot[0] - middle(at["ankle"] + .03 * k), sign * knee[0] - middle(at["knee"]), 0, 0]
            zk = (P.side(at["knee"], True) + P.side(at["knee"], False)) / 2
            out.append((sign, dx, [foot[2], foot[2], (knee[2] - zk) * .6 + shift * .4, shift, shift]))
        self.legs = out
        self.shift = lambda y: curve([at["crotch"], at["waist"], at["nip"], at["pit"], at["chin"], at["chin"] + .2 * k], [shift, shift, shift, shift + .75 * (neck - shift), neck, neck], y)
        S = self.to[0]
        self.arms = [np.array([[S[0], self.up(S[1]), S[2] + self.shift(S[1])], [abs(r["Elbow" + s][0]), *r["Elbow" + s][1:]], [abs(r["Hand" + s][0]), *r["Hand" + s][1:]]]) for s in "LR"]
        return self.settled(self.p, self.A.sign, self.A.arm, self.A.fore, self.along)

    def settled(self, p, sign, arm=None, fore=None, along=None):
        at = self.paint.at
        out = np.zeros_like(p)
        S, E, W = self.to
        for (sg, dx, dz), to in zip(self.legs, self.arms):
            i = sign == sg
            q = p[i]
            y = q[:, 1]
            rows = [0, at["ankle"], at["knee"], at["crotch"], at["waist"]]
            x = sg * q[:, 0]
            low = y < at["crotch"]
            x = x + np.where(low, curve(rows, dx, y), 0) * smooth(0, .03 * self.k, x)
            z = q[:, 2] + np.where(low, curve(rows, dz, y), self.shift(y))
            body = np.stack([x, self.up(y), z], 1)
            if arm is not None:
                a = arm[i][:, None]
                limb_ = limb(q * [sg, 1, 1], S, E, W, to, fore[i], lambda t: 1 + 0 * t, along[i])
                body = body * (1 - a) + limb_ * a
            out[i] = body * [sg, 1, 1]
        return out
