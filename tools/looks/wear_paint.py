"""The colours of a garment, from its painting (wear.py calls this).

A sheet in docs/art/concepts/equipment is the flat sheet of a bare body with something put on it, from the front, his right side
and the back, everything in its place. A garment is made in that same stance, so each place on it is looked up straight on: from
the front and the back where it faces those, from the side where they only graze it, and only where nothing else of the outfit is
in front. What no view shows is filled from what is nearest to it. The left side takes the right side's picture, mirrored.

Garment.mine(view, rgb, x, y) may say which dots of a view are this garment (x, y in metres, x is z from the side), so that a hem never picks
up the skin below it. Garment.finish(maps) may do more to the pictures: maps has the place, way, colour and look of every dot.
"""
import json
from functools import lru_cache
from pathlib import Path

import cv2
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree

import wear as W
from lib import pm
from under_fit import Painting, smooth
from under_sheets import SHEETS

EQUIPMENT = SHEETS.parent / "equipment"
VIEWS = ("front", "side", "back")
IMPORT = {"image": '[remap]\n\nimporter="image"\ntype="Image"\n\n[deps]\n\nsource_file="res://%s"\n\n[params]\n\n',
          "texture": '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://%s"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=%s\ncompress/normal_map=%d\n'
                     'mipmaps/generate=true\nprocess/fix_alpha_border=true\ndetect_3d/compress_to=0\n'}


class Sheet:
    """One painting: its three figures, and where on it a place of the drawn stance is."""

    def __init__(self, name, on):
        self.P = P = Painting(on)
        self.rgb = cv2.imread(str(EQUIPMENT / (name + ".jpg")))[..., ::-1].astype(np.float32)
        bare = cv2.imread(str(SHEETS / "flat" / (on + ".jpg")))[..., ::-1]
        lab = cv2.cvtColor(self.rgb / 255, cv2.COLOR_RGB2LAB)
        rim = np.concatenate([lab[:40].reshape(-1, 3), lab[:, :40].reshape(-1, 3), lab[:, -40:].reshape(-1, 3)])
        self.lab = lab
        far = np.linalg.norm((lab - np.median(rim, 0)) * [.45, 1.7, 1.7], axis=-1)
        # Steel is as grey as the ground it is painted on, but never as even: what a line closes in and is of the ground's own
        # colour is a gap, all else is somebody.
        on_ = ndimage.binary_closing(far > 8, iterations=1)
        holes, n = ndimage.label(~on_)
        small = np.bincount(holes.ravel()) < 500
        small[1:] |= ndimage.median(far, holes, np.arange(1, n + 1)) > 3.2
        small[0] = False
        named, n = ndimage.label(ndimage.binary_opening(on_ | small[holes], iterations=2))
        big = np.argsort(-np.bincount(named.ravel())[1:])[:3] + 1
        big = sorted(big, key=lambda q: np.nonzero(named == q)[1].mean())
        self.own = {v: named == q for v, q in zip(VIEWS, big)}
        self.mid = {"front": P.fig.views["front"]["mid"], "back": P.fig.views["back"]["mid"], "side": P.back0}
        # A repainted sheet may have slid by a dot or two. The heads, which nothing covers, say how far.
        self.slid = {}
        for v in VIEWS:
            c = int(self.mid[v]) if v != "side" else int(np.nonzero(self.own[v][P.marks["top"]:P.marks["chin"]])[1].mean())
            box = slice(P.marks["top"] - 20, P.marks["chin"]), slice(c - 130, c + 130)
            grey = [cv2.cvtColor(np.ascontiguousarray(q[box]).astype(np.uint8), cv2.COLOR_RGB2GRAY).astype(np.float32) for q in (bare, self.rgb)]
            self.slid[v] = cv2.phaseCorrelate(*grey, cv2.createHanningWindow(grey[0].shape[::-1], cv2.CV_32F))[0]
        h, w = self.rgb.shape[:2]
        self.col, self.row = np.meshgrid(np.arange(w, dtype=np.float32), np.arange(h, dtype=np.float32))

    def spot(self, view, p):
        """Column and row of places in the drawn stance, and how near the painter they are."""
        P = self.P
        x, y, z = p[..., 0], p[..., 1], p[..., 2]
        dx, dy = self.slid[view]
        row = P.marks["sole"] - y / P.metre + dy
        if view == "side":
            return self.mid[view] - z / P.metre + dx, row, abs(x)
        s = -1 if view == "front" else 1
        return self.mid[view] + s * x / P.metre + dx, row, s * z

    def metres(self, view):
        """x (or z, from the side) and y of every dot of a view."""
        dx, dy = self.slid[view]
        a = (self.col - dx - self.mid[view]) * self.P.metre
        return a if view == "back" else -a, (self.P.marks["sole"] + dy - self.row) * self.P.metre

    def edges(self, view, y):
        """The runs of a figure at a height: from and to, in metres of x (or z)."""
        dx, dy = self.slid[view]
        r = int(round(self.P.marks["sole"] - y / self.P.metre + dy))
        line = self.own[view][r]
        d = np.diff(np.r_[0, line.astype(int), 0])
        s = 1 if view == "back" else -1
        return sorted(tuple(sorted(((a - dx - self.mid[view]) * self.P.metre * s, (b - 1 - dx - self.mid[view]) * self.P.metre * s))) for a, b in zip(np.nonzero(d > 0)[0], np.nonzero(d < 0)[0]) if b - a > 8)

    def grown(self, own, inside=4):
        """The picture with everything else painted over by the nearest of what is wanted."""
        keep = ndimage.binary_erosion(own, iterations=inside)
        near = ndimage.distance_transform_edt(~keep, return_distances=False, return_indices=True)
        out = self.rgb[near[0], near[1]]
        soft = cv2.GaussianBlur(out, (0, 0), 3)
        return np.where(keep[..., None], out, soft)


