"""Take the first human off the frame the elves share (0.58).

    python3 tools/retire_human.py [human.glb] game/art/character/frame.glb

The original human was both a person and the skeleton, clips, sword, circlet and
mantles that the elf and the concept previews (fern.gd) borrow. Travellers and
human residents are painted now, so the person goes and the frame stays. Reads a
human.glb made by tools/characters.py (or taken from Git before 0.58) and writes
the same file without the person's own meshes. Standard library only.
"""
import json, struct, sys

KEEP = {"Sword", "Circlet", "Ember", "Dusk", "Fern", "Tide"}


def read(path):
    data = open(path, "rb").read()
    size = struct.unpack("<I", data[12:16])[0]
    head = json.loads(data[20:20 + size])
    body = 20 + size
    count = struct.unpack("<I", data[body:body + 4])[0]
    return head, data[body + 8:body + 8 + count]


def strip(doc, blob):
    gone = {i for i, n in enumerate(doc["nodes"]) if "mesh" in n and doc["meshes"][n["mesh"]]["name"] not in KEEP}
    nodes = [i for i in range(len(doc["nodes"])) if i not in gone]
    place = {old: new for new, old in enumerate(nodes)}
    doc["nodes"] = [doc["nodes"][i] for i in nodes]
    for n in doc["nodes"]:
        if "children" in n:
            n["children"] = [place[c] for c in n["children"] if c in place]
    for scene in doc["scenes"]:
        scene["nodes"] = [place[i] for i in scene["nodes"] if i in place]
    for skin in doc.get("skins", []):
        skin["joints"] = [place[i] for i in skin["joints"]]
        if "skeleton" in skin:
            skin["skeleton"] = place[skin["skeleton"]]
    for clip in doc.get("animations", []):
        for channel in clip["channels"]:
            channel["target"]["node"] = place[channel["target"]["node"]]
    # Meshes, then accessors, then the bytes only they used.
    used = sorted({n["mesh"] for n in doc["nodes"] if "mesh" in n})
    doc["meshes"] = [doc["meshes"][i] for i in used]
    for n in doc["nodes"]:
        if "mesh" in n:
            n["mesh"] = used.index(n["mesh"])
    slots = []
    for mesh in doc["meshes"]:
        for part in mesh["primitives"]:
            slots += [(part["attributes"], k) for k in part["attributes"]] + [(part, "indices")]
    slots += [(skin, "inverseBindMatrices") for skin in doc.get("skins", [])]
    for clip in doc.get("animations", []):
        slots += [(s, k) for s in clip["samplers"] for k in ("input", "output")]
    wanted = sorted({owner[key] for owner, key in slots})
    for owner, key in slots:
        owner[key] = wanted.index(owner[key])
    doc["accessors"] = [doc["accessors"][i] for i in wanted]
    views, out = {}, bytearray()
    kept = []
    for a in doc["accessors"]:
        old = a["bufferView"]
        if old not in views:
            view = dict(doc["bufferViews"][old])
            start = view.get("byteOffset", 0)
            while len(out) % 4:
                out.append(0)
            piece = blob[start:start + view["byteLength"]]
            view["byteOffset"] = len(out)
            out += piece
            views[old] = len(kept)
            kept.append(view)
        a["bufferView"] = views[old]
    doc["bufferViews"] = kept
    while len(out) % 4:
        out.append(0)
    doc["buffers"] = [{"byteLength": len(out)}]
    return doc, bytes(out)


def write(path, doc, blob):
    head = json.dumps(doc, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    total = 12 + 8 + len(head) + 8 + len(blob)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, total))
        f.write(struct.pack("<I4s", len(head), b"JSON") + head)
        f.write(struct.pack("<I4s", len(blob), b"BIN\0") + blob)


if __name__ == "__main__":
    source, target = sys.argv[1], sys.argv[2]
    doc, blob = read(source)
    if doc.get("images") or doc.get("textures"):
        sys.exit("This file carries pictures; only human.glb from tools/characters.py is expected.")
    before = len(blob)
    doc, blob = strip(doc, blob)
    write(target, doc, blob)
    print("%s: %s, %d of %d bytes" % (target, ", ".join(m["name"] for m in doc["meshes"]), len(blob), before))
