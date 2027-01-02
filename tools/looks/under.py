"""The plain body under the clothes (docs/clothing.md): bare skin and linen underwear, shown wherever a garment is off.

    python3 tools/makehuman.py <cache>                      # fetches and checks the CC0 anatomy, once
    python3 tools/looks/under.py <cache> human_m ...

under_fit.py fits an anatomy to the creator's painted body from the front, the side and the back. under_cloth.py cuts the
shorts, the band round the women's chest and a pair of trousers over it. under_neck.py takes the neck up to the heads. Here they
are put on the figure's bones, given to the garments that hide them, and painted from the same three views (Paint). under_hands.py
sews the figure's own hands to the arms. The head stays the figure's. Writes, into game/art/painted: under/<body>.glb, _color.jpg, _relief.jpg, _look.png (green for skin, as
the other looks), .json (the line the head meets the neck along) and <body>_gear_parts.png, which garment each triangle of the
clothed figure belongs to: 1 shirt, 2 trousers, 3 boots. A corner's second UV says which garments hide it (1 shirt, 2 trousers,
4 boots, in eighths; 6 on skin and 3 on the shorts: only when both are off;
in the rest of the eighth, how far it draws in under a cloak) and what it is (0 skin and band, 1 shorts, 2 trousers, 3 the ends of
those that go into boots, 4 the edge of a boot, 5 of the tunic, in eighths,
and half an eighth more for what no cloak lets anybody see).
"""
import json
import struct
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import cv2
import numpy as np
from scipy import ndimage
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent)]
import under_beast  # noqa: E402
import under_cloth  # noqa: E402
import under_hands  # noqa: E402
import under_hide  # noqa: E402
import under_neck  # noqa: E402
from gear_mend import surfaces  # noqa: E402
from face_bodies import BODIES  # noqa: E402
from face_cut import WIDE, colours  # noqa: E402
from lib import A, doc, pm  # noqa: E402
from under_fit import EDGES, Fit, depth, smooth  # noqa: E402

OUT = A / "under"
SIZE = 1024
DEEP = .09            # The most that anything draws in under a cloak, on somebody of 1.80 m (game/under.gd).
# The bare skin of each figure's own picture (game/painted.gd BARE), so that one tint serves both. feet: always barefoot.
SKIN = {"human_m": (.599, .403, .284), "human_f": (.567, .363, .243), "elf_m": (.624, .421, .302), "elf_f": (.685, .484, .386),
        "dwarf_m": (.706, .459, .343), "dwarf_f": (.643, .415, .298), "halfling_m": (.665, .429, .276),
        "halfling_f": (.623, .385, .248), "zo_m": (.542, .351, .224), "zo_f": (.584, .364, .227)}
BAREFOOT = ("halfling_m", "halfling_f", "thoom_m", "thoom_f")
BEASTS = under_beast.PEOPLE
# How the sleeves of the clothed figures share a forearm among its bones, from the elbow (0) to the wrist (1): the twist of the
# hand runs up the arm. Arm, Elbow, Roll1, Roll2, Hand.
TWIST = ([-.3, -.1, 0, .1, .25, .4, .5, .6, .75, .9, 1, 1.08],
         [[1, 0, 0, 0, 0], [.92, .08, 0, 0, 0], [.72, .28, 0, 0, 0], [.4, .5, .1, 0, 0], [.03, .5, .47, 0, 0], [0, .1, .82, .08, 0],
          [0, 0, .75, .25, 0], [0, 0, .53, .47, 0], [0, 0, .15, .85, 0], [0, 0, 0, 1, 0], [0, 0, 0, .4, .6], [0, 0, 0, 0, 1]])


# A body stands by where the chins of its faces are, and all that is worn was cut to it. The Alder men have had other jaws since
# (docs/art/looks/faces/README.md), so how high the chin was and how far forward is kept: only his neck is another, not his hips.
# The Dwarf man's lips were taken for his chin (chin), 5 cm too high, and his shoulders, collars and armour stand by that.
STOOD = {"elf_m": (1.6563, -.1276), "dwarf_m": (1.2390940209991101, -.11695421696332908)}


# Whose chin hangs in front of his chest, no higher than his shoulders. His neck goes on up inside the jaw to where it was taken to
# end (STOOD), and his heads end lower down, where their own throats go into the skin (under_neck.sunk).
SUNK = {"dwarf_m"}


# Whose neck goes on up past where the painted one ends, into the painting's jaw, and is given plain skin there (calmed).
CALM = {"elf_m"}


def chin(body):
    """The middle of the heads, x and z, how high the chin is and how far forward (z), as the middle one of the five has it."""
    x, z, wide = BODIES[body]["neck"]
    k = BODIES[body]["rest"]["Head"][1] / 1.573
    move = under_neck.bones(A / (body + "_gear.glb")) - under_neck.bones(A / "faces" / (body + "_1.glb"))
    x, z = x + move[0][0], z + move[0][2]
    high = BODIES[body]["rest"]["Head"][1] + move[0][1] - under_neck.lowered(body)
    low, tip = [], []
    clouds = [thick(*under_neck.head_of(body, f)[:2], 12) for f in range(1, 6)]
    for q in clouds:
        along, turn, reach, _ = around(q, np.array([x, 0, z]), np.array([0, 1., 0]), np.array([0, 0, -1.]))
        # A chin stands out half as far again as the neck is wide. Not from the Dwarf man's, which is too thick for that.
        low.append(np.percentile(along[(abs(turn) < 12) & (reach > (.13 * k if body in SUNK else wide * 1.5)) & (along > high - .06 * k)], 1))
    low = np.median(low)
    for q in clouds:
        i = (abs(q[:, 0] - x) < .02 * k) & (q[:, 1] > low + .005 * k) & (q[:, 1] < low + .035 * k)
        tip.append(np.percentile(q[i, 2], 2))
    return x, z, low, np.median(tip)


def rests(path):
    """Where every bone of a figure is at rest, in the game's space."""
    j, d, base = doc(path)
    skin = next(j["skins"][n["skin"]] for n in j["nodes"] if n.get("name") == "Outfit")
    a = j["accessors"][skin["inverseBindMatrices"]]
    v = j["bufferViews"][a["bufferView"]]
    m = np.frombuffer(bytes(d), "<f4", 16 * a["count"], base + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, 4, 4)
    return {j["nodes"][n]["name"]: np.linalg.inv(m[i].T.astype(float))[:3, 3] for i, n in enumerate(skin["joints"])}


def normals(p, tris):
    m = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]])
    out = np.zeros_like(p)
    for k in range(3):
        np.add.at(out, tris[:, k], m)
    return out / np.maximum(np.linalg.norm(out, axis=1), 1e-12)[:, None]


def parts(body):
    """Which garment each triangle of the clothed figure goes with. What no dye touches (belts, laces, pouches, bare arms
    and chests) goes with the garment it touches. The hands belong to none."""
    uv, joints, weights, tris, bones, p = pm.load(A / (body + "_gear.glb"))
    dye = cv2.imread(str(A / (body + "_gear_dye.png")), -1)[..., [2, 1, 0]] / 255.
    own = colours(dye, uv[tris])
    c = p[tris].mean(1)
    of = lambda *names: sum([(weights * (joints == bones.index(n))).sum(1) for n in bones if n.startswith(names)], np.zeros(len(p)))[tris].mean(1)
    # A scrap of a belt that moves with a hand is not a hand.
    hand_ = rests(A / (body + "_gear.glb"))["HandL"]
    stray = (abs(c[:, 0]) < abs(hand_[0]) * .62) | (c[:, 1] > hand_[1] + .22 * hand_[1])
    kind = np.where(own.max(1) > .5, own.argmax(1) + 1, 0)
    hand = of("Hand", "Index", "Middle", "Ring", "Little", "Thumb") > .55
    hand &= ~stray
    known = kind > 0
    # Across the seams of the picture by nearness; the waist is the shirt's.
    far, i = cKDTree(c[known]).query(c[~known], k=7)
    vote = kind[known][i]
    kind[~known] = [np.bincount(v, minlength=4).argmax() for v in vote]
    # Nothing up there is a boot.
    hips = rests(A / (body + "_gear.glb"))
    kind[(kind == 3) & (c[:, 1] > hips["ShinL"][1] * 1.35)] = 2
    kind[(kind == 2) & (c[:, 1] > hips["Hips"][1] * 1.12)] = 1
    # An arm is the shirt's, however near the trousers it hangs.
    kind[(of("Arm", "Elbow", "Roll", "Hand") > .5) & (kind > 1)] = 1
    kind[hand] = 0
    if body in BAREFOOT:
        kind[kind == 3] = 2
    # A tail comes out of a slit in the tunic, and goes when that does: the bare body has one that comes out of the seat.
    kind[of("Tail") > .02] = 1
    return uv, tris, p, kind, hand


def hemmed(c, lowest, kind, new, k, sleeve, whole):
    """The tunic's edge evened out: where it was cut from the trousers it hung over, it was left in tatters. Gives how high it
    is whole all round, how low most of it hangs, and which triangles hang from the belt. whole: one that is open by design, and
    stays as it is."""
    trunk = (kind == 1) & (sleeve < .2) & (abs(c[:, 0]) < abs(new["HandL"][0]) - .02 * k)
    skirt = trunk & (c[:, 1] < new["Hips"][1] + .10 * k)
    way = ((np.arctan2(c[:, 0], -c[:, 2]) / (2 * np.pi) + .5) * 24).astype(int) % 24
    ends = np.array([np.percentile(c[skirt & (way == i), 1], 4) if (skirt & (way == i)).sum() > 8 else np.nan for i in range(24)])
    hem = np.nanpercentile(ends, 95) + .004 * k
    hang = np.nanmedian(ends)
    if not whole:
        kind[skirt & ((c[:, 1] < hem) | (lowest < hang))] = 2
    return hem, hang, trunk & (kind == 1) & (c[:, 1] < hang + .24 * k)


