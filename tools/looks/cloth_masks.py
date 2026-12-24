"""Where each painted outfit's cloths are, so that residents can wear them in colours of their own.

    python3 tools/looks/cloth_masks.py                 # all fourteen, into game/art/painted/folk
    python3 tools/looks/cloth_masks.py fen_f --look out.png    # only look: front and back, in false colours

Every painted figure is one picture for body and clothes. This writes folk/<body>_cloth.png: red
the outer cloth (cloak, shawl, sash, or the Frosk man's shirt), green the one under it (tunic, dress),
blue the third (breeches, or the Minou man's sash). The fourth channel is the hands. Leather, metal, thread, linen sleeves and skin are left
out, so they stay as painted. It also writes cloth.json, how each cloth is coloured in the painting.
game/art/painted_garb.gdshaderinc uses both, and game/garb.gd says who wears what.

The rules below are places on the resting figure in metres, seen from the front (x to the right of the
picture) or from any side, and colours in Lab. They were judged by eye. Needs numpy, Pillow, SciPy, OpenCV.
"""
import json, sys, tempfile
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import painted_masks as pm

FOLDER = HERE.parent.parent / "game/art/painted"
CACHE = Path(tempfile.gettempdir()) / "cloth_masks"
N = 1024
SMALL = 512          # as large as the residents' other pictures of where things are (folk_small.py)
BODIES = ["human_m", "human_f", "elf_m", "elf_f", "dwarf_m", "dwarf_f", "halfling_m", "halfling_f",
          "zo_m", "zo_f", "thoom_m", "thoom_f", "fen_m", "fen_f"]
GROUPS = {"head": ["Head", "Ear"], "hand": ["Hand", "Thumb", "Index", "Middle", "Ring", "Little"], "arm": ["Arm", "Elbow", "Roll"],
          "drape": ["Drape", "Cape"], "leg": ["Thigh", "Shin", "Boot"], "tail": ["Tail"], "sash": ["Sash"]}


def group(bone):
    for name, starts in GROUPS.items():
        if any(bone.startswith(s) for s in starts):
            return name


def lay(body):
    """What is known of every dot of the picture: whose bones carry it, where it is, which way it looks."""
    kept = CACHE / (body + ".npz")
    if kept.exists():
        with np.load(kept) as d:
            return {k: d[k] for k in d.files}
    uv, joints, weights, tris, bones, places = pm.load(FOLDER / (body + ".glb"))
    whose = [group(b) for b in bones]
    share = np.stack([(weights * np.array([w == g for w in whose])[joints]).sum(1) for g in GROUPS], 1)
    e = places[tris]
    flat = np.cross(e[:, 1] - e[:, 0], e[:, 2] - e[:, 0])
    normal = np.zeros_like(places)
    for k in range(3):
        np.add.at(normal, tris[:, k], flat)
    normal /= np.linalg.norm(normal, axis=1, keepdims=True) + 1e-12
    pm.SIZE = N
    out = pm.spread(uv, tris, np.concatenate([share + 0.0, places + 10, normal + 10], 1))
    known = out[..., 0] >= 0
    near = ndimage.distance_transform_edt(~known, return_distances=False, return_indices=True)
    out = out[near[0], near[1]]
    d = {g: out[..., i].astype(np.float32) for i, g in enumerate(GROUPS)}
    k = len(GROUPS)
    d.update(known=known, x=out[..., k] - 10, y=out[..., k + 1] - 10, z=out[..., k + 2] - 10, n=out[..., k + 3:] - 10)
    CACHE.mkdir(exist_ok=True)
    np.savez_compressed(kept, **d)
    return d


def step(low, high, x):
    """0 at low and 1 at high, smoothly. low may be the larger one."""
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


