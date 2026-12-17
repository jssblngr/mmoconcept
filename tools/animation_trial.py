"""bpy 5.3.1 (Python 3.13). Animation library trial: see docs/animation-trial.md.

    /tmp/bpyenv/bin/python tools/animation_trial.py -- <AnimationLibrary_Godot_Standard.glb> <out dir>

A contained experiment. It retargets three clips from the Quaternius Universal
Animation Library (Standard, CC0) onto the game's 16-bone skeletons, read from the
committed GLBs in game/art/character (read only), and measures them beside the
scripted clips of tools/characters.py. It writes into <out> only:

    trial_<body>.glb   the rig and the library clips, no meshes
    measure.json       every number quoted in docs/animation-trial.md

Never point <out> into game/. The pack itself stays outside the repository.

Method, in short. Each mapped bone takes the source bone's rotation away from its
own rest pose, in world space, after one fixed rotation per bone that lines up the
two rest poses (the library rests in a T-pose facing -Y, the game in arms-down
facing +Y). The hips follow the source hips scaled by leg length. An optional
second pass re-solves each leg so the ankle lands where the scaled source ankle
is. The game has no clavicles, toes, fingers or neck, so those are folded away;
it has a Cape bone the library lacks, which follows the chest.
"""

import json
import struct
import sys
import time
from math import acos, cos, pi, sin, sqrt
from pathlib import Path

import bpy
import numpy as np
from bpy_extras import anim_utils
from mathutils import Euler, Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

root = Path(__file__).resolve().parents[1]
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if len(args) < 2:
    sys.exit(__doc__)
PACK = Path(args[0])
OUT = Path(args[1]).resolve()
if (root / "game") in OUT.parents or OUT == root / "game":
    sys.exit("refusing to write into game/")
OUT.mkdir(parents=True, exist_ok=True)
CHARACTERS = root / "game/art/character"

FPS_IN = 24     # the glTF importer keys at the scene rate
FPS = 30        # the game's clips are baked at 30 Hz
tau = 2 * pi
clock = {}
started = time.perf_counter()


def lap(label, since):
    clock[label] = round(time.perf_counter() - since, 2)
    print(f"[{clock[label]:7.2f} s] {label}")
    return time.perf_counter()


# Game bone <- library bone. Chest takes the upper spine, Head takes neck and head.
MAP = {"Hips": "DEF-hips", "Chest": "DEF-spine.003", "Head": "DEF-head"}
for k, s in (("L", ".L"), ("R", ".R")):
    MAP.update({"Arm" + k: "DEF-upper_arm" + s, "Elbow" + k: "DEF-forearm" + s, "Hand" + k: "DEF-hand" + s,
                "Thigh" + k: "DEF-thigh" + s, "Shin" + k: "DEF-shin" + s, "Boot" + k: "DEF-foot" + s})
# Rest poses are lined up along these segments: game child joint, library child joint.
SEGMENT = {"Arm": ("Elbow", "DEF-forearm"), "Elbow": ("Hand", "DEF-hand"),
           "Thigh": ("Shin", "DEF-shin"), "Shin": ("Boot", "DEF-foot")}
ORDER = ["Hips", "Chest", "Head", "Cape", "ArmL", "ElbowL", "HandL", "ArmR", "ElbowR", "HandR",
         "ThighL", "ShinL", "BootL", "ThighR", "ShinR", "BootR"]
FACE = Matrix.Rotation(pi, 3, "Z")      # library faces -Y, the game +Y

# The three clips and what each competes with.
CLIPS = {"Walk": "Walk_Loop", "Swing": "Sword_Attack", "Kneel": "Fixing_Kneeling"}

# Dressed looks for the mesh checks. Hood replaces hair, as in traveler.gd.
HEAD = ["Skin", "Eyes", "Lashes", "Brows"]
LOOKS = {"shirt": HEAD + ["Hands", "Tunic", "Belt", "Breeches", "Boots", "Hair", "Sword"],
         "mantle": HEAD + ["Hands", "Tunic", "Belt", "Breeches", "Boots", "Ember", "Hood", "Sword"]}
BODY = ["Skin", "Hands", "Tunic", "Breeches", "Boots"]     # closed surfaces a cloth must stay outside
CLOTH = ["Ember", "Hood"]


