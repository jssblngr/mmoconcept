"""Makes the Human child's figure out of the Human man's.

    export MAKEHUMAN=<checkout>/makehuman/data FACES_CACHE=<scratch folder> FACES_OUT=<another>
    python3 tools/looks/face_build.py folk_m_1; python3 tools/looks/face_build.py folk_m_2
    python3 tools/looks/child.py $FACES_OUT        # child_m.glb, its cape's net, and the heads of both brothers
    python3 tools/looks/child.py $FACES_OUT 4 5    # only these heads, for more children: the figure and Tibb stay as they are

A child is not a small man: his head is nearly a man's, his limbs are short and slight and his shoulders narrow. So every
bone gets a length, a breadth and a depth of its own, and the clothes on it go along. No bone of these figures is turned
at rest and no clip moves any but the hips, so the walk, the run and all the others play on the shorter bones as they are.
The clothes keep their places in the man's pictures and cloth masks, so the child needs no pictures but his head's.
The heads are in people/folk_m.py, made for the man's figure. The barber doesn't have them, so only the residents' small
pictures of them are kept, and the large ones stay in the scratch folder. Needs NumPy and Pillow.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np

import face_imports
import folk_small

ART = Path(__file__).resolve().parents[2] / "game/art/painted"
MAN, CHILD = "human_m", "child_m"
# How a ten-year-old of 1.36 m differs from a man of 1.80: across, along and deep, bone by bone. What is not named goes
# as the bone it hangs from does.
SHAPE = {
    "Hips": (.755, .745, .80), "Chest": (.715, .725, .765), "Head": (.930, .930, .930), "Cape": (.715, .725, .765),
    "Arm": (.66, .715, .66), "Elbow": (.68, .715, .68), "Hand": (.725, .715, .725),
    "Thigh": (.70, .730, .71), "Shin": (.715, .730, .725), "Boot": (.745, .80, .765),
}


def read(path):
    d = Path(path).read_bytes()
    n = struct.unpack("<I", d[12:16])[0]
    return json.loads(d[20:20 + n]), bytearray(d[28 + n:])


def save(path, doc, blob):
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob = bytes(blob) + b"\0" * (-len(blob) % 4)
    Path(path).write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text
                           + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


class Numbers:
    """One accessor, to read and to write back in its place."""
    KIND = {5126: "<f4", 5121: "u1", 5123: "<u2", 5125: "<u4"}
    WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}

    def __init__(self, doc, blob, at):
        self.a = doc["accessors"][at]
        view = doc["bufferViews"][self.a["bufferView"]]
        kind, wide = np.dtype(self.KIND[self.a["componentType"]]), self.WIDE[self.a["type"]]
        self.view = np.ndarray((self.a["count"], wide), kind, blob, view.get("byteOffset", 0) + self.a.get("byteOffset", 0),
                               (view.get("byteStride") or kind.itemsize * wide, kind.itemsize))

    def get(self):
        return self.view.astype(float) if self.a["componentType"] == 5126 else self.view.copy()

    def put(self, values):
        self.view[:] = values
        if "min" in self.a:
            self.a["min"], self.a["max"] = self.view.min(0).tolist(), self.view.max(0).tolist()


def shape_of(name):
    part = name.rstrip("0123456789")
    for key in (part, part[:-1], name[:-1], name[:-1].rstrip("0123456789")):
        if key in SHAPE:
            return np.array(SHAPE[key])
    return None


class Bones:
    """Where the man's joints are, where the child's are, and what lies between."""

    def __init__(self, doc):
        nodes = doc["nodes"]
        above = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}
        self.man, self.child, self.scale = {}, {}, {}

        def visit(i):
            n = nodes[i]
            name, up = n.get("name"), above.get(i)
            move = np.array(n.get("translation", [0, 0, 0]), float)
            if up is None or nodes[up].get("name") in (None, "Traveler"):
                if name.startswith("Drape"):
                    return
                self.man[name] = move
                self.scale[name] = shape_of(name)
                self.child[name] = move * SHAPE["Hips"]
            else:
                over = nodes[up]["name"]
                own = shape_of(name)
                self.man[name] = self.man[over] + move
                self.scale[name] = own if own is not None else self.scale[over]
                self.child[name] = self.child[over] + self.scale[over] * move
            for c in n.get("children", []):
                visit(c)
        hips = next(i for i, n in enumerate(nodes) if n.get("name") == "Hips")
        visit(hips)
        # He stands on the ground: the hips are as high as his own legs and boots are long.
        lift = (self.man["Hips"][1] - self.man["ThighL"][1]) * SHAPE["Hips"][1] + (self.man["ThighL"][1] - self.man["BootL"][1]) * SHAPE["Thigh"][1] + self.man["BootL"][1] * SHAPE["Boot"][1]
        self.legs = lift / self.man["Hips"][1]
        off = np.array([0, lift - self.child["Hips"][1], 0])
        for k in self.child:
            self.child[k] = self.child[k] + off
        # The cape's own bones hang free of the rest, and go where the chest puts them.
        for n in nodes:
            if n.get("name", "").startswith("Drape"):
                self.man[n["name"]] = np.array(n["translation"], float)
                self.scale[n["name"]] = np.array(SHAPE["Chest"])
                self.child[n["name"]] = self.by("Chest", self.man[n["name"]])

    def by(self, bone, p):
        return self.child[bone] + self.scale[bone] * (np.asarray(p, float) - self.man[bone])

    def carry(self, p, joints, weights, names):
        """Every place, and how it is stretched there, from the bones that hold it."""
        out, stretch = np.zeros_like(p), np.zeros_like(p)
        for k in range(joints.shape[1]):
            c = np.array([self.child[n] for n in names])[joints[:, k]]
            s = np.array([self.scale[n] for n in names])[joints[:, k]]
            m = np.array([self.man[n] for n in names])[joints[:, k]]
            out += weights[:, k:k + 1] * (c + s * (p - m))
            stretch += weights[:, k:k + 1] * s
        return out, stretch


def reshape(doc, blob, bones):
    """Every skinned piece of a file onto the child's bones."""
    names = [doc["nodes"][j]["name"] for j in doc["skins"][0]["joints"]]
    done = set()
    for mesh in doc["meshes"]:
        for part in mesh["primitives"]:
            at = part["attributes"]
            if at["POSITION"] in done:
                continue
            done.add(at["POSITION"])
            place = Numbers(doc, blob, at["POSITION"])
            joints, weights = Numbers(doc, blob, at["JOINTS_0"]).get().astype(int), Numbers(doc, blob, at["WEIGHTS_0"])
            w = weights.get() / (1 if weights.a["componentType"] == 5126 else np.iinfo(weights.view.dtype).max)
            w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
            p, stretch = bones.carry(place.get(), joints, w, names)
            place.put(p)
            for key, how in (("NORMAL", 1 / stretch), ("TANGENT", stretch)):
                if key in at:
                    n = Numbers(doc, blob, at[key])
                    v = n.get()
                    v[:, :3] *= how
                    v[:, :3] /= np.maximum(np.linalg.norm(v[:, :3], axis=1, keepdims=True), 1e-9)
                    n.put(v)
            for target in part.get("targets", []):
                if "bufferView" in doc["accessors"][target["POSITION"]]:
                    t = Numbers(doc, blob, target["POSITION"])
                    t.put(t.get() * stretch)
    for skin in doc["skins"]:
        bind = Numbers(doc, blob, skin["inverseBindMatrices"])
        m = bind.get()
        for i, j in enumerate(skin["joints"]):
            m[i, 12:15] = -bones.child[doc["nodes"][j]["name"]]
        bind.put(m)


