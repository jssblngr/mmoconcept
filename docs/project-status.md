# Session handoff

**Playable baseline · POC 0.25 · technical groundwork.** Movement and first combat have initial creator acceptance at 1ee22f3. The refactor matches the seeded Linux baseline at 1440734. The creator accepted the refactor on Mac at 8e038a6. The working title of the test area is The Clearing. The game has no final title. The creator has Godot 4.7.2 running on an M1 MacBook Air with 16 GB RAM and uses the [GitHub Desktop workflow](../README.md).

## What exists

A local, single-player 3D blockout. Walk north through the arch, turn right into a bristleback or continue up the safe centerline across the bridge. Two spiders chase, bite, disengage and return. Contact swings use Balance and show a short arc. R resets the encounter. No saves, character creator, trainer, healer, inventory, server or account system yet. The [art study](art.md) describes later visual targets.

## POC 0.26 · environment ready for Mac review

Creator approved the [production trial](art.md#poc-026-production-trial) and reported 60 FPS consistently on the baseline. The new road, meadow, fir, shale, walls and fitted arch are playable. Review them with the existing traveler. Recheck arch artifacts, contact visibility and sustained FPS on Mac. Grip tuning remains deferred.

**Open checks.** Updated environment performance on the M1, behavior in dense groups and multiplayer latency remain unmeasured. Direct pursuit can get stuck at walls. The prototype currently spends Balance and resolves the outcome immediately before showing the animation. Preserve that timing through the visual trial.

## Reusable opening prompt

> Continue jssblngr/mmoconcept from main. Read AGENTS.md and docs/project-status.md, verify the checkout and run the baseline tests. Review my environment feedback and the matched views in docs/art.md. If accepted, start POC 0.26C with one rigged orange-mantled traveler. Preserve camera, collision, timing, Balance, movement and the swing arc. Keep the same test views for comparison.
