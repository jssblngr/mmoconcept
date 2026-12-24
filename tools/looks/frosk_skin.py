"""A Frosk's skin: what is sculpted into it, and how it is painted. Heights are in centimetres, straight out from the skin.

Everything is drawn from where a place is on the head it is on: how far past the lids, how far from the lips, how far down
the neck. So a fold goes round this one's eye, wherever that is.
"""
import numpy as np
from scipy.spatial import cKDTree

import frosk_mesh as M
from face_field import cells, noise
from frosk_shape import bump, step, unit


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


def drum(k):
    """How far a place is from the middle of the eardrum, along the skin, and how much it is on that side of the head at all."""
    F = k.F
    if F.drum is None:
        return np.full(len(k.p), 99.0), np.zeros(len(k.p))
    q = np.c_[k.a, k.p[:, 1:]] - F.drum
    deep = q @ F.drum_way
    return np.linalg.norm(q - deep[:, None] * F.drum_way, axis=1), np.exp(-(deep / 2.4) ** 4)


def sculpt(k, who):
    """Forms too small for the grid at the places k, and how deep in a crease each is (0 to 1). A frog's skin is tight: there are
    only the lids' own edges, the lips, the eardrum, and what bumps its owner has."""
    c, p, old, F = k.c, k.p, who.get("age", .3), k.F
    h, dark = np.zeros(len(c)), np.zeros(len(c))
    small = noise(c, 1.0, 5, 2)

    def add(t, deep, wide, lift=.45):
        nonlocal h, dark
        h = h + fold(t, deep, wide, lift)
        dark = np.maximum(dark, np.clip(deep / .13, 0, 1.3) * np.exp(-(t / (wide * .8)) ** 2))

    # A lid is a soft roll of skin; a crease parts it from the rest, a second one with age.
    skin = step(k.past, .05, .3)
    over = np.sin(np.radians(k.phi))
    roll = skin * np.exp(-(np.maximum(k.off - F.d["eye"]["lid"] - .5, 0) / 1.4) ** 2)
    h += .13 * roll * np.exp(-((k.past - .46) / .34) ** 2)
    add(k.past - 1.10 - .10 * small, .050 * roll * (.60 + .40 * over) * np.clip(.8 + .5 * noise(c, 2.6, 61, 2), .2, 1.2), .26)
    add(k.past - 1.85 - .08 * small, .070 * roll * step(old, .5, 1) * step(over, -.1, .6), .13)
    # The lips: one long clean line, rounded, with a shallow furrow above it.
    lip = k.lip
    h += .075 * np.exp(-((lip - .34) / .27) ** 2) * (k.ring < 9)
    h -= .030 * np.exp(-((lip - 1.05) / .34) ** 2) * k.upper * (k.ring < 14) * (1 - step(k.along, .85, 1))
    # A smile pushes up a small fold behind its corner.
    z0 = F.lips(4)[-1]
    q = np.c_[k.a, p[:, 1:]] - z0
    ang = np.degrees(np.arctan2(q[:, 1], -q[:, 2]))
    add(np.hypot(q[:, 1], q[:, 2] * 1.1) - .75 - .06 * small, .10 * who.get("smile", .5) * np.exp(-((ang - 14) / 50) ** 2) * (k.a > z0[0] - 3), .13, .7)
    # The eardrum: a low ring, a tight skin a little sunk in it, and a knob in the middle.
    d, near = drum(k)
    R = F.d["drum"]["r"]
    if R:
        h += near * (.13 * np.exp(-((d - R) / .22) ** 2) - .11 * step(-d, -R + .05, -R + .40) + .08 * np.exp(-(d / (.30 * R)) ** 2))
        dark = np.maximum(dark, .55 * near * np.exp(-((d - R + .30) / .16) ** 2))
    # Nostrils stand up a little round their edge. Two soft ridges run from them to the eyes.
    h += .07 * np.exp(-((k.nose - .75) / .30) ** 2)
    n, e = F.nose()[0], F.eye
    w = e - n
    t = np.clip(((np.c_[k.a, p[:, 1:]] - n) @ w) / (w @ w), 0, 1)
    way = np.c_[k.a, p[:, 1:]] - n - t[:, None] * w
    h += .10 * who.get("ridge", .8) * np.exp(-(way[:, 0] / .7) ** 2) * step(t, .12, .3) * (1 - step(t, .5, .75))
    h += .045 * noise(c, 2.4, 71, 2) + .012 * noise(c, .8, 72, 2)
    # Scars, on those who have lived: thin pale lines, from place to place on the common head.
    for a, b, wide in who.get("scars", []):
        d = apart(c, a, b)
        h -= .05 * np.exp(-(d / wide) ** 2)
    open_ = step(k.hem, .0, .25)
    return h * open_, np.clip(dark, 0, 1) * open_


