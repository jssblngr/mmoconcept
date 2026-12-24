"""A Thoom's skin: what is sculpted into it, and how it is painted. Heights are in centimetres, straight out from the skin.

Everything is drawn from where a place is on the head it is on: how far past the lids, how far from the lips, how far down
the neck. So a fold goes round this one's eye, wherever that is.
"""
import numpy as np
from scipy.spatial import cKDTree

import thoom_mesh as M
from face_field import cells, noise
from thoom_shape import bump, step, unit


class Places:
    """What is known of every place asked about: p on this head, c on the common one, and the rest from them."""
    def __init__(self, F, p, c, ring, line, hem):
        self.F, self.p, self.c, self.ring, self.line, self.hem = F, p, c, ring, line, hem
        self.side = np.where(c[:, 0] < 0, -1, 1)
        a, phi, far = F.around(p)
        self.past = np.radians(a - F.opening(phi)) * (F.r + F.d["eye"]["lid"])        # centimetres past the lids' edge
        self.phi, self.off = phi, far - F.r
        q = np.c_[np.abs(p[:, 0]), p[:, 1:]]
        lips = F.lips(60)
        d, i = cKDTree(lips).query(q, workers=-1)
        self.lip, self.along = d, i / 60
        self.upper = line < M.CORNER
        n, way = F.nose()
        self.nose = np.linalg.norm(q - n, axis=1)
        self.a = np.abs(p[:, 0])

    def take(self, m):
        """The same for other places, each a mix of these."""
        out = object.__new__(Places)
        out.F = self.F
        for k, v in self.__dict__.items():
            if k != "F":
                v = v.astype(float) if v.dtype == bool else v
                out.__dict__[k] = m(v)
        out.side, out.upper = np.sign(out.side), out.upper > .5
        # Round the back of an eye the angle jumps from 180 to -180.
        out.phi = self.F.around(out.p)[1]
        return out


def fold(t, deep, wide, lift=.45):
    """A crease with the skin standing up a little on both sides of it."""
    return deep * (-np.exp(-(t / wide) ** 2) - .5 * np.exp(-(t / (wide * .38)) ** 2) + lift * np.exp(-((np.abs(t) - 2.1 * wide) / (1.2 * wide)) ** 2))


