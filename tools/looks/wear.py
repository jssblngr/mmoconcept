"""What is worn over the bare bodies, made once and fitted to all fourteen (docs/clothing.md, "The standard: a new garment").

    python3 tools/looks/wear.py shirt                 # every garment of tools/looks/wear_shirt.py, on everybody
    python3 tools/looks/wear.py shirt human_m zo_f    # only some of the bodies, or some of its garments by name

A garment is made on the Human man (skirts on the woman) as he is painted in docs/art/concepts/bodies/flat: arms hanging, in metres,
y up, facing -z, his left at -x. In that stance it lies exactly over its own painting (docs/art/concepts/equipment), which is
where its colours come from (wear_paint.py). Every bare body has the same corners (wear_bodies.npz), so it is then carried over:
each corner of the garment goes where the skin round it went, and is pushed out until it is clear of whatever is under it.

A module wear_<set>.py has GARMENTS, a list of functions that each give a Garment. For each this writes, into
game/art/worn/<garment>: <body>.glb, <body>_hides.png (which of the bare body's triangles it covers: they are not drawn; grey ones only when no cloak is worn), and
once color.jpg, relief.jpg, look.png (red takes the dye, green metal, blue roughness) and about.json.
In a .glb the second UV says how far a corner draws in: x under a cloak, y under whatever goes over this garment (DEEP metres on
a man of 1.80 m, 1 being all of it; 2 more for what is not drawn then), and red the same under the long back of a cloak. Green is
what is not drawn under a painted tunic, blue what is not in a painted boot.
game/worn.gd puts it on.
"""
import importlib
import json
import struct
import sys
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
from pathlib import Path

import cv2
import numpy as np
from scipy import sparse
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent)]
from face_glb import surfaces  # noqa: E402
from lib import A  # noqa: E402
from under import cloaked, normals, pack, rests  # noqa: E402
from under_fit import smooth  # noqa: E402

BODIES = dict(np.load(HERE / "wear_bodies.npz"))          # All of it at once: four processes can't read one file.
NAMES = [str(n) for n in BODIES["names"]]
EVERYBODY = ["human_m", "human_f", "elf_m", "elf_f", "dwarf_m", "dwarf_f", "halfling_m", "halfling_f", "zo_m", "zo_f", "thoom_m", "thoom_f", "fen_m", "fen_f"]
WOMEN = [b for b in EVERYBODY if b.endswith("_f")]
SHOD = [b for b in EVERYBODY if not b.startswith(("halfling", "thoom"))]          # Whoever can wear boots.
CROWNED = [b for b in EVERYBODY if not b.startswith(("fen", "thoom"))]            # And something on the head.
OUT = A.parent / "worn"
DEEP = .09
MARKS = 1024
# Whose neck stands free in the wide collar of a cloak: a shirt, a coat or mail shows there up to its own collar. On everybody else it
# ends at the middle of the cloak's (throat), and skin is left out under all of it, drawn or not. So do plates, which stand off.
OPEN = {"dwarf_m"}
LOW, CUFFED = .300, .095       # The lowest that any boot ends, and how far up the forearm from the wrist any glove does at least.


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def together(p, places=5):
    """Which corners are in one place: a number for each."""
    return np.unique(np.round(p, places), axis=0, return_inverse=True)[1].reshape(-1)


def links(tris, n, one=None):
    """Who is next to whom, as a matrix that takes the mean of the neighbours. one: corners in one place count as one."""
    t = tris if one is None else one[tris]
    m = n if one is None else one.max() + 1
    e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]])
    a = sparse.coo_matrix((np.ones(2 * len(e)), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), (m, m)).tocsr()
    a.data[:] = 1
    many = np.maximum(np.asarray(a.sum(1)).ravel(), 1)
    return sparse.diags(1 / many) @ a


def rims(tris, one):
    """The open edges of a surface, as pairs of corners, and which corners lie on one."""
    e = np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]])
    q = np.sort(one[e], 1)
    _, i, c = np.unique(q, axis=0, return_index=True, return_counts=True)
    return e[i[c == 1]]


def sprinkle(p, tris, n=None, size=.003, extra=()):
    """Places all over a surface, about one every size metres, with the way it faces there. extra: more values by corner."""
    a, b, c = p[tris[:, 0]], p[tris[:, 1]], p[tris[:, 2]]
    m = np.cross(b - a, c - a)
    area = np.linalg.norm(m, axis=1) / 2
    r = np.random.default_rng(5)
    many = np.floor(area / size ** 2 + r.random(len(tris))).astype(int)
    of = np.repeat(np.arange(len(tris)), many)
    w = r.dirichlet((1, 1, 1), len(of))
    mix = lambda v: np.einsum("ij,ij...->i...", w, v[tris[of]])
    return (mix(p), unit(mix(n)) if n is not None else unit(m[of]), *[mix(np.asarray(v, float)) for v in extra])


class Surface:
    """Something that has to stay inside: how far out a place is from it."""

    def __init__(self, p, tris, n=None, size=.004):
        self.q, self.n = sprinkle(p, tris, normals(p, tris) if n is None else n, size)
        self.tree = cKDTree(self.q)

    def out(self, v, near=.10):
        far, i = self.tree.query(v, k=4, workers=1)
        d = np.median(((v[:, None] - self.q[i]) * self.n[i]).sum(-1), 1)
        # Beside its edge nothing says which side is out.
        d = np.where(far[:, 0] > np.abs(d) * 2.5 + .012, far[:, 0], d)
        return np.where(far[:, 0] > near, far[:, 0], d), unit(self.n[i].mean(1))


# ---------------------------------------------------------------- the body it is made on

class Base:
    """The body a garment is made on, as painted."""

    def __init__(self, name="human_m"):
        B, self.name = BODIES, name
        self.p = B[name + "_drawn"].astype(float)
        self.tris, self.corner, self.uvs = B["tris"].astype(int), B["corner"].astype(int), B["uvs"].astype(float)
        self.arm, self.leg, self.sign = B["arm"].astype(float), B["leg"].astype(float), B["sign"].astype(float)
        self.along, self.joints = B[name + "_along"].astype(float), B[name + "_joints"].astype(float)
        self.n = normals(self.p, self.tris)
        self.skin = Surface(self.p, self.tris, self.n)
        self.tree = cKDTree(self.p)
        self.off = np.nonzero(self.arm < .5)[0]                # All but the arms: beside a hand the nearest of the body are only fingers.
        self.off_tree = cKDTree(self.p[self.off])


@lru_cache(None)
def base(name="human_m"):
    return Base(name)


