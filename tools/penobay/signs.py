#!/usr/bin/env python3
"""Signposts that point the right way (0.55).

Which way each arm points and how long the walk is are worked out from the
roads themselves (build_world.py ALL_ROADS), so a sign cannot be wrong while
the roads are right. Only sign nodes in the tile scenes are touched.

    python3 tools/penobay/signs.py            say what would be written
    python3 tools/penobay/signs.py --write    write it into world/tiles
    godot --headless --path game -s world/rebake.gd

build_world.py --force ends by doing the same. Run this again after moving a
road. Signs name only what the concept map names. Places meant to be found
(the Wickless, the ford, Oda's ring, Smuggler's Rest, Ebbrock) never appear.
"""
import heapq
import math
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_world as world  # noqa: E402
import frontier  # noqa: E402

PACE = 6.5 * 60     # metres a minute at an easy run (motion.gd max_speed)
OLD = "res://props/village/signpost.tscn"
NEW = "res://props/village/fingerpost.tscn"
KEPT = {"NoticeBoard"}

# Where the road to each place ends. True: the way is shut for now. None is
# since 0.56, when the land beyond the old roadblocks was joined on.
PLACES = {
    "pebblewick": ((1440, 3955), False),
    "netting": ((1333, 3928), False),
    "kilnside": ((1471, 3966), False),
    "threadmarket": ((1482, 3928), False),
    "ryebarrow": ((1680, 4560), False),
    "sorrelmead": ((1560, 3480), False),
    "north_beach": ((1101, 4598), False),
    "south_beach": ((1200, 3420), False),
    "moonpool": ((1412, 5844), False),
    "heron_steps": (frontier.JONNS, False),
    "cedarhearth": ((3862, 6690), False),
    "tollboard": (frontier.TOLL, False),
    "fort_rostock": ((5462, 4180), False),
    "tamarak": ((4400, 1764), False),
    "lighthouse": ((1066, 4275), False),
    "sinners_refuge": ((6090, 9632), False),
    "longreach": ((6250, 9985), False),
}
# name, where, scale, arms, note. Where is the spot itself for the village
# signs; the others find the clear verge nearest a point on the road.
SIGNS = [
    ("GreenNorthSign", (1436, 3952), 1.2, "ryebarrow north_beach moonpool", ""),
    ("GreenEastSign", (1456, 3941), 1.2, "threadmarket kilnside fort_rostock", ""),
    ("GreenWestSign", (1424, 3938), 1.2, "netting north_beach south_beach", ""),
    ("GreenSouthSign", (1440, 3920), 1.2, "sorrelmead south_beach tamarak", ""),
    ("EastLaneSign", (1478, 3949), 1.2, "kilnside pebblewick tollboard", ""),
    ("NorthFarmsSign", (1560, 4340), 1.1, "pebblewick north_beach heron_steps", ""),
    ("NorthFieldsSign", (1712, 4618), 1.1, "pebblewick cedarhearth", ""),
    ("RedjawWarningSign", (1720, 4920), 1.1, "ryebarrow pebblewick",
     "Red clay past here. Don’t put your hand in it."),
    ("NorthRoadSign", (1850, 4780), 1.1, "pebblewick heron_steps cedarhearth", ""),
    ("NERoadSign", (2280, 5040), 1.1, "pebblewick heron_steps cedarhearth", ""),
    ("LighthouseSign", (1231, 4266), 1.1, "lighthouse pebblewick north_beach", ""),
    ("NorthShoreSign", (1209, 4342), 1.1, "pebblewick north_beach moonpool", ""),
    ("NorthBeachSign", (1130, 4475), 1.1, "pebblewick ryebarrow moonpool", ""),
    ("LongBeachSign", (972, 4845), 1.1, "pebblewick moonpool", ""),
    ("BluffFootSign", (997, 5380), 1.1, "moonpool ryebarrow pebblewick", ""),
    ("BluffSign", (1460, 5240), 1.1, "moonpool ryebarrow pebblewick", ""),
    ("MoonpoolSign", (1340, 5700), 1.1, "moonpool pebblewick", ""),
    ("EastRoadHalfwaySign", (1760, 3930), 1.1, "pebblewick tollboard fort_rostock", ""),
    ("EastRoadFarSign", (2000, 3915), 1.1, "pebblewick tollboard", ""),
    ("EastRoadSign", (2392, 3901), 1.1, "pebblewick tollboard fort_rostock", ""),
    ("SouthFarmsSign", (1560, 3480), 1.1, "pebblewick south_beach tamarak", ""),
    ("SouthFieldsSign", (1680, 3220), 1.1, "sorrelmead pebblewick tamarak", ""),
    ("SERoadSign", (2326, 2692), 1.1, "pebblewick tamarak", ""),
    ("SouthBeachSign", (1200, 3420), 1.1, "pebblewick sorrelmead", ""),
    ("LongShoreSign", (980, 3135), 1.1, "south_beach pebblewick", ""),
    ("LastSign", (1036, 2460), 1.1, "south_beach pebblewick",
     "The path goes on. Nobody says where."),
    # Past the old roadblocks (0.56).
    ("JonnsBridgeSign", (3064, 5169), 1.1, "pebblewick cedarhearth", ""),
    ("DownsSign", (3836, 6010), 1.1, "cedarhearth heron_steps pebblewick", ""),
    ("CedarhearthSign", (3862, 6690), 1.1, "heron_steps pebblewick fort_rostock", ""),
    ("TollSign", (4590, 3835), 1.1, "tollboard fort_rostock pebblewick", ""),
    ("MillSign", (4909, 3825), 1.1, "tollboard fort_rostock", ""),
    # Not the way round by the ford: people only hint at that one.
    ("RostockSign", (5454, 4184), 1.1, "tollboard pebblewick cedarhearth", ""),
    ("SouthwoodSign", (2760, 2380), 1.1, "tamarak pebblewick", ""),
    ("ShallowsSign", (4010, 1790), 1.1, "tamarak pebblewick", ""),
    ("TamarakSign", (4098, 1769), 1.1, "sorrelmead pebblewick", ""),
    # The Long Carry (0.100). Nobody has put a sign on the Dark Shore.
    ("CarrySign", (4240, 7185), 1.1, "cedarhearth sinners_refuge", ""),
    ("CarryHalfwaySign", (4470, 8470), 1.1, "sinners_refuge cedarhearth", ""),
    ("CarryEndSign", (5800, 9640), 1.1, "sinners_refuge cedarhearth", ""),
    ("LakeSign", (6160, 9720), 1.1, "sinners_refuge longreach", ""),
]


