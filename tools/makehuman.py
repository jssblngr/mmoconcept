"""Pinned CC0 MakeHuman inputs for the character generator.

Run with plain Python 3 to download and verify the inputs into a cache folder
outside the repository:

    python3 tools/makehuman.py /tmp/makehuman

tools/characters.py imports this module inside Blender to read them. Every
file comes from one commit of makehumancommunity/makehuman. The base mesh,
targets, skeleton and weights are all CC0 1.0 (see docs/traveler.md). Nothing
here is copied into game/.
"""

import hashlib
import json
import sys
import urllib.request
from pathlib import Path

COMMIT = "a8bc2d54ff0ac92e78ff71431b1023eda42bf482"
URL = f"https://raw.githubusercontent.com/makehumancommunity/makehuman/{COMMIT}/makehuman/"

# Body recipes. Values follow MakeHuman's sliders, 0..1 with 0.5 average.
# Ancestry stays an even mix so complexion is a colour slot, not a mesh.
BODIES = {
    "dwarf_m": {"gender": 1., "muscle": .91, "weight": .5, "height": .5,
                "proportions": .5, "cup": .5, "firmness": .5},
    "dwarf_f": {"gender": 0., "muscle": .81, "weight": .5, "height": .5,
                "proportions": .5, "cup": .58, "firmness": .6},
    "human": {"gender": 1.0, "muscle": 0.64, "weight": 0.46, "height": 0.56,
              "proportions": 0.78, "cup": 0.5, "firmness": 0.5},
    "elf": {"gender": 0.0, "muscle": 0.54, "weight": 0.38, "height": 0.72,
            "proportions": 0.9, "cup": 0.56, "firmness": 0.62},
    # Halflings: sturdy and well fed. tools/bodies.py shortens the limbs and
    # trunk afterwards, so these only set the build.
    "halfling_m": {"gender": 1.0, "muscle": 0.6, "weight": 0.62, "height": 0.5,
                   "proportions": 0.62, "cup": 0.5, "firmness": 0.5},
    "halfling_f": {"gender": 0.0, "muscle": 0.5, "weight": 0.6, "height": 0.5,
                   "proportions": 0.8, "cup": 0.58, "firmness": 0.6},
    # The male elf of the fine-detail trial (tools/fine.py): tall, lean and
    # narrow, after docs/art/concepts/characters/elf-male.png.
    "elf_m": {"gender": 1.0, "muscle": 0.56, "weight": 0.36, "height": 0.8,
              "proportions": 0.9, "cup": 0.5, "firmness": 0.5},
}
# Local refinements on top of the macro shape, as target: weight.
def both(stem, w):
    return {stem.format(side): w for side in "lr"}


