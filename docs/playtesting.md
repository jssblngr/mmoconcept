# Playtests and regression checks

## Creator feedback

| Revision | Observation and response |
| --- | --- |
| c238d9c | The first screenshot felt too overhead. Lowered the camera and recalibrated steering. Movement felt good in play. |
| 643bd2e | Disappearing scenery was distracting. Keep the scene intact even when the traveler is hidden. |
| 3982c10 | Balance felt good. The player wanted a little more contact persistence and clearer swing feedback. |
| 1ee22f3 | Added light grip, target preference and a visible swing arc. Creator liked the result as a starting point. Preserve it through 0.25. |

## Automated baseline

From the repository root with Godot 4.7.2 on PATH, run these commands.

```sh
cd game
godot --headless -s tests/route.gd
godot --headless -s tests/combat.gd
```

Both suites passed on Linux at gameplay revision 1ee22f3. Require successful exit, the corresponding zero-failure summary and no script errors. Route checks include camera alignment, scenery, controls, traversal and reset. Combat checks include contact, cadence, exhaustion, grip, misses, release, retreat, falling and the safe road. Tests do not measure subjective feel or display performance.

## Short Mac regression pass

1. Pull main and run with F5. Walk north at different cursor distances using mouse and trackpad. Coast, then compare with centering. Walk behind the arch.
2. Approach the first spider to the right. Hold contact with small cursor deviations. Watch for one arc per swing. Look for the pause after four uninterrupted swings. Misses still spend Balance.
3. Steer sideways, then retreat. Stand still and confirm no automatic response. Compare recovering Balance with persistent Health loss.
4. Let the traveler fall, press R, then follow the road center across the bridge. Check both zoom limits. Confirm the second spider on the left is optional.

For longer tests record commit, device, resolution, zoom, F3 frame rate after 30 minutes and steps to reproduce issues. Target 30 FPS sustained, 60 preferred. See [coast checklist](coast.md) for remaining manual checks.
