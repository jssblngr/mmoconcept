"""Paint the skin and eye atlas for one body. NumPy only.

Each textured triangle is rasterised into the atlas in UV space. Every texel
learns its 3D position and normal on the posed body, and the face is painted
from 3D landmarks: the eye openings, the lip line and the jaw. The painting
therefore follows each body's own shape.

RGB is a multiplier and alpha is how much of the dye slot it takes. Skin
texels have alpha 1, so the creator's skin tone slot tints them. The sclera
and pupil have alpha 0 and keep their painted colour.
"""

import numpy as np

SIZE = 1024
# MakeHuman UV islands and their rectangles in our atlas, as (u0, v0, u1, v1).
ISLANDS = {
    "face": ((.62, .14, 1.0, .87), (0.0, .0, .5, 1.0)),
    "ears": ((0.0, .5, .17, .67), (.5, .79, .78, .98)),
    "hands": ((.35, 0.0, .99, .21), (.5, .02, 1.0, .19)),
    "mouth": ((.7, 0.0, 1.0, .14), (.52, .6, .6, .68)),
}
EYE = (.8, .79, .98, .97)   # the shared iris disc
PLAIN = (.66, .45)          # one white texel area for untextured skin


def island_of(uv):
    u, v = uv
    for name, (src, _) in ISLANDS.items():
        if src[0] <= u <= src[2] and src[1] <= v <= src[3]:
            if name == "face" and v < .14:
                continue
            return name
    return None


def remap(uv, name):
    (a0, b0, a1, b1), (c0, d0, c1, d1) = ISLANDS[name]
    u, v = uv
    return (c0 + (u - a0) / (a1 - a0) * (c1 - c0), d0 + (v - b0) / (b1 - b0) * (d1 - d0))


def rasterise(tris_uv, tris_p, tris_n, size=SIZE):
    """Return texel position, normal and coverage for the given triangles."""
    pos = np.zeros((size, size, 3))
    nor = np.zeros((size, size, 3))
    hit = np.zeros((size, size), bool)
    for uv, p, n in zip(tris_uv, tris_p, tris_n):
        xs = uv[:, 0] * size
        ys = (1 - uv[:, 1]) * size
        x0, x1 = int(max(0, np.floor(xs.min()) - 1)), int(min(size - 1, np.ceil(xs.max()) + 1))
        y0, y1 = int(max(0, np.floor(ys.min()) - 1)), int(min(size - 1, np.ceil(ys.max()) + 1))
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5)
        den = (ys[1] - ys[2]) * (xs[0] - xs[2]) + (xs[2] - xs[1]) * (ys[0] - ys[2])
        if abs(den) < 1e-12:
            continue
        w0 = ((ys[1] - ys[2]) * (gx - xs[2]) + (xs[2] - xs[1]) * (gy - ys[2])) / den
        w1 = ((ys[2] - ys[0]) * (gx - xs[2]) + (xs[0] - xs[2]) * (gy - ys[2])) / den
        w2 = 1 - w0 - w1
        m = (w0 >= -.02) & (w1 >= -.02) & (w2 >= -.02)
        w = np.stack([w0, w1, w2], -1)[m]
        sub = (slice(y0, y1 + 1), slice(x0, x1 + 1))
        pos[sub][m] = w @ p
        nor[sub][m] = w @ n
        hit[sub][m] = True
    return pos, nor, hit


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise(p, scale, seed):
    """Cheap smooth 3D value noise from summed sines, about -1..1."""
    r = np.random.default_rng(seed)
    out = np.zeros(p.shape[:-1])
    for _ in range(6):
        d = r.normal(size=3)
        d /= np.linalg.norm(d)
        out += np.sin(p @ d * scale * r.uniform(.7, 1.4) + r.uniform(0, 6.3))
    return out / 2.5


def dist_to_points(p, pts):
    best = np.full(p.shape[:-1], 1e9)
    for q in pts:
        best = np.minimum(best, np.linalg.norm(p - q, axis=-1))
    return best


