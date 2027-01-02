"""Five hairstyles for each people, for its men and its women alike. On the pattern of hair_styles.py: a form, then rings of locks over it.

A positive way round (az) is their right. Numbers are metres on a human head."""
import numpy as np

from hair_styles import *
from hair_styles_women import *

X = np.array([1., 0, 0])


# ---- what these share

def sideways(g, p): return (p[:, 0] - g.h.C[0]) / g.size


def backward(N):
    """Along the head from the brow over the crown to the nape, at a place that faces N."""
    return np.cross(X, N)


def trough(g, x0=0., length=.245, start=None, until=None):
    """The line a plait takes that rides the head: from the brow back, x0 off the middle (a number, or what it is at each depth)."""
    s = g.size; x0_ = x0 if callable(x0) else lambda z: 0 * z + x0; z0 = -.07; a0 = np.degrees(np.arcsin(np.clip(float(x0_(np.array(z0))) / .085, -1, 1))) if start is None else start[0]; r0 = g.line(a0) / s - .004 if start is None else start[1]
    def go(p, a, rho, d, N): z = (p[:, 2] - g.h.C[2]) / s; f = backward(N) * 1.2; f[:, 0] = (x0_(z) - sideways(g, p)) * 11; return f
    q = g.comb_out([a0], [r0 * s], go, np.array([length * s]), steps=44, keep=.5)[0]; return g.frame(q[:, 0], q[:, 1])


def to_ridge(g, x0=0., side=0, rows=((1., 0.), (.62, -.0020)), gap=.021, width=.034, lift=.0062, slant=.62, tie=.009, roots=None, middle=False, keep=None, shade=1., hold=True, nape=.35, rise=0.):
    """Drawn up and back from the hairline to a plait that rides the head x0 off the middle, on both sides of it. side: only that half of the
    head. middle: and from the parting. roots: from there (az, rho), in place of the hairline."""
    s = g.size; x0_ = x0 if callable(x0) else lambda z: 0 * z + x0; g.form(lift=lift, cling=2.5, clear=.010, ears=False, smooth=1.1, snug=True)
    def lay(az, r, off, rim, seam=False):
        sd = np.sign((g.at(az, r)[:, 0] - g.h.C[0]) / s - x0_((g.at(az, r)[:, 2] - g.h.C[2]) / s))
        def go(p, a, rho, d, N):
            off_ = sideways(g, p) - x0_((p[:, 2] - g.h.C[2]) / s); f = backward(N) * (slant * (1 - nape * step(.12, .17, rho / s)))[:, None]; f[:, 0] += -np.sign(sd) * (.45 + .55 * step(.0, .05, np.abs(off_)))
            f[:, 1] += 1.5 * np.abs(N[:, 0]) ** 1.5 * (1 - .6 * step(.15, .19, rho / s)) + rise * step(.15, .18, rho / s); return f
        far = np.abs((g.at(az, r)[:, 0] - g.h.C[0]) / s - x0_((g.at(az, r)[:, 2] - g.h.C[2]) / s)); paths = []
        for k, q in enumerate(g.comb_out(az, r, go, np.clip(far * 2.6 + .03, .035, .21) * s, steps=24, keep=.25)):
            P = g.at(q[:, 0], q[:, 1]); o = ((P[:, 0] - g.h.C[0]) / s - x0_((P[:, 2] - g.h.C[2]) / s)) * sd[k]; i = int(np.argmax(o < tie)) if (o < tie).any() else len(q) - 1; paths.append(over_ears(g, q[:max(i, 3) + 1]))
        g.layer(paths, width * g.rng.uniform(.9, 1.12, len(az)), ["slick"], off=off + g.rng.uniform(0, .0006, len(az)), segs=6, wide=3, tilt=.05, bulge=.015, shade=shade * (.97 + g.rng.normal(0, .045, len(az))), emerge=.016, meet=1.5, sway=0., early=0., rim=.002 if rim else None, hold=.001 if hold else None, brow=EAR, seam=seam, cover=(.045, 1.) if seam else (0., 1.))
    for k, off in rows[::-1]:
        if roots is not None: az, r = roots(k)
        else: az, r = ring(g, gap, lambda a: float(g.top_line(a)) + (g.line(a) / s - float(g.top_line(a))) * k - .002)
        m = np.ones(len(az), bool)
        if side: m &= (az * side > 1.5) & (np.abs(az) < 178)
        if keep is not None: m &= np.array([keep(a, q / s) for a, q in zip(az, r)], bool)
        P = g.at(az, r); m &= np.abs((P[:, 0] - g.h.C[0]) / s - x0_((P[:, 2] - g.h.C[2]) / s)) > np.where((np.abs(az) > 125) & bool(side), .024, .014); az, r = az[m], r[m]
        if len(az): lay(az, r, off, k == 1. and roots is None)
    if middle:
        z = np.linspace(-(g.line(0.) / s - .002), .195, 15); lay(np.degrees(np.arctan2(np.full(15, side * .0025), -z)), np.hypot(.0025, z) * s, .0010, False, True)


def riding(g, P, N, radius, hang, lift=.0035, begin=.55, **how):
    """One plait: over the head along P, and on down from there."""
    s = g.size; P = P + N * lift * s
    if g.shirted:          # where a collar stands up behind the head, over that and not inside it
        out = np.zeros_like(P)
        for i, p in enumerate(P):
            gap, n, _ = g.near(p)
            if p[1] < g.h.C[1] and gap < radius * s * .8: out[i] = n * (radius * s * .8 - gap)
        P = P + ndimage.gaussian_filter1d(out, 2., axis=0, mode="nearest")
    low = g.hang(P[-1], unit(P[-1] - P[-3]), hang * s, clear=how.pop("clear", .022), weight=how.pop("weight", 18.), pull=how.pop("pull", None)); L = np.linalg.norm(np.diff(P, axis=0), axis=1).sum()
    rope(g, np.vstack([P, low[1:]]), radius * s, begin=begin, N=np.vstack([N, g.facing(low[1:])]), rests=L, **how); return low


def loose_below(g, edge, length, odds=MIXED, wander=.25, per=.12, before=1, ragged=1., fine=14, behind=1., rows=((.72, .037, -.0095, 2, .044), (.20, .026, -.0040, 3, .040), (-.05, .0158, .0, 3, .030))):
    """What is left loose under edge(az) when the rest is put up. Lay the form first."""
    s = g.size; rng = g.rng; line = lambda a: g.line(a) / s; g.soften, g.hollow = .66, .36; g.least_lit = .88; cut = lambda az, r, k=1.: (length * (1 - .14 * ragged * k * rng.random(len(az)) ** 1.5) - np.maximum(r / s - .03, 0) * .75) * s
    comb = lambda ahead: fall(g, 0, wander=wander, per=per, before=ahead, behind=behind)
    for j, (k, gap, off, wide, wid) in enumerate(rows):
        az, r = ring(g, gap, lambda a: edge(a) + (line(a) - edge(a)) * k); m = np.abs(az) > 54; az, r = az[m], r[m]; side = np.sign(az); n = len(az); last = j == len(rows) - 1
        g.layer(g.comb_out(az, r, comb(False), cut(az, r), steps=44, keep=.58), wid * rng.uniform(.82, 1.18, n), LOCKS, odds=odds, off=off, levels=FALLS if last else DEEP_FALLS, wide=wide, tilt=.07 * side, bulge=.09 if last else .04, least=0. if last else wid * 1.5 * s, shade=.90 + .045 * j + rng.normal(0, .03, n), emerge=.024, every=.021 if last else .040)
    # The temples: from the hairline, some of them down before the shoulder.
    a = np.array([56., 63, 70, 77]); a = np.concatenate([a, -a]) + rng.normal(0, 1., 8); r = np.array([g.line(q) for q in a]) - .003 * s; ahead = np.argsort(np.argsort(np.abs(a))) < 2 * before; sd = np.sign(a)
    g.layer(g.comb_out(a, r, comb(ahead), length * s * rng.uniform(.74, .92, 8), steps=40, keep=.58), .028 * rng.uniform(.9, 1.15, 8), LOCKS, odds=odds, off=np.where(ahead, .0006, -.003), levels=FALLS, root=.0036, leave=.8, taper=((0, .06, .16, 1.), (.5, .75, 1., 1.)), wide=3, tilt=.07 * sd, bulge=.06, shade=.97, emerge=.040, rim=.002, every=.020)
    n = fine; az = rng.uniform(56, 178, n) * rng.choice([-1., 1.], n); r = np.array([edge(q) + (line(q) - edge(q)) * k for q, k in zip(az, rng.uniform(.02, .5, n))]) * s
    g.layer(g.comb_out(az, r, comb(False), cut(az, r, 1.8), steps=40, keep=.58), rng.uniform(.010, .018, n), ["lock1", "wave0", "wisp0", "wisp1"], off=rng.uniform(.0012, .0042, n), levels=FALLS, wide=2, tilt=0., shade=1.03 + rng.normal(0, .045, n), emerge=.045, taper=((0, .14, 1), (.3, 1, 1)), every=.022)


