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


# For hair worn loose: it bends often enough to be round against the sky, and closest where it turns over the shoulder.
FALLS = (.014, .030, .047, .065, .084, .103, .122, .141, .160, .177, .193, .208, .223, .239, .257, .279, .306, .342, .390, .445, .505, .570, .640)
# What lies beneath, and is never an outline, bends half as often.
DEEP_FALLS = FALLS[1::2]


# ---- what styles share

def carried(g, pts, sway=1., soft=.045, rests=0.):
    """Everything laid while this is open hangs as one, along pts: a plait, its ties and its brush. sway: how
    freely its end swings. Little for what lies before the shoulder: hair flies back as she runs, and that
    would be into her. rests: how much of the line lies on the head and doesn't swing."""
    class Hold:
        def __enter__(self): self.a = len(g.parts)
        def __exit__(self, *_): g.whole.append((self.a, len(g.parts), pts, soft, sway, rests))
    return Hold()


def under(g, edge=True, shade=1., region=None, where=None, lift=.0030, stubble=True):
    """The close dark layer nothing may show skin through, and the fine hairs at its rim."""
    s = g.size; bare = "crown" in g.h.spec and not g.full
    g.cap("shade", lift=lift * s, shade=shade, fade=.012 * s, inset=.003 * s, region=region, cols=27 if g.full else 40)
    if edge: g.edging(where=where or (lambda a: abs(a) < 75 or abs(a) > 104))
    if bare and stubble: g.stubble()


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
    ph = seed[0] + 1.5 * np.sin(np.radians(az) * 2 + seed[1]) + .6 * np.sin(np.radians(az) * 4 + seed[2])
    across = np.stack([np.cos(np.radians(az)), 0 * az, np.sin(np.radians(az))], -1)
    return across * (amount * np.sin(d / per * 6.28 + ph) * step(0, .05 * g.size, d))[:, None]


def fall(g, side, front=60., wander=.25, per=.13, over=1.3, before=False, part=0., behind=1.):
    """Down, off the face, and behind the shoulder. side: which way of the parting each lock goes; 0 where it
    is already its own side's. before: whether it comes down beside the face and before the shoulder instead, for each or for all.
    behind: how much it is drawn off the face and behind the shoulder at all. What is cut short hangs where it falls.
    The way a lock is combed depends on where it is and not on which it is, so neighbours run side by side."""
    s = g.size; seed = g.rng.uniform(0, 6.3, 3); left = {"x": None}; before = np.asarray(before, bool)
    def go(p, az, rho, d, N):
        r = rho / s; x = (p[:, 0] - g.h.C[0]) / s; round_ = np.abs(az); sgn = np.where((side != 0) & ((round_ < 12) | (r < .092)), side, np.sign(az)); f = np.zeros_like(p)
        lat = 1 - step(.012, .062, np.abs(x - part * (r < .10)))                         # over from the parting, and less the further from it
        f[:, 0] += sgn * (over * lat * (side != 0) * (1 - step(.085, .110, r)) + .10 * (1 - step(80, 120, round_)))
        face = (1 - step(front, front + 30, round_)) * step(.030, .060, r)              # off the brow: along the hairline and back over the ear, not down over the eyes
        low = step(.104, .150, r); f[:, 1] = -1 + .90 * face * (1 - low); f[:, 2] += face * (.62 + .55 * step(25, 58, round_)) * (1 - .55 * low) * (1 - (1 - behind) * step(.090, .125, r)) * np.where(before, 1 - .9 * step(.085, .120, r), 1.); f[:, 0] += .32 * sgn * face * (1 - low)
        turn = np.where(before, 300., 62.)          # how far round from the brow a lock must be to go behind
        gone = behind * step(.150, .205, r) * step(turn - 4, turn + 22, round_) * (1 - step(140, 165, round_))
        # Behind the shoulder, and then straight down from where it left the neck: a curtain, not a fan.
        left["x"] = np.where((r < .185) | (left["x"] is None), x, 0. if left["x"] is None else left["x"])
        back = round_ > turn + 6; aim = np.clip(left["x"] * 1.25, -.070, .070)
        if back.sum() > 5:      # spaced evenly across it, in the order they lie
            rank = np.argsort(np.argsort(left["x"][back])); aim[back] = aim[back] * .15 + np.linspace(-.070, .070, back.sum())[rank] * .85
        stray_ = x - aim
        f[:, 2] += 1.7 * gone * step(.01, .05, np.abs(stray_) + .02 * (round_ < 112)); f[:, 0] -= 19. * behind * np.clip(stray_, -.05, .05) * step(.150, .215, r) * step(turn - 4, turn + 22, round_)
        # Before the shoulder it keeps beside the neck, and from the collar hangs plumb.
        f[:, 2] += np.where(before, (-.50 * step(.15, .21, r) * step(56, 74, round_) + .9 * step(52, 40, round_)) * step(.30, .24, r), 0.); f[:, 0] += np.where(before, 9. * (sgn * .057 - np.clip(x, -.12, .12)) * step(.17, .24, r), 0.)
        return f + swayers(g, az, d, per * s, wander, seed)
    return go


def strays(g, n, length, lo=.25, hi=.95, off=.0045, front=60., width=.013):
    """A few thin locks lying across the rest, so it is not too well behaved."""
    s = g.size; az = g.rng.uniform(-170, 170, n); az = az if g.full else np.sign(az) * (56 + np.abs(az) * .66); t = g.rng.uniform(lo, hi, n); r = np.array([float(g.top_line(a)) + (g.line(a) - float(g.top_line(a))) * q for a, q in zip(az, t)])
    paths = g.comb_out(az, r, fall(g, np.sign(az) * .3, front, wander=.5), length * s * g.rng.uniform(.6, 1., n), steps=26, keep=.8)
    g.layer(paths, width * g.rng.uniform(.7, 1.3, n), ["wisp0", "wisp1", "lock1"], off=off, levels=FALLS, wide=2, shade=1.02 + g.rng.normal(0, .03, n), tilt=.0, emerge=.05, taper=((0, .16, 1), (0, 1, 1)))


def hem(g, paths, low):
    """Cut combed locks off where they reach low(az), measured down from the crown. None shorter than four steps."""
    out = []
    for q in paths:
        past = q[:, 1] > np.array([low(a) for a in q[:, 0]]) * g.size; i = int(np.argmax(past)) if past.any() else len(q) - 1
        out.append(q[:max(i, 4) + 1])
    return out


def parted(g, high, part=0., end=.045, low=.42, wide=.040):
    """Close to the skin where hair parts and where it leaves the face, and only then as full as high(A, R) says:
    it lies over from a parting and rises from it slowly, without a ridge on either side."""
    line = lambda A: g.line(A) / g.size
    def lift(A, R):
        a = np.radians(A); x, z = R * np.sin(a), -R * np.cos(a); brow = 1 - .72 * (1 - step(.0, .052, np.abs(line(A) - R))) * (1 - step(76, 100, np.abs(A)))
        seam = 1 - (1 - low) * (1 - step(.0, wide, np.abs(x - part * (1 - .5 * step(-.09, .03, z))))) * step(end + .035, end - .010, z) * (R < .14)
        return high(A, R) * np.minimum(brow, seam)
    return lift


def front_edge(g, n):
    """Where hair begins before the temple on a head that is bald on top: n places from the crown's edge down, on either side."""
    s = g.size; a = np.arange(40., 110., .5); out = []
    for sg in (1, -1):
        top, low = np.array([float(g.top_line(q * sg)) for q in a]), np.array([g.line(q * sg) / s for q in a]); k = np.where(top < low - .004)[0]
        i = np.concatenate([k[:20][::-1], k[:1], k[:34]]); edge = np.stack([a[i], np.concatenate([top[k[:20]][::-1], low[k[:1]], low[k[:34]] - .003])], 1)          # in along the crown's edge to the foremost of it, then down the hairline
        x = edge[:, 1] * np.sin(np.radians(edge[:, 0])); z = -edge[:, 1] * np.cos(np.radians(edge[:, 0])); d = np.concatenate([[0], np.cumsum(np.hypot(np.diff(x), np.diff(z)))]); t = np.linspace(.12, .97, n) * d[-1]
        x, z = np.interp(t, d, x), np.interp(t, d, z) + .003; out.append(np.stack([sg * np.degrees(np.arctan2(x, -z)), np.hypot(x, z) * s], 1))
    return np.concatenate(out)


def outward(g, go, which, near=.060, far=.125):
    """Combed straight out from the crown at first, and only then as go has it: else what lies behind the crown all runs together
    down the middle of the back, and it stands open to either side of that. which: for which locks."""
    def way(p, a, r, d, N):
        k = (which * (1 - step(near, far, r / g.size)))[:, None]; return unit(go(p, a, r, d, N)) * (1 - k) + unit(g.at(a, r + .001 * g.size) - g.at(a, r)) * k
    return way


