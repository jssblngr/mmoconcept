"""Blender 4.3.2. See docs/traveler.md for source, coordinates and rebuild."""

import hashlib
import sys

import bpy
from pathlib import Path
from math import sin, cos, pi, acos, atan2, hypot, exp
from random import Random
from mathutils import Vector, Euler

bpy.ops.wm.read_factory_settings(use_empty=True)
root = Path(__file__).resolve().parents[1]
source = Path(sys.argv[-1])
assert (
    hashlib.sha256(source.read_bytes()).hexdigest()
    == "8e761e6624b8f54536409135d1636da63b32486a90d4897f84e121d144f6fb4c"
)
rng = Random(26)
tau = pi * 2


def clamp(x):
    return min(1, max(0, x))


def mix(a, b, t):
    t = clamp(t)
    return {a: 1 - t, b: t}


def color(hexcode):
    return tuple((b / 255) ** 1.44 for b in bytes.fromhex(hexcode))


V, F, C, W = [], [], [], []
parts = {}


def part(label):
    global current
    current = parts.setdefault(label, [])


def vertex(p, c, w, shade=1):
    current.append(len(V))
    V.append(p)
    W.append({w: 1} if isinstance(w, str) else w)
    C.append(tuple(min(1, k * shade) for k in color(c)) + (1,))
    return len(V) - 1


def join(a, b, closed=True):
    for i in range(0 if closed else 1, len(a)):
        F.append([a[i - 1], a[i], b[i], b[i - 1]])


def loft(bone, c, rows, n=12, fold=0, box=1):
    """Rows from sole to crown. Measures in metres, +Y forward."""
    prev = None
    for j, (z, x, y, rx, ry, *extra) in enumerate(rows):
        row = []
        for i in range(n):
            a = tau * i / n
            ripple = fold * (sin(6 * a + 4 * z) + 0.55 * cos(9 * a - 6 * z))

            def profile(t):
                return t * max(0.001, abs(t)) ** (box - 1) * (1 + ripple)

            p = (x + rx * profile(cos(a)), y + ry * profile(sin(a)), z + 0.09 * ripple)
            w = bone(p) if callable(bone) else bone
            row.append(
                vertex(
                    p,
                    c,
                    w,
                    (extra[0] if extra else 1)
                    * rng.uniform(0.94, 1.055)
                    * (1 + ripple * 2),
                )
            )
        if prev:
            join(prev, row)
        else:
            F.append(row[::-1])
        prev = row
    F.append(row)


def oval(bone, c, x, y, z, w, d, h, n=10):
    loft(
        bone,
        c,
        [
            (z + h * sin(a), x, y, w * cos(a), d * cos(a), 1 + 0.24 * sin(a))
            for a in (-1.38, -0.7, 0, 0.7, 1.38)
        ],
        n,
    )


def cord(bone, c, points, n=7):
    """Tapered piping and locks. Parallel transport the section frame."""
    axis = Vector((1, 0, 0))
    for i, (*p, r) in enumerate(points):
        t = (
            Vector(points[min(i + 1, len(points) - 1)][:3])
            - Vector(points[max(0, i - 1)][:3])
        ).normalized()
        if abs(t.dot(axis)) > 0.98:
            axis = t.orthogonal()
        v = t.cross(axis).normalized()
        axis = v.cross(t)
        row = [
            vertex(
                tuple(Vector(p) + r * (cos(a) * axis + sin(a) * v)),
                c,
                bone,
                1 + 0.2 * cos(a),
            )
            for a in [tau * k / n for k in range(n)]
        ]
        if i:
            join(prev, row)
        else:
            F.append(row[::-1])
        prev = row
    F.append(row)


teal, leather, trim, brass, skin, hair = (
    "216267",
    "673720",
    "bc7840",
    "eeb453",
    "cd8156",
    "42221c",
)
bones = {
    "Hips": (None, 0, 0, 0.96),
    "Chest": ("Hips", 0, 0, 1.07),
    "Head": ("Chest", 0, 0, 1.51),
    "Cape": ("Chest", 0, -0.14, 1.37),
}
sides = [(-1, "L"), (1, "R")]
for s, k in sides:
    for name, parent, x, z in [
        ("Thigh", "Hips", 0.099, 0.96),
        ("Shin", "Thigh" + k, 0.099, 0.53),
        ("Boot", "Shin" + k, 0.099, 0.10),
        ("Arm", "Chest", 0.219, 1.415),
        ("Elbow", "Arm" + k, 0.26, 1.12),
        ("Hand", "Elbow" + k, 0.276, 0.87),
    ]:
        bones[name + k] = (parent, s * x, 0, z)


