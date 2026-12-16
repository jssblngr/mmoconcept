# Characters · humans, elves and dwarves

## 0.37 · Dwarves

![Male and female dwarf in Fern and Vesper](art/characters/dwarves.jpg)

[Four bodies in flax](art/characters/dwarf-line.jpg) · [Faces](art/characters/dwarf-faces.jpg) · [Rear view](art/characters/dwarf-back.jpg) · [Hoods](art/characters/dwarf-hoods.jpg) · [Six clips slowed for review](art/characters/dwarves.mp4)

In solo play, **F7** cycles human → elf → male dwarf → female dwarf → human. The satchel mirror follows the choice. Start directly with `-- --dwarf_m` or `-- --dwarf_f`. As with the elf, the choice lasts for the solo session. It stays out of saves and network messages.

The dwarves stand about 1.39 m tall including hair. Both have broader shoulders, short legs, full-size feet and round ears. He has a copper beard with two bound plaits and a swept moustache. She has temple braids and a coiled knot held by a brass pin. The hood replaces scalp hair, leaving the beard. A wide leather belt with a diamond buckle and studs ties the two outfits together.

**Building a second rig.** [makehuman.py](../tools/makehuman.py) uses the same verified CC0 inputs with two additional physique and face recipes. The generator first tailors the garments around each body at the original working height. [dwarves.py](../tools/dwarves.py) maps the joints and dressed vertices together, shortening the shins and thighs more than the torso while preserving the face. The hand prop moves rigidly. Shirt sleeves are selected by arm weights below the waist. The skirt panels move with the thighs below the belt. The back of the mantle has extra clearance for the buckle band.

The two rigs have the same 16 bone names and hierarchy. The dwarf pair shares six clips baked against its own joint positions in dwarf_m.glb. The female GLB holds her fitted pieces and inverse binds. Switching rigs replaces the rest transforms and animation library together, retaining the outfit node, attachments and animation graph. The walk and run cycles cover 1.04 and 2.32 metres. The animation solver softens the landing and lifts the toes early, and the driver advances phase by distance. Movement and combat rules stay the same.

**Rebuild just this pair** with Blender 4.3.2 and NumPy from the repository root.

```sh
python3 tools/makehuman.py /tmp/makehuman
blender -b --factory-startup --python-exit-code 1 -P tools/characters.py -- /tmp/makehuman game/art/character --dwarves
godot --headless --path game --import
godot --headless --path game -s tests/traveler.gd
godot --headless --path game -s tests/route.gd
```

Omit `--dwarves` to rebuild all four. With a display, use the review script below with mode `dwarves` at 1100×760 for stills or `dwarf_reel` at 960×540 for frames at 24 fps. The reel shows Idle, Walk, Run, Swing, Hit and Fall. It stretches short clips to make clothing and contact easier to inspect.


## 0.37 · Rebuilt from one skeleton

![Old traveller, new human and new elf](art/characters/lineup.jpg)

The 0.26–0.36 traveller is replaced by a new human and a new elf. Both are built from a script, share one skeleton and the six clips, and wear every garment in their own cut. [Healer linen on both](art/characters/healer.jpg) · [Shirts](art/characters/shirts.jpg) · [Mantles](art/characters/mantles.jpg) · [Hood and circlet](art/characters/headwear.jpg) · [Close range: cloth, leather, hood](art/characters/materials.jpg) · [Heads](art/characters/heads.jpg) · [Motion: Ember](art/characters/motion-ember.jpg), [Vesper tails](art/characters/motion-dusk.jpg), [linen, hood and Fern](art/characters/motion-linen.jpg) · [Residents](art/characters/residents.jpg) · [24 in a crowd](art/characters/crowd.jpg) · [Silhouette proof](art/characters/proof-lineup.jpg)

**Bodies.** The human is 1.76 m and about seven heads tall. The elf is slimmer and drawn at 1.035 scale, about 1.82 m. She has a defined waist and hips, a modest bust and long leaf ears that point sideways, as the creator asked, so they read at play zoom. Heads are 12% larger than life for a little MMO stylisation, then each body is scaled back to its height. Faces, hands, hair and skin are separate pieces. The human has short tousled hair. The elf has silver hair swept back and tied with leather. A short beard is a separate piece, so far worn only by Orris and Bram.

