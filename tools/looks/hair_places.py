"""Where a hairstyle has room for something worn in it: over the brow, by the ear, at the knot, at the ends.

    python3 tools/looks/hair_places.py [human_f ...]      # game/art/painted/ornaments/places.json

It feels round the finished pieces of hair_build.py for the outside of the hair, as they lie on the
painted skull and on the even one of the new faces. GIVES says which places a style has: what is not
there is not offered (game/ornament.gd goes()). Run hair_head.py bald first, as for the hair."""
import json, sys, time

from hair_styles import *
from hair_styles_women import *
from hair_styles_peoples import *

PLACES = ART / "ornaments/places.json"
BODIES = ["human_f", "elf_f", "dwarf_f", "halfling_f", "zo_f"]
RING = 28          # points round the head

# What each style gives, and where it differs from the usual. () is the usual.
#   brow   a ring round the head: how far before the hairline it runs in front (less than 0: behind it), how far
#          down from the crown at the sides and behind, and how far off the skull it may stand (higher hair covers it)
#          With it goes "stone", one place on the forehead below its front, where something can hang from it
#   ear    over the ear: how far round and how far down. Three rows: how a flower looks out over the left ear, which
#          the mirror shows, a little forward; how the head itself does there; and the same over the right ear
#   comb   where a comb stands in the hair: the way round, how far down, and how far it leans back
#   knot   where a ribbon is tied: at the style's own ties, or, given a number, at the back this far down. A row for the
#          bow and four down each of its tails
#   ends   the ends of its plaits, where beads go
USUAL = {"brow": (-.004, .108, .120, .030), "ear": (74, .112), "comb": (180, .046, .30), "knot": (.100,), "ends": ()}
LOOSE = {"brow": (), "ear": (), "comb": (), "knot": ()}
GIVES = {1: {"brow": (), "ear": ()}, 4: {"brow": (.007, .108, .120, .008), "ear": ()}, 5: LOOSE, 6: LOOSE, 7: LOOSE, 8: LOOSE, 9: dict(LOOSE, comb=(0, .036, .55)), 10: dict(LOOSE, brow=(.016, .116, .134, .012)), 11: dict(LOOSE, ends=()),
         12: {"brow": (.004, .119, .140, .012), "ear": (72, .124), "comb": (180, .080, .2), "knot": (.116,)}, 13: dict(LOOSE, ends=()), 14: {"brow": (), "ear": (), "comb": ()}, 15: LOOSE, 16: dict(LOOSE, ends=()), 17: {"brow": (.008, .108, .120, .010), "ear": (), "ends": ()}, 18: dict(LOOSE, brow=(.014, .114, .132, .012)), 19: {"ear": ()},
         20: dict(LOOSE, ends=()), 22: {"brow": (), "ear": ()}, 23: {"brow": (), "ear": (), "knot": (.110,)}, 24: dict(LOOSE, ends=()), 25: dict(LOOSE, comb=(180, .026, .15)), 26: dict(LOOSE, ear=(74, .106, .007)), 27: dict(LOOSE, comb=(0, .022, .45), knot=(.118,)), 28: LOOSE, 29: dict(LOOSE, comb=(0, .036, .50), ends=()),
         41: {"brow": (), "ear": (), "ends": ()}, 36: {"brow": (-.013, .101, .130, .070), "ear": (62, .094)}, 37: LOOSE, 38: LOOSE, 39: {"brow": (.011, .117, .134, .010), "ear": (70, .126), "comb": (180, .060, .25)}, 40: {"brow": (), "ear": (66, .094), "comb": (), "knot": (.120,)},
         # Each people's own five. A comb wants smooth hair to stand in, and a bow somewhere to be tied.
         42: LOOSE, 43: dict(LOOSE, comb=(0, .040, .55)), 44: {"brow": (), "ear": ()}, 45: {"brow": (.008, .108, .120, .010), "ear": (), "knot": ()}, 46: LOOSE,
         47: dict(LOOSE, comb=(0, .030, .50)), 48: {"brow": (), "ear": (), "comb": (), "knot": (.128,)}, 49: LOOSE, 50: dict(LOOSE, ends=()), 51: LOOSE,
         52: {"brow": (.008, .108, .120, .010), "ear": (), "knot": (), "ends": ()}, 53: {"ear": ()}, 54: dict(LOOSE, comb=(0, .030, .50)), 55: {"brow": (.008, .108, .120, .010), "ear": (), "knot": (), "ends": ()}, 56: {"brow": (.006, .108, .120, .008), "ear": ()},
         57: {"brow": (.012, .104, .112, .012), "ear": (74, .100)}, 58: dict(LOOSE, brow=(.014, .114, .132, .012)), 59: dict(LOOSE, brow=(.014, .108, .124, .012), comb=(0, .034, .50)), 60: dict(LOOSE, brow=(.014, .108, .124, .012), ends=()), 61: {"brow": (.006, .112, .128, .012), "ear": ()},
         62: {"brow": (), "ear": (), "knot": (), "ends": ()}, 63: {"brow": (), "ear": (68, .088), "knot": (.120,)}, 64: {"brow": (-.004, .122, .132, .008), "ear": (72, .112)}, 65: {"brow": (), "ear": (), "knot": (), "ends": ()}, 66: dict(LOOSE, comb=(180, .098, .10))}
