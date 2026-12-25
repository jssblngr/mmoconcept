"""The plain body under the clothes (docs/clothing.md): bare skin and linen underwear, shown wherever a garment is off.

    python3 tools/makehuman.py <cache>                      # fetches and checks the CC0 anatomy, once
    python3 tools/looks/under.py <cache> human_m ...

Each starts from MakeHuman's CC0 shape (tools/bodies.py), bent and stretched onto the figure's own bones. Then it is drawn
out, row by row, to the outline of the creator's painted body (under_sheets.py), and the painting is laid on it from the
front and the back. Shorts and trousers are cloth of their own over it. Head and hands stay the figure's. Writes, into
game/art/painted: under/<body>.glb, _color.jpg, _relief.jpg, _look.png (green for skin, as the other looks), .json (where
the neck ends) and <body>_gear_parts.png, which garment each triangle of the clothed figure belongs to: 1 shirt, 2
trousers, 3 boots. A corner's second UV says which garments hide it (1 shirt, 2 trousers, 4 boots, in eighths) and what it
is (0 skin, 1 shorts, 2 trousers, in quarters).
"""
import json
import struct
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import cv2
import numpy as np
from scipy import ndimage
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent)]
import bodies  # noqa: E402
import makehuman as mh  # noqa: E402
from face_cut import WIDE, colours  # noqa: E402
from lib import A, doc, pm  # noqa: E402
from under_sheets import Figure  # noqa: E402

OUT = A / "under"
SIZE = 1024
# shape: which of the anatomies in tools/makehuman.py. like: whose painting, where they have none. skin: the bare skin of the
# figure's own picture (game/painted.gd BARE), so that one tint serves both. jaw: how far above the chin the face is cut
# off, and how much higher at the back. lift: how far the shoulders may be
# raised to keep the neck as long as painted, and more: how much further than the chins say. pinched: her face came with a
# neck too thin to go by. feet: barefoot always, on broad feet.
WHO = {
    "human_m": dict(more=.026, shape="human", skin=(.599, .403, .284)),
    "human_f": dict(more=.026, shape="elf", skin=(.567, .363, .243)),
    "elf_m": dict(more=.026, shape="human", skin=(.624, .421, .302)),
    "elf_f": dict(more=.026, shape="elf", skin=(.685, .484, .386)),
    "dwarf_m": dict(shape="dwarf_m", jaw=(-.050, .012), nape=1.5, skin=(.706, .459, .343)),
    "dwarf_f": dict(shape="dwarf_f", lift=.012, skin=(.643, .415, .298)),
    "halfling_m": dict(shape="halfling_m", skin=(.665, .429, .276), feet=True),
    "halfling_f": dict(shape="halfling_f", pinched=True, jaw=(.008, .012), skin=(.623, .385, .248), feet=True),
    "zo_m": dict(shape="dwarf_m", nape=1.3, skin=(.542, .351, .224)),
    "zo_f": dict(shape="dwarf_f", nape=2, skin=(.584, .364, .227)),
}
NAPE = .060                # How much higher at the back the face's own nape is taken off.
TILT = .42                 # How steeply the foot of the neck slopes from the nape to the throat.
LAP = .040                 # How far the neck goes on, inside the head.
TALL = 1.573               # Everything is worked out at the Human man's size: how high his head begins.
CHILD = {"Hips": "Chest", "Chest": "Head", "Thigh": "Shin", "Shin": "Boot", "Arm": "Elbow", "Elbow": "Hand"}


def size(body):
    """How much bigger the figure is drawn while it is worked on."""
    from face_bodies import BODIES
    return TALL / BODIES[body]["rest"]["Head"][1]


def neck_of(body):
    from face_bodies import BODIES
    return [v * size(body) for v in BODIES[body]["neck"]]


def chin_tip(body):
    """How far forward the chin is, as the middle one of the five faces has it."""
    from gear_mend import necks
    low, out = chin(body), []
    for _, q, _ in necks(body):
        q = q * size(body)
        k = (abs(q[:, 0] - neck_of(body)[0]) < .02) & (q[:, 1] > low + .005) & (q[:, 1] < low + .035)
        out.append(np.percentile(q[k, 2], 2))
    return np.median(out)


def chin(body):
    """How high the chin is, as the middle one of the five faces has it."""
    from gear_mend import necks
    x, z, wide = neck_of(body)
    out = []
    for _, q, _ in necks(body):
        along, turn, reach, _ = around(q * size(body), np.array([x, 0, z]), np.array([0, 1., 0]), np.array([0, 0, -1.]))
        out.append(np.percentile(along[(abs(turn) < 12) & (reach > wide * 1.5) & (along > TALL - .06)], 1))
    return np.median(out)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def rests(path):
    """Where every bone of a figure is at rest, in the game's space."""
    j, d, base = doc(path)
    skin = next(j["skins"][n["skin"]] for n in j["nodes"] if n.get("name") == "Outfit")
    a = j["accessors"][skin["inverseBindMatrices"]]
    v = j["bufferViews"][a["bufferView"]]
    m = np.frombuffer(bytes(d), "<f4", 16 * a["count"], base + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, 4, 4)
    return {j["nodes"][n]["name"]: np.linalg.inv(m[i].T.astype(float))[:3, 3] for i, n in enumerate(skin["joints"])}


def carried(p, w, names, old, new):
    """Every limb turned and stretched from its old joints to the new ones."""
    out = np.zeros_like(p)
    for i, n in enumerate(names):
        side = n[-1] if n[-1] in "LR" else ""
        stem = n[:-1] if side else n
        at, to = old[n], new[n]
        kid = CHILD.get(stem)
        girth = 1
        m = np.eye(3)
        if kid:
            k = kid + side if kid + side in new else kid
            a, b = old[k] - at, new[k] - to
            la, lb = np.linalg.norm(a), np.linalg.norm(b)
            u, v = a / la, b / lb
            x = np.cross(u, v)
            c = u @ v
            s = np.array([[0, -x[2], x[1]], [x[2], 0, -x[0]], [-x[1], x[0], 0]])
            m = (np.eye(3) + s + s @ s / (1 + c)) @ (girth * np.eye(3) + (lb / la - girth) * np.outer(u, u))
        out += w[:, i:i + 1] * ((p - at) @ m.T + to)
    return out


def ring(tris, n):
    e = np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]])
    m = coo_matrix((np.ones(2 * len(e)), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), (n, n)).tocsr()
    m.data[:] = 1
    return m, np.maximum(np.asarray(m.sum(1)).ravel(), 1)[:, None]


def normals(p, tris):
    m = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]])
    out = np.zeros_like(p)
    for k in range(3):
        np.add.at(out, tris[:, k], m)
    return out / np.maximum(np.linalg.norm(out, axis=1), 1e-12)[:, None]


def parts(body):
    """Which garment each triangle of the clothed figure goes with. What no dye touches (belts, laces, pouches, bare arms
    and chests) goes with the garment it touches. The hands belong to none."""
    uv, joints, weights, tris, bones, p = pm.load(A / (body + "_gear.glb"))
    dye = cv2.imread(str(A / (body + "_gear_dye.png")), -1)[..., [2, 1, 0]] / 255.
    own = colours(dye, uv[tris])
    c = p[tris].mean(1)
    of = lambda *names: sum((weights * (joints == bones.index(n))).sum(1) for n in bones if n.startswith(names))[tris].mean(1)
    # A scrap of a belt that moves with a hand is not a hand.
    hand_ = rests(A / (body + "_gear.glb"))["HandL"]
    stray = (abs(c[:, 0]) < abs(hand_[0]) * .62) | (c[:, 1] > hand_[1] + .22 * hand_[1])
    kind = np.where(own.max(1) > .5, own.argmax(1) + 1, 0)
    hand = of("Hand", "Index", "Middle", "Ring", "Little", "Thumb") > .55
    hand &= ~stray
    known = kind > 0
    # Across the seams of the picture by nearness; the waist is the shirt's.
    far, i = cKDTree(c[known]).query(c[~known], k=7)
    vote = kind[known][i]
    kind[~known] = [np.bincount(v, minlength=4).argmax() for v in vote]
    # Nothing up there is a boot.
    hips = rests(A / (body + "_gear.glb"))
    kind[(kind == 3) & (c[:, 1] > hips["ShinL"][1] * 1.35)] = 2
    kind[(kind == 2) & (c[:, 1] > hips["Hips"][1] * 1.12)] = 1
    kind[hand] = 0
    foot = None
    if WHO[body].get("feet"):
        kind[kind == 3] = 2
    return uv, tris, p * size(body), kind, hand, foot


