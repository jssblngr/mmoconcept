"""The leather armour: jerkin, leggings, gloves and boots (docs/art/concepts/equipment/leather.jpg)."""
import cv2
import numpy as np
from scipy import ndimage

import wear as W
from under_fit import smooth
from wear_hand import Hands
from wear_leg import boot, pair, trousers
from wear_paint import sheet as painting, swollen

BELT, CUFF = 1.046, .908         # Where the jerkin goes into its belt, and how high the linen ends on the drawn arm.
BRASS = (.60, .47, .25)


# ---------------------------------------------------------------- small shapes

def edged(g, p, t, c, uv, deep=.005, gap=.004, **look):
    """A piece of thick leather: its edges are turned in all round. gap: by corner or one."""
    p, t, c, more = W.turned_in(p, t, c, deep)
    gap = np.broadcast_to(gap, len(p) - len(more))
    more_ = {k: np.r_[v, v[more]] if np.ndim(v) else v for k, v in look.items() if k in ("arm", "hang", "stiff")}
    return g.add(p, t, c, uv, gap=np.r_[gap, np.maximum(gap[more] - deep, .001)], **{**look, **more_})


def alike(g, last, first):
    """One of the pieces takes the picture of another that is made just like it. Both as (triangles, corners) before each was added."""
    many = len(g.tris) - last[0]
    g.corner[last[0]:] -= last[1] - first[1]
    assert many and g.corner[last[0]:].max() < last[1]


def so_far(g):
    return len(g.tris), len(g.uvs)


def frame(at, right, up, wide, high, bar=.0045, thick=.004, corner=.4):
    """A buckle: a rounded square of round wire with a tongue across it."""
    at, right, up = (np.asarray(v, float) for v in (at, right, up))
    out = np.cross(up, right)
    a = np.arange(16) * 2 * np.pi / 16
    r = 1 / (abs(np.cos(a)) ** (2 / corner) + abs(np.sin(a)) ** (2 / corner)) ** (corner / 2)
    ring = np.stack([np.cos(a) * r, np.sin(a) * r], 1)
    rows = []
    for s, o in ((1, 0), (0, 1), (-1, 0), (0, -1)):
        rows.append(at + np.outer(ring[:, 0] * (wide / 2 + s * bar / 2), right) + np.outer(ring[:, 1] * (high / 2 + s * bar / 2), up) + out * o * thick / 2)
    p, t, c, uv = W.sewn(np.array(rows + rows[:1]))
    t, c = W.facing(p, t, c, p.mean(0))
    core = np.tile(at + np.outer(ring[:, 0] * wide / 2, right) + np.outer(ring[:, 1] * high / 2, up), (5, 1))
    return (p, *W.facing(p, t, c, core[t].mean(1)), uv)


def cast(cloud, origin, way, wide=.014):
    """How far a cloud of places reaches from each origin along each way."""
    out = np.zeros(len(origin))
    for i, (o, d) in enumerate(zip(origin, way)):
        q = cloud - o
        s = q @ d
        far = np.linalg.norm(q - s[:, None] * d, axis=1)
        near = s[(far < wide) & (s > 0)]
        out[i] = near.max() if len(near) else np.nan
    return out


def plate(cloud, origin, way, off):
    """A grid of places off a cloud along given ways (rows, along, 3), evened out. Rows for sewn()."""
    shape = origin.shape[:2]
    r = cast(cloud, origin.reshape(-1, 3), way.reshape(-1, 3)).reshape(shape)
    bad = ~np.isfinite(r)
    if bad.any():
        near = ndimage.distance_transform_edt(bad, return_distances=False, return_indices=True)
        r = r[near[0], near[1]]
    r = ndimage.gaussian_filter(r, (.6, 1.0), mode="nearest") + off
    return origin + way * r[..., None]


# ---------------------------------------------------------------- the jerkin

FULL = 2 * np.pi


def neck_line(p):
    """Where the neck leaves the leather, inside the foot of the collar."""
    return 1.466 + .036 * smooth(-.06, .05, p[:, 2])


def panels(p, t, arm):
    """The trunk in two halves, front and back, each laid flat with its sides and its shoulders unrolled: the body's own layout is
    squeezed at the breastbone. Cut clean where they meet."""
    seam = lambda q: q[:, 2] - .026
    f = seam(p)
    one = lambda s: W.clipped(p, t, t, p[:, :2], s * f, (arm,))
    parts = [one(-1), one(1)]
    q = np.concatenate([a[0] for a in parts])
    tris = np.r_[parts[0][1], parts[1][1] + len(parts[0][0])]
    arm = np.concatenate([a[5][0] for a in parts])
    same = W.together(q, 7)
    n = W.normals(q, tris)
    whole = np.zeros((same.max() + 1, 3))
    np.add.at(whole, same, n)
    n = W.unit(whole)[same]
    half = np.repeat([-1, 1], [len(a[0]) for a in parts])
    deep = np.maximum(.10 + half * -(q[:, 2] - .026) - .02 * (half > 0), 0)                # From the breast (the back) on toward the seam.
    uv = np.stack([q[:, 0] + np.sign(q[:, 0]) * deep * n[:, 0] ** 2 * .9 + 9 * (half > 0), q[:, 1] + deep * np.maximum(n[:, 1], 0) ** 2 * .9], 1)
    # Corners in one place are one corner of the shape, but the two halves have a picture each.
    _, first, shape = np.unique(same, return_index=True, return_inverse=True)
    return q[first], shape.reshape(-1)[tris], tris, uv, arm[first]


