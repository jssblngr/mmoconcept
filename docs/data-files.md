# Editing the game's words and numbers

Since 0.38a the residents, teachers, items, creatures and names live in plain text files in [game/data](../game/data). Change one in any text editor, save it and press F5. No code is needed.

| File | What it holds |
| --- | --- |
| [names.json](../game/data/names.json) | Display names of places, the regions that rescue messages mention, the peoples (F7 bodies) and the creatures. Rename a place here and every line that uses it changes. |
| [residents.json](../game/data/residents.json) | Each resident's title, greeting, topics and answers, where they stand, their clothing style and size. |
| [teachers.json](../game/data/teachers.json) | Who teaches what, lessons per set, ledger slots, the Fitness cap, what one rank of each skill adds, and the price of departing with its two log lines. |
| [items.json](../game/data/items.json) | Every item's name, slot, note and colour, the starting clothes, what each shop sells and for how much, what Nib pays for goods, and Orris's first wage. |
| [creatures.json](../game/data/creatures.json) | The rat and the bristleback: health, speed, reach, experience, teaching limit, drops and dens. |

Each file starts with an `about` line that explains its fields.

## Rules that keep saves working

- The word on the left of each entry (`"quay"`, `"rust"`, `"rat"`) is an internal id. Saves and the server use it. Change the words on the right, never the id.
- Text goes in straight double quotes. Entries are separated by commas, and the last entry in a group has no comma.
- Positions are east and north in metres, as F3 shows them: `[39, -166]`.
- To use a place name in someone's words, write its id from names.json in curly brackets: `Welcome to {gullcross}.`
- Iri's topic "What makes that red?" starts the madder-root errand. Keep the question; change the answer freely.
- New skills, new creatures and new clothing styles need a programmer, because the game must be told what they do. The check says so if you try.

## When something is wrong

The game won't start the world with a broken file. F5 shows a page that names the file, the entry and the problem, for example:

```
data/items.json, shop "quay" sells "rusty", but there is no item with that id. Did you mean "rust"?
```

The same lines appear in Godot's Errors panel. A server with a broken file prints them and stops instead of opening.

To run the check without starting the game, from the `game` folder:

```sh
godot --headless -s tests/content.gd
```

It ends with `Content failures 0` when every file is fine.

## Online

The server and every client read their own copy of these files. Change them on both sides together, or rebuild the downloads with `sh tools/package.sh` so they match. Back up `world-data` before changing a live server.

## Workshop tiles, regions and residents on tiles

Since 0.38b part of the world is built in Godot instead ([the world workshop](workshop.md)). Two things in these files connect to it:

- **Regions.** A region marker on a tile chooses one entry under `"regions"` in names.json, for example `"hollow": "in {tansy_hollow}"`. Add a new one there first, then pick it in the marker's Inspector. Every point on the tiles takes the nearest region marker.
- **Residents.** A resident marker sets where that resident stands. An entry in residents.json that is placed by a marker needs no `place` (Wenna, `"warden"`, has none).

The check also covers the tiles: an unknown creature, resident or region in a marker is reported with the tile file and the marker's name.

## Props

`game/props/props.json` lists every prop in `game/props`. The game writes it whenever it bakes (F5): one line per prop with

| Field | Meaning | Who writes it |
| --- | --- | --- |
| `id` | Folder and name, for example `rocks/boulder` | The game |
| `path` | The prop's scene or model, from `game/` | The game |
| `footprint` | Blocking circles in metres from the prop's centre: `x` east, `z` south, `r` radius, before the traveller's own width is added | The game, from the base of the model or the prop's Footprint children |
| `footprint_auto` | `true` when the game measured the footprint. `false` (or leaving it out, as a prop library would) keeps the `footprint` as written instead of measuring, for props that are a plain model or scene; a prop made from `props/_template.tscn` uses its Footprint children instead | The game, or a library |
| `walk_through` | Nothing blocks | The game, from the prop's Walk Through tick |
| `triangles` | Size of the model | The game |
| `source` | Where it came from (who made it, which file or pack) | You |
| `licence` | Its terms, for example `CC0` or "Original project work" | You |

The world won't start while a prop has an empty `source` or `licence`. A model dropped straight into `game/props` (a `.glb`) is listed too; giving it a scene (`props/_template.tscn` shows the pattern) lets you set its surface and footprint in the Inspector.

## What is still in code

The old map (buildings, fences, roads), the scripted replies that change something (choosing a profession, the madder root, Orris's wage, buying and selling), teacher messages from the ledger, and the profession curves for Fighters and Healers. New ground is built in the [world workshop](workshop.md); the old map retires in 0.38c.
