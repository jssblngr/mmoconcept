"""The creator's painted body sheets (docs/art/concepts/bodies), measured: the outline of each figure from the front and
the back, row by row, and where its joints are. under.py fits the bodies to these and lays the paint on them."""
from pathlib import Path

import cv2
import numpy as np
from scipy import ndimage

SHEETS = Path(__file__).resolve().parents[2] / "docs/art/concepts/bodies"
# Rows of the sheet, read by eye. trap: the first row that is all body and no hair. pit: the hollow of the throat.
MARKS = {
    "elf_m": dict(chin=74, top=13, trap=80, bare=97, pit=98, shoulder=104, waist=211, crotch=275, hem=306, knee=350, ankle=462, sole=493, elbow=190, wrist=248),
    "dwarf_m": dict(chin=100, top=22, trap=121, pit=122, shoulder=124, waist=250, crotch=315, hem=342, knee=365, ankle=455, sole=494, elbow=215, wrist=272),
    "halfling_m": dict(chin=105, top=14, trap=110, pit=120, shoulder=126, waist=252, crotch=318, hem=340, knee=362, ankle=452, sole=487, elbow=212, wrist=270),
    "zo_m": dict(chin=74, top=12, trap=74, pit=88, shoulder=92, waist=211, crotch=278, hem=309, knee=345, ankle=455, sole=487, elbow=185, wrist=244),
    "elf_f": dict(chin=583, top=525, trap=592, bare=606, pit=612, shoulder=617, waist=729, crotch=786, hem=806, knee=862, ankle=972, sole=1004, elbow=700, wrist=759),
    "dwarf_f": dict(chin=612, top=532, trap=626, pit=632, shoulder=634, waist=746, crotch=800, hem=839, knee=872, ankle=965, sole=1004, elbow=722, wrist=777),
    "halfling_f": dict(chin=616, top=523, trap=630, pit=637, shoulder=642, waist=762, crotch=818, hem=849, knee=875, ankle=965, sole=1002, elbow=725, wrist=781),
    "zo_f": dict(chin=584, top=524, trap=612, pit=612, shoulder=616, waist=717, crotch=775, hem=807, knee=850, ankle=958, sole=994, elbow=695, wrist=750),
}
SHEET = {"elf": "alder", "dwarf": "dwarf", "halfling": "halfling", "zo": "knott"}
TALL = {"elf_m": 1.88, "elf_f": 1.84, "dwarf_m": 1.40, "dwarf_f": 1.37, "halfling_m": 1.14, "halfling_f": 1.10, "zo_m": 2.13, "zo_f": 2.09}


class Figure:
    """One painted figure. front and back are pictures of it; rows gives its outline in them."""

    def __init__(self, name):
        self.name, self.marks = name, MARKS[name]
        who, sex = name.split("_")
        whole = cv2.imread(str(SHEETS / (SHEET[who] + ".jpg")))[..., ::-1]
        lab = cv2.cvtColor((whole / 255).astype(np.float32), cv2.COLOR_RGB2LAB)
        far = np.linalg.norm((lab - np.median(lab.reshape(-1, 3), 0)) * [.5, 1.6, 1.6], axis=-1)
        # Small holes are pale paint. Large ones are the gaps between an arm and the body.
        holes, n = ndimage.label(far <= 9)
        small = np.bincount(holes.ravel()) < 40
        small[0] = False
        mask = ndimage.binary_opening((far > 9) | small[holes], iterations=1)
        named, _ = ndimage.label(mask)
        self.picture = whole.astype(float)
        self.metre = TALL[name] / (self.marks["sole"] - self.marks["top"])
        self.views = {}
        for view, at in (("front", 185), ("back", 485)):
            row = (self.marks["waist"] + self.marks["shoulder"]) // 2
            own = named == np.bincount(named[row - 20:row + 20, at - 40:at + 40].ravel())[1:].argmax() + 1
            self.views[view] = self.rows(own)

    def rows(self, own):
        """For every row: the middle, and the left and right edge of the trunk, of each arm and of each leg."""
        m = self.marks
        r = own[m["waist"] - 10]
        x = np.nonzero(own[m["shoulder"] + 6])[0]
        mid = (x[0] + x[-1]) / 2
        out = {k: np.full((own.shape[0], 2), np.nan) for k in ("all", "trunk", "arm0", "arm1", "leg0", "leg1")}
        for y in range(m["trap"] - 2, m["sole"] + 1):
            step = np.diff(np.r_[0, own[y].astype(int), 0])
            runs = [(a, b - 1) for a, b in zip(np.nonzero(step > 0)[0], np.nonzero(step < 0)[0]) if b - a > 3]
            if not runs:
                continue
            out["all"][y] = runs[0][0], runs[-1][1]
            if y < m["crotch"] - 2:
                inner = [q for q in runs if q[0] <= mid <= q[1]]
                if len(runs) >= 3 and inner:
                    out["trunk"][y] = inner[0]
                left, right = [q for q in runs if q[1] < mid - 12], [q for q in runs if q[0] > mid + 12]
                if left and y < m["wrist"] + 6:
                    out["arm0"][y] = left[0]
                if right and y < m["wrist"] + 6:
                    out["arm1"][y] = right[-1]
                if len(runs) == 1 and y > m["wrist"] + 30:
                    out["trunk"][y] = runs[0]
            else:
                near = sorted(runs, key=lambda q: min(abs(q[0] - mid), abs(q[1] - mid)))[:2]
                if len(near) == 2 and near[0][0] != near[1][0]:
                    near.sort()
                    if near[0][1] <= mid + 6 and near[1][0] >= mid - 6:
                        out["leg0"][y], out["leg1"][y] = near
        split = int(np.nanmin(np.where(np.isfinite(out["arm0"][:, 0]) & np.isfinite(out["arm1"][:, 0]), np.arange(len(own)), np.nan)))
        out["split"], out["mid"] = split, mid
        for k in ("all", "trunk", "arm0", "arm1", "leg0", "leg1"):
            v = out[k]
            y = np.arange(len(v))
            for side in (0, 1):
                ok = np.isfinite(v[:, side])
                filled = np.interp(y, y[ok], v[ok, side])
                v[:, side] = ndimage.gaussian_filter1d(ndimage.median_filter(filled, 5, mode="nearest"), 1.2, mode="nearest")
        return out


if __name__ == "__main__":
    import sys
    boards = []
    for n in MARKS:
        f = Figure(n)
        im = f.picture.copy()
        for view in ("front", "back"):
            v = f.views[view]
            print(n, view, "mid %.0f" % v["mid"], "arms part at", v["split"])
            for k, c in (("trunk", (255, 0, 0)), ("arm0", (0, 0, 255)), ("arm1", (0, 0, 255)), ("leg0", (0, 160, 0)), ("leg1", (0, 160, 0)), ("all", (255, 255, 0))):
                m = f.marks
                a, b = {"t": (v["split"], m["crotch"]), "a": (v["split"], m["wrist"]), "l": (m["crotch"], m["sole"])}[k[0]] if k != "all" else (m["trap"], v["split"])
                for y in range(a, b):
                    for x in v[k][y]:
                        im[y, int(round(x))] = c
        boards.append(im[f.marks["top"]:f.marks["sole"] + 6, 50:600])
    h = max(b.shape[0] for b in boards)
    boards = [np.pad(b, ((0, h - b.shape[0]), (0, 0), (0, 0))) for b in boards]
    cv2.imwrite(sys.argv[1], np.vstack([np.hstack(boards[:4]), np.hstack(boards[4:])])[..., ::-1])
