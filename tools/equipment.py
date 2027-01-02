#!/usr/bin/env python3
"""Check the planned clothing and armour (docs/crafting/equipment.json) and work out what each costs.

    python3 tools/equipment.py          check, and write docs/crafting/equipment-list.md
    python3 tools/equipment.py years    how much armour a world of so many people has after so many months

Design only. The game reads none of it. Goods and their work are those of the catalogue (tools/items.py).
"""
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import items as I  # noqa: E402

E = json.loads((I.ROOT / "docs/crafting/equipment.json").read_text())
PAGE = I.ROOT / "docs/crafting/equipment-list.md"
GOODS = E["goods"]
WHO = {"everyone": "Everyone", "women": "Women", "shod": "No Halflings, no Frosk", "crowned": "No Minou, no Frosk"}
DEPTH = {"new": "Anybody", "hand": "Hand", "maker": "Maker", "master": "Master"}


# The rest is the catalogue's.
KIND = lambda kind: [k for k, m in I.MADE.items() if m["kind"] == kind]
REST = [
    ("Weapons", "No creature drops one. [What each does](weapons.md).", KIND("weapon")),
    ("Arrows, darts and what holds them", "Arrows are picked up again; one in twelve breaks.", KIND("ammo") + ["quiver", "dartcase"]),
    ("Fishing", "Tarn lends everybody a first rod.", ["rod"]),
    ("Lights and instruments", "A torch takes a hand. A lantern hangs at the belt.", ["torch", "cagelantern", "glasslantern", "instrument"]),
    ("Bags", "Everybody lands with a satchel of eight spaces.", ["canvas_pack", "hide_pack", "expedition"]),
    ("Necklaces and rings", "One of each is worn. The part comes from [a creature with a name](named.md), and somebody else sets it.", KIND("jewel")),
]
BUILT = {"dagger": "built", "longsword": "today's sword", "maul": "built, on trial", "c_claw": "built", "blunts": "built", "shortsword": "built", "rod": "built"}
# What the creator has settled already, and the game does.
SOLD = json.loads((I.ROOT / "game/data/weapons.json").read_text())["weapons"]["Short"]["sold"]
FOUND = {"shortsword": "Linnet in Pebblewick, %d glints. Petra at Fort Rostock, %d" % (SOLD["fletcher"]["price"], SOLD["armourer"]["price"]),
         "rod": "Tarn on the West Pier, %d glints" % json.loads((I.ROOT / "game/data/items.json").read_text())["rods"]["ash_rod"]["price"]}


def cost(key):
    """Minutes of work behind one of something, gathering included."""
    if key in GOODS:
        g = GOODS[key]
        return g["min"] if g.get("raw") else (sum(n * cost(k) for k, n in g["in"].items()) + g["min"]) / g["makes"]
    return min(I.cost(o) for o in I.options(key))


def hours(piece):
    return (sum(n * cost(k) for k, n in piece["in"].items()) + piece["min"]) / 60 if "in" in piece else 0


def title(key):
    return GOODS[key]["title"].lower() if key in GOODS else I.name(key)


def said(h):
    return "%d min" % round(h * 60) if h < 1 else "%.1f h" % h if h < 10 else "%d h" % round(h)


