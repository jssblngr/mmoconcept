# The Clearing · Economy and training · 0.43.0 (unchanged since 0.42.2)

All numbers are prototype values. Since 0.38a they live in plain text: [creatures](../game/data/creatures.json), [items, shops and prices](../game/data/items.json), [teachers and ranks](../game/data/teachers.json) and [residents](../game/data/residents.json). See [editing the data files](data-files.md). The rules that use them are in [encounter](../game/encounter.gd), [character ledger](../game/wardrobe.gd) and [training](../game/training.gd). Preserve existing possessions, including the old trophies. Do not put clothing back on animals.

| Source | Outcome | Purpose |
| --- | --- | --- |
| Granary rat | 9% one sun barley, otherwise empty | Nib pays two brass glints for grain for the kettle |
| Mill rat or vicious rat | 12% one sun barley | Both count toward Orris’s first wage |
| Bristleback | 22% one dusk silk, otherwise empty | Nib pays four for sieve thread |
| 0.39 creatures | Hare pelt, shell, stoat fur, quill, hound hide or scute, 20–60% per kill | Nib pays 1, 1, 2, 2, 3 and 4. Raw things kept for the later Makers milestone |
| Orris | Three glints once after three rats, even before meeting him | One first purchase independent of luck |
| Tarn in Gullcross | Madder shirt, oat pants and surf boots for one glint each | One set costs the first inn payment |
| Iri and Vey | One Ember mantle if unowned, plus access to mantle stock at Vey and Ula | Return with the dye secret |
| Vey | Fern mantle for three or Tidekeeper’s cape for six | Appearance, mutually exclusive mantle slot |
| Nib | Bristle circlet for five | Appearance, head slot |
| Special merchant | Nine for an exclusive cut | Save and explore |

A glint is a stamped brass flake. New purse starts empty. Nib buys one unit per click. Stock is infinite, wearables unique and nonrefundable. No creature coins. Expected gross income per kill after the initial payment is 0.18 or 0.88 glints assuming every bundle is collected and sold. Five rats have about a 62% chance of no barley. Deliberately test that dry run. Depositing one reward per ordinary kill would undermine scarcity. The payment covers old travelers too, counting only kills since migration. No crafting, recurring stipend, player exchange, floor persistence or harvesting skill yet. Test player demand before adding stronger currency sources.

## Instruction

