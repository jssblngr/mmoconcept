"""Simple hair for the pictures, so each man can be judged as a person. Kept apart from the heads, which are bald.

    python3 tools/looks/face_hair.py human_m_1

A shell is lifted off the head's own skin where hair grows, single hairs are drawn on it, it is lit like the
head, and its thin edges are cut out by the picture. The game's real hairstyles are another piece of work.
"""
import sys

import bpy
import cv2
import numpy as np
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree

import face_build as B
import face_field as F
import face_mesh as M
import face_paint as K
from face_glb import write
from face_skin import Surface, grow, hairline

PAGE = 1024
HAIR = {
    # Close coils, cut round and even. / Long black hair drawn up into a knot. / What is left, white and a little long.
    "human_m_1": dict(lift=.85, start=-.10, slope=.7, tris=1300, n=0),
    "human_m_2": dict(lift=.62, start=-.05, slope=.8, tris=1200, n=15000),
    "human_m_3": dict(lift=1.0, start=-.15, slope=1.1, tris=1300, n=12000),
}


def thickness(name, c):
    """How far hair stands off the skin, in centimetres, and how dense it is (0..1)."""
    k = HAIR[name]
    line = K.SKIN[name]["line"]
    w, d = hairline(c, *line[:3], recede=line[3])
    # Not on the ears, nor under them.
    x, y, z = np.abs(c[:, 0]), c[:, 1], c[:, 2]
    d = np.minimum(d, 9)
    rise = F.step(d, k["start"], k["start"] + k["slope"] * 2)
    lift = k["lift"] * rise
    full = F.step(d, k["start"] - .2, k["start"] + .5)
    if name == "human_m_1":
        lift *= .35 + .65 * F.step(y, 1, 7) * F.step(z, -15, -8)          # shorter at the sides and behind
    if name == "human_m_3":
        # Bare from the brow to the crown, thick at the sides and behind.
        edge = 4.6 + .5 * F.noise(c, 1.3, 86, 2)
        bald = F.step(edge - x, -.3, 1.1) * F.step(z + 11.5, 0, 2.5) * F.step(y, 3, 5)
        lift = lift * (1 - .9 * bald) + .55 * F.step(x, 5, 6.5) * F.step(-6.5 - z, 0, 3) * F.step(3 - y, 0, 5) * rise
        full = full * (1 - .93 * bald)
        lift = lift * (.18 + .82 * F.step(9.6 - y, 0, 4.5)) * (.2 + .8 * F.step(z, -15.5, -8))        # flat towards the crown
    # Clear of the ears by a finger's breadth.
    L = M.build()
    e = np.zeros(20000)
    for side in "lr":
        i, dd = B.S.target("ears/%s-ear-wing-incr" % side)
        e[i] = np.linalg.norm(dd, axis=1)
    tips = L["canon"][e[L["use"]] > .012]
    ear = 1 - F.step(cKDTree(tips).query(c, distance_upper_bound=2, workers=-1)[0].clip(0, 2), .18, .45)
    full = full * (1 - ear)
    lift = lift * (1 - ear)
    return lift, full, d


