"""Eyes and hair for the fine-detail character trial (tools/fine.py). NumPy only.

The hair is three things. The scalp itself is painted as hair, with a
feathered hairline (tools/finepaint.py). Over it lies a swept-back shell
whose leading edge is cut by alpha into separate strands, so there is no
polygon edge against the brow. Loose strands at the temples and nape are
alpha-cut cards, and the plait down the back is a modelled tube.
"""

import numpy as np

import finepaint as fp
import pieces
from finegeo import Part, rect_uv, smooth, unit_rows, B
from bodies import BONES

# Lowest hair at each angle round the head (0 forward, pi behind), as an
# elevation from the head's centre: a brow of ordinary height, a little
# back at the temples, clear of the ears, down to the nape.
HAIRLINE = [(0, .47), (.25, .455), (.55, .45), (.85, .39), (1.1, .3), (1.35, .25), (1.7, .24),
            (1.95, .14), (2.2, -.28), (2.6, -.62), (np.pi, -.72)]
AROUND = 2.8          # how far round from the front the shell's roots run
SIDE_BRAID = 1.2      # angle of the small plait on each side
GATHER = -.42         # elevation of the point at the back where it is all tied


def eyes(body, marks, rects):
    src = pieces.eyes(body, marks)
    p, faces, uv, _, w, _ = src.arrays()
    x0, y0, size, _ = rects["skin"]
    part = Part("Eyes")
    part.add(p, faces, np.column_stack([(x0 + uv[:, 0] * size) / fp.ATLAS,
                                        1 - (y0 + (1 - uv[:, 1]) * size) / fp.ATLAS]), w)
    return part


def head_weights(q, marks):
    """Hair rides the head, handing over to the chest below the nape."""
    chest = smooth(marks["eye_z"] - .13 - q[:, 2], 0, .12)
    w = np.zeros((len(q), len(BONES)))
    w[:, B["Head"]] = 1 - chest
    w[:, B["Chest"]] = chest
    return w


def hair(body, cloud, marks, rects, atlas, back):
    style = {"pole": (0, 0, 1), "line": HAIRLINE}
    head = pieces.Scalp(body, marks, style)
    c = marks["centre"]
    parts = [shell(head, marks, style, rects, atlas)]
    gather = np.array([0, -np.cos(GATHER), np.sin(GATHER)])
    knot = c + gather * (head.radius(gather[None])[0] + .012)
    parts.append(plait(knot, marks, rects, atlas, back))
    parts.append(wisps(head, marks, rects, atlas))
    return parts


