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


# For hair worn loose: few bends down the head, and close together where it turns over the shoulder.
FALLS = (.024, .056, .092, .128, .162, .190, .213, .236, .262, .294, .340, .420, .530, .640)


# ---- what styles share

def carried(g, pts, sway=1., soft=.045, rests=0.):
    """Everything laid while this is open hangs as one, along pts: a plait, its ties and its brush. sway: how
    freely its end swings. Little for what lies before the shoulder: hair flies back as she runs, and that
    would be into her. rests: how much of the line lies on the head and doesn't swing."""
    class Hold:
        def __enter__(self): self.a = len(g.parts)
        def __exit__(self, *_): g.whole.append((self.a, len(g.parts), pts, soft, sway, rests))
    return Hold()


def under(g, edge=True, shade=1., region=None, where=None, lift=.0030):
    """The close dark layer nothing may show skin through, and the fine hairs at its rim."""
    s = g.size; bare = "crown" in g.h.spec and not g.full
    g.cap("shade", lift=lift * s, shade=shade, fade=.012 * s, inset=.003 * s, region=region, cols=27 if g.full else 40)
    if edge: g.edging(where=where or (lambda a: abs(a) < 75 or abs(a) > 104))
    if bare: g.stubble()


def ring(g, gap, rho=None, lo=-180., hi=180., jitter=.22):
    """Roots a gap apart round the head at one height; rho(az) or a number."""
    s = g.size; out = []; a = lo + g.rng.random() * 4
    while a < hi:
        r = rho(a) if callable(rho) else rho
        if g.full or abs(a) > 49: out.append((a, r * s))
        # Counted where the head is widest, so that hair drawn up from a narrow nape still meets.
        r2 = rho(a + 1) if callable(rho) else rho; p, q = g.spot(a, max(min(r, .135), .004)), g.spot(a + 1, max(min(r2, .135), .004)); q = q + (0, r - r2, 0) if r > .135 else q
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
    s = g.size; seed = g.rng.uniform(0, 6.3, 3); left = {"x": None}
    def go(p, az, rho, d, N):
        r = rho / s; sgn = np.where((side != 0) & ((np.abs(az) < 12) | (r < .092)), side, np.sign(az)); f = np.zeros_like(p); f[:, 1] = -1
        f[:, 0] += side * over * (1 - step(.02, .085, r))                                  # over from the parting
        face = (1 - step(front, front + 22, np.abs(az))) * step(.045, .085, r)              # round the brow
        f[:, 2] += 1.5 * face; f[:, 0] += .5 * sgn * face; f[:, 1] += .55 * face * (1 - step(.10, .14, r))
        turn = 62 + 30 * before
        behind = step(.17, .23, r) * step(turn - 4, turn + 22, np.abs(az)) * (1 - step(140, 165, np.abs(az)))
        # Behind the shoulder, and then straight down from where it left the neck: a curtain, not a fan.
        x = (p[:, 0] - g.h.C[0]) / s; left["x"] = np.where((r < .185) | (left["x"] is None), x, 0. if left["x"] is None else left["x"])
        back = np.abs(az) > turn + 6; aim = np.clip(left["x"] * 1.25, -.070, .070)
        if back.sum() > 5:      # spaced evenly across it, in the order they lie
            rank = np.argsort(np.argsort(left["x"][back])); aim[back] = aim[back] * .3 + np.linspace(-.072, .072, back.sum())[rank] * .7
        stray_ = x - aim
        f[:, 2] += 1.1 * behind * step(.01, .05, np.abs(stray_) + .02 * (np.abs(az) < 112)); f[:, 0] -= 7. * np.clip(stray_, -.10, .10) * step(.175, .225, r) * step(turn - 4, turn + 22, np.abs(az))
        ahead = step(.17, .23, r) * (1 - step(turn - 12, turn + 8, np.abs(az))); f[:, 2] -= .55 * ahead; f[:, 0] -= .50 * sgn * ahead
        return f + swayers(g, az, d, per * s, wander, seed)
    return go


def strays(g, n, length, lo=.25, hi=.95, off=.0045, front=60., width=.013):
    """A few thin locks lying across the rest, so it is not too well behaved."""
    s = g.size; az = g.rng.uniform(-170, 170, n); az = az if g.full else np.sign(az) * (56 + np.abs(az) * .66); t = g.rng.uniform(lo, hi, n); r = np.array([float(g.top_line(a)) + (g.line(a) - float(g.top_line(a))) * q for a, q in zip(az, t)])
    paths = g.comb_out(az, r, fall(g, np.sign(az) * .3, front, wander=.5), length * s * g.rng.uniform(.6, 1., n), steps=26, keep=.8)
    g.layer(paths, width * g.rng.uniform(.7, 1.3, n), ["wisp0", "wisp1", "lock1"], off=off, levels=FALLS, wide=2, shade=1.02 + g.rng.normal(0, .03, n), tilt=.0, emerge=.05, taper=((0, .16, 1), (0, 1, 1)))


