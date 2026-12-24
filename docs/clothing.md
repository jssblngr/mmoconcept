# Clothing, dyes and equipment

*Started 24 December 2026. **Decided** is the creator's own word. **Built** is on the branch `claude/clothing-and-equipment`, not on `main`. **Proposed** waits for an answer.*

[What was decided about equipment before](crafting-and-equipment.md) · [Who makes what](crafting/goods.md) · [Characters](traveler.md)

## Decided by the creator

- **Your people decides some of what you can wear.** "Race dictates some equipment choices: Halflings and Frosk can't wear shoes or boots, for instance." *24 December.*
- **A newcomer steps ashore in their own plain clothes,** not in the painted outfit. *24 December.*
- **About five named dyes, dipped and mixed.** "Dying a piece of clothing uses a whole dye, but only dyes it a certain level. Applying multiple dyes moves it across a spectrum. Getting to black is incredibly difficult. Getting to white is impossible." *24 December, in place of the twelve fixed colours agreed just before.*
- **Outfits swap, and alchemists can make clothing dyes.** *23 December.*
- **A short, horizontal list.** No treadmill. Real armour is rare and worn for good. Numbers stay hidden. *20 December.*
- **Training decides which weapons you can use,** a new character starts with the captain's dagger, and the first real sword is bought or crafted. *24 December, with the class session.*

### What follows from "no shoes or boots"

- Both peoples are already modelled barefoot, so nothing has to be drawn again.
- **Not built yet.** Today every newcomer starts in hide boots, Halflings and Frosk too, and they can buy the Surf boots. The boots just don't show on their feet.
- **To settle:** what those two start with instead, what happens to boots they already own, and which other peoples have a rule of their own.

## Built: clothes that show

![All fourteen in clothes they chose](art/clothing/all-fourteen.jpg)

| | |
| --- | --- |
| ![In the town at play zoom](art/clothing/town.jpg) | ![Standing, from behind, running and swinging](art/clothing/moving.jpg) |

- **What you wear is what everyone sees:** shirt, trousers, boots, four cloaks, the circlet and the Healer's white, on all fourteen bodies, with every face, hair, beard, hide and coat from Plash's mirror.
- **Two looks, one switch.** Your people's painted outfit is kept whole. **Shift+G**, or the button under your figure on the character page, changes between it and your own clothes. Changing a garment shows it by itself. A newcomer is in their own clothes from the moment the hood comes off, at the mirror and on deck too. Travellers from before stay in the painted outfit until they change something.
- **A dye is only a colour.** The paint keeps its folds, weave and stitching. A new one is one line in [tailoring.gd](../game/tailoring.gd).
- **Saved and shared.** One bit a traveller on the wire, protocol 59, version 0.66.0 for now. Other branches use 57 to 59 too, so the numbers are settled when this joins `main`. Saves stay archive 17.

**Kept from `character-quality-pass`:** the fourteen bodies in shirt sleeves, the dyes, the four cloaks in three cuts on live cloth, the circlet, the switch. **Left there:** its skins, hair, face shapes and head sizes, which 0.60 replaced, and its version numbers. That branch is untouched.

**Made for it here,** by [gear.py](../tools/looks/gear.py) from that branch's files:
- The old heads are taken off. Where a painted plait or throat was one piece with the shirt, the shirt is mended and painted over.
- Hands, arms, legs and tails take the colours and markings of today's faces.
- The Halfling woman has a new neck, by the creator's direction: "Put the male halfling neck in its place but slimmer", "just a straight cylinder and then modeled to look like a neck". Her head sits 3.6 cm lower, on her shoulders. The broad jaw shadow painted on her skin made it look bent still, so over a shirt her neck has one even tone. Her shoulders were lopsided, one of them under a kerchief that is gone: the good one is now copied to the other side. In the painted outfit she is as she was. [Her neck now](art/clothing/halfling-neck.jpg).
- The circlet is fitted to today's skulls.

### Known flaws
- **The Halfling woman isn't finished.** The creator on her neck and shoulders, 24 December: "kind of better. Still not perfect but it'll do for now." Come back to her.
- Up close some shirt collars are ragged, the Halfling man's and the Knott woman's most. At play zoom it doesn't show.
- Thick hair covers part of the circlet, and long hair may pass through a cloak.
- A hood can't be raised over your own clothes yet. The button is there and does nothing you can see.
- The Healer's white shows on whoever wears it, but only Healers can.