def halves(new, beast):
    """Which half of the figure places on the legs are on: -1 its left, 1 its right. The Minou woman's left foot stands right on
    the middle line."""
    if not beast:
        return lambda q: np.sign(q[..., 0])
    at = [(new[n + "L"] + new[n + "R"])[:2] / 2 for n in ("Boot", "Shin", "Thigh")]
    return lambda q: np.where(q[..., 0] < np.interp(q[..., 1], [a[1] for a in at], [a[0] for a in at]), -1., 1.)


def topped(c, kind, new, k, side):
    """The same for the boots, by leg: how high each is whole all round, how high most of it goes, along the shin from the
    ankle, and the axis. What stands up above that goes with the trousers."""
    out = {}
    for s in "LR":
        at, way = new["Boot" + s], new["Shin" + s] - new["Boot" + s]
        way = way / np.linalg.norm(way)
        mine = (kind == 3) & (side == (-1 if s == "L" else 1))
        along, turn, _, _ = around(c, at, way, np.array([1., 0, 0]))
        mine &= along > .10 * k
        tops = np.array([np.percentile(along[i], 96) if (i := mine & (abs((turn - a + 180) % 360 - 180) < 12)).sum() > 4 else np.nan for a in range(-180, 180, 15)])
        whole, most = np.nanpercentile(tops, 4), np.nanpercentile(tops, 60)
        kind[mine & (along > most - .004 * k)] = 2
        out[s] = max(whole, most - .10 * k), most, at, way, mine
    return out


def cloaked(body, p, n, tris, k, free, most, cuts=("cloak_short", "cloak_long", "cloak_tails")):
    """How far each place has to draw in, along the way it faces, to lie inside whatever cloak is worn: the cloaks were cut to
    go over a shirt. free: where nothing may move. most: how far any may, or a thin arm would be drawn through itself. Little
    by little round about, so that no step shows. And which places nobody can see under any of the cloaks."""
    need = np.zeros(len(p))
    tree = cKDTree(p)
    cloths = []
    for cut in cuts:
        q, t = surfaces(A / ("%s_%s.glb" % (body, cut)))[0][:2]
        # The long ones have a back of their own, which covers but is not what a shoulder has to fit into.
        back = A / ("%s_%s.glb" % (body, cut.replace("cloak", "fall")))
        c = np.concatenate([thick(q, t, 60)] + ([thick(*surfaces(back)[0][:2], 60)] if back.exists() else []))
        cloths.append(c[np.unique(np.floor(c / (.0045 * k)).astype(int), axis=0, return_index=True)[1]])
        c = thick(q, t, 14)
        m = np.repeat(np.cross(q[t[:, 1]] - q[t[:, 0]], q[t[:, 2]] - q[t[:, 0]])[None], 14, 0).reshape(-1, 3)
        m /= np.maximum(np.linalg.norm(m, axis=1), 1e-12)[:, None]
        out = c - np.stack([0 * c[:, 0], c[:, 1] - .12 * k, 0 * c[:, 0] + np.median(q[:, 2])], 1)
        m *= np.where((m * out).sum(1) < 0, -1, 1)[:, None]
        # Along the way a place faces, how far off the inmost of the cloth is.
        for i, near in enumerate(tree.query_ball_point(c, .10 * k)):
            near = np.array(near, int)
            if not len(near):
                continue
            d = c[i] - p[near]
            s = (d * n[near]).sum(1)
            ok = (np.linalg.norm(d - s[:, None] * n[near], axis=1) < .013 * k) & (n[near] @ m[i] > .3) & (s < .036 * k)
            need[near[ok]] = np.maximum(need[near[ok]], .036 * k - s[ok])
    proud = need.copy()
    need = np.minimum(need, most) * (1 - free)
    e = np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]])
    # The same place may be two corners, where two pieces meet.
    _, one = np.unique(np.round(p, 4), axis=0, return_inverse=True)
    one = one.reshape(-1)
    many = one.max() + 1
    top = np.zeros(many)
    np.maximum.at(top, one, need)
    e = np.unique(one[np.concatenate([e, e[:, ::-1]])], axis=0)
    e = e[e[:, 0] != e[:, 1]]
    link = lambda e: coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (many, many)).tocsr()
    each = np.maximum(np.asarray(link(e).sum(1)).ravel(), 1)
    # Not across a crease: drawn in, skin that faces the other way would come out through the cloth.
    way = np.zeros((many, 3))
    np.add.at(way, one, n)
    way /= np.maximum(np.linalg.norm(way, axis=1), 1e-9)[:, None]
    same = link(e[(way[e[:, 0]] * way[e[:, 1]]).sum(1) > .45])
    out = top.copy()
    for _ in range(14):
        out = np.maximum(top, same @ out / each)
    out = np.minimum(out[one], most) * (1 - free)
    # Looked at from all round, from a little below to well above: seen wherever no cloth is in front, for any of the cloaks.
    # Cloth a little behind counts as well, or what comes through it would be taken for seen.
    drawn, seen = p - n * out[:, None], np.zeros(len(p), bool)
    cell, left = .006 * k, np.maximum(proud - out, 0)          # What could not be drawn in all the way.
    for up in np.radians([-10, 12, 34, 56]):
        for turn in np.radians(np.arange(0, 360, 24)):
            d = np.array([np.sin(turn) * np.cos(up), np.sin(up), np.cos(turn) * np.cos(up)])
            u = np.array([np.cos(turn), 0, -np.sin(turn)])
            flat = np.stack([u, np.cross(d, u)], 1)
            ij = np.floor((drawn @ flat) / cell).astype(int)
            low = ij.min(0) - 2
            size = ij.max(0) - low + 3
            for c in cloths:
                at = np.floor((c @ flat) / cell).astype(int) - low
                ok = ((at >= 0) & (at < size)).all(1)
                depth = np.full(size, -9.)
                np.maximum.at(depth, (at[ok, 0], at[ok, 1]), c[ok] @ d)
                depth = ndimage.grey_closing(depth, (3, 3))
                # What faces away has the body in front of it.
                seen |= (depth[ij[:, 0] - low[0], ij[:, 1] - low[1]] < drawn @ d - .035 * k - left) & (n @ d > .05)
    shown = np.zeros(many)
    np.maximum.at(shown, one, seen.astype(float))
    # And a little round about, for when the cloak sways, but for what would only come through it.
    out_ = np.zeros(many)
    np.maximum.at(out_, one, proud)
    for _ in range(2):
        shown = np.maximum(shown, (link(e) @ shown > 0) & (out_ < .040 * k))
    # Nothing of the neck, which goes on into the head.
    return out, (shown == 0)[one] & (free < .02)


def around(c, at, axis, side):
    """How far along an axis each place lies, which way round it in degrees, and how far out."""
    side = side - axis * (side @ axis)
    side /= np.linalg.norm(side)
    up = np.cross(axis, side)
    d = c - at
    along = d @ axis
    out = d - along[:, None] * axis
    return along, np.degrees(np.arctan2(out @ up, out @ side)), np.linalg.norm(out, axis=1), out


def ringed(turn, reach, many=24, top=True, part=92):
    """The outline of a cloud of places round an axis."""
    mids = np.arange(many) * 360 / many - 180
    out = np.full(many, np.nan)
    for i, a in enumerate(mids):
        k = abs((turn - a + 180) % 360 - 180) < 360 / many
        if k.sum() > 1:
            out[i] = np.percentile(reach[k], part) if top else np.median(reach[k])
    ok = np.isfinite(out)
    return np.interp(mids, mids[ok], out[ok], period=360)


def read(outline, turn):
    many = len(outline)
    return np.interp(turn, np.arange(many) * 360 / many - 180, outline, period=360)


def thick(p, tris, many=20):
    r = np.random.default_rng(0).dirichlet((1, 1, 1), many)
    return np.einsum("kc,tcu->tku", r, p[tris]).reshape(-1, 3)


def forearms(w, names, along):
    """The weights of the arms shared out as the sleeves have them. along: 0 at the elbow, 1 at the wrist."""
    out = np.zeros((len(w), len(names)))
    out[:, :w.shape[1]] = w
    share = np.stack([np.interp(along, TWIST[0], c) for c in np.array(TWIST[1]).T], 1)
    for s in "LR":
        whole = sum(w[:, names.index(n + s)] for n in ("Arm", "Elbow", "Hand"))
        for i, n in enumerate(("Arm", "Elbow", "Roll1", "Roll2", "Hand")):
            out[:, names.index(n + s)] = whole * share[:, i]
    return out


class Skin:
    """The anatomy as it is worked on: places, where they are on the paintings, how much is arm, weights by its own bones and
    by the figure's, triangles, and the corners of its flat picture."""

    def __init__(self, fit, p, w):
        a = fit.A
        self.p, self.painted, self.arm, self.own, self.w = p, fit.p, a.arm, a.w, w
        self.like, self.ends, self.sign = np.zeros(len(p)), {}, a.sign.astype(float)
        self.tris, self.corner, self.uvs = a.tris, a.corner, a.uvs

    def grown(self, ends):
        skin, flat = ends
        for name in ("p", "painted", "arm", "own", "w", "like", "sign"):
            v = getattr(self, name)
            if len(v) <= skin[0].max(initial=-1) or len(v) == self.many:
                setattr(self, name, under_neck.joined(v, skin))
        self.uvs = under_neck.joined(self.uvs, flat)

    def slice(self, over):
        """Cut straight through, and only what is under it stays."""
        self.many = len(self.p)
        self.tris, self.corner, *ends = under_neck.sliced(self.tris, self.corner, over, len(self.uvs))
        self.grown(ends)


