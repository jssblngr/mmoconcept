"""Lays locks of hair on a bald head and writes them out as one skinned piece.

A style (hair_styles.py) says where locks grow, which way they are combed and how
they fall. This file makes them do it: each lock walks out from the skin a step at
a time, drawn along by the comb, bent by its weight, kept off the skull, ears,
neck and clothes, and lying on the hair already beneath it. See hair_build.py.
"""
import json, struct
from pathlib import Path

import numpy as np
from scipy import ndimage

from hair_bald import *
from hair_strands import SHEET, SIZE as SHEET_SIZE

CACHE = Path("/tmp")
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
DOWN = np.array([0., -1, 0])


def read_glb(path):
    """Every primitive of a glb's first skinned mesh, welded into one set."""
    d = path.read_bytes(); n = struct.unpack("<I", d[12:16])[0]; j = json.loads(d[20:20 + n]); blob = d[28 + n:]
    kinds = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}; wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
    def get(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]
        x = np.frombuffer(blob, kinds[a["componentType"]], a["count"] * wide[a["type"]], v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(a["count"], -1).astype(float)
        return x / np.iinfo(kinds[a["componentType"]]).max if a.get("normalized") else x
    names = [j["nodes"][k]["name"] for k in j["skins"][0]["joints"]]
    P, T, J, W, K, base = [], [], [], [], [], 0
    for s, p in enumerate(j["meshes"][0]["primitives"]):
        at = p["attributes"]; q = get(at["POSITION"]); P.append(q); T.append(get(p["indices"]).astype(int).reshape(-1, 3) + base)
        J.append(get(at["JOINTS_0"]).astype(int)); W.append(get(at["WEIGHTS_0"])); K.append(np.full(len(q), s)); base += len(q)
    return np.vstack(P), np.vstack(T), np.vstack(J), np.vstack(W), names, np.concatenate(K)


class Groom:
    def __init__(self, body, seed=1):
        import bpy
        from mathutils.bvhtree import BVHTree
        self.h = h = Head(body); self.body = body
        z = np.load(CACHE / ("hair_%s_skull.npz" % body)); self.r = z["r"]
        self.size = 1.          # every head is worked at human size: see hair_head.py
        self.P, self.T, self.J, self.W, self.names, part = read_glb(OUT / (body + "_bald.glb")); self.P = h.C + (self.P - h.C) @ h.R.T / h.scale
        far = [i for i, b in enumerate(self.names) if b.startswith(("Elbow", "Hand", "Roll", "Thumb", "Index", "Middle", "Ring", "Little", "Thigh", "Shin", "Boot"))]
        arm = (self.W * np.isin(self.J, far)).sum(1) > .5
        high = self.P[:, 1] > h.C[1] - 1.0 * self.size
        self.solid_tris = self.T[~(arm[self.T].any(1)) & high[self.T].all(1)]
        self.tree = BVHTree.FromPolygons(self.P.tolist(), self.solid_tris.tolist())
        self.rng = np.random.default_rng(seed)
        self.marks = {}          # where something could be worn: "knot" and "end", for hair_places.py
        self.whole = []          # what hangs as one: from which part to which, along what line, how evenly it is carried, how freely its end swings, and how much of it rests on the head
        self.parts = []; self.close = {}          # close: which of them lie on the skin, under the rest, and whether they rise away from a bare crown
        line = np.array(h.spec["line"], float)              # az, rho all the way round
        a = np.concatenate([line[:, 0] - 360, line[:, 0], line[:, 0] + 360]); b = np.tile(line[:, 1], 3); o = np.argsort(a)
        fine = np.interp(np.arange(-540, 540.), a[o], b[o]); fine = ndimage.gaussian_filter1d(fine, 3.)
        # The Zo keep a bald crown: their hair starts again below this second line, except where a style is full.
        self.full = "crown" not in h.spec; self.top_line = lambda az: np.zeros(np.shape(az))
        if not self.full:
            c = np.array(h.spec["crown"], float); ca = np.concatenate([c[:, 0] - 360, c[:, 0], c[:, 0] + 360]); cb = np.tile(c[:, 1], 3); o2 = np.argsort(ca)
            crown_ = ndimage.gaussian_filter1d(np.interp(np.arange(-540, 540.), ca[o2], cb[o2]), 3.)
            self.top_line = lambda az: np.interp(np.mod(np.asarray(az, float) + 180, 360) - 180, np.arange(-540, 540.), crown_)
        self.line = lambda az: np.interp(np.mod(np.asarray(az, float) + 180, 360) - 180, np.arange(-540, 540.), fine)

    def grows(self, az, rho):
        """Whether hair grows here at all: 1, or 0 on a bald crown, soft between."""
        if self.full: return np.ones(np.shape(np.asarray(az) + np.asarray(rho)))
        return step(self.top_line(az) - .003, self.top_line(az) + .009, rho) * step(44, 50, np.abs(np.mod(np.asarray(az, float) + 180, 360) - 180))

    # ---- places
    def spot(self, az, rho, lift=0.):
        return self.h.solid(az, rho, sample(self.r, az, rho) + lift)

    def out(self, az, rho):
        """Straight out from the skull."""
        return normals_at(self.h, self.r, np.atleast_1d(np.asarray(az, float)), np.atleast_1d(np.asarray(rho, float)))

    def hull(self):
        """A smooth outer shape of shoulders and clothes, so hair rests on folds and does not catch in them."""
        from mathutils import Vector
        h = self.h; s = self.size; cell = .007 * s
        lo = h.C + np.array([-.30, -.72, -.26]) * s; n = np.array([86, 104, 80])
        ys = lo[1] + cell * np.arange(n[1]); az = np.arange(0, 360, 2.); a = np.radians(az)
        R = np.zeros((n[1], len(az)))
        for i, y in enumerate(ys):
            if y > h.C[1] - (.02 if self.shirted else .10) * s: continue          # on a Dwarf man a collar comes as high as his ears
            o = h.axis(np.array(y)); o[2] = min(o[2], h.C[2] + h.lean * .20 * s)
            for j, t in enumerate(a):
                d = np.array([np.sin(t), 0, -np.cos(t)]); hit = self.tree.ray_cast(Vector(o + d * .6), Vector(-d), .6)
                if hit[0] is not None: R[i, j] = .6 - hit[3]
        R = ndimage.gaussian_filter(ndimage.maximum_filter(R, (3, 3), mode=("nearest", "wrap")), (1.2, 1.5), mode=("nearest", "wrap"))
        X, Y, Z = np.meshgrid(*[lo[k] + cell * np.arange(n[k]) for k in range(3)], indexing="ij")
        ox = h.C[0]; oz = np.minimum(h.C[2] + h.lean * np.maximum(h.C[1] - Y, 0), h.C[2] + h.lean * .20 * s)
        q = np.degrees(np.arctan2(X - ox, -(Z - oz))) % 360 / 2; iy = np.broadcast_to(np.arange(n[1])[None, :, None], X.shape)
        full = np.hypot(X - ox, Z - oz) < ndimage.map_coordinates(np.concatenate([R, R[:, :1]], 1), [iy, q], order=1)
        sd = (ndimage.distance_transform_edt(~full) - ndimage.distance_transform_edt(full)) * cell
        sd = ndimage.gaussian_filter(sd, 1.6); self.hull_at = (lo, cell, n, sd, np.stack(np.gradient(sd, cell), 0))

    def near(self, p):
        """How far a point is from skin and clothes, and which way is out of them."""
        p = np.asarray(p, float); h = self.h
        if not hasattr(self, "hull_at"): self.hull()
        lo, cell, n, sd, grad = self.hull_at
        i = np.clip((p - lo) / cell, 0, n - 1.001)[:, None]
        body = ndimage.map_coordinates(sd, i, order=1)[0]; bn = np.array([ndimage.map_coordinates(g, i, order=1)[0] for g in grad])
        az, rho, rad = h.flat(p); best, nn = body, bn
        if rho < self.head_to - .02:
            skull = float(rad - sample(self.r, az, rho)); c = p - (h.C if p[1] > h.C[1] else h.axis(np.array(p[1])))
            if skull < best: best, nn = skull, unit(c)
        if self.over_ears and "ear" in h.spec:
            for c, ax, rr in self.lugs():
                q = ax @ (p - c) / rr; k = np.linalg.norm(q); d = (k - 1) * rr.min() * 1.1
                if d < best: best, nn = d, unit(ax.T @ (q / rr))
        return best, unit(nn), None

    over_ears = True
    head_to = DEEP                     # how far down the head's own map is good for: the painted collar is in it too
    shirted = False                    # laid over a shirt and not the painted cloak: hair_shirt.py

    def lugs(self):
        """The ears as two smooth pebbles."""
        if not hasattr(self, "_lugs"):
            self._lugs = []; az, rho, size, spread, tip = self.h.spec["ear"]
            for side in (1, -1):
                o = self.out(side * (az + 3), rho)[0]; c = self.spot(side * (az + 3), rho, .005 * size)
                down = unit(DOWN - (DOWN @ o) * o); self._lugs.append((c, np.stack([np.cross(o, down), down, o]), np.array([.018, .034, .013 * spread]) * size))
        return self._lugs

    def comb(self, az, rho, daz, drho):
        """A direction along the skull: daz to the side (metres), drho down."""
        e = .004; k = 57.3 / .08
        a = self.spot(az, rho); s = unit(self.spot(az + e * k, rho) - a) * daz + unit(self.spot(az, rho + e) - a) * drho
        return unit(s)

    # ---- walking a lock out
    def walk(self, az, rho, start, length, steps=26, lift=.002, clear=lambda s: .004, weight=9., stiff=1., pull=None, relax=5, gather=0.):
        """start: first direction. pull(p, s, d): where the comb draws it, any length.
        weight: how fast it bends down. clear(s): how much hair lies beneath, s metres along."""
        p = self.spot(az, rho, lift); d = unit(np.asarray(start, float)); pts = [p]; ds = length / steps
        for i in range(steps):
            s = i * ds
            want = d * stiff + DOWN * weight * ds
            if gather:
                # Hair clings to hair: it draws in under the widest of the head.
                c = self.h.axis(np.array(min(p[1], self.h.C[1]))); c = (p - c) * [1, 0, 1]; q0 = np.linalg.norm(c)
                want = want - c / max(q0, 1e-6) * gather * ds * step(self.h.C[1] - .02, self.h.C[1] - .07, p[1]) * step(.07, .12, q0)
            if pull is not None:
                want = want + np.asarray(pull(p, s, d)) * ds
            q = p + unit(want) * ds
            for _ in range(2):
                gap, n, _q = self.near(q); need = min(clear(s), lift + s * .9 + .001)
                if gap < need: q = q + n * (need - gap)
            step_ = q - p; q = p + unit(step_) * ds
            d = unit(q - p); p = q; pts.append(p)
        pts = np.array(pts)
        for _ in range(relax):
            m = pts.copy(); m[1:-1] = (pts[:-2] + 2 * pts[1:-1] + pts[2:]) / 4; pts = m
            for i in range(2, len(pts)):
                gap, n, _q = self.near(pts[i]); need = min(clear(i * ds), lift + i * ds * .9 + .001)
                if gap < need: pts[i] += n * (need - gap)
        return pts

    def facing(self, pts):
        """Which way a lock's flat side looks along its length."""
        out = []
        for p in pts:
            gap, n, q = self.near(p); c = p - self.h.axis(np.array(min(p[1], self.h.C[1])))
            if p[1] > self.h.C[1]: c = p - self.h.C
            w = np.clip(1 - gap / .06, .10, .9); out.append(unit(n * w + unit(c) * (1 - w)))
        return unit(ndimage.gaussian_filter1d(np.array(out), 2.5, axis=0, mode="nearest"))

    def spread(self, pts, L, segs, wave=None, early=0.):
        """Where to put a lock's few points: closer together where it bends."""
        if len(pts) < 4: return np.linspace(0, 1, segs + 1)
        d = unit(np.diff(pts, axis=0)); turn = np.arccos(np.clip((d[1:] * d[:-1]).sum(1), -1, 1))
        turn = ndimage.gaussian_filter1d(np.concatenate([[turn[0]], turn, [turn[-1]]]), 1.0)
        need = np.sqrt(turn) + .32 * np.sqrt(turn).mean() + 1e-3
        if early: need = need * (1 + early * (1 - step(.02 * self.size, .15 * self.size, L)))
        if wave: need = np.full(len(pts), 1.)
        c = np.concatenate([[0], np.cumsum((need[1:] + need[:-1]) / 2 * np.diff(L))]); c /= c[-1]
        return np.interp(np.linspace(0, 1, segs + 1), c, L / L[-1])

    # ---- shapes
    def lock(self, pts, width, strip="lock0", segs=6, shade=1., bulge=.11, wide=3, roll=0., taper=None, cover=(0., 1.), sway=0., wave=None, flip=None, normal=None, tone=0.):
        """One card of hair along a path. wave: (size m, length m, start, how round 0..1)."""
        L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]); total = L[-1]
        face = self.facing(pts) if normal is None else normal
        t = self.spread(pts, L, segs, wave); at = t * total
        C = np.stack([np.interp(at, L, pts[:, k]) for k in range(3)], 1); N = unit(np.stack([np.interp(at, L, face[:, k]) for k in range(3)], 1))
        D = np.gradient(C, axis=0); D = unit(D); B = unit(np.cross(D, N)); N = unit(np.cross(B, D))
        if wave:
            size, long_, ph, round_ = wave; k = at / long_ * 2 * np.pi + ph; grow = np.clip(at / (long_ * .6), 0, 1)
            C = C + B * (np.sin(k) * size * grow)[:, None] + N * ((np.cos(k) * .5 + .5) * size * round_ * grow)[:, None]
            D = unit(np.gradient(C, axis=0)); B = unit(np.cross(D, N)); N = unit(np.cross(B, D))
        if roll:
            r = np.asarray(roll) * np.ones(segs + 1); B, N = B * np.cos(r)[:, None] + N * np.sin(r)[:, None], N * np.cos(r)[:, None] - B * np.sin(r)[:, None]
        w = width * (np.ones(segs + 1) if taper is None else np.interp(t, *taper))
        x, y, pw, ph_ = SHEET[strip]; m = 1.
        flip = self.rng.random() < .5 if flip is None else flip
        V, U, Q, S = [], [], [], []
        across = np.linspace(-1, 1, wide)
        for i in range(segs + 1):
            for a in across:
                # Flush with the skin where it grows, so the next lock up can lie over it.
                V.append(C[i] + B[i] * a * w[i] / 2 + N[i] * ((1 - a * a) * bulge * w[i] * min(t[i] / .22, 1.) - .0012 * (t[i] == 0)))
                U.append(((x + m + (pw - 2 * m) * ((-a if flip else a) * .5 + .5)) / SHEET_SIZE, (y + m + (ph_ - 2 * m) * (cover[0] + (cover[1] - cover[0]) * t[i])) / SHEET_SIZE))
                Q.append(unit(N[i] + B[i] * a * .55)); S.append(t[i])
        T = []
        for i in range(segs):
            for k in range(wide - 1):
                a = i * wide + k; b = a + 1; c = a + wide; d = c + 1
                T += [[a, c, b], [b, c, d]] if (i + k) % 2 else [[a, c, d], [a, d, b]]
        self.add(V, T, Q, U, shade=np.full(len(V), shade), sway=np.array(S) ** 1.5 * sway, tone=tone)

    # ---- the outer form
    RA, RR = 180, 200           # its map: every 2 degrees, every 4 mm (on a human head)

    def form(self, lift=.010, cling=.22, clear=.010, ears=True, smooth=1.6, snug=False):
        """The shape the hair makes as a whole. lift: how far it stands off the skull, a number or
        lift(az, rho) with rho as on a human head. Under the ears it hangs plumb, drawing in by
        cling, until it meets the shoulders, and lies on them clear of the cloth. snug: it keeps to the
        hollow of the nape, as hair does that is drawn up from it."""
        if not hasattr(self, "hull_at"): self.hull()
        h, s = self.h, self.size
        az = -180 + 2. * np.arange(self.RA); rho = (np.arange(self.RR) + .5) * .004
        A, R = np.meshgrid(az, rho)
        skull = np.full(A.shape, 0.); ok = R * s < self.head_to - .012; skull[ok] = sample(self.r, A[ok], R[ok] * s)
        neck = sample(self.r, az, np.full(len(az), .235 * s)); skull = np.where(R > .235, neck, skull)
        # Shoulders and clothes, from the smooth hull, looking out from the neck.
        lo, cell, n, sd, _ = self.hull_at; reach = np.arange(.02, .34, .004) * s
        o, d = h.ray(A, np.maximum(R * s, TURN + 1e-6)); cloth = np.zeros(A.shape)
        for q in reach:
            i = np.clip((o + d * q - lo) / cell, 0, n - 1.001); inside = ndimage.map_coordinates(sd, [i[..., 0], i[..., 1], i[..., 2]], order=1) < 0
            cloth = np.where(inside & (R > .19), q, cloth)
        if clear < 0 or snug: cloth = np.zeros(A.shape); clear = 0.          # short hair takes no notice of the clothes, nor what is drawn up
        else: cloth = np.maximum(cloth, self.folds() - clear * s + .013 * s)
        if ears and "ear" in h.spec:
            e = h.spec["ear"]
            for side in (1, -1):
                q = np.hypot((A - side * (e[0] + 5)) / 57.3 * .08 * s / (.021 * e[2] * s), (R * s - e[1]) / (.036 * e[2] * s)); bump = .017 * e[2] * e[3] * s * np.clip(1.25 - q, 0, 1) ** .7
                skull = np.maximum(skull, skull + bump)
        up = lift(A, R) if callable(lift) else np.full(A.shape, lift)
        base = np.maximum(skull + up * s, cloth + clear * s * (cloth > 0))
        E = base.copy()
        for i in range(1, self.RR):
            if rho[i] <= TURN: continue
            fall = E[i - 1] + .004 * s * (h.lean * np.cos(np.radians(az)) - cling)
            E[i] = np.maximum(base[i], fall)
        pad = lambda m: np.concatenate([m[:, -12:], m, m[:, :12]], 1)
        soft = ndimage.gaussian_filter(pad(E), (smooth, smooth * 1.4), mode="nearest")[:, 12:-12]
        low = R > .10; E = np.where(low, np.maximum(soft, ndimage.gaussian_filter(pad(base), (1., 1.4), mode="nearest")[:, 12:-12]), soft)
        # No hard bend where it meets the shoulders.
        ease = ndimage.gaussian_filter(np.pad(pad(E), ((0, 20), (0, 0)), mode="edge"), (8., 2.), mode="nearest")[:-20, 12:-12]
        k = step(.13, .18, R) * (not snug); E = E * (1 - k) + np.maximum(E, ease) * k
        E[0] = E[0].mean(); self.E, self.base = E, base
        return self

    def folds(self):
        """How far out the real clothes reach at each place on the form's map, widened a little, so a
        cape's edge never shows through between two bends of the hair lying over it."""
        if not hasattr(self, "_folds"):
            from mathutils import Vector
            az = -180 + 2. * np.arange(self.RA); rho = (np.arange(self.RR) + .5) * .004; F = np.zeros((self.RR, self.RA))
            for i in np.where((rho > .20) & (rho < .72))[0][::2]:
                o, d = self.h.ray(az, np.full(len(az), rho[i] * self.size))
                for j in range(self.RA):
                    hit = self.tree.ray_cast(Vector(o[j] + d[j] * .34), Vector(-d[j]), .34)
                    if hit[0] is not None: F[i, j] = .34 - hit[3]
            F = ndimage.maximum_filter(F, (13, 5), mode=("nearest", "wrap")); self._folds = np.where(F > .30, 0, ndimage.gaussian_filter(F, (1.5, 1.5), mode=("nearest", "wrap")))
        return self._folds

    def at(self, az, rho, off=0.):
        """Points on the form, off metres outside it. rho as on this head."""
        az, rho, off = np.broadcast_arrays(np.asarray(az, float), np.asarray(rho, float), np.asarray(off, float))
        j = np.mod((az + 180) / 2., self.RA); i = np.clip(rho / self.size / .004 - .5, 0, self.RR - 1.001)
        e = np.concatenate([self.E, self.E[:, :1]], 1); r = ndimage.map_coordinates(e, [i.ravel(), j.ravel()], order=1).reshape(az.shape)
        return self.h.solid(az, rho, r + off)

    def frame(self, az, rho):
        """On the form: the point, straight out, sideways round the head, and down along the fall."""
        s = self.size; da = .006 * s / np.maximum(.08 * np.minimum(rho / (.05 * s), 1.), .004) * 57.3 / 1.; da = np.minimum(da, 40.); dr = .005 * s
        P = self.at(az, rho); Pa = self.at(az + da, rho) - self.at(az - da, rho); Pr = self.at(az, rho + dr) - self.at(az, np.maximum(rho - dr, 1e-5))
        N = unit(np.cross(Pr, Pa)); c = P - np.where((rho < TURN)[..., None], self.h.C, self.h.axis(P[..., 1]))
        N = N * np.sign((N * c).sum(-1, keepdims=True) + 1e-12); return P, N

    def comb_out(self, az, rho, go, length, steps=30, keep=.72, first=None):
        """Draw locks along the form. go(p, az, rho, s, N) gives the way each is combed (any length,
        in space); keep is how much of its last direction a lock holds to. All locks at once."""
        az = np.array(az, float); rho = np.array(rho, float); length = np.broadcast_to(np.asarray(length, float), az.shape); ds = length / steps
        P, N = self.frame(az, rho); path = [(az, rho)]; last = None
        for k in range(steps):
            w = np.asarray(go(P, az, rho, ds * k, N), float); w = unit(w - (w * N).sum(-1, keepdims=True) * N)
            v = w if last is None else unit(last * keep + w * (1 - keep)); v = unit(v - (v * N).sum(-1, keepdims=True) * N)
            q = P + v * ds[:, None]
            for _ in range(2):        # back onto the form, keeping the step's length
                a, r, _r = self.h.flat(q); r = np.clip(r, 1e-4, .78 * self.size); Q = self.at(a, r); q = P + unit(Q - P) * ds[:, None]
            a, r, _r = self.h.flat(q); r = np.clip(r, 1e-4, .78 * self.size); Q, N2 = self.frame(a, r); last = unit(Q - P); P, N = Q, N2; az, rho = a, r; path.append((az, rho))
        return np.array([[p[0], p[1]] for p in path]).transpose(2, 0, 1)      # lock, step, (az, rho)

    def again(self, n):
        """Something that depends on where the hair lies: how often a lock bends, whether a curl is left out. What is laid
        twice has to come out with the same corners, so the second time (hair_shirt.py) this gives the first time's answer."""
        self.said = getattr(self, "said", []) + [n]; return n

    def layer(self, paths, width, strips, off=0., segs=7, wide=3, tilt=.085, shade=1., bulge=.02, sway=1., taper=None, emerge=.030, odds=None, cover=(0., 1.), loose=0., lifts=None, early=.8, levels=None, along=None, rim=None, meet=0., hold=None, crown=None, least=0., brow=72, beside=None, every=.043, widest=.076, seam=False, root=.0012, front=False, leave=None):
        """Cards along combed paths. off: how far outside (or, negative, inside) the form this ring lies.
        tilt lays each card's one edge over its neighbour, like tiles, so they never cut through.
        every: no longer than this between two bends, over the head. root: how far off the skin it begins: .0012 is
        under the close dark layer, out of which it then comes. front: hold is for the brow alone.
        leave: how fast it may come down over the face from the hairline, for what it has run, in its first three centimetres. seam: it grows along the middle of
        the head, and begins on that line."""
        s = self.size
        # Every lock of a ring bends at the same places, so neighbours stay clear of each other.
        needs = []
        for path in paths:
            C = self.at(path[:, 0], path[:, 1]); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]); needs.append(self.spread(C, L, 40, early=early))
        shared = np.interp(np.linspace(0, 1, segs + 1), np.linspace(0, 1, 41), np.mean(needs, 0))
        spans = None
        if beside is not None:
            # No narrower than it takes to reach the next lock on either side (beside: which those are), where they spread apart.
            even = np.linspace(0, 1, 24); pts = np.array([[np.interp(even, L / L[-1], C[:, c]) for c in range(3)] for C, L in ((C, np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))])) for C in (self.at(p[:, 0], p[:, 1]) for p in paths))]).transpose(0, 2, 1)
            near = np.linalg.norm(pts[:, None, :, None] - pts[None, :, None, :], axis=-1).min(3); near[np.arange(len(pts)), np.arange(len(pts))] = 9
            far = np.array([max((near[k, q] for q in qs), key=np.max) if qs else 0 * even for k, qs in enumerate(beside)]); spans = np.clip(ndimage.gaussian_filter1d(far, 1.5, axis=1, mode="nearest") * 1.12, 0, widest * s)
        if meet:
            # Each card as wide as the gap to its neighbours needs, all along: no scalp between.
            even = np.linspace(0, 1, 24); pts = []
            for path in paths:
                C = self.at(path[:, 0], path[:, 1]); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]); pts.append(np.stack([np.interp(even, L / L[-1], C[:, c]) for c in range(3)], 1))
            pts = np.array(pts); near = np.linalg.norm(pts[:, None, :, None] - pts[None, :, None, :], axis=-1).min(3)      # lock, other, along
            near[np.arange(len(pts)), np.arange(len(pts))] = 9; two = np.sort(near, 1)[:, :2].mean(1) if len(pts) > 2 else np.full((len(pts), 24), .03 * s)
            top = .062
            if len(pts) > 4 and self.full:        # where hair parts to its tie, the next one round is not the nearest: reach it
                row = np.arange(len(pts)); far = np.maximum(*[np.where(near[row, (row + q) % len(pts)] < .070 * s, near[row, (row + q) % len(pts)], 0) for q in (1, -1)])
                two = np.where(far > two * 1.45, two + (far - two) * step(.10, .30, even)[None], two); top = .074
            spans = np.clip(ndimage.gaussian_filter1d(two, 2., axis=1, mode="nearest") * meet, .012 * s, top * s)
        for k, path in enumerate(paths):
            C = self.at(path[:, 0], path[:, 1]); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]); total = L[-1]
            pick_ = lambda v: v[k] if isinstance(v, (list, np.ndarray)) else v
            w0 = pick_(width) * s; t = shared
            if levels is not None:
                # The same bends for every ring: where the lock crosses each level (rho, unless along says).
                v = np.maximum.accumulate(path[:, 1] / s if along is None else along(path[:, 0], path[:, 1] / s)); v = v + np.arange(len(v)) * 1e-7
                lv = [q for q in levels if v[0] + .006 < q < v[-1] - .012]; t = np.concatenate([[0], np.interp(lv, v, L / total), [1]])
                # A lock that runs round the head crosses few levels: bend it often enough all the same.
                t = np.concatenate([np.linspace(p_, q_, max(int(np.ceil((q_ - p_) * total / (every * s))) if p_ * total < .20 * s else 1, 1), endpoint=False) for p_, q_ in zip(t[:-1], t[1:])] + [[1]])
            n_ = self.again(len(t)); t = t if n_ == len(t) else np.interp(np.linspace(0, 1, n_), np.linspace(0, 1, len(t)), t); segs = len(t) - 1; az = np.interp(t * total, L, np.degrees(np.unwrap(np.radians(path[:, 0])))); rho = np.interp(t * total, L, path[:, 1])
            C, N = self.frame(az, rho); D = unit(np.gradient(C, axis=0)); B = unit(np.cross(D, N)); w = w0 * (np.ones(segs + 1) if taper is None else np.interp(t, *taper))
            if spans is not None: w = np.maximum(w, np.interp(t, even, spans[k]) * step(.85, .55, t)) if beside is not None else np.interp(t, even, spans[k])
            if least: w = w + (least - w).clip(0) * step(.150 * s, .260 * s, rho)          # an under layer spreads as it falls, to close the gaps in the one above
            strip = self.rng.choice(strips, p=odds); x, y, pw, ph_ = SHEET[strip]; flip = self.rng.random() < .5; o = pick_(off) * s
            # Long flat steps cut the corner of a round head: push the bends out to meet it.
            chord = np.zeros(segs + 1); seg = np.linalg.norm(np.diff(C, axis=0), axis=1); turn = np.linalg.norm(np.diff(N, axis=0), axis=1) * np.sign(((np.diff(N, axis=0)) * np.diff(C, axis=0)).sum(1))
            sag = seg * turn / 8; chord[:-1] += sag * .5; chord[1:] += sag * .5; C = C + N * chord[:, None]
            sk = self.h.solid(az, np.minimum(rho, DEEP - .003), sample(self.r, az, np.minimum(rho, DEEP - .003))); deep = np.linalg.norm(C - sk, axis=1)
            rise = step(0, emerge * s, t * total); low = pick_(root) * s; o_ = -deep + low + (o + deep + (.0012 * s - low)) * rise
            if lifts is not None: o_ = o_ + np.array([lifts(q * total / s) for q in t]) * s
            curl = self.rng.normal(0, 1) * loose * s
            V, U, Q, S, T = [], [], [], [], []
            for i in range(segs + 1):
                for a in np.linspace(-1, 1, wide):
                    e = C[i] + B[i] * a * w[i] / 2
                    if seam and i < 2: z_ = unit(np.cross(N[i], [1., 0, 0])); e = e * (i * .5) + (C[i] + z_ * np.sign(z_ @ B[i]) * a * max(w[i], .030 * s) / 2) * (1 - i * .5)
                    ea, er, _ = self.h.flat(e)
                    if rim is not None and i == 0:      # begin along the hairline, not square across it
                        er = float(np.clip(self.line(ea) - rim * s, er - .022 * s, er + .022 * s))
                    if leave is not None and t[i] * total < .034 * s:          # narrower, until it does
                        for f in (1., .9, .8, .7, .6, .5, .42):
                            ea, er, _ = self.h.flat(C[i] + (e - C[i]) * f)
                            if er <= self.line(ea) - .0015 * s + leave * t[i] * total and (self.full or er >= float(self.top_line(ea)) * s - .001 * s): break
                    if crown is not None and i == 0 and not self.full:      # or along the edge of a bald crown
                        er = float(np.clip((float(self.top_line(ea)) + crown) * s, er - .030 * s, er + .030 * s))
                    if hold is not None and abs(ea) < brow:      # drawn-back hair never strays over the brow, or the ear
                        er = float(min(er, (self.line(ea) if abs(ea) < 72 else min(self.line(ea + q) for q in (-7, 0, 7))) - hold * s))
                    elif hold is not None and not front: er = float(min(er, max(self.line(ea) - hold * s, rho[i])))          # nor, at the nape, hangs below where it grows
                    p = self.at(ea, er) + N[i] * chord[i] if rho[i] > .012 * s else e
                    V.append(p + N[i] * (o_[i] + (pick_(tilt) * a * w[i] / 2 + (1 - a * a) * bulge * w[i]) * rise[i] + curl * t[i] ** 2))
                    U.append(((x + 1 + (pw - 2) * ((-a if flip else a) * .5 + .5)) / SHEET_SIZE, (y + 1 + (ph_ - 2) * (cover[0] + (cover[1] - cover[0]) * t[i])) / SHEET_SIZE)); Q.append(unit(N[i] + B[i] * a * .45)); S.append(t[i])
            for i in range(segs):
                for c in range(wide - 1):
                    a = i * wide + c; b = a + 1; q = a + wide; d = q + 1; T += [[a, q, b], [b, q, d]] if (i + c) % 2 else [[a, q, d], [a, d, b]]
            self.add(V, T, Q, U, shade=np.full(len(V), pick_(shade)), sway=np.array(S) ** 1.5 * sway)

    def tube(self, pts, radius, strip="loc", sides=6, segs=8, shade=1., every=None, squash=1., sway=0., mask=0., normal=None, begin=0., even=True, fine=None):
        """A rope of hair, or a tie round one. The picture faces out along the rope's front and is
        mirrored on its back. every: metres of rope one picture covers. radius: a number, or (ts, values)."""
        L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]); total = L[-1]
        face = self.facing(pts) if normal is None else np.broadcast_to(normal, pts.shape)
        t = np.linspace(0, 1, segs + 1) if even else self.spread(pts, L, segs)
        if fine is not None: t = np.array(fine); segs = len(t) - 1
        at = t * total
        C = np.stack([np.interp(at, L, pts[:, k]) for k in range(3)], 1); N = np.stack([np.interp(at, L, face[:, k]) for k in range(3)], 1)
        D = unit(np.gradient(C, axis=0)); B = unit(np.cross(D, N)); N = unit(np.cross(B, D))
        rad = radius * np.ones(segs + 1) if np.isscalar(radius) else np.interp(t, *radius)
        x, y, pw, ph_ = SHEET[strip]; v = begin + at / (every or total); x, pw = (x + 5, pw - 10) if strip == "cord" else (x, pw)          # seen small, the cloth beside it on the sheet would show along its underside
        V, U, Q, S, T = [], [], [], [], []
        def around(i, vv):
            for k in range(sides + 1):
                an = 2 * np.pi * k / sides; q = -B[i] * np.cos(an) + N[i] * np.sin(an) * squash
                V.append(C[i] + q * rad[i]); Q.append(unit(-B[i] * np.cos(an) + N[i] * np.sin(an))); S.append(t[i])
                U.append(((x + 1 + (pw - 2) * (1 - abs(2 * k / sides - 1))) / SHEET_SIZE, (y + 1 + (ph_ - 2) * vv) / SHEET_SIZE))
        for i in range(segs):
            v0 = v[i] % 1; v1 = v0 + v[i + 1] - v[i]
            if v1 > 1.0001:                      # the picture ran out: start it again, whole leaves at a time
                back = min(np.ceil((v1 - 1) * 9) / 9, v0); v0 -= back; v1 -= back; v1 = min(v1, 1.)
            n = len(V); around(i, v0); around(i + 1, v1)
            for k in range(sides):
                a = n + k; c = a + sides + 1; T += [[a, c, c + 1], [a, c + 1, a + 1]]
        self.add(V, T, Q, U, shade=np.full(len(V), shade), sway=np.array(S) ** 1.5 * sway, mask=mask)
        return C, N, B, D

    def cap(self, tile="shade", lift=.0024, shade=.8, fade=.010, inset=.0, cols=27, rows=8, patch=.070, region=None, top=None, crown=None):
        """A close skin of hair over the whole scalp, faded out along the hairline.
        region(az, rho) can take some of it away again."""
        V, U, Q, F, T = [], [], [], [], []
        x, y, pw, ph_ = SHEET[tile]; cols = -(-cols // 6) * 6
        # Not to the very edge of the picture: seen small, its neighbours on the sheet would show there as lines.
        x, y, pw, ph_ = x + pw * .05, y + ph_ * .05, pw * .90, ph_ * .90
        def quad(corners, uv, keep):
            n = len(V)
            for (a, r), q in zip(corners, uv):
                V.append(self.spot(a, r, lift)); Q.append(self.out(a, r)[0]); U.append(((x + .5 + (pw - 1) * q[0]) / SHEET_SIZE, (y + .5 + (ph_ - 1) * q[1]) / SHEET_SIZE)); F.append(keep(a, r))
            T.extend([[n, n + 1, n + 2], [n, n + 2, n + 3]])
        first = .042 if top is None else top
        def keep(a, r):
            edge = self.line(a) - inset - r; f = np.clip(edge / fade, 0, 1)
            if not self.full: b = abs((a + 180) % 360 - 180); f *= np.clip((r - float(self.top_line(a))) / (fade * 1.5), 0, 1) * np.clip((b - 46.) / 7., 0, 1)
            return f if region is None else f * region(a, r)
        # Over the crown: one flat patch. Down the sides: sheets that meet at their edges.
        k = cols if self.full else 0
        for i in range(k):
            a0, a1 = -180 + 360 * i / k, -180 + 360 * (i + 1) / k
            f = lambda a, r: (.5 + .5 * np.sin(np.radians(a)) * r / first, .5 - .5 * np.cos(np.radians(a)) * r / first)
            quad([(a0, first * .5), (a0, first), (a1, first), (a1, first * .5)], [f(a0, first * .5), f(a0, first), f(a1, first), f(a1, first * .5)], keep)
            n = len(V); V.extend([self.spot(0., 1e-4, lift), self.spot(a0, first * .5, lift), self.spot(a1, first * .5, lift)]); Q.extend([self.out(0., 1e-3)[0], self.out(a0, first * .5)[0], self.out(a1, first * .5)[0]])
            U.extend([((x + pw * q[0]) / SHEET_SIZE, (y + ph_ * q[1]) / SHEET_SIZE) for q in (f(0, 0), f(a0, first * .5), f(a1, first * .5))]); F.extend([keep(0, 0), keep(a0, first * .5), keep(a1, first * .5)]); T.append([n, n + 1, n + 2])
        for i in range(cols):
            a0, a1 = (-180 + 360 * i / cols, -180 + 360 * (i + 1) / cols) if self.full else (46 + 268 * i / cols, 46 + 268 * (i + 1) / cols)
            t_ = (first, first) if self.full else (float(self.top_line(a0)), float(self.top_line(a1)))
            per = 3; u0, u1 = (1 - abs(q / per % 2 - 1) for q in (i, i + 1))          # there and back
            e0, e1 = self.line(a0) - inset, self.line(a1) - inset
            for j in range(rows):
                t0, t1 = j / rows, (j + 1) / rows
                r = lambda e, t, f: f + (max(e, f + .001) - f) * t
                q = [(a0, r(e0, t0, t_[0])), (a0, r(e0, t1, t_[0])), (a1, r(e1, t1, t_[1])), (a1, r(e1, t0, t_[1]))]
                mid = first + (max((e0 + e1) / 2, first + .001) - first) * (t0 + t1) / 2
                # Every other sheet is the other way up, so that no line shows where two of them meet.
                n_ = int(np.floor((mid - first) / patch)); base = n_ * patch + first
                uv = [(u, v if n_ % 2 == 0 else 1 - v) for u, v in ((u, np.clip((rr - base) / patch, 0, 1)) for u, (_, rr) in zip((u0, u0, u1, u1), q))]
                f = [keep(a, b) for a, b in q]
                if max(f) <= 0: continue
                quad(q, uv, keep)
        self.add(V, T, Q, U, shade=np.full(len(V), shade), fade=np.array(F), sway=np.zeros(len(V))); self.close[len(self.parts) - 1] = tile == "shade"

    def shell(self, line, tile, off=0., shade=.9, cols=30, rows=11, patch=.088, bumps=.0035, skip=None):
        """A closed, slightly uneven body of hair, for hair that stands away from the head."""
        s = self.size; x, y, pw, ph_ = SHEET[tile]; V, U, Q, S, T = [], [], [], [], []; seed = self.rng.uniform(0, 6.3, 6)
        def swell(a, r):
            q = self.h.solid(np.array(a), np.array(r * s), np.array(.09 * s)) - self.h.C; q = q / s
            return np.sin(q[0] * 150 + seed[0] + 2 * np.sin(q[1] * 70 + seed[3])) * np.sin(q[1] * 140 + seed[1] + 2 * np.sin(q[2] * 80 + seed[4])) * np.sin(q[2] * 145 + seed[2] + 2 * np.sin(q[0] * 75 + seed[5]))
        fold = lambda c: abs((c / patch + 1) % 2 - 1)
        def corner(a, r):
            P, N = self.frame(np.array([a]), np.array([max(r, .002) * s])); b = swell(a, r); return P[0] + N[0] * (off + bumps * b) * s, N[0], b
        for i in range(cols):
            a0, a1 = -180 + 360 * i / cols, -180 + 360 * (i + 1) / cols
            if skip is not None and skip((a0 + a1) / 2): continue
            for j in range(rows):
                cs = [(a0, line(a0) * j / rows), (a0, line(a0) * (j + 1) / rows), (a1, line(a1) * (j + 1) / rows), (a1, line(a1) * j / rows)]; n = len(V)
                # Laid flat on the crown, wrapped round the sides, mirrored so it always meets itself.
                for a, r in cs:
                    p, q, b = corner(a, r); V.append(p); Q.append(q); S.append(shade * (1 + .22 * b)); m = (r > .055)
                    top = (sum(c[1] for c in cs) / 4) <= .090
                    g_ = (np.sin(np.radians(a)) * r, np.cos(np.radians(a)) * r) if top else (np.radians(a) * .095, r)
                    U.append(((x + 1 + (pw - 2) * fold(g_[0])) / SHEET_SIZE, (y + 1 + (ph_ - 2) * fold(g_[1] * 2)) / SHEET_SIZE))
                T.extend([[n, n + 1, n + 2], [n, n + 2, n + 3]])
        self.add(V, T, Q, U, shade=np.array(S), sway=np.zeros(len(V)))

    def edging(self, deep=.020, lift=.0024, shade=.95, span=.062, where=None, cols=48, start=.0):
        """Fine hairs along the hairline, sparse on the skin and thick where the hair begins."""
        x, y, pw, ph_ = SHEET["fringe"]; V, U, Q, F, T = [], [], [], [], []
        run = 0.
        for i in range(cols):
            a0, a1 = -180 + 360 * i / cols, -180 + 360 * (i + 1) / cols; m = (a0 + a1) / 2
            r0, r1 = self.line(a0) + .003, self.line(a1) + .003
            p0, p1 = self.spot(a0, r0), self.spot(a1, r1); long_ = np.linalg.norm(p1 - p0)
            u0 = run % 1; u1 = u0 + long_ / span; run += long_ / span
            if u1 > 1: u0, u1, run = 0., long_ / span, long_ / span
            if (where is not None and not where(m)) or (not self.full and (abs(m) < 48 or self.line(m) < float(self.top_line(m)) + .014)): continue
            n = len(V)
            for a, r, u in ((a0, r0, u0), (a1, r1, u1)):
                for v in (0., .5, 1.):
                    rr = max(r - deep * v, .01); V.append(self.spot(a, rr, lift + .0014 * v)); Q.append(self.out(a, rr)[0])
                    U.append(((x + 1 + (pw - 2) * u) / SHEET_SIZE, (y + 1 + (ph_ - 2) * (start + (1 - start) * v)) / SHEET_SIZE))
            for k in range(2): T += [[n + k, n + k + 1, n + k + 4], [n + k, n + k + 4, n + k + 3]]
        if not self.full:
            # And round the bald crown: along its rim, and down the front where the hair begins.
            across = deep / .08 * 57.3; rims = []
            for sd in (1, -1):
                a = np.linspace(47 if self.line(48.) > float(self.top_line(48.)) else 55, 181, 20) * sd; t = self.top_line(a); rims += [(((p, u - .004), (p, u + deep * 1.2)), ((q, v - .004), (q, v + deep * 1.2))) for p, q, u, v in zip(a[:-1], a[1:], t[:-1], t[1:])]
                ys = np.linspace(float(self.top_line(48.)) + .002, float(self.line(48.)) - .002, 5) if self.line(48.) - float(self.top_line(48.)) > .02 else []; rims += [(((sd * 45.5, u), (sd * (45.5 + across), u + .004)), ((sd * 45.5, v), (sd * (45.5 + across), v + .004))) for u, v in zip(ys[:-1], ys[1:])]
            for (p0, p1), (q0, q1) in rims:
                long_ = np.linalg.norm(self.spot(*p0) - self.spot(*q0)); u0 = run % 1; u1 = u0 + long_ / span; run += long_ / span
                if u1 > 1: u0, u1, run = 0., long_ / span, long_ / span
                n = len(V)
                for b, e, u in ((p0, p1, u0), (q0, q1, u1)):
                    for v in (0., .5, 1.):
                        a, rr = b[0] + (e[0] - b[0]) * v, b[1] + (e[1] - b[1]) * v; V.append(self.spot(a, rr, lift + .0014 * v)); Q.append(self.out(a, rr)[0]); U.append(((x + 1 + (pw - 2) * u) / SHEET_SIZE, (y + 1 + (ph_ - 2) * (start + (1 - start) * v)) / SHEET_SIZE))
                for k in range(2): T += [[n + k, n + k + 1, n + k + 4], [n + k, n + k + 4, n + k + 3]]
        self.add(V, T, Q, U, shade=np.full(len(V), shade), sway=np.zeros(len(V))); self.close[len(self.parts) - 1] = True

    def rim(self):
        """Along a Zo's bald crown, one side after the other: from the nape's middle forward, then down
        the front to the hairline. Each point flat (disc), and which way the bare skin lies."""
        if not hasattr(self, "_rim"):
            self._rim = []
            for sd in (1, -1):
                front = next(a for a in np.arange(47., 80, .5) if self.line(a) - float(self.top_line(a)) > .006)
                az = np.arange(182., front - .1, -2.); at = [(a, float(self.top_line(a))) for a in az] + [(front, q) for q in np.arange(float(self.top_line(front)), self.line(front) + .004, .005)][1:]
                p = np.array([disc(sd * a, q) for a, q in at]).reshape(-1, 2); t = np.linspace(0, 1, len(p)); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]); u = np.arange(0, L[-1], .009)
                p = ndimage.gaussian_filter1d(np.stack([np.interp(u, L, p[:, k]) for k in (0, 1)], 1), 1., axis=0, mode="nearest"); d = unit(np.gradient(p, axis=0)); out = np.stack([-d[:, 1], d[:, 0]], 1) * sd
                inside = disc(sd * 100., float(self.top_line(100.)) - .02); i = np.argmin(np.linalg.norm(p - inside, axis=1)); out *= np.sign(out[i] @ (inside - p[i])); self._rim.append((p, out))
        return self._rim

    def stubble(self, shade=.92):
        """The hair thins out on to a bare crown: a band of short hairs, thick at the rim and then fewer and fewer."""
        x, y, pw, ph_ = SHEET["crop"]; rng = np.random.default_rng(3)
        for p, out in self.rim():
            V, U, Q, F, T = [], [], [], [], []; bands = ((-.010, 1.), (.002, .80), (.012, .44), (.019, .0)); u = np.arange(len(p)) * .009 / .075
            wobble = ndimage.gaussian_filter1d(rng.normal(0, 1, len(p)), 2.) * .006
            for i in range(len(p)):
                last = step(0, 4.5, len(p) - 1. - i)          # narrowing to nothing where it comes to the brow's own hairline
                for k, (w, f) in enumerate(bands):
                    a, q = undisc(p[i] + out[i] * (w + wobble[i] * (w > 0)) * (last if w > 0 else 1.)); V.append(self.spot(a, q, .0016 - .0008 * (w < -.004))); Q.append(self.out(a, q)[0]); F.append(f)
                    U.append(((x + 1 + (pw - 2) * abs((u[i] + 1) % 2 - 1)) / SHEET_SIZE, (y + 1 + (ph_ - 2) * (.02 + (w + .010) / .075)) / SHEET_SIZE))
            n = len(bands)
            for i in range(len(p) - 1):
                for k in range(n - 1): a = i * n + k; T += [[a, a + 1, a + n], [a + 1, a + n + 1, a + n]]
            self.add(V, T, Q, U, shade=np.full(len(V), shade), fade=np.array(F), sway=np.zeros(len(V))); self.close[len(self.parts) - 1] = False

    def stays_round(self, first):
        """Every part from this one on keeps its shape at the rim of a bare crown, where locks are pressed down (settle)."""
        self.round = getattr(self, "round", set()) | set(range(first, len(self.parts)))

    def settle(self, V, low=.0022):
        """Down on to the skin toward the rim of a bare crown, so that hair seems to grow there and not to start."""
        rims = np.vstack([p for p, _ in self.rim()]); outs = np.vstack([o for _, o in self.rim()]); az, rho, rad = self.h.flat(V); on = rho < DEEP - .012
        flat = disc(az, rho); far, i = cKDTree(rims).query(flat); side = ((flat - rims[i]) * outs[i]).sum(1) > 0
        k = .12 + .88 * step(.0, .048, np.where(side, np.maximum(far - .025, 0), far)); skin = sample(self.r, az[on], rho[on]); over = rad[on] - skin - low
        # Only what lies on the head above the ears. A plait that hangs past the rim is left as it hangs.
        hangs = np.maximum(step(.105, .140, rho[on]), step(.018, .032, over)); k[on] = k[on] + (1 - k[on]) * hangs
        rad = rad.copy(); rad[on] = skin + low + np.where(over > 0, over * k[on], over * step(.01, .05, far[on])); W = V.copy(); W[on] = self.h.solid(az[on], rho[on], rad[on]); return W

    def roots(self, gap, keep=None, inset=.004, jitter=.25, top=.0):
        """Where locks grow: evenly over the scalp, inside the hairline. Lowest first."""
        pts = []; n = int(.30 / gap) + 2
        for j in range(-n, n):
            for i in range(-n, n):
                p = np.array([(i + (j % 2) * .5) * gap, j * gap * .866]) + self.rng.normal(0, jitter * gap, 2) * .6
                az, rho = undisc(p)
                # The flat map opens out below the ears, so roots thin there to match.
                if rho > .10 and self.rng.random() > np.clip(np.linalg.norm((self.spot(az, rho) - self.h.axis(np.array(self.spot(az, rho)[1])))[[0, 2]]) / rho * 1.05, .3, 1): continue
                if top < rho < self.line(az) - inset and self.grows(az, rho) > .9 and (keep is None or keep(az, rho)): pts.append((float(az), float(rho)))
        return sorted(pts, key=lambda q: -q[1])

    def card(self, c, n, up, w, h, strip, shade=1., bend=.12, sway=0., fade=1., mask=0.):
        """A square card facing n, a little domed. For clusters of curls."""
        n = unit(np.asarray(n, float)); b = unit(np.cross(up, n)); u = np.cross(n, b)
        x, y, pw, ph_ = SHEET[strip]; V, U, Q = [], [], []
        for j in range(3):
            for i in range(3):
                a, d = i - 1, j - 1
                V.append(c + b * a * w / 2 - u * d * h / 2 - n * bend * (a * a * w + d * d * h) * .5)
                U.append(((x + 1 + (pw - 2) * i / 2) / SHEET_SIZE, (y + 1 + (ph_ - 2) * j / 2) / SHEET_SIZE)); Q.append(unit(n + b * a * .5 - u * d * .5))
        T = []
        for j in range(2):
            for i in range(2):
                k = j * 3 + i; T += [[k, k + 3, k + 4], [k, k + 4, k + 1]] if (i + j) % 2 == 0 else [[k, k + 3, k + 1], [k + 1, k + 3, k + 4]]
        self.add(V, T, Q, U, shade=np.full(9, shade), sway=np.full(9, sway), mask=mask, fade=np.full(9, fade))

    def add(self, V, T, N, U, shade, sway, fade=None, mask=0., tone=0.):
        n = len(V)
        self.parts.append((np.array(V, float), np.array(T, int), np.array(N, float), np.array(U, float), np.asarray(shade, float),
                           np.ones(n) if fade is None else np.asarray(fade, float), np.full(n, float(mask)), np.asarray(sway, float) * np.ones(n)))

    def mark(self, name, at, out, along, radius):
        """Somewhere an ornament could hang: a point, the way out from the hair, the way it hangs, how thick it is there."""
        self.marks.setdefault(name, []).append((np.array(at, float), unit(np.array(out, float)), unit(np.array(along, float)), float(radius)))

    # ---- finishing
    def count(self):
        return sum(len(p[1]) for p in self.parts)

    def hang(self, start, first, length, clear=.012, weight=40., pull=None, steps=30, stiff=1.):
        """The line a tail or a plait takes from its tie: out, over, down, and along what it lies on."""
        p = np.asarray(start, float); d = unit(np.asarray(first, float)); pts = [p]; ds = length / steps; s = self.size
        for i in range(steps):
            want = d * stiff + DOWN * weight / s * ds
            if pull is not None: want = want + np.asarray(pull(p, i * ds)) * ds / s
            q = p + unit(want) * ds
            for _ in range(3):
                gap, n, _q = self.near(q)
                if gap < clear * s: q = q + n * (clear * s - gap)
            d = unit(q - p); p = p + d * ds; pts.append(p)
        pts = np.array(pts)
        for _ in range(6):
            m = pts.copy(); m[1:-1] = (pts[:-2] + 2 * pts[1:-1] + pts[2:]) / 4; pts = m
        for i in range(2, len(pts)):
            gap, n, _q = self.near(pts[i])
            if gap < clear * s * .9: pts[i] += n * (clear * s * .9 - gap)
        return pts

    def tail(self, pts, radius, strips=("lock0", "lock1", "wave0"), around=7, segs=8, shade=1., sway=1., inner=True, width=1.5, out=None):
        """Loose hair gathered at a tie: locks set round one line, fullest a third of the way down."""
        L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]); total = L[-1]; face = self.facing(pts) if out is None else np.broadcast_to(out, pts.shape)
        D = unit(np.gradient(pts, axis=0)); B = unit(np.cross(D, face)); N = unit(np.cross(B, D)); t = L / total
        full = np.interp(t, [0, .10, .34, .72, 1.], [.42, .72, 1., .86, .42]) * radius
        for ring_, (rr, n, sh) in enumerate(((.45, max(around // 2, 3), .72), (1., around, 1.))):
            if ring_ == 0 and not inner: continue
            for k in range(n):
                an = np.pi * 2 * (k + .5 * ring_ + self.rng.normal(0, .10)) / n; r_ = full * rr * (1 + .06 * self.rng.normal())
                o = B * np.cos(an) + N * np.sin(an) * .72; q = pts + o * r_[:, None]
                for i in range(1, len(q)):
                    gap, nn, _ = self.near(q[i])
                    if gap < .004 * self.size: q[i] += nn * (.004 * self.size - gap)
                w = 2 * np.pi * radius * rr / n * width
                cut = self.rng.uniform(.86, 1.) if ring_ else self.rng.uniform(.75, .95); m = int(len(q) * cut)
                self.lock(q[:m], w, self.rng.choice(strips), segs=segs, shade=shade * sh * self.rng.uniform(.93, 1.07), normal=unit(o)[:m], wide=3 if ring_ else 2, taper=([0, .1, .4, 1], [.55, .8, 1., .9]), sway=sway, bulge=.10)

    soften, hollow = .45, .62          # how much all the hair takes light as one, and how dark it is within
    flush = .0025                      # hair no further than this over other hair does not shade it: more where locks lie nearly flush, or they come out blotched

    def gathered(self):
        """All its parts as one: places, triangles, the way they face, and what each point was given."""
        base = 0; V, T, N, U, S, F, M, Y = [], [], [], [], [], [], [], []
        for p in self.parts:
            V.append(p[0]); T.append(p[1] + base); N.append(p[2]); U.append(p[3]); S.append(p[4]); F.append(p[5]); M.append(p[6]); Y.append(p[7]); base += len(p[0])
        V, T, N, U, S, F, M, Y = np.vstack(V), np.vstack(T), unit(np.vstack(N)), np.vstack(U), np.concatenate(S), np.concatenate(F), np.concatenate(M), np.concatenate(Y)
        h = self.h
        if "crown" in h.spec and not self.full:
            lies = np.concatenate([np.full(len(p[0]), 0 if k in getattr(self, "round", ()) else {None: 2, True: 1, False: 0}[self.close.get(k)]) for k, p in enumerate(self.parts)])[:, None]; V = np.where(lies == 2, self.settle(V), np.where(lies == 1, self.settle(V, .0012), V))
        # Light as on a head of hair, not on so many paper strips.
        c = V - np.where(V[:, 1:2] > h.C[1], h.C[None], h.axis(np.minimum(V[:, 1], h.C[1])))
        whole = unit(c)
        if hasattr(self, "E"):         # the way the form itself faces, shoulders and all
            fa, fr, _ = h.flat(V); whole = unit(self.frame(fa, np.clip(fr, 1e-3, .76 * self.size))[1] * .75 + whole * .25)
        N = unit(N * (1 - self.soften) + whole * self.soften)
        return V, T, N, U, S, F, M, Y, unit(c)

    def finish(self, path, hang=(.205, .30), sheen=.30):
        """Shade, weigh, tuck and write the piece."""
        from mathutils import Vector
        from mathutils.bvhtree import BVHTree
        V, T, N, U, S, F, M, Y, O = self.gathered(); h = self.h
        # Hair is dark where other hair covers it.
        tree = BVHTree.FromPolygons(V.tolist(), T.tolist()); rng = np.random.default_rng(9)
        D = unit(rng.normal(size=(40, 3))); D[:, 1] = np.abs(D[:, 1]) * 1.0 - .25; D = unit(D)
        open_ = np.zeros(len(V))
        for i in range(len(V)):
            o = V[i] + O[i] * self.flush; hit = 0; tot = 0
            for d in D:
                w = d @ O[i]
                if w < .05: continue
                tot += w; q = tree.ray_cast(Vector(o), Vector(d), .05)
                if q[0] is not None: hit += w * (1 - q[3] / .05 * .6)
            open_[i] = 1 - hit / max(tot, 1e-6)
        lit = 1 - self.hollow * (1 - np.clip(open_ * 1.25, 0, 1)) ** 1.1
        if hasattr(self, "least_lit"):          # a lock one can see after all, through a gap in those over it, is not as dark as if one couldn't
            way = unit(O[T].sum(1)); seen = np.zeros(len(T), bool)
            for b in ((1/3, 1/3, 1/3), (.7, .15, .15), (.15, .7, .15), (.15, .15, .7), (.46, .46, .08), (.08, .46, .46), (.46, .08, .46)):          # where two cross, only a corner of it may show
                P_ = (V[T] * np.array(b)[None, :, None]).sum(1); seen |= np.array([tree.ray_cast(Vector(m + w * .0004), Vector(w), .06)[0] is None for m, w in zip(P_, way)])
            i = np.unique(T[seen]); lit[i] = np.maximum(lit[i], self.least_lit)
        # The painters' light: a soft band round the head where hair turns over, deeper below.
        az, rho, rad = h.flat(V); s = self.size
        band = np.exp(-((rho / s - .078) / .038) ** 2); up = np.clip(N[:, 1], -1, 1)
        S = S * np.where(M > .5, .5 + .5 * lit, lit * (.86 + sheen * band + .16 * up) * (1 - .14 * step(.16, .30, rho / s)))
        # Head above, the clothes it lies on below.
        nb = len(self.names); hb = self.names.index("Head"); WT = np.zeros((len(V), nb)); WT[:, hb] = 1
        k = step(hang[0] * self.size, hang[1] * self.size, rho)
        dense = np.zeros((len(self.P), nb)); np.add.at(dense, (np.arange(len(self.P))[:, None], self.J), self.W)
        chest = self.names.index("Chest")
        body = np.zeros(nb, bool); body[[i for i, b in enumerate(self.names) if b.startswith(("Drape", "Mantle", "Chest", "Cape", "Hips", "Arm"))]] = True
        use = np.unique(self.solid_tris); use = use[(dense[use][:, body].sum(1) > .7)]
        kd = cKDTree(self.P[use])
        for i in np.where(k > 0)[0]:
            d, j = kd.query(V[i], k=12); w = 1 / (d + .012) ** 2; w /= w.sum()
            follow = (dense[use[j]] * w[:, None]).sum(0); follow[~body] = 0; follow /= follow.sum()
            # Hanging clear of the cloth, it only leans with the chest.
            loose = step(.03, .10, d[0]); free = np.zeros(nb); free[chest] = .75; free[hb] = .25
            follow = follow * (1 - loose) + free * loose
            WT[i] = WT[i] * (1 - k[i]) + follow * k[i]
        # What hangs as one, a plait with its tie and its brush, is carried as one: evenly along its own line,
        # so that no part of it goes with a fold of the cape while the next stays behind.
        starts = np.concatenate([[0], np.cumsum([len(p[0]) for p in self.parts])])
        for a, b, pts, soft, free, rests in self.whole:
            i = np.arange(starts[a], starts[b]); at = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]); d, j = cKDTree(pts).query(V[i]); t = at[j]; u = np.arange(0, at[-1] + .005, .005)
            k = np.exp(-((u[:, None] - t[None]) / (soft * self.size)) ** 2 / 2); even = (k @ WT[i]) / np.maximum(k.sum(1, keepdims=True), 1e-9)
            WT[i] = np.stack([np.interp(t, u, even[:, q]) for q in range(nb)], 1); Y[i] = free * ((t - rests) / (at[-1] - rests)).clip(0) ** 1.5          # and swings as one
        tuck = self.tucked(V, az, rho, rad)
        col = np.stack([np.clip(S / 1.5, 0, 1), F, M, np.clip(Y, 0, 1)], 1)
        write_piece(h, V, T, N, U, WT, col, tuck, path, self.evened(V, az, rho, rad), runs(V, T, N, U))
        return dict(tris=len(T), verts=len(V), kb=path.stat().st_size / 1024, top=self.h.back(V)[:, 1].max(), low=V[:, 1].min())

    def level(self):
        """How much further out the skull of this body's new faces is than the painted one, all over
        the flat map. They are even and the paintings are not. None while there are none, or if it is
        too little to see."""
        from mathutils import Vector
        from mathutils.bvhtree import BVHTree
        where = ART / "faces" / (self.body + ".json"); h = self.h
        if not where.exists(): return None
        AZ, RHO = np.meshgrid(np.arange(-180, 180, 6.), np.arange(.004, .236, .008)); o, d = h.ray(AZ, RHO); S = h.solid(AZ, RHO, sample(self.r, AZ, RHO)); got = []; within = []
        for n, was in json.loads(where.read_text()).items():
            if "hang" not in was: continue
            m = np.array(was["hang"]).reshape(3, 4); X = h.back(S) @ m[:, :3].T + m[:, 3]; D = unit(h.way(d) @ m[:, :3].T); P, T, *_ = read_glb(ART / "faces" / ("%s_%s.glb" % (self.body, n))); tree = BVHTree.FromPolygons(P.tolist(), T.tolist()); far = np.full(AZ.shape, np.nan)
            for i in np.ndindex(AZ.shape):
                q = tree.ray_cast(Vector(X[i] + D[i] * .06), Vector(-D[i]), .12)
                if q[0] is not None: far[i] = (.06 - q[3]) / h.scale
            got.append(far); far = np.full(AZ.shape, np.nan); within.append(far)          # and from inside the head, where no ear is in the way
            for i in np.ndindex(AZ.shape):
                q = tree.ray_cast(Vector(X[i] - D[i] * .035), Vector(D[i]), .07)
                if q[0] is not None: far[i] = (q[3] - .035) / h.scale
        if not got: return None
        far = np.nanmedian(got, 0); ear = h.spec.get("ear", (98, .155, 1.2)); a = np.abs(AZ); line = np.array([[self.line(q) for q in row] for row in AZ])
        known = ~np.isnan(far) & (np.abs(far) < .025) & ~((np.abs(a - ear[0] - 4) < 24 * ear[2]) & (np.abs(RHO - ear[1]) < .050 * ear[2])) & (RHO < line + .004)
        if known.sum() < 100: return None
        out = self.carried(far, known); self.uneven = float(np.percentile(np.abs(out[known]), 90))
        if self.uneven > .0045: return out
        # Even on top, a head can still have a narrower neck behind one ear than behind the other.
        far = np.nanmedian(within, 0); known = ~np.isnan(far) & (np.abs(far) < .025) & (RHO < line + .004); behind = (a > 104) & (RHO > .10) & (RHO < line); self.behind = float(np.nanpercentile(np.abs(far[behind]), 97))
        if self.behind <= .006: return None
        out = self.carried(far, known); near = np.where(known, far + .0014 * (far > 0), -1.)
        out = ndimage.gaussian_filter(np.maximum(out, near), (.5, .5), mode=("nearest", "wrap")); out = np.maximum(out, near)          # never under the skin
        return out * step(86, 100, a) * step(.085, .125, RHO)          # the rest of the head is well enough as it is

    def carried(self, far, known):
        """A map smoothed, and carried on over the ears and the brow, where the faces go their own way."""
        wrap = ("nearest", "wrap"); w = known.astype(float); v = np.where(known, far, 0); out = np.zeros(far.shape); done = np.zeros(far.shape)
        for size in (.8, 1.6, 3.2, 6.4, 12.8):
            sw = ndimage.gaussian_filter(w, size, mode=wrap); k = np.clip(sw / .5, 0, 1) * (1 - done); out += k * ndimage.gaussian_filter(v, size, mode=wrap) / np.maximum(sw, 1e-6); done += k
        return out / np.maximum(done, 1e-6)

    def evened(self, V, az, rho, rad):
        """Where each point goes on an even skull, from where it is on the painted one."""
        far = self.level()
        if far is None: return None
        i = np.clip((rho - .004) / .008, 0, far.shape[0] - 1); j = np.mod(az + 180, 360) / 6.; wide = np.concatenate([far, far[:, :1]], 1); d = ndimage.map_coordinates(wide, [i, j], order=1) * (1 - step(.17, .27, rho)); on = rho < .28
        to, up = rho.copy(), rad + d
        if hasattr(self, "tidy"):          # what passes in a painted beard's shadow is a stray beside a bare cheek (the style says which)
            a = np.abs(az); line = np.array([self.line(q) for q in az]); skin = sample(self.r, az, np.minimum(rho, DEEP - .002)); n = 0
            for k, part in enumerate(self.parts):
                q = slice(n, n + len(part[0])); n = q.stop
                if k in self.close: continue
                if self.tidy == "strays" and (((rho[q] > line[q] + .003) & (a[q] > 46) & (a[q] < 84)).mean() > .25 or ((rho[q] > line[q] + .010) & (a[q] > 80) & (a[q] < 102)).mean() > .15): to[q] = np.minimum(rho[q], line[q] - .014); up[q] = (skin + d)[q] + .0008          # away under the rest
                if self.tidy == "flat": w = step(.034, .010, line[q] - rho[q]) * step(44, 52, a[q]) * step(84, 74, a[q]); up[q] -= np.maximum(rad[q] - skin[q] - .0036, 0) * .75 * w
        out = np.zeros_like(V); out[on] = self.h.solid(az[on], to[on], up[on]) - V[on]; return out

    def tucked(self, V, az, rho, rad):
        """Where each point goes under a raised hood: close to the skull, and the length inside the collar."""
        s = self.size; flat = sample(self.r, az, np.clip(rho, 0, DEEP - .002))
        lift = np.maximum(rad - flat, 0)
        r2 = np.minimum(rho, .200 * s + (rho - .200 * s).clip(0) * .10)
        base = sample(self.r, az, np.clip(r2, 0, DEEP - .002))
        base = base * (1 - .70 * step(.185, .212, rho))          # whatever hangs goes inside the neck
        # The close dark layer goes down furthest, so the strands still lie over it.
        under = np.concatenate([np.full(len(p[0]), k in self.close) for k, p in enumerate(self.parts)]); low = np.where(under, lift * .30, .0011 + np.minimum(lift, .0045) * .62)
        near = self.h.solid(az, r2, base + np.where(lift < .0045, low, .0034 + .0005 * ~under + np.clip(lift - .0045, 0, .008) * .35 + (lift - .0125).clip(0) * .10))
        # Behind the ears no one sees in: there it goes right inside the skull, clear of the tightest cloth.
        edge = -.040 if self.body == "halfling_f" else 0.          # her hood sits far back
        gone = step(edge, edge + .030, near[:, 2] - self.h.C[2])[:, None]
        return near * (1 - gone) + self.h.solid(az, r2, base - .007) * gone - V


def runs(V, T, N, U):
    """Which way the hair runs at each point: the way the sheet runs down there."""
    a, b, c = V[T].transpose(1, 0, 2); u, v, w = U[T].transpose(1, 0, 2); d1, d2 = b - a, c - a; s1, s2 = (v - u), (w - u); det = s1[:, 0] * s2[:, 1] - s2[:, 0] * s1[:, 1]
    down = (d2 * s1[:, :1] - d1 * s2[:, :1]) * np.sign(det)[:, None]; down = unit(down) * np.linalg.norm(np.cross(d1, d2), axis=1, keepdims=True); out = np.zeros_like(V)
    for k in range(3): np.add.at(out, T[:, k], down)
    out = out - N * (out * N).sum(1, keepdims=True); bad = np.linalg.norm(out, axis=1) < 1e-12; out[bad] = np.cross(N[bad], [1., .2, .1]); return unit(out)


def folded(d):
    """A direction as two numbers from 0 to 1: the ball folded out to a square. hair.gdshader folds it back."""
    d = d / np.abs(d).sum(1, keepdims=True); flat = d[:, :2].copy(); low = d[:, 2] < 0
    flat[low] = ((1 - np.abs(d[:, 1::-1])) * np.where(d[:, :2] < 0, -1., 1.))[low]; return flat * .5 + .5


def write_piece(h, V, T, N, U, W, col, tuck, path, even=None, along=None):
    """glTF: one mesh on the figure's skeleton, vertex colour for the shader, a tuck for hoods and,
    where the painted skull is lopsided, how it lies on the even one of a new face."""
    src = (ART / (h.body + ".glb")).read_bytes(); n = struct.unpack("<I", src[12:16])[0]
    d = json.loads(src[20:20 + n]); blob = src[28 + n:]
    node = [x for x in d["nodes"] if x.get("name") == "Outfit"][0]; skin = d["skins"][node["skin"]]
    acc = d["accessors"][skin["inverseBindMatrices"]]; st = d["bufferViews"][acc["bufferView"]].get("byteOffset", 0) + acc.get("byteOffset", 0)
    ibm = np.frombuffer(blob, "<f4", 16 * acc["count"], st).reshape(-1, 16); names = [d["nodes"][i]["name"] for i in skin["joints"]]
    used = np.where(W.max(0) > .004)[0]
    order = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, order, 1); w /= w.sum(1, keepdims=True)
    w8 = np.round(w * 255).astype(int); w8[:, 0] += 255 - w8.sum(1)
    used = np.unique(order[w8 > 0]); back = np.zeros(W.shape[1], int); back[used] = np.arange(len(used)); jj = back[order]; jj[w8 == 0] = 0
    out = bytearray(); views, accs = [], []
    def add(arr, kind, comp, target=None, norm=False, bounds=False):
        while len(out) % 4: out.append(0)
        row = arr.itemsize * (arr.shape[1] if arr.ndim > 1 else 1); wide = row + -row % 4 if target == 34962 else row; data = arr.tobytes() if wide == row else np.hstack([arr, np.zeros((len(arr), (wide - row) // arr.itemsize), arr.dtype)]).tobytes()
        views.append({"buffer": 0, "byteOffset": len(out), "byteLength": len(data), **({"byteStride": wide} if wide != row else {}), **({"target": target} if target else {})}); out.extend(data)
        accs.append({"bufferView": len(views) - 1, "componentType": comp, "count": len(arr), "type": kind, **({"normalized": True} if norm else {}),
                     **({"min": [float(x) for x in arr.min(0)], "max": [float(x) for x in arr.max(0)]} if bounds else {})}); return len(accs) - 1
    V, N, tuck = h.back(V), h.way(N), h.way(tuck) * h.scale
    # Hair has a great many points, so each is written small: a direction in bytes, a place on the sheet and a tuck in
    # two-byte steps (a thirtieth of a millimetre). A crest, which has few, is written in full.
    small = along is not None; byte = lambda m: np.round(np.clip(m, -1, 1) * 127).astype("i1"); word = lambda m: np.round(np.clip(m, -1, 1) * 32767).astype("<i2")
    way = lambda m: add(byte(m), "VEC%d" % m.shape[1], 5120, 34962, norm=True) if small else add(m.astype("<f4"), "VEC%d" % m.shape[1], 5126, 34962)
    move = lambda m: add(word(m), "VEC3", 5122, 34962, norm=True) if small else add(m.astype("<f4"), "VEC3", 5126, 34962, bounds=True)
    at = {"POSITION": add(V.astype("<f4"), "VEC3", 5126, 34962, bounds=True), "NORMAL": way(N), "TEXCOORD_0": add(np.round(np.clip(U, 0, 1) * 65535).astype("<u2"), "VEC2", 5123, 34962, norm=True) if small else add(U.astype("<f4"), "VEC2", 5126, 34962),
          "COLOR_0": add(np.round(col * 255).astype("u1"), "VEC4", 5121, 34962, norm=True), "JOINTS_0": add(jj.astype("u1"), "VEC4", 5121, 34962), "WEIGHTS_0": add(w8.astype("u1"), "VEC4", 5121, 34962, norm=True)}
    if small: at["TEXCOORD_1"] = add(np.round(folded(h.way(along)) * 65535).astype("<u2"), "VEC2", 5123, 34962, norm=True)          # the same again, for the renderer that loses it
    if small: at["TANGENT"] = way(np.concatenate([h.way(along), np.ones((len(V), 1))], 1))          # not across it, as is usual, but along: hair.gdshader
    prim = {"attributes": at, "indices": add(T.reshape(-1).astype("<u2"), "SCALAR", 5123, 34963), "targets": [{"POSITION": move(tuck)}]}
    if even is not None: prim["targets"].append({"POSITION": move(h.way(even) * h.scale)})
    joints = [{"name": names[i], "translation": [0, 0, 0]} for i in used]
    # Bones by name only: the game binds the piece to the figure's own skeleton.
    rest = [np.linalg.inv(ibm[i].reshape(4, 4).T) for i in used]
    for q, m in zip(joints, rest): q.pop("translation"); q["matrix"] = [float(x) for x in m.T.reshape(-1)]
    nodes = joints + [{"name": "Traveler", "children": list(range(len(joints)))}, {"name": "Hair", "mesh": 0, "skin": 0}]
    doc = {"asset": {"version": "2.0", "generator": "tools/looks/hair_groom.py"}, "scene": 0, "scenes": [{"nodes": [len(joints), len(joints) + 1]}], "nodes": nodes,
           "meshes": [{"name": "Hair", "primitives": [prim], "extras": {"targetNames": ["HoodTuck", "Even"][:len(prim["targets"])]}, "weights": [0] * len(prim["targets"])}],
           "skins": [{"joints": list(range(len(joints))), "inverseBindMatrices": add(ibm[used], "MAT4", 5126)}], "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(out)}], **({"extensionsUsed": ["KHR_mesh_quantization"]} if small else {})}
    while len(out) % 4: out.append(0)
    j = json.dumps(doc, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(out)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(out), b"BIN\0") + bytes(out))