def body(p):
    x, y, z = p
    if z < 0.95:
        return mix(
            "Hips",
            "ThighR" if x > 0 else "ThighL",
            (0.95 - z) * 4.38 * clamp(abs(x) * 16),
        )
    return mix("Hips", "Chest", (z - 0.99) / 0.18)


part("Tunic")
loft(
    body,
    teal,
    [
        (0.742, 0, 0, 0.263, 0.19, 0.53),
        (0.79, 0, 0, 0.251, 0.18),
        (0.91, 0, 0, 0.22, 0.155),
        (0.99, 0, 0, 0.151, 0.10, 0.57),
        (1.055, 0, 0, 0.147, 0.109),
        (1.09, 0, 0, 0.18, 0.135, 0.7),
        (1.14, 0, 0, 0.166, 0.124),
        (1.29, 0, 0, 0.205, 0.147),
        (1.39, 0, 0, 0.226, 0.14, 0.75),
        (1.45, 0, 0, 0.179, 0.11),
        (1.49, 0, 0, 0.08, 0.09),
    ],
    32,
    0.049,
)
# Placket, folded facings and dull brass fastenings
loft(
    body,
    "133e47",
    [
        (1.06, 0, 0.119, 0.019, 0.007),
        (1.14, 0, 0.132, 0.021, 0.008),
        (1.29, 0, 0.15, 0.021, 0.008),
        (1.398, 0, 0.146, 0.034, 0.008),
    ],
    8,
    box=0.44,
)
for z, d in [(1.16, 0.14), (1.24, 0.154), (1.32, 0.157)]:
    oval("Chest", "da9544", 0, d, z, 0.009, 0.009, 0.011, 6)
part("Belt and edging")
for z, r, d, c, h in [
    (0.765, 0.264, 0.19, trim, 0.013),
    (0.798, 0.253, 0.182, "48918a", 0.009),
    (1.016, 0.181, 0.14, "46251b", 0.086),
    (1.047, 0.183, 0.142, trim, 0.008),
    (0.982, 0.187, 0.146, trim, 0.008),
]:
    loft(
        body,
        c,
        [(z + i * h / 2, 0, 0, r - i * 0.004, d - i * 0.003) for i in [-1, 1]],
        32,
        0.049 if z < 0.9 else 0,
    )
for c, y, w, h in [(brass, 0.146, 0.046, 0.034), ("583121", 0.153, 0.034, 0.023)]:
    loft(
        "Hips",
        c,
        [(1.016 - h, 0, y, w, 0.01), (1.016 + h, 0, y, w, 0.01)],
        12,
        box=0.23,
    )
for s in [-1, 1]:
    loft(
        "Hips",
        leather,
        [
            (0.961, 0.108 * s, 0.117, 0.018, 0.018),
            (1.069, 0.108 * s, 0.113, 0.019, 0.019),
        ],
        8,
        box=0.45,
    )
