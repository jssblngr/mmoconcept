"""Wraps somebody who sits by a fire in three blankets (the shivering monk at Mab's).

    (cd game; godot --headless -s ../tools/looks/blankets_sit.gd -- /tmp/sit.json)
    python3 tools/looks/blankets.py /tmp/sit.json            # about three minutes
    python3 tools/looks/blankets.py /tmp/sit.json --again    # the same drape in another weave, at once

The Human man is put in the pose he sits in, and three sheets of cloth fall on him one after another in Blender: over the
legs, round the shoulders and over the head. Where they come to rest they are fixed to his bones, so the folds are real ones
and go where he goes, shiver and all. If sitting.gd is ever changed, run this again. The weaves are drawn here too, and
must stay household things: nothing that looks like the robe or the shawl of a faith in our world.
Writes folk/human_m_blankets.glb and _color.jpg, and faces/monk_m_cut.png. Needs bpy, NumPy, SciPy, Pillow and OpenCV.
"""
import json
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

import face_imports
from child import ART, MAN, Numbers, read

to_blender = lambda p: np.stack([p[..., 0], -p[..., 2], p[..., 1]], -1)          # his front is +y there
to_game = lambda p: np.stack([p[..., 0], p[..., 2], -p[..., 1]], -1)


class Body:
    """The figure at rest, and as he sits."""

    def __init__(self, sit):
        doc, blob = read(ART / (MAN + ".glb"))
        part = doc["meshes"][0]["primitives"][0]
        at = part["attributes"]
        self.names = [doc["nodes"][j]["name"] for j in doc["skins"][0]["joints"]]
        self.p = Numbers(doc, blob, at["POSITION"]).get()
        self.j = Numbers(doc, blob, at["JOINTS_0"]).get().astype(int)
        w = Numbers(doc, blob, at["WEIGHTS_0"]).get().astype(float)
        self.w = w / w.sum(1, keepdims=True)
        self.f = Numbers(doc, blob, part["indices"]).get().reshape(-1, 3).astype(int)
        # His own cape lies in rags behind him. It is not drawn under the blankets, and here it lies flat to his back.
        self.m = np.array([np.array(sit["Chest" if n.startswith("Drape") else n]).reshape(3, 4) for n in self.names])

    def matrices(self, j, w):
        return (self.m[j] * w[..., None, None]).sum(1)

    def posed(self, p, j, w):
        m = self.matrices(j, w)
        return np.einsum("nij,nj->ni", m[:, :, :3], p) + m[:, :, 3]

    def unposed(self, q, j, w):
        m = self.matrices(j, w)
        return np.linalg.solve(m[:, :, :3], (q - m[:, :, 3])[..., None])[..., 0]