class Round:
    """Places round the trunk by the way they lie from its middle: turn 0 in front and on over his right."""

    def __init__(self, cloud, mid):
        self.cloud, self.mid = cloud, mid

    def ring(self, turn, y, out):
        """One ring at the heights y (one for each turn), so far off the cloud."""
        ys = np.linspace(np.min(y) - .004, np.max(y) + .004, 7)
        table = np.array([W.round_the(self.cloud, self.mid, h, 72, .010) for h in ys])
        table = np.c_[table, table[:, :1]]
        at = np.arange(73) * FULL / 72
        y = np.broadcast_to(y, len(turn))
        r = np.array([np.interp(h, ys, [np.interp(a % FULL, at, row) for row in table]) for a, h in zip(turn, y)]) + out
        return np.stack([r * np.sin(turn), y, self.mid[1] - r * np.cos(turn)], 1)


def collar(b, g):
    """A stand of stiff leather, open in front: from inside its foot up, over its edge and a little way down again."""
    turn = np.radians(np.linspace(4, 356, 27))
    front = (1 + np.cos(turn)) / 2
    mid = np.array([0, np.median(b.p[(abs(b.p[:, 1] - 1.49) < .01) & (b.arm < .1), 2])])
    neck = lambda y: np.interp(np.degrees(turn), np.arange(73) * 5., np.r_[r := W.round_the(b.p[b.arm < .1], mid, y, 72, .010), r[0]])
    foot, top = 1.500 - .040 * front ** 1.5, 1.549 - .050 * front ** 1.4
    lean = np.stack([0 * turn, 0 * turn, -.012 * front], 1)
    apart = smooth(np.radians(40), 0, np.minimum(turn, FULL - turn)) * np.where(turn < np.pi, 1, -1)       # Open above, closed below.
    at = lambda r, y: np.stack([mid[0] + r * np.sin(turn), np.broadcast_to(y, turn.shape), mid[1] - r * np.cos(turn)], 1) + lean
    r0, r1 = neck(1.500), neck(1.535)
    wide = lambda u: r0 * (1 - u) + r1 * u
    # Rows go from inside its foot up over the edge and down the outside, as the shirt's collar does.
    rows = [at(wide(.6) + .006, foot + (top - foot) * .45), at(wide(1.) + .011, top - .001), at(wide(1.) + .017, top), at(wide(.6) + .017, foot + (top - foot) * .5), at(wide(.1) + .021, foot + .004), at(wide(0.) + .028, foot - .006)]
    rows = np.array(rows)
    rows[..., 0] += apart * np.array([.010, .020, .021, .011, .001, 0])[:, None]
    p, t, c, uv = W.sewn(rows, closed=False, flip=True)
    edged(g, p, t, c, uv, deep=.004, gap=np.repeat([.004, .006, .010, .010, .009, .012], len(turn)), reach=.05, arm=0, rough=.72, crease=60, cloaked=False)


def shoulder(g, cloud, sleeve, b):
    """What lies over his right shoulder: a cap from the neck out, and two lames under it down the arm, with a strap."""
    pieces, g.lames = [], []
    w = np.linspace(-1, 1, 15)
    s = np.linspace(0, 1, 5)[:, None]
    end = abs(w) ** 2.2
    x = (.104 - .012 * end) * (1 - s) + (.226 - .050 * end) * s
    first = np.radians(20) * (1 - s) + np.radians(0) * s
    a = first + (np.pi - 2 * first) * (w + 1) / 2
    way = np.stack([0 * a, np.sin(a), -np.cos(a)], -1)
    origin = np.stack([x, np.full_like(x, 1.365), np.full_like(x, .030)], -1)
    pieces.append((plate(cloud, origin, way, .014 + .014 * s ** 1.5), .45, .022))
    j0, j1 = b.joints[0], b.joints[1]
    down = W.unit(j1 - j0)
    side = W.unit(np.array([1., 0, 0]) - down * down[0])
    front = np.cross(side, down)
    front = front if front[2] < 0 else -front
    for at, lift, half, off in ((np.array([.00, .03, .10, .20, .315]), np.radians([74, 40, 8, 0, 0]), np.radians([84, 90, 92, 90, 84]), np.array([.008, .009, .011, .015, .020])),
                               (np.array([.20, .33, .45, .565]), np.zeros(4), np.radians([84, 84, 80, 74]), np.array([.007, .009, .013, .019]))):
        a = half[:, None] * np.linspace(-1, 1, 13)[None]
        way = np.cos(a)[..., None] * side - np.sin(a)[..., None] * front
        way = way * np.cos(lift)[:, None, None] - down * np.sin(lift)[:, None, None]
        origin = np.broadcast_to((j0 + np.outer(at, j1 - j0))[:, None], way.shape)
        pieces.append((plate(cloud, origin, way, off[:, None]), 1., .022))
    for rows, arm, gap in pieces:
        p, t, c, uv = W.sewn(rows, closed=False)
        t, c = W.facing(p, t, c, j0 + down * .08)
        first = so_far(g)
        for q in ((p, t, c, uv), W.mirrored(p, t, c, uv)):
            last = so_far(g)
            g.lames.append(g.groups + 1)
            edged(g, *q, deep=.006, gap=gap, reach=.07, arm=arm, stiff=1., rough=.70, crease=50, cloaked=False)
        alike(g, last, first)
    a = (np.arange(18) * FULL / 18)[None]
    way = np.repeat(np.cos(a)[..., None] * side - np.sin(a)[..., None] * front, 4, 0)
    origin = np.broadcast_to((j0 + np.outer([.475, .48, .545, .55], j1 - j0))[:, None], way.shape)
    band = plate(sleeve, origin, way, np.array([.0005, .005, .005, .0005])[:, None])
    p, t, c, uv = W.sewn(band)
    t, c = W.facing(p, t, c, j0 + (j1 - j0) * .52)
    first = so_far(g)
    for q in ((p, t, c, uv), W.mirrored(p, t, c, uv)):
        last = so_far(g)
        g.add(*q, gap=np.repeat([.004, .008, .008, .004], 18), arm=1, rough=.75, cloaked=False)
    alike(g, last, first)