class Garment:
    """Corners, triangles and a flat layout, in pieces that were put on one after another.

    name: its folder in game/art/worn. slot: where it is worn. sheet: its painting in docs/art/concepts/equipment.
    who: whom it is fitted to. over: what it has to lie clear of besides skin and linen, and by how much (metres):
    "hose" the plain trousers, "tunic" and "boots" the painted ones. open_below: a skirt, under which the linen and the legs are seen
    as somebody runs; trousers without it are fitted to the skin itself and take the linen's place.
    """

    def __init__(self, name, slot, sheet, on="human_m", who=EVERYBODY, over=None, size=1024, under_cloak=True, open_below=False):
        self.name, self.slot, self.sheet, self.on, self.who, self.over, self.size = name, slot, sheet, on, who, over or {}, size
        self.under_cloak, self.open_below = under_cloak, open_below
        self.legged = slot == "Pants" and not open_below    # Trousers: all inside them is gone, whatever would come through.
        self.tuck = {"Pants": "boots", "Shirt": "gloves"}.get(slot)
        self.mend = None                                   # A function of a body, places and weights, to put right what fitted() can't.
        self.hide = None                                   # A function of a body, its triangles' middles and the garment on it: more that isn't drawn.
        self.hose = False                                  # Whether hide() is asked about the plain trousers too.
        self.spares = None                                 # A function of a body, by triangle of it: what is always drawn, like hands beside a skirt.
        self.light = None                                  # A function of a body's places and the ways they face, by triangle and corner, to change those.
        self.cloaked = None                                # As drawn_in(body, places, ways, cuts), for what goes under a cloak in a way of its own.
        self.skirted = False                               # A skirt deep enough that nobody can see the linen shorts under it.
        self.hand = None                                   # wear_hand.py: gloves are made on every figure's own hands.
        self.barefoot = False                              # In place of boots, but the feet stay bare: True, or which of its pieces trousers go into.
        self.inner = ()                                    # Pieces whose open edges lie under others: skin beside those is as hidden as elsewhere.
        self.tucks = None                                  # A function of a body and places: how far each draws in under a shirt (worn.gd ends that at its hem).
        self.deep = 1.                                     # How much further than DEEP it may draw in: more for a skirt, which stands far off.
        self.sinks = 0.                                    # How far into bare skin beside it it may go where both are under a cloak: a low neck, in metres.
        self.told = {}                                     # More for about.json, by name.
        self.tucked_in = None                              # A shirt under a skirt: a function of a body, places and weights that gives both again and which triangles are left.
        self.fit = None                                    # A function of the body that gives places and weights itself: what is on a head.
        self.thick = False                                 # So thick that a tabard lies further out over it (worn.gd).
        self.beneath = None                                # A function of the body: more that it has to lie clear of, by the names in over.
        self.slim = None                                   # Of the body and the places: how far each corner draws in, in metres, over
                                                           # something thick, and over anything else (two arrays).
        self.facing = None                                 # Of the body and the way every corner of every triangle faces: ways of its own.
        self.fills = False                                 # A shirt that goes on up under a cloak's collar, where the cloak is open below it.
        self.coarse = False                                # True for large triangles: also kept clear between their corners.
        self.inside = 4                                    # How many dots of its painted outline are left out: more where that is broad.
        self.even = False                                  # Whether the border of what an arm is in front of is evened out. Without it that is hatched.
        self.level = .85                                   # How far what no view shows is brought to the usual light of its piece.
        self.p, self.tris, self.corner, self.uvs = np.zeros((0, 3)), np.zeros((0, 3), int), np.zeros((0, 3), int), np.zeros((0, 2))
        self.of = {k: np.zeros(0) for k in ("gap", "reach", "arm", "rigid", "hang", "stiff")}      # By corner of the shape.
        self.face = {k: np.zeros(0) for k in ("dense", "crease", "dye", "metal", "rough", "group", "own", "hidden", "under", "rim")}     # By triangle.
        self.bones = np.zeros((0, len(NAMES)))             # Weights of its own, where a piece brings any.
        self.rigids = self.groups = 0
        self.colours = {}

    def add(self, p, tris, corner=None, uvs=None, gap=.004, reach=.045, arm=None, rigid=False, hang=0., stiff=0., dense=1., crease=55., dye=0., metal=0., rough=.85, own=None, cloaked=True, bones=None, under="in", rim=0):
        """One more piece. gap: how far it stays off the skin at least. reach: how much of the skin round about it goes by: more is
        smoother, .04 for cloth and .08 for a plate. arm: 1 on an arm, 0 on the trunk and the legs; found out if not given. rigid: it
        keeps its form, whatever the body does (a buckle, a knee cup); a number says which of several pieces are one.
        hang: how much of it hangs from the hips and not from the legs beside it. stiff: how much of its weight is evened out;
        2 and more: all with that number hang on the bones alike (a strap round a knee), but still fit the body.
        dense: its share of the picture beside its size. crease: a sharper angle than this is an edge.
        dye, metal, rough: for the look, 0 to 1, a number or one for each triangle. own: a plain colour (r, g, b) in place
        of the painting. cloaked: False for what is not drawn under a cloak at all (a collar, whose two sides would draw in apart), -1 if the
        skin under it is never seen then either (shoulder blades).
        bones: what it hangs on in place of the skin's own weights, for plates that must not bend: {"Chest": .5, "Arm": .5}, a number or one
        for each corner, where Arm, Elbow, Hand, Thigh, Shin and so on are those of its own side.
        under: what it does where a boot or a glove goes over this garment: "in" draws in, "stays" for steel that goes over the boot,
        "gone" is not drawn then. rim: 1 for the triangles of an edge as thick as steel, which face sideways: they are left out where the
        plate draws in, or they would come out through the cloak.
        Gives the number of its first corner."""
        p, tris = np.asarray(p, float), np.asarray(tris, int)
        at, n, m = len(self.p), len(p), len(tris)
        if corner is None:
            corner, uvs = flatten(p, tris)
        self.tris, self.corner = np.r_[self.tris, tris + at], np.r_[self.corner, np.asarray(corner, int) + len(self.uvs)]
        self.p, self.uvs = np.r_[self.p, p], np.r_[self.uvs, uvs]
        if arm is None:
            b = base(self.on)
            # A hand hangs beside the hip, but no trousers go with it.
            arm = 0. if self.slot in ("Pants", "Boots") else b.arm[b.tree.query(p)[1]]
        full = lambda v, k: np.broadcast_to(np.asarray(v, float), (k,)).copy()
        if rigid is True:
            self.rigids += 1
            rigid = self.rigids
        if own is not None:
            self.colours[len(self.colours) + 1] = tuple(own)
        for k, v in dict(gap=gap, reach=reach, arm=arm, rigid=float(rigid or 0), hang=hang, stiff=stiff).items():
            self.of[k] = np.r_[self.of[k], full(v, n)]
        held = np.zeros((n, len(NAMES)))
        for k, v in (bones or {}).items():
            for s, mine in (("L", p[:, 0] < 0), ("R", p[:, 0] >= 0)) if k not in NAMES else (("", np.ones(n, bool)),):
                held[mine, NAMES.index(k + s)] += full(np.ravel(v) if np.size(v) > 1 else v, n)[mine]
        self.bones = np.r_[self.bones, held]
        self.groups += 1
        for k, v in dict(dense=dense, crease=crease, dye=dye, metal=metal, rough=rough, group=self.groups, own=len(self.colours) if own is not None else 0, hidden=1 - np.asarray(cloaked, float), under=("in", "stays", "gone").index(under), rim=rim).items():
            self.face[k] = np.r_[self.face[k], full(v, m)]
        return at

    def soften(self, where, rounds=12, inside=None):
        """Evens out the shape where pieces meet. where: by corner, 0 to 1. inside: what it has to stay clear of, or the skin."""
        one = together(self.p)
        q, w, gap = np.zeros((one.max() + 1, 3)), np.zeros(one.max() + 1), np.zeros(one.max() + 1)
        q[one], w[one], gap[one] = self.p, where, self.of["gap"]
        m, inside = links(self.tris, len(self.p), one), inside or base(self.on).skin
        for _ in range(rounds):
            q = q + (m @ q - q) * (.6 * w)[:, None]
            d, way = inside.out(q)
            q = q + way * (np.maximum(gap - d, 0) * (w > 0))[:, None]
        self.p = q[one]

    def done(self):
        if self.hand is None:
            self.uv = pack(self.tris, self.corner, self.uvs, self.p, self.face["dense"], .010)      # By triangle and corner.
        else:
            self.uv = self.hand.pack(self)
        self.one = together(self.p)
        return self


def flatten(p, tris):
    """A flat layout for any small piece: each run of triangles that face one way is laid down as it lies."""
    m = unit(np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]]))
    way = np.abs(m).argmax(1) * 2 + (m[np.arange(len(m)), np.abs(m).argmax(1)] > 0)
    out, uv = np.zeros_like(tris), []
    for w in np.unique(way):
        i = way == w
        a, c = [q for q in range(3) if q != w // 2]
        used, t = np.unique(tris[i], return_inverse=True)
        out[i] = t.reshape(-1, 3) + sum(map(len, uv))
        uv.append(p[used][:, [a, c]])
    return out, np.concatenate(uv)


# ---------------------------------------------------------------- making one

def clipped(p, tris, corner, uvs, f, more=()):
    """Only the part of a surface where f, a number by corner, is above 0, cut clean along the line. more: further values by corner.
    Gives places, triangles, corners, layout, a mask of the places on the cut, and more."""
    p, f, more = np.asarray(p, float), np.asarray(f, float).copy(), [np.asarray(v, float) for v in more]
    f[abs(f) < 1e-7] = 1e-7
    new_p, new_uv, new_more, cut, seen = [], [], [[] for _ in more], {}, {}
    n, m = len(p), len(uvs)
    keep_t, keep_c = [], []
    over = f > 0
    whole = over[tris].all(1)
    keep_t.append(tris[whole]), keep_c.append(corner[whole])

    def between(a, b):
        key = (min(a, b), max(a, b))
        if key not in cut:
            s = f[key[0]] / (f[key[0]] - f[key[1]])
            cut[key] = n + len(new_p), s
            new_p.append(p[key[0]] * (1 - s) + p[key[1]] * s)
            for v, o in zip(more, new_more):
                o.append(v[key[0]] * (1 - s) + v[key[1]] * s)
        return cut[key]

    def flat(ca, cb, a, b):
        at, s = between(a, b)
        s = s if a < b else 1 - s
        key = (ca, cb) if a < b else (cb, ca)
        if key not in seen:
            seen[key] = m + len(new_uv)
            new_uv.append(uvs[ca] * (1 - s) + uvs[cb] * s)
        return at, seen[key]
    for t, c in zip(tris[~whole & over[tris].any(1)], corner[~whole & over[tris].any(1)]):
        poly = []
        for i in range(3):
            a, b, ca, cb = t[i], t[(i + 1) % 3], c[i], c[(i + 1) % 3]
            if over[a]:
                poly.append((a, ca))
            if over[a] != over[b]:
                poly.append(flat(ca, cb, a, b))
        for i in range(1, len(poly) - 1):
            keep_t.append([[poly[0][0], poly[i][0], poly[i + 1][0]]]), keep_c.append([[poly[0][1], poly[i][1], poly[i + 1][1]]])
    t, c = np.concatenate(keep_t).astype(int), np.concatenate(keep_c).astype(int)
    P, U = np.r_[p, np.reshape(new_p, (-1, 3))], np.r_[uvs, np.reshape(new_uv, (-1, 2))]
    M = [np.r_[v, np.reshape(o, (-1, *v.shape[1:]))] for v, o in zip(more, new_more)]
    edge = np.arange(len(P)) >= n
    used, t = np.unique(t, return_inverse=True)
    flat_, c = np.unique(c, return_inverse=True)
    return P[used], t.reshape(-1, 3), c.reshape(-1, 3), U[flat_], edge[used], [v[used] for v in M]


def joined_up(p, tris, many):
    """Only the largest pieces of a surface (many of them): gives which triangles."""
    one = together(p)
    e = np.concatenate([one[tris[:, [0, 1]]], one[tris[:, [1, 2]]]])
    _, piece = connected_components(sparse.coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (one.max() + 1,) * 2), directed=False)
    of = piece[one[tris[:, 0]]]
    return np.isin(of, np.argsort(-np.bincount(of))[:many])


