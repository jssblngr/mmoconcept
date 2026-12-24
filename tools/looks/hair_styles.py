"""The hairstyles: where each lock grows, how it is combed and how it falls.

Every function takes a Groom and adds locks to it. The numbers are metres on a
human head and are scaled by the head they are put on. See hair_groom.py for how
locks are laid: a style shapes one outer form, then combs rings of locks along
it, the last ring over the ones before.
"""
import numpy as np

from hair_groom import *

LOCKS = ["lock0", "lock1", "lock2", "wave0", "wave1"]
MIXED = [.24, .22, .22, .16, .16]
STRAIGHT = [.36, .32, .32, 0, 0]
WAVY = [.08, .08, .08, .38, .38]
# Heights at which falling hair bends, from the crown down.
STEPS = (.020, .042, .064, .086, .110, .136, .165, .195, .222, .250, .290, .345, .410, .480, .560, .640)


# ---- what styles share

def under(g, edge=True, shade=1., region=None, where=None):
    """The close dark layer nothing may show skin through, and the fine hairs at its rim."""
    s = g.size
    g.cap("shade", lift=.0030 * s, shade=shade, fade=.012 * s, inset=.003 * s, region=region)
    if edge: g.edging(where=where or (lambda a: abs(a) < 75 or abs(a) > 104))


def ring(g, gap, rho=None, lo=-180., hi=180., jitter=.22):
    """Roots a gap apart round the head at one height; rho(az) or a number."""
    s = g.size; out = []; a = lo + g.rng.random() * 4
    while a < hi:
        r = rho(a) if callable(rho) else rho; out.append((a, r * s)); p = g.spot(a, max(r * s, .004)); r2 = rho(a + 1) if callable(rho) else rho; q = g.spot(a + 1, max(r2 * s, .004))
        a += gap * s / max(np.linalg.norm(q - p), 1e-5) * (1 + g.rng.normal(0, jitter) * .5)
    return np.array(out).T


def swayers(g, az, d, per, amount, seed):
    """Waves that run through neighbours together, so locks sway side by side and never cross."""
    ph = seed[0] + 1.6 * np.sin(np.radians(az) * 2 + seed[1]) + 1.1 * np.sin(np.radians(az) * 5 + seed[2])
    across = np.stack([np.cos(np.radians(az)), 0 * az, np.sin(np.radians(az))], -1)
    return across * (amount * np.sin(d / per * 6.28 + ph) * step(0, .05 * g.size, d))[:, None]


def fall(g, side, front=60., wander=.25, per=.13, over=1.3, before=0.):
    """Down, off the face, and behind the shoulder. side: which way of the parting each lock goes.
    before: how much of what grows at the temple comes forward over the shoulder instead."""
    s = g.size; seed = g.rng.uniform(0, 6.3, 3)
    def go(p, az, rho, d, N):
        r = rho / s; sgn = np.where((side != 0) & ((np.abs(az) < 12) | (r < .092)), side, np.sign(az)); f = np.zeros_like(p); f[:, 1] = -1
        f[:, 0] += side * over * (1 - step(.02, .085, r))                                  # over from the parting
        face = (1 - step(front, front + 22, np.abs(az))) * step(.045, .085, r)              # round the brow
        f[:, 2] += 1.5 * face; f[:, 0] += .5 * sgn * face; f[:, 1] += .55 * face * (1 - step(.10, .14, r))
        turn = 62 + 30 * before
        behind = step(.17, .23, r) * step(turn - 4, turn + 22, np.abs(az)) * (1 - step(140, 165, np.abs(az)))
        f[:, 2] += 1.1 * behind; f[:, 0] -= .35 * sgn * behind
        ahead = step(.17, .23, r) * (1 - step(turn - 12, turn + 8, np.abs(az))); f[:, 2] -= .55 * ahead; f[:, 0] -= .50 * sgn * ahead
        f[:, 0] -= .30 * sgn * step(.20, .26, r) * step(105, 130, np.abs(az)) * (1 - step(165, 178, np.abs(az)))
        return f + swayers(g, az, d, per * s, wander, seed)
    return go


