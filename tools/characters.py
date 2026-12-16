"""Blender 5.3.1 (bpy). The human and elf characters. See docs/traveler.md.

    python3 tools/makehuman.py /tmp/makehuman
    blender -b --factory-startup --python-exit-code 1 -P tools/characters.py -- /tmp/makehuman [out] [--proof]

Bodies come from the CC0 MakeHuman base (tools/bodies.py). Both share one
17-bone skeleton and the six clips of the first traveler. Metres, origin
between the soles, Blender +Y forward and +Z up. Godot faces -Z.
"""

import sys
from math import acos, atan2, cos, hypot, pi, sin
from pathlib import Path

import bpy
import numpy as np
from mathutils import Euler

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root / "tools"))
import bodies  # noqa: E402
import makehuman as mh  # noqa: E402

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
flags = {a for a in args if a.startswith("--")}
paths = [a for a in args if not a.startswith("--")]
cache = mh.verify(paths[0] if paths else "/tmp/makehuman")
out = Path(paths[1]) if len(paths) > 1 else root / "game/art/character"
proof = "--proof" in flags
tau = 2 * pi


def clamp(x, lo=0.0, hi=1.0):
    return min(hi, max(lo, x))


def srgb(hexcode):
    return [(b / 255) ** 2.2 for b in bytes.fromhex(hexcode)]


# ---------------------------------------------------------------- bodies

human = bodies.build(cache, "human")
elf = bodies.build(cache, "elf", human.joints)
JOINTS = human.joints
HIP = float(JOINTS["Hips"][2])
ANKLE = float(JOINTS["BootR"][2])


class Piece:
    """One named, skinned part of a character before it becomes a Blender object."""

    def __init__(self, name):
        self.name = name
        self.points, self.faces, self.colors, self.weights, self.slots = [], [], [], [], []

    def add(self, points, faces, colors, weights, slot=0):
        base = len(self.points)
        self.points.extend(map(tuple, points))
        self.faces.extend([[base + i for i in f] for f in faces])
        self.colors.extend(colors)
        self.weights.extend(weights)
        self.slots.extend([slot] * len(points))


def subset(body, groups, keep=None):
    """Compact vertices and faces of some MakeHuman groups."""
    faces = [body.faces[f][1] for g in groups for f in body.groups.get(g, [])]
    if keep is not None:
        faces = [f for f in faces if all(keep[i] for i in f)]
    used = sorted({i for f in faces for i in f})
    index = {v: k for k, v in enumerate(used)}
    return np.array(used), [[index[i] for i in f] for f in faces]


def body_piece(body):
    """Proof body: clay skin with a plain base layer for modesty."""
    piece = Piece("Body")
    ids, faces = subset(body, ["body"])
    p = body.points[ids]
    w = body.bone_weights[ids]
    col = {n: i for i, n in enumerate(bodies.BONES)}
    torso = w[:, col["Chest"]] + w[:, col["Hips"]]
    colors = []
    for (x, y, z), t in zip(p, torso):
        hips = HIP - .2 < z < HIP + .09 and abs(x) < .2 and (t > .3 or z > HIP - .1)
        top = body.name == "elf" and 1.12 < z < 1.33 and t > .55
        colors.append(srgb("6e5f52" if hips or top else "c9bfb2"))
    piece.add(p, faces, colors, w, 1)
    for g in ("helper-l-eye", "helper-r-eye"):
        ids, faces = subset(body, [g])
        piece.add(body.points[ids], faces, [srgb("ddd6cb")] * len(ids), body.bone_weights[ids], 0)
    return piece


