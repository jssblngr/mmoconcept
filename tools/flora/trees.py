"""Grows the trees, dead wood and standing plants of the wild woods into
game/art/props/{trees,wood,plants,rocks}/*.glb. Each tree holds two meshes: Near,
two to four thousand triangles, and Far, about three hundred, which the game
swaps in with distance (game/world/foliage.gd).

    python tools/flora/trees.py [name ...]

Feet stand where the old models' feet stood (FEET), so footprints, paths and
everything baked into the tiles stay as they were.
"""
import math
import pathlib
import sys

import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).parent))
from grow import Mesh, cross_to, unit, write  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "game/art/props"
UP = np.array([0., 1., 0.])

OAK, BIRCH, PINE, SPRUCE, WILLOW, GREY = range(6)      # bark strips
# Sprays on the sheet, (column, row).
OAK_A, OAK_B, BIRCH_A, BIRCH_B, ALDER = [(c, 0) for c in range(5)]
BOUGH_A, BOUGH_B, TUFT_A, TUFT_B, WITHY = [(c, 1) for c in range(5)]
FAR_OAK, FAR_BIRCH, FAR_ALDER, FAR_WILLOW = [(c, 2) for c in range(4)]
BRACKEN, BRACKEN_DRY, BRAMBLE, TURNED = [(c, 3) for c in range(4)]


def arc(start, heading, length, steps, r, lift=.0, wander=.12, sag=0.):
    """A limb: from `start` along `heading`, bending up by `lift` and
    wandering, as a list of points."""
    pts, d = [np.asarray(start, float)], unit(heading)
    for k in range(steps):
        d = unit(d + UP * (lift - sag * k / steps) / steps + r.normal(0, wander, 3))
        pts.append(pts[-1] + d * length / steps)
    return pts


def taper(a, b, n, power=1.):
    return [a + (b - a) * (k / (n - 1)) ** power for k in range(n)]


class Crown:
    """Masses of leaves, each a ball of cards, around the limbs' ends."""

    def __init__(self, balls, centre, reach, low, high):
        self.balls, self.centre, self.reach, self.low, self.high = balls, np.asarray(centre, float), reach, low, high

    def light(self, at, out):
        h = (at[1] - self.low) / max(self.high - self.low, .1)
        d = np.linalg.norm((at - self.centre) * [1, .8, 1]) / self.reach
        return .16 + .34 * min(max(h, 0), 1) + .20 * min(d, 1) + .30 * (.5 + .5 * out[1])

    def near(self, m, r, cells, count, size, radial=.35, droop=0., bend=0., wide=1.):
        total = sum(b[1] ** 2 for b in self.balls)
        for at, big in self.balls:
            for k in range(max(int(count * big * big / total), 3)):
                # Evenly round the ball, thinner underneath.
                y = 1 - 2 * (k + .5) / max(int(count * big * big / total), 3)
                y = y * .9 + .1
                a = k * 2.39996 + r.uniform(-.4, .4)
                q = math.sqrt(max(1 - y * y, 0))
                out = np.array([math.cos(a) * q, y, math.sin(a) * q])
                out = unit(out + r.normal(0, .16, 3))
                tall = size * r.uniform(.78, 1.2) * (.7 + .3 * big)
                rise = unit(UP - out * np.dot(UP, out) + r.normal(0, .45, 3)) if abs(out[1]) < .9 else unit(r.normal(0, 1, 3) * [1, .1, 1])
                rise = unit(rise * (1 - 2 * droop))
                if r.random() < radial:
                    along = unit(out + rise * .5)
                    foot = at + out * big * .45
                else:
                    along = unit(rise + out * .45)
                    foot = at + out * big * r.uniform(.72, 1.) - along * tall * .42
                across = unit(np.cross(along, out) + r.normal(0, .25, 3))
                across = unit(across - along * np.dot(across, along))
                mid = foot + along * tall * .5
                normal = unit(out * .55 + unit(mid - self.centre) * .45 + UP * .60)
                m.card(foot, along, across, tall, tall * wide * r.uniform(.9, 1.1), cells[r.integers(len(cells))], normal,
                       self.light(mid, out), .55 + .45 * min(max((mid[1] - self.low) / (self.high - self.low), 0), 1), r.random(),
                       bend * r.uniform(.4, 1.2), r.random() < .5)

    def far(self, m, r, cells, each, size):
        for at, big in self.balls:
            for k in range(each):
                a = math.tau * (k + r.random() * .6) / each
                y = [.15, .75, -.1, .5][k % 4]
                out = unit([math.cos(a) * math.sqrt(1 - y * y), y, math.sin(a) * math.sqrt(1 - y * y)])
                tall = big * size
                across = cross_to(out)
                along = unit(np.cross(out, across))
                along = unit((along if along[1] >= 0 else -along) + across * r.uniform(-.6, .6))
                across = unit(np.cross(along, out))
                mid = at + out * big * r.uniform(.35, .75)
                normal = unit(out * .55 + unit(mid - self.centre) * .45 + UP * .60)
                m.card(mid - along * tall * .5, along, across, tall, tall, cells[r.integers(len(cells))], normal, self.light(mid, out), .8, r.random(), 0., r.random() < .5)


