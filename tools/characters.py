"""Blender 4.3.2 or bpy 5.3.1. Playable character generator. See docs/traveler.md.

    python3 tools/makehuman.py /tmp/makehuman
    blender -b --factory-startup --python-exit-code 1 -P tools/characters.py -- /tmp/makehuman [out] [--quick]

Bodies come from the CC0 MakeHuman base (tools/bodies.py). Each pair shares a
skeleton and the six clips of the first traveler. Metres, origin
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
import dwarves  # noqa: E402
import bodies  # noqa: E402
import makehuman as mh  # noqa: E402
import garments  # noqa: E402
import pieces  # noqa: E402

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
flags = {a for a in args if a.startswith("--")}
paths = [a for a in args if not a.startswith("--")]
cache = mh.verify(paths[0] if paths else "/tmp/makehuman")
out = Path(paths[1]) if len(paths) > 1 else root / "game/art/character"
out.mkdir(parents=True, exist_ok=True)
tau = 2 * pi


def clamp(x, lo=0.0, hi=1.0):
    return min(hi, max(lo, x))


def srgb(hexcode):
    return [(b / 255) ** 2.2 for b in bytes.fromhex(hexcode)]


# ---------------------------------------------------------------- bodies

# Each skeleton is defined by its first body, which also carries the clips.
# The others are fitted to it and play its clips.
FAMILIES = (("human", "elf"), ("halfling_m", "halfling_f"))
# Dwarves are tailored on the human's skeleton, then every point and joint is
# carried onto their own by dwarves.fit. The first carries their clips.
DWARVES = ("dwarf_m", "dwarf_f")


def write_png(path, rgba):
    """A plain, deterministic RGBA PNG without extra libraries."""
    import struct
    import zlib
    h, w, _ = rgba.shape
    raw = b"".join(b"\x00" + rgba[y].tobytes() for y in range(h))

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xffffffff)

    Path(path).write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
                           + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


# ---------------------------------------------------------------- Blender

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 30


def magnify(points, centre, reach, gain, back=False):
    """Swell space around a point, or undo it.

    The decimator spends triangles by size, so a piece thinned while its
    important part is swollen keeps more of that part.
    """
    d = points - centre
    r = np.linalg.norm(d, axis=1)
    grow = lambda q: q * (1 + gain * np.exp(-(q / reach) ** 2))
    if not back:
        return centre + d * (grow(r) / np.maximum(r, 1e-9))[:, None]
    lo, hi = np.zeros(len(r)), r.copy()
    for _ in range(40):
        mid = (lo + hi) / 2
        over = grow(mid) > r
        hi[over], lo[~over] = mid[over], mid[~over]
    return centre + d * (hi / np.maximum(r, 1e-9))[:, None]


def make_object(piece, rig, ratio=None):
    """A skinned mesh with two UV maps: the atlas, and (slot, shade) for the dyes.

    glTF stores V downward, so the shade is written flipped and reads back as is.
    """
    points, faces, uv, color, weights, slot = piece.arrays()
    focus = getattr(piece, "focus", None) if ratio else None
    if focus:
        points = magnify(points, *focus)
    if piece.bake != 1:
        points = points * piece.bake
    m = bpy.data.meshes.new(piece.name)
    m.from_pydata([tuple(p) for p in points], [], faces)
    m.update()
    m.polygons.foreach_set("use_smooth", [True] * len(m.polygons))
    loops = np.zeros(len(m.loops), int)
    m.loops.foreach_get("vertex_index", loops)
    shade = color.mean(1)
    for name, data in (("UVMap", uv), ("Slot", np.column_stack([slot + .5, 1 - shade]))):
        layer = m.uv_layers.new(name=name)
        layer.data.foreach_set("uv", data[loops].astype(np.float32).ravel())
    if hasattr(piece, "corner_uv"):
        # A welded mesh with its own UV on every face corner.
        m.uv_layers["UVMap"].data.foreach_set("uv", np.concatenate(piece.corner_uv).astype(np.float32).ravel())
    ob = bpy.data.objects.new(piece.name, m)
    bpy.context.collection.objects.link(ob)
    ob.parent = rig
    for k, n in enumerate(bodies.BONES):
        g = ob.vertex_groups.new(name=n)
        for i in np.nonzero(weights[:, k] > 0)[0]:
            g.add([int(i)], float(weights[i, k]), "REPLACE")
    if ratio:
        mod = ob.modifiers.new("Decimate", "DECIMATE")
        mod.ratio = ratio
        mod.use_collapse_triangulate = True
        if focus:
            mod.ratio = FINE.get(piece.name, ratio)
        if hasattr(piece, "pin"):
            # The decimator leaves alone any vertex with no weight in its group.
            g = ob.vertex_groups.new(name="Free")
            g.add([int(i) for i in np.nonzero(~piece.pin)[0]], 1.0, "REPLACE")
            mod.vertex_group, mod.vertex_group_factor = "Free", 1000.0
            print(f"{piece.name}: {int(piece.pin.sum())} of {len(piece.pin)} vertices pinned on seams")
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier=mod.name)
        if "Free" in ob.vertex_groups:
            ob.vertex_groups.remove(ob.vertex_groups["Free"])
        thin = ob.data
        co = np.zeros(len(thin.vertices) * 3)
        thin.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3) / piece.bake
        if focus:
            co = magnify(co, *focus, back=True)
            thin.vertices.foreach_set("co", (co * piece.bake).ravel())
            thin.update()
        if hasattr(piece, "chart"):
            # Thinning smears UVs over the chart seams: lay them out again.
            tris = np.zeros(len(thin.loops), int)
            thin.loops.foreach_get("vertex_index", tris)
            uvs = pieces.carry_uv(piece, co, tris.reshape(-1, 3))
            thin.uv_layers["UVMap"].data.foreach_set("uv", uvs.astype(np.float32).ravel())
    mod = ob.modifiers.new("Skin", "ARMATURE")
    mod.object = rig
    return ob


def make_rig(name, joints):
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
        b.head = tuple(joints[bone])
        b.tail = tuple(joints[bone] + [0, 0, .085])
    for bone, parent in parents.items():
        if parent:
            data.edit_bones[bone].parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


# ---------------------------------------------------------------- clips
# The first traveler's motion, re-solved for the new leg lengths.

# How each skeleton moves. `leg` scales every distance in the clips against the
# human's leg. Strides are metres per cycle and must match game/traveler.gd.
MOTION = {
    "human": {"leg": 1.0, "walk": (1.38, .52), "run": (3.15, .265)},
    "halfling_m": {"leg": None, "walk": (.9, .52), "run": (2.6, .2)},
    # The dwarf's clips keep the human's distances and are tuned by hand below.
    # Only the fall scales with the leg ("fall", measured when the rig is made).
    "dwarf_m": {"leg": 1.0, "walk": (1.04, .52), "run": (2.32, .265), "dwarf": True, "fall": None},
}


def bake_clips(rig, JOINTS, motion):
    pose = rig.pose.bones
    rig.animation_data_create()
    HIP = float(JOINTS["Hips"][2])
    ANKLE = float(JOINTS["BootR"][2])
    # Distances in the clips are the human's; M carries them to this leg.
    M = motion["leg"]
    dwarf = motion.get("dwarf", False)
    span = motion.get("fall", 1.0)

    def leg_geometry(k):
        a = JOINTS["Shin" + k] - JOINTS["Thigh" + k]
        b = JOINTS["Boot" + k] - JOINTS["Shin" + k]
        return (hypot(a[1], a[2]), atan2(a[1], -a[2]), hypot(b[1], b[2]), atan2(b[1], -b[2]))

    def rot(n, x=0, y=0, z=0):
        # Blender aligns local Y to the bone. Compose the pose in model axes.
        bone = pose[n]
        basis = bone.bone.matrix_local.to_3x3()
        bone.rotation_euler = (basis.transposed() @ Euler((x, y, z)).to_matrix() @ basis).to_euler()

    def hips(x, up, back=0):
        pose["Hips"].location = (x * M, up * M, back * M)

    def leg(k, forward, drop, lateral, pitch, spread=0):
        """Two-link solve in the sagittal plane, knee forward. Angles in model axes."""
        l1, r1, l2, r2 = leg_geometry(k)
        forward, lateral = forward * M, lateral * M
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
    hip_x = abs(JOINTS["ThighR"][0]) / M

    def idle(t):
        a = sin(t * tau)
        hips(.009, -.029 + .002 * a)
        rot("Chest", -.06 + .022 * a, .012, .042)
        rot("Head", .036, .022, -.06 + .054 * cos(t * tau))
        for s, k in sides:
            # Soft knees: the hips sit 29 mm low and the feet stay planted.
            leg(k, -.018 + .006 * s, HIP - .029 * M - ANKLE, -s * .02, 0)
            rot("Arm" + k, -.16 - .044 * s, (-.12 if dwarf else -.04) * s)
            rot("Elbow" + k, .32 + .056 * s)
            rot("Hand" + k, -.45)

    def gait(t, run):
        # Contact occupies a little over half a walk cycle, less than a third at speed.
        stride, stance = motion["run"] if run else motion["walk"]
        stride = stride / M      # leg() scales it back
        a = t * tau
        roll = sin(2 * a - .22)
        sway = -sin(a + .03)
        twist = cos(a) * (.12 if run else .085)
        height = HIP / M - .091 - .034 * roll if run else HIP / M - .069 - .039 * cos(2 * a - .12)
        if dwarf:
            height = HIP + (height - HIP) * .9
            if run:
                # Compress through landing so the short leg never snaps straight.
                height -= .033 * (.5 + .5 * cos(2 * a + .48)) ** 4
        hips(sway * (.017 if run else .033), height - HIP / M)
        height *= M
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
                if dwarf:
                    # Keep the roll visible on full-sized boots, even with short shins.
                    lift *= .86 if run else 1.05
                    pitch *= 1.16
                    if run:
                        # A steeper heel lead keeps the toes clear until contact.
                        pitch += .24 * sin(pi * clamp((v - .76) / .24))
                        y += stride * 3 * v**4 * (1 - v)**2
            lift = max(lift, .195 * max(0, -sin(pitch)) + .08 * max(0, sin(pitch)) + ANKLE / M * (cos(pitch) - 1))
            hip = s * hip_x - sway * (.017 if run else .033)
            lateral = s * hip_x - hip * cos(twist) + y * sin(twist)
            y = y * cos(twist) + hip * sin(twist)
            leg(k, y, height - ANKLE - lift * M, lateral, pitch)
            arm = cos(tau * u - .23)
            # Keep the rear elbow bent without pulling the sleeve over the mantle.
            reach = -.24 - arm * .63 if run else -.32 - arm * .41
            rot("Arm" + k, reach, -s * (.16 if dwarf else .09), s * .04)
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
            leg(k, -.018 + .006 * s - .03 * effort * s, HIP - (.029 + .045 * effort) * M - ANKLE, -s * .02, 0) \
                if M != 1 else \
                leg(k, -.018 + .006 * s - .03 * effort * s, HIP - .029 - .045 * effort - ANKLE, -s * .02, 0)
        rot("Chest", -.06 - .13 * effort, -.12 * effort, .042 + turn)
        rot("Head", .036, .022, -.06 - turn * .79)
        rot("ArmR", -.204 + effort * (1.055 + .23 * cross), (-.12 if dwarf else -.04) - .22 * effort,
            -.54 * effort + cross * effort * .98)
        rot("ElbowR", .376 + effort * (.45 - .65 * cross))
        rot("HandR", -.45 + effort * (-.81 + .14 * cross), 0, turn * .23)
        rot("ArmL", -.116 - .49 * effort, (.12 if dwarf else .04) + .33 * effort)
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
        height = HIP / M - .029 - .36 * sink - .413 * drop + .022 * sin(pi * settle)
        if dwarf:
            height = HIP - .029 - .21 * sink - .25 * drop + .018 * sin(pi * settle)
        hips(0, height - HIP / M, .38 * span * sink)
        height *= M
        rot("Hips", roll, 0, -.16 * sink)
        rot("Chest", -.06 - .34 * sink + .39 * drop, .07 * sink, .11 * drop)
        rot("Head", -.31 * sink + .22 * settle, .32 * drop)
        rot("Cape", -.17 * drop)
        for s, k in sides:
            # Bend into a seated fall, then let the heels slide out on impact.
            pitch = 1.08 * drop
            reach = (.38 * sink + .44 * drop + .033 * s) * M * span
            down = height - ANKLE * cos(pitch) - (.08 * sin(pitch) + .008 * drop) * M if M != 1 else \
                height - ANKLE * cos(pitch) - .08 * sin(pitch) - .008 * drop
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
        export_format="GLB", export_vertex_color="NONE", export_materials="NONE",
        export_animation_mode="ACTIONS", export_force_sampling=True, export_yup=True)


# Refined bodies keep more of the head, thinned with the face in focus.
FINE = {"Skin": .36}
# Decimation per piece. Pieces built at their final density are left alone.
RATIO = {"Skin": .34, "Hands": .13, "Tunic": .6, "Linen": .6, "Breeches": .6, "Boots": .55,
         "Hood": .7, "Beard": .5, "Hair": .72}


def character(body, joints, animations):
    for store in (bpy.data.objects, bpy.data.meshes, bpy.data.armatures, bpy.data.actions):
        for item in list(store):
            store.remove(item)
    joints = {n: j * body.bake for n, j in joints.items()} if body.bake != 1 else joints
    dwarf = body.name in DWARVES
    if dwarf:
        joints = {n: dwarves.fit(p) for n, p in joints.items()}
    rig = make_rig(body.name, joints)
    parts, marks = pieces.head_pieces(body)
    write_png(out / f"{body.name}_skin.png", pieces.atlas(body, parts[:2], marks))
    parts += garments.all_garments(body, marks)
    if dwarf:
        dwarves.adorn(parts, marks)
        for part in parts:
            if part.name == "Sword":
                centre = part.points[0].mean(0)
                part.points = [p + (dwarves.fit(centre) - centre) for p in part.points]
            else:
                part.points = [dwarves.fit(p) for p in part.points]
    total = 0
    for piece in parts:
        piece.bake = body.bake
        ob = make_object(piece, rig, getattr(piece, "ratio", RATIO.get(piece.name)))
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        total += tris
        print(f"{body.name} {piece.name}: {len(ob.data.vertices)} vertices, {tris} triangles")
    print(f"{body.name}: {total} triangles in all pieces")
    if animations:
        motion = dict(MOTION[body.name])
        leg = float(joints["Hips"][2] - joints["BootR"][2])
        if motion["leg"] is None:
            motion["leg"] = leg / MOTION["human"]["hip"]
        elif "fall" in motion:
            motion["fall"] = leg / MOTION["human"]["hip"]
        else:
            MOTION[body.name]["hip"] = leg
        bake_clips(rig, joints, motion)
    export(rig, out / f"{body.name}.glb", animations)


# Only a skeleton's first body carries clips: the others play them on the same rig.
quick = "--quick" in flags
only = next((a.split("=")[1].split(",") for a in flags if a.startswith("--only=")), None)
if "--dwarves" in flags:
    only = list(DWARVES)
for first, *others in FAMILIES:
    lead = bodies.build(cache, first)
    if not only or first in only:
        character(lead, lead.joints, not quick)
    elif first == "human":
        MOTION[first]["hip"] = float(lead.joints["Hips"][2] - lead.joints["BootR"][2])
    for name in others:
        if not only or name in only:
            character(bodies.build(cache, name, lead.joints), lead.joints, False)
    if first == "human":
        for name in DWARVES:
            if not only or name in only:
                character(bodies.build(cache, name, lead.joints), lead.joints, name == DWARVES[0] and not quick)