def hair_block(body, piece):
    """Proof only: a plain mass to judge the head outline. Real locks come next."""
    ids, faces = subset(body, ["body"])
    p = body.points[ids]
    w = body.bone_weights[ids]
    head = w[:, bodies.BONES.index("Head")] > .9
    # Hairline height around the skull: high at the brow, low at the nape.
    centre = np.array([0, -.005, 1.66])
    around = np.arctan2(p[:, 0] - centre[0], p[:, 1] - centre[1])
    front = ((1 + np.cos(around)) / 2) ** 1.6
    line = 1.575 + .145 * front - .02 * np.exp(-((np.abs(around) - 1.15) / .35) ** 2)
    keep = head & (p[:, 2] > line - .012)
    # Clear the ears: hair passes behind and above them.
    ear = np.array(body.ear[ids] > 0) if body.name == "elf" else np.zeros(len(p), bool)
    keep &= ~ear
    sel = [f for f in faces if all(keep[i] for i in f)]
    used = sorted({i for f in sel for i in f})
    index = {v: k for k, v in enumerate(used)}
    q = p[used]
    normal = q - centre
    normal /= np.linalg.norm(normal, axis=1, keepdims=True)
    lift = .009
    # Taper to the skin at the hairline so the edge reads as growth, not a cap.
    edge = np.clip((q[:, 2:3] - line[used][:, None] + .012) / .03, 0, 1) ** .7
    shell = q + normal * (.0015 + edge * (lift + .014 * np.clip((q[:, 2:3] - 1.64) / .1, 0, 1)))
    piece.add(shell, [[index[i] for i in f] for f in sel], [srgb("4a2b1e")] * len(used),
              [np.eye(len(bodies.BONES))[bodies.BONES.index("Head")]] * len(used), 2)
    if body.name == "elf":
        # A long gathered tail down the back, tied at the nape.
        rows = []
        for j, (z, r, y) in enumerate([(1.68, .05, -.075), (1.6, .032, -.105), (1.52, .036, -.112),
                                       (1.4, .04, -.118), (1.28, .034, -.115), (1.18, .012, -.11)]):
            rows.append([(r * cos(a), y + .85 * r * sin(a), z) for a in np.linspace(0, tau, 9)[:-1]])
        pts = [pt for row in rows for pt in row]
        fs = [[j * 8 + i, j * 8 + (i + 1) % 8, (j + 1) * 8 + (i + 1) % 8, (j + 1) * 8 + i]
              for j in range(len(rows) - 1) for i in range(8)]
        wt = []
        for x, y, z in pts:
            t = clamp((1.6 - z) / .12)
            v = np.zeros(len(bodies.BONES))
            v[bodies.BONES.index("Head")] = 1 - t
            v[bodies.BONES.index("Chest")] = t
            wt.append(v)
        piece.add(np.array(pts), fs, [srgb("4a2b1e")] * len(pts), wt, 2)


# ---------------------------------------------------------------- Blender

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 30


def make_object(piece, rig, decimate=None):
    m = bpy.data.meshes.new(piece.name)
    m.from_pydata(piece.points, [], piece.faces)
    m.update()
    for poly in m.polygons:
        poly.use_smooth = True
    color = m.color_attributes.new(name="Color", type="BYTE_COLOR", domain="POINT")
    for v, c in zip(color.data, piece.colors):
        v.color = (*c[:3], 1)
    ob = bpy.data.objects.new(piece.name, m)
    bpy.context.collection.objects.link(ob)
    ob.parent = rig
    groups = {n: ob.vertex_groups.new(name=n) for n in bodies.BONES}
    for i, w in enumerate(piece.weights):
        for k, v in enumerate(w):
            if v > 0:
                groups[bodies.BONES[k]].add([i], float(v), "REPLACE")
    if decimate:
        mod = ob.modifiers.new("Decimate", "DECIMATE")
        mod.ratio = decimate
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier=mod.name)
    mod = ob.modifiers.new("Skin", "ARMATURE")
    mod.object = rig
    return ob


def make_rig(name):
    data = bpy.data.armatures.new(name)
    rig = bpy.data.objects.new("Traveler", data)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    parents = {"Hips": None, "Chest": "Hips", "Head": "Chest", "Cape": "Chest"}
    for k in "LR":
        parents.update({"Thigh" + k: "Hips", "Shin" + k: "Thigh" + k, "Boot" + k: "Shin" + k,
                        "Arm" + k: "Chest", "Elbow" + k: "Arm" + k, "Hand" + k: "Elbow" + k})
    # All rest axes point up, as in the first traveler. Pivots set the lengths.
    for bone in bodies.BONES:
        b = data.edit_bones.new(bone)
        b.head = tuple(JOINTS[bone])
        b.tail = tuple(JOINTS[bone] + [0, 0, .085])
    for bone, parent in parents.items():
        if parent:
            data.edit_bones[bone].parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


# ---------------------------------------------------------------- clips
# The first traveler's motion, re-solved for the new leg lengths.

def leg_geometry(k):
    a = JOINTS["Shin" + k] - JOINTS["Thigh" + k]
    b = JOINTS["Boot" + k] - JOINTS["Shin" + k]
    return (hypot(a[1], a[2]), atan2(a[1], -a[2]), hypot(b[1], b[2]), atan2(b[1], -b[2]))


