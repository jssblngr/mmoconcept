# Scope and technical direction

**Pre-production only.** Review combat rules, visual targets, engine choice and the first environment before approving implementation. The Clearing is a milestone label. All playtests below are future acceptance checks.

## Constraints

One creator and playtester working with Codex. Start with zero expenditure. Review asset licenses and record provenance before adoption. Consider purchases later only where they solve a demonstrated production problem.

Primary target is a fanless M1 MacBook Air with 16 GB unified memory, mouse and trackpad. Windows is secondary. At planning time approximately 13 GB of local storage remained. Keep the active checkout locally available outside iCloud-managed folders. Budget separately for imports, caches and exports. Avoid large asset packs while space is tight.

## Proposed sequence

M0 through M3 correspond to POC 0.1 through 0.4 respectively. Start with [Walking the Coast](coast.md).

| Milestone | Deliverable | Exit check |
| --- | --- | --- |
| M0 · The Clearing | One animated humanoid, coastal road, grass, trees, rocks, gentle elevation, ambient light and adjustable movement in a resizable or borderless Mac window | Navigate obstacles, turn and stop precisely on both devices. Verify sustained performance on the Mac. No combat required. |
| M1 · Contact combat | One enemy type, multiple opponents, Health, Balance, contact attacks, pursuit, disengagement and falling | Pass the [movement cases](movement.md). A practiced player can isolate an enemy and retreat to recover. |
| M2 · First expedition | One settlement, fields, woodland and a hidden location connected without loading screens | Complete a 15–30 minute outing, discover a teacher, change visible equipment, learn in the field, rescue a friendly character, depart and reload progress. |
| M3 · Multiplayer | Two clients, authoritative server, chat, sharing, persistence and reconnection | A fighter and healer can complete an encounter together and reconnect with consistent character state. |

For M2, start with one playable humanoid and two test characters covering Fighter and Healer. A second race is optional. Aim for five teachers, three enemy behaviors, a small inventory and visually distinct outfits. Use a friendly test character to demonstrate healing locally. Defer the full island, public accounts and large content catalogs.

## Technology and validation

Use Godot 4 with GDScript for the proof of concept, subject to validation. Pin the same stable release on both machines after approval. Compare footprint, animation workflow, Apple Silicon performance and headless testing before choosing. Target sustained 30 FPS minimum and 60 preferred. Measure after at least 30 minutes on the actual laptop and record resolution and scene load.

Keep simulation rules independent of rendering. The local prototype runs those rules locally. Local saves are untrusted development data. Before expanding M2 content, test contact movement with two clients under latency. For online play, clients send intentions and the server validates movement, combat, items and progression. Only trusted services write persistent state.

Start with one server process. Use stable identifiers and spatially limited updates. Treat thousands of distributed players as a future scaling question requiring load tests. No capacity claim yet.
