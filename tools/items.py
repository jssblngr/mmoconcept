#!/usr/bin/env python3
"""Check the planned items (docs/crafting/catalogue.json) and work out numbers.

    python3 tools/items.py          check, and write docs/crafting/catalogue.md
    python3 tools/items.py budget   what an hour in the field uses up, in minutes of work
    python3 tools/items.py bags     how many spaces a recipe's goods take
    python3 tools/items.py percent  what one per cent is worth, in hours of play
    python3 tools/items.py named    how long a rare part takes to turn up

Design only. The game reads none of it. Standard library, a second or two.
"""
import json
import math
import random
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PAGE = ROOT / "docs/crafting/catalogue.md"
C = json.loads((ROOT / "docs/crafting/catalogue.json").read_text())
RAW, MADE = C["raw"], C["made"]
ALL = {**RAW, **MADE}
GROUPS = {}
for key, item in ALL.items():
    if "group" in item:
        GROUPS.setdefault(item["group"], []).append(key)
WORDS = {"fish": "any fish", "meat": "venison or small game", "softpelt": "any soft pelt", "toughhide": "hound or bear hide", "horn": "antler or tusk"}
GUILDS = ["Woodworking", "Blacksmithing", "Cooking", "Stonecraft", "Alchemy", "Leatherworking", "Tailoring"]
KINDS = [("worked", "Worked goods"), ("fire", "Light and fire"), ("food", "Food and drink"), ("mending", "Mending and Spirit"),
         ("ammo", "Arrows and darts"), ("tricks", "Venoms, pots, traps, bait and pages"), ("care", "Care for gear"), ("tool", "Tools, lanterns and instruments"),
         ("carry", "Carrying and keeping"), ("weapon", "Weapons"), ("jewel", "Necklaces and rings")]


def options(word):
    """Every single item that would do for one line of a recipe."""
    out = []
    for w in word.split("|"):
        out += GROUPS.get(w, [w])
    return out


def cost(key, seen=()):
    """Minutes of work behind one of something, by the cheapest way."""
    if key == "glint":
        return 1.0
    if key in RAW:
        return RAW[key]["min"]
    if key in seen:
        raise SystemExit("goes round in a circle: " + " > ".join(seen + (key,)))
    m = MADE[key]
    # Honey and wax come from the same comb, so each carries half of it.
    share = .5 if "with" in m else 1
    return (share * sum(n * min(cost(o, seen + (key,)) for o in options(w)) for w, n in m["in"].items()) + m["min"]) / m["makes"]


def hands(key):
    """The guilds behind something, by the way that costs least work."""
    if key not in MADE:
        return set()
    m = MADE[key]
    out = {m["by"]} & set(GUILDS)
    for w in m["in"]:
        out |= hands(min(options(w), key=cost) if w != "glint" else w)
    return out


def check():
    wrong = []
    used = Counter()
    for key, m in MADE.items():
        for w in m["in"]:
            for o in options(w):
                if o != "glint" and o not in ALL:
                    wrong.append(f"{key} asks for {o}, which nobody has")
                used[o] += 1
        if m["by"] in GUILDS and not m["depth"]:
            wrong.append(f"{key} has no depth")
        cost(key)
    for where, keys in C["elsewhere"].items():
        for key in keys:
            if key not in ALL:
                wrong.append(f"{where} wants {key}, which nobody has")
            used[key] += 1
    for key in ALL:
        goods = key in RAW or MADE[key]["kind"] == "worked"
        if goods and not used[key]:
            wrong.append(f"nothing is made of {key}")
    # What the game has today has to be in the plan.
    live = json.loads((ROOT / "game/data/items.json").read_text())
    for key, item in live["items"].items():
        if item["slot"] == "" and not ALL.get(key, {}).get("live"):
            wrong.append(f"{key} is in the game and not marked live here")
    drops = set()
    for kind in json.loads((ROOT / "game/data/creatures.json").read_text())["creatures"].values():
        for v in [kind, *kind["variants"].values()]:
            drops |= set(v.get("drops") or {})
    for key in drops - set(RAW):
        wrong.append(f"{key} drops in the game and is no raw good here")
    for w in wrong:
        print("!", w)
    single = [k for k in ALL if (k in RAW or MADE[k]["kind"] == "worked") and used[k] == 1 and RAW.get(k, {}).get("area") != "Rare parts"]
    print(f"{len(RAW)} raw ({sum('live' in r for r in RAW.values())} in the game), {len(MADE)} made: " + ", ".join(f"{sum(m['kind'] == k for m in MADE.values())} {k}" for k, _ in KINDS))
    print("with one use only:", ", ".join(single) or "none")
    return not wrong