def brow_curls(g, n=11, lo=-52., hi=52., length=(.032, .060), lift=.0115, big=1., back=.0, sway=.25):
    """A fringe of curls down over the brow."""
    s = g.size; rng = g.rng; keep = g.E.copy(); g.form(lift=lift, cling=.10, clear=.012, ears=False)
    for row, (k, m) in enumerate(((.022, n), (.006, n + 1))):
        az = np.linspace(lo, hi, m) + rng.normal(0, 1.8, m); r = np.array([g.line(a) / s - k - back - .004 * rng.random() for a in az]) * s; low = np.array([g.line(a) / s + np.interp(abs(a), [0, 30, 50, 70], [.030, .028, .034, .046]) for a in az])
        ps = g.comb_out(az, r, lambda p, a, rho, d, N: np.stack([.30 * np.sign(a + 3) + .35 * np.sin(np.arange(m) * 2.3), 0 * a - 1, -.35 + 0 * a], -1), rng.uniform(*length, m) * s, steps=16, keep=.5); ps = [q[:max(int(np.argmax(q[:, 1] > w * s)) if (q[:, 1] > w * s).any() else len(q), 6)] for q, w in zip(ps, low)]; b = rng.uniform(.78, 1.15, m) * big
        curling(g, ps, off=rng.uniform(-.002, .003, m) + .0018 * row, emerge=.010, radius=.0060 * b, width=.0112 * b, pitch=.0255 * b, turn=rng.choice([-1., 1.], m), begin=rng.uniform(0, 6.3, m), shade=1.0 + .03 * row, sway=sway, slack=.25)
    g.E = keep


def burst(g, c, out, size, n=46, droop=1., length=(.9, 1.5), big=1., shade=1., sway=.3, core=.50, spread=1.):
    """Curls that break out of a tie every way and fall over. size: how far they reach."""
    s = g.size; rng = g.rng; out = unit(out); up = unit(np.array([0, 1., 0]) - out * out[1]) if abs(out[1]) < .98 else np.array([0, 0, 1.]); side = np.cross(up, out); was = len(g.parts)
    x, y, pw, ph_ = SHEET["curls"]; V, U, Q, T = [], [], [], []; m, k = 12, 7; fold = lambda q: abs((q + 1) % 2 - 1); mid = c + out * size * core
    for i in range(m + 1):
        for j in range(k + 1):
            a, b = 2 * np.pi * (i % m) / m, np.pi * j / k; d = side * np.sin(b) * np.cos(a) + up * np.sin(b) * np.sin(a) * .92 + out * np.cos(b); V.append(mid + d * size * .44 * (1 + .10 * np.sin(5 * a + 3 * b)) + DOWN * size * .10 * droop); Q.append(d); U.append(((x + 1 + (pw - 2) * fold(i / m * 2)) / SHEET_SIZE, (y + 1 + (ph_ - 2) * fold(j / k * 1.6)) / SHEET_SIZE))
    for i in range(m):
        for j in range(k): a = i * (k + 1) + j; T += [[a, a + 1, a + k + 2], [a, a + k + 2, a + k + 1]]
    g.add(V, T, Q, U, shade=np.full(len(V), .62 * shade), sway=np.full(len(V), sway * .8))
    for i in range(n):
        z = 1 - 1.55 * ((i + .5) / n) ** 1.15; a = i * 2.39996 + rng.normal(0, .15); w = np.sqrt(max(1 - z * z, 0)); d = unit(out * (z + .12) + (side * np.cos(a) + up * np.sin(a)) * w * spread); L = size * rng.uniform(*length); t = np.linspace(0, 1, 12)[:, None]
        C = c + out * size * .18 + d * (t ** .85) * L + DOWN * (t ** 2.1) * L * .52 * droop
        for e in range(len(C)):
            gap, nn, _ = g.near(C[e])
            if gap < .009 * s: C[e] += nn * (.009 * s - gap)
        C = ndimage.gaussian_filter1d(C, .8, axis=0, mode="nearest"); b = rng.uniform(.78, 1.2) * big
        curl(g, C, np.broadcast_to(unit(d + .3 * out), C.shape), radius=.0066 * b, width=.0122 * b, pitch=.0270 * b, turn=rng.choice([-1., 1.]), begin=rng.uniform(0, 6.3), shade=shade * rng.uniform(.90, 1.10), sway=sway, per=6, root=.4, slack=.2)
    for q in range(was, len(g.parts)): part = g.parts[q]; g.parts[q] = part[:7] + (np.full(len(part[0]), sway),)          # it swings all together


def full_tail(g, line, radius, segs=10, sway=1.):
    """A thick tail with no daylight in it: a dark core, and two rings of locks that overlap, the outer ones narrow."""
    d = np.linspace(0, 1, 8); g.tube(line[:int(len(line) * .82)], (d, radius * np.array([.40, .58, .68, .70, .66, .58, .46, .15])), "slick", sides=7, segs=segs, shade=.66, sway=sway, squash=.72)
    g.tail(line, radius * .90, strips=LOCKS[:3], around=8, segs=segs, width=2.1, inner=False, shade=.94, sway=sway); g.tail(line, radius * 1.06, strips=("lock0", "lock1", "lock2", "wisp0"), around=11, segs=segs, width=1.15, inner=False, shade=1.04, sway=sway)


# ---- Human: what wears well behind a plough or on a pier

def page_cut(g):
    """Straight down all round from the crown, a fringe level over the brow, and level again at the jaw."""
    s = g.size; line = lambda a: g.line(a) / s; rng = g.rng; under(g, shade=1.15); g.soften, g.hollow = .66, .22; g.least_lit = .90
    low = lambda a: np.interp(abs((a + 180) % 360 - 180), [0, 30, 44, 52, 60, 70, 100, 140, 180], [line(0) + .031, line(30) + .029, line(44) + .034, .182, .214, .224, .230, .234, .236])
    g.form(lift=lambda A, R: (.0105 + .0115 * step(.03, .12, R) - .003 * step(.16, .22, R)) * (1 - (.50 * step(.050, .008, g.line(A) / s - R)) * step(74, 52, np.abs(A))) + .004 * step(.0, .030, R - g.line(A) / s) * step(60, 46, np.abs(A)), cling=.30, clear=.016); crown = g.spot(180., .022 * s); seed = rng.uniform(0, 6.3, 3)
    def go(p, az, rho, d, N):
        away = (p - crown) * [1., 0, 1.]; q = np.linalg.norm(away, axis=1)[:, None] / s; top = 1 - step(.040, .095, rho / s); f = away / s / np.maximum(q, .010) * (.25 + .75 * top)[:, None] + DOWN * (.10 + 1.1 * step(.04, .10, rho / s))[:, None]
        f += np.cross(N, away / s / np.maximum(q, .010)) * (.7 * step(.05, .012, q[:, 0]))[:, None]; f[:, 2] += .12 * step(50, 66, np.abs(az)) * step(.10, .14, rho / s); return f + swayers(g, az, d, .11 * s, .05, seed)
    def lay(az, r, j, off, wid, bends, wide, last=False):
        n = len(az); paths = hem(g, g.comb_out(az, r, go, .30 * s, steps=40, keep=.5), lambda a: low(a) + .007 * (rng.random() - .5)); g.layer(paths, wid * rng.uniform(.8, 1.2, n), LOCKS, odds=STRAIGHT, off=off, levels=bends, wide=wide, tilt=.07 * np.where(rng.random(n) < .5, -1., 1.) if last else .06, bulge=.09 if last else .04, shade=.91 + .03 * j + rng.normal(0, .03, n), emerge=.020, every=.021 if last else .034,
                least=0. if last else wid * 1.4 * s, lifts=lambda q: -.008 * step(.150, .235, q) ** 2, rim=.002 if j == 0 else None, root=.0030 if j == 0 else .0012, sway=.45)
    for j, (k, gap, off, wid) in enumerate(((1., .026, -.0100, .030), (.72, .031, -.0070, .036), (.46, .022, -.0030, .033))): lay(*ring(g, gap, lambda a: line(a) * k - .003 * (k == 1.)), j, off, wid, FALLS if k < .5 else DEEP_FALLS, 3 if j else 2)
    n = 42; t = (np.arange(n) + rng.uniform(.2, .8, n)) / n * 2 * np.pi; P = crown + np.stack([np.cos(t), 0 * t, np.sin(t)], -1) * (np.where(np.arange(n) % 2, .006, .017) * rng.uniform(.8, 1.2, n) * s)[:, None]; az, r, _ = g.h.flat(P); order = rng.permutation(n); lay(az[order], r[order], 3, np.arange(n) * .00006, .038, FALLS, 3, True)
    az, r = ring(g, .034, lambda a: line(a) * .36); lay(az, r, 3.6, rng.uniform(.0008, .0024, len(az)), .016, FALLS, 2, True)