def pack(tris, corner, uvs, p, dense, room=.012):
    """A place on one square picture for every piece of the anatomy's own layout, all to one scale but the trousers, which are plain. dense: how much of its size each triangle gets. room: between pieces."""
    corner = np.unique(corner, return_inverse=True)
    ids, corner = corner[0], corner[1].reshape(-1, 3)
    n = len(ids)
    e = np.concatenate([corner[:, [0, 1]], corner[:, [1, 2]]])
    _, piece = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (n, n)), directed=False)
    uv = uvs[ids].copy()
    of = piece[corner[:, 0]]
    real = np.linalg.norm(np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]]), axis=1)
    t = uv[corner]
    u, v = t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]
    flat = abs(u[:, 0] * v[:, 1] - u[:, 1] * v[:, 0])
    boxes = []
    for k in range(piece.max() + 1):
        i, f = piece == k, of == k
        uv[i] = (uv[i] - uv[i].min(0)) * np.sqrt(real[f].sum() / max(flat[f].sum(), 1e-12)) * dense[f].mean()
        w, h = uv[i].max(0)
        if w > h:
            uv[i] = np.c_[uv[i][:, 1], w - uv[i][:, 0]]
            w, h = h, w
        boxes.append((h, w, k))
    boxes.sort(reverse=True)

    def lay(scale):
        x = y = tall = 0
        at = {}
        for h, w, k in boxes:
            h, w = h * scale + room, w * scale + room
            if x + w > 1:
                x, y, tall = 0, y + tall, 0
            if x + w > 1 or y + h > 1:
                return None
            at[k] = x + room / 2, y + room / 2
            x, tall = x + w, max(tall, h)
        return at
    lo, hi = .01, 5.
    for _ in range(40):
        mid = (lo + hi) / 2
        lo, hi = (mid, hi) if lay(mid) else (lo, mid)
    at = lay(lo)
    uv = uv * lo + np.array([at[k] for k in piece])
    return uv[corner]


def make(cache, body):
    new = rests(A / (body + "_gear.glb"))
    fit = Fit(cache, body, new)
    assemble(body, fit, new)