**Clothing.** Shirts, breeches and boots are cut from each body's own fitted MakeHuman helper meshes, so the same item follows his straighter frame and her waist and hips. Shirts have a scooped neckline with a short laced opening on the upper chest, cuffs and a hem band in a darker trim, a belt with a brass buckle, and riding slits front and back so each half follows its leg. The Healer's white is a separate, longer **Linen** cut in pale unbleached linen. Mantles are shaped around the posed body with a rolled collar, a brass brooch at the right shoulder, folds that deepen toward the hem and a sharp trim band. Ember keeps its long copper drape behind. Fern falls to the elbow with a saffron selvage. Vesper tails have two swallow tails and a pale starred border. Tidekeeper's cape is short and boxy with a gold border. The hood is a deep wool cowl with a short shoulder cape. It closes over the forehead with a centre seam, and its brim sits on the eyebrow line and stands about 3 cm forward, so the eyes are in its shade. It hides the hair and the elf's ears pass through it. The circlet is a thin brass band with a lacquered stone and two swept pins. The traveller carries a plain arming sword through the right fist, blade forward as before, so the swing arc keeps its anchor.

**Motion and clearance.** Weights carry the clothes: shirts and breeches keep the helper's own weights, skirts move from the hips at the waist to their own leg at the hem, and mantles use Chest at the collar, the Cape bone for the drape and the arms for the side panels. The long drapes hang between the arms, so swinging arms pass beside them. There is no cloth simulation. Boots are cut level at the top, with a slightly flared cuff that is part of the boot itself, so it follows the leg all the way round. Under every skirt and inside the boots the breeches are drawn in and the skirt follows its own leg more closely, so a raised thigh no longer pushes through the white linen in the run or the swing. Remaining compromises: sleeves fold at a full elbow bend, and the run's front thigh can still touch the tunic hem in one frame.

### What each character is made of

One skinned mesh and one material per character. [character.gd](../game/character.gd) merges the chosen pieces from human.glb or elf.glb into a single surface and paints every vertex from its colour slot: skin, hair, eyes, shirt, shirt trim, pants, boots, mantle, mantle trim, metal, leather, dark and accent. Each vertex stores its slot and a fold shade in UV2. A 1024 px painted atlas per body holds the faces, hands, eyes and lips. Built meshes are cached by body, pieces and palette.

**Surfaces.** The material is [character.gdshader](../game/art/character.gdshader). For each vertex character.gd also writes a surface kind (in UV2.y) chosen by slot and piece: painted skin, glossy eyes and gems, wool for mantles and the hood, homespun for the flax and madder shirts, finer linen for the Healer's white, twill for the breeches, leather for boots, belts and straps, brass and steel for metal, and hair. For the cloth kinds the bind-pose position goes in UV and UV2.x, so the weave is projected onto the cloth at rest and never slides when it moves. [fabric.py](../tools/fabric.py) writes one 256 px tiling detail texture, [fabric.png](../game/art/character/fabric.png): a wool twill, a linen weave, pebbled leather grain and a soft wear layer. Cloth is fully matte with a faint fuzzy sheen at grazing light; leather has a soft polish that is brighter where it rubs and dull in the creases; metal is metallic. The weave and grain also bend the lighting. Threads finer than about half a pixel fade to their average colour, so at play zoom cloth reads through its colour, wear and dullness rather than shimmering threads. The inside of hoods and cloaks is darkened as a lining in shadow. When the hood is up, character.gd darkens the face from the brow down to the mouth: up to 58% at the eyes, fading out by the chin. The elf's ears stay lit.

[traveler.gd](../game/traveler.gd) keeps its old interface: `dress(cut, head, shirt, pants, boots, hood)`, `outfit_from(book)`, the healing overlay, `dye`, `show_stone` and `arc_anchor`. It adds `set_body("elf")`, `beard`, `hooded` and `wearing`, the list of pieces worn. Item ids, the Healer-only white shirt, Ember ownership and the hood option are unchanged, so saves need nothing new.

**Playing as the elf.** In solo play press **F7** to switch through all four bodies. It isn't saved or sent anywhere. Launching with `-- --elf` starts as the elf. A networked race choice needs a field in the character record, the character screen and protocol.gd with config/version. That's a small change, but it touches accounts, so I propose it for the next milestone. Ula, the salt dyer, is now an elf, so the race appears in the world.

