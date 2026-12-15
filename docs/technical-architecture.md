# Architecture at POC 0.26

The standard Godot project lives under [game](../game). The entry point is [coast.tscn](../game/coast.tscn). Most objects are created at runtime, so the editor scene tree alone shows little.

## Ownership today

| File | Role |
| --- | --- |
| [coast.gd](../game/coast.gd) | Scene setup, input, physics orchestration, visible swing arc, camera, reset and debug display. |
| [traveler.gd](../game/traveler.gd) | Presents the skinned GLB. Manually advances a phase-synchronized AnimationTree from actual displacement, flash, health and cooldown. No events go back into the encounter. |
| [motion.gd](../game/motion.gd) | Position, velocity, steering, inertia and collision. Map coordinates increase east and north. World coordinates are east, elevation and negative north. Screen up maps to north. |
| [landscape.gd](../game/landscape.gd) | Seeded geometry and elevation, imported scenery and local terrain shader. A separate detail seed keeps dressing independent of obstacle placement. Populates motion's circle obstacles. Channel and bridge constraints live in motion. |
| [encounter.gd](../game/encounter.gd) | Fixed step, spawn positions, shared read-only BRISTLEBACK definition, individual Creature instances, targeting, pursuit, random draws and messages. |
| [player.gd](../game/player.gd) | Player tuning constants and per-player Health, Balance, facing, cooldown and feedback state. |
| [bristleback.gd](../game/bristleback.gd) | Builds and animates one spider model from simulation state. |
| [hud.gd](../game/hud.gd) | Draws gauges, event messages and fallen prompt from the encounter reference. |

## Order matters

1. The physics callback samples cursor offset. Motion corrects the heading for pitch while speed uses distance relative to viewport height.
2. Encounter.step(heading, active, dt) first damps lateral drift toward the previous opponent only during active steering. Motion integrates velocity and constrains displacement. Pressure can continue while displacement is blocked.
3. The same step updates timers and Balance, uses heading while active or remaining velocity while coasting, advances spiders, resolves contact and selects a target. One eligible swing spends Balance before the hit roll. Surviving spiders can then bite.
4. Scene and HUD present the result. A swing arc plays on hits and misses. The camera follows the traveler independently of scenery. R replaces the encounter, rebinds the HUD and resets motion and refreshes the pose, spider models and view immediately, without advancing time. Zoom and the F3 setting persist.

## Headless use

Create an Encounter and call step with a map-space heading including speed, the steering toggle and a fixed delta in seconds. A fresh encounter creates its own Motion by default. The scene passes its existing Motion so landscape obstacles survive R. The combat suite uses an empty obstacle list. The replay loads the populated scene and drives the same step directly.

Creature definitions contain numbers shared across spawns. Health, pursuit and attack timers belong to each instance. Combat messages and models still assume bristlebacks. Revisit them when a second species actually needs them. No transport, database or save format is implied by the simulation API.

## B.2 environment

The obstacle RNG is still consumed in the original order. Landscape sends visual-only trees to [thicket.gd](../game/thicket.gd) with an independent seed. One MultiMesh each holds woody limbs, shadow-casting canopy and non-casting ground cover. Instance custom data selects the atlas cell. These cutouts rely on the locked camera direction. Terrain reads a unique patch in world coordinates. Stone and bark share one noise texture. Original scattered geometry is batched in 24 m cells so offscreen coastal and meadow instances can be culled. The three new batches still span the trial. Profile fill cost before extending them.

Stay on Compatibility through the paired M1 test. Forward+ could add screen-space occlusion and fog options but would change lighting, shader compilation and GPU cost simultaneously. Painted contact shading works for fixed foundations. It cannot follow moving actors.
