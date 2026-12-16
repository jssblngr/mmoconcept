"""Clothing for one body, as Pieces. NumPy only.

Shirts, trousers and boots are cut from the body's own CC0 MakeHuman helper
meshes (the close-fitting "tights" and the "skirt"), so each body gets its own
fit: his are straighter, hers follow bust, waist and hips. Mantles, the hood
and the circlet are built around the posed body. Every vertex carries a colour
slot (pieces.SLOTS) and a shade, so one cut serves every dye.

Piece names are what game/character.gd asks for:
  Tunic, Linen, Belt, Breeches, Boots, Ember, Fern, Dusk, Tide, Hood, Circlet
"""

import numpy as np

from bodies import BONES, unit
from pieces import B, Piece, group_ids, smooth, unit_rows, vertex_normals


def noise(p, scale, seed, octaves=4):
    r = np.random.default_rng(seed)
    out = np.zeros(len(p))
    for _ in range(octaves):
        d = unit(r.normal(size=3))
        out += np.sin(p @ d * scale * r.uniform(.7, 1.4) + r.uniform(0, 6.3))
    return out / octaves


class Cloth:
    """A region of a helper mesh: faces, posed points, normals, weights."""

    def __init__(self, body, group, keep):
        p = body.points
        ids = group_ids(body, group)
        faces = [body.faces[f][1] for f in body.groups[group]]
        n_all = vertex_normals(p, faces)
        mask = np.zeros(len(p), bool)
        mask[ids] = keep(p[ids])
        faces = [f for f in faces if all(mask[i] for i in f)]
        used = sorted({i for f in faces for i in f})
        index = {v: k for k, v in enumerate(used)}
        self.faces = [[index[i] for i in f] for f in faces]
        self.p = p[used].copy()
        self.n = n_all[used]
        self.w = body.bone_weights[used].copy()
        edges = {}
        for f in self.faces:
            for a, b in zip(f, f[1:] + f[:1]):
                e = (min(a, b), max(a, b))
                edges[e] = edges.get(e, 0) + 1
        self.edge = np.zeros(len(self.p), bool)
        for (a, b), c in edges.items():
            if c == 1:
                self.edge[[a, b]] = True

    def flatten_edge(self, select, z):
        """Put the cut edge on a level line so hems read as hems."""
        sel = self.edge & select(self.p)
        self.p[sel, 2] = z
        return sel


def relax(p, faces, fixed, rounds=4, k=.5):
    """Laplacian smoothing: irons out the creases the posed helper carries."""
    p = p.copy()
    nb = [set() for _ in range(len(p))]
    for f in faces:
        for a, b in zip(f, f[1:] + f[:1]):
            nb[a].add(b)
            nb[b].add(a)
    rows = np.array([i for i, s in enumerate(nb) for _ in s])
    cols = np.array([j for s in nb for j in s])
    count = np.maximum(np.array([len(s) for s in nb]), 1)
    move = ~fixed & (count > 0)
    for _ in range(rounds):
        mean = np.zeros_like(p)
        np.add.at(mean, rows, p[cols])
        mean /= count[:, None]
        p[move] += k * (mean[move] - p[move])
    return p


def side_x(p):
    return np.abs(p[:, 0])


def arm_share(w):
    return w[:, [B["ArmL"], B["ArmR"], B["ElbowL"], B["ElbowR"], B["HandL"], B["HandR"]]].sum(1)


def leg_share(w):
    return w[:, [B[n + k] for n in ("Thigh", "Shin", "Boot") for k in "LR"]].sum(1)


def folds(p, seed, vertical=1.0):
    """Shade multiplier for cloth: soft vertical folds and a little weave."""
    f = .5 * np.sin(p[:, 0] * 60 + 3 * noise(p, 9, seed)) + .5 * noise(p * [1, 1, .25 / vertical], 40, seed + 1)
    return 1 - .09 * f + .03 * noise(p, 220, seed + 2)


# ---------------------------------------------------------------- shirts

CUTS = {
    # Hem height, flare at hem, ease on body, sleeve ease, neck opening depth. Every
    # measure is written for the human skeleton; Body.z and its pattern scales carry
    # it to the others.
    ("human", "Tunic"): {"hem": .74, "flare": .05, "ease": .007, "sleeve": .009, "neck": .1, "belt": True},
    ("elf", "Tunic"): {"hem": .8, "flare": .07, "ease": .005, "sleeve": .007, "neck": .085, "belt": True},
    # The Healer's linen: longer, fuller sleeves gathered at laced cuffs, a band collar.
    ("human", "Linen"): {"hem": .64, "flare": .07, "ease": .01, "sleeve": .02, "neck": .07, "belt": True},
    ("elf", "Linen"): {"hem": .64, "flare": .1, "ease": .006, "sleeve": .024, "neck": .06, "belt": True},
    # Halfling cuts are roomier for the size: a full tunic over the belly, and hers
    # flares over the hips.
    ("halfling_m", "Tunic"): {"hem": .68, "flare": .012, "ease": .009, "sleeve": .011, "neck": .09, "belt": True},
    ("halfling_f", "Tunic"): {"hem": .7, "flare": .03, "ease": .007, "sleeve": .009, "neck": .08, "belt": True},
    ("halfling_m", "Linen"): {"hem": .6, "flare": .03, "ease": .011, "sleeve": .021, "neck": .065, "belt": True},
    ("halfling_f", "Linen"): {"hem": .58, "flare": .055, "ease": .008, "sleeve": .024, "neck": .06, "belt": True},
}


for garment in ("Tunic", "Linen"):
    CUTS["dwarf_m", garment] = dict(CUTS["human", garment], sleeve=.012, flare=.022)
    CUTS["dwarf_f", garment] = dict(CUTS["elf", garment], sleeve=.012, flare=.036)


def neck_ring(body, marks):
    """Centre and half-sizes of the neck where a collar sits."""
    z = marks["eye_z"] - .135
    p = body.points[group_ids(body, "helper-tights")]
    band = p[np.abs(p[:, 2] - z) < .012]
    mid = band[np.abs(band[:, 0]) < .03]
    cy = (mid[:, 1].min() + mid[:, 1].max()) / 2
    return np.array([0, cy, z]), np.abs(band[:, 0]).max(), (mid[:, 1].max() - mid[:, 1].min()) / 2


