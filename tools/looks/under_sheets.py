"""The creator's painted body sheets (docs/art/concepts/bodies), measured: the outline of each figure from the front and
the back, row by row, and where its joints are. under.py fits the bodies to these and lays the paint on them."""
from pathlib import Path

import cv2
import numpy as np
from scipy import ndimage

SHEETS = Path(__file__).resolve().parents[2] / "docs/art/concepts/bodies"
# Rows of the flat sheets, read by eye. pit: the hollow of the throat. The heights go by the first sheets: top is where their
# hair would end.
MARKS = {
    "human_m": dict(top=85, chin=299, pit=373, shoulder=395, waist=755, crotch=933, hem=1059, knee=1165, ankle=1507, sole=1592, elbow=640, wrist=859),
    "human_f": dict(top=133, chin=339, pit=408, shoulder=421, waist=763, crotch=915, hem=1016, knee=1168, ankle=1520, sole=1600, elbow=640, wrist=848),
    "elf_m": dict(top=97, chin=291, pit=372, shoulder=385, waist=740, crotch=939, hem=1034, knee=1178, ankle=1528, sole=1625, elbow=642, wrist=849),
    "elf_f": dict(top=99, chin=284, pit=354, shoulder=370, waist=744, crotch=904, hem=990, knee=1176, ankle=1525, sole=1626, elbow=620, wrist=832),
    "dwarf_m": dict(top=71, chin=328, pit=372, shoulder=376, waist=819, crotch=1034, hem=1111, knee=1189, ankle=1494, sole=1626, elbow=677, wrist=879),
    "dwarf_f": dict(top=102, chin=359, pit=408, shoulder=416, waist=809, crotch=997, hem=1090, knee=1199, ankle=1494, sole=1616, elbow=700, wrist=902),
    "halfling_m": dict(top=72, chin=370, pit=419, shoulder=445, waist=884, crotch=1062, hem=1134, knee=1204, ankle=1525, sole=1619, elbow=739, wrist=946),
    "halfling_f": dict(top=85, chin=385, pit=434, shoulder=452, waist=863, crotch=1065, hem=1121, knee=1181, ankle=1530, sole=1629, elbow=734, wrist=948),
    "zo_m": dict(top=51, chin=256, pit=297, shoulder=306, waist=729, crotch=935, hem=1034, knee=1155, ankle=1520, sole=1622, elbow=638, wrist=858),
    "zo_f": dict(top=105, chin=299, pit=366, shoulder=371, waist=732, crotch=902, hem=1016, knee=1173, ankle=1512, sole=1622, elbow=637, wrist=838),
}
SHEET = {"elf": "alder", "dwarf": "dwarf", "halfling": "halfling", "zo": "knott"}
TALL = {"human_m": 1.80, "human_f": 1.76, "elf_m": 1.88, "elf_f": 1.84, "dwarf_m": 1.40, "dwarf_f": 1.37, "halfling_m": 1.14, "halfling_f": 1.10, "zo_m": 2.13, "zo_f": 2.09}


