# Bestiary · 0.48 · for the creator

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
- **Lesson** is how much it has to teach, on the same hidden scale as a traveller's combat standing ([economy](economy.md#039--what-a-kill-teaches)). It teaches in full while you are at or below it, fades as you outgrow it, and teaches nothing 3 levels past it.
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
| dusk stoat | pack | dark grey, a little larger. Notices from further and calls mates from further | 3 | 9 | 30 | 7 | stoat fur 20% |
| **grey strider** | roamer | tall, long-legged, blue-grey | 4 | 11 | 30 | 6.5 | quill 25% |
| crested strider | roamer | orange-crested, larger. Chases even further | 6 | 15 | 44 | 9.5 | quill 25% |
| **bristleback** | territorial | the 0.38 bristleback | 5 | 16 | 40 | 5 | dusk silk 22% |
| pale bristleback | territorial | pale, a little larger. Notices from 6.5 m | 7 | 19 | 52 | 7.5 | dusk silk 22% |
| black bristleback | territorial | black and large. Notices from 7 m, bites faster | 10 | 24 | 75 | 11 | dusk silk 22% |
| **holt hound** | pack | tan, deer-legged | 5 | 12 | 55 | 10 | hound hide 25% |
| gloam hound | pack | blue-black and larger. Faster, chases further | 7 | 17 | 80 | 13.5 | hound hide 25% |
| **mossback** | sentinel | green shell with moss, as big as a cart | 12 | 30 | 90 | 9 | scute 30% |
| lichen mossback | sentinel | pale lichen colour, larger. Watches from 12 m | 18 | 38 | 130 | 14 | scute 30% |
| elder mossback | sentinel | dark and huge. Watches from 13 m, wakes from 4.2 m | 34 | 60 | 240 | 20 | scute 30% |

The first variant of each kind (bold) is the usual one. Nib buys the new drops for 1 (hare pelt, shell), 2 (stoat fur, quill), 3 (hound hide) and 4 (scute) glints. Nobody makes anything from them yet.

## The wild things of 0.48

![Deer, wolves, moose, Redjaw, boar and herons where they live](art/frontier/wild.jpg)

The open frontier added fifteen kinds, twenty-four with the old ones, and nine habits. 4,860 creatures live in 1,597 dens. Only those within 60 m of somebody are awake.

**How the new habits think.** This is what players are meant to work out for themselves.

- *herd* (deer): one head is always up. A runner is heard from much further than a walker, so a quiet approach works. When one bolts they all bolt, stop to look back, and drift home. A cornered stag turns.
- *flock* (grouse, pipers, gulls, herons): feeds on the ground and goes up together. Nothing reaches it in the air. Its going up makes other animals look round, so birds give you away.
- *wary* (marmots, seals): one keeps watch and whistles. All of them make for the burrow or the water and stay hidden a while.
- *prowler* (foxes): stalks small animals and pounces. Follows a traveller at a distance out of curiosity, and runs from one who comes near.
- *guardian* (boar, moose, bears): watches, then warns. Back away and it lets you go. Stay and it charges in a straight line it can't turn. Step aside and it is dazed at the end. Some bluff the first time.
- *stalker* (wolves): follows, closes a ring and goes in one or two at a time. Hunts deer when nobody is about. Loses heart when enough of the pack has fallen.
- *lunger* (toads): lies hidden in the mud, crouches, leaps in a straight line, and sits dazed where it lands.
- *hive* (Redjaw): a scout who sees you runs home and brings the nest to where it saw you. Cut the scout off and nobody comes.
- *lure* (marsh wisps): a light that keeps just ahead of you, toward bad ground, and waits if you stop. Hidden by day.

