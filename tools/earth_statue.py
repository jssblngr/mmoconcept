"""The Earth's statue: an old man in rough stone, sitting, hands open, a lap
full of dark earth. Our own work, shaped here from nothing else.

    python3 -m venv /tmp/v && /tmp/v/bin/pip install numpy scikit-image trimesh fast-simplification
    /tmp/v/bin/python tools/earth_statue.py game/art/props/village/earth_statue.glb

He faces +z (south, towards the usual camera). Metres. Vertex colours hold the
stone, the moss and the shade in the folds, so one plain material draws him.
"""
import sys
import numpy as np
from skimage.measure import marching_cubes
import trimesh
import fast_simplification

STEP = .022
LOW, HIGH = np.array([-1.35, -.12, -1.4]), np.array([1.35, 2.95, 1.65])
TRIANGLES = 12000


def norm(v):
    return np.sqrt((v * v).sum(-1))


def ball(p, c, r):
    r = np.asarray(r, float)
    q = (p - c) / r
    k = norm(q)
    return k * (k - 1) / np.maximum(norm(q / r), 1e-9)


def limb(p, a, b, ra, rb):
    a, b = np.asarray(a, float), np.asarray(b, float)
    t = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
    return norm(p - a - t[..., None] * (b - a)) - (ra + (rb - ra) * t)