def amount(n):
    return {.25: "¼", .5: "½", .1: "⅒"}.get(n, f"{n:g}")


def name(word):
    said = []
    for w in word.split("|"):
        title = "glints" if w == "glint" else WORDS.get(w) or ALL[w]["title"]
        proper = title.startswith(("Old Marrow", "Queen"))
        said.append(title if proper else title[0].lower() + title[1:])
    return " or ".join(said)


def write():
    out = ["# Every item", "", "*Written by `python3 tools/items.py` from [catalogue.json](catalogue.json). Change that file, not this page. Design, 25 December 2026. **Spoilers.** [Slots, bags and what is decided](items.md) · [Weapons](weapons.md) · [Creatures with names](named.md)*", "",
           "**Built** marks what the game has today. Everything else is proposed. Clothing and armour have a session of their own.", "",
           "*Work* is all the minutes behind one of a thing, gathering included, by the cheapest way. *Guilds* counts every guild with a hand in it. A fraction is something that lasts several rounds: a cask does ten.", "",
           "## Raw goods", ""]
    for area in dict.fromkeys(r["area"] for r in RAW.values()):
        rare = area == "Rare parts"
        out += [f"### {area}", ""]
        if rare:
            out += ["One creature each. [Who they are](named.md)", "", "| Part | From | |", "| --- | --- | --- |"]
        else:
            out += ["| Good | Where and how | Best hands | Work | |", "| --- | --- | --- | ---: | --- |"]
        for r in RAW.values():
            if r["area"] != area:
                continue
            notes = " · ".join(w for w, on in (("load", r.get("load")), ("built", r.get("live"))) if on)
            out.append(f"| **{r['title']}** | {r['from']} |" + (f" {notes} |" if rare else f" {r['best']} | {r['min']:g} | {notes} |"))
        out.append("")
    for kind, title in KINDS:
        rows = [(k, m) for k, m in MADE.items() if m["kind"] == kind]
        out += [f"## {title}", "", "| Thing | Made by | From | Makes | Work | Guilds | For |", "| --- | --- | --- | ---: | ---: | ---: | --- |"]
        for k, m in rows:
            who = m["by"] + (f", {m['depth']}" if m["depth"] else "")
            what = ", ".join(name(w) if RAW.get(w, {}).get("area") == "Rare parts" else f"{amount(n)} {name(w)}" for w, n in m["in"].items()) or "–"
            if m.get("rest"):
                what += f". Then {m['rest']}"
            work = cost(k)
            shown = "rare" if kind == "jewel" else "–" if not m["in"] else f"{work:.1f}" if work < 10 else f"{work:.0f}"
            title_ = f"**{m['title']}**" + (" · built" if m.get("live") or k == "blunts" else "")
            place = f"{m['place']}. " if "place" in m else ""
            out.append(f"| {title_} | {who} | {what} | {m['makes']} | {shown} | {len(hands(k))} | {place}{m['does']} |")
        out.append("")
    out += ["## Left out on purpose", ""] + [f"- {x}." for x in C["left_out"]] + [""]
    PAGE.write_text("\n".join(out))
    print("wrote", PAGE.relative_to(ROOT))


# What somebody uses up in an hour in the field. Guessed, except the shots:
# an hour in the field is some 16 minutes of fights, and an archer's Balance
# allows an arrow about every 2.1 seconds. A Viper opens with darts, then closes.
EVERYBODY = {"ration": 1, "bandage": 1.5, "torch": .35}
HOURS = {
    "Fighter with a blade": {**EVERYBODY, "whetstone": .25, "rivettin": .1},
    "Healer": {**EVERYBODY, "bandage": .5, "tea": 1.5, "mendingroll": .1},
    "Archer alone": {**EVERYBODY, "arrows": 450 / 12 / 24, "haftwax": .15, "string": .1},
    "Archer in company": {**EVERYBODY, "arrows": 300 / 12 / 24, "haftwax": .15, "string": .1},
    "The same, if every arrow were lost": {**EVERYBODY, "arrows": 300 / 24, "haftwax": .15, "string": .1},
    "Viper": {**EVERYBODY, "darts": 150 / 12 / 12, "venom_toad": 2, "whetstone": .15},
    "Warden": {**EVERYBODY, "snare": 2, "caltrops": 1, "whetstone": .25},
}


def budget():
    print("| An hour in the field | Minutes of work | Of that, ammunition |\n| --- | ---: | ---: |")
    for who, basket in HOURS.items():
        total = sum(n * cost(k) for k, n in basket.items())
        shots = sum(n * cost(k) for k, n in basket.items() if MADE[k]["kind"] == "ammo")
        print(f"| {who} | {total:.0f} | {shots:.0f} |")


