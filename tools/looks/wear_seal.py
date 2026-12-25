"""Nell's coat: the picture of a sealskin cloak, for the cut of the long cloak (painted.gd CLOAKS "nells_coat").

    python3 tools/looks/wear_seal.py                  # writes game/art/painted/cloak_nells_coat_color.jpg and _relief.jpg

One picture serves every body, as for the other cloaks. The hide is drawn from where each dot lies on the Human man, so that its spots
and the dark down its back go on from one piece of the cloth to the next. Where the folds are comes from the ember cloak, the
only other one of this cut. The brooch becomes a bone toggle: painted.gd toggled() draws it out long and narrow.
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent)]
from face_glb import surfaces  # noqa: E402
from lib import A, pm  # noqa: E402
from under_fit import smooth  # noqa: E402

SIZE = 1024


def places():
    """Where each dot lies on him, and what it is: 1 the fall behind, 2 the front and shoulders, 3 the collar, 4 the toggle."""
    pm.SIZE = SIZE
    out, what = np.zeros((SIZE, SIZE, 3)), np.zeros((SIZE, SIZE), int)
    for name in ("fall_long", "cloak_long"):
        p, t, uv = surfaces(A / ("human_m_%s.glb" % name))[0]
        c = uv[t].mean(1)
        if name == "fall_long":
            kind = np.ones(len(t), int)
        else:
            kind = np.where(c[:, 1] < .5, 2, np.where(c[:, 0] > .79, 4, 3))
            keep = (kind != 2) | (p[t].mean(1)[:, 0] > 0)       # Both fronts share a picture: his right one is drawn.
            t, kind = t[keep], kind[keep]
        for k in np.unique(kind):
            m = pm.spread(uv.astype(float), t[kind == k], np.c_[p, np.ones(len(p))].astype(float))
            on = (m[..., 3] > 0) & (what == 0)
            out[on], what[on] = m[on][:, :3], k
    near = ndimage.distance_transform_edt(what == 0, return_distances=False, return_indices=True)
    return out[near[0], near[1]], what[near[0], near[1]], what > 0


def spots(p, many, low, high, seed):
    """Round spots strewn over space, uneven in size: 1 in their middle, 0 outside."""
    r = np.random.default_rng(seed)
    size = p.reshape(-1, 3)
    c = size[r.integers(0, len(size), many)] + r.normal(0, .004, (many, 3))
    rad = r.uniform(low, high, many)
    far, i = cKDTree(c).query(size, k=4)
    wob = .82 + .36 * ndimage.gaussian_filter(r.standard_normal(p.shape[:2]), 7) * 16
    d = (far / rad[i]).min(1).reshape(p.shape[:2]) * np.clip(wob, .6, 1.5)
    return smooth(1.05, .55, d), d


def main():
    p, what, on = places()
    r = np.random.default_rng(4)
    noise = lambda x, y=None: (lambda a: np.clip(a / a.std() / 2.2, -1, 1))(ndimage.gaussian_filter(r.standard_normal((SIZE, SIZE)), (y or x, x)))
    x, y, z = abs(p[..., 0]), p[..., 1], p[..., 2]
    # Darkest along the spine, palest toward the front edges and the hem.
    spine = smooth(.24, .03, x + .030 * noise(30)) * smooth(-.02, .05, z)
    base = np.array([98., 103., 107.])
    dark = np.array([38., 42., 47.])
    c = base * (1 - .88 * spine[..., None]) + dark * .88 * spine[..., None]
    # Dapples: pale rings with darker middles, and small dark flecks between.
    ring, d = spots(p, 900, .007, .017, 5)
    halo = np.exp(-((d - 1.05) / .30) ** 2)
    c = c * (1 - .30 * ring * (1 - .4 * spine))[..., None] + np.array([19., 19., 18.]) * (halo * (1 - .70 * spine))[..., None]
    fleck, _ = spots(p, 1100, .003, .006, 6)
    c = c * (1 - .22 * fleck)[..., None]
    c = c * (1 + .06 * noise(22))[..., None]
    # Short hair, lying down the cloth.
    hair = noise(.8, 7) * .6 + noise(1.6, 13) * .4
    c = c * (1 + .10 * hair)[..., None]
    # The folds of its cut, without that cloak's needlework.
    was = cv2.imread(str(A / "cloak_ember_color.jpg")).astype(float).mean(-1)
    fold = np.ones((SIZE, SIZE))
    for k in (1, 2, 3):
        i = (what == k) & on
        w = ndimage.gaussian_filter(i * 1., 11)
        soft = ndimage.gaussian_filter(was * i, 11) / np.maximum(w, 1e-3)
        fold = np.where(what == k, soft / np.median(soft[i]), fold)
    c = c * np.clip(fold, .45, 1.45)[..., None] ** .55
    # The collar is rolled, the paler side of the hide outward, with the fold in shade.
    c = np.where((what == 3)[..., None], c * [1.06, 1.05, 1.03], c)
    # Bone, with a dark cord round its waist.
    t = what == 4
    col, row = np.meshgrid(np.arange(SIZE) / SIZE, np.arange(SIZE) / SIZE)
    m = t & on
    u = (col - col[m].min()) / np.ptp(col[m]) * 2 - 1
    v = (row - row[m].min()) / np.ptp(row[m]) * 2 - 1
    bone = np.array([176., 160., 128.]) * (1 + .06 * noise(3, 1.2) - .20 * smooth(.6, 1.05, np.hypot(u, v)))[..., None]
    cord = smooth(.16, .11, abs(u))
    bone = bone * (1 - cord[..., None]) + np.array([52., 40., 33.]) * (1 + .3 * np.sin(v * 40))[..., None] * cord[..., None]
    c = np.where(t[..., None], bone, c)
    light = c @ [.299, .587, .114] / 255
    print("Nell's coat: light %.2f, on its back %.2f" % (light[on & ~t].mean(), light[on & (what == 1) & (x < .05)].mean()))
    high = hair * .9 + ndimage.gaussian_filter(fold, 3) * 6 + ring * .8
    high = np.where(t, cord * 6, high)
    gx, gy = cv2.Sobel(high, cv2.CV_64F, 1, 0) / 8, cv2.Sobel(high, cv2.CV_64F, 0, 1) / 8
    n = np.stack([-gx, gy, np.ones_like(gx)], -1)
    n = n / np.linalg.norm(n, axis=-1, keepdims=True)
    for name, a in (("color", c), ("relief", (n * .5 + .5) * 255)):
        path = A / ("cloak_nells_coat_%s.jpg" % name)
        cv2.imwrite(str(path), np.clip(a, 0, 255).astype(np.uint8)[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 90])
        told = path.with_name(path.name + ".import")
        if not told.exists():
            told.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://art/painted/%s"\n\n[params]\n\ncompress/mode=2\ncompress/normal_map=%d\n'
                            'mipmaps/generate=true\nprocess/fix_alpha_border=true\ndetect_3d/compress_to=0\n' % (path.name, name == "relief"))


if __name__ == "__main__":
    main()
