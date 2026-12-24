"""Makes a person out of the Fen's shared head (fen_form.py): wide moves of its bones, each written in centimetres on the
shared head, so that every face keeps the same picture layout and lids, lips and nostrils stay clean.

A shape is a list of moves, done in order. Each names a place on the left half; the right half does the same, mirrored.
    ("move", at, reach, (out, up, ahead))         carries what is near `at` along; reach may be one number or three
    ("grow", at, reach, (wide, tall, deep))       makes it larger by that share (.1 is a tenth) about `at`
    ("line", points, reach, much)                 raises, or with less than 0 presses in, the skin along a line
    ("skull", (wide, tall, deep))                 the whole braincase, about its middle, without the face
    ("neck", much)                                thicker or thinner
    ("ear", dict)                                 long, wide: larger by that share; out, ahead: leaning, in degrees;
                                                  twist: opening to the side; bend: the tip curls out; round: a blunter tip;
                                                  apart, up, back: moved along the skull, centimetres
    ("one", side, move)                           any of these on one side only: 1 the left, -1 the right
    ("bent", ((height, reach), ...), (out, ...))  pushes the bridge of the nose to one side at each height: broken, and set by nobody
    ("nick", side, how far up the ear, which edge (-1 inner, 1 outer), how wide, how deep)
    ("fold", side, how far up, degrees)           the tip of one ear hangs over
"""
import numpy as np

import fen_form as A
from fen_form import step


def near(c, at, reach, side=0):
    """How much a place takes part: 1 at `at`, fading out. Both halves, unless one side is named."""
    at, reach = np.array(at, float), np.broadcast_to(np.array(reach, float), 3)
    def one(s):
        q = (c - at * [s, 1, 1]) / reach
        return np.exp(-(q ** 2).sum(1))
    if side:
        return one(side)
    if at[0] == 0:
        return one(1)
    a, b = one(1), one(-1)
    return a + b - a * b


def frame():
    """The left ear: the middle of its foot, across to the outer edge, up to the tip, and the way it opens."""
    a, b = A.EAR_IN, A.EAR_OUT
    mid = (a + b) / 2
    w = (b - a) / np.linalg.norm(b - a)
    up = A.EAR_TIP - mid
    up = up - (up @ w) * w
    tall = np.linalg.norm(up)
    up = up / tall
    n = np.cross(w, up)
    return mid, w, up, n * np.sign(n[2]), tall


def spin(v, axis, angle):
    """Turns v about an axis by an angle for each row."""
    axis = np.asarray(axis, float)
    ca, sa = np.cos(angle)[:, None], np.sin(angle)[:, None]
    return v * ca + np.cross(axis, v) * sa + np.outer(v @ axis, axis) * (1 - ca)