@lru_cache(None)
def sheet(name, on):
    return Sheet(name, on)


def swollen(p, tris, name, on="human_m", part="trunk", low=0., most=.09, softly=6, only=None, times=3):
    """A surface drawn out to the outline that is painted: from the front and the back sideways, from the side forward and back.
    part: trunk, arm or leg, with an outline of its own. low: never inside of where it is. only: by corner, how much."""
    s = sheet(name, on)
    b = W.base(on)
    p = p.copy()
    one = W.together(p)
    m = W.links(tris, len(p), one)
    ys = np.arange(p[:, 1].min() + .004, p[:, 1].max() - .003, .006)

    def wide(y):
        """The painted edges at a height, on his right: outer x, inner x; and front and back z."""
        got = []
        for v in ("front", "back"):
            runs = s.edges(v, y)
            if part == "trunk":
                r = [q for q in runs if q[0] <= 0 <= q[1]]
                got += [(q[1], 0) for q in r] + [(-q[0], 0) for q in r]
            else:
                far = [q for q in runs if min(abs(q[0]), abs(q[1])) > .004 and q[0] * q[1] > 0]
                pick = (lambda q: max(abs(q[0]), abs(q[1]))) if part == "arm" else (lambda q: -min(abs(q[0]), abs(q[1])))
                for side in (-1, 1):
                    r = [q for q in far if np.sign(q[0]) == side]
                    if r and (part == "leg" or len(runs) >= 3):
                        q = max(r, key=pick)
                        got.append((max(map(abs, q)), min(map(abs, q))))
        r = [q for q in s.edges("side", y)]
        z = (r[0][0], r[-1][1]) if r else (np.nan, np.nan)
        return (*(np.median(got, 0) if got else (np.nan, np.nan)), *z)
    table = np.array([wide(y) for y in ys])
    fill = lambda a: np.interp(ys, ys[np.isfinite(a)], a[np.isfinite(a)]) if np.isfinite(a).sum() > 2 else None
    for _ in range(times):
        n = W.normals(p, tris)
        whole = np.zeros((one.max() + 1, 3))
        np.add.at(whole, one, n)
        n = W.unit(whole * [1, 0, 1])[one]
        x, z = abs(p[:, 0]), p[:, 2]
        bins = np.digitize(p[:, 1], ys)
        have = np.full((len(ys), 4), np.nan)
        for i in range(len(ys)):
            q = abs(p[:, 1] - ys[i]) < .012
            if q.sum() > 3:
                have[i] = x[q].max(), x[q].min(), z[q].min(), z[q].max()
        lack = np.zeros((len(ys), 4))
        for c in range(4):
            a, h = fill(table[:, c]), fill(have[:, c])
            if a is not None and h is not None and not (part == "trunk" and c == 1) and not (part == "arm" and c > 1):
                lack[:, c] = np.clip((a - h) * (1 if c in (0, 3) else -1), low, most)
        lack = ndimage.gaussian_filter1d(ndimage.median_filter(lack, (7, 1), mode="nearest"), 2.5, axis=0, mode="nearest")
        at = lambda c: np.interp(p[:, 1], ys, lack[:, c])
        out = n[:, 0] * np.sign(p[:, 0])
        side = np.where(out > 0, at(0), at(1) if part != "trunk" else 0)
        if part == "arm":
            deep = (at(0) + at(1)) / 2
        else:
            deep = np.where(n[:, 2] < 0, at(2), at(3))
        push = side * out ** 2 + deep * n[:, 2] ** 2
        if only is not None:
            push = push * only
        q = np.zeros(one.max() + 1)
        np.maximum.at(q, one, push)
        for _ in range(softly):
            q = .5 * q + .5 * (m @ q)
        p = p + n * q[one][:, None]
    return p


