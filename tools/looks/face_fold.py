"""The inner fold of a cloak, where it lies against the nape. A painted tail covered it, so the figure has none and the
collar gapes there. It is hung with the face, takes its cloth from the painting, and never changes with the skin."""
import cv2
import numpy as np

AT = (.342, .006, .482, .066)       # its place in a face's picture, below the throat: left, low, right, high


def around(body, spec):
    """Places (figure metres), triangles, picture corners and normals of the fold. spec: BODY "fold": turns (from, to, in
    degrees round the neck, 180 behind), top (how high it stands), low (where it starts), out (how far out it starts)."""
    from face_bodies import BODIES, measured
    x, z, thick = BODIES[body]["neck"]
    kept = measured(body)
    room, low = kept["collar"], float(kept["collar_low"])
    a, b = spec["turns"]
    n = int((b - a) / 15) + 1
    turn = np.linspace(a, b, n)
    ends = np.clip(np.minimum(turn - a, b - turn) / 28, 0, 1)
    ends = ends * ends * (3 - 2 * ends)
    j = ((turn + 180) / 5 - .5).round().astype(int) % 72
    out = np.minimum(np.convolve(np.pad(room[int((spec["low"] - low) / .003), j], 2, mode="edge"), np.ones(5) / 5, "valid"), thick + spec["out"])
    out = np.maximum(out, thick + .009)
    r = np.random.default_rng(4)
    wave = np.convolve(np.pad(r.normal(0, 1, n), 2, mode="edge"), np.ones(5) / 5, "valid") * .0032
    top = spec["low"] + (spec["top"] + wave - spec["low"]) * (.15 + .85 * ends)
    # From inside the cloak up over a soft edge and down against the neck.
    rows = [(out, np.full(n, spec["low"]) - .006), (out * .72 + (thick + .004) * .28, spec["low"] * .45 + top * .55),
            (thick + .0085 + wave * .6, top), (np.full(n, thick + .0035), top - .0005), (np.full(n, thick - .003), top - .014)]
    p, t = [], np.radians(turn)
    for q, y in rows:
        p.append(np.stack([x + q * np.sin(t), y, z - q * np.cos(t)], 1))
    p = np.concatenate(p)
    i, k = np.meshgrid(np.arange(len(rows) - 1), np.arange(n - 1), indexing="ij")
    c = (i * n + k).ravel()
    f = np.concatenate([np.stack([c, c + 1, c + n], 1), np.stack([c + 1, c + n + 1, c + n], 1)])
    m = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    normal = np.zeros_like(p)
    for s in range(3):
        np.add.at(normal, f[:, s], m)
    normal /= np.maximum(np.linalg.norm(normal, axis=1), 1e-12)[:, None]
    # Outward and up.
    way = np.stack([np.sin(np.tile(t, len(rows))), np.full(len(p), .6), -np.cos(np.tile(t, len(rows)))], 1)
    if ((normal * way).sum(1)[:3 * n] < 0).mean() > .5:
        normal, f = -normal, f[:, ::-1]
    v = np.repeat([0, .38, .74, .86, 1.0], n)
    u = np.tile(np.linspace(.02, .98, n), len(rows))
    uv = np.stack([AT[0] + u * (AT[2] - AT[0]), AT[1] + (.03 + .94 * v) * (AT[3] - AT[1])], 1)
    return p, f, uv[f], normal


def cloth(body, spec, page):
    """The fold's part of the picture: where it lies, and wool from the painting (spec "wool": which side of the figure to
    look at, and from where to where, back and up). It darkens toward the neck and down inside."""
    from lib import A, pic, pm
    from scipy.spatial import cKDTree
    x0, x1 = int(AT[0] * page), int(np.ceil(AT[2] * page))
    y0, y1 = int((1 - AT[3]) * page), int(np.ceil((1 - AT[1]) * page))
    uv, _, _, tris, _, p = pm.load(A / (body + ".glb"))
    side, back, up = spec["wool"]
    c = p[tris].mean(1)
    m = (c[:, 0] * side > .06) & (c[:, 2] > back[0] - .02) & (c[:, 2] < back[1] + .02) & (c[:, 1] > up[0] - .02) & (c[:, 1] < up[1] + .02)
    w = np.random.default_rng(0).dirichlet((1, 1, 1), 1500)
    q = np.einsum("kc,tcu->tku", w, p[tris[m]]).reshape(-1, 3)
    at = np.einsum("kc,tcu->tku", w, uv[tris[m]]).reshape(-1, 2)
    image = pic(body)
    n = image.shape[0]
    h, wide = y1 - y0, x1 - x0
    v, u = np.meshgrid((np.arange(h) + .5) / h, (np.arange(wide) + .5) / wide, indexing="ij")
    want = np.stack([back[0] + u * (back[1] - back[0]), up[1] - v * (up[1] - up[0])], -1).reshape(-1, 2)
    # The outermost cloth there, as one would see it from that side.
    d, i = cKDTree(q[:, [2, 1]]).query(want, k=12)
    best = np.take_along_axis(i, np.argmax(np.where(d < .002, q[i, 0] * side, -1), 1)[:, None], 1)[:, 0]
    wool = image[(at[best, 1] * n).astype(int) % n, (at[best, 0] * n).astype(int) % n].reshape(h, wide, 3).astype(np.float32)
    wool = cv2.GaussianBlur(wool, (0, 0), .7)
    s = 1 - v[..., None]                                   # 0 low inside the cloak, 1 against the neck
    shade = np.interp(s, [0, .25, .6, .76, .86, 1], [.55, .8, 1.05, 1.0, .62, .38])
    return (slice(y0, y1), slice(x0, x1)), wool * shade
