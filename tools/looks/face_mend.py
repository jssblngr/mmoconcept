"""Closes the rip in the Zo woman's cloak where a painted front plait was one piece with it (after face_cut.py zo_f).

    python3 tools/looks/face_mend.py

Writes game/art/painted/faces/zo_f_mend.glb: new cloth sewn to the torn edge itself, corner to corner, with the weights the
edge has, so nothing opens however she moves. The same for the small holes by her brooch, and a clean scrap over a black
corner of her tunic: the painting never saw it, behind the plait. It has no picture of its own.
Its picture places are in the figure's own, on a panel of the kilt, whose hem has the zigzag that runs along the cloak:
laid so that the peaks fall in step, the border carries on across the tear.
How far up the cloth a place is, is worked out flat: degrees round the neck by height, a quarter degree by a millimetre.
"""
import json
import struct
import sys
from pathlib import Path

import cv2
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import distance_transform_edt
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import face_join as J
from face_bodies import BODIES
from lib import A, doc, pic, pm

BODY = "zo_f"
FINE = .007                     # how far apart the corners of the new cloth are, in metres
BROOCH = (36, 90, 1.655, 1.83)  # where the two small holes are: from, to (degrees round), from, to (height)
LEFT, RIGHT, LOW, HIGH, TURN, STEP = -110, 20, 1.60, 1.80, .25, .001
# The cloak's upper and lower edge, read off by eye: (degrees round, height).
OVER = [(-80, 1.792), (-68, 1.777), (-57, 1.758), (-50, 1.746), (-44, 1.735), (-38, 1.726), (-30, 1.722), (-20, 1.7195), (-10, 1.722), (0, 1.727), (10, 1.738), (20, 1.748)]
HEM = [(-80, 1.752), (-72, 1.735), (-65, 1.712), (-58, 1.688), (-52, 1.666), (-45, 1.651), (-38, 1.643), (-30, 1.632), (-20, 1.625), (-10, 1.625), (0, 1.632), (10, 1.642), (20, 1.652)]
# The kilt's panel, in dots of a picture 1024 wide: a small peak of the zigzag, the hem, and how much plaid is above it.
PEAK_X, PEAK_AT, HEM_Y, TALL = 548, -41.7, 677, 66
PER_DEGREE, PER_METRE, PANEL = 1.75, 560, (527, 554.5)
BEND = .7                       # 0: stretched flat from edge to edge. 1: it carries on the bend of the cloth around it


def rings(key, keep):
    """The edges the cut opened, as closed rings of corners. Where two rings touch in a corner they come apart there."""
    def edges(t):
        return np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]])

    def loose(t):
        e = edges(t)
        _, i, n = np.unique(np.sort(e, 1), axis=0, return_inverse=True, return_counts=True)
        return e[n[i.ravel()] == 1]
    old = {tuple(sorted(e)) for e in loose(key).tolist()}
    follow = {}
    for a, b in loose(key[keep]).tolist():
        if tuple(sorted((a, b))) not in old:
            follow.setdefault(b, []).append(a)          # the other way round: as the new cloth goes
    out = []
    while follow:
        walk = [next(iter(follow))]
        while walk:
            ways = follow.get(walk[-1])
            if not ways:
                follow.pop(walk.pop(), None)            # a loose end
                continue
            to = ways.pop()
            if not ways:
                del follow[walk[-1]]
            if to in walk:
                out.append(walk[walk.index(to):])
                walk = walk[:walk.index(to) + 1]
                if len(walk) == 1 and walk[0] not in follow:
                    break
            else:
                walk.append(to)
    return out