def shell(head, marks, style, rects, atlas, cols=76, rows=13):
    c = marks["centre"]
    az = np.linspace(-AROUND, AROUND, cols + 1)
    # Rooted a little behind the painted hairline, flat to the scalp, so the
    # line the eye reads is the painted, feathered one.
    el = pieces.hairline(style, az) + .05
    roots = np.column_stack([np.sin(az) * np.cos(el), np.cos(az) * np.cos(el), np.sin(el)])
    goal = np.array([0, -np.cos(GATHER), np.sin(GATHER)])
    u = np.linspace(0, .94, rows + 1) ** .9
    dirs = pieces.slerp(roots[:, None], goal[None, None], u[None, :, None])
    # Paths over the top bow upward so the mass is full, not drawn tight.
    dirs = unit_rows(dirs + np.array([0, 0, .1]) * (np.sin(np.pi * u)[None, :, None] * np.cos(az / 2)[:, None, None] ** 2))
    r = head.radius(dirs.reshape(-1, 3)).reshape(cols + 1, rows + 1)
    top = np.cos(az / 2) ** 2
    # Depth of hair over the skull: lifted above the brow, closer at the sides.
    # Drawn back, as on the sheet: it stands a little off the brow and lies
    # close above the ears and at the back, where a fuller shell reads as a cap.
    full = (.005 + .012 * top)[:, None] * smooth(u, 0, .38)[None] * (1 - .6 * smooth(u, .6, 1.0))[None]
    lift = (.008 * np.exp(-(az / .7) ** 2))[:, None] * np.exp(-((u - .25) / .16) ** 2)[None]
    rng = np.random.default_rng(5)
    lock = np.interp(np.linspace(0, 1, cols + 1), np.linspace(0, 1, 27), rng.uniform(.7, 1.2, 27))
    braid = np.exp(-((np.abs(az) - SIDE_BRAID) / .07) ** 2)
    t = .0012 + (full + lift) * lock[:, None] + .0035 * braid[:, None] * smooth(u, .05, .25)[None]
    pts = c + dirs * (r + t)[..., None]
    # The ears stand through the hair: keep the shell clear above them.
    s, v = np.meshgrid(np.linspace(0, 1, cols + 1), np.linspace(0, 1, rows + 1), indexing="ij")
    part = Part("Hair")
    grid = np.swapaxes(pts, 0, 1)
    uv = rect_uv(rects["hair"], np.swapaxes(s, 0, 1), np.swapaxes(v, 0, 1))
    part.grid(grid, uv, head_weights(grid.reshape(-1, 3), marks), inside=c)

    width, length = .5, .22
    k = atlas.canvas("hair", width, length, fp.HAIR, .5)
    x, y = k.x, k.y
    coarse = fp.value_noise(x * 170, y * 9, 1)
    mid = fp.value_noise(x * 560, y * 16, 2)
    fine = fp.value_noise(x * 1700, y * 30, 3)
    # Locks a finger wide, each a rounded ridge with a dark parting beside it.
    wander = fp.fbm(x, y, 7, 20, 2) - .5
    lock = np.abs(np.sin(np.pi * (x * 46 + 2.4 * wander + .35 * np.sin(y * 31)))) ** .55
    each = fp.value_noise(x * 46 + 2.4 * wander, y * 1.5, 22)
    k.shade(.7 + .3 * coarse)
    k.shade(.9 + .18 * mid)
    k.shade(.95 + .1 * fine)
    k.shade(.56 + .44 * lock)
    k.shade(.9 + .2 * each)
    k.shade(.88 + .12 * smooth(k.t, 0, .14))
    k.shade(1 + .08 * np.exp(-((k.t - .4) / .14) ** 2))
    k.tint(fp.HAIR_ROOT * .85, .35 * smooth(k.t, .8, 1.0))
    k.height += lock * .0024 + coarse * .001 + mid * .0005 + fine * .0002
    # The two small plaits that run back from the temples to the tie.
    for sign in (-1, 1):
        d = (k.s - (sign * SIDE_BRAID + AROUND) / (2 * AROUND)) * width * (.5 + .5 * (1 - k.t))
        plait_paint(k, d, y, .0062, .0105, smooth(k.t, .04, .12))
    # The leading edge: strands of uneven length, cut by alpha.
    reach = .002 + .015 * fp.value_noise(x * 700, y * 0, 11) + .005 * fp.value_noise(x * 2200, y * 0, 12)
    k.alpha[:] = smooth(y, reach * .5, reach)
    k.lit[:] = .9 * (1 - smooth(y, .012, .05))        # no baked shadow on the feathered edge
    atlas.put(k)
    return part


def plait_paint(k, d, along, half, pitch, strength=1.0):
    """A three-strand plait painted along a line: d metres across it."""
    inside = (1 - smooth(np.abs(d), half * .85, half * 1.1)) * strength
    side = np.sign(d)
    phase = along / pitch + .5 * (side > 0) + np.abs(d) / half * .55
    lobe = np.abs(np.sin(np.pi * phase)) ** .55
    round_ = np.sqrt(np.clip(1 - (np.abs(np.abs(d) - half * .45) / (half * .6)) ** 2, 0, 1))
    h = lobe * round_
    strand = fp.value_noise((d * side + along * .8) * 1500, (along - d * side * .8) * 60, 21)
    k.height += inside * (h * .0028 - .001)
    tone = fp.HAIR[None, None] * ((.6 + .42 * h) * (.9 + .16 * strand))[..., None]
    k.rgb = k.rgb * (1 - inside[..., None]) + tone * inside[..., None]
    groove = inside * (1 - smooth(lobe, 0, .35))
    k.shade(1 - .45 * groove)
    k.shade(1 - .3 * inside * np.exp(-(d / (half * .16)) ** 2))