def sculpt(k, who):
    """Folds and forms at the places k, and how deep in a crease each is (0 to 1)."""
    c, p, old, F = k.c, k.p, who.get("age", .3), k.F
    h, dark = np.zeros(len(c)), np.zeros(len(c))
    slack = who.get("slack", .3 + .7 * old)
    wander = noise(c, 3.2, 3, 2)
    small = noise(c, 1.0, 5, 2)

    def add(t, deep, wide, lift=.45):
        nonlocal h, dark
        h = h + fold(t, deep, wide, lift)
        dark = np.maximum(dark, np.clip(deep / .10, 0, 1.3) * np.exp(-(t / (wide * .8)) ** 2))

    # Round the eye: rings of slack skin, closest at the lids, longest behind and below.
    u = np.radians(k.phi)
    behind, below = -np.cos(u), -np.sin(u)
    skin = step(k.past, .05, .3)
    for i, (at, deep, wide) in enumerate(((.62, .055, .085), (1.25, .085, .12), (2.05, .115, .16), (3.0, .13, .19), (4.2, .13, .23), (5.6, .10, .27), (7.1, .07, .30))):
        way = .16 * (1 + i * .5) * noise(c, 3.4, 20 + i, 2) + .05 * small
        long = np.clip(.62 + .40 * behind + .22 * below + .55 * noise(c, 5.0, 40 + i), 0, 1.15)
        reach = 1 - step(at, 2.2 + 3.2 * np.clip(behind + .4 * below + .35, 0, 1.4), 3.6 + 4.6 * np.clip(behind + .4 * below + .35, 0, 1.4))
        near = np.exp(-(np.maximum(k.off - F.d["eye"]["lid"] - .4, 0) / (2.4 + 1.2 * behind)) ** 2)
        add(k.past - at - way, deep * long * reach * near * skin * who.get("rings", .75 + .75 * old), wide)
    # The lid itself is a soft roll of skin, and a deeper crease parts it from the face.
    roll = who.get("roll", 1.0) * skin * np.exp(-(np.maximum(k.off - F.d["eye"]["lid"] - .5, 0) / 1.5) ** 2)
    h += (.14 + .06 * noise(c, 2.8, 68)) * roll * np.exp(-((k.past - .50 - .07 * small) / .36) ** 2)
    add(k.past - 1.08 - .10 * small, .10 * roll * (.8 + .3 * below), .13)
    # Crow's feet, fanning out behind.
    fan = step(k.past, 1.4, 2.6) * (1 - step(k.past, 5, 8)) * step(behind, .55, .9) * np.exp(-(np.maximum(k.off - 1.2, 0) / 3) ** 2)
    add(((k.phi / 13 + .5 * wander) % 1 - .5) * .9 * (1 + k.past / 4), .045 * fan * (.4 + old), .11)

    # The neck: rings that hang at the nape and close under the throat, slacker with age.
    neck = step(k.ring, 41, 49)
    back = np.clip(.5 - p[:, 2] / np.maximum(np.hypot(p[:, 0], p[:, 2] + 1.5), 1) * .8, 0, 1)
    turn = np.arctan2(k.a, -(p[:, 2] + 1.2))                                  # 0 at the nape, pi at the throat
    down = -p[:, 1] - 1.1 * np.cos(turn) + .55 * wander + .10 * small
    gap = who.get("neck_gap", 1.75)
    w = (down / gap) % 1 - .5
    odd = .55 + .45 * np.sin(np.floor(down / gap) * 2.4 + 1)
    long = step(np.cos(turn) + .55 * noise(c, 6, 60) + .35 * np.sin(np.floor(down / gap) * 5.1), -.75, .35)
    nape = step(-p[:, 1], 5.5, 8.5) * step(k.ring, 33, 41) * step(np.cos(turn), -.6, .2)
    # Its last bit, in the collar, is too short to fold.
    end = p[:, 1] - F.foot(np.arctan2(k.a, F.d["foot_mid"] - p[:, 2]))[:, 1]
    add(w * gap, (.10 + .10 * slack) * odd * long * np.maximum(neck, nape) * step(end, .8, 2.6), .19 + .07 * slack, .6)
    # Cords and loose folds down the throat.
    cord = neck * step(-np.cos(turn), -.1, .6) * step(-p[:, 1], 13.5, 16.5)
    t = np.degrees(turn) + 7 * wander + 2.5 * small
    for at_, deep in ((172, .10), (151, .17), (127, .15), (104, .09)):
        add((t - at_) / 13, deep * slack * cord * (.6 + .6 * noise(c * [1, .5, 1], 4, 66 + at_)), .24 + .10 * slack, .8)

    # The mouth: a thin lip, a line under it, and the fold a smile pushes up behind its corner.
    edge = np.where(k.upper, k.lip, k.lip)
    away = 1 - step(k.along, .93, 1.0) * step(k.ring, 3, 7)
    h += .075 * np.exp(-((edge - .28) / .20) ** 2) * (k.ring < 9)
    add(edge - .72 - .07 * small, np.where(k.upper, .035, .055) * (k.ring < 12) * (.7 + .5 * old), .10)
    z0 = F.lips(4)[-1]
    q = np.c_[k.a, p[:, 1:]] - z0
    smile = who.get("smile", .5)
    for i, (r, deep) in enumerate(((.55, .15), (1.35, .12), (2.35, .08))):
        rr = np.hypot(q[:, 1] - .15 * r, q[:, 2] * 1.15)
        ang = np.degrees(np.arctan2(q[:, 1], -q[:, 2]))                        # 0 straight behind the corner, 90 above it
        arc = np.exp(-((ang - 14 - 10 * i) / (44 + 6 * i)) ** 2) * (k.a > z0[0] - 3)
        add(rr - r - .12 * small, deep * arc * (.3 + .7 * smile + .3 * old), .13 + .05 * i, .7)

    # Age draws the cheek down in long soft folds, from under the eye to the jaw and along it.
    if old > .6:
        way = q[:, 1] * .55 - q[:, 2] * .83 + .30 * wander + .10 * small
        v = way / 1.55
        here = step(-q[:, 2], -2.6, .6) * (1 - step(-q[:, 2], 8, 12)) * step(-q[:, 1], -3.2, -.8) * (1 - step(-q[:, 1], 6, 8.5)) * (1 - step(k.ring, 40, 47))
        add((v % 1 - .5) * 1.55, .12 * (old - .5) * 2 * here * (.55 + .45 * np.sin(np.floor(v) * 2.9 + 1)), .20, .7)

    # Nostrils stand up round their edge, with a crease behind the wing.
    h += .07 * np.exp(-((k.nose - 1.0) / .35) ** 2)
    add(k.nose - 1.55 - .16 * small, .024 * step(p[:, 1] - F.d["nostril"][1], -.6, .8), .14)
    # Down the snout two soft ridges run from the nostrils to the eyes, and the skin between them is a little hollow.
    top = step(p[:, 2], 9, 12) * (1 - step(p[:, 2], 18, 21)) * step(p[:, 1] - F.parting(p[:, 2]), 4, 7)
    h += .16 * who.get("ridge", .6) * top * (np.exp(-((k.a - 2.9 - .06 * (18 - p[:, 2])) / .75) ** 2) - .5 * np.exp(-(k.a / 1.5) ** 2))
    # Wrinkles across the bridge.
    b = (p[:, 2] + .25 * k.a + .25 * wander) / .85
    add(((b % 1) - .5) * .85, .055 * (old + .10) * step(p[:, 2], 8.5, 10) * (1 - step(p[:, 2], 13, 15.5)) * step(3.6 - k.a, 0, 1.4) * step(p[:, 1], -3, 0) * (.5 + .5 * np.sin(np.floor(b) * 3.3)), .10)
    # Nothing is quite smooth.
    h += .055 * noise(c, 2.1, 71, 2) + .022 * noise(c, .8, 72, 2)
    for one in who.get("carve", []):
        h = h + one(k)
    open_ = step(k.hem, .0, .25)
    return h * open_, np.clip(dark, 0, 1) * open_