# Painted character by body: how strongly the cheeks, nose and ears flush, the
# lash line's width and darkness, and the lip tint.
LOOKS = {
    "human": {"blush": 1, "liner": (.0018, .5), "lips": (.97, .8, .78), "shaved": True},
    "elf": {"blush": 1.25, "liner": (.0022, .62), "lips": (.99, .74, .75)},
    # Halflings: ruddy and freckled. "under" is the line along the lower lid.
    "halfling_m": {"blush": 1.5, "liner": (.0013, .32), "under": .08, "lips": (.96, .8, .77),
                   "shaved": True, "freckles": .5},
    "halfling_f": {"blush": 1.7, "liner": (.0018, .5), "under": .12, "lips": (1.0, .7, .7), "freckles": .8},
}
# The dwarves are painted as the human and the elf are.
LOOKS["dwarf_m"], LOOKS["dwarf_f"] = LOOKS["human"], LOOKS["elf"]


def paint(pos, nor, hit, marks, name):
    """Paint the skin multipliers from landmarks. Returns float RGBA."""
    rgb = np.ones(pos.shape)
    p = pos
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    # Living skin: gentle mottling, warmer where blood is near the surface.
    rgb *= 1 + .035 * noise(p, 90, 1)[..., None]
    cheek = sum(np.exp(-(np.linalg.norm(p - c, axis=-1) / .022) ** 2) for c in marks["cheeks"])
    nose = np.exp(-(np.linalg.norm(p - marks["nose"], axis=-1) / .014) ** 2)
    look = LOOKS[name]
    ear = smooth(np.abs(x), marks["skull"], marks["skull"] + .012) * (z > marks.get("ear_floor", 1.55))
    warm = np.clip(.55 * cheek + .5 * nose + .35 * ear, 0, 1)[..., None]
    rgb *= 1 + warm * (np.array([.04, -.07, -.06]) * look["blush"])
    # Eye sockets and lid creases read as soft shadow at close range.
    for eye in marks["eyes"]:
        d = p - eye["centre"]
        socket = np.exp(-((d[..., 0] / .03) ** 2 + (d[..., 2] / .02) ** 2)) * (d[..., 1] > -.02)
        rgb *= 1 - .1 * socket[..., None]
        lid = dist_to_points(p, eye["upper"])
        lower = dist_to_points(p, eye["lower"])
        liner = np.exp(-(lid / look["liner"][0]) ** 2)
        rgb *= 1 - look["liner"][1] * liner[..., None]
        rgb *= 1 - look.get("under", .2) * np.exp(-(lower / .0015) ** 2)[..., None]
        crease = np.exp(-((lid - .007) / .003) ** 2) * (z > eye["centre"][2])
        rgb *= 1 - .1 * crease[..., None]
    # Lips: from the measured lip line, fuller below the parting.
    m = marks["mouth"]
    half = m["width"] / 2
    across = np.clip(1 - (np.abs(x - m["centre"][0]) / half) ** 2.2, 0, 1)
    dz = z - m["centre"][2]
    bow = 1
    if "line" in m:
        # The parting follows the mouth's own curve, and the upper lip dips in the middle.
        dz = z - (m["line"][0] + m["line"][1] * np.minimum(np.abs(x - m["centre"][0]), half) ** 2)
        bow = 1 - .2 * np.exp(-((x - m["centre"][0]) / (.09 * m["width"])) ** 2)
    upper = np.clip(1 - (dz / (m["upper"] * bow * (.35 + .65 * across))) ** 2, 0, 1) * (dz >= 0)
    lower = np.clip(1 - (dz / (m["lower"] * (.4 + .6 * across))) ** 2, 0, 1) * (dz < 0)
    lips = (smooth(upper + lower, 0, .35) * across ** .35 * (y > m["centre"][1] - .02))[..., None]
    tint = np.array(look["lips"])
    rgb = rgb * (1 - lips) + rgb * tint * lips
    parting = np.exp(-(dz / .0012) ** 2) * across ** .6 * (y > m["centre"][1] - .02)
    rgb *= 1 - .45 * parting[..., None]
    if "line" in m:
        # A soft light on the fullest part of the lower lip.
        full = np.exp(-((dz + .5 * m["lower"]) / (.3 * m["lower"])) ** 2) * across ** 2 * (y > m["centre"][1] - .02)
        rgb *= 1 + .07 * full[..., None]
    if look.get("freckles"):
        # Freckles scattered over the nose and cheeks, thickest on the bridge.
        r = np.random.default_rng(len(name) * 7 + 5)
        spots = np.zeros(x.shape)
        near = (y > marks["eye_y"] - .03) & hit
        for _ in range(110):
            fx, fz = r.normal(0, .03), marks["nose"][2] + .012 + r.normal(0, .011)
            size = r.uniform(.0007, .0013)
            d2 = (x[near] - fx) ** 2 + (z[near] - fz) ** 2
            spots[near] = np.maximum(spots[near], r.uniform(.5, 1) * np.exp(-d2 / size ** 2))
        rgb *= 1 - (look["freckles"] * .3 * spots)[..., None] * np.array([.6, 1, 1.2])
    # A shaved shadow along his jaw and upper lip.
    if look.get("shaved"):
        jaw = smooth(m["centre"][2] + .03 - z, 0, .02) * smooth(z, m["centre"][2] - .07, m["centre"][2] - .045)
        lip = np.exp(-((dz - .012) / .007) ** 2) * (np.abs(x) < half * 1.1)
        beard = np.clip(jaw * (y > marks["jaw_back"]) + lip, 0, 1) * (1 + .3 * noise(p, 900, 3))
        rgb *= 1 - .1 * np.clip(beard, 0, 1)[..., None] * np.array([1, 1, .8])
    # Darken the scalp so gaps between locks read as depth, not skin.
    if "scalp" in marks:
        rgb *= 1 - .15 * marks["scalp"](p)[..., None]
    # Knuckles and nails.
    if "knuckles" in marks:
        k = dist_to_points(p, marks["knuckles"])
        rgb *= 1 + np.exp(-(k / .007) ** 2)[..., None] * np.array([.03, -.05, -.04])
    out = np.concatenate([np.clip(rgb, 0, 1.2) / 1.2, np.ones(pos.shape[:-1] + (1,))], -1)
    out[~hit] = 0
    return out