part("Neck")
loft("Chest", skin, [(1.398, 0, 0, 0.083, 0.08), (1.59, 0, 0.02, 0.066, 0.076)])
# Solid padded boots, articulated knees and leather cuffs
for s, k in sides:
    x = s * 0.099
    part("Trousers")

    def leg(p):
        return mix("Shin" + k, "Thigh" + k, (p[2] - 0.45) / 0.16)

    loft(
        leg,
        "423939",
        [
            (0.33, x, 0, 0.059, 0.062),
            (0.45, x, 0, 0.074, 0.074),
            (0.468, x, 0, 0.087, 0.084),
            (0.50, x, 0.01, 0.073, 0.072, 0.6),
            (0.54, x, 0.003, 0.079, 0.085),
            (0.595, x, 0, 0.083, 0.086),
            (0.735, x, 0, 0.084, 0.09),
            (0.801, x, 0, 0.071, 0.071),
            (0.922, x, 0, 0.056, 0.065),
        ],
        16,
        0.044,
    )
    part("Boots")

    def foot(p):
        return mix("Boot" + k, "Shin" + k, (p[2] - 0.066) / 0.09)

    for c, rows in [
        (
            "30201b",
            [
                (0, 0.062, 0.074, 0.151, 0.4),
                (0.029, 0.062, 0.077, 0.154, 1),
                (0.041, 0.062, 0.076, 0.154, 1.5),
            ],
        ),
        (
            leather,
            [
                (0.039, 0.062, 0.074, 0.151, 1),
                (0.073, 0.061, 0.071, 0.145, 1.5),
                (0.092, 0.032, 0.067, 0.108, 1),
                (0.134, 0, 0.06, 0.069, 0.62),
                (0.164, 0, 0.065, 0.073, 1.35),
                (0.188, 0, 0.059, 0.068, 0.66),
                (0.32, 0, 0.076, 0.079, 1),
                (0.42, 0, 0.076, 0.08, 0.55),
            ],
        ),
        (
            "855035",
            [
                (0.35, 0, 0.08, 0.084, 0.55),
                (0.414, 0, 0.088, 0.091, 1),
                (0.427, 0, 0.089, 0.092, 1.6),
            ],
        ),
    ]:
        loft(foot, c, [(z, x, y, r, d, l) for z, y, r, d, l in rows], 14, box=0.81)
    for z, r in [(0.204, 0.067), (0.378, 0.087)]:
        loft(
            "Shin" + k,
            "43271f",
            [(z, x, 0, r, r + 0.005), (z + 0.022, x, 0, r + 0.001, r + 0.006)],
        )
        oval(
            "Shin" + k,
            trim,
            x + s * r * 0.82,
            r * 0.56,
            z + 0.01,
            0.012,
            0.013,
            0.014,
            6,
        )
    part("Sleeves")

    def arm(p):
        return mix("Elbow" + k, "Arm" + k, (p[2] - 1.05) / 0.14)

    loft(
        arm,
        teal,
        [
            (z, s * u, 0, r, r * 1.1, l)
            for z, u, r, l in [
                (0.86, 0.276, 0.045, 0.6),
                (1.04, 0.266, 0.055, 1),
                (1.08, 0.265, 0.071, 0.74),
                (1.125, 0.26, 0.071, 1),
                (1.18, 0.255, 0.083, 1.3),
                (1.3, 0.24, 0.08, 0.68),
                (1.365, 0.218, 0.076, 0.73),
                (1.409, 0.206, 0.058, 1),
            ]
        ],
        16,
        0.035,
    )
    part("Cuffs")
    loft(
        "Elbow" + k,
        leather,
        [
            (0.866, 0.276 * s, 0, 0.051, 0.054),
            (0.9, 0.274 * s, 0, 0.049, 0.052),
            (1.046, 0.265 * s, 0, 0.068, 0.074),
            (1.064, 0.265 * s, 0, 0.081, 0.088, 1.8),
        ],
    )
    for z, r in [(0.88, 0.053), (1.018, 0.069)]:
        loft(
            "Elbow" + k,
            trim,
            [(z, s * 0.271, 0, r, r + 0.006), (z + 0.014, s * 0.271, 0, r, r + 0.006)],
        )
    part("Hands")
    oval("Hand" + k, skin, 0.276 * s, 0.009, 0.819, 0.044, 0.058, 0.075)
    oval("Hand" + k, skin, 0.25 * s, 0.044, 0.827, 0.024, 0.026, 0.042, 7)
part("Mantle")


