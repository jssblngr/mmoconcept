# Who hunts what, and where · for the creator

**Spoilers.** Players are meant to find this out by looking and fighting. Don't link this page from the [player guide](player-guide.md).

Asked by the creator on 25 December: *"What are the hunting zones and recommended prey for players by rank level? Rats until when?"* and *"where to find such creatures, and how that works out with the progression of surrounding areas around Pebblewick."*

The numbers come from [tests/prey.gd](../game/tests/prey.gd): duels in the game's own server code, a Fighter and a Healer with their lessons spread evenly, one creature or a whole den at a time, with **the dagger** that everybody lands with since 0.76. The players in it fight steadily and never run, so a careful person does better and a careless one worse. "Ranks" are all of a traveller's ranks together. No creature's level is ever shown to a player.

## Rats until when?

A creature stops teaching as you outgrow it. "Good until" is where it teaches a third of what it could. "Nothing after" is where it stops.

| Prey | Fighter: good until | nothing after | Healer: good until | nothing after |
| --- | ---: | ---: | ---: | ---: |
| granary rat | 10 ranks | 17 | 14 | 20 |
| barn rat, doe | 19 | 27 | 23 | 37 |
| field hare | 25 | 36 | 31 | 45 |
| **mill rat** (by ranks alone, below) | **58** | **60** | **58** | **60** |
| shingle crab | 39 | 55 | 53 | 74 |
| pond newt | 42 | 62 | 59 | 82 |
| dor beetle | 49 | 68 | 65 | 96 |
| **vicious rat** (by ranks alone, below) | **78** | **80** | **78** | **80** |
| old jack hare | 55 | 78 | 81 | 108 |
| reed stoat | 81 | 107 | 115 | 149 |
| bristleback | 101 | 133 | 136 | 184 |
| spotted newt | 114 | 154 | 161 | 213 |
| bog toad, stag | 140 | 183 | 191 | 251 |
| grey strider, white stoat, rust bristleback | 161 | 219 | 223 | 296 |
| dusk stoat, moss bristleback | 190 | 255 | 260 | 345 |
| pale bristleback, red toad | 219 | 291 | 305 | 401 |
| wild sow, horned beetle | 258 | 341 | 354 | 468 |
| red newt, rust beetle, white strider | 298 | 399 | 410 | 541 |
| grey wolf, mossback | 348 | 464 | 475 | 635 |
| wood lynx, red boar, crested strider | 402 | 528 | 551 | 727 |
| holt hound, king toad | 464 | 615 | 638 | 838 |
| gulon | 536 | 708 | 737 | 971 |
| black bristleback, surf hound, white wolf | 622 | 824 | 851 | 1,125 |
| old tusker, ash hound | 719 | 946 | 984 | over 1,200 |
| black wolf, cow moose, midnight beetle | 831 | 1,104 | 1,134 | over 1,200 |

The two biting rats are the exception. They go by ranks alone, whatever the ranks are in (`training_ranks` in `creatures.json`), and teach in full until the last five: a mill rat all it can to 55 ranks and nothing from 60, a vicious rat to 75 and nothing from 80. *(Put right in 0.119. This table had them on the ordinary curve.)*

So: **granary rats for the first few minutes, mill rats to 55 ranks, vicious rats to 75.** The biting rats pay well for as long as they last (44 and 69 experience for a newcomer, against 25 for a stoat) and are back within twenty seconds. The gap was what else there was. Within 420 m only 28 creatures that bite were a fair fight for a newcomer, eight of them those rats, among twice as many deer, hares and grouse that ran away. The first fields now fill it.

## What to hunt, by ranks

For a Fighter with the dagger. A sword makes little difference against one creature and a good deal against two or three. "Alone" is one creature they beat every time and keep half their Health or more. "Careful" is one they nearly always beat, at a price. "A whole den" is one they win at least four times in five without help.

| Ranks | Alone | Careful | A whole den | Leave |
| --- | --- | --- | --- | --- |
| **0–5** | rats, hares, crabs, pond and spotted newts, a dor beetle, one stoat, one bristleback | rust and pale bristlebacks, a sow | reed stoats, shingle crabs, pond newts, dor beetles | two mill rats or more, dusk stoats together, any pack |
| **6–20** | and a grey strider, a rust bristleback, one holt hound | pale and moss bristlebacks, a sow, a wood lynx, a red boar | the same | hounds, sows and wolves in numbers, black bristlebacks |
| **20–50** | and a pale bristleback, a sow, a red newt, a rust beetle, a white strider, then a wood lynx | horned beetle, red boar, crested strider, king toad | from about 35, mill rats and blue crabs | any wolf pack, two hounds, a black bristleback |
| **50–100** | and a red boar, a moss bristleback | tusker, black bristleback, king toad, mossback | and bristlebacks, dusk stoats, spotted newts, later bog toads | wolf packs, gloam hounds, hoary gulons, moose, bears |
| **100** | and a horned beetle | the same, a gloam hound, a great cove crab | and holt hounds, sows | wolf packs, moose, bears, a lichen mossback |