def bags():
    """Whole goods for five rounds of every recipe, at five and at ten to a space."""
    for stack in (5, 10):
        need = []
        for k, m in MADE.items():
            if m["by"] not in GUILDS or m["kind"] == "jewel":
                continue
            rounds = 5 if m["kind"] in ("worked", "fire", "food", "mending", "ammo", "tricks", "care") else 1
            carried = [n * rounds for w, n in m["in"].items() if w != "glint" and not all(RAW.get(o, {}).get("load") for o in options(w))]
            need.append(sum(math.ceil(n / stack) for n in carried))
        need.sort()
        print(f"{stack} to a space: half of all recipes need {need[len(need)//2]} spaces or fewer for their goods, the largest {need[-1]}")


def percent():
    """1% of what a Healer mends, as lessons and hours, from the game's own numbers."""
    t = json.loads((ROOT / "game/data/teachers.json").read_text())
    e, first = t["ranks"]["Mending"], t["mending"]["first"]
    s, top = e["heal_others"], e["heal_others_limit"]
    rate = lambda n: first + top * s * n / (top + s * n)
    # Ranks after hours of play, a Healer in a regular three (economy.md, 0.68).
    play = [(2, 16), (10, 49), (25, 185), (50, 353), (130, 639), (260, 878), (520, 1210), (780, 1458), (1300, 1844), (2600, 2549)]
    learned = lambda ranks: 5 * 20 * (ranks / 5) * (ranks / 5 + 1)   # five skills, 40 for the first rank
    print("| Ranks in all | Hours played | 1% more mending is | 2% | 3% | 16% |\n| ---: | ---: | --- | --- | --- | --- |")
    for (h0, r0), (h1, r1) in zip(play, play[1:]):
        if r1 not in (185, 353, 639, 1210, 1844):
            continue
        an_hour = (learned(r1) - learned(r0)) / (h1 - h0)
        cells = []
        for more in (1.01, 1.02, 1.03, 1.16):
            n = r1 / 5
            goal = rate(n) * more
            if goal >= first + top:
                cells.append("more than training can ever give")
                continue
            want = goal - first
            to = want * top / (s * (top - want))
            paid = 20 * (to * (to + 1) - n * (n + 1))
            cells.append(f"{to - n:.1f} lessons, {paid / an_hour:.1f} h")
        print(f"| {r1} | {h1} | " + " | ".join(cells) + " |")


# A named creature: one felled kin in KIN brings it out while its hour holds,
# which is half of the time. Each fall without a part makes the next likelier.
KIN, STEP, KILLS = 80, .05, 135      # a week: five hours of play, 45% of it hunting (economy.md), a kill a minute


def falls(rng, step=STEP):
    n = 1
    while rng.random() >= n * step:
        n += 1
    return n


def named():
    rng = random.Random(7)
    runs = 20000
    f = sorted(falls(rng) for _ in range(runs))
    print(f"falls until the part: {sum(f)/runs:.1f} on average, half the time {f[runs//2]} or fewer, nine in ten by {f[runs*9//10]}")
    flat = sorted(math.ceil(math.log(1 - rng.random()) / math.log(1 - 1 / (sum(f) / runs))) for _ in range(runs))
    print(f"the same chance every time instead: half by {flat[runs//2]}, nine in ten by {flat[runs*9//10]}, one in a hundred past {flat[runs*99//100]}")
    print("| A regular three, five hours a week | Seen a week | Weeks to the part: half | nine in ten |\n| --- | ---: | ---: | ---: |")
    for who, per in (("Hunts only its kin, and has worked out its hour", 1.0), ("Hunts only its kin, at any hour", .5), ("Hunts whatever is there", .5 * .45)):
        p = per / KIN
        weeks = []
        for _ in range(4000):
            kills = sum(math.ceil(math.log(1 - rng.random()) / math.log(1 - p)) for _ in range(falls(rng)))
            weeks.append(kills / KILLS)
        weeks.sort()
        print(f"| {who} | {KILLS*p:.1f} | {weeks[2000]:.0f} | {weeks[3600]:.0f} |")
    print("\n| People playing | Parts in the world after a year, if nobody tries | if everybody does |\n| ---: | ---: | ---: |")
    for people in (10, 20, 50, 100):
        year = people / 3 * KILLS * 52 / KIN / (sum(f) / runs)
        print(f"| {people} | {year*.225:.0f} | {year:.0f} |")


if __name__ == "__main__":
    word = sys.argv[1] if len(sys.argv) > 1 else ""
    if word in ("budget", "bags", "percent", "named"):
        globals()[word]()
    elif word:
        raise SystemExit(__doc__)
    elif check():
        write()
    else:
        raise SystemExit(1)
