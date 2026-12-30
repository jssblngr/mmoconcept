# Development order

The [scope](scope.md) describes the larger game. This page orders the next experiments. One row can take multiple sessions. Rewritten on 17 December from the [0.37 review](review-0.37.md). The order under "Next" was condensed and agreed with the creator the same day. Contents of each checkpoint remain proposals until built and played.

## Where we are

Movement, contact combat, contact healing, professions, the training ledger and the online world are built. Character models are paused by the creator's decision. Since 0.38c the playable world is a grey-box region of about 1.2 km square built from workshop tiles, with five teachers. Since 0.39 it has eight kinds of creature in 20 variants; since 0.40 thirteen teachers, concealed ways and one shared discovery at the lagoon. The next work goes to the world, creatures, progression and exploration.

**Numbering.** 0.37 is the character work and is closed. New milestones start at 0.38. Patch numbers (0.38.1) are for follow-ups to a milestone, not for new features.

## Next · order agreed with the creator on 17 December

Condensed at the creator's request. Each milestone has checkpoints. A checkpoint goes to `main` and gets a short Mac route, so a milestone can be large without stacking up unreviewed work.

| Milestone | Checkpoints | Done when |
| --- | --- | --- |
| **0.38 — The New West** | **a. Stakes and plain-text content.** Departure costs progress toward the lesson in training, as an adjustable value. Residents' words, items, teachers, creature definitions and all place and people names move into readable data files with a check that catches typos. **b. World workshop.** The creator builds one 64 m tile in the Godot editor without code and walks it. The server loads the same tile as plain data. *Status: built on Linux, awaiting the creator's Mac review ([guide](workshop.md), [status](project-status.md)).* **c. The west in grey.** A rough walkable town and the walk east at about 1.2 km square: centre, four quarters, dock, farms, east field, river crossings, forest edge. Teachers, the well and shops move in. Kettlewick and Gullcross retire. *Status: built on Linux, awaiting the creator's Mac review: 19 × 19 tiles around the town of Tallowquay, the only world for solo and online play ([overview](art/west-overview.png), [status](project-status.md)).* | The creator has timed the walk from the town centre to the trees on the Mac and can change the layout alone. |
| **0.39 — Things That Live There** | Six to eight base creatures defined in data, each with a different habit: a pack, a coward that flees, a slow heavy hitter one fighter can't hold alone, a swarm at a den, something that only comes out at dusk. Each base creature has two or three variants with their own colour, size and strength, placed in bands of rising danger away from town. Gains fade according to combat training rather than practice per species. Simple placeholder shapes. *Status: built on Linux, awaiting the creator's Mac review ([status](project-status.md)): eight kinds and 20 variants with six habits (skittish, territorial, pack, ambusher, roamer, sentinel), 91 creatures in 44 dens, the slaughter rule. Not built from this list: a swarm, and anything that keeps to dusk (the dusk stoat is only a name; creatures don't follow the time of day yet). The sentinel mossbacks are the slow heavy hitters. Whether a pair meets something neither can handle alone (the elder mossback, the gloam hounds) has not been played.* | A veteran of the near fields still finds something further out that teaches, and a pair meets something neither can handle alone. |
| **0.40 — Teachers and a Shared Discovery** | Twelve to fifteen teachers, several hidden in the region. Qualitative progress remarks. Stronger raises for Healers. A first untraining trial. One encounter in the spirit of [The Tidal Gate](art/concepts/README.md), where one player learns something that changes what a companion does. A hidden teacher is a natural reward for it. *Status: built on Linux, awaiting the creator's Mac review ([status](project-status.md)): thirteen teachers and an unteacher (six hidden by place or condition), ten new skills, remarks in words, a five-slot ledger showing words, two Pathfinding ways, falls with depth and Healers raising together, untraining with a growing loss, and the lagoon (two stones, a spring and a causeway to a hidden teacher; it cannot be opened alone). Not built: the exchange-at-a-loss teachers (written up as a proposal), a creature study for families other than hounds, a sentinel-guarded cache. In the lagoon one player's discovery changes what a companion can do only through the spring (a Healer sets the tide so everyone can cross); nobody has played it.* | Two players find a teacher that neither would have found alone. |
| **0.41 — Makers** | **a. The profession map.** *Accepted 20 December:* [Crafting Profession Map & Horizontal Equipment](crafting-and-equipment.md) (7 guilds, horizontal forever-worn weapons/armour, gentle cross-guild maintenance, 2-craft focus rule). **b. First proof.** Lumberjack/Woodworking + Blacksmithing chain (crafted arrows & Woodcutter's Axe) built and played. **c. The specification.** *Accepted 23 December, with a push for engaging mechanics:* [Makers](crafting/README.md) covers all seven guilds, materials, the economy and the order of guild sessions. A cage lantern replaces arrows in the first proof, since nobody can use a bow yet. **d. Building.** *Under way:* [packages](crafting/build.md#packages) and [progress](crafting/progress.md). Fishing, felling and the forge first. | The creator accepts the map, and one made item changes hands between two players. |
| **0.42 — Private alpha** | Spatial grid and delta snapshots toward 100 players, SQLite, an operational review, then invite a small group. | A small invited group plays for a week. |

**Since then** (22 December): 0.43 to 0.46 brought the village to life, water and tides, dark nights and a cave. 0.48 [paced growth over years](decisions.md#048--growing-over-years). 0.49 dug [the Redjaw Hive](project-status.md), the first large dungeon, on `main` since 0.54. The land we have lasts to about 1,500 to 2,000 ranks, so new country with stronger creatures belongs somewhere after the private alpha.

**Dressing the west is not a milestone.** Ground, props and light are the creator's ongoing work in the workshop from 0.38b onward, with help on request. Art work with no end point is what stalled the character models. A small ambience sound test can ride along if accepted.

**Variants.** A variant must look different in a way a player can learn, because numbers stay hidden. Colour and size are the tell. Where it's cheap, give the stronger variant a small change of habit too, so it isn't only the same fight with more Health.

0.39 doesn't depend on the workshop. Creature definitions and behaviours are independent of the map; dens are markers on the tiles, so new kinds go into creatures.json and onto den markers.

## Parked, with what would bring each back

| Topic | Bring it back when |
| --- | --- |
| Character model quality, the two F7 trials | The west is dressed and creatures are in. Decide then between the wardrobe pipeline and painted maps. |
| Remaining peoples | Same. A frog people replaces the Thoom. The highland and feline peoples need our own names. |
| Character creator | Before the private alpha. |
| Modelled creatures | After 0.39 settles which creatures stay. |
| Advanced classes, sub-jobs, Scholar | Designed in [The Penobay Reach Class Web](class-web-progression.md); stage after 0.40/Makers and the surface redesign. |
| Music system (instruments & melodies) | Creator to provide specifications; start small (few CC0 instruments + simple melody playback) for tavern roleplay and the hidden Herald path. |
| Study (rest offline, learn slowly) | A small part is built since 0.105, as [the Fallow](decisions.md#30-december--lying-fallow). More, if any, after the private alpha shows how often people return. A [suggested budget](decisions.md#creator-decision-disciplines-open-at-1000-to-1500-ranks) keeps disciplines about a year away. |
| The marsh, northern forests, passes | One region at a time after 0.40. |

## Workshop notes for 0.38b

These amend the accepted direction below.

- **Tiles from the first day.** The map saves as a grid of tiles of about 64 m. The client loads nearby tiles. The server loads a data file per tile with footprints, heights, water, named regions, dens and residents, and builds no visuals.
- **Plain editor first.** Start with no custom panel. A tile is an ordinary scene. Props are dragged from the file browser and bring their collision footprint. The ground is a painted image. An export step writes the server data. Add panel features only where this proves too slow for the creator.
- **Names in data.** Every place, people and creature name lives in a data file, so the world can be renamed in one edit.
- **Exit check.** The creator builds and changes a tile alone. Two clients straddle a tile edge with unchanged steering, speech, healing and pursuit. Server memory is measured against today's roughly 200 MB.

## Geography reference for 0.38c

Follow the [0.35 geography study](0.35-world-geography.md) and the two maps it [links to](0.35-world-geography.md#credit-for-the-two-maps). Keep the bones: a west-coast town with a west-facing dock, north, south, east and west quarters around a centre, farms on three sides, an east field in northern and southern halves, a river with distinct crossings and dense forest beyond. Every name is our own. The world is inspired by Clan Lord and is not set in it.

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

