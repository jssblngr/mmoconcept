# Session handoff

**Playable baseline · POC 0.25 · technical groundwork.** Movement and first combat have initial creator acceptance at 1ee22f3. The refactor matches the seeded Linux baseline at 1440734. The creator accepted the refactor on Mac at 8e038a6. The working title of the test area is The Clearing. The game has no final title. The creator has Godot 4.7.2 running on an M1 MacBook Air with 16 GB RAM and uses the [GitHub Desktop workflow](../README.md).

## What exists

A local, single-player 3D study with one skinned traveler and an art trial along the road. Walk north through the arch, turn right into a bristleback or continue up the safe centerline across the bridge. Two spiders chase, bite, disengage and return. Contact swings use Balance and show a short arc. R resets the encounter. No saves, character creator, trainer, healer, inventory, server or account system yet. The [art study](art.md) describes later visual targets.

## POC 0.26B.2 · environment direction accepted

The creator reported consistent 60 FPS before the art trial. For b271be7 the verdict was “Better, closer, warmer” with a considerable gap from the concept. The creator approved the scenery at 351b606. No subsequent M1 performance or arch verification has been reported. See the [matched views and production notes](art.md#poc-026b2--the-eclipse-arch) and [Mac pass](playtesting.md). Four iterations explored a paved road, layered broadleaf canopy, weathering and eclipse relief with the original traveler. Grip remains deferred. Do not expand the terrain treatment yet.

**Open checks.** Updated environment performance on the M1, behavior in dense groups and multiplayer latency remain unmeasured. Direct pursuit can get stuck at walls. The prototype currently spends Balance and resolves the outcome immediately before showing the animation. Preserve that timing through the visual trial.

## POC 0.26C · first traveler ready for review

See the [actual frames, motion and asset record](traveler.md). The creator removed the satchel and wants simple replaceable clothing. The generator has named groups on one rig. Runtime swaps are deferred. Review the character in motion before committing to the next outfit. M1 performance, arch flicker and character approval are **open**. Do not extend the landscape or tune grip.

## Reusable opening prompt

> Continue jssblngr/mmoconcept from main. Read AGENTS.md, docs/project-status.md and docs/traveler.md. Check the checkout and all four suites. Record my 0.26C character, arch and sustained M1 results separately. Prioritize a reproducible performance or visibility problem first. Otherwise refine the weakest observed movement or garment deformation in matched Godot clips. If accepted, test one replacement garment on this rig in Blender before designing runtime equipment. Preserve the environment, camera, solid occlusion, collision, movement, Balance, swing timing and arc. Update documentation, commit, push main and verify the remote.
