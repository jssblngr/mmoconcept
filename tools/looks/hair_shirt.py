"""How long hair lies over a shirt: python3 tools/looks/hair_shirt.py <folder of hair_shirt.gd> halfling_f:13,24 elf_f ...

All of it was made to lie on the cloak each figure is painted in. Over a shirt a plait stood out in the air where that had been,
and loose ends went in at the collar. Here every style is laid a second time, by the same hands, on the shirts as they are worn
(hair_build.py gives the same piece to the last corner), and what is different goes into the piece as a third shape, "Shirt",
which hair.gd puts on whoever has no cloak on. Needs /tmp/hair_<body>_skull.npz, as hair_build.py does (hair_head.py bald).
"""
import sys

from hair_groom import *
from hair_styles import *
from hair_styles_women import *
from hair_styles_peoples import *

CLEAR = .013         # Loose hair lies this far off the cloth.
AWAY = {("dwarf_m", 17): .016, ("dwarf_m", 55): .016}          # So much further for plaits that hang over his shoulder blades, where plate stands off.
SEEN = .004          # Metres. A style of which nothing moves further than that is left alone.

CLINGS = 30.         # How hard a plait is drawn in to what it lies on: its own weight is 16 to 30.
FREE = {29}          # Hung from the crown, many together: each drawn in by itself they would tangle.
TIED = {8, 9, 12, 13, 14, 15, 17, 20, 24, 25, 27, 29, 38, 39, 40, 41, 45, 47, 49, 52, 53, 54, 55, 56, 57, 59, 60, 62, 63, 64, 65}          # Drawn close to a knot, a tail or plaits. Only what hangs from that goes another way.
HANGS = .30          # A tail reaches this far down a head, and what is drawn up from the nape does not.


class OverShirt(Groom):
    """The same head, with what they wear round its neck in place of the painted clothes."""
    shirted = True; head_to = .245; free = False; away = 0.

    def __init__(self, body, seed, told, head):
        from mathutils.bvhtree import BVHTree
        super().__init__(body, seed)
        h = self.h; self.to = np.array(head).reshape(4, 3); P, T, base = [], [], 0
        for s in told["solid"]:
            q, t = np.array(s["at"]).reshape(-1, 3), np.array(s["tris"]).reshape(-1, 3); t = t[(np.array(s["limb"])[t] < .5).all(1)]
            P.append(q); T.append(t + base); base += len(q)
        P = (np.vstack(P) - self.to[3]) @ np.linalg.inv(self.to[:3]); P = h.C + (P - h.C) @ h.R.T / h.scale; T = np.vstack(T)
        self.tree = BVHTree.FromPolygons(P.tolist(), T[(P[T][..., 1] > h.C[1] - 1.).all(1)].tolist())


    def hang(self, start, first, length, clear=.012, weight=40., pull=None, steps=30, stiff=1.):
        """A plait brought forward keeps to the shoulder it goes over, and bends over it softly."""
        clear += self.away
        if pull is None or self.free: return super().hang(start, first, length, clear, weight, pull, steps, stiff)
        s = self.size; near = lambda p: self.near(p)[:2]
        def drawn_in(p, d):
            gap, n = near(p); return np.asarray(pull(p, d)) - n * CLINGS * step(clear * s, clear * s + .035, gap) * step(.03 * s, .08 * s, d)
        pts = super().hang(start, first, length, clear, weight, drawn_in, steps, stiff)
        for _ in range(4):          # What it has to give way to, its neighbours give way to as well.
            for _ in range(8): pts[1:-1] = (pts[:-2] + 2 * pts[1:-1] + pts[2:]) / 4
            off = np.zeros_like(pts)
            for i in range(2, len(pts)): gap, n = near(pts[i]); off[i] = n * max(clear * s * .9 - gap, 0)
            pts += ndimage.gaussian_filter1d(off, 1.2, axis=0, mode="nearest") * 1.15; pts[0] -= off[0]
        return pts

    def again(self, n): return self.like.pop(0)


def laid(g, style):
    """The style on this head: places, triangles, ways, and where it all goes on an even skull."""
    g.full |= style in FULL; g.free = style in FREE; g.away = AWAY.get((g.body, style), 0.); STYLES[style](g); V, T, N, *_ = g.gathered(); even = g.evened(V, *g.h.flat(V))
    return V, T, N, 0 if even is None else even


def together(a, b, V, V2, N, N2):
    """Loose hair goes over a shoulder as one: each corner by what those round it go, and then clear of the cloth. Laid lock by
    lock, neighbours on a broad shoulder each found another way over it, and crossed."""
    s = a.size; far, i = cKDTree(V).query(V, k=90); w = np.exp(-(far / (.022 * s)) ** 2 / 2); w = (w / w.sum(1, keepdims=True))[..., None]; D, Q = V2 - V, N2 - N
    for _ in range(3): D, Q = (D[i] * w).sum(1), (Q[i] * w).sum(1)
    for _ in range(3):
        out = np.zeros_like(D)
        for k in np.nonzero((np.linalg.norm(D, axis=1) > .0003) | (V[:, 1] < a.h.C[1] - .10 * s))[0]:
            gap, n, _q = b.near(V[k] + D[k])
            if gap < CLEAR * s: out[k] = n * (CLEAR * s - gap)
        D = D + out * .6 + (out[i] * w).sum(1) * .6
    return V + D, unit(N + Q)


