# Kettlewick tuning · 0.31

All numbers are prototype values. See [encounter](../game/encounter.gd), [character ledger](../game/wardrobe.gd) and [residents](../game/residents.gd). Preserve existing possessions, including the old trophies. Do not put clothing back on animals.

| Source | Outcome | Purpose |
| --- | --- | --- |
| Granary rat | 9% one sun barley, otherwise empty | Nib pays two brass glints for grain for the kettle |
| Bristleback | 22% one dusk silk, otherwise empty | Nib pays four for sieve thread |
| Orris | Three glints once after three rats, even before meeting him | One first purchase independent of luck |
| Vey | Fern mantle for three or Tidekeeper’s cape for six | Appearance, mutually exclusive mantle slot |
| Nib | Bristle circlet for five | Appearance, head slot |
| Special merchant | Nine for an exclusive cut | Save and explore |

A glint is a stamped brass flake. New purse starts empty. Nib buys one unit per click. Stock is infinite, wearables unique and nonrefundable. No creature coins. Expected gross income per kill after the initial payment is 0.18 or 0.88 glints assuming every bundle is collected and sold. Five rats have about a 62% chance of no barley. Deliberately test that dry run. Depositing one reward per ordinary kill would undermine scarcity. The payment covers old travelers too, counting only kills since migration. No crafting, recurring stipend, player exchange, floor persistence or harvesting skill yet. Test player demand before adding stronger currency sources.

## Instruction

Practice is lifetime combat experience. Earn ceil(base × max(0, 1 − practice / teaching limit)). Base and limit are 12 and 180 for rats, 40 and 960 for spiders. The ending limits apply to these two teachers in the field, with no global level or rank ceiling. Both lessons contribute to triviality. Future noncombat learning should stay separate.

Unassigned gains, including 0.30 practice, go to the first chosen subject. Future gains go straight to the active subject. Changing it at Bram leaves both ledgers intact. Rank r requires cumulative 20 × r × (r + 1) in its own ledger. Thresholds begin at 40, 120 and 240. Each Endurance rank adds eight maximum Health. Each Poise rank adds six maximum Balance. The defensive fraction uses the new maximum. Capacity does not refill on learning. The initial 100/100, 31 swing cost, 12 per second regeneration, 0.85 s interval and 8% miss chance stand. Instructor review describes both subjects. The satchel reports progress through the next interval at 30% and 75%. Field messages announce gains. Revisit pacing once there are hunts beyond the bristlebacks.

Sella tends the well. Her dialogue and the ring shortcut use the same local recovery, ten Health per second within 2.75 m, interrupted by steering or pursuit. No passive Health, portable care or offline ticks. E while fallen explicitly returns with 25 Health and full Balance. No death tax in this trial.

## 0.32 · Shared ownership

The [server](multiplayer.md) reuses these prices and lessons. Each eligible participant learns independently at the existing diminishing rate. Roll for one shared bundle per kill. The first valid gather takes it, regardless of who struck the last blow. The wage remains once per character. Floor bundles last 90 seconds or until server shutdown.