# Which head of the child's each of people/folk_m.py's children is.
CHILDREN = {2: 1, 4: 2, 5: 3}


def figure():
    doc, blob = read(ART / (MAN + ".glb"))
    bones = Bones(doc)
    for mesh in doc["meshes"]:          # nobody raises a hood on him
        mesh.pop("weights", None), mesh.pop("extras", None)
        for part in mesh["primitives"]:
            part.pop("targets", None)
    reshape(doc, blob, bones)
    nodes = doc["nodes"]
    above = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}
    hips = next(i for i, n in enumerate(nodes) if n.get("name") == "Hips")
    for i, n in enumerate(nodes):
        name = n.get("name")
        if name in bones.child:
            up = nodes[above[i]].get("name") if i in above else None
            n["translation"] = (bones.child[name] - bones.child.get(up, np.zeros(3))).tolist()
    done = set()
    for clip in doc["animations"]:
        for c in clip["channels"]:
            if c["target"]["path"] == "translation":
                assert c["target"]["node"] == hips
                at = clip["samplers"][c["sampler"]]["output"]
                if at not in done:
                    done.add(at)
                    t = Numbers(doc, blob, at)
                    t.put(t.get() * bones.legs)
    save(ART / (CHILD + ".glb"), doc, blob)
    net = json.loads((ART / (MAN + "_cape_net.json")).read_text())
    held = net.get("rides") or [[["Chest", 1.0]]] * len(net["rest"])
    net["rest"] = [[round(float(x), 5) for x in sum(w * bones.by(b, p) for b, w in ride)] for p, ride in zip(net["rest"], held)]
    net["radius"] = {k: round(r * SHAPE["Arm"][0], 4) for k, r in net["radius"].items()}
    # Its bones start where the net does.
    where = [n for n in nodes if n.get("name", "").startswith("Drape")]
    for n, p in zip(where, net["rest"]):
        assert n["name"] == "Drape%d_%d" % divmod(where.index(n), net["rows"])
        off = np.array(p) - bones.child[n["name"]]
        assert np.abs(off).max() < .12, (n["name"], off)
    (ART / (CHILD + "_cape_net.json")).write_text(json.dumps(net))
    return bones


