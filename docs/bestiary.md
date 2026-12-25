# Bestiary · for the creator · numbers from 0.56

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
  - *swarm* (0.49): a hive. Den-mates join in, scouts shriek, warrior dens boil over, some lie low in the floor or in eggs. It hunts along the tunnels. [Below](#the-redjaw-hive).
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
| pale bristleback | territorial | pale, a little larger. Notices from 9 m | 7 | 19 | 52 | 7.5 | dusk silk 22% |
| black bristleback | territorial | black and large. Notices from 9.5 m, bites faster | 10 | 24 | 75 | 11 | dusk silk 22% |
| **holt hound** | pack | tan, deer-legged | 6 | 14 | 55 | 10 | hound hide 25% |
| surf hound | pack | the beaches’ hound. Sidesteps for a moment after biting; Aim helps | 9 | 26 | 64 | 11 | hound hide 25% |
| gloam hound | pack | blue-black and larger. Faster, chases further | 11 | 28 | 100 | 13.5 | hound hide 25% |
| **mossback** | sentinel | green shell with moss, as big as a cart | 12 | 30 | 90 | 9 | scute 30% |
| lichen mossback | sentinel | pale lichen colour, larger. Watches from 12 m | 32 | 50 | 180 | 14 | scute 30% |
| elder mossback | sentinel | dark and huge. Watches from 13 m, wakes from 6.5 m | 100 | 60 | 400 | 25 | scute 30% |

The elder mossback stays away for ten minutes after it falls. The two mill rats of 0.42.2 are not listed here: 2 and 3 hits, a bite of 20, 40 and 60 xp, lessons 2 and 3.

### Noticing from further off

Changed with the [bow trial](decisions.md#056--a-bow-to-try), online as well as solo. A bow reaches 9 metres.

| Creature | Notices from | Before |
| --- | ---: | ---: |
| vicious rat | 8 m | 6.2 m |
| reed stoat, dusk stoat | 7.5, 8.5 m | 5, 6 m |
| both striders | 9 m | 6.5 m |
| bristleback, pale, black | 8.5, 9, 9.5 m | 6, 6.5, 7 m |
| holt and gloam hound | 9.5 m | 7 m |
| mossback, lichen, elder | 6, 6, 6.5 m | 3.4, 3.4, 4.2 m |

Bristlebacks, mossbacks and vicious rats also follow a little further than they did, so that none gives up before it has begun. Everything else is as it was: what lies in wait should still surprise you, and the first rats should still let you pass.

The first variant of each kind (bold) is the usual one. Nib buys the new drops for 1 (hare pelt, shell), 2 (stoat fur, quill), 3 (hound hide) and 4 (scute) glints. Nobody makes anything from them yet.

## The Redjaw Hive

![Every chamber, creature and doorway](art/hive/plan.jpg)

Coloured dots are creatures, green squares are doorways and what they lead to. `python3 tools/penobay/build_hive.py --map` draws it again.

| Caste | What it teaches | Look | Hits | Bite | Notices | Chases | xp | Lesson | Drops |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| forager | You can walk past it. | small, orange | 2 | 7 | 2.4 m | 2.5 m/s | 22 | 4.5 | chitin 10% |
| worker | It calls the ones beside it (4 m). | larger, clay-coloured | 4 | 12 | 3.8 m | 3.3 | 34 | 7 | chitin 18%, ichor 4% |
| scout | It shrieks 2.4 s after noticing. Every redjaw within 24 m of tunnel comes. Fell it first. | thin, pale orange, long legs | 3 | 8 | 9 m | 5.7 | 40 | 8 | both 12% |
| warrior | Its den hums, then boils out for 12 s, every 75 s on average, noticing at 12 m. | dark red | 12 | 23 | 6.5 m | 5.0 | 95 | 12.5 | chitin 28%, ichor 8% |
| maw | It lies half buried until you are on it. | broad, brown | 14 | 36 | 2.8 m | 4.6 | 105 | 13 | chitin 35%, ichor 12% |
| guard | It stands in the way and calls the rest (12 m). | very large, near black | 34 | 46 | 6 m | 3.6 | 230 | 16 | chitin 50%, ichor 18% |
| broodling | It waits in an egg and hatches as you pass. | tiny, honey-coloured | 2 | 9 | 2.2 m | 5.4 | 26 | 10 | ichor 12% |
| Queen’s warden | Three: the Throat and two beside her. Back after 7 minutes. | huge, purple-black | 40 | 44 | 8 m | 4.0 | 310 | 18 | chitin 80%, ichor 40% |
| **Redjaw Queen** | Each blow reaches everyone in front of her. Calls her brood four times as she weakens. Back after 90 to 144 minutes. | three times the size, crimson | 230 | 46 | 10 m | 2.8 | 1,500 | 24 | chitin and ichor always, **Queen’s amber 25%**, [drawn for](decisions.md#0491--the-draw) |

Distances to notice and to call are walked along the tunnels.

| Floor | Light | Creatures | Worth finding |
| --- | --- | ---: | --- |
| Outside, North Farms | the day | 24 | Corrie at (1733, 4947). The mouth at (1757, 4946). |
| The Runs | yellow glowworms | 57 | The Root Hall. The three scouts are at the far end. Three ways down. |
| The Gardens | green fungus | 66 | The Great Garden, round a column. The Rookery, all scouts. The Cellar has the back of the old cut. Two ways down. |
| The Warrens | red resin | 70 | The Muster: ten warriors, two guards and two scouts. The Moults, where they shed. The Bonepit hides the second way down. |
| The Brood | honey-coloured amber | 93 | The Cradles, the Egg Chamber, the Throat, the Side Door that goes round it, the Queen’s Chamber. |
| The old cut | almost none | 2 | Reached from the crack in the South Farms (1846, 2945) at Pathfinding rank 2. Somebody camped here. It comes out in the Gardens past a second fall, also rank 2. |

**Ways round.** Someone who can find the crack skips the Runs and arrives in the Gardens by the back. In the Brood the Royal Larder and the Side Door avoid the Throat’s warden.


## The wild things of 0.48

![Deer, wolves, moose, Redjaw, boar and herons where they live](art/frontier/wild.jpg)

The open frontier added fifteen kinds, twenty-four with the old ones, and nine habits. With the hive, 5,151 creatures live in 1,719 dens. Only those within 60 m of somebody are awake.

**How the new habits think.** This is what players are meant to work out for themselves.

- *herd* (deer): one head is always up. A runner is heard from much further than a walker, so a quiet approach works. When one bolts they all bolt, stop to look back, and drift home. A cornered stag turns.
- *flock* (grouse, pipers, gulls, herons): feeds on the ground and goes up together. Nothing reaches it in the air. Its going up makes other animals look round, so birds give you away.
- *wary* (marmots, seals): one keeps watch and whistles. All of them make for the burrow or the water and stay hidden a while.
- *prowler* (foxes): stalks small animals and pounces. Follows a traveller at a distance out of curiosity, and runs from one who comes near.
- *guardian* (boar, moose, bears): watches, then warns. Back away and it lets you go. Stay and it charges in a straight line it can't turn. Step aside and it is dazed at the end. Some bluff the first time.
- *stalker* (wolves): follows, closes a ring and goes in one or two at a time. Hunts deer when nobody is about. Loses heart when enough of the pack has fallen.
- *lunger* (toads): lies hidden in the mud, crouches, leaps in a straight line, and sits dazed where it lands.
- *lure* (wisps): a light that keeps just ahead of you, toward bad ground, and waits if you stop. It never attacks. Come at it and it runs, as fast as you do. Hardly a blow or an arrow ever finds it: one in six for the most practised Fighters, one in sixty for new ones (`elusive`). Hidden by day.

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
| **cow moose** | guardian | 18 | 30 | 125 | 12 | venison 60% |
| bull moose | guardian | 34 | 42 | 205 | 24 | venison 60%, antler 50% |
| **brown bear** | guardian | 30 | 44 | 190 | 15 | bear hide 35%, venison 20% |
| old bear | guardian | 42 | 50 | 265 | 24 | bear hide 35%, venison 20% |
| Old Marrow | guardian | 100 | 62 | 420 | 25 | bear hide 100% |
| **grey wolf** | stalker | 6 | 12 | 48 | 9 | wolf pelt 28% |
| black wolf | stalker | 9 | 17 | 78 | 12 | wolf pelt 28% |
| **bog toad** | lunger | 4 | 12 | 34 | 6 | toad gland 30% |
| king toad | lunger | 8 | 20 | 60 | 10 | toad gland 30% |
| **marsh wisp** | lure | 2 | 0 | 44 | 7 | wisplight 4% |
| blue wisp | lure | 2 | 0 | 54 | 8.5 | wisplight 4% |
| wisp | lure | 2 | 0 | 44 | 7 | wisplight 4% |

Old Marrow is one bear with one den. It appears only there.

**Strengthened in 0.56.** Wolves, moose, bears and Old Marrow now stand on the same scale as the hounds and mossbacks, which `main` had made tougher while the frontier was being built. The four hardest (Old Marrow, the elder mossback, the old bear and the bull moose) keep the lessons of 24 and 25 the creator chose, which also makes them as hard to hit as the Redjaw Queen or harder. [What that means in a fight](decisions.md#056--one-world).

**Where they live, and how many.**

| Kind | Creatures | Dens | Country |
| --- | ---: | ---: | --- |
| deer | 1,099 | 243 | fields, woods and the felled hill |
| grouse | 1,094 | 228 | fields, woods and moor |
| hare | 644 | 188 | fields, dunes and moor |
| boar | 251 | 102 | broadleaf woods, some fields |
| wolf | 251 | 66 | the Blackspruce, the downs and the moor |
| bristleback | 225 | 116 | fields and woods |
| hound | 192 | 100 | woods and far fields |
| fox | 183 | 183 | fields, woods and moor |
| piper | 182 | 33 | beaches and river sand |
| marmot | 114 | 24 | the North Moor |
| stoat | 97 | 38 | reeds and field edges |
| strider | 97 | 67 | far fields, marsh and moor |
| gull | 76 | 21 | beaches and river mouths |
| toad | 59 | 20 | the marsh |
| heron | 61 | 39 | marsh and river banks |
| mossback | 43 | 43 | one here and there, by water and stone |
| seal | 41 | 10 | quiet beaches |
| moose | 30 | 21 | marsh and spruce clearings |
| bear | 25 | 25 | deep woods |
| crab | 24 | 8 | beaches |
| rat | 19 | 5 | the farms and the malt yard |
| redjaw | 32 | 14 | the North Farms by the hive, and the Blackspruce. 288 more live [in the hive](#the-redjaw-hive) |
| wisp | 45 | 18 | the marsh and the Blackspruce, after dark |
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

**Too dangerous alone.** Since 0.48 danger rises more steeply with distance. A new traveller who walks into the Holt hounds falls within seconds. What a party needs for each den is in [economy](economy.md#country-opens-slowly). An evenly trained Fighter of 1,000 ranks never beat the elder mossback alone in the tests; two Fighters and a Healer of 700 each did every time.

The lagoon (tile 2_15) is empty, kept for the first shared encounter.
