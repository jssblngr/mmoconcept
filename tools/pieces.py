"""Skin, eyes, brows, lashes and hair for one body, as plain arrays. NumPy only.

tools/characters.py turns each Piece into a Blender object. Every vertex
carries a colour slot so that skin tone, hair colour and each garment's dye
can change without a new model. The vertex colour is a shading multiplier.
"""

import numpy as np

import paintskin
from bodies import BONES, unit

B = {n: i for i, n in enumerate(BONES)}
# Colour slots. traveler.gd keeps the same table.
SLOTS = {"fixed": 0, "skin": 1, "hair": 2, "eyes": 3, "shirt": 4, "shirt_trim": 5, "pants": 6,
         "boots": 7, "mantle": 8, "mantle_trim": 9, "metal": 10, "leather": 11, "dark": 12, "accent": 13}
WHITE = (.205, .3)       # a plain white texel, in atlas UV
EYE_RECT = (.3, .5, .46, .66)   # the iris disc, on unused torso UVs


class Piece:
    def __init__(self, name):
        self.name = name
        self.points, self.faces, self.uv, self.color, self.weights, self.slot = [], [], [], [], [], []

    def add(self, points, faces, color, weights, slot, uv=None):
        base = sum(len(p) for p in self.points)
        points = np.asarray(points, float)
        n = len(points)
        self.points.append(points)
        self.faces.extend([[base + i for i in f] for f in faces])
        color = np.asarray(color, float)
        self.color.append(np.broadcast_to(color, (n, 3)) if color.ndim == 1 else color)
        weights = np.asarray(weights, float)
        self.weights.append(np.broadcast_to(weights, (n, len(BONES))) if weights.ndim == 1 else weights)
        self.slot.append(np.full(n, SLOTS[slot]) if isinstance(slot, str) else np.broadcast_to(slot, n).copy())
        self.uv.append(np.broadcast_to(WHITE, (n, 2)) if uv is None else np.asarray(uv, float))

    def arrays(self):
        cat = lambda xs, w: np.concatenate(xs) if xs else np.zeros((0, w))  # noqa: E731
        return (cat(self.points, 3), self.faces, cat(self.uv, 2), cat(self.color, 3),
                cat(self.weights, len(BONES)), np.concatenate(self.slot) if self.slot else np.zeros(0))

    def triangles(self):
        return sum(len(f) - 2 for f in self.faces)


def bone(*pairs):
    w = np.zeros(len(BONES))
    for name, share in pairs:
        w[B[name]] = share
    return w


def vertex_normals(points, faces):
    n = np.zeros_like(points)
    for f in faces:
        for k in range(1, len(f) - 1):
            a, b, c = points[f[0]], points[f[k]], points[f[k + 1]]
            fn = np.cross(b - a, c - a)
            for i in (f[0], f[k], f[k + 1]):
                n[i] += fn
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- faces

# Lip heights above and below the parting, and the brow: where it starts and
# ends in eye radii, how many strands, its arch, slope, height over the lid,
# the gap between strands, how the tail droops and how thick it is.
FACES = {
    "human": {"lips": (.0075, .0095), "beard": True,
              "brows": {"inner": 1.15, "outer": 1.35, "strands": 4, "arch": .0022, "slope": -.001,
                        "lift": .0085, "gap": .0018, "droop": .0015, "width": .0026}},
    "elf": {"lips": (.0085, .0105),
            "brows": {"inner": 1.05, "outer": 1.45, "strands": 3, "arch": .0045, "slope": .0035,
                      "lift": .0105, "gap": .0022, "droop": .0035, "width": .0016}},
    # Halflings: thick, friendly brows that sit high and curve down at the tail.
    "halfling_m": {"lips": (.008, .0105), "beard": True,
                   "brows": {"inner": 1.1, "outer": 1.4, "strands": 4, "arch": .0035, "slope": .0002,
                             "lift": .0095, "gap": .0018, "droop": .0035, "width": .0025}},
    "halfling_f": {"lips": (.009, .0112),
                   "brows": {"inner": 1.05, "outer": 1.4, "strands": 4, "arch": .0045, "slope": .002,
                             "lift": .0115, "gap": .0019, "droop": .004, "width": .0019}},
}
# The dwarves take the human's and the elf's lips and brows.
FACES["dwarf_m"], FACES["dwarf_f"] = FACES["human"], FACES["elf"]


# ---------------------------------------------------------------- landmarks

def group_ids(body, *groups):
    return np.array(sorted({i for g in groups for f in body.groups[g] for i in body.faces[f][1]}))


def boundary_loop(body, centre, radius):
    """Body-mesh boundary vertices near a point: the rim of an eye opening."""
    count = {}
    for f in body.groups["body"]:
        ids = body.faces[f][1]
        for a, b in zip(ids, ids[1:] + ids[:1]):
            e = (min(a, b), max(a, b))
            count[e] = count.get(e, 0) + 1
    rim = {i for e, c in count.items() if c == 1 for i in e}
    rim = np.array(sorted(rim))
    near = np.linalg.norm(body.points[rim] - centre, axis=1) < radius
    return rim[near]


def landmarks(body):
    p = body.points
    marks = {"eyes": []}
    for side in "lr":
        ids = group_ids(body, f"helper-{side}-eye")
        c = p[ids].mean(0)
        r = np.linalg.norm(p[ids] - c, axis=1).mean()
        # The lid margins are the skin that touches the front of the eyeball.
        skin = group_ids(body, "body")
        d = np.linalg.norm(p[skin] - c, axis=1)
        rim = p[skin][(d < r * 1.05) & (p[skin, 1] > c[1] + r * .25)]
        marks["eyes"].append({"centre": c, "radius": r, "upper": rim[rim[:, 2] >= c[2] - .001],
                              "lower": rim[rim[:, 2] < c[2] - .001], "rim": rim})
    marks["eyes"].sort(key=lambda e: e["centre"][0])
    eye_z = np.mean([e["centre"][2] for e in marks["eyes"]])
    eye_y = np.mean([e["centre"][1] for e in marks["eyes"]])
    # Mouth: the front of the mouth interior island is the parting of the lips.
    inside = [i for f in body.groups["body"] for i, t in zip(body.faces[f][1], body.faces[f][2])
              if body.uvs[t][0] > .76 and body.uvs[t][1] < .135]
    q = p[sorted(set(inside))]
    # A fingertip shares that corner of the UV map and, on a long arm, hangs
    # as far forward as the lips: only the head counts.
    q = q[q[:, 2] > eye_z - .15]
    front = q[q[:, 1] > q[:, 1].max() - .006]
    width = np.ptp(front[:, 0]) * 1.4
    marks["mouth"] = {"centre": np.array([0, front[:, 1].max(), front[:, 2].mean()]), "width": width,
                      "upper": FACES[body.name]["lips"][0], "lower": FACES[body.name]["lips"][1]}
    if body.refined:
        # The parting itself: where the lips meet the inside of the mouth. A
        # smile lifts its corners, so it is kept as a curve.
        outer = {i for f in body.groups["body"] for i, t in zip(body.faces[f][1], body.faces[f][2])
                 if not (body.uvs[t][0] > .76 and body.uvs[t][1] < .135)}
        lip = p[sorted(set(inside) & outer)]
        # Near the mouth only: other skin can share that corner of the UV map.
        lip = lip[(lip[:, 1] > front[:, 1].max() - .02) & (np.linalg.norm(lip - front.mean(0), axis=1) < .05)]
        rise, level = np.polyfit(lip[:, 0] ** 2, lip[:, 2], 1)
        marks["mouth"].update(width=np.ptp(lip[:, 0]) + .003, line=(level, rise))
        marks["mouth"]["centre"][2] = level
    marks["ear_floor"] = body.z(1.55)
    head = body.bone_weights[:, B["Head"]] > .95
    skin = group_ids(body, "body")
    h = p[np.intersect1d(skin, np.where(head)[0])]
    nose = h[np.argmax(h[:, 1])]
    marks["nose"] = nose
    marks["cheeks"] = [np.array([s * .045, eye_y - .012, eye_z - .032]) for s in (-1, 1)]
    marks["skull"] = np.percentile(np.abs(h[np.abs(h[:, 2] - eye_z) < .02][:, 0]), 97)
    marks["jaw_back"] = eye_y - .07
    marks["brow_y"] = eye_y
    marks["eye_z"], marks["eye_y"] = eye_z, eye_y
    marks["centre"] = np.array([0, eye_y - .085, eye_z + .025])
    return marks


