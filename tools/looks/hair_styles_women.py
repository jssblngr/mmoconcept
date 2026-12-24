"""More hairstyles for the women, on the same pattern as hair_styles.py: a form, then rings of locks over it.

A positive way round (az) is her right. Numbers are metres on a human head."""
import numpy as np

from hair_styles import *

SHORT = [.40, .20, .30, .05, .05]


def hem(g, paths, low):
    """Cut combed locks off where they reach low(az), measured down from the crown. None shorter than four steps."""
    out = []
    for q in paths:
        past = q[:, 1] > np.array([low(a) for a in q[:, 0]]) * g.size; i = int(np.argmax(past)) if past.any() else len(q) - 1
        out.append(q[:max(i, 4) + 1])
    return out


def carried(g, pts, sway=1., soft=.045):
    """Everything laid while this is open hangs as one, along pts. sway: how freely its end swings. Little, for
    what lies before the shoulder: hair flies back as she runs, and that would be into her."""
    class Hold:
        def __enter__(self): self.a = len(g.parts)
        def __exit__(self, *_): g.whole.append((self.a, len(g.parts), pts, soft, sway))
    return Hold()


def rising(g, high, wide=.046):
    """Close to the skin where it leaves the face, and only then as full as high(A, R) says."""
    line = lambda A: g.line(A) / g.size
    return lambda A, R: high(A, R) * (1 - .66 * (1 - step(.0, wide, np.abs(line(A) - R))) * (1 - step(84, 108, np.abs(A))))