def assemble(body, fit, new, stand_only=False):
    """stand_only: no more than the anatomy as it stands on this figure's bones, for what is worn over it (wear_bodies.py)."""
    k, P, an = fit.k, fit.paint, fit.A
    guv, gt, gp, kind, hand = parts(body)
    _, joints, weights, _, bones, _ = pm.load(A / (body + "_gear.glb"))
    names = an.names + ["Roll%d%s" % (i, s) for s in "LR" for i in (1, 2)]
    names += [b for b in bones if b.startswith(("Index", "Middle", "Ring", "Little", "Thumb", "Tail"))]
    gw = np.stack([(weights * (joints == bones.index(b))).sum(1) for b in names], 1)
    gone = cv2.imread(str(A / "faces" / (body + "_gear_cut.png")), 0)
    ij = (guv[gt].mean(1) * WIDE).astype(int).clip(0, WIDE - 1)
    there = gone[ij[:, 1], ij[:, 0]] < 128
    c = gp[gt].mean(1)
    shin = (kind == 3) & there & (c[:, 1] < new["ShinL"][1] + .12 * k)
    boots = np.percentile(gp[gt[shin]][..., 1], 97) if shin.any() else None
    sleeve = sum(gw[:, names.index(b + s)] for s in "LR" for b in ("Arm", "Elbow", "Roll1", "Roll2", "Hand"))[gt].mean(1)
    # The Minou woman's skirt is open in front and behind, and hangs in points. A tail goes with the tunic, but is none of it.
    of_tail = sum([gw[:, i] for i, n in enumerate(names) if n.startswith("Tail")], np.zeros(len(gw)))[gt].mean(1) > .02
    hem, hang, skirt = hemmed(c, gp[gt][..., 1].min(1), kind, new, k, np.where(of_tail, 1, sleeve), body == "fen_f")
    half = halves(new, body in BEASTS)
    # The boots and cuffs of the slim ones reach over the middle line. So a piece of theirs belongs to the leg it hangs on.
    lean = sum(gw[:, names.index(b + "R")] - gw[:, names.index(b + "L")] for b in ("Thigh", "Shin", "Boot"))
    side_v = np.where(lean < 0, -1., 1.) if body in BEASTS else half(gp)
    side_t = np.where(lean[gt].mean(1) < 0, -1., 1.) if body in BEASTS else half(c)
    shafts = topped(c, kind, new, k, side_t) if boots is not None else {}
    # The anatomy in the figure's own stance.
    trunk = there & (kind == 1) & (abs(c[:, 0]) < abs(new["ArmL"][0]) * .8)
    beast = body in BEASTS
    if beast:
        # Their heads are nothing like the painted ones: the neck stands where theirs does, and the shoulders where the bones are.
        heads = under_beast.Heads(body, k)
        x, z = heads.x, heads.z
        y = np.linspace(P.at["chin"] - .01 * k, P.at["pit"] + .02 * k, 9)
        low = P.at["chin"] + (new["ArmL"][1] + new["ArmR"][1]) / 2 - P.at["shoulder"]
        side = P.fig.side
        tip = -(side[P.marks["chin"] - 26:P.marks["chin"] - 6, 1].max() - P.back0) * P.metre + z - np.median(P.side(y, True) + P.side(y, False)) / 2
        if body in BAREFOOT:
            # The left foot of the Frosk man turns on a bone 12 cm in front of his ankle. The leg goes to where the foot is.
            low_ = there & (c[:, 1] < new["ShinL"][1] * .70)
            stand = under_beast.ankles([thick(gp, gt[low_ & (side_t == s)], 12) for s in (-1, 1)], new, k, P.at["ankle"] + .03 * k)
            fit.rest = {**fit.rest, **stand}
    else:
        x, z, low, tip = chin(body)
    p = fit.settle(thick(gp, gt[trunk], 6), *STOOD.get(body, (low, tip)))
    S, E, W = fit.to
    w = forearms(an.w, names, np.where(fit.along < 1, (fit.along - 1) * np.linalg.norm(E - S) / np.linalg.norm(W - E), fit.along - 1))
    if stand_only:
        return p, w, names, boots
    skin = Skin(fit, p, w)
    stood = p.copy()
    # The Frosk's hands were made to end in a ragged sleeve, which goes a little past the wrist.
    palms = under_hands.hands(skin, new, (gp, gt, guv, gw), hand, around, k, steps=(.016, .046) if beast and body in BAREFOOT else (-.016, .034))
    if beast:
        legs_ = lambda skin: (skin.arm < .3) & (skin.p[:, 1] < new["ShinL"][1] + .05 * k)
        if body in BAREFOOT:
            # What is below the cuffs of the trousers is all their own.
            palms += under_hands.hands(skin, {**new, **stand}, (gp, gt, guv, gw), there & (c[:, 1] < new["ShinL"][1] * .70), around, k, "Boot", "Shin", (-.10, -.03), legs_, side_t)
        else:
            *foot, claws, feet = under_beast.paws(body, fit, new, [thick(gp, gt[(kind == 3) & there & (side_t == s)], 8) for s in (-1, 1)], names)
            palms += [dict(q, palm=q["palm"] & False) for q in under_hands.hands(skin, new, foot, np.ones(len(foot[1]), bool), around, k, "Boot", "Shin", (-.055, -.05), legs_, feet)]
            # The tail, from just above the cleft of the seat.
            y = {"fen_m": 1.035, "fen_f": .985}[body]
            q = thick(p, an.tris[(an.arm < .2)[an.tris].all(1)], 8)
            seat = q[(abs(q[:, 0]) < .02 * k) & (abs(q[:, 1] - y) < .012 * k), 2].max()
            tail_ = under_beast.tail((gp, gt, guv, gw), of_tail & there & (sum(gw[:, i] for i, n in enumerate(names) if n.startswith("Tail"))[gt].mean(1) > .3), (np.array([0, y, seat - .030 * k]), np.array([0, -.18, 1.])), k, around, names)
            tail_["painted"] = tail_["p"]
            palms.append(tail_)
    else:
        heads = under_neck.Heads(body, STOOD[body][0] if body in SUNK else low, x, z, k)
    # How far a shin was led to its foot: the trousers go along.
    led = cKDTree(fit.p), (skin.p[:len(stood)] - stood) * (an.arm < .3)[:, None]
    skin.many = len(skin.p)
    p, tris, corner, w, rings, seam, line, ends = under_neck.join(skin.p, skin.tris, skin.corner, len(skin.uvs), skin.w, names.index("Head"), names.index("Chest"), skin.arm, heads, heads.pit if beast else float(fit.up(P.at["pit"])), k)
    skin.grown(ends)
    made = line
    if body in SUNK:
        seam, line = under_neck.sunk(body, p, tris, w[:, names.index("Head")], skin.arm, rings, names.index("Head"), heads, seam, line)
    painted, arm, own, sheet = skin.painted, skin.arm, skin.own, skin.uvs
    # The linen, cut in the painted stance and moved with the skin.
    tailor = under_cloth.Tailor(fit)
    back = lambda h: np.interp(h, fit.up(np.linspace(0, 1, 2000) * P.tall), np.linspace(0, 1, 2000) * P.tall)
    # The Frosk's end where those of the clothed figure do.
    cuff = back(new["ShinL"][1] * (.74 if body in BAREFOOT and beast else .52 if body in BAREFOOT else .28))
    pieces = [(1, tailor.shorts())]
    hose, lower, loops = tailor.trousers(cuff, None if boots is None else back(boots + .040 * k))
    pieces.append((2, hose))
    if body.endswith("_f"):
        pieces.append((3, tailor.band()))
    # What the linen always hides is left out.
    edge = tailor.edges
    turn = np.arctan2(painted[:, 0], -(painted[:, 2] - (P.side(painted[:, 1], True) + P.side(painted[:, 1], False)) / 2))
    y = painted[:, 1]
    hidden = (arm < .3) & (y < edge.read(edge.waist, turn) - .008 * k) & (y > tailor.hem + .035 * k)
    if body.endswith("_f"):
        high, low_ = edge.read({v: e[0] for v, e in edge.band.items()}, turn), edge.read({v: e[1] for v, e in edge.band.items()}, turn)
        hidden |= (arm < .30) & (y < high - .014 * k) & (y > low_ + .014 * k)
    show = ~hidden[tris].all(1)
    n = len(p)
    ring_p, ring_t, ring_c, ring_uv, ring_w, rim, onto = rings
    ring_s = painted[onto] + (ring_p - p[onto]) * [0, 1, 0]
    # The rings inside the head start from the last corners of the neck.
    ring_t = np.where(ring_t < len(rim), rim[np.minimum(ring_t, len(rim) - 1)], ring_t - len(rim) + n)
    # All of it as one: places, where they are on the paintings, triangles, corners of the picture, weights, what it is.
    V, S, T, C, U, W, L = [p, ring_p], [painted, ring_s], [tris[show], ring_t], [corner[show], ring_c + len(sheet)], [sheet, ring_uv], [w, ring_w], [np.zeros(show.sum(), int), np.zeros(len(ring_t), int)]
    at, first = n + len(ring_p), len(sheet) + len(ring_uv)
    palm = [np.zeros(len(t), bool) for t in T]
    # What each of these is: 0 the body, 1 a hand, 2 a foot, 3 a tail, by triangle and by corner. down: how far down a tail.
    of_, part_, down = [np.zeros(len(t), int) for t in T], [], []
    for i, q in enumerate(palms):
        kind_ = 1 if i < 2 else 2 if i < 4 else 3
        of_.append(np.full(len(q["t"]), kind_)), part_.append(np.full(len(q["p"]), kind_)), down.append(q.get("along", np.zeros(len(q["p"]))))
        V.append(q["p"]), S.append(q["painted"]), T.append(np.where(q["t"] < q["base"], q["t"], q["t"] - q["base"] + at)), C.append(q["c"] + first)
        U.append(q["flat"]), W.append(q["w"]), L.append(np.zeros(len(q["t"]), int)), palm.append(q["palm"])
        at, first = at + len(q["p"]), first + len(q["flat"])
    many = at
    skin_w = np.c_[own, np.zeros((n, len(names) - own.shape[1]))]
    for s in "LR":                          # No cloth hangs on an arm.
        for b in ("Arm", "Elbow", "Hand"):
            skin_w[:, names.index(b + s)] = 0
    skin_w[:, names.index("Chest")] += 1 - skin_w.sum(1)
    used = arm < .3
    for layer, (q, t, c_, flat) in pieces:
        if layer == 2:
            legs_at, legs_t = at, sum(map(len, T))
        at_ = fit.settled(q, np.where(q[:, 0] < 0, -1., 1.))
        if layer == 2 and beast:
            at_ = at_ + led[1][led[0].query(q, k=8)[1]].mean(1)
        V.append(at_), S.append(q), T.append(t + at), C.append(c_ + first), U.append(flat)
        apart = (lambda x: x + np.outer(np.sign(x[:, 0]) * .30 * smooth(P.at["crotch"] - .01 * k, P.at["crotch"] - .06 * k, x[:, 1]), [1, 0, 0])) if beast else (lambda x: x)
        W.append(under_cloth.held(apart(q), apart(painted)[used], skin_w[used], t, w[used], k)), L.append(np.full(len(t), layer))
        at, first = at + len(q), first + len(flat)
    # Into the boots: made on the figure itself, where those are, and hung on their bones.
    of_boot = np.unique(gt[(kind == 3) & there])
    q, on, hose_w = (x[-1 - body.endswith("_f")] for x in (V, S, W))
    for s, loop in zip("LR", loops):
        own_s = half(q[loop].mean(0))
        s = "L" if half(new["ShinL"]) == own_s else "R"
        mine = of_boot[side_v[of_boot] == own_s]
        way = new["Boot" + s] - new["Shin" + s]
        rows = under_cloth.tucked(loop, q, new["Boot" + s], boots, way / np.linalg.norm(way), thick(gp, gt[(kind == 3) & there & (side_t == own_s)], 8) if beast else gp[mine], k)
        many_, wide = len(rows), len(loop)
        grid = np.vstack([loop + legs_at, at + np.arange(many_ * wide).reshape(many_, wide)])
        grid = np.hstack([grid, grid[:, :1]])
        i = (np.arange(many_)[:, None] * (wide + 1) + np.arange(wide)[None]).ravel()
        quads = np.concatenate([np.stack([i, i + 1, i + wide + 2], 1), np.stack([i, i + wide + 2, i + wide + 1], 1)])
        if own_s < 0:
            quads = quads[:, ::-1]
        flat = np.stack(np.meshgrid(np.linspace(0, .40 * k, wide + 1), np.linspace(0, .11 * k, many_ + 1)), -1).reshape(-1, 2)
        pts = rows.reshape(-1, 3)
        near = cKDTree(gp[mine]).query(pts, k=6)[1]
        hung = np.repeat(np.array([.0, .05, .15, .7, 1]), wide)[:, None]
        mine_w = np.tile(hose_w[loop], (many_, 1))
        V.append(pts), S.append(np.tile(on[loop], (many_, 1)) + (pts - np.tile(q[loop], (many_, 1))) * [0, 1, 0])
        T.append(grid.ravel()[quads]), C.append(quads + first), U.append(flat), L.append(np.full(len(quads), 4))
        W.append(mine_w * (1 - hung) + gw[mine][near].mean(1) * hung)
        at, first = at + len(pts), first + len(flat)
    # A clean edge where the boots and the tunic are torn, of their own cloth.
    own_leg = skin.sign if beast else half(skin.p)
    of_leg_ = tris[((skin.arm < .3) & (p[:, 1] < new["ThighL"][1]))[tris].all(1)]
    leg_ = thick(p, of_leg_, 20)
    leg_side = np.repeat(np.sign(skin.sign[of_leg_].mean(1)), 20) if beast else half(leg_)
    if shafts:                        # And the ends of the trousers.
        between = lambda x: np.concatenate([x * (1 - u) + np.roll(x, -1, 1) * u for u in np.linspace(0, 1, 5)], 1)
        ends_ = [between(x.reshape(5, -1, 3)) for x in V[-2:]]
        more = [(x[:-1] * (1 - u) + x[1:] * u).reshape(-1, 3) for x in ends_ for u in np.linspace(0, 1, 5)]
        leg_side = np.concatenate([leg_side, *[np.full(len(x), own) if beast else half(x) for x, own in zip(more, np.repeat([half(q[loop].mean(0)) for loop in loops], 5))]])
        leg_ = np.concatenate([leg_, *more])
    linen_ = np.concatenate([thick(x, t - t.min(), 12) for x, t in ((V[len(palms) + 2], T[len(palms) + 2]), (q, hose[1] + 0))])
    trims = [(5, gt[m], under_cloth.edged(thick(gp, gt[m], 30), low_, axis, np.array([1., 0, 0]), most, whole - .020 * k, k, ((-.022, .012), (.000, .009), (-.003, .003)), leg_[leg_side == (-1 if s == "L" else 1)]), low_ + axis * most)
             for s, (whole, most, low_, axis, m) in shafts.items()]
    middle = np.r_[0, 0, np.median(gp[gt[skirt]][..., 2])]
    if body != "fen_f":
        trims.append((6, gt[skirt], under_cloth.edged(thick(gp, gt[skirt], 30), middle, np.array([0, -1., 0]), np.array([1., 0, 0]), -hang, -hang - .19 * k, k, ((-.018, .010), (-.001, .007), (.003, .001)), linen_, 16, max(hem - hang + .020 * k, .050 * k), .15 if hang < new["Hips"][1] + .05 * k else .09), middle + [0, hang, 0]))
    worn = {}
    im = cv2.imread(str(A / (body + "_gear_color.jpg")))[..., ::-1]
    for layer, theirs, rows, centre in trims:
        t, c_, flat = under_cloth.strip(rows, at, centre)
        pts, own_v = rows.reshape(-1, 3), np.unique(theirs)
        d_, near = cKDTree(gp[own_v]).query(pts, k=8)
        V.append(pts), S.append(pts), T.append(t), C.append(c_ + first), U.append(flat), L.append(np.full(len(t), layer))
        hung = gw[own_v][near].mean(1)
        if layer == 5:
            # Its upper edge goes with the leg in it, and the lower with the boot, or a knee would come through as it bends.
            of_leg = np.nonzero((skin.arm < .3) & (own_leg == half(centre)) & (skin.p[:, 1] < new["ThighL"][1]))[0]
            legs_w = w[of_leg][cKDTree(p[of_leg]).query(pts, k=6)[1]].mean(1)
            share = np.repeat([0, 0, 0, .05, .2, .4, .6, .8, 1, 1], rows.shape[1])[:, None]
            hung = legs_w * (1 - share) + hung * share
        else:
            # So does the hem of the tunic, with the linen.
            linen_w = np.concatenate([W[len(palms) + 2], hose_w])[cKDTree(np.concatenate([V[len(palms) + 2], q])).query(pts, k=6)[1]].mean(1)
            share = np.repeat(np.r_[.25, .25, .25, np.linspace(.25, 1, rows.shape[0] - 4), 1], rows.shape[1])[:, None]
            hung = linen_w * (1 - share) + hung * share
        W.append(under_cloth.evened(hung, rows.shape[:2]))
        q_, u_ = thick(gp, theirs, 12), np.einsum("kc,tcu->tku", np.random.default_rng(0).dirichlet((1, 1, 1), 12), guv[theirs]).reshape(-1, 2)
        worn.setdefault(layer, []).append((q_, im[(u_[:, 1] * im.shape[0]).astype(int) % im.shape[0], (u_[:, 0] * im.shape[1]).astype(int) % im.shape[1]]))
        at, first = at + len(pts), first + len(flat)
    worn = {n: [np.concatenate(x) for x in zip(*v)] for n, v in worn.items()}
    p, spots, tris, corner, uvs, w, layer = [np.concatenate(v) for v in (V, S, T, C, U, W, L)]
    palm = np.r_[np.concatenate(palm), np.zeros(len(tris) - sum(map(len, palm)), bool)]
    part_, down = [np.r_[np.zeros(n + len(ring_p)), np.concatenate(v), np.zeros(len(p) - many)] for v in (part_, down)]
    of_ = np.r_[np.concatenate(of_), np.zeros(len(tris) - sum(map(len, of_)), int)]
    # The heads of a Frosk or a Minou have no sheen, nor has any of their body.
    like = np.r_[skin.like, np.zeros(len(ring_p)), np.ones(many - n - len(ring_p)), np.zeros(len(p) - many)] * (not beast)
    # Corners in one place move as one, or a seam would open there as a limb bends.
    _, one, many_of = np.unique(np.round(p, 5), axis=0, return_inverse=True, return_counts=True)
    whole = np.zeros((len(many_of), w.shape[1]))
    np.add.at(whole, one.reshape(-1), w / np.maximum(w.sum(1, keepdims=True), 1e-9))
    w = (whole / many_of[:, None])[one.reshape(-1)]
    arm = np.r_[arm, np.zeros(len(p) - n)] + (part_ == 1)
    # Which garments cover each triangle: near an edge two do, and it shows when either is off.
    cloth = (kind > 0) & there
    trees = [cKDTree(thick(gp, gt[cloth & (kind == g)], 10)) if (cloth & (kind == g)).any() else cKDTree([[0, 99, 0]]) for g in (1, 2, 3)]
    mid = p[tris].mean(1)
    far = np.stack([x.query(mid)[0] for x in trees], 1)
    bits = 1 << far.argmin(1)
    for g in range(3):
        bits |= np.where(far[:, g] < far.min(1) + .045 * k, 1 << g, 0)
    bits = np.where(arm[tris].mean(1) > .3, 1, bits)            # An arm is the shirt's, wherever it hangs.
    bits = np.where((layer == 3) | (of_ == 3), 1, bits)
    # Legs show with the trousers off, but not inside a boot (6: both have to be off), and feet with the boots off.
    in_boot = np.zeros(len(tris), bool)
    # The two of a pair are told apart by the leg, where they stand close.
    if beast:
        lean = sum(w[:, names.index(b + "R")] - w[:, names.index(b + "L")] for b in ("Thigh", "Shin", "Boot"))
        near_leg = np.where(lean[tris].mean(1) < 0, -1., 1.)
    else:
        near_leg = half(mid)
    for s, (_, most, low_, axis, _) in shafts.items():
        in_boot |= (near_leg == (-1 if s == "L" else 1)) & ((mid - low_) @ axis < most - .018 * k)
    legs = (layer == 0) & (of_ != 3) & (arm[tris].mean(1) < .3) & (mid[:, 1] < new["ThighL"][1] - .04 * k)
    bits = np.where(legs, np.where(spots[tris].mean(1)[:, 1] < cuff + .035 * k, 4, np.where(in_boot, 6, 2)), bits)
    # Trousers go down into the boots, and up under the tunic.
    long = np.zeros(len(tris), bool)
    long[legs_t:legs_t + len(lower)] = lower
    # Behind an open skirt all of it can be seen, up to the sash.
    over = mid[:, 1] > (new["Hips"][1] + .10 * k if body == "fen_f" else hang + .014 * k)
    bits = np.where((layer == 0) & ~legs & (arm[tris].mean(1) < .3), 1, np.where((layer == 1), np.where(over, 3, 2), bits))
    bits = np.where(layer == 2, np.where(long, 4, np.where(over, 1, 2)), np.where(layer == 4, 2, np.where(layer == 5, 4, np.where(layer == 6, 1, bits))))
    # Hands, paws and a tail come in very many small pieces.
    uv = pack(tris, corner, uvs, p, np.where((layer == 2) | (layer == 4), .42 if beast else .55, 1.0), .0065 if beast else .012)
    normal, drawn = np.zeros_like(p), np.zeros_like(p)
    for g in range(7):
        if (layer == g).any():
            of = np.nonzero(layer == g)[0]
            if g == 3:                      # The band faces out right up to its edges, which are turned in.
                of = of[:2 * under_cloth.ROUND * 6]
            normal += normals(p, tris[of])
            drawn += normals(spots, tris[of])
            if g == 3:
                a = tris[of].min()
                for i, row in ((7, 0), (8, 6)):
                    turned_, own_ = (a + under_cloth.ROUND * np.array([i, row])[:, None] + np.arange(under_cloth.ROUND))
                    normal[turned_], drawn[turned_] = normal[own_], drawn[own_]
    normal /= np.maximum(np.linalg.norm(normal, axis=1), 1e-9)[:, None]
    # Round the cut the triangles are slivers, and light on them would be streaks.
    seen = p - np.outer(w[:, names.index("Head")] * heads.low_by * (arm < .5), [0, 1, 0])
    neck = np.nonzero((near_line(seen, heads, line)[1] > .01) & (arm < .3) & np.isin(np.arange(len(p)), tris[layer == 0]))[0]
    gap_, i = cKDTree(p[neck]).query(p[neck], k=24)
    g = np.exp(-(gap_ / (.008 * k)) ** 2)
    unit = normal[neck] / np.maximum(np.linalg.norm(normal[neck], axis=1), 1e-9)[:, None]
    normal[neck] = np.einsum("ij,ijc->ic", g, unit[i])
    normal /= np.maximum(np.linalg.norm(normal, axis=1), 1e-9)[:, None]
    # Along the line the skin is lit as if it went on, and not as where it turns in.
    a_, b_ = seam["row"]
    normal[n + a_:n + b_] = seam["lit"]
    if beast:
        light = under_hide.paint(body, fit, tailor, heads, line, p, spots, normal, drawn, tris, uv, np.where(layer == 4, 2, layer), arm, part_, down, new, worn, seam, claws if beast and body not in BAREFOOT else ())
    else:
        own_tones = tones(body, heads, line, seam["reach"])
        paint(body, fit, tailor, heads, line, own_tones, skin.ends, seen, spots, drawn, tris, uv, np.where(layer == 4, 2, layer), arm, new, palm, uvs[corner], worn)
    flag = np.repeat(np.stack([bits / 8, np.array([0, 1, 2, 0, 3, 4, 5])[layer] / 8], 1), 3, 0)
    # For the shader to give it the colour of the one face that is worn: which way round, and how much. And the sheen of the
    # hands, near them.
    own_skin = (arm < .3) * (part_ == 0) * np.isin(np.arange(len(p)), tris[layer == 0])
    turn, share = near_line(seen, heads, line)
    share, still = share * own_skin, near_line(seen, heads, made)[1] * own_skin
    # Under a cloak it draws in: how much, in the rest of the eighth.
    bare = np.isin(np.arange(len(p)), tris[(layer == 0) | (layer == 3)])
    in_ = np.zeros(len(p))
    limb = np.full(len(p), 9.)
    for s in "LR":
        for a, b in (("Arm", "Elbow"), ("Elbow", "Hand")):
            a, b = new[a + s], new[b + s]
            u = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
            limb = np.minimum(limb, np.linalg.norm(p - a - np.outer(u, b - a), axis=1))
    most = np.minimum(.088 * k, .088 * k + (.50 * limb - .088 * k) * smooth(.30, .70, arm))
    # Nor may a neck, under a snug hood.
    pit = float(fit.up(P.at["pit"]))
    round_ = np.hypot(p[:, 0] - x, p[:, 2] - z)
    most = np.minimum(most, .088 * k + (.16 * round_ - .088 * k) * smooth(pit - .035 * k, pit + .015 * k, p[:, 1]) * smooth(.12 * k, .085 * k, round_))
    lost = np.zeros(len(p), bool)
    in_[bare], lost[bare] = cloaked(body, p[bare], normal[bare], np.searchsorted(np.nonzero(bare)[0], tris[(layer == 0) | (layer == 3)]), k, smooth(.15, .55, still[bare]), most[bare])
    # And the linen under a long back.
    low = np.isin(np.arange(len(p)), tris[(layer == 1) | (layer == 2)])
    in_[low] = cloaked(body, p[low], normal[low], np.searchsorted(np.nonzero(low)[0], tris[(layer == 1) | (layer == 2)]), k, np.zeros(low.sum()), most[low], ("fall_long", "fall_tails"))[0]
    flag[:, 0] += (.03 + .94 * np.clip(in_ / (DEEP * k), 0, 1))[tris].reshape(-1) / 8
    flag[:, 1] += np.repeat(lost[tris].all(1), 3) * .5 / 8
    around_ = np.stack([.5 + .5 * np.sin(np.radians(turn)), .5 + .5 * np.cos(np.radians(turn)), share, like], 1)
    write(OUT / (body + ".glb"), p, tris, uv, normal, w, names, {b: new[b] for b in names}, flag, around_)
    OUT.mkdir(exist_ok=True)
    r = lambda v: np.round(v, 4).tolist()
    (OUT / (body + ".json")).write_text(json.dumps({"x": r(seam["x"]), "z": r(seam["z"]), "size": r(k), "line": r(seam["line"]), "reach": r(seam["reach"]), "hold": r(seam["hold"]), "normal": r(seam["normal"].ravel()),
                                                    **({"ease": r(heads.ease), "tones": [r(np.repeat(q, 3)) for q in light]} if beast else {"tones": [r(q[::3].ravel()) for q in beside(own_tones, np.array(SKIN[body]))], "meets": [r(q[::3].ravel()) for q in own_tones]})}, separators=(",", ":")) + "\n")
    marks = np.zeros((WIDE, WIDE), np.uint8)
    marks[ij[:, 1], ij[:, 0]] = np.where(hand, 1, kind) * 60          # The bare body has these hands itself.
    # A dot a little wide of its mark still counts.
    marks = np.where(marks > 0, marks, cv2.dilate(marks, np.ones((3, 3), np.uint8)))
    cv2.imwrite(str(A / (body + "_gear_parts.png")), marks, [cv2.IMWRITE_PNG_COMPRESSION, 9])
    print("%s: %d triangles" % (body, len(tris)), flush=True)