# Local refinements on top of the macro shape, as target: weight. The human
# gets a firmer jaw, cheekbones and a lower brow. The elf gets an oval face,
# finer nose and chin, fuller lips, larger eyes and a long neck. Both have
# slightly larger eyes, part of the stylised MMO head the creator asked for.
DETAILS = {
    "dwarf_m": {"head/head-square.target": .68, "chin/chin-prominent-incr.target": .42,
                "nose/nose-hump-incr.target": .35, "eyebrows/eyebrows-trans-down.target": .32,
                **both("cheek/{}-cheek-bones-incr.target", .46), **both("eyes/{}-eye-scale-incr.target", .17)},
    "dwarf_f": {"head/head-square.target": .22, "head/head-age-decr.target": .15,
                "mouth/mouth-upperlip-volume-incr.target": .33, "mouth/mouth-cupidsbow-incr.target": .22,
                "eyebrows/eyebrows-angle-up.target": .19, "chin/chin-prominent-incr.target": .15,
                **both("cheek/{}-cheek-bones-incr.target", .55), **both("eyes/{}-eye-scale-incr.target", .32)},
    "human": {"head/head-square.target": .25, "chin/chin-prominent-incr.target": .3,
              "nose/nose-hump-incr.target": .2, "eyebrows/eyebrows-trans-down.target": .2,
              **both("cheek/{}-cheek-bones-incr.target", .3), **both("eyes/{}-eye-scale-incr.target", .15)},
    "elf": {"buttocks/buttocks-volume-decr.target": .45, "head/head-oval.target": .5,
            "head/head-invertedtriangular.target": .25, "head/head-age-decr.target": .25,
            "chin/chin-width-decr.target": .5, "chin/chin-prominent-decr.target": .2,
            "nose/nose-scale-horiz-decr.target": .35, "nose/nose-point-width-decr.target": .4,
            "nose/nose-nostrils-width-decr.target": .3, "nose/nose-scale-vert-decr.target": .15,
            "nose/nose-hump-decr.target": .4, "mouth/mouth-upperlip-volume-incr.target": .25,
            "mouth/mouth-lowerlip-volume-incr.target": .3, "mouth/mouth-scale-horiz-decr.target": .15,
            "mouth/mouth-cupidsbow-incr.target": .3, "eyebrows/eyebrows-angle-up.target": .3,
            "eyebrows/eyebrows-trans-up.target": .2, "neck/neck-scale-horiz-decr.target": .3,
            "neck/neck-scale-vert-incr.target": .2,
            **both("cheek/{}-cheek-bones-incr.target", .3), **both("eyes/{}-eye-scale-incr.target", .3)},
    # Halflings have round, open faces: full cheeks, a short upturned nose,
    # large eyes and the corners of the mouth turned up. He has a broad jaw,
    # a wide nose and a lower brow; she has a finer chin and fuller lips.
    "halfling_m": {"head/head-round.target": .5, "head/head-fat-incr.target": .25,
                   "head/head-square.target": .2, "nose/nose-scale-vert-decr.target": .3,
                   "nose/nose-point-up.target": .35, "nose/nose-scale-horiz-incr.target": .4,
                   "nose/nose-nostrils-width-incr.target": .3, "mouth/mouth-angles-up.target": .7,
                   "mouth/mouth-scale-horiz-incr.target": .25, "mouth/mouth-lowerlip-volume-incr.target": .2,
                   "chin/chin-width-incr.target": .35, "chin/chin-prominent-incr.target": .25,
                   "chin/chin-bones-incr.target": .3, "eyebrows/eyebrows-trans-down.target": .25,
                   "stomach/stomach-tone-decr.target": .5,
                   **both("cheek/{}-cheek-volume-incr.target", .45), **both("cheek/{}-cheek-bones-incr.target", .2),
                   **both("eyes/{}-eye-scale-incr.target", .3)},
    # A long, lean face: high cheekbones over hollow cheeks, a long straight
    # nose, a firm narrow chin, level brows set low and eyes lifted at the
    # outer corner.
    "elf_m": {"head/head-oval.target": .2, "head/head-diamond.target": .45, "head/head-rectangular.target": .3,
              "head/head-invertedtriangular.target": .2, "nose/nose-scale-horiz-decr.target": .3,
              "head/head-fat-decr.target": .35, "forehead/forehead-temple-decr.target": .4,
              "head/head-scale-vert-incr.target": .25, "mouth/mouth-scale-horiz-incr.target": .15,
              "chin/chin-prominent-incr.target": .25, "chin/chin-height-incr.target": .2,
              "chin/chin-bones-incr.target": .4, "chin/chin-jaw-drop-incr.target": .3,
              "nose/nose-scale-vert-incr.target": .3,
              "nose/nose-point-width-decr.target": .5, "nose/nose-nostrils-width-decr.target": .25,
              "nose/nose-hump-decr.target": .15, "nose/nose-width1-decr.target": .3,
              "mouth/mouth-angles-down.target": .15, "mouth/mouth-cupidsbow-incr.target": .2,
              "eyebrows/eyebrows-trans-down.target": .7, "eyebrows/eyebrows-angle-down.target": .25,
              "neck/neck-scale-vert-incr.target": .35, "neck/neck-scale-horiz-decr.target": .35,
              **both("cheek/{}-cheek-bones-incr.target", .6), **both("cheek/{}-cheek-inner-decr.target", .5),
              **both("cheek/{}-cheek-volume-decr.target", .6), **both("eyes/{}-eye-corner2-up.target", .3),
              **both("eyes/{}-eye-height2-decr.target", .85), **both("eyes/{}-eye-scale-incr.target", .12)},
    "halfling_f": {"head/head-round.target": .5, "head/head-age-decr.target": .3,
                   "nose/nose-scale-vert-decr.target": .5, "nose/nose-point-up.target": .55,
                   "nose/nose-point-width-decr.target": .2, "nose/nose-hump-decr.target": .4,
                   "mouth/mouth-angles-up.target": .7, "mouth/mouth-upperlip-volume-incr.target": .25,
                   "mouth/mouth-lowerlip-volume-incr.target": .3, "mouth/mouth-cupidsbow-incr.target": .3,
                   "chin/chin-height-decr.target": .2, "chin/chin-width-decr.target": .3,
                   "hip/hip-scale-horiz-incr.target": .25,
                   **both("cheek/{}-cheek-volume-incr.target", .45), **both("eyes/{}-eye-scale-incr.target", .5)},
}
# The bodies under the clothes (tools/looks/under_fit.py): only how muscular and how heavy, as each people is painted. The
# paintings give the rest.
UNDER = {k: {"gender": g, "muscle": m, "weight": w, "height": .5, "proportions": .5, "cup": c, "firmness": f} for k, (g, m, w, c, f) in {
    "human_m": (1., .78, .50, .5, .5), "human_f": (0., .60, .45, .5, .6), "elf_m": (1., .80, .42, .5, .5), "elf_f": (0., .66, .42, .5, .6),
    "dwarf_m": (1., 1., .78, .5, .5), "dwarf_f": (0., .82, .72, .5, .6), "halfling_m": (1., .62, .72, .5, .5),
    "halfling_f": (0., .52, .66, .5, .6), "zo_m": (1., 1., .60, .5, .5), "zo_f": (0., .95, .54, .5, .6),
    "fen_m": (1., .80, .42, .5, .5), "fen_f": (0., .66, .42, .5, .6), "thoom_m": (1., .70, .72, .5, .5), "thoom_f": (0., .55, .42, .5, .6)}.items()}
