# Architecture at POC 0.2

The standard Godot project lives under [game](../game). The entry point is [coast.tscn](../game/coast.tscn). Most objects are created at runtime, so the editor scene tree alone shows little.

## Ownership today

| File | Role |
| --- | --- |
| [coast.gd](../game/coast.gd) | Scene setup, procedural traveler, input, physics orchestration, swing animation, camera, reset and debug display. |
| [motion.gd](../game/motion.gd) | Position, velocity, steering, inertia and collision. Map coordinates increase east and north. World coordinates are east, elevation and negative north. Screen up maps to north. |
| [landscape.gd](../game/landscape.gd) | Seeded geometry and elevation. Populates motion's circle obstacles. Channel and bridge constraints live in motion. |
| [encounter.gd](../game/encounter.gd) | Player resources, tuning constants, nested spider state, target selection, pursuit, combat random draws and event messages. |
| [bristleback.gd](../game/bristleback.gd) | Builds and animates one spider model from simulation state. |
| [hud.gd](../game/hud.gd) | Draws gauges, event messages and fallen prompt from the encounter reference. |

## Order matters

1. The physics callback samples cursor offset. Motion corrects the heading for pitch while speed uses distance relative to viewport height.
2. Encounter.move damps lateral drift toward the previous opponent only during active steering. Motion integrates velocity and constrains displacement. Pressure can continue while displacement is blocked.
3. Encounter.step updates timers and Balance, uses heading while active or remaining velocity while coasting, advances spiders, resolves contact and selects a target. One eligible swing spends Balance before the hit roll. Surviving spiders can then bite.
4. Scene and HUD present the result. A swing arc plays on hits and misses. The camera follows the traveler independently of scenery. R replaces the encounter, rebinds the HUD and resets motion and pose.

## Refactor seams

The two simulation scripts already extend RefCounted. Preserve that headless path. The scene currently calls movement and combat separately, and landscape setup owns obstacle registration. Keep the same collision data available to tests. The combat suite creates motion without landscape obstacles, so it cannot by itself prove route parity in a populated scene.

For [0.25](roadmap.md) isolate mutable actor data from shared definitions and test fixed inputs. Later a server can validate intentions and own outcomes and persistence. Treat future local saves as untrusted. No network transport or database has been selected.
