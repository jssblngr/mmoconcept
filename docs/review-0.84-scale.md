# Can this become an MMO? Back-end review at 0.84

Requested by the creator on 25 December 2026: player limits, servers, costs, whether to rewrite everything and whether to leave Godot. Nothing in the game changed. Every recommendation here is a **proposal** until you accept it.

**How to read this.** **Measured** means I ran it for this review on a cloud computer with four 2.1 GHz Xeon cores, Godot 4.7.2, using the editor build on a copy of the project. **Read** means I saw it in the code. **Estimate** is arithmetic on top of those. Prices are from 25 December 2026, without tax.

## The decisions

| Question | Answer |
| --- | --- |
| Rewrite the whole architecture? | **No.** Keep the game and its rules. Split the server into several copies of itself, one for each region, around one shared record of who owns what. |
| Leave Godot? | **No,** neither for the game nor for the server. |
| How many players? | **Design for 1,000 at once in one world.** One server holds about 100 today on a slow core, and an estimated 150 to 200 on a fast one. |
| How does it grow past one server? | **Regions of one world, and a waiting line.** Never copies of the world. |
| What does it cost? | About **€6 a month** for friends, **€99** for a few hundred at once, **€259** for 1,000 at once. |
| Where does the data live? | **Move from files to a SQLite database** before strangers play or anybody can trade. |
| What first? | **Fix five faults** that don't hurt with 5 players and would stop the world with 1,000 accounts. |

1,000 is far above your own [vision](vision.md) of 20 to 100. It is still a sensible ceiling: large enough for a real success, and reachable without starting again.

## What you have

It's in better shape than most hobby MMOs. The server decides everything, traffic is encrypted, and network and saving already run beside the world. The rules don't depend on Godot's scenes, and that is what makes regions possible.

