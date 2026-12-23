"""The Redjaw Hive (0.49): four decks of tunnels and the Old Cut, drawn from
the plans below and written as underground tiles (game/world/ground.gd DEEP).

    python3 tools/penobay/build_hive.py --look      (plans only, as pictures)
    python3 tools/penobay/build_hive.py --map       (one labelled sheet for docs/bestiary.md)
    python3 tools/penobay/build_hive.py --force
    godot --headless --path game -s world/rebake.gd

Every plan is in metres east and north of its own deck's south-west corner.
A chamber is (x, n, radius, height, floor[, stretch east]). A tunnel joins two
chambers and finds its own bends: the same ones every time, clear of whatever
it does not lead to. A seam is a line across a dead-straight tunnel; the hive
goes on beyond it on another deck. Requires Pillow, numpy and scipy.
"""
import math
import random
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter, label

import build_world as world

TILE = 192
DEEP = 64
CLAY, RESIN, WAX, FUNGUS, POOL, SOLID = 1, 2, 3, 0, 4, 5
TOP = 64.0      # metres that white stands for in a height picture
APART = 4.0     # metres of earth between things that do not meet

F, W, S, J, M, G, B, D, Q = ("redjaw_" + k for k in
    ("forager", "worker", "scout", "warrior", "maw", "guard", "broodling", "warden", "queen"))


def den(variant, count, dx=0, dn=0):
    return variant, count, dx, dn


