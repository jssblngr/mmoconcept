"""Fits the circlet to the heads of today (gear.py). It was cut to the painted ones.

It keeps its shape and its points and is laid round the brow of the five new faces, 4 mm off the widest of them. On a
Frosk, whose eyes are the widest part of the head, it is let down onto the skull behind them instead.
"""
import struct

import numpy as np

from face_glb import surfaces
from lib import A, doc

TURNS = 72


def fit(body, src):
    path = src / (body + "_crown.glb")
    j, d, base = doc(path)
    a = j["accessors"][j["meshes"][0]["primitives"][0]["attributes"]["POSITION"]]
    v = j["bufferViews"][a["bufferView"]]
    at, step = base + v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride", 0) or 12
    p = np.array([struct.unpack_from("<3f", d, at + i * step) for i in range(a["count"])])
    q = []
    for face in range(1, 6):
        c, t = surfaces(A / "faces" / ("%s_%d.glb" % (body, face)))[0][:2]
        w = np.random.default_rng(0).dirichlet((1, 1, 1), 12)
        q.append(np.einsum("kc,tcu->tku", w, c[t]).reshape(-1, 3))
    q = np.concatenate(q)
    if body.startswith("thoom"):
        gap = []
        for c in p:
            under = q[(np.hypot(q[:, 0] - c[0], q[:, 2] - c[2]) < .010) & (q[:, 1] < c[1] + .02)]
            if len(under):
                gap.append(c[1] - under[:, 1].max())
        p[:, 1] -= max(0, np.percentile(gap, 25)) + .004
        print("%s: let down %.0f mm" % (body, 1000 * np.percentile(gap, 25)))
    else:
        mid = (p[:, [0, 2]].min(0) + p[:, [0, 2]].max(0)) / 2
        x, z = p[:, 0] - mid[0], p[:, 2] - mid[1]
        turn, r = np.arctan2(x, z), np.hypot(x, z)
        # The brow under each part of the band: ears are no part of it.
        low, high = np.percentile(p[:, 1], [0, 60])
        band = q[(q[:, 1] > low - .004) & (q[:, 1] < high + .004)]
        bx, bz = band[:, 0] - mid[0], band[:, 2] - mid[1]
        bt, br = np.arctan2(bx, bz), np.hypot(bx, bz)
        ring, inner = np.full(TURNS, np.nan), np.full(TURNS, np.nan)
        for k in range(TURNS):
            t = -np.pi + 2 * np.pi * (k + .5) / TURNS
            near = np.abs(np.angle(np.exp(1j * (bt - t)))) < .06
            if near.sum() > 5:
                ring[k] = np.percentile(br[near], 97)
            inner[k] = r[np.abs(np.angle(np.exp(1j * (turn - t)))) < .10].min()
        ok = np.isfinite(ring) & (ring < np.nanmedian(ring) * 1.35)
        k = np.arange(TURNS)
        ring = np.interp(k, np.r_[k[ok] - TURNS, k[ok], k[ok] + TURNS], np.tile(ring[ok], 3))
        ease = lambda a, n: np.convolve(np.r_[a[-n:], a, a[:n]], np.ones(2 * n + 1) / (2 * n + 1), "valid")
        ring, inner = ease(np.maximum(ring, ease(ring, 3)), 2), ease(inner, 2)
        f = (turn + np.pi) / (2 * np.pi) * TURNS - .5
        of = lambda a: np.interp(f, np.r_[k - TURNS, k, k + TURNS], np.tile(a, 3))
        new = r - of(inner) + of(ring) + .004
        p[:, 0], p[:, 2] = mid[0] + np.sin(turn) * new, mid[1] + np.cos(turn) * new
        print("%s: %.0f mm closer, on the whole" % (body, 1000 * np.median(r - new)))
    for i, c in enumerate(p):
        struct.pack_into("<3f", d, at + i * step, *c)
    a["min"], a["max"] = p.min(0).tolist(), p.max(0).tolist()
    (A / (body + "_crown.glb")).write_bytes(d)
