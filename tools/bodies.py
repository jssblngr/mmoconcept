"""Shape and pose the CC0 MakeHuman body for The Clearing. NumPy only.

The character generator (tools/characters.py) calls build() inside Blender.
It can also run on its own for quick checks:

    python3 tools/bodies.py /tmp/makehuman

Game coordinates are metres with the origin between the soles, +X to the
character's right, +Y forward and +Z up, as the game expects.
"""

import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import makehuman as mh  # noqa: E402

# Sole thickness of every boot. The body stands on it.
SOLE = 0.016
# The human is 1.76 m in boots. The elf shares his skeleton and is drawn
# 3.5% larger in the game, so she stands about 1.82 m.
HEIGHT = dict.fromkeys(mh.BODIES, 1.76)  # common tailoring space, before rig fitting
ELF_SCALE = 1.035

# Heights of the human's landmarks. Every cut in pieces.py and garments.py was
# first written in these metres. Body.z() carries such a height onto another
# skeleton, so one cutting pattern serves every race.
REF = {"sole": SOLE, "ankle": .09, "knee": .529, "hip": .948, "chest": 1.038, "shoulder": 1.366, "neck": 1.519}
ORDER = ("sole", "ankle", "knee", "hip", "chest", "shoulder", "neck")

# The human's head against MakeHuman's: enlarged 12%, then scaled back to height.
HUMAN_HEAD = 1.1034
# Skeletons other than the human's. Each race is shaped at "pattern size",
# where its head is as large as the human's, so every measure on the head
# carries over unchanged; tools/characters.py then scales the finished pieces
# and joints by `bake`. Heights are where the landmarks land at pattern size.
# `girth` is how wide the body is against the human's at each landmark, `arm`
# and `hand` how long, and `stance` how far each foot moves in under the hip. The last three scale the cutting patterns: `cloth` for
# seam allowances, trims and buckles, `tall` for lengths down the body and
# `wide` for distances across it.
RIGS = {
    # About 1.12 m in boots and under five heads tall: short legs, a long
    # trunk for the height, a short neck, large hands and feet.
    "halfling": {
        "z": {"sole": SOLE, "ankle": .074, "knee": .304, "hip": .53, "chest": .6, "shoulder": .845, "neck": .94},
        "girth": {"sole": .9, "ankle": .88, "knee": .86, "hip": .78, "chest": .8, "shoulder": .79, "neck": .86},
        "arm": .74, "arm_girth": 1.1, "hand": 1.12, "head": 1.0, "bake": .95, "stance": .02,
        "cloth": .8, "tall": .62, "wide": .78, "blade": .68},
}
# Which skeleton each body is bound to, and its size in the game against the
# body that defines the skeleton.
SPEC = {"human": {"rig": "human"}, "elf": {"rig": "human", "draw": ELF_SCALE},
        "halfling_m": {"rig": "halfling"}, "halfling_f": {"rig": "halfling", "draw": .955},
        # Dwarves are tailored on the human skeleton and carried onto their own
        # afterwards (tools/dwarves.py). They were made before the finishing steps
        # below reached the human and elf, and keep their first cut for now.
        "dwarf_m": {"rig": "human", "refined": False}, "dwarf_f": {"rig": "human", "refined": False},
        # The fine-detail trial (tools/fine.py). His head is nearer life size,
        # as on his concept sheet, and he is drawn taller than the elf woman.
        "elf_m": {"rig": "human", "draw": 1.06, "head": 1.1}}

# MakeHuman's 163 bones collapse onto the 17 game bones. A dict splits weight.
ARM = {"shoulder01": {"Arm": .78, "Chest": .22}, "upperarm01": "Arm", "upperarm02": "Arm",
       "lowerarm01": "Elbow", "lowerarm02": "Elbow", "wrist": "Hand"}
LEG = {"upperleg01": "Thigh", "upperleg02": "Thigh", "lowerleg01": "Shin", "lowerleg02": "Shin",
       "foot": "Boot"}