def thing(name, p, f, uv=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata(p.tolist(), [], [list(map(int, q)) for q in f])
    if uv is not None:
        layer = me.uv_layers.new(name="uv")
        for loop in me.loops:
            layer.data[loop.index].uv = uv[loop.vertex_index]
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def solid(ob, thick=.012):
    c = ob.modifiers.new("solid", "COLLISION")
    ob.collision.thickness_outer = thick
    ob.collision.thickness_inner = .02
    ob.collision.cloth_friction = 30
    return c


def sheet(shape, n):
    """A square net, laid out by shape(u, v), both 0 to 1."""
    u, v = np.meshgrid(np.linspace(0, 1, n[0]), np.linspace(0, 1, n[1]))
    uv = np.stack([u.ravel(), v.ravel()], 1)
    i = np.arange(n[0] * n[1]).reshape(n[1], n[0])
    f = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
    return shape(uv), f, uv


def dropped(name, shape, n, held, frames=90, stiff=5.0, folds=False):
    """A sheet let go, and where it has come to rest."""
    p, f, uv = sheet(shape, n)
    ob = thing(name, p, f, uv)
    group = ob.vertex_groups.new(name="held")
    for i in np.nonzero(held(uv))[0]:
        group.add([int(i)], 1.0, "REPLACE")
    c = ob.modifiers.new("cloth", "CLOTH")
    s = c.settings
    s.quality, s.mass, s.air_damping = 5, .45, 2.0
    s.tension_stiffness = s.compression_stiffness = 30
    s.shear_stiffness, s.bending_stiffness = 12, stiff
    s.tension_damping = s.compression_damping = 12
    s.vertex_group_mass = "held"
    c.collision_settings.collision_quality = 2
    c.collision_settings.distance_min = .008
    c.collision_settings.use_self_collision = folds
    c.collision_settings.self_distance_min = .006
    c.point_cache.frame_start, c.point_cache.frame_end = 1, frames
    scene = bpy.context.scene
    for k in range(1, frames + 1):
        scene.frame_set(k)
    got = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    q = np.array([v.co for v in got.vertices])
    ob.modifiers.clear()
    for v, at in zip(ob.data.vertices, q):
        v.co = at
    print(name, "rests between", q.min(0).round(2), "and", q.max(0).round(2), flush=True)
    return ob, q, f, uv


def filled(name, parts):
    """One closed shape round everything there is so far. Cloth slips through his thin clothes and through other cloth."""
    p, f, n = [], [], 0
    for q, tris in parts:
        p.append(q), f.extend((np.asarray(tris) + n).tolist())
        n += len(q)
    ob = thing(name, np.concatenate(p), f)
    for kind, how in (("SOLIDIFY", {"thickness": .016, "offset": 0}), ("REMESH", {"mode": "VOXEL", "voxel_size": .019}), ("SMOOTH", {"factor": .5, "iterations": 2})):
        m = ob.modifiers.new(kind, kind)
        for k, v in how.items():
            setattr(m, k, v)
    plain = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    ob.modifiers.clear()
    ob.data = plain
    solid(ob, .012)
    print(name, len(plain.polygons), "faces", flush=True)
    return ob


def drape(body):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.frame_end = 200
    p = to_blender(body.posed(body.p, body.j, body.w))
    y, x = np.mgrid[-2:2.01:.25, -2:2.01:.25]
    i = np.arange(x.size).reshape(x.shape)
    solid(thing("ground", np.stack([x.ravel(), y.ravel(), 0 * x.ravel()], 1), np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)), .012)
    where = lambda bone: to_blender((body.m[body.names.index(bone)] @ np.r_[REST[bone], 1])[None])[0]
    head, hips, knee = where("Head"), where("Hips"), (where("ShinL") + where("ShinR")) / 2
    # The arm with the cup comes out through the opening, so the shoulder blanket is not laid over it.
    cup = (body.w * np.array([n.endswith("L") and n[:-1].rstrip("0123456789") in ("Hand", "Roll", "Thumb", "Index", "Middle", "Ring", "Little") for n in body.names])[body.j]).sum(1) > .3
    parts, out = [(p, body.f[~cup[body.f].any(1)])], []

    def fall(name, *how, **more):
        round_him = filled("under " + name, parts)
        got = dropped(name, *how, **more)
        for ob in (round_him, got[0]):
            bpy.data.objects.remove(ob, do_unlink=True)
        parts.append((got[1], np.concatenate([got[2][:, :3], got[2][:, [0, 2, 3]]])))
        out.append((name,) + got[1:])
    # Over the legs: pulled up to his waist, over the knees and down to the ground before him.
    waist = np.array([hips[0], hips[1] + .125, hips[2] + .16])
    fall("lap", lambda uv: np.stack([waist[0] + (uv[:, 0] - .5) * 1.34, waist[1] - .25 * np.abs(uv[:, 0] * 2 - 1) ** 2 + uv[:, 1] * .98, waist[2] + (knee[2] + .07 - waist[2]) * F_step(uv[:, 1], 0, .16)], 1), (67, 49),
         lambda uv: (uv[:, 1] < .03) & (np.abs(uv[:, 0] - .5) < .31), stiff=14.0)
    # Round the shoulders: a sheet that stands a little open in front, held where he clutches it.
    neck = head + [0, -.012, -.045]
    opens = np.radians(98)          # 90 is straight ahead, and the cup is a little to his left

    def round_(uv):
        a = opens + np.pi + np.radians((uv[:, 0] - .5) * 294)
        r = .114 + uv[:, 1] * .76
        return np.stack([neck[0] + r * np.cos(a), neck[1] + r * np.sin(a) * .95, neck[2] + .040 - uv[:, 1] * .10], 1)
    fall("shoulders", round_, (91, 47), lambda uv: uv[:, 1] < .03)
    # Over the head, from the brow, down both sides of the face and over the shoulders.
    crown = head + [0, 0, .235]
    fall("head", lambda uv: np.stack([crown[0] + (uv[:, 0] - .5) * 1.16, head[1] + .178 - uv[:, 1] * .96, np.full(len(uv), crown[2] + .034)], 1), (65, 55),
         lambda uv: np.hypot((uv[:, 0] - .5) * 1.16, .178 - uv[:, 1] * .96) < .055)
    return out


