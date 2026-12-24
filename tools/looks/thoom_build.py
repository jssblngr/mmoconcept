"""Builds a Thoom's head: its form, folds and hide, the light on it, then the small game model.

    FACES_CACHE=<scratch folder> python3 tools/looks/thoom_build.py thoom_f_1 [form look bake finish game]

"form" shapes and paints the fine head, "look" takes quick pictures of it, "bake" lights it into the game's picture,
"finish" lays the colours on, "game" writes the model. With no step it does all but look. The studio, the brush and the way
a model is written are the human heads' own (face_build.py, face_glb.py). See docs/art/looks/faces.
"""
import json
import math
import os
import sys
import time
from pathlib import Path

import cv2
import numpy as np

import thoom_mesh as M
import thoom_skin as K
from face_field import Dots, noise, normals
from thoom_shape import Form, bump, step, unit

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "game/art/painted/faces"
CACHE = Path(os.environ.get("FACES_CACHE", "/tmp"))
SIZE = int(os.environ.get("FACES_SIZE", 2048))
PAGE = 1024
T0 = time.time()


def say(*a):
    print("%5.1fs" % (time.time() - T0), *a, flush=True)


def body_of(name):
    return name.rsplit("_", 1)[0]


def person(name):
    import importlib.util
    path = Path(__file__).resolve().parent / "people" / (body_of(name) + ".py")
    spec = importlib.util.spec_from_file_location("people_" + body_of(name), path)
    of = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(of)
    return of.PEOPLE[int(name.rsplit("_", 1)[1])], of.BODY


def form_of(who, body):
    """This one's form, with a neck that ends where the figure's collar begins."""
    own = dict(who.get("form", {}))
    if "foot" in body:
        size, a = body.get("size", 1.0) * .01, np.array(body["foot"], float)
        x, z, _ = body["neck"]
        own.setdefault("foot", np.c_[a[:, 0], (a[:, 1] - body["at"][1]) / size, a[:, 2] / size])
        own.setdefault("foot_mid", -(z - body["at"][2]) / size)
    return Form(**own)


def fine_uv(uv, face, spot):
    """The picture corners of the finely divided quads."""
    a, b = spot[..., 0:1], spot[..., 1:2]
    c = uv[face][:, None]
    return (c[:, :, 0] * (1 - a) + c[:, :, 1] * a) * (1 - b) + (c[:, :, 3] * (1 - a) + c[:, :, 2] * a) * b


def parted(F, v, line, ring, who):
    """The lips drawn a little apart, so that teeth show: widest a little to each side of the middle."""
    much = who.get("part", 0)
    if not much:
        return v
    from scipy.spatial import cKDTree
    lips = F.lips(80)
    d, i = cKDTree(lips).query(np.c_[np.abs(v[:, 0]), v[:, 1:]])
    s = i / 80
    wide = np.interp(s, *who.get("grin", ((0, .20, .33, .46, .65, .85, 1), (.85, 1, .72, .38, .17, .05, 0))))
    d = np.where(ring < 0, 0, d)
    up = line < M.CORNER
    v = v.copy()
    v[:, 1] += much * wide * np.where(up, .62 * np.exp(-(d / 1.5) ** 2), -np.exp(-(d / 1.9) ** 2)) * (ring < 16)
    return v


def uneven(F, v, ring, who):
    """One corner of the mouth higher than the other, and the cheek above it: only the face, never the skull."""
    much = who.get("lift", 0)
    if not much:
        return v
    corner = F.lips(4)[-1] * [np.sign(much), 1, 1]
    w = np.exp(-((v - corner) ** 2).sum(1) / 3.0 ** 2)
    v = v.copy()
    v[:, 1] += abs(much) * w
    return v


def shape(name):
    who, body = person(name)
    F = form_of(who, body)
    half = M.lay(F)
    v, q, of, side = M.whole(half)
    ring, line, seen = M.lines_and_rings()
    v = uneven(F, parted(F, v, line, ring, who), ring, who)
    return who, body, F, v, (ring, line, seen)


def form(name):
    who, body, F, v, (ring, line, seen) = shape(name)
    uv, canon, _ = M.layout()
    q, m, face, spot = M.fine()
    p, c = m @ v, m @ canon
    fuv = fine_uv(uv, face, spot)
    # How far in from the edge of what can be seen: folds stop there.
    hem = m @ seen
    k = K.Places(F, p, c, m @ ring, m @ line, np.where(hem > .999, 1, np.maximum(hem - .6, 0)))
    h, deep = K.sculpt(k, who)
    p = p + normals(p, q) * h[:, None]
    say("sculpted, up to %.2f cm out and %.2f in" % (h.max(), -h.min()))
    dots = Dots(q, fuv, SIZE)
    d = k.take(dots.of)
    g, gaps, bright = K.grain(d, who)
    light, turn = K.paint(d, who, dots.of(deep), gaps, bright)
    inner = step(-d.ring, .1, .9)
    out = CACHE / name
    out.mkdir(parents=True, exist_ok=True)
    np.savez(out / "form.npz", p=p, q=q, uv=fuv, v=v)
    # The bare hide in a middling colour of its own: what the light is caught with. Hides and markings are laid on later.
    skin = np.array([.60, .56, .43]) * light[:, None] * turn
    gum = np.array([.33, .205, .175]) * (1 + .15 * noise(d.c, .7, 5, 2))[:, None]
    skin = skin * (1 - inner[:, None]) + gum * inner[:, None]
    # The pits of the nose are dark.
    pit = step(1 - d.hem, .2, .9) * (d.nose < 2)
    skin *= (1 - .45 * pit)[:, None]                # deep, but still of the hide's own colour
    cv2.imwrite(str(out / "skin.png"), (np.clip(dots.picture(skin.astype(np.float32)), 0, 1)[..., ::-1] * 65535).astype(np.uint16))
    cv2.imwrite(str(out / "height.png"), (np.clip(dots.picture(g.astype(np.float32)) / .4 + .4, 0, 1) * 65535).astype(np.uint16))
    gloss = .46 + .10 * noise(d.c, 1.3, 7, 2) - .14 * np.exp(-(np.maximum(d.past, 0) / .5) ** 2) - .10 * np.exp(-(d.lip / .4) ** 2) - .12 * inner + .12 * gaps
    cv2.imwrite(str(out / "gloss.png"), (np.clip(dots.picture(gloss.astype(np.float32)), 0, 1) * 65535).astype(np.uint16))
    # What the brush must not lose: creases, pebbles and flecks, as light and dark against their neighbours.
    cv2.imwrite(str(out / "marks.png"), (np.clip(dots.picture((light * (1 - inner) * (1 - .6 * pit)).astype(np.float32)) / 2, 0, 1) * 65535).astype(np.uint16))
    cv2.imwrite(str(out / "lids.png"), (np.clip(dots.picture((np.exp(-(np.maximum(d.past, 0) / .55) ** 2) * (d.off < 1.1)).astype(np.float32)), 0, 1) * 255 + .5).astype(np.uint8))
    cv2.imwrite(str(out / "hide.png"), (np.clip(dots.picture((1 - np.maximum(inner, .0)).astype(np.float32)), 0, 1) * 255 + .5).astype(np.uint8))
    cv2.imwrite(str(out / "pit.png"), (dots.picture(((d.hem < .98) & (d.nose < 2)).astype(np.float32)) * 255).astype(np.uint8))
    say("form done")