### What it costs
- **About 61 MB** more to download.
- **Moving the cloth:** six travellers running in long cloaks take 6 to 7 ms a frame on the Linux machine used here, against 2 to 3 ms in their painted outfits. That is a slow machine, but it is two to three times as much. The creator, told of this on 24 December: "frame rate is fine." No measurement with a long cloak has been reported, and cloaks aren't being cut down for speed. If it's ever needed, travellers further off can have theirs worked out every second frame.
- Nothing extra while nobody shows their own clothes.

### Checked
Linux, Godot 4.7.2: the new `tests/clothes.gd` (every body with every face, hair, beard, ornament and cloak), the core suites, saves, accounts, sharing, wire, voyage, mirror, select, `life.sh`, `shared.sh` and `online.sh`. `tests/hunt.gd` used to expect a cloak *not* to show and now expects it to. The long fishing, felling and forge simulations were not all run, since nothing there changed. **Nobody has seen it on a Mac.**

### On the Mac (5 minutes, solo)
1. Copy `clearing-v1.json` from `~/Library/Application Support/Godot/app_userdata/The Clearing` first.
2. In GitHub Desktop switch to `claude/clothing-and-equipment`, pull, let the longer import finish and press **F5**.
3. **Shift+G**. Then **C** and change shirt, trousers and cloak. Run, turn hard, stop, swing at a rat in a long cloak.
4. **J** steps through the peoples. Is anybody's neck or collar wrong at your usual distance?
5. **F3** in the square with a long cloak on. What is the frame rate, beside your painted outfit?

## The villagers' dyes

The looks session has dyes of its own for the *painted* outfits, on `claude/zealous-hamilton-fny8lc`, not on `main`: outer cloth, under cloth and third, with aprons and hats. The villagers wear them. They and these are for different figures and go together. Both branches changed the shader for travellers' colours, so whoever joins second has some sorting out to do. *A possibility:* travellers could one day dye their painted outfit too.

## Proposed: clothing and dyes

*To be agreed with the creator, a question or two at a time.*

1. **Five dyes and how they mix.** *A trial on shirts, nothing in the game yet. The rule and its numbers are in [dyes.py](../tools/dyes.py).*

   ![Five dyes, mixes and the road to black](art/clothing/five-dyes.jpg)

   | Dye | From | How hard to come by |
   | --- | --- | --- |
   | Madder | madder root, Iri's plot | Easy |
   | Hemlock | hemlock bark | Easy |
   | Gale | sweetgale, the marsh edge | Some walking |
   | Woad | woad. *A new plant: the Surf boots are said to be dyed with it, but it grows nowhere yet* | Some walking |
   | Whelk | dye whelk on Ebbrock, at low water | Hard |

   - **Each dip soaks in less than the last,** because the cloth fills up. The first dips decide the colour, and a mistake can hardly be put right.
   - **Dye only ever darkens.** So white can't be reached, and the Healer's linen stays theirs alone. The lore session reports why it is white, in the creator's words: "white represents the purest form of light, uncorrupted". Undyed linen is therefore cream, and nothing sold or made for others may be as white.
   - **Black** takes at least twelve pots in the right shares, mostly woad and madder. Madder, gale and woad in turn never quite get there: it stays a very dark brown. *Weak point:* on cloth many things look nearly black after about twelve dips. If that's too easy, a cloth can be made to hold less.
   - **The mixes are for players to find.** The game would name what they get, and never print the recipe.
   - **What it costs to build:** a garment then has a colour of its own, so clothes have to be kept one by one, each with its colour, in the satchel, in saves and to other players. Today a shirt is only an item in a pile. The held branch `claude/making-goods` already keeps made things one by one.
2. **A garment and its colour come apart.** A tailor makes the shirt, an alchemist the dye. Any garment can be dyed again. Today "Madder shirt" is one thing.
3. **One cut for all seven peoples.** A garment is one item and every body has its own fit, as the cloaks have now. New shapes cost fourteen fittings each, so few cuts and many colours.
4. **The starting shirt** is sea green today, so it is already dyed. *I suggest undyed linen,* and sea green becomes a colour to come by. Clothes people already have keep theirs.
5. **Vey, Ula, Iri and Tarn** go on selling the plain things. Makers sell what's better or rarer.

## Later: equipment

Left by the [class session](https://github.com/jssblngr/mmoconcept/blob/claude/lore-classes/docs/arms.md) for this page: what each weapon does, one thing that sets each apart, two-handed things, what armour takes in and costs, and what today's sword becomes. **Decided since:** the forge moves from Pebblewick to Fort Rostock, as the class session reports. **Nothing of this is built.**
