"""One shared layout for every new head: which quads, where they lie in the picture, and a finely divided copy.

Because all heads share MakeHuman's vertices, sculpting and painting are written once, against the average man
("canon" places: centimetres from the point between the eyes, x to his left, y up, z forward).
"""
import os
import pickle
from pathlib import Path

import bpy
import numpy as np

import face_shape as S

CACHE = Path(os.environ.get("FACES_CACHE", "/tmp/faces"))
HERE = Path(__file__).resolve().parent
FINE = 4


def eyes(v):
    """Centre and radius of MakeHuman's two eyeballs (his left first), in the units of v."""
    out = []
    for side in "lr":
        q = v[np.unique([f for f, _ in S.base()[2]["helper-%s-eye" % side]])]
        a = np.c_[2 * q, np.ones(len(q))]
        c = np.linalg.lstsq(a, (q ** 2).sum(1), rcond=None)[0]
        out.append((c[:3], np.sqrt(c[3] + (c[:3] ** 2).sum())))
    return out


def canon(v):
    e = eyes(v)
    return (v - (e[0][0] + e[1][0]) / 2) * 10


def trimmed():
    """Quads of head, neck and the open collar, without the lining of mouth and nostrils."""
    f, uv = S.quads()
    c = canon(S.compose(S.NEUTRAL))
    m = c[f].mean(1)
    keep = m[:, 1] > np.where(m[:, 2] > -7, -24.5, -18.5)
    keep &= S.base()[1][uv].mean(1)[:, 0] > .17        # the sockets behind the eyeballs
    keep &= np.hypot(m[:, 0] / 10.5, (m[:, 2] + 7.5) / 10.5) < np.where(m[:, 1] < -12.5, 1, 9)
    return f[keep], uv[keep]


def build(force=False):
    CACHE.mkdir(parents=True, exist_ok=True)
    path = CACHE / "layout.pickle"
    if path.exists() and not force:
        return pickle.loads(path.read_bytes())
    f, muv = trimmed()
    use = np.unique(f)
    back = np.full(20000, -1)
    back[use] = range(len(use))
    q = back[f]
    c = canon(S.compose(S.NEUTRAL))[use]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    me = bpy.data.meshes.new("canon")
    me.from_pydata(c.tolist(), [], q.tolist())
    ob = bpy.data.objects.new("canon", me)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    # Seams: round the root of each ear, and down the back of the head below the crown.
    ear = np.zeros(20000)
    for side in "lr":
        i, d = S.target("ears/%s-ear-wing-incr" % side)
        ear[i] = np.linalg.norm(d, axis=1)
    ear = (ear[use] > .012)[q].all(1)
    edges = {}
    for fi, a in enumerate(q):
        for i in range(4):
            j = (i + 1) % 4
            edges.setdefault((min(a[i], a[j]), max(a[i], a[j])), []).append(fi)
    n = [0, 0]
    for e in me.edges:
        k = (min(e.vertices), max(e.vertices))
        behind = np.abs(c[list(k), 0]).max() < .02 and c[list(k), 2].max() < -6 and c[list(k), 1].mean() < 8.5
        root = len(edges[k]) == 2 and ear[edges[k][0]] != ear[edges[k][1]]
        e.use_seam = bool(behind or root)
        n[0] += bool(behind)
        n[1] += bool(root)
    print("seam edges behind, round the ears:", n)
    # The face is worth more of the picture than the back of the head.
    g = ob.vertex_groups.new(name="worth")
    d = np.sqrt((c[:, 0] / 6.5) ** 2 + ((c[:, 1] + 3.5) / 9) ** 2 + (np.minimum(c[:, 2] - 1, 0) / 6) ** 2)
    worth = np.clip(1.35 - d * .55, .15, 1)
    for i, w in enumerate(worth):
        g.add([i], float(w), "REPLACE")
    me.uv_layers.new(name="UVMap")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.unwrap(method="MINIMUM_STRETCH", margin=.004, iterations=60, use_weights=True, weight_group="worth", weight_factor=2.2, no_flip=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    uv = np.zeros(len(me.loops) * 2)
    me.uv_layers[0].data.foreach_get("uv", uv)
    uv = arrange(q, uv.reshape(-1, 4, 2), c)
    out = {"quads": q, "use": use, "canon": c, "uv": uv}
    path.write_bytes(pickle.dumps(out))
    return out


def arrange(q, uv, c):
    """Stand the face upright in the top of the picture and put the ears below. Leaves the corners for the eyes."""
    uv = uv.copy()
    isl = islands(q, uv)
    main = np.bincount(isl).argmax()
    mid = c[q].mean(1)
    for i in range(isl.max() + 1):
        m = isl == i
        u = uv[m].reshape(-1, 2)
        p = c[q[m]].reshape(-1, 3)
        # Turn each patch so that up on the head is up in the picture.
        near = np.exp(-((p[:, 0]) ** 2 + (p[:, 1] + 2) ** 2 + (np.minimum(p[:, 2], 0) * 2) ** 2) / 30) if i == main else np.ones(len(p))
        w = near / near.sum()
        cu, cp = (u * w[:, None]).sum(0), (p * w[:, None]).sum(0)
        g = ((u - cu) * (w * (p[:, 1] - cp[1]))[:, None]).sum(0)
        a = np.arctan2(g[0], g[1])
        r = np.array([[np.cos(a), -np.sin(a)], [np.sin(a), np.cos(a)]])
        u = (u - cu) @ r.T
        lo, hi = u.min(0), u.max(0)
        if i == main:
            box = (.004, .004, .996, .996)
        else:
            left = mid[m][:, 0].mean() > 0
            box = EARS[0 if left else 1]
        s = min((box[2] - box[0]) / (hi[0] - lo[0]), (box[3] - box[1]) / (hi[1] - lo[1]))
        at = np.array([(box[0] + box[2]) / 2, (box[1] + box[3]) / 2 if i != main else box[3] - s * (hi[1] - lo[1]) / 2])
        uv[m] = ((u - (lo + hi) / 2) * s + at).reshape(-1, 4, 2)
        print("patch", i, m.sum(), "scale %.4f" % s, uv[m].reshape(-1, 2).min(0).round(3), uv[m].reshape(-1, 2).max(0).round(3))
    return uv


EARS = [(.80, .01, .99, .25), (.01, .01, .20, .25)]


def islands(q, uv):
    """Which patch of the picture each quad is in."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    key = {}
    a, b = [], []
    for i, (qq, u) in enumerate(zip(q, uv)):
        for v, t in zip(qq, u):
            k = (v, round(t[0], 5), round(t[1], 5))
            a.append(i), b.append(key.setdefault(k, len(key)))
    n = len(q)
    g = coo_matrix((np.ones(len(a)), (a, np.array(b) + n)), (n + len(key),) * 2)
    return connected_components(g, False)[1][:n]


if __name__ == "__main__":
    build(True)
