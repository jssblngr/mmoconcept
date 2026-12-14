# Session handoff

**Playable baseline · POC 0.25 · technical groundwork.** Movement and first combat have initial creator acceptance at 1ee22f3. The refactor matches the seeded Linux baseline at 1440734. The creator accepted the refactor on Mac at 8e038a6. The working title of the test area is The Clearing. The game has no final title. The creator has Godot 4.7.2 running on an M1 MacBook Air with 16 GB RAM and uses the [GitHub Desktop workflow](../README.md).

## What exists

A local, single-player 3D blockout. Walk north through the arch, turn right into a bristleback or continue up the safe centerline across the bridge. Two spiders chase, bite, disengage and return. Contact swings use Balance and show a short arc. R resets the encounter. No saves, character creator, trainer, healer, inventory, server or account system yet. The [art study](art.md) describes later visual targets.

## POC 0.26B.2 · environment ready for Mac review

The creator reported consistent 60 FPS before the art trial. For b271be7 the verdict was “Better, closer, warmer” with a considerable gap from the concept. No subsequent M1 performance or arch verification has been reported. See the [matched views and production notes](art.md#poc-026b2--the-eclipse-arch) and [Mac pass](playtesting.md). Four iterations explored a paved road, layered broadleaf canopy, weathering and eclipse relief with the original traveler. Grip remains deferred. Do not expand the terrain treatment yet.

**Open checks.** Updated environment performance on the M1, behavior in dense groups and multiplayer latency remain unmeasured. Direct pursuit can get stuck at walls. The prototype currently spends Balance and resolves the outcome immediately before showing the animation. Preserve that timing through the visual trial.

## Reusable opening prompt

> Continue jssblngr/mmoconcept from main. Read AGENTS.md and docs/project-status.md. Verify the checkout and baseline suites. Record my B.2 Mac FPS, arch and visibility feedback separately. If the environment is accepted, start 0.26C with one rigged orange-mantled traveler and in-place clips. Otherwise isolate the reported blocker first. Preserve camera, solid occlusion, movement, collision, attack timing, Balance and swing arc. Repeat the matched views and tests, update docs and push verified changes to main.