def wide_blur(a, size):
    """A wide blur, on a picture an eighth as large: nobody could tell, and it takes a fiftieth of the time."""
    small = cv2.GaussianBlur(cv2.resize(a, None, fx=1 / 8, fy=1 / 8, interpolation=cv2.INTER_AREA), (0, 0), size / 8)
    return cv2.resize(small, (a.shape[1], a.shape[0]), interpolation=cv2.INTER_CUBIC)


class View:
    """One painted view, its skin and its linen each gone on over the other, and where on it a place of the body lies."""

    def __init__(self, paint, name, on):
        self.paint, self.name = paint, name
        f = paint.fig
        self.v = f.views.get(name)
        self.on = on
        raw = f.picture.astype(np.float32)
        grow = lambda m, n: ndimage.binary_dilation(m, iterations=n)
        hide = grow(on, 9)
        if paint.body == "halfling_f" and name == "back":
            # Wisps of her hair lie on the nape, and the hair is not the body's.
            low, light = paint.marks["trap"] + 12, raw.mean(-1)
            own = np.median(light[low:low + 40, int(self.v["mid"]) - 40:int(self.v["mid"]) + 40])
            wisps = np.zeros_like(on)
            wisps[:low] = light[:low] < .86 * own
            hide = hide | grow(wisps, 4)
        self.skin = self.even(self.over(self.bare(raw), hide), .55, 70)
        self.cloth = self.even(self.over(raw, ~ndimage.binary_erosion(on, iterations=8)), .7, 44)
        # Nothing shows through the band.
        nip = paint.row(paint.at["nip"])
        if paint.body == "elf_f" and self.v:
            a, b = int(nip) - 34, int(nip) + 22
            shut = cv2.GaussianBlur(cv2.morphologyEx(self.cloth[a:b], cv2.MORPH_CLOSE, np.ones((17, 17), np.uint8)), (0, 0), 2)
            fade = np.sin(np.linspace(0, np.pi, b - a))[:, None, None] ** .5
            self.cloth[a:b] = self.cloth[a:b] * (1 - fade) + shut * fade
        self.soft = wide_blur(self.skin, 14)
        band = raw[paint.marks["pit"] + 60:paint.marks["waist"] - 40]
        clear = ~grow(on, 12)[paint.marks["pit"] + 60:paint.marks["waist"] - 40]
        mid = int(self.v["mid"]) if self.v else int(f.side[paint.marks["waist"]].mean())
        if self.v:
            self.tone = np.median(self.skin[paint.marks["pit"] + 60:paint.marks["waist"] - 40][clear & (abs(np.arange(raw.shape[1]) - mid) < 90)[None]], 0)
        else:
            y0, y1 = paint.marks["knee"] + 60, paint.marks["ankle"] - 120
            x = int(f.side[paint.marks["knee"] + 100].mean())
            self.tone = np.median(self.skin[y0:y1, x - 25:x + 25].reshape(-1, 3), 0)

    def bare(self, raw):
        """The drawn lines between limbs softened to shade: they would lie across the skin. Not the navel and the nipples."""
        P = self.paint
        light = raw.mean(-1)
        low = wide_blur(light, 26)
        lift = np.maximum(.80 * low / np.maximum(light, 1), 1)
        if self.v:
            x, y = np.meshgrid(np.arange(raw.shape[1]), np.arange(raw.shape[0]))
            mid = self.v["mid"]
            for cx, cy, r in ((mid, P.row(P.at["navel"]), 26), *(((mid + s * .055 * P.tall / 1.8 / P.metre * 1.6, P.row(P.at["nip"]), 60) for s in (-1, 1)) if self.name == "front" else ())):
                keep = np.exp(-(((x - cx) ** 2 + (y - cy) ** 2) / r ** 2) ** 2)
                lift = 1 + (lift - 1) * (1 - keep)
        return raw * cv2.GaussianBlur(lift, (0, 0), 1.5)[..., None]

    def like(self, limb):
        """The middle colour of a leg or an arm on this view, to make the same limb alike on two."""
        P, m = self.paint, self.paint.marks
        a, b = (m["knee"] + 60, m["ankle"] - 120) if limb == "leg" else (min(P.split + 45, m["elbow"] - 60), m["elbow"] - 10)
        out = []
        for y in range(a, b, 5):
            if self.v:
                x0, x1 = self.v[limb + "0"][y]
            elif limb == "arm":
                x0, x1 = [P.back0 - z / P.metre for z in P.beside(P.y(y))][::-1]
            else:
                x0, x1 = P.fig.side[y, 0], P.fig.side[y, 0] + 50
            c = (x0 + x1) / 2
            out.append(self.skin[y, int(c - (x1 - x0) * .25):int(c + (x1 - x0) * .25)])
        return np.median(np.concatenate(out), 0)

    @staticmethod
    def over(raw, hole):
        near = ndimage.distance_transform_edt(hole, return_distances=False, return_indices=True)
        out = raw[near[0], near[1]]
        soft = cv2.GaussianBlur(out, (0, 0), 5)
        return np.where(hole[..., None], soft, raw)

    @staticmethod
    def even(raw, share, size):
        """Painted light taken out by a share: the sun of the game does the rest."""
        light = raw.mean(-1)
        low = wide_blur(light, size)
        return raw * np.clip((np.median(low) / np.maximum(low, 1)) ** share, .7, 1.5)[..., None]

    @staticmethod
    def round_(s, z, start):
        """How far across the picture (-1 to 1) a place is that lies s across a limb and z behind its middle, both in halves of
        its size. Near the edge the way round counts and not the way across, or what is seen from the side would be smeared."""
        turn, first = np.arctan2(abs(s), abs(z)), np.arcsin(start)
        part = np.clip((turn - first) / (np.pi / 2 - first), 0, 1)
        far = start + (1 - start) * part
        if start < .5:              # Cloth, whose folds go anywhere.
            return np.sign(s) * np.where(turn > first, np.maximum(far, np.minimum(abs(s), start)), abs(s))
        # Little by little, and never back to what the front has shown already: a chest has one nipple a side.
        b = smooth(0, .45, part)
        return np.sign(s) * np.maximum(abs(s) * (1 - b) + far * b, np.minimum(abs(s), .87))

    def spot(self, at, arm, way, upward, much=16, start=.72):
        """Rows and columns for places at (painted stance). The more a place is turned aside
        (way, as x) or upward, the further inside the drawn line it is looked up: the line itself and the shade along it are
        not skin."""
        P, m = self.paint, self.paint.marks
        x, y, k = at[..., 0], at[..., 1], P.tall / 1.8
        facing = way * np.sign(x)
        aside = abs(way)
        row = P.row(y) + 20 * smooth(.30, .85, upward) * smooth(P.at["split"], P.at["split"] + .05 * P.tall / 1.8, y)
        if not self.v:
            low = np.interp(row, np.arange(len(P.fig.side)), P.fig.side[:, 0])
            leg = np.maximum(P.back0 - at[..., 2] / P.metre, low + 9)
            # The arm by how far across it a place is. Its shoulder goes on up from there as it is.
            y0 = P.y(EDGES[P.body][0][0])
            f, b = P.beside(np.minimum(y, y0))
            mine = np.interp(np.minimum(y, y0), self.deep[0], self.deep[1]), np.interp(np.minimum(y, y0), self.deep[0], self.deep[2])
            t = (at[..., 2] - (mine[0] + mine[1]) / 2) / np.maximum((mine[1] - mine[0]) / 2, 1e-3)
            half = (b - f) / 2 / P.metre
            t = np.where(y < y0, np.clip(t, -1, 1), t) * np.maximum(1 - 12 / half, .5)
            here = P.back0 - (f + b) / 2 / P.metre - t * half
            return row, np.where(arm > .3, here, leg)
        v, mid = self.v, self.v["mid"]
        sign = -1 if self.name == "front" else 1        # Which way its right is on the picture.
        read = lambda a: np.interp(row, np.arange(len(a)), a)
        # Beside a nipple not so far in, or the side of the chest would have it again.
        rim = 9 + (much - 11 * (np.exp(-((y - P.at["nip"]) / (.035 * k)) ** 4) if self.name == "front" and much > 11 else 0)) * aside ** 2
        out_ = P.half("all", y) / P.metre
        part = np.clip(sign * x / P.metre, -(out_ - rim), out_ - rim) + mid
        below = smooth(P.at["split"] + .02 * P.tall / 1.8, P.at["split"] - .012 * P.tall / 1.8, y)
        right = sign * x > 0                            # On the right half of the picture.

        z0, z1 = P.side(y, True), P.side(y, False)
        deep = (at[..., 2] - (z0 + z1) / 2) / np.maximum((z1 - z0) / 2, 1e-3)

        def between(name, a, b, s, z=None):
            """Between the inner (0) and outer (1) edge of a limb on the picture's own side of it."""
            e0, e1 = v[name + "0"], v[name + "1"]
            inner = np.where(right, read(e1[:, 0]), read(e0[:, 1]))
            outer = np.where(right, read(e1[:, 1]), read(e0[:, 0]))
            half = np.maximum(abs(outer - inner) / 2, rim + 2)
            t = np.clip((s - (a + b) / 2) / np.maximum((b - a) / 2, 1e-4), -1, 1)
            t = t if z is None else self.round_(t, z, start)
            return (inner + outer) / 2 + np.where(right, 1, -1) * t * (half - rim)
        t0, t1 = read(v["trunk"][:, 0]), read(v["trunk"][:, 1])
        h = P.half("trunk", y)
        trunk = (t0 + t1) / 2 + self.round_(np.clip(sign * x / np.maximum(h, 1e-3), -1, 1), deep, start) * np.maximum((t1 - t0) / 2 - rim, 2.)
        arm_ = between("arm", P.half("arm", y, 0), P.half("arm", y, 1), abs(x))
        leg = between("leg", P.half("leg", y, 0), P.half("leg", y, 1), abs(x), deep)
        a = smooth(.35, .65, arm)
        lower = trunk * (1 - a) + arm_ * a
        # What faces into the hollow of an armpit is looked up as if it were lower down, where no line is drawn across it.
        sideways = np.where(arm > .5, smooth(.15, .55, -facing), smooth(.35, .75, facing))
        below = np.maximum(below, sideways * smooth(P.at["split"] + .12 * k, P.at["split"] + .06 * k, y))
        part = part * (1 - below) + lower * below
        legs = smooth(P.at["crotch"] + .015 * k, P.at["crotch"] - .02 * k, y) * (1 - a)
        part = part * (1 - legs) + leg * legs
        # The jaw is not neck, nor is hair.
        top = m["chin"] + (.30 if self.name == "front" else .12) * (m["pit"] - m["chin"])
        return np.where(row < top, np.minimum(2 * top - row, m["pit"] + 10), row), part

    def read(self, picture, row, col):
        return cv2.remap(picture, col.astype(np.float32), row.astype(np.float32), cv2.INTER_CUBIC)