def shirt(body, name, marks):
    cut = CUTS[(body.name, name)]
    j = body.joints
    K, T, W = body.cloth, body.tall, body.wide
    waist = j["Hips"][2] + .05 * K
    centre, nx, ny = neck_ring(body, marks)
    piece = Piece(name)
    # Body and both sleeves from the tights, from the waist up. The helper has no hands,
    # so each sleeve ends at the wrist.
    # A horizontal waist cut would also amputate a dwarf's sleeves, which hang below the belt.
    dwarf = body.name.startswith("dwarf")
    if dwarf:
        ids = group_ids(body, "helper-tights")
        sleeve_mask = arm_share(body.bone_weights[ids]) > .5
        top = Cloth(body, "helper-tights", lambda q: (q[:, 2] > waist - .04) | sleeve_mask)
    else:
        top = Cloth(body, "helper-tights", lambda q: q[:, 2] > waist - .03 * K)
    if body.refined:
        # The cut edge at the waist lies level inside the belt, where a close
        # belt still covers it.
        top.flatten_edge(lambda q: (q[:, 2] < waist + .01 * K) & (arm_share(top.w) < .2), waist - .012 * K)
    p, n, w = top.p, top.n, top.w
    arms = arm_share(w)
    # The neckline: a height around the neck, scooped lower in front and a little at
    # the sides. Faces above it go; the edge left behind is snapped onto it.
    theta = np.arctan2(p[:, 0], p[:, 1] - centre[1])
    cut_z = centre[2] + .005 - cut["neck"] * body.neck * smooth(np.cos(theta), .25, 1) \
        - .022 * body.neck * np.sin(theta) ** 2
    near = np.hypot(p[:, 0] / (nx + .05 * W), (p[:, 1] - centre[1]) / (ny + .06 * W)) < 1
    above = near & (p[:, 2] > cut_z) & (arms < .5)
    faces = [f for f in top.faces if above[f].sum() * 2 < len(f)]
    used = np.zeros(len(p), bool)
    used[[i for f in faces for i in f]] = True
    neckline = used & near & (np.abs(p[:, 2] - cut_z) < (.03 if not body.refined else .028)) & (arms < .5)
    edge = np.zeros(len(p), bool)
    count = {}
    for f in faces:
        for a, b in zip(f, f[1:] + f[:1]):
            e = (min(a, b), max(a, b))
            count[e] = count.get(e, 0) + 1
    for (a, b), c in count.items():
        if c == 1:
            edge[[a, b]] = True
    neckline &= edge
    q = p.copy()
    q[neckline, 2] = cut_z[neckline]
    if body.refined:
        # Draw the cut edge into one smooth curve, then put it back on its height.
        ring_nb = {}
        for (a, b), c in count.items():
            if c == 1 and neckline[a] and neckline[b]:
                ring_nb.setdefault(a, []).append(b)
                ring_nb.setdefault(b, []).append(a)
        for _ in range(4):
            moved = q.copy()
            for i, nb in ring_nb.items():
                if len(nb) == 2:
                    moved[i] = .5 * q[i] + .25 * (q[nb[0]] + q[nb[1]])
            q = moved
        th = np.arctan2(q[:, 0], q[:, 1] - centre[1])
        level = centre[2] + .005 - cut["neck"] * body.neck * smooth(np.cos(th), .25, 1) \
            - .022 * body.neck * np.sin(th) ** 2
        q[neckline, 2] = level[neckline]
    q = relax(q, faces, top.edge | neckline, 6)
    ring = np.where(near, (p[:, 2] - cut_z) / (.012 * K) + 2, 9)   # for the binding below
    # Ease: looser over the chest and the upper sleeve, close at the wrist.
    wrist = np.minimum(np.linalg.norm(p - j["HandL"], axis=1), np.linalg.norm(p - j["HandR"], axis=1))
    sleeve = cut["sleeve"] * smooth(wrist, .02 * body.hand, .16 * body.hand)
    ease = (cut["ease"] * (1 - arms) + sleeve * arms + .003) * K
    q = q + n * ease[:, None]
    # Laced cuffs and a bound neckline in the trim colour, and a yoke seam across the back.
    cuff = (wrist < .06 * body.hand) & (arms > .5)
    q[cuff] += n[cuff] * .002
    if body.refined:
        # A level sleeve end at the wrist, square to the forearm.
        for k in "LR":
            axis = unit(j["Hand" + k] - j["Elbow" + k])
            end = top.edge & (arms > .5) & (np.linalg.norm(p - j["Hand" + k], axis=1) < .09 * body.hand)
            along = (q[end] - j["Hand" + k]) @ axis
            q[end] += np.outer(.004 * body.hand - along, axis)
    binding = near & (ring > 0) & ~cuff
    yoke = (np.abs(p[:, 2] - (j["ArmR"][2] + .03 * T)) < .006) & (p[:, 1] < centre[1]) & (arms < .5)
    if body.refined:
        yoke[:] = False     # a squashed row is no longer level enough to read as a seam
    slot = np.full(len(p), 4)
    slot[cuff | binding | yoke] = 5
    shade = folds(p, 3) * (1 - .18 * smooth(-n[:, 2], .3, 1) * (1 - arms))
    shade[cuff] *= .92
    piece.add(q, faces, np.repeat(shade[:, None], 3, 1), w, slot)
    # Lacing at the front of the neck: a few dark crossings.
    front = q[neckline & (p[:, 1] > centre[1]) & (np.abs(p[:, 0]) < .03)]
    if len(front):
        lacing(piece, front[np.argmin(front[:, 2])], q[np.array([i for f in faces for i in f])], body.neck)
    if cut.get("collar"):
        collar(piece, centre, nx, ny)
    # The skirt of the shirt, from the waist to the hem, flaring.
    hem = body.z(cut["hem"])
    low = Cloth(body, "helper-skirt", lambda q: (q[:, 2] > hem - .03 * K) & (q[:, 2] < waist + .03 * K))
    # The helper's rows are not level, so the cut can step between two of them:
    # every vertex of the lower edge goes onto the hem, however far it has to come.
    reach = (hem + waist) / 2 if body.refined else hem + .02 * K
    low.flatten_edge(lambda q: q[:, 2] < reach, hem)
    low.flatten_edge(lambda q: q[:, 2] > waist - .02 * K, waist + .006 * K)
    p, n, w = low.p, low.n, low.w
    t = smooth(waist - p[:, 2], 0, waist - hem)
    out = unit_rows(np.column_stack([p[:, 0], p[:, 1] - .01, np.zeros(len(p))]))
    q = p + out * ((cut["ease"] + .012 + cut["flare"] * t ** 1.4) * K)[:, None]
    if dwarf:
        q -= out * (.017 * (1 - smooth(waist - p[:, 2], .025, .095)))[:, None]
    if body.refined:
        # Cloth hangs from the fullest part of the hips and seat: below it the
        # skirt falls straight and never draws in under them.
        ang = np.arctan2(q[:, 0], q[:, 1] - .01)
        rad = np.hypot(q[:, 0], q[:, 1] - .01)
        full = rad.copy()
        for k in range(len(q)):
            above = (np.abs(np.angle(np.exp(1j * (ang - ang[k])))) < .16) & (q[:, 2] >= q[k, 2])
            full[k] = rad[above].max()
        q[:, 0], q[:, 1] = q[:, 0] * full / rad, .01 + (q[:, 1] - .01) * full / rad
    # A weighted hem: a band of trim and a slight inward roll.
    band = p[:, 2] < hem + .025 * K
    slot = np.where(band, 5, 4)
    shade = folds(p, 5, 2.5) * (.94 + .06 * (1 - t))
    # Riding slits at the front and back, so each half of the skirt follows its own leg.
    split = waist - .065 if dwarf else hem + (waist - hem) * .55
    faces, q, shade, slot, t = slit(low.faces, q, shade, slot, t, p, split)
    w = skirt_weights(q, t) if not body.refined else hang(body, q)[0]
    if dwarf:
        # A high knee carries each front panel from the hip, independent of hem
        # length. Ease in just below the belt so the upper edge remains seated.
        leg = smooth(waist - q[:, 2], .018, .125)
        w[:, B["Hips"]] = 1 - leg
        w[:, B["ThighR"]] = leg * (q[:, 0] > 0)
        w[:, B["ThighL"]] = leg * (q[:, 0] <= 0)
    piece.add(q, faces, np.repeat(shade[:, None], 3, 1), w, slot)
    return piece