def draping(g, length, part=0., lift=None, odds=MIXED, wander=.25, per=.13, before=0, cling=.26, rows=None, over=1.3, top_gap=.0190, back=.036, fine=1., ragged=1., behind=1., level=None, under_=0., shape=None, bends=None):
    """Hair that falls from a parting: rings from underneath outwards, then the parting itself, and over all of it
    thinner locks that go their own way. Each ring starts higher up and lies over the last. The lower ones are wide,
    dark and plain; what is seen is laid in rounded locks of many widths, no two ending level. fine: how many of the thin ones.
    before: how many locks at each temple come down before the shoulder. level: cut straight, this far down. under_: how far the ends turn in.
    shape: changes the way it is combed, for a whole ring. bends: the heights at which it bends, in place of its own."""
    s = g.size; line = lambda a: g.line(a) / s; g.soften, g.hollow = .66, .36; g.least_lit = .88
    high = lift or (lambda A, R: .0085 + .0085 * step(.02, .10, R))
    g.form(lift=parted(g, high, part) if g.full else high, cling=cling, clear=.022)
    shape = shape or (lambda go: go); falls = bends or FALLS; deep_falls = falls[1::2] if bends else DEEP_FALLS
    comb = lambda side, before=False: shape(fall(g, side, wander=wander, per=per, before=before, over=over, part=part, behind=behind)); rng = g.rng; keep = .58
    lay = g.layer if level is None else lambda paths, *a, **k: g.layer(hem(g, paths, lambda q: level + .010 * (rng.random() - .5) + .004 * np.cos(np.radians(q))), *a, lifts=lambda q: -under_ * step(level - .100, level, q + .03) ** 2, **k)
    cut = lambda az, r, k=1.: (length * (1 - .13 * ragged * k * rng.random(len(az)) ** 1.5) - np.maximum(r / s - .03, 0) * .75) * s
    if not g.full:
        if g.body == "zo_m":          # his back is broad: a few wide locks lie under the rest, where it would part and show it
            az = np.array([158., 170, 182, 194, 206]); az = np.where(az > 180, az - 360, az); r = np.array([float(g.top_line(q)) + .040 for q in az]) * s; far = g.h.C[0] + np.array([.046, .023, 0, -.023, -.046]) * s
            down = lambda p, a, rho, d, N: np.stack([-6. * (p[:, 0] - far) / s * step(.16, .24, rho / s), 0 * a - 1, .25 * step(.16, .24, rho / s)], -1)
            g.layer(g.comb_out(az, r, down, length * .92 * s, steps=30), .066, LOCKS[:3], off=-.0115, levels=DEEP_FALLS, wide=3, tilt=0., least=.074 * s, shade=.90, emerge=.03)
        for j, (k, gap, off, wide, wid, bends) in enumerate(((.72, .034, -.0100, 2, .040, DEEP_FALLS), (.40, .029, -.0055, 3, .039, DEEP_FALLS), (.06, .0195, .0, 3, .031, FALLS))):
            az, r = ring(g, gap, lambda a, k=k: float(g.top_line(a)) + (line(a) - float(g.top_line(a))) * k + .001); side = np.sign(az); n = len(az)
            g.layer(g.comb_out(az, r, comb(side), cut(az, r), steps=44, keep=keep), wid * rng.uniform(.80, 1.20, n), LOCKS, odds=odds, off=off + (rng.uniform(-.0008, .0016, n) if j == 2 else 0.), levels=bends, wide=wide, tilt=.070 * np.where(side < 0, -1., 1.), bulge=.10 if j == 2 else .03, least=wid * 1.55 * s if j < 2 else 0.,
                    shade=.90 + .05 * j + rng.normal(0, .028, n), emerge=.022, crown=.002 if j == 2 else None, every=.019 if j == 2 else .040, leave=.5, root=.0032 if j == 2 else .0012)
        front = front_edge(g, 9); n = len(front); az, r = front.T; side = np.sign(az)          # and along the edge before the temple, or the ends of all those show there
        g.layer(g.comb_out(az, r, comb(side), cut(az, r), steps=44, keep=keep), .027 * rng.uniform(.85, 1.15, n), LOCKS, odds=odds, off=.0016 - .0003 * np.tile(np.arange(n // 2), 2), levels=FALLS, wide=3, tilt=.06 * side, bulge=.08, shade=1. + rng.normal(0, .028, n), emerge=.020, every=.019, root=.0034, leave=.5)
    else:
        a = np.concatenate([np.arange(20., 78, 8.3), -np.arange(20., 78, 8.3)]) + rng.normal(0, 1., 14); r = np.array([g.line(q) for q in a]) - .003 * s; sd = np.sign(a)
        ahead = np.argsort(np.argsort(-np.abs(a))) < 2 * before
        lay(g.comb_out(a, r, comb(sd, ahead), length * s * rng.uniform(.80, .95, 14) * np.where(ahead, .92, 1.), steps=40, keep=keep), .033 * rng.uniform(.9, 1.15, 14), LOCKS, odds=odds, off=np.where(ahead, .0006, -.0045 - .0003 * np.abs(a) / 10), levels=falls, root=.0036, leave=.80, taper=((0, .06, .16, 1.), (.50, .75, 1., 1.)), wide=3, tilt=.07 * sd, bulge=.05, shade=.95 + rng.normal(0, .028, 14), emerge=.045, rim=.002, every=.019)
        for j, (rho, gap, off, wide, wid, bends) in enumerate(rows or ((.80, .040, -.0115, 2, .046, deep_falls), (.54, .034, -.0080, 2, .044, deep_falls), (.30, .0265, -.0032, 3, .036, falls), (None, top_gap, .0, 3, .031, falls))):
            if rho is None:
                # The parting, brow to crown, and from the crown a fan down the back under the last of it.
                n = max(int(.155 / gap), 3); tt = np.repeat(np.linspace(0, 1, n), 2); side = np.tile([1., -1.], n)
                z = -(line(part / .08 * 57) - .006) + tt * (line(0.) + back - .003); x = part * (1 - .5 * tt) + side * .0015
                m = 21; fan = 180 - np.linspace(-1, 1, m) * 88 + rng.normal(0, 1.2, m); fan = np.where(fan > 180, fan - 360, fan)
                order = np.concatenate([rng.uniform(-.0010, .0012, m), np.repeat(np.arange(n)[::-1], 2) * .0005 + .0006])
                e = m + 2 * n; beside = [[q for q in (i - 1, i + 1) if 0 <= q < m] for i in range(m)] + [[q for q in (i - 2, i + 2) if m <= q < e] for i in range(m, e)]          # down the back, and along each side of the parting
                az = np.concatenate([fan, np.degrees(np.arctan2(x, -z))]); r = np.concatenate([rng.uniform(.026, .034, m) * s, np.hypot(x, z) * s]); side = np.concatenate([np.zeros(m), side])
                if abs(part) > .020:          # parted well to one side: a last lock from the very brow, over the fold of the one behind it
                    sg = np.sign(part); beside += [[]]; order = np.append(order, n * .0005 + .0036); q = (abs(part) / .08 * 57 - 7.) * sg; az = np.append(az, q); r = np.append(r, g.line(q) - .001 * s); side = np.append(side, -sg)
            else:
                order = 0.; az, r = ring(g, gap, lambda a, k=rho: line(a) * k if abs(a) > 40 else line(a) * (k + (1 - k) * .55)); side = np.where(az > part / .08 * 57, 1., -1.)
                if rho > .45: m = np.abs(az) > 74; az, r, side = az[m], r[m], side[m]          # the temples have their own
            go = comb(side)
            if rho is None: go = outward(g, go, np.arange(len(az)) < m)
            last = rho is None; out = dict(root=.0042, hold=.001, brow=46, front=True) if last else {}          # at the parting one sees where they begin
            lay(g.comb_out(az, r, go, cut(az, r), steps=44, keep=keep), wid * rng.uniform(.84, 1.18, len(az)), LOCKS, odds=odds, off=off + order, levels=bends, wide=wide, tilt=.070 * np.where(side < 0, -1., 1.), bulge=.10 if last else .05, least=wid * 1.55 * s if rho is not None and rho < .6 else 0.,
                    shade=.90 + .035 * j + rng.normal(0, .030, len(az)), emerge=.026, beside=beside if last else None, every=(.019 if last else .027) if j > 1 else .040, widest=.064 if odds is WAVY else .046, cover=(.03, 1.) if last else (0., 1.), **out)
    # Thin locks over the rest, from all over the head: each a little proud of it, and ending where it likes.
    n = int(round(26 * fine)); az = (np.arange(n) + rng.uniform(.1, .9, n)) / n * 360 - 180; az = az if g.full else np.sign(az) * (54 + np.abs(az) * .70); t = np.where(np.arange(n) % 3 == 0, rng.uniform(.55, .9, n), rng.uniform(.16, .5, n))
    r = np.array([float(g.top_line(q)) + (g.line(q) - float(g.top_line(q))) * k for q, k in zip(az, t)]); x = r / s * np.sin(np.radians(az)); side = np.where(np.abs(x - part) < .004, 1., np.sign(x - part)); ahead = (np.abs(az) < 50) & g.full
    az, r, side = az[~(ahead & (t > .5))], r[~(ahead & (t > .5))], side[~(ahead & (t > .5))]; n = len(az)
    if before and g.full:          # and one or two beside those at the temple
        q = np.array([63., 74., -58., -70.]); az = np.append(az, q); r = np.append(r, [g.line(a) - .010 * s for a in q]); side = np.append(side, np.sign(q)); n += 4
    lay(g.comb_out(az, r, shape(fall(g, side, before=np.arange(n) >= n - 4 * bool(before and g.full), wander=wander * 1.25 + .10 * behind, per=per * .9, over=over, part=part, behind=behind)), cut(az, r, 1.9), steps=44, keep=keep), rng.uniform(.010, .019, n), ["lock0", "lock1", "lock2", "wisp0", "wisp1"] if odds is not WAVY else ["wave0", "wave1", "lock1", "wisp0", "wisp1"], odds=[.24, .24, .20, .16, .16],
            off=rng.uniform(.0012, .0042, n), levels=falls, wide=2, tilt=0., shade=1.03 + rng.normal(0, .045, n), emerge=.045, taper=((0, .14, 1), (.3, 1, 1)), every=.022)


def pitch(g, az, rho):
    """How far back over the head a point is: 0 at the brow's height in front, over the crown, down to the nape."""
    a = np.radians(az); el = np.clip(1 - np.asarray(rho) / TURN, -.45, 1) * np.pi / 2; back = -np.cos(a) * np.cos(el)
    return np.arctan2(back, np.where(back < 0, np.maximum(np.sin(el), 0), np.sin(el))) * .09 + .1414


# ---- the styles

def trimmed(g, long_, low, gap=.0190, width=.0150, wild=.3, turn=.30, up=0., deep=.0050, odds=STRAIGHT, bins=5, keep=None, part=None, segs=4):
    """Hair cut short and left to fall out from the whorl behind the crown: forward on top, down at the sides and behind, in many narrow
    locks, the higher over the lower. long_(az, rho): how long it is cut; low(az): where it stops. turn: how far each lock goes its own
    way. up: how far the ends stand off. part: everything ahead of the crown goes to one side (+ to their left)."""
    s = g.size; rng = g.rng; line = lambda a: g.line(a) / s; seed = rng.uniform(0, 6.3, 3)
    pts = np.array(g.roots(gap * s, inset=.004 * s, jitter=.4, keep=keep)); rim = ring(g, gap * .85, lambda a: line(a) - .003)
    if keep is not None: rim = rim[:, [bool(keep(*q)) for q in rim.T]]
    az = np.concatenate([pts[:, 0], rim[0]]); r = np.concatenate([pts[:, 1], rim[1]]); whorl = g.spot(178., .040 * s); order = np.argsort(-np.linalg.norm(g.spot(az, r) - whorl, axis=1)); az, r = az[order], r[order]
    for b, k in enumerate(np.array_split(np.arange(len(az)), bins)):
        own = rng.normal(0, turn, len(k))
        def go(p, az_, rho, d, N):
            rn = rho / s; a = np.radians(az_); round_ = np.abs(az_); ahead = 1 - step(64, 112, round_)
            out = np.stack([np.sin(a), 0 * a, -np.cos(a)], -1); side = np.stack([np.cos(a), 0 * a, np.sin(a)], -1); top = 1 - step(.045, .095, rn)
            away = (p - whorl) * [1., 0, 1.]; far = np.linalg.norm(away, axis=1)[:, None] / s; out = out * (1 - top[:, None]) + away / s / np.maximum(far, .012) * top[:, None]
            f = out * (.50 + .5 * top)[:, None] + DOWN * (.10 + .95 * step(.045, .10, rn))[:, None] + side * (own * (1 - .5 * top))[:, None] + np.cross(N, away / s / np.maximum(far, .012)) * (.9 * step(.045, .010, far[:, 0]) + own * top * .5)[:, None]
            f[:, 2] += (.75 * step(30, 56, round_) * step(104, 84, round_) * step(.085, .12, rn) - .30 * step(60, 78, round_) * step(112, 90, round_) * step(.05, .09, rn))          # clear of the eyes, and forward over the top of the ear
            f[:, 0] -= .40 * np.sign(az_) * step(118, 150, round_) * step(.13, .17, rn)
            if part is not None: f[:, 0] -= part * ahead * (1 - step(.10, .14, rn))
            return f + swayers(g, az_, d, .055 * s, wild, seed)
        L = np.array([long_(a, q / s) for a, q in zip(az[k], r[k])]) * s * rng.uniform(.80, 1.20, len(k))
        paths = hem(g, g.comb_out(az[k], r[k], go, L, steps=12, keep=.5), low)
        g.layer(paths, width * rng.uniform(.70, 1.35, len(k)), LOCKS, odds=odds, off=-deep * (1 - b / (bins - 1)) + rng.uniform(-.0006, .0010, len(k)), segs=segs, wide=3 if b >= bins - 1 else 2, bulge=.07, shade=.96 + .015 * b + rng.normal(0, .035, len(k)),
                tilt=.08 * np.where(rng.random(len(k)) < .5, -1., 1.), emerge=.011, early=0., sway=.10, lifts=(lambda d: up * (d / .06) ** 2) if up else None)
    # Nothing stays bare where they all turn out from: two rings of short ones curl across it, the inner over the outer.
    def turn_in(p, az_, rho, d, N):
        away = (p - whorl) * [1., 0, 1.]; q = np.linalg.norm(away, axis=1)[:, None]; away = away / np.maximum(q, 1e-5); k = step(.004, .026, d / s)[:, None]; return np.cross(N, away) * (1.1 - .8 * k) - away * (.9 * (1 - k)) + away * 1.2 * k
    for n, near, far, off in ((13, .021, .029, .0), (9, .010, .016, .0008)):
        t = np.arange(n) * 2 * np.pi / n + rng.normal(0, .2, n); P = whorl + np.stack([np.cos(t), 0 * t, np.sin(t)], -1) * (rng.uniform(near, far, n) * s)[:, None]; az, r, _ = g.h.flat(P)
        g.layer(g.comb_out(az, r, turn_in, long_(180., .03) * .72 * s * rng.uniform(.8, 1.1, n), steps=14, keep=.6), width * 1.15, LOCKS, odds=odds, off=off + rng.uniform(0, .0010, n), segs=5, wide=3, bulge=.07, shade=1.0 + rng.normal(0, .03, n), emerge=.007, early=0., sway=.08)


def cropped(g):
    """Clipped close at the sides and behind, short on top and brushed forward."""
    s = g.size; line = lambda a: g.line(a) / s
    g.cap("crop", lift=.0024 * s, shade=1.28 if g.full else 1.10, fade=.012 * s, cols=36, rows=9, patch=.055 * s)
    if not g.full: return g.cap("crop", lift=.0042 * s, shade=1.2, fade=.034 * s, inset=.004 * s, cols=30, rows=6, patch=.062 * s)
    g.soften, g.hollow = .66, .22; ends = lambda a: np.interp(abs(a), [0, 30, 52, 70, 110, 180], [line(0) + .010, line(30) + .006, line(52) - .004, .100, .104, .112])
    g.form(lift=lambda A, R: .0050 + .0055 * (1 - step(.050, .10, R)), cling=.5, clear=-1, ears=False)
    trimmed(g, lambda a, r: .046 - .014 * step(.05, .10, r), ends, gap=.0125, width=.0080, wild=.22, turn=.34, up=.0016, deep=.0034, segs=4, keep=lambda a, r: r / s < ends(a) - .012)


def tousled(g):
    """Short and unruly, falling where it likes."""
    if g.body == "human_m": return short_curls(g)
    if g.body == "dwarf_m": g.tidy = "strays"
    s = g.size; line = lambda a: g.line(a) / s; under(g, edge=False); g.edging(deep=.016, where=lambda a: abs(a) < 80 or abs(a) > 112); g.soften, g.hollow = .60, .34
    g.form(lift=lambda A, R: .0115 + .0085 * (1 - step(.045, .11, R)) - .005 * step(.14, .20, R) - .004 * step(56, 70, np.abs(A)) * (1 - step(108, 124, np.abs(A))) * step(.08, .11, R), cling=.45, clear=-1, ears=False)
    # Down over the brow, clear of the eyes; to a point before each ear and over the top of it; off the collar behind.
    low = lambda a: np.interp(abs(a), [0, 22, 40, 56, 68, 80, 106, 118, 140, 180], [line(0) + .036, line(22) + .032, line(40) + .020, line(56) + .012, line(68) + .018, line(80) + .010, line(106) + .007, line(118) + .014, line(140) + .020, line(180) + .022])
    trimmed(g, lambda a, r: np.interp(r, [.02, .07, .12, .18], [.090, .084, .066, .050]), low, gap=.0145, width=.0108, wild=.55, turn=.36, up=.0055, deep=.0080, bins=6, odds=[.24, .22, .22, .16, .16], part=.35)
    # A few that will not lie down.
    az = g.rng.uniform(-180, 180, 16); r = g.rng.uniform(.015, .085, 16) * s; seed = g.rng.uniform(0, 6.3, 3); own = g.rng.normal(0, .9, 16)
    def go(p, az_, rho, d, N): a = np.radians(az_); return np.stack([np.sin(a), 0 * a, -np.cos(a)], -1) + np.stack([np.cos(a), 0 * a, np.sin(a)], -1) * own[:, None] + DOWN * .6 * step(.05, .10, rho / s)[:, None] + swayers(g, az_, d, .05 * s, .5, seed)
    g.layer(g.comb_out(az, r, go, g.rng.uniform(.045, .075, 16) * s, steps=12, keep=.6), g.rng.uniform(.007, .012, 16), ["wisp0", "wisp1", "lock1"], off=.001, segs=5, wide=2, shade=1.03, tilt=0., emerge=.012, early=0., sway=.3, lifts=lambda d: .013 * (d / .06) ** 2)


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
                shade=.95 + .015 * b + g.rng.normal(0, .035, k.sum()), tilt=.08 * np.where(side < 0, -1., 1.), emerge=.020, early=0., sway=sway, lifts=(lambda d: tips * (d / .10) ** 2) if tips else None)


def swept_back(g):
    """Combed back off the brow, full on top, turning up a little at the nape."""
    s = g.size; under(g); g.soften, g.hollow = .62, .26
    back_comb(g, lambda a, th: np.clip((.355 - th) * .92, .056, .165), 1., gap=.0225, width=.030, bins=6, deep=.0085, lift=lambda A, R: .007 + .013 * (1 - step(.06, .12, R)) + .005 * step(100, 150, np.abs(A)), tips=.004, wild=.22)


def shaved_sides(g):
    """Clipped at the sides, left long on top and thrown across to one side."""
    s = g.size; top = lambda a, r: step(.012, -.004, r / s - (.058 + .030 * np.abs(np.cos(np.radians(a))) ** 1.5))
    g.cap("crop", lift=.0028 * s, shade=1.05, fade=.014 * s, cols=36, rows=7, patch=.075 * s)
    g.cap("shade", lift=.0036 * s, shade=1., fade=.006 * s, inset=.004 * s, region=top)
    ends = lambda A: .058 + .032 * np.abs(np.cos(np.radians(A))) ** 1.5          # how far down the long part goes
    g.form(lift=lambda A, R: (.010 + .014 * (1 - step(.05, .10, R))) * (1 - .80 * step(.046, .0, ends(A) - R) * step(-4, -40, A) * step(-176, -140, A)), cling=.4, clear=.012)
    pts = np.array(g.roots(.0165 * s, inset=.004 * s, jitter=.35, keep=lambda a, r: r / s < .054 + .032 * abs(np.cos(np.radians(a))) ** 1.5)); az, r = pts.T
    x = np.array([g.spot(a, q)[0] - g.h.C[0] for a, q in pts]) / s; k = np.argsort(x); az, r, x = az[k], r[k], x[k]; seed = g.rng.uniform(0, 6.3, 3); rng = g.rng
    # Everything goes over to his left and back; the rows nearest the far side lie on top, and a few thin ones on those.
    def go(p, az_, rho, d, N):
        f = np.zeros_like(p); f[:, 0] = 1.; f[:, 2] = .55 + .5 * (1 - step(-.07, -.02, (p[:, 2] - g.h.C[2]) / s)); f[:, 1] = -.45 * step(.04, .09, rho / s); return f + swayers(g, az_, d, .08 * s, .30, seed)
    for b, k in enumerate(np.array_split(np.arange(len(az)), 6)[::-1]):
        L = (.125 - .35 * np.maximum(x[k], -.03)) * s * rng.uniform(.80, 1.14, len(k)); paths = g.comb_out(az[k], r[k], go, L, steps=16, keep=.5)
        g.layer(paths, .0235 * rng.uniform(.7, 1.3, len(k)), LOCKS, odds=MIXED, off=-.010 + .0021 * b + rng.uniform(0, .0016, len(k)), levels=np.arange(-.09, .13, .018), along=lambda a_, r_: np.sin(np.radians(a_)) * np.minimum(r_, .10), bulge=.07,
                shade=.95 + .02 * b + rng.normal(0, .035, len(k)), tilt=-.07, emerge=.018, early=0., lifts=lambda d: .004 * (d / .10) ** 2)
    k = rng.choice(len(az), 14, replace=False); g.layer(g.comb_out(az[k], r[k], go, .105 * s * rng.uniform(.7, 1.1, 14), steps=16, keep=.5), rng.uniform(.008, .014, 14), ["wisp0", "wisp1", "lock1"], off=rng.uniform(.002, .0045, 14), segs=6, wide=2, tilt=0., shade=1.04, emerge=.02, taper=((0, .16, 1), (.2, 1, 1)))


def bob(g):
    """Cut level at the jaw, parted to one side, turning under."""
    under(g); draping(g, .250, part=.022, odds=STRAIGHT, wander=.06, cling=.34, lift=lambda A, R: .009 + .013 * step(.03, .12, R), ragged=.25, behind=.30, fine=.8, level=.236, under_=.010)


def waves(g):
    """To the shoulder, loose and waving, parted off the middle."""
    under(g); draping(g, .330, part=-.018, odds=WAVY, wander=.55, per=.105, before=2, cling=.18, lift=lambda A, R: .010 + .014 * step(.03, .12, R), fine=1.3)


def long_loose(g):
    """Parted in the middle, falling free behind the shoulders and down the back."""
    under(g); draping(g, .50, before=3 if g.body[-1] == "f" else 0)


def drawn(g, to, gap=.025, width=.038, inset=.002, tie=.012, lift=None, strips=("slick",), rows=((1., 0.), (.62, -.0022), (.30, -.0034)), keep=None, slack=.0, shade=1., puff=.0, taper=.42, where=None, sag=0., round_=None, segs=7, edge=None, bare=((1., 0.), (-1, .0006), (.0, .0012)), meet=1.55):
    """All of it drawn close to the head toward one gathering point (az, rho). edge(az): how far down it is drawn from, where the rest is left loose."""
    s = g.size; g.form(lift=lift or (lambda A, R: .0062 + puff * step(.02, .08, R)), cling=2.5, clear=.010, ears=False, smooth=1.1, snug=True)
    goal = g.at(to[0], to[1] * s); via = None if round_ is None else g.at(180., round_ * s)          # round_: hair from the far side goes round behind the head at this height, not over it
    if not g.full: rows = bare
    for k, off in rows[::-1]:
        if k < 0:        # a Zo's hair begins in front with an upright edge: rows start there too
            at = next(q for q in range(50, 90) if g.line(q) / s - float(g.top_line(q)) > .045)
            at += 5; e = np.arange(float(g.top_line(at)) + .014, min(float(g.line(at)) / s - .004, .112), gap * .85); az = np.concatenate([np.full(len(e), at), np.full(len(e), -at)]).astype(float); r = np.tile(e, 2) * s
        else: az, r = ring(g, gap, lambda a: float(g.top_line(a)) + ((edge(a) if edge else g.line(a) / s) - float(g.top_line(a))) * k - (inset if k else -.002))
        if keep is not None:
            m = np.array([keep(a, q / s) for a, q in zip(az, r)], bool); az, r = az[m], r[m]
        if not g.full: m = ~((np.abs(az) > 55) & (np.abs(az) < 113) & (r > .112 * s)); az, r = az[m], r[m]          # the hair before his ears is short
        if not len(az): continue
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
        g.layer(paths, width * g.rng.uniform(.9, 1.15, len(az)), list(strips), off=off + g.rng.uniform(0, .0006, len(az)), segs=segs, wide=3, tilt=.05, bulge=.015, shade=shade * (.96 + g.rng.normal(0, .05, len(az))), emerge=.018, meet=meet, sway=0., early=0., rim=inset if k == 1. and not edge else None, crown=.003 if k == 0. else None, hold=.001, brow=EAR)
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
    """One or two thin locks that got away in front of the ear, turning on themselves as they fall."""
    s = g.size; rng = g.rng; az = np.array([sd * a for sd in (-1, 1) for a in np.linspace(60, 67, n)]) + rng.normal(0, 1., 2 * n); r = np.array([g.line(a) for a in az]) - .010 * s; m = len(az)
    keep = g.E.copy(); g.form(lift=.0075, cling=.05, clear=.014, ears=False); L = np.tile(np.linspace(1., .62, n), 2) * length * s * rng.uniform(.88, 1.1, m)
    paths = g.comb_out(az, r, lambda p, a, rho, d, N: np.stack([0 * a, 0 * a - 1, .14 + 0 * a], -1), L, steps=18, keep=.5)
    curling(g, paths, off=.0, emerge=.022, radius=.0032 * rng.uniform(.8, 1.2, m), width=.0078, pitch=.046 * rng.uniform(.85, 1.15, m), turn=np.sign(az), begin=rng.uniform(0, 6.3, m), per=9, root=.1, strip="lock1", shade=1.02, sway=.5, slack=.5); g.E = keep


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


def springs(g, P, N, length=.032, radius=.0038, width=.0072, pitch=.0120, stand=.45, sink=.014, shade=1., sway=.2, per=6):
    """Small tight coils, one at each place: they come up out of what lies there and spring away to one side or another, and
    droop a little. stand: how straight out they go."""
    s = g.size; rng = g.rng
    for p, n in zip(P, N):
        o = unit(n * stand + rng.normal(0, .55, 3) + DOWN * .22); big = rng.uniform(.80, 1.25); L = length * s * rng.uniform(.75, 1.25); t = np.linspace(0, 1, 7)[:, None]; C = p - n * sink * s + (n * (1 - t) * .8 + o * (.35 + .65 * t)) * t * L + DOWN * t ** 2 * L * .18
        curl(g, C, np.broadcast_to(unit(n + .2 * o), C.shape), radius=radius * big, width=width * big, pitch=pitch * big, turn=rng.choice([-1., 1.]), begin=rng.uniform(0, 6.3), shade=shade * rng.uniform(.90, 1.10), sway=sway, per=per, root=.6, slack=.1)


def coils(g):
    """Tight coils grown out round and full, picked even all over: from the very hairline, and every one its own spring."""
    s = g.size; under(g, edge=False, shade=.85); g.edging(deep=.016, shade=.9); g.soften, g.hollow = .52, .40; line = lambda a: g.line(a) / s
    def full(A, R):
        round_ = np.abs(A); rim = np.abs(line(A) - R); sides = step(150, 90, round_)
        return (.027 + .012 * step(.12, .03, R) - .012 * step(.10, .19, R) * sides - .006 * step(62, 40, round_) * step(.05, .085, R)) * (.12 + .88 * step(-.006, .058, rim))
    g.form(lift=full, cling=.9, clear=.010, ears=False, smooth=1.8)
    g.shell(lambda a: line(a) + .001 - .030 * (52 < abs(a) < 110), "curls", off=-.0070, shade=.70, patch=.050, cols=28, rows=10)
    # Closest over the brow, the temples and the top, where they are looked at; further apart behind.
    ahead = lambda a, r: abs(a) < 112 or r < .035 * s; clear_ear = lambda a, r: not (54 < abs(a) < 106 and r > .121 * s)
    pts = [q for q in g.roots(.0160 * s, inset=.003 * s, jitter=.35) if ahead(*q) and clear_ear(*q)] + [q for q in g.roots(.0205 * s, inset=.003 * s, jitter=.35) if not ahead(*q)] + [q for q in ring(g, .0150, lambda a: line(a) - .002, -114., 114.).T if clear_ear(*q)] + [q for q in ring(g, .0170, lambda a: line(a) - .002).T if abs(q[0]) >= 114]
    pts = np.array(pts); P, N = g.frame(pts[:, 0], pts[:, 1]); near = step(.0, .045, np.array([line(a) for a in pts[:, 0]]) - pts[:, 1] / s)
    # Before the ears they are as short as what grows there.
    side = np.array([q for q in g.roots(.0125 * s, inset=.002 * s, jitter=.3) if 52 < abs(q[0]) < 96 and q[1] > .117 * s]).reshape(-1, 2)
    if len(side): springs(g, *g.frame(side[:, 0], side[:, 1]), length=.015, stand=.45, sink=.003, radius=.0030, width=.0068, pitch=.0115, per=5)
    for k in range(len(pts)): springs(g, P[k:k + 1], N[k:k + 1], length=.027 + .007 * near[k], stand=.50 + .10 * near[k], sink=.001 + .0075 * near[k], radius=.0036 + .0006 * near[k], width=.0074 + .0012 * near[k], pitch=.0122 + .0012 * near[k], per=5.5)


def locs(g, length=.36, n_gap=.0360, strip="loc", thick=(.0070, .0088), sides=4, every=.30, beads=.22, ragged=.02, tip=.45, temples=0):
    """Rope locs to the shoulder blades, a few with a bead. temples: how many down the front edge of a head that is bald on top."""
    s = g.size; under(g, shade=.8, stubble=False, edge=g.full); line = lambda a: g.line(a) / s
    g.form(lift=lambda A, R: .010 + .010 * step(.02, .10, R), cling=.24, clear=.021)
    # Between them one sees hair, not the neck: a plain dark fall beneath them all.
    lo = lambda a: max(line(a) * .62, float(g.top_line(a)) + .020); az, r = ring(g, .034, lo); m = np.abs(az) > 82; az, r = az[m], r[m]
    g.layer(g.comb_out(az, r, fall(g, np.sign(az), wander=.05), (length * .80 - r / s * .55) * s, steps=30, keep=.6), .044, LOCKS[:3], off=-.0165, levels=DEEP_FALLS, wide=2, tilt=.03, least=.066 * s, shade=.62, emerge=.03, sway=.8)
    pts = np.array(g.roots(n_gap * s, inset=.006 * s, jitter=.2))
    if not g.full:        # and a row along the edge of a bald crown, lying over the rest
        a, r = ring(g, n_gap * .92, lambda q: float(g.top_line(q)) + .001); near = np.min(np.linalg.norm(g.spot(pts[:, 0], pts[:, 1])[:, None] - g.spot(a, r)[None], axis=2), 1); pts = np.vstack([pts[near > n_gap * .7 * s], np.stack([a, r], -1)[::-1]])
    else:                 # and the parting, brow to crown, each falling to its own side over the rest
        z = np.repeat(np.linspace(-(line(0.) - .010), .052, 7), 2); x = np.tile([1., -1.], 7) * .005 + g.rng.normal(0, .001, 14); pts = np.vstack([pts, np.stack([np.degrees(np.arctan2(x, -z)), np.hypot(x, z) * s], -1)])
    if temples and not g.full: front = front_edge(g, temples); near = np.min(np.linalg.norm(g.spot(pts[:, 0], pts[:, 1])[:, None] - g.spot(*front.T)[None], axis=2), 1); pts = np.vstack([pts[near > n_gap * .62 * s], front])
    n = len(pts); parting = 14 if g.full else 0; first = len(g.parts)
    for j, k in enumerate(np.array_split(np.arange(n), 5)):
        k = k[g.full | (np.abs(pts[k, 0]) > 57) | (k >= n - 2 * temples)]; az, r = pts[k].T; side = np.sign(az) * ((np.abs(az) < 150) | (k >= n - parting)); off = -.012 + .0036 * j
        L = (length + g.rng.normal(0, ragged, len(az)) - np.maximum(r / s - .03, 0) * .7) * s
        for q in g.comb_out(az, r, outward(g, fall(g, side, wander=.18, over=.9), g.full & (np.abs(az) > 105), .075, .150), L, steps=26, keep=.7):
            P = g.at(q[:, 0], q[:, 1]); N = g.frame(q[:, 0], q[:, 1])[1]; d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); inner = np.minimum(q[:, 1], DEEP - .003)
            sk = np.linalg.norm(P - g.h.solid(q[:, 0], inner, sample(g.r, q[:, 0], inner)), axis=1)
            up = step(0, .030 * s, d); P = P + N * ((-sk + (.003 if g.full else .0062) * s) * (1 - up) + off * s * up)[:, None]; rad = g.rng.uniform(*thick) * s
            # At the rim of a bare crown one sees where each begins, so it follows the head closely there.
            bends = None if g.full else np.concatenate([[0, .030, .065, .11, .17], np.linspace(.17, 1, 10)[1:]])
            g.tube(P, ([0, .05, .13, .9, 1.], [rad * (.42 if g.full else .62), rad * .78, rad, rad * .95, rad * tip]), strip, sides=sides, segs=10, normal=N, even=False, fine=bends, every=every * s, begin=g.rng.random() * .4, shade=(.90 + .03 * j) * g.rng.uniform(.92, 1.08), sway=.8)
            if j > 2 and len(g.parts) % 5 == 0: g.mark("end", P[-3], N[-3], P[-1] - P[-4], rad)
            if j > 2 and g.rng.random() < beads:
                g.whole.append((len(g.parts) - 1, len(g.parts) + 1, P, .045, .8, 0.)); m = int(len(P) * g.rng.uniform(.62, .80)); binding(g, P[m], P[m + 1] - P[m - 1], rad * 1.3, .016 * s, "bead", sides=6)
    g.stays_round(first)


def braid(g, pts, radius, N=None, shade=1., sway=0., squash=.85, period=4.5, per=8, sides=5, thick=1.):
    """Hair plaited, and not a picture of it: three strands that go over and under one another along a line. radius: a number
    or (ts, values). period: how long it takes a strand to come back to its side, in radii. per: how many bends it has in that."""
    L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]); total = L[-1]; face = g.facing(pts) if N is None else np.broadcast_to(N, pts.shape); rad = lambda t: radius * np.ones(np.shape(t)) if np.isscalar(radius) else np.interp(t, *radius)
    u = np.linspace(0, 1, 400); turns = np.concatenate([[0], np.cumsum(total / 399 / (period * (rad(u)[1:] + rad(u)[:-1]) / 2))]); n = g.again(max(int(np.ceil(turns[-1] * per)), 6)); t = np.interp(np.linspace(0, turns[-1], n + 1), turns, u); ph = np.interp(t, u, turns)
    at = lambda M: np.stack([np.interp(t * total, L, M[:, k]) for k in range(3)], 1)
    C, F = at(pts), unit(at(face)); D = unit(np.gradient(C, axis=0)); B = unit(np.cross(D, F)); F = unit(np.cross(B, D)); r = rad(t); x, y, pw, ph_ = SHEET["slick"]; first = g.rng.random() / 3
    around = np.pi * 2 * np.arange(sides) / sides + np.pi / 2
    for k in range(3):
        w = 2 * np.pi * (ph + first + k / 3); P = C + B * (np.sin(w) * .50 * r)[:, None] + F * (np.sin(2 * w) * .34 * squash * r)[:, None]; T_ = unit(np.gradient(P, axis=0)); b = unit(np.cross(T_, F)); f = unit(np.cross(b, T_))
        # It lies over as it turns in at either side, as a strand pulled round the next one does.
        lean = .55 * np.sin(w) * 1.; b, f = b * np.cos(lean)[:, None] - f * np.sin(lean)[:, None], f * np.cos(lean)[:, None] + b * np.sin(lean)[:, None]
        V, U, Q, S, T = [], [], [], [], []; way = lambda q: np.abs((q + 1) % 2 - 1); v = .10 + .86 * way(t * total / (.24 * g.size) + k * .37); u0 = (.03, .28, .52)[k]
        for i in range(n + 1):
            for a in range(sides):
                c, d = np.cos(around[a]), np.sin(around[a]); V.append(P[i] + (b[i] * c * .52 * thick + f[i] * d * .36 * squash * thick) * r[i]); Q.append(unit(b[i] * c * .75 + f[i] * d)); S.append((.66 + .34 * step(-.9, .55, np.sin(2 * w[i]))) * (.80 + .20 * max(d, 0)))
                U.append(((x + 1 + (pw - 2) * (u0 + .44 * (.5 + .5 * c))) / SHEET_SIZE, (y + 1 + (ph_ - 2) * v[i]) / SHEET_SIZE))
        for i in range(n):
            for a in range(sides): p, q = i * sides + a, i * sides + (a + 1) % sides; T += [[p, q, q + sides], [p, q + sides, p + sides]]
        g.add(V, T, Q, U, shade=shade * np.array(S), sway=np.repeat(t, sides) ** 1.5 * sway)


