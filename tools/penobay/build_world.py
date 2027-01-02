#!/usr/bin/env python3
"""
Stage 1 world generator for The Penobay Reach (0.42).

Requires Pillow, NumPy and SciPy. Generates:
  - game/world/crops.png         (1 m/px planting mask for the farms)
  - game/world/macro_ground.png  (1920 x 2688 px, 4 m/px, full 40 x 56 tile canvas)
  - game/world/relief.png        (960 x 1344 px, 8 m/px, 16-bit RG-encoded heights)
  - game/world/tiles/blank_ground.png & blank_height.png (192 x 192 px)
  - Stage 1 authored 192 m tiles (<gx>_<gy>.tscn, _ground.png, _height.png)
    covering Pebblewick, North/South Farms, North Beach -> Moonpool Basin,
    South Beach -> Smuggler's Rest, Ebbrock, and the three blocked frontier gates.
  - docs/art/penobay-overview.png (auto-drawn map overview of Stage 1)

Committed tiles remain the source of truth for editor edits; re-run with --force
only when intentionally regenerating Stage 1 from the written plan.
"""

import hashlib
import json
import math
import random
import re
import sys
from pathlib import Path
from PIL import Image, ImageDraw

if __package__:
    from . import deep, deep_places, frontier, left_books, places, prowl, stones, upper, upper_places, wilds
    from .landscape import Landscape, water_mask, PALETTE, GRASS, SAND, CLIFF, FIELDS, FALLOW, CLIFFS, RAPIDS
else:
    import deep
    import deep_places
    import upper
    import upper_places
    import frontier
    import left_books
    import places
    import prowl
    import stones
    import wilds
    from landscape import Landscape, water_mask, PALETTE, GRASS, SAND, CLIFF, FIELDS, FALLOW, CLIFFS, RAPIDS

ROOT = Path(__file__).resolve().parents[2]
GAME = ROOT / "game"
WORLD = GAME / "world"
TILES = WORLD / "tiles"
BAKED = WORLD / "baked"

# Regional grid: 40 x 56 tiles @ 192 m = 7,680 m E x 10,752 m N
TILE = 192
GRID_W = 40
GRID_H = 56
WORLD_W = GRID_W * TILE  # 7680 m
WORLD_H = GRID_H * TILE  # 10752 m

FONT_POS = (1440.0, 3936.0)

# Regional road network (matching penobay-reach.png)
ROAD_NORTH = [
    (1440, 3972), (1460, 4120), (1560, 4340), (1680, 4560), (1712,4618), (1748,4669),
    (1850, 4780), (2080, 4940), (2320, 5060),  # NE Gate @ 11_26
]
# On past the old frontier (frontier.py): Saint Jonn's Bridge, Cedarhearth.
ROAD_NORTH += frontier.laid([ROAD_NORTH[-1]]+frontier.NORTH,61)[1:]
ROAD_EAST = [
    (1498, 3952), (1523, 3949), (1580, 3936), (1760, 3930), (2000, 3915),
    (2240, 3905), (2420, 3900),                # East Gate @ 12_20
]
# Chum's Toll, then Fort Rostock.
ROAD_EAST += frontier.laid([ROAD_EAST[-1]]+frontier.EAST,62)[1:]
ROAD_SOUTH = [
    (1440, 3900), (1465, 3720), (1560, 3480), (1680, 3220),
    (1840, 2980), (2100, 2800), (2350, 2680),  # SE Gate @ 12_13
]
# Down through the marsh to Tamarak.
ROAD_SOUTH += frontier.laid([ROAD_SOUTH[-1]]+frontier.SOUTH,63)[1:]
ROAD_RIM = frontier.laid(frontier.RIM,64)
ROAD_TIMBER = frontier.laid(frontier.TIMBER,65)
FOOTPATHS = [frontier.wind(line,70+i,1.6) for i,(line,_) in enumerate(frontier.TRAILS)]
TRAIL_NORTH_BEACH = [
    (1408,3955),(1345,4050),(1250,4200),(1209,4342),(1130,4475),
    (1101,4598),(1026,4720),(972,4845),(945,5008),(1009,5210),
    (997,5380),(1040,5520),(1215,5645),(1340,5700),(1412,5844),(1440,5994),
]
TRAIL_SOUTH_BEACH = [
    (1408,3915),(1310,3760),(1236,3560),(1200,3420),(1070,3270),
    (980,3135),(947,3020),(1036,2845),(922,2700),(977,2550),
    (1036,2460),(1110,2290),(1088,2195),(1050,2140),(983,2100),(955,2074),(934,2051),(930,2039),(914,2038),
]
ROAD_NORTH_FARM_SPUR = [
    (1560, 4340), (1780, 4360), (1920, 4560), (1860, 4880), (1720, 4950),
]
ROAD_SOUTH_FARM_SPUR = [
    (1560, 3480), (1820, 3420), (1920, 3140), (1874, 2970), (1856, 2939),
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
    ([(1444, 3881), (1437, 3882.5), (1429, 3880.6), (1422, 3882)], 1.2),
]
TRAIL_BLUFF = [(1700,4935),(1572,5070),(1460,5240),(1230,5320),(997,5380)]
# A path off the North Road to a dark mouth in a knoll (0.46).
CAVE = (1400, 4112)
# From the lane through South Farms round to the door of the Fallow (0.105), which looks
# south as every way in does.
FALLOW_PATH = [(1704,3447),(1702,3424),(1699,3398),(1692,3374),(1685,3360),(1679,3355),(1675.5,3363)]
# The mouth of the Redjaw Hive (0.49), and the crack behind South Farms. What
# lies under them is build_hive.py's.
HIVE = (1752, 4968)
HIVE_PATH = [(1720,4950),(1741,4938),(1756,4942),(1760,4950)]
HIVE_CRACK = (1846, 2960)
CAVE_PATH = [(1454.5,4077),(1437,4080),(1421,4084),(1411,4090),(1407.5,4097)]
# Pebblewick's lighthouse (0.62), on the flat crown of the bluff over the cove.
# From the pier's end it stands where the usual view looks, and the view over
# the cove (landscape.py CLIFFS) keeps clear of it.
LIGHTHOUSE = (1066, 4284)
LIGHT_PATH = [(1231,4266),(1206,4256),(1176,4251),(1146,4256),(1118,4254),(1094,4260),(1076,4268),(1066,4275.5)]
TRAIL_RIVER = [(1460,5240),(1590,5390),(1770,5565),(1880,5510)]
ALL_ROADS = [
    *VILLAGE_LANES,
    ([(1560,4340),(1525,4358),(1511,4364)],2.6),
    ([(1550,4320),(1480,4346),(1420,4416),(1350,4460),(1130,4475)],2.2),
    ([(1712,4618),(1742,4610),(1830,4590),(1910,4599)],2.4),
    ([(1560,3480),(1531,3459),(1510,3459),(1400,3400),(1200,3420)],2.4),
    ([(1680,3220),(1729,3210),(1750,3200),(1899,3200)],2.4),
    (TRAIL_BLUFF,2.1),
    ([(2000,3915),(1960,3840),(1972,3760),(2013,3720)],2.1),
    ([(2066,3720),(2130,3770),(2240,3905)],2.1),
    ([(1830,4790),(1752,4880),(1720,4920),(1640,4936)],2.2),
    (TRAIL_RIVER,2.1),
    (CAVE_PATH,1.5),
    (HIVE_PATH,1.7),
    (FALLOW_PATH,1.2),
    (LIGHT_PATH,1.6),
    (ROAD_NORTH, 4.5),
    # Everything the fort eats comes ashore at Pebblewick and goes up this one
    # by cart, so it is the widest there is once it leaves the village.
    (ROAD_EAST[:3], 5.0),
    (ROAD_EAST[2:], 6.5),
    (ROAD_SOUTH, 4.5),
    (TRAIL_NORTH_BEACH, 3.8),
    (TRAIL_SOUTH_BEACH, 3.8),
    (ROAD_NORTH_FARM_SPUR, 3.5),
    (ROAD_SOUTH_FARM_SPUR, 3.5),
    (ROAD_RIM, 3.0),
    (ROAD_TIMBER, 3.6),
    *[(line, r) for line,(_,r) in zip(FOOTPATHS,frontier.TRAILS)],
    *deep.roads(),
    *upper.roads(),
]