# ------------------------------------------------------------------- the plans
# tile: the south-west one. size: tiles east and north. half: tunnels' half width.
DECKS = {
    # Warm clay close under the farms. Foragers barely look up; the first
    # workers do; two scouts at the far end teach what a shriek means.
    "Runs": dict(
        tile=(64, 20), size=(2, 2), half=2.9, region="hive_runs", glow="glowworms", dress=["roots", "spoil"],
        chambers=dict(
            Threshold=(198, 72, 10.5, 45, CLAY), WestRun=(128, 94, 9, 43, CLAY), EastRun=(258, 90, 9.5, 43, CLAY),
            Crossing=(192, 132, 12, 41, CLAY), Middens=(70, 120, 10, 42, CLAY), Larder=(56, 188, 11, 38, CLAY),
            Elbow=(124, 170, 9, 39, CLAY), RootHall=(192, 204, 14, 36, CLAY), Sump=(254, 158, 9, 39, CLAY),
            Lofts=(322, 126, 10, 41, CLAY), Granary=(332, 196, 11.5, 36, CLAY), Kink=(266, 226, 9, 35, CLAY),
            Fork=(122, 238, 10, 34, CLAY), Seep=(56, 262, 9.5, 33, CLAY), Gallery=(192, 278, 11, 32, CLAY),
            Turnings=(268, 296, 10, 31, CLAY), EastDrop=(334, 270, 9.5, 33, CLAY), WestDrop=(112, 312, 10, 30, CLAY),
            LowHall=(196, 330, 10.5, 29, CLAY),
            NookW=(26, 78, 6, 43, CLAY), NookE=(362, 84, 6, 42, CLAY), NookS=(300, 38, 6.5, 44, CLAY), NookN=(324, 340, 7, 30, CLAY)),
        tunnels="""Threshold-WestRun Threshold-EastRun Threshold-Crossing WestRun-Middens WestRun-Crossing Middens-Larder
            Middens-NookW Elbow-Crossing Crossing-Sump EastRun-Lofts EastRun-Sump EastRun-NookS Lofts-Granary Lofts-NookE Sump-Granary
            Crossing-RootHall Elbow-RootHall RootHall-Kink Granary-Kink Granary-EastDrop Kink-Turnings EastDrop-Turnings
            Larder-Seep Larder-Fork Elbow-Fork RootHall-Gallery Fork-Gallery Fork-WestDrop Seep-WestDrop Gallery-LowHall
            Gallery-Turnings WestDrop-LowHall Turnings-NookN""".split(),
        seams=dict(
            MouthBelow=("Threshold", (198, 34), (0, -1), 45.5, 1.7, "MouthAbove", 4.4),
            WestFall=("WestDrop", (112, 350), (0, 1), 25, 2.6, "WestRise", 6.4),
            LowFall=("LowHall", (196, 360), (0, 1), 25, 2.6, "MidRise", 6.4),
            EastFall=("EastDrop", (334, 310), (0, 1), 28, 2.6, "EastRise", 6.4)),
        dens=dict(
            Threshold=[den(F, 1, 4, 4)], WestRun=[den(F, 2)], EastRun=[den(F, 2)], Crossing=[den(F, 3, 0, 3)],
            Middens=[den(F, 3)], NookW=[den(W, 1)], NookS=[den(F, 2)], NookE=[den(W, 2)], Elbow=[den(F, 2)], Sump=[den(W, 1)],
            Lofts=[den(F, 2, -3), den(W, 1, 4, 3)], Larder=[den(W, 2)], RootHall=[den(F, 2, -7, -3), den(W, 2, 6, 4)],
            Granary=[den(W, 2, 4), den(F, 2, -5, -2)], Kink=[den(W, 2)], Fork=[den(W, 2)], Seep=[den(W, 3)], Gallery=[den(W, 2), den(S, 1, 5, 4)],
            Turnings=[den(W, 3)], EastDrop=[den(W, 2)], WestDrop=[den(W, 3)], LowHall=[den(W, 2), den(S, 1, -5, 3)],
            NookN=[den(W, 3), den(S, 1, 3, 2)]),
        props=dict(Larder=["larder", "larder", "larder"], Granary=["larder"] * 5, Middens=["husk", "husk", "spoil"], RootHall=["roots"] * 7 + ["pillar"],
                   Crossing=["pillar", "roots"], NookE=["husk"], NookN=["husk", "larder"], NookS=["spoil", "larder"], NookW=["larder", "larder"],
                   Seep=["glowcaps", "glowcaps"], Threshold=["roots", "roots"])),
    # Where the hive grows its food. Scouts range between the beds, and the
    # first warriors keep the ways down.
    "Gardens": dict(
        tile=(67, 20), size=(2, 2), half=2.9, region="hive_gardens", glow="glowcaps", dress=["glowcaps", "spoil"],
        chambers=dict(
            WestBeds=(78, 70, 10, 39, FUNGUS), MidBeds=(196, 68, 10, 39, FUNGUS), EastBeds=(310, 72, 10, 39, FUNGUS),
            Nursery=(134, 112, 15, 36, FUNGUS, 1.2), Terrace=(254, 114, 13, 35, FUNGUS), GreatGarden=(192, 180, 22, 31, FUNGUS, 1.15),
            Sorting=(54, 132, 9, 35, CLAY), Store=(66, 198, 11, 32, CLAY), Press=(116, 236, 10, 30, CLAY),
            Cellar=(54, 262, 9.5, 29, CLAY), Sweetroom=(328, 138, 10, 34, WAX), Vats=(322, 206, 12, 31, CLAY),
            Bend=(258, 230, 10, 30, CLAY), Hush=(338, 280, 9.5, 28, CLAY), Rookery=(190, 254, 11.5, 28, CLAY),
            WestGate=(124, 302, 11, 26, RESIN), EastGate=(256, 302, 12, 26, RESIN), Between=(190, 334, 9.5, 24, CLAY),
            NookW=(26, 90, 6, 38, CLAY), NookE=(360, 104, 6, 38, FUNGUS), NookN=(336, 340, 7.5, 26, CLAY), Dregs=(52, 326, 8, 27, FUNGUS)),
        tunnels="""WestBeds-Nursery MidBeds-Nursery MidBeds-Terrace EastBeds-Terrace EastBeds-NookE EastBeds-Sweetroom WestBeds-NookW
            WestBeds-Sorting Sorting-Store Nursery-GreatGarden Terrace-GreatGarden Sweetroom-Vats Sorting-Nursery Store-Press Store-Cellar GreatGarden-Press
            GreatGarden-Rookery Vats-Bend GreatGarden-Bend Vats-Hush Press-WestGate Cellar-WestGate Cellar-Dregs Rookery-WestGate Rookery-EastGate
            Bend-EastGate Hush-EastGate Hush-NookN WestGate-Between EastGate-Between""".split(),
        seams=dict(
            WestRise=("WestBeds", (78, 34), (0, -1), 43, 2.6, "WestFall", 6.4),
            MidRise=("MidBeds", (196, 32), (0, -1), 43, 2.6, "LowFall", 6.4),
            EastRise=("EastBeds", (310, 36), (0, -1), 43, 2.6, "EastFall", 6.4),
            CutBelow=("Cellar", (20, 262), (-1, 0), 30, 1.7, "CutAbove", 4.4),
            WestSink=("WestGate", (124, 346), (0, 1), 21, 2.6, "WestStair", 6.4),
            EastSink=("EastGate", (256, 348), (0, 1), 21, 2.6, "EastStair", 6.4)),
        dens=dict(
            WestBeds=[den(W, 3)], MidBeds=[den(W, 3)], EastBeds=[den(W, 3)], Nursery=[den(W, 3, -7), den(S, 1, 8, 3)], Terrace=[den(W, 3), den(S, 1, 5, -4)],
            GreatGarden=[den(W, 4, -12, 4), den(W, 3, 12, -5), den(S, 2, 4, 12)], Sorting=[den(W, 4)], NookW=[den(M, 1)], NookE=[den(S, 2)],
            Store=[den(J, 2), den(W, 2, -5, 4)], Press=[den(J, 2)], Sweetroom=[den(S, 1), den(W, 3, 4, -3)], Vats=[den(J, 2, 4), den(W, 3, -5)], Bend=[den(M, 1)],
            Hush=[den(M, 2)], Rookery=[den(S, 3)], WestGate=[den(J, 3)], EastGate=[den(J, 3)], Between=[den(M, 2)], NookN=[den(J, 2), den(S, 1)], Dregs=[den(M, 1)]),
        props=dict(Nursery=["fungus_bed"] * 5, Terrace=["fungus_bed"] * 4, GreatGarden=["fungus_bed"] * 10, WestBeds=["fungus_bed"] * 2, MidBeds=["fungus_bed"] * 2,
                   EastBeds=["fungus_bed"] * 2, NookE=["fungus_bed"], Store=["larder"] * 4, Vats=["larder"] * 3 + ["pillar"], Press=["larder"] * 2, Sorting=["spoil", "larder"],
                   Rookery=["pillar", "husk"], WestGate=["resin"] * 2, EastGate=["resin"] * 2, Hush=["husk"] * 3, Dregs=["fungus_bed", "husk"], NookN=["husk", "larder"], NookW=["husk"]),
        pools=[(192, 180, 6.5)]),
    # The barracks. Dens boil over without much warning, and maws lie in the
    # floor of the short cuts.
    "Warrens": dict(
        tile=(70, 20), size=(2, 2), half=3.0, region="hive_warrens", glow="resin", dress=["husk", "resin"],
        chambers=dict(
            WestPost=(96, 70, 10, 36, RESIN), EastPost=(286, 70, 10, 36, RESIN), Drill=(190, 94, 13, 33, RESIN),
            Racks=(48, 118, 9.5, 33, CLAY), LowBarrack=(134, 148, 11.5, 31, RESIN), HighBarrack=(248, 150, 11.5, 31, RESIN),
            Spines=(336, 116, 9.5, 33, CLAY), WestBarrack=(68, 196, 12, 28, RESIN), Muster=(190, 212, 20, 26, RESIN, 1.15), EastBarrack=(318, 194, 12, 28, RESIN),
            WestWatch=(116, 264, 10, 24, CLAY), EastWatch=(264, 264, 10, 24, CLAY), Bonepit=(48, 276, 10, 25, CLAY), Moults=(336, 268, 10, 25, CLAY),
            GuardGate=(190, 308, 14, 20, RESIN), Hollow=(338, 336, 8, 24, CLAY), Snare=(28, 172, 6, 30, CLAY)),
        tunnels="""WestPost-Drill EastPost-Drill WestPost-Racks EastPost-Spines Racks-LowBarrack Racks-Snare Racks-WestBarrack Drill-LowBarrack Drill-HighBarrack Spines-HighBarrack
            Spines-EastBarrack LowBarrack-Muster HighBarrack-Muster LowBarrack-WestBarrack HighBarrack-EastBarrack WestBarrack-WestWatch WestBarrack-Bonepit Muster-WestWatch Muster-EastWatch
            EastBarrack-EastWatch EastBarrack-Moults Bonepit-WestWatch Moults-EastWatch Moults-Hollow WestWatch-GuardGate EastWatch-GuardGate""".split(),
        seams=dict(
            WestStair=("WestPost", (96, 34), (0, -1), 40, 2.6, "WestSink", 6.4),
            EastStair=("EastPost", (286, 34), (0, -1), 40, 2.6, "EastSink", 6.4),
            QueensRoad=("GuardGate", (190, 354), (0, 1), 15, 2.6, "Descent", 6.4),
            BoneWell=("Bonepit", (48, 322), (0, 1), 20, 2.6, "BoneFoot", 6.4)),
        dens=dict(
            WestPost=[den(J, 3)], EastPost=[den(J, 3)], Drill=[den(J, 4), den(S, 1, 6, 5)], Racks=[den(M, 2)], Spines=[den(M, 2)], Snare=[den(M, 2)],
            LowBarrack=[den(J, 4)], HighBarrack=[den(J, 4)], WestBarrack=[den(J, 4), den(G, 1, 5, 4)], EastBarrack=[den(J, 4), den(G, 1, -5, 4)],
            Muster=[den(J, 5, -10, 3), den(J, 5, 11, -3), den(G, 2, 0, 9), den(S, 2, 0, -9)], WestWatch=[den(S, 2), den(G, 1, 3, 3)], EastWatch=[den(S, 2), den(G, 1, -3, 3)],
            Bonepit=[den(M, 3)], Moults=[den(M, 2), den(S, 1, 4, 4)], Hollow=[den(G, 1), den(J, 2, -3, 2)], GuardGate=[den(G, 3, 0, 4), den(J, 3, 0, -6)]),
        props=dict(WestPost=["resin"], EastPost=["resin"], Drill=["resin", "resin", "pillar"], LowBarrack=["resin", "husk"], HighBarrack=["resin", "husk"], WestBarrack=["resin", "resin"],
                   EastBarrack=["resin", "resin"], Muster=["resin"] * 5 + ["pillar"] * 4, Bonepit=["husk"] * 6 + ["larder"], Moults=["husk"] * 8, Hollow=["husk", "larder", "larder"],
                   GuardGate=["resin"] * 4 + ["pillar"] * 2, Snare=["husk", "larder"], Racks=["larder"] * 2, Spines=["husk"] * 2)),
    # The bottom. Wax and amber, eggs underfoot, and one great chamber.
    "Brood": dict(
        tile=(73, 20), size=(2, 2), half=3.2, region="hive_brood", glow="amber", dress=["amber", "eggs"],
        chambers=dict(
            Descent=(190, 72, 11.5, 34, WAX), BoneFoot=(58, 74, 9.5, 34, CLAY), WestCradle=(112, 122, 12.5, 29, WAX), EastCradle=(268, 120, 12.5, 29, WAX),
            EggChamber=(190, 182, 26, 23, WAX, 1.3), RoyalLarder=(72, 200, 11, 26, WAX), Jelly=(312, 200, 11, 26, WAX),
            Throat=(190, 246, 9, 18, RESIN), QueensChamber=(190, 312, 31, 10, WAX, 1.18), SideDoor=(84, 272, 9, 18, CLAY), Vent=(344, 142, 7, 30, CLAY), Tomb=(320, 268, 8.5, 22, CLAY)),
        tunnels="""Descent-WestCradle Descent-EastCradle BoneFoot-WestCradle WestCradle-EggChamber EastCradle-EggChamber WestCradle-RoyalLarder EastCradle-Jelly EastCradle-Vent
            RoyalLarder-EggChamber Jelly-EggChamber EggChamber-Throat Throat-QueensChamber RoyalLarder-SideDoor SideDoor-QueensChamber Jelly-Tomb""".split(),
        seams=dict(
            Descent=("Descent", (190, 34), (0, -1), 38, 2.6, "QueensRoad", 6.4),
            BoneFoot=("BoneFoot", (58, 38), (0, -1), 38, 2.6, "BoneWell", 6.4)),
        dens=dict(
            Descent=[den(G, 2, 0, 3)], BoneFoot=[den(M, 2)], WestCradle=[den(B, 5, -5), den(G, 1, 5, 4)], EastCradle=[den(B, 5, 5), den(G, 1, -5, 4)],
            RoyalLarder=[den(J, 4), den(G, 1, 4, -4)], Jelly=[den(J, 4), den(M, 2, -4, 4)], Vent=[den(S, 3)], Tomb=[den(M, 3), den(G, 1, 2, 3)],
            EggChamber=[den(B, 6, -22, 6), den(B, 6, -12, -11), den(B, 7, 0, 13), den(B, 6, 13, -9), den(B, 6, 23, 6), den(G, 1, -8, 2), den(G, 1, 9, 3)],
            Throat=[den(D, 1)], SideDoor=[den(G, 2)],
            QueensChamber=[den(Q, 1, 0, 9), den(D, 1, -12, 3), den(D, 1, 12, 3), den(B, 5, -24, -4), den(B, 5, 24, -4), den(B, 5, -19, 16), den(B, 5, 19, 16)]),
        props=dict(Descent=["amber"] * 2, WestCradle=["eggs"] * 4 + ["amber"], EastCradle=["eggs"] * 4 + ["amber"], EggChamber=["eggs"] * 18 + ["amber"] * 5,
                   RoyalLarder=["larder"] * 4 + ["amber"], Jelly=["amber"] * 4, QueensChamber=["amber"] * 7 + ["eggs"] * 6, Tomb=["husk"] * 6, Throat=["amber"],
                   SideDoor=["husk", "resin"], BoneFoot=["husk"] * 3, Vent=["husk"]),
        set_pieces=[("throne", "QueensChamber", 0, 22)]),
    # Somebody dug toward the hive once, from the south, and stopped. Only a
    # pathfinder sees that both its ends go on.
    "OldCut": dict(
        tile=(67, 18), size=(1, 1), half=2.3, region="hive_cut", glow="glowcaps", dress=["timbers", "timbers", "spoil"], timbers=True,
        chambers=dict(FirstCamp=(34, 62, 6.5, 40, CLAY), Turn=(74, 104, 6, 38, CLAY), Shaft=(120, 60, 8, 36, CLAY), LastCamp=(142, 128, 7.5, 34, CLAY), Blind=(60, 150, 5.5, 37, CLAY)),
        tunnels="FirstCamp-Turn Turn-Shaft Turn-Blind Shaft-LastCamp".split(),
        seams=dict(
            CrackBelow=("FirstCamp", (34, 26), (0, -1), 41, 1.7, "CrackAbove", 4.4),
            CutAbove=("LastCamp", (176, 128), (1, 0), 33, 1.7, "CutBelow", 4.4)),
        # A fall of earth that only looks like the end of the tunnel.
        ways=[("OldCutFall", (157, 128), (1, 0), 11.0, 3.6, 2)],
        dens=dict(Shaft=[den(F, 1)], Blind=[den(M, 1)]),
        props=dict(FirstCamp=["timbers", "spoil"], LastCamp=["timbers", "spoil", "spoil"], Shaft=["roots", "glowcaps", "spoil"], Blind=["husk", "larder", "larder"])),
}
CAMP = {"OldCut": [("goods/lantern", 32, 65, 1.6), ("goods/crate_b", 30, 63.5, 1.3), ("goods/bucket_b", 36.6, 65, 1.4), ("village/stool", 34, 65.6, 1.4),
                   ("goods/lantern", 139, 132, 1.6), ("goods/barrel_a", 137.6, 130.6, 1.4), ("village/stool", 141, 132.6, 1.4)]}
