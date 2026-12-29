# How fast should the closed beta be? Review at 0.99

Requested by the creator on 29 December 2026: "review the current game difficulty and progression systems and speed for closed beta. I'd like to be able to progress to high end within a few days or a week during the closed beta phase." The idea that came with it: a piece of jewellery that gives "huge exp bonuses", which testers keep afterwards "but it does nothing".

**Nothing in the game has changed.** The wish for speed and the jewellery are the creator's. The numbers and the rest of the design below are **proposals** until accepted.

**How to read this.** The figures come from bots fighting on the real server rules, added up by the real training ledger. They are not people. [How it was measured](#how-it-was-measured) says what that leaves out.

## The answer

| Question | Answer |
| --- | --- |
| Can somebody reach the high end in a week today? | **No.** In mixed company 500 ranks take about 150 hours of play and 1,000 about 500. That was the intention: [growth over years](decisions.md#048--growing-over-years). |
| Is the necklace a good idea? | **Yes.** It leaves the game itself alone, is easy to end, and makes a good keepsake. |
| How strong? | **About 25 times.** Then 500 ranks take 6 to 9 hours and 1,000 take 20 to 33. |
| Is a bonus enough? | **No.** Sets of lessons are too small for it. The necklace also has to keep what doesn't fit and renew a set that has run out. |
| Do creatures have to become easier? | **No.** At the top, groups do well at the ranks one would expect. |
| What does it not solve? | **Playing alone.** A lone Healer gets stuck long before the high end, and a lone Fighter needs two to four times as long. |
| What has to be decided first? | **Whether testers keep their ranks** when the beta ends. They should know before they begin. |

## What "high end" is today

| Ranks | What opens |
| ---: | --- |
| 500 | Chum's Toll and Fort Rostock without paying, and the borrowing quests |
| 550 to 600 | The Redjaw Queen, for a large group |
| 600 to 800 | The elder mossback, for three |
| 800 to 1,000 | The Queen for four or five; brown bears and redjaw guards for one or two |
| 1,000 to 1,500 | Disciplines are planned here. **They aren't built.** |

So **500 to 600 ranks within a few evenings and about 1,000 within the week** shows testers everything there is. Going faster would only lead them to empty shelves.

## How long it takes

Hours of play until so many ranks. Mixed company is a third of the time alone, a third in a pair, a third in a three. Bots hunt 45% of the time; the rest is walking, talking and trading.

| | Today: 500 | Today: 1,000 | With ×25: 500 | With ×25: 1,000 |
| --- | ---: | ---: | ---: | ---: |
| Fighter, mixed company | 147 | 496 | **6** | **20** |
| Healer, mixed company | 220 | 816 | **9** | **33** |
| Fighter, regular three | 111 | 341 | 4 | 13 |
| Healer, regular three | 151 | 589 | 6 | 23 |
| Fighter, always alone | 367 | 1,815 | 15 | 72 |
| Healer, always alone | never | never | never | never |

At three hours an evening, ×25 brings a Fighter in mixed company to 500 ranks on the second evening and to 1,000 in a week. A Healer gets to 500 on the third and to about 800 in the week. People will be slower than bots.

**Other strengths**, mixed company, Fighter / Healer:

| | 500 ranks | 1,000 ranks |
| --- | ---: | ---: |
| ×10 | 14 / 22 | 49 / 81 |
| ×20 | 7 / 11 | 24 / 41 |
| **×25** | **6 / 9** | **20 / 33** |
| ×30 | 5 / 7 | 16 / 27 |

## Why a bonus alone isn't enough

A set of training materials holds three to nine lessons. When it is full, whatever else is earned **is lost** until another lesson is chosen, and when all are spent the teachers in Pebblewick have to be visited again. At normal speed that costs next to nothing. At ×25 one good kill can fill several lessons.

| Fighter, mixed company, ×25 | 100 ranks | 500 ranks | 1,000 ranks |
| --- | ---: | ---: | ---: |
| Bonus only | 1.4 h | 10 h | 29 h |
| Of it, walking to teachers | 1.1 h | 3.5 h, 18 trips | 7.2 h, 36 trips |
| Experience lost | 28% | 16% | 11% |
| **Bonus, nothing lost, sets renew themselves** | **0.3 h** | **6 h** | **20 h** |

**Larger sets for everybody would be the wrong repair.** Making them smaller again after the beta would leave saved travellers whose ledgers the game refuses to open.

## Difficulty at the top

**Fine as it is.** Groups of bots, three fights each against the Queen and eight against the others, so these are rough:

| Against | Who | Won |
| --- | --- | ---: |
| **Redjaw Queen** | 5 Fighters and 3 Healers at 550 | 3 of 3 |
| | 4 and 2 at 600 | 2 of 3, with many falls |
| | 3 and 2 at 600 | 0 of 3 |
| | 3 and 2 at 800, or 4 and 1 | 3 of 3 |
| | 3 and 1 at 1,000 | 3 of 3 |
| **Elder mossback** | 2 and 1 at 600 | 7 of 8, and 4 of 8 without a fall |
| | 2 and 1 at 800 | 8 of 8 |
| **Brown bear** | 2 Fighters at 600, or 1 at 1,000 | 7 of 8 |

- **Four or five testers at 800 to 1,000 ranks can do everything.** At 600 the Queen needs six or more.
- **Company matters more the further one gets.** At 170 ranks a Fighter in a three learns about 2.5 times as fast as one alone, at 270 three times, at 950 nearly eight times.
- **A lone Healer gets stuck.** They reach 100 ranks at a good pace, and from about 170 on almost nothing they can beat teaches them anything. This follows from [Healers not made to be alone](decisions.md#25-december--healers-not-made-to-be-alone), and no bonus repairs it: even at ×25 they need over 100 hours to reach 250.
- **So invite groups,** or agree on evenings. Two Fighters and a Healer learned fastest of the companies I measured.

## The necklace (proposal)

1. **Everybody gets one when they become a Fighter or Healer,** at about ten ranks. The first half hour stays at normal speed, because that is what new players will judge. Travellers who already exist get one too.
2. **It works only while worn.** The game already has a place for something at the neck. A ring would need a new one.
3. **About 25 times the experience, set on the server alone.** The host can change it or turn it off in `server.cfg` without a new version, and the game never tells players the number.
4. **Nothing earned is lost while it is worn,** and a set that runs out is fresh again. The first visit to each teacher remains.
5. **It never multiplies somebody else's.** Only the wearer's own gains grow, so sharing can't pile bonuses on each other.
6. **Going to ground costs what it always costs.** The debt is paid before the bonus counts, so falling still matters during the beta.
7. **It can't be sold, dropped or given away.** When the beta ends it stays as a keepsake and does nothing.
8. **The save counts how much the necklace gave.** Then ranks can still be taken back later, or not.

**What it costs.** A new item and a new count in the save mean a new version, which host and players install together, and saves that older versions can't open. Things at the neck aren't drawn on the body yet, so for now it shows only in the satchel. It also takes the place of Marrow's claw.

**Other ways, and why not.** Faster gains for the whole server do the same thing but leave no keepsake and no choice. Starting testers at 500 ranks is the least work, but then nobody tests the way there.

## When the beta ends: your decision

After a week of ×25 somebody has what otherwise takes about two years at five hours a week.

| | For | Against |
| --- | --- | --- |
| **They keep everything** | Simple, and generous to those who helped | Newcomers begin beside people two years ahead, in a small community |
| **The lent part goes back** (recommended) | Everybody begins the real game near each other. Testers keep character, name, belongings, finished quests and the necklace. | It will disappoint anybody who wasn't told |

Ranks cost more the higher they are, so a 25th of the experience is still **a fifth of the ranks**: 1,000 becomes roughly 200, all of it really earned.

## What the beta won't tell you

**Whether years of growth feel right.** Everybody will rush past it. Ask one or two testers to play without the necklace: after ten hours in mixed company a Fighter should stand near 120 ranks. If they are far from it, these figures are wrong, and so is the [projection](economy.md#ranks-over-years-of-play).

**That projection is out of date for Healers.** It was measured at 0.68, before the change of 25 December.

## Smallest experiments

1. **Today, solo, ten minutes, nothing to build:** press **Shift+E.** You are a Healer of 500 ranks outside Fort Rostock, and the fourth press makes you a Fighter of 500. Look around the fort and walk toward the hive. Does it feel like a place worth a week's hurry? The eighth press makes you yourself again, and [nothing is saved in between](teachers.md#what-a-healer-does-first). (**Shift+S** goes higher, ten lessons at a time, but that stays in your save.)
2. **With the necklace built, one evening, three people:** after two hours of wearing it everybody should have about 250 to 350 ranks. If not, change the number before inviting more.

## How it was measured

- **On Linux, Godot 4.7.2, on a copy of 0.99.0.** No test suite was run, because no game code changed.
- **Fights:** the same projection as `tests/balance.gd -- years`, at twelve levels from 5 to 1,900 ranks, for one Fighter, one Healer, a pair and a three. Changed in the copy: hurt lone Fighters rest at the nearest of the four wells and not always in Pebblewick, and creatures deep in the hive count only from 500 ranks.
- **Lessons:** the real ledger, fed kill by kill from the pledge on. The bot spreads its training over nine skills as a Fighter and eight as a Healer, always choosing the lowest. Somebody who trains three skills gets fewer ranks for the same experience.
- **Left out:** about an hour of walks, for those who want more than the five skills a ledger holds; crafts, quests, getting lost, waiting for friends, and what Healers learn by mending after a fight.
- **Not built, so not tried:** the necklace itself. "Renews" was imitated in the measuring script.