TRUNK = {"root": "Hips", "spine05": "Hips", "pelvis": "Hips", "spine04": "Chest", "spine03": "Chest",
         "spine02": "Chest", "spine01": "Chest", "clavicle": "Chest", "breast": "Chest",
         "neck01": {"Chest": .55, "Head": .45}, "neck02": "Head", "neck03": "Head"}


def game_bone(name):
    base, _, side = name.partition(".")
    side = {"L": "L", "R": "R"}.get(side, "")
    for table in (ARM, LEG):
        if base in table:
            v = table[base]
            return {k + side if k not in ("Chest",) else k: w for k, w in v.items()} \
                if isinstance(v, dict) else {v + side: 1.0}
    if base in TRUNK:
        v = TRUNK[base]
        return v if isinstance(v, dict) else {v: 1.0}
    if base.startswith(("finger", "metacarpal")):
        return {"Hand" + side: 1.0}
    if base.startswith("toe"):
        return {"Boot" + side: 1.0}
    return {"Head": 1.0}  # face, jaw, eyes, tongue


BONES = ["Hips", "Chest", "Head", "Cape"] + [n + k for k in "LR" for n in
                                             ("Thigh", "Shin", "Boot", "Arm", "Elbow", "Hand")]


def unit(v):
    return v / np.linalg.norm(v)


def frame(a, b):
    """Orthonormal basis with first axis a and b in the first plane."""
    a = unit(a)
    b = unit(b - a * a.dot(b))
    return np.column_stack([a, b, np.cross(a, b)])


def align(a0, b0, a1, b1):
    return frame(a1, b1) @ frame(a0, b0).T


def axis_angle(axis, angle):
    x, y, z = unit(np.asarray(axis, float))
    c, s = np.cos(angle), np.sin(angle)
    return np.array([[c + x * x * (1 - c), x * y * (1 - c) - z * s, x * z * (1 - c) + y * s],
                     [y * x * (1 - c) + z * s, c + y * y * (1 - c), y * z * (1 - c) - x * s],
                     [z * x * (1 - c) - y * s, z * y * (1 - c) + x * s, c + z * z * (1 - c)]])


def swing(a, b):
    """Shortest rotation taking direction a to b."""
    a, b = unit(a), unit(b)
    axis = np.cross(a, b)
    if np.linalg.norm(axis) < 1e-9:
        return np.eye(3)
    return axis_angle(axis, np.arccos(np.clip(a.dot(b), -1, 1)))


def twist_split(r, axis, share):
    """Keep the swing of r and only a share of its twist about axis."""
    s = swing(axis, r @ axis)
    t = s.T @ r
    angle = np.arctan2((t[2, 1] - t[1, 2]) * axis[0] + (t[0, 2] - t[2, 0]) * axis[1]
                       + (t[1, 0] - t[0, 1]) * axis[2], np.trace(t) - 1)
    return s @ axis_angle(axis, angle * share)