def strays(g, n, length, lo=.25, hi=.95, off=.0045, front=60., width=.013):
    """A few thin locks lying across the rest, so it is not too well behaved."""
    s = g.size; az = g.rng.uniform(-170, 170, n); r = np.array([g.line(a) for a in az]) * g.rng.uniform(lo, hi, n)
    paths = g.comb_out(az, r, fall(g, np.sign(az) * .3, front, wander=.5), length * s * g.rng.uniform(.6, 1., n), steps=26, keep=.8)
    g.layer(paths, width * g.rng.uniform(.7, 1.3, n), ["wisp0", "wisp1", "lock1"], off=off, levels=STEPS, wide=2, shade=1.06 + g.rng.normal(0, .06, n), tilt=.0, emerge=.09)


def draping(g, length, part=0., lift=None, odds=MIXED, wander=.25, per=.13, before=0., cling=.26, rows=None, over=1.3, top_gap=.0215, back=.040):
    """Hair that falls from a parting: rings from underneath outwards, then the parting itself.
    Each ring starts higher up and lies over the last."""
    s = g.size; line = lambda a: g.line(a) / s
    g.form(lift=lift or (lambda A, R: .009 + .008 * step(.02, .10, R)), cling=cling, clear=.022)
    comb = lambda side: fall(g, side, wander=wander, per=per, before=before, over=over)
    for j, (rho, gap, off, wide, wid) in enumerate(rows or ((.80, .036, -.0110, 2, .040), (.54, .032, -.0070, 2, .042), (.30, .029, -.0035, 3, .042), (None, top_gap, .0, 3, .038))):
        if rho is None:
            # The parting, brow to crown, and from the crown a fan down the back under the last of it.
            n = max(int(.155 / gap), 3); tt = np.repeat(np.linspace(0, 1, n), 2); side = np.tile([1., -1.], n)
            z = -(line(part / .08 * 57) - .009) + tt * (line(0.) + back); x = part * (1 - .5 * tt) + side * .003
            m = 11; fan = 180 - np.linspace(-1, 1, m) * 82 + g.rng.normal(0, 3, m); fan = np.where(fan > 180, fan - 360, fan)
            order = np.concatenate([np.zeros(m), np.repeat(np.arange(n)[::-1], 2) + 1.]) * .0006
            az = np.concatenate([fan, np.degrees(np.arctan2(x, -z))]); r = np.concatenate([np.full(m, .034 * s), np.hypot(x, z) * s]); side = np.concatenate([np.zeros(m), side])
        else:
            order = 0.; az, r = ring(g, gap, lambda a, k=rho: line(a) * k if abs(a) > 40 else line(a) * (k + (1 - k) * .55)); side = np.where(az > part / .08 * 57, 1., -1.)
        L = (length + g.rng.normal(0, .018, len(az)) * length / .5 - np.maximum(r / s - .03, 0) * .75) * s
        paths = g.comb_out(az, r, comb(side), L, steps=34)
        g.layer(paths, wid * g.rng.uniform(.85, 1.15, len(az)), LOCKS, odds=odds, off=off + order, levels=STEPS, wide=wide, tilt=.085 * np.where(side < 0, -1., 1.),
                shade=.92 + .03 * j + g.rng.normal(0, .06, len(az)), emerge=.026)


def pitch(g, az, rho):
    """How far back over the head a point is: 0 at the brow's height in front, over the crown, down to the nape."""
    a = np.radians(az); el = np.clip(1 - np.asarray(rho) / TURN, -.45, 1) * np.pi / 2; back = -np.cos(a) * np.cos(el)
    return np.arctan2(back, np.where(back < 0, np.maximum(np.sin(el), 0), np.sin(el))) * .09 + .1414


# ---- the styles

def cropped(g):
    """Clipped close all over, a shade longer on top."""
    s = g.size
    g.cap("crop", lift=.0022 * s, shade=1.12, fade=.012 * s, cols=36, rows=7, patch=.075 * s)
    g.cap("crop", lift=.0042 * s, shade=1.25, fade=.034 * s, inset=.004 * s, cols=30, rows=6, patch=.062 * s)


