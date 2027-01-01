"""Build game/icons from the game-icons.net SVG repository.

Usage, from the repository root:

    python3 tools/icons.py            # clone (once) into the cache, then build
    python3 tools/icons.py --source DIR

The source is github.com/game-icons/icons pinned to COMMIT. The clone is
cached outside the repository in ~/.cache/mmoconcept/game-icons (override
with MMO_CACHE). Each chosen icon is normalised to a single white shape on a
transparent background, so Godot can tint it with modulate or self_modulate,
and written to game/icons/<group>/<id>.svg with a manifest in icons.json.

Only CC BY 3.0 authors and the two CC0 authors named in the repository's
license.txt are used. The badges/ and various-artists/ folders carry no
clear author or terms and are refused.
"""

import argparse
import json
import os
import pathlib
import re
import subprocess
import sys

REPO = "https://github.com/game-icons/icons.git"
COMMIT = "82d948812bfe3f269ef8f731dcdb07b08160edc4"
ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "game" / "icons"

# Folder -> (credited name, licence). Names follow the repository's license.txt.
AUTHORS = {
    "lorc": ("Lorc", "CC BY 3.0"),
    "delapouite": ("Delapouite", "CC BY 3.0"),
    "lucasms": ("Lucas", "CC BY 3.0"),
    "caro-asercion": ("Caro Asercion", "CC BY 3.0"),
    "carl-olsen": ("Carl Olsen", "CC BY 3.0"),
    "skoll": ("Skoll", "CC BY 3.0"),
    "sbed": ("Sbed", "CC BY 3.0"),
    "faithtoken": ("Faithtoken", "CC BY 3.0"),
    "willdabeast": ("Willdabeast", "CC BY 3.0"),
    "zeromancer": ("Zeromancer", "CC0 1.0"),
}
REFUSED = {"badges", "various-artists"}
LICENCE_URL = {
    "CC BY 3.0": "https://creativecommons.org/licenses/by/3.0/",
    "CC0 1.0": "https://creativecommons.org/publicdomain/zero/1.0/",
}