def unfolded(edge):
    """The ring laid flat, seen from the side where it is widest and does not cross itself."""
    x = edge - edge.mean(0)
    n = len(x)
    i, j = np.array([(i, j) for i in range(n) for j in range(i + 2, n) if (j + 1) % n != i], int).reshape(-1, 2).T
    way = np.random.default_rng(0).normal(size=(4000, 3))
    way = np.concatenate([np.linalg.svd(x)[2][2:], way / np.linalg.norm(way, axis=1)[:, None]])
    best = (0, None)
    turn = lambda a, b, c: (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0])
    for w in way:
        s = np.cross(w, [0, 1, 0] if abs(w[1]) < .9 else [1, 0, 0])
        s /= np.linalg.norm(s)
        e = x @ np.stack([s, np.cross(w, s)]).T
        o = np.roll(e, -1, 0)
        wide = abs((e[:, 0] * o[:, 1] - e[:, 1] * o[:, 0]).sum()) / 2
        if wide > best[0] and not ((turn(e[i], o[i], e[j]) * turn(e[i], o[i], o[j]) < 0) & (turn(e[j], o[j], e[i]) * turn(e[j], o[j], o[i]) < 0)).any():
            best = (wide, e)
    return best[1]


def sewn(ring, q, load, near):
    """New cloth across one ring: its triangles, corners, and what each corner carries (load: that of the ring). It carries on the bend of the cloth around it (near:
    the triangles that stay beside it), and is sewn to every edge."""
    from scipy.sparse import coo_matrix, diags
    from scipy.sparse.linalg import spsolve
    from scipy.spatial import Delaunay
    edge, name = q[ring], list(ring)
    e = unfolded(edge)
    lo, hi = e.min(0), e.max(0)
    line = (e * 1e5).astype(np.float32)
    inside = lambda z: np.array([cv2.pointPolygonTest(line, (float(a), float(b)), True) for a, b in z * 1e5]) / 1e5
    gx, gy = np.meshgrid(np.arange(lo[0], hi[0], FINE), np.arange(lo[1], hi[1], FINE * .866))
    gx[1::2] += FINE / 2
    g = np.stack([gx, gy], -1).reshape(-1, 2)
    g = g[inside(g) > FINE * .45]
    for go in range(7):
        n, at = len(e), np.concatenate([e, g])
        f = Delaunay(at).simplices
        f = f[inside(at[f].mean(1)) > 0]
        a, b = at[f[:, 1]] - at[f[:, 0]], at[f[:, 2]] - at[f[:, 0]]
        d = a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]
        f = np.where(d[:, None] < 0, f[:, ::-1], f)[np.abs(d) > 1e-10]
        has = {tuple(sorted(x)) for t in f.tolist() for x in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0]))}
        miss = [i for i in range(n) if tuple(sorted((i, (i + 1) % n))) not in has]
        if not miss or go == 6:
            break
        # An edge the triangles pass by is halved, and each half tried again.
        for i in miss[::-1]:
            half = lambda k: np.insert(k, i + 1, (k[i] + k[(i + 1) % n]) / 2, 0)
            e, edge, load = half(e), half(edge), half(load)
            name.insert(i + 1, None)
    # Beside it: the corners that stay, two rows deep.
    place, extra = {k: i for i, k in enumerate(name) if k is not None}, {}
    beside = [[place[k] if k in place else extra.setdefault(k, len(at) + len(extra)) for k in t] for t in near.tolist()]
    total = len(at) + len(extra)
    every = np.concatenate([f, np.array(beside, int).reshape(-1, 3)])
    i, j = np.concatenate([every[:, [0, 1]], every[:, [1, 2]], every[:, [2, 0]]]).T
    m = coo_matrix((np.ones(2 * len(i)), (np.r_[i, j], np.r_[j, i])), (total, total)).tocsr()
    m.data[:] = 1
    lap = diags(1 / np.maximum(np.asarray(m.sum(1)).ravel(), 1)) @ m - diags(np.ones(total))
    known = np.zeros((total, 3))
    known[:n] = edge
    for k, i in extra.items():
        known[i] = q[k]
    w = np.zeros((len(at), load.shape[1]))
    w[:n] = load
    free, fixed = np.arange(n, len(at)), np.r_[np.arange(n), np.arange(len(at), total)]
    if len(free):
        inner = lap[free][:, free].tocsc()
        level = spsolve(inner, -lap[free][:, fixed] @ known[fixed]).reshape(-1, 3)
        k = lap[:len(at)][:, free]
        bent = spsolve((k.T @ k).tocsc(), -k.T @ (lap[:len(at)][:, fixed] @ known[fixed])).reshape(-1, 3)
        known[free] = level + BEND * (bent - level)
        w[free] = spsolve(inner, -lap[free][:, :n] @ load).reshape(len(free), -1)
    print("   a ring of %d corners: %d triangles%s" % (len(ring), len(f), ", %d edges NOT sewn" % len(miss) if miss else ""))
    return f, known[:len(at)], w