def back_comb(g, length, sides, gap=.026, lift=None, width=.032, wild=.12, odds=MIXED, front=1., keep=None, tips=.0, bins=5, deep=.0120, nape=None):
    """Combed from the brow back over the crown and past the ears. Rows from the nape forward,
    so the row at the brow lies over all of them."""
    s = g.size; g.form(lift=lift, cling=.4, clear=.012, ears=False); clear_ear = keep or (lambda a, r: not (44 < abs(a) < 112 and r > .118 * s))
    pts = np.array(g.roots(gap * s, inset=.003 * s, keep=clear_ear)); az, r = pts.T
    brow = np.array([(a, min(g.line(a) - .004 * s, .122 * s)) for a in np.arange(-70, 71, 11.) + g.rng.normal(0, 1.5, 13)]);
    if front: az = np.concatenate([az, brow[:, 0]]); r = np.concatenate([r, brow[:, 1]])
    th = pitch(g, az, r / s); order = np.argsort(-th); az, r, th = az[order], r[order], th[order]; seed = g.rng.uniform(0, 6.3, 3)
    row = np.clip(((th.max() - th) / (np.ptp(th) + 1e-9) * bins).astype(int), 0, bins - 1)
    for b in range(bins):
        k = row == b
        if not k.any(): continue
        a, rr = az[k], r[k]; side = np.sign(a)
        def go(p, az_, rho, d, N):
            rn = rho / s; f = np.zeros_like(p); back_ = step(100, 150, np.abs(az_)) * step(.03, .09, rn)
            f[:, 2] = 1 - back_; f[:, 1] = .55 * (1 - step(-.02, .03, p[:, 2] - g.h.C[2])) * step(.05, .10, rn) - .30 * step(.10, .15, rn) - 1. * back_
            f[:, 0] += .10 * np.sign(az_) * (1 - back_) * sides
            f[:, 1] += .75 * step(.095, .125, rn) * (1 - step(100, 116, np.abs(az_)))       # over the top of the ear
            return f + swayers(g, az_, d, .075 * s, wild, seed)
        L = length(a, th[k]) * s * g.rng.uniform(.86, 1.12, k.sum())
        paths = g.comb_out(a, rr, go, L, steps=18, keep=.55)
        q = np.arange(.0, .42, .026)
        g.layer(paths, width * g.rng.uniform(.8, 1.2, k.sum()), LOCKS, odds=odds, off=-deep * (1 - b / max(bins - 1, 1)) + g.rng.uniform(0, .0012, k.sum()), levels=q, along=lambda a_, r_: pitch(g, a_, r_), wide=3 if b >= bins - 3 else 2,
                shade=.93 + .03 * b + g.rng.normal(0, .07, k.sum()), tilt=.08 * np.where(side < 0, -1., 1.), emerge=.020, early=0., lifts=(lambda d: tips * (d / .10) ** 2) if tips else None)


def swept_back(g):
    """Combed back off the brow, full on top, turning up a little at the nape."""
    s = g.size; under(g)
    back_comb(g, lambda a, th: np.clip((.355 - th) * .92, .050, .165), 1., lift=lambda A, R: .007 + .013 * (1 - step(.06, .12, R)) + .005 * step(100, 150, np.abs(A)), tips=.004, wild=.22)


