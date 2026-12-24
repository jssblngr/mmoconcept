"""Builds a new Fen head: shape, light, colour, then the small game model.

    FEN_CACHE=<scratch folder> python3 tools/looks/fen_build.py fen_f_1            # about a minute and a half
    ... fen_build.py fen_f_1 form look                                             # only a quick picture, look.png

Steps: "form" shapes the shared head into this person and sets it in the body's collar; "light" lights it in Blender;
"paint" makes the game's colour and look pictures; "game" writes the model and what is known of the face. Before the first:
fen_form.py, fen_layout.py, fen_fur.py and fen_coats.py, once each. See docs/art/looks/faces.
"""
import json
import sys
import time
from pathlib import Path

import cv2
import numpy as np
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

import fen_coats as C
import fen_form as A
import fen_fur as G
import fen_layout as L
from face_bodies import BODIES, measured
from face_field import noise, step
from fen_people import PEOPLE
from fen_shape import frame, shaped

T0 = time.time()
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "game/art/painted/faces"
PAGE = 1024
FULL = 4620                                                 # triangles a head, with eyes, whiskers and loose hair
LID = 14
EYE_HALF_CM = 1.80                                          # half of an eye's patch of the picture
LISTS = json.loads((ROOT / "game/data/guises.json").read_text())


def say(*a):
    print("%5.1fs" % (time.time() - T0), *a, flush=True)


def body_of(name):
    return name.rsplit("_", 1)[0]


def ink(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def coat_of(name):
    """The three colours it comes in: markings, coat, pale parts; and its eyes."""
    coat, _, mark, eyes = PEOPLE[name]["comes"]
    if PEOPLE[name]["own"]:
        return tuple(np.array(q) for q in PEOPLE[name]["own"])
    a, b, c = next(q[1:] for q in LISTS["coats"] if q[0] == coat)
    if mark:
        a = next(q[1] for q in LISTS["markings"] if q[0] == mark)
    return ink(a), ink(b), ink(c), ink(next(q[1] for q in LISTS["eyes"] if q[0] == eyes))


# ---- shape -----------------------------------------------------------------------------------------------------------
def eared(p, t, label):
    """How much each place belongs to an ear: 1 on it, fading into the skull round its root."""
    on = np.zeros(len(p))
    on[np.unique(t[np.isin(label, (1, 2, 3, 4))])] = 1
    d = cKDTree(p[on > 0]).query(p, distance_upper_bound=1.6, workers=-1)[0].clip(0, 1.6)
    _, at, _, _ = A.sheet(p)
    return np.where(on > 0, .55 + .45 * step(at, -.12, .10), .55 * step(d, 1.5, 0))


def ball(rings=16, spokes=40, wide=74):
    """The front of an eyeball: its places on the shared head's left eye, and where they lie in its patch (-1 to 1)."""
    v, f = [(0, 0, 1.)], []
    for i in range(1, rings + 1):
        a = np.radians(wide) * i / rings
        for j in range(spokes):
            b = 2 * np.pi * j / spokes
            v.append((np.sin(a) * np.cos(b), np.sin(a) * np.sin(b), np.cos(a)))
    for j in range(spokes):
        f.append((0, 1 + j, 1 + (j + 1) % spokes))
        for i in range(rings - 1):
            a, b = 1 + i * spokes + j, 1 + i * spokes + (j + 1) % spokes
            f += [(a, a + spokes, b + spokes), (a, b + spokes, b)]
    v = np.array(v) * A.EYE_R
    # Seen from in front, squeezed in at the rim so that all of it stays inside its patch.
    r = np.hypot(v[:, 0], v[:, 1])
    way = v[:, :2] / np.maximum(r, 1e-9)[:, None]
    flat = way * (EYE_HALF_CM * .97 * np.tanh(r / EYE_HALF_CM / .97 * 1.0) / np.tanh(1.) * .98)[:, None] / EYE_HALF_CM
    return v + A.EYE, flat.clip(-.99, .99), np.array(f)


def person(name, c, ear, normal):
    return shaped(c, ear, normal, PEOPLE[name]["shape"])


def form(name):
    c, t, uv, label = L.load()
    ear = eared(c, t, label)
    n = A.normals(c, t)
    # The eyeballs go through the same moves, so that the lids stay close on them.
    eb, _, ef = ball()
    eyes = np.concatenate([eb, eb * [-1, 1, 1]])
    p = person(name, np.r_[c, eyes], np.r_[ear, np.zeros(len(eyes))], np.r_[n, eyes * 0])
    p, eyes = p[:len(c)], p[len(c):]
    p = collared(name, p, c)
    d = A.CACHE / name
    d.mkdir(exist_ok=True)
    np.savez(d / "form.npz", p=p, eyes=eyes, eyefaces=ef, ear=ear)
    say("shaped")


def to_game(name, p):
    """From centimetres about the eyes to the figure's own metres; it faces -z."""
    return np.array(BODIES[body_of(name)]["origin"]) + p * .01 * [-1, 1, -1]


def from_game(name, g):
    return (g - np.array(BODIES[body_of(name)]["origin"])) * 100 * [-1, 1, -1]


def collared(name, p, c):
    """The neck brought inside its body's collar, and out over the open throat."""
    from scipy.ndimage import map_coordinates
    body = BODIES[body_of(name)]
    x, z, _ = body["neck"]
    kept = measured(body_of(name))
    room, low = gaussian_filter(kept["collar"], .8, mode=("nearest", "wrap")), float(kept["collar_low"])
    g = to_game(name, p)
    under = step(c[:, 1], -8.8, -13.2) * (c[:, 2] < -3.0)
    d = g[:, [0, 2]] - [x, z]
    # Over the collar's middle by the time it is inside.
    ring = np.abs(c[:, 1] + 14) < .5
    off = d[ring].mean(0)
    g[:, [0, 2]] -= off * under[:, None]
    d = g[:, [0, 2]] - [x, z]
    r = np.hypot(*d.T)
    turn = np.degrees(np.arctan2(d[:, 0], -d[:, 1]))
    front = 1 - step(np.abs(turn), 35, 105)
    want = r + (np.maximum(np.interp(g[:, 1], *body["throat"]), r) - r) * front
    lim = map_coordinates(room, [(g[:, 1] - low) / .003 - .5, (turn + 180) / 5 - .5], order=1, mode="grid-wrap") - .0035 + .0020 * front
    lim = np.where(g[:, 1] > low + .308, .2, lim)
    soft = .006
    new = np.where(want > lim - soft, lim - soft * np.exp(-np.clip(want - lim + soft, 0, None) / soft), want)
    k = 1 + (new / np.maximum(r, 1e-6) - 1) * under
    say("neck moved %.1f mm across, %.1f back, drawn in by up to %.1f mm" % (off[0] * 1000, off[1] * 1000, ((want - new) * under).max() * 1000))
    g[:, [0, 2]] = [x, z] + d * k[:, None]
    return from_game(name, g)


# ---- light -----------------------------------------------------------------------------------------------------------
def solid(bpy, name, v, f, uv=None):
    m = bpy.data.meshes.new(name)
    m.vertices.add(len(v))
    m.vertices.foreach_set("co", (v * .01).astype(np.float32).ravel())
    m.loops.add(len(f) * 3)
    m.loops.foreach_set("vertex_index", f.astype(np.int32).ravel())
    m.polygons.add(len(f))
    m.polygons.foreach_set("loop_start", np.arange(len(f), dtype=np.int32) * 3)
    m.update()
    if uv is not None:
        m.uv_layers.new(name="UVMap").data.foreach_set("uv", uv.astype(np.float32).ravel())
    m.polygons.foreach_set("use_smooth", np.ones(len(f), bool))
    o = bpy.data.objects.new(name, m)
    bpy.context.scene.collection.objects.link(o)
    return o


def matt(bpy, o, colour):
    a = bpy.data.materials.new(o.name)
    a.use_nodes = True
    b = a.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*colour, 1)
    b.inputs["Roughness"].default_value = 1
    b.inputs["Specular IOR Level"].default_value = 0
    o.data.materials.append(a)
    return a