def write():
    live = json.loads((I.ROOT / "game/data/items.json").read_text())["items"]
    out = ["# All equipment", "",
           "*Everything to wear, hold or carry things in. Written by `python3 tools/equipment.py` from [equipment.json](equipment.json) and [catalogue.json](catalogue.json). Change those, not this page. **Spoilers.** [The plan behind it](../equipment.md) · [Weapons](weapons.md) · [Necklaces and rings](named.md) · [Everything else](catalogue.md)*", "",
           "*Work* is everybody's time together, gathering included. *Depth* is how far somebody has to be in the craft. **Where, when and from whom is the creator's to say,** so the last column is empty but for what is on sale already.", "",
           "**Model:** *made* is a garment that fits everybody and can be tried on in solo play with **All clothes** on the development panel (**Shift+F12**). *Built* is in the game. *Planned* is only written down.", ""]
    for s in E["sets"]:
        out += ["## " + s["title"], "", s["note"], ""]
        for name, what in s.get("pictures", {}).items():
            out += ["![%s](../art/clothing/%s.jpg)" % (what, name), ""]
        if s.get("sheet"):
            if (I.ROOT / "docs/art/clothing" / (s["sheet"] + ".jpg")).exists():
                out += ["![%s, as made](../art/clothing/%s.jpg)" % (s["title"], s["sheet"]), "", "[The painting it is made from](../art/concepts/equipment/%s.jpg)" % s["sheet"], ""]
            else:
                out += ["![%s, as painted](../art/concepts/equipment/%s.jpg)" % (s["title"], s["sheet"]), ""]
        out += ["| | Worn | Who | By | Made from | Work | Model | Found |", "| --- | --- | --- | --- | --- | ---: | --- | --- |"]
        total = 0
        for key, p in s["pieces"].items():
            h = hours(p)
            total += h
            cut = live.get(key, {}).get("cut")
            model = "built" if p.get("built") else "made" if cut and (I.ROOT / "game/art/worn" / cut / "about.json").exists() else "planned"
            what = ", ".join("%s %s" % (I.amount(n), title(k)) for k, n in p["in"].items()) if "in" in p else p["given"]
            out.append("| **%s**%s%s | %s | %s | %s | %s | %s | %s | |" % (p["title"], " · takes dye" if p.get("dyed") else "", "<br/>" + p["does"] if p.get("does") else "", p["slot"], WHO[p["who"]],
                                                                       "%s, %s" % (p["by"], DEPTH[p["depth"]]) if "by" in p else "–", what, said(h) if h else "–", model))
        if s["title"] in ("Leather", "Mail", "Plate", "The Requited"):
            out += ["", "**Altogether %d hours of work.**" % round(total)]
        out.append("")
    for head, note, keys in REST:
        out += ["## " + head, "", note, "", "| | By | Made from | Work | Model | Found |", "| --- | --- | --- | ---: | --- | --- |"]
        for key in keys:
            m = I.MADE[key]
            place = "<br/>*%s.* " % m["place"] if "place" in m else "<br/>"
            out.append("| **%s**%s%s | %s | %s | %s | %s | %s|" % (m["title"], place, m["does"], m["by"] + (", " + DEPTH[m["depth"]] if m["depth"] else ""), ", ".join("%s %s" % (I.amount(n), title(k)) for k, n in m["in"].items()) or "–",
                                                               said(I.cost(key) / 60) if m["in"] else "–", BUILT.get(key, "built" if m.get("live") else "planned"), FOUND.get(key, "") + " " if key in FOUND else ""))
        out.append("")
    out += ["## Four to keep for life", "", "*Creator, 25 December: \"All four finds.\"* One of each in about a year, in a world of twenty people. [How each is come by, as proposed](../equipment.md#four-things-to-keep-for-life).", "",
            "![All four](../art/clothing/finds.jpg)", "", "| | Worn | Who | Part, as proposed | Model | Found |", "| --- | --- | --- | --- | --- | --- |"]
    out += ["| **%s**<br/>%s | %s | %s | %s | %s | |" % (f["title"], f["does"], f["slot"], WHO[f["who"]], f["from"], "made" if (I.ROOT / "game/art/worn" / f["id"] / "about.json").exists() or (I.ROOT / "game/art/painted" / ("cloak_%s_color.jpg" % f["id"])).exists() else "planned") for f in E["finds"]]
    out.append("")
    out += ["## New goods for these", "", "| | From | Work | For |", "| --- | --- | ---: | --- |"]
    for key, g in GOODS.items():
        out.append("| **%s** | %s | %s | %s |" % (g["title"], g["where"] if g.get("raw") else "%s, %s: %s%s" % (g["by"], DEPTH[g["depth"]], ", ".join("%s %s" % (I.amount(n), title(k)) for k, n in g["in"].items()), ". Then " + g["rest"] if g.get("rest") else ""), said(cost(key) / 60), g["for"]))
    PAGE.write_text("\n".join(out) + "\n")


def check():
    wrong = []
    live = json.loads((I.ROOT / "game/data/items.json").read_text())["items"]
    for s in E["sets"]:
        for key, p in s["pieces"].items():
            for k in p.get("in", {}):
                if k not in GOODS and any(o not in I.ALL for o in I.options(k)):
                    wrong.append("%s asks for %s, which nobody has" % (key, k))
            if key in live and live[key]["slot"] != p["slot"]:
                wrong.append("%s is worn elsewhere in the game" % key)
    for w in wrong:
        print("!", w)
    for s in E["sets"]:
        print("%-14s" % s["title"], " ".join("%s %s" % (k, said(hours(p))) for k, p in s["pieces"].items() if "in" in p), "| together %.0f h" % sum(hours(p) for p in s["pieces"].values()))
    return not wrong


def years():
    """What is left over for lasting things is an hour a week for each player (docs/crafting/trade.md). A share of that goes into armour."""
    sets = {s["title"]: sum(hours(p) for p in s["pieces"].values()) for s in E["sets"]}
    order = ["Leather", "Leather", "Mail", "Leather", "Plate", "Leather", "Mail", "Leather", "Leather", "Mail", "Plate"] * 40
    print("| People | Share of spare work | after 3 months | 6 months | a year | two years |\n| ---: | ---: | --- | --- | --- | --- |")
    for people in (20, 50):
        for share in (.25, .5):
            row = []
            for weeks in (13, 26, 52, 104):
                left, made = people * weeks * share, {}
                # Leather asks for a Maker, whom nobody has before two months; mail and plate for a Master, whom few have within a year.
                left -= people * 8 * share
                for kind in order:
                    if kind != "Leather" and weeks < 52:
                        kind = "Leather"
                    if left < sets[kind]:
                        break
                    left -= sets[kind]
                    made[kind] = made.get(kind, 0) + 1
                row.append(", ".join("%d %s" % (n, k.lower()) for k, n in made.items()) or "none")
            print("| %d | %d%% | %s |" % (people, share * 100, " | ".join(row)))


if __name__ == "__main__":
    if sys.argv[1:] == ["years"]:
        years()
    elif check():
        write()
    else:
        sys.exit(1)