class Sheet:
    """One body's picture and places, with short words for the rules."""

    def __init__(self, body):
        self.body = body
        self.d = lay(body)
        self.rgb = np.asarray(Image.open(FOLDER / (body + "_color.jpg")).convert("RGB").resize((N, N), Image.LANCZOS))
        lab = cv2.cvtColor(cv2.medianBlur(self.rgb, 5).astype(np.float32) / 255, cv2.COLOR_RGB2LAB)
        self.L, self.a, self.b = lab[..., 0], lab[..., 1], lab[..., 2]
        self.C = np.hypot(self.a, self.b)
        # Colour over a wider patch, for telling cloth from cloth.
        wide = cv2.GaussianBlur(cv2.medianBlur(self.rgb, 9), (0, 0), 2.5).astype(np.float32) / 255
        lab = cv2.cvtColor(wide, cv2.COLOR_RGB2LAB)
        self.wl, self.wa, self.wb = lab[..., 0], lab[..., 1], lab[..., 2]
        self.x, self.y, self.z = -self.d["x"], self.d["y"], self.d["z"]
        # What lies well forward is the front, whichever way a fold in it looks.
        self.front = (self.d["n"][..., 2] < .25) & (self.z < .12) | (self.z < -.07)
        look = np.asarray(Image.open(FOLDER / (body + "_look.png")).convert("RGBA").resize((N, N)), np.float32) / 255
        self.flesh = np.maximum(look[..., 1], look[..., 0] * (self.d["head"] > .3))
        # Gold thread is brighter than the cloth round it. A fold in the sun is too, but it is wide.
        self.thread = step(18, 26, self.C) * step(28, 38, self.L) * step(4, 9, cv2.morphologyEx(self.L, cv2.MORPH_TOPHAT, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9))))

    def between(self, low, high, soft=.008):
        return step(low - soft, low + soft, self.y) * (1 - step(high - soft, high + soft, self.y))

    def box(self, x0, x1, y0, y1, side="front"):
        here = (self.x > x0) & (self.x < x1) & (self.y > y0) & (self.y < y1)
        if side == "front":
            here &= self.front
        elif side == "back":
            here &= ~self.front
        return ndimage.gaussian_filter(here.astype(np.float32), .7)

    def disc(self, x, y, r):
        return ((self.x - x) ** 2 + (self.y - y) ** 2 < r * r) & (self.d["n"][..., 2] < .5)

    def shape(self, points, side="front"):
        """Inside an outline drawn on the picture seen from the front, or from the back."""
        x = self.x if side == "front" else -self.x
        inside = np.zeros((N, N), bool)
        for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
            crosses = (ay > self.y) != (by > self.y)
            inside ^= crosses & (x < (bx - ax) * (self.y - ay) / ((by - ay) or 1e-9) + ax)
        inside &= self.front if side == "front" else ~self.front
        return ndimage.gaussian_filter(inside.astype(np.float32), .7)

    def leather(self, belt=None, *boxes):
        """The belt all round the body, and what hangs from it."""
        out = np.zeros((N, N), np.float32)
        if belt:
            out = self.box(-1, 1, *belt, "") * (1 - step(.3, .5, self.d["arm"])) * (1 - step(.4, .7, self.d["drape"]))
        for x0, x1, y0, y1, *side in boxes:
            # Cloth beside a pouch is paler or yellower than leather is.
            hide = step(29, 23, self.wb) * step(56, 47, self.wl)
            out = np.maximum(out, self.box(x0, x1, y0, y1, *side) * hide * (1 - step(.4, .7, self.d["drape"])))
        return out


def human_m(s):
    pin = s.disc(-.115, 1.488, .029)
    chest = s.shape([(-.115, 1.10), (-.095, 1.40), (-.05, 1.47), (-.05, 1.70), (.05, 1.70), (.04, 1.50), (.075, 1.36), (.10, 1.10)])
    green = np.maximum(step(7, 3.5, s.wa), (1 - chest) * (s.y > 1.22)) * s.between(1.13, 1.7) * (1 - step(.4, .6, s.d["arm"]) * (s.y < 1.2))
    cloak = np.maximum(green, step(.3, .6, s.d["drape"])) * (1 - pin)
    straps = s.leather((1.098, 1.170), (.065, .19, .945, 1.15))
    tunic = s.between(.78, 1.6) * (1 - cloak) * (1 - straps) * (1 - pin)
    hem = step(33, 40, s.wl)
    tunic = tunic * np.where((s.y < .98) & (s.y > .865), hem, 1) * np.where(s.y < .84, step(26, 32, s.wl), 1)
    legs = s.between(.47, 1.0) * (1 - tunic) * (s.d["leg"] > .3) * (1 - step(.3, .6, s.d["drape"])) * (1 - straps)
    return cloak * (1 - s.thread), tunic, legs