def raw_ratio(ratio, tone):
    """What a colour has to be multiplied by in the picture for the shader to show it so: it keeps six tenths of a hue."""
    grey = np.array([.299, .587, .114])
    light = (ratio * tone) @ grey / (tone @ grey)
    hue = np.clip((ratio / light[..., None] - .4) / .6, .6, 1.6)
    return hue * (light * (tone @ grey) / ((hue * tone) @ grey))[..., None]


def tones(body, heads, line, reach, faces=range(1, 6)):
    """The faces were painted with their light on. How each is coloured a little above the line, all round, against its own
    skin. That is what the last of it fades to and the neck begins with (under.gd), so it is kept within what a shade under a
    jaw can be: a stray lock, or the ragged edge of the painted throat, is no skin colour."""
    every, high, _mid = line
    k = heads.k
    known = json.loads((A / "faces" / (body + ".json")).read_text())
    grey = np.array([.299, .587, .114])
    out = []
    for f in faces:
        q, t, uv, _ = under_neck.head_of(body, f)
        im = cv2.imread(str(A / "faces" / ("%s_%d_color.jpg" % (body, f))))[..., ::-1]
        c = np.random.default_rng(0).dirichlet((1, 1, 1), 40)
        at, u = np.einsum("kc,tcu->tku", c, q[t]).reshape(-1, 3), np.einsum("kc,tcu->tku", c, uv[t]).reshape(-1, 2)
        turn, far = under_neck.polar(at, lambda y: (heads.x, heads.z))
        up = at[:, 1] - np.interp(turn, every, high)
        off = up + np.maximum(far - np.interp(turn, np.arange(73) * 5. - 180, np.r_[reach, reach[0]]), 0) * .8
        i = np.nonzero((up > 0) & (off > .010 * k) & (off < .030 * k) & (far < .13 * k) & (far > .025 * k))[0]
        v = im[(u[i, 1] * im.shape[0]).astype(int) % im.shape[0], (u[i, 0] * im.shape[1]).astype(int) % im.shape[1]]
        ring = np.full((72, 3), np.nan)
        for n in range(72):
            j = abs((turn[i] - n * 5 + 180 + 180) % 360 - 180) < 8
            if j.sum() > 12:
                ring[n] = np.median(v[j], 0)
        ok = np.isfinite(ring[:, 0])
        ring = np.stack([np.interp(np.arange(72), np.nonzero(ok)[0], ring[ok, c_], period=72) for c_ in range(3)], 1)
        skin = np.array(known[str(f)]["skin"]) * 255
        ring = ndimage.median_filter(ring, (9, 1), mode="wrap") / skin
        light = (ring * skin) @ grey / (skin @ grey)
        hue = np.clip(ring / light[:, None], [.98, .93, .86], [1.05, 1.04, 1.08])
        out.append(hue * np.clip(light, .68, 1.05)[:, None])
    return ndimage.gaussian_filter1d(np.array(out), 3.0, axis=1, mode="wrap")