def pits(name):
    """The nostrils in the game's picture, a little past their edge and soft: on the steep edge itself every dot is a long streak."""
    m = cv2.resize(cv2.imread(str(CACHE / name / "pit.png"), 0), (PAGE, PAGE), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    return cv2.GaussianBlur(cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))), (0, 0), 1.3)[..., None]


# ---- eyes and teeth ------------------------------------------------------------------------------------------------
KNEE, SLOW, MOST = 48.0, .35, 118.0             # an iris gets the most of the picture; the far white of the eye is drawn small
FAR = KNEE + (MOST - KNEE) * SLOW


class Eye:
    """One eyeball: where it is, which way it looks, and how it lies in the picture."""
    def __init__(self, F, side, who):
        s = np.array([side, 1, 1.])
        g = who.get("gazes", {}).get(side)
        if g:
            a, b = np.radians(g)
            self.gaze = np.array([np.sin(a) * np.cos(b), np.sin(b), np.cos(a) * np.cos(b)]) * s
        else:
            self.gaze = F.gaze * s
        self.at, self.r, self.axis, self.iris = F.eye * s, F.r, F.axis * s, F.d["eye"]["iris"]
        # Its picture is centred near the iris, but the dome must reach behind the lids on every side.
        for w in np.arange(.75, 0, -.05):
            self.mid = unit(self.gaze * w + self.axis * (1 - w))
            self.most = np.degrees(np.arccos(np.clip(self.mid @ self.axis, -1, 1))) + F.d["eye"]["wide"] + 8
            if self.most <= MOST:
                break
        self.up = unit(np.array([0, 1, 0]) - self.mid * self.mid[1])
        self.across = np.cross(self.up, self.mid)
        self.page = np.array(M.EYES[0 if side > 0 else 1])

    def place(self, d):
        """Where a direction from the middle of the eye is in the picture, 0 to 1 with v upward."""
        a = np.degrees(np.arccos(np.clip(d @ self.mid, -1, 1)))
        b = np.arctan2(d @ self.up, d @ self.across)
        r = np.where(a < KNEE, a, KNEE + (a - KNEE) * SLOW) / FAR
        return self.page + M.EYE_HALF * r[:, None] * np.c_[np.cos(b), np.sin(b)]

    def way(self, x, y):
        """And back: x and y are -1 to 1 across its square."""
        r = np.hypot(x, y) * FAR
        a = np.radians(np.where(r < KNEE, r, KNEE + (r - KNEE) / SLOW))
        b = np.arctan2(y, x)
        return np.cos(a)[..., None] * self.mid + (np.sin(a) * np.cos(b))[..., None] * self.across + (np.sin(a) * np.sin(b))[..., None] * self.up

    def ball(self, rings, spokes):
        """The part of it that can be seen, as a dome: places, triangles, picture corners, normals."""
        a = np.radians(np.r_[np.linspace(0, KNEE, rings // 2 + 1), np.linspace(KNEE, max(self.most, 100), rings - rings // 2 + 1)[1:]])
        b = np.arange(spokes) / spokes * 2 * np.pi
        d = [self.mid[None]]
        for x in a[1:]:
            d.append(np.cos(x) * self.mid + np.sin(x) * (np.cos(b)[:, None] * self.across + np.sin(b)[:, None] * self.up))
        d = np.concatenate(d)
        f = [(0, 1 + j, 1 + (j + 1) % spokes) for j in range(spokes)]
        for i in range(rings - 1):
            for j in range(spokes):
                p, q = 1 + i * spokes + j, 1 + i * spokes + (j + 1) % spokes
                f += [(p, p + spokes, q + spokes), (p, q + spokes, q)]
        f = np.array(f)
        return self.at + d * self.r, f, self.place(d)[f], d


def colour_of(hex_):
    return np.array([int(hex_[i:i + 2], 16) for i in (0, 2, 4)]) / 255


def lists():
    return json.loads((ROOT / "game/data/guises.json").read_text())


def entry(key, title):
    return next(i for i, row in enumerate(lists()[key]) if row[0] == title)


def eye_picture(e, who, n=640):
    """One eye as it is before any light falls on it."""
    y, x = np.mgrid[0:n, 0:n]
    x, y = (x + .5) / n * 2 - 1, 1 - (y + .5) / n * 2
    d = e.way(x, y)
    q = d.reshape(-1, 3) * e.r
    old = who.get("age", .3)
    up = unit(np.array([0, 1, 0]) - e.gaze * e.gaze[1])
    side = np.cross(up, e.gaze)
    t = np.degrees(np.arccos(np.clip(d @ e.gaze, -1, 1))) / e.iris
    a = np.arctan2(d @ up, d @ side)
    fine = lambda size, seed, k=3: noise(q, size, seed, k).reshape(n, n)
    white = np.array(who.get("white", (.84, .745, .615)))[None, None] * np.ones((n, n, 1))
    far = step(np.degrees(np.arccos(np.clip(d @ e.axis, -1, 1))), 42, 84)[..., None]
    white = white * (1 - far * np.array([.10, .22, .30])) * (1 + .035 * fine(1.6, 3)[..., None])
    vein = np.abs(noise(q * [1, 1, 1] + .25 * np.stack([noise(q, 1.1, s) for s in (5, 6, 7)], 1), 1.9, 9, 3)).reshape(n, n)
    white = white * (1 - (.34 + .3 * old) * (np.exp(-(vein / .030) ** 2) * step(t, 1.15, 1.9))[..., None] * np.array([.10, .62, .70]))
    own = np.array(who["iris"]) if "iris" in who else colour_of(lists()["eyes"][entry("eyes", who["eyes"])][1])
    pick = noise(np.stack([np.cos(a) * 3, np.sin(a) * 3, t * .45], -1).reshape(-1, 3), .30, 12, 3).reshape(n, n)
    thread = noise(np.stack([np.cos(a) * 3, np.sin(a) * 3, t * .25], -1).reshape(-1, 3), .10, 13, 2).reshape(n, n)
    pool = np.clip(.55 - .50 * np.sin(a) * t + .12 * np.cos(a) * t, 0, 1)            # light gathers low in an iris
    m = np.clip(.40 + .78 * pool + .15 * pick + .09 * thread, .05, 1.4)[..., None]
    iris = own * m
    # Gold round the pupil, a darker band half way, and the dark ring at its edge.
    gold = np.clip(own * np.array([1.35, 1.12, .75]) + [.10, .06, 0], 0, 1)
    iris = iris + (gold * m - iris) * (.50 * np.exp(-((t - .34) / .24) ** 2) * np.clip(.7 + .4 * pick, 0, 1))[..., None]
    iris = iris * (1 - .10 * np.exp(-((t - .66 - .05 * pick) / .10) ** 2))[..., None]
    iris = iris * (1 - .70 * step(t, .86, 1.0))[..., None]
    v, u = d @ up / np.sin(np.radians(e.iris)), d @ side / np.sin(np.radians(e.iris))
    slit, tall = who.get("slit", .16), who.get("tall", .70)
    wide = slit * np.clip(1 - np.abs(v / tall) ** 1.7, 0, 1) * (1 + .10 * thread)
    pupil = step(wide - np.abs(u), -.028, .028) * (np.abs(v) < tall) * (d @ e.gaze > 0)
    iris = iris * (1 - pupil)[..., None] + .018 * pupil[..., None]
    iris = iris * (1 - .30 * np.exp(-((np.abs(u) - wide - .03) / .05) ** 2) * (1 - pupil) * (np.abs(v) < tall))[..., None]
    w = 1 - step(t, .965, 1.045)
    return white * (1 - w[..., None]) + iris * w[..., None], t, pupil


TALL = .95                                      # half the height of the strip of teeth, in centimetres


def teeth_strip(F, v, n=25):
    """Teeth and gums behind the lips, from corner to corner: places, triangles, picture corners. Both halves share a picture."""
    lips = F.lips(60)[np.linspace(0, 60, n).round().astype(int)]             # as far as the corner, or one looks through the head
    out = np.gradient(lips, axis=0)
    out = unit(np.c_[-out[:, 2], 0 * out[:, 0], out[:, 0]])
    out *= np.sign((out * (lips - [0, 0, 8])).sum(1))[:, None]
    s = np.linspace(0, 1, n)
    back = lips - out * np.interp(s, [0, .75, .92, 1], [.60, .60, .62, .50])[:, None]
    tall = TALL * np.interp(s, [0, .70, .92, 1], [1, .9, .50, .22])[:, None] * [0, 1, 0]
    rows = [back + tall - out * .25, back + tall * .3, back - tall * .3, back - tall - out * .25]
    left, low, right, high = M.TEETH
    P, FF, U = [], [], []
    for side in (1, -1):
        base = len(P) * n
        for r in rows:
            P.append(r * [side, 1, 1])
        for k in range(3):
            i = base + k * n + np.arange(n - 1)
            q = np.stack([i, i + 1, i + n + 1, i + n], 1)
            q = q[:, ::-1] if side > 0 else q                # seen from in front
            FF.append(q)
        for h in (1, .65, .35, 0):
            U.append(np.c_[np.full(n, left + (right - left) * h), high - (high - low) * s])
    P, q, U = np.concatenate(P), np.concatenate(FF), np.concatenate(U)
    f = np.r_[q[:, [0, 1, 2]], q[:, [0, 2, 3]]]
    return P, f, U[f]


def teeth_picture(who, long=1000, high=200):
    """Along the mouth from its middle, by height: a few small blunt teeth, no two alike, soft against each other and half
    sunk in the gums, and the dark between."""
    y, x = np.mgrid[0:high, 0:long]
    x, y = (x + .5) / long * 17.0, (1 - (y + .5) / high * 2) * TALL                 # centimetres
    q = np.stack([x, y, 0 * x], -1).reshape(-1, 3)
    n = lambda size, seed, k=2: noise(q, size, seed, k).reshape(high, long)
    gum = np.array(who.get("gum", (.56, .36, .31))) * (1 + .12 * n(.6, 4, 3))[..., None]
    pic = gum.copy()
    bone = np.array(who.get("teeth", (.78, .68, .54)))
    line = -.20 + .03 * n(2.5, 6)                                                   # where the two rows meet
    for up, seed, wide, tall in ((1, 1, .78, .40), (-1, 2, .70, .22)):
        r = np.random.default_rng(seed + who.get("seed", 0))
        edge = np.r_[0, np.cumsum(wide * r.uniform(.72, 1.34, 40))]
        k = np.clip(np.searchsorted(edge, x[0] + .05 * n(1.0, 8)[high // 2]) - 1, 0, 38)
        t = (x - edge[k]) / (edge[k + 1] - edge[k])                                 # 0 to 1 across a tooth
        lot, lot2 = r.random(40)[k], r.random(40)[k]
        s = (y - line) * up - .02 - .07 * lot                                       # from its tip into the gum
        size = tall * (.72 + .5 * lot2)
        curve = .10 * (2 * t - 1) ** 2 + .05 * (2 * t - 1) ** 6                     # a rounded tip, and corners that round off
        on = step(s - curve, -.015, .05) * (1 - step(s, size - .10, size + .10))
        side = np.minimum(t, 1 - t) * (edge[k + 1] - edge[k])
        shade = (.90 + .14 * lot) * (1 - .30 * np.exp(-(side / .045) ** 2)) * (1 - .22 * step(s, .1, size))
        lean = 1 + (lot2 - .5)[..., None] * np.array([.03, 0, -.14])
        pic = pic * (1 - on[..., None]) + bone * shade[..., None] * lean * on[..., None]
    pic *= (1 - .80 * np.exp(-((y - line) / .055) ** 2))[..., None]
    return np.clip(pic * (1 - .45 * step(np.abs(y), .5, .95))[..., None], 0, 1)


# ---- the studio --------------------------------------------------------------------------------------------------
def scene(name, tint=True):
    """The painted fine head, its eyes and teeth, in the human heads' own studio."""
    import bpy
    from face_build import picture, solid, studio
    who, body = person(name)
    F = form_of(who, body)
    z = np.load(CACHE / name / "form.npz")
    head = solid("head", z["p"], z["q"], z["uv"])
    m = bpy.data.materials.new("skin")
    m.use_nodes = True
    t, l = m.node_tree.nodes, m.node_tree.links
    b = t["Principled BSDF"]

    def tex(file, data):
        n = t.new("ShaderNodeTexImage")
        n.image = picture(CACHE / name / file, data)
        return n
    l.new(tex("skin.png", False).outputs[0], b.inputs["Base Color"])
    l.new(tex("gloss.png", True).outputs[0], b.inputs["Roughness"])
    bumps = t.new("ShaderNodeBump")
    bumps.inputs["Distance"].default_value = .004
    bumps.inputs["Strength"].default_value = 1.0
    l.new(tex("height.png", True).outputs[0], bumps.inputs["Height"])
    l.new(bumps.outputs[0], b.inputs["Normal"])
    b.inputs["Subsurface Weight"].default_value = 1
    b.inputs["Subsurface Radius"].default_value = (1, .55, .30)
    b.inputs["Subsurface Scale"].default_value = .0030
    b.inputs["Specular IOR Level"].default_value = .5
    head.data.materials.append(m)
    more = []
    for i, side in enumerate((1, -1)):
        e = Eye(F, side, who)
        pic, _, _ = eye_picture(e, who)
        f = CACHE / name / ("eye%d.png" % i)
        cv2.imwrite(str(f), (np.clip(pic, 0, 1)[..., ::-1] * 255 + .5).astype(np.uint8))
        em = bpy.data.materials.new("eye%d" % i)
        em.use_nodes = True
        n = em.node_tree.nodes.new("ShaderNodeTexImage")
        n.image = picture(f)
        g = em.node_tree.nodes["Principled BSDF"]
        em.node_tree.links.new(n.outputs[0], g.inputs["Base Color"])
        g.inputs["Roughness"].default_value = .05
        v, tr, uv, _ = e.ball(32, 64)
        o = solid("eye%d" % i, v, tr, (uv - (e.page - M.EYE_HALF)) / (2 * M.EYE_HALF))
        o.data.materials.append(em)
        o["page"] = uv.ravel().tolist()
        more.append(o)
    f = CACHE / name / "teeth.png"
    cv2.imwrite(str(f), (np.clip(teeth_picture(who), 0, 1)[..., ::-1] * 255 + .5).astype(np.uint8))
    v, tr, uv = teeth_strip(F, z["v"])
    left, low, right, high = M.TEETH
    o = solid("teeth", v, tr, np.stack([(high - uv[..., 1]) / (high - low), (uv[..., 0] - left) / (right - left)], -1))
    tm = bpy.data.materials.new("teeth")
    tm.use_nodes = True
    n = tm.node_tree.nodes.new("ShaderNodeTexImage")
    n.image = picture(f)
    g = tm.node_tree.nodes["Principled BSDF"]
    tm.node_tree.links.new(n.outputs[0], g.inputs["Base Color"])
    g.inputs["Roughness"].default_value = .3
    o.data.materials.append(tm)
    o["page"] = uv.ravel().tolist()
    more.append(o)
    return head, more


def look(name, size=620, turns=((0, 0), (-38, 5), (-90, 0)), samples=12):
    import face_build as B
    B.studio(samples)
    scene(name)
    out = []
    for i, (a, b) in enumerate(turns):
        f = CACHE / name / ("look%d.png" % i)
        B.shoot(f, a, b, size, at=(0, -5, 5), wide=.42)
        out.append(cv2.imread(str(f)))
    cv2.imwrite(str(CACHE / name / "look.png"), np.concatenate(out, 1))
    say("looked")


# ---- light into the picture --------------------------------------------------------------------------------------
BARE = np.array([.60, .56, .43])                # the middling hide the light is caught with


def bake(name, samples=int(os.environ.get("FACES_SAMPLES", 48))):
    import bpy
    import face_build as B
    s = B.studio(samples)
    s.cycles.use_denoising = False
    head, more = scene(name)
    s.render.bake.margin = 0
    s.render.bake.use_clear = False
    img = bpy.data.images.new("lit", PAGE, PAGE, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    for ob in [head] + more:
        for m in ob.data.materials:
            t = m.node_tree.nodes.new("ShaderNodeTexImage")
            t.name, t.image = "lit", img
            m.node_tree.nodes.active = t
            if ob is not head:
                m.node_tree.nodes["Principled BSDF"].inputs["Specular IOR Level"].default_value = 0
        if "page" in ob:
            l = ob.data.uv_layers.new(name="page")
            l.data.foreach_set("uv", np.array(ob["page"], np.float32))
            ob.data.uv_layers.active = l
            ob.data.uv_layers["UVMap"].active_render = True
    for ob in [head] + more:
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.bake(type="COMBINED", margin=0, use_clear=False)
    out = np.zeros(PAGE * PAGE * 4, np.float32)
    img.pixels.foreach_get(out)
    np.save(CACHE / name / "lit.npy", out.reshape(PAGE, PAGE, 4)[::-1])
    say("lit")


# ---- colour -------------------------------------------------------------------------------------------------------
LIGHT = np.array([.299, .587, .114])


def lightness(c):
    return c @ LIGHT


def lit(coat, r):
    """What painted_guise.gdshader does with a colour under more or less light."""
    r = np.where(r < 1.25, r, 1.25 + (r - 1.25) * .35)[..., None]
    c = coat * r
    return c + (1 - c) * np.clip((r - 1) * .12, 0, .35)


def painted_as(body):
    return json.loads((ROOT / "game/art/painted/looks.json").read_text())[body]


def coat_of(who, body):
    """Marking, hide and pale colours as this one comes."""
    if who.get("coat"):
        return [np.array(v) for v in who["coat"]]
    if not who.get("hide"):
        was = painted_as(body)
        three = [np.array(was[k]) for k in ("mark", "skin", "pale")]
    else:
        three = [colour_of(h) for h in lists()["hides"][entry("hides", who["hide"])][1:]]
    if who.get("mark"):
        three[0] = colour_of(lists()["markings"][entry("markings", who["mark"])][1])
    return three


def square(at, half, more=0):
    y, x = np.mgrid[0:PAGE, 0:PAGE]
    u, v = (x + .5) / PAGE, 1 - (y + .5) / PAGE
    return (u - at[0]) / half, (v - at[1]) / half


def healed(z, dots, pic):
    """The two sides of the picture's one cut, down the middle of the chin and throat, brought to the same light and hue."""
    from scipy.spatial import cKDTree
    q, uv, p = z["q"], z["uv"], z["p"]
    a, b = q.ravel(), np.roll(q, -1, 1).ravel()
    ua, ub = uv.reshape(-1, 2), np.roll(uv, -1, 1).reshape(-1, 2)
    turn = a > b
    lo, hi = np.where(turn, b, a), np.where(turn, a, b)
    ulo, uhi = np.where(turn[:, None], ub, ua), np.where(turn[:, None], ua, ub)
    o = np.lexsort((hi, lo))
    two = np.nonzero((lo[o][1:] == lo[o][:-1]) & (hi[o][1:] == hi[o][:-1]))[0]
    i, j = o[two], o[two + 1]
    cut = np.abs(ulo[i] - ulo[j]).max(1) > 1e-3
    i, j = i[cut], j[cut]
    at_ = (p[lo[i]] + p[hi[i]]) / 2
    full = np.where(dots.hit[..., None], pic, 0).astype(np.float32)
    have = dots.hit.astype(np.float32)
    r_ = (0, 0), 3.0
    mean = cv2.GaussianBlur(full, *r_) / np.maximum(cv2.GaussianBlur(have, *r_), 1e-3)[..., None]

    def seen(k):
        u = (ulo[k] + uhi[k]) / 2 * PAGE
        return mean[np.clip(PAGE - u[:, 1], 0, PAGE - 1).astype(int), np.clip(u[:, 0], 0, PAGE - 1).astype(int)]
    apart = np.log(np.maximum(seen(i), .01) / np.maximum(seen(j), .01))
    d = np.linalg.norm(at_[:, None] - at_[None], axis=2)
    w = np.exp(-(d / .5) ** 2)
    apart = (w @ apart) / w.sum(1)[:, None]
    # Which side is which: by the middle of the piece each edge belongs to.
    side = np.sign(p[q[i // 4]].mean(1)[:, 0])
    where = dots.of(p)
    far, near = cKDTree(at_).query(where, workers=-1)
    much = -.5 * apart[near] * (side[near] * np.sign(where[:, 0]))[:, None] * np.exp(-(far / 1.6) ** 2)[:, None]
    out = pic.copy()
    out[dots.y, dots.x] = np.clip(out[dots.y, dots.x] * np.exp(np.clip(much, -.4, .4)), 0, 1)
    say("the cut down the throat: the two sides were up to %.0f %% apart" % (np.abs(apart).max() * 100))
    return out


def finish(name):
    """The game's colours: the light calmed and brushed, the hide and its markings laid on, wet light in the eyes."""
    from face_build import brushed, painted, spread, to_picture
    from thoom_marks import tones
    who, body = person(name)
    F = form_of(who, body)
    z = np.load(CACHE / name / "form.npz")
    dots = Dots(z["q"], z["uv"], PAGE)
    lit_ = np.load(CACHE / name / "lit.npy")[..., :3].astype(np.float32)
    small = lambda f, flag=0: cv2.resize(cv2.imread(str(CACHE / name / f), flag), (PAGE, PAGE), interpolation=cv2.INTER_AREA)
    hide = small("hide.png").astype(np.float32) / 255 * dots.hit
    full = spread(np.maximum(lit_, 0), dots.hit)
    # One bright speck lights nothing: calm the grain of the light, keep its edges.
    top = np.percentile(full[dots.hit], 99.7, axis=0)
    full = np.minimum(full, top * 1.15)
    for _ in range(2):
        full = cv2.bilateralFilter(full.astype(np.float32), 5, .10, 1.6)
    on = hide > .95
    mid = np.median(lightness(full[on]))
    pic = to_picture(full * (float(who.get("bright", .245)) / mid)).astype(np.float32)
    # Clarity: broad forms first, then the fine edges, as a painter puts them.
    L = lightness(pic)
    for wide, much in ((26, .35), (6, .40)):
        d = np.clip(L - cv2.GaussianBlur(L, (0, 0), wide), -.10, .16)
        pic = np.clip(pic * (1 + much * d / np.maximum(L, .08))[..., None], 0, 1)
    # The brush drags the dark out of so small a thing as a nostril.
    nose = np.linalg.norm(dots.of(z["p"]) * [1, 1, 1] - F.nose()[0] * np.where(dots.of(z["p"])[:, :1] < 0, [[-1, 1, 1]], [[1, 1, 1]]), axis=1)
    here = dots.picture(np.exp(-(nose / 1.5) ** 4).astype(np.float32))[..., None]
    pic = healed(z, dots, pic * here + painted(pic.astype(np.float32), .42) * (1 - here))
    L = lightness(pic)
    grain = L / np.median(L[on]) * who.get("level", 1.0)
    fine = small("marks.png", -1).astype(np.float32) / 65535
    fine = fine / np.maximum(cv2.GaussianBlur(fine, (0, 0), 3.5), .05)
    grain = grain * np.clip(fine, .55, 1.35) ** who.get("bite", .75)
    grain = np.where(grain < 1, grain, 1 + (grain - 1) * .50)          # as far from dark to bright as the painted heads go
    grain = np.clip(grain, .32, 1.98)
    if who.get("calm"):             # a white marking in the sun has no room left to be brighter
        from thoom_marks import common, tones
        cd, ck = common(PAGE)
        kind = dict(lists()["hide_patterns"])[who["pattern"]]
        white = 1 - step(cd.picture(tones(body_of(name), ck, (kind,))[kind].astype(np.float32)), .15, .5)
        grain = grain * (1 - who["calm"] * white)
    turn = (pic / np.maximum(L, .02)[..., None]) / (BARE / lightness(BARE))
    turn = cv2.GaussianBlur(np.clip(1 + (turn - 1) * who.get("hues", .85), .6, 1.6).astype(np.float32), (0, 0), 1.6)
    # Light comes through a thin lid the colour of a lamp. A little of that is enough.
    lids = small("lids.png").astype(np.float32)[..., None] / 255
    turn = 1 + (turn - 1) * (1 - .85 * lids)
    grain = grain * (1 - lids[..., 0]) + np.minimum(grain, 1.02) * lids[..., 0]
    # Cream in the light, a cooler green in the shade.
    lean = np.clip((grain - 1) / .4, -1, 1)[..., None]
    turn = turn * (1 + lean * np.array([.035, .008, .02]) * np.where(lean > 0, 1.0, .8) - np.maximum(-lean, 0) * np.array([.03, -.015, 0]))
    pit = pits(name)
    grain, turn = grain * (1 - pit[..., 0]) + .33 * pit[..., 0], turn * (1 - pit) + np.array([.97, 1.03, .92]) * pit
    # Hide and markings.
    mark, skin, pale = coat_of(who, body_of(name))
    from thoom_marks import common
    cd, ck = common(PAGE)
    kind = dict(lists()["hide_patterns"])[who["pattern"]] if who.get("pattern") else who.get("painted")
    tone = cd.picture(tones(body_of(name), ck, (kind,))[kind].astype(np.float32)) if kind else np.full((PAGE, PAGE), .5, np.float32)
    if who.get("pattern"):          # its markings are laid on in the game: the picture has the bare hide
        tone = np.full((PAGE, PAGE), .5, np.float32)
    tone = tone[..., None]
    coat = np.where(tone < .5, mark + (skin - mark) * np.clip(tone * 2, 0, 1), skin + (pale - skin) * np.clip(tone * 2 - 1, 0, 1))
    out = np.clip(lit(coat, grain) * turn, 0, 1)
    inner = pic / np.median(L[on]) * who.get("level", 1.0) * .50
    inner = np.maximum(inner, (.17, .085, .07))                         # no mouth is so dark that it is a hole
    out = out * hide[..., None] + inner * (1 - hide[..., None])
    look = np.zeros((PAGE, PAGE, 4), np.float32)
    look[..., 1], look[..., 3] = hide, grain / 2
    gain = float(who.get("bright", .245)) / mid
    # The eyes: their own light, then the glints that make them alive.
    for i, side in enumerate((1, -1)):
        e = Eye(F, side, who)
        x, y = square(e.page, M.EYE_HALF)
        m = (np.abs(x) < 1.03) & (np.abs(y) < 1.03) & ~dots.hit
        d = e.way(np.clip(x, -1.05, 1.05), np.clip(y, -1.05, 1.05))
        c = to_picture(lit_ * gain * who.get("eye_light", 1.08)).astype(np.float32)
        bare, t, pupil = eye_picture(e, who, 440)
        half = 220
        put = lambda a: cv2.remap(a.astype(np.float32), ((x + 1) * half - .5).astype(np.float32), ((1 - y) * half - .5).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        bare, t, pupil = put(bare), put(t), put(pupil)
        # No white is whiter than the light on it, nor does it lose its warmth there.
        bright = lightness(c)[..., None]
        calm = np.where(bright > .68, .68 + (bright - .68) * .45, bright)
        ivory = calm * (np.array(who.get("white", (.84, .745, .615))) / lightness(np.array(who.get("white", (.84, .745, .615)))) * .55 + .45 * c / np.maximum(bright, .02))
        c = c + (ivory - c) * step(t, .98, 1.06)[..., None]
        lost = c.max(2) < .01
        c = np.where(lost[..., None], bare * .35, np.maximum(c, bare * .30))
        # The lid's shadow over the top of the ball.
        a, phi, _ = F.around(e.at * [side, 1, 1] + (d * [side, 1, 1]).reshape(-1, 3) * F.r) if side > 0 else F.around((e.at + d.reshape(-1, 3) * F.r))
        near = np.radians(F.opening(phi) - a).reshape(PAGE, PAGE) * F.r
        c = c * (1 - .42 * np.exp(-(np.maximum(near, 0) / .55) ** 2) * (1 + .5 * np.sin(np.radians(phi)).reshape(PAGE, PAGE)).clip(.3, 1.4))[..., None].clip(.2, 1)
        up = unit(np.array([0, 1, 0]) - e.gaze * e.gaze[1])
        across = np.cross(up, e.gaze)
        gx, gy = d @ across, d @ up
        ir = np.sin(np.radians(e.iris))
        # A window high on the lamp's side, its paler echo across from it, and a wet line along the lower lid.
        wx, wy, wr = who.get("glint", (-.40, .42, .20))
        q = np.exp(-(((gx / ir - wx) / wr) ** 2 + ((gy / ir - wy) / (wr * 1.15)) ** 2) ** 2.2)
        q2 = .30 * np.exp(-(((gx / ir - .40) / .20) ** 2 + ((gy / ir + .46) / .11) ** 2))
        sky = .10 * step(gy / ir, .25, 1.25) * (1 - .4 * pupil)
        wet = .34 * np.exp(-((near - .16) / .10) ** 2) * step(-np.sin(np.radians(phi)).reshape(PAGE, PAGE), .1, .8)
        for w, col in ((sky, (.86, .86, .78)), (q2, (.85, .90, .72)), (wet, (.98, .93, .86)), (q * .96, (1, .985, .95))):
            c = c + (np.array(col) - c) * np.clip(w, 0, 1)[..., None]
        out[m] = c[m]
        iris = step(1.03 - t, 0, .05) * (1 - pupil) * (1 - np.clip(q * 1.3 + q2, 0, 1))
        look[m] = np.stack([0 * t, 0 * t, iris, np.full_like(t, .5)], -1)[m]
        was_eyes = np.median(out[m & (iris > .9)], 0)
    left, low, right, high = M.TEETH
    x, y = square(((left + right) / 2, (low + high) / 2), 1)
    m = (np.abs(x) < (right - left) / 2 + .004) & (np.abs(y) < (high - low) / 2 + .004)
    teeth = to_picture(lit_ * gain * 1.2)
    hit = teeth.max(2) > .004
    teeth = np.maximum(spread(teeth, hit | ~m), (.17, .085, .07))
    out[m], look[m] = teeth[m], (0, 0, 0, .5)
    known_ = dots.hit | m | (look[..., 2] > 0) | np.any([(np.hypot(*square(e_, M.EYE_HALF)) < 1.03) for e_ in M.EYES], 0)
    out = spread(out.astype(np.float32), known_)
    look = spread(look, known_)
    cv2.imwrite(str(CACHE / name / "color.png"), (np.clip(out, 0, 1)[..., ::-1] * 255 + .5).astype(np.uint8))
    cv2.imwrite(str(CACHE / name / "parts.png"), (np.clip(look[..., [2, 1, 0, 3]], 0, 1) * 255 + .5).astype(np.uint8))
    three = lambda v: [round(float(q), 4) for q in v]
    was = dict(skin=three(skin), mark=three(mark), pale=three(pale), eyes=three(was_eyes), shade=round(float(lightness(skin)), 4))
    (CACHE / name / "was.json").write_text(json.dumps(was))
    say("finished: light on the hide %s" % np.percentile(grain[on], [1, 10, 50, 90, 99]).round(2), was)


# ---- the game's model ---------------------------------------------------------------------------------------------
BUDGET = 3860                                   # triangles of skin, before eyes and teeth


def to_game(body, p):
    return p * np.array([-1, 1, -1]) * .01 * body.get("size", 1.0) + np.array(body["at"])


def crown(body):
    """Where the crests' roots are on the painted head, and how deep in it each is, for the crests of this body."""
    from scipy.spatial import cKDTree
    from face_glb import meshes
    from lib import A, pm
    path = A / "hair" / (body + "_bald.glb")
    if path.exists():
        skull = [(p, t) for _, p, t in meshes(path)]
    else:
        _, _, _, t, _, p = pm.load(A / (body + ".glb"))
        skull = [(p, t)]
    P, Nn = [], []
    w = np.random.default_rng(0).dirichlet((1, 1, 1), 12)
    for p, t in skull:
        n = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
        P.append(np.einsum("kc,tcu->tku", w, p[t]).reshape(-1, 3)), Nn.append(np.repeat(n / np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None], 12, 0))
    P, Nn = np.concatenate(P), np.concatenate(Nn)
    tree = cKDTree(P)
    out = []
    for k in (31, 32, 33, 34):
        v = np.unique(meshes(A / "hair" / ("%s_%d.glb" % (body, k)))[0][1].round(5), axis=0)
        d, i = tree.query(v)
        deep = ((v - P[i]) * Nn[i]).sum(1)
        ok = (np.abs(deep) < .006) & (d < .008)
        out.append(np.c_[v[ok], deep[ok]])
    return np.concatenate(out)


def hang(F, body, name):
    """The small move that brings every crest from the painted crown, which looks aside, to this even one: three rows of four."""
    from scipy.optimize import least_squares
    roots = crown(name)
    v, deep = roots[:, :3], roots[:, 3]
    at_, size = np.array(body["at"]), .01 * body.get("size", 1.0)
    mid = v.mean(0)

    def move(x):
        a, b, c = x[:3]
        ry = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
        rx = np.array([[1, 0, 0], [0, np.cos(b), -np.sin(b)], [0, np.sin(b), np.cos(b)]])
        rz = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
        m = ry @ rx @ rz * (1 + x[6])
        return m, mid + x[3:6] - m @ mid

    def miss(x):
        m, t = move(x)
        q = (v @ m.T + t - at_) / size * np.array([-1, 1, -1])
        # On the skin, and upright along the middle of the head: a round crown alone would let them turn any way they like.
        flat = m @ thin
        return np.r_[(F.inside(q) * size * 100 - deep * 100), flat[1:] * 3000, (m @ heart + t - at_)[0] * 1e5, x[6] * 200, x[1] * 6]
    # A crest is thin: across which way, says how far aside it runs and leans.
    from face_glb import meshes
    from lib import A
    fins = [np.unique(np.concatenate([p for _, p, _ in meshes(A / "hair" / ("%s_%d.glb" % (name, k)))]).round(5), axis=0) for k in (32, 33, 34)]
    heart = np.mean([p.mean(0) for p in fins], 0)
    thin = np.linalg.eigh(sum(np.cov((p - p.mean(0)).T) for p in fins))[1][:, 0]
    thin *= np.sign(thin[0])
    x = least_squares(miss, np.r_[np.arctan2(thin[2], thin[0]), 0, 0, at_[0] - mid[0], 0, 0, 0], loss="soft_l1").x
    m, t = move(x)
    left = miss(x)[:len(v)]
    say("crests turned %.0f degrees, %.1f %% larger; their roots miss the crown by %.1f mm (middle one), %.1f (one in twenty)" % (np.degrees(x[0]), x[6] * 100, np.median(np.abs(left)) * 10, np.percentile(np.abs(left), 95) * 10))
    return np.c_[m, t]


def small(name):
    """The fine head brought down to the budget: places, triangles, picture corners."""
    import bpy
    uv, canon, q = M.layout()
    z = np.load(CACHE / name / "form.npz")
    n = len(canon)
    p = z["p"][:n]                                # dividing keeps the first places first
    ring, line, seen = M.lines_and_rings()
    who, body = person(name)
    F = form_of(who, body)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    me = bpy.data.meshes.new("low")
    me.from_pydata(p.tolist(), [], q.tolist())
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", uv.astype(np.float32).ravel())
    ob = bpy.data.objects.new("low", me)
    bpy.context.scene.collection.objects.link(ob)
    k = K.Places(F, p, canon, ring, line, seen)
    # What must stay sharp: the lids' edge, the lips and their corners, the nose.
    keep = .02 + .04 * step(p[:, 2], -4, 6)
    keep = np.maximum(keep, .75 * np.exp(-(k.past / .5) ** 2) * (k.off < 2.5))
    keep = np.maximum(keep, .16 * np.exp(-(np.maximum(k.past, 0) / 2.6) ** 2) * (k.off < 3))
    keep = np.maximum(keep, .40 * np.exp(-(k.lip / .55) ** 2) * (ring < 5))
    keep = np.maximum(keep, .62 * np.exp(-(k.nose / .85) ** 2))
    keep = np.maximum(keep, .10 * np.exp(-(k.lip / 2.5) ** 2) * (k.along > .8))
    keep = np.where(seen < .5, .02, keep)
    keep = np.where((seen < .5) & (ring < 0) & (ring > -1.5), .25, keep)
    keep = np.where(ring > 58.5, .35, np.where(ring > 53, .015, keep))
    c = uv.reshape(-1, 2).round(5)
    corner = np.unique(np.c_[q.ravel(), c], axis=0)
    ids, count = np.unique(corner[:, 0].astype(int), return_counts=True)
    keep[ids[count > 1]] = np.maximum(keep[ids[count > 1]], .8)
    g = ob.vertex_groups.new(name="free")
    for i, w in enumerate(np.clip(keep, 0, 1)):
        g.add([i], float(w), "REPLACE")
    t = ob.modifiers.new("t", "TRIANGULATE")
    t.quad_method = "SHORTEST_DIAGONAL"
    d = ob.modifiers.new("d", "DECIMATE")
    d.ratio = who.get("budget", BUDGET) / (2 * len(q))
    d.vertex_group, d.vertex_group_factor, d.invert_vertex_group = "free", 6, True
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    v = np.zeros(len(ev.vertices) * 3)
    ev.vertices.foreach_get("co", v)
    f = np.zeros(len(ev.loops), int)
    ev.loops.foreach_get("vertex_index", f)
    u = np.zeros(len(ev.loops) * 2)
    ev.uv_layers[0].data.foreach_get("uv", u)
    return v.reshape(-1, 3), f.reshape(-1, 3), u.reshape(-1, 3, 2)


def relief_of(name, v, f, uv, tan, nor):
    """The fine head's own shape, as the small one needs it told: which way the skin faces at each dot."""
    from face_field import _raster
    z = np.load(CACHE / name / "form.npz")
    dots = Dots(z["q"], z["uv"], PAGE)
    n = dots.of(normals(z["p"], z["q"]))
    h = cv2.imread(str(CACHE / name / "height.png"), -1).astype(np.float32) / 65535 * .4
    h = cv2.resize(h, (PAGE, PAGE), interpolation=cv2.INTER_AREA)
    at_ = dots.picture(dots.of(z["p"]).astype(np.float32))
    gx, gy, hx, hy = np.gradient(at_, axis=1), np.gradient(at_, axis=0), np.gradient(h, axis=1), np.gradient(h, axis=0)
    gx, gy, hx, hy = (dots.take(k) for k in (gx, gy, hx, hy))
    a, b, c = (gx * gx).sum(1), (gx * gy).sum(1), (gy * gy).sum(1)
    det = np.maximum(a * c - b * b, 1e-10)
    slope = ((c * hx - b * hy) / det)[:, None] * gx + ((a * hy - b * hx) / det)[:, None] * gy
    n = n - np.clip(slope, -.7, .7) * .8
    n /= np.linalg.norm(n, axis=1)[:, None]
    world = dots.picture(n.astype(np.float32))
    t = uv.copy()
    t[..., 1] = 1 - t[..., 1]
    tri = np.full((PAGE, PAGE), -1, np.int32)
    wa, wb = np.zeros((PAGE, PAGE), np.float32), np.zeros((PAGE, PAGE), np.float32)
    _raster(t * PAGE, PAGE, tri, wa, wb)
    hit = tri >= 0
    k, w = tri[hit], np.stack([1 - wa[hit] - wb[hit], wa[hit], wb[hit]], 1)[..., None]
    N, T, s = (nor[k] * w).sum(1), (tan[k][..., :3] * w).sum(1), tan[k][:, 0, 3]
    want = world[hit]
    B = np.cross(N, T) * s[:, None]
    r = np.stack([(want * T).sum(1), (want * B).sum(1), (want * N).sum(1)], 1)
    r[:, 2] = np.maximum(r[:, 2], .15)
    r /= np.linalg.norm(r, axis=1)[:, None]
    out = np.zeros((PAGE, PAGE, 3), np.float32)
    out[hit] = r * .5 + .5
    from face_build import spread
    out = spread(out, hit)
    pit = pits(name)
    out = out * (1 - pit) + np.array([.5, .5, 1]) * pit
    for e in M.EYES:
        out[np.hypot(*square(e, M.EYE_HALF)) < 1.03] = (.5, .5, 1)
    left, low, right, high = M.TEETH
    x, y = square(((left + right) / 2, (low + high) / 2), 1)
    out[(np.abs(x) < (right - left) / 2 + .004) & (np.abs(y) < (high - low) / 2 + .004)] = (.5, .5, 1)
    return out


def linen(name):
    """The inner edge of the figure's collar, where the painted neck met it, all round: for every 5 degrees from the nape its
    height and how far it is from the middle of the neck. Painted collars are not the same on both sides."""
    from face_cut import colours
    from lib import A, pic, pm
    who, body = person(name + "_1")
    uv, j, w, t, bones, p = pm.load(A / (name + ".glb"))
    head = (w * (j == bones.index("Head"))).sum(1)
    c = p[t].mean(1)
    gone = body["cut"](c, colours(pic(name), uv[t]), head[t].mean(1))
    key = np.unique(p.round(5), axis=0, return_inverse=True)[1].ravel()
    a, b = np.zeros(key.max() + 1, bool), np.zeros(key.max() + 1, bool)
    a[key[t[gone]]], b[key[t[~gone]]] = True, True
    q = p[(a & b)[key]]
    q = q[(q[:, 1] > body["scraps"] - .03) & (q[:, 1] < body["top"] + .02)]
    x, z, _ = body["neck"]
    turn, r = np.degrees(np.arctan2(q[:, 0] - x, q[:, 2] - z)), np.hypot(q[:, 0] - x, q[:, 2] - z)
    at_ = np.arange(-180, 180, 5)
    out = np.zeros((72, 2))
    for i, k in enumerate(at_):
        far = np.abs((turn - k + 180) % 360 - 180)
        # As far in as the innermost cloth. Where a body says "deep", as far down as the lowest, or one looks past the
        # neck into the clothes; elsewhere no deeper than the cloth, or it comes through when an arm swings.
        some = far < 20
        m = np.exp(-(far / 9) ** 2) * np.exp(-(np.maximum(r - r[some].min() - .003, 0) / .006) ** 2)
        # Where a throat is open the skin spreads out and down behind the cloth, or it ends in the air before it.
        wide = np.exp(-(far / 12) ** 2) * (r < np.percentile(r[some], 75) + .001)
        spread_ = float(step(abs(k), *body.get("spread", (400, 401))))
        low = np.exp(-(far / 11) ** 2) * np.exp(-(np.maximum(q[:, 1] - q[some, 1].min(), 0) / .008) ** 2)
        a, b = (q[:, 1] * m).sum() / m.sum(), (q[:, 1] * low).sum() / low.sum() - .004
        deep = max([float(step(k, one[0] - 15, one[0] + 5) * step(-k, -one[1] - 15, -one[1] + 5)) for one in body.get("deep", [])] + [0])
        out[i] = a + (b - a) * deep - .008 * spread_, (r * m).sum() / m.sum() * (1 - spread_) + ((r * wide).sum() / wide.sum() - .003) * spread_
    from scipy.ndimage import gaussian_filter1d
    return at_, gaussian_filter1d(out, 1.2, axis=0, mode="wrap")


def to_linen(body, name, P, ring):
    """The last of the neck brought to the collar it stands in, whatever its shape; the neck above stays as it is."""
    at_, edge = linen(name)
    x, z, _ = body["neck"]
    d = P[:, [0, 2]] - [x, z]
    r, turn = np.hypot(*d.T), np.degrees(np.arctan2(d[:, 0], d[:, 1]))
    want = np.stack([np.interp(turn, np.r_[at_, 180], np.r_[edge[:, k], edge[0, k]]) for k in (0, 1)], 1)
    foot = np.array(body["foot"])
    was = np.stack([np.interp(np.abs(turn), foot[:, 0], foot[:, k]) for k in (1, 2)], 1)
    if body.get("most"):            # an open hood stands off at the sides: the neck leans that way, but not up over its edge
        side = 1 - step(np.abs(turn), 105, 135)
        for k, far in enumerate(body["most"]):
            want[:, k] += (np.minimum(want[:, k], was[:, k] + far) - want[:, k]) * side
    w = step(ring, 50, 59.5) * step(np.abs(turn), *body.get("meet", (-2, -1)))
    P = P.copy()
    P[:, 1] += (want[:, 0] - .005 - was[:, 0]) * w
    P[:, [0, 2]] += d / np.maximum(r, 1e-6)[:, None] * ((want[:, 1] + .0015 - was[:, 1]) * w)[:, None]
    if body.get("flare"):           # and widens towards it from a little way up, or one looks down a slit beside it
        d = P[:, [0, 2]] - [x, z]
        r = np.maximum(np.hypot(*d.T), 1e-6)
        k = 1 - step(P[:, 1] - want[:, 0], .003, body["flare"])
        P[:, [0, 2]] += d / r[:, None] * (np.maximum(want[:, 1] - .001 - r, 0) * k * (ring > 34) * .92)[:, None]
    say("the neck's end moved up to %.0f mm to meet the collar" % (np.abs((want - was) * w[:, None]).max() * 1000))
    return P


def game(name):
    from face_build import smooth_normals, tangents
    from face_glb import write
    who, body = person(name)
    F = form_of(who, body)
    v, f, uv = small(name)
    z = np.load(CACHE / name / "form.npz")
    flat = smooth_normals(v, f)
    tan, nor = tangents(v, f, uv, flat)
    relief = relief_of(name, v, f, uv, tan, nor)
    skin = len(v)
    V, FF, UV, NN, TT = [v], [f], [uv], [nor], [tan]

    def add(p, t, u, n):
        tt, nn = tangents(p, t, u, n)
        FF.append(t + sum(len(k) for k in V)), V.append(p), UV.append(u), NN.append(nn), TT.append(tt)
    for side in (1, -1):
        add(*Eye(F, side, who).ball(7, 18))
    p, t, u = teeth_strip(F, z["v"], 13)
    add(p, t, u, smooth_normals(p, t))
    v, f = np.concatenate(V), np.concatenate(FF)
    uv, nor, tan = np.concatenate(UV), np.concatenate(NN), np.concatenate(TT)
    P = to_game(body, v)
    from scipy.spatial import cKDTree
    ring = M.lines_and_rings()[0]
    P[:skin] = to_linen(body, body_of(name), P[:skin], ring[cKDTree(z["p"][:len(ring)]).query(v[:skin])[1]])
    turn = np.array([-1, 1, -1.])
    tan = tan.copy()
    tan[..., :3] *= turn
    # At the collar it goes with the collar, and from there up more and more with the head.
    x_, z_, _ = body["neck"]
    turn_ = np.degrees(np.arctan2(np.abs(P[:, 0] - x_), P[:, 2] - z_))
    low = np.interp(turn_, *np.array(body["foot"]).T[:2])
    first = np.interp(turn_, *np.array(body["foot"]).T[[0, 3]])
    head = first + (1 - first) * step(P[:, 1], low, body["follow"])
    head[skin:] = 1
    OUT.mkdir(parents=True, exist_ok=True)
    write(OUT / (name + ".glb"), "Face", P, f, uv, nor * turn, tan, head, body["rest"])
    cv2.imwrite(str(OUT / (name + "_relief.jpg")), (np.clip(relief, 0, 1)[..., ::-1] * 255 + .5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 92])
    cv2.imwrite(str(OUT / (name + "_color.jpg")), cv2.imread(str(CACHE / name / "color.png")), [cv2.IMWRITE_JPEG_QUALITY, 93])
    cv2.imwrite(str(OUT / (name + "_look.png")), cv2.imread(str(CACHE / name / "parts.png"), -1), [cv2.IMWRITE_PNG_COMPRESSION, 9])
    was = json.loads((CACHE / name / "was.json").read_text())
    comes = dict(who.get("comes", {}))
    for field, key, mine in (("skin", "hides", "hide"), ("pattern", "hide_patterns", "pattern"), ("mark", "markings", "mark"), ("eyes", "eyes", "eyes"), ("tone", "crests", "tone")):
        if who.get(mine):
            comes[field] = entry(key, who[mine]) + 1
    known(name, dict(was, comes=comes, hang=hang(F, body, body_of(name)).round(5).ravel().tolist()))
    say("%d triangles in all, %d of them skin" % (len(f), len(FF[0])))


def known(name, more):
    """What is known of a face, for game/face.gd and guise.gd."""
    import fcntl
    path, k = OUT / (body_of(name) + ".json"), name.rsplit("_", 1)[1]
    with open(path, "a+") as f:
        fcntl.flock(f, fcntl.LOCK_EX)           # several heads may be building at once
        f.seek(0)
        all_ = json.loads(f.read() or "{}")
        all_[k] = more
        f.seek(0), f.truncate()
        f.write("{\n" + ",\n".join("\t%s: %s" % (json.dumps(n), json.dumps(all_[n])) for n in sorted(all_, key=int)) + "\n}\n")


if __name__ == "__main__":
    who, steps = sys.argv[1], sys.argv[2:] or ["form", "bake", "finish", "game"]
    for s in steps:
        globals()[s](who)