def human_f(s):
    pin = s.disc(-.086, 1.438, .035)
    chest = s.shape([(-.075, 1.06), (-.06, 1.42), (-.04, 1.60), (.05, 1.60), (.045, 1.45), (.07, 1.06)])
    blue = np.maximum(step(6, 3, s.wa) * (1 - step(48, 56, s.wl)), (1 - chest) * (s.y > 1.20)) * s.between(1.08, 1.56) * (1 - step(.4, .6, s.d["arm"]) * (s.y < 1.14))
    cloak = np.maximum(blue, step(.3, .6, s.d["drape"])) * (1 - pin)
    straps = s.leather((1.108, 1.160), (.065, .19, .945, 1.15))
    tunic = s.between(.76, 1.5) * (1 - cloak) * (1 - straps) * (1 - pin)
    hem = step(33, 41, s.wl)
    tunic = tunic * np.where((s.y < .98) & (s.y > .865), hem, 1) * np.where(s.y < .80, step(28, 34, s.wl), 1)
    legs = s.between(.45, 1.0) * (1 - tunic) * (s.d["leg"] > .3) * (1 - step(.3, .6, s.d["drape"])) * (1 - straps)
    return cloak * (1 - s.thread), tunic, legs


def elf_m(s):
    pin = s.disc(-.094, 1.550, .036)
    # Purple has more red in it than yellow. Leather and wool have not.
    knees = s.front & (np.abs(s.x) < .11) & (s.y < .95) & (s.d["leg"] > .5)
    purple = step(2.5, -1.5, s.wb - s.wa) * step(3, 6, s.wa) * (1 - knees) * s.between(.34, 1.66) * (1 - step(.4, .6, s.d["arm"]) * (s.y < 1.24))
    behind = (~s.front) * step(.90, .96, s.y) * (1 - step(.4, .6, s.d["arm"]) * (s.y < 1.24)) * (1 - step(.3, .6, s.d["leg"]) * (s.y < .95))
    neck = s.shape([(-.06, 1.68), (-.05, 1.56), (.0, 1.50), (.05, 1.56), (.06, 1.68)])
    chest = s.shape([(-.10, 1.46), (.0, 1.51), (.11, 1.47), (.13, 1.24), (.18, .80), (-.14, .80), (-.12, 1.24)])
    over = s.between(1.27, 1.66) * (1 - chest) * (1 - neck)
    cloak = np.maximum.reduce([purple * (1 - chest) * (1 - neck), over, behind, step(.3, .6, s.d["drape"])]) * (1 - pin)
    straps = s.leather((1.225, 1.262), (.055, .19, 1.02, 1.25)) * s.front * step(2.5, 5, s.wa)
    tunic = s.between(.83, 1.68) * (1 - cloak) * (1 - straps) * (1 - pin)
    legs = s.between(.49, .95) * (1 - tunic) * (s.d["leg"] > .3) * (1 - cloak) * (1 - straps)
    return cloak * (1 - s.thread), tunic, legs


def elf_f(s):
    pin = s.disc(-.103, 1.512, .029)
    orange = step(11, 16, s.wa) * s.between(.48, 1.62) * (1 - step(.4, .6, s.d["arm"]) * (s.y < 1.25))
    cloak = np.maximum(orange, step(.3, .6, s.d["drape"])) * (1 - pin)
    straps = s.leather((1.165, 1.215), (.06, .20, 1.01, 1.20)) * s.front * step(2.5, 5, s.wa)
    cloak = cloak * (1 - straps)
    tunic = s.between(.82, 1.6) * (1 - cloak) * (1 - straps) * (1 - pin)
    legs = s.between(.48, .95) * (1 - tunic) * (s.d["leg"] > .3) * (1 - cloak) * (1 - straps)
    return cloak, tunic, legs


def dwarf_m(s):
    pin = s.disc(-.128, 1.110, .039)
    chest = s.shape([(-.155, .80), (-.135, 1.08), (-.06, 1.24), (.08, 1.24), (.12, 1.08), (.165, .80)])
    green = np.maximum(step(8, 4.5, s.wa), (1 - chest) * (s.y > .90)) * s.between(.845, 1.24) * (1 - step(.4, .6, s.d["arm"]) * (s.y < .89))
    cloak = np.maximum(green, step(.3, .6, s.d["drape"])) * (1 - pin)
    straps = s.leather((.765, .875), (.085, .235, .585, .80), (-.05, .05, .74, .885), (.10, .27, .585, .79, "back"))
    tunic = s.between(.485, 1.2) * (1 - cloak) * (1 - straps) * (1 - pin) * (1 - step(.4, .7, s.d["head"]))
    hem = np.maximum(step(16, 23, s.wb), s.y > .53)
    legs = s.between(.345, .62) * (1 - tunic * hem) * (s.d["leg"] > .3) * (1 - cloak) * (1 - straps)
    return cloak * (1 - s.thread), tunic * hem, legs


