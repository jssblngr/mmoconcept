# Kettlewick and Gullcross tuning · 0.35

All numbers are prototype values. See [encounter](../game/encounter.gd), [character ledger](../game/wardrobe.gd) and [residents](../game/residents.gd). Preserve existing possessions, including the old trophies. Do not put clothing back on animals.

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

Practice is lifetime combat experience. Earn ceil(base × max(0, 1 − practice / teaching limit)). Base and limit are 12 and 180 for rats, 40 and 960 for spiders. The ending limits apply to these two teachers in the field, with no global level or rank ceiling. Both lessons contribute to triviality. Future noncombat learning should stay separate.

Unassigned gains, including 0.30 practice, go to the first chosen subject. Future gains go straight to the active subject. Changing it at Bram leaves both ledgers intact. Rank r requires cumulative 20 × r × (r + 1) in its own ledger. Thresholds begin at 40, 120 and 240. Each Endurance rank adds eight maximum Health. Each Poise rank adds six maximum Balance. The defensive fraction uses the new maximum. Capacity does not refill on learning. The initial 100/100, 31 swing cost, 12 per second regeneration, 0.85 s interval and 8% miss chance stand. Instructor review describes both subjects. The satchel reports progress through the next interval at 30% and 75%. Field messages announce gains. Revisit pacing once there are hunts beyond the bristlebacks.

Sella tends the well. Her dialogue and the ring shortcut use the same local recovery, ten Health per second within 2.75 m, interrupted by steering or pursuit. No passive Health or offline ticks. Portable care arrived in 0.33. E while fallen explicitly returns with 25 Health and full Balance. No death tax in this trial.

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

Combine Endurance and Poise ranks as r. Set growth to r / (100 + r). A Traveller retains the original 31 Balance cost and 12 per second. Fighter costs 29 and recovers 15 + 4 × growth. Healer costs 32 + 26 × growth and recovers 12. At 100 combined ranks that means a 45 cost, with no breakpoint or cap on ranks. One swing still does one damage on success. Contact, miss chance, movement, guard and swing interval are unchanged. The current animals run out of teaching far earlier, so the long curve is a fixture check only. Existing practice counts toward initiation even before allocating it.