# Mantle. Radial panels over the shoulders turn into long free folds at back.
def mantle():
    for j, (r, d, z, drop, light, c) in enumerate(
        [
            (0.091, 0.09, 1.493, 0, 0.66, "a43413"),
            (0.168, 0.13, 1.474, 0.012, 1.18, "ed782a"),
            (0.275, 0.19, 1.45, 0.035, 1.1, "df6326"),
            (0.324, 0.226, 1.399, 0.095, 0.76, "de5819"),
            (0.354, 0.232, 1.333, 0.192, 1.1, "ee631b"),
            (0.35, 0.234, 1.28, 0.346, 0.92, "cf5118"),
            (0.36, 0.249, 1.257, 0.421, 0.82, "bf4611"),
            (0.362, 0.25, 1.253, 0.43, 1.16, "fbb543"),
            (0.364, 0.251, 1.245, 0.44, 0.92, "e36a16"),
            (0.366, 0.255, 1.236, 0.45, 0.7, "aa3511"),
        ]
    ):
        row = []
        for i in range(57):
            a = pi * (i / 28 - 1)
            b = (1 + cos(a)) / 2
            t = j / 9
            a *= 1 - 0.295 * t
            f = (
                0.051 * sin(12 * a + t * 2)
                + 0.035 * cos(7 * a - 2 * t)
                + 0.017 * sin(18 * a)
            )
            x = r * sin(a) * (1 + f)
            outside = clamp((abs(x) - 0.14) * 7)
            y = -d * cos(a) * (1 + f) - 0.034 * t * b + 0.016 * (1 - b)
            h = z - drop * (b**1.65) + 0.035 * t * sin(3 * a + 1) + f * 0.099
            w = mix("Chest", "Cape", clamp((1.37 - h) * 3) * clamp(1 - 5 * y))
            arm_weight = outside * clamp((1.445 - h) * 8) * clamp((y + 0.225) * 8)
            w = {n: v * (1 - arm_weight) for n, v in w.items()}
            w["ArmR" if x > 0 else "ArmL"] = arm_weight
            row.append(
                vertex(
                    (x, y, h), c, w, light * (1 + 4.85 * f) * rng.uniform(0.93, 1.07)
                )
            )
        if j:
            join(row, prev, False)
        prev = row


mantle()
for z, r, d, c in [
    (1.448, 0.177, 0.169, "a32d0e"),
    (1.482, 0.156, 0.146, "f76c19"),
    (1.509, 0.124, 0.123, "db4611"),
]:
    loft(
        "Chest",
        c,
        [
            (z - 0.037, 0, 0, r * 0.74, d * 0.82, 0.54),
            (z, 0, 0, r, d),
            (z + 0.029, 0, 0, r * 0.82, d * 0.88, 1.2),
        ],
        28,
        0.044,
    )
oval("Chest", brass, 0, 0.181, 1.416, 0.036, 0.015, 0.04)
oval("Chest", "793417", 0, 0.195, 1.416, 0.022, 0.006, 0.024)
part("Carry")
# Existing combat silhouette
cord("HandR", leather, [(0.276, -0.11, 0.819, 0.019), (0.276, 0.131, 0.819, 0.018)])
cord(
    "HandR",
    brass,
    [
        (0.136, 0.102, 0.812, 0.012),
        (0.276, 0.124, 0.819, 0.026),
        (0.416, 0.102, 0.812, 0.012),
    ],
)
cord(
    "HandR",
    "dbe9f4",
    [
        (0.276, 0.131, 0.819, 0.041),
        (0.276, 0.75, 0.819, 0.027),
        (0.276, 0.91, 0.819, 0.001),
    ],
    4,
)


# Crop the CC0 hm08 face and simplify it before applying warm and cool washes.
def face():
    pts = []
    faces = []
    for l in source.read_text().splitlines():
        if l.startswith("g helper"):
            break
        if l.startswith("v "):
            x, z, y = map(float, l.split()[1:])
            pts.append((-x * 0.111, (y - 0.5) * 0.104, 1.754 + (z - 8.49) * 0.104))
        if l.startswith("f "):
            ids = [int(k.split("/")[0]) - 1 for k in l.split()[1:]]
            if min(pts[i][2] for i in ids) > 1.49:
                faces.append(ids)
    m = bpy.data.meshes.new("Crop")
    m.from_pydata(pts, [], faces)
    ob = bpy.data.objects.new("Crop", m)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.delete_loose()
    bpy.ops.object.mode_set(mode="OBJECT")
    mod = ob.modifiers.new("Simplify", "DECIMATE")
    mod.ratio = 0.185
    bpy.ops.object.modifier_apply(modifier=mod.name)
    start = len(V)
    for v in m.vertices:
        x, y, z = v.co
        eye = exp(-(((abs(x) - 0.034) / 0.025) ** 2) - ((z - 1.628) / 0.013) ** 2)
        lip = abs(x) < 0.026 and abs(z - 1.566) < 0.006 and y > 0.096
        vertex(
            (x, y, z),
            "934539" if lip else "da9063",
            "Head",
            (0.99 - 0.69 * eye) * (0.74 if z < 1.548 else 1),
        )
    for p in m.polygons:
        F.append([start + i for i in p.vertices])
    bpy.data.objects.remove(ob, do_unlink=True)


