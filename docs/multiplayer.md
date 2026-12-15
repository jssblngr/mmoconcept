# A Shared World · 0.32

[Mac playtest](project-status.md) · [Measurements](playtesting.md#032--a-shared-world) · [Local architecture](technical-architecture.md)

For two computers see [Play with a trusted friend](friend-playtest.md). Host and Join use a separate world. Keep access private because names reopen saves.

## Running it

F5 uses the existing solo scene. [Kettlewick.command](../Kettlewick.command) launches the standard Godot binary three times and waits for the listening message before opening the clients. The editor's Debug → Customize Run Instances facility is convenient for duplicate clients. A script also handles headless flags, readiness, placement, individual restarts and a clean stop without saving editor configuration. For a renamed Godot app, set GODOT to the full path of its Contents/MacOS/Godot executable.

For manual use, run each line separately from game after import. Pick an unused stop-file path. Creating that file tells the running server to checkpoint and quit.

```sh
godot --headless -- server stop=/tmp/close-my-visit
godot -- client name=Mara
godot -- client name=Thorn
touch /tmp/close-my-visit
```

The default is UDP 32732 on 127.0.0.1. For two computers on a **trusted private LAN**, use the same revision and append the host's actual private interface address, for example `address=192.168.1.42`, to all three Godot commands. An optional `port=32733` must also match. Run only one server per data directory. No port forwarding. Never expose this build publicly. A full snapshot timeout returns to the gate. If the name remains in use after a crash, allow the previous peer to time out.

## From cursor to contact

[Coast](../game/coast.gd) samples the same camera-relative heading in both modes. [Shared](../game/shared.gd) uses Godot's SceneMultiplayer over ENet with peer relay off. Reliable ordered calls carry entry, numbered actions, private ledger changes, dialogue replies and speech. Separate unreliable ordered channels carry current input at 60 Hz and full snapshots at 20 Hz. Sequence and tick checks discard stale data. A lost turn is superseded by the next heading. No client supplies elapsed time, damage, currency, position or item counts. The server releases steering after 20 missed ticks. Focus loss requests a halt.

TCP would queue fresh movement behind retransmits. A custom UDP protocol would reimplement reliable delivery and peer lifecycle. Explicit snapshots let the client replay unacknowledged input and separate private inventory from remote visuals. Their array order in World.snapshot and Prediction.accept is a shared build contract. Use matching builds. Production needs a version handshake, packed fields, interest filtering and a budget small enough to avoid fragmentation. The current server builds the same scene once under the headless display driver to reuse deterministic collision placement. It disables scene physics and input, runs no presentation loop and retains unnecessary visual resources. Extract collision generation before optimizing hosting memory.

[Prediction](../game/prediction.gd) moves immediately using the same grip, acceleration, drag, map constraints and body checks. The latest authoritative point, velocity and contact replace predicted state. Replay up to 60 newer inputs against the received actors. Smooth the visual residual by 22% per tick capped at 7.5 cm, snapping on initial arrival, falling or discrepancies over 2.5 m. The server consumes the latest valid unit heading once per tick. This approximates input duration during jitter. It can change direction later than the client. A lost death update can briefly leave a predicted body in the way. Arcs and hit reactions use confirmed cooldown and flash. This adds latency to the swing but avoids a second, phantom attack. No server rewind.

[Companion](../game/companion.gd) starts about five ticks behind the latest sample, interpolates positions and holds at the end of the buffer. Teleports over three metres reset the buffer. Distant actors skip posing after 35 m. The name determines a subtle material tint. Worn cuts and circlets come from the ledger. Hover reveals a name. Creature positions update directly at snapshot cadence.

**Solid travelers.** Reject a step that moves closer inside 0.78 m. A blocked traveler retains forward effort. When a saved spot is occupied, search nearby rings for free space. P selects the nearest other body closer than 1.32 m, checks 15 intermediate positions against scenery and third parties, then exchanges both positions, stops both velocities and checkpoints both. Each participant has a two-second cooldown. Fallen bodies are solid and can be pulled. The puller must be standing. No consent prompt in this trusted trial. Server iteration order can favor the earlier arrival. Test crowded corners, repeated pulls and blocked exits before extending this rule to rescue.

## One encounter

[World](../game/world.gd) advances at 60 Hz even when empty. It shares the same obstacle arrays and seven creature slots across the travelers. The slots refer to habitats throughout respawns. The solo and shared paths use [Encounter](../game/encounter.gd) to prepare motion and Balance, advance wildlife, resolve contact, strike and bite. In shared play, everyone moves first, wildlife advances once, all eligible swings resolve, then each surviving spider can bite its current target. A simultaneous lethal hit resolves in server iteration order. The existing cadence, passive foraging, randomized dens and return timers stand.

A spider initially chooses the closest eligible living traveler in awareness and wake range. It keeps that target inside the leash and give-up distance. A successful interfering hit redirects attention without resetting bite timing. On loss, choose another eligible target or head home. Full recovery at home clears participation.

A successful hit records the attacker's name and tick. At death, each still-present hitter within 9 m whose last hit was at most 600 ticks ago receives one ordinary [diminishing award](economy.md). A miss or proximity alone earns nothing. A rat has one Health, so only one traveler gets rat credit. Roll the finisher's independent loot stream exactly once. One serial identifies the resulting bundle for its 90-second lifetime. Gathering atomically removes all eligible nearby bundles within 4.75 m in the server event loop. The first valid command wins. No reserved drops or persistent floor items.

The server binds commands to the sending peer, rejects old request numbers within the session and checks current range, speaker, danger, inventory and funds. [Services](../game/services.gd) and Wardrobe share the existing rules. Each deliberate sale click still sells one unit. Chat uses plain Unicode strings with a 160-character limit, at least 36 ticks between accepted messages and a 16 m radius measured when sent. Only the last 20 received lines are held in memory. The expanded panel shows up to eight recent messages with a line cap. Cursor steering continues while typing. Enter sends and Escape discards the draft. Accepted messages appear over the speaker for three to eight seconds, with a three-line cap. The log keeps the full text. Font coverage varies by computer.

## Persistence and trust

* F5 alone uses user://clearing-v1.json. A server looks up a canonical 2–16 letter ASCII name under user://shared-v1/Name.json. On Mac look under ~/Library/Application Support/Godot/app_userdata/The Clearing/. The filename is the identity and the tint derives from that name. Never import a client profile. The first session owns the name while connected. Anyone who knows it can reopen it afterward. No authentication, encryption, moderation, adversarial rate protection or account recovery.
* Reuse the [version 4 archive](technical-architecture.md#local-persistence) with validation, legacy inventory migration, flushed .new, primary and .bak recovery. The same record contains resources, cooldown, location, facing, studies, discoveries, wages, inventory and clothing. Zero Health persists. An unreadable or future record blocks login. Back up all three files before attempting repairs.
* Checkpoint on admission, interactions, damage, swing costs, credit, departure, shutdown and every 15 ticks for changed state. No offline healing. An alerted spider within 8 m keeps a disconnected traveler in the world for eight seconds, stationary and vulnerable. Reconnecting claims that body. Other departures save and leave immediately. During a sudden network outage, peer timeout precedes departure. On restart, creatures repopulate, pursuit and bundles reset, and characters resume from disk.
* Versioned files are sufficient for one local writer and one-character commerce. A crash can lose recent movement. Failure to write logs a warning and retries in memory. There is no atomic transaction across two files, so a crash during a swap or shared award may preserve only one side. Use transactions in a lightweight database such as SQLite before adding exchange, durable world drops, concurrent writers or an audit trail. Keep the ledger independent of the transport.

## 0.33–0.34 · Care and identity

Both sides must update together. Each guest has a private Wardrobe and Encounter. The server checks current speaker, range, safety, practice, unassigned status and the reviewed role before commitment. Losing a conversation, moving out of reach or rejoining cancels review. Reliable ledger delivery includes profession and stone state. Snapshot fields after tending carry Spirit, profession, equipped stone, maximum Health, self-care status, final blow and a short glow timer for each participant. A fifth field on the world snapshot carries the longest active glow on Sella’s practice hand across connected players. Appearance derives from clothing and the equipped stone. The small injury bar uses current Health divided by trained maximum.

The server uses facing for bite exposure. Active steering turns even against a solid body. Coasting uses velocity and coming to rest preserves the last direction. Prediction and replay apply the same rule. Both views animate toward that facing, with the opening 0.28 seconds of a swing aimed at the strike. Smoothed position changes drive the stride only. A remote turn can still trail local input by network and interpolation delay.

Successful care refreshes a 0.24-second timer on both players. Self-care and well recovery refresh the patient alone. Each client pulses visible participants together using its renderer clock. The server confirms who is glowing, with no extra messages for individual beats.

Reserve each earlier mover’s starting point during the movement pass. A Healer following a Fighter must leave room for the Fighter to settle back against a spider during contact. Without that check, one join order let the pair tunnel through the creature. Existing attack and bite order stays intact. After bites, [Care](../game/care.gd) selects an aligned, injured, connected target using current geometry and active input. A direct self request only affects the sender. P interrupts pressure, including a third party approaching either participant. Disconnect ends care even during the dangerous logout grace period. Recheck the wound and cost every simulation tick. Two helpers finishing the last wound together pay only for what remains.

Continuous care uses the changed-state checkpoint every 15 ticks. A raise immediately checkpoints both characters individually. The existing cross-file crash limitation applies. Recovery time, cooldowns and injuries survive shutdown. Pressure, self-care intent, practice patients, review, support eligibility and visual effects are ephemeral. A significant recent bite and substantial restoration can add the healer to the same death-time ledger as a hitter. See [tuning](economy.md). No proximity awards and no extra bundle.

## 0.35 · Continuous travel

Use the same build for both clients and the server. The creature block now packs nine 32-bit values per actor in stable roster order. Point and facing stay at Godot Vector2 precision. Health and alert round-trip exactly, and presentation timers use single precision on the client. Simulation and damage calculations remain on the server. Snapshots append shirt, pants, boots and hood at player indices 21–24. Remote appearance changes only when equipment changes. The reliable ledger owns the local preview and discovery history. Terrain batch edges have no effect on interaction, hearing distance, danger or checkpoints. The bridge test sends both clients over the water, checks speech and visibility, raises a staged light fall and rejoins on the far bank. Names are still trusted and full-world replication still needs work before public hosting.
