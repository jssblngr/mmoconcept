# Thrice Owed · Economy and training · 0.54.0

All numbers are prototype values. Since 0.38a they live in plain text: [creatures](../game/data/creatures.json), [items, shops and prices](../game/data/items.json), [teachers and ranks](../game/data/teachers.json) and [residents](../game/data/residents.json). See [editing the data files](data-files.md). The rules that use them are in [encounter](../game/encounter.gd), [character ledger](../game/wardrobe.gd) and [training](../game/training.gd). Preserve existing possessions, including the old trophies. Do not put clothing back on animals.

| Source | Outcome | Purpose |
| --- | --- | --- |
| Granary rat | 9% one sun barley, otherwise empty | Nib pays two brass glints for grain for the kettle |
| Mill rat or vicious rat | 12% one sun barley | Both count toward Orris’s first wage |
| Bristleback | 22% one dusk silk, otherwise empty | Nib pays four for sieve thread |
| 0.39 creatures | Hare pelt, shell, stoat fur, quill, hound hide or scute, 20–60% per kill | Nib pays 1, 1, 2, 2, 3 and 4. Raw things kept for the later Makers milestone |
| 0.77 creatures | Newt skin, beetle horn, lynx pelt or gulon pelt, mostly 30% per kill. Recolours leave what their kind leaves | Nib pays 2, 4, 5 and 5. A guess, on the scale of the wolf pelt (4) and the bear hide (7). Nobody makes anything from them yet |
| Orris | Three glints once after three rats, even before meeting him | One first purchase independent of luck |
| Tarn | Madder shirt and oat pants for ten glints each, surf boots for fifteen, since 0.114.1. They cost one each | Something to save for. Nobody is sold boots they can't wear |
| Tarn | Canvas pack for 200, hide pack for 800 and four hound hides, since 0.114.1. They cost 6 and 12 | [The dearest things there are](decisions.md#2-january--what-things-cost) |
| Tarn, and Marl at Longreach | Bait, ten glints for twenty, since 0.114.1. It cost one | [For learning to fish, not for glints](crafting/fishing.md#bait-and-lures) |
| Iri and Vey | Ten glints, once (`errand_pay`). Until 0.114.1 an Ember mantle, and mantles for sale | Return with the dye secret |
| Nobody | Mantles and capes, since 0.114.1. Whoever has one keeps it | They are to stand for a faction or a group, which is still to be designed |
| Nib | Torch for one glint, since 0.93. It burns for 36 minutes of being lit, and a belt holds six | A night of light. After dark whoever has none is given one |
| Nib | Bristle circlet for five | Appearance, head slot |

A glint is a stamped brass flake. New purse starts empty. Nib buys one unit per click. Stock is infinite, wearables unique and nonrefundable. No creature coins. Expected gross income per kill after the initial payment is 0.18 or 0.88 glints assuming every bundle is collected and sold. Five rats have about a 62% chance of no barley. Deliberately test that dry run. Depositing one reward per ordinary kill would undermine scarcity. The payment covers old travelers too, counting only kills since migration. No crafting, recurring stipend, player exchange, floor persistence or harvesting skill yet. Test player demand before adding stronger currency sources.

## 0.68 · A new Healer begins small

*The class session's rules for healers, accepted whole by the creator on 24 December 2026. The numbers are for tuning. They are in teachers.json under `spirit`, `mending`, `giving` and `ranks`.*

**Spirit comes back slowly until you learn to call it.** 0.8 a second for everybody untrained, where it was 4. As before it waits three seconds after you last used it.

**Open Hand** (until 0.95 Kindling, which is still its id) is Ena's one lesson in place of Spirit and Flow. A rank is worth 6 of Flow, 0.4 of Mending and 0.2 of Solace. It leans toward the same limit as Flow does, so it slows down by itself. *Calculated:*

| Lessons in Open Hand | 0 | 1 | 4 | 7 | 20 | 60 | Before 0.68, untrained |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Empty to full, seconds | 125 | 73 | 35 | 25 | 14 | 9 | 25 |

**A new Healer mends 2 Health a second and pays 3 Spirit for each,** where it was 5 and 1.2. Mending adds 0.184 a rank, leaning toward 12.3 more. They spend 6 Spirit a second whatever they mend, until it is as cheap as before, at about 22 ranks of Mending. At 60 it is as fast as before. Mending yourself hasn't changed.

**Nobody in Pebblewick teaches the size of the pool.** Stewardship and Wellspring still add a little to it.

### Giving of yourself

**The hand lets go when Spirit runs out, as it always did.** If the Healer lets go too, and presses again, they go on with their own Health: at least 5 Health a second, or as fast as they mend if that is faster, and one and a half of their own for each. A raise takes what is missing of its Spirit as Health, one for one. They can't give the last one.

**Nobody slides into it.** It takes a refusal, a real letting go, and a new press. Being pushed off a friend and back, a line that drops, the cursor over your own feet, a swap, a second friend beside the first, some Spirit that has come back, or five seconds without an answer: all of these ask again. After a raise that cost Health the hand lets go too.

**A heartbeat for every five Health that go,** and for every two and a half below a quarter of all they have. The server counts them, so both hear the same ones.

**What it is worth,** measured with [evenings.gd](../game/tests/evenings.gd). Two Fighters and a Healer of 20 ranks each against four Holt hounds, 48 times. *7 points either way are chance.*

| | Everybody came home |
| --- | ---: |
| Before 0.68 | 69% |
| 0.68, by a Healer who never gives of themselves | 42% |
| 0.68 | **69%** |

### A new Healer alone

This is how most begin, as the creator expects: they strike easy creatures themselves and mend themselves in between. *Measured with `tests/climb.gd`, bots, two or three runs each, minutes of hunting.*

| Ranks | 10 | 20 | 30 | 40 | 50 | 60 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Healer, 0.67.1 | 4 | 20 | 42 | 60 | 95 | 119 |
| Healer, 0.68 | 7 | 23 | 53 | 67 | 105 | 150 |
| Fighter, 0.68 | 4 | 22 | 44 | 62 | 98 | 126 |
| Fighter, now | 4 | 22 | 42 | 59 | 89 | 110 |
| **Healer, now** | 7 | 21 | 47 | 60 | **88** | 124 |

**They are level again at 50 ranks,** as the creator wants them. 0.68 had put the Healer behind, and quicker rat kills further still. Now a Healer mends themselves for half the Spirit and a third faster (`own` and `own_spends` in teachers.json). Three runs: 84, 93 and 86 minutes, a Fighter 89, 90 and 87.

*An earlier table here had the Fighter at 159 minutes. That was wrong. That bot walked back to the well whenever they had less than three quarters of their Health, which no player does. Now everybody goes on as long as another fight like the hardest so far would leave them something. And a Healer mends as they walk on, and doesn't stand still for it.*

**Why they were behind:** mostly because fifty ranks cost a Healer 13% more experience. Ena's two lessons have become one, and a lesson gets dearer the more often it is taken. Twice the return of Spirit for beginners changed nothing.

**What ranks change about the same rat, for a Fighter alone.** *40 fights each. After 0.68.1 a trained Fighter takes easy creatures with fewer blows, at the creator's wish.*

| Ranks | 0 | 10 | 20 | 30 | 40 | 60 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| One mill rat costs, of all their Health, before | 25% | 25% | 22% | 20% | 20% | 17% |
| now | 25% | 23% | 18% | 13% | 13% | 6% |
| Back to the well after so many, before | 2.4 | 2.4 | 2.7 | 3.1 | 3.6 | 4.0 |
| now | 2.4 | 2.7 | 3.1 | 5.7 | 5.7 | 10 |
| Three at once: how often they fall, before | 75% | 68% | 28% | 25% | 20% | 3% |
| now | 75% | 60% | 20% | 8% | 3% | 0% |

**Its price:** Fighters who are hurt less leave less to mend. A Healer who only mends beside two of them at the mill has 11 ranks after two hours and not 19, if half their Health is enough for the three to go on.

### An old Healer alone

**Creator direction, 25 December:** Healers "should stop being able to solo stronger creatures due to lower damage output" and accuracy, and from about 150 ranks they should have a hard time with anything that still teaches them. Until 0.68 a Healer alone kept pace with a Fighter at any rank.

*Experience in an hour at the best hunt, bots, 8 fights with each kind of creature, as many at once as live in one den.*

| Ranks | Fighter | Healer | Healer built for the road | of a Fighter's |
| ---: | ---: | ---: | ---: | ---: |
| 50 | 6,000 | 5,800 | 5,600 | 96% |
| 70 | 5,800 | 5,300 | 5,300 | 92% |
| 100 | 5,500 | 4,000 | 4,000 | 73% |
| 120 | 5,400 | 3,600 | | 68% |
| 150 | 5,200 | 900 | 700 | 17% |
| 200 | 15,100 | 300 | 400 | 2% |
| 300 | 14,100 | 100 | 100 | 1% |
| 650 | | 0 | 0 | |

**Two things do it.**

- **A weak hand finds stronger creatures too much.** The rule is [landing a blow](#landing-a-blow). For a hand weaker than a Fighter's on the first day the misses grow much faster, `weak` and `weak_most`. Their blows glance off.
- **Whoever turns from fighting loses what Fitness lent to the hand,** between 50 and 150 ranks (`turns_from`, `turns_to`). Only healing does that. Lessons of no path, such as Endurance, count with it, up to four times as many. It never sinks below the first day's, and somebody who learns as much fighting as healing keeps all of it. Nothing a Fighter can learn costs them any of theirs.

**What stays as it was.** Rats, stoats and everything else within a beginner's reach: a Healer strikes it as surely at 3,000 ranks as on the first day. Fighters, at every rank and against everything. **And Healers in company:** while somebody with a Fighter's hand has had a go at a creature in the last five seconds, a Healer's blows land almost as before, below.

| What a Healer can beat alone, of what still teaches them | Before | Now |
| --- | --- | --- |
| 100 ranks | up to a single holt hound | up to a hive worker. A scout takes long |
| 300 ranks | grey wolves one by one, broodlings, scouts, a holt hound | a scout, in a minute, and only just |
| 650 ranks | a holt or surf hound | nothing |

**Hard fights in company, before and after:** four holt hounds at 20 ranks 69 and 71% came home (48 tries), at 60, 150 and 400 ranks 63 and 56, 81 and 81, 19 and 13% (16 tries, so 12 points either way are chance). In the hive (`tests/hive_fights.gd`) nothing changed that can be measured: the Queen falls to four Fighters and a Healer of 600 in 30% of 40 tries and not 32, and to five Fighters and three Healers of 550 in 16 of 16 both times. A Healer's part of what a Fighter learns there: 52, 93, 112 and 108%.

**What an hour of hunting brings, alone and in a three.** *Experience, bots, each at the best of four to twelve kinds of creature, measured again with 0.80. Two runs at 60 and 150 ranks, one at 20 and 100. Two runs can lie as far apart as one to two or three, so read only the large differences.*

| Ranks | Fighter alone | Healer alone | Fighter in a three | its Healer, who only mends | Fighter in a three | its Healer, who strikes too |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 20 | 6,600 | 5,600 | 7,300 | 3,100 | 10,400 | 4,600 |
| 60 | 5,900 | 5,500 and 5,100 | 11,800 and 12,100 | 8,300 and 7,300 | 3,800 and 11,900 | 3,100 and 7,500 |
| 100 | 5,500 | 3,800 | 7,100 | 6,600 | 7,100 | 7,100 |
| 150 | 5,300 | 900 | 7,500 and 16,100 | 8,100 and 15,100 | 9,700 and 16,100 | 9,300 and 15,100 |

- **The table that stood here until 0.80 was wrong about company.** The bots' Healer ran to and fro between two friends who were hurt alike and hardly mended either ([more](playtesting.md#080--mab-and-a-fighters-ember)). It gave a Healer in a three of 60 ranks 3,300 an hour.
- **Company pays a Fighter from the beginning,** and a Healer from somewhere between 20 and 60 ranks.
- **A Healer beside Fighters hardly learns more than they do,** striking and mending afterwards included.
- **In fights at the edge of what a group can do** the Healer's part is much larger, 93% of a Fighter's at 60 ranks and 110% at 150 (below). The hunts above are those that pay best by the hour, and there nobody is hurt much.

### A first evening of only mending

Two Fighters and a Healer, all new, for two hours, and the Healer never strikes. Hardly anybody will begin like that. *Measured, bots.*

| | Before | Mending counts after the fight | 0.68 |
| --- | ---: | ---: | ---: |
| Healer's ranks | 10 | 25 | **15** |
| Fighters' ranks | 42 | 39 | 36 |
| From one den to the next, after the first half-hour | 66 s | 66 s | 101 s |
| of it somebody is hurt and the Healer has nothing to give | 0 s | 0 s | 15 s |

*These bots go on only once everybody has three quarters of their Health. If half is enough for them, the Fighters have 42 ranks and the Healer 19 after two hours, and before 0.68 it was 55 and 39.*

**The dull part is the middle of that evening,** from about 25 minutes to an hour and a half. At the mill a fight takes four seconds. Then the Healer mends for 23, can only stand by for 15, and half the time they all walk back to the well. The Fighters learn a third less an hour than before while it lasts. Giving of oneself hardly comes into it there, because nobody is badly hurt.

**If that bores people, soften the first mending:** `first` in teachers.json from 2 to 3 Health a second, and keep the slow Spirit. *Measured:* 76 seconds a den and soon 67, standing by for 5 and soon for none, and 19 ranks for the Healer after two hours. The hard fight stays as it is, 71%.

### Later

*Measured. 16 tries for the fights, so 12 points either way are chance.*

| | Before | 0.68 |
| --- | ---: | ---: |
| 60 ranks, three black bristlebacks: came home | 56% | 63% |
| 150 ranks, three gloam hounds | 81% | 81% |
| 400 ranks, three lichen mossbacks | 19% | 19% |
| The Queen, five Fighters and three Healers of 550 | won 3 of 3 | won 3 of 3 |
| The Queen, four Fighters and one Healer of 600 | won 1 of 3 | won 2 of 3. Later with 40 tries 32%, and 30% since [Healers aren't made to be alone](#an-old-healer-alone) |
| The Queen, three Fighters and two Healers of 400 | won 0 of 3 | won 0 of 3 |
| A Healer's part of what a Fighter learns, at 20, 60, 150 and 400 ranks | 27, 70, 103, 83% | 52, 93, 110, 111% |

*The Queen's figures from before are the class session's.*

### Healers from before

Ranks in Spirit and Flow become Kindling for exactly what they cost, begun lessons included. Ten and ten become fourteen, and what is left over goes on in an open set, into the lesson they are at, or into saved practice. A set they were part way through goes on as one of Kindling. The captain at Chum's Toll goes on counting the ranks they had (`melted` in the save), so nobody is turned back there.

## 0.49 · The Redjaw Hive

What a party needs in each part, from `tests/hive_fights.gd`: scripted parties on the live server rules, in the hive's own chambers. F is a Fighter, H a Healer, everyone evenly trained. "Come home" is the share of the party still standing or raised at the end. The bots steer well, never tire and never have a clever idea.

| Where | Party, ranks each | Won | Come home | Takes | Falls |
|---|---|---:|---:|---:|---:|
| Runs, the Crossing (foragers) | F at 100 | 100% | 100% | 6 s | 0 |
| Runs, the Crossing | H at 100 | 100% | 100% | 11 s | 0 |
| Runs, the Turnings (workers) | F at 100 | 100% | 100% | 12 s | 0 |
| Gardens, Sorting | FF at 100 | 100% | 100% | 10 s | 0 |
| Gardens, Great Garden | FFH at 200 | 100% | 100% | 25 s | 0 |
| Gardens, Store (a warrior) | FFH at 300 | 100% | 100% | 15 s | 0 |
| Warrens, Low Barrack | FF at 100 | 0% | 0% | 11 s | 2 |
| Warrens, West Barrack | FFFH at 400 | 100% | 100% | 28 s | 0.2 |
| Warrens, Guard Gate | FFFHH at 500 | 100% | 100% | 35 s | 1.8 |
| Brood, Egg Chamber | FFFH at 500 | 100% | 100% | 51 s | 0 |
| **The Queen** | FFFHH at 400 | 0% | 0% | 96 s | 7.3 |
| The Queen | FFFFH at 600 | 67% | 40% | 84 s | 4.7 |
| The Queen | FFFFFHH at 500 | 67% | 43% | 92 s | 4.7 |
| The Queen | FFFFFHHH at 550 | 100% | 100% | 68 s | 1 |
| The Queen | FFFFFFHHHH at 500 | 100% | 100% | 61 s | 0 |
| The Queen | FFFFFHHH at 400 | 0% | 0% | 117 s | 14 |
| The Queen | FFFFFFHHHH at 300 | 0% | 0% | 116 s | 15 |

Each row against the Queen is three fights, so read 67% as "often, not always". Each chamber was met fresh; a real trip down has the way in to fight through first.

**Drops.** Chitin and ichor sell to Nib for 3 glints each. Queen's amber (25% from the Queen, nobody else) can't be sold. One shared bundle per kill, as for everything else, except the amber: since 0.49.1 it is [drawn for](decisions.md#0491--the-draw) at even odds among those who took part and reached for it. At one in four, somebody in a group of eight who always reach wins it about once in 32 Queens.

## 0.48 · Growing over years

Prototype tuning. The request, the reasons and the questions are in [decisions](decisions.md#048--growing-over-years). Values are in [teachers.json](../game/data/teachers.json) and [creatures.json](../game/data/creatures.json). `tests/balance.gd` prints every table here from the real combat and server code; add `-- years` for the projection.

### What was wrong in 0.46 and before

- **The world ran out.** A Fighter outgrew nearly everything at 50 to 70 ranks. At about 100 they could beat most of the world alone, and at 300 the elder mossback.
- **Fighters left Healers behind.** Measured alone against the same creatures, a Fighter was 2.2 times as strong as a Healer early on and 19 times later.
- **Some ranks never slowed down.** Endurance, Poise and Footwork gave as much for rank 200 as for rank 1. Dodge, Fury and Houndlore gave everything within a few ranks and then nothing.
- **One tap paid in full.** A veteran could kill and a newcomer who had landed one blow learned the whole amount. That was the quickest way to level a friend.
- **Helping paid nothing.** A veteran in easier country learned nothing at all.

### The builds a min-maxer would chase

A quick model searched for the strongest mix at each amount of experience. The present winners were then fought in the real game.

| Build | In 0.46 | Now |
|---|---|---|
| The strongest Fighter: Endurance first, then Footwork, Dodge, Vanguard, Force, Tidewalking and Fury 5 | about 1.9 times an even spread at 130 ranks, and Endurance never slowed | the best mix found is worth 1.00 to 1.02 of an even spread |
| The strongest Healer alone: Tidewalking and Endurance, no healing at all | the best at every amount of experience tried | the best mixes now include Stewardship, Solace and Spirit |
| Houndlore 8 | doubled a Fighter's strength against hounds, which also teach the most | useful in the forest, no longer decisive |
| Heavy hilt with about 40 ranks of Footwork | every blow doubled, for ever | Footwork eases off, so the hilt stays a choice of moments |
| Tidewalking | 1.75 ranks of value for one | 1.25 for one, still the best single lesson for a lone Healer |
| Healer built for the road (Endurance, Tidewalking, Solace) | | 1.2 to 1.3 times an even Healer alone, and mends others less. Left as it is: this is the Wayfarer of the class web |
| Wide Healer | standing hardly rose, so weak prey taught for ever | one measure of standing for both paths |
| Surf hounds | paid about twice what their danger was worth | they bite as hard as they pay |
| Being carried | one blow for full credit | see below |

### Every rank helps, each a little less

Most skills now follow `limit × step × ranks ÷ (limit + step × ranks)`. The first ranks give nearly the full step, and no rank gives nothing. The cost of a rank is unchanged (40 × its number), so spreading out and going deep are both reasonable.

| Skill | One rank before | The first rank now | Limit it leans toward |
|---|---:|---:|---:|
| Endurance, Health | 8 | 3 | 500 |
| Poise, Balance | 6 | 2 | 300 |
| Footwork, Balance a second | 0.6 | 0.12 | 14 |
| Dodge, evasion | 5%, full at 8 ranks | 0.4% | 30% |
| Force, chance of a double blow | 10%, already easing off | 1.2% | 90% |
| Spirit | 8 | 3.5 | 900 |
| Flow, Spirit a second | 0.25 | 0.1 | 14 |
| Mending, others faster ([changed in 0.68](#068--a-new-healer-begins-small)) | 8%, up to 300% | 1.2% | 250% |
| Solace, yourself faster | 8% | 3% | 400% |
| Renewal, Health a second | 0.01 up to 0.25 | 0.02 | 0.5 |

Fury adds 6% a rank up to 30% (was 12% up to 60%). Houndlore adds 1.2% evasion up to 10% and 5% double blows up to 40% (was 3% to 25% and 10% to 80%). Tidewalking gives 0.4 Footwork, 0.3 Renewal, 0.3 Endurance and 0.25 Pathfinding. Wellspring gives 0.45 Spirit, 0.5 Flow and 0.06 Raising. A trained Healer's swing now costs up to 4 more Balance than a Fighter's, not 26, and mending themselves costs 1.6 Spirit a point, not 2.2, so a Healer alone can grow.

### One measure of standing

Ranks completed are added up by weight, `W`: attack skills 1, defence and Aim 0.6, healing 0.5, Reach, Surge, Circle, Raising and Challenge 0.4, Renewal 0.3, Pathfinding 0. Then **standing = 3.6 × ln(1 + W ÷ 13)**, the same for both paths. Each step takes about a third more ranks than the one before. This replaces the separate squeezing of gentle skills (0.40) and of prey above lesson 10 (0.42.2). Creatures' lesson numbers did not have to change. Saved experience counts as if it were spread over eight skills, so hoarding is neither better nor worse than training.

### Who learns from a kill

- **Only the part fought by people it could still teach.** If a veteran deals half the blows, everyone learns half. Friends up to two steps apart never hold each other back.
- **Far above you** (6 to 10 steps) a creature teaches only as far as your own blows reached. Half of them earns it all. A strong friend cannot carry a newcomer. A raise you could do alone counts as your own work too, see [below](#what-raising-teaches).
- **The helping hand.** A traveller who has outgrown a creature still learns from it if a companion who shares with them learns, they stand within 24 m, and they drew its bites or mended or raised that companion. The share then reaches them in full, plus 15% of what the companion learned, once per creature.
- **So a veteran helps by guarding and mending, not by killing.** The log says "You learn by helping." or, at most once every five minutes, "They would learn more from their own blows."
- **It stays smaller than hunting.** The test fails if helping with two bristlebacks pays even half of what one creature at the veteran's own level does.
- **Many small bites count** toward the eight Health that opens a Healer's claim. Before, only one large bite did.

### What raising teaches

**The creature pays, never the wound.** What a Healer earns is a part of one creature's lesson. It comes only once that creature has fallen, and each Healer has at most one lesson of each creature, whether for blows, mending, raising or all three.

- **During the fight** a raise counts like mending, as before, and is paid when the creature falls.
- **After the fight** a raise is paid at once, if the creature that felled them is dead. The log says "You learn by raising them."
- **A harder blow teaches more.** A felling blow of 14 or less is worth half the lesson, rising to all of it at 34. Time spent lying there makes a raise dearer but teaches nothing extra, so nobody gains by waiting.
- **Mending first is never worse.** At your own level, eight Health mended in the fight already earns the whole lesson, so a Healer gains nothing by letting a friend fall.
- **From a creature far above you** it is your own work if your hand alone could have reached the fall. Several untrained hands together learn no more than they could before.

| Tried as an exploit | What it pays |
|---|---|
| A Fighter stands and is bitten for five minutes while a Healer mends | nothing to either, then one ordinary lesson when the creature falls |
| A Fighter falls again and again to the same creature, raised each time | nothing while it lives, nothing if it goes home |
| Waiting for a fall to deepen | nothing extra |
| Raising after having mended in the same fight | nothing extra |
| A veteran does the killing | nothing |
| One Healer with four ranks of Raising follows two Fighters of 150 ranks to three gloam hounds | about 3,000 an hour, less than the 4,500 to 5,700 a Healer that new earns hunting alone |
| Three new Healers do the same and press together | about 1,600 an hour each, as before. The first version paid 4,500 |

The Healer's part of what a Fighter learned, 32 fights a row:

| Fight | Before | Now |
|---|---:|---:|
| Two gloam hounds, 60 ranks, mending and raising | 19% | 42% |
| The same, only raising | 7% | 32% |
| The same, a wayfarer with ten ranks of Raising | 27% | 48% |
| Three gloam hounds, 150 ranks, mending and raising | 89% | 92% |
| Three black bristlebacks, 100 ranks, only raising | 33% | 36% |

The [projected years](#ranks-over-years-of-play) did not move at all, because groups there hunt at their own level, where mending already paid in full. Values are under `raising` in teachers.json.

### What mending after the fight teaches

*Added 24 December 2026, after the creator accepted the class session's rules for healers.*

**Near home a new Healer learned nothing.** Three mill rats fall to two Fighters in about four seconds, before anybody can mend the first eight Health, and what was mended afterwards didn't count.

**Now a wound stays open for a minute after the creature that made it has fallen.** Closing it teaches two thirds of the lesson, at once. The log says "You learn by mending them." The rest is as before: eight Health close a wound, two Healers who each gave half of it both learn, and each point of Health counts once.

**It is still one lesson of each creature,** for blows, mending and raising together. Whoever mended in the fight has had it all. Two thirds, and not the whole, so that nobody leaves a friend hurt until the end.

Two Fighters and a Healer, all of them new, for two hours. *Measured with [evenings.gd](../game/tests/evenings.gd): real fights and mending in the server, walks worked out. The bots never step back.*

| | Before | Now |
| --- | ---: | ---: |
| Healer's ranks | 10 | **25** |
| Fighters' ranks | 42 | 39 |
| Healer's part of what a Fighter learns, after the first half-hour | 0 to 8% | 55 to 60% |
| The same at 20, 60, 150 and 400 ranks | 27, 70, 103, 83% | 52, 96, 109, 107% |

The Fighters' three ranks are chance: they earned 1% less. How often a group comes home from a hard fight hasn't changed.

| Tried as an exploit | What it pays |
|---|---|
| Hurt and mended again and again, for the rest of the minute | nothing extra |
| Leaving a friend hurt until the fight is over | two thirds of what mending in the fight pays |
| A creature that is never killed, or goes home | nothing |
| Two friends hurt by the same creature | one lesson |
| Mending and raising after the same fight | the larger of the two, never both |
| A veteran does the killing | nothing |
| Following strong friends far from home | only as far as the Healer can take it in |
| Signing out and in again, or going home by the font | the wound is gone |

Values are under `mending` in teachers.json.

### Country opens slowly

How often everyone came home standing, with ranks spread evenly:

| Den | Too soon | Ready |
|---|---|---|
| Three dusk stoats, alone | 8 ranks: 0% | 100 ranks: 100% |
| Two Holt hounds, alone | 40: 0% | 200: 100% |
| Three Holt hounds, two Fighters | 6: 25% | 60: 100% |
| Two black bristlebacks, two Fighters | 10: 0% | 100: 100% |
| Two gloam hounds, alone | 200: 0% | 700: 100% |
| Two gloam hounds, in company | two Fighters, 20: 0% | with a Healer, 150: 100% |
| Lichen mossback, alone | 200: 0% | 1,000: 100% |
| Lichen mossback, in company | two Fighters, 50: 0% | with a Healer, 200: 100% |
| Elder mossback, alone | 1,000: 0% | not measured further |
| Elder mossback, in company | two Fighters, 300: 0% | with a Healer, 700: 100% |

The elder now takes 100 blows and stays away for ten minutes after it falls.

### Landing a blow

Every creature has a lesson, which is also how dangerous it is. A traveller has a hidden *hand*, from Aim (counted twice) and Force, with what Fitness and Vanguard add to both. Fighters start with a head start on the day they choose. **A creature no more dangerous than your hand is no harder to hit than any other. Beyond that, the bigger the gap, the more swings miss.** With a gap of six lessons they lose about two fifths, and never quite 85%.

`hand = 4.2 × ln(1 + (4.6 + 8 if a Fighter + 2 × Aim + Force) ÷ 2)`, and the part lost is `0.85 × gap² ÷ (gap² + 36)`. The values are `landing` in teachers.json. *That is for a hand at least as good as a Fighter's on the first day, 8.35. For a weaker one the 6 in it (36 is its square) is divided by 1 + 1.7 × what is missing, and the 0.85 rises to 0.97, unless a Fighter keeps the creature busy.*

**The other way round, a trained Fighter's sword drops easy creatures faster.** Against a creature with a lesson of at most 5 (`easy`), a blow counts double in `0.9 × gap² ÷ (gap² + 6.25)` of the cases, on top of what Force gives. The gap is how far the hand is beyond the creature's lesson plus 6.5, or beyond a Fighter's hand on the first day if that is more. So beginners, Healers and arrows don't have it, and nothing dangerous falls any sooner.

| Blows that land until it falls, Fighter | 0 ranks | 20 | 40 | 60 | 150 |
|---|---:|---:|---:|---:|---:|
| Mill rat | 2.0 | 1.7 | 1.4 | 1.3 | 1.2 |
| Shingle crab | 3.0 | 2.6 | 2.2 | 2.1 | 2.0 |
| Reed stoat | 2.0 | 2.0 | 1.9 | 1.7 | 1.3 |
| Bristleback | 5.0 | 4.8 | 4.7 | 4.3 | 3.3 |
| Dusk stoat, too dangerous for it | 3.0 | 2.9 | 2.8 | 2.8 | 2.6 |
| Holt hound, likewise | 6.0 | 5.8 | 5.6 | 5.5 | 5.0 |

| Swings that land | Fighter | Healer built for the road, until 0.68 | now, alone | now, while a Fighter keeps it busy |
|---|---:|---:|---:|---:|
| Bristleback, 20 ranks | 93% | 93% | 93% | 93% |
| Holt hound, 100 ranks | 96% | 75% | 12% | 70% |
| Gloam hound, 150 ranks | 97% | 49% | 4% | 40% |
| Lichen mossback, 300 ranks | 98% | 46% | 4% | 38% |
| Elder mossback, 700 ranks (raised in 0.56) | 68% | 22% | 3% | 20% |

Healers only get what Fitness gives, and Fitness ends at seven lessons, so their hand stops growing while the country gets harder. Near Pebblewick nothing changed for anyone. It also gives Aim, which was used up within a few ranks, a longer life.

### Strength alone, and why company matters

Against a black bristleback. A fresh traveller against easy prey is 1.

| Ranks, evenly spread | Fighter | Healer | Healer built for the road |
|---:|---:|---:|---:|
| 10 | 1.2 | 0.7 | 0.7 |
| 30 | 1.5 | 0.7 | 0.8 |
| 100 | 2.5 | 1.0 | 1.2 |
| 300 | 5.5 | 1.5 | 2.1 |
| 1,000 | 14.8 | 2.7 | 4.0 |
| 3,000 | 28.4 | 3.3 | 6.2 |

A Fighter is still the stronger alone. A Healer is worth more to a group:

| Den, ranks each | Two Fighters | Two Fighters and a Healer | Three Fighters | The Healer learns, of a Fighter's part |
|---|---:|---:|---:|---:|
| Three black bristlebacks, 100 | 13% | 100% | 88% | 85% |
| Three gloam hounds, 150 | 0% | 75% | 63% | 99% |
| Two gloam hounds, 60 | 25% | 75% | 50% | 36% |

The last row was the weak spot, at 18%. I had blamed raising after the fight. The larger cause was that a creature far above you paid only for blows, and a Healer lands few. [Raising now counts as their own work](#what-raising-teaches). Mending there still counts only as far as they can grasp.

### Does a Healer help by fighting?

Three creatures against two Fighters and one other, 32 fights a row, measured once with a separate script. "Blows that do nothing" shows what is left when the third member cannot hurt anything.

| The third member | Three black bristlebacks, 100 ranks: all came home | Three gloam hounds, 150 ranks | Their part of the damage |
|---|---:|---:|---:|
| Nobody | 25% | 0% | |
| Healer, mending | 100% | 78% | 5 to 7% |
| Healer, mending, blows that do nothing | 84% | 63% | 0 |
| Wayfarer, mending | 69% | 16% | 7 to 8% |
| Wayfarer, mending, blows that do nothing | 50% | 6% | 0 |
| Wayfarer with ten ranks of Raising, mending | 94% | 72% | 5 to 7% |
| Wayfarer, only striking | 63% | 41% | 10 to 16% |
| Wayfarer, only striking, blows that do nothing | 28% | 0% | 0 |
| Third Fighter | 81% | 78% | 27 to 33% |

- **A mending Healer helps by mending.** Their few blows land by themselves when they brush past a creature on the way to a patient.
- **A wayfarer helps best by raising.** Only striking, they are worth about half a third Fighter against the gloam hounds. With ten ranks of Raising they are worth nearly a whole one, while dealing a twentieth of the damage. Before the [landing rule](#landing-a-blow), striking alone brought 66% of those groups home.
- **Learning does not depend on blows either.** With blows that do nothing a mending Healer still learned 42 to 93% of a Fighter's part in four different fights, measured before the landing rule, and 51 and 75% in these two since.

Damage a minute against an easy creature that stands still, evenly trained. Farther out the misses come on top:

| Ranks | Fighter | Healer | Wayfarer | Wayfarer before 0.48 |
|---:|---:|---:|---:|---:|
| 0 | 31 | 23 | 23 | 23 |
| 100 | 47 | 21 | 23 | 29 |
| 300 | 73 | 21 | 25 | 47 |
| 1,000 | 107 | 21 | 30 | 71 |

### Ranks over years of play

A projection, not a measurement of people. It takes the den that teaches each group best among those they win at least 60% of the time, assumes 45% of play is spent hunting, and adds up. Five hours a week is 260 hours a year. Measured again for 0.68.

| Ranks after this many hours of play | 2 | 10 | 25 | 50 | 130 | 260 | 520 | 780 | 1,300 | 2,600 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Fighter, always alone | 55 | 100 | 135 | 183 | 289 | 388 | 507 | 594 | 722 | 947 |
| Healer, always alone | 54 | 116 | 186 | 254 | 379 | 503 | 620 | 678 | 758 | 871 |
| Fighter, a third alone, a third with a Healer, a third in three | 66 | 146 | 234 | 343 | 559 | 796 | 1,128 | 1,374 | 1,739 | 2,362 |
| Healer, the same | 25 | 98 | 192 | 312 | 548 | 761 | 1,053 | 1,255 | 1,547 | 2,083 |
| Fighter in a regular three | 72 | 165 | 296 | 438 | 718 | 1,014 | 1,412 | 1,696 | 2,111 | 2,885 |
| Healer in a regular three | 16 | 49 | 185 | 353 | 639 | 878 | 1,210 | 1,458 | 1,844 | 2,549 |

- **These are higher than the table before 0.56, for two reasons.** That one was older than the hive, whose redjaws teach a lot. It also walked to the middle den of each kind in the whole region, and measured the hive as 11 km away. It now goes to the eight nearest, and into the hive by its mouth.
- **What 0.68 changed is the beginning.** After ten hours a Healer in mixed company is level with where they were, and 3% ahead after a year. In the first two hours they have 25 ranks and not 37. What a Healer learns by mending after a fight is not counted here, and it is worth most in just those hours ([measured](#a-first-evening-of-only-mending)). In 0.56 a Healer always alone had 469 after a year.
- **The frontier itself changes little.** Measured the same way, `main` without it gives a lone Fighter 384 and a lone Healer 473 ranks after a year, against 388 and 469 with it.
- **The first evening** brings a Fighter 55 to 70 ranks near home, and a lone Healer 54, but only about 16 to a Healer in a regular three.
- **Two years at five hours a week** is about 1,050 to 1,130 ranks in mixed company. Someone always alone is near 510 as a Fighter and 620 as a Healer, so company is worth about twice as much without solo play ever stopping.
- **The two paths keep pace** within about 12% in mixed company from the first fifty hours on. In a regular three the Healer trails by a fifth at fifty hours, then by 11 to 14%.
- **The land we have lasts a group past 2,000 ranks,** thanks to the redjaw guards. A Healer always alone learns almost nothing after about 1,000.
- **A discipline at 1,000 to 1,500 ranks** ([class web](class-web-progression.md)) would take a regular three about one to three years at five hours a week, or half that at ten. The creator [chose to keep that range](decisions.md#creator-decision-disciplines-open-at-1000-to-1500-ranks) and to add other sources of experience later.
- **Sharing is not in the projection** and would not change a group's total. It moves experience between people.

## Instruction

**Until 0.38:** practice included invested and saved experience. A kill earned ceil(base × max(0, 1 − practice / teaching limit)). Base and limit were 12 and 180 for rats, 40 and 2,400 for bristlebacks. **Since 0.39** the limit is gone; see [what a kill teaches](#039--what-a-kill-teaches). Practice is still counted but only as a record. Rank r costs a cumulative 20 × r × (r + 1) per skill. Removing materials discards only unfinished progress and subtracts it so it can be earned again. Practice before choosing training is saved. Excess experience at the end of a set and all gains after exhaustion are discarded until activation. That waste does not advance diminishing returns.

See the [teacher list](player-guide.md#training) and [coefficients](../game/data/teachers.json). Fitness divides one rank evenly among the six physical skills and caps at seven lessons (1,120 practice). Vanguard divides 1.05 across the same skills. Aim reduces misses and draws the trial bow sooner, Dodge increases evasion and Force increases the chance of an extra point on a hit. Capacity gains do not refill resources.

The [community RankCounter adaptation credited to Gorvin](https://github.com/maxtraxv3/Macros/blob/200606f0a7c3e3a3025c0ce742488afab0e4298b/clanlord%20apps/RankCounter/RankCounter31/main.py#L1622-L1646) splits Eva among several attributes and Anan between healing speed and Spirit recovery. Our own Stewardship weights are 0.35 Spirit, 0.35 Flow, 0.20 Mending and 0.15 Endurance. What a rank adds is in the [0.48 table](#every-rank-helps-each-a-little-less).

Sella tends the well. Her dialogue and the ring shortcut use the same local recovery, ten Health per second within 2.75 m, interrupted by steering or pursuit. No offline ticks. Portable care arrived in 0.33. E while fallen explicitly returns with 25 Health and full Balance, at the price below.

## 0.42.2 · Training near home

The two sheds each have three grey rats and one brown rat. Both reuse the rodent mesh. Grey rats notice you inside 1.85 m. Brown rats charge from 6.2 m and lower the chance of evading a bite by 5.5 percentage points. The brown rat has one extra Health. A longer pause between its bites gives a new player time for the third swing.

Grey and brown rats teach 40 and 60 practice respectively, fading over the last five ranks before 60 and 80 total ranks. This applies to direct and shared practice. Count completed ranks plus the ranks saved practice would buy in one skill. Keep that total as a floor when untraining. The player sees the usual kill messages. These limits are tuning for the sheds only. Bram’s Fitness and Renewal top out at 32 ranks together. Ena offers Endurance to Travellers in sets that fit either profession.

**Replaced in 0.48** by [one measure of standing](#one-measure-of-standing). Previously even the strongest wild creature stopped teaching at standing 23. To leave a next step after the sheds, prey with lesson 10 or higher now evaluate standing above 10 as `10 + 3 × ln(1 + (standing − 10) / 3)` before applying the usual reward curve. This extends their usefulness for existing veterans too. Teacher requirements and the restriction on sharing with beginners still use the original standing. Watch the jump in difficulty from the sheds to the few creatures that can still teach a heavily trained Traveller.

## 0.42.1 · Practice and group play

Ommet’s first untraining of 2,080 invested practice leaves 1,456. The first Poise set takes 600. The other 856 survive saving and can pay for another set. Only new gains can overflow. A partial rank made redundant by a blend or earlier curriculum returns to the reserve. Varn checks completed training. Creature rewards still account for saved practice and the standing preserved by untraining.

Current local limits are Pathfinding 2, Fury 5, Challenge 10, Reach 12, Surge 14 and Renewal 25. Tidewalking contributes to the effective limits for Pathfinding and Renewal. Previously finished ranks remain on record. Fury stops charging Health at the same point its benefit ends.

**Helping.** Challenge must redirect an active pursuit away from a connected companion and take the attack within three seconds. A dodge counts. A substantial bite opens a claim on eight Health of effective care. Each point can be assigned once, in creature roster order. When the eight are restored, helpers who supplied at least four each qualify. Circle uses what actually reached each secondary patient. The existing ten-second and nine-metre limits at the kill still apply.

**The group experiment as it was in 0.42.1.** The 0.48 results are in [playtesting](playtesting.md#048--growing-over-years). Each Fighter has Fitness 6. Both Healers have Fitness 2, Renewal 3, Spirit 2, Reach 2 and Mending 3. The specialist adds Raising 4. This measures the value of adding those lessons, with a larger total investment. The test isolates two dens and sets spawn seeds before choosing the approach. Each row uses 40 server simulations with the same starting lines and a 150-second limit. Compare within this table. The older results below used different builds and starting points.

| Group (40 seeds each) | against | won, nobody departed | won, someone departed | lost | raises | clean wins where both Fighters learned |
|---|---|---:|---:|---:|---:|---:|
| Two Fighters | the Holt hounds | 0 | 37 | 3 | 0 | 0 |
| Two Fighters | a plain mossback | 7 | 33 | 0 | 0 | 0 |
| Two Fighters and a Healer without Raising | the Holt hounds | 2 | 37 | 1 | 2 | 2 |
| Two Fighters and a Healer without Raising | a plain mossback | 17 | 23 | 0 | 0 | 0 |
| Two Fighters and a Healer with Raising | the Holt hounds | 40 | 0 | 0 | 46 | 39 |
| Two Fighters and a Healer with Raising | a plain mossback | 40 | 0 | 0 | 8 | 8 |

**Position and equipment.** In the optional formation experiment both Fighters approached the nearest enemy directly or aimed 1.45 m to opposite sides before closing in. All runs with a raising Healer ended cleanly. These are mean seconds until the party finished, including time spent raising fallen companions.

| Encounter | Direct | Direct with heavy hilts | Flanking | Flanking with heavy hilts |
| --- | ---: | ---: | ---: | ---: |
| Holt hounds | 15.9 | 16.7 | 7.3 | 8.7 |
| Plain mossback | 16.8 | 19.9 | 6.1 | 6.6 |

Against the mossback, both Fighters learned in 8/40 direct runs and 40/40 when flanking with ordinary grips. With heavy hilts the counts were 13/40 and 40/40. Try changing approach first when a companion struggles to reach the creature.

Bram’s loan is free and reversible. At 95% Balance or higher a landed swing deals two damage, capped at the normal double blow. Every swing costs six additional Balance. This saves a swing against a two-Health stoat, but the longer group fights above took more time. Watch whether players find the opening worth the cost before adding further fittings. The surf hound also gets a 1.1-second evasion window after biting. Aim reduces that extra chance to evade from 35% to 8.75% at three effective ranks.

## 0.40 · Teachers, raising and untraining

Prototype tuning; the reasons are in [decisions](decisions.md#040--teachers-and-a-shared-discovery) and every teacher's numbers on the creator-only [teachers page](teachers.md). Values in [teachers.json](../game/data/teachers.json).

- **Standing for wide builds** (replaced in 0.48). The gentle skills (Renewal, Spirit, Flow, Mending, Solace, Stewardship, Reach, Surge, Circle, Raising, Wellspring, Pathfinding) count by their weights until together they reach 2 (`gentle_from`), then by 2 + 2.5 × ln(1 + excess ÷ 2.5) (`gentle_scale`). A Healer with five ranks in each of ten healing skills stands at about 5 (8 uncompressed), so bristlebacks still teach them. Attack and defence skills count as before. New weights: Reach, Surge, Circle and Raising 0.15; Wellspring 0.2; Pathfinding 0.1; Tidewalking 0.4; Challenge 0.5; Houndlore 0.6; Fury 1.
- **Saved experience** (eight skills since 0.48) counts as the ranks it would buy spread over two skills (`unspent_split` 2), times two. 80 saved now counts like two first ranks (standing 2), as spending it would. This is why the first hour moved from rats to bristlebacks a little sooner (table above).
- **Untraining** (Ommet): all lesson experience returns as saved experience less 30% the first time, 10% more each later time, at most 60% (`lost`, `lost_more`, `lost_most`), for 15 glints (`price`). What is lost is also taken off practice, so the record stays consistent. Creatures go on judging the traveller by the standing they had when unpicked (`seasoned`, kept in the save), so unpicking never makes weak creatures teach again. Debt is untouched.
- **Raising.** Depth = the felling blow + 4 per minute lain, at most 60. One Healer's reach = 14 + 4 × Raising + 0.5 × Mending (Wellspring gives 0.25 Raising per rank). Healers pressing within 0.6 s add 60% of each other's reach beyond the strongest. A raise costs 32 Spirit + 0.5 per point of depth beyond 14. The fallen see whether any equipped Healer within 24 m could reach them, alone or together.

**A small group at the forest edge.** Generated by `tests/group.gd`: scripted bots on the real server, 40 seeds per row, 150 seconds each. Fighters have Fitness 4 and Vanguard 2. The Healer has Fitness 2, Renewal 3, Spirit 2 and Reach 2, and with Raising also Raising 4 and Mending 2. The Healer heals anyone below about 60% Health while keeping enough Spirit back for a raise, and raises anyone down first. The fallen wait while a Healer near could raise them and depart when told nobody could. *Won, nobody departed* means every creature fell and the whole group is standing at the end; *lost* means everyone fell or the creatures were still standing after 150 seconds. Some randomness in the server is not seeded, so a rerun moves each number by a few.

| Group (40 seeds each) | against | won, nobody departed | won, someone departed | lost | raises |
|---|---|---:|---:|---:|---:|
| Two Fighters | the Holt hounds | 13 | 7 | 20 | 0 |
| Two Fighters | a plain mossback | 6 | 34 | 0 | 0 |
| Two Fighters and a Healer without Raising | the Holt hounds | 17 | 20 | 3 | 1 |
| Two Fighters and a Healer without Raising | a plain mossback | 18 | 22 | 0 | 0 |
| Two Fighters and a Healer with Raising | the Holt hounds | 29 | 10 | 1 | 7 |
| Two Fighters and a Healer with Raising | a plain mossback | 39 | 1 | 0 | 5 |

Over three full runs while tuning, the Healer with Raising brought the whole group home from the hounds 25 to 29 times in 40 (none: 13 to 16) and from the mossback 39 to 40 times (none: 4 to 6). No creature or healing number was changed for this; the difference comes from Raising and from the fallen waiting instead of departing. The test fails if a raising Healer does not bring more groups home than no Healer, loses more often, wins against the hounds fewer than 24 times in 40, or raises no more than a plain Healer.

## 0.39 · What a kill teaches

Prototype tuning, replacing the fixed practice limit with the creator's original rule. Implemented in [training.gd](../game/training.gd) (`standing`, `teaching`, `reaching`) and [wardrobe.gd](../game/wardrobe.gd) (`gain_for`, `kill_line`, `share_of`). Values in [teachers.json](../game/data/teachers.json) `standing`.

- **Combat standing** (hidden, server only; [replaced in 0.48](#one-measure-of-standing)) = the sum over skills of completed rank × weight, plus the rank that saved, untrained experience would buy. Weights: Fitness, Vanguard, Aim and Force 1; Poise 0.6; Footwork, Dodge and Endurance 0.5; Renewal and Stewardship 0.2; Spirit, Flow, Mending and Solace 0.15. A fighter outgrows creatures fastest, a guard more slowly, a Healer slowest.
- **Lesson level** (hidden) is set for each creature variant in [creatures.json](../game/data/creatures.json): 0 for the granary rat up to 25 for the elder mossback and Old Marrow (20 for the elder before 0.56). The Redjaw Queen, the old bear and the bull moose stand at 24.
- **Gain** = the creature's xp × teaching, rounded. The gap is standing − lesson.
  - At or below the creature (gap ≤ 0): full, plus 5% for each level the creature is above you, at most 25% more (`above_per_rank`, `above_most`).
  - Above it: fading smoothly (smoothstep) to nothing at 3 levels past it (`fade_over`).
- **The log line**, from creatures.json `kill_lines`: "You defeat the {name}." while a kill teaches at least a third (`little_below` 0.34), "You defeat the {name}. It had little left to teach you." below that, and "You slaughter the {name}." when it teaches nothing. No numbers.
- **Shared gain.** The sharer's own gain (judged by the sharer's standing) × 10% × the recipient's *reach*, paid as before to up to five companions. Reach is the creature's teaching for the recipient, never above full, and it fades from 1 to 0 as the creature stands 6 to 10 levels above the recipient (`share_from`, `share_to`). So a veteran who slaughters something shares nothing, and what still teaches a veteran is too far above a newcomer to carry them. A Healer who never strikes still learns from shares and from support credit (their own full gain judged by their own standing). Departure debt takes its cut first from anything that arrives.
- **Ceiling** (as it was in 0.39). Nothing in the world teaches past a standing of about 23 (the elder mossback, lesson 20, fades out 3 levels past). That is the practical ceiling until more land exists. A traveller at 0.38's old cap (Fitness 7 and Vanguard 7, standing 14) still has gloam hounds, lichen mossbacks and the elder to learn from, all in the forest and too strong to face alone.

**Kills to the next rank** for a few builds, regenerated in 0.48. Generated by `tests/pace.gd` from the live data, not by hand: rerun it after changing creatures.json or teachers.json and paste its output here. A dash means the creature teaches that build nothing. Each build has nothing saved and nothing in training beyond the next rank.

| Build, training for the next rank in | granary rat | field hare | shingle crab | reed stoat | bristleback | pale bristleback | grey strider | holt hound | mossback | gloam hound | lichen mossback | elder mossback |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| A fresh traveller → Fitness 1 | 4 | 3 | 2 | 2 | 1 | 1 | 2 | 1 | 1 | 1 | 1 | 1 |
| Fighter, Fitness 3 → Fitness 4 | 16 | 10 | 7 | 7 | 4 | 3 | 5 | 3 | 2 | 2 | 1 | 1 |
| Fighter, Fitness 5 and Vanguard 3 → Vanguard 4 | 32 | 10 | 7 | 7 | 4 | 3 | 5 | 3 | 2 | 2 | 1 | 1 |
| Guard, Fitness 3 and Poise 5 → Poise 6 | 35 | 15 | 11 | 11 | 6 | 4 | 7 | 4 | 3 | 2 | 2 | 1 |
| Healer, Fitness 2 and Renewal 5 → Renewal 6 | 24 | 15 | 10 | 10 | 5 | 4 | 7 | 4 | 3 | 2 | 2 | 1 |
| At 0.38's old cap, Fitness 7 and Vanguard 7 → Vanguard 8 | — | 30 | 15 | 15 | 8 | 5 | 9 | 5 | 3 | 3 | 2 | 1 |
| Healer, five ranks in each of ten healing skills → Spirit 6 | — | 80 | 16 | 12 | 6 | 4 | 8 | 4 | 3 | 2 | 2 | 1 |
| Fighter, Fitness 5, Vanguard 3, Challenge 3 and Fury 2 → Fury 3 | 60 | 9 | 6 | 6 | 3 | 2 | 4 | 2 | 2 | 1 | 1 | 1 |
| Wanderer, Fitness 3, Pathfinding 4 and Tidewalking 4 → Tidewalking 5 | 29 | 13 | 9 | 9 | 5 | 4 | 6 | 3 | 2 | 2 | 1 | 1 |
| Fighter of a hundred ranks → Force 16 | — | — | — | 214 | 43 | 12 | 23 | 10 | 7 | 6 | 3 | 2 |
| Healer of a hundred ranks → Mending 15 | — | — | — | 55 | 19 | 11 | 20 | 10 | 6 | 5 | 3 | 2 |
| Fighter of three hundred → Force 43 | — | — | — | — | — | — | — | 33 | 34 | 15 | 9 | 4 |
| Fighter of a thousand → Force 141 | — | — | — | — | — | — | — | — | — | 76 | 34 | 12 |

**The way to the fort**, same script (0.48, measured again for 0.56). Total ranks over every skill, for somebody who always trains the cheapest skill next and hunts whatever teaches them most, among creatures with ten or more dens on the Pebblewick side of Chum's Toll, the hive included. The test fails if either path stops before the toll's number. It counts kills only. It doesn't fight them, and it leaves out walking, waiting, falling and shared practice, so [the projected years](#ranks-over-years-of-play) are the better guide to how long it takes.

| Kills to this many ranks | 100 | 200 | 300 | 400 | 500 | 700 |
|---|---|---|---|---|---|---|
| Fighter | 59 | 249 | 595 | 1,119 | 1,827 | 3,867 |
| Healer | 53 | 207 | 506 | 974 | 1,618 | 3,466 |

**The first hour**, same script: a fresh traveller who kills rats until they stop teaching well and then bristlebacks, against the 0.38 rule. The test fails if the first rank or three takes more than 30% more or less effort. Since 0.48 granary rats teach through the first three ranks instead of running out during them, so a newcomer moves on when they choose to.

| A fresh traveller, rats then bristlebacks | to 40 | to 120 | to 240 |
|---|---|---|---|
| 0.38 kills (rats + bristlebacks) | 4 (4 + 0) | 10 (10 + 0) | 17 (15 + 2) |
| Now kills (rats + bristlebacks) | 4 (4 + 0) | 11 (11 + 0) | 24 (24 + 0) |
| 0.38 blows | 4 | 10 | 25 |
| Now blows | 4 | 11 | 24 |

Experience 40, 120 and 240 buy the first three Fitness ranks.

## Going to ground

Prototype tuning, in [earth.json](../game/data/earth.json) `price`. It takes the place of the font's price of 0.38a. A Healer's raise costs nothing. Going to ground adds hidden debt, and every later gain pays that first, before a lesson or saved practice. Finished lessons are never taken.

| Value | Now | Meaning |
| --- | ---: | --- |
| `first` | 0.5 | Ranks owed for the first time |
| `second`, `less` | 1, 0.9 | For the second, and each one after it a tenth less than the one before |
| `most` | 10 | The most that can be owed at once |
| `hours` | 10 | Hours of play until whatever is left has worn off, however little is learned. They begin again each time. A minute without doing anything isn't play |
| `newcomer` | 40 | The least a rank counts as, for somebody with nothing trained |

A rank is the next lesson in what they train, or in what they know best: 40 × (r + 1) at rank r. So it grows with them. *Calculated, in ranks:* once 0.5, twice 1.5, three times 2.4, five times 3.9, ten times 6.6, twenty times 9.1. It counts as the first time again when the star has gone out, after two nights. What is owed stays owed.

## 0.32 · Shared ownership

The [server](multiplayer.md) reuses these prices and lessons. Each eligible participant learns independently at the existing diminishing rate. Roll for one shared bundle per kill. The first valid gather takes it, regardless of who struck the last blow. The wage remains once per character. Floor bundles last 90 seconds or until server shutdown.

## 0.34 · Continuous moonstone care

**The Spirit, the rates and the first eight Health of a new Healer changed in 0.68,** see [a new Healer begins small](#068--a-new-healer-begins-small). How the hand works did not.

These rates are prototype tuning. Press toward an injured companion within 0.92 m for 0.38 seconds. Active steering must reach 18% and point within about 31°. Coasting ends ally care. Click Mend self or press 5 to independently toggle self-care until full or out of Spirit.

| Per second at full flow | Companion Health | Healer Health, net | Spirit spent |
| --- | ---: | ---: | ---: |
| Sella’s well on the visitor | — | +10 | 0 |
| Companion only | +5 | −0.5 | 6 |
| Self only | — | +4 | 3.2 |
| Both | +5 | +3 | 9.2 |

While both run, spend 1 Health per second and recover 4. Charge only for actual healing and double the toll only during overlap. Give the companion priority on the last fraction of Spirit. Preserve one Health. After three seconds without payment, regain four Spirit per second while alive. Rejoining preserves that delay. Sella’s hand is repeatable private practice with real costs and no experience.

A light rescue still restores 20 for 32 Spirit and five Health as one payment. The Spirit notch marks this reserve. A final blow after guard and exposure of at most 14 qualifies, even if only one Health remained. Older fallen records without damage qualify. Severe cases still have E. No advanced rescue or departure tax yet.

Accumulate actual healing by helper against a recent substantial bite. A bite must take at least eight Health and be within ten seconds. Eight restored Health earns a place in the spider’s contributor ledger. Consume that opportunity on qualification or full recovery. The ordinary death, time, range and diminishing checks apply. Healing and striking the same spider give one award in total. The finisher rolls once.

## 0.34 · Experimental training curve

Count all completed ranks as r. Set growth to r / (100 + r). A Traveller retains the original 31 Balance cost and 12 per second. Fighter costs 29 and recovers 15 + 4 × growth. Healer costs 32 + 26 × growth and recovers 12. At 100 combined ranks that means a 45 cost, with no breakpoint or cap on ranks. These are base values before skill bonuses. The current animals run out of teaching far earlier, so the long curve is a fixture check only. Existing practice counts toward initiation even before allocating it.
