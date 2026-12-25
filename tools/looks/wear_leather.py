"""The leather armour: jerkin, leggings, gloves and boots (docs/art/concepts/equipment/leather.jpg)."""
import numpy as np

import wear as W
from under_fit import smooth
from wear_hand import Hands
from wear_leg import boot, pair, trousers


def gloves():
    b = W.base()
    g = W.Garment("leather_gloves", "Gloves", "leather", who=W.EVERYBODY)
    g.mine = lambda view, s, x, y: (y < 1.03) & (abs(x) > .19 if view != "side" else True) & ~((s.lab[..., 0] > 60) & (y > .93)) & (s.lab[..., 1] < 9.5)
    g.hand = Hands(g, thick=.0024, rough=.8)
    wrist, elbow = b.joints[2], b.joints[1]
    at = np.array([-.10, -.06, .02, .12, .24, .36, .46, .52])
    out = np.array([.0035, .006, .007, .009, .013, .018, .023, .026])
    rows = W.round_limb(wrist, elbow, at, out, read=(.03, 1))
    lip = W.round_limb(wrist, elbow, [.515, .44], [.022, .012])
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
    g.mine = lambda view, s, x, y: (y < .66) & (y > .37) & (s.lab[..., 1] < 10)
    q, t, c, uv, gap = trousers(b, "leather", swell=lambda y: smooth(.63, .58, y))
    g.add(q, t, c, uv, gap=gap, rough=.86)
    return g


def boots():
    b = W.base()
    g = W.Garment("leather_boots", "Boots", "leather", who=W.SHOD)
    g.mine = lambda view, s, x, y: y < .375
    rows, gaps, ys = boot(b, "leather", .36)
    pair(g, rows, gaps, rough=.7)
    return g


GARMENTS = [gloves, leggings, boots]
