"""More hairstyles for the women, on the same pattern as hair_styles.py: a form, then rings of locks over it.

A positive way round (az) is her right. Numbers are metres on a human head."""
import numpy as np

from hair_styles import *

DYED = .75          # cloth of the chosen colour: hair.gdshader
SHORT = [.40, .20, .30, .05, .05]


def hem(g, paths, low):
    """Cut combed locks off where they reach low(az), measured down from the crown. None shorter than four steps."""
    out = []
    for q in paths:
        past = q[:, 1] > np.array([low(a) for a in q[:, 0]]) * g.size; i = int(np.argmax(past)) if past.any() else len(q) - 1
        out.append(q[:max(i, 4) + 1])
    return out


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
    low = lambda a: np.interp(abs((a + 180) % 360 - 180), [0, 40, 58, 66, 74, 84, 104, 116, 140, 180], [line(0) + .062, line(40) + .034, line(58) + .012, line(66) + .026, line(74) + .024, line(84) + .008, line(104) + .007, line(116) + .010, line(140) + .010, line(180) + .016])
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
        paths = hem(g, g.comb_out(a_, r_ * s, across, np.array(L) * s * g.rng.uniform(.94, 1.06, 7), steps=16, keep=.5), lambda a: np.interp(a, [-80, -62, -48, -30, 0, 40], [line(-70) + .020, line(0) + .034, line(0) + .033, line(0) + .026, line(0) + .017, line(0) + .015]))
        g.layer(paths, .029 * g.rng.uniform(.88, 1.15, 7), ["lock0", "lock1", "lock2"], off=.0005 + .0016 * b + .0005 * np.arange(7), segs=6, wide=3, tilt=-.10, shade=1.0 + g.rng.normal(0, .035, 7), emerge=.012, early=0., sway=.16, lifts=lambda d: .003 * np.sin(np.clip(d / .08, 0, 1) * 3.1))