class Rows:
    """The outline of a painted figure, by height on the body it is for, and where on the picture each place lies."""

    def __init__(self, name, body, new, own=True):
        self.fig = f = Figure(name)
        m = f.marks
        from face_bodies import BODIES
        self.metre = f.metre * BODIES[body]["rest"]["Head"][1] / BODIES[name]["rest"]["Head"][1] * size(body)
        # The neck as long as it is painted: the shoulders as far below the chin the figure has.
        over = np.clip(chin(body) - (m["sole"] - m["chin"]) * self.metre + WHO[body].get("more", 0), -.02, WHO[body].get("lift", .06))
        print("  shoulders moved up %.3f" % over)
        up = lambda y: (m["sole"] - np.asarray(y)) * self.metre + over * np.clip((m["waist"] - np.asarray(y)) / (m["waist"] - m["shoulder"]), 0, 1.0)
        self.up = up
        # Painted rows against heights on the body: knees, elbows and wrists go where the bones have them.
        self.tables = {
            "trunk": ([m["trap"], m["shoulder"], m["waist"], m["crotch"], m["sole"]],) * 2,
            "arm": ([m["trap"], m["shoulder"], m["elbow"], m["wrist"], m["wrist"] + 128], None),
            "leg": ([m["waist"], m["crotch"], m["knee"], m["ankle"], m["sole"]], None)}
        self.tables["trunk"] = (self.tables["trunk"][0], [up(y) for y in self.tables["trunk"][0]])
        self.tables["arm"] = (self.tables["arm"][0], [up(m["trap"]), up(m["shoulder"]), new["ElbowL"][1], new["HandL"][1], new["HandL"][1] - 128 * self.metre])
        # Shins and neck, for the view from the side.
        self.shin, self.neck, self.nudge = up(m["ankle"] - 60), up((m["chin"] * 2 + m["pit"]) / 3), 0
        # The neck as far behind the chin as it is painted.
        side = f.side
        row = (m["chin"] * 2 + m["pit"]) // 3
        behind = (side[m["chin"] - 26:m["chin"] - 6, 1].max() - side[row].mean()) * self.metre
        self.z = new["BootL"][2] + (new["ShinL"][2] - new["BootL"][2]) * .2, chin_tip(body) + behind
        print("  neck %.3f behind the chin, at %.3f where the face had it at %.3f" % (behind, self.z[1], neck_of(body)[1]))
        self.tables["leg"] = (self.tables["leg"][0], [up(m["waist"]), up(m["crotch"]), new["ShinL"][1], up(m["ankle"]), 0])

    def row(self, part, h):
        y, at = self.tables[part]
        return np.interp(h, at[::-1], y[::-1])

    def edges(self, view, part, y):
        v = self.fig.views[view][part]
        return np.interp(y, np.arange(len(v)), v[:, 0]), np.interp(y, np.arange(len(v)), v[:, 1])

    def wide(self, part, y):
        """Half as wide as the painting is there, and how far from the middle, as metres and the same on both sides."""
        out = []
        for view in ("front", "back"):
            mid = self.fig.views[view]["mid"]
            for k in ((part,) if part in ("all", "trunk") else (part + "0", part + "1")):
                a, b = self.edges(view, k, y)
                if part == "all":
                    # Hair that hangs down one side of the neck is not shoulder.
                    neck = y < self.fig.marks["shoulder"]
                    out.append((np.where(neck, np.minimum(mid - a, b - mid), (b - a + 1) / 2), 0 * a))
                    continue
                out.append(((b - a + 1) / 2, abs((a + b) / 2 - mid)))
        half, far = np.mean(out, 0)
        return half * self.metre, far * self.metre

    def depth(self, h):
        """How far back and how far forward the figure goes at a height, by the painting from the side. It stands with its
        shins and its neck where the bones and the face have them."""
        f, m = self.fig, self.fig.marks
        row = (m["chin"] * 2 + m["pit"]) / 3
        y = np.interp(h, [0, self.shin, self.up(m["knee"]), self.up(m["waist"]), self.neck, self.up(m["chin"] - 80)], [m["sole"], m["ankle"] - 60, m["knee"], m["waist"], row, m["chin"] - 80])
        # The throat as far as the jaw begins, and the nape as far as the hair.
        jaw = m["chin"] + max(34, .62 * (m["pit"] - m["chin"]))
        ahead, behind = np.maximum(y, jaw), np.maximum(y, m["chin"] - 45)
        at = lambda e, y_: np.interp(y_, np.arange(len(f.side)), f.side[:, e])
        mid = lambda y_: (at(0, y_) + at(1, y_)) / 2
        low, high = m["ankle"] - 60, (m["chin"] * 2 + m["pit"]) / 3
        k = np.clip((h - self.shin) / (self.neck - self.shin), 0, 1)
        stand = mid(low) * (1 - k) + (mid(high) + self.nudge) * k
        z = self.z[0] * (1 - k) + self.z[1] * k
        return z - (at(0, behind) - stand) * self.metre, z - (at(1, ahead) - stand) * self.metre, at(0, behind), at(1, ahead), y

    def spot(self, view, part, y, s, left):
        """The place on the picture of what lies s of the way out, along a row. left: the figure's own."""
        # Their left is at the right of the picture from the front.
        if part not in ("all", "trunk"):
            a0, b0 = self.edges(view, part + "0", y)
            a1, b1 = self.edges(view, part + "1", y)
            right = left if view == "front" else ~left
            a, b = np.where(right, a1, a0), np.where(right, b1, b0)
        else:
            a, b = self.edges(view, part, y)
        return (a + b) / 2 + (-s if view == "front" else s) * (b - a) / 2 * .90


def spans(p, some, step=.012):
    """How wide a set of places is at each height: the middle and half the width, across and deep."""
    hs = np.arange(-.02, 2.0, step)
    out = np.full((len(hs), 4), np.nan)
    q = p[some]
    for i, h in enumerate(hs):
        k = abs(q[:, 1] - h) < step * 1.3
        if k.sum() > 4:
            lo, hi = q[k].min(0), q[k].max(0)
            out[i] = (lo[0] + hi[0]) / 2, (hi[0] - lo[0]) / 2, (lo[2] + hi[2]) / 2, (hi[2] - lo[2]) / 2
    ok = np.isfinite(out[:, 0])
    out = np.stack([ndimage.gaussian_filter1d(np.interp(hs, hs[ok], out[ok, c]), 1) for c in range(4)], 1)
    return lambda h: [np.interp(h, hs, out[:, c]) for c in range(4)]