def warts(k, who):
    """Round bumps scattered over the crown, the cheeks and the sides of the neck: where they are and how big."""
    much = who.get("warts", .35)
    r = np.random.default_rng(who.get("seed", 1))
    take = k.c[r.permutation(len(k.c))[:9000]]
    a = np.abs(take[:, 0])
    where = np.clip(.8 * step(take[:, 1], 0, 4) + .7 * step(-take[:, 2], -4, 3) + .25, 0, 1) * step(a, .5, 1.5)
    eye = np.linalg.norm(np.c_[a, take[:, 1:]] - k.F.eye, axis=1)
    where *= step(eye, 5.6, 7) * (r.random(len(take)) < .30 * much)
    # Each on both sides of the head, but not quite alike.
    at = take[r.random(len(take)) < where]
    kept, tree = [], None
    for q in at:
        if all(np.linalg.norm(q - o) > .8 for o in kept[-160:]):
            kept.append(q)
    return np.array(kept[:int(330 * much) + 1]).reshape(-1, 3), r


def web(u, size, seed, thin=.13):
    """A net of fine creases over places u: 1 in a crease, 0 between, and a lot drawn for each piece of skin."""
    d, i = cells(u, size, seed)
    return np.exp(-((d[:, 1] - d[:, 0]) / thin) ** 2), np.random.default_rng(seed).random(i.max() + 1)[i[:, 0]]


def grain(k, who):
    """The hide close to: pebbles of skin, and a web of fine creases that follows the way it stretches. For the picture's own dots."""
    c, p, old, F = k.c, k.p, who.get("age", .3), k.F
    scale, much = who.get("scales", 1.0), who.get("creases", 1.0)
    bend = .10 * np.stack([noise(c, 1.2, s, 2) for s in (81, 82, 83)], 1)
    lid = np.exp(-(np.maximum(k.off - .5, 0) / 1.6) ** 2) * step(k.past, .02, .2)
    throat = step(k.ring, 41, 48)
    # Round an eye creases run along the lids and out from them; the further off the fainter.
    eye = np.exp(-(np.maximum(k.off - 1.0, 0) / 3.2) ** 2) * step(k.past, .0, .25)
    u = np.radians(k.phi)
    arc = np.stack([np.cos(u), np.sin(u)], 1) * (F.r + 1.0)
    long = np.c_[arc * .52, np.maximum(k.past, 0) * 1.0] + bend * 1.3
    out = np.c_[arc * 1.25, np.maximum(k.past, 0) * .42] + bend * 1.6
    ahead = step(np.cos(u) - .5 * np.sin(u), -.2, .7)
    a, _ = web(long, .52, 21, .12)
    b, _ = web(out, .62, 22, .11)
    fine, _ = web(long * [1, 1, 1.3], .26, 23, .16)
    lines = np.maximum(a * (1 - .65 * ahead), b * (.45 + .55 * ahead)) * eye
    lines = np.maximum(lines, .55 * fine * eye)
    # Down the neck they are drawn out long, and cross.
    turn = np.arctan2(p[:, 0], -(p[:, 2] + 1.2))
    n = np.stack([np.cos(turn) * 4.4, np.sin(turn) * 4.4, p[:, 1] * .34], 1) + bend * 1.2
    a, _ = web(n, .62, 24, .12)
    b, _ = web(np.stack([np.cos(turn) * 2.0, np.sin(turn) * 2.0, p[:, 1]], 1) + bend * 1.2, .58, 25, .11)
    nape = step(np.cos(turn), -.5, .3)
    lines = np.maximum(lines, throat * who.get("scored", .45 + .4 * old) * np.maximum(a * (1 - .5 * nape), .8 * b * nape))
    # Behind the mouth and under the cheek they fan out from its corner.
    z0 = F.lips(4)[-1]
    q = np.c_[k.a, p[:, 1:]] - z0
    r = np.linalg.norm(q, axis=1)
    cheek = np.exp(-(r / 4.2) ** 2) * step(-q[:, 2], -.6, .8)
    way = q / np.maximum(r, .3)[:, None]
    a, _ = web(way * 2.6 + np.c_[r * .30, 0 * r, 0 * r] + bend, .50, 26, .12)
    lines = np.maximum(lines, .8 * a * cheek)
    lines = lines * np.clip(.75 + .55 * noise(c, 1.8, 85, 2), .15, 1.2) * much * (.72 + .4 * old)
    h = -.040 * lines
    gaps = np.clip(lines, 0, 1)
    # Pebbles over the snout, the crown and the cheeks.
    for size, deep, seed in ((.46, .040, 11), (.25, .022, 12)):
        size = size * who.get("coarse", 1.0)
        gap, lot = web(c + bend * .5, size, seed, .20)
        big = np.clip(.55 + .65 * noise(c, 4.0, 90 + seed, 2), .1, 1.2)
        w = scale * (1 - .85 * lid) * (1 - .75 * eye) * (1 - .6 * throat) * big
        h += deep * w * ((1 - gap) * (.7 + .5 * lot) - .6)
        gaps = np.maximum(gaps, gap * np.clip(w, 0, 1) * (.62 if size > .3 else .42))
    h += .008 * noise(c, .20, 96, 2)
    at, r = warts(k, who)
    bright = np.zeros(len(c))
    if len(at):
        d, i = cKDTree(at).query(c, workers=-1, distance_upper_bound=.7)
        size = r.uniform(.13, .30, len(at) + 1)
        t = d / size[np.minimum(i, len(at))]
        on = np.exp(-np.minimum(t, 9) ** 4 * .8)
        h += on * size[np.minimum(i, len(at))] * .36
        gaps = np.maximum(gaps, .30 * np.exp(-((np.minimum(t, 9) - 1.25) / .3) ** 2) * (c[:, 1] * 0 + 1))
        bright = on
    return h, np.clip(gaps, 0, 1), bright