class Body:
    def __init__(self, cache, name):
        cache = Path(cache)
        self.name = name
        verts, self.uvs, self.faces = mh.read_obj(cache / "data/3dobjs/base.obj")
        p = np.array(verts)
        recipe = mh.BODIES[name]
        for path, w in mh.macro_targets(recipe).items():
            self.add_target(p, cache / path, w)
        for path, w in mh.DETAILS[name].items():
            self.add_target(p, cache / "data/targets" / path, w)
        self.ear = np.zeros(len(p))
        self.rig = SPEC[name]["rig"]
        self.refined = SPEC[name].get("refined", True)
        for stem, w in mh.EAR_SHAPES.get(name, {}).items():
            for side in "lr":
                moved = self.add_target(p, cache / "data/targets" / stem.format(side), w)
                if "pointed" in stem:
                    self.ear = np.maximum(self.ear, moved)
        if name == "elf":
            for path in mh.EARS:
                moved = self.add_target(p, cache / "data/targets" / path,
                                        1.0 if "pointed" in path else .55)
                # Only the pointed shape is confined to the ear itself.
                if "pointed" in path:
                    self.ear = np.maximum(self.ear, moved)
        self.rest = p
        self.unit_scale = .0955  # metres per MakeHuman decimetre, for reports
        skeleton = json.loads((cache / "data/rigs/default.mhskel").read_text())
        self.parent = {k: v["parent"] for k, v in skeleton["bones"].items()}
        self.joint = {k: p[v].mean(0) for k, v in skeleton["joints"].items()}
        weights = json.loads((cache / "data/rigs/default_weights.mhw").read_text())["weights"]
        self.names = sorted(weights)
        index = {n: i for i, n in enumerate(self.names)}
        self.weights = np.zeros((len(p), len(self.names)))
        for n, rows in weights.items():
            for i, w in rows:
                self.weights[int(i), index[n]] = w
        total = self.weights.sum(1, keepdims=True)
        self.weights /= np.where(total > 0, total, 1)
        self.groups = {}
        for i, (g, ids, _) in enumerate(self.faces):
            self.groups.setdefault(g, []).append(i)

    @staticmethod
    def add_target(p, path, w):
        moved = np.zeros(len(p))
        for i, x, y, z in mh.read_target(path):
            p[i] += w * np.array([x, y, z])
            moved[i] = np.linalg.norm([x, y, z])
        return moved

    def head(self, bone):
        return self.joint[bone + "____head"]

    def pose(self):
        """Lower the A-pose arms to hang at the sides and stand the feet under the hips."""
        rot = {}
        for side, s in (("L", 1), ("R", -1)):
            h = lambda b: self.head(b + "." + side)  # noqa: E731
            u0 = h("lowerarm01") - h("upperarm01")
            f0 = h("wrist") - h("lowerarm01")
            thumb0 = h("finger1-2") - h("wrist")
            # Upper arm about 9 degrees from the body, the elbow eased 7 degrees
            # forward and the palm toward the thigh with the thumb ahead.
            u1 = np.array([s * np.sin(.16), -np.cos(.16), .05])
            f1 = np.array([s * np.sin(.2), -np.cos(.2), .16])
            up = align(u0, np.cross(u0, f0), u1, np.cross(u1, [0, 0, 1]))
            fore = align(f0, thumb0, f1, np.array([-s * .12, 0, 1]))
            # The deltoid follows part of the way. Twist bones take half the roll.
            rot["shoulder01." + side] = twist_split(swing(u0, up @ u0 * .7 + u0 * .3), unit(u0), 0)
            rot["upperarm01." + side] = twist_split(up, unit(u0), .5)
            rot["upperarm02." + side] = up
            rot["lowerarm01." + side] = twist_split(fore, unit(f0), .5)
            rot["lowerarm02." + side] = fore
            leg0 = h("foot") - h("upperleg01")
            leg1 = np.array([s * .018, -1, .012]) * np.linalg.norm(leg0)
            rot["upperleg01." + side] = swing(leg0, leg1)
        self.rotations = rot
        local = self.curl_fingers()
        # World transforms: posed head plus a world rotation about the rest head.
        order, seen = [], set()

        def visit(b):
            if b in seen:
                return
            if self.parent[b]:
                visit(self.parent[b])
            seen.add(b)
            order.append(b)

        for b in self.parent:
            visit(b)
        self.world = {}
        for b in order:
            par = self.parent[b]
            pr, pt = self.world[par] if par else (np.eye(3), np.zeros(3))
            h = self.head(b)
            r = rot.get(b, pr @ local.get(b, np.eye(3)))
            # Rotation about the rest head, carried by the parent.
            moved = pr @ h + pt
            self.world[b] = (r, moved - r @ h)
        posed = np.zeros_like(self.rest)
        for i, n in enumerate(self.names):
            r, t = self.world[n]
            w = self.weights[:, i:i + 1]
            posed += w * (self.rest @ r.T + t)
        unweighted = self.weights.sum(1) == 0
        posed[unweighted] = self.rest[unweighted]
        self.posed = posed

    # Finger curl per joint in radians: knuckle, middle, tip. Thumb separately.
    GRIP = {"R": ((1.32, 1.6, .95), (.55, .5, .55)), "L": ((.42, .62, .38), (.22, .25, .2))}

    def curl_fingers(self):
        """Close the right hand round a sword grip and cup the left for the stone.

        Each phalanx turns toward the palm about an axis across the finger,
        measured on the rest mesh, so the grip follows this hand's own shape.
        """
        local = {}
        for side in "LR":
            h = lambda b: self.head(b + "." + side)  # noqa: E731
            t = lambda b: self.joint[b + "." + side + "____tail"]  # noqa: E731
            across = h("finger2-1") - h("finger5-1")
            middle = t("finger3-3") - h("finger3-1")
            palm = unit(np.cross(middle, across)) * (1 if side == "L" else -1)
            self.palm = getattr(self, "palm", {})
            self.palm[side] = palm
            fingers, thumb = self.GRIP[side]
            for f in range(1, 6):
                spread = 1 + .08 * (f - 3)  # the little finger curls a touch more
                for j in range(1, 4):
                    bone = f"finger{f}-{j}.{side}"
                    d = t(f"finger{f}-{j}") - h(f"finger{f}-{j}")
                    angle = (thumb if f == 1 else fingers)[j - 1] * (1 if f == 1 else spread)
                    axis = np.cross(d, palm if f > 1 else unit(palm + .9 * unit(across)))
                    local[bone] = axis_angle(axis, angle)
            local["finger1-1." + side] = self.wrap_thumb(side, local, palm)
        return local

    def wrap_thumb(self, side, local, palm):
        """Turn the thumb's base so its pad closes over the index finger.

        In the fist it lands on the index's middle joint. In the relaxed hand
        it lies along the first joint, just off the palm.
        """
        h = lambda b: self.head(b + "." + side)  # noqa: E731
        f21, f22, f23 = (local[f"finger2-{j}.{side}"] for j in (1, 2, 3))
        knuckle = h("finger2-1")
        middle = knuckle + f21 @ (h("finger2-2") - knuckle)
        if side == "R":
            target = middle + f21 @ f22 @ (h("finger2-3") - h("finger2-2")) * .35 - palm * .014
        else:
            target = knuckle + .62 * (middle - knuckle) + palm * .012
        a, b, c = h("finger1-1"), h("finger1-2"), h("finger1-3")
        tip = self.joint[f"finger1-3.{side}____tail"]
        bend2 = np.cross(c - b, palm)
        bend3 = np.cross(tip - c, palm)
        rng = np.random.default_rng(7)
        axes = rng.normal(size=(3000, 3))
        axes /= np.linalg.norm(axes, axis=1, keepdims=True)
        best = (1e9, np.eye(3))
        for angle in np.linspace(.1, 1.9, 19):
            # Rodrigues for every axis at once.
            k = axes
            kx = np.zeros((len(k), 3, 3))
            kx[:, 0, 1], kx[:, 0, 2], kx[:, 1, 2] = -k[:, 2], k[:, 1], -k[:, 0]
            kx[:, 1, 0], kx[:, 2, 0], kx[:, 2, 1] = k[:, 2], -k[:, 1], k[:, 0]
            r1 = np.eye(3) + np.sin(angle) * kx + (1 - np.cos(angle)) * kx @ kx
            for c2 in (.2, .5, .8, 1.1):
                for c3 in (.2, .5, .8, 1.1):
                    r2 = r1 @ axis_angle(bend2, c2)
                    r3 = r2 @ axis_angle(bend3, c3)
                    end = a + r1 @ (b - a) + r2 @ (c - b) + r3 @ (tip - c)
                    cost = np.linalg.norm(end - target, axis=1) + .003 * (angle + c2 + c3)
                    i = int(np.argmin(cost))
                    if cost[i] < best[0]:
                        best = (cost[i], r1[i], c2, c3)
        local[f"finger1-2.{side}"] = axis_angle(bend2, best[2])
        local[f"finger1-3.{side}"] = axis_angle(bend3, best[3])
        self.thumb_miss = getattr(self, "thumb_miss", {})
        self.thumb_miss[side] = best[0] * self.unit_scale
        return best[1]

    def posed_head(self, bone):
        r, t = self.world[bone]
        return r @ self.head(bone) + t

    # Pattern measures: identity on the human skeleton (see RIGS).
    cloth = tall = wide = hand = neck = collar = blade = bake = 1.0
    # The finishing steps written with the halflings (see docs/traveler.md).
    # A body made before them can switch them off to keep its first cut.
    refined = True

    def drop(self, h, d):
        """A length d measured down from the human height h, on this body."""
        return d if self.rig == "human" else self.z(h) - self.z(h - d)

    def z(self, h):
        """A height written for the human, carried to this body's skeleton."""
        if self.rig == "human":
            return h
        rig = RIGS[self.rig]
        src = [0.0] + [REF[k] for k in ORDER]
        dst = [0.0] + [rig["z"][k] for k in ORDER]
        h = np.asarray(h, float)
        out = np.where(h > src[-1], dst[-1] + (h - src[-1]) * rig["head"], np.interp(h, src, dst))
        return out if out.ndim else float(out)

    def to_game(self):
        """Metres, +Z up, +Y forward, +X to the right, soles at SOLE."""
        body = sorted({i for f in self.groups["body"] for i in self.faces[f][1]})
        lo = self.posed[body, 1].min()
        hi = self.posed[body, 1].max()
        self.scale = (HEIGHT.get(self.name, 1.76) - SOLE) / (hi - lo)
        self.lo = lo

        def convert(p):
            p = np.atleast_2d(p)
            return np.column_stack([-p[:, 0], p[:, 2], p[:, 1] - lo]) * self.scale + [0, 0, SOLE]

        self.convert = convert
        self.points = convert(self.posed)
        j = {}
        for side in "LR":
            for ours, theirs in (("Thigh", "upperleg01"), ("Shin", "lowerleg01"), ("Boot", "foot"),
                                 ("Arm", "upperarm01"), ("Elbow", "lowerarm01"), ("Hand", "wrist")):
                j[ours + side] = convert(self.posed_head(theirs + "." + side))[0]
        # Mirror so both sides share exactly one joint each.
        for n in ("Thigh", "Shin", "Boot", "Arm", "Elbow", "Hand"):
            left, right = j[n + "L"], j[n + "R"]
            avg = (right * [1, 1, 1] + left * [-1, 1, 1]) / 2
            j[n + "R"], j[n + "L"] = avg, avg * [-1, 1, 1]
        j["Hips"] = np.array([0, (j["ThighL"][1] + j["ThighR"][1]) / 2, j["ThighL"][2]])
        j["Chest"] = convert(self.posed_head("spine04"))[0] * [0, 1, 1]
        j["Head"] = convert(self.posed_head("neck02"))[0] * [0, 1, 1]
        back = self.points[body]
        near = back[np.abs(back[:, 2] - 1.37) < .03]
        j["Cape"] = np.array([0, near[:, 1].min() + .05, 1.37])
        self.joints = j

    def game_weights(self):
        """Per-vertex weights on the 17 game bones, at most four, normalised."""
        out = np.zeros((len(self.rest), len(BONES)))
        col = {n: i for i, n in enumerate(BONES)}
        for i, n in enumerate(self.names):
            for g, share in game_bone(n).items():
                out[:, col[g]] += share * self.weights[:, i]
        keep = np.argsort(-out, 1)[:, :4]
        mask = np.zeros_like(out, bool)
        np.put_along_axis(mask, keep, True, 1)
        out[~mask] = 0
        out[out < .01] = 0
        out /= np.maximum(out.sum(1, keepdims=True), 1e-9)
        return out


