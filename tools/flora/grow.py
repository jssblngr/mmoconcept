"""Geometry for the wild woods: tubes for wood, cards for leaves, and a small
GLB writer. Metres, Y up, Z south, as Godot has it.

Each vertex colour carries four numbers for game/art/flora.gdshader:
red    how much sky reaches it (0 deep in the crown, 1 outside and on top)
green  how far the wind moves it
blue   its own shade, so no two sprays match
alpha  moss (bark and stone only; leaves keep 0)
"""
import json
import math
import struct

import numpy as np

SHEET = (2048., 1024.)
CELL = 256.
PIXELS = 128.      # bark strip width


def unit(v):
    v = np.asarray(v, float)
    n = np.linalg.norm(v)
    return v / n if n > 1e-9 else np.array([0., 1., 0.])


def cross_to(axis, hint=(0, 1, 0)):
    a = np.cross(axis, hint)
    if np.linalg.norm(a) < 1e-3:
        a = np.cross(axis, (1, 0, 0))
    return unit(a)


class Mesh:
    def __init__(self):
        self.p, self.n, self.t, self.c, self.i = [], [], [], [], []

    @property
    def triangles(self):
        return len(self.i) // 3

    def add(self, p, n, t, c, i):
        base = len(self.p)
        self.p += [tuple(map(float, x)) for x in p]
        self.n += [tuple(map(float, x)) for x in n]
        self.t += [tuple(map(float, x)) for x in t]
        self.c += [tuple(float(min(max(v, 0.), 1.)) for v in x) for x in c]
        self.i += [base + int(k) for k in i]

    # --- wood -------------------------------------------------------------

    def tube(self, points, radii, strip, sides=6, density=None, moss=0., sway=(0., 0.), flare=None, cap=True, sheet_v=0., dark=1.):
        """A trunk or limb along `points`. `strip` picks the bark. `flare`
        gives the foot its roots: (count, reach, height)."""
        points = [np.asarray(q, float) for q in points]
        n = len(points)
        x0 = strip * PIXELS / SHEET[0]
        wide = PIXELS / SHEET[0]
        density = density or 1. / (2 * math.pi * max(max(radii), .05))
        p, no, t, c, ix = [], [], [], [], []
        side = None
        run = 0.
        for k in range(n):
            ahead = unit(points[min(k + 1, n - 1)] - points[max(k - 1, 0)])
            side = cross_to(ahead, (0, 0, 1)) if side is None else unit(side - ahead * np.dot(side, ahead))
            other = np.cross(ahead, side)
            if k:
                run += np.linalg.norm(points[k] - points[k - 1])
            f = k / (n - 1)
            for s in range(sides + 1):
                a = math.tau * s / sides
                out = side * math.cos(a) + other * math.sin(a)
                r = radii[k]
                if flare:
                    low = max(1. - (points[k][1] - points[0][1]) / flare[2], 0.)
                    r *= 1 + flare[1] * low ** 2 * (.45 + .55 * math.cos(a * flare[0] + 1.3))
                q = points[k] + out * r
                p.append(q)
                no.append(unit(out + ahead * .1))
                t.append((x0 + wide * s / sides, sheet_v - run * density * PIXELS / SHEET[1]))
                north = .5 - .5 * out[2]
                m = moss * (max(1. - (q[1] / 1.4), 0.) * .8 + .5 * north * max(1 - q[1] / 5., 0.) + .6 * max(out[1], 0.))
                c.append((dark * (.72 + .28 * f), sway[0] + (sway[1] - sway[0]) * f, .5, m))
        for k in range(n - 1):
            for s in range(sides):
                a, b = k * (sides + 1) + s, (k + 1) * (sides + 1) + s
                ix += [a, a + 1, b, a + 1, b + 1, b]
        self.add(p, no, t, c, ix)
        if cap and radii[-1] > .03:
            ahead = unit(points[-1] - points[-2])
            ring = [points[-1] + unit(np.asarray(q) - points[-1]) * radii[-1] for q in p[-(sides + 1):]]
            # The cut or broken end, from the grey strip.
            u = 5.5 * PIXELS / SHEET[0]
            self.add([points[-1] + ahead * radii[-1] * .12] + ring, [ahead] * (sides + 2),
                     [(u, .5)] + [(u + .02 * math.cos(math.tau * s / sides), .5 + .02 * math.sin(math.tau * s / sides)) for s in range(sides + 1)],
                     [(1, sway[1], .5, moss * .5)] * (sides + 2),
                     [k for s in range(sides) for k in (0, s + 1, s + 2)])

    # --- leaves -----------------------------------------------------------

    def card(self, foot, along, across, tall, wide, cell, normal, sky, sway, shade, bend=0., flip=False, inset=.012, sheet=(768, 0)):
        """One spray standing on `foot`, reaching `along`. `bend` droops its
        outer half; bent cards take four triangles, flat ones two. `sheet` is
        where the cells begin: (0, 0) on the undergrowth sheet."""
        foot, along, across, normal = (np.asarray(v, float) for v in (foot, unit(along), unit(across), unit(normal)))
        col, row = cell
        u0, u1 = (sheet[0] + (col + inset) * CELL) / SHEET[0], (sheet[0] + (col + 1 - inset) * CELL) / SHEET[0]
        v0, v1 = (row + 1 - inset) * CELL / SHEET[1], (row + inset) * CELL / SHEET[1]
        if flip:
            u0, u1 = u1, u0
        rows = [0., .5, 1.] if bend else [0., 1.]
        p, no, t, c, ix = [], [], [], [], []
        for k, f in enumerate(rows):
            mid = foot + along * tall * f - np.array([0, 1, 0]) * bend * tall * f * f
            for s, u in ((-.5, u0), (.5, u1)):
                p.append(mid + across * wide * s)
                no.append(normal)
                t.append((u, v0 + (v1 - v0) * f))
                c.append((sky, sway * (.6 + .4 * f), shade, 0.))
            if k:
                a = 2 * k - 2
                ix += [a, a + 1, a + 2, a + 1, a + 3, a + 2]
        self.add(p, no, t, c, ix)

    def roof(self, foot, along, tall, wide, cell, sky, sway, shade, droop=.25, sag=.18, lift=(0, 1, 0)):
        """A conifer bough: two leaves of a shallow roof, the stem along the
        ridge, drooping outward. Six triangles would not show; it takes four."""
        foot, along = np.asarray(foot, float), unit(along)
        across = unit(np.cross(along, lift))
        up = unit(np.cross(across, along))
        col, row = cell
        u0, um, u1 = ((768 + (col + k) * CELL) / SHEET[0] for k in (.012, .5, .988))
        v0, v1 = (row + .985) * CELL / SHEET[1], (row + .015) * CELL / SHEET[1]
        tip = foot + along * tall - np.array([0, 1, 0]) * droop * tall
        p, no, t, c = [], [], [], []
        for f, at in ((0., foot), (1., tip)):
            v = v0 + (v1 - v0) * f
            for s, u in ((-.5, u0), (0., um), (.5, u1)):
                p.append(at + across * wide * s - up * abs(s) * 2 * sag * wide)
                no.append(unit(np.array([0, 1, 0]) * .75 + along * (.35 + .25 * f) + across * s * .9))
                t.append((u, v))
                c.append((sky * (.55 + .45 * f), sway * (.3 + .7 * f), shade, 0.))
        self.add(p, no, t, c, [0, 1, 3, 1, 4, 3, 1, 2, 4, 2, 5, 4])


