# The online world · 0.36

[Host guide](host-guide.md) · [Player guide](player-guide.md) · [Architecture](technical-architecture.md) · [Measurements](playtesting.md#036--the-online-world)

One headless server holds the world. Players sign in with accounts and own their travelers. Traffic is encrypted. The server decides everything that matters, and the world keeps running when any player, the host included, leaves.

## Running it

| You want | Do |
| --- | --- |
| Solo play | F5 in Godot. Uses `user://clearing-v1.json` only. |
| Two windows on one Mac | Double-click Kettlewick.command. A development server on 127.0.0.1 with Mara and Thorn signed in automatically. |
| The real server from source | Host Kettlewick.command. The Terminal window is the admin console. |
| A client from source | Join Kettlewick.command, which opens at the sign-in gate |
| To see how a crowd runs | Crowd Kettlewick.command: one window with others who aren't real, no server, nothing kept |
| To stand in a big battle | Battle Kettlewick.command: a server of its own with bots, the real game in the middle, how smoothly it runs, and how many figures this computer can draw. Nothing kept |
| Friends over the internet | The packaged server on a VPS or an always-on computer, and the packaged clients. See the [host guide](host-guide.md). |

Manual commands from game/ after import:

```sh
godot --headless -- server dev stop=/tmp/close-dev
godot -- client quick=Mara
godot --headless -- server
godot --headless -- admin invite
```

`server` takes `data=DIR`, `port=N`, `address=IP` and `stop=FILE`. Creating the stop file makes the server save, back up and quit. `client` takes `address=`, `port=` and, against a dev server, `quick=Name`.

### Keep the worlds apart

| World | From source (user://) | From a package (beside the program) |
| --- | --- | --- |
| Solo F5 | clearing-v1.json | not used |
| Development server (`dev`) | dev-world/ | world-data-dev/ |
| Real server | server-world/ | world-data/ |
| 0.32–0.35 saves | shared-v1/, friends-v1/ | not read |

On a Mac, user:// is `~/Library/Application Support/Godot/app_userdata/The Clearing/`. Development mode refuses any address but loopback. It allows open registration with cheap password hashing. On its first start it gives each shared-v1 traveler an account of the same name with the password `kettlewick-dev`, using copies. The real server never claims an old traveler by name. The host imports each one onto a chosen account (host guide section 9).

## Connecting

1. **Transport.** ENet over DTLS on UDP 32732, and on the ports after it when there are more [doors](#doors). The server has a self-signed certificate in world-data/identity/. A client built with the host's connect.cfg trusts only that certificate. Without one, the client pins the certificate it first sees, like SSH, and refuses a later change. Plain UDP is refused.
2. **Hello.** The first message carries the protocol number and game version. A mismatch gets a plain-language "ask your host for the matching download". The welcome reply carries the server's name, message of the day and registration mode, never private data.
3. **Sign-in** happens inside Godot's SceneMultiplayer authentication. No game message is accepted until it completes. The options are login, register (with an invitation unless the host opened registration), recover (with a host-issued code) and resume (a 12-hour token, used for quiet reconnects). Passwords use PBKDF2-HMAC-SHA256 with a 16-byte salt and 600,000 rounds, hashed on worker threads: as many at once as there are cores beyond two, one at least and six at most. Whoever could not have their turn within 20 seconds is asked to try again in a moment. Unknown accounts take the same time as wrong passwords and get the same message. Five failures lock an account for up to 15 minutes. Each address gets 8 attempts a minute. All addresses together get 120 passwords a minute, or as many as the computer can check if that is more. A good token counts against neither (0.87). IPv6 addresses share a limit per /64.
4. **Characters.** The account sees only its own travelers. Names are unique across the server regardless of case, and [nobody can take the name of somebody in the game](decisions.md#1-january--names-that-are-spoken-for). That is asked when a traveler is made and never again. Entering checks ownership against the account id stored inside the archive.
5. **One place at a time.** A second sign-in to the same account closes the first with "You signed in from another place". The new session takes over the same body, so nothing is duplicated.

The client reconnects quietly after a loss using its resume token, for three minutes, and after a restart of the server as well (0.87). The server keeps only the SHA-256 digest of each token, in `sessions.json`: four to an account at most, good for twelve hours from the last use. Signing out, a new password and a paused account end them. The file is in no backup, and a restore sets it aside.

**Who is about** (0.87). `S_ROSTER` holds every name and is sent on coming in and when somebody opens the page. In between `S_CAME` says twice a second who has come and gone, and `S_SHARES` tells a traveller when their own shares have changed.

## Authority and limits

Every client message is untrusted. Steering is a small fixed packet: a sequence number, a finite heading no longer than one, and the bow. Commands are short JSON arrays with at most six plain values. The server spends a per-session budget on both, refilled by the clock, so a server that runs slow doesn't take honest players for a flood. Repeated floods end the session. Authentication messages are limited per connection, must be valid UTF-8 and stay under 2 KB. A refused connection is dropped within half a second, and further messages cannot delay that.

Movement, contact, damage, Balance, care, raising, possessions, purchases, clothing, discoveries, experience and sharing all run on the server. Clients predict only their own movement and replay it on correction (below).

## What each player receives

They are told twenty times a second of travellers, creatures, residents and what lies about within 50 m. [picture.gd](../game/picture.gd) says how, and [album.gd](../game/album.gd) is what a client makes of it. The typical message is 300 to 500 bytes, and a round is never more than two datagrams.

- **Who somebody is** (name, body, face, clothes) is said once, reliably, and again when it changes. After that they are a number and a place, 9 bytes, with a few more while they are hurt, swinging, healing or drawing a bow.
- **By squares of 16 m.** Whoever is in one is written down once a round, and everybody who can see it gets the same bytes. A square across the 50 m line is gone through one by one, so nobody hears of anybody further off.
- **What has not changed** is told every fourth round, so a lost message is soon made good.
- **When there is more to tell than fits,** those further off are told of less often. The nearest squares keep their twenty times a second longest. The client shows whoever is told of less often a little further behind, so that they still walk smoothly.

Private ledger changes go only to their owner. The player list carries names only: no positions, Health, profession or level. Since 0.47 it also carries the account’s own friends list, to that account alone. Speech reaches 16 m. Somebody who is a small light gets the whole picture in the old form, which is little.

## Doors

A door is a UDP port with a thread of its own ([door.gd](../game/server/door.gd)). It does the encryption, reads who steers where, and finishes writing what each of its people is told, while the world goes on. The world hands it one [board](../game/picture.gd) a round, the same for everybody, and never touches that again.

- **One door for every hundred of `max_players`,** or as many as `doors` in server.cfg says. With one, everything is on the port as before.
- **Everybody knocks at the first.** If there are more, the welcome says which one has the fewest people, and the client goes there before it signs in. If that port is shut somewhere on the way, it comes back within five seconds or so and stays at the first.
- **Why.** Godot's encrypted socket goes through every client it has for each packet that comes in. A bare server with 400 people on one port, sixty packets a second each, could not keep up. Four ports with a hundred each took half a core together.
- **To a client nothing is different.** It uses Godot's own SceneMultiplayer. Only the server's end is ours, and it answers in kind.

## With too much to do

1. Above 13.5 ms a step the server thinks less often of creatures that have nothing on their mind: twenty times a second and not sixty, which is as often as anybody is told of them. Creatures that are after somebody, or know that somebody is there, are never slowed.
2. Past that the world runs slow for everybody and nobody is cut off. It runs at most two late steps in a row and then looks after the network again.

## Saving

The [archive format](technical-architecture.md#local-persistence) is unchanged, with an owner id added. Characters are saved every 0.25 s while changed, not all on the same step, and at once on significant events. Since 0.79 they are written by a thread of its own ([scribe.gd](../game/server/scribe.gd)). The world hands it the whole traveller as they stand and goes on. If two saves of one traveller wait, only the newer is written. A clean stop, leaving and any reading back wait until the thread is done. A crash loses what was still waiting, some thousandths of a second as a rule. `status` says how many wait. [What a power cut can cost](technical-architecture.md#a-server-that-is-let-down).

Accounts and invitations write through the same verified temporary-file, rename and fallback scheme. A write is confirmed by reading back its length before the old copy rotates, so a full disk cannot replace a good file with an empty one. A lock file stops two servers sharing one world, and a thread of its own keeps it fresh. Backups run at start, at a clean stop and every 6 hours, and each is verified before old ones are pruned. The world doesn't wait for them (0.87).

**Why files and not SQLite yet.** Godot has no built-in SQLite. Adding a GDExtension brings native binaries for every platform, a new build dependency and its own upgrade path. With one server process, some accounts and per-character archives, atomic files are simpler to back up, inspect and move. They also survive crashes and reuse the tested archive migrations. SQLite becomes worthwhile when two characters must change in one transaction: trading, a shared bank, durable floor items or an audit trail. Keep vault.gd the only storage interface so that switch stays contained.

## Sharing and rescue

See [decisions](decisions.md#036--the-online-world) for the design. [Sharing](../game/server/sharing.gd) is server-only. A share is one-way and diverts 10% of each of the sharer's actual awards to the recipient. The recipient must still be able to learn from that creature, so nothing is created and nothing can be farmed passively. Recipients hear nothing about the sharer's position. Sharers hear when the recipient falls, rises or returns home. After 180 seconds online together, a fall also brings a coarse region 20 seconds later. Sense gives the same region on request, after 6 seconds, at most once a minute. Toggles stay fast enough for share-unshare signals but are capped against floods, and the cap survives leaving and rejoining.

## Earlier shared-world notes (0.32–0.35)

These sections still describe prediction, encounters, care and archives. Where they mention names reopening saves, private networks, full-world snapshots or Tailscale, 0.36 replaces that with the design above.

### From cursor to contact

[Coast](../game/coast.gd) samples the same camera-relative heading in both modes. [Shared](../game/shared.gd) uses Godot's SceneMultiplayer over ENet with peer relay off. Reliable ordered calls carry entry, numbered actions, private ledger changes, dialogue replies and speech. Separate unreliable ordered channels carry current input at 60 Hz and full snapshots at 20 Hz. Sequence and tick checks discard stale data. A lost turn is superseded by the next heading. No client supplies elapsed time, damage, currency, position or item counts. The server releases steering after 20 missed ticks. Focus loss requests a halt.

TCP would queue fresh movement behind retransmits. A custom UDP protocol would reimplement reliable delivery and peer lifecycle. Explicit snapshots let the client replay unacknowledged input and separate private inventory from remote visuals. Their array order in World.snapshot and Prediction.accept is a shared build contract. Use matching builds. Production needs a version handshake, packed fields, interest filtering and a budget small enough to avoid fragmentation. The current server builds the same scene once under the headless display driver to reuse deterministic collision placement. It disables scene physics and input, runs no presentation loop and retains unnecessary visual resources. Extract collision generation before optimizing hosting memory.

[Prediction](../game/prediction.gd) moves immediately using the same [grip](technical-architecture.md#0117--holding-on), acceleration, drag, map constraints and body checks. The latest authoritative point, velocity and contact replace predicted state. Replay up to 60 newer inputs against the received actors. Smooth the visual residual by 22% per tick capped at 7.5 cm, snapping on initial arrival, falling or discrepancies over 2.5 m. Clients then draw every frame between the last two ticks with Godot physics interpolation. The camera follows the drawn hero in _process, so displays faster or slower than 60 Hz don't repeat frames. Jumps over 1.5 m reset the interpolation instead of sliding. The server consumes steering inputs in sequence order, one per tick, and acknowledges the newest input its position accounts for. If the next input is late it repeats the last direction for up to 6 ticks and counts that input as used. A late input then steers later guesses. Up to 8 inputs wait, and as many more as the server is ticks behind; older ones are skipped. Ticks the engine let go of are taken a little later, one more at a time ([beat.gd](../game/server/beat.gd)). Whoever stands still takes up what waits at once, down to two. The server still moves once per tick, so extra inputs gain no speed. Taking only the newest input each tick (0.36.0) let moves and acknowledgements drift apart under bursty delivery. A display drawing 75 frames a second then corrected by a whole step several times a second. Guesses can change direction a tick or two later than the client. A lost death update can briefly leave a predicted body in the way. Arcs and hit reactions use confirmed cooldown and flash. This adds latency to the swing but avoids a second, phantom attack. No server rewind.

[Companion](../game/companion.gd) starts about five ticks behind the latest sample, interpolates positions and holds at the end of the buffer. Teleports over three metres reset the buffer. Distant actors skip posing after 35 m. The name determines a subtle material tint. Worn cuts and circlets come from the ledger. Hover reveals a name. Creature positions update directly at snapshot cadence.

**Solid travelers.** Reject a step that moves closer inside 0.78 m. A blocked traveler retains forward effort. When a saved spot is occupied, search nearby rings for free space. P selects the nearest other body closer than 1.32 m, checks 15 intermediate positions against scenery and third parties, then exchanges both positions and checkpoints both. Each keeps their own velocity and steering (0.59.1), so whoever ran up behind runs on in front. Care and a bow held up end for both. Each participant has a two-second cooldown. Fallen bodies are solid and can be pulled. The puller must be standing. No consent prompt in this trusted trial. Server iteration order can favor the earlier arrival. Test crowded corners, repeated pulls and blocked exits before extending this rule to rescue.

## One encounter

[World](../game/world.gd) advances at 60 Hz even when empty. It shares the same obstacle arrays and seven creature slots across the travelers. The slots refer to habitats throughout respawns. The solo and shared paths use [Encounter](../game/encounter.gd) to prepare motion and Balance, advance wildlife, resolve contact, strike and bite. In shared play, everyone moves first, wildlife advances once, all eligible swings resolve, then each surviving spider can bite its current target. A simultaneous lethal hit resolves in server iteration order. The existing cadence, passive foraging, randomized dens and return timers stand.

A spider initially chooses the closest eligible living traveler in awareness and wake range. It keeps that target inside the leash and give-up distance. A successful interfering hit redirects attention without resetting bite timing. On loss, choose another eligible target or head home. Full recovery at home clears participation.

A successful hit records the attacker's name and tick. At death, each still-present hitter within 12 m (9 m before 0.57) whose last hit was at most 600 ticks ago receives one ordinary [diminishing award](economy.md). A miss or proximity alone earns nothing. A rat has one Health, so only one traveler gets rat credit. Roll the finisher's independent loot stream exactly once. One serial identifies the resulting bundle for its 90-second lifetime. Gathering atomically removes all eligible nearby bundles within 4.75 m in the server event loop. The first valid command wins. No reserved drops or persistent floor items.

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