| Test (measured) | Result |
| --- | --- |
| 100 people, real encrypted clients | 59.5 of 60 steps a second: full speed |
| 140 people | 50 of 60: slightly slow. The exported server did [59 of 60](playtesting.md#room-for-many-hundreds) in 0.79 |
| 300 people in one world, no network | 41 ms a step, where 16.7 is all there is |
| Four worlds of 100 side by side, no network | 14 to 15 ms each: **400 people at full speed on the same computer** |

The last two rows decide the architecture. One world can only use one core, so more cores don't help it. More worlds do.

A developer at CipSoft, who make *Tibia*, [reported](https://forum.godotengine.org/t/our-experience-building-an-mmo-tech-demo-with-godot-4-4-1-net-c/134348) that Godot's standard networking disconnected everybody at 80 to 100 clients. Yours is already past that, because 0.79 replaced that part with [doors](multiplayer.md#doors).

## Should it be rewritten?

**No, because the rules exist once and both sides use them.** The world's rules are about 24,100 lines, and solo play loads every one of those files. Only about 1,800 lines belong to the server alone. A server in another language would mean writing the rules a second time and keeping both the same for ever, or giving up solo play. About 40,800 lines of tests would stop guarding the server.

**What a faster language would buy.** I wrote the same toy world (walkers pushing past each other, creatures chasing) three times:

| Walkers and creatures, each | GDScript | Go | C++ |
| ---: | ---: | ---: | ---: |
| 100 | 0.58 ms | 0.15 ms | 0.05 ms |
| 1,000 | 14.3 ms | 1.7 ms | 1.1 ms |
| 3,000 | 96.6 ms | 5.4 ms | 3.4 ms |

So 4 to 28 times faster. That is real, but it is a toy and not your game. It matters only if many hundreds must stand in *one place*. For that, move the busiest few functions into a native Godot module that solo play and the server both load. Keep that in reserve.

| Alternative | Why not |
| --- | --- |
| **Unity or Unreal** | Replaces about 44,700 lines of working game and its look. It doesn't make a server hold more. |
| **A new server in Go, Rust or C#** | Writes every rule twice, as above. |
| **SpacetimeDB** | Also a full rewrite of the rules. Its makers [say](https://bitcraftonline.com/news/spacetimedb-and-bitcraft) it doesn't solve one endless world, and split their own MMO by area. |
| **Nakama, PlayFab, Photon** | They sell accounts, matchmaking and relays. You have accounts, and your hard part is the world itself. |

**What would change my mind:** you give up solo play, you want 500 people in one battle, or the crossing experiment below fails.

## The shape to build

```mermaid
flowchart LR
  P[Players] --> G[Gate<br/>sign-in, waiting line,<br/>who is where, friends]
  P --> A[Region: Pebblewick]
  P --> B[Region: Fort Rostock]
  P --> C[Region: the hive]
  A & B & C <--> L[(Ledger<br/>accounts and travellers<br/>SQLite)]
  G <--> L
```

- **A region** is today's server with part of the land, on a core of its own. It never writes a traveller to disk itself.
- **The ledger** is the only program that writes. It records which region holds each traveller. A crossing changes the owner in one step, so nobody is ever in two places or none.
- **The gate** signs people in, runs the waiting line and carries what reaches across regions: names, friends, sharing and news of falls.
- **Everything stays in GDScript** and can still run on one computer. That keeps one language and one set of tests.

*Albion Online* shipped this shape. Its CTO [described](https://davidsalz.de/) zones of about 1 km² with one thread each, "more than 300 players" in one, and players connecting to a different server as they move (2016).

**What is hard about it:** Barrow's coach drives through what would be two regions, sharing pays somebody who may be in another one, creatures chase across borders, and things set down belong to one region. Put borders only where there is already a doorway: the hive, Chum's Toll, the crossing.

## Player limits

| Limit | Now | Proposed |
| --- | --- | --- |
| `max_players`, one server | 24 by default, 1,000 at most | 100 on a dedicated core, once a Mac has shown a crowd |
| One region where people hunt, fast core | – | 150 to 200 *(estimate)* |
| The town's region, fast core | – | 300 *(estimate)* |
| One world | – | 1,000, then a waiting line |
| Second world | – | Only for another continent, never because the first is full |

- **The town is the tightest spot.** The repo's test crowd keeps three in ten in Pebblewick. With 1,000 online that is 300 in one region. A crowd in town costs less than people hunting: the repo's 0.79 test held 200 in one crowd at 57 of 60 on this slow core. So 300 should just fit on a fast one. Past that you need a second real town, or the native module.
- **The land is large enough.** 25 km² can be walked, with about 5,500 creatures that bite.
- **Don't open extra worlds in a good week.** *Project Gorgon* reportedly peaked near [4,100 on Steam](https://massivelyop.com/2026/02/23/project-gorgon-blasts-past-4000-concurrent-players-opens-a-fifth-server-revamps-spawn-density/) in February with five servers, and by September had [merged four of them](https://massivelyop.com/2026/09/04/project-gorgon-voltrons-a-few-servers-together-into-one-while-giving-extra-temporary-character-slots/) because groups were hard to find. *I saw these in search results and couldn't open the pages.*
- **For scale:** *Old School RuneScape* allows [2,000 on a world](https://oldschool.runescape.wiki/w/Update:More_Worlds,_More_Power:_The_Road_To_Greater_Capacity) and steps it every 0.6 seconds. Yours steps 36 times as often. Halving your rate would hold about 1.5 times as many *(estimate)*, but it touches how movement feels, so I'd leave it alone.

## What it costs

| At once | Server | A month | Setup |
| --- | --- | ---: | ---: |
| Friends, up to about 25 | [Hetzner CX23](https://webhosting.today/2026/06/18/hetzners-price-increases-reached-209-the-30-headline-applied-to-a-different-tier/), shared cores | about €6 | – |
| Up to about 500, in regions | [Hetzner AX42](https://www.hetzner.com/_resources/app/data/app/live_data_finder.md), 8 cores | €99 | €49 |
| Up to about 1,200, in regions | [Hetzner AX102](https://www.hetzner.com/_resources/app/data/app/live_data_finder.md), 16 fast cores | €259 | €129 |
| The same, in North America | [OVH Game-2](https://us.ovhcloud.com/bare-metal/game/), 16 fast cores, protection against attacks on game servers included | $401 | $401 |

- **The player numbers are estimates.** I measured 1.25 slow cores for every 100 people, and assume a Ryzen core does 1.5 to 2 times the work. Nobody has run your server on one.
- **Hetzner's dedicated servers are in Germany and Finland only.** If most players are in North America, pay for OVH or accept the delay.
- **Rent a whole server, not cloud cores.** After Hetzner's June rise, four dedicated cloud cores cost €86, nearly the price of the AX42.
- **Avoid AWS and its like.** They charge for what you send, about [$0.09 a GB](https://www.digitalocean.com/resources/articles/aws-egress-costs). With 1,000 at the busiest hour that is roughly $750 a month spread about, and over $2,000 if people crowd together *(estimate: 8 to 25 kB a second each, 400 online on average)*. Hetzner's dedicated servers and OVH's game servers don't meter it.
- **Add about €10 a month** for a small test server and backups kept elsewhere *(estimate)*.

Hosting isn't what makes an MMO expensive. Support, moderation and new things to do are.

## What breaks first

Harmless with a few friends. In order of how soon they bite:

| | Fault | Evidence | Fix |
| --- | --- | --- | --- |
| 1 | **A backup stops the world.** It runs on the same thread every 6 hours, and checking it gets slower with the square of the number of accounts. | Measured: 0.06 s with 100 accounts, **4 s with 1,000, 102 s with 5,000** | Run it beside the world. With SQLite, 21,000 travellers took 0.07 s |
| 2 | **While the world stands still for over 20 s, the admin tool takes it for stopped.** It then changes the files directly, and the server closes without saving. | Read: [vault.gd](../game/server/vault.gd) `LOCK_STALE`, [tool.gd](../game/server/tool.gd) | Refresh the lock from a thread of its own |
| 3 | **Everybody is sent every name whenever anybody arrives, leaves or gets a notice.** | Measured: 14 ms with 200 online, **88 ms with 500, 382 ms with 1,000** | Send only who came or went |
| 4 | **Getting back in is capped at 120 a minute for the whole server,** quiet reconnects included. After a restart everybody needs their password again. 1,000 people need over 8 minutes, and about 15 hostile addresses can use up the whole allowance. | Read: [host.gd](../game/server/host.gd) `rate_ok`, `tokens` | Keep the tokens on disk. Don't count reconnects as sign-ins |
| 5 | **A power cut can lose saves the server believes are safe,** because nothing makes the disk finish writing. | Measured: the file calls it uses never ask for it | SQLite can, and still managed 8,000 saves a second here |

**Before strangers come in,** also missing: exchanges that save both travellers in one step (a crash between two saves can lose or double an item), any way to mute or report somebody, recovering a password without asking you, updates that reach players by themselves (client and server must match exactly), and tests that run on every push. Selling through Steam would cover sign-in and updates.

## The order

Each step is useful even if the next never happens.

| Step | What | Start it when |
| --- | --- | --- |
| **1. The faults** | The table above, and the test suites on every push | Now |
| **2. A fast core and a waiting line** | Rent one for a month, run `sh tools/throng.sh`, set the limits from what it shows | Before inviting more than about 50 |
| **3. The ledger** | SQLite behind [vault.gd](../game/server/vault.gd), which was kept as the only way to storage for this. Exchanges in one step. Places saved every few seconds and not four times a second | Before trade or an open sign-up |
| **4. The crossing experiment** | The hive on a second server. One traveller in and out. Kill either server at any moment | After 3 |
| **5. Regions** | Pebblewick, the west, Fort Rostock, the hive | When 100 at once is a normal evening |
| **6. A native module** | The busiest functions only | If one *place* must hold more than about 300 |

Step 4 has worked if the pause is under a second and exactly one server ever holds the traveller, with everything they carried. If it can't be made to, stop and look at this review again.

**I'd do 1 to 4 and then stop until players arrive.** You said there may never be more than five. Steps 1 to 3 make the world safer for five as well, and step 4 proves the rest is possible without paying for it.

## For you to decide

1. **Is 1,000 in one world the goal?** If 100 is enough, stop after step 3.
2. **Where are your players?** It decides Germany or North America, and about $100 a month.
3. **May there be a short pause at the hive, the toll and the crossing?** Regions need it.

## Not checked

- Any computer faster than this one, and the internet between players and server.
- The exported server. I used the editor build, which is slower.
- Whether the free [SQLite add-on for Godot](https://github.com/2shady4u/godot-sqlite) runs with 4.7.2. Its listing names Godot 4.5. My SQLite timings are from outside Godot.
- How well Hetzner's protection handles attacks on a game's UDP port.
- How many creatures suit each strength of player. Room to stand isn't the same as enough to do.