def split(p, tris, corner, uvs, more=()):
    """Every triangle in four, for places with too few."""
    e = np.sort(np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]]), 1)
    pairs, i = np.unique(e, axis=0, return_inverse=True)
    i = i.reshape(3, -1).T + len(p)
    f = np.sort(np.concatenate([corner[:, [0, 1]], corner[:, [1, 2]], corner[:, [2, 0]]]), 1)
    flat, j = np.unique(f, axis=0, return_inverse=True)
    j = j.reshape(3, -1).T + len(uvs)
    four = lambda t, m: np.concatenate([np.stack(q, 1) for q in ((t[:, 0], m[:, 0], m[:, 2]), (m[:, 0], t[:, 1], m[:, 1]), (m[:, 2], m[:, 1], t[:, 2]), (m[:, 0], m[:, 1], m[:, 2]))])
    mid = lambda v, e: np.r_[v, v[e].mean(1)]
    return mid(p, pairs), four(tris, i), four(corner, j), mid(uvs, flat), [mid(np.asarray(v, float), pairs) for v in more]


def relaxed(p, tris, inside, gap, rounds=40, pull=.5, hold=None, edge_y=True, lift=1.):
    """Cloth drawn taut over what is inside it: every place goes to the middle of those round it and is pushed out again to gap.
    hold: 1 where nothing moves. edge_y: open edges stay as high as they were cut, and are evened along themselves."""
    one = together(p)
    q = np.zeros((one.max() + 1, 3))
    q[one] = p
    m = links(tris, len(p), one)
    e = one[rims(tris, one)]
    rim = np.zeros(len(q), bool)
    rim[e.ravel()] = True
    if len(e):
        r = sparse.coo_matrix((np.ones(2 * len(e)), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), (len(q),) * 2).tocsr()
        many = np.maximum(np.asarray(r.sum(1)).ravel(), 1)
        r = sparse.diags(1 / many) @ r
    g = np.zeros(len(q))
    g[one] = np.broadcast_to(gap, len(p))
    still = np.zeros(len(q))
    if hold is not None:
        still[one] = hold
    high = q[:, 1].copy()
    for _ in range(rounds):
        to = m @ q
        if len(e):
            to[rim] = (r @ q)[rim]
        q = q + (to - q) * (pull * (1 - still))[:, None]
        if edge_y:
            q[rim, 1] = high[rim]
        d, way = inside.out(q)
        q = q + way * (np.maximum(g - d, 0) * lift)[:, None]
    return q[one]


def thinned(p, tris, corner, uvs, many):
    """The same surface with about so many triangles, and its open edges where they were. Gives places, triangles, corners, layout and
    which of the old places are left."""
    import meshoptimizer
    pair, i = np.unique(np.c_[tris.reshape(-1, 1), corner.reshape(-1, 1)], axis=0, return_inverse=True)
    i = i.reshape(-1).astype(np.uint32)
    out = np.zeros(len(i), np.uint32)
    n = meshoptimizer.simplify(out, i, p[pair[:, 0]].astype(np.float32).copy(), target_index_count=3 * many, target_error=.05, options=meshoptimizer.SIMPLIFY_LOCK_BORDER)
    left = pair[out[:n].astype(int)]
    used, t = np.unique(left[:, 0], return_inverse=True)
    flat, c = np.unique(left[:, 1], return_inverse=True)
    return p[used], t.reshape(-1, 3), c.reshape(-1, 3), uvs[flat], used


def turned_in(p, tris, corner, deep=.006, some=None, inward=None):
    """An edge turned in all along the open rim, so that nobody looks behind it. Gives new places, triangles and corners to add to
    these: the new corners use the picture of the edge itself. some: by corner of the shape, where."""
    one = together(p)
    e = rims(tris, one)
    if some is not None:
        e = e[some[e].all(1)]
    if not len(e):
        return p, tris, corner, np.zeros(0, int)
    n = normals(p, tris)
    whole = np.zeros((one.max() + 1, 3))
    np.add.at(whole, one, n)
    n = unit(whole)[one]
    ids, i = np.unique(e, return_inverse=True)
    i = i.reshape(-1, 2) + len(p)
    q = p[ids] - n[ids] * np.broadcast_to(deep, len(ids))[:, None] if inward is None else p[ids] + inward[ids]
    # The corner of the picture that belongs to each end of each edge.
    at = {(a, b): (c, d) for t, k in zip(tris, corner) for a, b, c, d in ((t[0], t[1], k[0], k[1]), (t[1], t[2], k[1], k[2]), (t[2], t[0], k[2], k[0]))}
    uv = np.array([at[tuple(x)] for x in e])
    t = np.concatenate([np.stack([e[:, 1], e[:, 0], i[:, 0]], 1), np.stack([e[:, 1], i[:, 0], i[:, 1]], 1)])
    c = np.concatenate([np.stack([uv[:, 1], uv[:, 0], uv[:, 0]], 1), np.stack([uv[:, 1], uv[:, 0], uv[:, 1]], 1)])
    return np.r_[p, q], np.r_[tris, t], np.r_[corner, c], ids


def sewn(rows, closed=True, flip=False):
    """Rows of places (rows, along, 3) as a surface: places, triangles, corners and a flat layout. Rows go from top to bottom, and
    round it anticlockwise as seen from above for it to face out."""
    rows = np.asarray(rows, float)
    a, b = rows.shape[:2]
    g = np.arange(a * b).reshape(a, b)
    q = rows
    if closed:
        g, q = np.hstack([g, g[:, :1]]), np.concatenate([rows, rows[:, :1]], 1)
    u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=1), axis=2).mean(0))]
    v = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=2).mean(1))]
    m = g.shape[1]
    i = (np.arange(a - 1)[:, None] * m + np.arange(m - 1)[None]).ravel()
    quads = np.concatenate([np.stack([i, i + m + 1, i + 1], 1), np.stack([i, i + m, i + m + 1], 1)])
    if flip:
        quads = quads[:, ::-1]
    return rows.reshape(-1, 3), g.ravel()[quads], quads, np.array([(x, -y) for y in v for x in u])


def rim_loop(p, tris, where):
    """One open edge of a surface that goes round, as a ring of places from the back on over his right (as sewn() wants its rows).
    where: by corner, which edge is meant."""
    one = together(p)
    e = rims(tris, one)
    i = np.unique(e[where[e].all(1)])
    _, j = np.unique(one[i], return_index=True)
    q = p[i[j]]
    mid = (q.min(0) + q.max(0)) / 2
    return q[np.argsort(-np.arctan2(q[:, 0] - mid[0], q[:, 2] - mid[2]))[::-1]]


def hung(loop, hem, sheet=None, on="human_m", rows=7, gap=.014, inside=None, fall=.5, flare=0.):
    """Cloth that hangs from a ring of places down to a hem, round both legs: rows for sewn(). hem: a function of x and z that says how
    high it ends, or one height. As wide as painted on sheet, and clear of the body by gap. fall: how soon it hangs free of
    the ring's own width. flare: more width at the hem. inside: a cloud of places it goes round, or the trunk and the legs."""
    from under_cloth import oval
    b = base(on)
    body = sprinkle(b.p, b.tris[(b.arm < .3)[b.tris].all(1)], size=.004)[0] if inside is None else inside
    top = loop[:, 1]
    mid = np.array([0, (loop[:, 2].min() + loop[:, 2].max()) / 2])
    turn = np.arctan2(loop[:, 0] - mid[0], -(loop[:, 2] - mid[1]))
    r0 = np.hypot(loop[:, 0] - mid[0], loop[:, 2] - mid[1])
    end = hem(loop[:, 0], loop[:, 2]) if callable(hem) else np.full(len(loop), float(hem))
    ys = np.linspace(end.min() - .004, top.max() + .004, 40)
    turns = np.arange(72) * 2 * np.pi / 72
    far = np.array([round_the(body, mid, y, 72, .010) for y in ys]) + gap
    if sheet:
        from wear_paint import sheet as painting
        s = painting(sheet, on)
        wide = []
        for y in ys:
            x = [max(abs(q[0]), abs(q[1])) for v in ("front", "back") for q in s.edges(v, y) if q[0] <= 0 <= q[1]]
            z = s.edges("side", y)
            wide.append((np.mean(x) if x else np.nan, z[0][0] if z else np.nan, z[-1][1] if z else np.nan))
        wide = np.array(wide)
        for c in range(3):
            ok = np.isfinite(wide[:, c])
            wide[:, c] = np.interp(ys, ys[ok], wide[ok, c])
        wide = cv2.GaussianBlur(wide, (1, 5), 0)
        # Hands that hang beside it belong to nobody's hem.
        painted = np.array([np.where(np.cos(turns) > 0, oval(x, max(mid[1] - f, .02), turns), oval(x, max(k_ - mid[1], .02), turns)) for x, f, k_ in wide])
        far = np.maximum(far, np.minimum(painted, far + .12))
    far = np.apply_along_axis(lambda a: np.convolve(np.r_[a[-3:], a, a[:3]], np.ones(7) / 7, "valid"), 1, far)
    far = np.maximum(far, np.array([round_the(body, mid, y, 72, .010) for y in ys]) + gap * .6)
    out = [loop]
    share = np.linspace(0, 1, rows + 1)[1:]
    for u in share:
        y = top + (end - top) * u
        r = np.array([np.interp(t % (2 * np.pi), np.r_[turns, 2 * np.pi], [np.interp(h, ys, c) for c in (*far.T, far[:, 0])]) for t, h in zip(turn, y)])
        w = smooth(0, fall, u)
        r = r0 * (1 - w) + np.maximum(r, r0 * (.94 if u < .5 else 0)) * w + flare * u
        out.append(np.stack([mid[0] + r * np.sin(turn), y, mid[1] - r * np.cos(turn)], 1))
    return np.array(out)


