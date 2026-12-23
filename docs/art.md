# Art direction and interface

**Confirmed direction.** Painterly realism with grounded proportions, hand-shaped silhouettes and occasional eccentric architecture. Use the warmth of the coastal study, the woodland's directional light and the cave's contrast between cool shadows and amber landmarks. Keep the walking surface quieter than the edges. Test readability at gameplay scale before adding texture detail.

Follow the [human character standard](traveler.md#human-character-standard) for new models. Fern and Tide set the reference for silhouette, close-up detail, interchangeable gear and fitted grips.

Start visual reviews with [The Tidal Gate](art/concepts/README.md). Follow the line from the dial to the doors at play zoom. Keep the route visible between characters, reserve bright accents for changes players need to notice and leave the centre free of interface panels.

## The Clearing

Use [the overhead plan](coast.md) for geography only. In gameplay, start with a fixed elevated view at 34 degrees with a 25-degree vertical field of view and a centered character around 8% of viewport height. Test limited zoom. Keep the burnt-orange mantle distinct against meadow greens, slate rock and teal water. Pair it with a dark teal tunic, a plain belt and leather boots. Try a hanging bronze ring on the arch as an unexplained detail.

Use warm fixed late-afternoon light. Start with blocks and flat colors, then reuse a small set of rocks, trees, wall segments and grass clusters. Prioritize silhouette, shadows and animation over close-up detail. Track author, source, license and required credit for imported assets. Avoid paid packs during the prototype.

## Interface target for later milestones

![Cavern party study with equipment panel open](art/cavern.png)

This generated study illustrates layout and mood. Its extra shield icon is a rendering error. The intended inventory has one main hand and one offhand slot.

- Upper left — compact Health, Balance and Spirit gauges with labels and no numbers.
- Lower left — translucent, collapsible conversation log with Chat and Events tabs.
- Lower right — Character, Bag, Training Journal and navigation shortcuts. Keep the center clear.
- Right — floating Character window around one fifth of the viewport width. Show a rotatable outfit preview, clothing slots, a dedicated paired hand row and current lesson. Allow moving, resizing and scaling. UI clicks must never toggle steering.
- World — test optional names and contextual ally health bars. Keep contact healing visible at the point of touch. Avoid damage numbers and persistent enemy gauges.

The cave and woodland are visual studies outside the first build. Develop original creature designs separately. Both PNGs are generated pre-production illustrations, not measured engine output.

## The hive (0.49)

[Before and after](art/hive/before-after.jpg). `python3 tools/hive_art.py models` sculpts every piece again (about 25 seconds; it needs numpy, scipy, scikit-image, Pillow and fast-simplification), and `surfaces` rebuilds the three surface pictures from their CC0 scans. Name kinds after `models` to do only some. Change a shape there, never in the .glb.

What made it work, for the next place: cool light everywhere and warm light only from things that glow; relief on every surface, lit from the side; the middle of a floor quiet and its edges full; and nothing floating in front of a wall.

## POC 0.26 production trial

Approved by the creator. Environment review comes before character production.

Limit the trial to the existing arch approach and road shoulder toward the first bristleback. Compare [spawn](art/prototype.png) and [contact](art/bristlebacks.png) with matching new frames and a moving pass. Judge the illustration's mood at play scale. Leave the grove, water, creatures, interface and map alone.

1. Collect the [paired baseline](playtesting.md). Isolate the arch before replacing it. The 15 crown boxes have equal depth and overlapping faces (roughly 0.54 m between centers versus 1.06 m width). Test nonoverlapping wedge stones and shadows separately. Depth fighting is a hypothesis. Keep solid occlusion, pillars and collision intact.
2. Review a cheap color and silhouette pass with the existing traveler. Break up the ruler-straight path edges with worn earth blending into grass. Group vegetation around irregular slate and warm weathered masonry. Keep contact space quiet. Reuse the sun and cool ambient fill. Check orange against both light and shade before detailing.
3. Once approved, build one original traveler in Blender with a simple skeleton, boots, teal tunic and burnt-orange mantle weighted to the upper body. Export baked in-place clips in GLB. Drive idle, walk and run from actual displacement and swing from existing cooldown. Preserve immediate resolution, miss arc, fall and reset. No root motion, cloth simulation or equipment system.
4. Keep editable sources or reproducible generators outside game/ and runtime GLBs inside it. Use metre units, foot origin and named clips. Verify orientation, scale, weights and materials after clean Godot import without Blender on the Mac. Start with vertex colors and a shared painted texture if needed. Log tool versions, time, revisions, source/import sizes and repeat export with one stone variant. Record creator, source URL or generation method, license/version, modifications, required credit and permission for commercial use and redistribution of source and builds before committing assets. Exclude unclear rights.
5. Profile existing whole-map MultiMesh batches and shadow costs separately before increasing density. Avoid per-blade shadows and transparent layers if costly. Consider spatial batching only if measured. Preserve seeded obstacle placement.

Accept when the creator approves the matched views in motion, the mantle, footing and swing remain readable whenever visible at all zooms, the reported glitch is resolved on Mac, all three Linux checks pass and the paired M1 run sustains 30 FPS or better (60 preferred) without new recurring stalls. Review measured production effort and repeatability before expanding. If the rig stalls, review the environment separately and leave character acceptance open.

### Environment pass · 0.26A–B

[Approach](art/approach.png) and [first encounter](art/contact.png) are actual Godot captures with the original traveler. The road material continues to the bridge to avoid an abrupt tile seam. Grass mesh simplification and the single light adjustment apply across the scene. Beyond the trial, temporary scenery is still visible. The fitted crown removes intersecting front faces. Confirm the original symptom on Mac before closing the bug.

### Asset record and rebuild

The five environment GLBs in [game/art](../game/art) are original project work generated by Codex for this repository using [clearing.py](../tools/clearing.py) in Blender 4.3.2. The arch uses radial stones, the wall is a reusable beveled block, the fir uses layered branch clusters and shale0 and shale1 are seeded variations of one rock. The two Godot shaders and placement code are original. Grain is generated at runtime using Godot FastNoiseLite. No third-party artwork, copied reference pixels or external textures. No third-party asset credit or redistribution conditions for these models in source or commercial builds. Engine licensing applies separately. No public license grant is implied.

Run from the repository root with Blender 4.3.2 to regenerate the five GLBs. This overwrites the generated models. Preserve manual changes separately.

```sh
blender -b --factory-startup -P tools/clearing.py
godot --headless --path game --import
```

The checked-in exports need only Godot for play. One geometry export plus two color and dressing revisions produced 549,696 bytes of GLBs and 223,603 bytes of imported Linux scene files. The fir accounts for most of this. Review it before multiplying tree variants. Future character production effort remains unknown.

### POC 0.26B.2 · The eclipse arch

| Godot 4.7.2, 1280 × 720 | b271be7 | B.2 |
| --- | --- | --- |
| Approach | [Before](art/approach.png) | [After](art/eclipse.png) |
| Behind the crown, north 34 | [Before](art/behind-before.png) | [After](art/behind.png) |
| First swing | [Before](art/contact.png) | [After](art/first-swing.png) |

**What changed the read.** The [Clearing study](art/clearing.png) groups tiny marks into big shapes. The bright route passes in and out of shelter. Crowns overlap and break the outline of the walls. The first playable version gave almost every tuft equal weight and separated the grass, ruins and road into stripes. The [cavern study](art/cavern.png) also reserves its strongest warm accents for things worth looking at. In daylight the little gold eclipse repeats the hanging ring. A broken rim, heavier growth on one shoulder and shaded stone recesses help the opening read from a distance.

Four rendered passes informed this version.

1. Baked worn limestone and root shadows, branched trees and cutout ground cover. Dense bright grass formed horizontal bands. The hero started in heavy shade.
2. Moved the sun across the road, increased cool fill, added relief and trailing ivy and broke the wall courses. The bright yellow-green canopy competed with the mantle. The western tree masked part of the second spider.
3. Reduced overlapping sprays and color contrast, lowered that tree and painted quieter encounter patches. Replaced the rows of round bank stones visible beyond the fight with irregular shale. The channel, crossing, water and bridge models are unchanged.
4. Bent the exposed roots and lower limbs, added streaked bark and planted the root plates. Retained one shadowed sun. The light change affects the whole scene.

**Limits.** Compare the empty planes in the bridge and water with the road. They still expose the prototype. Even here the course spacing is fairly regular, foliage clumps recur and the trunks lack the individual growth patterns of a painted tree. Ground relief and soft foundation shadows are painted in. Rocks still have simple silhouettes. The concept has stronger long shadow shapes, more varied plant species and much more deliberate lost edges. The cavern's atmosphere would need local control of light and depth. Changing renderers alone would leave those art problems in place.

### Sources and cost for B.2

Codex created all new artwork and code for this project. No third-party assets, reference pixels or generated concept images were incorporated. No external attribution, royalties or third-party asset restrictions on redistribution in project source and commercial builds. No public license granted. Godot and build tools retain their own licenses.

| File | Source and modifications |
| --- | --- |
| old_arch.glb | [Blender generator](../tools/clearing.py), original fitted stonework with new radial ribs, pier trim and a carved sun. Existing shale and wall exports reused. The previous fir remains available in the repository. |
| causeway.png | [Paint generator](../tools/paint.py), seeded noise washes, warped and chipped courses with directional relief, foundation and root darkening. The 2048 square covers east 26–74 and north 4–52. |
| sprays.png | (Since 0.43 also the meadow and the leaves on every tree.) Same generator. Eight 256 px cells of blade, blossom and split-leaf shapes with transparent cutouts. Grass, shrubs, tree crowns and ivy share this sheet. |
| Shaders and tree geometry | Original Godot code in [art](../game/art), [thicket.gd](../game/thicket.gd) and [landscape.gd](../game/landscape.gd). Shared FastNoiseLite grain on stone and bark. |

Run the Blender command above, then `python tools/paint.py` and `godot --headless --path game --import`. Tested with Python 3.12.14, NumPy 2.3.5 and Pillow 13.0.0. Only maintainers regenerating artwork need these tools. Keep the PNG import settings with mipmaps. Move painted foundation marks with the corresponding scenery if the layout changes.

The PNGs total 7,874,190 bytes in Git and 6,982,388 bytes imported on Linux. Allow roughly 24 MiB for both as uncompressed RGBA textures with mipmaps. The arch grew from 85,784 to 274,740 bytes, 115,884 imported. Reuse the foliage atlas. A unique 48 m painting per patch would scale poorly. For another district, separate reusable paving and soil from a smaller site-specific mask and reserve unique paintings for landmarks. The costly step is reviewing composition at three zooms after each change. Generating variants is cheap. The best further art investment would be a hand-painted branch sheet and two individually sculpted tree silhouettes in Blender, using this camera for previews.

**Free resource review.** The Khronos [plant](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/DiffuseTransmissionPlant) and [scatter sample](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/ScatterPlant) are potted material demonstrations. They would need substantial rebuilding. A CC0 scan from [Poly Haven](https://polyhaven.com/models) could improve the angular shale, and [ambientCG](https://ambientcg.com/) stone could supply a height mask for edge wear. Neither would provide the tree silhouettes or fit the paving to this road. For a future test, decimate one scanned rock, bake its creases, repaint the albedo in this palette and compare at 40 px per metre. These are leads only. No scan was imported, benchmarked or cleared individually. Verify and archive the specific asset page, author, source and license before adoption.

On a separate Linux rebuild, Blender export took 4.5 s, PNG generation 7.2 s and clean Godot import 10.8 s. The arch and both PNGs reproduced byte-for-byte. These are wall times on this shared host, with other work running. They exclude design, coding, capture and review.


### POC 0.26C · The first rigged traveler

The creator approved the **visual direction** at 351b606. M1 performance and arch glitch verification remain outstanding. Preserve the B.2 environment. The creator dropped the bag in favor of simple, replaceable clothing. See the [character record](traveler.md) for provenance, matched frames, animations and open art questions.

## 0.30 · From the malt house to the coast

[Granary](art/yard.jpg) · [Satchel](art/pack.jpg) · [Bristleback](art/den.jpg) · [Bridge](art/span.jpg) · [Grove](art/grove.jpg) · [Lookout](art/west.jpg)

The environment now reuses the original baked road, plant atlas, shale and masonry across the existing map. A layered grain wash stains timber. Two moving noise scales break up the channel. The open malt house borrows the arch’s warm stone and hanging gold lights. The first render buried boards in the slope and obscured rats with shrubs. Paving follows the terrain now and the grain spill has an open foreground. Repeated paving, cutout leaves seen through dense crowns, the waterfall and the outer cliff line still warrant close review.

The malt house, font, creature forms, animation code, satchel icons, circlet, cloth variants and shaders are original project work under the same terms as the earlier original assets. The two character exports retained the CC0 head recorded in the [character history](traveler.md#history--the-first-traveller-026c036). No new third-party assets, paid tools, animation libraries or concept pixels entered the build. The movies and stills are captured from Godot.

## 0.31 · Kettlewick

[Common](art/common.jpg) · [Practice lane](art/lane.jpg) · [Inn](art/inn.jpg) · [Conversation](art/host.jpg) · [Clothier](art/loom.jpg) · [Market](art/market.jpg)

The kiln bell and circular vent echo the eclipse ring. Sloped courses of painted slate, plastered gables, shuttered windows, ivy, striped awnings and a crooked cobbled lane connect the workshops. The open south bay exposes the stove, counter, bottles and table at the locked pitch. Moving the near cottage back exposed the practice yard. Removing the central stool opened a walkable line to Orris. Solid rooftops still occlude people directly behind the cottages.

Original project work includes the settlement geometry, shop emblems, furnishings, clothing, dye palettes, smoke shader, dialogue, names and icon changes. The geometry uses existing timber, wall, spray, grain and road assets and the same culled landscape batches. No new third-party art or paid resources. Character variants retain the [CC0 head and rebuild record](traveler.md). The screenshots and movies are captures of the Godot project. The concept studies supplied direction only.

## 0.36 follow-up · Lighting and colour

[Common](art/light/common.jpg) · [Field](art/light/field.jpg) · [Gullcross](art/light/gullcross.jpg) · [Bristlebacks](art/light/contact.jpg) · [Shade](art/light/madder.jpg) · [Healing glow](art/light/glow.jpg)

The pass moves toward the [Clearing study](art/clearing.png) without new models: an olive base with sunlit gold patches, deeper and cooler shade, and calmer cobbles and dirt. The light comes from one place, [daylight.gd](../game/daylight.gd). The ground and plant patches share [patches.gdshaderinc](../game/art/patches.gdshaderinc), and the contact shade is [footing.gdshader](../game/art/footing.gdshader). These are original project code with no third-party assets. The remaining gap is mostly modelling: busy, evenly spread vegetation and primitive creatures. See the [review](review-0.36.md).

## 0.37 · Characters

[Old and new side by side](art/characters/lineup.jpg) · [Healer linen on both](art/characters/healer.jpg) · [Mantles](art/characters/mantles.jpg) · [Hood and circlet](art/characters/headwear.jpg) · [Close range: cloth, leather, hood](art/characters/materials.jpg) · [Heads](art/characters/heads.jpg) · [Motion](art/characters/motion-ember.jpg) · [Residents](art/characters/residents.jpg)

**Direction.** Grounded medieval dark fantasy: wool, linen and leather with visible tailoring. Necklines are bound and laced, cuffs and hems carry a darker trim band, belts have brass buckles, tunics have riding slits, and mantles hang from a rolled collar with a brooch at the right shoulder. Heads are 12% larger than life, a light MMO stylisation the creator asked for. Bodies, faces and proportions stay realistic. Dyes stay muted; the burnt-orange Ember and the Healer's white remain the loudest reads.

**The elf.** An original people of this world, not a franchise copy: tall and narrow, with long leaf ears that sweep out sideways rather than up, and silver hair tied back with leather, so the ears stay visible at play zoom. Green eyes and a finer face. She wears the same items as the human in her own cut.

**What holds at play zoom.** Each mantle's colour and silhouette (long drape, elbow cape, swallow tails, short box), the white linen, the elf's ears and hair, and the sword. What doesn't: faces, lacing, brooches and trim widths are close-up detail. Judge them in the satchel mirror.

**Surfaces.** At the creator's request, cloth must not look like plastic and leather must differ from cloth. Each material now has its own surface: wool twill on mantles and the hood, a coarse homespun weave on the flax and madder shirts, a finer linen for the Healer's white, twill breeches, pebbled leather on boots and belts with a soft rubbed polish, and metallic brass. Cloth is matte with a faint fuzzy sheen; only leather, metal, eyes and gems catch highlights. A soft wear layer breaks up every flat colour. The weave shows only close up, in the satchel mirror and the review renders; at play zoom it averages out rather than shimmering, and the difference reads as dull cloth against polished leather.

**The hood.** Worn up, it now closes over the forehead. The brim sits on the eyebrow line and stands forward, and the face below it is in shadow, strongest at the eyes, so a hooded traveller's face is partly hidden.

**The halflings.** An original small people: adults a little under five heads tall, sturdy rather than childlike, with round freckled faces, upturned noses, small leaf-pointed ears and tight curls (chestnut on him, a copper bob on her). They wear the same items in their own cut and move on their own skeleton. [Line-up](art/characters/halfling-lineup.jpg) · [Heads](art/characters/halfling-heads.jpg) · [Play zoom](art/characters/halfling-play.jpg). At play zoom the height, the curls and the mantle carry the read. Height, build, faces and hair are provisional until the creator has seen them in motion.

**The human and elf, refined.** The same two people, rebuilt with the halflings' workflow: seam-free necks, lips placed from the mesh, level hems and cuffs, straight-falling skirts and slightly fuller mantles. [Heads before and after](art/characters/refined-heads.jpg) · [Looks](art/characters/refined-looks-a.jpg) · [More looks](art/characters/refined-looks-b.jpg). The other character pictures on this page predate that step.

**Open art questions.** Sleeves fold sharply at a full elbow bend. The weave is projected, so it can bend oddly where a sleeve turns; it only shows close up. Hair is a sculpted shell, so it doesn't move. The residents' hats, which were squashed spheres and discs, were removed at the creator's request. Vey, Nib, Ula and Sella are now told apart by clothes, hair and build alone; real hats would be new pieces from the character generator.

Provenance, rebuild and cost are in the [character record](traveler.md).

## 0.48 · Country by country

The painted travellers set the standard. The ground and trees around them were made to match it, in the same brush: large soft shapes first, a few sharp accents, no photographic noise.

- **Ground.** Each kind of country has its own painted floor: meadow, broadleaf litter, spruce needles, marsh, heath, felled ground. They blend where they meet. [biome.png](../game/world/biome.png) says which is where, and the distant land is tinted by the same picture.
- **Trees.** Oak, birch, alder, willow, tall pine and spruce, dead snags and saplings, each with a near, a middle and a far form. They grow where they should: willow and alder by water, birch at the edges, spruce to the east.
- **Undergrowth** by country: fern and bramble in the woods, heather and bilberry on the moor, reed, sedge and bulrush in the marsh, small spruces in the Blackspruce.
- **Small life that isn't in the game.** Butterflies over meadows, drifting leaves in the woods, fireflies at night. They are drawn only, by [ambient.gd](../game/ambient.gd), and decide nothing.
- **Timber.** [homestead.gd](../game/world/pieces/homestead.gd) builds log cabins, stilt huts, tents, pavilions, lookouts and signposts from the same worked timber as the pier and the fort.
- **Animals.** Original low-poly models with painted colour, each with its own poses. The Redjaw are the only bright red in the woods, so they are seen first.

At zoom 18 to 22 the fixed camera is far enough away that shape and colour tell a kind apart, not detail. Judge changes there.
