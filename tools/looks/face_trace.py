"""A painted face and a new one flat from in front, side by side, 1 cm to a line, both from the point between the eyes; and
places read off the painted one turned into the places people/<body>.py wants (a person's brows: low and high).

    python3 face_trace.py human_f_1 out.png                                  # after face_build.py human_f_1 form
    python3 face_trace.py human_f_1 "[(1.3, 1.5), (3.0, 1.7), (5.0, 1.6)]"   # centimetres outward and up from there

Bones first and brows last: every change of shape moves them.
"""
import ast
import sys

import cv2
import numpy as np
from scipy.spatial import cKDTree

import face_field as F
import face_mesh as M
from face_bodies import body_of, measured
from lib import A, pic, pm

S, H, W, TOP = 66, 980, 1000, 330          # dots to the centimetre, the picture's size, and where the eyes are in it


def draw(P, col):
    x, y = (W / 2 - P[:, 0] * S).astype(int), (TOP - P[:, 1] * S).astype(int)
    ok = (x >= 0) & (x < W) & (y >= 0) & (y < H)
    o = np.argsort(-P[ok, 2])
    im = np.full((H, W, 3), 45, np.uint8)
    im[y[ok][o], x[ok][o]] = (col[ok][o] * 255).clip(0, 255)
    im = cv2.medianBlur(im, 3)
    for k in range(-15, 16):
        c = (255, 255, 0) if k % 5 == 0 else (0, 200, 0)
        if 0 <= TOP - k * S < H:
            im[TOP - k * S, ::9] = c
        if 0 <= W // 2 + k * S < W:
            im[::9, W // 2 + k * S] = c
    return im


def painted(body):
    uv, _, _, t, _, p = pm.load(A / (body + ".glb"))
    z = measured(body)
    C, (scale, yaw) = z["c"], z.get("set", (1., 0.))
    a = np.radians(yaw)
    turn = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    p = C + (p - C) @ turn.T / scale
    m = (np.abs(p[t].mean(1) - C)[:, :2] < [.09, .13]).all(1) & (p[t].mean(1)[:, 2] < C[2] - .02)
    t = t[m]
    r = np.random.default_rng(0)
    big = np.linalg.norm(np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]), axis=1)
    i, w = r.choice(len(t), 3000000, p=big / big.sum()), r.dirichlet((1, 1, 1), 3000000)[..., None]
    s, q = (w * p[t[i]]).sum(1), (w * uv[t[i]]).sum(1)
    at = lambda im: im[(q[:, 1] * (len(im) - 1)).astype(int), (q[:, 0] * (len(im) - 1)).astype(int)]
    iris = s[at(cv2.imread(str(A / (body + "_look.png"))))[:, 0] > 120]
    left = iris[:, 0] > (iris[:, 0].min() + iris[:, 0].max()) / 2
    eyes = (iris[left].mean(0) + iris[~left].mean(0)) / 2
    print("painted irises %.1f mm apart" % (np.linalg.norm(iris[left].mean(0) - iris[~left].mean(0)) * 1000))
    return (s - eyes) * 100, at(pic(body))


def new(name):
    z = np.load(M.CACHE / name / "form.npz")
    cm = float(z["scale"]) * 100
    print("new irises %.1f mm apart" % (np.linalg.norm(z["eye"][0][:3] - z["eye"][1][:3]) * cm * 10))
    return z, z["p"] * cm * [-1, 1, -1]


def main(name, what):
    z, p = new(name)
    if what[0] == "[":
        c = F.fine(M.build()["canon"], "canon")[0]
        f = c[:, 2] > -4
        near = cKDTree(p[f][:, :2])
        for x, y in ast.literal_eval(what):
            got = []
            for side in (1, -1):
                i = near.query([x * side, y], k=12)[1]
                got.append(np.abs(c[f][i[np.argmin(p[f][i, 2])]][:2]) * [1, np.sign(c[f][i[0], 1])])
            print((x, y), "->", tuple(np.mean(got, 0).round(2).tolist()))
        return
    q, uv = z["q"], z["uv"].reshape(-1, 4, 2)
    skin = cv2.imread(str(M.CACHE / name / "skin.png"))[..., ::-1].astype(np.float32) / 255
    r, P, col = np.random.default_rng(1), [], []
    n = np.cross(p[q[:, 2]] - p[q[:, 0]], p[q[:, 3]] - p[q[:, 1]])
    light = .45 + .75 * np.abs(n @ [.45, .55, -.70]) / np.maximum(np.linalg.norm(n, axis=1), 1e-9)
    for _ in range(10):
        a, b = r.random((2, len(q), 1))
        k = [(1 - a) * (1 - b), a * (1 - b), a * b, (1 - a) * b]
        u = sum(k[i] * uv[:, i] for i in range(4)) * (len(skin) - 1)
        P.append(sum(k[i] * p[q[:, i]] for i in range(4)))
        col.append(skin[(len(skin) - 1 - u[:, 1]).astype(int), u[:, 0].astype(int)] * light[:, None])
    cv2.imwrite(what, np.concatenate([draw(*painted(body_of(name))), draw(np.concatenate(P), np.concatenate(col))], 1)[..., ::-1])


if __name__ == "__main__":
    main(*sys.argv[1:3])