def pixie(g):
    """Cropped close at the nape, longer on top, and swept across the brow to her left."""
    s = g.size; under(g, edge=False); g.edging(where=lambda a: 50 < abs(a) < 78 or abs(a) > 106)
    line = lambda a: g.line(a) / s; part = 34.
    g.form(lift=lambda A, R: .0105 + .0085 * (1 - step(.03, .105, R)) * step(150, 60, np.abs(A)) + .004 * step(90, 140, np.abs(A)) * step(.05, .10, R) - .0055 * step(.13, .185, R) - .002 * step(.10, .13, R) * step(120, 90, np.abs(A)), cling=.5, clear=-1, ears=False)
    seed = g.rng.uniform(0, 6.3, 3)
    # Down to a point before each ear, over the top of it, and close to the neck behind.
    low = lambda a: np.interp(abs((a + 180) % 360 - 180), [0, 40, 58, 66, 74, 84, 104, 116, 140, 180], [.150, .150, line(58) + .012, line(66) + .026, line(74) + .024, line(84) + .008, line(104) + .007, line(116) + .010, line(140) + .010, line(180) + .016])
    def go(p, az, rho, d, N):
        r = rho / s; a = np.radians(az); round_ = np.abs(az); f = np.zeros_like(p)
        out = np.stack([np.sin(a), 0 * a, -np.cos(a)], -1); top = 1 - step(.050, .095, r); ahead = 1 - step(62, 104, round_)
        f += out * (.55 + .5 * top)[:, None]; f[:, 1] -= .25 + .9 * step(.05, .10, r)
        # Over from the parting at her right: across the crown and the brow to her left.
        over = ahead * (1 - step(.10, .13, r)) * step(part + 18, part - 6, az); f[:, 0] -= 1.15 * over; f[:, 2] -= .30 * over * (1 - step(-40, -62, az) * 0 - step(40, 64, round_))
        f[:, 2] -= .28 * step(62, 76, round_) * step(108, 92, round_) * step(.08, .12, r)          # forward a little, over the top of the ear
        f[:, 0] -= .55 * np.sign(az) * step(118, 150, round_) * step(.12, .17, r)                    # in toward the middle of the nape
        return f + swayers(g, az, d, .06 * s, .20, seed)
    n = 0
    for b, (k0, k1) in enumerate(((.88, 1.), (.68, .84), (.46, .62), (.22, .40), (.03, .16))):
        az, r = [], []
        for k in (k0, k1) if b in (1, 2) else ((k0 + k1) / 2,):
            a_, r_ = ring(g, .0215 if b else .0235, lambda a, k=k: line(a) * k); az.append(a_); r.append(r_)
        az, r = np.concatenate(az), np.concatenate(r)
        if b == 0: m = np.abs(az) > 54; az, r = az[m], r[m]          # the brow has its own, last
        L = np.interp(np.abs(az), [0, 60, 90, 130, 180], [.085, .070, .062, .064, .070]) * s * g.rng.uniform(.8, 1.15, len(az))
        paths = hem(g, g.comb_out(az, r, go, L, steps=14, keep=.45), low)
        g.layer(paths, .0245 * g.rng.uniform(.8, 1.25, len(az)), LOCKS, odds=SHORT, off=-.0072 + .0018 * b + g.rng.uniform(-.0006, .0010, len(az)), segs=4, wide=3 if b > 1 else 2, shade=.94 + .02 * b + g.rng.normal(0, .06, len(az)),
                tilt=.09 * np.where(az < part, -1., 1.), emerge=.013, early=0., sway=.12, lifts=lambda d: .0035 * (d / .07) ** 2)
    # The fringe: from the parting and along the brow, long, one over the next, ending above her left eye.
    az = np.array([-46., -33, -20, -7, 6, 18, 28]); r = np.array([line(a) - .010 for a in az]); az2 = np.array([-40., -26, -12, 2, 15, 26, 33]); r2 = np.array([line(a) * k for a, k in zip(az2, (.70, .62, .58, .56, .56, .60, .70))])
    for b, (a_, r_, L) in enumerate(((az, r, [.040, .052, .062, .070, .076, .078, .072]), (az2, r2, [.070, .082, .094, .100, .102, .100, .092]))):
        def across(p, az_, rho, d, N):
            f = np.zeros_like(p); f[:, 0] = -1.; f[:, 1] = -.42 - .75 * step(-10, -46, az_); f[:, 2] = -.32 * (1 - step(-30, -58, az_)) + 1.1 * step(-44, -62, az_); return f + swayers(g, az_, d, .07 * s, .10, seed)
        paths = hem(g, g.comb_out(a_, r_ * s, across, np.array(L) * s * g.rng.uniform(.94, 1.06, 7), steps=16, keep=.5), lambda a: np.interp(a, [-80, -62, -48, -30, 0, 40], [line(-70) + .020, .124, .124, .116, .106, .104]))
        g.layer(paths, .029 * g.rng.uniform(.88, 1.15, 7), ["lock0", "lock1", "lock2"], off=.0005 + .0016 * b + .0005 * np.arange(7), segs=6, wide=3, tilt=-.10, shade=1.0 + g.rng.normal(0, .035, 7), emerge=.012, early=0., sway=.16, lifts=lambda d: .003 * np.sin(np.clip(d / .08, 0, 1) * 3.1))


def shoulder_plait(g, length=.43):
    """Drawn over from a parting at her right into one thick plait, brought forward over her left shoulder."""
    s = g.size; under(g); side = -1.; to = (side * 128, .178); line = lambda a: g.line(a) / s; part = 30.
    puff = rising(g, lambda A, R: .0085 + .0065 * step(.025, .075, R) * step(.20, .15, R))
    goal = drawn(g, to, puff=0., lift=puff, taper=.5, rows=((1., 0.), (.60, -.0024), (.28, -.0040)))
    # The parting, brow to crown: what grows along it lies over to either side.
    z = np.linspace(-(line(part) * np.cos(np.radians(part)) - .003), .030, 7)
    for sd in (1., -1.):
        x = line(part) * np.sin(np.radians(part)) * (1 - .55 * step(-.07, .03, z)) + sd * .0022; az = np.degrees(np.arctan2(x, -z)); r = np.hypot(x, z) * s; P = g.at(az, r); dist = np.linalg.norm(P - goal, axis=1)
        away = np.array([sd * .9, 0, .55 if sd > 0 else 0.]); ps = g.comb_out(az, r, lambda p, a, rho, d, N: unit(goal - p) * (.35 + .65 * step(.03, .09, d / s))[:, None] + away * (1 - step(.03, .10, d / s))[:, None], np.minimum(dist * 1.5 + .02 * s, .34 * s), steps=22, keep=.3)
        g.layer([over_ears(g, stop(g, q, goal, .012 * s)) for q in ps], .036, ["slick"], off=-.0034 + .0004 * np.arange(7)[::-1], segs=7, wide=3, tilt=.05 * sd, bulge=.02, emerge=.010, meet=1.7, sway=0., early=0., hold=.001, cover=(.045, 1.), shade=1.0, brow=EAR)
    n = g.out(to[0], to[1] * s)[0]
    def pull(p, d):
        # Down the side of the neck to the shoulder, over it, and then straight down before it.
        ahead = step(.055 * s, .125 * s, d) * step(-.105 * s, -.035 * s, p[2] - g.h.C[2]); return np.array([-side * 9. * step(.10 * s, .20 * s, d), 0, -58.]) * ahead
    hang = g.hang(goal + n * .006 * s, n * .30 + np.array([side * .30, -1, -.10]), length * s, clear=.023, weight=22., pull=pull)
    with carried(g, hang, .16): rope(g, hang, .0225 * s, every=.38, segs=17, tip=.066)
    binding(g, hang[1], hang[3] - hang[0], .0180 * s, .015 * s)
    temple_wisps(g, .115, n=2)