def write(path, meshes):
    """meshes: [(name, Mesh)] -> a plain GLB with one node each."""
    blob, views, access, nodes, gm = bytearray(), [], [], [], []

    def put(array, kind, comp, target, bounds=False, norm=False):
        while len(blob) % 4:
            blob.append(0)
        raw = array.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": target})
        blob.extend(raw)
        a = {"bufferView": len(views) - 1, "componentType": comp, "count": len(array), "type": kind}
        if bounds:
            a["min"], a["max"] = array.min(0).tolist(), array.max(0).tolist()
        if norm:
            a["normalized"] = True
        access.append(a)
        return len(access) - 1

    for name, m in meshes:
        color = np.round(np.array(m.c, np.float32) * 255).astype(np.uint8)
        attributes = {
            "POSITION": put(np.array(m.p, np.float32), "VEC3", 5126, 34962, True),
            "NORMAL": put(np.array(m.n, np.float32), "VEC3", 5126, 34962),
            "TEXCOORD_0": put(np.array(m.t, np.float32), "VEC2", 5126, 34962),
            "COLOR_0": put(color, "VEC4", 5121, 34962, norm=True)}
        index = put(np.array(m.i, np.uint32 if len(m.p) > 65535 else np.uint16), "SCALAR", 5125 if len(m.p) > 65535 else 5123, 34963)
        gm.append({"name": name, "primitives": [{"attributes": attributes, "indices": index, "material": 0}]})
        nodes.append({"name": name, "mesh": len(gm) - 1})
    while len(blob) % 4:
        blob.append(0)
    doc = {"asset": {"version": "2.0", "generator": "tools/flora"}, "scene": 0,
           "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": gm,
           "materials": [{"name": "Flora", "doubleSided": True}],
           "buffers": [{"byteLength": len(blob)}], "bufferViews": views, "accessors": access}
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    total = 12 + 8 + len(text) + 8 + len(blob)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, total) + struct.pack("<I4s", len(text), b"JSON") + text
                     + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