def rope(g, pts, radius, strip="plait", begin=.84, tie="cord", tip=.045, shade=1., every=.30, N=None, sway=1., segs=None, squash=.8, sides=6, bead=False, rests=0., rings=(), per=8):
    """A finished plait: fat at the top, tied off, with a brush of loose hair at the end."""
    s = g.size; L = np.linalg.norm(np.diff(pts, axis=0), axis=1).sum(); cut = max(int(len(pts) * (1 - tip * s / L)), 4) if tip else len(pts) - 1; q = pts[:cut + 1]; nn = None if N is None else N[:cut + 1]
    g.mark("end", pts[cut], g.facing(pts)[cut] if N is None else N[cut], pts[cut] - pts[cut - 2], radius * .74)
    with carried(g, pts, sway, rests=rests):
        if strip == "plait": braid(g, q, ([0, .10, .55, 1.], [radius * begin, radius * 1.06, radius, radius * .66]), N=nn, shade=shade, squash=squash + .10, sway=sway, sides=sides - 1, per=per)
        else: g.tube(q, ([0, .10, .55, 1.], [radius * .80, radius, radius * .92, radius * .60]), strip, sides=sides, segs=segs or g.again(max(int(L / s / .030), 5)), normal=nn, even=False, every=every * s, shade=shade, squash=squash, sway=sway)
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
        g.layer(paths, .038, ["slick"], off=.0012, segs=7, wide=3, tilt=.05 * side, bulge=.015, shade=.98, emerge=.012, meet=1.6, sway=0., early=0., hold=.001, cover=(.045, 1.), seam=True); sorted_out(g, was, floor=.0030, roots=(0, .8, 1., 1.))
        n = g.out(to[0], to[1] * s)[0]
        line = g.hang(goal + n * .004 * s, n * .5 + np.array([side * .2, -1, -.1]), length * s, clear=.016, weight=20., pull=lambda p, d: np.array([-side * 10., 0, -30.]) * step(.02 * s, .06 * s, d) * step(-.085 * s, -.02 * s, p[2] - g.h.C[2]))
        rope(g, line, .0125 * s, sway=.16); g.mark("knot", line[1], n, DOWN, .0125 * s)