def round_limb(a, b, at, out, on="human_m", arm=True, turns=28, first=(0, 0, -1.), read=(-9, 9)):
    """Rings round a limb on his right, from place a toward place b: a cuff, a lame, a greave. at: how far along each ring is (0 at a,
    1 at b, less and more allowed). out: how far off the skin each lies, a number or one for each of the turns, counted from the way
    first points on over the outside. read: the limb is measured between these two only, and beyond them each ring is as the last
    one was (a cuff that runs down over a hand). Rows for sewn(); facing() turns them the right way, mirrored() makes the left one."""
    body = base(on)
    a, b = np.asarray(a, float), np.asarray(b, float)
    way = unit(b - a)
    side = unit(np.asarray(first, float) - way * (way @ np.asarray(first, float)))
    up = np.cross(way, side)
    up = up if up[0] > 0 else -up
    mine = ((body.arm > .5) if arm else (body.arm < .3)) & (body.sign > 0)
    q = sprinkle(body.p, body.tris[mine[body.tris].all(1)], size=.003)[0]
    ways = np.arange(turns) * 2 * np.pi / turns
    rows = []
    for t, o in zip(at, out):
        c = a + (b - a) * t
        d = q - (a + (b - a) * np.clip(t, *read))
        near = abs(d @ way) < .007
        x, y = d[near] @ side, d[near] @ up
        r = np.array([np.max(np.r_[x * np.cos(w) + y * np.sin(w), .001]) for w in ways])       # Its hull, seen along the limb.
        r = np.convolve(np.r_[r[-2:], r, r[:2]], [.1, .2, .4, .2, .1], "valid") + o
        rows.append(c + np.outer(r * np.cos(ways), side) + np.outer(r * np.sin(ways), up))
    return np.array(rows)


def mirrored(p, tris, corner, uvs):
    """The same on the other side."""
    return p * [-1, 1, 1], tris[:, ::-1], corner[:, ::-1], uvs


def facing(p, tris, corner, middle):
    """Turned so that it faces away from a place or places inside it (one, or one for each triangle)."""
    m = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]])
    if (m * (p[tris].mean(1) - middle)).sum() < 0:
        return tris[:, ::-1], corner[:, ::-1]
    return tris, corner


def round_the(cloud, mid, y, turns=48, wide=.006, hull=True):
    """How far a cloud of places reaches from a middle (x, z) at height y in each direction, 0 in front and on round his right."""
    from under_cloth import ring_of
    q = cloud[abs(cloud[:, 1] - y) < wide]
    return ring_of(q, mid, turns, hull)


# ---------------------------------------------------------------- carrying it over

@lru_cache(None)
def stand(body):
    """One body on its figure's bones: places, the way they face, weights, size and where its bones are."""
    B = BODIES
    p = B[body + "_p"].astype(float)
    w = np.zeros((len(p), len(NAMES)))
    np.put_along_axis(w, B[body + "_i"].astype(int), B[body + "_w"].astype(float), 1)
    new = rests(A / (body + "_gear.glb"))
    return p, normals(p, B["tris"].astype(int)), w, float(B[body + "_k"]), {n: new[n] for n in NAMES}


