"""Closes the rip in the Zo woman's cloak where a painted front plait was one piece with it (after face_cut.py zo_f).

    python3 tools/looks/face_mend.py

Writes game/art/painted/faces/zo_f_mend.glb: a small sheet a little under the torn edges, on the two bones that carry the
cloth there. It has no picture of its own. Its picture places are in the figure's own, on a panel of the kilt, whose hem has
the zigzag that runs along the cloak: laid so that the peaks fall in step, the border carries on across the tear.
Everything is worked out flat: degrees round the neck by height, in cells of a quarter degree by a millimetre.
"""
import json
import struct
import sys
from pathlib import Path

import cv2
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import binary_closing, binary_dilation, distance_transform_edt, label
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import face_join as J
from face_bodies import BODIES
from lib import A, doc, pm

BODY, BONES = "zo_f", ("Chest", "ArmL")
LEFT, RIGHT, LOW, HIGH, TURN, STEP = -110, 20, 1.60, 1.80, .25, .001
# The cloak's upper and lower edge, read off by eye: (degrees round, height).
OVER = [(-80, 1.792), (-68, 1.777), (-57, 1.758), (-50, 1.746), (-44, 1.735), (-38, 1.726), (-30, 1.722), (-20, 1.7195), (-10, 1.722), (0, 1.727), (10, 1.738), (20, 1.748)]
HEM = [(-80, 1.752), (-72, 1.735), (-65, 1.712), (-58, 1.688), (-52, 1.666), (-45, 1.651), (-38, 1.643), (-30, 1.632), (-20, 1.625), (-10, 1.625), (0, 1.632), (10, 1.642), (20, 1.652)]
# The kilt's panel, in dots of a picture 1024 wide: a small peak of the zigzag, the hem, and how much plaid is above it.
PEAK_X, PEAK_AT, HEM_Y, TALL = 548, -41.7, 677, 66
PER_DEGREE, PER_METRE = 1.75, 560
UNDER = .0022                   # how far under the cloth the sheet lies, away from the rip
ONES = np.ones((3, 3))


def grown(m, n):
    return binary_dilation(m, ONES, iterations=n)


