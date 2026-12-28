# Six elements over Earth, Sun and Moon

*Written on 28 December 2026 by the class session, from the creator's idea, second version. **Spoilers.** [The class spec](classes.md) · [The lore](lore.md) · [Every creature](bestiary.md)*

**Nothing here is built.** Numbers are calculated, not played.

**The creator, 28 December**
- "I'm imagining an elemental chart with weaknesses/resistances", laid over Earth, Sun and Moon: "moon keeps referencing cold, sun warmth obviously."
- "Stone isn't really hurt by wind, or frost? But it is by rain."
- "Tide is a force - we should use water if it's for water."
- "Roots also break dirt and stone."
- "We don't want scholar's to be impactful on combat."
- **"Keep this chart."** So the six elements, where they stand and who beats whom are decided.

*Everything else on this page is proposed: how much a blow does, what else lends an element, which creature is what, and what it does to you.*

![The painted chart: six elements in a ring round Earth, Sun and Moon, twelve arrows, and below them Harmony with its three pairs](art/classes/elements-painted.jpg)

*Painted by the creator with ChatGPT, 28 December 2026, from the [sketch and prompt](#the-picture) below. Harmony is the creator's own addition. Keep that credit with it.*

## In two minutes

1. **Three elements stand at the corners, and three where two of them meet.** So nobody chooses an element. Where you lean on the chart already says it.
2. **Each beats two and minds two,** the way anybody would expect. Nothing has to be learned by heart.
3. **Like hardly hurts like.** Everything else is as it was.
4. **What you hold matters little, who and what is round you matters more:** an ember, a torch, the rain.
5. **It's a nudge.** A quarter more or a fifth less. Whoever never notices it loses nothing.

## The six

| | Stands | Why there | Beats | Minds |
| --- | --- | --- | --- | --- |
| **Stone** | at the Earth | He never throws anything away | smothers Flame, stops Wind | Water, Root |
| **Flame** | at the Sun | She lends the warmth | melts Frost, burns Root | Water, Stone |
| **Frost** | at the Moon | Its light leaves you cold | freezes Water, kills Root | Flame, Wind |
| **Root** | between Earth and Sun | What grows needs ground and light. Amber is sunlight a tree has kept | breaks Stone, holds off Wind | Flame, Frost |
| **Water** | between Moon and Earth | The Moon pulls it over the land. Rain, rivers, the marsh, and venom | wears down Stone, puts out Flame | Frost, Wind |
| **Wind** | between Sun and Moon | It blows where warm meets cold. Breath, voices, wisps | dries Water, sweeps away Frost | Stone, Root |

**Three pairs leave each other alone,** and they're friends anyway: Wind and Flame, Water and Root, Frost and Stone.

**Why just these arrows.** I listed whatever anybody would nod at, with the creator's words as fixed, and let the computer try every combination. Only one lets each element beat two and mind two without a pair that hurts each other. *The weakest of the twelve is Wind against Frost:* a gale carries off the snow, and a thaw comes on the wind.

*The first version had opposites straight across the ring. It was a prettier rule, and it made wind and frost break stone, which nobody believes. Common sense goes first.*

**A wisp is Wind,** since it's warmth and a dream without a body. So it belongs to the Sun and the Moon and not to the Earth. *The lore session's.*

## What a blow does

- **An ordinary blade is plain.** It does what it does today.
- **Warm light lends Flame to every blow near it,** whoever strikes. An ember held close does, and a torch half as much.
- **Rain lends Water to every blow struck in it.** It costs nobody anything, and it puts the torches out, as it does today. *That's Water beating Flame, and it's been in the game since the first storm.* So a wet day is a good day for mossbacks.
- **Neither ever makes a blow worse.** Otherwise a healer would have to put the ember away in front of everything red.
- **Heavy weapons are Stone.** They do a fifth less against Stone. *A maul is in the game's files, but nobody can get one yet.*

| Blows until it falls | Plain | With what beats it | With its own kind |
| ---: | ---: | ---: | ---: |
| 6 | 6 | 5 | 8 |
| 12 | 12 | 10 | 15 |
| 30 | 30 | 24 | 38 |
| 100 | 100 | 80 | 125 |

*A quarter more and a fifth less. For tuning.*

**With an ember, the rain and a heavy weapon** there's something against everything but Water. **Later, when they exist:** venom for Water, amber for Root. Frost and Wind have no giver.

### What blue light does

**No damage, but it shows weak spots.** *Decided by the creator, 28 December:* "moonlight slightly increasing accuracy on creatures that respond to it's element. It 'highlights' weak spots." One miss in six lands after all, and **never more than one blow in ten more:** "yeah that's a fair amount."

With this chart those creatures are Water and Root: blue crab, midnight beetle, gloam hound, black fox, moss bristleback, horned beetle. *Which creature has which element is still proposed.* Without the limit it would do most for whoever is far too weak, as the last line shows.

| Ranks | Against | Misses in 100 blows | More blows land |
| ---: | --- | ---: | ---: |
| 20 | a moss bristleback | 6 | 1% |
| 20 | a gloam hound | 26 | 6% |
| 60 | a gloam hound | 8 | 1% |
| 60 | something as far beyond them as an elder mossback | 71 | 41%, with the limit 10% |

*Calculated for a Fighter who trains evenly:* `python3 tools/elements.py seams`

## What a creature is

**Most are plain.** A rat is a rat. 36 of the 86 creatures, every colour counted, would have an element, and **you can see which.** The colours are in the game already.

| | Looks | Today |
| --- | --- | --- |
| **Flame** | red, rust | rust bristleback, red boar, red toad, red newt, rust beetle, crested strider, the Redjaws |
| **Frost** | white, frosted | white hare, white stoat, white strider, white wolf, hoary gulon, hoary marmot |
| **Root** | green | moss bristleback, horned beetle |
| **Stone** | grey and heavy, a shell like a boulder | the mossbacks, ash hound, black bristleback |
| **Water** | blue, blue-black | blue crab, midnight beetle, gloam hound, black fox |
| **Wind** | pale, drifting | the wisps, pale bristleback |

- **The Redjaws are Flame, and their hive stays as hard as it is:** an ember does nothing extra there, and it never rains.
- **The two red crabs** live in the sea and look like fire. Leave them plain, or paint them blue.
- **The thing in the Blackspruce lies off the chart.** It's "earth energy" that has "twisted and corrupted", in the creator's words, and the Moon has no part in it. For you and me it's *Rot*. It keeps the numbers the creator chose, with an ember counting double, and the chart never adds to them. That it doesn't fit is a clue for whoever has worked out the rest. *The lore session's idea.*

## What it does to you

*A later step. I'd build the blows first and look at them for a while.*

**You are what you lean towards.** Whoever stands in the middle has no element, and nothing changes for them. The further out, the more. So a newcomer never has to know about any of it.

| Far along | Mostly | Bites that hurt more | Bites that hurt less |
| --- | --- | --- | --- |
| Mauler, Anchor, Fencer, Strider | Stone | Water, Root | Stone |
| Lifecaller, Beacon | Flame | Water, Stone | Flame |
| Scholar | Frost | Flame, Wind | Frost |
| Wayfarer | Root | Flame, Frost | Root |
| Paladin | half Root, half Stone | Flame, Frost and Water a little | Stone a little |
| Viper, Warden | Water | Frost, Wind | Water |
| Conduit | Wind | Stone, Root | Wind |
| Ranger | a little of Root and Stone | hardly any | hardly any |
| Traveller | nothing | none | none |

A Mauler takes about 22% more from a gloam hound and 17% less from a mossback. *Calculated.*

## Harmony, and the loan

**The creator's idea, 28 December, "just spitballin'".** "Each element strengthens its partner." The three pairs that leave each other alone get a name and a use:

| | Pair | For |
| --- | --- | --- |
| **Flourish** | Water and Root | healing |
| **Kindle** | Wind and Flame | damage |
| **Fortify** | Frost and Stone | "clarity and concentration. Frost quiets distractions, and Stone holds a thought steady" |

And how you get them: "The fighter and healer arcs pull those bonuses by taking a loan from across the spectrum?"

**The creator on the first draft:** "Yes, borrow and pay is great. I just don't like that both healer and scholar borrow from earth. Wonder if that's worth reworking for balance somehow." *So borrow and pay is decided.* On the ring below with its prices, and Flourish as mending that goes on by itself: **"like it! ship it!"** *So that is to be built, with the numbers as a first try.*

### Who lends to whom

**Everybody knocks at the next door along.** It's the order of the first story, which everybody in Pebblewick knows: the Nobody went to the Earth, then to the Sun, then to the Moon. So each of the three lends once. *The lore session came to the same ring from the story, on its own, as this page did from the sums:* [Knocking next door](lore.md), on `claude/lore`.

| | Borrows from | Because it lends | And the pair needs it |
| --- | --- | --- | --- |
| **Fighters,** at the Earth | the **Sun** | warmth | *Kindle* is Wind and Flame, three quarters hers |
| **Healers,** at the Sun | the **Moon** | dreams. Sleep is the oldest medicine | *Flourish* is Water and Root. They have half of Root themselves. What they lack is Water, and the Moon is what moves it |
| **Scholars,** at the Moon | the **Earth** | a body that keeps still | *Fortify* is Frost and Stone. Frost they have, and Stone is his |

There are only two ways in which each lends once and nobody to their own. The other way asks the Sun for Frost and Stone, and she has neither. *In the first draft the Earth lent twice and the Moon never.*

### What you get, and what you owe

**Only for people who have come far.** *Decided by the creator, 28 December:* "i think this loan should only become available after like 500 total ranks, and then require a quest to unlock before those trainers will teach you." That's about 67 hours in a regular company of three, some three months at five hours a week. *The quest is being worked out with the lore session.*

*A first try, accepted to be built:* **fifteen seconds of having it, two minutes of owing.** You pay back somewhat more than you got.

| | For fifteen seconds | Worth | For two minutes after | Costs |
| --- | --- | --- | --- | --- |
| **A Fighter: Kindle** | blows half as heavy again | 11 to 16 blows | **burned low:** Balance comes back a quarter slower | 12 to 30 blows, the more the longer the fights |
| **A healer: Flourish** | whatever you touch **goes on mending by itself** when you let go | a full pool of mending or less for each friend who's hurt | **cold:** Spirit hardly comes back | about a pool and a half |
| **A scholar: Fortify** | what you hold stays held. One bite doesn't wake you from sitting or end the veil | | **heavy:** slower on your feet | |
| **Whoever stands between** | the same, half as strong | | the same, **for one minute** | |

**Why a healer isn't given Spirit.** The first draft let mending cost nothing for fifteen seconds. The creator, 28 December: "not sure that healing costing no spirit would be a valuable buff for healers. Most healers will probably train excessively in spirit regen as it is to limit healing cost." *That's right, and the sums say it more sharply:* a full pool lasts 13 to 18 seconds of mending without a stop, so a healer who isn't dry already would have gained next to nothing, 0 to 20 Health.

What holds a healer back in a bad moment is having one hand. So that's what the loan is for, and no lesson can buy it:

- **You touch a friend for a moment, let go, and they go on mending** as fast as in your hand, until the fifteen seconds are over. It's no longer your Spirit that does it.
- **Stay with them and it's both together,** so twice as fast for one who is in real trouble.
- **Go from one to the next** and three of them mend at once, while your hand is free for a fourth.
- It's what growing does: you plant it, and it goes on without you. *And what sleep does. The lore session: "they sleep the wound half away".*

**Does it still hold at 500 ranks and above?** *Calculated:* `python3 tools/elements.py harmony`

| Ranks in all | Healer: more mended with one hurt, two, three | Two minutes of cold cost | Fighter: more blows | Two minutes burned low cost |
| ---: | ---: | ---: | ---: | ---: |
| 500 | 166, 310, 432 Health | 221 | 11 | 18 in short fights, 22 in long ones |
| 1,000 | 187, 349, 487 | 307 | 15 | 23 and 28 |
| 2,000 | 200, 373, 520 | 439 | 16 | 12 and 31 |

- **For a healer it holds.** With one hurt it isn't worth it, with two it's about even, with three it saves the day. At 500 they gain a little more by it than at 2,000, since the pool goes on growing and the quickness of the hand hardly does.
- **For a Fighter it holds as well.** Only at 2,000, and only when every fight is over in a dozen seconds, does the price get cheap: so much Balance lasts that long by itself.
- **Half as strong needs half the debt.** Somebody half and half at 1,000 ranks gets 6 more blows and would pay 12 to 22 for two minutes, but 6 to 13 for one. As a healer they mend 92 more with two hurt, against 143 for two minutes and 48 for one.
- **Who gets it whole:** whoever has two thirds of what counts on their own side, as at the late doors. Everybody else gets half.

**The price is dearest to whoever trained the return of Spirit the most,** since that's just what the cold takes. After moonlight the cold lasts ten minutes. Here that would be far too much, and nobody would ever borrow.

- **Each price hits what that class lives on:** Balance, Spirit, and for a scholar, who can't fight, the legs.
- **The same door doesn't open twice until it's paid.** So it never adds up. *The cold is one and the same, whether from moonlight or from Flourish: a healer who has lit the blue light can't borrow from the Moon until they're warm again.* A scholar can, since they borrow from the Earth.
- **In a long fight you pay before it's over.** So it's for finishing something, or for saving somebody, and not for beginning.
- **You can owe all three only if you belong to none of them.** A Traveller who borrows from everybody, one after the other, is for half a minute *thrice owed.* Nobody ever says so.
- **Fortify does nothing in a fight,** so it keeps to "we don't want scholar's to be impactful on combat".

### How it's used

*Proposed.*

- **One key.** That's within "one or two maybe at best". I'd let it take the place of the two arts I had proposed for the last doors, [the shout and the flare](classes.md#what-an-art-on-a-key-has-to-be). One idea that everybody shares is better than two that nobody sees for a year.
- **Everybody can see it:** a warm shimmer on a Fighter, blue-green at a healer's hands. So friends know that now is the moment.
- **The Requited never borrow,** on principle, and none of them teaches it. *The lore session's.*
- **You learn it from somebody on the lender's side.** A Fighter asks a healers' teacher for one lesson, a healer goes to the Moon's people, a scholar to a Fighters' captain.
- **Later, perhaps:** a companion who leans the lender's way and stands beside you vouches for you, and you owe for half as long. So a Fighter borrows best next to a healer, a healer next to a scholar, and a scholar next to a Fighter.

**What to watch**
- **The Hum,** a lesson proposed for the monastery, also lets mending go on for a few breaths. If both are built, the Hum should be the small version of this that's always there.
- **It must stay a decision.** If everybody presses it at the start of every fight, the price is too low. If nobody does, it's too high. The two minutes are the number to try. There's a second way to be wrong: people who have waited three months for it want to feel it.
- **Fortify sounds like armour.** With this meaning perhaps *Steady*. There's time: it's built last.

### Building it

*Being built since 28 December in a session of its own, on `claude/lore-loan`, to join `main` after the deep forest as 0.95.0. Kindle alone comes first, in solo play, so that the creator can feel it before the rest is made. Checked against `main` at 0.93.0. It doesn't need the elements: those are a step of their own.*

**Now: Kindle and Flourish.** Fortify waits, because sitting still and the veil aren't in the game. Whoever stands between gets either of the two at half strength, and owes for one minute.

| | How | Where |
| --- | --- | --- |
| **The numbers and words** | one file, `loans.json`: 15 seconds, 120 seconds, and 60 for whoever gets half, half as heavy, a quarter slower, and every line | beside `moonlight.json`, which is the model for all of it |
| **What is kept** | what is running and for how long, and what is still owed to whom. Only the debt is saved. Signing out ends the gift and the debt begins. It counts down only while they're in the world, or signing out would be the way round it | a small `loan.gd`, as `moonlight.gd` does with the cold. A save without it reads as nobody owing anything |
| **Kindle** | while it runs every blow and arrow does half as much again | `blow` and `pierce` in `encounter.gd`, where `Weapons.force` is |
| **Burned low** | `recovery` times three quarters | `player.gd` `steady` |
| **Flourish** | whoever is mended while it runs goes on at that healer's speed until it ends, without Spirit and without the healer's Health. Touched and held is both together | `transfer` in `care.gd`, and one step a moment for those who go on |
| **Cold** | the cold there is, for 120 seconds or 60. Whoever is cold already is refused | `moonlight.gd` `chill` |
| **The key** | one line in `ALL` in `abilities.gd`. The bar and the page do the rest | with a refusal in words: "It's not a door that opens twice" |
| **What others see** | a warm shimmer, a green one, and on whoever goes on mending as well. The bar that pays is pale, as Spirit is when cold | a byte in a traveller's row, so protocol and version go up |

**Rules that are easy to forget**
- The server decides all of it. The client only asks.
- **Two healers' Flourish on one friend don't add up:** the quicker one counts. Otherwise three healers make somebody who can't fall.
- It raises nobody, and it doesn't go on for whoever falls.
- What goes on mending teaches the healer as if they had held it.
- **Against the thing in the Blackspruce Kindle adds nothing near an ember,** where a blow counts double already. The creator asked to keep that strength.
- Nobody can begin a second gift while one is running.

**Who teaches it, and when.** *Decided by the creator:* after about 500 ranks in all, and a quest. *Proposed:* one lesson, once. It stands in the middle of the chart, so it takes nothing away. A Fighter learns it from Ena, a healer from Seren. The words are the lore session's.

**Ena's lesson Kindling is called *Open Hand* from then on,** in `titles` in `teachers.json`. *The lore session's name, from what Ena says to everybody.* Only what is shown changes, never the id.

**To measure before and after,** beside the usual suites: a company of three at 500, 1,000 and 2,000 ranks, forty fights each, without a loan, with one whenever it's free, and with one only when two are hurt. *It's right if the last wins clearly more than the first, and the second hardly more.* If "whenever it's free" is as good, the price is too low.

**What only a person can say:** whether the moment feels big enough, and whether anybody misses the bar turning pale.

## How anybody finds out

- **No numbers, no arrows over heads, no word such as "weak".** You hear it and see it: a hiss, a crack, steam, a duller thud. One line in the log, the first time only.
- **A scholar's looking tells it.** That skill was accepted on 28 December, to show a creature's "strength, and weaknesses". Until now there was hardly anything for it to say. *"It doesn't like the warm."*
- **The ring grows on the ledger's chart.** An element appears there when you've met it, an arrow when you've seen it work. It's how the class icons get there today.
- **People say what they've seen outdoors,** and never that there's a chart. One line for each arrow is written, on [the lore page](lore.md) under "What people say about stone, fire and rain". Tam: "Stand behind the wall. The wind hasn't learned to go round yet."

## What I would challenge

- **It can turn into homework.** Many games end with a bag of six swords and a list on a second screen. That's why the elements come from what is round you and hardly at all from what's in your bag.
- **It mustn't shut anybody out.** So never more than a quarter, and most things plain.
- **Healers gain the most,** since an ember is out in every fight anyway. Everything white or green gets easier for a company with a healer. If it shows, those creatures get a little more Health. *And if healers shouldn't add to a fight either, as scholars don't, then only the torch lends Flame.*
- **Nobody should wait for rain.** If people do, it's too strong.

**Left out on purpose:** elements for each people, elements that change with the season, and more than six. Each could come later. Any of them now would make it a table to learn by heart.

## The first build

**Small.** The game has one place already where a blow near a light gets stronger, for the thing in the Blackspruce (`softened` in `shun.gd`, used by `blow` in `encounter.gd`). The same kind of rule would stand beside it for creatures with an element. `shun.gd` itself stays as it is, since what lives there lies off the chart.

**When:** on `main` after 0.93.0, where a torch that burns down gives less light, and after 0.94.0, the deep forest. A torch then lends as much Flame as it still gives. *Agreed with the lore session, 28 December.*

1. **Two colours, one light.** The white ones are Frost and the green ones Root. Ember and torch lend Flame. One word for each creature in `creatures.json`, and a sound.
2. **Play it for some evenings.** The question isn't whether the numbers are right. It's whether anybody says "hold on, do that again".
3. **Then the rain,** against mossbacks and everything red.
4. **Then** the other colours, heavy weapons, blue light and its weak spots, what a scholar's looking says, and the ring on the chart.
5. **Last,** what you lean towards and what it does to you.

## The picture

**Done, 28 December:** the painted chart at the top. All twelve arrows and all the words are right. This is how it was made.

![The sketch it was painted from](art/classes/elements.png)

**Give GPT the sketch together with the words below.** Image makers are poor at counting, and twelve arrows are a lot. If they come out wrong twice, ask for the same picture without arrows and without the lines at the bottom. Arrows and words can be laid over it afterwards from the sketch.

*The picture names no creature, trainer or class and none of the Moon's secrets. It does give the chart itself away.*

```text
Use the attached sketch as the exact layout. Keep every position, every arrow with its direction and colour, and every word. Repaint it beautifully.

Create a square illustrated chart, like a page from an old hand-painted almanac in a storybook fantasy world. Warm cream parchment, soft gouache and ink, gentle paper grain, muted natural colours, slightly humorous and homely rather than epic. No glossy game-interface look, no neon, no 3D.

IN THE MIDDLE, pale and in the background: one equilateral triangle, point up, its colours melting into each other like watercolour.
- Top corner: the Moon, pale blue night. Label: MOON
- Lower right corner: the Sun, warm gold. Label: SUN
- Lower left corner: the Earth, green. Label: EARTH

AROUND IT: exactly six round painted medallions, evenly spaced like the hours on a clock, each with its name inside.
- 12 o'clock: Frost. A snowflake of ice on pale blue.
- 2 o'clock: Wind. Curling breath on pale lilac-grey.
- 4 o'clock: Flame. A small warm fire on orange.
- 6 o'clock: Root. A green sprout with its roots showing, on olive green.
- 8 o'clock: Stone. A plain boulder on grey.
- 10 o'clock: Water. Rain falling on a small wave, on deep blue.

EXACTLY TWELVE ARROWS, painted like brush strokes, each in the colour of the medallion it starts from. Every medallion has two arrows going out and two coming in:
- Water to Stone, Water to Flame (deep blue)
- Flame to Frost, Flame to Root (orange)
- Frost to Water, Frost to Root (pale blue)
- Root to Stone, Root to Wind (olive green)
- Stone to Flame, Stone to Wind (grey)
- Wind to Water, Wind to Frost (lilac)
No arrows between Frost and Stone, Wind and Flame, or Root and Water.

AT THE BOTTOM, six short lines in hand-lettered ink, in two columns, each with a small dot in its colour:
"Water wears down Stone and puts out Flame."
"Flame melts Frost and burns Root."
"Frost freezes Water and kills Root."
"Root breaks Stone and holds off Wind."
"Stone smothers Flame and stops Wind."
"Wind dries Water and sweeps away Frost."

The only words in the picture are MOON, SUN, EARTH, Frost, Wind, Flame, Root, Stone, Water and those six lines, spelled exactly like this. No other text, no numbers, no people, no creatures, no logos, no faces on the Sun or Moon.
```

**Look at these before you keep one:** six signs and twelve arrows, two out of each and two into each. Frost at the top, Root at the bottom. All the words are spelled right.

## How it was worked out

`python3 tools/elements.py` has the places, who beats whom, the classes, the blows and the list of creatures, and `picture` draws the sketch. The colours of the creatures are from `creatures.json` on `main`, 0.90.0. No fight was simulated and nothing was played.