def dwarf_f(s):
    pin = s.disc(-.083, 1.105, .027)
    red = step(9.5, 12.5, s.wb) * step(9, 13, s.wa)
    back = step(.3, .6, s.d["drape"])
    straps = s.leather((.798, .895), (.06, .20, .69, .82), (-.05, .06, .79, .90)) * (s.front | (np.abs(s.x) < .085))
    sleeves = step(.35, .6, s.d["arm"]) * s.between(.822, .945) * step(9, 12, s.wb)
    middle = (np.abs(s.x) < .115 + .02 * (s.y < .8)) & s.front & (s.y > .505) & (s.y < 1.07)
    tunic = np.maximum(np.where(middle, np.maximum(red, s.between(.52, .80)), 0) * (1 - back), sleeves) * (1 - straps) * (1 - pin)
    cloak = np.maximum(back, s.between(.33, 1.17) * (1 - tunic) * (1 - step(.3, .5, s.d["arm"] + s.d["hand"]) * (s.y < .95)) * np.where(s.y < .53, step(2, -1.5, s.wb - s.wa), 1)) * (1 - straps) * (1 - pin)
    legs = s.between(.345, .56) * (1 - tunic) * (1 - cloak) * (s.d["leg"] > .3)
    return cloak * (1 - s.thread), tunic, legs


def halfling_m(s):
    pin = s.disc(-.087, .851, .036)
    ochre = step(9, 13, s.wa) * step(18, 24, s.wb) * s.between(.64, .945) * (1 - step(.3, .6, s.flesh))
    cloak = np.maximum(ochre, step(.3, .6, s.d["drape"])) * (1 - pin)
    straps = s.leather((.515, .548), (.085, .20, .42, .54), (.06, .22, .42, .56, "back")) * step(3, 6, s.wa)
    linen = step(38, 46, s.wl) * step(.02, .05, s.y - .43)
    vest = s.between(.425, .86) * (1 - cloak) * (1 - straps) * (1 - pin) * (1 - linen) * (1 - step(.35, .6, s.d["arm"]))
    vest = vest * np.where(s.y < .475, step(9, 6, s.wa), 1)
    legs = s.between(.172, .50) * (1 - vest) * (s.d["leg"] > .3) * (1 - straps) * (1 - step(.3, .6, s.flesh))
    return cloak, vest, legs


def halfling_f(s):
    pin = s.disc(-.065, .806, .037)
    green = step(9, 5, s.wa) * s.between(.60, .865) * step(42, 36, s.wl) * (1 - step(.35, .6, s.d["arm"]) * (s.y < .625))
    cloak = np.maximum(green, step(.3, .6, s.d["drape"])) * (1 - pin)
    straps = s.leather((.560, .590), (.055, .15, .43, .585))
    linen = step(46, 54, s.wl) * (s.y > .5)
    bodice = s.between(.415, .84) * (1 - cloak) * (1 - straps) * (1 - pin) * (1 - linen) * (1 - step(.35, .6, s.d["arm"]))
    bodice = bodice * np.where(s.y < .455, step(10, 14, s.wa), 1)
    legs = s.between(.185, .48) * (1 - bodice) * (s.d["leg"] > .3) * (1 - straps) * (1 - step(.3, .6, s.flesh))
    # The leaves and berries stay as they were sewn.
    return cloak * (1 - step(17, 24, s.C) * step(26, 36, s.L)), bodice, legs


def zo_m(s):
    pin = s.disc(-.165, 1.795, .058)
    # The plaid goes over his right shoulder and across to his left hip, and hangs from the belt before and behind.
    plaid = np.maximum.reduce([
        s.shape([(-.24, 1.95), (-.12, 1.91), (-.07, 1.80), (.03, 1.63), (.12, 1.53), (.25, 1.47), (.27, 1.39), (.02, 1.39), (-.05, 1.46), (-.13, 1.58),
                 (-.17, 1.74), (-.24, 1.76), (-.42, 1.60), (-.42, 1.76), (-.34, 1.87)]),
        s.shape([(.02, 1.33), (.17, 1.33), (.17, 1.11), (.29, 1.08), (.29, .86), (.24, .79), (.12, .89), (.03, .95)]),
        s.shape([(.15, 1.95), (.33, 1.86), (.40, 1.72), (.38, 1.66), (.24, 1.78), (.23, 1.56), (.17, 1.40), (-.27, 1.40), (-.27, 1.50), (-.20, 1.57),
                 (-.06, 1.75), (.04, 1.86)], "back"),
        s.shape([(.05, 1.40), (.17, 1.40), (.22, 1.20), (.29, 1.02), (.29, .82), (.19, .84), (.06, 1.0)], "back")])
    straps = s.leather((1.330, 1.415), (.155, .32, 1.10, 1.36)) * (1 - s.shape([(.05, 1.42), (.17, 1.42), (.19, 1.30), (.05, 1.30)], "back"))
    plaid = plaid * (1 - straps) * (1 - pin)
    tunic = s.between(.975, 1.95) * (1 - plaid) * (1 - straps) * (1 - pin) * (1 - step(.4, .6, s.d["arm"]) * (s.y < 1.5))
    legs = s.between(.58, .985) * (1 - tunic) * (1 - plaid) * (s.d["leg"] > .3)
    return plaid, tunic, legs


