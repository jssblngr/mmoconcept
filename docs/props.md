# Prop shelf

A library of 36 third-party props and nature pieces, all CC0, ready to drag into map tiles in the Godot editor. Nothing in the game uses them yet. The world workshop (roadmap 0.38b) is meant to consume them, and the manifest format below is a proposal for it.

![Contact sheet: every prop from the play camera's 34-degree angle](art/props/contact-sheet.jpg)

Status: **prototype library, not yet reviewed on the Mac.** It is purely additive. No existing file changed, and no game scene refers to the shelf.

## What is on the shelf

| Group | Folder | Props |
|---|---|---|
| Rocks | `game/props/forest/` | mossy_rock_a–e, mossy_slab, boulder, rock_face_a, rock_face_b |
| Wood | `game/props/forest/` | stump_a, stump_b, log_thin, log_fallen, branches |
| Plants | `game/props/plants/` | fern_a, fern_b, fern_c, grass_clump_a, shrub_a, shrub_b, seed_spikes, dandelions, celandine |
| Coast | `game/props/coast/` | coast_rock, shore_rocks_a, shore_rocks_b |
| Dock | `game/props/dock/` | wine_barrel, barrel_a, barrel_b, crate_a, crate_b, bucket_a, bucket_b, basket_lidded, lantern, chest |

Each prop is one GLB plus one base-colour texture beside it (`<name>_base.webp`). Units are metres at real-world scale, +Y is up, and the origin sits at ground level in the centre of the prop's bounding box. Every prop has exactly one material: roughness 1, no metal and no normal map. Plants are double-sided.

**Viewing.** Open `game/props/shelf.tscn` in the editor, or open it and press F6. The props stand in labelled rows on a neutral ground under the game's own light (`daylight.gd`), with a traveller for scale. Below them sits a row of existing game art for comparison. Footprints show as discs: orange blocks movement, blue is walk-through. Controls when running: WASD or the arrow keys pan, the mouse wheel zooms, Q and E turn the view, Tab switches between the play camera and a low side view, F toggles the footprints and Home resets the view.

**Placing.** Drag a `.glb` from the FileSystem dock into a scene. Rotate freely about Y. Do not scale it, or the manifest footprint stops matching. Rocks and stumps have a short skirt below the origin, so they can sit slightly into uneven ground without showing a gap.

## How it looks at play zoom

The props were placed beside the traveller in the real Clearing and captured with the game's camera, using `game/props/capture.gd`, which only adds props to a running copy of the world.

| | |
|---|---|
| ![Forest edge, zoom 15](art/props/world-forest.jpg) | ![Rocks and wood, zoom 22](art/props/world-rocks.jpg) |
| Forest edge, zoom 15 | Rocks and wood, zoom 22 |
| ![Plants at the closest zoom, 9](art/props/world-plants.jpg) | ![Dock goods on the common, zoom 14](art/props/world-dock.jpg) |
| Plants at the closest zoom, 9 | Dock goods on the common, zoom 14 |
| ![Coast pieces at the western shore, zoom 22](art/props/world-coast.jpg) | ![The shelf viewer](art/props/shelf.jpg) |
| Coast pieces at the western shore, zoom 22 | The shelf viewer |

**Compared with the [Clearing study](art/clearing.png) and the current game.** The rocks and rock faces carry their silhouettes well and sit in the warm grey of the study, slightly paler and less mossy than the game's own olive-washed stones. The barrels, crates, buckets, chest and lantern fit the common surprisingly well, though they are more realistic than the hand-built houses. Coast pieces read as rock clusters at the waterline, greyer than the game's mossy shoreline boulders.

**Weakest pieces, honestly:**
- **Barely visible at play zoom:** grass_clump_a, dandelions, celandine and seed_spikes. These plants are true to scale (15–50 cm) and disappear among the game's larger stylised grass sprays. They cost little and may suit a forest floor without sprays.
- **Spindly:** shrub_a and shrub_b read as twiggy weeds rather than bushes.
- **Busy surface:** the boulder keeps a pitted, noisy texture.
- **Pale:** log_thin and the coast pieces are paler than their surroundings.

Ferns read as dark clumps, and stumps and logs hold their shape.

## Rejected, and why

**Built, reviewed, then left out:**
- **fir_sapling_a, fir_sapling_b, pine_sapling.** Each is about 18,000 modelled needle sprigs. Keeping 10–12% of the sprigs and enlarging them brought them to budget, but at play zoom they read as bare sticks.
- **periwinkle.** The scanned leaves are yellowed, and after regrading they read as dead.
- **stone_small** (Rock 07). Rusty red and only 30 cm.
- **root_plate, roots_spread, pine_roots.** These scans are mostly soil. Even after trimming the soil plate, they read as pale discs on the meadow.
- **shore_rockbed.** An 11 m flat slab that reads as paving.
- **sand_rocks.** Once its sand plate is trimmed, only scattered pebbles remain, which is 6,000 triangles of nothing.
- **basket_tray.** The weave collapses at budget.
- **nettles, grass_clump_b.** Invisible even at the closest zoom.

**Not built:**
- **Full trees** (Fir Tree 01, Pine Tree 01 and the medium saplings). They are 7.8 to 17.4 million triangles and 0.27 to 1 GB even at 1k, and their needle geometry cannot be made cheap by decimation. No full trees are shipped.
- **Wrong era or wrong place.** Barrel 01 to 03 are metal and plastic drums, and Lantern 01 is a brass hurricane lantern. The Namaqualand, moon and tropical sets are out, as is Tree Small 02, an African Burkea africana.
- **Too small or redundant.** Moss 01 (3 cm tufts), Grass Bermuda, Shrub 01, Shrub 04, Shrub Sorrel, Weed Plant 02, Single Root and the other dry branches. Stone 01 is a 15 cm reddish quartz.

## Rebuilding

The pipeline is [tools/props.py](../tools/props.py), driven by the pinned list [tools/props_sources.json](../tools/props_sources.json). For each Poly Haven asset the list records the download URLs of the 1k glTF variant, the size and SHA-256 of every file, the authors and the licence. For each prop it records the asset, the pieces kept or the patch layout, the triangle target, the texture size, the palette preset and the trims. Downloads go to a cache outside the repository (`PROPS_CACHE`, default `~/.cache/mmoconcept-props`, about 340 MB) and are verified against the pinned hash before use. No source archive, scan or cache enters Git.

```
python3 tools/props.py fetch                      # download and verify every pinned file
blender -b --factory-startup -P tools/props.py -- build            # all props
blender -b --factory-startup -P tools/props.py -- build fern_a     # some props
python3 tools/props.py pin <polyhaven id> ...     # record a new asset (then add a prop entry by hand)
python3 tools/props_check.py                      # check the shelf, standard library only
```

`build` also runs with the PyPI `bpy` module in place of Blender (`pip install "bpy>=4.3,<4.6"` under Python 3.11). It was tested with bpy 4.5.18 LTS, NumPy 2 and Godot 4.7.2. The whole shelf rebuilds in about 2½ minutes on 4 Linux cores; the 1–1.3 million triangle coast scans take 20–40 s each. Two consecutive rebuilds reproduced every GLB and texture byte-for-byte. After a rebuild, open the project in Godot (or run `godot --headless --path game --import`) and commit the `.glb`, `.webp`, `.import` and `props.json` changes together.

**What the build does to each scan:**
1. **Select and arrange.** It keeps the chosen pieces of a set, or arranges several small plants into one patch at true scale.
2. **Recentre.** It puts the ground at the origin and removes geometry more than 5 cm below ground. For coast pieces it also cuts away the flat plate of scanned soil and sinks what remains.
3. **Decimate.** It welds the seam-split glTF vertices and decimates to the triangle target.
4. **Solid props** (rocks, wood, coast, dock): it orients each face against the nearest face of the full scan, smooths the reduced mesh twice with a volume-preserving pass, re-unwraps it, and bakes the scan's base colour onto it in Cycles. Where the scan has an ambient-occlusion map, that is folded in first.
5. **Plants.** These keep their source UVs. The scan's base colour is reduced to 512 px with its ambient occlusion folded in.
6. **Regrade.** Every texture is softened, its fine detail is damped, its luminance is normalised and pushed through a small palette ramp, and part of the original colour is mixed back. The ramps were sampled from the Clearing study (warm slate, olive moss, sunlit gold, warm timber) and pitched so a sunlit face lands near the meadow's brightness under `daylight.gd`. There are separate presets for rock, coast, deadwood, foliage and goods.
7. **Export.** The result is written as a GLB with the WebP texture left beside it, not embedded. Godot extracts embedded images into separate files on import, which would store every texture twice and leave untracked files after the first import on the Mac.

**Normal maps were tried and dropped.** Baked from the scans, they deepened every pit into dark streaks under the game's strong sun and weak blue fill, and at play zoom (about 33 px per metre) their detail does not register. Crevice shading now comes from the baked ambient occlusion. A future prop can still ask for one with `"normal": 512`.

## Budgets

| Budget | Limit | Actual |
|---|---|---|
| Textures | 512 or 1024 px, base colour only | 256 px for 5 small pieces (buckets, lidded basket, lantern, branches), 512 px for 26, 1024 px for 5 large rocks and coast pieces |
| Triangles, props under 2.5 m | about 300–3,000 (check: ≤ 3,500) | 784–3,000 |
| Triangles, large rock faces and coast pieces | up to about 8,000 | 4,500–8,000 |
| Materials | 1 per prop | 1 |
| `game/props/` on disk | under 25 MB | **4.2 MB** (4,204,564 bytes including `.import`, scripts and manifest; 4,072,922 bytes of GLB and WebP) |

Godot imports the WebP textures VRAM-compressed with mipmaps. A 512 px texture is about 170 KB in video memory, so all 36 props together need well under 10 MB.

## Manifest format (proposal for 0.38b)

`game/props/props.json` has `"format": "prop-shelf/1"` and a `props` array. Each entry holds:

| Field | Meaning |
|---|---|
| `id` | Unique name, also the file name |
| `path` | `res://props/<category>/<id>.glb` |
| `category` | Folder: `forest`, `plants`, `coast` or `dock` |
| `group` | Shelf row: `rocks`, `wood`, `plants`, `coast` or `dock` |
| `label` | Human-readable name |
| `footprint` | One or more circles `{x, z, r}` in metres, in the prop's local Godot space (x right, z toward the default viewer), measured from the vertices in the bottom 30% of the mesh (at most 45 cm) and ignoring the outermost 8% (2% for walk-through props). Long props get a chain of circles. Rotate the circles with the prop. |
| `walk_through` | `true` for ground cover that players may walk through: plants, branches |
| `height`, `size` | Height and the `[x, height, z]` extent in metres |
| `triangles` | Triangle count of the GLB |
| `texture` | `{"base": 512}`, plus `"normal"` if a prop ever gets one |
| `textures`, `bytes` | Texture files beside the GLB, and the total bytes on disk |
| `source`, `source_asset`, `authors`, `licence` | Provenance: Poly Haven page, asset id, authors as listed on the page, `"CC0 1.0"` |
| `modifications` | Every change made, in words |

The footprint is a gameplay proposal, not a collision mesh. A server can test movement against circles cheaply and deterministically. The creator or the workshop can still shrink a circle where a player should brush past an edge.

## Provenance

All sources are from [Poly Haven](https://polyhaven.com), whose assets are released under CC0 1.0 ([licence page](https://polyhaven.com/license)): public domain, free for commercial use and redistribution in source and builds, with no credit required. Crediting the authors is still good manners. Poly Haven publishes every asset under that licence. The name and authors of each asset were recorded from the Poly Haven API when it was pinned. No source outside Poly Haven was used. The changes below are summarised from `modifications` in the manifest.

| Prop | Size x × z × height (m) | Tris | Base colour | Footprint | Source | Authors | Licence | Changes |
|---|---|---|---|---|---|---|---|---|
| `mossy_rock_a` | 2.12 × 3.35 × 0.82 | 2,400 | 512 px | r 1.06; r 1.03 | [Rock Moss Set 01](https://polyhaven.com/a/rock_moss_set_01) | Kless Gyzen | CC0 1.0 | kept rock_moss_set_01_rock01; removed geometry more than 0.05 m below ground; 11,000 to 2,400 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 512 px; softened detail and regraded toward the 'rock' palette |
| `mossy_rock_b` | 2.1 × 1.94 × 1.04 | 2,399 | 512 px | r 1.13 | [Rock Moss Set 01](https://polyhaven.com/a/rock_moss_set_01) | Kless Gyzen | CC0 1.0 | kept rock_moss_set_01_rock04; removed geometry more than 0.05 m below ground; 10,589 to 2,399 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 512 px; softened detail and regraded toward the 'rock' palette |
| `mossy_rock_c` | 1.82 × 2.98 × 0.62 | 2,399 | 512 px | r 0.83; r 0.96 | [Rock Moss Set 01](https://polyhaven.com/a/rock_moss_set_01) | Kless Gyzen | CC0 1.0 | kept rock_moss_set_01_rock05; removed geometry more than 0.05 m below ground; 16,548 to 2,399 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 512 px; softened detail and regraded toward the 'rock' palette |
| `mossy_rock_d` | 1.85 × 1.48 × 1.02 | 1,999 | 512 px | r 0.81 | [Rock Moss Set 02](https://polyhaven.com/a/rock_moss_set_02) | Kless Gyzen | CC0 1.0 | kept rock_moss_set_02_rock11; removed geometry more than 0.05 m below ground; 8,000 to 1,999 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 512 px; softened detail and regraded toward the 'rock' palette |
| `mossy_rock_e` | 1.26 × 1.02 × 0.51 | 1,600 | 512 px | r 0.38; r 0.45 | [Rock Moss Set 02](https://polyhaven.com/a/rock_moss_set_02) | Kless Gyzen | CC0 1.0 | kept rock_moss_set_02_rock08; removed geometry more than 0.05 m below ground; 8,000 to 1,600 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 512 px; softened detail and regraded toward the 'rock' palette |
| `mossy_slab` | 2.24 × 1.59 × 0.74 | 2,000 | 512 px | r 0.9 | [Rock Moss Set 02](https://polyhaven.com/a/rock_moss_set_02) | Kless Gyzen | CC0 1.0 | kept rock_moss_set_02_rock10; removed geometry more than 0.05 m below ground; 8,000 to 2,000 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 512 px; softened detail and regraded toward the 'rock' palette |
| `boulder` | 1.28 × 1.83 × 1.0 | 2,800 | 512 px | 3 circles | [Boulder 01](https://polyhaven.com/a/boulder_01) | Rico Cilliers | CC0 1.0 | removed geometry more than 0.05 m below ground; 66,122 to 2,800 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 512 px; softened detail and regraded toward the 'rock' palette |
| `rock_face_a` | 4.96 × 3.83 × 3.57 | 6,499 | 1024 px | 5 circles | [Rock Face 01](https://polyhaven.com/a/rock_face_01) | Dario Barresi | CC0 1.0 | removed geometry more than 0.05 m below ground; 20,174 to 6,499 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 1024 px; softened detail and regraded toward the 'rock' palette |
| `rock_face_b` | 2.72 × 2.14 × 2.49 | 4,500 | 1024 px | 4 circles | [Rock Face 02](https://polyhaven.com/a/rock_face_02) | Dario Barresi, Rico Cilliers | CC0 1.0 | removed geometry more than 0.05 m below ground; 29,566 to 4,500 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 1024 px; softened detail and regraded toward the 'rock' palette |
| `stump_a` | 1.2 × 1.31 × 0.38 | 2,500 | 512 px | r 0.66 | [Tree Stump 01](https://polyhaven.com/a/tree_stump_01) | Rob Tuytel | CC0 1.0 | removed geometry more than 0.05 m below ground; 41,046 to 2,500 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 512 px; softened detail and regraded toward the 'deadwood' palette |
| `stump_b` | 1.24 × 1.15 × 0.29 | 2,500 | 512 px | r 0.57 | [Tree Stump 02](https://polyhaven.com/a/tree_stump_02) | Rob Tuytel | CC0 1.0 | removed geometry more than 0.05 m below ground; 62,345 to 2,500 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 512 px; softened detail and regraded toward the 'deadwood' palette |
| `log_thin` | 3.64 × 0.32 × 0.33 | 1,500 | 512 px | 5 circles | [Dead Tree Trunk](https://polyhaven.com/a/dead_tree_trunk) | Rob Tuytel | CC0 1.0 | removed geometry more than 0.05 m below ground; 101,802 to 1,500 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 512 px; softened detail and regraded toward the 'deadwood' palette |
| `log_fallen` | 4.18 × 1.04 × 0.75 | 2,999 | 512 px | 3 circles | [Dead Tree Trunk 02](https://polyhaven.com/a/dead_tree_trunk_02) | Jenelle van Heerden, Rico Cilliers | CC0 1.0 | removed geometry more than 0.05 m below ground; 83,128 to 2,999 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 512 px; softened detail and regraded toward the 'deadwood' palette |
| `branches` | 0.49 × 1.96 × 0.52 | 899 | 256 px | 3 circles, walk-through | [Dry Branches Medium 01](https://polyhaven.com/a/dry_branches_medium_01) | Rico Cilliers | CC0 1.0 | kept dry_branches_medium_01_a; removed geometry more than 0.05 m below ground; 5,933 to 899 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 256 px; softened detail and regraded toward the 'deadwood' palette |
| `fern_a` | 0.99 × 0.89 × 0.43 | 1,800 | 512 px | r 0.46, walk-through | [Fern 02](https://polyhaven.com/a/fern_02) | Rob Tuytel, Rico Cilliers | CC0 1.0 | kept fern_02_b; 2,384 to 1,800 tris; kept the source UVs; base colour reduced to 512 px; softened detail and regraded toward the 'foliage' palette |
| `fern_b` | 0.88 × 0.76 × 0.35 | 1,800 | 512 px | r 0.42, walk-through | [Fern 02](https://polyhaven.com/a/fern_02) | Rob Tuytel, Rico Cilliers | CC0 1.0 | kept fern_02_c; 2,248 to 1,800 tris; kept the source UVs; base colour reduced to 512 px; softened detail and regraded toward the 'foliage' palette |
| `fern_c` | 0.55 × 0.61 × 0.29 | 784 | 512 px | r 0.14; r 0.22, walk-through | [Fern 02](https://polyhaven.com/a/fern_02) | Rob Tuytel, Rico Cilliers | CC0 1.0 | kept fern_02_a; 784 to 784 tris; kept the source UVs; base colour reduced to 512 px; softened detail and regraded toward the 'foliage' palette |
| `grass_clump_a` | 0.88 × 0.97 × 0.32 | 2,999 | 512 px | r 0.41, walk-through | [Grass Medium 01](https://polyhaven.com/a/grass_medium_01) | Rob Tuytel, Rico Cilliers | CC0 1.0 | arranged 11 pieces of the set into one patch; 33,991 to 2,999 tris; kept the source UVs; base colour reduced to 512 px; softened detail and regraded toward the 'foliage' palette |
| `shrub_a` | 1.11 × 1.28 × 1.5 | 3,000 | 512 px | 3 circles | [Shrub 02](https://polyhaven.com/a/shrub_02) | Rico Cilliers | CC0 1.0 | kept shrub_02_b; 5,242 to 3,000 tris; kept the source UVs; base colour reduced to 512 px; softened detail and regraded toward the 'foliage' palette |
| `shrub_b` | 1.08 × 1.1 × 1.2 | 3,000 | 512 px | r 0.35 | [Shrub 02](https://polyhaven.com/a/shrub_02) | Rico Cilliers | CC0 1.0 | kept shrub_02_d; 5,188 to 3,000 tris; kept the source UVs; base colour reduced to 512 px; softened detail and regraded toward the 'foliage' palette |
| `seed_spikes` | 0.45 × 0.4 × 0.4 | 1,999 | 512 px | r 0.24, walk-through | [Shrub 03](https://polyhaven.com/a/shrub_03) | Rico Cilliers | CC0 1.0 | arranged 4 pieces of the set into one patch; 8,287 to 1,999 tris; kept the source UVs; base colour reduced to 512 px; softened detail and regraded toward the 'foliage' palette |
| `dandelions` | 0.64 × 0.5 × 0.16 | 2,500 | 512 px | r 0.32, walk-through | [Dandelion 01](https://polyhaven.com/a/dandelion_01) | Rob Tuytel, Rico Cilliers | CC0 1.0 | arranged 5 pieces of the set into one patch; 54,764 to 2,500 tris; kept the source UVs; base colour reduced to 512 px; softened detail and regraded toward the 'foliage' palette |
| `celandine` | 0.82 × 0.77 × 0.19 | 2,500 | 512 px | r 0.33, walk-through | [Celandine 01](https://polyhaven.com/a/celandine_01) | Rob Tuytel, Rico Cilliers | CC0 1.0 | arranged 5 pieces of the set into one patch; 8,966 to 2,500 tris; kept the source UVs; base colour reduced to 512 px; softened detail and regraded toward the 'foliage' palette |
| `coast_rock` | 3.55 × 3.55 × 0.94 | 6,000 | 1024 px | r 1.52 | [Coast Rocks 05](https://polyhaven.com/a/coast_rocks_05) | Rob Tuytel | CC0 1.0 | removed geometry more than 0.05 m below ground; cut away the scanned soil plate below 0.1 m and sank the rest to the ground; 771,724 to 6,000 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 1024 px; softened detail and regraded toward the 'coast' palette |
| `shore_rocks_a` | 3.38 × 10.33 × 0.92 | 8,000 | 1024 px | 5 circles | [Coast Land Rocks 02](https://polyhaven.com/a/coast_land_rocks_02) | Rob Tuytel, Rico Cilliers | CC0 1.0 | removed geometry more than 0.05 m below ground; cut away the scanned soil plate below 0.3 m and sank the rest to the ground; 1,291,146 to 8,000 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 1024 px; softened detail and regraded toward the 'coast' palette |
| `shore_rocks_b` | 9.0 × 5.68 × 1.04 | 8,000 | 1024 px | r 2.52; r 2.72 | [Coast Land Rocks 03](https://polyhaven.com/a/coast_land_rocks_03) | Rob Tuytel, Rico Cilliers | CC0 1.0 | removed geometry more than 0.05 m below ground; cut away the scanned soil plate below 0.3 m and sank the rest to the ground; 1,096,655 to 8,000 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 1024 px; softened detail and regraded toward the 'coast' palette |
| `wine_barrel` | 0.76 × 0.77 × 0.88 | 1,200 | 512 px | r 0.33 | [Wine Barrel 01](https://polyhaven.com/a/wine_barrel_01) | James Ray Cock | CC0 1.0 | 10,820 to 1,200 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 512 px; softened detail and regraded toward the 'goods' palette |
| `barrel_a` | 0.76 × 0.76 × 0.91 | 1,400 | 512 px | r 0.34 | [Wooden Barrels 01](https://polyhaven.com/a/wooden_barrels_01) | James Ray Cock | CC0 1.0 | kept wooden_barrels_01_barrel01; 11,184 to 1,400 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 512 px; softened detail and regraded toward the 'goods' palette |
| `barrel_b` | 0.76 × 0.76 × 0.92 | 1,400 | 512 px | r 0.36 | [Wooden Barrels 01](https://polyhaven.com/a/wooden_barrels_01) | James Ray Cock | CC0 1.0 | kept wooden_barrels_01_barrel02; 11,278 to 1,400 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 512 px; softened detail and regraded toward the 'goods' palette |
| `crate_a` | 0.86 × 0.43 × 0.37 | 1,200 | 512 px | r 0.2; r 0.2 | [Wooden Crate 01](https://polyhaven.com/a/wooden_crate_01) | James Ray Cock | CC0 1.0 | 6,576 to 1,200 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 512 px; softened detail and regraded toward the 'goods' palette |
| `crate_b` | 0.53 × 1.15 × 0.47 | 1,200 | 512 px | r 0.3; r 0.29 | [Wooden Crate 02](https://polyhaven.com/a/wooden_crate_02) | James Ray Cock, Jurita Burger | CC0 1.0 | 5,176 to 1,200 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 512 px; softened detail and regraded toward the 'goods' palette |
| `bucket_a` | 0.37 × 0.34 × 0.54 | 900 | 256 px | r 0.16 | [Wooden Bucket 01](https://polyhaven.com/a/wooden_bucket_01) | James Ray Cock | CC0 1.0 | 5,116 to 900 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 256 px; softened detail and regraded toward the 'goods' palette |
| `bucket_b` | 0.62 × 0.63 × 0.36 | 899 | 256 px | r 0.25 | [Wooden Bucket 02](https://polyhaven.com/a/wooden_bucket_02) | James Ray Cock | CC0 1.0 | 7,252 to 899 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 256 px; softened detail and regraded toward the 'goods' palette |
| `basket_lidded` | 0.29 × 0.22 × 0.17 | 1,000 | 256 px | r 0.08; r 0.09 | [Wicker Basket 02](https://polyhaven.com/a/wicker_basket_02) | Kuutti Siitonen | CC0 1.0 | 17,850 to 1,000 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 256 px; softened detail and regraded toward the 'goods' palette |
| `lantern` | 0.25 × 0.26 × 0.59 | 1,200 | 256 px | r 0.13 | [Wooden Lantern 01](https://polyhaven.com/a/wooden_lantern_01) | James Ray Cock | CC0 1.0 | 8,321 to 1,200 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 256 px; softened detail and regraded toward the 'goods' palette |
| `chest` | 0.94 × 0.51 × 0.61 | 2,496 | 512 px | r 0.32; r 0.32 | [Treasure Chest](https://polyhaven.com/a/treasure_chest) | Rico Cilliers | CC0 1.0 | 103,330 to 2,499 tris; filled unbaked texels and the gaps between UV islands from their neighbours; smoothed the reduced mesh (2 volume-preserving passes); re-unwrapped and baked base colour from the full scan at 512 px; softened detail and regraded toward the 'goods' palette |

## What was verified, and what still needs the Mac

**Verified on Linux** (Blender 4.5.18 via PyPI bpy; Godot 4.7.2 official Linux build; renders through Xvfb on Mesa llvmpipe with the Compatibility renderer the project uses):
- Every pinned download matched its SHA-256 (`tools/props.py fetch`).
- A full rebuild reproduced every GLB and texture byte-for-byte.
- `godot --headless --path game --import` reported no errors or warnings, and changed no existing file.
- `shelf.tscn` loads headless and instances all 36 props, the reference row and the labels.
- `python3 tools/props_check.py` passed: every manifest entry has its files and `.import`, every GLB and texture is in the manifest, there is one material per GLB, triangle counts match the files and budgets hold, textures are power-of-two and at most 1024 px, footprints are plausible, provenance is complete, `props.json` matches `props_sources.json`, and no game scene refers to the shelf. A deliberately corrupted manifest made it fail as expected.
- The captures on this page come from real Godot renders with the game's light and camera.

The seven gameplay suites and `tools/life.sh` were not run, because no gameplay file changed.

**Needs the Mac:**
- Open the project, then confirm that GitHub Desktop shows no new or changed files afterwards. The `.import` files committed here were generated on Linux; Godot on the M1 may pick ASTC compression and rewrite them.
- Open `shelf.tscn` in the editor and press F6. Check the editor viewport (the shelf script is a `@tool` script), the frame rate with all props on screen, and whether the camera controls feel right.
- Judge colour and scale at play zoom on the real display, especially the paler coast pieces and the small plants listed under weakest.
- Drag a few props into a test scene to see how dragging and rotation feel.