def plait_crown(g):
    """One plait carried round the head like a crown."""
    s = g.size; under(g); g.form(lift=.0062, cling=.5, clear=.010, ears=False); seat_ = lambda a: .069 + .026 * step(35, 95, np.abs(a)) + .020 * step(105, 165, np.abs(a))
    # Brow and nape drawn up to it, and the hair inside it drawn out to it.
    for k, lo in ((1., False), (.05, True)):
        if lo: az = np.arange(-180, 180, 24.) + 7; r = np.full(len(az), .0025 * s)
        else: az, r = ring(g, .024, lambda a: g.line(a) / s - .002)
        if not lo:
            m = g.line(az) / s > seat_(az) + .012; az, r = az[m], r[m]; go = lambda p, a, rho, d, N: g.at(a, np.maximum(rho - .01 * s, .001)) - p; L = np.abs(r / s - seat_(az)) * s + .004 * s
        else:
            go = lambda p, a, rho, d, N: g.at(a, rho + .01 * s) - p; L = (seat_(az) + .003) * s
        paths = g.comb_out(az, r, go, np.maximum(L, .018 * s), steps=14, keep=0.)
        g.layer(paths, .038 if not lo else .044, ["slick"], off=0. if not lo else .001, segs=4, wide=3, tilt=.05, bulge=.015, shade=.96, emerge=.014, sway=0., early=0., rim=.002 if not lo else None, meet=1.6, hold=.001)
    a = np.linspace(-180, 180, 73); P, N = g.frame(a, seat_(a) * s); lay = P + N * .0050 * s; braid(g, lay, .0175 * s, N=unit(N + np.array([0, .25, 0])), shade=1.04, squash=.85)


