# Makers: the crafting specification

*Design, 23 December 2026. [Progress](progress.md) says what is built. **Spoilers:** these pages are for the creator, so don't link them from the player guide.*

**Creator direction, 23 December.** The creator's "only push back" on this specification was to build engaging mechanics wherever possible, "such as a fishing mechanic that's engaging". [The game in each craft](play.md) answers that. The eight suggestions below are taken as agreed, because nothing else was objected to. Say so if one of them isn't.

This builds on the [guild map of 20 December](../crafting-and-equipment.md). Its foundations all stand: seven guilds, gear kept for life, gentle upkeep that never destroys anything, hidden numbers, and two focus crafts for Fighters and Healers. Where I suggest a change, it is listed below for you to accept or refuse.

| Page | What it holds |
| --- | --- |
| **This page** | Decisions, who needs whom, the order of work |
| [The game in each craft](play.md) | What you actually do: fishing, felling and the forge in full, the rest in outline |
| [Building it](build.md) | The implementation spec: packages, contracts, what finished means |
| [Progress](progress.md) | What is built, tested and on `main` |
| [How making works](making.md) | Gathering, making, quality, learning a craft |
| [Materials](materials.md) | 50 raw goods and 45 worked goods: where they come from, who wants them |
| [Finished goods and care](goods.md) | 54 finished goods, what goes into each, how gear is looked after |
| [Trade and the economy](trade.md) | Demand, money, the notice board, residents, the towns' own needs |
| [Everything you can hold](items.md) | *25 December, proposed.* Slots, bags, a chest, where things come from, what gets used up |
| [Weapons](weapons.md) | *25 December, proposed.* Thirteen weapons, arrows and darts, with numbers |
| [Creatures with names](named.md) | *25 December, proposed.* Rare parts, and the necklaces and rings made from them |
| [Every item](catalogue.md) | *Generated.* 209 things with quantities and work. Newer than materials and finished goods |
| [Guild briefs](guilds.md) | A starting point for each guild's own session, and a checklist for finishing it |

## In short

- **You make things with your body.** You steer into a tree or an anvil the way you steer into a rat, and judge heat by its colour and rock by its sound. There are no progress bars to watch.
- **Knowing beats clicking.** Which iron holds an edge, which stand of ash is whippy, what the dark half of the moon is good for: players find these out and can teach or sell them.
- **Nobody finishes much alone.** Of the eighteen kinds of gear kept for life, seventeen need at least four guilds behind them and seven need all seven. Rations, bandages and snares can be finished by one maker, so a beginner is useful on the first day.
- **The world keeps wanting things.** Gear that never breaks can't carry an economy. Food, light, arrows, upkeep and the towns themselves (lamps, bridges, palisades) can.
- **It works with few players.** Residents fill every gap, but more plainly, slowly and dearly than a player would.

## Decisions

Taken as agreed on 23 December. The first three shape everything else.

