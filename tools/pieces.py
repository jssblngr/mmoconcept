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
    front = q[q[:, 1] > q[:, 1].max() - .006]
    width = np.ptp(front[:, 0]) * 1.4
    marks["mouth"] = {"centre": np.array([0, front[:, 1].max(), front[:, 2].mean()]), "width": width,
                      "upper": .0085 if body.name in ("elf", "dwarf_f") else .0075,
                      "lower": .0105 if body.name in ("elf", "dwarf_f") else .0095}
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
    keep |= (p[:, 2] > 1.3) & (np.abs(p[:, 0]) < .095) & (p[:, 1] > -.05)
    keep |= (p[:, 2] > 1.38) & (np.abs(p[:, 0]) < .075)
    for k in "LR":
        keep |= w[:, B["Hand" + k]] > .02
        keep |= np.linalg.norm(p - body.joints["Hand" + k], axis=1) < .085
    return keep


def skin(body, marks, part):
    """Visible skin with atlas UVs: part "head" (head and throat) or "hands".

    Seams split vertices. Skin inside the closed mouth is left out. The wrist
    seam between the two parts sits under every sleeve.
    """
    keep = skin_keep(body)
    corners = {}
    faces = []
    for f in body.groups["body"]:
        _, ids, uvs = body.faces[f]
        if not all(keep[i] for i in ids):
            continue
        if (body.points[ids, 2].mean() > 1.2) != (part == "head"):
            continue
        if all(body.uvs[t][0] > .76 and body.uvs[t][1] < .135 for t in uvs):
            continue
        faces.append([corners.setdefault((i, t), len(corners)) for i, t in zip(ids, uvs)])
    order = sorted(corners, key=corners.get)
    vid = np.array([i for i, _ in order])
    uv = np.array([body.uvs[t] for _, t in order])
    piece = Piece("Skin" if part == "head" else "Hands")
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
        scalp = (el > hairline(style, az) + .04) & (body.ear[vid] == 0)
        if not body.name.startswith("dwarf"):
            slot[scalp] = SLOTS["hair"]
        color[scalp] = .5
    piece.add(p, faces, color, body.bone_weights[vid], slot, uv)
    piece.source = vid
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
    elf = body.name in ("elf", "dwarf_f")
    for e in marks["eyes"]:
        c = e["centre"]
        s = np.sign(c[0])
        inner = abs(c[0]) - e["radius"] * (1.05 if elf else 1.15)
        outer = abs(c[0]) + e["radius"] * (1.45 if elf else 1.35)
        top = e["upper"][:, 2].max()
        for strand in range(3 if elf else 4):
            t = np.linspace(0, 1, 9)
            x = s * (inner + (outer - inner) * t)
            arch = (.0045 if elf else .0022) * np.sin(np.pi * np.clip(t * 1.25, 0, 1)) \
                + (.0035 if elf else -.001) * t
            z = top + (.0105 if elf else .0085) + arch - (.0022 if elf else .0018) * (strand - 1) \
                - (.0035 if elf else .0015) * t ** 2
            q = np.column_stack([x, np.full(len(t), c[1] + .03), z])
            line, n = surface_snap(sp, sn, q, .0009 + .0003 * strand)
            width = (.0016 if elf else .0026) * (1 - .65 * t) + .0006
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


STYLES["dwarf_m"] = dict(STYLES["human"], pole=(.08, -.86, 1), locks=18, thick=.026,
                          twist=.56, seed=17, tip=.042, fringe=None)
STYLES["dwarf_f"] = dict(STYLES["elf"], locks=20, thick=.02, twist=-1.8, seed=23,
                          gather={"around": 2.18, "el": .18, "reach": .93}, hang=1.48)


def hairline(style, az):
    """Lowest elevation of hair at each azimuth (0 forward, pi behind)."""
    a = np.abs(az)
    table = style["line"]
    return np.interp(a, [t for t, _ in table], [e for _, e in table])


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
    eye, (x, y) = paintskin.paint_eye(size, EYE_RECT, body.name)
    eye[..., 3] = 1
    img[y:y + len(eye), x:x + len(eye)] = eye
    return (np.clip(img, 0, 1) * 255).round().astype(np.uint8)


def triangles(piece, tri_uv, tri_p, tri_n):
    p, faces, uv, _, _, _ = piece.arrays()
    n = vertex_normals(p, faces)
    for f in faces:
        for k in range(1, len(f) - 1):
            ids = [f[0], f[k], f[k + 1]]
            tri_uv.append(uv[ids])
            tri_p.append(p[ids])
            tri_n.append(n[ids])


def head_pieces(body):
    marks = landmarks(body)
    s = skin(body, marks, "head")
    # Hair and brows collide with the head, neck and shoulders, not the hands.
    faces = [body.faces[f][1] for f in body.groups["body"]]
    normals = vertex_normals(body.points, faces)
    ids = group_ids(body, "body")
    ids = ids[(body.points[ids, 2] > 1.15) & (body.ear[ids] == 0)]
    sp, sn = body.points[ids], normals[ids]
    style = STYLES[body.name]
    marks["scalp"] = lambda q: smooth(spherical(marks, q)[1] - hairline(style, spherical(marks, q)[0]),
                                      -.03, .03)
    out = [s, skin(body, marks, "hands"), eyes(body, marks), lashes(body), brows(body, marks, sp, sn), hair(body, marks, sp, sn)]
    if body.name in ("human", "dwarf_m"):
        out.append(beard(body, marks))
    return out, marks