# Width and depth of each stand in the first corner. Deciduous shelter belts
# dominate by South Farms, with denser spruce across the southern ridges.
WOODS = [(1250,3270,188,191),(1360,3380,139,143),(1550,2730,260,176),
         (1280,2160,264,243),(1660,2090,288,241),(1500,2460,198,190),
         (2065,4280,163,216),(2290,3740,139,231),(1870,5660,135,138),
         (1190,5170,165,120),(1370,4500,125,203),(1790,4140,92,120),
         (1100,4220,117,117),(1920,3330,76,147),(1720,4750,85,97)]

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
            m = re.search(r'\[gd_scene[^\]]*uid="(uid://[^"]+)"', head)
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
    def __init__(self, gx, gy, land):
        self.land = land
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
            # On a tile seam. Growing things there are simply left out. Anything
            # somebody put there on purpose moves up to half a metre inside.
            if not name and res_path.split("/props/")[-1].split("/")[0] in ("trees","plants","rocks","wood"):
                return
            lx, ln = self.inside(lx), self.inside(ln)
        y = self.land.elevation(e, n) if y_override is None else y_override
        stem = Path(res_path).stem.title().replace("_", "")
        nm = name if name else self._uniq(stem)
        self.props.append((nm, res_path, lx, y, ln, yaw_deg, scale, extras or {}))

    @staticmethod
    def inside(v):
        return min(max(v, 0.5), TILE - 0.5)

    def add_marker(self, kind, e, n, name, yaw_deg=0.0, extras=None):
        lx = self.inside(e - self.ox)
        ln = self.inside(n - self.oy)
        y = self.land.elevation(e, n)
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
                    lines.append(f'{k} = {v}' if v.startswith("Packed") else f'{k} = "{v}"')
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

