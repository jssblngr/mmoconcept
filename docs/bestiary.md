# Bestiary · for the creator · numbers from 0.77

## Spoilers

**This page gives away what players are meant to find out by looking, fighting and talking.** It lists every creature, its hidden numbers and where it lives. It is for building and tuning the world. Don't link it from the [player guide](player-guide.md) or anywhere players read. The player guide only says that creatures differ, that their looks hint at danger, and what the log's words mean.

Everything here is prototype tuning (see [decisions](decisions.md#039--things-that-live-there)). Every number lives in [creatures.json](../game/data/creatures.json), every name in [names.json](../game/data/names.json) and every den on a tile. [How to change them](data-files.md#creatures).

![Every creature and variant at play zoom 18](art/creatures-sheet.jpg)

*The first eight kinds, from 0.39. The newest are under [danger](#danger-since-077).* The same sheet at [zoom 22](art/creatures-sheet-zoom22.jpg). In the world: [hounds at the forest edge](art/creatures-forest.jpg), [crabs on the north shore](art/creatures-coves.jpg), [striders on the Highsward](art/creatures-field.jpg).

Who can hunt what, and where it is found round Pebblewick: [hunting](hunting.md).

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

## Something in the Blackspruce

**The body, how it hunts, and the dragging.** The creator on the body and the ring at the torch's edge: "this is terrifying and awesome". On the strength in the table below, on 26 December: "Keep this strength".

![Twenty round a torch, by day, close up, and coming down a pine](art/grafted/sheet.jpg)

- **What it is.** Nine cracked stones wrapped in roots, as big as a dog. It crawls on four arms, no two alike: one far too long, which hauls the rest along, and one too short, which makes it limp. A fifth is dead and drags. A sixth grows out of its back and feels about. The head hangs upside down, has no face, and swings after the stone has stopped.
- **By day,** or when nobody has woken it, the arms and head are drawn in and it is a stone with some fungus on it. The thread to the east shows only when it's awake.
- **At the edge of a light** the pale head catches the flame when the stone no longer does, so a crowd shows as a row of dim ovals. It has no glow of its own. Turn to look at one and it ducks behind its stone.
- **When it dies** the thread goes slack, the stones roll apart, and the needles have them after nine seconds.
- **It has no name in the game** and never gets one. In the files it is `grafted`.
- **Made here:** the model by [grafted.py](../tools/fauna/grafted.py), its movement in [grafted.gd](../game/grafted.gd), the thread in [thread.gdshader](../game/art/thread.gdshader). Nothing bought or downloaded.

### How it hunts

Eight lots of nine stones lie in the forest east and northeast of Fort Rostock, each in a clearing with bare pines, off the road, never near the gates, and with the dens of other hunters moved away from them ([stones.py](../tools/penobay/stones.py) chooses them). In each, three or four aren't stones. Which ones is drawn afresh every morning, and they always lie where they lay. The rules are in [shun.gd](../game/shun.gd), the numbers in creatures.json.

- **By day** they do nothing. Walk into one and nothing happens. Lean on it for a second and you strike it, and the blow rings off. If it wasn't a stone, it gets up, and so do the others by it, for seven seconds.
- **At night** those that aren't stones are up in the pines. Something patters on bark above you, and then they come down, head first.
- **They stand where your torch gives out:** 7.6 m off in the open, less in the rain, and nearer wherever a trunk throws a shadow.
- **Whoever you look at keeps still. The others creep closer.** One that nobody has watched for eight seconds or so runs in, raises its arm, strikes once and is gone.
- **Step out of the light, or let the torch go out, and all of them come.**
- **A flame calls them.** They want what is warm. They come to a torch from 42 m, to somebody without one from 32. When they have come, its light keeps them off. One torch never calls two lots of them.
- **They mind the light that is really there** (0.93). A torch burns down, and with it both of those: how far off it calls them, and how far off it keeps them. With a fresh one nothing has changed.

  | What the torch still gives | Keeps them off at | They stand at | Calls them from |
  | --- | ---: | ---: | ---: |
  | All of it, the first 20 minutes | 7.6 m | 7.0 m | 42 m |
  | Three quarters, after 27 | 5.5 m | 4.8 m | 32 m, as with no light |
  | Two fifths, after 33 | 3.2 m | 3.3 m | 32 m |
  | Guttering, the last two minutes | 2.5 m | 1.8 m | 32 m |

- **An ember in the hand** draws them from 46 m, and they rather go for whoever holds it. A blow on one within 4 m of an ember counts double.
- **How a company wins:** when two people strike the same one in the light it reels for a second and a half. Let one in, fall on it together, and the rest leave.
- **Nobody takes them one after another.** When one falls by a light, the others go up into the trees and don't come to that light again until it has moved 14 m or gone out, or four minutes have passed. Shoot at one and all of them are gone.
- **The Moon's blue light is cold,** and so is everybody inside its reach, whoever carries it. They are noticed only within 6 m. While nobody warm is about, the pack stands waiting among the stones. From 12 m they lift their heads and turn after you, and stay where they are. It keeps nobody off: once one has noticed you, all of them have, and they forget it only after 20 seconds without you. A torch lit or an ember raised inside the light, or a blow on one, undoes it at once. The light the pool lends counts the same.
  ![One of them turned after somebody in blue light](art/grafted/cold.jpg)
- **It leaves nothing yet.** Drops are for the crafting session.

**What a player's computer is told.** By day a stone and one that isn't are told in the same words. By night nobody is told of one up a tree, nor of one they couldn't see: further than 9 m in the dark, or 14 m from any flame. The moon in the sky stretches that to 26 m. Somebody's blue light shows what stands within its reach and 3 m beyond, so whoever leads others past can see how many there are.

### The dragging

They want what is warm. The rules are in [dragged.gd](../game/dragged.gd), and every number is a first try.

![One pulling a fallen traveller by the ankle, and the furrow by day](art/grafted/dragged.jpg)

- **When.** Somebody has fallen in their wood, by night, whatever felled them. They have lain there nine seconds, no light falls on them, and nobody on their feet is within 15 m.
- **How.** One comes, out of the nearest pine if need be, takes an ankle with the long arm and crawls east at 0.85 m a second, in heaves. You run at 6.5.
- **It lets go** when somebody comes within 10 m, when any light falls on either of them, when it is shot at, and in the morning. Twelve seconds later one may come again.
- **How far.** 60 m in all, and never more than 95 m from their stones. When it can go no further it leaves them for good.
- **Always where a friend can walk.** Every step is dry open ground that somebody on foot could take, off the roads, and never into a place that hides a secret.
- **The way.** The body leaves a furrow in the needles: bare earth, with needles pushed up on both sides. It breaks up and is gone after four minutes. Whoever is near hears "Something heavy is dragged through the needles." Close by there is a slow dry scrape for each pull, never louder than the patter on bark.
- **Whoever is dragged** reads "Something has you by the ankle." They are hurt no further and lose nothing. They can go to ground at any moment. Up as a light, their blue thread leads to where the body is now, and in the mist nothing can be seen pulling it. The ground they are dragged over counts as walked, so that the light can always get back.
- **What a player's computer is told** of a furrow is what shows from where they stand: 44 m by day, in the dark only 9 m, or 14 m from a flame.

### How strong, beside its neighbours

*Bots on the server's own rules, forty fights a row, going round all eight clearings. A row can still be off by some 15 in 100. People will do better or worse than bots.*

| Three to five of these | Nobody falls | Somebody still stands | Health lost | Of them fallen |
|---|---:|---:|---:|---:|
| **In the dark, no plan** | | | | |
| Fighter alone, 60 ranks | 0% | 0% | 130 | 0.8 |
| Fighter alone, 200 ranks | 38% | 38% | 179 | 2.2 |
| Fighter alone, 600 ranks | 100% | 100% | 123 | 3.6 |
| Two Fighters and a Healer, 60 ranks | 75% | 98% | 170 | 2.8 |
| Two Fighters and a Healer, 150 ranks | 73% | 100% | 190 | 3.3 |
| Two Fighters and a Healer, 300 ranks | 55% | 100% | 215 | 3.6 |
| **With one torch, back to back** | | | | |
| Two Fighters and a Healer, 60, 150 or 300 ranks | 100% | 100% | 20 to 24 | 0.8 |
| **With one torch, always looking one way** | | | | |
| Fighter alone, 60 ranks | 33% | 33% | 120 | 0.3 |
| Fighter alone, 200 ranks | 100% | 100% | 103 | 1.0 |
| Fighter alone, 600 ranks | 100% | 100% | 62 | 1.0 |
| **With one torch, turning round and round** | | | | |
| Fighter alone, 60 ranks | 93% | 93% | 92 | 0.1 |
| Fighter alone, 200 ranks | 100% | 100% | 78 | 0.3 |

What holds: a torch matters more than ranks, looking round matters nearly as much, and somebody new and alone in the dark dies. That a company of 300 ranks loses more people in the dark than one of 60 is too small a difference to be sure of. It stays longer and kills more of them.

*Since 0.90 a torch calls them from further off. The rows with a torch were fought again and came out the same, within 1 in 40.*

**Across a clearing, from one side to the other.** Forty times a row. The Moon's light is a scholar's own, 8 m. "Round" sees them by it and keeps away. "Straight" runs through the middle.

| Fighters of 150 ranks | Nobody falls | Nobody noticed | Health lost |
|---|---:|---:|---:|
| Alone, blue light, round, running | 95% | 45% | 9 |
| Alone, blue light, round, half as fast | 93% | 48% | 13 |
| Alone, blue light, straight, running | 98% | 3% | 9 |
| Alone, blue light, straight, half as fast | 83% | 3% | 50 |
| Alone, no light, straight, running | 95% | 0% | 9 |
| Alone, no light, straight, half as fast | 88% | 0% | 25 |
| Leading three, blue light, round, running | 93% | 45% | 43 |
| Leading three, blue light, round, half as fast | 93% | 48% | 49 |
| Leading three, blue light, straight, running | 90% | 3% | 66 |
| No light, four, straight, running | 90% | 0% | 51 |
| No light, four, straight, half as fast | 85% | 0% | 90 |

What holds: by blue light, whoever keeps away from them goes unnoticed about half the time, and without it never. What doesn't: that more people live through a single crossing. Whoever keeps running mostly gets through either way. The blue light is worth most to somebody who goes slowly or has to stop.

*For comparison, their neighbours met with no light and no plan. Only six fights a row, so rough:*

| Den | Lesson | Fighter alone, 60 ranks | 200 | 600 |
|---|---:|---:|---:|---:|
| Three grey wolves | 9 | 100% | 100% | 100% |
| Three black wolves | 12 | 0% | 100% | 100% |
| Two Holt hounds | 10 | 0% | 83% | 100% |
| A gulon | 10.5 | 83% | 100% | 100% |
| Two black bristlebacks | 11 | 0% | 0% | 33% |
| A moose | 12 | 0% | 50% | 100% |
| Two gloam hounds | 13.5 | 0% | 0% | 0% |

**To look at them on a Mac, solo, unharmed:** **Wood creatures** on the development panel (**Shift+F12**) takes you to a clearing northeast of Fort Rostock, late in the evening. The wolves that live there keep out of sight for as long as it lasts, and nothing can hurt you. Light your torch with **F**. Five of them come and keep to the edge of your light. You can't hurt them either. Each further press asks for something else: fold up, strike, fall apart, and at last it takes you to a real lot of stones, where nothing is held back.

## Danger, since 0.77

The creator, on 25 December: *"There's still large swaths of land with no danger. Creatures need to be more random and widespread in their environments."* 9,768 creatures live in 3,640 dens, where 5,172 lived in 1,732.

**Dens move.** While nobody is near, a den of the open country wanders, 20 to 60 metres round its marker, more often toward whoever is about than away. Nobody learns a safe line across the land by heart. Dens keep out of earshot of the supply road, where Barrow goes, and of doorsteps ([country.gd](../game/country.gd)).

**Creatures run.** Most of what hunts now runs a little faster than a traveller, for three to five seconds. Then it has to get its breath back. So running away works, if you began early enough and don't run into the next one.

**No two alike.** Whatever hunts draws a temper when it comes into the world, and another when it comes back ([temper.gd](../game/temper.gd)). Each has something to see.

| Temper | What it does | How to know it, and what helps |
| --- | --- | --- |
| steady | like any other of its kind | |
| bold | notices from further off, comes at once, follows further | it doesn't hesitate |
| dogged | out of breath it trots on along your trail, a little slower than you run | it is still there when you stop. Turn and fight, or go far |
| cutter | runs to where you will be | turn |
| lurker | lies flat until you are nearly on it, then comes very fast | look at the grass |
| skulker | keeps beside you, low and out of reach, until you stop, bleed, have your hands full or it has waited long enough | walk at it |
| darter | bites, springs away and comes from another side | wait for it |
| caller | calls first. Everything that hunts and hears it comes, whatever kind it is | kill it first, or be gone |
| wily | badly hurt it runs off, and comes back | don't rest |

Which kinds have which is under `tempers` in creatures.json. Wolves share one between the pack. Rats, crabs, the hive, mossbacks and everything harmless have none.

![Lynx, gulon, beetles and newts](art/danger/kinds.jpg)

![The recolours, each with manners of its own](art/danger/recolours.jpg)

| Kind and variant | Habit | Look | Hits | Bite | xp | Lesson | Drops |
| --- | --- | --- | ---: | ---: | ---: | ---: | --- |
| **wood lynx** | territorial | sand and grey, tufted ears, spotted flanks | 7 | 15 | 58 | 9.5 | lynx pelt 30% |
| shade lynx | territorial | larger and nearly black. Notices from 21 m | 10 | 22 | 88 | 12.5 | lynx pelt 30% |
| **gulon** | territorial | low, dark and shaggy with a pale band. Slower than you, but goes on for ever | 9 | 16 | 66 | 10.5 | gulon pelt 30% |
| hoary gulon | territorial | larger, frosted grey | 13 | 22 | 98 | 13 | gulon pelt 30% |
| **dor beetle** | guardian | knee-high, dull brown, hardly a horn | 3 | 7 | 26 | 3 | beetle horn 5% |
| horned beetle | guardian | green, as long as a wolf, with a pale forked horn | 10 | 17 | 56 | 8 | beetle horn 30% |
| rust beetle | guardian | smaller, rust-red | 8 | 15 | 62 | 8.5 | beetle horn 30% |
| midnight beetle | guardian | huge, blue-black | 16 | 25 | 94 | 12 | beetle horn 30% |
| **pond newt** | pack | small, moss green | 2 | 6 | 22 | 2.8 | newt skin 12% |
| spotted newt | pack | black with yellow spots | 4 | 10 | 32 | 5.5 | newt skin 30% |
| red newt | pack | large, red all over | 6 | 15 | 52 | 8.5 | newt skin 30% |
| white hare | skittish | white | 2 | 0 | 20 | 2.2 | hare pelt 20% |
| blue crab | ambusher | blue. Rushes from 4.6 m | 4 | 9 | 30 | 4 | shell 25% |
| white stoat | pack | white. Calls whatever hunts and hears it | 3 | 9 | 28 | 6.5 | stoat fur 20% |
| moss bristleback | territorial | moss green. Lies flat in the grass | 7 | 20 | 50 | 7 | dusk silk 22% |
| rust bristleback | territorial | rust red. Comes at once, and at where you will be | 6 | 17 | 48 | 6.5 | dusk silk 22% |
| white strider | roamer | white. Keeps beside you and waits | 7 | 17 | 44 | 8.5 | quill 25% |
| ash hound | pack | ash grey. Doesn’t give up, and calls | 8 | 18 | 72 | 11.5 | hound hide 25% |
| black fox | prowler | blue-black | 3 | 4 | 30 | 3.5 | fox pelt 30% |
| red boar | guardian | red-brown. Little patience | 8 | 19 | 62 | 9.5 | tusk 25%, venison 30% |
| white wolf | stalker | white, in the north. Watches from 42 m | 8 | 15 | 68 | 11 | wolf pelt 28% |
| red toad | lunger | brick red | 4 | 14 | 44 | 7.5 | toad gland 30% |

The models were made for the game by [tools/fauna](../tools/fauna/species.py). Nib buys a newt skin for 2 glints, a beetle horn for 4, a lynx or gulon pelt for 5. Nobody makes anything from them yet.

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

### Noticing and following, since 0.77

Metres. "Gives up" is how far off it lets you go, "from home" how far it follows from its den. A temper changes these by a third or more either way.

| Creature | Notices from | Before | Gives up | Before | From home | Before |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| reed stoat, dusk stoat | 12, 14 | 7.5, 8.5 | 24, 28 | 12, 14 | 45, 60 | 14, 18 |
| bristleback, pale, black | 13, 14, 15 | 8.5, 9, 9.5 | 24 | 11 | 50, 50, 60 | 14, 14, 16 |
| grey, crested strider | 17, 19 | 9 | 34, 38 | 16, 20 | 110, 150 | 55, 80 |
| holt, surf, gloam hound | 17, 19, 17 | 9.5, 12, 9.5 | 36, 38, 40 | 18, 20, 20 | 90, 70, 130 | 26, 18, 32 |
| wolves (they watch from 34, before 26) | 12 | 9 | 46 | 36 | 160 | 75 |
| boar (they watch from 18, before 13) | 6 | 3.6 | 30 | 20 | 70 | 30 |
| moose, bears | 6.5, 7 | 4.4, 4.6 | 34, 38 | 24, 26 | 75, 90 | 36, 42 |
| toads | 8 | 5.2 | 20 | 12 | 32 | 16 |
| shingle, red, great crab | 2.8, 3.2, 4.2 | 2.2, 2.6, 3.4 | 8, 8, 9 | 4.5, 4.5, 6 | 10, 10, 12 | 6, 6, 7 |
| mossback, elder | 7.5, 8 | 6, 6.5 | 13 | 8.5 | 14 | 9 |

Both sorts of shed rat are as they were, and so is the hive. A bow reaches 9 metres, so an archer seldom gets a first shot unseen now.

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

The open frontier added fifteen kinds and nine habits. Since 0.77 there are 9,768 creatures in 3,640 dens, the hive included. Only those within 60 m of somebody are awake.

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
| deer | 1,558 | 363 | fields, woods and the felled hill |
| grouse | 1,626 | 346 | fields, woods and moor |
| hare | 940 | 272 | fields, dunes and moor |
| hound | 710 | 325 | woods, far fields and beaches |
| stoat | 731 | 258 | reeds, fields and wood edges |
| bristleback | 616 | 342 | fields and woods |
| wolf | 608 | 165 | the Blackspruce, the downs and the moor |
| boar | 551 | 237 | broadleaf woods, some fields |
| strider | 284 | 198 | far fields, marsh and moor |
| redjaw | 320 | 131 | [the hive](#the-redjaw-hive), and 32 in the open by it and in the Blackspruce |
| fox | 266 | 266 | fields, woods and moor |
| beetle | 212 | 141 | woods and fields; dor beetles near Pebblewick |
| piper | 238 | 45 | beaches and river sand |
| marmot | 190 | 40 | the North Moor |
| toad | 160 | 55 | the marsh and wet banks |
| lynx | 96 | 96 | woods |
| gull | 96 | 26 | beaches and river mouths |
| newt | 70 | 25 | ponds, banks and marsh |
| crab | 82 | 29 | beaches |
| heron | 75 | 49 | marsh and river banks |
| bear | 48 | 48 | deep woods |
| moose | 62 | 43 | marsh and spruce clearings |
| wisp | 45 | 18 | the marsh and the Blackspruce, after dark |
| gulon | 53 | 53 | spruce and moor |
| mossback | 43 | 43 | one here and there, by water and stone |
| seal | 41 | 10 | quiet beaches |
| rat | 39 | 12 | the farms, the malt yard and the first fields |
| mill rat | 8 | 4 | the grain sheds |

Which kinds share a country, and how they thicken with the walk from the nearest spring, is set in `TABLES` in [wilds.py](../tools/penobay/wilds.py), and for the 1,908 dens of 0.77 in [prowl.py](../tools/penobay/prowl.py).

## The Upper Lakes

The real animals of the [Upper Lakes](upper-lakes.md#what-lives-up-here). Models by [lakes.py](../tools/fauna/lakes.py), habits in [lake_life.gd](../game/lake_life.gd). Nothing bought or downloaded.

![The herd going by, and drinking; otters, a loon, a beaver at dusk, and a camp jay](art/upper/lake-animals.jpg)

*By Talon Bend, where they were tried out. [lake_views.gd](../game/tests/lake_views.gd) takes more.*

**What players are meant to work out.**

- *trek* (caribou): the whole herd has a place to be at every hour, whether or not anybody is there. It grazes round the hills, sets out in the afternoon, walks down to the lake in a long file, drinks, and walks back. At night it lies down. Stand still by the way and they part round you, close enough to touch. Run at them and those nearest start aside. Strike one and they all run. A cow never hurts anybody. A bull does when he has been struck, or when somebody keeps walking after him, right at his side, for two and a half seconds. Then he charges once, and leaves. Bulls are larger and darker, and let people come nearer.
- *diver* (loon): sits out on the water where nobody walks. It goes under at 17 m from a runner and at 8 from somebody who stands still, and comes up five to twenty metres further on. Now and then it goes under for a fish. **At night it calls, and another answers** from the next water, five to ten seconds later. Three or four times in ten the first has something to add. It comes to one exchange in two minutes or so, from dark to dawn. It carries 900 m. A frozen lake has no loons: they are at sea.
- *builder* (beaver): asleep in its lodge from seven to eighteen o'clock. From dusk to dawn it swims, comes ashore to gnaw for ten seconds or so, and swims again. At 11 m from a runner, or 5 from somebody quiet, it lifts its tail, slaps the water once and is gone for twenty seconds. If it is ashore it runs for the water first. Within 60 m everything that was at its ease looks round, deer, birds, moose and all.
- *romp* (otters): in the water, out of it, over each other. Stand still within 24 m for three seconds or a little more and they come, sit up in a half ring two or three metres off, and look. A quarter of a minute later they have seen enough, and want nothing to do with you for half a minute. Run at them and they are under.
- *guest* (camp jay): keeps to the trees, about 20 m from its fire. Rest for four seconds within 9 m of the fire and it flies down, hops nearer, and stays while you do. It flits off a little way when somebody runs past. **What you do to one, happens to you.** Its three hits are your whole Health: one hit takes a third of it, and whoever kills one goes down with it. It can't happen by accident. Walking into one does nothing until one has pressed after it for seven tenths of a second. An arrow is always meant.

| Kind and variant | Habit | Hits | Bite | xp | Lesson | Drops |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| **caribou** | trek | 5 | 0 | 20 | 2 | venison 45% |
| caribou bull | trek | 10 | 15 | 62 | 7.5 | venison 50%, antler 35% |
| **loon** | diver | 2 | 0 | 8 | 0.5 | feather 30% |
| **beaver** | builder | 4 | 0 | 14 | 1.5 | none |
| **otter** | romp | 4 | 0 | 14 | 1.5 | none |
| **camp jay** | guest | 3 | its own | 1 | 0 | none |

**Where the herd goes** stands in [herds.json](../game/data/herds.json), in metres and hours. A den holds twelve at most, so a herd of 45 is four dens, all with their markers near the way. They find their herd by themselves.

**The markers of loons, beavers and otters stand on dry land at the shore.** They find the water by themselves, up to 60 m off. A jay's marker stands by the fire.

**Their voices** are made by [lake_sounds.py](../tools/lake_sounds.py), with no recording behind them. Who calls and when follows from the hour alone, so the server says nothing about it and everybody hears the same. From more than 170 m off one hears more of the lake than of the bird.

**Not made:** the jay takes no food out of a pack. That would touch what is saved, and a fair way to get it back.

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

## From the loggers' tales

**Spoilers.** What they tell in Cedarhearth about the [upper lakes](upper-lakes.md), and it's all true. Built in [tall_tales.gd](../game/tall_tales.gd), modelled by [tales.py](../tools/fauna/tales.py). The idea comes from the lumberjacks' own tales. The animals, names and rules are ours.

![The slantback on its back, the Bailiff on his road, candle moths at a torch, and a sorry sitting behind somebody](art/upper/tall-tales.jpg)

*At play zoom and nearer, on land that was there already.*

| Kind and variant | Habit | Hits | Bite | xp | Lesson | Drops |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| **slantback** | hillwalker | 30 | 44 | 190 | 15 | venison 50% |
| old slantback | hillwalker | 42 | 50 | 260 | 22 | venison 50% |
| **candle moth** | torchmoth | 1 | 0 | 0 | 0 | none |
| **sorry** | ashamed | – | 0 | 0 | 0 | none |
| **the Bailiff** | bailiff | 130 | 58 | 430 | 25 | venison and a shed antler, always. Now and then a red undersuit |

### The slantback

- **What one sees.** A shaggy goat as heavy as a bear, going round its hill, always with the hill on its left. The legs on that side are short. On its own slope it stands upright. On flatter ground it leans.
- **In front of it, or above it,** it lowers its horns, and then it charges as a brown bear does. It never bluffs.
- **It minds nobody behind it or below.** It can turn some 45° downhill and no more.
- **Struck from there, it tries all the same,** if somebody stands within 4 metres. It leans over for a second and a half. Whoever steps back in that time spoils it. Whoever stays sees it go over.
- **It lies there for five and a half seconds.** Nothing glances off, and each blow does 1.4 times as much.
- **Then it's wiser for ten seconds.** It runs all the way round the hill to have you in front of it again.

*Measured with bots on a round hill, eight fights each. "Nerve" steps out of the charge on the downhill side a third of a second after it begins, and runs in. "Two" has one in front and one below.*

| Ranks | How | Won | Seconds | Times over | Health lost, each |
| --- | --- | ---: | ---: | ---: | ---: |
| 300 | walks at it and hits | 0 of 8 | 14 | 0 | all |
| 300 | alone, with nerve | 8 of 8 | 39 | 3 | 26 |
| 300 | two | 8 of 8 | 24 | 2 | 0 |
| 700 | walks at it and hits | 7 of 8 | 17 | 0 | 235 |
| 300 | *the old one,* alone, with nerve | 8 of 8 | 67 | 4 | 30 |

A bot never loses its head. A person will take more.

### The candle moth

- **By day** it sleeps flat on a trunk, a little above a head, and looks like what grows there.
- **By night** it flutters about that trunk until it sees a torch: from 26 metres when the torch is fresh, and less as it burns down.
- **It settles about whoever holds it,** mostly at their back, out of the way of a sword, and drinks. The torch burns down by three quarters as fast again for each one there, up to four. So with four or more it goes four times as fast, and a night's torch is gone in nine minutes. *Measured on the server: 153 seconds of torch in 40 seconds, with six there.*
- **What's left of a torch is one number, on the server.** How far it shines, how far the things in the Blackspruce keep off and how soon it gutters all follow from it.
- **Its wings shine** with what it has drunk. That's the only thing that shows. The log says once that something pale has settled there.
- **To be rid of them,** put the torch out, or walk on. They fly at 2.7 metres a second and go no further than 48 metres from their trunk. Embers, the Moon's light and lamps are nothing to them.
- **They hurt nobody,** and one blow of anybody's is enough. There is another after 40 seconds. It teaches nothing and leaves nothing.

### The sorry

One says "a sorry", and "two sorries". **No line in the game explains it, and nobody is ever funny about it.** Please keep it so.

- **What one hears.** By night, among hemlocks and spruces, somebody weeping who would rather not be heard: four small breaths, each fainter, then a sniff, then a while of nothing. Every one has a voice of its own. Its shoulders go up and down in time with it. [weeping_sounds.py](../tools/weeping_sounds.py) makes it.
- **What one finds.** Something knee-high in a skin two sizes too large, with warts, sitting with its face in its paws. Its eyes are good.
- **Come at it and it goes to pieces.** It can bear to be listened to from a little way off. Looked at from within 6.5 metres it bears two and a half seconds, and within 3.4 metres half a second. Then there's a puddle, and silence, and it isn't back until another night. The puddle dries.
- **Turn your back, stand still and leave it be.** Everybody within 14 metres has to. After eight seconds it gets up and comes, a few steps at a time, stopping to see whether it's still all right. It sits down behind whoever is nearest, looks where they look, and stops weeping.
- **Whoever peeks as it comes** makes it stand where it is. Near enough, that's the end of it.
- **When it has sat there for 25 seconds** it can bear a glance: three seconds, before it's too much. It hides its face.
- **Walk off, and that's all right.** It sits a while longer, goes home, and doesn't weep again that night.
- **It can't be struck,** by blade or arrow. It teaches nothing and leaves nothing. What there is to have is that it stops.
- **By day** there's nothing there.

### The Bailiff

- **What one sees.** The front of a bear, the back of a moose, and moose antlers hung with other people's washing. There is one.
- **He walks one road, up and back, all day,** at 1.7 metres a second, and stands 45 seconds at each end. He does it whether anybody is there or not. By night he stays at the end he has come to. The road is a list of points in [named.json](../game/data/named.json).
- **He leaves alone whoever stands aside.** Whoever is less than 9 metres ahead and 2.6 to the side is in his way. He stops and lowers his head. After three and a half seconds he comes through.
- **Struck, he fights as Old Marrow does.** He charges in a straight line, and is dazed when he misses.
- **When he loses 7 hits within 6 seconds, the undersuit falls off,** and he stops to pick it up. That takes 4 seconds. He bites nobody, nothing glances off him, and each blow does 1.25 times as much. It can't happen again for 14 seconds after that. So it pays to strike together.
- **The red undersuit** comes as Old Marrow's claw does: one time in twenty at first, and likelier each time he leaves nothing. It's a shirt to be seen in and does nothing else. He is back after 40 minutes.
- **No tracks yet.** The game has nothing that leaves prints on bare ground.

*Measured on the server with the [balance suite](../game/tests/balance.gd)'s bots, six fights each.*

| Company | Won | Seconds | Falls |
| --- | ---: | ---: | ---: |
| two Fighters and a Healer, 500 ranks | 0 of 6 | 51 | 3.7 |
| three and one, 500 | 5 of 6 | 98 | 1.8 |
| three and two, 500 | 6 of 6 | 45 | 1.0 |
| two and one, 900 | 6 of 6 | 53 | 0.5 |
| *Old Marrow,* three and one, 500 | 0 of 6 | 66 | 4.0 |

Without the washing, three and one of 500 lost all eight fights. So he is easier than Old Marrow for those who strike together, and about as hard for those who don't.