def shoulder_plait(g, length=.43):
    """Drawn over from a parting at her right into one thick plait, brought forward over her left shoulder."""
    s = g.size; under(g, lift=.0018); g.flush = .0070; side = -1.; to = (side * 128, .178); line = lambda a: g.line(a) / s; part = 30.
    # The parting, brow to crown: what grows along it lies over to either side, and rises slowly from it.
    along = lambda z: line(part) * np.sin(np.radians(part)) * (1 - .55 * step(-.07, .03, z))
    def puff(A, R):
        x, z = R * np.sin(np.radians(A)), -R * np.cos(np.radians(A)); near = step(.040, .002, np.abs(x - along(z))) * step(.075, .040, z) * float(g.full)
        return rising(g, lambda A, R: .0085 + .0065 * step(.025, .075, R) * step(.20, .15, R))(A, R) * (1 - .66 * near)
    goal = drawn(g, to, puff=0., lift=puff, taper=.5, rows=((1., 0.), (.60, -.0024), (.28, -.0040)), round_=None if g.full else .150)
    if g.full:
        # Behind, on the far side, the locks fan out on their way round: a lower ring so that nothing gapes between them.
        az = np.linspace(84, 192, 8); P = g.at(az, np.full(8, .078 * s)); dist = np.linalg.norm(P - goal, axis=1)
        ps = g.comb_out(az, np.full(8, .078 * s), lambda p, a, rho, d, N: unit(goal - p) + np.array([0, -.35, .25]) * step(.14, .20, np.linalg.norm(goal - p, axis=1) / s)[:, None], dist * 1.3, steps=20, keep=.3)
        g.layer([over_ears(g, stop(g, q, goal, .012 * s)) for q in ps], .040, ["slick"], off=-.0050, segs=6, wide=3, tilt=0., bulge=.012, emerge=.004, meet=1.9, sway=0., early=0., hold=.001, cover=(.045, 1.), shade=1.0, brow=EAR)
    # Nearly flat and level with the lock along the brow, or a hollow gapes behind that one. What goes to her left starts
    # a little to the right, so that it has risen by the time it is seen.
    z = np.linspace(-(line(part) * np.cos(np.radians(part)) - .003), .036, 8)
    for sd in (1., -1.) if g.full else ():
        x = along(z) + (.0022 if sd > 0 else .0090); az = np.degrees(np.arctan2(x, -z)); r = np.hypot(x, z) * s; P = g.at(az, r); dist = np.linalg.norm(P - goal, axis=1)
        away = np.array([sd * .9, 0, .55 if sd > 0 else 0.]); ps = g.comb_out(az, r, lambda p, a, rho, d, N: unit(goal - p) * (.35 + .65 * step(.03, .09, d / s))[:, None] + away * (1 - step(.03, .10, d / s))[:, None], np.minimum(dist * 1.5 + .02 * s, .34 * s), steps=22, keep=.3)
        g.layer([over_ears(g, stop(g, q, goal, .012 * s)) for q in ps], .036, ["slick"], off=-.0006 + .0003 * np.arange(8)[::-1], segs=7, wide=3, tilt=.012 * sd, bulge=.012, emerge=.007, meet=1.8, sway=0., early=0., hold=.001, cover=(.045, 1.), shade=1.0, brow=EAR)
    sorted_out(g, floor=.0030)
    n = g.out(to[0], to[1] * s)[0]
    def pull(p, d):
        # Down the side of the neck to the shoulder, over it, and then straight down before it.
        ahead = step(.055 * s, .125 * s, d) * step(-.105 * s, -.035 * s, p[2] - g.h.C[2]); return np.array([-side * (30. if g.shirted else 9.) * step(.10 * s, .20 * s, d), 0, -58.]) * ahead
    hang = g.hang(goal + n * .006 * s, n * .30 + np.array([side * .30, -1, -.10]), length * s, clear=.023, weight=22., pull=pull)
    rope(g, hang, .0225 * s, every=.38, segs=17, tip=.066, sway=.16)
    binding(g, hang[1], hang[3] - hang[0], .0180 * s, .015 * s); g.mark("knot", hang[1], n, DOWN, .0180 * s)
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
    """A length of printed cloth, of whatever colour is chosen, wound round and round over hair put up behind, and tucked into a knot before."""
    s = g.size; bare = "crown" in g.h.spec; g.full = not bare; under(g); g.full = True; line = lambda a: g.line(a) / s; g.soften, g.hollow = .30, .50
    # A little of the hair shows before the cloth, combed back under it. A Knott's brow is bare.
    az = np.linspace(-66, 66, 13); az = az[np.abs(az) > 50] if bare else az; r = np.array([line(a) - .002 for a in az]); g.form(lift=.0062, cling=.5, clear=.010, ears=False)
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
    g.add(V, T, Q, U, shade=np.array([.86 + .20 * (i % 2) for i in range(len(az)) for _ in range(m)]), sway=np.zeros(len(V)), mask=DYED)
    # The turns, from the crown outwards: each dips to one side of the brow and rises to the other, so they cross before.
    turns = ((.020, .036, 0., .015), (.040, .078, 26., .021), (.050, .100, -26., .022), (.070, .134, 34., .023), (.078, .150, -34., .023), (None, None, 0., .015))
    for b, (front, back, skew, half) in enumerate(turns):
        a = np.linspace(-180, 180, 33)
        if front is None: r = np.array([edge(q) - .0105 for q in a])
        else: r = front + (back - front) * step(10, 165, a_(a)) + .020 * np.sin(np.radians(a)) * np.sign(skew) * (abs(skew) / 34) * step(170, 90, a_(a)); r = np.minimum(r, [edge(q) - .015 for q in a])
        P, N = g.frame(a, r * s); P = P + N * (.0002 + .0011 * b) * s; P[-1] = P[0]; N[-1] = N[0]
        ribbon_of(g, P, N, half * s, "cloth", .34 * s, flip=b % 2 == 1, puff=.26, start=.23 * b, mask=DYED, shade=.98 + .02 * b)
    # Tucked in front, a little to her left: the end wound into a knot, with a short tail standing out of it.
    a0, r0 = -13., line(-13) - .036; P, N = g.frame(np.array([a0]), np.array([r0 * s])); c, n = P[0] + N[0] * .013 * s, N[0]; up = unit(np.array([0, 1., 0]) - n * n[1]); sd = np.cross(n, up)
    t = np.linspace(0, 1, 26); an = t * 1.45 * 2 * np.pi + .4; rr = .021 * s * (1 - .70 * t); pts = c + sd * (np.cos(an) * rr)[:, None] + up * (np.sin(an) * rr)[:, None] + n * (.017 * s * t)[:, None]
    g.tube(pts, ([0, .2, .8, 1.], [.008 * s, .0125 * s, .012 * s, .006 * s]), "cloth", sides=6, segs=13, normal=unit(n * .7 + unit(pts - c) * .7), mask=DYED, every=.12 * s, shade=1.06, squash=.85)