def tousled(g):
    """Short and unruly, falling where it likes."""
    s = g.size; under(g, edge=False); g.form(lift=lambda A, R: .012 + .006 * (1 - step(.05, .11, R)) - .004 * step(.15, .21, R), cling=.45, clear=.012)
    pts = np.array(g.roots(.0245 * s, inset=.002 * s)); rim = ring(g, .024, lambda a: g.line(a) / s - .003); az = np.concatenate([pts[:, 0], rim[0]]); r = np.concatenate([pts[:, 1], rim[1]])
    order = np.argsort(-r); az, r = az[order], r[order]; seed = g.rng.uniform(0, 6.3, 3); bins = np.array_split(np.arange(len(az)), 5)
    for b, k in enumerate(bins):
        turn = g.rng.normal(0, .55, len(k))
        def go(p, az_, rho, d, N):
            rn = rho / s; f = np.zeros_like(p); a = np.radians(az_); ahead = 1 - step(70, 120, np.abs(az_))
            out = np.stack([np.sin(a), 0 * a, -np.cos(a)], -1)                    # away from the crown
            side = np.stack([np.cos(a), 0 * a, np.sin(a)], -1)
            f = out * (.6 + .4 * ahead)[:, None] - np.array([0, 1., 0]) * step(.03, .09, rn)[:, None] + side * (turn + .35 * (1 - step(.03, .08, rn)))[:, None]
            f[:, 2] += .9 * step(34, 60, np.abs(az_)) * step(.07, .11, rn)           # clear of the eyes and past the ear
            return f + swayers(g, az_, d, .05 * s, .5, seed)
        L = (.058 - .026 * step(.11, .19, r[k] / s)) * (1 - .45 * step(.112, .128, r[k] / s) * (np.abs(az[k]) < 112)) * s * g.rng.uniform(.75, 1.25, len(k)); flick = g.rng.uniform(-.001, .010)
        paths = g.comb_out(az[k], r[k], go, L, steps=12, keep=.6)
        g.layer(paths, .024 * g.rng.uniform(.75, 1.3, len(k)), LOCKS, odds=STRAIGHT, off=-.0085 + .0021 * b + g.rng.uniform(-.001, .002, len(k)), segs=4, wide=3 if b > 1 else 2, shade=.92 + .03 * b + g.rng.normal(0, .10, len(k)),
                tilt=.12 * g.rng.choice([-1, 1], len(k)), emerge=.014, early=0., loose=.004, lifts=lambda d: .010 * (d / .06) ** 2)


def shaved_sides(g):
    """Clipped at the sides, left long on top and thrown across to one side."""
    s = g.size; top = lambda a, r: step(.012, -.004, r / s - (.058 + .030 * np.abs(np.cos(np.radians(a))) ** 1.5))
    g.cap("crop", lift=.0028 * s, shade=1.05, fade=.014 * s, cols=36, rows=7, patch=.075 * s)
    g.cap("shade", lift=.0036 * s, shade=1., fade=.006 * s, inset=.004 * s, region=top)
    g.form(lift=lambda A, R: .010 + .014 * (1 - step(.05, .10, R)), cling=.4, clear=.012)
    pts = np.array(g.roots(.0215 * s, inset=.004 * s, keep=lambda a, r: r / s < .054 + .032 * abs(np.cos(np.radians(a))) ** 1.5)); az, r = pts.T
    x = np.array([g.spot(a, q)[0] - g.h.C[0] for a, q in pts]) / s; k = np.argsort(x); az, r, x = az[k], r[k], x[k]; seed = g.rng.uniform(0, 6.3, 3)
    # Everything goes over to his left and back; the rows nearest the far side lie on top.
    for b, k in enumerate(np.array_split(np.arange(len(az)), 5)[::-1]):
        def go(p, az_, rho, d, N):
            f = np.zeros_like(p); f[:, 0] = 1.; f[:, 2] = .55 + .5 * (1 - step(-.07, -.02, (p[:, 2] - g.h.C[2]) / s)); f[:, 1] = -.45 * step(.04, .09, rho / s); return f + swayers(g, az_, d, .08 * s, .22, seed)
        L = (.125 - .35 * np.maximum(x[k], -.03)) * s * g.rng.uniform(.88, 1.1, len(k)); paths = g.comb_out(az[k], r[k], go, L, steps=16, keep=.5)
        g.layer(paths, .031 * g.rng.uniform(.8, 1.2, len(k)), LOCKS, odds=MIXED, off=-.010 + .0025 * b + g.rng.uniform(0, .001, len(k)), segs=6, levels=np.arange(-.09, .13, .021), along=lambda a_, r_: np.sin(np.radians(a_)) * np.minimum(r_, .10),
                shade=.94 + .03 * b + g.rng.normal(0, .07, len(k)), tilt=-.08, emerge=.020, early=0.)