def main():
    uv, joints, weights, tris, bones, p = pm.load(A / (BODY + ".glb"))
    dots = cv2.imread(str(A / "faces" / (BODY + "_cut.png")), 0)
    at = (uv[tris].mean(1) * len(dots)).astype(int).clip(0, len(dots) - 1)
    tris = tris[dots[at[:, 1], at[:, 0]] < 128]
    c = p[tris].mean(1)
    az, r, _ = J.around(BODY, c)
    tris = tris[(c[:, 1] > LOW - .04) & (c[:, 1] < HIGH + .04) & (az > LEFT - 8) & (az < RIGHT + 8) & (r < .32)]
    # What is left of the figure, flat: how far out its outermost surface lies.
    H, W = int(round((HIGH - LOW) / STEP)), int((RIGHT - LEFT) / TURN)
    s = np.einsum("kc,tcu->tku", np.random.default_rng(0).dirichlet((1, 1, 1), 2500), p[tris]).reshape(-1, 3)
    az, r, _ = J.around(BODY, s)
    i, j = ((s[:, 1] - LOW) / STEP).astype(int), ((az - LEFT) / TURN).astype(int)
    ok = (i >= 0) & (i < H) & (j >= 0) & (j < W)
    out = np.zeros((H, W))
    np.maximum.at(out, (i[ok], j[ok]), r[ok])
    there = out > 0
    a, y = np.meshgrid(LEFT + (np.arange(W) + .5) * TURN, LOW + (np.arange(H) + .5) * STEP)
    over, hem = (PchipInterpolator(*np.array(k).T) for k in (OVER, HEM))
    top, low = over(a.clip(-80, 20)), hem(a.clip(-80, 20))
    cloak = there & (y < top) & (y > low) & (a > -80)
    hole = binary_closing(~there, ONES) & ~there & (a > -74) & (a < -36) & (y > 1.640) & (y < np.minimum(1.785, top + .004)) & (y > low - .003)
    # The smoothest cloth from edge to edge, and near the edges under everything that is there.
    whole = out[tuple(distance_transform_edt(~cloak, return_distances=False, return_indices=True))].astype(np.float32)
    for wide in (15, 9, 5, 3):
        for _ in range(250):
            whole = np.where(cloak, out, cv2.blur(whole, (wide, wide))).astype(np.float32)
    whole = cv2.GaussianBlur(whole, (0, 0), 4)
    least = cv2.erode(np.where(out > .05, out, 9).astype(np.float32), np.ones((9, 9)))
    least = cv2.GaussianBlur(np.where(least > 8, whole, np.minimum(least, whole)).astype(np.float32), (0, 0), 2.5)
    away = distance_transform_edt(~hole)
    lie = cv2.GaussianBlur(np.where(away > 3, least, whole).astype(np.float32), (0, 0), 2)
    parts = label(grown(hole, 3))[0]
    size = np.bincount(parts.ravel())
    size[0] = 0
    rip = parts == size.argmax()
    # The sheet: along the fold and across the band. It goes past the top only where the cloth turns back over the shoulder.
    na, nv = 25, 18
    qa, qv = np.meshgrid(np.linspace(-72, -37.5, na), np.linspace(-.02, 1.16, nv), indexing="ij")
    qv = np.minimum(qv, .88 + .26 * np.clip((-qa - 47) / 7, 0, 1))
    qy = hem(qa) + qv * (over(qa) - hem(qa))
    read = lambda k: cv2.remap(k.astype(np.float32), ((qa - LEFT) / TURN - .5).astype(np.float32), ((qy - LOW) / STEP - .5).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    far = read(lie) - UNDER * read(np.clip(away / 12, 0, 1)) - .0004
    x0, z0 = BODIES[BODY]["neck"][:2]
    v = np.stack([x0 + far * np.sin(np.radians(qa)), qy, z0 - far * np.cos(np.radians(qa))], -1)
    # The pattern goes by the length of the cloth itself, up from the hem, and folds back where the panel ends.
    up = np.concatenate([np.zeros((na, 1)), np.cumsum(np.linalg.norm(np.diff(v, axis=1), axis=2), 1)], 1)
    up = cv2.GaussianBlur(up.astype(np.float32), (1, 5), 1.2) * PER_METRE
    t = np.stack([np.clip(PEAK_X + PER_DEGREE * (qa - PEAK_AT), 527, 554.5), HEM_Y - np.abs((up + TALL) % (2 * TALL) - TALL)], -1).reshape(-1, 2) / 1024
    v = v.reshape(-1, 3)
    near = (read(grown(rip, 12)) > .02) & ((qv < .86) | (read(grown(rip, 2)) > .02))
    f = []
    for i in range(na - 1):
        for j in range(nv - 1):
            if near[i:i + 2, j:j + 2].any():
                k = i * nv + j
                f += [(k, k + nv, k + nv + 1), (k, k + nv + 1, k + 1)]
    f = np.array(f)
    n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    f, n = f[np.linalg.norm(n, axis=1) > 1e-9], n[np.linalg.norm(n, axis=1) > 1e-9]
    if (n @ [np.sin(np.radians(-55)), 0, -np.cos(np.radians(-55))]).mean() < 0:
        f, n = f[:, ::-1], -n
    normal = np.zeros_like(v)
    for k in range(3):
        np.add.at(normal, f[:, k], n)
    use, f = np.unique(f, return_inverse=True)
    v, t, f, normal = v[use], t[use], f.reshape(-1, 3), normal[use]
    normal /= np.maximum(np.linalg.norm(normal, axis=1), 1e-9)[:, None]
    # It moves as the cloth beside it does.
    beside = np.unique(tris)
    d, i = cKDTree(p[beside]).query(v, k=6)
    share = 1 / (d + .004)
    w = np.stack([((weights[beside] * (joints[beside] == bones.index(b))).sum(1)[i] * share).sum(1) for b in BONES], 1)
    write(A / "faces" / (BODY + "_mend.glb"), v, f, t, normal, w / w.sum(1)[:, None])


def write(path, v, f, uv, normal, w):
    blob, views, acc = bytearray(), [], []

    def put(a, kind, comp, target=None, ends=False):
        blob.extend(b"\0" * (-len(blob) % 4))
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, **({"target": target} if target else {})})
        blob.extend(a.tobytes())
        acc.append({"bufferView": len(views) - 1, "componentType": comp, "count": a.size if kind == "SCALAR" else len(a), "type": kind,
                    **({"min": a.min(0).tolist(), "max": a.max(0).tolist()} if ends else {})})
        return len(acc) - 1
    joint, weight = np.zeros((len(v), 4), "<u2"), np.zeros((len(v), 4), "<f4")
    joint[:, 1], weight[:, :2] = 1, w
    at = {"POSITION": put(v.astype("<f4"), "VEC3", 5126, 34962, True), "NORMAL": put(normal.astype("<f4"), "VEC3", 5126, 34962), "TEXCOORD_0": put(uv.astype("<f4"), "VEC2", 5126, 34962),
          "JOINTS_0": put(joint, "VEC4", 5123, 34962), "WEIGHTS_0": put(weight, "VEC4", 5126, 34962)}
    faces = put(f.astype("<u2").reshape(-1), "SCALAR", 5123, 34963)
    # Its bones rest where the figure's own do.
    j, data, base = doc(A / (BODY + ".glb"))
    skin = j["skins"][0]
    a = j["accessors"][skin["inverseBindMatrices"]]
    start = base + j["bufferViews"][a["bufferView"]].get("byteOffset", 0) + a.get("byteOffset", 0)
    mats = np.frombuffer(bytes(data[start:start + a["count"] * 64]), "<f4").reshape(-1, 16)
    names = [j["nodes"][k]["name"] for k in skin["joints"]]
    mats = np.stack([mats[names.index(b)] for b in BONES])
    inverse = put(mats, "MAT4", 5126)
    nodes = [{"name": b, "matrix": np.linalg.inv(m.reshape(4, 4).T).T.ravel().tolist()} for b, m in zip(BONES, mats)]
    d = {"asset": {"version": "2.0", "generator": "tools/looks/face_mend.py"}, "scene": 0, "scenes": [{"nodes": [3]}],
         "nodes": nodes + [{"name": "Mend", "mesh": 0, "skin": 0}, {"name": "MendRig", "children": [0, 1, 2]}],
         "meshes": [{"name": "Mend", "primitives": [{"attributes": at, "indices": faces, "material": 0}]}],
         "materials": [{"name": "Cloth", "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": .85}}],
         "skins": [{"joints": [0, 1], "inverseBindMatrices": inverse}], "bufferViews": views, "accessors": acc, "buffers": [{"byteLength": 0}]}
    blob.extend(b"\0" * (-len(blob) % 4))
    d["buffers"][0]["byteLength"] = len(blob)
    text = json.dumps(d, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
    print("%s: %d triangles, %d KB" % (path.name, len(f), path.stat().st_size // 1024))


if __name__ == "__main__":
    main()