def shorn_side(g):
    """Clipped close on her left from the temple to the nape, and all the rest thrown over to her right, to the shoulder."""
    s = g.size; line = lambda a: g.line(a) / s; g.soften, g.hollow = .80, .42; edge = -.034          # the parting: how far to her left it runs
    shorn = lambda a, r: step(edge + .004, edge - .004, np.sin(np.radians(a)) * r / s)
    g.cap("crop", lift=.0026 * s, shade=1.05, fade=.013 * s, cols=36, rows=7, patch=.075 * s, region=lambda a, r: step(edge + .016, edge + .010, np.sin(np.radians(a)) * r / s))
    g.cap("shade", lift=.0032 * s, shade=1., fade=.010 * s, inset=.003 * s, region=lambda a, r: 1 - shorn(a, r)); g.edging(where=lambda a: 0 < a < 75 or a > 104)
    g.form(lift=rising(g, lambda A, R: .0105 + .013 * step(.02, .09, R)), cling=.24, clear=.022)
    falling = lambda: fall(g, 1., wander=.42, per=.12, before=.45, over=2.0)
    for j, (k, gap, off, wid) in enumerate(((.80, .040, -.0110, .044), (.54, .033, -.0070, .043), (.30, .031, -.0035, .044))):
        az, r = ring(g, gap, lambda a, k=k: line(a) * k if abs(a) > 40 else line(a) * (k + (1 - k) * .55)); m = (np.sin(np.radians(az)) * r / s > edge + .012) & ((k < .45) | (np.abs(az) > 60)); az, r = az[m], r[m]
        L = (.32 + g.rng.normal(0, .022, len(az)) - np.maximum(r / s - .03, 0) * .75) * s
        g.layer(g.comb_out(az, r, falling(), L, steps=32), wid * g.rng.uniform(.88, 1.15, len(az)), LOCKS, odds=[.12, .12, .12, .32, .32], off=off, levels=FALLS, wide=3 if j else 2, tilt=.085, least=wid * 1.5 * s if j < 2 else 0., shade=.93 + .03 * j + g.rng.normal(0, .028, len(az)), emerge=.026)
    # Along the parting, from the brow back, each over the one behind it, lifted a little where it turns.
    n = 11; x = edge + .002; z = np.linspace(-(line(-24) * np.cos(np.radians(24)) - .004), .092, n); az = np.degrees(np.arctan2(np.full(n, x), -z)); r = np.hypot(x, z) * s; back = step(.02, .09, z)
    comb = falling()
    def over(p, a, rho, d, N):
        f = comb(p, a, rho, d, N); f[:, 0] += (1.6 * (1 - back)) * step(.07, .0, d / s); f[:, 2] += .35 * (1 - back) * step(.08, .0, d / s); return f
    L = (.335 - .02 * back + g.rng.normal(0, .015, n)) * s; order = np.arange(n)[::-1] * .0006
    g.layer(g.comb_out(az, r, over, L, steps=34), .040 * g.rng.uniform(.95, 1.15, n), LOCKS, odds=[.12, .12, .12, .32, .32], off=.0004 + order, levels=FALLS, wide=3, tilt=.09, shade=1.02 + g.rng.normal(0, .025, n), emerge=.020, beside=[[q for q in (i - 1, i + 1) if 0 <= q < n] for i in range(n)], lifts=lambda d: .006 * np.exp(-((d - .035) / .03) ** 2))


def halves(g, to, rows=((1., 0.), (.55, -.002)), puff=.0, tie=.012, taper=.42):
    """Parted down the middle, each half drawn to its own place: to is where, on her right. Gives both places."""
    s = g.size; out = []
    for side in (1., -1.):
        at = (side * to[0], to[1]); goal = drawn(g, at, keep=lambda a, r, side=side: a * side > 1.5 and abs(a) < 178, rows=rows, puff=puff, tie=tie, taper=taper)
        z = np.linspace(-(g.line(0.) / s - .002) if g.full else float(g.top_line(178.)) + .003, .200, 12); az = np.degrees(np.arctan2(np.full(12, side * .0025), -z)); r = np.hypot(.0025, z) * s; P = g.at(az, r); dist = np.linalg.norm(P - goal, axis=1)
        ps = g.comb_out(az, r, lambda p, a, rho, d, N: unit(goal - p) + np.array([side * .8, 0, 0]) * (1 - step(.02, .08, rho / s))[:, None], np.minimum(dist * 1.35, .30 * s), steps=22, keep=.3)
        g.layer([stop(g, q, goal, tie * s) for q in ps], .038, ["slick"], off=.0012, segs=6, wide=3, tilt=.05 * side, bulge=.015, shade=.98, emerge=.012, meet=1.6, sway=0., early=0., hold=.001, cover=(.045, 1.))
        out.append((goal, g.out(at[0], at[1] * s)[0]))
    sorted_out(g, floor=.0030, roots=(0, .8, 1., 1.)); return out


def ball(g, c, up, size, strip="plait", turns=2.9, every=.24, segs=24, sides=5, flat=1.):
    """A plait wound up from the foot to the top, round like a ball of wool. c is its middle, size its radius."""
    s = g.size; up = unit(up); side = unit(np.cross(up, [.1, .05, 1.])); fwd = np.cross(side, up); t = np.linspace(0, 1, 70); an = t * turns * 2 * np.pi + .6; a = np.radians(-62 + 146 * t ** .92); q = size * .68
    out = unit(side * (np.cos(an) * np.cos(a))[:, None] + fwd * (np.sin(an) * np.cos(a))[:, None] + up * np.sin(a)[:, None]); pts = c + side * (np.cos(an) * np.cos(a) * q)[:, None] + fwd * (np.sin(an) * np.cos(a) * q)[:, None] + up * (np.sin(a) * q * flat)[:, None]
    g.tube(pts, ([0, .1, .85, 1], [.28 * size, .40 * size, .38 * size, .20 * size]), strip, sides=sides, segs=segs, normal=out, every=every * s, shade=1.03, squash=.85)


def two_knots(g):
    """Parted down the middle and wound into two knots, high up on either side."""
    s = g.size; under(g, lift=.0018)
    for goal, n in halves(g, (108., .044), rows=((1., 0.), (.48, -.002)), taper=.35):
        up = unit(n + np.array([0, .45, .05])); binding(g, goal + up * .003 * s, up, .020 * s, .012 * s); g.mark("knot", goal + up * .003 * s, up, up, .020 * s); ball(g, goal + up * .033 * s, up, .037 * s)
    temple_wisps(g, .10, n=1)