def bob(g):
    """Cut level at the jaw, parted to one side, turning under."""
    under(g); draping(g, .222, part=.022, odds=STRAIGHT, wander=.08, cling=.42, lift=lambda A, R: .009 + .012 * step(.03, .12, R), top_gap=.021); strays(g, 5, .16)


def waves(g):
    """To the shoulder, loose and waving, parted off the middle."""
    under(g); draping(g, .330, part=-.018, odds=WAVY, wander=.62, per=.105, before=.35, cling=.18, lift=lambda A, R: .010 + .014 * step(.03, .12, R)); strays(g, 9, .24, width=.016)


def long_loose(g):
    """Parted in the middle, falling free behind the shoulders and down the back."""
    under(g); draping(g, .50); strays(g, 9, .40)


def drawn(g, to, gap=.025, width=.038, inset=.002, tie=.012, lift=None, strips=("slick",), rows=((1., 0.), (.62, -.0022)), keep=None, slack=.0, shade=1., puff=.0, taper=.42, where=None, sag=0.):
    """All of it drawn close to the head toward one gathering point (az, rho)."""
    s = g.size; g.form(lift=lift or (lambda A, R: .0062 + puff * step(.02, .08, R)), cling=.5, clear=.010, ears=False)
    goal = g.at(to[0], to[1] * s)
    for k, off in rows[::-1]:
        az, r = ring(g, gap, lambda a: g.line(a) / s * k - inset)
        if keep is not None:
            m = np.array([keep(a, q / s) for a, q in zip(az, r)]); az, r = az[m], r[m]
        P = g.at(az, r); dist = np.linalg.norm(P - goal, axis=1)
        def go(p, az_, rho, d, N):
            f = unit(goal - p); f[:, 1] -= sag * np.minimum(np.linalg.norm(goal - p, axis=1) / (.1 * s), 1.); return f
        # As far as the tie and no further: length along the head, not through it.
        paths = g.comb_out(az, r, go, np.minimum(dist * 1.02 + (dist / (.18 * s)) ** 3 * .10 * s, .36 * s), steps=22, keep=.12)
        paths = [stop(g, q, goal, tie * s) for q in paths]
        g.layer(paths, width * g.rng.uniform(.9, 1.15, len(az)), list(strips), off=off + g.rng.uniform(0, .0006, len(az)), segs=7, wide=3, tilt=.05, bulge=.015, shade=shade * (.96 + g.rng.normal(0, .05, len(az))), emerge=.018, meet=1.55, sway=0., early=0., rim=inset if k == 1. else None, hold=.001)
    return goal


def stop(g, path, goal, near):
    """End a combed path where it comes to its tie."""
    d = np.linalg.norm(g.at(path[:, 0], path[:, 1]) - goal, axis=1); i = int(np.argmax(d < near)) if (d < near).any() else int(np.argmin(d))
    return path[:max(i, 3) + 1]


def binding(g, c, axis, radius, long_, strip="cord", sides=8):
    """A cord or ribbon wound round gathered hair."""
    axis = unit(axis); q = np.stack([c - axis * long_ / 2, c, c + axis * long_ / 2]); n = unit(np.cross(axis, [1., .2, .1]))
    g.tube(q, radius, strip, sides=sides, segs=2, normal=n, mask=1., every=long_ * (1. if strip != "cord" else 1.6))


def tied_tail(g, length=.34):
    """Drawn back and tied at the nape with a cord, the tail lying down the back."""
    s = g.size; under(g); goal = drawn(g, (180., .158)); n = g.out(180., .158 * s)[0]
    start = goal + n * .006 * s; line = g.hang(start, n + np.array([0, -.5, 0]), length * s, clear=.020, weight=16.)
    binding(g, line[1], line[3] - line[0], .0125 * s, .020 * s)
    g.tail(line[1:], .026 * s, around=7, segs=8)


