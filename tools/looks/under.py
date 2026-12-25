"""The plain body under the clothes (docs/clothing.md): bare skin and linen underwear, shown wherever a garment is off.

    python3 tools/makehuman.py <cache>                      # fetches and checks the CC0 anatomy, once
    python3 tools/looks/under.py <cache> human_m ...

One body for each figure, from MakeHuman's CC0 shape (tools/bodies.py): bent and stretched onto the figure's own bones,
with covered triangles masked at the seams. Head and hands stay the figure's own. Writes,
into game/art/painted: under/<body>.glb, _color.jpg, _relief.jpg, _look.png (green for skin, as the other looks), and
<body>_gear_parts.png, which garment each triangle of the clothed figure belongs to: 1 shirt, 2 trousers, 3 boots.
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
from scipy.spatial import cKDTree

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent)]
import bodies  # noqa: E402
from under_fit import SHAPES, fit, occlusion, sculpt  # noqa: E402
from face_cut import WIDE, colours  # noqa: E402
from lib import A, doc, pm  # noqa: E402

OUT = A / "under"
SIZE = 1024
LINEN = np.array([222, 205, 172.])
# neck: how high the neck is cut and how much higher at the back, where the face's own flares out for a wide collar.
# shape: CC0 source anatomy. skin: reference tone from game/painted.gd.
# top: linen chest band. feet: naturally barefoot even with boots equipped.
WHO = {
    "human_m": dict(shape="human", skin=(.599, .403, .284)),
    "human_f": dict(shape="elf", skin=(.567, .363, .243), top=True),
    "elf_m": dict(shape="human", skin=(.624, .421, .302)),
    "elf_f": dict(shape="elf", skin=(.685, .484, .386), top=True),
    "dwarf_m": dict(shape="human", skin=(.706, .459, .343)),
    "dwarf_f": dict(shape="elf", skin=(.643, .415, .298), top=True),
    "halfling_m": dict(shape="human", skin=(.665, .429, .276), feet=True),
    "halfling_f": dict(shape="elf", skin=(.623, .385, .248), top=True, feet=True),
    "zo_m": dict(shape="human", skin=(.542, .351, .224), neck=(1.555, .045)),
    "zo_f": dict(shape="elf", skin=(.584, .364, .227), top=True),
}
TALL = 1.573               # Everything is worked out at the Human man's size: how high his head begins.


def size(body):
    """How much bigger the figure is drawn while it is worked on."""
    from face_bodies import BODIES
    return TALL / BODIES[body]["rest"]["Head"][1]


def neck_of(body):
    from face_bodies import BODIES
    return [v * size(body) for v in BODIES[body]["neck"]]


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def rests(path):
    """Where every bone of a figure is at rest, in the game's space."""
    j, d, base = doc(path)
    skin = next(j["skins"][n["skin"]] for n in j["nodes"] if n.get("name") == "Outfit")
    a = j["accessors"][skin["inverseBindMatrices"]]
    v = j["bufferViews"][a["bufferView"]]
    m = np.frombuffer(bytes(d), "<f4", 16 * a["count"], base + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, 4, 4)
    return {j["nodes"][n]["name"]: np.linalg.inv(m[i].T.astype(float))[:3, 3] for i, n in enumerate(skin["joints"])}


def ring(tris, n):
    e = np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]])
    m = coo_matrix((np.ones(2 * len(e)), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), (n, n)).tocsr()
    m.data[:] = 1
    return m, np.maximum(np.asarray(m.sum(1)).ravel(), 1)[:, None]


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
    of = lambda *names: sum((weights * (joints == bones.index(n))).sum(1) for n in bones if n.startswith(names))[tris].mean(1)
    kind = np.where(own.max(1) > .5, own.argmax(1) + 1, 0)
    hand = of("Hand", "Index", "Middle", "Ring", "Little", "Thumb") > .55
    known = kind > 0
    # Across the seams of the picture by nearness; the waist is the shirt's.
    far, i = cKDTree(c[known]).query(c[~known], k=7)
    vote = kind[known][i]
    kind[~known] = [np.bincount(v, minlength=4).argmax() for v in vote]
    kind[hand] = 0
    foot = None
    if WHO[body].get("feet"):
        kind[kind == 3] = 2
        foot = (of("Boot", "Toe", "Shin") > .55) & (own.max(1) < .5)
        kind[foot] = 0
    return uv, tris, p * size(body), kind, hand, foot