def draping(g, length, part=0., lift=None, odds=MIXED, wander=.25, per=.13, before=0., cling=.26, rows=None, over=1.3, top_gap=.0228, back=.040):
    """Hair that falls from a parting: rings from underneath outwards, then the parting itself.
    Each ring starts higher up and lies over the last."""
    s = g.size; line = lambda a: g.line(a) / s; g.soften, g.hollow = .86, .40
    high = lift or (lambda A, R: .009 + .008 * step(.02, .10, R))
    def rising(A, R):          # close to the skin where it leaves the face, and only then full
        d = np.abs(line(A) - R); return high(A, R) * (1 - .72 * (1 - step(.0, .052, d)) * (1 - step(76, 100, np.abs(A))))
    g.form(lift=rising if g.full else high, cling=cling, clear=.022)
    comb = lambda side: fall(g, side, wander=wander, per=per, before=before, over=over)
    if not g.full:
        if g.body == "zo_m":          # his back is broad: a few wide locks lie under the rest, where it would part and show it
            az = np.array([158., 170, 182, 194, 206]); az = np.where(az > 180, az - 360, az); r = np.array([float(g.top_line(q)) + .040 for q in az]) * s; far = g.h.C[0] + np.array([.046, .023, 0, -.023, -.046]) * s
            down = lambda p, a, rho, d, N: np.stack([-6. * (p[:, 0] - far) / s * step(.16, .24, rho / s), 0 * a - 1, .25 * step(.16, .24, rho / s)], -1)
            g.layer(g.comb_out(az, r, down, length * .92 * s, steps=30), .066, LOCKS[:3], off=-.0105, levels=FALLS, wide=3, tilt=0., least=.074 * s, shade=.90, emerge=.03)
        for j, (k, gap, off, wide, wid) in enumerate(((.72, .034, -.0095, 2, .040), (.40, .030, -.0050, 3, .040), (.06, .0225, .0, 3, .038))):
            az, r = ring(g, gap, lambda a, k=k: float(g.top_line(a)) + (line(a) - float(g.top_line(a))) * k + .001); side = np.sign(az)
            L = (length + g.rng.normal(0, .030, len(az)) * length / .5 - np.maximum(r - .03, 0) * .75) * s
            g.layer(g.comb_out(az, r, comb(side), L, steps=34), wid * g.rng.uniform(.85, 1.15, len(az)), LOCKS, odds=odds, off=off, levels=FALLS, wide=wide, tilt=.085 * np.where(side < 0, -1., 1.), least=wid * 1.55 * s if j < 2 else 0.,
                    shade=.92 + .04 * j + g.rng.normal(0, .028, len(az)), emerge=.022, crown=.002 if j == 2 else None)
        return
    a = np.concatenate([np.arange(21., 78, 9.4), -np.arange(21., 78, 9.4)]) + g.rng.normal(0, 1., 14); r = np.array([g.line(q) for q in a]) - .003 * s; sd = np.sign(a)
    g.layer(g.comb_out(a, r, comb(sd), length * s * g.rng.uniform(.80, .95, 14), steps=30), .036 * g.rng.uniform(.9, 1.15, 14), LOCKS, odds=odds, off=-.0045 - .0003 * np.abs(a) / 10, levels=FALLS, wide=3, tilt=.07 * sd, shade=.93 + g.rng.normal(0, .028, 14), emerge=.045, rim=.002)
    for j, (rho, gap, off, wide, wid) in enumerate(rows or ((.80, .040, -.0110, 2, .044), (.54, .032, -.0070, 2, .042), (.30, .031, -.0035, 3, .044), (None, top_gap, .0, 3, .038))):
        if rho is None:
            # The parting, brow to crown, and from the crown a fan down the back under the last of it.
            n = max(int(.155 / gap), 3); tt = np.repeat(np.linspace(0, 1, n), 2); side = np.tile([1., -1.], n)
            z = -(line(part / .08 * 57) - .009) + tt * (line(0.) + back); x = part * (1 - .5 * tt) + side * .003
            m = 11 if length < .45 else 10; fan = 180 - np.linspace(-1, 1, m) * 82 + g.rng.normal(0, 3, m); fan = np.where(fan > 180, fan - 360, fan)
            order = np.concatenate([np.zeros(m), np.repeat(np.arange(n)[::-1], 2) + 1.]) * .0006
            e = m + 2 * n; beside = [[q for q in (i - 1, i + 1) if 0 <= q < m] for i in range(m)] + [[q for q in (i - 2, i + 2) if m <= q < e] for i in range(m, e)]          # down the back, and along each side of the parting
            az = np.concatenate([fan, np.degrees(np.arctan2(x, -z))]); r = np.concatenate([np.full(m, .034 * s), np.hypot(x, z) * s]); side = np.concatenate([np.zeros(m), side])
            if abs(part) > .020:          # parted well to one side: a last lock from the very brow, over the fold of the one behind it
                sg = np.sign(part); beside += [[]]; order = np.append(order, n * .0006 + .0036); q = (abs(part) / .08 * 57 - 7.) * sg; az = np.append(az, q); r = np.append(r, g.line(q) - .001 * s); side = np.append(side, -sg)
        else:
            order = 0.; az, r = ring(g, gap, lambda a, k=rho: line(a) * k if abs(a) > 40 else line(a) * (k + (1 - k) * .55)); side = np.where(az > part / .08 * 57, 1., -1.)
            if rho > .45: m = np.abs(az) > 74; az, r, side = az[m], r[m], side[m]          # the temples have their own
        L = (length + g.rng.normal(0, .030, len(az)) * length / .5 - np.maximum(r / s - .03, 0) * .75) * s
        paths = g.comb_out(az, r, comb(side), L, steps=34)
        g.layer(paths, wid * g.rng.uniform(.85, 1.15, len(az)), LOCKS, odds=odds, off=off + order, levels=FALLS, wide=wide, tilt=.085 * np.where(side < 0, -1., 1.), least=wid * 1.55 * s if rho is not None and rho < .6 else 0.,
                shade=.92 + .03 * j + g.rng.normal(0, .028, len(az)), emerge=.026, beside=beside if rho is None else None)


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


def back_comb(g, length, sides, gap=.026, lift=None, width=.032, wild=.12, odds=MIXED, front=1., keep=None, tips=.0, bins=5, deep=.0120, nape=None, clear=.012, sway=1.):
    """Combed from the brow back over the crown and past the ears. Rows from the nape forward,
    so the row at the brow lies over all of them."""
    s = g.size; g.form(lift=lift, cling=.4, clear=clear, ears=False); clear_ear = keep or (lambda a, r: not (44 < abs(a) < 112 and r > .118 * s))
    pts = np.array(g.roots(gap * s, inset=.003 * s, keep=clear_ear)); az, r = pts.T
    brow = np.array([(a, min(g.line(a) - .004 * s, .122 * s)) for a in np.arange(-70, 71, 11.) + g.rng.normal(0, 1.5, 13)]);
    if np.ndim(front): brow, front = front, True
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
                shade=.93 + .03 * b + g.rng.normal(0, .07, k.sum()), tilt=.08 * np.where(side < 0, -1., 1.), emerge=.020, early=0., sway=sway, lifts=(lambda d: tips * (d / .10) ** 2) if tips else None)


def swept_back(g):
    """Combed back off the brow, full on top, turning up a little at the nape."""
    s = g.size; under(g)
    back_comb(g, lambda a, th: np.clip((.355 - th) * .92, .050, .165), 1., lift=lambda A, R: .007 + .013 * (1 - step(.06, .12, R)) + .005 * step(100, 150, np.abs(A)), tips=.004, wild=.22)


def tousled(g):
    """Short and unruly, falling where it likes."""
    if g.body == "human_m": return short_curls(g)
    if g.body == "dwarf_m": g.tidy = "strays"
    s = g.size; under(g, edge=False); g.edging(where=lambda a: 58 < abs(a) < 80); g.form(lift=lambda A, R: .012 + .006 * (1 - step(.05, .11, R)) - .004 * step(.15, .21, R) - .004 * step(56, 70, np.abs(A)) * (1 - step(108, 124, np.abs(A))) * step(.08, .11, R), cling=.45, clear=-1, ears=False)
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
        L = (.058 - .026 * step(.11, .19, r[k] / s)) * (1 - .45 * step(.112, .128, r[k] / s) * (np.abs(az[k]) < 112)) * s * g.rng.uniform(.75, 1.25, len(k))
        # Only so far past the hairline: clear of the eyes, over the top of the ear, off the collar.
        past = np.interp(np.abs(az[k]), [0, 24, 40, 60, 74, 108, 124, 180], [.040, .036, .022, .015, .008, .008, .020, .024]); L = np.clip(np.minimum(L, (np.array([g.line(q) for q in az[k]]) - r[k]) * 1.08 + past * s * g.rng.uniform(.75, 1.25, len(k))), .018 * s, None)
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
    under(g); draping(g, .50); strays(g, 3, .40)