REST = {}          # where every joint of the figure is at rest


def F_step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ---- on his bones ------------------------------------------------------------------------------------------------


def calmed(q, n, times=5):
    """The smallest crumples ironed out. The hem keeps its line."""
    g = q.reshape(n[1], n[0], 3).copy()
    for _ in range(times):
        near = (g[:-2, 1:-1] + g[2:, 1:-1] + g[1:-1, :-2] + g[1:-1, 2:]) / 4
        g[1:-1, 1:-1] += (near - g[1:-1, 1:-1]) * .5
        for edge in (g[0], g[-1], g[:, 0], g[:, -1]):
            edge[1:-1] += ((edge[:-2] + edge[2:]) / 2 - edge[1:-1]) * .3
    return g.reshape(-1, 3)


def held_by(name, q, body, posed):
    """Which bones carry each place: his legs the lap's, his back and the ground the shoulders', his head the shawl's."""
    n = len(body.names)
    w = np.zeros((len(q), n))
    chest, hips, head = (body.names.index(b) for b in ("Chest", "Hips", "Head"))
    if name == "lap":
        from scipy.spatial import cKDTree
        legs = np.array([b[:-1] in ("Thigh", "Shin", "Boot") or b == "Hips" for b in body.names])
        dense = np.zeros((len(body.p), n))
        np.add.at(dense, (np.arange(len(body.p))[:, None], body.j), body.w)
        use = np.nonzero(dense[:, legs].sum(1) > .8)[0]
        far, i = cKDTree(posed[use]).query(q, k=24)
        k = 1 / (far + .03) ** 2
        w = (dense[use[i]] * k[..., None]).sum(1) * legs
    else:
        up = F_step(q[:, 2], .06, .45)
        w[:, chest], w[:, hips] = up, 1 - up
        if name == "head":
            top = F_step(q[:, 2], .60, .84) * F_step(np.hypot(q[:, 0], q[:, 1] + .02), .42, .18)
            w *= (1 - top)[:, None]
            w[:, head] = top
    w /= w.sum(1, keepdims=True)
    j = np.argsort(-w, 1)[:, :4]
    k = np.take_along_axis(w, j, 1)
    return j, k / k.sum(1, keepdims=True)


# ---- the weaves --------------------------------------------------------------------------------------------------
PAGE = 1024
WHERE = {"lap": (0, 0, 512, 512), "shoulders": (512, 0, 512, 512), "head": (0, 512, 512, 512)}          # x, y, wide, high


