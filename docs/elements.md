# Six elements over Earth, Sun and Moon

*Written on 28 December 2026 by the class session, from the creator's idea. **Spoilers.** [The class spec](classes.md) · [The lore](lore.md) · [Every creature](bestiary.md)*

> "Spec me how we can overlay an elemental chart on top of the moon/sun/earth system we have now. Earth/Sun/Moon are competing and pulling travellers in each direction, and some align with elements more than others: moon keeps referencing cold, sun warmth obviously. I'm imagining an elemental chart with weaknesses/resistances."

**Nothing here is built, and everything below is proposed, but for one thing.** *Decided by the creator, 28 December:* "We don't want scholar's to be impactful on combat." So blue light adds no damage. It did in the first version of this page. Numbers are calculated, not played.

![The triangle of Earth, Sun and Moon inside a ring of six elements](art/classes/elements.png)

## In two minutes

1. **Three elements stand at the corners, and three grow where two of them meet.** So nobody chooses an element. Where you lean on the chart already says it.
2. **The three great ones chase each other.** Flame melts Frost, Frost splits Stone, Stone smothers Flame.
3. **What lies straight across hurts, both ways.** Flame and Tide, Frost and Root, Stone and Wind.
4. **Like hardly hurts like.** Everything else is as it was.
5. **A company brings the elements.** An ember or a torch brings Flame, a Fighter's heavy weapon brings Stone. A scholar's blue light brings no damage. At most it [shows where to strike](#what-blue-light-does).
6. **It's a nudge.** A quarter more or a fifth less. Whoever never notices it loses nothing.

## The six

| | Stands | Why there | What it's like |
| --- | --- | --- | --- |
| **Stone** | at the Earth | He never throws anything away | heavy, patient, hard |
| **Flame** | at the Sun | She lends the warmth | warm, bright, generous |
| **Frost** | at the Moon | Its light leaves you cold | still, clear, quiet |
| **Root** | between Earth and Sun | What grows needs ground and light. Amber is sunlight a tree has kept | holding, mending, stubborn |
| **Tide** | between Moon and Earth | The Moon pulls the water over the land. Everything wet and deep, and venom as well | pulling, hiding, taking |
| **Wind** | between Sun and Moon | It blows where warm meets cold. Breath, voices, wisps | light, restless, gone |

**Why they fit what we have.** These were in the game, the lore or the spec before the elements were:
- A wisp is warmth and a dream without a body. So it belongs to the Sun and the Moon and not to the Earth: that's Wind, straight across from Stone. *The lore session's.*
- The lesson that finds the fallen stands halfway between Sun and Moon too.
- Osric's amber lies between Earth and Sun, and that's Root.

## Who beats whom

| | Hurts more | Is hurt more by |
| --- | --- | --- |
| **Flame** | Frost, Tide | Stone, Tide |
| **Frost** | Stone, Root | Flame, Root |
| **Stone** | Flame, Wind | Frost, Wind |
| **Root** | Frost | Frost |
| **Tide** | Flame | Flame |
| **Wind** | Stone | Stone |

**Each pair makes sense without a chart.** Water puts out a fire, and a fire dries up a puddle. Winter kills the plant, and the plant is back in spring. Wind wears down the rock, and the rock stops the wind.

**Fire and ice aren't opposites here.** With three powers nobody has one: opposite the Sun lies whatever has no Sun in it, the water and the deep. That's why the chase round the corners is needed. Everybody expects fire to melt ice, and it does.

## What a blow does

- **An ordinary blade is plain.** It does what it does today.
- **Warm light lends Flame to every blow near it,** whoever strikes. An ember held close does, and a torch half as much.
- **A light never makes a blow worse.** Otherwise a healer would have to put the ember away in front of everything red, and nobody would mend.
- **Heavy weapons are Stone.** They do a fifth less against Stone. *A maul is in the game's files, but nobody can get one yet.*

| Blows until it falls | Plain | With what beats it | With its own kind |
| ---: | ---: | ---: | ---: |
| 6 | 6 | 5 | 8 |
| 12 | 12 | 10 | 15 |
| 30 | 30 | 24 | 38 |
| 100 | 100 | 80 | 125 |

*A quarter more and a fifth less. For tuning.*

**Later, when they exist:** venom for Tide, amber for Root. *Frost and Wind have no giver. So for now nothing does more damage to Stone and Root, and a good sword does as well as ever.*

### What blue light does

**Not decided.** The creator: "I could potentially be sold on moonlight slightly increasing accuracy on creatures that respond to it's element. It 'highlights' weak spots." Those are Stone and Root, so the mossbacks and the Redjaws. The Refuge session proposes that one miss in six lands after all, and that it never adds up.

**I'd add a limit: never more than one blow in ten more.** Without it the light does most for whoever is far too weak, because they miss most:

| Ranks | Against | Misses in 100 blows | More blows land, one miss in six | With the limit |
| ---: | --- | ---: | ---: | ---: |
| 150 | a lichen mossback | 3 | nothing to speak of | the same |
| 60 | a Redjaw guard | 27 | 6% | 6% |
| 400 | the Queen | 39 | 11% | 10% |
| 150 | the Queen | 60 | 25% | **10%** |
| 60 | an elder mossback | 71 | 41% | **10%** |

*Calculated for a Fighter who trains evenly:* `python3 tools/elements.py seams`. With the limit the Queen needn't be an exception.

## What a creature is

**Most are plain.** A rat is a rat. 36 of the 86 creatures, every colour counted, would have an element, and **you can see which.** Nearly all of these colours are in the game already.

| | Looks | Today |
| --- | --- | --- |
| **Flame** | red, rust | rust bristleback, red boar, red toad, red newt, rust beetle, crested strider |
| **Frost** | white, frosted | white hare, white stoat, white strider, white wolf, hoary gulon, hoary marmot |
| **Root** | green, or full of amber | moss bristleback, horned beetle, the Redjaws |
| **Stone** | grey and heavy, a shell like a boulder | the mossbacks, ash hound, black bristleback |
| **Tide** | blue, blue-black | blue crab, midnight beetle, gloam hound, black fox |
| **Wind** | pale, drifting | the wisps, pale bristleback |

- **The Redjaws are red and yet Root,** for the amber in their halls. As Flame only heavy weapons would help against them, and nobody has one yet. As Root blue light could show their weak spots, and it's always dark down there.
- **The two red crabs** live in the sea and look like fire. Leave them plain, or paint them blue.
- **The thing in the Blackspruce lies off the chart.** It's "earth energy" that has "twisted and corrupted", in the creator's words, and the Moon has no part in it. For you and me it's *Rot*. It keeps the numbers the creator chose, with an ember counting double, and the chart never adds to them. That it doesn't fit is a clue for whoever has worked out the rest. *The lore session's idea. In the first version of this page it was Tide.*

## What it does to you

*A second step. I'd build the blows first and look at them for a while.*

**You are what you lean towards.** Whoever stands in the middle has no element, and nothing changes for them. The further out, the more. So a newcomer never has to know about any of it.

| Far along | Mostly | Bites that hurt more | Bites that hurt less |
| --- | --- | --- | --- |
| Mauler, Anchor, Fencer, Strider | Stone | Frost, Wind | Stone |
| Lifecaller, Beacon | Flame | Stone, Tide | Flame |
| Scholar | Frost | Flame, Root | Frost |
| Paladin, Wayfarer | Root | Frost | Root |
| Viper, Warden | Tide | Flame | Tide |
| Conduit | Wind | Stone | Wind |
| Ranger | a little of Root and Stone | hardly any | hardly any |
| Traveller | nothing | none | none |

A Mauler takes about 22% more from a white wolf and 17% less from a mossback. *Calculated.*

## How anybody finds out

- **No numbers, no arrows over heads, no word such as "weak".** You hear it and see it: a hiss, a crack, steam, a duller thud. One line in the log, the first time only.
- **A scholar's looking tells it.** That skill was accepted on 28 December, to show a creature's "strength, and weaknesses". Until now there was hardly anything for it to say. *"It doesn't like the warm."*
- **The ring grows on the ledger's chart.** An element appears there when you've met it, a line between two when you've seen it work. It's how the class icons get there today.

## What I would challenge

- **It can turn into homework.** Many games end with a bag of six swords and a list on a second screen. That's why the elements come from who is standing beside you and hardly at all from what's in your bag.
- **It mustn't shut anybody out.** So never more than a quarter, and most things plain.
- **Healers gain the most,** since an ember is out in every fight anyway. Tide and Frost creatures get easier for every company with a healer. If it shows, those creatures get a little more Health. *And if healers shouldn't add to a fight either, as scholars don't, then only the torch lends Flame.*

**Left out on purpose:** elements for each people, elements that change with weather or season, more than six, and one element that makes another stronger. Each could come later. Any of them now would make it a table to learn by heart.

## The first build

**Small.** The game has one place already where a blow near a light gets stronger, for the thing in the Blackspruce (`softened` in `shun.gd`, used by `blow` in `encounter.gd`). It would look at a creature's element instead of asking whether it's *that* one.

1. **Two colours, one light.** The white ones are Frost and the blue ones Tide. Ember and torch lend Flame. One word for each creature in `creatures.json`, and a sound.
2. **Play it for some evenings.** The question isn't whether the numbers are right. It's whether anybody says "hold on, do that again".
3. **Then** the other colours, heavy weapons, blue light if the creator wants it, what a scholar's looking says, and the ring on the chart.
4. **Last,** what you lean towards and what it does to you.

## The picture

**Give GPT the sketch above together with the words below.** Image makers are poor at counting and at who stands where, and the sketch settles that. *The picture names no creature, trainer or class and none of the Moon's secrets. It does give the wheel itself away, so it isn't for players who should find that out.*

```text
Use the attached sketch as the exact layout. Keep every position, arrow and word. Repaint it beautifully.

Create a square illustrated chart, like a page from an old hand-painted almanac in a storybook fantasy world. Warm cream parchment, soft gouache and ink, gentle paper grain, muted natural colours, slightly humorous and homely rather than epic. No glossy game-interface look, no neon, no 3D.

IN THE MIDDLE: one equilateral triangle, point up, its colours melting into each other like watercolour.
- Top corner: the Moon, a plain pale rock of a moon in a deep blue night. Label: MOON
- Lower right corner: the Sun, warm gold. Label: SUN
- Lower left corner: the Earth, a green hill. Label: EARTH
- The exact centre: a small, empty cream circle with no label.

AROUND IT: a thin ring with exactly six round painted medallions, evenly spaced like the hours on a clock. Each has its name beside it.
- 12 o'clock: Frost. A snowflake of ice on pale blue.
- 2 o'clock: Wind. Curling breath on pale lilac-grey.
- 4 o'clock: Flame. A small warm fire on orange.
- 6 o'clock: Root. A green sprout with its roots showing, one drop of amber among them, on olive green.
- 8 o'clock: Stone. A mossy boulder on grey-green.
- 10 o'clock: Tide. A dark curling wave on deep teal.

THREE BOLD ARROWS along the sides of the triangle, all chasing each other in one direction:
- from SUN up to MOON
- from MOON down to EARTH
- from EARTH across to SUN

THREE FINE DOTTED LINES straight through the centre, without arrowheads, each joining two medallions that face each other:
- Frost and Root
- Wind and Stone
- Flame and Tide

AT THE BOTTOM, two short lines in hand-lettered ink:
"Flame melts Frost. Frost splits Stone. Stone smothers Flame."
"What lies across hurts both ways."

The only words in the picture are MOON, SUN, EARTH, Frost, Wind, Flame, Root, Stone, Tide and those two lines, spelled exactly like this. No other text, no numbers, no people, no creatures, no logos, no faces on the Sun or Moon.
```

**Look at these before you keep one:** six signs and no more. Frost at the top, Root at the bottom. The arrows go Sun to Moon to Earth to Sun. All the words are spelled right.

## How it was worked out

`python3 tools/elements.py` has the places, the wheel, the classes, the blows and the list of creatures, and `picture` draws the sketch. The colours of the creatures are from `creatures.json` on `main`, 0.90.0. No fight was simulated and nothing was played.