def join(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def cut(a, b, k):
    return -join(-a, b, k)


def lattice(seed):
    return np.random.default_rng(seed).random((32, 32, 32))


def noise(p, seed):
    g = lattice(seed)
    i = np.floor(p).astype(int)
    f = p - i
    f = f * f * (3 - 2 * f)
    out = 0
    for x in (0, 1):
        for y in (0, 1):
            for z in (0, 1):
                w = np.where(x, f[..., 0], 1 - f[..., 0]) * np.where(y, f[..., 1], 1 - f[..., 1]) * np.where(z, f[..., 2], 1 - f[..., 2])
                out = out + w * g[(i[..., 0] + x) % 32, (i[..., 1] + y) % 32, (i[..., 2] + z) % 32]
    return out * 2 - 1


def stone(p):
    m = np.abs(p[..., 0])
    s = np.stack([m, p[..., 1], p[..., 2]], -1)       # both sides alike, till the weather comes
    # What he sits on was never carved.
    d = ball(p, [0, .42, -.42], [1.02, .70, .86])
    d = join(d, ball(p, [.35, .12, .35], [1.05, .28, 1.05]), .22)
    # A broad bent back under a cloak that runs down into the rock.
    body = limb(p, [0, .95, -.42], [0, 1.78, -.26], .60, .47)
    body = join(body, limb(s, [0, 1.80, -.20], [.50, 1.74, -.14], .30, .24), .16)
    d = join(d, body, .20)
    d = join(d, limb(s, [.30, .92, -.15], [.50, .90, .74], .29, .235), .12)
    d = join(d, limb(s, [.50, .84, .78], [.47, .12, .80], .215, .20), .08)
    d = join(d, ball(s, [.48, .09, 1.00], [.17, .13, .30]), .06)
    # The cloth hangs from knee to knee and makes a lap.
    d = join(d, ball(p, [0, .66, .36], [.58, .33, .60]), .14)
    # Arms: down, and forward along the thighs.
    d = join(d, limb(s, [.64, 1.70, -.12], [.86, 1.20, .06], .185, .155), .09)
    arm = limb(s, [.86, 1.20, .06], [.66, 1.16, .62], .155, .10)
    d = join(d, arm, .05)
    # Hands, open, palms up, as large as a mason would make them.
    hand = ball(s, [.62, 1.18, .80], [.165, .085, .18])
    hand = cut(hand, ball(s, [.62, 1.285, .82], [.115, .085, .13]), .03)
    for x, z, up in [(-.115, .17, .07), (-.04, .215, .065), (.04, .21, .065), (.115, .165, .075)]:
        a = [.62 + x * .85, 1.165, .90]
        b = [.62 + x * 1.08, 1.165, .90 + z * .55]
        c = [.62 + x * 1.05, 1.165 + up, .90 + z]
        hand = join(hand, limb(s, a, b, .050, .046), .010)
        hand = join(hand, limb(s, b, c, .046, .036), .006)
    hand = join(hand, limb(s, [.49, 1.18, .74], [.41, 1.265, .88], .056, .042), .02)
    d = join(d, hand, .025)
    # The cloak falls from the shoulder behind the arm and closes the gap.
    d = join(d, limb(s, [.60, 1.66, -.26], [.72, .72, -.30], .15, .22), .12)
    # The head, bowed over what he holds.
    d = join(d, limb(p, [0, 1.84, -.14], [0, 2.12, .02], .24, .20), .12)
    head = ball(p, [0, 2.38, .06], [.285, .315, .295])
    head = join(head, ball(s, [.12, 2.23, .20], [.17, .13, .17]), .06)                 # cheeks and jaw
    head = join(head, limb(s, [.02, 2.445, .335], [.20, 2.43, .255], .062, .05), .03)  # a heavy brow
    head = cut(head, ball(s, [.115, 2.352, .365], [.078, .05, .085]), .025)            # eyes, deep under it
    head = join(head, ball(s, [.115, 2.338, .29], [.055, .03, .04]), .012)             # and closed
    head = join(head, limb(p, [0, 2.41, .33], [0, 2.262, .405], .036, .066), .02)      # nose
    head = join(head, ball(s, [.045, 2.258, .385], [.04, .032, .035]), .012)
    head = join(head, ball(s, [.285, 2.34, .02], [.035, .08, .06]), .02)               # ears
    d = join(d, head, .06)
    # A broad beard from ear to ear, parted by the mouth and long to a point.
    strand = .020 * np.sin(p[..., 0] * 40 + 3 * np.sin(p[..., 1] * 5) + p[..., 2] * 9) * np.clip((2.25 - p[..., 1]) * 5, 0, 1)
    beard = limb(s, [.10, 2.13, .24], [.13, 1.90, .30], .165, .15)
    beard = join(beard, limb(s, [.24, 2.26, .10], [.17, 2.06, .24], .07, .10), .06)
    beard = join(beard, limb(s, [.10, 1.90, .32], [.02, 1.50, .43], .15, .075), .08)
    beard = join(beard, limb(p, [0, 1.52, .43], [.03, 1.33, .45], .08, .035), .05)
    beard = cut(beard, ball(p, [0, 2.150, .455], [.085, .020, .07]), .012)
    d = join(d, beard + strand, .02)
    lip = limb(s, [.015, 2.205, .425], [.15, 2.165, .385], .038, .042)                 # moustache
    lip = join(lip, limb(s, [.15, 2.165, .385], [.215, 2.02, .34], .042, .022), .02)
    d = join(d, lip + strand * .5, .008)
    hair = limb(s, [.17, 2.52, -.06], [.31, 1.96, -.12], .15, .13)
    hair = join(hair, limb(p, [0, 2.47, -.12], [0, 1.88, -.36], .25, .24), .1)
    d = join(d, hair + strand * .8, .03)
    # Folds of the cloak, over the shoulders and between the knees.
    fold = np.sin(p[..., 0] * 15 + 2.2 * np.sin(p[..., 1] * 2.6 + 1)) * .022
    d = d + fold * np.clip((1.72 - p[..., 1]) * 3, 0, 1) * np.clip((p[..., 1] - .15) * 3, 0, 1) * np.clip(.55 - p[..., 2] * .4, 0, 1)
    return d


def earth(p):
    d = ball(p, [0, .96, .36], [.43, .20, .44])
    return d - .035 * noise(p * 8 + 5, 9) - .02 * noise(p * 19, 10)


def weathered(p):
    d = stone(p)
    d = d + .030 * noise(p * 2.3 + 11, 1) + .022 * noise(p * 6 + 3, 2) + .012 * noise(p * 15, 3)
    # Struck flat in places, as by a blunt chisel.
    d = d + .016 * (np.abs(noise(p * 7.5 + 19, 5)) * 2 - .6)
    # Chips and pits, and one long crack down from the shoulder.
    d = d + .035 * np.clip(noise(p * 4.1 + 7, 4) - .42, 0, 1)
    crack = np.abs(p[..., 0] - .33 - .10 * np.sin(p[..., 1] * 7) - .05 * noise(p * 5, 6))
    d = d + .05 * np.clip(1 - crack / .022, 0, 1) * np.clip((p[..., 1] - 1.0) * 4, 0, 1) * np.clip((2.02 - p[..., 1]) * 6, 0, 1)
    return d


def both(p):
    return np.minimum(weathered(p), earth(p))


def main(out):
    size = np.ceil((HIGH - LOW) / STEP).astype(int)
    axes = [LOW[i] + np.arange(size[i]) * STEP for i in range(3)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    field = np.stack([both(layer) for layer in grid])
    points, faces, _, _ = marching_cubes(field, 0, spacing=(STEP,) * 3)
    points += LOW
    mesh = trimesh.Trimesh(points, faces, process=True)
    mesh = max(mesh.split(only_watertight=False), key=lambda m: len(m.faces))
    points, faces = fast_simplification.simplify(mesh.vertices.astype("f4"), mesh.faces, target_count=TRIANGLES)
    mesh = trimesh.Trimesh(points, faces, process=True)
    if mesh.volume < 0:
        mesh.invert()
    p, n = mesh.vertices.view(np.ndarray), mesh.vertex_normals.view(np.ndarray)
    # Shade in the folds: how soon a way out of the stone meets stone again.
    open_ = np.zeros(len(p))
    for far in (.05, .12, .26, .5):
        open_ += np.clip(both(p + n * far) / far, 0, 1) / 4
    shade = .30 + .70 * open_ ** 1.2
    grain = noise(p * 9, 21) * .10 + noise(p * 2.1, 22) * .12
    colour = np.array([.50, .465, .405]) * (1 + grain)[:, None]
    colour = colour * np.where(noise(p * 3.3, 23) > .28, 1.16, 1)[:, None]       # lichen, pale
    moss = np.clip((n[:, 1] - .30) * 1.7 + noise(p * 3.7, 24) * .9 - .12 - np.clip(p[:, 1] - 1.9, 0, 1) * .6, 0, 1)
    moss = np.maximum(moss, np.clip((.42 - p[:, 1]) * 2 + noise(p * 5, 25) * .7, 0, 1) * .8)
    colour = colour * (1 - moss[:, None]) + np.array([.23, .29, .12]) * (1 + noise(p * 14, 26) * .25)[:, None] * moss[:, None]
    soil = earth(p) < weathered(p)
    colour[soil] = np.array([.27, .175, .105]) * (1 + noise(p[soil] * 17, 27) * .35)[:, None]
    # Wet earth has run over the edge of his lap.
    run = np.clip(1 - np.abs(earth(p)) / .09, 0, 1) * ~soil
    colour = colour * (1 - .6 * run[:, None]) + np.array([.25, .165, .10]) * .6 * run[:, None]
    colour = np.clip(colour * shade[:, None], 0, 1)
    rgba = np.concatenate([colour, np.ones((len(p), 1))], 1)
    mesh.visual = trimesh.visual.ColorVisuals(mesh, vertex_colors=(rgba * 255).astype("u1"))
    mesh.export(out)
    print(out, len(mesh.vertices), "points", len(mesh.faces), "triangles", "bounds", mesh.bounds.round(2).tolist())


if __name__ == "__main__":
    main(sys.argv[1])