def woven(name, dark, up):
    """One blanket's picture. dark: how deep in a fold each place lies, up: how much of the sky it sees."""
    import cv2
    from scipy.ndimage import gaussian_filter
    wide, high = WHERE[name][2:]
    y, x = np.mgrid[0:high, 0:wide].astype(float)
    u, v = (x + .5) / wide, (y + .5) / high
    r = np.random.default_rng(len(name))
    wander = gaussian_filter(r.normal(size=(high, wide)), 22) * 22 * 3.5
    band = lambda t, at, half, soft=.004: np.clip((half + soft - np.abs(t - at)) / soft / 2, 0, 1)
    lines = lambda t, ats, half: np.max([band(t, a, half) for a in ats], 0)
    rgb = lambda c: np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)]) / 255.
    lay = lambda p, c, k: p + (rgb(c) - p) * k[..., None]
    # Things from three households, and nobody's vestments: no white with blue, no plain orange.
    if name == "lap":            # brick red, with a check of oatmeal
        p = np.ones((high, wide, 3)) * rgb("8c3b2a")
        many = np.arange(.05, 1, .15)
        for t, half in ((u, .026), (v, .032)):
            p = lay(p, "c4ab80", .55 * lines(t, many, half))
            p = lay(p, "4a211a", .70 * lines(t, many + .075, half * .32))
    elif name == "shoulders":    # slate blue, with paler bands near the hem
        p = np.ones((high, wide, 3)) * rgb("3d5a70")
        p = lay(p, "a9b3a4", .80 * lines(v, [.80, .91], .017))
        p = lay(p, "22323f", .80 * lines(v, [.765, .855, .945], .010))
        p = lay(p, "2f4658", .45 * lines(v, np.arange(.08, .74, .11), .020))
    else:                        # ochre, in a small check gone soft with washing
        p = np.ones((high, wide, 3)) * rgb("b98a3f")
        many = np.arange(.03, 1, .062)
        p = lay(p, "6f4a24", .42 * lines(u, many, .0155))
        p = lay(p, "6f4a24", .42 * lines(v, many, .0190))
        p = lay(p, "5a3a20", .75 * np.maximum(lines(u, [.022, .978], .010), lines(v, [.026, .974], .012)))
    # Thick yarn, uneven dye, and wear.
    yarn = np.sin(x * np.pi / 2.0 + np.sin(y * .35) * .5) * np.sin(y * np.pi / 2.0)
    p *= (1 + .10 * yarn + .07 * wander + .05 * gaussian_filter(r.normal(size=(high, wide)), 1.2) * 3)[..., None]
    grid = lambda g: cv2.resize(g.astype(np.float32), (wide, high), interpolation=cv2.INTER_CUBIC)
    shade = np.clip(.50 + .56 * grid(dark), .5, 1.1) * np.clip(.86 + .20 * grid(up), .7, 1.1)
    p = p * shade[..., None] * (1 + (1 - shade[..., None]) * np.array([-.10, -.03, .10]))
    # The fringe at the ends: gaps between the threads are only darker here.
    return np.clip(p, 0, 1)


def seen_sky(q, nor, tree, r):
    """How open each place is, 0 to 1."""
    out = np.zeros(len(q))
    ways = r.normal(size=(48, 3))
    ways /= np.linalg.norm(ways, axis=1, keepdims=True)
    for i, (at, n) in enumerate(zip(q, nor)):
        start, total, free = Vector(at + n * .012), 0, 0
        for d in ways:
            d = d if d @ n > 0 else -d
            k = d @ n
            total += k
            hit = tree.ray_cast(start, Vector(d), .45)
            free += k * (1 if hit[0] is None else min(hit[3] / .45, 1) * .7)
        out[i] = free / total
    return out


def hidden(body):
    """What of him the blankets cover for good: game/face.gd leaves those triangles out with his head. His own cape would
    come through them. The rest shows where they stand open."""
    import face_cut
    uv, joints, weights, tris, bones, _ = face_cut.pm.load(ART / (MAN + ".glb"))
    import cv2
    sheet = cv2.imread(str(ART / "folk" / (MAN + "_cloth.png")), -1)[..., 2]          # red is the outer cloth
    at = (uv[tris].mean(1) * sheet.shape[0]).astype(int).clip(0, sheet.shape[0] - 1)
    old = cv2.imread(str(ART / "faces" / (MAN + "_cut.png")), 0)
    here = (uv[tris].mean(1) * old.shape[0]).astype(int).clip(0, old.shape[0] - 1)
    legs = np.array([n[:-1] == "Thigh" for n in bones])
    drape = np.array([n.startswith("Drape") for n in bones])
    much = lambda which: (weights * which[joints]).sum(1)[tris].mean(1)
    gone = (sheet[at[:, 1], at[:, 0]] > 110) | (old[here[:, 1], here[:, 0]] >= 128) | (much(drape) > .02) | (much(legs) > .7)
    face_cut.dots(ART / "faces/monk_m_cut.png", uv[tris].mean(1), gone)
    print("%d of his %d triangles are left" % ((~gone).sum(), len(gone)))


