"""The bones of a Thoom: one lizard's head as smooth forms joined together, with wide controls for each person.

Nothing here is taken from the painted head but its proportions. A head is worked in centimetres from the middle of the
skull (x across, y up, z ahead) and is even left and right. form() gives a Form, whose inside(p) is below 0 within the
head, and lids(), mouth() and nostril() say where the openings are. thoom_mesh.py lays the shared grid over it.
"""
import numpy as np
from scipy.interpolate import PchipInterpolator


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bump(d, w):
    return np.exp(-(d / w) ** 2)


def unit(v):
    v = np.asarray(v, float)
    return v / np.linalg.norm(v, axis=-1, keepdims=True)


def soft(a, b, k):
    """The two forms as one, with the crease between them filled for about k centimetres."""
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * h * k / 6


# The woman of the painting. z: top, middle and bottom of the form there, and half its width.
BASE = dict(
    size=1.0,
    crown=[(-14, 7.0, -.5, -5.0, 7.4), (-6, 7.3, -.6, -5.6, 8.7), (-1, 7.75, -1.0, -8, 9.3), (3, 7.4, -1.4, -10.2, 8.8), (7, 6.0, -3.0, -10.6, 7.6),
           (11, 4.1, -5.6, -11.3, 6.6), (15, 2.0, -7.6, -12.7, 5.9), (19, .2, -8.4, -13.35, 5.0), (24, -1.6, -8.8, -13.6, 4.2)],
    back=(-1.5, 8.6), tip=(16.4, 5.7),          # where the rounding of each end begins, and how long it is
    jaw=[(-6, -6, -9, -11.5, 5.0), (0, -6, -10, -14.3, 6.4), (5, -6.5, -10.5, -15.2, 6.6), (10, -8, -11.5, -16.0, 6.1), (14, -9, -12.4, -16.8, 5.4),
         (18, -10, -13.2, -17.2, 4.6), (23, -10.5, -13.6, -17.2, 4.0)],
    chin=(14.2, 5.4), hinge=(2.0, 7.0),
    neck=[(4, -2.4, 5.5, 4.6), (-4, -2.4, 5.6, 4.6), (-10, -2.0, 4.7, 4.3), (-14, -1.5, 4.25, 4.2), (-18, -1.0, 4.3, 4.3), (-22, -.7, 4.5, 4.7), (-26, -.5, 4.7, 5.0), (-32, -.3, 5.0, 5.3)],
    mouth=[(23, -13.0), (21, -13.1), (18, -13.2), (15, -12.7), (12.5, -11.6), (10.6, -10.2), (9.0, -8.7), (7.8, -7.5)],
    corner=10.2,
    nostril=(1.95, -7.9, .56, .46),             # across, height, half its width and height
    eye=dict(at=(9.7, -1.7, 8.4), r=4.75, out=47, up=3, lid=.45, wide=83, high=0, low=0, tilt=0, gaze=(20, 0), iris=41),
    sack=(3.0, 1.6), join=2.6,                  # the flesh behind the eyeball: how far it reaches in, and how far the join is filled
    # Where the neck meets the collar: degrees round from the nape to the throat, height, distance from the middle of it.
    foot=((0, -18.0, 4.3), (45, -18.3, 4.4), (90, -20.3, 4.7), (125, -22.0, 4.9), (155, -24.2, 5.2), (180, -25.0, 5.6)), foot_mid=-1.2,
    shoulder=(-14.0, -16.4),                    # how high the neck proper begins, at the nape and at the throat
    # A hollow before each eye, a soft ridge above it down the snout, and the cheek under the eye.
    grow=[((5.6, -3.4, 14.2), (1.5, 2.2, 2.8), -.55), ((2.9, 1.6, 14.0), (1.1, 1.3, 4.0), .22), ((7.4, -8.0, 7.6), (1.9, 1.5, 2.6), .45), ((0, -4.5, 20.6), (2.6, 2.6, 2.2), .25)],
)


def table(rows, extra=None):
    a = np.array(sorted(rows), float)
    return PchipInterpolator(a[:, 0], a[:, 1:], extrapolate=False), a[0], a[-1]