def head(path, bones, number=1):
    doc, blob = read(path)
    reshape(doc, blob, bones)
    for n in doc["nodes"]:
        if n.get("name") in bones.child and "translation" in n:
            n["translation"] = bones.child[n["name"]].tolist()
    save(ART / "faces" / ("%s_%d.glb" % (CHILD, number)), doc, blob)


def hang(bones, move):
    """Hair is cut for the man's head: what moves it onto the child's, as face.gd fitted() takes it."""
    s = bones.scale["Head"][0]
    m = np.array(move, float).reshape(3, 4) if move else np.c_[np.eye(3), np.zeros(3)]
    at = bones.man["Head"]
    return np.c_[m[:, :3] * s, at + s * (m[:, 3] - at)].round(5).ravel().tolist()


def keep(new):
    """Into child_m.json, beside what it says of the others."""
    path = ART / "faces" / (CHILD + ".json")
    known = dict(json.loads(path.read_text()) if path.exists() else {}, **new)
    path.write_text("{\n" + ",\n".join("\t%s: %s" % (json.dumps(n), json.dumps(known[n])) for n in sorted(known, key=int)) + "\n}\n")


def brothers(work, bones):
    """What face_build.py left in work: Chum's head as it is, Tibb's on the child's bones, both with small pictures."""
    faces = ART / "faces"
    known = json.loads((work / "folk_m.json").read_text())
    for one in known.values():         # their hair is their own (hair_brothers.py)
        one.pop("style", None)
    (faces / "folk_m_1.glb").write_bytes((work / "folk_m_1.glb").read_bytes())
    if "3" in known:                   # the monk's, who is no brother of theirs (blankets.py makes what covers him)
        (faces / "monk_m_1.glb").write_bytes((work / "folk_m_3.glb").read_bytes())
        (faces / "monk_m.json").write_text('{\n\t"1": %s\n}\n' % json.dumps(known["3"]))
    head(work / "folk_m_2.glb", bones)
    (faces / "folk_m.json").write_text('{\n\t"1": %s\n}\n' % json.dumps(known["1"]))
    keep({"1": dict(known["2"], hang=hang(bones, known["2"].get("hang")))})
    for family in ("folk_m", CHILD):         # the same painted head comes off
        (faces / (family + "_cut.png")).write_bytes((faces / (MAN + "_cut.png")).read_bytes())
    for was, now in (("folk_m_1", "folk_m_1"), ("folk_m_2", CHILD + "_1"), ("folk_m_3", "monk_m_1")):
        for kind in ("_color.jpg", "_look.png"):
            folk_small.half(str(work / (was + kind)), 512, ART / "folk" / (now + kind), faces / (MAN + "_4" + kind))
    if not (ART / (CHILD + ".glb.import")).exists():
        (ART / (CHILD + ".glb.import")).write_text(face_imports.like(MAN + ".glb"))
    face_imports.main()


def more(work, bones, which):
    """Other children's heads beside Tibb's, each with its small pictures and a line of its own in child_m.json."""
    faces = ART / "faces"
    made = json.loads((work / "folk_m.json").read_text())
    for k in which:
        name, now = "folk_m_%d" % k, "%s_%d" % (CHILD, CHILDREN[k])
        one = made[str(k)]
        one.pop("style", None)
        keep({str(CHILDREN[k]): dict(one, hang=hang(bones, one.get("hang")))})
        head(work / (name + ".glb"), bones, CHILDREN[k])
        for kind in ("_color.jpg", "_look.png"):
            folk_small.half(str(work / (name + kind)), 512, ART / "folk" / (now + kind), faces / (MAN + "_4" + kind))
    face_imports.main()


if __name__ == "__main__":
    if len(sys.argv) > 2:
        more(Path(sys.argv[1]), Bones(read(ART / (MAN + ".glb"))[0]), [int(k) for k in sys.argv[2:]])
        sys.exit()
    b = figure()
    print("child_m", "hips %.3f, neck %.3f, legs %.3f of a man's" % (b.child["Hips"][1], b.child["Head"][1], b.legs))
    if len(sys.argv) > 1:
        brothers(Path(sys.argv[1]), b)
