# Free third-party assets

Four libraries from a survey of free asset sources (17 December), merged into 0.40.1. Everything is CC0 except the interface icons, which are CC BY 3.0 and credited in [game/CREDITS.md](../game/CREDITS.md); that file also lists the CC0 sources as a courtesy and ships in every export preset. Each library records author, source, licence, hashes and changes beside its build script.

| Library | Where | Source and licence | In the running game? | Details |
| --- | --- | --- | --- | --- |
| Props, 36 | Workshop scenes in `game/props/{rocks,wood,plants,goods}/`, models in `game/art/props/` | Poly Haven, CC0 | Placeable in the world workshop like any prop; no tile uses them yet. Browse with `game/props/_shelf.tscn` and F6 | [props](props.md) |
| Sounds, 29 | `game/audio/` | OpenGameArt, CC0 | Yes. One node in `coast.tscn`, following the Reach's markers, water, ground and creature kinds. F8 mutes, F1 and F2 change volume | [sound](sound.md) |
| Fishing sounds, 10 | `game/audio/fishing/` | Original, made in code from noise and sine waves by `tools/fishing_sounds.py` (NumPy, ffmpeg). No recording used | Yes, while fishing and near somebody who is | [fishing](crafting/fishing.md) |
| Weather sounds, 19 | `game/audio/weather/` | Original, made in code from noise by `tools/weather_sounds.py` (NumPy, ffmpeg). No recording used | Yes, in rain, storms and thunder, walking in snow, and on a lake before it thaws | [sound](sound.md#what-you-should-hear) |
| Heartbeat, 2 | `game/audio/heart_*.ogg` | Original, made in code from sines by `tools/heart_sound.py` (NumPy, ffmpeg). No recording used | Yes, while a Healer gives their own Health, for them and for whoever has it | [sound](sound.md#what-you-should-hear) |
| Loons, a beaver's tail, a camp jay, 15 | `game/audio/weather/loon_*.ogg`, `slap_*.ogg`, `jay_*.ogg` | Original, made in code from sines and noise by `tools/lake_sounds.py` (NumPy, ffmpeg). No recording used | Yes, by the Upper Lakes | [bestiary](bestiary.md#the-upper-lakes) |
| Caribou, loon, beaver, otter, camp jay | `game/art/fauna/` | Original, modelled in code by `tools/fauna/lakes.py` | Yes, in the Upper Lakes | [bestiary](bestiary.md#the-upper-lakes) |
| A canoe, 9 with the river | `game/audio/canoe/` | Made by `tools/paddle_sounds.py` from the steps in puddles below, slowed and laid over each other (CC0 1.0). The bump is made from noise | Yes, solo, in the canoe to try | [how it works](technical-architecture.md#a-canoe-to-try) |
| Steps in puddles, 6 | `game/audio/weather/step_wet_*` | Cut by `tools/puddle_sounds.py` from [40 CC0 water / splash / slime SFX](https://opengameart.org/content/40-cc0-water-splash-slime-sfx), rubberduck, CC0 1.0 | Yes | [sound](sound.md#what-you-should-hear) |
| Felling sounds, 8 | `game/making/felling_*.ogg` | OpenGameArt, CC0: [tree chop fall thud](https://opengameart.org/content/tree-chop-fall-thud) by kheetor, [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx) by rubberduck. The creaks and leaves are original. Built by `tools/felling_sounds.py` | Yes, near somebody felling or splitting | [felling](crafting/felling.md) |
| Surfaces, 19 tileable | `game/art/textures/` | Poly Haven, CC0 | No. View with `game/art/textures/swatches.tscn` | [icons and textures](icons-and-textures.md) |
| Icons, 195 | `game/icons/` | game-icons.net, CC BY 3.0 (one CC0) | No. View with `game/icons/sheet.tscn` | [icons and textures](icons-and-textures.md) |

The forge's eight sounds in `game/making/forge/` are original, written by `tools/forge_sounds.py` ([the forge](crafting/forge.md#sounds-and-models)).

The lynx, gulon, beetle and newt (0.77) are original too, modelled and coloured in code by `tools/fauna/species.py` like the other animals. They use sounds the game already had, or none.

The school (0.125) is original: the schoolhouse, the bunkhouse and the reading stand are built in code (`game/world/pieces/`). The five pictures in its books, `game/art/books/`, were made by Google's Nano Banana from the project's own words and, for the manner of drawing, its own [painted map](art/concepts/maps/pebblewick.jpg), and finished by `tools/school/pictures.py` ([records](art/school/)). The two drawn figures in the manual are code.

The seventeen books of the Reach (2 January 2027) are original. Their words were written for this game with ChatGPT, and the twenty woodcuts in them, `game/art/books/`, made with OpenAI's image generation from the project's own descriptions, both at the creator's request. How they lie in the world is built in code ([left_book.gd](../game/world/pieces/left_book.gd)). They are the project's to use and pass on.

**The books' letters are the one exception to the rule below.** [Alegreya](https://github.com/huertatipografica/Alegreya), by Juan Pablo del Peral for Huerta Tipográfica, is under the SIL Open Font License 1.1 and not CC0 or CC BY. It may be used, changed and passed on with a game, sold or not; the font itself has to stay under that licence and keep [its text](../game/art/books/OFL.txt) beside it. [The creator allowed it](decisions.md#2-january--a-school-by-the-pier) on 2 January 2027. That text stands at the end of [CREDITS.md](../game/CREDITS.md), which is in every download and can be read under Credits before signing in, so every copy has it.

The plain shirt (2 January 2027) is original: shaped in code by `tools/looks/wear_laced.py`, and painted from [one sheet](art/concepts/equipment/laced_shirt.jpg) that Google's Nano Banana made from the project's own Human man and words, with no other picture ([record](art/concepts/equipment/laced_shirt.json)). It is the project's to use and pass on, like the other garments.

The ship, everything aboard it, the dagger and the hooded traveller (0.58) are original. The ship is built in code by `game/voyage/ship.gd` from props and textures the project already had, the hooded traveller by `tools/cloaked.py`, which also makes the game master (0.111, original too, with no pictures from anywhere else), and the sleep picture `game/art/landfall.jpg` was painted by Google's Nano Banana from the project's own pictures and words, and finished by `tools/landfall.py` ([record](art/passage/landfall/README.md)).

**Code, not an asset:** the server's optional library for big battles is built with [godot-rust](https://github.com/godot-rust/gdext) 0.5.6 (MPL 2.0, unchanged). None of it is in the repository. Cargo fetches it when somebody builds, and [the notices](../native/NOTICES.txt) go with the server package.

**Rules followed.** Only CC0 and CC BY are accepted, with the one font above, because the repository is public and every file is redistributed as-is ([decision](decisions.md#third-party-assets-cc0-or-cc-by-only)). No share-alike, non-commercial or custom-licence assets. Downloaded originals stay outside Git; each library rebuilds from pinned, hash-checked sources.

| Library | Build | Sources and record |
| --- | --- | --- |
| Props | `tools/props.py` (Blender's `bpy`), then `tools/props.py workshop` | `tools/props_sources.json`; check with `tools/props_check.py` |
| Sounds | `tools/sounds.py` (ffmpeg, NumPy, SciPy) | `tools/sounds_sources.json`, `game/audio/sounds.json`; wiring checked by `game/audio/trace.gd` |
| Surfaces | `tools/textures.py` | `tools/textures_sources.json`, `game/art/textures/textures.json` |
| Icons | `tools/icons.py` | `game/icons/icons.json` |

**Not adopted.** A trial of the Quaternius Universal Animation Library (CC0) is on branch `claude/animation-trial`. It recommends using library motion only for clips the game lacks.

**Verified on Linux only.** No asset has been seen or heard on the Mac. The sound mix has not been heard by anyone.