def hems(x, z):
    """Where the short skirt of whole leather below the belt ends: lowest beside the opening in front."""
    side = smooth(.03, .165, abs(x))
    return np.where(z < 0, .915, .934) + np.where(z < 0, .040, .020) * side


# Where a strip begins and ends, as places at the hem: shares of the way round from the middle of the front to the middle of the back.
STRIPS = 9


def mine(view, s, x, y):
    """Everything warm brown or linen. The gloves and the leggings are darker and greyer, and skin is redder and light."""
    a, l = s.lab[..., 1], s.lab[..., 0]
    glove = (abs(x) > .185) & (y < 1.03) if view != "side" else (abs(x + .02) < .10) & (y < 1.03) & (a < 12)
    skin = (y > 1.44) & (l > 52) & (a > 11) & (abs(x) < .075)
    return (y > .72) & (y < 1.56) & ~glove & ~skin


def jerkin():
    b = W.base()
    g = W.Garment("leather_chest", "Shirt", "leather", over={"hose": lambda g: np.where(g.of["arm"] > .3, -9, .005)})          # A hand hangs beside the hip, and is not pushed off it.
    g.thick = True
    g.mine, g.finish = mine, finish_jerkin(g)
    p, y = b.p, b.p[:, 1]
    round_ = W.links(b.tris, len(p))
    hole = b.arm.copy()                                    # The bones' own line between arm and trunk is a coastline.
    for _ in range(12):
        hole = .5 * hole + .5 * (round_ @ hole)

    def shell(f, gap, rounds, many):
        """A layer cut from the body where f is above 0, drawn taut."""
        q, t, c, uv, _, (n, arm, along) = W.clipped(p, b.tris, b.corner, b.uvs, f, (b.n, b.arm, b.along))
        keep = W.joined_up(q, t, many)
        t, c = t[keep], c[keep]
        gap = gap(q, arm, along)
        return W.relaxed(q + n * gap[:, None], t, b.skin, gap, rounds), t, c, uv, arm, along, gap
    # The leather, without sleeves.
    q, t, c, uv, arm, along, gap = shell(np.minimum(np.minimum(y - BELT, neck_line(p) - y), (.32 + .30 * smooth(1.42, 1.46, y) - hole) * .2), lambda q, arm, along: np.full(len(q), .011), 36, 1)
    q = swollen(q, t, "leather", part="trunk", only=smooth(.30, .05, arm) * smooth(1.21, 1.15, q[:, 1]))
    q = W.relaxed(q, t, b.skin, gap, 8, .4)
    leather = W.Surface(q, t)
    cloud = [W.sprinkle(q, t, size=.003)[0]]
    q, t, c, uv, arm = panels(q, t, arm)
    q, t, c, uv, left = W.thinned(q, t, c, uv, 1150)
    g.trunk = g.groups + 1
    # Round the armholes it stands off a little more, over whatever a big shoulder does to the sleeve.
    edged(g, q, t, c, uv, deep=.005, gap=.010 + .003 * smooth(.08, .25, arm[left]), arm=arm[left], rough=.74)
    # The linen sleeves, from under it to the wrists.
    q, t, c, uv, arm, along, gap = shell(np.where(b.arm > .5, np.minimum(y - CUFF, .05), (hole - .17 - .15 * smooth(1.42, 1.46, y)) * .2), lambda q, arm, along: .006 + .007 * smooth(.45, .9, arm) * smooth(2.0, 1.4, along), 24, 2)
    q = swollen(q, t, "leather", part="arm", only=smooth(.6, .9, arm) * smooth(1.26, 1.20, q[:, 1]) * smooth(.97, 1.02, q[:, 1]))
    q = W.relaxed(q, t, b.skin, gap, 6, .35)
    cloud.append(W.sprinkle(q, t, size=.003)[0])
    q, t, c, uv, left = W.thinned(q, t, c, uv, 1150)
    arm = arm[left]
    p1, t1, c1, more = W.turned_in(q, t, c, .009, some=(arm > .5) & (abs(q[:, 1] - CUFF) < .004))
    g.add(p1, t1, c1, uv, gap=np.r_[.007 + .006 * smooth(.35, .60, arm) * smooth(CUFF, CUFF + .05, q[:, 1]), np.full(len(more), .0008)], arm=np.r_[arm, arm[more]], dye=1, rough=.93)
    # And the little of it that shows in the opening of the collar.
    f = np.minimum(np.minimum(y - 1.425, 1.493 - y - .5 * abs(p[:, 0]) * 0), np.minimum(.040 - abs(p[:, 0]), -b.p[:, 2] + .02))
    q, t, c, uv, arm, along, gap = shell(f, lambda q, arm, along: np.full(len(q), .003), 6, 1)
    g.add(q, t, c, uv, gap=.0028, arm=0, dye=1, rough=.93, cloaked=False)
    collar(b, g)
    body_leather = cloud[0]
    sleeve = cloud[1][cloud[1][:, 0] > 0]
    cloud = np.concatenate(cloud)
    shoulder(g, cloud[cloud[:, 0] > 0], sleeve, b)
    below(b, g, body_leather)
    g.inner = g.trunk, g.trunk + 2, g.belt
    return g