def ribbon_of(g, P, N, half, tile, every, mask=1., shade=1.05, rows=4, puff=.35, flip=False, closed=True, start=0.):
    """A band of cloth along a line of points, its flat side to N, a little rounded across. half: its half width at each."""
    around = np.linalg.norm(np.diff(P, axis=0), axis=1).sum(); every = around / max(round(around / every), 1) if closed else every          # it meets itself behind without a seam
    up = np.gradient(P, axis=0)
    if closed: up[0] = up[-1] = P[1] - P[-2]
    up = unit(up); across = unit(np.cross(N, up)); half = np.broadcast_to(np.asarray(half, float), (len(P),)); x, y, w, h_ = SHEET[tile]; V, U, Q, T = [], [], [], []; run = start
    for i in range(len(P) - 1):
        long_ = np.linalg.norm(P[i + 1] - P[i]) / every; u0 = run % 1; u1 = u0 + long_; run += long_
        if u1 > 1: u0, u1, run = 0., long_, long_
        n = len(V)
        for j, u in ((i, u0), (i + 1, u1)):
            for q in np.linspace(-1, 1, rows):
                V.append(P[j] + across[j] * half[j] * q + N[j] * half[j] * puff * (1 - q * q)); Q.append(unit(N[j] + across[j] * q * .75)); U.append(((x + 1 + (w - 2) * ((-q if flip else q) * .5 + .5)) / SHEET_SIZE, (y + 1 + (h_ - 2) * u) / SHEET_SIZE))
        for q in range(rows - 1): T += [[n + q, n + q + rows, n + q + rows + 1], [n + q, n + q + rows + 1, n + q + 1]]
    g.add(V, T, Q, U, shade=np.full(len(V), shade), sway=np.zeros(len(V)), mask=mask)


