# Kettlewick and Gullcross tuning · 0.38a

All numbers are prototype values. Since 0.38a they live in plain text: [creatures](../game/data/creatures.json), [items, shops and prices](../game/data/items.json), [teachers and ranks](../game/data/teachers.json) and [residents](../game/data/residents.json). See [editing the data files](data-files.md). The rules that use them are in [encounter](../game/encounter.gd), [character ledger](../game/wardrobe.gd) and [training](../game/training.gd). Preserve existing possessions, including the old trophies. Do not put clothing back on animals.

| Source | Outcome | Purpose |
| --- | --- | --- |
| Granary rat | 9% one sun barley, otherwise empty | Nib pays two brass glints for grain for the kettle |
| Bristleback | 22% one dusk silk, otherwise empty | Nib pays four for sieve thread |
| Orris | Three glints once after three rats, even before meeting him | One first purchase independent of luck |
| Tarn in Gullcross | Madder shirt, oat pants and surf boots for one glint each | One set costs the first inn payment |
| Iri and Vey | One Ember mantle if unowned, plus access to mantle stock at Vey and Ula | Return with the dye secret |
| Vey | Fern mantle for three or Tidekeeper’s cape for six | Appearance, mutually exclusive mantle slot |
| Nib | Bristle circlet for five | Appearance, head slot |
| Special merchant | Nine for an exclusive cut | Save and explore |

A glint is a stamped brass flake. New purse starts empty. Nib buys one unit per click. Stock is infinite, wearables unique and nonrefundable. No creature coins. Expected gross income per kill after the initial payment is 0.18 or 0.88 glints assuming every bundle is collected and sold. Five rats have about a 62% chance of no barley. Deliberately test that dry run. Depositing one reward per ordinary kill would undermine scarcity. The payment covers old travelers too, counting only kills since migration. No crafting, recurring stipend, player exchange, floor persistence or harvesting skill yet. Test player demand before adding stronger currency sources.

## Instruction

Practice includes invested and saved experience. Earn ceil(base × max(0, 1 − practice / teaching limit)). Base and limit are 12 and 180 for rats, 40 and 2,400 for spiders. Rank r costs a cumulative 20 × r × (r + 1) per skill. Removing materials discards only unfinished progress and subtracts it so it can be earned again. Practice before choosing training is saved. Excess experience at the end of a set and all gains after exhaustion are discarded until activation. That waste does not advance diminishing returns.

See the [teacher list](player-guide.md#training) and [coefficients](../game/data/teachers.json). Fitness divides one rank evenly among the six physical skills and caps at seven lessons (1,120 practice). Vanguard divides 1.05 across the same skills. Endurance adds 8 Health, Poise adds 6 Balance and Footwork adds 0.6 Balance per second. Aim reduces misses, Dodge increases evasion and Force increases the chance of an extra point on a hit. Capacity gains do not refill resources.

The [community RankCounter adaptation credited to Gorvin](https://github.com/maxtraxv3/Macros/blob/200606f0a7c3e3a3025c0ce742488afab0e4298b/clanlord%20apps/RankCounter/RankCounter31/main.py#L1622-L1646) splits Eva among several attributes and Anan between healing speed and Spirit recovery. Our own Stewardship weights are 0.35 Spirit, 0.35 Flow, 0.20 Mending and 0.15 Endurance. One full specialist rank grants 8 Spirit, 0.25 Spirit per second or 8% of base healing speed respectively. Solace independently adds 8% of base self-care speed. Mending tops out at four times base speed to keep concurrent care affordable. Renewal adds 0.01 Health per second per rank up to 0.25 per second while alive.

Sella tends the well. Her dialogue and the ring shortcut use the same local recovery, ten Health per second within 2.75 m, interrupted by steering or pursuit. No offline ticks. Portable care arrived in 0.33. E while fallen explicitly returns with 25 Health and full Balance, at the price below.

## 0.38a · Departure

Prototype tuning. Departing (E while fallen) adds hidden debt. A Healer's raise adds none. Later gains pay the debt before anything reaches a lesson, saved practice or the exhausted-set waste. Paying it does not advance practice, so it never uses up a creature's teaching limit. Completed lessons are never touched.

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