class Fit:
    """Draws the anatomy out to the painting. Works on the places p, which lie on their bones already."""

    def __init__(self, body, p, w, col, new, rows, broad=1, boots=-1):
        self.boots = boots
        self.body, self.p, self.new, self.rows, self.broad = body, p.copy(), new, rows, broad
        side = lambda *n: sum(w[:, col[a + s]] for a in n for s in "LR")
        self.arm = side("Arm", "Elbow", "Hand")
        self.leg = side("Thigh", "Shin", "Boot")
        self.left = p[:, 0] < 0
        # Where the legs part is the lowest place on the middle line.
        line = (abs(p[:, 0]) < .0035) & (w[:, col["Hips"]] > .2)
        self.fork = p[line, 1].min()
        pit = (self.arm > .35) & (self.arm < .65)
        self.pit = np.percentile(p[pit, 1], 4)
        self.lift()
        q = self.p
        self.all = spans(q, np.ones(len(q), bool))
        self.trunk = spans(q, self.arm < .45)
        self.arms = [spans(q, (self.arm > .5) & (self.left == s)) for s in (False, True)]
        self.legs = [spans(q, (self.leg > .5) & (self.left == s)) for s in (False, True)]
        print("  fork %.3f, armpit %.3f" % (self.fork, self.pit), "painted %.3f" % rows.up(rows.fig.marks["crotch"]), "%.3f" % rows.up(rows.fig.views["front"]["split"]))

    def lift(self):
        """Its shoulders as high as the painted ones, as far as the neck."""
        m, r = self.rows.fig.marks, self.rows
        prof = spans(self.p, np.ones(len(self.p), bool))
        hs = np.arange(self.pit, self.new["Head"][1] + .02, .004)
        mine = prof(hs)[1]
        ys = np.arange(m["trap"], r.fig.views["front"]["split"])
        his = r.wide("all", ys)[0]
        a, b = [self.pit], [r.up(r.fig.views["front"]["split"])]
        a[0] = b[0] = min(a[0], b[0])
        # Both measured against the width a hand below the shoulder joint.
        base = self.new["ArmL"][1] - .075
        top_i, top_j = int(np.argmin(abs(hs - base))), int(np.argmin(abs(r.up(ys) - base)))
        for part in (.9, .78, .65, .52, .42):
            i = np.nonzero(mine[top_i:] < part * mine[top_i])[0]
            j = np.nonzero(his[:top_j] > part * his[top_j])[0]
            if len(i) and len(j) and j[0] > 1:
                a.append(hs[top_i + i[0]]), b.append(r.up(ys[j[0]]))
        a.append(self.new["Head"][1] + .05), b.append(self.new["Head"][1] + .05)
        a, b = np.maximum.accumulate(a), np.maximum.accumulate(b)
        print("  shoulders", np.round(a, 3), "to", np.round(b, 3))
        h = self.p[:, 1]
        self.p[:, 1] = np.where((h > a[0]), np.interp(h, a, b), h)
        # And its legs part where the painted ones do.
        h = self.p[:, 1]
        crotch = r.up(m["crotch"]) - .025
        raised = np.interp(h, [-1, self.new["ShinL"][1], self.fork, self.new["Hips"][1] + .10, 3], [-1, self.new["ShinL"][1], crotch, self.new["Hips"][1] + .10, 3])
        self.p[:, 1] = h + (raised - h) * smooth(.115, .03, abs(self.p[:, 0])) * (self.arm < .2)
        self.fork = crotch

    def drawn(self, cloth=None):
        """All places drawn out to the painted outline, and where each is on the pictures. cloth: the outline of the shorts
        or the trousers instead of the skin's."""
        p, h, r, m = self.p, self.p[:, 1], self.rows, self.rows.fig.marks
        x, z, wide = neck_of(self.body)
        g = self.broad
        # Shoulders and chest, arms and all.
        y = r.row("trunk", h)
        c, half, zc, deep = self.all(h)
        to = r.wide("all", np.maximum(y, m["trap"]))[0] * g
        trap = r.up(m["trap"])
        level = max(self.new["Head"][1] - .035, trap + .02)
        up = smooth(trap - .02, level, h)
        to = to * 1.0
        # The neck stands where the face has it. The nape and the throat lean over to it from the shoulders.
        lean = smooth(r.up(m["shoulder"]) - .03, level, h)
        depth = deep * (to / half) ** .75 * (1 - up) + wide * 1.06 * up
        whole = np.stack([(p[:, 0] - c) / half * to + x * up, h, zc * (1 - lean) + z * lean + (p[:, 2] - zc) / deep * depth], 1)
        # Front and back as painted from the side.
        back, fore, *_ = r.depth(h)
        c_, h_, zt, dt = self.trunk(h)
        whole[:, 2] = (back + fore) / 2 + np.clip((p[:, 2] - zt) / dt, -1.15, 1.15) * (back - fore) / 2
        s_all = np.clip((p[:, 0] - c) / half, -1, 1)
        # The trunk below the armpits.
        c, half, zc, deep = self.trunk(h)
        s_trunk = np.clip((p[:, 0] - c) / half, -1, 1)
        to = r.wide("trunk", np.maximum(y, r.fig.views["front"]["split"]))[0] * g
        if cloth is None:
            to = to - .010 * smooth(m["waist"] - 6, m["waist"] + 20, y)
        split = r.up(r.fig.views["front"]["split"])
        thick_, far_ = r.wide("arm", np.full(len(h), r.fig.views["front"]["split"]))
        close = smooth(split - .005, split + .045, h)
        side = to
        to = to * (1 - close) + np.maximum(to, (far_ - thick_ + .012) * g) * close
        trunk = np.stack([s_trunk * to, h, (back + fore) / 2 + np.clip((p[:, 2] - zc) / deep, -1.1, 1.1) * (back - fore) / 2], 1)
        # The arms from the painted shoulder down to the hands the figure has.
        ya = r.row("arm", h)
        arm, s_arm = np.zeros_like(p), np.zeros(len(p))
        to, far = r.wide("arm", np.maximum(ya, r.fig.views["front"]["split"]))
        for left in (False, True):
            k = self.left == left
            c, half, zc, deep = [v[k] for v in self.arms[left](h)]
            sign = -1 if left else 1
            down = smooth(r.up(r.fig.views["front"]["split"]), self.new["HandL"][1] + .02, h[k])
            at = np.maximum(abs(c), side[k] + to[k] * g - .012)
            at = far[k] * g * (1 - down) + (at * (1 - down) + abs(c) * down) * down
            s_arm[k] = np.clip((p[k, 0] - c) / half, -1, 1)
            arm[k] = np.stack([sign * at + s_arm[k] * to[k] * g, h[k], zc + (p[k, 2] - zc) * to[k] * g / half], 1)
        # And the legs.
        yl = r.row("leg", h)
        leg, s_leg = np.zeros_like(p), np.zeros(len(p))
        under = np.maximum(yl, m["hem"] + 13)
        to = r.wide("leg", under)[0] * g
        if cloth is None:
            to = to * (1 + .10 * smooth(m["hem"] + 13, m["crotch"], yl))
            yl = under
        elif cloth == "shorts":
            to = r.wide("leg", np.clip(yl, m["crotch"] + 20, m["hem"] - 6))[0] * g
        else:
            cuff = smooth(m["ankle"] - 190, m["ankle"] - 32, yl)
            to = np.maximum(r.wide("leg", np.clip(yl, m["crotch"] + 20, m["hem"] - 6))[0] * g * (1 - smooth(m["hem"], m["knee"] + 32, yl)), to + .004 + .012 * smooth(self.boots - .01, self.boots + .09, h) + .004 * cuff)
        for left in (False, True):
            k = self.left == left
            c, half, zc, deep = [v[k] for v in self.legs[left](h)]
            t = to[k]
            if cloth is None or cloth == "trousers":
                # A foot is seen turned out in the painting, so it keeps its own form.
                foot = smooth(r.up(m["ankle"]) + .02, r.up(m["ankle"]) - .03, h[k])
                ank = self.legs[left](r.up(m["ankle"]) + .02)[1]
                grow = r.wide("leg", m["ankle"] - 20)[0] * g / ank
                t = t * (1 - foot) + half * (grow * (1.12 if WHO[self.body].get("feet") else 1.0)) * foot
            sign = -1 if left else 1
            at = np.maximum(abs(c), t + .002)
            if cloth == "trousers":
                # Two legs, and not a skirt.
                at = at + .016 * smooth(r.up(m["crotch"]), r.up(m["hem"]) - .04, h[k])
            s_leg[k] = np.clip((p[k, 0] - c) / half, -1, 1)
            deepness = zc + (p[k, 2] - zc) * t / half
            if cloth is None:
                painted = (back[k] + fore[k]) / 2 + np.clip((p[k, 2] - zc) / deep, -1.1, 1.1) * (back[k] - fore[k]) / 2
                deepness = painted * (1 - foot) + deepness * foot
            leg[k] = np.stack([sign * at + s_leg[k] * t, h[k], deepness], 1)
        a = smooth(.35, .65, self.arm)[:, None]
        below = smooth(self.pit + .015, self.pit - .05, h)[:, None]
        legs = (smooth(self.fork + .035, self.fork - .03, h))[:, None] * (1 - a)
        out = whole * (1 - below) + below * (a * arm + (1 - a) * trunk)
        out = out * (1 - legs) + leg * legs
        self.mix = below[:, 0], a[:, 0], legs[:, 0]
        self.s = s_all, s_trunk, s_arm, s_leg
        return out

    def spots(self, rows, cloth=None):
        """Where on the front and the back picture of rows each place is: x and y twice."""
        h, m = self.p[:, 1], rows.fig.marks
        below, a, legs = self.mix
        s_all, s_trunk, s_arm, s_leg = self.s
        out = []
        for view in ("front", "back"):
            split = rows.fig.views[view]["split"]
            y = np.maximum(rows.row("trunk", h), m["trap"] + 3)
            yt = np.clip(y, m["waist"] + 34 if cloth else 0, m["crotch"] - 12) if cloth else np.minimum(y, rows.fig.views[view]["band"] - 16)
            ya = np.clip(rows.row("arm", h), split, m["wrist"] - 3)
            yl = rows.row("leg", h)
            yl = np.clip(yl, m["crotch"] + 10, m["hem"] - 6) if cloth else np.maximum(yl, m["hem"] + 20)
            whole = np.stack([rows.spot(view, "all", y, s_all, self.left), y], 1)
            trunk = np.stack([rows.spot(view, "trunk", np.maximum(yt, split), s_trunk, self.left), yt], 1)
            arm = np.stack([rows.spot(view, "arm", ya, s_arm, self.left), ya], 1)
            leg = np.stack([rows.spot(view, "leg", yl, s_leg, self.left), yl], 1)
            at = whole * (1 - below)[:, None] + below[:, None] * (a[:, None] * arm + (1 - a)[:, None] * trunk)
            out.append(at * (1 - legs)[:, None] + leg * legs[:, None])
        return np.concatenate(out, 1)