def corkscrew(g, top, length, radius=.0115, wide=.0165, turn=1., begin=0., pitch=.026, shade=1., lean=None, sway=.5):
    """One ringlet: a ribbon of hair wound round a line that hangs from top, clear of what it hangs beside."""
    s = g.size; line = g.hang(top, np.array([0, -1., 0]) if lean is None else lean, length * s, clear=.012, weight=30., steps=16); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]); n = max(int(length / pitch * 5), 6); t = np.linspace(0, 1, n + 1)
    C = np.stack([np.interp(t * L[-1], L, line[:, k]) for k in range(3)], 1); D = unit(np.gradient(C, axis=0)); X = unit(np.cross(D, [.001, .001, 1.])); Y = np.cross(D, X); an = turn * (t * L[-1] / (pitch * s) * 2 * np.pi) + begin
    out = X * np.cos(an)[:, None] + Y * np.sin(an)[:, None]; r = radius * s * np.interp(t, [0, .12, .75, 1.], [.45, 1., 1., .55]); P = C + out * r[:, None]; w = wide * s * np.interp(t, [0, .1, .8, 1.], [.7, 1., 1., .55]); up = -D
    x, y, pw, ph_ = SHEET[g.rng.choice(["lock0", "lock1", "wave0"])]; V, U, Q, T = [], [], [], []
    for i in range(n + 1):
        for k in (-1., 1.): V.append(P[i] + up[i] * w[i] / 2 * k); Q.append(unit(out[i] + up[i] * k * .35)); U.append(((x + 1 + (pw - 2) * (.5 + .30 * k)) / SHEET_SIZE, (y + 1 + (ph_ - 2) * (.06 + .80 * t[i])) / SHEET_SIZE))
    for i in range(n): a = 2 * i; T += [[a, a + 1, a + 3], [a, a + 3, a + 2]]
    with carried(g, line, sway): g.add(V, T, Q, U, shade=shade * (.80 + .30 * np.repeat(np.clip(out @ np.array([0, .3, -.2]) + .5, 0, 1), 2)), sway=np.zeros(2 * n + 2))


def ringlets(g):
    """Drawn loosely back from a middle parting, and let fall in ringlets all round, to the shoulder."""
    s = g.size; under(g); line = lambda a: g.line(a) / s; g.soften, g.hollow = .70, .45
    g.form(lift=rising(g, lambda A, R: .009 + .010 * step(.02, .09, R)), cling=.3, clear=.014)
    # Smooth over the crown as far as the ears, and then every lock ends in a curl.
    low = lambda a: np.interp(abs((a + 180) % 360 - 180), [0, 50, 80, 110, 150, 180], [.100, .108, .128, .150, .168, .172]); comb = lambda side: fall(g, side, wander=.10, over=1.4)
    for j, (k, gap, off) in enumerate(((.66, .036, -.0050), (.36, .031, -.0022))):
        az, r = ring(g, gap, lambda a, k=k: line(a) * (k if abs(a) > 40 else k + (1 - k) * .5)); m = (np.abs(az) > 60) | (k < .5); az, r = az[m], r[m]
        g.layer(hem(g, g.comb_out(az, r, comb(np.sign(az)), .19 * s, steps=22), low), .044, LOCKS[:3] + ["slick"], off=off, segs=5, wide=3, tilt=.07 * np.sign(az), shade=.95 + g.rng.normal(0, .03, len(az)), emerge=.022, sway=0., taper=((0, .7, 1), (1, 1, .8)))
    n = 6; z = np.repeat(np.linspace(-(line(0.) - .006), .045, n), 2); sd = np.tile([1., -1.], n); az = np.degrees(np.arctan2(sd * .003, -z)); r = np.hypot(.003, z) * s
    fan = np.array([180., 152, -152, 126, -126]); az = np.concatenate([fan, az]); r = np.concatenate([np.full(5, .034 * s), r]); sd = np.concatenate([np.zeros(5), sd])
    g.layer(hem(g, g.comb_out(az, r, comb(sd), .20 * s, steps=22), low), .042, LOCKS[:3] + ["slick"], off=.0005 * np.concatenate([np.zeros(5), np.repeat(np.arange(n)[::-1], 2) + 1]), segs=6, wide=3, tilt=.08 * np.where(sd < 0, -1., 1.), shade=1.01 + g.rng.normal(0, .03, len(az)), emerge=.020, sway=0., taper=((0, .7, 1), (1, 1, .8)))
    # The curls: a longer row beneath and a shorter over it, a few to come before the shoulder. None over the ears.
    for row, (ways, up, off, L) in enumerate((((62, 76, 122, 138, 154, 170), .010, .000, .150), ((58, 70, 117, 132, 147, 162, 180), .022, .011, .118))):
        for a in [sd * q for q in ways for sd in ((1., -1.) if q < 180 else (1.,))]:
            side = np.sign(a); a = a + g.rng.normal(0, 1.5); up_ = up + g.rng.uniform(-.004, .013); long_ = L * g.rng.uniform(.80, 1.22) * (1.10 if abs(a) < 80 else 1.); P, N = g.frame(np.array([a]), np.array([(low(a) - up_) * s]))
            corkscrew(g, P[0] + N[0] * off * s, long_, turn=side, begin=g.rng.uniform(0, 6.3), shade=(.96 + .08 * row) * g.rng.uniform(.93, 1.07), radius=.0138 * g.rng.uniform(.9, 1.12), wide=.0215, pitch=.0315, sway=.25 if abs(a) < 90 else .5)