def half_knot(g):
    """The top of it wound up out of the way, and the rest loose to the shoulder."""
    s = g.size; under(g); line = lambda a: g.line(a) / s; edge = lambda a: np.interp(abs(a), [0, 50, 62, 80, 120, 180], [line(0), line(50), .104, .088, .082, .082]); lift = lambda A, R: .0064 + .0095 * step(-.006, .075, R - np.interp(np.abs(A), [0, 50, 62, 80, 120, 180], [.14, .14, .104, .088, .082, .082]))
    g.form(lift=lift, cling=.20, clear=.022); loose_below(g, edge, .320, odds=WAVY, wander=.45, per=.105); keep = g.E.copy()
    was = len(g.parts); goal = drawn(g, (180., .030), lift=lambda A, R: .0078 + 0 * R, edge=edge, rows=((1., 0.), (.60, -.0018)), gap=.022, width=.034); sorted_out(g, was); g.E = keep; up = unit(np.array([0, 1., .42])); knot(g, goal + up * .014 * s, up, .0245 * s)


def side_parting(g):
    """Short at the sides, longer on top, parted well over to one side and combed across."""
    s = g.size; line = lambda a: g.line(a) / s; rng = g.rng; under(g, edge=False, shade=1.15); g.edging(where=lambda a: abs(a) < 78 or abs(a) > 106); g.soften, g.hollow = .66, .18; part = .034; zq = lambda p: (p[:, 2] - g.h.C[2]) / s
    def full(A, R):
        x, z = R * np.sin(np.radians(A)), -R * np.cos(np.radians(A)); seam = step(.0, .022, np.abs(x - part)) * 1.; return .0060 + (.0085 * step(.125, .05, R) + .007 * step(.02, -.065, z) * step(.03, -.03, x)) * (1 - .55 * step(part - .004, part + .012, x)) * (1 - .75 * (1 - seam) * step(.07, .03, z))
    g.form(lift=rising(g, full, .026), cling=.5, clear=-1, ears=False)
    low = lambda a: np.interp(abs((a + 180) % 360 - 180), [0, 40, 56, 66, 76, 86, 106, 118, 140, 180], [line(0) + .012, line(40) + .012, line(56) + .008, line(66) + .016, line(76) + .012, line(86) + .005, line(106) + .005, line(118) + .008, line(140) + .008, line(180) + .012])
    top = lambda a, r: r * np.sin(np.radians(a)) < part and r < .088 + .018 * abs(np.cos(np.radians(a))) and r * np.cos(np.radians(a)) > -.055
    trimmed(g, lambda a, r: np.interp(r, [.04, .10, .18], [.062, .046, .036]), low, gap=.0122, width=.0125, wild=.12, turn=.10, up=.0006, deep=.0055, odds=STRAIGHT, bins=5, keep=lambda a, r: not top(a, r / s) and r / s < line(a) - .003); seed = rng.uniform(0, 6.3, 3)
    def go(p, az, rho, d, N):
        f = np.zeros_like(p); x = sideways(g, p); f[:, 0] = -1.; f[:, 2] = .55 + .35 * step(.0, .05, d / s) - .45 * step(.02, .0, d / s) * step(-.02, -.06, zq(p)); f[:, 1] = -.95 * step(-.030, -.075, x); return f + swayers(g, az, d, .09 * s, .16, seed)
    pts = np.array([q for q in g.roots(.0185 * s, inset=.004 * s, jitter=.35) if top(q[0], q[1] / s)]); x = pts[:, 1] * np.sin(np.radians(pts[:, 0])) / s; pts = pts[np.argsort(x)]
    for b, k in enumerate(np.array_split(np.arange(len(pts)), 4)):
        az, r = pts[k].T; L = np.interp(x[np.argsort(x)][k], [-.08, .03], [.045, .098]) * s * rng.uniform(.85, 1.12, len(k)); g.layer(hem(g, g.comb_out(az, r, go, L, steps=16, keep=.5), lambda a: np.interp(abs(a), [0, 40, 60, 90, 180], [line(0) + .004, line(40) + .004, .118, .112, .112])), .0215 * rng.uniform(.75, 1.25, len(k)), LOCKS, odds=STRAIGHT, off=-.0050 + .0016 * b + rng.uniform(0, .0010, len(k)), segs=6, wide=3, tilt=-.07, bulge=.06, shade=.95 + .02 * b + rng.normal(0, .03, len(k)), emerge=.014, early=0., sway=.10)
    n = 15; z = np.linspace(-(np.sqrt(max(line(24) ** 2 - part ** 2, .001)) - .004), .062, n)
    for sd, L, ln in ((1., .050, 11), (-1., .112, n)):          # along the parting: a little down to this side, and the long way over to that
        x_ = part + sd * .0014; zz = np.linspace(z[0], z[-1], ln); az = np.degrees(np.arctan2(np.full(ln, x_), -zz)); r = np.hypot(x_, zz) * s
        down = (lambda p, az, rho, d, N: np.stack([.9 + 0 * az, -.5 - .5 * step(.06, .10, rho / s), .30 + 0 * az], -1)) if sd > 0 else go
        g.layer(hem(g, g.comb_out(az, r, down, L * s * rng.uniform(.9, 1.1, ln), steps=16, keep=.5), low), .020 * rng.uniform(.85, 1.2, ln), LOCKS, odds=STRAIGHT, off=.0008 + .00025 * np.arange(ln)[::-1], segs=6 if sd < 0 else 4, wide=3, tilt=.07 * sd, bulge=.07, shade=1.0 + rng.normal(0, .03, ln), emerge=.012, early=0., sway=.10, root=.0036, hold=.001, brow=46, front=True)


def ridge_plait(g):
    """One plait from the brow over the crown, taking in all the rest as it goes, and down the back."""
    s = g.size; under(g, shade=1.2); g.hollow = .46; to_ridge(g, 0., nape=1., rise=.35); sorted_out(g, floor=.0034); P, N = trough(g, 0., .250); low = riding(g, P, N, .0200, .30, begin=.50, per=7, tip=.060, clear=.024); g.mark("knot", low[1], g.out(180., .165 * s)[0], DOWN, .0200 * s); temple_wisps(g, .10, n=1)


