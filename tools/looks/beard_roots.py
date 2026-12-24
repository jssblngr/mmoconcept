"""Where a beard may take root: named places in the picture layout that every new head shares, and where they are on each man.

    python3 tools/looks/beard_roots.py            # how far each place moves, and docs/art/looks/faces/dwarf_m-beard-roots.jpg

Needs the layout (face_mesh.py) and the finished faces in game/art/painted/faces. The table is in the faces README. The places
were chosen on the average man, in canon centimetres (face_mesh.py); on(glb) gives them on a finished model, in metres as the
game has it. The blue in the picture is beard_area() in face_skin.py, where the builder grows stubble.
"""
import cv2
import numba
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

import face_board as B
import face_field as F
import face_mesh as M
from face_glb import surfaces
from face_skin import beard_area, lips
from lib import A

PLACES = {"middle of the upper lip": (0, -5.75, 3.2), "corner of the mouth": (2.55, -7.3, 1.8), "below the lip": (0, -8.9, 2.6), "chin": (0, -10.7, 2.2),
          "under the chin": (0, -12.0, .2), "jaw, half way": (3.9, -9.6, -.8), "corner of the jaw": (5.6, -7.6, -4.0), "before the ear": (6.5, -2.2, -3.6),
          "cheek above the beard": (4.6, -5.6, .4), "throat": (0, -14.0, -2.6)}
MEN = {"Dwarf man": "dwarf_m", "Human man": "human_m", "Elf man": "elf_m", "Halfling man": "halfling_m"}
C = 400


def layout():
    """Each place in the picture, (across, up), on his left. On his right it is one minus the first number."""
    c, q, uv = F.fine(M.build()["canon"], "canon")
    own, flat = q.ravel(), uv.reshape(-1, 2)
    near = cKDTree(c)
    return {n: flat[np.nonzero(own == near.query(p)[1])[0][0]] for n, p in PLACES.items()}


def on(model, places):
    """Where places in the picture are on a finished model, in metres."""
    p, t, uv = model
    a, b, c = np.moveaxis((uv * [1, -1] + [0, 1])[t], 1, 0)
    cross = lambda u, v: u[..., 0] * v[..., 1] - u[..., 1] * v[..., 0]
    d = cross(b - a, c - a)
    d = np.where(np.abs(d) < 1e-14, 1, d)
    out = []
    for k in places:
        s, r = cross(k - a, c - a) / d, cross(b - a, k - a) / d
        i = np.minimum(np.minimum(s, r), 1 - s - r).argmax()
        out.append(p[t[i]].T @ [1 - s[i] - r[i], s[i], r[i]])
    return np.array(out)


@numba.njit(cache=True)
def _draw(v, uv, z, tri, out):
    n = z.shape[0]
    for t in range(len(v)):
        ax, ay, az = v[t, 0]
        bx, by, bz = v[t, 1]
        cx, cy, cz = v[t, 2]
        d = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
        if abs(d) < 1e-9:
            continue
        for y in range(max(int(min(ay, by, cy)), 0), min(int(max(ay, by, cy)) + 2, n)):
            for x in range(max(int(min(ax, bx, cx)), 0), min(int(max(ax, bx, cx)) + 2, n)):
                px, py = x + .5 - ax, y + .5 - ay
                b, c = (px * (cy - ay) - (cx - ax) * py) / d, ((bx - ax) * py - px * (by - ay)) / d
                q = az + (bz - az) * b + (cz - az) * c
                if b >= 0 and c >= 0 and b + c <= 1 and q < z[y, x]:
                    z[y, x], tri[y, x] = q, t
                    out[y, x] = uv[t, 0] + (uv[t, 1] - uv[t, 0]) * b + (uv[t, 2] - uv[t, 0]) * c


def head(name, turn, places, area):
    p, t, uv = surfaces(A / "faces" / (name + ".glb"))[0]
    paint = cv2.imread(str(A / "faces" / (name + "_color.jpg")))[..., ::-1].astype(np.float32) / 255
    r = on((p, t, uv), list(places.values()) + [u * [-1, 1] + [1, 0] for u in places.values()])
    lip, chin = (r[list(places).index(k)] for k in ("middle of the upper lip", "chin"))
    mid, a, s = np.array([chin[0], (chin[1] + lip[1]) / 2 + .012, chin[2] + .05]), np.radians(turn), C / .235
    away, right = np.array([np.sin(a), 0, np.cos(a)]), np.array([np.cos(a), 0, -np.sin(a)])
    view = lambda x: np.stack([C / 2 - (x - mid) @ right * s, C / 2 - (x - mid)[..., 1] * s, (x - mid) @ away], -1)
    z, tri, at = np.full((C, C), 9.), np.full((C, C), -1), np.zeros((C, C, 2))
    _draw(view(p)[t], uv[t], z, tri, at)
    im, m = np.full((C, C, 3), (.15, .21, .23), np.float32), tri >= 0
    x, y = (at[m] * 1023).astype(int).clip(0, 1023).T
    w = area[y, x][:, None] * .62
    im[m] = paint[y, x] * (1 - w) + np.array([.25, .75, .95]) * w
    im = (im * 255).astype(np.uint8)
    for x, y, deep in view(r):
        if z[int(np.clip(y, 0, C - 1)), int(np.clip(x, 0, C - 1))] > deep - .006:
            cv2.circle(im, (int(x), int(y)), 5, (255, 240, 120), -1, cv2.LINE_AA)
            cv2.circle(im, (int(x), int(y)), 5, (40, 30, 20), 1, cv2.LINE_AA)
    return im


def main():
    places = layout()
    five = np.array([on(surfaces(A / "faces" / ("dwarf_m_%d.glb" % k))[0], places.values()) for k in range(1, 6)])
    print("on his left, across and up in the picture; how far it moves among the five Dwarves, across, up, deep, in millimetres")
    for i, (n, u) in enumerate(places.items()):
        print("  %-26s %.3f %.3f   %s" % (n, *u, " ".join("%3.0f" % k for k in np.ptp(five[:, i], 0) * 1000)))
    both = np.array([on(surfaces(A / "faces" / ("dwarf_m_%d.glb" % k))[0], [u * [-1, 1] + [1, 0] for u in places.values()]) for k in range(1, 6)])
    for n in ("corner of the mouth", "corner of the jaw"):
        i = list(places).index(n)
        print("  from one %s to the other: %s mm" % (n, " ".join("%.0f" % k for k in np.linalg.norm(five[:, i] - both[:, i], axis=1) * 1000)))
    print("  the chin is at", " ".join("%.3f" % k for k in five[:, list(places).index("chin"), 1]), "m")
    c, q, uv = F.fine(M.build()["canon"], "canon")
    dots = F.Dots(q, uv, 1024)
    at = dots.of(c)
    area = dots.picture((beard_area(at) * (1 - lips(at)[0])).astype(np.float32)[:, None])[..., 0]
    row = lambda body, turn: Image.fromarray(np.concatenate([head("%s_%d" % (body, k), turn, places, area) for k in range(1, 6)], 1))
    B.C = C
    B.board(B.OUT / "dwarf_m-beard-roots.jpg", "Where a beard may take root: the same places in the shared picture, on twenty men", ["1", "2", "3", "4", "5"],
            [("Dwarf man, from the front", row("dwarf_m", 0)), ("Dwarf man, from his left", row("dwarf_m", 42))] + [(n, row(b, 20)) for n, b in list(MEN.items())[1:]])


if __name__ == "__main__":
    main()
