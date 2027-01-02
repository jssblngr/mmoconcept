# Architecture at POC 0.40

The standard Godot project lives under [game](../game). The main scene is [boot.tscn](../game/boot.tscn). It opens the host's admin tool or [coast.tscn](../game/coast.tscn), which serves, joins or plays solo. Most objects are created at runtime, so the editor scene tree alone shows little.

See [the online world](multiplayer.md) for the protocol, accounts, authority, replication and persistence. Operating a server is in the [host guide](host-guide.md).


## 0.86 · The clothes a traveller wears

Cosmetic only. [What it is](clothing.md).

- **Kept and sent.** `geared` in [wardrobe.gd](../game/wardrobe.gd), saved only when true. In a row it is field 41, on the wire the second highest bit of the byte that says which people they are. Field 42 says that what hangs at the hip is away (`player.sheathed`, never saved, action `blade`) and field 43 which gloves: one byte together, with the first in its highest bit. `look_of` and `own_row` in [picture.gd](../game/picture.gd) say the same as `put_row`. A blow brings the weapon out without any other change, so `sheathed` is looked at every round. Gloves are a place in `worn` from archive 30. `outfit` (`gear` or `painted`) is an action anybody may ask for. A hooded game master never shows it.
- **On the figure.** `in_gear()` in [traveler.gd](../game/traveler.gd) decides which model is mounted. The skeleton's `gear` meta holds the dyes. [guise.gd](../game/guise.gd) then paints dyes and skin as one material, shared by all who look the same, with [painted_gear.gdshader](../game/art/painted_gear.gdshader). What both shaders share is in `painted_guise.gdshaderinc`.
- **Heads.** Each gear body has its own `faces/<body>_gear_cut.png`. Hair that hung on the painted cloak's bones is hung on the chest instead (`Face.seat`). `Face.NECKS` redraws a neck that doesn't suit a shirt, and [gear_mend.py](../tools/looks/gear_mend.py) must have the same numbers.
- **If a face, neck or skull changes,** run `python3 tools/looks/gear.py <folder>` again, with `game/art/painted` of the branch `character-quality-pass` as the folder.

## One project, four roles

```mermaid
flowchart LR
    subgraph Player computers
        A[Windows client<br/>Thrice Owed.exe]
        B[Mac client<br/>Thrice Owed.app]
    end
    subgraph Host[Server computer: VPS, Mac or PC]
        H[host.gd<br/>gate, sessions, budgets]
        W[world.gd + encounter, care,<br/>services, sharing]
        V[(world-data/<br/>accounts · characters · invites<br/>identity · backups)]
        T[admin tool<br/>console · inbox · offline]
    end
    A -- "UDP 32732 · ENet over DTLS" --> H
    B -- "UDP 32732 · ENet over DTLS" --> H
    H --> W
    W -- "checkpoint every 0.25 s" --> V
    H -- "accounts, tokens" --> V
    T -- "local files only" --> V
```