def plait(knot, marks, rects, atlas, back, around=12, down=30):
    """The long plait: from the tie at the back of the head to the middle of
    the back, bound with crossed leather and ending in a loose tuft."""
    f = np.linspace(0, 1, down + 1)
    # It leaves the head backward, then lies on the cloth of the back.
    path = np.column_stack([np.zeros(down + 1), np.zeros(down + 1), knot[2] + (1.165 - knot[2]) * f])
    rest = back(path[:, 2]) - .016
    free = knot[1] - .03 * np.sin(np.pi * np.clip(f * 2.2, 0, .5))
    path[:, 1] = np.minimum(rest, free) * smooth(f, 0, .3) + free * (1 - smooth(f, 0, .3))
    path[:, 1] = np.minimum(path[:, 1], rest * smooth(f, .25, .45) + path[:, 1] * (1 - smooth(f, .25, .45)))
    length = float(np.linalg.norm(np.diff(path, axis=0), axis=1).sum())
    n_lobes = 13
    wide = .0165 * (1 - .12 * f) * (1 - .9 * smooth(f, .84, 1.0) ** 1.5) * (.55 + .45 * smooth(f, 0, .06))
    wide = wide * (1 + .22 * smooth(f, .8, .87) * (1 - smooth(f, .87, 1.0)))
    deep = wide * .72
    a = np.linspace(0, 2 * np.pi, around + 1)
    # Each crossing of the strands swells one side, then the other.
    swing = .2 * np.cos(2 * np.pi * n_lobes * f * .86)[:, None] * (f < .86)[:, None]
    pts = path[:, None] + np.stack([wide[:, None] * (np.sin(a)[None] + swing * np.abs(np.sin(a))[None]),
                                    deep[:, None] * np.cos(a)[None] * np.ones_like(swing),
                                    np.zeros((down + 1, around + 1))], -1)
    s, v = np.meshgrid(np.linspace(0, 1, around + 1), f)
    part = Part("Plait")
    part.grid(pts, rect_uv(rects["braid"], s, v), head_weights(pts.reshape(-1, 3), marks))

    k = atlas.canvas("braid", .09, length, fp.HAIR, .5)
    strand = fp.value_noise(k.x * 1400, k.y * 40, 4)
    k.shade(.8 + .3 * strand)
    k.height += strand * .0003
    # s = .5 faces backward: the plait is painted there and round the sides.
    d = (k.s - .5) * .09
    body_ = (k.t < .86)
    plait_paint(k, d, k.y, .03, length * .86 / n_lobes * 2, body_ * 1.0)
    # The tuft below the last binding: loose strands thinning to points.
    tuft = smooth(k.t, .87, .9)
    loose = fp.value_noise(k.x * 700, k.y * 6, 8)
    k.shade(1 - .25 * tuft * (1 - loose))
    k.alpha[:] = np.where(k.t > .9 + .095 * fp.value_noise(k.x * 900, k.y * 0, 9), 0, 1) * 1.0
    # Leather thonging, crossed down its length, and a binding at each end.
    leather = fp.rgb("8a5a2c")
    wrap = np.zeros_like(k.x)
    turns = 6
    for sign in (-1, 1):
        ph = (k.s * 2 + sign * k.t * .86 ** -1 * turns) % 1
        wrap = np.maximum(wrap, (1 - smooth(np.abs(ph - .5), .035, .06)) * (k.t > .05) * (k.t < .86))
    for at in (.035, .86):
        wrap = np.maximum(wrap, 1 - smooth(np.abs(k.t - at), .012, .017))
    grain = fp.fbm(k.x, k.y, 400, 6, 3)
    k.tint(leather * (.8 + .4 * grain[..., None]), wrap)
    k.height += wrap * .0012
    k.rough = np.where(wrap > .5, .5, k.rough)
    atlas.put(k)
    return part


