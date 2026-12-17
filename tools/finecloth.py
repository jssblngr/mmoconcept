"""Clothing for the fine-detail character trial (tools/fine.py). NumPy only.

The male elf's outfit from docs/art/concepts/characters/elf-male.png: a laced
slate tunic with embroidered bands, dark breeches, tall cuffed boots, a belt
with a pouch, and a wine wool cloak in three layers: a long coat that ends in
two starred tails, a shoulder cape and a cowl with its hood hanging behind.

Each piece is a grid wrapped round the posed body (tools/finegeo.py) and owns
a rectangle of the atlas, painted here at real size (tools/finepaint.py).
"""

import numpy as np

import finepaint as fp
import garments
import pieces
from bodies import BONES
from finegeo import B, Part, around, blur_wrap, box, convex_hull, frame_of, lerp, prune, rect_uv, smooth, unit_rows

AXIS_Y = .02          # the upright line the trunk's rings are measured from
BELT_Z = 1.075
HIP_Z = .93
HEM_Z = .765
# Albedo sits well under the sheet's colours: the game's sun and sky lift it.
WINE = fp.rgb("522c30")
SLATE = fp.rgb("4b4e4e")
BROWN = fp.rgb("4f3f33")
BOOT = fp.rgb("624434")
GOLD = fp.rgb("b89b68")
BRASS = fp.rgb("b8924a")


def spacing(p):
    """How far down a sheet each row lies, 0..1, and the length in metres."""
    d = np.linalg.norm(np.diff(p, axis=0), axis=2).mean(1)
    t = np.concatenate([[0], np.cumsum(d)])
    return t / t[-1], float(t[-1])


def skirt_weights(q, waist=BELT_Z - .012, hem=HEM_Z, width=.2):
    """From the hips at the waist to mostly the leg on its own side at the hem.
    Every layer that hangs over the legs shares this, so none passes through
    another."""
    t = smooth(waist - q[:, 2], 0, waist - hem)
    side = np.clip(np.abs(q[:, 0]) / width, 0, 1)
    leg = t ** .8 * (.92 - .3 * side)
    out = np.zeros((len(q), len(BONES)))
    out[:, B["Hips"]] = 1 - leg
    right = q[:, 0] > 0
    out[right, B["ThighR"]] = leg[right]
    out[~right, B["ThighL"]] = leg[~right]
    return out


class Fit:
    """How far the body reaches from its upright axis at any angle and height:
    `trunk` without the arms, `draped` with them, as a cloak hangs."""

    def __init__(self, cloud, n=72):
        self.n = n
        self.z = np.arange(.30, 1.5001, .02)
        a = around(n)[:-1]
        self.grids = {}
        for name, mask in (("trunk", cloud.arms < .35), ("draped", cloud.head < .5)):
            g = np.zeros((len(self.z), n))
            for i, z in enumerate(self.z):
                c = np.array([0, AXIS_Y, z])
                _, r, _, _ = cloud.ring(c, np.array([0, 0, -1.0]), np.array([0, 1.0, 0]), .014, a, mask, recentre=False)
                g[i] = (r + r[(-np.arange(n)) % n]) / 2      # the same on both sides
            soft = blur_wrap(blur_wrap(g, 1, 1, True), 1, 0, False)
            # A cloak clears every arm and shoulder: never inside the outline.
            self.grids[name] = np.maximum(soft, g) if name == "draped" else soft
        # The neck alone, for a collar: the trunk's outline there spans the shoulders.
        self.neck_z = np.arange(1.40, 1.5401, .02)
        mask = (np.abs(cloud.p[:, 0]) < .072) & (cloud.arms < .35)
        g = np.zeros((len(self.neck_z), n))
        for i, z in enumerate(self.neck_z):
            c = np.array([0, AXIS_Y, z])
            _, r, _, _ = cloud.ring(c, np.array([0, 0, -1.0]), np.array([0, 1.0, 0]), .014, a, mask, recentre=False)
            g[i] = (r + r[(-np.arange(n)) % n]) / 2
        self.grids["neck"] = blur_wrap(blur_wrap(g, 1, 1, True), 1, 0, False)

    def sample(self, name, a, z):
        g = self.grids[name]
        zs = self.neck_z if name == "neck" else self.z
        fa = (np.asarray(a, float) % (2 * np.pi)) / (2 * np.pi) * self.n
        fz = np.clip((np.asarray(z, float) - zs[0]) / .02, 0, len(zs) - 1.001)
        ia, iz = np.floor(fa).astype(int) % self.n, np.floor(fz).astype(int)
        ta, tz = fa - np.floor(fa), fz - iz
        ja = (ia + 1) % self.n
        return (g[iz, ia] * (1 - ta) + g[iz, ja] * ta) * (1 - tz) + (g[iz + 1, ia] * (1 - ta) + g[iz + 1, ja] * ta) * tz

    def trunk(self, a, z):
        return self.sample("trunk", a, z)

    def draped(self, a, z):
        return self.sample("draped", a, z)

    def neck(self, a, z):
        return self.sample("neck", a, z)

    def hang(self, a, z, flare=.1):
        """What hangs from the hips: the trunk above them, a gentle bell below."""
        z = np.asarray(z, float)
        hip = self.trunk(a, np.full(np.shape(a), HIP_Z)) * (1 + flare * (HIP_Z - z) / .3)
        # Never inside the breeches, which stand off the thighs.
        return np.where(z < HIP_Z, np.maximum(hip, self.trunk(a, z) + .019), self.trunk(a, z))

    @staticmethod
    def point(a, r, z):
        a, r, z = np.broadcast_arrays(a, r, z)
        return np.stack([r * np.sin(a), AXIS_Y + r * np.cos(a), z], -1)


def outfit(body, cloud, marks, rects, atlas):
    fit = Fit(cloud)
    j = body.joints
    parts = tunic(fit, cloud, rects, atlas)
    parts += sleeves(cloud, j, rects, atlas)
    parts += breeches(fit, cloud, j, rects, atlas)
    parts += boots(cloud, j, rects, atlas)
    parts += coat(fit, cloud, rects, atlas)
    parts += cape(fit, cloud, rects, atlas)
    parts += cowl(fit, cloud, rects, atlas)
    parts += belt(fit, cloud, rects, atlas)
    parts += swatches(body, rects, atlas)

    def back(z):
        """Y of the outermost cloth down the middle of the back."""
        z = np.asarray(z, float)
        return AXIS_Y - (fit.draped(np.full(z.shape, np.pi), np.clip(z, 1.0, 1.44)) + hood_depth(z) + .022)

    return parts, back


# ---------------------------------------------------------------- tunic

def slate_cloth(k, seed):
    fp.cloth(k, SLATE, seed, .0026, "weave", .0003, .13)
    # A woven figure in a slightly paler thread, barely there.
    fig = fp.swirl(k.x, k.y, .035, seed + 9, .1)
    k.tint(SLATE * 1.22, .16 * fig)