IRIS = {"human": (.42, .29, .17), "elf": (.47, .55, .4), "halfling_m": (.36, .42, .2), "halfling_f": (.3, .42, .5),
        "dwarf_m": (.36, .51, .57), "dwarf_f": (.58, .34, .14)}


def paint_eye(size, rect, name):
    """Iris disc with V up: a coloured iris, dark limbal ring, pupil and a glint."""
    x0, y0, x1, y1 = rect
    w = int((x1 - x0) * size)
    rows, cols = np.mgrid[0:w, 0:w]
    g = np.stack([(cols + .5) / w * 2 - 1, 1 - (rows + .5) / w * 2], -1)
    r = np.linalg.norm(g, axis=-1)
    a = np.arctan2(g[..., 1], g[..., 0])
    iris_r, pupil_r = .47, .17
    sclera = np.array([.86, .83, .79]) * (1 - .3 * smooth(r, .6, 1.0))[..., None]
    streak = 1 + .2 * np.sin(a * 23) * np.sin(a * 7 + r * 9) + .12 * np.sin(r * 40)
    ring = .55 + .6 * smooth(r, pupil_r, iris_r * .8) - .35 * smooth(r, iris_r * .8, iris_r)
    iris = np.array(IRIS[name])[None, None] * (ring * streak)[..., None]
    rgba = np.ones((w, w, 4))
    rgba[..., :3] = sclera
    inside = r < iris_r
    rgba[inside, :3] = iris[inside]
    rgba[r < pupil_r, :3] = [.03, .025, .025]
    glint = np.linalg.norm(g - [-.16, .2], axis=-1) < .07
    rgba[glint, :3] = [1, 1, 1]
    return np.clip(rgba, 0, 1), (int(x0 * size), int((1 - y1) * size))


def dilate(img, hit, steps=6):
    """Bleed painted texels outward so mipmaps never sample black."""
    img = img.copy()
    hit = hit.copy()
    for _ in range(steps):
        grown = img.copy()
        new = hit.copy()
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            shifted = np.roll(np.roll(img, dy, 0), dx, 1)
            sh = np.roll(np.roll(hit, dy, 0), dx, 1)
            take = sh & ~new
            grown[take] = shifted[take]
            new |= take
        img, hit = grown, new
    return img, hit