def sea_blown(g):
    """Let grow to the collar and blown back off the face by every wind since."""
    s = g.size; under(g); g.soften, g.hollow = .62, .34; rng = g.rng; g.least_lit = .86
    back_comb(g, lambda a, th: np.clip((.470 - th) * .92, .085, .235), 1., gap=.0228, width=.029, bins=6, deep=.0110, odds=WAVY, lift=rising(g, lambda A, R: .0105 + .0165 * (1 - step(.06, .13, R)) + .008 * step(95, 150, np.abs(A)), .034), tips=.006, wild=.42, clear=.016, sway=.7)
    # Salt in it: a dozen that go their own way, and a lock or two down beside the eye.
    n = 16; az = rng.uniform(-170, 170, n); r = np.array([g.line(a) * k for a, k in zip(az, rng.uniform(.25, .85, n))]); seed = rng.uniform(0, 6.3, 3); m = ~((np.abs(az) > 46) & (np.abs(az) < 112) & (r > .110 * s)); az, r = az[m], r[m]; n = len(az); lean = rng.normal(0, .35, n)
    def go(p, a, rho, d, N): f = backward(N); f[:, 0] += lean; f[:, 1] -= .5 * step(.10, .16, rho / s); return f + swayers(g, a, d, .07 * s, .5, seed)
    g.layer(g.comb_out(az, r, go, rng.uniform(.09, .17, n) * s, steps=20, keep=.6), rng.uniform(.009, .015, n), ["wisp0", "wisp1", "wave1"], off=rng.uniform(.001, .0045, n), segs=7, wide=2, tilt=0., shade=1.04, emerge=.02, early=0., sway=.8, taper=((0, .16, 1), (.2, 1, 1)), lifts=lambda d: .006 * (d / .12) ** 2); temple_wisps(g, .095, n=1)


# ---- Alder: long, and never in a hurry

def high_tail(g, length=.50):
    """Drawn up high behind the crown, one plait of it wound round the tie, and let fall like water."""
    s = g.size; under(g); to = (180., .052); goal = drawn(g, to, rows=((1., 0.), (.60, -.0022), (.28, -.0034)), gap=.022); sorted_out(g); up = unit(np.array([0, 1., .85])); c = goal + up * .012 * s; side = X; fwd = unit(np.cross(side, up))
    t = np.linspace(0, 1, 40); an = t * 2.1 * 2 * np.pi; ring_ = c + (side * np.cos(an)[:, None] + fwd * np.sin(an)[:, None]) * .0195 * s + up * ((t - .5) * .024 * s)[:, None]; braid(g, ring_, .0092 * s, N=unit(side * np.cos(an)[:, None] + fwd * np.sin(an)[:, None]), shade=1.03, sides=4, per=7); g.mark("knot", c, up, up, .024 * s)
    g.hollow = .40; line = g.hang(c + up * .010 * s, up * .95 + np.array([0, .10, .35]), length * s, clear=.022, weight=15.)
    with carried(g, line, 1., rests=.02 * s): full_tail(g, line, .034 * s, segs=11)


def falling_plait(g):
    """A plait laid round the back of the head from temple to temple, and the hair let fall through it lock by lock."""
    s = g.size; under(g); draping(g, .52, wander=.14, odds=STRAIGHT, fine=.2, before=2, top_gap=.0245); rng = g.rng; g.E = g.E + .002 * s
    seat = lambda a: np.interp(np.abs(a), [30, 50, 80, 120, 180], [.066, .078, .083, .098, .116])
    a = np.concatenate([np.linspace(34, 180, 60), np.linspace(-180, -34, 60)[1:]]); P, N = g.frame(a, seat(a) * s); L = np.linspace(0, 1, len(a)); braid(g, P + N * .0045 * s, ([0, .10, .5, .90, 1.], [.0055 * s, .0140 * s, .0165 * s, .0140 * s, .0055 * s]), N=unit(N + [0, .15, 0]), shade=1.05, squash=.85, sides=4, per=5)
    az = np.concatenate([np.linspace(72, 172, 8), -np.linspace(66, 178, 8)]) + rng.normal(0, 2., 16); r = (seat(az) + .006) * s; n = len(az)
    g.layer(g.comb_out(az, r, fall(g, 0, wander=.20), rng.uniform(.30, .43, n) * s, steps=40, keep=.58), rng.uniform(.013, .021, n), LOCKS[:3] + ["wisp0"], off=rng.uniform(.0022, .0045, n), levels=FALLS, wide=3, tilt=0., bulge=.14, shade=1.06 + rng.normal(0, .04, n), emerge=.012, root=.010, every=.022)
    g.marks.pop("knot", None)


def eight(g, c, out, size, radius, strip="twist", turns=1.5, tall=1.15):
    """A rope of hair wound in a figure of eight, standing, against the back of the head."""
    s = g.size; out = unit(out); up = unit(np.array([0, 1., 0]) - out * out[1]); side = np.cross(up, out); t = np.linspace(0, 1, 90); an = t * turns * 2 * np.pi + .3; x = np.sin(2 * an) * .46; y = np.sin(an); z = .32 * np.cos(an) + .30 * t
    k = 1 - .16 * t; pts = c + side * (x * k * size)[:, None] + up * (y * k * size * tall)[:, None] + out * (z * size * .62)[:, None]; face = unit(out * .9 + (side * x[:, None] + up * y[:, None]) * .6)
    g.tube(pts, ([0, .08, .9, 1.], [radius * .6, radius, radius * .95, radius * .5]), strip, sides=7, segs=34, normal=face, every=.20 * s, shade=1.02, squash=.9); g.mark("knot", c, out, up, size * .8); return side, up


def heron_knot(g):
    """A twist from each temple, and behind them one long knot like a bird asleep, with a pin and a loose end."""
    s = g.size; under(g); to = (180., .128); goal = drawn(g, to, puff=.004, rows=((1., 0.), (.60, -.0024), (.28, -.0036))); sorted_out(g); n = unit(g.out(*to)[0] + np.array([0, -.05, 0])); keep = g.E.copy(); g.E = g.E + .002 * s
    for sd in (1., -1.):
        q = g.comb_out([sd * 30.], [(g.line(30.) / s - .012) * s], lambda p, a, r, d, N: unit(goal - p) + np.array([0, -.10, 0]) * (1 - step(0, .10 * s, d))[:, None], np.array([.30 * s]), steps=34, keep=.35)[0]; q = over_ears(g, stop(g, q, goal, .016 * s)); C, N = g.frame(q[:, 0], q[:, 1])
        g.tube(C + N * .0005 * s, ([0, .12, .9, 1.], [.0035 * s, .0088 * s, .0115 * s, .008 * s]), "twist", sides=6, segs=20, normal=N, every=.17 * s, shade=1.0, squash=.80)
    c = goal + n * .010 * s; side, up = eight(g, c, n, .047 * s, .0150 * s)
    line = g.hang(c + DOWN * .040 * s + n * .004 * s, n * .25 + DOWN, .20 * s, clear=.016, weight=22.)
    with carried(g, line, .9): g.tail(line, .0190 * s, strips=("wave0", "wave1", "lock1"), around=7, segs=8, width=2.0)
    a, b = c + (side * 1.20 + up * .62) * .046 * s + n * .026 * s, c - (side * 1.15 + up * .55) * .046 * s + n * .022 * s; g.tube(np.linspace(a, b, 4), .0030 * s, "wood", sides=5, segs=2, normal=n, mask=1., shade=1.1); g.card(a + (a - b) * .05, unit(unit(a - b) * .4 + n * .9), up, .020 * s, .020 * s, "gold", mask=1., bend=.08, shade=1.1)
    g.E = keep; temple_wisps(g, .13, n=2)


def temple_cords(g):
    """Long and parted, with two slender plaits before each shoulder, wound with cord."""
    s = g.size; under(g); draping(g, .54, wander=.16, odds=STRAIGHT, fine=.08, top_gap=.0270 if g.body[-1] == "m" else .0245); rng = g.rng
    for sd in (1., -1.):
        for a, dr, L, rad in ((57., .016, .395, .0082), (66., .020, .330, .0066)):
            r = g.line(sd * a) - dr * s; p = g.at(sd * a, r) + g.out(sd * a, r)[0] * .0035 * s; nn = g.out(sd * a, r)[0]
            q = g.hang(p, nn * .25 + DOWN + np.array([0, 0, .05]), L * s, clear=.011, weight=30., pull=lambda p, d, sd=sd: np.array([-sd * 4., 0, -14.]) * step(.07 * s, .14 * s, d) * step(-.10 * s, -.03 * s, p[2] - g.h.C[2])); rope(g, q, rad * s, tip=.040, sway=.22, sides=4, per=4) if a < 60 else rope(g, q, rad * s, "twist", tip=.036, sway=.22, sides=4, every=.11, segs=12)
            d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); i, j = np.searchsorted(d, (L * .30 * s, L * .45 * s))
            with carried(g, q, .22): g.tube(q[i:j + 1], rad * 1.10 * s, "cord", sides=6, segs=4, mask=1., every=.032 * s)
    g.marks.pop("knot", None)


