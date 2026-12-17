# Development order

The [scope](scope.md) describes the larger game. This page orders the next experiments. One row can take multiple sessions. Rewritten on 17 December from the [0.37 review](review-0.37.md). Everything under "Next" is a proposal until the creator accepts it.

## Where we are

Movement, contact combat, contact healing, professions, the training ledger and the online world are built. Character models are paused by the creator's decision. The playable world is a small test area with two creatures and five teachers. The next work goes to the world, creatures, progression and exploration.

**Numbering.** 0.37 is the character work and is closed. New milestones start at 0.38. Patch numbers (0.38.1) are for follow-ups to a milestone, not for new features.

## Next · proposed order

| Milestone | First useful result | Why here |
| --- | --- | --- |
| **0.38 — Stakes and plain-text content** | Departure costs progress toward the lesson in training, as an adjustable value. Residents' words, items, teachers and creature definitions move into readable data files with a check that catches typos. Tool terms for generated assets are recorded. | Small. Gives rescue a reason, and every later milestone adds content faster. |
| **0.39 — World workshop** | The creator builds one 64 m test tile in the Godot editor without code, presses F5 and walks it. The server loads the same tile as plain data. Sharing regions come from the map. | The world rebuild depends on it. See the notes below. |
| **0.40 — The new west, in grey** | A rough, walkable town and the walk east at about 1.2 km square: centre, four quarters, dock, farms, east field, river crossings, forest edge. Timed on the Mac. Teachers, the well and shops move in. Kettlewick and Gullcross retire. | Distances and sightlines are cheap to change before dressing. |
| **0.41 — Things that live there** | Four to six creatures defined in data, each with a different habit: a pack, a coward that flees, a slow heavy hitter one fighter can't hold alone, a swarm at a den, something that only comes out at dusk. Placed in bands of rising danger away from town. Simple placeholder shapes are acceptable. | Ends the hidden level cap. Gives a pair of players something they need each other for. |
| **0.42 — Teachers worth finding** | Twelve to fifteen teachers, several hidden in the new region. Qualitative progress remarks from teachers. Gains fade according to combat training, not practice per species. Stronger raises for Healers. A first untraining trial. | The prompt's "huge variety of trainers" and discovery through training. |
| **0.43 — A shared discovery** | One encounter in the spirit of [The Tidal Gate](art/concepts/README.md): one player learns something that changes what a companion does, and both see the result. | The vision's model for cooperative play, untested so far. |
| **0.44 — Dressing the west** | The grey region gets its ground, props, light and a first pass of ambience sound if accepted. | Looks come after layout is proven. |
| **0.45 — Makers** | One gathering and one crafting profession open to everyone, with a real source and sink. | The prompt's shared professions, started small. |
| **0.46 — Private alpha** | Spatial grid and delta snapshots toward 100 players, SQLite, an operational review, then invite a small group. | Only worth doing once there's a world to invite people into. |

0.41 doesn't depend on the workshop. Creature definitions and behaviours are independent of the map. If the workshop takes longer than hoped, start 0.41 on the current map and move the dens later.

## Parked, with what would bring each back

| Topic | Bring it back when |
| --- | --- |
| Character model quality, the two F7 trials | The west is dressed and creatures are in. Decide then between the wardrobe pipeline and painted maps. |
| Thoom, Ghorak Zo, Fen'Neko bodies | Same. The concept sheets hold the likeness. |
| Character creator | Before the private alpha. |
| Modelled creatures | After 0.41 settles which creatures stay. |
| Advanced classes, sub-jobs, Mystic | After 0.42 shows how deep two professions go with fifteen teachers. |
| Library study | After the private alpha shows how often people return. |
| The marsh, northern forests, passes | One region at a time after 0.44. |

## Workshop notes for 0.39

These amend the accepted direction below.

- **Tiles from the first day.** The map saves as a grid of tiles of about 64 m. The client loads nearby tiles. The server loads a data file per tile with footprints, heights, water, named regions, dens and residents, and builds no visuals.
- **Plain editor first.** Start with no custom panel. A tile is an ordinary scene. Props are dragged from the file browser and bring their collision footprint. The ground is a painted image. An export step writes the server data. Add panel features only where this proves too slow for the creator.
- **Names in data.** Every place, people and creature name lives in a data file, so the world can be renamed in one edit.
- **Exit check.** The creator builds and changes a tile alone. Two clients straddle a tile edge with unchanged steering, speech, healing and pursuit. Server memory is measured against today's roughly 200 MB.

## Geography reference for 0.40

Follow the [0.35 geography study](0.35-world-geography.md) and the two [saved maps](maps/). Keep the bones: a west-coast town with a west-facing dock, north, south, east and west quarters around a centre, farms on three sides, an east field in northern and southern halves, a river with distinct crossings and dense forest beyond. Whether the names and setting are Clan Lord's or our own is an [open creator decision](review-0.37.md#decisions-for-you).