def cornrows(g, rows=9, length=.17):
    """Plaited close to the scalp from brow to nape, the ends hanging free with beads."""
    s = g.size; g.cap("crop", lift=.0022 * s, shade=.95, fade=.012 * s, cols=32, rows=7, patch=.075 * s); g.form(lift=.0045, cling=.55, clear=.014, ears=False)
    for i in range(rows):
        u = (i / (rows - 1) - .5) * 2; a0 = u * 50; x0 = np.sin(np.radians(a0)) * g.line(a0) / s; start = (a0, g.line(a0) - .003 * s); wide = u * .072
        def go(p, az, rho, d, N):
            f = np.zeros_like(p); f[:, 2] = 1.; f[:, 1] = -1.1 * step(.0, .07, (p[:, 2] - g.h.C[2]) / s) + .35 * step(-.03, -.07, (p[:, 2] - g.h.C[2]) / s); f[:, 1] += 1.3 * step(.090, .118, rho / s) * (1 - step(98, 112, np.abs(az))) * step(40, 60, np.abs(az)); f[:, 0] = (wide * (1 - .45 * step(.10, .22, rho / s)) - (p[:, 0] - g.h.C[0]) / s) * 9; return f
        q = g.comb_out([start[0]], [start[1]], go, np.array([(.285 + length) * s]), steps=50, keep=.5)[0]
        q = q[:max(int(np.argmax(q[:, 1] > (.302 + g.rng.uniform(-.010, .010)) * s)), 20)] if (q[:, 1] > .312 * s).any() else q          # all to one height, near enough
        P, N = g.frame(q[:, 0], q[:, 1]); t = np.linspace(0, 1, len(P)); P = P + N * (np.interp(t, [0, .05], [-.0060, .0020]) * s)[:, None]; rad = .0088 * s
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
    if strip == "plait": braid(g, pts, ([0, .1, .85, 1], [.24 * size, .36 * size, .33 * size, .17 * size]), N=face, shade=1.02, squash=.9, sides=sides - 1, per=7)
    else: g.tube(pts, ([0, .1, .85, 1], [.22 * size, .33 * size, .31 * size, .16 * size]), strip, sides=sides, segs=segs, normal=face, every=every * s, shade=1.02, squash=.8)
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
    s = g.size; under(g); draping(g, .50, wander=.12, odds=STRAIGHT, fine=.75, rows=((.72, .046, -.0095, 2, .052, DEEP_FALLS), (.34, .030, -.0040, 3, .040, FALLS), (None, .0205, .0, 3, .034, FALLS))); g.E = g.E + .002 * s
    for side in (1., -1.):
        for a, r in ((38, .072), (56, .098)): end, n = side_braid(g, (side * a, r), (side * 178, .098), radius=.0068, segs=11)
    n = g.out(180., .1 * s)[0]; q = g.comb_out([180.], [.098 * s], lambda p, a, rho, d, N: np.stack([-(p[:, 0] - g.h.C[0]) / s * 9, 0 * a - 1, 0 * a], -1), np.array([.26 * s]), steps=26)[0]; line, up = g.frame(q[:, 0], q[:, 1]); line = line + up * .0075 * s
    binding(g, line[1], line[3] - line[0], .0095 * s, .022 * s); g.mark("knot", line[1], n, DOWN, .0095 * s); rope(g, line[1:], .0088 * s)


