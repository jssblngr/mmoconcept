# The Penobay Reach · World & Class Direction

*Design direction established 19–20 December 2026. This document records creator worldbuilding decisions and class-web proposals for the upcoming world redesign. Nothing here is implemented in the current playable 0.41 build ([project status](project-status.md)); Tallowquay and the 0.40 teachers remain the live prototype until the redesign is built.*

![The Penobay Reach regional concept map](art/concepts/maps/penobay-reach.png)

[Regional map (labeled)](art/concepts/maps/penobay-reach.png) · [Regional map (clean text-free base)](art/concepts/maps/penobay-reach-unlabeled.jpg) · [Pebblewick village map](art/concepts/maps/pebblewick.jpg) · [Concept gallery](art/concepts/README.md)

---

## 1. Setting & Premise *(Creator Direction)*

- **An original archipelago spiritual successor.** *The Penobay Reach* is an original world inspired primarily by *Clan Lord* (alongside other classic MMO influences such as *Final Fantasy XI*) and northern Maine / Aroostook County frontier geography. It is an unofficial spiritual successor, not set in *Clan Lord* continuity.
- **Vast, largely uncharted landmass.** Only the western shoreline is charted so far. The land extends far off the map to the north, east, and south; nobody has yet found the edges of the island in those directions.
- **Travellers, not exiles.** New players arrive as **Travellers** drawn by tales of adventure, scholarship, or commissions to quell a rising threat of monsters—some species of which reportedly originate on these islands.
- **Eccentric survivors & moonstone magic.** The archipelago is sparsely inhabited by eccentric locals. One such survivor shared the healing magic of the **moonstone** with earlier Travellers, laying the foundation for the Healer's Guild.
- **Small frontier settlements.** Earlier waves of Travellers built compact, weathered outposts rather than large cities, organizing practical guilds across the frontier to help newcomers gain a foothold.

---

## 2. Geography & Settlements *(Creator Direction)*

### Pebblewick *(Western Landing Village)*

![Pebblewick village concept map](art/concepts/maps/pebblewick.jpg)

A small, organic coastal fishing village (~10–12 structures, replacing Tallowquay's dense city blocks):
- **West Pier & Shore:** Where arriving Travellers step ashore; fishing boats and drying racks.
- **Village Green, Spring & Font:** Central social hub with clear paths north, east, and south.
- **The Salt and Lantern (Inn/Tavern):** Gathering hall and hearth of the **Cooking Guild**.
- **Unofficial Mayor's House:** Self-appointed local organizer's cottage and notice board (story hook for later).
- **Adventurer Tents:** Campfire and canvas tents where newly arriving Travellers sleep and pick up early Traveller training.
- **Starter Fighter's Yard & Healer's Moonstone Shrine:** Core guild training yards beside the green.
- **Fisher & Town NPC Cottages:** A handful of modest homes for basic trade and local rumours.

### Starter Surrounding Areas
- **North Farms & South Farms:** The first areas newcomers venture into around Pebblewick.
  - **North Farms** are overrun at their northern edge by ant-like tunnelers called the **Redjaw** (*Redjaw Scouts, Warriors, Maws, Guards*, and more), whose hive burrows open there.
  - **South Farms** conceal a small, narrow rocky crack between two fields—an unfinished Redjaw tunnel exit accessible only to experienced Pathfinders.
- **North Beach & Moonpool Basin (NW):** Sandy beach and circular tidal lagoon (cooperative two-stone discovery).
- **South Beach & Smuggler's Rest (SW):** Sandy beach and hidden sea cove (Pathfinding teacher). Both beaches feature crabs and coastal wildlife.
- **Ebbrock (Offshore W):** Low-tide rocky islet reached only with Pathfinding / Tidewalking (unweaving hermit).

### Outlying Frontier Settlements

| Settlement | Location & Character | Crafting Guilds | Combat / Healer Disciplines *(Proposed Placement)* |
| --- | --- | --- | --- |
| **Pebblewick** | West coast fishing village | **Cooking** *(Salt and Lantern)* | **Traveller** basics, **Core Fighter**, **Core Healer** |
| **Cedarhearth** | Northern highlands **west of Saint Jonn's River**; clearcut hills, stumps, watchtower, ancient stone ring, and a riverside log-floating camp on its eastern slope | **Lumberjack / Woodworking** *(combined)* | **Strider** *(hills/terrain/flanks)*, **Outrider** *(scouts)*, **Ley-Keeper** *(near stone ring)* |
| **Tamarak** | Southern reedy marsh; 4 thatched stilt huts linked by boardwalks, with a broad **Southern Forest** stretching south of the marsh | **Alchemy**, **Leatherworking**, **Tailoring** | **Wayfarer** *(wilderness healer)*, **Breaker** *(heavy hunters)* |
| **Fort Rostock** | Central river-crossing palisaded outpost—**"the front"** before the real monster danger, ringed closely by **The Blackspruce** | **Blacksmithing** *(frontier arms & armour)* | **Anchor** *(line-holders)*, **Lifecaller** *(close-range rescuers)*, **Skald** *(frontline support)* |

### Rivers, Crossings & Deep Wilds
- **Aroo's River:** Flows from the northern coast beside Moonpool Basin southeastward past three mechanically distinct crossings:
  1. **Saint Jonn's Bridge (North):** Sturdy timber bridge built by lumberjacks—named in frontier lore after a stubborn lumberjack named Jonn who helped establish Fort Rostock.
  2. **Chum's Toll (Center):** Guarded bridge beside **Fort Rostock** *(story details to be expanded)*.
  3. **Cattail Shallows (South):** Shallow, braided moving-water ford beside **Tamarak** that **requires water-crossing training** to pass safely.
- **Saint Jonn's River:** A tributary flowing south from the northern lake chain along the **eastern side of Cedarhearth's hill** (past the log-floating camp where timber was floated downriver to build Fort Rostock) into Aroo's River.
- **The Blackspruce (East):** Dense, dark, untouched ancient spruce forest pressing right up around Fort Rostock and stretching deep to the east toward an unnamed mountain range. Early logging pushes into The Blackspruce halted almost immediately due to monster threats, leaving it virtually unlogged.
- **Northern 5-Lake Chain *(Future Region 2)*:** Far north and northeast of Cedarhearth and The Blackspruce, modeled on the silhouettes of Aroostook County's Fish River chain and linked by narrow thoroughfares: **Longreach** *(largest, sprawling forked headwater)* → **Mudpool** → **Crosswind** → **Keg Lake** → **Talon Bend** *(draining south into Saint Jonn's River)*.
- **Southern Forest *(Future Expansion)*:** Broad wild woodland stretching south of Tamarak marsh off the southern edge of the map.

