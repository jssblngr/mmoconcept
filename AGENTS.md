# Working on mmoconcept

Start with [current status](docs/project-status.md). Check the checkout, recent commits and local edits. Read only the topic pages and source needed for the task. The creator leads design and tests on a Mac. Codex handles engineering, design critique, verification and documentation.

- For class, healing, rescue or training design, read [creator decisions and Puddleopedia research](docs/puddleopedia.md). Distinguish verified sources, creator decisions and proposals. Check for a private reading copy when researching the reference.
- Challenge expensive or fragile choices. Explain the trade-off in plain language and suggest the smallest experiment that could resolve it. Protect discovery, character identity and movement feel. Distinguish creator decisions, prototype tuning and future proposals.
- Work within the requested milestone. Keep the zero-budget M1 Air target in mind. Record provenance and redistribution terms before adding third-party assets. Use original worldbuilding.
- Use the standard Godot 4.7.2 editor with GDScript in `game/`. Keep editor caches and export archives out of Git. Preserve tracked script UIDs.
- For gameplay changes, run the seven [headless suites](docs/playtesting.md) and sh tools/life.sh before and after. For shared play run sh tools/shared.sh on Linux using its isolated storage. Keep solo and server saves separate. Inspect a real render for visual changes when possible. Say what was actually tested and what still needs Mac playtesting.
- Preserve user edits. The established playtest workflow is GitHub Desktop pulling `main` and F5 in Godot. Follow current publication instructions, verify the remote revision when pushing, and report the commit and a short playtest route. ZIPs are unnecessary for routine updates.
- At milestone boundaries refresh status, record feedback separately from test results and update affected decisions or architecture. Keep the next handoff short.
