"""The fine shirt: a button-down of plain linen, for everybody, in any dye (docs/art/concepts/equipment/shirt.jpg).

The worked example of a garment. In order: cut the body where the cloth ends, draw it taut and out to the painted outline, let the
tails hang from the waist round both legs, and sew on what stands off it, the collar.
"""
import numpy as np
from scipy import ndimage

import wear as W
from under_fit import smooth
from wear_paint import swollen

WAIST, CUFF = 1.10, .908      # Where the tails begin to hang, and how high the cuffs end on the drawn arm.


def tails(x, z):
    """Lowest in the middle of the front and the back, highest at the sides."""
    side = smooth(.055, .175, abs(x))
    return np.where(z < 0, .831, .823) + .066 * side


def neck_line(p):
    """Where the neck leaves the shirt: lower in front."""
    return 1.462 + .040 * smooth(-.06, .05, p[:, 2])


def collar(b, g, shirt):
    """A stand round the neck, folded over and down, with two points in front. Rows go from inside its foot over the fold to its edge."""
    turn = np.radians(np.linspace(11, 349, 57))
    front = np.cos(turn / 2) ** 2                                              # 1 in front, 0 behind.
    front = (1 + np.cos(turn)) / 2
    mid = np.array([0, np.median(b.p[(abs(b.p[:, 1] - 1.49) < .01) & (b.arm < .1), 2])])
    neck = lambda y: np.interp(np.degrees(turn), np.arange(73) * 5., np.r_[r := W.round_the(b.p[b.arm < .1], mid, y, 72, .010), r[0]])
    foot, top = 1.488 - .030 * front ** 2, 1.527 - .034 * front ** 1.5
    lean = np.stack([0 * turn, 0 * turn, -.010 * front], 1)
    at = lambda r, y: np.stack([mid[0] + r * np.sin(turn), np.broadcast_to(y, turn.shape), mid[1] - r * np.cos(turn)], 1) + lean
    r0, r1 = np.minimum(neck(1.490), neck(1.512) + .004), neck(1.520)
    # How far down the fall comes: longest at the points.
    down = .034 + .026 * smooth(np.radians(48), np.radians(14), np.minimum(turn, 2 * np.pi - turn))
    rows = [at(r0 + .006, foot - .012), at((r0 + r1) / 2 + .006, (foot + top) / 2), at(r1 + .006, top), at(r1 + .010, top + .0035), at(r1 + .016, top + .001),
            at(r1 + .021, top - down * .35), at(r1 + .027, top - down * .75), at(r1 + .031, top - down)]
    rows = np.array(rows)
    # The fall lies on the shirt.
    for i in range(5, 8):
        for _ in range(3):
            d, way = shirt.out(rows[i])
            rows[i] += way * np.maximum(.004 - d, 0)[:, None]
    inner = rows[-1:] - np.array([0, 0, 0]) + (rows[-2:-1] - rows[-1:]) * .15
    d, way = shirt.out(inner[0])
    inner[0] -= way * np.maximum(d - .001, 0)[:, None] * .8
    p, t, c, uv = W.sewn(np.concatenate([rows, inner]), closed=False, flip=True)
    at_ = g.add(p, t, c, uv, gap=.004, reach=.05, arm=0, dye=1, rough=.92, crease=80, cloaked=False)
    g.mend = lambda body, v, w: (ironed(g, body, v, at_, len(turn)), w)


def ironed(g, body, v, at, cols):
    """The collar as it was cut: on a short neck every corner is moved a little differently, which crumples it. How far they went is evened out
    round the neck, and all of a column goes out by what the skin still asks for."""
    k = W.stand(body)[3]
    was, c = (q[at:].reshape(-1, cols, 3) for q in (g.p, v))
    move = ndimage.gaussian_filter1d(ndimage.gaussian_filter1d(c - was, 5, axis=1, mode="nearest"), .8, axis=0, mode="nearest")
    c = was + move
    skin = W.under(body)[0]["skin"]
    for _ in range(3):
        need = np.maximum(.003 * k - skin.out(c[1:].reshape(-1, 3))[0].reshape(-1, cols), 0).max(0)
        need = ndimage.gaussian_filter1d(ndimage.maximum_filter1d(need, 5, mode="nearest"), 1.5, mode="nearest")
        out = c - c[:4].mean((0, 1))
        out[..., 1] = 0
        c = c + W.unit(out) * need[:, None]
    # The fall lies on the shoulders as it did when it was cut.
    cloth = g.tris[g.face["group"] == 1]
    then, now = W.Surface(g.p, cloth), W.Surface(v, cloth)
    for i in range(5, 9):
        off = then.out(was[i])[0].clip(-.002, .030) * k
        for _ in range(2):
            d, way = now.out(c[i])
            pull = ndimage.gaussian_filter1d((off - d).clip(-.025 * k, .025 * k), 1.5, mode="nearest")
            c[i] += way * pull[:, None]
    v = v.copy()
    v[at:] = c.reshape(-1, 3)
    return v