def zo_f(s):
    pin = s.disc(-.145, 1.752, .058)
    linen = step(33, 42, s.wl) * step(15, 19, s.wb)
    before = s.shape([(-.45, 1.60), (-.26, 1.675), (-.15, 1.662), (.0, 1.652), (.10, 1.662), (.17, 1.695), (.25, 1.74), (.40, 1.74), (.40, 2.0), (-.45, 2.0)])
    shawl = np.where(s.front, before, s.between(1.60, 1.95) * (1 - linen * (s.y < 1.74)))
    straps = s.leather((1.335, 1.435), (.09, .26, 1.10, 1.36))
    tunic = s.between(1.10, 1.84) * (1 - shawl) * (1 - straps) * (1 - pin) * (1 - step(.4, .7, s.d["arm"]))
    kilt = s.between(.645, 1.17) * (1 - tunic) * (1 - step(.3, .5, np.maximum(s.d["arm"], s.d["hand"])))
    legs = s.between(.50, .70) * (1 - kilt)
    return np.maximum(shawl, kilt) * (1 - pin) * (1 - straps) * (1 - s.thread), tunic, legs


def thoom_m(s):
    hem = step(10, 6.5, s.wa) * step(17, 11, s.wb)
    shirt = np.where(s.front, s.between(.415, 1.17), s.between(.465, 1.17)) * np.where(s.y < .52, hem, 1)
    cord = np.maximum(s.box(-1, 1, .690, .765, "") * (1 - step(.3, .5, s.d["arm"])), s.leather(None, (-.125, .0, .44, .76)))
    shirt = shirt * (1 - cord * step(9, 13, s.wb)) * (1 - s.leather(None, (.095, .25, .45, .75), (-.25, -.10, .45, .72, "back")) * step(7, 11, s.wb))
    # The rolled edge of the hood is rope too.
    shirt = shirt * (1 - step(1.0, 1.06, s.y) * step(20, 26, s.b) * step(45, 55, s.L))
    legs = s.between(.195, .50) * (1 - shirt) * (s.d["leg"] > .3) * (1 - step(.3, .6, s.flesh)) * step(8, 14, s.wb)
    return shirt, np.zeros_like(shirt), legs


def thoom_f(s):
    pin = s.disc(.0, 1.115, .024)
    cape = np.maximum(step(.35, .6, s.d["drape"]) * (s.y > .95), s.between(1.035, 1.23) * (1 - ((np.abs(s.x) < .055 + (1.12 - s.y) * .6) & s.front & (s.y < 1.105)))) * (1 - pin)
    linen = step(36, 44, s.wl) * step(16, 20, s.wb)
    straps = s.leather((.895, .935), (-.125, -.015, .74, .89)) * step(3, 5.5, s.wa)
    dress = s.between(.385, 1.13) * (1 - cape) * (1 - straps) * (1 - linen) * (1 - pin) * (1 - step(.45, .7, s.d["arm"]))
    dress = dress * np.where(s.y < .50, step(10.5, 8, s.wb), 1)
    legs = s.between(.31, .52) * (1 - dress) * (s.d["leg"] > .3) * step(5, 7, s.wb)
    return cape * (1 - s.thread), dress * (1 - s.thread), legs


def fen_m(s):
    pin = s.disc(-.060, 1.535, .027)
    warm = step(8, 11, s.wa)
    fur = step(.3, .5, np.maximum(s.d["tail"], s.flesh))
    cape = s.between(1.30, 1.60) * warm * step(24, 30, s.wb) * (1 - fur) * (1 - step(.45, .7, s.d["arm"]) * (s.y < 1.40)) * (1 - pin)
    sash = np.maximum(s.box(-1, 1, 1.140, 1.262, "") * (1 - step(.4, .6, s.d["arm"])), s.box(.0, .17, .68, 1.2)) * step(13, 17, s.wa) * (1 - fur)
    tunic = s.between(.845, 1.60) * (1 - cape) * (1 - sash) * (1 - fur) * (1 - pin) * np.where(s.y < .93, step(4.8, 3, s.wa) * step(6, 3, s.wb), 1)
    return cape, tunic * (1 - s.thread), sash


