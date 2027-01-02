# Clothing, dyes and equipment

*Started 24 December 2026. **Decided** is the creator's own word. **Built** is on `main` since 0.86.0, 25 December. **Proposed** waits for an answer.* **Spoilers:** for the creator and whoever builds it.

[What was decided about equipment before](crafting-and-equipment.md) · [Who makes what](crafting/goods.md) · [Characters](traveler.md)

## Decided by the creator

- **Your people decides some of what you can wear.** "Race dictates some equipment choices: Halflings and Frosk can't wear shoes or boots, for instance." *24 December.*
- **A newcomer steps ashore in their own plain clothes,** not in the painted outfit. *24 December.*
- **About five named dyes, dipped and mixed.** "Dying a piece of clothing uses a whole dye, but only dyes it a certain level. Applying multiple dyes moves it across a spectrum. Getting to black is incredibly difficult. Getting to white is impossible." *24 December, in place of the twelve fixed colours agreed just before.* **The five** are madder, gale, woad, hemlock and whelk: "love it!" One of them is exceedingly rare to craft: "agree with blue being the rare one!" Black becomes rare with it.
- **Outfits swap, and alchemists can make clothing dyes.** *23 December.*
- **A short, horizontal list.** No treadmill. Real armour is rare and worn for good. Numbers stay hidden. *20 December.*
- **Four plain garments are the baseline:** "a generic cloth shirt, cloth pants, standard boots, and a standard cloak, I think that's all we need. Other items would be build in new sessions based on the standards developed here." How the four cloaks there are come to players is for later, "once the baseline equipment models are set". *25 December.* [The standard](#the-standard-a-new-garment).
- **Empty hands hang at ease:** "similar to the concepts, with the hands just down by their side". *25 December.*
- **Training decides which weapons you can use,** a new character starts with the captain's dagger, and the first real sword is bought or crafted. *24 December, with the class session.*

### What follows from "no shoes or boots"

- Both peoples are already modelled barefoot, so nothing has to be drawn again.
- **Not built yet.** Today every newcomer starts in hide boots, Halflings and Frosk too. The boots just don't show on their feet. *Since 0.115.1 Tarn won't sell them the Surf boots, and says why.*
- **To settle:** what those two start with instead, what happens to boots they already own, and which other peoples have a rule of their own.

## Built: clothes that show

![All fourteen in clothes they chose](art/clothing/all-fourteen.jpg)

| | |
| --- | --- |
| ![In the town at play zoom](art/clothing/town.jpg) | ![Standing, from behind, running and swinging](art/clothing/moving.jpg) |

- **What you wear is what everyone sees:** shirt, trousers, boots, four cloaks, the circlet and the Healer's white, on all fourteen bodies, with every face, hair, beard, hide and coat from Plash's mirror.
- **Two looks, one switch.** Your people's painted outfit is kept whole. **Shift+G**, or the button under your figure on the character page, changes between it and your own clothes. Changing a garment shows it by itself. A newcomer is in their own clothes from the moment the hood comes off, at the mirror and on deck too. Travellers from before stay in the painted outfit until they change something.
- **A dye is only a colour.** The paint keeps its folds, weave and stitching. A new one is one line in [tailoring.gd](../game/tailoring.gd).
- **Saved and shared.** Others are told whether somebody shows their own clothes, what they wear and whether their weapon is away, in the short messages for a crowd too. Version 0.86.0, protocol 77, archive 30. Older saves open, but not the other way round.

**Everything comes off** *("need to be able to unequip stuff fully anyway", the creator, 24 December)*

![In hand and put away, on both pages](art/clothing/put-away.jpg)

- **One way for all of it:** double-click it, or drag it off, on the Character page and in the satchel. Clothes go back in the bag. The bag itself stays and says why.
- **What's put away looks put away.** The hand is empty, and the sword, torch and ember hang at the belt in the satchel, marked while they're in hand.
- **The sword can be put away,** with 1 on the bar too. It comes out by itself for the first blow, so nobody is caught without it. Others see an empty hand. It isn't saved.
- **Underwear and bare feet when everything is off,** the creator's choice, 24 December: "underwear and bare feet would be the standard, wouldn't they????" Built for all fourteen bodies.
  - Linen shorts, with a band round the chest for the women, plain on purpose. Any mix works: a shirt and no trousers, trousers and bare feet, a cloak and nothing under it.
  - **Frosk and Minou, 25 December.** [Beside their paintings](art/clothing/frosk-minou.jpg) and [in every pattern](art/clothing/coats.jpg). Fur or hide goes from head to foot in whatever coat, hide, pattern and marking colour was chosen at the mirror, for each of the twenty faces. The Minou have paws with claws, and a tail that comes out of the seat of the linen. The Frosk stand on their own webbed feet.
  - The bodies follow [painted sheets of each people](art/concepts/bodies/README.md) from the front, the side and the back. [Paintings and game side by side](art/clothing/bodies.jpg), [the necks up close](art/clothing/necks.jpg) and [half dressed, and in every cloak over nothing](art/clothing/half-dressed.jpg).
  - Neck, arms and hands are one skin. Head and neck fade into one colour where they meet, for each of the five faces and any skin colour chosen.
  - Trousers are one pair, down to the ankles over bare feet, or tucked into the boots. Boots have a whole cuff and tunics a whole hem, where the painted clothes were torn under each other.
  - Under a cloak, bare shoulders draw in to fit, and what no view can see is left out.
- **Empty hands hang as in the paintings,** thumbs forward and backs of the hands outward, on everybody, clothed, Frosk and Minou too. They half close at a run. The grips for sword, torch, bow and moonstone are as they were.
  - Halflings go barefoot whatever they own.

**Kept from `character-quality-pass`:** the fourteen bodies in shirt sleeves, the dyes, the four cloaks in three cuts on live cloth, the circlet, the switch. **Left there:** its skins, hair, face shapes and head sizes, which 0.60 replaced, and its version numbers. That branch is untouched.

**Made for it here,** by [gear.py](../tools/looks/gear.py) from that branch's files:
- The old heads are taken off. Where a painted plait or throat was one piece with the shirt, the shirt is mended and painted over.
- Hands, arms, legs and tails take the colours and markings of today's faces.
- The Halfling woman has a new neck, by the creator's direction: "Put the male halfling neck in its place but slimmer", "just a straight cylinder and then modeled to look like a neck". Her head sits 3.6 cm lower, on her shoulders. The broad jaw shadow painted on her skin made it look bent still, so over a shirt her neck has one even tone. Her shoulders were lopsided, one of them under a kerchief that is gone: the good one is now copied to the other side. In the painted outfit she is as she was. [Her neck now](art/clothing/halfling-neck.jpg).
- The circlet is fitted to today's skulls.

### Known flaws
- **In a cloak over nothing:** a speck of skin on the Dwarf woman's chest and by the Dwarf man's collar, close up. In a swing the bare arm goes through the front edge of a short cloak.
- **Tunic hems:** where the painted border was torn, the new hem is plain cloth, so a border may stop short. Close up a faint line shows where the new cloth begins. The Knott woman keeps a little dark fringe in front.
- **The Minou stand flat on their paws.** The painted woman stands on her toes, but the walk was made for a flat foot.
- **The Minou woman's skirt is open in front and behind,** so with no trousers on, the linen shows through it. Her points were kept as they were painted.
- **The Frosk man's left shin is stretched** when he stands: its bone sits in front of his ankle. He has it in his clothes too.
- **The Frosk woman's sleeves take the colour of her hide** while she wears a tunic. Older, and only on the clothed figure.
- **Folds of skin behind the armpits** show from the back, close up, the Human man's most.
- **Knees are always a little bent.** That is the standing pose of every figure, not the bodies. The paintings stand straight.
- **The Halfling woman isn't finished.** The creator on her neck and shoulders, 24 December: "kind of better. Still not perfect but it'll do for now." Come back to her.
- Thick hair covers part of the circlet, and long hair may pass through a cloak.
- A hood can't be raised over your own clothes yet. The button is there and does nothing you can see.
- The Healer's white shows on whoever wears it, but only Healers can.

### What it costs
- **About 75 MB** more to download. The fourteen bodies are 24 MB of that: about 1 MB each and their pictures, of which a Frosk or a Minou has eight more for the patterns. Only the one chosen is loaded.
- **Triangles:** a bare body draws 15,500 to 16,400, its hands among them, a Frosk or a Minou 12,000 to 14,500. The clothed figure draws none of its own then.
- **Moving the cloth:** six travellers running in long cloaks take 6 to 7 ms a frame on the Linux machine used here, against 2 to 3 ms in their painted outfits. That is a slow machine, but it is two to three times as much. The creator, told of this on 24 December: "frame rate is fine." No measurement with a long cloak has been reported, and cloaks aren't being cut down for speed. If it's ever needed, travellers further off can have theirs worked out every second frame.
- Nothing extra while nobody shows their own clothes.

### Checked
Linux, Godot 4.7.2: the new `tests/clothes.gd` (every body with every face, hair, beard, ornament and cloak), the core suites, saves, accounts, sharing, wire, voyage, mirror, select, `life.sh`, `shared.sh` and `online.sh`. `tests/hunt.gd` used to expect a cloak *not* to show and now expects it to. The long fishing, felling and forge simulations were not all run, since nothing there changed. **Nobody has seen it on a Mac.**

*25 December, the bodies cleaned up, on `claude/body-cleanup`.* Linux, Godot 4.7.2: clothes, guise, voyage, hair, traveler, satchel, wire, chunking, archery and sharing pass, and `life.sh`. `tests/clothes.gd` now also checks that no seam of a body would tear as it bends, that each of the fifty faces ends on its neck, that hands hang thumbs forward and still close round a sword, and that cloaks, cuffs and hems are there when they should be. *Later that day the Frosk and the Minou.* The same suites pass, now for all fourteen. `tests/clothes.gd` also checks that a coat is the same on head and body, that nobody has two tails or none, and that no cloth is stretched between the legs at a run. The ten bodies from before come out of the changed builder byte for byte the same. `tests/hands.gd` fails two checks, a packet's size and a page's example. It fails them just the same without this work. All ten bodies were looked at in rendered pictures: from four sides, all five faces, half dressed, in all four cloaks, running and swinging, and from the game's camera. Not looked at: every dye with every mix, and any of it at play on a Mac.

*25 December, joined with `main` 0.84.0.* Two things were new for both sides, and both hold:

- **A crowd.** `main` tells of a crowd in a few bytes a head and had no word for gloves, own clothes or a weapon put away. Now it has: one byte more for each person's looks, sent only when they change, and one for one's own row. `tests/picture.gd` compares both kinds of message with half of its people in their own clothes. Thirty others in clothes and armour take 904 draw calls on the screen, against 717 in their painted outfits, and 3% more triangles (`tests/crowd_views.gd -- dressed`). *Counted on Linux. The frame rate on a Mac isn't known.*
- **Two weapons and a Fighter's ember.** **1** goes from one weapon to the other. With only one it is put away, as before. A weapon that is away comes out when it is asked for by name. A Fighter's ember has its place at the belt, as a Healer's has.

**Linux, Godot 4.7.2, isolated saves, after the join.** 0 failures in about eighty suites, the long ones among them (forge, felling, fishing, teachers, balance, group, hive fights, workshop), and in `life.sh`, `shared.sh` and `online.sh`. `tests/worn.gd` makes 3,663 checks and `tests/picture.gd` about 150,000. The first run of `shared.sh`, on a machine busy with four other suites, lost sight of a player as they changed bodies. That was a fault, and [what was wrong](playtesting.md#086--your-own-clothes) is put right.

**These fail on plain `main` 0.84.0 just the same,** compared side by side: `crossings` (in the wild North wood one newcomer in three falls, and it expects two), `west` (3,615, the same lines), `walls`, `relief`, `expedition`, `cost`, and a time limit in `hands` that this machine misses either way. `tests/atlas.gd` had counted Tarn's goods without the new rod. That is put right here.

![Thirty others at the font, each in clothes or armour of their own](art/clothing/crowd.jpg)

### On the Mac (5 minutes, solo)
1. Copy `clearing-v1.json` from `~/Library/Application Support/Godot/app_userdata/The Clearing` first.
2. In GitHub Desktop pull `main`, let the longer import finish and press **F5**.
3. **Shift+G**. Then **C** and change shirt, trousers and cloak. Run, turn hard, stop, swing at a rat in a long cloak.
4. **Next look** on the development panel (**Shift+F12**) steps through the peoples. Is anybody's neck or collar wrong at your usual distance?
5. **F3** in the square with a long cloak on. What is the frame rate, beside your painted outfit?
6. **C**, and take everything off, a piece at a time. Look at the neck from the front, the side and behind, zoomed right in. Then only trousers, only boots, only the shirt, and a cloak over nothing. Run and swing in each.
7. Stand still with nothing in your hands. Do they hang as you wanted?

## The villagers' dyes

The looks session has dyes of its own for the *painted* outfits, on `claude/zealous-hamilton-fny8lc`, not on `main`: outer cloth, under cloth and third, with aprons and hats. The villagers wear them. They and these are for different figures and go together. Both branches changed the shader for travellers' colours, so whoever joins second has some sorting out to do. *A possibility:* travellers could one day dye their painted outfit too.

Asked for on 24 December, for the next time the villagers' cloth is worked on. Not done yet:

- **Sella's** linen clearly the whitest of all.
- **Ena,** the other healer, some white as well.
- **Tolliver and Maud** toned down a little.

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
   - **The rare one is blue,** decided. Calculated with the same rule: without woad no number of pots gives black (24 pots end at a dark plum), and black takes six blue ones among twelve. So a rare blue makes blue, green, teal, slate and black rare, while red, rose, orange, gold and brown stay open to everybody. A rare red would close the warm half and leave black to blue and bark: 24 pots without any madder get there.
   - **Where the blue comes from,** the creator's direction, 24 December: "Wisplight is a rare drop from enemy wisps and it creates a blue hue in an alchemy dye recipe. However, killing a wisp is HARD. They're not aggressive, run away from you when you approach at the same speed you run, and are incredibly hard to hit except for the most experienced fighters, and even then, it's like rolling a dice to hit one."
     - *Today:* marsh wisps already lead you on and wait, after dark. They have 9 health, and one in four drops wisplight, which Nib buys for 5 glints. All of that would change.
     - *Proposed:* let cleverness help as well as luck: two people closing in, a wisp cornered against water, a good arrow. Not built. It belongs with whoever has the creatures.
     - *It fits the lore as it stands* (`docs/lore.md` on `claude/lore`): the marsh wisps are lost souls that can be struck and are "very hard to hit even for high level fighter classes", and a person's own wisp can't be struck at all. So nobody can hunt a player. It also means every blue shirt has a lost soul in it, which players may come to think about.
     - *Who builds it:* the wisp session, on `claude/lore-wisp`. The drop will be far rarer than today's, so no number here counts on it.
     - *Proposed by the lore session, for the creator to say yes or no to* ("Rare blue" in `docs/lore.md` on `claude/lore`): **a second, patient way** that is found and never told. Woad also holds if the wet cloth hangs in the open for a whole night under a full moon. The two blues look alike, except in a scholar's moonlight. *A snag:* the crafting plan says [never to tie a good to one phase of the moon](crafting/making.md), because somebody who plays at the same hour every evening could wait very long for it.
   - **Then today's cheap blues have to go from the shops:** the Surf boots cost 15 glints (1 until 0.115.1), and the sea green starting shirt has blue in it. Whoever has them keeps them.
   - **The mixes are for players to find.** The game would name what they get, and never print the recipe.
   - **What it costs to build:** a garment then has a colour of its own, so clothes have to be kept one by one, each with its colour, in the satchel, in saves and to other players. Today a shirt is only an item in a pile. The held branch `claude/making-goods` already keeps made things one by one.
2. **A garment and its colour come apart.** *How it fits the crafts, proposed:*

   | Step | Who |
   | --- | --- |
   | Find the root, leaf, bark or shell | Anybody |
   | Boil it to a pot of dye, with vinegar and sea salt to make it stay | **Alchemy**, the Assayer's steady work. The rare one is a recipe to find |
   | Weave the linen and cut the shirt, undyed | **Tailoring** |
   | Dip it: one pot, one dip | Anybody with a pot and a shirt |
   | See beforehand what a dip will do, dye borders apart from the cloth, patterns | **The Dyer,** Tailoring's third speciality |

   So no one needs a guild to colour a shirt, but black, or a colour hit exactly, is worth paying a Dyer for.
3. **One cut for all seven peoples.** A garment is one item and every body has its own fit, as the cloaks have now. New shapes cost fourteen fittings each, so few cuts and many colours.
4. **The starting shirt** is sea green today, so it is already dyed. *I suggest undyed linen,* and sea green becomes a colour to come by. Clothes people already have keep theirs.
5. **Vey, Ula, Iri and Tarn** go on selling the plain things. Makers sell what's better or rarer.

## Where the bodies come from

The bodies under the clothes start from MakeHuman's CC0 anatomy, already pinned and credited in [the character notes](traveler.md), with two more of its CC0 shapes from the same version (124 files in all, [makehuman.json](../tools/makehuman.json)). They are drawn out to the outlines of the sheets in `docs/art/concepts/bodies/flat`, and the paint is laid on from there. The hands are the clothed figures' own. Those sheets were made with Google's Nano Banana from the creator's own sheets, each with its prompt beside it. [What to check before such pictures ship](nano-banana.md#rules). `python3 tools/makehuman.py <scratch>` fetches the anatomy and `python3 tools/looks/under.py <scratch>` makes all fourteen.

| Tool, in `tools/looks` | What it does |
| --- | --- |
| [under_fit.py](../tools/looks/under_fit.py) | Fits the anatomy to the paintings, within a millimetre or two of their outlines |
| [under_cloth.py](../tools/looks/under_cloth.py) | Cuts the linen, the trousers, and the clean cuffs and hems |
| [under_neck.py](../tools/looks/under_neck.py), [under_hands.py](../tools/looks/under_hands.py) | Take the neck up into the heads, and sew on the hands |
| [under.py](../tools/looks/under.py) | Puts it together, says which garment hides what, and paints it |
| [under_board.py](../tools/looks/under_board.py) | Pictures to judge by: beside the paintings, necks, faces, half dressed, cloaks, moving, the game's camera |

### Fur and hide

A skin has one colour, so its painting could be laid on. A Frosk or a Minou can be any of 15 hides or 17 coats in eight patterns, so [under_hide.py](../tools/looks/under_hide.py) takes the paintings apart: where they are pale, where they are marked, and how light they are beside that. The game's colours go through those parts, as on the heads. Near the neck each pattern goes over into the one on the heads. The spots of the Minou woman and the stripes of the man are the painter's own, the other patterns are made to the same measures as on the heads.

There is no free anatomy of a paw, so [under_beast.py](../tools/looks/under_beast.py) makes one, from solid masses that melt into each other, as their heads were made. It also joins the tail, the Frosk's feet and the neck, which on these four meets the head lower down, where all five faces still have the same neck. It needs `pip install scikit-image meshoptimizer xatlas` besides the rest.

The Minou were painted once more without the tail and with her feet flat (`fen_f_plain.jpg`, `fen_m_plain.jpg`), because the tail hid what had to be measured. Those two are only for that. Their likeness is in the sheets with the tail.

### The Dwarf man's shoulders and his chin

*2 January 2027. The creator, of a picture of him in the sun tabard: "i think there's a problem with the dwarf face in your test sheets", "see his mouth area where clothing/armor clips through". Then, told that his shoulders were off by the same mistake: "show me a comparison of the shoulders how they're painted and with the bug. 5cm is a lot", and "Lower his shoulders".*

![As painted, before and now, and in five outfits](art/clothing/dwarf-shoulders.jpg)

- **One mistake, two faults.** `under.py` stands every bare body by its chin, and looks for that as the first thing that stands out half as far again as the neck is wide. The Dwarf man's neck is so thick that his chin fell just short of it, and his lips were taken for it, 5 cm too high.
  - *His shoulders* stood 3 cm over his chin, where the painting has them 4 cm under it. All that he wears was cut to that.
  - *His face* ended at his lips. In clothes, and with nothing on, a head is cut off under the chin and set on the neck of the bare body. He had no lower lip, chin or jaw, on all eight faces. A beard hid most of it. In the painted outfit no head is cut, so there he was whole.
- **Nobody else has it.** The other 104 faces were measured and looked at.
- **His body is made again** by his real chin (`THICK` in [under.py](../tools/looks/under.py)). His shoulders are 2 cm under his chin now. *The last 2 cm to the painting are there whatever the chin is. They weren't traced: he stands a little crouched in the game and straight in the painting.*
- **So are 13 of his garments:** the seven with a collar, the sun tabard, the coif and four pairs of leggings. The pictures on them are as they were. His gloves, boots, wraps and hats keep their shapes, since his hands, feet and head are where they were.
- **Under a cloak his shirt shows,** up to its own collar: lacing, buttons, mail. Before, he was bare there. On everybody else a shirt still ends under the cloak's collar (`OPEN` in [wear.py](../tools/looks/wear.py)).
- **His long hair is laid again, and so are his beards.** They had been shaped on the painted figure and hung up to 6 cm before his lower chest. A long one swings back from the chin now, all in one, until it touches what he wears or his bare skin (`SWINGS` in [beard_lie.py](../tools/looks/beard_lie.py)). In a cloak it hangs over the collar and doesn't.
- **After a new bare body** `tests/clothes.gd` says if a head has lost more than a tenth of its jaw or the shoulders stand over the chin, and `tests/worn.gd` if a garment stands inside a chin.

**Known flaws**
- In plate a cloak still shows bare skin at his throat, as on everybody.
- Close up under a cloak: a few pinholes at the collar of his fine shirt, and a small patch of skin beside that of the leather.
- **Loose hair in a cloak:** the roll of the hood comes through it in the middle of his back, and through his locs most. It did before.
- **Forge plaits over plate:** the left one dips in at the shoulder plate. It did before.

## The standard: a new garment

What the four plain garments taught, for whoever makes the next one. In the game [under.gd](../game/under.gd) decides what is seen.

1. **It has to work in every mix,** over bare skin and beside anything else that is on or off. Most faults were here, not in the garment itself.
2. **Every edge is whole all round,** and turned in, so nobody looks behind it. Never let another garment hide a torn one: that one can come off.
3. **Near its edges a garment moves with what it lies on.** A waistband goes with the belly, the top of a cuff with the leg. If the two hang on the bones differently, skin comes through as soon as a knee bends.
4. **Two pieces that meet share their corners,** and corners in one place have one weight. `tests/clothes.gd` counts any that would tear.
5. **What is wholly covered isn't drawn,** and what is proud of a cloak draws in. Both are worked out by `under.py` from the garments, so **run it again when a cloak changes or a new one is made** (`cloaked()` has the list of cuts).
6. **A dye is only a colour.** Paint it in its own folds and record how bright it is as painted (`LIGHT` in [painted.gd](../game/painted.gd)). Edges take the same dye.
7. **It is cut to each body.** Fourteen fittings, or it isn't for everybody.
8. **It isn't done until it has been looked at** in all the boards of `under_board.py`, on every body it fits, and by the creator.

### Making one

*Since 25 December. [wear_shirt.py](../tools/looks/wear_shirt.py) is the worked example, about a hundred lines.* Everything in the standard above still holds; this does most of it by itself.

1. **A painted sheet** in `docs/art/concepts/equipment`: the flat sheet of the Human man (skirts: the woman) with something put on him, and nothing else moved. Those for leather, mail, plate, the Requited, the shirt, the skirts and the dress are there.
2. **A module `tools/looks/wear_<set>.py`** with a list `GARMENTS`. Each function makes one `Garment` in the stance of the painting, in metres. It's then carried to all fourteen bodies by the anatomy they share, pushed clear of what is under it, hung on their bones, fitted under the cloaks and painted from the sheet.
3. **`python3 tools/looks/wear.py <set> [bodies] [garments] [--draft | --shape | --paint]`** writes `game/art/worn/<garment>`. Then `godot --headless --import`.
4. **An item** in [items.json](../game/data/items.json) with `cut` (the folder), and if it needs them `dye`, `only`, `band`, `soon`. All planned ones are there already.
5. **Pictures:** `python3 tools/looks/wear_board.py out.jpg all --wear=,,fine_shirt,slate,hide,leather_gloves --cut=chest`. In the game: solo, **All clothes** on the development panel (**Shift+F12**), then the character page.
6. **`tests/worn.gd`** checks every garment on every body it's made for, and that nothing is as bright as a healer's linen.

| Tool | What it has |
| --- | --- |
| [wear.py](../tools/looks/wear.py) | `Garment.add` (one more piece), `clipped` (cut the body along a line), `relaxed` (draw it taut), `hung` (let it hang from a ring), `round_limb` (cuffs, lames), `sewn`, `turned_in`, `mirrored` |
| [wear_paint.py](../tools/looks/wear_paint.py) | The picture from the sheet. `swollen` draws a shape out to the painted outline. `Garment.mine` says which dots of the sheet are this garment, `Garment.finish` changes the picture after |
| [wear_leg.py](../tools/looks/wear_leg.py), [wear_hand.py](../tools/looks/wear_hand.py) | Trousers and boots to build on. Gloves on every figure's own hands |
| [wear_bodies.py](../tools/looks/wear_bodies.py) | The fourteen bodies with the same corners. Only run again when a bare body changes |

**What lies over what.** Skin, trousers, boots, then the tunic, jerkin or shirt, then a cloak. Gloves go over sleeves. Trousers draw in by themselves where a boot goes over them, sleeves where a glove does, and everything under a cloak. So trousers stay close from the hips up, boots end between 0.30 and 0.42 m on the Human man, and glove cuffs reach at least 10 cm up the forearm.

**Lessons so far**
- Don't build a foot from the anatomy's toes. `boot()` goes round them all in one.
- What hangs below the hips must be `hung`, or it follows the crotch.
- A thing whose two sides face apart, like a collar, tears when it draws in under a cloak: `add(cloaked=False)`.
- A plate needs `Garment.coarse`: large triangles are then kept clear of the skin between their corners too.
- What is on a head brings its own `Garment.fit`. New faces rest up to 5 cm off the figure's own head bone: use `heads()`.
- Hands hang beside hips. Say `arm=0` for what is on the trunk or a leg there.
- **A collar is ironed,** or a short neck crumples it (`ironed()` in wear_shirt.py). And skin under a collar is grey in `_hides.png`: not drawn, unless a cloak has taken the collar away.
- **Under a cloak** the tool now sees to four things by itself, for every garment: nothing is drawn above the cloak's collar, left-over scraps aren't either, no place draws in much further than the one beside it, and what lies under a piece goes in with it. Look all the same: at the throat, in the opening in front, and at the belt from behind.
- **Judge pale cloth at noon in the game,** beside a healer, and not on the grey boards. The first fine shirt was a safe cream there and white in the sun. `tests/worn.gd` now wants undyed cloth and dyes below 0.60 (`light` in about.json); the shirt has 0.49.
- **Build shape and picture together** when a set was made on another machine (no `--shape`). The layout may come out differently, and then the picture sits wrong.

### Leather

![The leather set on nine bodies, from in front and behind, and running in a long cloak](art/clothing/leather.jpg)

*Since 25 December. Made by [wear_leather.py](../tools/looks/wear_leather.py) from [the painting](art/concepts/equipment/leather.jpg). Tested on Linux, not on a Mac. Only looks, and nobody can come by it yet: **All clothes** on the development panel (**Shift+F12**) to try it on.*

| Piece | Made for | Triangles | What stands off the body |
| --- | --- | ---: | --- |
| **Jerkin** | all fourteen | 6,994 | Standing collar, a cap and two plates on each shoulder, belt with a brass buckle and its hanging end, short skirt, eighteen strips |
| **Leggings** | all fourteen | 3,093 | Knee pads |
| **Gloves** | all fourteen | up to 3,068 | Stiff cuffs, slit behind |
| **Boots** | all but Halflings and Frosk | 3,232 | Folded cuffs, open over the laces |

- **The sleeves are the jerkin's own,** of quilted linen, cream and not white. They alone would take a dye.
- **What the painting hides was made up:** the leggings from the thighs up and under the boots, the straps under the arms, the sleeves inside the gloves.
- **In a cloak the shoulder pieces and the collar aren't drawn.** They would stick through it.

**Known flaws**
- **Running, the front strips ride up on the leg that is in front.** They go with the thigh and nothing tears, but the thigh turns at the hip, well behind them, so they fold away under the short skirt.
- **In a cloak, close up:** a speck of leather comes through at the Dwarf man's shoulder, and the Minou woman's belt has a thin ragged line behind.
- **The Frosk's throat** has a ragged edge over the collar, as it has over every shirt.
- **The Dwarf man:** a speck of leather shows on his shoulder plates from behind, and one of legging between the strips.
- **The Minou woman's short skirt** is pushed up a little by her tail.
- **The linen has dark smudges** beside the seams, from the painting's shadows. The buckle on the boots is painted, and there is one on the inside too.
- **In the painted boots** a little of the leggings may show at the back of the calf.

**Two lessons for the next set**
- `over={"hose": ...}` also pushes sleeves off the hip. Give it a function that leaves the arms out.
- `trousers(swell=...)` has to stop above the boots, or they stand in front of them and the boots' front isn't painted.

### Mail

![The mail on several bodies](art/clothing/mail.jpg)

*Since 25 December. Tested on Linux, not on a Mac. Nobody can come by it yet: solo, **All clothes** on the development panel (**Shift+F12**), then the character page.*

- **Five pieces,** after [the painted sheet](art/concepts/equipment/mail.jpg): hauberk, leggings, gloves, boots and coif. Hauberk, leggings and gloves are for all fourteen bodies, boots and coif for the ten each that can wear them.
- **The rings are one pattern everywhere,** drawn by [wear_mail.py](../tools/looks/wear_mail.py) and not taken from the painting, which only has them where it looks straight on. The cloth is laid out flat first, so they aren't smeared anywhere.
- **The coif** lies close to all fifty faces. Hair draws in under it as under a raised hood. Beards hang out in front.
- **Triangles:** hauberk 6,162, leggings 2,864, boots 3,480, coif 2,714, gloves 2,500 to 3,800 (most of that is each figure's own hands). One 1024 picture each.

**Known flaws**
- **Rings are bigger on broad bodies,** the Dwarf man's sleeves most: one picture serves everybody.
- **A line down the back of the shoulder** where the sleeve meets the body, close up. The rows meet there, the rings don't.
- **Full side whiskers** show a tuft through the cheeks of the coif, the Halfling man's most.
- **In a cloak** the coif's shoulder part isn't drawn, so a little neck may show between the coif and the brooch.
- **In a cloak** a sleeve may end in a dark rim at the cloak's edge.
- **In a swing** a mail arm goes through a long cloak, as any arm does.
- **Long plaits** pass through the hauberk's shoulders, as they do through a shirt.
- **At a run** a raised knee may show through the linen hem, and the hauberk may come through the belt for a moment.
- **From far away** single rings can't be seen and it is a dark grey suit.
- **The coif was made to go over** the hauberk, the painted tunics and the fine shirt. Over leather or plate it hasn't been tried.

**For the next set**
- Lay a pattern out with `laid()` and draw it in `finish()`, if it has to look the same from every side.
- `wear_heads.npz` has the hull round every head that can wear something, with all its hairstyles ([wear_heads.py](../tools/looks/wear_heads.py)). A helm can be made on it.
- The back of a hand is what `wear_hand.py` calls its palm on the picture.

### Plate

![The frontier's plate on several bodies](art/clothing/plate.jpg)

*Since 25 December. [wear_plate.py](../tools/looks/wear_plate.py), after [the painting](art/concepts/equipment/plate.jpg). Seen on Linux, not on a Mac.*

| Piece | Who | Triangles |
| --- | --- | ---: |
| **Harness:** breast, back, collar, shoulders, arms, belt, hip plates over quilted linen | everybody | 8,100 |
| **Leg plates:** thighs and knees over quilted linen | everybody | 4,300 |
| **Gauntlets:** a steel cuff over a leather glove, with painted plates on the back of the hand and the fingers | everybody | 4,000, of which the hands themselves 3,000 |
| **Sabatons:** greave and pointed foot | who can wear boots | 2,400 |
| **Helm:** open in front, its visor pushed up | who can wear hats | 1,000 |

- **The helm isn't in the painting.** *Mine:* a plain skull with cheeks and neck guard, and a raised visor with a slot, so that faces stay visible. It's laid round each body's five faces and all of its hair as a hood draws it in ([wear_head.py](../tools/looks/wear_head.py)).
- **What doesn't bend has its own bones.** An elbow or knee cup goes half with the one bone and half with the other: `add(bones={"Arm": .5, "Elbow": .5})`. A cup hung on the skin's own weights would bend like cloth.
- **Steel is half painted, half made.** Where the sheet shows a plate, its picture is used. Where it doesn't, `steel()` hammers some of the same grey. The linen, the belt and the straps behind the legs are all drawn anew.
- **Under a cloak** the collar and shoulder plates are left out.

**Known flaws**
- The Frosk woman's hands hang against her hips, so her hip plates and the tabard lie closer than on the others.
- With an arm raised high, linen shows through the front of the shoulder plate.
- In the painted hide boots, a little linen can show behind the calf on thick legs.
- Small straps on the plates themselves end where the painter's view did, so some are half as long as they should be.

### The Requited

![Pale steel with a gilt edge, and the sun tabard](art/clothing/requited.jpg)

*Since 25 December. **Spoiler:** the rays point inward. [wear_requited.py](../tools/looks/wear_requited.py), after [the painting](art/concepts/equipment/requited.jpg). Seen on Linux, not on a Mac.*

- **Harness, leg plates and sabatons** are the frontier's shapes, paler, cleaner, with a gilt line along every edge. No gloves and no helm: hands and faces are bare.
- **The sun tabard** (2,600 triangles) goes where a cloak would. Cream wool, gold along every edge, one belt, open in front and behind. Each half goes along with its own leg.
- **The sun is drawn, not painted:** a disc and twelve arrows whose tips all point at it, the same on chest and back.
- **One cut, two fits.** It's laid out to clear a harness and the widest tunic both, and draws in to whichever is there. A shirt that is thick says so with `Garment.thick`. Until mail or a quilted coat does that, the tabard lies too close over them.
- **Its straps lie on the shoulder,** since 2 January. Over the plain shirt and the dress they stood 2 to 3 cm in the air on everybody: both count as thick, for the way they hang, and lie close on the shoulders all the same. They say so with `yoke` in their `about.json` now, and only the straps draw in. Over a thin shirt the side of a broad neck had been taken for the shoulder, and on the Dwarves, the Zo and the Frosk man a strap arched up to 5 cm clear of it. `tests/worn.gd` measures both. ![Before and now](art/clothing/tabard-straps.jpg)
- **Its cream is deeper than painted.** Noon in the game bleached the first one white. Judge pale cloth there, not on the grey boards.
- **It has no hood,** so the character page offers none with it.

**Known flaws**
- With a knee raised high, a corner of a hip plate can show through the wool. On the Frosk man two small spots of it show even when he stands.
- Bits of the widest painted tunics show through here and there.
- What hangs from the belt of a painted tunic hangs outside the wool: a pouch on most, a bottle on the Frosk.
- On wide bellies the sun is a little wider than it is high.

### Clothes

![Both skirts on all seven women, and the Human woman running](art/clothing/skirts.jpg)

![Quilted coat, felt hat and ankle wraps on five of the bodies](art/clothing/clothes.jpg)

*Since 25 December. Made by [wear_clothes.py](../tools/looks/wear_clothes.py). Tested on Linux, not on a Mac. Only looks, and nobody can come by them yet: solo, **All clothes** on the development panel (**Shift+F12**), then the character page.*

| Piece | Who | Triangles | |
| --- | --- | ---: | --- |
| **Short skirt** | women | 2,822 | To just above the knee, with a band and two buttons |
| **Long skirt** | women | 3,398 | To the ankles, clear of the ground |
| **Quilted coat** | everybody | 4,829 | To mid thigh, long sleeves, low collar, five buttons |
| **Felt hat** | who can wear hats | 1,153 | Turned up in front, so that faces are seen from above |
| **Ankle wraps** | everybody, Halflings and Frosk too | 1,968 | One band round each shin and twice across the instep. Toes and heel are bare |

- **The skirts follow the legs without live cloth.** For every step of each woman's own walk and run it is worked out where cloth would lie, and each corner hangs on her bones so as to come nearest to that ([wear_moves.py](../tools/looks/wear_moves.py)). The coat's skirts do the same, for everybody.
- **The skirts' folds are the painter's.** Where the painting is dark, the cloth goes in.
- **The coat, the hat and the wraps have no painting.** The coat's linen is after the padding in the leather, mail and plate.
- **All take a dye.** Undyed, none is brighter than 0.50, where a healer's linen is 0.95: `wear_paint.py` sees to that for every garment. *The wraps have no dyed item yet.*
- **A skirt goes slim under what hangs over it,** down to the hem of that. **Trousers are wound into the wraps.**
- **The linen shorts stay under the skirts,** but for the outside of them, which would come through.

**Known flaws**
- **Running in the short skirt,** a kneecap may show through just above the hem when the knee is highest, a little more with a shirt over it.
- **Running in the long skirt,** the sole of the foot that is kicked up may show through behind. Boots and wraps are only drawn below its hem (`worn.gd`), or they'd come through it. Until 2 January the hide boots everybody starts in did come through: they are part of the painted figure, and now end there as well (`under.gd`).
- **The Frosk woman's shins show in front of the long skirt at a run:** her stride is longer than the cloth, and without them her feet would float. A speck of her shows at the back of the waistband.
- **At a run** a raised thigh in trousers may show through the coat just above its hem.
- **The coat over a skirt** pinches the skirt at mid thigh, and it flares out again below.
- **In a long cloak** a thin line of the coat's hem may show behind, on the Dwarf man and the Frosk man.
- **The Frosk have no band across the instep,** and the man's wraps sit high on his bent left shin.
- **The hat hides all long hair,** as a hood does. The coat's collar is a little ragged on broad shoulders.
- With the armour only the leather boots and leggings have been looked at. The rest hasn't been tried.

**For the next set**
- Skirts made now know the hem of every shirt there is. **After a new shirt, build both skirts again,** or theirs is taken to end where the painted tunic does.
- `swung()` in wear_moves.py gives the weights for anything that hangs round both legs. After new clips run `wear_moves.py` first.
- What `Garment.hide` leaves out must spare the fingers, which have bones of their own and hang beside a hip.

### The plain shirt

![The plain shirt on all fourteen bodies, tucked in where there is a skirt](art/clothing/plain-shirt.jpg)

*Since 2 January 2027. Made by [wear_laced.py](../tools/looks/wear_laced.py), one shirt for all fourteen bodies. Tested on Linux, not on a Mac.*

**The creator, 2 January,** of the one before: "yeah the shirt model looks awful. worth starting from scratch or fixing?", then "rebuilding the shirt from scratch for all models is going to be more efficient and produce a better outcome". And of the skirts: "Can we change it so that the shirt is tucked into the waist of the skirts?"

- **It takes the place of the painted tunic** under every plain dye (flax, slate, rust and the others), and of the healer's linen. That one was the painted figure with the cloak cut away, so it had the folds of a cloak that wasn't there, and a chest pressed flat under it. Nothing anybody owns has changed.
- **Cut to the bare body:** a low neckband, a short laced slit, set-in sleeves with a band at the wrist, a belt, and a hem at the top of the thighs.
- **Tucked into both skirts.** Each woman has a second shape of it, `<body>_tucked.glb`, which goes in at the waistband with no belt and no hem. `worn.gd` takes it when the skirt says `tops` and the shirt has one. *The fine shirt and the quilted coat still hang over a skirt.*
- **The neck above a collar is whole.** Bits of throat just over the edge of a collar used to be left out, as pale chips. [wear_collar.py](../tools/looks/wear_collar.py) looks at each from its own place. Every shirt has been through it, and a new one goes through it by itself.
- **A Frosk man's collar lies down.** His throat hangs out further than a collar can stand, and one came through the other in shreds. Where the five throats leave the cloth differs by 1 to 3 cm, and his collar lies flat on the shirt over just that much (`laid()` in [wear_shirt.py](../tools/looks/wear_shirt.py)). The fine shirt has points and can't do that: its fall goes out a little at the sides (`eased()`).
- **No painter's skin in the fine shirt.** What showed in its open collar was painted skin, the same on a blue Frosk and a grey Minou. It is the inside of the linen now, in its shadow.
- **Under a cloak** it goes on up beneath the cloak's collar (`Garment.fills`). Otherwise bare skin shows in the opening in front. *The older shirts still have a little of that, close up.*
- **Painted from** [one sheet](art/concepts/equipment/laced_shirt.jpg), made with Nano Banana from the project's own Human man ([how](art/concepts/equipment/laced_shirt.json)).

**Long hair lies on what is worn.** It was made to lie on the thick cloak of the painted figures, so over a shirt a plait stood out in the air. The creator: "can we fix this hairstyle so it's not floating all silly like that?" Each long style now has a second shape, laid on this shirt by [hair_shirt.py](../tools/looks/hair_shirt.py). Over a cloak, plate or a tabard it goes only part of the way (`on_shirt()` in [hair.gd](../game/hair.gd)). What is worn in the hair goes along. **After a new shirt, or a new hairstyle below the jaw, run that again.**

**A long beard lies on what is worn.** 2 January: on the sun tabard it went in below the chin and came out again on the chest, and with the head bent plate, mail and a plain shirt swallowed it too. It had been laid on the painted figure, whose head stands further forward over the chest. Each long beard now has a shape for a shirt, mail, plate, a tabard over thick and over thin, and a cloak, and the Dwarf man's one for bare skin ([how](art/looks/beards/README.md#how-it-hangs-together)). `tests/beards.gd` looks for beard behind cloth. **After a new garment on the chest,** or a changed one, run `beard_worn.gd` and `beard_lie.py`, as [written there](art/looks/beards/README.md#how-they-are-made).

**Hands hang outside what is worn.** The creator, 2 January: "the frosk woman from your sheet has her left hand hidden inside the skirt". In every clip the left arm hangs 3 to 4 cm closer in than the right, and on her that put the whole hand in either skirt, in the dress, and most of it in a shirt. Each body now holds its arms up to 9 degrees from the side, more over a skirt than over trousers (`ASIDE` in [worn.gd](../game/worn.gd)), a little less at a walk and not at all at a run. **After a new garment on the hips, or a new body,** `sh tools/looks/hands_aside.sh` gives the numbers, and `tests/worn.gd` looks for hands in the cloth.

**A flap hung from her left sleeve** as well, in this shirt and in the fine shirt: cloth is kept outside the trousers, and her wrist hangs so close to them that the sleeve was pushed out through them. A garment with long sleeves leaves the arms out of `over={"hose": …}`.

**Known flaws**
- From behind and close up, the edge where arm and trunk part is a little ragged on the Dwarf man and the Halfling woman.
- **Under a cloak** the shirt stands open at the throat on the Alder man and the Minou man, with a slightly ragged edge close up. On the Minou man a patch of it comes through the cloak below the collar, seen from the side.
- The Knott man's long hair still spreads like a shelf over his shoulders, less than it did.

### The common dress

![The common dress on all seven women: undyed, and in madder and woad](art/clothing/dress.jpg)

*Since 2 January 2027. The creator: "a full standard dress for the women of each race. It should be a simple long dress with short sleeves and a low cut. Dye-able." Made by [wear_dress.py](../tools/looks/wear_dress.py) from [the painting](art/concepts/equipment/dress.jpg). Tested on Linux, not on a Mac. Only looks, and nobody can come by it yet: solo, **All clothes** on the development panel (**Shift+F12**), then **Shirt** on the character page.*

| Piece | Who | Triangles | |
| --- | --- | ---: | --- |
| **Common dress** | women | 6,702 | To the ankles, sleeves to above the elbow, a round low neck, gathered at the waist |

- **It goes where a shirt goes.** Trousers or a skirt stay on, and are not drawn while she wears it. Take the dress off and there they are. Boots and wraps show below the hem.
- **One garment for all seven,** fitted to each body: bust, waist, hem and the ends of the sleeves are her own.
- **The neck is as low as the bodies allow.** Under the linen band round the chest there is no skin, so the neckline ends just above it on each of them. Lower means seven bodies painted anew.
- **The skirt is the long skirt's,** and moves with her legs as that does.
- **It takes a dye like the rest.** Undyed, in madder and in woad are there to try. Undyed it is 0.49 bright, where a healer's linen is 0.95.
- **Waist and skirt are one cloth in one colour.** The painter's broad shadows are taken out, or they would stay where they are when she turns.

**Known flaws**
- **At a run** the foot that is kicked up may show its sole behind, as in the long skirt. The Halfling's and the Frosk's bare shins come out in front of the cloth.
- **On the Dwarf at a run** a small notch of skin shows at the edge of the neck, by one shoulder.
- **In a cloak** the edge of the neck is a little uneven in the opening, seen close up. On the Minou a speck of the dress may come through the ember cloak by the arm.
- **Under the sun tabard** the skirt comes through in places at a walk, on the Knott and the Frosk most. So does the long skirt's.
- **Under the arm** is a short dark line in the picture, on everybody.
- **From behind** the hems of the sleeves have small nicks on some of them.
- **Not tried** with Hanna's wraps, the felt hat or the armour's gloves.

**For the next set**
- `Garment.sinks` lets cloth beside bare skin go further in under a cloak than that skin does. Without it a low neck comes through the cloak.
- A garment that leaves skin bare where others cover it says so in `Garment.spares`, or the rule for armpits hides it.
- `Garment.told["dress"]` is what tells the game that nothing on the legs is seen with a garment.

### The four finds

![All four on a Human, a Halfling, a Frosk and a Dwarf, from in front and behind, and each one close up](art/clothing/finds.jpg)

*Since 25 December. **Spoiler.** Made by [wear_finds.py](../tools/looks/wear_finds.py) and [wear_seal.py](../tools/looks/wear_seal.py). There is no painting of them: shape and colours are drawn in code. Seen on Linux, not on a Mac. Only looks, and nobody can come by them yet: solo, **All clothes** on the development panel (**Shift+F12**), then the character page.*

| Piece | Who | Triangles | From across a square |
| --- | --- | ---: | --- |
| **Knuckle gloves** | everybody | up to 3,900, of which the hands 2,250 | Black shaggy cuffs, four pale claws on each hand |
| **The Bishop's pin** | everybody | 228 | A silver raven's head beside the head, a point on the other side |
| **Nell's coat** | everybody | as the ember mantle | Long, grey, dappled, dark down the back |
| **Hanna's wraps** | everybody | 2,092 | Ivory shins, dark thongs, bare feet |

- **The claws bend with the first joint of each finger,** so a fist has them standing forward. They are placed on each body's own knuckles.
- **Where the pin goes.** *Mine:*
  - Through the hair, where there is some.
  - Cropped, shaved or thinning hair can't hold a pin, so a thin dark cord round the head does it there. It's left out in longer hair.
  - On Frosk and Minou it goes through the loose fold at the back of the neck. Their faces differ too much in width for a cord.
  - Its length and tilt are worked out for each body, so that it stands out past all five faces and every hairstyle.
- **It's no hat:** hair, ears and beard stay as they are (`Worn.covers()`).
- **Nell's coat is a fifth cloak,** with the ember mantle's cut and a picture of its own. The brooch is drawn out into a bone toggle and the collar is thicker, both as it loads (`Painted.toggled()`). The other long cloak is orange. The Vesper tails are plum and split, and the tide cape is dark and short.
- **The wraps are their own.** The plain ankle wraps weren't there yet to build on. Trousers go into their upper edge. Halflings and Frosk show the legs of the bare body in them, because the painted ones stand a little elsewhere.
- **How light:** the wraps 0.49. At noon in the village they came out at about 0.6, beside a healer's shirt at 1.0. Nell's coat is 0.30.

**Looked at:** each on all fourteen bodies from the front, the side and the back. The gloves and wraps over bare skin and over the painted clothes, the pin on every body and also on 24 more heads, most of them cropped. All together on some bodies: over leather, mail, plate and the fine shirt, in the coat, running and swinging, and at noon. Not looked at: every hairstyle on every face, and every pairing with every garment.

**Known flaws**
- **In a cloak, Nell's coat too,** specks of the painted tunic come through, on the Minou woman and the Dwarf man most. They are there in the ember mantle in the same places.
- **A speck of skin at the forefinger** when a gloved hand closes round a sword, and yellow between the Frosk woman's fingers. The painted hand is still there under the glove. The leather gloves have the skin too.
- **Fur is made of single points,** so close up the edges look a little like thorns. At play distance it's shag.
- **At play distance the claws are only a few dots,** and don't show when the back of the hand is turned away.
- **The pin goes through whatever is there:** a high bun or a thick plait at the back of the head.
- **On the Frosk man** the pin's point is hidden by his shoulder from in front.
- **The Frosk man's left wrap** sits higher than the right and stands off the shin while he stands: the stretched left shin named above.
- **The collar's folds are coarse** from behind, as on the other cloaks.

**For whoever comes next**
- What `wear_hand.py` calls the back of a hand is its palm. `on_back()` in `wear_finds.py` is the real one.
- `Garment.barefoot` is for what is worn in place of boots but leaves the feet bare.
- Frosk legs aren't where the shared anatomy has them. `on_frosk()` lays a piece round their own shins.

## Equipment

**[The plan for clothing, armour and rare things](equipment.md)**, 25 December, and [the whole list](crafting/equipment-list.md).

*From [the class session](https://github.com/jssblngr/mmoconcept/blob/claude/lore-classes/docs/arms.md), decided since:* the forge moves from Pebblewick to Fort Rostock.