def feathered(g):
    """Cut in feathers: short and swept back over the crown, longer and longer behind, to fine points on the collar."""
    s = g.size; under(g); g.soften, g.hollow = .60, .34; rng = g.rng; line = lambda a: g.line(a) / s; seed = rng.uniform(0, 6.3, 3); g.form(lift=rising(g, lambda A, R: .0090 + .0120 * (1 - step(.05, .12, R)) + .0030 * step(90, 140, np.abs(A)), .030), cling=.42, clear=.014, ears=False)
    def go(p, a, rho, d, N): rn = rho / s; f = backward(N) * 1.; round_ = np.abs(a); f[:, 2] += .9 * step(44, 70, round_) * step(150, 120, round_); f[:, 1] += -.30 - .45 * step(.11, .17, rn) + .85 * step(.090, .125, rn) * step(118, 100, round_); f[:, 0] += .12 * np.sign(a) * step(.15, .10, rn) - .12 * np.sign(a) * step(112, 150, round_) * step(.12, .18, rn); return f + swayers(g, a, d, .10 * s, .12, seed)
    clear_ear = lambda a, r: not (46 < abs(a) < 112 and r > .116 * s)
    # The long ones behind first, then the rest over them in tiers, the brow last.
    az, r = ring(g, .0165, lambda a: line(a) * .80); m = np.abs(az) > 112; az, r = az[m], r[m]; n = len(az); g.layer(g.comb_out(az, r, go, rng.uniform(.13, .19, n) * s, steps=20, keep=.5), rng.uniform(.018, .028, n), LOCKS, odds=STRAIGHT, off=-.0065, levels=FALLS[::1], wide=3, tilt=.05, shade=.93, emerge=.02, every=.03, sway=.6)
    pts = np.array(g.roots(.0205 * s, inset=.004 * s, jitter=.35, keep=clear_ear)); brow = np.array([(a, min(g.line(a) - .004 * s, .118 * s)) for a in np.arange(-72, 73, 8.) + rng.normal(0, 1.2, 19)]); az, r = np.vstack([pts, brow]).T; th = pitch(g, az, r / s); order = np.argsort(-th); az, r, th = az[order], r[order], th[order]
    for b, k in enumerate(np.array_split(np.arange(len(az)), 7)):
        n = len(k); L = np.interp(th[k], [.02, .14, .24, .32], [.078, .088, .110, .120]) * s * rng.uniform(.80, 1.18, n)
        g.layer(g.comb_out(az[k], r[k], go, L, steps=18, keep=.5), .0210 * rng.uniform(.75, 1.25, n), ["lock0", "lock1", "lock2", "wisp0"], odds=[.3, .3, .3, .1], off=-.0060 * (1 - b / 6) + rng.uniform(0, .0012, n), segs=6, wide=3, bulge=.10, tilt=.08 * np.where(rng.random(n) < .5, -1., 1.), shade=.95 + .012 * b + rng.normal(0, .035, n), emerge=.016, early=0., sway=.35, taper=((0, .25, .62, 1.), (.6, 1.05, 1., .55)), lifts=lambda d: .0065 * (d / .09) ** 2)
    temple_wisps(g, .11, n=1)


# ---- Dwarf: nothing that catches in a winch

CREST = .043          # how far to either side of the middle the long part goes


def clipped(g, shade=1.02, region=None):
    """Hair cut to the length of a grain of rice: two thin coats of it, so that it has some depth, and its hairline is not a cut edge."""
    s = g.size; g.cap("crop", lift=.0022 * s, shade=shade * .86, fade=.016 * s, cols=42, rows=9, patch=.048 * s, region=region); g.cap("crop", lift=.0040 * s, shade=shade * 1.10, fade=.030 * s, inset=.003 * s, cols=36, rows=8, patch=.058 * s, region=region)


def strip(g, wide=CREST, sides=1.02):
    """Clipped close but for a broad band over the middle, brow to nape: the clipped sides and the dark ground of the band."""
    s = g.size; x = lambda a, r: np.abs(np.sin(np.radians(a)) * r / s)
    edge = lambda a, r: wide * (1 - .22 * step(.10, .19, r / s))
    clipped(g, sides)
    g.cap("shade", lift=.0034 * s, shade=1., fade=.008 * s, inset=.003 * s, cols=42, rows=10, region=lambda a, r: step(edge(a, r), edge(a, r) - .006, x(a, r))); g.edging(where=lambda a: abs(a) < 26 or abs(a) > 168)


def strip_roots(g, wide=CREST, gap=.019):
    """Along both edges of that band, and along a line between them and the middle."""
    s = g.size; line = lambda a: g.line(a) / s
    def at(k):
        out = []
        for sd in (1., -1.):
            z = np.arange(-.088, .190, gap); x = sd * wide * (1 - .22 * step(.10, .19, z)) * (k if k < 1 else .97); az = np.degrees(np.arctan2(x, -z)); r = np.hypot(x, z); m = r < np.array([line(a) for a in az]) - .003; out.append(np.stack([az[m], r[m] * s]))
        a = np.array([-23., -14, 14, 23]) if k == 1. else np.array([-15., 15]); out.append(np.stack([a, np.array([line(q) - .003 for q in a]) * s])); return np.hstack(out)
    return at


def war_plait(g):
    """Clipped to the skin at the sides, and down the middle one heavy plait, ringed in gold."""
    s = g.size; strip(g); g.soften = .55; to_ridge(g, 0., roots=strip_roots(g), rows=((1., 0.), (.66, -.0012)), lift=.0066, slant=.55, tie=.008, width=.026); P, N = trough(g, 0., .245); low = riding(g, P, N, .0225, .33, begin=.55, per=6.5, bead=True, tip=.060, rings=((.57, .013, 1.), (.70, .013, 1.), (.83, .013, .98)), clear=.026, weight=16.); g.mark("knot", low[1], g.out(180., .165 * s)[0], DOWN, .0225 * s)


def bristle(g):
    """Clipped at the sides, and over the middle a stiff brush that stands up by itself, like a boar's."""
    s = g.size; strip(g, .036); g.soften, g.hollow = .30, .55; rng = g.rng; line = lambda a: g.line(a) / s; g.form(lift=.004, cling=.5, clear=-1, ears=False); tall = lambda z: np.interp(z, [-.09, -.06, .0, .06, .12, .19], [.040, .050, .050, .046, .036, .018])
    # A body of it, so that one sees hair between the bristles and not through them.
    m = 26; z = np.linspace(-(line(0.) - .004), .176, m); V, U, Q, T = [], [], [], []; x0, y0, pw, ph_ = SHEET["slick"]; cross = 7
    for i, zz in enumerate(z):
        for j in range(cross):
            u = j / (cross - 1) * 2 - 1; w = .029 * (1 - .25 * step(.10, .19, zz)) * (1 - .6 * step(1 / m * 1.5, 0, min(i, m - 1 - i) / m)); az = np.degrees(np.arctan2(u * w, -zz)); r = np.hypot(u * w, zz); p = g.spot(az, max(r, .002) * s); n = g.out(az, max(r, .004) * s)[0]
            V.append(p + n * (tall(zz) * .56 * (1 - abs(u) ** 3) * (0 if i in (0, m - 1) else 1) + .001) * s); Q.append(unit(n + X * u * .8)); U.append(((x0 + 2 + (pw - 4) * (i % 9) / 8) / SHEET_SIZE, (y0 + 30 + (ph_ - 60) * abs(u) * .4) / SHEET_SIZE))
    for i in range(m - 1):
        for j in range(cross - 1): a = i * cross + j; T += [[a, a + cross, a + cross + 1], [a, a + cross + 1, a + 1]]
    g.add(V, T, Q, U, shade=np.full(len(V), .66), sway=np.zeros(len(V)))
    gap = .0066; pts = []
    for i, zz in enumerate(np.arange(-.092, .180, gap * .9)):
        for xx in np.arange(-.033, .0331, gap) + (i % 2) * gap / 2:
            xj, zj = xx * (1 - .25 * step(.10, .19, zz)) + rng.normal(0, .0012), zz + rng.normal(0, .0012); a = np.degrees(np.arctan2(xj, -zj)); r = np.hypot(xj, zj)
            if r < line(a) - .002: pts.append((a, r, xj, zj))
    for a, r, xx, zz in pts:
        p = g.spot(a, max(r, .002) * s, .001 * s); n = g.out(a, max(r, .004) * s)[0]; edge = abs(xx) / .034; L = tall(zz) * (1 - .30 * edge ** 2) * rng.uniform(.82, 1.14) * s; d = unit(n + X * (xx / .034 * .26 + rng.normal(0, .07)) + backward(n[None])[0] * (.16 + .10 * rng.normal()))
        t = np.linspace(0, 1, 5)[:, None]; pts_ = p + d * t * L + backward(n[None])[0] * t ** 2 * L * .14; way = rng.uniform(-1.5, 1.5); f = unit(X * np.sign(xx + rng.normal(0, .010)) * np.cos(way) - backward(n[None])[0] * np.sin(way) * np.sign(.03 - zz + rng.normal(0, .03)) + n * .15); g.lock(pts_, .0125 * s * rng.uniform(.8, 1.2), rng.choice(["lock0", "lock1", "lock2"]), segs=3, shade=rng.uniform(.92, 1.10), wide=2, normal=np.broadcast_to(f, pts_.shape), taper=([0, .45, 1.], [.85, 1., .55]), sway=.05, cover=(.30, 1.))