### Underground Redjaw Hive *(Engineering Direction)*
- The **Redjaw** tunnel network begins at the northern edge of the **North Farms**, includes an unfinished Pathfinder-only back exit tucked between two fields in the **South Farms**, and extends beneath **Aroo's River** to a deep **Queen's Hive** directly underground **Cedarhearth**.
- **Shared Sub-Region Layer (not private instancing):** To prevent surface players in Cedarhearth from interacting with, hearing, or colliding with players or monsters directly beneath them—while preserving shared-world multiplayer rescues—the Hive will be engineered as a **separate shared map layer / sub-region** with its own tile grid and zone transitions at the entrances.

---

## 3. Guilds & Crafting *(Direction & Proposals)*

- **Open crafting guilds:** Every Traveller can join and train crafting guilds (*Cooking, Blacksmithing, Tailoring, Leatherworking, Lumberjack/Woodworking [combined], Alchemy*).
- **Encouraging specialization *(Proposal)*:** To keep a 20–100 player community interdependent without breaking a crafter's combat standing ("slaughter rate"), test a **Guild Focus rule**: a player's first **2 crafting guilds** advance at full pace and can reach Master/hidden-artisan tiers, while a **3rd+ craft** remains open for dabbling at reduced pace or apprentice depth.
- **Secretive Scholar Guild *(Open Design)*:** Located in an unknown hidden place; members are deeply secretive. Inspired by the mystery and lore depth of *Clan Lord*'s Mystics, but gated by **world discovery, puzzles, and lore** rather than player gatekeepers. Exact structure (third base class vs. cross-class order unlocking support/utility) remains open for further design.

---

## 4. Fighter & Healer Class Web *(Proposed Builds — Working Names Subject to Rework)*

- **Permanent Core Guild:** Choosing **Fighter** or **Healer** remains permanent through untraining ([puddleopedia.md](puddleopedia.md)).
- **Additive, Horizontal Web (Every Step Viable):** Training in a specific direction unlocks formal subclass branches. Because progression has no level cap, **remaining in an earlier node** (Core Fighter, Core Healer, Wayfarer, etc.) remains viable for high-end content.
- **Active Discipline & Half-Depth Secondary Study *(Proposal)*:** Players who unlock multiple branches can re-attune their active discipline at a guildhall/shrine, and may equip **one Secondary Study** at half depth (capturing the *FFXI* subjob feel without blurring core Fighter/Healer silhouettes).
- **AI-Readability Guardrail:** Crowd-control and movement-altering abilities must be designed carefully so reading and reacting to creature movement and AI stays a core player skill.

### Fighter Builds *(Working Names)*
1. **Anchor** *(Defender / Line-Holder):* Holds ground via Endurance, Poise, body-blocking, and subtle threat presence (`Challenge`) without cheap hard-taunt AI overrides; protects allies behind them.
2. **Strider** *(Flanker / Terrain-Master):* Unlocks while mastering hills, slopes, and rough ground; deals bonus damage from flanks and rear, excels at mobility and scouting.
3. **Breaker** *(Heavy / Debuffer):* Heavy blows inflict physical debuffs (cracking hides/armour, staggering Balance, slowing heavy swings) to create openings for the group.
4. **Skald** *(Support — FFXI Bard/Dancer feel):* Frontline rhythm/cadence support who fights beside the line and restores nearby allies' Balance, tempo, or poise through positioning.
5. **Outrider** *(Support — FFXI Corsair/Blue Mage feel):* Studies island fauna, calls out weak flanks for the whole party, sets light physical snares that slow without breaking AI, and learns creature-family tricks.

