# Session handoff

**Playable baseline · POC 0.25 · technical groundwork.** Movement and first combat have initial creator acceptance at 1ee22f3. The refactor matches the seeded Linux baseline at 1440734. The creator accepted the refactor on Mac at 8e038a6. The working title of the test area is The Clearing. The game has no final title. The creator has Godot 4.7.2 running on an M1 MacBook Air with 16 GB RAM and uses the [GitHub Desktop workflow](../README.md).

## What exists

A local, single-player 3D study with one skinned traveler and an art trial along the road. Walk north through the arch, turn right into a bristleback or continue up the safe centerline across the bridge. Two spiders chase, bite, disengage and return. Contact swings use Balance and show a short arc. R resets the encounter. No saves, character creator, trainer, healer, inventory, server or account system yet. The [art study](art.md) describes later visual targets.

## POC 0.26B.2 · environment direction accepted

The creator reported consistent 60 FPS before the art trial. For b271be7 the verdict was “Better, closer, warmer” with a considerable gap from the concept. The creator approved the scenery at 351b606. The later d559b49 Mac report covers both the arch and frame rate. See the [matched views and production notes](art.md#poc-026b2--the-eclipse-arch) and [Mac pass](playtesting.md). Four iterations explored a paved road, layered broadleaf canopy, weathering and eclipse relief with the original traveler. Grip remains deferred. Do not expand the terrain treatment yet.

**Open checks.** Behavior in dense groups and multiplayer latency remain unmeasured. Direct pursuit can get stuck at walls. The prototype currently spends Balance and resolves the outcome immediately before showing the animation. Preserve that timing through the visual trial.

## POC 0.26C.1 · traveler refinement awaiting review

The creator reported stable 60 FPS on M1 and no remaining arch issues at d559b49. See [separate feedback and measurements](playtesting.md). Preserve the environment and solid occlusion. No measured performance problem calls for further tuning.

The creator requested a more refined face and hair. Review the [new portrait and matched motion](traveler.md#poc-026c1--portrait-and-stride) and check the traveler in play. Keep the waist free of bags and straps. Character approval is pending.

## Next pass

Start from main and run all four suites. Record the creator’s verdict on the revised traveler. If accepted, try one replacement garment in Blender on the same rig and check all six clips before considering runtime swaps. Preserve the environment, camera, movement, collision, Balance, timing and arc. Keep grip tuning deferred.
