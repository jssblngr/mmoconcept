# Can this become an MMO? Back-end review at 0.84

Requested by the creator on 25 December 2026: player limits, servers, costs, whether to rewrite everything and whether to leave Godot. Nothing in the game changed. Every recommendation here is a **proposal** until you accept it.

**Changed the same day, after the creator's questions.** The first version told you to keep native code in reserve. That was wrong for big battles: I had only measured crowds that were mostly not fighting. New here: [a giant and an invasion](#a-giant-or-an-invasion), [everybody in one place](#when-everybody-is-in-one-place), [how many the game itself can feed](#how-many-the-game-itself-can-feed) and prices for the United States. Regions and short pauses between them are now [decided](decisions.md#if-more-come-than-one-server-holds).

**How to read this.** **Measured** means I ran it for this review on a cloud computer with four 2.1 GHz Xeon cores, Godot 4.7.2, using the editor build on a copy of the project. **Read** means I saw it in the code. **Estimate** is arithmetic on top of those. Prices are from 25 December 2026, without tax.

## The decisions

| Question | Answer |
| --- | --- |
| Rewrite the whole architecture? | **No.** Keep the game and its rules. Split the server into several copies of itself, one for each region, around one shared record of who owns what. |
| Leave Godot? | **No,** neither for the game nor for the server. |
| How many players? | **The server: up to 1,000 at once in one world,** in regions. One server holds about 100 today on a slow core, and an estimated 150 to 200 on a fast one. **The game: about 200 at once** with today's land and creatures, and only 25 to 70 in the newcomers' fields. |
| How does it grow past one server? | **Regions of one world** (creator's decision, 25 December), and a waiting line (proposal). |
| 100 to 200 people against a giant or a horde? | **A giant nearly works, and since 0.88.0 so do 100 hounds.** A horde of 300 runs at two thirds speed for 100 people and at two fifths for 200, [with the first native code](#a-giant-or-an-invasion). |
| What does it cost in the US? | About **$51 a month** to begin, **$260 to $400** for a whole fast server. |
| Where does the data live? | **Move from files to a SQLite database** before strangers play or anybody can trade. |
| What first? | **Five faults,** which don't hurt with 5 players and would have stopped the world with 1,000 accounts. [Fixed in 0.87.0](#what-breaks-first). |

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

**What a faster language would buy: a great deal, and it doesn't take a rewrite.** Godot can load a piece of native code (C++ or Rust) and call it from the same scripts. I tried that on the real game: the loop in `move_creature` that keeps creatures from standing inside each other, in an invasion of 300 hounds against 100 people.

| That loop (measured) | It alone | The whole step |
| --- | ---: | ---: |
| As it is | 25.2 ms | 58.6 ms |
| Same language, looking only at close neighbours | 6.6 ms | 39.4 ms |
| Native, in Rust, inside Godot 4.7.2 | **0.9 ms** | 32.7 ms |

- **28 times faster is real,** the same as in the toy comparison I first showed (4 to 28 times). In a smaller fight I ran the plain and the native loop side by side: the same answer every time.
- **The whole step only became 1.8 times faster,** because everything else still ran at the old speed. The gain grows with each part that moves.
- **So the choice was never "Godot or C++".** It is which rules to move into native code, and when.

| Alternative | Why not |
| --- | --- |
| **Unity or Unreal** | Replaces about 44,700 lines of working game and its look. It doesn't make a server hold more. |
| **A new server in Go, Rust or C#** | Writes every rule twice, as above. |
| **SpacetimeDB** | Also a full rewrite of the rules. Its makers [say](https://bitcraftonline.com/news/spacetimedb-and-bitcraft) it doesn't solve one endless world, and split their own MMO by area. |
| **Nakama, PlayFab, Photon** | They sell accounts, matchmaking and relays. You have accounts, and your hard part is the world itself. |

**What would change my mind:** you give up solo play, or the crossing experiment below fails.

## A giant, or an invasion

Bots in the real server code, all in one place, on this slow computer. A step may take 16.7 ms. **Past that nobody is cut off, but the world runs in slow motion.**

| Battle (measured) | A step | What players would see |
| --- | ---: | --- |
| 100 people, one elder mossback | 8.3 ms | Full speed |
| 200 people, one elder mossback | 17.9 ms | Just under full speed |
| 100 people, 100 hounds | 24.9 ms | Two thirds speed |
| 100 people, 300 hounds | 59 to 65 ms | About a quarter speed |
| **200 people, 300 hounds** | **85 to 87 ms** | **A fifth of full speed** |
| The same, with only the loop above in native code | 59 ms | Between a quarter and a third |

**Since then, in 0.88.0:** the first sums are in native code, and nothing about the fights has changed.

| Battle (measured, on the same core) | 0.87 | 0.88 with the native part | Speed |
| --- | ---: | ---: | --- |
| 100 people, one elder mossback | 8 ms | 8 ms | Full |
| 200 people, one elder mossback | 17 ms | 17 to 18 ms | Just under full |
| 100 people, 100 hounds | 25 to 28 ms | **14 to 15 ms** | **Full** |
| 100 people, 300 hounds | 68 to 71 ms | **24 ms** | **Two thirds** |
| 200 people, 300 hounds | 91 to 93 ms | **41 to 44 ms** | **Two fifths** |

On a core 1.5 to 2 times as fast, 100 against 300 would fit and 200 against 300 would nearly *(estimate)*. The points below were written before it.

- **A faster computer alone won't do it.** At 1.5 to 2 times this core, 200 against 300 still takes 43 to 57 ms *(estimate)*.
- **Most of the step would have to move:** how creatures choose and walk, how people walk round each other, and what each is told. I estimate 15 to 20 ms here and about 10 on a fast core. That is weeks of work, not days.
- **Start with sums that have one right answer,** like the loop above. The script version stays, a test holds the two equal, and only the server loads the native one. Solo play and F5 on a Mac need no new file. Creatures' choices come second, because those would then exist only in native code and every platform would need its own build.
- **The giant has a problem no language solves: room.** Only 16 people could reach the elder mossback, with 100 there and with 200. People are solid and take 0.78 m each. For 100 to strike at once, a creature must be about 25 m across. Otherwise give it several places to strike, work for bows and healers, and smaller creatures to hold off.
- **Whether a player's computer can draw it** could be the tighter limit. At first it couldn't at all: the picture fell apart, [until 0.88.1](playtesting.md#0881--a-battle-to-stand-in). Now **Battle Kettlewick.command** measures it. The creator's M1 Air draws 100 against 100 at [27 frames a second](playtesting.md#everybody-posed-once-a-picture).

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

## When everybody is in one place

Regions don't help with this. A crowd in one square is in one region. In the order I'd use them:

1. **Pebblewick and its fields get a core to themselves,** the fastest there is.
2. **The ship is the waiting line.** Newcomers already sail on their own computer and take no place in the world until they land. When the fields are full, the crossing lasts a little longer, and people come ashore a few at a time.
3. **Creatures near town come back faster when more people hunt them,** and there are more of them. See the next part: the fields fill up long before the server does.
4. **The native module,** if the town still runs slow.
5. **Last, and only for a launch: a second copy of the newcomers' fields for some weeks,** never of the world. *World of Warcraft Classic* [did this for its launch and removed it](https://blizzardwatch.com/2019/10/08/wow-classic-gradually-cutting-layers/) *(seen in search results)*. It goes against one world, so it is the creator's call.

**Landing newcomers at the other settlements won't work yet.** What lives round Tamarak, Cedarhearth and Fort Rostock is far too strong for them, and [32 of 32](hunting.md) fresh travellers died on the way there.

## How many the game itself can feed

*An estimate from real data:* every den, how soon its creatures come back, what they teach, which of them a bot can beat, and how fast [ranks come with hours](economy.md#ranks-over-years-of-play). "Comfortable" means that no more than one creature in three is lying dead when you arrive. The land counted is up to 1,500 m from Pebblewick, 1,050 m round each other settlement, and the hive.

| When (at 5 hours a week) | Ranks | Creatures that suit them | Comfortable, online at once |
| --- | --- | ---: | ---: |
| **First evening** | 0–50 | 31, then 77 | **about 25,** perhaps 70 if people are slower or roam further than the bots |
| First week | 0–110 | 163 | 75 to 90 |
| Weeks 2 to 10 | 150–350 | 1,236 | about 350 |
| Months 3 to 6 | 350–560 | 768 | about 210, or 480 if they use the wilds too |

- **So about 200 online at once is what this game holds for six months.** If one player in twelve is on at the busiest hour, that is some 2,500 regular players *(estimate)*.
- **The first evening is the narrow door.** The sheds hold eight biting rats. A wave of 200 newcomers would find nothing alive, though the server might carry them.
- **It is only a wave that hurts.** People leave those fields after about two hours, so they can take 12 to 35 new players every hour, all year.
- **It is cheap to widen.** Four times as many starter creatures, or four times as fast a return, gives about 90 on the first evening. That is data, not code.
- **Left out:** fishing, crafts, quests and mending, which ease the crowding, and queues for one teacher or one fishing spot, which don't.

## Player limits

| Limit | Now | Proposed |
| --- | --- | --- |
| `max_players`, one server | 24 by default, 1,000 at most | 100 on a dedicated core, once a Mac has shown a crowd |
| One region where people hunt, fast core | – | 150 to 200 *(estimate)* |
| The town's region, fast core | – | 300 *(estimate)* |
| One world | – | 1,000, then a waiting line |
| Second world | – | Only for another continent, never because the first is full |

- **The town is the tightest spot.** The repo's test crowd keeps three in ten in Pebblewick. With 1,000 online that is 300 in one region. A crowd in town costs less than people hunting: the repo's 0.79 test held 200 in one crowd at 57 of 60 on this slow core. So 300 should just fit on a fast one. Past that you need the native module, or a second real town.
- **The land is large enough.** 25 km² can be walked, with about 5,500 creatures that bite.
- **Don't open extra worlds in a good week.** *Project Gorgon* reportedly peaked near [4,100 on Steam](https://massivelyop.com/2026/02/23/project-gorgon-blasts-past-4000-concurrent-players-opens-a-fifth-server-revamps-spawn-density/) in February with five servers, and by September had [merged four of them](https://massivelyop.com/2026/09/04/project-gorgon-voltrons-a-few-servers-together-into-one-while-giving-extra-temporary-character-slots/) because groups were hard to find. *I saw these in search results and couldn't open the pages.*
- **For scale:** *Old School RuneScape* allows [2,000 on a world](https://oldschool.runescape.wiki/w/Update:More_Worlds,_More_Power:_The_Road_To_Greater_Capacity) and steps it every 0.6 seconds. Yours steps 36 times as often. Halving your rate would hold about 1.5 times as many *(estimate)*, but it touches how movement feels, so I'd leave it alone.

## What it costs

The game is based in the United States, so these are American machines.

*On 1 January 2027 we looked again for friends and up to a hundred, the first row: [which one to rent](host-guide.md#which-one-to-rent). The Hetzner machine is no longer the best value there. The other rows were not looked at again.*

| At once | Server | A month | Setup |
| --- | --- | ---: | ---: |
| Friends, up to about 50 | [Hetzner cloud, CCX13](https://webhosting.today/2026/06/18/hetzners-price-increases-reached-209-the-30-headline-applied-to-a-different-tier/), Virginia or Oregon | $51 | – |
| Up to about 1,200, in regions | [Loafhosts](https://loafhosts.com/dedicated/), Dallas, 16 cores (9950X), 100 TB a month | $290 | none |
| The same, from a larger company | [OVH Game-2](https://us.ovhcloud.com/bare-metal/game/), Virginia or Oregon, 16 cores (9950X3D), unmetered | $401 | $401 |
| *For comparison:* the same in Germany or Finland | [Hetzner AX102](https://www.hetzner.com/_resources/app/data/app/live_data_finder.md) | €259 | €129 |

- **OVH and Loafhosts both include protection against attacks.** I know OVH's record and not Loafhosts', so try them for a month before trusting them with a launch.
- **The player numbers are estimates.** I measured 1.25 slow cores for every 100 people, and assume a Ryzen core does 1.5 to 2 times the work. Nobody has run your server on one.
- **For more than friends, rent a whole server and not cloud cores.** Hetzner's CCX23 in America now costs $103, and the 16 fast cores in Dallas $290.
- **Avoid AWS and its like.** They charge for what you send, about [$0.09 a GB](https://www.digitalocean.com/resources/articles/aws-egress-costs). With 1,000 at the busiest hour that is roughly $750 a month spread about, and over $2,000 if people crowd together *(estimate: 8 to 25 kB a second each, 400 online on average)*. OVH's game servers don't meter it, and 100 TB is more than 1,000 players would use.
- **Add about €10 a month** for a small test server and backups kept elsewhere *(estimate)*.

Hosting isn't what makes an MMO expensive. Support, moderation and new things to do are.

## What breaks first

Harmless with a few friends.

**All five are fixed in 0.87.0,** on 26 December, at the creator's word: "Fix faults, then battles". "Before" and "now" were measured with the same script on the same computer. [How they work](technical-architecture.md#a-server-that-is-let-down) · [Checks](playtesting.md#087--faults-and-battles)

| | Fault | Before | Now |
| --- | --- | --- | --- |
| 1 | **A backup stopped the world** every 6 hours | 4.3 s with 500 accounts, 17 s with 1,000. More would take minutes | The world waits 0.0002 s. The backup itself takes 0.4 s with 1,000 accounts, 1.8 s with 5,000 |
| 2 | **While the world stood still for over 20 s, the admin tool took it for stopped,** changed the files, and the server closed without saving | It happened when I tried it: 38 s of standing still, and the world was taken | The server keeps its world. The tool says it is busy and does nothing |
| 3 | **Everybody was sent every name whenever anybody arrived or left** | 16 ms with 200 online, 99 ms with 500, 420 ms with 1,000 | 0.3 ms, 0.9 ms and 2.4 ms |
| 4 | **Getting back in was capped at 120 a minute for everybody together,** and a restart asked everybody for their password | 1,000 people needed over 8 minutes | Players come back by themselves after a restart, uncapped. 45 at once were all back; 1,000 at once wasn't tried |
| 5 | **A power cut could lose saves** the server believed were safe | All 60 brand-new travellers were lost at the first cut, twice out of twice | None lost in 8 cuts. The oldest save was 4.7 s old |

**One claim here was too broad.** On a usual Linux disk, travellers who had been saved for a while mostly survived a power cut before as well. New ones didn't, and with less forgiving disk settings nobody did. The cuts were simulated on a virtual disk. A Mac's protection is weaker and wasn't tried, and Windows has none.

**Before strangers come in,** also missing: exchanges that save both travellers in one step (a crash between two saves can lose or double an item), any way to mute or report somebody, recovering a password without asking you, updates that reach players by themselves (client and server must match exactly), and tests that run on every push. Selling through Steam would cover sign-in and updates.

## The order

Each step is useful even if the next never happens.

| Step | What | Start it when |
| --- | --- | --- |
| **1. The faults** | The table above: done in 0.87.0. The test suites on every push: [done on 28 December](playtesting.md#tests-that-run-by-themselves) | Done |
| **2. A fast core and a waiting line** | Rent one for a month, run `sh tools/throng.sh`, set the limits from what it shows | Before inviting more than about 50 |
| **3. The ledger** | SQLite behind [vault.gd](../game/server/vault.gd), which was kept as the only way to storage for this. Exchanges in one step. Places saved every few seconds and not four times a second | Before trade or an open sign-up |
| **4. The crossing experiment** | The hive on a second server. One traveller in and out. Kill either server at any moment | After 3 |
| **5. Regions** | Pebblewick, the west, Fort Rostock, the hive | When 100 at once is a normal evening |
| **6. A native module** | [A battle test](playtesting.md#087--faults-and-battles) in the repository: done in 0.87.0. The sums with one right answer: [begun in 0.88.0](technical-architecture.md#the-native-part-of-a-big-battle). Then what each is told, and the creatures | **Before** designing an invasion or a giant for 100. Not needed for ordinary evenings |
| **7. Wider newcomers' fields** | More starter creatures, back sooner when many hunt | Before any public launch, whatever the server can do |

Step 4 has worked if the pause is under a second and exactly one server ever holds the traveller, with everything they carried. If it can't be made to, stop and look at this review again.

**I'd do 1 to 4 and then stop until players arrive.** Steps 1 to 3 make the world safer for five people as well. Step 4 proves that regions work without paying for all of them.

## For you to decide

Answered on 25 December: regions yes, short pauses yes, the United States. The goal is open, and you want to be prepared.

1. **Do you want battles for 100 or more?** Answered on 28 December, after playing one on the Mac: 100 against 100 is "playable and good enough for now". More than that waits.
2. **May the newcomers' fields be copied for a launch,** if everything else has been tried?

## When speed comes up again

**Creator direction, 28 December.** Keep the play and the quality, and be creative about what to leave out: "cutting unnecessary actions, traffic, etc." Nothing below is built or authorised. The shares are measured, the ideas are not.

**Where the work goes now**

| | Measured | Biggest parts |
| --- | --- | --- |
| A player's Mac, 100 against 100 | 36 ms a picture | 16 to pose and draw everybody, 10 for the world's steps, 10 not accounted for. 5.6 million triangles in 2,300 draw calls |
| Server, 200 against 300 | 42 ms a step, of 16.7 | 14 telling everybody what they see, 5 copying travellers to be saved, the rest spread over walking and choosing |
| Server, an ordinary evening | 14 ms a step with 100 people | Three quarters walking, creatures and fights |
| Traffic to each player | 5 kB a second spread about, 15 to 24 in a crowd, 52 to 71 in the big battles | Whoever moves |

**Already left out,** so nobody looks for it twice: creatures with nobody near sleep, and those at ease think less often. What stands still is told every fourth round, what is far off less often, and a square's news is written once for everybody. Whoever is off the screen isn't posed, and nobody more than once a picture.

**Clothes are the player's computer's work already.** The creator asked on 28 December whether dressing could move from the server to local files, with the server only saying what combination to use. That is how it is: about eleven bytes for a person's clothes, looks and what they hold (`picture.gd look_of`), and up to ten more for colours of their own. They are told once, and again when something changes. Models, cloth and colours are all on the player's computer. So the server has nothing left to gain there, and the first two ideas below are about what those clothes cost to draw.

**Ideas, the most promising first**

| Idea | What it would cut | What could be lost |
| --- | --- | --- |
| **One body for each dressed person,** joined when they change clothes and not six or seven moving pieces | Draw calls and part of the posing on every player's computer | Loose cloth, unless the nearest few keep it |
| **Coarser figures in a crowd.** Each has some 20,000 triangles and is about 50 pixels tall | Most of the triangles | Nothing at play zoom if made well. Compare in pictures |
| **Hounds that share a stride.** Four or so poses for a pack, each hound a little off the next | Most of the posing of creatures | A pack in lockstep, if done badly |
| **Creatures in a fight choose 15 times a second** and still move 60 | Part of walking and choosing on the server | Up to 0.07 s before they answer. It would change how fights play out, so the battle test's fingerprints change with it |
| **Save copies only of what changed,** and places every few seconds | Up to 5 of those 42 ms | A few seconds of walking after a crash |
| **Invasions made of fronts.** Waves at several places, and hordes on the horizon that are only scenery until they arrive | The whole load, because nobody is near all of it | Nothing. It may well be the better battle |

**Since 1 January, the creator's idea:** draw only the nearest so many. It saves the most of all, but [hounds vanish from the middle of the screen](decisions.md#1-january--only-the-nearest-drawn). A simple figure in their place would keep the saving. **Battle Kettlewick.command** with `n` [measures how much there is to save](playtesting.md#how-many-figures-a-computer-can-draw).

**I'd begin with the last one when an invasion is designed,** because a fight laid out well costs nothing to speed up. For the Mac I'd begin with the 10 ms nobody can account for: Apple's own tools can say whether it is the graphics chip, and the first three ideas depend on the answer.

**How to know.** `sh tools/battle.sh` for the server, with a fingerprint that shows whether a fight still plays out the same. **Battle Kettlewick.command** with `m` for a player's computer. `tests/poses.gd` for how people move. One idea at a time, each measured before and after.

**What I wouldn't touch first:** the 60 steps a second. Halving them would save the most on paper, but your own movement and the timing of blows are made of them.

## Not checked

- Any computer faster than this one, and the internet between players and server.
- The exported server. I used the editor build, which is slower.
- Whether the free [SQLite add-on for Godot](https://github.com/2shady4u/godot-sqlite) runs with 4.7.2. Its listing names Godot 4.5. My SQLite timings are from outside Godot.
- How well Hetzner's protection handles attacks on a game's UDP port.
- A battle with real clients. The bots here ran inside the server, and were kept on their feet so that the fight went on.
- What real people do in their first evening. The land's numbers come from bots that always pick the best hunt.