def ringed_tail(g, length=.40):
    """A plait over each ear, all of it up through three gold rings at the crown, and a heavy tail."""
    s = g.size; under(g); to = (180., .046); goal = drawn(g, to, rows=((1., 0.), (.60, -.0022), (.28, -.0034)), gap=.022); sorted_out(g); up = unit(np.array([0, 1., .80])); keep = g.E.copy(); g.E = g.E + .002 * s
    for sd in (1., -1.):
        q = g.comb_out([sd * 44.], [g.line(sd * 44.) - .010 * s], lambda p, a, r, d, N: unit(goal - p) + np.array([0, -.25, .35]) * (1 - step(0, .10 * s, d))[:, None], np.array([.26 * s]), steps=34, keep=.35)[0]; q = over_ears(g, stop(g, q, goal, .018 * s)); C, N = g.frame(q[:, 0], q[:, 1]); braid(g, C + N * .0040 * s, ([0, .1, 1.], [.0060 * s, .0120 * s, .0115 * s]), N=N, shade=1.03, sides=4)
    g.E = keep; line = g.hang(goal + up * .002 * s, up, length * s, clear=.024, weight=18.); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]); at = lambda q: np.array([np.interp(q * s, d, line[:, k]) for k in range(3)])
    with carried(g, line, .9, rests=.06 * s):
        g.tube(line[:np.searchsorted(d, .050 * s) + 1], .0185 * s, "slick", sides=8, segs=4, shade=.9)
        for q, w in ((.009, 1.16), (.025, 1.10), (.041, 1.06)): binding(g, at(q), at(q + .006) - at(q - .006), .0190 * w * s, .013 * s, "bead", sides=10)
        i = np.searchsorted(d, .044 * s); full_tail(g, line[i:], .037 * s, segs=10)
    g.hollow = .42; g.mark("knot", at(.025), up, up, .021 * s)


def twin_ridges(g):
    """Parted down the middle, and either side plaited close from the brow right back to the nape, as tight as rope."""
    s = g.size; under(g, lift=.0018, shade=1.25); g.hollow = .46; x0 = lambda z: np.interp(z, [-.08, .0, .08, .16], [.036, .043, .045, .038])
    for sd in (1., -1.): to_ridge(g, lambda z, sd=sd: sd * x0(z), side=sd, middle=True, rows=((1., 0.), (.72, -.0016), (.46, -.0030)), gap=.0215, slant=.45, nape=.9, rise=.5)
    sorted_out(g, floor=.0030, roots=(0, .8, 1., 1.))
    for sd in (1., -1.):
        P, N = trough(g, lambda z, sd=sd: sd * x0(z), .262, start=(sd * 24., g.line(sd * 24.) / s - .004)); low = riding(g, P, N, .0168, .24, begin=.5, per=7, bead=True, rings=((.62, .012, 1.),), tip=.050, clear=.022); g.mark("knot", low[1], g.out(sd * 165., .165 * s)[0], DOWN, .0168 * s)


def knot_ridge(g):
    """Five hard knots in a row from the brow to the nape, like rivets in a helm."""
    s = g.size; under(g, shade=1.2); g.hollow = .46; to_ridge(g, 0., slant=.25, rows=((1., 0.), (.60, -.0018)), tie=.003, nape=1., rise=.5); sorted_out(g, floor=.0034); first = len(g.parts)
    for rho, az, size in ((.056, 0., .0235), (.010, 0., .0262), (.040, 180., .0270), (.088, 180., .0262), (.136, 180., .0240)):
        n = g.out(az, max(rho, .004) * s)[0]; n = unit(n * [0, 1, 1]); c = g.at(az, max(rho, .002) * s); c[0] = g.h.C[0]; binding(g, c + n * .004 * s, n, size * .62 * s, .009 * s, "bead", sides=9); ball(g, c + n * size * .60 * s, n, size * s, strip="twist", every=.13, turns=2.4, segs=18, flat=.85)
        if rho > .15: g.mark("knot", c + n * size * .6 * s, n, DOWN, size * .9 * s)


# ---- Halfling: curls, whatever is done about them

def heaped_curls(g):
    """Clipped short round the ears and the neck, and on top all the curls they ever had."""
    s = g.size; line = lambda a: g.line(a) / s; top = lambda a: np.interp(np.abs(np.mod(np.asarray(a, float) + 180, 360) - 180), [0, 40, 56, 80, 120, 180], [line(0), line(40), .092, .080, .084, .094])
    full = lambda A, R: .0045 + (.022 + .018 * step(.08, .02, R)) * step(-.010, .030, top(A) - R) * (1 - .45 * step(.030, .0, np.abs(line(0) - R)) * step(50, 30, np.abs(A)))
    mop(g, lift=full, keep=lambda a, r: r < top(a), long_=1.05, gap=.0205, tight=1.0, within=lambda a: top(a) + .002, low=lambda a: np.interp(abs(a), [0, 30, 46, 60, 80, 120, 180], [line(0) + .024, line(30) + .018, line(46) + .004, .112, .102, .108, .120])); g.parts.pop(0); g.close = {k - 1: v for k, v in g.close.items() if k > 0}          # the dark layer, for:
    g.cap("shade", lift=.0030 * s, shade=.9, fade=.010 * s, inset=.003 * s, region=lambda a, r: step(.004, -.004, r / s - top(a))); clipped(g, 1.06)


