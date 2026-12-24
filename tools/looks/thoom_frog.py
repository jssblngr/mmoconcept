"""Rough heads for the Frosk, the frog people the Thoom become: shape and one flat colour, to choose a kind of head from.

    python3 thoom_frog.py clay [names]          look at them here, in seconds
    python3 thoom_frog.py game [names]          put them on their bodies as faces 6 and up, for a picture (never for the game)
    GODOT=<4.7.2> python3 thoom_frog.py board   the picture to choose from

A head here is one solid: a flat pillow of a skull split by its mouth, eyes in sleeves of skin on top of it, an eardrum, and a neck
that ends in the figure's own collar. In centimetres, x across, y up, z ahead; the middle of the head is at the height of
the mouth, between the hinges of the jaw. Drawn from what frogs have in common, from no photograph and nobody's design."""
import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from thoom_shape import soft, step, unit

ROOT = Path(__file__).resolve().parents[2]
FACES = ROOT / "game/art/painted/faces"

# wide: half the width at the jaw's hinges. long, back: how far it reaches ahead and behind. high, tip: how high the skull stands over
# the mouth, behind and at the lip. deep, chin: the same for the jaw. blunt: how square the snout is seen from above.
BASE = dict(wide=11.5, long=12.0, back=8.5, high=6.2, tip=3.6, deep=4.4, chin=2.6, blunt=2.3, round=2.2, lips=2.0, middle=-1.5,
            mouth=dict(corner=-2.5, arch=1.2, sag=.5, part=.0), smile=.0,
            eye=dict(at=(6.6, 5.4, 1.6), r=3.3, lid=.62, out=48, up=14, gaze=(28, 2), wide=66, high=16, low=8, tilt=0, melt=2.6),
            iris=(.80, .56, .13), pupil="level",
            drum=dict(at=(1.9, -4.2), r=1.9), nose=dict(at=(1.5, 10.6), r=.34),
            grow=[], bars=[], neck=(0, -3.0, -3.5, 5.2), colour=(.42, .47, .20))


def merged(own):
    d = {**BASE, **own}
    for k in ("mouth", "eye", "drum", "nose"):
        d[k] = {**BASE[k], **own.get(k, {})}
    return d