def temple_wisps(g, length=.13, n=1):
    """One or two hairs that got away in front of the ear."""
    s = g.size; az = np.concatenate([sd * (57 + g.rng.uniform(0, 9, n)) for sd in (-1, 1)]); r = np.array([g.line(a) for a in az]) - .012 * s
    keep = g.E.copy(); g.form(lift=.011, cling=.05, clear=.014, ears=False)
    paths = g.comb_out(az, r, lambda p, a, rho, d, N: np.stack([.25 * np.sign(a) * np.sin(d / (.03 * s)), 0 * a - 1, .12 + 0 * a], -1), length * s * g.rng.uniform(.8, 1.1, len(az)), steps=18, keep=.6)
    g.layer(paths, .010, ["wisp1", "wisp0"], off=0., segs=7, wide=2, tilt=0., shade=1.05, emerge=.03, sway=.5); g.E = keep


def topknot(g):
    """All drawn up to the crown and wound into a knot."""
    s = g.size; under(g); goal = drawn(g, (180., .016), rows=((1., 0.), (.60, -.002)), taper=.30); up = unit(np.array([0, 1., .28])); knot(g, goal + up * .016 * s, up, .027 * s)


def knot(g, c, up, size, strip="twist", turns=2.4, tie=True):
    """A rope of hair wound round on itself, with its own thickness."""
    s = g.size; side = unit(np.cross(up, [1., 0, .1])); fwd = np.cross(side, up); t = np.linspace(0, 1, 46); an = t * turns * 2 * np.pi
    r = size * (1. - .62 * t); h = size * (-.30 + 1.25 * t ** .8); pts = c + side * (np.cos(an) * r)[:, None] + fwd * (np.sin(an) * r)[:, None] + up * h[:, None]
    out = unit(side * np.cos(an)[:, None] + fwd * np.sin(an)[:, None] + up * (.25 + .9 * t)[:, None])
    g.tube(pts, ([0, .15, .8, 1], [.30 * size, .52 * size, .50 * size, .30 * size]), strip, sides=6, segs=22, normal=out, every=.16 * s, shade=1.02, squash=.85)
    if tie: binding(g, c - up * size * .52, up, size * .56, size * .34)


def coils(g):
    """Tight coils grown out round and full, picked even all over."""
    s = g.size; under(g, edge=False, shade=.85); g.edging(deep=.016, shade=.85)
    full = lambda A, R: .026 + .015 * step(.13, .03, R) - .016 * step(.10, .19, R) * step(150, 90, np.abs(A)) - .012 * step(62, 40, np.abs(A)) * step(.05, .085, R)
    g.form(lift=full, cling=.9, clear=.010, ears=False, smooth=2.2)
    line = lambda a: g.line(a) / s
    # A soft uneven body of curl, then clusters standing proud of it so its outline is hair and not a ball.
    g.shell(lambda a: line(a) + .006 - .030 * (52 < abs(a) < 110), "curls", off=-.006, shade=.98)
    pts = np.array(g.roots(.0225 * s, inset=-.006 * s, jitter=.4)); out = np.array([(a, r) for a, r in pts if not (48 < abs(a) < 112 and r > .108 * s)])
    for a, r in out:
        P, N = g.frame(np.array([a]), np.array([r])); P, N = P[0], N[0]; edge = step(.0, .03, line(a) - r / s); sz = g.rng.uniform(.034, .050) * s * (.7 + .3 * edge)
        g.card(P + N * (g.rng.uniform(-.006, .002) - .010 * (1 - edge)) * s, unit(N + g.rng.normal(0, .50, 3)), unit(g.rng.normal(0, 1, 3)), sz, sz, "coil", shade=g.rng.uniform(.98, 1.14), bend=.16, sway=.22)


