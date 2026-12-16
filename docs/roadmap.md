# Development order

The [scope](scope.md) describes the larger game. This page orders the next experiments. One row can take multiple sessions.

## Accepted · POC 0.25 technical groundwork

**Goal.** A future healer or second creature type can reuse the simulation without copying the spider encounter. Players should notice no change.

1. Run the original route and combat suites. Add regression tests for two nearby targets, seeded outcomes and independence of state across encounters and resets.
2. Separate current player resources from their tuning. Give the existing bristleback a reusable definition and per-instance state. Keep spawn positions in the encounter. Keep values and random draw order stable.
3. Make one fixed simulation step callable with a heading, toggle state and elapsed time without a camera, HUD or input device. Preserve collision and combat order. Have rendering consume the resulting state. Keep F3 useful for inspecting changes.
4. Verify both original suites and new tests. Compare identical seeded input sequences before and after, including position, chosen target, health, Balance and attack timing. Verify R resets both the simulation and displayed state. Document the resulting ownership and any differences.

Stop at behavior parity. Avoid new gameplay, general-purpose frameworks, a save schema, network services or a rendering rewrite. If a smaller change suffices, explain why.

Automated parity passed on Linux. Creator confirmed unchanged feel on Mac at 8e038a6.

## Accepted and proposed follow-ups

The creator accepted the 0.26 art foundations, 0.30 hunt and 0.31 settlement. 0.33 and 0.34 are playtested. 0.35 is in playtest. 0.36 is implemented and awaits its first online playtest. Later rows are proposals, renumbered because the online work came first.

| Milestone | First useful result |
| --- | --- |
| 0.31 — The First Settlement (accepted) | Kettlewick, scarce materials, teachers, care, persistent condition and diagonal camera |
| 0.32 — A Shared World | Two clients, authoritative hunt, solid travelers, conversation and reconnect. Mac multiplayer confirmed, chat follow-up pending |
| 0.33 — The First Healer | Implemented · moonstone care, self-care, light rescue and support credit |
| 0.34 — Character Identity | Implemented · permanent profession choice, distinct silhouettes and Balance curves |
| 0.35 — The First Expedition | Implemented · two crossings, field rescue, a way home and clothing slots |
| 0.36 — The Online World | Implemented · accounts, encrypted internet play, an always-on server, standalone clients, player list, selection, sharing and rescue messages |
| 0.37 — Beyond Kettlewick | Extend discovery past a known landmark |
| 0.38 — A Living Economy | Test a repeatable source and sink with real participants. SQLite becomes worthwhile once players trade. |
| 0.39 — Community | Make finding and meeting a familiar traveler easier |
| 0.40 — Scale and Private Alpha | Spatial interest grid and delta snapshots toward 100 players, then invite a small group after an operational review |

## Clothing decisions for 0.35

Shirts, pants and boots are independent. Healers alone receive white linen. Fighters gain no clothing on initiation. Existing owners keep all garments. New mantle access follows the return from Thornwood. See [the experiment](decisions.md#035--the-first-expedition).

## Session references

- [Combined 0.33 and 0.34 implementation prompt](0.33-0.34.md)
- [0.35 geography, saved maps and player cartography test](0.35-world-geography.md)
- [Puddleopedia design review and earlier expedition proposal](Kettlewick-research.md)