def pack(tris, corner, uvs, p):
    """A place on one square picture for every piece of the anatomy's own layout, all to one scale."""
    corner = np.unique(corner, return_inverse=True)
    ids, corner = corner[0], corner[1].reshape(-1, 3)
    n = len(ids)
    e = np.concatenate([corner[:, [0, 1]], corner[:, [1, 2]]])
    _, piece = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (n, n)), directed=False)
    uv = uvs[ids].copy()
    of = piece[corner[:, 0]]
    real = np.linalg.norm(np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]]), axis=1)
    t = uv[corner]
    u, v = t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]
    flat = abs(u[:, 0] * v[:, 1] - u[:, 1] * v[:, 0])
    boxes = []
    for k in range(piece.max() + 1):
        i, f = piece == k, of == k
        uv[i] = (uv[i] - uv[i].min(0)) * np.sqrt(real[f].sum() / max(flat[f].sum(), 1e-12))
        w, h = uv[i].max(0)
        if w > h:
            uv[i] = np.c_[uv[i][:, 1], w - uv[i][:, 0]]
            w, h = h, w
        boxes.append((h, w, k))
    boxes.sort(reverse=True)

    def lay(scale):
        x = y = tall = 0
        at = {}
        for h, w, k in boxes:
            h, w = h * scale + .012, w * scale + .012
            if x + w > 1:
                x, y, tall = 0, y + tall, 0
            if x + w > 1 or y + h > 1:
                return None
            at[k] = x + .006, y + .006
            x, tall = x + w, max(tall, h)
        return at
    lo, hi = .01, 5.
    for _ in range(40):
        mid = (lo + hi) / 2
        lo, hi = (mid, hi) if lay(mid) else (lo, mid)
    at = lay(lo)
    uv = uv * lo + np.array([at[k] for k in piece])
    print("  %d pieces, %.1f mm a dot" % (len(boxes), 1000 / lo / SIZE))
    return uv[corner]


def banded(p, tris, corner, low, high, some):
    """The part of a surface between two heights, its edges drawn straight."""
    h = p[:, 1]
    inside = (h > low) & (h < high)
    keep = inside[tris].any(1) & some[tris].all(1)
    p = p.copy()
    p[:, 1] = np.clip(h, low, high)
    return p, tris[keep], corner[keep]


def make(cache, body):
    spec = WHO[body]
    cache = Path(cache)
    anatomy = bodies.Body(cache, spec["shape"])
    anatomy.pose()
    anatomy.to_game()
    w = anatomy.game_weights()
    names = bodies.BONES
    col = {n: i for i, n in enumerate(names)}
    turn = lambda v: np.stack([v[..., 0], v[..., 2], -v[..., 1]], -1)          # its space to the game's
    old = {n: turn(np.asarray(v)) for n, v in anatomy.joints.items()}
    new = {n: v * size(body) for n, v in rests(A / (body + "_gear.glb")).items()}
    p = carried(turn(anatomy.points), w, names, old, new)
    tris, corner = [], []
    for f in anatomy.groups["body"]:
        _, ids, uvs = anatomy.faces[f]
        for k in range(1, len(ids) - 1):
            tris.append((ids[0], ids[k], ids[k + 1]))
            corner.append((uvs[0], uvs[k], uvs[k + 1]))
    tris, corner = np.array(tris), np.array(corner)
    skull = w[:, col["Head"]] - sum(anatomy.weights[:, anatomy.names.index(n)] for n in ("neck02", "neck03"))
    keep = skull[tris].mean(1) < .4         # No jaw: the neck is drawn up to the head it has (throat).
    tris, corner = tris[keep], corner[keep]
    if np.einsum("ij,ij->i", np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]]), p[tris].mean(1) - [0, p[tris].mean((0, 1))[1], 0]).mean() < 0:
        tris, corner = tris[:, ::-1], corner[:, ::-1]
    used, tris = np.unique(tris, return_inverse=True)
    tris = tris.reshape(-1, 3)
    p, w = p[used], w[used]
    near, many = ring(tris, len(p))
    # Its neck goes to where the face's is, and as much of the shoulders with it as need to.
    x, z, wide = neck_of(body)
    top = new["Head"][1]
    hold = w[:, [col["Head"], col["Chest"]]].sum(1) > .6
    for _ in range(2):
        k = hold & (abs(p[:, 1] - top - .01) < .015) & (np.hypot(p[:, 0], p[:, 2] - new["Head"][2]) < .11)
        off_ = np.array([x, 0, z]) - (p[k].max(0) + p[k].min(0)) / 2 * [1, 0, 1]
        rise = smooth(top - .17, top - .01, p[:, 1]) * smooth(.24, .10, np.abs(p[:, 0]))
        p = p + off_ * rise[:, None]
    # Its soles stood on a boot's. Bare feet stand on the ground.
    foot = w[:, col["BootL"]] + w[:, col["BootR"]]
    low = p[foot > .5][:, 1].min()
    ankle = new["BootL"][1]
    p[:, 1] -= np.clip((ankle - p[:, 1]) / (ankle - low), 0, 1) * low
    # A plain chest: what is painted there is enough.
    trunk = 1 - np.clip(sum(w[:, col[a + s]] for a in ("Arm", "Elbow", "Hand") for s in "LR"), 0, 1)
    chest = smooth(new["Chest"][1] - .05, new["Chest"][1] + .05, p[:, 1]) * trunk * (p[:, 2] < 0)
    for _ in range(14):
        p = p + (.5 * chest)[:, None] * ((near @ p) / many - p)
    # Evened out by place and not from corner to corner, which are crowded in places.
    q = thick(p, tris, 6)
    q = q[q[:, 2] < .02]
    tree = cKDTree(q[:, :2] * [1, 1])
    front = np.nonzero(chest > .02)[0]
    for i, close in zip(front, tree.query_ball_point(p[front, :2], .055)):
        d = q[close]
        g = np.exp(-((d[:, :2] - p[i, :2]) ** 2).sum(1) / (2 * .022 ** 2)) * (abs(d[:, 2] - p[i, 2]) < .07)
        if g.sum() > 1:
            p[i, 2] += chest[i] * ((g * d[:, 2]).sum() / g.sum() - p[i, 2])

    rows = Rows(spec.get("like", body), body, new)
    m = rows.fig.marks
    guv, gt, gp, kind, hand, _foot = parts(body)
    gone = cv2.imread(str(A / "faces" / (body + "_gear_cut.png")), 0)
    ij = (guv[gt].mean(1) * WIDE).astype(int).clip(0, WIDE - 1)
    there = gone[ij[:, 1], ij[:, 0]] < 128
    shin = (kind == 3) & there & (gp[gt].mean(1)[:, 1] < new["ShinL"][1] + .12)
    boots = np.percentile(gp[gt[shin]][..., 1], 97) if shin.any() else -1
    hemmed(gp[gt].mean(1), kind, new)
    fit = Fit(body, p, w, col, new, rows, spec.get("broad", 1), boots)
    skin = fit.drawn()
    joints = smooth(.09, .02, abs(fit.p[:, 1] - fit.pit + .01)) * smooth(.0, .1, fit.arm) + smooth(.05, .0, abs(fit.p[:, 1] - fit.fork))
    for _ in range(12):
        skin = skin + (.5 * np.minimum(joints, 1))[:, None] * ((near @ skin) / many - skin)
    # Shoulders run into the neck without an edge.
    collar = smooth(.10, .03, abs(skin[:, 1] - rows.up(m["pit"]))) * (np.hypot(skin[:, 0], skin[:, 2]) < .17)
    for _ in range(8):
        skin = skin + (.5 * collar)[:, None] * ((near @ skin) / many - skin)
    others = [rows]
    spots = np.concatenate([fit.spots(o) for o in others], 1)
    q, t, c = cuffs(skin, tris, corner, w, col, new, gp, gt, kind, hand, None)
    q, t, c, tube = throat(body, q, t, c, new, rows)
    # What the linen always hides is left out.
    hidden = (fit.arm < .3) & (fit.p[:, 1] < rows.up(m["waist"]) - .012) & (fit.p[:, 1] > np.interp(m["hem"], *rows.tables["leg"]) + .012)
    show = ~hidden[t].all(1)
    q, neck_ = trued(q, t, tube[0], tube[1], rows)
    tube = (neck_,) + tube[1:]
    uvs = np.array(anatomy.uvs)
    pieces = [(q, t[show], c[show], spots, 0, w, uvs)]
    neck, quads, flat, foot_, rise, way = tube
    held = np.zeros((len(neck), w.shape[1]))
    held[:, col["Head"]] = 1
    held = w[foot_] * (1 - rise)[:, None] + held * rise[:, None]
    # Painted as the throat is just above the collarbones, all the way up.
    spot = []
    for o in others:
        for view in ("front", "back"):
            y = np.clip(o.row("trunk", neck[:, 1]), o.fig.marks["trap"] + 8, None)
            half = o.wide("all", y)[0] / o.metre
            mid = o.fig.views[view]["mid"]
            sign = np.sign(neck[:, 0] - neck_of(body)[0])
            out_ = abs(np.sin(np.radians(way))) * np.minimum(half, wide / o.metre) * .9
            spot += [mid + (-1 if view == "front" else 1) * sign * out_, y]
    # It starts in the colours of what it stands on.
    soon = smooth(0, .45, rise)[:, None]
    spot = list((np.stack(spot, 1) * soon + spots[foot_] * (1 - soon)).T)
    pieces.append((neck, quads, quads, np.stack(spot, 1), 0, held, flat))
    # Cloth over it.
    body_only = fit.arm < .3
    for layer, cloth in ((1, "shorts"), (2, "trousers")):
        over = fit.drawn(cloth)
        for _ in range(8):
            over = over + .5 * ((near @ over) / many - over) * body_only[:, None]
        n = normals(over, tris)
        over = over + n * (.007 if layer == 1 else .010)
        # Nowhere closer to the skin than cloth can be.
        n = normals(skin, tris)
        over = over + n * np.maximum((.012 if layer == 1 else .009) - np.einsum("ij,ij->i", over - skin, n), 0)[:, None]
        lo = rows.up(m["hem"]) if layer == 1 else new["ShinL"][1] * (.52 if spec.get("feet") else .28)
        if layer == 1:
            lo = np.interp(m["hem"], *rows.tables["leg"])
        high = rows.up(m["waist"]) + .004 * layer
        spot = np.tile(fit.spots(rows, cloth), (1, len(others)))
        # Trousers in two lengths: what shows above a boot, and what is in it.
        for a, b in ((lo, high),) if layer == 1 or boots < 0 else ((boots - .012, high), (lo, boots - .012)):
            pieces.append((*banded(over, tris, corner, a, b, body_only), spot, layer, w, uvs))
    # Which garments cover each triangle: near an edge two do, and it shows when either is off.
    cloth = (kind > 0) & there
    trees = [cKDTree(thick(gp, gt[cloth & (kind == g)], 10)) if (cloth & (kind == g)).any() else cKDTree([[0, 99, 0]]) for g in (1, 2, 3)]
    P, T, C, S, L, W, B, U = [], [], [], [], [], [], [], []
    first = 0
    at = 0
    for q, t, c, spot, layer, held, uvs in pieces:
        mid = q[t].mean(1)
        far = np.stack([x_.query(mid)[0] for x_ in trees], 1)
        bits = 1 << far.argmin(1)
        for g in range(3):
            bits |= np.where(far[:, g] < far.min(1) + .045, 1 << g, 0)
        if layer == 0 and spec.get("feet"):
            # Whoever goes barefoot has shins and feet to show below any trousers.
            bits = np.where(mid[:, 1] < new["ShinL"][1] * .56, bits | 4, bits)
        if layer == 2:
            # Trousers go down into the boots, and up under the tunic.
            bits = np.where(mid[:, 1] > boots - .012, bits & 1 | 2 * (far[:, 0] > .012), 4)
        U.append(uvs), C.append(c + first), L.append(np.full(len(t), layer)), B.append(bits)
        P.append(q), T.append(t + at), S.append(spot), W.append(held)
        first += len(uvs)
        at += len(q)
    p, tris, corner, spots, layer, w, bits = [np.concatenate(v) for v in (P, T, C, S, L, W, B)]
    uv = pack(tris, corner, np.concatenate(U), p)
    n = np.zeros_like(p)
    for k in range(3):
        n += normals(p, tris[layer == k]) if (layer == k).any() else 0
    n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
    # The tube of the neck is lit as one.
    x, z, wide = neck_of(body)
    out = np.stack([p[:, 0] - x, 0 * p[:, 1], p[:, 2] - z], 1)
    far = np.linalg.norm(out, axis=1)
    out = out / np.maximum(far, 1e-6)[:, None] + [0, .15, 0]
    base = neck[:49, 1].mean()
    tube = (smooth(base - .015, base + .02, p[:, 1]) * (far < wide * 1.8))[:, None]
    n = n * (1 - tube) + out / np.linalg.norm(out, axis=1)[:, None] * tube
    paint(body, spec, p, n, tris, uv, new, layer, spots, others, rows)
    k = size(body)
    flag = np.repeat(np.stack([bits / 8, layer / 4], 1), 3, 0)
    write(OUT / (body + ".glb"), p / k, tris, uv, n, w, names, {b: v / k for b, v in new.items()}, flag)
    marks = np.zeros((WIDE, WIDE), np.uint8)
    marks[ij[:, 1], ij[:, 0]] = kind * 60
    # A dot a little wide of its mark still counts.
    marks = np.where(marks > 0, marks, cv2.dilate(marks, np.ones((3, 3), np.uint8)))
    cv2.imwrite(str(A / (body + "_gear_parts.png")), marks, [cv2.IMWRITE_PNG_COMPRESSION, 9])
    print("%s: %d triangles" % (body, len(tris)))