def cloud(g, c, out, size, n=62, tall=1., wide=1., sway=.18, shade=1.):
    """A round mass of tight coils: a dark body of curl, and clusters standing out of it all round. size: its radius."""
    s = g.size; out = unit(out); up = unit(np.array([0, 1., 0]) - out * out[1]); side = np.cross(up, out); first = len(g.parts); x, y, pw, ph_ = SHEET["curls"]; V, U, Q, S, T = [], [], [], [], []; m, k = 12, 7; seed = g.rng.uniform(0, 6.3, 3); fold = lambda q: abs((q + 1) % 2 - 1)
    at = lambda d: c + (side * d[0] * wide + up * d[1] * tall + out * d[2]) * size
    for i in range(m + 1):
        for j in range(k + 1):
            a, b = 2 * np.pi * i / m, np.pi * j / k; d = np.array([np.sin(b) * np.cos(a), np.cos(b), np.sin(b) * np.sin(a)]); V.append(c + (at(d) - c) * (.86 + .05 * np.sin(d[0] * 9 + seed[0]) * np.sin(d[1] * 8 + seed[1]))); Q.append(unit(at(d) - c)); S.append(.80 * shade); U.append(((x + 1 + (pw - 2) * fold(a * 1.3)) / SHEET_SIZE, (y + 1 + (ph_ - 2) * fold(b * 1.6)) / SHEET_SIZE))
    for i in range(m):
        for j in range(k): a = i * (k + 1) + j; T += [[a, a + 1, a + k + 2], [a, a + k + 2, a + k + 1]]
    V = np.array(V); V[(m) * (k + 1):] = V[:k + 1]; g.add(V, T, Q, U, shade=np.array(S), sway=np.full(len(V), sway * .8))
    for i in range(n):
        z = 1 - 2 * (i + .5) / n; a = i * 2.39996; d = np.array([np.sqrt(1 - z * z) * np.cos(a), z, np.sqrt(1 - z * z) * np.sin(a)]); P = at(d * g.rng.uniform(.84, .95)); gap, _n, _q = g.near(P)
        if g.again(gap < .004 * s): continue
        sz = size * g.rng.uniform(.62, .86); g.card(P, unit(unit(P - c) + g.rng.normal(0, .24, 3)), unit(g.rng.normal(0, 1, 3)), sz, sz, "coil", shade=shade * g.rng.uniform(.96, 1.14), bend=.30, sway=sway)


def high_cloud(g):
    """Drawn smooth off the face and bound, and beyond the tie a great round cloud of coils."""
    s = g.size; under(g); g.hollow = .42; to = (180., .060) if g.full else (180., .108); goal = drawn(g, to, rows=((1., 0.), (.60, -.002)), taper=.35, tie=.020); up = unit(np.array([0, 1., .62])) if g.full else unit(g.out(*to)[0] + np.array([0, .45, 0])); size = (.070 if g.full else .070) * s
    binding(g, goal + up * .010 * s, up, .026 * s, .016 * s); g.mark("knot", goal + up * .010 * s, up, up, .026 * s)
    cloud(g, goal + up * (.006 * s + size * (.62 if g.full else .78)), up, size, n=66, wide=1.14, tall=1.0, shade=1.16)
    # Fine loose curls that would not be held, along the brow and the nape.
    for a, r in [(sd * q, g.line(sd * q) - .004 * s) for q in (28, 52, 64, 126, 150) for sd in (1., -1.)] if g.full else [(sd * q, g.line(sd * q) - .004 * s) for q in (58, 126, 150) for sd in (1., -1.)]:
        P, o = g.spot(a, r, .004 * s), g.out(a, r)[0]; sz = g.rng.uniform(.018, .026) * s; g.card(P, unit(o + g.rng.normal(0, .15, 3)), unit(g.rng.normal(0, 1, 3)), sz * .8, sz * 1.3, g.rng.choice(["curl0", "curl1"]), shade=1.0, bend=.12)