WALK_THROUGH = {"glowworms", "glowcaps", "roots", "husk", "resin", "amber", "timbers", "fungus_bed"}


# --------------------------------------------------------------------- shapes

def noise(rng, shape, wide):
    """Smooth, about -1 to 1."""
    z = gaussian_filter(rng.standard_normal(shape), wide)
    return z / (np.abs(z).max() + 1e-9) * 1.6


def away(px, py, path):
    """Distance from every pixel to a line, and how far along it (0 to 1)."""
    best = np.full(px.shape, 1e9)
    along = np.zeros(px.shape)
    long = [math.dist(a, b) for a, b in zip(path, path[1:])]
    total, before = sum(long), 0.0
    for (a, b), l in zip(zip(path, path[1:]), long):
        ux, uy = (b[0] - a[0]) / l, (b[1] - a[1]) / l
        t = np.clip((px - a[0]) * ux + (py - a[1]) * uy, 0, l)
        d = np.hypot(px - a[0] - t * ux, py - a[1] - t * uy)
        near = d < best
        best = np.where(near, d, best)
        along = np.where(near, (before + t) / total, along)
        before += l
    return best, along


def bend(a, b, rng, sway):
    """A wandering line between two points, starting and ending straight."""
    long = math.dist(a, b)
    ux, uy = (b[0] - a[0]) / long, (b[1] - a[1]) / long
    one, two = rng.uniform(-1, 1) * sway * long, rng.uniform(-1, 1) * sway * long * .6
    out = []
    steps = max(6, int(long / 5))
    for i in range(steps + 1):
        t = i / steps
        off = one * math.sin(math.pi * t) + two * math.sin(2 * math.pi * t)
        out.append((a[0] + ux * long * t - uy * off, a[1] + uy * long * t + ux * off))
    return out