def flecks(k, who):
    """Small dark freckles in the hide itself, thickest on the snout and the crown."""
    c = k.c
    d, i = cells(c, .62, 131, 1)
    d, i = d.reshape(len(c), -1)[:, 0], np.asarray(i).reshape(len(c), -1)[:, 0]
    lot = np.random.default_rng(9).random((i.max() + 1, 2))[i]
    size = (.05 + .16 * lot[:, 0] ** 2)
    here = lot[:, 1] < who.get("flecks", .30) * np.clip(.5 + .9 * noise(c, 3.2, 132, 2), 0, 1.4) * (k.nose > 2.6)
    return here * step(size * 1.25 - d - .03 * noise(c, .15, 133), 0, .05) * (.45 + .5 * lot[:, 0])


def paint(k, who, deep, gaps, bright):
    """How light the bare hide is at each dot (1 is its own colour), and how its colour leans: red, green and blue, each about 1."""
    c, p, old = k.c, k.p, who.get("age", .3)
    m = 1 + .055 * noise(c, 2.6, 101, 3) + .05 * noise(c, .30, 102, 2)
    m *= 1 - .26 * deep - .30 * gaps + .08 * bright
    spot = flecks(k, who)
    m *= 1 - .34 * spot
    m *= 1 - .22 * np.exp(-(k.nose / .95) ** 3)
    lid = np.exp(-(np.maximum(k.past, 0) / .14) ** 2) * (k.off < 1.0)
    m *= 1 - .34 * lid
    lip = np.exp(-(k.lip / .13) ** 2) * (k.ring < 5)
    m *= 1 - .22 * lip
    under = step(-(p[:, 1] - k.F.parting(p[:, 2])), 0, 3) * step(p[:, 2], 0, 6)
    # Warm where the sun lies and the blood is near, cool in the hollows and under the jaw.
    warm = .55 * noise(c, 5.5, 103, 2) + .40 * noise(c, 1.7, 104, 2) + .35 * step(p[:, 1], -2, 6) - .30 * under - .55 * deep - .35 * gaps
    rosy = .55 * lip + .10 * lid + .25 * np.exp(-((k.along - 1) * 6) ** 2) * np.exp(-(k.lip / 1.2) ** 2) + who.get("rosy", 0) * bump(noise(c, 2.2, 105, 2) - .5, .4)
    turn = np.ones((len(c), 3))
    turn += warm[:, None] * np.array([.06, .01, -.07]) + rosy[:, None] * np.array([.14, -.05, .0]) + spot[:, None] * np.array([-.03, .03, -.20])
    crust = who.get("crust", 0)
    if crust:       # old hide: dry pale flakes and washed-out places
        dry = step(noise(c, 1.5, 106, 3) + .4 * noise(c, .4, 107, 2), .10, .55) * crust
        m *= 1 + .20 * dry
        turn += dry[:, None] * np.array([.05, .03, .06])
    return m, turn
