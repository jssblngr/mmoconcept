# Icons and textures

Two libraries of free third-party assets, added for the world workshop and later interface work, merged into 0.40.1 as new files only. **Nothing in the game uses them yet**; they sit beside the game until a milestone wires them in.

**In the ground since 0.54.** `shingle` is the pebble bed under all water ([clear water](technical-architecture.md#054--clear-water)).

**On main since 0.40.1.** Nothing on main used `game/icons` or `game/art/textures` before, so no path collides. The workshop's painted ground does not read these textures: it reads only `game/world/tiles/<tile>_ground.png` and `_height.png` (the six colours in `world/ground-colours.png`), and its bake lists props only from `game/props`, so the texture folder changes no bake and no prop list. The workshop's ground is still drawn by `world/ground.gdshader`; using these surfaces there would be a later change.

| Library | Where | Count | Size in Git | Licence |
| --- | --- | --- | --- | --- |
| Interface icons | [game/icons](../game/icons) | 195 SVGs in 14 groups | 324 KB of SVG, 627 KB with manifest and import files | CC BY 3.0 (194), CC0 (1) |
| Surface textures | [game/art/textures](../game/art/textures) | 19 surfaces, 42 maps | 8.79 MB of images, 8.86 MB for the folder | CC0 |

Credits for both are in [game/CREDITS.md](../game/CREDITS.md).

## Icons

![Every icon at satchel size](art/icons/sheet.png)

[Full-size contact sheet](art/icons/sheet.png) · [Satchel comparison](art/icons/satchel-compare.png) · Preview in Godot: open `icons/sheet.tscn` and press F6.

**What was chosen.** One icon per thing the game already has, then a modest reserve for what the roadmap brings. Implemented today: every garment and trade good in `wardrobe.gd`, the glints, the moonstone and sword, all 14 lessons in `training.gd`, the three professions, the Health, Balance and Spirit gauges, the satchel, ledger, chat and events tabs, the online list, selection, sense, share and unshare, falling, rising and raising, and the three creatures. The reserve covers 13 crafts, 15 creatures of different habits (burrowers, grazers, hunters, shore, night, water, swarm), 22 tools, food, herbs, raw materials, dock and farm goods, and 21 map markers. `icons.json` names the game id each icon is suggested for (`suggested_for`); an empty list marks a reserve icon.

**Ours.** `icons/own/` holds what is drawn for this game and needs no credit. So far that is the Healer’s ember (0.62, [ember_icon.py](../tools/ember_icon.py)), in place of the moonstone, which is kept in reserve, and for [the chart in the ledger](decisions.md#25-december--the-chart-in-the-ledger) a fire in a ring of stones (Beacon), a kettle (Wayfarer) and an ember in an open hand (Healer). For a closed beta there is a chunk of the moon on a cord (0.114, [amulet_icon.py](../tools/amulet_icon.py)). For the clothes there are also five the library has nothing close to: the sun tabard, the long skirt, the mail coif, the button shirt and the Bishop’s pin ([garment_icons.py](../tools/garment_icons.py)). For the [key items](decisions.md#1-january--who-wants-what) there are a plumb bob, a stub of chalk, a thimble and a brass weight ([lost_icons.py](../tools/lost_icons.py)); the other things people lose come from the library, most of them in the group `lost`. For the [emotes](emotes.md) there are twelve figures in one style ([emote_icons.py](../tools/emote_icons.py), 0.117). The rest of the [planned equipment](equipment.md) has its icons from the library, and a dyed garment uses the picture of the one it was cut as.

**How they were chosen.** Pre-industrial objects only: no guns, machines or modern goods. Most come from Delapouite and Lorc, the two largest and most consistent authors on game-icons.net, with a few from others where they had the clearest shape for something specific (Caro Asercion's animals, Lucas's laced shirt).

**Format.** Single white shape on a transparent background, so any colour can be applied with `modulate`. Imported at 128 px with mipmaps, so they stay clean from 24 to 64 px. Example:

```gdscript
var icon: Texture2D = load("res://icons/garments/shirt.svg")
draw_texture_rect(icon, Rect2(center - Vector2(16, 16), Vector2(32, 32)), false, Color(Wardrobe.ITEMS["flax"].color))
```

**In the game since 0.47.** The interface draws them all through `picture()` in [vellum.gd](../game/vellum.gd), whose `PICTURES` table says which icon stands for what. The old drawings remain as the fallback for an item without an icon. Items keep their own colours, lifted a little when dark so that slate pants and the Vesper tails show on a dark socket. The credits are on the sign-in screen, as CC BY asks.

### Do the two styles fit together?

![Current satchel drawing beside the library icon for each item](art/icons/satchel-compare.png)

**Honest view: replace, don't mix.** The current satchel icons are flat procedural shapes with gold trim lines drawn in `vellum.gd`. They are bold and readable but crude: pants are two bars, a mantle is a trapezoid. The library icons are finer silhouettes with cut-out detail. Each style works on its own; side by side in one row they look like two different games. The library icons are clearly more legible as specific objects (boots against shoes, the split Vesper tails against the long Ember drape), so I recommend swapping the satchel's item drawings for them in one change, tinted with each item's existing colour, and keeping `vellum.gd`'s drawings as a fallback.

Three cautions found in the renders:

- **Dark dyes on dark sockets.** Slate pants (`62586e`) and the Vesper tails nearly disappear on the satchel's `0b1414` socket. A slightly lighter socket fill or a one-pixel dark outline would fix it. Decide by eye on the Mac.
- **Small sizes.** Below 24 px the detailed icons (balance, ledger, unshare, select) turn to smudges. Use 24 px as the minimum, or pick simpler alternatives for tiny HUD hints.
- **A few weaker fits.** `cape-short` (Lucas) is an outline cloak, lighter than its neighbours; `spider` is top-down while the other animals are side views; `fallen` and `close` come from Sbed and are a little more geometric. All are easy to swap in `tools/icons.py`.

**A trade-off to weigh.** game-icons.net is used by many indie games, so the set carries a recognisable look. It is free, consistent and broad, which suits a prototype. If the final interface should feel hand-made, a later step could be painted icons for the handful players see constantly (the gauges, satchel and ledger) while the library covers the long tail. The cheapest test is to drop ten library icons into the satchel on a branch and look at it at play size.

## Textures

![Each surface on a 4 m square at zoom 18 under the game's daylight](art/textures/overview.jpg)

[At zoom 11, closest play camera](art/textures/play-zoom.jpg) · [Source, processed and 2 × 2 tiling](art/textures/processing.jpg) · Preview in Godot: open `art/textures/swatches.tscn` and press F6; the mouse wheel zooms between 11 and 22 and the arrow keys move.

**Surfaces.** Meadow grass, worn grass, forest floor with pine needles, mossy stone, packed dirt path, mud, sand, shingle, cobblestone, flagstone, rough stone wall, clay daub, weathered planks, timber beam, thatch, slate roof, pine bark, tilled soil and a shallow river bed. Each folder holds `color.jpg` (1024 px), `normal.png` (512 px, OpenGL convention as Godot expects) and, for mud, cobblestone, flagstone and slate, `roughness.jpg` (512 px). `textures.json` gives each surface's real tile size in metres; set `uv1_scale` to *metres covered ÷ tile_m*:

```gdscript
var entry = surfaces["cobblestone"]  # from res://art/textures/textures.json
var material := StandardMaterial3D.new()
material.albedo_texture = load(entry.paths.color)
material.normal_enabled = true
material.normal_texture = load(entry.paths.normal)
material.uv1_scale = Vector3(4.0 / entry.tile_m, 4.0 / entry.tile_m, 1)  # a 4 m plane
```

**Processing, in [tools/textures.py](../tools/textures.py).** Detail finer than about 2.5 cm is damped, a small Kuwahara pass turns pores and grit into soft patches, saturation drops slightly, and the colour is pulled 35–50% toward a three-stop palette (cool shade, olive base, sunlit gold) taken from the [Clearing study](art/clearing.png). Shadows lean cool and highlights warm, matching [daylight.gd](../game/daylight.gd). The overall value was lowered to match the painted causeway: the meadow swatch renders at RGB 106/96/47 against the game's grass at 97/92/33 in the [field capture](art/light/field.jpg). Normals are blurred and flattened to 50–80% strength. Every filter wraps around the edges, and the build checks each map's wrap seam against the steps just inside it (1.0 is seamless; the build fails above 1.8). All 42 maps pass. The highest is the slate roof (1.48 colour, 1.69 roughness), close to its source's own 1.61 and 1.62, because a course of slates meets the edge.

**What they look like at play zoom.** At zoom 18 they read as calm, even fields that sit with the lighting pass rather than as photographs. At zoom 11 the smallest tiles repeat visibly: cobblestone and worn grass (1 m) and the timber beam (0.5 m). In use they need the broad light-and-shade patches the meadow already has ([patches.gdshaderinc](../game/art/patches.gdshaderinc)) or a second, larger-scale tint to hide the grid. They are softened photographs, not paintings. The [causeway](../game/art/causeway.png) remains the better model for landmarks; these are for the large, repeated areas the workshop will paint.

**Video memory.** With mipmaps, all 19 loaded at once would take roughly 20 MB with S3TC compression and roughly 33 MB with ASTC 4×4, depending on which format the GPU is given. A valley that uses four or five surfaces costs a quarter of that. Not measured on the Mac.

## Rebuilding

Both scripts need Python 3.10+ with NumPy and Pillow (tested with Python 3.13.18, NumPy 2.5.3 and Pillow 13.0.0). Downloads are cached in `~/.cache/mmoconcept` (set `MMO_CACHE` to move it), never in the repository.

```sh
python3 tools/icons.py         # clones game-icons/icons at the pinned commit, writes game/icons and CREDITS.md
python3 tools/textures.py      # downloads Poly Haven 1K maps, checks SHA-256, writes game/art/textures
godot --headless --path game --import
```

`tools/icons.py` holds the whole catalogue: change an entry there to swap an icon. `tools/textures_sources.json` holds the sources, hashes, palettes and per-surface settings; `python3 tools/textures.py --record` refreshes provenance from the Poly Haven API. Both scripts keep the import settings in the `.import` files and preserve existing UIDs. Rebuilding on Linux reproduced every SVG and image byte for byte.

To capture the contact sheets again (needs a display; on Linux use `xvfb-run`):

```sh
godot --path game --resolution 1280x1960 res://icons/sheet.tscn -- capture=/tmp/icons.png
godot --path game --resolution 1280x720 res://art/textures/swatches.tscn -- capture=/tmp/swatches
```

## Licences and what they oblige

- **CC BY 3.0 (game-icons.net, 194 icons).** Free to use, change and sell, including in closed builds. We must credit each author in the form game-icons.net asks, "Icons made by {author}", name the licence with a link, and say that we changed them. [game/CREDITS.md](../game/CREDITS.md) does this. The credit must reach players, so it has to ship with the game (see the follow-up below).
- **CC0 (Zeromancer's icon and all Poly Haven textures).** No conditions. CREDITS.md credits them as a courtesy.
- **Excluded.** The repository's `badges/` and `various-artists/` folders have no clear author or terms and were never considered. No share-alike, non-commercial or custom-licence asset was used.

## Credits ship with the game

Since 0.40.1 every export preset (macOS, Windows, Linux client and the three servers) adds `CREDITS.md` to `include_filter`, beside the workshop's data files. A `--export-pack "Linux client"` was checked to contain it. A Credits page reachable from the sign-in gate, so players can read it in game, is still to come; until then the file travels inside every download.

## Skipped or blocked

- **ambientCG.** Its API answers, but downloads redirect to `acg-download.struffelproductions.com`, which this cloud environment refuses. I did not look for a workaround. All 19 surfaces therefore come from Poly Haven. The cost is moss: Poly Haven has no plain moss ground, so `mossy-stone` (Mossy Rock) stands in. ambientCG's Moss 002 and Thatched Roof 001 would be the first additions if the host were allowed.
- **Wood shingle roof.** Slate was chosen; Poly Haven's Red Slate Roof Tiles 01 looked close to mossy wooden shingles but was not processed.
- **Pure grass at close range.** No scan has individual blades at play zoom; the meadow shader's sprays remain the better grass.

## What was verified

On Linux with the official Godot 4.7.2 build:

- Clean headless import of the whole project with no errors. `git status` showed no change to any tracked file.
- A load check found all 195 icons at 128 px and all 42 texture maps, and both preview scenes instantiate.
- Both preview scenes rendered with the OpenGL compatibility renderer on Mesa llvmpipe under Xvfb. The pictures on this page are those captures.
- Each processed map passed the wrap-seam check and was inspected as a 2 × 2 tiling.
- Rebuilding from a fresh clone and from the hash-verified cache reproduced every file.
- The gameplay suites were not run, because no existing code changed.

## Needs a Mac look

- Icon crispness on Retina at 32 and 64 px, and the dark-dye contrast in the sockets.
- Texture colour under the Apple GPU against the causeway and meadow, at zoom 11, 18 and 22.
- ASTC compression artefacts on the normals, and repetition when walking across a large area.
- Editor import time on the M1 the first time GitHub Desktop pulls these files.

## Provenance · icons

All from [game-icons/icons](https://github.com/game-icons/icons) at commit `82d948812bfe3f269ef8f731dcdb07b08160edc4`. Change for every icon: background removed and foreground set to white for tinting.

| Id | Group | Suggested for | Original | Author | Licence |
| --- | --- | --- | --- | --- | --- |
| shirt | garments | flax, white, rust | [shirt](https://game-icons.net/1x1/lucasms/shirt.html) | Lucas | CC BY 3.0 |
| trousers | garments | slate, oat | [trousers](https://game-icons.net/1x1/lorc/trousers.html) | Lorc | CC BY 3.0 |
| boots | garments | hide, surf | [leather-boot](https://game-icons.net/1x1/lorc/leather-boot.html) | Lorc | CC BY 3.0 |
| mantle | garments | ember, fern | [cape](https://game-icons.net/1x1/delapouite/cape.html) | Delapouite | CC BY 3.0 |
| mantle-tails | garments | dusk | [wing-cloak](https://game-icons.net/1x1/lorc/wing-cloak.html) | Lorc | CC BY 3.0 |
| cape-short | garments | tide | [cloak](https://game-icons.net/1x1/lucasms/cloak.html) | Lucas | CC BY 3.0 |
| circlet | garments | crown | [jewel-crown](https://game-icons.net/1x1/delapouite/jewel-crown.html) | Delapouite | CC BY 3.0 |
| hood | garments | hood | [hood](https://game-icons.net/1x1/lorc/hood.html) | Lorc | CC BY 3.0 |
| barley | goods | grain | [wheat](https://game-icons.net/1x1/lorc/wheat.html) | Lorc | CC BY 3.0 |
| silk | goods | silk | [yarn](https://game-icons.net/1x1/delapouite/yarn.html) | Delapouite | CC BY 3.0 |
| glints | goods | glints | [two-coins](https://game-icons.net/1x1/delapouite/two-coins.html) | Delapouite | CC BY 3.0 |
| moonstone | goods | stone | [crystal-ball](https://game-icons.net/1x1/lorc/crystal-ball.html) | Lorc | CC BY 3.0 |
| sword | goods | sword | [broadsword](https://game-icons.net/1x1/lorc/broadsword.html) | Lorc | CC BY 3.0 |
| shield | goods | reserve | [round-shield](https://game-icons.net/1x1/willdabeast/round-shield.html) | Willdabeast | CC BY 3.0 |
| fitness | skills | Fitness | [muscle-up](https://game-icons.net/1x1/lorc/muscle-up.html) | Lorc | CC BY 3.0 |
| renewal | skills | Renewal | [heart-plus](https://game-icons.net/1x1/zeromancer/heart-plus.html) | Zeromancer | CC0 1.0 |
| poise | skills | Poise | [life-in-the-balance](https://game-icons.net/1x1/lorc/life-in-the-balance.html) | Lorc | CC BY 3.0 |
| footwork | skills | Footwork | [footsteps](https://game-icons.net/1x1/skoll/footsteps.html) | Skoll | CC BY 3.0 |
| dodge | skills | Dodge | [dodging](https://game-icons.net/1x1/lorc/dodging.html) | Lorc | CC BY 3.0 |
| aim | skills | Aim | [archery-target](https://game-icons.net/1x1/lorc/archery-target.html) | Lorc | CC BY 3.0 |
| force | skills | Force | [fist](https://game-icons.net/1x1/lorc/fist.html) | Lorc | CC BY 3.0 |
| endurance | skills | Endurance | [heart-tower](https://game-icons.net/1x1/lorc/heart-tower.html) | Lorc | CC BY 3.0 |
| vanguard | skills | Vanguard | [vertical-banner](https://game-icons.net/1x1/delapouite/vertical-banner.html) | Delapouite | CC BY 3.0 |
| flow | skills | Flow | [splashy-stream](https://game-icons.net/1x1/lorc/splashy-stream.html) | Lorc | CC BY 3.0 |
| mending | skills | Mending | [glowing-hands](https://game-icons.net/1x1/lorc/glowing-hands.html) | Lorc | CC BY 3.0 |
| solace | skills | Solace, mend_self | [meditation](https://game-icons.net/1x1/lorc/meditation.html) | Lorc | CC BY 3.0 |
| stewardship | skills | Stewardship | [lantern-flame](https://game-icons.net/1x1/lorc/lantern-flame.html) | Lorc | CC BY 3.0 |
| traveller | professions | Traveller | [walking-boot](https://game-icons.net/1x1/lorc/walking-boot.html) | Lorc | CC BY 3.0 |
| fighter | professions | Fighter | [crossed-swords](https://game-icons.net/1x1/lorc/crossed-swords.html) | Lorc | CC BY 3.0 |
| healer | professions | Healer | [caduceus](https://game-icons.net/1x1/delapouite/caduceus.html) | Delapouite | CC BY 3.0 |
| mining | professions | reserve | [mining](https://game-icons.net/1x1/lorc/mining.html) | Lorc | CC BY 3.0 |
| woodcutting | professions | reserve | [axe-in-log](https://game-icons.net/1x1/delapouite/axe-in-log.html) | Delapouite | CC BY 3.0 |
| fishing | professions | reserve | [fishing-pole](https://game-icons.net/1x1/delapouite/fishing-pole.html) | Delapouite | CC BY 3.0 |
| herbalism | professions | reserve | [herbs-bundle](https://game-icons.net/1x1/delapouite/herbs-bundle.html) | Delapouite | CC BY 3.0 |
| farming | professions | reserve | [plow](https://game-icons.net/1x1/delapouite/plow.html) | Delapouite | CC BY 3.0 |
| cooking | professions | reserve | [camp-cooking-pot](https://game-icons.net/1x1/delapouite/camp-cooking-pot.html) | Delapouite | CC BY 3.0 |
| smithing | professions | reserve | [anvil-impact](https://game-icons.net/1x1/lorc/anvil-impact.html) | Lorc | CC BY 3.0 |
| tailoring | professions | reserve | [sewing-needle](https://game-icons.net/1x1/lorc/sewing-needle.html) | Lorc | CC BY 3.0 |
| carpentry | professions | reserve | [hand-saw](https://game-icons.net/1x1/delapouite/hand-saw.html) | Delapouite | CC BY 3.0 |
| dyeing | professions | reserve | [cloth-jar](https://game-icons.net/1x1/delapouite/cloth-jar.html) | Delapouite | CC BY 3.0 |
| masonry | professions | reserve | [trowel](https://game-icons.net/1x1/delapouite/trowel.html) | Delapouite | CC BY 3.0 |
| spinning | professions | reserve | [spinning-wheel](https://game-icons.net/1x1/caro-asercion/spinning-wheel.html) | Caro Asercion | CC BY 3.0 |
| pottery | professions | reserve | [painted-pottery](https://game-icons.net/1x1/delapouite/painted-pottery.html) | Delapouite | CC BY 3.0 |
| health | hud | health | [hearts](https://game-icons.net/1x1/skoll/hearts.html) | Skoll | CC BY 3.0 |
| balance | hud | balance | [body-balance](https://game-icons.net/1x1/delapouite/body-balance.html) | Delapouite | CC BY 3.0 |
| spirit | hud | spirit, Spirit | [aura](https://game-icons.net/1x1/lorc/aura.html) | Lorc | CC BY 3.0 |
| satchel | hud | satchel | [knapsack](https://game-icons.net/1x1/lorc/knapsack.html) | Lorc | CC BY 3.0 |
| ledger | hud | ledger | [bookmark](https://game-icons.net/1x1/lorc/bookmark.html) | Lorc | CC BY 3.0 |
| character | hud | reserve | [character](https://game-icons.net/1x1/delapouite/character.html) | Delapouite | CC BY 3.0 |
| chat | hud | chat | [conversation](https://game-icons.net/1x1/lorc/conversation.html) | Lorc | CC BY 3.0 |
| speak | hud | speak | [chat-bubble](https://game-icons.net/1x1/delapouite/chat-bubble.html) | Delapouite | CC BY 3.0 |
| events | hud | events | [ringing-bell](https://game-icons.net/1x1/lorc/ringing-bell.html) | Lorc | CC BY 3.0 |
| online | hud | who | [backup](https://game-icons.net/1x1/lorc/backup.html) | Lorc | CC BY 3.0 |
| map | hud | reserve | [treasure-map](https://game-icons.net/1x1/lorc/treasure-map.html) | Lorc | CC BY 3.0 |
| facing | hud | facing | [compass](https://game-icons.net/1x1/lorc/compass.html) | Lorc | CC BY 3.0 |
| select | hud | select | [convergence-target](https://game-icons.net/1x1/delapouite/convergence-target.html) | Delapouite | CC BY 3.0 |
| sense | hud | sense | [semi-closed-eye](https://game-icons.net/1x1/lorc/semi-closed-eye.html) | Lorc | CC BY 3.0 |
| lesson-time | hud | reserve | [hourglass](https://game-icons.net/1x1/lorc/hourglass.html) | Lorc | CC BY 3.0 |
| leave | hud | reserve | [wooden-door](https://game-icons.net/1x1/lorc/wooden-door.html) | Lorc | CC BY 3.0 |
| trade | hud | reserve | [scales](https://game-icons.net/1x1/lorc/scales.html) | Lorc | CC BY 3.0 |
| letter | hud | reserve | [wax-seal](https://game-icons.net/1x1/lorc/wax-seal.html) | Lorc | CC BY 3.0 |
| note | hud | reserve | [scroll-unfurled](https://game-icons.net/1x1/lorc/scroll-unfurled.html) | Lorc | CC BY 3.0 |
| settings | hud | reserve | [cog](https://game-icons.net/1x1/lorc/cog.html) | Lorc | CC BY 3.0 |
| close | hud | close | [cancel](https://game-icons.net/1x1/sbed/cancel.html) | Sbed | CC BY 3.0 |
| confirm | hud | reserve | [check-mark](https://game-icons.net/1x1/delapouite/check-mark.html) | Delapouite | CC BY 3.0 |
| share | care | share | [linked-rings](https://game-icons.net/1x1/lorc/linked-rings.html) | Lorc | CC BY 3.0 |
| unshare | care | unshare | [breaking-chain](https://game-icons.net/1x1/skoll/breaking-chain.html) | Skoll | CC BY 3.0 |
| fallen | care | fall | [falling](https://game-icons.net/1x1/sbed/falling.html) | Sbed | CC BY 3.0 |
| rise | care | rise | [sunrise](https://game-icons.net/1x1/delapouite/sunrise.html) | Delapouite | CC BY 3.0 |
| raise | care | raise | [shaking-hands](https://game-icons.net/1x1/delapouite/shaking-hands.html) | Delapouite | CC BY 3.0 |
| help-call | care | reserve | [hunting-horn](https://game-icons.net/1x1/lorc/hunting-horn.html) | Lorc | CC BY 3.0 |
| bandage | care | reserve | [bandage-roll](https://game-icons.net/1x1/lorc/bandage-roll.html) | Lorc | CC BY 3.0 |
| rat | creatures | rat | [rat](https://game-icons.net/1x1/delapouite/rat.html) | Delapouite | CC BY 3.0 |
| bristleback | creatures | bristleback | [boar](https://game-icons.net/1x1/caro-asercion/boar.html) | Caro Asercion | CC BY 3.0 |
| spider | creatures | spider | [spider-alt](https://game-icons.net/1x1/carl-olsen/spider-alt.html) | Carl Olsen | CC BY 3.0 |
| badger | creatures | reserve | [badger](https://game-icons.net/1x1/caro-asercion/badger.html) | Caro Asercion | CC BY 3.0 |
| rabbit | creatures | reserve | [rabbit](https://game-icons.net/1x1/delapouite/rabbit.html) | Delapouite | CC BY 3.0 |
| hedgehog | creatures | reserve | [hedgehog](https://game-icons.net/1x1/caro-asercion/hedgehog.html) | Caro Asercion | CC BY 3.0 |
| deer | creatures | reserve | [deer](https://game-icons.net/1x1/caro-asercion/deer.html) | Caro Asercion | CC BY 3.0 |
| fox | creatures | reserve | [fox](https://game-icons.net/1x1/caro-asercion/fox.html) | Caro Asercion | CC BY 3.0 |
| wolf | creatures | reserve | [wolf-howl](https://game-icons.net/1x1/lorc/wolf-howl.html) | Lorc | CC BY 3.0 |
| heron | creatures | reserve | [heron](https://game-icons.net/1x1/caro-asercion/heron.html) | Caro Asercion | CC BY 3.0 |
| seagull | creatures | reserve | [seagull](https://game-icons.net/1x1/delapouite/seagull.html) | Delapouite | CC BY 3.0 |
| crab | creatures | reserve | [crab](https://game-icons.net/1x1/lorc/crab.html) | Lorc | CC BY 3.0 |
| owl | creatures | reserve | [barn-owl](https://game-icons.net/1x1/caro-asercion/barn-owl.html) | Caro Asercion | CC BY 3.0 |
| bat | creatures | reserve | [bat](https://game-icons.net/1x1/delapouite/bat.html) | Delapouite | CC BY 3.0 |
| frog | creatures | reserve | [frog](https://game-icons.net/1x1/lorc/frog.html) | Lorc | CC BY 3.0 |
| eel | creatures | reserve | [eel](https://game-icons.net/1x1/delapouite/eel.html) | Delapouite | CC BY 3.0 |
| snail | creatures | reserve | [snail](https://game-icons.net/1x1/lorc/snail.html) | Lorc | CC BY 3.0 |
| bee | creatures | reserve | [bee](https://game-icons.net/1x1/lorc/bee.html) | Lorc | CC BY 3.0 |
| hatchet | tools | reserve | [hatchet](https://game-icons.net/1x1/delapouite/hatchet.html) | Delapouite | CC BY 3.0 |
| sickle | tools | reserve | [sickle](https://game-icons.net/1x1/delapouite/sickle.html) | Delapouite | CC BY 3.0 |
| scythe | tools | reserve | [scythe](https://game-icons.net/1x1/lorc/scythe.html) | Lorc | CC BY 3.0 |
| hammer | tools | reserve | [claw-hammer](https://game-icons.net/1x1/lorc/claw-hammer.html) | Lorc | CC BY 3.0 |
| anvil | tools | reserve | [anvil](https://game-icons.net/1x1/lorc/anvil.html) | Lorc | CC BY 3.0 |
| spade | tools | reserve | [spade](https://game-icons.net/1x1/lorc/spade.html) | Lorc | CC BY 3.0 |
| rake | tools | reserve | [rake](https://game-icons.net/1x1/delapouite/rake.html) | Delapouite | CC BY 3.0 |
| pitchfork | tools | reserve | [pitchfork](https://game-icons.net/1x1/delapouite/pitchfork.html) | Delapouite | CC BY 3.0 |
| knife | tools | reserve | [bone-knife](https://game-icons.net/1x1/delapouite/bone-knife.html) | Delapouite | CC BY 3.0 |
| shears | tools | reserve | [shears](https://game-icons.net/1x1/delapouite/shears.html) | Delapouite | CC BY 3.0 |
| chisel | tools | reserve | [chisel](https://game-icons.net/1x1/delapouite/chisel.html) | Delapouite | CC BY 3.0 |
| mortar | tools | reserve | [pestle-mortar](https://game-icons.net/1x1/skoll/pestle-mortar.html) | Skoll | CC BY 3.0 |
| fishing-hook | tools | reserve | [fishing-hook](https://game-icons.net/1x1/lorc/fishing-hook.html) | Lorc | CC BY 3.0 |
| fishing-net | tools | reserve | [fishing-net](https://game-icons.net/1x1/lorc/fishing-net.html) | Lorc | CC BY 3.0 |
| lantern | tools | reserve | [old-lantern](https://game-icons.net/1x1/delapouite/old-lantern.html) | Delapouite | CC BY 3.0 |
| torch | tools | reserve | [torch](https://game-icons.net/1x1/delapouite/torch.html) | Delapouite | CC BY 3.0 |
| rope | tools | reserve | [rope-coil](https://game-icons.net/1x1/delapouite/rope-coil.html) | Delapouite | CC BY 3.0 |
| bucket | tools | reserve | [empty-wood-bucket-handle](https://game-icons.net/1x1/delapouite/empty-wood-bucket-handle.html) | Delapouite | CC BY 3.0 |
| watering-can | tools | reserve | [watering-can](https://game-icons.net/1x1/delapouite/watering-can.html) | Delapouite | CC BY 3.0 |
| spool | tools | reserve | [sewing-string](https://game-icons.net/1x1/delapouite/sewing-string.html) | Delapouite | CC BY 3.0 |
| basket | tools | reserve | [basket](https://game-icons.net/1x1/delapouite/basket.html) | Delapouite | CC BY 3.0 |
| remedy | tools | reserve | [round-bottom-flask](https://game-icons.net/1x1/lorc/round-bottom-flask.html) | Lorc | CC BY 3.0 |
| bread | food | reserve | [sliced-bread](https://game-icons.net/1x1/lorc/sliced-bread.html) | Lorc | CC BY 3.0 |
| cheese | food | reserve | [cheese-wedge](https://game-icons.net/1x1/lorc/cheese-wedge.html) | Lorc | CC BY 3.0 |
| apple | food | reserve | [shiny-apple](https://game-icons.net/1x1/lorc/shiny-apple.html) | Lorc | CC BY 3.0 |
| pear | food | reserve | [pear](https://game-icons.net/1x1/delapouite/pear.html) | Delapouite | CC BY 3.0 |
| meat | food | reserve | [meat](https://game-icons.net/1x1/lorc/meat.html) | Lorc | CC BY 3.0 |
| fish | food | reserve | [flatfish](https://game-icons.net/1x1/delapouite/flatfish.html) | Delapouite | CC BY 3.0 |
| honey | food | reserve | [honeypot](https://game-icons.net/1x1/lorc/honeypot.html) | Lorc | CC BY 3.0 |
| ale | food | reserve | [beer-stein](https://game-icons.net/1x1/lorc/beer-stein.html) | Lorc | CC BY 3.0 |
| carrot | food | reserve | [carrot](https://game-icons.net/1x1/delapouite/carrot.html) | Delapouite | CC BY 3.0 |
| potato | food | reserve | [potato](https://game-icons.net/1x1/delapouite/potato.html) | Delapouite | CC BY 3.0 |
| cabbage | food | reserve | [cabbage](https://game-icons.net/1x1/delapouite/cabbage.html) | Delapouite | CC BY 3.0 |
| flour | food | reserve | [flour](https://game-icons.net/1x1/delapouite/flour.html) | Delapouite | CC BY 3.0 |
| butter | food | reserve | [butter](https://game-icons.net/1x1/delapouite/butter.html) | Delapouite | CC BY 3.0 |
| berries | food | reserve | [elderberry](https://game-icons.net/1x1/lorc/elderberry.html) | Lorc | CC BY 3.0 |
| mushroom | food | reserve | [mushroom-gills](https://game-icons.net/1x1/lorc/mushroom-gills.html) | Lorc | CC BY 3.0 |
| leaves | herbs | reserve | [three-leaves](https://game-icons.net/1x1/lorc/three-leaves.html) | Lorc | CC BY 3.0 |
| daisy | herbs | reserve | [daisy](https://game-icons.net/1x1/lorc/daisy.html) | Lorc | CC BY 3.0 |
| root | herbs | reserve | [root-tip](https://game-icons.net/1x1/lorc/root-tip.html) | Lorc | CC BY 3.0 |
| fern | herbs | reserve | [fern](https://game-icons.net/1x1/delapouite/fern.html) | Delapouite | CC BY 3.0 |
| clover | herbs | reserve | [clover](https://game-icons.net/1x1/lorc/clover.html) | Lorc | CC BY 3.0 |
| flax | herbs | reserve | [flax](https://game-icons.net/1x1/delapouite/flax.html) | Delapouite | CC BY 3.0 |
| seed | herbs | reserve | [plant-seed](https://game-icons.net/1x1/delapouite/plant-seed.html) | Delapouite | CC BY 3.0 |
| sprout | herbs | reserve | [sprout](https://game-icons.net/1x1/lorc/sprout.html) | Lorc | CC BY 3.0 |
| acorn | herbs | reserve | [acorn](https://game-icons.net/1x1/lorc/acorn.html) | Lorc | CC BY 3.0 |
| ore | materials | reserve | [ore](https://game-icons.net/1x1/faithtoken/ore.html) | Faithtoken | CC BY 3.0 |
| rock | materials | reserve | [rock](https://game-icons.net/1x1/lorc/rock.html) | Lorc | CC BY 3.0 |
| stone-block | materials | reserve | [stone-block](https://game-icons.net/1x1/lorc/stone-block.html) | Lorc | CC BY 3.0 |
| gold-nuggets | materials | reserve | [gold-nuggets](https://game-icons.net/1x1/delapouite/gold-nuggets.html) | Delapouite | CC BY 3.0 |
| ingot | materials | reserve | [metal-bar](https://game-icons.net/1x1/lorc/metal-bar.html) | Lorc | CC BY 3.0 |
| coal | materials | reserve | [coal-pile](https://game-icons.net/1x1/delapouite/coal-pile.html) | Delapouite | CC BY 3.0 |
| clay | materials | reserve | [clay-brick](https://game-icons.net/1x1/delapouite/clay-brick.html) | Delapouite | CC BY 3.0 |
| crystals | materials | reserve | [minerals](https://game-icons.net/1x1/faithtoken/minerals.html) | Faithtoken | CC BY 3.0 |
| log | materials | reserve | [log](https://game-icons.net/1x1/delapouite/log.html) | Delapouite | CC BY 3.0 |
| planks | materials | reserve | [planks](https://game-icons.net/1x1/delapouite/planks.html) | Delapouite | CC BY 3.0 |
| timber | materials | reserve | [wood-beam](https://game-icons.net/1x1/delapouite/wood-beam.html) | Delapouite | CC BY 3.0 |
| hide | materials | reserve | [animal-hide](https://game-icons.net/1x1/delapouite/animal-hide.html) | Delapouite | CC BY 3.0 |
| wool | materials | reserve | [wool](https://game-icons.net/1x1/delapouite/wool.html) | Delapouite | CC BY 3.0 |
| cloth | materials | reserve | [rolled-cloth](https://game-icons.net/1x1/delapouite/rolled-cloth.html) | Delapouite | CC BY 3.0 |
| feather | materials | reserve | [feather](https://game-icons.net/1x1/lorc/feather.html) | Lorc | CC BY 3.0 |
| shell | materials | reserve | [spiral-shell](https://game-icons.net/1x1/lorc/spiral-shell.html) | Lorc | CC BY 3.0 |
| pearl | materials | reserve | [oyster-pearl](https://game-icons.net/1x1/delapouite/oyster-pearl.html) | Delapouite | CC BY 3.0 |
| beeswax | materials | reserve | [honeycomb](https://game-icons.net/1x1/lorc/honeycomb.html) | Lorc | CC BY 3.0 |
| anchor | dock | reserve | [anchor](https://game-icons.net/1x1/lorc/anchor.html) | Lorc | CC BY 3.0 |
| barrel | dock | reserve | [barrel](https://game-icons.net/1x1/delapouite/barrel.html) | Delapouite | CC BY 3.0 |
| crate | dock | reserve | [wooden-crate](https://game-icons.net/1x1/delapouite/wooden-crate.html) | Delapouite | CC BY 3.0 |
| amphora | dock | reserve | [amphora](https://game-icons.net/1x1/delapouite/amphora.html) | Delapouite | CC BY 3.0 |
| smoked-fish | dock | reserve | [fish-smoking](https://game-icons.net/1x1/delapouite/fish-smoking.html) | Delapouite | CC BY 3.0 |
| sailboat | dock | reserve | [sailboat](https://game-icons.net/1x1/delapouite/sailboat.html) | Delapouite | CC BY 3.0 |
| rowboat | dock | reserve | [wood-canoe](https://game-icons.net/1x1/delapouite/wood-canoe.html) | Delapouite | CC BY 3.0 |
| pier | dock | reserve | [wooden-pier](https://game-icons.net/1x1/delapouite/wooden-pier.html) | Delapouite | CC BY 3.0 |
| lighthouse | dock | reserve | [lighthouse](https://game-icons.net/1x1/delapouite/lighthouse.html) | Delapouite | CC BY 3.0 |
| sheaf | farm | reserve | [grain-bundle](https://game-icons.net/1x1/delapouite/grain-bundle.html) | Delapouite | CC BY 3.0 |
| grain-sack | farm | reserve | [grain](https://game-icons.net/1x1/delapouite/grain.html) | Delapouite | CC BY 3.0 |
| eggs | farm | reserve | [nest-eggs](https://game-icons.net/1x1/delapouite/nest-eggs.html) | Delapouite | CC BY 3.0 |
| beehive | farm | reserve | [tree-beehive](https://game-icons.net/1x1/delapouite/tree-beehive.html) | Delapouite | CC BY 3.0 |
| scarecrow | farm | reserve | [scarecrow](https://game-icons.net/1x1/lorc/scarecrow.html) | Lorc | CC BY 3.0 |
| sheep | farm | reserve | [sheep](https://game-icons.net/1x1/delapouite/sheep.html) | Delapouite | CC BY 3.0 |
| cow | farm | reserve | [cow](https://game-icons.net/1x1/delapouite/cow.html) | Delapouite | CC BY 3.0 |
| hen | farm | reserve | [chicken](https://game-icons.net/1x1/delapouite/chicken.html) | Delapouite | CC BY 3.0 |
| goat | farm | reserve | [goat](https://game-icons.net/1x1/skoll/goat.html) | Skoll | CC BY 3.0 |
| pig | farm | reserve | [pig](https://game-icons.net/1x1/skoll/pig.html) | Skoll | CC BY 3.0 |
| wagon | farm | reserve | [old-wagon](https://game-icons.net/1x1/delapouite/old-wagon.html) | Delapouite | CC BY 3.0 |
| house | markers | home | [house](https://game-icons.net/1x1/delapouite/house.html) | Delapouite | CC BY 3.0 |
| village | markers | reserve | [village](https://game-icons.net/1x1/delapouite/village.html) | Delapouite | CC BY 3.0 |
| inn | markers | reserve | [tavern-sign](https://game-icons.net/1x1/delapouite/tavern-sign.html) | Delapouite | CC BY 3.0 |
| well | markers | reserve | [well](https://game-icons.net/1x1/delapouite/well.html) | Delapouite | CC BY 3.0 |
| bridge | markers | reserve | [stone-bridge](https://game-icons.net/1x1/delapouite/stone-bridge.html) | Delapouite | CC BY 3.0 |
| arch | markers | reserve | [bridge](https://game-icons.net/1x1/lorc/bridge.html) | Lorc | CC BY 3.0 |
| ruins | markers | reserve | [ancient-ruins](https://game-icons.net/1x1/delapouite/ancient-ruins.html) | Delapouite | CC BY 3.0 |
| watchtower | markers | reserve | [watchtower](https://game-icons.net/1x1/delapouite/watchtower.html) | Delapouite | CC BY 3.0 |
| barn | markers | reserve | [barn](https://game-icons.net/1x1/delapouite/barn.html) | Delapouite | CC BY 3.0 |
| windmill | markers | reserve | [windmill](https://game-icons.net/1x1/delapouite/windmill.html) | Delapouite | CC BY 3.0 |
| cave | markers | reserve | [cave-entrance](https://game-icons.net/1x1/delapouite/cave-entrance.html) | Delapouite | CC BY 3.0 |
| campfire | markers | reserve | [campfire](https://game-icons.net/1x1/lorc/campfire.html) | Lorc | CC BY 3.0 |
| forest | markers | reserve | [forest](https://game-icons.net/1x1/delapouite/forest.html) | Delapouite | CC BY 3.0 |
| pine | markers | reserve | [pine-tree](https://game-icons.net/1x1/lorc/pine-tree.html) | Lorc | CC BY 3.0 |
| orchard | markers | reserve | [fruit-tree](https://game-icons.net/1x1/delapouite/fruit-tree.html) | Delapouite | CC BY 3.0 |
| hills | markers | reserve | [hills](https://game-icons.net/1x1/delapouite/hills.html) | Delapouite | CC BY 3.0 |
| waterfall | markers | reserve | [waterfall](https://game-icons.net/1x1/delapouite/waterfall.html) | Delapouite | CC BY 3.0 |
| cairn | markers | reserve | [stone-stack](https://game-icons.net/1x1/delapouite/stone-stack.html) | Delapouite | CC BY 3.0 |
| signpost | markers | reserve | [direction-sign](https://game-icons.net/1x1/delapouite/direction-sign.html) | Delapouite | CC BY 3.0 |
| flag | markers | reserve | [flying-flag](https://game-icons.net/1x1/lorc/flying-flag.html) | Lorc | CC BY 3.0 |
| drying-frames | markers | reserve | [clothesline](https://game-icons.net/1x1/caro-asercion/clothesline.html) | Caro Asercion | CC BY 3.0 |

## Provenance · textures

All CC0 from [Poly Haven](https://polyhaven.com/license), 1K JPG maps only. Full URLs and SHA-256 hashes of every downloaded file are in [tools/textures_sources.json](../tools/textures_sources.json); the exact changes for each surface are in `textures.json`.

| Id | Tile | Maps | Source | Authors | Colour SHA-256 | Seam ratio (colour) |
| --- | --- | --- | --- | --- | --- | --- |
| meadow-grass | 2.51 m | color, normal | [Grass Ground](https://polyhaven.com/a/grass_ground) | Charlotte Baglioni | `a79cc5ed65af…` | 1.2 |
| worn-grass | 1.0 m | color, normal | [Grass Path 2](https://polyhaven.com/a/grass_path_2) | Rob Tuytel | `7f30b1637394…` | 1.16 |
| forest-floor | 2.0 m | color, normal | [Forest Ground 03](https://polyhaven.com/a/forrest_ground_03) | Rob Tuytel | `69c3ae8a40c7…` | 0.99 |
| mossy-stone | 3.0 m | color, normal | [Mossy Rock](https://polyhaven.com/a/mossy_rock) | Rob Tuytel | `4dbf37f1b046…` | 1.02 |
| dirt-path | 2.0 m | color, normal | [Rocky Trail 02](https://polyhaven.com/a/rocky_trail_02) | Amal Kumar | `0e4ecfdde26b…` | 0.92 |
| mud | 2.35 m | color, normal, roughness | [Mud Forest](https://polyhaven.com/a/mud_forest) | eye-candy.xyz | `6b874ef298dd…` | 1.14 |
| sand | 1.5 m | color, normal | [Sand 01](https://polyhaven.com/a/sand_01) | Rob Tuytel | `a73b90eaa6d6…` | 1.14 |
| shingle | 2.16 m | color, normal | [Ganges River Pebbles](https://polyhaven.com/a/ganges_river_pebbles) | Amal Kumar | `8a52d8712e8f…` | 1.05 |
| cobblestone | 1.0 m | color, normal, roughness | [Cobblestone Floor 01](https://polyhaven.com/a/cobblestone_floor_01) | Rob Tuytel | `7630d6a59501…` | 1.13 |
| flagstone | 1.8 m | color, normal, roughness | [Grey Stone Path](https://polyhaven.com/a/grey_stone_path) | Amal Kumar | `9b98572f768a…` | 0.91 |
| stone-wall | 2.0 m | color, normal | [Stone Wall](https://polyhaven.com/a/stone_wall) | Dario Barresi (Processing); Charlotte Baglioni (Photography) | `390969aead48…` | 0.88 |
| daub-plaster | 2.0 m | color, normal | [Clay Plaster](https://polyhaven.com/a/clay_plaster) | Amal Kumar | `82e43c68bdde…` | 0.88 |
| weathered-planks | 2.0 m | color, normal | [Old Planks 02](https://polyhaven.com/a/old_planks_02) | Rob Tuytel | `fda6019406a6…` | 1.19 |
| timber-beam | 0.5 m | color, normal | [Rough Wood](https://polyhaven.com/a/rough_wood) | Rob Tuytel | `abc46d8e3163…` | 1.04 |
| thatch | 0.54 m | color, normal | [Thatch Roof Angled](https://polyhaven.com/a/thatch_roof_angled) | Rob Tuytel (Processing); Dimitrios Savva (Photography) | `ad84b9bf0a82…` | 1.0 |
| slate-roof | 1.5 m | color, normal, roughness | [Grey Roof Tiles 02](https://polyhaven.com/a/grey_roof_tiles_02) | Rob Tuytel | `3f001b2f07b5…` | 1.48 |
| bark | 2.0 m | color, normal | [Pine Bark](https://polyhaven.com/a/pine_bark) | Dimitrios Savva | `89ddfbff0388…` | 1.03 |
| tilled-soil | 2.0 m | color, normal | [Farm Soil](https://polyhaven.com/a/farm_soil) | Amal Kumar | `bfa2850109d1…` | 0.99 |
| river-bed | 2.9 m | color, normal | [River Small Rocks](https://polyhaven.com/a/river_small_rocks) | Rob Tuytel (Photography, Processing); Rico Cilliers (Minor adjustment) | `adbcaae1f144…` | 1.11 |
