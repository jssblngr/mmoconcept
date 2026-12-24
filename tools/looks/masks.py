"""Where hair, skin, fur, eyes and beard are on every painted figure, so each
can have a colour of its own (24 December).

    python3 tools/looks/masks.py [figure ...]

Writes <figure>_look.png beside its picture: red for hair or crest, green for
skin or fur, blue for the iris. The fourth channel is the beard on a figure
that has one; on Thoom and Fen it is the skin's or fur's own light and grain
with the painted markings lifted out, so other markings can go on. Also writes
looks.json: how each part is coloured as painted. game/art/painted_guise.gdshader
reads both. Hairlines and eyes are traced in heads.py; everything else is told
apart by bone, place and colour. Needs NumPy, SciPy, Pillow and scikit-learn.
Maps are kept in LOOKS_CACHE (a folder), because they take a while.
"""
import json, os, sys, tempfile
# One thread each: the figures are shared out between processes instead.
os.environ["OMP_NUM_THREADS"] = "1"
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from sklearn.ensemble import HistGradientBoostingClassifier
sys.path.insert(0, str(Path(__file__).resolve().parent))
from lib import A, pm, pic, rgb2hsv
import heads

ALL = "human_m human_f elf_m elf_f dwarf_m dwarf_f halfling_m halfling_f zo_m zo_f thoom_m thoom_f fen_m fen_f".split()
CACHE = Path(os.environ.get("LOOKS_CACHE", tempfile.gettempdir()))
FULL = 2048
# The Fen man's whole head is a small corner of his picture.
OUT = {"fen_m": 2048}
BONES = dict(head=("Head", "Ear"), hand=("Hand", "Thumb", "Index", "Middle", "Ring", "Little"), arm=("Elbow", "Roll", "Arm"),
    foot=("Foot", "Toe", "Boot"), knee=("Knee", "Shin", "Calf"), tail=("Tail",), chest=("Chest", "Neck", "Spine"),
    cape=("Cape", "Drape", "Mantle", "Sash"), hips=("Hips", "Leg", "Thigh"))
LIGHT = np.array([.299, .587, .114], np.float32)
# How far from the traced line colour has its say, in texels of the unrolled head.
BAND = dict(human_m=12, human_f=12, elf_m=40, elf_f=40, dwarf_m=10, dwarf_f=22, halfling_m=34, halfling_f=26, zo_m=8, zo_f=10)
# Loose hair below the head: across, height and depth it may be found in, metres.
TAIL = dict(human_f=[(-.10, .12, 1.36, 1.62, .02, .30)], elf_m=[(-.08, .08, 1.36, 1.70, .0, .30)], elf_f=[(-.12, .12, 1.30, 1.68, .0, .30)],
    zo_f=[(-.07, .07, 1.12, 1.72, .02, .40), (-.12, .12, 1.70, 1.95, .02, .40), (-.24, -.075, 1.45, 1.93, -.30, .10), (.075, .24, 1.45, 1.93, -.30, .10)], halfling_f=[], dwarf_m=[],
    dwarf_f=[(-.12, .14, 1.05, 1.22, .0, .3)])
# How high above the ground bare skin may begin on the chest.
COLLAR = dict(human_m=1.40, human_f=1.36, elf_m=1.50, elf_f=1.42, dwarf_m=1.10, dwarf_f=1.05, halfling_m=.82, halfling_f=.78, zo_m=1.60, zo_f=1.66,
    thoom_m=.98, thoom_f=1.12, fen_m=1.48, fen_f=1.36)
BAREFOOT = ("halfling_m", "halfling_f", "thoom_m", "thoom_f")


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def maps(n):
    """For every texel: where it is on the resting figure, which bones it follows
    and how squarely it faces sideways."""
    path = CACHE / (n + "_rest.npy")
    source = A / (n + ".glb")
    if path.exists() and path.stat().st_mtime > source.stat().st_mtime:
        return np.load(path)
    pm.SIZE = FULL
    uv, j, w, t, b, p = pm.load(source)
    share = [sum([(w * (j == b.index(x))).sum(1) for x in b if x.startswith(names)], np.zeros(len(p))) for names in BONES.values()]
    side = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    side = np.abs(side[:, 0]) / np.maximum(np.linalg.norm(side, axis=1), 1e-12)
    flat = np.zeros(len(p))
    np.maximum.at(flat, t.ravel(), np.repeat(side, 3))
    m = pm.spread(uv, t, np.column_stack([p] + share + [flat])).astype(np.float32)
    empty = m[..., 3:-1].max(-1) <= 0
    near = ndimage.distance_transform_edt(empty, return_distances=False, return_indices=True)
    m = np.concatenate([m[near[0], near[1]], (~empty)[..., None]], -1)
    np.save(path, m)
    return m