class Frog:
    def __init__(self, name):
        who = PEOPLE[name]
        self.d, self.name = merged(who["form"]), name
        self.body, self.at, self.size = who["body"], np.array(who["at"]), who.get("size", 1.0)
        self.edge, self.hole = None, None
        e = self.d["eye"]
        self.eye, self.r = np.array(e["at"], float), e["r"]
        way = lambda a, b: np.array([np.sin(np.radians(a)) * np.cos(np.radians(b)), np.sin(np.radians(b)), np.cos(np.radians(a)) * np.cos(np.radians(b))])
        self.axis = way(e["out"], e["up"])
        self.gazes = {k: way(*who.get("gazes", {}).get(k, e["gaze"])) for k in (1, -1)}      # each eye may look its own way
        self.up = unit(np.array([0, 1, 0]) - self.axis * self.axis[1])
        self.ahead = np.cross(self.up, self.axis) * -1
        if self.ahead[2] < 0:
            self.ahead = -self.ahead
        # Nostrils and eardrums are given by where they are seen from; how deep the skin lies there is found.
        self.bare = True
        no, dr = self.d["nose"], self.d["drum"]
        no["at"] = self.skin(np.array([no["at"][0], 12.0, no["at"][1]]), np.array([0, -1.0, 0]))
        dr["at"] = self.skin(np.array([24.0, *dr["at"]]), np.array([-1.0, 0, 0]))
        dr["way"] = unit(self.slope(dr["at"][None])[0])
        self.bare = False

    # ---- places ------------------------------------------------------------------------------------------------
    def game(self, p):
        return p * np.array([-1, 1, -1]) * .01 * self.size + self.at

    def line(self, x, z):
        """How high the mouth is: level in front, up at its corners, and a little lower or higher in the middle."""
        d, m = self.d, self.d["mouth"]
        back = np.clip((d["long"] - z) / (d["long"] - m["corner"]), 0, 1.3)
        return m["arch"] * np.minimum(back, 1.05) ** 2.6 - m["sag"] * np.exp(-((back - .55) / .28) ** 2) + d["smile"] * step(back, .7, 1.0) * (1 - step(back, 1.03, 1.2)) * np.tanh(x / 4)

    def collar(self):
        if self.edge is None:
            import thoom_build as B
            from scipy.ndimage import gaussian_filter1d
            body = B.person(self.body + "_1")[1]
            at_, edge = B.linen(self.body)
            # An open hood stands well off from a neck: the neck goes down inside it, it doesn't fill it.
            foot = np.array(body["foot"]).T
            edge = np.c_[np.minimum(edge[:, 0], np.interp(np.abs(at_), foot[0], foot[1]) + .004), np.minimum(edge[:, 1], np.interp(np.abs(at_), foot[0], foot[2]) + .014)]
            self.edge = at_, gaussian_filter1d(edge, 2.0, axis=0, mode="wrap")
            self.hole = body["neck"][:2]
        return self.edge

    def cloth(self, p):
        """Where the collar's edge is all round: how high, how far out, for places on the figure."""
        at_, edge = self.collar()
        turn = np.degrees(np.arctan2(p[:, 0] - self.hole[0], p[:, 2] - self.hole[1]))
        return [np.interp(turn, np.r_[at_, 180], np.r_[edge[:, k], edge[0, k]]) for k in (0, 1)]

    # ---- the solid ---------------------------------------------------------------------------------------------
    def inside(self, p):
        d = self.d
        q = np.c_[np.abs(p[:, 0]), p[:, 1:]]
        x, y, z = q.T
        s = z - d["middle"]
        along = np.where(s > 0, s / (d["long"] - d["middle"]), -s / (d["back"] + d["middle"]))
        n = 2.3 + (d["blunt"] - 2.3) * step(s, -4, 4)
        flat = ((x / d["wide"]) ** n + along ** n + 1e-9) ** (1 / n)            # 1 on its outline from above
        t = np.clip(np.where(s > 0, along, 0), 0, 1)
        lip = self.line(p[:, 0], z)
        up = d["high"] + (d["tip"] - d["high"]) * t ** 1.5
        down = d["deep"] + (d["chin"] - d["deep"]) * t ** 1.4
        v = y - lip
        tall = np.where(v > 0, up, down)
        k = np.where(v > 0, d["round"], 2.1)
        lips = 1.35 + (d["lips"] - 1.35) * step(s, -5, 3)                    # lips are blunt, the back of a skull is round
        f = ((flat ** (k * lips) + (np.abs(v) / tall) ** k + 1e-9) ** (1 / k) - 1) * np.minimum(tall, 7) * .95 / lips ** .5
        # The neck: a stem from the skull, then the figure's own collar.
        nx, ny, nz, nr = d["neck"]
        g = self.game(p)
        ey, er = self.cloth(g)
        a = np.array([0, ny, nz], float)
        low = (np.array([self.hole[0], ey.mean(), self.hole[1]]) - self.at) / (np.array([-1, 1, -1]) * .01 * self.size)
        low[0] = 0
        w = low - a
        h = np.clip(((q - a) @ w) / (w @ w), 0, 1.6)
        stem = np.linalg.norm(q - a - h[:, None] * w, axis=1) - (nr + .4 * h ** 2)
        f = soft(f, stem, d.get("nape", 4.0))
        r = np.hypot(g[:, 0] - self.hole[0], g[:, 2] - self.hole[1])
        high = (g[:, 1] - ey) / d.get("spread", .045)
        skirt = np.maximum((r - (er - .002) * (1 - .30 * step(high, 0, 1.3))) / (.01 * self.size), (high - .55) * 4)
        f = soft(f, skirt, 2.6)
        # The eyes in their sleeves.
        e = d["eye"]
        c = q - self.eye
        far = np.linalg.norm(c, axis=1)
        a = np.degrees(np.arccos(np.clip(c @ self.axis / np.maximum(far, 1e-9), -1, 1)))
        phi = np.arctan2(c @ self.up, c @ self.ahead)
        f = soft(f, far - (self.r + e["lid"]), e["melt"])
        for (px, py, pz), size, much in d["grow"]:
            f = f - much * np.exp(-(((q - [px, py, pz]) / np.array(size, float)) ** 2).sum(1))
        for pts, wide, melt in d["bars"]:                       # ridges, folds and horns: thick lines through places
            pts, wide = np.array(pts, float), np.array(wide, float)
            b = np.full(len(q), 1e3)
            for i in range(len(pts) - 1):
                w = pts[i + 1] - pts[i]
                h = np.clip(((q - pts[i]) @ w) / (w @ w), 0, 1)
                b = np.minimum(b, np.linalg.norm(q - pts[i] - h[:, None] * w, axis=1) - (wide[i] + (wide[i + 1] - wide[i]) * h))
            f = soft(f, b, melt)
        top = np.where(np.sin(phi) > 0, e["wide"] - e["high"] - e["tilt"] * np.cos(phi), e["wide"] - e["low"])
        lim = (e["wide"] ** -5. + (top / np.maximum(np.abs(np.sin(phi)), 1e-3)) ** -5.) ** (-.2)
        f = np.maximum(f, (self.r + .05) - far)                                             # room for the ball
        window = np.maximum(far - (self.r + e["lid"] + .35), np.radians(a - lim) * self.r)    # and for it to look out
        f = -soft(-f, window, .45)
        # The mouth is a deep crease, the nostrils two small pits, the eardrum a drum.
        m = d["mouth"]
        shut = step(z, m["corner"] - .4, m["corner"] + 1.4)
        f = f + shut * (.75 + m["part"]) * np.exp(-(v / (.20 + .5 * m["part"])) ** 2)
        f = f - shut * .16 * np.exp(-((v - .75) / .5) ** 2)                                   # the lip above it
        if self.bare:
            return f
        no = np.linalg.norm(q - d["nose"]["at"], axis=1)
        f = f - .10 * np.exp(-((no - 2.2 * d["nose"]["r"]) / .4) ** 2) + 1.1 * np.exp(-(no / (1.5 * d["nose"]["r"])) ** 2)
        if d["drum"]["r"]:
            o = np.array(d["drum"]["at"], float)
            n = d["drum"]["way"]
            c = q - o
            deep = c @ n
            r = np.linalg.norm(c - deep[:, None] * n, axis=1)
            near = np.exp(-(deep / 2.5) ** 2)
            f = f - near * (.30 * np.exp(-((r - d["drum"]["r"]) / .30) ** 2) - .16 * step(-r, -d["drum"]["r"] + .1, -d["drum"]["r"] + .6))
        return f

    def skin(self, start, way):
        p = start + way * np.linspace(0, 24, 481)[:, None]
        return p[np.argmax(self.inside(p) < 0)]

    def slope(self, p, h=.03):
        return np.stack([self.inside(p + h * np.eye(3)[k]) - self.inside(p - h * np.eye(3)[k]) for k in range(3)], 1) / (2 * h)

    # ---- its surface -------------------------------------------------------------------------------------------
    def mesh(self, h=.34):
        """Places, triangles, ways out, how dark by drawing (mouth, nostrils) and how light by the hollows about it."""
        from skimage.measure import marching_cubes
        d = self.d
        x = max(d["wide"], self.eye[0] + self.r) + 4
        lo, hi = np.array([-x, -30, -max(d["back"] + 9, 14)]), np.array([x, self.eye[1] + self.r + 6, d["long"] + 3])
        ax = [np.arange(a, b, h) for a, b in zip(lo, hi)]
        g = np.stack(np.meshgrid(*ax, indexing="ij"), -1)
        f = np.concatenate([self.inside(k) for k in np.array_split(g.reshape(-1, 3), 24)]).reshape(g.shape[:3])
        v, t, _, _ = marching_cubes(f, 0, spacing=(h,) * 3)
        v += lo
        n = self.slope(v)
        v -= np.clip(self.inside(v), -.2, .2)[:, None] * n / np.maximum((n * n).sum(1), .2)[:, None]
        n = unit(self.slope(v))
        # Only what stands out of the collar.
        ey, er = self.cloth(self.game(v))
        out = self.game(v)[:, 1] > ey - .009
        t = t[out[t].all(1)][:, ::-1]
        used, t = np.unique(t, return_inverse=True)
        v, n, t = v[used], n[used], t.reshape(-1, 3)
        # Out of the middle of an eye nothing of the solid is seen.
        light, steep = np.ones(len(v)), np.linalg.norm(self.slope(v), axis=1)
        for far, much in ((.5, .30), (1.3, .30), (3.0, .35), (6.0, .25)):
            light *= 1 - much * np.clip(1 - self.inside(v + n * far) / (far * np.clip(steep, .3, 1.2)), 0, 1)
        # Hollows are soft.
        from scipy.sparse import coo_matrix, diags
        a, b = np.r_[t[:, 0], t[:, 1], t[:, 2]], np.r_[t[:, 1], t[:, 2], t[:, 0]]
        w = coo_matrix((np.ones(2 * len(a)), (np.r_[a, b], np.r_[b, a])), shape=(len(v),) * 2).tocsr()
        w = diags(1 / np.maximum(np.asarray(w.sum(1)).ravel(), 1)) @ w
        for _ in range(12):
            light = .4 * light + .6 * (w @ light)
        m = d["mouth"]
        q = np.c_[np.abs(v[:, 0]), v[:, 1:]]
        dark = np.exp(-((v[:, 1] - self.line(v[:, 0], v[:, 2])) / (.17 + .5 * m["part"])) ** 2) * step(v[:, 2], m["corner"] - .2, m["corner"] + .8)
        dark = np.maximum(dark, np.exp(-(np.linalg.norm(q - d["nose"]["at"], axis=1) / (1.35 * d["nose"]["r"])) ** 4))
        dark = np.maximum(dark, .85 * np.exp(-(np.maximum(np.linalg.norm(q - self.eye, axis=1) - self.r - .1, 0) / .12) ** 2))
        if d["drum"]["r"]:
            c = q - d["drum"]["at"]
            w = d["drum"]["way"]
            r = np.linalg.norm(c - (c @ w)[:, None] * w, axis=1)
            dark = np.maximum(dark, .20 * step(-r, -d["drum"]["r"] + .1, -d["drum"]["r"] + .5) * (np.abs(c @ w) < 2.5))
        return v, t, n, dark, light

    def ball(self, side, rings=16, spokes=32):
        """An eyeball: places, triangles, ways out, and where each lies on the picture of an eye (-1 to 1 each way)."""
        s = np.array([side, 1, 1.])
        g = self.gazes[side] * s
        up = unit(np.array([0, 1, 0]) - g * g[1])
        across = np.cross(up, g)
        a, b = np.radians(np.linspace(0, 125, rings + 1)), np.arange(spokes) / spokes * 2 * np.pi
        d = np.concatenate([g[None]] + [np.cos(k) * g + np.sin(k) * (np.cos(b)[:, None] * across + np.sin(b)[:, None] * up) for k in a[1:]])
        w = np.concatenate([[[0, 0]]] + [k / np.radians(125) * np.c_[np.cos(b), np.sin(b)] for k in a[1:]])
        f = [(0, 1 + j, 1 + (j + 1) % spokes) for j in range(spokes)]
        for i in range(rings - 1):
            for j in range(spokes):
                p, q = 1 + i * spokes + j, 1 + i * spokes + (j + 1) % spokes
                f += [(p, p + spokes, q + spokes), (p, q + spokes, q)]
        return self.eye * s + d * self.r, np.array(f), d, w