# group -> [(id, source, concept, suggested game ids)]
# Game ids are item ids from wardrobe.gd, skill names from training.gd,
# professions, creature kinds or HUD keys. An empty list means a reserve icon
# for something the roadmap is likely to bring.
CATALOGUE = {
    "garments": [
        ("shirt", "lucasms/shirt", "Shirt slot", ["flax", "white", "rust"]),
        ("trousers", "lorc/trousers", "Pants slot", ["slate", "oat"]),
        ("boots", "lorc/leather-boot", "Boots slot", ["hide", "surf"]),
        ("mantle", "delapouite/cape", "Mantle slot, long drape", ["ember", "fern"]),
        ("mantle-tails", "lorc/wing-cloak", "Split-tailed mantle", ["dusk"]),
        ("cape-short", "lucasms/cloak", "Short cape or coat", ["tide"]),
        ("circlet", "delapouite/jewel-crown", "Head slot, circlet", ["crown"]),
        ("hood", "lorc/hood", "Raise or lower hood", ["hood"]),
        ("skirt-short", "delapouite/skirt", "Pants slot, short skirt", ["skirt_short"]),
        ("coat-quilted", "delapouite/moncler-jacket", "Shirt slot, quilted coat", ["quilted_coat"]),
        ("hat-felt", "delapouite/outback-hat", "Head slot, felt hat", ["felt_hat"]),
        ("ankle-wraps", "delapouite/foot-plaster", "Boots slot, for feet no boot fits", ["ankle_wraps"]),
        ("wraps-hide", "delapouite/knee-bandage", "Hanna's wraps, a rare find", ["hannas_wraps"]),
        ("coat-seal", "delapouite/cape-armor", "Nell's coat, a rare find", ["nells_coat"]),
        ("gloves-claws", "delapouite/wolverine-claws", "Knuckle gloves, a rare find", ["knuckle_gloves"]),
    ],
    "armour": [
        ("leather-chest", "delapouite/leather-armor", "Leather jerkin", ["leather_chest"]),
        ("leather-legs", "delapouite/greaves", "Leather leggings", ["leather_legs"]),
        ("leather-gloves", "delapouite/gloves", "Leather gloves", ["leather_gloves"]),
        ("leather-boots", "lorc/boots", "Leather boots", ["leather_boots"]),
        ("mail-chest", "lorc/mail-shirt", "Mail shirt", ["mail_chest"]),
        ("mail-legs", "delapouite/armor-cuisses", "Mail leggings", ["mail_legs"]),
        ("mail-gloves", "delapouite/winter-gloves", "Mail mittens", ["mail_gloves"]),
        ("mail-boots", "lorc/steeltoe-boots", "Boots plated down the front", ["mail_boots"]),
        ("plate-chest", "delapouite/chest-armor", "Breastplate", ["plate_chest"]),
        ("plate-legs", "delapouite/leg-armor", "Plate for the legs", ["plate_legs", "requited_legs"]),
        ("plate-gloves", "delapouite/gauntlet", "Gauntlets", ["plate_gloves"]),
        ("plate-boots", "delapouite/metal-boot", "Plate shoes", ["plate_boots", "requited_boots"]),
        ("plate-helm", "lorc/visored-helm", "Closed helm", ["plate_helm"]),
        ("requited-chest", "lorc/breastplate", "The Requited's breastplate", ["requited_chest"]),
    ],
    "goods": [
        ("barley", "lorc/wheat", "Sun barley trade good", ["grain"]),
        ("silk", "delapouite/yarn", "Dusk silk trade good", ["silk"]),
        ("glints", "delapouite/two-coins", "Glints, the brass currency", ["glints"]),
        ("moonstone", "lorc/crystal-ball", "Healer's moonstone", ["stone"]),
        ("sword", "lorc/broadsword", "Main hand, sword", ["sword"]),
        ("shield", "willdabeast/round-shield", "Offhand, round shield", []),
    ],
    "skills": [
        ("fitness", "lorc/muscle-up", "Fitness lesson (Bram)", ["Fitness"]),
        ("renewal", "zeromancer/heart-plus", "Renewal lesson (Bram)", ["Renewal"]),
        ("poise", "lorc/life-in-the-balance", "Poise lesson (Kest)", ["Poise"]),
        ("footwork", "skoll/footsteps", "Footwork lesson (Kest)", ["Footwork"]),
        ("dodge", "lorc/dodging", "Dodge lesson (Kest)", ["Dodge"]),
        ("aim", "lorc/archery-target", "Aim lesson (Orla)", ["Aim"]),
        ("force", "lorc/fist", "Force lesson (Orla)", ["Force"]),
        ("endurance", "lorc/heart-tower", "Endurance lesson (Orla, Ena)", ["Endurance"]),
        ("vanguard", "delapouite/vertical-banner", "Vanguard lesson (Orla)", ["Vanguard"]),
        ("flow", "lorc/splashy-stream", "Flow lesson (Ena)", ["Flow"]),
        ("mending", "lorc/glowing-hands", "Mending lesson (Tovin), healing others", ["Mending"]),
        ("solace", "lorc/meditation", "Solace lesson (Tovin), mend yourself", ["Solace", "mend_self"]),
        ("stewardship", "lorc/lantern-flame", "Stewardship lesson (Tovin)", ["Stewardship"]),
    ],
    "professions": [
        ("traveller", "lorc/walking-boot", "Traveller", ["Traveller"]),
        ("fighter", "lorc/crossed-swords", "Fighter", ["Fighter"]),
        ("healer", "delapouite/caduceus", "Healer", ["Healer"]),
        ("mining", "lorc/mining", "Mining (reserve craft)", []),
        ("woodcutting", "delapouite/axe-in-log", "Woodcutting (reserve craft)", []),
        ("fishing", "delapouite/fishing-pole", "Fishing (reserve craft)", []),
        ("herbalism", "delapouite/herbs-bundle", "Herbalism (reserve craft)", []),
        ("farming", "delapouite/plow", "Farming (reserve craft)", []),
        ("cooking", "delapouite/camp-cooking-pot", "Cooking (reserve craft)", []),
        ("smithing", "lorc/anvil-impact", "Smithing (reserve craft)", []),
        ("tailoring", "lorc/sewing-needle", "Tailoring (reserve craft)", []),
        ("carpentry", "delapouite/hand-saw", "Carpentry (reserve craft)", []),
        ("dyeing", "delapouite/cloth-jar", "Dyeing (reserve craft)", []),
        ("masonry", "delapouite/trowel", "Masonry (reserve craft)", []),
        ("spinning", "caro-asercion/spinning-wheel", "Spinning and weaving (reserve craft)", []),
        ("pottery", "delapouite/painted-pottery", "Pottery (reserve craft)", []),
    ],
    "hud": [
        ("key", "lorc/key", "Key items", ["keys"]),
        ("health", "skoll/hearts", "Health gauge", ["health"]),
        ("balance", "delapouite/body-balance", "Balance gauge", ["balance"]),
        ("spirit", "lorc/aura", "Spirit gauge and Spirit lesson (Ena)", ["spirit", "Spirit"]),
        ("satchel", "lorc/knapsack", "Satchel (I)", ["satchel"]),
        ("ledger", "lorc/bookmark", "Training Ledger (L)", ["ledger"]),
        ("character", "delapouite/character", "Character window", []),
        ("chat", "lorc/conversation", "Chat tab", ["chat"]),
        ("speak", "delapouite/chat-bubble", "Speak to people nearby (Enter)", ["speak"]),
        ("events", "lorc/ringing-bell", "Events tab", ["events"]),
        ("online", "lorc/backup", "Who is online (O)", ["who"]),
        ("map", "lorc/treasure-map", "Map or navigation", []),
        ("facing", "lorc/compass", "Which way am I facing (B)", ["facing"]),
        ("select", "delapouite/convergence-target", "Select a traveller", ["select"]),
        ("sense", "lorc/semi-closed-eye", "Sense a companion's region", ["sense"]),
        ("lesson-time", "lorc/hourglass", "Time or lesson progress", []),
        ("leave", "lorc/wooden-door", "Return to traveller list or sign out", []),
        ("trade", "lorc/scales", "Trade or price", []),
        ("letter", "lorc/wax-seal", "Letter, invitation or contract", []),
        ("note", "lorc/scroll-unfurled", "Note or task", []),
        ("settings", "lorc/cog", "Settings", []),
        ("close", "sbed/cancel", "Close or cancel", ["close"]),
        ("confirm", "delapouite/check-mark", "Confirm", []),
    ],
    "care": [
        ("share", "lorc/linked-rings", "Share experience (S)", ["share"]),
        ("unshare", "skoll/breaking-chain", "Stop sharing (U)", ["unshare"]),
        ("fallen", "sbed/falling", "A traveller has fallen", ["fall"]),
        ("rise", "delapouite/sunrise", "Rise again", ["rise"]),
        ("raise", "delapouite/shaking-hands", "Raise a fallen companion", ["raise"]),
        ("help-call", "lorc/hunting-horn", "Call for help (share, unshare, share, unshare)", []),
        ("bandage", "lorc/bandage-roll", "Field dressing (reserve)", []),
    ],
    "creatures": [
        ("rat", "delapouite/rat", "Rat", ["rat"]),
        ("bristleback", "caro-asercion/boar", "Bristleback", ["bristleback"]),
        ("spider", "carl-olsen/spider-alt", "Spider", ["spider"]),
        ("badger", "caro-asercion/badger", "Burrower", []),
        ("rabbit", "delapouite/rabbit", "Grazer, skittish", []),
        ("hedgehog", "caro-asercion/hedgehog", "Burrower, defensive", []),
        ("deer", "caro-asercion/deer", "Grazer, herd", []),
        ("fox", "caro-asercion/fox", "Hunter, solitary", []),
        ("wolf", "lorc/wolf-howl", "Hunter, pack", []),
        ("heron", "caro-asercion/heron", "Wader, river", []),
        ("seagull", "delapouite/seagull", "Shore, scavenger", []),
        ("crab", "lorc/crab", "Shore, armoured", []),
        ("owl", "caro-asercion/barn-owl", "Night, flier", []),
        ("bat", "delapouite/bat", "Night, cave", []),
        ("frog", "lorc/frog", "Pond", []),
        ("eel", "delapouite/eel", "River, water", []),
        ("snail", "lorc/snail", "Slow, garden pest", []),
        ("bee", "lorc/bee", "Swarm", []),
    ],
    "tools": [
        ("hatchet", "delapouite/hatchet", "Hatchet", []),
        ("sickle", "delapouite/sickle", "Sickle", []),
        ("scythe", "lorc/scythe", "Scythe", []),
        ("hammer", "lorc/claw-hammer", "Hammer", []),
        ("anvil", "lorc/anvil", "Anvil", []),
        ("spade", "lorc/spade", "Spade", []),
        ("rake", "delapouite/rake", "Rake", []),
        ("pitchfork", "delapouite/pitchfork", "Pitchfork", []),
        ("knife", "delapouite/bone-knife", "Knife", []),
        ("shears", "delapouite/shears", "Shears", []),
        ("chisel", "delapouite/chisel", "Chisel", []),
        ("mortar", "skoll/pestle-mortar", "Mortar and pestle", []),
        ("fishing-hook", "lorc/fishing-hook", "Fish hook", []),
        ("fishing-net", "lorc/fishing-net", "Fishing net", []),
        ("lantern", "delapouite/old-lantern", "Lantern", []),
        ("torch", "delapouite/torch", "Torch", []),
        ("rope", "delapouite/rope-coil", "Rope", []),
        ("bucket", "delapouite/empty-wood-bucket-handle", "Bucket", []),
        ("watering-can", "delapouite/watering-can", "Watering can", []),
        ("spool", "delapouite/sewing-string", "Thread and spool", []),
        ("basket", "delapouite/basket", "Gathering basket", []),
        ("remedy", "lorc/round-bottom-flask", "Remedy or tincture", []),
    ],
    "food": [
        ("bread", "lorc/sliced-bread", "Bread", []),
        ("cheese", "lorc/cheese-wedge", "Cheese", []),
        ("apple", "lorc/shiny-apple", "Apple", []),
        ("pear", "delapouite/pear", "Pear", []),
        ("meat", "lorc/meat", "Meat", []),
        ("fish", "delapouite/flatfish", "Fresh fish", []),
        ("honey", "lorc/honeypot", "Honey", []),
        ("ale", "lorc/beer-stein", "Ale", []),
        ("carrot", "delapouite/carrot", "Carrot", []),
        ("potato", "delapouite/potato", "Potato", []),
        ("cabbage", "delapouite/cabbage", "Cabbage", []),
        ("flour", "delapouite/flour", "Flour", []),
        ("butter", "delapouite/butter", "Butter", []),
        ("berries", "lorc/elderberry", "Berries", []),
        ("mushroom", "lorc/mushroom-gills", "Mushroom", []),
    ],
    "herbs": [
        ("leaves", "lorc/three-leaves", "Herb leaves", []),
        ("daisy", "lorc/daisy", "Meadow flower", []),
        ("root", "lorc/root-tip", "Root, such as madder", []),
        ("fern", "delapouite/fern", "Fern", []),
        ("clover", "lorc/clover", "Clover", []),
        ("flax", "delapouite/flax", "Flax plant", []),
        ("seed", "delapouite/plant-seed", "Seed", []),
        ("sprout", "lorc/sprout", "Seedling", []),
        ("acorn", "lorc/acorn", "Acorn or nut", []),
    ],
    "materials": [
        ("ore", "faithtoken/ore", "Ore", []),
        ("rock", "lorc/rock", "Rough stone", []),
        ("stone-block", "lorc/stone-block", "Dressed stone", []),
        ("gold-nuggets", "delapouite/gold-nuggets", "Nuggets", []),
        ("ingot", "lorc/metal-bar", "Ingot", []),
        ("coal", "delapouite/coal-pile", "Coal or charcoal", []),
        ("clay", "delapouite/clay-brick", "Clay or brick", []),
        ("crystals", "faithtoken/minerals", "Crystals", []),
        ("log", "delapouite/log", "Log", []),
        ("planks", "delapouite/planks", "Planks", []),
        ("timber", "delapouite/wood-beam", "Timber beam", []),
        ("hide", "delapouite/animal-hide", "Hide or leather", []),
        ("wool", "delapouite/wool", "Wool", []),
        ("cloth", "delapouite/rolled-cloth", "Bolt of cloth", []),
        ("feather", "lorc/feather", "Feather", []),
        ("shell", "lorc/spiral-shell", "Shell", []),
        ("pearl", "delapouite/oyster-pearl", "Pearl", []),
        ("beeswax", "lorc/honeycomb", "Honeycomb or beeswax", []),
    ],
    "dock": [
        ("anchor", "lorc/anchor", "Anchor or harbour", []),
        ("barrel", "delapouite/barrel", "Barrel", []),
        ("crate", "delapouite/wooden-crate", "Crate", []),
        ("amphora", "delapouite/amphora", "Oil or wine jar", []),
        ("smoked-fish", "delapouite/fish-smoking", "Smoked fish", []),
        ("sailboat", "delapouite/sailboat", "Sailing boat", []),
        ("rowboat", "delapouite/wood-canoe", "Rowing boat", []),
        ("pier", "delapouite/wooden-pier", "Pier", []),
        ("lighthouse", "delapouite/lighthouse", "Lighthouse", []),
    ],
    "farm": [
        ("sheaf", "delapouite/grain-bundle", "Sheaf", []),
        ("grain-sack", "delapouite/grain", "Sack of grain", []),
        ("eggs", "delapouite/nest-eggs", "Eggs", []),
        ("beehive", "delapouite/tree-beehive", "Skep beehive", []),
        ("scarecrow", "lorc/scarecrow", "Scarecrow", []),
        ("sheep", "delapouite/sheep", "Sheep", []),
        ("cow", "delapouite/cow", "Cow", []),
        ("hen", "delapouite/chicken", "Hen", []),
        ("goat", "skoll/goat", "Goat", []),
        ("pig", "skoll/pig", "Pig", []),
        ("wagon", "delapouite/old-wagon", "Wagon", []),
    ],
    "markers": [
        ("house", "delapouite/house", "House, return home", ["home"]),
        ("village", "delapouite/village", "Village", []),
        ("inn", "delapouite/tavern-sign", "Inn", []),
        ("well", "delapouite/well", "Well", []),
        ("bridge", "delapouite/stone-bridge", "Bridge", []),
        ("arch", "lorc/bridge", "Arch or gateway", []),
        ("ruins", "delapouite/ancient-ruins", "Ruins", []),
        ("watchtower", "delapouite/watchtower", "Watchtower", []),
        ("barn", "delapouite/barn", "Barn", []),
        ("windmill", "delapouite/windmill", "Windmill or wind pump", []),
        ("cave", "delapouite/cave-entrance", "Cave", []),
        ("campfire", "lorc/campfire", "Camp", []),
        ("forest", "delapouite/forest", "Forest", []),
        ("pine", "lorc/pine-tree", "Pine or fir", []),
        ("orchard", "delapouite/fruit-tree", "Orchard", []),
        ("hills", "delapouite/hills", "Hills", []),
        ("waterfall", "delapouite/waterfall", "Waterfall", []),
        ("cairn", "delapouite/stone-stack", "Cairn", []),
        ("signpost", "delapouite/direction-sign", "Signpost", []),
        ("flag", "lorc/flying-flag", "Waypoint flag", []),
        ("drying-frames", "caro-asercion/clothesline", "Drying frames", []),
    ],
    # What people in Pebblewick are missing (game/data/needs.json). The rest of it is in
    # the other groups, and in own/ (tools/lost_icons.py).
    "lost": [
        ("stool", "delapouite/bar-stool", "The short stool", ["key stool"]),
        ("spoon", "lorc/spoon", "The good spoon", ["key spoon"]),
        ("mug", "lorc/coffee-mug", "A blue cup", ["key cup"]),
        ("ribbon", "lorc/ribbon", "A white ribbon", ["key ribbon"]),
        ("bundle", "lorc/swap-bag", "A lunch in a cloth", ["key lunch"]),
        ("bone", "lorc/crossed-bones", "A small bone", ["key knuckle"]),
        ("whistle", "delapouite/whistle", "A tin whistle", ["key whistle"]),
        ("oil-can", "delapouite/oil-can", "A can of oil", ["key oilcan"]),
        ("arrow", "lorc/broadhead-arrow", "Maude the arrow", ["key maude"]),
        ("pot", "delapouite/covered-jar", "A pot of fish glue", ["key gluepot"]),
        ("waterskin", "delapouite/waterskin", "A full waterskin", ["key waterskin"]),
        ("tally", "delapouite/tally-mark-5", "A notched stick", ["key tally"]),
        ("jar", "caro-asercion/mason-jar", "A jar of purple", ["key shellpurple"]),
        ("knot", "delapouite/knot", "A knotted cord", ["key cord"]),
        ("hot-cup", "delapouite/coffee-cup", "A hot cup for Tovin", ["key hotcup"]),
    ],
}