def drawn(g, to, gap=.025, width=.038, inset=.002, tie=.012, lift=None, strips=("slick",), rows=((1., 0.), (.62, -.0022), (.30, -.0034)), keep=None, slack=.0, shade=1., puff=.0, taper=.42, where=None, sag=0., round_=None):
    """All of it drawn close to the head toward one gathering point (az, rho)."""
    s = g.size; g.form(lift=lift or (lambda A, R: .0062 + puff * step(.02, .08, R)), cling=.5, clear=.010, ears=False)
    goal = g.at(to[0], to[1] * s); via = None if round_ is None else g.at(180., round_ * s)          # round_: hair from the far side goes round behind the head at this height, not over it
    if not g.full: rows = ((1., 0.), (-1, .0006), (.0, .0012))
    for k, off in rows[::-1]:
        if k < 0:        # a Zo's hair begins in front with an upright edge: rows start there too
            at = next(q for q in range(50, 90) if g.line(q) / s - float(g.top_line(q)) > .045)
            at += 5; e = np.arange(float(g.top_line(at)) + .014, min(float(g.line(at)) / s - .004, .112), gap * .85); az = np.concatenate([np.full(len(e), at), np.full(len(e), -at)]).astype(float); r = np.tile(e, 2) * s
        else: az, r = ring(g, gap, lambda a: float(g.top_line(a)) + (g.line(a) / s - float(g.top_line(a))) * k - (inset if k else -.002))
        if keep is not None:
            m = np.array([keep(a, q / s) for a, q in zip(az, r)], bool); az, r = az[m], r[m]
        if not g.full: m = ~((np.abs(az) > 55) & (np.abs(az) < 113) & (r > .112 * s)); az, r = az[m], r[m]          # the hair before his ears is short
        P = g.at(az, r); dist = np.linalg.norm(P - goal, axis=1); far = np.sign(az) != np.sign(to[0])
        if via is not None: dist = np.where(far, np.linalg.norm(P - via, axis=1) + np.linalg.norm(via - goal), dist)
        def go(p, az_, rho, d, N):
            f = unit(goal - p)
            if via is not None: k = (step(168, 150, np.abs(az_)) * (np.sign(az_) != np.sign(to[0])))[:, None]; f = unit(unit(via - p) * k + f * (1 - k))
            f[:, 1] -= sag * np.minimum(np.linalg.norm(goal - p, axis=1) / (.1 * s), 1.)
            # From the brow it goes back over the crown, not round it.
            over = step(.055, -.02, (p[:, 2] - g.h.C[2]) / s) * step(76, 40, np.abs(az_)) * float(abs(to[0]) > 150); over = over[:, None]
            return f * (1 - over) + np.stack([-(p[:, 0] - g.h.C[0]) / s * 2.5, 0 * d, 0 * d + 1.], -1) * over
        # As far as the tie and no further: length along the head, not through it.
        paths = g.comb_out(az, r, go, np.minimum(dist * 1.02 + (dist / (.18 * s)) ** 3 * .10 * s, .36 * s), steps=22, keep=.12)
        paths = [over_ears(g, stop(g, q, goal, tie * s)) for q in paths]
        g.layer(paths, width * g.rng.uniform(.9, 1.15, len(az)), list(strips), off=off + g.rng.uniform(0, .0006, len(az)), segs=7, wide=3, tilt=.05, bulge=.015, shade=shade * (.96 + g.rng.normal(0, .05, len(az))), emerge=.018, meet=1.55, sway=0., early=0., rim=inset if k == 1. else None, crown=.003 if k == 0. else None, hold=.001, brow=EAR)
    return goal