def eye_picture(d, n=512):
    """Nearly all of a frog's eye is iris. Its pupil lies level, unless its owner is another kind."""
    y, x = np.mgrid[0:n, 0:n]
    x, y = (x + .5) / n * 2 - 1, 1 - (y + .5) / n * 2
    a, b = np.hypot(x, y) * 125, np.arctan2(y, x)                              # degrees from the middle of the look
    iris = np.array(d["iris"])
    rays = 1 + .10 * np.sin(b * 23 + 2 * np.sin(b * 5)) * step(a, 12, 30) + .06 * np.sin(b * 41 + 1)
    c = iris * (rays * (1.12 - .55 * step(a, 34, 92)))[..., None]
    u, w = x * 125, y * 125
    if d["pupil"] == "level":
        hole = np.sqrt((u / 31) ** 2 + (w / (12.5 + 3 * np.exp(-(u / 14) ** 2))) ** 2)
    elif d["pupil"] == "upright":
        hole = np.sqrt((u / 9) ** 2 + (w / 34) ** 2)
    else:
        hole = np.hypot(u, w) / 21
    c = c + (iris * 1.5 + .06 - c) * (np.exp(-((hole - 1.12) / .12) ** 2) * .55)[..., None]
    c = c * step(hole, .94, 1.04)[..., None] + np.array([.025, .022, .02]) * (1 - step(hole, .94, 1.04))[..., None]
    rim = step(a, 88, 100)
    c = c * (1 - rim)[..., None] + np.array([.10, .075, .05]) * rim[..., None]
    for at_, wide, much in (((-20, 24), 9.5, .95), ((17, -22), 7, .22)):
        c = c + (np.array([1, .98, .93]) - c) * (much * np.exp(-(((u - at_[0]) ** 2 + (w - at_[1]) ** 2) / wide ** 2) ** 2.2))[..., None]
    return np.clip(c, 0, 1)