# ---------------------------------------------------------------- skin

def skin_keep(body):
    """Vertices that can show: head, neck, the throat and the hands with a little wrist."""
    p, w = body.points, body.bone_weights
    keep = w[:, B["Head"]] > .01
    keep |= (p[:, 2] > body.z(1.3)) & (np.abs(p[:, 0]) < .095 * body.wide) & (p[:, 1] > -.05 * body.wide)
    keep |= (p[:, 2] > body.z(1.38)) & (np.abs(p[:, 0]) < .075 * body.wide)
    for k in "LR":
        keep |= w[:, B["Hand" + k]] > .02
        keep |= np.linalg.norm(p - body.joints["Hand" + k], axis=1) < .085 * body.hand
    return keep


def skin_faces(body):
    """Body faces that can show, as indices into body.faces. The inside of the
    closed mouth is left out."""
    keep = skin_keep(body)
    out = []
    for f in body.groups["body"]:
        _, ids, uvs = body.faces[f]
        if all(keep[i] for i in ids) and not all(body.uvs[t][0] > .76 and body.uvs[t][1] < .135 for t in uvs):
            out.append(f)
    return out


def face_chart(body, marks, f):
    """Is this face part of the front of the face, from brow to chin?"""
    ids = body.faces[f][1]
    q = body.points[ids]
    return (body.bone_weights[ids, B["Head"]].min() > .9 and body.ear[ids].max() == 0
            and q[:, 1].min() > marks["eye_y"] - .034
            and q[:, 2].min() > marks["mouth"]["centre"][2] - .06 and q[:, 2].max() < marks["eye_z"] + .06)


def relayout(body, marks, size=1024, pad=10):
    """A new atlas layout: {face: uv per corner}.

    MakeHuman's own layout gives the front of the face about a fifth of the
    atlas width, so a mouth is 30 texels wide. Here the front of the face is
    its own chart at nearly three times that, the hands keep their size and
    the scalp, neck and throat, mostly under hair and cloth, shrink.
    """
    faces = skin_faces(body)
    parent = {}

    def find(a):
        while parent.setdefault(a, a) != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    front = {f for f in faces if face_chart(body, marks, f)}
    for f in faces:
        # Corners join within a chart only, so the face comes away from its island.
        keys = [(t, f in front) for t in body.faces[f][2]]
        for a, b in zip(keys, keys[1:]):
            parent[find(a)] = find(b)
    charts = {}
    for f in faces:
        charts.setdefault(find((body.faces[f][2][0], f in front)), []).append(f)
    boxes = []
    for key, members in charts.items():
        uv = np.array([body.uvs[t] for f in members for t in body.faces[f][2]])
        hand = body.points[body.faces[members[0]][1], 2].mean() < body.z(1.2)
        boxes.append([members, uv.min(0), uv.max(0), "lids" if key[1] else "hand" if hand else "rest"])
    # The front of the face is the largest chart cut from it; the lid linings stay small.
    max((b for b in boxes if b[3] == "lids"), key=lambda b: len(b[0]))[3] = "face"
    # The largest face chart that leaves room for the rest.
    for zoom in (3.6, 3.3, 3.0, 2.75, 2.5, 2.25, 2.0, 1.5):
        out = pack(body, boxes, {"face": zoom, "hand": 1.0, "lids": 1.0, "rest": .75}, size, pad)
        if out:
            return out
    raise ValueError("the skin atlas is full")


def pack(body, boxes, scales, size, pad):
    """Largest first, each at the first free place on a coarse grid. The iris
    disc and the white texel keep their places."""
    x0, y0, x1, y1 = EYE_RECT
    taken = [(x0 * size, (1 - y1) * size, x1 * size, (1 - y0) * size),
             (WHITE[0] * size - 40, (1 - WHITE[1]) * size - 40, WHITE[0] * size + 40, (1 - WHITE[1]) * size + 40)]
    out, chart = {}, {}
    for members, lo, hi, kind in sorted(boxes, key=lambda b: -np.prod((b[2] - b[1]) * scales[b[3]])):
        scale = scales[kind]
        w, h = (hi - lo) * scale * size
        place = None
        for y in range(pad, int(size - h - pad) + 1, 4):
            for x in range(pad, int(size - w - pad) + 1, 4):
                if all(x + w + pad <= a or x >= c + pad or y + h + pad <= b or y >= d + pad for a, b, c, d in taken):
                    place = (x, y)
                    break
            if place:
                break
        if place is None:
            return None
        taken.append((place[0], place[1], place[0] + w, place[1] + h))
        for f in members:
            chart[f] = len(taken)
            uv = np.array([body.uvs[t] for t in body.faces[f][2]])
            u = (place[0] + (uv[:, 0] - lo[0]) * scale * size) / size
            v = 1 - (place[1] + (hi[1] - uv[:, 1]) * scale * size) / size
            out[f] = np.column_stack([u, v])
    body.face_zoom = scales["face"]
    body.chart = chart
    return out


