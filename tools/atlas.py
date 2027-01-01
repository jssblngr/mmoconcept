#!/usr/bin/env python3
"""The traveller's map (0.55): lay the built land over the concept painting.

The painting (docs/art/concepts/maps/penobay-reach-unlabeled.jpg) is not to
scale, so a straight line cannot turn metres into places on it. PINS says
where known spots of the world stand in the picture, in its own pixels from
the top left. A thin plate spline through them carries every other place.

    python3 tools/atlas.py            write game/art/map/ and data from PINS
    python3 tools/atlas.py --check F  also draw the real coast, fields and
                                      roads over the painting into F

Writes:
  game/art/map/penobay.jpg   the painting, as the game shows it
  game/art/map/warp.json     where each 96 m post of the world lies on it
  game/art/map/regions.png   which chart shows which part, one flat colour
                             each (see game/data/maps.json). Painted by hand
                             after this: only written when missing, or with
                             --regions.
  game/art/map/mist.png      the drifting fog, drawn from noise with a fixed
                             seed. It repeats without a seam.

Add a pin when a new part of the world is built and the gold marker strays.
Requires Pillow, NumPy and SciPy.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.interpolate import RBFInterpolator

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools" / "penobay"))
import landscape  # noqa: E402

PAINTING = ROOT / "docs/art/concepts/maps/penobay-reach-unlabeled.jpg"
OUT = ROOT / "game/art/map"
SIZE = (832, 1248)
STEP = 96

# (east, north) in the world: (across, down) on the painting
PINS = [
    # Pebblewick and its bay
    ((1300, 3928), (238, 711)),    # the end of the West Pier
    ((1319, 3900), (252, 716)),
    ((1440, 3936), (276, 700)),    # the font
    ((1424, 3982), (262, 668)),    # the mayor's house
    ((1498, 3952), (288, 698)),
    ((1800, 4080), (302, 662)),
    ((1560, 4140), (252, 644)),
    ((1620, 3780), (290, 736)),
    ((1465, 3890), (268, 742)),    # the tents
    ((1230, 4060), (199, 660)),
    ((985, 4190), (158, 655)),     # the head of the north cape
    ((1240, 3770), (212, 764)),
    ((1100, 3640), (142, 790)),    # and of the south one
    # North Farms
    ((1424, 4540), (166, 572)),
    ((1655, 4850), (222, 535)),
    ((1890, 4600), (265, 575)),
    ((1680, 4230), (232, 620)),
    ((1660, 4540), (214, 577)),
    ((1752, 4968), (258, 531)),    # the way down to the redjaws
    ((1560, 4340), (203, 608)),
    # The coast and beach north of there
    ((1050, 4550), (149, 575)),
    ((890, 4790), (124, 532)),
    ((835, 5100), (123, 496)),
    ((945, 5340), (132, 458)),
    ((845, 5700), (142, 424)),
    ((960, 5990), (166, 398)),
    # Moonpool Basin
    ((1440, 6120), (240, 398)),    # the islet
    ((1050, 6070), (180, 400)),
    ((1330, 5850), (222, 464)),
    ((1070, 5880), (189, 436)),
    ((1730, 5960), (299, 432)),
    ((1770, 6250), (300, 366)),
    ((1330, 6375), (236, 338)),
    ((1070, 6225), (196, 354)),
    ((1440, 5994), (240, 430)),    # the beach across from it
    ((1460, 5260), (203, 500)),    # the stone ring
    # Aroo's River and its crossings
    ((1790, 5600), (296, 478)),
    ((2300, 5290), (322, 514)),
    ((3090, 5176), (342, 535)),    # Saint Jonn's Bridge
    ((3650, 4550), (376, 598)),
    ((4290, 4340), (420, 640)),
    ((4640, 3850), (418, 694)),    # Chum's Toll
    ((5520, 4180), (480, 674)),    # Fort Rostock
    ((5040, 2920), (512, 800)),
    # South Farms
    ((1428, 3600), (222, 822)),
    ((1615, 3701), (262, 779)),
    ((1880, 3230), (324, 838)),
    ((1755, 2840), (290, 890)),
    ((1500, 3020), (232, 886)),
    ((1250, 2800), (206, 880)),
    ((1650, 3290), (270, 835)),
    ((1560, 3480), (254, 808)),
    # The coast and beach south of there. The cove opposite Ebbrock is the
    # sandy bay on the painting, so the shore between is drawn shorter.
    ((1165, 3530), (139, 806)),
    ((1010, 3270), (147, 827)),
    ((866, 3020), (158, 843)),
    ((975, 2880), (166, 854)),
    ((825, 2570), (166, 870)),
    ((978, 2390), (180, 882)),
    ((1072, 2280), (190, 892)),
    ((912, 2038), (188, 908)),     # Wick's fire
    ((770, 2040), (108, 897)),     # Ebbrock
    ((960, 1884), (170, 938)),
    ((820, 1700), (164, 962)),
    ((1140, 1000), (150, 1040)),
    ((250, 300), (104, 1090)),
    ((1500, 2300), (262, 932)),
    # The roads out
    ((2000, 3915), (330, 697)),
    ((2400, 3900), (350, 700)),
    ((2300, 5055), (308, 562)),
    ((2350, 2680), (378, 868)),
    ((4418, 1762), (438, 880)),    # Tamarak
    ((3860, 6720), (440, 440)),    # Cedarhearth
    # The frontier's own (0.56): the logging camp, the log bridge, five lakes
    ((4640, 6170), (505, 508)),
    ((5100, 5420), (556, 545)),
    ((5330, 6180), (566, 476)),    # Talon Bend
    ((5770, 7100), (598, 402)),    # Keg Lake
    ((5166, 8240), (568, 315)),    # Crosswind
    ((5900, 9150), (608, 255)),    # Mudpool
    ((6170, 10380), (653, 175)),   # Longreach
]

# The first draft of regions.png, corners in the painting's pixels. White is
# never fogged: the paper, the frame and the compass rose. Black stays fogged
# for good until some chart is given its colour.
LAND = [(236, 92), (330, 84), (480, 82), (748, 88), (772, 200), (778, 600), (768, 900),
        (772, 1090), (700, 1160), (420, 1172), (200, 1166), (110, 1128), (40, 1090), (36, 960), (34, 780),
        (32, 640), (44, 520), (78, 400), (120, 320), (170, 268), (222, 232), (244, 170)]
CHARTS = {
    # colour in game/data/maps.json: corners
    "#d8a13c": [(30, 622), (110, 616), (172, 628), (238, 616), (300, 606), (362, 624), (388, 672),
                (390, 716), (352, 748), (300, 768), (238, 770), (180, 776), (120, 762), (30, 768)],         # Pebblewick
    "#6fa04a": [(30, 486), (120, 492), (178, 498), (250, 490), (300, 478), (352, 504), (378, 536), (372, 590),
                (362, 624), (300, 606), (238, 616), (172, 628), (110, 616), (30, 622)],         # North Farms
    "#a8553a": [(120, 762), (180, 776), (238, 770), (300, 768), (352, 748), (362, 790), (352, 850), (330, 900),
                (262, 912), (226, 900), (214, 862), (190, 842), (150, 832), (108, 812)],        # South Farms
    "#3f7fa6": [(30, 486), (60, 440), (100, 390), (150, 330), (228, 318), (300, 322), (338, 370), (336, 440),
                (300, 478), (250, 490), (178, 498), (120, 492)],                                # Moonpool
}

# 0.107: only laid on what is black, so they may run under the four above and off the land.
# The deep woods past Fort Rostock and the shore of Smuggler's Rest stay black on purpose.
FAR = {
    "#c9c04a": [(362, 624), (400, 600), (450, 612), (520, 620), (540, 660), (535, 715), (500, 745), (450, 760),
                (400, 770), (362, 790), (352, 748), (390, 716), (388, 672)],    # the East Road
    "#8a5fb0": [(338, 370), (420, 350), (500, 385), (545, 390), (600, 362), (650, 365), (655, 440), (625, 520),
                (600, 560), (540, 620), (520, 620), (450, 612), (400, 600), (362, 624), (372, 590), (378, 536),
                (352, 504), (300, 478), (336, 440)],    # Cedarhearth
    "#3f9a8c": [(338, 370), (420, 350), (500, 385), (545, 390), (600, 362), (604, 290), (592, 240), (585, 145),
                (540, 145), (400, 170), (330, 200), (318, 250), (275, 300), (228, 318), (300, 322)],    # the north wood, from the tower
    "#d07aa0": [(600, 362), (650, 365), (700, 330), (745, 260), (740, 145), (585, 145), (592, 240), (604, 290)],    # Longreach
    "#4f74d0": [(362, 790), (400, 770), (450, 760), (500, 745), (504, 790), (540, 850), (590, 900), (600, 950),
                (540, 965), (470, 955), (400, 945), (352, 925), (330, 900), (352, 850)],    # the marsh
    "#7d7a3a": [(330, 900), (352, 925), (400, 945), (470, 955), (540, 965), (545, 1010), (500, 1050), (380, 1060),
                (230, 1060), (165, 1030), (165, 960), (215, 930), (226, 900), (262, 912)],    # the Southern Forest
}


def spline():
    here = np.array([p[0] for p in PINS], float) / 1000
    there = np.array([p[1] for p in PINS], float)
    return RBFInterpolator(here, there, kernel="thin_plate_spline", smoothing=0.0004)


def main():
    lay = spline()
    OUT.mkdir(parents=True, exist_ok=True)
    e = np.arange(0, landscape.WIDTH + 1, STEP)
    n = np.arange(0, landscape.HEIGHT + 1, STEP)
    grid = np.stack(np.meshgrid(e, n), -1).reshape(-1, 2) / 1000
    posts = lay(grid).reshape(len(n), len(e), 2)
    # As the game reads it: straight between posts, so look inside each cell.
    east, north = np.gradient(posts, axis=1), np.gradient(posts, axis=0)
    turn = east[..., 0] * -north[..., 1] + east[..., 1] * north[..., 0]
    # Every tile there is, but for the hive's, far to the east (0.56).
    tiles = {tuple(map(int, f.stem.split("_"))) for f in (ROOT / "game/world/baked").glob("*_*.json")}
    built = [(j, i) for j in range(len(n)) for i in range(len(e))
             if (int(e[i]) // 192, int(n[j]) // 192) in tiles]
    folds = [(int(e[i]), int(n[j])) for j, i in built if turn[j, i] <= 0]
    print("folded posts in the built land:", folds or "none")
    posts = np.clip(posts, (30, 60), (SIZE[0] - 30, SIZE[1] - 60))
    off = lay(np.array([p[0] for p in PINS], float) / 1000) - np.array([p[1] for p in PINS], float)
    print("worst pin off by %.1f px" % np.hypot(*off.T).max())
    if "--check" in sys.argv:
        draw_check(lay, Path(sys.argv[sys.argv.index("--check") + 1]))
        return
    Image.open(PAINTING).convert("RGB").save(OUT / "penobay.jpg", quality=95)
    if "--regions" in sys.argv or not (OUT / "regions.png").exists():
        regions = Image.new("RGB", SIZE, "#ffffff")
        draw = ImageDraw.Draw(regions)
        draw.polygon(LAND, fill="#000000")
        for color, corners in CHARTS.items():
            draw.polygon(corners, fill=color)
        for color, corners in FAR.items():
            part = Image.new("L", SIZE, 0)
            ImageDraw.Draw(part).polygon(corners, fill=255)
            bare = (np.asarray(regions) == 0).all(-1)
            regions.paste(color, mask=Image.fromarray(np.uint8(bare & (np.asarray(part) > 0)) * 255))
        regions.save(OUT / "regions.png", optimize=True)
    mist().save(OUT / "mist.png", optimize=True)
    with open(OUT / "warp.json", "w") as f:
        json.dump({"about": "Written by tools/atlas.py. Where each post of the world, step metres apart from the south-west corner, lies on penobay.jpg: rows from the south, [across, down] in its pixels.",
                   "step": STEP, "across": len(e), "up": len(n),
                   "posts": [round(float(v), 1) for v in posts.reshape(-1)]}, f, separators=(",", ":"))
        f.write("\n")


def mist(side=256):
    # Noise with more in the large than the small, made in frequency space so
    # that it wraps round at every edge.
    rng = np.random.default_rng(55)
    f = np.hypot(np.fft.fftfreq(side)[:, None], np.fft.fftfreq(side)[None]) * side
    weight = np.where(f > 0, 1 / np.maximum(f, 1) ** 1.7, 0) * np.exp(-(f / 46) ** 2)
    cloud = np.fft.ifft2(np.fft.fft2(rng.normal(size=(side, side))) * weight).real
    rank = cloud.ravel().argsort().argsort().reshape(side, side) / (side * side - 1)
    return Image.fromarray((rank * 255).astype(np.uint8), "L")


def draw_check(lay, path):
    k = 2
    img = Image.open(PAINTING).convert("RGB").resize((SIZE[0] * k, SIZE[1] * k))
    draw = ImageDraw.Draw(img)

    def line(points, color, width=2, step=20):
        pts = []
        for a, b in zip(points, points[1:]):
            a, b = np.array(a, float), np.array(b, float)
            m = max(1, int(np.hypot(*(b - a)) // step))
            pts += [a + (b - a) * i / m for i in range(m)]
        pts.append(np.array(points[-1], float))
        draw.line([tuple(p) for p in lay(np.array(pts) / 1000) * k], fill=color, width=width)

    import build_world
    mask = np.asarray(landscape.water_mask())[::16, ::16] > 0
    edge = mask ^ np.roll(mask, 1, 0) | mask ^ np.roll(mask, 1, 1)
    ys, xs = np.nonzero(edge)
    for x, y in lay(np.stack([xs * 16, ys * 16], -1) / 1000) * k:
        draw.rectangle((x - 1, y - 1, x + 1, y + 1), fill=(220, 0, 200))
    for f in landscape.FIELDS:
        line(f + f[:1], (255, 40, 40))
    for r, _ in build_world.ALL_ROADS:
        line(r, (30, 60, 255), 2)
    for (a, b) in PINS:
        x, y = b[0] * k, b[1] * k
        draw.ellipse((x - 4, y - 4, x + 4, y + 4), outline=(0, 0, 0), fill=(255, 220, 0))
    img.save(path)


if __name__ == "__main__":
    main()