class Roads:
    """Every road as points a few metres apart, joined where they touch."""

    def __init__(self):
        # Travellers cross the green freely: a ring stands in for it.
        ring = [(1440 + 20 * math.sin(a * math.tau / 24), 3936 + 20 * math.cos(a * math.tau / 24)) for a in range(25)]
        # So does a line across Cedarhearth, to where the timber road sets out.
        across = [frontier.NORTH[-1], frontier.TIMBER[0]]
        # And one up to where the path through the Northwood does.
        north = [frontier.NORTH[-1], frontier.NORTHWOOD[0]]
        self.lines = [(ring, 1.0), (across, 1.0), (north, 1.0), *world.ALL_ROADS]
        self.at, self.links, owner = [], [], []
        for k, (line, _) in enumerate(self.lines):
            last = None
            for a, b in zip(line, line[1:]):
                n = max(1, math.ceil(math.dist(a, b) / 5))
                for i in range(n + (b == line[-1])):
                    p = (a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n)
                    self.at.append(p)
                    owner.append(k)
                    self.links.append([])
                    if last is not None:
                        self.join(last, len(self.at) - 1)
                    last = len(self.at) - 1
        self.xy = np.array(self.at)
        for i, p in enumerate(self.at):
            for j in np.nonzero(np.hypot(*(self.xy - p).T) < 8)[0]:
                if j > i and owner[j] != owner[i]:
                    self.join(i, int(j))

        # A lane that stops at another road's edge still leads onto it.
        for k in range(len(self.lines)):
            mine = [i for i, o in enumerate(owner) if o == k]
            for i in (mine[0], mine[-1]):
                gap = np.hypot(*(self.xy - self.at[i]).T)
                gap[mine] = 1e9
                if gap.min() < 25:
                    self.join(i, int(gap.argmin()))

    def join(self, i, j):
        far = math.dist(self.at[i], self.at[j])
        self.links[i].append((j, far))
        self.links[j].append((i, far))

    def nearest(self, p):
        return int(np.hypot(*(self.xy - p).T).argmin())

    def path(self, a, b):
        """(metres, points) of the shortest way by road."""
        start, end = self.nearest(a), self.nearest(b)
        best, came, queue = {start: 0.0}, {}, [(0.0, start)]
        while queue:
            d, i = heapq.heappop(queue)
            if i == end:
                break
            if d > best[i]:
                continue
            for j, far in self.links[i]:
                if d + far < best.get(j, 1e9):
                    best[j] = d + far
                    came[j] = i
                    heapq.heappush(queue, (d + far, j))
        if end not in best:
            raise SystemExit(f"no road from {a} to {b}")
        way = [end]
        while way[-1] != start:
            way.append(came[way[-1]])
        return best[end], [self.at[i] for i in reversed(way)]

    def verge(self, p):
        """Metres outside the edge of the nearest road, negative when on one."""
        if not hasattr(self, "edges"):
            self.edges = np.array([(*a, *b, r) for line, r in self.lines for a, b in zip(line, line[1:])], float)
        a, d, r = self.edges[:, :2], self.edges[:, 2:4] - self.edges[:, :2], self.edges[:, 4]
        off = np.subtract(p, a)
        f = np.clip((off * d).sum(1) / np.maximum((d * d).sum(1), 1e-9), 0, 1)
        return float((np.hypot(*(off - d * f[:, None]).T) - r).min())


