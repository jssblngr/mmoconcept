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
    "fen_m": dict(top=122, chin=298, pit=372, shoulder=385, waist=732, crotch=950, hem=1040, knee=1180, ankle=1535, sole=1628, elbow=645, wrist=858),
    "fen_f": dict(top=122, chin=296, pit=362, shoulder=372, waist=734, crotch=900, hem=960, knee=1168, ankle=1530, sole=1625, elbow=640, wrist=850),
    "thoom_m": dict(top=80, chin=405, pit=490, shoulder=500, waist=866, crotch=1070, hem=1195, knee=1262, ankle=1515, sole=1595, elbow=775, wrist=1000),
    "thoom_f": dict(top=118, chin=368, pit=455, shoulder=452, waist=780, crotch=938, hem=1020, knee=1205, ankle=1535, sole=1608, elbow=705, wrist=905),
}
# Pale fur and pale hide are too like linen to be told from it. So where the linen of these ends was read by eye: at the middle
# and at the side, the waist and the upper and lower edge of the band, in front and behind.
LINEN = {
    "fen_m": dict(front=((735, 713),), back=((708, 710),)),
    "fen_f": dict(front=((740, 716), (453, 460), (567, 575)), back=((711, 705), (499, 497), (581, 581))),
    "thoom_m": dict(front=((872, 836),), back=((819, 822),)),
    "thoom_f": dict(front=((785, 763), (524, 528), (638, 642)), back=((759, 757), (562, 560), (642, 642))),
}
# The nearer arm from the side, over the body: row, its back edge and its front edge.
ARMS = {
    "human_m": ((450, 1151, 1266), (500, 1152, 1256), (550, 1154, 1253), (600, 1161, 1247), (640, 1162, 1237), (700, 1176, 1256), (750, 1196, 1268), (800, 1220, 1281), (850, 1244, 1298)),
    "human_f": ((450, 1169, 1250), (500, 1172, 1253), (550, 1176, 1252), (600, 1181, 1247), (640, 1181, 1239), (700, 1197, 1252), (750, 1208, 1262), (800, 1225, 1273), (848, 1249, 1295)),
    "elf_m": ((450, 1151, 1275), (500, 1156, 1260), (550, 1156, 1256), (600, 1164, 1245), (640, 1164, 1234), (700, 1177, 1255), (750, 1191, 1264), (800, 1214, 1276), (849, 1239, 1296)),
    "elf_f": ((400, 1159, 1256), (450, 1169, 1261), (500, 1171, 1252), (550, 1174, 1248), (600, 1174, 1241), (640, 1176, 1236), (700, 1189, 1253), (750, 1206, 1263), (800, 1226, 1275), (832, 1239, 1284)),
    "dwarf_m": ((450, 1097, 1295), (500, 1100, 1287), (550, 1099, 1276), (600, 1100, 1273), (650, 1106, 1258), (680, 1106, 1246), (700, 1108, 1258), (750, 1119, 1273), (800, 1136, 1284), (850, 1161, 1299), (879, 1180, 1310)),
    "dwarf_f": ((450, 1137, 1289), (500, 1135, 1293), (550, 1135, 1283), (600, 1137, 1281), (650, 1148, 1270), (690, 1154, 1261), (750, 1170, 1287), (800, 1189, 1296), (850, 1215, 1307), (900, 1247, 1326)),
    "halfling_m": ((500, 1120, 1278), (550, 1124, 1280), (600, 1126, 1265), (650, 1127, 1259), (700, 1136, 1248), (735, 1139, 1239), (800, 1152, 1265), (850, 1164, 1278), (900, 1193, 1295), (946, 1222, 1313)),
    "halfling_f": ((500, 1138, 1265), (550, 1139, 1271), (600, 1139, 1258), (650, 1145, 1252), (700, 1148, 1241), (735, 1150, 1236), (800, 1161, 1261), (850, 1176, 1267), (900, 1202, 1284), (948, 1223, 1304)),
    "zo_m": ((350, 1112, 1292), (400, 1116, 1299), (450, 1116, 1282), (500, 1114, 1279), (550, 1119, 1275), (600, 1133, 1255), (625, 1135, 1251), (650, 1138, 1266), (700, 1149, 1281), (750, 1170, 1288), (800, 1199, 1304), (858, 1230, 1329)),
    "zo_f": ((400, 1136, 1285), (450, 1136, 1289), (500, 1133, 1270), (550, 1141, 1270), (600, 1150, 1259), (625, 1152, 1252), (650, 1156, 1263), (700, 1167, 1278), (750, 1189, 1285), (800, 1215, 1296), (838, 1236, 1313)),
    "fen_m": ((450, 1150, 1278), (500, 1154, 1266), (550, 1158, 1258), (600, 1161, 1250), (640, 1155, 1240), (700, 1172, 1252), (750, 1195, 1265), (800, 1220, 1278), (858, 1250, 1307)),
    "fen_f": ((450, 1150, 1258), (500, 1165, 1252), (550, 1169, 1248), (600, 1170, 1245), (640, 1165, 1238), (700, 1177, 1252), (750, 1193, 1263), (800, 1216, 1279), (850, 1238, 1302)),
    "thoom_m": ((550, 1113, 1255), (600, 1116, 1242), (650, 1118, 1232), (700, 1122, 1222), (750, 1122, 1213), (775, 1118, 1210), (800, 1122, 1225), (850, 1145, 1240), (900, 1167, 1245), (950, 1190, 1260), (1000, 1210, 1280)),
    "thoom_f": ((500, 1152, 1230), (550, 1153, 1222), (600, 1153, 1215), (650, 1152, 1208), (700, 1146, 1200), (750, 1160, 1215), (800, 1175, 1222), (850, 1195, 1235), (905, 1212, 1258)),
}
SHEET = {"elf": "alder", "dwarf": "dwarf", "halfling": "halfling", "zo": "knott"}
TALL = {"human_m": 1.80, "human_f": 1.76, "elf_m": 1.88, "elf_f": 1.84, "dwarf_m": 1.40, "dwarf_f": 1.37, "halfling_m": 1.14, "halfling_f": 1.10, "zo_m": 2.13, "zo_f": 2.09,
        # To the top of the painted skull, at the size that puts the shoulders where their figures have them.
        "fen_m": 1.846, "fen_f": 1.743, "thoom_m": 1.418, "thoom_f": 1.468}
# Painted once more without the tail, which hid what is measured here, and with her feet flat on the ground.
PLAIN = ("fen_m", "fen_f")


# Scribbles like a signature on the hem of the linen: columns and rows, in front.
SCRIBBLE = {"thoom_m": (606, 668, 1086, 1150), "thoom_f": (518, 590, 972, 1016)}


def sheet(name):
    return SHEETS / "flat" / (name + ("_plain" if name in PLAIN else "") + ".jpg")


class Figure:
    """One painted figure, from its sheet in flat light (bodies/flat: front, right side, back). rows gives its outline in
    each. """

    def __init__(self, name):
        self.name = name
        whole = cv2.imread(str(sheet(name)))[..., ::-1]
        if name in SCRIBBLE:
            x0, x1, y0, y1 = SCRIBBLE[name]
            part = whole[y0:y1, x0:x1].copy()
            fade = cv2.GaussianBlur(np.pad(np.ones((y1 - y0 - 16, x1 - x0 - 16), np.float32), 8), (0, 0), 3)[..., None]
            whole = whole.copy()
            whole[y0:y1, x0:x1] = part * (1 - fade) + cv2.medianBlur(part, 29) * fade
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
        self.own = dict(zip(("front", "side", "back"), own))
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