BACKGROUND = '<path d="M0 0h512v512H0z"/>'
# Rasterised at 128 px with mipmaps, so they stay crisp from 24 to 64 px.
IMPORT = {"compress/mode": 0, "mipmaps/generate": "true", "svg/scale": 0.25}


def ensure_import(asset: pathlib.Path, params: dict):
    """Create or update the Godot .import beside an asset with our settings.

    An existing file keeps its uid and generated paths; only the listed
    parameters change. A missing one is written minimally and Godot fills in
    the rest on the next import.
    """
    path = asset.with_name(asset.name + ".import")
    if not path.exists():
        lines = ["[remap]", "", 'importer="texture"', 'type="CompressedTexture2D"', "", "[params]", ""]
        lines += [f"{k}={v}" for k, v in params.items()]
        path.write_text("\n".join(lines) + "\n")
        return
    text = path.read_text().splitlines()
    for key, value in params.items():
        for i, line in enumerate(text):
            if line.startswith(key + "="):
                text[i] = f"{key}={value}"
                break
        else:
            text.append(f"{key}={value}")
    path.write_text("\n".join(text) + "\n")


def fetch(cache: pathlib.Path) -> pathlib.Path:
    if not (cache / ".git").exists():
        cache.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["git", "clone", "--filter=blob:none", REPO, str(cache)], check=True)
    subprocess.run(["git", "-C", str(cache), "fetch", "--quiet", "origin", COMMIT], check=False)
    subprocess.run(["git", "-C", str(cache), "checkout", "--quiet", COMMIT], check=True)
    return cache