part("Head")
face()
for s, k in sides:
    oval("Head", "c19574", s * 0.034, 0.091, 1.627, 0.014, 0.011, 0.006)
    oval("Head", "341b19", s * 0.034, 0.101, 1.627, 0.006, 0.003, 0.005, 7)
    cord(
        "Head",
        hair,
        [
            (s * 0.013, 0.106, 1.641, 0.003),
            (s * 0.038, 0.102, 1.647, 0.005),
            (s * 0.058, 0.091, 1.642, 0.001),
        ],
    )
# Swept chestnut locks. Leave one temple open.
part("Hair")
oval("Head", hair, 0, -0.012, 1.689, 0.102, 0.116, 0.099, 18)
oval("Head", hair, 0, -0.054, 1.63, 0.084, 0.074, 0.082, 14)
for i in range(19):
    a = i * tau / 19
    x, y = sin(a), -cos(a)
    length = 0.092 + 0.082 * cos(a) + 0.026 * sin(5 * a)
    cord(
        "Head",
        rng.choice([hair, "552b1b", "60321e", "492113"]),
        [
            (0.026 * x - 0.026, 0.045 * y, 1.765, 0.024),
            (0.067 * x - 0.008, 0.086 * y, 1.729 + 0.015 * cos(4 * a), 0.036),
            (
                0.084 * x + 0.014,
                0.103 * y,
                1.702 + 0.014 * x + 0.012 * cos(6 * a),
                0.03,
            ),
            (
                0.093 * x + 0.02 * cos(a),
                0.109 * y - 0.012,
                1.724 - length * 0.63 + 0.021 * x,
                0.024,
            ),
            (0.114 * x - 0.015, 0.118 * y - 0.06, 1.71 - length + 0.023 * x, 0.002),
        ],
    )
for i in range(6):
    x = i * 0.019 - 0.046
    cord(
        "Head",
        ["683b24", "51291a", "623020"][i % 3],
        [
            (x - 0.026, 0.018, 1.764, 0.018),
            (x, 0.079, 1.754 + 0.009 * sin(i * 2), 0.026),
            (x + 0.024, 0.113, 1.719 + 0.014 * sin(i * 2), 0.018),
            (x + 0.017, 0.114, 1.666 + 0.01 * i, 0.001),
        ],
    )
# All bone rest axes point up. Pivot positions define segment lengths.
rig = bpy.data.armatures.new("Traveler")
actor = bpy.data.objects.new("Traveler", rig)
bpy.context.collection.objects.link(actor)
bpy.context.view_layer.objects.active = actor
actor.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
for name, (parent, x, y, z) in bones.items():
    b = rig.edit_bones.new(name)
    b.head = (x, y, z)
    b.tail = (x, y, z + 0.085)
    if parent:
        b.parent = rig.edit_bones[parent]
bpy.ops.object.mode_set(mode="OBJECT")
m = bpy.data.meshes.new("Mantle")
m.from_pydata(V, [], F)
m.update()
for p in m.polygons:
    p.use_smooth = True
attr = m.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
for a, l in zip(attr.data, m.loops):
    a.color = C[l.vertex_index]
ob = bpy.data.objects.new("Outfit", m)
bpy.context.collection.objects.link(ob)
ob.parent = actor
mod = ob.modifiers.new("Skin", "ARMATURE")
mod.object = actor
for label, indices in parts.items():
    ob.vertex_groups.new(name="Part " + label).add(indices, 1, "REPLACE")
groups = {n: ob.vertex_groups.new(name=n) for n in bones}
for i, w in enumerate(W):
    for n, k in w.items():
        if k > 0:
            groups[n].add([i], k, "REPLACE")
mat = bpy.data.materials.new("Dyed wool")
mat.use_nodes = True
mat.node_tree.nodes.get("Principled BSDF").inputs["Roughness"].default_value = 0.89
mat.node_tree.links.new(
    mat.node_tree.nodes.new("ShaderNodeVertexColor").outputs[0],
    mat.node_tree.nodes.get("Principled BSDF").inputs[0],
)
m.materials.append(mat)
scene = bpy.context.scene
scene.render.fps = 30
actor.animation_data_create()