def wisps(head, marks, rects, atlas):
    """Loose locks in front of each ear and at the nape: narrow cards that
    hang clear of the cheek with a slight wave, each painted as one lock that
    parts into strands toward its end."""
    c = marks["centre"]
    part = Part("Wisps")
    lanes = 3
    # Angle and elevation of the root, length, width, lane of the atlas, wave.
    spots = [(.93, .3, .15, .012, 0, 1.0), (1.08, .22, .115, .009, 1, -1.0), (.8, .4, .08, .008, 2, .6),
             (.76, .42, .17, .013, 1, -1.5), (1.2, .24, .2, .012, 0, 1.4), (.5, .46, .06, .009, 2, 1.0),
             (2.2, -.33, .07, .011, 2, 1.0), (2.5, -.56, .06, .01, 1, -1.0)]
    for sign in (-1, 1):
        for az, el, length, width, lane, wave in spots:
            n = 8
            d0 = np.array([np.sin(az * sign) * np.cos(el), np.cos(az * sign) * np.cos(el), np.sin(el)])
            start = c + d0 * (head.radius(d0[None])[0] + .003)
            f = np.linspace(0, 1, n + 1)
            out = d0 * [1, 1, 0]
            out /= np.linalg.norm(out)
            fore = np.array([0, 1.0 if az < 1.5 else -1.0, 0])
            line = start[None] + np.array([0, 0, -1.0]) * (length * f)[:, None] \
                + out * (.003 + .011 * f ** 1.4 + .004 * np.sin(np.pi * f))[:, None] \
                + fore * (.004 * f + wave * .006 * np.sin(2 * np.pi * f * .9))[:, None] \
                + out * (np.abs(wave) * .008 * f * np.sin(2 * np.pi * f * 1.3 + lane))[:, None]
            across = np.cross(out, [0, 0, 1.0])
            half = width / 2 * (1 - .25 * f)
            pts = np.stack([line - across * half[:, None], line + across * half[:, None]], 1)
            s = np.stack([np.full(n + 1, lane / lanes + .01), np.full(n + 1, (lane + 1) / lanes - .01)], 1)
            if sign < 0:
                s = s[:, ::-1]
            t = np.stack([f, f], 1)
            part.grid(pts, rect_uv(rects["wisp"], s, t), head_weights(pts.reshape(-1, 3), marks))
    k = atlas.canvas("wisp", .05, .13, fp.HAIR, .5)
    lane = np.floor(k.s * lanes)
    u = k.s * lanes - lane
    # One lock: full at the root, narrowing, and parting into four strands.
    half = .44 * (1 - .82 * k.t ** 1.15)
    centre = .5 + .05 * np.sin(k.t * 4 + lane * 2.1)
    inside = 1 - smooth(np.abs(u - centre), half * .75, half)
    split = smooth(k.t, .3, .95)
    ridge = np.abs(np.sin(np.pi * ((u - centre) / np.maximum(half, .05) * .9 + .33 * lane + .2 * np.sin(k.t * 5 + lane))))
    gap = (1 - smooth(ridge, 0, .45 * split ** 2 + .001)) * (split > 0)
    k.alpha[:] = inside * (1 - gap) * (k.t < .985)
    strand = fp.value_noise(u * 34 + lane * 5, k.t * 2.5, 33)
    k.shade(.8 + .26 * strand)
    k.shade(.7 + .3 * ridge ** .5)
    k.shade(.84 + .16 * smooth(k.t, 0, .3))
    k.height += ridge * .0012 + strand * .0004
    k.lit[:] = .5
    atlas.put(k)
    return part
