"""The bare anatomy of a new head: MakeHuman's CC0 base shape and targets (see docs/art/looks/faces).

Everything is y up, facing +z, as MakeHuman has it. face_build.py turns it round for the game.

    MAKEHUMAN=<folder> python3 tools/looks/face_shape.py     # downloads the inputs and checks them

The inputs are listed with their checksums in face_sources.json, from the commit tools/makehuman.py pins.
"""
import hashlib
import json
import os
import urllib.request
from functools import lru_cache
from pathlib import Path

import numpy as np

DATA = Path(os.environ.get("MAKEHUMAN", "makehuman/data"))
CUT = 4.6      # how far down the chest the piece begins, in MakeHuman's decimetres


@lru_cache(None)
def base():
    """Vertices, texture corners and the quads of the skin, with the texture corners of each."""
    v, t, f, ft, g = [], [], [], [], None
    groups = {}
    for line in open(DATA / "3dobjs/base.obj"):
        k = line.split()
        if not k:
            continue
        if k[0] == "v":
            v.append([float(a) for a in k[1:4]])
        elif k[0] == "vt":
            t.append([float(a) for a in k[1:3]])
        elif k[0] == "g":
            g = k[1]
        elif k[0] == "f":
            c = [a.split("/") for a in k[1:]]
            groups.setdefault(g, []).append(([int(a[0]) - 1 for a in c], [int(a[1]) - 1 for a in c]))
    return np.array(v), np.array(t), groups


@lru_cache(None)
def target(name):
    """One shape target as (which vertices, how far each moves)."""
    rows = [l.split() for l in open(DATA / "targets" / (name + ".target")) if l.strip() and l[0] != "#"]
    if not rows:
        return np.zeros(0, int), np.zeros((0, 3))
    a = np.array(rows, float)
    return a[:, 0].astype(int), a[:, 1:4]


def add(v, name, weight):
    i, d = target(name)
    v[i] += d * weight


def mix(value, low, mid, high):
    return {low: max(0, 1 - 2 * value), mid: 1 - abs(2 * value - 1), high: max(0, 2 * value - 1)}


def compose(man):
    """All of MakeHuman's vertices for one man, in decimetres."""
    v = base()[0].copy()
    sex = man.get("sex", "male")
    child = man.get("child", 0)         # 1 is ten years old
    baby = child * man.get("baby", 0)   # how far back from there towards one year: .25 is about seven
    for age, wa in (("baby", baby), ("child", child - baby), ("young", (1 - man.get("age", 0)) * (1 - child)), ("old", man.get("age", 0) * (1 - child))):
        if wa <= 0:
            continue
        for people, w in man["people"].items():
            add(v, f"macrodetails/{people}-{sex}-{age}", w * wa)
        for m, wm in mix(man.get("muscle", .6), "minmuscle", "averagemuscle", "maxmuscle").items():
            for h, wh in mix(man.get("weight", .5), "minweight", "averageweight", "maxweight").items():
                if wm * wh > 0:
                    add(v, f"macrodetails/universal-{sex}-{age}-{m}-{h}", wa * wm * wh)
    for name, w in man.get("shape", {}).items():
        for n in ([name.replace("{}", s) for s in ("l", "r")] if "{}" in name else [name]):
            add(v, n, w)
    for name, w in man.get("mood", {}).items():
        for n in ([name.replace("{}", s) for s in ("left", "right")] if "{}" in name else [name]):
            for people, wp in man["people"].items():
                add(v, f"expression/units/{people}/{n}", w * wp)
    return v


NEUTRAL = {"people": {"caucasian": 1 / 3, "asian": 1 / 3, "african": 1 / 3}}


@lru_cache(None)
def quads():
    """The skin of head, neck and upper chest: faces and their MakeHuman texture corners."""
    v, t, groups = base()
    keep = [(f, c) for f, c in groups["body"] if min(v[i][1] for i in f) > CUT and max(abs(v[i][0]) for i in f) < 2.1]
    # The inside of the mouth has a patch of its own at the bottom right of MakeHuman's layout.
    keep = [(f, c) for f, c in keep if not (np.mean([t[i][0] for i in c]) > .74 and np.mean([t[i][1] for i in c]) < .14)]
    return np.array([f for f, _ in keep]), np.array([c for _, c in keep])


COMMIT = "a8bc2d54ff0ac92e78ff71431b1023eda42bf482"
LIST = Path(__file__).with_name("face_sources.json")


def fetch():
    """Every file the three men need, by checksum."""
    for name, digest in json.loads(LIST.read_text()).items():
        path = DATA / name
        if not path.exists():
            path.parent.mkdir(parents=True, exist_ok=True)
            with urllib.request.urlopen(f"https://raw.githubusercontent.com/makehumancommunity/makehuman/{COMMIT}/makehuman/data/{name}") as reply:
                path.write_bytes(reply.read())
        if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            raise ValueError(name + " does not match its checksum")
    print("%d files checked" % len(json.loads(LIST.read_text())))


if __name__ == "__main__":
    fetch()