class Figure:
    """One painted figure, from its sheet in flat light (bodies/flat: front, right side, back). rows gives its outline in
    each. """

    def __init__(self, name):
        self.name = name
        whole = cv2.imread(str(SHEETS / "flat" / (name + ".jpg")))[..., ::-1]
        lab = cv2.cvtColor((whole / 255).astype(np.float32), cv2.COLOR_RGB2LAB)
        rim = np.concatenate([lab[:40].reshape(-1, 3), lab[:, :40].reshape(-1, 3), lab[:, -40:].reshape(-1, 3)])
        far = np.linalg.norm((lab - np.median(rim, 0)) * [.45, 1.7, 1.7], axis=-1)
        holes, n = ndimage.label(far <= 8)
        small = np.bincount(holes.ravel()) < 500
        small[0] = False
        mask = ndimage.binary_opening((far > 8) | small[holes], iterations=3)
        named, n = ndimage.label(mask)
        big = np.argsort(-np.bincount(named.ravel())[1:])[:3] + 1
        big = sorted(big, key=lambda k: np.nonzero(named == k)[1].mean())
        # Beyond its edge a figure goes on in its own colours, so that no paper is picked up there.
        body = ndimage.binary_erosion(np.isin(named, big), iterations=7)
        near = ndimage.distance_transform_edt(~body, return_distances=False, return_indices=True)
        self.picture = whole[near[0], near[1]].astype(float)
        own = [named == k for k in big]
        self.marks = dict(MARKS[name])
        # How many dots of these there were to one of the first sheets, which the widths below were found on.
        self.scale = u = 3.2
        self.marks["trap"] = self.marks["chin"] + int(7 * u)
        self.metre = TALL[name] / (self.marks["sole"] - self.marks["top"])
        self.views = {"front": self.rows(own[0]), "back": self.rows(own[2])}
        self.side = self.profile(own[1])

    def profile(self, own):
        """The outline from the right: back and front edge for every row."""
        out = np.full((own.shape[0], 2), np.nan)
        for y in range(self.marks["top"], own.shape[0]):
            x = np.nonzero(own[y])[0]
            if len(x):
                out[y] = x[0], x[-1]
        y = np.arange(len(out))
        for e in (0, 1):
            ok = np.isfinite(out[:, e])
            out[:, e] = ndimage.gaussian_filter1d(ndimage.median_filter(np.interp(y, y[ok], out[ok, e]), 9, mode="nearest"), 4, mode="nearest")
        return out

    def rows(self, own):
        """For every row: the middle, and the left and right edge of the trunk, of each arm and of each leg."""
        m, u = self.marks, self.scale
        x = np.nonzero(own[m["shoulder"] + int(6 * u)])[0]
        mid = (x[0] + x[-1]) / 2
        out = {k: np.full((own.shape[0], 2), np.nan) for k in ("all", "trunk", "arm0", "arm1", "leg0", "leg1")}
        for y in range(m["chin"], m["sole"] + 1):
            step = np.diff(np.r_[0, own[y].astype(int), 0])
            runs = [(a, b - 1) for a, b in zip(np.nonzero(step > 0)[0], np.nonzero(step < 0)[0]) if b - a > 3 * u]
            if not runs:
                continue
            out["all"][y] = runs[0][0], runs[-1][1]
            if y < m["crotch"] - 2 * u:
                inner = [q for q in runs if q[0] <= mid <= q[1]]
                if len(runs) >= 3 and inner:
                    out["trunk"][y] = inner[0]
                left, right = [q for q in runs if q[1] < mid - 12 * u], [q for q in runs if q[0] > mid + 12 * u]
                if left and y < m["wrist"] + 6 * u:
                    out["arm0"][y] = left[0]
                if right and y < m["wrist"] + 6 * u:
                    out["arm1"][y] = right[-1]
            else:
                near = sorted(runs, key=lambda q: min(abs(q[0] - mid), abs(q[1] - mid)))[:2]
                if len(near) == 2:
                    near.sort()
                    if near[0][1] <= mid + 8 * u and near[1][0] >= mid - 8 * u:
                        out["leg0"][y], out["leg1"][y] = near
        both = np.isfinite(out["arm0"][:, 0]) & np.isfinite(out["arm1"][:, 0])
        # Where the waistband begins on this side.
        strip = np.median(self.picture[:, int(mid) - 60:int(mid) + 60], 1)
        linen = (strip.max(-1) - strip.min(-1)) / np.maximum(strip.max(-1), 1) < .30
        band = [y for y in range(m["waist"] - 100, m["waist"] + 40) if linen[y:y + 20].all()]
        out["band"] = min(band[0] if band else m["waist"], m["waist"])
        out["split"], out["mid"] = int(np.nonzero(both)[0].min()), mid
        for k in ("all", "trunk", "arm0", "arm1", "leg0", "leg1"):
            v = out[k]
            y = np.arange(len(v))
            for side in (0, 1):
                ok = np.isfinite(v[:, side])
                filled = np.interp(y, y[ok], v[ok, side])
                v[:, side] = ndimage.gaussian_filter1d(ndimage.median_filter(filled, 13, mode="nearest"), 4, mode="nearest")
        return out


if __name__ == "__main__":
    import sys
    boards = []
    for n in MARKS:
        f = Figure(n)
        im, m = f.picture.copy(), f.marks
        print(n, "scale %.2f" % f.scale, m, [f.views[v]["split"] for v in f.views])
        for view in ("front", "back"):
            v = f.views[view]
            for k, c in (("trunk", (255, 0, 0)), ("arm0", (0, 0, 255)), ("arm1", (0, 0, 255)), ("leg0", (0, 160, 0)), ("leg1", (0, 160, 0)), ("all", (255, 255, 0))):
                a, b = {"t": (v["split"], m["crotch"]), "a": (v["split"], m["wrist"]), "l": (m["crotch"], m["sole"])}[k[0]] if k != "all" else (m["trap"], v["split"])
                for y in range(a, b):
                    for x in v[k][y]:
                        im[y, int(x) - 2:int(x) + 3] = c
        for y in range(m["chin"], m["sole"]):
            for x in f.side[y]:
                im[y, int(x) - 2:int(x) + 3] = (255, 0, 255)
        for k in ("chin", "pit", "shoulder", "waist", "crotch", "hem", "knee", "ankle", "elbow", "wrist"):
            im[m[k] - 1:m[k] + 2, 60:900:6] = 0
        boards.append(cv2.resize(im, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA))
    cv2.imwrite(sys.argv[1], np.vstack([np.hstack(boards[a:a + 2]) for a in range(0, len(boards), 2)]).astype(np.uint8)[..., ::-1])