class Deck:
    def __init__(self, name, plan):
        self.name, self.plan = name, plan
        self.rng = random.Random("hive:" + name)
        self.w, self.h = plan["size"][0] * TILE, plan["size"][1] * TILE
        self.ox, self.oy = plan["tile"][0] * TILE, plan["tile"][1] * TILE
        self.py, self.px = np.mgrid[0:self.h, 0:self.w].astype(float) + .5
        self.lay_out()
        self.dig()

    def lay_out(self):
        """Bend every tunnel clear of what it does not lead to."""
        plan, half = self.plan, self.plan["half"]
        self.lines = []     # (path, half width, height at start, at end, ends)
        rooms = plan["chambers"]
        for name, (room, at, into, z, narrow, to, wide) in plan["seams"].items():
            r = rooms[room]
            # Ten metres straight before the line, and ten in the dark beyond.
            before = (at[0] - into[0] * 10, at[1] - into[1] * 10)
            beyond = (at[0] + into[0] * 10, at[1] + into[1] * 10)
            steps = [(r[0], r[1])]
            if math.dist(steps[0], before) > 3:
                steps.append(before)
            self.lines.append((steps + [at, beyond], narrow, r[3], z, {room}))
        todo = [t.split("-") for t in plan["tunnels"]]
        todo.sort(key=lambda t: math.dist(rooms[t[0]][:2], rooms[t[1]][:2]))
        for a, b in todo:
            ra, rb = rooms[a], rooms[b]
            for go in range(400):
                path = bend(ra[:2], rb[:2], self.rng, .30 * (1 - go / 400))
                if self.clear(path, half, {a, b}):
                    break
            else:
                sys.exit(f"{self.name}: no room for a tunnel from {a} to {b}")
            self.lines.append((path, half, ra[3], rb[3], {a, b}))

    def clear(self, path, half, ends):
        rooms = self.plan["chambers"]
        for x, n in path:
            if not (half + 9 < x < self.w - half - 9 and half + 9 < n < self.h - half - 9):
                return False
            for name, r in rooms.items():
                if name not in ends and math.dist((x, n), r[:2]) < r[2] * (r[5] if len(r) > 5 else 1) + half + APART + 1:
                    return False
        for other, wide, _, _, theirs in self.lines:
            shared = [rooms[k] for k in ends & theirs]
            for p in path:
                if any(math.dist(p, r[:2]) < r[2] + 9 for r in shared):
                    continue
                for a, b in zip(other, other[1:]):
                    l = math.dist(a, b)
                    t = max(0, min(1, ((p[0] - a[0]) * (b[0] - a[0]) + (p[1] - a[1]) * (b[1] - a[1])) / l / l))
                    if math.dist(p, (a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1]))) < half + wide + APART:
                        return False
        return True

    def dig(self):
        dice = np.random.default_rng(sum(map(ord, self.name)) * 7919)
        broad, fine = noise(dice, self.px.shape, 6), noise(dice, self.px.shape, 1.8)
        space = np.full(self.px.shape, 1e9)
        weight = np.zeros(self.px.shape)
        lie = np.zeros(self.px.shape)
        kind = np.full(self.px.shape, CLAY, np.uint8)
        nearest = np.full(self.px.shape, 1e9)
        rooms = self.plan["chambers"]
        for r in rooms.values():
            stretch = r[5] if len(r) > 5 else 1.0
            d = (np.hypot((self.px - r[0]) / stretch, self.py - r[1]) - r[2])
            d = d + broad * min(1.6, r[2] * .12)
            space = np.minimum(space, d)
            w = np.exp(-np.clip(d + 1.5, -20, 30) / 1.7)
            weight += w
            lie += w * r[3]
            here = (d < nearest) & (d < 1.5)
            kind[here] = r[4]
            nearest = np.minimum(nearest, d)
        for path, half, za, zb, ends in self.lines:
            d, t = away(self.px, self.py, path)
            # Level through the rooms at its ends, and all its fall between.
            long = sum(math.dist(a, b) for a, b in zip(path, path[1:]))
            first = min((rooms[k] for k in ends), key=lambda r: math.dist(r[:2], path[0]))
            lead = first[2] / long
            tail = 1 - (min((rooms[k] for k in ends), key=lambda r: math.dist(r[:2], path[-1]))[2] / long if len(ends) > 1 else 10 / long)
            s = np.clip((t - lead) / max(tail - lead, .05), 0, 1)
            s = s * s * (3 - 2 * s) * .35 + s * .65
            narrow = .25 if half < 2 else .7
            d = d - half + broad * narrow * .6
            space = np.minimum(space, d)
            w = np.exp(-np.clip(d + 1.5, -20, 30) / 1.7)
            weight += w
            lie += w * (za + (zb - za) * s)
        open_ = space + fine * .35 < 0
        for name, at, along, long, wide, rank in self.plan.get("ways", []):
            u = (self.px - at[0]) * along[0] + (self.py - at[1]) * along[1]
            open_ &= np.abs(u) > long / 2 - 2
        # Only what can be walked to, and nothing a pixel wide.
        parts, _ = label(open_)
        for x, n, r in self.plan.get("pools", []):
            wet = np.hypot(self.px - x, self.py - n) < r + broad * 1.2
            kind[wet] = POOL
            open_ &= ~wet
        self.open = open_
        self.kind = np.where(open_, kind, np.where(kind == POOL, POOL, SOLID)).astype(np.uint8)
        height = lie / np.maximum(weight, 1e-12)
        # Earth beside a floor lies level with it, so walls rise from the edge.
        near = distance_transform_edt(~open_, return_distances=False, return_indices=True)
        height = height[near[0], near[1]]
        self.height = np.clip(gaussian_filter(height, 1.4), .2, TOP - .2)
        self.space = -distance_transform_edt(open_) + distance_transform_edt(~open_)
        self.taken = []

    # -------------------------------------------------------------- furnishing

    def z(self, x, n):
        return float(self.height[int(n), int(x)])

    def spot(self, inside, test, tries=600):
        for _ in range(tries):
            p = inside()
            i, j = int(p[0]), int(p[1])
            if not (12 < i < self.w - 12 and 12 < j < self.h - 12):
                continue
            # Its light must not be cut off at the side of a tile.
            if any(min(q % TILE, TILE - q % TILE) < 1.5 for q in p):
                continue
            if test(i, j) and all(math.dist(p, q[:2]) > q[2] for q in self.taken):
                return p
        return None

    def furnish(self, builders):
        plan, rng = self.plan, self.rng
        rooms = plan["chambers"]

        def clear_of_edge(v):
            # A tile keeps nothing that stands on its very edge.
            r = v % TILE
            return v + .8 - r if r < .8 else v - .8 + TILE - r if r > TILE - .8 else v

        def tile_of(x, n):
            return builders[int((self.ox + x) // TILE), int((self.oy + n) // TILE)]

        def put(kind, x, n, scale=1.0, yaw=None):
            x, n = clear_of_edge(x), clear_of_edge(n)
            b = tile_of(x, n)
            soft = kind in WALK_THROUGH
            extras = {"number": rng.randrange(1, 9)}
            if soft:
                extras["walk_through"] = True
            b.add_prop(f"res://props/hive/{kind}.tscn", self.ox + x, self.oy + n, rng.uniform(0, 360) if yaw is None else yaw,
                       round(scale, 2), extras=extras)

        def mark(kind, x, n, name, yaw=0.0, extras=None):
            x, n = clear_of_edge(x), clear_of_edge(n)
            tile_of(x, n).add_marker(kind, self.ox + x, self.oy + n, name, yaw, extras)

        turned = lambda d: math.degrees(math.atan2(-d[0], d[1]))
        for name, (room, at, into, z, narrow, to, wide) in plan["seams"].items():
            mark("seam", *at, name, turned(into), {"to": to, "width": wide})
            self.taken.append((*at, 9))
        for name, at, along, long, wide, rank in plan.get("ways", []):
            mark("way", *at, name, math.degrees(math.atan2(along[1], along[0])), {"rank": rank, "length": long, "width": wide})
            self.taken.append((*at, long / 2 + 1))
        for room, dens in plan["dens"].items():
            r = rooms[room]
            for i, (variant, count, dx, dn) in enumerate(dens):
                x, n = r[0] + dx, r[1] + dn
                if self.space[int(n), int(x)] > -1.6:
                    sys.exit(f"{self.name}: den {i} of {room} is in the wall")
                mark("den", x, n, f"{self.name}{room}{'' if i == 0 else i + 1}", 0,
                     {"creature": "redjaw", "count": count, "variant": variant})
                self.taken.append((x, n, 2.2))
        for kind, room, dx, dn in plan.get("set_pieces", []):
            r = rooms[room]
            put(kind, r[0] + dx, r[1] + dn, yaw=0)
            self.taken.append((r[0] + dx, r[1] + dn, 8))
        for prop, x, n, scale in CAMP.get(self.name, []):
            tile_of(x, n).add_prop(f"res://props/{prop}.tscn", self.ox + x, self.oy + n, rng.uniform(0, 360), scale)
            self.taken.append((x, n, 1.5))
        # Walls the camera sees: earth to the north or the west of the floor.
        wall = np.zeros(self.open.shape, bool)
        wall[:-2] |= ~self.open[2:]
        wall[:, 2:] |= ~self.open[:, :-2]
        wall &= self.open & (self.space > -1.9) & (self.space < -.7)
        for room, kinds in plan["props"].items():
            r = rooms[room]
            wide = r[2] * (r[5] if len(r) > 5 else 1)

            def inside(edge=1.0):
                a, q = rng.uniform(0, math.tau), math.sqrt(rng.uniform(0, 1)) * edge
                return r[0] + math.cos(a) * wide * q, r[1] + math.sin(a) * r[2] * q
            for kind in kinds:
                if kind in ("fungus_bed", "eggs", "pillar"):
                    room_for = 3.4 if kind == "pillar" else 2.4
                    p = self.spot(lambda: inside(.86), lambda i, j: self.space[j, i] < -room_for)
                else:
                    p = self.spot(lambda: inside(1.15), lambda i, j: wall[j, i])
                if p:
                    put(kind, *p, rng.uniform(.85, 1.2))
                    self.taken.append((*p, {"fungus_bed": 3.4, "eggs": 2.4, "pillar": 4.5}.get(kind, 2.4)))
        # Light and litter along the tunnels, near enough to go from one to the next.
        lit = []
        for path, half, *_ in self.lines:
            straight = half < 2 or (len(path) <= 4 and path[-1] != path[0] and len(_[2]) == 1)
            step = 0.0
            points = []
            for a, b in zip(path, path[1:]):
                l = math.dist(a, b)
                points += [(a[0] + (b[0] - a[0]) * k / l, a[1] + (b[1] - a[1]) * k / l) for k in range(int(l))]
            if straight:
                points = points[:max(0, len(points) - 20)]
            for k in range(4, len(points), 3):
                c = points[k]
                if any(math.dist(c, q) < 15 for q in lit):
                    continue
                p = self.spot(lambda: (c[0] + rng.uniform(-5, 5), c[1] + rng.uniform(-5, 5)), lambda i, j: wall[j, i], 60)
                if p:
                    put(plan["glow"], *p, rng.uniform(.8, 1.15))
                    lit.append(p)
                    self.taken.append((*p, 1.6))
            for k in range(10, len(points), 13):
                c = points[k]
                if plan.get("timbers"):
                    d = points[min(k + 2, len(points) - 1)]
                    q = points[max(k - 2, 0)]
                    if all(math.dist(c, s[:2]) > 3 for s in self.taken) and self.space[int(c[1]), int(c[0])] < -1.6:
                        put("timbers", *c, 1.0, math.degrees(math.atan2(-(d[0] - q[0]), d[1] - q[1])))
                        self.taken.append((*c, 3))
                elif rng.random() < .55:
                    p = self.spot(lambda: (c[0] + rng.uniform(-5, 5), c[1] + rng.uniform(-5, 5)), lambda i, j: wall[j, i], 40)
                    if p:
                        put(rng.choice(plan["dress"]), *p, rng.uniform(.7, 1.05))
                        self.taken.append((*p, 2))
        # Chambers without a light of their own get one or two.
        for r in rooms.values():
            for _ in range(1 + int(r[2] > 9.9) + int(r[2] > 18) * 3):
                p = self.spot(lambda: (r[0] + rng.uniform(-1.2, 1.2) * r[2], r[1] + rng.uniform(-1.1, 1.1) * r[2]), lambda i, j: wall[j, i])
                if p:
                    put(plan["glow"], *p, rng.uniform(1.0, 1.3))
                    self.taken.append((*p, 5))
        # One region marker to a tile, on open ground near its middle.
        for gx in range(plan["size"][0]):
            for gy in range(plan["size"][1]):
                area = self.space[gy * TILE + 20:gy * TILE + 172, gx * TILE + 20:gx * TILE + 172]
                n, x = np.unravel_index(np.argmin(area), area.shape)
                mark("region", gx * TILE + 20 + x + .5, gy * TILE + 20 + n + .5, f"Reg{self.name}{gx}{gy}", 0, {"region": plan["region"]})

    def elevation(self, e, n):
        return self.z(e - self.ox, n - self.oy)

    def check(self):
        parts, count = label(self.open)
        sizes = np.bincount(parts.ravel())[1:]
        rise = np.hypot(*np.gradient(self.height))
        steep = float(np.percentile(rise[self.open], 99.5))
        want = 2 if self.plan.get("ways") else 1
        big = (sizes > 40).sum()
        print(f"{self.name}: {int(self.open.sum())} m2 open in {big} part(s), {self.height[self.open].max():.0f} to {self.height[self.open].min():.0f} m, steepest {steep:.2f}")
        if big != want:
            sys.exit(f"{self.name}: should be {want} part(s)")
        for k in np.where(sizes <= 40)[0]:
            self.open[parts == k + 1] = False
            self.kind[parts == k + 1] = SOLID

    def write(self, tiles):
        builders = {}
        gx0, gy0 = self.plan["tile"]
        for dx in range(self.plan["size"][0]):
            for dy in range(self.plan["size"][1]):
                builders[gx0 + dx, gy0 + dy] = world.TileBuilder(gx0 + dx, gy0 + dy, self)
        self.furnish(builders)
        colours = np.array(world_palette(), np.uint8)
        for (gx, gy), b in builders.items():
            x, n = (gx - gx0) * TILE, (gy - gy0) * TILE
            cut = (slice(n, n + TILE), slice(x, x + TILE))
            Image.fromarray(colours[self.kind[cut][::-1]]).save(tiles / f"{gx}_{gy}_ground.png")
            z = np.round(self.height[cut][::-1] / TOP * 65535).astype(np.uint16)
            Image.fromarray(np.stack([z >> 8, z & 255, z >> 8], 2).astype(np.uint8)).save(tiles / f"{gx}_{gy}_height.png")
            b.write_tscn(tiles / f"{gx}_{gy}.tscn")
        return len(builders)

    def picture(self):
        look = {CLAY: (150, 96, 62), RESIN: (170, 60, 44), WAX: (226, 180, 96), FUNGUS: (70, 150, 140), POOL: (30, 60, 90), SOLID: (24, 16, 14)}
        img = np.zeros((*self.kind.shape, 3), np.uint8)
        for k, c in look.items():
            img[self.kind == k] = c
        lit = np.clip((self.height - self.height[self.open].min()) / max(1, np.ptp(self.height[self.open])), 0, 1)
        img = np.where(self.open[..., None], img * (.55 + .45 * lit[..., None]), img).astype(np.uint8)
        out = Image.fromarray(img[::-1]).resize((self.w * 2, self.h * 2), 0)
        d = ImageDraw.Draw(out)
        tones = {F: "#ffffff", W: "#ffb080", S: "#ffff60", J: "#ff4030", M: "#c080ff", G: "#60a0ff", B: "#ffd890", D: "#40ffd0", Q: "#ff00ff"}
        for room, dens in self.plan["dens"].items():
            r = self.plan["chambers"][room]
            for v, c, dx, dn in dens:
                for i in range(c):
                    x, y = (r[0] + dx) * 2 + i * 5 - c * 2, (self.h - r[1] - dn) * 2
                    d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=tones[v])
        for name, s in self.plan["seams"].items():
            x, y = s[1][0] * 2, (self.h - s[1][1]) * 2
            d.line((x - 8 * abs(s[2][1]), y - 8 * abs(s[2][0]), x + 8 * abs(s[2][1]), y + 8 * abs(s[2][0])), fill="#80ff80", width=3)
            d.text((x + 6, y - 4), name, fill="#80ff80")
        return out


TONES = {F: ("forager", "#ffffff"), W: ("worker", "#ffb080"), S: ("scout", "#ffff60"), J: ("warrior", "#ff4030"), M: ("maw", "#c080ff"),
         G: ("guard", "#60a0ff"), B: ("broodling", "#ffd890"), D: ("Queen's warden", "#40ffd0"), Q: ("the Queen", "#ff00ff")}
GROUND = {"Runs": (122, 84, 52), "Gardens": (62, 96, 70), "Warrens": (116, 50, 40), "Brood": (132, 98, 44), "OldCut": (84, 84, 88)}


def lettering(size):
    for face in ("DejaVuSans-Bold.ttf", "Arial Bold.ttf", "Arial.ttf"):
        try:
            return ImageFont.truetype(face, size)
        except OSError:
            pass
    return ImageFont.load_default()


def sheet():
    """Every deck, its chambers named and its creatures as dots. North is up."""
    s, pad = 2, 70
    decks = [Deck(n, DECKS[n]) for n in ("Runs", "Gardens", "Warrens", "Brood", "OldCut")]
    spots = {"Runs": (0, 0), "Gardens": (1, 0), "Warrens": (0, 1), "Brood": (1, 1), "OldCut": (2, 0)}
    wide = [max(d.w for d in decks if spots[d.name][0] == c) * s for c in range(3)]
    high = [max(d.h for d in decks if spots[d.name][1] == r) * s for r in range(2)]
    out = Image.new("RGB", (sum(wide) + pad * 4, sum(high) + pad * 3 + 60), (18, 15, 14))
    d = ImageDraw.Draw(out)
    small, mid, big = lettering(17), lettering(20), lettering(34)
    for deck in decks:
        c, r = spots[deck.name]
        x0, y0 = pad + sum(wide[:c]) + pad * c, 90 + sum(high[:r]) + pad * r
        floor = np.where(deck.open[..., None], np.array(GROUND[deck.name]), np.array((30, 25, 23))).astype(np.uint8)
        out.paste(Image.fromarray(floor[::-1]).resize((deck.w * s, deck.h * s), Image.LANCZOS), (x0, y0))
        d.text((x0, y0 - 44), {"OldCut": "The old cut"}.get(deck.name, "The " + deck.name), fill="#f0e4d0", font=big)
        at = lambda x, n: (x0 + x * s, y0 + (deck.h - n) * s)
        for room, dens in deck.plan["dens"].items():
            q = deck.plan["chambers"][room]
            for v, count, dx, dn in dens:
                x, y = at(q[0] + dx, q[1] + dn)
                for i in range(count):
                    a, k = i * 2.4, 0 if count == 1 else 4 + 3.2 * i ** .5
                    big_one = 9 if v == Q else 6 if v in (D, G) else 4
                    px, py = x + k * np.cos(a), y + k * np.sin(a)
                    d.ellipse((px - big_one, py - big_one, px + big_one, py + big_one), fill=TONES[v][1], outline="#1a1412")
        for room, q in deck.plan["chambers"].items():
            words = "".join(" " + ch if ch.isupper() and i else ch for i, ch in enumerate(room))
            x, y = at(q[0], q[1] - q[2] * (.55 if deck.name != "OldCut" else 1.9))
            d.text((x, y), words, fill="#f6ecd8", font=small, anchor="mm", stroke_width=3, stroke_fill="#1a1412")
        for name, seam in deck.plan["seams"].items():
            x, y = at(*seam[1])
            d.rectangle((x - 8, y - 8, x + 8, y + 8), fill="#80ff80", outline="#1a1412")
            d.text((x, y - 20), "to " + "".join(" " + ch if ch.isupper() and i else ch for i, ch in enumerate(seam[5])), fill="#a8ffa8", font=small, anchor="mm", stroke_width=3, stroke_fill="#1a1412")
        for way in deck.plan.get("ways", []):
            x, y = at(*way[1])
            d.rectangle((x - 6, y - 6, x + 6, y + 6), fill="#ff9a6a", outline="#1a1412")
            d.text((x, y + 48), "Pathfinding only", fill="#ff9a6a", font=small, anchor="mm", stroke_width=3, stroke_fill="#1a1412")
    x, y = pad * 3 + wide[0] + wide[1], 90 + high[0] + pad
    for name, tone in TONES.values():
        d.ellipse((x, y, x + 16, y + 16), fill=tone)
        d.text((x + 28, y + 8), name, fill="#f0e4d0", font=mid, anchor="lm")
        y += 32
    d.rectangle((x, y, x + 16, y + 16), fill="#80ff80")
    d.text((x + 28, y + 8), "a way up or down", fill="#f0e4d0", font=mid, anchor="lm")
    return out


def world_palette():
    from landscape import PALETTE
    return PALETTE


LOOK = Path(tempfile.gettempdir())


def main():
    if "--map" in sys.argv:
        where = Path(__file__).resolve().parents[2] / "docs/art/hive/plan.jpg"
        sheet().save(where, quality=86)
        print(f"Drawn: {where}")
        return
    if "--force" not in sys.argv and "--look" not in sys.argv:
        sys.exit("Pass --force to regenerate the hive's tiles, replacing manual edits.")
    names = [a for a in sys.argv[1:] if not a.startswith("--")] or list(DECKS)
    count = 0
    for name in names:
        deck = Deck(name, DECKS[name])
        deck.check()
        if "--look" in sys.argv:
            deck.picture().save(LOOK / f"hive_{name}.png")
        else:
            count += deck.write(world.TILES)
    if "--look" in sys.argv:
        print(f"Plans drawn in {LOOK}")
    else:
        print(f"{count} tiles written. Next: godot --headless --path game -s world/rebake.gd")


if __name__ == "__main__":
    main()