def populate_world(builders, land, planted=None):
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
        else:
            print(f"  marker {name} has no tile at {e:.0f}, {n:.0f}")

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

    # Hodge, who sweeps the one in the wood.
    prop("res://props/buildings/cabin_log.tscn", 2662.5, 1709.5, 30, 1.35, "HodgesHut")
    prop("res://props/village/stool.tscn", 2655.6, 1698.4, 40, 1.2, "HodgesChair")
    marker("resident", 2654.6, 1696.4, "Hodge", 0, {"resident": "hermit"})
    # The Earth's shrines (tools/earth_shrine.py). The game knows where they are
    # from data/earth.json: move one there too.
    for e, n, name in [(1452, 3985, "EarthsShrinePebblewick"), (2650, 1700, "EarthsShrineWood"), (4597, 3865, "EarthsShrineToll"),
                       (4341, 1790, "EarthsShrineTamarak"), (3830, 6700, "EarthsShrineCedarhearth")]:
        prop("res://props/shrine/%s.tscn" % ("broken" if "Cedar" in name else "whole"), e, n, 25, 1.0, name, y=land.elevation(e, n)-.08)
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
    grove(1351, 3936, "birch_a", 1.24)
    grove(1381, 3921, "spruce_b", 1.1)
    for x, z, yaw in [(1436, 3952, 20), (1456, 3941, 90), (1424, 3938, -70),
                      (1440, 3920, 160), (1478, 3949, 35)]:
        prop("res://props/village/signpost.tscn", x, z, yaw, 1.35)

    # The Salt and Lantern Tavern (NE of Village Green)
    prop("res://props/buildings/tavern.tscn", 1474.0, 3978.0, -15, 1.65, "SaltAndLantern", y=4.95)
    prop("res://props/village/picnic_table.tscn", 1485.0, 3967.0, -15)
    prop("res://props/goods/wine_barrel.tscn", 1466.0, 3972.0, 0)
    prop("res://props/goods/barrel_a.tscn",    1467.5, 3971.0, 20)
    prop("res://props/goods/lantern.tscn",     1470.0, 3969.5, 0)
    marker("resident", 1471.0, 3966.0, "Orris", 0, {"resident": "host"})

    # Unofficial Mayor's House (NW of Village Green) + Notice Board + Fenced Garden
    prop("res://props/buildings/mayors_house.tscn", 1424.0, 3982.0, 0, 1.0, "MayorsHouse", y=3.92)
    prop("res://props/village/signpost.tscn",    1420.0, 3968.0, 20, 1.0, "NoticeBoard")

    # The school north of the West Road, and where four of its children live (0.125).
    # tools/school/place.py levels the land under both and treads the paths.
    prop("res://props/buildings/schoolhouse.tscn", 1363.0, 3949.5, 0, 1.0, "SchoolHouse", y=2.52)
    prop("res://props/buildings/bunkhouse.tscn", 1377.5, 3951.0, 0, 1.0, "SchoolBunkhouse", y=3.07)
    for name, e, n, yaw, book in [("SchoolManual", 1361.05, 3952.05, 8, "manual"), ("SchoolTies", 1366.2, 3952.1, -8, "ties"), ("SchoolDoors", 1359.9, 3946.85, 35, "doors")]:
        prop("res://props/goods/reading_stand.tscn", e, n, yaw, 1.0, name, y=2.52, extras={"book": book})
    for name, e, n, who in [("SchoolComfrey", 1363.95, 3952.48, "schoolmistress"), ("SchoolBolt", 1364.85, 3946.55, "usher"),
            ("SchoolIlse", 1359.05, 3951.45, "pupil_ilse"), ("SchoolOsbert", 1359.05, 3950.7, "pupil_osbert"), ("SchoolHew", 1359.05, 3949.95, "pupil_hew"),
            ("SchoolMina", 1359.05, 3949.2, "pupil_mina"), ("SchoolDot", 1366.95, 3950.85, "pupil_dot"), ("SchoolFitch", 1366.95, 3949.75, "pupil_fitch")]:
        marker("resident", e, n, name, 0, {"resident": who})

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
    # Nothing on the east side: the weaver's yard is open to the road.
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
    # Straw to shoot at, each within a bow's nine metres of the open ground
    # beside the fletcher and turned to face it (world/markers/target.gd).
    marker("resident", 1492.6, 3928.2, "Linnet", 0, {"resident": "fletcher"})
    marker("target", 1488.00, 3930.15, "StrawNear", 38.4)
    marker("target", 1491.70, 3932.60, "StrawTower", -12.1)
    marker("target", 1487.70, 3933.95, "StrawFar", 21.9)
    marker("target", 1489.70, 3935.90, "StrawFarthest", 5.1)
    # The champion, who makes Fighters, stands on the lane from the font.
    marker("resident", 1471.5, 3933.0, "Varn", 0, {"resident": "hollow"})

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

    # Cresset torches where lanes meet and people gather, lit at dusk
    # (lamps.gd lights the nearest eight lamps and fires).
    for i,(e,n) in enumerate([(1421.5,3951.5),(1462.5,3942.5),(1447.5,3968.0),(1466.0,3962.0),
                              (1427.5,3925.0),(1451.5,3927.5),(1447.5,3896.5),(1476.5,3924.0),(1324.5,3932.8),
                              (1428.0,3971.5),(1399.0,3929.6),(1473.6,3934.8)]):
        prop("res://props/village/torch.tscn", e, n, i*67, 1.0, f"Torch{i+1}")

    # Fisher & Town Cottages (W & S of Village Green)
    prop("res://props/buildings/cottage_a.tscn", 1396.0, 3955.0, 75, 1.65, "WestCottageNorth")
    prop("res://props/buildings/cottage_c.tscn", 1394.0, 3912.0, 100, 1.65, "WestCottageSouth")
    prop("res://props/buildings/cottage_a.tscn", 1408.0, 3888.0, 65, 1.65, "SouthCottageWest")
    # Vey the weaver's, the first cottage dressed after the village map: the
    # loom stands under the lean-to and the dyed cloth dries in the front yard.
    def by_vey(rp, x, z, yaw=0, sc=1.0, name=None, up=None):
        # x along the front wall and z out from it, in the cottage's own metres.
        c,s = math.cos(math.radians(12)),math.sin(math.radians(12))
        e,n = 1428.5+1.15*(x*c+z*s),3886.0-1.15*(z*c-x*s)
        prop(rp, e, n, 12+yaw, sc, name, None if up is None else land.elevation(1428.5,3886.0)+up*1.15)
    by_vey("res://props/buildings/thatched_cottage.tscn", 0, 0, 0, 1.15, "SouthCottageEast")
    by_vey("res://props/village/wall_torch.tscn", .62, 3.07, 0, 1.0, "VeyDoorTorch", 1.62)
    by_vey("res://props/village/loom.tscn", 5.4, -.35, 0, 1.1, "VeyLoom")
    by_vey("res://props/village/drying_line.tscn", -8.6, 2.6, -4, 1.0, "VeyDryingLine")
    by_vey("res://props/goods/barrel_a.tscn", -4.75, 2.1, 30, 1.0)
    by_vey("res://props/goods/bucket_a.tscn", -5.0, 3.0, 80, 1.0)
    by_vey("res://props/goods/crate_a.tscn", 6.0, -2.35, 10, 1.0)
    by_vey("res://props/wood/log_stack.tscn", -6.0, -.6, 94, .8)
    prop("res://props/village/well.tscn",         1416.0, 3902.0, 0)
    prop("res://props/village/market_stall.tscn", 1412.0, 3922.0, 90)
    prop("res://props/village/cart.tscn",         1405.0, 3926.0, 25)
    prop("res://props/goods/barrel_b.tscn",       1411.0, 3919.0, 0)
    prop("res://props/goods/crate_b.tscn",        1414.0, 3925.0, 15)
    marker("resident", 1415.5, 3922.0, "Nib", 0, {"resident": "factor"})
    marker("resident", 1436.3, 3883.9, "Vey", 0, {"resident": "loom"})

    # West Pier & Shore (Tile 6_20: 1152..1344)
    # A timber pier with a gangway down to the beach, and a landing across its
    # far end. Both are walked on (world/pieces/deck.gd). The boards stand 1.3 m
    # over mean water: 1.2 m clear at high tide, 1.75 m at low.
    prop("res://props/grey/pier.tscn", 1308.5, 3928.0, 90, 1.0, "WestPierDeck", y=1.0,
         extras={"length": 35.0, "width": 4.2, "above": 1.3, "gangway": 7.0, "ropes": 1, "ladder": True})
    prop("res://props/grey/pier.tscn", 1288.9, 3928.0, 0, 1.0, "WestPierLanding", y=1.0,
         extras={"length": 11.0, "width": 4.2, "above": 1.3, "posts": -1})
    prop("res://props/goods/crate_a.tscn", 1288.0, 3932.6, 12, y=1.3)
    prop("res://props/goods/lantern.tscn", 1289.0, 3932.8, 0, y=1.3)
    prop("res://props/goods/barrel_a.tscn", 1287.7, 3923.5, 40, y=1.3)
    prop("res://props/goods/barrel_b.tscn", 1288.7, 3923.2, 10, y=1.3)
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
    # To sit on and look over the bay at the lighthouse (vista.gd BENCHES).
    prop("res://props/village/bench.tscn", 1342.4, 3950.0, 145, 1.5, "BayBench")
    marker("resident", 1333.0, 3930.0, "Tarn", 0, {"resident": "quay"})
    marker("resident", 1338.0, 3855.0, "Ula",  0, {"resident": "reed"})

    # Starter granary rats just NE of Pebblewick (immediate starter hunt; MaltYardRats for tests)
    marker("den", 1510.0, 3985.0, "MaltYardRats", 0, {"creature": "rat", "count": 4, "variant": "rat"})
    marker("den", 1530.0, 3890.0, "SouthYardRats", 0, {"creature": "rat", "count": 3, "variant": "rat"})

    # Two abandoned grain sheds beyond the harmless malt-yard foragers.
    # The open bays face south. Keep the more aggressive rats at the back.
    for yard, x, n in [("EastMill",1519,3995),("UpperMill",1544,4000)]:
        prop("res://props/buildings/cabin_log.tscn", x-5, n+5, -12, 1.35, yard+"Store")
        prop("res://props/village/market_stall.tscn", x+2, n+4, 8, 1.4, yard+"Bay")
        prop("res://props/goods/crate_b.tscn", x-4, n+1, 20, 1.35, yard+"Crate")
        prop("res://props/goods/basket_lidded.tscn", x-5, n+1, 0, 1.4, yard+"Basket")
        prop("res://props/goods/barrel_a.tscn", x+4, n+4, -27, 1.3, yard+"Barrel")
        prop("res://props/wood/log_fallen.tscn", x+5, n+6, -50, 1.15, yard+"Timber")
        marker("den", x, n, yard+"Rats", 0, {"creature":"mill_rat","count":3,"variant":"mill_rat"})
        marker("den", x+8, n+3, yard+"Burrow", 0, {"creature":"mill_rat","count":1,"variant":"vicious_rat"})

    # Framing birch & spruce trees around Pebblewick
    peb_trees = [
        ("birch_a", 1378, 3985), ("spruce_a", 1388, 4008), ("birch_a", 1452, 4012),
        ("spruce_b", 1506, 3992), ("spruce_a", 1518, 3955), ("birch_a", 1516, 3902),
        ("spruce_c", 1495, 3868), ("birch_a", 1436, 3856), ("spruce_a", 1384, 3872),
    ]
    for kind, tx, ty in peb_trees:
        prop(f"res://props/trees/{kind}.tscn", tx, ty, (tx * 13) % 360)

    # ------------------------------------------------------------------
    # THE LIGHTHOUSE (5_22), old, weathered and looked after
    # ------------------------------------------------------------------
    lx, ln = LIGHTHOUSE
    high = land.elevation(lx, ln)
    prop("res://props/buildings/lighthouse.tscn", lx, ln, 0, 1.0, "Lighthouse", y=round(high+.18,2))
    marker("site", lx, ln, "LighthouseGlass", 0, {"site": "lighthouse", "part": "glass"})
    marker("resident", lx-3.45, ln-.5, "Cobb", 0, {"resident": "keeper"})
    marker("region", lx, ln-12, "LighthouseRegion", 0, {"region": "lighthouse"})
    prop("res://props/village/bench.tscn", lx-9.6, ln+6.4, 130, 1.45, "LighthouseBench")
    # The block he chops on. His axe and the split wood about it are made with
    # the tower (world/pieces/lighthouse.gd), like the piles along the wall.
    prop("res://props/wood/stump_a.tscn", lx-5.4, ln-8.2, 30, .8, "ChoppingBlock")
    prop("res://props/wood/axe_a.tscn", lx-5.4, ln-8.2, 65, 1.2, "CobbsAxe",
         y=round(land.elevation(lx-5.4, ln-8.2)+.27,2), extras={"walk_through": True})
    prop("res://props/goods/barrel_a.tscn", lx+7.6, ln-3.4, 20, 1.2)
    prop("res://props/goods/bucket_a.tscn", lx+7.4, ln-4.7, 80, 1.1)
    prop("res://props/village/drying_line.tscn", lx+13.5, ln-5.5, -24, 1.0, "LighthouseLine")
    prop("res://props/trees/birch_a.tscn", lx+15.5, ln+7.5, 210, 1.05, "LighthouseBirch")
    # A kitchen garden, on the side away from the wind.
    for x, z, yaw, count in [(8.6,6.4,0,3),(8.6,14.6,0,3),(8.0,7.6,90,2),(17.6,7.6,90,2)]:
        for i in range(count):
            a = math.radians(yaw)
            prop("res://props/village/fence_wood.tscn", lx+x+i*3*math.cos(a), ln+z+i*3*math.sin(a), yaw, 1.05)
    for j in range(3):
        for i in range(5):
            kind = ["fern_a", "shrub_b", "fern_c"][j]
            prop(f"res://props/plants/{kind}.tscn", lx+10.2+1.5*i, ln+8.6+1.9*j, i*53+j*31, [1.3,.9,1.4][j],
                 extras={"walk_through": True})

    # ------------------------------------------------------------------
    # 2. NORTH FARMS (7_22..10_25) + REDJAW HIVE BURROW MOUNDS
    # ------------------------------------------------------------------
    prop("res://props/buildings/cottage_a.tscn", 1510.0, 4370.0, 15, 1.55, "NorthFarmhouse1")
    prop("res://props/buildings/cottage_c.tscn", 1740.0, 4620.0, -25, 1.55, "NorthFarmhouse2")
    prop("res://props/village/well.tscn",        1522.0, 4366.0, 0)
    prop("res://props/village/cart.tscn",        1725.0, 4615.0, 40)
    prop("res://props/village/signpost.tscn",    1568.0, 4348.0, 0)
    marker("den", 1545.0, 4290.0, "RyeBarnRats",     0, {"creature": "rat",  "count": 4, "variant": "barn_rat"})
    marker("den", 1760.0, 4350.0, "NorthFarmHares",  0, {"creature": "hare", "count": 4, "variant": "field_hare: 5, jack_hare: 1"})
    marker("den", 1620.0, 4690.0, "UpperFarmHares",  0, {"creature": "hare", "count": 3, "variant": "field_hare: 3, jack_hare: 1"})
    marker("den", 1840.0, 4740.0, "NorthEdgeStoats", 0, {"creature": "stoat","count": 3, "variant": "reed_stoat"})

    # Four working yards, with open entries on the cart tracks.
    for x,y,angle in [(1510,4370,15),(1740,4620,-25),(1520,3450,160),(1750,3210,-140)]:
        north = 1 if y>4000 else -1
        fence(x-13,y+12*north,0,9)
        fence(x-14,y+10*north,-90*north,6)
        prop("res://props/buildings/cabin_log.tscn",x-9,y+6*north,angle,1.28)
        prop("res://props/wood/log_stack.tscn",x-8,y-2*north,angle,1.4)
        prop("res://props/goods/basket_lidded.tscn",x+4,y-4*north,12,1.4)
        prop("res://props/goods/barrel_a.tscn",x+5,y-3*north,55,1.5)
        prop("res://props/village/cart.tscn",x-6,y-7*north,angle+65,1.45)
        grove(x+11,y+7*north,"birch_a",1.2)
        grove(x+8,y+10*north,"spruce_c",1.05)

    # Stubbed surface Redjaw Hive burrow entrances (north edge of North Farms, 8_25..9_25)
    burrows = [
        (1640.0, 4945.0, 1.3), (1652.0, 4952.0, 1.0), (1665.0, 4938.0, 1.15),
        (1810.0, 4960.0, 1.4), (1825.0, 4950.0, 1.05), (1838.0, 4966.0, 1.2),
    ]
    for idx, (bx, by, bsc) in enumerate(burrows, start=1):
        prop("res://props/rocks/redjaw.tscn", bx, by, idx * 53, bsc, f"RedjawBurrow{idx}")
        prop("res://props/rocks/mossy_rock_b.tscn", bx + 3.5, by - 1.5, idx * 37, 0.9)
    prop("res://props/village/signpost.tscn", 1720.0, 4920.0, 15, 1.0, "RedjawWarningSign")
    # The way in (0.49): the Wickless's kind of cave, dug in red clay. At its
    # dark end the seam leads down to the Runs.
    prop("res://props/caves/hive_mouth.tscn", *HIVE, name="HiveMouth")
    marker("resident", 1733.0, 4947.0, "Corrie", 0, {"resident": "holewatch"})
    marker("seam", HIVE[0]-4, HIVE[1]+7, "MouthAbove", 0, {"to": "MouthBelow", "width": 4.4})
    # Glowworms along the passage that goes down, so that nobody needs a torch
    # to find it, and only one by the hall that goes nowhere.
    for i,(x,n) in enumerate([(-1.0,-4.2),(-1.6,.6),(-6.2,3.4),(-1.9,6.6),(10.5,8.6)]):
        prop("res://props/hive/glowworms.tscn", HIVE[0]+x, HIVE[1]+n, name=f"HiveMouthWorms{i+1}")
    # Foragers out in the open, a few to a patch: slow, short-sighted and never
    # calling, so this is where to learn how near is too near. Two workers by
    # the mouth, which do look up.
    for name,x,n,variant,count in [
            ("RedjawForage1",1704,4932,"redjaw_forager",2),("RedjawForage2",1688,4958,"redjaw_forager",2),
            ("RedjawForage3",1784,4934,"redjaw_forager",3),("RedjawForage4",1766,4906,"redjaw_forager",2),
            ("RedjawForage5",1712,4902,"redjaw_forager",2),("RedjawForage6",1822,4932,"redjaw_forager",3),
            ("RedjawForage7",1852,4946,"redjaw_forager",2),("RedjawForage8",1796,4974,"redjaw_forager",2),
            ("RedjawDoor",1748,4930,"redjaw_worker",1),("RedjawDiggers",1838,4950,"redjaw_worker",2),
            ("RedjawHall",HIVE[0]+10.6,HIVE[1]+5.4,"redjaw_forager",1)]:
        marker("den", x, n, name, 0, {"creature": "redjaw", "count": count, "variant": variant})
    # Off the path to the hive, where the first thing met should be a forager.
    marker("den", 1640.0, 4890.0, "HighNorth", 0, {"creature": "bristleback", "count": 2, "variant": "pale_bristleback"})

    # ------------------------------------------------------------------
    # 3. SOUTH FARMS (7_14..10_17) + HIDDEN REDJAW ROCKY CRACK
    # ------------------------------------------------------------------
    prop("res://props/buildings/cottage_c.tscn", 1520.0, 3450.0, 160, 1.55, "SouthFarmhouse1")
    prop("res://props/buildings/cottage_a.tscn", 1750.0, 3210.0, -140, 1.55, "SouthFarmhouse2")
    prop("res://props/village/well.tscn",        1534.0, 3446.0, 0)
    prop("res://props/village/cart.tscn",        1738.0, 3200.0, -30)
    # A knoll of broken rock between two fields (9_15). Its south face has a
    # crack (Pathfinding 2) and a hollow behind it, where somebody once dug
    # toward the hive (0.49). To anyone else it is a heap of stones.
    cx,cn = HIVE_CRACK
    rng = random.Random(2946)
    heap = []
    for x,n,w,d,h in [(-7.4,-6.4,2.3,2.0,3.2),(-4.8,-8.8,2.0,1.6,2.5),(-1.9,-9.2,1.25,1.2,1.9),(1.8,-9.0,1.2,1.2,2.2),(4.7,-8.8,2.0,1.6,2.4),(7.4,-6.4,2.4,2.1,3.4),
                      (-7.8,-1,2.5,2.6,4.6),(-3.3,-6,1.8,1.7,3.0),(3.2,-6.2,1.8,1.7,2.8),(-3.2,-2.6,1.7,2.0,3.5),(3.3,-2.8,1.7,2.0,3.3),(8.0,-1,2.5,2.6,4.8),
                      (-6.8,4,2.8,2.6,5.2),(7.0,4,2.7,2.6,5.0),(-3.3,1.4,1.7,2.2,3.9),(3.3,1.2,1.7,2.2,3.8),(-4,8.6,2.8,2.2,5.6),(0,10,2.9,2.1,6.0),
                      (4,8.8,2.8,2.2,5.4),(-3.4,5.4,1.7,2.0,4.5),(3.4,5.2,1.7,2.0,4.3)]:
        heap += [x,land.elevation(cx+x,cn+n)-.8,-n,w,d,h+.8,rng.uniform(0,360)]
    prop("res://props/rocks/crags.tscn",cx,cn,name="HiveCrackRocks",y=0.0,
         extras={"walk_through":True,"rocks":"PackedFloat32Array("+", ".join(f"{v:.2f}" for v in heap)+")","number":46})
    marker("way", cx, cn-8.5, "HiveCrack", 90, {"rank": 2, "length": 9.0, "width": 3.4})
    marker("seam", cx, cn+1, "CrackAbove", 0, {"to": "CrackBelow", "width": 4.4})
    prop("res://props/rocks/redjaw.tscn", cx+13, cn-9, 45, 0.51, "SouthFarmsCrack")
    prop("res://props/plants/shrub_a.tscn",     cx-2.6, cn-11.4, 10, 1.85)
    prop("res://props/plants/fern_a.tscn",      cx+1.9, cn-11.0, 70, 2.0, extras={"walk_through":True})

    # South Farms & East Crossroads dens (keep stable den ids FarmEdge, ReedSouth, ReedPond)
    marker("den", 1780.0, 3860.0, "FarmEdge",        0, {"creature": "bristleback", "count": 1, "variant": "bristleback"})
    marker("den", 1780.0, 3560.0, "ReedSouth",       0, {"creature": "bristleback", "count": 1, "variant": "bristleback"})
    marker("den", 1815.0, 3545.0, "ReedPond",        0, {"creature": "bristleback", "count": 1, "variant": "bristleback"})
    marker("den", 1570.0, 3560.0, "SouthFarmHares",  0, {"creature": "hare",  "count": 4, "variant": "field_hare"})
    marker("den", 1790.0, 3330.0, "SouthFarmStoats", 0, {"creature": "stoat", "count": 3, "variant": "reed_stoat: 4, dusk_stoat: 1"})
    marker("den", 1680.0, 2910.0, "SouthEdgeBeasts", 0, {"creature": "bristleback", "count": 2, "variant": "bristleback: 3, pale_bristleback: 1"})

    # ------------------------------------------------------------------
    # 4. NORTH BEACH -> MOONPOOL BASIN (NW, ~6.2 min coastal walk)
    # ------------------------------------------------------------------
    prop("res://props/wood/log_fallen.tscn",     1222.0, 4340.0, 35)
    prop("res://props/village/campfire.tscn",    1228.0, 4344.0, 0)
    prop("res://props/village/tent_a.tscn",      1234.0, 4348.0, -45)
    prop("res://props/village/signpost.tscn",    1236.0, 4334.0, 10)
    marker("den", 1050.0, 4476.0, "ShingleCrabs", 0, {"creature": "crab", "count": 3, "variant": "shingle_crab"})

    prop("res://props/rocks/shore_rocks_a.tscn", 1105.0, 4840.0, 20)
    prop("res://props/rocks/coast_rock.tscn",    1118.0, 4862.0, -40)
    prop("res://props/village/signpost.tscn",    1132.0, 4850.0, 0)
    marker("den", 904.0, 4910.0, "NorthBeachCrabs2", 0, {"creature": "crab", "count": 3, "variant": "shingle_crab: 4, cove_crab: 1"})

    prop("res://props/rocks/standing_stone_b.tscn", 1158.0, 5360.0, 15)
    prop("res://props/trees/birch_a.tscn",          1172.0, 5372.0, 40)
    prop("res://props/trees/birch_a.tscn",          1176.0, 5348.0, 120)
    prop("res://props/village/signpost.tscn",       1152.0, 5352.0, -10)
    marker("den", 1140.0, 5480.0, "NorthBeachHares", 0, {"creature": "hare", "count": 3, "variant": "dune_hare"})

    prop("res://props/rocks/shore_rocks_b.tscn", 1245.0, 5750.0, 30)
    prop("res://props/village/signpost.tscn",    1272.0, 5740.0, -25)
    marker("den", 1240.0, 5720.0, "MoonpoolCrabs", 0, {"creature": "crab", "count": 3, "variant": "shingle_crab"})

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
    prop("res://props/rocks/coast_rock.tscn",       1500.0, 6116.0, 45)
    prop("res://props/rocks/coast_rock.tscn",       1478.0, 6007.0, -15)

    # ------------------------------------------------------------------
    # A second resident uphill from Seren. Follow the lamps from the causeway.
    marker("resident", 1444, 6124, "Pip", 0, {"resident":"moonwright"})
    for i, (x,n) in enumerate([(1442,6057),(1441,6074),(1444,6092),(1442,6109),(1441,6123)]):
        prop("res://props/goods/lantern.tscn", x, n, 15, 1.7, f"MoonLamp{i}")
    prop("res://props/goods/bucket_b.tscn", 1443, 6126, 0, 1.5, "PipBucket")
    prop("res://props/village/stool.tscn", 1442, 6125, 15, 1.5, "PipStool")

    # 5. SOUTH BEACH -> SMUGGLER'S REST (SW, ~5.8 min) & EBBROCK
    # ------------------------------------------------------------------
    prop("res://props/coastal/rowboat_b.tscn",   1103.0, 3490.0, 35, 1.6, y=-0.3)
    prop("res://props/rocks/shore_rocks_a.tscn", 1192.0, 3475.0, -10)
    prop("res://props/village/signpost.tscn",    1224.0, 3500.0, 15)
    marker("den", 1188.0, 3420.0, "SouthBeachCrabs1", 0, {"creature": "crab", "count": 3, "variant": "shingle_crab"})

    prop("res://props/wood/log_fallen.tscn",     1128.0, 2980.0, -40)
    prop("res://props/village/signpost.tscn",    1136.0, 2990.0, 5)
    prop("res://props/rocks/coast_rock.tscn",    1102.0, 2965.0, 60)
    marker("den", 1010.0, 2890.0, "SouthBeachCrabs2", 0, {"creature": "crab", "count": 3, "variant": "shingle_crab: 3, cove_crab: 1"})

    prop("res://props/village/campfire.tscn",    1017.0, 2480.0, 0)
    prop("res://props/wood/stump_a.tscn",        1019.0, 2477.0, 20)
    prop("res://props/village/signpost.tscn",    1028.0, 2486.0, -15)
    marker("den", 1012.0, 2380.0, "CoveCrabs", 0, {"creature": "crab", "count": 3, "variant": "cove_crab: 3, great_crab: 1"})

    # Smuggler's Rest (4_10, 912, 2038)
    marker("resident", 912.0, 2038.0, "Wick", 0, {"resident": "pathfinder"})
    prop("res://props/village/tent_b.tscn",   922.0, 2046.0, -45)
    prop("res://props/village/lit_campfire.tscn", 916.0, 2042.0, 0)
    prop("res://props/goods/chest.tscn",      920.0, 2032.0, 30)
    prop("res://props/goods/barrel_b.tscn",   924.0, 2036.0, 0)
    prop("res://props/goods/crate_b.tscn",    926.0, 2034.0, -20)
    prop("res://props/coastal/rowboat_a.tscn", 883.0, 2028.0, 85, 1.5, y=-0.3)

    # Ebbrock (4_10, 835, 2038) — offshore W of Smuggler's Rest via LowTide (Pathfinding 2)
    marker("way",      872.0, 2038.0, "LowTide", 0, {"rank": 2, "length": 30.0, "width": 4.5})
    marker("resident", 835.0, 2038.0, "Ommet", 0, {"resident": "unweaver"})
    prop("res://props/rocks/standing_stone_a.tscn", 827.0, 2044.0, 15)
    prop("res://props/rocks/coast_rock.tscn",       822.0, 2030.0, -30)
    prop("res://props/goods/lantern.tscn",          839.0, 2040.0, 0)

    # ------------------------------------------------------------------
    # 6. WENDFORD CONCEALED WAY (Pathfinding 1) & THE THREE OLD FRONTIER GATES
    # ------------------------------------------------------------------
    marker("way", 2039.0, 3720.0, "WendFord", 0, {"rank": 1, "length": 40.0, "width": 4.2})
    for ry in (3710, 3714, 3726, 3730):
        prop("res://props/plants/marsh_reeds.tscn", 2018.0, ry, ry * 7)
        prop("res://props/plants/marsh_reeds.tscn", 2061.0, ry, ry * 11)

    # East Road Gate (12_20, ~2406 E, 3900 N) — toward Chum's Toll & Fort Rostock (places.py)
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
    # Temporary Stage 1 pockets for Iri (ash) & Hesk (raiser)
    marker("resident", 2180.0, 4960.0, "Iri", 0, {"resident": "ash"})
    prop("res://props/village/tent_a.tscn", 2174.0, 4966.0, 30)
    prop("res://props/ruins/arch.tscn",     1960.0, 4428.0, 15, 1.0, "BrokenArch")
    marker("resident", 1960.0, 4422.0, "Hesk", 0, {"resident": "raiser"})

    # SE Road Gate (12_13, ~2340 E, 2675 N) — toward Cattail Shallows & Tamarak
    # Temporary Stage 1 pockets for Brunna (mauler) & Oda (ringkeeper)
    marker("resident", 1980.0, 2860.0, "Brunna", 0, {"resident": "mauler"})
    prop("res://props/rocks/mossy_rock_a.tscn", 1972.0, 2866.0, 25)
    # Oda's standing stone ring on the North Beach upland bluff (7_27: 1460, 5260)
    for k in range(6):
        ang = k * math.tau / 6.0
        sx = 1460.0 + math.cos(ang) * 9.0
        sy = 5260.0 + math.sin(ang) * 9.0
        prop("res://props/rocks/standing_stone_a.tscn" if k % 2 == 0 else "res://props/rocks/standing_stone_b.tscn", sx, sy, math.degrees(ang))
    marker("resident", 1460.0, 5260.0, "Oda", 0, {"resident": "ringkeeper"})

    # ------------------------------------------------------------------
    # The Wickless: a cave with no light of its own (0.46). Unturned, because
    # its walls are cut to suit the fixed camera.
    # ------------------------------------------------------------------
    prop("res://props/caves/wickless.tscn", *CAVE, name="TheWickless")
    # The Fallow (0.105), where nobody can dream of whoever lies down. Unturned as well.
    prop("res://props/caves/fallow.tscn", *FALLOW, name="TheFallow")
    marker("resident", FALLOW[0]+1.3, FALLOW[1]-1.1, "Moll", 0, {"resident": "fallow"})

    # ------------------------------------------------------------------
    # 7. REGION MARKERS (for rescue/fall bearings, F9 jump & soundscape)
    # ------------------------------------------------------------------
    region_pts = [
        ("square",      1440, 3936, "RegPebblewickGreen"),
        ("netting",     1330, 3928, "RegPebblewickPier"),
        ("wickless",    1409, 4090, "RegWickless"),
        ("north_farms", 1660, 4560, "RegNorthFarms"),
        ("north_farms", 1740, 4920, "RegNorthFarmsBurrows"),
        ("hive_mouth",  1757, 4953, "RegHiveMouth"),
        ("south_farms", 1680, 3260, "RegSouthFarms"),
        ("south_farms", 1840, 2950, "RegSouthFarmsCrack"),
        ("fallow",      *FALLOW,    "RegFallow"),
        ("north_shore", 1180, 4580, "RegNorthBeachS"),
        ("north_shore", 1150, 5350, "RegNorthBeachN"),
        ("moonpool",    1440, 5992, "RegMoonpoolBasin"),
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
    # Low headlands break the view into Wick's camp from the beach.
    for x,y,yaw in [(890,2007,33),(899,2003,65),(910,2000,20),(927,2003,155),
                    (938,2008,95),(947,2017,62),(950,2030,83),(954,2040,115),
                    (903,2072,35),(914,2076,42),(924,2078,163),(935,2073,25),
                    (753,2053,22),(760,2057,48),(776,2061,12),(789,2059,62)]:
        prop("res://props/rocks/rock_face_a.tscn",x,y,yaw,1.6)
    for x,y in [(946,2053),(930,2025),(916,2058),(1517,6090),(1410,6148),
                (1438,6164),(1461,6150),(1492,6127),(1400,6100),(1394,5980),
                (1480,5978),(2010,3740),(2067,3701)]:
        grove(x,y,"spruce_a" if x%2 else "birch_a",1.22)

    # Boulder spits and tree groups frame the river banks and the stone ring.
    for x,n in [(1797,5590),(1776,5606),(1759,5606),(1901,5528),(1839,5542),
                (1996,3734),(2073,3735),(1467,5274),(1446,5268),(1436,5254),
                (799,2028),(827,2054),(928,2058),(1864,2958),(1637,4960)]:
        grove(x,n,"spruce_b" if x%2 else "birch_a",1.3)
    for x,n in [(1788,5603),(1792,5604),(1806,5595),(1817,5589),(2023,3738),
                (2058,3710),(2063,3744),(1398,6009),(1487,6008),(1481,6016),
                (1457,5251),(1469,5271),(1859,2946),(1833,2950),(842,2049),
                (841,2053),(831,2026),(829,2022),(794,2050),(805,2042)]:
        prop("res://props/rocks/coast_rock.tscn", x, n, x%180, 1.4)
        prop("res://props/rocks/mossy_rock_b.tscn", x+2, n-1.6, n%180, 1.3)
    for x,n in [(2015,3730),(2018,3710),(2064,3730),(2063,3712),
                (1799,5598),(1783,5604),(1809,5588),(1830,5573)]:
        for i in range(8):
            prop("res://props/plants/marsh_reeds.tscn",x+2*math.cos(i),n+3*math.sin(i),
                 i*41,1.6,extras={"walk_through":True})
    # Boulders standing in the quick water. water.py parts the current round them.
    for i,(x,n,r,kind) in enumerate(RAPIDS):
        broad = {"mossy_rock_b":1.0,"mossy_rock_e":.62,"pitted_boulder":.78}[kind]
        prop("res://props/rocks/%s.tscn" % kind, x, n, i*67%360, round(r/broad,2), y=-.45-.16*r)
    places.place(prop, marker, land, land.water)
    deep_places.place(prop, marker, land)
    upper_places.place(prop, marker, land)
    left_books.place(prop, marker, land)
    write_roads()
    crags(prop, land)
    old = {k:b for k,b in builders.items() if k in frontier.old_tiles()}
    scatter(old, land)
    add_wildlife(old, land)
    wilds.settle(builders, land, ALL_ROADS)
    wilds.grow(builders, land, ALL_ROADS, planted)
    prowl.place(builders)
    stones.place(builders)


def write_roads():
    """For tests/roads.gd, which walks every one of them, as they are painted."""
    lines = {"NorthRoad":ROAD_NORTH,"EastRoad":ROAD_EAST,"SouthRoad":ROAD_SOUTH,"RimRoad":ROAD_RIM,"TimberRoad":ROAD_TIMBER,
             "NorthBeach":TRAIL_NORTH_BEACH,"SouthBeach":TRAIL_SOUTH_BEACH}
    names = {id(v):n.title() for n,v in vars(frontier).items() if n.isupper()}
    for (line,_),path in zip(frontier.TRAILS,FOOTPATHS):
        lines[names[id(line)]] = path
    for name,line in (("Middle",deep.MIDDLE),("North",deep.NORTH),("South",deep.SOUTH)):
        lines["Deep"+name] = deep.wound(deep.MOUTH)+deep.wound(line)[1:]+deep.wound(getattr(deep,"PASS_"+name.upper()))[1:]
        end = {"Middle":4214,"North":4886,"South":3642}[name]        # the curtain
        while lines["Deep"+name][-1][1]>end:
            lines["Deep"+name].pop()
    for name,points,_ in upper.lines():
        lines[name] = points
    out = {k:[[round(float(x),1),round(float(n),1)] for x,n in v] for k,v in lines.items()}
    (ROOT/"game"/"tests"/"roads.json").write_text(json.dumps(out,indent=None,separators=(",",":"))+"\n")
    supply_road()


def supply_road():
    """The way of whoever hauls the fort's supplies (game/haul.gd): from the foot
    of the pier, round the north of the square and along the East Road.
    tests/haul.gd draws his cart along it."""
    ring = [(1440+20*math.cos(math.radians(a)),3936+20*math.sin(math.radians(a))) for a in range(170,30,-20)]
    line = [(1338,3928),(1370,3928),(1396,3933),(1416,3935)]+ring+[(1457,3947),(1467,3953),(1483,3955)]+list(ROAD_EAST)
    # In the fort's yard past the barrels and the well, to Oswin and his stall.
    line = [p for p in line if p[0]<=5472]+[(5479,4180.5),(5485,4185),(5496,4186.5),(5505,4186.5)]
    text = json.dumps([[round(float(x),1),round(float(n),1)] for x,n in line],separators=(",",":"))
    (ROOT/"game"/"data"/"supply_road.json").write_text(text+"\n")


def add_wildlife(builders, land):
    """Bake permanent homes. Difficulty follows geography, never player rank."""
    occupied = [(b.ox+x,b.oy+y) for b in builders.values()
                for _,rp,x,_,y,*_ in b.markers if not rp.endswith("/region.tscn")]
    props = [(b.ox+x,b.oy+y) for b in builders.values() for _,_,x,_,y,*_ in b.props]
    def den(name, x, n, kind, variant, count):
        b = builders[int(x//TILE),int(n//TILE)]
        b.add_marker("den", x, n, name, extras={"creature":kind, "variant":variant, "count":count})
        occupied.append((x,n))

    # Distance along each trail in metres, offset from its centre, inhabitants.
    # Leave room at both ends for the village, teachers and the tide puzzle.
    hare = ("hare","field_hare",2)
    crabs = ("crab","shingle_crab",3)
    stoats = ("stoat","reed_stoat",2)
    nest = ("bristleback","bristleback",1)
    reeds = ("stoat","dusk_stoat",3)
    web = ("bristleback","pale_bristleback",2)
    hunt = ("hound","holt_hound",2)
    runner = ("hound","surf_hound",1)
    pair = ("hound","surf_hound",2)
    rock = ("mossback","lichen_mossback",1)
    dark = ("bristleback","black_bristleback",2)
    def trail(label, path, sites):
        for metres, side, animals in sites:
            left = metres
            for a,b in zip(path,path[1:]):
                length = math.dist(a,b)
                if left <= length:
                    dx,dy = (b[0]-a[0])/length,(b[1]-a[1])/length
                    x = round(a[0]+left*dx-side*dy)+.5
                    n = round(a[1]+left*dy+side*dx)+.5
                    den(f"{label}{metres}",x,n,*animals)
                    break
                left -= length
            else:
                raise ValueError(f"{label} ends before {metres}")

    trail("NorthTide", TRAIL_NORTH_BEACH, [
        (188,-6,hare),(360,2,crabs),(535,-2,stoats),(720,1,nest),(895,-4,reeds),
        (1060,2,web),(1225,0,runner),(1380,-3,hunt),(1510,4,dark),(1650,-2,runner),
        (1780,2,rock),(1900,-1,pair),(2030,3,dark),(2165,0,pair),(2265,-3,rock)])
    trail("SouthTide", TRAIL_SOUTH_BEACH, [
        (205,5,hare),(390,-2,crabs),(600,1,nest),(780,2,stoats),(955,-3,reeds),
        (1120,0,web),(1275,-2,runner),(1430,3,hunt),(1570,-2,dark),(1715,1,runner),
        (1850,-3,rock),(1980,0,pair),(2100,2,dark)])
    trail("NorthLane", ROAD_NORTH, [
        (195,5,hare),(395,2,stoats),(590,-2,nest),(765,3,reeds),(920,1,web),
        (1085,-2,hunt),(1240,0,runner),(1360,3,dark)])
    trail("SouthLane", ROAD_SOUTH, [
        (182,-5,hare),(390,-3,stoats),(585,1,nest),(765,-2,reeds),(935,2,web),
        (1090,0,hunt),(1245,-2,runner),(1395,1,dark),(1515,2,pair)])
    # Beside the supply road, not on it: carts go by all day.
    trail("EastLane", ROAD_EAST, [(312,34,stoats),(485,30,nest),(625,30,reeds),(815,34,hunt)])
    den("Wild10_20",2065,3985,*nest)              # rolled below until those moved nearer
    # The lane up to the hive is for travellers of about a hundred ranks.
    trail("NorthOrchard", ROAD_NORTH_FARM_SPUR, [(135,2,stoats),(356,-1,nest),(575,2,reeds),(815,0,("redjaw","redjaw_worker",2))])
    trail("SouthOrchard", ROAD_SOUTH_FARM_SPUR, [(148,-2,nest),(340,2,reeds),(561,0,hunt)])
    trail("Bluff", TRAIL_BLUFF, [(145,-1,runner),(324,1,dark),(535,-2,hunt),(690,0,runner)])
    trail("River", TRAIL_RIVER, [(140,1,hunt),(300,-1,dark),(465,0,runner)])

    # One scattered home per suitable patch of hinterland. Keep the area
    # around every resident, gate, puzzle and existing den clear. Independent
    # tile seeds keep edits local. Use dry open ground away from the shore.
    for (gx,gy),b in builders.items():
        rng = random.Random(8301+gy*36+gx)
        for _ in range(12):
            p = x,n = b.ox+rng.randrange(18,174),b.oy+rng.randrange(18,174)
            d = math.dist(p,FONT_POS)
            if d<330 or not (1010<=x<=2310 and 2040<=n<=5880):
                continue
            if any(math.dist(p,site["view"])<60 for site in CLIFFS):
                continue
            if any(math.dist(p,q)<90 for q in occupied) or any(math.dist(p,q)<9 for q in props):
                continue
            if land.ground.crop((x-9,n-9,x+10,n+10)).getextrema() != (GRASS,GRASS):
                continue
            if d<650:
                pool = [hare,stoats,nest]
            elif d<1050:
                pool = [reeds,web,("strider","grey_strider",1)]
            elif d<1500:
                pool = [hunt,dark,("strider","crested_strider",1)]
            else:
                pool = [pair,rock,("hound","gloam_hound",2)]
            den(f"Wild{gx}_{gy}",x,n,*rng.choice(pool))
            break


def crags(prop, land):
    """Stand broken rock along the sea cliffs, where the camera can see it."""
    for s,site in enumerate(CLIFFS):
        rng = random.Random(4400+s)
        groups = {}
        def add(e,n,foot,w,d,h,yaw):
            # One mesh for each 48 m square, so each is drawn only in view.
            groups.setdefault((int(e//48),int(n//48)),[]).append((e,n,foot,w,d,h,yaw))
        edge = site["edge"]
        for (ax,an),(bx,bn) in zip(edge,edge[1:]):
            long = math.dist((ax,an),(bx,bn))
            # Land lies on the right of the line as it is written.
            ox,on = -(bn-an)/long,(bx-ax)/long
            # Faces turned away to the north-west are never on screen.
            seen = ox*.5-on*.866>-.35
            t = rng.uniform(0,3)
            while t<long:
                e,n = ax+(bx-ax)*t/long,an+(bn-an)*t/long
                brink = land.elevation(e-ox*9,n-on*9)
                foot = land.elevation(e+ox*9,n+on*9)
                drop = brink-foot
                if drop>4:
                    w = rng.uniform(1.8,4.2)
                    out = rng.uniform(-2.4,1.2)
                    top = brink-.4-rng.choice([.02,.05,.12,.25,.5])*rng.uniform(.6,1)*drop
                    yaw = math.degrees(math.atan2(ox,-on))
                    add(e+ox*out,n+on*out,foot-1.5,w,rng.uniform(2.4,3.8),top-foot+1.5,yaw+rng.uniform(-14,14))
                    # Fallen blocks at the foot.
                    if seen and rng.random()<.8:
                        q = rng.uniform(7,13)
                        r = rng.uniform(.7,2.0)
                        be,bn_ = e+ox*q+rng.uniform(-2,2),n+on*q+rng.uniform(-2,2)
                        add(be,bn_,min(land.elevation(be,bn_),1.0)-.8 if site["cove"] else land.elevation(be,bn_)-.5,r*1.2,r,r*rng.uniform(1.0,1.7)+.6,rng.uniform(0,360))
                t += rng.uniform(3.4,6.2) if seen else rng.uniform(9,14)
        # A line of fallen blocks where the ground under a cliff is closed.
        laid = []
        for x,n in rng.sample(land.verges[s],len(land.verges[s])):
            if all(math.dist((x,n),p)>3.1 for p in laid):
                laid.append((x,n))
                r = rng.uniform(.55,1.7)
                add(x,n,land.elevation(x,n)-.4,r*1.25,r,r*rng.uniform(.8,1.5)+.9,rng.uniform(0,360))
        for x,n,r,h in site["stacks"]:
            add(x,n,-2.5,r*.72,r*.62,h+2.5,rng.uniform(0,360))
            for k in range(5):
                a = k*1.26+rng.uniform(-.4,.4)
                q = r*rng.uniform(.62,1.0)
                add(x+q*math.cos(a),n+q*math.sin(a),-2.5,r*rng.uniform(.22,.42),r*rng.uniform(.2,.36),
                    2.5+h*rng.uniform(.12,.62),rng.uniform(0,360))
        for k,(_,list_) in enumerate(sorted(groups.items())):
            e0 = round(sum(c[0] for c in list_)/len(list_),1)
            n0 = round(sum(c[1] for c in list_)/len(list_),1)
            # The mesh may lap over a seam, but its node has to stay inside.
            e0 = min(max(e0,e0//TILE*TILE+1),e0//TILE*TILE+TILE-1)
            n0 = min(max(n0,n0//TILE*TILE+1),n0//TILE*TILE+TILE-1)
            flat = ", ".join(f"{v:.2f}" for e,n,y,w,d,h,yaw in list_ for v in (e-e0,y,-(n-n0),w,d,h,yaw))
            prop("res://props/rocks/crags.tscn",e0,n0,name=f"Crags{s+1}{chr(97+k)}",y=0.0,
                 extras={"walk_through":True,"rocks":f"PackedFloat32Array({flat})","number":10*s+k})


def scatter(builders, land):
    """Group trees into actual woods. Reserve lanes, farm plots, encounters
    and marker approaches before placing anything with a footprint."""
    clear = Image.new("L",land.ground.size)
    draw = ImageDraw.Draw(clear)
    for line,r in ALL_ROADS:
        draw.line(line,fill=1,width=int(2*r+12),joint="curve")
    for pts in FIELDS:
        draw.polygon(pts,fill=1)
    for x,n,r in [(1440,3936,100),(1655,3995,113),(1780,3860,45),
                  (1440,6020,65),(2039,3720,45),(874,2038,39),
                  (1680,2910,65),(1308,3928,52),(1460,5260,25),(*LIGHTHOUSE,50),(1090,4246,34),(1110,4214,26),(*CAVE,29),(*HIVE,27),(*HIVE_CRACK,17),
                  *[(s["view"][0]+q*.5,s["view"][1]-q*.866,34) for s in CLIFFS for q in (-45,-10,25)]]:
        draw.ellipse((x-r,n-r,x+r,n+r),fill=1)
    for b in builders.values():
        for _,rp,lx,_,ln,*_ in b.props+b.markers:
            x,n = b.ox+lx,b.oy+ln
            r = 21 if "/markers/" in rp else 8 if "buildings/" in rp else 4
            draw.ellipse((x-r,n-r,x+r,n+r),fill=1)

    # Broken hedgerows echo the slanted plot edges, leaving gaps to turn in.
    for j,pts in enumerate(FIELDS):
        for a,b in zip(pts,pts[1:]):
            if math.dist(a,b)<65:
                continue
            for i in range(7):
                f = .27+(.4 if j%2 else 0)+i*1.6/math.dist(a,b)
                x,n = a[0]+(b[0]-a[0])*f,a[1]+(b[1]-a[1])*f
                if land.ground.getpixel((int(x),int(n)))!=GRASS:
                    continue
                tile = builders[int(x//TILE),int(n//TILE)]
                tile.add_prop("res://props/plants/shrub_b.tscn",x,n,41*i,1.3+.23*(i%3),
                              extras={"walk_through":True})
    for (gx,gy),b in builders.items():
        rng = random.Random(101*gy+gx)
        def place(kind,x,n,scale,soft=False):
            if not (b.ox+3<x<b.ox+189 and b.oy+3<n<b.oy+189):
                return
            pt = int(x),int(n)
            if clear.getpixel(pt) or land.ground.getpixel(pt) not in (GRASS,SAND):
                return
            b.add_prop(f"res://props/{kind}.tscn",x,n,rng.randrange(360),scale,
                       extras={"walk_through":True} if soft else None)
            r = 1.2 if soft else 4.3
            draw.ellipse((x-r,n-r,x+r,n+r),fill=1)

        for i in range(59):
            x,n = b.ox+rng.uniform(4,188),b.oy+rng.uniform(4,188)
            if land.ground.getpixel((int(x),int(n))) == SAND:
                if rng.random()<.55:
                    place("rocks/shore_rocks_a",x,n,rng.uniform(.6,1.5))
                continue
            forest = max(math.exp(-((x-e)/w)**2-((n-y)/h)**2) for e,y,w,h in WOODS)
            if rng.random()<.062+.9*forest:
                for _ in range(rng.randint(3,6)):
                    tree = "birch_a" if rng.random()<(.62 if 2750<n<3800 else .23) else rng.choice(["spruce_a","spruce_b","spruce_c"])
                    place("trees/"+tree,x+rng.uniform(-13,13),n+rng.uniform(-13,13),rng.uniform(.86,1.62))
                place("plants/shrub_b",x,n,1.8,True)
            elif rng.random()<.18:
                place("rocks/"+rng.choice(["pitted_boulder","mossy_rock_e","mossy_rock_b"]),x,n,rng.uniform(.8,1.65))
        # Reed beds on the backwaters and gravel bars, clear of the ford.
        if 10<=gx<=12 and 14<=gy<=19:
            for i in range(460):
                x,n = b.ox+rng.uniform(4,188),b.oy+rng.uniform(4,188)
                if land.ground.getpixel((int(x),int(n)))==SAND:
                    for j in range(4):
                        place("plants/marsh_reeds",x+rng.uniform(-4,4),n+rng.uniform(-4,4),rng.uniform(1,2),True)


def overview(land, keys):
    """A labelled chart of the whole Reach, 4 m a pixel, with every authored
    tile outlined and a scale bar, for judging sizes and distances."""
    import numpy as np
    img = np.asarray(land.rgb(land.macro)).astype(float)
    grown = lambda a: np.asarray(Image.fromarray(np.float32(a)).resize((WORLD_W//4,WORLD_H//4),Image.Resampling.BILINEAR))
    turf = (img[...,1]>img[...,0]) & (img[...,1]>img[...,2])
    for name,tint in (("broad",(48,96,32)),("spruce",(22,66,56)),("marsh",(98,116,66)),("heath",(142,112,112)),("felled",(164,136,90))):
        a = grown(frontier.country()[name])[::-1,:,None]*.7*turf[...,None]
        img = img*(1-a)+np.array(tint)*a
    gn,gx = np.gradient(grown(land.posts))
    lit = np.clip(1+(gx-gn)*.35,.45,1.35)[::-1,:,None]
    img = np.where((img[...,2]>img[...,0]*1.8)[...,None],img,img*lit)
    chart = Image.fromarray(np.uint8(np.clip(img,0,255)))
    draw = ImageDraw.Draw(chart,"RGBA")
    at = lambda x,n: (x/4,(WORLD_H-n)/4)
    for gx,gy in keys:
        x,y = at(gx*TILE,(gy+1)*TILE)
        draw.rectangle((x,y,x+TILE//4-1,y+TILE//4-1),outline=(255,220,80,60))
    from PIL import ImageFont
    font = lambda size: ImageFont.load_default(size)
    for name,x,n in [("Pebblewick",*FONT_POS),("Cedarhearth",*frontier.CEDARHEARTH),("Fort Rostock",*frontier.ROSTOCK),
                     ("Tamarak",*frontier.TAMARAK),("Chum's Toll",*frontier.TOLL),("Saint Jonn's Bridge",*frontier.JONNS),
                     ("Logging camp",*frontier.CAMP),("Sinners Refuge",*upper.REFUGE)]:
        x,y = at(x,n)
        draw.ellipse((x-7,y-7,x+7,y+7),fill=(255,244,214),outline=(40,30,20))
        draw.text((x,y+10),name,font=font(26),fill=(255,248,226),stroke_width=3,stroke_fill=(30,24,18),anchor="ma")
    for name,pts in frontier.LAKES.items():
        xs,ns = [min(max(p[0],0),WORLD_W) for p in pts],[min(max(p[1],0),WORLD_H) for p in pts]
        x,y = at((min(xs)+max(xs))/2,(min(ns)+max(ns))/2)
        draw.text((x,y),f"{name}\n{(max(xs)-min(xs))/1000:.1f} x {(max(ns)-min(ns))/1000:.1f} km",font=font(24),
                  fill=(226,240,255),stroke_width=3,stroke_fill=(16,30,70),anchor="mm",align="center")
    x,y = 60,WORLD_H//4-60
    draw.rectangle((x,y,x+250,y+8),fill=(255,248,226),outline=(30,24,18))
    draw.text((x+125,y-8),"1 km, about 2 min 34 s on foot",font=font(22),fill=(255,248,226),stroke_width=3,stroke_fill=(30,24,18),anchor="mb")
    return chart


def main():
    # --upper: only the tiles round the Upper Lakes (upper.py), for whoever changes what stands
    # there. The land itself, its pictures and every other tile stay as they are.
    # --only 8_17,9_17: the same for these.
    only = set()
    if "--only" in sys.argv:
        only = {tuple(map(int,k.split("_"))) for k in sys.argv[sys.argv.index("--only")+1].split(",")}
    part = "--upper" in sys.argv or bool(only)
    if "--force" not in sys.argv and not part:
        sys.exit("Pass --force to regenerate every authored tile, replacing manual edits, --upper for those of the Upper Lakes, or --only 8_17,9_17 for these.")
    print(f"Building The Penobay Reach Stage 1 ({GRID_W}x{GRID_H} grid @ {TILE}m = {WORLD_W}x{WORLD_H}m)...", flush=True)

    TILES.mkdir(parents=True, exist_ok=True)
    BAKED.mkdir(parents=True, exist_ok=True)

    # Blank 192x192 tile templates
    if not part:
        Image.new("RGB", (TILE, TILE), PALETTE[GRASS]).save(TILES / "blank_ground.png")
        Image.new("RGB", (TILE, TILE), (0, 0, 0)).save(TILES / "blank_height.png")

    keys = sorted(frontier.tiles(water_mask()))
    land = Landscape(ALL_ROADS, set(keys))
    # Always, also with --upper: the tiles' heights are read against relief.png (ground.gd), so an
    # old one lifts or sinks the ground of the new tiles.
    land.save(WORLD)

    # Authored tiles (192x192 ground/height PNG + .tscn)
    print(f"Authoring {len(keys)} tiles (192m each)...", flush=True)
    builders = {(gx, gy): TileBuilder(gx, gy, land) for (gx, gy) in keys}
    mine = [k for k in keys if (k in only if only else not part or upper.mine(*k))]
    populate_world(builders, land, mine)

    for (gx, gy) in mine:
        stem = f"{gx}_{gy}"
        g_path = TILES / f"{stem}_ground.png"
        h_path = TILES / f"{stem}_height.png"
        s_path = TILES / f"{stem}.tscn"

        g_img = land.tile(gx, gy)
        g_img.save(g_path)
        land.tile_height(gx, gy).save(h_path)
        builders[(gx, gy)].write_tscn(s_path)

    # Signposts (0.55): the plain ones placed above only keep their spots
    # clear of trees. These know where the roads go.
    import signs
    signs.write(signs.plan(), {*mine,*([] if only else [(22,37)])} if part else None)       # the Carry begins there

    if part:
        print(f"{len(mine)} tiles written. Next run: godot --headless --path game -s world/rebake.gd", flush=True)
        return
    stones.pines()

    overview(land, keys).save(ROOT / "docs" / "art" / "penobay-overview.png", optimize=True)
    print("Done! Next run: godot --headless --path game -s world/rebake.gd", flush=True)

if __name__ == "__main__":
    main()