def make(cache, body):
    spec = WHO[body]
    anatomy = bodies.build(cache, spec["shape"])
    names = bodies.BONES
    turn = lambda v: np.stack([v[..., 0], v[..., 2], -v[..., 1]], -1)          # its space to the game's
    p = turn(anatomy.points)
    w = anatomy.bone_weights
    old = {n: turn(np.asarray(v)) for n, v in anatomy.joints.items()}
    new = {n: v * size(body) for n, v in rests(A / (body + "_gear.glb")).items()}
    col = {n: i for i, n in enumerate(names)}
    source = p
    p, waist, crotch, band = fit(body, p, w, col, old, new, neck_of(body))
    # The skin's quads as triangles, without the head and the hands.
    tris, corner = [], []
    for f in anatomy.groups["body"]:
        _, ids, uvs = anatomy.faces[f]
        for k in range(1, len(ids) - 1):
            tris.append((ids[0], ids[k], ids[k + 1]))
            corner.append((uvs[0], uvs[k], uvs[k + 1]))
    tris, corner = np.array(tris), np.array(corner)
    head = w[:, col["Head"]][tris].mean(1)
    keep = head < .8
    tris, corner = tris[keep], corner[keep]
    if np.einsum("ij,ij->i", np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]]), p[tris].mean(1) - [0, p[tris].mean((0, 1))[1], 0]).mean() < 0:
        tris, corner = tris[:, ::-1], corner[:, ::-1]
    used, tris = np.unique(tris, return_inverse=True)
    tris = tris.reshape(-1, 3)
    p, w = p[used], w[used]
    near, many = ring(tris, len(p))
    # The shirt and boots mask triangles. Their volume should not shrink
    # skin that is only visible when they are removed.
    guv, gt, gp, kind, _hand, _foot = parts(body)
    ij = (guv[gt].mean(1) * WIDE).astype(int).clip(0, WIDE - 1)
    if _foot is not None:
        kind[_foot] = 2
    trunk = 1 - np.clip(sum(w[:, col[a + s]] for a in ("Arm", "Elbow", "Hand") for s in "LR"), 0, 1)
    # Relax the shoulder transition and soften the close-fitting linen
    # locally, keeping the waist, elbows and kneecaps intact.
    y = p[:, 1]
    smoothness = smooth(1.19, 1.4, y) * smooth(1.56, 1.49, y)
    linen = (y < waist) & (y > crotch) & (trunk > .5)
    if spec.get("top"):
        linen |= (y < band[1]) & (y > band[0]) & (trunk > .55)
    amount = np.maximum(.40 * smoothness, .44 * linen)
    for _ in range(8):
        p += amount[:, None] * (near @ p / many - p)
    p = ironed(p, tris, near, many, (p[:, 1] > 1.17) & (p[:, 1] < 1.54))
    detail = sculpt(body, p, source[used], w, col)
    # Give the linen some loft, with a flatter cut across the hips.
    p += normals(p, tris) * (.009 * linen)[:, None]
    # The wrists end on the figure's own hands, and the neck under the new face's (under.gd draws it to each face).
    p, tris, corner = cuffs(p, tris, corner, w, col, new, gp, gt, kind, _hand)
    boots = boot_openings(body, gp[gt[kind == 3]].mean(1), new) if _foot is None else []
    p, tris, corner = throat(body, p, tris, corner, new, boots)
    # End the lower body under the shirt and tuck the calf into
    # the boot. The trouser bit is active for every partially dressed body.
    c = p[tris].mean(1)
    is_arm = trunk[tris].mean(1) < .55
    bits = np.where((c[:, 1] > waist+.01) | is_arm, 1, 2)
    for side, (_, edge, _) in zip((-1, 1), boots):
        bits[(c[:, 0]*side > 0) & (c[:, 1] < edge*size(body)-.063)] = 4
    n = normals(p, tris)
    uv = np.array(anatomy.uvs)[corner]
    paint(body, spec, p, n, tris, uv, new, waist, crotch, trunk, band, detail)
    zones(body, uv, bits)
    k = size(body)
    write(OUT / (body + ".glb"), p / k, tris, uv, n, w, names, {b: v / k for b, v in new.items()})
    marks = np.zeros((WIDE, WIDE), np.uint8)
    marks[ij[:, 1], ij[:, 0]] = kind * 60
    marks = np.maximum(marks, 0)
    # A dot a little wide of its mark still counts.
    wide = cv2.dilate(marks, np.ones((3, 3), np.uint8))
    marks = np.where(marks > 0, marks, wide)
    cv2.imwrite(str(A / (body + "_gear_parts.png")), marks, [cv2.IMWRITE_PNG_COMPRESSION, 9])
    print("%s: %d triangles, %s" % (body, len(tris), {k: int((kind == k).sum()) for k in range(4)}))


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