**What a character creator would need next.** Each of these is a colour or a piece swap, not a new model. A creator would need: body choice; skin, hair and eye colour from a curated palette; two or three more hair pieces per body built by the same generator (a braid, cropped hair, loose long hair); beard on or off; and perhaps one face variant per body made from MakeHuman's own face targets. It also needs a save field and the networked race field above. Height and build sliders would need a new skeleton fit per character, so I'd leave those out.

### Source record

All body inputs are from MakeHuman (makehumancommunity/makehuman) at commit a8bc2d54ff0ac92e78ff71431b1023eda42bf482, Data Collection AB, Joel Palmius and Jonas Hauquier. [tools/makehuman.py](../tools/makehuman.py) downloads 76 files and checks each against the SHA-256 in [makehuman.json](../tools/makehuman.json): the hm08 base mesh, macro and detail targets (gender, muscle, weight, height, proportions, breasts, face, ears), the default skeleton and its weights.

* **Licence.** The repository's [LICENSE.md](https://github.com/makehumancommunity/makehuman/blob/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/LICENSE.md) places the base mesh and targets under CC0 1.0 (sections C and D). The skeleton and weight files state CC0 in their own headers. CC0 allows modification, commercial use and redistribution without attribution. Nothing from MakeHuman's community asset downloads is used.
* **Changes.** Morphed into two bodies, posed into the game's rest pose, heads enlarged, elf ears reshaped, decimated, re-weighted onto the game's 16 bones and split into pieces. Skin, eyes, lips and brows are painted by script. Hair, beard, clothing, sword, colour slots and clips are original project work by Codex under creator direction.
* **Credit.** None is required. A courtesy credit, "Bodies based on MakeHuman (CC0)", is welcome but optional. No public licence for the project's own work is implied.

No other third-party assets, textures, motion libraries or references are included.

### Rebuild

Blender 5.3.1 as the `bpy` module from PyPI (Python 3.13), which needs no window or GPU. From the repository root:

```sh
python3 -m venv /tmp/bpyenv && /tmp/bpyenv/bin/pip install bpy==5.3.1 numpy
python3 tools/makehuman.py /tmp/makehuman
/tmp/bpyenv/bin/python tools/characters.py -- /tmp/makehuman game/art/character
godot --headless --path game --import
```

