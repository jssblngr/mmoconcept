# Session handoff

**Playable baseline · POC 0.25 · technical groundwork.** Movement and first combat have initial creator acceptance at 1ee22f3. The refactor matches the seeded Linux baseline at 1440734. Mac confirmation is pending. The working title of the test area is The Clearing. The game has no final title. The creator has Godot 4.7.2 running on an M1 MacBook Air with 16 GB RAM and uses the [GitHub Desktop workflow](../README.md).

## What exists

A local, single-player 3D blockout. Walk north through the arch, turn right into a bristleback or continue up the safe centerline across the bridge. Two spiders chase, bite, disengage and return. Contact swings use Balance and show a short arc. R resets the encounter. No saves, character creator, trainer, healer, inventory, server or account system yet. The [art study](art.md) describes later visual targets.

## Next session · proposed visual production trial

Review the [short Mac pass](playtesting.md) first. Record creator feedback separately. If feel holds, agree on a tiny visual trial from the [roadmap](roadmap.md). Measure the current scene on the M1 before investing in art. Keep the combat arc, fixed camera and movement unchanged.

**Open checks.** Sustained performance on the M1, behavior in dense groups and multiplayer latency remain unmeasured. Direct pursuit can get stuck at walls. The prototype currently spends Balance and resolves the outcome immediately before showing the animation. Preserve that timing during the refactor.

## Reusable opening prompt

> Continue jssblngr/mmoconcept from main. Read AGENTS.md and docs/project-status.md, verify the checkout and run the baseline tests. Review my Mac regression feedback and propose the smallest zero-budget visual trial with measurable M1 costs before producing assets. Challenge scope creep, preserve accepted game feel, test the result and update the handoff. Push verified changes to main and give me the commit and a short Mac playtest.