def ironed(p, tris, near, many, where):
    """Smooths out what is still folded over: wherever the skin faces away from the skin round it."""
    for _ in range(40):
        n = normals(p, tris)
        wide = n
        for _ in range(6):
            wide = near @ wide / many + wide * .5
        wide /= np.maximum(np.linalg.norm(wide, axis=1), 1e-9)[:, None]
        bad = (np.einsum("ij,ij->i", n, wide) < .75) & where
        flat = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]])
        bad[tris[(np.einsum("ij,ij->i", flat, wide[tris[:, 0]]) < 0) & where[tris].all(1)]] = True
        if not bad.any():
            break
        for _ in range(3):
            bad = (near @ bad > 0) | bad
        p = np.where((bad & where)[:, None], p + .4 * ((near @ p) / many - p), p)
    return p


def cuffs(p, tris, corner, w, col, new, gp, gt, kind, hand):
    """End each forearm on a section through its own animated hand.
    Leave a short overlap so the wrist stays closed when the hand bends."""
    for s in "LR":
        at, axis = new["Hand" + s], new["Hand" + s] - new["Elbow" + s]
        axis = axis / np.linalg.norm(axis)
        side = np.array([0, 0, 1.])
        mine = hand & (np.sign(gp[gt].mean(1)[:, 0]) == np.sign(at[0]))
        along, turn, reach, _ = around(thick(gp, gt[mine]), at, axis, side)
        # The narrowest place of its own wrist.
        steps = np.arange(-.02, .05, .004)
        size_ = [ringed(turn[k], reach[k]).mean() if (k := abs(along - x) < .004).sum() > 40 else 9 for x in steps]
        cut = steps[int(np.argmin(size_))]
        print("  %s %.3f %.3f" % ("Hand" + s, cut, min(size_)))
        k = abs(along - cut - .007) < .009
        goal = ringed(turn[k], reach[k], part=92)
        c, *_ = around(gp[gt].mean(1), at, axis, side)
        kind[mine & (c < cut)] = 1
        limb = w[:, col["Hand" + s]] + w[:, col["Elbow" + s]] > .5
        along, turn, reach, out = around(p, at, axis, side)
        over = limb & (along > cut + .014)
        # The last corners that hold a piece this side of the cut come back to it.
        keep = ~over[tris].all(1)
        tris, corner = tris[keep], corner[keep]
        p = np.where(over[:, None], p - axis * (along - cut - .014)[:, None], p)
        along, turn, reach, out = around(p, at, axis, side)
        shift = (read(goal, turn) - reach) * smooth(-.10, .0, along - cut) * limb
        p = p + out / np.maximum(reach, 1e-6)[:, None] * shift[:, None]
    return p, tris, corner