# ---- who they are ------------------------------------------------------------------------------------------------------
PEOPLE = {
    # A common frog's head: fine-boned, the snout a soft point, a fold of skin running back from each eye, a small eardrum.
    "woman": dict(who="A woman: a common frog's head, fine-boned", hide="Mustard", body="thoom_f", at=(.002, 1.288, -.024), size=1.26,
                  form=dict(wide=10.8, long=11.6, back=8.8, high=6.2, tip=3.7, deep=4.0, chin=2.7, blunt=2.05, lips=3.4, smile=.35,
                            mouth=dict(corner=-2.4, arch=2.0, sag=.6),
                            eye=dict(at=(5.9, 5.9, 1.9), r=3.45, high=9, low=12, tilt=-5, gaze=(30, 3)),
                            drum=dict(at=(2.0, -4.0), r=1.3), nose=dict(at=(1.35, 9.6), r=.30),
                            bars=[([(6.6, 7.0, -1.6), (6.7, 5.0, -5.0), (4.4, 1.0, -6.6)], (.55, .55, .25), 1.2)],
                            neck=(0, -1.6, -1.4, 4.7), nape=2.4, colour=(.66, .50, .26), iris=(.86, .58, .14))),
    # His eyes look two ways: the creator adores it, so one of the finished men keeps it (24 December).
    # A bullfrog's: broad and low, heavy in the jaw, thick lids, and an eardrum as large as the eye.
    "man": dict(who="A man: a bullfrog's head, broad and low", hide="Mossy stone", body="thoom_m", at=(.0, 1.222, -.078), size=1.46,
                gazes={1: (14, 17), -1: (44, -1)},
                form=dict(wide=12.6, long=10.4, back=8.2, high=5.8, tip=3.8, deep=5.6, chin=3.8, blunt=2.5, lips=3.6, smile=-.25,
                          mouth=dict(corner=-3.4, arch=1.3, sag=.55),
                          eye=dict(at=(7.3, 6.1, 1.7), r=3.6, lid=.70, high=7, low=10, tilt=-3, melt=3.0),
                          drum=dict(at=(2.0, -4.6), r=2.6), nose=dict(at=(1.9, 8.6), r=.34),
                          bars=[([(8.4, 7.0, -1.4), (9.6, 5.0, -5.0), (6.8, 1.0, -7.0)], (.7, .7, .4), 1.5)],
                          neck=(0, -3.0, -3.0, 5.8), colour=(.36, .43, .20), iris=(.80, .44, .12))),
    # A horned frog's: as broad as a door, all mouth, the lids drawn up into soft points, hardly a neck.
    "horned": dict(who="Far from both: a horned frog, broad as a door", hide="Newt", body="thoom_m", at=(.0, 1.232, -.066), size=1.46,
                   form=dict(wide=16.2, long=9.4, back=8.6, high=7.6, tip=5.0, deep=6.2, chin=5.0, blunt=2.6, lips=3.2,
                             mouth=dict(corner=-3.0, arch=-1.5, sag=-.7),
                             eye=dict(at=(7.0, 7.4, 2.8), r=2.8, lid=.8, out=36, high=15, low=16, tilt=-9, melt=2.6),
                             drum=dict(at=(1.5, -4.6), r=0), nose=dict(at=(1.5, 7.2), r=.32),
                             bars=[([(7.8, 9.4, 2.2), (8.7, 11.0, 1.4), (9.3, 12.3, .5)], (1.9, 1.25, .45), 1.4)],
                             neck=(0, -3.0, -3.0, 6.2), colour=(.60, .33, .20), iris=(.72, .62, .22))),
}