# ---------------------------------------------------------------- scene helpers

def clear_all():
    for store in (bpy.data.objects, bpy.data.meshes, bpy.data.armatures, bpy.data.actions):
        for item in list(store):
            store.remove(item)


def import_glb(path):
    before = set(bpy.data.objects)
    acts = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=str(path), bone_heuristic="BLENDER")
    new = [o for o in bpy.data.objects if o not in before]
    rig = next(o for o in new if o.type == "ARMATURE")
    for o in new:
        if o.type == "MESH" and o.parent is None:
            bpy.data.objects.remove(o)        # bone display shape
    if rig.animation_data:
        for t in list(rig.animation_data.nla_tracks):
            rig.animation_data.nla_tracks.remove(t)
        rig.animation_data.action = None
    actions = {a.name: a for a in bpy.data.actions if a not in acts}
    return rig, actions


def curves(action):
    """Bone channels of an action: {bone: {prop: [fcurve per index]}}."""
    bag = None
    if getattr(action, "slots", None) and len(action.slots):
        bag = anim_utils.action_get_channelbag_for_slot(action, action.slots[0])
    fcs = bag.fcurves if bag else action.fcurves
    out = {}
    for fc in fcs:
        if not fc.data_path.startswith('pose.bones["'):
            continue
        bone = fc.data_path.split('"')[1]
        prop = fc.data_path.rsplit(".", 1)[1]
        out.setdefault(bone, {}).setdefault(prop, {})[fc.array_index] = fc
    return out


class Rig:
    """Rest matrices and a pose solver that works from bases, without the depsgraph."""

    def __init__(self, ob):
        self.ob = ob
        self.world = ob.matrix_world.copy()
        self.rest = {b.name: self.world @ b.matrix_local for b in ob.data.bones}
        self.parent = {b.name: b.parent.name if b.parent else None for b in ob.data.bones}
        self.local = {n: (self.rest[p].inverted() @ self.rest[n]) if p else self.rest[n]
                      for n, p in self.parent.items()}
        self.order = []                                   # parents before children
        todo = [b.name for b in ob.data.bones if not b.parent]
        while todo:
            n = todo.pop(0)
            self.order.append(n)
            todo += [c.name for c in ob.data.bones[n].children]

    def pose(self, basis):
        """World matrices from {bone: basis}; missing bones keep their rest."""
        P = {}
        for n in self.order:
            p = self.parent[n]
            P[n] = (P[p] if p else Matrix.Identity(4)) @ self.local[n] @ basis.get(n, Matrix.Identity(4))
        return P

    def basis(self, P):
        """Bases from world matrices."""
        out = {}
        for n in self.order:
            p = self.parent[n]
            out[n] = (self.local[n].inverted() @ (P[p].inverted() if p else Matrix.Identity(4)) @ P[n])
        return out

    def head(self, n):
        return self.rest[n].translation.copy()


def sample_action(chan, frame):
    """Bases of every animated bone at a (fractional) frame."""
    out = {}
    for bone, props in chan.items():
        loc = Vector([props["location"][i].evaluate(frame) if i in props.get("location", {}) else 0 for i in range(3)])
        if "rotation_quaternion" in props:
            q = Quaternion([props["rotation_quaternion"][i].evaluate(frame) if i in props["rotation_quaternion"] else (1 if i == 0 else 0)
                            for i in range(4)]).normalized()
        else:
            q = Quaternion()
        sc = Vector([props["scale"][i].evaluate(frame) if i in props.get("scale", {}) else 1 for i in range(3)])
        out[bone] = Matrix.LocRotScale(loc, q, sc)
    return out


def rotation_between(a, b):
    return a.normalized().rotation_difference(b.normalized()).to_matrix()


# ---------------------------------------------------------------- retarget