def boot_openings(body, boot, new):
    """Centre of each leather cuff. The shin pivots can be off-centre."""
    result = []
    for side in (-1, 1):
        leg = boot[(boot[:, 0]*side > 0) & (boot[:, 1] < new["ShinL"][1]+.05)]
        edge = np.percentile(leg[:, 1], 98)
        lip = leg[leg[:, 1] > edge-.05]
        x, _, z = np.percentile(lip, [3, 97], axis=0).mean(0)
        result.append((np.array([x, edge, z])/size(body)).tolist())
    return result


def throat(body, p, tris, corner, new, boots):
    """The neck cut off along a slope that all five faces reach down to, with how far it has to be let out all round to
    close on each of them."""
    from gear_mend import necks
    x, z, wide = neck_of(body)
    at, up, side = np.array([x, 0, z]), np.array([0, 1., 0]), np.array([0, 0, -1.])
    heads = [around(q * size(body), at, up, side) for _, q, _ in necks(body)]
    mids = np.arange(24) * 15. - 180
    rim = np.full(24, -9.)
    for along, turn, reach, _ in heads:
        for i, a in enumerate(mids):
            k = (abs((turn - a + 180) % 360 - 180) < 15) & (reach < wide * 1.5)
            rim[i] = max(rim[i], along[k].min() + .014)
    best = None
    for slope in (.015, .03):
        h = max((rim + slope * np.cos(np.radians(mids))).max(), new["Head"][1] - .034 * new["Head"][1] / 1.55)
        if best is None or h < best[0] - .002:
            best = h, slope
    best = WHO[body].get("neck", best)
    level, slope = best
    line = lambda turn: level - slope * np.cos(np.radians(turn))
    print("  neck %.3f, slope %.2f" % best)
    along, turn, reach, out = around(p, at, up, side)
    over = (along > line(turn)) & (reach < wide * 2.2)
    keep = ~over[tris].all(1) & ~(p[tris].mean(1)[:, 1] > level + .06)
    tris, corner = tris[keep], corner[keep]
    p[:, 1] = np.where(over, line(turn), p[:, 1])
    k = np.isin(np.arange(len(p)), tris) & (reach < wide * 2.2) & (p[:, 1] > line(turn) - .012)
    own = ringed(turn[k], reach[k], top=False)
    # Several rows of vertices can land on the cut. Make one smooth
    # opening for all of them instead of leaving a horizontal lip under
    # the jaw. The individual face offsets below still select the fit.
    own = ndimage.gaussian_filter1d(np.clip(own, wide*.76, wide*1.14), 1.15, mode="wrap")
    blend = smooth(-.066, -.003, p[:, 1] - line(turn)) * smooth(wide*2.25, wide*1.65, reach)
    p += out / np.maximum(reach, .0001)[:, None] * ((read(own, turn)-reach)*blend)[:, None]
    shifts, reaches = [], []
    for along, a, r, _ in heads:
        k = (along < line(a) + .002) & (along > line(a) - .016) & (r < wide * 1.35)
        reaches.append(np.round(ringed(a[k], r[k], part=60) / size(body), 4).tolist())
        shifts.append(np.round((ringed(a[k], r[k], part=60) + .0008 - own) / size(body), 4).tolist())
    OUT.mkdir(exist_ok=True)
    k = size(body)
    # The face assets use the painted rig pivot, the underbody uses the
    # clothing pivot. At the seam they must coincide after skinning.
    from face_bodies import BODIES
    offset = new["Head"]/k - BODIES[body]["rest"]["Head"]
    seams = {"x": round(x / k, 4), "z": round(z / k, 4), "wide": round(wide / k, 4),
             "level": round(level / k, 4), "slope": round(slope / k, 4), "size": round(1 / k, 4),
             "faces": shifts, "reach": reaches, "hip": round(SHAPES[body].fork / k, 4),
             "boots": np.round(boots, 4).tolist(), "offset": offset[1:].round(5).tolist()}
    (OUT / (body + ".json")).write_text(json.dumps(seams, separators=(",", ":")) + "\n")
    return p, tris, corner