| | Question | Decision | Why |
| --- | --- | --- | --- |
| 1 | **Can one person make everything?** Travellers may master all seven crafts, and an account may hold four travellers. Everyone could keep a Traveller who makes everything, and nobody would need anybody. | Keep full-pace learning for Travellers. Add three limits: everyone has the same small number of pieces under way; gear kept for life needs work from **three different accounts**, counting whoever made its parts; and a Traveller holds three [specialities](making.md#specialities), not all 21. | It keeps your promise to Travellers. They can do everything, only not all at once and not quite alone. |
| 2 | **What is the first proof?** The plan so far is arrows and a woodcutter's axe. Nobody can use a bow yet, so arrows would have no buyer. | Keep the axe. Replace arrows with a **cage lantern** that hangs at the belt and burns pitch cakes. | Nights and the cave are already dark, and a torch costs a hand. This is worth having today, uses the same two guilds and is used up like arrows. |
| 3 | **Does neglected gear get worse?** | A little. Tired gear loses what it was especially good at. Worn gear is slightly below plain. It never breaks. | If neglect cost nothing, nobody would need a maker twice. |
| 4 | **Where does brass come from?** | Smiths melt glints. A glint is already "a stamped brass flake". | Coins leave the world whenever people make things, and a glint is always worth something. |
| 5 | **When does making teach you?** | Half when you finish a thing, half when somebody uses it. | Otherwise people make a hundred bad daggers to learn, and flood the market. |
| 6 | **Are logs, ore and stone carried in the satchel?** | No. They are **loads**: both hands, slower walking, no fighting. | Hauling becomes something friends do together, and it pays to burn charcoal and smelt iron out in the wilds. |
| 7 | **Do bandages and teas work in a fight?** | No, only at rest, and they never raise the fallen. Built that way in 0.70 for the bandages Oswin sells at Fort Rostock, until tailors make them. [Numbers, untried](../decisions.md#24-december--the-supply-road) | Healers must stay needed. |
| 8 | **One market or four?** | Notices can be read in every town, but goods stay where they were left. | Four separate markets would each be empty with twenty players. One shared market would make distance meaningless. |

## Changes to the 20 December map

| Guild | Change | Reason |
| --- | --- | --- |
| Cooking | Adds salt, rendered fat, lamp oil, spirits, vinegar and beeswax | It bought from others but sold them almost nothing. Now five guilds depend on it. |
| Mining / Stonecraft | Adds kilns: glass, lime and crucibles. It smelts iron, and smiths turn iron into steel | The map gave glass to Mining without a way to make it. Lime also gives crab shells a use, and tanners need it. |
| Blacksmithing | Makes steel and brass | Heat and judgement belong at the forge. |
| Woodworking | Adds barrels and tanning bark | Every wet trade needs a barrel, and tanners need bark. |
| Tailoring | Adds rope and canvas | Mines, tents and packs need them. |
| Alchemy | Adds soap, flux, lacquer and ink | It becomes the trade that finishes everyone else's work, not only the poisoner's. |
| Every settlement | Has a **common bench** for simple work in any craft. Better work needs the guild's own hall | Three of the four guild towns aren't built yet, and a newcomer shouldn't walk fifteen minutes to try a craft. |

## Who needs whom

Read across: what each guild sells to the others. *Italics* are tools of the trade.

| Sells ↓ to → | Wood | Smith | Cook | Stone | Alchemy | Leather | Tailor |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **Wood** | · | boards, shafts, charcoal | charcoal, casks | charcoal, *boards* | pitch | tanbark, casks | shafts, pitch, *boards* |
| **Smith** | nails, points, brass, *axe*, *saw* | · | *knives* | brass, *pick* | nails, *knives* | brass, *knives* | nails, brass, *knives* |
| **Cook** | wax | tallow | · | – | tallow, lamp oil, spirit, vinegar, honey, wax | tallow, wax | wax |
| **Stone** | *hones* | iron bars, glass, crocks, hones | glass, crocks | · | glass, crocks | lime | – |
| **Alchemy** | proofing, lacquer | flux, biting water | – | kelp ash, biting water | · | proofing, lacquer | soap, dyes, proofing |
| **Leather** | rawhide, straps, glue, sinew thread | straps, shell plates, *leather* | – | *straps* | – | · | leather, fur, straps |
| **Tailor** | silk cord | thread, padding | *nets* | *rope* | linen | thread, rope, padding | · |

Every guild sells to at least four others and buys from at least four. No good needs itself further down its own chain, so nothing can lock up. Tools do go round in a circle (an axe needs a haft, a haft needs an axe), so residents always sell rough ones.

**One bow, seven guilds.** This is one of the longer chains, slightly simplified. The bowyer does the final work; everything else arrives ready made.

```mermaid
flowchart LR
    yew[Yew billet] --> bow
    silk[Dusk silk] --> cord["Silk cord<br/>Tailoring"] --> bow
    comb[Wild comb] --> wax["Beeswax<br/>Cooking"] --> cord
    wax --> sinew["Sinew thread<br/>Leatherworking"] --> bow
    shell[Crab shell] --> lime["Quicklime<br/>Stonecraft"] --> glue["Hide glue<br/>Leatherworking"] --> bow
    resin[Spruce resin] --> lacquer["Lacquer<br/>Alchemy"] --> bow
    barley[Sun barley] --> spirit["Strong spirit<br/>Cooking"] --> lacquer
    nails["Nails<br/>Blacksmithing"] --> cask["Cask<br/>Woodworking"] --> spirit
    bow(["Yew longbow<br/>Woodworking"])
```

## Order of work

**Design sessions, one guild each.** The order comes from who needs what. In each session, residents have to sell whatever the later guilds would have made.

| | Session | Residents stand in for | Why here |
| ---: | --- | ---: | --- |
| 1 | [Woodworking](guilds.md#1-woodworking) | 14 goods | Upstream of everything. Half of the first proof |
| 2 | [Blacksmithing](guilds.md#2-blacksmithing) | 11 goods | The other half |
| 3 | [Cooking](guilds.md#3-cooking) | 3 goods | Its hall is already built, and everyone can use it |
| 4 | [Stonecraft](guilds.md#4-stonecraft-mining) | 4 goods | Iron and lime stop coming from residents |
| 5 | [Alchemy](guilds.md#5-alchemy) | 1 good | Soap, flux, dyes and lacquer for the rest |
| 6 | [Leatherworking](guilds.md#6-leatherworking) | 3 goods | Everything it needs now has a maker, except cloth goods |
| 7 | [Tailoring](guilds.md#7-tailoring) | Nothing | Closes the circle |

I tried all 5,040 orders against the tables. Yours, Woodworking and Blacksmithing first, is a good start, and the totals say little about which of the two goes first. Two placements matter more:

- **Alchemy comes fifth, not last.** Its potions wait for the Viper and the Conduit, but five guilds need its soap, flux, dyes and lacquer.
- **Cooking comes third.** Stonecraft would save two stand-ins, but the Cooking hall is in Pebblewick, the only settlement built so far, and everyone can eat.

**Building, in steps you can play.** Each step goes to `main` with a short Mac route. Stop after any step that isn't fun. [Building it](build.md#packages) splits these into packages: step 1 is M0 to M3, with fishing added, and step 2 is M4 and M5.

| Step | What you can play | Done when |
| --- | --- | --- |
| **1. One tree, one anvil, one fish** | Fell an ash near Pebblewick, split a haft, heat and strike one iron bar, catch your supper. Only the fish are kept | You have felled ten trees and would fell an eleventh |
| **2. First proof** | A woodcutter's axe from two players' work. A cage lantern and its pitch cakes. Whetstones | An axe two of you made has been used, gone dull and been sharpened |
| **3. The hearth** | Cooking: a meal for whoever is at the fire, rations, salt, tallow | A group eats together before setting out because it helps |
| **4. Town shelves and the board** | Residents buy and sell from real stock. Goods sell while you're away | Something you made was bought by someone you didn't meet |
| **5. Stone, then Alchemy** | Smelting, lime and glass. Then soap, flux and dyes | No iron bar in the world came from a resident for a week |
| **6. Hides and cloth** | Leather, packs, padding, cloaks and the first gambeson | The first piece that needed all seven guilds is worn |
| **7. Lifetime commissions** | Orders that pass between makers. The hauberk, the longbow. Town needs | One commission is finished by people who were never online together |
| **8. Mastery** | Specialities, plate, instruments, great works | A town changes for good because players built something |

Steps 1 to 4 fit in Pebblewick. The later ones want Cedarhearth, Tamarak and Fort Rostock to exist.

## What has to be built first

The first proof needs the first four of these. Today a satchel is a list of names and counts, and everyone carries the same sword.

| Groundwork | What it means | Needed for |
| --- | --- | --- |
| **Goods with a quality** | `bag` in [wardrobe.gd](../../game/wardrobe.gd) counts goods by id. It must also keep a grade, a leaning and, for worked goods, the maker. The save version goes up and old goods become "sound" | Step 2 |
| **Benches that remember** | A piece stands on a bench on the server and survives a restart | Step 2 |
| **A second weapon** | The axe must feel different. Bram's borrowed heavy hilt already shows how | Step 2 |
| **Practice for crafts** | Its own record beside the training ledger, never counted toward combat standing. The rule for what a kill teaches (`teaching` in [training.gd](../../game/training.gd)) can judge what a piece teaches | Step 2 |
| **A shelf in town** | Eight satchel spaces can't hold a trade | Step 3 |
| **Safe exchanges** | Today a crash during an exchange can keep one half of it. [Multiplayer notes](../multiplayer.md#saving) already name trading as the point where a real database (SQLite) earns its cost | Step 4 |

Until step 4, setting goods down for a friend is enough. It works today, though the axe would have to be allowed, since only goods can be set down now.

**The server decides everything.** A player's machine says "I strike now". The server knows how hot the iron is. Timing windows stay at a second or more, so a slow connection costs nobody a sword.

## The largest risks

- **It is a great deal of content.** 149 goods each need a name, a picture and a reason. The first proof needs only fourteen. Any guild session may drop goods that never find a second use.
- **Making could turn into a chore.** Step 1 exists to find out cheaply, and every activity has [six tests](play.md#six-tests-for-every-one-of-them) to pass. [Batches](making.md#keeping-it-from-becoming-a-chore) also mean a skilled maker never strikes the hundredth nail.
- **The numbers are from paper.** Costs and times in these pages were worked out by calculation. No one has played them.