def fen_f(s):
    fur = step(.3, .5, np.maximum(s.d["tail"], s.flesh))
    sash = np.maximum(s.box(-1, 1, 1.145, 1.262, "") * (1 - step(.4, .6, s.d["arm"])), s.shape([(-.02, 1.2), (.10, 1.2), (.14, .95), (.135, .77), (.06, .79), (.045, 1.0)])) * step(15, 9, s.wa) * (1 - fur)
    dress = s.between(.655, 1.55) * (1 - sash) * (1 - fur) * np.where(s.y < 1.0, step(8.5, 12.5, s.wa), 1)
    legs = s.between(.385, 1.02) * (1 - dress) * (1 - sash) * (s.d["arm"] + s.d["hand"] < .3) * step(11, 9, s.wa) * (1 - fur) * step(32, 28, s.wl)
    # Its roses and borders stay as they were sewn, but for the red in them.
    return dress * (1 - step(12, 7, s.a) * step(24, 34, s.L)) * (1 - s.thread * step(19, 14, s.a)), sash * (1 - s.thread), legs


# Varn's, who has a name for each: Agatha on one elbow, Gertrude down the other arm from the night on
# the east road, and Bernard on the hand he doesn't let you shake. Lines on the resting figure seen from
# the front, and how wide at their widest.
SCARS = {"zo_m": [
    ([(-.405, 1.475), (-.392, 1.445), (-.396, 1.415)], .0065), ([(-.378, 1.470), (-.370, 1.445)], .0055),
    ([(.300, 1.735), (.335, 1.640), (.352, 1.540), (.350, 1.470)], .0085), ([(.328, 1.745), (.364, 1.645), (.378, 1.545)], .0080),
    ([(.275, 1.700), (.306, 1.610), (.322, 1.520)], .0070), ([(.385, 1.120), (.402, 1.070), (.395, 1.020)], .0065)]}


def scars(s):
    """Red where the skin healed pale, green where it is dark and drawn in at the edge."""
    pale, dark = np.zeros((N, N)), np.zeros((N, N))
    bare = s.front & (s.d["arm"] + s.d["hand"] > .5)
    for line, wide in SCARS[s.body]:
        line = np.array(line)
        steps = np.linalg.norm(np.diff(line, axis=0), axis=1)
        whole, gone = steps.sum(), 0
        for a, b, step_ in zip(line, line[1:], steps):
            t = np.clip(((s.x - a[0]) * (b[0] - a[0]) + (s.y - a[1]) * (b[1] - a[1])) / step_ ** 2, 0, 1)
            far = np.hypot(s.x - a[0] - t * (b[0] - a[0]), s.y - a[1] - t * (b[1] - a[1]))
            at = (gone + t * step_) / whole
            # Thin at both ends, uneven between, with the mark of a stitch here and there.
            thick = wide * (.35 + .65 * np.sin(np.pi * np.clip(at, .04, .96)) ** .6) * (1 + .22 * np.sin(at * 41 + wide * 900))
            stitch = (np.abs((at * whole / .017) % 1 - .5) < .10) * (far < thick * 1.9)
            pale = np.maximum(pale, bare * np.maximum(step(thick * .62, thick * .34, far), stitch * .7))
            dark = np.maximum(dark, bare * step(thick * 1.1, thick * .7, far))
            gone += step_
    return np.stack([pale, dark * (1 - pale), np.zeros_like(pale)], 2)


def mottled(s, size, seed):
    """Unevenness that runs through the figure and not over its picture, so that no seam shows: -1 to 1."""
    grid = np.random.default_rng(seed).uniform(-1, 1, (24, 48, 24))
    out = 0
    for k, part in ((1, .65), (2.1, .35)):
        at = [np.mod(q / size * k + 7.3 * k, n) for q, n in ((s.x, 24), (s.y, 48), (s.z, 24))]
        out = out + part * ndimage.map_coordinates(grid, at, order=1, mode="grid-wrap")
    return out


# Who has not changed his shirt, and who has had his mended (garb.gd). Places on the Human man's figure; the child wears
# the same picture. Red: dirt. Green: a patch of another cloth. Blue: the thread that holds it.
SPILT = [(.004, 1.300, .058), (.012, 1.215, .062), (-.004, 1.040, .066), (.016, .945, .050)]     # one long one, from a chin to a lap
PATCHES = {"human_m": [(-.072, .905, .030, .034, 9, "front"), (.078, .610, .030, .038, -7, "front"), (.10, 1.30, .036, .032, 12, "back")],
           "zo_m": [(-.115, 1.085, .044, .050, 8, "front"), (.125, .720, .044, .056, -6, "front"), (-.120, .800, .040, .044, 11, "front"), (.02, 1.52, .052, .046, 14, "back"), (-.13, 1.02, .046, .044, -9, "back")]}