# A Knott's crown is bare, so a comb goes in lower, behind it. And where the hairline is high, a ring must not climb to it.
OWN = {"zo_f": {**{s: {"comb": (180, .098, .10)} for s in (7, 8, 11, 13, 15, 20, 24)}, 10: {"brow": (.012, .116, .134, .012)}, 27: {"comb": (0, .022, .45), "knot": (.152,)}, 36: {"brow": (-.010, .084, .112, .070)}}, "dwarf_f": {36: {"brow": (-.010, .086, .116, .070)}}}


class Feel:
    """The outside of the hair and of the head beneath, as one."""
    def __init__(self, g, style, even):
        from mathutils.bvhtree import BVHTree
        h = self.h = g.h; self.g = g; P, T, *carry = hair(OUT / ("%s_%d.glb" % (g.body, style)), even); self.names = carry[1]; self.points = ((h.C + (P - h.C) @ h.R.T / h.scale),) + tuple(carry[2:5]) + (carry[5] @ h.R.T / h.scale,); self.at = [(BVHTree.FromPolygons((h.C + (P - h.C) @ h.R.T / h.scale).tolist(), T.tolist()), 1.)]
        if even:          # every new face of this body, moved to where the hair lies
            for n, was in json.loads((ART / "faces" / (g.body + ".json")).read_text()).items():
                F, FT, *_ = read_glb(ART / "faces" / ("%s_%s.glb" % (g.body, n))); m = np.array(was.get("hang", [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0]), float).reshape(3, 4); X = (F - m[:, 3]) @ np.linalg.inv(m[:, :3]).T; self.at.append((BVHTree.FromPolygons((h.C + (X - h.C) @ h.R.T / h.scale).tolist(), FT.tolist()), 0.))
        else: self.at.append((BVHTree.FromPolygons(g.P.tolist(), g.solid_tris.tolist()), 0.))
        self.cloth = BVHTree.FromPolygons(g.P.tolist(), g.solid_tris.tolist())

    def out(self, az, rho, skin=False, cloth=False):
        """How far out from the middle of the head hair or skin reaches there."""
        from mathutils import Vector
        o, d = self.h.ray(np.array(float(az)), np.array(float(rho))); best = 0.
        for tree, is_hair in self.at:
            if skin and is_hair: continue
            q = tree.ray_cast(Vector(o + d * .30), Vector(-d), .30)
            if q[0] is not None: best = max(best, .30 - q[3])
        if cloth and rho > .20:
            q = self.cloth.ray_cast(Vector(o + d * .30), Vector(-d), .30)
            if q[0] is not None: best = max(best, .30 - q[3])
        return best


def hair(path, even=False):
    """The points of a piece as they lie, on the painted skull or the even one."""
    d = path.read_bytes(); n = struct.unpack("<I", d[12:16])[0]; j = json.loads(d[20:20 + n]); blob = d[28 + n:]; p = j["meshes"][0]["primitives"][0]
    def get(i, kind="<f4", wide=3):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        if a["componentType"] == 5122: return np.frombuffer(blob, "<i2", a["count"] * 4, at).reshape(-1, 4)[:, :wide] / 32767.          # a tuck, in two-byte steps: write_piece in hair_groom.py
        return np.frombuffer(blob, kind, a["count"] * wide, at).reshape(-1, wide).astype(float)
    P = get(p["attributes"]["POSITION"]); T = get(p["indices"], "<u2", 1).astype(int).reshape(-1, 3); names = j["meshes"][0]["extras"]["targetNames"]
    move = get(p["targets"][names.index("Even")]["POSITION"]) if "Even" in names else np.zeros_like(P)
    bones = [j["nodes"][k]["name"] for k in j["skins"][0]["joints"]]; at = p["attributes"]
    return P + move * even, T, names, bones, get(at["JOINTS_0"], "u1", 4).astype(int), get(at["WEIGHTS_0"], "u1", 4) / 255., get(at["COLOR_0"], "u1", 4)[:, 3] / 255., move


