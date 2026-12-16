"""Fine-detail character trial: the male elf. Blender 5.3.1 as the bpy module.

    python3 tools/makehuman.py /tmp/makehuman
    /tmp/bpyenv/bin/python tools/fine.py -- /tmp/makehuman [out] [--draft]

A trial of how close a character can come to its concept sheet
(docs/art/concepts/characters/elf-male.png) in the game as it is. He stands on
the human's skeleton and plays its six clips. Unlike the six wardrobe bodies
(tools/characters.py) he is one fixed outfit with painted maps: colour, bump,
roughness and metal for every surface, and contact shadow baked from the
assembled figure. See docs/traveler.md.

`--draft` skips the baked shadow, which takes most of the time.
"""

import sys
from pathlib import Path

import bpy
import bmesh  # noqa: I001  (bpy must come first)
import numpy as np

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root / "tools"))
import bodies  # noqa: E402
import finecloth  # noqa: E402
import finehair  # noqa: E402
import finepaint  # noqa: E402
import makehuman as mh  # noqa: E402
import pieces  # noqa: E402
from finegeo import ATLAS, Cloud, Part  # noqa: E402

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
flags = {a for a in args if a.startswith("--")}
paths = [a for a in args if not a.startswith("--")]
cache = mh.verify(paths[0] if paths else "/tmp/makehuman")
out = Path(paths[1]) if len(paths) > 1 else root / "game/art/character/fine"
out.mkdir(parents=True, exist_ok=True)
NAME = "elf_m"

# Where each piece is painted in the 2048 px atlas: x, y, width, height.
RECTS = {
    "skin": (0, 0, 1024, 1024),
    "coat": (1024, 0, 1024, 640),
    "cape": (1024, 640, 704, 256),
    "hood": (1728, 640, 320, 384),
    "cowl": (1024, 896, 704, 128),
    "tunic": (0, 1024, 768, 640),
    "sleeve": (768, 1024, 256, 448),
    "trouser": (1024, 1024, 320, 512),
    "boot": (1344, 1024, 352, 640),
    "cuff": (1696, 1024, 352, 128),
    "hips": (1696, 1152, 352, 96),
    "strap": (1696, 1248, 352, 32),
    "sole": (1696, 1280, 96, 96),
    "brass": (1792, 1280, 96, 96),
    "steel": (1888, 1280, 96, 96),
    "grip": (1984, 1280, 64, 96),
    "pouch": (1696, 1376, 352, 288),
    "hair": (0, 1664, 704, 384),
    "braid": (704, 1664, 128, 384),
    "wisp": (832, 1664, 192, 384),
    "belt": (1024, 1664, 672, 64),
    "brooch": (1024, 1728, 192, 192),
    "lace": (1216, 1728, 128, 32),
    "tie": (1216, 1760, 128, 32),
    "buckle": (1344, 1728, 128, 128),
    "inner": (768, 1472, 256, 192),
}


# ---------------------------------------------------------------- body

def build_body():
    human = bodies.build(cache, "human")
    body = bodies.build(cache, NAME, human.joints)
    # Long blades held almost level, as on the sheet.
    bodies.stretch_ears(body, length=.085, tilt=.95, lift=.12, sweep=.25, size=1.35)
    pieces.FACES[NAME] = {"lips": (.0068, .0088)}
    pieces.STYLES[NAME] = {"line": finehair.HAIRLINE}
    marks = pieces.landmarks(body)
    marks["layout"] = pieces.relayout(body, marks)
    return body, human.joints, marks


# ---------------------------------------------------------------- Blender

def magnify(points, centre, reach, gain, back=False):
    """Swell space around a point, or undo it (as tools/characters.py does):
    a piece thinned while its important part is swollen keeps more of it."""
    d = points - centre
    r = np.linalg.norm(d, axis=1)
    grow = lambda q: q * (1 + gain * np.exp(-(q / reach) ** 2))  # noqa: E731
    if not back:
        return centre + d * (grow(r) / np.maximum(r, 1e-9))[:, None]
    lo, hi = np.zeros(len(r)), r.copy()
    for _ in range(40):
        mid = (lo + hi) / 2
        over = grow(mid) > r
        hi[over], lo[~over] = mid[over], mid[~over]
    return centre + d * (hi / np.maximum(r, 1e-9))[:, None]


def to_atlas(uv, rect):
    """A UV in a piece's own square, into its rectangle of the atlas."""
    x0, y0, w, h = rect
    return np.column_stack([(x0 + uv[:, 0] * w) / ATLAS, 1 - (y0 + (1 - uv[:, 1]) * h) / ATLAS])


def add_groups(ob, weights):
    for k, n in enumerate(bodies.BONES):
        g = ob.vertex_groups.new(name=n)
        for i in np.nonzero(weights[:, k] > 0)[0]:
            g.add([int(i)], float(weights[i, k]), "REPLACE")


def skin_object(piece, ratio):
    """The head or the hands: MakeHuman's skin, thinned with the face kept."""
    points, faces, uv, _, weights, _ = piece.arrays()
    focus = getattr(piece, "focus", None)
    if focus:
        points = magnify(points, *focus)
    m = bpy.data.meshes.new(piece.name)
    m.from_pydata([tuple(p) for p in points], [], faces)
    m.update()
    m.uv_layers.new(name="UVMap").data.foreach_set("uv", np.concatenate(piece.corner_uv).astype(np.float32).ravel())
    ob = bpy.data.objects.new(piece.name, m)
    bpy.context.collection.objects.link(ob)
    add_groups(ob, weights)
    mod = ob.modifiers.new("Decimate", "DECIMATE")
    mod.ratio = ratio
    mod.use_collapse_triangulate = True
    g = ob.vertex_groups.new(name="Free")
    g.add([int(i) for i in np.nonzero(~piece.pin)[0]], 1.0, "REPLACE")
    mod.vertex_group, mod.vertex_group_factor = "Free", 1000.0
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier=mod.name)
    ob.vertex_groups.remove(ob.vertex_groups["Free"])
    thin = ob.data
    co = np.zeros(len(thin.vertices) * 3)
    thin.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    if focus:
        co = magnify(co, *focus, back=True)
        thin.vertices.foreach_set("co", co.ravel())
        thin.update()
    tris = np.zeros(len(thin.loops), int)
    thin.loops.foreach_get("vertex_index", tris)
    uvs = pieces.carry_uv(piece, co, tris.reshape(-1, 3)).reshape(-1, 2)
    thin.uv_layers["UVMap"].data.foreach_set("uv", to_atlas(uvs, RECTS["skin"]).astype(np.float32).ravel())
    return ob