def bake_clips(rig):
    pose = rig.pose.bones
    rig.animation_data_create()

    def rot(n, x=0, y=0, z=0):
        # Blender aligns local Y to the bone. Compose the pose in model axes.
        bone = pose[n]
        basis = bone.bone.matrix_local.to_3x3()
        bone.rotation_euler = (basis.transposed() @ Euler((x, y, z)).to_matrix() @ basis).to_euler()

    def hips(x, up, back=0):
        pose["Hips"].location = (x, up, back)

    def leg(k, forward, drop, lateral, pitch, spread=0):
        """Two-link solve in the sagittal plane, knee forward. Angles in model axes."""
        l1, r1, l2, r2 = leg_geometry(k)
        side = atan2(lateral, drop)
        drop = hypot(drop, lateral)
        d = clamp(hypot(forward, drop), abs(l1 - l2) + 1e-4, l1 + l2 - 1e-4)
        aim = atan2(forward, drop)
        thigh = aim + acos(clamp((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1))
        knee = acos(clamp((l1 * l1 + l2 * l2 - d * d) / (2 * l1 * l2), -1, 1))
        shin = thigh - (pi - knee)
        rot("Thigh" + k, thigh - r1, side + spread)
        rot("Shin" + k, (shin - r2) - (thigh - r1))
        rot("Boot" + k, pitch - (shin - r2))

    def bake(name, frames, fn):
        action = bpy.data.actions.new(name)
        rig.animation_data.action = action
        for i in range(frames + 1):
            for b in pose:
                b.rotation_mode = "XYZ"
                b.rotation_euler = (0, 0, 0)
                b.location = (0, 0, 0)
            fn(i / frames)
            for b in pose:
                b.keyframe_insert("rotation_euler", frame=i)
                if b.name == "Hips":
                    b.keyframe_insert("location", frame=i)
        action.use_fake_user = True
        rig.animation_data.action = None

    sides = [(-1, "L"), (1, "R")]
    hip_x = abs(JOINTS["ThighR"][0])

    def idle(t):
        a = sin(t * tau)
        hips(.009, -.029 + .002 * a)
        rot("Chest", -.06 + .022 * a, .012, .042)
        rot("Head", .036, .022, -.06 + .054 * cos(t * tau))
        for s, k in sides:
            # Soft knees: the hips sit 29 mm low and the feet stay planted.
            leg(k, -.018 + .006 * s, HIP - .029 - ANKLE, -s * .02, 0)
            rot("Arm" + k, -.16 - .044 * s, -.04 * s)
            rot("Elbow" + k, .32 + .056 * s)
            rot("Hand" + k, -.45)

    def gait(t, run):
        # Contact occupies a little over half a walk cycle, less than a third at speed.
        stride, stance = (3.15, .265) if run else (1.38, .52)
        a = t * tau
        roll = sin(2 * a - .22)
        sway = -sin(a + .03)
        twist = cos(a) * (.12 if run else .085)
        height = HIP - .091 - .034 * roll if run else HIP - .069 - .039 * cos(2 * a - .12)
        hips(sway * (.017 if run else .033), height - HIP)
        rot("Hips", 0, 0, -twist)
        rot("Chest", -.235 + .045 * roll if run else -.085 + .017 * roll, -sway * .044, twist * 2.12)
        rot("Head", .15 if run else .048, .026 * sway, -twist * .82)
        rot("Cape", -.365 - .094 * cos(2 * a) if run else -.19 - .069 * cos(2 * a),
            .058 * -sin(a - .42), -.075 * sin(a - .42))
        for s, k in sides:
            u = (t + (.5 if s > 0 else 0)) % 1
            lift = pitch = 0
            if u < stance:
                y = stride * (stance * .5 - u)
            else:
                v = (u - stance) / (1 - stance)
                # Cubic return with backward velocity at both ends.
                y = stride * (v * v * (3 - 2 * v) - stance * .5 - v * (1 - stance))
                arc = sin(pi * v)
                lift = arc ** 1.45 * ((.275 if run else .105) + (.105 if run else .034) * cos(pi * v))
                pitch = -arc * (.76 if run else .46) * (.8 + cos(pi * v))
                # Lift the toes on the approach, rolling flat at contact.
                pitch += (.23 if run else .19) * sin(pi * clamp((v - .67) / .33))
            lift = max(lift, .195 * max(0, -sin(pitch)) + .08 * max(0, sin(pitch)) + ANKLE * (cos(pitch) - 1))
            hip = s * hip_x - sway * (.017 if run else .033)
            lateral = s * hip_x - hip * cos(twist) + y * sin(twist)
            y = y * cos(twist) + hip * sin(twist)
            leg(k, y, height - ANKLE - lift, lateral, pitch)
            arm = cos(tau * u - .23)
            # Keep the rear elbow bent without pulling the sleeve over the mantle.
            reach = -.24 - arm * .63 if run else -.32 - arm * .41
            rot("Arm" + k, reach, -s * .09, s * .04)
            rot("Elbow" + k, (1.13 if run else .55) - .16 * arm)
            rot("Hand" + k, (-.73 if run else -.51) + .17 * arm)

    def ease(t):
        t = clamp(t)
        return t * t * (3 - 2 * t)

    def swing(t):
        idle(0)
        # Wind, sweep and recover. Timing is measured from the simulation event.
        load = ease(t / .205)
        cross = ease((t - .16) / .45)
        hold = 1 - ease((t - .596) / .404)
        effort = load * hold
        turn = (-.63 + 1.31 * cross) * effort
        hips(-.039 * effort, -.029 - .045 * effort, -.027 * effort)
        for s, k in sides:
            leg(k, -.018 + .006 * s - .03 * effort * s, HIP - .029 - .045 * effort - ANKLE, -s * .02, 0)
        rot("Chest", -.06 - .13 * effort, -.12 * effort, .042 + turn)
        rot("Head", .036, .022, -.06 - turn * .79)
        rot("ArmR", -.204 + effort * (1.055 + .23 * cross), -.04 - .22 * effort,
            -.54 * effort + cross * effort * .98)
        rot("ElbowR", .376 + effort * (.45 - .65 * cross))
        rot("HandR", -.45 + effort * (-.81 + .14 * cross), 0, turn * .23)
        rot("ArmL", -.116 - .49 * effort, .04 + .33 * effort)
        rot("Cape", -.28 * effort, 0, -.47 * turn)

    def hit(t):
        idle(0)
        h = sin(pi * t) ** 1.5
        rot("Chest", -.06 + .21 * h, .012 + .126 * h, .042 - .14 * h)
        rot("Head", .036 + .112 * h, .022, -.06)
        rot("Cape", .12 * h)

    def fall(t):
        idle(0)
        sink = ease(t / .55)
        drop = ease((t - .24) / .59)
        settle = ease((t - .78) / .22)
        roll = 1.51 * drop + .03 * settle
        height = HIP - .029 - .36 * sink - .413 * drop + .022 * sin(pi * settle)
        hips(0, height - HIP, .38 * sink)
        rot("Hips", roll, 0, -.16 * sink)
        rot("Chest", -.06 - .34 * sink + .39 * drop, .07 * sink, .11 * drop)
        rot("Head", -.31 * sink + .22 * settle, .32 * drop)
        rot("Cape", -.17 * drop)
        for s, k in sides:
            # Bend into a seated fall, then let the heels slide out on impact.
            pitch = 1.08 * drop
            reach = .38 * sink + .44 * drop + .033 * s
            down = height - ANKLE * cos(pitch) - .08 * sin(pitch) - .008 * drop
            l1, r1, l2, r2 = leg_geometry(k)
            d = clamp(hypot(reach, down), abs(l1 - l2) + 1e-4, l1 + l2 - 1e-4)
            thigh = atan2(reach, down) + acos(clamp((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1))
            shin = thigh - (pi - acos(clamp((l1 * l1 + l2 * l2 - d * d) / (2 * l1 * l2), -1, 1)))
            rot("Thigh" + k, thigh - r1 - roll, -s * (.032 + .13 * sink))
            rot("Shin" + k, (shin - r2) - (thigh - r1))
            rot("Boot" + k, pitch - (shin - r2))
            rot("Arm" + k, -.16 + .37 * sink - .14 * drop, -s * (.04 + .79 * sink - .24 * drop))
            rot("Elbow" + k, .32 + .42 * sink - .54 * drop)
            rot("Hand" + k, -.45 - .92 * drop)

    bake("Idle", 96, idle)
    bake("Walk", 30, lambda t: gait(t, False))
    bake("Run", 18, lambda t: gait(t, True))
    bake("Swing", 13, swing)
    bake("Hit", 8, hit)
    bake("Fall", 30, fall)


def export(rig, path, animations):
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    for child in rig.children:
        child.select_set(True)
    path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(path), use_selection=True, export_animations=animations,
        export_format="GLB", export_vertex_color="ACTIVE", export_animation_mode="ACTIONS",
        export_force_sampling=True, export_yup=True)


def character(body, animations):
    for store in (bpy.data.objects, bpy.data.meshes, bpy.data.armatures, bpy.data.actions):
        for item in list(store):
            store.remove(item)
    rig = make_rig(body.name)
    piece = body_piece(body)
    ob = make_object(piece, rig, decimate=.45)
    hair = Piece("Hair")
    hair_block(body, hair)
    joined = make_object(hair, rig)
    bpy.ops.object.select_all(action="DESELECT")
    for o in (ob, joined):
        for mod in list(o.modifiers):
            o.modifiers.remove(mod)
        o.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.join()
    mod = ob.modifiers.new("Skin", "ARMATURE")
    mod.object = rig
    ob.name = "Outfit"
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    print(f"{body.name}: {len(ob.data.vertices)} vertices, {tris} triangles")
    if animations:
        bake_clips(rig)
    export(rig, out / f"{body.name}.glb", animations)


# The elf carries no clips of her own: she plays the human's on the same skeleton.
character(human, True)
character(elf, False)