def forge_plaits(g):
    """Three heavy plaits, one over the crown and one from each side, bound in gold rings."""
    s = g.size; under(g, lift=.0018); line = lambda a: g.line(a) / s
    for sd in (1., -1.):
        was = len(g.parts); goal = drawn(g, (sd * 140, .172), gap=.0192, width=.0320, keep=lambda a, r, sd=sd: a * sd > 4 and abs(a) < 176, rows=((1., 0.), (.58, -.0016)))
        # What grows along the middle goes the same way, out from under the plait that lies there.
        z = np.linspace(-(line(0.) - .002), .200, 16); az = np.degrees(np.arctan2(np.full(16, sd * .0025), -z)); r = np.hypot(.0025, z) * s; P = g.at(az, r); dist = np.linalg.norm(P - goal, axis=1)
        paths = g.comb_out(az, r, lambda p, a, rho, d, N: unit(goal - p) + np.array([sd * .8, 0, 0]) * (1 - step(.02, .08, rho / s))[:, None], np.minimum(dist * 1.35, .30 * s), steps=22, keep=.3); paths = [stop(g, q, goal, .012 * s) for q in paths]
        g.layer(paths, .0320, ["slick"], off=.0010, segs=7, wide=3, tilt=.05 * sd, bulge=.015, shade=.98 + g.rng.normal(0, .03, 16), emerge=.012, meet=1.6, sway=0., early=0., hold=.001, cover=(.045, 1.), seam=True); sorted_out(g, was, floor=.0030, roots=(0, .8, 1., 1.))
        n = g.out(sd * 140, .172 * s)[0]; tail = g.hang(goal - n * .005 * s, n * .4 + DOWN + np.array([sd * .1, 0, .1]), .34 * s, clear=.020, weight=18.); rope(g, tail, .0165 * s, begin=.45, per=6.3, bead=True, rings=((.30, .012, .0170 / .0165), (.62, .012, .0170 / .0165)))
    # The middle one starts at the brow and rides the crown.
    q = g.comb_out([0.], [(line(0.) - .004) * s], lambda p, a, rho, d, N: np.stack([-(p[:, 0] - g.h.C[0]) / s * 9, -1.2 * step(.02, .08, (p[:, 2] - g.h.C[2]) / s), 0 * a + 1.], -1), np.array([.245 * s]), steps=40, keep=.5)[0]
    P, N = g.frame(q[:, 0], q[:, 1]); P = P + N * .0035 * s; n = N[-1]; low = g.hang(P[-1], unit(P[-1] - P[-3]), .30 * s, clear=.024, weight=16.); whole = np.vstack([P, low[1:]]); Nn = np.vstack([N, g.facing(low[1:])])
    rope(g, whole, .0205 * s, begin=.50, per=6.3, N=Nn, segs=20, bead=True, every=.34, rests=.245 * s, rings=((.62, .013, 1.), (.80, .013, 1.)))