def hang(body, q):
    """Bone weights of anything worn under or as a skirt on a refined body.

    Every skirt hands over from the hips to the legs at the same rate, set by
    the shortest one, and the breeches under them do the same. Layers that
    move alike cannot pass through each other.
    """
    waist = body.joints["Hips"][2] + .05 * body.cloth
    hem = body.z(max(cut["hem"] for (who, _), cut in CUTS.items() if who == body.name))
    return skirt_weights(q, smooth(waist - q[:, 2], 0, waist - hem), .2 * body.wide), hem


def slit(faces, q, shade, slot, t, p, top):
    """Split the skirt along x = 0 below `top`: the right half gets its own copies."""
    on_seam = (np.abs(p[:, 0]) < 1e-4) & (p[:, 2] < top)
    copy = {i: len(q) + k for k, i in enumerate(np.flatnonzero(on_seam))}
    out = []
    for f in faces:
        if np.mean(p[f, 0]) > 0:
            f = [copy.get(i, i) for i in f]
        out.append(f)
    idx = np.flatnonzero(on_seam)
    q = np.concatenate([q, q[idx]])
    # Open the slit a little so its edges read.
    side = np.zeros(len(q))
    side[idx] = -1
    side[len(p):] = 1
    t = np.concatenate([t, t[idx]])
    q[:, 0] += side * .004 * t
    return out, q, np.concatenate([shade, shade[idx]]), np.concatenate([slot, slot[idx]]), t


def skirt_weights(q, t, width=None):
    """From the hips at the waist to mostly the leg on its own side at the hem."""
    out = np.zeros((len(q), len(BONES)))
    side = np.abs(q[:, 0]) / np.maximum(np.abs(q[:, 0]).max(), 1e-9)
    if width:
        side = np.clip(np.abs(q[:, 0]) / width, 0, 1)
    leg = t ** .8 * (.92 - .3 * side)
    out[:, B["Hips"]] = 1 - leg
    right = q[:, 0] > 0
    out[right, B["ThighR"]] = leg[right]
    out[~right, B["ThighL"]] = leg[~right]
    return out


