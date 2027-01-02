"""Does every beard lie whole on what is worn? python3 tools/looks/beard_worn.py <folder of beard_worn.gd> [bodies]

For every beard on everything worn over a chest, standing and with the head bent: how much of what would be seen of the beard alone is hidden by
cloth or steel, from the front, from three quarters and from the side, and how far it stands off what it lies on, in millimetres.
"""
import base64
import json
import sys
from pathlib import Path

import numba
import numpy as np

DOT = .0015          # metres
VIEWS = {"front": 0, "left": 40, "right": -40, "side": 85, "far": -85}
# What is worn goes by what comes furthest out, as beard.gd over() has it, and here is all that is of that kind.
SHIRTS, THICK = ("fine_shirt", "quilted_coat"), ("flax", "leather_chest")
KINDS = {"Skin": ["+"], "Shirt": ["+" + s for s in SHIRTS + THICK], "Mail": ["+mail_chest"], "Plate": ["+plate_chest", "+requited_chest"],
         "Tabard": ["sun_tabard+" + s for s in THICK + ("mail_chest", "plate_chest", "requited_chest")],
         "TabardIn": ["sun_tabard+" + s for s in SHIRTS + ("",)],
         "Cloak": [c + "+" + s for c in ("fern", "ember", "dusk", "nells_coat") for s in ("flax", "mail_chest", "plate_chest")]}
get = lambda s, kind, wide: np.frombuffer(base64.b64decode(s), kind).reshape(-1, wide) if s else None


class Piece:
    """One mesh as the game made it."""
    def __init__(self, d):
        self.at, self.way, self.tris = get(d["at"], "<f4", 3).astype(float), get(d["way"], "<f4", 3).astype(float), get(d["tris"], "<i4", 3).astype(int)
        n = len(self.at)
        self.bones, self.weights = get(d["bones"], "<i4", 1).reshape(n, -1), get(d["weights"], "<f4", 1).reshape(n, -1).astype(float)
        self.uv2, self.colour = get(d["uv2"], "<f4", 2), get(d["colour"], "<f4", 4)
        self.shapes = {k: get(v, "<f4", 3).astype(float) - (self.at if d["whole"] else 0) for k, v in d["shapes"].items()}

    def turned(self, hung):
        """What its bones do to each corner: 3 x 3 and a step."""
        m = get(hung["moves"], "<f4", 12).astype(float).reshape(-1, 4, 3)
        return np.einsum("nk,nkij->nij", self.weights, m[self.bones])

    def placed(self, hung, more=0.):
        """Where it is on the figure. more: a step for each corner, as a shape of its own."""
        p = self.at + sum((w * self.shapes[k] for k, w in hung["shapes"].items() if w and k in self.shapes), np.zeros(3)) + more
        if hung["deep"] or hung["tuck"]:
            # painted_worn.gdshader
            deep, tuck = hung["deep"], hung["tuck"]
            into = np.maximum(max(deep, 0) * np.mod(self.uv2[:, 0], 2), np.maximum(-deep * (self.colour[:, 0] if self.colour is not None else 0), tuck * np.mod(self.uv2[:, 1], 2)))
            p = p - self.way * into[:, None]
        m = self.turned(hung)
        return np.einsum("ni,nij->nj", p, m[:, :3]) + m[:, 3]


@numba.njit(cache=True)
def drawn(p, near, far):
    """Triangles on a sheet of dots: the nearest and the furthest z on each."""
    h, w = near.shape
    for t in range(len(p)):
        ax, ay, bx, by, cx, cy = p[t, 0, 0], p[t, 0, 1], p[t, 1, 0], p[t, 1, 1], p[t, 2, 0], p[t, 2, 1]
        d = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
        if abs(d) < 1e-9:
            continue
        for y in range(max(int(min(ay, by, cy)), 0), min(int(max(ay, by, cy)) + 2, h)):
            for x in range(max(int(min(ax, bx, cx)), 0), min(int(max(ax, bx, cx)) + 2, w)):
                qx, qy = x + .5 - ax, y + .5 - ay
                b, c = (qx * (cy - ay) - (cx - ax) * qy) / d, ((bx - ax) * qy - qx * (by - ay)) / d
                if b >= 0 and c >= 0 and b + c <= 1:
                    z = p[t, 0, 2] * (1 - b - c) + p[t, 1, 2] * b + p[t, 2, 2] * c
                    near[y, x] = min(near[y, x], z)
                    far[y, x] = max(far[y, x], z)


def seen(parts, box, turn):
    """The nearest and furthest of some triangles from one side, on a sheet round box (the middle and half its size)."""
    a = np.radians(turn)
    mid, half = box
    n = int(2 * half / DOT)
    near, far = np.full((n, n), 9.), np.full((n, n), -9.)
    for p, t in parts:
        q = p - mid
        q = np.stack([q[:, 0] * np.cos(a) + q[:, 2] * np.sin(a), q[:, 1], q[:, 2] * np.cos(a) - q[:, 0] * np.sin(a)], 1)
        q[:, :2] = (q[:, :2] + half) / DOT
        drawn(q[t], near, far)
    return near, far


def measure(beard, cloth, below):
    """Of the beard seen alone, how much is hidden from each side (%), and how far its back is off the cloth in front, below the chin."""
    lo, hi = beard[0].min(0), beard[0].max(0)
    box = (lo + hi) / 2, (hi - lo).max() / 2 + .02
    out = {}
    for name, turn in VIEWS.items():
        b, back = seen([beard], box, turn)
        c, _ = seen(cloth, box, turn)
        own = b < 9
        out[name] = ((c < b - .0005) & own).sum() / own.sum() * 100
        if name == "front":
            y = (np.arange(len(b)) + .5) * DOT - box[1] + box[0][1]
            low = own & (y < below)[:, None] & (c < 9)
            gap = (c - back)[low] * 1000
            out["off"] = np.percentile(gap, [5, 50, 95]) if low.any() else np.full(3, np.nan)
    return out


def read(folder, body):
    """The pieces, and the ways they were seen in, with all the cloth where it was then and how low the face comes."""
    d = json.loads((Path(folder) / (body + ".json")).read_text())
    made = {k: Piece(v) for k, v in d["made"].items()}
    for w in d["seen"]:
        w["solid"] = [(made[c["made"]].placed(c), made[c["made"]].tris) for c in w["cloth"] if c["name"] != "Face"]
        w["low"] = min(made[c["made"]].placed(c)[:, 1].min() for c in w["cloth"] if c["name"] == "Face")
    return made, d["seen"]


if __name__ == "__main__":
    for body in sys.argv[2:] or sorted(p.stem for p in Path(sys.argv[1]).glob("*.json")):
        made, ways = read(sys.argv[1], body)
        print(body, " hidden in % from the", " ".join(VIEWS), "| mm off what it lies on: least, middle, most", flush=True)
        for w in ways:
            for style, hung in w["beards"].items():
                b = made["beard" + style]
                got = measure((b.placed(hung), b.tris), w["solid"], w["low"] + .02)
                print("%-30s %-5s %3s  " % (w["on"], "bent" if w["bent"] else "", style), " ".join("%5.1f" % got[v] for v in VIEWS), " | ", " ".join("%5.0f" % g for g in got["off"]), flush=True)