def short_curls(g):
    """The Human man's own, from his painting: a close mop, with a lock or two down over the brow."""
    s = g.size; line = lambda a: g.line(a) / s
    mop(g, tall=.62, long_=.80, tight=.80, nape=.196, gap=.0215, low=lambda a: np.interp(abs(a), [0, 18, 34, 50, 62, 76, 90, 112, 130, 180], [line(0) + .040, line(18) + .034, line(34) + .024, line(50) + .014, line(62) + .016, line(76) + .014, line(90) + .008, line(112) + .008, .210, .210]))


def curl(g, C, N, radius=.0065, width=.0115, pitch=.027, turn=1., begin=0., strip=None, shade=1., sway=.25, per=7, root=.25, tip=.85, slack=0.):
    """One curl: a ribbon of hair wound round a line C that it rests on, N the way out from the head. per: how many bends in
    each turn of it. Its inner side lies in its own shadow. slack: how much wider it opens toward the end."""
    s = g.size; L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]); n = g.again(max(int(round(L[-1] / (pitch * s) * per)), 4)); t = np.linspace(0, 1, n + 1)
    at = lambda M: np.stack([np.interp(t * L[-1], L, M[:, k]) for k in range(3)], 1)
    c, out = at(C), unit(at(N)); D = unit(np.gradient(c, axis=0)); X = unit(out - (out * D).sum(1, keepdims=True) * D); Y = np.cross(D, X); an = turn * t * L[-1] / (pitch * s) * 2 * np.pi + begin
    r = radius * s * np.interp(t, [0, .22, .8, 1.], [root, 1., 1. + slack * .7, tip + slack]); R = X * np.cos(an)[:, None] + Y * np.sin(an)[:, None]; P = c + R * r[:, None] + X * (r * .85)[:, None]
    W = unit(np.cross(unit(np.gradient(P, axis=0)), R)); w = width * s * np.interp(t, [0, .14, .62, 1.], [.55, 1., .92, .34])
    x, y, pw, ph_ = SHEET[strip or g.rng.choice(["lock0", "lock1", "lock2"])]; flip = g.rng.choice([-1., 1.]); V, U, Q = [], [], []
    for i in range(n + 1):
        for k in (-1., 1.): V.append(P[i] + W[i] * w[i] / 2 * k); Q.append(unit(R[i] * .8 + X[i] * .45 + W[i] * k * .35)); U.append(((x + 1 + (pw - 2) * (.5 + .46 * k * flip)) / SHEET_SIZE, (y + 1 + (ph_ - 2) * (.05 + .93 * t[i])) / SHEET_SIZE))
    T = [q for i in range(n) for a in (2 * i,) for q in ([a, a + 1, a + 3], [a, a + 3, a + 2])]
    g.add(V, T, Q, U, shade=shade * np.repeat(.80 + .26 * np.clip(.5 + .5 * np.cos(an) + .15 * X[:, 1], 0, 1), 2), sway=sway * np.repeat(t, 2) ** 1.3)


def curling(g, paths, off=0., emerge=.016, **how):
    """A curl along each combed path: out of the skin, and then off outside the form. Anything in how may be a list, one for each."""
    s = g.size
    for k, q in enumerate(paths):
        one = {a: (v[k] if isinstance(v, (list, np.ndarray)) else v) for a, v in how.items()}; C, N = g.frame(q[:, 0], q[:, 1]); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]); inner = np.minimum(q[:, 1], DEEP - .003)
        deep = np.linalg.norm(C - g.h.solid(q[:, 0], inner, sample(g.r, q[:, 0], inner)), axis=1); o = (off[k] if np.ndim(off) else off) * s; curl(g, C + N * (-deep + .002 * s + (o + deep - .002 * s) * step(0, emerge * s, d))[:, None], N, **one)


def tumbling(g, loose=.55, part=None, drop=1.):
    """The way curls fall: out from the crown, over, and down, each leaning to one side or the other. loose: how far."""
    s = g.size
    def comb(n, turn=None):
        lean = g.rng.normal(0, loose, n) if turn is None else turn
        def go(p, az, rho, d, N):
            r = rho / s; a = np.radians(az); out = np.stack([np.sin(a), 0 * a, -np.cos(a)], -1); side = np.stack([np.cos(a), 0 * a, np.sin(a)], -1); round_ = np.abs(az)
            f = out * (.45 + .75 * (1 - step(.04, .09, r)))[:, None] + DOWN * (drop * step(.03, .10, r))[:, None] + side * lean[:, None]
            f[:, 2] += (.9 * step(34, 60, round_) + .5) * step(.055, .085, r) * (1 - step(86, 112, round_)) * step(.15, .11, r)          # off the face, and past the ear
            return f
        return go
    return comb


def mop(g, tall=1., long_=1., tight=1., nape=None, gap=.0225, lift=None, keep=None, low=None, fine=1., shade=1., within=None):
    """A mop of loose curls, every one going its own way. nape: how low it is let grow there. lift: how full, in place of its own.
    keep(az, rho): where it grows. low(az): how far down a curl may hang. within(az): how far down its dark body goes."""
    s = g.size; g.soften, g.hollow = .46, .50; under(g, edge=False, shade=.9); g.edging(deep=.018, shade=.95); line = lambda a: g.line(a) / s
    g.form(lift=lift or (lambda A, R: (.017 + .012 * step(.13, .04, R) - .008 * step(58, 38, np.abs(A)) * step(.05, .085, R)) * tall), cling=.50, clear=-1 if nape else .012, ears=True, smooth=2.)
    g.shell(within or (lambda a: line(a) + .002 - .030 * (54 < abs(a) < 108)), "curls", off=-.0085 * tall, shade=.62, patch=.115, skip=None, cols=26, rows=9)
    edge_ = np.array([(sd * a, g.line(sd * a) - .006 * s) for a in np.arange(40., 112, 9.) for sd in (1, -1)]); pts = np.vstack([np.array(g.roots(gap * s, inset=.001 * s, jitter=.4)), edge_]); az, r = pts.T; round_ = np.abs(az)
    m = (r < np.array([g.line(q) for q in az]) - .004 * s)
    if nape: m &= r < nape * s
    if keep is not None: m &= np.array([keep(a, q / s) for a, q in pts], bool)
    az, r = az[m], r[m]; order = np.argsort(-r); az, r = az[order], r[order]; n = len(az); comb = tumbling(g); rng = g.rng
    low = low or (lambda a: np.interp(abs(a), [0, 30, 50, 62, 76, 90, 112, 130, 180], [line(0) + .020, line(30) + .018, line(50) + .020, line(62) + .030, line(76) + .020, line(90) + .012, .172, .196, .206]) if not nape else np.interp(abs(a), [0, 30, 50, 62, 76, 90, 112, 130, 180], [line(0) + .024, line(30) + .018, line(50) + .014, line(62) + .014, line(76) + .010, line(90) + .006, line(112) + .006, nape + .012, nape + .012]))
    for b, k in enumerate(np.array_split(np.arange(n), 4)):
        L = .078 * long_ * s * rng.uniform(.78, 1.25, len(k)) * (1 - .35 * step(.12, .18, r[k] / s) * bool(nape)); paths = []
        for q in g.comb_out(az[k], r[k], comb(len(k)), L, steps=16, keep=.45):
            past = q[:, 1] > np.array([low(((a + 180) % 360) - 180) for a in q[:, 0]]) * s; i = int(np.argmax(past)) if past.any() else len(q) - 1; paths.append(q[:max(i, 5) + 1])
        big = rng.uniform(.78, 1.25, len(k)) * tight
        curling(g, paths, off=(-.0060 + .0022 * b + rng.uniform(-.0025, .0030, len(k))) * tall, radius=.0064 * big, width=.0122 * big, pitch=.0270 * big, turn=rng.choice([-1., 1.], len(k)), begin=rng.uniform(0, 6.3, len(k)), shade=shade * (.94 + .04 * b) * rng.uniform(.90, 1.10, len(k)), sway=.25, slack=.15)
    # Over the crown they cross: without these it would part there and dip.
    n = 9; a = np.arange(n) * 360 / n - 180 + rng.normal(0, 10, n); r0 = rng.uniform(.026, .044, n) * s; far = g.at(0., .0005) - np.array([0, 0, .012]) * s
    if g.full: curling(g, g.comb_out(a, r0, lambda p, q, rho, d, N: unit(far - p) * (1 - step(.02, .06, d / s))[:, None] + unit(p - far) * step(.03, .06, d / s)[:, None] * .6 + np.stack([np.cos(np.radians(a)), 0 * a, np.sin(np.radians(a))], -1) * .5, rng.uniform(.045, .065, n) * s, steps=14, keep=.55), off=rng.uniform(.0, .0035, n) * tall, emerge=.010, radius=.0062 * tight, width=.0120 * tight, pitch=.0260 * tight, turn=rng.choice([-1., 1.], n), begin=rng.uniform(0, 6.3, n), shade=shade * 1.05, sway=.15, slack=.15)
    # A few that got away: thinner, and proud of the rest.
    n = int(16 * fine); k = rng.choice(len(az), n, replace=len(az) < n); paths = []
    for q in g.comb_out(az[k], r[k], comb(n, rng.normal(0, .9, n)), .070 * long_ * s * rng.uniform(.7, 1.2, n), steps=16, keep=.5):
        past = q[:, 1] > np.array([low(((a + 180) % 360) - 180) for a in q[:, 0]]) * s; i = int(np.argmax(past)) if past.any() else len(q) - 1; paths.append(q[:max(i, 5) + 1])
    curling(g, paths, off=rng.uniform(.002, .006, n) * tall, radius=.0056 * tight, width=.0070 * tight, pitch=.024 * tight, turn=rng.choice([-1., 1.], n), begin=rng.uniform(0, 6.3, n), strip="wisp0", shade=1.08, sway=.35)


