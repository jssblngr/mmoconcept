# Is the pace right? Progression review at 0.99

**Some spoilers.** Requested by the creator on 29 December 2026: look at ranks and progression from top to bottom, and say how fast experience should come in a closed beta, an open beta and after that. Nothing in the game changed. Every recommendation here is a **proposal** until you accept it.

**How to read this.** **Measured** means I ran it for this review with the game's own combat and server rules, on a copy of 0.99.0. **Projected** means measured fights turned into months by the project's own model, which assumes 45% of play is hunting. **Read** means I saw it in the code or data. Bots, not people. If people hunt only a quarter of the time, everything below takes nearly twice as long.

## The decisions

| Question | Recommendation |
| --- | --- |
| Speed up experience for the closed beta? | **Yes, up to five times, but not from the first minute.** The real pace until 20 ranks, rising to five times by 100. |
| Is that enough to test every area and build? | **No.** Nobody would reach the Queen or 1,000 ranks at the same time as four others. Add **lent characters** on set test nights. |
| Which world? | **A separate one that is wiped at the end,** and everybody is told so in the invitation. Your own world is never touched. |
| Open beta? | **The pace you mean to launch with.** It is the test of whether people stay, and a boost would hide the answer. |
| After that? | **One and a half times today's pace,** checked against what the beta shows. Twice for a world of only a few friends. Never lowered once people live there. |
| What matters more than the rate? | **The quiet middle:** from about 100 to 500 ranks hardly anything new happens. No rate mends that. |

## What is good and should stay

- **The curve.** The next rank is always in reach, each gives a little less, nothing is capped. From about 130 hours on, Fighters and Healers in company stay within 15% of each other.
- **What a creature teaches fades with how far you've come.** It makes the world open outward by itself, and it can't be farmed.
- **A strong friend can't carry you.** The blows of whoever is far beyond a creature teach nobody.
- **Words and not numbers.** It is the most distinctive thing here. It also has a cost, below.

## What isn't right yet

### 1. The quiet middle, 100 to 500 ranks

| What opens by ranks | At about | Hours in mixed company, today's pace |
| --- | ---: | ---: |
| A Fighter's path | 10 | under 1 |
| Fury, with Brunna | 50 | 2 |
| *Nothing new to do. The hive and the country go deeper, and a maul sits right at about 245* | 100 to 500 | 6 to 107 |
| Fort Rostock without the toll, borrowing, the Queen for a full group | 500 | 107 |
| Disciplines: the step itself isn't built | 1,000 to 1,500 | 411 and more |

*A Fighter, projected. A Healer needs 130 hours to 500 and 498 to 1,000. Hidden teachers can be found at any time, because they go by other things than ranks. Anchor, Mauler and some others have a name and a first teacher already.*

**And hardly anybody says anything new in that time.** Ranks are hidden, so a teacher's remark is how somebody knows they have grown. The chart in the ledger shows which way you lean and not how far you've come, and shared worlds don't have it. *Read, with ranks spread evenly:*

| | Their last new remark comes at |
| --- | ---: |
| Kest | 37 ranks in all |
| Orla | 43 |
| Tovin | 50 |
| Ena | 94 |
| Varn, to a Fighter | about 100 |

One more rank of Endurance is worth 2.7 Health to somebody of 50 ranks and 1.5 to somebody of 500. Nobody feels that. What somebody does notice in those hundred hours is that harder creatures fall.

**Proposed, cheapest first:**
1. **More remarks,** up to about 300 ranks with each teacher. The class web already asks for eight to ten steps. It is only writing, in `teachers.json`.
2. **Two or three moments between 150 and 400,** in the manner of borrowing: somebody far off who only notices you once you've come a certain way.
3. **A first taste of a discipline at about 300.** One lesson, with the rest at 1,000 to 1,500 as you decided. *Smallest experiment:* one discipline, in the beta only.

### 2. A new Healer learns far less than the friends they came with

Two Fighters and a Healer, all new, who hunt together for two hours. *Measured on 0.99.0, one evening each. This Healer only mends and never strikes.*

| | Fighters | Healer |
| --- | ---: | ---: |
| Careful, they rest until nearly well | 36 ranks | 16 |
| Bold, they go on at half their Health | 55 ranks | 15 |

It evens out much later, and a Healer who hunts alone keeps up until 50 ranks. But friends who are invited together will play together from the first minute, so the beta would show this on the first evening. **To try now:** ask both Fighters to share with their Healer (**S**), which by arithmetic brings the Healer half as much again or more. **To build, if that isn't enough:** a new Healer's claim on a creature after less than the eight Health it takes today.