def zones(body, uv, bits):
    """One dot for every triangle: which garments have to be on, all of them, to hide it (1 shirt, 2 trousers, 4 boots)."""
    at = ((uv.mean(1) * [1, -1] + [0, 1]) * WIDE).astype(int).clip(0, WIDE - 1)
    marks = np.zeros((WIDE, WIDE), np.uint8)
    marks[at[:, 1], at[:, 0]] = bits * 30
    wide = cv2.dilate(marks, np.ones((3, 3), np.uint8))
    cv2.imwrite(str(OUT / (body + "_zones.png")), np.where(marks > 0, marks, wide), [cv2.IMWRITE_PNG_COMPRESSION, 9])


def shade(body, at):
    """The faces were painted with their light on: the neck takes the same up to where it meets them."""
    from face_glb import surfaces
    d = json.loads((OUT / (body + ".json")).read_text())
    d.update({k: d[k] * size(body) for k in ("x", "z", "wide", "level", "slope")})
    known = json.loads((A / "faces" / (body + ".json")).read_text())
    c, up, side = np.array([d["x"], 0, d["z"]]), np.array([0, 1., 0]), np.array([0, 0, -1.])
    line = lambda turn: d["level"] - d["slope"] * np.cos(np.radians(turn))
    all_ = []
    for f in range(1, 6):
        p, t, *rest = surfaces(A / "faces" / ("%s_%d.glb" % (body, f)))[0]
        uv = next(x for x in rest if getattr(x, "ndim", 0) == 2 and x.shape[1] == 2)
        im = cv2.imread(str(A / "faces" / ("%s_%d_color.jpg" % (body, f)))).mean(-1)
        q, u = thick(p * size(body), t), np.einsum("kc,tcu->tku", np.random.default_rng(0).dirichlet((1, 1, 1), 20), uv[t]).reshape(-1, 2)
        along, turn, reach, _ = around(q, c, up, side)
        k = (abs(along - line(turn)) < .012) & (reach < d["wide"] * 1.6)
        v = im[(u[k, 1] * im.shape[0]).astype(int) % im.shape[0], (u[k, 0] * im.shape[1]).astype(int) % im.shape[1]]
        all_.append(ringed(turn[k], v, top=False) / (np.mean(known[str(f)]["skin"]) * 255))
    ratio = ndimage.gaussian_filter1d(np.mean(all_, 0), 1, mode="wrap")
    along, turn, reach, _ = around(at.reshape(-1, 3), c, up, side)
    k = smooth(-.10, -.005, along - line(turn)) * smooth(d["wide"] * 2.6, d["wide"] * 1.5, reach)
    return (1 + (read(ratio, turn) - 1) * k).reshape(at.shape[:2])


