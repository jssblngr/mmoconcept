#!/usr/bin/env python3
"""
Stage 1 world generator for The Penobay Reach (0.42).

Generates:
  - game/world/macro_ground.png  (1728 x 2112 px, 4 m/px, full 36 x 44 tile canvas)
  - game/world/relief.png        (864 x 1056 px, 8 m/px, 16-bit RG-encoded heights)
  - game/world/tiles/blank_ground.png & blank_height.png (192 x 192 px)
  - Stage 1 authored 192 m tiles (<gx>_<gy>.tscn, _ground.png, _height.png)
    covering Pebblewick, North/South Farms, North Beach -> Moonpool Basin,
    South Beach -> Smuggler's Rest, Ebbrock, and the three blocked frontier gates.
  - docs/art/penobay-overview.png (auto-drawn map overview of Stage 1)

Committed tiles remain the source of truth for editor edits; re-run with --force
only when intentionally regenerating Stage 1 from the written plan.
"""

import hashlib
import math
import os
import random
import re
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
GAME = ROOT / "game"
WORLD = GAME / "world"
TILES = WORLD / "tiles"
BAKED = WORLD / "baked"

# Regional grid: 36 x 44 tiles @ 192 m = 6,912 m E x 8,448 m N
TILE = 192
GRID_W = 36
GRID_H = 44
WORLD_W = GRID_W * TILE  # 6912 m
WORLD_H = GRID_H * TILE  # 8448 m

MACRO_STEP = 4           # 4 m/px -> 1728 x 2112
RELIEF_STEP = 8          # 8 m/px -> 864 x 1056
RELIEF_HIGHEST = 64.0

# Ground palette matching game/world/ground.gd
COL_GRASS   = (90, 140, 50)
COL_EARTH   = (140, 95, 55)
COL_COBBLES = (160, 160, 160)
COL_SAND    = (230, 210, 140)
COL_WATER   = (40, 80, 200)
COL_CLIFF   = (60, 55, 50)

# ---------------------------------------------------------------------------
# Geography & Topography Functions (World Coords: east x in 0..6912, north y in 0..8448)
# ---------------------------------------------------------------------------