def band_of(g, P, N, half, tile, every, mask, shade=1., rows=5, puff=.30, folds=.0, start=0., closed=True):
    """A band of cloth along a line of points, its flat side to N: rounded across, and gathered into folds that run along it."""
    around = np.linalg.norm(np.diff(P, axis=0), axis=1).sum(); every = around / max(round(around / every), 1) if closed else every          # it meets itself behind without a seam
    up = np.gradient(P, axis=0)
    if closed: up[0] = up[-1] = P[1] - P[-2]
    up = unit(up); across = unit(np.cross(N, up)); half = np.broadcast_to(np.asarray(half, float), (len(P),)); x, y, w, h_ = SHEET[tile]; V, U, Q, S, T = [], [], [], [], []; run = start; ways = np.linspace(-1, 1, rows); fold = np.array([0, *[1. if k % 2 else -1. for k in range(rows - 2)], 0]) * folds
    for i in range(len(P) - 1):
        long_ = np.linalg.norm(P[i + 1] - P[i]) / every; u0 = run % 1; u1 = u0 + long_; run += long_
        if u1 > 1: u0, u1, run = 0., long_, long_
        n = len(V)
        for j, u in ((i, u0), (i + 1, u1)):
            for c, q in enumerate(ways):
                V.append(P[j] + across[j] * half[j] * q + N[j] * half[j] * (puff * (1 - q * q) + fold[c])); Q.append(unit(N[j] + across[j] * q * .75)); S.append(shade * (1 + 2.2 * fold[c])); U.append(((x + 1 + (w - 2) * (q * .5 + .5)) / SHEET_SIZE, (y + 1 + (h_ - 2) * u) / SHEET_SIZE))
        for q in range(rows - 1): T += [[n + q, n + q + rows, n + q + rows + 1], [n + q, n + q + rows + 1, n + q + 1]]
    g.add(V, T, Q, U, shade=np.array(S), sway=np.zeros(len(V)), mask=mask)


CLOTH = .75          # of a colour the game gives it: hair.gdshader


def kerchief(g):
    """A printed kerchief folded into a band and tied at the nape. It lies over the hair a little behind the brow and
    goes down behind the ears; before it a few curls have got away, and behind it all the rest spring up and out."""
    s = g.size; line = lambda a: g.line(a) / s; round_ = lambda a: np.abs(np.mod(np.asarray(a, float) + 180, 360) - 180)
    # Where its middle runs, and how wide it is there.
    seat = lambda a: np.interp(round_(a), [0, 25, 50, 72, 92, 112, 135, 180], [line(0) - .0255, line(25) - .0265, .072, .088, .104, .124, .152, .176]); half = lambda a: np.interp(round_(a), [0, 40, 80, 120, 180], [.0245, .0240, .0200, .0135, .0105])
    def full(A, R):
        d = R - seat(A); behind = step(half(A) * .7, half(A) * .7 + .030, -d); low_ = step(half(A) * .6, half(A) * .6 + .020, d) * step(100, 130, round_(A))
        return .0075 + (.026 + .008 * step(.10, .03, R)) * behind + .016 * low_
    mop(g, lift=full, keep=lambda a, r: r < seat(a) - half(a) * .95 or (abs(a) > 116 and r > seat(a) + half(a) * .4), long_=1.16, gap=.0222, tight=1.05,
        low=lambda a: np.interp(abs(a), [0, 30, 50, 62, 76, 90, 104, 118, 135, 180], [line(0) - .030, line(30) - .030, .070, .088, .104, .128, .168, .196, .212, .216]))
    # The cloth: over the hair beneath it, which it presses flat.
    a = np.linspace(-180, 180, 49); P, N = g.frame(a, seat(a) * s); skin = g.spot(a, seat(a) * s); o = np.linalg.norm(P - skin, axis=1); P = skin + N * np.minimum(o, .0085 * s)[:, None]; P = ndimage.gaussian_filter1d(P[:-1], 1., axis=0, mode="wrap"); P = np.vstack([P, P[:1]]); N = np.vstack([N[:-1], N[:1]])
    band_of(g, P, N, half(a) * s, "cloth", .24 * s, CLOTH, shade=1.06, puff=.24, folds=.045, start=.3)
    # Smooth hair drawn back under it from the brow.
    az = np.linspace(-80, 80, 21); r = np.array([line(q) - .002 - .016 * step(56, 74, abs(q)) for q in az]); keep = g.E.copy(); g.form(lift=.0068, cling=.5, clear=.010, ears=False)
    g.layer(g.comb_out(az, r * s, lambda p, a, rho, d, N: np.stack([.3 * np.sin(np.radians(a)), .8 + 0 * a, .8 + 0 * a], -1), .034 * s, steps=10, keep=.4), .030, ["slick"], off=0., segs=4, wide=3, tilt=.03, bulge=.012, emerge=.012, sway=0., early=0., rim=.002, meet=1.7, hold=.001, shade=1.02, cover=(.0, .4))
    # Before it, curls: a soft bunch at each temple, which grew there, and two or three that got away over the brow.
    rng = g.rng; temple = [(sd * a, k) for sd in (-1, 1) for a, k in ((48, .30), (52, .85), (57, .45), (61, .95), (65, .20), (68, .70), (72, .98), (77, .50), (82, .85))]; az = np.array([a for a, _ in temple]) + rng.normal(0, 1.2, len(temple)); inner = seat(az) + half(az) * .8; r = np.array([i + (line(a) - .006 - i) * k for a, i, (_, k) in zip(az, inner, temple)]); n = len(az)
    az = np.concatenate([az, [-34., -13, 6, 27]]); r = np.concatenate([r, [line(q) - .008 for q in (-34, -13, 6, 27)]]); L = np.concatenate([rng.uniform(.040, .078, n), [.046, .034, .042, .050]]); m = len(az); brow = np.arange(m) >= n
    def go(p, a, rho, d, N): side = np.sign(a + 2); return np.stack([np.where(brow, .55, .10) * side, 0 * a - 1, np.where(brow, -.30, .35 * np.sin(np.arange(m) * 2.4) + .10)], -1)
    g.form(lift=.0085, cling=.10, clear=.012, ears=False); big = rng.uniform(.80, 1.15, m) * np.where(brow, .78, 1.)
    curling(g, g.comb_out(az, r * s, go, L * s, steps=16, keep=.5), off=rng.uniform(-.002, .003, m), emerge=.010, radius=.0060 * big, width=.0112 * big, pitch=.0255 * big, turn=rng.choice([-1., 1.], m), begin=rng.uniform(0, 6.3, m), shade=1.02, sway=.3, slack=.30)
    g.E = keep
    # Tied at the nape, under the curls: a knot and two ends.
    c, n = P[0] + N[0] * .008 * s, N[0]; t = unit(np.cross(n, [0, 1., 0])); g.tube(np.stack([c - t * .013 * s, c, c + t * .013 * s]), ([0, .5, 1], [.0085 * s, .0125 * s, .0085 * s]), "cloth", sides=8, segs=4, normal=n, mask=CLOTH, every=.10 * s, shade=1.05, squash=.8)
    for sd in (1., -1.):
        q = g.hang(c + t * sd * .006 * s, n * .5 + DOWN + t * sd * .55, (.088 if sd > 0 else .072) * s, clear=.020, weight=24., steps=14); wide = np.interp(np.linspace(0, 1, len(q)), [0, .3, .9, 1.], [.006, .0135, .0175, .0165]) * s
        was = len(g.parts); band_of(g, q, g.facing(q), wide, "cloth", .24 * s, CLOTH, shade=1.0, rows=4, puff=.25, closed=False, start=.1 if sd > 0 else .5); k = np.linspace(0, 1, len(q)); part = g.parts[was]; g.parts[was] = part[:7] + (np.linspace(0, .6, len(part[0])),)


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