def brow(f, front, side, back, most):
    """A ring round the head, close over the hair, as something stiff would lie: never following a dip."""
    g = f.g; az = -180 + 360. * np.arange(RING) / RING; a = np.abs(az); front = g.line(0.) + front; rho = front + (side - front) * step(0, 95, a) + (back - side) * step(85, 180, a)
    skin = np.array([f.out(q, r, True) for q, r in zip(az, rho)]); hair_ = np.array([max(f.out(q + da, r + dr) for da in (-4, 0, 4) for dr in (-.005, 0, .005)) for q, r in zip(az, rho)]); R = np.minimum(np.maximum(hair_, skin + .0015), skin + most)
    t = np.radians(az); x, z = np.sin(t) * R, -np.cos(t) * R; from scipy.spatial import ConvexHull
    H = ConvexHull(np.stack([x, z], 1)).equations; tight = np.min([-e[2] / np.maximum(e[0] * np.sin(t) - e[1] * np.cos(t), 1e-6) + 9. * (e[0] * np.sin(t) - e[1] * np.cos(t) <= 1e-6) for e in H], 0)          # stretched over the high places
    R = np.minimum(tight, R + .009); R = np.maximum(ndimage.gaussian_filter1d(R, .8, mode="wrap"), np.minimum(R, tight)); P = f.h.solid(az, rho, R + .0012)
    c = P.mean(0); up = np.cross(P[RING * 3 // 4] - P[RING // 4], P[RING // 2] - P[0]); up = unit(up * np.sign(up[1])); D = unit(np.roll(P, -1, 0) - np.roll(P, 1, 0)); N = unit(np.cross(up, D)); N *= np.sign(((P - c) * N).sum(1, keepdims=True)); lean = f.h.ray(az, rho)[1]; N = unit(N * .7 + lean * .3); return P, N


def stone(f, front, *_):
    """On the skin of the forehead, a little below the front of that ring."""
    rho = f.g.line(0.) + front + .0225; R = [f.out(0., rho + d, True) for d in (-.004, .004)]; P = f.h.solid(np.zeros(2), rho + np.array([-.004, .004]), np.array(R)); down = unit(P[1] - P[0]); return P.mean(0)[None], unit(np.cross(down, [1., 0, 0]))[None] * np.sign(-np.cross(down, [1., 0, 0])[2])


def ear(f, az, rho, more=0.):
    """Where a stem goes in over the ear: a flower lies on the hair just before it."""
    P, N = [], []
    for side, tip in ((-1, 1), (-1, 0), (1, 0)):
        rr = [f.out(side * (az + da), rho + dr) for da in (-14, -7, 0, 7, 14) for dr in (-.018, 0., .018)]; o, d = f.h.ray(np.array(side * float(az)), np.array(float(rho))); P.append(o + d * (np.percentile(rr, 50) - .003 + more)); N.append(d + tip * np.array([0, .24, -.50]))
    return np.array(P), unit(np.array(N))


def comb(f, az, rho, lean):
    """Where a comb goes into the hair, and which way its back leans."""
    o, d = f.h.ray(np.array(float(az)), np.array(float(rho))); R = np.percentile([f.out(az + a, rho + r) for a in (-12, 0, 12) for r in (-.006, .006)], 35); up = unit(np.array([0, 1., 0]) + np.array([0, 0, lean]) * (1 if az else -1)); face = np.array([0, 0, 1. if az else -1.]); return (o + d * R)[None], unit(face - up * (face @ up))[None]


def tails(f, p, n, radius):
    """Down from a bow: two ends of ribbon that lie on whatever hangs below it, or hang free."""
    h = f.h; n = unit(n * [1, .35, 1]); side = unit(np.cross([0., 1, 0], n)); p = p + n * radius; P, N = [p], [n]
    for sd in (1, -1):
        q = p + n * .003
        for k in range(4):
            was = q; long_ = .036
            while True:
                q = was + np.array([0, -(.034 + .004 * (sd > 0)), 0]) + side * sd * (.016 if k == 0 else .005)
                for _ in range(3):          # on to what it lies on
                    q = was + unit(q - was) * long_; az, rho, r = (float(v) for v in h.flat(q)); o, d = h.ray(np.array(az), np.array(rho))
                    if rho < .75: q = o + d * max(r, max(f.out(az + a, rho, cloth=True) for a in (-3, 0, 3)) + .005)
                # It hangs: where that would carry it away along a shoulder, it is shorter instead.
                if (was - q)[1] > .72 * np.linalg.norm(q - was) or long_ < .012: break
                long_ *= .75
            P.append(q); N.append(unit(n * .4 + d * [1, .3, 1]))
    return np.array(P), unit(np.array(N))


def held(f, g, P):
    """What moves each point: the bones that carry the hair beside it, how freely it swings there, and how much
    further out it lies on an even head."""
    V, J, W, Y, moved = f.points; k = np.argsort(((V[None] - P[:, None]) ** 2).sum(-1), 1)[:, :6]; out = []
    for row in k:
        w = np.zeros(len(f.names)); np.add.at(w, J[row], W[row]); w /= w.sum(); o = np.argsort(-w)[:4]; o = o[w[o] > .03]; out.append((round(float(np.median(Y[row])), 3), [(f.names[i], round(float(w[i] / w[o].sum()), 3)) for i in o], moved[row].mean(0)))
    return out


def find(body, styles):
    g = Groom(body, seed=1); out = {}; bones = ["Head"]; h = g.h
    for style in styles:
        t = time.time(); both = [Feel(g, style, e) for e in (False, True)]; row = {}; wants = dict(GIVES[style], **OWN.get(body, {}).get(style, {})); marks = {}
        if style in (8, 9, 11, 13, 15, 16, 17, 20) or style >= 22 and ("knot" in wants or "ends" in wants):          # the style says where its ties are
            q = Groom.__new__(Groom); q.__dict__.update(g.__dict__, rng=np.random.default_rng(style * 101 + 7), parts=[], close={}, whole=[], marks={}, full=("crown" not in h.spec) or style in FULL); [q.__dict__.pop(k, None) for k in ("E", "tidy", "_rim")]; STYLES[style](q); marks = q.marks
        still = lambda P: [(0., [("Head", 1.)], None)] * len(P)
        if "brow" in wants: wants["stone"] = wants["brow"] or USUAL["brow"]
        for name, own in wants.items():
            given = bool(own); own = own or USUAL[name]; more = [(None, 0.)] * RING; ties = [] if name == "knot" and given else marks.get("end" if name == "ends" else name, [])
            if name in ("brow", "stone", "ear", "comb"): (P, N), (P2, N2) = ({"brow": brow, "stone": stone, "ear": ear, "comb": comb}[name](f, *own) for f in both); hold = still(P); more = [(None, 0.)] * len(P)
            elif name == "ends":
                P, N, along, rad = (np.array(v) for v in zip(*[(p, n, a, r) for p, n, a, r in ties])); hold = held(both[0], g, P); P2 = P + np.array([m for *_, m in hold]); N2 = N; more = [(a, r) for a, r in zip(along, rad)]
            else:
                sets = []
                for f in both:
                    PP, NN = [], []
                    for p, n, _, r in ties or [(None,) * 4]:
                        if ties:
                            if f is both[1]: p = p + held(both[0], g, p[None])[0][2]
                            if n[1] > .6: n, r = np.array([0, .25, 1.]), r * .8          # a tie that stands on the head is tied behind
                            else: n = np.array(n, float) * [.70, .15, 1.] + [0, .05, .45]          # and one beside the neck looks back more than out
                        else: n = f.h.ray(np.array(180.), np.array(own[0]))[1]; p = f.h.solid(180., own[0], f.out(180., own[0]) + .001); r = 0.
                        A, B = tails(f, p, np.array(n, float), r); PP.append(A); NN.append(B)
                    sets.append((np.vstack(PP), np.vstack(NN)))
                (P, N), (P2, N2) = sets; hold = held(both[0], g, P); more = [(None, 0.)] * len(P)
            P, N, P2, N2 = h.back(P), h.way(N), h.back(P2), h.way(N2); rows = []
            for i in range(len(P)):
                r = [round(float(x), 4) for x in (*P[i], *N[i], *P2[i], *N2[i])]
                if name not in ("brow", "stone", "ear", "comb"):
                    a, rad = more[i]; a = h.way(a) if a is not None else np.zeros(3); r += [hold[i][0]] + [round(float(x), 3) for x in a] + [round(float(rad) * h.scale, 5)]
                    for b, w in hold[i][1]: bones.append(b) if b not in bones else None; r += [bones.index(b), w]
                rows.append(r)
            row[name] = rows
        out[str(style)] = row; print(body, style, ", ".join("%s %d" % (k, len(v)) for k, v in row.items()), "%.1fs" % (time.time() - t), flush=True)
    return out, g.h.scale, bones


def whole(a):
    from hair_list import WEARS
    body = a; got, size, bones = find(body, [s for s in sorted(WEARS[body]) if s in GIVES]); return body, dict(got, size=round(size, 4), bones=bones)


if __name__ == "__main__":          # a whole body at a time: its list of bones is shared by its styles
    from concurrent.futures import ProcessPoolExecutor
    PLACES.parent.mkdir(exist_ok=True); had = json.loads(PLACES.read_text()) if PLACES.exists() else {}
    with ProcessPoolExecutor(4) as pool: had.update(pool.map(whole, sys.argv[1:] or BODIES))
    PLACES.write_text(json.dumps(had, separators=(",", ":"))); print("places.json %.0f KB" % (PLACES.stat().st_size / 1024))