def sorted_out(g, first=1, last=None, gap=.0007, rounds=12, most=.0045, floor=.0048, roots=(0, .12, .6, 1.)):
    """Locks drawn tight cut through each other here and there, and in fair hair every piece that shows is a blotch. Of any
    two that cross, the one that lies higher on the whole goes on top, and the other is pressed down until it is under it.
    Roots stay as they are, more or less, and nothing goes below floor, where the dark layer on the scalp is."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    C = g.h.C; s = g.size; last = len(g.parts) if last is None else last
    ids = [k for k in range(first, last) if k not in g.close]; V = {k: np.array(g.parts[k][0], float) for k in ids}; T = {k: np.array(g.parts[k][1], int) for k in ids}
    # Where each is felt: its corners, the middle of its edges and of its faces.
    W = {}
    for k in ids:
        n = len(V[k]); rows = [np.eye(n)]
        for a, b in ((0, 1), (1, 2), (2, 0)): m = np.zeros((len(T[k]), n)); m[np.arange(len(m)), T[k][:, a]] = .5; m[np.arange(len(m)), T[k][:, b]] = .5; rows.append(m)
        m = np.zeros((len(T[k]), n)); [np.add.at(m, (np.arange(len(m)), T[k][:, a]), 1 / 3) for a in range(3)]; rows.append(m); W[k] = np.vstack(rows)
    skin = {k: sample(g.r, *(lambda f: (f[0], np.clip(f[1], 0, DEEP - .003)))(g.h.flat(V[k]))) for k in ids}
    over = {}; low_ = {k: np.maximum(np.linalg.norm(V[k] - C, axis=1) - most * s * np.interp(np.arange(len(V[k])) // 3, [0, 1, 2, 3], roots), np.minimum(skin[k] + floor * s, np.linalg.norm(V[k] - C, axis=1))) for k in ids}
    for go in range(rounds):
        trees = {k: BVHTree.FromPolygons(V[k].tolist(), T[k].tolist()) for k in ids}; boxes = {}
        P = {k: W[k] @ V[k] for k in ids}; R = {k: np.linalg.norm(P[k] - C, axis=1) for k in ids}; D = {k: (P[k] - C) / R[k][:, None] for k in ids}
        mean = {k: unit(D[k].mean(0)) for k in ids}; wide = {k: np.degrees(np.arccos(np.clip(D[k] @ mean[k], -1, 1)).max()) for k in ids}
        down = {k: np.zeros(len(V[k])) for k in ids}; lift = {k: np.zeros(len(V[k])) for k in ids}; worst = 0.
        for i, k in enumerate(ids):
            for j in ids[i + 1:]:
                if np.degrees(np.arccos(np.clip(mean[k] @ mean[j], -1, 1))) > wide[k] + wide[j]: continue
                if (k, j) in over and over[k, j] is None: continue
                felt = []
                for a, b in ((k, j), (j, k)):
                    near = np.where(D[a] @ mean[b] > np.cos(np.radians(wide[b] + 1)))[0]
                    for q in near:
                        hit = trees[b].ray_cast(Vector(C), Vector(D[a][q]))
                        if hit[0] is not None: felt.append((a, q, b, (hit[2], hit[0]), R[a][q] - hit[3]))          # how far a stands above b here
                if not felt:
                    over.setdefault((k, j), None); continue
                if (k, j) not in over: h_ = np.median([d if a == k else -d for a, _, _, _, d in felt]); over[k, j] = k if h_ > 0 else j
                top = over[k, j]
                for a, q, b, t, d in felt:
                    low = b if a == top else a; need = gap * s - (d if a == top else -d)
                    if need <= 0 or need > .012 * s: continue          # so far apart they do not touch: a card behind the head
                    worst = max(worst, need)
                    if low == a: at = np.where(W[a][q] > 0)[0]; w = W[a][q][at]
                    else: at = T[b][t[0]]; w = np.clip(np.linalg.lstsq(np.vstack([V[b][at].T, np.ones(3) * .1]), np.append(np.array(t[1]), .1), rcond=None)[0], 0, 1)
                    down[low][at] = np.maximum(down[low][at], .7 * need * w / max((w ** 2).sum(), .3))
        for k in ids: r = np.linalg.norm(V[k] - C, axis=1); V[k] = C + unit(V[k] - C) * np.maximum(r - down[k], np.minimum(low_[k], r))[:, None]
        if worst < gap * s * .8: break
    for k in ids: g.parts[k] = (V[k],) + tuple(g.parts[k][1:])
    return worst


# How far round (degrees) the hairline runs up before the ear and over it.
EAR = 104


def over_ears(g, path):
    """Hair drawn back goes up in front of the ear and over the top, never through it."""
    t = np.linspace(0, 1, len(path)); most = np.array([min(g.line(a + q) for q in ((-7, 0, 7) if abs(a) > 72 else (0,))) for a in path[:, 0]]) - (.002 + .013 * step(0, .30, t)) * g.size; near = np.abs(path[:, 0]) < EAR
    out = path.copy(); out[:, 1] = np.where(near, np.minimum(path[:, 1], most), path[:, 1]); soft = ndimage.gaussian_filter1d(out[:, 1], 1.2, mode="nearest"); out[1:-1, 1] = np.where(near, np.minimum(soft, most), soft)[1:-1]
    return out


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
    if g.body == "dwarf_m": g.tidy = "flat"
    s = g.size; under(g); goal = drawn(g, (180., .158)); n = g.out(180., .158 * s)[0]
    start = goal + n * .006 * s; line = g.hang(start, n + np.array([0, -.5, 0]), length * s, clear=.020, weight=16.)
    binding(g, line[1], line[3] - line[0], .0125 * s, .020 * s); g.mark("knot", line[1], n, DOWN, .0125 * s)
    g.tail(line[1:], .026 * s, around=7, segs=8)


def temple_wisps(g, length=.13, n=2):
    """One or two hairs that got away in front of the ear."""
    s = g.size; az = np.concatenate([sd * (57 + g.rng.uniform(0, 9, n)) for sd in (-1, 1)]); r = np.array([g.line(a) for a in az]) - .012 * s
    keep = g.E.copy(); g.form(lift=.011, cling=.05, clear=.014, ears=False)
    paths = g.comb_out(az, r, lambda p, a, rho, d, N: np.stack([.45 * np.sign(a) * np.sin(d / (.026 * s) + a), 0 * a - 1, .10 + 0 * a], -1), length * s * g.rng.uniform(.55, 1.1, len(az)), steps=18, keep=.5)
    g.layer(paths, .017 * g.rng.uniform(.8, 1.25, len(az)), ["lock1", "wave1", "wisp0"], off=0., segs=6, wide=2, tilt=0., shade=1.03, emerge=.03, sway=.5); g.E = keep


def topknot(g):
    """All drawn up to the crown and wound into a knot."""
    s = g.size; under(g); goal = drawn(g, (180., .016), rows=((1., 0.), (.60, -.002)), taper=.30); up = unit(np.array([0, 1., .28])); knot(g, goal + up * .016 * s, up, .027 * s)


def knot(g, c, up, size, strip="twist", turns=2.4, tie=True):
    """A rope of hair wound round on itself, with its own thickness."""
    s = g.size; side = unit(np.cross(up, [1., 0, .1])); fwd = np.cross(side, up); t = np.linspace(0, 1, 46); an = t * turns * 2 * np.pi
    r = size * (1. - .62 * t); h = size * (-.30 + 1.25 * t ** .8); pts = c + side * (np.cos(an) * r)[:, None] + fwd * (np.sin(an) * r)[:, None] + up * h[:, None]
    out = unit(side * np.cos(an)[:, None] + fwd * np.sin(an)[:, None] + up * (.25 + .9 * t)[:, None])
    g.tube(pts, ([0, .15, .8, 1], [.30 * size, .52 * size, .50 * size, .30 * size]), strip, sides=6, segs=22, normal=out, every=.16 * s, shade=1.02, squash=.85)
    g.mark("knot", c - up * size * .52, up, up, size * .56)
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


def locs(g, length=.36, n_gap=.0385):
    """Rope locs to the shoulder blades, a few with a bead."""
    s = g.size; under(g, shade=.8); line = lambda a: g.line(a) / s
    g.form(lift=lambda A, R: .010 + .010 * step(.02, .10, R), cling=.24, clear=.021)
    pts = np.array(g.roots(n_gap * s, inset=.006 * s, jitter=.2))
    if not g.full:        # and a row along the edge of a bald crown, lying over the rest
        a, r = ring(g, n_gap * .92, lambda q: float(g.top_line(q)) + .010); near = np.min(np.linalg.norm(g.spot(pts[:, 0], pts[:, 1])[:, None] - g.spot(a, r)[None], axis=2), 1); pts = np.vstack([pts[near > n_gap * .7 * s], np.stack([a, r], -1)[::-1]])
    else:                 # and the parting, brow to crown, each falling to its own side over the rest
        z = np.repeat(np.linspace(-(line(0.) - .010), .052, 7), 2); x = np.tile([1., -1.], 7) * .005 + g.rng.normal(0, .001, 14); pts = np.vstack([pts, np.stack([np.degrees(np.arctan2(x, -z)), np.hypot(x, z) * s], -1)])
    n = len(pts); parting = 14 if g.full else 0
    for j, k in enumerate(np.array_split(np.arange(n), 5)):
        az, r = pts[k].T; side = np.sign(az) * ((np.abs(az) < 150) | (k >= n - parting)); off = -.012 + .0036 * j
        L = (length + g.rng.normal(0, .02, len(az)) - np.maximum(r / s - .03, 0) * .7) * s
        for q in g.comb_out(az, r, fall(g, side, wander=.18, before=.30, over=.9), L, steps=26, keep=.7):
            P = g.at(q[:, 0], q[:, 1]); N = g.frame(q[:, 0], q[:, 1])[1]; d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); inner = np.minimum(q[:, 1], DEEP - .003)
            sk = np.linalg.norm(P - g.h.solid(q[:, 0], inner, sample(g.r, q[:, 0], inner)), axis=1)
            up = step(0, .030 * s, d); P = P + N * ((-sk + .003 * s) * (1 - up) + off * s * up)[:, None]; rad = g.rng.uniform(.0070, .0088) * s
            g.tube(P, ([0, .06, .9, 1.], [rad * .8, rad, rad * .95, rad * .45]), "loc", sides=4, segs=6 if g.full else 7, normal=N, even=False, every=.30 * s, begin=g.rng.random() * .4, shade=(.90 + .03 * j) * g.rng.uniform(.92, 1.08), sway=.8)
            if j > 2 and len(g.parts) % 5 == 0: g.mark("end", P[-3], N[-3], P[-1] - P[-4], rad)
            if j > 2 and g.rng.random() < .22:
                g.whole.append((len(g.parts) - 1, len(g.parts) + 1, P, .045, .8, 0.)); m = int(len(P) * g.rng.uniform(.62, .80)); binding(g, P[m], P[m + 1] - P[m - 1], rad * 1.3, .016 * s, "bead", sides=6)


def rope(g, pts, radius, strip="plait", tie="cord", tip=.045, shade=1., every=.30, N=None, sway=1., segs=None, squash=.8, sides=6, bead=False, rests=0., rings=()):
    """A finished plait: fat at the top, tied off, with a brush of loose hair at the end."""
    s = g.size; L = np.linalg.norm(np.diff(pts, axis=0), axis=1).sum(); cut = max(int(len(pts) * (1 - tip * s / L)), 4) if tip else len(pts) - 1; q = pts[:cut + 1]; nn = None if N is None else N[:cut + 1]
    g.mark("end", pts[cut], g.facing(pts)[cut] if N is None else N[cut], pts[cut] - pts[cut - 2], radius * .74)
    with carried(g, pts, sway, rests=rests):
        g.tube(q, ([0, .10, .55, 1.], [radius * .80, radius, radius * .92, radius * .60]), strip, sides=sides, segs=segs or g.again(max(int(L / s / .030), 5)), normal=nn, even=False, every=every * s, shade=shade, squash=squash, sway=sway)
        if tip:
            end = pts[cut:]; binding(g, pts[cut], pts[cut] - pts[cut - 2], radius * .74, .016 * s, "bead" if bead else tie)
            run = np.stack([np.interp(np.linspace(0, 1, 7), np.linspace(0, 1, len(end)), end[:, k]) for k in range(3)], 1) if len(end) > 2 else np.array([pts[cut] + (pts[cut] - pts[cut - 2]) * t for t in np.linspace(0, 1, 7)])
            g.tail(run, radius * 1.0, around=4, segs=3, inner=False, sway=sway, width=1.8, strips=("lock1", "lock2"))
        for at, long_, how in rings: i = max(int(len(pts) * at), 1); binding(g, pts[i], pts[i + 1] - pts[i - 1], radius * how, long_ * s, "bead")


def two_plaits(g, length=.36):
    """Parted down the middle and plaited behind each ear, brought forward over the shoulders."""
    s = g.size; under(g, lift=.0018)
    for side in (1., -1.):
        to = (side * 118, .172); was = len(g.parts); goal = drawn(g, to, keep=lambda a, r, side=side: a * side > 1.5 and abs(a) < 178, rows=((1., 0.), (.55, -.002)), slack=0.)
        # The parting (on a Zo, only below the bare crown): hair that grows along it is drawn down to the same plait.
        z = np.linspace(-(g.line(0.) / s - .002) if g.full else float(g.top_line(178.)) + .003, .205, 13); az = np.degrees(np.arctan2(np.full(13, side * .0025), -z)); r = np.hypot(.0025, z) * s; P = g.at(az, r); dist = np.linalg.norm(P - goal, axis=1)
        paths = g.comb_out(az, r, lambda p, a, rho, d, N: unit(goal - p) + np.array([side * .8, 0, 0]) * (1 - step(.02, .08, rho / s))[:, None], np.minimum(dist * 1.35, .30 * s), steps=22, keep=.3); paths = [stop(g, q, goal, .012 * s) for q in paths]
        g.layer(paths, .038, ["slick"], off=.0012, segs=7, wide=3, tilt=.05 * side, bulge=.015, shade=.98, emerge=.012, meet=1.6, sway=0., early=0., hold=.001, cover=(.045, 1.)); sorted_out(g, was, floor=.0030, roots=(0, .8, 1., 1.))
        n = g.out(to[0], to[1] * s)[0]
        line = g.hang(goal + n * .004 * s, n * .5 + np.array([side * .2, -1, -.1]), length * s, clear=.016, weight=20., pull=lambda p, d: np.array([-side * 10., 0, -30.]) * step(.02 * s, .06 * s, d) * step(-.085 * s, -.02 * s, p[2] - g.h.C[2]))
        rope(g, line, .0125 * s, sway=.16); g.mark("knot", line[1], n, DOWN, .0125 * s)


def plait_crown(g):
    """One plait carried round the head like a crown."""
    s = g.size; under(g); g.form(lift=.0062, cling=.5, clear=.010, ears=False); seat_ = lambda a: .069 + .026 * step(35, 95, np.abs(a)) + .020 * step(105, 165, np.abs(a))
    # Brow and nape drawn up to it, and the hair inside it drawn out to it.
    for k, lo in ((1., False), (.05, True)):
        if lo: az = np.arange(-180, 180, 24.) + 7; r = np.full(len(az), .012 * s)
        else: az, r = ring(g, .024, lambda a: g.line(a) / s - .002)
        if not lo:
            m = g.line(az) / s > seat_(az) + .012; az, r = az[m], r[m]; go = lambda p, a, rho, d, N: g.at(a, np.maximum(rho - .01 * s, .001)) - p; L = np.abs(r / s - seat_(az)) * s + .004 * s
        else:
            go = lambda p, a, rho, d, N: g.at(a, rho + .01 * s) - p; L = (seat_(az) - .006) * s
        paths = g.comb_out(az, r, go, np.maximum(L, .018 * s), steps=14, keep=0.)
        g.layer(paths, .038 if not lo else .044, ["slick"], off=0. if not lo else .001, segs=4, wide=3, tilt=.05, bulge=.015, shade=.96, emerge=.014, sway=0., early=0., rim=.002 if not lo else None, meet=1.6, hold=.001)
    a = np.linspace(-180, 180, 73); P, N = g.frame(a, seat_(a) * s); lay = P + N * .0050 * s; g.tube(lay, .0165 * s, "plait", sides=6, segs=30, normal=unit(N + np.array([0, .25, 0])), every=.300 * s, shade=1.04, squash=.72)


def cornrows(g, rows=9, length=.17):
    """Plaited close to the scalp from brow to nape, the ends hanging free with beads."""
    s = g.size; g.cap("crop", lift=.0022 * s, shade=.95, fade=.012 * s, cols=32, rows=7, patch=.075 * s); g.form(lift=.0045, cling=.55, clear=.014, ears=False)
    for i in range(rows):
        u = (i / (rows - 1) - .5) * 2; a0 = u * 50; x0 = np.sin(np.radians(a0)) * g.line(a0) / s; start = (a0, g.line(a0) - .003 * s); wide = u * .072
        def go(p, az, rho, d, N):
            f = np.zeros_like(p); f[:, 2] = 1.; f[:, 1] = -1.1 * step(.0, .07, (p[:, 2] - g.h.C[2]) / s) + .35 * step(-.03, -.07, (p[:, 2] - g.h.C[2]) / s); f[:, 1] += 1.3 * step(.090, .118, rho / s) * (1 - step(98, 112, np.abs(az))) * step(40, 60, np.abs(az)); f[:, 0] = (wide * (1 - .45 * step(.10, .22, rho / s)) - (p[:, 0] - g.h.C[0]) / s) * 9; return f
        q = g.comb_out([start[0]], [start[1]], go, np.array([(.285 + length) * s]), steps=50, keep=.5)[0]
        q = q[:max(int(np.argmax(q[:, 1] > (.302 + g.rng.uniform(-.010, .010)) * s)), 20)] if (q[:, 1] > .312 * s).any() else q          # all to one height, near enough
        P, N = g.frame(q[:, 0], q[:, 1]); P = P + N * .002 * s; rad = .0088 * s
        g.tube(P, ([0, .06, .55, .94, 1.], [rad * .5, rad, rad, rad * .72, rad * .6]), "plait", sides=6 if i % 2 == 0 else 6, segs=15, normal=N, even=False, every=.22 * s, shade=g.rng.uniform(.96, 1.06), squash=.72, sway=.5)
        g.whole.append((len(g.parts) - 1, len(g.parts) + 1, P, .045, .5, .24 * s)); binding(g, P[-3], P[-1] - P[-4], rad * .95, .018 * s, "bead", sides=6)


def bun(g, c, out_, size, strip="plait", turns=2.1, pin=True, every=.22, snug=False, dome=1., segs=26, sides=6):
    """A plait coiled flat against the back of the head, with a pin through it."""
    s = g.size; out_ = unit(out_); up = unit(np.array([0, 1., 0]) - out_ * out_[1]); side = np.cross(up, out_); t = np.linspace(0, 1, 60); an = t * turns * 2 * np.pi + .8
    r = size * (.86 - .72 * t); pts = c + side * (np.cos(an) * r)[:, None] + up * (np.sin(an) * r)[:, None] + out_ * (size * (.10 + .62 * dome * t ** 1.3))[:, None]
    if snug:        # in until its rim rests on the hair behind it
        off = np.percentile([g.near(p)[0] for p in pts[:26]], 35) - (.26 * size + .0065 * s); pts = pts - out_ * off; c = c - out_ * off
    g.mark("knot", c, out_, up, size)
    face = unit(out_ * .9 + (side * np.cos(an)[:, None] + up * np.sin(an)[:, None]) * .75)
    g.tube(pts, ([0, .1, .85, 1], [.22 * size, .33 * size, .31 * size, .16 * size]), strip, sides=sides, segs=segs, normal=face, every=every * s, shade=1.02, squash=.8)
    if pin:
        a, b = c + (side * .95 + up * .42) * size + out_ * size * .62, c - (side * .92 + up * .30) * size + out_ * size * .52
        g.tube(np.linspace(a, b, 5), size * .040, "bead", sides=4, segs=1, normal=out_, mask=1.); g.card(a + (a - b) * .06, unit(unit(a - b) * .55 + out_ * .8), up, size * .46, size * .46, "gold", mask=1., bend=.05, shade=1.1)


def low_knot(g):
    """Drawn back to a plaited knot at the nape, pinned."""
    s = g.size; under(g); to = (180., .165); goal = drawn(g, to, puff=.004); n = g.out(*to)[0]; bun(g, goal + n * .008 * s, unit(n + [0, -.12, 0]), .040 * s, snug=True); temple_wisps(g, .11)


def side_braid(g, start, to, radius=.0065, lift=.004, sag=.3, segs=14, every=.17):
    """A thin plait laid over the hair from the temple to a point behind."""
    s = g.size; goal = g.at(to[0], to[1] * s); P = g.at(start[0], start[1] * s)
    q = g.comb_out([start[0]], [start[1] * s], lambda p, a, r, d, N: unit(goal - p) + np.array([0, -sag, 0]) * (1 - step(.0, .10 * s, d))[:, None], np.array([np.linalg.norm(P - goal) * 1.35]), steps=26, keep=.35)[0]
    q = stop(g, q, goal, .006 * s); C, N = g.frame(q[:, 0], q[:, 1]); C = C + N * lift * s; g.tube(C, ([0, .08, 1.], [radius * s * .5, radius * s, radius * s]), "plait", sides=4, segs=segs, normal=N, every=every * s, shade=.96, squash=.7); return C[-1], N[-1]


def half_up(g):
    """Long and loose, with a braid from each temple meeting behind in a cord."""
    s = g.size; under(g); draping(g, .50, wander=.12, odds=STRAIGHT, rows=((.72, .048, -.0085, 2, .052), (.34, .0345, -.0040, 2, .046), (None, .0246, .0, 3, .042))); g.E = g.E + .002 * s
    for side in (1., -1.):
        for a, r in ((38, .072), (56, .098)): end, n = side_braid(g, (side * a, r), (side * 178, .098), radius=.0068, segs=11)
    start = g.at(180., .098 * s) + g.out(180., .098 * s)[0] * .007 * s; n = g.out(180., .1 * s)[0]; line = g.hang(start, n * .3 + DOWN, .26 * s, clear=.026, weight=14.)
    binding(g, line[1], line[3] - line[0], .0095 * s, .022 * s); g.mark("knot", line[1], n, DOWN, .0095 * s); rope(g, line[1:], .0088 * s)


def forge_plaits(g):
    """Three heavy plaits, one over the crown and one from each side, bound in gold rings."""
    s = g.size; under(g); g.form(lift=.007, cling=.5, clear=.012, ears=False); line = lambda a: g.line(a) / s
    side_goal = {sd: g.at(sd * 140, .172 * s) for sd in (1., -1.)}
    for sd in (1., -1.):
        az, r = ring(g, .024, lambda a: line(a) - .002, *((30., 178.) if sd > 0 else (-178., -30.))); goal = side_goal[sd]
        for k, off in ((.34, -.0035), (.66, -.0018), (1., 0.)):
            rr = np.maximum(r * k, .020 * s); P = g.at(az, rr); d_ = np.linalg.norm(P - goal, axis=1)
            ps = [over_ears(g, stop(g, q, goal, .012 * s)) for q in g.comb_out(az, rr, lambda p, a, rho, d, N: unit(goal - p), np.minimum(d_ * 1.15 + .01 * s, .34 * s), steps=22, keep=.12)]
            g.layer(ps, .036, ["slick"], off=off, segs=6, wide=3, tilt=.05, bulge=.015, meet=1.55, sway=0., early=0., rim=.002 if k == 1. else None, hold=.001, brow=EAR, emerge=.016, shade=.95)
        n = g.out(sd * 140, .172 * s)[0]; tail = g.hang(goal + n * .004 * s, n * .4 + DOWN + np.array([sd * .1, 0, .1]), .34 * s, clear=.020, weight=18.); rope(g, tail, .0165 * s, bead=True, rings=((.30, .012, .0170 / .0165), (.62, .012, .0170 / .0165)))
    # The middle one starts at the brow and rides the crown.
    q = g.comb_out([0.], [(line(0.) - .004) * s], lambda p, a, rho, d, N: np.stack([-(p[:, 0] - g.h.C[0]) / s * 9, -1.2 * step(.02, .08, (p[:, 2] - g.h.C[2]) / s), 0 * a + 1.], -1), np.array([.245 * s]), steps=40, keep=.5)[0]
    P, N = g.frame(q[:, 0], q[:, 1]); P = P + N * .010 * s; n = N[-1]; low = g.hang(P[-1], unit(P[-1] - P[-3]), .30 * s, clear=.024, weight=16.); whole = np.vstack([P, low[1:]]); Nn = np.vstack([N, g.facing(low[1:])])
    rope(g, whole, .0205 * s, N=Nn, segs=20, bead=True, every=.34, rests=.245 * s, rings=((.62, .013, 1.), (.80, .013, 1.)))


def short_curls(g):
    """The Human man's own, from his painting: a close mop, with a lock or two down over the brow."""
    s = g.size; mop(g, tall=.62, long_=.76, tight=.78, nape=.200); seed = g.rng.uniform(0, 6.3, 3)
    az = np.array([-24., -15, -6, 3, 12, 21, 30]) + g.rng.normal(0, 2., 7); r = np.array([.070, .060, .068, .058, .068, .062, .072]) * s; curl = np.array([1., -1, 1, 1, -1, 1, -1])
    def go(p, a, rho, d, N):
        w = curl * (d / (.020 * s)) + .5 * curl; t = np.radians(a); side = np.stack([np.cos(t), 0 * t, np.sin(t)], -1); return np.stack([0 * a, 0 * a - .9, 0 * a - 1.], -1) + side * (.75 * np.sin(w))[:, None]
    g.form(lift=lambda A, R: .010 + .006 * step(.05, .085, R), cling=.5, clear=-1, ears=False)
    g.layer(g.comb_out(az, r, go, np.array([.040, .052, .062, .050, .066, .054, .036]) * s, steps=16, keep=.35), .021 * g.rng.uniform(.85, 1.2, 7), ["lock1", "lock2", "wave0"], off=.002 + .0015 * np.arange(7) % .004, segs=7, wide=3, tilt=.12 * curl, shade=1.02 + g.rng.normal(0, .06, 7), emerge=.012, early=0., sway=.2,
            lifts=lambda d: .007 * np.sin(np.clip(d / .06, 0, 1) * 3.1))