## Earlier milestones

0.25 through 0.36 are built. 0.33 and 0.34 are playtested, 0.35 had a first pass, and 0.36 had its first online playtest. 0.36.2 (race online), 0.36.3 (Training Ledger) and 0.37 (characters) followed and await Mac review.

| Milestone | First useful result |
| --- | --- |
| 0.31 — The First Settlement (accepted) | Kettlewick, scarce materials, teachers, care, persistent condition and diagonal camera |
| 0.32 — A Shared World | Two clients, authoritative hunt, solid travelers, conversation and reconnect. Mac multiplayer confirmed, chat follow-up pending |
| 0.33 — The First Healer | Implemented · moonstone care, self-care, light rescue and support credit |
| 0.34 — Character Identity | Implemented · permanent profession choice, distinct silhouettes and Balance curves |
| 0.35 — The First Expedition | Implemented · two crossings, field rescue, a way home and clothing slots |
| 0.36 — The Online World | Implemented · accounts, encrypted internet play, an always-on server, standalone clients, player list, selection, sharing and rescue messages |
| 0.36.3 — Training Ledger | Implemented · portable lessons, three sets, hidden progress |
| 0.37 — Characters | Implemented · six wardrobe bodies and two trial bodies. Paused. |

## Creator tools · accepted direction from the [0.36 review](review-0.36.md)

**Creator decisions.** You should be able to build areas yourself before you design the final world. Placed assets should bring their own collision automatically. Residents, dialogue and items should be editable through files or an interface rather than code. Modelled creatures come later, not first.

| Order | Tool | First useful result |
| --- | --- | --- |
| 1 | **World workshop** | Build one test valley of about 60 × 60 m beside the current map, without writing code, and play it with F5 |
| 2 | **Content you can edit** | Change a resident's words or an item's name, press F5 and see it, with a check that catches mistakes |
| 3 | **Modelled creatures** | A rigged bristleback replaces the sphere version at play zoom |

**Proposal · the workshop lives inside the Godot editor, not as a separate application.** Clan Lord's editor placed images and needed go/no-go masks painted by hand. Ours would do the same job with less work.

- **Why inside Godot.** The editor you already open for F5 has panning, zoom, undo, saving and a live 3D view. A separate application would need all of those built and maintained. A small panel in the editor can add what's missing: a shelf of ready-made assets, ground painting, and buttons for dens, residents, regions and spawn points.
- **Collision comes with the asset.** Each prop records a footprint (a circle, or a few for long walls) taken from the base of its model when it's imported. Drop a cottage and it blocks movement. Optional settings can override this, such as making ivy walk-through or a log only partly solid.
- **Ground and no-go areas are painted.** Grass, earth, cobbles and sand are painted with a brush, along with water and cliffs, which block movement. This is the same idea as Clan Lord's mask, but painted onto the ground you see rather than kept as a separate image.
- **One file for both ends.** Saving writes the area as a scene plus a small data file of footprints, heights and named regions. The server loads only the data file, so it stops building the visuals and uses less memory. The sharing regions come from the map rather than from code.
- **Smallest experiment.** Build the panel just far enough for the test valley: place five existing assets, paint two ground types and one water edge, mark a den and a region. Judge it by how quickly you can build and change the valley, not by how it looks.

## Clothing decisions for 0.35

Shirts, pants and boots are independent. Healers alone receive white linen. Fighters gain no clothing on initiation. Existing owners keep all garments. New mantle access follows the return from Thornwood. See [the experiment](decisions.md#035--the-first-expedition).

## Session references

- [Combined 0.33 and 0.34 implementation prompt](0.33-0.34.md)
- [0.35 geography, saved maps and player cartography test](0.35-world-geography.md)
- [Puddleopedia design review and earlier expedition proposal](Kettlewick-research.md)

## Accepted · POC 0.25 technical groundwork

**Goal.** A future healer or second creature type can reuse the simulation without copying the spider encounter. Players should notice no change.

1. Run the original route and combat suites. Add regression tests for two nearby targets, seeded outcomes and independence of state across encounters and resets.
2. Separate current player resources from their tuning. Give the existing bristleback a reusable definition and per-instance state. Keep spawn positions in the encounter. Keep values and random draw order stable.
3. Make one fixed simulation step callable with a heading, toggle state and elapsed time without a camera, HUD or input device. Preserve collision and combat order. Have rendering consume the resulting state. Keep F3 useful for inspecting changes.
4. Verify both original suites and new tests. Compare identical seeded input sequences before and after, including position, chosen target, health, Balance and attack timing. Verify R resets both the simulation and displayed state. Document the resulting ownership and any differences.

Stop at behavior parity. Avoid new gameplay, general-purpose frameworks, a save schema, network services or a rendering rewrite. If a smaller change suffices, explain why.

Automated parity passed on Linux. Creator confirmed unchanged feel on Mac at 8e038a6.