UNDER_DETAILS = {}
EARS = ["ears/l-ear-shape-pointed.target", "ears/r-ear-shape-pointed.target",
        "ears/l-ear-rot-backward.target", "ears/r-ear-rot-backward.target"]
# Ear targets by body, as stem: weight. The pointed target also marks which
# vertices are ear. The elf keeps the list above (tools/bodies.py).
EAR_SHAPES = {
    "halfling_m": {"ears/{}-ear-shape-pointed.target": .75, "ears/{}-ear-scale-incr.target": .5,
                   "ears/{}-ear-wing-incr.target": .35},
    "halfling_f": {"ears/{}-ear-shape-pointed.target": .7, "ears/{}-ear-scale-incr.target": .35,
                   "ears/{}-ear-wing-incr.target": .3},
    "elf_m": {"ears/{}-ear-shape-pointed.target": 1.0, "ears/{}-ear-rot-backward.target": .55},
}


def levels(value, low, mid, high):
    """MakeHuman's three-point interpolation. Returns {name: weight}."""
    if value < 0.5:
        out = {low: 1 - 2 * value, mid: 2 * value}
    else:
        out = {mid: 2 - 2 * value, high: 2 * value - 1}
    return {k: v for k, v in out.items() if v > 1e-6}


def macro_targets(body):
    """Weighted target files for one body recipe, as MakeHuman composes them."""
    sexes = {k: v for k, v in {"female": 1 - body["gender"], "male": body["gender"]}.items() if v > 1e-6}
    muscle = levels(body["muscle"], "minmuscle", "averagemuscle", "maxmuscle")
    weight = levels(body["weight"], "minweight", "averageweight", "maxweight")
    out = {}

    def add(path, w):
        if w > 1e-6:
            out["data/targets/" + path] = out.get("data/targets/" + path, 0) + w

    for sex, ws in sexes.items():
        for race in ("african", "asian", "caucasian"):
            add(f"macrodetails/{race}-{sex}-young.target", ws / 3)
        for m, wm in muscle.items():
            for g, wg in weight.items():
                w = ws * wm * wg
                stem = f"{sex}-young-{m}-{g}"
                add(f"macrodetails/universal-{stem}.target", w)
                h = body["height"]
                add(f"macrodetails/height/{stem}-{'max' if h > .5 else 'min'}height.target",
                    w * abs(2 * h - 1))
                p = body["proportions"]
                add(f"macrodetails/proportions/{stem}-{'ideal' if p > .5 else 'uncommon'}proportions.target",
                    w * abs(2 * p - 1))
                for cup, wc in levels(body["cup"], "mincup", "averagecup", "maxcup").items():
                    for firm, wf in levels(body["firmness"], "minfirmness", "averagefirmness", "maxfirmness").items():
                        # The average cup and firmness is the base mesh itself.
                        if (cup, firm) != ("averagecup", "averagefirmness"):
                            add(f"breast/{stem}-{cup}-{firm}.target", w * wc * wf)
    return out