def smoothstep(edge0, edge1, x):
    if edge1 == edge0:
        return 0.0
    t = max(0.0, min(1.0, (x - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)

def coast_x(n):
    """Western shoreline east-coordinate as a function of north (metres).
    Faithful to docs/art/concepts/maps/penobay-reach.png."""
    # Gentle S-curve from SW (Smuggler's Rest ~860 E) -> Pebblewick (~1295 E)
    # -> North Beach (~1060 E) -> Moonpool headland (~1220 E) -> Far North (~2350 E)
    pts = [
        (0.0,    680.0),
        (1200.0, 920.0),
        (1850.0, 880.0),
        (2040.0, 845.0),   # South Beach opposite Ebbrock & Smuggler's Rest
        (2350.0, 960.0),
        (2850.0, 1080.0),
        (3350.0, 1140.0),
        (3720.0, 1250.0),  # South bay below Pebblewick
        (3936.0, 1320.0),  # Pebblewick shoreline (pier extends W into bay)
        (4160.0, 1250.0),  # North Pebblewick headland
        (4550.0, 1120.0),  # North Beach south
        (5050.0, 1070.0),  # North Beach mid
        (5550.0, 1110.0),  # North Beach north
        (5950.0, 1210.0),  # Moonpool outer spit
        (6350.0, 1460.0),
        (6950.0, 1920.0),
        (7600.0, 2320.0),
        (8448.0, 2650.0),
    ]
    if n <= pts[0][0]:
        base = pts[0][1]
    elif n >= pts[-1][0]:
        base = pts[-1][1]
    else:
        base = pts[0][1]
        for i in range(len(pts) - 1):
            n0, x0 = pts[i]
            n1, x1 = pts[i + 1]
            if n0 <= n <= n1:
                t = smoothstep(n0, n1, n)
                base = x0 + (x1 - x0) * t
                break
    # Organic scalloped coves & headlands
    wiggle = 26.0 * math.sin(n / 185.0 + 0.7) + 14.0 * math.sin(n / 79.0 + 2.1)
    # Keep Pebblewick pier cove and Ebbrock beach predictable
    calm = 1.0 - 0.85 * math.exp(-((n - 3936.0) / 110.0) ** 2) - 0.85 * math.exp(-((n - 2040.0) / 90.0) ** 2)
    return base + wiggle * max(0.15, calm)

def aroo_river_x(n):
    """Aroo's River centre east-coordinate from Moonpool mouth (N~5950) SE to S edge."""
    pts = [
        (6050.0, 1520.0),
        (5600.0, 2400.0),
        (5180.0, 3260.0),  # Saint Jonn's Bridge
        (4500.0, 4120.0),
        (3840.0, 4750.0),  # Chum's Toll (west of Fort Rostock)
        (2900.0, 4880.0),
        (1750.0, 4650.0),  # Cattail Shallows (east of Tamarak)
        (800.0,  5050.0),
        (0.0,    5350.0),
    ]
    for i in range(len(pts) - 1):
        n0, x0 = pts[i]
        n1, x1 = pts[i + 1]
        if n1 <= n <= n0:
            t = (n - n1) / (n0 - n1)
            return x1 + (x0 - x1) * t + 35.0 * math.sin(n / 220.0)
    return 99999.0

def st_jonn_river_x(n):
    """Saint Jonn's River tributary flowing SW from Talon Bend (6350) into Aroo's (4100)."""
    pts = [
        (6450.0, 4750.0),  # Talon Bend outlet
        (5800.0, 4650.0),
        (5000.0, 4520.0),
        (4200.0, 4480.0),
    ]
    for i in range(len(pts) - 1):
        n0, x0 = pts[i]
        n1, x1 = pts[i + 1]
        if n1 <= n <= n0:
            t = (n - n1) / (n0 - n1)
            return x1 + (x0 - x1) * t
    return 99999.0

# Key POIs (world coords in metres)
FONT_POS        = (1440.0, 3936.0)   # Tile 7_20 centre
ARRIVAL_POS     = (1438.0, 3934.0)
PIER_BASE       = (1326.0, 3928.0)   # Tile 6_20
MOONPOOL_CTR    = (1440.0, 6048.0)   # Tile 7_31 centre
SMUGGLER_CTR    = (912.0,  2038.0)   # Tile 4_10
EBBROCK_CTR     = (835.0,  2038.0)   # Tile 4_10 (offshore W of Smuggler's Rest)
OPEN_MEADOW     = (1650.0, 3936.0)   # Tile 8_20 (flat test meadow)

def dist(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])

def dist_to_segment(px, py, ax, ay, bx, by):
    vx, vy = bx - ax, by - ay
    l2 = vx * vx + vy * vy
    if l2 < 1e-9:
        return math.hypot(px - ax, py - ay)
    t = max(0.0, min(1.0, ((px - ax) * vx + (py - ay) * vy) / l2))
    return math.hypot(px - (ax + vx * t), py - (ay + vy * t))

def dist_to_polyline(px, py, pts):
    best = 1e9
    for i in range(len(pts) - 1):
        d = dist_to_segment(px, py, pts[i][0], pts[i][1], pts[i+1][0], pts[i+1][1])
        if d < best:
            best = d
    return best

# Regional road network (matching penobay-reach.png)
ROAD_NORTH = [
    (1440, 3972), (1460, 4120), (1560, 4340), (1680, 4560),
    (1850, 4780), (2080, 4940), (2320, 5060),  # NE Gate @ 11_26
    (2750, 5140), (3260, 5180),                # Saint Jonn's Bridge
    (3600, 5650), (3780, 6250), (3860, 6720),  # Cedarhearth
]
ROAD_EAST = [
    (1498, 3952), (1523, 3949), (1580, 3936), (1760, 3930), (2000, 3915),
    (2240, 3905), (2420, 3900),                # East Gate @ 12_20
    (3100, 3880), (3900, 3860), (4750, 3840),  # Chum's Toll
    (5280, 3840),                              # Fort Rostock
]
ROAD_SOUTH = [
    (1440, 3900), (1465, 3720), (1560, 3480), (1680, 3220),
    (1840, 2980), (2100, 2800), (2350, 2680),  # SE Gate @ 12_13
    (2950, 2380), (3650, 2060), (4380, 1760),  # Tamarak
]
TRAIL_NORTH_BEACH = [
    (1408, 3955), (1345, 4050), (1250, 4240), (1165, 4560),
    (1118, 5040), (1160, 5540), (1260, 5880), (1380, 6010), (1488, 6048),
]
TRAIL_SOUTH_BEACH = [
    (1408, 3915), (1310, 3760), (1188, 3400), (1120, 2900),
    (1010, 2420), (935, 2140), (912, 2040),
]
ROAD_NORTH_FARM_SPUR = [
    (1560, 4340), (1780, 4360), (1920, 4560), (1860, 4880), (1720, 4950),
]
ROAD_SOUTH_FARM_SPUR = [
    (1560, 3480), (1820, 3420), (1920, 3140), (1850, 2940),
]
# The smaller lanes meet the ring at radius 20. Keep the cart road north
# of the fenced yard, with a separate footpath into its west opening.
VILLAGE_LANES = [
    ([(1441, 3956), (1443, 3963), ROAD_NORTH[0]], 3),
    ([(1457, 3947), (1467, 3953), (1483, 3955), ROAD_EAST[0]], 3),
    ([(1444, 3916), (1445, 3909), ROAD_SOUTH[0]], 3),
    ([(1320, 3928), (1370, 3928), (1396, 3933), (1420, 3935)], 3),
    ([(1425, 3949), TRAIL_NORTH_BEACH[0]], 2),
    ([(1423, 3925), TRAIL_SOUTH_BEACH[0]], 2),
    ([(1460, 3934), (1472, 3930), (1482, 3928)], 2),
    ([(1454, 3922), (1464, 3911), (1474, 3894)], 2),
    ([(1467, 3953), (1471, 3966)], 2),
    ([(1433, 3955), (1424, 3966), (1424, 3972)], 2),
    ([(1431, 3918), (1425, 3909), (1416, 3904)], 2),
    ([(1396, 3933), (1396, 3946)], 1.5),
    ([(1396, 3933), (1394, 3920)], 1.5),
]
ALL_ROADS = [
    *VILLAGE_LANES,
    (ROAD_NORTH, 4.5),
    (ROAD_EAST, 5.0),
    (ROAD_SOUTH, 4.5),
    (TRAIL_NORTH_BEACH, 3.8),
    (TRAIL_SOUTH_BEACH, 3.8),
    (ROAD_NORTH_FARM_SPUR, 3.5),
    (ROAD_SOUTH_FARM_SPUR, 3.5),
]

# Stage 1 playable tile set (x, y) — ~140 tiles covering all Stage 1 POIs + 1-tile closure border
def stage1_tiles():
    keys = set()
    # South Beach, Smuggler's Rest (4_10), Ebbrock (3_10), SE Gate (12_13)
    for y in range(9, 14):
        for x in range(2, 14):
            keys.add((x, y))
    # South Farms (7_14..10_17) & South Beach
    for y in range(14, 19):
        for x in range(4, 14):
            keys.add((x, y))
    # Pebblewick (6_20..7_20), Open Meadow (8_20), East Gate (12_20)
    for y in range(19, 22):
        for x in range(5, 14):
            keys.add((x, y))
    # North Farms (7_22..10_25), Redjaw burrows (8_25..9_25), NE Gate (11_26)
    for y in range(22, 27):
        for x in range(4, 14):
            keys.add((x, y))
    # North Beach & Moonpool Basin (7_31)
    for y in range(27, 34):
        for x in range(4, 11):
            keys.add((x, y))
    return sorted(keys, key=lambda k: (k[1], k[0]))

STAGE1_SET = set(stage1_tiles())

def is_outer_closure(e, n, in_stage1=False):
    """Cliff/border closure around the Stage 1 authored frontier so players cannot
    wander into unbuilt Stage 2/3 areas or off the tile grid."""
    if not in_stage1:
        return False
    gx = int(e // TILE)
    gy = int(n // TILE)
    lx = e - gx * TILE
    ln = n - gy * TILE
    # If neighbour in a direction is NOT in STAGE1_SET (and not ocean), close with cliff
    margin = 14.0
    if (gx, gy + 1) not in STAGE1_SET and ln > TILE - margin:
        return True
    if (gx, gy - 1) not in STAGE1_SET and ln < margin:
        return True
    if (gx + 1, gy) not in STAGE1_SET and lx > TILE - margin:
        return True
    if (gx - 1, gy) not in STAGE1_SET and lx < margin:
        # West edge is ocean; keep it water rather than cliff
        return False
    # Frontier gate cliffs blocking onward roads in Stage 1:
    # 1. East Gate at x >= 2418 (tile 12_20)
    if e >= 2418.0 and 1800.0 <= n <= 5150.0:
        return True
    # 2. NE Gate beyond North Farms (n >= 5070 and e >= 1980)
    if n >= 5070.0 and e >= 1980.0:
        return True
    # 3. SE Gate beyond South Farms (n <= 2640 and e >= 1880)
    if n <= 2640.0 and e >= 1880.0:
        return True
    # 4. Far North headland above Moonpool Basin (n >= 6240)
    if n >= 6240.0 and e > coast_x(n) + 12.0:
        return True
    # 5. Far South cliff below Smuggler's Rest (n <= 1870)
    if n <= 1870.0 and e > coast_x(n) + 12.0:
        return True
    return False

def is_water_at(e, n):
    """Returns True if (e, n) is sea, Moonpool lagoon, creek, or river."""
    # Ebbrock islet (offshore W of South Beach)
    if dist((e, n), EBBROCK_CTR) < 28.0:
        return False
    # Moonpool Basin circular tidal lagoon (radius 44 m) with central islet (radius 13 m)
    d_moon = dist((e, n), MOONPOOL_CTR)
    if d_moon < 44.0:
        if d_moon < 13.0:
            return False  # Central islet where Seren stands
        return True
    # Moonpool western mouth opening to the sea
    if 6018.0 <= n <= 6078.0 and e < MOONPOOL_CTR[0] - 26.0:
        return True
    # Western ocean
    cx = coast_x(n)
    if e < cx:
        return True
    # Smuggler's Rest small tidal cove bay (west of Smuggler's Rest beach)
    if dist((e, n), (858.0, 2038.0)) < 20.0:
        return True
    # Coastal creek in tile 10_19 (for Pathfinding-1 ReedGap concealed way)
    if 3660.0 <= n <= 3785.0:
        creek_x = 2020.0 + 10.0 * math.sin((n - 3660.0) / 35.0)
        if abs(e - creek_x) < 6.5:
            return True
    # Aroo's River (macro canvas, east of Stage 1 gates)
    if 0.0 <= n <= 6050.0:
        rx = aroo_river_x(n)
        rw = 52.0 if n > 2400.0 else 70.0
        if abs(e - rx) < rw:
            return True
    # Saint Jonn's River tributary
    if 4200.0 <= n <= 6450.0:
        sx = st_jonn_river_x(n)
        if abs(e - sx) < 34.0:
            return True
    # Tamarak marsh pools (macro canvas)
    if dist((e, n), (4320.0, 1740.0)) < 210.0:
        if math.sin(e / 42.0) * math.cos(n / 42.0) > -0.15:
            return True
    # Northern lakes (Talon Bend / Keg Lake / Crosswind / Mudpool / Longreach on macro)
    lakes = [
        ((4780, 6460), 170, 110),  # Talon Bend
        ((4950, 7020), 210, 150),  # Keg Lake
        ((4850, 7480), 190, 130),  # Crosswind
        ((5150, 7820), 180, 120),  # Mudpool
        ((5550, 8180), 340, 210),  # Longreach
    ]
    for (lx, ly), rx, ry in lakes:
        if ((e - lx) / rx) ** 2 + ((n - ly) / ry) ** 2 < 1.0:
            return True
    return False

def relief_height(e, n):
    """Smooth regional elevation in metres (0..64 m), keeping sea/beaches/rivers low."""
    if is_water_at(e, n):
        return 0.0
    cx = coast_x(n)
    inland = max(0.0, e - cx)

    # Keep Ebbrock low rocky shelf (0.6 m)
    if dist((e, n), EBBROCK_CTR) < 34.0:
        return 0.6 * smoothstep(28.0, 16.0, dist((e, n), EBBROCK_CTR))

    # Keep Moonpool Basin rim level at 0.0 m so the two stones & causeway sit flat
    d_moon = dist((e, n), MOONPOOL_CTR)
    if d_moon < 78.0:
        return 0.0

    # Keep Smuggler's Rest cove flat at 0.0 m
    if dist((e, n), SMUGGLER_CTR) < 55.0:
        return 0.0

    # Keep ReedGap creek banks level
    if 3640.0 <= n <= 3805.0 and abs(e - 2020.0) < 28.0:
        return 6.0

    # Base coastal shelf climb: flat on beach (inland < 28 m), gentle rise into Pebblewick & farms
    shelf = 8.0 * smoothstep(28.0, 260.0, inland)
    # Rolling hills inland
    undul = (
        2.6 * math.sin(e / 340.0 + 0.4) * math.cos(n / 390.0 - 0.3)
        + 1.4 * math.sin(e / 160.0 + 1.7) * math.sin(n / 180.0 + 0.8)
    ) * smoothstep(45.0, 240.0, inland)

    # Cedarhearth northern highlands (NE)
    cedar = 26.0 * math.exp(-(((e - 3850.0) / 1100.0) ** 2 + ((n - 6750.0) / 1150.0) ** 2))
    # North Beach coastal bluff (good vantage overlooking Moonpool & sea!)
    bluff = 9.0 * math.exp(-(((e - 1460.0) / 210.0) ** 2 + ((n - 5250.0) / 280.0) ** 2))
    # The Blackspruce eastern mountains (visible in the vista!)
    spruce_mtn = 42.0 * smoothstep(5200.0, 6650.0, e) * (0.65 + 0.35 * math.sin(n / 520.0 + 1.0))

    h = shelf + undul + cedar + bluff + spruce_mtn

    # Carve Aroo's River valley smoothly
    if 0.0 <= n <= 6050.0:
        d_aroo = abs(e - aroo_river_x(n))
        river_bed = 1.5 + 8.5 * smoothstep(1700.0, 5800.0, n)
        valley = smoothstep(55.0, 320.0, d_aroo)
        h = river_bed + (h - river_bed) * valley

    # Tamarak wetland basin stays low
    d_tam = dist((e, n), (4320.0, 1740.0))
    if d_tam < 600.0:
        t = smoothstep(220.0, 600.0, d_tam)
        h = 1.2 + (h - 1.2) * t

    # Keep Pebblewick Village Green gently sloped (4.0 m at font, ~1 m at pier)
    d_peb = dist((e, n), FONT_POS)
    if d_peb < 130.0:
        t = smoothstep(45.0, 130.0, d_peb)
        target = 4.0 + (e - FONT_POS[0]) * 0.015
        h = target * (1.0 - t) + h * t

    # Keep open test meadow (8_20..8_21 seam at 4032 N) flat at 7.0 m for mechanics & edge tests
    dx_open = max(0.0, abs(e - 1655.0) - 36.0)
    dy_open = max(0.0, abs(n - 3995.0) - 72.0)
    d_open = math.hypot(dx_open, dy_open)
    if d_open < 30.0:
        t = smoothstep(0.0, 30.0, d_open)
        h = 7.0 * (1.0 - t) + h * t

    # Taper cleanly to 0 near water
    coast_t = smoothstep(14.0, 52.0, inland)
    h *= coast_t
    return max(0.0, min(RELIEF_HIGHEST - 0.5, h))

def ground_kind_at(e, n, in_stage1=False):
    """Returns palette RGB colour for (e, n)."""
    if is_water_at(e, n):
        return COL_WATER
    if is_outer_closure(e, n, in_stage1):
        return COL_CLIFF

    # Smuggler's Rest rock walls enclosing cove except NE entrance
    d_smug = dist((e, n), SMUGGLER_CTR)
    if 32.0 <= d_smug <= 48.0:
        ang = math.atan2(n - SMUGGLER_CTR[1], e - SMUGGLER_CTR[0])
        # Leave NE entrance open (ang ~ 0.4..1.25 rad) and W beach open (ang > 2.3 or < -2.3)
        if not (0.25 <= ang <= 1.35 or abs(ang) > 2.25):
            return COL_CLIFF

    # Pebblewick Village Green & ring road (faithful to pebblewick.jpg)
    d_font = dist((e, n), FONT_POS)
    if d_font < 5.5:
        return COL_COBBLES  # Stone paving around the fountain
    if 17.5 <= d_font <= 22.5:
        return COL_EARTH    # Village green ring road
    if dist((e, n), (1492.0, 3928.0)) < 14.0:
        return COL_EARTH    # Fighter's drill yard sand/earth circle

    # Dirt roads & coastal trails
    for poly, half_w in ALL_ROADS:
        if dist_to_polyline(e, n, poly) <= half_w:
            return COL_EARTH

    # Sandy beaches along the western coast, Moonpool rim, and Ebbrock
    cx = coast_x(n)
    if e - cx < 26.0 and n < 6300.0:
        return COL_SAND
    if dist((e, n), MOONPOOL_CTR) < 54.0:
        return COL_SAND
    if dist((e, n), EBBROCK_CTR) < 28.0:
        return COL_SAND if dist((e, n), EBBROCK_CTR) > 15.0 else COL_GRASS

    # Cultivated earth strips in North Farms & South Farms
    farm_plots = [
        # North Farms (7_22..10_25)
        (1460, 4240, 1620, 4340), (1680, 4280, 1840, 4400),
        (1480, 4440, 1640, 4560), (1700, 4460, 1880, 4600),
        (1520, 4640, 1700, 4780), (1760, 4680, 1940, 4820),
        (1580, 4820, 1740, 4920),
        # South Farms (7_14..10_17)
        (1460, 3520, 1630, 3640), (1690, 3500, 1870, 3620),
        (1480, 3300, 1650, 3420), (1710, 3260, 1890, 3380),
        (1540, 3060, 1720, 3180), (1770, 3020, 1940, 3140),
        (1600, 2840, 1780, 2960),
    ]
    for x0, y0, x1, y1 in farm_plots:
        if x0 <= e <= x1 and y0 <= n <= y1:
            # Leave narrow grass furrows/paths between strips
            if int((n - y0) / 8.0) % 2 == 0 or (e - x0) < 4 or (x1 - e) < 4:
                return COL_EARTH

    # Cliffs on steep Blackspruce mountains (macro)
    if e > 6100.0 and relief_height(e, n) > 36.0:
        return COL_CLIFF

    return COL_GRASS

# ---------------------------------------------------------------------------
# Godot .tscn Writer Helpers
# ---------------------------------------------------------------------------

UID_CACHE = {}

def read_uid(res_path):
    if res_path in UID_CACHE:
        return UID_CACHE[res_path]
    rel = res_path.replace("res://", "")
    full = GAME / rel
    uid = ""
    if full.exists():
        # Check .uid file first (for scripts)
        uid_file = Path(str(full) + ".uid")
        if uid_file.exists():
            uid = uid_file.read_text().strip()
        else:
            head = full.read_text(errors="ignore")[:300]
            m = re.search(r'uid="(uid://[^"]+)"', head)
            if m:
                uid = m.group(1)
    UID_CACHE[res_path] = uid
    return uid

def stable_uid(seed_str):
    h = hashlib.sha256(seed_str.encode()).hexdigest()
    chars = "0123456789abcdefghijklmnopqrstuvwxyz"
    val = int(h[:16], 16)
    out = []
    for _ in range(13):
        out.append(chars[val % 36])
        val //= 36
    return "uid://" + "".join(out)

def stable_node_id(seed_str):
    h = hashlib.md5(seed_str.encode()).hexdigest()
    return (int(h[:8], 16) % 2000000000) + 1000

class TileBuilder:
    def __init__(self, gx, gy):
        self.gx = gx
        self.gy = gy
        self.ox = gx * TILE
        self.oy = gy * TILE
        self.props = []    # (name, res_path, lx, y, ln, yaw_deg, scale, extras_dict)
        self.markers = []  # (name, res_path, lx, y, ln, yaw_deg, extras_dict)
        self._counts = {}

    def _uniq(self, prefix):
        self._counts[prefix] = self._counts.get(prefix, 0) + 1
        return f"{prefix}{self._counts[prefix]}"

    def add_prop(self, res_path, e, n, yaw_deg=0.0, scale=1.0, name=None, y_override=None, extras=None):
        lx = e - self.ox
        ln = n - self.oy
        if not (0.5 <= lx <= TILE - 0.5 and 0.5 <= ln <= TILE - 0.5):
            return
        y = relief_height(e, n) if y_override is None else y_override
        stem = Path(res_path).stem.title().replace("_", "")
        nm = name if name else self._uniq(stem)
        self.props.append((nm, res_path, lx, y, ln, yaw_deg, scale, extras or {}))

    def add_marker(self, kind, e, n, name, yaw_deg=0.0, extras=None):
        lx = e - self.ox
        ln = n - self.oy
        if not (0.5 <= lx <= TILE - 0.5 and 0.5 <= ln <= TILE - 0.5):
            return
        y = relief_height(e, n)
        res_path = f"res://world/markers/{kind}.tscn"
        self.markers.append((name, res_path, lx, y, ln, yaw_deg, extras or {}))

    def write_tscn(self, path):
        res_paths = ["res://world/tile.gd"]
        for _, rp, *_ in self.props:
            if rp not in res_paths:
                res_paths.append(rp)
        for _, rp, *_ in self.markers:
            if rp not in res_paths:
                res_paths.append(rp)

        ext_ids = {}
        lines = [f'[gd_scene format=3 uid="{stable_uid(f"tile:{self.gx}_{self.gy}")}"]', ""]
        for idx, rp in enumerate(res_paths, start=1):
            eid = f"{idx}_r{idx}"
            ext_ids[rp] = eid
            rtype = "Script" if rp.endswith(".gd") else "PackedScene"
            uid = read_uid(rp)
            uid_attr = f' uid="{uid}"' if uid else ""
            lines.append(f'[ext_resource type="{rtype}"{uid_attr} path="{rp}" id="{eid}"]')

        lines.append("")
        tid = stable_node_id(f"root:{self.gx}_{self.gy}")
        lines.append(f'[node name="Tile" type="Node3D" unique_id={tid}]')
        lines.append(f'script = ExtResource("{ext_ids["res://world/tile.gd"]}")')
        lines.append("")
        lines.append(f'[node name="Props" type="Node3D" parent="." unique_id={stable_node_id(f"props:{self.gx}_{self.gy}")}]')

        for nm, rp, lx, y, ln, yaw, sc, extras in self.props:
            rad = math.radians(yaw)
            c, s = math.cos(rad) * sc, math.sin(rad) * sc
            nid = stable_node_id(f"p:{self.gx}_{self.gy}:{nm}")
            lines.append("")
            lines.append(f'[node name="{nm}" type="Node3D" parent="Props" unique_id={nid} instance=ExtResource("{ext_ids[rp]}")]')
            lines.append(f"transform = Transform3D({c:.5f}, 0, {s:.5f}, 0, {sc:.5f}, 0, {-s:.5f}, 0, {c:.5f}, {lx:.2f}, {y:.2f}, {-ln:.2f})")
            for k, v in extras.items():
                if isinstance(v, str):
                    lines.append(f'{k} = "{v}"')
                elif isinstance(v, bool):
                    lines.append(f'{k} = {"true" if v else "false"}')
                else:
                    lines.append(f"{k} = {v}")

        if self.markers:
            lines.append("")
            lines.append(f'[node name="Markers" type="Node3D" parent="." unique_id={stable_node_id(f"markers:{self.gx}_{self.gy}")}]')
            for nm, rp, lx, y, ln, yaw, extras in self.markers:
                rad = math.radians(yaw)
                c, s = math.cos(rad), math.sin(rad)
                nid = stable_node_id(f"m:{self.gx}_{self.gy}:{nm}")
                lines.append("")
                lines.append(f'[node name="{nm}" type="Node3D" parent="Markers" unique_id={nid} instance=ExtResource("{ext_ids[rp]}")]')
                lines.append(f"transform = Transform3D({c:.5f}, 0, {s:.5f}, 0, 1, 0, {-s:.5f}, 0, {c:.5f}, {lx:.2f}, {y:.2f}, {-ln:.2f})")
                for k, v in extras.items():
                    if isinstance(v, str):
                        lines.append(f'{k} = "{v}"')
                    elif isinstance(v, bool):
                        lines.append(f'{k} = {"true" if v else "false"}')
                    else:
                        lines.append(f"{k} = {v}")

        path.write_text("\n".join(lines) + "\n")


# ---------------------------------------------------------------------------
# POI Placement (Pebblewick, Farms, Beaches, Moonpool, Smuggler's Rest, Ebbrock, Gates)
# ---------------------------------------------------------------------------

def populate_world(builders):
    def get_b(e, n):
        return builders.get((int(e // TILE), int(n // TILE)))

    def prop(rp, e, n, yaw=0.0, sc=1.0, name=None, y=None, extras=None):
        b = get_b(e, n)
        if b:
            b.add_prop(rp, e, n, yaw, sc, name, y, extras)

    def marker(kind, e, n, name, yaw=0.0, extras=None):
        b = get_b(e, n)
        if b:
            b.add_marker(kind, e, n, name, yaw, extras)

    # ------------------------------------------------------------------
    # 1. PEBBLEWICK (faithful to docs/art/concepts/maps/pebblewick.jpg)
    # ------------------------------------------------------------------
    # Village Green & Font (7_20 centre: 1440, 3936)
    marker("font",    1440.0, 3936.0, "PebblewickFont", extras={"raised_basin": True})
    marker("arrival", 1438.5, 3934.5, "PebblewickArrival")
    prop("res://props/village/fountain.tscn", 1440.0, 3936.0, 0, 1.0, "VillageFountain", extras={"walk_through": True})
    marker("resident", 1439.5, 3938.2, "Sella", 0, {"resident": "care"})

    # Healer's Moonstone Shrine (NE edge of Village Green)
    prop("res://props/buildings/shrine_gazebo.tscn", 1451.0, 3944.0, -30, 1.45, "MoonstoneShrine")
    marker("resident", 1448.0, 3941.5, "Ena",   0, {"resident": "spring"})
    marker("resident", 1454.5, 3942.0, "Tovin", 0, {"resident": "hospice"})
    marker("resident", 1451.5, 3949.5, "Maud",  0, {"resident": "bonesetter"})

    # Two planted crescents frame the Font, leaving the cardinal paths
    # and the diagonal sightline to the moonstone clear.
    def grove(e, n, tree, scale):
        prop(f"res://props/trees/{tree}.tscn", e, n, (e * 17) % 360, scale)
        for i, (dx, dn, plant, size) in enumerate([
            (-1.2, 0.6, "shrub_a", 1.25), (1.1, 0.1, "shrub_b", 1.6),
            (0.3, -0.9, "fern_c", 1.7), (-1.1, -1, "celandine", 1.8),
            (1.9, -0.7, "dandelions", 1.9),
        ]):
            prop(f"res://props/plants/{plant}.tscn", e + dx, n + dn,
                 i * 73, size, extras={"walk_through": True})

    for x, z, yaw in [(1434, 3941, 45), (1446, 3931, -135), (1448, 3934, -110)]:
        prop("res://props/village/bench.tscn", x, z, yaw, 1.55)
    grove(1432, 3944, "birch_a", 1.22)
    grove(1429, 3942, "spruce_c", 0.78)
    grove(1449, 3929, "birch_a", 0.88)
    grove(1426, 3929, "spruce_b", 0.9)
    grove(1458, 3956, "spruce_a", 1.18)
    grove(1462, 3959, "birch_a", 1.05)
    grove(1479, 3900, "spruce_c", 1.08)
    grove(1464, 3890, "birch_a", 0.92)
    grove(1390, 3947, "birch_a", 0.92)
    grove(1391, 3963, "spruce_c", 1.1)
    grove(1384, 3909, "birch_a", 1.12)
    grove(1416, 3882, "spruce_a", 1.15)
    grove(1436, 3985, "birch_a", 0.8)
    grove(1491, 3968, "spruce_b", 1.22)
    grove(1489, 3901, "birch_a", 1.34)
    grove(1370, 3936, "birch_a", 1.24)
    grove(1381, 3921, "spruce_b", 1.1)
    for x, z, yaw in [(1436, 3952, 20), (1456, 3941, 90), (1424, 3938, -70),
                      (1440, 3920, 160), (1478, 3949, 35)]:
        prop("res://props/village/signpost.tscn", x, z, yaw, 1.35)

    # The Salt and Lantern Tavern (NE of Village Green)
    prop("res://props/buildings/tavern.tscn", 1474.0, 3978.0, -15, 1.65, "SaltAndLantern")
    prop("res://props/village/picnic_table.tscn", 1485.0, 3967.0, -15)
    prop("res://props/goods/wine_barrel.tscn", 1466.0, 3972.0, 0)
    prop("res://props/goods/barrel_a.tscn",    1467.5, 3971.0, 20)
    prop("res://props/goods/lantern.tscn",     1470.0, 3969.5, 0)
    marker("resident", 1471.0, 3966.0, "Orris", 0, {"resident": "host"})

    # Unofficial Mayor's House (NW of Village Green) + Notice Board + Fenced Garden
    prop("res://props/buildings/cottage_b.tscn", 1424.0, 3982.0, 12, 1.5, "MayorsHouse")
    prop("res://props/village/signpost.tscn",    1420.0, 3968.0, 20, 1.0, "NoticeBoard")
    def fence(x, z, yaw, count):
        angle = math.radians(yaw)
        for i in range(count):
            prop("res://props/village/fence_wood.tscn",
                 x + i * 3 * math.cos(angle), z + i * 3 * math.sin(angle), yaw, 1.12)

    fence(1387, 3946, 90, 7)
    fence(1387, 3919, 90, 2)
    fence(1387, 3904, 90, 5)
    fence(1409, 3994, 0, 9)
    fence(1408, 3976, 90, 6)
    fence(1410, 3975, 0, 3)
    fence(1400, 3881, -10, 14)
    fence(1399, 3882, 90, 5)
    fence(1441, 3875, 90, 5)
    for x, z in [(1412, 3982), (1412, 3985), (1412, 3988), (1420, 3888), (1420, 3891)]:
        for i in range(4):
            prop("res://props/plants/fern_a.tscn", x + 1.4 * i, z, i * 30, 1.5,
                 extras={"walk_through": True})

    # Starter Fighter's Yard (E of Village Green)
    prop("res://props/village/archery_range.tscn", 1495.0, 3934.0, -90, 1.0, "FightersArchery")
    prop("res://props/village/anvil_bench.tscn",   1485.0, 3922.0, 15)
    prop("res://props/village/grindstone.tscn",    1488.0, 3920.0, 30)
    # Continuous curved fence ring around Fighter's Yard (opening W toward green)
    for deg in range(-140, 145, 12):
        rad = math.radians(deg)
        fx = 1492.0 + math.cos(rad) * 14.5
        fy = 3928.0 + math.sin(rad) * 14.5
        prop("res://props/village/fence_wood.tscn", fx, fy, deg + 90, 1.13)
    marker("resident", 1484.0, 3931.0, "Kest", 0, {"resident": "guard"})
    marker("resident", 1484.0, 3926.0, "Orla", 0, {"resident": "captain"})
    marker("resident", 1491.0, 3921.0, "Hale", 0, {"resident": "drillmaster"})

    # Adventurer Tents & Campfire (SE of Village Green)
    prop("res://props/village/lit_campfire.tscn", 1474.0, 3894.0, 0, 1.5, "AdventurerCampfire")
    prop("res://props/village/tent_a.tscn",   1467.0, 3897.0, -40, 1.65)
    prop("res://props/village/tent_b.tscn",   1481.0, 3897.0, 35, 1.65)
    prop("res://props/village/tent_a.tscn",   1469.0, 3888.0, -135, 1.65)
    prop("res://props/village/tent_b.tscn",   1479.0, 3888.0, 130, 1.65)
    prop("res://props/village/stool.tscn",    1471.8, 3894.5, 0)
    prop("res://props/village/stool.tscn",    1476.2, 3892.5, 30)
    prop("res://props/goods/crate_a.tscn",    1479.0, 3896.0, 15)
    prop("res://props/wood/log_stack.tscn",   1486.0, 3893.0, 20)
    marker("resident", 1468.0, 3901.0, "Bram", 0, {"resident": "master"})

    # Fisher & Town Cottages (W & S of Village Green)
    prop("res://props/buildings/cottage_a.tscn", 1396.0, 3955.0, 75, 1.65, "WestCottageNorth")
    prop("res://props/buildings/cottage_c.tscn", 1394.0, 3912.0, 100, 1.65, "WestCottageSouth")
    prop("res://props/buildings/cottage_a.tscn", 1408.0, 3888.0, 65, 1.65, "SouthCottageWest")
    prop("res://props/buildings/cottage_c.tscn", 1432.0, 3884.0, 10, 1.65, "SouthCottageEast")
    prop("res://props/village/well.tscn",         1416.0, 3902.0, 0)
    prop("res://props/village/market_stall.tscn", 1412.0, 3922.0, 90)
    prop("res://props/village/cart.tscn",         1405.0, 3926.0, 25)
    prop("res://props/goods/barrel_b.tscn",       1411.0, 3919.0, 0)
    prop("res://props/goods/crate_b.tscn",        1414.0, 3925.0, 15)
    marker("resident", 1415.5, 3922.0, "Nib", 0, {"resident": "factor"})
    marker("resident", 1428.0, 3892.0, "Vey", 0, {"resident": "loom"})

    # West Pier & Shore (Tile 6_20: 1152..1344)
    # Walkable pier deck over water dressed with flush wooden planks
    prop("res://props/grey/pier.tscn", 1308.0, 3928.0, 90, 1.0, "WestPierDeck", y=0.25, extras={"length": 34.0, "width": 4.2})
    for px in range(1293, 1324, 3):
        prop("res://props/coastal/pier_planks.tscn", float(px), 3928.0, 90, 1.35, y=0.56)
    prop("res://props/coastal/rowboat_a.tscn", 1302.0, 3934.0, 82, 1.65, y=-0.35)
    prop("res://props/coastal/rowboat_b.tscn", 1306.0, 3922.0, 96, 1.65, y=-0.35)
    prop("res://props/coastal/fish_rack.tscn", 1331.0, 3934.0, 75, 1.65)
    prop("res://props/coastal/fish_rack.tscn", 1333.0, 3937.0, 80, 1.65)
    prop("res://props/goods/barrel_a.tscn",    1331.0, 3923.0, 0)
    prop("res://props/goods/crate_a.tscn",     1333.0, 3921.5, 25)
    prop("res://props/goods/bucket_a.tscn",    1335.0, 3932.0, 0)
    prop("res://props/rocks/shore_rocks_a.tscn", 1318.0, 3962.0, 15)
    prop("res://props/rocks/coast_rock.tscn",    1314.0, 3892.0, -20)
    prop("res://props/goods/crate_b.tscn",   1328.0, 3933.0, 15, 1.4)
    prop("res://props/goods/barrel_b.tscn",  1329.5, 3933.5, 50, 1.3)
    prop("res://props/village/cart.tscn",    1337.0, 3922.0, 65, 1.35)
    marker("resident", 1333.0, 3930.0, "Tarn", 0, {"resident": "quay"})
    marker("resident", 1338.0, 3855.0, "Ula",  0, {"resident": "reed"})

    # Starter granary rats just NE of Pebblewick (immediate starter hunt; MaltYardRats for tests)
    marker("den", 1510.0, 3985.0, "MaltYardRats", 0, {"creature": "rat", "count": 4, "variant": "rat"})
    marker("den", 1530.0, 3890.0, "SouthYardRats", 0, {"creature": "rat", "count": 3, "variant": "rat"})

    # Framing birch & spruce trees around Pebblewick
    peb_trees = [
        ("birch_a", 1378, 3985), ("spruce_a", 1388, 4008), ("birch_a", 1452, 4012),
        ("spruce_b", 1506, 3992), ("spruce_a", 1518, 3955), ("birch_a", 1516, 3902),
        ("spruce_c", 1495, 3868), ("birch_a", 1445, 3856), ("spruce_a", 1384, 3872),
    ]
    for kind, tx, ty in peb_trees:
        prop(f"res://props/trees/{kind}.tscn", tx, ty, (tx * 13) % 360)

    # ------------------------------------------------------------------
    # 2. NORTH FARMS (7_22..10_25) + REDJAW HIVE BURROW MOUNDS
    # ------------------------------------------------------------------
    prop("res://props/buildings/cottage_a.tscn", 1510.0, 4370.0, 15, 1.0, "NorthFarmhouse1")
    prop("res://props/buildings/cottage_c.tscn", 1740.0, 4620.0, -25, 1.0, "NorthFarmhouse2")
    prop("res://props/village/well.tscn",        1522.0, 4366.0, 0)
    prop("res://props/village/cart.tscn",        1725.0, 4615.0, 40)
    prop("res://props/village/signpost.tscn",    1568.0, 4348.0, 0)
    for i in range(6):
        prop("res://props/village/fence_wood.tscn", 1480.0 + i * 12.0, 4435.0, 0)
        prop("res://props/village/fence_wood.tscn", 1700.0 + i * 12.0, 4605.0, 0)
    marker("den", 1545.0, 4290.0, "RyeBarnRats",     0, {"creature": "rat",  "count": 4, "variant": "barn_rat"})
    marker("den", 1760.0, 4350.0, "NorthFarmHares",  0, {"creature": "hare", "count": 4, "variant": "field_hare: 5, jack_hare: 1"})
    marker("den", 1620.0, 4690.0, "UpperFarmHares",  0, {"creature": "hare", "count": 3, "variant": "field_hare: 3, jack_hare: 1"})
    marker("den", 1840.0, 4740.0, "NorthEdgeStoats", 0, {"creature": "stoat","count": 3, "variant": "reed_stoat"})

    # Stubbed surface Redjaw Hive burrow entrances (north edge of North Farms, 8_25..9_25)
    burrows = [
        (1640.0, 4945.0, 1.3), (1652.0, 4952.0, 1.0), (1665.0, 4938.0, 1.15),
        (1810.0, 4960.0, 1.4), (1825.0, 4950.0, 1.05), (1838.0, 4966.0, 1.2),
    ]
    for idx, (bx, by, bsc) in enumerate(burrows, start=1):
        prop("res://props/rocks/burrow_mound.tscn", bx, by, idx * 53, bsc, f"RedjawBurrow{idx}")
        prop("res://props/rocks/mossy_rock_b.tscn", bx + 2.6, by - 1.5, idx * 37, 0.9)
    prop("res://props/village/signpost.tscn", 1720.0, 4920.0, 15, 1.0, "RedjawWarningSign")
    marker("den", 1730.0, 4950.0, "HighNorth", 0, {"creature": "bristleback", "count": 2, "variant": "pale_bristleback"})

    # ------------------------------------------------------------------
    # 3. SOUTH FARMS (7_14..10_17) + HIDDEN REDJAW ROCKY CRACK
    # ------------------------------------------------------------------
    prop("res://props/buildings/cottage_c.tscn", 1520.0, 3450.0, 160, 1.0, "SouthFarmhouse1")
    prop("res://props/buildings/cottage_a.tscn", 1750.0, 3210.0, -140, 1.0, "SouthFarmhouse2")
    prop("res://props/village/well.tscn",        1534.0, 3446.0, 0)
    prop("res://props/village/cart.tscn",        1738.0, 3200.0, -30)
    for i in range(6):
        prop("res://props/village/fence_wood.tscn", 1480.0 + i * 12.0, 3515.0, 0)
        prop("res://props/village/fence_wood.tscn", 1710.0 + i * 12.0, 3255.0, 0)
    # Hidden narrow rocky crack between two fields in South Farms (9_15)
    prop("res://props/rocks/rock_face_b.tscn",  1842.0, 2948.0, 20, 0.9, "HiddenCrackRockW")
    prop("res://props/rocks/rock_face_b.tscn",  1850.0, 2944.0, -155, 0.9, "HiddenCrackRockE")
    prop("res://props/rocks/burrow_mound.tscn", 1846.0, 2946.0, 45, 0.75, "SouthFarmsCrack")
    prop("res://props/plants/shrub_a.tscn",     1844.0, 2941.0, 10)
    prop("res://props/plants/fern_a.tscn",      1849.0, 2940.0, 70)

    # South Farms & East Crossroads dens (keep stable den ids FarmEdge, ReedSouth, ReedPond)
    marker("den", 1780.0, 3860.0, "FarmEdge",        0, {"creature": "bristleback", "count": 1, "variant": "bristleback"})
    marker("den", 1780.0, 3560.0, "ReedSouth",       0, {"creature": "bristleback", "count": 1, "variant": "bristleback"})
    marker("den", 1815.0, 3545.0, "ReedPond",        0, {"creature": "bristleback", "count": 1, "variant": "bristleback"})
    marker("den", 1570.0, 3560.0, "SouthFarmHares",  0, {"creature": "hare",  "count": 4, "variant": "field_hare"})
    marker("den", 1790.0, 3330.0, "SouthFarmStoats", 0, {"creature": "stoat", "count": 3, "variant": "reed_stoat: 4, dusk_stoat: 1"})
    marker("den", 1680.0, 2910.0, "SouthEdgeBeasts", 0, {"creature": "bristleback", "count": 2, "variant": "bristleback: 3, pale_bristleback: 1"})

    # ------------------------------------------------------------------
    # 4. NORTH BEACH -> MOONPOOL BASIN (NW, ~6.3 min coastal walk)
    # ------------------------------------------------------------------
    prop("res://props/wood/log_fallen.tscn",     1222.0, 4340.0, 35)
    prop("res://props/village/campfire.tscn",    1228.0, 4344.0, 0)
    prop("res://props/village/tent_a.tscn",      1234.0, 4348.0, -45)
    prop("res://props/village/signpost.tscn",    1236.0, 4334.0, 10)
    marker("den", 1185.0, 4440.0, "ShingleCrabs", 0, {"creature": "crab", "count": 3, "variant": "shingle_crab"})

    prop("res://props/rocks/shore_rocks_a.tscn", 1105.0, 4840.0, 20)
    prop("res://props/rocks/coast_rock.tscn",    1118.0, 4862.0, -40)
    prop("res://props/village/signpost.tscn",    1132.0, 4850.0, 0)
    marker("den", 1122.0, 4910.0, "NorthBeachCrabs2", 0, {"creature": "crab", "count": 3, "variant": "shingle_crab: 4, cove_crab: 1"})

    prop("res://props/rocks/standing_stone_b.tscn", 1158.0, 5360.0, 15)
    prop("res://props/trees/birch_a.tscn",          1172.0, 5372.0, 40)
    prop("res://props/trees/birch_a.tscn",          1176.0, 5348.0, 120)
    prop("res://props/village/signpost.tscn",       1152.0, 5352.0, -10)
    marker("den", 1140.0, 5480.0, "NorthBeachHares", 0, {"creature": "hare", "count": 3, "variant": "dune_hare"})

    prop("res://props/rocks/shore_rocks_b.tscn", 1245.0, 5760.0, 30)
    prop("res://props/village/signpost.tscn",    1272.0, 5775.0, -25)
    marker("den", 1260.0, 5830.0, "MoonpoolCrabs", 0, {"creature": "crab", "count": 3, "variant": "shingle_crab"})

    # Moonpool Basin (7_31, centre 1440, 6048) — 0.40 Cooperative Two-Stone Lagoon
    # Causeway runs south-to-north (yaw=90: way.a on south shore at 6000 N, way.b on islet at 6040 N).
    marker("site", 1440.0, 6048.0, "LagoonCentre", 0, {"site": "lagoon", "part": "centre"})
    marker("site", 1412.0, 6008.0, "WestStone",    0, {"site": "lagoon", "part": "stone"})
    marker("site", 1468.0, 6008.0, "EastStone",    0, {"site": "lagoon", "part": "stone"})
    marker("site", 1440.0, 5994.0, "LagoonSpring", 0, {"site": "lagoon", "part": "spring"})
    marker("way",  1440.0, 6020.0, "Causeway", 90, {"site": "lagoon", "rank": 1, "length": 40.0, "width": 4.2})
    marker("resident", 1440.0, 6045.0, "Seren", 0, {"resident": "tidekeeper"})
    prop("res://props/rocks/standing_stone_a.tscn", 1434.0, 6053.0, 20)
    prop("res://props/rocks/standing_stone_b.tscn", 1446.0, 6053.0, -35)
    prop("res://props/rocks/coast_rock.tscn",       1498.0, 6076.0, 45)
    prop("res://props/rocks/coast_rock.tscn",       1498.0, 6020.0, -15)

    # ------------------------------------------------------------------
    # 5. SOUTH BEACH -> SMUGGLER'S REST (SW, ~5.9 min) & EBBROCK (~6.8 min)
    # ------------------------------------------------------------------
    prop("res://props/coastal/rowboat_b.tscn",   1212.0, 3490.0, 35)
    prop("res://props/rocks/shore_rocks_a.tscn", 1192.0, 3475.0, -10)
    prop("res://props/village/signpost.tscn",    1224.0, 3500.0, 15)
    marker("den", 1188.0, 3420.0, "SouthBeachCrabs1", 0, {"creature": "crab", "count": 3, "variant": "shingle_crab"})

    prop("res://props/wood/log_fallen.tscn",     1128.0, 2980.0, -40)
    prop("res://props/village/signpost.tscn",    1136.0, 2990.0, 5)
    prop("res://props/rocks/coast_rock.tscn",    1102.0, 2965.0, 60)
    marker("den", 1110.0, 2890.0, "SouthBeachCrabs2", 0, {"creature": "crab", "count": 3, "variant": "shingle_crab: 3, cove_crab: 1"})

    prop("res://props/village/campfire.tscn",    1022.0, 2480.0, 0)
    prop("res://props/wood/stump_a.tscn",        1019.0, 2477.0, 20)
    prop("res://props/village/signpost.tscn",    1028.0, 2486.0, -15)
    marker("den", 1012.0, 2380.0, "CoveCrabs", 0, {"creature": "crab", "count": 3, "variant": "cove_crab: 3, great_crab: 1"})

    # Smuggler's Rest (4_10, 912, 2038)
    marker("resident", 912.0, 2038.0, "Wick", 0, {"resident": "pathfinder"})
    prop("res://props/village/tent_b.tscn",   922.0, 2046.0, -45)
    prop("res://props/village/campfire.tscn", 916.0, 2042.0, 0)
    prop("res://props/goods/chest.tscn",      920.0, 2032.0, 30)
    prop("res://props/goods/barrel_b.tscn",   924.0, 2036.0, 0)
    prop("res://props/goods/crate_b.tscn",    926.0, 2034.0, -20)
    prop("res://props/coastal/rowboat_a.tscn", 886.0, 2028.0, 85)

    # Ebbrock (4_10, 835, 2038) — offshore W of Smuggler's Rest via LowTide (Pathfinding 2)
    marker("way",      874.0, 2038.0, "LowTide", 0, {"rank": 2, "length": 26.0, "width": 4.5})
    marker("resident", 835.0, 2038.0, "Ommet", 0, {"resident": "unweaver"})
    prop("res://props/rocks/standing_stone_a.tscn", 827.0, 2044.0, 15)
    prop("res://props/rocks/coast_rock.tscn",       822.0, 2030.0, -30)
    prop("res://props/goods/lantern.tscn",          839.0, 2040.0, 0)

    # ------------------------------------------------------------------
    # 6. WENDFORD CONCEALED WAY (Pathfinding 1) & 3 BLOCKED FRONTIER GATES
    # ------------------------------------------------------------------
    marker("way", 2030.0, 3720.0, "WendFord", 0, {"rank": 1, "length": 22.0, "width": 4.2})
    for ry in (3710, 3714, 3726, 3730):
        prop("res://props/plants/marsh_reeds.tscn", 2018.0, ry, ry * 7)
        prop("res://props/plants/marsh_reeds.tscn", 2042.0, ry, ry * 11)

    # East Road Gate (12_20, ~2406 E, 3900 N) — toward Chum's Toll & Fort Rostock
    prop("res://props/buildings/palisade_wall.tscn", 2406.0, 3900.0, 90, 1.0, "EastFrontierGate")
    prop("res://props/buildings/palisade_wall.tscn", 2406.0, 3910.0, 90, 1.0)
    prop("res://props/buildings/palisade_wall.tscn", 2406.0, 3890.0, 90, 1.0)
    prop("res://props/village/signpost.tscn",        2396.0, 3906.0, -90, 1.0, "EastRoadSign")
    prop("res://props/wood/log_fallen.tscn",         2398.0, 3892.0, 15)
    marker("resident", 2260.0, 3912.0, "Wenna", 0, {"resident": "warden"})
    # Temporary Stage 1 pocket for Grell (houndwife) & frontier dens
    marker("resident", 2320.0, 3820.0, "Grell", 0, {"resident": "houndwife"})
    prop("res://props/village/campfire.tscn", 2316.0, 3816.0, 0)
    marker("den", 2240.0, 3760.0, "GloamHounds",    0, {"creature": "hound", "count": 3, "variant": "holt_hound"})
    marker("den", 2300.0, 3700.0, "HoltEast",       0, {"creature": "hound", "count": 2, "variant": "gloam_hound"})
    marker("den", 2220.0, 3620.0, "HoltSouth",      0, {"creature": "bristleback", "count": 1, "variant": "black_bristleback"})
    marker("den", 2150.0, 4040.0, "HighStriders",   0, {"creature": "strider", "count": 2, "variant": "grey_strider"})
    marker("den", 2080.0, 3710.0, "FordGuard",      0, {"creature": "mossback", "count": 1, "variant": "mossback"})
    marker("den", 2160.0, 3890.0, "TollboardGuard", 0, {"creature": "mossback", "count": 1, "variant": "mossback"})
    marker("den", 2340.0, 3660.0, "ElderMossback",  0, {"creature": "mossback", "count": 1, "variant": "elder_mossback"})

    # NE Road Gate (11_26, ~2290 E, 5055 N) — toward Saint Jonn's Bridge & Cedarhearth
    prop("res://props/wood/log_fallen.tscn",         2295.0, 5055.0, -25, 1.2, "NEFrontierBarricade")
    prop("res://props/buildings/palisade_wall.tscn", 2305.0, 5060.0, -30, 1.0)
    prop("res://props/village/signpost.tscn",        2280.0, 5046.0, -45, 1.0, "NERoadSign")
    # Temporary Stage 1 pockets for Iri (ash) & Hesk (raiser)
    marker("resident", 2180.0, 4960.0, "Iri", 0, {"resident": "ash"})
    prop("res://props/village/tent_a.tscn", 2174.0, 4966.0, 30)
    prop("res://props/ruins/arch.tscn",     1960.0, 4428.0, 15, 1.0, "BrokenArch")
    marker("resident", 1960.0, 4422.0, "Hesk", 0, {"resident": "raiser"})

    # SE Road Gate (12_13, ~2340 E, 2675 N) — toward Cattail Shallows & Tamarak
    prop("res://props/coastal/pier_planks.tscn",     2345.0, 2672.0, 25, 1.2, "BrokenBoardwalk")
    prop("res://props/buildings/palisade_wall.tscn", 2358.0, 2668.0, 25, 1.0)
    prop("res://props/village/signpost.tscn",        2330.0, 2684.0, 45, 1.0, "SERoadSign")
    for k in range(6):
        prop("res://props/plants/marsh_reeds.tscn", 2338.0 + k * 4.0, 2660.0 + (k % 2) * 5.0, k * 40)
    # Temporary Stage 1 pockets for Varn (hollow) & Oda (ringkeeper)
    marker("resident", 1980.0, 2860.0, "Varn", 0, {"resident": "hollow"})
    prop("res://props/rocks/mossy_rock_a.tscn", 1972.0, 2866.0, 25)
    # Oda's standing stone ring on the North Beach upland bluff (7_27: 1460, 5260)
    for k in range(6):
        ang = k * math.tau / 6.0
        sx = 1460.0 + math.cos(ang) * 9.0
        sy = 5260.0 + math.sin(ang) * 9.0
        prop("res://props/rocks/standing_stone_a.tscn" if k % 2 == 0 else "res://props/rocks/standing_stone_b.tscn", sx, sy, math.degrees(ang))
    marker("resident", 1460.0, 5260.0, "Oda", 0, {"resident": "ringkeeper"})

    # ------------------------------------------------------------------
    # 7. REGION MARKERS (for rescue/fall bearings, F9 jump & soundscape)
    # ------------------------------------------------------------------
    region_pts = [
        ("square",      1440, 3936, "RegPebblewickGreen"),
        ("netting",     1330, 3928, "RegPebblewickPier"),
        ("north_farms", 1660, 4560, "RegNorthFarms"),
        ("north_farms", 1740, 4920, "RegNorthFarmsBurrows"),
        ("south_farms", 1680, 3260, "RegSouthFarms"),
        ("south_farms", 1840, 2950, "RegSouthFarmsCrack"),
        ("north_shore", 1180, 4580, "RegNorthBeachS"),
        ("north_shore", 1150, 5350, "RegNorthBeachN"),
        ("moonpool",    1486, 6048, "RegMoonpoolBasin"),
        ("south_shore", 1160, 3220, "RegSouthBeachN"),
        ("south_shore", 1020, 2480, "RegSouthBeachS"),
        ("smugglers",   912,  2038, "RegSmugglersRest"),
        ("ebbrock",     835,  2038, "RegEbbrock"),
        ("frontier_e",  2260, 3910, "RegEastFrontier"),
        ("frontier_ne", 2240, 5020, "RegNEFrontier"),
        ("frontier_se", 2280, 2700, "RegSEFrontier"),
    ]
    for rid, rx, ry, rname in region_pts:
        marker("region", rx, ry, rname, 0, {"region": rid})

    # ------------------------------------------------------------------
    # 8. DETERMINISTIC WILDERNESS SCATTER (Spruce, Birch, Rocks, Ferns)
    # ------------------------------------------------------------------
    rng = random.Random(20261220)
    # Keep scatter clear of roads, POIs, open test meadow, and water
    avoid_circles = [
        (FONT_POS, 90.0),
        (OPEN_MEADOW, 55.0),
        ((1650.0, 4020.0), 52.0),
        (MOONPOOL_CTR, 72.0),
        (SMUGGLER_CTR, 52.0),
        (EBBROCK_CTR, 36.0),
        ((1460.0, 5260.0), 22.0),  # Oda's ring
        ((1960.0, 4420.0), 18.0),  # Hesk's arch
        ((2020.0, 3720.0), 26.0),  # ReedGap
        ((1780.0, 3860.0), 18.0),  # FarmEdge
    ]
    for (gx, gy), b in builders.items():
        # Scatter ~14-22 natural props per tile on valid grass/forest ground
        for _ in range(28):
            e = gx * TILE + rng.uniform(16.0, TILE - 16.0)
            n = gy * TILE + rng.uniform(16.0, TILE - 16.0)
            if ground_kind_at(e, n, in_stage1=True) != COL_GRASS:
                continue
            if any(dist((e, n), c) < r for c, r in avoid_circles):
                continue
            if any(dist_to_polyline(e, n, poly) < hw + 8.0 for poly, hw in ALL_ROADS):
                continue
            roll = rng.random()
            if roll < 0.42:
                tree = rng.choice(["spruce_a", "spruce_b", "spruce_c", "birch_a"])
                b.add_prop(f"res://props/trees/{tree}.tscn", e, n, rng.uniform(0, 360), rng.uniform(0.88, 1.18))
            elif roll < 0.65:
                rock = rng.choice(["mossy_rock_a", "mossy_rock_b", "mossy_rock_e", "pitted_boulder"])
                b.add_prop(f"res://props/rocks/{rock}.tscn", e, n, rng.uniform(0, 360), rng.uniform(0.8, 1.2))
            elif roll < 0.85:
                plant = rng.choice(["fern_a", "fern_b", "shrub_a"])
                b.add_prop(f"res://props/plants/{plant}.tscn", e, n, rng.uniform(0, 360), rng.uniform(0.9, 1.2))
            else:
                wood = rng.choice(["stump_a", "stump_b", "branches"])
                b.add_prop(f"res://props/wood/{wood}.tscn", e, n, rng.uniform(0, 360), rng.uniform(0.9, 1.1))


# ---------------------------------------------------------------------------
# Main Build Pipeline
# ---------------------------------------------------------------------------

def paint_ground_region(ox, oy, w_m, h_m, step, in_stage1=False):
    """Fast C-speed Pillow rasterizer for any world rectangle (ox..ox+w_m, oy..oy+h_m)."""
    iw = int(w_m // step)
    ih = int(h_m // step)
    img = Image.new("RGB", (iw, ih), COL_GRASS)
    draw = ImageDraw.Draw(img)

    def pt(e, n):
        return ((e - ox) / step, (oy + h_m - n) / step)

    def circle(e, n, r, col):
        cx, cy = pt(e, n)
        rr = r / step
        draw.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=col)

    def poly_stroke(pts, half_w, col):
        width = max(1, int(round(2.0 * half_w / step)))
        p2 = [pt(e, n) for e, n in pts]
        draw.line(p2, fill=col, width=width, joint="curve")
        for x, y in p2:
            r = width * 0.5
            draw.ellipse([x - r, y - r, x + r, y + r], fill=col)

    # 1. Western sandy beach & ocean (row-by-row scanline spans — super fast!)
    # Sample every 4m vertically and draw horizontal polygons
    sand_poly = []
    water_poly = []
    n_top = oy + h_m
    n_bot = oy
    n_samples = max(4, int(h_m // 4) + 1)
    for i in range(n_samples + 1):
        n = n_top - (h_m * i / n_samples)
        cx = coast_x(n)
        water_poly.append(pt(cx, n))
        sand_poly.append(pt(cx + (26.0 if n < 6300.0 else 0.0), n))
    # Close sand polygon along west edge
    sand_poly.extend([pt(ox - 100.0, n_bot), pt(ox - 100.0, n_top)])
    draw.polygon(sand_poly, fill=COL_SAND)
    water_poly.extend([pt(ox - 100.0, n_bot), pt(ox - 100.0, n_top)])
    draw.polygon(water_poly, fill=COL_WATER)

    # 2. Cultivated earth strips in North & South Farms
    farm_plots = [
        (1460, 4240, 1620, 4340), (1680, 4280, 1840, 4400),
        (1480, 4440, 1640, 4560), (1700, 4460, 1880, 4600),
        (1520, 4640, 1700, 4780), (1760, 4680, 1940, 4820),
        (1580, 4820, 1740, 4920),
        (1460, 3520, 1630, 3640), (1690, 3500, 1870, 3620),
        (1480, 3300, 1650, 3420), (1710, 3260, 1890, 3380),
        (1540, 3060, 1720, 3180), (1770, 3020, 1940, 3140),
        (1600, 2840, 1780, 2960),
    ]
    for x0, y0, x1, y1 in farm_plots:
        if x1 < ox or x0 > ox + w_m or y1 < oy or y0 > oy + h_m:
            continue
        p0 = pt(x0, y1)
        p1 = pt(x1, y0)
        draw.rectangle([p0[0], p0[1], p1[0], p1[1]], fill=COL_EARTH)
        # Grass furrows every 16 m
        y = y0 + 8.0
        while y < y1 - 4.0:
            fp0 = pt(x0 + 4.0, y + 4.0)
            fp1 = pt(x1 - 4.0, y)
            draw.rectangle([fp0[0], fp0[1], fp1[0], fp1[1]], fill=COL_GRASS)
            y += 16.0

    # 3. Pebblewick Village Green & ring road
    if ox <= 1520 and ox + w_m >= 1310 and oy <= 4020 and oy + h_m >= 3850:
        circle(*FONT_POS, 22.5, COL_EARTH)
        circle(*FONT_POS, 17.5, COL_GRASS)
        circle(*FONT_POS, 5.5, COL_COBBLES)
        # Worn thresholds and clearings for the shrine, camp and tavern.
        poly_stroke([FONT_POS, (1446, 3940), (1451, 3944)], 1.5, COL_COBBLES)
        circle(1451, 3944, 3.5, COL_COBBLES)
        circle(1474, 3894, 6, COL_EARTH)
        circle(1471, 3966, 5, COL_EARTH)
        circle(1416, 3903, 3, COL_COBBLES)
        circle(1492.0, 3928.0, 14.0, COL_EARTH)

    # 4. Roads & coastal trails
    for poly, hw in ALL_ROADS:
        poly_stroke(poly, hw, COL_EARTH)

    # 5. Moonpool Basin (sand rim, circular tidal lagoon, western mouth, central islet)
    if ox <= 1520 and ox + w_m >= 1150 and oy <= 6140 and oy + h_m >= 5960:
        circle(MOONPOOL_CTR[0], MOONPOOL_CTR[1], 54.0, COL_SAND)
        circle(MOONPOOL_CTR[0], MOONPOOL_CTR[1], 44.0, COL_WATER)
        p0, p1 = pt(1150.0, 6078.0), pt(MOONPOOL_CTR[0] - 26.0, 6018.0)
        draw.rectangle([p0[0], p0[1], p1[0], p1[1]], fill=COL_WATER)
        circle(MOONPOOL_CTR[0], MOONPOOL_CTR[1], 13.0, COL_SAND)
        circle(MOONPOOL_CTR[0], MOONPOOL_CTR[1], 8.5,  COL_GRASS)

    # 6. Smuggler's Rest tidal cove & rock walls + Ebbrock islet
    if ox <= 990 and ox + w_m >= 580 and oy <= 2120 and oy + h_m >= 1950:
        # Smuggler's Rest tidal cove water channel (between Ebbrock & Smuggler's Rest shore)
        circle(874.0, 2038.0, 11.0, COL_WATER)
        # Ebbrock offshore islet
        circle(EBBROCK_CTR[0], EBBROCK_CTR[1], 28.0, COL_SAND)
        circle(EBBROCK_CTR[0], EBBROCK_CTR[1], 15.0, COL_GRASS)
        # Cliff horseshoe around Smuggler's Rest (leaving NE & W open)
        for deg in range(-125, 16, 4):
            rad = math.radians(deg)
            for rr in (36.0, 44.0):
                circle(SMUGGLER_CTR[0] + math.cos(rad) * rr, SMUGGLER_CTR[1] + math.sin(rad) * rr, 6.0, COL_CLIFF)
        for deg in range(78, 128, 4):
            rad = math.radians(deg)
            for rr in (36.0, 44.0):
                circle(SMUGGLER_CTR[0] + math.cos(rad) * rr, SMUGGLER_CTR[1] + math.sin(rad) * rr, 6.0, COL_CLIFF)

    # 7. ReedGap creek (tile 10_19)
    if ox <= 2050 and ox + w_m >= 1990 and oy <= 3800 and oy + h_m >= 3640:
        creek_pts = [(2020.0 + 10.0 * math.sin((y - 3660.0) / 35.0), y) for y in range(3660, 3786, 6)]
        poly_stroke(creek_pts, 6.5, COL_WATER)

    # 8. Macro rivers, Tamarak marsh & Northern 5-lake chain (east of Stage 1)
    if not in_stage1:
        aroo_pts = [(aroo_river_x(y), y) for y in range(0, 6051, 40)]
        poly_stroke(aroo_pts, 56.0, COL_WATER)
        stj_pts = [(st_jonn_river_x(y), y) for y in range(4200, 6451, 40)]
        poly_stroke(stj_pts, 34.0, COL_WATER)
        circle(4320.0, 1740.0, 185.0, COL_WATER)
        lakes = [
            ((4780, 6460), 170, 110),
            ((4950, 7020), 210, 150),
            ((4850, 7480), 190, 130),
            ((5150, 7820), 180, 120),
            ((5550, 8180), 340, 210),
        ]
        for (lx, ly), rx, ry in lakes:
            p0, p1 = pt(lx - rx, ly + ry), pt(lx + rx, ly - ry)
            draw.ellipse([p0[0], p0[1], p1[0], p1[1]], fill=COL_WATER)
        # Eastern mountain cliff ridge
        p0, p1 = pt(6180.0, 7600.0), pt(6912.0, 1200.0)
        draw.rectangle([p0[0], p0[1], p1[0], p1[1]], fill=COL_CLIFF)

    # 9. Stage 1 perimeter & frontier gate cliff closures
    if in_stage1:
        gx = int(ox // TILE)
        gy = int(oy // TILE)
        m = int(round(14.0 / step))
        if (gx, gy + 1) not in STAGE1_SET:
            draw.rectangle([0, 0, iw - 1, m], fill=COL_CLIFF)
        if (gx, gy - 1) not in STAGE1_SET:
            draw.rectangle([0, ih - 1 - m, iw - 1, ih - 1], fill=COL_CLIFF)
        if (gx + 1, gy) not in STAGE1_SET:
            draw.rectangle([iw - 1 - m, 0, iw - 1, ih - 1], fill=COL_CLIFF)
        # Re-stamp western ocean so ocean never becomes cliff
        draw.polygon(water_poly, fill=COL_WATER)
        # Frontier gate barriers
        # East Gate (e >= 2418)
        if ox + w_m >= 2418.0:
            p0, p1 = pt(2418.0, min(oy + h_m, 5150.0)), pt(ox + w_m, max(oy, 1800.0))
            if p1[1] > p0[1]:
                draw.rectangle([p0[0], p0[1], p1[0], p1[1]], fill=COL_CLIFF)
        # NE Gate (n >= 5070 and e >= 1980)
        if oy + h_m >= 5070.0 and ox + w_m >= 1980.0:
            p0, p1 = pt(max(ox, 1980.0), oy + h_m), pt(ox + w_m, 5070.0)
            draw.rectangle([p0[0], p0[1], p1[0], p1[1]], fill=COL_CLIFF)
        # SE Gate (n <= 2640 and e >= 1880)
        if oy <= 2640.0 and ox + w_m >= 1880.0:
            p0, p1 = pt(max(ox, 1880.0), 2640.0), pt(ox + w_m, oy)
            draw.rectangle([p0[0], p0[1], p1[0], p1[1]], fill=COL_CLIFF)
        # Far North headland above Moonpool Basin (n >= 6240)
        if oy + h_m >= 6240.0:
            p0, p1 = pt(max(ox, 1420.0), oy + h_m), pt(ox + w_m, 6240.0)
            if p1[0] > p0[0]:
                draw.rectangle([p0[0], p0[1], p1[0], p1[1]], fill=COL_CLIFF)
        # Far South cliff below Smuggler's Rest (n <= 1870)
        if oy <= 1870.0:
            p0, p1 = pt(max(ox, 900.0), 1870.0), pt(ox + w_m, oy)
            if p1[0] > p0[0]:
                draw.rectangle([p0[0], p0[1], p1[0], p1[1]], fill=COL_CLIFF)
        # Re-stamp western ocean + Ebbrock islet so closures never overwrite sea/Ebbrock
        draw.polygon(water_poly, fill=COL_WATER)
        if ox <= EBBROCK_CTR[0] + 35 and ox + w_m >= EBBROCK_CTR[0] - 35 and oy <= EBBROCK_CTR[1] + 35 and oy + h_m >= EBBROCK_CTR[1] - 35:
            circle(EBBROCK_CTR[0], EBBROCK_CTR[1], 28.0, COL_SAND)
            circle(EBBROCK_CTR[0], EBBROCK_CTR[1], 15.0, COL_GRASS)

    return img


def main():
    force = "--force" in sys.argv
    print(f"Building The Penobay Reach Stage 1 ({GRID_W}x{GRID_H} grid @ {TILE}m = {WORLD_W}x{WORLD_H}m)...", flush=True)

    # 1. Remove old 64 m Tallowquay tiles & bakes when --force is passed
    if force:
        for folder in (TILES, BAKED):
            if folder.exists():
                for f in folder.iterdir():
                    if f.name in ("blank_ground.png", "blank_height.png"):
                        continue
                    if f.suffix in (".tscn", ".png", ".json", ".import"):
                        f.unlink()

    TILES.mkdir(parents=True, exist_ok=True)
    BAKED.mkdir(parents=True, exist_ok=True)

    # 2. Blank 192x192 tile templates
    Image.new("RGB", (TILE, TILE), COL_GRASS).save(TILES / "blank_ground.png")
    Image.new("RGB", (TILE, TILE), (0, 0, 0)).save(TILES / "blank_height.png")

    # 3. Macro regional ground (1728 x 2112 @ 4 m/px)
    print(f"Painting macro_ground.png ({WORLD_W // MACRO_STEP}x{WORLD_H // MACRO_STEP})...", flush=True)
    macro_img = paint_ground_region(0.0, 0.0, WORLD_W, WORLD_H, MACRO_STEP, in_stage1=False)
    macro_img.save(WORLD / "macro_ground.png")

    # 4. Regional relief (864 x 1056 @ 8 m/px)
    rw, rh = WORLD_W // RELIEF_STEP, WORLD_H // RELIEF_STEP
    print(f"Painting relief.png ({rw}x{rh})...", flush=True)
    rel_img = Image.new("RGB", (rw, rh))
    r_pix = rel_img.load()
    for row in range(rh):
        n = WORLD_H - (row + 0.5) * RELIEF_STEP
        for col in range(rw):
            e = (col + 0.5) * RELIEF_STEP
            h = relief_height(e, n)
            v = max(0, min(65535, int(round(h / RELIEF_HIGHEST * 65535.0))))
            r_pix[col, row] = (v >> 8, v & 0xFF, v >> 8)
    rel_img.save(WORLD / "relief.png")

    # 5. Stage 1 authored tiles (192x192 ground/height PNG + .tscn)
    keys = stage1_tiles()
    print(f"Authoring {len(keys)} Stage 1 tiles (192m each)...", flush=True)
    builders = {(gx, gy): TileBuilder(gx, gy) for (gx, gy) in keys}
    populate_world(builders)

    blank_h = Image.new("RGB", (TILE, TILE), (0, 0, 0))
    for (gx, gy) in keys:
        stem = f"{gx}_{gy}"
        g_path = TILES / f"{stem}_ground.png"
        h_path = TILES / f"{stem}_height.png"
        s_path = TILES / f"{stem}.tscn"

        g_img = paint_ground_region(gx * TILE, gy * TILE, TILE, TILE, 1, in_stage1=True)
        g_img.save(g_path)
        if not h_path.exists() or force:
            blank_h.save(h_path)
        builders[(gx, gy)].write_tscn(s_path)

    # 6. Save overview image in docs/art/penobay-overview.png
    ov = macro_img.resize((864, 1056), Image.Resampling.NEAREST)
    draw = ImageDraw.Draw(ov)
    for (gx, gy) in keys:
        x0 = gx * (TILE // 8)
        y0 = 1056 - (gy + 1) * (TILE // 8)
        draw.rectangle([x0, y0, x0 + 23, y0 + 23], outline=(255, 220, 80))
    fx = int(FONT_POS[0] / 8)
    fy = 1056 - int(FONT_POS[1] / 8)
    draw.ellipse([fx - 5, fy - 5, fx + 5, fy + 5], fill=(0, 240, 255))
    ov.save(ROOT / "docs" / "art" / "penobay-overview.png")
    print("Done! Next run: godot --headless --path game -s world/rebake.gd", flush=True)

if __name__ == "__main__":
    main()