**Healers** mend themselves as they go, and since 0.72.1 their blows glance off what is beyond them when nobody keeps it busy. Alone:

| Ranks | A Healer alone, safely | At a price |
| --- | --- | --- |
| **0–10** | rats, hares, shingle crabs, pond newts, dor beetles, reed stoats in any number, and from the first evening a spotted newt | one bristleback, which costs half their Health at any rank |
| **10–20** | and a bog toad, a white stoat | a grey strider |
| **20–100** | and a grey strider, a dusk stoat, blue crabs | a rust bristleback |

Anything past that is for company, as 0.72.1 wants it. It leaves a Healer who only hunts alone the same half dozen creatures from 20 ranks to 100. All of them live within 1,050 m, and they still teach that long.

## Where, around Pebblewick

[![Pebblewick and around: landmarks, rat dens and five hunting rings by rank](art/hunting/pebblewick.jpg)](art/hunting/pebblewick.jpg)

The table below as a map, with the landmarks, the rat dens and a close-up of the village. Three spots don't match their ring: the wood south of East Crossroads is far harder, the hook of land by the Lighthouse has wild boar, and the mouth of the Redjaw Hive is easier. [How it was made, and how to draw it again](art/hunting/README.md).

Straight-line distance from the font. A den moves about while nobody is near ([country.gd](../game/country.gd)), so this says how likely, never exactly where.

| Ring | Where that is | For | What lives there | Creatures that bite, by lesson |
| --- | --- | --- | --- | --- |
| **to 250 m** | town, the two sheds, the West Pier | 0–30 ranks | granary, mill and vicious rats, barn rats, hares, does, a pond newt | 15 to lesson 4, 2 to 6, and a cornered stag |
| **250–420 m** | the first fields, the Wickless, the shore by the Lighthouse | 0–50 | barn rats, shingle crabs, jack hares, dor beetles, single reed stoats, the first two bristlebacks | 39 to lesson 4, 6 to 6, 3 to 8 |
| **420–650 m** | the near side of North and South Farms, the beaches | 10–100 | reed stoats by twos and threes, bristlebacks, pond and spotted newts, crabs, first dusk stoats | 45 to 4, 35 to 6, 11 to 8 |
| **650–1,050 m** | the farms' far fields, the edge of the wood, the roads out | 50–250 | dusk stoats, pale bristlebacks, grey striders, sows, a few holt hounds | 36 to 4, 34 to 6, 112 to 8, 18 to 10, 34 over |
| **1,050–1,500 m** | the Low Meads, the Long Downs, the mouth of the hive, the old roadblocks | 200–600 | holt and surf hounds, black bristlebacks, wolves, tuskers, crested striders | 67 to 4, 51 to 6, 87 to 8, 86 to 10, 116 over |
| **beyond** | the frontier | company, or 600 and more | everything, thicker toward the middle of nowhere and thinner by each settlement's own spring | |

**Does it get harder in step?** Now it does. Before 0.77 it was almost flat: up to 420 m there were 134 creatures and most ran away. Three rules in [prowl.py](../tools/penobay/prowl.py) make the steps:

1. **To 420 m** a new den is only something a newcomer beats: barn rats, dor beetles, jack hares, one stoat, crabs and pond newts by the water. Within earshot of the road, only what runs away.
2. **To 650 m** it is what a first evening has made them ready for. Bristlebacks and dusk stoats come one at a time.
3. **To 1,050 m** the open country's hunters begin, with one fewer to a den than further out. After that, whole packs.

By number, what suits a beginner and bites (to lesson 4) went from 28 creatures within 420 m to 54.

**What the walk costs.** A fresh traveller who runs from Pebblewick for Cedarhearth or Tamarak dies on the way, usually after two to seven minutes, where the table says they have no business (32 trips of 32). The road to Chum's Toll stays quiet all the way, so a newcomer has one safe road and can see the country beside it.

## Left as it is, for the creator to judge

- **Stoats pay little for their trouble.** A reed stoat gives 25 to a newcomer and a bristleback 50, a mill rat 44. If the fields should win over the sheds sooner, raise the reed stoat's `xp` from 20 to about 28.
- **The sheds are the best place for the first hour,** eight biting rats that are back in twenty seconds. With the dagger two mill rats at once win against a newcomer about one time in three. With four or more newcomers they would be in each other's way, and a third shed at the Wickless would be the cheapest answer.
- **Archers seldom get a first shot unseen.** A bow reaches 9 m and most hunters now notice from 12 to 19.
- **Nobody tells a newcomer any of this.** Tarn, Orris or Wenna could say in their own words which way is gentle. Not written.