def bake(name, frames, pose):
    action = bpy.data.actions.new(name)
    actor.animation_data.action = action
    for i in range(frames + 1):
        for b in actor.pose.bones:
            b.rotation_mode = "XYZ"
            b.rotation_euler = (0, 0, 0)
            b.location = (0, 0, 0)
        pose(i / frames)
        for b in actor.pose.bones:
            b.keyframe_insert("rotation_euler", frame=i)
            if b.name == "Hips":
                b.keyframe_insert("location", frame=i)
    action.use_fake_user = True
    actor.animation_data.action = None


def rot(n, x=0, y=0, z=0):
    # Blender aligns local Y to the bone. Compose the pose in model axes.
    bone = actor.pose.bones[n]
    basis = bone.bone.matrix_local.to_3x3()
    bone.rotation_euler = (
        basis.transposed() @ Euler((x, y, z)).to_matrix() @ basis
    ).to_euler()


def idle(t):
    a = sin(t * tau)
    actor.pose.bones["Hips"].location = (0.009, -0.029 + 0.002 * a, 0)
    rot("Chest", -0.06 + 0.022 * a, 0.012, 0.042)
    rot("Head", 0.036, 0.022, -0.06 + 0.054 * cos(t * tau))
    for s, k in sides:
        rot("Thigh" + k, 0.26 + s * 0.036, -0.032 * s)
        rot("Shin" + k, -0.51)
        rot("Boot" + k, 0.25 - s * 0.036)
        rot("Arm" + k, -0.16 - 0.044 * s, -0.04 * s)
        rot("Elbow" + k, 0.32 + 0.056 * s)
        rot("Hand" + k, -0.45)


bake("Idle", 96, idle)


# CLIPS
def gait(t, run):
    # Contact occupies a little over half a walk cycle, less than a third at speed.
    stride, stance = (3.15, 0.265) if run else (1.38, 0.52)
    a = t * tau
    roll = sin(2 * a - 0.22)
    sway = -sin(a + 0.03)
    twist = cos(a) * (0.12 if run else 0.085)
    height = 0.869 - 0.034 * roll if run else 0.891 - 0.039 * cos(2 * a - 0.12)
    actor.pose.bones["Hips"].location = (
        sway * (0.017 if run else 0.033),
        height - 0.96,
        0,
    )
    rot("Hips", 0, 0, -twist)
    rot(
        "Chest",
        -0.235 + 0.045 * roll if run else -0.085 + 0.017 * roll,
        -sway * 0.044,
        twist * 2.12,
    )
    rot("Head", 0.15 if run else 0.048, 0.026 * sway, -twist * 0.82)
    rot(
        "Cape",
        -0.365 - 0.094 * cos(2 * a) if run else -0.19 - 0.069 * cos(2 * a),
        0.064 * sway,
        -0.06 * sin(a),
    )
    for s, k in sides:
        u = (t + (0.5 if s > 0 else 0)) % 1
        lift = 0
        pitch = 0
        if u < stance:
            y = stride * (stance * 0.5 - u)
        else:
            v = (u - stance) / (1 - stance)
            # Cubic return with backward velocity at both ends.
            y = stride * (v * v * (3 - 2 * v) - stance * 0.5 - v * (1 - stance))
            arc = sin(pi * v)
            lift = arc**1.45 * (
                (0.275 if run else 0.105) + (0.105 if run else 0.034) * cos(pi * v)
            )
            pitch = -arc * (0.76 if run else 0.46) * (0.8 + cos(pi * v))
        lift = max(
            lift,
            0.195 * max(0, -sin(pitch))
            + 0.08 * max(0, sin(pitch))
            + 0.10 * (cos(pitch) - 1),
        )
        hip = s * 0.099 - sway * (0.017 if run else 0.033)
        lateral = s * 0.099 - hip * cos(twist) + y * sin(twist)
        y = y * cos(twist) + hip * sin(twist)
        ankle = height - 0.10 - lift
        side = atan2(lateral, ankle)
        ankle = hypot(ankle, lateral)
        bend = acos(clamp(hypot(y, ankle) / 0.86))
        upper = atan2(y, ankle) + bend
        rot("Thigh" + k, upper, side)
        rot("Shin" + k, -2 * bend)
        rot("Boot" + k, pitch - upper + 2 * bend)
        arm = cos(tau * u - 0.23)
        rot("Arm" + k, -0.32 - arm * (0.71 if run else 0.41), -s * 0.09, s * 0.04)
        rot("Elbow" + k, (1.13 if run else 0.55) - 0.16 * arm)
        rot("Hand" + k, (-0.73 if run else -0.51) + 0.17 * arm)


