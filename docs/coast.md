# Walking the Coast · POC 0.1

**Approved for prototyping.** Godot 4.7.2 with GDScript. The first version uses temporary geometry and a joint-animated traveler. See [run instructions](../README.md).

![The Clearing, with a road north across a stream and an overlook to the west](art/clearing.png)

## A first walk

Start facing the arch. Leave enough open grass on either side to try wide turns before approaching the broken walls. Beyond them, the stream narrows the route to a single bridge. On the far bank, the broad road leads into pines. A break in the trees reveals a sliver of sea and a faint track west. The reward for following it is a view of the waterfall. No quest marker or interaction system is needed.

## Layout for the first build

Use one continuous scene approximately 100 × 100 m including scenery. North is up. Positions are approximate metres east and north from the southwest corner. The map guides placement. Tune distances after measuring how much ground fits on screen.

| Landmark | East, north | Design purpose |
| --- | --- | --- |
| Start | 50, 22 | Safe open turning space with the arch visible at default zoom |
| Old Arch | 50, 27 | Test passing beneath a solid overhead span |
| Broken walls | 42–58, 30–48 | Glance off corners, test sliding and return to the road through gaps |
| Footbridge | 50, 55 | Aim for 3 m of clear width. Blend both ends into the banks without a step |
| Fork | 52, 63 | Contrast the rising northern road with the flatter eastern track |
| Grove | 50, 79 | Climb about 3 m from the bridge. Keep trees visible as the traveler passes behind them |
| Overlook | 11, 73 | Follow a subtle trail west. Keep the ledge safe. Curve the trail south toward the falls if needed |

Block the stream outside the bridge, cliff edges, trunks, walls and steep rocks. Allow travel through grass and flowers. Reserve the south, north and east approaches for town, deep woods and fields. Close them temporarily with visible obstacles. Extend scenery past boundaries to keep the camera centered. The bridge is a deliberate precision test. Revisit the single crossing before adding multiplayer collision.

## Implementation plan after approval

1. Confirm a shared stable Godot 4 version, native Apple Silicon launch and headless test support. Record baseline disk use and frame time. Build the route in simple shapes with a placeholder avatar.
2. Convert mouse or trackpad position into steering direction, requested speed and toggle state. Run acceleration, coasting and collision in fixed physics steps. Feed the resulting position to the camera and animation. Keep zoom independent of steering sensitivity. Expose tuning values together.
3. After steering feels good, add a temporary animated humanoid with an orange mantle, simple foliage, fixed late-afternoon light and readable water. Add ambience only if a suitable licensed recording is available. Use a developer overlay for movement state and performance.

## Acceptance checklist

Run on the M1 Air with both input devices. Record build, resolution, device, frame rate and issues. Automated Linux checks cover the route and motion. The manual Mac checks below remain open.

- [ ] Launch into the clearing. Switch between resizable window and borderless fullscreen without losing cursor alignment.
- [ ] Toggle once and steer without holding. Move from rest to a walk to a run and back smoothly. Lifting a finger from the trackpad leaves steering unchanged.
- [ ] At matched speed, toggle off and coast to rest. Repeat with deliberate centering and verify a shorter stop. Compare stopping distances at 30 and 60 FPS.
- [ ] Cross the bridge in both directions at walking and running speed. Slide along a wall without sticking. Verify blocked routes cannot be crossed.
- [ ] Reach the grove, find the overlook and return without loading, camera jumps or disappearing scenery. Verify the character remains centered even when hidden at both zoom limits.
- [ ] Check idle, walk and run transitions. The creator can comfortably weave around obstacles and stop at a chosen spot on both devices.
- [ ] Run the route for 30 minutes at 1280 × 720 internal resolution. Record sustained performance after warmup, targeting at least 30 FPS with 60 preferred. Repeat at 1080p if practical.

Defer combat to 0.2, gear, training and local saves to 0.3, and shared play to 0.4. No town, live services or full HUD in this build. See [roadmap](scope.md), [movement rules](movement.md) and [visual targets](art.md).