def build(name):
    L = M.build()
    cf, q, uv = F.fine(L["canon"], "canon")
    z = np.load(M.CACHE / name / "form.npz")
    base = z["p"]
    n = F.normals(base, q)
    lift, full, d = thickness(name, cf)
    dots = F.Dots(q, uv)
    c = dots.of(cf)
    r = np.random.default_rng(3)
    s = Surface(cf, F.normals(cf, q))
    hairs = K.Hairs(dots, c)
    _, fd, dd = thickness(name, c)
    pic = np.zeros((len(c), 3)) + K.SKIN[name]["hair"]
    if name == "human_m_1":
        # Tight coils: little packed knots of light and dark.
        a, _ = F.cells(c, .30, 81)
        b, _ = F.cells(c, .17, 82)
        coil = F.bump(a[:, 0], .55) * .7 + F.bump(b[:, 0], .5) * .5
        pic = pic * (.55 + .95 * coil + .25 * F.noise(c, .9, 83, 2))[:, None]
        height = (.13 * F.bump(a[:, 0], .55) + .07 * F.bump(b[:, 0], .5))
        edge = fd + .55 * (F.bump(b[:, 0], .6) - .55) + .25 * F.noise(c, .12, 84, 2)
        alpha = F.step(edge, .30, .55)
        height = dots.picture(height.astype(np.float32))
        alpha = dots.picture(alpha.astype(np.float32))
        pic = dots.picture(pic.astype(np.float32))
    else:
        # Hairs one by one, combed the way each man wears it.
        want = HAIR[name]["n"]
        i = r.choice(len(cf), want, p=(full > .2) * full / ((full > .2) * full).sum())
        root = cf[i]
        if name == "human_m_2":
            knot = np.array([0, 9.2, -12.5])
            way = knot - root
            far = np.linalg.norm(way, axis=1)
            long = np.minimum(far, r.uniform(3, 7, want))
            bend = r.normal(0, .08, want)
            grey = F.step(np.abs(root[:, 0]), 5, 6.5) * F.step(root[:, 2], -9, -5)
            col = np.where(r.random((want, 1)) < (.04 + .5 * grey)[:, None], K.rgb(.62, .60, .57), K.SKIN[name]["hair"] * r.uniform(.6, 2.3, (want, 1)))
            wid = .03
        else:
            side = np.sign(root[:, 0])
            top = F.step(root[:, 1], 4, 8)
            way = np.stack([side * (.35 + .1 * top), -.75 + 1.0 * top, -1.0 + 0 * side], 1) + r.normal(0, .16, (want, 3))
            long = r.uniform(1.8, 4.2, want)
            bend = r.normal(0, .5, want) + side * .35
            col = np.clip(K.SKIN[name]["hair"] * r.uniform(.62, 1.1, (want, 1)), 0, 1)
            col = np.where(r.random((want, 1)) < .10, K.rgb(.50, .46, .42), col)
            wid = .032
        paths = grow(s, r, root, way, long, bend, 9)
        hairs.draw(paths, np.full(want, wid * 2.2), col * .72, .5, .03)
        hairs.draw(paths, wid * r.uniform(.7, 1.3, want), col, r.uniform(.65, 1, want), .07)
        under = K.SKIN[name]["hair"] * (.55 if name == "human_m_2" else .60)
        alpha = np.clip(hairs.a * 1.25, 0, 1) * dots.picture(F.step(fd, .02, .3).astype(np.float32))
        alpha = np.maximum(alpha, dots.picture(F.step(fd, .75, .95).astype(np.float32)))
        pic = hairs.rgb + under * (1 - hairs.a[..., None])
        height = hairs.h * 1.0
    at = np.clip((np.c_[uv.reshape(-1, 2)] * [1, -1] + [0, 1]) * dots.size - .5, 0, dots.size - 1)
    where = np.zeros((len(cf), 2))
    where[q.ravel()] = at
    hv = map_coordinates(height, where[:, ::-1].T, order=1)
    smooth = base.copy()
    p = smooth + n * (lift + hv * F.step(lift, 0, .2) + .03)[:, None]
    keep = (full[q] > .04).all(1)
    out = M.CACHE / name
    cv2.imwrite(str(out / "hair_skin.png"), (np.clip(pic, 0, 1)[..., ::-1] * 65535).astype(np.uint16))
    cv2.imwrite(str(out / "hair_alpha.png"), (np.clip(alpha, 0, 1) * 65535).astype(np.uint16))
    np.savez(out / "hair.npz", p=p, keep=keep, lift=lift, full=full, height=height)
    B.say("hair laid")


KNOT = ((0, 9.6, -13.6), (2.1, 1.75, 1.9))      # his knot: where, on the average man, and how big
PATCH = (.34, .30, .66, .52)                    # its place in the picture, where the face would be