class Retarget:
    def __init__(self, src, dst, sword_tip):
        self.src, self.dst = src, dst
        S, T = src.rest, dst.rest
        # Scale by leg length: hip joint to ankle.
        leg_s = (S["DEF-thigh.L"].translation - S["DEF-foot.L"].translation).length
        leg_t = (T["ThighL"].translation - T["BootL"].translation).length
        self.k = leg_t / leg_s
        self.mid_s = (S["DEF-thigh.L"].translation + S["DEF-thigh.R"].translation) / 2
        self.mid_t = (T["ThighL"].translation + T["ThighR"].translation) / 2
        self.align = {}
        for n, s in MAP.items():
            base = n[:-1] if n[-1] in "LR" else n
            side = n[-1] if n[-1] in "LR" else ""
            if base in SEGMENT:
                tc, sc = SEGMENT[base]
                d_t = T[tc + side].translation - T[n].translation
                d_s = FACE @ (S[sc + "." + side].translation - S[s].translation)
                self.align[n] = rotation_between(d_t, d_s)
            elif base == "Hand":
                self.align[n] = self.align["Elbow" + side]
            else:
                self.align[n] = Matrix.Identity(3)
        self.tip = sword_tip     # in the HandR rest frame of dst
        self.soles = {}          # sole and toe points of each boot, in its rest frame
        self.knee = .055 * leg_t / .858      # knee joint to the front of the breeches
        self.lengths = {k: ((T["Shin" + k].translation - T["Thigh" + k].translation).length,
                            (T["Boot" + k].translation - T["Shin" + k].translation).length) for k in "LR"}
        print(f"leg scale {self.k:.3f}")

    def solve(self, src_basis, ik=True, cape=None, drift=Vector(), pin=False, lift=0.0):
        """World matrices of the game rig for one library pose."""
        S = self.src.pose(src_basis)
        Rs, Rt = self.src.rest, self.dst.rest
        P = {}
        R = {}
        for n, s in MAP.items():
            D = FACE @ (S[s].to_3x3() @ Rs[s].to_3x3().inverted()) @ FACE.inverted()
            R[n] = D @ self.align[n] @ Rt[n].to_3x3()
        # Cape: follows the chest, with an optional extra turn in model axes.
        chest = R["Chest"] @ Rt["Chest"].to_3x3().inverted()
        R["Cape"] = chest @ (cape if cape is not None else Matrix.Identity(3)) @ Rt["Cape"].to_3x3()
        # Hips: the point between the hip joints follows the library's, scaled.
        mid = (S["DEF-thigh.L"].translation + S["DEF-thigh.R"].translation) / 2 - drift
        mid_t = self.mid_t + self.k * (FACE @ (mid - self.mid_s)) + Vector((0, 0, lift))
        hips_off = Rt["Hips"].translation - self.mid_t
        hips_rot = R["Hips"] @ Rt["Hips"].to_3x3().inverted()
        P["Hips"] = Matrix.Translation(mid_t + hips_rot @ hips_off) @ R["Hips"].to_4x4()
        for n in ORDER[1:]:
            p = self.dst.parent[n]
            head = (P[p] @ self.dst.local[n]).translation
            P[n] = Matrix.Translation(head) @ R[n].to_4x4()
        if ik:
            for k, s in (("L", ".L"), ("R", ".R")):
                # Where the library's ankle is, relative to its own hip joint, scaled.
                ankle = S["DEF-foot" + s].translation - drift
                hip_s = S["DEF-thigh" + s].translation - drift
                want = P["Thigh" + k].translation + self.k * (FACE @ (ankle - hip_s)) - Vector((0, 0, lift))
                if pin:
                    # Hand fix for a clip that should not step: keep the boot on its stance.
                    want = Rt["Boot" + k].translation.copy()
                self.leg(P, k, want)
                # The game's boot is rigid (no toe joint): lift the ankle until no sole point is underground.
                low = min((P["Boot" + k] @ q).z for q in self.soles[k])
                if low < 0:
                    want.z -= low
                    self.leg(P, k, want)
            # A kneeling knee must rest on the ground, not in it: lift the body, keep the feet.
            knee = min(P["Shin" + k].translation.z for k in "LR")
            if knee < self.knee - 1e-4 and lift == 0.0:
                return self.solve(src_basis, ik, cape, drift, pin, self.knee - knee)
        return P

    def leg(self, P, k, want):
        """Two-bone solve: move the ankle to `want`, keep the knee's plane and the boot's turn."""
        l1, l2 = self.lengths[k]
        hip = P["Thigh" + k].translation
        knee = P["Shin" + k].translation
        d = want - hip
        dist = min(max(d.length, abs(l1 - l2) + 1e-4), l1 + l2 - 1e-4)
        d = d.normalized()
        pole = (knee - hip) - d * (knee - hip).dot(d)
        if pole.length < 1e-6:
            pole = Vector((0, 1, 0))
        pole.normalize()
        a = acos(max(-1, min(1, (l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist))))
        knee_new = hip + (d * cos(a) + pole * sin(a)) * l1
        ankle_new = hip + d * dist
        boot = P["Boot" + k].to_3x3()
        thigh = rotation_between(knee - hip, knee_new - hip) @ P["Thigh" + k].to_3x3()
        P["Thigh" + k] = Matrix.Translation(hip) @ thigh.to_4x4()
        shin_head = (P["Thigh" + k] @ self.dst.local["Shin" + k]).translation
        shin_rot = thigh @ (self.dst.local["Shin" + k].to_3x3())
        boot_head = shin_head + shin_rot @ self.dst.local["Boot" + k].translation
        shin_rot = rotation_between(boot_head - shin_head, ankle_new - shin_head) @ shin_rot
        P["Shin" + k] = Matrix.Translation(shin_head) @ shin_rot.to_4x4()
        head = (P["Shin" + k] @ self.dst.local["Boot" + k]).translation
        P["Boot" + k] = Matrix.Translation(head) @ boot.to_4x4()