def mine(view, s, x, y):
    """Cloth is paler than skin and less red, and the shorts begin where it ends."""
    lab = s.lab
    cloth = (lab[..., 1] < 9) & (lab[..., 0] > 48) & (y > .80)
    cloth = ndimage.binary_fill_holes(ndimage.binary_closing(cloth, iterations=5))      # Buttons and seams are part of it.
    return cloth & (y > (tails(x, np.full_like(x, -1. if view == "front" else 1.)) if view != "side" else .85) - .004) & (y < 1.55)


def shirt():
    b = W.base()
    p, y = b.p, b.p[:, 1]
    f = np.minimum(np.where(b.arm > .5, y - CUFF, y - WAIST), neck_line(p) - y)
    q, t, c, uv, cut, (n, arm, along) = W.clipped(p, b.tris, b.corner, b.uvs, f, (b.n, b.arm, b.along))
    keep = W.joined_up(q, t, 1)
    t, c = t[keep], c[keep]
    gap = .007 + .006 * smooth(.3, .7, arm) * smooth(2.0, 1.3, along)
    q = W.relaxed(q + n * gap[:, None], t, b.skin, gap, 30)
    # Out to the painted outline: the trunk by itself, and each sleeve.
    q = swollen(q, t, "shirt", part="trunk", only=smooth(.45, .15, arm))
    q = swollen(q, t, "shirt", part="arm", only=smooth(.55, .85, arm) * smooth(.45, .8, along))
    q = W.relaxed(q, t, b.skin, gap, 6, .35)
    g = W.Garment("fine_shirt", "Shirt", "shirt", over={"hose": lambda g: np.where(g.of["arm"] > .3, -9, .005)})      # A wrist hangs beside the hip.
    g.mine, g.finish = mine, finish
    # The cuffs are turned in to the wrists.
    p1, t1, c1, more = W.turned_in(q, t, c, .009, some=(arm > .5) & (abs(q[:, 1] - CUFF) < .004))
    g.add(p1, t1, c1, uv, gap=np.r_[np.full(len(q), .005), np.full(len(more), .0008)], arm=np.r_[arm, arm[more]], dye=1, rough=.92)
    # The tails, from the waist on, and turned in at the hem.
    loop = W.rim_loop(q, t, (arm < .5) & (abs(q[:, 1] - WAIST) < .003))
    rows = W.hung(loop, tails, "shirt", rows=11, gap=.013, fall=.4)
    hem = rows[-1:] * [.965, 1, .965] + [0, .004, 0]
    p2, t2, c2, uv2 = W.sewn(np.concatenate([rows, hem]))
    m = len(loop)
    g.add(p2, t2, c2, uv2, gap=np.r_[np.full(12 * m, .009), np.full(m, .004)], arm=0, hang=np.repeat(np.r_[np.linspace(0, .35, 12), .35], m), dye=1, rough=.92)
    y = g.p[:, 1]
    g.soften(smooth(.13, .03, abs(y - WAIST)) * (g.of["arm"] < .1), 25)
    collar(b, g, W.Surface(q, t))
    return g


def finish(m):
    """Unbleached: nothing but a healer's linen is white, and noon in the game takes whatever is pale to white. So this is much darker
    and browner than it was painted: judge it there, beside a healer, and not on the grey boards. A dye isn't touched by it."""
    m["colour"] = m["colour"] * [.70, .62, .50]


GARMENTS = [shirt]
