"""Blender 4.3.2 -b -P tools/human_new.py -- '/path/to/Human Rigged.fbx'"""
import json
import sys
from math import radians, pi
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

out = Path(__file__).resolve().parents[1] / "game/art/character"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=str(Path(sys.argv[-1]).resolve()))
source = bpy.data.objects["default"]
rig = bpy.data.objects["Armature"]
rig.animation_data_clear()
rig.scale *= 100
bpy.context.view_layer.update()

# Bring the T-pose down to the traveller's relaxed bind pose.
for side, sign in (("L", 1), ("R", -1)):
    bone = rig.pose.bones[f"CC_Base_{side}_Upperarm"]
    world = rig.matrix_world @ bone.matrix
    turn = Matrix.Rotation(radians(-12), 4, 'X') @ Matrix.Rotation(sign*radians(78), 4, 'Y')
    posed = turn @ world
    posed.translation = world.translation
    bone.matrix = rig.matrix_world.inverted() @ posed
    bpy.context.view_layer.update()

evaluated = source.evaluated_get(bpy.context.evaluated_depsgraph_get())
mesh = bpy.data.meshes.new_from_object(evaluated)
mesh.transform(Matrix.Rotation(pi, 4, 'Z') @ source.matrix_world)
mesh.materials.clear()
# The FBX marks every face sharp, which would split each triangle's corners.
for name in ("sharp_face", "sharp_edge"):
    if name in mesh.attributes:
        mesh.attributes.remove(mesh.attributes[name])
mesh.shade_smooth()
obj = bpy.data.objects.new("HumanNew", mesh)
bpy.context.collection.objects.link(obj)
image = bpy.data.images[0]
image.scale(2048, 2048)
image.filepath_raw = str(out / "human_new.png")
image.file_format = 'PNG'
image.save()

# Copy the exact human rest pivots, hierarchy and skin order from the game.
with (out / "human.glb").open("rb") as f:
    f.seek(12)
    size = int.from_bytes(f.read(4), "little")
    f.read(4)
    gltf = json.loads(f.read(size))
nodes = gltf["nodes"]
data = bpy.data.armatures.new("HumanNewRig")
target = bpy.data.objects.new("Traveler", data)
bpy.context.collection.objects.link(target)
bpy.context.view_layer.objects.active = target
bpy.ops.object.mode_set(mode="EDIT")
for index in gltf["skins"][0]["joints"]:
    node = nodes[index]
    bone = data.edit_bones.new(node["name"])
    parent = next(n for n in nodes if index in n.get("children", []))
    bone.parent = data.edit_bones.get(parent["name"])
    x, y, z = node["translation"]
    bone.head = Vector((x, -z, y))
    if bone.parent:
        bone.head += bone.parent.head
    bone.tail = bone.head + Vector((0, 0, .085))
bpy.ops.object.mode_set(mode="OBJECT")


def joint(name):
    part = name.removeprefix("CC_Base_")
    if part == "Hip":
        return "Hips"
    if part.startswith(("Neck", "Head")):
        return "Head"
    if part[1] != "_" or part.endswith("Clavicle"):
        return "Chest"
    side, limb = part.split("_")
    for prefix, dest in (("Upperarm", "Arm"), ("Forearm", "Elbow"), ("Thigh", "Thigh"),
                         ("Calf", "Shin"), ("Foot", "Boot"), ("Toe", "Boot")):
        if limb.startswith(prefix):
            return dest + side
    return "Hand" + side


# Merge finger and twist weights before limiting influences to four.
mapping = [joint(g.name) for g in source.vertex_groups]
weights = []
for v in source.data.vertices:
    merged = {}
    for g in v.groups:
        key = mapping[g.group]
        merged[key] = merged.get(key, 0) + g.weight
    weights.append(sorted(merged.items(), key=lambda pair: -pair[1])[:4])
obj.vertex_groups.clear()
groups = {bone.name: obj.vertex_groups.new(name=bone.name) for bone in data.bones}
for i, influences in enumerate(weights):
    # Ease the longer sleeve down to the traveller wrist and palm pivots.
    v = mesh.vertices[i]
    for name, weight in influences:
        if name.startswith(("Elbow", "Hand", "Arm")):
            t = min(1, max(0, (1.43 - v.co.z) / .45))
            v.co += weight * t * Vector((-.04 if name.endswith("R") else .04, .038, -.058))
    total = sum(w for _, w in influences)
    for name, weight in influences:
        groups[name].add([i], weight / total, 'REPLACE')
obj.modifiers.new("Skin", "ARMATURE").object = target
obj.parent = target
bpy.ops.object.select_all(action='DESELECT')
obj.select_set(True)
target.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(out / "human_new.glb"), use_selection=True,
                          export_materials="NONE", export_animations=False)
