# Decisions to preserve

**Creator direction · Cooperative discovery.** [The Tidal Gate](art/concepts/README.md) is the primary reference for shared puzzles. Design for players to exchange knowledge, act together and see a shared result. Use the [current character sheets](art/concepts/README.md#character-sheets) for likeness across all seven peoples.

| Topic | Decision and reason |
| --- | --- |
| Collaboration | The creator wants candid technical and creative pushback. Test risky assumptions cheaply on the actual target hardware. |
| Scale | Build for a small community of 20–100 concurrent players. Thousands remain an aspiration pending measurement. |
| World | Original cooperative fantasy with warmth, absurdity and philosophical darkness. Exile is a possible theme. Geography and hidden knowledge carry value. Solo onboarding gives way to meaningful group dependence. Any PvP would be consensual. |
| Prototype geography | Keep systems and reusable assets independent of the current map. Kettlewick, Gullcross and their surroundings may be replaced when the creator designs the [game world](vision.md#the-prototype-and-the-game-world). |
| Camera | Fixed 34° downward pitch, 25° vertical field of view. The old 55° orthographic view looked too overhead. The player stays centered, so occluding trees and arches remain solid. |
| Movement | Mouse or trackpad toggle, continuous directional steering, variable speed, inertia and manual braking. Positioning is a learned skill. |
| The canoe’s glide | Stays as it is: up to 4 m/s, slow to gather way, about 21 m of gliding after letting go, a turn in an arc. The creator, after paddling it on the Mac on 28 December: "the canoe glide was perfect. You hit that out of the park." The numbers are the first six in [glide.gd](../game/canoe/glide.gd). The paddle, the torch on the water and walking through the canoe on the bank are still open. |
| Combat | Fixed cadence while affordable, cost on a miss, defense tied to current Balance. Mild grip reduces accidental sliding, [wider since 0.117](#2-january--holding-on) and for healing too. Centering or turning well away releases it. Preserve the difference between coast and brake. |
| Progression | Uncapped growth, a substantial veteran advantage and scarce numeric feedback. Switching lessons redirects future gains. Complete untraining is costly. The proposed 30% and whether it applies to experience or ranks remain unresolved. |
| Art and UI | Painterly realism, recognizable silhouettes, orange mantle (earned from 0.35). Corner HUD, chat and equipment ideas are documented in [art](art.md). Preserve the approved 351b606 environment direction. No starter bag. Keep clothes simple and replaceable on a common skeleton. |
| Toolchain | Standard Godot 4.7.2 on Mac and Linux. Coordinate upgrades to avoid surprise scene migrations. GitHub main is the shared playtest source. |

See [vision](vision.md) for longer-term systems and [combat](combat.md) for experimental values. Treat design proposals separately from implemented behavior.

## Creator direction: making should be engaging in itself

23 December. The creator's "only push back" on the [crafting specification](crafting/README.md) was to build engaging mechanics wherever possible, "such as a fishing mechanic that's engaging". Each craft therefore gets [a game of its own](crafting/play.md), played with the steering everyone already knows, and must pass six tests before it ships.

**Taken as agreed, not said in so many words:** the [eight suggestions](crafting/README.md#decisions) in that specification, since the creator objected to nothing else. Among them: Travellers may learn every craft, but gear kept for life needs work from three accounts; a cage lantern replaces arrows in the first proof; neglected gear gets slightly worse and never breaks.

## 0.30 experiments

* Use a ruined malt house beside the road for the first hunt. Spilled grain leads to five small targets. An open southern threshold preserves the fixed camera. Keep the road peaceful for a traveler who never enters the yard. Avoid adding collision to decorative rubble.
* A local font provides care between trips. Press E inside 2.75 m while no living enemy is alert. Steering or renewed pursuit interrupts it. Falling offers a return to spawn at 25 Health with gear intact. This stops the expedition without settling future rescue or experience penalties.
* Keep practice hidden. Gain the ceiling of base reward times the positive remainder of 1 minus practice divided by the species limit. Rats give up to 12 and stop at 180. Spiders give up to 40 and stop at 960. Those are teaching limits for two encounters. There is no character level. Practice improves font recovery from 8 to 12 Health per second over the first 180 points. No automatic field healing, offensive bonuses or permanent class choices.
* A rat has one Health. Five bites in a crowd cost more than one rat alone. Base bite damage is 5 every 1.65 seconds after a 0.85 second warning, modified by Balance, defense and exposure. Spider timing is unchanged. Repopulation takes 26 seconds for rats and 45 for spiders, with the traveler more than four metres away from the den.
* Practice arrives at defeat. E gathers bundles within 4.75 m for 90 seconds. Each rat provides barley with a 25% chance of a second unit. Each spider provides silk with a 50% chance of another. One cape and one circlet are guaranteed on their respective first kills and can drop again if left to expire. Supplies have no vendor or crafting use yet.

All quantities and the link between practice and local care are prototype tuning. Evaluate the reward cadence and cost of withdrawing before adding trainers.

## 0.31 · The First Settlement

The creator approved 0.30 movement, combat and art as the baseline and requested persistent condition and scarcity. Keep the old camera, collision response on existing routes, solid scenery, swing arc and commitment timing. Kettlewick occupies the western meadow. The open-front inn lets the player enter the same shared space without a camera cut. Rooms behind closed cottage doors remain scenery.

Prototype choices include a one-time inn payment, two lessons, local well care, six residents and cosmetic equipment. Keep distinctive garments with makers. Ordinary creatures teach first and occasionally yield a relevant material. [Tuning](economy.md) records the adjustable values. Test whether players can afford a first purchase and still enjoy the return journey without a guaranteed drop. Leave Spirit, player rescue, resurrection and networked ownership for subsequent trials.

## 0.31 follow-up · Wildlife and camera study

Bristlebacks notice travelers within 5.25 m, up from 3.1 m. Preserve their speed, wake delay, leash and bite cadence. The road now rewards continuous movement. The granary is a quiet place to learn steering. Rats forage within about 0.72 m of their nests and never pursue or bite. Keep swing reach, experience and drop odds unchanged. The original project model now uses one-third scale, a narrower muzzle, reduced ears and eyes, a lower back and a tapering bare tail.

The creator preferred the diagonal. Use 30° at launch and keep V for comparison without rotating the map. The 30° view exposes roof depth and still gives a good view of Orris. At 45° side walls take up more of the inn opening. Compare on foot before committing. A future test could extend one shop into a walkable room through a real doorway, with the camera-facing wall permanently cut low. Keeping its floor and occupants in the same scene preserves continuous movement and shared sightlines. No new interior transitions in this revision.

## 0.32 · A Shared World

**Creator decision.** The full 0.31 slice is accepted. Travelers must be solid and able to block paths. Leave ordinary bump contact available for healing.

**Trial.** P pulls a nearby traveler into an exchange of positions. A swap preserves the occupied pair of spots and needs no extra destination beyond the other traveler. It can still move someone against their wishes. Evaluate consent, repeated pulls, tight groups and interference around danger before a broader test. No healing or player trade yet.

Use the [shared authority and reconnect rules](multiplayer.md) for this trial. Keep an offline character independent. Test two real people before extrapolating from simulated latency or adding a persistent public service.

## 0.33 and 0.34 · The First Healer and Character Identity

**Creator decisions.** Everyone begins as a Traveller. A profession survives changes of lesson and any ordinary untraining. Only a full reset to zero could undo it. Moonstone contact costs Spirit and personal Health. Healers can tend themselves and raise light falls. Damage determines severity. Keep the eventual experience cost of voluntary departure open for tuning. The creator requested a smaller hand stone and an injury-only red bar above the name in place of written wound labels.

**Trials.** One field lesson qualifies either role. Meet Sella after the first rat or use existing practice. Keeping Bram independent lets a Traveller defer without missing training. A single rat is a small commitment and teaches pressure, though it asks the future Healer to fight first. Compare this with a supervised helping task in playtest feedback. Confirm separately and away from the original button to avoid a double-click pledge. Leave the existing solo development reset separate from ordinary play. No new reset, untraining, advanced teacher, rescue supply or departure penalty.

The [costs and support threshold](economy.md) are original experiments. The last untruncated blow rewards facing and Balance even near zero. It can also make one unlucky bite decisive. Compare how often players anticipate the verdict before considering accumulated trauma. Keep the [archive evidence and commitments](puddleopedia.md) separate from these choices.

### 0.34 follow-up · Continuous care

The creator described steady contact healing and distinguished Clan Lord’s pulsed self-healing. The [community RankCounter adaptation](https://github.com/maxtraxv3/Macros/blob/200606f0a7c3e3a3025c0ce742488afab0e4298b/clanlord%20apps/RankCounter/RankCounter31/main.py#L1818-L1878) credits Gorvin. The original calculator was inaccessible here. Kettlewick tries continuous care for both. The creator chose additive Spirit costs and twice the personal Health drain during overlap. Actual [rates](economy.md) remain experimental. Retain distinct rescue verdicts and one payment for a raise.

Remove automatic shoulder decorations from Healers and Fighters. Preserve worn clothing, role names and the small equipped stone. [Clothing slots and access](roadmap.md) belong to 0.35.

## 0.35 · The First Expedition

**Creator decisions.** Keep Kettlewick intact, add an original coastal town and one continuous eastern expedition, preserve player cartography and keep the island unfinished. Offer separate shirt, pants and boot slots, Healer-only white shirts, ordinary Fighter clothing and a restricted mantle with a hood option. Preserve saves and earned possessions.

**Trial.** Put Gullcross south of the village to retain the northern hunt and west sea. Give it a four-way square, sailmaker and tide clock. Let an experienced traveler bypass several dens by teaching a narrow break in the thorn bank. Keep both broad routes available to every profession. A longer recovery stop or a guide should change a party’s odds without a compulsory party size.

Each traveler can learn Iri’s dye secret and tell Vey. This gives an excuse to come home and an individual clothing reward. The more valuable discovery for someone else is how to get a rescuer across safely. Test whether that advice spreads after the original travelers sign off. Avoid adding a permanent map or automatic call for help until we know where human directions fail. A distant stranded player currently needs external communication.

Keep even the old free Ember mantle. Stripping it would change an established silhouette and make a returning player wonder what else went missing. A new character earns it on return. Compare recognition of a white shirt under a mantle with a bare shirt at far zoom. All clothing remains cosmetic.

## 0.35 playtest follow-up

**Creator feedback.** Gullcross felt like part of Kettlewick. Keep the eastward exploration, farms and white shirt. Give bristlebacks room to roam and make rats slightly easier to see. The next social test should allow a friend to join from home.

**Trial.** Put 144 m of headland between the old south cut and the moved district. Keep this leg peaceful so novices can reach the shops. Use two distinct landmarks and a pass between the roads. Bristlebacks leave their dens at 1.15 m/s, pause and return on different bearings. Limit the original hunting ground to 2.75 m excursions, allow 5.4 m in the east, and notice travelers within 6 m subject to the existing den limits. Keep wake delay, pursuit speed, bite timing and damage. Rats use 0.39 visual scale with unchanged collision, reach and rewards.

### Rescue communication for discussion

**Creator recollection of Clan Lord.** Command-click on Mac or Control-click on PC selected another character. The player list offered another way to select someone. Hotkeys started and stopped experience sharing. Sharing could reveal that someone had fallen and eventually suggest a broad area such as “in an eastern forest”. Mystics could locate people precisely. Players invented a distress signal by repeatedly sharing and unsharing when speech was impossible.

**Proposal only.** Keep selection separate from steering and striking. Test both selection methods with an opt-in relationship before changing experience rewards. Decide who hears a fall when the link goes only one way. A delayed area clue could leave enough uncertainty to reward a guide. Reserve finer location for a future profession. Try the improvised signal with two players before adding a dedicated help action. Rate limits or silently coalescing repeated changes could erase it. Avoid paying experience per toggle or publishing a live location in a player list. No sharing, fall broadcast, locator or new selection controls shipped in this pass.

0.36 implemented an interpretation of this. See below.

## 0.36 · The Online World

**Creator decisions.** A friend on Windows and the creator on a Mac join one persistent world over the internet, with no Godot, VPN or networking knowledge. The world outlives any client. Accounts replace names as identity. Existing saves and possessions are preserved, and nobody can claim a character by name. The budget stays near zero, with no purchases or public exposure without approval. There is no Mystic yet, but the room for one is kept.

**Engineering choices.**

- **Transport.** Keep ENet and add DTLS with a per-server self-signed certificate, distributed in connect.cfg. There is no certificate authority or domain to buy. A client without the file pins on first contact, like SSH. The weakness of that first contact is documented in the [host guide](host-guide.md).
- **Authentication.** Use Godot's SceneMultiplayer authentication stage, so unauthenticated peers never reach game code.
- **Passwords.** PBKDF2-HMAC-SHA256 at 600,000 rounds, built on Godot's HMAC and checked against RFC test vectors. Argon2 or bcrypt would need a native extension, and this is the established standard that is available.
- **Registration.** By invitation code from the host's console. Recovery is a host-issued one-time code. No email.
- **Storage.** Atomic JSON files behind one storage interface, not SQLite yet. See [multiplayer](multiplayer.md#saving) for the trade-off and the point where SQLite earns its cost.
- **Replication.** Per-viewer snapshots within 50 m, packed binary. That fits 10 players easily. The spatial grid and shared row encoding came with [more people at once](#25-december--more-people-at-once). Deltas are still to do.
- **Hosting.** Recommend a small Linux VPS for the always-on world, and rehearse on the Mac. A sleeping laptop cannot keep the world alive, and home hosting means opening a port. Packages exist for Linux (x86-64 and ARM), Windows and Mac servers, so the world can move.
- **Clients.** Unsigned and ad-hoc signed for the private playtest. Signing and notarization cost money and can wait for a wider audience.

**Sharing experiment (prototype tuning in [sharing.gd](../game/server/sharing.gd)).**

- **Share.** Select with ⌘/Ctrl-click or the player list. S shares and U unshares, or use /share and /unshare. Selection never moves, strikes or heals.
- **Cost.** A share diverts 10% of the sharer's own awards to the recipient, for at most 5 recipients. The diversion happens inside the existing death-time contribution ledger, so it applies equally to Fighter hits and Healer support credit. Sharing creates no experience. If the recipient has outgrown that creature, the sharer keeps the portion, so a veteran can't be fed by shares from rat-killers. A share pays nothing on its own, so passive sharing earns nothing. Fractions carry over, so small gains are not lost.
- **Direction.** The sharer pays and the sharer hears. They learn when the recipient falls, rises or returns to the font. The recipient learns that someone started or stopped sharing, which is also the channel for improvised signals.
- **Place.** After 180 seconds online together, a fall also brings a coarse region 20 seconds later, such as "out in the eastern fields". Sense gives the same on request, after 6 seconds, once a minute. Six regions cover today's map. They are prototype map data in one function, `Sharing.region`, to replace when the final geography arrives. There are no coordinates, markers, arrows or teleports. Finding someone still needs description, landmarks and a guide. Finer location is reserved for a future Mystic.
- **Distress.** Toggles are not coalesced. A fallen player can share, unshare, share, unshare with 0.2 s between toggles and up to 14 in ten seconds. Fallen players can also still speak to anyone within 16 m.
- **The player list.** It shows online names and who you share with. It never shows location, Health, profession or level.

**Open questions for playtest.** Is 10% enough to feel like a gift without becoming a tax? Should recipients be able to refuse a share? Today anyone can share with anyone, which also lets a sharer sense a stranger's region after three minutes. Is three minutes the right time to mature? Does the S U S U pattern emerge without being taught?

## 0.37 · Characters

**Creator decisions.** Player models are the priority. A new human and a female elf, both original, share one skeleton and the six clips. Heads are slightly larger than life, MMO style. The elf's ears are large and point sideways so they read at play zoom. Her hair is silver. Every garment keeps its identity and gets a cut per body.

**Implemented choices.** Characters are built by script from pinned CC0 MakeHuman inputs (tools/), never hand-edited. One merged mesh and one material per character, with colour slots for skin, hair, eyes and every dye. Bodies and hair are separate pieces, ready for a character creator. Race is a solo development toggle (F7) for now; Ula is an elf resident. The old traveller's generator and outfit GLBs are retired to Git history.

**Proposed next.** A networked race choice on the character screen, which changes the character record, protocol.gd and config/version together. More hair pieces and beard on or off for a creator. A painted wear mask per garment only if the Mac review still finds surfaces flat.

**Follow-up decisions.** The creator asked for cloth that reads as fabric, leather that differs from cloth, and a hood whose brim sits on the brows and shades the face. Implemented with one character shader (surface kind per slot, a generated 256 px weave and grain texture, pattern fixed to the bind pose) and a baked face shade when hooded, so it stays one material and adds no draws.

**Dwarf follow-up.** The creator requested both dwarf bodies and beards for men. The male dwarf wears a full beard by default. Existing human beard choices are unchanged. Both dwarves use the same bone hierarchy as the human and elf, with shorter limb lengths, their own shared animation library and distance-based stride lengths. This keeps the solo body switch independent of simulation, saves and the network. See the [build notes](traveler.md).

### 0.37 follow-up · Halflings

**Creator decisions.** Add male and female halfling models that meet or exceed the human and elf, and improve the workflow that made them.

**Implemented choices (prototype tuning, open to change).** Heights of 1.12 m and 1.07 m with a human-sized head, adult faces, curly hair, small pointed ears and boots. Halflings have their own skeleton and clips rather than scaled human ones. The workflow refinements were first limited to the halflings, so the approved human and elf stayed byte-identical. Body choice stays a solo development toggle (F7). Movement speed, melee range and collision are the same for every body; only what is drawn differs. The elf's stride constant was corrected by 3.5% so her feet stop sliding; her model is untouched.

**Creator decision, after seeing the halfling report.** Apply the same refinements to the human and elf, then merge to main. Done: human, elf and halflings are built the same way. The elf in a mantle now sits 1–2% over the 12k triangle budget; whether to thin her is open.

**Creator decision.** Remove the residents' primitive hats. Done in neighbors.gd; nothing replaces them yet.

**Merging with the dwarves.** The dwarf pair was made on main while the halflings were made on a branch. Both are kept. One generator builds all six bodies and one set of tables in character.gd drives them in the game. The dwarves keep their first cut: the refinements are switched off for them, so their models are exactly the ones reviewed on main. Refining them is the creator's call.

**Proposed next.** A networked body choice (character record, protocol.gd and config/version together). A halfling resident. Whether small bodies should ever differ in play is a design question for the creator, not an engineering default.

### 0.36.2 · Race on the live server

**Creator request.** Publish client and server builds as GitHub releases, and let players change race on the live server with F7.

**Implemented choices (prototype, open to change).** F7 online sends a request; the server checks the name against Wardrobe.BODIES, stores it as `body` in the traveller's record and sends it to everyone nearby in the snapshot row (one byte). The choice persists across sign-out and server restarts. It is cosmetic only: movement, reach and collision are unchanged. There is no cooldown beyond the normal command rate limit, and a fallen traveller can't change. Records without `body` load as human. Solo F7 is unchanged and still not saved. Protocol 3 and version 0.36.2 change together, so 0.36.1 clients are asked to update.

**Proposed next.** Move the choice to the character screen when a character creator exists, and decide whether a live race change should stay available once it does.

## 0.36.3 · Training Ledger

The creator wants NPC pickup, portable activation, separate progress, limited lessons, profession gates and a capped public path to physical training. A lesson is the material you carry. A rank is a permanent improvement. Only removing the lesson forfeits partial progress.

Initial prototype choices were three slots, two ranks per visit, four ranks of Fitness and grouped instructors. See the revision below. [Combination weights](economy.md#instruction) are original tuning informed by the community calculator. Try one full renewal cycle before deciding whether to add capacity equipment or distant experts. Watch for players banking an entire lesson before their first visit.

### Revision · Lessons and discovery

The creator wants to hide partial progress and lifetime ranks. One set of training materials covers several lessons. Show completed and remaining lessons for that set only. Name the exhausted skill and discard overflow and subsequent gains until the player activates another set.

Prototype tuning gives Kest five, Orla six, Bram seven, Ena eight and Tovin nine lessons per set. Fitness ends at seven. Fighters who already collected Vanguard retain access. Bristlebacks now teach through 2,400 practice because the old 960 ceiling made seven lessons unreachable. This supports a full Fitness and Vanguard set together. Check the pacing before adding more powerful instructors.

## 17 December · Direction after 0.37

**Creator decisions.** Stop spending on character and enemy models for now. The current models are good enough for development. Catch up on character progression, enemies, exploration and the world. The current world layout is unsatisfactory. Rebuild it more in line with the Clan Lord maps in `docs/maps` ([taken out since](#24-december--clan-lords-own-work-taken-out)), especially the area around the main settlement, without making an exact copy.

**Creator idea, not yet a decision.** Set the game in the same world or island chain as Clan Lord, hundreds of years earlier, building on Puddleopedia's lore as a prequel.

**Proposals from the [0.37 review](review-0.37.md), awaiting the creator.** A prequel in spirit with our own names, kept in data so they can change in one edit. The six wardrobe bodies as the development standard. An adjustable departure cost. The town and the walk east as the first region, at about 1.2 km square, built in grey first on a tiled map. Placeholder shapes for new creatures. See the [roadmap](roadmap.md).

### Follow-up, same day

**Creator decisions.**
- **Our own world.** The game is inspired by Clan Lord and not set in it. No prequel in name. Places, peoples and creatures get original names, kept in data files.
- **A frog people replaces the Thoom.** No new character work now. The Thoom concept sheets stay as history. The highland and feline peoples still need our own names.
- **The 12k triangle budget was too conservative.** The creator reports a stable 60 FPS on the M1 Air with everything in the build, including the two trial bodies at 25–30k. Treat 12k as retired. A new budget should come from a crowd test of twenty or more characters on screen, not from one character alone. Not yet measured.
- **Roadmap condensed** to The New West, Things That Live There, Teachers and a Shared Discovery, Makers and the private alpha. Creatures include recoloured variants of differing strength. Makers begins as a map of the whole profession system. See the [roadmap](roadmap.md).

**Agreed working rule.** Large milestones are split into checkpoints that reach `main` with a Mac route. Dressing the world is ongoing creator work in the workshop, not a milestone.


## 0.38a · Stakes and plain-text content

**Creator intent, as given for this checkpoint.** Being raised by a Healer costs nothing. Choosing to depart costs progress toward what you are learning. Completed lessons are never lost. The deficit can go below zero, down to a floor. Residents' words, items, teachers, creatures and all place, people and creature names should be editable as plain text with a check that catches mistakes.

**Implemented, prototype tuning.**
- **Data files.** [game/data](../game/data) holds names, residents, teachers, items and creatures as JSON. JSON because Godot reads it without add-ons and reports the line of a syntax error. [content.gd](../game/content.gd) reads each file once and returns plain dictionaries; whole numbers stay whole. A mistake stops the world from starting and is named by file and entry ([how to edit](data-files.md)). Internal ids and saves are unchanged. The map, scripted replies and profession curves stay in code.
- **Departure is a hidden debt.** Departing adds experience owed. Every later gain (own kills, Healer support credit, incoming shares) pays the debt before it counts toward a lesson or saved practice. Paying the debt does not advance practice, the single counter that every creature's teaching limit is measured against, so the cost is time, not a share of what a creature can teach. Completed lessons and Health, Balance and Spirit are untouched. A Healer's raise never adds debt. An exhausted set still pays the debt from gains that would otherwise be wasted.
- **Amount.** Half the cost of the next lesson in the skill being trained, or in the most advanced skill if nothing is in training. A traveller with nothing trained owes a flat 12 (one fresh rat). The debt is capped at one next lesson (for the untrained, at 12). A departure never lowers an existing debt. All three values live in [teachers.json](../game/data/teachers.json); 0 in the fraction or the cap turns the cost off.
- **Feedback.** One line on departing and a different one once the debt is paid. No numbers anywhere: teachers, the ledger and the record sent to clients don't carry the debt. It lives only in the solo save and on the server.
- **Sharing.** Shares are taken from the earner's gross gain, as in 0.36. The earner's own debt is paid only from what they keep, and an incoming share pays the recipient's debt first. A share can't create, remove or move debt, and a companion who has outgrown a creature still can't receive from it.
- **Versions.** Traveller archive 8, protocol 5, version 0.38.0. Archives 2–7 load with no debt.

**Not decided.** Whether the amounts feel right, whether the untrained flat amount should exist at all (a first lesson would otherwise set it), and whether a Healer's raise should later give something back. Needs a Mac playtest of falling, departing and earning it back.

## 0.38b · World workshop

**Creator intent, as given for this checkpoint.** The creator builds the world personally, in the stock Godot editor and without code. Judge by how quickly a non-programmer can build and change a tile. The server loads the same tile as plain data and builds no visuals for it. 0.38c uses this to build the west and retire the current map.

**Implemented, prototype.**
- **Tiles.** 64 m squares on the existing east/north grid. A tile is a scene named for its grid place (`8_8.tscn` covers east and north 512–576) with its origin at the south-west corner, so north is up in the Top view. No editor panel or dock; the only helpers are editor-only previews drawn by the tile and prop scripts (ground, dimmed neighbours, a frame, footprint rings) and a 1-second check for repainted pictures. The example 2 × 2 block sits at 512–640 m east and north, about 250 m beyond the old map's eastern edge (266 m). It is reachable by F9 in solo play and `--workshop`; it has no walking connection to Kettlewick.
- **Props.** `game/props/<category>/<name>.tscn` with `props.json` listing id, path, footprint, walk_through, triangles, source and licence; the game fills in everything except source and licence and refuses to start while those are empty. The footprint is measured from the bottom 12 % of the model (0.1–0.5 m), rasterised on a 25 cm grid and fitted per connected patch: one circle for a round base, a row of circles along anything longer than 1.6 × its width. A prop's own Footprint children replace it; Walk Through removes it per copy. Starter shelf: three rocks, the arch, the fir, a pine grown by the Kettlewick tree code and a dry-stone wall laid from wall.glb, all existing original project work (no new third-party assets).
- **Ground.** Two 128 × 128 PNGs per tile, half a metre per pixel, top = north. Six colours (grass, earth, cobbles, sand, water, cliff), read as the nearest; water and cliff block. Height is grey, 0–4 m, sampled on 1 m posts (water 0.45 m lower, cliff 1.4 m higher); posts on a shared edge are averaged so there is never a step. Blocking is circles on the edge pixels of water and cliff, as the old coast is lined with rocks, so the same motion code applies. Half a metre is a traveller's width; finer would quadruple the painting for detail the camera cannot show. Painting in Godot itself would need a plugin or a custom panel, which this checkpoint excludes.
- **Markers.** Den (creature id and count 1–12), resident (id), region (names.json key) and arrival, with Inspector dropdowns read from the data files. Dens append creatures after the existing 14 actors and follow the existing rules; workshop bristlebacks patrol 5.4 m like the east dens. A resident placed by a marker stands there instead of their `place` and is solid on the server. Every point on the tiles takes the nearest region marker; elsewhere `Sharing.region` is unchanged.
- **Bake.** One JSON file per tile in `world/baked` (ground letters, heights in centimetres, circles including the traveller's width, markers, and the input hashes). Written automatically on F5 from a source checkout when a scene, picture, prop or neighbour changed, and by `godot --headless -s world/rebake.gd`. Never from an exported game or pack. The workshop suite fails if a committed bake differs from a fresh one.
- **Streaming.** The client places a tile once it is within 72 m (loading starts at 104 m in the background) and frees it past 136 m. The widest view at maximum zoom reaches about 44 m on flat ground and 63 m in the worst case worked out by the test (21:9 window, standing 4.45 m above the lowest ground). A flat green underlay stands in beyond the built tiles.
- **Online.** Protocol 6 and version 0.38.1. The hello carries a SHA-256 over every tile's gameplay data; a client with different tiles is refused with "This game's world tiles differ from the server's…". The server logs its tile count and the first 12 characters of that check at start.

**Open questions for the creator.**
- Is 64 m the right tile for building by hand, or would 32 m tiles be quicker to fill and review?
- Is painting in an outside app acceptable, or is the round trip (save, look in Godot) the slowest step? A Godot painting tool is the obvious next helper if so.
- Should cliffs be painted (as now) or placed as props with their own height?
- Should residents placed on tiles keep their old `place` as a fallback when a tile is removed? Today they keep it only if the entry still has one.
- How should online players reach the tiles before 0.38c retires the old map: a gate, a road, or nothing until then?
- The pine is the Kettlewick tree code wrapped as a prop. Keep it, or wait for the CC0 library being prepared elsewhere?

## 0.38c · The west in grey

**Creator intent, as given for this checkpoint.** Replace the code-built map (Kettlewick, the coast road, Gullcross, the east farms and fields, Tansy Hollow) with one continuous grey-box region of about 1.2 km square, built entirely as workshop tiles, and make it the only world for solo and online play. Grey only: painted ground, gentle height, plain blocks, markers; no new art and no new character or creature models. The point is layout, distances and navigation the creator can walk and then edit tile by tile. Discovery matters most: small unnamed things off the paths, and one good site near water kept empty for the first shared encounter (0.40). Original names only.

**Everything below is prototype tuning,** chosen by the engineer while the creator was away. None of it is a creator decision; each line can be changed in the editor or a data file.

- **Size and numbering.** 19 × 19 tiles of 64 m (1,216 m square), named `0_0` (south-west) to `18_18` (north-east), x east and y north in metres from the south-west corner, as F3 shows. The 0.38b example block (8_8 to 9_9) was redrawn as part of the region; nothing of the test valley was kept. Coordinates stay positive so file names never carry a minus sign.
- **Layout.** Sea along the whole west; cliffs along the north and south edges; a cliff band under thick forest along the east. Nothing inside is closed by an invisible line. The town, **Tallowquay**, sits on the coast with the font at 300 east, 608 north (tile 4_9). Quarters: **Brassring** (the square), **the Netting** (harbour, quay, pier, jetty, net sheds, crooked lanes) west, **Bellward** (temple yard, bell tower, grid of lanes) north, **Threadmarket** (market place and drill yard) south, **Kilnside** (malt yard with rats, workshops, the town wall and **the East Gate**) east. Farms: **Ryebarrow** north (hedged strips, a granary with rats), **Lowfold** east (fenced paddocks), **Sorrelmead** south (walled fields, a mill tower, an orchard). The east field is split by the East Road and a hedged dyke: **the Highsward** north (dry, higher, open), **the Reedsward** south (low, wet, ponds and reeds). The river **the Wend** runs north–south at about 930 east. **Gloamholt** forest lies beyond it, with Iri's clearing at its edge. The north and south shores carry their own region words.
- **Distances.** Font to the pier end about 170 m, to the East Gate about 140 m, to Tollboard Bridge about 630 m, to the forest edge about 700 m. At the top speed of 6.5 m/s the run from the font to the trees on the East Road is about 1 min 50 s; on foot through the fields with detours, two to three minutes. The town is about 280 × 220 m with streets, not a courtyard.
- **Crossings.** Three: **Tollboard Bridge** (a 4 m plank bridge with rails, 14_9, on the East Road at 608 north), **Shingle Ford** (shallow sand across the river, 14_4, at 290 north) and **Heron Steps** (stepping stones behind a thorn bank, 14_12, at 780 north, the half-hidden one). A bridge, pier, log or stepping stones prop makes the painted water under it walkable at bake time; the water either side still blocks, so its edges act as rails. The deck's height is baked too, so travellers stand on the planks.
- **Unnamed discoveries.** A ruin with an arch (north, 9_16), a ring of standing stones on the Highsward (12_14), a hidden cove under the south cliffs (2_2), a hollow in the Reedsward (10_5) and the stub of a tower on an islet beyond the pier (1_9). Nothing explains them.
- **Reserved site for 0.40.** The north-shore lagoon, tile **2_15** (about 162 east, 990 north): a ring of water with a sand rim off the north shore. No props, markers or dens; the west suite checks it stays empty.
- **Residents.** Everyone keeps their id, lines and services. Sella stands beside the font; Bram, Kest, Orla, Ena and Tovin, Orris (the Copper Kettle) and Nib the malt factor around Brassring; Vey the clothier and Tarn the sailmaker in the Netting; Ula the salt dyer on the shore south of the harbour; Wenna the field warden on the East Road past Lowfold (390 m out); Iri in Gloamholt beyond the bridge. Residents placed by markers need no `place` in residents.json.
- **Dens and danger.** 12 dens, 17 creatures (0.38b had 18 including the test valley's 4): 4 rats in the Kilnside malt yard (96 m from the font) and 2 in the Ryebarrow granary; one bristleback at the farm edge (370 m), four in the Reedsward and three on the Highsward (450–700 m), and four in and under Gloamholt (about 740–770 m, one den of two). Safer near town, more dens further east. No new creature kinds; 0.39 adds them.
- **Den spread.** A den with several creatures puts them on a small ring around the marker (rats about 1.8 m out, bristlebacks about 3.8 m), as the old rat yard's five nests were spread, so they do not stack on one spot. Rats keep to their yard (2.75 m patrol) and shuffle aside; every other creature roams 5.4 m like the old eastern dens.
- **Creature ids.** Creatures are addressed by a stable id from their tile, den name and place in the den (a 31-bit hash, never 0 or 1–64, collisions resolved in roster order), not by position in a list. Adding a den in one tile does not renumber the rest of the world. Protocol 7.
- **Names.** Every new place name is in `game/data/names.json` (one edit renames it everywhere). Retired as places: Kettlewick, Gullcross, Thornwood, Salt Head, the High road, the East farms and fields, the Far bank, the Wind pump, the Split willow and Tansy Hollow. Names were invented here and checked against the third-party reference maps; none comes from them. The product, server and app are still called "Kettlewick" (server default name, log lines, the development password, the TLS certificate name, export names and bundle id): those are internal identifiers and changing them would break existing hosts' settings, so they wait for a creator decision on the game's name.
- **Saves.** Traveller archive 9 (was 8). A traveller saved anywhere before archive 9 was on the retired map: they wake at the new font with every possession, coin, lesson, debt, profession and wardrobe item intact. Solo, development and server saves stay separate as before. The server's import of old travellers accepts archives up to 9.
- **Development jump.** F9 / Shift+F9 cycle through one marker per named region, nearest the font first; `-- --at=<region id>` starts there. Solo only, never sent to the server. The old `--workshop` flag and the "back to the old map" stop are gone.
- **Grey building blocks.** 18 presets in `game/props/grey`, drawn in code by three scripts (`block.gd`, `deck.gd`, `grove.gd` in `world/pieces`): three house sizes, hall, tower, shed, wall, hedge, fence, stall, standing stone, crops, reeds, grove, bridge, pier, log and stepping stones. Original project work, listed in props.json with source "made here". Kept in their own folder so the CC0 prop library being prepared on other branches does not collide.
- **Generator.** `tools/west/generate.gd` drew the first version of every tile from a written plan and is kept only so the plan can be read; the committed tiles are the source of truth. It refuses to overwrite an existing tile unless `--force` is given.
- **Walls are rows of circles.** Buildings, walls and hedges block with rows of footprint circles like every workshop prop. Pushing into one within about 20° of head-on stops a traveller instead of creeping along it as the old rectangle walls did; at a glancing angle it slides. Worth checking by feel.
- **Removed with the old map.** The old map's builders (east.gd, hamlet.gd, headland.gd and most of landscape.gd), its fixed places and rules (legacy.gd: the old font, start, channel, bounds, rat-yard and road rules, the old regions and bearings), the old den lists in creatures.json, and four review-render scripts that only toured old places. Old art files the builders used (meadow, timber and water shaders, causeway texture, old arch and wall models) stay in `game/art` for now.

**Open questions for the creator.**
- Is the town the right size and shape? Is the run to the forest about right, or should the east field be shorter or longer?
- Do the five quarters read as different places in grey, or do they need stronger signs (colours, heights, a landmark each)?
- Are three crossings enough, and is Heron Steps hidden enough?
- Keep or rename any of the names. They are one edit each in names.json.
- Is the lagoon (2_15) the right kind of place for the first shared encounter?
- What should the game be called, now that Kettlewick is gone? The product and server names still say Kettlewick.

## 0.39 · Things That Live There

**Creator intent, as given for this milestone.** Creatures become data: a kind is numbers plus a habit chosen from a small set in code, with two or three variants told apart by eye. Six to eight kinds fitted to the region, danger rising with distance from the font, quiet roads near town and one dangerous road further out, the lagoon (2_15) left empty. Placeholder shapes from primitives (no imported or generated models). Each kind drops one or two plain raw things for Makers. Creatures far from everyone cost little. A kill's teaching fades as the traveller outgrows the creature (the creator's original "slaughter" rule) instead of stopping at a fixed practice limit. No numbers, no levels and no con colours for players. Walls must slide; a broken script must not hide in a bake.

**Everything below is prototype tuning,** chosen by the engineer while the creator was away. None of it is a creator decision. The numbers are in [creatures.json](../game/data/creatures.json), [teachers.json](../game/data/teachers.json) and [items.json](../game/data/items.json). The dens are on the tiles. The full list with looks and places is in the [bestiary](bestiary.md) (spoilers).

**Part 0 · carry-over from 0.38c.**
- **Walls slide.** A straight row of equal circles (a house side, wall, hedge, fence, straight shore or pier edge) now pushes back as one capsule. Walking into it at any angle short of exactly head-on slides along it, for travellers and creatures alike, on the server and clients. Runs are worked out from the baked circles when the map loads, and runs from neighbouring props on one line join. The bake lists each prop's circles as a group so a house outline closes on itself. The groups are part of the tile check, so a client with other walls is refused. Corners are rounded by the circles, so nothing snags on them and nothing slips through. Tested from 5° to 85° in both directions on every kind of blocker ([tests](playtesting.md#039--things-that-live-there)).
- **A broken script stops the bake.** A tile, prop or marker script that fails to load is a problem that stops F5 and a source server, with the file named. Before, it loaded as an empty script and baked wrong data while reporting "problems 0".
- **Old art removed.** Four shaders (chimney, meadow, timber, water) only the old map drew. `causeway.png` stays: every tile's ground shader samples it.

**Creatures as data.**
- **Habits.** Six, in [encounter.gd](../game/encounter.gd): *skittish* (forages; flees within `flee_radius`, never past `flee_leash`; turns and bites when cornered if it has damage), *territorial* (0.38's bristleback: forays, wakes, chases, gives up, walks home), *pack* (territorial, and den-mates within `call_radius` who could keep after the traveller join), *ambusher* (still, half sunk and ground-coloured until close; short fierce chase), *roamer* (walks a round of 6 stops up to `loop_radius` from its den, out and back; a long chase measured from where it was), *sentinel* (stays put, turns to watch from `watch_radius`, wakes close, hits hard). Each habit's settings are listed with plain-language `about` text in creatures.json. The content check refuses unknown habits, shapes or settings with "Did you mean…", and any noticing or chasing distance of 50 m or more.
- **Kinds and variants.** Eight kinds, 20 creatures: rat (granary, barn), hare (field, dune, old jack), crab (shingle, red cove, great cove), stoat (reed, dusk), strider (grey, crested), bristleback (plain, pale, black), hound (holt, gloam) and mossback (plain, lichen, elder). The rat and bristleback keep their 0.38 models and numbers. Every variant has its own colour, all but the dune hare are at least 15% larger or smaller, and each differs in at least one thing you can watch for (flees sooner or later, notices from further, calls from further, chases further, watches from further). Names hint without numbers ("old jack hare", "great cove crab", "elder mossback").
- **Dens.** A den names a kind and optionally a variant or a weighted mix (`"rat: 2, barn_rat: 1"`). Each creature rolls its variant every time it comes back, from its id and how many times it has come back, through its own small random generator. Every peer and every replay agrees, and the spawn and combat dice are untouched.
- **Shapes.** Six new placeholder shapes (hopper, crab, stoat, strider, hound, mossback) built from the same stretched spheres as the 0.38 models, each with its own silhouette and gait: bob, lunge on a bite, flinch when struck, collapse on death. Variants are a tint and a scale on the same shape. The sheet was checked at zoom 18 and 22. The gloam hound was made darker and larger after the first render read too close to the holt hound.
- **Danger bands.** 44 dens and 91 creatures, from the malt yard rats (96 m from the font) to the elder mossback (830 m). Town and its edges: rats, hares and shingle crabs only, nothing that bites for more than 6. Farms: rats, barn rats, hares, crabs and the one farm-edge bristleback. Near field: stoats, striders, the first bristlebacks and jack hares. Far field: pale bristlebacks, dusk stoats, crested striders. The river: mossbacks guarding all three crossings. The forest: hounds, the black bristleback, a lichen and the elder mossback. Nothing that hunts has a den within 12 m of a road inside 330 m of the font; only rats and hares, which run, live beside the roads near town. The dangerous road is the track south to Shingle Ford, 4 m from the Ford stoats; a mossback also sits 7 m off the East Road beyond Tollboard Bridge. The lagoon tile 2_15 has nothing.
- **Drops.** Hare pelt, crab shell, stoat fur, quill (striders), hound hide and mossback scute, 20–60% per kill. Nib buys them for 1, 1, 2, 2, 3 and 4 glints. There was no room for eight goods on his panel, so since 0.39 he lists only goods you carry, two kinds at a time. No crafting.
- **Snapshots.** A creature's remaining hits are no longer sent: clients learn only standing or fallen. Its variant is sent, since anyone can see it. Protocol 8, version 0.39.0.

**Sleeping creatures.** A calm creature farther than 60 m from every living traveller sleeps: it keeps its place and its respawn clock, and costs only a distance check. That is beyond the 50 m a client is ever sent, so nobody sees one stand still. Same rule on the server and in solo. Seeded replays stay reproducible. An empty server's creatures all sleep. Measured: an idle server tick fell from about 200 to 61 µs although the world now has 91 creatures instead of 17 ([numbers](playtesting.md#039--things-that-live-there)).

**What a kill teaches (the slaughter rule).**
- **Standing.** Hidden, worked out on the server from completed ranks: attack skills (Fitness, Vanguard, Aim, Force) count fully, Poise 0.6, Footwork, Dodge and Endurance 0.5, Renewal and Stewardship 0.2, Spirit, Flow, Mending and Solace 0.15. Saved but untrained experience counts in full as if it were one more skill, so not training doesn't dodge the rule.
- **Lesson level.** Every variant has one (0 for the granary rat, 20 for the elder mossback).
- **The curve.** Full xp while the creature's lesson is at or above your standing. Above you, 5% more per level of difference, at most 25% more. Below you it fades smoothly (a smoothstep) to nothing 3 levels past it.
- **The log.** It says "You defeat the {name}." when the kill taught at least a third of its full amount, "You defeat the {name}. It had little left to teach you." below that, and "You slaughter the {name}." when it taught nothing. The words are in creatures.json, with no numbers (the check refuses digits).
- **Sharing.** The sharer's gain is decided by their own standing. The 10% share then reaches each companion only as far as the creature still teaches *them* (never above its full amount), and less and less once the creature stands more than 6 levels above them, nothing at 10. A veteran slaughtering bristlebacks shares nothing. What still teaches a veteran is far above a newcomer, so a newcomer can't be carried. A Healer learns in a group through shares and through support credit, as before. Everyone who tagged a creature still gets their own credit, judged by their own standing. Departure debt is paid first from whatever arrives.
- **Practice is a record.** The old per-traveller practice counter is kept and still counts everything earned, but nothing is measured against it any more. The save's shape is unchanged, so there is no archive bump or migration; existing travellers keep everything.
- **Practical ceiling.** The elder mossback (lesson 20) is the most anything can teach until more land exists. A traveller at 0.38's old cap (Fitness 7, Vanguard 7, standing 14) still learns from gloam hounds, lichen mossbacks and the elder.
- **First hour.** A fresh traveller on rats then bristlebacks needs 15 kills (27 blows) to reach the experience for a third rank, against 17 kills (25 blows) in 0.38 ([table](economy.md#039--what-a-kill-teaches)).

**Not decided, for the creator.**
- Are the habits recognisable at play, and do variants read at play zoom on the Mac?
- Is the forest too sharp? A new traveller falls to the holt hounds in about 6 s. Whether a small group with a Healer manages has not been played.
- Is the fade (3 levels) too steep? A Fitness 5 / Vanguard 3 fighter already gets nothing from plain bristlebacks.
- Should the log keep "You slaughter…" for a kill that taught nothing, or say something gentler?
- Should a creature's look ever say more (a scar, a size label in the ledger)? Today it is only colour, size and behaviour.
- The rat model is tiny at zoom 18. Keep it, or make rats a little larger?

## 0.40 · Teachers and a Shared Discovery

**Creator intent, as given for this milestone.** A large variety of teachers with very limited information about what each does: some for everyone, some for one path, some hidden and secretive, a few unique (finding shortcuts and hidden ways). Raw numbers rarely or never shown; unexpected builds viable; min-maxing possible but hard to work out. Healers heal by contact and can train range, group healing, bursts, bigger or faster Spirit and self-healing; no offensive magic. A traveller raised by a Healer loses nothing; one "too fallen for a healer's skill" must depart. Untraining loses a substantial share (the creator floated 30%, "open to suggestions"). One cooperative discovery in the spirit of [The Tidal Gate](art/concepts/README.md) at the lagoon. No new character or creature models.

**Everything below is prototype tuning,** chosen by the engineer while the creator was away. None of it is a creator decision. The full list of teachers, places, conditions and numbers is on the creator-only [teachers page](teachers.md) (spoilers). Numbers live in [teachers.json](../game/data/teachers.json) and [residents.json](../game/data/residents.json); the lagoon's in [lagoon.gd](../game/lagoon.gd).

**Part 0 · carry-overs.**
- **Leaks.** The "objects leaked at exit" since 0.39 was a real leak in play: each creature kept a list of its den-mates and its neighbours, and they kept it, so a ring of creatures never freed. Every join, every world built, leaked about 90 objects (0.4 MB), which on a server meant every login. Creatures now hold their den-mates by number. Measured: 200 joins grew memory by 60 MB before and by nothing after; a ten-minute walk across the region was already bounded and still is; the exit warning is gone ([leaks](playtesting.md#040--teachers-and-a-shared-discovery)).
- **A client is told only what its interface shows.** Before, your own client received your exact experience, practice, saved experience, lessons and debt. Now the server sends a short *view*: what you wear and carry, your path, glints, the teachers you know, which ledger set is in use, whether you have learned anything at all, and for each ledger row a skill, a teacher and a word for how far the set has gone. Other travellers are seen as shares of their Health, Balance and Spirit bars, never their sizes, which follow from training. Your own bar sizes are still sent, since your bars show them. `tests/wire.gd` checks every key and number that reaches a client.
- **Change to a creator decision (0.36.3 revision).** That decision said the ledger shows completed and remaining lessons for the current set. With counts on screen a player can still work out ranks, and the brief asked for coarse words instead. The ledger now shows one of *Fresh materials, Begun, Well along, Last lesson, Spent* (and *Mastered* for Fitness), and a teacher's "fresh materials" message no longer says how many lessons the set holds. **Please look at this:** if you want counts back, it is one function in [wardrobe.gd](../game/wardrobe.gd) (`ledger_rows`). *Settled 18 December: the creator keeps the words (below).*
- **Whole ranks.** Not shown as numbers anywhere. A player learns about their ranks only from teachers' remarks (in uneven bands) and from how their character behaves. The individual log line "You complete a lesson in Mending." is kept; counting those lines is the one way left to tally ranks, and it takes patience.

**Part 1 · teachers.**
- **Thirteen teachers and one unteacher.** The five from 0.38 (Bram, Kest, Orla, Ena, Tovin) and eight new: **Maud** the bonesetter (Healers: Reach, Surge) and **Hale** the drillmaster (Fighters: Challenge) in town; **Wick** in the hidden cove (everyone: Pathfinding); **Hesk** under the arch of the southern ruin (Healers: Raising); **Oda** at the stone ring (Healers: Circle, Wellspring); **Varn** in the north hollow, (Fighters: Fury; since 0.48 [Brunna](#creator-direction-varn-is-someone-to-look-up-to) teaches it there); **Grell** beside the Holt hounds (everyone: Houndlore); **Seren** on the lagoon islet (everyone: Tidewalking); and **Ommet** the unweaver on the low-tide islet. New residents reuse existing bodies and cuts with their own colours (a new `look` in residents.json); no new models.
- **Hidden.** Wick, Seren and Ommet are hidden by place (a cove off the paths, the lagoon, a low-tide path). Four are hidden by a condition the server checks and never states: Hesk speaks only to a Healer with three ranks from Tovin; Oda only to someone with another living traveller beside them (within 6 m); Varn only to a Fighter of combat standing 6 or more; Grell only to someone carrying a hound hide. A teacher who will not teach says something in character that hints at why ("Your hands are too new for this…", "One voice is only an echo here…", "Soft hands. Go and get hurt a while…", "You smell of town…"). Town residents have a few oblique lines (Tarn, Iri, Sella, Tovin, Kest, Wenna, Ula, Ena). No markers, no log of where to go.
- **Ten new skills, each with a server-side effect.** *Reach* (a Healer's touch carries up to 1.2 m further), *Surge* (much quicker healing of someone below 40% Health, at a higher Spirit price), *Circle* (others close beside the patient get part of each moment's healing, for Spirit only), *Raising* (reach deeper falls; Part 2), *Wellspring* (a blend: deeper Spirit, faster Spirit return, a little Raising), *Challenge* (a hound choosing whom to chase counts you nearer than you are, and a biting creature turns to you if you are close), *Fury* (more double blows when badly hurt, at the cost of a little Health), *Pathfinding* (concealed ways), *Houndlore* (evade hounds more often and hit them harder), *Tidewalking* (a blend: Footwork, Renewal, a little Endurance and a little Pathfinding). Numbers in teachers.json `ranks`; each is tested in `tests/teachers.gd`.
- **Overlap on purpose.** Spirit can come from Ena (Spirit), Tovin (Stewardship) or Oda (Wellspring), in different proportions with different side effects; Pathfinding from Wick (fast, capped at six) or Seren (slowly, through Tidewalking); hound fighting from Houndlore or from plain Force. The best path isn't obvious, and every description is short, in the teacher's words, and incomplete.
- **Ledger: five slots** (was three). With thirteen teachers, three forced a trip back to town to swap sets long before materials ran out; the creator wanted the limit to be materials, not slots. Five lets a Healer carry a town set and two hidden sets. Smallest change that removes the pressure.
- **How am I doing?** Every teacher answers in their own words, for the ranks completed with them, in four to six bands with uneven steps (for example Tovin's change after 1, 4, 6, 11 and 17 ranks), and adds whether you need fresh materials or that they have nothing more for now. The content check refuses digits, fewer than four bands, even steps and missing lines.
- **Caps.** Wick stops at Pathfinding 6, Hesk at Raising 10, Oda at Circle 10, Varn at Fury 8, Grell at Houndlore 8; Fitness stays at 7. The others have no cap.
- **Pathfinding.** Three concealed ways, each a new `way` marker on a tile: a gap through the reeds at **the Wend** north of Tollboard Bridge (rank 1), the **low-tide path** out to the islet with the tower stub (rank 2, where Ommet stands), and the lagoon **causeway** (Part 4, opened by the lagoon, not by Pathfinding). The server decides passability per traveller; inside a way water and shore don't stop someone who knows it, but walls still do and nothing beyond the tiles opens. Other travellers simply see them walk through. Creatures never take a concealed way, even when chasing: they stop at the edge. The ways are in the tile bake and the tile check, so a client with other ways is refused.
- **Standing, retuned.** The gentle skills (all healing skills, reserves and Pathfinding) count fully until together they reach 2, then ever more slowly (a logarithm with scale 2.5), so a Healer with five ranks in each of ten healing skills stands at about 5 rather than 8 and still learns from bristlebacks. Attack skills count as before. The first hour is unchanged in effort (`tests/pace.gd`), and the fade stays at 3 levels.
- **Saved experience counts in full** (from Part 3). It now counts as the ranks it would buy spread over two skills, instead of one, so saving up never makes creatures easier than spending would. A fresh traveller's first three ranks now take 11 kills and 27 blows (0.39: 15 kills, 27 blows); the table in [economy](economy.md#040--teachers-raising-and-untraining) is regenerated by `tests/pace.gd`.

**Part 2 · raising and falling.**
- **Depth.** A fall is as deep as the blow that felled you (a blow from behind is deeper, a guarded one shallower), and deepens by 4 every minute you lie, to at most 60. A holt hound's bite is about 12, a bristleback's 16, a mossback's 30, the elder's 60.
- **Reach.** A Healer raises a fall no deeper than 14, plus 4 for each rank of Raising (Hesk), plus a little for Mending and Wellspring. So a fresh Healer usually lifts a hound's bite but not a bristleback's, and a Healer with four ranks of Raising lifts a mossback's if they're quick.
- **Together.** Healers pressing the same fallen traveller within 0.6 s of each other add 60% of each other's reach beyond the strongest. Two fresh Healers raise what neither can alone; three reach deeper than two. The hand that completes the raise pays its Spirit: 32, plus half a point for each point of depth beyond 14.
- **Words.** A Healer who cannot reach is told "Too deep for your hands. Advise them to return." If the Healers near could together, they are told "Nearly. Another healer's hand would reach them." and keep pressing. The fallen see "A healer near could still reach you." or "No one near could reach you now." under the return prompt, worked out from every equipped Healer within 24 m; it changes as Healers come and go or the fall deepens. The snapshot carries only that band, no longer the blow.
- **Still no loss.** Raised means nothing lost, as before. A fall's depth survives a server restart (saved a whole point at a time).
- **The forest edge.** Scripted bots over 40 seeds (two Fighters with Fitness 4 and Vanguard 2, with and without a Healer) against the Holt hounds and a plain mossback. With a Healer who has Raising, the group usually comes home whole; without a Healer the hounds win about two times in five and the mossback nearly always sends someone home ([table](economy.md#040--teachers-raising-and-untraining)). No creature or healing numbers were changed for this.

**Part 3 · untraining.**
- **Ommet, the unweaver,** on the low-tide islet (reached with Pathfinding 2), unpicks every lesson, finished or begun, for 15 glints. The experience returns as saved experience, less a share lost for good. Materials are consumed; the teachers you know stay known; your path, gear and departure debt stay. Two steps: "Untie my lessons" gives a warning that some frays away for good, more each time, and the materials go to the sea; only then "Yes. Untie them all, and lose what frays" or "Not today". Afterwards the font calls you home (no debt), because without Pathfinding the low-tide path would no longer let you back.
- **The share.** 30% the first time, 10% more each later time, never more than 60%. I chose a growing share rather than a flat one: a flat 30% makes untraining a routine respec for anyone with glints; a growing share keeps the first experiment affordable and makes repeated rebuilding a real choice. 30% itself is your number; I kept it because it hurts without wiping a week's play.
- **No farming.** Creatures go on judging an untrained traveller by the standing they had when they were unpicked (kept with the traveller), so unpicking never makes rats teach again. Debt stays owed and is still paid first from what is learned next.
- **Server only.** The confirmation counts only straight after the warning, from someone standing at Ommet who has met him, can pay and has something to unpick. Walking away, declining or any other answer clears it. Archive version 10 stores how many times a traveller has been unpicked and the standing kept; version 9 saves open as never unpicked.
- **Exchange teachers** (one knowledge for another at a net loss) are a proposal only, written up in [puddleopedia](puddleopedia.md#proposals-after-040).

**Part 4 · the lagoon.**
- **What is there.** Two flat stones on the lagoon shore about 40 m apart, a spring to the north, an islet with Seren, and between shore and islet a causeway under the water. Nothing in the interface mentions any of it. Ula and Ena have oblique lines.
- **How it works.** Standing on a stone presses it down. Both stones pressed at the same moment for 2 s: the water draws back, a sandbar with stepping stones rises along the causeway, and it can be walked. It stays open while anyone is still on a stone and closes 3 s after the last one steps off. A Healer touching the spring with their moonstone while it is open *sets* the tide for 90 s with nobody on the stones. One traveller can never do it: the stones are 40 m apart and the water returns before anyone could run between them. Two can (one holds while the other crosses, or two press while a third goes). Three, or two with a Healer who thinks of the spring, can all cross together.
- **Partial steps show.** One stone pressed sinks; both pressed stir a ring of foam round the islet and the water starts to draw back; open bares the sandbar; the spring lights up when touched and stays lit while the tide is set.
- **Safety.** Only living, connected travellers press stones; a disconnect or fall mid-way simply lets go. The causeway can always be walked back toward the shore, open or not, so nobody is trapped on the islet (and falling there sends you home as usual). Creatures never take the causeway. No client message affects the lagoon: the server sees only where travellers stand and which way a Healer presses. Late joiners are sent its state in every snapshot (protocol 9).
- **Solo.** Solo play cannot open it, as intended. For testing, **F10** (solo only, never online) leaves a development helper standing where you are; F10 beside them sends them away. The helper presses whatever they stand on and counts as company for Oda.
- **Grey box.** Stones, spring, sandbar and stepping stones are plain cylinders and boxes, checked in renders at zoom 18 ([renders](art/lagoon-states.jpg)).

**Version.** 0.40.0, protocol 9, traveller archive 10. Clients and server update together; back up `world-data` first.

**Creator decision, 18 December.** The ledger keeps showing words (*Fresh materials, Begun, Well along, Last lesson, Spent*, and *Mastered* for Fitness) instead of lesson counts. This settles the first 0.40 question and replaces the completed-and-remaining counts of the 0.36.3 revision.

**0.40.1 · ways fixed (engineering, not a design change).** In 0.40.0 the straight runs of shore along every bank still stopped a traveller inside a concealed way or the open causeway, a few metres from the shore, in solo play, on the server and in client prediction. Inside a way, ground edges (the shore's circles and runs) now never stop a walker; props, residents and walls still do, and creatures still never pass. Prototype choice: stepping off the side of a way into open water now slides along its side like a wall, instead of stopping dead. A closed causeway still only lets you walk back toward the shore. Version 0.40.1, protocol 10, the same archive 10.

**Questions for the creator.**
- **How much may a player know about ranks?** Only remarks and behaviour now. Should the "You complete a lesson" log line go too?
- **Untraining share.** 30% then 10% more each time up to 60%, and 15 glints. Too harsh, too soft, or should the price be the growing part instead?
- **Ledger size.** Five slots. Enough, too many, or should slots grow with something?
- **Should creatures ever follow through a concealed way?** Today they never do, which makes ways an escape route.
- **The lagoon.** Is 40 m between the stones right, and should a set tide last 90 s? Should three or more travellers reveal something more than an easier crossing?
- **Raising.** Does "too deep" happen too often for a fresh Healer (anything stronger than a hound)? Is 24 m the right "near" for the fallen's message?

## Third-party assets: CC0 or CC BY only

Recorded with the asset libraries' merge into 0.40.1 (the creator approved the merge). **The repository is public, so every third-party file in it is redistributed as-is to anyone who clones it.** Only assets under CC0 or CC BY are accepted: both allow redistribution in source and in builds, commercial use included. No share-alike (it would bind our own work), non-commercial (it would rule out ever selling the game), "free for games" or other custom licences, and nothing whose author or terms are unclear. CC BY assets are credited in `game/CREDITS.md`, which ships in every export preset; CC0 sources are listed there too, as a courtesy. Before adding an asset, record its author, page, licence and changes beside its build script (`tools/*_sources.json`) and pin its download by SHA-256; originals stay out of Git.

**Prototype choices in the same merge, open for you:** the Poly Haven props draw the footprints `tools/props.py` measured where the workshop's automatic one reaches more than 20 cm past the model ([props](props.md#using-them)); the sound's volume keys moved from F9/F10 to F1/F2 because F9 and F10 are now the solo jump and helper; creature voices are shared by kind (rats, hares and stoats squeal; striders, bristlebacks, hounds and mossbacks share the bristleback's voice; crabs are silent) ([sound](sound.md#choices-and-their-reasons)). The lesson ring listens for the ledger's "… lesson completed." line (since 0.40 a client is not told its lesson counts): if that line goes, as one 0.40 question asks, the ring goes with it unless the client is told some other way.

## 0.41 · Verticality

**Creator intent, as given.** The game is 3D, so use height, while keeping the fixed perspective. Demonstrate it with stairs wrapping round a tall tower or a hill trail. Being high should make the ground below look more distant, and perhaps show the horizon. Consider ground height across the whole map. Characters walk slower uphill and slightly faster downhill. Land around lakes, rivers and streams is lower than elsewhere. The world shouldn't be flat.

**Everything below is prototype tuning,** chosen by the engineer to make the idea playable. None of it is a creator decision.

- **One relief picture, not 361.** Hills are painted once in `world/relief.png` (4 m a pixel, 0–64 m) and added to each tile's own 0–4 m height picture. The alternative, raising the range of every tile picture, would mean a hill crossing six tiles is painted in six files that must agree at their edges. The cost: a second place to look when a tile's ground isn't where its own picture says.
- **Layouts kept.** The committed tiles are the truth, so nothing was regenerated: a tool drew the relief from where the water already is and moved every prop, marker and resident up or down with the ground under it. Nothing moved sideways.
- **Water.** Sea 0 m; ponds level in their lowest surroundings; the Wend falls about 5 m across the region. Ground within 12 m of water is level with it and blends up over about 80 m. This is why bridges and the lagoon needed no rework. A river that falls is drawn as a gently sloping surface: there are no weirs or falls.
- **Heights.** Square 2.6 m, East Gate 7 m, Lowfold farms 8.6 m, Reedsward 7.7 m, Highsward 22.6 m, Lookout summit 42 m (tower head 54 m), Gloamholt 24 m and rising. Steepest open ground is 85% in a few spots under the north rim; 1.1% of open ground is steeper than 40%.
- **Pace.** Speed is multiplied by 1/(1 + 2g + 6g²) uphill (g = slope beyond a 3% dead band), never below 0.30; downhill by 1 + 0.6g, never above 1.12; stairs never below 0.60. Measured: the Lookout trail takes 29 s, straight up the hillside 25 s, straight down 15 s; the tower stair 10.5 s up, 7.3 s down. So the trail is the pleasant way, not the fast way. Creatures obey the same rule, which means running uphill from one doesn't lose you ground relative to it, and running downhill gains nothing either.
- **Stairs** are a workshop prop with a walkable ramp and railings (rows of blocking circles), in the same spirit as bridges. They work in a straight line; a "spiral" is flights and landings round a block.
- **The view.** The camera lifts by *prominence* (your height above the mean of the land 30–100 m around), not by height above the sea, so a high plateau looks ordinary and a hilltop or tower opens up. At full lift the tilt goes from 34° to 15°, the gaze from 34° to 8.5°, and the camera pulls back 15%. Direction never changes.
- **The Lookout** stands on previously empty Highsward grass at (800, 800). Its name and the tower are placeholders.

**What was not done.** No falling, jumping or ledges: every slope can be walked. No line-of-sight or height advantage in combat. No slope-dependent creature behaviour beyond pace. No change to the everyday camera.

**Questions for the creator.**
1. Slopes are almost unreadable from the everyday 34° camera on plain ground. Should they be made visible (terraces and rock bands, slope shading, a lower everyday camera), or is "felt, then seen from high places" enough?
2. Is the pace change right? It is deliberately noticeable on hillsides and absent in town.
3. Should the camera lift at all on natural hills (it gives about half the effect on the Lookout summit), or only on built viewpoints?
4. The fixed camera hides a traveller on the far sides of a tower. Cut the near wall away, keep stairs on visible faces, or accept it?
5. Should height matter in play later (seeing a den from above, creatures that tire uphill, a teacher only reachable by a climb)? Proposals only; none are built.
6. Is the Lookout in a good place, or would you rather the first high place be somewhere with more below it (above the town, or on the coast)?

## 0.43 · A living Pebblewick

**Creator direction, as given.** Make the world feel more alive, starting with conversation that isn't the same every time (AI if possible), residents who move, and day and night. It needn't copy any particular MMORPG. Improve the world's look to match the characters. The fixed view is a choice, made for immersive settings with moments such as looking over a cliff to the north at the ocean and a sunset, and to keep chasing the mouse consistent and rewarding. Consider a full 3D camera only if it would improve those.

**Everything below is prototype tuning or an engineering choice,** open to change.

- **The camera stays fixed.** It opens at the edge of high ground when the traveller stops, and closes on moving or fighting. This answers question 3 of 0.41 for natural hills. [Reasons](look-review.md#the-camera).
- **A 50-minute day** (100 since 22 December, [below](#creator-decision-a-100-minute-day)) kept by the server's own clock. It doesn't divide evenly into a real day, so friends who always meet at the same time see different hours. Nights were bright enough to fight in until 0.46.
- **Hours change where people are, never whether you can progress.** Sella is always at the font. A resident who is walking stops when approached and stays while spoken to. No shop closes.
- **Written lines first, AI second.** Every resident has their own written lines and the game is complete with them. AI answers are optional, off by default, paid for by the host and shown only to whoever asked. They can't change anything in the world.
- **AI runs on the server only.** Players never hold the key. Travellers' names are not sent.

**Questions for the creator.**
1. ~~Is 50 minutes right, or should a day be longer so that dusk is rarer?~~ Answered: 100 minutes.
2. Should some things happen only at certain hours, such as a night creature or a dawn catch at the pier? None do yet.
3. Would you use AI answers in your own world? If not, more written lines are the better investment.
4. Does the spyglass belong to Pathfinding? [Proposal](look-review.md#the-camera).

## 0.44 · Firelight and cliffs

**Creator direction, as given.** Dress a cottage, build the cliff edges, and make fire "actually moving fire" that acts "as a light source, for both campfires and torches".

**Everything below is prototype tuning or an engineering choice,** open to change.

- **Only the nearest fire throws shadows,** and only after dark. Each one that does draws its surroundings again, and the M1 Air should pay for that once.
- **Torches burn only at night.** Campfires burn all day.
- **Cliff edges stop you.** There is no falling and no fall damage. A drop that kills would make the best places in the world the ones to avoid.
- **The best cliffs curl round a cove,** because the fixed camera shows only rock that faces south or east.
- **The first dressed cottage is Vey's,** so the loom and dyed cloth say who lives there. It stands on the map's south cottage plot.
- **The camera never lifts in a fight.** This keeps the ground under the pointer the same everywhere.

**Questions for the creator.**
1. Should the edge stop you, as now, or be a risk?
2. Do the torches belong everywhere people live, or only in Pebblewick?

## 0.45 · Rivers, surf and tides

**Creator direction, as given.** "Update the water with fluid physics - fast moving rivers and surging ocean waves with changing tides."

**Everything below is prototype tuning or an engineering choice,** open to change.

- **Solved once, not simulated live.** [Why](technical-architecture.md#045--rivers-surf-and-tides).
- **Two tides in each 100-minute day,** about 50 minutes from one high water to the next. High at 3 and 15, low at 9 and 21.
- **The tide covers only sand you could already walk on,** and you still can. Nobody is cut off or trapped.
- **The tide is a true level.** Still water stands at −0.45 m at low tide and +0.12 m at high, the same everywhere on the open coast, whatever the waves do. The pier's boards were raised to 1.3 m so that this can be seen.
- **Moonpool has no tide or swell,** so its stones and spring stay easy to read.

**Questions for the creator.**
1. Should low tide open anything, such as the path to Ebbrock or a cave?
2. Is the surf at Pebblewick's own beach too lively for a harbour?

### Creator decision: a 100-minute day

**Creator direction, 22 December.** 100 minutes, up from 50. The creator first took a suggested 75, then chose 100 while planning seasons and moon phases for a later session. The moon came [in 0.46](#046--dark-nights-the-moon-and-a-cave). Seasons are not designed yet.

| | |
| --- | --- |
| World days in a real day | 14.4 |
| One world hour | 4 min 10 s |
| Full daylight, dusk, night | 44, 10 and 33 minutes |
| Low tide to high | 25 minutes |
| A 365-day year | about 25 real days |

Regular meetings still find a different hour each time: nearly ten hours further on each evening, coming round again every fifth.

**The cost is waiting.** A play session under 100 minutes may miss day or night altogether, and someone who just misses low tide waits up to 50 minutes. If that spoils a tide puzzle, give the tide its own quicker clock rather than shortening the day.

**For a calendar.** The hour comes straight from the server's clock, so a date could too, with nothing to save. Changing the day's length later would then make the date jump, so settle the length before players live by a calendar.

### Proposal: the tide in puzzles

**Creator direction.** The level should truly rise and fall, and be realistic, because it may be used for puzzles.

**What is ready.** The tide is worked out from the world's hour, which the server already keeps. A puzzle on the server can therefore know the exact level at any moment without trusting a player's machine: a door that floats, a cave that opens at low water, a boat that only clears a bar at high.

**What is not.** Today the level is only drawn. It changes nothing about where anyone can stand, and the rise is modest for two reasons. The beach is flat, so a higher tide would run far up toward the village. And water stops walkers at its painted edge, so a lower one would bare sand that looks walkable and isn't.

**Suggestion.** Do it together with wading, below. Once people may step into shallow water, shape the beaches and the sea bed as real slopes and let depth be the level minus the ground. The range could then grow to about 1.5 m. Try it first at one cove, away from the village.

### Proposal: wading against the current

**Creator idea, 22 December, not built.** Any player can walk into shallow water but is pushed back by the current. Those trained by the teacher of crossings can walk or swim through faster water.

**Today.** Water stops everyone at its edge. Pathfinding, taught by Wick and more slowly by Seren, opens hidden strips: rank 1 for the ford at the Wend, rank 2 for the low-tide path.

**Why it is better than what we have.** The river shows why you can't cross instead of simply stopping you. You can try, fail and see how close you came. It uses the same steering as everything else, and rank becomes something you feel.

**What the river says.** Tried on paper with the solved current, walking straight across:

| Where on the Wend | Width | Current, usual and quickest | At a run, 6.5 m/s | At a wade, 2.5 m/s |
| --- | --- | --- | --- | --- |
| Narrows, 3720 north | 36 m | 3.4, 3.9 m/s | 6 s, 19 m downstream | 14 s, 49 m |
| Middle, 3270 north | 88 m | 1.3, 1.6 | 14 s, 17 m | 35 s, 44 m |
| Slow reach, 3000 north | 126 m | 0.8, 1.1 | 19 s, 16 m | 50 s, 42 m |

A push alone stops nobody: at a run anyone crosses anywhere. Three things together would make it work.

1. **Wading is slow,** slower the deeper it gets.
2. **Water faster than you can stand in takes your Balance.** At none you lose your footing and are carried to the nearest bank. No damage.
3. **Training raises the current you can stand in.** Untrained, the edges only; then the slow reach, the middle, and at last the narrows. Swimming, for water too deep to stand in, could be a later lesson.

**Risks.** Creatures don't enter water, so the shallows could become a safe place to fight from; wading could rule out attacking and healing. Slow, wide water must be deep in the middle, or patience replaces training and the bridge loses its purpose. The hidden fords must stay worth finding, as shallow bars that ask less of you. The server must own the push and the client must predict it, which makes this a movement change with its own version.

**Smallest experiment.** The Wend only, from the narrows to the middle reach, with the three rules and two ranks. Ask whether being swept back feels fair and makes people want the lesson.

## 0.46 · Dark nights, the moon and a cave

**Creator decisions.**

- Night is dark. It often needs a torch, and the distance is hard to see.
- The moon takes 28 of the world's days to go round. Its phase is recorded and may affect the world, first of all how dark the night is: incredibly dark when new, bright enough to walk by when full.
- A day lasts 100 real minutes ([more](#creator-decision-a-100-minute-day)).
- A cave is nearly pitch black without a torch.
- Nobody sees out of a cave. The outside goes black at the first step in.
- No torch stands at a cave's mouth. What falls in is the light outside: daylight, moonlight, or on a new moon night the faintest hint.

**Prototype tuning or engineering choices,** open to change.

- **The phase is worked out from the server's clock, not saved.** It can't be lost, set back or differ between players. It is sent with every snapshot, and conversations and future systems can ask for it.
- **Everyone has a torch.** Until 28 December 2026 it never burned out: "Darkness is a reason to choose a hand, not to manage supplies." The creator has decided otherwise since: [it lasts about a night](#28-december--torches-burn-out).
- **A hand costs something.** The left stows a Healer's moonstone, which ends any healing under way. The right puts the sword away, in looks only: striking is unchanged.
- **Without a torch you still see a few steps** round your own feet, so a dark night slows you but never strands you.
- **A torch doesn't draw creatures** or change what they notice. *(Some it does, since 0.89.)*
- **The cave's name, the Wickless, is a placeholder.**

**Questions for the creator.**
1. Should a torch in the sword hand stop you striking, or make a weak strike of its own?
2. What lives in the cave, and does it fear the light or come to it?
3. What else should the moon do? Suggestions, none built: bigger tides at new and full moon, a creature or a herb that only appears at full moon, moonstones that hold more when the moon is full.

## 0.47 · A new interface

### Creator direction: residents are unhinged on purpose

**22 December, as given.** "Ommnet should be some crazy brain surgeon. I know I keep encouraging all our npcs to be eccentric, strange, and unhinged. ...and that's intentional. :)"

This holds for every resident, present and future, and for the optional AI voice.

- Give each one a fixation of their own and let them be entirely sincere about it.
- Strange, never cruel. They are fond of the traveller in their way.
- The facts must survive the manner. A price, a permanent choice or a direction stays plain enough to act on.
- Still in the world: no modern references, no jokes about games.

**Ommet** is now "Brain surgeon, self-taught". The untraining itself is unchanged: 15 glints, the same growing share lost, the same two steps. His id in the files stays `unweaver`, because saves use it. The older residents have not been rewritten; most are milder than this, and could be turned up a few at a time.

### What the creator asked for

A better character screen, better inventory management, a limited inventory that a larger bag raises, "likely" a player list, a friends or social list, and a better conversation window. Other improvements were left open.

A player list already existed under **O**. It opened over the satchel and hid part of it, and nothing on screen said it was there.

### Prototype choices, open to change

| Choice | Why | Where to change it |
| --- | --- | --- |
| 8, 14 and 20 spaces; five of a good to a space (ten [since 0.73](#25-december--the-sea-chest)) | The limit is met after about 130 creatures near town. [Worked out below](#how-soon-the-satchel-fills). | [items.json](data-files.md) |
| Canvas pack 6 glints; hide pack 12 and 4 hound hides, both from Tarn | The first is about 25 creatures near town. The second gives a reason to face the Holt. | items.json |
| The torch hangs at the belt and takes no space | A full satchel must never keep it in your hand | `spaces_for()` in wardrobe.gd |
| A bag replaces the last one | One decision at a time, no bags within bags | code |
| A full bag never destroys anything | Old saves, pledges and gifts may overfill it. It then only stops gathering, buying and undressing. | code |
| Goods can be set down, clothing can't | Makes room, and lets friends pass things on. Some clothing is only given once, and a pile vanishes after ninety seconds. | code |
| Friends are one-way, private and kept by account | Nothing to accept or refuse, and nobody learns they were added or removed | code |
| A friend's arrival is announced, their departure isn't | Good news only, and not repeated when a connection drops | code |
| Learned skills are listed by name | The log already names each finished lesson. How far each has gone stays hidden. | code |
| Library icons in place of the drawn ones | The two styles clash side by side ([comparison](icons-and-textures.md#do-the-two-styles-fit-together)). | `PICTURES` in vellum.gd |
| **C** opens the character page | It is the usual key. The solo cloak preview moved to **Shift+C**. | code |

### How soon the satchel fills

Most creatures drop something about one time in four or five, and rats one time in eleven, so goods come slowly. The first plan, twelve spaces with ten to a space, would have taken about 470 creatures near town to fill. Nobody would have noticed a limit. With two spare garments carried, the middle of many simulated hunts:

| Bag | Creatures near town | Every kind of creature |
| --- | --- | --- |
| Satchel, 8 spaces | 133 | 62 |
| Canvas pack, 14 | 289 | 226 |
| Hide pack, 20 | 456 | 363 |

This counts creatures, not minutes, and assumes nothing is sold along the way. If it nags or is never felt, change `stack` first.

**Kept from earlier creator decisions.** The player list never shows a place, Health, path or strength. Progress is in words. The buttons stay at the lower right and the middle of the screen stays clear. There are no private messages over distance.

### Proposals, not built

- **A chest at home**, or in the tavern, for clothing you aren't using. It would let the satchel stay small. *[Built in 0.73](#25-december--the-sea-chest), for goods as well.*
- **The largest bag from Tamarak's leatherworkers**, so that it is found rather than bought in town.
- **Refusing a share, and ignoring someone.** Not needed among invited friends. Needed before strangers play.
- **Looking at another traveler**, to admire their clothes at close range.
- **A key reference** in the game, and windows that can be moved.

**Questions for the creator.**
1. Should a traveler be told when someone befriends them?
2. Should goods set down belong to you for a few seconds first, so that a stranger can't snatch them?
3. Is Tarn the right person for bags, or should someone stranger make them?

## 0.48 · Growing over years

**Creator direction, 22 December.** Find the strongest builds a min-maxer would chase and balance Fighters and Healers. Make rank gain fun over several years, not a month or two. Let people grow slowly into further country, and gain something from helping those in easier country through sharing.

**Prototype tuning or engineering choices,** open to change. The numbers are in [economy](economy.md#048--growing-over-years).

- **Ranks ease off, the price of a rank doesn't change.** A steeper price would have hidden growth from players for weeks. This way there is always a next rank within reach, and each one is worth having.
- **Nobody loses a rank.** But an existing traveller is weaker than before with the same ranks, because each one gives less. The alternative was new country at once.
- **Danger rises with distance.** The forest creatures hit harder and last longer. Creatures near Pebblewick are as they were.
- **One hidden measure of standing for both paths,** so a Healer meets the same steps at the same pace.
- **Blows teach the one who strikes them.** A veteran who kills for a newcomer takes the lesson away, and a kill far above you pays only for your own part. This replaces full credit for one blow.
- **Helping is guarding and mending.** It pays a little, only when the companion has chosen to share with the helper, and only in country the helper has outgrown.
- **A Healer alone can grow,** more slowly than a Fighter, and is worth more than a third Fighter in a group.

### Creator direction: Varn is someone to look up to

**Creator direction, 23 December.** Varn shouldn't be hidden. He should be a prominent member of Pebblewick whom players want to be like, and he encourages them to get stronger if they want to join his guild. The creator then explained that they had taken Varn for the person who inducts Fighters. Only one person should bring Fighters in, and the Mauler can be someone else.

**Built in 0.48.**

- **Varn makes Fighters, Sella makes Healers.** Sella used to do both. Varn's guild is simply the Fighters. An earlier version of the same day had a second guild inside the path at about 50 ranks; it is gone.
- **Always there.** He stands beside the lane from the font to the Fighter's Yard, under his own torch, day and night. The first hint on the screen, Sella, Bram and the satchel all send newcomers to him, and his neighbours come by to talk.
- **Someone to be like.** Pebblewick's champion wears the sea-green shirt every newcomer starts in, with a red cloak, a sword and the bristle circlet, which players can buy. He names his scars and is fond of them.
- **He keeps encouraging.** What he tells a Fighter changes as they grow, without a number. At about 50 ranks he sends them on to Brunna. Travellers and Healers get kind words of their own. Residents pass on the news of each new Fighter.

**Creator decision, 23 December: keep Brunna.** She is new: a big, quiet woman in the hollow on the Reedsward where Varn used to hide, who hits the same stone every morning and thinks it is about to speak. She teaches Fury at about 50 ranks, as he did, at the same strength. When Tamarak exists she moves there and teaches the Mauler discipline, at 1,000 to 1,500 ranks like the others. Whether Fury goes with her or finds another teacher is open.

**Creator decision, 23 December: ten ranks before Varn takes a Traveller.** The creator had first said 50 while thinking of this step, then "10 or 15" on seeing what 50 would cost someone with only Fitness, Endurance and Renewal to train. I chose the lower of the two:

| Before joining | A Traveller hunting alone |
|---|---:|
| Bram's Fitness finished (seven ranks) | about 25 minutes of play |
| **Ten ranks (built)** | **about half an hour** |
| 15 ranks | a little under an hour |
| 25 ranks | about 2½ hours |
| 50 ranks | about 12 hours; a Fighter needs about 5 |

Any skills count. Bram's Fitness and a little of Ena's Endurance is the short way, and Varn says so. These are projections from bot fights with 45% of the time spent hunting. The number is `ranks` under `champion` in teachers.json. Existing Fighters are not affected. A Healer still needs the journey to Moonpool and no ranks.

### Creator direction: raising teaches as mending does

**Creator direction, 23 December.** Raising should probably count for learning as much as mending does. Someone more critically hurt takes more effort and so teaches more. Be careful with both: a Fighter could keep taking damage while a Healer mends for endless experience. That is why healers in Clan Lord earned mostly through shares.

**Built in 0.48.** The endless loop cannot happen, because [the creature pays, never the wound](economy.md#what-raising-teaches): only once it has fallen, and one lesson at most for each Healer. That was already so for mending, and raising now follows it. A harder felling blow teaches more, up to the whole lesson. Tests hold each exploit shut.

- **I was wrong about the cause.** I had said Healers learn little from short fights because raising afterwards didn't count. Counting it alone changed nothing in the case I had shown. The cause was my own rule against carrying, which measures a person's part in blows. Raising a fall that your hand alone could reach is now your own work as well.
- **Left alone: mending against creatures far above you.** It still counts only as far as the Healer can grasp. At one's own level mending already pays in full, and loosening this would make carrying easier.
- **Shares keep their place.** They remain the way to thank a Healer whose friends hunt far beyond them, and for Scholars.

### Creator direction: a wayfarer is a healer, not a fighter

**Creator direction, 22 December.** Wayfarers may help a little by fighting, but landing attacks becomes difficult for them later on. They should never be as strong as Fighters at the same level.

**Built in 0.48, after the creator's go-ahead on 23 December.** The further a creature is beyond your training in Aim and Force, the more often your swing misses. Fighters train those skills and hardly notice. Healers only get what Fitness gives, so they fall behind by themselves, and only farther out. It also gives Aim a longer life. [How it works and every number](economy.md#landing-a-blow).

**One change from the proposal: Fighters get a head start.** I had offered one rule for everyone. The full tests showed it was too hard on beginners: two new Fighters and a Healer beat the Holt hounds in only half of their fights. So a Fighter's hand is steadier from the day they choose that path, and that same group wins as before. An unchosen Traveller and a Healer start alike.

| A wayfarer's strength alone, as a part of a Fighter's | Before | Now |
|---|---:|---:|
| 100 ranks | 72% | 48% |
| 300 ranks | 55% | 38% |
| 1,000 ranks | 35% | 27% |

- **Fighters keep their balance.** Every den in the [country table](economy.md#country-opens-slowly) comes out the same for them.
- **Healers in mixed company lose almost nothing:** 633 ranks after a year at five hours a week, against 644. In a regular three they lose more later on: 1,418 after five years, against 1,560.
- **A Healer who is always alone pays for it:** 289 ranks after a year, against 349, and 524 after five, against 582. By about 650 ranks almost nothing is left that they can hunt alone; before, that came at about 950.
- **What a wayfarer does instead.** Raising. With two Fighters against three gloam hounds, a wayfarer with ten ranks of Raising brings everyone home in 72% of fights and deals a twentieth of the damage. Only striking, it is 41%.

The test fails if a wayfarer ever comes near a Fighter of the same ranks, or if a Healer's blows are worth more to a group than their raising.

### Creator decision: anyone may receive any number of shares

**Creator direction, 22 December.** Leave it unlimited. Players can then give shares to people who cannot easily take an active part in earning experience, such as Healers and Scholars.

It works at any distance, and each sharer still gives up a tenth of their own. The cost to keep in mind: ten people sharing with one double that person's pace, even while they stand idle in town. A Scholar who earns nothing by fighting would live on this, so it is also the first piece of how that class grows.

### Creator decision: disciplines open at 1,000 to 1,500 ranks

**Creator direction, 22 December.** Keep 1,000 to 1,500, not the 900 I suggested. About a year to open the advanced disciplines feels right. Players should want to return over several years. Quests, experience bonuses and resting in a library while offline may add experience later. None of those is built.

**What it means with hunting alone.** Projected months from the 0.48 fights:

| Player | 1,000 ranks | 1,250 | 1,500 |
|---|---:|---:|---:|
| 25 hours a week in a regular three, hunting 65% of the time | 2 to 3 | 5 | 8 to 10 |
| The same, hunting 45% | 4 | 7 | 12 to 15 |
| 10 hours a week in mixed company, 45% | 13 to 14 | 23 to 24 | 40 to 45 |
| 4 hours a week in mixed company, 45% | 33 to 35 | 58 to 60 | 100 to 111 |

**Sharing does not change these.** It moves experience and creates none: in six different fights a group's total was the same with and without it. It does move a Healer closer to the Fighters. Only the small bonus for helping adds anything new.

**Suggestions, none built.**

- **Leave the ranks and creatures as they are.** The midcore player reaches 1,000 in about a year, and later sources have room to work in.
- **Give those sources a budget.** If quests and bonuses add a quarter, and the library is worth three hours of ordinary play a week, 1,250 ranks take the midcore player 14 to 15 months, and 1,000 take the casual one about 15 instead of 33.
- **Make the library worth the same to everyone.** A flat amount each week helps most those who play least, and hardly moves those who play most. Let it fill up after a few weeks away, so returning feels good and leaving is never the better plan.
- **Open the gentler disciplines near 1,000 and the demanding ones near 1,500.**

**Suggestions, none built.**

- **New country with lessons from 15 up.** The land we have teaches until about 1,500 to 2,000 ranks. It needs creatures of about these strengths:

| Country | Lesson | For a group of about | Compared with today |
|---|---:|---:|---|
| Redjaw Hive, outer halls | 15 to 17 | 600 to 1,000 ranks | above the lichen mossback *(replaced: [the hive](#049--the-redjaw-hive) starts at about 100 ranks and its depths reach 16 to 24)* |
| The Blackspruce, deep | 18 to 21 | 1,000 to 1,800 | about the elder mossback |
| Beyond the passes | 22 to 25 | 2,000 to 5,000 | nothing yet |

- **Move the elder mossback.** It stands 941 m from the Font, closer than some bristlebacks. The hardest creature in the world should be a journey.
- **Rest at campfires.** Long trips alone end when Health runs out, because only the Font restores it. A lit campfire could do so slowly.
- **Light as the first Scholar's art.** See the [class web](class-web-progression.md).

## 0.55 · A map with fog on it

### Creator direction

Lost players need help that works. The creator chose "a world map with a fog of war that's lifted for specific regions by purchasing maps or getting them as quest rewards", on which "a small gold marker" always shows your own character. It should keep the game true to the concept map. This replaces the older line that there is no world map. Signposts stay beside it, from the same request.

### Kept from before

- No quest markers. Other players are never shown on the map: finding someone still takes a friend, a bearing or a Mystic.
- Finding your way costs nothing: everyone has the first map, the marker, the signposts and **B**.
- Hidden places are not named on any sign, label or resident’s map.

### Choices made in answering it (prototype tuning)

- **The painting is the map, not a drawing of the tiles.** The land was laid out from it but does not match it metre for metre, so 74 pairs of points bend one onto the other. Where the painting and the land disagree the marker follows the painting: it may move a little faster in one field than another. *The alternative, a map drawn from the tiles, would be exact and would stop being the concept.*
- **The marker shows in the fog.** You always know roughly where you are. What you buy is knowing what is around you.
- **Four parts.** Prices are 4 and 8 glints against 3 for the first job.
- **Signs give minutes, not metres,** at a steady run by road.
- **The fog goes by map, not by walking.** Exploring uncovers nothing by itself. *Worth asking after the playtest: should finding a hidden place draw it on your map?*
- **More maps, and who sells them:** [built in 0.107](#1-january--the-rest-of-the-map).

## 0.54 · Clear water

### Creator direction: water like water

The water was painterly but "slightly low quality and pixelated". The creator wants it to look like actual water, with fluid motion, some translucency, perhaps clouds reflected, and fish swimming under it "when and where appropriate". The moon should be reflected "even when not at the horizon camera angle", for instance when directly above.

### Choices made in answering it (prototype tuning)

- **Clear, not glassy.** The bed shows in the shallows and is lost within about two metres of depth, where the water's own colour takes over. Real water mirrors about 2% of the sky from this angle. Here it is about 8%, or clouds would never be noticed.
- **The moon is moved into view.** A true reflection would never appear in the play camera, because the painted moon keeps low. The one in the water follows the same clock and phase but crosses the ordinary view. *If this feels wrong when you turn the camera with **V** (it turns with you), the alternative is a moon that stays put and is often out of view.*
- **No true reflections of buildings, boats or people.** They would need the whole scene drawn twice. The sky, the moon and lamps are worked out instead, at almost no cost.
- **A small live simulation, only for ripples.** The coast is still solved ahead of time. The 32 m round the player is simulated, on the graphics card.
- **These fish are scenery.** No catching, no skill, nothing on the server. They keep out of every fishing water, where [the fish are real](crafting/fishing.md). The other way, telling the two apart by their looks, would have asked players to learn a rule to know what they can catch.
- **Secrets under water stay hidden** until they are earned. This applies to anything later put under the surface.

## 0.49.1 · The draw

**Creator decision, 23 December.** Something as rare as the Queen's amber should not go to the quickest hand. The creator asked for a way to draw lots without parties in the game, perhaps only for exceedingly rare things, and chose the draw below.

**How it works.** The amber lies glowing beside the ordinary bundle. For 90 seconds whoever took part may press **E** to reach for it and press again to step back. Everyone near reads who reaches. Then one of those who reached is drawn at even odds and everyone reads who.

**Engineering choices and prototype tuning,** open to change.

- **The fight is the party.** The server keeps the fight in beats of five seconds. A beat counts for whoever struck, was bitten, mended or raised somebody in it, or lay felled near her. Fighting her brood counts as much as fighting her. Whoever has a fifth of the beats may reach.
- **Never weighed by damage.** Weighing would teach Healers and guards to chase numbers. One late blow gives nothing.
- **Leaving it alone is an answer.** A group can agree in the chat that it goes to a friend, so there are no need or greed buttons.
- **It ends early** five seconds after everyone still there has reached, or at once for somebody alone. The fallen are waited for. Whoever keeps their hands to themselves makes the group wait the full time.
- **No room?** It waits three minutes for the winner. After that, or if nobody reaches, it is an ordinary bundle for anyone.
- **Only what is marked rare** in items.json. Today that is the amber.
- **Practice amber crumbles.** The host can set one down to try the draw (the creator asked for this). It never reaches a satchel, so no command makes something rare.

**Possible later step, not built: quiet luck.** With eight people each wins about once in 32 Queens. Each time you reach and miss you could have one more lot next time, until you win. It must be remembered with each traveller, so it needs a new save version.

## 0.49 · The Redjaw Hive

**Creator direction, 23 December.** A sprawling maze of hives. The main entrance is in the North Farms and works like the Wickless; a second in the South Farms is for pathfinders only. Tunnels run in several directions. Difficulty rises with depth, with special chambers on the way and an egg chamber and the Queen at the deepest part. Easier redjaws wander outside. About 100 ranks can begin in the shallow parts. The Queen needs a coordinated group of five to ten at 500 to 600 ranks or more. The weakest have low aggro range and speed; harder ones raise both and swarm unpredictably. The Queen returns slowly and may drop a rare crafting material. "Expand on this as you see fit."

**Engineering choices and prototype tuning,** open to change.

- **One shared place, not a private copy.** Everyone is in the same hive, as [planned](penobay-reach.md#underground-redjaw-hive-built-in-049). Rescues and rivals both work.
- **Doorways instead of stairs.** Floors lie side by side in the world's far east, where nobody can walk, and a doorway moves you between them mid-step. Real stacked floors would have put four mazes under the farms at once, for the eye, the collision and the network.
- **You see through a doorway** (added on 23 December). At first the screen went dark near each one, to hide the move. The creator took that for a bug: disorienting, with a torch in hand. Now the next floor is drawn beyond the line and your torch stays lit. The cost is that both floors are drawn there.
- **No creature crosses a doorway.** It gives a new player one simple rule for getting away. The cost is that a group can retreat through one whenever it likes.
- **Creatures notice along the tunnel.** Measured straight, a worker would wake through two metres of clay and the maze would feel unfair.
- **The Queen's call grows with the group.** Five face about five new broodlings each time, ten about twenty. Without that, ten people found her easy or five found her hopeless.
- **The floors warn you honestly.** Colour, light and size change before the danger does.
- **Corrie is a teacher of nothing.** One person at the hole says in words what the first floor shows.
- **An older den moved.** Two pale bristlebacks lived exactly on the path to the mouth. They now live 110 m to the southwest, so that a forager is the first thing met.

**Where the Queen stands.** In the scripted fights five people at 600 ranks beat her two times in three, with few coming home. Seven at 500 do about the same, and eight or more win. Eight at 400 or ten at 300 lose. Fighting without a plan costs a small group most: the same five, going for whatever is nearest, win one in three. Large groups have it easiest, so the first thing to raise if she falls too often is how much her calls grow with the group.

**Questions for the creator.**
1. ~~Who should get the Queen's amber?~~ Decided on 23 December: [a draw](#0491--the-draw).
2. What is Queen's amber for? Nothing uses it, and Nib won't buy it.
3. The Queen's timer starts afresh when the server restarts, so she is always there after one. Should it be remembered?
4. ~~Which redjaws give way, the hive's or the Open Frontier's?~~ Settled on 23 December with the plan for [0.56](#056--one-world): the hive's nine castes and their behaviour stay, in the frontier's modelled bodies.

## 24 December · The painted faces retire

**Creator decision, 24 December.** "The new face models are so good that the painted ones are definitely out of place. lets remove the painted ones from the character creator." Built in 0.60.2.

**Travellers who already had one** were not mentioned. They get the new face made after the same painting, and keep everything else they chose, so that nobody is left with a face nobody can pick. The host can send anyone back aboard to choose again.

**The residents and shipmates** get new models too, whose looks their builder chooses. Not built yet.

## 24 December · New names for the peoples

**Creator decisions.**
- **The Thoom become a frog people, the Frosk.** This carries out [the decision of 17 December](#17-december--direction-after-037). The reason: the game is "evolving into it's own special world, and I don't want it to get handicapped or held up because of being accused of copying Clan Lord's work."
- **The Zo become the Knott.** "I like Knott. The confusion adds so much flavor and fun dialog. These are strong characters, but not always the brightest." The creator's own lines are aboard the Marigold: "Are you a Knott or not?", "You've been Knotty!!!!" and "You smell like a mountain. Not a compliment."
- **The Fen become the Minou,** French for a kitty. In French it is also casual slang for a woman's private parts. The creator knows, and prefers it "despite the reference. It may end up working in our favor, and used as both the actual name of the race, and a slang term to demean them as being weak?" So **Minou** is the people and **minou** is an insult for somebody weak. *Recommended:* the insult is heard from others, mostly said to each other, and the Minou take it as a compliment. The game never makes the French joke.
- **The Elves become the Alder.** One Alder, two Alders. *Where it comes from:* Danish *elle* can mean both elf and alder tree, which is how an old elf king is usually said to have become [the "Alder King"](https://en.wikipedia.org/wiki/Erlking).
- **Human, Dwarf and Halfling stay.** The creator asked about Hume, and thought Dwarf "too iconic to change" and Halfling likely the same. Hume was set aside because Final Fantasy XI and Tactics Advance use it.

- **The Frosk have three kinds of head:** common frog, bullfrog and horned frog. "Use all three kinds". One of the men keeps "the eyes pointing in different directions. I absolutely adore that detail".
- **Crowns are for Frosk women only,** and chosen like a hairstyle. "I think that would make them more appealing for women and help differentiate a male and female frosk, and an added customizable feature". *How it is being built:* horns, skin fringes and rows of bumps in place of the old crests. The horned man gets blunt brow ridges instead of points.
- **Hats, hoods and helmets come before ornaments.** To the session that made them: "need to be careful with some of these accessories that they don't impact hoods or other hats/helmets/headgear in the future." Whatever is worn in the hair goes away while anything is on the head.

These names had a quick search each, not a trademark check. Players read them now. Files, code and saves keep `elf`, `zo`, `thoom` and `fen` until the faces are done.

**Recommended, not decided.** Not only the name: a real frog's head, smooth skin, and a trade other than sailor and scholar. The painted bodies stay. The painted heads go when the new ones are done.

**Clan Lord's own work was still in the repository** when this was written: two manual passages, two maps and the star patterns of the zodiac. It was [taken out later the same day](#24-december--clan-lords-own-work-taken-out).

## 0.60 · Plash's mirror

### Creator direction

- You choose your looks in the first talk with the barber aboard ship. [The full list](looks.md) covers skin, hair, beards, faces, furs and patterns.
- Thoom men's heads smaller, both Fen heads larger, and the Halflings' faces level.
- Reshaped faces were "the most disappointing". New ones are tried for the Human man only before deciding.

### Choices made in answering it (prototype tuning)

- **Chosen colours, not a colour wheel.** [Every one was looked at on a figure](art/looks/swatches.jpg) and keeps the painted look. Nobody can turn up neon.
- **Hair in green, teal, indigo, plum and rose** is open to everyone. Stone greys are only for Dwarves and Zo. Moonlit, birch and dusk are only for Elves.
- **Thoom get markings and a crest colour** in place of hair.
- **Everyone gets eye colour, a surprise, and a view at play size.** A human head is about 13 pixels tall at the usual zoom, so what looks good up close can vanish.
- **Whoever thinks again keeps what still fits.** Skin and hair go from a Human to a Dwarf. A skin doesn't become a coat.
- **Looks are only a picture.** They change nothing a traveller can do.
- **Heads at 86% and 122%.** Chosen from [four sizes each](art/looks/head-sizes.jpg).

### Proposals, not built

- Face and skin for good once ashore. A barber in Pebblewick changes hair, beard and crest for a few glints.
- Fen men choose cheek ruffs where others choose beards.
- Villagers use the same colours, so that they stop sharing two faces.

## Inside, the outside is hidden

**Creator direction (24 December).** Nobody inside a building should see outside. Light comes in at the windows, and the change is smooth, as at the cave. This replaces the tavern's earlier rule that the street stays visible through both exits. The tavern was the trial.

**Choices made in answering it (prototype tuning).**

- **A warm dark, not black.** The cave is meant to frighten. A tavern should feel like shelter.
- **The dark follows the traveller's place, not a timer.** At a full run the room takes about a second and a half to cross. A timed fade would blink.
- **Three metres of street stay visible at each door.** It shows the way out in a dark screen, and who or what is coming in.
- **Real light through the real windows.** The roof still stops the sun, and the openings are where the model has glass. The first idea was light painted on the floor. This way it moves with the hour, falls on people too, and uses the shadow the game already draws.
- **The awnings throw no shade while the roof is lifted.** Otherwise the doorways would be dark all day.
- **People and creatures in the street can be heard, not seen.** Nothing about the rules changes. A creature can still come in, and shows from the doorstep.

**Where it came from (creator, 24 December).** A playtester thought the building moved while in its basement. It was the perspective: the street stays drawn around the cellar at its own height. The creator likes losing sight of the surroundings for its own sake, for being "immersed inside the building", and wants buildings made this way from now on. It also spares a large, castle-like building the question of how the ground shows above or below its floors.

**To decide.** Whether losing sight of the street is worth it when a friend waits outside or something follows you.

**The mayor's house and the Marigold (creator, 24 December).** "Do both the mayors house and then boat together next." The boat was the creator's idea: hide the sea below, so that stepping out on deck the first time gives "a bit of a 'wow' moment", and have the traveller look out at a sunset before they are sent back to bed.

**Nobody aboard says when they will land (creator).** The crossing may be scripted, but the arrival is at the server's hour, so the captain "shouldn't estimate when we arrive what the time will look like". `tests/voyage.gd` looks for such promises in everything said aboard.

**Choices made in answering it (prototype tuning).**

- **On stairs the dark follows the climb, not a timer.** Half way up, where one floor gives way to the next, only the traveller is lit. On the ship the deck and the sea then come up together over the last steps.
- **They still know they are at sea.** The view rolls a little more below than on deck, the light from the portholes slides about the floor, timbers creak.
- **The day passes in the hold,** where there is no daylight to see it by. The captain says so.
- **The sunset is not a stage of the crossing.** By the time it plays, the save already says they are off to bed. The server has nothing new to check, and leaving in the middle loses only the view.
- **The camera is taken for the sunset, and only then.** It is the outlook camera from the bluffs, turned to the sun from any of the three views. Any key that closes a window gives it back.
- **The first land shows off the bow at the sunset.** The ship was moved some 50 m north for it. From the old spot the edge of the world's tiles showed on the water.
- **Newcomers may now land at night.** That follows from landing at the server's hour. The deck lanterns and the pier's lights meet them.

**Snow and rain stop at a roof (creator, 24 December).** "Fix the snow falling inside buildings and other things (tents, etc)."

- **It is a rule, not a picture (prototype tuning).** Hiding the flakes would have been cheaper, but a torch would still have gone out inside a tavern. So the server knows the roofs too, which is why host and players update together.
- **Boxes written by hand, not worked out from the models.** Measuring each roof triangle by triangle would call every eave and branch a shelter. A test measures them instead, and asks for a line when a new prop has room underneath.
- **It is always fair at sea.** Newcomers are promised a sunset. The world's weather meets them at the pier.

**Puddles and summer thunder (creator, 24 December).** "What if rain added some random mud puddles in some places?" And "lightning flashes and thunder for some summer storm systems". The answer, agreed before it was built:

- **Puddles** in the same places for everyone, mostly in road ruts and hollows, filling as it rains and drying after. 0.59 already drew some, but they looked like dark stains. Looks and a splash underfoot only. They slow nobody.
- **Thunder** in some summer storms, not all. Everyone sees the same flash, worked out from the shared clock, and thunder follows by distance. It shows at the windows indoors. Lightning hurts nobody. Flashes are soft and single, with a setting to turn them off, because flashing light can harm some players.
- **They show more sky than real puddles would (prototype tuning).** Seen from so high up, true water is nearly black, and looked like tar.
- **A flash stays under half of daylight (prototype tuning).** The first try turned midnight into noon. The nearest strike now gives a blue dusk for a moment, and most are fainter.
- **No bolt is drawn in the sky.** The camera looks down, so it would hardly ever be seen.
- **Thunder needed the server, puddles did not.** Which storms have it follows from the number the server keeps to itself. That one byte is why host and players update together again.

**To decide.** Whether a first landing at midnight is worth having. If not, the gentlest fix is more light on the pier, not another clock.

## 0.59.1 · Keep running

**Creator direction, 24 December.** "Pressing a button, such as accessing your inventory, or E to pick something up, or to talk to someone, shouldn't cancel mouse tracking movement. That's annoying. If you're talking to someone and stray too far away from them, the dialog could auto close and you keep moving." And: "run up behind another player, pull them to swap positions, and keep right on truckin'!"

**Choices made in answering it,** open to change.

- **A click is what stops you.** While a conversation is open, the first click stops you and leaves it open, and the next closes it. Clicking on somebody stops you and speaks to them, so there are two ways to talk: **E** in passing, a click to stay.
- **A conversation reaches 6 metres,** not 3. At a full run you are past somebody in under a second, too short to read a line. Now it lasts a little over a second. You still have to be within 2.65 metres to begin one.
- **The pointer on an open page doesn't steer.** Otherwise pointing at a shirt would send you running at your satchel, which is a good reason to have stopped you before. You hold the course you were on a third of a second before the pointer got there, about when it set off. The map reaches almost to the middle of the screen, so there it still steers. *Changed by the creator [on 2 January 2027](#2-january--glass-on-the-run): it steers over every window, and only a conversation holds your course.*
- **Esc does one thing at a time:** it closes what is open, then stops you, then opens System. It used to close and stop at once.
- **Still standing:** resting, having your wounds tended, starting a work, the System window, full screen.
- **V too.** The view turns under you and you go on the same way across the screen, which is a new way across the land.
- **What the hands were doing still ends** when you open a page, pick up or talk: a bow held up, mending yourself. Only the feet changed.

**Open.** Changing places needs no consent, as since 0.32. It no longer slows the other person, which takes away most of the nuisance. Either of you must wait two seconds before the next. Does running past people through a doorway feel friendly, or pushy?

## Blows that land

**Creator direction (23 December).** A hit should sound like the weapon connecting, with "a blood splatter. or some kind of feedback that your hit connected".

**Choices made in answering it (prototype tuning).**

- **Blood does not say how much a blow took.** Creatures' Health is kept from players online, so every blow looks alike except the last.
- **Sight and sound wait 0.12 s for the blade.** The rules still settle a swing as it begins, so timing, Balance and results are unchanged.
- **Blood is red for beasts, blue for spiders and crabs, amber for redjaws.** The colours are in `blows.gd`.
- **No screen shake, no pause on impact.** Both change how movement feels, which the creator has approved. Either can be tried later, by itself.

**To decide.** Whether players need a setting to turn blood off. Drops and marks would be simple to leave out while the sound and the flinch stay.

## 0.58 · The passage to Pebblewick

### Creator direction

- Everyone begins aboard a ship from the mainland, hooded, and leaves it as themselves. The order is washroom, mess, barber, captain, rats, sleep, port.
- **Two washrooms.** You go into the washroom of the gender you choose, and can swap freely until you leave. The doors carry the usual pictures of a man and of a woman in a dress, not words.
- **Changing people** means putting the cloak back on, from the closet in your cabin, and talking to somebody else in the mess.
- **What people say.** They wonder if you are one of theirs, are sorry not to have been right, and joke about your height against the cloak.
- **Room.** The first ship felt cramped. A newcomer needs space to learn steering by mouse. The stores and the rats are in a large open hold below.
- **Choices are final ashore,** after a warning.
- **The new human models replace the original one.** The hooded figure may serve game masters.

### Choices made in answering it (prototype tuning)

- **You sail alone, online too.** Nobody else is aboard, so nobody blocks a doorway or sees you undecided. The cost is that friends can't make the crossing together. They meet on the pier.
- **The crossing runs on the player's computer.** The server is told how far they are, only as a bookmark, and doesn't trust it. A cheat could skip the rats and would gain nothing: everyone gets the same dagger and four glints, once. [Why that is safe](technical-architecture.md#058--the-passage).
- **The dagger is a picture for now.** It hits like the old sword. Making it weaker would change every early fight, so it waits for a decision about weapons.
- **Falling to the rats costs nothing aboard.** You get up again beside the hatch with full Health.
- **Earlier travellers don't sail.** They keep everything and become the nearest painted figure. `sail NAME` lets the host offer the crossing.
- **Human residents wear the two painted human figures in their own colours.** The host and the training master lost their beards by it.

### Proposals, not built

- Hair and skin at the barber. *Colours are built in [0.60](#060--plashs-mirror).*
- Clothes that show on painted figures. The smallest experiment is one figure with a removable cape or shirt.
- A weaker dagger, and the first sword as something to earn.

## 0.57 · The archery yard

**Creator decisions, 23 December.**

- Training targets stand in the fighters' yard, and somebody there gives a training bow and free ammo.
- Anyone can use the training bow. It does nearly no damage to a real creature.
- A target in reach gets the circle that creatures get.
- How real bows and equipment are come by is specified later.
- Merge once the yard is in, for players to try.

**Choices made in building it,** open to change.

- **One twentieth of a blow an arrow.** A whole quiver is one sword blow, for twenty swings' worth of Balance. It can fell a rat, slowly, and nothing worth hunting.
- **A creature hit by a blunt arrow still comes.** So the bow can get you hurt, and can pull a creature about. It never draws one off somebody it is already after, so that nobody is robbed of a fight, or saved from one, by a toy.
- **It is a loan, not an item.** The traveller is remembered as having been lent one, in the same list as places visited, so saves stay at archive 14. It can't be sold, dropped or lost.
- **Arrows are free and refill on a greeting.** With nothing to gain from the arrows, a price would only be a chore. They are not saved, so signing in again fills the quiver too.
- **The targets teach nothing.** No practice for shooting straw: standing still at a target would be the best way to train.
- **The bow is lowered by whatever else you do:** a torch, a moonstone, work, a rescue, or falling.
- **Learning from a kill reaches 12 metres,** not 9. The bow reaches 9, and the creature or the archer may move between the hit and the fall.

**Still open:** should being bitten spoil a draw; should drawing sooner be a lesson of its own when bows are real, and not part of Aim (recommended, so that being an archer is a choice); what a real arrow costs.

## 0.56 · A bow to try

**Creator decisions, 23 December.**

- Right click, hold and drag shows the shot; letting go looses it. It stops a runner and turns them to aim behind.
- Aim goes opposite the cursor, with a curved line for the distance. The creator finds this more intuitive than Claude expected.
- Out of ammo you can still aim, and nothing happens. With no ranged weapon you only turn.
- Creatures do not ignore distant hits: that breaks immersion. They notice from further off instead.
- Weapon ranges stay manageable even with training, and ranged weapons do less damage.
- A newcomer sniping some enemies at the cost of ammo is fine.
- After playing it: strength comes from the distance between the character and the cursor, never from where the button went down, so that ranges can be learned.
- The curve takes time to grow to the distance asked for, and training shortens that time.

**Choices made in building it,** open to change.

- **Range 2.5 to 9 metres.** Nothing trained moves it. Training still makes arrows surer against stronger creatures, and lucky ones heavier.
- **Aim decides hits.** There is no roll to miss, as a swing has. An arrow still glances off a creature well beyond you, as often as a swing goes wide of one.
- **Half a blow for the Balance of a whole one,** 31. The longest shot takes 1.5 seconds to draw untrained, standing still, and shorter ones less in proportion.
- **Aim shortens the draw,** for now: 1.3 seconds at 10 ranks, 1.0 at 50, 0.9 at 100, and never as little as 0.75. A lesson of its own would be saved with the traveller, and `main` would then refuse that traveller. It would also be sold online, where there is no bow. It can follow when bows are real items.
- **Asking for more takes more drawing.** Holding a short pull and flicking the cursor away no longer gives a long shot at once.
- **The view levels out while you aim,** and for six seconds after, as it does in a sword fight. The same pull is then the same distance on the screen everywhere.
- **It comes for you up to 12 metres past its usual limits,** then gives up, goes home and heals.
- **No rule against sniping what can't reach you,** as decided. It costs arrows.
- **Space as well as the right button.** Steering was meant never to need a held button on a trackpad.
- **Trees, fences and walls stop an arrow** at any height, and the line ends there. Water does not. Residents are never hit.
- **Left as they were:** ambushers, lures, the hive, granary, barn and mill rats, wolves, bears, moose, boar and toads.

**What a perfect archer can do.** A scripted archer against one creature at a time, untrained, on endless flat ground, six fights each. The hands of both were as good as the creature needs, so nothing glanced off. No real ground or player is this kind, so read it as the limit.

| Creature | Bow | Sword, standing still |
| --- | --- | --- |
| bristleback | 20 s, 10 arrows, unhurt | 7 s, lost 59 Health |
| grey strider | 30 s, 10 arrows, unhurt | 7 s, lost 56 |
| holt hound | 43 s, 12 arrows, unhurt | 9 s, lost 82, won 4 of 6 |
| gloam hound | 124 s, 22 arrows, unhurt | lost all 6 |
| mossback | 57 s, 24 arrows, unhurt | lost all 6 |
| surf hound, faster than a runner | lost all 6 | lost all 6 |

Those are from the first version. With the 1.5 second draw the bow's rows are the same within three seconds and as many arrows, still unhurt. At 100 ranks of Aim the holt hound takes 35 seconds and the gloam hound 101.

So time and arrows are the whole price of the bow, and both of the hardest wins took more than one quiver. **Open:** what an arrow should cost, whether being bitten should spoil a draw, and whether a pack on real ground is a fair answer to it.

**Later:** real bows and arrows as items, darts and Ranger training. Online play came with [0.57](#057--the-archery-yard).

## 0.56 · The System window and two keys

**Creator direction, 23 December.** Self-heal goes to a number, "like 5", and the map to **M**. A system menu with some basic settings, and a list of keys that "doesn't need to be editable but should show all the dev keybinds for now".

**Choices made in answering it:**

- **Esc opens it, last.** Esc still stops you and closes what is open. Only with nothing left to end does it open System. There is a cog at the lower right too.
- **5 answers first.** In a conversation the numbers are choices, so there 5 is the fifth. Mending was never possible while talking.
- **It does not pause solo play,** like every other window.
- **N does nothing now.** It is free for something else. (Since 0.58 it is a development key for solo play.)
- **Settings are remembered,** the camera angle and the frame rate readout included. Before this, only sound was.

## 0.56 · One world

**Creator decision, 23 December.** Merge the whole Open Frontier into the current game, first on a branch. Later the same day the creator asked for it on `main`. The plan the creator approved:

- **Redjaws.** The hive's castes, numbers and swarming stay. They wear the scout and warrior bodies made for the frontier. The frontier's own three dens by the burrows are gone. Its colony in the Blackspruce stays, now as the hive's scouts and warriors.
- **Water.** `main`'s clear water everywhere, including the frontier's rivers and lakes, with the frontier's painted ground and trees.
- **The toll stays at 500 ranks and 12 glints.** The creator confirmed it after seeing how long that takes now, below.

**Prototype tuning made while joining them,** open to change.

- **The new predators were strengthened as `main`'s were.** Both versions began from the same creatures, but `main` made the dangerous ones tougher after the frontier's were set. Wolves, moose, bears and Old Marrow moved by about as much as the hounds and mossbacks had. [Bestiary](bestiary.md#the-wild-things-of-048).
- **The rolled dens are kept in a file,** [dens.json](../tools/penobay/dens.json). The generator scattered 1,400 dens by dice, so adding one person or place moved every animal in the region. Now only a den that something new would crowd is left out.
- **F9 lists the hive too,** a floor at a time.

**Questions for the creator.**

1. ~~May the four hardest creatures go back down?~~ **No, the creator's raise stands** (23 December): Old Marrow and the elder mossback at 25, the old bear and the bull moose at 24. `main` uses the same number for how hard a creature is to hit, so the last two are as hard to hit as the Redjaw Queen. In scripted fights of three tries each:

   | Who | Against | Before | Now |
   | --- | --- | --- | --- |
   | A regular three, 170 ranks each | old bear | won 2 of 3 | won none |
   | The same, 420 ranks each | old bear | won in 13 s | won in 23 s |
   | The same, 420 ranks each | elder mossback | won all | won none |
   | The same, 650 ranks each | Old Marrow | won all | won none |
   | A lone Fighter, 650 ranks | bull moose | won all | won 2 of 3 |

   Even a Fighter of 700 ranks lands only 68% of swings on the elder mossback, where it was 99%. None of the four becomes the quickest way to learn, for one or for three, so the projections below hold. Old bears live only in spruce woods, the nearest 2.4 km from Pebblewick. An elder mossback stands 940 m from it, south of the East Road, but it is slow and wakes only to someone close by.
2. ~~Is 500 ranks still the right price at the toll?~~ **Yes, it stays** (23 December). Free passage, projected at five hours of play a week ([table](economy.md#ranks-over-years-of-play)):

   | How they play | Hours to 500 ranks | About |
   | --- | ---: | --- |
   | In a regular three | 67 to 85 | 3 to 4 months |
   | A third alone, the rest in company | 111 to 118 | 5 to 6 months |
   | Healer, always alone | 308 | 14 months |
   | Fighter, always alone | 500 | almost 2 years |

   `main` without the frontier gives a lone Fighter 516 hours and a lone Healer 303, so the merge is not what makes it long. Anyone can pay 12 glints for a crossing, and the timber road goes round.

## 0.48 · The open frontier

**Creator decisions, 22 December.**

| Decision | In the creator's words, or close to them |
| --- | --- |
| Distance | "I don't feel like settlements should be within a couple minutes walking distance of each other." The [Reach page](penobay-reach.md#5-world-scale--architecture-creator-direction) asks for 10 to 15 minutes. |
| The lakes are settled | "Lakes should be quite large", and Crosswind keeps "that specific shape from the mock up image". Mudpool and Longreach moved north to make room. Approved as "perfect!" Don't redraw them without asking. |
| The timber mill | It stands on the right bank by Chum's Toll. Logs floated down from the logging camp were landed and sawn there to build Fort Rostock's blockhouses and high fences. |
| Chum's Toll is guarded | Soldiers turn away anyone under "500-700 ranks" as too weak to help the fort, unless they pay. Anyone who meets it passes freely. |
| F9 | A list of landmarks to teleport to. |
| Fighters and the toll | "Raise the limit on the 4 hardest creatures", so that 500 ranks can be reached. |
| The timber road | The way round the toll "was by design". |

**Prototype choices, open to change.**

- **500 ranks and 12 glints.** 500 is the low end of the creator's range. Both are one number each in gates.json.
- **What counts as ranks.** Every completed rank in every skill, together. Players never see the number, so Edda gives her opinion in words that change as they near it.
- **One payment, one crossing.** Coming back is free, so nobody is stranded on the far side.
- **Cattail Shallows now needs the crossing lesson** (Pathfinding 1), as the Reach page asks. That also closes the southern way round the toll to the untrained.
- **Animals keep to their country.** Outside Pebblewick, nothing that fights has a den within 100 m of a settlement's spring. The fort has the closest neighbours, as the front should.
- **Sleeping creatures.** Those further than 60 m from any traveller stand still and cost almost nothing. Nobody is ever sent them.
- **The farms stay close.** North and South Farms are 1 to 2 minutes from Pebblewick. They are its fields, not settlements.
- **Six kit models were replaced** by original ones: log cabin, stilt hut, watchtower, two tents and the signpost. The CC0 originals are in the Git history before this version.

### Open questions from 0.48

1. **Is 11 minutes right?** It was chosen on paper. Walk one road before anything else is built along it.
2. **Is about 2,000 kills the right price for free passage?** At one a minute that is over 30 hours. The toll is there for everybody else. The number in gates.json is the quickest thing to change.

**Settled on 23 December.**

- **Fighters can reach 500 ranks** (the raise described here [was confirmed for 0.56](#056--one-world)). They used to stop near 345, because nothing alive was hard enough to learn from. The creator chose to "raise the limit on the 4 hardest creatures". Those are Old Marrow and the elder mossback (now 25), and the old bear and the bull moose (now 24). An earlier note here named the black wolf, black bristleback and Redjaw warrior instead. They are far weaker, and raising them would have taken a Fighter about 6,000 kills.
- **What comes with it.** A strong friend's share of practice from these four now reaches only companions within about 10 levels of 24 or 25, so newcomers learn nothing from standing by.
- **The timber road round the toll is by design.** From Saint Jonn's Bridge by Cedarhearth and the logging camp to the fort, about 20 minutes on foot against 11. Don't close it.

## 24 December · Chum, Tibb and Tolliver

**Creator direction.**
- **Chum** "needs to be the most generic human man in existence." "He's a lout, dirty, unkept, lazy. He claims his father was some kind of royalty on the mainland, but never elaborates. He spends his days fishing and doing not much else. No one is sure why he has such a big house, or why Sella is so kind to him."
- **"Pebblewick doesn't have a mayor."** "So the idea that Chum is the mayor is a tongue-in-cheek joke to everyone. Chum plays along, and may make some mayoral proclamations while fishing by himself."
- **"Any early game quests may send you to see the mayor, with no details.** Maybe someone who greets you after coming off the boat."
- **No weekdays,** and no scripted moment: "Maybe he declares it a fishing holiday and then returns to his fishing?" "Shouldn't be a scripted event though where he says it immediately after Tarn."
- **Tolliver** is "an imposing Knott taking the tolls". Chum's Toll is "a compounded joke that the tolls they collect go to the fake mayor... which of course they don't."

**How it was built,** open to change.
- **He sits where you land.** A newcomer who is told to find the mayor has just walked past him.
- **Tarn comes to meet you** if he is anywhere about the pier, and says it once. In the evening he is in the tavern, and nobody does. He says it again when you first speak to him.
- **Four things nobody will answer:** the father, the house, Sella's kindness and the toll. People have theories, and they don't agree. [The lore](lore.md) has them.
- **There is no reward.** "Approved" is all you get, and Tarn asks about it once.
- **He looks round at whoever stands beside him,** and stays sitting. He has a bite now and then and does nothing about it.

## 24 December · The supply road

**Creator direction.** "The road between Fort Rostock and Pebblewick should be clear and well travelled, maybe larger. That's how supplies get to the fort from the sea."

**What was wrong.** The road was 10 m wide, but it wasn't clear. It had been given its bends after the camps along it were placed, and ran straight through three of them: a log cabin and a market stall before the toll, a picnic table and a fence at the halfway house, and the walls of a ruin before the fort. The gateway at the toll was 1.6 m wide. Four dens lay in the middle of the road.

**What was done,** open to change.
- **13 m wide** from the edge of Pebblewick to the fort. The north and south roads stay at 8 to 9 m, so this is plainly the main one. Inside the village it keeps its width.
- **It runs past those three places, not through them.** The road bends a little further south at the halfway house, and the ruin now stands beside it. No tent, wall, tree or stone reaches into it between the village and the fort.
- **A gateway at the toll** that takes a loaded cart, about 6 m.
- **The four dens are 30 m off the road,** two reed stoats, a bristleback, three dusk stoats and two holt hounds. None was taken out of the world, so there is as much to hunt as before. Wild creatures still wander, so the road is clear and not safe.
- **Carts with their loads** at four resting places: near Wenna, at the halfway house, before the toll and on the way to the fort.

**A carrier who really walks it: built, 25 December, in 0.70.** Barrow, a Knott who thinks the goods are passengers and the cart a coach. The creator, asked about one: "the walking carrier - it should be built to be efficent and not cost when no one is around anyway. we should keep that in mind as this world grows exponentially."

On who he is, to the lore session, passed on word for word: "I think that'd be cool. He needs to be as deranged and eccentric as the rest of the world. If he somehow gets killed by a monster, a healer should be able to raise him so he can continue on his path. No need to build a wisp mechanic with him." Then: "Yes, build Barrow". His lines are the lore session's. Everybody he meets, and everything he says, has the same number of passengers all day.

What was built, with numbers open to change ([haul.json](../game/data/haul.json), [coach.gd](../game/coach.gd)):
- **Where he is comes from the world's clock.** The road, the stops and the hour say it. Nothing runs, is saved or is sent while nobody is near.
- **One way a day.** He leaves the pier at half past six, stops with Wenna, Mab and Tolliver, and is at Oswin's stall about ten in the evening, 65 real minutes later. He sleeps there and goes back the next day, empty.
- **Somebody in the way, or talking to him,** makes him wait. He catches up once nobody is looking.
- **Creatures can bite him,** but only while a traveller is near, since otherwise nothing happens on the road at all. What lives by the road is used to him and takes a third as much notice of him as of a stranger. In eight simulated journeys with somebody walking along he fell once. Before that rule it was three in four.
- **He lies where he falls until a Healer raises him.** The creator: "I'd say let him lie there until someone heals him.  And maybe vendor in Fort Rostock's prices go up higher the longer he stays dead?" Where and since when is all that is ever kept, so a restart doesn't raise him. His fall doesn't grow deeper, so any Healer can do it. He has no wisp.
- **Hurt, he stands still for whoever comes within two metres,** in case it is a Healer. He mends by himself too, in under two minutes, so nobody can keep him there.
- **Only a Healer raises him.** Asked whether somebody without one could send Hesk for him instead, the creator: "No - players need to coordinate to raise him, and this is a small experience gain opportunity for healers". So nobody in the world does it for them, also when playing alone. One Healer is enough.
- **Raising him teaches a Healer a little** (0.72.2): 40, as much as a mill rat teaches a beginner, the same for every Healer however much they know, and once a day of the world each. Until then it only taught whoever was there when the creature that felled him fell too, so a Healer who was fetched had nothing for it. That part is as it was, and one creature teaches it once. The number is a first guess.

**Oswin sells something now:** bandages, for 3 glints. Each day of the world that Barrow lies on the road adds one glint, up to 6 more. The price comes down when the next full coach reaches the fort, not when he is raised. Nobody is ever paid more for anything, so nobody gains by leaving him there. Chum, Wenna, Mab, Tolliver and Rook, the sergeant at the gate, can say whether the coach has been by, each what they know.

**The bandage** is a first guess, and nobody has played it. One Health a second up to half of full Health, only standing still with nothing after you. It is used up when it goes on, and a bite tears it off. It never raises anybody and teaches nothing. For comparison, a new Healer mends 2 a second, up to full and in a fight. The class session asked for less than an ember does, and for bandages to rise the least of all once there is more to sell.

**Not built, and open:**
- **Rations** wait for cooking. Arrows wait until everybody who can buy them can shoot them.

### An empty place costs nothing

**Creator direction,** the same words, for everything from here on. Built on 25 December for the people who live in the world. Measured on Linux without a screen, one traveller far from everybody:

| Residents | Each step before | Each step now |
| --- | --- | --- |
| about 50 | 0.07 ms | 0.002 ms |
| about 5,000 | 11 ms | 0.002 ms |

- **Only who is near is looked at,** on the server too ([residents.gd](../game/residents.gd), [folk.gd](../game/folk.gd)). With people about it is 0.03 ms, however many there are elsewhere.
- **Bodies are made when somebody comes near,** and put away again ([neighbors.gd](../game/neighbors.gd)). The world starts with 294 MB in use where it had 457 MB.
- **For anything new:** what it does while nobody is near should be nothing, or something that can be worked out from the clock when somebody comes.

## 24 December · Earth, Sun and Moon

**Creator decisions.**
- **Keep the three:** Earth, Sun and Moon stay under everything, though Clan Lord has them too. What they mean becomes ours.
- **Everyone is born in debt.** Your body is on loan from the Earth, your warmth from the Sun, your dreams from the Moon. "Pretty good as a base concept. Lets keep that."
- **Sun and Moon change places.** Fighters lean on the Earth, healers on the **Sun**, scholars on the **Moon**.
- **Our own origin story,** and the zodiac made out of it and out of what the world has already become.
- **A sky full of debts.** Every other star is a debtor who has lived, sending light back until the debt is paid and the star goes out. The twelve of the zodiac are the first debtors, and burn forever.
- **The twelve as they stand,** spring first: the Bear, the Swallow, the Two Stones; the Queen, the Late Arrow, the Heron; the Axe, the Lantern, the Bell; the Antlers, the Kettle, the Wolf.
- **Whoever departs gets a new star** for two nights of the world, somewhere in a wide patch round the month's figure, a little brighter than the rest. Everybody sees the same one, and nobody ever says why. Every other star stays fixed, so that a new one can be noticed. Both are built (0.60.1).
- **Departing is Clan Lord's mechanic too,** and is to be talked over again.
- **The Sun's followers are the Requited,** "funny and harmless at first glance, but the deeper you learn about them, the more unsettling they become - like most fanatics". Paladins rely on them, and they may be the main force behind the soldiers and knights who go into the Blackspruce and inland. [More](lore.md#the-suns-followers)
- **The Requited have monks,** in a monastery high in the mountains beyond the Blackspruce that nobody can reach. They don't speak, they hum, as a solar ember does while it heals. Those who have finished climb to the peak and make their bed in the snow. [The creator's text](lore.md#the-monks-in-the-mountains)
- **What keeps everybody from the monastery finds you by your warmth.** A healer can't hold an ember there for very long "or it'll attract 'them'". The scholars' blue glow is cold and safe. [More](lore.md#them)
- **The wisps in the Blackspruce are those knights.** The deeper in, the likelier you meet one. Nobody ever says whose they are.
- **Chum is a lout who fishes all day,** Human, "the most generic human man in existence", and lives in the mayor's house in Pebblewick. There is no mayor. That he is one is everybody's joke. Nobody knows about his father, how he came by the house, or why Sella is so kind to him.
- **His brother Tibb is child sized,** talks with nobody and mumbles about the time, the season and the zodiac as he wanders about. He's always right, and some people call him Saint Tibb. Children are exceedingly rare in this game. [More](lore.md#chum-and-tibb)
- **The bridge stays Chum's Toll,** with Tolliver, an imposing Knott, taking the tolls. Who profits is an open mystery, and it isn't the Requited.
- **Pebblewick is the only port.** Supplies for Fort Rostock come by sea and go over the bridge, on a clear and well travelled road.
- **The days of the week aren't called what we call them.**
- **Nobody on the island has a clock,** probably. People go by the sun, the moon, the tide and their legs.

- **The lock between fighter and healer goes.** A healer may use a bow, and a fighter may carry an ember. This undoes the permanent choice of the first healer. Trainers [pull ranks across](lore.md#trainers-that-pull) from the other sides, so nothing lies idle, and a class is an area where trainers gather. Numbers are being worked out. Not built.

Drafts, pictures and the list of what is still open are on the [lore page](lore.md), with spoilers. In the game so far: the twelve figures, stars that stay put, and the new star.

## 24 December · Classes without a lock

*A session of its own works this out, on the branch `claude/lore-classes`. Nothing here is built. The rule about trainers and the numbers so far are on the [lore page](lore.md#trainers-that-pull), with spoilers.*

**Creator direction.**
- **A trainer halfway between Earth and Sun leaves both alone,** and somebody half and half heals about half as well as a healer. A fighter who dabbles heals only minimally.
- **Find out which trainers fit each class,** those we have and new ones. Archery needs trainers, and so do things that are thrown, darts and perhaps poisons, and whatever else gives a class its feel.
- **Specialized, powerful trainers open by ranks in their own direction.** When and how is to be worked out.
- **Abilities of a class on the number keys** may come, "one or two maybe at best, if any at all".
- **A people should make a measurable difference, above all early.** "This doesn't mean a halfling can't make an excellent end game mauler." A Halfling may begin with much Balance and dodging, low to the ground and nimble, but with very low damage, accuracy and Health. Some peoples suit some roles better, especially early. After 1,000 ranks or more "that divide is almost impossible to notice".
- **Travellers stand right in the middle,** and are still a class.
- **The limits on crafts need rethinking,** since they hung on the guilds.
- **First steps towards the Moon.** A trainer at the moonwell might teach you to glow blue in dark places, so that you need no torch. It goes into a book of spells or abilities, from which you put it on a key. It costs Spirit, and runs out.
- **Two opposite ways with Spirit.** Scholars get a large pool, and may learn to meditate: it comes back slightly faster, but you must sit still and are open to attack. Healers get a small pool that fills by itself and much faster.
- **For somebody new, Spirit comes back incredibly slowly.** The people matters here too: a Frosk begins with a lot of it, a Knott with very little.
- **Some residents who pay attention to the shrines notice how far you lean,** and talk to you differently. [Drafts](lore.md#who-notices-how-you-lean)

## 24 December · Clan Lord's own work taken out

**Creator decision.** The game should not be "accused of copying Clan Lord's work". Three things had been in this public repository, and the third in the game since 0.59. They were taken out on 24 December 2026:

- **Two passages from its manual.** [Our notes on them, and links to the originals,](manual-inspiration.md) stay.
- **Two maps by its players,** in `docs/maps`. [Credits and links](0.35-world-geography.md#credit-for-the-two-maps) stay.
- **The twelve star patterns of its zodiac,** with their names and order. The months were numbered 1 to 12 and had no figures until the creator chose [new ones](#24-december--earth-sun-and-moon) later that day. The moon, seasons, weather and other stars are as they were. [Our picture of the winter sky](art/seasons.jpg) showed two of the patterns, so that part was drawn again.

They are gone from today's files. The Git history still has them.

## 0.77 · Danger

**Creator direction, 25 December.** *"There's still large swaths of land with no danger. Creatures need to be more random and widespread in their environments. I shouldn't be able to run for 10 minutes and encounter only one or two creatures that are easily avoidable. There's almost no risk for a new character running to Cedarhearth or beyond. Those journeys need to be very risky especially for newer players. The exception should be the road to Chum's Toll, since Barrow travels that road, it should be infrequent that he dies."* Aggro and follow distances may grow "by quite a bit", with "new and random enemy AIs", more types of creatures and recolours. The same day the creator asked for a review of what new players hunt, where, and until when. It is in [hunting](hunting.md).

**Chosen for the prototype, open to change.**

- **Dens move while nobody looks,** instead of creatures appearing out of nothing near a traveller. What lives somewhere is still decided on the map, so a place keeps its character. Where exactly it stands today is luck.
- **Quicker than you, but not for long.** Most of what hunts runs at 7 to 7.8 where a traveller runs at 6.5, for three to five seconds. A gulon is barely quicker and hardly tires. The small newts are slower than a runner, for a newcomer’s sake. Constant speed above the traveller's would make every meeting a fight, and below it none.
- **Tempers in place of more statistics.** Nine ways of behaving, drawn at random for each creature each time it comes back. Each has something to see, because numbers stay hidden.
- **Quiet ground is a rule, not a gap in the map.** No den moves within earshot of the supply road or of a doorstep, and none nearer to a village than its marker is. Whatever chases somebody follows them there all the same, so a traveller can still bring trouble to Barrow.
- **The country hardens with the walk from Pebblewick,** in steps at 420, 650 and 1,050 m.
- **What waits in ambush still surprises.** Crabs, lurkers and toads notice late on purpose.
- **Each recolour has a manner of its own,** by the rule that a variant must be told apart by eye and by habit.

**For the creator to judge:** whether 10 to 14 meetings in ten minutes is right or too much, whether archers should reach further now that most hunters notice first, and whether anybody in Pebblewick should say which way is gentle.

## 25 December · The peoples

**Creator decisions.** The gifts and shortfalls were accepted on 24 December: "Yes, I agree with that scaling." After seeing them measured again, with travellers who exist left as they are: "Build the peoples". [The numbers](peoples.md), with spoilers.

**Until now a people was only a look.** [That was said on purpose in 0.60.](#060--plashs-mirror) This replaces it for the people. Colours, hair and the choice between man and woman still change nothing.

**Settled before the yes:**
- **Travellers who exist stay exactly as they are.** They chose a face and not a fate. Whoever wants to be born asks Tarn for one more crossing.
- **Quick Spirit counts for Healers only,** as the creator decided for [a Fighter's ember](#25-december--mab-and-a-fighters-ember). A Minou Fighter's ten born ranks of it do nothing until they turn.
- **What somebody is born with is outgrown** and never taken away.

**Chosen while building, open to change:**
- **Solo play first.** One word in peoples.json turns it on for shared worlds, once the creator has tried a Halfling and a Knott. *Done on 28 December: "Feels good. Lets merge it". [In shared worlds since 0.91](project-status.md#091--born-to-it-together--28-december).*
- **The seven say what they are good at when somebody claims to be one of theirs,** whether they were asked or not, before it is settled.
- **A blow with nothing behind it** says "It hardly noticed." It teaches nothing, and the creature minds it all the same.
- **Whoever comes ashore born is rested,** so that a Knott doesn't land with a third of their Health missing.
- **N in solo play** lets somebody be born as well, since it is the whole passage once more.

**Not built, and a choice of its own:** a Health bar that is longer for whoever has more. Today a Knott's looks exactly like a Halfling's.

## 25 December · Mab and a Fighter's ember

**Creator direction.** "Start Mab and the coal", from the [plan for classes without a lock](#24-december--classes-without-a-lock). Asked whether a Fighter's ember should mend anybody but refill very slowly: "yes since they don't really get access to spirit regen that's a core healer trainer?"

**So:** quick Spirit belongs to the Healers' own teacher. A Fighter's returns at everybody's untrained pace, and Tending makes their ember brighter and their hand quicker. [How it works, and the numbers](teachers.md#mab-and-a-fighters-ember-080), with spoilers.

**Three other ways were tried or thought through:** embers that can't mend each other (two friends with a coal couldn't help each other), Spirit that comes back faster the brighter the ember (three embers then pass a Healer), and leaving it and counting only hard fights.

**The first figures for that choice were wrong,** and spoke too well of embers. The bots' Healer ran to and fro between two friends who were hurt alike and hardly mended either, so two Fighters and a Healer seemed to learn a third of what they do. The creator chose with those in hand. The choice holds with the right ones, by a wide margin.

**Chosen while building, open to change:**
- A Fighter who had begun with Sella as a Traveller keeps the coal or the ember through the pledge.
- An ember that isn't full is amber, never red. Red is a coal being lit, or a Healer giving their own Health.
- A Fighter's ember goes dark when they go to ground, and theirs can light another's.

**Open, for the day the pledge goes.** The creator wants a web without a lock in the end. The quick return of Spirit can't simply grow with the brightness of an ember: three who are half and half would then pass two Fighters and a Healer. Something else has to say whose Spirit hurries.

## 25 December · Healers not made to be alone

**Creator direction.** Healers "should stop being able to solo stronger creatures due to lower damage output" and accuracy: from about 150 ranks they have a hard time with anything that still teaches them. Until 50 ranks they are to be as fast as Fighters or faster. Asked to confirm the change to Healers who exist: "Yes, change Healers".

**Chosen while building, open to change:**

- **Nobody gets weaker against the same rat.** What a Healer loses with the ranks is only reach: a scout they could beat at 70 ranks is too much at 150.
- **It goes by what somebody has learned,** not by what they are called. Whoever learns as much fighting as healing keeps their hand. Endurance and the like turn nobody by themselves.
- **A Fighter who keeps a creature busy opens it for the Healer.** Without that, groups at gloam hounds came home 25% of the time and not 75.
- **A blow that glances off still turns the creature on them.** So a Healer can step in for somebody, for Barrow on the road too.
- **It is seen, and hardly explained:** "Your blow glances off the scout." Ena has one line for it, after some forty lessons with her.
- **To keep up early on they mend themselves for half the Spirit and a third faster,** at every rank.

**Left open.** A new Healer who only mends beside Fighters at the mill has less to do since the rats fall faster, because the Fighters are hurt less.

## 25 December · Quicker with the rats

**Creator direction.** Fighters who train "should start killing the rats more and more efficiently" and "require less visits back to heal". Asked which comes first, this or Mab and a Fighter's coal: "Quicker rat kills".

**Chosen while building, open to change:**

- **Only easy creatures,** up to a bristleback. Dusk stoats, hounds and the hive's fighters are as they were, so no fight that needs a group has become easier.
- **It comes with Aim and Force,** as hitting dangerous creatures does, and nobody has it before their first lessons.
- **Only the sword.** A bow's arrows would be the next question.

**Left open.** New Healers fall a little further behind, although they were to be as fast as Fighters or faster. Put right [the same day](#25-december--healers-not-made-to-be-alone).

## 0.68 · Healers give of themselves

**Creator decision, 24 December.** The rules for healers that the class session worked out are accepted whole. "Love a healer continuing with their own health", with feedback, "such as a sound indicating they're taking damage". The rest "sounds great". From the direction above: healers have a small pool that comes back by itself and fast, and for somebody new it comes back incredibly slowly.

**Built, with [numbers](economy.md#068--a-new-healer-begins-small):** slow return for everybody untrained; Ena's one combined lesson, Kindling (working name); a new Healer who mends less and pays more; no lessons in the size of the pool from Healers' trainers; mending that counts after the fight; giving of oneself.

**Chosen while building, open to change:**

- **What counts as letting go.** The Healer has to stop steering. Nothing else does, neither being jostled nor a bad line, so that nobody begins it by accident.
- **One choice is for one friend.** Turning to the next, still pressing, asks again.
- **After a raise that cost Health the hand lets go.** To go on mending them is another choice.
- **Only the two of them hear the heartbeat.** Everybody near sees the red light and the pale face.
- **A face loses its own colour,** so a dark face turns ashen and never white.
- **The friend's glow stays gold.** Red is the one who pays.
- **How dark is dark.** With no moon about a quarter of the glow is left around the two of them, and half of the edge that shows who they are.
- **Sella's hand is less hurt than it was,** twelve Health, so that trying the borrowed ember still takes about six seconds.
- **Whoever had ranks in Spirit and Flow** still counts as many ranks for the captain at Chum's Toll as before.

**Creator direction, the same evening, on the glow of mending:** it "should glow, but not be so bright as to make a moonglow spell or torches unnecessary". So it sinks with the light about it. By day it is as before, and in the dark it shows who mends whom and nothing of the way.

**Not built:** a dim ember that wastes Spirit, the cold after a Moon art, anything the Moon teaches.

## 0.66 · Gawky and the bar

**Creator decision, 24 December.** "Instead of kettlewick, call it Frog Lord. It'll be an inside joke with my friends and test group", and "just for the title screen tho". So the heading over the sign-in and the characters says Frog Lord. The town, the server's name and the loading screen keep theirs.

**Creator direction, 24 December.** A loading screen with "a weird awkward portrait" of a Frosk "with eyes looking in different directions", the words "mmoconcept" and the version, and a loading bar. "Maybe we add account name and character selection there also?"

**Made while building, open to change:**

- **It is Gawky,** the first of the Frosk men's faces, whose eyes already looked two ways. The creator had said of that face: "I absolutely adore that detail".
- **The bar tells the truth.** It moves when a part is done, by the share of the wait that part was measured to take. It never creeps along by itself.
- **The loading screen takes on the hitches of the first visit.** A few seconds more behind a bar, against two seconds of standing still at the mouth of the hive. Only the hive is done so far.
- **Nothing is looked over twice.** A start that finds every file in order remembers what they were. Whoever changes one still hears of a mistake at once.
- **Solo play waits** until the curtain is up. Online the world doesn't wait for anybody, but nobody is in it before they have signed in.
- **Signing in stays where it was in the order of things:** after the world has been built. Asking for the name while it loads would save time, but the two would have to be taken apart. Not done.

## 0.63 · Smoother roads

**Creator decision, 24 December.** Build new ground on a second core, and slow the game down in the background.

**Made while building, open to change:**

- **A tile is seen whole or not at all.** Its pieces go in over many frames, and it stays hidden until the last one is there.
- **Whoever gets there first does not wait for looks.** Within 80 m a tile is finished at once, even if that costs a hitch.
- **Slowing down is the rule, and can be turned off.** 30 frames a second while another program is in front, 15 while the game can't be seen. The world, the network and the sound keep their pace.

## 0.62 · The lighthouse and the small needs

**Spoilers.** What the creator decided about the lighthouse, the ember and the needs is under [Earth, Sun and Moon](#24-december--earth-sun-and-moon). This section is what the building session chose on the way. All of it is open to change.

**The lighthouse.**

- **It stands at East 1066, North 4284,** on the bluff over the cove. From the pier's end and from the bay bench the view now lifts to the horizon, so that it can be seen from the town's side.
- **On the gallery the view turns with you.** Everywhere else in the game it looks north. From a headland northwest of the town that would have shown the sea and never Pebblewick, so up there it follows you round the rail.
- **From the gallery, far woods, houses and lamps are drawn** in a very plain form. Nothing else in the game looks that far, so nothing else pays for it.
- **The lamp dims while you stand beside it,** so that the stars are clear from the gallery. From below, from the town and at sea it is as bright as ever.
- **The band of yellow paint** round the tower is worn nearly away and nobody mentions it.

**The small needs** ([how to change them](data-files.md#small-needs)).

- **Fourteen people, two things each, eight people a day.** So most of the town is missing something and there is always somebody to help, but never everybody.
- **Half of the things lie about. The other half somebody else has,** because half the fun of a village is who borrowed what from whom.
- **It is never the same thing two days running** for anybody.
- **What you find still lies there for everybody else.** Two people can help Tarn on the same day and neither spoils it for the other.
- **Nothing can be earned.** Thanks, and one odd remark. No glints, experience, goods or standing, so there is nothing to milk. Only the coal notices, and one evening is enough for that.
- **A thing in your pocket** takes no room, can't be sold or dropped, and is still wanted after the first midnight. After the second, somebody has been round for it.
- **They stop muttering to you** about what you have already brought them.
- **Pressing E takes what lies there before it starts a conversation,** since people lose things beside other people.
- **Tovin is not on the list.** He never asks.
- **Questions can turn a page now,** as goods do, because Tarn and Ula had more to say than fits.

**The coal and the lighting** ([the whole of it](teachers.md#the-coal-and-the-lighthouse-062)).

- **Any five times will do.** Five different people, or the same one five days running. It is the handing over that counts.
- **Sella says where only by not saying.** "Nobody here can keep a secret. What did they tell you?" It sends people back to what they heard while they were helping.
- **The two jobs look alike and feel different.** Both are walking, because walking is what the game does well. Up there you go round in a ring with the wind and the view. Down there you creep after a light on the floor. What one of you does wrong, the other sees.
- **The gleam wanders** about 24 degrees to either side of the Sun. Otherwise whoever was up there could stand still for the whole of it.
- **The keeper is worse at it than a friend.** A hundred seconds and not sixty. Nobody is kept out, and company is still worth finding.
- **A cloud costs time and nothing else.** It is the same cloud that you see passing over the grass.
- **It never fails for good.** The coal may go dull, and it stays awake.
- **Lighting it is not the pledge.** Sella still asks, and it is still permanent. That was not ours to change.
- **Everybody can try the glass.** Two people without a coal between them can find out what it does. That is how the secret should come out.
- **The keeper is Cobb,** as the creator decided while this was being built: an old man who fed the fire with wood for forty years and doesn’t trust a light that needs nothing. My first keeper, somebody who had left the Sun’s followers, is gone.
- **His woodpile is enormous.** The logs stand on both sides of the door. What people let slip was changed to fit him.

**The ember.**

- **It is a lump of coal that glows,** gold with a white heart. It breathes a little and never flickers, because flickering is what makes a flame.
- **An ember hums low while it heals and is silent otherwise,** as the creator asked. That is the hum healing already had. The warm spot in the lighthouse hums too while something is being lit there, and barely.
- **Healing glows gold,** on whoever mends and whoever is mended, one or several, and on somebody being raised. [Before and after](art/lighthouse/healing-glow.jpg). It is smooth and wide where a torch is small and red. Blue belongs to the Moon from now on. Resting at the font still glows blue, because that is the water.
- **The Moonstone Shrine is the Linen Porch.** One of the Fighters says Pebblewick has no shrine, and now that is true, as far as anybody admits.
- **Pip keeps moon eggs,** and says they used to go to anybody with a kind face, which was a mistake.

**When an ember goes dark.** The creator decided that it does, when its Healer departs. The rest is ours.

- **Pressing close lights it,** as in mending, and takes a breath and a half. No new key, and it looks like what it is.
- **In the lighthouse you only have to stand there,** for about as long as it takes to notice that the light has come to you. The difficult part is the walk.
- **A Healer with a dark ember still wears white and still learns.** Only the mending stops.
- **Raising puts nothing out.** So being fetched by a friend is worth a little more than it was.

**Left open on purpose.** Who the followers of the Sun are. What moon eggs are for. How bright a half-trained Healer’s ember should burn: there is one place for that number.

## 0.61 · Graphics settings

**Creator decision, 24 December.** The game may no longer fit the M1 Air at its full Retina resolution, so players choose. The unscaled game stays, as Max at the display's own resolution. Window, resolution, detail from low to max, and a frame rate lock are separate choices.

**Made while building, open to change:**

- **Nothing changes until somebody chooses.** The game does not guess a level from the computer.
- **A lower resolution leaves words sharp.** Only the world is drawn smaller.
- **Levels follow what was measured.** Each leaves out what costs most and shows least. Distance, creatures and people are the same on every level, so nobody sees danger later than a friend does.
- **The page says what it cannot do.** A loading hitch is not cured by a frame rate lock, and a lock that would look uneven on the screen in use says so.

**Proposal, not built.** A sharper stretch than bilinear, which needs a different renderer and new measurements on the Air.

## 0.59 · Seasons, weather and the turning sky

**Creator decisions, 23 and 24 December.**

| Decision | In the creator's words, or close to them |
| --- | --- |
| Months | "Measured by moon cycles. Each month that passes is called a zodiac", with the figures of Clan Lord. |
| The sky keeps the calendar | "One particular zodiac always comes at the beginning of winter". It "shouldn't be obviously obvious or given to players as data", but something a scholar could discover. |
| Accurate stars | "As accurate as possible", through the hours, months and years. |
| Where snow lies | From a bit north of Saint Jonn's Bridge. All winter from Crosswind north and on high ground. Between them it comes with storms and may go in a few days or turn to rain. None south of the bridge. |
| What it does | Slower, with more inertia. Enemies and travellers slide. The steepest slopes can't be climbed. |
| Trodden snow | Walking leaves footprints. Walking there again and again packs it, "slightly faster to travel on". |
| Lakes | Talon Bend and Keg Lake stay open, with ice at the edges. Northern lakes freeze end to end for a short time. Ice is "super slippery with lots of inertia". Snow lies on them too. |
| Torches | Hard to keep lit in rain and poor in it. Fine in snow. |
| Weather | Random. Some winters have little snow, some several storms, and summers can be dry or wet. The server decides it for everyone. |
| Spring | "Early spring trees should just have buds." Evergreens keep their needles all winter. |
| A thaw under somebody | They are moved to the nearest shore, "rescued by a mysterious force". It must hold for very large lakes, and for whoever logs off on the ice or on an island in it. |
| Before a thaw | "Add a creaking warning before it melts." A penalty was to be considered. The small one below went to `main` with it, at the creator's word, to be tried. |
| Wind | Left to the engineer, but it shouldn’t affect movement or play. Here it only slants what falls. |

**The first figures were Clan Lord's** and were [taken out](#24-december--clan-lords-own-work-taken-out) later on 24 December. The sky has twelve again, and [they are ours](#24-december--earth-sun-and-moon). What this section says of the Rat, the Ruknee and the first patterns is how it was in between.

**The other stars stay put** (creator decision, 24 December): "consistent and fixed so a new one could be observed". About four in ten used to come and go with the moonlight, and two kinds of computer might not have drawn the same ones. Now there is one list of them, worked out in whole numbers, the same everywhere. *Prototype choices:* a full moon at its highest leaves the sky 65% as clear as a dark night, so the faint ones fade and the bright ones only dim. It counts only while the moon is up. No ordinary star stands within 0.8° of a figure's own. Their places changed once, on that day.

**Nobody tells players any of this.** No page, resident or guide names a month or mentions the figures. The solo panel does, because it is a tool for testing. Keep it out of shared play. The server's log and console number the months, so that whoever hosts isn't told either.

**Prototype choices, open to change.**

- **The Rat opens spring.** Clan Lord counts its twelve from the Rat to the Ancient and doesn't tie them to seasons, as far as its page says. Counting from spring puts the Ruknee at the start of winter. Another start is a change of order in one file.
- **The month's figure is seen at midnight.** In Clan Lord the signs rise with the Sun, so each would be lost in daylight in its own month. Here it has to be seen.
- **Only the star patterns and the kinds of figure** come from Clan Lord. Its personal names, stories and pictures are left out, because the repository is public. The patterns were taken out on 24 December, and ours stand in `zodiac.json` instead.
- **Which moment counts.** At midnight on the first night of a month, a new moon, its figure stands upright where the usual view looks, 30° west of north. Two hours later the next one stands there. A scholar has to compare the same hour, as real ones did.
- **The pole stands 58° up,** as from northern Scotland. The figures circle it and never set. Each is lowest in the north, where the views look, and highest behind the traveller.
- **Lines between the stars** are very faint. They can go, if finding the figures unaided is better.
- **The cold** is a number that grows northward and with height, 0 at the bridge, about 4.8° at Cedarhearth and 8.4° at Crosswind. All the snow and ice follows from it.
- **Pace** in 10, 30 and 60 cm of snow is .90, .74 and .59 of the usual. Packed snow counts as half as deep. It holds no better, so a path never opens a slope that snow has closed.
- **Roads** hold at most 10 cm and carry nobody downhill. Snow can't cut anywhere off: every spot that can be reached in summer can be left in deep snow.
- **Only travellers tread paths.** Creatures leave prints and are quicker on a path, but don't make one.
- **Paths are not saved.** A quiet one lasts a play session. Twenty minutes of heavy snow fill more than half of it. A restart clears them all.
- **When the ice goes,** whoever is out on it is brought to the nearest mainland. Within 15 m they scramble there themselves. Further out the game doesn't say who helped. An islet is passed over, because nobody could leave it before next winter.
- **An island reached over the ice** gives its visitors back in the same way, at once if they are awake and not in a fight. The game remembers who crossed ice, so nobody who came by a causeway or a door is moved. Any land more than 240 m across counts as mainland. A bigger island needs its own way off when the north is built.
- **The warning is the truth.** Weather is worked out ahead, so the ice groans exactly when a lake has an hour of the world left, 4 minutes 10, and cracks at 75 seconds. From the first groan there is time to walk ashore from the middle of Talon Bend in 40 cm of snow. From the cracks there is time to run, on bare ice.
- **A small price for staying,** to try out. The aim is that the warning means something, without anybody losing a journey to a lake. So it costs what a Healer or a font can give back, a tenth of Health by the shore and up to half from 150 m out, never the last 20, and all Balance. Only for those who had at least 45 seconds of warning and were on the ice. Not chosen: dropped or ruined belongings, because a slow connection could cost somebody a thing they earned; a lasting chill that slows them, because it needs a new protocol and is a chore; hidden debt as after departing, because nothing tells the player about it. Without a price the dark water would be the quickest way ashore.
- **The last 4 m of any bank can be climbed** in any snow. Otherwise one way in five off a snowy lake ended at a bank too slippery to get up.
- **Buds take the first 28 days of spring.** Leaves open over the next month, a tree at a time, so a wood is mixed for a while.
- **A torch in hard rain** lasts 24 seconds on average, and half the light. Each try to light it there fails about six times in ten.

**Proposals, not built.** A resident who swears by an old saying about the figure that opens winter. Winter coats that help. Prices, fish and creatures that change with the season. Tracking a creature by its prints. Fine twigs on the bare trees of winter, as in spring.

## 24 December · The bar and the Abilities page

*[The spec](abilities.md), with spoilers. On `main` since the same day, at the creator's word, to be judged in play.*

**Creator direction.** Items on keys, "without taking my mouse away from movement": a torch, a sword, the solar ember. A bar that can be arranged, with actions and skills on it. Some of today's actions go to "an actions or abilities pane", to make way for others. Open to suggestions, which hand among them.

**Chosen for the prototype, not yet by the creator.**
- **Each thing has its own hand,** and what is in the way goes away. Shift for the other.
- **Six places on 1 to 6,** not a long bar. The creator wants "one or two maybe at best, if any at all" for a class.
- **The sixth is left empty for a class.** Agreed with the session that works on the classes: six is enough, the page is the "book", an ability is switched on and never aimed, and no cost is shown on the bar.
- **Changing hands costs nothing, as before.** That session will propose a short moment for it, so nothing promises that it stays free.
- **What somebody does not have is not shown,** on the bar or the page.
- **Kept on the player's computer.** The server only ever hears what the keys always asked for, so the protocol and saves are unchanged. The price is that another computer starts with the first arrangement.
- **F, Q, P and B still work.**

## 25 December · Making things, simpler

*The creator's first play of the forge, felling and fishing, on a Mac at 0.69.1.*

**Creator direction.**
- **The forge** "should take some skill, but not a lot. MMO players want to mindlessly grind some thing. Especially if it's building materials for later crafting steps. I do like warming and striking though!!"
- **Felling** was "definitely too complicated. Just let me chop the tree down lol."
- **Fishing** is "a neat system, but a little too clunky and cumbersome. I'd like some interaction, but simple", like FFXI's left and right "or even a stardew valley style system". It should "depend on your fishing ability, and fishing gear could make a difference as well (rods, lures, or bait)". They will try left and right first.

**What that changes for later crafts.** Gathering and materials have to be easy to do many times over. The rule that careful hands must do 1.5 times as well as careless ones no longer holds for them ([build spec](crafting/build.md#finished-means)).

**Chosen for the prototype, not yet by the creator.**
- One press fells a tree, one splits it, and a falling tree hurts nobody.
- At the forge every hot blow helps, bars never crack, and only the slowest ways take longer.
- A fish needs 4 to 7 right answers, and three misses lose it. Fish no longer run from footsteps or torches. Catches always go in the satchel.

**Proposals, not built.** A Stardew-style meter for the fight instead, if left and right feels dull (it didn't, see below). Wood in the satchel.

## 25 December · Fishing skill and a better rod

*After the creator played the simpler fishing on a Mac.*

**Creator direction.** "left/right felt good. hoping it scales well and curious how it works with fish you hook but can't catch". Then, of the proposal: "Build skill and rod".

**What that settles.** Left and right stays. A fish above your skill wears the line at every pull, even when you answer it, and parts it if it is far too strong. There are no hidden dice. A better rod stands one more missed pull. A lost fish teaches a little. Big fish make more pulls, not quicker ones: in a simulation, arrows at 0.75 seconds let quick players land everything and ordinary ones 15%, so speed would test reflexes and the connection instead of the angler.

**Chosen for the prototype, not yet by the creator** ([numbers](crafting/fishing.md#skill-and-a-better-rod)).
- **Skill is told in words,** by Tarn and by a line when a new fish comes within reach.
- **A beginner is ready for chub, mackerel and flounder.** Trout come after about a quarter of an hour of steady fishing, eels after 35 minutes, pollock after nearly two hours, and Old Arrears after many. *Bots, never stopping.*
- **The ash rod costs 10 glints** since 0.84.1, about a quarter of an hour of a beginner's fishing. It was 40 for as long as fish were worth more. Tarn sells it only until woodworkers can make it.
- **Tarn's loan is a willow rod now.** It was called ash, and the planned rod is the ash one.
- **Skill is an experience total for each craft,** beside the ledger and never part of combat standing. Debt and untraining leave it alone. The other crafts can use the same place.

**What fish are worth.** *Creator:* "Lower fish prices", told that fishing paid about 260 glints in a newcomer's first hour and hunting 10 to 37. In 0.84.1 Nib takes fish by the so many, five of the small ones for a glint, and fishing pays [about what hunting does](crafting/fishing.md#measured). How many make a glint, and the rod's new price, are the prototype's. *Since 0.116.1 they fetch [half of that](#2-january--half-for-fish).* Any other good that turns out too easy to gather can be bought the same way (`lots` in items.json).

**Later, in this order.** Bait and lures ([built](#28-december--bait-and-lures)), then the ice fishers' traps.

## 25 December · The sea chest

*Built as 0.73, from the [item plan](crafting/items.md#the-sea-chest). Spoilers there.*

**Creator direction.** "One chest, one place", and "Build the ten goods to a space and the sea chest".

**What that settles.** One chest for each traveller, in one place, and not a bank with a branch in every town. It keeps the distance between towns worth something.

**Chosen for the prototype, not yet by the creator.**
- **40 spaces.** Enough for one of every garment and 280 goods. If people make a second traveller just to store things, it is too small.
- **Everybody's stands in the same spot,** just inside the street door of the Copper Kettle. One chest is drawn, and each traveller finds their own things in it.
- **E at the chest ends a run,** unlike E to talk or gather. You would be past it before it was open. A click sets you off again and closes it.
- **Not from outside, and not in a fight.** The ground it is opened from ends short of the wall.
- **A torch stays at the belt,** and nobody goes about with two of a garment, though the chest may hold a spare.
- **While it is open the satchel puts things in,** and doesn't set them down on the floor.
- **A save with something unknown in the chest is refused,** as it is for the satchel, and the copy before it is used. A chest is where people keep what they value.
- **Older versions refuse the new saves,** because they would have dropped the chest without a word.

**Ten to a space, and what it costs.** Five was chosen in 0.47 so that the limit is felt. Near town, where a few goods drop again and again, a bag now takes about twice as many creatures to fill. On a hunt with many kinds of creature it hardly changes: a satchel fills after about 28 creatures where it was 26, because each kind takes a space of its own. That is my estimate from the drop rates, not from play. When [goods get grades](crafting/making.md), each grade will take a space too, which is what the ten are for. If nobody notices their bag any more before then, change `stack` in items.json.

**Not built.** Barrow taking the chest to Fort Rostock, and a bound chest of 60 spaces.

## 25 December · The first necklace

*Built as 0.75, from [creatures with names](crafting/named.md). **Spoilers there and here.***

**Creator direction.** "Build Marrow's claw." And, on how it looks when worn: "Don't build that on the painted travellers - real models are almost done."

**What that settles.** The necklace has no model yet. It is a picture in the satchel, a line on the character page and what two residents say. When the real bodies are on `main` it gets a model on them, and only then can others see it.

**Chosen for the prototype, not yet by the creator.**
- **One chance each of the world's days,** which is 100 minutes. Old Marrow is back ten minutes after he falls, unlike the others planned, so without this somebody could sit at his den. With it, the claw takes 5.3 of his days on average and never more than 20.
- **It only counts if he still teaches somebody there,** as the plan has it.
- **Petra asks a bear hide and four glints.** The plan wants a Maker's work, with rivets and rawhide. There are no Makers yet. When there are, she should only say what it is.
- **It eases Bram's heavy hilt,** by a hundredth of the Balance each blow costs. The plan says two-handed blows, and there is no two-handed weapon yet. The sword with that hilt is the nearest thing to one. Once there are mauls, it should be theirs, and the hilt's only if you like.
- **It does nothing for anybody without the hilt.** Petra says "It’ll suit a heavy blow", and that is all the help there is.
- **Something this rare is never lost.** What nobody takes within ninety seconds comes back, or goes to the sea chest if its owner has another by then. Alone, it can't be set down at all.
- **Not changed in a fight,** as the plan says for every necklace and ring.
- **The memory is his.** How often he has fallen is kept by the world, not in anybody's save, and no player's game is told of it.

**Not built.** The ring, the maker's name and the evening it was found, whose claw it was, and Basker. Selling waits for trade between players.

## 25 December · Weapons, the first step

*Built as 0.76, from the [weapon plan](crafting/weapons.md). Spoilers there.*

**Creator direction.** "Start a sub session to begin developing the weapons named in the spec", and "I also think the vendor bought ones should be a lot more expensive glint wise than in the spec."

**What that settles.** A sword from a vendor is something to save for. It is no longer bought with the first two wages. **The plain short sword costs 40 glints at Fort Rostock and 100 in Pebblewick,** the creator's own idea, "due to supply/demand/travelling". Built in 0.83. [What a newcomer earns](crafting/weapons.md#what-a-bought-one-costs). Hob's rough axe and stave have no price yet.

**Chosen for the experiment, not yet by the creator.**
- **Whoever landed before 0.76 gets a sword in place of the dagger in their hand.** That dagger struck as a sword does. A real one would have halved their blows, and nobody is to lose anything.
- **A heavy blow is decided when it lands,** not when it begins. Every other weapon still settles at once, as the sword always has. The seeded fights for the sword come out the same to the last number.
- **Bram's heavy hilt fits what is held in one hand.** One place says whether somebody's blows are heavy: `heavy` in weapons.gd. Whatever is to change heavy blows asks that. So Marrow's claw eases the maul as well as the hilt.
- **An arrow costs what it always did,** whatever hangs at the hip. Bram's hilt no longer makes a shot dearer.
- **The arms are moved in code** for the dagger and the maul, as for the torch and the bow. Nothing is fitted to a body, so the new bodies can come in underneath.
- **A maul is lent by a key in solo play only,** and never saved. The server has no message for it.

**With the shop, 0.83, not yet by the creator.**
- **What a people is born with counts towards lifting a weapon,** as the class session had it. A Knott takes up a maul sooner. The short sword asks for nothing.
- **Linnet sells it in Pebblewick,** in the Fighters' Yard. Bram was the first choice, but his window is full. She says it comes from Fort Rostock and is cheaper there, and doesn't say that anybody there makes them: newcomers aren't to hear of makers yet.
- **Petra sells it at the fort.** Her price doesn't rise when Barrow lies on the road. Hers is made there.
- **Weapons hang ready and take no room.** 1 again takes the other.
- **What is sold is taken in hand at once.**

## 25 December · More people at once

**Creator direction.** "I'd love to have 100+ players on at a time", "I intentionally force group play for this old school, almost sandbox mmo", and "We definitely need to address the player scale issue."

**Chosen by engineering, with no change to play.** Look only at who is near, write each traveller down once for everybody who sees them, spread the saves over the ticks, and let an overloaded world run slow instead of losing people. The [measurements](playtesting.md#room-for-more-people) say what that gives.

**Open, for the creator.**
- **`max_players` stays at 24 by default** until a Mac has shown how a crowd looks and runs. It is one line in server.cfg.
- **Saving while walking.** Everybody is saved four times a second. That is the largest single cost left that is not play, about a seventh of the server's work at 50 people. Once a second for mere walking, with gains, wounds and belongings still saved at once, would cost a crash up to a second of steps.
- **A crowd of 100 in one spot** needs less said about those further off, or only what changed. Both change the protocol and how far-off people move.

## 25 December · Many hundreds

**Creator direction.** "have it do a strong optimization run of the current game: first to prepare for exponential server load, and also for client performance if able. There maybe never be more than 5 players on this game, but we should prepare for whatever the world and gameplay systems can handle - several hundred or 1000 per server potentially? I'd prefer this was one server but we need contigency because, well, you never know."

**On `main` since 25 December as 0.79.0,** at the creator's word: "Merge to main now". [What it holds](playtesting.md#room-for-many-hundreds) · [How it works](multiplayer.md#what-each-player-receives)

**Chosen by engineering.** Rules, numbers, what is saved and who is seen are as they were.

- **Each looks only at who could matter to them,** on the ground they stand on, and remembers what does not change.
- **A crowd is told of a crowd in a few bytes a head,** and those further off less often once there is more to tell than fits. Without a crowd everybody is told of twenty times a second as before.
- **Network, encryption and saving have threads of their own.** Above 100 people the server uses a second UDP port, and one more for each hundred after that.
- **Short of time, the server first thinks less often of calm creatures** (20 times a second and not 60). Only then does the world run slow.
- **In a crowd a player's own game shows the nearest twelve as well as can be** and the others as it shows villagers: posed every second or third step, the cape in one piece, no shadow from a sword. With twelve or fewer others about nothing changes.
- **Passwords are checked as strongly as before,** as many at once as there are cores to spare.

**Tried and left out.**

- **Spreading the world over several cores inside one server.** Godot's script language gains almost nothing from it. Four threads did plain sums 1.8 times as fast, and looking up who is near took nearly twice as *long*. So one world on one server is as quick as one core.
- **A native module.** Not built, and not measured then. (Begun in 0.88.0.) [One loop has been since](review-0.84-scale.md#should-it-be-rewritten), 28 times as fast. It would mean writing walking, creatures and fights again in C++, with a build for each platform, and it only pays if the travellers and creatures live there as well. It is the one way to a thousand people in *one* place.

### If more come than one server holds

**The recommendation:** a faster computer first, then a waiting line, then the world in regions. Never copies of it.

**Reviewed for 1,000 players on 25 December:** [player limits, costs, big battles, and why neither the rules nor Godot should go](review-0.84-scale.md).

**Creator decisions, 25 December.**

- **The world in regions:** "I agree with splitting the world into regions - that makes sense and we should do that, especially with how large our world is already." None is built. The review proposes the experiment below first.
- **Pauses between them:** "Short pauses and loading for major regions is reasonable if it's required for scalability."
- **Where:** "The game is based in the US currently."
- **How large:** open. "I'm genuinely not sure what the goal is." The creator expects little and would "like to be prepared just in case".
- **Asked for, not decided:** "100-200 people in one place fighting a big giant monster, or a huge invasion of tons of enemies". [Measured](review-0.84-scale.md#a-giant-or-an-invasion): the giant nearly fits, the invasion needs native code.
- **First:** "Fix faults, then battles". Both are [built in 0.87.0](project-status.md#087--five-faults-and-a-battle-to-measure--26-december).
- **Then, 26 December:** "Start native code". [Begun in 0.88.0](project-status.md#088--the-first-native-code--26-december).
- **Then, 26 December:** "Build the Mac battle". [Built in 0.88.1](project-status.md#0881--a-battle-to-stand-in--26-december). What it says decides whether drawing or the server comes next.
- **Then, 26 December:** the battle ran at 1 to 2 frames a second on the creator's M1 Air. "Move Macs to Metal". [Done after 0.88.1](project-status.md#macs-draw-by-metal--26-december). Windows and Linux stay as they are.
- **On the look, the same day:** "just me or does the game look way better on metal", of Metal without its colours matched. Offered a softer light for everybody, or today's: **"Keep today's look".** So Macs are matched to the others, and the light is not to be softened unasked. [The three looks](project-status.md#macs-draw-by-metal--26-december).

**Chosen in 0.88.0, not said by the creator:** Rust rather than C++, the scripts stay what counts, and only servers use the library. [Why](technical-architecture.md#the-native-part-of-a-big-battle). The step offered before it, looking only at close neighbours in Godot's own language, was left out: a person can be pushed five metres in one step of a crush, so a short list would sometimes have been wrong, and the library is quick enough to look at everybody.

**Chosen to try it out in 0.87.0, not said by the creator:**

| Choice | Why |
| --- | --- |
| A game goes on trying to come back for three minutes, and Esc ends it | A restart takes well under a minute, an update a little more |
| Up to about five seconds of play may be lost to a power cut on Linux | Asking the disk after every save would wear it and slow the thread that saves. A database can do better, and comes before trade |
| Whoever comes back without a password isn't counted against the cap | There is nothing to check, and after a restart that is everybody |

| Way | What a player notices | What it costs | How far it goes |
| --- | --- | --- | --- |
| **A faster core** | Nothing | Some euros a month | About as many more as the core is faster. Twice as fast is easy to find. |
| **A waiting line** | "You are 12th in line" when it is full | A few days of work | It keeps those inside well. It holds nobody more. |
| **The world in regions,** each a server of its own on a core of its own, with the way from one to the next at a place that is a doorway already: Chum's Toll, the hive, the crossing | A short pause at the doorway, as at a cave mouth. You see nobody through it. | Weeks. Accounts, names, sharing, friends and speech must reach across, and a traveller must never be in two places or none. | About as many again for each region, if people spread out. A crowd in one square is no better off than before. |
| **Copies of the world** | You stand at the font and your friend does too, and you don't see each other | The least work | Without end, but it is no longer one world. It goes against "I'd prefer this was one server". |

**Why regions work where threads don't:** separate servers share nothing. Three worlds of 100 people each, side by side on the test computer, took 13 to 15 ms a step. One alone took 13 to 14. All 300 in one world take 35.

**The smallest experiment that would prove it:** two servers on one computer, the hive in the second. One traveller goes in at the mouth, comes out in the other server and walks back. It has worked if the pause is under a second, and if killing either server at any moment of the crossing leaves exactly one of them with everything they carried. The client can already be shown from one port to another, which is half of the way there.

**Open, for the creator.**

- **`max_players` stays at 24 by default** until a Mac has shown a crowd.
- **What to do when it is full.** Today the 25th is turned away with a message. A waiting line would be the kinder answer.
- **Saving while walking,** open since [0.76.1](#25-december--more-people-at-once), has gone away: saves no longer hold up anybody.

## 25 December · The chart in the ledger

**Creator direction.** "How do you feel about having the triangle venn diagram visible inside your training ledger, with an indicator of where you currently reside based on your training." Then, asked for thoughts first and given them:

- **Show it.** "Yes, I want players to see where they lean, and where they could potentially go. That's not number mini maxing."
- **Pure isn't advanced.** "The far corner/most pure representation of a trainer doesn't need to be an advanced trainer. For instance, a healer combo trainer that trains recovery and healing speed would be teaching pure healing skills, right? Just like Tovin teaches maximum mana?" So how far out a lesson stands says what it is about, never how hard it is to get. Ena's Kindling stands right in the Sun's corner.
- **The Moon is on it.** "The moon can exist on the chart, but maybe some fog of war or something obscuring it? A clear moon at it's corner though."
- **Class icons only as they're found,** and "one of the NPCs who represents that class teaches you about their class".
- **The fog thins for whoever learns from Pip.** "Yes, the fog thins slightly." A little with each lesson, less each time, and never all of it. Nothing on the page says so. *The lore session's idea.*
- **A trainer's class appears under their name once they have told you,** and not before. "Sure, I agree with that."
- **Earth is green.** Beside each lesson stands a small triangle. A trainer's class stands under their name. Pure trainers speak to you by where you stand.

**On `main` since 25 December as 0.81.0, in solo play only,** at the creator's word: "merge to main". It is for looking at: no lesson, price, blow, ember or door depends on it, and a server takes no notice of it. [How it works and how to try it](project-status.md#081--the-chart-in-the-ledger--25-december)

**Chosen to try it out, not said by the creator:**

| Choice | Why |
| --- | --- |
| The marker goes by hours, starts in the middle and is held there by the weight of 60 ranks | Later ranks take longer. By ranks alone, or without the weight, a first lesson or two would throw somebody into a corner |
| Fitness, Renewal, Endurance, Pathfinding and Tidewalking don't move it | They belong to everybody. Otherwise training Health would look like walking back to the middle |
| The marker stands on one of twenty steps to a side | So that it is a place and never a meter |
| You always know your own class. A Fighter hears of Healers from Tovin, and a Healer of Fighters from Varn | Everything else has to be found |
| The moon has no name, the fog no explanation, and Pip's lessons have no small triangle | How anybody gets there stays a secret |
| Our own pictures for the Healer (an ember in an open hand), the Beacon (a fire in Oda’s ring of stones) and the Wayfarer (Mab’s kettle), the library’s for the rest | Each says what that person does, in this world and not in ours. Nothing on the page ties the Sun to a place, either |
| Only Orla and Tovin remark on where you lean, once a session | They are the pure ones. Nobody stands at the Moon's corner yet, so nobody speaks for it |

**If it goes online,** the server has to send the rounded spot and nothing finer, because what a client is told can be read. The spot of every lesson is in the game's files either way.

## 25 December · The name

**Creator decision.** The game is called **Thrice Owed**: "pretty awesome, and hits on debt to all three celestial bodies in the origin story". Then: "update the name to Thrice Owed.  No more Frog Lord or mmoconcept :)". This replaces the heading Frog Lord and the word on the loading screen ([0.66](#066--gawky-and-the-bar)).

- **The name is written once,** as `config/name` in `game/project.godot`. The loading screen reads it there. The heading at sign-in is spelled out in `gate.gd`, because its letters are spaced.
- **Saves stay in the folder `The Clearing`.** Godot names that folder after the game, so a plain rename would have made every solo traveller and development world seem lost. `custom_user_dir_name` holds the old path, and `tests/splash.gd` fails if it moves. Don't tidy it up.
- **These keep their old names,** because something depends on them and players don't see them: `clearing-server`, the Linux service and user `clearing`, `/opt/clearing`, `clearing-v1.json`, the certificate name, the Mac bundle id, the tools' download caches and the seed "mmoconcept" in `tools/west/generate.gd`.
- **Kettlewick is untouched:** the default name of a server, and the `.command` files.
- **The repository is still `mmoconcept`.** Renaming it on GitHub is the creator's to do. GitHub forwards the old address.
- **Old release notes and old entries say what was true then.** The travel maps were redrawn with the new name the same day.

**Not checked:** no trademark search has been made. Quick web searches found no game, book, band or song of this name.

## 25 December · The maps under the new name

**Creator's request.** New concept and travel maps by Nano Banana with the new name, "true to the world layout".

- **The game's chart is the drawing, and the painter colours it in.** Names, routes, the gold line and the fog are put on by `tools/penobay/painted_maps.py` from the game's own coordinates. Left to itself Nano Banana moved shores and added a second lighthouse.
- **Measured against the chart:** 95% of the lake and river shore is within 13 m, and of the sea coast within 128 m, on a map 7.7 km wide. [Method and pictures](art/concepts/maps/painted/README.md).
- **The M map in the game is unchanged.** Its fog, names and the traveler's arrow are fitted to the older painting. A painting to scale would make that fitting much simpler, so it is worth a try on its own. **Proposal.**

**Creator decision.** The Reach is a corner of a far bigger land, shown on [a map of its own](art/concepts/maps/thrice-owed-world.jpg) under fog but for what is in the game. Offered a thin fog with the whole coast faintly showing, or a thick one with only a river running off and one far peak, the creator chose the thick.

- **Under the fog the picture is solid,** so the coast can still change until the fog lifts there.
- **The unfogged painting is with the creator and not in Git,** because the repository is public.
- **How large the land is, and what is in it, isn't settled.**

## 25 December · Armour and clothes

*On `main` since the same day as 0.86.0, at the creator’s word: "merge". The looks are there. How anything is made, found or bought isn’t. The whole plan is in [equipment](equipment.md). Spoilers there.*

**Creator direction.** "Armor should be exceedingly expensive and rare. Not 'a few hours and I got some' rare. Like, only a handful of people in the game have armor after dozens or hundreds of hours." No boots on Halflings and Frosk, no helmets or hats on Minou and Frosk, skirts for women. "No clothing can match the bright healer white."

**What that settles.** No creature drops armour. Leather takes 34 hours of everybody's work together, mail 102, plate 227 by a Master smith. Among twenty regular players the first leather suits are reckoned to come after three to six months, mail within a year and plate in the second. Asked about it, the creator said the same day: **"Rarity is right."**

**Chosen in the plan, not yet by the creator.** They are marked *mine* there: a place for gloves, armour in place of shirt and trousers, the sun tabard in place of a cloak, and what armour does.

**Decided the same day.** "All four finds, and yes to the refitting": Hanna's wraps, the Bishop's pin, Nell's coat and the Knuckle gloves go ahead, and the plate the Requited give away has to be refitted by a Master smith. How each find is come by is still to be said.

## 28 December · Bait and lures

*After the creator played skill, the ash rod and the lower prices on a Mac.*

**Creator direction.** "it's good enough to work on progression with". On 25 December: "fishing gear could make a difference as well (rods, lures, or bait)".

**Taken from that.** Fishing's feel, its skill and its prices stay. Bait and lures were next in the agreed order, so they were built. If they meant progression in the other crafts first, that is still open.

**Chosen for the prototype, not yet by the creator** ([how it works and what was measured](crafting/fishing.md#bait-and-lures)).
- **It decides who comes, not who wins.** Skill and the rod settle the fight. So bait never makes a fish easier, and no glints can buy one that is out of reach.
- **It buys learning, not glints.** Bait costs a little more than it earns. A lure pays for itself only in steady hands.
- **Bread stays free,** and is on the hook until somebody presses **Q**. Nobody has to buy anything to fish.
- **A lure goes with the fish that breaks the line.** That is the one thing a lost fish costs. Tarn won't sell one to somebody it would only be taken from.
- **1 glint each,** for twenty baits or one lure.
- **What was on the hook isn't saved.** After leaving the game it is bread again. So the save keeps its form, archive 30.

## 28 December · Torches burn out

*Version 0.93.0, on `main` since that day. This replaces the line of [0.46](#046--dark-nights-the-moon-and-a-cave) that a torch never burns out.*

**Creator direction.** "torches can last about one night. I think that's fair :)" And: "Yup lets build torches that burn out. Needs some indication that it's getting low. Maybe light gets dimmer/smaller the closer it gets to being burned out."

**Prototype tuning,** all of it in [torch.gd](../game/torch.gd), open to change.

| | |
| --- | --- |
| It burns for | 36 minutes of being lit. The dark of a night is about 34 |
| Full light for | 20 of them |
| Then it sinks, slowly | to a little over two fifths of its reach, and redder |
| It gutters for | the last 2 minutes, down to a quarter |
| New travellers have | 3 |
| A belt holds | 6, the lit one too |
| Nib asks | 1 glint |

- **It burns only while it is in your hand,** and not while you are away.
- **You are told in words how far it has burned,** never by a number or a bar.
- **One begun torch at a time.** Whichever you light, it is the begun one first. So nobody has to sort half-burned torches.
- **F lights the next from the last once it gutters.** From when it has burned low the satchel offers it as well, for whoever wants good light at once. What was left of the old one is gone.
- **After dark somebody in every settlement gives one** to whoever has none at all: Orris, Mab, Tolliver, Brin, Aldous, Tam, Brannoch, Nettie and Wick. Only by speaking to them, and only one.
- **Rain, campfires, wall torches, embers, lamps and the Moon's light** are as they were.
- **Whoever was here before** has a fresh one, and got two more.

**Not in the game:** making a torch. The catalogue plans two from half a firewood and a resin, and neither of those can be gathered yet.

## 28 December · Something borrowed

*Version 0.95.0.*

**Creator direction.** "The fighter and healer arcs pull those bonuses by taking a loan from across the spectrum?" "Yes, borrow and pay is great. I just don't like that both healer and scholar borrow from earth." "not sure that healing costing no spirit would be a valuable buff for healers." On the ring of lenders, the prices and mending that goes on by itself: "like it! ship it!"

**Decided by that:** a Fighter borrows from the Sun, a healer from the Moon and, later, a scholar from the Earth. Half as heavy again and then Balance a quarter slower; mending that goes on by itself and then the cold. Fifteen seconds of having it, 120 of owing it. A Traveller gets half.

**And who can have it:** "i think this loan should only become available after like 500 total ranks, and then require a quest to unlock before those trainers will teach you." A healer's came with [0.96](#28-december--somebody-found-the-way). A Fighter's came with [0.97](#28-december--and-for-fighters).

**Chosen for the prototype, not yet by the creator.**
- **Who teaches it, and all the words.** [With spoilers](teachers.md#borrowing-from-next-door).
- **A touch is enough,** even from a healer whose Spirit is out. Otherwise it would be no use in the moment it's meant for.
- **Half the gift, half the debt:** whoever stands between fighting and healing owes for 60 seconds.
- **A Traveller learns nothing from the Moon.** Without an ember they can mend nobody, so half of it would be half of nothing.
- **All of it is owed, however little one had of it.** So nobody can sign out to pay less, and falling is dear.
- **The debt is paid only in the world.** The cold is now kept for everybody who is cold. Until 0.94 it was forgotten for whoever had never been where it usually comes from.
- **Against what lives in the Blackspruce** a Fighter's gift adds nothing near an ember. The creator chose how strong they are.
- **Ena's lesson Kindling is shown as Open Hand,** because the gift is called Kindle. Its id stays.

**Not decided:** whether it is too strong when it's kept for the right moment. With bots it took a company of three from about half of the hard fights to nearly nine in ten, and a little less for the Fighters hardly changed that ([figures](playtesting.md#095--something-borrowed)).

## 28 December · Somebody found the way

*Version 0.96.0.*

**Creator direction.** Of the first idea, six kilometres in one night without mending anybody: "the healer's quest sounds too difficult." Of one short walk: "I like it, but since it's shorter and easier, we should make healers repeat it 3 times with similarly short destinations, as long as it's clear where the healer needs to bring it."

**Decided by that:** three short walks instead of one long one, and at every moment it is clear where to. [What they are, with spoilers](teachers.md#what-a-healer-does-first).

**Chosen for the prototype, not yet by the creator.**
- **It can't fail.** Mending is allowed. Falling, signing out and the morning put somebody back to where that walk began, and take nothing that is done.
- **It leads while somebody walks the right way,** and not only while they stand still, as it was first thought of. Standing still to look took about three times as long.
- **Animals leave alone whoever is on such a walk,** not their friends, nor anybody who has hurt them. What lives in the Blackspruce makes way for nobody. Without that rule a healer alone got through two walks of eight on the hardest of the three.
- **Only within 60 metres of the way.** Otherwise it would be a free look at dangerous country.
- **No arrow and no mark on the map.** If that isn't clear enough in play, they come next.
- **Nobody without an ember is sent.** A Traveller hears that before they begin, and not after three walks.
- **One switch for each gift,** so that healers don't wait for the Fighters.

**Not decided:** whether it is a joy to be led like this, or a nuisance.

## 28 December · And for Fighters

*Version 0.97.0.*

**Creator direction.** "i think this loan should only become available after like 500 total ranks, and then require a quest to unlock before those trainers will teach you."

**Chosen for the prototype, not yet by the creator.** [What it is, with spoilers](teachers.md#what-a-fighter-does-first).
- **One journey and not a fight.** A Fighter alone, by day, should get through more often than not.
- **It can fail, and then only this begins again:** nothing that somebody has is lost by it.
- **Rain does it no harm.** Nobody can do anything about the weather.
- **It can be shared,** with whoever has been told to do the same.
- **Whoever has done it has done it,** even if they fall on the way home.
- **The wolves by the lane** east of the fort have their den 150 metres into the forest now. With them where they were, a bot got there with 15 to 73% Health left, and now with 46 to 100%. Two bristlebacks just outside the gate stay.
- **How frightening it is at the end** is left as it came out. By night it is no harder than by day.

**Not decided:** whether the end wants to be more frightening by night.

## 29 December · The banks of the river

*Version 0.98.0.*

**Creator direction.** "you shouldn't be able to bring your canoe ashore just anywhere. Some riverbanks are too high or deeply forested. If that's not how the rivers/thoroughfares are currently, we should adjust them to be so." Of the first 800 metres: "Yes, do the whole river", with grey gravel at the landings.

**Chosen for the prototype, not yet by the creator.**
- **Not evenly.** Two long quiet reaches have nothing at all, one of them half a kilometre. At one bend both sides stand high.
- **About seven places in ten are open.** Both banks are never shut for more than about a hundred metres on end.
- **Only landings are shingle.** An open bank keeps its sand, and one can land there as well.
- **The woods are mostly bare trunks,** so that nobody is lost from sight in them.

**The thoroughfares between the lakes** came next: [the way to Keg Lake](#29-december--the-way-to-keg-lake).

## 29 December · The way to Keg Lake

*Version 0.99.0.*

**Creator direction.** "Yes, build the channel", to a sketch, with the canoe turned round gently on Keg Lake.

**Chosen for the prototype, not yet by the creator.**
- **Mist, and not a wall.** It thickens over the last 80 metres, and the canoe comes round before anybody is in the thick of it. It says so once, and again only after 40 seconds.
- **It belongs to the canoe.** Whoever stands on the shore without one doesn't see it.
- **Only this one channel.** The three further north have no land yet.

## 29 December · Further north

*Version 0.100.0. **Spoilers.** The whole design is [a page of its own](upper-lakes.md).*

**Creator direction.** "Lets expand our playable area all the way up to Longreach and Sinners Refuge. [...] This area should include new fauna and challenges, and interesting landmarks, etc. Build a world that you would want to live in and explore." With "some creative freedom".

**What is the creator's:** the five lakes, their outlines and names, and the name *Sinners Refuge*.

**Chosen for the prototype, not yet by the creator.**
- **Where it stands.** Where Longreach runs into Mudpool, as Sinclair does on the Fish River chain, whose lakes these are.
- **What it is.** The place for whoever owes something they can't pay. The warmest on the island, in both senses.
- **One road in, one dark way back, two ways across.** So one can go round it, and has a choice each time.
- **Nothing up there is needed for anything.** No teacher, no quest, no gear one must have. One goes for the going.
- **The loggers' tales are true.** Four creatures come out of them. Each has one trick that somebody can work out and show to somebody else.
- **The dark ones keep off the road.** Hounds and black wolves have no den within 150 metres of the Long Carry.
- **Two gifts are only looks:** what the named one leaves, and one's mark on the Slate. The second is kept with the traveller and never touches anything that counts.
- **The north shore of Longreach is not built.** The canoe turns round in mist, as it did on Keg Lake in 0.99.
- **The size of the walking records.** The server keeps where everybody has walked at up to 9.5 letters a tile. It was 10,000 for the whole world, and the world has grown past that: 12,152 for somebody who has been everywhere.

**Left for the creator:** whether it stands in the right place, whether there should be teachers, whether [the blanket fence](upper-lakes.md#what-leans-on-the-fence) may stay, and what lies past Longreach.

## 29 December · Fast asleep

*Version 0.101.0. It came to `main` with 0.102.*

**Creator direction.** "You can only bring along lucidities [...] of characters who are not on your account." "The characters you bring along with you gain a small amount of experience, similar to a share." "They can retain their stat distribution, but the total averages to yours, since you're summoning them into your reality." Then: "let's build it with one friend to start", and "a system that allows you to summon more than one person based on some major milestones you complete in the game."

**Not settled, in the creator's words.** "Being able to summon players makes a huge change to a multiplayer game and allows way more solo play. The whole concept of this is to strongly promote and encourage group play. However, playing a lot of retail FFXI lately does make me appreciate having trusts and being able to make progress solo. So I'm a little torn on the best vision for this game."

**Proposed for that:** a lucid gives you a chance alone, and real friends stay clearly better. And every further place is earned beside real people, so that summoning grows out of playing together and doesn't replace it.

**Chosen for the prototype, not yet by the creator.**
- **Brought to your measure, not averaged with it.** An average with a veteran is still far stronger than you. In trials a friend of a thousand ranks won about nine fights in ten where one at your measure won two to four.
- **Raising and Fitness come along whole,** up to half of the measure. A veteran whose Raising shrank could raise nobody.
- **Only friends who are signed out,** with nobody of their account in the world. The real one comes first: when they sign in, the lucid is gone.
- **Only somebody you have travelled with,** ten minutes near each other in all. This also makes a second account less handy, though it doesn't prevent one.
- **They count for nobody.** No company for a teacher, no loot, no experience for the lucid itself, no part in a milestone. Barrow wants real hands.
- **What they strike down is yours,** and you learn as far as your own part went, as with anybody.
- **They never begin a fight.**
- **Milestones ask who stood there, and not who holds the prize.** A claw can be handed round, and only one of a group wins it. Old Marrow with two real travelers, the hive's Queen with three.
- **Their name,** lucid, and how pale they are.

**What two would do.** Of 30 fights that nobody wins alone, one lucid at your measure won between a quarter and two thirds, and two won nine in ten or all. So a second place changes far more than the first, and should come late. It could also come weaker.

**Not decided.**
- Whether there should ever be more than one, and what for. Clearing a part of the Delves is an idea, but nothing there counts as cleared yet.
- Whether somebody may say that nobody is to dream of them. Now nobody is asked: they are told when they sign in. *Creator direction, 30 December: not by a switch but by [a place](#30-december--lying-fallow), underground, where one can sign out and be left alone.*
- Whether a lucid may go wherever its friend has never been. Now it may.
- Solo play has none.

## 29 December · At your word

*Version 0.102.0.*

**Creator direction.** "the ability to control a lucid for a short time, as well as some basic controls that appear in a small toolbar: stand still, follow closely and don't attack, act normally? any others?" The toolbar goes above the normal actions. "This could be used as a [pet] toolbar for wardens if they can later learn to befriend creatures." Then: "consider ways this breaks: you steer a lucid into a difficult spot and tell them to stand still and then walk away. How far away can you be and still be attached to the lucid? Would his pathing work to return to you? Does the lucid teleport back to you and return to normal behavior after a set distance of separation?"

**Chosen for the prototype, not yet by the creator.**
- **7, 8, 9 and 0,** right after the bar's 1 to 6, and only while somebody walks with you. The creator finds that there are too many odd keys already, so there is no other, and no new word to type.
- **Stay close:** no blow of theirs falls, not even when something is at them. A Healer goes on mending, near you.
- **Wait here:** they keep their place, and see only to what reaches them there.
- **Leading is short and costs something.** 20 seconds, no more than 18 metres from you, then 30 of rest. You stand still meanwhile, and a blow brings you back. So nobody plays two travelers at once, and nobody hides behind a wall while a lucid fights.
- **35 metres** is as far as you may leave one who waits. That is about where you lose sight of them. Then they stop waiting and come, on foot for a few seconds, and then they are simply there.
- **Called from nearer, they walk back the way they went.** Only if they get no further for five seconds, or need more than about 15, are they simply there.
- **One who fell and was left behind fades,** as one nobody can raise does, and their place is free again.
- **Everybody walks through lucids now,** and not only whoever dreams them. Since they can be told to stand somewhere, one could have shut a door for others.

**Where leading falls short.** Your own traveler moves the moment you steer. A lucid moves once the server has heard of it and told you, which is the way there and back and about a tenth of a second more. That is no worse than how everybody else is seen, but it is not how your own traveler feels. If it bothers anybody, the next thing to try is a click on a place for them to go to.

**Other orders that were thought of.** "That one", to send them at one creature, is worth having once there are two of them, or a creature of a Warden's. "Go there" can be had now by leading them and then telling them to wait. Fighting whatever comes near is left out on purpose: a lucid never begins a fight.

**A Warden's creatures** are an idea and nothing more. The row shows whatever orders the server says a follower knows, so it would need no second one.

## 29 December · One key for all of it

*Version 0.103.0.*

**Creator direction.** "we need to clean up the interface and actions. so many random keybinds and buttons presses, especially for our solo dev mode. Can we please move all of the dev actions into a single organized panel under one button, like insert key or something maybe? that same dev menu will become a gm menu on the live server and allow gm powers". Then, of the key: "how about shift f12 instead. i can foresee backtick being used for something later or with player abilities".

**Chosen for the prototype, not yet by the creator.**
- **F3 and F4 stay on their keys and are on the panel too.** They are useful to players and work online, and F4 has to bring the interface back when there is no panel to press.
- **R and Ctrl+Shift+R are gone with the rest,** so nobody starts again or erases a save by a slip.
- **The panel stays open** until it is closed, so that an hour can be pressed five times. It closes only for something that opens in its place. It doesn't stop whoever is running.
- **On a private development server** it holds one thing, the next body, as F7 did there, and aboard ship the next step, as N did. Anywhere else online it doesn't open.
- **All clothes** used to leave a traveler in their own clothes for good, and to save it. Now they are seen afterwards as they were before.

**Not decided.** Whether there is ever a GM's list, and everything about it. The proposal stood as it was, until [0.110](#1-january--the-game-masters-panel).

## 29 December · Waking up

*Version 0.104.0.*

**Creator direction.** "Your friend gets a message that they feel as though they've suddenly woken up from a deep dream but can't remember it." And one about the experience. "The player using the lucid gets a message that they're losing connection with the dream and it will depart soon (5min), unless the lucid is within a close distance (a couple screens) of the corresponding player. Both can never exist in the same place at the same time."

**Proposed on top of it, and accepted by the creator.**
- **They forget everything but whose face it was.** Then they have a reason to go and find that one, and nobody is dreamt of without hearing by whom.
- **A couple of screens is 100 metres.** Others are shown up to 50 metres off, so somebody halfway between the two can't see both.
- **Learning ends when they wake up.** Nobody learns in two places at once.
- **Not in the middle of a fight.** When the time is up they stay until it is over, a minute at most.
- **If the friend leaves again within the five minutes, the dream holds.** That is kind to whoever has a bad connection.
- **They grow paler,** so that there is no clock to watch.

**Creator decision: any number of people can bring the same friend.** "Those are dream versions. I think multiple people should be able to call the same friend." A rule that two of them could not meet was built and taken out again on the same day.

**Creator direction: nobody gains by being away.** "Say 20 people summon me. [...] We need to ensure this isn't exploited for experience gain or that it incentives people to stay logged out and earn faster experience than actually playing."
- **The measure for the day belongs to the friend** and not to whoever dreams them. Twenty fill the same measure sooner. *Measured: 600 with one and 600 with twenty, for somebody of 60 ranks.*
- **It also has a ceiling now, 900 experience a day** (`day_most`). A lesson alone was no limit, because lessons take more and more: for somebody of 1,000 ranks it could be 11,840. Hunting alone brings 5,300 to 6,600 an hour ([bots](economy.md)), so a whole day of being dreamt of is worth about ten minutes of play. The exception is an experienced Healer alone, who learns little that way anyhow: 900 an hour at 150 ranks and next to nothing from 200 on. In a three they learn as much as the Fighters do.
- **Signing in and out begins no new day,** and nor does somebody new who dreams of them. The day changes at midnight, universal time.
- **Nothing is made:** all of it comes out of what the dreamers would have learned.

**Chosen for the prototype, not yet by the creator.**
- **A minute on a development server** instead of five, so that it can be tried.
- **Another traveler of the friend's account** counts as the friend, for the time and for the distance.
- **Only whoever dreams them sees them grow paler.** For everybody to see it, it would have to be sent to everybody.
- **They also stay up to a minute if you have fallen** when the time is up.
- **Travelers page:** a friend who is awake can be shared with and sensed again at once. `/unlucid` still sends their lucid away.

**Not decided.** Every traveler has a day of their own, so somebody with several on one account could have each of them dreamt of. If that ever matters, the measure can belong to the account.

## 31 December · On a phone

*On `main` since 2 January. [What it is, and how to put it on a phone](ios.md).*

**Creator direction.**

- A proof of concept for iOS. "may need to make some small sacrifices on resolution or lighting, but probably not much."
- "one tap drag - character follows your finger. put another finger down to act as a right click and aim towards that second finger". The first half was tried on an iPhone 16 Plus the same day and given up: "my movement/control didn't translate as well as I would have liked". In its place "a typical mobile movement joystick that appears under your thumb anywhere on the screen". The second finger stays.
- Health and Balance go "further into the top left corner to get out of the view area".
- In place of "arrows", an arrow and the number, "just below the inventory icon on mobile, and just above the inventory icon on desktop". The arrow "can be replaced with whatever ranged/throwable item is equipped in the future".

**Choices made in building it,** open to change.

- **The arrow lands under the finger,** which hides what is aimed at. The creator, after trying it: "a fair trade off and can't think of a better system". A stick for the second finger was proposed then, and is there to compare since 1 January ("yeah lets give it a go!"). One of the two is to go. With a mouse the string is pulled away from the cursor, and only the distance on the screen counts. The bow's reach, time and price are the same for both.
- **Aiming with one finger was built first and taken out:** a drag away from the traveller, as with the mouse. With the creator's second finger, a first one always means "follow me".
- **The stick keeps coast and brake apart,** as [the Mac does](movement.md): lifted, they coast. Back in the middle, they stop short.
- **No running on without a thumb.** A click does that on a Mac. With a stick a tap would set people off by accident.
- **The second finger aims only with a bow in hand,** and a tap never shoots, so that somebody can be spoken to on the run.
- **The orders for a lucid move to the lower right on a phone,** where they push nothing up over the traveller.
- **Detail is High, 1920 × 1080 and 60 frames** until chosen otherwise. The light, the shadows and the water stay.
- **It asks "Play alone" or "Join a world"** as it opens. Playing alone exists elsewhere only in Godot, for development. Here it is the quickest way to find out whether a phone can do it.
- **The counter isn't shown while a window is open,** because on a Mac the window stands there.

**Decided since,** on 2 January: it is part of the game, and friends are to have it through TestFlight ([how](releasing.md)). Still open: windows made for fingers.

## 30 December · Lying fallow

*Version 0.105.0. [The story behind it](lore.md#the-fallow), with spoilers.*

**Creator direction.** "An earth temple, or a library, built underground with the purpose to protect people from the moon's influence on their dreams. If a player logs off there, they still gain slow experience when logged off, not as much as they could potentially get being a lucid, but not nothing, either. Just a small amount. But being in this underground place blocks your mind from the moon's influence, and you cannot be summoned." And: "I'd prefer not to call it a library (that's clan lord's system for where you log off to get exp when you're not playing)".

This takes the place of a switch for whoever doesn't want to be dreamt of. Saying no is a place one goes to.

**Proposed on top of it, and accepted by the creator.**
- **The Fallow,** under the one field in South Farms that nobody sows, and Moll, who keeps it.
- **At most a third of what a lucid may learn in a day,** and so never more than 300. For a Fighter that is about three minutes of hunting alone.
- **Never more in all than a tenth of what somebody learned by playing** since they last lay there. So nobody gains by staying away, and a second account that never plays gains nothing.
- **Friends see who lies fallow,** so that they can ask them to sleep outside for once.

**Chosen for the prototype, not yet by the creator.**
- **It goes by how long they lay there,** to the minute, and signing in and out makes no difference.
- **A week's worth can wait to settle,** for whoever plays a lot and sleeps there seldom. Slept elsewhere, it keeps.
- **Nothing settles for somebody who owes the Earth** ([a departure](economy.md#038a--departure)). What they did waits until they are square.
- **A lucid goes no further than the last step,** and nobody can be called from below. If a friend whose lucid is out comes home and lies down there, the lucid is gone at once, without the five minutes.
- **Torch, ember and the Moon's glow** go out. A torch that burns with the Sun's own fire doesn't, as in the rain.
- **No creature comes in.** Whoever is chased is safe behind the door.
- **Two beds are always taken,** by people from the farms. Each traveler who lies fallow fills one more, up to ten. Nobody is told who it is.
- **Solo play has the place and Moll,** but nothing settles there: nobody is ever brought along either.

**The risk.** If everybody sleeps there, nobody is left to bring along. It pays less, it is a walk of a minute or two from Pebblewick, and friends can see it. Whether that is enough shows only in play. The first things to change would be `a_day` and `part` in [fallow.json](../game/data/fallow.json).

**Not decided.** Whether there should ever be another such place, further out.

## 1 January · Anywhere at once

*Version 0.106.0.*

**Creator direction.** "can we make it so any login can have the dev console to teleport also?", for a first evening with friends.

**Chosen for the prototype, not yet by the creator.**
- **The host turns it on,** with `teleport=true` in server.cfg, and it is off to begin with. So a world where people should find things for themselves stays as it is.
- **Only teleporting.** The hour, the weather, lessons and the rest touch everybody, or what is saved.
- **Places on the list only,** and not to another player. Those with a canoe are left out, because canoes are for solo play.
- **Not once somebody has fallen,** so that rescue keeps its meaning. It is a way out of a fight before that.
- **Three seconds between two of them,** because the server makes new land ready each time.
- **A lucid comes along.**

**What it does to the rule** that admin commands stay off the network: accounts, invitations, backups and stopping the server are still only in the server's own window. This is a request like any other, and the server decides. Whether there is ever a GM's list was as open as it had been, until [later the same day](#1-january--the-game-masters-panel).

## 1 January · Who a game master is

*Version 0.111.0.*

**Creator direction.** "improve the cloaked figure. You can see the sphere face under the cloak. Make that darker under the cloak. After that's completed, make a clone of the cloaked figure and spice it up some, maybe some with glow effects coming from the hands or something to set them apart as another entity. We should create some kind of lore about what game masters are inside the universe that explains how they come and go. Something like a LOTR wizards lore or something. Open to naming suggestions, etc." And: "want to get fancy? Add a teleport in/out animation for when GMs arrive and depart."

**Chosen for the prototype, not yet by the creator.**
- **Nothing at all under the hood,** and no darker face. A face, however dark, is a ball again as soon as a lamp comes near. So there is a curtain behind the opening that no light falls on.
- **The coat is an evening,** because that is the one hour when Sun, Moon and Earth are all there. Each hand has the light of one of them.
- **Never white, and never a cone.** The first try was a pale coat with a tall pointed hood. In a picture it looked like a Klan robe, and was thrown away the same hour. The hood slouches now and the coat is dark, and both have to stay so.
- **A look and no powers.** What they can do is [decided separately](#1-january--the-game-masters-panel). A game master puts the coat on and off from their own list, and the host can give it to anybody. Nobody else can have it by asking the server.
- **The plain hooded figure is for newcomers only,** so that nobody takes one for the other. A traveler who was given it before is a game master in the new coat now.
- **Coming and going can be seen by everybody within 40 metres:** signing in or out, going to a place on the list, the coat itself, and going unseen in it. It is show only. The server has them there, or gone, at once, and they can be spoken to or hit from that moment.
- **Whoever has just come somewhere themselves sees nobody else come,** or everybody who was standing there would seem to rise out of the ground.
- **The sounds are one the game had,** the low ring of a lesson learned, played an octave deeper.

**Decided by the creator, the same day:** "Call them the Evenfolk". That is what game masters are in the world. Five other names were offered with it, and [the lore](lore.md#the-evenfolk) keeps a list of them.

**Proposed, in the same place:** why they are called so. They gave back more than they ever borrowed, so that Sun, Moon and Earth owe *them*. It turns the title of the game round.

**Not decided.** The story, and the rules that hold them back. Whether people in the game speak of them. Whether the coat should go on by itself while somebody works.

## 1 January · The rest of the map

*Version 0.107.0.*

**Creator direction.** "we discussed maps that could be purchased that remove the fog of war from the player's in game map. we should spec out where to buy these", and of the [six proposed](maps-for-sale.md): "Build all six".

**Chosen for the prototype, not yet by the creator.**
- **The last friendly face before new country sells the map of it,** and not Ula all of them. So every settlement has one thing nobody else has.
- **Prices of 8 to 14 glints,** rising with the distance.
- **The line under the map names only somebody near.** It doesn't tell anybody in Pebblewick who lives at the far end of the world.
- **Left in fog on purpose:** the deep woods past Fort Rostock, Smuggler's Rest and Ebbrock.
- **Aldous sells a "Map of Cedarhearth",** which the proposal called the Timber Road. In the game that is the road from the camp to Fort Rostock.

## 1 January · The Marigold by night

*After 0.107, without a new version.*

**Creator direction.** "make a really nice introductory image to the game", with Nano Banana, in place of the picture shown while a new traveller sleeps. And nobody should ask "When do we land?" once they have landed.

**Chosen for the prototype, not yet by the creator.**
- **Night, and still at sea.** The line over it says that she doesn't sleep. And nobody may promise an hour of landing, so a picture of the arrival itself would be wrong half of the time.
- **Hesper is at the wheel,** small, because she said she would bring you in.
- **The lighthouse gives away that there is one.** The lore already has it as the first thing seen from the Marigold, and anybody on the pier sees it. Nothing hidden is in the picture, and no figures in the stars.
- **No title on it.** "Thrice Owed" could stand there, as a film shows its name after the first scene. The place where you land stands there now. *To decide.*
- **In port the captain is asked something else,** not less: where she goes now. Her answer is new, and the creator hasn't read it.

- **The view drew slowly nearer to the land while one slept.** *The creator, on 2 January: "a shaking to it. it gave me a headache. Just make it static". It stands still.*

## 1 January · Only the nearest drawn

**Creator direction.** "Beyond 100 players + 100 enemies when the game starts slowing markedly, can we implement a system that just causes excess players or creates to not render. That the game only renders the closer x amount of models closest to the player?" Then, offered a measurement first: "Add the Mac test".

**Built:** [the measurement](playtesting.md#how-many-figures-a-computer-can-draw), and nothing in the game.

**What speaks against leaving them out altogether,** tried in a copy of the game with 100 against 100:

- **Enemies vanish in plain sight.** The whole fight fits on one screen, and the hounds go first because one's friends stand closer.
- **They still bite and stand in the way.** What the graphics settings leave out must never change what anybody can see coming ([display.gd](../game/display.gd)).
- **The nearest aren't always those who matter:** a giant, whatever is after you, whoever has fallen.
- **Their torchlight, words and blows go with them,** and nobody can click on them.
- **It doesn't help the server,** which has its own limit.

**Proposed, not decided:** the nearest 40 to 60 as they are, and always giants, what is after you, friends, the fallen and whoever is selected. Everybody else as a simple figure with a few shared poses, all drawn in one go. Only while the computer falls behind. **What the Mac says decides** whether that is worth building, and how many stay as they are.

## 1 January · Who wants what

*Version 0.109.0.*

**Creator direction.** What is picked up for somebody should be kept in a key items window, with who asked for what. Character and satchel together, abilities and ledger in a window of their own, the map in one, the travelers in one. The log down where the chat is, "maybe as a separate tab". And the borrowed rod was nowhere to be found.

**Chosen for the prototype, not yet by the creator.**
- **Key items is a tab beside the satchel,** because both are about what one carries. It has a key of its own, **K**.
- **It tells nobody what they haven’t heard.** A thing found before anybody spoke of it is "somebody’s". Ask people, and the page fills in.
- **Who has asked for something still to be found is on it too,** with what they said and where they think it is. That is the half that was hardest to keep in mind.
- **The coal from Sella is there,** with how it feels and what comes next in the words she uses. Nothing is counted.
- **Loans are there as tools.** They weigh nothing and can’t be set down, so they don’t belong among the goods in the satchel, which says at the bottom how many there are. The number on the button counts only what is to be brought to somebody.
- **The windows open side by side** instead of taking turns. So the map can lie beside who wants what. At 1280 wide two fit, and a third closes the one that was open longest. Esc closes them all.
- **Two windows cover the middle of a small screen,** and the traveler with it. Somebody who wants to see where they run keeps one open. Windows that can be dragged about would be the next step, if this is felt as a lack.
- **Folded, the corner shows the chat and the log together,** each line for a few seconds. With tabs alone, somebody reading the chat would miss "You are out of breath", and somebody in a fight would miss a friend. Neither can push the other out: the latest of each always has its place. Open, each has its own tab.
- **Alone there is only Activity.**

**Not decided.**
- **A thing is still fetched back after the second midnight,** as before. With a page for it, that may feel like losing something. It could stay until it is brought back, or the page could say when it is old.
- **Should what is handed over leave a trace,** such as a list of whom one has helped? It would be pleasant to have, and it would show a number that is kept hidden on purpose.

## 1 January · The game master's panel

*Version 0.110.0.*

**Creator direction.** "let's build the gm powers for the live server using a similar shift-f12 panel", after reading that this would let admin commands travel over the network, which the project's rules forbade. Earlier: "that same dev menu will become a gm menu on the live server and allow gm powers :)"

**And once it was built,** the same day:
- **A separate account for the work.** "maybe does make more sense to have it on a separate account. Then they can dual box if needed." It stays with the account, and the [host guide](host-guide.md#game-masters) recommends a second one.
- **No creature minds a game master whom nothing can hurt.** Otherwise they could stand before a traveler of their own, in a second window, as a shield that never falls. Proposed with the answer about accounts, and agreed: "Do both".
- **They can go unseen.** "we should also make it so GMs can be invisible, so they can spy on players :)"
- **They can send people to the places on the list.** "GMs should be able to teleport people, even groups of people, to some of the locations we've setup as teleport spots already."

**What that changes in the rule.** Admin commands stayed off the network altogether. Now one short list of them is on it, for whoever the host has made a game master. [AGENTS.md](../AGENTS.md) says so, and what never goes on that list: accounts, invitations, passwords, backups, restoring and stopping the server, and making somebody a game master.

**Chosen for the prototype, not yet by the creator.**
- **The host makes one in the server's own console,** with `gm ACCOUNT`, and ends it with `gm ACCOUNT off`. It belongs to the account, so to every traveler on it. Nothing a player's game sends can make anybody one.
- **What is on the list:** nothing hurts, get up, go to a place, the cloak; an hour on and the right time; the sky; go to somebody, bring them, put them on their feet, get them unstuck, send them away; say something to everybody.
- **Work isn't play.** While nothing can hurt them, and for a minute after, they learn nothing, pass nothing on, and what they bring down leaves nothing. Whoever fights beside them learns as usual.
- **Nobody can be given anything.** No experience and no things, because those stay in everybody's saves.
- **Players are told who did it.** "Mara, a game master, has brought you here." Nobody should have to wonder what happened to them.
- **The server's log has every use,** with who and to whom.
- **The hour goes forward only,** less than a day, and back to where it was. A sky and an hour that somebody put on let go by themselves five minutes after the last game master has left, and with the server.
- **Sent away means for ten minutes.** `kick` in the console lets somebody straight back in, which helps nobody against a nuisance. Keeping somebody out for good is still `disable`, in the console.
- **One game master can't send another away.** That is the host's business.
- **Unseen is as if signed out.** Nobody's game is told that they are there, so not even one that has been tampered with can show them. They are on no list, a share with them ends, nobody bumps into them, and they leave no footprints. They see, hear and go about. They can't speak, fight, trade or pick anything up, and nothing can hurt them meanwhile.
- **It lasts** until they press it again, also when they sign out and in, so that nobody is announced by mistake. After a restart of the server they are seen like anybody.
- **It isn't kept from players that it can happen.** The [player guide](player-guide.md#if-something-goes-wrong) says so, and the log has when it began and ended. Whoever is helped by somebody unseen is still told by whom.
- **A group is everybody within 15 metres,** on the same floor. The button says who that is before it is pressed. Whoever is down stays, and so does the game master, who can follow by their own list. Lucids go along with their friend.

**The risk.** A game master's password is worth more than another's. Whoever has it can move people about and change the sky, though not take, give or erase anything. `gm ACCOUNT off` ends it at once.

**Not decided.**
- Whether players should be able to call for one.
- Whether the cloak should go on by itself while somebody works.
- Whether they should be able to set down creatures for an evening's event, or give things.
- ~~How a game master sends somebody to a cell.~~ Built in 0.112: [The Long Think](#1-january--the-long-think).

## 1 January · A server that stays up

**Creator direction.** "Want something scalable and usable for maybe 100 players? I'll realistically probably only get a few, but I feel like we may be at the point where having it persistent would help with testing and improving the game." Of what was offered: "Build update & backup".

**Proposed, and the creator's to take:** a small rented server in Virginia to begin with, and a faster one by the hour if a hundred are expected. The world is one folder and can move. A name of one's own, so that its address never changes.

**Why it is built so:**

- **Going back puts the world back too.** An older version can't always read newer travelers, so the program alone would leave people outside. What was played since is set aside, never deleted.
- **The new version is judged by what it does:** it listens, is still up eight seconds later, and has no fewer accounts and travelers. Otherwise nobody need be awake for the old one to return.
- **Only published versions.** Players need exactly the server's version, and only those can be downloaded.
- **The Mac fetches, the server doesn't send.** A server somebody has taken over then holds no key to the Mac, and can't delete the copies. It costs that the Mac has to be awake some time each day.
- **No storage service.** That would be another account and another bill, and the copies hold password hashes.

**Left for later:** small patches for players in place of 800 MB each time. Built in 0.115: [Games that update themselves](#2-january--games-that-update-themselves).

**Before strangers are invited:** nobody can be silenced or reported, though a [game master](#1-january--the-game-masters-panel) can send somebody away for ten minutes or [into the gaol](#1-january--the-long-think). A lost password needs the host, and a crash in the middle of a trade [could lose or double something](review-0.84-scale.md#what-breaks-first). No server has run for days on end yet.

## 1 January · A map to keep in sight

*After 0.111, without a new version.*

**Creator direction.** "I’d also like the map to be moveable and resizable, and a slider to set transparency. Think the FFXIV map that some players leave on screen while moving around."

**Chosen for the prototype, not yet by the creator.**
- **It is only loose once it has been moved.** Whoever just wants a look gets it beside the other windows, and Esc closes it, as before.
- **Loose, Esc doesn’t close it.** Esc is how one stops here, so a map that went with it would be gone every few minutes.
- **A click on a loose map goes to the world,** because it may cover the spot one wants to run to. Dragging moves the painting. Somebody who stands still and clicks on it starts running. If that is a nuisance, clicks could go through only once it is faint.
- **Dragging doesn’t stop you any more.** Before, sliding the painting ended a run. Now it is like a satchel: you keep to your way while the pointer is busy.
- **It lies under everything else,** so it can never cover an answer in a conversation.
- **The traveler’s arrowhead doesn’t fade,** and the names fade less than the painting.
- **Its three buttons come with the pointer** when it is loose.
- **The painting is not to scale,** so it shows where one is and not how far it is. Small and close, that is more noticeable than on a large page.

**Not decided.** Whether the other windows should be movable too. It is the same few lines for each, but every one that stands about covers a fight.

## 1 January · Names that are spoken for

*After 0.111, without a new version.*

**Creator direction.** "should NPC names be restricted for players in character creation?" They were, with holes. Shown which, and what would be done about each: "Close the name gaps".

- **Every word of a name is kept.** Only the first was, so Sergeant Lull kept "Sergeant" and left Lull to anybody.
- **Kept now:** every resident, everybody aboard the Marigold, the creatures with a name, Pebblewick, and Gm and Gamemaster beside Admin and Moderator. They are read from `game/data`, so whoever is added there is kept without anybody thinking of it. A test fails if a new file of people is forgotten.
- **Only the name itself.** Tarna is free though Tarn isn't. Keeping lookalikes too would annoy honest people and use up good short names.
- **Nobody loses a name.** It is asked when a traveler is made, and at no other time. So somebody new in the game can turn out to share a name with a traveler who is there already: look before naming them.
- **The host may still do as they please.** `import` doesn't ask.
- **It no longer says "someone in town".** Some of them aren't, and it told a little too much.

## 1 January · The Long Think

*Version 0.112.0.*

**Creator direction.** "Add a prison to Fort Rostock. Should be large enough to house several players. Will need a few guards and a sectioned off area where the cells are. Also some solitary confinement cells where GMs will be able to send naughty players." Then, to the session that built the game master's panel, which was to agree with this one on "sending naughty players to solitary confinement or to a regular prison cell, and what that looks like": "A regular prison cell might be set with a timer or something." Asked how long a game master may keep somebody without the host: "Up to 1 day".

**Chosen for the prototype, not yet by the creator.**
- **Behind bars is the milder turn, and comes first on the list.** They have the run of the four open cells and the passage, and can talk with whoever is there. Nothing holds them but the server: on going past the gate they are put back, within a second, and told how long it still is. So the cells need no lock that one player could turn on another.
- **Both kinds have the same three lengths,** and a game master can move somebody from one to the other.
- **What the host decided is the host's.** No game master can shorten it, change the kind or let them out. Else half an hour from the panel would make an end of the host's thirty days, and a game master may have a second account that the host has shut in.
- **A game master does it from [their panel](dev-panel.md#the-game-masters-list),** for 30 minutes, 2 hours or a day. It asks first, as sending somebody away does. The host can do it in the server's window too, for up to 30 days and with a reason.
- **A game master can't shut in another one.** The host can, and then none of their own powers gets them out.
- **Nor does any other button take somebody out by mistake.** Bringing them, sending them to a place and getting them unstuck all say that they are in the gaol. Going to them works, so that one can talk.
- **Any game master can let out whoever another one put there.** The log says who did.
- **The cells with bars never lock.** They are there to sit in, to wait for a friend or to play at prisoners. A door that one player can shut on another is a way to be nasty.
- **The cells with doors have no way through at all.** Nobody can be let in or out by a trick, and nobody wanders in by mistake.
- **A sentence is for the account,** not only for the traveler named. Otherwise the next traveler on it would carry on.
- **It runs by the real clock,** also while they are signed out. Nobody has to sit at the screen for it.
- **In the window, half an hour when no time is given, and 30 days at most.** Whoever should stay out for good is better served with `disable`.
- **They are told who did it and for how long,** with the host's reason if there is one. Every five minutes they hear how long it still is.
- **They come back to where they were.** So it is no free ride to the frontier, and nobody from Pebblewick is left alone among wolves.
- **What they say is heard in the house only.** Friends can come and talk to them through the door. Nobody in the yard has to listen.
- **Nothing is taken from them:** no glints, no experience, no mark that others see.
- **The gaol has its own small joke,** a dozen keys of which one is always missing. Nobody can be sent there by a resident or for anything done in the game.

**Not decided.**
- **Whether crime in the game should ever lead here.** A cell for a night, for stealing or for a brawl in the tavern, would be a different thing from a host's punishment, and the two shouldn't look the same.
- **Whether visitors should be allowed.** They are now.
- **Whether whoever is behind the bars should see the gate shut.** It stands open, as for everybody, and they only notice on going through.
- **More than four in solitary** share, up to five in a cell. Then it isn't solitary.

## 1 January · Both hands

*Version 0.113.0.*

**Creator direction.** "I think tools should just take up a regular inventory space and need to be equipped in your weapon slot. Fishing lures and bait can either be used directly from the inventory, or equipped as ranged ammo. Should have a ranged ammo spot. A fishing pole takes two hands to wield." It began with "I don't see the borrowed fishing rod in my inventory anywhere?" Shown a plan for the rod, the bow and the ammo place, with its main risk: "Map and tools".

**Why it is better.** Loans had a rule of their own, a mark nobody could see, and each new one needed a line in three places. Now a rod is a thing like any other, and whoever looks for it finds it where things are.

**This takes the place, for now, of two weapons ready at the hip and on the back** ([25 December](crafting/items.md)). With a rod, a bow and a weapon that changes hands by itself, nobody needs a second place on the body yet. It comes back with the next weapon, and a bow that is a thing makes it easier.

**Chosen for the prototype, not yet by the creator.**
- **It takes its space while it is in the hands as well.** Otherwise a fish could take that space, and there would be nowhere to put the rod when something attacks.
- **The ammo place points at a stack in the satchel** and holds nothing itself. That makes both of the creator’s ways one: use it from the satchel, or choose it in the place. It is remembered with the traveler. Before, a new session began with bread.
- **No torch while fishing.** Eels only bite at night, so it costs something: a friend with a light, a fire, or the dark. A Healer’s ember goes away too.
- **E still takes the rod out.** Nobody has to open a page to fish.
- **A weapon drawn drops the line,** and the fish with it. A blow brings the weapon out by itself, so nobody is bitten while they look for it.
- **Practice arrows stay free and take no space.** They come with Linnet’s bow, and she fills them up. Real arrows, when there are fletchers, can be a stack like bait.
- **A gift fits into a full satchel,** as gifts always have. What is bought doesn’t: Tarn keeps the ash rod until there is room.
- **The bar doesn’t give the rod somebody else’s place.** It comes by itself only to one that is really free.
- **Bram’s heavy hilt stays with the key items.** It goes on a weapon and is no thing by itself.

**Not decided.**
- Whether eight spaces are still right to begin with. A rod, a bow, bait and a lure fill four. If that is a nuisance, two more at the start is the smallest remedy.
- Whether a bought rod can be given to a friend. Like a garment, it can’t be set down yet.
- Whether the axe at the felling and the forge’s hammer should be things too. They are there where they are used, and nobody has to bring them.

## 2 January · A piece of the moon

*Version 0.114.0. The bonus was built on 29 December and waited on a branch of its own, as a brass luggage tag.*

**Creator direction, 29 December.** "I'd like to be able to progress to high end within a few days or a week during the closed beta phase." By "a special closed beta piece of equipment", "jewelry or something that gives huge exp bonuses". To [the review](review-0.99-beta.md): "testers do not keep their ranks when the beta ends, and ranks may reset several times throughout the closed beta also in order to test things. After closed beta, they retain their necklace but it no longer gives a bonus."

**Creator direction, 2 January.** The luggage tag was "kinda meh". Instead "a small chunk of moon", with the description "that it came from a piece of the moon, given to those who were there when the dream took its first shape". "Still a necklace." Its name is **Moonstone Amulet,** "a subtle nod to clan lord in a way also".

**So growth over years stays as it is.** Only the beta is quick, and nobody begins the real game ahead of anybody else.

**Chosen for the prototype, not yet by the creator,** except for the picture.
- **25 times.** It is one line in the host's settings.
- **When they get it:** with the pledge, not before. The first half hour is what a new player judges, so it is tested as it will be. *(Changed in 0.116 by the creator: [everybody has it from the start](#2-january--a-moon-for-everybody).)*
- **Blue for as long as it works, plain stone afterwards.** The creator, of the second drawing: "i don't like the craters". Of the third, with round ones, in both colours: "love it". Blue is the Moon's colour. What it says about itself is true during the beta and after, so it stays the same.
- **It goes on to the skill they know least** when a set runs out. Without that somebody who never opens the ledger would need five times as long. Taking a set out of the ledger is how one says no.
- **Going to ground costs what it always did,** and sharing passes on the usual amount.
- **A reset takes ranks and nothing else.** They stay a Fighter or a Healer. The errand for borrowing stays done, but borrowing has to be learned again at 500 ranks.
- **Crafts are left alone,** by the amulet and by a reset.
- **Nobody can give it away,** or late arrivals would be handed one that says they were there.

**Not the Healer's moonstone.** That was what Healers carried in the hand before the [ember](icons-and-textures.md), and it stays in reserve. If it ever comes back, the two need different names.

**Left for the creator:** whether a reset should also undo the choice between Fighter and Healer, and whether crafts should go faster as well.

## 2 January · A moon for everybody

*Version 0.116.0.*

**Creator direction.** "my new character I just created didn't get the moonstone amulet for some reason". That was as built: it came with the pledge. Asked whether to keep that: "we need to give it at the start. Some players choose to be just travellers as a supported playstyle". And: "we should make sure existing characters get their's delivered if they don't have one also".

**A Traveller isn't somebody who has yet to choose.** Whatever is made for everybody has to reach them as well. A beta where they alone learn at the old pace would test everything but that.

**What it costs.** The first half hour goes by far faster than it will in the real game, so the beta says little about how it feels to begin. Whoever wants to know takes the amulet off for an evening, or asks somebody new to.

## 2 January · Games that update themselves

*Version 0.115.0.*

**Creator direction.** "also the clients should auto update now correct?" Told that only the server did, and of a plan that began with one trial: "Build auto updates". While it was built: "we probably don't need to maintain the mac or windows servers now."

**The trial came first.** The published 0.113.0 with everything that had changed up to 0.114.0 laid over it is 0.8 MB in place of 800, and it signed in on a 0.114.0 server.

**Chosen for the prototype, not yet by the creator.**
- **It follows the server, not the newest release.** The two must be the same, and the host decides when. A player who is ahead is shut out as surely as one who is behind.
- **Nobody is asked before going forward.** There is nothing else they could do there. It can be cancelled. Going back is asked about, because that is somebody else's decision reaching into one's own computer.
- **Before the password,** so that nobody types it for nothing.
- **What was installed stays as it is,** and updates are laid over it at each start. On a Mac a changed app counts as damaged. And there is always something to go back to.
- **The server only says a number.** The game fetches from one address that is built in. So a stranger's server can't send anybody a program.
- **What goes into an update is decided by Git,** not by comparing what Godot made. The same version built twice differs in 3,953 files and 360 MB, because Godot names and packs things a little differently each time.
- **One step from each release to the next.** Somebody who was away for three fetches three small ones. After a long time the whole download may be less, and then it is offered.

**Time to finish what one is doing.** The creator: "we could just schedule a server restart for updates with system messages, no?", and then "yeah lets add that as part of a command arg, that we can set the time to be longer than 1 minute". So `update.sh in 15`. Without it there is a minute, as before. It doesn't wait for an empty world, and it goes on waiting if the host's connection breaks, because by then everybody has been told. A time of day, such as every Tuesday at four in the morning, isn't built.

**What it costs.**
- **Only published versions can be followed.** A server on something unpublished shuts everybody out.
- **Whoever can publish on this GitHub account can put a program on every player's computer.** That was so before, for whoever downloaded. Now it happens by itself, so the account's two-factor sign-in matters more. Signing the updates with a key kept off GitHub would close that. It would also mean a step by hand at every release, so it is left until there are strangers.

**Left for the creator:** whether signing is wanted before the beta is advertised.

**The Mac and Windows servers are gone** from the downloads, with their .bat and .command files. Releases build faster and there are two fewer to test. `world-data` is the same everywhere, so nobody's world is lost. Host Kettlewick.command stays, because it runs the project folder itself.

## 2 January · Glass on the run

*After 0.114, without a new version.*

**Creator direction.** "if leaving certain panels open, but I'm actively running, the running + cursor should continue over those panels. Also maybe while actively moving, those panels become translucent? And solid if I'm not running and clicking on them? Push back if my ideas aren't sound or that it will raise other issues".

**It is sound, and simpler than what there was.** Until now whoever had the pointer on the satchel kept to the way they were going, so that things in it could be used on the run. That was a choice made here in 0.59.1, not the creator's. One rule is easier to learn than two: on the run a window is glass, and standing it is a window.

**What it costs.** Nothing in a window can be used on the run. What one needs there is on the bar.

**What else it would have raised, and what was done.**
- **It goes by whether one is running, not by how fast.** Every tree and every fight brings one to a halt for a moment, and the windows would flicker. They take a quarter of a second to change.
- **A number pressed over the satchel puts that thing on the bar.** On the run that would happen by accident, in the middle of a fight. It doesn't any more, and the bar can't be rearranged there either.
- **Mending oneself was refused with a window open.** On the run it isn't now. Standing it still is.
- **Two quick clicks to stop** would have put something on or off with the second. That one does nothing.

**Chosen for the prototype, not yet by the creator.**
- **Half is left to see.** `SHEER` in [satchel.gd](../game/satchel.gd) is the number.
- **The map beside the others is glass too.** One that has been put somewhere by hand is not: it has its own slider, and can be dragged on the run as before.
- **A conversation stays solid and holds your course.** Somebody is waiting for an answer, and it closes by itself after 6 metres.
- **The development list stays solid as well,** because its buttons are for pressing on the run.

## 2 January · What things cost

*Version 0.115.1, after the creator read a list of everything in the game and what it costs.*

**Creator direction.** "The mantles should be removed from those vendors. We will spec to include them for specific factions or groups. The mantle should represent something important, not just handed out so easily. Same with the capes."

| | Was | Is |
| --- | ---: | ---: |
| Madder shirt, oat pants | 1 | 10 |
| Surf boots | 1 | 15 |
| Twenty baits, at Tarn's and Marl's | 1 | 10 |
| Canvas pack, 14 spaces: "should be MUCH more expensive. Maybe 200" | 6 | 200 |
| Hide pack, 20 spaces, and four hound hides: "maybe 800?" | 12 | 800 |
| Fern mantle, Tidekeeper's cape, Vesper tails | 3, 6, 9 | not for sale |

**Chosen for the prototype, not yet by the creator.**
- **Vey doesn't give the Ember mantle away either.** She did, to whoever brought her the secret of Iri's red. She pays ten glints now, what Tarn asks for a shirt of that red. `errand_pay` in [items.json](../game/data/items.json) is the number.
- **Whoever has a mantle keeps it,** and can wear it. Once mantles stand for something, these older ones will have to be told apart or taken in.
- **Having told Vey opens nothing any more.** The mark is still saved.
- **The shop says no before it takes the glints,** to a Halfling or a Frosk who wants boots. It goes for anything a people can't wear, in any shop.

**What the prices do.**
- **Dearer bait doesn't make fishing pay less.** Bread is free and earned what it did, 30 to 66 glints an hour for a bot that never stops. Only somebody in a hurry to learn will buy bait now, at a loss of 40 to 70 glints an hour. *So [what fish fetch](#2-january--half-for-fish) was halved in 0.116.1.*
- **The packs are far out of reach at first.** What a newcomer's hunting brings is 10 to 35 glints an hour, so 200 is 6 to 20 hours of it without a pause, and 800 is 23 to 80. At 200 ranks, with 33 to 108 an hour, it is 2 to 6 and 7 to 24. Meanwhile eight spaces have to do, and a rod, a bow, bait and a lure fill four.

**Left for the creator:** which factions or groups a mantle stands for, what Vey sells until then, and whether everybody should begin with ten spaces now that the next pack is so far away.

## 2 January · Half for fish

*Version 0.116.1.*

**Creator direction.** "lower what Nib pays for fish", after "Otherwise, fishing is too profitable (it still may be)".

**Chosen for the prototype, not yet by the creator.**
- **Half.** Ten small fish for a glint, where it was five, and the others likewise ([all of them](crafting/fishing.md#measured)). A bot that never stops earns 15 to 33 glints an hour. A newcomer's hunting brings 10 to 35, and has to be survived.
- **Ten is a full space in the satchel,** so a space of small fish is a glint. Seven spaces of them, with the rod in the eighth, are seven glints a walk.
- **Marl pays the same as Nib,** as they always have. A togue was the one fish sold singly. Now it takes two.

**What it costs.** The first glint takes longer: a slow beginner had two after ten minutes, where it was five. And a lure, at a glint each, now earns less than bread for anybody who loses a few.

**Left for the creator:** whether fish should be good for something besides glints. Cooking would give them a use, and then the price matters less.

## 2 January · A common dress

*After 0.116.1, without a new version.*

**Creator direction.** "a full standard dress for the women of each race. It should be a simple long dress with short sleeves and a low cut. Dye-able. Common dress could be the name."

**Chosen for the prototype, not yet by the creator.**
- **It takes the place of the shirt,** and trousers or a skirt stay on under it, unseen. A place of its own would have meant a fourteenth in every save, for one garment. That she keeps her trousers on also means that nobody has to find room in the satchel to put on a dress.
- **The neck ends just above the linen band round the chest.** There is no skin under that band on any of the seven. Lower means new bodies, painted and fitted again, and it is the one thing here that can't be changed cheaply.
- **Only looks,** like all plain clothes. What it is made from, six linen and three thread, is [a proposal](crafting/equipment-list.md#clothing).
- **For women only,** as the skirts are.

**Left for the creator:** whether the neck is low enough, and how players come by it. Tarn could sell it, or a tailor make it once there is tailoring.

## 2 January · Holding on

*Version 0.117.0.*

**Creator direction.** "we need to make fighting and healing a bit more sticky. hard to hold your spot against a creature or a player when healing". After 0.25 a playtest had noted already that combat might benefit from slightly more grip, and it was put off.

**What was wrong.** Three things, and the third was the worst.
- **Healing had no hold at all.** A healer had to point within 30° of their patient and stand within 0.92 m, every moment. Each slip began the third of a second before the first warmth anew, and a fighter who steps about causes one every few seconds.
- **The hold on a creature was narrow.** It was whole up to 15° to the side and gone at 37°, while a blow lands up to 57°.
- **Pointing at the patient didn't heal.** Somebody beside you is so near the middle of the screen that the pointer on them meant standing still. One had to point past them, and nothing said so.

**What holds now.**

| | Was | Is |
| --- | --- | --- |
| A creature, steering to one side | whole up to 15°, gone at 37° | whole up to 37°, gone at 60° |
| A friend under your hand | not at all | the same |
| To begin mending | within 30° and 0.92 m | the same |
| To go on | the same | within 60° and 1.27 m, and 0.4 s to come back |
| A friend who steps away | gone | you go after them, at four fifths of a run, until they are at hand |
| Pointer on whoever you fight or mend | a crawl, or nothing | presses on them |

**What it does,** with players made up for it: a shaky hand, a fifth of a second to react, a fighter who keeps stepping about and a healer at their side. Share of the fight in which the healer mends:

| Pointing | Three mill rats | Two holt hounds | Three bristlebacks, fighter standing |
| --- | --- | --- | --- |
| At the patient | 0 to 57% | 0 to 68% | 0 to 73% |
| Half a metre past them | 11 to 61% | 13 to 84% | 5 to 91% |
| A metre past them | 37 to 65% | 51 to 86% | 50 to 100% |
| Two and a half metres past them | 65 to 91% | 49 to 97% | 91 to 100% |

**What it costs.**
- **Leaving takes a clearer turn.** 30° to the side was enough to slide off a creature, and is no longer. A click and the middle of the screen still let go at once.
- **A healer who stays close is in the way more.** Bodies are solid, as the creator wants them. A fighter who keeps stepping about landed up to 14% fewer blows with a healer pressed against them than with one who kept slipping off. One who stands lost nothing. **P** changes places. If it bothers anybody, the next thing to try is a healer who can reach from half a step further off.
- **Healers will heal more,** because they miss less. Nothing about how fast, how much or at what price has changed. If fights get too easy, that is where to look.

**Chosen for the prototype, not yet by the creator.**
- **Nobody is pulled to anybody.** It only holds whoever steers at somebody already, and only begins at a touch. A pull from further off would make hard fights easier to stumble into and take away from positioning, which is a skill here.
- **A healer on their way to somebody hurt isn't held by a creature in between.** Within 3 m of a wound the hold on creatures is the old narrow one.
- **When the patient is well the hand stays, and the next wound begins afresh.** Healing it at once would have made a healer who just stands there stronger than before.
- **Somebody else has to be meant clearly** before the hand goes over to them.
- **Running by is as it was.** From 3.5 m/s to the side the hold on a creature is the old one.

The numbers stand at the top of [grip.gd](../game/grip.gd) and of [care.gd](../game/care.gd). `WIDE` is the one to turn for more or less of it.

## 2 January · Emotes

*Version 0.118.0. [The spec](emotes.md) has all of it.*

**Creator direction.** "please spec and build some basic emotes for our players to use to express themselves and their characters."

**Chosen for the prototype, not yet by the creator.**
- **Twelve, in two rows of six,** the second of which is the other half of the first. A wheel under the pointer was the other way to do it. But the pointer steers here, so it would have turned whoever runs.
- **For company only.** No emote does anything in the rules, so nobody will ever do one for what it brings.
- **Poses worked out, not clips.** Hands, feet and head are told where to be, in lengths of each body's own arms and legs, and the joints follow. Sixteen bodies times twelve clips would have been 192 to make and to look after, and they would not have gone over a run. The price: nothing here is as supple as a clip made by hand. If one of them deserves that, it can have one.
- **They are told with how somebody looks,** not as a message of their own. So whoever comes round the corner sees you sitting, and a lost packet loses no wave.
- **Your own shows at once.** The server could still refuse it, and then you have waved and nobody saw. Both go by the same rules, so that should be rare.
- **Words as well as the gesture,** in the chat of whoever is near.

**Creator direction, the same day.** "emotes should be in their own panel probably?" They had stood in the bar's place until one was chosen. Now they have [a panel](emotes.md#the-panel) above the buttons at the lower left, which stays open, and the bar keeps its numbers.
- **T held, and a number, is the quick way.** Numbers by themselves in an open panel would have been quicker by a finger, but then the sword is not on 1.

**Left for the creator:** the set of twelve, the key, the words in the chat, and residents who wave back.

## 2 January · There was a whole hill

*Version 0.119.0. Spoilers. [The review](review-0.118-goals.md) says why.*

**Creator direction.** "I think we should have people in pebblewick complaining about the hive, and maybe someone who starts players on a quest to quell some of the numbers of redmaws, and the quest rewards some experience." And after reading the review: "Copper Kettle for sure. Yes build the grumbling and Corrie's first job, and the small repairs as well."

**Chosen for the prototype, not yet by the creator.**
- **They complain about barley, not about a hive.** Nobody in the village has been inside. What is under the hill is for whoever goes and looks.
- **Nib grumbles, Orris answers.** One person to ask is enough, and his inn is where everybody comes.
- **35 ranks before he says where.** At 35 a lone Fighter beats those by the door every time. Before that he says it isn't a place for you yet. He can be asked all the same, and nobody is stopped from going.
- **A dozen, of any sort, anywhere,** as long as it still teaches you something. So nobody is paid for stepping on what is far beneath them, and a strong friend can't do it for you. Two who fight together both have it counted.
- **What was done before asking counts,** but only from this version on. Older kills were never written down.
- **Whoever has outgrown those by the door** (from about 300 ranks) is told that it's lower down they would be missed.
- **One lesson's worth of experience, at least 40, and no glints.** It is what the next lesson costs of what you train, or of your best skill. The amulet doesn't multiply it: 25 lessons for one thank-you would be the best bargain in the game. What you owe the Earth is taken first, as from everything.
- **It is never lost.** If no lessons are under way, it waits for the next ones, also where hunting would go to waste.
- **Corrie notices everybody's work.** On a day when eight or more have fallen, whoever did it, Corrie says so to all who come by.
- **Not promised: barley.** Corrie "could sow". Nothing grows there yet, and the redjaws come back as before.

**The small repairs.** The inn is the Copper Kettle on its signs and on the map. Sella's coal counts today's help when she hands it over, but stops one short while anybody is left to help, so that you still see it wake. The first kill no longer sends everybody to Sella. Bram says it when one rat is missing to a first lesson, Varn says to draw one rat from the edge, and Cobb says how long until the glass has Sun. The ship says to use whichever washroom is yours. Going to ground says that what you know stays. At the toll they send you to Nib with pelts. [hunting.md](hunting.md) has the right ranks for the yard's rats.

**Creator direction, the same day,** when asked whether practice should still go to waste once a set of lessons is used up: "yes, experience is lost if you've run out of lessons, but it should give you a message in the log saying that you've run out of training materials to switch what you are learning in the ledger or return to that trainer." So the rule stays [as it was decided](#revision--lessons-and-discovery), and the amulet is the one exception.
- **The log says it twice over:** when the set runs out, and each time something is lost for it. It used to say only "Poise training material exhausted."
- **It names who teaches it,** and the ledger only if something else in there can be trained. Nobody is sent back to a teacher who has no more of it.

**Left for the creator.**
- Whether a dozen is the right number, and one lesson the right thanks.
- The floors, the Queen and "Heard anything?", which are next in the review.

## 2 January · A plain shirt made new

*After 0.119, without a new version.*

**Creator direction.** "rebuilding the shirt from scratch for all models is going to be more efficient and produce a better outcome", in place of mending the one there was. And of the skirts: "Can we change it so that the shirt is tucked into the waist of the skirts?"

**Chosen for the prototype, not yet by the creator.**
- **One shirt in every colour.** All plain dyes and the healer's linen are the same cut, so a dye stays only a colour. It has a belt and a laced slit, after the sheet it was painted from.
- **Only the plain shirt is tucked in.** The fine shirt and the quilted coat are cut to hang, and would each need a second shape.
- **Hair goes half-way down over a cloak** and not all the way. All the way it sinks into the cloth, and not at all it stands out in front.

## 2 January · Eight faces

*Version 0.120.0. [Everybody, with pictures](art/looks/faces/README.md#who-they-are).*

**Creator direction.** "I'd like you to add 3 new faces for each race and gender, for a total of 8 options for each."

**Chosen for the prototype, not yet by the creator.**
- **Who the forty-two are, and their names.** For each body the three are a young one, one in the middle and an old one, or near it, and of forebears, builds and tempers the first five didn't have. Names are one word and none is used twice on a body.
- **They stand after the first five,** as 6, 7 and 8. Nobody who has a face gets another.
- **What they arrive with.** Each brings hair and colours of their own. The three Dwarves have a beard that isn't one of the first five's: Long, Side whiskers and Tight curls. The Great plait is still nobody's. Of the Frosk women, Prim has the pearls and Generous the curled horns, which nobody arrived with before.
- **No new crowns, coats, beards or hairstyles.** The faces were asked for, and everything there was goes on them.

**One choice behind the scenes.** Collars, helms, hoods and beards are still fitted to the first five faces of each body, and the new ones were looked at in them. One helm was eased by two millimetres at the cheeks. Fitted to all eight, every garment and every older face would have shifted by a hair, and all of it would have needed approving again.

## 2 January · Long beards on clothes

*After 0.125, looks only. [How a beard lies](art/looks/beards/README.md#how-it-hangs-together)*

**Creator direction.** "Make long beards lie whole on top of it," of the sun tabard, and that they "still lie well on a shirt, plate, mail and the painted cloak".

**Chosen for the prototype, not yet by the creator.**
- **A shape for each kind of garment,** worked out beforehand, and not one distance for all as hair has (`STANDS_OFF`). One distance would have stood off a shirt or sunk into the tabard, and a bent head needs another than a raised one.
- **A beard lies over a cloak's strap and brooch.** The strap used to cut across it. The painted outfit has no strap in front, so there was nothing to go by.
- **The Zo and the Halfling man got the same,** because their Long beards went in as well. The Human and the Elf didn't need it.

## 2 January · One button for a release

*After 0.124. [How a release is made](releasing.md)*

**Creator direction.** The iPhone version goes to `main`. "build an smooth update system for all platforms when we decide to pull a release". On a phone "activity and emotes window should move further left if it can. also need to have the chat window in the client".

**Chosen in building it,** open to change.
- **The phone is updated by Apple, and never by the game itself.** Apple forbids [downloaded code that changes what an app does](https://developer.apple.com/app-store/review/guidelines/) (2.5.2), and most of our updates do. In TestFlight a new build takes no review for your own team, so little would be won.
- **A button, and no tag.** A tag could be pushed by accident and had to match a number raised by hand.
- **Everything is built before anything is published,** except that the phone goes its own way at the end. Apple having a bad day shouldn't keep the others waiting.
- **Only the last number may differ.** The server also compares the lists of people and things, because those go over the wire as places in a list.
- **Apple is told that the encryption needs no papers.** At first nothing answered that for the creator. Then: "you have my permission to use your recommendation regarding the encryption question". [The reasons, and when it stops being true](releasing.md#what-apple-is-told-about-encryption).
- **Android goes the same way,** since the creator asked on the same day: "can we implement the same thing on google play and setup a test app there also?" Through Google's internal testing, for the same reasons as TestFlight. It is built on GitHub, and needs no Mac. [Google's part, once](releasing.md#google-play-once)
- **The key that signs for Google never goes into the repository,** and is made on the creator's Mac. GitHub gets a copy only if the button is to send by itself.

**Creator decision: only a release raises the version.** "I agree with the version numbers change." [What the numbers mean](releasing.md#what-the-numbers-mean). What is made in between takes none, and stands under "After 0.124" with a name. [AGENTS.md](../AGENTS.md) says so to everybody who works here.

## 2 January · A hand in the barley

*Version 0.124.0. Spoilers for Healers.*

**Creator direction.** "for that healer quest - how will that scale for multiple players? Only one player gets the rewards once a day? Maybe we can set a recurring random timer for someone getting hurt, and a player can only perform one NPC rescue per in game day (100min irl). We can add some random flavor npcs, maybe farmers in the north and south farms, random hunters, to help accomodate this and ensure that necessary NPCs don't end up getting hurt and impeding progress for others?"

**Why 0.122 didn't scale.** One person in the village was hurt, and well again for twelve minutes after the first Healer had been. Five Healers would have stood in line for Kest's knee. And while it was Kest's turn, Kest sat on the ground.

**Chosen for the prototype, not yet by the creator.**
- **The timer runs for Healers who are waiting.** Somebody who has had theirs today, whose ember is out or who is asleep or signed out doesn't count. Everybody else does, wherever in the world they are, so that a light may already be there when they come back to the village. With nobody waiting nobody falls: a field full of people lying there for no one would be a sad sight, and a cost.
- **More Healers, sooner.** One waits ninety seconds to eight minutes. Two wait half as long for the first, and so on. So everybody's own wait stays about the same however many they are.
- **Six at once at most.** That is how many lights can be told from each other, and ten people can fall, so there are always some about who are well.
- **They fall where nobody is looking,** near where they work, never twice running in the same place.
- **They really lie there,** now that nobody needs them for anything. That was the creator's first wish for the light: "It then leads you to the fallen person". So it is a raise and no longer a mend: short, and the same for a Healer of ten ranks as of five hundred.
- **Nobody is fallen so deep that a new Healer can't raise them.** Somebody who learned it yesterday can do this.
- **The light is theirs.** Everybody else who falls can go looking for help as a small light, so why not they.
- **One a day means one a day.** After it a Healer's hand passes over the next one. Otherwise the quickest would empty the fields for the rest. The log says so once: "You’ve brought somebody back today. The next light wants another Healer."
- **Two who raise somebody together have both had theirs,** and both learn. Whoever has had theirs doesn't help, and isn't paid.
- **Whoever gets there first raises them,** whether or not the light was leading somebody else. The other Healer is told, and has theirs still to do.
- **The neighbours come in the end.** After half a day of the world, or three minutes when no Healer is waiting any more, and never while a light is bringing somebody or anybody is looking.
- **The ways keep clear of whatever bites.** They are drawn once by a tool and kept, not looked for while playing. A Healer of ten ranks who never lifts a hand gets there by day and by night.

**Left for the creator.** Whether a Healer who has had theirs should be able to go on helping for nothing. I kept to the letter of it: one rescue a day.

## 2 January · Hair like hair

The creator wanted hair that looks like hair, the long styles first. [What was made](art/looks/hair/README.md#hair-by-hair)

- **More locks, not a new way of drawing hair.** Real strands, or shells of fur, would look finer still and cost far more on an M1 Air. Narrow locks laid over each other go through everything that is there: the guise, the hood, the swing, the ornaments.
- **The gloss is worked out, not painted.** A painted one stays where it is when the head turns, and that is what made the old hair look like a helmet.
- **Twice the triangles, knowingly.** Curls can't be had for less. Should a crowd turn out slow, the answer is a simpler piece for the play view, not poorer hair in the mirror.
- **Loose hair lies fully on armour, plaits only part of the way.** All the way, two plaits went in under a tabard. Part of the way, mail came through loose hair at the nape.
- **A townsperson may be 32,000 triangles,** not 30,000. Three are over the old limit: Seren, Rook and Ansel. Thinner hair on them was the other way.
- **No simpler hair at a distance yet.** Godot makes some by itself but never finds them good enough to use. That was so before as well.
- **The same numbers and names.** Nobody's traveller changes hairstyle.

## 2 January · Five more for each people

The creator: "add another five hairstyles per race". [What was made](art/looks/hair/README.md#five-more-for-each-people)

**How it was read, and not yet confirmed.** Five for each people and not for each body: its men and women choose from the same five. And each people its own five, rather than five that everybody gets.

**Implemented choices, open to change.**

- **They belong to somebody.** Dwarves clip their sides and ring their plaits with gold, Halflings do whatever curls will let them, the Alder never cut theirs short without leaving feathers, the Humans wear what stays out of the way at a plough or on a pier, and the Knott work round their bare crown.
- **The Knott crown stays bare in all five,** because nobody else has one.
- **The Frosk get crowns,** since they have no hair. Nothing that runs along the middle of the head: those fins were taken off on purpose on 24 December. The men have none until the creator says so.
- **Beards moved to the mirror's second page.** A Dwarf man now has sixteen hairstyles and the most beards, and the two no longer fit together. Smaller pictures were the other way, and at 43 dots one can't tell them apart.
- **A version and a protocol number of its own.** Nothing breaks without them, but an older server would take a new style off again without saying so.
- **Nothing was made heavier to fit this in.** Each piece is held to 9,000 triangles and a townsperson to 32,000, as before.
- **The repository pays for it:** 21 MB of files, on top of 62. That is the real cost of more hair, and a reason to be choosy next time.

## 2 January · Heard anything?

*Version 0.122.0. Spoilers. [The review](review-0.120-hundred-hours.md) says why.*

**Creator direction.** "build everything you identified". And then, of the slate in the Copper Kettle on which people could have chalked up where they would be: "yeah nix the slate thing. neat idea but most mmo players coordinate elsewhere". It was begun, and taken out again before anybody saw it.

**Chosen for the prototype, not yet by the creator.**

*Somebody is hurt* (replaced in [0.124](#2-january--a-hand-in-the-barley))
- **Two a day, not one.** One in Pebblewick, where Sella sends you, and one further off for whoever is out there. Everybody has their turn before anybody has a second.
- **A hundred Health, and two fifths of it left.** At 10 ranks that takes a Healer some 100 seconds and one rest, at 50 about 18 seconds. They were worse off at first, and a new Healer had to sit down twice.
- **One lesson's worth a day for each Healer,** whoever it was and however many. The amulet doesn't multiply it, as with Corrie. A day of the world is an hour and forty minutes.
- **It goes again** about twelve minutes after somebody has been mended, so that the first Healer of the day doesn't take it from the others.
- **They never get worse and never die.** Nobody has to hurry.

*The small light (spoilers for Healers)*

**Creator direction,** the same day: "would it be possible for an interactive npc wisp to appear in town. Looks the same as any other wisp wandering around, but you can tell it's an NPC quest one because you can press E to interact with it. Only healers with an ember can interact, it doesn't want help from anyone else. Once you interact, you get an option to choose to follow it or to leave it be. It then leads you to the fallen person." And: "make sure it doesn't get too far ahead of you [...] it should stop and wait within visible range if it gets too far ahead, and come back to you if you go the wrong way".

Chosen for the prototype:
- **It leads to whoever is hurt in Pebblewick.** They sit on the ground and can still be talked to. Somebody who really lay there fallen could neither teach nor sell until a Healer came, and on some evenings none would. Whether it should fetch Healers to somebody fallen outside the village instead is the creator's to say.
- **Five and a half metres ahead,** less round a corner, and never more than six, even when somebody runs the other way. That is on the screen in every direction with the view as close as it goes.
- **One light, one Healer at a time.** Another Healer sees it busy. Sella's word is still there for them.
- **An ember that has gone out doesn't count.** It wants somebody who can help now.
- **No arrow and no mark.** The key items say who is hurt once one has followed it, as when Sella has told.

*Heard anything?*
- **Six who keep a house:** Orris, Mab, Marra, Dov, Oswin and Nance. One new thing a day from each.
- **Never about somewhere that would kill you,** and the nearest to what you are able for comes first. Never about a place you have been to or somebody you have met.
- **Nothing for going there,** but a line in the log that says whom you had it from. Three are kept under K.

*What Corrie asks*
- **The floors come after the first job,** and looking is enough. Somebody can sneak in and out. Floors seen before count.
- **The Queen is spoken of only after the fourth floor,** and then with the advice to bring five friends. Nobody is asked to go.
- **Three lessons' worth for everybody who took part,** not for the last blow, whether or not they have told of the floors. Whoever was there before this version, with at least two others, is thanked as well: the server had written it down for [friends who sleep](#29-december--fast-asleep). Of fewer than three there is no record.

*The small things*
- **A fish pays nothing but thanks.** Nib pays for fish. This is for somebody.
- **Linnet speaks before she sells,** so the sword takes two presses there. Nobody at the fort does: it costs less than half as much.
- **Tarn asks once.** Whether you have seen the purse is remembered only from this version on.

**Left for the creator.** How much a Healer alone should learn in a day. Oswin's list, maps from your own walks, things to carry and a night at the fort are still only [ideas](review-0.118-goals.md#what-else-best-first).

## 2 January · Hooked in the ring

*Version 0.121.0. [How fishing plays, and what was measured](crafting/fishing.md)*

**Creator direction.** "One problem with fishing is that once you hook a fish, your cursor is usually outside of the center of your character. It's a quick thing to fix but feels off. What if instead of pushing E to hook a fish, you had to put your cursor on top of your character, inside of a ring or something that would fill over a second or so that "hooks" the fish and then starts the mini game with your cursor in the correct position."

"I'd also like to add more random directions to make it just marginally more challenging. Instead of hovering your cursor just left or right - how about an 8 way direction minigame - up, down, left, right, and diagonal, with the direction being random until the fish is caught?"

**Chosen for the prototype, not yet by the creator.**
- **0.9 seconds to fill,** and it runs back when you slip out. So a slip costs a moment and not the fish, which waits for as long as you are in the ring.
- **Random, but never the same way twice running.** The cursor would be there already, and the second pull would answer itself.
- **Half a second more for each pull.** This is what keeps it "marginally". Without it the slow simulated player went from losing one fish in sixteen to one in three.
- **The right way is wide:** 32 degrees to each side, so a cursor between two arrows is right for both.
- **An answer is held for a fifth of a second.** Without that, stirring in circles caught everything.
- **A click doesn't end it.** With the cursor moving all round, a stray click is likely, and it used to walk you off and lose the fish. Esc is the way out.
- **A cursor left on yourself hooks by itself.** It could be made to ask for more, by wanting the cursor to come in from outside. That would bring the quick thing to fix back.
- **Nothing was done to what fish fetch,** though each takes longer now.

**Left for the creator:** whether the ring is the right length, whether resting in it is welcome, and whether Old Arrears should be as hard as it is for somebody slow: it is landed about half the time, where it was 8 in 10.

## 2 January · The Dwarf man's shoulders

*After 0.125, without a new version. [What was wrong](clothing.md#the-dwarf-mans-shoulders-and-his-chin).*

**Creator direction.** "show me a comparison of the shoulders how they're painted and with the bug. 5cm is a lot", and then "Lower his shoulders".

**Chosen for the prototype, not yet by the creator.**
- **Down to where his chin says, and no further.** That leaves 2 cm to the painting. Pushing him there by hand would be a number nobody could explain later.
- **What he wears shows in the opening of a cloak.** With a neck there is room for it. On everybody else a shirt ends under the cloak's collar, because there it came out in shreds. The same could be tried on them.
- **A beard swings in as a whole.** Bent to the chest lock by lock it would lie closer, and a plait would be a rope no more.
- **His loose hair lies over a cloak,** where most people's goes in under the collar: his back is too broad for that.

## 2 January · A school by the pier

*Version 0.125.0. [What is there](project-status.md#0125--a-school-by-the-pier--2-january). What it is hinting at is in [lore](lore.md#the-children-at-the-school), which is spoilers.*

**Creator direction.** "let's build a school house, between pebblewick and the pier. There's only a few students, using the same size model as Chum's brother. However, the school house has a couple teachers inside who give tips for new players." And "use this to create a book/document reading screen", with several books: how the islands are tied to the celestial bodies and what that does to learning; "an overview of character progression", with the triangle, that "should read like an objective scientific manual and not lean into the supernatural"; and one that tells the origin story with "a stark warning about debts owed to the celestial bodies". "Add a couple images to each book." Then, that a handful of the children come from Fort Rostock, and that they need somewhere to live.

**This changes one older decision.** Children were to be [exceedingly rare](#24-december--earth-sun-and-moon). There are six more now, and all of them are here.

**Chosen for the prototype, not yet by the creator.**
- **The books open over the world and the world goes on.** Nothing is sent or saved, so reading can't be abused and can't go wrong online. Walking off, being hurt or being hunted puts the book down.
- **Two pages at a time,** set by hand and measured by a test, in place of a long text to scroll through. It reads as a book, and a page that is too long is found before anybody sees it.
- **The manual describes forgetting, and the game doesn't do it yet.** [Trainers that pull](lore.md#trainers-that-pull) is decided and not built: today no lesson is ever lost. The manual says what was asked for and is true of what is planned. ([Built the same day](#2-january--you-cant-be-both).)
- **Earth is "he" in the books,** as everywhere else a player has read of him. An early draft of the story had "she".
- **Comfrey and Bolt.** They were Bettony and Gorse until they met [the farmers](#2-january--a-hand-in-the-barley), who have a Bettany and a Gorse of their own. She teaches the first day and marks everything out of ten. He is a Knott of past seventy and teaches running away. Between them they say what the first hour asks for, with the keys.
- **Somebody is always there to ask.** Comfrey never leaves the school, at any hour. Bolt sits up in the bunkhouse at night.
- **The children all have Tibb's face,** in other hair, skin and eyes, because that is the one child's head there is. From the usual distance it doesn't show. Close up it does. ([Three faces now](#2-january--two-new-child-faces).)
- **They don't come to harm and can't be given to.** Nothing hunts there.
- **A font.** The books are set in Alegreya, under the Open Font License. The project takes only [CC0 and CC BY](#third-party-assets-cc0-or-cc-by-only). That licence allows everything the rule is there for, and asks for nothing but that the font itself stays under it. Still an exception. **The creator allowed it** on 2 January, asked whether it may be used in something that is sold: it may, and every copy has to have the licence's text with it. "Keep the font and add the license." The downloads had only a link to it until then.

**Left for the creator.** Nothing any more: forgetting [is built](#2-january--you-cant-be-both), and the children have [faces](#2-january--two-new-child-faces).

## 2 January · What people say of the four

*After 0.125. Words only. Spoilers. [Who says what, and what is still to come](lore.md#the-children-at-the-school)*

**Creator direction.** "love your ideas above. Maybe flavor dialog in Pebblewick about people saying how sad they are for the orphans. Long term, I think we find a keepsake from one of the children's parents and return it as a hidden quest."

- **Pebblewick is sorry and has the wrong end of it.** They know that the four are orphans and came from the fort. Each has tried to be kind and got it back, with a thank-you. So they're funny and sad in one, and the reader has a question that nobody in the village can answer.
- **The fort has the other half,** and says it in pencil. Two of the five ideas are built, the two that are only words: Oswin's list and Brin at the gate. The parcel, the tune and the Requited who asks after them come later.
- **One line each, among the five or six that somebody has,** and four short talks to overhear. Every greeting about the orphans would be too much of a good thing.
- **Sella has the question,** *Whose are the orphans?*, because everybody new speaks to her. Her answer points to the fort and no further.
- **The keepsake is written down and not begun.** [What it might be](lore.md#the-keepsake).
- **No new protocol.** What residents say is chosen where a traveler's record is kept.

**Left for the creator.** Whether everybody finds the keepsake for themselves, or it happens once for the whole world.

## 2 January · What fades when you turn

**Creator decision.** Whoever trains toward another side forgets by distance: everything on the far side fades a little, and the furthest fastest. Asked between that and the furthest skills first: "Spread by distance". This changes one line of [trainers that pull](lore.md#trainers-that-pull).

**Why it was asked.** Furthest first would have left a Healer who turned with Reach, Surge and Circle and no Mending.

## 2 January · You can't be both

*After 0.125. [The rule and the sums](lore.md#as-built) · [What was measured](teachers.md#three-embers-or-two-fighters-and-a-healer)*

**Creator direction.** "no solo - let's build this for production. I trust you to look at the numbers and build a first version with deep consideration of player exploits and abuses. My main ask is that we don't encourage every single fighter to carry their own ember. It should be nearly useless without being heavily aimed at being a healer. Similarly, healers should struggle to become good at fighting. Lastly, we need to somehow make it clear to the players that what they are training is going to pull from their other experience. Maybe highlighting that skill inside the ledge with a warning or something?"

**And then:** "we also need to consider a healer with a fighter, lucid, and vice versa. I feel like that's going to be the most common solo style. Much more so then being purely solo." So that is [measured as well](teachers.md#with-a-friends-lucid): with a friend of the other side each does at least about twice as well as with one of their own, and nobody in between does as well in the same place.

**This changes an older decision.** A mix was to heal [about half as well](lore.md#the-creators-direction) as a healer. Now somebody half and half has an ember at a little under a quarter, which raises nobody. Somebody at two thirds has one at six tenths.

**And what some Fighters have today.** A Fighter with an ember and Mab's lessons had up to 57%. The same ember gives a glimmer now, unless most of what they know is healing. They lose no lessons, and healing is open to them. But an ember that mended a little yesterday mends next to nothing after this.

**Chosen, not yet by the creator.**
- **Nobody who learns at home notices anything.** Fighters fight and Healers heal exactly as before, to the last number. Only Mab's lessons weigh differently on an ember: a Healer with a few of Keeping watch is a little brighter than before, one with more of them than of healing a little dimmer.
- **What everybody may learn never pulls and never fades,** Endurance included. On paper Houndlore was to cost a Healer something. Then a Healer would have lost their Houndlore for training Mending, at home.
- **The gifts go by what you have learned, and no longer by the word.** Quick Spirit, cheap care for oneself and deep raises are a healer's, the surer hand, quicker Balance and cheaper swings a fighter's. Otherwise a Fighter who turned would have kept theirs, and been better at both.
- **A Fighter's lessons count for a fifth to somebody who is no fighter.** The bots found this one. First ranks give the most, so a Healer with three in ten of their ranks in fighting brought home 5,900 an hour from the sows, and a Fighter with all of theirs 6,100. Now it is 700. Nobody who learns at home feels it.
- **The word still counts for six ranks,** so that one lesson turns nobody round, and somebody new is what they said.
- **An ember that is only a glow does nothing else either:** it lights nobody's, keeps nothing off in the Blackspruce, and no fallen farmer waits for it. Each of those would have been a reason for every Fighter to carry one.
- **A Fighter without an ember is sent away by the Healers' teachers.** They would have forgotten how to fight for something they can't use.
- **Ena and Tovin tell a Fighter to their face** what it costs, and then ask. So do the four on the other side. One lesson later they just teach: the ledger says it from there.

**Ways round it that were looked for, and closed**

| Somebody might | So |
| --- | --- |
| go to and fro, and get cheap ranks for dear ones each time | what was forgotten pays only what it once cost. All of it adds up to what was earned, or the save isn't opened |
| stop a lesson just before it costs them | it costs nothing until it is done, and then it is all one step |
| forget first and go to Ommet after, with little left to take a share of | he takes his share of what is kept as well |
| put Mending beside Force in the ledger and let the amulet take turns | it never begins by itself what would cost something |
| take a lesson in one and keep the other's gifts | both go by the same share, and together they are never much |
| take only the first few ranks from every Fighters' teacher, which give the most | they count for a fifth until most of what somebody knows is fighting |
| live on Mab's lessons, which cost nothing | they make a glow and nobody's Spirit hurry |
| be brought along by a friend every night, and wake up having forgotten something | what is learned asleep for such a lesson waits until they are awake |
| ask the server for the lesson without hearing the warning | the server asks, and only takes the answer that comes straight after |

**Left for the creator.** [Whether Mab should go on teaching Healers to fight for nothing](teachers.md#keeping-watch-and-a-healer-alone). Whether a quarter at half and half is right. Whether Fighters who took Mab's lessons for their ember should get those back. Whether the teachers should say it in other words. And whether the outermost, Brunna and Oda, should take only those who already stand near them.

## 2 January · Two new child faces

*After 0.125. Looks only. [Who has which, and how they are made](art/looks/npcs/README.md#the-school)*

**Creator direction.** "Two new child faces", when asked whether those or the keepsake should come next. All seven children had Tibb's.

**Chosen for the prototype, not yet by the creator.**
- **Other bones, not Tibb reshaped.** One head pulled about gives [brothers and sisters](looks.md), and the creator was disappointed by that once. These two are built from the start as he was: a girl of about eleven and a small one of about seven.
- **Three faces for seven children, and not seven.** Hair, skin, eyes and height do the rest. No more than three share one, and `tests/school.gd` keeps it so.
- **Who has which.** Ilse and Mina have the girl's. Fitch and Osbert have the small round one. Dot and Hew keep Tibb's. So among the four from the fort only the two girls are alike.
- **No AI picture and no photograph.** They come from the free anatomy every new head began with, and the project's own tools.

## 2 January · Books left lying about

*After 0.125. Spoilers. [Where each lies, and why](lore.md#the-seventeen-books) · [How it works](technical-architecture.md#after-0125--books-left-lying-about)*

**Creator direction.** "Let's figure out where these books might be hidden in the world. A few for sure in the Fallow [...]. A few in Fort Rostock, a few elsewhere. Lets be creative." Then, before it went to `main`: "we need a way to track with a flag which books each player has read. The player doesn't need to know which books they've read, they need to keep that information on their own. However, progressing the scholar questline will require finding reading all of these 17 books."

**Chosen, not yet by the creator.**
- **Read means to the last page.** Opening one and walking off doesn't count. Nobody can tell whether somebody really read it, and a few seconds to a page would only be found out and resented.
- **The player gets no sign at all.** Not even a word in the log when one counts, because then they would know that something does.
- **It counts from wherever they stand with it,** as often as they like, and never again after the first time.
- **The three at the school are kept as well, and don't count.** They are for beginners and lie in plain sight.
- **Each book is in one place,** the same for everybody. So friends can tell each other where. That is the kind of talk the world is for, but it also means that one list will do for everyone ([an open question](class-web-progression.md)).
- **Nobody mentions them.** A hint or two from Comfrey or Moll would be easy. It is left for the creator, since they are meant to be found.