bake("Walk", 30, lambda t: gait(t, False))
bake("Run", 18, lambda t: gait(t, True))


def ease(t):
    t = clamp(t)
    return t * t * (3 - 2 * t)


def swing(t):
    idle(0)
    # Wind, sweep and recover. Timing is measured from the simulation event.
    load = ease(t / 0.205)
    cross = ease((t - 0.16) / 0.45)
    hold = 1 - ease((t - 0.596) / 0.404)
    effort = load * hold
    turn = (-0.63 + 1.31 * cross) * effort
    actor.pose.bones["Hips"].location = (
        -0.039 * effort,
        -0.029 - 0.045 * effort,
        -0.027 * effort,
    )
    rot("Chest", -0.06 - 0.13 * effort, -0.12 * effort, 0.042 + turn)
    rot("Head", 0.036, 0.022, -0.06 - turn * 0.79)
    rot(
        "ArmR",
        -0.204 + effort * (1.055 + 0.23 * cross),
        -0.04 - 0.22 * effort,
        -0.54 * effort + cross * effort * 0.98,
    )
    rot("ElbowR", 0.376 + effort * (0.45 - 0.65 * cross))
    rot("HandR", -0.45 + effort * (-0.81 + 0.14 * cross), 0, turn * 0.23)
    rot("ArmL", -0.116 - 0.49 * effort, 0.04 + 0.33 * effort)
    rot("Cape", -0.28 * effort, 0, -0.47 * turn)


def hit(t):
    idle(0)
    h = sin(pi * t) ** 1.5
    rot("Chest", -0.06 + 0.21 * h, 0.012 + 0.126 * h, 0.042 - 0.14 * h)
    rot("Head", 0.036 + 0.112 * h, 0.022, -0.06)
    rot("Cape", 0.12 * h)


def fall(t):
    idle(0)
    sink = ease(t / 0.55)
    drop = ease((t - 0.24) / 0.59)
    settle = ease((t - 0.78) / 0.22)
    roll = 1.51 * drop + 0.03 * settle
    height = 0.931 - 0.36 * sink - 0.413 * drop + 0.022 * sin(pi * settle)
    actor.pose.bones["Hips"].location = (0, height - 0.96, 0.38 * sink)
    rot("Hips", roll, 0, -0.16 * sink)
    rot("Chest", -0.06 - 0.34 * sink + 0.39 * drop, 0.07 * sink, 0.11 * drop)
    rot("Head", -0.31 * sink + 0.22 * settle, 0.32 * drop)
    rot("Cape", -0.17 * drop)
    for s, k in sides:
        # Bend into a seated fall, then let the heels slide out on impact.
        pitch = 1.08 * drop
        reach = 0.38 * sink + 0.44 * drop + 0.033 * s
        down = height - 0.1 * cos(pitch) - 0.08 * sin(pitch) - 0.008 * drop
        bend = acos(clamp(hypot(reach, down) / 0.86))
        thigh = atan2(reach, down) + bend
        rot("Thigh" + k, thigh - roll, -s * (0.032 + 0.13 * sink))
        rot("Shin" + k, -2 * bend)
        rot("Boot" + k, pitch - thigh + 2 * bend)
        rot(
            "Arm" + k,
            -0.16 + 0.37 * sink - 0.14 * drop,
            -s * (0.04 + 0.79 * sink - 0.24 * drop),
        )
        rot("Elbow" + k, 0.32 + 0.42 * sink - 0.54 * drop)
        rot("Hand" + k, -0.45 - 0.92 * drop)


bake("Swing", 13, swing)
bake("Hit", 8, hit)
bake("Fall", 30, fall)
scene.frame_set(0)
bpy.ops.export_scene.gltf(
    filepath=str(root / "game/art/traveler.glb"),
    export_format="GLB",
    export_vertex_color="ACTIVE",
    export_animation_mode="ACTIONS",
    export_force_sampling=True,
    export_yup=True,
)