def to_the_waist(g):
    """Parted in the middle and never cut: down the back to the belt, bound once, loosely, between the shoulders."""
    s = g.size; under(g); g.soften, g.hollow = .84, .40; line = lambda a: g.line(a) / s; at = .400
    g.form(lift=rising(g, lambda A, R: .009 + .008 * step(.02, .10, R)), cling=.26, clear=.022); levels = FALLS[:-4] + (.300, .345, at - .012, at + .012, .450, .530, .640)
    def comb(side):
        # Each lock keeps its own place across the fall, in the order they lie at the nape, and no wider at the shoulders than the head is.
        inner = fall(g, side, wander=.14, per=.20, over=1.2); left = {"x": None}
        def go(p, az, rho, d, N):
            f = inner(p, az, rho, d, N); r = rho / s; x = (p[:, 0] - g.h.C[0]) / s; left["x"] = np.where((r < .150) | (left["x"] is None), x, 0. if left["x"] is None else left["x"]); share = np.linspace(-1, 1, len(x))[np.argsort(np.argsort(left["x"]))] * .6 + np.clip(left["x"] / .080, -1, 1) * .4; k = step(.140, .215, r) * (np.abs(az) > 70); want = share * np.interp(r, [.13, .20, .30, at, at + .02, at + .12, .70], [.080, .080, .070, .045, .046, .066, .072]); f[:, 0] = f[:, 0] * (1 - k) - 34. * (x - want) * k; f[:, 2] = f[:, 2] * (1 - k) + .5 * k; return f
        return go
    n = 11; z = np.repeat(np.linspace(-(line(0.) - .008), .040, 6), 2); sd = np.tile([1., -1.], 6); fan = 180 - np.linspace(-1, 1, n) * 82; fan = np.where(fan > 180, fan - 360, fan)
    for j, (k, gap, off, wid) in enumerate(((.72, .046, -.0095, .052), (.36, .036, -.0045, .048), (None, 0, .0, .044))):
        if k is None: az = np.concatenate([fan, np.degrees(np.arctan2(sd * .003, -z))]); r = np.concatenate([np.full(n, .034), np.hypot(.003, z)]) * s; side = np.concatenate([np.zeros(n), sd]); off = off + np.concatenate([np.zeros(n), np.repeat(np.arange(6)[::-1], 2) + 1.]) * .0006
        else: az, r = ring(g, gap, lambda a, k=k: line(a) * (k if abs(a) > 40 else k + (1 - k) * .55)); side = np.sign(az)
        L = (.82 - .17 * g.rng.random(len(az)) ** 1.6 - np.maximum(r / s - .03, 0) * .9) * s; e = len(az)
        g.layer(g.comb_out(az, r, comb(side), L, steps=44), wid * g.rng.uniform(.88, 1.12, e), LOCKS, odds=[.30, .26, .26, .09, .09], off=off, levels=levels, wide=2 if j < 2 else 3, tilt=.06 * np.where(side < 0, -1., 1.), shade=.93 + .035 * j + g.rng.normal(0, .028, e), emerge=.026,
                beside=None if k else [[q for q in (i - 1, i + 1) if 0 <= q < n] for i in range(n)] + [[q for q in (i - 2, i + 2) if n <= q < e] for i in range(n, e)])
    # The binding: a cord wound twice round it.
    c = g.at(180., at * s); N = g.frame(np.array([180.]), np.array([at * s]))[1][0]; t = np.linspace(-1, 1, 9)
    for dy in (-.008, .008): g.tube(np.stack([c + np.array([1., 0, 0]) * .054 * s * q + N * (.014 * (1 - q ** 4) - .004) * s + np.array([0, dy * s, 0]) for q in t]), .0062 * s, "cord", sides=5, segs=8, normal=N, mask=1., every=.030 * s, sway=0.)
    g.mark("knot", c + N * .012 * s, N, DOWN, .020 * s)


