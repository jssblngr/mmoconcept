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

## In progress and proposed follow-ups

| Session focus | Smallest useful result |
| --- | --- |
| [0.26 Visual production trial](art.md#poc-026-production-trial) | B.2 scenery and revised traveler accepted as foundations. Rear cloak clearance still needs Mac review. |
| [0.30 First hunt](project-status.md) | Local practice, two wearable slots, saves, repeatable hunts and the font ready for a combined Mac pass. |
| 0.3.1–2 Character and equipment | Named local character, Fighter and Healer test profiles, Spirit, versioned local save and one visible outfit swap that survives reload. |
| 0.3.3 Training | Discover one teacher, select a lesson, earn advancement outdoors, receive qualitative feedback and return for instruction. |
| 0.3.4 Healing | Restore an injured ally by contact, trade Spirit and Health, then test revival versus departure. |
| 0.4 Multiplayer | Two clients share an authoritative encounter. Validate movement under latency, contribution, reconnect and state consistency. |

Before producing a settlement and many encounters, test two-client movement under latency. A small feasibility test can move earlier if contact synchronization affects simulation design. Defer the full world, economy and advanced classes.