def hemmed(c, kind, new):
    """The tunic's edge evened out: where it was cut from the trousers it hung over, it was left in tatters."""
    low = (kind == 1) & (c[:, 1] < new["ThighL"][1] - .02) & (abs(c[:, 0]) < abs(new["HandL"][0]) - .02)
    way = ((np.arctan2(c[:, 0], -c[:, 2]) / (2 * np.pi) + .5) * 24).astype(int) % 24
    ends = np.array([np.percentile(c[low & (way == k), 1], 6) if (low & (way == k)).sum() > 8 else np.nan for k in range(24)])
    hem = np.nanpercentile(ends, 95) + .004
    kind[low & (c[:, 1] < hem)] = 2
    print("  hem", np.round(np.nanpercentile(ends, [0, 25, 50, 75, 100]), 3))


def around(c, at, axis, side):
    """How far along an axis each place lies, which way round it in degrees, and how far out."""
    side = side - axis * (side @ axis)
    side /= np.linalg.norm(side)
    up = np.cross(axis, side)
    d = c - at
    along = d @ axis
    out = d - along[:, None] * axis
    return along, np.degrees(np.arctan2(out @ up, out @ side)), np.linalg.norm(out, axis=1), out


def ringed(turn, reach, many=24, top=True, part=92):
    """The outline of a cloud of places round an axis."""
    mids = np.arange(many) * 360 / many - 180
    out = np.full(many, np.nan)
    for i, a in enumerate(mids):
        k = abs((turn - a + 180) % 360 - 180) < 360 / many
        if k.sum() > 1:
            out[i] = np.percentile(reach[k], part) if top else np.median(reach[k])
    ok = np.isfinite(out)
    return np.interp(mids, mids[ok], out[ok], period=360)


def read(outline, turn):
    many = len(outline)
    return np.interp(turn, np.arange(many) * 360 / many - 180, outline, period=360)


def thick(p, tris, many=20):
    r = np.random.default_rng(0).dirichlet((1, 1, 1), many)
    return np.einsum("kc,tcu->tku", r, p[tris]).reshape(-1, 3)