def flagged(path):
    """The bare body's own figure (under.py): places, triangles, picture corners, which garments hide a triangle and what it is, and
    which limb it is: 1 and 2 the left and right arm, 3 and 4 the legs, 0 the trunk. By corner: how far it draws in under a cloak."""
    data = path.read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    doc, at = json.loads(data[20:20 + size]), 28 + size
    prim = doc["meshes"][0]["primitives"][0]

    def rows(i):
        a = doc["accessors"][i]
        v = doc["bufferViews"][a["bufferView"]]
        t = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}[a["componentType"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(data, t, a["count"] * n, at + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, n)
    p, t, uv, flag = (rows(prim["attributes"][k]).astype(float) if k else rows(prim["indices"]).astype(int).reshape(-1, 3) for k in ("POSITION", None, "TEXCOORD_0", "TEXCOORD_1"))
    names = [doc["nodes"][i]["name"] for i in doc["skins"][0]["joints"]]
    return p, t, uv, np.floor(flag[t[:, 0]] * 8 + [0, .1]).astype(int), limbs(names, rows(prim["attributes"]["JOINTS_0"]), rows(prim["attributes"]["WEIGHTS_0"]))[t[:, 0]], ((flag[:, 0] * 8 % 1 - .03) / .94).clip(0, 1)


def limbs(names, joints, weights):
    """Which limb each corner hangs on: 1 and 2 the left and right arm, 3 and 4 the legs, 0 the trunk."""
    kind = np.array([0 if n[-1] not in "LR" or n == "Chest" else (3 if n.startswith(("Thigh", "Shin", "Boot")) else 1) + (n[-1] == "R") for n in names])
    share = np.stack([(weights * (kind[joints] == i)).sum(1) for i in range(5)], 1)
    share[:, 0] += .1
    return share.argmax(1)


@lru_cache(None)
def under(body):
    """What is already there: the bare body and its linen, the plain trousers over them, and the painted tunic and boots."""
    p, t, uv, flag, limb, deep = flagged(A / "under" / (body + ".glb"))
    sort = flag[:, 1]
    n = normals(p, t)
    bare = (sort == 0) | (sort == 1)
    out = {"skin": Surface(p, t[bare], n), "own": Surface(p, t[(sort == 0) & (limb != 1) & (limb != 2)], n)}
    # An arm hangs beside a hip, and what is on the one has nothing to do with the other.
    for i, name in enumerate(("trunk", "armL", "armR", "legL", "legR")):
        out[name] = Surface(p, t[bare & ((limb == i) if i else (limb != 1) & (limb != 2))], n)
        if i > 2:
            out[name + "_own"] = Surface(p, t[(sort == 0) & (limb == i)], n)
    if (sort == 2).any():
        out["hose"] = Surface(p, t[(sort == 2) | (sort == 3)], n)
        for i, name in ((3, "hoseL"), (4, "hoseR")):       # Legs may touch, and a boot is clear of its own only.
            out[name] = Surface(p, t[((sort == 2) | (sort == 3)) & (limb == i)], n)
    marks = cv2.imread(str(A / (body + "_gear_parts.png")), 0)
    q, tq, uq = surfaces(A / (body + "_gear.glb"))[0]
    ij = (uq[tq].mean(1) * marks.shape[0]).astype(int).clip(0, marks.shape[0] - 1)
    kind = np.round(marks[ij[:, 1], ij[:, 0]] / 60)
    for i, name in ((1, "tunic"), (2, "breeches"), (3, "boots")):
        if (kind == i).sum() > 50:
            out[name] = Surface(q, tq[kind == i])
            if name == "boots":                            # By side as well, for legs that touch.
                mid, x = (stand(body)[4]["BootL"][0] + stand(body)[4]["BootR"][0]) / 2, q[tq].mean(1)[:, 0]
                out["bootsL"], out["bootsR"] = Surface(q, tq[(kind == i) & (x < mid)]), Surface(q, tq[(kind == i) & (x >= mid)])
    return out, (p, t, uv, flag, limb, deep)


def moved(g, body):
    """The garment carried from the base to a body: every corner goes with the skin round it, turned and grown as that is, and a
    rigid piece in one. Gives places and weights."""
    b, (to, _, W, k, _) = base(g.on), stand(body)
    p, arm, reach, rigid = g.p, g.of["arm"], g.of["reach"], g.of["rigid"].astype(int)
    leg, side = b.leg, b.sign
    # The middle of a rigid piece speaks for all of it.
    ask, back = p.copy(), np.arange(len(p))
    for r in np.unique(rigid[rigid > 0]):
        ask[rigid == r] = p[rigid == r].mean(0)
    own = np.c_[ask, arm, reach, g.of["hang"]]
    own, back = np.unique(np.round(own, 5), axis=0, return_inverse=True)
    back = back.reshape(-1)
    out_p, out_w = np.zeros((len(own), 3)), np.zeros((len(own), len(NAMES)))
    turn, size, mid0, mid1 = np.zeros((len(own), 3, 3)), np.zeros(len(own)), np.zeros((len(own), 3)), np.zeros((len(own), 3))
    many = 240
    for a in range(0, len(own), 1500):
        q, qa, r, hang = own[a:a + 1500, :3], own[a:a + 1500, 3], own[a:a + 1500, 4], own[a:a + 1500, 5]
        far, i = b.tree.query(q, k=many)
        alone = np.nonzero(qa < .02)[0]
        if len(alone):
            far[alone], j = b.off_tree.query(q[alone], k=many)
            i[alone] = b.off[j]
        r = np.maximum(r, far[:, 0] * .6)                  # Something far out goes by more of what it is round.
        w = np.exp(-.5 * (far / r[:, None]) ** 2) + 1e-9 * np.exp(-far / .02)
        w = w * np.exp(-((b.arm[i] - qa[:, None]) / .28) ** 2)
        # An arm goes by itself, and so does a leg, unless the cloth hangs round both.
        s = np.where(abs(q[:, 0]) < .004, 0, np.sign(q[:, 0]))
        other = (side[i] * s[:, None] < 0) & ((b.arm[i] > .3) | (leg[i] > .5))
        w = w * np.where(other & (hang[:, None] <= 0), 1e-4, 1)
        w = w / w.sum(1, keepdims=True)
        x, y = b.p[i], to[i]
        c0, c1 = (w[..., None] * x).sum(1), (w[..., None] * y).sum(1)
        x, y = x - c0[:, None], y - c1[:, None]
        h = np.einsum("ni,nij,nik->njk", w, y, x)
        u, sg, vt = np.linalg.svd(h)
        d = np.sign(np.linalg.det(u @ vt))
        u[:, :, 2] *= d[:, None]
        sg[:, 2] *= d
        turn[a:a + 1500] = u @ vt
        size[a:a + 1500] = sg.sum(1) / np.maximum((w * (x ** 2).sum(-1)).sum(1), 1e-9)
        mid0[a:a + 1500], mid1[a:a + 1500] = c0, c1
        # Weights by a closer look.
        w = np.exp(-.5 * ((far - far[:, :1]) / .016) ** 2) * np.exp(-((b.arm[i] - qa[:, None]) / .28) ** 2) * np.where(other & (hang[:, None] <= 0), 1e-4, 1)
        w = w / w.sum(1, keepdims=True)
        out_w[a:a + 1500] = np.einsum("ni,nij->nj", w, W[i])
    # Bones far apart in size would make a plate of a Halfling as thin as paper: what stands off the skin keeps half of that.
    v = mid1[back] + np.einsum("nij,nj->ni", turn[back], p - mid0[back]) * size[back][:, None]
    w = out_w[back]
    h = g.of["hang"]
    if (h > 0).any():
        hips = np.zeros(len(NAMES))
        hips[NAMES.index("Hips")] = 1
        w = w * (1 - h[:, None]) + hips * h[:, None]
    return v, w


def fitted(g, body, rounds=5):
    """On this body, and clear of all that is under it."""
    v, w = moved(g, body)
    k = stand(body)[3]
    here = {**under(body)[0], **(g.beneath(body) if g.beneath else {})}
    rigid, one = g.of["rigid"].astype(int), g.one
    m = links(g.tris, len(v), one)
    sizes = .45 + .55 * k                                  # Cloth is no thinner for being small.
    gap, arm, left = g.of["gap"] * sizes, g.of["arm"], np.sign(g.p[:, 0]) < 0
    no = lambda i: np.where(i, gap, -9.)
    leg = (arm < .5) & (g.of["hang"] <= 0) & (g.p[:, 1] < .74)
    o = "_own" if g.legged else ""
    checks = [("armL", no((arm >= .5) & left)), ("armR", no((arm >= .5) & ~left)), ("legL" + o, no(leg & left)), ("legR" + o, no(leg & ~left)), ("own" if o else "trunk", no((arm < .5) & ~leg))]
    if g.coarse:                                           # A shoulder plate lies on the chest as well.
        checks.append(("skin", no((g.bones.sum(1) > 0) & (g.p[:, 1] > 1.33))))
    for name, gap in g.over.items():
        if name in here:
            f = gap(g) if callable(gap) else np.full(len(v), float(gap))
            checks.append((name, f * sizes))
    edges = np.unique(np.sort(one[np.concatenate([g.tris[:, [0, 1]], g.tris[:, [1, 2]], g.tris[:, [2, 0]]])], 1), axis=0) if g.coarse else None
    if g.coarse:
        # Not in an armpit, where the skin of an arm and of the chest face each other. steel: which places are a plate's.
        steel, deep = np.zeros(one.max() + 1, bool), np.zeros(one.max() + 1, bool)
        steel[one[g.tris[g.face["metal"] > .5]]] = True
        deep[one[(arm > .1) & (arm < .9)]] = True
        stuck, last, began = np.zeros(one.max() + 1, bool), np.zeros(one.max() + 1), np.zeros((one.max() + 1, 3))
        began[one] = v
        deep[one[g.p[:, 1] < .30]] = True                  # Nor at a hem, which has feet below it.
        edges = edges[steel[edges].all(1) | ~deep[edges].any(1)]
    for turn in range(rounds):
        n = normals(v, g.tris)
        whole = np.zeros((one.max() + 1, 3))
        np.add.at(whole, one, n)
        n = unit(whole)
        q = np.zeros((len(n), 3))
        q[one] = v
        need, go = np.zeros(len(q)), n.copy()
        for name, gap in checks:
            f = np.full(len(q), -9.)
            np.maximum.at(f, one, gap)
            i = np.nonzero(f > -1)[0]
            if not len(i):
                continue
            lack, way = np.zeros(len(q)), n.copy()
            d, way[i] = here[name].out(q[i])
            lack[i] = f[i] - d
            if g.coarse:                                   # The middle of an edge needs less room, and its two ends make it.
                e = edges[(f[edges] > -1).all(1)]
                d, there = here[name].out(q[e].mean(1))
                short = np.minimum(f[e].min(1), .003 * k) - d
                for c in (0, 1):
                    worse = short > lack[e[:, c]]
                    way[e[worse, c]] = there[worse]
                    np.maximum.at(lack, e[:, c], short)
            more = lack > need
            need = np.where(more, lack, need)
            go = np.where(more[:, None], way, go)
        need = np.clip(need, 0, .05 * k)
        if g.coarse:
            # What a push hasn't helped won't be helped by more of it: a leg that touches the other, or a fold.
            stuck |= (turn > 0) & (need > .002 * k) & (need > last * .85)
            need, last = np.where(stuck, 0, need), need
        if need.max() < .0004:
            break
        spread = need
        for i in range(12 if g.coarse else 3):             # A plate gives way as a whole, and shows no dent.
            wide = np.maximum(need, m @ spread)
            spread = wide if i < 3 else np.where(steel, wide, spread)
        way = unit(go + n)
        if g.coarse:
            for _ in range(4):
                way = np.where(steel[:, None], unit(way + 2 * (m @ way)), way)
        q = q + way * spread[:, None]
        if g.coarse:
            off = q - began
            far = np.linalg.norm(off, axis=1)
            q = np.where((steel & (far > .035 * k))[:, None], began + off * (.035 * k / np.maximum(far, 1e-9))[:, None], q)
        v = q[one]
        for r in np.unique(rigid[rigid > 0]):
            i = rigid == r
            push = (way[one[i]] * need[one[i]][:, None])
            j = np.argmax(need[one[i]])
            v[i] = v[i] - (way[one[i]] * spread[one[i]][:, None]) + push[j]
    if g.legged and "hose" in here:
        # Trousers stay inside the plain pair from the hips up, or they would come through what is made to go over those.
        high = g.p[:, 1] > .83
        d, way = here["hose"].out(v[high])
        off, _ = here["own"].out(v[high])
        back = np.clip(np.minimum(d + .001 * k, off - .0015 * k), 0, .03 * k) * smooth(.83, .88, g.p[high, 1])
        v[high] -= way * back[:, None]
        q = np.zeros((one.max() + 1, 3))
        q[one] = v
        v = q[one]
    # Weights evened out along the cloth, and one for all of a rigid piece.
    s = g.of["stiff"]
    keep = np.zeros((one.max() + 1, w.shape[1]))
    np.add.at(keep, one, w)
    keep /= np.bincount(one)[:, None]
    soft = keep
    for _ in range(6):
        soft = .5 * soft + .5 * (m @ soft)
    share = np.zeros(len(keep))
    share[one] = np.clip(s, .5, 1)
    w = (keep * (1 - share[:, None]) + soft * share[:, None])[one]
    for r in np.unique(rigid[rigid > 0]):
        w[rigid == r] = w[rigid == r].mean(0)
    for r in np.unique(s[s >= 2]):
        w[s == r] = w[s == r].mean(0)
    own = g.bones.sum(1) > 0
    w[own] = g.bones[own]
    return v, w / w.sum(1, keepdims=True)


def lit(g, v):
    """The way every corner of every triangle faces: smooth, but for edges sharper than the crease of its piece."""
    t = g.tris
    f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    fu = unit(f)
    key = g.one[t].ravel()
    of = np.repeat(np.arange(len(t)), 3)
    order = np.argsort(key, kind="stable")
    first = np.searchsorted(key[order], np.arange(key.max() + 2))
    limit = np.cos(np.radians(g.face["crease"]))
    out = np.zeros((len(key), 3))
    many = np.diff(first)
    # All corners with as many triangles round them at once.
    for c in np.unique(many[many > 0]):
        at = np.nonzero(many == c)[0]
        i = order[first[at][:, None] + np.arange(c)]
        a = of[i]
        near = np.einsum("nic,njc->nij", fu[a], fu[a]) >= limit[a][:, :, None]
        out[i.ravel()] = np.einsum("nij,njc->nic", near, f[a]).reshape(-1, 3)
    return unit(out)


# ---------------------------------------------------------------- what it hides, and what hides it

def covered(g, body, v, solid, group=None):
    """Which triangles of the bare body nobody can see for this garment, from a little below to well above. What is near an open
    edge stays, for when it moves. group: which piece each triangle is of."""
    group = np.zeros(len(solid)) if group is None else group
    p, t, uv, flag, limb, _ = under(body)[1]
    k, new = stand(body)[3:]
    c = sprinkle(v, solid, size=.0032 * k)[0]
    n = normals(p, t)
    cell = .0055 * k
    seen = np.zeros(len(p), bool)
    for up in np.radians([-32, -12, 12, 34, 58]):
        for turn in np.radians(np.arange(0, 360, 20)):
            d = np.array([np.sin(turn) * np.cos(up), np.sin(up), np.cos(turn) * np.cos(up)])
            u = np.array([np.cos(turn), 0, -np.sin(turn)])
            flat = np.stack([u, np.cross(d, u)], 1)
            a, q = np.floor((c @ flat) / cell).astype(int), np.floor((p @ flat) / cell).astype(int)
            low = np.minimum(a.min(0), q.min(0)) - 2
            size = np.maximum(a.max(0), q.max(0)) - low + 3
            deep = np.full(size, -9.)
            np.maximum.at(deep, (a[:, 0] - low[0], a[:, 1] - low[1]), c @ d)
            deep = cv2.erode(cv2.dilate(deep, np.ones((3, 3))), np.ones((3, 3)))
            seen |= (deep[q[:, 0] - low[0], q[:, 1] - low[1]] < p @ d + .001 * k) & (n @ d > -.10)
    one = together(p, 4)
    any_ = np.zeros(one.max() + 1)
    np.maximum.at(any_, one, seen.astype(float))
    ends = solid[~np.isin(group, g.inner)] if g.inner else solid
    e = rims(ends, together(v))
    if len(e):
        line = np.concatenate([v[e[:, 0]] * (1 - s) + v[e[:, 1]] * s for s in (0, .33, .67)])
        near = cKDTree(line).query(p)[0] < .012 * k
        np.maximum.at(any_, one, near.astype(float))
    if not g.open_below:
        # And what has the cloth right on it, well inside its edges, wherever a crease lets it be seen from. A limb that bends
        # would bring that out.
        m = sprinkle(v, solid, size=.006 * k)[0]
        far, i = cKDTree(m).query(p, k=12)
        off = m[i] - p[:, None]
        up = (off * n[:, None]).sum(-1)
        on = ((up > -.001 * k) & (up < .045 * k) & (np.linalg.norm(off - up[..., None] * n[:, None], axis=-1) < .010 * k)).any(1)
        if len(e):
            on &= cKDTree(line).query(p)[0] > .026 * k
        bare_ = np.ones(one.max() + 1)
        np.minimum.at(bare_, one, on.astype(float))
        any_[bare_ > 0] = 0
    hidden = (any_[one] == 0)[t].all(1)
    if g.inner:                                            # Close under one of those it is hidden too, though one might look down a collar at it.
        q, m = sprinkle(v, solid[np.isin(group, g.inner)], size=.004 * k)[:2]
        far, i = cKDTree(q).query(p)
        d = p - q[i]
        deep = (d * m[i]).sum(1)
        close = (deep < 0) & (far < .035 * k) & (np.linalg.norm(d - deep[:, None] * m[i], axis=1) < .006 * k)
        hidden |= close[t].all(1)
    if g.hand is not None:
        hidden |= g.hand.under(body, len(t))
    if g.slot == "Shirt":
        # The band of linen is under any shirt, also where a corner of it is a little further out.
        c = p[t].mean(1)
        hidden |= (flag[:, 1] == 1) & (c[:, 1] > new["Hips"][1] + .05 * k) & (cKDTree(sprinkle(v, solid, size=.006 * k)[0]).query(c)[0] < .025 * k)
        # An armpit is all creases, where something can be seen from somewhere, and a fold of skin may come out through the cloth.
        near = [(np.linalg.norm(c - new["Arm" + s], axis=1) < .19 * k) & (c[:, 1] < new["Arm" + s][1]) for s in "LR"]
        at_ = np.nonzero((near[0] | near[1]) & ~hidden)[0]
        if len(at_) and len(e):
            deep = Surface(v, solid).out(c[at_])[0]
            hidden[at_[(deep < .030 * k) & (deep > -.05 * k) & (cKDTree(line).query(c[at_])[0] > .035 * k)]] = True
    if g.hide:
        hidden |= g.hide(body, p[t].mean(1), v) & (flag[:, 1] < (4 if g.hose else 2))
    if g.skirted:
        # Legs of linen would come through it at every step.
        c = p[t].mean(1)
        ends = v[e].reshape(-1, 3)
        ends = ends[ends[:, 1] < new["ThighL"][1]]
        hidden |= (flag[:, 1] == 1) & (c[:, 1] < new["Hips"][1]) & (c[:, 1] > np.percentile(ends[:, 1], 5) + .03 * k)
    if isinstance(g.barefoot, tuple) and g.barefoot:
        # Trousers go into its upper edge, which leans as the shin does, and feet stay.
        r = rims(solid[np.isin(group, g.barefoot)], together(v))
        r = v[r].mean(1)
        r = r[r[:, 1] > np.median(r[:, 1])]
        c = p[t].mean(1)
        hidden |= (flag[:, 1] >= 2) & (flag[:, 1] <= 3) & (c[:, 1] < r[cKDTree(r[:, [0, 2]]).query(c[:, [0, 2]])[1], 1] - .010 * k)
    elif g.legged or g.slot == "Boots" and not g.barefoot:
        # Whatever is inside a boot or a trouser leg is gone, also where a paw or a calf is too big for it.
        c = p[t].mean(1)
        lean = np.where((limb == 3) | (limb == 4), limb, np.where(c[:, 0] < 0, 3, 4))
        one_ = together(v)
        # Trousers may have plates on them, with edges of their own: their first piece is the cloth.
        ends = v[rims(solid[group == 1] if g.legged else solid, one_)].mean(1) if len(e) else np.zeros((0, 3))
        low = np.sign(ends[ends[:, 1] < new["ThighL"][1] * .80, 0])
        if g.legged and len(e) and not ((low < 0).any() and (low > 0).any()):      # Each leg a piece of its own.
            ends = v[rims(solid, one_)].mean(1)
        for i, s in ((3, -1), (4, 1)):
            mine = ends[(np.sign(ends[:, 0] - (new["BootL"] + new["BootR"])[0] / 2) == s) & (ends[:, 1] < new["ThighL"][1] * (.80 if g.legged else 2))]
            if g.slot == "Boots":
                hidden |= (lean == i) & (flag[:, 1] < 5) & (limb != 1) & (limb != 2) & (c[:, 1] < np.median(mine[:, 1]) - .012 * k)
            else:
                top = np.percentile(ends[ends[:, 1] > new["ThighL"][1] * .9, 1], 10)
                hidden |= (lean == i) & (limb != 1) & (limb != 2) & (flag[:, 1] < 2) & (c[:, 1] > np.percentile(mine[:, 1], 10) + .012 * k) & (c[:, 1] < top - .012 * k)
        if g.legged:
            hidden |= flag[:, 1] == 1
        # A Minou's tail comes out of the seat, over everything. Nobody else has one, some have more seat than others, and none of it is linen.
        if body.startswith("fen"):
            root = (c[:, 2] > new["Hips"][2] + .16 * k) | (c[:, 2] > new["Hips"][2] + .09 * k) & (abs(c[:, 0] - new["Hips"][0]) < .04 * k)
            hidden &= ~(root & (c[:, 1] < new["Hips"][1] + .1 * k) & (c[:, 1] > .3 * k)) | (limb > 2) | (flag[:, 1] == 1)
    if g.spares:
        hidden &= ~g.spares(body)
    return hidden, t, uv


def tucked(g, body, v):
    """How far each corner draws in under the boots or the gloves that go over it, in metres, and what is inside them for certain."""
    k, new = stand(body)[3:]
    here = under(body)[0]
    off = np.maximum(here["skin"].out(v)[0] - .003 * k, 0)
    if g.tuck == "boots":
        line = LOW * k
        need = off * smooth(line + .055 * k, line + .012 * k, v[:, 1])
        gone = v[:, 1] < line - .012 * k
        if "boots" in here:
            top = float(BODIES[body + "_boots"])
            d = here["boots"].out(v)[0]
            inside = (v[:, 1] < top + .012 * k) & (d > -.006 * k)
            need = np.maximum(need, np.where(inside, d + .008 * k, 0))
            # Some calves are thicker than the painted boot. Trousers have taken the skin's place, so they may go in past it.
            off = off + np.where(inside & g.legged, .05 * k, 0)
    else:
        far = np.full(len(v), 9.)
        for s in "LR":
            a, b = new["Hand" + s], new["Elbow" + s]
            up = (v - a) @ (b - a) / np.linalg.norm(b - a)
            far = np.where(np.sign(v[:, 0]) == np.sign(a[0]), up, far)
        far = np.where(g.of["arm"] > .6, far, 9)
        need, gone = off * smooth(CUFFED * k + .030 * k, CUFFED * k - .005 * k, far), far < (CUFFED - .020) * k
    # In a boot the skin isn't drawn, and a thick calf is wider than some boots.
    need = np.minimum(need, off + (.03 * k * smooth(line + .055 * k, line + .012 * k, v[:, 1]) if g.tuck == "boots" else 0))
    need = np.where(g.of["stiff"] >= 2, 0, need)           # A strap or a knee cup goes over a boot as it is.
    one = g.one
    top_ = np.zeros(one.max() + 1)
    np.maximum.at(top_, one, need)
    m = links(g.tris, len(v), one)
    out = top_
    for _ in range(3):
        out = np.maximum(top_, m @ out)
    return np.minimum(out[one], off + (.03 * k if g.tuck == "boots" else 0)), gone


def over_tunic(body, c):
    """Which places the painted tunic hangs over for certain: well above the lowest of its hem all round."""
    new, k = stand(body)[4], stand(body)[3]
    if body == "fen_f":                                    # Open in front and behind.
        return c[:, 1] > new["Hips"][1] + .10 * k
    q = under(body)[0]["tunic"].q
    q = q[(q[:, 1] < new["Hips"][1] + .10 * k) & (abs(q[:, 0]) < abs(new["HandL"][0]) - .02 * k) & (q[:, 2] < new["Hips"][2] + .20 * k)]
    way = lambda p: ((np.arctan2(p[:, 0], -p[:, 2]) / (2 * np.pi) + .5) * 24).astype(int) % 24
    a = way(q)
    ends = np.array([np.percentile(q[a == i, 1], 4) if (a == i).sum() > 8 else np.nan for i in range(24)])
    return c[:, 1] > np.nanmedian(ends) + .016 * k


def drawn_in(g, body, v, n, cuts=("cloak_short", "cloak_long", "cloak_tails")):
    """How far each corner draws in under a cloak, and what no cloak lets anybody see."""
    k = stand(body)[3]
    rigid = g.of["rigid"].astype(int)
    limb = np.full(len(v), 9.)
    new = stand(body)[4]
    for s in "LR":
        for a, b in (("Arm", "Elbow"), ("Elbow", "Hand")):
            a, b = new[a + s], new[b + s]
            u = np.clip((v - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
            limb = np.minimum(limb, np.linalg.norm(v - a - np.outer(u, b - a), axis=1))
    far = .088 * k * g.deep
    most = np.minimum(far, far + (.62 * limb - far) * smooth(.30, .70, g.of["arm"]))
    into, lost = cloaked(body, v, n, g.tris, k, np.zeros(len(v)), most, cuts)
    for r in np.unique(rigid[rigid > 0]):
        into[rigid == r] = 0                               # Its corners look every way, so drawn in it would burst.
    return into / (DEEP * k * g.deep), lost


# ---------------------------------------------------------------- writing it

def glb(path, name, v, tris, uv, n, w, rest, more):
    """One skinned piece, its bones named as the figure's. n, uv, more (cloak, tuck, long back, tunic, painted boot): by triangle and corner."""
    more = more.reshape(-1, 5)
    key = np.c_[tris.reshape(-1, 1), np.round(uv.reshape(-1, 2), 5), np.round(n.reshape(-1, 3), 2), np.round(more, 3)]
    _, first, index = np.unique(key, axis=0, return_index=True, return_inverse=True)
    index, at_ = index.reshape(-1), tris.reshape(-1)[first]
    order = np.argsort(-w, 1)[:, :4]
    held = np.take_along_axis(w, order, 1)
    held /= held.sum(1, keepdims=True)
    bytes_ = np.round(held * 255).astype(int)               # A byte each, a quarter of the room, and together always 255.
    bytes_[:, 0] += 255 - bytes_.sum(1)
    bytes_ = bytes_.astype(np.uint8)
    data = [("POSITION", v[at_].astype("<f4"), "VEC3", 5126), ("NORMAL", n.reshape(-1, 3)[first].astype("<f4"), "VEC3", 5126),
            ("TEXCOORD_0", np.round((uv.reshape(-1, 2)[first] * [1, -1] + [0, 1]).clip(0, 1) * 65535).astype("<u2"), "VEC2", 5123), ("TEXCOORD_1", more[first, :2].astype("<f4"), "VEC2", 5126),
            ("COLOR_0", np.round(np.c_[more[first, 2:], np.ones(len(first))] * 255).astype(np.uint8), "VEC4", 5121),
            ("JOINTS_0", order[at_].astype(np.uint8), "VEC4", 5121), ("WEIGHTS_0", bytes_[at_], "VEC4", 5121)]
    blob, views, acc, at = b"", [], [], {}

    def put(a, kind, comp, target=None):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, **({"target": target} if target else {})})
        blob += a.tobytes()
        acc.append({"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": kind, **({"normalized": True} if what in ("COLOR_0", "TEXCOORD_0", "WEIGHTS_0") else {}), **({"min": a.min(0).tolist(), "max": a.max(0).tolist()} if kind == "VEC3" else {})})
        return len(acc) - 1
    for what, a, kind, comp in data:
        at[what] = put(a, kind, comp, 34962)
    what = ""
    small = len(at_) < 65536
    faces = put(index.astype("<u2" if small else "<u4"), "SCALAR", 5123 if small else 5125, 34963)
    bind = np.tile(np.eye(4), (len(NAMES), 1, 1))
    for i, b in enumerate(NAMES):
        bind[i, 3, :3] = -rest[b]
    inverse = put(bind.reshape(-1, 16).astype("<f4"), "MAT4", 5126)
    k = len(NAMES)
    d = {"asset": {"version": "2.0", "generator": "tools/looks/wear.py"}, "scene": 0, "scenes": [{"nodes": [k + 1]}],
         "nodes": [{"name": b, "translation": np.round(rest[b], 6).tolist()} for b in NAMES] + [{"name": name, "mesh": 0, "skin": 0}, {"name": "WornRig", "children": list(range(k + 1))}],
         "meshes": [{"name": name, "primitives": [{"attributes": at, "indices": faces, "material": 0}]}],
         "materials": [{"name": "Worn", "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": .85}}],
         "skins": [{"joints": list(range(k)), "inverseBindMatrices": inverse}], "bufferViews": views, "accessors": acc, "buffers": [{"byteLength": len(blob)}]}
    text = json.dumps(d, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    return len(at_)


def gentle(g, v, into, most, out, deep, slope=.6):
    """Next to a place that may not draw in far, the others don't either: more than so much of the way between them would tear the cloth.
    And what another piece lies over goes in with it, or it would come through. most: how far each may. out: how far it is off the skin."""
    one = g.one
    piece = np.zeros(len(v), int)
    piece[g.tris.ravel()] = np.repeat(g.face["group"].astype(int), 3)
    far, i = cKDTree(v).query(v, k=24)
    drawn = np.zeros(len(v), bool)
    drawn[g.tris[g.face["hidden"] == 0]] = True
    gap = out[i] - out[:, None]
    above = (piece[i] != piece[:, None]) & drawn[i] & (gap > .001) & (far < gap + .25 * deep)
    into = np.minimum(np.maximum(into, np.where(above, into[i] - .5 * gap / deep, 0).max(1)), most)
    e = np.unique(np.sort(one[np.concatenate([g.tris[:, [0, 1]], g.tris[:, [1, 2]], g.tris[:, [2, 0]]])], 1), axis=0)
    e = e[e[:, 0] != e[:, 1]]
    at = np.zeros((one.max() + 1, 3))
    at[one] = v
    step = slope * np.linalg.norm(at[e[:, 0]] - at[e[:, 1]], axis=1) / deep
    if g.sinks:                                            # An edge on bare skin goes along with what has to go in beside it.
        high = np.zeros(len(at))
        np.maximum.at(high, one, into)
        for _ in range(12):
            was = high.copy()
            np.maximum.at(high, e[:, 0], was[e[:, 1]] - step)
            np.maximum.at(high, e[:, 1], was[e[:, 0]] - step)
        into = np.minimum(np.maximum(into, high[one]), most)
    low = np.full(len(at), 9.)
    np.minimum.at(low, one, into)
    for _ in range(12):
        was = low.copy()
        np.minimum.at(low, e[:, 0], was[e[:, 1]] + step)
        np.minimum.at(low, e[:, 1], was[e[:, 0]] + step)
    return np.minimum(into, low[one])


@lru_cache(None)
def throat(body):
    """How high the middle of a cloak's collar lies in front. A shirt that shows above it would only be shreds of a neckline."""
    from under import thick
    k, new = stand(body)[3:]
    high = []
    for cut in ("cloak_short", "cloak_long", "cloak_tails"):
        c = thick(*surfaces(A / ("%s_%s.glb" % (body, cut)))[0][:2], 40)
        y = np.sort(c[(abs(c[:, 0]) < .02 * k) & (c[:, 2] < new["Head"][2] - .03 * k) & (c[:, 1] > new["Chest"][1]), 1])[::-1]
        end = np.nonzero(-np.diff(y) > .012 * k)[0]
        low = y[end[0]] if len(end) else y[-1]
        high.append(y[0] - min((y[0] - low) / 2, .055 * k))
        # Its brooch is always a little above that. The cloth of a collar may go up to the ears.
        uv, t = surfaces(A / ("%s_%s.glb" % (body, cut)))[0][2:0:-1]
        c = uv[t].mean(1)
        q = surfaces(A / ("%s_%s.glb" % (body, cut)))[0][0][t[(c[:, 1] >= .5) & (c[:, 0] > .79)]]
        if len(q):
            pin = q[..., 1].mean()
            high[-1] = np.clip(high[-1], pin - .05 * k, pin - .02 * k)
    return min(high)


def hung_over(body, v):
    """How much of every cloak there is hangs before these places, as seen from in front: 0 where one leaves them open, 1 under all."""
    from under import thick
    k = stand(body)[3]
    got = []
    for cut in ("cloak_short", "cloak_long", "cloak_tails"):
        c = thick(*surfaces(A / ("%s_%s.glb" % (body, cut)))[0][:2], 40)
        tree = cKDTree(c[:, :2])
        before = np.array([np.mean([bool((c[tree.query_ball_point(p[:2] + [x, y], .005 * k), 2] < p[2]).any()) for x, y in ((0, 0), (-.010 * k, 0), (.010 * k, 0), (0, .010 * k), (0, -.010 * k))]) for p in v])
        got.append(before)
    return np.min(got, 0)


def scraps(t, gone, few=40):
    """What is left over of a piece when the rest of it isn't drawn: an island of few triangles would hang there by itself."""

    def islands(some):
        q = t[some]
        m = max(t.max() + 1, 1)
        net = sparse.coo_matrix((np.ones(3 * len(q)), (q.ravel(), np.roll(q, -1, 1).ravel())), (m, m))
        label = connected_components(net, directed=False)[1][q[:, 0]]
        out = np.zeros(len(t), int)
        out[some] = np.bincount(label)[label]
        return out
    now = islands(~gone)
    return ~gone & (now < few) & (now < .5 * islands(np.ones(len(t), bool)))


@lru_cache(2)
def placed(g, body):
    """Where its corners lie on a body, and what they hang on."""
    v, w = g.fit(body) if g.fit else fitted(g, body)
    return g.mend(body, v, w) if g.mend else (v, w)


def dress(g, body, skirted=False):
    """One garment on one body, written out. skirted: once more, as it is tucked into a skirt, for the same places of the body."""
    v, w = placed(g, body)
    left = slice(None)
    if skirted:
        v, w, left = g.tucked_in(body, v, w)
    n = lit(g, v)
    if g.light:
        n = g.light(v, n)
    if g.facing:
        n = g.facing(body, n.reshape(-1, 3, 3)).reshape(-1, 3)
    k, rest = stand(body)[3:]
    deepest = DEEP * k * g.deep
    t = g.tris
    high = np.zeros(len(t), bool)
    free = body in OPEN and g.slot == "Shirt" and g.under_cloak and not g.coarse
    if g.slot == "Shirt" and g.under_cloak and not free:
        high = (v[t].mean(1)[:, 1] > throat(body)) & (g.of["arm"][t].max(1) < .5)
    if g.hand is not None:
        whole_v, whole_t = g.hand.put_on(g, body, v, t, g.uv, n.reshape(-1, 3, 3), w, np.zeros((len(t), 3, 5)))[:2]
        hidden, ut, uuv = covered(g, body, whole_v, whole_t)
    else:
        there = (g.face["hidden"] != 1) & ~high            # What is not drawn under a cloak hides nothing, or there would be a hole then.
        hidden, ut, uuv = covered(g, body, v, t[there], g.face["group"][there])
    # Without a cloak all of a shirt is there, and what lies under its collar would come through that. A tabard's skirts
    # and a coif's mantle move about over what is under them, and hide nothing.
    plain = hidden if g.hand is not None or there.all() or g.slot != "Shirt" else hidden | covered(g, body, v, t, g.face["group"])[0]
    if g.slot == "Shirt" and not (g.hand is not None or there.all()):
        from wear_collar import lies_over, shows, under_collar
        bp, bt = under(body)[1][:2]
        plain &= hidden | ~shows(bp, bt, plain & ~hidden, v, t, stand(body)[4]["Chest"][1], k)
    whole = np.zeros((g.one.max() + 1, 3))
    np.add.at(whole, g.one, normals(v, g.tris) if not g.light else np.stack([np.bincount(g.tris.ravel(), n.reshape(-1, 3)[:, c], len(v)) for c in range(3)], 1))
    more, t = np.zeros((len(g.tris), 3, 5)), g.tris
    if g.under_cloak and "--draft" not in sys.argv:
        if g.sinks:                                        # What is turned in at its edge, and isn't drawn then, has no say in which way that goes.
            whole, outer = np.zeros_like(whole), t[g.face["rim"] == 0]
            np.add.at(whole, g.one, normals(v, outer))
        way = unit(whole)[g.one]
        draw = g.cloaked or (lambda *a: drawn_in(g, *a))
        into, lost = draw(body, v, way)
        # No further than the skin under it goes, where that is drawn, and what lies over something else stays over it.
        p_, _, _, _, _, deep = under(body)[1]
        shown = np.unique(ut[~hidden])
        d, i = cKDTree(p_[shown]).query(v)
        out_ = np.maximum(under(body)[0]["skin"].out(v)[0], 0)
        most = np.where(d < .03 * k + 1.5 * out_, deep[shown][i] / g.deep + np.maximum(.65 * out_ - .002 * k, 0) / deepest, 9)
        if g.sinks:
            # Beside bare skin it goes in just as that does, and out of sight a little further: where it is seen it lies on her.
            far, i = cKDTree(p_[shown]).query(v, k=5)
            near = 1 / (far + .002 * k) ** 2
            even = (deep[shown][i] * near).sum(1) / near.sum(1)
            most = np.where(most < 9, even / g.deep + np.maximum(.65 * out_ - .002 * k, 0) / deepest + hung_over(body, v) * np.minimum(3 * even / g.deep, g.sinks * k / deepest), 9)
        into = into if g.cloaked else gentle(g, v, into, most, out_, deepest)
        # What would be torn by it, as an edge that is turned in, isn't drawn there either.
        side = lambda p: np.linalg.norm(p - np.roll(p, -1, 1), axis=2).max(1)
        torn = side(v[t] - n.reshape(-1, 3, 3) * (np.clip(into, 0, 1) * deepest)[t][..., None]) > side(v[t]) * 1.6 + .012 * k
        torn |= ((into[t] > .10) & ((n.reshape(-1, 3, 3) * way[t]).sum(-1) < .72)).any(1)
        torn &= (into[t].max(1) > .3) & (g.cloaked is None) & (not g.coarse)
        torn |= (g.face["rim"] > 0) & (into[t].max(1) > .03)
        if g.coarse:                                       # Nor what bends sharply: its corners would go different ways.
            face, flat = np.zeros((g.one.max() + 1, 3)), t[g.face["rim"] == 0]
            np.add.at(face, g.one, normals(v, flat))
            torn |= (into[t].max(1) > .06) & ((n.reshape(-1, 3, 3) * unit(face)[g.one][t]).sum(-1).min(1) < .82)
        gone = lost[t].all(1) | torn | high | (g.face["hidden"] > 0)
        if g.fills:
            band = g.face["hidden"] > 0
            # The two sides of a neckband would draw in apart. Only the outer one can be seen, and only where a cloak is open.
            # A Minou's chest is so deep that theirs would come out through the cloak.
            inner = (n.reshape(-1, 3, 3).mean(1) * (v[t].mean(1) - [0, 0, rest["Head"][2]]) * [1, 0, 1]).sum(1) < .01 * k
            near = gone & (v[t][..., 1].min(1) > throat(body) - .12 * k) & ~(band & (inner | (abs(v[t][..., 0]).max(1) > .065 * k) | body.startswith("fen")))
            over = [surfaces(A / ("%s_%s.glb" % (body, c)))[0][:2] for c in ("cloak_short", "cloak_long", "cloak_tails")]
            gone &= ~under_collar(v - way * (np.clip(into, 0, 1) * deepest)[:, None], t, near, over, rest["Head"][2] - .01 * k, k)
        gone |= scraps(g.one[t], gone)
        if free:          # No skin is left out under what isn't drawn there itself, nor right beside it: an edge goes in a little.
            hidden &= covered(g, body, v, t[~gone], g.face["group"][~gone])[0] & (cKDTree(v[t[gone]].mean(1)).query(p_[ut].mean(1))[0] > .016 * k)
        if g.fills:                                        # Drawn in it may lie deeper than the skin does: what it is over isn't drawn then either.
            hidden |= lies_over(*under(body)[1][:2], ~hidden, v, t[~gone], stand(body)[4]["Chest"][1], k)
        more[..., 0] = np.clip(into, 0, 1)[t] + 2 * gone[:, None]
        more[..., 2] = np.clip(np.maximum(into, draw(body, v, way, ("fall_long", "fall_tails"))[0]), 0, 1)[t]
    if g.slot == "Pants" and not g.tucks:                  # What the painted tunic hangs over is not drawn with it.
        more[..., 3] = over_tunic(body, v[t].mean(1))[:, None]
        # And what a painted boot is worn over: a calf is often wider than those, and would come through.
        more[..., 4] = ((v[t].mean(1)[:, 1] < float(BODIES[body + "_boots"]) - .022 * k) & (g.of["stiff"][t].max(1) < 2))[:, None]
    if g.slim:
        more[..., 0], more[..., 1] = (np.clip(a / (DEEP * k), 0, 1)[t] for a in g.slim(body, v))
    if g.tucks:
        more[..., 1] = np.clip(g.tucks(body, v) / deepest, 0, 1)[t]
    elif g.tuck:
        tuck, gone = tucked(g, body, v)
        more[..., 1] = np.clip(tuck / deepest, 0, 1)[t] + 2 * gone[t].all(1)[:, None]
        more[g.face["under"] == 1, :, 1], more[g.face["under"] == 2, :, 1] = 0, 2
    out = OUT / g.name
    out.mkdir(parents=True, exist_ok=True)
    uv, n = g.uv, n.reshape(-1, 3, 3)
    if g.hand is not None:
        v, t, uv, n, w, more = g.hand.put_on(g, body, v, t, uv, n, w, more)
    many = glb(out / (body + ("_tucked" if skirted else "") + ".glb"), g.name, v, t[left], uv[left], n[left], w, rest, more[left])
    if skirted:
        return "%s on %s, tucked in: %d triangles, %d corners" % (g.name, body, left.sum(), many)
    t, uv = ut, uuv
    ij = (uv[t].mean(1) * MARKS).astype(int).clip(0, MARKS - 1)
    marks = np.zeros((MARKS, MARKS), np.uint8)
    some = plain & ~hidden                                 # Grey: hidden, but not under a cloak (under.gd).
    marks[ij[some, 1], ij[some, 0]] = 100
    marks[ij[hidden, 1], ij[hidden, 0]] = 255
    marks = cv2.dilate(marks, np.ones((3, 3), np.uint8))
    marks[ij[some, 1], ij[some, 0]] = 100
    marks[ij[~plain, 1], ij[~plain, 0]] = 0
    cv2.imwrite(str(out / (body + "_hides.png")), marks, [cv2.IMWRITE_PNG_COMPRESSION, 9] + ([] if some.any() else [cv2.IMWRITE_PNG_BILEVEL, 1]))
    return "%s on %s: %d triangles, %d corners, hides %d" % (g.name, body, len(g.tris), many, hidden.sum())


@lru_cache(None)
def made(module):
    """Every garment of a set, whole."""
    return [f().done() for f in importlib.import_module("wear_" + module).GARMENTS]


def one(job):
    module, i, body = job
    try:
        g = made(module)[i]
        return "\n".join([dress(g, body)] + ([dress(g, body, True)] if g.tucked_in and body in WOMEN else []))
    except Exception:
        import traceback
        return "%s\n%s" % (job, traceback.format_exc())


def main(module, who=(), painted=True, only=(), shaped=True):
    from wear_paint import paint
    all_ = made(module)
    pick = [i for i, g in enumerate(all_) if not only or g.name in only]
    if painted:
        paint([all_[i] for i in pick], all_)
    jobs = [(module, i, b) for i in pick for b in all_[i].who if shaped and (not who or b in who)]
    with ProcessPoolExecutor(4) as pool:
        for line in pool.map(one, sorted(jobs, key=lambda j: j[2])):
            print(line, flush=True)


if __name__ == "__main__":
    # --shape: the shapes alone, the pictures stay. --paint: the pictures alone. --draft: ten times as fast, and wrong under a cloak.
    main(sys.argv[1], [a for a in sys.argv[2:] if a in EVERYBODY], "--shape" not in sys.argv, [a for a in sys.argv[2:] if a not in EVERYBODY and not a.startswith("--")], "--paint" not in sys.argv)
