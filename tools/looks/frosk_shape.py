"""The bones of a Frosk: a frog's head as smooth forms joined together, with wide controls for each person.

A flat broad skull split by its mouth, blunt in front and round behind; eyes in sleeves of skin on top of it; a neck that ends
in the figure's own collar. In centimetres: x across, y up, z ahead. The middle is between the hinges of the jaw, at the height of
the mouth. "inside" is below 0 within the head; lips(), rim(), nose() and foot() say where the openings are. frosk_mesh.py lays
the shared grid over it. Drawn from what frogs have in common, from no photograph and nobody's design."""
import numpy as np
from scipy.interpolate import PchipInterpolator


def step(x, a, b):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bump(d, w):
    return np.exp(-(d / w) ** 2)


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def soft(a, b, k):
    """The nearer of two forms, run together over k centimetres."""
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


# wide: half the width at the hinges of the jaw. long, back: how far it reaches ahead and behind. high, tip: how high the skull stands over
# the mouth, at its highest and at the lip. deep, chin: the same for the jaw. blunt: how square the snout is from above; lips: how
# blunt it is from the side; cheek: how square the head is from the front (1 is round).
# mouth: corner is where it ends (z), arch how far it turns up there, sag how far it dips before that, peak a lift in the middle.
# horns: soft points of skin over the eye, drawn out of the finished lid (frosk_mesh.py): from where, how far and which way, how wide.
# brows: the same without a point, along a line. The women's horns are pieces of their own (frosk_crown.py).
# eye: r its size, lid the thickness of its skin, out and up which way it stands, gaze where it looks, wide how far the lids open,
# high and low how far each lid comes over it (degrees), tilt: above 0 the upper lid hangs lower ahead (stern), below 0 behind (kind).
BASE = dict(wide=11.0, long=11.0, back=8.2, middle=-1.5, high=6.0, tip=3.7, deep=4.6, chin=2.9, blunt=2.2, lips=3.2, cheek=1.35, round=2.1,
            mouth=dict(corner=-2.6, arch=1.2, sag=.5, peak=0.0),
            eye=dict(at=(6.2, 6.2, 1.7), r=3.4, lid=.54, out=50, up=16, gaze=(30, 3), wide=68, high=10, low=10, tilt=0, loose=1.0, iris=74, melt=1.5),
            nose=(1.40, 9.0), nostril=(.46, .27), slant=28,
            drum=dict(at=(1.9, -4.4), r=1.5), grow=[], bars=[], horns=[],
            neck=[(2, -2.4, 4.6, 4.4), (-4, -2.0, 4.4, 4.3), (-8, -1.6, 3.9, 4.1), (-12, -1.4, 3.7, 4.1)], nape=3.4, dome=(-5.0, 6.0),
            foot=[(0, -4, 3.6), (180, -9.5, 4.4)], foot_mid=-1.4)


def table(rows):
    a = np.array(sorted(rows), float)
    return PchipInterpolator(a[:, 0], a[:, 1:], extrapolate=False), a[0], a[-1]


def at(t, x):
    f, lo, hi = t
    return f(np.clip(x, lo[0], hi[0]))