def long_spirals(g):
    """Never cut and never combed: spirals to the shoulder and below, from all over the head at once."""
    s = g.size; g.soften, g.hollow = .46, .50; under(g, edge=False, shade=.9); g.edging(deep=.018, shade=.95); line = lambda a: g.line(a) / s; rng = g.rng
    g.form(lift=rising(g, lambda A, R: .018 + .016 * step(.03, .12, R) + .006 * step(.05, .01, R), .040), cling=.10, clear=.022, smooth=2.); g.shell(lambda a: line(a) + .002 - .030 * (54 < abs(a) < 108), "curls", off=-.0135, shade=.62, patch=.060, cols=26, rows=9)
    az, r = ring(g, .030, lambda a: line(a) * .72); m = np.abs(az) > 74; az, r = az[m], r[m]; g.layer(g.comb_out(az, r, fall(g, 0, wander=.1), (.190 - r / s * .5) * s, steps=24), .036, ["wave0", "wave1"], off=-.0150, levels=DEEP_FALLS, wide=2, shade=.62, emerge=.02, least=.060 * s, sway=.6)
    for b, (k, gap, L, off) in enumerate(((.92, .0225, .190, -.007), (.64, .0225, .225, -.003), (.38, .0230, .250, .0005), (.17, .0200, .265, .003))):
        az, r = ring(g, gap, lambda a: line(a) * k); m = ~((np.abs(az) > 78) & (np.abs(az) < 104) & (k > .8)); az, r = az[m], r[m]; n = len(az); x = r / s * np.sin(np.radians(az)); side = np.where(np.abs(az) < 105, np.where(x > .004, 1., -1.), 0.); fore = np.abs(az) < 84
        ps = g.comb_out(az, r, outward(g, fall(g, side if b > 1 else 0, wander=.30, per=.10, before=fore & (np.abs(az) > 44) & (rng.random(n) < .75), over=1.1, behind=.55), np.abs(az) > 100, .070, .150), (L - (r / s - .02) * .6) * s * rng.uniform(.80, 1.12, n), steps=30, keep=.55); big = rng.uniform(.82, 1.20, n)
        curling(g, ps, off=off + rng.uniform(-.0025, .0030, n), emerge=.018, radius=.0086 * big, width=.0165 * big, pitch=.0385 * big, turn=rng.choice([-1., 1.], n), begin=rng.uniform(0, 6.3, n), per=6, shade=(.93 + .035 * b) * rng.uniform(.92, 1.08, n), sway=.55, slack=.10, tip=.7)
    n = 16; t = np.arange(n) * 2.39996; P = g.spot(180., .012 * s) + np.stack([np.cos(t), 0 * t, np.sin(t)], -1) * (.040 * np.sqrt((np.arange(n) + .5) / n) * s)[:, None]; az, r, _ = g.h.flat(P)          # and short ones all ways over the crown, or it lies open there
    curling(g, g.comb_out(az, r, tumbling(g, .9)(n), rng.uniform(.060, .095, n) * s, steps=16, keep=.5), off=rng.uniform(.002, .007, n), emerge=.010, radius=.0080, width=.0155, pitch=.0340, turn=rng.choice([-1., 1.], n), begin=rng.uniform(0, 6.3, n), per=6, shade=1.05, sway=.2, slack=.1)
    brow_curls(g, n=6, lo=-46, hi=46, length=(.030, .052), lift=.016, back=.004)


def bramble_tail(g):
    """Pulled up behind in one handful and tied before it could get away. The front did."""
    s = g.size; under(g); to = (180., .062); goal = drawn(g, to, puff=.003, rows=((1., 0.), (.60, -.0022), (.28, -.0034)), gap=.022, strips=("slick",)); sorted_out(g); n = unit(np.array([0, .80, .75])); binding(g, goal + n * .008 * s, n, .0200 * s, .018 * s, "cord"); g.mark("knot", goal + n * .008 * s, n, n, .0200 * s)
    g.hollow = .46; burst(g, goal + n * .010 * s, n, .088 * s, n=62, big=1.02, shade=1.03, core=.38); brow_curls(g, n=10, lo=-58, hi=58)
    for sd in (1., -1.):
        for a, L in ((58., .085), (66., .065), (136., .045), (160., .040)): r = g.line(sd * a) - .008 * s; p = g.spot(sd * a, r, .004 * s); o = g.out(sd * a, r)[0]; q = g.hang(p, o * .3 + DOWN, L * s, clear=.008, weight=30., steps=12); curl(g, q, np.broadcast_to(o, q.shape), radius=.0056, width=.0100, pitch=.0220, turn=sd, begin=g.rng.uniform(0, 6), sway=.3, slack=.2)


def stub_plaits(g):
    """Two short plaits that stand out behind the ears, as far as hair like this will plait, and then it is curls again."""
    s = g.size; under(g, lift=.0018); g.hollow = .5
    for sd, (goal, n) in zip((1., -1.), halves(g, (122., .150))):
        line = g.hang(goal + n * .004 * s, n * 1.0 + np.array([sd * .25, .05, .15]), .098 * s, clear=.016, weight=7.); L = len(line); 
        with carried(g, line, .30): braid(g, line[:int(L * .86)], ([0, .12, .6, 1.], [.0150 * s, .0210 * s, .0195 * s, .0130 * s]), shade=1.02, sides=5); k = int(L * .86); binding(g, line[k - 1], line[k] - line[k - 3], .0125 * s, .014 * s, "cord")
        burst(g, line[int(L * .86)], unit(line[-1] - line[-5]), .042 * s, n=24, big=.80, sway=.30, droop=.8, core=.30); g.mark("knot", line[1], n, DOWN, .0150 * s); g.mark("end", line[int(L * .80)], g.facing(line)[int(L * .80)], line[-3] - line[-6], .0140 * s)
    brow_curls(g, n=10, lo=-58, hi=58)


def haystack(g):
    """Straight, thick, the colour of whatever it was last slept in, and pointing every way at once."""
    s = g.size; line = lambda a: g.line(a) / s; under(g, edge=False); g.edging(deep=.016, where=lambda a: abs(a) < 80 or abs(a) > 112); g.soften, g.hollow = .54, .42; rng = g.rng
    g.form(lift=lambda A, R: .0170 + .0125 * step(.11, .03, R) + .004 * step(.10, .15, R) * step(60, 90, np.abs(A)) - .007 * step(.17, .21, R), cling=.22, clear=-1, ears=True)
    low = lambda a: np.interp(abs((a + 180) % 360 - 180), [0, 22, 40, 52, 62, 76, 100, 130, 180], [line(0) + .036, line(22) + .038, line(40) + .036, .172, .192, .194, .200, .216, .226])
    trimmed(g, lambda a, r: np.interp(r, [.02, .07, .12, .18], [.135, .120, .090, .055]), lambda a: low(a) + rng.uniform(-.016, .010), gap=.0175, width=.0175, wild=.55, turn=.42, up=.0042, deep=.0120, bins=6, odds=[.28, .26, .26, .10, .10], part=.20, segs=5)
    n = 46; az = rng.uniform(-180, 180, n); r = rng.uniform(.010, .120, n) * s; m = ~((np.abs(az) < 44) & (r > .05 * s)); az, r = az[m], r[m]; n = len(az); own = rng.normal(0, 1.1, n)          # straws
    def go(p, a_, rho, d, N): a = np.radians(a_); return np.stack([np.sin(a), 0 * a, -np.cos(a)], -1) * .9 + np.stack([np.cos(a), 0 * a, np.sin(a)], -1) * own[:, None] + DOWN * .55 * step(.05, .10, rho / s)[:, None]
    g.layer(g.comb_out(az, r, go, rng.uniform(.050, .088, n) * s, steps=12, keep=.6), rng.uniform(.009, .016, n), ["wisp0", "lock1", "lock2"], off=.001, segs=4, wide=2, shade=1.04 + rng.normal(0, .05, n), tilt=0., emerge=.012, early=0., sway=.3, lifts=lambda d: .019 * (d / .06) ** 1.7)


# ---- Knott: below the bare crown

def standing_tail(g, length=.36):
    """Drawn up behind the bare crown, wound with cord until it stands, and over from there like a fall from a cliff."""
    s = g.size; under(g); to = (180., .112); goal = drawn(g, to, tie=.014); sorted_out(g); n = unit(g.out(*to)[0] * .55 + np.array([0, 1., .15])); first = len(g.parts)
    line = g.hang(goal + n * .002 * s, n, length * s, clear=.026, weight=12.); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]); i = int(np.searchsorted(d, .066 * s))
    with carried(g, line, .9, rests=.07 * s):
        g.tube(line[:i + 1], ([0, .12, .5, .9, 1.], [.0190 * s, .0205 * s, .0180 * s, .0190 * s, .0165 * s]), "cord", sides=9, segs=7, mask=1., every=.036 * s); full_tail(g, line[i - 1:], .040 * s, segs=10); binding(g, line[i], line[i + 1] - line[i - 1], .0200 * s, .010 * s, "bead", sides=10)
    g.hollow = .42; g.mark("knot", line[1], n, n, .0200 * s); g.stays_round(first)
    for sd in (1., -1.): a = sd * 60.; r = g.line(a) - .022 * s; q = g.hang(g.at(a, r), g.out(a, r)[0] * .25 + DOWN, .15 * s, clear=.012, weight=30.); rope(g, q, .0080 * s, bead=True, tip=.028, every=.20, sway=.35)