def unroll(m, on):
    """Each texel's place in the unrolled head heads.py is traced on."""
    core = (m[..., 3] > .35) & (m[..., -1] > 0)
    p = m[core][:, :3]
    low, high, middle = p[:, 1].min(), p[:, 1].max(), np.median(p[:, 0])
    line = p[np.abs(p[:, 0] - middle) < .36 * (high - low)]
    deep = (line[:, 2].min() + line[:, 2].max()) / 2
    x = (np.arctan2(m[..., 0] - middle, -(m[..., 2] - deep)) / np.pi + 1) / 2 * 1439
    y = (high + .01 - m[..., 1]) / (high - low + .02) * 759
    return x, y


def drawn(shapes, x, y):
    """How far inside a traced shape each texel is; below 0 outside."""
    i = Image.new("L", (1440, 760))
    d = ImageDraw.Draw(i)
    for s in shapes:
        d.polygon(s, fill=255)
    a = np.asarray(i) > 0
    wide = np.pad(a, ((0, 0), (200, 200)), mode="wrap")
    far = (ndimage.distance_transform_edt(wide) - ndimage.distance_transform_edt(~wide))[:, 200:-200]
    return ndimage.map_coordinates(far, [np.clip(y, 0, 759), np.clip(x, 0, 1439)], order=1).astype(np.float32)


# Which way is across and which up when the resting figure is looked at from
# in front, behind, above and either side, and how far off each point is.
VIEWS = {"front": (0, 1, lambda p: p[..., 2]), "back": (0, 1, lambda p: -p[..., 2]), "top": (0, 2, lambda p: -p[..., 1]),
    "left": (2, 1, lambda p: p[..., 0]), "right": (2, 1, lambda p: -p[..., 0])}


def seen(m, view):
    """Which texels are seen of the resting figure from there."""
    a, b, far = VIEWS[view]
    P, on = m[..., :3], m[..., -1] > 0
    u, v = (((P[..., k] + 1.2) / .004).astype(int).clip(0, 999) for k in (a, b))
    far = far(P)
    near = np.full((1000, 1000), 9., np.float32)
    np.minimum.at(near, (v[on], u[on]), far[on])
    return far < ndimage.minimum_filter(near, 3)[v, u] + .012


def traced(m, views):
    """Which texels lie inside shapes traced on those views, and are seen there."""
    out = np.zeros(m.shape[:2], bool)
    for view, shapes in views.items():
        i = Image.new("L", (4000, 4000))
        d = ImageDraw.Draw(i)
        for s in shapes:
            d.polygon([(1000 * (a + 1.2), 1000 * (b + 1.2)) for a, b in s], fill=1)
        u, v = ((1000 * (m[..., k] + 1.2)).astype(int).clip(0, 3999) for k in VIEWS[view][:2])
        out |= (np.asarray(i)[v, u] > 0) & seen(m, view)
    return out


def features(im):
    small = np.stack([ndimage.median_filter(im[..., i], 5) for i in range(3)], -1)
    wide = np.stack([ndimage.gaussian_filter(im[..., i], 7) for i in range(3)], -1)
    h, s, v = rgb2hsv(small)
    return np.concatenate([small, wide, np.stack([(h + .5) % 1, s, v], -1)], -1)


def told(f, yes, no, where, seed=1):
    """How sure colour is that a texel is one thing and not the other."""
    r = np.random.default_rng(seed)
    a, b = np.argwhere(yes), np.argwhere(no)
    a, b = a[r.permutation(len(a))[:15000]], b[r.permutation(len(b))[:15000]]
    both = np.concatenate([a, b])
    c = HistGradientBoostingClassifier(max_iter=70, max_depth=5, random_state=0)
    c.fit(f[both[:, 0], both[:, 1]], np.r_[np.ones(len(a)), np.zeros(len(b))])
    out = np.zeros(f.shape[:2], np.float32)
    out[where] = c.predict_proba(f[where])[:, 1]
    return out


