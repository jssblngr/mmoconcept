# Art direction and interface

**Confirmed direction.** Painterly realism with grounded proportions, hand-shaped silhouettes and occasional eccentric architecture. Use the warmth of the coastal study, the woodland's directional light and the cave's contrast between cool shadows and amber landmarks. Keep the walking surface quieter than the edges. Test readability at gameplay scale before adding texture detail.

## The Clearing

Use [the overhead plan](coast.md) for geography only. In gameplay, start with a fixed elevated view at 34 degrees with a 25-degree vertical field of view and a centered character around 8% of viewport height. Test limited zoom. Keep the burnt-orange mantle distinct against meadow greens, slate rock and teal water. Pair it with a dark teal tunic, leather satchel and boots. Try a hanging bronze ring on the arch as an unexplained detail.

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

All five GLBs in [game/art](../game/art) are original project work generated by Codex for this repository using [clearing.py](../tools/clearing.py) in Blender 4.3.2. The arch uses radial stones, the wall is a reusable beveled block, the fir uses layered branch clusters and shale0 and shale1 are seeded variations of one rock. The two Godot shaders and placement code are original. Grain is generated at runtime using Godot FastNoiseLite. No third-party artwork, copied reference pixels or external textures. No third-party asset credit or redistribution conditions for these models in source or commercial builds. Engine licensing applies separately. No public license grant is implied.

Run from the repository root with Blender 4.3.2 to regenerate the five GLBs. This overwrites the generated models. Preserve manual changes separately.

```sh
blender -b --factory-startup -P tools/clearing.py
godot --headless --path game --import
```

The checked-in exports need only Godot for play. One geometry export plus two color and dressing revisions produced 549,696 bytes of GLBs and 223,603 bytes of imported Linux scene files. The fir accounts for most of this. Review it before multiplying tree variants. Future character production effort remains unknown.