def cuffs(p, tris, corner, w, col, new, gp, gt, kind, hand, foot):
    """Both arms cut off square just short of the hand and drawn to its outline. The scraps of the hand's own wrist, which
    a sleeve hid, go with the shirt. """
    ends = [("Elbow", "Hand", hand, 1)]
    for from_, to, held, garment in ends:
        for s in "LR":
            at, axis = new[to + s], new[to + s] - new[from_ + s]
            axis = axis / np.linalg.norm(axis)
            side = np.array([0, 0, 1.])
            mine = held & (np.sign(gp[gt].mean(1)[:, 0]) == np.sign(at[0]))
            along, turn, reach, _ = around(thick(gp, gt[mine]), at, axis, side)
            # The narrowest place of its own wrist.
            steps = np.arange(-.02, .05, .004) if garment == 1 else np.arange(-.14, -.02, .004)
            size_ = [ringed(turn[k], reach[k]).mean() if (k := abs(along - x) < .004).sum() > 40 else 9 for x in steps]
            cut = steps[int(np.argmin(size_))]
            print("  %s %.3f %.3f" % (to + s, cut, min(size_)))
            k = abs(along - cut - .007) < .009
            goal = ringed(turn[k], reach[k], part=92 if garment == 1 else 55)
            c, *_ = around(gp[gt].mean(1), at, axis, side)
            kind[mine & (c < cut + (0 if garment == 1 else .012))] = garment
            limb = w[:, col[to + s]] + w[:, col[from_ + s]] > .5
            along, turn, reach, out = around(p, at, axis, side)
            over = limb & (along > cut + .014)
            # The last corners that hold a piece this side of the cut come back to it.
            keep = ~over[tris].all(1)
            tris, corner = tris[keep], corner[keep]
            p = np.where(over[:, None], p - axis * (along - cut - .014)[:, None], p)
            along, turn, reach, out = around(p, at, axis, side)
            k = limb & (abs(along - cut - .008) < .014) & np.isin(np.arange(len(p)), tris)
            own = ringed(turn[k], reach[k], top=False)
            shift = (read(goal, turn) + .0012 - read(own, turn)) * smooth(-.06, .004, along - cut) * limb
            p = p + out / np.maximum(reach, 1e-6)[:, None] * shift[:, None]
    return p, tris, corner


def trued(p, tris, neck, quads, rows):
    """The slope from the neck to the shoulders drawn out to the painted outline once more, after all the smoothing."""
    m = rows.fig.marks
    low, high = float(rows.up(rows.fig.views["front"]["split"])), float(rows.up(m["chin"] + .55 * (m["pit"] - m["chin"])))
    hs = np.arange(low - .02, high + .06, .008)
    want = rows.wide("all", rows.row("trunk", hs))[0]
    for _ in range(4):
        cloud = np.concatenate([thick(p, tris, 10), thick(neck, quads, 10)])
        wide, mid = np.full(len(hs), np.nan), np.zeros(len(hs))
        for i, h in enumerate(hs):
            x = cloud[abs(cloud[:, 1] - h) < .006, 0]
            if len(x) > 5:
                wide[i], mid[i] = np.ptp(x) / 2, (x.max() + x.min()) / 2
        ok = np.isfinite(wide)
        grow = ndimage.gaussian_filter1d(np.clip(want / np.interp(hs, hs[ok], wide[ok]), .9, 1.25), 1.5)
        grow = 1 + (grow - 1) * smooth(low, low + .03, hs) * smooth(float(rows.up(m["pit"])) + .055, float(rows.up(m["pit"])) + .005, hs)
        out = []
        for q in (p, neck):
            q = q.copy()
            c = np.interp(q[:, 1], hs, mid)
            q[:, 0] = c + (q[:, 0] - c) * np.interp(q[:, 1], hs, grow, left=1, right=1)
            out.append(q)
        p, neck = out
    return p, neck


def throat(body, p, tris, corner, new, rows):
    """The body's own neck goes up under the jaw, in place of the one the face came with. The face is cut off along a
    slope just below the jaw (under.gd), and the neck is let out all round to meet each of the five there."""
    from gear_mend import necks
    x, z, wide = neck_of(body)
    at, up, side = np.array([x, 0, z]), np.array([0, 1., 0]), np.array([0, 0, -1.])
    heads = [around(q * size(body), at, up, side) for _, q, _ in necks(body)]
    front, slope = WHO[body].get("jaw", (.0, .012))
    level = chin(body) + front + slope
    line = lambda turn: level - slope * np.cos(np.radians(turn))
    print("  jaw %.3f, slope %.3f" % (level, slope))
    # The neck stands on a slant, high at the nape and low at the throat: all of it is worked out as if that were level.
    p = p.copy()
    p[:, 1] -= TILT * (p[:, 2] - z)
    flat_line = line
    line = lambda turn: flat_line(turn) + TILT * wide * np.cos(np.radians(turn))
    along, turn, reach, out = around(p, at, up, side)
    near_ = reach < max(wide * 3.4, .21)
    used = np.isin(np.arange(len(p)), tris)
    # The anatomy is good as far up as there is throat all round. From there a new tube goes on into the head.
    ends = [along[used & near_ & (reach < wide * 1.9) & (abs((turn - a + 180) % 360 - 180) < 12)].max(initial=-9) for a in np.arange(24) * 15. - 180]
    base = min(min(ends) - .012, level - .03)
    print("  neck from %.3f" % base)
    over = near_ & (along > base)
    keep = ~over[tris].all(1)
    tris, corner = tris[keep], corner[keep]
    p[:, 1] = np.where(over, base, p[:, 1])
    # Shoulders that stand higher than that, further out, come down to it.
    p[:, 1] = np.where(~near_ & (reach < .40) & (p[:, 1] > base - .006), base - .006 + .12 * (p[:, 1] - base + .006), p[:, 1])
    k = near_ & (abs(p[:, 1] - base) < .0005) & np.isin(np.arange(len(p)), tris)
    foot = ndimage.gaussian_filter1d(ringed(turn[k], reach[k], many=48, top=False), .7, mode="wrap")
    # Its cut edge comes to the foot of the tube.
    p[k] = at + base * up + out[k] / np.maximum(reach[k], 1e-6)[:, None] * read(foot, turn[k])[:, None]
    # How soon it is as narrow as a neck: a thick one runs far up from the shoulders.
    lean = WHO[body].get("nape", 3)
    rows_, round_ = 12, 48
    a = np.repeat(np.arange(round_ + 1)[None] * 360. / round_ - 180, rows_, 0)
    # Its first ring goes in under the shoulders' edge, so that no crack shows.
    t = np.repeat(np.r_[0, np.linspace(0, 1, rows_ - 1)][:, None], round_ + 1, 1)
    up_there = NAPE * smooth(.1, -.35, np.cos(np.radians(a)))
    high = base + t * (line(a) + up_there + LAP - base)
    rise = np.clip((high - base) / (line(a) - .006 - base), 0, 1)
    tube = read(foot, a.ravel()).reshape(a.shape) * (1 - rise) ** lean + wide * (1 - (1 - rise) ** lean)
    # Its form is the painted one, from the front and from the side, as far as the head lets it.
    real = high - TILT * np.cos(np.radians(a)) * tube
    yn = np.clip(rows.row("trunk", real), rows.fig.marks["chin"] + max(30, .62 * (rows.fig.marks["pit"] - rows.fig.marks["chin"])), None)
    half = rows.wide("all", yn.ravel())[0].reshape(a.shape)
    back_, fore_, *_ = rows.depth(np.minimum(real, flat_line(a) + up_there))
    r_ = np.radians(a)
    px, pz = half * np.sin(r_), (back_ + fore_) / 2 - z - (back_ - fore_) / 2 * np.cos(r_)
    painted = np.hypot(px, pz)
    k_ = smooth(0, .22, rise)
    tube = tube * (1 - k_) + painted * k_
    # Never outside the head it goes into: that is as wide as the narrowest of the five there, all round.
    skull = np.full(a.shape, 9.)
    # Well inside the jaw in front and at the sides, close under the hair at the back.
    tuck = .80 + .165 * smooth(95, 135, abs(a[0]))
    for i_ in range(rows_):
        for j_ in range(round_ + 1):
            h_, t_ = max(real[i_, j_], flat_line(a[i_, j_]) + .004), a[i_, j_]
            if real[i_, j_] < flat_line(t_) - .07:
                continue
            seen = []
            for al, tu, re, _ in heads:
                q_ = (al > h_ - .010) & (al < h_ + (.045 if WHO[body].get("pinched") else .010)) & (abs((tu - t_ + 180) % 360 - 180) < 9) & (re > wide * .5)
                if q_.sum() > 3:
                    seen.append(np.percentile(re[q_], 80))
            if seen:
                skull[i_, j_] = (np.median(seen) if WHO[body].get("pinched") else np.min(seen)) * tuck[j_] + max(h_ - real[i_, j_], 0) * .9
    skull = ndimage.minimum_filter(skull, (1, 3), mode="nearest")
    tube = np.minimum(tube, skull)
    tube = np.concatenate([tube[:2], ndimage.gaussian_filter(tube, (.8, 1.2), mode=("nearest", "wrap"))[2:]])
    # Inside the head it draws together, out of sight.
    tube = tube * (1 - .16 * smooth(0, LAP, high - line(a) - up_there))
    r_ = np.radians(a)
    neck = np.stack([x - np.sin(r_) * tube, high, z - np.cos(r_) * tube], -1).reshape(-1, 3)
    if abs(((around(neck, at, up, side)[1] - a.ravel() + 180) % 360) - 180).max() > 1:
        neck[:, 0] = 2 * x - neck[:, 0]
    i = (np.arange(rows_ - 1)[:, None] * (round_ + 1) + np.arange(round_)[None]).ravel()
    quads = np.concatenate([np.stack([i, i + 1, i + round_ + 2], 1), np.stack([i, i + round_ + 2, i + round_ + 1], 1)])
    flat = np.stack([a.ravel() / 360 * 2 * np.pi * wide, high.ravel()], 1)
    foot_ = cKDTree(p[k]).query(neck[:round_ + 1])[1]
    # Both sides of the join are evened out together, as one surface: how far out it is by height and direction.
    cloud = np.concatenate([thick(p, tris, 8), thick(neck, quads, 8)])
    along, turn, reach, _ = around(cloud, at, up, side)
    hs, ws = base + np.arange(-14, 13) * .008, np.arange(48) * 7.5 - 180
    grid = np.full((len(hs), 48), np.nan)
    i = np.round((along - hs[0]) / .008).astype(int)
    j = np.round((turn + 180) / 7.5).astype(int) % 48
    ok = (i >= 0) & (i < len(hs)) & (reach < max(wide * 3.4, .21))
    for a_ in range(len(hs)):
        for b_ in range(48):
            q = ok & (i == a_) & (j == b_)
            if q.any():
                grid[a_, b_] = np.median(reach[q])
    hole = np.isnan(grid)
    grid = grid[tuple(ndimage.distance_transform_edt(hole, return_distances=False, return_indices=True))]
    even = ndimage.gaussian_filter(grid, (2.6, 1.2), mode=("nearest", "wrap"))

    def evened(q):
        along, turn, reach, out = around(q, at, up, side)
        want = ndimage.map_coordinates(even, [(along - hs[0]) / .008, ((turn + 180) / 7.5) % 48], order=1, mode="grid-wrap")
        w_ = smooth(.085, .045, abs(along - base)) * smooth(max(wide * 3.2, .20), max(wide * 2.2, .15), reach)
        return q + out / np.maximum(reach, 1e-6)[:, None] * ((want - reach) * w_)[:, None]
    p, neck = evened(p), evened(neck)
    # What of the shoulders was cut level there is let down again.
    near, many = ring(tris, len(p))
    soft = smooth(.075, .03, abs(p[:, 1] - base)) * ~k * (np.hypot(p[:, 0] - x, p[:, 2] - z) < .33)
    for _ in range(18):
        p = p + (.5 * soft)[:, None] * ((near @ p) / many - p)
    # No corners on the shoulders.
    r_ = np.hypot(p[:, 0] - x, p[:, 2] - z)
    soft = smooth(base - .11, base - .05, p[:, 1]) * smooth(wide * 1.7, wide * 2.4, r_) * ~k
    for _ in range(26):
        p = p + (.5 * soft)[:, None] * ((near @ p) / many - p)
    neck[:round_ + 1] = neck[round_ + 1:2 * round_ + 2]
    # And meet exactly.
    ring_ = np.nonzero(k)[0]
    _, a_, r_, _ = around(neck[:round_ + 1], at, up, side)
    _, b_, far, out = around(p[ring_], at, up, side)
    o = np.argsort(a_)
    p[ring_] += out / np.maximum(far, 1e-6)[:, None] * (np.interp(b_, a_[o], r_[o], period=360) - far)[:, None]
    tube = neck, quads, flat, np.nonzero(k)[0][np.tile(foot_, rows_)], rise.ravel(), a.ravel()
    own = np.full(24, wide)
    # How far out it is where the face ends, for under.gd to tuck what is left of the face's own neck in.
    along, turn, reach, _ = around(thick(neck, quads, 8), at, up, side)
    k = abs(along - line(turn)) < .012
    first = neck[:round_ + 1] - [x, 0, z]
    neck[:round_ + 1] = first * [.94, 1, .94] + [x, -.016, z]
    p[:, 1] += TILT * (p[:, 2] - z)
    neck[:, 1] += TILT * (neck[:, 2] - z)
    ring_ = np.round(ringed(turn[k], reach[k], top=False) / size(body), 4).tolist()
    OUT.mkdir(exist_ok=True)
    k = size(body)
    (OUT / (body + ".json")).write_text(json.dumps({"x": round(x / k, 4), "z": round(z / k, 4), "wide": round(wide / k, 4), "level": round(level / k, 4), "slope": round(slope / k, 4), "size": round(1 / k, 4), "nape": round(NAPE / k, 4), "reach": ring_}, separators=(",", ":")) + "\n")
    return p, tris, corner, tube