def light(name, samples=24):
    """How much light each place of a grey head would get, from the same upper side as all the painted people."""
    import bpy
    import face_build as B
    s = B.studio(samples)
    z = np.load(A.CACHE / name / "form.npz")
    _, t, uv, _ = L.load()
    o = solid(bpy, "head", z["p"], t, uv)
    m = matt(bpy, o, (.5, .5, .5))
    e = solid(bpy, "eyes", z["eyes"], np.r_[z["eyefaces"], z["eyefaces"][:, ::-1] + len(z["eyes"]) // 2])
    matt(bpy, e, (.05, .05, .05))
    nodes, links = m.node_tree.nodes, m.node_tree.links
    height = np.load(A.CACHE / "groom.npz")["height"]
    cv2.imwrite(str(A.CACHE / name / "height.png"), (np.clip(height / 1.5, 0, 1) * 65535).astype(np.uint16))
    h = nodes.new("ShaderNodeTexImage")
    h.image = bpy.data.images.load(str(A.CACHE / name / "height.png"))
    h.image.colorspace_settings.name = "Non-Color"
    bump = nodes.new("ShaderNodeBump")
    bump.inputs["Distance"].default_value = .0007
    bump.inputs["Strength"].default_value = .5
    links.new(h.outputs[0], bump.inputs["Height"])
    links.new(bump.outputs[0], nodes["Principled BSDF"].inputs["Normal"])
    s.cycles.use_denoising = False
    s.render.bake.margin = 0
    img = bpy.data.images.new("lit", PAGE, PAGE, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    n = nodes.new("ShaderNodeTexImage")
    n.image = img
    nodes.active = n
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, margin=0)
    got = np.zeros(PAGE * PAGE * 4, np.float32)
    img.pixels.foreach_get(got)
    np.save(A.CACHE / name / "lit.npy", got.reshape(PAGE, PAGE, 4)[::-1, :, :3].mean(2))
    say("lit")


# ---- colour ----------------------------------------------------------------------------------------------------------
def eye_picture(name, n):
    """One eye seen from in front, unlit but for what makes it wet: its colours, how much of it is iris, and its glints."""
    who = PEOPLE[name]
    y, x = np.mgrid[0:n, 0:n]
    x, y = ((x + .5) / n * 2 - 1) * EYE_HALF_CM - who["gaze"][0], (1 - (y + .5) / n * 2) * EYE_HALF_CM - who["gaze"][1]
    r, a = np.hypot(x, y), np.arctan2(y, x)
    R = who["iris"]
    t = r / R
    flat = lambda q: q.reshape(-1, 3)
    ray = noise(flat(np.stack([np.cos(a) * 3.4, np.sin(a) * 3.4, t * .5], -1)), .30, 12, 3).reshape(n, n)
    fleck = noise(flat(np.stack([x, y, x * 0], -1)), .22, 5, 2).reshape(n, n)
    # A cat's iris: pale and clear about the pupil, deeper outward, with a dark ring at its edge.
    tone = 1.12 - .50 * step(t, .45, .95) + .20 * ray + .07 * fleck
    tone *= 1 - .62 * step(t, .82, 1.02)
    tone *= .80 + .40 * step(-y - .3 * x, -.9, .8)                             # light gathers opposite the window it reflects
    colour = coat_of(name)[3]
    colour = colour + (np.array([.62, .66, .66]) - colour) * .28 * who["age"]                  # old eyes are a little clouded
    iris = colour[None, None] * tone[..., None]
    pw, ph = who["pupil"]
    pupil = 1 - step(np.hypot(x / pw, y / ph), .90, 1.08)
    on = (1 - step(t, .97, 1.05)) * (1 - pupil)
    ground = np.array([.25, .17, .11]) * (1 - .45 * step(t, 1.0, 1.7))[..., None]
    pic = ground * (1 - (1 - step(t, .97, 1.05))[..., None]) + iris * (1 - step(t, .97, 1.05))[..., None]
    pic = pic * (1 - pupil)[..., None] + np.array([.018, .014, .014]) * pupil[..., None]
    shade = 1 - .62 * step(y + .10 * x, .30 - who["lid"], .85 - who["lid"])              # the upper lid's shadow
    pic = pic * shade[..., None]
    glint = np.exp(-(((x + .30) / .135) ** 2 + ((y - .34 + who["lid"] * .8) / .155) ** 2) ** 2)
    soft = .30 * np.exp(-(((x - .36) / .20) ** 2 + ((y + .44) / .10) ** 2))
    wet = .22 * np.exp(-((y + .80 - .10 * x * x) / .05) ** 2) * (np.abs(x) < 1.2)
    for w, col in ((glint * .96, (1, .98, .93)), (soft, (.85, .84, .76)), (wet, (.9, .82, .76))):
        pic = pic + (np.array(col) - pic) * w[..., None]
        on = on * (1 - np.clip(w * 1.3, 0, 1))
    return np.clip(pic, 0, 1), np.clip(on, 0, 1)


def small_(a, how=cv2.INTER_AREA):
    return cv2.resize(a.astype(np.float32), (PAGE, PAGE), interpolation=how)


def on_eyes():
    y, x = np.mgrid[0:PAGE, 0:PAGE]
    u, v = (x + .5) / PAGE, 1 - (y + .5) / PAGE
    return np.any([(np.abs(u - a) < L.EYE_HALF) & (np.abs(v - b) < L.EYE_HALF) for a, b in L.EYES_AT], 0)


def paint(name):
    who = PEOPLE[name]
    c, t, uv, label = L.load()
    d = G.Dots(t, uv, PAGE)
    q, lab = d.of(c), label[d.tri[d.hit]]
    groom = np.load(A.CACHE / "groom.npz")
    hair = small_(groom["bright"])
    k = C.Skin(q, lab, body_of(name) == "fen_m")
    ear_in = k.inside
    # What is bare: nose, lids, lips; and some skin shows through the thin hair inside the ears.
    nose, (rim, out), lip = G.leather(q), G.rim(q), G.lip(q)
    rim = np.maximum(rim, step(k.liner, .75, 1.0) * step(out, .30, .14) * ~k.ear)
    hollow = ear_in * np.exp(-((k.s - .18) / .52) ** 2 - ((k.at - .34) / .30) ** 2)
    fur = (1 - nose) * (1 - .92 * rim) * (1 - .85 * lip) * (1 - .62 * hollow)
    fur_ = d.picture(fur.astype(np.float32))
    # Hair beside its neighbours: its own middle taken out, so that a head is no brighter than the hands.
    mean = cv2.GaussianBlur(d.picture((k.c[:, 0] * 0 + 1).astype(np.float32), False), (0, 0), 24)
    about = cv2.GaussianBlur(np.where(d.hit, hair, 0), (0, 0), 24) / np.maximum(mean, .02)
    grain = hair / np.maximum(about, .2)
    grain = 1 + (cv2.GaussianBlur(grain, (0, 0), .55) - 1) * .95
    grain = 1 + (grain - 1) * (1 - .40 * d.picture(np.maximum(k.under, .6 * k.muzzle).astype(np.float32)))                # soft at the throat
    # The light on the head's own shape, softened, so that brow and muzzle stand out in any coat.
    lit = np.load(A.CACHE / name / "lit.npy")
    lit = lit[d._near[0], d._near[1]].astype(np.float32)
    lit = .45 * cv2.bilateralFilter(lit, 7, .05, 2) + .55 * cv2.GaussianBlur(lit, (0, 0), 4)
    face = (q[:, 2] > -5) & (lab == 0) & (nose < .1)
    where = d.picture(face.astype(np.float32), False) > .5
    shade = np.clip(lit / np.median(lit[where]), .12, 2.2) ** (.52 + .22 * who["age"])                                  # an old face is all folds
    # Under the chin the throat lies in shadow, which pale fur would not show by itself.
    under = d.picture(k.under.astype(np.float32))
    deep = d.picture((k.under * step(q[:, 1], -13.5, -9.0) * step(q[:, 2], -9.5, -5.0)).astype(np.float32))
    shade = np.clip(shade * who["light"] * (1 - .10 * under) * (1 - .24 * deep), .50, 1.32)
    mark, coat, pale, eyes = coat_of(name)
    tone = small_(np.load(A.CACHE / ("coats_%s.npz" % body_of(name)))[who["comes"][1]] / 255.)
    # Pale fur has not much room left above it: there the light stops short, so that its hairs still show.
    lum_ = lambda v: float(np.dot(v, [.299, .587, .114]))
    fair = step(np.where(tone < .5, lum_(mark) + (lum_(coat) - lum_(mark)) * tone * 2, lum_(coat) + (lum_(pale) - lum_(coat)) * (tone * 2 - 1)), .55, .85)
    cap = 1.22 - .20 * np.maximum(fair, d.picture(np.maximum(k.muzzle, k.under).astype(np.float32)))
    shade = np.where(shade > cap - .15, cap - .15 + .15 * np.tanh((shade - cap + .15) / .15), shade)
    whole = grain * shade
    whole = np.where(whole > 1.08, 1.08 + (whole - 1.08) * .55, whole)
    tone = tone[..., None]
    if who["own"]:
        # As in the painting the coat is not one colour: more gold here, more grey there.
        turn_ = d.picture((.6 * noise(q, 3.2, 41, 2) + .5 * step(q[:, 1], -6, 3) - .25).astype(np.float32))[..., None]
        coat = coat * (1 + turn_ * np.array([.07, .0, -.16]))
    ramp = np.where(tone < .5, mark + (coat - mark) * tone * 2, coat + (pale - coat) * (tone * 2 - 1))
    # The bare parts, each in its own colour under the same light.
    skin = np.zeros((len(q), 3)) + np.array(who["inner"]) * (.62 + .38 * (1 - hollow))[:, None]
    lum = 1 + .10 * noise(q, .5, 3, 2) + .12 * noise(q, .12, 4, 2)
    skin *= lum[:, None]
    dark = np.array([[.085, .060, .050]])
    dark = dark + np.array([.075, .040, .030]) * step(out, -.05, -.30)[:, None]                 # within the corner of the eye it is flesh
    skin = skin + (dark * (1 + .3 * noise(q, .2, 6))[:, None] - skin) * np.maximum(rim, step(out, .5, .2) * (1 - ear_in))[:, None]
    leather = np.array(who["nose"]) * (1 + .10 * noise(q, .35, 7, 2) - .10 * step(np.abs(noise(q, .10, 9, 2)), .10, 0) + .16 * step(q[:, 1], -4.45, -3.55))[:, None]
    hole = np.clip(1 - cKDTree(np.array([(.52, -4.53), (.68, -4.55), (.88, -4.47), (1.04, -4.34), (1.18, -4.20)])).query(np.c_[np.abs(q[:, 0]), q[:, 1]])[0] / np.interp(np.abs(q[:, 0]), [.5, 1.2], [.25, .10]), 0, 1)
    leather = leather * (1 - .82 * step(hole, .05, .75))[:, None]
    edge = step(G.leather(q, -.02, .26), 1.0, .2) + .55 * np.exp(-(q[:, 0] / .07) ** 2) * (q[:, 1] < -4.25)
    leather = leather * (1 - .55 * np.clip(edge, 0, 1))[:, None]
    skin = skin + (leather - skin) * nose[:, None]
    lips = np.array([.26, .14, .115]) + (np.array([.62, .36, .30]) - np.array([.26, .14, .115])) * (step(q[:, 1], -6.30, -6.58) * step(k.x, 1.0, .2))[:, None]
    skin = skin + (lips - skin) * (lip * (1 - nose))[:, None]
    bare = d.picture(skin.astype(np.float32)) * np.clip(shade, .4, 1.3)[..., None] ** 1.25
    # Moist leather and lids take a little light of their own.
    p = np.load(A.CACHE / name / "form.npz")["p"]
    n = d.of(A.normals(p, t))
    way = np.array([-.30, .62, .72])
    wet = np.clip(n @ (way / np.linalg.norm(way)), 0, 1) ** 26 * nose * (1 - step(hole, .1, .6)) * .55
    wet = d.picture(wet.astype(np.float32))[..., None]
    bare = bare + (np.array([1, .88, .80]) - bare) * wet
    pic = bare * (1 - fur_[..., None]) + ramp * whole[..., None] * fur_[..., None]
    if who["grey"]:
        # Frost: single white hairs, thickest at mouth, chin, brows and about the eyes. They are white in any coat.
        thick = np.maximum.reduce([k.muzzle, .5 * k.brow, .7 * k.pouch, .55 * step(np.linalg.norm((np.c_[k.x, k.y, k.z] - [0, -3.0, 3.0]) / [5.5, 5.5, 6.5], axis=1), 1.25, .4), np.full(len(q), .10)]) * who["grey"]
        thick = d.picture((thick * (1 - k.liner) * fur).astype(np.float32))
        n = G.SIZE
        chance = np.random.default_rng(11).random(n * n).astype(np.float32)[groom["root"]]
        white = small_((chance < cv2.resize(thick, (n, n)) * .75).astype(np.float32))[..., None] * .85
        pic = pic * (1 - white) + np.array([.80, .79, .76]) * np.clip(whole, .7, 1.15)[..., None] * white
        fur_ = fur_ * (1 - white[..., 0])
    look = np.zeros((PAGE, PAGE, 4), np.float32)
    look[..., 1], look[..., 3] = fur_, np.clip(.5 + (whole - 1) / 1.25, 0, 1)
    # Eyes.
    w = int(round(2 * L.EYE_HALF * PAGE)) + 6
    big = lambda a: cv2.resize(a.astype(np.float32), (w, w), interpolation=cv2.INTER_AREA)
    epic, eon = eye_picture(name, w * 4)
    for a, b in L.EYES_AT:
        x0, y0 = int(round(a * PAGE - w / 2)), int(round((1 - b) * PAGE - w / 2))
        ys, xs = slice(max(y0, 0), min(y0 + w, PAGE)), slice(max(x0, 0), min(x0 + w, PAGE))
        cut = (slice(ys.start - y0, ys.stop - y0), slice(xs.start - x0, xs.stop - x0))
        pic[ys, xs] = big(epic)[cut]
        look[ys, xs] = 0
        look[ys, xs, 2] = big(eon)[cut]
        look[ys, xs, 3] = .5
    # Dabs of one colour: whiskers, ear rings, the dark of the mouth.
    for key, col in (("whisker", (.80, .74, .64)), ("gold", (.72, .50, .20)), ("garnet", (.36, .045, .05)), ("mouth", (.12, .05, .045))):
        a, b = L.PLAIN_AT[key]
        y, x = np.mgrid[0:PAGE, 0:PAGE]
        u, v = (x + .5) / PAGE - a, 1 - (y + .5) / PAGE - b
        m = (np.abs(u) < .017) & (np.abs(v) < .017)
        g = np.array(col) * (1 + (1.1 if key in ("gold", "garnet") else .15) * (v / .017))[..., None]
        if key in ("gold", "garnet"):
            g = g + (np.array([1, .9, .75]) - g) * (np.exp(-((u + .005) ** 2 + (v - .007) ** 2) / .0035 ** 2) * .9)[..., None]
        pic[m], look[m] = g[m], (0, 0, 0, .5)
    # What is too bright for the picture goes pale, not green: red would be the first to be cut off.
    top = np.maximum(pic.max(2, keepdims=True), 1e-6)
    calm = np.where(top > .80, .80 + .17 * np.tanh((top - .80) / .17), top)
    pic = np.where(on_eyes()[..., None], pic, pic * calm / top)
    where = A.CACHE / name
    cv2.imwrite(str(where / "color.png"), (np.clip(pic, 0, 1)[..., ::-1] * 255 + .5).astype(np.uint8))
    cv2.imwrite(str(where / "look.png"), (np.clip(look, 0, 1)[..., [2, 1, 0, 3]] * 255 + .5).astype(np.uint8))
    light_ = lambda v: float(v @ [.299, .587, .114])
    on = look[..., 2] > .8
    tidy = lambda v: [round(float(x), 4) for x in v]
    # The brightness the eyes are recoloured from is the brighter half of the iris: its dark ring is no colour.
    iris = pic[on]
    bright = iris[iris @ [.299, .587, .114] > np.median(iris @ [.299, .587, .114])]
    comes = who["comes"]
    number = lambda key, title: [q[0] if key != "coat_patterns" else q[1] for q in LISTS[key]].index(title) + 1
    coat = coat_of(name)[1]
    (where / "was.json").write_text(json.dumps(dict(
        skin=tidy(coat), mark=tidy(mark), pale=tidy(pale), eyes=tidy(np.median(bright, 0)), hands=tidy(coat), tones=[round(light_(v), 4) for v in (mark, coat, pale)],
        comes={} if who["own"] else dict(skin=number("coats", comes[0]), pattern=number("coat_patterns", comes[1]), eyes=number("eyes", comes[3]), **({"mark": number("markings", comes[2])} if comes[2] else {})))))
    say("painted; hair %.2f to %.2f of its neighbours" % tuple(np.percentile(whole[d.hit], (5, 95))))


# ---- the game's model -------------------------------------------------------------------------------------------------
def simplified(index, places, attributes, count):
    """meshoptimizer (MIT licence), which only ever drops corners. Its Python wrapper does not declare this call."""
    import ctypes as ct
    from meshoptimizer._loader import lib
    ints, floats = ct.POINTER(ct.c_uint), ct.POINTER(ct.c_float)
    call = lib.meshopt_simplifyWithAttributes
    call.argtypes = [ints, ints, ct.c_size_t, floats, ct.c_size_t, ct.c_size_t, floats, ct.c_size_t, floats, ct.c_size_t, ct.c_void_p, ct.c_size_t, ct.c_float, ct.c_uint, floats]
    call.restype = ct.c_size_t
    out, weights = np.empty_like(index), np.ones(attributes.shape[1], np.float32)
    n = call(out.ctypes.data_as(ints), index.ctypes.data_as(ints), len(index), places.ctypes.data_as(floats), len(places), 12,
             attributes.ctypes.data_as(floats), 4 * attributes.shape[1], weights.ctypes.data_as(floats), len(weights), None, count, 1.0, 0, None)
    return out[:n]


def thinned(p, t, uv, label, ear, budget):
    """The fine head brought down to the budget. Every corner that is left is one of the fine head's own, so its place in
    the picture stays true; and the patches' seams stay closed."""
    corner = np.c_[t.ravel(), np.round(uv.reshape(-1, 2), 6)]
    # One vertex for each place in each patch.
    key = t.ravel().astype(np.int64) * 8 + np.repeat(label, 3)
    side = np.repeat(p[t].mean(1)[:, 0] < 0, 3) & (np.repeat(label, 3) == 5) & (np.abs(p[t.ravel()][:, 0]) < 1e-6)
    key = key * 2 + side
    _, first, at = np.unique(key, return_index=True, return_inverse=True)
    v, u = p[t.ravel()[first]], uv.reshape(-1, 2)[first]
    n = A.normals(p, t)[t.ravel()[first]]
    c = L.load()[0][t.ravel()[first]]
    x, y, z = np.abs(c[:, 0]), c[:, 1], c[:, 2]
    e = lambda at_, r: np.exp(-(((np.c_[x, y, z] - at_) / r) ** 2).sum(1))
    much = .22 + 2.6 * e([3.5, 0, .2], [2.1, 1.25, 2]) + .8 * e([.8, -4.3, 5], [1.5, 1.5, 1.8]) + .7 * e([1.4, -6.4, 4], [2.2, .7, 2]) + .35 * step(z, -6, -1)
    much = np.where(y < -12.5, .05, much)
    idx = at.reshape(-1, 3).astype(np.uint32).ravel()
    q = (v * [1.35, 1.1, 1]).astype(np.float32)                             # across counts more: cheeks and jaw are outline from in front
    # Their place in the picture counts too, or an edge would cut a corner; most of all at the lids, where the dark rim
    # would come out ragged. Two and a half everywhere, and more about the middle of each eye.
    lid = e([3.6, .35, .1], [2.3, 1.1, 1.8])
    here = u * 2.5
    for one_ in (c[:, 0] > 0, c[:, 0] <= 0):
        mid = (u * (lid * one_)[:, None]).sum(0) / (lid * one_).sum()
        here[one_] += ((u - mid) * (LID * lid)[:, None])[one_]
    attr = np.c_[n * much[:, None], here].astype(np.float32)
    out = simplified(idx, np.ascontiguousarray(q), np.ascontiguousarray(attr), budget * 3)
    f = out.reshape(-1, 3).astype(int)
    use, back = np.unique(f, return_inverse=True)
    return t.ravel()[first][use], back.reshape(-1, 3), u[use]


def ribbon(line, wide, across):
    """A thin blade along a line of points, ending in a point."""
    n = len(line)
    v = []
    for i in range(n - 1):
        w = wide * (1 - (i / (n - 1)) ** 1.6) / 2
        v += [line[i] - across * w, line[i] + across * w]
    v.append(line[-1])
    f = []
    for i in range(n - 2):
        a = 2 * i
        f += [(a, a + 1, a + 3), (a, a + 3, a + 2)]
    f.append((2 * (n - 2), 2 * (n - 2) + 1, 2 * (n - 1)))
    return np.array(v), np.array(f)


def whiskers(name, p, c, r):
    long, droop = PEOPLE[name]["whiskers"]
    tree = cKDTree(c)
    out = []
    rows = [(-4.95, (2.2, 3.0)), (-5.35, (1.9, 2.6, 3.3)), (-5.75, (2.2, 3.0))]
    for side in (1, -1):
        for y, xs in rows:
            for i, x in enumerate(xs):
                z = float(np.interp(x, [1.5, 3.8], [4.3, 1.9]))
                root = p[tree.query([x * side, y, z])[1]]
                far = long * (4.3 + 1.1 * i + r.normal(0, .4))
                up = .16 * (-5.35 - y) * -1.6 - .05 + r.normal(0, .035) - droop * .25
                way = np.array([side * (.93 - .05 * i), up, -.10 - .16 * i + r.normal(0, .03)])
                way /= np.linalg.norm(way)
                s = np.linspace(0, 1, 5)[:, None]
                line = root - way * .15 + way * far * s + np.array([side * -.1, -(.55 + droop) * 1.5, -1.1]) * long * s ** 2.2
                v, f = ribbon(line, .075, np.array([0, 1., 0]))
                out.append((v, f))
    return out


def loose(name, p, c, t, uv, label, r):
    """Longer hair that stands free of the head and breaks its outline: at cheek and jaw, on the chin, along the ears."""
    cheek, chin, tip = PEOPLE[name]["tufts"]
    d = G.Dots(t, uv, 512)
    q, lab, n, at = d.of(c), label[d.tri[d.hit]], d.of(A.normals(p, t)), d.of(p)
    n /= np.linalg.norm(n, axis=1)[:, None]
    way = G.lie(q, d.of(A.normals(c, t)), lab)
    way = way - (way * n).sum(1)[:, None] * n
    way /= np.linalg.norm(way, axis=1)[:, None]
    place = np.c_[(d.x + .5) / 512, 1 - (d.y + .5) / 512]
    flow = np.load(A.CACHE / "groom.npz")["flow"][(d.y * 4 + 2), (d.x * 4 + 2)] / G.SIZE * [1, -1]
    _, up, s, _ = A.sheet(q)
    x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]
    out = []

    def grow(where, count, long, wide, lift, seed):
        pick = np.nonzero(where)[0]
        if not len(pick) or long <= 0:
            return
        rr = np.random.default_rng(seed)
        taken = []
        for i in rr.permutation(pick):                                              # spread evenly, the same on both sides
            if len(taken) >= count:
                break
            if all(np.linalg.norm(q[i] - q[j]) > np.sqrt(len(pick) / count) * .02 + wide * .9 for j in taken):
                taken.append(i)
        for i in taken:
            much = long * rr.uniform(.75, 1.25)
            k = np.linspace(0, 1, 3)[:, None]
            line = at[i] - n[i] * .05 + way[i] * much * k + n[i] * lift * much * k ** 1.4
            across = np.cross(n[i], way[i])
            v, f = ribbon(line, wide * rr.uniform(.8, 1.2), across / np.linalg.norm(across))
            u = place[i] + flow[i] * much * .55 * np.linspace(0, 1, 3)[:, None]
            half = np.array([-flow[i][1], flow[i][0]]) * wide * .4
            uu = np.empty((len(v), 2))
            uu[:-1:2], uu[1::2], uu[-1] = u[:-1] - half, u[:-1] + half, u[-1]
            out.append((v, f, uu, np.tile(n[i], (len(v), 1)), i, lab[i], up[i]))
    low = (lab == 0) & (z < -2.5) & (z > -9.6)
    if cheek > 1:                                                                    # a ruff, for those who have one
        grow(low & (y < -3.5) & (y > -8.4) & (x > 4.2), int(26 * cheek), 1.3 * cheek, .42, .16, 1)
    if chin > 1:
        grow((lab == 0) & (y < -8.9) & (y > -10.2) & (z > -1.5) & (z < 1.8) & (x < 2.4), 9, .95 * chin, .30, .16, 3)
    grow(np.isin(lab, (2, 4)) & (np.abs(s) > .84) & (up > .15) & (up < .9), 30, .85, .24, .06, 4)
    grow(np.isin(lab, (1, 3)) & (s < -.42) & (up > .06) & (up < .62), 26, 2.3, .20, .13, 6)                  # pale hair combed across the open ear
    grow(np.isin(lab, (2, 4)) & (up > .93), 7, 1.0 * tip, .22, .05, 5)
    return out


def gem(centre, out, kind):
    """A garnet in a gold cup, or a gold ring's bead: a small dome, its places and the dab of colour each part takes."""
    out = out / np.linalg.norm(out)
    a = np.cross(out, [0, 1, 0])
    a /= np.linalg.norm(a)
    b = np.cross(a, out)
    parts = []
    turn = np.linspace(0, 2 * np.pi, 10, endpoint=False)
    ring = lambda r, h: centre + r * (np.cos(turn)[:, None] * a + np.sin(turn)[:, None] * b) + out * h
    for key, prof in (("gold", [(.52, -.32), (.62, .02), (.44, .14)]), ("garnet" if kind == "garnet" else "gold", [(.45, .10), (.33, .36), (0, .46)])):
        v = np.concatenate([ring(r, h) for r, h in prof])
        f = [(i * 10 + j, i * 10 + (j + 1) % 10, (i + 1) * 10 + (j + 1) % 10) for i in range(2) for j in range(10)] + [(i * 10 + j, (i + 1) * 10 + (j + 1) % 10, (i + 1) * 10 + j) for i in range(2) for j in range(10)]
        flat = np.concatenate([np.stack([np.cos(turn) * k, np.sin(turn) * k], 1) for k in (.95, .6, .1)])
        parts.append((v, np.array(f), np.array(L.PLAIN_AT[key]) + flat * .012, (v - centre) / np.linalg.norm(v - centre, axis=1)[:, None]))
    return parts


def bones(name, g, at_ear, side):
    """How much each place follows Chest, Head, EarL and EarR (that is Fen_EarL of the figure: at its own left, -x)."""
    a, b = BODIES[body_of(name)]["follow"]
    head = step(g[:, 1], a, b)
    ear = step(at_ear, .02, .22)
    left = side > 0
    return np.c_[1 - head, head * (1 - ear), head * ear * left, head * ear * ~left]


def tucked(name, p, on, at, side):
    """Under a raised hood the ears lie down against the skull."""
    mid, w, u, n, tall = frame()
    flat = np.c_[side, np.ones((len(p), 2))]
    h = np.clip(at, 0, 1.1) * tall * on
    return -(u * flat) * (h * .93)[:, None] - (n * flat) * (.6 * on * step(at, .0, .5))[:, None]


def game(name, budget=3850):
    import face_build as B
    from fen_glb import write
    c, t, uv, label = L.load()
    z = np.load(A.CACHE / name / "form.npz")
    p, ear = z["p"], z["ear"]
    r = np.random.default_rng(int(name[-1]))
    who = PEOPLE[name]
    ids, f, u = thinned(p, t, uv, label, ear, budget)
    say("%d skin triangles" % len(f))
    fine_n = A.normals(p, t)
    # Smooth over seams: corners at one place share one normal.
    same, back = np.unique(ids, return_inverse=True)
    nor = B.smooth_normals(p[same], back[f])[back]
    # What the small model lost is told by the relief: the fine head's own shape, and the hair on it.
    dots = G.Dots(t, uv, PAGE)
    want = dots.of(fine_n)
    h = small_(np.load(A.CACHE / "groom.npz")["height"]) * .030 * dots.picture((1 - G.skin(dots.of(c), label[dots.tri[dots.hit]])).astype(np.float32))
    place = dots.picture(dots.of(p).astype(np.float32))
    gx, gy = np.gradient(place, axis=1), np.gradient(place, axis=0)
    hx, hy = np.gradient(h, axis=1), np.gradient(h, axis=0)
    gx, gy, hx, hy = (dots.take(k) for k in (gx, gy, hx, hy))
    a, b, e = (gx * gx).sum(1), (gx * gy).sum(1), (gy * gy).sum(1)
    det = np.maximum(a * e - b * b, 1e-10)
    slope = ((e * hx - b * hy) / det)[:, None] * gx + ((a * hy - b * hx) / det)[:, None] * gy
    want = want - np.clip(slope, -.5, .5) * .8
    want /= np.linalg.norm(want, axis=1)[:, None]
    world = dots.picture(want.astype(np.float32))
    cu = u[f]
    tan, nn = B.tangents(p[ids], f, cu, nor)
    low = G.Dots(np.arange(len(f) * 3).reshape(-1, 3), cu, PAGE)
    N, T, sgn = low.of(nn.reshape(-1, 3)), low.of(tan.reshape(-1, 4)[:, :3]), tan.reshape(-1, 4)[low.v[:, 0], 3]
    Bt = np.cross(N, T) * sgn[:, None]
    w = low.take(world)
    rel = np.stack([(w * T).sum(1), (w * Bt).sum(1), (w * N).sum(1)], 1)
    rel[:, 2] = np.maximum(rel[:, 2], .25)
    rel /= np.linalg.norm(rel, axis=1)[:, None]
    relief = low.picture((rel * .5 + .5).astype(np.float32))
    flat = ~dots.hit & (cv2.distanceTransform((~dots.hit).astype(np.uint8), cv2.DIST_L2, 3) > 6)
    relief[on_eyes() | flat] = (.5, .5, 1)
    # Everything together: skin, eyes, whiskers, loose hair, ear rings.
    V, F, U, NN, TT, E = [p[ids]], [f], [cu], [nn], [tan], [(A.sheet(c[ids])[1] * (ear[ids] > .5), np.where(c[ids][:, 0] < 0, -1, 1), ear[ids])]
    base = [len(ids)]

    def add(v, f_, u_, n_, at_, side, on):
        # Seen from its back a face would be lit from behind: every one is turned to the side its normals are on.
        wrong = (np.cross(v[f_[:, 1]] - v[f_[:, 0]], v[f_[:, 2]] - v[f_[:, 0]]) * n_[f_].sum(1)).sum(1) < 0
        f_ = np.where(wrong[:, None], f_[:, ::-1], f_)
        tt, n2 = B.tangents(v, f_, u_[f_], n_)
        F.append(f_ + base[0])
        V.append(v), U.append(u_[f_]), NN.append(n2), TT.append(tt)
        E.append((np.full(len(v), at_), np.full(len(v), side), np.full(len(v), on)))
        base[0] += len(v)
    eb, flat2, ef = ball(4, 18, 64)
    q = np.concatenate([eb, eb * [-1, 1, 1]])
    eye = moved_eyes(name, q)
    for i, side in enumerate((1, -1)):
        v = eye[i * len(eb):(i + 1) * len(eb)]
        # Both eyes keep the painted glint on the same side: the right one is not a mirror image.
        s = flat2 * [side, 1]
        ff = ef if side > 0 else ef[:, ::-1]
        mid = v.mean(0) - [0, 0, 1.2]
        nv = (v - mid) / np.linalg.norm(v - mid, axis=1)[:, None]
        add(v, ff, np.array(L.EYES_AT[i]) + s * L.EYE_HALF * .985, nv, -1, side, 0)
    for v, ff in whiskers(name, p, c, r):
        add(v, ff, np.tile(np.array(L.PLAIN_AT["whisker"]), (len(v), 1)) + (v[:, :2] - v[:, :2].mean(0)) * 2e-4, np.tile([0, .3, .95], (len(v), 1)), -1, 1, 0)
    for v, ff, uu, n_, i, lab, up in loose(name, p, c, t, uv, label, r):
        add(v, ff, uu, n_, up if lab in (1, 2, 3, 4) else -1, -1 if v[0, 0] < 0 else 1, 1. if lab in (1, 2, 3, 4) else 0.)
    tree = cKDTree(c)
    for side, kind in zip((1, -1), who["rings"]):
        if kind:
            j = tree.query([8.05 * side, 2.35, -9.9])[1]
            o = np.array([.80 * side, -.10, .55])
            for v, ff, uu, n_ in gem(p[j] + o / np.linalg.norm(o) * .30, o, kind):
                add(v, ff, uu, n_, .105, side, 1.)                    # goes half the way with a twitching ear, or it would slip into the skull
    v, f = np.concatenate(V), np.concatenate(F)
    if budget == 3850:
        return game(name, budget + FULL - len(f))                           # what whiskers and loose hair leave over goes to the skin
    at, side, on = (np.concatenate([e[i] for e in E]) for i in range(3))
    cu, nn, tan = np.concatenate(U), np.concatenate(NN), np.concatenate(TT).copy()
    turn_ = np.array([-1, 1, -1.])
    g = to_game(name, v)
    tan[..., :3] *= turn_
    OUT.mkdir(parents=True, exist_ok=True)
    n, m = write(OUT / (name + ".glb"), g, f, cu, nn * turn_, tan, bones(name, g, at, side), BODIES[body_of(name)]["rest"], tucked(name, v, np.clip(on, 0, 1), at, side) * .01 * turn_)
    cv2.imwrite(str(OUT / (name + "_relief.jpg")), (np.clip(relief, 0, 1)[..., ::-1] * 255 + .5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 90])
    cv2.imwrite(str(OUT / (name + "_color.jpg")), cv2.imread(str(A.CACHE / name / "color.png")), [cv2.IMWRITE_JPEG_QUALITY, 92])
    cv2.imwrite(str(OUT / (name + "_look.png")), cv2.imread(str(A.CACHE / name / "look.png"), -1), [cv2.IMWRITE_PNG_COMPRESSION, 9])
    B.OUT = OUT
    B.known(name, json.loads((A.CACHE / name / "was.json").read_text()))
    say("%d triangles, %d corners in all" % (m, n))


def moved_eyes(name, q):
    """The small eyeballs through the same moves as the fine ones: carried by the nearest fine places."""
    z = np.load(A.CACHE / name / "form.npz")
    eb = ball()[0]
    fine = np.concatenate([eb, eb * [-1, 1, 1]])
    return z["eyes"][cKDTree(fine).query(q)[1]]


def coats(body):
    """The eight patterns as this body's faces share them."""
    z = np.load(A.CACHE / ("coats_%s.npz" % body))
    for n in C.COATS:
        cv2.imwrite(str(OUT / ("%s_face_%s.jpg" % (body, n))), cv2.resize(z[n], (512, 512), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_JPEG_QUALITY, 88])
    say("coats of", body)


if __name__ == "__main__":
    name, steps = sys.argv[1], sys.argv[2:] or ["form", "light", "paint", "game"]
    if name in ("fen_f", "fen_m"):
        coats(name)
    else:
        for s in steps:
            globals()[s](name)