def locs(g, length=.36, n_gap=.0365):
    """Rope locs to the shoulder blades, a few with a bead."""
    s = g.size; under(g, shade=.8); line = lambda a: g.line(a) / s
    g.form(lift=lambda A, R: .010 + .010 * step(.02, .10, R), cling=.24, clear=.021)
    pts = np.array(g.roots(n_gap * s, inset=.006 * s, jitter=.2)); n = len(pts)
    for j, k in enumerate(np.array_split(np.arange(n), 5)):
        az, r = pts[k].T; side = np.sign(az) * (np.abs(az) < 150); off = -.012 + .0036 * j
        L = (length + g.rng.normal(0, .02, len(az)) - np.maximum(r / s - .03, 0) * .7) * s
        for q in g.comb_out(az, r, fall(g, side, wander=.18, before=.30, over=.9), L, steps=26, keep=.7):
            P = g.at(q[:, 0], q[:, 1]); N = g.frame(q[:, 0], q[:, 1])[1]; d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); inner = np.minimum(q[:, 1], DEEP - .003)
            sk = np.linalg.norm(P - g.h.solid(q[:, 0], inner, sample(g.r, q[:, 0], inner)), axis=1)
            up = step(0, .030 * s, d); P = P + N * ((-sk + .003 * s) * (1 - up) + off * s * up)[:, None]; rad = g.rng.uniform(.0070, .0088) * s
            g.tube(P, ([0, .06, .9, 1.], [rad * .8, rad, rad * .95, rad * .45]), "loc", sides=4, segs=7, normal=N, even=False, every=.30 * s, begin=g.rng.random() * .4, shade=(.90 + .03 * j) * g.rng.uniform(.92, 1.08), sway=.8)
            if j > 2 and g.rng.random() < .22:
                m = int(len(P) * g.rng.uniform(.62, .80)); binding(g, P[m], P[m + 1] - P[m - 1], rad * 1.3, .016 * s, "bead", sides=6)


def rope(g, pts, radius, strip="plait", tie="cord", tip=.045, shade=1., every=.30, N=None, sway=1., segs=None, squash=.8, sides=6, bead=False):
    """A finished plait: fat at the top, tied off, with a brush of loose hair at the end."""
    s = g.size; L = np.linalg.norm(np.diff(pts, axis=0), axis=1).sum(); cut = max(int(len(pts) * (1 - tip * s / L)), 4) if tip else len(pts) - 1; q = pts[:cut + 1]; nn = None if N is None else N[:cut + 1]
    g.tube(q, ([0, .10, .55, 1.], [radius * .80, radius, radius * .92, radius * .60]), strip, sides=sides, segs=segs or max(int(L / s / .030), 5), normal=nn, even=False, every=every * s, shade=shade, squash=squash, sway=sway)
    if tip:
        end = pts[cut:]; binding(g, pts[cut], pts[cut] - pts[cut - 2], radius * .74, .016 * s, "bead" if bead else tie)
        run = np.stack([np.interp(np.linspace(0, 1, 7), np.linspace(0, 1, len(end)), end[:, k]) for k in range(3)], 1) if len(end) > 2 else np.array([pts[cut] + (pts[cut] - pts[cut - 2]) * t for t in np.linspace(0, 1, 7)])
        g.tail(run, radius * 1.0, around=4, segs=3, inner=False, sway=sway, width=1.8, strips=("lock1", "lock2"))


def two_plaits(g, length=.36):
    """Parted down the middle and plaited behind each ear, brought forward over the shoulders."""
    s = g.size; under(g)
    for side in (1., -1.):
        to = (side * 118, .172); goal = drawn(g, to, keep=lambda a, r, side=side: a * side > 1.5 and abs(a) < 178, rows=((1., 0.), (.55, -.002)), slack=0.)
        # The parting: hair that grows along it is drawn down to the same plait.
        z = np.linspace(-(g.line(0.) / s - .002), .205, 13); az = np.degrees(np.arctan2(np.full(13, side * .0025), -z)); r = np.hypot(.0025, z) * s; P = g.at(az, r); dist = np.linalg.norm(P - goal, axis=1)
        paths = g.comb_out(az, r, lambda p, a, rho, d, N: unit(goal - p) + np.array([side * .8, 0, 0]) * (1 - step(.02, .08, rho / s))[:, None], np.minimum(dist * 1.35, .30 * s), steps=22, keep=.3); paths = [stop(g, q, goal, .012 * s) for q in paths]
        g.layer(paths, .038, ["slick"], off=.0012, segs=7, wide=3, tilt=.05 * side, bulge=.015, shade=.98, emerge=.012, meet=1.6, sway=0., early=0., hold=.001, cover=(.045, 1.))
        n = g.out(to[0], to[1] * s)[0]
        line = g.hang(goal + n * .004 * s, n * .5 + np.array([side * .2, -1, -.1]), length * s, clear=.016, weight=20., pull=lambda p, d: np.array([-side * 10., 0, -30.]) * step(.02 * s, .06 * s, d) * step(-.085 * s, -.02 * s, p[2] - g.h.C[2]))
        rope(g, line, .0125 * s)