def height(p, tris):
    """How far up the cloak each place on it is, along the cloth from its hem: a table to look it up in."""
    c = p[tris].mean(1)
    az, r, _ = J.around(BODY, c)
    tris = tris[(c[:, 1] > LOW - .04) & (c[:, 1] < HIGH + .04) & (az > LEFT - 8) & (az < RIGHT + 8) & (r < .32)]
    H, W = int(round((HIGH - LOW) / STEP)), int((RIGHT - LEFT) / TURN)
    s = np.einsum("kc,tcu->tku", np.random.default_rng(0).dirichlet((1, 1, 1), 2500), p[tris]).reshape(-1, 3)
    az, r, _ = J.around(BODY, s)
    i, j = ((s[:, 1] - LOW) / STEP).astype(int), ((az - LEFT) / TURN).astype(int)
    ok = (i >= 0) & (i < H) & (j >= 0) & (j < W)
    out = np.zeros((H, W))
    np.maximum.at(out, (i[ok], j[ok]), r[ok])
    a, y = np.meshgrid(LEFT + (np.arange(W) + .5) * TURN, LOW + (np.arange(H) + .5) * STEP)
    over, hem = (PchipInterpolator(*np.array(k).T) for k in (OVER, HEM))
    cloak = (out > 0) & (y < over(a.clip(-80, 20))) & (y > hem(a.clip(-80, 20))) & (a > -80)
    whole = out[tuple(distance_transform_edt(~cloak, return_distances=False, return_indices=True))].astype(np.float32)
    for wide in (15, 9, 5, 3):
        for _ in range(250):
            whole = np.where(cloak, out, cv2.blur(whole, (wide, wide))).astype(np.float32)
    qa, qv = np.meshgrid(np.linspace(-78, -30, 49), np.linspace(-.05, 1.05, 40), indexing="ij")
    qy = hem(qa) + qv * (over(qa) - hem(qa))
    far = cv2.remap(whole, ((qa - LEFT) / TURN - .5).astype(np.float32), ((qy - LOW) / STEP - .5).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    x0, z0 = BODIES[BODY]["neck"][:2]
    v = np.stack([x0 + far * np.sin(np.radians(qa)), qy, z0 - far * np.cos(np.radians(qa))], -1)
    up = np.concatenate([np.zeros((len(v), 1)), np.cumsum(np.linalg.norm(np.diff(v, axis=1), axis=2), 1)], 1)
    up -= np.array([np.interp(0, qv[0], u) for u in up])[:, None]
    return v.reshape(-1, 3), up.ravel(), (qv > .99).ravel()


def panel(x, y):
    """A place on the kilt's panel, in dots across and dots above the hem. Past its edges the pattern runs back again."""
    a, b = PANEL
    x = a + (b - a) - np.abs((x - a) % (2 * (b - a)) - (b - a))
    return np.stack([x, HEM_Y - np.abs((y + TALL) % (2 * TALL) - TALL)], -1) / 1024


def main():
    uv, joints, weights, tris, bones, p = pm.load(A / (BODY + ".glb"))
    dots = cv2.imread(str(A / "faces" / (BODY + "_cut.png")), 0)
    at = (uv[tris].mean(1) * len(dots)).astype(int).clip(0, len(dots) - 1)
    keep = dots[at[:, 1], at[:, 0]] < 128
    _, first, key = np.unique(p.round(5), axis=0, return_index=True, return_inverse=True)
    q, key = p[first], key.ravel()[tris]
    held = np.stack([(weights[first] * (joints[first] == b)).sum(1) for b in range(len(bones))], 1)
    table, up, top = height(p, tris[keep])
    tree = cKDTree(table)
    V, F, T, N, W = [], [], [], [], []
    for ring in rings(key, keep):
        az, r, _ = J.around(BODY, q[ring])
        y = q[ring][:, 1]
        rip = az.min() > -80 and az.max() < -30 and y.max() < 1.80
        a, b, low, high = BROOCH
        if not rip and not (az.min() > a and az.max() < b and y.min() > low and y.max() < high):
            continue
        near = keep & np.isin(key, ring).any(1)
        near = keep & np.isin(key, np.unique(key[near])).any(1)
        # Its place in the pattern is set along the edge and runs smoothly across, as the weights do.
        d, i = tree.query(q[ring], k=6)
        near_by = 1 / (d + .002)
        high_up = ((up[i] + np.where(top[i], d, 0)) * near_by).sum(1) / near_by.sum(1) if rip else y - y.min() + .055
        load = np.concatenate([held[ring], az[:, None], high_up[:, None]], 1)
        f, v, load = sewn(ring, q, load, key[near])
        w = load[:, :-2]
        t = panel(PEAK_X + PER_DEGREE * (load[:, -2] - (PEAK_AT if rip else 0)), load[:, -1] * PER_METRE)
        n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        # The same side out as the cloth beside it.
        side = np.cross(q[key[near][:, 1]] - q[key[near][:, 0]], q[key[near][:, 2]] - q[key[near][:, 0]]).sum(0)
        if n.sum(0) @ side < 0:
            f, n = f[:, ::-1], -n
        normal = np.zeros_like(v)
        for k in range(3):
            np.add.at(normal, f[:, k], n)
        F.append(f + sum(map(len, V)))
        V.append(v), T.append(t), W.append(w), N.append(normal / np.maximum(np.linalg.norm(normal, axis=1), 1e-12)[:, None])
    # Black in the picture itself, just under the new hem: the same triangles again, a hair further out, with a place in
    # the picture close by where the tunic is clean.
    picture = pic(BODY)
    size = len(picture) - 1
    drops = np.random.default_rng(0).dirichlet((1, 1, 1), 200)
    seen = lambda t, move=0, picture=picture: picture[tuple((np.einsum("kc,tcu->tku", drops, t + move).reshape(-1, 2) * size).astype(int).clip(0, size).T[::-1])].reshape(len(t), len(drops), 3)
    c = p[tris].mean(1)
    az = J.around(BODY, c)[0]
    black = np.nonzero(keep & (az > -60) & (az < -44) & (c[:, 1] > 1.63) & (c[:, 1] < 1.70))[0]
    black = black[(seen(uv[tris[black]]).max(2) < .13).mean(1) > .01]
    moves = [np.array([x, y]) / size for x in range(-60, 61, 4) for y in range(-60, 61, 4)]
    skin = cv2.imread(str(A / (BODY + "_look.png")))[..., 1] / 255
    skin = np.repeat(cv2.resize(skin, (size + 1, size + 1))[..., None], 3, 2)
    fair = np.median(seen(uv[tris[black]])[seen(uv[tris[black]]).max(2) > .4], 0)
    best = min(moves, key=lambda k: np.abs(seen(uv[tris[black]], k) - fair).mean() + 4 * (seen(uv[tris[black]], k).max(2) < .3).mean() + 4 * seen(uv[tris[black]], k, skin).mean())
    print("   %d black triangles of her tunic covered, %s dots away" % (len(black), (best * size).round().astype(int)))
    f, i = np.unique(tris[black], return_inverse=True)
    n = np.zeros((len(f), 3))
    i = i.reshape(-1, 3)
    for k in range(3):
        np.add.at(n, i[:, k], np.cross(p[tris[black]][:, 1] - p[tris[black]][:, 0], p[tris[black]][:, 2] - p[tris[black]][:, 0]))
    n /= np.linalg.norm(n, axis=1)[:, None]
    F.append(i + sum(map(len, V)))
    V.append(p[f] + n * .0008), T.append(uv[f] + best), N.append(n), W.append(np.stack([(weights[f] * (joints[f] == b)).sum(1) for b in range(len(bones))], 1))
    W = np.concatenate(W)
    use = np.nonzero(W.max(0) > .004)[0]
    W = W[:, use]
    write(A / "faces" / (BODY + "_mend.glb"), np.concatenate(V), np.concatenate(F), np.concatenate(T), np.concatenate(N), W / W.sum(1)[:, None], [bones[b] for b in use])


def write(path, v, f, uv, normal, w, names):
    blob, views, acc = bytearray(), [], []

    def put(a, kind, comp, target=None, ends=False):
        blob.extend(b"\0" * (-len(blob) % 4))
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, **({"target": target} if target else {})})
        blob.extend(a.tobytes())
        acc.append({"bufferView": len(views) - 1, "componentType": comp, "count": a.size if kind == "SCALAR" else len(a), "type": kind,
                    **({"min": a.min(0).tolist(), "max": a.max(0).tolist()} if ends else {})})
        return len(acc) - 1
    joint, weight = np.zeros((len(v), 4), "<u2"), np.zeros((len(v), 4), "<f4")
    most = np.argsort(-w, 1)[:, :4]
    joint[:, :most.shape[1]], weight[:, :most.shape[1]] = most, np.take_along_axis(w, most, 1)
    weight /= weight.sum(1)[:, None]
    at = {"POSITION": put(v.astype("<f4"), "VEC3", 5126, 34962, True), "NORMAL": put(normal.astype("<f4"), "VEC3", 5126, 34962), "TEXCOORD_0": put(uv.astype("<f4"), "VEC2", 5126, 34962),
          "JOINTS_0": put(joint, "VEC4", 5123, 34962), "WEIGHTS_0": put(weight, "VEC4", 5126, 34962)}
    faces = put(f.astype("<u2").reshape(-1), "SCALAR", 5123, 34963)
    # Its bones rest where the figure's own do.
    j, data, base = doc(A / (BODY + ".glb"))
    skin = j["skins"][0]
    a = j["accessors"][skin["inverseBindMatrices"]]
    start = base + j["bufferViews"][a["bufferView"]].get("byteOffset", 0) + a.get("byteOffset", 0)
    mats = np.frombuffer(bytes(data[start:start + a["count"] * 64]), "<f4").reshape(-1, 16)
    all_names = [j["nodes"][k]["name"] for k in skin["joints"]]
    mats = np.stack([mats[all_names.index(b)] for b in names])
    inverse = put(mats, "MAT4", 5126)
    nodes = [{"name": b, "matrix": np.linalg.inv(m.reshape(4, 4).T).T.ravel().tolist()} for b, m in zip(names, mats)]
    n = len(nodes)
    d = {"asset": {"version": "2.0", "generator": "tools/looks/face_mend.py"}, "scene": 0, "scenes": [{"nodes": [n + 1]}],
         "nodes": nodes + [{"name": "Mend", "mesh": 0, "skin": 0}, {"name": "MendRig", "children": list(range(n + 1))}],
         "meshes": [{"name": "Mend", "primitives": [{"attributes": at, "indices": faces, "material": 0}]}],
         "materials": [{"name": "Cloth", "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": .85}}],
         "skins": [{"joints": list(range(n)), "inverseBindMatrices": inverse}], "bufferViews": views, "accessors": acc, "buffers": [{"byteLength": 0}]}
    blob.extend(b"\0" * (-len(blob) % 4))
    d["buffers"][0]["byteLength"] = len(blob)
    text = json.dumps(d, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
    print("%s: %d triangles, %d KB" % (path.name, len(f), path.stat().st_size // 1024))


if __name__ == "__main__":
    main()