def build(cache, name, joints=None):
    body = Body(cache, name)
    body.pose()
    body.to_game()
    body.bone_weights = body.game_weights()
    if body.rig != "human":
        reshape(body, RIGS[body.rig])
        if joints is not None:
            fit(body, joints)
        return body
    large = SPEC[name].get("head", 1.12)
    enlarge_head(body, large)
    # The larger head should not make anyone taller: scale back to height.
    skin = sorted({i for f in body.groups["body"] for i in body.faces[f][1]})
    top = body.points[skin, 2].max()
    k = (HEIGHT[name] - SOLE) / (top - SOLE)
    body.head_scale = large * k
    body.points = (body.points - [0, 0, SOLE]) * k + [0, 0, SOLE]
    body.joints = {n: (j - [0, 0, SOLE]) * k + [0, 0, SOLE] for n, j in body.joints.items()}
    if name == "elf":
        stretch_ears(body)
    if joints is not None:
        fit(body, joints)
    return body


def reshape(body, rig):
    """Carry a human-sized body onto a differently proportioned skeleton.

    Every landmark height moves to the rig's, the trunk and legs change girth,
    each arm shortens about its shoulder and each hand about its wrist, and the
    head keeps its size. Regions follow the bone weights, so the joins are as
    smooth as the skinning. The body's own landmarks are the source, so a
    second body of the same race lands on the same skeleton.
    """
    p, w, j = body.points, body.bone_weights, body.joints
    col = {n: i for i, n in enumerate(BONES)}
    mine = {"sole": SOLE, "ankle": j["BootR"][2], "knee": j["ShinR"][2], "hip": j["Hips"][2],
            "chest": j["Chest"][2], "shoulder": j["ArmR"][2], "neck": j["Head"][2]}
    src = np.array([0.0] + [mine[k] for k in ORDER] + [mine["neck"] + .3])
    dst = [0.0] + [rig["z"][k] for k in ORDER]
    dst = np.array(dst + [dst[-1] + .3 * (dst[-1] - dst[-2]) / (src[-2] - src[-3])])
    wide = np.array([rig["girth"]["sole"]] + [rig["girth"][k] for k in ORDER] + [rig["girth"]["neck"]])

    def trunk(q):
        q = np.atleast_2d(q)
        g = np.interp(q[:, 2], src, wide)
        # Short legs under wide hips would stand astride: bring the feet in.
        inward = rig["stance"] * np.clip(1 - q[:, 2] / mine["hip"], 0, 1) * np.clip(np.abs(q[:, 0]) / .03, 0, 1)
        return np.column_stack([q[:, 0] * g - np.sign(q[:, 0]) * inward, q[:, 1] * g, np.interp(q[:, 2], src, dst)])

    def about(pivot, moved, k, axis=None, thick=1.0):
        def carry(q):
            d = np.atleast_2d(q) - pivot
            if axis is not None:
                along = (d @ axis)[:, None] * axis
                d = along + (d - along) * thick
            return moved + d * k
        return carry

    head = about(j["Head"], trunk(j["Head"])[0], rig["head"] * HUMAN_HEAD)
    out = trunk(p) * (1 - w[:, [col["Head"]]])
    out += head(p) * w[:, [col["Head"]]]
    moved = {n: trunk(j[n])[0] for n in ("Hips", "Chest", "Head", "Cape")}
    for k in "LR":
        arm = about(j["Arm" + k], trunk(j["Arm" + k])[0], rig["arm"],
                    unit(j["Hand" + k] - j["Arm" + k]), rig["arm_girth"])
        hand = about(j["Hand" + k], arm(j["Hand" + k])[0], rig["arm"] * rig["hand"])
        wa = w[:, [col["Arm" + k]]] + w[:, [col["Elbow" + k]]]
        wh = w[:, [col["Hand" + k]]]
        out += (arm(p) - trunk(p)) * wa + (hand(p) - trunk(p)) * wh
        for n in ("Thigh", "Shin", "Boot", "Arm"):
            moved[n + k] = trunk(j[n + k])[0]
        for n in ("Elbow", "Hand"):
            moved[n + k] = arm(j[n + k])[0]
    body.points, body.joints = out, moved
    body.cloth, body.tall, body.wide, body.bake = rig["cloth"], rig["tall"], rig["wide"], rig["bake"]
    body.hand = rig["arm"] * rig["hand"]
    body.neck = (rig["z"]["neck"] - rig["z"]["shoulder"]) / (REF["neck"] - REF["shoulder"])
    body.collar, body.blade = rig["girth"]["neck"], rig["blade"]