| Kind and variant | Habit | Hits | Bite | xp | Lesson | Drops |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| **doe** | herd | 3 | 0 | 14 | 1 | venison 35% |
| stag | herd | 6 | 12 | 40 | 6 | venison 40%, antler 30% |
| **red fox** | prowler | 3 | 4 | 18 | 2.5 | fox pelt 30% |
| moor fox | prowler | 3 | 4 | 22 | 3 | fox pelt 30% |
| **meadow grouse** | flock | 1 | 0 | 6 | 0 | feather 35% |
| wood grouse | flock | 1 | 0 | 8 | 0.4 | feather 35% |
| moor grouse | flock | 1 | 0 | 9 | 0.6 | feather 35% |
| **shore piper** | flock | 1 | 0 | 5 | 0 | feather 20% |
| grey piper | flock | 1 | 0 | 6 | 0.2 | feather 20% |
| **herring gull** | flock | 1 | 0 | 5 | 0 | feather 25% |
| great gull | flock | 1 | 0 | 7 | 0.3 | feather 25% |
| **grey heron** | flock | 2 | 0 | 10 | 0.5 | feather 40% |
| night heron | flock | 2 | 0 | 13 | 0.8 | feather 40% |
| **moor marmot** | wary | 2 | 0 | 8 | 0.5 | none |
| hoary marmot | wary | 2 | 0 | 11 | 0.9 | none |
| **grey seal** | wary | 5 | 8 | 20 | 2 | seal oil 35% |
| dark seal | wary | 5 | 8 | 26 | 2.6 | seal oil 35% |
| **wild sow** | guardian | 7 | 16 | 50 | 8 | tusk 25%, venison 30% |
| old tusker | guardian | 10 | 22 | 75 | 11.5 | tusk 45%, venison 35% |
| **cow moose** | guardian | 14 | 26 | 110 | 12 | venison 60% |
| bull moose | guardian | 20 | 36 | 170 | 16 | venison 60%, antler 50% |
| **brown bear** | guardian | 18 | 34 | 150 | 15 | bear hide 35%, venison 20% |
| old bear | guardian | 24 | 40 | 210 | 18.5 | bear hide 35%, venison 20% |
| Old Marrow | guardian | 40 | 55 | 225 | 19 | bear hide 100% |
| **grey wolf** | stalker | 5 | 10 | 48 | 9 | wolf pelt 28% |
| black wolf | stalker | 7 | 13 | 66 | 12 | wolf pelt 28% |
| **bog toad** | lunger | 4 | 12 | 34 | 6 | toad gland 30% |
| king toad | lunger | 8 | 20 | 60 | 10 | toad gland 30% |
| **Redjaw scout** | hive | 3 | 8 | 30 | 6 | chitin 20% |
| Redjaw warrior | hive | 7 | 15 | 62 | 11 | chitin 40% |
| **marsh wisp** | lure | 2 | 9 | 44 | 7 | wisplight 25% |
| blue wisp | lure | 2 | 9 | 54 | 8.5 | wisplight 25% |

Old Marrow is one bear with one den. It appears only there.

**Where they live, and how many.**

| Kind | Creatures | Dens | Country |
| --- | ---: | ---: | --- |
| deer | 1,160 | 255 | fields, woods and the felled hill |
| grouse | 1,089 | 227 | fields, woods and moor |
| hare | 647 | 189 | fields, dunes and moor |
| boar | 257 | 105 | broadleaf woods, some fields |
| wolf | 241 | 64 | the Blackspruce, the downs and the moor |
| bristleback | 227 | 117 | fields and woods |
| hound | 193 | 101 | woods and far fields |
| fox | 185 | 185 | fields, woods and moor |
| piper | 162 | 30 | beaches and river sand |
| marmot | 120 | 25 | the North Moor |
| stoat | 100 | 39 | reeds and field edges |
| strider | 97 | 67 | far fields, marsh and moor |
| gull | 74 | 21 | beaches and river mouths |
| toad | 69 | 23 | the marsh |
| heron | 62 | 41 | marsh and river banks |
| mossback | 44 | 44 | one here and there, by water and stone |
| seal | 30 | 7 | quiet beaches |
| moose | 29 | 21 | marsh and spruce clearings |
| bear | 24 | 24 | deep woods |
| crab | 24 | 8 | beaches |
| rat | 19 | 5 | the farms and the malt yard |
| redjaw | 17 | 5 | the North Farms burrows and the Blackspruce edge |
| wisp | 16 | 4 | the marsh, after dark |
| mill rat | 8 | 4 | the grain sheds |

Which kinds share a country, and how they thicken with the walk from the nearest spring, is set in `TABLES` in [wilds.py](../tools/penobay/wilds.py).

## Where they lived in 0.39

*The rest of this section describes the map before the Penobay Reach. It is kept for the numbers.*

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

**Too dangerous alone.** A new traveller who walks into the Holt hounds falls in about 6 seconds with all three hounds still standing (measured by tests/creatures.gd). Even a traveller at 0.38's old cap (Fitness 7, Vanguard 7) falls to the elder mossback in under 10 seconds, with three quarters of its hits left. Nobody today can beat it alone. Whether a small group with a Healer manages the forest has not been played or simulated. For scale: three holt hounds together bite for about 30 health a second against an unguarded traveller.

The lagoon (tile 2_15) is empty, kept for the first shared encounter.