def shade(body, at):
    """The faces were painted with their light on: the neck takes the same up to where it meets them."""
    from face_glb import surfaces
    d = json.loads((OUT / (body + ".json")).read_text())
    d.update({k: d[k] * size(body) for k in ("x", "z", "wide", "level", "slope")})
    known = json.loads((A / "faces" / (body + ".json")).read_text())
    c, up, side = np.array([d["x"], 0, d["z"]]), np.array([0, 1., 0]), np.array([0, 0, -1.])
    line = lambda turn: d["level"] - d["slope"] * np.cos(np.radians(turn))
    all_ = []
    for f in range(1, 6):
        p, t, *rest = surfaces(A / "faces" / ("%s_%d.glb" % (body, f)))[0]
        uv = next(x for x in rest if getattr(x, "ndim", 0) == 2 and x.shape[1] == 2)
        im = cv2.imread(str(A / "faces" / ("%s_%d_color.jpg" % (body, f))))[..., ::-1]
        q, u = thick(p * size(body), t), np.einsum("kc,tcu->tku", np.random.default_rng(0).dirichlet((1, 1, 1), 20), uv[t]).reshape(-1, 2)
        along, turn, reach, _ = around(q, c, up, side)
        k = (abs(along - line(turn)) < .012) & (reach < d["wide"] * 1.6)
        v = im[(u[k, 1] * im.shape[0]).astype(int) % im.shape[0], (u[k, 0] * im.shape[1]).astype(int) % im.shape[1]]
        all_.append([ringed(turn[k], v[:, i], top=False) / (known[str(f)]["skin"][i] * 255) for i in range(3)])
    ratio = ndimage.gaussian_filter1d(np.mean(all_, 0), 1.5, axis=1, mode="wrap")
    # Not the whole of the shadow painted under some chins.
    ratio = np.maximum(ratio, .5 * ratio + .43)
    along, turn, reach, _ = around(at.reshape(-1, 3), c, up, side)
    k = smooth(-.10, -.005, along - line(turn)) * smooth(d["wide"] * 2.6, d["wide"] * 1.5, reach)
    return np.stack([1 + (read(r, turn) - 1) * k for r in ratio], -1).reshape(at.shape)