def at(t, x):
    f, lo, hi = t
    return f(np.clip(x, lo[0], hi[0]))


def loft(p, t, back, tip, n=(2.05, 3.4), m=(2.0, 2.6), edge=(5, 12)):
    """A form given by its outline from the side and from above, rounded at both ends. n and m: how square it is above and
    below its middle, across and at the tip: a lip is an edge, a brow is round."""
    top, mid, low, wide = at(t, p[:, 2]).T
    up = p[:, 1] >= mid
    high = np.where(up, top - mid, mid - low)
    v = (p[:, 1] - mid) / high
    k = step(-v, 0, .8) * step(p[:, 2], *edge)
    n, m = n[0] + (n[1] - n[0]) * k, m[0] + (m[1] - m[0]) * k
    r = ((np.abs(p[:, 0]) / wide) ** n + np.abs(v) ** n + 1e-12) ** (1 / n)
    e = np.maximum(p[:, 2] - tip[0], 0) / tip[1] + np.maximum(back[0] - p[:, 2], 0) / back[1]
    g = (r ** m + e ** m) ** (1 / m)
    return (g - 1) * np.minimum(np.minimum(wide, high), 7.0) * .95


class Form:
    def __init__(self, **own):
        d = {**BASE, **own}
        d["eye"] = {**BASE["eye"], **own.get("eye", {})}
        self.d = d
        self.upper, self.under, self.column = table(d["crown"]), table(d["jaw"]), table(d["neck"])
        self.line = table(d["mouth"])
        e = d["eye"]
        self.eye, self.r = np.array(e["at"], float), e["r"]
        a, b = np.radians(e["out"]), np.radians(e["up"])
        self.axis = np.array([np.sin(a) * np.cos(b), np.sin(b), np.cos(a) * np.cos(b)])
        g, h = np.radians(e["gaze"][0]), np.radians(e["gaze"][1])
        self.gaze = np.array([np.sin(g) * np.cos(h), np.sin(h), np.cos(g) * np.cos(h)])
        # Round the eye: "up" as near to upright as the axis lets it, "ahead" toward the snout.
        self.up = unit(np.array([0, 1, 0]) - self.axis * self.axis[1])
        self.ahead = np.cross(self.up, self.axis) * -1
        if self.ahead[2] < 0:
            self.ahead = -self.ahead

    # ---- the solid -------------------------------------------------------------------------------------------
    def inside(self, p):
        d = self.d
        q = np.c_[np.abs(p[:, 0]), p[:, 1:]]
        f = loft(q, self.upper, d["back"], d["tip"])
        c, rx, rz = at(self.column, q[:, 1]).T
        lean = np.gradient(at(self.column, np.linspace(-32, 4, 73))[:, 0], .5)
        tilt = np.interp(q[:, 1], np.linspace(-32, 4, 73), lean)
        n = (np.sqrt((q[:, 0] / rx) ** 2 + ((q[:, 2] - c) / rz) ** 2 + 1e-9) - 1) * np.minimum(rx, rz) / np.sqrt(1 + tilt ** 2)
        over = np.maximum(q[:, 1] + 7.0, 0) / 8.0              # it ends in a dome inside the skull
        n = np.sqrt(np.maximum(n / np.minimum(rx, rz) + 1, 0) ** 2 + over ** 2) * np.minimum(rx, rz) - np.minimum(rx, rz)
        f = soft(f, n, d.get("nape", 5.0))                      # how softly the skull runs over into it
        crease = d.get("crease", (12, 5, 6.0))                 # from where to where back the jaw melts into the cheek, and how softly
        f = soft(f, loft(q, self.under, d["hinge"], d["chin"], (3.0, 2.2), (3.0, 2.0), (-20, -19)), .7 + (crease[2] - .7) * step(q[:, 2], *crease[:2]))
        # The eyeball in its sleeve of skin, and the flesh that carries it.
        e, r = self.eye, self.r + d["eye"]["lid"]
        ball = np.linalg.norm(q - e, axis=1) - r
        deep, much = d["sack"]
        s = q - (e - self.axis * deep * .5)
        along = s @ self.axis
        across = np.linalg.norm(s - along[:, None] * self.axis, axis=1)
        sack = (np.sqrt((across / (r - .1)) ** 2 + (along / (r + much)) ** 2) - 1) * (r - .1)
        # Where the lids open, the snout and the brow give way to the ball instead of swallowing it.
        v = q - e
        far = np.linalg.norm(v, axis=1)
        ahead = np.degrees(np.arccos(np.clip(v @ self.axis / np.maximum(far, 1e-9), -1, 1)))
        room = (r + .22) - far - 6 * step(ahead, 92, 118)
        f = -soft(-f, -room, 1.3)
        f = soft(f, sack, d["join"])
        f = soft(f, ball, .8)
        for one in d["grow"]:
            c, size, much = one[:3]
            f = f - much * np.exp(-(((q - np.array(c, float)) / np.array(size, float)) ** 2).sum(1))
        return f

    def slope(self, p, h=.02):
        g = np.stack([self.inside(p + h * np.eye(3)[k]) - self.inside(p - h * np.eye(3)[k]) for k in range(3)], 1) / (2 * h)
        return g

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
        """How many degrees from the eye's axis the lids part, all round. high and low bring the upper and lower lid
        over the eye, in degrees; tilt lets the upper one hang lower ahead (stern) or behind (sad)."""
        e = self.d["eye"]
        a = np.radians(phi)
        x, y = np.cos(a) * e["wide"], np.sin(a) * e["wide"]
        top = e["wide"] - e["high"] - e["tilt"] * np.cos(a)
        bottom = e["wide"] - e["low"]
        most = np.where(y > 0, top, bottom)
        # A round opening whose upper and lower parts are pressed flat.
        k = 5.0
        lim = most / np.maximum(np.abs(np.sin(a)), 1e-3)
        loose = e.get("loose", 1.0) * (1.1 * np.sin(2 * a + .6) + .9 * np.sin(3 * a + 1.9) + .5 * np.sin(5 * a))     # skin, not a hoop
        return (e["wide"] ** -k + lim ** -k) ** (-1 / k) + loose

    def rim(self, phi, r, less=0):
        """Places on the lids' edge, r centimetres from the middle of the eye."""
        a, b = np.radians(self.opening(phi) - less), np.radians(phi)
        way = np.cos(a)[:, None] * self.axis + np.sin(a)[:, None] * (np.cos(b)[:, None] * self.ahead + np.sin(b)[:, None] * self.up)
        return self.eye + way * np.reshape(r, (-1, 1))

    def foot(self, turn):
        """Where the neck ends, for angles from the nape (0) to the throat (pi)."""
        a = np.array(self.d["foot"], float)
        f = PchipInterpolator(np.radians(a[:, 0]), a[:, 1:])
        y, r = f(np.clip(turn, 0, np.pi)).T
        return np.c_[np.sin(turn) * r, y, self.d["foot_mid"] - np.cos(turn) * r]

    def parting(self, z):
        return at(self.line, z)[:, 0]

    def lips(self, n):
        """n + 1 places from the middle of the front, along the line where the lips meet, to its corner."""
        zc = self.d["corner"]
        # Out from inside the mouth, at the height of the line, to the skin.
        t = np.linspace(0, 1, 400)
        core = np.interp(t, [0, .5, 1], [self.d["tip"][0] + 1.0, self.d["tip"][0] - 1.5, zc])
        ang = np.radians(np.interp(t, [0, .5, 1], [0, 62, 90]))
        lo, hi = np.zeros(400), np.full(400, 14.0)
        for _ in range(40):
            m = (lo + hi) / 2
            z = core + np.cos(ang) * m
            q = np.c_[np.sin(ang) * m, self.parting(z), z]
            on = self.inside(q) > 0
            hi, lo = np.where(on, m, hi), np.where(on, lo, m)
        s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]
        out = np.stack([np.interp(np.linspace(0, s[-1], n + 1), s, q[:, k]) for k in range(3)], 1)
        out[0, 0] = 0
        return out

    def nose(self):
        """The middle of a nostril on the skin, and which way it faces."""
        x, y = self.d["nostril"][:2]
        lo, hi = self.d["tip"][0] - 4, self.d["tip"][0] + 14.0
        for _ in range(40):
            m = (lo + hi) / 2
            lo, hi = (lo, m) if self.inside(np.array([[x, y, m]]))[0] > 0 else (m, hi)
        c = np.array([[x, y, m]])
        return c[0], unit(self.slope(c))[0]