def skin(body, marks, part):
    """Visible skin with atlas UVs: part "head" (head and throat) or "hands".

    Seams split vertices. Skin inside the closed mouth is left out. The wrist
    seam between the two parts sits under every sleeve. A refined body keeps
    its vertices welded and carries the new layout's UVs on each corner.
    """
    keep = skin_keep(body)
    corners = {}
    faces = []
    layout = marks.get("layout")
    corner_uv, chart = [], []
    for f in body.groups["body"]:
        _, ids, uvs = body.faces[f]
        if not all(keep[i] for i in ids):
            continue
        if (body.points[ids, 2].mean() > body.z(1.2)) != (part == "head"):
            continue
        if all(body.uvs[t][0] > .76 and body.uvs[t][1] < .135 for t in uvs):
            continue
        if layout:
            faces.append([corners.setdefault((i, 0), len(corners)) for i in ids])
            corner_uv.append(layout[f])
            chart.append(body.chart[f])
        else:
            faces.append([corners.setdefault((i, t), len(corners)) for i, t in zip(ids, uvs)])
    order = sorted(corners, key=corners.get)
    vid = np.array([i for i, _ in order])
    uv = np.array([body.uvs[t] for _, t in order])
    piece = Piece("Skin" if part == "head" else "Hands")
    if layout:
        piece.corner_uv, piece.chart = corner_uv, chart
        if part == "head":
            # The decimator keeps most where the eye looks: eyes, nose and mouth.
            m = marks["mouth"]["centre"]
            piece.focus = (np.array([0, marks["nose"][1] - .02, (marks["eye_z"] + m[2]) / 2]), .06, 1.0)
    p = body.points[vid]
    # Soft occlusion under the jaw.
    color = np.ones((len(vid), 3))
    under = smooth(marks["eye_z"] - .085 - p[:, 2], 0, .03) * (p[:, 1] > marks["eye_y"] - .1)
    color *= (1 - .12 * under)[:, None]
    # Under the hair the scalp takes the hair colour, dark at the roots, so
    # thin places in the mass read as hair lying close, not as skin.
    slot = np.full(len(vid), SLOTS["skin"])
    if part == "head":
        style = STYLES[body.name]
        az, el = spherical(marks, p)
        scalp = (el > scalp_line(style, az) + .04) & (body.ear[vid] == 0)
        if not body.name.startswith("dwarf"):
            slot[scalp] = SLOTS["hair"]
        color[scalp] = .5
    piece.add(p, faces, color, body.bone_weights[vid], slot, uv)
    piece.source = vid
    if layout:
        # Vertices on a chart seam that shows are pinned through the thinning,
        # so no triangle comes to lie across it. Seams under the hair may move.
        seen = {}
        for f, at in zip(faces, corner_uv):
            for i, t in zip(f, at):
                seen.setdefault(i, set()).add(tuple(np.round(t, 5)))
        piece.pin = np.array([len(seen[i]) > 1 for i in range(len(vid))]) & (slot == SLOTS["skin"])
    return piece


def eyes(body, marks):
    piece = Piece("Eyes")
    x0, y0, x1, y1 = EYE_RECT
    cu, cv, half = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2
    for side in "lr":
        ids = group_ids(body, f"helper-{side}-eye")
        index = {v: k for k, v in enumerate(ids)}
        faces = [[index[i] for i in body.faces[f][1]] for f in body.groups[f"helper-{side}-eye"]]
        p = body.points[ids]
        c = p.mean(0)
        r = np.linalg.norm(p - c, axis=1).mean()
        d = (p - c) / r
        # Front hemisphere maps onto the disc; the back stays sclera.
        uv = np.column_stack([cu + d[:, 0] * half * .98, cv + d[:, 2] * half * .98])
        back = d[:, 1] < 0
        uv[back] = [cu + half * .9, cv]
        piece.add(p, faces, np.ones(3), bone(("Head", 1)), "fixed", uv)
    return piece


def lashes(body):
    piece = Piece("Lashes")
    for side in "lr":
        for k in (1, 2):
            g = f"helper-{side}-eyelashes-{k}"
            ids = group_ids(body, g)
            index = {v: j for j, v in enumerate(ids)}
            faces = [[index[i] for i in body.faces[f][1]] for f in body.groups[g]]
            piece.add(body.points[ids], faces, np.ones(3), bone(("Head", 1)), "dark")
    return piece


def surface_snap(skin_points, skin_normals, q, lift):
    """Move points to just above the nearest skin."""
    d = np.linalg.norm(skin_points[None] - q[:, None], axis=2)
    i = np.argmin(d, 1)
    n = skin_normals[i]
    base = q - n * ((q - skin_points[i]) * n).sum(1, keepdims=True)
    return base + n * lift, n


def brows(body, marks, sp, sn):
    """Each brow is a few tapered strands following the brow ridge."""
    piece = Piece("Brows")
    b = FACES[body.name]["brows"]
    for e in marks["eyes"]:
        c = e["centre"]
        s = np.sign(c[0])
        inner = abs(c[0]) - e["radius"] * b["inner"]
        outer = abs(c[0]) + e["radius"] * b["outer"]
        top = e["upper"][:, 2].max()
        for strand in range(b["strands"]):
            t = np.linspace(0, 1, 9)
            x = s * (inner + (outer - inner) * t)
            arch = b["arch"] * np.sin(np.pi * np.clip(t * 1.25, 0, 1)) \
                + b["slope"] * t
            z = top + b["lift"] + arch - b["gap"] * (strand - 1) \
                - b["droop"] * t ** 2
            q = np.column_stack([x, np.full(len(t), c[1] + .03), z])
            line, n = surface_snap(sp, sn, q, .0009 + .0003 * strand)
            width = b["width"] * (1 - .65 * t) + .0006
            tangent = np.gradient(line, axis=0)
            up = unit_rows(np.cross(n, tangent)) * s * -1
            pts = np.concatenate([line + up * width[:, None] / 2, line - up * width[:, None] / 2])
            m = len(t)
            faces = [[i, i + 1, m + i + 1, m + i] for i in range(m - 1)]
            shade = .5 + .1 * strand
            piece.add(pts, faces, np.array([shade] * 3), bone(("Head", 1)), "hair")
    return piece


def beard(body, marks):
    """A short full beard: a shell over the jaw, chin and upper lip, lips left bare.
    Worn by some residents. Hair slot, so it always matches the hair."""
    piece = Piece("Beard")
    p = body.points
    m = marks["mouth"]
    mz, my = m["centre"][2], m["centre"][1]
    faces = [body.faces[f][1] for f in body.groups["body"]]
    normals = vertex_normals(p, faces)
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    head = (body.bone_weights[:, B["Head"]] > .5) & (body.ear == 0)
    lips = (np.abs(x) < m["width"] / 2 + .004) & (z > mz - m["lower"] - .001) & (z < mz + m["upper"])
    under = mz - .06 + .03 * smooth(np.abs(x), .02, .07)
    top = np.where(np.abs(x) > .055, marks["eye_z"] - .03, mz + .016 + .012 * smooth(np.abs(x), .02, .05))
    keep = head & ~lips & (z > under) & (z < top) & (y > marks["jaw_back"] + .01) & (normals[:, 2] < .7)
    faces = [f for f in faces if keep[f].all()]
    used = sorted({i for f in faces for i in f})
    index = {v: k for k, v in enumerate(used)}
    q = p[used]
    chin = 1 - smooth(np.abs(q[:, 0]), .01, .07)
    rng = np.random.default_rng(31)
    lift = .004 + .007 * chin + .002 * rng.random(len(q))
    pts = q + normals[used] * lift[:, None]
    shade = .7 + .12 * rng.random(len(q)) - .08 * chin
    piece.add(pts, [[index[i] for i in f] for f in faces], np.repeat(shade[:, None], 3, 1),
              bone(("Head", 1)), "hair")
    return piece


