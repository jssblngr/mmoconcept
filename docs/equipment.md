# Clothing, armour and things people keep

*Plan, 25 December 2026. **Spoilers.** **Creator** marks what was asked for. **Mine** marks what I decided while the creator slept, so any of it can be overruled with a word. **On `main` since 0.86.0:** what everything looks like, to try on in solo play with **U**. How it is made, found and bought is only written down.*

[The whole list](crafting/equipment-list.md): clothes, armour, weapons, jewellery and bags, with recipes and an empty column for where each thing is found · [How garments are built](clothing.md#the-standard-a-new-garment) · [Weapons](crafting/weapons.md) · [Necklaces and rings](crafting/named.md)

## In two minutes

1. **Armour is almost never seen.** With twenty regular players, by calculation: two leather suits in the world after half a year, the first mail within a year, the first plate in the second year.
2. **No creature drops any.** It takes makers with 25 or 250 hours at their craft, and materials that are hard to find.
3. **It changes how you fight. It doesn't make you better.** A whole suit of plate takes about a tenth off each bite, and you pay for it with every swing.
4. **Three suits, and a fourth for Paladins:** leather, mail, plate, and the pale harness of the Requited with the sun on its tabard.
5. **Clothes are for everybody.** A fine shirt, two skirts, a dress, a quilted coat, a hat. Each takes any dye. None comes near a healer's white.
6. **Four rare finds to wear for life,** each small, each seen from across a square.

## What the creator asked for

*25 December.*

- Armour "exceedingly expensive and rare. Not 'a few hours and I got some' rare. Like, only a handful of people in the game have armor after dozens or hundreds of hours. Materials are hard to get and a crafter has to be very experienced in order to build it."
- A basic leather set of chest, trousers, gloves and boots, a basic chain set and a basic plate set. Then a plate set for the Requited "with a special sun tabard".
- Halflings and Frosk can't wear boots. Minou and Frosk can't wear helmets or hats.
- A skirt for women in two lengths, just above the knees and to the ankles, and "a fancier button down shirt" for everybody. All of them take dye.
- "No clothing can match the bright healer white."
- "A couple rare NM style horizontal progression drops, items that players will use forever, and are highly sought after."
- **The creator says when and how players come by things.** So nothing here does.

## Where things are worn

**A thirteenth place: gloves.** *Mine, since the leather set has them.* They go over a ring. The other twelve are in [the item plan](crafting/items.md#what-you-can-wear-and-carry).

| Decision | Why |
| --- | --- |
| **Armour goes where the shirt and the trousers go,** and brings its own padding. *Mine* | No extra layer, and a choice: a healer in mail has taken off the white |
| **The sun tabard goes where a cloak would.** *Mine* | The Requited wear no cloak in any weather. Whoever puts it on gives theirs up |
| **A circlet is no hat.** *Mine* | Minou and Frosk keep it |
| **Ankle wraps** that leave the feet bare. *Mine* | Halflings and Frosk have something for that place too |
| **A suit is whole when you wear all of it that your people can.** *Mine* | A Frosk in four pieces of plate would otherwise be worse off than a Human in five |
| **Halflings and Frosk who own boots find them in the bag.** Newcomers of theirs land barefoot. *Mine, built* | They never showed on them anyway |

## What it costs

| Suit | Work of everybody together | Who can make it | What is hard to find |
| --- | ---: | --- | --- |
| **Leather** | 34 hours | A Maker in Leatherworking: about 25 hours at the craft | Unmarked hides. One bear or hound in forty has one |
| **Mail** | 102 hours | Makers for the sheets, a **Master** smith for the hauberk: about 250 hours | 71 sheets, every ring closed by hand |
| **Plate** | 227 hours | A **Master** smith for every piece | Ore from the deepest floor: 270 loads, each carried in both hands |
| **The Requited's** | 53 hours, on plate they give | A **Master** smith fits it to one body | Being somebody they give it to |

***Creator, 25 December:** "Rarity is right."* The costs are mine, from the goods in [the catalogue](crafting/catalogue.md). It counts work at the bench and gathering, not the walk. `python3 tools/equipment.py` works it out.

**How many there would be.** Each player is reckoned to have an hour a week over for lasting things ([the budget](crafting/trade.md#a-first-budget)). If a quarter to a half of all that goes into armour:

| Regular players | After three months | Six months | A year | Two years |
| ---: | --- | --- | --- | --- |
| 20 | none or 1 leather | 2 to 5 leather | 3 leather, 1 mail, perhaps 1 plate | 4 to 6 leather, 1 to 3 mail, 1 plate |
| 50 | 1 to 3 leather | 6 to 13 leather | 4 to 8 leather, 1 to 3 mail, 1 or 2 plate | 9 to 16 leather, 4 to 7 mail, 2 to 5 plate |

*Calculated, from guesses.* Suits come a piece at a time, so more people will own a single glove or a jerkin. **If play shows otherwise,** change one number: how many hides are unmarked, or how many loads of ore a plate eats.

- **It never breaks and never drops off you.** It gets tired and wants [looking after](crafting/goods.md#care).
- **It's cut to one body.** Handed down, it needs refitting at about a third of the work.
- **The names of all who worked on it stay on it.**

## What it does

*Mine. Not built: at the moment clothes and armour are only looks. The numbers are first guesses for a trial like [the weapons'](crafting/weapons.md#how-they-measure), and no player ever sees one.*

| Whole suit | Each bite takes | Each swing costs | Also |
| --- | ---: | ---: | --- |
| **Quilted coat** | 1% less | the same | |
| **Leather** | 3% less | the same | |
| **Mail** | 6% less | 4% more Balance | Bites go wide 5% less often. You're heard a little further off |
| **Plate** | 10% less | 9% more Balance | Bites go wide 15% less often. You're heard. Mending others costs a tenth more Spirit |

- **Never how fast you run,** how far you see or what you can carry. That's [the rule for everything rare](crafting/named.md#the-strongest-build-a-min-maxer-would-find).
- **It asks for training,** as [the class session](https://github.com/jssblngr/mmoconcept/blob/claude/lore-classes/docs/arms.md) decided: worn too early it weighs twice as much.
- **To try first:** a Fighter with 300 ranks in nothing, in leather and in plate, against the same dens. Nobody in plate should win more than a tenth more often.

## The harness of the Requited

![Pale steel, gilt edges, and a sun whose rays point inward](art/concepts/equipment/requited.jpg)

- **Cream, not white,** with gold round the edge, and the rays of the sun point *inward*. Both are [the lore's](https://github.com/jssblngr/mmoconcept/blob/claude/lore/docs/lore.md). From across a green nobody notices.
- **No gloves and no helm.** *Mine, from the lore:* their hands are bare and cold. A Paladin may wear the frontier's.
- **The tabard can't be made, bought or dyed.**
- **They give it, and it still has to be refitted.** The lore says the Requited give Paladins their plate for nothing: "Oh, we don't *lend*." That alone would make plate common. But it's always somebody else's, so a Master has to refit it. *Decided by the creator, 25 December.* And why do they have so many empty suits? Nobody asks.

## Clothes

- **Every garment is made undyed,** in cream wool or linen, and takes any of [the five dyes](clothing.md#proposed-clothing-and-dyes) and their mixes.
- **White stays the healers'.** Undyed cloth is beige beside theirs, looked at in the village at noon, where pale cloth bleaches. A test fails if any garment or dye comes too near it.
- **Dyeing in play isn't built.** In the trunk (below) each garment is there undyed, in madder and in woad.
- **Added by me:** the quilted coat, which goes under metal and is worn by itself too. The felt hat. The ankle wraps. Two shields. *Left out:* aprons, sandals, belts and sashes, which nobody would see from where this game is played.

## Four things to keep for life

***Creator, 25 December:** "All four finds."* The creatures, the things and what they do are as I proposed them; the numbers want trying. [Sixteen creatures with names](crafting/named.md) already leave a part for a necklace or a ring, and only you know you wear one. These four are the other kind: **everybody sees it, and everybody knows what it is.**

| Who | What it's like | You wear | What it does |
| --- | --- | --- | --- |
| **Quick Hanna,** a white hind | Only in snow. She lets you come within ten steps, always ten. She has to be driven to somebody who stands still | **Hanna's wraps,** white hide round the shins. *Barefoot peoples can wear them too* | Balance comes back 3% sooner while you're on the move |
| **The Bishop,** a raven | Takes one shining thing from somebody asleep at a fire. His tree is somewhere. Climb it, or shoot, or bring him something better | **The Bishop's pin,** a long silver hairpin. *No hat, so for everybody* | One blow in fifty costs no Balance |
| **Salt Nell,** a white seal | On Ebbrock at the lowest water. Struck, she's gone for a month. Sat beside until the tide turns, she leaves her coat | **Nell's coat,** a grey sealskin cloak | Rain, mud and wading don't cost you your footing |
| **Knuckles,** a very old bear with a bad paw | Hunts whoever hunted most that day. He comes to you | **Knuckle gloves,** black hide, claws left on | One blow in fifty that would have gone wide doesn't |

- **Why they last.** None gets better, nothing replaces them, and each costs the place of something else: a coat for a cloak, gloves for gauntlets.
- **Rarer than the sixteen:** in a world of twenty people about one of each in a year. Bad luck ends there as it does for the others.
- **A part, not a finished thing.** A Maker finishes it, and two of the four aren't got by killing. They can be sold, as decided for rare parts.
- **No white on Hanna's wraps either.** Hide is ivory at best.

## What is built

*On `claude/body-cleanup`. Tested on Linux, not on a Mac.*

![The fine shirt in woad on all fourteen bodies](art/clothing/fine-shirt.jpg)

- **A way to make a garment once and fit it to all fourteen bodies,** with its colours from a painted sheet.
- **The fine shirt,** the worked example for all the rest.
- **Leather, mail, the frontier's plate and the Requited's with its sun tabard,** eighteen pieces in all, looked at on everybody standing, and on some of them at a run and in cloaks: [how they look and what is wrong with them](clothing.md#leather).

![Leather, mail, plate and the Requited's on a Human, a Dwarf, a Minou and a Frosk](art/clothing/armour.jpg)

- **The clothes:** a short and a long skirt, the quilted coat, the felt hat, the ankle wraps. [How they look and their flaws](clothing.md#clothes).

![Both skirts on all seven women](art/clothing/skirts.jpg)

![Quilted coat, felt hat and ankle wraps](art/clothing/clothes.jpg)

- **The common dress** for women, since 2 January: long, short sleeves, a low neck. [How it looks and its flaws](clothing.md#the-common-dress).

![The common dress on all seven women](art/clothing/dress.jpg)

- **How the four finds look when worn.** Not the creatures, and not what they do. [More](clothing.md#the-four-finds).

![Knuckle gloves, the Bishop's pin, Nell's coat and Hanna's wraps](art/clothing/finds.jpg)

- **The rules:** who can wear boots, hats and skirts. A place for gloves, saved and shown to others.
- **Pictures** in the bag and on the character page for everything on the list that is worn.
- **A trunk to try things on.** **U** in solo play, then choose on the character page. Nothing in it is yours or is saved.

## The sessions

| Session | Branch | Makes |
| --- | --- | --- |
| Leather, *done and joined* | `claude/equip-leather` | Jerkin, leggings, gloves, boots |
| Mail, *done and joined* | `claude/equip-mail` | Hauberk, leggings, gloves, boots, coif |
| Plate and the Requited's, *done and joined* | `claude/equip-plate` | Harness, leg plates, gauntlets, sabatons, helm. Then the Requited's, with the tabard |
| Clothes, *done and joined* | `claude/equip-clothes` | Both skirts, the quilted coat, felt hat, ankle wraps |
| The four finds, *done and joined* | `claude/equip-finds` | Knuckle gloves, the Bishop's pin, Nell's coat, Hanna's wraps |

All are joined, and on `main` since 0.86.0 at the creator's word.

## To decide, for the creator

1. **When and how players come by each thing:** [the list](crafting/equipment-list.md) has the column.

**Decided by the creator, 25 December.**
- **How rare armour is:** *"Rarity is right"*, asked about the first leather suits after three to six months among twenty regular players.
- **The four finds:** *"All four finds."* Where, when and how each is come by is still the creator's to say, like everything on the list. What's written here is a proposal for it.
- **Plate from the Requited is refitted by a Master:** *"yes to the refitting."*