def paint(body, spec, p, n, tris, uv, rest, waist, crotch, trunk, band, detail):
    t = len(tris)
    pm.SIZE = SIZE
    flat = uv.reshape(-1, 2) * [1, -1] + [0, 1]
    ao = occlusion(p, n, tris)
    values = np.column_stack([p, n, trunk, np.ones(len(p)), ao, detail])[tris].reshape(-1, 10)
    m = pm.spread(flat, np.arange(3 * t).reshape(-1, 3), values)
    on = m[..., 7] > 0
    near = ndimage.distance_transform_edt(~on, return_distances=False, return_indices=True)
    m = m[near[0], near[1]]
    at, way, body_ = m[..., :3], m[..., 3:6], m[..., 6]
    r = np.random.default_rng(3)
    noise = lambda s: (lambda a: a / a.std())(ndimage.gaussian_filter(r.normal(0, 1, (SIZE, SIZE)), s, mode="wrap"))
    # How hollow or full the form is there: darker in the hollows, lighter on what stands out.
    adj, many = ring(tris, len(p))
    lap = np.einsum("ij,ij->i", (adj @ p) / many - p, n)
    for _ in range(3):
        lap = (adj @ lap[:, None] / many)[:, 0]
    full = pm.spread(flat, np.arange(3 * t).reshape(-1, 3), np.column_stack([lap[tris].reshape(-1), np.ones(3 * t)]))[..., 0][near[0], near[1]]
    full = np.clip(full / np.percentile(np.abs(full), 95), -1.4, 1.4)
    tone = np.array(spec["skin"])[None, None] * 255
    y = at[..., 1]
    # Warm reflected light on the upward planes, cool shadow in hollows.
    relief = np.clip(m[..., 9]*6, -.15, .11)
    shade_ = np.clip(way[..., 1], -1, 1)
    belly = np.exp(-((y-waist-.060)/.008)**2 - (at[..., 0]/.011)**2)
    belly *= smooth(-.05, -.10, at[..., 2]) * body_
    light = .955 - .135 * full + .013 * noise(14) + .012 * noise(1) + .12 * shade_
    light += relief - .41 * m[..., 8] - .39 * belly
    light -= .06 * np.exp(-((y-waist-.006)/.007)**2) * body_
    skin = tone * light[..., None] * shade(body, at)[..., None]
    # The arms take the colour of the figure's own hands on the way down to them.
    guv, gt, _gp, _kind, held, _ = parts(body)
    im = cv2.imread(str(A / (body + "_gear_color.jpg")))[..., ::-1]
    u = guv[gt[held]].mean(1)
    palm = np.median(im[(u[:, 1] * im.shape[0]).astype(int) % im.shape[0], (u[:, 0] * im.shape[1]).astype(int) % im.shape[1]], 0)
    print("  hands", palm.round(), "skin", tone.ravel().round())
    down = np.zeros((SIZE, SIZE))
    for s in "LR":
        axis = rest["Hand" + s] - rest["Elbow" + s]
        far = (at - rest["Elbow" + s]) @ axis / (axis @ axis)
        down = np.maximum(down, smooth(.3, 1, far) * (body_ < .5) * (np.sign(at[..., 0]) == np.sign(axis[0] + rest["Elbow" + s][0])))
    if spec.get("feet"):
        down = np.maximum(down, smooth(rest["ShinL"][1] * .8 + rest["BootL"][1] * .2, rest["BootL"][1], at[..., 1]))
    skin = skin * (1 + down[..., None] * (palm / tone - 1))
    # Warmer where blood is near: knees, elbows, toes and heels.
    warm = np.zeros((SIZE, SIZE))
    for bone, wide in (("ShinL", .06), ("ShinR", .06), ("ElbowL", .05), ("ElbowR", .05)):
        warm = np.maximum(warm, np.exp(-(np.linalg.norm(at - rest[bone], axis=-1) / wide) ** 2))
    warm = np.maximum(warm, smooth(.05, .0, at[..., 1]) * .9)
    skin = skin * (1 - warm[..., None] * [.0, .10, .13])
    # Linen with a hem, creases at the hips and its own weave.
    y = at[..., 1]
    cloth = smooth(waist + .002, waist - .002, y) * smooth(crotch - .001, crotch + .001, y) * (body_ > .5)
    hem = np.maximum(np.exp(-((y - waist + .010) / .005) ** 2), np.exp(-((y - crotch - .008) / .004) ** 2))
    if spec.get("top"):
        a, b = band
        cloth = np.maximum(cloth, smooth(a - .001, a + .001, y) * smooth(b + .001, b - .001, y) * (body_ > .55))
        hem = np.maximum(hem, np.maximum(np.exp(-((y - a - .007) / .004) ** 2), np.exp(-((y - b + .007) / .004) ** 2)))
    turn = np.arctan2(at[..., 0], -at[..., 2])
    folds = np.sin(turn * 17 + 3 * np.sin(y * 40)) * .5 + np.sin(turn * 29 + y * 60) * .3
    weave = noise(.8) * .02
    # A folded, stitched waistband and leg hems, shaded like the skin.
    seam = np.exp(-((y-waist+.031)/.0035)**2)*smooth(crotch, waist-.055, y)
    seam += np.exp(-((y-crotch-.019)/.003)**2)*smooth(waist, crotch+.04, y)
    wool = LINEN * (.92 - .095*full - .23*hem - .17*seam + .036*folds + weave
                     + .024*noise(6) + .10*shade_ - .42*m[..., 8])[..., None]
    out = skin * (1 - cloth[..., None]) + wool * cloth[..., None]
    OUT.mkdir(exist_ok=True)
    cv2.imwrite(str(OUT / (body + "_color.jpg")), out.clip(0, 255)[..., ::-1].astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 90])
    look = np.zeros((SIZE, SIZE, 3), np.uint8)
    look[..., 1] = (255 * (1 - cloth)).astype(np.uint8)
    # Where trousers go when nothing else hides their top and their ends: from the waist to above the ankle.
    end = rest["BootL"][1] + (.48 if spec.get("feet") else .10) * (rest["ShinL"][1] - rest["BootL"][1])
    hose = smooth(waist + .012, waist + .010, y) * smooth(end - .001, end + .001, y) * (body_ > .5)
    drawn = np.sin(y * 90 + 2.5 * np.sin(turn * 3) + noise(20)) * smooth(.20, .0, np.abs(y - rest["ShinL"][1])) + .5 * np.sin(turn * 9 + y * 30)
    band = np.exp(-((y - waist + .004) / .012) ** 2) + np.exp(-((y - end - .008) / .005) ** 2)
    cv2.imwrite(str(OUT / (body + "_dye.png")), (255 * hose * np.clip(.86 + .10 * drawn - .30 * band, .5, 1)).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])
    cv2.imwrite(str(OUT / (body + "_look.png")), look, [cv2.IMWRITE_PNG_COMPRESSION, 9])
    high = cloth * (folds*.72 - hem*.9 - seam*.45) + (1 - cloth) * (noise(1.2)*.09 - belly*1.4)
    gx, gy = cv2.Sobel(high, cv2.CV_64F, 1, 0) / 8, cv2.Sobel(high, cv2.CV_64F, 0, 1) / 8
    v = np.stack([-gx, gy, np.ones_like(gx)], -1)
    v /= np.linalg.norm(v, axis=-1, keepdims=True)
    cv2.imwrite(str(OUT / (body + "_relief.jpg")), ((v * .5 + .5) * 255)[..., ::-1].astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 88])