def stains(s):
    skin = step(.25, .6, s.flesh)
    fine, wide = mottled(s, .016, 5), mottled(s, .07, 6)
    out = np.zeros((N, N))
    # What went down his front ran together and dried. It is darkest at its edge.
    far = np.min([np.hypot(s.x - x, (s.y - y) * .72) / r for x, y, r in SPILT], 0) + .22 * fine + .30 * wide
    out = np.maximum(out, s.front * (s.d["arm"] < .4) * (.66 * step(1.08, .74, far) + .22 * np.exp(-((far - .92) / .11) ** 2)))
    hem = step(.93, .80, s.y + .03 * wide) * (s.d["leg"] < .6) * .55
    wiped = np.exp(-((np.abs(s.x) - .135) / .040) ** 2 - ((s.y - .985) / .080) ** 2) * .70
    cuffs = step(.45, .65, s.d["arm"]) * step(1.13, 1.03, s.y) * .80
    knees = np.exp(-((s.y - .555) / .065) ** 2) * s.front * .85
    mud = step(.34, .06, s.y + .09 * wide) * step(-.75, .15, fine) * .85
    neck = step(1.42, 1.53, s.y) * .45
    dull = .24 + .14 * wide
    cloth = np.clip(np.maximum.reduce([out, hem, wiped, cuffs, knees, mud, neck]) + dull, 0, 1)
    # Nothing on him shines: the gold thread and the brooch have gone brown.
    gold = np.maximum(step(16, 26, s.C) * step(24, 36, s.L) * (s.y > 1.12) * (np.maximum(step(.3, .6, s.d["drape"]), (s.y > 1.20) & (np.abs(s.x) > .055))), s.disc(-.115, 1.488, .034))
    cloth = np.maximum(cloth, ndimage.gaussian_filter(gold.astype(float), 1.2) * 1.0)
    hands = s.d["hand"] * (.34 + .30 * step(-.3, .5, fine + .5 * wide))
    return np.stack([cloth * (1 - skin) + hands * skin, out * 0, out * 0], 2)


def road(s):
    """The dust and mud of one road, every day, and where the shafts of a cart have rubbed."""
    fine, wide = mottled(s, .020, 5), mottled(s, .085, 6)
    mud = step(.62, .10, s.y + .13 * wide) * step(-.85, .20, fine) * .85
    hem = step(1.13, .95, s.y + .05 * wide) * (s.d["leg"] < .7) * step(-.7, .5, fine) * .50
    rubbed = np.exp(-((np.abs(s.x) - .175) / .035) ** 2 - ((s.y - 1.13) / .07) ** 2) * .55
    dull = .12 + .16 * step(-.4, .8, wide)
    skin = step(.25, .6, s.flesh)
    cloth = np.clip(np.maximum.reduce([mud, hem, rubbed]) + dull, 0, 1) * (1 - skin)
    hands = s.d["hand"] * (.22 + .25 * step(-.3, .5, fine)) * skin
    return np.stack([cloth + hands, cloth * 0, cloth * 0], 2)


def mends(s):
    patch, thread = np.zeros((N, N)), np.zeros((N, N))
    for x, y, w, h, lean, side in PATCHES[s.body]:
        a = np.radians(lean)
        u, v = (s.x if side == "front" else -s.x) - x, s.y - y
        u, v = u * np.cos(a) + v * np.sin(a), v * np.cos(a) - u * np.sin(a)
        here = (s.front if side == "front" else ~s.front) * (1 - step(.4, .7, s.d["hand"]))
        edge = np.maximum(np.abs(u) / w, np.abs(v) / h) + .04 * mottled(s, .02, 8)
        patch = np.maximum(patch, here * step(1.03, .97, edge))
        along = np.where(np.abs(u) / w > np.abs(v) / h, v, u)
        thread = np.maximum(thread, here * np.exp(-((edge - .94) / .055) ** 2) * (np.abs((along / .0085) % 1 - .5) < .22))
    return np.stack([patch * 0, patch, thread], 2)