def beside(own_tones, tone):
    """What each face makes of the neck beside the middle one of the five."""
    middle = raw_ratio(np.median(own_tones, 0), tone)
    return np.array([raw_ratio(q, tone) / middle for q in own_tones])


def near_line(p, heads, line):
    """How far round the neck places are, and how much each takes on of the head's colour: all of it at the line."""
    every, high, mid = line
    k = heads.k
    turn, far = under_neck.polar(p, mid)
    y = np.interp(turn, every, high)
    return turn, smooth(-.085 * k, -.004 * k, p[:, 1] - y) * smooth(.17 * k, .10 * k, far)


def calmed(skin, here, turn, share, line, k, body, on):
    """The top of a neck without what the painting has there, which is a jaw's edge and the hair behind it: the skin goes on
    up as it is a little lower, where the painted neck is still a neck."""
    every, high, _mid = line
    turn = turn.reshape(body.shape)
    up = here[..., 1] - np.interp(turn, every, high)
    near = share.reshape(body.shape) / np.maximum(smooth(-.085 * k, -.004 * k, up), 1e-3)
    some = on & body & (near > .9) & (up > -.115 * k) & (up < -.080 * k)
    ring = np.stack([ringed(turn[some], skin[some][:, j], many=36, top=False) for j in range(3)])
    ring = ndimage.gaussian_filter1d(ring, 2, axis=1, mode="wrap")
    plain = np.stack([read(r, turn.ravel()) for r in ring], -1).reshape(skin.shape)
    far = np.hypot(here[..., 0] - _mid(here[..., 1])[0], here[..., 2] - _mid(here[..., 1])[1])
    much = (smooth(-.088 * k, -.060 * k, up) * smooth(.17 * k, .11 * k, far) * body)[..., None]
    return skin * (1 - much) + plain * much


def dressed(P, k, here, y, way, lay, skin, cloth, worn):
    """The skin (lay 0) and what is worn on it, each in its own places on the picture."""
    # Trousers are kept in grey, half as light as they are, and dyed in the game.
    r = np.random.default_rng(3)
    noise = lambda s: (lambda a: a / a.std())(ndimage.gaussian_filter(r.normal(0, 1, (SIZE, SIZE)), s, mode="wrap"))
    grey = cloth.mean(-1)
    above = smooth(P.at["hem"] - .01 * k, P.at["hem"] + .05 * k, y)
    fold = grey / max(np.median(grey[lay == 1]), 1) - 1
    knee = np.exp(-((y - P.at["knee"]) / (.06 * k)) ** 2) * smooth(.3, -.6, -way[..., 2])
    ankle = np.exp(-((y - P.at["ankle"] - .05 * k) / (.05 * k)) ** 2)
    turn_ = np.arctan2(way[..., 0], -way[..., 2])
    crease = np.sin(y / k * 150 + 1.6 * np.sin(turn_ * 1.5 + 1)) * (knee * .8 + ankle * .35)
    wool = 122 * (1 + .55 * fold * above + .06 * crease + .035 * noise(1) + .03 * noise(10))
    out = np.where((lay == 0)[..., None], skin, np.where((lay == 2)[..., None], wool[..., None], cloth))
    # An edge is of the cloth it goes round, as that is painted, for the same dye.
    for n, (q, dots) in worn.items():
        i = lay == n
        far, near = cKDTree(q).query(here[i], k=12)
        share = 1 / np.maximum(far, .002 * k) ** 2
        out[i] = (dots[near] * (share / share.sum(1, keepdims=True))[..., None]).sum(1)
    return out


def raised(body, out, much):
    """The relief of a picture. much: how far out what is lighter stands."""
    high = ndimage.gaussian_filter(out.mean(-1), 1.6) - ndimage.gaussian_filter(out.mean(-1), 14)
    high = high * much
    gx, gy = cv2.Sobel(high, cv2.CV_64F, 1, 0) / 2, cv2.Sobel(high, cv2.CV_64F, 0, 1) / 2
    v = np.stack([-gx, gy, np.ones_like(gx)], -1)
    v /= np.linalg.norm(v, axis=-1, keepdims=True)
    cv2.imwrite(str(OUT / (body + "_relief.jpg")), ((v * .5 + .5) * 255)[..., ::-1].astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 88])