Add `--quick` after the output folder to skip baking the clips while iterating. The generator also writes both dwarf GLBs and their atlases alongside human.glb (with the six clips), elf.glb (pieces only; she plays the human's clips) and a skin atlas for each. Editable sources are the scripts: [bodies.py](../tools/bodies.py) (morph, pose, skeleton fit), [pieces.py](../tools/pieces.py) (skin, eyes, brows, hair, beard), [garments.py](../tools/garments.py) (clothing, sword), [paintskin.py](../tools/paintskin.py) (atlas) and [characters.py](../tools/characters.py) (Blender export and clips). Then run `python3 tools/fabric.py game/art/character/fabric.png` (NumPy only) for the detail texture. Two builds into fresh folders gave byte-identical GLBs and PNGs, matching the committed files (human.glb 5642a888…, elf.glb ce0d2abf…, fabric.png d0e58557…). The three character textures import with mipmaps and without VRAM compression.

**Review renders.** From game/, with a display: `godot --audio-driver Dummy --resolution 1280x720 -s tests/characters.gd -- <folder> <mode>`, where mode is heads, bodies, motion, lineup, healer or residents. `tests/crowd.gd` puts 24 dressed travellers on screen at play zoom and prints the cost.

### Cost

Budget: 8–12k triangles for a dressed character, one material, the 1024 px atlas per body and one shared 256 px detail texture.

| Measured on Linux, Godot 4.7.2, Compatibility, llvmpipe | Old traveller (main) | New |
| --- | --- | --- |
| Human, flax shirt, Ember, sword | 11,624 | 10,860 |
| Elf, flax shirt, Ember, sword | — | 11,877 |
| 24 mixed travellers: mean / largest per character | 13,632 / 20,360 | 10,937 / 12,024 |
| 24 travellers: draw calls / primitives (shadows included) | 141 / 981,552 | 96 / 787,437 |
| GLB on disk | 10 outfit GLBs, 0.5 MB each | human 0.88 MB, elf 0.81 MB, atlases 0.30 MB |

Hooded or circleted characters were separate draws before; now everything is one mesh. The largest character is the hooded elf, just over 12k. Across the twelve light_views scenes the counts moved slightly: draw calls +0 to +6 and primitives between −4% and +7%, because residents now have full heads and the elf uses her own material. The surface shader adds no draws or triangles, but cloth now takes up to six texture reads per pixel instead of one. Characters cover few pixels at play zoom, so this should be cheap, but software rendering can't measure M1 frame time, so check F3 on the Mac.

## History · the first traveller (0.26C–0.36)

The sections below describe the retired traveller. Its generator (tools/traveler.py), ten outfit GLBs and material were removed in 0.37 and remain in Git history.

### POC 0.26C · The first rigged traveler

### Production plan

1. Read the [cavern figure](art/cavern.png) from the hair down. Aim for 1.76 m, just over seven heads, hip at 0.94 m, shoulders at 1.43 m. Compare against the oversized round head and cone of [351b606](art/eclipse.png). At 720p and zoom 18 we get about 40 pixels per metre before foreshortening. Reserve a dark gap between boots, a broken line of gold at the hem and an uninterrupted orange back. Open the front into two triangles over a teal coat. Leave the waist clear per the creator’s mid-trial direction. No bag or strap. Keep the face and hair a provisional casting study.
2. Establish the silhouette in Godot. Use fitted ring sections, soft joint weights, vertex washes and a single material. Spend geometry on the profile, folds and contact poses. Compare a free anatomical base against drawing the head entirely from ellipsoids.
3. Bake paired strides and action clips. Check the feet against the road and the moving mantle against the arms. Measure the cost and verify reset, contact and replay before asking for Mac review.

### Source record

MakeHuman Team, hm08 [base.obj](https://github.com/makehumancommunity/makehuman/blob/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/3dobjs/base.obj), Data Collection AB, Joel Palmius and Jonas Hauquier (2020). The file header explicitly dedicates the mesh to CC0. [Project license, sections C and D](https://github.com/makehumancommunity/makehuman/blob/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/LICENSE.md). CC0 1.0 permits modification, commercial use and redistribution in source and builds without attribution. Only the head region is needed. Do not infer rights to community downloads from the bundled mesh license.

Codex cropped the head, reduced the mesh, reshaped it to fit, added vertex shading, eyes, brows and original hair. The source file stays outside the repository. The bundled anatomical base saves work around the nose, mouth and ears. The covered body would cost more to fit, prune and weight than the exposed parts justify. Blender’s built-in Rigify could speed hand posing for an animator. Its control rig would still need a deform-only export and a retarget pass for this short stride and timed attack. No Rigify code, motion library, third-party clothes, reference pixels or other external character assets are included.

The character design, clothing geometry, washes, skeleton, baked poses, integration and capture code are original project work by Codex under creator direction. No extra attribution or royalty is due for distributing this character in project source or commercial builds. No public license for the project's original work is implied. The CC0 source retains its own terms.

### Actual Godot review

![Matched before and after crops](art/comparison.png)

| 1280 × 720 | Spawn | First contact |
| --- | --- | --- |
| B.2 archive | [Approach](art/eclipse.png) | [Swing](art/first-swing.png) |
| 0.26C | [Approach](art/traveler.jpg) | [Swing](art/traveler-swing.jpg) |

[Gameplay, nine seconds](art/journey.mp4) · [Six clips, six seconds](art/motion.mp4) · [Eight angles](art/turnaround.png)

The comparison crops come from fresh runs of tests/views.gd before and after. The full new frames are JPEGs. The motion sheet samples each imported clip at 32 positions and repeats actions for inspection. The close gameplay pass advances four 60 Hz simulation ticks per frame at 15 fps. It includes a walk, run, turn, fight and withdrawal. It was captured before the final fallen boot correction and material sharing cleanup. There is no fall in that route. The motion sheet includes the corrected fall. None of these videos measure frame delivery.

![Traveler in Godot](art/turnaround.png)

The [cavern reference](art/cavern.png) gives its traveler a high warm collar, two diagonals down to a quieter waist and long uninterrupted boots. From behind the heavy shoulder fold and dipping hem now carry the identity. The silhouette is narrower than the old cone and the legs separate at a run. Watch the change from copper to brown just before the ring. The front offers less continuous orange than the back. Deep shade and the furthest zoom are the hardest reads.

The figure is still more uniform and polished than the illustration. Hair forms chunky locks, the hands have a fixed grip, the face has little expression and the buckle and boots look new. The repeated folds lack cloth tension at the clasp. One rough surface and vertex washes separate colors better than they distinguish leather, metal and wool. The next worthwhile artistic intervention would be to sculpt the clasp folds and hair by hand in Blender, soften the sleeve transitions and paint an asymmetrical wear mask in Krita. Compare at game size first. More procedural ridges would amplify the striping.

### Rig, motion and revisions

* The early export read as white under Compatibility. The shared [material](../game/art/traveler.tres) explicitly reads vertex color. The first sleeve broke through the shoulder. Lowering the cap and blending outside panels toward the arm bones improved that. The bag and strap were removed and the source split into named selection groups.
* The first moving pass exposed a pelvis translation in bone coordinates, a vertical attack and lateral boot wander. Compose poses in model axes, convert to the bone basis and bake. A two-link solve follows a backward contact path and a curved return. Offset lateral motion against hip sway and yaw. During the seated fall, bend the knees around the planted feet before sliding the heels forward. The last frame holds until R.
* [Traveler](../game/traveler.gd) drives Godot's AnimationTree manually. Distance advances a shared phase over 1.38 m walk and 3.15 m run cycles. Displacement stops at a blocker even if combat intent continues. Movement blends from idle and into run between 1.85 and 4.6 m/s. Yaw still eases toward travel or the active swing. The cape is driven by one secondary bone and neighboring arm weights. There is no cloth solver, terrain IK, turn-in-place clip or root travel.
* A rising damage flash triggers Hit. Swing blends over it from the existing cooldown. The arc still appears at 0.08–0.25 s on hits and misses and now follows the hand. Simulation outcomes precede presentation. Whole-body clips can suppress a flinch during a swing and pull the feet toward idle when attacking on the move. Abrupt reversals pivot on sliding boots. The mantle can pinch at the armpits, the hem can overlap the thighs in a high stride and the back can sink into sloping ground on defeat. Check these before adding outfits.

### Rebuild and cost

From the root with Blender 4.3.2, download the pinned CC0 input once. The script checks its SHA-256 and overwrites the runtime GLB. F5 needs only the committed game files and standard Godot 4.7.2.

```sh
curl -fL https://raw.githubusercontent.com/makehumancommunity/makehuman/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/3dobjs/base.obj -o /tmp/hm08.obj
blender -b --factory-startup --python-exit-code 1 -P tools/traveler.py -- /tmp/hm08.obj
godot --headless --path game --import
```

[Generator](../tools/traveler.py) uses metres, ground origin, Blender +Y forward and +Z up. Godot faces −Z. To edit interactively run the script in a fresh Blender process without -b, then save a working .blend outside game/. It resets Blender to an empty scene. Select **Part Mantle**, **Part Tunic**, **Part Sleeves**, **Part Boots** or another Part group on Outfit in Edit Mode. Keep the 16 deform bone names, joint positions and foot origin. The named selections are for authoring only. The export joins all sections into one surface. Boots replace feet and sleeves cover most of each arm. An open garment needs skin beneath it. Test one alternate cut with all six clips before promising arbitrary combinations.

| Linux asset | Measured cost |
| --- | --- |
| GLB / imported scene | 465,556 / 226,306 bytes. Two exports matched SHA-256 7a45317162066eb73a28b68f950d6b8f4110bd1705f0d448baf2c242427c1e15 |
| Exported mesh | 5,387 vertices, 10,270 triangles, one double-sided material, no image maps, up to three nonzero bone influences |
| Rig | Hips, Chest, Head, Cape and two chains each of three arm and three leg bones |
| 30 Hz baked clips | Idle 96 intervals, Walk 30, Run 18, Swing 13, Hit 8, Fall 30. Godot retains 17 tracks per clip |
| CPU sample | Manual pose calls for 1 and 20 independent actors at 3 m/s in a headless tree took 14 and 281 microseconds median per batch, 16 and 458 at the 95th percentile. 20 warm-ups, 600 samples using Time.get_ticks_usec. Excludes rendering, deferred work and simulation |

A recolor or hem change can reuse every action. A second build with the same proportions should mainly cost fitting and six-clip inspection. A new body type needs joint placement, grip, foot cadence and clipping work again. Twenty visible copies at full geometry would submit about 205,400 triangles before shadows and culling. Benchmark real animated groups on target hardware before investing in LODs or per-slot materials. A single prototype cannot establish a reliable hours-per-character budget.

### POC 0.26C.1 · portrait and stride

![Godot portrait comparison, original above and revision below](art/portrait.jpg)

[Matched walk, run and swing](art/stride.mp4) · d559b49 above, revision below. Each column samples 32 evenly spaced poses over one clip, played over two seconds for inspection. To repeat the portrait pass from game/ use `godot --audio-driver Dummy --resolution 480x460 -s tests/turntable.gd -- --portrait`. The sheet uses portrait0 through portrait2 at the same idle time in each build. The earlier turnaround and movies above show the original.

The old profile exposed the eyes in front of the lids. The new head retains more of the CC0 face, sets the eyes beneath a curved upper lid and softens the contrast around the sockets and mouth. A low side part and shorter swept locks replace the raised fringe and long spikes. The expression is fixed. Judge the gaze up close and the outline from behind in play.

The boot now approaches contact toe-up. The run brings the rear elbow closer in and the mantle follows the torso with a slight delay. Broader folds break up the vertical stripes. The shoulder cap blends toward the chest. Removing the disks inside the tunic edging and matching its bend lines to the cloth removes the bright wedges across the raised thigh in Run12. Some teal still shows along the shoulder at full extension. Check sharp turns and high strides before approving a replacement garment.

The revised GLB is 515,232 bytes with 6,129 vertices and 11,624 triangles on one surface. Imported scene size was 255,662 bytes on Linux. The rig, six clip lengths and gameplay driver are unchanged. The earlier asset table describes d559b49.

### POC 0.26C.2 · rear cloak clearance

[Rear comparison in Godot](art/mantle.mp4) shows 6409ade above and the correction below. Left to right are Walk, Run and Swing, each stretched to two seconds. From game/ run `godot --audio-driver Dummy --resolution 360x320 -s tests/turntable.gd -- --rear` for 32 rear views per clip.

The rear panels lost arm influence just where the elbows pushed back. The revised cut adds up to 65 mm of room behind the elbows and carries the side panels with the sleeves, fading toward the collar and spine. The central drape still follows Cape. The Blender generator now checks deformed triangles before export. This adds no runtime simulation or bones.

### 0.26D · Tidekeeper’s cape

[Six Godot clips with the circlet](art/tide.mp4) show Idle, Walk, Run above Swing, Hit and Fall. Each clip spans 32 samples in two seconds for comparison. Generate the short cape and the uncovered tunic by inserting `tide` or `tunic` between `--` and `/tmp/hm08.obj` in the rebuild command above. Capture with `godot --audio-driver Dummy --resolution 320x300 -s tests/turntable.gd -- --tide` from game. The new cuts reuse the same CC0 head, original body, coordinates, arm weights and skeleton. The scalloped shoulder folds rise over a plum tunic. Alternating gold stitches follow the shortened hem.

A Mantle item selects a fitted whole-body mesh and Skin pair. An empty slot selects the tunic. Export without actions for replacement cuts. Keep all 16 inverse binds, the Outfit name and ground origin. Cache one resource pair per cut and swap them on the existing MeshInstance3D. The original animation tree and current phase persist. This trades duplicated body geometry on disk for a single skinned surface per visible character. It does not support arbitrary mix-and-match sleeves. Rigid accessories use a BoneAttachment3D with offsets in bone space. The circlet follows Head. Check every new cut against all six clips and mixed transitions.

### 0.31 · Clothing and residents

The new long fern mantle carries a saffron border. The second cut has a raised central notch, twin tails and contrasting stitches. Each passed the Blender clearance check against arms in 396 sampled poses. [Fern reel](art/fern.mp4) shows Idle, Walk, Run, Swing, Hit and Fall. Inspect mixed transitions separately on the Mac. All new skins use the same pinned CC0 face above, original clothed body, vertex colors and skeleton. Commercial redistribution and modification of the face remain permitted under CC0.

Use the same Blender command with one argument before the OBJ path. The new arguments are `fern`, `dusk`, `host`, `loom`, `reed`, `factor` and `care`. Five residents omit the carried blade. The guard wears the plain tunic. Scaled proportions, different wool, hair and complexion palettes, head attachments and offset idle phases differentiate the cast. They share facial topology and stay at their stations. Test each new player cut with the turntable script and its matching flag, using a separate output directory per cut.