def knot(name, base, cf):
    """A knot of hair tied high at the back, as a fine ball with twisted strands."""
    i = np.argmin(((cf - KNOT[0]) ** 2).sum(1))
    m = F.normals(base, F.fine(M.build()["canon"], "canon")[1])[i]
    up = m / np.linalg.norm(m)
    side = np.array([1., 0, 0])
    ahead = np.cross(side, up)
    mid = base[i] + up * 1.25
    nu, nv = 160, 90
    u, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv))
    a, b = u * 2 * np.pi, .05 + v * (np.pi * .93 - .05)
    turn = a + 2.4 * v
    lock = F.noise(np.stack([np.cos(turn) * 1.4, np.sin(turn) * 1.4, v * .5], -1).reshape(-1, 3), .42, 91, 3).reshape(nv, nu)
    thin = F.noise(np.stack([np.cos(turn) * 1.4, np.sin(turn) * 1.4, v * .3], -1).reshape(-1, 3), .09, 92, 2).reshape(nv, nu)
    r = 1 + .16 * lock + .03 * thin - .35 * F.bump(v - .02, .07) - .42 * F.step(v, .72, .98)
    x, y, z = np.sin(b) * np.cos(a) * r * KNOT[1][0], np.cos(b) * r * KNOT[1][1], np.sin(b) * np.sin(a) * r * KNOT[1][2]
    p = mid + x[..., None] * side + y[..., None] * up + z[..., None] * ahead
    col = K.SKIN[name]["hair"] * (1.0 + .9 * thin + .5 * lock)[..., None]
    col = np.where((F.bump(v - .80, .055) > .5)[..., None], K.rgb(.36, .10, .07) * (1 + .3 * thin[..., None]), col)
    uv = np.stack([PATCH[0] + u * (PATCH[2] - PATCH[0]), PATCH[3] - v * (PATCH[3] - PATCH[1])], -1)

    def grid(ku, kv):
        iu, iv = np.linspace(0, nu - 1, ku).astype(int), np.linspace(0, nv - 1, kv).astype(int)
        pp, tt = p[np.ix_(iv, iu)].reshape(-1, 3), uv[np.ix_(iv, iu)].reshape(-1, 2)
        ij = np.arange(ku * kv).reshape(kv, ku)
        q = np.stack([ij[:-1, :-1], ij[:-1, 1:], ij[1:, 1:], ij[1:, :-1]], -1).reshape(-1, 4)
        return pp, q, tt[q]
    return grid, np.clip(col, 0, 1)