def part_object(part):
    points, faces, uv, weights = part.arrays()
    m = bpy.data.meshes.new(part.name)
    m.from_pydata([tuple(p) for p in points], [], faces)
    m.update()
    loops = np.zeros(len(m.loops), int)
    m.loops.foreach_get("vertex_index", loops)
    m.uv_layers.new(name="UVMap").data.foreach_set("uv", uv[loops].astype(np.float32).ravel())
    ob = bpy.data.objects.new(part.name, m)
    bpy.context.collection.objects.link(ob)
    add_groups(ob, weights)
    # Close the seams: where a sheet meets itself the points become one, so
    # light runs smoothly across. UVs live on the corners and keep their seam.
    bm = bmesh.new()
    bm.from_mesh(m)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=2e-5)
    bm.to_mesh(m)
    bm.free()
    return ob


def join(objects, name):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objects:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    if len(objects) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = ob.data.name = name
    ob.data.polygons.foreach_set("use_smooth", [True] * len(ob.data.polygons))
    ob.data.update()
    return ob


def make_rig(joints):
    data = bpy.data.armatures.new(NAME)
    rig = bpy.data.objects.new("Traveler", data)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    parents = {"Hips": None, "Chest": "Hips", "Head": "Chest", "Cape": "Chest"}
    for k in "LR":
        parents.update({"Thigh" + k: "Hips", "Shin" + k: "Thigh" + k, "Boot" + k: "Shin" + k,
                        "Arm" + k: "Chest", "Elbow" + k: "Arm" + k, "Hand" + k: "Elbow" + k})
    for bone in bodies.BONES:
        b = data.edit_bones.new(bone)
        b.head = tuple(joints[bone])
        b.tail = tuple(joints[bone] + [0, 0, .085])
    for bone, parent in parents.items():
        if parent:
            data.edit_bones[bone].parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def bake_shadow(target, others, samples):
    """Ambient occlusion of the whole figure, into the target's atlas UVs."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.world = bpy.data.worlds.new("World")
    scene.world.light_settings.distance = .35
    img = bpy.data.images.new("shadow", ATLAS, ATLAS)
    mat = bpy.data.materials.new("bake")
    mat.use_nodes = True
    node = mat.node_tree.nodes.new("ShaderNodeTexImage")
    node.image = img
    mat.node_tree.nodes.active = node
    for ob in [target] + others:
        ob.data.materials.append(mat)
    bpy.ops.object.select_all(action="DESELECT")
    target.select_set(True)
    bpy.context.view_layer.objects.active = target
    bpy.ops.object.bake(type="AO", margin=6)
    px = np.array(img.pixels[:], np.float32).reshape(ATLAS, ATLAS, 4)[::-1, :, 0]
    for ob in [target] + others:
        ob.data.materials.clear()
    return px


def export(rig, objects, path):
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    for ob in objects:
        ob.parent = rig
        mod = ob.modifiers.new("Skin", "ARMATURE")
        mod.object = rig
        ob.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(path), use_selection=True, export_animations=False, export_format="GLB",
        export_vertex_color="NONE", export_materials="NONE", export_tangents=True, export_yup=True)


# ---------------------------------------------------------------- build

def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    body, joints, marks = build_body()
    cloud = Cloud(body)
    atlas = finepaint.Atlas(RECTS)

    head, hands = pieces.skin(body, marks, "head"), pieces.skin(body, marks, "hands")
    skins = [skin_object(head, .62), skin_object(hands, .4)]
    finepaint.skin(atlas, body, marks, [head, hands], pieces)

    parts = [finehair.eyes(body, marks, RECTS)]
    cloth, back = finecloth.outfit(body, cloud, marks, RECTS, atlas)
    parts += cloth + finehair.hair(body, cloud, marks, RECTS, atlas, back)
    sword = [p for p in parts if p.name == "Sword"]
    parts = [p for p in parts if p.name != "Sword"]
    for part in parts:
        print(f"{part.name}: {part.triangles()} triangles")

    main_obs = skins + [part_object(p) for p in parts if not p.twin]
    twin_obs = [part_object(p) for p in parts if p.twin]
    target = join(main_obs, "Main")
    twins = join(twin_obs, "Twins") if twin_obs else None
    if "--draft" not in flags:
        atlas.shadow = bake_shadow(target, [twins] if twins else [], 96)
    outfit = join([target] + ([twins] if twins else []), "Outfit")
    # Triangles, so that Blender can work out tangents for the normal map.
    for ob in [outfit]:
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bm.to_mesh(ob.data)
        bm.free()
    tris = sum(len(p.vertices) - 2 for p in outfit.data.polygons)
    print(f"{NAME}: {tris} triangles, {len(outfit.data.vertices)} vertices")
    rig = make_rig(joints)
    objects = [outfit] + [part_object(p) for p in sword]
    export(rig, objects, out / f"{NAME}.glb")
    atlas.save(out / NAME)


main()