**Until 0.38:** practice included invested and saved experience. A kill earned ceil(base × max(0, 1 − practice / teaching limit)). Base and limit were 12 and 180 for rats, 40 and 2,400 for bristlebacks. **Since 0.39** the limit is gone; see [what a kill teaches](#039--what-a-kill-teaches). Practice is still counted but only as a record. Rank r costs a cumulative 20 × r × (r + 1) per skill. Removing materials discards only unfinished progress and subtracts it so it can be earned again. Practice before choosing training is saved. Excess experience at the end of a set and all gains after exhaustion are discarded until activation. That waste does not advance diminishing returns.

See the [teacher list](player-guide.md#training) and [coefficients](../game/data/teachers.json). Fitness divides one rank evenly among the six physical skills and caps at seven lessons (1,120 practice). Vanguard divides 1.05 across the same skills. Endurance adds 8 Health, Poise adds 6 Balance and Footwork adds 0.6 Balance per second. Aim reduces misses, Dodge increases evasion and Force increases the chance of an extra point on a hit. Capacity gains do not refill resources.

The [community RankCounter adaptation credited to Gorvin](https://github.com/maxtraxv3/Macros/blob/200606f0a7c3e3a3025c0ce742488afab0e4298b/clanlord%20apps/RankCounter/RankCounter31/main.py#L1622-L1646) splits Eva among several attributes and Anan between healing speed and Spirit recovery. Our own Stewardship weights are 0.35 Spirit, 0.35 Flow, 0.20 Mending and 0.15 Endurance. One full specialist rank grants 8 Spirit, 0.25 Spirit per second or 8% of base healing speed respectively. Solace independently adds 8% of base self-care speed. Mending tops out at four times base speed to keep concurrent care affordable. Renewal adds 0.01 Health per second per rank up to 0.25 per second while alive.

Sella tends the well. Her dialogue and the ring shortcut use the same local recovery, ten Health per second within 2.75 m, interrupted by steering or pursuit. No offline ticks. Portable care arrived in 0.33. E while fallen explicitly returns with 25 Health and full Balance, at the price below.

## 0.42.2 · Training near home

The two sheds each have three grey rats and one brown rat. Both reuse the rodent mesh. Grey rats notice you inside 1.85 m. Brown rats charge from 6.2 m and lower the chance of evading a bite by 5.5 percentage points. The brown rat has one extra Health. A longer pause between its bites gives a new player time for the third swing.

Grey and brown rats teach 40 and 60 practice respectively, fading over the last five ranks before 60 and 80 total ranks. This applies to direct and shared practice. Count completed ranks plus the ranks saved practice would buy in one skill. Keep that total as a floor when untraining. The player sees the usual kill messages. These limits are tuning for the sheds only. Bram’s Fitness and Renewal top out at 32 ranks together. Ena offers Endurance to Travellers in sets that fit either profession.

Previously even the strongest wild creature stopped teaching at standing 23. To leave a next step after the sheds, prey with lesson 10 or higher now evaluate standing above 10 as `10 + 3 × ln(1 + (standing − 10) / 3)` before applying the usual reward curve. This extends their usefulness for existing veterans too. Teacher requirements and the restriction on sharing with beginners still use the original standing. Watch the jump in difficulty from the sheds to the few creatures that can still teach a heavily trained Traveller.

## 0.42.1 · Practice and group play

Ommet’s first untraining of 2,080 invested practice leaves 1,456. The first Poise set takes 600. The other 856 survive saving and can pay for another set. Only new gains can overflow. A partial rank made redundant by a blend or earlier curriculum returns to the reserve. Varn checks completed training. Creature rewards still account for saved practice and the standing preserved by untraining.

Current local limits are Pathfinding 2, Fury 5, Challenge 10, Reach 12, Surge 14 and Renewal 25. Tidewalking contributes to the effective limits for Pathfinding and Renewal. Previously finished ranks remain on record. Fury stops charging Health at the same point its benefit ends.

**Helping.** Challenge must redirect an active pursuit away from a connected companion and take the attack within three seconds. A dodge counts. A substantial bite opens a claim on eight Health of effective care. Each point can be assigned once, in creature roster order. When the eight are restored, helpers who supplied at least four each qualify. Circle uses what actually reached each secondary patient. The existing ten-second and nine-metre limits at the kill still apply.

**Current group experiment.** Each Fighter has Fitness 6. Both Healers have Fitness 2, Renewal 3, Spirit 2, Reach 2 and Mending 3. The specialist adds Raising 4. This measures the value of adding those lessons, with a larger total investment. The test isolates two dens and sets spawn seeds before choosing the approach. Each row uses 40 server simulations with the same starting lines and a 150-second limit. Compare within this table. The older results below used different builds and starting points.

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

- **Standing for wide builds.** The gentle skills (Renewal, Spirit, Flow, Mending, Solace, Stewardship, Reach, Surge, Circle, Raising, Wellspring, Pathfinding) count by their weights until together they reach 2 (`gentle_from`), then by 2 + 2.5 × ln(1 + excess ÷ 2.5) (`gentle_scale`). A Healer with five ranks in each of ten healing skills stands at about 5 (8 uncompressed), so bristlebacks still teach them. Attack and defence skills count as before. New weights: Reach, Surge, Circle and Raising 0.15; Wellspring 0.2; Pathfinding 0.1; Tidewalking 0.4; Challenge 0.5; Houndlore 0.6; Fury 1.
- **Saved experience** counts as the ranks it would buy spread over two skills (`unspent_split` 2), times two. 80 saved now counts like two first ranks (standing 2), as spending it would. This is why the first hour moved from rats to bristlebacks a little sooner (table above).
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

- **Combat standing** (hidden, server only) = the sum over skills of completed rank × weight, plus the rank that saved, untrained experience would buy. Weights: Fitness, Vanguard, Aim and Force 1; Poise 0.6; Footwork, Dodge and Endurance 0.5; Renewal and Stewardship 0.2; Spirit, Flow, Mending and Solace 0.15. A fighter outgrows creatures fastest, a guard more slowly, a Healer slowest.
- **Lesson level** (hidden) is set for each creature variant in [creatures.json](../game/data/creatures.json): 0 for the granary rat up to 25 for the elder mossback and Old Marrow.
- **Gain** = the creature's xp × teaching, rounded. The gap is standing − lesson.
  - At or below the creature (gap ≤ 0): full, plus 5% for each level the creature is above you, at most 25% more (`above_per_rank`, `above_most`).
  - Above it: fading smoothly (smoothstep) to nothing at 3 levels past it (`fade_over`).
- **The log line**, from creatures.json `kill_lines`: "You defeat the {name}." while a kill teaches at least a third (`little_below` 0.34), "You defeat the {name}. It had little left to teach you." below that, and "You slaughter the {name}." when it teaches nothing. No numbers.
- **Shared gain.** The sharer's own gain (judged by the sharer's standing) × 10% × the recipient's *reach*, paid as before to up to five companions. Reach is the creature's teaching for the recipient, never above full, and it fades from 1 to 0 as the creature stands 6 to 10 levels above the recipient (`share_from`, `share_to`). So a veteran who slaughters something shares nothing, and what still teaches a veteran is too far above a newcomer to carry them. A Healer who never strikes still learns from shares and from support credit (their own full gain judged by their own standing). Departure debt takes its cut first from anything that arrives.
- **Ceiling.** Standing above 10 counts for less and less against creatures of lesson 10 or more, so the elder mossback and Old Marrow (lesson 25) teach a little up to a standing of about 1,200. Until 0.48 the highest lesson was 20, which ended at about 235 and stopped a Fighter near 345 ranks. A traveller at 0.38's old cap (Fitness 7 and Vanguard 7, standing 14) still has gloam hounds, lichen mossbacks and the elder to learn from, all in the forest and too strong to face alone.

**Kills to the next rank** for a few builds (the last three rows added in 0.40). Generated by `tests/pace.gd` from the live data, not by hand: rerun it after changing creatures.json or teachers.json and paste its output here. A dash means the creature teaches that build nothing. Each build has nothing saved and nothing in training beyond the next rank.

| Build, training for the next rank in | granary rat | field hare | shingle crab | reed stoat | bristleback | pale bristleback | grey strider | holt hound | mossback | gloam hound | lichen mossback | elder mossback |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| A fresh traveller → Fitness 1 | 4 | 3 | 2 | 2 | 1 | 1 | 2 | 1 | 1 | 1 | 1 | 1 |
| Fighter, Fitness 3 → Fitness 4 | — | 20 | 8 | 8 | 4 | 3 | 5 | 3 | 2 | 2 | 1 | 1 |
| Fighter, Fitness 5 and Vanguard 3 → Vanguard 4 | — | — | — | — | — | 4 | 11 | 3 | 2 | 2 | 1 | 1 |
| Guard, Fitness 3 and Poise 5 → Poise 6 | — | — | — | 24 | 8 | 5 | 8 | 4 | 3 | 3 | 2 | 1 |
| Healer, Fitness 2 and Renewal 5 → Renewal 6 | — | 30 | 12 | 11 | 6 | 4 | 7 | 4 | 3 | 3 | 2 | 1 |
| At 0.38's old cap, Fitness 7 and Vanguard 7 → Vanguard 8 | — | — | — | — | — | — | — | 107 | — | 4 | 3 | 2 |
| Healer, five ranks in each of ten healing skills → Spirit 6 | — | — | 240 | 14 | 6 | 5 | 8 | 4 | 3 | 3 | 2 | 1 |
| Fighter, Fitness 5, Vanguard 3, Challenge 3 and Fury 2 → Fury 3 | — | — | — | — | — | — | — | 4 | 18 | 2 | 1 | 1 |
| Wanderer, Fitness 3, Pathfinding 4 and Tidewalking 4 → Tidewalking 5 | — | — | 100 | 11 | 5 | 4 | 7 | 3 | 2 | 2 | 2 | 1 |

**The way to the fort**, same script (0.48). Total ranks over every skill, for somebody who always trains the cheapest skill next and hunts whatever teaches them most, among creatures with ten or more dens on the Pebblewick side of Chum's Toll. The test fails if either path stops before the toll's number. It counts kills only. It doesn't fight them, and it leaves out walking, waiting, falling and shared practice.

| Kills to this many ranks | 100 | 200 | 300 | 400 | 500 | 700 |
|---|---|---|---|---|---|---|
| Fighter | 59 | 245 | 614 | 1,192 | 1,986 | 4,261 |
| Healer | 53 | 198 | 494 | 950 | 1,570 | 3,318 |

**The first hour**, same script: a fresh traveller who kills rats until they stop teaching well and then bristlebacks, against the 0.38 rule. The test fails if the current rule is more than 30% faster or slower. Regenerated in 0.40 (the row was “0.39” before; 0.39 took 4, 12 and 15 kills and 4, 12 and 27 blows).

| A fresh traveller, rats then bristlebacks | to 40 | to 120 | to 240 |
|---|---|---|---|
| 0.38 kills (rats + bristlebacks) | 4 (4 + 0) | 10 (10 + 0) | 17 (15 + 2) |
| Now kills (rats + bristlebacks) | 4 (4 + 0) | 8 (7 + 1) | 11 (7 + 4) |
| 0.38 blows | 4 | 10 | 25 |
| Now blows | 4 | 12 | 27 |

Experience 40, 120 and 240 buy the first three Fitness ranks.

## 0.38a · Departure

Prototype tuning. Departing (E while fallen) adds hidden debt. A Healer's raise adds none. Later gains pay the debt before anything reaches a lesson, saved practice or the exhausted-set waste. Paying it does not advance practice (which since 0.39 is only a record). Completed lessons are never touched.

| Value in [teachers.json](../game/data/teachers.json) `departure` | Now | Meaning |
| --- | ---: | --- |
| `fraction_of_next_lesson` | 0.5 | One departure owes this share of the next lesson in the skill in training, or in the most advanced skill. 0 turns the cost off. |
| `untrained` | 12 | Owed by a traveller with nothing trained and nothing in training. Also their cap. 0 makes it free for them. |
| `cap_in_lessons` | 1 | The most that can be owed, in next lessons. 0 turns the cost off. |

The next lesson at rank r costs 40 × (r + 1). Examples: training a first Fitness lesson, one departure owes 20 (about two fresh rats) and the cap is 40. At rank 4 it owes 100 (two and a half fresh bristlebacks) and the cap is 200. The amount is rounded to a whole number. A departure never lowers an existing debt. Shares come from the earner's gross gain; an incoming share pays the recipient's debt first. The player sees one line on departing and another once the debt is paid, never a number.

## 0.32 · Shared ownership

The [server](multiplayer.md) reuses these prices and lessons. Each eligible participant learns independently at the existing diminishing rate. Roll for one shared bundle per kill. The first valid gather takes it, regardless of who struck the last blow. The wage remains once per character. Floor bundles last 90 seconds or until server shutdown.

## 0.34 · Continuous moonstone care

These rates are prototype tuning. Press toward an injured companion within 0.92 m for 0.38 seconds. Active steering must reach 18% and point within about 31°. Coasting ends ally care. Click Mend self or press M to independently toggle self-care until full or out of Spirit.

| Per second at full flow | Companion Health | Healer Health, net | Spirit spent |
| --- | ---: | ---: | ---: |
| Sella’s well on the visitor | — | +10 | 0 |
| Companion only | +5 | −0.5 | 6 |
| Self only | — | +3 | 6.6 |
| Both | +5 | +2 | 12.6 |

While both run, spend 1 Health per second and recover 3. Charge only for actual healing and double the toll only during overlap. Give the companion priority on the last fraction of Spirit. Preserve one Health. After three seconds without payment, regain four Spirit per second while alive. Rejoining preserves that delay. Sella’s hand is repeatable private practice with real costs and no experience.

A light rescue still restores 20 for 32 Spirit and five Health as one payment. The Spirit notch marks this reserve. A final blow after guard and exposure of at most 14 qualifies, even if only one Health remained. Older fallen records without damage qualify. Severe cases still have E. No advanced rescue or departure tax yet.

Accumulate actual healing by helper against a recent substantial bite. A bite must take at least eight Health and be within ten seconds. Eight restored Health earns a place in the spider’s contributor ledger. Consume that opportunity on qualification or full recovery. The ordinary death, time, range and diminishing checks apply. Healing and striking the same spider give one award in total. The finisher rolls once.

## 0.34 · Experimental training curve

Count all completed ranks as r. Set growth to r / (100 + r). A Traveller retains the original 31 Balance cost and 12 per second. Fighter costs 29 and recovers 15 + 4 × growth. Healer costs 32 + 26 × growth and recovers 12. At 100 combined ranks that means a 45 cost, with no breakpoint or cap on ranks. These are base values before skill bonuses. The current animals run out of teaching far earlier, so the long curve is a fixture check only. Existing practice counts toward initiation even before allocating it.