### 3. A Healer alone stops at about 170 to 200 ranks

*Projected.* After 25 hours alone a Healer has 129 ranks, after 260 hours 186, after 1,300 hours 239. A faster rate doesn't help: at five times they stand at 175 after 30 hours. The [table in the economy page](economy.md#ranks-over-years-of-play) still says 503 after a year, because it is older than your decision of 25 December that Healers shouldn't hunt strong creatures alone.

That decision is sound where company is easy to find. In a small world it often won't be:

| People who play five hours a week | In the world at once, on average |
| ---: | ---: |
| 12 | 0.4 |
| 100 | 3 |
| 670 | 20 |

**Proposed:** something that a Healer alone can *mend* and learn from. Barrow on the supply road already teaches whoever raises him. A few more like him, at the fort and by the old roadblocks, would do.

### 4. Nobody would know what the beta showed

The server's log says who came and went. It doesn't say how far anybody has got, and testers can't tell you, because the game hides it from them. **Without this a beta can't answer the question of pace.** *Proposed:* one line for each traveller and day in a private file of the host's: hours, ranks, path, what they trained, falls, and where they stopped. No change for players.

### 5. Trying another build is dear

Ommet takes 30% of everything the first time and up to 60% later. That is right for a world people live in, and wrong for testers who should try as much as they can. **In the beta: free, and nothing lost.** It can't be abused to make creatures easier, because saved experience counts as if it were trained.

**What builds there are today:** Fighters who strike, who guard, or who carry an ember; Healers who mend, or who live on the road; and somebody halfway with Mab. Whatever disciplines would add at 1,000 ranks isn't there yet, so no rate can test it.

## How fast? The numbers

*Projected hours of play in mixed company: a third alone, a third as a pair, a third as three. Fighter / Healer.*

| Pace | 20 ranks | 100 | 500 | 1,000 |
| --- | ---: | ---: | ---: | ---: |
| Today | 1.0 / 3.0 | 6 / 13 | 107 / 130 | 411 / 498 |
| 1.5 times | 0.7 / 2.0 | 4 / 9 | 71 / 87 | 274 / 332 |
| Twice | 0.5 / 1.5 | 3 / 7 | 54 / 65 | 206 / 249 |
| **The beta curve:** real until 20, five times from 100 | 1.0 / 3.0 | 3 / 7 | **23 / 30** | 84 / 104 |
| Five times from the start | 0.2 / 0.6 | 1 / 3 | 21 / 26 | 82 / 100 |
| Ten times | 0.1 / 0.3 | 0.5 / 1 | 11 / 13 | 41 / 50 |

**Why not five times from the start.** It saves two to four hours of 23 to 30, and costs the beginning. A Fighter would be past the mill rats in about twenty minutes, with every teacher at once and no idea what any of them is for. The first evening decides whether a stranger comes back, so it is what the beta most needs to see as it really is.

**Why not ten.** Whole rings of country go by in one evening. You'd learn that the land exists and not whether it is good.

**What the boost can't do:**
- **It doesn't help whoever plays alone.** On the same curve a lone Fighter has 295 ranks after 30 hours, and a lone Healer 174.
- **It doesn't bring five people to 550 on the same evening,** which is what the Queen takes.
- **It makes death cheaper.** The Earth's price is counted in lessons, so it is worked off up to five times as fast. Don't judge the sting of dying by it.

## The closed beta I'd run

**Six weeks, 8 to 15 people, two set evenings a week.** With so few, set evenings matter more than any number here. Four to five hours a week in company come out at about 420 to 580 ranks at the end.

| Weeks | What it answers |
| --- | --- |
| 1 and 2 | The real beginning. Do people understand it, do they find a path, do they come back? |
| 3 and 4 | Farms, wood and the upper hive on the faster curve. One evening with lent characters of 300 ranks |
| 5 and 6 | The fort, the deep forest by night, borrowing. One evening with lent characters of 600 against the Queen |

**Lent characters.** In solo play **S** and **Shift+S** already teach one lesson or ten, but only in one skill at a time, and only alone. For the beta: a command for the host, in the beta world only, that makes somebody's second traveller a ready one: 100, 300, 600 or 1,000 ranks, as striker, guard, mender, wayfarer or halfway. The mixtures for most of them are already in the balance test.

**What they keep.** Characters are wiped. Something to wear that nobody else can ever get is not.