WORN = {"human_m": {"stains": stains, "mends": mends}, "zo_m": {"stains": road, "mends": mends}}
RULES = {f.__name__: f for f in [human_m, human_f, elf_m, elf_f, dwarf_m, dwarf_f, halfling_m, halfling_f,
                                 zo_m, zo_f, thoom_m, thoom_f, fen_m, fen_f]}


def parts(s):
    out = np.stack(RULES[s.body](s), 2).astype(np.float32)
    out *= (1 - step(.25, .6, s.flesh))[..., None]
    total = out.sum(2, keepdims=True)
    out = np.where(total > 1, out / np.maximum(total, 1e-6), out)
    # A stray dot is noise, not cloth.
    return np.stack([ndimage.gaussian_filter(ndimage.median_filter(out[..., i], 5), .8) for i in range(3)], 2)


def seen(s, picture, front=True, high=700):
    """The figure flat on, from its picture alone."""
    k = s.d["known"] & ((s.d["n"][..., 2] < .1) if front else (s.d["n"][..., 2] > -.1))
    x, y, z, c = (s.x if front else -s.x)[k], s.y[k], s.z[k], picture[k]
    scale = high / (s.y.max() * 1.03)
    wide = int(1.0 * scale)
    u, v = (x * scale + wide / 2).astype(int), (high - y * scale).astype(int)
    order = np.argsort(-z if front else z)
    out = np.full((high + 4, wide + 4, 3), 40, np.uint8)
    for du in (0, 1):
        for dv in (0, 1):
            out[np.clip(v + dv, 0, high + 3)[order], np.clip(u + du, 0, wide + 3)[order]] = c[order]
    return out


def look(bodies, path):
    row = []
    for body in bodies:
        s = Sheet(body)
        m = parts(s)
        grey = (s.rgb @ np.array([.3, .59, .11]))[..., None] * 1.5
        tint = m @ np.array([[255, 60, 60], [60, 255, 60], [70, 110, 255]], np.float32)
        on = m.sum(2, keepdims=True)
        false = np.clip(grey * (1 - .55 * on) + tint * .55 * on * (.35 + grey / 160), 0, 255).astype(np.uint8)
        plain = np.clip(s.rgb * 1.5, 0, 255).astype(np.uint8)
        row += [seen(s, plain), seen(s, false), seen(s, plain, False), seen(s, false, False)]
    Image.fromarray(np.concatenate(row, 1)).save(path)


def main():
    words = sys.argv[1:]
    out = None
    if "--look" in words:
        at = words.index("--look")
        out = words[at + 1]
        del words[at:at + 2]
    bodies = words or BODIES
    if out:
        return look(bodies, out)
    facts = json.loads((FOLDER / "folk/cloth.json").read_text()) if (FOLDER / "folk/cloth.json").exists() else {}
    for body in bodies:
        s = Sheet(body)
        m = parts(s)
        # The fourth channel is the hands, for whoever has them in a dye vat all day.
        hands = ndimage.gaussian_filter(step(.45, .95, s.d["hand"]) * step(.25, .6, s.flesh), 2.0)
        sheet = np.concatenate([m, hands[..., None]], 2)
        image = Image.fromarray((np.clip(sheet, 0, 1) * 255).astype(np.uint8))
        image = Image.merge("RGBA", [b.resize((SMALL, SMALL), Image.BOX).point(lambda v: min(255, int(v / 17 + .5) * 17)) for b in image.split()])
        image.save(FOLDER / "folk" / (body + "_cloth.png"), optimize=True)
        if body in SCARS:
            image = Image.fromarray((np.clip(ndimage.gaussian_filter(scars(s), (.5, .5, 0)), 0, 1) * 255).astype(np.uint8))
            image.save(FOLDER / "folk" / (body + "_scars.png"), optimize=True)
        for name, how in WORN.get(body, {}).items():
            image = Image.fromarray((np.clip(ndimage.gaussian_filter(how(s), (.6, .6, 0)), 0, 1) * 255).astype(np.uint8))
            image.save(FOLDER / "folk" / (body + "_" + name + ".png"), optimize=True)
        # The middling colour of each cloth, in the picture's own space.
        facts[body] = [[round(float((s.rgb[..., k] / 255 * m[..., i]).sum() / max(m[..., i].sum(), 1)), 3) for k in range(3)] for i in range(3)]
        print(body, facts[body], ["%.0f%%" % (m[..., i].mean() * 100) for i in range(3)])
    (FOLDER / "folk/cloth.json").write_text("{\n" + ",\n".join('\t"%s": %s' % (b, json.dumps(facts[b])) for b in BODIES if b in facts) + "\n}\n")


if __name__ == "__main__":
    main()