def mop(g, band=False, tall=1., long_=1., tight=1., nape=None):
    """A mop of loose curls, every one going its own way."""
    s = g.size; under(g, edge=False, shade=.9); g.edging(deep=.016, shade=.9); line = lambda a: g.line(a) / s
    g.form(lift=lambda A, R: (.018 + .012 * step(.13, .04, R) - .008 * step(58, 38, np.abs(A)) * step(.05, .085, R)) * tall, cling=.55, clear=-1 if nape else .012, ears=True, smooth=2.)
    g.shell(lambda a: line(a) + .004 - .028 * (54 < abs(a) < 108), "curls", off=-.007 * tall, shade=.80, patch=.115)
    pts = np.array(g.roots(.0235 * s, inset=-.002 * s, jitter=.4)); order = np.argsort(-pts[:, 1]); pts = pts[order]
    # Ringlets: short locks bent into hooks, lying every way over the body of it.
    for b, k in enumerate(np.array_split(np.arange(len(pts)), 4)):
        az, r = pts[k].T; m = ~((np.abs(az) < 60) & (r > .100 * s)) & ~((np.abs(az) > 46) & (np.abs(az) < 106) & (r > .105 * s)); az, r = az[m], r[m]; turn = g.rng.normal(0, 1.1, len(az)); curl = g.rng.choice([-1., 1.], len(az)) * g.rng.uniform(.5, 1., len(az))
        if nape: m = r < nape * s; az, r, turn, curl = az[m], r[m], turn[m], curl[m]
        def go(p, a_, rho, d, N):
            t = np.radians(a_); out = np.stack([np.sin(t), 0 * t, -np.cos(t)], -1); side = np.stack([np.cos(t), 0 * t, np.sin(t)], -1); w = turn + curl * d / (.013 * tight * s)
            return out * (.5 + np.cos(w) * .8)[:, None] + side * (np.sin(w) * 1.0)[:, None] + DOWN * (step(.03, .10, rho / s) * (.6 + .7 * np.cos(w)))[:, None]
        ps = g.comb_out(az, r, go, .062 * long_ * s * g.rng.uniform(.8, 1.25, len(az)) * (1 - .45 * step(.11, .17, r / s) * bool(nape)), steps=16, keep=.25)
        g.layer(ps, .0165 * g.rng.uniform(.8, 1.25, len(az)), ["lock1", "lock2", "wave0"], off=-.003 + .003 * b + g.rng.uniform(-.002, .003, len(az)), segs=6, wide=2, tilt=.25 * curl, shade=(.92 + .05 * b) * g.rng.uniform(.86, 1.14, len(az)), emerge=.010, early=0., sway=.25, loose=.004,
                lifts=lambda d: .009 * np.sin(np.clip(d / .06, 0, 1) * 3.1))
    for a, r in pts[::3]:
        if nape and r > nape * s: continue
        if (abs(a) < 62 and r > .088 * s) or (50 < abs(a) < 105 and r > .118 * s): continue
        P, N = g.frame(np.array([a]), np.array([r])); sz = g.rng.uniform(.030, .046) * s
        g.card(P[0] + N[0] * g.rng.uniform(-.004, .004) * s, unit(N[0] + g.rng.normal(0, .4, 3)), unit(g.rng.normal(0, 1, 3)), sz * .72, sz * 1.3, g.rng.choice(["curl0", "curl1"]), shade=g.rng.uniform(.98, 1.18), bend=.18, sway=.25)