def headwrap(g):
    """A length of printed cloth wound round and round over hair put up behind, and tucked into a knot before."""
    s = g.size; under(g); line = lambda a: g.line(a) / s; g.soften, g.hollow = .30, .50
    # A little of the hair shows before the cloth, combed back under it.
    az = np.linspace(-66, 66, 13); r = np.array([line(a) - .002 for a in az]); g.form(lift=.0062, cling=.5, clear=.010, ears=False)
    g.layer(g.comb_out(az, r * s, lambda p, a, rho, d, N: np.stack([.25 * np.sin(np.radians(a)), .8 + 0 * a, .8 + 0 * a], -1), .050 * s, steps=10, keep=.4), .030, ["slick"], off=0., segs=3, wide=3, tilt=.05, bulge=.015, emerge=.014, sway=0., early=0., rim=.002, meet=1.5, hold=.001, shade=1.02)
    # The hair put up beneath makes it full high up behind. At its edge it lies close.
    a_ = lambda A: np.abs(np.mod(np.asarray(A, float) + 180, 360) - 180)
    fine = np.arange(0, 181.); e_ = ndimage.gaussian_filter1d(np.interp(fine, [0, 30, 55, 72, 90, 106, 124, 150, 180], [line(0) - .012, line(30) - .014, .098, .106, .113, .128, .158, .186, .192]), 7., mode="nearest"); edge = lambda a: np.interp(a_(a), fine, e_)
    def full(A, R):
        up = .0125 + .044 * np.exp(-((a_(A) - 180) / 84) ** 2) * np.exp(-((R - .058) / .052) ** 2) + .024 * np.exp(-(R / .060) ** 2); d = np.maximum(edge(A) - R, 0); return .0060 + (up - .0060) * step(-.004, .042, d)
    g.form(lift=full, cling=.9, clear=.012, ears=False, smooth=1.6)
    # The ground of it, gathered toward the crown, so that nothing shows between the turns.
    az = np.linspace(-180, 180, 25); V, U, Q, T = [], [], [], []; x, y, w, h_ = SHEET["cloth"]; m = 7
    for i, a in enumerate(az):
        rr = np.linspace(.0, edge(a) - .003, m); P, N = g.frame(np.full(m, a), np.maximum(rr, .002) * s); fold = .0016 * (-1) ** i * step(.0, .02, rr)
        for k in range(m): V.append(P[k] + N[k] * (fold[k] - .0012) * s); Q.append(N[k]); U.append(((x + 1 + (w - 2) * (.36 + .16 * (i % 2))) / SHEET_SIZE, (y + 1 + (h_ - 2) * (.08 + k * .13)) / SHEET_SIZE))
    for i in range(len(az) - 1):
        for k in range(m - 1): a = i * m + k; T += [[a, a + 1, a + m + 1], [a, a + m + 1, a + m]]
    g.add(V, T, Q, U, shade=np.array([.86 + .20 * (i % 2) for i in range(len(az)) for _ in range(m)]), sway=np.zeros(len(V)), mask=1.)
    # The turns, from the crown outwards: each dips to one side of the brow and rises to the other, so they cross before.
    turns = ((.020, .036, 0., .015), (.040, .078, 26., .021), (.050, .100, -26., .022), (.070, .134, 34., .023), (.078, .150, -34., .023), (None, None, 0., .015))
    for b, (front, back, skew, half) in enumerate(turns):
        a = np.linspace(-180, 180, 33)
        if front is None: r = np.array([edge(q) - .0105 for q in a])
        else: r = front + (back - front) * step(10, 165, a_(a)) + .020 * np.sin(np.radians(a)) * np.sign(skew) * (abs(skew) / 34) * step(170, 90, a_(a)); r = np.minimum(r, [edge(q) - .015 for q in a])
        P, N = g.frame(a, r * s); P = P + N * (.0002 + .0011 * b) * s; P[-1] = P[0]; N[-1] = N[0]
        ribbon_of(g, P, N, half * s, "cloth", .34 * s, flip=b % 2 == 1, puff=.26, start=.23 * b, shade=.98 + .02 * b)
    # Tucked in front, a little to her left: the end wound into a knot, with a short tail standing out of it.
    a0, r0 = -13., line(-13) - .036; P, N = g.frame(np.array([a0]), np.array([r0 * s])); c, n = P[0] + N[0] * .013 * s, N[0]; up = unit(np.array([0, 1., 0]) - n * n[1]); sd = np.cross(n, up)
    t = np.linspace(0, 1, 26); an = t * 1.45 * 2 * np.pi + .4; rr = .021 * s * (1 - .70 * t); pts = c + sd * (np.cos(an) * rr)[:, None] + up * (np.sin(an) * rr)[:, None] + n * (.017 * s * t)[:, None]
    g.tube(pts, ([0, .2, .8, 1.], [.008 * s, .0125 * s, .012 * s, .006 * s]), "cloth", sides=6, segs=13, normal=unit(n * .7 + unit(pts - c) * .7), mask=1., every=.12 * s, shade=1.06, squash=.85)


WOMEN = {22: pixie, 24: shoulder_plait, 36: headwrap}
STYLES.update(WOMEN)
FULL = FULL + (36,)