def continuous(quats):
    for i in range(1, len(quats)):
        if quats[i].dot(quats[i - 1]) < 0:
            quats[i].negate()
    return quats


def write_action(rig, name, frames):
    """frames: list of {bone: basis}. Keys rotation on every bone, location on Hips."""
    ob = rig.ob
    ob.animation_data_create()
    action = bpy.data.actions.new(name)
    ob.animation_data.action = action
    for b in ob.pose.bones:
        b.rotation_mode = "QUATERNION"
    qs = {n: continuous([f[n].to_quaternion() for f in frames]) for n in frames[0]}
    for i, f in enumerate(frames):
        for b in ob.pose.bones:
            b.rotation_quaternion = qs[b.name][i]
            b.location = f[b.name].translation if b.name == "Hips" else (0, 0, 0)
            b.scale = (1, 1, 1)
            b.keyframe_insert("rotation_quaternion", frame=i)
            if b.name == "Hips":
                b.keyframe_insert("location", frame=i)
    action.use_fake_user = True
    ob.animation_data.action = None
    return action


# ---------------------------------------------------------------- measurements

def world_points(rig, P, name, local):
    return P[name] @ local


def mesh_state(objs, P, rig):
    """Evaluate the dressed pieces at pose P. Returns {piece: (verts Nx3, tris)}."""
    basis = rig.basis(P)
    for b in rig.ob.pose.bones:
        b.rotation_mode = "QUATERNION"
        b.matrix_basis = basis[b.name]
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    out = {}
    for name, ob in objs.items():
        ev = ob.evaluated_get(dg)
        me = ev.to_mesh()
        n = len(me.vertices)
        co = np.empty(n * 3)
        me.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3) @ np.array(ev.matrix_world.to_3x3()).T + np.array(ev.matrix_world.translation)
        me.calc_loop_triangles()
        tris = np.empty(len(me.loop_triangles) * 3, int)
        me.loop_triangles.foreach_get("vertices", tris)
        out[name] = (co, tris.reshape(-1, 3))
        ev.to_mesh_clear()
    return out


def inside_depth(points, verts, tris, reach=.08):
    """Depth of each point behind a surface (outward normals), 0 if outside or far."""
    tree = BVHTree.FromPolygons([tuple(v) for v in verts], [tuple(t) for t in tris], all_triangles=True)
    depth = np.zeros(len(points))
    for i, p in enumerate(points):
        hit = tree.find_nearest(Vector(p), reach)
        if hit[0] is None:
            continue
        loc, normal, _, dist = hit
        if (Vector(p) - loc).dot(normal) < 0:
            depth[i] = dist
    return depth


def union(state, names):
    vs, ts, off = [], [], 0
    for n in names:
        if n in state:
            v, t = state[n]
            vs.append(v)
            ts.append(t + off)
            off += len(v)
    return np.concatenate(vs), np.concatenate(ts)