class Head:
    """Places on the shared head, and where each of them is on this person."""
    def __init__(self, c, ear, normal=None):
        """ear: how much each place belongs to an ear, 0 to 1."""
        self.c, self.p, self.ear, self.n = c, c.copy(), ear, normal
        self.side = np.where(c[:, 0] < 0, -1., 1.)
        _, self.at, self.s, _ = A.sheet(c)

    def do(self, moves, side=0):
        for m in moves:
            getattr(self, m[0])(*m[1:], side=side) if m[0] not in ("one", "nick", "fold", "bent") else getattr(self, m[0])(*m[1:])
        return self

    def one(self, side, move):
        self.do([move], side)

    def _out(self, way, side):
        """`out` is away from the middle on both sides."""
        w = np.broadcast_to(np.array(way, float), (len(self.c), 3)).copy()
        # The middle line itself goes nowhere sideways, or the chin would get a kink.
        w[:, 0] *= side if side else np.sign(self.c[:, 0]) * step(np.abs(self.c[:, 0]), .0, 1.5)
        return w

    def move(self, at, reach, way, side=0):
        self.p += near(self.c, at, reach, side)[:, None] * self._out(way, side)

    def grow(self, at, reach, much, side=0):
        w = near(self.c, at, reach, side)
        d = self.p - self._where(at)                                      # about where that place is now, not where it was
        if at[0] < 2.5 and not side:
            d[:, 0] = self.p[:, 0]                                        # near the middle it widens from the middle, or the two sides would part
        else:
            d[:, 0] *= step(np.abs(self.c[:, 0]), .0, 1.2)
        self.p += w[:, None] * d * np.array(much, float)

    def _where(self, at):
        out = np.empty_like(self.p)
        for s in (1, -1):
            q = np.array(at, float) * [s, 1, 1]
            i = np.argsort(((self.c - q) ** 2).sum(1))[:24]
            out[self.side == s] = q + (self.p[i] - self.c[i]).mean(0)
        return out

    def line(self, points, reach, much, side=0):
        from scipy.spatial import cKDTree
        q = np.array(points, float)
        t = np.linspace(0, len(q) - 1, 40 * len(q))
        q = np.stack([np.interp(t, np.arange(len(q)), q[:, k]) for k in range(q.shape[1])], 1)
        share = q[:, 3] if q.shape[1] > 3 else np.ones(len(q))
        d, i = cKDTree(q[:, :3]).query(np.c_[np.abs(self.c[:, 0]), self.c[:, 1:]] if not side else self.c * [side, 1, 1], workers=-1)
        go = np.array([0, 0, 1.]) * .35 + self.n                          # the walls of lids and lips go with the skin about them
        self.p += go / np.linalg.norm(go, axis=1)[:, None] * (np.exp(-(d / reach) ** 2) * share[i] * much)[:, None] * (1 - self.ear)[:, None] * (np.abs(self.n).sum(1) > 0)[:, None]        # an eyeball has no skin (no normal) and stays

    def skull(self, much, side=0):
        w = step(self.c[:, 2], 1.5, -6) * step(self.c[:, 1], -9.5, -3)
        mid = np.array([0, 0, -7.5])
        # The ears go along with it whole.
        root = np.array([5.4, 4.4, -8.1])
        with_ = (root - mid) * np.array(much, float)
        go = (self.c - mid) * np.array(much, float) * w[:, None]
        self.p += go * (1 - self.ear)[:, None] + self.ear[:, None] * with_ * np.c_[self.side, np.ones((len(self.c), 2))]

    def neck(self, much, side=0):
        w = step(self.c[:, 1], -7.5, -11.5)
        self.p[:, [0, 2]] += (self.p[:, [0, 2]] - [0, -9.1]) * much * w[:, None]

    def ear_(self, side):
        return self.ear * (1. if not side else self.side == side)

    def ears(self, side=0, long=0, wide=0, out=0, ahead=0, twist=0, bend=0, round=0, apart=0, up=0, back=0, tuft=0):
        mid, w, u, n, tall = frame()
        mirror = np.c_[self.side, np.ones((len(self.c), 2))]
        # The foot goes half the way, as the skull beside it does; the rest comes in gently, or the foot would crease.
        k = np.where(self.ear > .54, .55 + .45 * step(self.at, -.12, .40), self.ear) * (1. if not side else self.side == side)
        q = self.c * mirror - mid
        x, h, d = q @ w, q @ u, q @ n
        a = np.clip(h / tall, 0, 1.05)
        if round:
            # The leaf fills out towards a round top: how wide it is, and how wide it should be, at each height.
            up_ = [0, .25, .4, .55, .7, .82, .91, .965, 1.05]
            is_, be = np.interp(a, up_, [1, .91, .79, .64, .46, .30, .18, .12, .05]), np.interp(a, up_, [1, .97, .92, .83, .71, .57, .42, .28, .08])
            x = x + np.clip(self.s, -1.1, 1.1) * (be - is_) * round * np.linalg.norm(A.EAR_OUT - A.EAR_IN) / 2
            h = h - round * tall * .10 * step(a, .5, 1.0)
        leaf = np.where(self.ear > .54, step(self.at, .0, .42), 0)        # it grows from its foot up: a foot that grew would stand round it as a cuff
        h, x = h * (1 + long * leaf), x * (1 + wide * leaf)
        d = d * (1 + .5 * wide * leaf)
        v = np.outer(x, w) + np.outer(h, u) + np.outer(d, n)
        v = spin(v, u, np.full(len(v), np.radians(twist)))
        v = spin(v, [0, 0, 1], -np.radians(out) * np.ones(len(v)))
        v = spin(v, [1, 0, 0], np.radians(ahead) * np.ones(len(v)))
        v = spin(v, [0, 0, 1], -np.radians(bend) * step(a, .3, 1))
        v = v + np.array([apart, up, -back])
        old = q
        self.p += ((v - old) * mirror) * k[:, None]

    def bent(self, places, out):
        for (y, r), x in zip(places, out):
            self.p[:, 0] += np.exp(-(self.c[:, 0] / 1.9) ** 2 - ((self.c[:, 1] - y) / (r / 2)) ** 2) * step(self.c[:, 2], .5, 2.2) * x

    def nick(self, side, up, edge, wide, deep):
        """A bite out of the rim of an ear."""
        mid, w, u, n, tall = frame()
        mirror = np.array([side, 1, 1.])
        a = step(1 - np.abs(self.at - up) / (wide / tall), 0, 1)
        rim = step(self.s * edge, .25, 1.0) * self.ear * (self.side == side)
        self.p -= (a * rim * deep * edge)[:, None] * (w * mirror)

    def fold(self, side, up, angle):
        """The tip hangs over, ahead and out."""
        mid, w, u, n, tall = frame()
        mirror = np.array([side, 1, 1.])
        on = self.ear * (self.side == side)
        hinge = (self.p * on[:, None] * (np.abs(self.at - up) < .03)[:, None]).sum(0) / max((on * (np.abs(self.at - up) < .03)).sum(), 1e-6)
        a = np.radians(angle) * step(self.at, up - .16, up + .20)
        v = spin((self.p - hinge) * mirror, w, a) * mirror + hinge
        self.p += (v - self.p) * on[:, None]


# "ear" reads better in a list of moves than the method's own name, which the array of shares has.
def _ear(self, how, side=0):
    self.ears(side=side, **how)


def shaped(c, ear, normal, moves):
    """The person's places for the shared head's places c."""
    h = Head(c, ear, normal)
    for m in moves:
        if m[0] == "ear":
            _ear(h, m[1])
        elif m[0] == "one" and m[2][0] == "ear":
            _ear(h, m[2][1], m[1])
        else:
            h.do([m])
    return h.p