def kerchief(g):
    """Curls held off the brow by a printed kerchief, knotted behind."""
    s = g.size; mop(g); a = np.linspace(-180, 180, 49); seat_ = .070 + .070 * step(20, 150, np.abs(a)); P, N = g.frame(a, seat_ * s); up = unit(np.gradient(P, axis=0)); across = np.cross(N, up)
    # A band of cloth pressing the curls down where it passes.
    x, y, w, h_ = SHEET["spare"]; V, U, Q, T = [], [], [], []; run = 0.
    for i in range(48):
        long_ = np.linalg.norm(P[i + 1] - P[i]) / (.20 * s); u0 = run % 1; u1 = u0 + long_; run += long_
        if u1 > 1: u0, u1, run = 0., long_, long_
        n = len(V)
        for j, u in ((i, u0), (i + 1, u1)):
            half = (.016 + .003 * np.sin(j * 1.7)) * s
            for q in (-1., 0., 1.): V.append(P[j] + across[j] * half * q + N[j] * (.0085 if q == 0 else .003) * s); Q.append(unit(N[j] + across[j] * q * .5)); U.append(((x + 1 + (w - 2) * u) / SHEET_SIZE, (y + 1 + (h_ - 2) * (q * .5 + .5)) / SHEET_SIZE))
        for q in range(2): T += [[n + q, n + q + 3, n + q + 4], [n + q, n + q + 4, n + q + 1]]
    g.add(V, T, Q, U, shade=np.full(len(V), 1.05), sway=np.zeros(len(V)), mask=1.)
    c = P[0] + N[0] * .012 * s; g.tube(np.stack([c + across[0] * .012 * s, c, c - across[0] * .012 * s]), .013 * s, "band", sides=6, segs=2, normal=N[0], mask=1.)
    for sd in (1., -1.): g.lock(g.hang(c, N[0] * .5 + DOWN + np.array([sd * .25, 0, 0]), .15 * s * (1 if sd > 0 else .8), clear=.026, weight=20., pull=lambda p, d: np.array([0, 0, -34.]) * step(.004 * s, .035 * s, d)), .034 * s, "band", segs=5, normal=None, bulge=.12, sway=1.); g.parts[-1] = g.parts[-1][:6] + (np.ones(len(g.parts[-1][0])),) + g.parts[-1][7:]


