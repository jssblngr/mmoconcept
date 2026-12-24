"""Level the Halflings' faces (24 December). The creator: "the slightly tilted
halfling faces bother me a bit."

    python3 tools/looks/straighten.py

Their eyes ran downhill to one side, 10 degrees on him and 6.5 on her, and
their mouths more, though forehead, nose and chin stood one above the other. So
the head is slid level rather than turned: each side goes up or down by how far
it is from the middle of the face. The mouth is then brought most of the way,
which keeps some of the smile the paintings gave them. Only the resting shape
in the .glb changes: skeleton, clips and pictures are as they were. A figure
that has been done says so in its file and is left alone.
"""
import json, struct, sys
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parent))
from lib import A, pm, doc, outfit

# How far the eyes slope, where the face's middle is, how far out the slide
# goes on growing; then the mouth's middle and how much more it is brought up.
FACES = {"halfling_m": (.176, .008, .075, (-.002, .983), .150), "halfling_f": (.112, .008, .075, (.002, .934), .105)}
DONE = "level"


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def put(data, j, base, index, rows):
    a = j["accessors"][index]
    v = j["bufferViews"][a["bufferView"]]
    start, step = base + v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride", 0) or 12
    for i, row in enumerate(rows.astype("<f4")):
        data[start + i * step:start + i * step + 12] = row.tobytes()


def level(name):
    path = A / (name + ".glb")
    j, data, base = doc(path)
    if j["asset"].get("extras", {}).get(DONE):
        return print(name, "is level already")
    slope, middle, out, mouth, more = FACES[name]
    _, joints, weights, _, bones, p = pm.load(path)
    w = (weights * (joints == bones.index("Head"))).sum(1)
    at = outfit(j)["attributes"]
    acc = j["accessors"][at["NORMAL"]]
    view = j["bufferViews"][acc["bufferView"]]
    start, step = base + view.get("byteOffset", 0) + acc.get("byteOffset", 0), view.get("byteStride", 0) or 12
    n = np.array([struct.unpack_from("<3f", data, start + i * step) for i in range(acc["count"])])
    reach = (p[:, 0] - middle) / out
    lift = slope * out * np.tanh(reach)
    tilt = slope / np.cosh(reach) ** 2
    # The lips and the folds beside them, on the front of the face only.
    near = np.exp(-((p[:, 0] - mouth[0]) / .042) ** 2 - ((p[:, 1] - mouth[1] - slope * (p[:, 0] - mouth[0]) * -1) / .019) ** 2)
    near *= smooth(.0, -.035, p[:, 2])
    lift += more * (p[:, 0] - mouth[0]) * near
    tilt += more * near
    q, m = p.copy(), n.copy()
    q[:, 1] += w * lift
    m[:, 0] -= w * tilt * n[:, 1]
    m /= np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9)
    put(data, j, base, at["POSITION"], q)
    put(data, j, base, at["NORMAL"], m)
    box = j["accessors"][at["POSITION"]]
    box["min"], box["max"] = q.astype("<f4").min(0).tolist(), q.astype("<f4").max(0).tolist()
    j["asset"].setdefault("extras", {})[DONE] = True
    head = json.dumps(j, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    body = bytes(data[base:])
    chunk = struct.pack("<I", len(body)) + b"BIN\0" + body
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(head) + len(chunk)) + struct.pack("<I", len(head)) + b"JSON" + head + chunk)
    print(name, "moved by up to %.1f mm" % (1000 * np.abs(q - p).max()))


for each in FACES:
    level(each)