def cone(rows, mid):
    """Stiff leather hangs straight: from its ring to its hem in one line, but never inside of where it was."""
    r = np.hypot(rows[..., 0] - mid[0], rows[..., 2] - mid[1])
    u = np.linspace(0, 1, len(rows))[:, None]
    line = r[0] * (1 - u) + r[-1] * u
    lack = (r - line).max(0)
    to = np.maximum(line + lack * np.minimum(u * 3, 1), r)
    out = rows.copy()
    out[..., 0], out[..., 2] = mid[0] + (rows[..., 0] - mid[0]) * to / r, mid[1] + (rows[..., 2] - mid[1]) * to / r
    return out


def dense(rows, many=80):
    """A cloud of places all over some rows."""
    u, at = np.linspace(0, len(rows) - 1, many), np.arange(len(rows))
    return np.array([[np.interp(u, at, rows[:, j, k]) for k in range(3)] for j in range(rows.shape[1])]).transpose(0, 2, 1).reshape(-1, 3)


def below(b, g, cloud):
    """The belt and what hangs from it."""
    trunk = W.sprinkle(b.p, b.tris[(b.arm < .3)[b.tris].all(1)], size=.004)[0]
    mid = np.array([0, .004])
    body = Round(np.r_[trunk, cloud[(cloud[:, 1] < 1.12) & (cloud[:, 1] > BELT)]], mid)
    # The strips: cut out of one skirt, so that they lie side by side.
    turn = np.linspace(0, FULL, 73)[:-1]
    top = body.ring(turn, np.full(72, 1.022), .003)
    skirt = W.hung(top, .7065, "leather", rows=7, gap=.010, inside=trunk, fall=.5)
    skirt = cone(skirt, mid)
    # Even steps along the hem, which is not a circle.
    hem = np.r_[skirt[-1], skirt[-1][:1]]
    run = np.r_[0, np.cumsum(np.linalg.norm(np.diff(hem, axis=0), axis=1))]
    run /= run[-1]
    whole = np.concatenate([skirt, skirt[:, :1]], 1)
    on = lambda u: np.array([[np.interp(u, run, row[:, k]) for k in range(3)] for row in whole])          # Down the skirt at a share of its way round.
    g.strips, pictures = {}, {}
    first, step = .012, (1 - .024) / (2 * STRIPS)
    for i in range(2 * STRIPS):
        a = first + i * step
        lines = np.stack([on(a + step * (.5 + s * .46)) for s in (-1, 0, 1)], 1)
        out = W.unit((lines[:, 1] - np.r_["0,2", [[0, 0, mid[1]]]]) * [1, 0, 1])
        lines[:, 1] += out * .0025                                                                       # A little round across.
        lines += out[:, None] * (.0015 if i % 2 else 0)
        # Cut to a point: the two outer lines end sooner.
        lines[-1, [0, 2], 1] += .020
        p, t, c, uv = W.sewn(lines, closed=False, flip=True)
        depth = np.repeat(np.linspace(0, 1, len(lines)), 3)
        which = (i * 3 + i // 4) % 4                                                                     # The four pictures in turn, never two alike side by side.
        g.strips[g.groups + 1] = lines, which
        last = so_far(g)
        edged(g, p, t, c, uv, deep=.0045, gap=.009, arm=0, hang=.5 * smooth(.45, .10, depth), stiff=1., reach=.06, rough=.76, crease=50, dense=1.5)
        if pictures.setdefault(which, last) != last:
            alike(g, last, pictures[which])
    # The whole leather over the top of them, open in front.
    turn = np.radians(np.linspace(1.5, 358.5, 41))
    opening = np.minimum(turn, FULL - turn)
    ring = body.ring(turn, 1.034 + .014 * (1 - np.cos(turn)) / 2, .007)
    rows = W.hung(ring, hems, "leather", rows=3, gap=.017, inside=trunk, fall=.45)
    rows = cone(rows, mid)
    under = Round(dense(skirt), mid)
    for i, u in enumerate(np.linspace(0, 1, len(rows))):
        clear = under.ring(turn, np.minimum(rows[i, :, 1], 1.008), .009)
        out = np.hypot(clear[:, 0], clear[:, 2] - mid[1]) / np.hypot(rows[i, :, 0], rows[i, :, 2] - mid[1])
        rows[i][:, [0, 2]] = [0, mid[1]] + (rows[i][:, [0, 2]] - [0, mid[1]]) * np.where(i > 0, np.maximum(out, 1), 1)[:, None]
    # The opening widens downwards.
    for i, u in enumerate(np.linspace(0, 1, len(rows))):
        rows[i, :, 0] += np.sin(turn / 2 * 0 + np.where(turn < np.pi, 1, -1) * np.pi / 2) * .018 * u * smooth(.35, 0, opening)
    p, t, c, uv = W.sewn(rows, closed=False, flip=True)
    depth = np.repeat(np.linspace(0, 1, len(rows)), len(turn))
    g.short = g.groups + 1
    edged(g, p, t, c, uv, deep=.005, gap=.016 + .004 * depth, arm=0, hang=.8 - .15 * depth, stiff=1., reach=.06, rough=.74, crease=60)
    over = Round(np.r_[body.cloud, dense(skirt), dense(rows)], mid)
    # The belt: one width from edge to edge, or its lower edge would follow the hips.
    turn = np.linspace(0, FULL, 37)[:-1]
    y = 1.031 + .017 * (1 - np.cos(turn)) / 2
    core = Round(body.cloud, mid).ring(turn, y + .006, 0) * [1, 0, 1]
    away = W.unit((core - [0, 0, mid[1]]) * [1, 0, 1])
    rows = np.array([core + away * o + np.c_[0 * y, y + h, 0 * y] for h, o in ((.018, -.014), (.022, .003), (.0225, .012), (0, .0145), (-.0225, .012), (-.022, .003))])
    p, t, c, uv = W.sewn(rows, flip=True)
    g.belt = g.groups + 1
    g.add(p, t, c, uv, gap=np.repeat([.001, .012, .017, .018, .017, .012], 36), arm=0, hang=.9, stiff=1., reach=.05, rough=.62, crease=50)
    front = lambda x, y: np.array([x, y, rows[3, np.argmin(abs(rows[3, :, 0] - x) + 9 * (rows[3, :, 2] > 0)), 2]])
    # Only its face is held off the skin: each corner is pushed the way it looks, and one that looks up would lift it all.
    front_only = lambda p, gap: np.where(p[:, 2] < p[:, 2].min() + .001, gap, -1)
    # Its buckle, and the end that is drawn through and hangs.
    at = front(.008, 1.030)
    for q in (frame(at + [0, 0, -.003], (1, 0, 0), (0, 1, 0), .046, .054, .0075, .008),):
        g.add(*q, gap=front_only(q[0], .023), arm=0, rigid=1000, hang=.9, stiff=1., reach=.05, own=BRASS, metal=.75, rough=.38, crease=70)
    n = frame(at + [.004, 0, -.006], (1, 0, 0), (0, 1, 0), .040, .003, .004, .004, .9)
    g.add(*n, gap=-1, arm=0, rigid=1000, hang=.9, stiff=1., reach=.05, own=BRASS, metal=.75, rough=.38, crease=70)
    ys = np.array([1.052, 1.030, .985, .945, .905, .878, .864])
    half = np.array([.017, .0165, .0165, .0165, .0165, .015, .002])
    lines = []
    for h, w in zip(ys, half):
        m = over.ring(np.arctan2(np.array([-.0775 + w, -.0775, -.0775 - w]), .115), np.full(3, h), np.array([.0125, .0145, .0125]))
        m[:, 0] = [-.0775 + w, -.0775, -.0775 - w]
        lines.append(m)
    lines = np.array(lines)
    p, t, c, uv = W.sewn(lines, closed=False)
    t, c = W.facing(p, t, c, np.array([0, .95, 0]))
    g.end = g.groups + 1
    g.end_lines = lines
    edged(g, p, t, c, uv, deep=.004, gap=np.repeat([.022, .022, .026, .027, .027, .027, .027], 3), arm=0, hang=np.repeat(np.linspace(.9, .55, 7), 3), stiff=1., reach=.06, rough=.62, crease=60)


# Four strips of the painting, in dots of the sheet: how far down, and the left and the right edge there. Each ends in a point.
PAINTED = [([(822, 359.7, 395.6), (899, 345.6, 388.9), (988, 340.4, 379.3)], 1008.5),
           ([(829, 400.7, 437), (899, 395.6, 438.5), (991, 389.4, 430.5)], 1015),
           ([(813, 1960, 1996.4), (910, 1948.6, 1986.9), (987.5, 1944, 1983)], 1004),
           ([(813, 2099.2, 2135), (910, 2106.4, 2147.8), (987.5, 2110.7, 2150.7)], 1003)]


def is_leather(colour):
    """How brown a colour is, from linen 0 to leather 1."""
    lab = cv2.cvtColor((np.clip(colour, 0, 255) / 255).astype(np.float32), cv2.COLOR_RGB2LAB)
    return smooth(4, 10, lab[..., 1])


def finish_jerkin(g):
    def finish(m):
        c, s = m["colour"], painting(g.sheet, g.on)
        # Every strip is one of the four that are seen whole: where they lie round the hips is not quite where they were painted.
        for group, (lines, which) in g.strips.items():
            on = m["group"] == group
            if not on.any():
                continue
            p = m["place"][on]
            y = lines[::-1, 1, 1]
            mid = np.stack([np.interp(p[:, 1], y, lines[::-1, 1, k]) for k in range(3)], 1)
            half = np.stack([np.interp(p[:, 1], lines[::-1, 0, 1], (lines[::-1, 2, k] - lines[::-1, 0, k]) / 2) for k in range(3)], 1) * [1, 0, 1]
            a = np.clip(((p - mid) * half).sum(1) / (half ** 2).sum(1), -1, 1)
            u = np.clip((.945 - p[:, 1]) / (.945 - y[0]), 0, 1)
            edge, tip = PAINTED[which]
            rows = np.array(edge)
            r = rows[0, 0] + (tip - rows[0, 0]) * u
            lo, hi = np.interp(r, rows[:, 0], rows[:, 1]), np.interp(r, rows[:, 0], rows[:, 2])
            x = (lo + hi) / 2 + a * (hi - lo) / 2
            c[on] = np.stack([ndimage.map_coordinates(s.rgb[..., k], [r, x], order=1) for k in range(3)], 1)
        # What the dark line of one thing left on another.
        linen, brown = m["dye"] > .5, is_leather(c)
        light = c.mean(-1, keepdims=True)
        usual = np.median(c[m["on"] & linen & (brown < .3)], 0)
        usual_linen, joints = usual, W.base(g.on).joints
        shade = usual * np.clip(light / usual.mean(), .74, 1.08)
        c[linen] = (c * (1 - brown[..., None]) + shade * brown[..., None])[linen]
        leather = ~linen & (m["own"] == 0)
        usual = np.median(c[m["on"] & leather & (brown > .7)], 0)
        usual_leather = usual
        shade = usual * np.clip(light / usual.mean(), .5, 1.1)
        c[leather] = (c * brown[..., None] + shade * (1 - brown[..., None]))[leather]
        # What no view shows of it, the inside of the arms and below the gloves, is quilted like the rest.
        p = m["place"]
        bright = np.percentile(c[m["on"] & linen & m["seen"]].mean(-1), 78)
        cloth = usual_linen / usual_linen.mean() * bright
        axis = lambda k: np.interp(-p[..., 1], -joints[:, 1], joints[:, k])
        a = np.arctan2(p[..., 2] - axis(2), abs(p[..., 0]) - axis(0)) * 11 / FULL
        line = np.exp(-(((a % 1) - .5) / .06) ** 2)
        lost = ndimage.gaussian_filter((~m["seen"] & linen).astype(float), 2)
        lost = np.maximum(lost, smooth(1.075, 1.025, p[..., 1]) * linen)[..., None] * linen[..., None]
        quilt = cloth * (1 - .16 * line - .04 * np.cos((a % 1) * FULL))[..., None]
        c = c * (1 - lost) + quilt * lost
        # Three straps go round each side under the arm, from the buckles in front to those behind.
        side = (m["group"] == g.trunk) & (abs(p[..., 0]) > .10) & (p[..., 1] < 1.30)
        lost = ndimage.gaussian_filter(cv2.dilate((~m["seen"] & side).astype(np.float32), np.ones((7, 7))), 1.5) * side
        tone = usual_leather[None, None] * .90 * (1 + .05 * np.sin(p[..., 1:2] * 90) + .04 * np.sin(p[..., 2:3] * 70 + 1))
        y = np.min([abs(p[..., 1] - h) for h in (1.208, 1.156, 1.104)], 0)
        tone = tone * (1 + .14 * smooth(.010, .008, y) - .55 * np.exp(-((y - .0118) / .0022) ** 2))[..., None]
        c = c * (1 - lost[..., None]) + tone * lost[..., None]
        # Under the arm the belt and the short skirt go on as they are elsewhere at the same height.
        turned = (1 - np.cos(np.arctan2(p[..., 0], -p[..., 2]))) / 2
        end = hems(p[..., 0], p[..., 2])
        for group, h in ((g.belt, (p[..., 1] - 1.031 - .017 * turned) / .046 + .5), (g.short, (p[..., 1] - end) / (1.034 + .014 * turned - end))):
            mine_ = m["group"] == group
            seen = mine_ & m["on"] & m["seen"]
            steps = np.linspace(0, 1, 13)
            by = np.array([np.median(c[seen & (abs(h - s) < .06)], 0) if (seen & (abs(h - s) < .06)).sum() > 20 else usual_leather for s in steps])
            lost = ndimage.gaussian_filter(cv2.dilate((~m["seen"] & mine_).astype(np.float32), np.ones((9, 9))), 3) * mine_
            tone = np.stack([np.interp(h, steps, by[:, k]) for k in range(3)], -1)
            c = c * (1 - lost[..., None]) + tone * lost[..., None]
        # The shoulder pieces go on under one another in their own colour, without the ragged line where the painting hides them.
        lame = np.isin(m["group"], g.lames)
        lost = ndimage.gaussian_filter(cv2.dilate((~m["seen"] & lame & m["on"]).astype(np.float32), np.ones((11, 11))), 3) * lame
        tone = usual_leather * .86 * (1 + .05 * np.sin(p[..., 1:2] * 60 + p[..., 2:3] * 45))
        c = c * (1 - lost[..., None]) + tone * lost[..., None]
        # Unbleached, as the shirt is: nothing but a healer's linen is white.
        c[linen] = c[linen] * [.95, .93, .88]
        m["colour"] = c
    return finish


# ---------------------------------------------------------------- gloves, leggings and boots

def finish_gloves(m):
    """One hide all over: the painting has the fingers in the shade and the cuffs in the light."""
    on = m["on"].astype(float)
    light = m["colour"].mean(-1)
    even = lambda k: ndimage.gaussian_filter(light * on, k) / np.maximum(ndimage.gaussian_filter(on, k), 1e-3)
    usual = np.median(light[m["on"]])
    m["colour"] = np.median(m["colour"][m["on"]], 0) / usual * light[..., None] * .5 + m["colour"] * .5
    m["colour"] = m["colour"] * (np.clip(usual / np.maximum(even(28), 5), .6, 1.7) ** .75)[..., None]


def gloves():
    b = W.base()
    g = W.Garment("leather_gloves", "Gloves", "leather", who=W.EVERYBODY)
    g.mine = lambda view, s, x, y: (y < 1.03) & (abs(x) > .19 if view != "side" else True) & ~((s.lab[..., 0] > 60) & (y > .93)) & (s.lab[..., 1] < 9.5)
    g.hand = Hands(g, thick=.0024, rough=.8, most=2300)
    g.finish = finish_gloves
    wrist, elbow = b.joints[2], b.joints[1]
    at = np.array([-.10, -.02, .08, .20, .34, .46, .52])
    out = np.array([.0035, .0065, .008, .012, .018, .023, .026])
    rows = W.round_limb(wrist, elbow, at, out, read=(.03, 1), turns=24)
    lip = W.round_limb(wrist, elbow, [.515, .44], [.021, .012], turns=24)
    # The stiff cuff is slit behind.
    for i, deep in ((11, .30), (12, 1.), (13, .30)):
        for row, much in ((rows[-1], .16), (rows[-2], .07), (lip[0], .16), (lip[1], .10)):
            row[i] += (wrist - elbow) * deep * much
    p, t, c, uv = W.sewn(np.concatenate([rows, lip]))
    middle = (wrist + (elbow - wrist) * .2)
    keep = np.repeat(np.r_[np.ones(len(rows), bool), False, False], rows.shape[1])[t].all(1)
    t0, c0 = W.facing(p, t[keep], c[keep], middle)
    turned = not np.array_equal(t0, t[keep])
    t, c = (t[:, ::-1], c[:, ::-1]) if turned else (t, c)
    gap = np.repeat(np.r_[out, .018, .010] * .8, rows.shape[1])
    for q in ((p, t, c, uv), W.mirrored(p, t, c, uv)):
        g.add(*q, gap=gap, arm=1, rough=.82, crease=75)
    return g


def leggings():
    b = W.base()
    g = W.Garment("leather_legs", "Pants", "leather")
    g.mine, g.finish = lambda view, s, x, y: (y < .66) & (y > .37) & (s.lab[..., 1] < 10), finish_leggings
    # Out to the painted outline only where it is theirs, between the skirt and the boots.
    q, t, c, uv, gap = trousers(b, "leather", swell=lambda y: smooth(.63, .58, y) * smooth(.365, .41, y))
    cloud = W.sprinkle(q, t, size=.003)[0]
    left = W.thinned(q, t, c, uv, 2950)
    g.add(*left[:4], gap=gap[left[4]], rough=.86)
    # A pad on each knee, sewn down all round: its edge lies on the leather, and it needs no other.
    s, u = np.meshgrid(np.linspace(-1, 1, 7), np.linspace(-1, 1, 7))
    x, y = s * np.sqrt(1 - .30 * u ** 2), u * np.sqrt(1 - .30 * s ** 2)
    edge = np.maximum(abs(s), abs(u)) > .99
    mine = cloud[(cloud[:, 0] > 0) & (abs(cloud[:, 1] - .49) < .10)]
    mid = mine[abs(mine[:, 1] - .49) < .02].mean(0)
    a = np.radians(15) + x * np.radians(62)
    way = np.stack([np.sin(a), 0 * a, -np.cos(a)], -1)
    origin = np.stack([np.full_like(x, .113), .497 - y * .062, np.full_like(x, mid[2])], -1)
    rows = plate(mine, origin, way, np.where(edge, .0012, .0065) + .003 * (1 - x ** 2) * (1 - y ** 2))
    p, t, c, uv = W.sewn(rows, closed=False)
    t, c = W.facing(p, t, c, np.array([.113, .49, mid[2]]))
    first = so_far(g)
    for q in ((p, t, c, uv), W.mirrored(p, t, c, uv)):
        last = so_far(g)
        g.add(*q, gap=np.where(edge, .0072, .0125).ravel(), arm=0, stiff=.3, rough=.74, crease=60, dense=1.2)
    alike(g, last, first)
    return g


def finish_leggings(m):
    """The painting's jerkin hides them from the thighs up, and its boots the calves. There they are plain leather with the seams that trousers have."""
    c, p, on = m["colour"], m["place"], m["on"]
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    seen = on & m["seen"] & (y > .40) & (y < .64)
    tone = np.median(c[seen], 0)
    r = np.random.default_rng(4)
    noise = sum(ndimage.gaussian_filter(r.standard_normal(x.shape), k) * k * w for k, w in ((2, .05), (9, .10), (30, .12)))
    line = lambda d, w=.0016: np.exp(-(d / w) ** 2)
    stitch = lambda d, along: line(d, .0013) * (np.sin(along * FULL / .009) > -.2)
    out = (abs(x) > .10) * (y > .40)
    front, back = (z < 0) * (y > .80), (z > .04) * (y > .78)
    dark = out * (line(z - .012) + .6 * stitch(abs(z - .012) - .008, y)) + front * line(x) + .6 * front * stitch(abs(x) - .009, y) + back * line(x)
    dark = dark + .8 * line(y - .982) + .5 * stitch(y - .976, x + z)
    dark = dark + .8 * line(y - .136) + .5 * stitch(y - .130, x + z)
    # Creases that run from the crotch out over the thighs.
    fold = np.sin((y - .55 * abs(x)) * 95 + 2.5 * np.sin(abs(x) * 30 + z * 18)) * smooth(.70, .78, y) * smooth(.92, .84, y)
    plain = tone * (1 + noise + .06 * fold)[..., None] * (1 - .50 * np.clip(dark, 0, 1))[..., None]
    up = np.maximum(smooth(.635, .675, y), ndimage.gaussian_filter((~m["seen"]).astype(float), 4))
    up = np.maximum(up, smooth(.425, .385, y))[..., None]              # And what is in the boots is seen on whoever has none.
    m["colour"] = c * (1 - up) + plain * up


LACES = np.radians(18)


def finish_boots(g, rows, ys):
    """The painted feet point outward and these don't, so each side of a boot is asked for by hand: the front for the laces, the back for
    the heel seam, and his right side for all else, the inside of the leg too."""
    def finish(m):
        s, p = painting(g.sheet, g.on), m["place"]
        q = p.copy()
        q[..., 0] = abs(q[..., 0])
        mid = np.array([np.interp(q[..., 1], ys[::-1], ((rows.min(1) + rows.max(1)) / 2)[::-1, k]) for k in (0, 2)])
        a = np.degrees(np.arctan2(q[..., 0] - mid[0], -(q[..., 2] - mid[1])))
        cuff = np.isin(m["group"], g.cuffs)
        # The shaft goes on up inside the cuff, where the cuff itself is painted.
        q[..., 1] = np.where(~cuff & (q[..., 1] > .245), .245 - (q[..., 1] - .245) * .8, q[..., 1])
        shaft = smooth(.100, .122, q[..., 1])
        front = smooth(78, 66, a) * smooth(-76, -64, a) * shaft
        back = np.maximum(smooth(140, 152, abs(a)) * smooth(.02, .05, q[..., 1]), 0) * (1 - front)
        c = 0
        for view, w in (("front", front), ("back", back), ("side", 1 - front - back)):
            x, y = s.metres(view)
            own = s.own[view] & (y < .375)
            if view == "side":                             # The other boot is seen behind this one, over its instep.
                own &= y < np.interp(x, [-.145, -.141, -.077, -.020, -.012], [0, .026, .070, .095, .5]) - .003
            picture = s.grown(own, 5)
            col, row, _ = s.spot(view, q)
            c = c + np.stack([ndimage.map_coordinates(picture[..., k], [row, col], order=1) for k in range(3)], -1) * w[..., None]
        usual = np.median(c[m["on"]], 0)
        brown = is_leather(c)[..., None]                   # What is left of the grey boot behind.
        c = c * brown + (1 - brown) * usual * np.clip(c.mean(-1, keepdims=True) / usual.mean(), .8, 1.1)
        # The welt and the sole are darker than what stands on them.
        c = np.where((p[..., 1] < .0165)[..., None], usual * .42 * (1 + .12 * np.sin(p[..., 2:3] * 300)), c)
        inside = cuff & (p[..., 1] > .3595)
        m["colour"] = np.where(inside[..., None], usual * .9, c)
    return finish


def boots():
    b = W.base()
    g = W.Garment("leather_boots", "Boots", "leather", who=W.SHOD)
    g.mine = lambda view, s, x, y: y < .375
    rows, gaps, ys = boot(b, "leather", .352)
    # As wide as painted is the folded cuff up there, not the shaft inside it.
    close = boot(b, "leather", .352, wide=0., gap=.011)[0]
    u = smooth(.235, .275, ys)[:, None, None]
    rows = rows * (1 - u) + close * u
    pair(g, rows, gaps, rough=.7)
    # The cuff: its fold is above the edge of the shaft, and it is open in front over the laces.
    turn = np.radians(np.linspace(9, 351, 25))             # From its opening, which is a little to the outside, as the laces are.
    lies = turn + LACES
    a = np.arange(rows.shape[1] + 1) * FULL / rows.shape[1]
    a = a - .25 * np.sin(2 * a)                            # As boot() has them.
    at = lambda y: np.array([[np.interp(h, ys[1:9][::-1], [np.interp(t % FULL, a, np.r_[row[:, k], row[0, k]]) for row in rows[1:9][::-1]]) for k in (0, 2)] for t, h in zip(lies, np.broadcast_to(y, len(turn)))])
    front = np.maximum(np.cos(turn), 0) ** 6
    low = .271 - .010 * front
    out = np.stack([np.sin(lies), -np.cos(lies)], 1)
    cuff = []
    for y, o in ((.340, -.003), (.356, .001), (.361, .006), (.350, .0105), (.5 * (.350 + low), .0135), (low, .0165)):
        q = at(np.minimum(y, .350)) + out * o
        cuff.append(np.stack([q[:, 0], np.broadcast_to(y, len(turn)), q[:, 1]], 1))
    # The opening widens downwards, to two points.
    for i, much in enumerate((0, 0, .001, .003, .008, .013)):
        cuff[i][:, 0] += np.where(turn < np.pi, 1, -1) * much * smooth(np.radians(60), 0, np.minimum(turn, FULL - turn))
    p, t, c, uv = W.sewn(np.array(cuff), closed=False, flip=True)
    first = so_far(g)
    g.cuffs = g.groups + 1, g.groups + 2
    g.finish = finish_boots(g, rows, ys)
    for q in ((p, t, c, uv), W.mirrored(p, t, c, uv)):
        last = so_far(g)
        edged(g, *q, deep=.004, gap=np.repeat([.004, .008, .012, .016, .018, .020], len(turn)), arm=0, stiff=1., rough=.72, crease=70)
    alike(g, last, first)
    return g


GARMENTS = [jerkin, gloves, leggings, boots]
