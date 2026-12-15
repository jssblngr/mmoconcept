# Architecture at POC 0.30

The standard Godot project lives under [game](../game). The entry point is [coast.tscn](../game/coast.tscn). Most objects are created at runtime, so the editor scene tree alone shows little.

## Ownership today

| File | Role |
| --- | --- |
| [coast.gd](../game/coast.gd) | Scene setup, input, physics orchestration, visible swing arc, camera, reset and debug display. |
| [traveler.gd](../game/traveler.gd) | Presents the skinned GLB. Manually advances a phase-synchronized AnimationTree from actual displacement, flash, health and cooldown. No events go back into the encounter. |
| [motion.gd](../game/motion.gd) | Position, velocity, steering, inertia and collision. Map coordinates increase east and north. World coordinates are east, elevation and negative north. Screen up maps to north. |
| [landscape.gd](../game/landscape.gd) | Seeded geometry and elevation, imported scenery and local terrain shader. A separate detail seed keeps dressing independent of obstacle placement. Populates motion's circle obstacles. Channel and bridge constraints live in motion. |
| [encounter.gd](../game/encounter.gd) | Fixed step, spawn positions, shared RAT and BRISTLEBACK definitions, individual Creature instances, targeting, pursuit, random draws and messages. |
| [player.gd](../game/player.gd) | Player tuning constants and per-player Health, Balance, facing, cooldown and feedback state. |
| [beast.gd](../game/beast.gd) | One MultiMesh per creature. Local ellipsoids follow gait phase, attack, damage and collapse. The mesh and material are shared. |
| [wardrobe.gd](../game/wardrobe.gd) | Per-character item stacks, equipment, practice, independent loot rolls and local serialization. |
| [satchel.gd](../game/satchel.gd) | Clickable slots and a second traveler in an isolated SubViewport that renders only while open. |
| [hud.gd](../game/hud.gd) | Draws gauges, event messages and fallen prompt from the encounter reference. |

## Order matters

1. The physics callback samples cursor offset. Motion corrects the heading for pitch while speed uses distance relative to viewport height.
2. Encounter.step(heading, active, dt) first damps lateral drift toward the previous opponent only during active steering. Motion integrates velocity and constrains displacement. Pressure can continue while displacement is blocked.
3. The same step updates timers and Balance, uses heading while active or remaining velocity while coasting, advances creatures, resolves contact and selects a target. One eligible swing spends Balance before the hit roll. Surviving attackers can then bite.
4. Scene and HUD present the result. A swing arc plays on hits and misses. The camera follows the traveler independently of scenery. R replaces the encounter, rebinds the HUD and resets motion and refreshes the pose, spider models and view immediately, without advancing time. Zoom and the F3 setting persist.

## Headless use

Create an Encounter and call step with a map-space heading including speed, the steering toggle and a fixed delta in seconds. A fresh encounter creates its own Motion by default. The scene passes its existing Motion so landscape obstacles survive R. The combat suite uses an empty obstacle list. The replay loads the populated scene and drives the same step directly.

The ordered actors array starts with the two original spiders. The spiders array references those same instances for the old regression trace. Rats forage on a local clock and spend no combat randomness until they fight. The defeated signal carries a definition and map point. Coast applies practice immediately and makes one temporary bundle per kill. A separate generator rolls supply quantities. Uncollected wearables count toward uniqueness until their bundles expire. Health recovery runs after the encounter step. The panel emits a change after a successful swap so both models and the local save update together.

Only the current game scene opens user://clearing-v1.json. Embedded tests and renders default to in-memory profiles. Save after a kill, collection, equipment change or full reset by writing a sibling temporary file and renaming it. Validate item keys, quantities and slot types before applying a load. Invalid data disables saving for that session. The file contains worn IDs, bag counts and practice. Health, position, loot on the ground and live encounters reset on launch. Local JSON is editable and unsuitable for authoritative multiplayer.

## B.2 environment

The obstacle RNG is still consumed in the original order. Landscape sends visual-only trees to [thicket.gd](../game/thicket.gd) with an independent seed. One MultiMesh each holds woody limbs, shadow-casting canopy and non-casting ground cover. Instance custom data selects the atlas cell. These cutouts rely on the locked camera direction. Terrain reads a unique patch in world coordinates. Stone and bark share one noise texture. Original scattered geometry is batched in 24 m cells so offscreen coastal and meadow instances can be culled. In 0.30 the three plant batches are split into 18 m cells for culling. The field shader mirrors strips from the original approach at path junctions. Additional timber and water shaders use the existing seamless noise. The playable bounds and obstacle sequence are unchanged.

Stay on Compatibility through the paired M1 test. Forward+ could add screen-space occlusion and fog options but would change lighting, shader compilation and GPU cost simultaneously. Painted contact shading works for fixed foundations. It cannot follow moving actors.