def broad(seed, foot=(0., 0.), tall=9.5, reach=4.4, stem=.36, fork=2.4, limbs=6, strip=OAK, cells=(OAK_A, OAK_B), far=FAR_OAK,
          count=1150, size=1.2, ball=1.35, subs=3, lean=.0, gnarl=.13, rise=.75, crown_low=.30, stems=1, moss=.8, droop=0., bend=0., flare=.9,
          top=True, far_each=4):
    """A broadleaf tree. Returns (near, far)."""
    r = np.random.default_rng(seed)
    near, away = Mesh(), Mesh()
    balls = []
    base = np.array([foot[0], 0., foot[1]])
    low = tall * crown_low
    centre = base + [0, (low + tall) / 2, 0]
    for s in range(stems):
        spin = r.uniform(0, math.tau) + math.tau * s / stems
        part = 1. if stems == 1 else .72
        out = np.array([math.cos(spin), 0, math.sin(spin)])
        start = base + out * (stem * .9 if stems > 1 else 0)
        trunk = arc(start - UP * .25, UP + out * (lean + (.20 if stems > 1 else 0)), fork + .25, 5, r, .25, gnarl * .5)
        wide = taper(stem * part, stem * part * .70, 6, .8)
        near.tube(trunk, wide, strip, 9, moss=moss, flare=(5, flare, .9), cap=False)
        away.tube([trunk[0], trunk[3], trunk[-1]], [wide[0] * 1.15, wide[3], wide[-1]], strip, 5, moss=moss, cap=False)
        count_here = max(limbs // stems, 2)
        for k in range(count_here + (1 if top else 0)):
            upright = k == count_here
            a = spin + math.tau * (k + r.uniform(-.25, .25)) / count_here
            side = np.array([math.cos(a), 0, math.sin(a)])
            goal_y = tall - ball * .9 if upright else low + (tall - low) * r.uniform(.12, .74)
            goal_r = reach * r.uniform(.05, .2) if upright else (reach - ball * .75) * math.sqrt(max(1 - ((goal_y - low) / (tall - low) - .38) ** 2 * 2.0, .12)) * r.uniform(.88, 1.05)
            goal = base + side * goal_r + UP * goal_y
            begin = trunk[-1] if upright else trunk[-1 - (k % 2)] + (trunk[-1] - trunk[-2]) * r.uniform(-.2, .3) * (k % 2 == 0)
            span = goal - begin
            length = np.linalg.norm(span)
            limb = arc(begin, unit(span) - UP * rise * .35, length, 5, r, rise * .7, gnarl)
            limb = [q + (goal - limb[-1]) * (i / 5) ** 1.5 for i, q in enumerate(limb)]
            thick = stem * part * (.62 if upright else .5)
            near.tube(limb, taper(thick, .045, 6, .8), strip, 6, moss=moss * .6, sway=(.05, .45), cap=False)
            away.tube([limb[0], limb[3], limb[-1]], [thick, thick * .5, .04], strip, 3, sway=(.05, .4), cap=False)
            balls.append((limb[-1], ball * r.uniform(.92, 1.15)))
            if upright:                                 # no bare stem under the topmost leaves
                balls.extend([(limb[4], ball * .98), (limb[3], ball * 1.02)])
            for j in range(subs):
                t = r.uniform(.42, .92)
                at = limb[int(t * 5)] + (limb[min(int(t * 5) + 1, 5)] - limb[int(t * 5)]) * (t * 5 % 1)
                b = a + r.choice([-1, 1]) * r.uniform(.5, 1.25) + (r.uniform(0, math.tau) if upright else 0)
                way = unit([math.cos(b), r.uniform(-.05, .75), math.sin(b)])
                twig = arc(at, way, reach * r.uniform(.24, .40), 3, r, .3, gnarl)
                near.tube(twig, taper(thick * .42, .025, 4), strip, 4, sway=(.3, .6), cap=False)
                balls.append((twig[-1], ball * r.uniform(.62, .92)))
    # Keep leaves off the ground and inside the height.
    balls = [(np.array([q[0], min(max(q[1], low + b * .55), tall - b * .75), q[2]]), b) for q, b in balls]
    crown = Crown(balls, centre, reach, low - ball * .5, tall)
    crown.near(near, r, list(cells), count, size, droop=droop, bend=bend)
    crown.far(away, r, [far, far] + list(cells), far_each if len(balls) * far_each < 130 else 4, 1.95)
    return near, away


def spruce(seed, foot=(0., 0.), tall=9., reach=2.4, stem=.24, low=.55, step=.40, around=7, strip=SPRUCE, ragged=.12, lean=.02, gap=0.):
    """A spruce: whorls of boughs, drooping and shorter toward the top."""
    r = np.random.default_rng(seed)
    near, away = Mesh(), Mesh()
    base = np.array([foot[0], 0., foot[1]])
    tilt = r.uniform(0, math.tau)
    top = base + [math.cos(tilt) * lean * tall, tall * .985, math.sin(tilt) * lean * tall]

    def axis(y):
        return base + (top - base) * (y / top[1])
    trunk = [axis(tall * f) for f in (-.02, .06, .25, .5, .75, .97)]
    near.tube(trunk, [stem, stem * .84, stem * .7, stem * .5, stem * .28, .02], strip, 8, moss=.7, flare=(5, .7, .6), sway=(0., .25), cap=False)
    away.tube([trunk[0], trunk[2], trunk[-1]], [stem, stem * .7, .02], strip, 4, sway=(0., .25), cap=False)

    def sweep(m, step, around, wide, cells, rough):
        y, turn = low, r.uniform(0, 9)
        while y < tall * .965:
            f = (y - low) / (tall - low)
            span = reach * ((1 - f) ** .82 * .94 + .06) * (1 - .30 * max(.10 - f, 0) / .10)
            n = max(int(round(around * (.55 + .45 * (1 - f)))), 4)
            for k in range(n):
                if r.random() < gap * (1 - f):
                    continue
                a = turn + math.tau * (k + r.uniform(-.22, .22)) / n
                long = span * r.uniform(1 - ragged * 1.6, 1 + ragged)
                pitch = .30 * f - .04 + r.normal(0, .06)
                way = np.array([math.cos(a), pitch, math.sin(a)])
                at = axis(y + r.uniform(-.4, .4) * step)
                sky = .30 + .45 * f + .22 * r.random()
                m.roof(at, way, long, max(long * wide, .34), cells[r.integers(len(cells))], sky, .25 + .6 * f, r.random(),
                       .26 * (1 - f) + .05, .20 + .06 * r.random())
            y += step * (.62 + .38 * (1 - f)) * rough
            turn += 2.4
    sweep(near, step, around, .74, [BOUGH_A, BOUGH_B], 1.)
    # A leader of upright sprays closes the tip.
    for k in range(5):
        a = math.tau * k / 5
        near.card(axis(tall * .90), UP + np.array([math.cos(a), 0, math.sin(a)]) * .22, cross_to(UP, [math.cos(a), 0, math.sin(a)]), tall * .10 + .15, .42, BOUGH_A, unit(UP + [math.cos(a), 0, math.sin(a)]), 1., .9, r.random())
    sweep(away, tall / 14, 6, 1.0, [BOUGH_A], 1.05)
    away.card(axis(tall * .84), UP, (1, 0, 0), tall * .16, .9, BOUGH_A, UP, 1., .9, .5)
    away.card(axis(tall * .84), UP, (0, 0, 1), tall * .16, .9, BOUGH_A, UP, 1., .9, .5)
    return near, away


def pine(seed, foot=(0., 0.), tall=14., reach=3.0, stem=.30, bare=.56, limbs=15, count=950, lean=.03, stubs=7):
    """A tall pine: a bare warm trunk and a broken, layered crown."""
    r = np.random.default_rng(seed)
    near, away = Mesh(), Mesh()
    base = np.array([foot[0], 0., foot[1]])
    tilt = r.uniform(0, math.tau)
    trunk = arc(base - UP * .3, UP + np.array([math.cos(tilt), 0, math.sin(tilt)]) * lean, tall * .95 + .3, 9, r, .02, .025)
    wide = taper(stem, .05, 10, .9)
    near.tube(trunk, wide, PINE, 8, moss=.35, flare=(5, .6, .7), sway=(0., .5), cap=False)
    away.tube([trunk[0], trunk[4], trunk[-1]], [stem, wide[4], .05], PINE, 4, sway=(0., .5), cap=False)

    def spot(y):
        t = min(max((y + .3) / (tall * .95 + .3), 0), .999) * 9
        return trunk[int(t)] + (trunk[int(t) + 1] - trunk[int(t)]) * (t % 1)
    for k in range(stubs):      # snapped dead limbs under the crown
        y = tall * r.uniform(.22, bare)
        a = r.uniform(0, math.tau)
        near.tube(arc(spot(y), [math.cos(a), .1, math.sin(a)], r.uniform(.3, .9), 2, r, 0, .1), [.045, .035, .012], GREY, 4, cap=False)
    balls = []
    for k in range(limbs):
        f = (k + .5) / limbs
        y = tall * (bare + (.94 - bare) * f)
        a = k * 2.4 + r.uniform(-.4, .4)
        span = reach * (1 - .62 * f ** 1.6) * r.uniform(.62, 1.05)
        way = np.array([math.cos(a), .10 + .30 * f, math.sin(a)])
        limb = arc(spot(y), way, span, 4, r, .35, .10)
        near.tube(limb, taper(.085 * (1 - f * .5), .02, 5), PINE, 5, sway=(.3, .7), cap=False)
        if k % 2 == 0:
            away.tube([limb[0], limb[-1]], [.08, .02], PINE, 3, sway=(.3, .7), cap=False)
        balls.append((limb[-1] + UP * .12, .82 * r.uniform(.85, 1.2) * (1 - .25 * f)))
        balls.append((limb[2] + UP * .10 + r.normal(0, .25, 3), .60 * r.uniform(.8, 1.1)))
    balls.append((trunk[-1] + UP * .1, .85))
    balls.append((spot(tall * .88) + UP * .1, .9))
    flat = [(q, b) for q, b in balls]
    low = tall * bare - .8
    crown = Crown(flat, base + UP * (tall * (bare + 1) / 2), reach, low, tall)
    crown.near(near, r, [TUFT_A, TUFT_B], count, .95, radial=.6)
    crown.far(away, r, [TUFT_A, TUFT_B], 4, 2.0)
    return near, away


def willow(seed, foot=(0., 0.), tall=7.6, reach=4.0, stem=.48):
    r = np.random.default_rng(seed)
    near, away = broad(seed, foot, tall, reach * .82, stem, 1.7, 6, WILLOW, (FAR_WILLOW,), FAR_WILLOW, 420, 1.35, 1.25, 2, .10, .16, .9, .42, moss=1., flare=1.1)
    base = np.array([foot[0], 0., foot[1]])
    for m, n, size in ((near, 250, 1.), (away, 34, 1.9)):
        for k in range(n):
            a = k * 2.39996 + r.uniform(-.3, .3)
            f = math.sqrt((k + .5) / n)
            d = reach * (.35 + .60 * f) * r.uniform(.90, 1.06)
            top = tall * (.80 - .32 * (d / reach) ** 2) + r.normal(0, .3)
            long = min(r.uniform(1.8, 3.2) * (.75 + .5 * d / reach), top - .5)
            out = np.array([math.cos(a), 0, math.sin(a)])
            at = base + out * d + UP * top
            m.card(at, -UP + out * .10, cross_to(UP, out), long, .85 * size, WITHY, unit(out * .8 + UP * .5), .45 + .4 * (d / reach) + .1 * r.random(), .9, r.random(), 0., r.random() < .5)
    return near, away


def snag(seed, tall=7., stem=.30, limbs=5, lean=.06, twig=True, broken=True):
    r = np.random.default_rng(seed)
    near, away = Mesh(), Mesh()
    a0 = r.uniform(0, math.tau)
    trunk = arc(-UP * .3, UP + np.array([math.cos(a0), 0, math.sin(a0)]) * lean, tall + .3, 7, r, 0., .05)
    wide = taper(stem, stem * (.45 if broken else .1), 8, .9)
    near.tube(trunk, wide, GREY, 9, moss=.9, flare=(5, 1.0, .9), cap=broken)
    away.tube([trunk[0], trunk[4], trunk[-1]], [stem * 1.1, wide[4], wide[-1]], GREY, 5, moss=.9)
    if broken:                  # splinters where the top came away
        for k in range(6):
            a = math.tau * k / 6 + r.uniform(-.3, .3)
            at = trunk[-1] + np.array([math.cos(a), 0, math.sin(a)]) * wide[-1] * .7
            near.tube([at - UP * .1, at + UP * r.uniform(.15, .7) + np.array([math.cos(a), 0, math.sin(a)]) * .05], [wide[-1] * .38, .008], GREY, 4, cap=False)
    for k in range(limbs):
        f = .38 + .55 * k / limbs
        at = trunk[int(f * 7)]
        a = k * 2.4 + r.uniform(-.4, .4)
        long = tall * r.uniform(.16, .34)
        limb = arc(at, [math.cos(a), r.uniform(.1, .7), math.sin(a)], long, 4, r, .4, .22)
        near.tube(limb, taper(wide[int(f * 7)] * .5, .02, 5), GREY, 5, moss=.3, sway=(0, .12), cap=False)
        away.tube([limb[0], limb[-1]], [wide[int(f * 7)] * .45, .02], GREY, 3, cap=False)
        for j in range(4):
            twig_ = arc(limb[1 + j], [math.cos(a + (.9 if j % 2 else -.9)), .5, math.sin(a + (.9 if j % 2 else -.9))], long * r.uniform(.35, .6), 3, r, .3, .2)
            near.tube(twig_, [.035, .025, .015, .008], GREY, 4, sway=(0, .15), cap=False)
            for s in range(3 if twig else 0):
                way = r.normal(0, .6, 3) + UP * .5 + unit(twig_[-1] - twig_[0])
                near.tube([twig_[1 + s % 3], twig_[1 + s % 3] + unit(way) * r.uniform(.25, .55)], [.013, .005], GREY, 3, sway=(.1, .25), cap=False)
    return near, away


def log(seed, long=3.6, thick=.36, stubs=3, strip=OAK, ferns=0):
    """A fallen trunk half taken by moss, lying along x."""
    r = np.random.default_rng(seed)
    m = Mesh()
    n = 9
    pts = [np.array([(k / (n - 1) - .5) * long, thick * .78 + .05 * math.sin(k * .9 + seed), .10 * math.sin(k * .7)]) for k in range(n)]
    wide = [thick * (1.10 - .28 * k / (n - 1)) * r.uniform(.94, 1.06) for k in range(n)]
    m.tube(pts, wide, strip, 12, moss=1.15)
    end = pts[0] - np.array([.03, 0, 0])
    u = 5.5 * 128 / 2048
    m.add([end] + [pts[0] + np.array([0, math.cos(math.tau * s / 12), math.sin(math.tau * s / 12)]) * wide[0] for s in range(13)], [(-1, 0, 0)] * 14,
          [(u, .3)] + [(u + .026 * math.cos(math.tau * s / 12), .3 + .05 * math.sin(math.tau * s / 12)) for s in range(13)], [(.55, 0, .5, .2)] + [(.9, 0, .5, .3)] * 13,
          [k for s in range(12) for k in (0, s + 2, s + 1)])
    for k in range(stubs):
        at = pts[2 + 2 * k]
        a = r.uniform(.3, 2.6)
        way = unit([r.uniform(-.2, .7), math.sin(a), math.cos(a)])
        m.tube(arc(at + way * thick * .6, way, r.uniform(.35, .9), 3, r, .1, .15), [.10, .08, .06, .035], strip, 6, moss=.7)
    for k in range(ferns):
        x = r.uniform(-.45, .45) * long
        side = r.choice([-1, 1])
        for j in range(5):
            a = r.uniform(-1.1, 1.1) + (math.pi / 2 if side > 0 else -math.pi / 2)
            way = unit([math.cos(a), 1.0, math.sin(a)])
            m.card([x, .02, side * thick * 1.02], way, cross_to(way), .62, .40, BRACKEN, UP, .8, .35, r.random(), .28)
    return m


def stump(seed, tall=.62, thick=.40):
    r = np.random.default_rng(seed)
    m = Mesh()
    pts = [np.array([0., y, 0.]) for y in (-.2, .05, .22, .42, tall)]
    m.tube(pts, [thick, thick, thick * .9, thick * .86, thick * .88], OAK, 14, moss=1.2, flare=(6, 1.25, .62))
    for k in range(5):          # a splintered edge, higher on one side
        a = .6 + k * .32
        at = np.array([math.cos(a), 0, math.sin(a)]) * thick * .74 + UP * (tall - .08)
        m.tube([at, at + UP * r.uniform(.12, .34)], [.075, .01], GREY, 4, moss=.4, cap=False)
    for k in range(7):          # sprouts round the foot
        a = r.uniform(0, math.tau)
        out = np.array([math.cos(a), 0, math.sin(a)])
        m.card(out * thick * 1.25, UP + out * .7, cross_to(UP, out), .46, .32, BRACKEN if k % 3 else ALDER, UP, .8, .35, r.random(), .2)
    return m


def bracken(seed, fronds=15, tall=1.25):
    r = np.random.default_rng(seed)
    m = Mesh()
    for k in range(fronds):
        a = k * 2.4 + r.uniform(-.3, .3)
        out = np.array([math.cos(a), 0, math.sin(a)])
        f = (k + .5) / fronds
        at = out * .42 * math.sqrt(f) + r.normal(0, .05, 3) * [1, 0, 1]
        way = unit(UP * (1.35 - .75 * f) + out * (.35 + .6 * f))
        m.card(at, way, cross_to(way, (0, 1, 0)), tall * r.uniform(.8, 1.1), tall * .66, BRACKEN_DRY if r.random() < .16 else BRACKEN, unit(UP + out * .35), .5 + .5 * f, .6, r.random(), .30 + .15 * f)
    return m


def bramble(seed, canes=9):
    r = np.random.default_rng(seed)
    m = Mesh()
    for k in range(canes):
        a = k * 2.4 + r.uniform(-.3, .3)
        out = np.array([math.cos(a), 0, math.sin(a)])
        limb = arc(out * .1, UP * 1.9 + out, r.uniform(.8, 1.25), 5, r, -1.5, .10)
        limb = [np.array([q[0], max(q[1], .05), q[2]]) for q in limb]
        m.tube(limb, [.022, .02, .017, .014, .010, .006], WILLOW, 3, sway=(.1, .5), cap=False)
        for q in limb[1:]:
            for j in range(3):
                b = r.uniform(0, math.tau)
                way = unit([math.cos(b), .5, math.sin(b)])
                m.card(q - way * .12, way, cross_to(way, (0, 1, 0)), .52, .52, BRAMBLE, unit(UP + out * .4), .45 + .5 * min(q[1], 1), .5, r.random(), .15, r.random() < .5)
    return m


def low_plant(cards, seed, count, wide, spread, tall=1., tilt=.35, fall=0.):
    """A standing clump of cards from the undergrowth sheet, leaning outward."""
    r = np.random.default_rng(seed)
    m = Mesh()
    for k in range(count):
        a = k * 2.39996 + r.uniform(-.3, .3)
        f = math.sqrt((k + .3) / count)
        out = np.array([math.cos(a), 0, math.sin(a)])
        size = wide * r.uniform(.82, 1.15) * (1 - fall * f)
        way = unit(UP + out * tilt * f + r.normal(0, .07, 3))
        turn = a + math.pi / 2 + r.uniform(-.8, .8)
        m.card(out * spread * f - UP * .03, way, [math.cos(turn), 0, math.sin(turn)], size * tall, size, cards[k % len(cards)], unit(UP + out * .3), .62 + .38 * f, .55, r.random(), 0., r.random() < .5, sheet=(0, 0))
    return m


def bush(seed, foot, tall=1.25, wide=.62, count=130, cells=(BRAMBLE, ALDER, OAK_B)):
    """A knot of hazel and thorn: a few stems and a rounded coat of sprays."""
    r = np.random.default_rng(seed)
    m = Mesh()
    base = np.array([foot[0], 0., foot[1]])
    for k in range(6):
        a = k * 2.4
        limb = arc(base + UP * -.05, UP * 1.3 + np.array([math.cos(a), 0, math.sin(a)]) * .8, tall * .8, 3, r, .3, .12)
        m.tube(limb, [.035, .028, .018, .008], WILLOW, 4, sway=(0, .4), cap=False)
    balls = [(base + UP * tall * .55, wide * .82)]
    for k in range(5):
        a = k * 2.4 + .5
        balls.append((base + np.array([math.cos(a) * wide * .62, tall * r.uniform(.30, .62), math.sin(a) * wide * .62]), wide * r.uniform(.42, .60)))
    Crown(balls, base + UP * tall * .4, wide * 1.2, .0, tall).near(m, r, list(cells), count, .62)
    return m


def rock(seed, size=(1.6, 1.15, 1.3), cuts=11, detail=3, sink=.30, rough=.05):
    """A boulder the ice left: a ball with flat faces struck off it, its edges
    worn. Vertex colour is its stone, for game/art/stone.gdshader."""
    r = np.random.default_rng(seed)
    t = (1 + 5 ** .5) / 2
    v = [unit(q) for q in [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]]
    f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(detail):
        seen, more = {}, []

        def half(a, b):
            key = (min(a, b), max(a, b))
            if key not in seen:
                v.append(unit(v[a] + v[b]))
                seen[key] = len(v) - 1
            return seen[key]
        for a, b, c in f:
            x, y, z = half(a, b), half(b, c), half(c, a)
            more += [(a, x, z), (b, y, x), (c, z, y), (x, y, z)]
        f = more
    p = np.array(v)
    planes = [(unit(r.normal(0, 1, 3) * [1, .8, 1]), r.uniform(.60, .86)) for _ in range(cuts)]
    reach = np.ones(len(p))
    for n, d in planes:
        near = p @ n
        cut = np.where(near > 1e-3, d / np.maximum(near, 1e-3), 9)
        # A soft minimum wears the edges round.
        reach = -np.log(np.exp(-reach * 40) + np.exp(-cut * 40)) / 40
    for k in range(5):
        n = r.normal(0, 1, 3) * (2.2 + 1.6 * k)
        reach += rough / (1 + k * .6) * np.sin(p @ n + r.uniform(0, 6))
    q = p * reach[:, None] * np.array(size)
    q[:, 1] -= q[:, 1].min() + sink * size[1]
    q[:, 1] = np.maximum(q[:, 1], -.25)
    tri = np.array(f)
    face = np.cross(q[tri[:, 1]] - q[tri[:, 0]], q[tri[:, 2]] - q[tri[:, 0]])
    normal = np.zeros_like(q)
    for k in range(3):
        np.add.at(normal, tri[:, k], face)
    normal /= np.maximum(np.linalg.norm(normal, axis=1), 1e-9)[:, None]
    keep = q[tri].max(1)[:, 1] > -.2
    tri = tri[keep]
    used, tri2 = np.unique(tri, return_inverse=True)
    tone = np.array([.345, .325, .285]) * r.uniform(.94, 1.06) + .03 * normal[:, 1:2]
    m = Mesh()
    m.add(q[used], normal[used], np.zeros((len(used), 2)), np.hstack([tone[used], np.ones((len(used), 1))]), tri2.reshape(-1))
    return m


def scree(seed, count=16, spread=1.5):
    r = np.random.default_rng(seed)
    m = Mesh()
    for k in range(count):
        a, d = k * 2.4, spread * math.sqrt((k + .2) / count) * r.uniform(.8, 1.1)
        big = r.uniform(.16, .30) * (1.5 if k < 4 else 1.)
        s = rock(seed * 50 + k, (big * r.uniform(1., 1.5), big * r.uniform(.6, .9), big), 7, 1, .22, .03)
        at = np.array([math.cos(a) * d, 0, math.sin(a) * d * .8])
        m.add(np.array(s.p) + at, s.n, s.t, s.c, s.i)
    return m


# Where the old models' trunks met the ground: their footprint circles.
FEET = {"birch_a": (.31, 1.83), "spruce_a": (-.14, -.27), "spruce_b": (.31, .07), "spruce_c": (.39, .84)}

TREES = {
    "oak_a": lambda: broad(101, tall=9.8, reach=5.0, stem=.44, fork=2.3, limbs=7, count=1120, size=1.25, ball=1.45, subs=3),
    "oak_b": lambda: broad(107, tall=8.2, reach=4.7, stem=.50, fork=1.7, limbs=6, count=1050, size=1.2, ball=1.35, subs=3, gnarl=.20, lean=.12, rise=1.0),
    "birch_a": lambda: broad(121, FEET["birch_a"], 9.3, 2.7, .20, 3.2, 7, BIRCH, (BIRCH_A, BIRCH_B, BIRCH_B), FAR_BIRCH, 900, 1.05, 1.0, 2, .05, .08, 1.0, .34, moss=.25, droop=.12, flare=.5),
    "birch_b": lambda: broad(131, (0, 0), 8.6, 2.9, .19, 2.6, 8, BIRCH, (BIRCH_A, BIRCH_B), FAR_BIRCH, 900, 1.05, 1.0, 2, .05, .09, 1.0, .34, stems=2, moss=.25, droop=.12, flare=.5),
    "birch_c": lambda: broad(142, (0, 0), 7.2, 1.9, .13, 2.6, 6, BIRCH, (BIRCH_A, BIRCH_B), FAR_BIRCH, 640, .92, .82, 2, .08, .07, 1.1, .36, moss=.2, droop=.12, flare=.4),
    "alder_a": lambda: broad(151, (0, 0), 7.8, 2.6, .20, 1.6, 9, WILLOW, (ALDER,), FAR_ALDER, 920, 1.05, 1.02, 2, .06, .08, 1.1, .22, stems=3, moss=.8),
    "willow_a": lambda: willow(161),
    "spruce_a": lambda: spruce(201, FEET["spruce_a"], 8.2, 2.8, .25, .45, .31, 9),
    "spruce_b": lambda: spruce(202, FEET["spruce_b"], 9.6, 2.6, .25, .55, .32, 9, ragged=.16),
    "spruce_c": lambda: spruce(203, FEET["spruce_c"], 9.7, 2.1, .23, .70, .32, 8, ragged=.18, lean=.03, gap=.06),
    "spruce_tall_a": lambda: spruce(211, (0, 0), 14.5, 3.1, .33, 1.5, .37, 9, ragged=.18, gap=.08),
    "spruce_tall_b": lambda: spruce(212, (0, 0), 16.5, 2.8, .34, 2.6, .40, 9, ragged=.24, lean=.02, gap=.16),
    "pine_tall_a": lambda: pine(221, tall=14.0, reach=3.3, stem=.31),
    "pine_tall_b": lambda: pine(224, tall=16.0, reach=3.0, stem=.34, bare=.62, lean=.06, limbs=13),
    "snag_a": lambda: snag(231),
    "snag_b": lambda: snag(236, 5.2, .24, 6, .22, True, False),
    "sapling_a": lambda: broad(241, (0, 0), 2.7, .95, .045, .7, 5, WILLOW, (OAK_B, ALDER), FAR_ALDER, 130, .52, .42, 1, .06, .10, 1.0, .25, moss=.0, flare=.2),
}
OTHERS = {
    "wood/log_mossy_a": lambda: log(301, 3.8, .36, 3, OAK, 3),
    "wood/log_mossy_b": lambda: log(302, 2.6, .27, 2, WILLOW, 2),
    "wood/stump_mossy": lambda: stump(303),
    "plants/bracken_a": lambda: bracken(311),
    "plants/bramble_a": lambda: bramble(312),
    "plants/heather_a": lambda: low_plant([(0, 3), (0, 3), (1, 3)], 313, 26, .50, .62, 1.0, .28, .15),
    "plants/cattails_a": lambda: low_plant([(6, 2), (6, 2), (4, 2)], 314, 14, 1.25, .60, 1.45, .16, .15),
    "plants/sedge_a": lambda: low_plant([(4, 2), (5, 2)], 315, 14, .95, .42, .95, .75, .1),
    # In place of the first packs' models, on their footprints.
    "plants/marsh_reeds": lambda: low_plant([(4, 2), (6, 2), (4, 2)], 316, 9, 1.0, .34, 1.35, .22, .1),
    "plants/shrub_b": lambda: bush(317, (-.01, .17)),
    "rocks/glacial_a": lambda: rock(321, (1.75, 1.35, 1.45), 12),
    "rocks/glacial_b": lambda: rock(329, (1.25, .85, 1.0), 10),
    "rocks/scree_a": lambda: scree(331),
}


def main():
    want = sys.argv[1:]
    for name, make in TREES.items():
        if want and name not in want:
            continue
        near, away = make()
        p = np.array(near.p)
        write(OUT / "trees" / (name + ".glb"), [("Near", near), ("Far", away)])
        print(f"{name:14} near {near.triangles:5} far {away.triangles:4}  {np.ptp(p[:,0]):.1f} x {np.ptp(p[:,2]):.1f} x {p[:,1].max():.1f} m")
    for name, make in OTHERS.items():
        if want and name.split("/")[1] not in want:
            continue
        m = make()
        p = np.array(m.p)
        write(OUT / (name + ".glb"), [("Rock" if name.startswith("rocks") else "Plant" if name.startswith("plants") else "Wood", m)])
        print(f"{name:18} {m.triangles:5}  {np.ptp(p[:,0]):.1f} x {np.ptp(p[:,2]):.1f} x {p[:,1].max():.1f} m")


if __name__ == "__main__":
    main()
