# POC 0.26C · The first rigged traveler

## Production plan

1. Read the [cavern figure](art/cavern.png) from the hair down. Aim for 1.76 m, just over seven heads, hip at 0.94 m, shoulders at 1.43 m. Compare against the oversized round head and cone of [351b606](art/eclipse.png). At 720p and zoom 18 we get about 40 pixels per metre before foreshortening. Reserve a dark gap between boots, a broken line of gold at the hem and an uninterrupted orange back. Open the front into two triangles over a teal coat. Leave the waist clear per the creator’s mid-trial direction. No bag or strap. Keep the face and hair a provisional casting study.
2. Establish the silhouette in Godot. Use fitted ring sections, soft joint weights, vertex washes and a single material. Spend geometry on the profile, folds and contact poses. Compare a free anatomical base against drawing the head entirely from ellipsoids.
3. Bake paired strides and action clips. Check the feet against the road and the moving mantle against the arms. Measure the cost and verify reset, contact and replay before asking for Mac review.

## Source record

MakeHuman Team, hm08 [base.obj](https://github.com/makehumancommunity/makehuman/blob/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/3dobjs/base.obj), Data Collection AB, Joel Palmius and Jonas Hauquier (2020). The file header explicitly dedicates the mesh to CC0. [Project license, sections C and D](https://github.com/makehumancommunity/makehuman/blob/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/LICENSE.md). CC0 1.0 permits modification, commercial use and redistribution in source and builds without attribution. Only the head region is needed. Do not infer rights to community downloads from the bundled mesh license.

Codex cropped the head, reduced the mesh, reshaped it to fit, added vertex shading, eyes, brows and original hair. The source file stays outside the repository. The bundled anatomical base saves work around the nose, mouth and ears. The covered body would cost more to fit, prune and weight than the exposed parts justify. Blender’s built-in Rigify could speed hand posing for an animator. Its control rig would still need a deform-only export and a retarget pass for this short stride and timed attack. No Rigify code, motion library, third-party clothes, reference pixels or other external character assets are included.

The character design, clothing geometry, washes, skeleton, baked poses, integration and capture code are original project work by Codex under creator direction. No extra attribution or royalty is due for distributing this character in project source or commercial builds. No public license for the project's original work is implied. The CC0 source retains its own terms.

## Actual Godot review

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

## Rig, motion and revisions

* The early export read as white under Compatibility. The shared [material](../game/art/traveler.tres) explicitly reads vertex color. The first sleeve broke through the shoulder. Lowering the cap and blending outside panels toward the arm bones improved that. The bag and strap were removed and the source split into named selection groups.
* The first moving pass exposed a pelvis translation in bone coordinates, a vertical attack and lateral boot wander. Compose poses in model axes, convert to the bone basis and bake. A two-link solve follows a backward contact path and a curved return. Offset lateral motion against hip sway and yaw. During the seated fall, bend the knees around the planted feet before sliding the heels forward. The last frame holds until R.
* [Traveler](../game/traveler.gd) drives Godot's AnimationTree manually. Distance advances a shared phase over 1.38 m walk and 3.15 m run cycles. Displacement stops at a blocker even if combat intent continues. Movement blends from idle and into run between 1.85 and 4.6 m/s. Yaw still eases toward travel or the active swing. The cape is driven by one secondary bone and neighboring arm weights. There is no cloth solver, terrain IK, turn-in-place clip or root travel.
* A rising damage flash triggers Hit. Swing blends over it from the existing cooldown. The arc still appears at 0.08–0.25 s on hits and misses and now follows the hand. Simulation outcomes precede presentation. Whole-body clips can suppress a flinch during a swing and pull the feet toward idle when attacking on the move. Abrupt reversals pivot on sliding boots. The mantle can pinch at the armpits, the hem can overlap the thighs in a high stride and the back can sink into sloping ground on defeat. Check these before adding outfits.

## Rebuild and cost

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

## POC 0.26C.1 · portrait and stride

![Godot portrait comparison, original above and revision below](art/portrait.jpg)

[Matched walk, run and swing](art/stride.mp4) · d559b49 above, revision below. Each column samples 32 evenly spaced poses over one clip, played over two seconds for inspection. To repeat the portrait pass from game/ use `godot --audio-driver Dummy --resolution 480x460 -s tests/turntable.gd -- --portrait`. The sheet uses portrait0 through portrait2 at the same idle time in each build. The earlier turnaround and movies above show the original.

The old profile exposed the eyes in front of the lids. The new head retains more of the CC0 face, sets the eyes beneath a curved upper lid and softens the contrast around the sockets and mouth. A low side part and shorter swept locks replace the raised fringe and long spikes. The expression is fixed. Judge the gaze up close and the outline from behind in play.

The boot now approaches contact toe-up. The run brings the rear elbow closer in and the mantle follows the torso with a slight delay. Broader folds break up the vertical stripes. The shoulder cap blends toward the chest. Removing the disks inside the tunic edging and matching its bend lines to the cloth removes the bright wedges across the raised thigh in Run12. Some teal still shows along the shoulder at full extension. Check sharp turns and high strides before approving a replacement garment.

The revised GLB is 515,232 bytes with 6,129 vertices and 11,624 triangles on one surface. Imported scene size was 255,662 bytes on Linux. The rig, six clip lengths and gameplay driver are unchanged. The earlier asset table describes d559b49.

## POC 0.26C.2 · rear cloak clearance

[Rear comparison in Godot](art/mantle.mp4) shows 6409ade above and the correction below. Left to right are Walk, Run and Swing, each stretched to two seconds. From game/ run `godot --audio-driver Dummy --resolution 360x320 -s tests/turntable.gd -- --rear` for 32 rear views per clip.

The rear panels lost arm influence just where the elbows pushed back. The revised cut adds up to 65 mm of room behind the elbows and carries the side panels with the sleeves, fading toward the collar and spine. The central drape still follows Cape. The Blender generator now checks deformed triangles before export. This adds no runtime simulation or bones.

## 0.26D · Tidekeeper’s cape

[Six Godot clips with the circlet](art/tide.mp4) show Idle, Walk, Run above Swing, Hit and Fall. Each clip spans 32 samples in two seconds for comparison. Generate the short cape and the uncovered tunic by inserting `tide` or `tunic` between `--` and `/tmp/hm08.obj` in the rebuild command above. Capture with `godot --audio-driver Dummy --resolution 320x300 -s tests/turntable.gd -- --tide` from game. The new cuts reuse the same CC0 head, original body, coordinates, arm weights and skeleton. The scalloped shoulder folds rise over a plum tunic. Alternating gold stitches follow the shortened hem.

A Mantle item selects a fitted whole-body mesh and Skin pair. An empty slot selects the tunic. Export without actions for replacement cuts. Keep all 16 inverse binds, the Outfit name and ground origin. Cache one resource pair per cut and swap them on the existing MeshInstance3D. The original animation tree and current phase persist. This trades duplicated body geometry on disk for a single skinned surface per visible character. It does not support arbitrary mix-and-match sleeves. Rigid accessories use a BoneAttachment3D with offsets in bone space. The circlet follows Head. Check every new cut against all six clips and mixed transitions.

## 0.31 · Clothing and residents

The new long fern mantle carries a saffron border. The second cut has a raised central notch, twin tails and contrasting stitches. Each passed the Blender clearance check against arms in 396 sampled poses. [Fern reel](art/fern.mp4) shows Idle, Walk, Run, Swing, Hit and Fall. Inspect mixed transitions separately on the Mac. All new skins use the same pinned CC0 face above, original clothed body, vertex colors and skeleton. Commercial redistribution and modification of the face remain permitted under CC0.

Use the same Blender command with one argument before the OBJ path. The new arguments are `fern`, `dusk`, `host`, `loom`, `reed`, `factor` and `care`. Five residents omit the carried blade. The guard wears the plain tunic. Scaled proportions, different wool, hair and complexion palettes, head attachments and offset idle phases differentiate the cast. They share facial topology and stay at their stations. Test each new player cut with the turntable script and its matching flag, using a separate output directory per cut.