def bearing(a, b):
    return round(math.degrees(math.atan2(b[0] - a[0], b[1] - a[1]))) % 360


def arms_for(roads, at, names):
    """["place degrees minutes"], degrees clockwise from north as the road
    leaves the sign. The word shut stands in for minutes when the way is."""
    out = []
    for place in names.split():
        goal, shut = PLACES[place]
        far, way = roads.path(at, goal)
        # Look along the road past the junction itself.
        ahead = next((p for p in way if math.dist(p, at) >= 22), way[-1])
        turn = bearing(at, ahead if math.dist(ahead, at) > 4 else goal)
        out.append((shut, far, f"{place} {turn} {'shut' if shut else round(far / PACE)}"))
    return [line for _, _, line in sorted(out)]


class Land:
    def __init__(self):
        z = np.asarray(Image.open(world.WORLD / "relief.png").convert("RGB")).astype(float)[::-1]
        self.posts = (z[..., 0] * 256 + z[..., 1]) * (64 / 65535)

    def height(self, x, n):
        rise = map_coordinates(self.posts, [[n / 8 - .5], [x / 8 - .5]], prefilter=False, mode="nearest")[0]
        return rise + self.pixel(x, n, "height")[0] * (4 / 255)

    def pixel(self, x, n, which):
        gx, gy = int(x // 192), int(n // 192)
        picture = Image.open(world.TILES / f"{gx}_{gy}_{which}.png").convert("RGB")
        return picture.getpixel((int(x - gx * 192), 191 - int(n - gy * 192)))


def props_near(p):
    """Everything standing within reach: (distance, is it only a plant)."""
    out = []
    for gx in {int((p[0] + d) // 192) for d in (-15, 15)}:
        for gy in {int((p[1] + d) // 192) for d in (-15, 15)}:
            path = world.TILES / f"{gx}_{gy}.tscn"
            if not path.exists():
                continue
            text = path.read_text()
            names = dict(re.findall(r'path="([^"]+)" id="([^"]+)"', text))
            names = {v: k for k, v in names.items()}
            for ref, spot in re.findall(r'instance=ExtResource\("([^"]+)"\)\]\ntransform = Transform3D\(([^)]*)\)', text):
                if names[ref] in (OLD, NEW):
                    continue
                v = [float(s) for s in spot.split(",")]
                out.append(((gx * 192 + v[9], gy * 192 - v[11]), names[ref]))
    return out


def stand(roads, land, near):
    """The clear verge closest to a junction. The camera looks north-north-
    west, so a spot on the far side is preferred: nothing hides it there."""
    about = props_near(near)
    best = None
    for dx in np.arange(-14, 14.1, 1):
        for dn in np.arange(-14, 14.1, 1):
            p = (near[0] + dx, near[1] + dn)
            if not .7 <= roads.verge(p) <= 3:
                continue
            if tuple(land.pixel(*p, "ground")) not in (world.PALETTE[world.GRASS], world.PALETTE[world.SAND]):
                continue
            room = min((math.dist(p, q) - (0 if "/plants/" in kind else 8 if "/buildings/" in kind else 2.2) for q, kind in about), default=99)
            if room < .8:
                continue
            score = math.hypot(dx, dn) - .35 * (dn * .87 - dx * .5)
            if best is None or score < best[0]:
                best = (score, p)
    if best is None:
        raise SystemExit(f"no room for a sign near {near}")
    return best[1]


def plan():
    roads, land, out = Roads(), Land(), []
    for name, near, scale, names, note in SIGNS:
        at = near if name.startswith("Green") or name == "EastLaneSign" else stand(roads, land, near)
        out.append(dict(name=name, at=at, y=land.height(*at), scale=scale, arms=arms_for(roads, near, names), note=note))
    return out


def write(signs, only=None):
    """Swap the sign nodes in the tile scenes, or in those tiles only, and leave the rest alone."""
    changed = 0
    for path in sorted(world.TILES.glob("*_*.tscn")):
        gx, gy = map(int, path.stem.split("_"))
        if only is not None and (gx, gy) not in only:
            continue
        mine = [s for s in signs if (int(s["at"][0] // 192), int(s["at"][1] // 192)) == (gx, gy)]
        old = text = path.read_text()
        refs = {rp: rid for rp, rid in re.findall(r'path="([^"]+)" id="([^"]+)"', text)}
        for rp in (OLD, NEW):
            if rp in refs:
                for block in re.findall(r'\[node name="[^"]*"[^\n]*instance=ExtResource\("%s"\)\]\n(?:[^\[\n][^\n]*\n)*\n?' % re.escape(refs[rp]), text):
                    if re.match(r'\[node name="([^"]*)"', block).group(1) not in KEPT:
                        text = text.replace(block, "")
                if f'ExtResource("{refs[rp]}")' not in text:
                    text = re.sub(r'\[ext_resource [^\n]*path="%s"[^\n]*\n' % re.escape(rp), "", text)
        if mine:
            head = text.index("\n\n[node name=\"Tile\"")
            text = text[:head] + f'\n[ext_resource type="PackedScene" uid="{world.read_uid(NEW)}" path="{NEW}" id="sign"]' + text[head:]
            nodes = ""
            for s in mine:
                x, n = s["at"][0] - gx * 192, s["at"][1] - gy * 192
                k = s["scale"]
                nid = world.stable_node_id(f"sign:{s['name']}")
                nodes += (f'[node name="{s["name"]}" type="Node3D" parent="Props" unique_id={nid} instance=ExtResource("sign")]\n'
                          f'transform = Transform3D({k:g}, 0, 0, 0, {k:g}, 0, 0, 0, {k:g}, {x:.2f}, {s["y"]:.2f}, {-n:.2f})\n'
                          "arms = Array[String]([" + ", ".join(f'"{a}"' for a in s["arms"]) + "])\n"
                          + (f'note = "{s["note"]}"\n' if s["note"] else "") + "\n")
            cut = text.find('[node name="Markers"')
            text = text[:cut] + nodes + text[cut:] if cut >= 0 else text.rstrip("\n") + "\n\n" + nodes.rstrip("\n") + "\n"
        text = text.rstrip("\n") + "\n"
        if text != old:
            path.write_text(text)
            changed += 1
    return changed


def main():
    signs = plan()
    for s in signs:
        print(f"{s['name']:20} ({s['at'][0]:.0f}, {s['at'][1]:.0f})  " + "  |  ".join(s["arms"]))
    if "--write" in sys.argv:
        print(write(signs), "tiles changed. Next: godot --headless --path game -s world/rebake.gd")


if __name__ == "__main__":
    main()