**What has to be built,** in this order:
1. The daily line for the host. Without it the rest isn't worth doing.
2. One pace for each world in `server.cfg`, with today's as the default. Nearly all experience from hunting, mending and raising comes through one place in the code. It must not change what the log says about easy prey. It is only on the server, so clients don't need to know.
3. Lent characters, and Ommet for nothing.
4. More remarks.

## Before you invite anybody

- **The repository is public.** Every spoiler page can be read by anybody: teachers, the bestiary, the lore, how each secret is found. Discovery is the thing being tested. Making it private keeps GitHub Desktop working as it is, but private repositories only get a limited number of free test minutes a month, and the tests here use many. Check that first.
- **Accounts and names** still need what [strangers would need](decisions.md#047--a-new-interface): refusing a share and ignoring somebody.

## Later

**Open beta.** The launch pace, no boost, no lent characters. Say in advance whether it will be wiped. I'd wipe the closed one and, if the open one goes well, not the open one.

**Living world.** You decided that disciplines open at 1,000 to 1,500 ranks, after about a year. At today's pace somebody who plays five hours a week in company needs 19 to 23 months for the first 1,000. At one and a half times it is 13 to 15. That is why I'd start there. If quests and the library come first, they can carry that half instead, and today's pace is right. Not both.

**When friends join late.** In a small world the gap between friends does more harm than a slow curve: somebody of 500 ranks and a newcomer have hardly any hunt in common. *Proposed, for a living world only:* whoever is far behind what is usual there learns up to twice as fast until they are nearer.

## Is there room for it? Albion and others

**Not Albion's place, I think.** It looks alike at first: the view from above, everything made by players, no fixed classes at the start. But what drives Albion is losing your gear to other players, and an economy and guild wars that live on it. That takes thousands of people. Yours is people who need each other, a world with secrets, and 20 to 100 at once.

**What is nearer, and encouraging:**

| | What happened |
| --- | --- |
| **Monsters & Memories,** slow, old-fashioned, made for groups | Early access on 1 October 2026. Just over 36,000 subscribers by early November, where 10,000 to 15,000 were planned |
| **Project: Gorgon,** odd, exploring, tiny team | 1.0 in January 2026 after nearly eight years of early access. A peak of about 4,100 at once in February, and 256 in one count in July |
| **Clan Lord** | Under 100 at once by the end of 2007. Still running and updated in 2026 |

*From reports of these pages, except Clan Lord's, which was read itself. MassivelyOP refused automatic reading, so check before quoting.* Sources: [Monsters & Memories 1](https://massivelyop.com/2026/11/02/indie-mmo-monsters-memories-has-over-30000-subscriptions-after-its-first-month-of-early-access/) and [2](https://massivelyop.com/2026/11/04/monsters-and-memories-team-very-proud-of-early-access-launch-says-work-toward-1-0-is-well-underway/), [Project: Gorgon](https://steambase.io/games/project-gorgon), [Clan Lord](https://en.wikipedia.org/wiki/Clan_Lord), [Albion Online](https://80.lv/articles/how-albion-online-devs-built-a-sandbox-mmorpg-across-an-entire-decade).

**The lesson in it:** this kind of game keeps a small and faithful crowd. It has to be good with six people in the world, whether that is a stage or the whole of it. So nothing above is wasted if it only ever belongs to you and your friends: the quiet middle and the lone Healer would trouble you just the same.

## Questions for you

1. **The closed beta:** the curve above in a world of its own, wiped at the end?
2. **The quiet middle:** may something small open at about 150 to 400 ranks, or do you want that stretch bare?
3. **The lone Healer:** is standing still at about 170 to 200 what you meant, or should there be people to mend out there?

## How it was measured

- **The projection** is `years` in [balance.gd](../game/tests/balance.gd), run in parts for four companies at twelve amounts of ranks, with an added factor on experience. Jack hares are left out: in the test's small arena they can't run away, which made them the best hunt for a beginner. With them the beginning is a little quicker, and from 25 hours on a Fighter's ranks change by three at most.
- **At today's pace it comes within a tenth of the published table** for Fighters from ten hours on, and for a Healer in mixed company from 130.
- **It doesn't count mending after the fight,** so for a new Healer in company the early hours are too low, in every row of the table above. The [evening](../game/tests/evenings.gd) above is from the server's own rules and does count it.
- **Not checked:** real people, quests and the library (not built), peoples other than those born with nothing, and whether glints keep up. At five times the pace somebody has far fewer of them for the same ranks, so prices will feel higher in the beta.