### Healer Builds *(Working Names)*
1. **Lifecaller** *(Close-Range Rescuer):* Deep raising and crisis triage—**must be up close** over the fallen. Strictly separate from far-reach healing.
2. **Tether** *(Far-Reach & Group Mender):* Uses Reach, Circle, and sustained Flow to keep a formation standing from safer distance, without deep-raising power.
3. **Wayfarer** *(Wilderness / Situational Healer):* Self-sufficient explorer-healer with specialized tricks, **limited combat ability**, and **limited self-protection CC** to peel wildlife and escape while exploring.
4. **Conduit** *(Support — FFXI Red Mage feel):* Channels moonstone energy to restore other Healers' Spirit (*Refresh*), eases allies' Balance drain, and applies subtle enfeebling touches with backup mending.
5. **Ley-Keeper** *(Support — FFXI Geomancer/Scholar feel):* Places physical moonstone cairns/wards on terrain so hills, bridges, and choke points bolster allies or sap encroaching monsters.

### Long-Curve Progression & Lesson Books *(Creator Direction)*
- **Hundreds of ranks per skill:** Shrink per-rank jumps and flatten the curve so meaningful mastery spans dozens to hundreds of lessons—easier to balance and rewarding every session (many ranks/day for newcomers, a few hard-won ranks/day for veterans).
- **Variable lesson book sizes:** Early foundational skills come in **large lesson books** (so newcomers aren't constantly running back to town); advanced, detailed high-level skills come in **smaller lesson books** with fewer lessons per set.

---

## 5. World Scale & Architecture *(Creator Direction)*

- **10–15 minute inter-settlement travel:** A clean, unobstructed run from **Pebblewick** to **Cedarhearth**, **Fort Rostock**, or **Tamarak** should take **10–15 minutes** (at current 6.5 m/s top speed, ~3.9–5.8 km between settlements; inspired by *Final Fantasy XI*'s vast wilderness journeys). Even with a small 20–100 player community, the world is intentionally meant to feel huge, making forward outposts and rescues genuinely meaningful.
- **Landmark cadence:** The wilds between settlements should offer something interesting—or a clear navigational cue (mileposts, trail forks, ruins, clearings, roadside camps, creature signs)—every few minutes so travellers stay oriented without quest markers.
- **Two-Layer World Construction:**
  1. **Macro Painted Wilderness:** Paint height/relief, biomes, roads, rivers, and forest/clearcut density at regional scale, with deterministic / AI-assisted set-piece and scatter placement filling the wilderness miles.
  2. **Hand-Crafted POIs:** Hand-build key settlements (**Pebblewick, Cedarhearth, Tamarak, Fort Rostock**), river crossings, **Moonpool Basin**, **Smuggler's Rest**, **North/South Farms**, and notable roadside landmarks.
- **3× Authoring Tiles (~192 m × 192 m):** Scaling authoring tiles up from 64 m to ~192 m (9× the area per tile) keeps the sense of vast scale manageable while building (~20 tiles for a 10-minute run instead of ~61). Client draw/LOD distances stay decoupled from authoring tile size to protect 60 FPS on the M1 Air.
- **On-Demand Server Chunking:** Server simulation wakes only chunks near active players so memory and tick cost stay flat as the landmass grows.
- **Free Asset Pass:** Run another pass for CC0 / CC BY props and natural assets matching the project's style before dressing the redesigned settlements and wilderness ([assets policy](decisions.md#third-party-assets-cc0-or-cc-by-only)).

---

## 6. Staged Build Order *(Proposal)*

1. **Trainer, Skill & Progression Sheet (Next Design Step):** Map out specific trainers, skills, lesson-book sizes, and rank curves across Pebblewick, Cedarhearth, Tamarak, Fort Rostock, and hidden spots.
2. **Free Asset Pass & Macro World Pipeline:** Gather matching CC0 / CC BY wilderness/frontier props, and establish the ~192 m authoring tile + macro painted terrain + on-demand server chunking pipeline.
3. **Stage 1 — Surface Redesign (West Frontier):** Build Pebblewick, North/South Farms (with stubbed Redjaw Hive entrances), Cedarhearth (clearcut + eastern logging camp), Tamarak, Fort Rostock, Aroo's River's three crossings, The Blackspruce edge, and the 10–15 minute wilderness routes linking them.
4. **Stage 2 — Shared Sub-Region Layer:** Build the underground **Redjaw Hive** (North Farms → under Aroo's River → Queen's Hive under Cedarhearth, plus the South Farms Pathfinder exit) as the first multi-layer zone transition.
5. **Stage 3 — Outer Regions (Post-Alpha):** Expand north to the **5-Lake Chain** (*Talon Bend → Keg Lake → Crosswind → Mudpool → Longreach*) and south into the **Southern Forest**.
