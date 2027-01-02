# Weapons and what they shoot

*Design, 25 December 2026. **Spoilers.** Built: the sword, the borrowed bow and its practice arrows, the [dagger and a trial of the maul](#built-the-first-experiment). The rest is a proposal. [Everything else](items.md) · [Recipes and work](catalogue.md#weapons)*

This answers what [the class session](https://github.com/jssblngr/mmoconcept/blob/claude/lore-classes/docs/arms.md) left open: what each weapon does, one special thing for each, two hands, and what becomes of today's sword. Its decisions stand: training decides what you can hold, everybody starts with the captain's dagger, and the first sword is bought or made.

## In two minutes

- **Thirteen weapons in five families, and darts.** Going along a family changes how you fight. It doesn't make you stronger.
- **No creature drops one.** Nothing on the island carries a weapon, so a weapon comes from a person: given, bought plain, borrowed, made, or handed down.
- **Each does one thing no other does.** Otherwise it's a picture with a number.
- **Two hands cost you the torch.** That's the real price of a big weapon at night, and the reason to own a lantern.
- **Arrows aren't used up by the shot.** You walk over them and pick them up. One in twelve breaks.

## Built: the first experiment

*On `main` since 0.76.0. Tested on Linux. **Nobody has played it.*** [Mac route](../project-status.md#076--three-weapons-to-tell-apart--25-december)

![The dagger, the sword and the maul, each from ready to struck](../art/weapons/three.jpg)

- **What you hold decides the blow:** how hard, how often, what it costs in Balance and how long it takes to land. The numbers are in [weapons.json](../../game/data/weapons.json).
- **The dagger is a real one** for everybody who lands from now on, aboard ship too. It stabs.
- **The maul comes down late.** The spec didn't have this: its blow is only decided 0.4 seconds in, when it lands. If the creature has gone by then, it hits nothing. That is what makes it feel heavy, and it costs a little in fights.
- **Three ways to tell them apart:** how they move, how they sound, and how hard the creature is thrown.
- **The three states are in,** by the numbers in arms.md, and only the maul asks for anything yet.
- **Two hands are real for the maul.** A torch, an ember or a bow puts it by.
- **Nobody can get a maul in play.** **Next weapon**, on the solo development panel (**Shift+F12**), goes round them. It isn't saved, and there is no such thing online.
- **Whoever is here already keeps a sword's blow.** Travellers who came by ship had a dagger that struck like a sword. They now carry a sword that shows it.

**Not built:** giving and selling, the place at the hip and on the back that others can see, and every other weapon on this page.

### The short sword and who sells it

*0.83. Tested on Linux. **Nobody has played it.*** [Mac route](../project-status.md#083--the-short-sword-and-its-price--25-december)

![Linnet in Pebblewick asks a hundred, Petra at Fort Rostock forty](../art/weapons/shops.jpg)

- **Petra sells it at Fort Rostock, Linnet in the Fighters' Yard.** The same sword, plain for ever.
- **Your weapons hang ready on you** and take no room in the satchel. The dagger stays yours.
- **1 again for the other one,** or the right hand on the Character page. The server decides. It takes 0.6 seconds, and the short sword half of that: its one special thing.
- **Nobody can have more than two so far.** With the next weapon it has to be settled what hangs at the hip, what on the back and what goes in the satchel.

**It isn't better than the dagger, and that needs an answer.** 60 fights each, alone:

| Won, Health left | Newcomer | 100 ranks | 300 ranks |
| --- | ---: | ---: | ---: |
| Dagger | 93%, 55% | 98%, 42% | 97%, 62% |
| **Short sword** | 92%, 60% | 98%, 45% | 96%, 64% |
| Sword of today | 97%, 62% | 97%, 46% | 97%, 64% |

That follows the rule that no weapon is better than another. But whoever has saved up a hundred glints will expect to notice.

## The families

An arrow is the usual next step. Anybody may start anywhere they have the training for.

```mermaid
flowchart LR
    L(["Light blades<br/>Aim"]) --- dagger[Captain’s dagger] --> dirk[Dirk] --> rapier[Rapier]
    dirk -. venom .-> darts[Darts]
    S(["Swords<br/>Force"]) --- short[Short sword] --> long[Longsword]
    H(["Heavy things<br/>Force"]) --- axe[Woodcutter’s axe] --> battle["Battle axe<br/>for hide"]
    axe --> maul["Maul<br/>for shell"]
    P(["Long things<br/>Poise"]) --- stave[Walking stave] --> spear[Boar spear] --> pike[Ash pike]
    B(["Bows<br/>Aim, then Force"]) --- loan[Borrowed bow] --> shortbow[Shortbow] --> longbow[Yew longbow]
```

## What each one does

*Proposed.* A blow is today's sword stroke. *Ready after* is when an evenly trained Fighter has the training for it to sit right, in ranks altogether.

| Weapon | Hands | Blow | Every | Balance | Asks for | Ready after | The one thing about it |
| --- | ---: | ---: | ---: | ---: | --- | ---: | --- |
| **Captain's dagger** | 1 | 0.5 | 0.5 s | 16 | nothing | at once | It's always yours. It can't be sold, lost or left behind |
| **Dirk** | 1 | 0.55 | 0.5 s | 17 | Aim 8 | 73 | Holds venom for twice as many blows |
| **Rapier** | 1 | 0.7 | 0.6 s | 20 | Aim 25 | 262 | After a bite goes wide, your next blow can't. A seventh weaker on shell |
| **Short sword** | 1 | 0.75 | 0.65 s | 23 | nothing | at once | Out of its sheath in half the time |
| **Longsword** | 1 | 1 | 0.85 s | 31 | Force 5 | 29 | No bad day against anything |
| **Woodcutter's axe** | 1 | 1.2 | 1.1 s | 37 | Force 8 | 45 | Fells trees |
| **Battle axe** | 2 | 2 | 1.6 s | 60 | Force 40 | 245 | A seventh more on hide |
| **Maul** | 2 | 2 | 1.7 s | 62 | Force 40 | 245 | Almost a third more on shell |
| **Walking stave** | 1 | 0.7 | 0.7 s | 20 | nothing | at once | You guard as if you were steadier than you are |
| **Boar spear** | 1 | 1 | 0.95 s | 31 | Poise 8 | 45 | What charges onto it is stopped, and dazed for longer |
| **Ash pike** | 2 | 1.2 | 1 s | 35 | Poise 25 | 139 | Reaches past a friend. Half as good on what's right in front of you |
| **Borrowed bow** | 2 | 0.05 | 1.5 s | 31 | nothing | at once | Built. Free, blunt, and has to be handed back |
| **Shortbow** | 2 | 0.5 | 1.5 s | 31 | Aim 3 | 28 | Draws while you walk |
| **Yew longbow** | 2 | 0.75 | 2.2 s | 45 | Force 25 | 139 | Its first arrow at something that hasn't noticed you counts double |
| **Darts** | 1 | 0.33 | 0.5 s | 14 | Aim 3 | 28 | A spine holds venom, and the other hand is free |

**Shields** belong to the armour session, but a shield takes a hand and has to hang somewhere, so [the slots](items.md#what-you-can-wear-and-carry) allow for it.

**Changing weapons.** What hangs ready takes 0.6 s to take in hand, as the class session proposed. Anything in the satchel takes a quiet moment, with nothing after you.

### How they measure

One evenly trained Fighter, alone, against the usual creatures one den at a time. 40 to 60 fights each. The aim was that no weapon is more than a tenth better or worse than the sword.

| | Won, 100 ranks | Health left, 100 ranks | Health left, 300 ranks |
| --- | ---: | ---: | ---: |
| **Sword of today = longsword** | 98% | 46% | 63% |
| Captain's dagger | 99% | 45% | 61% |
| Dirk | 100% | 47% | 62% |
| Rapier | 96% | 45% | 62% |
| Short sword | 99% | 48% | 64% |
| Woodcutter's axe | 94% | 40% | 59% |
| Battle axe | 87% | 37% | 63% |
| Maul | 89% | 39% | 61% |
| Stave | 98% | 44% | 61% |
| Boar spear | 98% | 45% | 61% |
| Ash pike | 97% | 44% | 62% |

- **The heavy two are behind at 100 ranks and level at 300.** That's as it should be, since they only sit right from about 245.
- **The special things for hide and shell are in these numbers.** The others (venom, reach, being steadier, stopping a charge) are not.
- **The heavy two are worst against several small things** and best against one large one. A mossback falls to a maul in 5 seconds where a sword takes 7.
- **A tenth is a small difference.** Most players will feel the pace of a weapon and its one special thing, and not much else.
- **I threw out** a rapier that was two fifths weaker on shell. It won 5 of 100 fights with a great crab, which isn't a weakness but a locked door.

**Measured again in the game itself,** 40 fights each, with the maul's late landing. *Won, and Health left, over five or six kinds of den.* `tests/arms.gd`

| | Newcomer | 100 ranks | 300 ranks |
| --- | ---: | ---: | ---: |
| Sword of today | 97%, 63% | 97%, 47% | 97%, 65% |
| Dagger | 93%, 55% | 99%, 43% | 97%, 63% |
| Maul that sits right | – | 81%, 25% | 94%, 58% |
| Maul, half learned | – | 33%, 8% | – |
| Maul, barely lifted | – | 13%, 3% | – |

- **The maul is worse than in the table above** at 100 ranks, 81% where that says 89. Nobody has it sitting right by then, so I left it. At 300 it's within a tenth.
- **Two mill rats at once** are where a newcomer feels the dagger: won 67% of the time, with a sword 82%.

## Where each one comes from

| Weapon | How you get it | Made from | Work |
| --- | --- | --- | ---: |
| **Captain's dagger** | From the captain, on the voyage | – | – |
| **Short sword** | Plain, [40 glints at Fort Rostock, 100 in Pebblewick](#what-a-bought-one-costs). Built. Or made | steel, a grip, a haft | 1 h |
| **Dirk** | Made | steel, antler or tusk for the grip | ½ h |
| **Rapier** | Made, by a Maker | steel, flux, clay, biting water, brass, a grip | 2 h |
| **Longsword** | Made, by a Maker | steel, flux, a grip, a haft | 2 h |
| **Woodcutter's axe** | Rough from Hob in Cedarhearth. Or made | steel, iron, a haft | 20 min |
| **Battle axe** | Made, by a Maker | a great deal of steel, flux, a haft, a grip | 2 h |
| **Maul** | Made, by a Maker | iron, two hafts, rawhide, a grip | 1½ h |
| **Stave** | Rough from Hob. Or made | two hafts, nails, proofing oil | 20 min |
| **Boar spear** | Made | two hafts, a head, rawhide | ½ h |
| **Ash pike** | Made, by a Maker | four hafts, a head, steel, glue, proofing oil | 1¼ h |
| **Borrowed bow** | Linnet lends it | – | – |
| **Shortbow** | Made | an ash log, silk cord or sinew, glue | ¾ h |
| **Yew longbow** | Made, by a Maker | a yew billet, cord, sinew, glue, lacquer, horn nocks | 2½ h |

- *Work* is everybody's time together, gathering included. It comes to **between a quarter and three quarters of [the older budget](trade.md#a-first-budget)**. Both are estimates, but this one counts from quantities. Finding things (yew above all) may take longer than I think, so keep the older figures as the upper end and measure.
- **Handing down.** A made weapon can be given away or sold, with its maker's name on it. For most people the first good sword should be somebody's old one.
- **A bought sword stays plain.** Only a made one has a maker, a grade and [a leaning](making.md): keen or stout, light or heavy, about a twentieth either way.
- **Drops feed the maker instead.** Tusk and antler become grips and bow nocks. Sinew becomes string. Bear hide becomes a maul's lashing. So the boar does have something to do with your dirk, just not a dirk in its pocket.

## What a bought one costs

**Decided by the creator, 25 December:** "I also think the vendor bought ones should be a lot more expensive glint wise than in the spec." Then, asked what the plain short sword should cost: **"40 glints".** And when the shop was to be built: **"Maybe 40 glints at the blacksmith shop in fort rostock, but 100 glints in Pebblewick due to supply/demand/travelling?"** Built so in 0.83.

*Proposed, not yet decided:* rough axe 30, rough stave 20.

**What a newcomer earns,** alone with the dagger, never stopping but for the walk back to the well. `tests/purse.gd`, 30 dens each:

| Hunting | Glints an hour | Kills an hour |
| --- | ---: | ---: |
| One mill rat at a time | 10 | 40 |
| Shingle crabs | 16 | 62 |
| Reed stoats | 35 to 37 | 87 to 92 |

- **What the two prices mean.** *Half of the table's income is a guess at ordinary play.*

| | Glints | Ordinary play, after the wages |
| --- | ---: | --- |
| In Pebblewick | 100 | about 5 hours on stoats, 12 on crabs |
| At the fort | 40, and 12 for the toll | about 2½ hours on stoats, 6 on crabs, and the road |

- **The toll belongs to the price.** Under 500 ranks the short way costs 12 glints, so the fort's sword is really 52. Coming back is free. The way round takes 14 minutes instead of 11.
- **The road is what a newcomer can't pay yet.** So Pebblewick's price is for those who don't dare, and Linnet says where it's cheaper.
- **7 glints was no price at all.** The captain and Orris pay exactly that between them, before any hunting.
- **40 alone is two or three hours of ordinary play.** The wages cover 7. I count on half of what the table says for the way to Nib, looking about and talking. *That half is a guess.* Somebody who finds the stoats and does nothing else has it in an hour.
- **It would be the dearest thing on the island.** Next come untraining at 15 and the hide pack at 12. *Since 0.115.1 the packs are dearer, at 200 and 800.*
- **It leaves room for makers.** A plain sword at 7 would undercut anything somebody spent an hour making.
- **Newcomers keep the dagger longer, and that's fair one at a time.** Everybody wins those fights with it. For the weaker peoples two at once is too much at first: a Halfling won 25% in [the class session's trial](https://github.com/jssblngr/mmoconcept/blob/claude/lore-classes/docs/arms.md), and 57% after ten ranks. Ten ranks come long before 40 glints. So "One at a time" matters more now, and Linnet says it with the sword.
- **What could go wrong:** 100 glints may feel like a wall in front of the first real choice, most of all for a sword [no better than the dagger](#the-short-sword-and-who-sells-it).

## The sword everybody has today

It hits like a longsword and asks for nothing. *Proposed:* it stays **the sword you came with**, plain, for travellers who already exist. New ones get the dagger. No one loses anything, and in half a year it's a mark of having been here early.

## Arrows and darts

| | From | Does |
| --- | --- | --- |
| **Practice arrows** | Linnet, free. Built | A twentieth of a blow |
| **Arrows** | A shaft, points, feathers, glue. 24 to a sheaf | Half a blow |
| **Broadheads** | The same, with more iron | A tenth more on hide, a fifth less on shell |
| **Bodkins** | The same, with steel | Never glance off shell. A tenth less on hide |
| **Darts** | Half a shaft, bristleback spines, a feather, glue. 12 to a case | A third of a blow. Hold venom |

**Why arrows have to come back.** An archer alone looses about 450 in an hour in the field. If each were gone for good, that would be **more than an hour of somebody's work for every hour of shooting**, and nobody would shoot. With one in twelve breaks it's four to seven minutes. *Calculated.*

**How it plays.** An arrow lies where it fell, or in what it hit, for a few minutes. Walk over it and it's back in the quiver, with no key to press. Others can pick them up for you, and they go to you. In the water or down a cliff they're gone.

**A quiver** holds two sheaves of two kinds, and the borrowed one holds twenty arrows. Spare sheaves go in the satchel, one space each.

**Left out:** fire arrows (nobody sets fire to a wood), slings and crossbows. Each would need its own animation and none would play differently enough.

## What I would challenge

- **Thirteen is still a lot of animation.** Only seven ways of moving are really different: stab, cut, heavy one-handed, heavy two-handed, thrust with a pole, draw, throw. *Build one of each first:* dagger, sword, axe, maul, spear, bow, darts. The other weapons then need a new picture and new numbers, no new movement.
- **The pike is the riskiest.** Its reach only pays with somebody in front, and [bots can't show that](https://github.com/jssblngr/mmoconcept/blob/claude/lore-classes/docs/classes.md). Try it last, with two people.
- **The bows aren't measured.** Their numbers are chosen so that a longbow gives the same each second as a shortbow. An archer nobody can reach may still be too strong.

**The smallest experiment,** [now built](#built-the-first-experiment): the dagger, the sword and the maul in solo play, for one evening against the same three dens. If you couldn't tell from the feel alone which one is in your hand, more weapons won't help.

## The strongest build a min-maxer would find

| Tried | What it gives | What stops it |
| --- | --- | --- |
| **Maul for shell, battle axe for hide, both along** | The right one each time, a seventh to a third better | Only one long thing hangs on your back. The other takes four spaces and a quiet moment |
| **Longbow, always unnoticed** | Doubled first arrows | Only the first, and Balance pays for each. Not measured |
| **Dirk and venom on something large** | A lasting wound | It never adds up, and costs two vials an hour |
| **Three archers and a bear that reaches nobody** | A safe kill | **Not solved.** It's the first thing to test once arrows hurt |

## How it was measured

- **The table of fights:** the class session's trial (`tools/trial.sh`) with my numbers for each weapon, on a copy of the game. Its own Halfling results came out the same first. Bots, alone, that never step back. No redjaws and no wolves in it: crabs and mossbacks stood in for shell, and wolves circled a lone bot for ever.
- **When each is ready:** the class session's `tools/classes.py`, with my thresholds for the dirk, the boar spear and darts.
- **Work and ammunition:** `python3 tools/items.py` and `python3 tools/items.py budget`.
- **Not measured:** bows, darts, the pike's reach, venom, groups. **No player has tried any of it.**