def check_pose(state, masks):
    """Per-frame numbers for one dressed pose.

    `masks` picks the vertices that count: cloth that is already behind the body in
    the approved standing pose (a collar under the hood, say) is left out, as are the
    wrists inside their cuffs and the sword's grip inside the fist. What remains is
    clipping that the motion causes.
    """
    r = {}
    for piece in ("Boots", "Breeches", "Hands", "Tunic"):
        r[piece + "_floor_mm"] = float(state[piece][0][:, 2].min() * 1000)
    body_v, body_t = union(state, BODY)
    for c in CLOTH:
        if c in state:
            d = inside_depth(state[c][0][masks[c]], body_v, body_t)
            r[c + "_into_body_max_mm"] = float(d.max() * 1000)
            r[c + "_verts_over_10mm"] = int((d > .01).sum())
            r[c + "_floor_mm"] = float(state[c][0][:, 2].min() * 1000)
    if "Sword" in state:
        rest_v, rest_t = union(state, ["Skin", "Tunic", "Breeches", "Boots"])
        d = inside_depth(state["Sword"][0][masks["Sword"]], rest_v, rest_t)
        r["blade_into_body_max_mm"] = float(d.max() * 1000)
        r["blade_verts_inside"] = int((d > .005).sum())
    return r


def make_masks(state, dst):
    """From the reference pose: which vertices each check counts."""
    body_v, body_t = union(state, BODY)
    masks = {}
    for c in CLOTH:
        if c in state:
            masks[c] = inside_depth(state[c][0], body_v, body_t) < .003
    hands = state["Hands"][0]
    wrists = np.array([np.array(dst.head("HandL")), np.array(dst.head("HandR"))])
    masks["Hands"] = np.min(np.linalg.norm(hands[:, None] - wrists[None], axis=2), axis=1) > .07 * (dst.head("Hips").z / .948)
    if "Sword" in state:
        masks["Sword"] = np.linalg.norm(state["Sword"][0] - wrists[1], axis=1) > .2 * (dst.head("Hips").z / .948)
    return masks


def summarise(rows):
    keys = rows[0].keys()
    out = {}
    for k in keys:
        vals = [r[k] for r in rows]
        if k.endswith("floor_mm"):
            out[k] = round(min(vals), 1)
        else:
            out[k + "_worst"] = round(max(vals), 1)
            if k.endswith("max_mm"):
                out[k.replace("max_mm", "frames_over_10mm")] = sum(v > 10 for v in vals)
            else:
                out[k + "_mean"] = round(float(np.mean(vals)), 2)
    out["frames"] = len(rows)
    return out


def glb_animation_bytes(path):
    """Bytes of keyframe data per animation in a GLB, from its accessors."""
    data = Path(path).read_bytes()
    length = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + length])
    size = {5126: 4, 5123: 2, 5121: 1, 5125: 4, 5122: 2, 5120: 1}
    comps = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
    out = {}
    for anim in doc.get("animations", []):
        used = set()
        for s in anim["samplers"]:
            used.update([s["input"], s["output"]])
        out[anim["name"]] = sum(doc["accessors"][a]["count"] * size[doc["accessors"][a]["componentType"]]
                                * comps[doc["accessors"][a]["type"]] for a in used)
    return out, len(data)


# ---------------------------------------------------------------- the trial

def foot_track(P, k, ankle_height):
    """Sole point under the ankle, in rig space."""
    return (P["Boot" + k] @ Vector((0, 0, 0))) - Vector((0, 0, ankle_height))