def paint(body, fit, tailor, heads, line, own_tones, ends, p, spots, drawn, tris, uv, layer, arm, rest, palm, own_uv, worn):
    """The paintings laid on from the front and the back, and from the side where those only graze: skin in the figure's own
    colour and linen as it is."""
    P, k = fit.paint, fit.k
    t = len(tris)
    pm.SIZE = SIZE
    flat = uv.reshape(-1, 2) * [1, -1] + [0, 1]
    lay = np.repeat(layer, 3)
    values = np.column_stack([p[tris].reshape(-1, 3), spots[tris].reshape(-1, 3), drawn[tris].reshape(-1, 3), lay, arm[tris].reshape(-1), np.repeat(palm, 3), own_uv.reshape(-1, 2), np.ones(3 * t)])
    m = pm.spread(flat, np.arange(3 * t).reshape(-1, 3), values)
    on = m[..., -1] > 0
    near = ndimage.distance_transform_edt(~on, return_distances=False, return_indices=True)
    m = m[near[0], near[1]].astype(np.float32)
    here, at, way, lay, arm = m[..., :3], m[..., 3:6], m[..., 6:9], np.round(m[..., 9]), m[..., 10]
    palm = m[..., 11] > .5
    way = way / np.maximum(np.linalg.norm(way, axis=-1, keepdims=True), 1e-6)
    tone = np.array(SKIN[body]) * 255
    front = smooth(-.30, .30, -way[..., 2] + .35 * np.maximum(way[..., 1], 0))[..., None]
    skin, cloth = 0, 0
    # The very edge of the linen is a drawn line and paper: it is looked up a little further in.
    turn = np.arctan2(at[..., 0], -(at[..., 2] - (P.side(at[..., 1], True) + P.side(at[..., 1], False)) / 2))
    e, y = tailor.edges, at[..., 1]
    sides = {n: (e.read({v: q[0] for v, q in e.band.items()}, turn), e.read({v: q[1] for v, q in e.band.items()}, turn)) for n in ("band",) if e.band}
    top = np.where(lay == 3, sides["band"][0], e.read(e.waist, turn)) if sides else e.read(e.waist, turn)
    low = np.where(lay == 3, sides["band"][1], tailor.hem) if sides else np.full_like(y, tailor.hem)
    edge, run = 13 * P.metre, 48 * P.metre
    drawn_y = np.minimum(y, top) - edge * np.clip(1 - (top - y) / run, 0, 1)
    drawn_y = np.maximum(drawn_y, low) + edge * np.clip(1 - (y - low) / run, 0, 1)
    foot = smooth(P.at["ankle"] - .005 * k, P.at["ankle"] - .055 * k, at[..., 1])[..., None]
    if body in BAREFOOT:
        foot = foot * smooth(.045 * k, .02 * k, at[..., 1])[..., None]
    split = P.at["split"]
    inward = np.where(arm > .5, smooth(.0, .45, -way[..., 0] * np.sign(at[..., 0])), smooth(.45, .85, way[..., 0] * np.sign(at[..., 0])))
    hollow = (inward * smooth(split - .11 * k, split - .05 * k, at[..., 1]) * smooth(split + .10 * k, split + .04 * k, at[..., 1]))[..., None]
    for name, share in (("front", front), ("back", 1 - front)):
        view = View(P, name, tailor.edges.masks[name])
        front_view = view if name == "front" else front_view
        row, col = view.spot(at, arm, way[..., 0], way[..., 1])
        got = view.read(view.skin, row, col) * (1 - foot) + view.read(view.soft, row, col) * foot
        # In the hollow of an armpit the paintings have a line and deep shade, which would be wrinkles there.
        plain = view.read(view.soft, row, col)
        plain = plain * np.maximum(1, .90 * view.tone.mean() / np.maximum(plain.mean(-1), 1))[..., None]
        got = got * (1 - hollow) + plain * hollow
        skin = skin + share * got * tone / view.tone
        row, col = view.spot(np.stack([at[..., 0], drawn_y, at[..., 2]], -1), arm, 0 * way[..., 0], 0 * way[..., 1], start=.35)
        cloth = cloth + share * view.read(view.cloth, row, col)
    # The outside of the legs and the neck from the side.
    view = View(P, "side", under_cloth.linen(P.fig, "side"))
    q, T = fit.cloud(fit.p), fit.at_
    ys = np.arange(P.at["wrist"] - .02 * k, P.at["shoulder"] + .02 * k, .006 * k)
    view.deep = ys, *depth(q, T["arm"] > .5, ys)
    row, col = view.spot(at, arm, way[..., 0], way[..., 1])
    got = view.read(view.skin, row, col)
    legs_, arms_ = [front_view.like(n) / front_view.tone / view.like(n) for n in ("leg", "arm")]
    got = got * tone * np.where((arm > .3)[..., None], arms_, legs_)
    outer = smooth(.45, .85, way[..., 0] * np.sign(at[..., 0])) * (arm < .3)
    there = smooth(P.at["hem"] - .01 * k, P.at["hem"] - .05 * k, at[..., 1]) * smooth(P.at["ankle"] + .01 * k, P.at["ankle"] + .06 * k, at[..., 1])
    # So do the arms, up to the round of the shoulder.
    upper = smooth(.30, .75, way[..., 0] * np.sign(at[..., 0])) * smooth(.45, .75, arm) * smooth(P.at["wrist"], P.at["wrist"] + .03 * k, at[..., 1])
    upper = upper * smooth(P.at["shoulder"] + .005 * k, P.at["shoulder"] - .05 * k, at[..., 1])
    share = np.maximum(outer * there, upper)[..., None]
    skin = skin * (1 - share) + got * share
    # A little shade where the linen lies on the skin.
    dark = lambda gap, wide, deep: 1 - deep * np.exp(-np.maximum(gap, 0) / (wide * k)) * (gap > -.03 * k)
    skin = skin * dark(tailor.hem - y, .016, .30)[..., None] ** (arm < .3)[..., None]
    body_ = (arm < .45)[..., None]
    skin = skin * dark(y - e.read(e.waist, turn), .007, .22)[..., None] ** body_
    if body.endswith("_f"):
        skin = skin * dark(y - e.read({v: q[0] for v, q in e.band.items()}, turn), .005, .18)[..., None] ** body_
        skin = skin * dark(e.read({v: q[1] for v, q in e.band.items()}, turn) - y, .009, .28)[..., None] ** body_
    # Up to the faces in their colour.
    turn_, share = near_line(here.reshape(-1, 3), heads, line)
    if body in CALM:
        skin = calmed(skin, here, turn_, share, line, k, (lay == 0) & (arm < .3), on)
    ratio = np.stack([read(r, turn_) for r in raw_ratio(np.median(own_tones, 0), tone / 255).T], -1).reshape(here.shape)
    share = share.reshape(here.shape[:-1])
    share = (share * (arm < .3))[..., None]
    mean = np.median(skin[(share[..., 0] > .5) & on & (lay == 0)], 0) if ((share[..., 0] > .5) & on & (lay == 0)).any() else tone
    skin = skin * (1 - share) + (skin * .35 / np.maximum(mean, 1) + .65) * tone * ratio * share
    # And down to the hands in theirs.
    guv, gt, _gp, _kind, held = parts(body)
    im = cv2.imread(str(A / (body + "_gear_color.jpg")))[..., ::-1]
    u, c = guv[gt[held]].mean(1), _gp[gt[held]].mean(1)
    theirs = cv2.remap(im, (m[..., 12] * im.shape[1] - .5).astype(np.float32), (m[..., 13] * im.shape[0] - .5).astype(np.float32), cv2.INTER_LINEAR).astype(np.float32)
    dots = im[(u[:, 1] * im.shape[0]).astype(int) % im.shape[0], (u[:, 0] * im.shape[1]).astype(int) % im.shape[1]].astype(float)
    for s in "LR":
        a, b = rest["Elbow" + s], rest["Hand" + s]
        axis = b - a
        mine = np.sign(c[:, 0]) == np.sign(b[0])
        past = (c - b) @ axis / np.linalg.norm(axis) - ends[s]
        wrist = mine & (abs(past - .006 * k) < .012 * k)
        x, turn_, _, _ = around(c[wrist], a, axis / np.linalg.norm(axis), np.array([0, 0, 1.]))
        ring = np.array([ringed(turn_, dots[wrist][:, j], top=False) for j in range(3)])
        ring = ndimage.gaussian_filter1d(ring, 1.2, axis=1, mode="wrap")
        d = here - a
        far = (d @ axis - ends[s] * np.linalg.norm(axis)) / (axis @ axis)
        _, turn_, _, _ = around(here.reshape(-1, 3), a, axis / np.linalg.norm(axis), np.array([0, 0, 1.]))
        want = np.stack([read(v, turn_) for v in ring], -1).reshape(here.shape)
        side = np.sign(here[..., 0]) == np.sign(b[0])
        down = (smooth(.60, .985, far) * side * (arm > .5) * (lay == 0))[..., None]
        close = (down[..., 0] > .6) & on & ~palm
        own = np.median(skin[close], 0) if close.any() else tone
        skin = skin * (1 - down) + (skin / own * .35 + .65) * want * down
        # The hand itself is as the figure's.
        past = (d @ axis / np.linalg.norm(axis) - np.linalg.norm(axis) - ends[s]) * side * palm
        share = (smooth(.001 * k, .016 * k, past) * palm * side)[..., None]
        skin = skin * (1 - share) + theirs * share
    out = dressed(P, k, here, y, way, lay, skin, cloth, worn)
    OUT.mkdir(exist_ok=True)
    cv2.imwrite(str(OUT / (body + "_color.jpg")), out.clip(0, 255)[..., ::-1].astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 92])
    seen = np.zeros((SIZE, SIZE, 3), np.uint8)
    seen[..., 1] = 255 * (lay == 0)
    cv2.imwrite(str(OUT / (body + "_look.png")), seen, [cv2.IMWRITE_PNG_COMPRESSION, 9])
    raised(body, out, np.where(lay == 0, .012, .018))


def write(path, p, tris, uv, n, w, names, rest, flag, colour):
    """One skinned piece, its bones named as the figure's are."""
    corner = np.c_[tris.reshape(-1, 1), np.round(uv.reshape(-1, 2), 5), np.round(flag, 4)]
    _, first, index = np.unique(corner, axis=0, return_index=True, return_inverse=True)
    index = index.reshape(-1)
    v = tris.reshape(-1)[first]
    order = np.argsort(-w, 1)[:, :4]
    held = np.take_along_axis(w, order, 1)
    held /= held.sum(1, keepdims=True)
    data = [("POSITION", p[v].astype("<f4"), "VEC3", 5126), ("NORMAL", n[v].astype("<f4"), "VEC3", 5126),
            ("TEXCOORD_0", (uv.reshape(-1, 2)[first] * [1, -1] + [0, 1]).astype("<f4"), "VEC2", 5126),
            ("TEXCOORD_1", flag[first].astype("<f4"), "VEC2", 5126),
            ("COLOR_0", np.round(colour[v] * 255).astype(np.uint8), "VEC4", 5121),
            ("JOINTS_0", order[v].astype(np.uint8), "VEC4", 5121), ("WEIGHTS_0", held[v].astype("<f4"), "VEC4", 5126)]
    blob, views, acc, at = b"", [], [], {}

    def put(a, kind, comp, target=None):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(a.tobytes()), **({"target": target} if target else {})})
        blob += a.tobytes()
        acc.append({"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": kind, **({"normalized": True} if name == "COLOR_0" else {}),
                    **({"min": a.min(0).tolist(), "max": a.max(0).tolist()} if kind == "VEC3" else {})})
        return len(acc) - 1
    for name, a, kind, comp in data:
        at[name] = put(a, kind, comp, 34962)
    faces = put(index.astype("<u2" if len(v) < 65536 else "<u4"), "SCALAR", 5123 if len(v) < 65536 else 5125, 34963)
    bind = np.tile(np.eye(4), (len(names), 1, 1))
    for i, b in enumerate(names):
        bind[i, 3, :3] = -rest[b]
    inverse = put(bind.reshape(-1, 16).astype("<f4"), "MAT4", 5126)
    k = len(names)
    d = {"asset": {"version": "2.0", "generator": "tools/looks/under.py"}, "scene": 0, "scenes": [{"nodes": [k + 1]}],
         "nodes": [{"name": b, "translation": rest[b].tolist()} for b in names] + [{"name": "Under", "mesh": 0, "skin": 0}, {"name": "UnderRig", "children": list(range(k + 1))}],
         "meshes": [{"name": "Under", "primitives": [{"attributes": at, "indices": faces, "material": 0}]}],
         "materials": [{"name": "Skin", "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": .85}}],
         "skins": [{"joints": list(range(k)), "inverseBindMatrices": inverse}], "bufferViews": views, "accessors": acc, "buffers": [{"byteLength": len(blob)}]}
    text = json.dumps(d, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text
                     + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


if __name__ == "__main__":
    cache, *who = sys.argv[1:]
    with ProcessPoolExecutor(4) as pool:
        who = who or [*SKIN, *BEASTS]
        list(pool.map(make, [cache] * len(who), who))