def normalise(text: str, name: str) -> str:
    """Return a white silhouette on a transparent background."""
    if BACKGROUND not in text:
        raise ValueError(f"{name}: unexpected background, inspect by hand")
    text = text.replace(BACKGROUND, "", 1)
    text = text.replace('fill="#fff"', 'fill="#ffffff"')
    if re.search(r'fill="#(?!ffffff)', text) or "<image" in text or "<style" in text:
        raise ValueError(f"{name}: extra colours or embedded content")
    return text.strip() + "\n"


SITES = {
    "Lorc": "http://lorcblog.blogspot.com",
    "Delapouite": "http://delapouite.com",
    "Carl Olsen": "https://twitter.com/unstoppableCarl",
    "Sbed": "http://opengameart.org/content/95-game-icons",
    "Faithtoken": "http://fungustoken.deviantart.com",
    "Willdabeast": "http://wjbstories.blogspot.com",
}


def write_credits():
    """Bring the icon rows of game/CREDITS.md up to date. The rest of that file is
    written by hand and by other tools, so nothing else in it is touched."""
    icons = json.loads((OUT / "icons.json").read_text())["icons"]
    by_author = {}
    for e in icons:
        by_author.setdefault((e["author"], e["licence"]), []).append(e["original_name"])
    rows = []
    for (author, licence), ids in sorted(by_author.items(), key=lambda kv: -len(kv[1])):
        name = f"[{author}]({SITES[author]})" if author in SITES else author
        rows.append(f"| Icons made by {name} | {licence} | {len(ids)}: {', '.join(sorted(ids))} |")
    path = ROOT / "game" / "CREDITS.md"
    lines = path.read_text().split("\n")
    mine = [i for i, line in enumerate(lines) if line.startswith("| Icons made by ")]
    if not mine or mine != list(range(mine[0], mine[-1] + 1)):
        sys.exit("game/CREDITS.md: the icon table is not where it was; put it right by hand")
    lines[mine[0]:mine[-1] + 1] = rows
    path.write_text("\n".join(lines))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=pathlib.Path)
    args = parser.parse_args()
    cache = pathlib.Path(os.environ.get("MMO_CACHE", pathlib.Path.home() / ".cache" / "mmoconcept"))
    source = args.source or fetch(cache / "game-icons")

    seen, entries = set(), []
    for group, rows in CATALOGUE.items():
        for icon_id, src, concept, ids in rows:
            author_dir, original = src.split("/")
            if author_dir in REFUSED or author_dir not in AUTHORS:
                sys.exit(f"{src}: author not cleared")
            if icon_id in seen or src in {e["source"] for e in entries}:
                sys.exit(f"{icon_id} / {src}: duplicate")
            seen.add(icon_id)
            svg = normalise((source / f"{src}.svg").read_text(), src)
            path = OUT / group / f"{icon_id}.svg"
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(svg)
            ensure_import(path, IMPORT)
            author, licence = AUTHORS[author_dir]
            entries.append({
                "id": icon_id,
                "path": f"res://icons/{group}/{icon_id}.svg",
                "group": group,
                "concept": concept,
                "suggested_for": ids,
                "original_name": original,
                "author": author,
                "source": src,
                "source_url": f"https://game-icons.net/1x1/{author_dir}/{original}.html",
                "licence": licence,
                "licence_url": LICENCE_URL[licence],
                "changes": "Black background removed; foreground set to white on transparent for tinting.",
            })
    manifest = {
        "source": REPO,
        "commit": COMMIT,
        "attribution": "Icons made by the authors listed in CREDITS.md, from https://game-icons.net",
        "icons": entries,
    }
    (OUT / "icons.json").write_text(json.dumps(manifest, indent=1, ensure_ascii=False) + "\n")
    write_credits()
    print(f"{len(entries)} icons in {len(CATALOGUE)} groups; CREDITS.md refreshed")


if __name__ == "__main__":
    main()