def flat_maps(g):
    """What is where on a garment's picture: place, way it faces, piece, and the look asked for."""
    pm.SIZE = g.size
    t = len(g.tris)
    n = W.lit(g, g.p)
    v = np.column_stack([g.p[g.tris].reshape(-1, 3), n, *[np.repeat(g.face[k], 3) for k in ("dye", "metal", "rough", "own", "group")], np.ones(3 * t)])
    m = pm.spread(g.uv.reshape(-1, 2) * [1, -1] + [0, 1], np.arange(3 * t).reshape(-1, 3), v)
    on = m[..., -1] > 0
    near = ndimage.distance_transform_edt(~on, return_distances=False, return_indices=True)
    m = m[near[0], near[1]]
    return dict(on=on, place=m[..., :3], way=W.unit(m[..., 3:6]), dye=m[..., 6], metal=m[..., 7], rough=m[..., 8], own=np.round(m[..., 9]).astype(int), group=np.round(m[..., 10]).astype(int))


def baked(g, all_):
    s = sheet(g.sheet, g.on)
    m = flat_maps(g)
    b = W.base(g.on)
    # What is in front, of everything that is painted on that sheet, and the body.
    clouds = [W.sprinkle(b.p, b.tris, size=.0022)[0]] + [W.sprinkle(o.p, o.tris, size=.0022)[0] for o in all_ if o.sheet == g.sheet and o.on == g.on]
    cloud = np.concatenate(clouds)
    q, way = m["place"].reshape(-1, 3), m["way"].reshape(-1, 3)
    total, colour = np.zeros(len(q)), np.zeros((len(q), 3))
    h, w = s.rgb.shape[:2]
    for view in VIEWS:
        x, y = s.metres(view)
        own = s.own[view] & (g.mine(view, s, x, y) if hasattr(g, "mine") else True)
        picture = s.grown(own, g.inside)
        col, row, near = s.spot(view, cloud)
        ok = (cloud[:, 0] > 0) if view == "side" else np.ones(len(cloud), bool)
        deep = np.full((h // 2 + 1, w // 2 + 1), -9., np.float32)
        a, c = (row[ok] / 2).astype(int).clip(0, h // 2), (col[ok] / 2).astype(int).clip(0, w // 2)
        np.maximum.at(deep, (a, c), near[ok].astype(np.float32))
        deep = cv2.erode(cv2.dilate(deep, np.ones((3, 3))), np.ones((3, 3)))
        # An arm in front has a dark line round it, which is no part of what is behind.
        wide = cv2.dilate(deep, np.ones((9, 9)))
        col, row, near = s.spot(view, q)
        a, c = (row / 2).astype(int).clip(0, h // 2), (col / 2).astype(int).clip(0, w // 2)
        seen = (near > deep[a, c] - .011) & (near > wide[a, c] - .035)
        face = {"front": -way[:, 2], "back": way[:, 2], "side": way[:, 0] * np.sign(q[:, 0])}[view]
        share = smooth(.10, .75, face) * seen * (.8 if view == "side" else 1.)
        if g.even:
            flat = share.reshape(g.size, g.size).astype(np.float32)
            share = (cv2.GaussianBlur(cv2.erode(flat, np.ones((5, 5))), (0, 0), 2) * (flat > 0)).ravel().astype(float)
        got = cv2.remap(picture, col.reshape(g.size, g.size).astype(np.float32), row.reshape(g.size, g.size).astype(np.float32), cv2.INTER_CUBIC).reshape(-1, 3)
        # Where two views meet one of them soon has it all, or every fold would be there twice.
        colour += got * (share ** 5)[:, None]
        total += share ** 5
    colour /= np.maximum(total, 1e-9)[:, None]
    # Little by little into what is made up, where a view only just grazes it.
    sure = smooth(1e-4, .02, total)
    was = colour.copy()
    on, lost = m["on"].ravel(), total < .02
    groups = m["group"].ravel()
    for i in np.unique(groups[on & lost]):
        a, c = np.nonzero(on & lost & (groups == i))[0], np.nonzero(on & ~lost & (groups == i))[0]
        if len(c) < 40:
            c = np.nonzero(on & ~lost)[0]
        c = c[::max(1, len(c) // 60000)]
        far, j = cKDTree(q[c]).query(q[a], k=min(24, len(c)))
        share = 1 / np.maximum(far, .004)
        got = (was[c][j] * (share / share.sum(1, keepdims=True))[..., None]).sum(1)
        # The nearest that was seen is often the shade beside an arm, which is not the colour of the cloth.
        light = np.maximum(got.mean(1), 4)
        usual = np.median(was[c].mean(1)) * .93
        got = got * np.clip(usual / light, .5, 2.2)[:, None] ** g.level
        cloth = np.median(was[c], 0)
        colour[a] = got * (1 - .8 * g.level) + cloth * (got.mean(1) / max(cloth.mean(), 1))[:, None] * .8 * g.level
    colour = was * sure[:, None] + colour * (1 - sure[:, None])
    colour = colour.reshape(g.size, g.size, 3)
    plain = m["own"]
    for i, c in g.colours.items():
        colour[plain == i] = np.array(c) * (255 if max(c) <= 1 else 1)
    m["colour"], m["seen"] = colour, ~lost.reshape(g.size, g.size)
    m["raise"] = np.ones((g.size, g.size))              # How strongly what is lighter stands out, dot by dot.
    m["high"] = np.zeros((g.size, g.size))              # And any relief of its own, in dots of height.
    if hasattr(g, "finish"):
        g.finish(m)
    near = ndimage.distance_transform_edt(~m["on"], return_distances=False, return_indices=True)
    for k in ("colour", "dye", "metal", "rough", "raise", "high"):
        m[k] = m[k][near[0], near[1]]
    return m


def relief(m, much=.045):
    light = m["colour"].mean(-1)
    high = (ndimage.gaussian_filter(light, 1.2) - ndimage.gaussian_filter(light, 12)) * much * m["raise"] + m["high"]
    gx, gy = cv2.Sobel(high, cv2.CV_64F, 1, 0) / 8, cv2.Sobel(high, cv2.CV_64F, 0, 1) / 8
    v = W.unit(np.stack([-gx, gy, np.ones_like(gx)], -1))
    return (v * .5 + .5) * 255


def kept(path, a, how, good=False, normal=0):
    path.parent.mkdir(parents=True, exist_ok=True)
    more = [cv2.IMWRITE_JPEG_QUALITY, 92, cv2.IMWRITE_JPEG_SAMPLING_FACTOR, cv2.IMWRITE_JPEG_SAMPLING_FACTOR_444] if path.suffix == ".jpg" else [cv2.IMWRITE_PNG_COMPRESSION, 9]
    cv2.imwrite(str(path), np.clip(a, 0, 255).astype(np.uint8)[..., ::-1] if a.ndim == 3 else a, more)
    told = path.with_name(path.name + ".import")
    if not told.exists():
        at = "art/worn/%s/%s" % (path.parent.name, path.name)
        told.write_text(IMPORT[how] % at if how == "image" else IMPORT[how] % (at, "true" if good else "false", normal))


PALE = .49                   # As bright as undyed cloth may be, of 1. A healer's linen is .95, and noon in the game makes .63 as white as that.


def unbleached(m):
    """Undyed cloth that came out paler than it may be, browner. A dye isn't touched by it: that is measured against the cloth."""
    i = m["on"] & (m["dye"] > .5)
    light = float((m["colour"][i] @ [.299, .587, .114]).mean() / 255) if i.any() else 0
    if light > PALE + .01:
        m["colour"] = m["colour"] * (1 + ((PALE / light) ** np.array([.82, 1.02, 1.45]) - 1) * m["dye"][..., None])


def paint(garments, all_):
    for g in garments:
        m = baked(g, all_)
        out = W.OUT / g.name
        kept(out / "relief.jpg", relief(m), "texture", False, 1)
        unbleached(m)
        kept(out / "color.jpg", m["colour"], "texture", True)
        kept(out / "look.png", np.stack([m["dye"], m["metal"], m["rough"]], -1) * 255, "texture", True)
        for b in g.who:
            told = out / (b + "_hides.png.import")
            if not told.exists():
                told.write_text(IMPORT["image"] % ("art/worn/%s/%s_hides.png" % (g.name, b)))
        i = m["on"] & (m["dye"] > .5)
        light = float((m["colour"][i] @ [.299, .587, .114]).mean() / 255) if i.any() else 0
        (out / "about.json").write_text(json.dumps({"slot": g.slot, "light": round(light, 3), "who": g.who, "sheet": g.sheet, **({"deep": g.deep} if g.deep != 1 else {}), **({"thick": True} if g.thick else {}), **g.told}) + "\n")
        print("%s painted: seen on %.0f%% of it, slid %s" % (g.name, 100 * m["seen"][m["on"]].mean(), {v: tuple(round(float(x), 1) for x in s) for v, s in sheet(g.sheet, g.on).slid.items()}), flush=True)
