# Session handoff

**Playable baseline · POC 0.2 · gameplay commit 1ee22f3.** Movement and first combat have initial creator acceptance. The working title of the test area is The Clearing. The game has no final title. The creator has Godot 4.7.2 running on an M1 MacBook Air with 16 GB RAM and uses the [GitHub Desktop workflow](../README.md).

## What exists

A local, single-player 3D blockout. Walk north through the arch, turn right into a bristleback or continue up the safe centerline across the bridge. Two spiders chase, bite, disengage and return. Contact swings use Balance and show a short arc. R resets the encounter. No saves, character creator, trainer, healer, inventory, server or account system yet. The [art study](art.md) describes later visual targets.

## Next session · POC 0.25

Preserve the accepted controls and Balance feel while separating player state and tuning from the encounter. Start with [architecture](technical-architecture.md), the [acceptance criteria](roadmap.md) and [tests](playtesting.md). Inspect actual source before deciding how many files to change. The main risk is accidentally changing the order of movement, contact selection and resource spending.

**Open checks.** Sustained performance on the M1, behavior in dense groups and multiplayer latency remain unmeasured. Direct pursuit can get stuck at walls. The prototype currently spends Balance and resolves the outcome immediately before showing the animation. Preserve that timing during the refactor.

## Reusable opening prompt

> Continue jssblngr/mmoconcept from main. Read AGENTS.md and docs/project-status.md, verify the checkout and run the baseline tests. Implement the next milestone in docs/roadmap.md within its acceptance criteria. Challenge scope creep, preserve accepted game feel, test the result and update the handoff. Push verified changes to main and give me the commit and a short Mac playtest.