FILES = ["data/3dobjs/base.obj", "data/rigs/default.mhskel", "data/rigs/default_weights.mhw"]
FILES += ["data/targets/" + e for e in EARS]
FILES += ["data/targets/" + d for body in DETAILS.values() for d in body if "data/targets/" + d not in FILES]
FILES += [f for f in ("data/targets/" + stem.format(side) for shapes in EAR_SHAPES.values()
                      for stem in shapes for side in "lr") if f not in FILES]
FILES = list(dict.fromkeys(FILES))
for recipe in [*BODIES.values(), *UNDER.values()]:
    FILES += [f for f in macro_targets(recipe) if f not in FILES]

# SHA-256 of every pinned input, checked on download and on every build.
MANIFEST = json.loads((Path(__file__).with_name("makehuman.json")).read_text()) \
    if Path(__file__).with_name("makehuman.json").exists() else {}


def fetch(cache, record=False):
    cache = Path(cache)
    for name in FILES:
        path = cache / name
        if not path.exists():
            path.parent.mkdir(parents=True, exist_ok=True)
            with urllib.request.urlopen(URL + name) as reply:
                path.write_bytes(reply.read())
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        if record:
            MANIFEST[name] = digest
        elif MANIFEST.get(name) != digest:
            raise ValueError(f"{name} does not match its pinned SHA-256")
    if record:
        Path(__file__).with_name("makehuman.json").write_text(json.dumps(MANIFEST, indent=1, sort_keys=True) + "\n")
    return cache


def verify(cache):
    cache = Path(cache)
    for name in FILES:
        if hashlib.sha256((cache / name).read_bytes()).hexdigest() != MANIFEST.get(name):
            raise ValueError(f"{name} is missing or differs from its pinned SHA-256. Run tools/makehuman.py")
    return cache


def read_obj(path):
    """Vertices, UVs and faces with their group. MakeHuman units are decimetres, +Y up, +Z forward."""
    verts, uvs, faces = [], [], []
    group = None
    for line in Path(path).read_text().splitlines():
        if line.startswith("v "):
            verts.append(tuple(map(float, line.split()[1:4])))
        elif line.startswith("vt "):
            uvs.append(tuple(map(float, line.split()[1:3])))
        elif line.startswith("g "):
            group = line.split()[1]
        elif line.startswith("f "):
            ids = [k.split("/") for k in line.split()[1:]]
            faces.append((group, [int(k[0]) - 1 for k in ids], [int(k[1]) - 1 for k in ids]))
    return verts, uvs, faces


def read_target(path):
    out = []
    for line in Path(path).read_text().splitlines():
        if line and not line.startswith("#"):
            i, x, y, z = line.split()
            out.append((int(i), float(x), float(y), float(z)))
    return out


if __name__ == "__main__":
    fetch(sys.argv[1] if len(sys.argv) > 1 else "/tmp/makehuman", "--record" in sys.argv)
    print(f"{len(FILES)} pinned MakeHuman inputs verified")