def light(name, samples=24):
    """Lights the hair as the head was lit, then writes the game's piece."""
    out = M.CACHE / name
    z, L = np.load(out / "hair.npz"), M.build()
    cf, q, uv = F.fine(L["canon"], "canon")
    form = np.load(out / "form.npz")
    skin = cv2.imread(str(out / "hair_skin.png"), -1).astype(np.float32) / 65535
    n = skin.shape[0]
    ball = None
    if name == "human_m_2":
        ball, col = knot(name, form["p"], cf)
        box = [int(PATCH[0] * n), int((1 - PATCH[3]) * n), int(PATCH[2] * n), int((1 - PATCH[1]) * n)]
        skin[box[1]:box[3], box[0]:box[2]] = cv2.resize(col[..., ::-1].astype(np.float32), (box[2] - box[0], box[3] - box[1]))
    cv2.imwrite(str(out / "hair_all.png"), (np.clip(skin, 0, 1) * 65535).astype(np.uint16))
    s = B.studio(samples)
    s.cycles.use_denoising = False
    m = bpy.data.materials.new("hair")
    m.use_nodes = True
    t, l = m.node_tree.nodes, m.node_tree.links
    b = t["Principled BSDF"]
    i = t.new("ShaderNodeTexImage")
    i.image = B.picture(out / "hair_all.png")
    l.new(i.outputs[0], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = .5 if name != "human_m_1" else .75
    b.inputs["Specular IOR Level"].default_value = .45
    img = bpy.data.images.new("lit", PAGE, PAGE, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    e = t.new("ShaderNodeTexImage")
    e.image = img
    t.active = e
    pieces = [B.solid("hair", z["p"], q[z["keep"]], uv[z["keep"]])]
    if ball:
        pieces.append(B.solid("knot", *ball(160, 90)))
    skull = B.solid("skull", form["p"], q)
    for o in pieces:
        o.data.materials.append(m)
    for o in pieces:
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.bake(type="COMBINED", margin=0, use_clear=False)
    lit = np.zeros(PAGE * PAGE * 4, np.float32)
    img.pixels.foreach_get(lit)
    lit = lit.reshape(PAGE, PAGE, 4)[::-1][..., :3].copy()
    B.say("hair lit")
    small = B.to_light(cv2.resize(skin[..., ::-1], (PAGE, PAGE), interpolation=cv2.INTER_AREA)).astype(np.float32)
    hit = lit.sum(2) > 0
    ratio = B.spread(np.minimum(lit / np.maximum(small, .003), 8), hit).astype(np.float32)
    ratio = cv2.bilateralFilter(ratio, 7, .5, 2)
    pic = B.to_picture(small * ratio * SHINE[name]).astype(np.float32)
    pic = .5 * pic + .5 * B.brushed(pic, 2)
    alpha = cv2.resize(cv2.imread(str(out / "hair_alpha.png"), -1).astype(np.float32) / 65535, (PAGE, PAGE), interpolation=cv2.INTER_AREA)
    if ball:
        x0, y0, x1, y1 = [int(k * PAGE / n) for k in box]
        alpha[y0:y1, x0:x1] = 1
    pic = B.spread(pic, hit)
    B.OUT.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(HERE / (name + "_hair_color.png")), (np.dstack([np.clip(pic, 0, 1)[..., ::-1], np.clip(alpha, 0, 1)]) * 255 + .5).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])
    # The small shell: the shared quads themselves, thinned.
    k = len(L["canon"])
    keep = (z["full"][:k][L["quads"]] > .04).any(1)
    v, f, t2 = thin(z["p"][:k], L["quads"][keep], L["uv"][keep], HAIR[name]["tris"])
    flat = B.smooth_normals(v, f)
    tan, nor = B.tangents(v, f, t2, flat)
    V, FF, UV, N, T = [v], [f], [t2], [nor], [tan]
    if ball:
        kv, kq, kt = ball(17, 11)
        kf = np.concatenate([kq[:, [0, 1, 2]], kq[:, [0, 2, 3]]])
        kt = np.concatenate([kt[:, [0, 1, 2]], kt[:, [0, 2, 3]]])
        tt, nn = B.tangents(kv, kf, kt, B.smooth_normals(kv, kf))
        V.append(kv), FF.append(kf + len(v)), UV.append(kt), N.append(nn), T.append(tt)
    v, f, t2, nor, tan = (np.concatenate(a) for a in (V, FF, UV, N, T))
    # Relief straight from the hairs' height: across the picture is close enough for hair.
    h = cv2.GaussianBlur(cv2.resize(z["height"].astype(np.float32), (PAGE, PAGE), interpolation=cv2.INTER_AREA), (0, 0), .7)
    gx, gy = np.gradient(h, axis=1) * 9, np.gradient(h, axis=0) * 9
    rel = np.dstack([-gx, gy, np.ones_like(h)])
    if ball:
        rel[y0:y1, x0:x1] = (0, 0, 1)
    rel /= np.linalg.norm(rel, axis=2)[..., None]
    cv2.imwrite(str(HERE / (name + "_hair_relief.jpg")), ((rel * .5 + .5)[..., ::-1] * 255 + .5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 88])
    scale, turn = B.scale_of(name), np.array([-1, 1, -1.])
    tan = tan.copy()
    tan[..., :3] *= turn
    write(HERE / (name + "_hair.glb"), "Hair", v * scale * turn + B.EYES_HERE, f, t2, nor * turn, tan, np.ones(len(v)))
    B.say("%d hair triangles" % len(f))


SHINE = {"human_m_1": 1.5, "human_m_2": 1.45, "human_m_3": 2.1}
HERE = B.ROOT / "tools/looks/face_hair"


def thin(p, q, uv, budget):
    use = np.unique(q)
    back = np.full(len(p), -1)
    back[use] = range(len(use))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    me = bpy.data.meshes.new("low")
    me.from_pydata(p[use].tolist(), [], back[q].tolist())
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", uv.astype(np.float32).ravel())
    ob = bpy.data.objects.new("low", me)
    bpy.context.scene.collection.objects.link(ob)
    ob.modifiers.new("t", "TRIANGULATE")
    if budget < 2 * len(q):
        d = ob.modifiers.new("d", "DECIMATE")
        d.ratio = budget / (2 * len(q))
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    v, f, t = np.zeros(len(ev.vertices) * 3), np.zeros(len(ev.loops), int), np.zeros(len(ev.loops) * 2)
    ev.vertices.foreach_get("co", v), ev.loops.foreach_get("vertex_index", f), ev.uv_layers[0].data.foreach_get("uv", t)
    return v.reshape(-1, 3), f.reshape(-1, 3), t.reshape(-1, 3, 2)


if __name__ == "__main__":
    for step in sys.argv[2:] or ["build", "light"]:
        globals()[step](sys.argv[1])