def paint(body, spec, p, n, tris, uv, rest, layer, spots, others, rows):
    """The painting laid on from the front and the back, in the figure's own skin."""
    t = len(tris)
    pm.SIZE = SIZE
    flat = uv.reshape(-1, 2) * [1, -1] + [0, 1]
    lay = np.repeat(layer, 3)
    values = np.column_stack([p[tris].reshape(-1, 3), n[tris].reshape(-1, 3), lay, spots[tris].reshape(3 * t, -1), np.ones(3 * t)])
    m = pm.spread(flat, np.arange(3 * t).reshape(-1, 3), values)
    on = m[..., -1] > 0
    near = ndimage.distance_transform_edt(~on, return_distances=False, return_indices=True)
    m = m[near[0], near[1]].astype(np.float32)
    at, way, lay = m[..., :3], m[..., 3:6], np.round(m[..., 6])
    tone = np.array(spec["skin"]) * 255
    f, k = rows.fig, rows.fig.marks
    picture = cv2.GaussianBlur(f.picture.astype(np.float32), (0, 0), 1.0)
    front = smooth(-.30, .30, -way[..., 2] + .5 * np.maximum(way[..., 1], 0))[..., None]
    skin = []
    for v, view in enumerate(("front", "back")):
        # What counts as skin: the paint above the waistband says how light and how warm.
        mid = int(f.views[view]["mid"])
        patch = f.picture[k["pit"] + 60:f.views[view]["band"] - 20, mid - 90:mid + 90].reshape(-1, 3)
        patch = patch[pale(patch) < .05]
        raw = cv2.remap(picture, m[..., 7 + 2 * v], m[..., 8 + 2 * v], cv2.INTER_CUBIC)
        # Only the women have linen on the skin, in a band below the collarbones.
        band = smooth(k["pit"] + 45, k["pit"] + 65, m[..., 8 + 2 * v]) * body.endswith("_f")
        linen = (pale(raw) * (lay == 0) * band)[..., None]
        skin.append((raw * tone / np.median(patch, 0), raw, linen))
    bare = skin[0][0] * front + skin[1][0] * (1 - front)
    raw = skin[0][1] * front + skin[1][1] * (1 - front)
    linen = skin[0][2] * front + skin[1][2] * (1 - front)
    # The neck and the outside of the legs from the side, where the others only graze them.
    back_, fore_, left_, right_, y = rows.depth(at[..., 1])
    x = left_ + (back_ - at[..., 2]) / np.maximum(back_ - fore_, .01) * (right_ - left_)
    x = np.clip(x, left_ + 7, right_ - 7)
    outer = smooth(.45, .85, way[..., 0] * np.sign(at[..., 0])) * (lay == 0)
    there = smooth(k["hem"] + 25, k["hem"] + 60, y) * smooth(k["ankle"] - 10, k["ankle"] - 60, y) + smooth(k["pit"] - 5, k["pit"] - 40, y)
    aside = cv2.remap(picture, x.astype(np.float32), y.astype(np.float32), cv2.INTER_CUBIC)
    tint = tone / np.median(f.picture[k["knee"] + 60:k["ankle"] - 120][:, int(f.side[k["knee"] + 100].mean()) - 25:int(f.side[k["knee"] + 100].mean()) + 25].reshape(-1, 3), 0)
    share = (outer * there)[..., None]
    bare = bare * (1 - share) + aside * tint * share
    raw = raw * (1 - share) + aside * share
    linen = linen * (1 - share)
    linen = np.where((lay == 1)[..., None], 1, linen)
    bare = bare * (1 - linen) + raw * linen
    bare = np.where((lay == 0)[..., None], bare * (1 + (shade(body, at) - 1) * (1 - linen)), bare)
    # Down to the hands in their colour.
    guv, gt, _gp, _kind, held, _ = parts(body)
    im = cv2.imread(str(A / (body + "_gear_color.jpg")))[..., ::-1]
    u = guv[gt[held]].mean(1)
    palm = np.median(im[(u[:, 1] * im.shape[0]).astype(int) % im.shape[0], (u[:, 0] * im.shape[1]).astype(int) % im.shape[1]], 0)
    for s in "LR":
        axis = rest["Hand" + s] - rest["Elbow" + s]
        d = at - rest["Elbow" + s]
        far = d @ axis / (axis @ axis)
        off = np.linalg.norm(d - far[..., None] * axis, axis=-1)
        down = (smooth(.55, 1, far) * smooth(.16, .10, off) * (lay == 0))[..., None]
        here = (down[..., 0] > .5) & on[near[0], near[1]]
        mine = np.median(bare[here], 0) if here.any() else palm
        bare = bare * (1 + down * (palm / mine - 1))
    # Trousers are kept in grey, half as light as they are, and dyed in the game.
    r = np.random.default_rng(3)
    noise = lambda s: (lambda a: a / a.std())(ndimage.gaussian_filter(r.normal(0, 1, (SIZE, SIZE)), s, mode="wrap"))
    grey = raw.mean(-1)
    turn = np.arctan2(at[..., 0], -at[..., 2])
    knee = np.exp(-((at[..., 1] - rest["ShinL"][1]) / .07) ** 2)
    fold = np.sin(at[..., 1] * 95 + 2.2 * np.sin(turn * 2.5) + noise(26)) * (.25 + knee)
    wool = 122 * (1 + .07 * fold + .035 * noise(1) + .04 * noise(12) + .10 * (grey / max(np.median(grey[lay == 1]), 1) - 1))
    waist = rows.up(rows.fig.marks["waist"])
    wool = wool * (1 - .22 * np.exp(-((at[..., 1] - waist + .030) / .003) ** 2))
    out = np.where((lay == 2)[..., None], wool[..., None], bare)
    OUT.mkdir(exist_ok=True)
    cv2.imwrite(str(OUT / (body + "_color.jpg")), out.clip(0, 255)[..., ::-1].astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 92])
    seen = np.zeros((SIZE, SIZE, 3), np.uint8)
    seen[..., 1] = (255 * (1 - linen[..., 0]) * (lay == 0)).clip(0, 255).astype(np.uint8)
    cv2.imwrite(str(OUT / (body + "_look.png")), seen, [cv2.IMWRITE_PNG_COMPRESSION, 9])
    # What is painted lighter stands out a little.
    high = ndimage.gaussian_filter(out.mean(-1), 1.8) - ndimage.gaussian_filter(out.mean(-1), 14)
    high = high * np.where(lay == 0, .010, .03)
    gx, gy = cv2.Sobel(high, cv2.CV_64F, 1, 0) / 2, cv2.Sobel(high, cv2.CV_64F, 0, 1) / 2
    v = np.stack([-gx, gy, np.ones_like(gx)], -1)
    v /= np.linalg.norm(v, axis=-1, keepdims=True)
    cv2.imwrite(str(OUT / (body + "_relief.jpg")), ((v * .5 + .5) * 255)[..., ::-1].astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 88])


def pale(raw):
    """Linen, by its colour: grey where skin is warm."""
    top, low = raw.max(-1), raw.min(-1)
    return smooth(.34, .24, (top - low) / np.maximum(top, 1)) * smooth(110, 140, top)


def write(path, p, tris, uv, n, w, names, rest, flag):
    """One skinned piece, its bones named as the figure's are."""
    corner = np.c_[tris.reshape(-1, 1), np.round(uv.reshape(-1, 2), 5), np.round(flag, 3)]
    _, first, index = np.unique(corner, axis=0, return_index=True, return_inverse=True)
    index = index.reshape(-1)
    v = tris.reshape(-1)[first]
    order = np.argsort(-w, 1)[:, :4]
    held = np.take_along_axis(w, order, 1)
    held /= held.sum(1, keepdims=True)
    data = [("POSITION", p[v].astype("<f4"), "VEC3", 5126), ("NORMAL", n[v].astype("<f4"), "VEC3", 5126),
            ("TEXCOORD_0", (uv.reshape(-1, 2)[first] * [1, -1] + [0, 1]).astype("<f4"), "VEC2", 5126),
            ("TEXCOORD_1", flag[first].astype("<f4"), "VEC2", 5126),
            ("JOINTS_0", order[v].astype(np.uint8), "VEC4", 5121), ("WEIGHTS_0", held[v].astype("<f4"), "VEC4", 5126)]
    blob, views, acc, at = b"", [], [], {}

    def put(a, kind, comp, target=None):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(a.tobytes()), **({"target": target} if target else {})})
        blob += a.tobytes()
        acc.append({"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": kind,
                    **({"min": a.min(0).tolist(), "max": a.max(0).tolist()} if kind == "VEC3" else {})})
        return len(acc) - 1
    for name, a, kind, comp in data:
        at[name] = put(a, kind, comp, 34962)
    faces = put(index.astype("<u2" if len(v) < 65536 else "<u4"), "SCALAR", 5123 if len(v) < 65536 else 5125, 34963)
    bind = np.tile(np.eye(4), (len(names), 1, 1))
    for i, b in enumerate(names):
        bind[i, 3, :3] = -rest[b]
    inverse = put(bind.reshape(-1, 16).astype("<f4"), "MAT4", 5126)
    k = len(names)
    d = {"asset": {"version": "2.0", "generator": "tools/looks/under.py"}, "scene": 0, "scenes": [{"nodes": [k + 1]}],
         "nodes": [{"name": b, "translation": rest[b].tolist()} for b in names] + [{"name": "Under", "mesh": 0, "skin": 0}, {"name": "UnderRig", "children": list(range(k + 1))}],
         "meshes": [{"name": "Under", "primitives": [{"attributes": at, "indices": faces, "material": 0}]}],
         "materials": [{"name": "Skin", "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": .85}}],
         "skins": [{"joints": list(range(k)), "inverseBindMatrices": inverse}], "bufferViews": views, "accessors": acc, "buffers": [{"byteLength": len(blob)}]}
    text = json.dumps(d, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text
                     + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


if __name__ == "__main__":
    cache, *who = sys.argv[1:]
    with ProcessPoolExecutor(4) as pool:
        list(pool.map(make, [cache] * len(who or WHO), who or WHO))