def apart(c, a, b):
    """How far places are from the straight line between two."""
    a, b = np.array(a, float), np.array(b, float)
    t = np.clip(((c - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
    return np.linalg.norm(c - a - t[:, None] * (b - a), axis=1)


def warts(k, who):
    """Round bumps scattered over the crown, the cheeks and the sides of the neck: where they are and how big."""
    much = who.get("bumps", .0)
    if not much:
        return np.zeros((0, 3)), None
    r = np.random.default_rng(who.get("seed", 1))
    take = k.c[r.permutation(len(k.c))[:9000]]
    a = np.abs(take[:, 0])
    where = np.clip(.9 * step(take[:, 1], .5, 3.5) + .5 * step(-take[:, 2], 0, 5) - .3 * step(take[:, 2], 5, 9), 0, 1) * step(a, .5, 1.5)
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
    """The skin close to: fine and nearly smooth, with bumps on those who have them. For the picture's own dots."""
    c, old = k.c, who.get("age", .3)
    bend = .10 * np.stack([noise(c, 1.2, s, 2) for s in (81, 82, 83)], 1)
    lid = np.exp(-(np.maximum(k.off - .5, 0) / 1.6) ** 2) * step(k.past, .02, .2)
    d, near = drum(k)
    tight = 1 - near * step(-d, -k.F.d["drum"]["r"] - .1, -k.F.d["drum"]["r"] + .4) if k.F.d["drum"]["r"] else 1.0
    h, gaps = .006 * noise(c, .20, 96, 2), np.zeros(len(c))
    for size, deep, seed in ((.40, .016, 11), (.21, .012, 12)):
        gap, lot = web(c + bend * .5, size, seed, .24)
        w = who.get("scales", 1.1) * (1 - .7 * lid) * tight * np.clip(.6 + .7 * noise(c, 3.4, 90 + seed, 2), .05, 1.2) * np.where(k.upper, 1, .55)
        h += deep * w * ((1 - gap) * (.7 + .5 * lot) - .6)
        gaps = np.maximum(gaps, gap * np.clip(w, 0, 1) * .22)
    at, r = warts(k, who)
    bright = np.zeros(len(c))
    if len(at):
        d, i = cKDTree(at).query(c, workers=-1, distance_upper_bound=.9)
        size = r.uniform(.16, .40, len(at) + 1) * who.get("size", 1.0)
        t = d / size[np.minimum(i, len(at))]
        on = np.exp(-np.minimum(t, 9) ** 4 * .8)
        h += on * size[np.minimum(i, len(at))] * .50
        gaps = np.maximum(gaps, .26 * np.exp(-((np.minimum(t, 9) - 1.25) / .3) ** 2))
        bright = on
    return h, np.clip(gaps, 0, 1), bright


def flecks(k, who):
    """Small dark freckles in the hide itself, thickest on the snout and the crown."""
    c = k.c
    d, i = cells(c, .62, 131, 1)
    d, i = d.reshape(len(c), -1)[:, 0], np.asarray(i).reshape(len(c), -1)[:, 0]
    lot = np.random.default_rng(9).random((i.max() + 1, 2))[i]
    size = (.05 + .16 * lot[:, 0] ** 2)
    here = lot[:, 1] < who.get("flecks", .16) * np.clip(.5 + .9 * noise(c, 3.2, 132, 2), 0, 1.4) * (k.nose > 2.6)
    return here * step(size * 1.25 - d - .03 * noise(c, .15, 133), 0, .05) * (.45 + .5 * lot[:, 0])


def paint(k, who, deep, gaps, bright):
    """How light the bare hide is at each dot (1 is its own colour), and how its colour leans: red, green and blue, each about 1."""
    c, p, old = k.c, k.p, who.get("age", .3)
    m = 1 + .050 * noise(c, 2.6, 101, 3) + .045 * noise(c, .30, 102, 2)
    m *= 1 - .30 * deep - .30 * gaps + .10 * bright
    m *= 1 + step(-p[:, 1], 2.5, 5) * (.10 * noise(c, 1.3, 110, 2) + .05 * noise(c, .5, 111, 2))
    spot = flecks(k, who)
    m *= 1 - .34 * spot
    m *= 1 - .20 * np.exp(-(k.nose / .80) ** 3)
    lid = np.exp(-(np.maximum(k.past, 0) / .16) ** 2) * (k.off < 1.0)
    m *= 1 - .40 * lid
    # One soft dark line where the lips meet.
    lip = np.exp(-(k.lip / .16) ** 2) * (k.ring < 6)
    m *= 1 - .30 * lip
    d, near = drum(k)
    R = k.F.d["drum"]["r"]
    if R:
        m *= 1 - near * (.16 * step(-d, -R + .05, -R + .35) - .10 * np.exp(-(d / (.32 * R)) ** 2))
    under = step(-(p[:, 1] - k.F.parting(p[:, 2])), 0, 2) * step(p[:, 2], -2, 4)
    # Warm where the sun lies, cool in the hollows and under the jaw.
    warm = .55 * noise(c, 5.5, 103, 2) + .35 * noise(c, 1.7, 104, 2) + .35 * step(p[:, 1], 1, 6) - .30 * under - .50 * deep - .30 * gaps
    turn = np.ones((len(c), 3))
    turn += warm[:, None] * np.array([.06, .01, -.07]) + (lip * .3 + lid * .2)[:, None] * np.array([.08, -.03, .0]) + spot[:, None] * np.array([-.03, .03, -.20])
    # Age bleaches: pale places run together, most round the mouth and the eyes. Old spots, and scars.
    if old > .5:
        y = (old - .5) * 2
        pale = step(noise(c, 2.0, 106, 3) + .5 * noise(c, .6, 107, 2) + .5 * np.exp(-(k.lip / 2.0) ** 2) + .4 * np.exp(-(np.maximum(k.off, 0) / 1.6) ** 2), .15, .75) * y
        m *= 1 + .16 * pale
        turn += pale[:, None] * np.array([.03, .02, .07])
        liver = step(noise(c, .75, 108, 2) + .5 * noise(c, 3.0, 109, 2), .95, 1.25) * y * (1 - under)
        m *= 1 - .22 * liver
        turn += liver[:, None] * np.array([.05, -.02, -.10])
    for a, b, wide in who.get("scars", []):
        on = np.exp(-(apart(c, a, b) / wide) ** 2)
        m *= 1 + .22 * on
        turn += on[:, None] * np.array([.05, .0, .03])
    return m, turn