class Form:
    def __init__(self, **own):
        d = {**BASE, **own}
        for k in ("mouth", "eye", "drum"):
            d[k] = {**BASE[k], **own.get(k, {})}
        self.d, self.column = d, table(d["neck"])
        e = d["eye"]
        self.eye, self.r = np.array(e["at"], float), e["r"]
        way = lambda a, b: np.array([np.sin(np.radians(a)) * np.cos(np.radians(b)), np.sin(np.radians(b)), np.cos(np.radians(a)) * np.cos(np.radians(b))])
        self.axis, self.gaze = way(e["out"], e["up"]), way(*e["gaze"])
        self.up = unit(np.array([0, 1, 0]) - self.axis * self.axis[1])
        self.ahead = np.cross(self.up, self.axis) * -1
        if self.ahead[2] < 0:
            self.ahead = -self.ahead
        # A lid never lies in the cheek: where the skull rises over the eyeball's edge, that is the edge.
        self.clear = None
        phi = np.arange(0, 360, 5.0)
        a = np.arange(20, 96, 1.0)
        p = np.concatenate([self.rim(phi, np.full(72, self.r + e["lid"] + .42), at=k) for k in a])
        out = self.inside(p).reshape(len(a), 72) > 0
        far = np.array([a[np.argmin(out[:, i])] - 6 if not out[:, i].all() else 99 for i in range(72)])
        far = np.minimum(np.minimum(far, np.roll(far, 1)), np.roll(far, -1)).astype(float)
        for _ in range(3):
            far = np.minimum(far, (np.roll(far, 1) + np.roll(far, -1) + 2 * far) / 4)
        self.clear = far
        self.drum = None
        if d["drum"]["r"]:                          # given by where it is seen from the side; how deep the skin lies there is found
            y, z = d["drum"]["at"]
            p = np.c_[np.linspace(24, 0, 481), np.full(481, y), np.full(481, z)]
            p = p[np.argmax(self.inside(p) < 0)][None]
            self.drum, self.drum_way = p[0], unit(self.slope(p))[0]

    # ---- the solid -------------------------------------------------------------------------------------------
    def parting(self, z):
        """How high the lips meet, from the tip of the snout back to the corner and on behind it."""
        d, m = self.d, self.d["mouth"]
        back = np.maximum((d["long"] - np.asarray(z, float)) / (d["long"] - m["corner"]), 0)
        back = np.where(back < .85, back, .85 + .22 * np.tanh((back - .85) / .22))
        return m["arch"] * back ** 2.8 - m["sag"] * np.exp(-((back - .55) / .26) ** 2) + m["peak"] * np.exp(-(back / .22) ** 2)

    def inside(self, p):
        d = self.d
        q = np.c_[np.abs(p[:, 0]), p[:, 1:]]
        x, y, z = q.T
        s = z - d["middle"]
        ahead = step(s, -4, 4)
        along = np.where(s > 0, s / (d["long"] - d["middle"]), -s / (d["back"] + d["middle"]))
        n = 2.2 + (d["blunt"] - 2.2) * ahead
        a, b = (x / d["wide"]) ** n, along ** n
        flat = (a + b + 1e-9) ** (1 / n)                                    # 1 on its outline from above
        front = b / (a + b + 1e-6) * step(s, 0, 4)
        lips = d["cheek"] + (d["lips"] - d["cheek"]) * front ** 1.5
        t = np.clip(np.where(s > 0, along, 0), 0, 1)
        v = y - self.parting(z)
        tall = np.where(v > 0, d["high"] + (d["tip"] - d["high"]) * t ** 1.5, d["deep"] + (d["chin"] - d["deep"]) * t ** 1.4)
        k = np.where(v > 0, d["round"], 2.0)
        f = ((flat ** (k * lips) + (np.abs(v) / tall) ** k + 1e-9) ** (1 / k) - 1) * np.minimum(tall, 7) * .95 / lips ** .5
        # The neck.
        c, rx, rz = at(self.column, y).T
        lean = np.gradient(at(self.column, np.linspace(-32, 4, 73))[:, 0], .5)
        tilt = np.interp(y, np.linspace(-32, 4, 73), lean)
        least = np.minimum(rx, rz)
        m = (np.sqrt((x / rx) ** 2 + ((z - c) / rz) ** 2 + 1e-9) - 1) * least / np.sqrt(1 + tilt ** 2)
        over = np.maximum(y - d["dome"][0], 0) / d["dome"][1]               # it ends in a dome inside the skull
        m = np.sqrt(np.maximum(m / least + 1, 0) ** 2 + over ** 2) * least - least
        f = soft(f, m, d["nape"])
        for one in d["grow"]:
            c, size, much = one[:3]
            f = f - much * np.exp(-(((q - np.array(c, float)) / np.array(size, float)) ** 2).sum(1))
        # The eyeball in its sleeve of skin.
        e = d["eye"]
        f = soft(f, np.linalg.norm(q - self.eye, axis=1) - (self.r + e["lid"]), e["melt"])
        for pts, wide, melt in d["bars"]:                                   # ridges, folds and horns: thick lines through places
            pts, wide = np.array(pts, float), np.array(wide, float)
            b = np.full(len(q), 1e3)
            for i in range(len(pts) - 1):
                w = pts[i + 1] - pts[i]
                h = np.clip(((q - pts[i]) @ w) / (w @ w), 0, 1)
                b = np.minimum(b, np.linalg.norm(q - pts[i] - h[:, None] * w, axis=1) - (wide[i] + (wide[i + 1] - wide[i]) * h))
            f = soft(f, b, melt)
        return f

    def slope(self, p, h=.02):
        return np.stack([self.inside(p + h * np.eye(3)[k]) - self.inside(p - h * np.eye(3)[k]) for k in range(3)], 1) / (2 * h)

    def onto(self, p, turns=4, most=1.5):
        """Each place moved straight to the skin."""
        p = p.copy()
        for _ in range(turns):
            f, g = self.inside(p), self.slope(p)
            m = -f[:, None] * g / np.maximum((g * g).sum(1), .05)[:, None]
            far = np.linalg.norm(m, axis=1)
            p += m * np.minimum(1, most / np.maximum(far, 1e-9))[:, None]
        return p

    # ---- the openings ----------------------------------------------------------------------------------------
    def around(self, p):
        """Where a place is about its eye: the angle from the eye's axis, and round it (0 ahead, 90 up), in degrees."""
        v = np.c_[np.abs(p[:, 0]), p[:, 1:]] - self.eye
        far = np.linalg.norm(v, axis=1)
        v = v / np.maximum(far, 1e-9)[:, None]
        a = np.degrees(np.arccos(np.clip(v @ self.axis, -1, 1)))
        return a, np.degrees(np.arctan2(v @ self.up, v @ self.ahead)), far

    def opening(self, phi):
        """How many degrees from the eye's axis the lids part, all round."""
        e = self.d["eye"]
        a = np.radians(phi)
        y = np.sin(a)
        most = np.where(y > 0, e["wide"] - e["high"] - e["tilt"] * np.cos(a), e["wide"] - e["low"])
        k = 5.0                                                             # a round opening whose upper and lower parts are pressed flat
        lim = most / np.maximum(np.abs(y), 1e-3)
        loose = e["loose"] * (1.1 * np.sin(2 * a + .6) + .9 * np.sin(3 * a + 1.9) + .5 * np.sin(5 * a))     # skin, not a hoop
        out = (e["wide"] ** -k + lim ** -k) ** (-1 / k) + loose
        if self.clear is not None:
            far = np.interp(np.asarray(phi, float) % 360, np.arange(0, 365, 5), np.r_[self.clear, self.clear[0]])
            out = far - np.logaddexp(0, (far - out) / 2.5) * 2.5 + 2.5 * np.log(2) * np.exp(-np.maximum(far - out, 0) / 2.5)
        return out

    def rim(self, phi, r, less=0, at=None):
        """Places on the lids' edge, r centimetres from the middle of the eye."""
        a, b = np.radians(self.opening(phi) - less if at is None else np.full(len(phi), at)), np.radians(phi)
        way = np.cos(a)[:, None] * self.axis + np.sin(a)[:, None] * (np.cos(b)[:, None] * self.ahead + np.sin(b)[:, None] * self.up)
        return self.eye + way * np.reshape(r, (-1, 1))

    def foot(self, turn):
        """Where the neck ends, for angles from the nape (0) to the throat (pi)."""
        a = np.array(self.d["foot"], float)
        f = PchipInterpolator(np.radians(a[:, 0]), a[:, 1:])
        y, r = f(np.clip(turn, 0, np.pi)).T
        return np.c_[np.sin(turn) * r, y, self.d["foot_mid"] - np.cos(turn) * r]

    def lips(self, n):
        """n + 1 places from the middle of the front, along the line where the lips meet, to its corner."""
        a = np.radians(np.linspace(0, 150, 700))
        lo, hi = np.zeros(700), np.full(700, 26.0)
        for _ in range(44):
            m = (lo + hi) / 2
            z = self.d["middle"] + np.cos(a) * m
            q = np.c_[np.sin(a) * m, self.parting(z), z]
            on = self.inside(q) > 0
            hi, lo = np.where(on, m, hi), np.where(on, lo, m)
        q = q[:max(int(np.argmax(q[:, 2] < self.d["mouth"]["corner"])), 2)]
        s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]
        out = np.stack([np.interp(np.linspace(0, s[-1], n + 1), s, q[:, k]) for k in range(3)], 1)
        out[0, 0] = 0
        return out

    def nose(self):
        """The middle of a nostril on the skin, and which way it faces."""
        x, z = self.d["nose"]
        p = np.c_[np.full(400, x), np.linspace(12, -2, 400), np.full(400, z)]
        c = self.onto(p[np.argmax(self.inside(p) < 0)][None], 3)
        return c[0], unit(self.slope(c))[0]