def mountain_plait(g):
    """One great plait from the back of the head, ringed, and a thin one before each ear."""
    s = g.size; under(g); to = (180., .172); goal = drawn(g, to, keep=lambda a, r: abs(a) > 64 or not g.full); n = g.out(*to)[0]
    line = g.hang(goal + n * .006 * s, n * .7 + DOWN * .6, .50 * s, clear=.026, weight=16.); rope(g, line, .0215 * s, bead=True, every=.36, tip=.075, rings=[(q, .016, .0205 / .0215) for q in (.03, .34, .66)]); g.mark("knot", line[1], n, DOWN, .0205 * s)
    for sd in (1., -1.):
        a = sd * 60.; r = (g.line(a) - .024 * s); p = g.at(a, r); nn = g.out(a, r)[0]
        q = g.hang(p, nn * .25 + DOWN + np.array([0, 0, -.1]), .24 * s, clear=.012, weight=30., pull=lambda p, d: np.array([-sd * 3., 0, -4.]) * step(.10 * s, .16 * s, d)); rope(g, q, .0098 * s, bead=True, tip=.034, every=.20, sway=.35)


def thinning(g):
    """Gone from the brow to the crown, with a few long strands left to comb over it. Short and
    soft round the sides and back."""
    s = g.size; g.full = False
    round_ = lambda az: np.abs(np.mod(np.asarray(az, float) + 180, 360) - 180)
    g.top_line = lambda az: np.interp(round_(az), [46, 52, 58, 66, 80, 100, 125, 150, 180], [.136, .116, .097, .080, .063, .052, .047, .045, .044]) * s
    under(g, shade=1.06); a = 180 + np.arange(-122., 123, 14.5) + g.rng.normal(0, 1.5, 17); edge_ = np.stack([np.where(a > 180, a - 360, a), g.top_line(a) + .004 * s], 1)
    back_comb(g, lambda a, th: np.clip((.340 - th) * .62, .034, .078), 1., gap=.0225, width=.027, lift=lambda A, R: .0040 + .0045 * step(.05, .10, R) - .0040 * step(.15, .20, R), front=edge_, deep=.0050, wild=.24, clear=-1, sway=.06)
    # What is left on top.
    az = np.array([-52., -36, -17, -3, 14, 33, 50, -120, 118]) + g.rng.normal(0, 2., 9); r = np.array([.070, .046, .070, .040, .062, .072, .056, .020, .026]) * s
    g.form(lift=.0030, cling=.4, clear=-1, ears=False); seed = g.rng.uniform(0, 6.3, 3)
    def go(p, a, rho, d, N):
        f = np.zeros_like(p); f[:, 2] = 1.; f[:, 0] = .25 * (p[:, 0] - g.h.C[0]) / (.05 * s); f[:, 1] = -.9 * step(.0, .07 * s, p[:, 2] - g.h.C[2]); return f + swayers(g, a, d, .07 * s, .30, seed)
    g.layer(g.comb_out(az, r, go, g.rng.uniform(.095, .130, 9) * s, steps=18, keep=.7), .030 * g.rng.uniform(.8, 1.25, 9), ["wisp0", "wisp1"], off=.0002 + .0003 * np.arange(9) / 9, segs=6, wide=3, tilt=.0, shade=.96, emerge=.02, sway=.10, taper=((0, .25, 1), (.6, 1, .8)))


STYLES = {1: cropped, 2: tousled, 3: swept_back, 4: shaved_sides, 5: bob, 6: waves, 7: long_loose, 8: tied_tail, 9: topknot, 10: coils, 11: locs, 12: plait_crown, 13: two_plaits, 14: cornrows,
          15: low_knot, 16: half_up, 17: forge_plaits, 18: mop, 19: kerchief, 20: mountain_plait, 21: thinning}
FULL = (10, 14)         # the only ones that cover a Zo's bald crown