def ring_tube(centre, rx, ry, height, n=24, z_axis=(0, 0, 1)):
    """An elliptical band: two rings and their quads."""
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    rings = []
    for h in (-height / 2, height / 2):
        rings.append(centre + np.column_stack([rx * np.sin(a), ry * np.cos(a), np.full(n, h)]))
    faces = [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
    return np.concatenate(rings), faces


def collar(piece, centre, nx, ny):
    """A standing band collar, open at the throat."""
    pts, faces = ring_tube(centre + [0, 0, -.03], nx + .016, ny + .02, .024, 28)
    a = np.arctan2(pts[:, 0], pts[:, 1] - centre[1])
    faces = [f for f in faces if np.abs(a[f]).max() > .4]
    w = np.zeros((len(pts), len(BONES)))
    w[:, B["Chest"]] = .7
    w[:, B["Head"]] = .3
    piece.add(pts, faces, np.full(3, .95), w, 5)


def lacing(piece, bottom, surface, k=1.0):
    """A short laced opening down the front of the shirt from the neckline: a dark
    slit and three leather crossings lying on the cloth."""
    w = np.zeros(len(BONES))
    w[B["Chest"]] = 1
    front = surface[surface[:, 1] > bottom[1] - .06 * k]

    def on_cloth(x, z, lift=.0025):
        d = np.hypot(front[:, 0] - x, front[:, 2] - z)
        near = front[d < max(.012, d.min() + .004)]
        return np.array([x, near[:, 1].max() + lift, z])

    top, depth = bottom[2] + .004, .058 * k
    # The slit: a narrow dark strip, wider at the neck.
    rows = np.linspace(0, 1, 6)
    pts, faces = [], []
    for i, f in enumerate(rows):
        z = top - depth * f
        half = .0045 * (1 - .7 * f)
        pts += [on_cloth(-half, z, .0015), on_cloth(half, z, .0015)]
        if i:
            faces.append([2 * i - 2, 2 * i - 1, 2 * i + 1, 2 * i])
    piece.add(np.array(pts), faces, np.full(3, .8), w, "dark")
    # Laces crossing it, each a thin flat cord.
    for i in range(3):
        z = top - (.012 + i * .016) * k if k != 1 else top - .012 - i * .016
        for s in (-1, 1):
            a = on_cloth(-.011 * s, z)
            b = on_cloth(.011 * s, z - .013 * k)
            d = np.array([0, 0, .0017])
            piece.add([a - d, b - d, b + d, a + d], [[0, 1, 2, 3]], np.full(3, .9), w, "leather")


def outline(body, groups, z, n=32, band=.012):
    """The body's outline at height z, as n radii around a centre: max over the groups."""
    ids = group_ids(body, *groups)
    ids = ids[arm_share(body.bone_weights[ids]) < .2]
    p = body.points[ids]
    p = p[np.abs(p[:, 2] - z) < band]
    c = np.array([0, (p[:, 1].min() + p[:, 1].max()) / 2, z])
    ang = np.arctan2(p[:, 0], p[:, 1] - c[1])
    r = np.hypot(p[:, 0], p[:, 1] - c[1])
    a = np.linspace(-np.pi, np.pi, n, endpoint=False)
    out = np.array([r[np.abs(np.angle(np.exp(1j * (ang - t)))) < 2.2 * np.pi / n].max(initial=0) for t in a])
    for _ in range(2):
        out = np.maximum(out, .5 * (np.roll(out, 1) + np.roll(out, -1)))
    return c, a, out


def belt(body, marks, shirts=()):
    """A leather belt at the waist with a brass buckle. Covers the shirt's seam."""
    piece = Piece("Belt")
    K = body.cloth
    z = body.joints["Hips"][2] + .045 * K
    dwarf = body.name.startswith("dwarf")
    if dwarf:
        # Exclude the hanging sleeves from the belt outline.
        c, a, r = outline(body, ("helper-skirt",), z, 32, .035)
        r = r + .014
    else:
        c, a, r = outline(body, ("helper-skirt", "helper-tights"), z, 32, .02 * K)
        r = r + .016 * K
    rings = [r, r]
    if body.refined and shirts:
        # Worn on the shirt, not on the body under it. Each edge of the belt
        # follows the fullest shirt around it, so the band leans with the cloth
        # over the hollow of the back and the seat below it.
        rings = []
        for lo, hi in ((-.05, .012), (-.005, .03)):
            own = np.zeros(len(a))
            for shirt in shirts:
                p, _, _, _, w, _ = shirt.arrays()
                p = p[(arm_share(w) < .2) & (p[:, 2] > z + lo * K) & (p[:, 2] < z + hi * K)]
                ang = np.arctan2(p[:, 0], p[:, 1] - c[1])
                rad = np.hypot(p[:, 0], p[:, 1] - c[1])
                turn = np.abs(np.angle(np.exp(1j * (ang[None] - a[:, None]))))
                near = np.where(turn < np.pi / len(a), rad[None], 0).max(1)
                wide = np.where(turn < 2.2 * np.pi / len(a), rad[None], 0).max(1)
                own = np.maximum(own, np.where(near > 0, near, wide))
            rings.append(np.maximum(own, .5 * own + .25 * (np.roll(own, 1) + np.roll(own, -1))) + .0045)
        r = np.maximum(*rings)
    n = len(a)
    half = .032 if dwarf else .018
    pts = np.concatenate([np.column_stack([q * np.sin(a), c[1] + q * np.cos(a), np.full(n, z + h * K)])
                          for q, h in zip(rings, (-half, half))])
    faces = [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
    w = np.zeros((len(pts), len(BONES)))
    w[:, B["Hips"]] = 1
    piece.add(pts, faces, np.full(3, .9), w, "leather")
    # Buckle: a small raised plate at the front, a little off centre.
    front = np.array([.03 * K, c[1] + r[n // 2] + .002, z])
    box = np.array([[x, y, h] for h in (-.017, .017) for x, y in
                    ((-.016, 0), (.016, 0), (.016, .006), (-.016, .006))]) * K + front
    faces = [[0, 1, 2, 3], [4, 7, 6, 5], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]
    if dwarf:
        # Faceted brass lozenge and paired studs on a broad leather band.
        ring = np.column_stack([r * np.sin(a), c[1] + r * np.cos(a)])
        for i in (10, 13, 16, 19, 22):
            normal = np.array([np.sin(a[i]), np.cos(a[i]), 0])
            tangent = np.array([normal[1], -normal[0], 0])
            centre = np.r_[ring[i], z] + normal * .004
            width = .032 if i == 16 else .01
            corners = [centre + width*d for d in (tangent, np.array([0,0,-1.2]), -tangent, np.array([0,0,1.2]))]
            piece.add(corners + [centre + .012*normal], [[k, (k+1)%4, 4] for k in range(4)],
                      np.full(3, 1.12), w[0], "metal")
    else:
        piece.add(box, faces, np.full(3, 1.0), w[0], "metal")
    return piece


# ---------------------------------------------------------------- legs

def breeches(body):
    """Trousers from the tights, waist to mid-shin, tucked into the boots."""
    j = body.joints
    Z, K, T, W = body.z, body.cloth, body.tall, body.wide
    waist = j["Hips"][2] + .06 * K
    piece = Piece("Breeches")
    cloth = Cloth(body, "helper-tights", lambda q: (q[:, 2] < waist) & (q[:, 2] > Z(.3)))
    cloth.faces = [f for f in cloth.faces if arm_share(cloth.w[f]).max() < .3]
    p, n, w = cloth.p, cloth.n, cloth.w
    legs = leg_share(w)
    thigh = smooth(p[:, 2], Z(.45), Z(.75))
    # Close at the waistband, under the shirt; fuller over the thigh; gathered into the boot.
    ease = (.008 + .012 * thigh + .004 * (1 - legs)) * smooth(waist - .02 * K - p[:, 2], 0, .12 * T) + .002
    # Under every shirt's skirt (the shortest hem is .64 m) the breeches are never
    # seen except through the slits. Draw them in there, so a thigh raised in the
    # run or the swing stays behind the skirt instead of pushing through it.
    ease -= .022 * smooth(p[:, 2], Z(.68), Z(.78))
    if body.name.startswith("dwarf"):
        ease -= .025 * smooth(p[:, 2], .77, .9)
    # Likewise inside the boot shaft (its top is at .41 m): tucked in, never seen.
    ease -= .014 * smooth(Z(.43) - p[:, 2], 0, .03 * T)
    q = relax(p + n * (ease * K)[:, None], cloth.faces, cloth.edge, 3)
    shade = folds(p, 7, 2) * (1 - .1 * smooth(.1 * W - np.abs(p[:, 0]), 0, .1 * W)
                              * smooth(Z(.95) - p[:, 2], 0, .1 * T))
    # Knee creases.
    knee = np.exp(-((p[:, 2] - j["ShinR"][2]) / (.03 * T)) ** 2) * (p[:, 1] < j["ShinR"][1])
    shade *= 1 - .12 * knee
    if body.refined:
        # Under the skirt the breeches move as the skirt does, so a raised
        # thigh carries the cloth with it and cannot come through. Below the
        # shortest hem, where they show, they follow the leg alone.
        like, hem = hang(body, q)
        hidden = smooth(q[:, 2], hem, hem + .04 * T)[:, None]
        w = w * (1 - hidden) + like * hidden
    piece.add(q, cloth.faces, np.repeat(shade[:, None], 3, 1), w, "pants")
    return piece


def boots(body):
    """Calf boots with a turned cuff and a stitched welt at the sole."""
    Z, K, T = body.z, body.cloth, body.tall
    top = Z(.41)
    piece = Piece("Boots")
    cloth = Cloth(body, "helper-tights", lambda q: q[:, 2] < top)
    # Every vertex of the top edge goes onto one level line, then the shaft below
    # is relaxed so no triangle is left stretched up to meet it.
    level = cloth.flatten_edge(lambda q: q[:, 2] > Z(.25), top)
    even = relax(cloth.p, cloth.faces, cloth.edge | (cloth.p[:, 2] < top - .09 * T), 6)
    cloth.p[:, 2] = even[:, 2]          # heights only, so the shaft keeps its girth
    p, n, w = cloth.p, cloth.n, cloth.w
    foot = p[:, 2] < Z(.1)
    # The turned cuff: the top 5 cm folds down over the shaft and stands a little
    # proud of it, following the leg all the way round.
    cuff = smooth(p[:, 2], top - .058 * T, top - .048 * T)
    ease = (.006 + .004 * smooth(p[:, 2], Z(.15), Z(.35)) + .002 * foot + .009 * cuff) * K
    q = p + n * ease[:, None]
    # A flat sole: everything near the ground sits on it.
    sole = q[:, 2] < .022
    q[sole, 2] = np.minimum(q[sole, 2], 0.0)
    slot = np.full(len(p), 7)
    shade = 1 - .08 * noise(p, 60, 9) - .25 * (q[:, 2] < .018)
    # A darker welt where the upper meets the sole.
    shade *= 1 - .2 * np.exp(-((q[:, 2] - .022) / .005) ** 2)
    # The cuff's lower edge throws a thin shadow on the shaft; its rim is worn paler.
    shade *= 1 - .3 * np.exp(-((p[:, 2] - (top - .06 * T)) / (.006 * T)) ** 2)
    shade *= .9 + .1 * cuff
    shade *= 1 + .12 * smooth(p[:, 2], top - .012 * T, top)
    piece.add(q, cloth.faces, np.repeat(shade[:, None], 3, 1), w, slot)
    return piece


# ---------------------------------------------------------------- mantles

MANTLES = {
    # Road wool: a shoulder mantle whose long copper drape falls behind.
    "Ember": {"front": 1.2, "side": 1.08, "back": .5, "open": .32, "flare": .06, "folds": 7, "tails": 0,
              "collar": .028, "trim": .02},
    # Deep green wool with a saffron selvage, falling to the elbow all round.
    "Fern": {"front": 1.16, "side": 1.04, "back": .95, "open": .28, "flare": .05, "folds": 9, "tails": 0,
             "collar": .03, "trim": .03},
    # Split indigo silk: two swallow tails behind, a starry border.
    "Dusk": {"front": 1.2, "side": 1.12, "back": .55, "open": .3, "flare": .03, "folds": 6, "tails": 2,
             "collar": .022, "trim": .025},
    # A grain porter's short cape, boxy, edged in gold.
    "Tide": {"front": 1.12, "side": 1.08, "back": 1.0, "open": .22, "flare": .02, "folds": 12, "tails": 0,
             "collar": .034, "trim": .035},
}


class Hull:
    """The body's outline seen from above, by height: what a cloak must clear."""

    def __init__(self, body):
        ids = np.concatenate([group_ids(body, "body"), group_ids(body, "helper-tights")])
        p = body.points[ids]
        keep = (p[:, 2] > body.z(.3)) & (p[:, 2] < body.z(1.6))
        self.p = p[keep]
        self.arm = arm_share(body.bone_weights[ids[keep]]) > .3
        self.cy = float(np.median(self.p[np.abs(self.p[:, 2] - body.z(1.3)) < .05 * body.tall, 1]))
        self.tall, self.wide = body.tall, body.wide

    def radius(self, a, h, band=None, torso=None):
        """Largest distance from the axis in direction a (0 = behind) at height h and above.
        Where `torso` is set, the arms are left out: a drape there hangs between them."""
        band = .03 * self.tall if band is None else band
        rel = self.p - [0, self.cy, 0]
        ang = np.arctan2(rel[:, 0], -rel[:, 1])
        r = np.hypot(rel[:, 0], rel[:, 1])
        out = np.zeros(len(a))
        torso = np.zeros(len(a), bool) if torso is None else torso
        for i, (ai, hi) in enumerate(zip(a, h)):
            sel = (np.abs(np.angle(np.exp(1j * (ang - ai)))) < .18) & (rel[:, 2] > hi - band) \
                & (rel[:, 2] < hi + .25 * self.tall)
            if torso[i]:
                sel &= ~self.arm
            out[i] = r[sel].max() if sel.any() else .12 * self.wide
        return out


def band_steps(n, lo, hi, edge, gap, ends=(True, True)):
    """n even steps from lo to hi, with a trim band of width `edge` at the chosen ends.
    A tiny `gap` before each band keeps the colour change sharp."""
    inner_lo = lo + (edge + gap if ends[0] else 0)
    inner_hi = hi - (edge + gap if ends[1] else 0)
    steps = list(np.linspace(inner_lo, inner_hi, n))
    if ends[0]:
        steps = [lo, lo + edge] + steps
    if ends[1]:
        steps = steps + [hi - edge, hi]
    return np.array(steps)


def mantle(body, name, marks, hull):
    spec = MANTLES[name]
    j = body.joints
    Z, K, T, W = body.z, body.cloth, body.tall, body.wide
    neck = marks["eye_z"] - .155
    shoulder = j["ArmR"][2] + .07 * T
    rows = 15
    half = np.pi - spec["open"]
    edge = spec["trim"] / .2      # the front edges' trim, in radians at shoulder radius
    a = band_steps(46, -half, half, edge, .03)
    cols = len(a)
    back = (1 + np.cos(a)) / 2           # 1 behind, 0 in front
    # Length: front, sides, then the drape behind, which is narrower than the shoulders.
    fs = Z(spec["front"]) + (Z(spec["side"]) - Z(spec["front"])) * smooth(back, 0, .5)
    drape = smooth(back, .74, .94)
    hem = fs + (Z(spec["back"]) - fs) * drape
    if spec["tails"]:
        # Two swallow tails either side of the spine, notched between.
        tail = np.exp(-((np.abs(a) - .4) / .2) ** 2)
        hem = hem + (1 - tail) * drape * .38 * T - .02 * T
    # Rows run from the collar to the hem, closer together over the shoulder,
    # with a trim band at the hem.
    span = neck - .01 - hem
    t = np.clip(spec["trim"] * K / span, .01, .2)
    base = (np.linspace(0, 1, rows) ** 1.6)[None, :] * (1 - t - .012 * K / span)[:, None]
    u = np.concatenate([base, (1 - t)[:, None], np.ones((cols, 1))], 1)
    nrow = u.shape[1]
    pts = np.zeros((cols, nrow, 3))
    collar_r = .082 * body.collar
    # How far the cloth stands off the shoulders. A refined body's sits higher,
    # so a sleeve swung back in the walk stays under it.
    seat = .024 if body.refined else .014
    for k in range(nrow):
        f = u[:, k]
        h = neck - .01 - span * f
        r_body = hull.radius(a, h, torso=(drape > .2) & (h < shoulder - .12 * T))
        # Over the shoulder the cloth sits on the body; below it falls clear, flaring
        # more behind than in front.
        lift = (seat + .02 * smooth(shoulder - h, 0, .2 * T)
                + spec["flare"] * smooth(shoulder - h, .1 * T, .6 * T) * (.35 + .65 * back)) * K
        if body.refined:
            # More room behind each shoulder, where the upper arm swings back.
            lift = lift + .03 * K * np.exp(-((np.abs(a) - .95) / .55) ** 2) \
                * smooth(shoulder + .03 * T - h, 0, .1 * T) * (1 - smooth(shoulder - h, .3 * T, .5 * T))
        if body.name.startswith("dwarf"):
            # Leave the back of the broad belt clear, even in the troughs of folds.
            lift = lift + .042 * back * smooth(shoulder - h, .14, .35)
        r = np.maximum(r_body + lift, collar_r) if k > 0 else np.full(cols, collar_r + .01)
        # Folds deepen toward the hem.
        r *= 1 + (.02 + .04 * f) * f * np.sin(spec["folds"] * a + 1.7 * np.sin(3 * a)) * (.3 + .7 * back)
        pts[:, k] = np.column_stack([r * np.sin(a), hull.cy - r * np.cos(a), h])
    # Smooth each column so the drape is a curve, not steps; keep the hem band.
    for _ in range(2):
        pts[:, 1:-3] = .5 * pts[:, 1:-3] + .25 * (pts[:, :-4] + pts[:, 2:-2])
    flat = pts.reshape(-1, 3)
    piece = Piece(name)
    faces = [[i * nrow + k, (i + 1) * nrow + k, (i + 1) * nrow + k + 1, i * nrow + k + 1]
             for i in range(cols - 1) for k in range(nrow - 1)]
    # Colour: wool body, a trim band along the hem and the front edges.
    trim = np.zeros((cols, nrow), bool)
    trim[:, -2:] = True
    trim[:2] = trim[-2:] = True
    slot = np.where(trim, 9, 8).ravel()
    fold = np.sin(spec["folds"] * a + 1.7 * np.sin(3 * a))[:, None] * u
    shade = (1 + .16 * fold) * (.9 + .1 * u)
    if name == "Dusk":
        # A starry border: pale flecks along the hem band.
        star = (np.arange(cols)[:, None] % 4 == 0) & (np.arange(nrow)[None, :] == nrow - 1)
        shade = np.where(star, 1.35, shade)
    piece.add(flat, faces, np.repeat(shade.ravel()[:, None], 3, 1), mantle_weights(flat, j, hull, body), slot)
    # Rolled collar and a brooch at the right shoulder, holding the fronts.
    ring, rfaces = ring_tube(np.array([0, hull.cy + .005, neck - .005]), .092 * body.collar,
                             .085 * body.collar, spec["collar"] * K, 32)
    a2 = np.arctan2(ring[:, 0], -(ring[:, 1] - hull.cy))
    rfaces = [f for f in rfaces if np.abs(a2[f]).max() < np.pi - spec["open"] * .7]
    wt = np.zeros((len(ring), len(BONES)))
    wt[:, B["Chest"]] = 1
    piece.add(ring, rfaces, np.full(3, .85), wt, "mantle_trim" if name != "Ember" else "mantle")
    brooch(piece, np.array([.075 * body.collar, hull.cy + .085 * body.collar, neck - .045 * body.neck]), K ** .5)
    return piece


def mantle_weights(p, j, hull, body):
    """Chest at the collar, the Cape bone for the drape behind, the arms at the sides."""
    Z, T, W = body.z, body.tall, body.wide
    w = np.zeros((len(p), len(BONES)))
    behind = smooth(hull.cy - p[:, 1], -.02 * W, .06 * W)
    cape = smooth(Z(1.37) - p[:, 2], 0, .3 * T) * behind
    arm = smooth(np.abs(p[:, 0]) - .12 * W, 0, .1 * W) * smooth(Z(1.45) - p[:, 2], 0, .1 * T) \
        * (1 - smooth(hull.cy - .08 * W - p[:, 1], 0, .05 * W))
    arm = np.minimum(arm, .75)
    if body.refined:
        # The cloth over the back of the upper arm goes with the arm too, so
        # an arm swung back in the run lifts the cape instead of passing through it.
        # Only cloth outboard of the shoulder may do so: nearer the spine it would
        # dive into the back when the same arm swings forward.
        beside = 1 - smooth(hull.cy - .08 * W - p[:, 1], 0, .05 * W)
        behind = smooth(np.abs(p[:, 0]) - .15 * W, 0, .04 * W)
        arm = smooth(np.abs(p[:, 0]) - .12 * W, 0, .1 * W) * smooth(Z(1.45) - p[:, 2], 0, .1 * T) \
            * np.maximum(beside, behind) * (1 - .2 * smooth(Z(1.2) - p[:, 2], 0, .25 * T))
        arm = np.minimum(arm, .9)
    rest = 1 - arm
    w[:, B["Chest"]] = rest * (1 - cape)
    w[:, B["Cape"]] = rest * cape
    right = p[:, 0] > 0
    w[right, B["ArmR"]] = arm[right]
    w[~right, B["ArmL"]] = arm[~right]
    return w


def brooch(piece, at, k=1.0):
    """A round brass brooch with a pin."""
    n = 14
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    face = np.column_stack([.016 * np.cos(a), np.zeros(n), .016 * np.sin(a)]) * k
    pts = np.concatenate([at + face, at + face * .7 + [0, .006, 0], [at + [0, .008, 0]]])
    faces = [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
    faces += [[n + i, n + (i + 1) % n, 2 * n] for i in range(n)]
    w = np.zeros(len(BONES))
    w[B["Chest"]] = 1
    piece.add(pts, faces, np.full(3, 1.0), w, "metal")


# ---------------------------------------------------------------- head

def hood(body, marks, hull):
    """A deep wool hood worn up, with a short shoulder cape. It closes over the
    forehead: the brim sits on the brow line and stands a little forward, so the
    eyes are in its shade (character.gd darkens the face under it). The opening
    falls past the cheeks and narrows under the chin. Elves' ears pass through
    it at the sides."""
    piece = Piece("Hood")
    c = marks["centre"] + [0, -.01, 0]
    ids = group_ids(body, "body")
    head = body.points[ids]
    head = head[(head[:, 2] > marks["eye_z"] - .2) & (body.ear[ids] == 0)]
    rel = head - c
    dist = np.linalg.norm(rel, axis=1)
    dirs = rel / dist[:, None]
    # Elevation (from the head's centre) of the brow line, just above the eyes.
    brow_r = dist[(np.abs(dirs[:, 0]) < .2) & (dirs[:, 1] > .6)].max()
    brow = np.arcsin(np.clip((marks["eye_z"] + .016 - c[2]) / brow_r, -1, 1))
    # Closed rows over the crown and forehead, then the face opening.
    closed = np.concatenate([np.linspace(1.5, brow + .45, 6), np.linspace(brow + .3, brow + .07, 3)])
    open_ = np.array([brow, brow - .2, brow - .4, brow - .58])
    els = np.concatenate([closed, open_])
    crown = len(els)
    # Half-width of the opening, as an angle each side of the front.
    opening = np.concatenate([np.zeros(len(closed)), [.8, .9, .86, .74], np.linspace(.7, .34, 6)])
    cols, cape = 49, 6
    K, T = body.cloth, body.tall
    shoulder = body.joints["ArmR"][2] + .04 * T
    rows = []
    for k in range(crown + cape):
        half = np.pi - opening[k]
        # Two pairs of columns at each edge, a hair apart, give the trim a crisp
        # inner line instead of a smear across a whole column.
        inner = half - .09
        a = np.concatenate([[-half], np.linspace(-inner, inner, cols - 2), [half]])
        if k < crown:
            el = els[k]
            d = np.column_stack([np.cos(el) * np.sin(a), -np.cos(el) * np.cos(a), np.full(cols, np.sin(el))])
            r = np.array([dist[dirs @ v > np.cos(.28)].max(initial=.1) for v in d]) + .028
            # A soft peak at the back of the crown, as wool hoods fold there.
            r += .012 * smooth(el, .6, 1.2) * smooth(np.cos(a), .3, 1)
            # The brim: around the brow the cloth stands forward and a little down.
            front = smooth(-np.cos(a), .55, .95)
            near = np.exp(-((el - brow - .06) / .16) ** 2)
            p = c + d * (r + .03 * front * near)[:, None]
            p[:, 2] -= .012 * front * near
            rows.append(p)
        else:
            f = [.2, .4, .6, .8, .9, 1.0][k - crown]
            z0 = c[2] + np.sin(els[-1]) * .13
            h = z0 + (shoulder - .1 * T - z0) * f
            r = hull.radius(a, np.full(cols, h)) + .02 * K + .03 * f * K
            if body.refined:
                # Over the mantle, which stands higher on a refined body's shoulders.
                r = r + (.012 + .04 * np.exp(-((np.abs(a) - .95) / .6) ** 2)) * K
            rows.append(np.column_stack([r * np.sin(a), hull.cy - r * np.cos(a), np.full(cols, h)]))
    pts = np.array(rows).transpose(1, 0, 2)          # cols x rows
    shut = len(closed)
    for _ in range(2):
        pts[:, 1:-1] = .5 * pts[:, 1:-1] + .25 * (pts[:, :-2] + pts[:, 2:])
        inner = .5 * pts[1:-1] + .25 * (pts[:-2] + pts[2:])
        # Closed rows wrap around the front: smooth across the seam too.
        seam = .5 * pts[0, :shut] + .25 * (pts[1, :shut] + pts[-2, :shut])
        pts[1:-1] = inner
        pts[0, :shut] = pts[-1, :shut] = seam
    # Repeat the column and row just inside each trimmed edge: the trim then
    # ends in a crisp line instead of a smear across a whole column.
    pts = np.concatenate([pts[:2], pts[1:-1], pts[-2:]], 0)
    pts = np.concatenate([pts[:, :-1], pts[:, -2:]], 1)
    cols = len(pts)
    nrow = pts.shape[1]
    flat = pts.reshape(-1, 3)
    # Weld the two ends of each closed row into one vertex at the forehead.
    index = np.arange(len(flat)).reshape(cols, nrow)
    index[-1, :shut] = index[0, :shut]
    faces = [[index[i, k], index[i + 1, k], index[i + 1, k + 1], index[i, k + 1]]
             for i in range(cols - 1) for k in range(nrow - 1)]
    trim = np.zeros((cols, nrow), bool)
    trim[:2, shut:] = trim[-2:, shut:] = True
    trim[:, -2:] = True
    shade = (.9 + .08 * np.sin(np.linspace(0, 1, cols)[:, None] * 40) * np.linspace(0, 1, nrow)[None, :]).ravel()
    w = np.zeros((len(flat), len(BONES)))
    low = smooth(c[2] - .14 - flat[:, 2], 0, .06 * body.neck)
    w[:, B["Head"]] = 1 - low
    w[:, B["Chest"]] = low
    if body.refined:
        # The short cape lies on the mantle and takes the same share of each arm,
        # so the two move as one layer when the arms swing.
        under = mantle_weights(flat, body.joints, hull, body)
        for arm in ("ArmL", "ArmR"):
            w[:, B[arm]] = low * under[:, B[arm]]
            w[:, B["Chest"]] -= w[:, B[arm]]
    used = np.unique(np.array(faces).ravel())
    remap = np.full(len(flat), -1)
    remap[used] = np.arange(len(used))
    faces = remap[np.array(faces)]
    piece.add(flat[used], faces, np.repeat(shade[used, None], 3, 1), w[used],
              np.where(trim.ravel()[used], 9, 8))
    return piece


def circlet(body, marks):
    """A thin brass band over the brow, outside the hair, with a lacquered stone at the
    front and two short pins swept back along the temples."""
    piece = Piece("Circlet")
    z = marks["eye_z"] + .06
    ids = group_ids(body, "body")
    keep = body.ear[ids] == 0
    p = body.points[ids[keep]]
    band = p[np.abs(p[:, 2] - z) < .01]
    cy = (band[:, 1].min() + band[:, 1].max()) / 2
    rx = np.abs(band[:, 0]).max() + .026
    ry = (band[:, 1].max() - band[:, 1].min()) / 2 + .024
    # Tilted: higher at the back, as a circlet sits on a skull.
    n = 36
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    ring = np.column_stack([rx * np.sin(a), cy + ry * np.cos(a), z + .025 * (1 - np.cos(a)) / 2])
    pts = np.concatenate([ring + [0, 0, -.006], ring + [0, 0, .006]])
    out = unit_rows(np.column_stack([pts[:, 0], pts[:, 1] - cy, np.zeros(len(pts))]))
    pts[n:] += out[n:] * .002
    faces = [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
    w = np.zeros(len(BONES))
    w[B["Head"]] = 1
    piece.add(pts, faces, np.full(3, 1.0), w, "metal")
    # The stone: a small lozenge at the brow.
    f = np.array([0, cy + ry + .004, z + .004])
    gem = np.array([f + [0, 0, .014], f + [.009, 0, 0], f + [0, 0, -.01], f + [-.009, 0, 0], f + [0, .006, 0]])
    piece.add(gem, [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]], np.full(3, 1.0), w, "accent")
    # Pins: thin lacquered blades lying back along each temple.
    for s in (-1, 1):
        k = np.argmin(np.abs(a - (np.pi / 2 - .3 if s > 0 else 1.5 * np.pi + .3)))
        base = ring[k] + [s * .003, 0, .004]
        tip = base + [s * .012, -.075, .035]
        side = np.array([0, 0, .006])
        piece.add([base - side, tip, base + side, base + [s * .004, 0, 0]], [[0, 1, 2], [0, 3, 1], [3, 2, 1]],
                  np.full(3, 1.0), w, "accent")
    return piece


def box(c, size):
    """An axis-aligned box: 8 corners and 6 quads."""
    h = np.asarray(size) / 2
    pts = np.array([[x, y, z] for z in (-1, 1) for y in (-1, 1) for x in (-1, 1)]) * h + c
    faces = [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
    return pts, faces


def sword(body):
    """A plain arming sword through the right fist, blade forward as the old traveller
    carried it, so the swing arc keeps its anchor."""
    piece = Piece("Sword")
    ids = group_ids(body, "body")
    hand = body.points[ids][body.bone_weights[ids, B["HandR"]] > .9]
    j = body.joints["HandR"]
    # A smaller hand carries a shorter sword, in proportion (see RIGS).
    H = body.hand
    fist = hand[hand[:, 2] < j[2] - .04 * H].mean(0)
    w = np.zeros(len(BONES))
    w[B["HandR"]] = 1
    grip, faces = box(fist, np.array((.024, .13, .026)) * H)
    piece.add(grip, faces, np.full(3, .8), w, "leather")
    for y, size in ((fist[1] + .075 * H, (.17, .018, .022)), (fist[1] - .078 * H, (.034, .026, .034))):
        pts, faces = box([fist[0], y, fist[2]], np.array(size) * H)
        piece.add(pts, faces, np.full(3, 1.0), w, "metal")
    # Blade: a flat diamond section tapering to the point; a fuller darkens the middle.
    base, length = fist[1] + .084 * H, .7 * body.blade
    rows = []
    for t in np.linspace(0, 1, 7):
        half = (.021 * (1 - t ** 3) + .001) * H
        y = base + length * t
        rows.append([[fist[0], y, fist[2] + half], [fist[0] + .004 * H, y, fist[2]],
                     [fist[0], y, fist[2] - half], [fist[0] - .004 * H, y, fist[2]]])
    pts = np.array(rows).reshape(-1, 3)
    faces = [[k * 4 + i, k * 4 + (i + 1) % 4, (k + 1) * 4 + (i + 1) % 4, (k + 1) * 4 + i]
             for k in range(6) for i in range(4)]
    shade = np.tile([.86, .62, .86, .62], 7)
    piece.add(pts, faces, np.repeat(shade[:, None], 3, 1), w, "fixed")
    return piece


def all_garments(body, marks):
    hull = Hull(body)
    out = [shirt(body, "Tunic", marks), shirt(body, "Linen", marks)]
    out += [belt(body, marks, out[:2]), breeches(body), boots(body)]
    out += [mantle(body, m, marks, hull) for m in MANTLES]
    out += [hood(body, marks, hull), circlet(body, marks), sword(body)]
    return out