def fine_plaits(g):
    """Dozens of thin plaits, gathered up high and let fall like water, with a bead at the end of every other one."""
    s = g.size; under(g, shade=.85); line = lambda a: g.line(a) / s; to = (180., .040) if g.full else (180., .100); g.form(lift=.0062, cling=.5, clear=.010, ears=False); goal = g.at(to[0], to[1] * s); n = unit(g.out(*to)[0] + np.array([0, .5 if g.full else .25, 0]))
    # Plaited close to the head up to where they are bound.
    az, r = ring(g, .0225, lambda a: line(a) - .003, jitter=.05); P0 = g.at(az, r); dist = np.linalg.norm(P0 - goal, axis=1)
    if not g.full:          # a Knott's begin along the front of it and the rim of the bare crown as well
        m = np.abs(az) > 113; e = np.arange(float(g.top_line(58)) + .010, min(line(58) - .006, .128), .0170); w = np.arange(72., 150, 13.); az = np.concatenate([az[m]] + [np.concatenate([np.full(len(e), sd * 57.), sd * w]) for sd in (1., -1.)]); r = np.concatenate([r[m]] + [np.concatenate([e * s, (g.top_line(w) + .006) * s])] * 2); P0 = g.at(az, r); dist = np.linalg.norm(P0 - goal, axis=1)
    def go(p, a, rho, d, N): f = unit(goal - p); over = (step(.055, -.02, (p[:, 2] - g.h.C[2]) / s) * step(76, 40, np.abs(a)))[:, None]; return f * (1 - over) + np.stack([-(p[:, 0] - g.h.C[0]) / s * 1.2, 0 * d, 0 * d + 1.], -1) * over
    for q in g.comb_out(az, r, go, np.minimum(dist * 1.05 + .02 * s, .36 * s), steps=22, keep=.2):
        q = over_ears(g, stop(g, q, goal, .016 * s)); P, N = g.frame(q[:, 0], q[:, 1]); g.tube(P + N * .001 * s, ([0, .08, .8, 1.], [.0030 * s, .0080 * s, .0080 * s, .006 * s]), "plait", sides=4 if g.full else 3, segs=max(int(len(q) / 3.6), 3), normal=N, even=False, every=.20 * s, shade=g.rng.uniform(.94, 1.06), squash=.62)
    c = goal + n * .012 * s; binding(g, c, n, .021 * s, .020 * s); g.mark("knot", c, n, n, .021 * s); side = unit(np.cross(np.array([0, 1., 0]), n)) if abs(n[1]) < .95 else np.array([1., 0, 0]); fwd = np.cross(n, side)
    # And the fall: up out of the tie, over, and down behind and to the sides.
    m = 19
    for i in range(m):
        a = np.pi * (-.12 + 1.24 * (i + .5) / m) if i % 2 else np.pi * (.02 + .96 * (i + .5) / m); way = np.array([np.cos(a), 0, np.sin(a) * .9 + .12]); long_ = (.40 if g.full else .36) * g.rng.uniform(.86, 1.08); first = n * (1.1 if i % 2 else .8) + way * (.55 if i % 2 else .8)
        L = g.hang(c + (side * np.cos(a) + np.array([0, 0, 1.]) * np.sin(a)) * .010 * s + n * .008 * s, first, long_ * s, clear=.014 + .007 * (i % 2), weight=26., steps=24, pull=lambda p, d, way=way: np.array([way[0] * 2., 0, 3.5]) * step(.10 * s, .02 * s, d))
        rad = g.rng.uniform(.0062, .0074) * s
        with carried(g, L, .8, rests=.02 * s):
            g.tube(L, ([0, .1, .9, 1.], [rad * .8, rad, rad * .92, rad * .55]), "plait", sides=3, segs=9, even=False, every=.18 * s, begin=g.rng.random() * .4, shade=g.rng.uniform(.90, 1.08), squash=.85)
            if i % 2: binding(g, L[-2], L[-1] - L[-3], rad * 1.2, .015 * s, "bead", sides=4)
        if i % 5 == 1: g.mark("end", L[-3], g.facing(L)[-3], L[-1] - L[-3], rad)


def cairn(g):
    """Drawn back to three knots, one above another down the back of the head, like the stones that mark a pass."""
    s = g.size; under(g); up = np.array([0, 1., 0]); drawn(g, (180., .126), tie=.026)
    for rho, size in ((.172, .0400), (.121, .0345), (.080, .0285)):
        n = unit(g.out(180., rho * s)[0] + np.array([0, .10, 0])); c = g.at(180., rho * s) + n * size * .62 * s; ball(g, c, n, size * s, strip="twist", every=.15, turns=2.6, segs=20, flat=.9)
        if rho > .15: g.mark("knot", c, n, DOWN, size * s)
    for sd in (1., -1.): a = sd * 60.; r = g.line(a) - .022 * s; q = g.hang(g.at(a, r), g.out(a, r)[0] * .25 + DOWN, .17 * s, clear=.012, weight=30.); rope(g, q, .0085 * s, bead=True, tip=.030, every=.20, sway=.35)


def bound_curls(g):
    """Her painting: plaited close from the brow, bound at the nape, and all of it breaking there into curls."""
    s = g.size; under(g, shade=.95); g.form(lift=.0060, cling=.5, clear=.012, ears=False); to = (180., .158); goal = g.at(to[0], to[1] * s); n = g.out(*to)[0]; line = lambda a: g.line(a) / s
    drawn(g, to, puff=.0015, rows=((1., -.0012),), taper=.5)
    for i, a0 in enumerate((-58., -41, -24, -8, 8, 24, 41, 58)):
        x = np.sin(np.radians(a0))
        def go(p, az, rho, d, N): k = step(.05, .16, d / s); f = np.zeros_like(p); f[:, 2] = 1.; f[:, 0] = (x * .078 - (p[:, 0] - g.h.C[0]) / s) * 7; f[:, 1] = -.9 * step(.02, .08, (p[:, 2] - g.h.C[2]) / s); return f * (1 - k)[:, None] + unit(goal - p) * k[:, None] * 1.4
        q = g.comb_out([a0], [(line(a0) - .003) * s], go, np.array([.30 * s]), steps=34, keep=.45)[0]; q = over_ears(g, stop(g, q, goal, .014 * s)); P, N = g.frame(q[:, 0], q[:, 1])
        g.tube(P + N * .0022 * s, ([0, .08, .75, 1.], [.0036 * s, .0098 * s, .0092 * s, .0065 * s]), "plait", sides=4, segs=10, normal=N, even=False, every=.22 * s, shade=g.rng.uniform(.97, 1.05), squash=.66)
    c = goal + n * .012 * s; binding(g, c, n + DOWN * .5, .020 * s, .022 * s); g.mark("knot", c, n, DOWN, .020 * s)
    g.hollow = .42; cloud(g, goal + n * .037 * s + DOWN * .060 * s, n, .060 * s, n=50, tall=1.35, wide=1.12, sway=.35, shade=1.20)
    for sd in (1., -1.):
        for a in (60., 66.):          # and some that got away at the temple
            L = g.rng.uniform(.045, .085); r = g.line(a) - .008 * s; corkscrew(g, g.spot(sd * a, r, .005 * s), L, radius=.0065, wide=.0095, pitch=.017, turn=sd, begin=g.rng.uniform(0, 6), sway=.3)