def run():
    t0 = time.perf_counter()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS_IN
    report = {"pack": str(PACK.name), "bodies": {}, "clock_s": clock}
    t0 = lap("start Blender", t0)
    for body in ["human", "halfling_m"]:
        clear_all()
        bpy.context.scene.render.fps = FPS_IN
        src_ob, src_actions = import_glb(PACK)
        for o in list(bpy.data.objects):
            if o.type == "MESH":
                bpy.data.objects.remove(o)      # the mannequin is not needed
        src = Rig(src_ob)
        dst_ob, scripted = import_glb(CHARACTERS / f"{body}.glb")
        dst = Rig(dst_ob)
        objs = {o.name: o for o in bpy.data.objects if o.type == "MESH" and o.parent == dst_ob}
        t0 = lap(f"{body}: import pack and game rig", t0)
        # The sword's point in the HandR rest frame: the vertex farthest from the fist.
        sw = objs["Sword"]
        co = np.array([sw.matrix_world @ v.co for v in sw.data.vertices])
        hand = np.array(dst.head("HandR"))
        tip_w = Vector(co[np.argmax(np.linalg.norm(co - hand, axis=1))])
        tip_local = dst.rest["HandR"].inverted() @ tip_w
        rt = Retarget(src, dst, tip_local)
        boots = np.array([objs["Boots"].matrix_world @ v.co for v in objs["Boots"].data.vertices])
        for k, sign in (("L", -1), ("R", 1)):
            foot = dst.head("Boot" + k).z
            sole = boots[(boots[:, 2] < foot * .9) & (np.sign(boots[:, 0]) == sign)]
            inv = dst.rest["Boot" + k].inverted()
            rt.soles[k] = [inv @ Vector(q) for q in sole]
        info_soles = {k: len(v) for k, v in rt.soles.items()}
        ankle_h = dst.head("BootL").z
        info = {"leg_scale": round(rt.k, 4), "sole_points": info_soles, "clips": {}}

        def lib(name):
            return curves(src_actions[CLIPS[name]]), src_actions[CLIPS[name]].frame_range[1] / FPS_IN

        # -------- Walk: phase 0 at the left heel strike, one cycle over 1 s like the game's.
        chan, length = lib("Walk")
        grid = np.linspace(0, length, 97)[:-1]
        mids, ankles = [], []
        for t in grid:
            S = src.pose(sample_action(chan, t * FPS_IN))
            mids.append(np.array((S["DEF-thigh.L"].translation + S["DEF-thigh.R"].translation) / 2))
            ankles.append(np.array(FACE @ (S["DEF-foot.L"].translation - (S["DEF-thigh.L"].translation))))
        mids, ankles = np.array(mids), np.array(ankles)
        drift_total = Vector(np.array(src.pose(sample_action(chan, length * FPS_IN))["DEF-hips"].translation)
                             - np.array(src.pose(sample_action(chan, 0))["DEF-hips"].translation))
        t_strike = float(grid[np.argmax(ankles[:, 1])])
        # Remove any travel left in the clip, evenly over the cycle.
        travel = drift_total.length
        if drift_total.length < .01:
            drift_total = Vector()
        n = 30
        walk = {}
        for variant in ("ik", "raw"):
            frames, worlds = [], []
            for i in range(n + 1):
                u = i / n
                ts = (t_strike + u * length) % length
                a = u * tau
                cape = Euler((-.19 - .069 * cos(2 * a), .058 * -sin(a - .42), -.075 * sin(a - .42))).to_matrix()
                P = rt.solve(sample_action(chan, ts * FPS_IN), ik=variant == "ik", cape=cape,
                             drift=drift_total * (ts / length))
                worlds.append(P)
                frames.append(dst.basis(P))
            walk[variant] = (frames, worlds)
        # Ground covered per cycle so a planted boot does not slide: -dy/dphase while low.
        def stride_of(worlds):
            soles = np.array([np.array(foot_track(P, "L", ankle_h)) for P in worlds[:-1]])
            z = soles[:, 2]
            dy = -(np.roll(soles[:, 1], -1) - np.roll(soles[:, 1], 1)) * len(soles) / 2
            low = z < z.min() + .01
            return float(np.median(dy[low])), float(z.min()), float(z.max()), int(low.sum())
        stride, zlo, zhi, planted = stride_of(walk["ik"][1])
        stride_raw, zlo_raw, _, _ = stride_of(walk["raw"][1])
        sc_chan = curves(scripted["Walk"])
        sc_worlds = [dst.pose(sample_action(sc_chan, i / n * FPS_IN)) for i in range(n + 1)]
        sc_stride, sc_lo, sc_hi, sc_planted = stride_of(sc_worlds)
        info["clips"]["Walk"] = {
            "source": CLIPS["Walk"], "source_length_s": round(length, 3), "game_length_s": 1.0,
            "root_travel_m": round(travel, 4),
            "phase0_source_time_s": round(t_strike, 3),
            "stride_m": round(stride, 3), "stride_raw_m": round(stride_raw, 3),
            "natural_speed_mps": round(stride / length, 3),
            "sole_low_high_mm": [round(zlo * 1000, 1), round(zhi * 1000, 1)],
            "sole_low_raw_mm": round(zlo_raw * 1000, 1), "planted_samples_of_30": planted,
            "scripted_stride_check_m": round(sc_stride, 3),
            "scripted_sole_low_high_mm": [round(sc_lo * 1000, 1), round(sc_hi * 1000, 1)]}
        t0 = lap(f"{body}: retarget Walk", t0)

        # -------- Swing: find the library's sweep from the sword point, then warp it into 0.433 s.
        chan, length = lib("Swing")
        grid = np.linspace(0, length, int(length * 60) + 1)
        tips = np.array([np.array(rt.solve(sample_action(chan, t * FPS_IN))["HandR"] @ tip_local) for t in grid])
        speed = np.linalg.norm(np.gradient(tips, grid, axis=0), axis=1)
        peak = int(np.argmax(speed))
        # The game's check: the point on the right at 0.10 s, across on the left at 0.24 s.
        right = int(np.argmax(tips[:peak + 1, 0]))
        left = peak + int(np.argmin(tips[peak:, 0]))
        events_src = [0.0, float(grid[right]), float(grid[left]), float(length)]
        events_out = [0.0, 0.09, 0.245, 13 / FPS]
        n = 13
        frames, worlds = [], []
        for i in range(n + 1):
            t_out = i / FPS
            ts = float(np.interp(t_out, events_out, events_src))
            P = rt.solve(sample_action(chan, ts * FPS_IN))
            worlds.append(P)
            frames.append(dst.basis(P))
        swing = (frames, worlds)
        pinned = ([], [])
        for i in range(n + 1):
            ts = float(np.interp(i / FPS, events_out, events_src))
            P = rt.solve(sample_action(chan, ts * FPS_IN), pin=True)
            pinned[1].append(P)
            pinned[0].append(dst.basis(P))
        sc_chan = curves(scripted["Swing"])
        sc_tips = np.array([np.array(dst.pose(sample_action(sc_chan, t * FPS_IN))["HandR"] @ tip_local)
                            for t in np.linspace(0, 13 / FPS, 27)])
        segs = [(events_src[i + 1] - events_src[i]) / (events_out[i + 1] - events_out[i]) for i in range(3)]
        info["clips"]["Swing"] = {
            "source": CLIPS["Swing"], "source_length_s": round(length, 3), "game_length_s": round(13 / FPS, 3),
            "root_travel_m": round((src.pose(sample_action(chan, length * FPS_IN))["DEF-hips"].translation
                                    - src.pose(sample_action(chan, 0))["DEF-hips"].translation).length, 4),
            "tip_peak_speed_source_mps": round(float(speed[peak]), 2), "peak_at_source_s": round(float(grid[peak]), 3),
            "right_extreme_source_s": events_src[1], "left_extreme_source_s": events_src[2],
            "tip_x_right_m": round(float(tips[right, 0]), 3), "tip_x_left_m": round(float(tips[left, 0]), 3),
            "tip_height_at_right_left_m": [round(float(tips[right, 2]), 3), round(float(tips[left, 2]), 3)],
            "warp_speedup_windup_sweep_recover": [round(s, 2) for s in segs],
            "scripted_tip_x_range_m": [round(float(sc_tips[:, 0].min()), 3), round(float(sc_tips[:, 0].max()), 3)],
            "scripted_tip_height_range_m": [round(float(sc_tips[:, 2].min()), 3), round(float(sc_tips[:, 2].max()), 3)],
            "library_tip_height_range_m": [round(float(tips[:, 2].min()), 3), round(float(tips[:, 2].max()), 3)]}
        t0 = lap(f"{body}: retarget Swing", t0)

        # -------- Kneel: native timing, resampled at 30 Hz. Human only: it is a new motion.
        kneel = None
        if body == "human":
            chan, length = lib("Kneel")
            n = int(round(length * FPS))
            frames, worlds = [], []
            for i in range(n + 1):
                P = rt.solve(sample_action(chan, i / FPS * FPS_IN))
                worlds.append(P)
                frames.append(dst.basis(P))
            kneel = (frames, worlds)
            info["clips"]["Kneel"] = {"source": CLIPS["Kneel"], "source_length_s": round(length, 3),
                                      "game_length_s": round(n / FPS, 3)}
            t0 = lap(f"{body}: retarget Kneel", t0)

        # -------- Mesh checks: scripted beside library, in a plain shirt and in Ember with the hood.
        checks = {}
        cases = {"Walk scripted": sc_worlds, "Walk library": walk["ik"][1], "Walk library raw": walk["raw"][1],
                 "Swing scripted": [dst.pose(sample_action(curves(scripted["Swing"]), i / FPS * FPS_IN)) for i in range(14)],
                 "Swing library": swing[1], "Swing library pinned": pinned[1],
                 "Idle scripted": [dst.pose(sample_action(curves(scripted["Idle"]), i / FPS * FPS_IN)) for i in range(0, 97, 4)]}
        if kneel:
            cases["Kneel library"] = kneel[1][::2]
        for look, names in LOOKS.items():
            show = {n: objs[n] for n in names if n in objs}
            for o in objs.values():
                o.hide_viewport = o.name not in show
            masks = make_masks(mesh_state(show, cases["Idle scripted"][0], dst), dst)
            for label, worlds in cases.items():
                rows = [check_pose(mesh_state(show, P, dst), masks) for P in worlds]
                checks[f"{label} / {look}"] = summarise(rows)
                print(body, label, look, checks[f"{label} / {look}"])
        for o in objs.values():
            o.hide_viewport = False
        # Planted feet in clips that should not travel: how far a low boot moves.
        def still_feet(worlds):
            worst = 0.0
            for k in "LR":
                s = np.array([np.array(foot_track(P, k, ankle_h)) for P in worlds])
                low = s[:, 2] < s[:, 2].min() + .02
                if low.sum() > 1:
                    worst = max(worst, float(np.linalg.norm(s[low][:, :2] - s[low][:, :2].mean(0), axis=1).max()))
            return round(worst * 1000, 1)
        info["planted_foot_wander_mm"] = {"Swing scripted": still_feet(cases["Swing scripted"]),
                                          "Swing library": still_feet(swing[1]),
                                          "Swing library pinned": still_feet(pinned[1])}
        if kneel:
            info["planted_foot_wander_mm"]["Kneel library"] = still_feet(kneel[1])
        info["mesh_checks"] = checks
        t0 = lap(f"{body}: mesh checks", t0)

        # -------- Export the rig with the library clips only.
        for a in list(bpy.data.actions):
            bpy.data.actions.remove(a)
        bpy.data.objects.remove(src_ob)
        for o in list(objs.values()):
            if o.name != "Eyes":        # one tiny skinned piece makes Godot build a Skeleton3D
                bpy.data.objects.remove(o)
        bpy.context.scene.render.fps = FPS
        write_action(dst, "LibWalk", walk["ik"][0])
        write_action(dst, "LibWalkRaw", walk["raw"][0])
        write_action(dst, "LibSwing", swing[0])
        write_action(dst, "LibSwingPinned", pinned[0])
        if kneel:
            write_action(dst, "LibKneel", kneel[0])
        path = OUT / f"trial_{body}.glb"
        bpy.ops.object.select_all(action="DESELECT")
        dst_ob.select_set(True)
        objs["Eyes"].select_set(True)
        bpy.ops.export_scene.gltf(
            filepath=str(path), use_selection=True, export_animations=True,
            export_format="GLB", export_animation_mode="ACTIONS", export_force_sampling=True,
            export_yup=True, export_materials="NONE")
        sizes, total = glb_animation_bytes(path)
        game_sizes, _ = glb_animation_bytes(CHARACTERS / f"{body}.glb")
        info["clip_bytes"] = {"library": sizes, "scripted": game_sizes, "trial_glb_bytes": total}
        report["bodies"][body] = info
        t0 = lap(f"{body}: export", t0)
    report["total_s"] = round(time.perf_counter() - started, 1)
    (OUT / "measure.json").write_text(json.dumps(report, indent=1))
    print(json.dumps(report, indent=1))


run()