def vary(base, snout=1.0, droop=0.0, broad=1.0, tipped=1.0, deep=1.0, jaw=1.0, hang=0.0, chin=0.0, hump=0.0, hump_at=14.0, arch=0.0, skull=1.0, thick=1.0, flare=0.0, blunt=1.0, eye=None, **own):
    """One person's form from their body's, by plain controls. The crown's ridge never changes, so that crests fit.
        snout   how long it is; droop how far its tip hangs lower (less than 0: turned up); broad, tipped how wide it is and how
                wide at the tip; deep how high its bridge stands; hump a rise on the bridge at hump_at (less than 0: a dip); blunt
                how rounded the end is
        jaw     how deep the lower jaw is; hang how far its flesh hangs under the throat; chin how far it stands out
        arch    how far the corners of the mouth turn up; flare how far the lips stand out sideways
        skull   how wide the skull is behind the eyes; thick how thick the neck is
        eye     changes to the eye. Anything else replaces the body's own."""
    d = {**BASE, **base}
    z0 = 8.0
    far = lambda z: np.maximum(np.asarray(z, float) - z0, 0)
    go = lambda z: np.asarray(z, float) + far(z) * (snout - 1)
    low = lambda z: droop * (far(z) / 13.0) ** 1.35
    width = lambda z: 1 + (broad - 1) * step(far(z), 0, 5) + (tipped - broad) * step(far(z), 7, 14)
    top = []
    for z, t, m, b, w in d["crown"]:
        t = m + (t - m) * (1 + (deep - 1) * step(z, 8, 12)) + hump * np.exp(-((z - hump_at) / 2.8) ** 2)
        wide = w * width(z) * (1 + (skull - 1) * step(-z, -9, -3))
        top.append((float(go(z)), t - low(z), m - low(z), b - low(z), wide * (1 + flare * .1 * step(z, 9, 13))))
    under = []
    for z, t, m, b, w in d["jaw"]:
        b = m + (b - m) * jaw - hang * np.exp(-((z - 6) / 6.0) ** 2)
        under.append((float(go(z)) + chin * float(step(z, 10, 16)), t - low(z), m - low(z), b - low(z), w * width(z) * (1 + .25 * (jaw - 1))))
    ends = max(z for z, _ in d["mouth"])
    out = dict(d, crown=top, jaw=under)
    out["mouth"] = [(float(go(z)), y - low(z) + arch * float(step(-z, -(d["corner"] + 4.5), -(d["corner"] - .5)))) for z, y in d["mouth"]]
    out["corner"] = float(go(d["corner"]))
    out["tip"] = (float(go(d["tip"][0])) - (blunt - 1) * -1.0, d["tip"][1] * (.55 + .45 * snout) / blunt)
    out["chin"] = (float(go(d["chin"][0])) + chin, d["chin"][1] * (.55 + .45 * snout))
    x, y, a, b = d["nostril"]
    out["nostril"] = (x * tipped, y - low(d["tip"][0] + 4), a, b)
    # However thick the neck is, it ends in the same collar.
    fat = lambda y: 1 + (thick - 1) * float(step(y, d["shoulder"][1] - 1.5, d["shoulder"][0] + 1))
    out["neck"] = [(y, c, rx * fat(y), rz * (1 + (fat(y) - 1) * .8)) for y, c, rx, rz in d["neck"]]
    out["grow"] = [((x * (width(z) if z > 9 else 1), y - low(z), float(go(z))), s, h) for (x, y, z), s, h in d["grow"]]
    out["eye"] = {**d["eye"], **(eye or {})}
    more = own.pop("grow", [])
    out.update(own)
    out["grow"] = out["grow"] + list(more)
    for k in ("foot", "foot_mid"):               # where the neck ends is the body's to say (thoom_build.py form_of)
        out.pop(k, None)
    return out