# The three families. They are kinds of head, not ranks, trades or places.
COMMON = dict(wide=10.6, long=11.6, back=8.6, high=6.0, tip=3.7, deep=4.1, chin=2.7, blunt=2.05, lips=3.4, cheek=1.35,
              mouth=dict(corner=-2.4, arch=2.0, sag=.15, peak=-.45), eye=dict(at=(5.9, 6.3, 1.9), r=3.4), nose=(1.35, 9.6),
              bars=[([(6.5, 7.0, -1.4), (6.7, 5.2, -4.8), (4.6, 1.4, -6.6)], (.50, .50, .20), 1.3)])
BULL = dict(wide=12.2, long=10.7, back=8.8, high=5.8, tip=3.9, deep=5.4, chin=3.7, blunt=2.3, lips=3.4, cheek=1.42,
            mouth=dict(corner=-3.4, arch=1.4, sag=.15, peak=-.30), eye=dict(at=(7.0, 6.4, 1.7), r=3.5, lid=.60, melt=1.7), nose=(1.9, 8.7), nostril=(.52, .30),
            bars=[([(8.2, 7.0, -1.4), (9.2, 5.0, -4.8), (6.8, 1.2, -6.8)], (.65, .65, .35), 1.6)])
HORNED = dict(wide=15.2, long=9.8, back=9.0, high=7.3, tip=4.9, deep=6.0, chin=4.8, blunt=2.3, lips=3.2, cheek=1.45,
              mouth=dict(corner=-3.0, arch=-1.7, sag=.25, peak=.75), eye=dict(at=(7.0, 7.7, 2.8), r=2.95, lid=.62, out=42, melt=1.6), nose=(1.55, 7.9), nostril=(.50, .28))


def vary(base, **own):
    """One person's form from their kind's: what is a dict changes only what it names, "also" is added to its ridges and swellings."""
    d = dict(base)
    for k, v in own.items():
        if k == "also":                             # ridges and swellings on top of the kind's own
            for one in v:
                d[one] = list(d.get(one, [])) + list(v[one])
        elif isinstance(v, dict):
            d[k] = {**d.get(k, {}), **v}
        else:
            d[k] = v
    return d