def write(path, p, tris, uv, n, w, names, rest):
    """One skinned piece, its bones named as the figure's are."""
    corner = np.c_[tris.reshape(-1, 1), np.round(uv.reshape(-1, 2), 5)]
    _, first, index = np.unique(corner, axis=0, return_index=True, return_inverse=True)
    index = index.reshape(-1)
    v = tris.reshape(-1)[first]
    order = np.argsort(-w, 1)[:, :4]
    held = np.take_along_axis(w, order, 1)
    held /= held.sum(1, keepdims=True)
    data = [("POSITION", p[v].astype("<f4"), "VEC3", 5126), ("NORMAL", n[v].astype("<f4"), "VEC3", 5126),
            ("TEXCOORD_0", (uv.reshape(-1, 2)[first] * [1, -1] + [0, 1]).astype("<f4"), "VEC2", 5126),
            ("JOINTS_0", order[v].astype(np.uint8), "VEC4", 5121), ("WEIGHTS_0", held[v].astype("<f4"), "VEC4", 5126)]
    blob, views, acc, at = b"", [], [], {}

    def put(a, kind, comp, target=None):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(a.tobytes()), **({"target": target} if target else {})})
        blob += a.tobytes()
        acc.append({"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": kind,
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
        list(pool.map(make, [cache] * len(who or WHO), who or WHO))