def corded_tail(g):
    """Smooth over the crown, a plait from each temple, and at the nape wound with cord above a long loose tail."""
    s = g.size; under(g); to = (180., .160); goal = drawn(g, to, puff=.004, rows=((1., 0.), (.52, -.0026))); sorted_out(g); n = g.out(*to)[0]; g.E = g.E + .002 * s
    for sd in (1., -1.):
        for a, r, m in ((34, .070, .150), (54, .096, .160)): side_braid(g, (sd * a, r), (sd * 176, m), radius=.0072, segs=12, sag=.15)
    hang = g.hang(goal + n * .008 * s, n * .55 + DOWN * .8, .47 * s, clear=.026, weight=20.); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(hang, axis=0), axis=1))]); k = int(np.searchsorted(L, .080 * s))
    with carried(g, hang, .8, rests=.03 * s):
        g.tube(hang[:k + 1], ([0, .1, .5, .9, 1.], [.0150 * s, .0165 * s, .0145 * s, .0155 * s, .0140 * s]), "cord", sides=7, segs=5, mask=1., every=.034 * s, shade=1.0)
        g.tail(hang[k - 1:], .036 * s, strips=("wave0", "wave1", "lock1"), around=8, segs=9, width=1.55, sway=.8)
    g.mark("knot", hang[1], n, DOWN, .0165 * s); temple_wisps(g, .13, n=2)


def shield_knot(g):
    """Her painting: a plait round the head from each temple, and all the rest in one great coil behind, with a pin through it."""
    s = g.size; under(g); to = (180., .150); drawn(g, to, puff=.003); sorted_out(g); n = unit(g.out(*to)[0] + np.array([0, -.10, 0])); c = g.at(*(180., .150 * s)) + n * .012 * s
    line = lambda a: g.line(a) / s
    for sd in (1., -1.):          # from beside the parting, round over the ear, and in under the coil
        a = np.linspace(9, 164, 34); r = np.interp(a, [9, 30, 60, 90, 125, 164], [line(9) - .017, line(30) - .018, min(line(60) - .030, .106), .104, .122, .146]); P, N = g.frame(sd * a, r * s)
        g.tube(P + N * .0065 * s, ([0, .06, .9, 1.], [.0060 * s, .0150 * s, .0150 * s, .010 * s]), "plait", sides=6, segs=17, normal=N, every=.27 * s, shade=1.04, squash=.74)
    bun(g, c, n, .062 * s, turns=2.35, pin=False, every=.30, snug=True, segs=24); c = g.marks["knot"][-1][0]
    up = unit(np.array([0, 1., 0]) - n * n[1]); side = np.cross(up, n); a, b = c + (side * 1.06 + up * .36) * .062 * s + n * .034 * s, c - (side * 1.12 + up * .20) * .062 * s + n * .030 * s
    g.tube(np.linspace(a, b, 4), .0030 * s, "bead", sides=4, segs=1, normal=n, mask=1.); d = unit(a - b); o = unit(d * .35 + n * .9)
    for q in (0., .0045 * s): g.card(a + d * .016 * s + o * q, o, up, .044 * s, .044 * s, "gold", mask=1., bend=.10, shade=1.12)
    temple_wisps(g, .11, n=2)


def ear_coils(g):
    """Parted down the middle, and each half plaited and wound into a flat coil over the ear."""
    s = g.size; under(g, lift=.0018); halves(g, (90., .118), tie=.020); ear = g.h.spec["ear"]
    for sd in (1., -1.):
        o = g.out(sd * (ear[0] + 8), (ear[1] - .018) * s)[0]; c = g.spot(sd * (ear[0] + 8), (ear[1] - .018) * s, .011 * s); o = unit(o + np.array([0, .10, .02])); bun(g, c, o, .045 * s, turns=2.2, pin=False, every=.24, segs=21)
        g.tube(np.stack([c + o * .020 * s, c + o * .042 * s]), .0085 * s, "bead", sides=8, segs=1, normal=np.array([0, 1., 0]), mask=1.); g.card(c + o * .0425 * s, o, np.array([0, 1., 0]), .022 * s, .022 * s, "gold", mask=1., bend=.05, shade=1.1)
    g.marks.pop("knot")          # a ribbon goes behind, not on one side


WOMEN = {22: pixie, 23: shorn_side, 24: shoulder_plait, 25: two_knots, 26: ringlets, 27: high_cloud, 28: to_the_waist, 29: fine_plaits, 41: cairn, 36: headwrap, 37: bound_curls, 38: corded_tail, 39: shield_knot, 40: ear_coils}
STYLES.update(WOMEN)
FULL = FULL + (36,)