def tunic(fit, cloud, rects, atlas, n=44):
    zs = np.array([1.508, 1.492, 1.474, 1.456, 1.436, 1.415, 1.39, 1.36, 1.33, 1.3, 1.265, 1.23, 1.195, 1.16, 1.13,
                   BELT_Z + .03, BELT_Z, BELT_Z - .03, 1.01, .97, .93, .89, .85, .81, HEM_Z])
    a = around(n)
    A, Z = np.meshgrid(a, zs)
    belted = np.exp(-((Z - BELT_Z) / .028) ** 2)
    off = .008 + .011 * np.exp(-((Z - BELT_Z - .068) / .035) ** 2) - .004 * belted
    off = np.where(Z > 1.45, .0065, off)
    r = np.where(Z < HIP_Z, fit.hang(A, Z) + .008, fit.trunk(A, Z) + off)
    # The collar stands on the neck itself.
    stand = smooth(Z, 1.44, 1.478)
    r = r * (1 - stand) + (fit.neck(A, Z) + .007) * stand
    # Soft pleats in the skirt, deepening to the hem. They only fall inward,
    # so the coat over them stays clear.
    low = smooth(BELT_Z - .03 - Z, 0, .3)
    r = r - low * .0035 * (1 + np.cos(A * 9 + .4) * (.6 + .4 * np.cos(A * 4 + 1.3)))
    p = fit.point(A, r, Z)
    col = np.arange(n + 1)
    side = np.where(col <= n // 2, 1.0, -1.0)[None]
    front = np.minimum(A, 2 * np.pi - A)
    # The neck stands open in a V, laced across below.
    gap = .0045 * smooth(Z, 1.245, 1.27) + .026 * smooth(Z, 1.37, 1.49)
    p[..., 0] += side * gap * np.clip(1 - front / .8, 0, 1)
    # The skirt is split in front from below the belt, opening toward the hem.
    p[..., 0] += side * (.003 * (Z < HIP_Z) + .016 * smooth(HEM_Z + .15 - Z, 0, .15)) * (front < 1e-6)
    t, length = spacing(p)
    s = col / n
    flat = p.reshape(-1, 3)
    w_body = cloud.weights_at(flat, cloud.arms < .5)
    blend = smooth(BELT_Z - flat[:, 2], -.02, .07)[:, None]
    weights = prune(w_body * (1 - blend) + skirt_weights(flat) * blend)
    part = Part("Tunic")
    part.grid(p, rect_uv(rects["tunic"], *np.meshgrid(s, t)), weights, inside=np.array([0, AXIS_Y, 1.1]))

    width = 1.02
    k = atlas.canvas("tunic", width, length, SLATE)
    slate_cloth(k, 3)
    z_of = np.interp(k.t, t, zs)
    edge = np.minimum(k.s, 1 - k.s) * width
    below = smooth(BELT_Z - .02 - z_of, 0, .25)
    k.height += fp.folds(k, "vertical", .0045, 13, 5) * (.25 + .75 * below)
    # Gathered under the belt, and bloused above it.
    gather = np.exp(-((z_of - BELT_Z) / .05) ** 2)
    k.height += .0016 * gather * np.sin(k.x * 2 * np.pi / .018 + 3 * fp.fbm(k.x, k.y, 6, 8))
    k.height += .003 * np.exp(-((z_of - BELT_Z - .085) / .03) ** 2) * (fp.fbm(k.x, k.y * 3, 9, 4) - .5)
    k.relief(.008, 26)
    # Embroidery: the hem, the front edges from throat to hem, and the collar.
    d_hem = (1 - k.t) * length
    hem = fp.border(d_hem - .004, k.x, .024, "chain", .021) * (d_hem < .032)
    placket = fp.border(edge - .003, k.y, .017, "knot", .019) * (edge < .024)
    d_top = k.t * length
    collar = fp.border(d_top - .003, k.x, .02, "lattice", .012) * (d_top < .026)
    # A short slit at each side of the skirt, bound in the same thread.
    slits = np.zeros_like(k.x)
    for at in (.25, .75):
        d = np.abs(k.s - at) * width
        up = d_hem
        slit = (up < .13)
        slits = np.maximum(slits, fp.line(d, .0095, .0022) * slit)
        slits = np.maximum(slits, fp.stitches(d, k.y, .015, .005) * slit)
        slits = np.maximum(slits, (1 - smooth(np.abs(d) + np.abs(up - .14) * .8, .008, .012)))
        k.shade(1 - .6 * (1 - smooth(d, .0008, .003)) * slit)
        k.height -= .0015 * (1 - smooth(d, .001, .004)) * slit
    thread = np.maximum.reduce([hem, placket, collar, slits])
    thread = np.maximum(thread, fp.stitches(edge, k.y, .0235, .0055) * .8)
    k.thread(thread, GOLD * (.86 + .28 * fp.fbm(k.x, k.y, 300, 12, 2)[..., None]), .0006)
    # Eyelets for the lacing.
    for z_e in LACE_Z:
        for z_h in (z_e + LACE_STEP * .5, z_e - LACE_STEP * .5):
            y_e = np.interp(-z_h, -zs, t) * length
            ring = np.hypot(edge - (.03 * smooth(z_h, 1.375, 1.47) * 0 + .0125), k.y - y_e)
            k.thread(1 - smooth(np.abs(ring - .0028), .0008, .0016), BRASS, .0006, .35, .9)
            k.shade(1 - .7 * (1 - smooth(ring, .001, .0022)))
    atlas.put(k)
    return [part, lacing(p, zs, rects, atlas)]


LACE_Z = (1.4, 1.345, 1.29)
LACE_STEP = .055


def lacing(p, zs, rects, atlas):
    """A leather thong crossed three times over the front opening, tied below."""
    part = Part("Lacing")
    chest = np.zeros(len(BONES))
    chest[B["Chest"]] = 1

    def on_front(z, side):
        """The tunic's surface a little to one side of the front edge."""
        i = np.clip(np.searchsorted(-zs, -z), 1, len(zs) - 1)
        f = (zs[i - 1] - z) / (zs[i - 1] - zs[i])
        col = 0 if side > 0 else -1
        edge = lerp(p[i - 1, col], p[i, col], f)
        inner = lerp(p[i - 1, col + side], p[i, col + side], f)
        out = edge + (inner - edge) / np.linalg.norm(inner - edge) * .0125
        return out + np.array([0, .004, 0])

    def cord(a, b, sag=0.0):
        d = b - a
        across = np.cross(d, [0, 1.0, 0])
        across = across / np.linalg.norm(across) * .0026
        mid = (a + b) / 2 + np.array([0, .003 - sag, -sag])
        pts = np.array([[a - across, a + across], [mid - across, mid + across], [b - across, b + across]])
        s, t = np.meshgrid([0, 1.0], [0, .5, 1.0])
        part.grid(pts, rect_uv(rects["lace"], t, s * .5 + .25), chest, inside=np.array([0, AXIS_Y, 1.3]))

    for z in LACE_Z:
        hi, lo = z + LACE_STEP * .5, z - LACE_STEP * .5
        cord(on_front(hi, 1), on_front(lo, -1))
        cord(on_front(hi, -1), on_front(lo, 1))
    # The ends hang from the lowest eyelets.
    for side in (1, -1):
        top = on_front(LACE_Z[-1] - LACE_STEP * .5, side)
        cord(top, top + np.array([-side * .008, .004, -.05]), .0)
    k = atlas.canvas("lace", .1, .006, fp.rgb("b39a70"), .6)
    k.shade(.8 + .3 * fp.fbm(k.x, k.y, 500, 2, 2))
    k.shade(.7 + .3 * np.sin(np.pi * k.t))
    k.lit[:] = .4
    atlas.put(k)
    return part


def sleeves(cloud, j, rects, atlas, n=18):
    a_, e_, h_ = j["ArmR"], j["ElbowR"], j["HandR"]
    us = np.concatenate([np.linspace(.2, 1.86, 15), [1.9]])
    angles = np.pi + around(n)
    mask = cloud.arm["R"] > .5
    rows, centres = [], []
    for i, u in enumerate(us):
        c = lerp(a_, e_, u) if u < 1 else lerp(e_, h_, u - 1)
        bend = smooth(u, .75, 1.25)
        axis = unit_rows(lerp(e_ - a_, h_ - e_, bend))
        _, e1, _ = frame_of(axis)
        c2, r, e1, e2 = cloud.ring(c, axis, e1, .014, angles, mask)
        r = r + .0095 + .004 * np.exp(-((u - 1) / .22) ** 2)
        if u > 1.7:
            r = r + .005 * smooth(u, 1.7, 1.86)          # the cuff stands off the wrist
        if i == len(us) - 1:
            r = r - .008                                  # and turns in at its edge
        rows.append(c2[None] + r[:, None] * (np.cos(angles)[:, None] * e1 + np.sin(angles)[:, None] * e2))
        centres.append(c2)
    p = np.array(rows)
    p[1:-2] = blur_wrap(p, 1, 0, False)[1:-2]
    t, length = spacing(p[:-1])
    t = np.concatenate([t, [1.0]])
    part = Part("SleeveR")
    part.grid(p, rect_uv(rects["sleeve"], *np.meshgrid(np.linspace(0, 1, n + 1), t)),
              cloud.weights_at(p.reshape(-1, 3), cloud.arm["R"] > .3), inside=np.array(centres).mean(0))

    width = .31
    k = atlas.canvas("sleeve", width, length, SLATE)
    slate_cloth(k, 21)
    # Creases across the inside of the elbow and a few down the forearm.
    elbow = np.exp(-((k.t - .47) / .13) ** 2)
    k.height += .0028 * elbow * np.sin(k.y * 2 * np.pi / .021 + 5 * fp.fbm(k.x, k.y, 8, 3) + 3 * k.s)
    k.height += fp.folds(k, "vertical", .0018, 5, 6) * (1 - elbow)
    k.relief(.007, 28)
    d = (1 - k.t) * length
    cuff = fp.border(d - .006, k.x, .046, "lattice", .017) * (d < .056) * (d > .002)
    cuff = np.maximum(cuff, fp.line(d, .058, .0022))
    k.thread(cuff, GOLD * (.86 + .28 * fp.fbm(k.x, k.y, 300, 13, 2)[..., None]), .0006)
    atlas.put(k)
    return [part, part.mirrored("SleeveL")]


# ---------------------------------------------------------------- legs

def leg_centre(j, z):
    a, b, c = j["ThighR"], j["ShinR"], j["BootR"]
    return lerp(a, b, (a[2] - z) / (a[2] - b[2])) if z > b[2] else lerp(b, c, (b[2] - z) / (b[2] - c[2]))


def breeches(fit, cloud, j, rects, atlas, n=18):
    zs = np.array([.955, .915, .87, .82, .77, .72, .67, .62, .58, .545, .51, .48, .45, .4, .32])
    angles = np.pi + around(n)
    down, x = np.array([0, 0, -1.0]), np.array([1.0, 0, 0])
    rows = []
    for z in zs:
        c, r, e1, e2 = cloud.ring(leg_centre(j, z), down, x, .014, angles, cloud.leg["R"] > .5)
        # Full in the thigh, bunched above the boot, close inside it.
        loose = .013 + .011 * np.exp(-((z - .53) / .05) ** 2)
        r = r + np.where(z < .46, .003, loose)
        rows.append(c[None] + r[:, None] * (np.cos(angles)[:, None] * e1 + np.sin(angles)[:, None] * e2))
    p = np.array(rows)
    t, length = spacing(p)
    flat = p.reshape(-1, 3)
    blend = smooth(flat[:, 2], HEM_Z - .08, HEM_Z + .02)[:, None]
    weights = prune(cloud.weights_at(flat, cloud.leg["R"] > .3) * (1 - blend) + skirt_weights(flat) * blend)
    leg = Part("BreechR")
    leg.grid(p, rect_uv(rects["trouser"], *np.meshgrid(np.linspace(0, 1, n + 1), t)), weights,
             inside=np.array([j["ShinR"][0], j["ShinR"][1], .6]))

    k = atlas.canvas("trouser", .56, length, BROWN)
    fp.cloth(k, BROWN, 31, .0034, "twill", .0004, .15)
    k.tint(BROWN * 1.3, .2 * fp.swirl(k.x, k.y, .03, 33, .11))
    z_of = np.interp(k.t, t, zs)
    bunch = np.exp(-((z_of - .54) / .07) ** 2)
    k.height += .0028 * bunch * np.sin(k.y * 2 * np.pi / .03 + 7 * fp.fbm(k.x, k.y, 7, 5) + 2 * np.sin(k.s * 6.3))
    k.height += fp.folds(k, "vertical", .002, 5, 7) * (1 - bunch)
    k.relief(.008, 15)
    atlas.put(k)

    # The seat, which only shows when the skirt flies up.
    zh = np.array([1.03, .985, .94, .895])
    a = around(28)
    A, Z = np.meshgrid(a, zh)
    q = fit.point(A, fit.trunk(A, Z) + .004, Z)
    seat = Part("Seat")
    seat.grid(q, rect_uv(rects["hips"], *np.meshgrid(np.linspace(0, 1, 29), np.linspace(0, 1, 4))),
              skirt_weights(q.reshape(-1, 3)), inside=np.array([0, AXIS_Y, .95]))
    k = atlas.canvas("hips", 1.0, .14, BROWN)
    fp.cloth(k, BROWN, 32, .0034, "twill", .0004, .15)
    atlas.put(k)
    return [leg, leg.mirrored("BreechL"), seat]


def boots(cloud, j, rects, atlas, n=20):
    mask = cloud.leg["R"] > .5
    foot = cloud.p[cloud.w[:, B["BootR"]] > .6]
    toe, heel = foot[:, 1].max(), foot[:, 1].min()
    ankle = j["BootR"]
    pivot = np.array([ankle[0], ankle[1] + .05, .125])
    angles = np.pi + around(n)
    x = np.array([1.0, 0, 0])
    # Each cut takes only the leg near it: a plane through the foot would
    # otherwise find the knee as well.
    near = mask & (np.linalg.norm(cloud.p - pivot, axis=1) < .13)
    low = mask & (cloud.p[:, 2] < .16)
    planes = [(leg_centre(j, z), np.array([0, 0, -1.0]), mask)
              for z in (.462, .43, .4, .37, .34, .31, .27, .23, .195, .16)]
    planes += [(pivot, np.array([0, np.sin(f), -np.cos(f)]), near) for f in np.radians([17, 34, 51, 68, 82])]
    ys = np.linspace(pivot[1] + .028, toe - .01, 6)
    planes += [(np.array([ankle[0], y, .05]), np.array([0, 1.0, 0]), low) for y in ys]
    rows, centres, radii = [], [], []
    for i, (c, normal, where) in enumerate(planes):
        c2, r, e1, e2 = cloud.ring(c, normal, x, .013, angles, where)
        thick = .009 if i < 10 else .0075
        rows.append(c2[None] + (r + thick)[:, None] * (np.cos(angles)[:, None] * e1 + np.sin(angles)[:, None] * e2))
        centres.append(c2)
        radii.append(r + thick)
    # Round the toe off.
    last, c_last = rows[-1], centres[-1]
    for scale, ahead in ((.78, .008), (.45, .013), (.0, .015)):
        rows.append(c_last + (last - c_last) * scale + np.array([0, ahead, -.004 * (1 - scale)]))
    p = np.array(rows)
    p[1:9] = blur_wrap(p, 1, 0, False)[1:9]
    p[9:17] = blur_wrap(p, 1, 0, False)[9:17]          # ease the pleats where the cuts fan round the heel
    p[..., 2] = np.maximum(p[..., 2], .011)
    t, length = spacing(p)
    flat = p.reshape(-1, 3)
    boot = Part("BootR")
    boot.grid(p, rect_uv(rects["boot"], *np.meshgrid(np.linspace(0, 1, n + 1), t)), cloud.weights_at(flat, mask),
              inside=np.array([ankle[0], ankle[1], .3]))
    shin = np.zeros(len(BONES))
    shin[B["ShinR"]] = 1
    sole = np.zeros(len(BONES))
    sole[B["BootR"]] = 1

    # The turned-down cuff: up over the lip, out, down, and back under.
    top_c, top_r = centres[0], radii[0]
    ring = lambda dz, dr: top_c + np.array([0, 0, dz]) + (top_r + dr)[:, None] * (  # noqa: E731
        np.cos(angles)[:, None] * x + np.sin(angles)[:, None] * np.array([0, -1.0, 0]))
    profile = [(-.004, -.006), (.008, .002), (.01, .012), (.002, .02), (-.05, .023), (-.098, .026), (-.104, .02),
               (-.094, .01)]
    cuff_p = np.array([ring(dz, dr) for dz, dr in profile])
    ct, cuff_len = spacing(cuff_p)
    boot.grid(cuff_p, rect_uv(rects["cuff"], *np.meshgrid(np.linspace(0, 1, n + 1), ct)), shin,
              inside=top_c + np.array([0, 0, -.05]))

    # A strap and buckle under the cuff.
    at = 4
    band = np.array([centres[at] + np.array([0, 0, dz]) + (radii[at] + dr)[:, None] * (
        np.cos(angles)[:, None] * x + np.sin(angles)[:, None] * np.array([0, -1.0, 0]))
        for dz, dr in ((.014, .0005), (.012, .0042), (-.012, .0042), (-.014, .0005))])
    boot.grid(band, rect_uv(rects["strap"], *np.meshgrid(np.linspace(0, 1, n + 1), np.linspace(0, 1, 4))), shin,
              inside=centres[at])
    brass = rect_uv(rects["brass"], .5, .5)
    out = centres[at] + np.array([radii[at][n // 2] + .006, -.006, 0])
    for dy, dz, sy, sz in ((0, .013, .03, .005), (0, -.013, .03, .005), (.013, 0, .005, .03), (-.013, 0, .005, .03)):
        box(out + np.array([0, dy, dz]), (.006, sy, sz), brass, shin, boot)

    # The sole: a welt round the foot, a little proud of the upper.
    low = flat[flat[:, 2] < .04]
    hull = convex_hull(low[:, :2])
    mid = hull.mean(0)
    edge = mid + (hull - mid) * 1.035
    m = len(edge)
    wall = np.array([np.column_stack([edge, np.full(m, z)]) for z in (.019, .0)])
    wall = np.concatenate([wall, wall[:, :1]], 1)
    sole_uv = rect_uv(rects["sole"], .5, .5)
    boot.grid(wall, np.broadcast_to(sole_uv, wall.shape[:2] + (2,)), sole, inside=np.array([mid[0], mid[1], .01]))
    boot.add(np.column_stack([edge, np.zeros(m)]), [list(range(m))], np.broadcast_to(sole_uv, (m, 2)), sole)

    width = .37
    k = atlas.canvas("boot", width, length, BOOT, .55)
    bend = np.exp(-((k.t - .62) / .07) ** 2)
    toe_ = smooth(k.t, .86, .97)
    back_ = np.exp(-((k.s - .25) / .09) ** 2)
    fp.leather(k, BOOT, 41, .0042, .8, wear=toe_ * .9 + bend * back_ * .4)
    # Wrinkles where the ankle bends, slack ones up the shaft.
    k.height += .0035 * bend * np.sin(k.y * 2 * np.pi / .017 + 5 * fp.fbm(k.x, k.y, 9, 4) + 4 * np.sin(k.s * 6.3))
    k.height += .0009 * (1 - bend) * (k.t < .58) * np.sin(k.y * 2 * np.pi / .06 + 9 * fp.fbm(k.x, k.y, 5, 9)
                                                       + 3 * np.sin(k.s * 6.3))
    # A seam down the front and one round the ankle, both stitched.
    front = np.abs(k.s - .75) * width
    seam = fp.line(front, 0, .0016) * (k.t < .6)
    k.height -= seam * .0012
    k.shade(1 - .4 * seam)
    k.thread(fp.stitches(front, k.y, .0055, .0055) * (k.t < .6), fp.rgb("b89562"), .0003, .6)
    # The strap over the instep, with its ring.
    strap = fp.line(k.t, .665 + .045 * np.cos(k.s * 2 * np.pi), .034, .15)
    k.height += strap * .002
    k.tint(BOOT * .68, strap * .8)
    k.thread(strap * fp.stitches(np.abs(k.t - (.665 + .045 * np.cos(k.s * 2 * np.pi))) * length, k.x, .0085, .005),
             fp.rgb("b89562"), .0003, .6)
    k.relief(.006, 28)
    atlas.put(k)

    k = atlas.canvas("cuff", width + .1, cuff_len, BOOT, .55)
    fp.leather(k, BOOT * 1.04, 43, .0042, 1.0, wear=fp.line(k.t, .87, .08) * .7)
    k.thread(fp.stitches(np.abs(k.t - .82) * cuff_len, k.x, .0, .006), fp.rgb("b89562"), .0003, .6)
    k.relief(.006, 28)
    atlas.put(k)
    k = atlas.canvas("strap", width + .03, .03, BOOT * .7, .5)
    fp.leather(k, BOOT * .72, 44, .003)
    edge_ = np.minimum(k.t, 1 - k.t) * .03
    k.thread(fp.stitches(edge_, k.x, .004, .005), fp.rgb("b89562"), .0003, .6)
    atlas.put(k)
    return [boot, boot.mirrored("BootL")]


# ---------------------------------------------------------------- cloak

FRONT = .66          # the coat's front edges, as an angle either side of the front
TAIL = 1.38          # where each tail comes to its point, round from the middle of the back


def coat_hem(a):
    """Height of the coat's lower edge. Behind, it rises to a notch between
    two tails whose points hang by the boot cuffs; in front it ends at the knee."""
    b = np.abs(np.pi - np.asarray(a, float))           # 0 at the middle of the back
    back = lerp(.93, .39, np.clip(b / TAIL, 0, 1) ** .9)
    fore = lerp(.39, .6, np.clip((b - TAIL) / (np.pi - FRONT - TAIL), 0, 1) ** .85)
    return np.where(b < TAIL, back, fore)


def wine_cloth(k, seed, nub=.0052):
    """Heavy nubbed wool, wine with paler rose in the high threads."""
    fp.cloth(k, WINE, seed, nub, "boucle", .0011, .18, slub=.0)
    f1, f2 = fp.worley(k.x, k.y, nub * 2.7, seed + 7)
    k.tint(WINE * 1.55, .3 * smooth(f2 - f1, .25, .6) * fp.fbm(k.x, k.y, 60, seed + 8, 2))
    # A figure knitted into it: curling ridges a finger wide, darker between.
    figure = fp.swirl(k.x, k.y, .034, seed + 9, .3)
    k.tint(WINE * .58, .5 * figure)
    k.height -= .0009 * figure


def cape_weights(p, cloud):
    """Chest at the neck, the Cape bone down the back, the arms at the sides."""
    w = np.zeros((len(p), len(BONES)))
    behind = smooth(AXIS_Y - p[:, 1], -.02, .06)
    cape = smooth(1.37 - p[:, 2], 0, .3) * behind
    near = cloud.weights_at(p)
    arm = np.clip(near[:, B["ArmR"]] + near[:, B["ElbowR"]] + near[:, B["ArmL"]] + near[:, B["ElbowL"]], 0, 1)
    arm = np.minimum(arm * smooth(np.abs(p[:, 0]), .12, .2) * smooth(1.45 - p[:, 2], 0, .08), .85)
    rest = 1 - arm
    w[:, B["Chest"]] = rest * (1 - cape)
    w[:, B["Cape"]] = rest * cape
    right = p[:, 0] > 0
    w[right, B["ArmR"]] = arm[right]
    w[~right, B["ArmL"]] = arm[~right]
    return w


def coat(fit, cloud, rects, atlas, n=46, rows=22):
    a = np.linspace(FRONT, 2 * np.pi - FRONT, n + 1)
    f = np.linspace(0, 1, rows + 1) ** .92
    top = 1.44
    A, F = np.meshgrid(a, f)
    Z = top + (coat_hem(A) - top) * F
    r = fit.hang(A, Z, .13) + .018 + .006 * smooth(HIP_Z - Z, 0, .3)
    # Deep folds that open toward the hem.
    low = smooth(1.2 - Z, 0, .6)
    r = r + low * (.012 * (1 + np.cos(A * 8 + .7)) + .005 * (1 + np.cos(A * 17 + 2.1)))
    p = fit.point(A, r, Z)
    flat = p.reshape(-1, 3)
    behind = smooth(AXIS_Y - flat[:, 1], -.04, .05)[:, None]
    hang = np.zeros((len(flat), len(BONES)))
    cape = smooth(1.37 - flat[:, 2], 0, .3)
    hang[:, B["Chest"]], hang[:, B["Cape"]] = 1 - cape, cape
    upper = cloud.weights_at(flat, cloud.arms < .5)
    low_ = smooth(BELT_Z - flat[:, 2], -.02, .07)[:, None]
    fore = upper * (1 - low_) + skirt_weights(flat) * low_
    part = Part("Coat")
    s = np.linspace(0, 1, n + 1)
    part.grid(p, rect_uv(rects["coat"], *np.meshgrid(s, np.linspace(0, 1, rows + 1))),
              prune(hang * behind + fore * (1 - behind)), inside=np.array([0, AXIS_Y, 1.0]))

    width = 1.3
    k = atlas.canvas("coat", width, 1.0, WINE)
    wine_cloth(k, 51)
    a_of = FRONT + k.s * (2 * np.pi - 2 * FRONT)
    long_ = top - coat_hem(a_of)                     # this column's real length
    y = k.t * long_                                 # metres down from the shoulder
    d_hem = (1 - k.t) * long_
    edge = np.minimum(k.s, 1 - k.s) * width
    k.height += fp.folds(k, "vertical", .006, 11, 52, 1.3) * (.3 + .7 * smooth(y, .2, .7))
    k.relief(.012, 20)
    gold = GOLD * (.86 + .28 * fp.fbm(k.x, k.y, 300, 53, 2)[..., None])
    # A wide band along the hem and up both front edges, with a fine line inside it.
    band = fp.border(d_hem - .005, k.x, .026, "knot", .024) * (d_hem < .034)
    band = np.maximum(band, fp.border(edge - .004, y, .022, "zigzag", .02) * (edge < .029))
    band = np.maximum(band, fp.line(d_hem, .042, .002) * (edge > .03))
    band = np.maximum(band, fp.stitches(edge, y, .036, .006) * (d_hem > .04))
    k.thread(band, gold, .0007)
    # Constellations climbing each tail from its point.
    b = np.abs(np.pi - a_of)
    for sign in (-1, 1):
        s_tail = (np.pi + sign * TAIL - FRONT) / (2 * np.pi - 2 * FRONT)
        local_x = (k.s - s_tail) * width * sign
        up = d_hem
        stars = [(-.02, .08, .013), (.035, .16, .008), (-.045, .21, .006), (.01, .27, .01), (.075, .31, .006),
                 (-.035, .37, .007), (.05, .44, .011), (-.075, .13, .005), (.1, .22, .005), (-.09, .3, .006),
                 (.0, .5, .006), (.11, .4, .005)]
        links = [(0, 1), (1, 2), (2, 3), (3, 4), (3, 5), (5, 6), (6, 10), (4, 11), (0, 7)]
        m = np.zeros_like(k.x)
        for i0, i1 in links:
            m = np.maximum(m, fp.segment(local_x, up, stars[i0][:2], stars[i1][:2], .0022, .0095) * .8)
        for sx, sy, rad in stars:
            m = np.maximum(m, fp.star(local_x, up, sx, sy, rad * 2.3, 8 if rad > .0075 else 4))
        k.thread(m * (np.abs(local_x) < .16), gold * 1.12, .0006, .5, .1)
    # Three small darns in the back, each a ladder of stitches.
    for sx, sy in ((.44, .34), (.585, .22), (.63, .52)):
        dx, dy = (k.s - sx) * width, (k.t - sy) * 1.0
        ladder = (np.abs(dx) < .006) * (np.abs(dy) < .018) * ((dy / .0062) % 1 < .32)
        k.thread(ladder * 1.0, fp.rgb("b9925a"), .0005, .6)
    atlas.put(k)
    return [part]


def cape_hem(a):
    """The shoulder cape ends at the elbows, and opens in front to a point
    under the cowl."""
    front = np.minimum(np.asarray(a, float) % (2 * np.pi), 2 * np.pi - np.asarray(a, float) % (2 * np.pi))
    return 1.32 - .225 * smooth(front, .0, 1.0)


def cape_surface(fit, a, z):
    """The cape lies on the shoulders and arms, clear of the coat beneath."""
    neck = smooth(z, 1.40, 1.47)
    return fit.draped(a, np.minimum(z, 1.44)) * (1 - .32 * neck) + .022 - .006 * neck


def cape(fit, cloud, rects, atlas, n=52, rows=11):
    a = around(n, np.pi)                    # the seam is behind, under the hood
    f = np.linspace(0, 1, rows + 1) ** 1.15
    A, F = np.meshgrid(a, f)
    Z = 1.462 + (cape_hem(A) - 1.462) * F
    r = cape_surface(fit, A, Z)
    low = smooth(1.36 - Z, 0, .22)
    r = r + low * (.007 * (1 + np.cos(A * 11 + .3)) + .003 * (1 + np.cos(A * 23 + 1.2)))
    p = fit.point(A, r, Z)
    part = Part("Cape")
    part.grid(p, rect_uv(rects["cape"], *np.meshgrid(np.linspace(0, 1, n + 1), np.linspace(0, 1, rows + 1))),
              cape_weights(p.reshape(-1, 3), cloud), inside=np.array([0, AXIS_Y, 1.3]))
    width = 1.65
    k = atlas.canvas("cape", width, .37, WINE)
    wine_cloth(k, 61)
    k.height += fp.folds(k, "vertical", .004, 15, 62, 1.2) * smooth(k.t, .15, .7)
    k.relief(.012, 20)
    d = (1 - k.t) * .37
    gold = GOLD * (.86 + .28 * fp.fbm(k.x, k.y, 300, 63, 2)[..., None])
    band = fp.border(d - .005, k.x, .03, "knot", .027) * (d < .038)
    band = np.maximum(band, fp.line(d, .048, .0022))
    k.thread(band, gold, .0007)
    atlas.put(k)
    return [part]


def hood_depth(z):
    """How far the hanging hood stands off the back, by height."""
    f = np.clip((1.41 - np.asarray(z, float)) / (1.41 - 1.03), 0, 1)
    return .01 + .036 * np.sin(np.pi * f ** .8) ** .8


def cowl_phase(a, v):
    """Where each fold of the cowl lies: they sweep down and away from the
    brooch, and wander a little on the way."""
    off = (np.asarray(a, float) - BROOCH_A + np.pi) % (2 * np.pi) - np.pi
    return COWL_ROLLS * v + .42 * (1 - np.cos(off)) / 2 + .07 * np.sin(3 * a + 1.3)


COWL_ROLLS = 3.1


def cowl(fit, cloud, rects, atlas, n=56, rows=21):
    """Thick rolled folds round the neck, pinned at the right shoulder, and the
    hood they end in, hanging down the back to a point."""
    a = around(n, np.pi)
    v = np.linspace(0, 1, rows + 1)
    A, V = np.meshgrid(a, v)
    front = (.5 + .5 * np.cos(A))            # 1 in front, 0 behind
    # From the neck out to where the folds rest on the cape.
    z_in = 1.532 - .058 * front ** .8
    r_in = fit.neck(A, np.minimum(z_in, 1.5)) + .017
    z_out = 1.4 - .1 * front ** 1.3
    r_out = cape_surface(fit, A, z_out) + .006
    swell = (.016 + .011 * front) * (1 + .25 * np.sin(2 * A + .6)) * np.abs(np.sin(np.pi * cowl_phase(A, V))) ** .75
    swell = swell * smooth(V, 0, .08) * (1 - .6 * smooth(V, .9, 1.0))
    # Drawn tight where the brooch gathers it.
    pin = np.exp(-(((A - np.pi) % (2 * np.pi) - np.pi - BROOCH_A) / .3) ** 2)
    swell = swell * (1 - .45 * pin)
    z = lerp(z_in, z_out, V) + swell * .55
    r = lerp(r_in, r_out, V ** .85) + swell * .85
    p = fit.point(A, r, z)
    part = Part("Cowl")
    chest = np.zeros(len(BONES))
    chest[B["Chest"]] = 1
    wts = np.tile(chest, (p.shape[0] * p.shape[1], 1))
    head = smooth(p.reshape(-1, 3)[:, 2], 1.45, 1.5) * .25
    wts[:, B["Head"]], wts[:, B["Chest"]] = head, 1 - head
    part.grid(p, rect_uv(rects["cowl"], *np.meshgrid(np.linspace(0, 1, n + 1), v)), wts,
              inside=np.array([0, AXIS_Y, 1.35]))
    k = atlas.canvas("cowl", 1.05, .2, WINE)
    wine_cloth(k, 71)
    a_of = np.pi + k.s * 2 * np.pi
    crease = np.abs(np.sin(np.pi * (cowl_phase(a_of, k.t) + .03 * (fp.fbm(k.x, k.y, 9, 72) - .5))))
    k.height += .012 * crease ** .7
    k.height += .0025 * (fp.fbm(k.x * .3, k.y * 2, 30, 73, 3) - .5)
    k.relief(.012, 16)
    atlas.put(k)

    # The hood: a shield-shaped drape with hanging folds, on the coat's back.
    hc, hr = 14, 12
    u = np.linspace(-1, 1, hc + 1)
    f = np.linspace(0, 1, hr + 1)
    U, Fh = np.meshgrid(u, f)
    half = 1.02 * (1 - Fh ** 2.1) ** .62
    Ah = np.pi + U * half
    Zh = 1.41 + (1.03 - 1.41) * Fh
    belly = (1 - U ** 2) ** .8
    depth = (hood_depth(Zh) - .008) * belly
    swag = .007 * np.sin(2 * np.pi * (3.2 * Fh - .55 * (1 - U ** 2))) * belly * smooth(Fh, .05, .3)
    rh = fit.draped(Ah, np.clip(Zh, 1.0, 1.44)) + .024 + depth + swag
    q = fit.point(Ah, rh, Zh)
    flat = q.reshape(-1, 3)
    hang = np.zeros((len(flat), len(BONES)))
    cape_ = smooth(1.37 - flat[:, 2], 0, .3)
    hang[:, B["Chest"]], hang[:, B["Cape"]] = 1 - cape_, cape_
    hood = Part("Hood")
    hood.grid(q, rect_uv(rects["hood"], (U + 1) / 2, Fh), hang, inside=np.array([0, AXIS_Y, 1.2]))
    k = atlas.canvas("hood", .5, .42, WINE)
    wine_cloth(k, 75)
    uu = k.s * 2 - 1
    k.height += .009 * np.sin(2 * np.pi * (3.2 * k.t - .55 * (1 - uu ** 2)) + 1.5 * (fp.fbm(k.x, k.y, 6, 76) - .5)) \
        * (1 - uu ** 2) ** .5 * smooth(k.t, .03, .25)
    rim = smooth(np.abs(uu), .86, .97)
    k.height += .004 * rim
    k.relief(.014, 18)
    atlas.put(k)
    # The brooch sits on the outermost fold at the right shoulder.
    col = int(np.argmin(np.abs((a - BROOCH_A + np.pi) % (2 * np.pi) - np.pi)))
    crest = swell[:, col] - 2.0 * np.abs(p[:, col, 2] - BROOCH_Z)
    row = int(np.clip(np.argmax(np.where(v > .3, crest, -9)), 1, rows - 1))
    c1 = min(col + 1, n)
    normal = np.cross(p[row, c1] - p[row, col - 1], p[row + 1, col] - p[row - 1, col])
    normal /= np.linalg.norm(normal)
    if normal.dot(p[row, col] - [0, AXIS_Y, 1.35]) < 0:
        normal = -normal
    return [part, hood, brooch(p[row, col], normal, rects, atlas)]


BROOCH_A = .72
BROOCH_Z = 1.385


def brooch(at, normal, rects, atlas, n=20):
    """A cast brass disc that pins the cowl at the right shoulder."""
    part = Part("Brooch")
    # It faces out and a little up and forward, as a pin through wool sits.
    out = normal + np.array([np.sin(BROOCH_A) * .5, np.cos(BROOCH_A) * .5, .1])
    out /= np.linalg.norm(out)
    centre = at + out * .009
    _, e1, e2 = frame_of(out, (np.cos(BROOCH_A), -np.sin(BROOCH_A), 0))
    radius = .033
    rings = [(1.0, -.014), (1.0, .0), (.9, .0055), (.78, .003), (.4, .0055), (0, .007)]
    ang = np.linspace(0, 2 * np.pi, n + 1)
    pts = np.array([[centre + out * h + radius * k * (np.cos(t) * e1 + np.sin(t) * e2) for t in ang] for k, h in rings])
    uv = np.array([[[.5 + .47 * k * np.cos(t), .5 + .47 * k * np.sin(t)] for t in ang] for k, _ in rings])
    chest = np.zeros(len(BONES))
    chest[B["Chest"]] = 1
    part.grid(pts, rect_uv(rects["brooch"], uv[..., 0], uv[..., 1]), chest, inside=centre - out * .05)
    k = atlas.canvas("brooch", .07, .07, BRASS * 1.1, .36)
    x, y = (k.x - .035) * 1.09, (k.y - .035) * 1.09
    rad, th = np.hypot(x, y) / .036, np.arctan2(-y, x)
    k.metal[:] = .55            # part metal: it keeps its colour where there is no sky to mirror
    k.shade(.85 + .3 * fp.fbm(k.x, k.y, 260, 81, 3))
    h = .0012 * fp.line(rad, .88, .1) + .0008 * fp.line(rad, .7, .04)
    # A lily: three petals and two curling leaves.
    for lean, long_ in ((0, .5), (.62, .4), (-.62, .4)):
        px = x * np.cos(lean) - (-y) * np.sin(lean)
        py = x * np.sin(lean) + (-y) * np.cos(lean) + .012
        petal = 1 - smooth(np.hypot(px / (.006 * (1 + 4 * np.clip(py / .03, 0, 1) * np.clip(1 - py / (.036 * long_ * 2), 0, 1))),
                                    (py - .036 * long_) / (.036 * long_)), .75, 1.0)
        h = np.maximum(h, .0016 * petal * (rad < .66))
    for sign in (-1, 1):
        cx, cy = sign * .011, .013
        d = np.hypot(x - cx, y - cy)
        curl = fp.line(d, .0075, .0028) * ((np.arctan2(y - cy, (x - cx) * sign) + 4) % 6.283 < 4.4)
        h = np.maximum(h, .0012 * curl)
    dots = fp.line(rad, .79, .05) * (np.cos(th * 12) > .55)
    h = np.maximum(h, .001 * dots)
    k.height += h
    k.relief(.003, 380)
    k.shade(.62 + .38 * smooth(h, 0, .0012))
    k.rough[:] = .46 - .2 * smooth(h, 0, .0012)
    k.lit[:] = .35
    atlas.put(k)
    return part


# ---------------------------------------------------------------- belt

def belt(fit, cloud, rects, atlas, n=48):
    a = around(n, np.pi)
    drop = lambda ang: BELT_Z - .012 * np.cos(ang + .55)      # noqa: E731  it sags toward the pouch
    surface = lambda ang, z: fit.trunk(ang, z) + .0045          # noqa: E731  the tunic, gathered
    profile = [(.019, 0.0), (.017, .0045), (0, .0055), (-.017, .0045), (-.019, 0.0)]
    p = np.array([fit.point(a, surface(a, drop(a)) + dr, drop(a) + dz) for dz, dr in profile])
    flat = p.reshape(-1, 3)
    part = Part("Belt")
    wts = cloud.weights_at(flat, cloud.arms < .5)
    part.grid(p, rect_uv(rects["belt"], *np.meshgrid(np.linspace(0, 1, n + 1), np.linspace(0, 1, 5))), wts,
              inside=np.array([0, AXIS_Y, BELT_Z]))
    belt_tone = fp.rgb("74492a")
    k = atlas.canvas("belt", 1.0, .042, belt_tone, .5)
    fp.leather(k, belt_tone, 91, .003, .9, wear=fp.line(k.t, .5, .5) * .25)
    edge = np.minimum(k.t, 1 - k.t) * .042
    k.thread(fp.stitches(edge, k.x, .0075, .0055), fp.rgb("c7a56e"), .0003, .6)
    # Punched holes along the tongue end, to the left of the buckle.
    a_of = np.pi + k.s * 2 * np.pi
    holes = (1 - smooth(np.hypot(((k.x / .024) % 1 - .5) * .024, (k.t - .5) * .042), .002, .0032))
    holes = holes * (((a_of - np.pi) % (2 * np.pi) - np.pi) < -.05) * (((a_of - np.pi) % (2 * np.pi) - np.pi) > -1.2)
    k.shade(1 - .75 * holes)
    k.height -= holes * .0015
    k.relief(.004, 60)
    atlas.put(k)

    # The buckle: a brass frame and tongue, a little right of centre.
    hips = np.zeros(len(BONES))
    hips[B["Hips"]], hips[B["Chest"]] = .5, .5
    brass = rect_uv(rects["brass"], .5, .5)
    ba = .16
    c = fit.point(ba, surface(ba, drop(ba)) + .009, drop(ba))
    side = np.array([np.cos(ba), -np.sin(ba), 0])
    up = np.array([0, 0, 1.0])
    out = np.array([np.sin(ba), np.cos(ba), 0])
    buckle = Part("Buckle")
    for along, rise, sx, sz in ((0, .024, .056, .007), (0, -.024, .056, .007), (.0245, 0, .007, .055), (-.0245, 0, .007, .055),
                                (.0, 0, .05, .0045)):
        centre = c + side * along + up * rise
        h = np.array([sx, .007, sz]) / 2
        corners = np.array([centre + side * x * h[0] + out * y * h[1] + up * z * h[2]
                            for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)])
        buckle.add(corners, [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]],
                   np.broadcast_to(brass, (8, 2)), hips)
    # The end of the strap, through the buckle and hanging toward the pouch.
    tail = Part("BeltEnd")
    f = np.linspace(0, 1, 7)
    ang = lerp(-.02, -.36, f)
    zc = drop(ang) - .004 - .075 * f ** 1.6
    line_ = fit.point(ang, fit.hang(ang, zc) + .013 + .004 * np.sin(np.pi * f), zc)
    wide = np.array([0, 0, .0115])
    lean = np.array([np.cos(-.2), np.sin(.2), 0]) * .007
    pts = np.stack([line_ + wide + lean * f[:, None], line_ - wide - lean * f[:, None]], 1)
    tail.grid(pts, rect_uv(rects["belt"], np.stack([.02 + .13 * f, .02 + .13 * f], 1), np.stack([.1 + 0 * f, .9 + 0 * f], 1)),
              skirt_weights(pts.reshape(-1, 3)), inside=np.array([0, AXIS_Y, 1.0]))
    return [part, buckle, tail, pouch(fit, rects, atlas)]


def pouch(fit, rects, atlas, cols=8, rows=9):
    """A tooled leather pouch on the left hip, hung from the belt."""
    part = Part("Pouch")
    pa, top, wide, tall, deep = -.52, BELT_Z - .034, .1, .112, .042
    u = np.linspace(-1, 1, cols + 1)
    v = np.linspace(0, 1, rows + 1)
    U, V = np.meshgrid(u, v)
    r_mid = fit.hang(pa, top - tall / 2) + .012
    ang = pa + U * (wide / 2) / r_mid
    z = top - V * tall
    # A pillow: flat to the hip at its edges, full in the middle, fuller low down.
    edge_u = (1 - np.abs(U) ** 4) ** .5
    edge_v = np.clip(np.sin(np.pi * V ** .8), 0, 1) ** .45
    bulge = deep * edge_u * edge_v * (.72 + .28 * V)
    flap = smooth(.6 + .07 * (1 - U ** 2) - V, -.02, .02) * (np.abs(U) < .97)
    r = fit.hang(ang, z) + .0105 + bulge + .004 * flap * edge_u
    p = fit.point(ang, r, z)
    part.grid(p, rect_uv(rects["pouch"], (U + 1) / 2, V), skirt_weights(p.reshape(-1, 3)),
              inside=np.array([0, AXIS_Y, .9]))
    # Its loop to the belt.
    f = np.linspace(0, 1, 4)
    la = pa + .04
    zc = lerp(top - .012, BELT_Z + .014, f)
    line_ = fit.point(np.full(4, la), fit.hang(np.full(4, la), zc) + .016 + .006 * np.sin(np.pi * f), zc)
    side = np.array([np.cos(la), -np.sin(la), 0]) * .011
    pts = np.stack([line_ - side, line_ + side], 1)
    part.grid(pts, rect_uv(rects["strap"], np.stack([f * .2, f * .2], 1), np.stack([.1 + 0 * f, .9 + 0 * f], 1)),
              skirt_weights(pts.reshape(-1, 3)), inside=np.array([0, AXIS_Y, 1.0]))
    tone = fp.rgb("6c4227")
    k = atlas.canvas("pouch", wide, tall, tone, .52)
    uu = k.s * 2 - 1
    flap_edge = .6 + .07 * (1 - uu ** 2)
    on_flap = smooth(flap_edge - k.t, -.006, .006)
    fp.leather(k, tone, 95, .0032, 1.3, wear=fp.line(k.t, flap_edge, .05) * .6 + smooth(np.abs(uu), .8, 1.0) * .4)
    k.shade(1 - .22 * (1 - on_flap))
    k.height += .0022 * on_flap
    k.shade(1 - .5 * fp.line(k.t - flap_edge, .004, .008))
    # Stitching round the flap and the body, a strap with its stud.
    d_flap = (flap_edge - k.t) * tall
    d_side = (1 - np.abs(uu)) * wide / 2
    seam = fp.stitches(np.minimum(d_flap, d_side), k.x + k.y, .006, .0052) * (on_flap > .5)
    seam = np.maximum(seam, fp.stitches(np.minimum(d_side, (1 - k.t) * tall), k.x + k.y, .0055, .0052) * (on_flap < .5))
    k.thread(seam, fp.rgb("c9a871"), .0003, .6)
    strap = (np.abs(uu) < .13) * (k.t > .3) * (k.t < .8)
    k.height += strap * .0016
    k.tint(tone * .74, strap * .85)
    stud = np.hypot(uu * wide / 2, (k.t - .7) * tall)
    k.thread(1 - smooth(stud, .0045, .0058), BRASS, .0022, .32, 1.0)
    k.relief(.004, 70)
    k.lit[:] = .15
    atlas.put(k)
    return part


# ---------------------------------------------------------------- small things

def swatches(body, rects, atlas):
    """Plain patches for small hardware, and the sword every traveller carries."""
    k = atlas.canvas("brass", .03, .03, BRASS, .36)
    k.metal[:] = .6
    k.shade(.8 + .35 * fp.fbm(k.x, k.y, 300, 3, 3))
    k.lit[:] = .5
    atlas.put(k)
    k = atlas.canvas("steel", .03, .03, fp.rgb("b9bcc0"), .3)
    k.metal[:] = .6
    k.shade(.85 + .25 * fp.value_noise(k.x * 30, k.y * 2500, 4))
    k.lit[:] = .6
    atlas.put(k)
    k = atlas.canvas("sole", .03, .03, fp.rgb("2e211a"), .8)
    k.shade(.8 + .35 * fp.fbm(k.x, k.y, 400, 5, 3))
    atlas.put(k)
    k = atlas.canvas("grip", .02, .03, fp.rgb("4a3020"), .6)
    k.shade(.75 + .3 * (np.sin(k.y * 2 * np.pi / .004) > 0))
    atlas.put(k)
    src = garments.sword(body)
    p, faces, _, _, w, slot = src.arrays()
    names = {v: n for n, v in pieces.SLOTS.items()}
    where = {"fixed": "steel", "metal": "brass", "leather": "grip", "dark": "grip", "accent": "brass"}
    uv = np.array([rect_uv(rects[where.get(names[int(s)], "steel")], .5, .5) for s in slot])
    part = Part("Sword")
    part.add(p, faces, uv, w)
    return [part]