def enlarge_head(body, k=1.12):
    """A slightly large, stylised head, as in many character-led games.

    The head grows about the neck, blending down it. build() then scales the
    whole body back to its height, so he stays 1.76 m and about 6.7 heads tall.
    """
    head = body.bone_weights[:, BONES.index("Head")][:, None]
    pivot = body.joints["Head"]
    body.points = body.points + head * (body.points - pivot) * (k - 1)


def stretch_ears(body, length=.06, tilt=.7, lift=.62, sweep=.3, size=1.5):
    """Turn the pointed ear out sideways into a long, broad blade.

    The outer ear swings out about its root until its axis rises only `lift`
    radians above horizontal, angled `sweep` radians back. The upper rim
    becomes the top edge of the blade and the tip lengthens along the axis,
    so the ear reads from the overhead camera. Lengths are metres in the game.
    """
    ear = body.ear > 0
    p = body.points
    for s in (-1, 1):
        sel = ear & (np.sign(p[:, 0]) == s)
        q = p[sel]
        low, high = q[:, 2].min(), q[:, 2].max()
        root = np.array([np.abs(q[:, 0]).min() * s, q[:, 1].mean(), low + .12 * (high - low)])
        # Distance from the skull keeps the attachment still.
        skull = np.clip((np.abs(q[:, 0]) - abs(root[0])) / .01, 0, 1) ** .8
        h = np.clip((q[:, 2] - root[2]) / (high - root[2]), 0, 1.2)
        # Enlarge the outer ear so the blade has height as well as length.
        d = (q - root) * (1 + (size - 1) * skull[:, None])
        out = s * tilt * np.clip(h, 0, 1) ** .55 * skull
        x = d[:, 0] * np.cos(out) + d[:, 2] * np.sin(out)
        z = -d[:, 0] * np.sin(out) + d[:, 2] * np.cos(out)
        back = -s * sweep * np.clip(h, 0, 1) ** .7 * skull
        x, y = x * np.cos(back) - d[:, 1] * np.sin(back), x * np.sin(back) + d[:, 1] * np.cos(back)
        axis = unit(np.array([s * np.cos(lift) * np.cos(sweep), -np.cos(lift) * np.sin(sweep), np.sin(lift)]))
        grow = length * h ** 1.05 * skull
        p[sel] = root + np.column_stack([x, y, z]) + axis * grow[:, None]


def fit(body, joints):
    """Move the body’s joints onto the shared skeleton along each limb, keeping her widths."""
    delta = {}
    for n, target in joints.items():
        d = target - body.joints[n]
        if n[:-1] in ("Arm", "Elbow", "Hand", "Thigh", "Shin", "Boot"):
            d = d * [0, 1, 1]
        delta[n] = d
    shift = np.zeros_like(body.points)
    for i, n in enumerate(BONES):
        if n in delta:
            shift += body.bone_weights[:, i:i + 1] * delta[n]
    body.points = body.points + shift
    for n in body.joints:
        body.joints[n] = body.joints[n] + delta.get(n, 0)


if __name__ == "__main__":
    cache = sys.argv[1] if len(sys.argv) > 1 else "/tmp/makehuman"
    mh.verify(cache)
    human = build(cache, "human")
    elf = build(cache, "elf")
    for b in (human, elf):
        print(b.name, "scale", round(b.scale, 5))
        for n in BONES:
            print("  %-7s %s" % (n, np.round(b.joints[n], 3)))