| Layer | Files | Runs on |
| --- | --- | --- |
| Shared rules | encounter, motion, care, services, wardrobe, archive, world, landscape and residents | Client prediction, solo play and server authority |
| Protocol | [protocol.gd](../game/protocol.gd): version, message kinds, channels, size limits, packed snapshot and steering codecs, UTF-8 and JSON validation | Both ends |
| Client | [shared.gd](../game/shared.gd) connection and presentation, [prediction](../game/prediction.gd), [companion](../game/companion.gd), [gate](../game/client/gate.gd) sign-in screens, [roster](../game/client/roster.gd) players and friends page, [profile](../game/client/profile.gd) remembered server and pinned identity | Player computers |
| Server | [host.gd](../game/server/host.gd) authentication and the loop, [doors](../game/server/doors.gd) the network on threads of its own, [picture](../game/picture.gd) what each is told, [scribe](../game/server/scribe.gd) saving on a thread, [sharing](../game/server/sharing.gd) | Headless, no display needed |
| Storage | [vault.gd](../game/server/vault.gd) accounts, ownership, invitations, lock, backups, import. Character archives reuse [archive.gd](../game/archive.gd). | Server |
| Administration | [admin.gd](../game/server/admin.gd) commands, [tool.gd](../game/server/tool.gd) admin tool, [settings.gd](../game/server/settings.gd) server.cfg and identity | Server machine only, never over the network |
| Game masters | [gm.gd](../game/server/gm.gd): the short list that whoever the host has chosen has in the game ([0.110](#0110--the-game-masters-panel)) | Over the network, checked and logged each time |

The server still builds the scene headlessly to reuse deterministic collision placement, then disables presentation. Extracting collision generation would cut server memory, about 200 MB now, but it is not needed for a small playtest.

## Ownership today

| File | Role |
| --- | --- |
| [coast.gd](../game/coast.gd) | Scene setup, input, physics orchestration, visible swing arc, camera, reset and debug display. |
| [traveler.gd](../game/traveler.gd) | Presents the skinned GLB. Manually advances a phase-synchronized AnimationTree from actual displacement, flash, health and cooldown. No events go back into the encounter. |
| [motion.gd](../game/motion.gd) | Position, velocity, steering, inertia and collision. Map coordinates increase east and north. World coordinates are east, elevation and negative north. North projects up and right on the default diagonal. |
| [landscape.gd](../game/landscape.gd) | Seeded geometry and elevation, imported scenery and local terrain shader. A separate detail seed keeps dressing independent of obstacle placement. Populates motion's circle obstacles. Channel and bridge constraints live in motion. |
| [encounter.gd](../game/encounter.gd) | Fixed step, spawn positions, shared RAT and BRISTLEBACK definitions, individual Creature instances, targeting, pursuit, random draws and messages. |
| [player.gd](../game/player.gd) | Player tuning constants and per-player Health, Balance, facing, cooldown and feedback state. |
| [beast.gd](../game/beast.gd) | One MultiMesh per creature. Local ellipsoids follow gait phase, attack, damage and collapse. The mesh and material are shared. |
| [wardrobe.gd](../game/wardrobe.gd) | Per-character item stacks, equipment, practice, independent loot rolls and local serialization. |
| [satchel.gd](../game/satchel.gd) | The window and its pages, with a second traveler in an isolated SubViewport that renders only while shown. [Since 0.47](#047--the-interface) |
| [dock.gd](../game/dock.gd) | The page buttons at the lower right |
| [abilities.gd](../game/abilities.gd) | What can be taken in hand or done with one key, and what each asks for. [The spec](abilities.md) |
| [bar.gd](../game/bar.gd) | The six places on 1 to 6, how they are changed, and keeping them on this computer |
| [system.gd](../game/system.gd) | The System window: settings, graphics, the list of keys, leaving and quitting. [How it works](#056--the-system-window) |
| [display.gd](../game/display.gd) | The window, resolution, frame rate and level of detail. [How it works](#061--the-window-and-the-level-of-detail) |
| [hud.gd](../game/hud.gd) | Draws gauges, event messages and fallen prompt from the encounter reference. |

**An empty place costs nothing.** The creator's rule for a world that keeps growing. Residents don't follow it fully yet: [what was measured and what is to be done](decisions.md#an-empty-place-costs-nothing).

## Order matters

1. The physics callback samples cursor offset. Motion corrects the heading for pitch while speed uses distance relative to viewport height.
2. Encounter.step(heading, active, dt) first damps lateral drift toward the previous opponent only during active steering. Motion integrates velocity and constrains displacement. Pressure can continue while displacement is blocked.
3. The same step updates timers and Balance, uses heading while active or remaining velocity while coasting, advances creatures, resolves contact and selects a target. One eligible swing spends Balance before the hit roll. Surviving attackers can then bite.
4. Scene and HUD present the result. A swing arc plays on hits and misses. The camera follows the traveler independently of scenery. The 30° default and V alternatives rotate camera yaw and the pitch-corrected steering vector together. Coordinates, saved facing, geometry and projection stay fixed. R replaces the encounter, rebinds the HUD and resets motion and refreshes the pose, spider models and view immediately, without advancing time. Zoom and the F3 setting persist.

## Headless use

Create an Encounter and call step with a map-space heading including speed, the steering toggle and a fixed delta in seconds. A fresh encounter creates its own Motion by default. The scene passes its existing Motion so landscape obstacles survive R. The combat suite uses an empty obstacle list. The replay loads the populated scene and drives the same step directly.

The ordered actors array starts with the two original spiders. The spiders array references those same instances for the old regression trace. Passive rats forage on a local clock without threat, pursuit or bite rolls. The traveler can still swing at them. The defeated signal carries a definition and map point. Coast applies experience immediately. Independent rolls can leave a temporary bundle for 90 seconds. The ledger handles stacking, trades, training and equipment. Recovery follows combat. The panel emits a change after a successful swap so both models and the local save update together.

## Local persistence

Only the current entry scene opens `user://clearing-v1.json`. The historic filename lets 0.30 characters migrate in place. Embedded scenes use memory unless assigned a test file. [Wardrobe](../game/wardrobe.gd) binds to the active encounter, assembles a snapshot and delegates disk operations to [Archive](../game/archive.gd). Version 3 adds profession, equipped moonstone, Spirit, the recovery timer and final damage to version 2. Keep the old pulse field at zero for v3 compatibility. Ignore any remaining pulse delay from older saves. Both versions store location, facing, swing direction, cooldown, Health, Balance, gear, inventory, glints, visited residents, wages, rat count and training. Zero Health means fallen. Derive maxima from study before restoring values. Legacy profiles retain bag, worn items and practice and start at the font because they lack coordinates.

Version 8 (0.38a) adds `debt`, the hidden experience owed after departing, written only while above zero. Older versions load with none. The server keeps it out of the record it sends to clients. Game content (residents, teachers, items, creatures, names) is read from `res://data/*.json` by [content.gd](../game/content.gd) and checked at boot; see [editing the data files](data-files.md).

Checkpoint changed movement and resources at 250 ms intervals. Also save on damage, swing expenditure, rewards, interactions, gear changes, explicit return, loss of focus and scene exit. Sudden termination may lose the last fraction of a second. The closed sibling .new takes priority over the primary, followed by .bak. Validate before applying. Rotate a known valid primary before renaming the flushed new file. An unreadable set or future version disables normal saves. Back up all three files before manual repair. No multi-process locking or protection against local editing.

Motion checks bounds, channel, circles and expanded wall rectangles. Try 24 directions on quarter-metre rings out to eight metres when terrain invalidates a position. Fall back to the start if no nearby point works. Velocity, active care, conversations, uncollected drops and creature state are transient. Relaunch can therefore reset enemy pursuit, even though wounds and location persist.

**Development controls.** R deliberately restarts the encounter at full strength with the same ledger. Ctrl + Shift + R writes a fresh character twice to replace the recovery copy too. Neither shortcut belongs in a public client.

## Kettlewick and authority

*Historical. Since 0.38c the world is the workshop tiles of the west region ([below](#038c--the-west-region)). Hamlet, East, Headland, most of Landscape and the fixed places of the old map were removed; the sections from here to "Headland extension" describe the retired code-built map and are kept for its history.*

[Hamlet](../game/hamlet.gd) defines the buildings, collision footprints and occupations. The inn has a permanently open south bay, with no load, camera change or roof switching. [Residents](../game/residents.gd) owns stable IDs, positions, character styling and dialogue topics. [Neighbors](../game/neighbors.gd) presents nearby actors on a 50 ms update budget. [Conversation](../game/conversation.gd) shares [Vellum](../game/vellum.gd) with the satchel. Coast validates range, threat and condition again on response. See [economy](economy.md) for rule ownership and values.

[Services](../game/services.gd) shares conversation answers, care and return between solo and the authority. [World](../game/world.gd) owns the shared timeline and admits numbered commands. [Shared](../game/shared.gd) bridges Godot RPC and presentation. Creature indices are stable within the fixed roster. Drop serials last one server run. Lesson keys still use display text.

## B.2 environment

The obstacle RNG is still consumed in the original order. Landscape sends visual-only trees to [thicket.gd](../game/thicket.gd) with an independent seed. One MultiMesh each holds woody limbs, shadow-casting canopy and non-casting ground cover. Instance custom data selects the atlas cell. These cutouts rely on the locked camera direction. Terrain reads a unique patch in world coordinates. Stone and bark share one noise texture. Original scattered geometry is batched in 24 m cells so offscreen coastal and meadow instances can be culled. In 0.30 the three plant batches are split into 18 m cells for culling. The field shader mirrors strips from the original approach at path junctions. Additional timber and water shaders use the existing seamless noise. The original bounds remain. In 0.31 the western plots replace some scattered obstacles with solid architecture and residents.

**Since 26 December Macs draw by another renderer,** because Apple's OpenGL takes about 0.4 ms to put one animated piece into its pose, and a dressed person has six or seven. [How](#macs-draw-by-metal). Everybody else stays on Compatibility. Forward+ could add screen-space occlusion and fog options but would change lighting, shader compilation and GPU cost simultaneously. Painted contact shading works for fixed foundations. It cannot follow moving actors.

### Habitat placement

The entry scene populates the map after obstacle construction and on development reset. Isolated scene fixtures keep the original anchors unless they call populate. A dedicated random stream samples a disk by area around each immutable habitat center, within 1.15 m for rats and 2.4 m for spiders. Restrict rat dens to the yard and leave a 2.2 m strip on either side of the road center free of spider dens. The strip offers no protection from pursuit. Reject scenery and nearby live creatures. After 32 failed samples use the original anchor with terrain recovery to prevent starvation. The chosen den anchors foraging or retreat until the next death.

Death timers run even while the local character is fallen. At 26 or 45 seconds, place the creature without consulting player distance. A nearby spider can notice the traveler on the next tick. The shared server owns both timer and random stream. A solo relaunch or server restart recreates the population.

[Care](../game/care.gd) owns sustained contact, costs and novice raising. The encounter advances the personal timers. Solo and shared play supply candidates to the same solver. Sella’s repeatable exercise uses a private injured stand-in at her position. An old profile without a profession becomes a Traveller with full Spirit. A Healer always owns one stone, with the equipped flag stored separately from clothing. Archive validation rejects unsupported roles, a stone equipped by another role, invalid resources and future versions. Loading older profiles leaves all existing fields intact. Use matching builds after migration. See [network order and save boundaries](multiplayer.md).

## 0.35 · Terrain and clothing

[East](../game/east.gd) extends the landscape through the southern cut. The second river is impassable between bridge decks via shared rectangular walls. Bridge elevation is sampled by the same ground function as travelers. Seven more dens follow the original two spiders and five rats in actor order. Only the original pair enters the historical replay digest. The entire simulation stays resident. Rendering uses independently culled 32 m terrain tiles and existing plant and prop batches. Release temporary instance arrays after upload. Motion indexes static circles after the final resident placement. Prediction, solo movement and the authority use the same order. Long corrections inside overlapping rocks fall back to the full list.

Archive v4 stores five worn slots plus hood state. Versions 1 through 3 retain bag, head and mantle. Migration fills ordinary clothes and equips white linen for existing Healers, stowing flax. A removed piece shows a neutral base layer. A hood hides the circlet until lowered. Both discovery steps use the existing per-character history (root and pattern). Ownership and purchase checks run in the same ledger for solo and server. Loading a newer archive still fails closed.

[Tailoring](../game/tailoring.gd) uses the existing skinned geometry and baked vertex dyes to identify cloth in the bind pose. Preserve the dye ranges when rebuilding the GLBs or replace them with explicit part attributes. Cache up to 24 mesh variants. A procedural cowl follows Head and shares the character material. No new third-party assets. The maps stay outside game/.

## Headland extension

[Headland](../game/headland.gd) fills the gap between Kettlewick and the district built by East. Motion.SOUTH is the north coordinate of that district’s local origin. East translates local placement into world coordinates. Terrain, the meadow shader, residents, dens and bearings use the same offset. Archive v5 moves only v4 checkpoints south of the original gate with that district before resolving collisions. Subsequent saves use world coordinates. All clients must upgrade together.

Bristlebacks choose successive radial walks from their randomized den, sampling the collision map before departure. The authority keeps the patrol phase separate from combat and placement random streams. Existing position and facing packets drive stride. Pursuit interrupts patrol. A retreat returns to the den to heal before patrol resumes. The historical contact tests use their original awareness and stationary idle behavior. A third trace runs current behavior.

## 0.38b · The world workshop

[map.gd](../game/world/map.gd) reads `res://world/baked/*.json` once (`Map.shared()`) and is the only source of tile data for solo play, clients and the server. It holds per tile the ground kinds (128 × 128 bytes), heights on 65 × 65 posts, and the markers; and for the whole tile world the blocking circles (props, residents and the edge pixels of painted water and cliff), dens, residents, regions, arrivals, the extent and a SHA-256 digest of the gameplay data. About 37 kB per tile in memory.

**Movement.** Every Motion holds the map. `index_map` adds the tile circles to the existing 12 m cell index after the old obstacles, so the old map's cells, order and replay are unchanged. `constrain` calls `Map.keep`, which holds a step that starts on a tile inside the tile world and off blocked ground; `bounds` leaves tile points alone; `clear_spot` rejects blocked ground. Everything else (steering, contact, healing, pursuit, leash, patrol, respawn) is the same code on both maps. `Landscape.ground` returns tile heights where a tile exists.

**Creatures and residents.** [Encounter](../game/encounter.gd) appends den creatures after the 14 fixed actors, in tile order, flagged `tile`; non-rats join `spiders`. Their spawn skips the old yard and road rules. [Residents](../game/residents.gd) moves a resident to their marker (`ON_TILES`); the server adds no visual actor for them and their solid circle comes from the bake.

**Baking.** [bake.gd](../game/world/bake.gd) instantiates each tile scene, walks it (markers by script, Footprint nodes, prop instances by scene path, any other node as a group), measures footprints with [shape.gd](../game/world/shape.gd) and writes the file only if its text changed. It also rewrites `props/props.json`. [boot.gd](../game/boot.gd) runs it before the content check when the project runs from source (`res://project.godot` exists and no `--main-pack`), so F5 bakes; exported games and servers never bake. A prop or marker outside its tile, a wrong picture size and an empty source or licence stop the start with the tile and node named; `Map.check` adds unknown ids, counts, markers on water or cliff, duplicate residents, a missing region marker and more than one arrival.

**Drawing.** Clients only. [stream.gd](../game/world/stream.gd) instantiates tile scenes near the traveller and frees distant ones. A tile scene's root ([tile.gd](../game/world/tile.gd)) adds one ground mesh (1 m squares, a 1 m skirt) from the baked posts and kinds, drawn by [ground.gdshader](../game/world/ground.gdshader), which blends the four nearest painted pixels and reuses the meadow's turf and cobble painting. Markers hide in play. Tile roots don't use physics interpolation.

**Online.** The hello carries `Protocol.map_digest()`; the host refuses another digest with code `map`. Clients reach the tiles only through the solo F9 key in this checkpoint.

**Exports.** Every preset includes `world/baked/*.json`, `world/tiles/*.png`, `world/*.png` and `props/props.json` besides `data/*.json`; scenes and scripts go in as resources.

## 0.38c · The west region

The world is 361 workshop tiles (19 × 19, `0_0` to `18_18`) and nothing else. [map.gd](../game/world/map.gd) is the only source of places: the font (`font_point`), the arrival (`start_point`, `Motion.START`), guest spawn rows (`guest_point`), regions (`region_at`, `region_list`), dens and residents all come from markers. The old map's builders (east.gd, hamlet.gd, headland.gd, legacy.gd) are deleted; [landscape.gd](../game/landscape.gd) keeps only `ground`, `at`, `part` and `solid`. Motion has no bounds of its own: `Map.keep` holds every step inside the tiles and off painted water and cliff; `clear_spot` rejects anything off the tiles. `Map.check` refuses a world with no tiles or no font marker.

**Decks.** Bridge, pier, log and stepping-stone props ([deck.gd](../game/world/pieces/deck.gd)) turn the painted water under their deck into a seventh ground kind, DECK, at bake time. DECK pixels are walkable and draw like water; the bake's `decks` group records each deck's centre, axes, half-size and top height, and `Map.height` returns that top on a DECK pixel, so travellers and creatures stand on the planks. The water either side still blocks, so the edges work as rails.

**Bakes.** Bake version 3. Shores are worked out from bit rows (three 64-bit words per pixel row) instead of pixel by pixel; the result is the same circles in the same order. The input cache (`.godot/world-bake-inputs.json`, never committed) means F5 rebakes only tiles whose scene, pictures, props or neighbours changed and rewrites a file only when its text changed, so an unchanged world gives byte-identical bakes and Git shows nothing. The committed bake holds no timestamps or input hashes. Every tile and prop scene carries a `uid=` line so the editor's first save does not add 360 of them; after a fresh clone, `godot --headless --import` registers the uids for headless runs.

**Creatures.** Every creature comes from a den marker, in tile order. Its id is a 31-bit hash of tile, den name and place in the den, never 0 or 1–64, collisions resolved in roster order; snapshots and client commands address creatures by id, so a den added in one tile does not renumber the rest (protocol 7). A den with several creatures spreads them on a ring of 1.6 × the kind's spread around the marker (falling back to the marker on blocked ground). Rats keep a 2.75 m patrol and shuffle aside; everything else is wild (5.4 m patrol). The server builds no creature or resident visuals.

**Saves.** Archive and wardrobe records are version 9. On load, a checkpoint from any earlier version is moved to `Motion.START` (beside the font) before collisions are resolved; everything else migrates as before. The server's legacy import accepts archives up to 9.

**Memory and time** (Linux, Godot 4.7.2 editor binary, Xvfb/Mesa where drawn; details in [playtesting](playtesting.md#038c--the-west-in-grey)). The exported server pack starts listening in about 3 s and holds 275 MB resident with no players (0.38b: 321–323 MB with the old map's scenery; 242 MB with the scenery skipped and 4 tiles). The map itself is about 19 MB for 361 tiles (49,000 blocking circles, ground kinds, posts). A forced bake of all tiles takes 11–13 s; an F5 start from source with nothing changed spends about 1.2 s checking the bakes. At the town centre a client draws 84 draw calls and 171k primitives at zoom 18, everywhere else under 120k: well under the 840k the old town drew on the M1 Air at 60 fps.

## 0.39 · Creatures as data

**Walls (Part 0).** `Map.straighten` (in [map.gd](../game/world/map.gd)) turns every straight chain of equal circles into a segment with that radius when the tiles load: prop circles by the bake's per-prop `groups`, shore circles on the half-metre pixel grid, joined across neighbouring props that line up. Circles left over stay in `loose`. [motion.gd](../game/motion.gd) indexes segments by the same 12 m cells and pushes a step out of a capsule along its normal before the circles, so the part of a step along the wall is kept: walking into it slides at any angle short of head-on. Travellers, creatures, server and clients all use the same Motion. The groups are part of the map digest. [bake.gd](../game/world/bake.gd) reports a tile, prop or marker script that fails to load as a problem, so F5 and a source server stop.

**Kinds and forms.** [encounter.gd](../game/encounter.gd) reads [creatures.json](../game/data/creatures.json) once into `KINDS` (by kind) and `FORMS` (every variant merged over its kind, by variant id). A Creature holds `forms` (its kind's variants in data order), `form` (which one it is now), `mix` (its den's weights, from the marker's Variant text via `read_mix`) and `generation` (times placed). `choose_form` rolls the variant from a RandomNumberGenerator seeded on id and generation, so every peer and every replay agrees and the spawn and combat dice are not touched. No code compares a kind's id any more: the old `RAT` branches (wild flag, yard reach, model choice, coast and world special cases) read form settings instead.

**Habits.** One function per habit in encounter.gd: `skitter` (skittish), `hunt` (territorial, pack, ambusher and sentinel, differing only in their settings and `heeds`/`keeps`), `patrol` (forays), `roam` (roamer rounds of `loop_points` stops, out and back, with a breadcrumb `trail` of up to 160 points 1.5 m apart so a long chase walks back the way it came, across tile edges, bridges and fords, instead of straight through water) and `go_home`. `rally` calls den-mates within `call_radius` that could keep after the quarry. Sentinels turn to face a traveller inside `watch_radius` without moving. [beast.gd](../game/beast.gd) draws the six new shapes from stretched spheres and keeps the rat and bristleback models; the variant's tint and scale are applied to the same shape. An ambusher draws half sunk until it wakes.

**Sleeping.** A creature that is calm and farther than `Encounter.SLEEP` (60 m) from every living traveller is `asleep`: `advance` skips it except for its respawn clock, and contact ignores it. The world step checks the nearest traveller before anything else, so a sleeping creature costs one distance check per traveller. 60 m is beyond the 50 m snapshot radius, and the content check keeps every noticing distance under 50 m, so a sleeping creature could not have noticed anyone. Same rule in solo and on the server; seeded replays are reproducible. Each creature keeps a `near` list (others whose habitat could overlap, worked out once from `ground()`), and spacing only looks at those.

**Teaching.** [training.gd](../game/training.gd) `standing(xp, unspent)` sums weighted completed ranks from teachers.json `standing.weights`, plus the rank unspent experience would buy; `teaching(standing, lesson)` gives the multiplier; `reaching` gives a companion's share multiplier. [wardrobe.gd](../game/wardrobe.gd) `gain_for(kind)`, `share_of(kind)` and `kill_line(kind)` apply them; `bind` sets `fight.judge` so a strike's kill line comes from the ledger of whoever struck. [server/sharing.gd](../game/server/sharing.gd) `divert` pays each companion the sharer's gain × 10% × their own `share_of`, debt first. The old per-kind practice counter is still written but nothing reads it as a limit; the save shape is unchanged (archive 9).

**Network.** Protocol 8, version 0.39.0. A creature snapshot is still 10 floats; the health slot is now only 1 (standing) or 0 (fallen) and the last slot is the variant's index. No standing, lesson, gain or debt leaves the server; kill lines are words. Clients still carry the data files (creature numbers included) as before, because solo play needs them.

**Cost** (Linux, details in [playtesting](playtesting.md#039--things-that-live-there)). 91 creatures in 44 dens. A solo world step at the busiest places costs 200–490 µs (0.38c with 17 creatures: 460–780 µs). An idle server tick costs about 61 µs (0.38c about 200 µs); with four travellers out hunting about 640 µs median (0.38c about 410 µs). The exported server pack holds 240–242 MB resident with no players (0.38c: 236–237 MB) and uses about 3% of one core idle (0.38c: about 4.3%).

## 0.40 · Teachers, ways, falls and the lagoon

**Leaks (Part 0).** Each Creature used to hold `mates` (its den-mates as objects) and `near` (neighbours as objects), so creatures referenced each other in rings and RefCounted objects were never freed: every World built (every login on a server, every test) leaked about 90 objects. [encounter.gd](../game/encounter.gd) now keeps both as indices into `actors`. `tests/leaks.gd` builds and drops worlds, joins and leaves, practice hands and long walks and checks the object count returns to where it was.

**What a client is told (Part 0).** [wardrobe.gd](../game/wardrobe.gd) `view()` is the only record the server sends its owner (S_RECORD): clothes and satchel, path, glints, known teachers, which ledger set is in use and `ledger_rows()` (skill, teacher and a word from `BANDS`), `begun` (whether anything has been learned), and `ways` (names of concealed ways the traveller's feet know, so prediction agrees with the server). `restore_view` is the client side. Exact experience, practice, reserve, debt, standing and ranks stay on the server. Others' Health, Balance and Spirit arrive as shares of their bars. [services.gd](../game/services.gd) decides conversations (greeting, offers, replies) where the record lives, because hidden teachers depend on things the client is not told. `tests/wire.gd` audits every key and number in a record and a snapshot.

**Teachers and skills (Part 1).** [teachers.json](../game/data/teachers.json) is read by [training.gd](../game/training.gd) into `COURSES` (with `requires`, `caps`, `remarks`, `lines`) and `RANKS`. `effective(levels)` spreads blends (Fitness, Vanguard, Stewardship, Wellspring, Tidewalking) into the skills they feed; `apply` turns effective ranks into Player fields (`reach`, `surge`, `circle_radius`, `challenge`, `taunt`, `fury`, `lore`, `raise_depth`…). Effects: Reach and Surge in [care.gd](../game/care.gd) `press`/`transfer`, Circle in `care.gd` `spread`, Challenge in [world.gd](../game/world.gd) where a creature picks its quarry and in `taunting` (server only: alone, a creature has nobody else to choose), Fury and Houndlore in encounter.gd's double-blow and evasion rolls. `standing` compresses the gentle skills logarithmically past `gentle_from` and counts unspent experience as `unspent_split` skills' worth of ranks. `services.allowed` checks `requires` with the context the caller supplies (company counted by the server within `World.COMPANY`, 6 m). [content.gd](../game/content.gd) validates all of it.

**Concealed ways (Part 1).** A `way` marker bakes into the tile data (`ways`: name, rank, ends `a` and `b`, half-width, `site`). [map.gd](../game/world/map.gd) keeps `ways` and `open_sites` and checks that both ends stand on walkable ground. [motion.gd](../game/motion.gd) `opening(p, origin)` says whether a step may use a way: one in this walker's `passes` (from `Training.passes`), one whose site is open, or any site way when the step goes toward its shore end `a` (nobody can be trapped). `constrain(origin, next, walker)` lets water and shore through inside an open way; walls still block; creatures call it with `walker=false`. Ways are part of the map digest, so the tile check covers them. Server, solo and client prediction share the same Motion.

**0.40.1 · ways and ground edges.** Each straight run in `map.segments` carries its kind in `size.z`: `PROP` (0, a row of a prop's circles: walls, houses, fences, piers) or `EDGE` (1, a run of the shore circles that line painted water and cliff); runs of different kinds never merge, which left the 5,202 runs identical in place. `map.loose_props` and `Motion.props` hold the prop circles alone. Inside a way (`along_way`) only `PROP` runs, prop circles, residents and the old rectangle walls push; `EDGE` runs, shore circles and the painted ground do not. In 0.40.0 the way branch still pushed against every run, so on any indexed Motion (solo, the server, every client) the shore's runs stopped a walker a few metres onto every way; the tests built their worlds from unindexed Motions, which hold no runs, and crossed. Outside a way nothing changed. A step that leaves the side of a way the walker is on and would otherwise stop dead in the water slides along the inside of the way's strip instead, as along a wall (`constrain`, then `along_way`); it still needs `opening`, so a closed causeway only slides toward shore.

**Falls (Part 2).** Player keeps `blow` (the felling bite), `lain` (seconds fallen, advanced by the server's step and solo encounter), `hands` (Healers pressing: instance id → [when, reach]), `help` and `fall` (the band shown). `Care.depth`, `Care.combined` (strongest reach plus `helpers` × the rest) and `Care.reach_fall` decide a raise inside `transfer`; `World.helpers` gathers equipped Healers within `HELP_NEAR` (24 m) for each fallen traveller every tick and logs a line when the band changes. A snapshot's player row slot 19 is that band (0, 1 or 2) instead of the blow. The depth is saved a whole point at a time.

**Untraining (Part 3).** `Wardrobe.unlearn` moves all lesson experience to `reserve` less `lost_share()`, empties `lessons` (keeping the two reserves' keys), materials and starts, adds 1 to `unlearned` and keeps `seasoned` = the standing before; `standing()` is the larger of the computed standing and `seasoned`. `services.unpick` runs it only after its own warning step (`book.reviewing == "unlearn"`), and only at the unteacher with the glints. Archive 10 adds `unlearned` and `seasoned`; version 9 records open with both 0 ([archive.gd](../game/archive.gd), [server/vault.gd](../game/server/vault.gd)).

**The lagoon (Part 4).** *Replaced since: [the way over the lagoon](#the-way-over-the-lagoon-and-the-pool-on-the-hill).* [lagoon.gd](../game/lagoon.gd) was the whole rule: `advance(dt, people)` takes each living, connected traveller's position and whether they are a Healer pressing toward the spring, and updates which stones are held, the together timer, `open`, `set_left` and the eased water `level`. World calls it from `tide()` each tick and sets `map.open_sites["lagoon"]` while open; solo [coast.gd](../game/coast.gd) does the same with the hero and the F10 helper. No message touches it. Snapshots (protocol 9) end with a seventh field: empty when the lagoon tile isn't loaded, else `[held bits, level, open, set]`; [shared.gd](../game/shared.gd) passes it to `coast.set_tide`, which sets the same `open_sites` for prediction. [lagoon_view.gd](../game/lagoon_view.gd) draws it from primitives: sinking stones, a lit spring, a sandbar and stepping stones that rise with `level`, a foam ring.

**Network.** Protocol 9, version 0.40.0, archive 10. A client still holds every data file (solo needs them) and so could read the teachers' conditions and numbers from its own copy; what it cannot do is learn your progress or make the server do anything it would not.

**Cost** (Linux, details in [playtesting](playtesting.md#040--teachers-and-a-shared-discovery)). The four-traveller tick and the idle server are within noise of 0.39; the lagoon costs about 20 µs a tick; memory no longer grows with logins.

## 0.41 · Relief, stairs, pace and the vista

**Relief.** [ground.gd](../game/world/ground.gd) `relief_at(east, north)` reads `world/relief.png` once (304 × 304, 4 m a pixel, top = north) and interpolates with a cubic B-spline, so there are no creases and the result never leaves the range of the pixels around it. Godot cannot read or write 16-bit PNG, so height is stored in two bytes: red is the coarse byte, green the fine one (blue repeats red, so the picture still looks grey); a plain grey picture painted by hand is read as grey/255 × 64 m. `Ground.posts` adds the relief to each tile's own posts before edges are averaged. The relief only matters at bake time: the baked posts (centimetres) carry the final height, and the game, clients and server read only bakes. Bake VERSION 5; the relief picture is part of every tile's stamp, so changing it re-bakes everything (about 40 s).

**The tool.** [tools/west/relief.gd](../tools/west/relief.gd) (`sh tools/west.sh --relief`) reads the water from the tiles' ground pictures, joins water within 30 m into bodies, sets each body's level, draws the plan described in its header, and shifts the Y of every node under `Props` and `Markers` by the change in relief at its place. It moves by difference, so it can be re-run after changing the plan. `--lookout` paints the trail and adds the tower nodes once.

**Stairs.** [stair.gd](../game/world/pieces/stair.gd) draws stepped boxes and reports a ramp; the bake's `ramps` group records `[east, north, across, along (toward the low end), half width, half length, low height, rise]` and adds the railings as circles. `Map.height` returns the ramp's height inside its rectangle (ramps are checked before the ground), and `Map.on_stair` tells motion to apply the stair floor. A ramp must lie inside one tile.

**Pace.** [motion.gd](../game/motion.gd) `grade()` measures the rise over the next 1.5 m in the direction of travel and `pace()` scales the target speed in `step()`; [encounter.gd](../game/encounter.gd) applies the same function to creature steps. It is part of the shared movement code, so server, prediction and solo agree; hence protocol 11.

**Vista (client only).** [vista.gd](../game/vista.gd) measures prominence four times a second, eases a `lift` from 0 to 1, and gives [coast.gd](../game/coast.gd) the camera's boom pitch, gaze pitch and pull. It builds once: a coarse mesh of the whole region from the baked posts (every 4 m, 93,000 vertices) painted from the ground kinds at 2 m a pixel and discarded by its shader within 66 m of the traveller (where real tiles are drawn); an apron 2.5 km wide of sea or rising hills beyond the region; a sky dome; and depth fog. While lifted, [stream.gd](../game/world/stream.gd) keeps tiles 150 m further out. When lifted, steering converts the cursor to a ground point by ray rather than the flat-plane shortcut. The old green floor plane under the tiles is gone (it showed through as a flat sheet under hills). The server builds none of this.

## 0.42 · The Penobay Reach (Stage 1)

**192 m tiles and compact bake (Bake VERSION 6, Map FORMAT 2).** [ground.gd](../game/world/ground.gd) scales tiles from 64 m to **192 m × 192 m** (`PIXELS = 192` at 1.0 m/px, `POST_STEP = 2.0` m with `POSTS = 97`, four 48-bit shore masks per row). [bake.gd](../game/world/bake.gd) encodes ground rows with deterministic RLE and height rows with delta+RLE, and writes `world/baked/index.json` (16 KB) containing the full tile list, extent, world digest, dens, residents, regions, arrivals, fonts, ways, and sites. The Stage 1 bakes and index total 4.45 MB.

**Macro regional canvas.** [tools/penobay/build_world.py](../tools/penobay/build_world.py) generates the 36 × 44 tile (`6,912 × 8,448 m`) macro canvas (`world/macro_ground.png` at 4 m/px, `world/relief.png` at 8 m/px RG-encoded) and authors the 236 Stage 1 playable tiles (Pebblewick, North/South Farms, North Beach → Moonpool Basin, South Beach → Smuggler's Rest & Ebbrock, and blocked frontier gates). [vista.gd](../game/vista.gd) renders the distant regional canvas from `relief.png` and `macro_ground.png` (downsampled to ≤512 px in C++ before palette classification) at `STEP = 48.0` m (~25k vertices) for fast startup.

[Landscape generation](../tools/penobay/landscape.py) draws a single 1 m canvas in east and north metres, cuts the tiles and resamples the distant map before applying the temporary frontier walls. Distance to the water mask controls the shelf beneath the relief. The prop writer samples the 8 m relief grid with the same cubic B-spline as Godot. [Harvest](../game/world/harvest.gd) reads `world/crops.png` on graphical clients. Its 1 m pixels cover tiles (6,14) through (10,25), with north at the top. Values 1 to 3 select a crop on grass. A 48 m MultiMesh batch shares one sheaf mesh. Crops have no collision or gathering mechanic.

To rebuild on a clean working copy with Pillow, NumPy and SciPy, run `python3 tools/penobay/build_world.py --force` from the repository root. This replaces all 236 generated scenes, ground and local heights, so first incorporate any hand edits in the source. Follow with `godot --headless --path game -s world/rebake.gd`. The comparison can be refreshed independently with `python3 tools/penobay/compare.py` and DejaVu fonts. Its right panels combine baked ground sampled at 4 m, the distant map, hill shading, crop colours and symbols for scene trees and buildings. Water tint represents distance from shore. Labels outside the gold line indicate future destinations.

**On-demand server chunking.** [map.gd](../game/world/map.gd) boots in lazy mode from `world/baked/index.json` without loading tile JSONs or building global collision up front. `ensure_chunk(key)` loads a single 192 m tile and builds its per-tile shore/segment collision (`prop_circles`, `shore_circles`, `segments`, `loose`), and `evict_chunk(key)` drops idle chunks. [motion.gd](../game/motion.gd) indexes and evicts collision per chunk (`index_chunk`, `evict_chunk`, `ensure_at`). [world.gd](../game/world.gd) wakes a 3 × 3 chunk ring around every active traveller (`wake_around`) and evicts untouched chunks after `CHUNK_TTL = 1800` ticks (30 s).

**What stands across an edge** (after 0.117). A wall on one tile may reach into the next. So whatever place is asked about, `motion.gd` first lays out every tile within `OVER` (12 m) of it: once for each plot that is looked over (`survey`), and not again while nothing has come or gone. Nobody who walks, looks for a way or shoots has to think of it. `tests/edges.gd` checks on all tiles that nothing reaches further. Laying a tile out is two jobs: sorting what blocks on it by cell (`Map.by_cell`, up to 5 ms, once for each tile and on any thread), and taking the sorted lists in (`index_chunk`, a fraction of that). The lists are shared between the tile and all who walk on it, so never append to one.

**Client sub-meshes and prop LOD.** `Ground.node()` builds each 192 m tile's terrain as a 3 × 3 grid of 64 m × 64 m sub-meshes so Godot frustum-culls off-screen quarters of large tiles. [stream.gd](../game/world/stream.gd) streams tiles within `LOAD = 120 m`, `MUST = 80 m`, `FREE = 180 m`. [prop.gd](../game/world/prop.gd) applies runtime `visibility_range_end` per category (75 m plants/goods, 130 m medium props, 200–260 m buildings/trees/coastal/large rocks) to stay within M1 Air GPU budgets.

**Protocol and save migration.** Version **0.42.0**, **protocol 12**, **archive 11**. [archive.gd](../game/archive.gd), [wardrobe.gd](../game/wardrobe.gd), and [server/vault.gd](../game/server/vault.gd) widen coordinate bounds to `[-50000, 50000]` and cleanly relocate any archive `< 11` to Pebblewick's Font (`Motion.START`) while preserving all training, clothing, glints, and discoveries.

## 0.42.3 · Stacked interiors

The tile bake stores a building plan alongside ordinary ramps. Each loaded tile reconstructs the [flights and per-floor collision segments](../game/world/floor_plan.gd). The server reads the same plan as solo movement and client prediction. The shared map contains no viewer state.

A traveller’s position now includes `Motion.storey`. On a flight both levels use the same continuous slope. The floor changes at the midpoint, including on reversal or rollback. The local cutaway switches rooms there. Occupancy and healing checks distinguish floors and allow contact across the midpoint of a single flight. Creatures remain at street level. The mayor’s house is the first authored example.

Protocol 15 adds one signed byte at snapshot row index 26. Clients still send steering only. Prediction restores the server floor before replaying inputs. Archive 11 adds an optional signed `state.storey`, defaulting to ground level for earlier saves. Missing floors fall back to street-level placement. Departure, reset and regional travel clear the floor.

## 0.43 · The hour, the residents' day and the look

**Protocol 15.** Each snapshot adds the hour and a row for every resident within 50 m (place, heading, walking, solid; 11 bytes each). `S_MURMUR` carries what residents say aloud to travellers within 16 m. `S_ENTERED` says whether open questions are offered. The archive is unchanged at 11. Bake version 7 no longer bakes residents into the collision map.

**The hour.** [clock.gd](../game/clock.gd) works it out from the computer's clock, so nothing is saved. Tests stand at 16:00 unless they start it. `hour=21.5` on the command line holds an hour. [daylight.gd](../game/daylight.gd) blends light, fill and sky between rows of a table, and [lamps.gd](../game/lamps.gd) moves a small fixed set of real lights to the nearest lamps.

**Residents.** [folk.gd](../game/folk.gd) runs where the world is decided: the server, or solo play. It reads [routines.json](../game/data/routines.json), finds a walk over a few steps so no single step stalls, and moves residents as solid bodies. Clients only draw what they are told ([neighbors.gd](../game/neighbors.gd)).

**Nobody cuts a corner** (after 0.115). Every leg of a walk has been asked with `clear_way` in [motion.gd](../game/motion.gd), which takes each circle and wall near it once and says exactly whether the way touches it. That is cheaper than looking every few centimetres. `clear_spot` is for a place, `clear_way` for the way between two that are clear. A walker comes to every bend (`there`, 2 mm) and keeps to the line (`onward`). Don't use `is_equal_approx` for places: out here it forgives centimetres. For a test that can be repeated, `folk.load_dice(number)` and not `folk.rng.seed`.

**Words.** [voices.gd](../game/voices.gd) picks from [voices.json](../game/data/voices.json) by hour, health, acquaintance and recent events held in memory by [world.gd](../game/world.gd). What a traveller has heard is kept for the session only.

**Open questions.** [muse.gd](../game/muse.gd) sends one HTTPS request per question from the server, with limits per traveller and per day. Answers are plain words, at most 220 characters. Any failure becomes a shrug.

**The look (client only).**
- [ground.gdshader](../game/world/ground.gdshader) smooths the painted squares and lets the prouder surface win at each edge. Steering and collision still use the squares.
- [meadow.gd](../game/meadow.gd) lays plants in 20 m cells within a time budget. It does nothing on a server.
- [foliage.gd](../game/world/foliage.gd) builds one mesh of leaves for each tree model from that model's own surface and colours.
- [sea.gdshaderinc](../game/art/sea.gdshaderinc) is shared by the near, far and outer sea. It reads three global shader values, declared in `project.godot` and set by daylight.gd.
- [vista.gd](../game/vista.gd) adds the outlook: how far the land ahead lies below, read from the relief picture, so it loads no tiles.

## 0.44 · Fire, the house kit and cliffs

**Protocol 16** marks the changed world only: tiles, props and collision differ, the messages do not. Archive 11 and bake version 7 are unchanged.

**Fire (client only).** [flame.gd](../game/world/pieces/flame.gd) is one mesh and one draw, moved entirely by [flame.gdshader](../game/art/flame.gdshader). It builds itself in any prop scene. [lamps.gd](../game/lamps.gd) finds fires by their prop, lights the nearest eight places of any kind with real lamps, and gives cube shadows to the nearest fire within 24 m. The Compatibility renderer has no cheaper lamp shadow.

**Building in code.** [forge.gd](../game/world/pieces/forge.gd) joins boxes, beams, slabs and plates into one coloured mesh. [cottage.gd](../game/world/pieces/cottage.gd), [weaving.gd](../game/world/pieces/weaving.gd), [torch.gd](../game/world/pieces/torch.gd) and [crags.gd](../game/world/pieces/crags.gd) use it, so new props need no downloaded models.

**Cliffs.** [landscape.py](../tools/penobay/landscape.py) lists three sites in `CLIFFS`, each with its edge, headland and cove. `sculpt` reshapes the region's relief, which has a post every 8 m. `face` then paints the steep ground as cliff, which blocks walking, and adds up to 4 m of one-metre detail in each tile's height picture so that the lip is sharp. It also closes ground that the camera could not see. `crags` in [build_world.py](../tools/penobay/build_world.py) adds rock columns, fallen blocks and stacks as one mesh for each 48 m square. The ground and the crags share one rock pattern, [cliff.gdshaderinc](../game/art/cliff.gdshaderinc).

## 0.44.1 · Stacked floors meet the living village

**Protocol 17.** 0.42.3 and 0.43 each used protocol 15 for different messages, so the joined build takes a new number. A traveller's row ends with the storey byte; the hour and the residents follow the creatures as in 0.43.

**Residents keep to storey 0.** Their bodies, their walks and their conversations ignore anyone on another floor. The server decides this, as it does everything else.

**One rule for the open cellar.** [room.gdshaderinc](../game/world/room.gdshaderinc) holds the test for what lies over an open room. The ground and the meadow both use it, so plants vanish exactly where the ground does.

## 0.45 · Rivers, surf and tides

**Protocol 18** marks the changed world only: two tiles gained boulders and a third the new pier. Messages, archive 11 and bake version 7 are unchanged.

**Why no live fluid simulation of the coast.** It would take most of the M1 Air's time, and each player would see different water. (A small one for ripples round the traveller came with [clear water](#054--clear-water).) The slow part is solved once and saved as a picture. The moving part is a formula of the clock and the place, so it costs little, never drifts and needs no messages.

**Solved ahead of time.** [water.py](../tools/penobay/water.py) reads the painted ground and writes `game/world/water.png`, one pixel every 2 m. Run it again after painting water (about 17 seconds). It holds:

- **the current,** from steady shallow-water flow: what goes in comes out, deeper water runs faster, and boulders (`RAPIDS` in landscape.py) stand in the way
- **the distance to the shore,** in the water and up the beach
- **how open the coast is** to swell from the west, or how broken the river is

The speeds are scaled so that quick water runs at about 3 m a second. The pattern is solved; the overall pace is chosen.

**Drawn each frame.** [water.gdshaderinc](../game/art/water.gdshaderinc) serves the ground near by and [vista.gdshader](../game/art/vista.gdshader) far away. Waves travel at the root of gravity times depth, which gives the slowing, bunching and turning to face the beach. How the surface and the bed are drawn changed in 0.48: see [clear water](#054--clear-water).

**The client's sea.** [sea.gd](../game/sea.gd) sets one global shader value, `sea_state` (seconds, tide, swell), floats the rowboats, and draws waders at the right height with ripples. It repeats the shader's height formula. `tests/water.gd` fails if their numbers part. The server never loads it: water decides nothing about where anyone can stand.

**Piers.** [deck.gd](../game/world/pieces/deck.gd) says where a pier can be walked and [jetty.gd](../game/world/pieces/jetty.gd) builds it as one mesh and one draw. A deck now carries feet over the beach as well as over water. A gangway bakes as a ramp, like the porch of the mayor's house, and circles along its sides stop anyone climbing up from the sand. The bake version is unchanged.

**A pond painted by hand** still works before water.py is run again. The shader trusts the paint over the picture, and the pond is still water.

## 0.46 · The moon, dark places and hands

**Protocol 19, archive 12.** A snapshot now ends with the moon's age in days, and each traveller's row with what is in their left and right hands. Saves gain `Left` and `Right` under `worn`. The newest save version is `Archive.NEWEST`, used by the game, the server and the import command.

**The moon.** [clock.gd](../game/clock.gd) works out its age from the same clock as the hour: 28 days of 6,000 seconds. `moonlight(hour, moon)` runs from 0 to 1 and is what anything in the world should ask. `gloom` is the darkness left over. On the command line `moon=new`, `moon=full` or `moon=0` to `28` sets it for a test server.

**Dark.** [daylight.gd](../game/daylight.gd) mixes each night between a dark one and a moonlit one, then takes the sky away with `shelter`, how much rock is overhead. A cave tells the stream how deep the viewer stands (`stream.roofs`) and coast.gd passes it on. All of this is on the player's machine. The server never decides anything by what can be seen, so a changed client could see in the dark. That matters only if darkness is ever used against other players.

**Torches in hand** are places in [lamps.gd](../game/lamps.gd) that move. A traveller's own comes first for a light and for shadows. The renderer allows eight lamps on a surface: seven for the world and one for the eye, the faint pool round a traveller with no torch.

**A cave is one shape.** [cave.gd](../game/world/pieces/cave.gd) makes one field from rooms, passages and an outline. The walls, floor, hill and collision circles are all drawn from it, so they can't disagree. The floor is the tile's own ground, so creatures and gathering would work inside with no new code. For another cave, copy the piece and change the lists at the top.

- **From the first step in,** [cave_curtain.gdshader](../game/art/cave_curtain.gdshader) blacks out everything beyond the rock's outline and the arch.
- **Light at the mouth** is in [cave.gdshader](../game/art/cave.gdshader). It takes the sky's light as it is outside, spreads it as it goes in and fades it over about nine metres. `hint` is what is left with no moon.

**Hands.** [hands.gd](../game/hands.gd) mends the imported bodies as they load. It makes a closed left hand from the right one, adds a forearm where a short sleeve ended in nothing, and finds the middle of the grip. The model files are untouched.

## 0.47 · The interface

**One window.** [satchel.gd](../game/satchel.gd) draws the Character, Satchel and Ledger pages, and gives its space to [roster.gd](../game/client/roster.gd) for Travelers. `coast.open_page()` is the only way in, for keys and for the buttons in [dock.gd](../game/dock.gd), so a page and a conversation can never overlap. Each page redraws from the traveller's record and keeps a table of what can be clicked (`controls`, `slots`). The tests look buttons up there instead of guessing at positions.

**Shared drawing.** [vellum.gd](../game/vellum.gd) holds the panel, text that shrinks to fit, buttons, captions and icons. Both the window and [conversation.gd](../game/conversation.gd) are built on it. The resident in a conversation's portrait comes from `Neighbors.figure()`, which also builds the one in the world, so they can't differ.

**The bag.** Rules are in [wardrobe.gd](../game/wardrobe.gd): `spaces()`, `used()`, `room_for()`, `gather()`, `set_down()`, `buy_bag()`. The server decides with them, and solo play uses the same code. `add()` never refuses, so gifts, pledges and older saves can overfill a bag. Anything a player chooses to take asks `room_for()` first. The archive stays at version 12 and gains an optional `pack`, written once the first bag has been replaced.

**Piles.** `drop` is a new command. A traveller may leave six piles, and a second drop within 1.5 m joins the first. Each lasts ninety seconds. Snapshots carry the forty nearest, so nobody can flood the others with litter.

**Friends.** Names in the account file, kept by [vault.gd](../game/server/vault.gd) (`friends`, sixty at most) and sent only to that account in `S_ROSTER`. Changes are limited to two a second, because each is saved. An arrival is told to those who listed that traveller, unless they left less than a minute before. A damaged list is read as empty and never stops a sign-in.

## 0.48 · Growth, credit and helping

**Protocol 21, archive 13.** Messages are unchanged; the version moves because client and server must agree on what a rank does. Saves keep their shape. The standing kept by untraining (`seasoned`) moves to the new scale once, when a save older than 13 loads.

- **[training.gd](../game/training.gd)** holds the curve every skill uses (`mellow`), standing (`measure`, `standing`), what a creature teaches (`teaching`), how far above is too far (`grasp`) and whose blows still teach others (`example`).
- **[world.gd](../game/world.gd)** keeps, for each creature and only during a fight, who dealt what, who drew its bites and how many blows taught nobody (`tally`). `award` turns that into experience when it falls, and `lend_hand` finds the helpers. All of it is on the server and none of it is sent to a client.
- **Raising.** A creature remembers whom it felled and how hard (`felled`) until they rise, it goes home or it falls. If it falls first, what is left to learn moves to the fallen traveller (`fall` in world.gd), together with what each Healer has already had. `credit_raise` pays the difference. None of it is saved.
- **Landing.** `hand` and `wide` in training.gd compare Aim and Force with the creature's lesson. `miss_chance` in [encounter.gd](../game/encounter.gd) rolls it on the server. A client only hears that a swing missed.
- **Solo play** has nobody to share credit with, so only the curves, standing and creatures differ there.

## The way over the lagoon, and the pool on the hill

**Spoilers.** [The way](teachers.md#the-way-over-the-lagoon) · [The pool](teachers.md#the-pool-on-the-hill). Protocol 57, since 0.64.0. The archive stays as it was, and no tile was changed.

**The way over.** [lagoon.gd](../game/lagoon.gd) is the whole rule now: `shine`, moonlight by the clock and only once it is night, against `way.light` in moonlight.json. `look` asks twice a second and puts the site into `map.open_sites`, which the walking rules read as before ([motion.gd](../game/motion.gd) `opening`), so the way back is always free. The two stones, the spring, the held tide and the news of it are gone from the code. The snapshot says in one byte whether there is a way, where it used seven. [lagoon_view.gd](../game/lagoon_view.gd) draws the rocks, one mesh that only adds light, after what lies in the water and before the water’s own surface, and not at all by day or from more than 130 m. `sea.gd footing` lets a walker stand 20 cm under the surface there. The stones, the spring and their markers on tile 7_31 went with 0.68.1.

**In somebody’s own light.** `map.bearers` holds who has one and how far it reaches, and `motion.lit` one’s own. `motion.gd opening` asks `shone_on(p)`: whether the step’s end lies in one of them. So it is one rule for everybody, and nothing is kept for each traveller.

- **The server** (`world.gd lead`) takes them down before anybody steps, and only from those who have one lit. With nobody it is one comparison a tick.
- **A client** is told whose light is their own by the highest bit of the byte for its reach, which counts in eighths of a metre since then. So it is still two bytes, and `own_reach` keeps to the same steps. [prediction.gd](../game/prediction.gd) `shine` reckons where a friend’s light will be at each step from how fast they walk. Without that a friend at its edge was off by up to 1.6 m at 200 ms; with it by nothing, as long as both walk on evenly.
- **What one sees.** `lagoon_view.gd` gives moonrock.gdshader the six nearest lights. `sea.gd footing` raises whoever stands in one onto the rocks.
- **Whoever falls out there.** `lagoon.gd bring` moves a body that neither the moon nor a light holds up, at 1.2 m a second along the way to the south shore, until there is dry ground on all sides of it. The server does it in `step`, solo play in `_physics_process`, each only for somebody who has fallen within 60 m. The wisp's `home` goes with the body, also when ice has thawed under it.
- **Mending on the rocks.** A Healer's hand needs clear ground between the two (`care.gd select_patient`), and that didn't count a way that carries them. So since 0.64 nobody could be mended or raised out there. Now it asks `motion.opening` as well. The same goes for the other hidden ways, for whoever has them open.
- **What a wisp is sent.** `wisp.gd veil` says there is no way, as before, takes the moonlight off everybody within 60 m of the lagoon, and elsewhere takes away the bit that says it is their own. So a changed client can't draw the rocks. In solo play they are hidden while one is a light.

**The pool.**

| File | Role |
| --- | --- |
| [moonlight.json](../game/data/moonlight.json) | Every number and every word of it |
| [moonlight.gd](../game/moonlight.gd) | What a traveller has of the light, `book.moon`: the last night they were given any, which only Pip’s remark goes by, the seconds left, and whether Pip has scolded them. All rules about it are here |
| [moonpool.gd](../game/moonpool.gd) | The pool. The lagoon’s pattern: `advance` with everybody near, which returns whoever has just been given some |
| [moonpool_view.gd](../game/moonpool_view.gd) | Its rim, water and eggs, in place of `growing_pool` in lagoon_view.gd. Client only |
| [moonglow.gd](../game/moonglow.gd) | The light on somebody: over what they wear, in the air, and in ripples over the ground. Client only |

**Who decides.** The server online, the game solo, in `world.gd steep` and `coast.gd steep`. A client has nothing to ask for and sends nothing but its steps.

**An empty place costs nothing.** Twice a second the server asks who is within 14 m, one distance for each traveller, and with nobody there it does no more. The view leaves off beyond 60 m. Only the seconds of whoever has the light are counted, once a second, with the weather.

**In the snapshot.** The byte that says whether the lighthouse’s glass is at work has a second bit for the pool, and then one byte more: how bright the eggs are, for viewers within 50 m. The first name in a traveller’s row says by its highest bit that two bytes follow: how far up them the light stands, and how far it reaches. Whoever has none costs nothing. `view()` says nothing of the pool’s light, so a client knows no more of its own than anybody can see.

**The house beside it** (0.85) is two pieces built in code, for use elsewhere in other sizes. [turf_house.gd](../game/world/pieces/turf_house.gd): width, length, logs to the eaves, overhang, arms for a boat, a paddle, and the place where a board has been. Its door is +z, which stays to the south. [canoe.gd](../game/world/pieces/canoe.gd): length, width and how weathered. About 9,600 and 2,600 triangles, each one mesh, and the grass on the roof is one MultiMesh of the meadow’s cards ([turf.gdshader](../game/art/turf.gdshader)). Snow, autumn and the empty floor under it come by themselves, as for every building.

- **Smoke by the clock.** `lamps.gd` lists the pipes in sight (`noons`) when a tile comes or goes, and tells them how much they smoke when that changes. With none in sight it does nothing.
- **Two questions** are in moonlight.json (`asked`). `Moonlight.questions` puts them among the offers of whoever has been in the pool, and `Moonlight.answer` answers nobody else. The server does both.

**In the save** it is `moon`, and only for somebody who has been in it. It is read with care, like a pocket: a spoilt one is as if it had never been. An older game drops it and opens the traveller all the same.

**While it climbs.** `woken` is how bright the eggs are after so many seconds, `climbed` how far the blue has come. Both rise to the very end. [moonglow.gd](../game/moonglow.gd) sees from the numbers alone that it is climbing (`_rising`) and draws it much stronger than afterwards. When it reaches the top it sends the wide ring (`_crest`) through [moonwater.gdshader](../game/art/moonwater.gdshader). Nothing more is sent for that, and whoever signs in with the light on them gets no ring.

**When it can’t.** `moonpool.gd dare` is the brightness of the eggs for somebody who stands still in the water on a right night with a light in the way. It goes out in the same byte as always. `Moonlight.nightfall` says when it is dark enough, for the pool and for Pip’s night lines ([voices.gd](../game/voices.gd)). For everybody else night begins at 21, as before.

**Nights are counted from noon to noon** (`night_of`), so that midnight changes nothing.

**Is it lit by moonlight?** `world.gd moonlit(place, storey)` on the server and `coast.gd moonlit` on a client both come down to `Moonlight.falls_on`. Whatever is one day only to show in it should ask there.

**The light itself** is one of [lamps.gd](../game/lamps.gd)’s seven, found on the travellers like a torch. A lamp can have a `level` now, and the eye that sees a little in the dark gives way to it by as much.

**The lesson.** `requires: {"moonlit": true}` in teachers.json makes a teacher `hidden` ([services.gd](../game/services.gd)) from whoever has never been in the pool: no refusal, no offers, and no answer that differs from the one to nonsense. `Training.title` turns the word in the saves into the one that is shown. With the lesson the archive is 19, so that an older game leaves such a traveller alone instead of failing on a skill it doesn’t know.

**Their own light.** With the lesson it is protocol 59 and archive 19 (0.69.0). `moonlight.gd turn` lights it or puts it out, `burn` takes the Spirit each step while it is on, and `pass_by` counts the cold once a second, with the weather. The server does it for guests and `coast.gd` alone in solo play. The one new message is `light`, `on` or `off`, and it is ignored from whoever hasn’t ten ranks. The cold is `player.cold`, which only [care.gd](../game/care.gd) reads. The save’s `moon` has `cold` as well. Whether the light is on is never saved. A client is told `light: [on, cold]` in `view()`, and only once they have it. Others see the same two bytes as of the pool’s light.

**What shines on somebody.** A part of a figure has room for one material over it, so [traveler.gd](../game/traveler.gd) `overlay` alone decides what that is, and hangs the others on it one behind the other (`next_pass`): paleness on the face, moonlight, then mending or giving. Added up they would be white. So while both shine, `shared` in moonlit.gdshader keeps the blue inside and `moonlit` in healing_rim.gdshader keeps gold and red to the edges. The face has a moonlight of its own (`mask` in moonglow.gd), which gives way as it goes pale.

**A place on the bar for what is still to come.** `bar.gd coming` holds what isn’t theirs yet and was pushed out of its place. On the day they get it, it takes the first place that looks empty. On a full bar it stays on the Abilities page. In client.cfg it stands behind a `|`. A bar kept before that has none, and so the light counts as still to come there.

**The ripples on the ground** read the depth picture, as the cave’s curtain does, and add light where the ground is. One box is drawn for each traveller who has the light, about 11 m across. The lowest level of detail leaves them out.

**Standing in it.** The pool lies on the grass, and no tile was changed. `pool_view.depth` draws whoever is in it 30 cm lower. `meadow.gd ponds` keeps the grass out.

## Where a traveller has walked

*Since 0.64.* [walks.gd](../game/walks.gd) ticks each square of 32 m that somebody alive sets foot in, 36 to a tile. It is what [a wisp](project-status.md) will go by. `world.gd` ticks on the server, in the step that has just moved them, and `coast.gd` does the same in solo play. Nothing runs for whoever stands still.

- **It is the traveller's own and secret.** It is in `record()`, which is saved, and not in `view()`, which is sent. No message reads or changes it, so a client can only walk.
- **In the save** it is `walks`, one line of text: seven bytes for each tile they have been in, as base64. It is written out again only when a square is new. A road from Pebblewick to Fort Rostock is 216 characters, every square of the world 12,152 since the Upper Lakes (0.100).
- **A save without it, or with a spoilt one,** opens as it is, with nowhere walked. So the archive's number stays, and 0.63 opens such a save too, but drops the line when it next saves.
- **Being put somewhere** (F9, a font) ticks nothing until the next step.

## Getting up as a light

*Since 0.71.* Whoever has fallen may leave their body as a wisp. [wisp.gd](../game/wisp.gd) holds the rules and the one step that moves it, for the server, solo play and a client's prediction. [wisp_view.gd](../game/wisp_view.gd) draws it. The numbers and words are in [wisp.json](../game/data/wisp.json).

- **The body stays a traveller like any other,** where it fell, with health, save and all. The light is `Guest.light`, a place and a speed, and `world.adrift` lists who has one. No creature, blade, resident, gate or traveller looks there, so nothing touches it and it wakes no land.
- **Where it may go** is `walks.gd`, asked on the server every step. Close to unknown ground the mist holds it more and more. The square they lie in is always open. **Spoiler:** a square may reach from ground that everybody knows into a place that has to be found. Those are listed in wisp.json (`unfound`: the islet in the lagoon, and the cove under the southern cliff), and a light is kept out of each until its owner has stood in it. Which they have is `found` in the save, a bit for each, read with care. The doorways of the hive work for it as they do for a walker.
- **What its owner is sent** is their own row, moved to the light, and people within 34 m who stand on ground they know. No beasts, goods, finds or works, and no voice from the mist. So a changed client has nothing to show. The land itself is in everybody's files.
- **What others are sent** is a number, new each time, and where it is: 4 bytes a light, at the end of the snapshot. Without lights near there is not one byte. Beasts have rows of their own, so a changed client could tell a person's light from the marsh's, but never whose it is.
- **Its owner is told 21 bytes more,** and three for each settlement: where they lie and the 7 by 7 squares round the light, which is all that a client ever knows of its walks. It guesses its own way with them.
- **The way to help** ([wisp_way.gd](../game/wisp_way.gd)). When a light gets up, the server spreads out from each settlement its owner has been to (`havens`), 80 squares a tick, over the squares they know and through the doorways of the hive, and notes how far each square is. From then on the light's own square says which way is nearer. The glow points at most three squares ahead, and never across ground they don't know, so going straight for it gets you there. The shortest way is the brightest. Within 40 m it goes out, since there are real lights.
- **It has no voice.** The server refuses speech, sharing, unsharing and sensing. Those who share with somebody are still told when they fall; `bonds_know` in wisp.json turns that off.
- **A fall gets deeper** as before for two minutes and then ten times slower (`care.gd deepened`), whether or not they have left the body. The seconds they have lain are saved as `state.lain`, so that it doesn't start to hurry again after signing in. Without it a save opens as before, so the archive keeps its number.
- **The picture:** the mist is one quad over the whole view that reads the depth of what was drawn, clears round warm things (up to 24) and closes on unknown ground. Grass, beasts, weather and what floats in the air aren't drawn meanwhile. The thread is one mesh laid out in its vertex shader. Both are made the first time somebody needs them. The tiles about the body stay loaded, so coming home loads nothing.
- **Solo play** has a friend for it: the helper of F10 follows the light and raises you ([friend.gd](../game/friend.gd)). X falls at will.

## Bodies that are moved

Two things move somebody who has fallen: the lagoon (`lagoon.gd bring`) and, **spoiler**, what lives in the Blackspruce ([dragged.gd](../game/dragged.gd)). Both run on the server in `world.gd` (`walk`, `drag`) and in solo play in `coast.gd`, take where the body lies and give back where it lies next. A light's `home` follows by itself in the next step.

`dragged.gd advance` keeps one `Hold` for each who lies there, on their Encounter. It goes in steps under 3 cm, asks `may` for every one of them, and looks ahead 3.2 m with `constrain`, as a walker would. Nobody's step moves creatures when nobody near is on their feet, so it moves its own, and sends the rest of the pack up the trees (`disperse`).

[furrows.gd](../game/furrows.gd) keeps the lines, at most twelve in the world, unsaved. The server sends each client the parts that show from where it stands, whole, twice a second while there are any (`S_FURROWS`). [furrow_view.gd](../game/furrow_view.gd) lays them on the ground as one strip, one draw call.

## Wisps that cannot be caught

*Since 0.71.* A creature with `elusive` in [creatures.json](../game/data/creatures.json) is hit as often as `Training.finds` says and no oftener: a curve over the traveller's hand (`landing` in teachers.json) that ends at `elusive`. `miss_chance` answers for a blade. For an arrow the server asks `Encounter.dodges` when the two meet. A miss flies on to where it was going, and the archer's own machine, which only foresees flights, always lets it fly on. The line on the ground doesn't mark such a creature either. Nothing else in the game takes health from a creature, so there is no way round it.

The habit `lure` in [wild.gd](../game/wild.gd) never attacks. It keeps ahead of whoever follows, goes round them and not across, and runs from anybody within `flee_radius` at a runner's speed, inside its own ground. It minds the nearest traveller only, so two or three can cut it off. Those in the Blackspruce are the variant `far_wisp`, drawn exactly like the marsh ones and like somebody's own light. Their dens are in `CHOSEN` in tools/penobay/wilds.py. `hums` is the part of them that hum; which ones comes from their number, so every client agrees without being told.

## Going to ground

*Since 0.71.* [earth.gd](../game/earth.gd) has the rules, for the server and solo play alike, [earth.json](../game/data/earth.json) every number and word, and `Services.depart` does it. A shrine with `broken` can be touched and answers with its own line, but it is never remembered as the way back and never the nearest. `reminders` holds what four people in towns say, once each, to a traveller who has touched no whole shrine yet; `Services` puts it in front of the greeting, and leaves it out when there is a scolding to give.

- **Asked first.** "ground" only answers with what he'll want, by how often they have gone while their star was up. "return" is the choice. The client asks for a second press.
- **Where.** `statues` in the file. Once a second whoever is alive and within `touch` metres of one has touched it. They come up at the nearest of those, or at the first in the list. **Nothing stands on the tiles yet.**
- **What is owed** is `debt`, as before. The hours run in `Earth.wear`, once a second of play.
- **In the save** it is `earth`: how often and until when, what was owed and for how long, the shrines touched, the mud. It is read with care, so a spoilt one costs nothing but itself, and the archive keeps its number.
- **Mud** is one bit of the byte for what they wear on their legs. Each client lets it fade by itself ([mud.gd](../game/mud.gd)) and `traveler.gd` `overlay` lays what shines over it.

The shrines themselves are two props, `props/shrine/whole` and `broken`, shaped by [earth_shrine.py](../tools/earth_shrine.py): the stone has its own look (`statue.gdshader`), and the tree wears the wild woods' leaf sheet, so it turns, falls and takes snow like any other. Where the game thinks they are (`earth.json`) and where they stand (the tiles, and `build_world.py` for a full build) must be changed together; `tests/earth.gd` looks for them.

## 0.62 · The lighthouse, the needs and the coal

Protocol 56, archive 17. **Spoilers.**

| File | Role |
| --- | --- |
| [lighthouse.gd](../game/world/pieces/lighthouse.gd) | The tower: its six floors, walls and stairs, all made in code, and the numbers the glass needs |
| [lighthouse_view.gd](../game/lighthouse_view.gd) | What moves and shines on it, by night and by day. Client only |
| [farland.gd](../game/farland.gd) | Woods, houses and lamps too far away for their tiles, for whoever stands on the gallery |
| [needs.gd](../game/needs.gd), [needs.json](../game/data/needs.json) | What people are missing: the day’s lot, what each traveller has done about it, and the words |
| [needs_view.gd](../game/needs_view.gd) | The things themselves, where they lie. Client only |
| [coal.gd](../game/coal.gd), [ember.json](../game/data/ember.json) | The coal: how awake it is, what Sella and Cobb make of it, and what happens when an ember goes dark, and what older saves turn into |
| [sunglass.gd](../game/sunglass.gd) | The lighting. The lagoon’s pattern: `advance` with everybody near, `state` for the snapshot |
| [ember.gd](../game/ember.gd) | The lump in the palm, black to gold, in place of the painted figures’ moonstone mesh |
| [hum.gd](../game/audio/hum.gd) | The hum of an ember at work, for mending and for the warm spot. Reusable |
| [sitting.gd](../game/sitting.gd) | How somebody sits down with a cup |

**Who decides.** The server online, the game solo, as with the lagoon. `world.gd shine` and `coast.gd shine` do the same thing in the two places. A client sends only `find`, with no place and no thing, and the usual answers in a conversation.

**The day’s lot is worked out, not sent.** Everyone has needs.json and the day, so a client knows for itself what lies about. It is told which things its own traveller holds and whom they have helped, never when. That is enough to draw the rest.

**The coal is told in words.** `view()` sends its name, never how far along it is. In the hall of the lighthouse a Traveller’s coal shows in their hand, through the bit of the player’s row that says a Healer has theirs out.

**The Sun and the cloud are the ones you see.** `Sunglass.azimuth` reads the light’s own path in [daylight.gd](../game/daylight.gd), and `hidden` the sums of the cloud shadows in [skies.gd](../game/skies.gd), which are static now so that the server can do them. It has no sky.

**How bright an ember burns** is one number in one place, `wardrobe.gd ember()`, 0 to 1. `care.gd equipped` asks it whether the ember mends, and `coast.gd hold_out` and `companion.gd` how it looks. Today it is only 0 or 1. Anything that should make an ember burn lower belongs there. `Coal.put_out` is called in `Services.depart`, beside the new star. For others a dark ember is the highest bit of the byte that says what somebody is.

**In the snapshot** the glass takes one byte, and eleven while somebody is at it, for viewers within 600 m.

**What an old save becomes.** `moonpool_call` in `visits` is somebody the spring had answered: Sella gives them a coal that is awake. `unbound_moonstone` means an ember that is lit but not pledged. Healers need nothing changed. A spoiled pocket or coal empties itself and never costs anybody their traveller.

**The gallery’s camera** swings round behind whoever walks the rail ([vista.gd](../game/vista.gd) `gallery`). Steering turns with it (`coast.gd turn`). Nothing else in the game turns the view.

## 0.60 · Looks

Protocol 53, archive 16. [Looks](looks.md) has the nine numbers, the pictures behind them and how to add a colour.

| File | Role |
| --- | --- |
| [guise.gd](../game/guise.gd) | What each people may choose, what a guise means, and laying it over a painted figure |
| [guises.json](../game/data/guises.json) | Every colour and pattern, its name, and who is offered it |
| [painted_guise.gdshader](../game/art/painted_guise.gdshader) | The colours themselves. Only a figure that has chosen something uses it |
| [mirror.gd](../game/voyage/mirror.gd) | The barber's mirror. `voyage.gd` opens it after the haircut |

**What the server believes.** `passage` and `land` carry the guise as nine numbers in one line of text, because a client's message may hold no lists. `Guise.tidy` puts back to 0 whatever that body isn't offered. It reads clients, saves and bookmarks alike, so a spoilt guise costs somebody their colours and never their traveller.

**What others receive.** The byte that says which body also says, by its highest bit, whether nine more follow. A traveller as painted costs nothing extra.

**Order.** `Traveler.set_body` clears the guise, so call `set_guise` after it. A hooded traveller, or a game master, shows none and keeps their own.

## 0.59 · Seasons and weather

Protocol 51, archive 15. A traveller's save says nothing about weather, except `ice` in its state while they are out over a frozen lake.

| File | Role |
| --- | --- |
| [clock.gd](../game/clock.gd) | The hour, moon, month, season and `day`, a count of world days since 1970. Months begin at the new moon |
| [zodiac.json](../game/data/zodiac.json) | The twelve months, and a figure for each: its stars and the lines between them. How many months are listed sets the length of the year |
| [weather.gd](../game/weather.gd) | The weather itself, and every rule that depends on it: cold, snow, ice, torches, leaves |
| [trails.gd](../game/trails.gd) | Snow trodden into paths |
| [motion.gd](../game/motion.gd) | `underfoot`, `footing`, `frozen`: walking in it. `thaw`, `ashore`: being fetched from a lake |
| [skies.gd](../game/skies.gd), [star_signs.gd](../game/star_signs.gd) | What it looks like. Clients only, and they decide nothing |
| [weather.gdshaderinc](../game/art/weather.gdshaderinc) | The same sums for every shader |
| [forecast.gd](../game/forecast.gd) | The W panel. Built only in solo play |

**The server works it out, clients are told.** The server draws a random number once and keeps it in `weather.json` in world-data. All weather follows from that number and the day, so a restart finds the same storm. The number is never sent, because it foretells every storm. `S_WEATHER` is 64 bytes (63 before 0.59.2), on arrival and every two seconds. A client takes the rounded values as they are, and so does the server, so prediction walks through exactly the server's snow. Solo play runs the same code itself.

**One number for cold.** `coldness(place, height)` grows northward and uphill. Snow, drifts on lakes and ice are kept for eight coldnesses, two degrees apart, and any place reads between them. That is 24 numbers for the whole world. `COLDER` is written twice, in weather.gd and in the shader, and `tests/weather.gd` fails if they differ.

**An hour at a time.** Each hour adds what falls as snow, melts by the degrees above freezing, washes away in rain and settles. Ice follows the cold of the past six days. Going back or far ahead plays the year again from midsummer, when nothing lies.

**Walking.** `footing` returns how much pace is kept, how slippery it is and any slide downhill. With no snow it returns nothing and movement is the same to the bit, which the seeded replay confirms. Creatures use it too. A lake is `frozen` only if its water is still and its ice bears, so rivers and the sea never are.

**The thaw.** `thaw()` runs once a second for each traveller, in solo play and on the server. `ashore` looks along 96 lines and leaps as far as the water chart allows, so the widest lake takes about a millisecond and 20 at the very most. `mainland` floods the chart from a place until it is 240 m away, and keeps the answer. `crossed` is set by a step on ice and cleared on the mainland, or by a door. `resume` does the same at login.

**The warning.** The hour after next is worked out ahead (`_later`) and then kept to, so `Weather.gives` knows whether a place still bears in 1 hour or in .3, rounded as it will be sent. `Motion.listen` turns that into one line for each. Only the server can know: a client gets the line, and [soundscape.gd](../game/audio/soundscape.gd) starts the groans and cracks from those words. `Services.ice` is the whole second for one traveller, in solo play and on the server, and `soak` is the price.

**Spring.** `Weather.leaves` gives leaves turned and leaves gone. Gone but not turned means spring, and [flora.gdshader](../game/art/flora.gdshader) then draws the same sprays from [buds.png](../game/art/flora/buds.png) until each is due its leaves. No extra draws, and fewer sprays than in summer.

**Paths.** A byte for each square metre, in patches of 16 m, at most 3,000 of them. A walker's stride packs four cells. `news` lists what one traveller has yet to hear within two patches, and `S_TRAILS` sends that three times a second. What they leave behind is told as gone, so a client never keeps an old one. The server alone lays them.

**Stars.** One sphere, turned by a single rotation about the pole: 337 turns in 336 days. The figures and the plain stars are fixed to it, so nothing can drift apart. `fixed(sign)` works backwards from where a figure should stand on its first midnight. A month with no stars draws nothing.

**The plain stars** are a list too, since 24 December: `ordinary()` in star_signs.gd, about 6,440 of them in one mesh, made at start in about 40 ms. Before, sky.gdshader worked them out for every pixel from a sum that graphics chips round differently. Now each star's place and brightness come from its own number through `lot()`, in whole numbers, on the processor, so everybody has the same ones and no star depends on another. [stars.gdshader](../game/art/stars.gdshader) can only dim them: by dusk and moonlight (`clearness()`), haze, cloud and the moon standing before them, the faint first. The sky and the stars read the same thin clouds from [high_cloud.gdshaderinc](../game/art/high_cloud.gdshaderinc). A star could be added later without moving any other. `tests/weather.gd` keeps the sum of all the numbers and fails if anybody's sky would change.

**Spoiler: a new star for whoever departs** (0.60.1, protocol 55). [new_stars.gd](../game/new_stars.gd), lit from one line in `Services.depart`, so whatever departing becomes can light one the same way. Nothing in the game may ever say so: no log line, resident or player's page.
- *What it is.* Three whole numbers: two for its place on the sphere and the minute of the world it comes out. After a departure by day that is dusk. By night it is 20 to 60 seconds later, over about 25 seconds. It goes at the dawn after its second night. A night with less than an hour or so left doesn't count.
- *Where.* It crosses the usual view 5° to 17.5° up, within two hours of its first midnight, whatever the month. So each is in that view, in the dark, for an hour or more each night. New stars keep 1.5° apart, and closer once it is crowded; at most 400, oldest out first.
- *Who knows.* The server keeps them in `sky.json` in world-data, without names. `S_SKY` holds eight bytes a star, all that are out, sorted by place, on arrival and when the list changes. A client hears of a star only once it is out. Somebody who reads the network at night could still notice that one follows a departure, as anybody looking up could. Solo play keeps its own `sky.json` beside the save.

**Names of months** are for the solo panel. `Weather.describe()` numbers them, because the server's log and console use it.

**Drawing.** Eight shader globals hold it all, set when it changes. Nothing reads the screen back. Rain and snow are one mesh of 2,600 cards moved in the shader. A path is a sheet laid over the ground, one mesh to a patch. Things with plain materials get snow as an overlay, only in tiles where some lies.

**Haze on glowing things.** Rain and snow bring the haze up close. The renderer lays it over a whole card, clear parts too, so a surface that adds its light (flames, sparks, water) lays its own through [mist.gdshaderinc](../game/art/mist.gdshaderinc). Without it a campfire in a snowstorm was a white square. `tests/weather.gd` checks that new ones do the same.

**Arguments** for solo play and a development server: `season=winter` or `month=9` (the first of spring is 0), `weather=clear|fair|cloudy|drizzle|storm|thunder`, `snow=30` and `cold=8`. A production server ignores the last three, and nothing sent over the network can set any of them.

## 0.59.2 · Puddles and thunder

Protocol 53, archive still 15, no tile changed. `S_WEATHER` ends with one more byte, how thundery it is.

- **Which storms.** `storm_in()` in [weather.gd](../game/weather.gd) marks some of the stronger summer storms, and `sky()` lets the thunder come and go in them by the hour. Clients are told only the present moment.
- **Which strikes.** [thunder.gd](../game/thunder.gd) cuts the shared clock into stretches of 11 seconds. Each has at most one strike, in its first half, so no two are within 5.5 seconds. Moment and place come from a public sum of the stretch's number. Clients agree without a message, and nothing is given away about later storms. Places repeat every 3 km, so there is always one within hearing.
- **The flash.** `skies.flash` is one swell and one fading. `daylight.gd` `struck()` adds it to the sky's light before a roof or rock takes its share. [shafts.gdshader](../game/world/pieces/shafts.gdshader) lets it in at every window, whichever way the sun stands. `picture/lightning` in the profile turns it off.
- **Puddles.** `puddle_bed` and `puddle_edge` are written twice, in [weather.gdshaderinc](../game/art/weather.gdshaderinc) for the ground and in [skies.gd](../game/skies.gd) for feet, and `tests/thunder.gd` fails if they differ. They use the whole-number pattern the cloud shadows do, so a card and the code agree. The mirror is the sky's own colours (`mirrored_sky`), not the screen read back.
- **Splashes.** One MultiMesh of 48, moved in [splash.gdshader](../game/art/splash.gdshader), laid by the same strides that leave prints in snow.

## 0.59.2 · What stands under a roof

Protocol 53, archive still 15. 0.59 only knew one roof, the mayor's house, because `open_sky` asked for a floor plan. Now [roofs.gd](../game/world/roofs.gd) lists dry boxes for every prop with room to stand under it. [How to add one](workshop.md#under-a-roof).

- **Baked.** Each tile that has any gets a `roofs` list in world places: `[east, north, width axis east, north, half width, half length, dry below]`. 23 of 951 tiles do. It is part of the tile check, so server and clients agree. A prop's entry is one of the tile's inputs, so changing it rebakes only the tiles that use it.
- **The rule.** `map.roofed(place)`. Through it `motion.gd` `open_sky()` keeps rain off torches, and `snowed()` returns nothing, so there is no wading, no sliding, no prints and no path. Prediction stays exact, since both ends read the same boxes.
- **The picture.** [roofed.gdshaderinc](../game/art/roofed.gdshaderinc) is shared by the ground, the snow on things and what falls. The first two are told only of their own tile's boxes. What falls is told of the nearest within 40 m, again every 4 m. A tile without any keeps the shared snow material and skips the loop.
- **Two numbers where there was one.** `skies.open` is whether they are under the sky, for sound and torches. `skies.air` is how much of what falls is seen: all of it from under a tent, none from inside a house, a cave or below deck.

## 0.58 · Inside, the outside is hidden

Client only, in the taverns, the mayor's house and aboard the Marigold. One message says a little more (below). [How to use it](workshop.md#indoors).

- [walk_in.gd](../game/world/pieces/walk_in.gd) turns the traveller's place into `amount`, 0 in the street to 1 inside, and registers with the stream as `stream.house` while it is above nothing. It clears itself if its tile is freed.
- `coast.gd` hands that on each frame: to `daylight.gd` and `lamps.gd` as `housed`, and to `ambient.gd`. Creatures, residents and other travellers ask `stream.hides(place)` before they are drawn. The server is not told and decides everything as before.
- The sun is stopped by a second copy of the house that casts shadow and is never seen. Its shader leaves out whatever lies between the sun and a window or door, using the `air_toward` direction `daylight.gd` already shares. The room adds no lamp with shadows.
- **Aboard,** `voyage.gd` does the coast's part: `ship.closed` stands in for `housed`. The hour at sea is the ship's own (`HOURS`, `due()`). It catches up with the story in the hold and as the sun goes down.
- **The hour ashore.** `S_VOYAGE` now also carries the world's `hour` and `moon`, since nobody at sea gets snapshots. `clock.gd` `follow()` keeps time from there. Someone still aboard is also sent the weather, for the hour in port.

## 0.58 · The passage

Protocol 49, archive 15. A new traveller wakes aboard ship and is not in the shared world until they go ashore.

| File | Role |
| --- | --- |
| [voyage.gd](../game/voyage/voyage.gd) | The crossing: stages, prompts, rats, sleep, port. While it runs, `coast.gd` asks it before the map, creatures and prompts of the coast. `put_back()` returns them |
| [plan.gd](../game/voyage/plan.gd) | Where walls, doors, stairs and furniture are, and what may be walked on. No drawing |
| [ship.gd](../game/voyage/ship.gd) | Builds the ship from that plan and shows one floor at a time |
| [manners.gd](../game/voyage/manners.gd), [parley.gd](../game/voyage/parley.gd) | Who says what, and the conversations |
| [voyage.json](../game/data/voyage.json) | Every word, the number of rats and the pay |

**Three floors.** `HOLD` 0, `BELOW` 1 and `ABOVE` 2 in the plan. Creatures live on the lowest floor of any building, so the hold is the lowest. To move a wall, change the plan: the ship and `tests/voyage.gd` follow it. The test also measures the open floor of every room and fails if one becomes cramped again.

**What the server believes.** `passage` carries five values: stage, sex, people, rats and, since 0.60, the [guise](#060--looks). `Wardrobe.passage` checks them for sense and they are kept as a bookmark. `land` names a body. The server accepts it only from a traveller still at sea and only if it is one of the fourteen, then gives the fixed reward if they never had it (`sailed`). Everything else aboard has no effect ashore.

**Bodies.** `Wardrobe.BODIES` lists the painted figures, `cloaked` and, since 0.111, `gamemaster`. A snapshot sends a place in that list, so only add to its end. `FORMER` says what older bodies become. `Wardrobe.chosen` keeps those two out of a player's hands; only [admin.gd](../game/server/admin.gd) gives the second. `frame.glb` holds the skeleton and clips the older resident bodies still need from the retired human.

**A fault this found.** The sea bed is lowered in its shader, so the engine still judged it by its undisplaced box and dropped patches near the top of the picture. `ground.gd` now allows for it.

**Blows that land.** [blows.gd](../game/blows.gd) is a client-only node under the coast. It watches creatures' hit flashes, which solo play and the server both tell, and draws drops and marks in two batches. `landing()` says whose blade it was and how long until it arrives. The soundscape and [beast.gd](../game/beast.gd) wait the same time. It decides nothing, sends nothing and has its own random stream.

## 0.57 · The bow online

**The server shoots.** Every guest's `Encounter` has an `archery` ([world.gd](../game/world.gd)). A client sends what the hand does: aiming or not, a direction, a pull from 0 to 1, and `let_go`, a count of shots let go of. The server draws the bow at the traveller's own pace, and takes the arrow, the Balance and the Health. Claiming the longest pull at once gains nothing, as it has still to be drawn.

**Protocol 48.** Steering is 16 bytes: flags (walking, aiming), pull and `let_go` joined it. `let_go` is a count and not a moment, so a lost packet delays a shot and never loses it. Aiming that stops without the count moving is a bow lowered. A link gone quiet for 20 ticks lowers it too. A traveller's row has 33 fields: bow in hand, how far drawn, arrows, and the last shot as `[number, from, way, far]` for 0.75 seconds. Others are told only whether there are arrows, not how many.

**A client foresees its own aim.** `Archery.foreseen` draws the line, plants the feet and lets the arrow fly at once, and never spends anything. `trace` gives the same answer everywhere, so everybody works out another player's arrow from the last shot alone ([companion.gd](../game/companion.gd)). What an arrow did is the server's to say, so the log line comes a moment later.

**Targets** are markers on tiles ([target.gd](../game/world/markers/target.gd), [workshop](workshop.md#4-dens-residents-regions-ways-the-font-and-the-arrival-point)), baked to `Map.targets` and solid to walkers. `first_butt` in [archery.gd](../game/archery.gd) finds the one a shot would meet: within half a metre of its middle, and no more than 0.4 m short. A shot that meets one ends as `BUTT`. A creature in front is met first.

**What a client learns.** Its own view gains `quick`, the pace of its draw, so that the line grows as fast as the server's. It says how far the traveller has come in Aim about as much as their Balance does already.

**The loan** is `training_bow` in `visits`. [services.gd](../game/services.gd) lends it and fills the quiver; `take_bow` in [wardrobe.gd](../game/wardrobe.gd) refuses without it and keeps one thing in the hands. `Archery.force` is what an arrow is worth in blows: `BLUNT` for the loan, `PROPER` for a real bow to come. Parts of a blow wait in `Creature.pierced`, now a fraction, until they make a whole one.

## 0.56 · A bow to try

**The rules** are in [archery.gd](../game/archery.gd): aiming, drawing, an arrow's way and what stops it. `Encounter.archery` holds one, in solo play and [since 0.57](#057--the-bow-online) for every guest and client. In an encounter that isn't given one it is null and nothing changes.

**It is told three things:** a direction, how far back the string is, and when to let go.

**The draw.** `pull` is how far off the cursor is, 0 to 1, and `asked()` turns it into metres. `drawn` grows toward that at `pace(player)`, and `reach()` is what would fly now. `player.quick` comes from Aim in [training.gd](../game/training.gd). The cursor is measured from the traveller on the screen (`from_hero` in [coast.gd](../game/coast.gd)), not from its middle: they differ where [vista.gd](../game/vista.gd) lifts the view.

**What an arrow does** is in [encounter.gd](../game/encounter.gd): `pierce` for the wound and `provoke` for the answer, with the wild creatures' own answers in `Wild.provoke`. Health is counted in whole blows, so parts of a blow wait in `pierced`. `Creature.hurt()` counts them; use it rather than comparing Health.

**What is seen** is in [archery_view.gd](../game/archery_view.gd) (the line and arrows) and [bow.gd](../game/bow.gd). There is no clip for drawing a bow: `raise_bow` in [traveler.gd](../game/traveler.gd) holds both arms out in code, as the torch does.

## 0.56 · The System window

**It asks, others do.** [system.gd](../game/system.gd) draws the window and calls the same functions as the keys: `set_view`, `set_readout` and `quit` in [coast.gd](../game/coast.gd), `set_window` and the rest in [display.gd](#061--the-window-and-the-level-of-detail), `set_muted` and `set_volume` in [soundscape.gd](../game/audio/soundscape.gd). It reads their state each frame it is open, so a key and the window can't disagree. `coast.open_page("system")` opens it. It is not a tab of the traveller’s window, because six words do not fit across that, but only one of the two is ever open.

**What is kept** goes to `user://client.cfg`, `[picture]` beside `[sound]`, through `keep` in [profile.gd](../game/client/profile.gd). An online session holds its own copy of that file, so `keep` writes to both. Only the scene the game itself runs reads or writes `[picture]`: a scene built by a test does neither.

**The list of keys** is the table `COLUMNS`, written by hand. When you add a key to the game, add it there: `tests/system.gd` reads the source for keys and fails if one is missing. The keys can’t be changed by the player yet.

## 0.82 · Born to a people

- **Where it lies.** `training.gd` `apply(p, role, xp, born)` puts born ranks on top of the effective ones (`with_birth`), after Fitness and the blends, and nowhere else. `hand`, `standing`, `turned` and `bright` still go by what was learned. `lean` is `mellow` that runs on below nothing.
- **Who has one.** The word `born` among a traveller's `visits`, set by `land()` in wardrobe.gd where there are births. `Training.birth(visits, body, under)` gives what it means, for the record and for the archive, which has to know that a Frosk holds more Spirit than their lessons say. Without the word it is `{}`, and `apply` gives what it always gave.
- **Less than no Force** becomes `player.feeble`, the part of the blows that land and do nothing (encounter.gd `blow`). It draws from the generator only when there is some, so seeded replays without it are unchanged.
- **Nothing new crosses the network.** The server decides at the gangway, by `World.births()`, and a client only says which body. `Training.ABROAD` is `online` in peoples.json, which is `true` since 0.91. On a development server **F7** changes who somebody is for good, with what they are born with.
- **One more crossing.** `services.gd` `cross` is Tarn's part, two steps like Ommet's. Its answer has `sails`, which never goes to a client: `host.gd` `cross` takes them out of the world, puts them aboard (`sail_again`) and sends the passage as for any newcomer. A client that is told of a passage while in the world leaves it first (`shared.gd`).
- **Saves.** Archive 25. The word in an older save is dropped.

## 0.80 · A Fighter's ember

- **Who has one.** `wardrobe.gd` `has_ember()`: every Healer, and a Fighter with `Coal.LIT` among their `visits`. For a Traveller the same mark still means an ember that is lit and not yet theirs.
- **How bright.** `training.gd` `bright(role, held)`, from what somebody has learned (`leaning`), into `player.ember`. `apply` works it out again whenever training changes. A Healer who has learned nothing of the other path has exactly 1, and everything that uses it then multiplies by 1.
- **What it does.** [care.gd](../game/care.gd) multiplies what is mended each second by `ember` and divides by it what each Health costs. `raise_depth` is 0 below `raises_from`, and in a Fighter's hand never more than a light fall. `spirit_rate`, `self_rate` and `self_cost` go by the path.
- **On the wire.** [picture.gd](../game/picture.gd) has a mark, `LOW`, beside the one for what is in the hand, and one byte after it. It goes with what moves and not with the look, so an ember is never seen in full for a moment first, and nobody is told how bright one in a pocket is. In the whole picture (`put_row`) it is the highest bit of the boots byte and a byte at the end. A Fighter's own ember never burns in full, so a client takes one that says nothing for a coal (`companion.gd` `holds_coal`). The owner's own `stats` have it to a hundredth.
- **Whose mending is looked after.** `heals` in [world.gd](../game/world.gd) (0.79) goes by `has_ember()`.
- **Seen.** `ember.gd` `warm(looks, heat, low)`. `heat` is how far a coal is on its way to being lit, `low` how far a lit one is from full.
- **Saves.** Archive 24 allows a Fighter to hold one. A Fighter from an older save who once began the trial as a Traveller has that mark taken out, or they would find themselves with an ember.

## 0.68 · Giving of oneself

- **Decided in one place.** [care.gd](../game/care.gd) `contact` and `transfer`, for solo play and the server alike. `refused` is set when the hand lets go for want of Spirit, `free` when the Healer then stops steering, `chosen` at their next press, and `giving` holds whom it is for. `release()`, which everything that stops a hand calls, forgets all four, so whatever interrupts a Healer makes them choose again. So do five seconds (`ASKED`) in which nothing is given, or an old yes could be spent on the next one who falls.
- **On the wire.** A row has two more entries: whether they are giving, and to whoever is told, and the count of heartbeats. The first two are spare bits of the bytes for what's on their head and their shirt (the mantle's says that the Moon's light is on them), the count one byte at the end, sent only while it lasts.
- **Seen.** `traveler.gd` `show_giving` colours the ember, the halo and the rim by two uniforms, `own` and `pulse`, and lays `pale.gdshader` over the face alone, in a drained version of that person's own skin. It touches no material of the figure. How strong the halo, the rim and the ring are comes from `healing.gdshaderinc`, by the light there is (`air_dim` and `air_lamp`, which daylight.gd sets), so that mending is never a lamp. Whoever is lit by the Moon shows mending over it, and the blue again afterwards.
- **Old saves.** `wardrobe.gd` `melt`, for archives before 18. `archive.gd` still reads Spirit and Flow by the rules they were issued under (`training.gd` `MELTED`).

## 0.66 · The loading screen

**[splash.gd](../game/splash.gd)** is a layer on the root of the tree, over everything. [boot.gd](../game/boot.gd) adds it before anything else, except without a display, for a server and for the admin tool. The engine shows the same picture (`boot_splash` in project.godot) until then. A test that builds its own scene never has it.

| The bar | What is done |
| --- | --- |
| Before 0, only when a file has changed | `bake.refresh`, every tile, `Content.check`. It takes `LOOKING` (45%) of the bar and the rest shares what is left. |
| `CHECKED` to `READ` | The game's own scripts, a dozen pieces, so that the bar can move between them (`PIECES`). |
| `READ` to `BUILT` | `_ready` in [coast.gd](../game/coast.gd), which calls `told(share)` as it goes. That draws a frame there and then. Nothing else of the world is drawn yet, so it takes 1 or 2 ms. |
| `BUILT` to `LAID` | The tiles nearest the traveller, one a frame (`stream.wanting`). |
| `LAID` to `READIED` | What the hive is drawn with ([firsts.gd](../game/firsts.gd)). |
| `READIED` to `SEEN` | The world itself, drawn small behind the picture, one kind of thing after another (`sight`). |

**The window takes its shape first.** [display.gd](../game/display.gd) is made by boot.gd now and lives on the root. coast.gd takes it over, or makes its own in a test.

**If something goes wrong** while it is up, it gives up after 12 seconds in which nothing moved, and lets the world go on.

**Drawing something for the first time.** The renderer compiles a shader when it is first drawn, once for every sort of light it is seen in, in one go on the main thread. `gl_compatibility` can't do that ahead or elsewhere, and Godot's own shader cache only holds the versions nobody uses. Drivers then do a second part, which depends on how the mesh lies in memory and on the smoothing of edges. So `firsts.gd` draws each thing once on a stage 32 pixels wide, with the game's own meshes, materials, haze and edges: by day, without the sun, near a lamp and away from one.

**When you add a shader to the hive,** add it to `hive()` in firsts.gd and run `sh tools/firsts.sh mouth`, then `crack`. It lists what was still new at each distance from the line. There should be none from -22 m on.

**[world/checked.gd](../game/world/checked.gd)** keeps one fingerprint of every file in the project, in `.godot` beside what Godot imported, or in the player's own folder in an exported game. Scripts, scenes and data, and all of `world` and `props`, are read whole; for the rest the time of the last change will do. It takes 0.25 s. It is written only after everything was found in order. A server never uses it.

**All 951 tiles used to stay in memory** after that check, solo and online. They are now read as they are needed, which is what the tests always did.

## 0.63 · Tiles made on another core

**[tile_maker.gd](../game/world/tile_maker.gd)** makes one tile at a time for [stream.gd](../game/world/stream.gd), clients only. It is a list of steps; `work(until)` goes on with them until a time, and `hurry()` finishes them at once.

| Where | What |
| --- | --- |
| Another core, first job (`survey`) | Read the baked file, work out what blocks, the ground and water meshes, the two pictures its shader reads, the corn, and the edges that meet the distant land (`Vista.rims`). |
| Main thread | Unpack the scene, ask for models nobody has seen yet, learn what each kind of tree is made of. |
| Another core, second job (`set_out`) | Where every tree goes (`Stand.lay`), and the rock of caves (`Cave.quarry`). |
| Main thread | Put up the ground, then each prop, `SPARE` (2.5 ms) a frame. The tile is hidden until `finish`. |

**What a job may touch.** Only its own dictionary, which nobody else reads until the job is waited for. Tables that are shared are made beforehand by `Ground.prime()` and only read after that. A job may fill an `ArrayMesh` (the engine queues the upload for the main thread) but never touches a node.

**Without a screen there is no other core.** Godot's stand-in for the renderer, which `--headless` uses, breaks when two threads make meshes at once. So where `apart` is false (`stream.gd`, `farland.gd`, `neighbors.gd`), files are read and jobs done on the main thread, in the same order. Only tests are clients without a screen. New background work that loads models or makes meshes has to do the same.

**The same tile either way.** `Ground.survey` with `Ground.raise`, `Stand.lay` and `Harvest.sow` serve [tile.gd](../game/world/tile.gd) too, which still makes a tile in one go: for arrivals, for the editor, and for anything nearer than `MUST`. What blocks at a tile's edge depends on which neighbours are loaded, so `Map.adopt` works it out again if they changed meanwhile.

**The ground is read further ahead than the picture** (after 0.117). [ahead.gd](../game/world/ahead.gd) keeps the nine tiles round the traveller laid out for walking, in solo play and online, as the server does round everybody. One tile at a time, the nearest first, read and sorted on another core. It and `tile_maker.gd` take turns, because each would otherwise change what the other's tile goes by. If a neighbour comes meanwhile all the same, the tile goes back to the other core and not to the main thread. Aboard ship it rests: that is a map of its own.

**Jobs go in as high priority.** Godot lets only a third of its worker threads take the other kind, and everything the engine loads is that kind. One tile of the hive takes 0.9 s to dig ([hollow.gd](../game/world/hollow.gd)), and while it dug, nothing else could load on four cores.

**What is modelled in code is made once.** The outside of the [lighthouse](../game/world/pieces/lighthouse.gd) takes 50 ms. It is kept from the start of the game, when the distant view needs it, so its tile finds it ready. Its floors are still made as somebody first climbs to them, 40 to 55 ms each, on the main thread.

**Doorways.** The far side of a seam must be there within `SEAM` (60 m) of it and is begun at `SOON` (140 m).

**In the background** ([display.gd](../game/display.gd)): when the window loses its place in front, `slacken()` lowers `Engine.max_fps` to `ASIDE` (30), or `HIDDEN` (15) if `window_can_draw()` says no. `HIDDEN` may not go under 8, because the engine takes at most eight physics steps a frame and the world would fall behind. Kept as `eases` under `[picture]`. Not used inside the editor's Game tab.

## 0.61 · The window and the level of detail

**[display.gd](../game/display.gd)** is a child of the scene, on clients only. It holds the four choices of the Graphics page and keeps them through `coast.keep_setting` under `[picture]`: `window`, `pixels`, `rate`, `detail`, and the last free window's `size` and `filled`. The old `full_screen` key is still read.

**Resolution.** Godot does not change a screen's own mode. Where the game fills the screen, `share_of` works out a `scaling_3d_scale` for the main viewport. The renderer in use (`gl_compatibility`) stretches that with a plain bilinear filter; FSR and MetalFX need another renderer. The interface is drawn afterwards at full size. In a window, the choice is the window's real size in pixels.

**Changing the window** goes through `arrange()`, one change at a time, and only the last wish counts. A Mac takes about a second to slide into full screen, and a window changed during the slide can be left broken. On Windows, *Borderless* is Godot's `MODE_FULLSCREEN` and *Full screen* is `MODE_EXCLUSIVE_FULLSCREEN`. Elsewhere *Borderless* is a bare window as large as the screen.

**Frame rate.** Vertical sync stays on except for *No limit*. Where the display can show the chosen rate evenly, `limit()` sets the engine's own cap slightly above it and lets the display do the holding. Two clocks at the same rate drift, and lose a frame now and then.

**Levels** are the table `LEVELS`. To add something to them, measure it first. The sun's shadow map costs the same at every resolution, so it is the first to go. `meadow.share` lays the first part of the same plants, and `lamps.casts` lets the nearest fire throw shadows. Levels must not hide anything a player needs to see.

## 0.56 · One world

The Open Frontier (0.48 on its branch) and `main` (0.55) joined. Protocol 47, archive 14.

**Creatures.** The frontier's beds of sleeping creatures and the hive's dens share one roster. `Encounter.waken` opens the beds round each traveller, and `disturb` wakes one that a den-mate's alarm, a shriek or the Queen's call concerns, however far it lies from anyone. Anything touched while asleep (struck, shown, set by a test) is put in `roster.stirred` and is awake from the next tick. A test that touches all 5,151 of them keeps them all awake and runs ten times slower.

**A creature on the wire takes 21 bytes,** down from 44 (`put_beast` in [protocol.gd](../game/protocol.gd)). More creatures live near any one place now, and a busy snapshot has to fit one datagram (`Protocol.DATAGRAM`). Godot sends every message off by itself, so the works message beside it has a datagram of its own and takes nothing from it. [Measured](playtesting.md#one-message-one-datagram). Places stay exact; the rest is good to a thousandth.

**Rolled dens are data.** [wilds.py](../tools/penobay/wilds.py) reads the frontier's scattered dens from [dens.json](../tools/penobay/dens.json), so a new clearing removes the dens it crowds and moves no others. `build_world.py --force --roll` throws the dice again.

**Room for about 250 values.** A shader's `instance uniform` gives one thing a value of its own, and the Compatibility renderer has 4,096 slots, 16 for each such thing. Past that the engine prints "Too many instances using shader instance variables" and the thing is drawn wrong. Contact shades and whatever stands in water used one each and overflowed it beside the frontier's lakes. They now share a few materials (`shade_of` in [daylight.gd](../game/daylight.gd), `sink` in [sea.gd](../game/sea.gd)). Travellers used one for each garment, their hair, beard and ornament, and a creature one for its coat, so 60 dressed travellers in the square were too many, and in a fight fewer. Since 0.88.1 what swings has a copy of the shared paint to itself (`give` in [hair.gd](../game/hair.gd)), and so has every creature. A garment shares one with everybody who wears it the same way (`paint` in [worn.gd](../game/worn.gd)). Flames still use them, so a torch in every hand of a few hundred would be too many again. Don't give one to anything there are many of. `tests/water.gd` guards all that were changed.

**Pictures in the ground shader.** Twelve, and the engine adds two, of the sixteen a Mac allows. Checked here by making the driver report sixteen: the same picture, no errors.

## 0.55 · The map and the signposts

**What the server decides.** Which maps a traveller owns: `charts` in [wardrobe.gd](../game/wardrobe.gd), a list of ids from [maps.json](../game/data/maps.json). Buying and earning go through the ordinary conversation (`services.gd`), so a client can only ask, and only of whoever it is standing with. The list travels with the traveller’s own view and is saved as an optional field. An older game leaves it out and a map taken out of the file shows nothing. The marker is the traveller’s own position, which their client already has. The painting ships with every client, so the fog keeps nothing from someone who opens the files.

**From land to painting.** [atlas.py](../tools/atlas.py) runs a smooth spline through pairs of points and writes it as a grid of posts 96 m apart (`warp.json`). The game reads straight between posts. The land must never fold over on itself, or the marker would walk backwards: `tests/atlas.gd` walks the built land and checks.

**The fog** is one shader ([fog.gdshader](../game/art/map/fog.gdshader)) over the painting. `regions.png` gives each part its colour, and the game turns the owned ones into a mask. Underground the marker waits at the way in.

**Signposts** are props whose `arms` are lines of text on the tile ([fingerpost.gd](../game/world/pieces/fingerpost.gd)). [signs.py](../tools/penobay/signs.py) works them out along the roads in `build_world.py`, which calls it last. It edits tile scenes in place. `tests/signs.gd` checks them another way: it finds the shortest walk over open ground from the baked tiles and asks that a few strides along each arm bring you nearer. [waymark.gd](../game/waymark.gd) draws the card on the client.

## 0.54 · Clear water

The picture only. No message, save, bake or rule changed, so neither did the version, the protocol or the tile check.

**Layers, back to front.** Each adds its part without copying the screen or reading its depth, which would cost the M1 Air a full-screen pass.

| Layer | What it adds |
| --- | --- |
| [ground.gdshader](../game/world/ground.gdshader) | The bed. Under water the ground mesh is drawn lower by `bed_drop`, as shingle and sand. It wavers with the ripples, catches nets of light and loses its colour with depth, red first. |
| [sunken.gdshader](../game/art/sunken.gdshader) | An overlay on whatever stands in the water, stronger the deeper a part lies. `sea.gd` lays it on props as tiles load. |
| [fish.gdshader](../game/art/fish.gdshader) | One MultiMesh for every fish |
| [water.gdshader](../game/world/water.gdshader) | The surface: mirrored sky, sparkle, foam, light through a breaking wave, lamps. A mesh of its own, built only within 13 m of water, one material for all of it. It closes between 60 and 125 m and becomes `deep_sea`, the colour vista.gdshader and beyond.gdshader use. |

Only the drawing of the ground is lowered. Height, collision and footing are as they were.

**Pictures made each frame** by [sea.gd](../game/sea.gd), 256 × 256 each. `Waves` holds the slopes of 44 waves ([waves.gdshader](../game/art/waves.gdshader)), each at the speed gravity and surface tension give its length, all repeating within an hour. `Glare` holds how those ripples focus light on the bed. [ripples.gd](../game/ripples.gd) runs the wave equation in a 32 m tank that travels with the player: two pictures take turns, a third turns heights into slopes. It sleeps when nothing has stirred for seven seconds. None of these exist without a display. The server reads sea.gd for the tide and the chart ([making/water.gd](../game/making/water.gd)), so sea.gd fetches its shaders, fish and ripples with `load()` when a client builds the sea, never with `preload`.

**Shared light.** daylight.gd sets `air_haze`, `air_zenith`, `air_dim`, `air_lamp` and `air_toward` in screen values, not linear ones: this renderer adds a shadowed sun on the screen, so `daylit()` has to do the same to match lit ground. sea.gd sets `air_moon` (where the water shows the moon, and how bright) and `air_age` (its phase).

**The moon in the water is placed, not traced.** `moon_seen` puts it in the ordinary view: 27° up at its rising, 40° at its highest, 15° to either side of wherever the camera is turned. It fades out as the high view opens, where the painted moon and its road take over.

**foam.png** is data in four channels ([water_textures.py](../tools/water_textures.py)). Its import settings matter: mipmaps on, no compression, and `detect_3d` off, or the editor recompresses it into visible blocks. `tests/water.gd` fails if they change.

**Fish** ([fish.gd](../game/fish.gd)) come from hashing 21 m squares of the chart, so the same places always have the same shoals. At most 7 shoals and 72 fish are awake, within 31 m. They are decoration, and `fished` keeps them farther off than anyone can cast. It reads the banks, decks and stock of every fishing water in `data/making.json`, so a new water clears itself.

**What fishing needs of the water.** Its marks lie on the surface and are drawn after it, so nothing here may be drawn later or stand higher. Its shadows are dark and its rings and wakes pale. So deep water is a lighter colour after dark (`deep_water`), and the moon dims to about a quarter while this player's own line is out (`Sea.angling`).

**Under the ground** there is no sea: those tiles build no surface, and the wave pictures are only painted when `Sea.advance` is called.

**Clear water shows what lies in it.** Anything hidden under the surface must be below the bed or not drawn. Moonpool’s rocks aren’t drawn while there is no way (lagoon_view.gd).

**Changing the bed or the surface.** `bed_drop` is repeated as `Sea.bed`, and the height functions as before. Change both together. `Sea.bed` is the bed people now see. `depth` in making/water.gd is a separate estimate, written before there was one, and the two differ: fishing should pick one. The ground shader now samples twelve pictures (0.56: eight here, four more for the painted floors), and the engine adds two, its sky and the sun's shadow. Mac OpenGL allows sixteen in all, so there is room for two more at most. A reflection probe or an area light would take units the ground already uses.

## 0.49.1 · The draw

[server/draw.gd](../game/server/draw.gd) owns it; [the rules](decisions.md#0491--the-draw) are in decisions. `world.gd` calls `note` wherever somebody strikes, is bitten, mends or raises, and `open` when a kill leaves something marked rare. Only creatures that can leave such a thing keep a record, so everything else costs nothing. The record is cleared with the rest of the fight when the creature goes home whole.

A find is a pile in `drops` with a `draw` entry: who may reach, who has, who won. `gather` skips it unless you won it. The action `reach` names the pile and `on` or `off`; the server checks that you stand by it, are on your feet and took part. Changes of mind are limited to eight, 0.75 seconds apart. Snapshots end with the finds in sight (8 bytes each): the item, what it is to this viewer, the seconds left and how many reach. Nobody is told over the wire who else may reach. The winner is chosen by the server's own dice, seeded afresh at each start.

The host's `practice` command makes a find with a `practice` mark. It is open to anyone within hearing, takes every step of a real one, and is erased when it is settled.

Solo play has no draw: the amber lies in the traveller's own bundle.

## 0.49 · Under the ground

**A second set of tiles, not a second world.** Tiles in column 64 and beyond (`Ground.DEEP`) are underground. They use the same pictures, bake, streaming, collision, creatures and network as the surface, 12 km east of the coast where nobody can walk. So a floor costs nothing to anyone who isn't near it, and shared play and saved positions needed no new code. There are 17 such tiles.

- **[ground.gd](../game/world/ground.gd)** says which tiles are deep. There rock is solid and what lies beyond the last tile is solid too.
- **[hollow.gd](../game/world/hollow.gd)** draws a tile: floor, walls and the lip where the earth was cut away, from the ground picture alone. It runs on a worker thread, 0.9 to 1.5 s a tile here, and starts 60 m before a doorway is reached. `EARTHS` holds each floor’s colour and dimness, `LITTER` what lies along its walls.
- **How the hive is drawn.** [hive_art.py](../tools/hive_art.py) sculpts every piece in code from smooth solids and writes `game/art/hive/`. Each corner says what it is made of, how thin it is, how open to the light and how much it glows, so one shader ([hive_piece.gdshader](../game/art/hive_piece.gdshader)) draws wax, honey, eggs, fungus, shell, root and clay, and each piece is one draw. What glows is worked once into the walls and floor, with the direction it comes from, so relief shows without a real light. Litter along the walls is a few batches for every 48 m. All of it is client only: positions, footprints, version, protocol and tile check are unchanged.
- **Seams.** A [seam marker](workshop.md) is half a doorway. [motion.gd](../game/motion.gd) moves whoever crosses the line by the difference between the two, in the same step. Because movement is shared code, the player's own machine predicts the crossing exactly as the server decides it. A client can't ask to be moved.
- **[doorway.gd](../game/world/doorway.gd)** hides that move, on the client only. Within 24 m of a doorway the tiles beyond it are drawn where the tunnel goes on to, and whatever stands there with them (`land.at` and companion.gd ask it where to draw). Each floor is drawn only as far as the line: materials near it get a copy of their shader with `DOORWAY` defined ([doorway.gdshaderinc](../game/art/doorway.gdshaderinc)), so nothing is paid elsewhere. On crossing, the two swap roles in the same step as the traveller moves. Near the mouth of the hive everything of the surface but the cave is left out. The crack in the South Farms opens on daylight, so there one view melts into the other over half a second. **Near a doorway a tile's `position` is where it is drawn, not where it is:** use `Map.origin(tile.key)` for the map.
- **What the server sends by a doorway** ([world.gd](../game/world.gd) `DOORWAY`): within 30 m of one, also the travellers, creatures and bundles on its other side. The messages have the same shape.
- **[scent.gd](../game/world/scent.gd)** is walking distance along the tunnels: a flood over 2 m squares, out to 56 m, one for each square that matters, remembered and shared by every creature. About 2 ms for a new one and at worst about 20 to 30 ms for a very large room.
- **The `swarm` habit** in [encounter.gd](../game/encounter.gd) adds to each den a shared mood (quiet, humming, out), a shriek with a delay, lying low, eggs and the Queen's call. Everything a caste does is a number in creatures.json. All of it runs on the server. Clients are told only what can be seen or heard.
- **`tools/penobay/build_hive.py`** holds the plans: chambers, tunnels, dens and doorways of each floor, and writes the tiles. `--look` and `--map` draw them. [draw_hive_map.py](../tools/penobay/draw_hive_map.py) paints the [full map](art/concepts/maps/redjaw-hive.jpg) from the same plans; run it again when they change.

**Cost, measured on Linux.** Ten travellers running through the Warrens with 18 creatures after them: 2.1 ms a world step at the middle, 3.0 ms at the 95th percentile and 19 ms at worst, against a budget of 16.7. The worst is a new scent field in a large room and happens now and then; if it is ever felt, the cure is to spread one flood over several steps.

**Known limits.** Numbers that far east are exact to about a millimetre. Respawn times are not saved, so a restart brings the Queen back.
## 0.59.1 · Hands and feet

**Protocol 52.** No message changed. The server's rules did, and a client that expects the old ones would drop conversations early.

- **`free_hands()` and `stop()`** in [coast.gd](../game/coast.gd), `free_hands()` and `halt()` in [world.gd](../game/world.gd). The first ends care and lowers a bow. The second also ends the run. Gathering, setting down, speaking, reaching for a find and changing places use the first on both sides, so a client's prediction holds. A new action should too, unless it is done standing.
- **`halt()` also stills the steering still queued.** A client's last few steps arrive with, or just ahead of, the action that stops them. They used to be walked afterwards, and one was enough to end a rest that had just begun.
- **`pointer()`** in coast.gd is where the cursor steers from, ashore and aboard. It keeps the last 20 ticks of the cursor and answers with the oldest of them while the cursor is over a page or a conversation. Aiming reads the cursor itself.
- **`LEASH`** in [residents.gd](../game/residents.gd) is how far a conversation reaches, for the client that closes it and the server that answers.

## 0.48 · The open frontier

**Protocol 21 on its branch, 47 since [0.56](#056--one-world).** The snapshot carries new poses for the new creatures, and a traveller's own view lists the gates open to them, beside the hidden ways they know. `gates` is a new list in each baked tile.

**How the land is made.** [frontier.py](../tools/penobay/frontier.py) holds the outlines: lakes, rivers, roads, settlements and what country each place is. [places.py](../tools/penobay/places.py) builds what people made. [wilds.py](../tools/penobay/wilds.py) puts animals in the right country and plants the woods round them. `build_world.py --force` writes all 934 tiles (about 90 seconds), then `rebake.gd` bakes them (about 80). Then run [reach.py](../tools/penobay/reach.py) (3 seconds): it floods the finished map from the font and names any resident, spring, den or landmark nobody could walk to. Something placed exactly on a tile seam is moved half a metre inside; before that it was silently lost, and Cedarhearth's spring was.

**Where the first corner meets the frontier (0.58.1).** The land of 0.42 is planted by its own rule and the rest by region. `blend()` in frontier.py says how far the region's woods reach over that border. Its depth wanders by hundreds of metres, so that it is not a second line. `grow()` then adds to the older land without moving a tree there, and thins or fills the frontier's side. The dice of each tile are its own, so tiles away from the border come out exactly the same. `biome.png` reads the same function, so the forest floor, the undergrowth and the falling leaves agree with the trees. **Generating gives back every committed tile but one:** `7_20`, Pebblewick, was last saved by hand and differs only in how it numbers its parts. Restore it with Git after `--force`.

**A thousand trees, a few numbers.** Trees are not scene nodes. Each tile has one [Stand](../game/world/pieces/stand.gd) with a row of numbers for each tree. It draws them in batches, thins them with distance and gives each a trunk to walk round.

**Sleeping creatures.** The world holds 4,860. Every tick used to look at all of them. Now they lie in beds, squares of 60 m, and only the beds round each traveller are opened ([encounter.gd](../game/encounter.gd), `waken`). A creature gets its exact place when somebody first comes near. Measured on the server with four travellers: median 0.56 ms a tick, 2.0 ms at the 95th percentile, 3.3% of a core and 67 MB. With nobody about, 5 microseconds.

**Behaviour.** [wild.gd](../game/wild.gd) holds the nine new habits. They run only on the server, like the old ones; clients are sent a place, a facing and a pose. Every number they use is in creatures.json.

**Gates.** [toll.gd](../game/toll.gd) decides on the server who may pass: enough ranks, a paid crossing, or already on the far side. The client is told only which gates are open to its own traveller, so it can predict its steps. The rank total itself is never sent.

**Landmarks.** [landmarks.gd](../game/landmarks.gd) is created only when there is no network. There is no message for it, so a client can't ask a server to move it.

**Light that fades in colour.** Beside a fire that throws shadows, the Compatibility renderer draws an added (`blend_add`) surface once more without its alpha. Fireflies became bright squares. Additive shaders here now fade their colour and leave alpha at 1.

## A resident who goes his own way

Tibb of Pebblewick. No new message, protocol, archive number or tile.

- **Apart** (residents.json). `Residents.nearest` and `within` pass such a resident over, so neither the window nor the server can open a conversation with one, and nobody else's prompt is hidden.
- **Stray** (routines.json, `stray_on` in [folk.gd](../game/folk.gd)). Stops only where there is room to pass, never at a gate or beside another resident. The way between two spots is looked for once, straight over the grass, and kept in `ways` until the world closes. Every search now looks at a place only once, which helps everybody.
- **When** (voices.json, `Voices.fits`). `folk.present` says what is so: the hour, the day, the moon and whether the sky is clear. A line whose facts aren't known isn't said. The server chooses and sends the words, so everybody near hears the same.
- **Nobody near, nothing done.** Without a traveller within 110 m a resident only has their distance looked at, and a world with nobody in it for 30 seconds not even that. `catch_up` puts everyone where the hour has them when somebody comes.
- **Sits and shivers** (residents.json). `seated` was already sent for Tovin. The shiver is drawn by each client in [sitting.gd](../game/sitting.gd). A line that begins "Mm-mm-mm" is hummed first ([murmurs.gd](../game/murmurs.gd), `Hum`), then said.
- **A talk between residents** isn't overheard again for seven minutes (`AGAIN`), so those who always stand together mutter in between.

## 0.70 · An empty place costs nothing

- **Residents by place** ([residents.gd](../game/residents.gd)). A resident is moved with `Residents.put(id,p)` and in no other way: it keeps a grid of squares, and `near(p,reach)` reads only the squares round a traveller. `folk.gd` steps the lives of those squares and nobody else's. A resident whose traveller has left is put where the hour has them when one comes back.
- **Figures on demand** ([neighbors.gd](../game/neighbors.gd)). `actors` holds only who is near, so always ask with `actors.get(id)`, or `somebody(id)` to have one made. Files are read from 80 m on another thread, the body is made from 60 m, at most one part of it a frame unless they are close already, and put away beyond 100 m. After a jump the nearest come first.
- **Bodies without what clothes hide** (`tools/looks/bare.gd`) are baked for the residents. Run it again after changing a body or what somebody wears.

## 0.70 · Barrow and his coach

- **The timetable** ([haul.gd](../game/haul.gd)). `when(day)` gives his place on the supply road, which way he is going and whether he walks, from the clock and nothing else. So do `aboard` (how many are on the coach) and `dearer` (what the fort asks extra).
- **The man** ([coach.gd](../game/coach.gd)). On the server online, in `coast.gd` alone. With nobody within 110 m he has no body. When somebody comes he gets an encounter and a player like a traveller's, under the name `@carrier`, so that biting, wounds, mending and raising are the rules everybody else has. `World.soul(who)` answers for a traveller or for him. He is never in `World.people`.
- **What is kept:** `coach.json` in world-data and in every backup, and only since he last fell. Solo play has its own.
- **What is sent:** three more marks on his row in the snapshot (fallen, hurt, being mended), and residents by a number of two bytes. A `use` verb for what is used up. The server decides whether it may be.
- **The coach** ([carriage.gd](../game/carriage.gd)) is only a picture. It trails him by its shafts, rolls by as far as it goes, and gets its passengers from the clock. Its two meshes are cut from the village's cart by `tools/looks/coach.gd`; run that again if the cart changes.
- **A bandage** ([dressing.gd](../game/dressing.gd)): `use` in items.json marks a thing that is used up from the satchel.

## 0.77 · Dens that move, and tempers

- **Where a den is now** ([country.gd](../game/country.gd)). A den marker says what lives in a piece of country. While nobody is within 58 m, the server or solo play may move the den, up to the kind's `range` from its marker, over ground it can walk. `Country.quiet(p)` gives the distance to the supply road or the nearest home, from a 24 m grid made once. Clients are told nothing: they see creatures in the snapshot as before.
- **Tempers** ([temper.gd](../game/temper.gd)). `Temper.give` picks one from the creature's id, how often it has come back and how often its den has moved, with dice of its own, so combat and spawn dice are untouched and a replay stays a replay. `Temper.of` keeps one worked-out form for each creature and temper. The ways of moving work for `territorial`, `pack` and `roamer`. The habits in wild.gd use only the numbers.
- **Running** is in [encounter.gd](../game/encounter.gd): `run_speed` while there is `wind`, `chase_speed` close up.
- **The dens of the open country** are rolled by [prowl.py](../tools/penobay/prowl.py) from open spots that `prowl.gd` finds with the game's own feet, kept in `prowl.json`, and written into the tiles by `patch`. `build_world.py` places them too, so building the world anew doesn't lose them.
- **What it costs,** measured on Linux with four travellers: 770 to 910 µs a step in three runs, where one run before gave 806, 148 MB for the world alone where it was 102. A real server with sixty people held 595 MB where 0.76.1 held 462, and took 17.1 ms a step where that took 16.2, and 290 ms to set them out at the start where it was 161.

## 0.73 · The sea chest

**The rules** are in [sea_chest.gd](../game/sea_chest.gd), for solo play and the server alike: `beside()`, `put()` and `take()`. What lies in it is `chest` on the traveller's book ([wardrobe.gd](../game/wardrobe.gd)), item id to count like `bag`. `filled()` and `fits()` count spaces for both.

**On the wire.** Two requests, `stow` and `fetch`, with an item and `one` or `all`. No number is ever sent. The server checks that the traveller stands there, is on their feet and isn't being hunted, and then moves what fits. The contents go to their owner only, in the record they already get after every change.

**In the save.** `chest`, written once there is something in it. Archive 21, so that an older server refuses the traveller. It would have read the rest and saved it again without the chest.

**In the world.** The chest is the workshop's own prop, `SeaChest` on tile 7_20. `chest` in [items.json](../game/data/items.json) says where it stands and from where it is opened. If the prop is moved, change both. [tests/chest.gd](../game/tests/chest.gd) fails when nothing solid stands there, or when it can be opened from the street.

**On screen.** The chest is a second leaf of the satchel page in [satchel.gd](../game/satchel.gd), drawn to the left of the window. `_has_point()` lets the window take clicks there while it is open. `coast.chest_here()` decides whether **E** means the chest or somebody standing by: whichever is nearer.

## 0.75 · Creatures with names

**Spoilers.** *[What it is](crafting/named.md#built-old-marrows-claw)*

**The rules** are in [named.gd](../game/named.gd), for solo play and the server alike; words and numbers are in [named.json](../game/data/named.json). `fell()` is asked once for each named creature that falls. It counts one fall each of the world's days, if somebody there still learned from it, and answers with the part it leaves or nothing.

**What is kept.** `falls`: for each creature, how often it has fallen since it last left something, and the day that last counted. The server writes `named.json` in world-data with the sky's own file, and it is in every backup. Solo play has `user://named.json`. A spoilt file counts as none. Nothing of it is in a snapshot or a traveller's record.

**The part** is an item marked `"rare": true`, so it goes to [the draw](decisions.md#0491--the-draw) like the amber. `draw.gd` counts whoever takes part around every creature that can leave a rare thing, now including those in `named.json`.

**Setting it.** The setter's offers and answers go through `services.gd`, as the toll's do. It takes two steps: `show`, then `set`. The second does nothing unless the first was asked in the same conversation, and everything is checked again.

**At the neck.** `worn` has a ninth place, `Neck`, from archive 22. `apply_training()` multiplies a heavy blow's Balance by the piece's `heavy_balance`. The server refuses a change while something is after them.

**Set down and not taken.** `world.gd` `hand_back()` gives rare things back to whoever set them down when a pile's ninety seconds are over, and before a traveller who leaves is saved.

**To try it,** solo only: **Shift+K** makes the next creature with a name leave its part, and holds all of them at one Health until then. **F9** has a stop in Old Marrow's country.

**Not on the wire.** What somebody wears at the neck is told to nobody else, since no body can show it yet. `put_row` in [protocol.gd](../game/protocol.gd) has one free bit left, the highest of the boots byte, which could say that one more byte follows.

## 0.79 · Many hundreds

*[What it holds](playtesting.md#room-for-many-hundreds), [what each player receives, doors and saving](multiplayer.md#what-each-player-receives), [choices](decisions.md#25-december--many-hundreds).*

**The step visits nobody for nothing.** `World.Guest` keeps in fields of its own what a step finds out early about each traveller: where they are, whether they have a creature before them, heal or rest. The loops after that skip whoever has nothing to do with them. In GDScript a class's own fields are many times quicker than going through another object, which is why `walk`, `told_to` and `note` are methods of `Guest`.

**Who is near** comes from three lists kept from step to step ([vicinity.gd](../game/vicinity.gd)): `elbows` for bodies in the way, `hands` for blows, bites and healing, and `heeded` for creatures. They change only when somebody crosses into another square.

**What the ground is** is remembered in plots of 4 m ([motion.gd](../game/motion.gd) `plots`): whether there is anything to push against, water, a doorway, a hidden way, a gate, a house or a bridge. On plain ground a step is a few sums. What moves (residents, works, snow) is never remembered, only asked.

**A crowd on a player's own computer** ([companion.gd](../game/companion.gd) `lively`, [shared.gd](../game/shared.gd) `look_about`). With more than twelve others about, the nearest twelve and whoever is selected are shown in full. The others glide on every step, are posed every second or third, and not at all where the camera doesn't look. New figures are made for at most 6 ms of a step, the nearest first.

**When you add something:**

- Never go through everybody for each of everybody. Ask `hands.at(p)` or `heeded.at(p)`.
- What each does every so often, let them do on steps of their own: `(tick+g.number)%N==0`.
- What others should see of somebody goes into `person_row` or `look_of` in picture.gd, and what they see of themselves into `own_row`, beside `put_row` in protocol.gd. `tests/picture.gd` holds the two against each other.
- `compose` in picture.gd runs on a door's thread. It may read the board and its letter, and nothing of the world.
- If authored ground can change while the server runs, call `look_again` in motion.gd for its chunk.
- `sh tools/weigh.sh many=100` before and after shows what it costs. `trace=` with the same seed shows whether play is still the same to the last byte.

## The native part of a big battle

**Since 0.88.** In a crowded fight most of a step went on two questions: who is in whose way, and who is near whom. A small library in Rust ([native/src/lib.rs](../native/src/lib.rs)) answers them for the server. Nothing else is in it: no dice, no damage, no choice of whom to go after.

- **The scripts are what counts.** Everything the library does is also in [encounter.gd](../game/encounter.gd) (`look_round`, `move_creature`, `contact`, `retaliate`) and [world.gd](../game/world.gd) (`pair`), and comes to the same to the last bit. Solo play, players' own games and F5 never load it.
- **A server uses it if it is there.** [melee.gd](../game/server/melee.gd) looks in `native/built` beside the source, or in `native` beside a packaged server. It checks the file against its `.sha256`, because half a library would take the server down with it. If anything is wrong the server says so in one line and goes on with the scripts. `native=off` after `server` leaves it out.
- **It lies outside `game/`** on purpose. Godot would otherwise look for it on every computer, and complain on each one where nobody has built it.
- **It knows where the creatures are because they say so.** `point`, `health` and `definition` of a creature pass every change on. People are handed over once a step.
- **Rust and not C++:** as fast, a mistake in it can't quietly spoil the server's memory, and one command builds it with nothing to set up. It is written with [godot-rust](https://github.com/godot-rust/gdext) 0.5.6, under MPL 2.0, unchanged. [Notices](../native/NOTICES.txt) go into the server package.

**When you change something:**

- A change to one of those five functions has to be made in both places. `sh tools/melee.sh` says whether they still agree, and `sh tools/battle.sh` whether it helped.
- Raise `EDITION` in both files when a function in the library takes, gives or means something else.
- Keep to sums with one right answer that a test can hold against a script. Creatures' choices are another matter: they would have to be written twice, or exist only there and be built for every kind of computer.
- Places are kept in 32 bits and other numbers in 64. The library goes between them exactly where the scripts do, so don't tidy that.

## Macs draw by Metal

**After 0.88.1.** One line in [project.godot](../game/project.godot) (`rendering_method.macos="mobile"`) has Macs draw by Godot's Mobile renderer, which uses Metal, Apple's own way. Windows and Linux keep Compatibility, which uses OpenGL. Where Metal can't start, Godot goes back to OpenGL by itself, and everything below follows. [Why, and what it gave](playtesting.md#on-the-mac).

To see a Mac the old way, add `--rendering-method gl_compatibility` when starting it from Terminal.

**The two mix light differently.** Compatibility paints in the picture's own colours and adds light up on the screen. Mobile wants amounts of light. The world was painted for the first, so the second is told what to do to look the same:

- **Every shader in the world ends with a word** from [tone.gdshaderinc](../game/art/tone.gdshaderinc): `TONE_PAINTED` for something solid, others for what shines, is seen through, adds or darkens. For Compatibility they are nothing at all, so Windows and Linux see the same picture as before. No uniform says `source_color`.
- **A colour goes to a shader through `Tone.ink`** or `Tone.ink4` ([tone.gd](../game/tone.gd)). A plain `Color` would be changed on its way there.
- **The sun, the moon and the one fire that throws shadows are made stronger on a Mac** (`Tone.sun`, `Tone.fire`), because Compatibility adds just those in another way. What comes out is the same for level ground, and within a few shades for the rest.
- **A colour kept in a mesh's corners** needs `vertex_color_is_srgb` on a plain material.
- `use_debanding` is on, or dark ground shows rings on a Mac. Compatibility takes no notice of it.

`tests/tone.gd` checks that every shader has its word and no script hands one a plain `Color`. What it can't see is whether a new thing looks right on a Mac, so look at it there.

**A fault in Godot could freeze such a game for good.** With Metal, Godot gets ready on background threads how each kind of material is drawn. When the last material of a kind is thrown away, it shuts the list of kinds and waits for that work (`BaseMaterial3D::~BaseMaterial3D`, 4.7.2, and still so in the version being written). Only two threads may do such work on a Mac with eight cores. If both are reading files that want the list, nothing ever moves again. A small project of our own [froze on the creator's Mac](playtesting.md#macs-draw-by-metal) in seconds. So:

- **No file is read behind the game's back except through [reading.gd](../game/reading.gd):** `ask`, `is_read`, `take`. On a Mac it reads two at a time, elsewhere as many as are asked for. Don't call `ResourceLoader.load_threaded_request` anywhere else.
- **Macs may use nearly all their threads for such work** (`low_priority_thread_ratio.macos`), so there is always one left.
- `Reading.close()` runs as the game closes. Without it a Mac could hang there, from a second fault of the same kind.

**The first start after an update takes longer on a Mac,** because Metal has to be told once how each thing is drawn. It happens behind the loading bar and is remembered.

## A step moves, a picture poses

**After 0.90.0.** The world takes sixty steps a second, however often it is drawn. A computer that falls behind takes up to eight steps before the next picture. Until now every step also worked out what everybody looks like: legs, cloth, the tail of a hound. In a crowd that was four fifths of a step, for poses nobody ever saw.

- **The step says where they are.** `move` in [companion.gd](../game/companion.gd) and [beast.gd](../game/beast.gd) sets the place, and adds up the time and the ground gone since the last pose. Godot smooths places between two steps, so those can't wait.
- **The picture says what they look like there.** `pose_everybody` in [coast.gd](../game/coast.gd) runs before each picture, and `take_shape` works out one pose for all of that time. The drops of a blow ([blows.gd](../game/blows.gd)) wait for it as well.
- **The pace is as it was.** In a crowd the nearest dozen are posed for every step there was a picture of, the others every second step when they walk and every third when they stand.
- **What the camera doesn't see is not posed,** creatures too now. The one that trails a thread always is, because its thread may be in sight when it isn't.
- **`animate` and `show_state` still do both at once,** for tests and for whoever else shows a figure by hand. So does `present` outside the game's own step.

The traveller themselves, residents, and everybody on the ship are still posed on every step. They are few.

Whatever eases toward something in `take_shape` has to allow for any number of steps: `1-exp(-dt*rate)`, or `share(rate,dt)`, never `dt*rate` alone. `tests/poses.gd` holds a picture for every step equal to how it was, and eight steps to a picture close to it.

## 0.93 · Torches burn down

[torch.gd](../game/torch.gd) has all of it: the numbers, the lines and the curve. Only the server, or solo play, ever changes `book.burned`, the seconds that the begun torch has burned.

- **Once a second** (`burned_down` in [world.gd](../game/world.gd), `weathered` in [coast.gd](../game/coast.gd)), for whoever is there and has one lit. A save is due every 15 seconds of it, so a crash gives back no more than that.
- **Saved** as `burned`, only when it isn't 0. Archive 31 allows several torches, lit or not. A spoilt number is a fresh torch and never loses a traveller. Older saves get two more once.
- **`gives` is the one number everything goes by:** how far the light reaches, its strength and colour ([lamps.gd](../game/lamps.gd)), the flame ([carried.gd](../game/carried.gd)) and what minds a light ([shun.gd](../game/shun.gd)). It is 1 for a fresh torch and sinks in steps of a fortieth, so there are about 30 changes in a torch's life.
- **Others are told `gives` and nothing else,** as the last byte of a look ([picture.gd](../game/picture.gd)) and of a row, and only while a torch is in a hand. Until it dims nobody can tell a fresh one from one half burned. The owner is told besides how it looks, in the words the satchel shows. Nobody is told how long it has.
- **Guttering is drawn, not sent.** Below what a torch gives two minutes before the end, each client flickers by itself.
- **The flame has a second value of its own, `low`.** It costs no more room: the renderer sets aside the same for one as for sixteen. No other fire uses it.
- **By Metal** a lamp that throws shadows is made stronger to look the same ([tone.gd](../game/tone.gd)). That went by the light at 1.5 and at 4 m. A low torch doesn't reach 4 m, so for one that small it goes by a nearer place.
- **Shift+L, solo only,** burns a night in about a minute. What is saved meanwhile is what they had before, and pressing it again puts that back.

## 0.95 · Borrowing

[loan.gd](../game/loan.gd) has all of it, and [loans.json](../game/data/loans.json) the numbers and words. Only the server, or solo play, changes `book.loan`: which one somebody has, for how many seconds more, and how many they owe the Sun. What is owed to the Moon is the cold there was already ([moonlight.gd](../game/moonlight.gd)).

- **A client only asks** (`borrow` in [world.gd](../game/world.gd) `action`). Whether they have learned it is a mark among their visits. A client is told which it has and which it owes, and no seconds.
- **What it does** is three numbers on the player, set by `settle`: `kindled` (every blow and arrow, [encounter.gd](../game/encounter.gd)), `low` (how fast Balance returns) and `planting` (a healer's hand). They are set anew whenever training is.
- **Who goes on mending** has it on them: `grows`, a rate for each healer. The quickest counts. The healer remembers whom they touched, and `uproot` takes it back when theirs is over. What it mends is credited to the healer four times a second.
- **Saved** is only what is owed: `sun`, and `cold` in `moon`. Somebody who has a gift at that moment is saved as owing all of it, so a crash is no way round it either. A missing or spoilt number is nobody owing anything. Archive 32.
- **Others are told one byte:** warm, at the hands, goes on mending. It is the last byte of a traveller's own row, and in `CARE` of anybody else's ([picture.gd](../game/picture.gd)), so it costs nothing while nobody has any.
- **It is drawn** by [borrowed.gd](../game/borrowed.gd), with two shaders that lie over the figure and light nothing. They are drawn once behind the loading screen ([firsts.gd](../game/firsts.gd)), so that the first time doesn't stutter.
- **Shift+B, solo only,** puts the traveller by (`before`) and writes nothing until they are back.

## 0.96 · The healer's errand

*(Spoilers for what it is are in [teachers.md](teachers.md#what-a-healer-does-first).)*

- **[strays.gd](../game/strays.gd) has all of it,** and [strays.json](../game/data/strays.json) the numbers, words and ways. The server steps it ([world.gd](../game/world.gd) `bring_home`), or solo play ([coast.gd](../game/coast.gd)). While nobody is on it, it costs one look at who is about, twice a second.
- **Nothing a client can send belongs to it** but the questions to the teacher. Where somebody is, the server knows. A client is told where a light is and never whose.
- **What is told** goes the way of the small lights that people are ([wisp.gd](../game/wisp.gd)), with numbers from 192 up (`LOST`). They are drawn larger, and light the ground ([lamps.gd](../game/lamps.gd)).
- **Animals make way** by `led` on the encounter: in `advance` ([world.gd](../game/world.gd)) such a traveller isn't among those a creature may notice (`spares`). Playing alone the creature goes by somebody who isn't there (`nobody`).
- **Saved** is `strays`: that they were asked, which are done, and who has said something about it. Archive 33. It is read with care, and a spoilt one is somebody who was never asked.
- **The third** puts `earned flourish` among their visits, which [loan.gd](../game/loan.gd) `may_learn` asks for. `quest` in [loans.json](../game/data/loans.json) is one for each gift: true for both since 0.97.
- **The ways** were found by [stray_ways.gd](../tools/stray_ways.gd), which keeps clear of dens. After a change to the land, run it and `tests/strays.gd`.
- **Shift+E, solo only,** goes through the three and then puts the traveller back, as Shift+B does.

## 0.97 · The Fighter's errand

*(Spoilers for what it is are in [teachers.md](teachers.md#what-a-fighter-does-first).)*

- **[sunfire.gd](../game/sunfire.gd) has all of it,** and [sunfire.json](../game/data/sunfire.json) the numbers, words and places. The server steps it ([world.gd](../game/world.gd) `rekindle`), or solo play.
- **It is still a torch** ([torch.gd](../game/torch.gd)), with one mark more in the owner's record: `book.fire.hers`. Whatever takes a torch out of the hand ends up in `wardrobe.gd add`, or in `torch.gd burn`, and both take the mark away. So putting it out and lighting it again in the same moment gives an ordinary one.
- **Where it begins** is one more thing that [sunglass.gd](../game/sunglass.gd) `brings` knows of.
- **Told to others** as the highest bit of the byte that says how much a torch gives. In a row that is 2 more than it gives (`Torch.HERS`).
- **The fire at the end** is the world's and not somebody's: `burns` and `high`, not saved, so a restart puts it out. It is told as a third bit beside the lighthouse's glass, and one byte. While it burns it is a light like any other to what lives there ([shun.gd](../game/shun.gd) `fires`).
- **It is drawn** by [flame.gdshader](../game/art/flame.gdshader) with one number more, `gold`, and by [hearth_view.gd](../game/hearth_view.gd). Their light is in [lamps.gd](../game/lamps.gd).
- **Saved** is `fire`: that they were asked, whether it burns and whether it is done. Archive 34.
- **To make the end harder by night:** `catches` in sunfire.json (seconds one has to stay), `COMES` in sunfire.gd (how near they are at once, in metres) and `NERVE` in shun.gd, which goes for all of them everywhere.
- **Shift+E, solo only,** goes on after the healer's three with four more, and then puts the traveller back.

## A server that is let down

**Since 0.87.** What the server does so that a backup, a long pause, a restart or a power cut costs players little. The [review](review-0.84-scale.md#what-breaks-first) found each of these. `tests/steady.gd` and `tools/returning.sh` hold them.

**A backup beside the world** ([bundle.gd](../game/server/bundle.gd)). The world says "now" and goes on. Nothing is copied at that moment. From then on, whoever is about to write over a file has the old one kept for the backup first (`Archive.put_checked`), and what the [scribe](../game/server/scribe.gd) had not written yet goes in from memory. So a backup never holds one traveller from before an exchange and the other from after it. The ZIP is read back in one pass, because Godot's reader starts from the top for every file. Only a sound one loses its `.part`.

**Which backups stay** ([vault.gd](../game/server/vault.gd) `prune_backups`). The newest `backup_keep`, and beside them the last of each day for the newest seven days that have one, once for those made at a start and once for all others. A service that falls over after every start makes one every half minute, and thirty of those used to push out everything else within a quarter of an hour. Days without a backup don't count, so a server that was off for a month keeps what it had. At most `backup_keep` and 14 more.

**The lock** ([vault.gd](../game/server/vault.gd) `hold`). A thread writes the time into `server.lock` every two seconds, whatever the world is doing. If the lock is somebody else's, the server closes without saving, as before. A command to a server that is running but doesn't answer within ten seconds is taken back, and the admin tool says that nothing was done.

**A power cut** ([disk.gd](../game/server/disk.gd)). An operating system says a file is written while it only remembers it. Godot can't ask for more, so a small shell stands by and runs `sync` for us: every five seconds from the scribe's thread, and within a second for a file that has no older copy. What is written in between never takes the place of the `.bak`, so that one is always a copy the disk really has. The world never waits for it. Linux only waits until it is done. A Mac may answer early, and Windows has no such command.

**When you add something:**

- Write every file of the world through `Vault.write_json` or an `Archive`. Anything else is missing from the promise above, and a backup may catch it half done.
- A new file that belongs in backups goes into `KEPT_FILES`, which is also the list of what a restore accepts.
- If the names in `S_ROSTER` should say more one day, say it in `S_CAME` as well.

## The woods past Fort Rostock

*(Spoilers are on [their own page](deep-forest.md), with the tools and tests.)*

- **75 more tiles,** 1,026 in all. The world's canvas already had the room, so relief, regional map, sea and distant view keep their size, and only `extent` in the baked index grew, to x 7,296. What an old save says about where somebody has walked holds as it is.
- **How far in somebody is** comes from their place alone ([deep.gd](../game/deep.gd)), and the ground works out the same ([deep.gdshaderinc](../game/art/deep.gdshaderinc)). Light, sounds and undergrowth go by it, no rule does. In [daylight.gd](../game/daylight.gd) it comes after the weather and before rock overhead. In [lamps.gd](../game/lamps.gd) it counts as dark, so that flames show by day.
- **`drifts`** is a new setting of the habit `lure` ([wild.gd](../game/wild.gd)): so many metres along, out, and again.
- **Lots of stones** are kept in `tools/penobay/stones.json`, and a full build places them.

## 0.100 · The Upper Lakes

**Spoilers.** What is there and why: [upper-lakes.md](upper-lakes.md). How it is made:

| File | What it holds |
| --- | --- |
| [upper.py](../tools/penobay/upper.py) | The land north of 7,400: which country lies where, hills, the ways, clearings, what stays open, islets and the edge |
| [upper_marks.py](../tools/penobay/upper_marks.py), [refuge.py](../tools/penobay/refuge.py) | What stands there |
| [upper_wild.py](../tools/penobay/upper_wild.py) | Who lives there. It writes `upper_dens.json`, which the build reads |
| [upper.gd](../game/upper.gd), [upper_view.gd](../game/upper_view.gd) | The two stones, the island and the fire: the rules, and the picture |
| [refuge.gd](../game/refuge.gd) | The Slate, what is carried between two people, the buyer |
| [lake_life.gd](../game/lake_life.gd), [tall_tales.gd](../game/tall_tales.gd) | The habits of the nine creatures |

- **Only the new land is built** by `python3 tools/penobay/build_world.py --upper`, in two minutes. It leaves every tile further south alone, but for the seam, and writes the pictures of the whole land (`relief.png`, `macro_ground.png`, `biome.png`) anew, since heights are read against them. Then `rebake.gd`, as always.
- **Dens in two steps.** Those with a reason stand on the nearest ground that suits them to where they were wanted. The rest are chosen by the country round each open spot, always the same way. After a change of the land: build, bake, `upper_wild.py`, then `tests/pockets.gd`, and build and bake once more. `pockets.gd` names every den by which one of its creatures could turn up where nobody can walk to.
- **The herd and the one with a name follow the clock,** not whoever is near. Their ways are lists of points in [herds.json](../game/data/herds.json) and [named.json](../game/data/named.json). They go in straight lines between them, so a way needs a point at every bend.
- **Nothing new goes over the wire.** How the fire stands and how far the island looks go in a byte that already tells how high another fire burns: no two of them can be seen from one place. Creatures use the poses there are.

## A canoe to try

**Since 28 December, solo play only.** One canoe on Talon Bend, from F9's list, to find out whether gliding about on a lake is any fun. A stop in [landmarks.json](../game/data/landmarks.json) may end in `"canoe"`, and only then does `coast.gd bring_canoe` load the folder. Before that nothing of it is in memory, and whoever jumps away, sets sail or starts over has it thrown away.

| File | What it does |
| --- | --- |
| [glide.gd](../game/canoe/glide.gd) | How it moves: only sums and the map. The six numbers of its feel come first |
| [paddler.gd](../game/canoe/paddler.gd) | Sitting and paddling, laid over the painted clips for every body |
| [trip.gd](../game/canoe/trip.gd) | The boat, getting in and out, the wake, drips, sounds and the torch at the bow |
| [opening.gdshader](../game/canoe/opening.gdshader) | Keeps the lake from showing inside the boat |

**The movement could run on a server.** `glide.step(motion, want, active, dt)` needs no drawing, takes nothing from chance, and gives the same way twice. It takes about 0.06 ms on the slow test computer. What a server would still need is somewhere to keep the canoe, a message for it and prediction on the client.

**What stops it.** Five points along the hull are pushed off the shore's edges and whatever stands there, which also turns it. `bears` has the last word: still water, painted as water, on the land there is, without ice. Before the sea, white water and the end of the ride (`closed`) whoever steers there is held back over the last 60 metres, and the river's pull goes with it.

**The river** is one more speed, `carried`, laid over the canoe's own. It comes from the water chart along the hull, so a bend turns the canoe as well. On a lake it is exactly nothing: 42,000 steps on still water, before and after, are the same to the last digit. Under a bridge the boards count as water, and the trunks are worked out as [trestle.gd](../game/world/pieces/trestle.gd) sets them. If the river presses the canoe where nothing can push it off, `slips_by` works it along until it is free.

**Where one can land** (`trip.gd refuses`) goes by the land as it is: not where rock or ground stands more than 80 cm over the shore within three metres, nor where three trunks stand within four. Asked at most every sixth of a second, since it costs up to a millisecond beside trees.

**While somebody sits in it** `coast.gd` gives the fight a traveller who stands still, and then puts them where the canoe is. The lake's way of fetching people ashore (`thaw`) is not asked. A save says the nearest mainland shore instead (`at_the_shore`). Whoever falls lies on that shore. Whoever steps out onto an islet is saved as if they had come over ice, so a new start fetches them from there.

## The banks of a river

**The way to Keg Lake, 0.99,** goes by the same rules: `banks.py` WATERS holds each water with its middle, its stretches and how far its banks reach. Another channel is one more line there. So the three channels above it are (0.100): the foot of Crosswind, the way to Mudpool and the way to Longreach. They are short, so gravel lies on both hands of most of them. `STONY` in `banks.py` and in `ground.gd` says how far `world/shingle.png` reaches, and both must say the same.

**The Jam and the high bridge, 0.100.** Nothing floats under the Jam: [glide.gd](../game/canoe/glide.gd) `JAM` counts as no water for a canoe, and there is a landing before and after it on either side. The bridge at Sinners Refuge is the one bridge over still water that is built high enough (`HIGH_BRIDGE`). A bridge over running water always is.

**The whole river, 0.98,** from Talon Bend to where it lets go above Tamarak: 4.7 km. [banks.py](../tools/penobay/banks.py) names each bank by metres down the middle: `cut`, `wood` or `gravel`. What isn't named stays as it was. [landscape.py](../tools/penobay/landscape.py) asks it for the ground and [wilds.py](../tools/penobay/wilds.py) for the trees, so a full build keeps it.

- **Cut bank,** on the outside of a bend: a rock face nobody can walk on, 2.1 m high or as high as its stretch says, and turf behind it that falls away over 40 m.
- **Wood:** a trunk about every two metres, from the water to ten metres in. Most are bare. Crowns stand five metres apart and never on the side of the camera, so whoever walks there is seen.
- **Gravel,** on the inside: a landing 12 m wide. It is `SAND` like any beach. `world/shingle.png` (8 m to a pixel) tells the ground shader to draw it as pale stones.
- **Open on purpose:** 860 to 1060 m, 3080 to 3550 m, both bridges, the mill, the point where the two rivers meet, and everything after 4360 m.

![A high bank, close trees, and a landing by day and by night](art/canoe/banks.jpg)

**Rock on a low bank is blended.** `cliff_face` paints along the nearest eighth of a turn, and as a wall or as a ledge. Three metres of bank go through several of those within one triangle, which drew its edges like folded paper. `low_face` in the ground shader runs them into each other below 3.5 m and lets go by 5 m. High cliffs, crags and caves are painted as before.

**Where Longreach isn't built** (until 0.99 that was Keg Lake), [glide.gd](../game/canoe/glide.gd) `UNBUILT` says so, and counts as water that is none for a canoe, as the white water above Tamarak does: the canoe is turned back over the last metres. `tests/canoe.gd` compares it with the map. [mist.gd](../game/canoe/mist.gd) lays three level sheets over it, there only while a canoe is within 230 m. In the thick of it a picture takes about a tenth longer on the software renderer. If more of the lake is built, change `UNBUILT`, and `OVER` in `mist.gd` with it.

**The water runs level into rock.** A river's surface takes its height from the ground's posts, which drew it up any rock face beside it. [ground.gd](../game/world/ground.gd) `level_at_rock` gives posts of rock that stand 0.6 m over a neighbouring post of water the water's height, in the surface's mesh only. The rock hides the rest. That goes for every shore.

**Measured:** 73 places in 100 are open, 63 in the closest kilometre, and both banks are shut for at most 100 m on end. Whoever signed off where something stands now wakes at most 3.5 m from there. On the widest view the thickest woods draw 476,000 triangles in 170 draws where it was 211,000 in 105. The first sample, with more crowns, took 642,000. High banks and landings cost what the open bank did.

**After a change:** `python3 tools/penobay/banks.py` writes down the stretches for `tests/banks.gd`. Then `python3 tools/penobay/build_world.py --force`, import and `rebake.gd`. A build also rewrites tiles that only differ by the last decimal of a tree's height, or that other tools have since had a hand in. Build once without the change and once with it, and take only the tiles that differ between the two.

## 0.101 · Friends who walk in their sleep

- **[lucid.gd](../game/server/lucid.gd) has all of it but the thinking,** and [lucid.json](../game/data/lucid.json) the numbers and words. The world owns it (`world.lucids`). Shared play only.
- **A lucid is a Guest in `world.people` with nobody at the other end:** `peer` 0 and a `dream`. Whatever asks for a peer leaves them out by itself. The few places where they do count ask for `peer or dream`: who can be mended and raised, and whose hands heal. A new rule about people should ask for `peer`, unless lucids are meant.
- **Their name** is the friend, `~` and whoever dreams them: `Thorn~Mara`. No traveler can have such a name. Any number of people can dream of the same friend, side by side. The client shows "Thorn’s lucid" ([companion.gd](../game/companion.gd)) with [lucid.gdshader](../game/art/lucid.gdshader) over them.
- **Nothing of theirs is saved.** Their record has no file, and `checkpoint` leaves a dream alone. They are made from a few things of the friend's record (`likeness`): profession, body, looks, clothes and weapon. Never what somebody carries or owns.
- **How strong:** `measured` seeks one factor for all the friend's ranks, so that what they took comes to no more than the dreamer's own.
- **What they do** is in [lucid_mind.gd](../game/server/lucid_mind.gd): every tick a way and a press, as a client would send them. They follow in their friend's footsteps, a place every metre, through doors, up stairs and through the doorways of the hive. If they fall behind for five seconds, are on another floor for two and a half, or their friend is suddenly somewhere else, they are simply there.
- **People walk through lucids,** on the server (`bodies`) and in [prediction.gd](../game/prediction.gd), or one could stand in a doorway for good. Until 0.102 only their own. Only a healer who could mend them is held up, because mending is leaning.
- **What they learn** comes out of `divert` in [sharing.gd](../game/server/sharing.gd), after real shares. It is kept in `lucid.json` in world-data until the friend signs in, and only then goes into their record. The same file has who has travelled with whom.
- **Milestones** are `stood_` and the creature's id among somebody's visits. `witness` gives them to every real traveler who had a part in the fall ([draw.gd](../game/server/draw.gd) `took_part`, so only creatures with a draw can be one).
- **What it costs:** thinking is about 15 millionths of a second a tick. Otherwise one lucid costs the server what one more player does.
- **Two messages from the client,** `lucid` and `unlucid` with a name. [host.gd](../game/server/host.gd) `lucid` sees to it that they are friends, of another account, and that nobody of that account is signed in or aboard.

## 0.103 · The development panel

- **[dev_panel.gd](../game/dev_panel.gd) is the window** and knows nothing of what stands on it. **[dev_list.gd](../game/dev_list.gd) is the list:** `of(coast)` gives columns of groups of rows. Each item has its `id`, its words, what `run`s, whether it is `on`, why it can't be done now (`no`), whether the save keeps it (`kept`) and what it `asks` first. The list is made anew for every picture, so the panel is never out of step with the game.
- **To add something,** add an item there and its id to `ALL` in `tests/dev_panel.gd`. No key, and nothing in coast.gd.
- **Who gets which list** is decided in `of` alone: all of it without a server, `shared` where the server says it is a development one or allows teleporting ([0.106](#0106--anywhere-at-once)), `gm` where it has said that they are a game master ([0.110](#0110--the-game-masters-panel)), and otherwise nothing. With an empty list the panel doesn't open, and `use` does nothing. `use` looks the item up anew each time, so an old picture can't do what is no longer allowed.
- **It gives no power over a server.** Of its requests `body` is as before, and the server refuses it unless it runs as a development server itself (world.gd). A development server listens on its own computer only.
- **Tests press it** with `scene.dev.use("lesson")`. What asks first waits for `sure()`.
- **`make_way`** in coast.gd closes whatever is open, for the panel, the list of places and the weather.

## 0.112 · The gaol

- **[pieces/gaol.gd](../game/world/pieces/gaol.gd) is the house,** a [walk-in building](workshop.md#walk-in-buildings) like the tavern. `CELLS` are the open ones and `SHUT` the others. In the walking map the walls of a shut cell have no gap, so its door is only a picture.
- **[server/gaol.gd](../game/server/gaol.gd) is who sits in it.** `held` is by account, with the time it ends, and `back` by traveler, with where they came from. `watch` runs once a second for everybody signed in: in if they belong in, out if they don't. So signing in, falling, a restart or whatever moves a traveler in future needs no case of its own.
- **`barred` says which of the two kinds it is.** For solitary the walls do the work. Behind bars nothing does but `watch`, which puts back whoever isn't `behind` the bars any more. That is a second late at most, which is three metres into the guard room on foot. Whoever already sits there when it begins has that seat as the place they go back to. A gate that stops one traveler and not the next would have to be known to their own client too, as at [Chum's Toll](../game/toll.gd).
- **`by_host`** is asked by gm.gd before a game master changes or ends anything.
- **Where the cells are stands in both files,** because the server loads no models. `tests/gaol.gd` compares them. Whoever moves the house moves `AT` too.
- **`carry`** in [world.gd](../game/world.gd) is the inner half of `put_at`: to that very spot, without making room and without lucids. The gaol chooses its own spots, because room made by `make_room` could be beyond the wall.
- **`gaol.json` in world-data** is written at once after a command, and else with the sky and the lucids. It is in `KEPT_FILES`, so it is in backups too.
- **From the console:** `jail`, `solitary`, `free` and `jailed` in [admin.gd](../game/server/admin.gd). With the server stopped they write to the same file.
- **From a game master's panel:** `["gm","jail","120 Thorn"]`, `["gm","solitary","120 Thorn"]` and `["gm","release","Thorn"]` ([gm.gd](../game/server/gm.gd)), checked and logged like the rest of their list. Only the lengths in `GAOL` ([protocol.gd](../game/protocol.gd)) are taken. `S_GM` has the names of who is in there (`gaol`) and of those the host put there (`hosts`), and is sent again when that changes. `watch` leaves a game master alone who stands in a cell without a sentence.
- **What is said in a shut cell, or by whoever is kept behind the bars,** is held back in `say` of [host.gd](../game/server/host.gd) from everybody who isn't in the house.

## After 0.111 · The loose map

- **[map_window.gd](../game/map_window.gd) is a satchel.gd with a place, a size and a strength of its own.** As long as `loose` is false, [windows.gd](../game/windows.gd) stands it in the row. `settle_at` makes it loose, and it is then no longer one of `opened`. So `any`, `edge` and `close` don’t know of it, and `showing` does.
- **`clear` and `back`** put a loose map away with everything else and bring it back: F4, the crossing, a lost connection.
- **Where it stands is a part of the free room** (`lies`), from 0 to 1 each way. It can’t be off the screen, and a corner stays a corner when the window changes. It is kept under `map` in client.cfg, and `read` believes no number that makes no sense.
- **[atlas.gd](../game/atlas.gd) has the painting only** (`VIEW`, which goes by its size now), and the window everything around it. Where they overlap, two half-clear layers would make one that isn’t, so the window draws a frame with nothing in it.
- **`pass_on` gives a click to `coast._unhandled_input`** as if the map weren’t there. It happens when the button is let go, because only then is it known to be no drag.
- **`windows.busy` is true while the map is in somebody’s hand,** and `pointer` in coast.gd then holds the course, as in a conversation.

## 0.111 · Who a game master is

- **One more body,** `gamemaster`, at the end of `Wardrobe.BODIES`, so its place in the list goes on the wire like any other. `Wardrobe.MASTER` is who has it, `VEILED` is both who have no face, and `chosen` keeps both out of a player's hands. A save that has the plain hooded figure from `cloak` is read as the new one (`restore_record`).
- **Both figures are sewn by [tools/cloaked.py](../tools/cloaked.py):** `sew`, `bake`, `paint`, `rig`, and the word `gamemaster` after it for the second. That one has a picture more, `gamemaster_glow.jpg`, of what shines by itself.
- **Under the hood** is a mesh of its own, `Void`, that no light falls on and that throws no shadow (`hollow` in [painted.gd](../game/painted.gd)). The game master's has a [shader](../game/art/hood_night.gdshader) with stars that stand still while the hood turns. They are small and many, so that no two of them are eyes.
- **[handlight.gd](../game/handlight.gd)** is the light at the hands, and the motes that stay where the hands were. The figure owns it (`Traveler.shining`). It is two draw calls and no particles. [lamps.gd](../game/lamps.gd) lights the ground about them after dark, as it does for a torch, with less than half the strength.
- **[passing.gd](../game/passing.gd)** is how they come and go. **Nothing is sent for it.** Everybody within 50 m is always in what a client is told, and nobody walks the 10 m from there to where it shows between two words of it. So a game master who is suddenly there has come, and one who is suddenly not has gone. Somebody set down elsewhere, or given the look or freed of it, is both: shared.gd lets go of the old figure and makes a new one. The old one is kept until it has sunk. Going unseen is the same to everybody else, who are told that somebody has left. On their own screen a game master sees it just when the others do, so nothing plays there while they are unseen.
- **When all of it is news** nobody comes: for a second and a half after one signs in, goes somewhere at once, or wakes from being a small light (`settle`).
- **`Traveler.sunk`** is how far under the ground a figure still is. Whoever puts it where it stands takes that off. The view doesn't go down with it.
- **The ground that opens** is a [shader](../game/art/passing.gdshader) on a box, which finds out from the depth picture what it lies on, as the Moon's ripples do. On the Low setting it isn't drawn, and the figure and the motes do without. Both are drawn once behind the loading screen ([firsts.gd](../game/firsts.gd)), so that the first arrival doesn't make the game stand still.

## 0.110 · The game master's panel

- **Who is one** is `"gm": true` in their account file ([vault.gd](../game/server/vault.gd)). Only `gm` in [admin.gd](../game/server/admin.gd) writes it. `may` in [server/gm.gd](../game/server/gm.gd) reads it from there for every request, never from what a session or a client was told.
- **The request is `["gm", what, to whom or what]`,** nothing else, and at most a line of text. From anybody who isn't one it counts as a strike, like any message that makes no sense, and is logged once a session.
- **`S_GM`** tells a game master's client, and nobody else's, that they are one and what is switched on. [dev_list.gd](../game/dev_list.gd) `gm` makes the list from it. So a button is lit when the server has done it, not when it was pressed. `{}` says that it is over.
- **`spared`** on the book ([wardrobe.gd](../game/wardrobe.gd)) is what makes work no play: `absorb` is the one way in for experience of any kind. `award` in [world.gd](../game/world.gd) leaves them out before anything is shared, and ends there if they struck the last blow.
- **`put_at`** in world.gd is what `go_at_once` was: what they were at ends, the land is made ready, room is found, whoever they dream of comes too. Three seconds between two for whoever is moved.
- **Unstuck** looks for the font from above ground ([atlas.gd](../game/atlas.gd) `surface`), because what lies below is far off to the east on the map.
- **The hour** is the development clock's `skip`, by whole hours, and gm.gd remembers how many, so it can be taken back. **The sky** is `weather.held`, as `weather=` on a development server.
- **Sent away** is an account id and a time in memory. `accept` in [host.gd](../game/server/host.gd) asks for it after the password or the token, so nobody else learns of it. A restart or `enable ACCOUNT` lets them in.
- **Unheeded.** `fight.unheeded` ([encounter.gd](../game/encounter.gd)) goes with `invincible` for a game master, not in solo play. `advance` and `taunting` in world.gd pass over them, and neither a blow nor an arrow of theirs turns a creature on them.
- **Unseen.** `hide` in world.gd sets their `peer` to 0, which is what everything already takes for "nobody there", and keeps the real one in `unseen`. Whoever has to tell them something asks for `ear()`. `hidden` is the list of them. `board` in picture.gd leaves them out before anything is packed, so no other client is sent a byte about them. Their own row still goes to themselves (`freshen`). The server tells everybody `went` when it begins and `came` when it ends.
- **What they may ask for meanwhile** is the four words in `UNSEEN_MAY`, and nothing else gets past the top of `action`. Both ends let them walk through people and creatures ([prediction.gd](../game/prediction.gd)), or they would be pulled back at every step.
- **Coming back unseen** is an account id in memory (`lurking`), like being sent away. `join` takes it before anybody could hear of them.
- **One trace is left.** A friend whose traveler had slept in the Fallow "lies fallow" on the Travelers page, and no longer does once they are in the world, seen or not. A separate account for the work has no friends to notice.
- **Sending people** is `["gm","send","0:3 Thorn"]`, or `*` for everybody near. The place is looked up by its number as for anybody (`landmark`), so nothing else can be named. Who is near, the server decides again. 24 people at each of the places on the list land clear of each other and of the walls (`tests/teleport.gd`), in under 10 ms.
- **Choosing somebody** is the Travelers page with `picking` on ([shared.gd](../game/shared.gd) `pick`): the next name picked there brings the panel back.

## After 0.125 · Books left lying about

**Spoilers.** What it is for is in the [lore](lore.md#the-seventeen-books). Protocol 118, archive 37 as before.

- **[left_book.gd](../game/world/pieces/left_book.gd)** is a [reading stand](../game/world/pieces/reading_stand.gd) without the stand. It is in the same group, so everything that opens a book on a lectern opens this. Both have a `storey`. Upstairs, one shows only while that floor does.
- **Three bindings in [open_book.gd](../game/open_book.gd):** `boarded`, `papered` and `pile`. The size of the letters comes from the book (`print`). A picture's own paper is taken out of it (`paper`), so a woodcut lies in the page and not on it.
- **[well_read.gd](../game/well_read.gd) keeps who has read what.** `book.read` is a list of ids in the order they were finished, written only when there is something in it. It is not among the `visits`, because a client is sent those. No view has it, nothing is said in the log, and `tests/wire.gd` holds it to that.
- **Read means that the last page has lain open.** `ended` says so, `read_through` in [coast.gd](../game/coast.gd) passes it on. Alone it is written down there. Online the client sends `read` with the id.
- **The server believes only so much.** It looks whether that book lies within reach of where they stand, on their floor, and whether they are up. Whether they turned every page it has to take on trust: a tampered client can skip the pages, but not the way there.
- **So the map has to know where each book is.** [bake.gd](../game/world/bake.gd) writes `books` for tiles that have one, and the index has them all. That makes them part of the tile check, `e5a53a0fd4b9` now. Otherwise somebody with an older map would finish a book, and a server that has it elsewhere would say nothing and not count it. For the same reason the protocol went up: an older client would never say that it had read anything.
- **For whoever builds the way to the Scholar:** `WellRead.all_read(book)`, and `has_read(book,id)` for one of them. Which ones count is `scholar` in [books.json](../game/data/books.json). Ask it only where the record lives, never on a client.

## After 0.125 · Turning

What somebody forgets for a lesson from the other side. Protocol 117, archive 37.

- **[turning.gd](../game/turning.gd) does it, [training.gd](../game/training.gd) does the sums.** `away` says how far two lessons lie apart, by `places`, and only for what one side alone teaches (`sided`). `wears` is what one lesson costs somebody, skill by skill. `lesson` takes it off them.
- **One lesson at a time.** `study` in [wardrobe.gd](../game/wardrobe.gd) used to add what was earned in one go. It goes from rank to rank now, and calls `Turning.lesson` at each. That happens where the record lives, in one step with the rank itself.
- **`book.turning`** has three parts: `kept`, the experience of forgotten ranks that nothing has come of yet; `due`, the part of a rank that is coming to them; `waning`, for each skill the part of its last rank that has worn away. It is written only when there is something in it, and never sent.
- **It has to add up.** Lessons, `reserve` and `kept` together are `practice`. [archive.gd](../game/archive.gd) refuses a save in which they aren't. `tests/turning.gd` does forty lives of anything in any order and looks after every step.
- **A set moves along.** A paid rank uses up no materials, and a forgotten one makes none (`go_along`, `drop`).
- **How much of each somebody is:** `given(share)`. `bright` takes Mab's lessons half and half, `crafts` leaves them out. `apply` blends the recovery, the hand, the cost of a swing, the Spirit and the care for oneself by `crafts`, where it used to ask for the profession.
- **`grasped`** weighs what the Fighters' teachers taught by the second of `crafts`, from `grasp` up to all of it, before anything is made of the ranks. So how much somebody can hold may fall with a lesson that took no whole rank, and `steady_on` runs after each.
- **An ember that `shines`** ([care.gd](../game/care.gd)) is bright enough to raise by. The Blackspruce, another's coal and the fallen farmers ask for that, and no longer only whether one is lit.
- **The warning is the server's.** `lesson` in [services.gd](../game/services.gd) keeps the question in `reviewing` and takes only the answer that follows it.
- **A client knows what wears at what, and not how much.** A row of the ledger is `[skill, teacher, band, how hard, [names]]`. Everything the ledger, the dock and a teacher show comes from that and from a third word on an offer.
- **Somebody who is dreamt of** ([lucid.gd](../game/server/lucid.gd) `mends`) comes with an ember or a sword by what they have learned. What they earn for a lesson from the other side goes to `reserve` (`dreamt` in wardrobe.gd) and into the lesson with the first thing they learn awake, so nobody forgets asleep.

## 0.125 · Books and beds

- **[open_book.gd](../game/open_book.gd) is the reading screen.** It extends [vellum.gd](../game/vellum.gd) and is only a picture. (Since [then](#after-0125--books-left-lying-about) it says when its last page lies open.) `begin(id)`, `turn(way)`, `finish()`. `marks` remembers the page until the game is closed.
- **`lay()` sets a page** from its pieces in [books.json](../game/data/books.json) and returns how high it came to. Because the letters come with the game, that is the same on every computer, and [tests/books.gd](../game/tests/books.gd) measures every page against `HIGH`. Content that is wrong stops the game with a sentence, like all other data (`build_books` in [content.gd](../game/content.gd)).
- **A stand** ([reading_stand.gd](../game/world/pieces/reading_stand.gd)) is a prop in the group `reading` with a `book`. `reading_here()` in [coast.gd](../game/coast.gd) finds the nearest within `REACH` that isn't hidden by a wall, unless somebody to talk to is nearer. `update_actions` puts the book down when that is no longer so, when the reader falls or is hunted, and when another page opens. Its `key()` comes first and gives back every key it has no use for.
- **The manual's triangle is drawn,** not painted, and so is the curve of what is forgotten. They are `figure` pieces.
- **[settled.gd](../game/settled.gd) lays the sitting and lying poses** over the painted clips, as [sitting.gd](../game/sitting.gd) and [angler.gd](../game/angler.gd) do. Which one is the last word of a spot in routines.json, and every client knows it from where somebody stands ([folk.gd](../game/folk.gd) `manner`), so nothing is sent for it. Whoever lies in bed stands at its foot as far as the server knows. So beds can be solid and nobody needs a way onto one.
- **`perch` counts only at home.** Comfrey steps down from her box when she leaves it.
- **A child may have other hair, colour, skin and eyes** than Tibb (`build_head` in content.gd), and hands to go with them ([garb.gd](../game/garb.gd)).
- **The land:** [place.py](../tools/school/place.py) levels both plots and treads the paths, and can be run again. A tile can only add to the land, so each house stands level with the highest corner of its plot.

## After 0.124 · Releases

[Making a release](releasing.md) is for whoever presses the button. This is how it holds together.

- **[release.yml](../.github/workflows/release.yml)** has six jobs. `number` runs [release.py](../tools/release.py) and pushes its commit to `main`. `tests` is [tests.yml](../.github/workflows/tests.yml), called as it is. `desktop` packages, and makes the Xcode project on Linux, because Godot's part needs no Mac. `phone` has nothing left to do but Xcode. `android` needs no Mac and does all of its own. `publish` comes last. All of them build one commit, which goes from job to job as a bundle, so a rehearsal can have one that is on no branch.
- **Apple's key, and Google's,** are in an environment of their own, `release`, which only `main` may use. The steps that have them run nothing but `ios.sh` and `android.sh`, and Android's is built before, in a step without.
- **Who may play together:** `like` in [host.gd](../game/server/host.gd) lets in the same version, or one whose last number differs (`together` in [protocol.gd](../game/protocol.gd)) if it counts residents and items alike (`lists`). The protocol and the map have to be the same in any case. A client from before this sends no `lists`, and is held to the exact version.
- **Updates nobody needs:** the welcome says which version the server runs. If that is a later fix, `meet` in [updates.gd](../game/client/updates.gd) is called with `must` off: it fetches it if there is one, and otherwise says nothing and lets them in.
- **On a phone** `meet` ends in `store`, and [gate.gd](../game/client/gate.gd) shows where to get it. It never fetches anything.
- **Same version, other protocol** (F5 from a newer `main`): `same`. Without it the game would have fetched its own version and opened again for ever.
- **What is only for phones** in `project.godot` (`PHONES` in [update.py](../tools/packaging/update.py)) is no reason to send everybody the whole game.

## 0.124 · A light for every Healer

It replaces the first three points about `ailing.gd` and `beckon.gd` under 0.122. What is said there of hands, of what a client is told and of the leash still holds.

- **[ailing.gd](../game/ailing.gd) keeps a list of beds,** one for each who lies there. Twice a second (`GLANCE`) it asks who is waiting: `healers()` in [world.gd](../game/world.gd), and `waits(book,day)` of each. The wait for the next fall runs down by as many seconds as Healers are short of somebody. So with three Healers waiting it takes a third as long.
- **This one is drawn by lot,** and only on the server, or in solo play. Clients learn of it as of everybody else who falls: `fallen` in a resident's row. Nobody can work out from the clock who it will be.
- **Nobody sees them fall.** A bed is made only where nobody is within `UNSEEN` of either the person or the place. `folk.fell(id,p,facing)` puts them there, and while `fallen` is set [folk.gd](../game/folk.gd) leaves them out of everything it does. `got_up` gives them their day back.
- **A body only while somebody is near,** as before, now with no Health and with `blow` at nothing, so that anybody's hand reaches deep enough. `hands_near` and `Care.combined` count for them as for a player, so a raise by several works too.
- **Who raised them** are all those whose hands were in it (`care.lifted`). `brought_back` in world.gd pays them, `raised` in ailing.gd marks them.
- **Once a day** is a mark among the day's errands (`ailing done`), which go at midnight. `offer` leaves the beds out for whoever has it, so their hand doesn't even close. It is in the saved record: signing out and in again changes nothing.
- **[beckons.gd](../game/beckons.gd) has one [beckon.gd](../game/beckon.gd) for every bed,** six at most. Each has three numbers of its own on the wire: it can be asked, it leads you, it is busy. They are kept from those who have fallen (`OURS` to `LOST` in [wisp.gd](../game/wisp.gd)).
- **The way is fixed.** [tools/ailing_ways.gd](../tools/ailing_ways.gd) finds it over the whole land, wide of the dens, and writes it beside each place in [ailing.json](../game/data/ailing.json). A light only looks for a path of its own to get back to that way. Run the tool again after moving a place, a den or a wall: `tests/ailing.gd` says when a way is blocked.
- **Cost:** six lights leading six Healers take 76 µs a tick, drifting 15 µs, and nobody hurt 1 µs. The first steps of a search are 3 ms at worst.

## 0.122 · Hurt, hearsay and supper

Three more files of rules made like [barley.gd](../game/barley.gd), each with its words and numbers in a data file of the same name. All of it is decided where the record lives: on the server online, in solo play by the game. Nothing is drawn by lot while playing. Who it is today follows from the day of the world alone (`Supper.drawn`), so it is the same for everybody and needs no message.

- **[ailing.gd](../game/ailing.gd): whoever is hurt has a body only while somebody is within 90 m,** and for 20 seconds after. It is an `Encounter` with nothing in it but their Health, as Barrow's is, and `world.gd` finds it under the name `@ailing <id>`, which no traveller can have. So hands, embers, Spirit and the glow are those of [care.gd](../game/care.gd), and nothing there knows the difference.
- **[beckon.gd](../game/beckon.gd), the small light,** is one object that the server and solo play step beside `ailing`. It has five states: away, drifting, leading, staying and going out. It finds its way with the residents' own search ([folk.gd](../game/folk.gd) `begin`, `advance`, `straighten`), a few posts in every step, to open ground beside whoever is hurt. It looks again when the Healer has left the way or nothing on it is within a straight walk of them.
- **Everybody near is told of it as of any light,** a number and how far off ([wisp.gd](../game/wisp.gd) `about`). Three numbers are kept from those who have fallen (`OURS` to `LOST`): it can be asked, it leads you, it is busy. A client only needs that to know when **E** does something. Whether they may is asked again on the server (`may`): a Healer, the ember lit, alive, out of doors and beside it.
- **What a client is told of whoever is hurt** was there already: `hurt` and `mending` in a resident's row, which only Barrow used. Clients mark residents from it now. `beside` in [coast.gd](../game/coast.gd) lets a hand take hold of them online too.
- **Who is paid:** whoever put in at least `gave` Health, by `thank()` in [wardrobe.gd](../game/wardrobe.gd), once a day. The day is written among the day's errands, which go at midnight.
- **[hearsay.gd](../game/hearsay.gd)** keeps what somebody has been told as a mark among `visits`, and another once they have found it. `found` is asked once a second for each traveller, and looks only at what is still open.
- **[supper.gd](../game/supper.gd)** takes the fish and marks the day. It gives nothing, so there is nothing to win by asking twice.
- **The floors** are read from the squares of the map somebody has walked (`walks.tiles`). Nothing new is saved for them, and floors seen in older versions count.
- **The Queen** marks everybody who took part as she falls, in `award`: who kept at it ([draw.gd](../game/server/draw.gd) `took_part`), and whoever it taught something. The older mark of [lucid.gd](../game/server/lucid.gd) for three or more counts as well (`had_part`).
- **What fits in the box.** When a teacher is hurt or missing something, what they teach waits until another time, and so does the reminder of the shrine (`greet` in [services.gd](../game/services.gd)). Nothing else gives way: Sella's word that an ember is dark is always said.

## 0.121 · Eight ways to pull

All in [fishing.gd](../game/making/fishing.gd) (the rules, on the server) and [fishing_view.gd](../game/making/fishing_view.gd) (the picture, and what the cursor means). [How it plays](crafting/fishing.md)

- **The ring is the server's.** `take()` fills `line.ring` while the heading a client sends is shorter than `CENTRE`, and runs it back when it isn't. The time a bite stays open (`stays`) stands still meanwhile, so nobody loses a fish with the ring half full. Only the glow is the client's own, so it lights up without waiting.
- **The view says where the cursor is.** During a bite and a fight `steer()` sends nothing but zero (in the ring) or a whole step one way. Otherwise a cursor at the rim of the ring, as drawn, and the middle, as the rules have it, would be two different places.
- **A pull is a way in the world,** 1 to 8, anticlockwise from east, 0 for a lull. `course()` gives its direction. The camera can be turned by 0, 30 or 45 degrees, so each screen turns the arrow by the nearest eighth (`turned()`), and turns what the cursor says back again. Arrow and fish agree within 15 degrees, and two people side by side with different views see the same fish go the same way.
- **An answer is held:** `HOLD` seconds within `NEARLY` of the way (32 degrees, so neighbours overlap a little), without moving more than `STEADY` (13 degrees) from where it was when it began. A cursor that only goes round passes every way in turn and answers none.
- **Never the same way twice running,** because the cursor would be there already.
- **A click is the work’s while it needs the cursor.** `pointing()` in [view.gd](../game/making/view.gd) is false for everything else. While it is true, [coast.gd](../game/coast.gd) doesn't let a left click set off walking. Esc and a click while walking do what they always did.
- **Over the wire** the side, two bits, became the pull, four. `mine()` has the ring as a third value. That is why the protocol is 112.

## 0.120 · Three more faces for everybody

Nothing new runs in the game. A face is a number in the [guise](#060--looks), a byte each over the wire and the number itself in a save, and `Guise.offers` reads how many there are from `faces` in [guises.json](../game/data/guises.json). `PROTOCOL` changed because a server that doesn't know face 7 would put its owner back to face 1.

- **What each face has of its own:** its model and pictures in `faces/`, its entry in `faces/<body>.json`, an entry in `tones` and `meets` of `under/<body>.json` for where its neck meets the bare body ([later_faces.py](../tools/looks/later_faces.py)), and for men a shape `Face<n>` in every beard. A Minou also has a skull for hats in [headgear.gd](../game/headgear.gd).
- **What is shared stays as it was.** Necks, collars, helms, hoods, coifs and the mean man that beards grow on are still measured from the first five. Made again from eight they would all have moved by a little, and everybody's clothes with them. So every older face, beard and garment draws as it did, but for two: the Knott's helm is a hair wider at the cheeks, and the Alder men's beards were grown again after [their jaws](art/looks/faces/README.md) changed.
- **`Under.of_face`** picks a face's entry from such a list. It used to stop at the fifth.
- **The mirror** holds eight in one row: 499 of the 572 pixels there are.
- **To add more:** [the steps](art/looks/faces/README.md#making-faces-for-a-new-body).

## 0.119 · The lost barley

[barley.gd](../game/barley.gd) has the rules and [barley.json](../game/data/barley.json) every word and number. It is made like [refuge.gd](../game/refuge.gd): `offers` says what can be asked, `answer` answers, `remark` is what others say of it once, `hail` how Corrie greets.

- **The questions come from the server** with everything else somebody can be asked (`Services.errands`), so no client knows of them beforehand. An answer counts only if the question was on offer.
- **Counting** is in `learn` in [wardrobe.gd](../game/wardrobe.gd), which solo play and the server share. `hill` is saved when it isn't nought, read back between 0 and `many`, and never sent. That somebody asked or was thanked are marks among `visits`, which clients have anyway. So the archive number stays.
- **`thank()`** pays. It doesn't go through `absorb`, because that multiplies with the amulet and throws away what no lesson takes. What fits goes into the lessons under way and the rest into the reserve. `settle` is the part both share: what the Earth is owed.
- **`Toll`** counts what fell today, for everybody, in the world's memory. A restart forgets it.
- **Sella's coal** asks `errands.helped` for today (`so_far` in [coal.gd](../game/coal.gd)).

## 0.118 · Emotes

[The spec](emotes.md) says what they are for. Five files, each with one thing to do:

| File | What it has |
| --- | --- |
| [emotes.gd](../game/emotes.gd) | The twelve, their words, the rules, and what the server keeps of each traveller (`Mood`). Both sides use it |
| [gestures.gd](../game/gestures.gd) | How each of them looks |
| [feelings.gd](../game/feelings.gd) | A client's side: doing one, and heeding everybody else's |
| [emote_panel.gd](../game/emote_panel.gd) | Their panel, and T. It stands among the rows of [tidings.gd](../game/tidings.gd), just above the buttons, so nothing has to work out where there is room |
| [emote_icons.py](../tools/emote_icons.py) | Draws their icons |

- **A pose is a list of places** (`Pose`, `Arm`): where a hand is from the shoulder, from the middle of the chest or from the head, and which way the fingers and the thumb point. It is in lengths of the body's own arm. `bones()` works out shoulder and elbow, hip and knee. traveler.gd lays it over the finished clip and before the cloth is worked out, so a cape comes along. `tests/emotes_views.gd` makes pictures of any of them on any body, as somebody is who has just landed or (`look=varied`) with faces and clothes drawn by lot. `set_body` alone gives the painted head, which nobody can have: a figure for a picture needs `set_guise` and `wear_gear` too.
- **The ground is measured.** `SEATS` has how high the hips of each body are when it sits. `tests/emotes.gd` measures seat and boots again, so a new body or a new cut of the clothes fails there and not on screen.
- **The face is measured too.** `NOSES` has how far ahead of its neck each body's nose is, so hands can cover it (`BROWS`). It goes neither by height nor by the length of an arm.
- **Hands.** `hands_free` lays by what is in a hand that is wanted (`lay_by` in [traveler.gd](../game/traveler.gd)), for the picture only. With a torch in the right hand everything is the other way round. Cheering says `keeps`, and the sword goes up with the fist.
- **Over the wire** it is `[what they go on with, the last one, how many that makes, for whom]`, field 47 of a row. The count, 1 to 255 and round again, is what makes a second wave a new one. In a picture it is five bytes at the end of the look, before the torch, if the highest bit of the marks is set ([picture.gd](../game/picture.gd), [album.gd](../game/album.gd)). So it goes out reliably, and only when it changes. In `put_row` the highest bit of the last byte says the same, which leaves four bits for a tool: 15 of them.
- **The first word of somebody is no news** (`heed`). Whoever comes into view has done what they did before, so a sitting one sits and nobody is told of a wave. Out of sight, that is forgotten.
- **Facing.** The client turns at once, and the server's word of it takes a while. `turn_to` in [prediction.gd](../game/prediction.gd) holds on to it until the server agrees, a second at most.
- **Whoever is moved has got up** (`goes_on`): more than half a metre from where they sat down, a quarter of a second after it, and it is over. The same goes for who comes back after a dropped line, because their own client has them standing.
- **A new emote** goes at the end of `ALL`, with a case in `pose()`, an icon, and a line in the tables of the [spec](emotes.md). `PROTOCOL` changes with it. The panel and the numbers go by rows of six, so the thirteenth needs a thought about that first.

## 0.117 · Holding on

[grip.gd](../game/grip.gd) has all of it. Two functions, for two sides.

- **`keep(f, heading)` is a rule,** for the server, for solo play and for a client's own prediction. `_move` in [encounter.gd](../game/encounter.gd) asks it before every step. It turns the way they steer toward whoever they press on, as far as they mean it (`WIDE`), and takes the drift to the side off their speed. A creature is held by `engaged`, a friend by `care.at`.
- **`press(heading, cursor, them)` only reads the pointer.** [coast.gd](../game/coast.gd) `bear_on` asks it, before the way is sent. So it decides nothing, and a client that has another in its place gains nothing: it could always have sent that way itself.
- **Care keeps the hand.** In [care.gd](../game/care.gd) `select_patient` is more forgiving to whoever the hand is on, `slip` gives it `SLIPS` seconds to come back, and `keep_hold` leaves it on whoever is well. `rest` begins the third of a second anew, so that the next wound costs the same wait as ever.
- **A client isn't told whom its hand is on.** That was built, two bytes in a player's own row, and taken out again: over eight kinds of movement at 100 and 200 ms the corrections were the same with and without, 2 to 8 cm. Solid bodies stop both sides in the same place. It does work out by itself whether somebody hurt is near (`seeks` in [prediction.gd](../game/prediction.gd)), from what it is told of everybody.
- **The native part is as it was,** because `contact` is.
- **The protocol number went up** although nothing on the wire changed. An older client would be put right at every step beside a creature.

## 0.115 · Updates

| File | Does |
| --- | --- |
| `start.tscn`, `start.gd` | The first scene. In a packaged game it lays the fetched packs over what is installed (`load_resource_pack`), then goes on to `boot.tscn`. In the editor, a server package or a test it goes straight on. |
| `client/updates.gd` | Fetches, checks and keeps the packs, and closes the game to open it again. The gate shows its `state`. |
| `tools/packaging/update.py` | Makes the pack from one release to the next, and `update.json` beside it. `tools/package.sh --since TAG --old FILE` calls it, and [release.yml](../.github/workflows/release.yml) does with the last release. |

**On the wire.** A server that turns a version away says which it runs: `{"code":"version","version":"0.115.0"}`. Older games ignore that. A packaged game says hello once at its start, before anybody signs in, for no other reason. The protocol number is as it was.

**On disk,** in `user://updates/`: one `X.Y.Z.pck` and `X.Y.Z.json` for each step, `now.json` with the steps to lay and `trying.txt` with how often that has been begun without reaching the gate. A pack whose size is wrong isn't laid. Packs the installed game has overtaken are thrown away.

**The chain.** Each `update.json` names the release it starts from. The game walks back from the server's version until it reaches the one installed, and lays them in that order. A pack can also take files away.

**What an update can't change:** Godot itself, `project.godot` (only its version is read from the pack), and `start.gd` and `start.tscn`, because those have run before a pack is there. `update.py` notices and writes why, and the gate sends people to the download page. **So leave those four alone without need.** An autoload, an input action or a class of rendering setting in `project.godot` costs every player 800 MB.

**What goes in.** Everything whose source Git says has changed, with what Godot made of it, and whatever refers to it by a path that has a new name. It reads the finished pack again and fails the release if something in it is not as it should be.

## After 0.114 · Glass on the run

- **`give_way` in [satchel.gd](../game/satchel.gd)** looks every frame whether `coast.following` is on. If so the window takes no part in the pointer, and nothing inside it does (`mouse_behavior_recursive`), so a click or the wheel goes to whatever lies beneath and in the end to `coast._unhandled_input`. `modulate` makes it faint. A loose map is left out.
- **A shader that writes `COLOR` forgets `modulate`.** The fog on the map and the ground of the chart in the ledger take it along themselves now (`left`). A new one in a window has to as well, or that part stays solid, and the traveler may be right behind it.
- **The ears ask `about()`** ([soundscape.gd](../game/audio/soundscape.gd)): in the world, or aboard. `net.online` alone is false for the whole crossing, because whoever is at sea isn't in the shared world yet.

## 0.114 · The Moonstone amulet

[amulet.gd](../game/amulet.gd) says who gets it and whether it helps. The number is `beta_bonus` in the server's settings, which the host hands to the world and the world to each traveller's record as they come in (`book.early`). In the same moment whoever has none gets one (`greet`), whatever they are; since 0.116 that is the only place. It is never saved. A client is told `early: true` in its view if it works at all, and never how much. Solo play never sets it.

- **All that is learned comes through `absorb`** in [wardrobe.gd](../game/wardrobe.gd). A debt is paid first, at the usual rate. With the amulet on the rest is multiplied and goes to `study(…, true)`, which begins the next set when one is done (`go_on`) and saves what has nowhere to go. A share is worked out before that, by the one who gives it, so it is multiplied once at most, for whoever gets it.
- **Sets keep their usual size.** Larger ones would have to stay for ever, because the archive refuses a set that is larger than its teacher gives.
- **`forget_ranks`** takes everything that is or came from ranks. The host's `reset-ranks` calls it on the file of somebody nobody is playing: one is signed out first, and for everyone the server has to be stopped.
- **Archive 36** has nothing new in it. An older game would take a traveller with an item it doesn't know for spoilt, and reach for the copy before.
- **What a lucid's friend learns** waits in `lucid.json`, at the usual rate, and goes through `absorb` when they come in. So it is multiplied then, if they have the amulet on. `reset-ranks` empties it too (`emptied`), and whoever was dreaming of them stops.
- **What settles in the Fallow** is a part of what was learned awake, and goes through `absorb` as well. So [fallow.gd](../game/server/fallow.gd) counts what was learned with the amulet on as what it was before that, and it is multiplied once. What has yet to settle is emptied by `reset-ranks`, and they go on lying there.
- **Its colour** is `hue` in [vellum.gd](../game/vellum.gd), which the satchel answers for itself: `SPENT` once it does nothing.
- **A card in the satchel can say more.** What doesn't fit in a line at a size one can read goes in two (`remark` in [satchel.gd](../game/satchel.gd)).

## 0.113 · Tools

- **[tools.gd](../game/tools.gd) has the rules** for things that take both hands. In [items.json](../game/data/items.json) such a thing has the slot `Tool` and a `kit`, what it is for (`rod`, `bow`). `lent` is who lends it, and `back` what they say when it comes home. content.gd checks all of it. `rods` there has only the price, the seller and what the better one forgives.
- **It never leaves the satchel.** `in_hands()` of [wardrobe.gd](../game/wardrobe.gd) says which is in use: the bow when the archery has it up, otherwise `player.tool`. `take_tool` empties both hands first, and `put_by` is called by everything that wants a hand, by `spend` when the thing goes, and by `strike` in [encounter.gd](../game/encounter.gd). None of this is saved.
- **`hook` is what is loaded:** the id of some bait or a lure, or `bread`. `on_hook()` asks whether there is any left, so an empty stack is bread again without anybody saying so. It is saved when it isn’t bread, and sent in the view.
- **A work can want a tool** (`tool(hand)` in [work.gd](../game/making/work.gd)). [hands.gd](../game/making/hands.gd) takes it out at the start and ends the work when something else is in the hands. `tied()` is for works that want none: there the weapon and the torch stay where they are, as before.
- **A client asks with `tool`** (an item, `on` or `off`), which is in place of `bow`, and with `use` for what goes on the hook. Anything that isn’t a tool, isn’t in the satchel or is already so does nothing. `wear` and `drop` refuse a tool.
- **Others see it** in the last byte of their row, its place in `Tools.ALL` from 1. In a picture it shares a byte with three other bits, so there can be 31. Drawn by [angler.gd](../game/angler.gd) and `show_tool` in [traveler.gd](../game/traveler.gd).
- **Archive 35.** `Tools.from_marks` turns the marks `rod`, `ash_rod` and `training_bow` into the things, once. An older game would take whoever has one for spoilt, so there is no way back but a backup. The bonus item of the closed beta was first built on a branch whose saves are called 35 too, with the marks still in them. So marks are turned whatever the version says.

## 0.109 · Windows, key items and the log

- **[windows.gd](../game/windows.gd) keeps the four windows.** Each is a [satchel.gd](../game/satchel.gd) told which pages are its own. Only the one with the character has a mirror, only the map’s an atlas and only the ledger’s a chart. `of` finds the window of a page, `turn` opens or closes it, `arrange` stands them side by side from the right and closes the oldest when there is no room. `coast.panel` is still the one with the satchel.
- **[key_items.gd](../game/key_items.gd) only reads:** the coal, `errands` ([needs.gd](../game/needs.gd)) and the marks among `visits`. It gives the same for solo play, the server and a client, and `tests/key_items.gd` compares them.
- **`errands.asked` is sent to the client** with `held` and `helped`, without its days, and `tidy` keeps it past midnight for as long as the thing is held. That is the change to the protocol, now 100. It is nothing the traveler hasn’t been told in a conversation.
- **A new thing in needs.json** wants a picture under "key " and its name in `PICTURES` ([vellum.gd](../game/vellum.gd)), and a colour there or in `TINTS`. The test says what is missing.
- **A new loan that is no item** wants a line in `tools` of key_items.gd. A mark alone is seen nowhere. Since 0.113 a rod and a bow [are items](#0113--tools).
- **[tidings.gd](../game/tidings.gd) is the lower left corner:** both kinds of lines, the tabs and what has gone before. It hangs under [hud.gd](../game/hud.gd), so it is hidden and shown with the gauges. [hearth.gd](../game/hearth.gd) gives it what is said, and the field to type in.
- **It takes the log from the encounter** it is shown: `log_event` counts `unread`, and every frame the corner takes as many from the end of `events`. That list still holds three, because it is also what the server sends.

## On an iPhone or iPad

- **[touch.gd](../game/touch.gd) stands between the fingers and the game.** It is a node of [coast.gd](../game/coast.gd) that exists only where there are fingers (`Touch.here()`). A finger gets one thing to do as it is put down (`does`): `press` a button, hold the stick on the `ground`, `aim`, `point` at a work, or half of a `pair` that zooms. Clicks are made by hand and go through the window like real ones, so nothing that is clicked had to change.
- **The stick is no cursor.** `coast.wanted()` asks `heading()` in touch.gd which way over the ground the thumb means, whatever the view, so an open window is never in its way. **A second finger is the second button. While somebody aims, the heading comes from the ground under the finger (`shot`), and how far a mouse would have pulled for that from `pull`. [archery.gd](../game/archery.gd), the server and the protocol know nothing of it: the server is sent a heading and a pull, as always, and holds them to the same limits.
- **How large and where** is in `arrange`, once for a size of screen, and `hold_low`, every frame, because what is written on the button changes its width. `Touch.points()` is how high the screen is in Apple's points. Off a phone, `points=` says it.
- **The counter by the satchel** ([dock.gd](../game/dock.gd)) asks the weapon in hand what it uses up (`spare` in archery.gd: a picture and a number). Something that is thrown one day answers for itself there.
- **`low_priority_thread_ratio.ios`** is what the Mac has, for [the same reason](#063--tiles-made-on-another-core): the renderer is the same Metal one.
- **The export** needs a team to be named and leaves an Xcode project (`export_project_only`). The preset names an impossible one, `0000000000`, and [ios.sh](../tools/ios.sh) tells xcodebuild the real one.

## On an Android phone or tablet

Everything [above](#on-an-iphone-or-ipad) about fingers holds here too. What is Android's own:

- **[android.sh](../tools/android.sh) builds it** with Gradle, because an app bundle can't be made otherwise. Godot lays out its template in `game/android/build`, which Git ignores and the script removes again: it holds the game once more. The pictures for the icon are beside it, in `game/android`.
- **The game goes into an install-time asset pack,** which is how Godot's template has it. So the app proper stays small, and the size that counts is Google's for a pack.
- **`version/code`** has to rise with every build. The script writes the minutes since 2026 into the preset while it builds, and puts the preset back however it ends.
- **[play.py](../tools/packaging/play.py)** sends it with nothing but Python and openssl. An edit at Google is all or nothing: the commit is its last step.
- **The way back** arrives as `NOTIFICATION_WM_GO_BACK_REQUEST`. [touch.gd](../game/touch.gd) makes an Esc of it, so every window knows it already.
- **The melee extension** isn't built for it, as for iOS. The script's own way is used.

## 0.107 · The rest of the map

- **Six more entries in [maps.json](../game/data/maps.json), and six more colours on `regions.png`.** Selling, paying, saving and the fog are as they were in [0.55](#055--the-map-and-the-signposts). [atlas.py](../tools/atlas.py) keeps the corners of each part (`FAR`), and lays the new ones only on what no map had.
- **`fog_line` in [atlas.gd](../game/atlas.gd)** puts the words under the map together. `wanting` finds the map: that of the part you stand in, or else one whose seller stands in the same part. Each map says for itself who has it (`ask`).
- **It is the client's own picture** of where residents stand and which maps are owned. The server is asked nothing new, and no message changed. The protocol went up only because both ends need the same maps.

## 0.106 · Anywhere at once

- **`teleport` in server.cfg** ([settings.gd](../game/server/settings.gd)) sets `teleports` on the world, as a development server does by itself. The welcome says so, and [dev_list.gd](../game/dev_list.gd) then puts the list of places on the panel. That only shows or hides a button.
- **The request is `goto` with "group:stop",** a place by its position in [landmarks.json](../game/data/landmarks.json), never a point on the map. `action` in [world.gd](../game/world.gd) looks at the setting, the list and the time since the last one, and somebody who has fallen never gets that far.
- **`go_at_once`** ends what they were at, wakes the land there (`wake_around`) before it looks for room, and moves whoever they dream of as well. The client hears of it in the next picture, as after a departure: [prediction.gd](../game/prediction.gd) jumps rather than glides when it is off by more than 2.5 metres.
- **[host.gd](../game/server/host.gd) writes each into the log.**

## 0.105 · Lying fallow

- **[fallow.gd](../game/fallow.gd) knows where it is and what it does to a light,** for server, solo play and client alike. `inside` is a sum over a point, with the door as a line, because it is asked for every step of every creature ([motion.gd](../game/motion.gd) `constrain`). `tests/fallow.gd` compares it with what [cave.gd](../game/world/pieces/cave.gd) digs and where the tile puts it.
- **[server/fallow.gd](../game/server/fallow.gd) keeps two numbers for each name:** `rest`, how much of what they did has yet to settle, and `lies`, since when they have lain there. `World.leave` writes them and `World.join` settles up. What was learned by playing is how far `practice` has come since they joined, after anything given for sleeping.
- **They are in `lucid.json` in world-data,** beside what lucids have learned. `save_all` in [host.gd](../game/server/host.gd) writes them for whoever is still there when the server closes. `room_for` and `allowance` in [lucid.gd](../game/server/lucid.gd) are the measure for both.
- **`S_FALLOW`** tells a client which of their friends lie fallow, and how many travelers do in all. The second is for the beds (`Cave.asleep`). A friend is refused as "earth" only to somebody who could have brought them, so that nobody else learns where they sleep.
- **The place is a third plan in cave.gd,** `FALLOW`: a hump of grass with a timber door, no arch and no toadstools, and `beds` and `roots` inside. An alpha of .75 in its colours means wood, straw or wool to the shaders, and .6 a blanket that rises and falls. The grass on the hump is a MultiMesh of its own that opens up with the hill (`feet` and `reveal` in [turf.gdshader](../game/art/turf.gdshader)).
- **No flame burns there, so there is a dim light over whoever looks** (`eyes`), as eyes get used to the dark. It is not in anybody else's picture.
- **The field:** crop 4 in `crops.png` is long grass (`LONG` in [harvest.gd](../game/world/harvest.gd)). `build_world.py --only 8_17,9_17` writes just those tiles, and leaves what has been done by hand elsewhere.

## 0.104 · Waking up

- **`wake` in [lucid.gd](../game/server/lucid.gd) is told of everybody who has come into the world,** once they stand somewhere (`World.join`). Whoever is turned away at the door wakes nobody. A dream keeps who of that account is up (`up`) and the seconds it has `left`. `World.gone` tells `settle` when they have really left, which after a lost connection can be eight seconds later, so that somebody who comes straight back finds the time running on.
- **`settle` gives the dream a fresh copy of the friend's record,** from memory, because the save may still be on its way to the disk ([scribe.gd](../game/server/scribe.gd)). It is a deep copy: the dream changes its own as it learns, and that must never reach the save.
- **`keep_apart` runs at the end of every tick,** after everybody has moved and before anybody is told. So not even somebody who is suddenly elsewhere is sent together with their lucid. It costs one look for each lucid. `both` in [lucid.json](../game/data/lucid.json) has to be at least twice `World.INTEREST`; a test holds it to that.
- **`allowance` is the friend's measure for a day,** whoever teaches them: a lesson, and never more than `day_most`. `asleep` counts it by the friend's name, and all their lucids share one record of theirs (`record_of`), so that it doesn't matter how many there are.
- **Whose lucid is whose:** somebody else's is shown as "Thorn’s lucid, with Ash", one's own as before.
- **How pale:** `S_ORDERS` has two more fields, the seconds left or −1, and how many there were. [orders.gd](../game/orders.gd) works out how pale that is and gives it to the figure (`fade` in [traveler.gd](../game/traveler.gd)). Nothing can be laid over hair, because it is cut out of its picture, so its own colour goes instead.
- **The notes of what was dreamt** no longer have the last creature in them. Older ones are still read.

## 0.102 · Orders for whoever walks with you

- **[orders.gd](../game/orders.gd) is the row above the bar.** It knows nothing of lucids. `S_ORDERS` tells it, for each follower, the name they go by, what they are called, their order, how long they are still led, when they can be led again and which orders they know. It is sent whenever one of these changes (`lucids.stirred`). A follower of another kind needs an answer to `order` and `told` on the server and a line in `KNOWN` for every order that isn't there yet.
- **One message from the client,** `order` with a word out of `ORDERS` in [lucid.gd](../game/server/lucid.gd). It goes to everybody who walks with that traveler. Only the nearest is led.
- **What an order changes** is in [lucid_mind.gd](../game/server/lucid_mind.gd): whom `look` sees, how near `follow` keeps, and whether they follow at all (`idle`). `holds_back` keeps `strike` in world.gd from falling.
- **Leading needs no message of its own.** The steering message has a third flag. With it, the way isn't the traveler's but the lucid's (`Guest.leads`). Both sides know tick by tick that the traveler stands still, so nothing has to be put right. The flag is worth nothing unless the server has begun it: then they only stand there.
- **The view** goes over to the lucid and back (`orders.view`, in `centre_stage` and `sync_view` of coast.gd). The sound goes with it. What is loaded, lit and drawn still goes by the traveler, which is one reason for the 18 metres.
- **The way back:** while led, a lucid lays its own trail backwards to its friend's footsteps, without the loops (`retrace`). The trail may have 120 places then, and 40 otherwise. `strayed` gives them 15 seconds as long as they pass places or get nearer, and five without.
- **What ends it:** the time, another order, a blow, a fall on either side, any `action`, a work begun, another floor, or being too far apart.