def tidy(a, size=1.2):
    return ndimage.gaussian_filter(ndimage.median_filter(a, 7), size)


def even(value, mask, size):
    """A blur that does not take in what lies outside the mask."""
    return ndimage.gaussian_filter(value * mask, size) / np.maximum(ndimage.gaussian_filter(mask.astype(np.float32), size), 1e-3)


def make(n):
    m, im = maps(n), pic(n)
    P = m[..., :3]
    B = {k: m[..., 3 + i] for i, k in enumerate(BONES)}
    f = features(im)
    x, y = unroll(m, None)
    light = im @ LIGHT
    head = B["head"] > .3
    kind = n.split("_")[0]
    hue, sat, val = rgb2hsv(im)
    hair = np.zeros(light.shape, np.float32)
    beard = hair.copy()
    keep = np.zeros(light.shape, bool)
    if n in heads.KEEP:
        keep = head & (drawn(heads.KEEP[n], x, y) > -2)
    if n == "halfling_f":
        # Her kerchief is redder than she is, and nothing else of hers is.
        cloth = ndimage.gaussian_filter(im[..., 1] - im[..., 2], 2) < .055
        cloth &= (ndimage.gaussian_filter(im[..., 0] - im[..., 1], 2) > .17) & ((y < 250) | (x > 880) | (x < 420))
        keep = head & ndimage.binary_closing(ndimage.binary_opening(cloth, iterations=2), iterations=5)
    # Eyes.
    iris, white = hair.copy(), np.zeros(light.shape, bool)
    if n in heads.IRIS:
        front = P[..., 2] < -.02
        for (cx, cy) in heads.IRIS[n][:2]:
            r = heads.IRIS[n][2]
            d = np.hypot(P[..., 0] - cx, P[..., 1] - cy)
            iris = np.maximum(iris, smooth(r * 1.12, r * .85, d) * front * head)
            wide = (1.55, .95) if kind == "fen" else (2.0, 1.05)
            white |= front & head & (np.hypot((P[..., 0] - cx) / wide[0], (P[..., 1] - cy) / wide[1]) < r)
        if kind != "fen":
            # Lids stay with the skin: only what is as cool as an eye.
            iris *= smooth(.62, .48, ndimage.gaussian_filter(sat, 1)) if kind != "zo" else smooth(.72, .58, ndimage.gaussian_filter(sat, 1))
        else:
            iris *= smooth(.12, .22, ndimage.gaussian_filter(light, 1))
        white &= (sat < .42) & (val > .3) if kind != "fen" else white
    if n in heads.ALMONDS:
        white = head & np.any([((x - a) / c) ** 2 + ((y - b) / d) ** 2 < 1 for a, b, c, d in heads.ALMONDS[n]], 0)
    ball = np.zeros(light.shape, bool)
    if n in heads.EYEBALLS:
        for cx, cy, a, b in heads.EYEBALLS[n]:
            ball |= head & (((x - cx) / a) ** 2 + ((y - cy) / b) ** 2 < 1)
        green = ball & (hue > .125) & (hue < .30) & (sat > .60)
        green = ndimage.binary_fill_holes(ndimage.binary_closing(ndimage.binary_opening(green, iterations=2), iterations=9)) & ball
        iris = ndimage.gaussian_filter(green.astype(np.float32), 1.2)
    # Hair on the head: the traced line, then colour close to it.
    if n in heads.LINE or n in heads.PATCHES:
        shapes = heads.PATCHES.get(n) or [[(0, -5)] + heads.LINE[n] + [(1440, -5)]]
        inside = drawn(shapes, x, y)
        sure = told(f, head & (inside > 28) & ~keep, head & (inside < -28) & ~keep & ~white, head)
        w = smooth(-1, 1, inside / BAND[n])
        # Halfway the two agree, further off the line decides.
        hair = np.where(np.abs(inside) < BAND[n], smooth(.25, .75, sure * .65 + w * .35), w) * head
        if n in heads.BEARD:
            b = drawn([heads.BEARD[n]], x, y)
            beard = smooth(-3, 3, b) * head
            for tail in heads.BRAIDS.get(n, []):
                # Redder than the cloth behind it.
                on = drawn([[(1000 * a + 700, 1000 * c - 600) for a, c in tail]], 1000 * P[..., 0] + 700, 1000 * P[..., 1] - 600)
                red = ndimage.gaussian_filter((im[..., 0] - im[..., 1]) / np.maximum(im[..., 0], .05), 1.5)
                beard = np.maximum(beard, smooth(-2, 3, on) * smooth(.34, .42, red) * ~head * (P[..., 2] < -.05))
            hair = np.maximum(hair, beard)
        if n in TAIL and TAIL[n]:
            box = np.zeros(light.shape, bool)
            for x0, x1, y0, y1, z0, z1 in TAIL[n]:
                box |= (P[..., 0] > x0) & (P[..., 0] < x1) & (P[..., 1] > y0) & (P[..., 1] < y1) & (P[..., 2] > z0) & (P[..., 2] < z1)
            box &= ~head
            if n in ("zo_f", "human_f"):
                # Their cloaks, and the shadow at the Zo woman's armholes, are as dark as the hair: only what lies along a tail counts.
                from scipy.spatial import cKDTree
                from hair_bald import TRACED
                near = np.zeros(box.shape, bool)
                for line, thick, _ in TRACED[n]:
                    line = np.array(line)
                    if line[-1][2] < 0:
                        line = np.concatenate([line, line[-1:] + [[0, -.12, -.01]]])
                    t = np.linspace(0, len(line) - 1, 200)
                    along = np.stack([np.interp(t, np.arange(len(line)), line[:, k]) for k in range(3)], 1)
                    d, i = cKDTree(along).query(P[box])
                    near[box] |= d < 1.15 * np.interp(t, np.arange(len(thick)), thick)[i]
                box &= near
            cloth = (B["hips"] + B["cape"] + B["knee"] > .9) | ((B["chest"] > .9) & ~box)
            strand = told(f, hair > .9, cloth & ~box, box, 2)
            hair = np.where(box, smooth(.45, .8, strand), hair)
        x0, x1, y0, y1 = heads.BROWS[n]
        brow = head & (x > x0) & (x < x1) & (y > y0) & (y < y1) & (hair < .3)
        ground = even(light, (hair < .1) & head & ~white, 26)
        dark = brow * smooth(.80, .58, ndimage.gaussian_filter(light, 1.2) / np.maximum(ground, .05))
        if n == "dwarf_m":
            dark = brow * smooth(.30, .5, sat - .1) * smooth(.045, .075, hue)
        hair = np.maximum(hair, .66 * ndimage.gaussian_filter(dark, .8))
    if kind == "thoom":
        red = ((hue < .04) | (hue > .94)) & (sat > .28) & head & (P[..., 1] > (1.36 if n == "thoom_f" else 9))
        red = ndimage.binary_closing(ndimage.binary_opening(red, iterations=1), iterations=5)
        # The sail pales to green at its edge: it is what stands up edgewise.
        if n == "thoom_f":
            back = np.interp(P[..., 1], *zip(*heads.SKULL))
            red |= head & (np.abs(P[..., 0] + .010) < .026) & (P[..., 1] > 1.34) & (P[..., 1] < 1.51) & (P[..., 2] > back + .004)
            red = ndimage.binary_closing(red, iterations=4)
        hair = ndimage.gaussian_filter(red.astype(np.float32), 1.3)
    hair = np.where(keep, 0, hair)
    # Skin or fur: sure on the face and hands, sure not on cloth, told by colour between.
    face = head & (np.abs(x - 720) < 150) & (y > 200) & (y < 520) & (hair < .02) & ~ball & ~white & (iris < .05) & (beard < .05)
    if kind == "fen":
        face = head & (y > 180) & (iris < .05) & ~keep
    hands = B["hand"] > .95
    feet = (B["foot"] > .9) if n in BAREFOOT else np.zeros(light.shape, bool)
    not_skin = (B["hips"] + B["cape"] > .9) | (B["knee"] > .9 if n not in BAREFOOT else B["hips"] > .9) | ((B["chest"] > .9) & (P[..., 1] < COLLAR[n] - .06))
    if n not in BAREFOOT:
        not_skin |= B["foot"] > .5
    not_skin &= (B["tail"] < .02)
    tail = B["tail"] > .5
    may = (B["arm"] + B["hand"] + B["head"] + B["tail"] > .1) | ((B["chest"] + B["cape"] > .1) & (P[..., 1] > COLLAR[n]))
    if n in BAREFOOT:
        may |= B["foot"] + B["knee"] > .3
    flesh = told(f, face | hands | feet | tail, not_skin, may, 3)
    skin = smooth(.35, .75, tidy(flesh))
    skin = np.where(hands, 1, skin)
    if n in heads.LINE or n in heads.PATCHES:
        # On the head it is hair or skin, but for ribbons, rings and collars.
        chin = P[..., 1] > {"dwarf_m": 1.20}.get(n, P[head][:, 1].min() + .05)
        skin = np.where(head & chin & (B["head"] > .8) & ~keep, np.maximum(skin, 1 - smooth(.0, .5, hair)), skin)
    if kind in ("fen",):
        skin = np.where(head & (P[..., 1] > P[head][:, 1].min() + .06), 1, skin)
    # Below the head only a neck and an open collar are bare (heads.NECK). The
    # shadow under a jaw is skin too; shadow keeps its hue, so that is asked.
    soft = np.stack([ndimage.gaussian_filter(im[..., i], 2) for i in range(3)], -1)
    turn = (rgb2hsv(soft)[0] + .5) % 1
    ours = np.median(turn[face | hands])
    alike = np.abs(turn - ours) < (.045 if kind == "thoom" else .022)
    (cx, cz, wide, low), front = heads.NECK[n]
    away = np.hypot(P[..., 0] - cx, P[..., 2] - cz)
    bare = (away < wide) & (P[..., 1] > low)
    if front:
        open_ = front[2] * np.clip((P[..., 1] - front[0]) / (front[1] - front[0]), 0, 1)
        bare |= (np.abs(P[..., 0] - cx) < open_) & (P[..., 2] < cz) & (P[..., 1] < front[1] + .01)
    trunk = (B["head"] < .5) & (B["arm"] + B["hand"] + B["tail"] + B["foot"] + B["knee"] < .4)
    skin = np.where(trunk & ~bare, 0, skin)
    if kind != "zo" or n == "zo_f":
        skin = np.where(trunk & bare & alike & (hair < .3) & (flesh > .1), np.maximum(skin, .999), skin)
    under = (B["head"] > .3) & (P[..., 1] < P[head][:, 1].min() + .12) & (P[..., 2] < cz) & alike & (hair < .3)
    skin = np.where(under & (kind != "dwarf" or n == "dwarf_f"), np.maximum(skin, .999), skin)
    for half in (P[..., 0] < 0, P[..., 0] >= 0):
        palm = np.median(P[hands & half], 0)
        up = np.linalg.norm(P - palm, axis=-1) > heads.SLEEVE[n]
        skin = np.where(half & (B["arm"] > .3) & (B["head"] < .3) & up, 0, skin)
    if kind == "thoom":
        skin = np.where((B["head"] < .5) & (B["hand"] < .5) & ~alike, 0, skin)
    if kind == "zo":
        skin = np.where((B["arm"] > .6) & alike & (P[..., 1] > P[hands][:, 1].max() + .10) & (soft @ LIGHT > .2), np.maximum(skin, .999), skin)
    if n == "human_f":
        # The sides of her neck are wider than heads.NECK; wool and linen beside them are greyer than skin.
        yellow = (soft[..., 1] - soft[..., 2]) / np.maximum(soft[..., 0], .05)
        # Then all of the open collar, but not the brooch, whose brass is much the same colour.
        throat = (np.hypot(P[..., 0], P[..., 2] + .026) < .125) & (P[..., 1] > 1.36) & (P[..., 1] < 1.56) & (P[..., 2] < .06)
        throat &= (P[..., 0] < .045) | (P[..., 1] > 1.485)
        skin = np.where(((away < .085) & (P[..., 1] > 1.42) & (P[..., 1] < 1.60) | throat) & alike & (rgb2hsv(soft)[1] > .42) & (yellow > .17)
            & (soft @ LIGHT > .27) & (hair < .3) & (B["head"] < .95), 1, skin)
    if n == "elf_f":
        # Her collarbones show in the cloak's opening. The cloak has the hue of skin, but is far more saturated.
        rich = rgb2hsv(soft)[1]
        low_ = trunk | (B["head"] < .95)
        throat = (np.hypot(P[..., 0], P[..., 2] + .02) < .115) & (P[..., 1] > 1.505) & (P[..., 1] < 1.66) & (P[..., 2] < .01)
        skin = np.where(low_ & throat & (rich < .58) & (soft @ LIGHT > .3) & (hair < .5), 1, skin)
        # The shadow of a loose strand on her jaw, and those down the side of her neck.
        jaw = (P[..., 0] < -.02) & (np.abs(P[..., 2] + .088) < .018) & (np.abs(P[..., 1] - 1.652) < .015)
        neck = (np.hypot(P[..., 0] - .003, P[..., 2] + .035) < .066) & (P[..., 1] > 1.585) & (P[..., 1] < 1.665) & (P[..., 2] < .02) | jaw
        skin = np.where(neck & (rich < .58), 1, skin)
        hair = np.where(neck & (rich < .58), 0, hair)
        skin = np.where(low_ & (P[..., 1] < 1.625) & (rich > .54), 0, skin)
    if n in heads.BARE:
        mixed = traced(m, heads.MIXED.get(n, {})) & alike & (light > .3)
        # Under the chin, and behind a braid, no view of the whole figure shows the neck; a new head uncovers it.
        # Her red wool has the hue of skin but less yellow in it, his shirt and plaid have more.
        yellow = (soft[..., 1] - soft[..., 2]) / np.maximum(soft[..., 0], .05)
        round_ = np.hypot(P[..., 0] - cx, P[..., 2] - cz)
        if n == "zo_f":
            mixed |= (round_ < .14) & (P[..., 1] > 1.79) & (P[..., 1] < 1.96) & (B["head"] < .95)
            mixed &= (yellow > .175) & (light > .3)
            jaw = (np.abs(np.abs(P[..., 0]) - .075) < .022) & (P[..., 1] > 1.855) & (P[..., 1] < 1.91) & (P[..., 2] < .02)
            hair = np.where(jaw & (soft @ LIGHT > .3) & (yellow > .19), 0, hair)
        elif n == "zo_m":
            near = (np.abs(turn - ours) < .032) & (yellow > .19) & (yellow < .295) & (soft @ LIGHT > .27)
            throat = (P[..., 2] < cz) & (np.abs(P[..., 0]) < .10) & (P[..., 1] > 1.845)
            mixed |= (round_ < .15) & (throat | (P[..., 1] > 1.905) & (P[..., 0] < .115)) & (P[..., 1] < 1.97) & near
        skin = np.where((traced(m, heads.BARE[n]) | mixed) & (hair < .3), 1, skin)
        skin = np.where(traced(m, heads.CLOTHED[n]) & (B["head"] < .5), 0, skin)
    if kind == "fen":
        skin = np.where(B["tail"] > .3, 1, skin)
    if kind == "thoom":
        # Its darkest blotches looked like cloth.
        skin = np.where((B["head"] > .6) & (hair < .1), 1, skin)
    if n == "thoom_m":
        # The hood lying round his neck follows his head a little, and his linen shows in front. Wool stands further
        # off from the neck, is redder, or bluer. Linen is bluer than hide too, whose dark spots are the least blue of all.
        wide_ = np.stack([ndimage.gaussian_filter(im[..., i], 4) for i in range(3)], -1)
        r_, g_, b_ = (wide_[..., i] for i in range(3))
        off_ = np.hypot(P[..., 0] - .01, P[..., 2] - .005)
        low_ = (P[..., 1] < 1.195) & (P[..., 1] > .97) & (np.abs(P[..., 0]) < .22) & (P[..., 2] < .13)
        round_ = low_ & (P[..., 2] > -.085)
        cloth_ = round_ & ((off_ > .134) | (g_ < .745 * r_) | (b_ > .70 * g_) & ((off_ > .100) & (P[..., 2] > -.04) | (P[..., 1] < 1.165) & (off_ > .072)))
        cloth_ |= low_ & (P[..., 2] > .02) & (b_ > .80 * g_) | low_ & (P[..., 2] > .062)
        cloth_ |= low_ & ~round_ & (P[..., 1] < 1.125) & (P[..., 2] > -.17) & (b_ > .70 * g_) & (g_ < .90 * r_) & (wide_ @ LIGHT > .4)
        neck_ = round_ & ~cloth_ & (P[..., 1] > 1.0) & (off_ < .134) & (B["arm"] < .2)
        skin = np.where(cloth_, 0, np.where(neck_, 1, skin))
    skin = np.where(keep | ball | white, 0, skin)
    skin = tidy(skin.astype(np.float32), .9) * (1 - np.clip(hair, 0, 1)) * (1 - iris)
    skin = np.where(ball | white, 0, skin)
    fourth = None
    if beard.any():
        fourth = beard
    if kind == "thoom":
        on = (skin > .5).astype(np.float32)
        around = even(light, on, 34)
        spot = smooth(.10, .22, 1 - ndimage.gaussian_filter(light, 1.5) / np.maximum(around, .05)) * on
        spot *= smooth(.155, .135, ndimage.gaussian_filter(hue, 2)) + smooth(.2, .34, 1 - light / np.maximum(around, .05)) * (hue < .19)
        spot = np.clip(spot, 0, 1)
        blob = ndimage.binary_opening(spot > .4, iterations=4)
        blob = ndimage.binary_dilation(blob, iterations=5)
        off = on * ~blob
        clear = even(light, off, 9)
        clear = np.where(even(off, np.ones_like(off), 9) > .02, clear, even(light, off, 30))
        grain = light / np.maximum(even(light, on, 4), .03)
        plain = np.where(blob, clear * np.clip(grain, .9, 1.1), light)
        plain = np.where(on > 0, plain, light)
        edge = ndimage.gaussian_filter(blob.astype(np.float32), 2)
        plain = plain * edge + light * (1 - edge)
        middle = float(np.median(plain[skin > .9]))
        fourth = np.clip(plain / middle * .5, 0, 1)
    if kind == "fen":
        on = (skin > .5).astype(np.float32)
        # Each hair against its neighbours. The middle one of them, not their
        # average, so that the edges of the painted stripes do not count.
        flat = ndimage.median_filter(light, 7 if n == "fen_f" else 5)
        grain = light / np.maximum(flat, .03)
        fourth = np.clip(.5 + (grain - 1) * .8, .2, .8)
        middle = 1.0
    out = [hair, skin, iris] + ([fourth] if fourth is not None else [])
    out = np.clip(np.stack(out, -1), 0, 1)
    size = OUT.get(n, 1024)
    # Each channel by itself: Pillow would weigh three of them by the fourth.
    parts = [Image.fromarray((out[..., k] * 255 + .5).astype(np.uint8)) for k in range(out.shape[-1])]
    parts = [i.resize((size, size), Image.BOX) if size != FULL else i for i in parts]
    Image.merge("RGBA" if len(parts) == 4 else "RGB", parts).save(A / (n + "_look.png"), optimize=True)

    def mean(w):
        return [round(float(v), 4) for v in np.median(im[w], 0)] if w.sum() > 20 else [0, 0, 0]
    # Fur is told by its light: the dark of the stripes, the coat, the pale chin.
    seen = {"hair": mean(hair > .9), "skin": mean(skin > .9), "eyes": mean(iris > .8)}
    # How far from dark to bright the hair was painted. Black braids with brown
    # glints would come out spotted in any lighter colour, so theirs is calmed.
    if (hair > .9).sum() > 20:
        dark, bright = np.percentile(light[hair > .9], (10, 90))
        calm = round(float(min(1, .85 / np.log(bright / dark))), 2)
        if calm < .9:
            seen["even"] = calm
    if n in heads.BEARD:
        seen["beard"] = mean((hair > .9) & (beard > .9))
    if kind == "fen":
        l = light[(skin > .9)]
        seen["tones"] = [round(float(np.percentile(l, q)), 4) for q in (6, 50, 95)]
        seen["mark"] = mean((skin > .9) & (light < seen["tones"][0] * 1.1))
        seen["pale"] = mean((skin > .9) & (light > seen["tones"][2] * .95))
    if kind == "thoom":
        seen["shade"] = round(middle, 4)
        seen["mark"] = mean(blob & (skin > .9) & (spot > .8))
        seen["pale"] = mean((skin > .9) & (light > np.percentile(light[skin > .9], 92)))
    print(n, "hair %.1f%%, skin %.1f%%, iris %.2f%%" % tuple(100 * out[..., k].mean() for k in range(3)), seen, flush=True)
    return n, seen


if __name__ == "__main__":
    who = sys.argv[1:] or ALL
    path = A / "looks.json"
    known = json.loads(path.read_text()) if path.exists() else {}
    with ProcessPoolExecutor(4) as pool:
        known.update(dict(pool.map(make, who)))
    path.write_text(json.dumps({n: known[n] for n in ALL if n in known}, indent="\t") + "\n")