def clay(names):
    import os
    sys.path.insert(0, os.environ["S"] + "/w")
    from view import sheet, shot
    rows = []
    for name in names:
        F = Frog(name)
        v, t, n, dark, light = F.mesh(.42)
        skin = np.array(F.d["colour"])
        V, T, C = [v], [t], [skin * (light * (1 - .8 * dark))[:, None]]
        pic = eye_picture(F.d)
        for side in (1, -1):
            p, f, _, w = F.ball(side)
            T.append(f + sum(len(k) for k in V)), V.append(p)
            C.append(pic[((1 - w[:, 1]) / 2 * 511).astype(int), ((w[:, 0] + 1) / 2 * 511).astype(int)])
        V, T, C = np.concatenate(V), np.concatenate(T), np.concatenate(C)
        g = V * np.array([-1, 1, -1]) * .01 * F.size
        rows.append([shot(g, T, a, b, (0, -.01, -.02), .46, 420, col=C) for a, b in ((0, 0), (-38, 8), (-90, 0), (0, 55))])
        print(name, len(t), "triangles")
    sheet(rows, os.environ["S"] + "/w/frog.png")


def board(names):
    """All of them beside the painted heads they would take the place of. Needs game() and the project imported."""
    from PIL import Image

    from face_board import C, OUT, PITCH, board as lay, shoot
    from face_bodies import BODIES
    from thoom_board import black
    look = lambda who, near=1.0, **a: dict(body=who[0], guise=[who[1]] + [0] * 8, **{**dict(wide=(2.0 if who[0] == "thoom_f" else 2.3) * near, up=.32), **a})
    row = []
    for body, title in (("thoom_f", "The painted woman, as she is now"), ("thoom_m", "The painted man, as he is now")):
        row.append(((body, 0), title))
        row += [((body, number(n)), PEOPLE[n]["who"]) for n in names if PEOPLE[n]["body"] == body]
    n = len(row)
    line = lambda **a: shoot([look(who, **a) for who, _ in row], n, C)
    views = [("Front", dict(turn=180)), ("Three-quarter", dict(turn=214, pitch=4)), ("Side", dict(turn=270, near=1.15)), ("From above", dict(turn=205, pitch=45))]
    rows = [(c, line(**a)) for c, a in views]
    rows += [("The same in outline, from the front and the side", black(rows[0][1])), ("", black(rows[2][1]))]
    rows += [("On the full body", line(turn=200, full=True)), ("Running", line(turn=215, full=True, clip="Run", at=.2))]
    for zoom, times in ((18, 3), (11, 2)):
        parts = []
        for who, _ in row:
            cell = round(1080 / zoom * BODIES[who[0]]["tall"] * 1.15)
            parts.append(shoot([dict(body=who[0], guise=[who[1]] + [0] * 8, turn=200, pitch=PITCH, full=True)], 1, cell))
        tall = max(k.height for k in parts) * times
        wide = Image.new("RGB", (C * n, tall), (39, 54, 58))
        for k, one in enumerate(parts):
            wide.paste(one, (k * C + 10, (tall - one.height) // 2))
            wide.paste(one.resize((one.width * times,) * 2, Image.NEAREST), (k * C + one.width + 20, tall - one.height * times))
        rows.append(("At play zoom %d on a 1080 line window: true size, then the same dots %s times larger" % (zoom, ("", "", "two", "three")[times]), wide))
    lay(OUT / "frosk-rough.jpg", "Three kinds of head for the Frosk: rough shapes, one flat colour each", [t for _, t in row], rows)


def number(name):
    """The place in the mirror's row a rough head borrows for its picture, after the five that are there."""
    same = [n for n, who in PEOPLE.items() if who["body"] == PEOPLE[name]["body"]]
    return 6 + same.index(name)


def game(names):
    """A rough head as the game wears one: its colour is a flat one, darker in the mouth, and in hollows. For pictures only."""
    import cv2
    from face_glb import write
    import thoom_build as B
    for name in names:
        F, who = Frog(name), PEOPLE[name]
        hide = B.entry("hides", who["hide"])                       # so that hands and feet are of the head's colour
        F.d["colour"] = B.colour_of(B.lists()["hides"][hide][2]).tolist()
        v, t, n, dark, light = F.mesh(.27)
        # The picture: on the left every darkness of the one colour, on the right an eye.
        page = np.zeros((1024, 1024, 3))
        ink, lit = np.meshgrid(np.linspace(0, 1, 512), np.linspace(1, 0, 1024))
        skin, deep = np.array(F.d["colour"]), np.array([.10, .055, .045])
        page[:, :512] = (skin + (deep - skin) * (ink * .92)[..., None]) * (.30 + .70 * lit)[..., None]
        page[:512, 512:] = eye_picture(F.d)
        uv = [np.c_[.01 + dark * .47, .01 + np.clip(light, 0, 1) * .98][t[:, ::-1]]]
        P, T, N = [v], [t[:, ::-1]], [n[t[:, ::-1]]]
        for side in (1, -1):
            p, f, d, w = F.ball(side)
            T.append(f + sum(len(k) for k in P)), P.append(p), N.append(d[f])
            uv.append(np.c_[.75 + w[:, 0] * .245, .75 + w[:, 1] * .245][f])
        P, T, N, uv = np.concatenate(P), np.concatenate(T), np.concatenate(N), np.concatenate(uv)
        turn = np.array([-1, 1, -1.])
        N = N * turn
        a = unit(np.cross(N, [.3, 1, .2]).reshape(-1, 3)).reshape(N.shape)
        G = F.game(P)
        ey, _ = F.cloth(G)
        body = B.person(F.body + "_1")[1]
        angle = np.degrees(np.arctan2(np.abs(G[:, 0] - F.hole[0]), G[:, 2] - F.hole[1]))
        first = np.interp(angle, *np.array(body["foot"]).T[[0, 3]])
        head = np.clip(first + (1 - first) * step(G[:, 1] - ey, 0, .06), 0, 1)
        head[len(v):] = 1
        file = "%s_%d" % (F.body, number(name))
        write(FACES / (file + ".glb"), "Face", G, T, uv, N, np.concatenate([a, np.ones(a.shape[:2] + (1,))], 2), head, body["rest"])
        cv2.imwrite(str(FACES / (file + "_color.jpg")), (page[..., ::-1] * 255 + .5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 95])
        cv2.imwrite(str(FACES / (file + "_relief.jpg")), np.full((64, 64, 3), (255, 128, 128), np.uint8))
        cv2.imwrite(str(FACES / (file + "_look.png")), np.full((64, 64, 4), (0, 0, 0, 128), np.uint8))
        was = dict(skin=F.d["colour"], mark=F.d["colour"], pale=F.d["colour"], eyes=F.d["iris"], shade=.5, comes=dict(skin=hide + 1, pattern=1), hang=[1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0])
        B.known(file, was)
        print(file, name, len(T), "triangles")


if __name__ == "__main__":
    what, names = sys.argv[1], sys.argv[2:] or list(PEOPLE)
    globals()[what](names)