def main():
    import cv2
    from face_glb import skinned
    sit = json.loads(Path(sys.argv[1]).read_text())
    body = Body(sit)
    doc, _ = read(ART / (MAN + ".glb"))
    above = {c: i for i, n in enumerate(doc["nodes"]) for c in n.get("children", [])}

    def place(i):
        return np.zeros(3) if i is None else place(above.get(i)) + np.array(doc["nodes"][i].get("translation", [0, 0, 0]))
    REST.update({n["name"]: place(i) for i, n in enumerate(doc["nodes"]) if "name" in n})
    posed = to_blender(body.posed(body.p, body.j, body.w))
    kept = Path("/tmp/blankets.npz")
    if "--again" in sys.argv:          # the same drape, another weave
        z = np.load(kept)
        got = [(k, z[k + "_p"], z[k + "_f"], z[k + "_uv"]) for k in WHERE]
    else:
        got = drape(body)
        np.savez(kept, man=posed, man_f=body.f, **{k: v for name, q, f, uv in got for k, v in ((name + "_p", q), (name + "_f", f), (name + "_uv", uv))})
    page = np.zeros((PAGE, PAGE, 3))
    grids, all_p, all_f = {}, [posed], [body.f]
    for name, q, f, uv in got:
        n = (int(np.sum(uv[:, 1] == uv[0, 1])), int(np.sum(uv[:, 0] == uv[0, 0])))
        grids[name] = (calmed(q, n, 14 if name == "head" else 8), n)
        all_f.append(np.concatenate([f[:, :3], f[:, [0, 2, 3]]]) + sum(map(len, all_p)))
        all_p.append(grids[name][0])
    tree = BVHTree.FromPolygons(np.concatenate(all_p).tolist(), np.concatenate(all_f).tolist())
    P, F, UV, N, J, W = [], [], [], [], [], []
    for name, _, _, uv in got:
        q, n = grids[name]
        g = q.reshape(n[1], n[0], 3)
        nor = np.cross(np.gradient(g, axis=1), np.gradient(g, axis=0)).reshape(-1, 3)
        nor /= np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-9)
        # Out is away from the middle of him, and up.
        if ((q - [0, .05, .25]) * nor).sum(1).mean() < 0:
            nor = -nor
        sky = seen_sky(q, nor, tree, np.random.default_rng(1)).reshape(n[1], n[0])
        x, y, wide, high = WHERE[name]
        page[y:y + high, x:x + wide] = woven(name, sky, nor[:, 2].reshape(n[1], n[0]))
        # Every other thread of the net is plenty for the game.
        pick = np.arange(n[0] * n[1]).reshape(n[1], n[0])[::2, ::2]
        i = np.arange(pick.size).reshape(pick.shape)
        quads = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
        tris = np.concatenate([quads[:, :3], quads[:, [0, 2, 3]]])
        pick = pick.ravel()
        j, k = held_by(name, q[pick], body, posed)
        flat = np.cross(q[pick][tris[:, 1]] - q[pick][tris[:, 0]], q[pick][tris[:, 2]] - q[pick][tris[:, 0]])
        if (flat * nor[pick][tris[:, 0]]).sum() < 0:
            tris = tris[:, ::-1]
        m = body.matrices(j, k)
        F.append(tris + sum(map(len, P)))
        P.append(body.unposed(to_game(q[pick]), j, k))
        back = np.linalg.solve(m[:, :, :3], to_game(nor[pick])[..., None])[..., 0]
        N.append(back / np.linalg.norm(back, axis=1, keepdims=True))
        inset = 2.0
        UV.append(np.stack([(x + inset + uv[pick, 0] * (wide - 2 * inset)) / PAGE, (y + inset + uv[pick, 1] * (high - 2 * inset)) / PAGE], 1))
        J.append(j), W.append(k)
    out = ART / "folk" / (MAN + "_blankets")
    skinned(Path(str(out) + ".glb"), "Blankets", *(np.concatenate(k) for k in (P, F, UV, N, J, W)), body.names, REST)
    cv2.imwrite(str(out) + "_color.jpg", (page[..., ::-1] * 255 + .5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 90])
    for file, like in ((".glb", MAN + ".glb"), ("_color.jpg", "folk/" + MAN + "_color.jpg")):
        if not Path(str(out) + file + ".import").exists():
            Path(str(out) + file + ".import").write_text(face_imports.like(like))
    print(sum(map(len, F)), "triangles")
    hidden(body)
    face_imports.main()


if __name__ == "__main__":
    main()