def ram_coils(g):
    """Each side plaited thick and wound round the ear like the horn of a mountain ram."""
    s = g.size; under(g); ear = g.h.spec["ear"]; places = halves(g, (128., .124), tie=.014); first = len(g.parts)
    for sd, (goal, _) in zip((1., -1.), places):
        o = unit(g.out(sd * (ear[0] + 6), ear[1] * s)[0] * [1, 0, 1]); c = g.spot(sd * (ear[0] + 6), (ear[1] + .002) * s, .004 * s); up = np.array([0, 1., 0]); fore = unit(np.cross(up, o)); fore = fore * np.sign(-fore[2])
        # Out from behind above the ear, down, under it, up before it, and round once more inside that, further and further out.
        t = np.linspace(0, 1, 80); an = np.radians(142. + 500 * t); r = (.0560 - .0380 * t ** .9) * s; out = (.006 + .034 * t ** 1.1) * s
        pts = c + fore * (np.cos(an) * r)[:, None] + up * (np.sin(an) * r * 1.05)[:, None] + o * out[:, None]; pts[:8] = goal + (pts[:8] - goal) * np.linspace(0, 1, 8)[:, None]; pts = ndimage.gaussian_filter1d(pts, 2., axis=0, mode="nearest")
        for e in range(len(pts)):
            gap, nn, _ = g.near(pts[e]); need = .013 * s * (1 - .4 * t[e])
            if gap < need: pts[e] += nn * (need - gap)
        pts = ndimage.gaussian_filter1d(pts, 1.5, axis=0, mode="nearest"); face = unit(o * .9 + unit(pts - c) * .6); braid(g, pts[:-3], ([0, .08, .22, .8, 1.], [.014 * s, .0215 * s, .0225 * s, .0150 * s, .0090 * s]), N=face[:-3], shade=1.03, squash=.9, per=7); binding(g, pts[-4], pts[-2] - pts[-7], .0100 * s, .012 * s, "bead", sides=8)
    g.stays_round(first)


def stone_ring(g):
    """Seven knots round the bare crown, one for every stone in the ring."""
    s = g.size; under(g, shade=1.25); g.hollow = .45; places = [(sd * a, r) for a, r in ((57., None), (101., None), (144., None)) for sd in (1., -1.)] + [(180., None)]; line = lambda a: g.line(a) / s; mid = lambda a: float(g.top_line(a)) + np.interp(abs(a), [57, 101, 144, 180], [.044, .032, .044, .052]); spots = [(a, mid(a)) for a, _ in places]
    centre = [g.spot(a, r * s) for a, r in spots]; was = len(g.parts)
    for k, (a, r) in enumerate(spots):
        mine = lambda az, rho, k=k: int(np.argmin([np.linalg.norm(g.spot(az, rho * s) - c) for c in centre])) == k and (abs(az) > 68 or rho > float(g.top_line(az)) + .016)          # not from the very corner of it in front
        drawn(g, (a, r), keep=mine, gap=.0150, width=.022, tie=.010, segs=4, meet=1.25, bare=((1., 0.), (.75, .0002), (.48, .0004), (.22, .0006), (.06, .0008)))
    sorted_out(g, was, floor=.0034); first = len(g.parts)
    for a, r in spots:
        n = unit(g.out(a, r * s)[0] + np.array([0, .30, 0])); size = .0265 if abs(a) > 70 else .0230; c = g.at(a, r * s); binding(g, c + n * .003 * s, n, size * .60 * s, .008 * s, "cord"); ball(g, c + n * size * .76 * s, n, size * s, strip="twist", every=.12, turns=2.3, segs=12, flat=.95)
    g.mark("knot", g.at(180., .165 * s), g.out(180., .165 * s)[0], DOWN, .006 * s); g.stays_round(first)


def bound_locs(g):
    """Locs drawn back from the temples and the rim of the crown, bound twice behind, and as thick as a mooring rope below."""
    s = g.size; under(g, shade=.85); line = lambda a: g.line(a) / s; to = (180., .140); g.form(lift=.0066, cling=.5, clear=.010, ears=False); goal = g.at(to[0], to[1] * s); n = unit(g.out(*to)[0] + np.array([0, .10, 0])); rng = g.rng
    az, r = [], []
    for sd in (1., -1.):
        e = np.arange(float(g.top_line(58)) + .012, min(line(58) - .006, .126), .0165); w = np.arange(66., 176, 11.5); v = np.arange(118., 176, 13.); az += [np.full(len(e), sd * 57.), sd * w, sd * v]; r += [e * s, (g.top_line(w) + .006) * s, np.array([line(q) - .006 for q in v]) * s]
    az, r = np.concatenate(az), np.concatenate(r); dist = np.linalg.norm(g.at(az, r) - goal, axis=1); first = len(g.parts)
    for q in g.comb_out(az, r, lambda p, a, rho, d, N: unit(goal - p), np.minimum(dist * 1.05 + .02 * s, .36 * s), steps=22, keep=.25):
        q = over_ears(g, stop(g, q, goal, .016 * s)); P, N = g.frame(q[:, 0], q[:, 1]); rad = rng.uniform(.0078, .0096) * s; g.tube(P + N * .0022 * s, ([0, .10, .8, 1.], [rad * .6, rad, rad, rad * .8]), "loc", sides=5, segs=max(int(len(q) / 2.6), 4), normal=N, even=False, every=.26 * s, shade=rng.uniform(.92, 1.08), squash=.8, begin=rng.random() * .4)
    c = goal + n * .014 * s; binding(g, c, n + DOWN * .5, .0245 * s, .018 * s); g.mark("knot", c, n, DOWN, .0245 * s); spine_ = g.hang(c, n * .7 + DOWN * .5, .44 * s, clear=.032, weight=18.); m = 15; d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(spine_, axis=0), axis=1))]); t = d / d[-1]; face = g.facing(spine_); D = unit(np.gradient(spine_, axis=0)); B = unit(np.cross(D, face)); F = unit(np.cross(B, D)); wide = np.interp(t, [0, .10, .30, .34, .40, .7, 1.], [.013, .026, .020, .017, .021, .032, .036]) * s
    with carried(g, spine_, .8, rests=.03 * s):
        for i in range(m):
            inner = i >= 10; a = 2 * np.pi * (i + rng.normal(0, .12)) / (5 if inner else 10) + inner * .3; k = .42 if inner else 1.; cut = int(len(spine_) * rng.uniform(.80, 1.)); P = spine_ + (B * np.cos(a) * 1.15 + F * np.sin(a) * .72) * (wide * k)[:, None]
            for e in range(1, len(P)):
                gap, nn, _ = g.near(P[e])
                if gap < .010 * s: P[e] += nn * (.010 * s - gap)
            rad = rng.uniform(.0078, .0098) * s; g.tube(P[:cut], ([0, .08, .9, 1.], [rad * .8, rad, rad * .95, rad * .5]), "loc", sides=5, segs=10, normal=unit(B * np.cos(a) + F * np.sin(a))[:cut], even=False, every=.28 * s, begin=rng.random() * .4, shade=rng.uniform(.88, 1.08) * (.85 if inner else 1.), sway=.8)
            if i % 4 == 1 and not inner: g.mark("end", P[cut - 3], unit(B[cut - 3] * np.cos(a) + F[cut - 3] * np.sin(a)), P[cut - 1] - P[cut - 3], rad)
        j = int(np.argmin(np.abs(t - .335))); binding(g, spine_[j], spine_[j + 1] - spine_[j - 1], .0270 * s, .022 * s)
    g.stays_round(first)


def rope_twists(g):
    """Two-strand twists all round, cut to the jaw, swinging with every step."""
    locs(g, length=.235, n_gap=.0300, strip="twist", thick=(.0068, .0084), sides=5, every=.13, beads=.16, ragged=.012, tip=.30, temples=5)


PEOPLES = {42: page_cut, 43: half_knot, 44: side_parting, 45: ridge_plait, 46: sea_blown, 47: high_tail, 48: falling_plait, 49: heron_knot, 50: temple_cords, 51: feathered,
           52: war_plait, 53: bristle, 54: ringed_tail, 55: twin_ridges, 56: knot_ridge, 57: heaped_curls, 58: long_spirals, 59: bramble_tail, 60: stub_plaits, 61: haystack,
           62: standing_tail, 63: ram_coils, 64: stone_ring, 65: bound_locs, 66: rope_twists}
STYLES.update(PEOPLES)
