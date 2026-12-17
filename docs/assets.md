# Free third-party assets

Added on 17 December from a survey of free asset sources. Everything here is CC0 except the interface icons, which are CC BY 3.0 and credited in [game/CREDITS.md](../game/CREDITS.md). That file is included in every export preset. Each library records author, source, licence and changes in its own manifest.

| Library | Where | Source and licence | In the running game? | Details |
| --- | --- | --- | --- | --- |
| Prop shelf, 36 props | `game/props/` | Poly Haven, CC0 | No. A library for the world workshop (0.38b). View with `game/props/shelf.tscn` and F6. | [props](props.md) |
| Surfaces, 19 tileable | `game/art/textures/` | Poly Haven, CC0 | No. View with `game/art/textures/swatches.tscn`. | [icons and textures](icons-and-textures.md) |
| Icons, 195 | `game/icons/` | game-icons.net, CC BY 3.0 (one CC0) | No. View with `game/icons/sheet.tscn`. | [icons and textures](icons-and-textures.md) |
| Sounds, 26 | `game/audio/` | OpenGameArt, CC0 | Yes. One node in `coast.tscn`. F8 mutes, F9 and F10 change volume. | [sound](sound.md) |

**Rules followed.** Only CC0 and CC BY were accepted, because the repository is public and every file is redistributed as-is. No share-alike, non-commercial or custom-licence assets. Downloaded originals stay outside Git; each library rebuilds from pinned, hash-checked sources.

**Not adopted.** A trial of the Quaternius Universal Animation Library (CC0) is on branch `claude/animation-trial`. It recommends using library motion only for clips the game lacks.

**Verified on Linux only.** No asset has been seen or heard on the Mac. The sound mix has not been heard by anyone.