def plait_crown(g):
    """One plait carried round the head like a crown."""
    s = g.size; under(g); g.form(lift=.0062, cling=.5, clear=.010, ears=False); seat_ = lambda a: .064 + .020 * step(60, 110, np.abs(a)) - .016 * step(120, 180, np.abs(a))
    # Brow and nape drawn up to it, and the hair inside it drawn out to it.
    for k, lo in ((1., False), (.05, True)):
        if lo: az = np.arange(-180, 180, 24.) + 7; r = np.full(len(az), .012 * s)
        else: az, r = ring(g, .024, lambda a: g.line(a) / s - .002)
        if not lo:
            m = g.line(az) / s > seat_(az) + .012; az, r = az[m], r[m]; go = lambda p, a, rho, d, N: g.at(a, np.maximum(rho - .01 * s, .001)) - p; L = np.abs(r / s - seat_(az)) * s + .004 * s
        else:
            go = lambda p, a, rho, d, N: g.at(a, rho + .01 * s) - p; L = np.full(len(az), .066 * s) + .024 * s * step(70, 150, np.abs(az))
        paths = g.comb_out(az, r, go, np.maximum(L, .018 * s), steps=14, keep=0.)
        g.layer(paths, .038 if not lo else .044, ["slick"], off=0. if not lo else .001, segs=4, wide=3, tilt=.05, bulge=.015, shade=.96, emerge=.014, sway=0., early=0., rim=.002 if not lo else None, meet=1.6, hold=.001)
    a = np.linspace(-180, 180, 73); P, N = g.frame(a, seat_(a) * s); lay = P + N * .0050 * s; g.tube(lay, .0165 * s, "plait", sides=6, segs=30, normal=unit(N + np.array([0, .25, 0])), every=.300 * s, shade=1.04, squash=.72)


def cornrows(g, rows=9, length=.17):
    """Plaited close to the scalp from brow to nape, the ends hanging free with beads."""
    s = g.size; g.cap("crop", lift=.0022 * s, shade=.95, fade=.012 * s, cols=32, rows=7, patch=.075 * s); g.form(lift=.0045, cling=.55, clear=.014, ears=False)
    for i in range(rows):
        u = (i / (rows - 1) - .5) * 2; a0 = u * 58; x0 = np.sin(np.radians(a0)) * g.line(a0) / s; start = (a0, g.line(a0) - .003 * s); wide = u * .072
        def go(p, az, rho, d, N):
            f = np.zeros_like(p); f[:, 2] = 1.; f[:, 1] = -1.1 * step(.0, .07, (p[:, 2] - g.h.C[2]) / s) + .35 * step(-.03, -.07, (p[:, 2] - g.h.C[2]) / s); f[:, 0] = (wide * (1 - .45 * step(.10, .22, rho / s)) - (p[:, 0] - g.h.C[0]) / s) * 9; return f
        q = g.comb_out([start[0]], [start[1]], go, np.array([(.235 + length) * s]), steps=44, keep=.5)[0]
        P, N = g.frame(q[:, 0], q[:, 1]); P = P + N * .002 * s; rad = .0088 * s
        g.tube(P, ([0, .06, .55, .94, 1.], [rad * .5, rad, rad, rad * .72, rad * .6]), "plait", sides=6 if i % 2 == 0 else 6, segs=15, normal=N, even=False, every=.22 * s, shade=g.rng.uniform(.96, 1.06), squash=.72, sway=.5)
        binding(g, P[-3], P[-1] - P[-4], rad * .95, .018 * s, "bead", sides=6)


STYLES = {1: cropped, 2: tousled, 3: swept_back, 4: shaved_sides, 5: bob, 6: waves, 7: long_loose, 8: tied_tail, 9: topknot, 10: coils, 11: locs, 12: plait_crown, 13: two_plaits, 14: cornrows}