def moved(body, style, told):
    seed = style * 101 + 7; a = Groom(body, seed); b = OverShirt(body, seed, told, told["hair"][str(style)]["head"]); h = a.h
    V, T, N, E = laid(a, style); b.like = list(getattr(a, "said", [])); V2, T2, N2, E2 = laid(b, style)
    if T.shape != T2.shape or (T != T2).any(): print([(k, len(p[0]), len(q[0])) for k, (p, q) in enumerate(zip(a.parts, b.parts)) if len(p[0]) != len(q[0])][:9], len(a.parts), len(b.parts)); return None
    s = told["hair"][str(style)]; far, i = cKDTree(np.array(s["own"]).reshape(-1, 3)).query(h.back(V)); assert far.max() < .004, "hair_shirt.gd saw another piece than this"
    at, turn = np.array(s["at"]).reshape(-1, 3)[i], np.linalg.inv(np.array(s["turn"]).reshape(-1, 3, 3)[i])
    w = np.ones((len(V), 1))
    if style not in TIED: V2, N2 = together(a, b, V, V2, N, N2)
    if style in TIED:
        rho = h.flat(V)[1] / a.size; starts = np.cumsum([0] + [len(p[0]) for p in a.parts]); hangs = [rho[i:j].max() > HANGS for i, j in zip(starts[:-1], starts[1:])]
        for first, last, *_ in a.whole: hangs[first:last] = [True] * (last - first)
        w = np.repeat(hangs, np.diff(starts))[:, None].astype(float)
    step_ = w * np.einsum("ni,nij->nj", h.back(V2 + E2) @ b.to[:3] + b.to[3] - at, turn)
    turned = w * (unit(np.einsum("ni,nij->nj", unit(h.way(N2) @ b.to[:3]), turn)) - h.way(N))
    return step_, turned


def put(path, step_, turned, name="Shirt"):
    """Into the piece as its last shape: only the corners that move."""
    d = path.read_bytes(); n = struct.unpack("<I", d[12:16])[0]; doc = json.loads(d[20:20 + n]); out = bytearray(d[28 + n:]); mesh = doc["meshes"][0]; prim = mesh["primitives"][0]; names = mesh["extras"]["targetNames"]
    if name in names:          # Made before: it is the last thing in the file.
        first = prim["targets"].pop()["POSITION"]; v = doc["accessors"][first]["sparse"]["indices"]["bufferView"]; del out[doc["bufferViews"][v]["byteOffset"]:]; del doc["accessors"][first:]; del doc["bufferViews"][v:]; names.pop(); mesh["weights"].pop()
    far = np.linalg.norm(step_, axis=1); i = np.nonzero(far > .0003)[0]
    if far.max() > SEEN:
        def view(a):
            while len(out) % 4: out.append(0)
            doc["bufferViews"].append({"buffer": 0, "byteOffset": len(out), "byteLength": a.nbytes}); out.extend(a.tobytes()); return len(doc["bufferViews"]) - 1
        where = view(i.astype("<u2")); target = {}
        for key, a in (("POSITION", step_), ("NORMAL", turned)):
            a = a[i].astype("<f4"); full = np.vstack([a, np.zeros((1, 3))]); doc["accessors"].append({"componentType": 5126, "count": len(far), "type": "VEC3", "min": [float(x) for x in full.min(0)], "max": [float(x) for x in full.max(0)], "sparse": {"count": len(i), "indices": {"bufferView": where, "componentType": 5123}, "values": {"bufferView": view(a)}}}); target[key] = len(doc["accessors"]) - 1
        prim["targets"].append(target); names.append(name); mesh["weights"].append(0)
    while len(out) % 4: out.append(0)
    doc["buffers"][0]["byteLength"] = len(out); j = json.dumps(doc, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(out)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(out), b"BIN\0") + bytes(out))
    return "%4d of %4d corners, most %3.0f mm" % (len(i), len(far), far.max() * 1000) if name in names else "as it was (%.0f mm)" % (far.max() * 1000)


if __name__ == "__main__":
    for a in sys.argv[2:]:
        body, _, only = a.partition(":"); told = json.loads((Path(sys.argv[1]) / (body + ".json")).read_text())
        for style in [int(x) for x in only.split(",")] if only else sorted(map(int, told["hair"])):
            got = moved(body, style, told); print(body, style, STYLES[style].__name__, put(OUT / ("%s_%d.glb" % (body, style)), *got) if got else "other triangles on a shirt", flush=True)
