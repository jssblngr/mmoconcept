# Bestiary · for the creator · numbers from 0.47

## Spoilers

**This page gives away what players are meant to find out by looking, fighting and talking.** It lists every creature, its hidden numbers and where it lives. It is for building and tuning the world. Don't link it from the [player guide](player-guide.md) or anywhere players read. The player guide only says that creatures differ, that their looks hint at danger, and what the log's words mean.

Everything here is prototype tuning (see [decisions](decisions.md#039--things-that-live-there)). Every number lives in [creatures.json](../game/data/creatures.json), every name in [names.json](../game/data/names.json) and every den on a tile. [How to change them](data-files.md#creatures).

![Every creature and variant at play zoom 18](art/creatures-sheet.jpg)

The same sheet at [zoom 22](art/creatures-sheet-zoom22.jpg). In the world: [hounds at the forest edge](art/creatures-forest.jpg), [crabs on the north shore](art/creatures-coves.jpg), [striders on the Highsward](art/creatures-field.jpg).

## How to read the tables

- **Habit** is how it behaves (the habits are code; their settings are data):
  - *skittish*: forages around its den. Runs from you if it has a flee distance. Cornered, it bites if it can.
  - *territorial*: walks short forays. It wakes when you come near, chases, gives up and walks home.
  - *pack*: like territorial, but den-mates nearby join when one wakes or is struck.
  - *ambusher*: lies still, half sunk and the colour of the ground. It rushes out only at close range and gives up quickly.
  - *roamer*: walks a long round of stops across several tiles. It chases far but not forever, then goes back to the round.
  - *sentinel*: does not leave its spot. It turns to watch you from far off, wakes only up close and hits very hard.
- **Hits** is how many blows it takes. **Bite** is the health one bite takes from a traveller who isn't guarding (a fresh traveller has 100).
- **Lesson** is how much it has to teach, on the same hidden scale as a traveller's combat standing ([economy](economy.md#039--what-a-kill-teaches)). It teaches in full while you are at or below it, fades as you outgrow it, and teaches nothing 3 levels past it. From 6 to 10 levels above you it teaches only as far as your own blows reach.
- **Look** is what tells it apart at play zoom.

## The kinds

| Kind and variant | Habit | Look | Hits | Bite | xp | Lesson | Drops |
| --- | --- | --- | ---: | ---: | ---: | ---: | --- |
| **granary rat** | skittish | the 0.38 rat | 1 | 0 | 12 | 0 | grain 9% |
| barn rat | skittish | larger, rusty brown. Bolts from you and bites when cornered | 2 | 3 | 16 | 1 | grain 12% |
| **field hare** | skittish | brown hopper with tall ears. Bolts from 6 m | 2 | 0 | 16 | 1.5 | hare pelt 20% |
| dune hare | skittish | pale sand. Bolts from 7 m | 2 | 0 | 18 | 2 | hare pelt 20% |
| old jack hare | skittish | big and dark. Holds its ground longer (4 m) and kicks back | 3 | 7 | 26 | 3.5 | hare pelt 35% |
| **shingle crab** | ambusher | small, grey. Rushes out within 2.2 m | 3 | 6 | 22 | 2.5 | shell 25% |
| red cove crab | ambusher | red, larger. Rushes from 2.6 m | 5 | 12 | 34 | 5 | shell 25% |
| great cove crab | ambusher | huge, dark red. Rushes from 3.4 m and chases further | 12 | 28 | 80 | 11 | shell 60% |
| **reed stoat** | pack | low, long, orange | 2 | 6 | 20 | 4.5 | stoat fur 20% |
| dusk stoat | pack | dark grey, a little larger. Notices from further and calls mates from further | 3 | 11 | 30 | 7 | stoat fur 20% |
| **grey strider** | roamer | tall, long-legged, blue-grey | 5 | 14 | 30 | 6.5 | quill 25% |
| crested strider | roamer | orange-crested, larger. Chases even further | 9 | 22 | 50 | 9.5 | quill 25% |
| **bristleback** | territorial | the 0.38 bristleback | 5 | 16 | 40 | 5 | dusk silk 22% |
| pale bristleback | territorial | pale, a little larger. Notices from 6.5 m | 7 | 19 | 52 | 7.5 | dusk silk 22% |
| black bristleback | territorial | black and large. Notices from 7 m, bites faster | 10 | 24 | 75 | 11 | dusk silk 22% |
| **holt hound** | pack | tan, deer-legged | 6 | 14 | 55 | 10 | hound hide 25% |
| surf hound | pack | the beaches’ hound. Sidesteps for a moment after biting; Aim helps | 9 | 26 | 64 | 11 | hound hide 25% |
| gloam hound | pack | blue-black and larger. Faster, chases further | 11 | 28 | 100 | 13.5 | hound hide 25% |
| **mossback** | sentinel | green shell with moss, as big as a cart | 12 | 30 | 90 | 9 | scute 30% |
| lichen mossback | sentinel | pale lichen colour, larger. Watches from 12 m | 32 | 50 | 180 | 14 | scute 30% |
| elder mossback | sentinel | dark and huge. Watches from 13 m, wakes from 4.2 m | 100 | 60 | 400 | 20 | scute 30% |

The elder mossback stays away for ten minutes after it falls. The two mill rats of 0.42.2 are not listed here: 2 and 3 hits, a bite of 20, 40 and 60 xp, lessons 2 and 3.

The first variant of each kind (bold) is the usual one. Nib buys the new drops for 1 (hare pelt, shell), 2 (stoat fur, quill), 3 (hound hide) and 4 (scute) glints. Nobody makes anything from them yet.

## Where they live

91 creatures in 44 dens. Distances are straight-line from the font. A mix such as "rat 1, barn rat 2" means each creature of that den rolls its variant again whenever it comes back.

| Band | Distance | Dens |
| --- | --- | --- |
| Town and its edges | under 230 m | Kilnside malt yard (4 granary rats, 96 m), Bellward hares (2, Lowfold side), Netting crabs (2 shingle crabs on the shore west of the harbour), Kilnside rats (3, by the town wall). Nothing that bites hard. The roads out of town are quiet. |
| Farms | 230–420 m | Ryebarrow granary (rats 2 : barn rat 1), Ryebarrow hares (field 6 : jack 1) and Rye field hares; Lowfold barn rats, yard rats and hares; Sorrelmead rats and mill rats; the dune hares of both shores; shingle crabs on the south shore and north shore (with a 1 in 4 red cove crab); the farm-edge bristleback (370 m). |
| Near field | 420–560 m | The Reedsward pond bristleback, the Highsward south bristleback, reed stoats in the Reedsward hollow, the road stoats beside the East Road (a 1 in 4 dusk stoat), Sorrelmead and Highsward hares with jack hares, Ryebarrow barn rats, the south cove crabs (red, rarely a great one), grey striders on the Highsward. |
| Far field | 560–720 m | Reedsward south and east bristlebacks (some pale), the Ford stoats beside the south track (half are dusk stoats), striders by the river and in the north Highsward (mostly crested), dusk stoats in the far Reedsward, the Highsward ring bristlebacks, the pale bristleback in the north. |
| River | the Wend | A mossback guarding Shingle Ford, a lichen mossback at Heron Steps, a mossback 7 m off the East Road just beyond Tollboard Bridge. |
| Forest | Gloamholt, beyond the river | The Holt nests (2 bristlebacks), the black bristleback in the south wood, the Holt hounds (holt 3 : gloam 1), a den of gloam hounds deep in the north wood, the lichen mossback in the south wood and the elder mossback in the far east. |

**Safe ground.** Nothing that hunts has a den within 12 m of a road inside 330 m of the font (only rats and hares, which run). A new traveller alone can clear the malt yard without a scratch.

**Dangerous roads.** The track south from the Reedsward to Shingle Ford passes 4 m from the Ford stoats. Just over Tollboard Bridge a mossback sits 7 m off the East Road. The road stoats are 23 m north of the East Road at about 500 m.

**Too dangerous alone.** Since 0.47 danger rises more steeply with distance. A new traveller who walks into the Holt hounds falls within seconds. What a party needs for each den is in [economy](economy.md#country-opens-slowly). An evenly trained Fighter of 1,000 ranks never beat the elder mossback alone in the tests; two Fighters and a Healer of 700 each did every time.

The lagoon (tile 2_15) is empty, kept for the first shared encounter.