def unit_rows(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


# ---------------------------------------------------------------- hair

def spherical(marks, p):
    r = p - marks["centre"]
    az = np.arctan2(r[..., 0], r[..., 1])
    el = np.arctan2(r[..., 2], np.hypot(r[..., 0], r[..., 1]))
    return az, el


STYLES = {
    # Short to medium, parted on his left and swept to his right, a little tousled.
    "human": {"line": [(0, .52), (.4, .5), (.75, .4), (1.05, .28), (1.45, .2), (1.75, .02),
                       (2.1, -.45), (2.6, -.85), (np.pi, -.95)],
              "pole": (-.14, -.42, 1), "locks": 22, "rows": 10, "seed": 4,
              "thick": .019, "side": .007, "tip": .065, "twist": -1.05, "back": .25,
              "fringe": {"side": 1, "base": .04, "lean": .14}, "colour": "3b2a20"},
    # Long and grey, combed back from the brow, off her right temple, past the
    # ears and down to the upper back. The ears stay clear.
    "elf": {"line": [(0, .54), (.45, .5), (.8, .4), (1.1, .32), (1.4, .28), (1.7, .24),
                     (1.95, .12), (2.2, -.3), (2.6, -.6), (np.pi, -.7)],
            "pole": (.16, 1, .3), "locks": 26, "rows": 14, "seed": 11,
            "gather": {"around": 2.0, "el": -.42, "reach": .9},
            "thick": .012, "side": .005, "tip": .03, "twist": .9, "back": .3,
            "fringe": {"side": -1, "base": .06, "lean": .26}, "colour": "aaa49a",
            "hang": 1.3, "hang_from": 2.05, "release": -.42},
}
# Halflings have curls: a mop of round locks (see curls). "curl" is the number
# of locks along one edge of the sphere they are laid out on, "bulk" the depth
# of the mass at the sides and on top, and "drop" how far it hangs below
# "release" behind the ears, in metres for each radian of hairline.
STYLES["halfling_m"] = {
    # A short mop, low on the brow, with sideburns in front of the ears.
    "line": [(0, .4), (.45, .38), (.8, .28), (1.0, .05), (1.16, -.3), (1.3, -.36), (1.4, -.05),
             (1.5, .12), (1.85, .1), (2.0, -.25), (2.4, -.75), (np.pi, -.85)],
    "curl": 3, "seed": 7, "bulk": (.017, .03), "edge": .1, "pole": (0, 0, 1), "colour": "7a4a26"}
STYLES["halfling_f"] = {
    # Fuller and longer: curls low on the brow and beside the cheeks, clear of
    # the ears, and a bob behind them that reaches the nape.
    "line": [(0, .36), (.45, .32), (.8, .2), (1.0, 0), (1.15, -.32), (1.27, -.4), (1.38, -.05),
             (1.5, .1), (1.8, .08), (1.95, -.5), (2.1, -1.3), (np.pi, -1.35)],
    "curl": 3, "seed": 12, "bulk": (.025, .032), "edge": .1, "pole": (0, 0, 1), "colour": "a8552a",
    "release": -.18, "drop": .08}


STYLES["dwarf_m"] = dict(STYLES["human"], pole=(.08, -.86, 1), locks=18, thick=.026,
                          twist=.56, seed=17, tip=.042, fringe=None)
STYLES["dwarf_f"] = dict(STYLES["elf"], locks=20, thick=.02, twist=-1.8, seed=23,
                          gather={"around": 2.18, "el": .18, "reach": .93}, hang=1.48)


def hairline(style, az):
    """Lowest elevation of hair at each azimuth (0 forward, pi behind)."""
    a = np.abs(az)
    table = style["line"]
    return np.interp(a, [t for t, _ in table], [e for _, e in table])


def scalp_line(style, az):
    """Where the scalp ends under the hair: the hairline, but no lower than the
    skull where a longer cut hangs free."""
    line = hairline(style, az)
    if "release" in style and "curl" in style:
        line = np.maximum(line, style["release"] - .12)
    return line


def ear_roots(body):
    roots = []
    for s in (-1, 1):
        sel = (body.ear > 0) & (np.sign(body.points[:, 0]) == s)
        q = body.points[sel]
        roots.append(q[np.argmin(np.abs(q[:, 0]))] if len(q) else np.zeros(3))
    return roots


class Scalp:
    """Radius of the head from its centre in any direction, and the pole frame."""

    def __init__(self, body, marks, style):
        p = body.points
        skin = group_ids(body, "body")
        head = skin[(body.bone_weights[skin, B["Head"]] > .5) & (body.ear[skin] == 0)]
        rel = p[head] - marks["centre"]
        self.r = np.linalg.norm(rel, axis=1)
        self.dirs = rel / self.r[:, None]
        self.c = marks["centre"]
        self.pole = unit(np.array(style["pole"], float))
        self.e1 = unit(np.cross([0, 1, 0], self.pole))
        self.e2 = np.cross(self.pole, self.e1)

    def radius(self, d):
        dots = d @ self.dirs.T
        i = np.argpartition(-dots, 10, 1)[:, :10]
        near = np.take_along_axis(dots, i, 1)
        w = np.exp((near - 1) / .0008)
        return (self.r[i] * w).sum(1) / np.maximum(w.sum(1), 1e-12)

    def direction(self, s, psi):
        s, psi = np.broadcast_arrays(s, psi)
        return (np.cos(s)[..., None] * self.pole + np.sin(s)[..., None]
                * (np.cos(psi)[..., None] * self.e1 + np.sin(psi)[..., None] * self.e2))


def hair(body, marks, sp, sn):
    """A sculpted shell of locks combed out from the crown, with stepped tips.

    Each lock is a ridge between grooves. Tips reach past the hairline at the
    lock centres, so the edge reads as hair rather than a cap. In long hair the
    columns behind the ears leave the head and fall down the back.
    """
    style = STYLES[body.name]
    rng = np.random.default_rng(style["seed"])
    head = Scalp(body, marks, style)
    if style.get("gather"):
        return swept_back(body, marks, style, head, rng, sp, sn)
    if style.get("curl"):
        return curls(marks, style, head, rng, sp, sn)
    n_locks, rows = style["locks"], style["rows"]
    cols = n_locks * 4
    psi = np.linspace(0, 2 * np.pi, cols, endpoint=False) + rng.uniform(0, .05)
    closed = True
    if style.get("brow"):
        # The pole sits on the brow: spread the columns over the arc that grows hair.
        arc = arc_of_hair(head, marks, style)
        psi = np.linspace(arc[0], arc[1], cols)
        closed = False
    # Uneven locks: some broad, some narrow.
    psi_lock = psi + .5 * np.pi / n_locks * np.sin(3 * psi + rng.uniform(0, 6)) \
        + .35 * np.pi / n_locks * np.sin(7 * psi + rng.uniform(0, 6))
    s_grid = np.linspace(0, 3.1, 480)
    d = head.direction(s_grid[None, :], psi[:, None])
    az_g, el_g = spherical(marks, marks["centre"] + d)
    inside = el_g > hairline(style, az_g)
    # A pole outside the hair (hair combed back from the brow) starts each
    # column where it enters the hairline.
    first = np.argmax(inside, 1)
    grows = inside.any(1) & (s_grid[first] < 1.45)
    after = inside | (np.arange(len(s_grid))[None, :] < first[:, None])
    s_start = s_grid[first]
    s_line = s_grid[np.where(after.all(1), len(s_grid) - 1, np.argmin(after, 1))]
    u = np.linspace(0, 1, rows + 1)
    toward_face = smooth(np.sin(psi), .1, .9)
    side = smooth(np.abs(np.cos(psi)), .4, .95) * (1 - toward_face)
    twist = style["twist"] * toward_face + style.get("back", 0) * side * np.sign(np.cos(psi))
    lock_psi = psi_lock[:, None] + twist[:, None] * u[None, :] ** 1.4
    # Grooves deepen away from the crown so the whorl stays soft.
    g = .5 + .5 * np.cos(n_locks * lock_psi)
    g = 1 - (1 - g) * smooth(u, 0, .35)[None, :]
    which = np.round(lock_psi[:, -1] * n_locks / (2 * np.pi)).astype(int) % n_locks
    jitter = rng.uniform(.55, 1.35, n_locks)[which]
    tip = style["tip"] * g[:, -1] ** 1.2 * jitter
    fringe = style.get("fringe")
    if fringe:
        # Longer toward one side, so the brow line runs on a diagonal.
        lean = smooth(np.cos(psi) * fringe["side"], -.3, .9)
        tip += toward_face * (fringe["base"] + fringe["lean"] * lean) * (.4 + .6 * g[:, -1])
    s_end = s_line + tip
    hang = np.zeros(cols, bool)
    if "hang" in style:
        az_end = spherical(marks, marks["centre"] + head.direction(s_end, psi))[0]
        hang = np.abs(az_end) > style["hang_from"]
        # Hanging columns leave the head at the back of the skull.
        above = (el_g > style["release"]) | (s_grid[None, :] < s_start[:, None])
        s_release = s_grid[np.where(above.all(1), len(s_grid) - 1, np.argmin(above, 1))]
        s_end = np.where(hang, s_release, s_end)
    s = s_start[:, None] + (s_end - s_start)[:, None] * u[None, :]
    dirs = head.direction(s, psi[:, None])
    r = head.radius(dirs.reshape(-1, 3)).reshape(cols, rows + 1)
    az, el = spherical(marks, marks["centre"] + dirs)
    top = smooth(el, -.1, .7)
    t = (style["side"] + (style["thick"] - style["side"]) * top) * (.45 + .55 * g ** .7)
    t *= rng.uniform(.85, 1.15, n_locks)[which][:, None]
    thin = 1 - .88 * smooth(s, s_line[:, None] - .12, s_end[:, None] + .001)
    t *= np.where(hang[:, None], 1, thin)
    if style.get("brow"):
        # Roots lie flat at the brow and rise into the swept mass.
        t *= .25 + .75 * smooth(u, 0, .3)[None, :]
    t += .0035
    pts = marks["centre"] + dirs * (r + t)[..., None]
    shade = (.58 + .42 * g ** .8) * (.8 + .2 * top) * (1 + .1 * np.exp(-((el - .62) / .16) ** 2))
    shade *= rng.uniform(.94, 1.06, n_locks)[which][:, None]
    if hang.any():
        pts, shade = fall(pts, shade, g, hang, style, rng, sp, sn)
    tie = None
    if style.get("brow") and hang.any():
        # Gathered at the nape and bound with a leather tie.
        pts, tie = gather(pts, hang, rows, marks)
    n_rows = pts.shape[1] - 1
    piece = Piece("Hair")
    faces = []
    for i in range(cols if closed else cols - 1):
        j = (i + 1) % cols
        for k in range(n_rows):
            if k >= rows and not (hang[i] and hang[j]) or not (grows[i] and grows[j]):
                continue
            faces.append([i * (n_rows + 1) + k, j * (n_rows + 1) + k, j * (n_rows + 1) + k + 1,
                          i * (n_rows + 1) + k + 1])
    flat = pts.reshape(-1, 3)
    piece.add(flat, faces, np.repeat(shade.reshape(-1, 1), 3, 1), hair_weights(flat, marks), "hair")
    if tie is not None:
        ring, ring_faces = tie
        piece.add(ring, ring_faces, np.full(3, .9), hair_weights(ring, marks), "leather")
    return piece


def geodesic(f):
    """An icosahedron with every edge cut in f: unit directions and triangles."""
    t = (1 + 5 ** .5) / 2
    v = np.array([(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t),
                  (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)], float)
    sides = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4),
             (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9),
             (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    index, dirs, tris = {}, [], []
    for a, b, c in sides:
        at = {}
        for i in range(f + 1):
            for j in range(f + 1 - i):
                q = unit(v[a] * (f - i - j) + v[b] * i + v[c] * j)
                key = tuple(np.round(q, 6))
                if key not in index:
                    index[key] = len(dirs)
                    dirs.append(q)
                at[i, j] = index[key]
        for i in range(f):
            for j in range(f - i):
                tris.append((at[i, j], at[i + 1, j], at[i, j + 1]))
                if i + j < f - 1:
                    tris.append((at[i + 1, j], at[i + 1, j + 1], at[i, j + 1]))
    return np.array(dirs), np.array(tris)


def curls(marks, style, head, rng, sp, sn):
    """A mop of curls: round locks packed over the scalp, each a dome with a
    dark valley around it.

    The locks sit on the points of a coarse sphere and the mesh on a finer one
    that shares them, so every lock has a crown, a ring of shoulders and a
    valley, with no triangles spent elsewhere. A slow warp and uneven heights
    keep the pattern from reading as a grid. At the hairline the mass tucks in
    to the skin along a clean edge, so the outer locks overhang the brow.
    Behind the ears a longer cut leaves the skull and hangs.
    """
    n = style["curl"]
    dirs, tris = geodesic(4 * n)
    crowns = np.array([np.argmin(np.linalg.norm(dirs - c, axis=1)) for c in geodesic(n)[0]])
    # Turn the whole pattern a little and warp it slowly.
    turn = rng.uniform(0, 2 * np.pi, 3)
    for k, ang in enumerate(turn):
        c, s_ = np.cos(ang), np.sin(ang)
        i, j = (k + 1) % 3, (k + 2) % 3
        dirs[:, i], dirs[:, j] = c * dirs[:, i] - s_ * dirs[:, j], s_ * dirs[:, i] + c * dirs[:, j]
    phase = rng.uniform(0, 6, (2, 3))
    dirs = unit_rows(dirs + .07 * np.sin(3.1 * dirs[:, [1, 2, 0]] + phase[0])
                     + .05 * np.sin(5.3 * dirs[:, [2, 0, 1]] + phase[1]))
    centres = dirs[crowns]
    ang = np.arccos(np.clip(dirs @ centres.T, -1, 1))
    which = np.argmin(ang, 1)
    near = ang[np.arange(len(dirs)), which]
    spacing = 1.107 / n
    height = rng.uniform(.7, 1.3, len(centres))[which]
    dome = np.sqrt(np.clip(1 - (near / (.52 * spacing)) ** 2, 0, 1)) * height
    # Each lock leans down over the one below, like a curl and not a ball.
    lean = -(dirs - centres[which])[:, 2] / (.5 * spacing)
    dome *= 1 + .4 * np.clip(lean, -1, 1)
    az, el = spherical(marks, marks["centre"] + dirs)
    line = hairline(style, az)
    edge = style["edge"]
    # Everything below the hairline gathers on one line just under it.
    under = el < line - edge
    el_c = np.where(under, line - edge, el)
    release = style.get("release")
    fall = np.zeros(len(dirs))
    if release is not None:
        behind = smooth(np.abs(az), 1.85, 2.0)
        fall = np.clip(release - el_c, 0, None) * behind
        el_c = np.where(behind > 0, np.maximum(el_c, release * behind + el_c * (1 - behind)), el_c)
    d = np.column_stack([np.sin(az) * np.cos(el_c), np.cos(az) * np.cos(el_c), np.sin(el_c)])
    top = smooth(el_c, -.1, .7)
    side, crown = style["bulk"]
    taper = smooth(el - line, -edge, .12)
    t = (side + (crown - side) * top) * (.45 + .55 * dome) * taper + .0035
    pts = marks["centre"] + d * (head.radius(d) + t)[:, None]
    if release is not None:
        # The hang: straight down from where it leaves the skull, turning under at the end.
        f = fall / max(fall.max(), 1e-9)
        pts[:, 2] -= fall * style["drop"]
        pts[:, :2] *= (1 + .08 * np.sin(np.pi * f) - .1 * f ** 2)[:, None]
        hung = fall > 0
        pts[hung] = collide(pts[hung], sp, sn, .01 + .012 * dome[hung])[0]
    shade = (.5 + .5 * np.clip(dome, 0, 1) ** .8) * (.84 + .16 * top) * (1 - .12 * np.clip(-lean, 0, 1))
    shade *= rng.uniform(.92, 1.08, len(centres))[which]
    keep = [f for f in tris if not under[f].all()]
    used = np.unique(keep)
    index = np.full(len(dirs), -1)
    index[used] = np.arange(len(used))
    piece = Piece("Hair")
    piece.add(pts[used], [[index[i] for i in f] for f in keep], np.repeat(shade[used, None], 3, 1),
              hair_weights(pts[used], marks), "hair")
    piece.ratio = None      # built at its final density
    return piece


def gather(pts, hang, rows, marks):
    """Draw the hanging columns into a tail below the tie, flaring a little, then tapering."""
    cols = np.nonzero(hang)[0]
    tail = pts[cols, rows:]
    centre = tail.mean(0)
    n = tail.shape[1]
    f = np.linspace(0, 1, n)
    spread = .9 - .3 * smooth(f, 0, .15) + .3 * smooth(f, .2, .75) - .45 * smooth(f, .8, 1)
    pts[cols, rows:] = centre[None] + (tail - centre[None]) * spread[None, :, None]
    # The tie sits just below the head, around the gathered hair.
    k = rows + 1
    c = pts[cols, k].mean(0)
    radius = np.linalg.norm(pts[cols, k] - c, axis=1).max() + .004
    axis = unit(pts[cols, k + 1].mean(0) - pts[cols, k - 1].mean(0))
    a = unit(np.cross(axis, [1, 0, 0]))
    b = np.cross(axis, a)
    ring = []
    for h in (-.009, .009):
        for i in range(10):
            ang = 2 * np.pi * i / 10
            ring.append(c + axis * h + radius * (np.cos(ang) * a + np.sin(ang) * b))
    faces = [[i, (i + 1) % 10, 10 + (i + 1) % 10, 10 + i] for i in range(10)]
    return pts, (np.array(ring), faces)


def slerp(a, b, t):
    dot = np.clip((a * b).sum(-1, keepdims=True), -1, 1)
    w = np.arccos(dot)
    sw = np.maximum(np.sin(w), 1e-6)
    return np.sin((1 - t) * w) / sw * a + np.sin(t * w) / sw * b


def swept_back(body, marks, style, head, rng, sp, sn):
    """Combed back from the hairline above the ears, gathered at the nape and tied.

    Every column runs from its root on the hairline toward one gathering point,
    so the sides behind the ears are covered and the ears stay clear. Below the
    tie the hair falls as a grooved tail to the upper back.
    """
    n_locks, rows = style["locks"], style["rows"]
    cols = n_locks * 4
    a_max = style["gather"]["around"]
    az = np.linspace(-a_max, a_max, cols)
    el = hairline(style, az) + .01
    roots = np.column_stack([np.sin(az) * np.cos(el), np.cos(az) * np.cos(el), np.sin(el)])
    g_el = style["gather"]["el"]
    goal = np.array([0, -np.cos(g_el), np.sin(g_el)])
    u = np.linspace(0, style["gather"]["reach"], rows + 1)
    # Paths bow outward a little so the mass is rounded, not drawn tight.
    dirs = slerp(roots[:, None], goal[None, None], u[None, :, None])
    dirs = unit_rows(dirs + np.array([0, 0, .12])[None, None] * np.sin(np.pi * u)[None, :, None]
                     * np.cos(az)[:, None, None])
    phase = np.linspace(0, 1, cols)
    sweep = phase[:, None] + style["twist"] * .02 * u[None, :] * np.cos(az)[:, None]
    g = .5 + .5 * np.cos(2 * np.pi * n_locks * sweep)
    g = 1 - (1 - g) * smooth(u / u[-1], 0, .2)[None, :]
    r = head.radius(dirs.reshape(-1, 3)).reshape(cols, rows + 1)
    _, elev = spherical(marks, marks["centre"] + dirs)
    top = smooth(elev, -.2, .6)
    t = (style["side"] + (style["thick"] - style["side"]) * top) * (.5 + .5 * g ** .7)
    t *= rng.uniform(.88, 1.12, cols)[:, None]
    t *= .3 + .7 * smooth(u / u[-1], 0, .25)[None, :]
    t += .0035
    pts = marks["centre"] + dirs * (r + t)[..., None]
    shade = (.58 + .42 * g ** .8) * (.82 + .18 * top) * (1 + .1 * np.exp(-((elev - .62) / .16) ** 2))
    piece = Piece("Hair")
    faces = [[i * (rows + 1) + k, (i + 1) * (rows + 1) + k, (i + 1) * (rows + 1) + k + 1,
              i * (rows + 1) + k + 1] for i in range(cols - 1) for k in range(rows)]
    flat = pts.reshape(-1, 3)
    piece.add(flat, faces, np.repeat(shade.reshape(-1, 1), 3, 1), hair_weights(flat, marks), "hair")
    if body.name == "dwarf_f":
        return piece  # dwarves.adorn closes the gather with a coil
    # The tail: a grooved tube from the gathered ends to the upper back.
    ends = pts[:, -1]
    top_c = ends.mean(0)
    top_c = top_c + unit(marks["centre"] - top_c) * .012
    radius0 = max(.016, np.linalg.norm(ends - top_c, axis=1).mean())
    n_round, n_down = 20, 9
    a = np.linspace(0, 2 * np.pi, n_round, endpoint=False)
    zs = np.linspace(0, 1, n_down + 1)
    end_z = style["hang"]
    ring_pts, ring_shade = [], []
    for f in zs:
        width = radius0 * (1 - .2 * smooth(f, 0, .12) + .45 * smooth(f, .15, .7) - .9 * smooth(f, .78, 1))
        c = top_c + np.array([0, -.03 * np.sin(np.pi * f * .5) - .012 * f, (end_z - top_c[2]) * f])
        groove = .82 + .18 * np.cos(7 * a + f * 1.2)
        ring = c + width * groove[:, None] * np.column_stack([np.cos(a), .7 * np.sin(a), np.zeros(n_round)])
        ring, _ = collide(ring, sp, sn, .008)
        ring_pts.append(ring)
        ring_shade.append((.6 + .4 * groove) * (.95 - .15 * f))
    tube = np.concatenate(ring_pts + [ring_pts[0].mean(0)[None], ring_pts[-1].mean(0)[None]])
    tube_faces = [[k * n_round + i, k * n_round + (i + 1) % n_round,
                   (k + 1) * n_round + (i + 1) % n_round, (k + 1) * n_round + i]
                  for k in range(n_down) for i in range(n_round)]
    # Close both ends so the tube never shows its inside.
    top, tip = len(tube) - 2, len(tube) - 1
    tube_faces += [[top, (i + 1) % n_round, i] for i in range(n_round)]
    last = n_down * n_round
    tube_faces += [[tip, last + i, last + (i + 1) % n_round] for i in range(n_round)]
    tone = np.concatenate(ring_shade + [np.array([.75, .6])])
    piece.add(tube, tube_faces, np.repeat(tone[:, None], 3, 1), hair_weights(tube, marks), "hair")
    # A leather tie just below the gather.
    k = 1
    c = ring_pts[k].mean(0)
    rad = np.linalg.norm(ring_pts[k] - c, axis=1).max() + .003
    tie = [c + np.array([0, 0, h]) + rad * np.column_stack([np.cos(a), .72 * np.sin(a), np.zeros(n_round)])
           for h in (-.008, .008)]
    tie = np.concatenate(tie)
    piece.add(tie, [[i, (i + 1) % n_round, n_round + (i + 1) % n_round, n_round + i] for i in range(n_round)],
              np.full(3, .9), hair_weights(tie, marks), "leather")
    return piece


def arc_of_hair(head, marks, style):
    """The range of column angles that enter the hair soon after leaving the pole."""
    psi = np.linspace(0, 2 * np.pi, 720, endpoint=False)
    s_grid = np.linspace(0, 1.45, 110)
    d = head.direction(s_grid[None, :], psi[:, None])
    az, el = spherical(marks, marks["centre"] + d)
    ok = (el > hairline(style, az)).any(1)
    # Rotate so the arc does not wrap, then take its ends.
    start = np.argmin(ok)
    ok = np.roll(ok, -start)
    psi = np.roll(psi, -start)
    first, last = np.argmax(ok), len(ok) - 1 - np.argmax(ok[::-1])
    lo, hi = psi[first], psi[last]
    return lo, hi if hi > lo else hi + 2 * np.pi


def fall(pts, shade, g, hang, style, rng, sp, sn, rows=8):
    """Continue the hanging columns down the back as a weighted curtain."""
    cols = len(pts)
    last, before = pts[:, -1], pts[:, -2]
    out = np.repeat(last[:, None], rows, 1)
    tone = np.repeat(shade[:, -1:], rows, 1)
    end = style["hang"] + rng.uniform(-.015, .02, cols) - .04 * g[:, -1]
    lead = unit_rows(last - before)
    for k in range(1, rows + 1):
        f = k / rows
        drop = last[:, 2] - end
        # A short continuation of the skull's curve, then straight down.
        bend = last + lead * .04 * f + np.column_stack([
            -last[:, 0] * .2 * smooth(np.full(cols, f), .1, .8),
            -.012 * f * np.ones(cols), -drop * f])
        q, _ = collide(bend, sp, sn, .012 + .006 * g[:, -1])
        out[:, k - 1] = np.where(hang[:, None], q, last)
        tone[:, k - 1] = shade[:, -1] * (1 - .14 * f)
    return np.concatenate([pts, out], 1), np.concatenate([shade, tone], 1)


def hair_weights(q, marks):
    """Hair rides the head, handing over to the chest below the nape."""
    chest = smooth(marks["eye_z"] - .1 - q[:, 2], 0, .1)
    w = np.zeros((len(q), len(BONES)))
    w[:, B["Head"]] = 1 - chest
    w[:, B["Chest"]] = chest
    return w


def nearest(q, sp, sn, k=6):
    """Smoothed closest surface point and normal for each query."""
    d = np.linalg.norm(sp[None] - q[:, None], axis=2)
    i = np.argpartition(d, k, 1)[:, :k]
    w = 1 / (np.take_along_axis(d, i, 1) + 1e-4) ** 2
    w /= w.sum(1, keepdims=True)
    base = (sp[i] * w[..., None]).sum(1)
    n = unit_rows((sn[i] * w[..., None]).sum(1))
    return base, n


def collide(q, sp, sn, gap):
    base, n = nearest(q, sp, sn)
    depth = ((q - base) * n).sum(1)
    push = np.clip(gap - depth, 0, None)
    return q + n * push[:, None], n


# ---------------------------------------------------------------- atlas

def atlas(body, skins, marks, size=1024):
    """Paint the skin multipliers, the iris and the white texel. Returns uint8 RGBA."""
    tri_uv, tri_p, tri_n = [], [], []
    for piece in skins:
        triangles(piece, tri_uv, tri_p, tri_n)
    pos, nor, hit = paintskin.rasterise(tri_uv, tri_p, tri_n, size)
    img = paintskin.paint(pos, nor, hit, marks, body.name)
    img, hit = paintskin.dilate(img, hit, 8)
    img[~hit] = [1, 1, 1, 1]
    if body.refined:
        # Between the charts the atlas takes the skin's middle tone, so the
        # small mipmaps do not draw pale lines along the seams. The white
        # texel, which hair and cloth use, keeps a white surround.
        plain = img[hit][:, :3].mean(0)
        x, y = int(WHITE[0] * size), int((1 - WHITE[1]) * size)
        far = ~hit
        far[y - 48:y + 48, x - 48:x + 48] = False
        img[far, :3] = plain
    eye, (x, y) = paintskin.paint_eye(size, EYE_RECT, body.name)
    eye[..., 3] = 1
    img[y:y + len(eye), x:x + len(eye)] = eye
    return (np.clip(img, 0, 1) * 255).round().astype(np.uint8)


def carry_uv(piece, points, tris, k=24):
    """Atlas UVs for a thinned copy of a charted piece, one per triangle corner.

    Thinning a welded mesh drags UVs across the chart seams. So each thinned
    triangle is given the chart of the surface under its middle, and each of
    its corners the UV of the nearest place on that chart, a little past the
    chart's edge where the triangle reaches over a seam.
    """
    p, faces, _, _, _, _ = piece.arrays()
    sp, su, sc = [], [], []
    for i, f in enumerate(faces):
        for j in range(1, len(f) - 1):
            sp.append(p[[f[0], f[j], f[j + 1]]])
            su.append(piece.corner_uv[i][[0, j, j + 1]])
            sc.append(piece.chart[i])
    sp, su, sc = np.array(sp), np.array(su), np.array(sc)
    mid = sp.mean(1)

    def place(q, pick, toward=None):
        """The nearest of the picked source triangles to each point: index, weights.

        A point on a seam has a place on either side of it, so the triangle is
        chosen for a point a little way in, toward the thinned triangle's middle.
        """
        best = np.zeros(len(q), int)
        bary = np.zeros((len(q), 3))
        for a in range(0, len(q), 512):
            qa = q[a:a + 512]
            if toward is not None:
                qa = qa + .08 * (toward[a:a + 512] - qa)
            d = np.linalg.norm(mid[pick][None] - qa[:, None], axis=2)
            n = min(k, len(pick))
            cand = pick[np.argpartition(d, n - 1, 1)[:, :n]]
            t = sp[cand]
            e1, e2, r = t[:, :, 1] - t[:, :, 0], t[:, :, 2] - t[:, :, 0], qa[:, None] - t[:, :, 0]
            d11, d12, d22 = (e1 * e1).sum(-1), (e1 * e2).sum(-1), (e2 * e2).sum(-1)
            r1, r2 = (r * e1).sum(-1), (r * e2).sum(-1)
            det = np.maximum(d11 * d22 - d12 * d12, 1e-18)
            v, w = (d22 * r1 - d12 * r2) / det, (d11 * r2 - d12 * r1) / det
            free = np.stack([1 - v - w, v, w], -1)
            inside = np.clip(free, 0, None)
            inside /= inside.sum(-1, keepdims=True)
            gap = np.linalg.norm((inside[..., None] * t).sum(2) - qa[:, None], axis=-1)
            i = np.argmin(gap, 1)
            rows = np.arange(len(qa))
            best[a:a + 512] = cand[rows, i]
            if toward is not None:
                # Weights for the point itself, in the triangle chosen for its neighbour.
                t = sp[cand[rows, i]]
                e1, e2, r = t[:, 1] - t[:, 0], t[:, 2] - t[:, 0], q[a:a + 512] - t[:, 0]
                d11, d12, d22 = (e1 * e1).sum(-1), (e1 * e2).sum(-1), (e2 * e2).sum(-1)
                r1, r2 = (r * e1).sum(-1), (r * e2).sum(-1)
                det = np.maximum(d11 * d22 - d12 * d12, 1e-18)
                v, w = (d22 * r1 - d12 * r2) / det, (d11 * r2 - d12 * r1) / det
                bary[a:a + 512] = np.clip(np.stack([1 - v - w, v, w], -1), -.6, 1.6)
            else:
                bary[a:a + 512] = free[rows, i]
        return best, bary

    every = np.arange(len(sp))
    chart = sc[place(points[tris].mean(1), every)[0]]
    out = np.zeros((len(tris), 3, 2))
    for c in np.unique(chart):
        rows = np.nonzero(chart == c)[0]
        corners = points[tris[rows]]
        i, bary = place(corners.reshape(-1, 3), every[sc == c], np.repeat(corners.mean(1), 3, 0))
        out[rows] = (bary[..., None] * su[i]).sum(1).reshape(-1, 3, 2)
    return out


def triangles(piece, tri_uv, tri_p, tri_n):
    p, faces, uv, _, _, _ = piece.arrays()
    n = vertex_normals(p, faces)
    corner = getattr(piece, "corner_uv", None)
    for i, f in enumerate(faces):
        for k in range(1, len(f) - 1):
            ids = [f[0], f[k], f[k + 1]]
            tri_uv.append(uv[ids] if corner is None else corner[i][[0, k, k + 1]])
            tri_p.append(p[ids])
            tri_n.append(n[ids])


def head_pieces(body):
    marks = landmarks(body)
    if body.refined:
        marks["layout"] = relayout(body, marks)
    s = skin(body, marks, "head")
    # Hair and brows collide with the head, neck and shoulders, not the hands.
    faces = [body.faces[f][1] for f in body.groups["body"]]
    normals = vertex_normals(body.points, faces)
    ids = group_ids(body, "body")
    ids = ids[(body.points[ids, 2] > body.z(1.15)) & (body.ear[ids] == 0)]
    sp, sn = body.points[ids], normals[ids]
    style = STYLES[body.name]
    marks["scalp"] = lambda q: smooth(spherical(marks, q)[1] - scalp_line(style, spherical(marks, q)[0]),
                                      -.03, .03)
    out = [s, skin(body, marks, "hands"), eyes(body, marks), lashes(body), brows(body, marks, sp, sn), hair(body, marks, sp, sn)]
    if FACES[body.name].get("beard"):
        out.append(beard(body, marks))
    return out, marks
