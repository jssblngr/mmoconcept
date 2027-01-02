# Teachers, ways and the lagoon · creator's spoiler page (0.40)

**Spoilers.** This page is for the creator and whoever tunes the game. It says where every teacher is, what they ask before they teach, what each skill really does and the numbers behind it. Players should find all of this by walking, asking and comparing notes; the [player guide](player-guide.md) stays spoiler-free.

Everything here is prototype tuning from 0.40 unless marked otherwise ([decisions](decisions.md#040--teachers-and-a-shared-discovery)). The numbers live in [teachers.json](../game/data/teachers.json) (`teachers`, `ranks`, `standing`, `raising`, `untraining`) and the residents' words in [residents.json](../game/data/residents.json). Tiles are named by their column and row in the region (`x_z`, 64 m each); positions are region metres.

## The teachers

"For" is whose teacher they are. Since [you can't be both](decisions.md#2-january--you-cant-be-both) everybody who has chosen may learn from all of them, and pays for it with what they knew of their own. A Traveller still learns only from those for everyone. "Lessons" is how many ranks one set of materials holds before you must return. "Cap" is the most ranks anyone can reach with that skill.

| Teacher | Where | For | Lessons | Skills | Cap | Before they teach |
|---|---|---|---:|---|---|---|
| **Bram**, road guard (since 0.36) | Brassring, south of the font | everyone | 7 | Fitness, Renewal | Fitness 7, Renewal 25 | nothing |
| **Kest**, Fighter drills (0.36) | west of Bram | Fighters | 5 | Poise, Footwork, Dodge | — | nothing |
| **Orla**, Fighter captain (0.36) | west of Bram | Fighters | 6 | Aim, Force, Endurance, Vanguard | — | nothing |
| **Ena**, Healer’s breath (0.36) | east of Bram, by the spring | Healers | 8 | Open Hand (its id is Kindling), Endurance. To Fighters once: [how to borrow](#borrowing-from-next-door) | — | nothing |
| **Tovin**, Healer practice (0.36) | east of Bram, the hospice | Healers | 9 | Mending, Solace, Stewardship | — | nothing |
| **Maud**, bonesetter | Bellward, tile 4_10 | Healers | 6 | Reach, Surge | Reach 12, Surge 14 | nothing |
| **Hale**, drillmaster | Threadmarket, tile 4_8 | Fighters | 5 | Challenge | 10 | nothing |
| **Wick**, cove walker | the hidden cove on the south shore, tile 2_2 | everyone | 3 | Pathfinding | 2 | nothing; finding the cove is the test |
| **Hesk**, under the arch | the broken arch among the Ryebarrow farms, tile 9_16 | Healers | 4 | Raising | 10 | three or more ranks learned from Tovin |
| **Oda**, keeper of the ring | the stone ring on the Highsward, tile 12_14 | Healers | 5 | Circle, Wellspring | Circle 10 | another living traveller within 6 m of you |
| **Brunna**, of the hollow | the hollow on the Reedsward, tile 10_14 at (1980, 2860) | Fighters | 4 | Fury | 5 | combat standing 5 or more (hidden; about 50 ranks for a Fighter). Varn sends Fighters to her at the same moment |
| **Grell**, houndwife | beside the Holt hounds in Gloamholt, tile 16_10 | everyone | 4 | Houndlore | 8 | a hound hide in your satchel |
| **Seren**, tidekeeper | on the islet in Moonpool Basin, tile 7_31 | everyone | 5 | Tidewalking. To healers once: [how to borrow](#borrowing-from-next-door) | — | reaching her, [by moonlight](#the-way-over-the-lagoon) |
| **Pip**, who keeps the moon eggs | the hill in Moonpool Basin, tile 7_31 | everyone | 4 | Moonlight | — | [having been in the pool](#pips-lesson). Until then Pip says nothing of teaching |
| **Mab**, by the halfway fire (0.80) | the halfway house on the East Road | everyone | 8 | Keeping watch, Tending | — | nothing. She never calls it training |
| **Ommet**, brain surgeon | the low-tide islet off the Netting, tile 1_9 | everyone | — | takes out every lesson | — | Pathfinding 2 (or Tidewalking 8) to cross; 15 glints; two-step agreement |

**Varn** (0.48) teaches nothing himself. He stands at the Fighter’s Yard gate and [makes Fighters](decisions.md#creator-direction-varn-is-someone-to-look-up-to), as Sella makes Healers. He takes a Traveller at ten completed ranks in any skills, and his words to them change at 0, 4 and 10. What he tells a Fighter changes at combat standing 0, 2, 4, 5 (go to Brunna) and 9, once a session each. His words are under `champion` in teachers.json.

A teacher who will not teach yet says so in character, and never names the rule:

| Teacher | Refusal |
|---|---|
| Hesk | "Your hands are too new for this. Go and mend the living a while longer." |
| Oda | "One voice is only an echo here. Come back when you are not alone." |
| Brunna | "You’d only hurt your wrist. Varn sends me the ones who’ve been knocked flat and got up cross. Come back when you’re one of those." |
| Grell | "You smell of town. Bring me something of theirs, and we'll talk." |
| Every Healers' teacher to a Fighter without an ember | "I teach healing, and you’ve nothing to do it with. Get an ember of your own first. Sella, at the font, knows how that’s done." |
| Hesk, Oda, Brunna to a Traveller | the town teachers' line: "I teach Healers (or Fighters). Bram teaches everyone in the yard…" (out of character for a hidden teacher; a candidate for their own line) |

**Hints in town.** No markers, no log. Tarn (sailmaker) mentions a cove with one way in and a woman who says there are always others (Wick). Sella (well tender) names Maud and Hale and says "others keep to themselves". Kest mentions Brunna, who hits a stone in a hollow on the Reedsward and only bothers with Fighters who've been flattened a few times. Tovin mentions someone under a broken arch among the farms who reaches deeper, and says you'd want steady hands first (Hesk). Wenna (field warden) mentions the ring on the Highsward where nobody sits alone (Oda). Iri (dye frames) says a woman keeps the hounds' company and won't speak to anyone who smells only of town (Grell). Ula, Ena and Tarn have [lines about the lagoon](#the-way-over-the-lagoon).

## What the new skills do

Numbers updated in 0.48. Town skills are in the [economy table](economy.md#every-rank-helps-each-a-little-less). "Per rank" values are in teachers.json `ranks`. "Effective" ranks include shares from blends (Stewardship, Wellspring, Tidewalking, Fitness, Vanguard).

| Skill | Teacher | What it does on the server | Numbers |
|---|---|---|---|
| **Open Hand** (0.95, before that Kindling, which is still its id) | Ena | A blend, and the first lesson for a Healer: Spirit comes back much sooner, with a little Mending and Solace. It replaced Spirit and Flow. The name players see is one line in teachers.json, `titles`. | per rank: 6 Flow, 0.4 Mending, 0.2 Solace |
| **Keeping watch** (0.80) | Mab | A blend, half of the Earth. Counts half as fighting and half as healing for how bright an ember burns, and for nothing else. Costs nobody anything. | per rank: 0.4 Force, 0.4 Footwork, 0.35 Poise, 0.15 Endurance |
| **Tending** (0.80) | Mab | A blend, half of the Sun. It gives a Fighter's ember a glimmer, and no more than a glow however much they learn of it. The Flow in it does something only for somebody who is a healer. | per rank: 0.65 Mending, 4 Flow, 0.4 Solace, 0.1 Endurance |
| **Reach** | Maud | A Healer's touch carries further than arm's length, for healing and raising. | +0.1 m per rank, at most +1.2 m |
| **Surge** | Maud | Heals someone below 40% Health much faster, at a higher Spirit price per point healed. | +15% speed per rank (at most +200%), Spirit per point × (1 + 0.6) |
| **Circle** | Oda | Others close beside your patient who are hurt get part of each moment's healing, paid only in Spirit (no support credit). | radius 1.6 m + 0.15 per rank (at most 3.2 m); share 20% + 4% per rank (at most 60%) |
| **Raising** | Hesk | Reach deeper falls (see raising below). | +4 depth per rank |
| **Wellspring** | Oda | A blend: deeper Spirit, faster Spirit return, a little Raising. | per rank: 0.45 Spirit, 0.5 Flow, 0.06 Raising |
| **Challenge** | Hale | A hound choosing whom to chase counts you nearer than you are; a roused creature turns to you if you stand close enough, whoever it was after. | seem nearer by 0.6 m per rank (at most 5 m); turn them within 2 m + 0.2 per rank (at most 4 m) |
| **Fury** | Brunna | More double blows when below 35% Health. Costs a little maximum Health. | +6% double-blow chance per rank (at most 30%); −3 Health per rank |
| **Pathfinding** | Wick (fast), Seren (slowly, via Tidewalking) | Opens concealed ways. | 1 way rank per rank |
| **Houndlore** | Grell | Evade hounds more often and land more double blows on them. | evasion +1.2% per rank (at most 10%); double blow +5% per rank (at most 40%) |
| **Tidewalking** | Seren | A blend: Balance recovery, Health recovery, a little Health, a little Pathfinding. | per rank: 0.4 Footwork, 0.3 Renewal, 0.3 Endurance, 0.25 Pathfinding |

**Overlaps, on purpose.** Spirit comes back sooner through Ena (Open Hand), Tovin (Stewardship: 0.35 Spirit, 0.35 Flow, 0.2 Mending, 0.15 Endurance) or Oda (Wellspring: 0.45 Spirit, 0.5 Flow, 0.06 Raising). Since 0.68 nobody teaches the size of the pool by itself. Only those last two still add a little to it. Raising depth comes from Hesk (4 per rank, capped at 10 ranks, behind Tovin), or slowly from Wellspring and Mending. Pathfinding comes from Wick (fast, capped at 2) or Seren (a quarter rank per Tidewalking rank, uncapped, with other benefits). Hound fighting comes from Houndlore (hounds only, with evasion) or Force (everything). None of this is written anywhere a player sees.

**Combat standing weights** (hidden, 0.48): Fury 1; Tidewalking and Houndlore 0.6; Wellspring and Open Hand 0.5; Challenge, Reach, Surge, Circle and Raising 0.4; Pathfinding 0. How they add up is in [economy](economy.md#one-measure-of-standing).

## How am I doing?

Every teacher answers "How am I doing?" from the ranks you have completed *with that teacher*, in their own words, in bands with uneven steps. Then they add, if it applies, that you need fresh materials, or that they have nothing more for now.

| Teacher | A new remark after this many ranks with them |
|---|---|
| Bram | 1, 3, 6, 10 |
| Kest | 2, 4, 9, 15 |
| Orla | 1, 5, 8, 14, 20 |
| Ena | 2, 3, 7, 12 |
| Tovin | 1, 4, 6, 11, 17 |
| Maud | 1, 3, 5, 10 |
| Hale | 2, 4, 7, 12 |
| Wick | 1, 2, 4, 6 |
| Hesk | 1, 3, 6, 10 |
| Oda | 2, 3, 6, 9, 14 |
| Brunna | 1, 2, 4, 5 |
| Grell | 1, 3, 4, 8 |
| Seren | 2, 5, 7, 12 |

The ledger shows *Fresh materials, Begun, Well along, Last lesson, Spent* (and *Mastered* for Fitness) for the set in use, never counts.

## Concealed ways

| Way | Where | Needs | Notes |
|---|---|---|---|
| **The Wend reed gap** | tile 14_10, north of Tollboard Bridge, about (928, 700) to (958, 700) | Pathfinding 1 | a second crossing of the Wend into Gloamholt |
| **The low-tide path** | tile 1_9, from the Netting shore out to the tower-stub islet | Pathfinding 2 | leads to Ommet |
| **The rocks in the lagoon** | tile 7_31, from the south shore to Seren’s islet | [moonlight](#the-way-over-the-lagoon) | Pathfinding does not open it |

Inside a way, water and shore don't stop someone who may use it; walls and the region's edge still do. The server decides per traveller; others see them walk across the water. Creatures never enter a way, even chasing. Every way can always be walked back toward its shore end, so nobody is ever stranded on an islet (if you lose the skill by unpicking at Ommet, the font calls you home).

## Raising

A fall's depth is the blow that felled you (bigger from behind, smaller when guarded), plus 4 for every minute you lie, at most 60. One Healer reaches 14 + 4 × Raising + 0.5 × Mending. Two or more Healers pressing the same fallen traveller within 0.6 s add 60% of each other's reach beyond the strongest. A raise costs 32 Spirit plus 0.5 per point of depth beyond 14. A raised traveller loses nothing.

| Felled by | Depth at first | One fresh Healer (14) | Hesk 2 (22) | Hesk 4 + Mending 2 (31) | Two fresh Healers (22) |
|---|---:|---|---|---|---|
| holt hound | about 12 | yes, for the first half minute | yes, for about 2½ minutes | yes, for nearly 5 minutes | yes, for about 2½ minutes |
| bristleback | about 16 | no | yes, for about 1½ minutes | yes, for nearly 4 minutes | yes, for about 1½ minutes |
| mossback | about 30 | no | no | yes, if quick | no |
| elder mossback | about 60 | no | no | no | no |

The fallen see "A healer near could still reach you." or "No one near could reach you now." (any equipped Healer within 24 m, alone or together). A Healer who can't reach sees "Too deep for your hands. Advise them to return."; one who could with another's help sees "Nearly. Another healer's hand would reach them."

## Untraining (Ommet)

Ask "Take my lessons out". He warns that some practice slops away forever, more each time, and that the materials go too. Choose "Open me up, and lose what spills" or "I’ll keep my head shut". All lesson experience returns as saved experience, less 30% the first time, 40% the second, 50% the third and 60% from then on; 15 glints each time. Teachers stay known, path and gear stay, departure debt stays. Creatures go on judging you by the standing you had before. Then the font calls you home.

## The coal and the lighthouse (0.62)

**How a Traveller becomes a Healer.** [Decided by the creator](decisions.md#24-december--earth-sun-and-moon) and [built like this](decisions.md#062--the-lighthouse-and-the-small-needs). All the words are in [ember.json](../game/data/ember.json) and [needs.json](../game/data/needs.json).

1. **Ask Sella about the Healer.** She puts a black, cold coal in your hand.
2. **Help five people in Pebblewick.** Eight of fourteen are missing something each day of the world. The coal gets warmer each time. The log says how it feels, the bottom of the satchel says what it is, and Sella has a line for every step. Nothing says how many.
   - Each of them lets slip one odd thing about the lighthouse, and another the next time.
   - **Tovin** can be the last. Once you have helped four times in all, Orris can give you a cup for him, on any day. He sits down. It is the only time anybody sees that.
3. **Take the coal to the lighthouse, by day.** One of you walks the brass ring round the glass and keeps the gleam in front of them. The other stands in the hall with the coal in the light, and walks with it along the brass line. Somebody at the glass doesn’t have to be a Traveller, or a friend.
4. **Go back to Sella** and pledge.

| | |
| --- | --- |
| Lighting it with a friend | 62 s in the light |
| Alone, with Cobb on the rope | 100 s |
| If either strays | it cools, from all but lit to dull in 30 s. The coal itself stays awake. |
| Under a cloud, or rain | nothing moves and nothing is lost |
| What you hear | the hum of healing, a little lower and barely there, while something is being lit. Cobb: "I don’t go in there. It hums." |
| Hours | 7.0 to 19.5, about 52 of every 100 minutes |
| Clouds | on a fair day the glass is covered about a quarter of the time, for a minute and a half at the most. Over the years the Sun reaches it two daylight hours in three. |
| A cold coal | is refused, by the light and by Cobb. Knowing the secret isn’t enough, but nothing else is locked. |
| Without any coal | anybody can walk the ring and see what the glass does |

**Cobb keeps the lighthouse,** an old man who carried wood up it for forty years and doesn’t trust the new light, because it’s too easy. He knows that people do something with the warm spot on his floor. He doesn’t ask. "Very cheerful people" put the light in, for nothing, and wouldn’t even take tea. That is all anybody hears of the followers of the Sun.
- His firewood is stacked on both sides of the door, behind the tower and in the store. The basket the old fire burned in is up in the works. The cap is black inside, the top rooms are sooty, and the stairs are worn in the middle.

**From outside,** the glass flares when a coal is lit. Everyone within 600 m can see it.

**When a Healer departs, their ember goes dark** ([decided by the creator](decisions.md#24-december--earth-sun-and-moon)). Being raised doesn’t put it out. Until it burns again it mends nobody, themselves included, raises nobody, and doesn’t set the tide. It shows in their hand as a black coal.
- *Another Healer* lights it from theirs, anywhere and at any hour, by pressing close as in mending, for 1.6 s. Theirs must be out, lit and in their hand.
- *The lighthouse* does it too, at any hour: stand on the pale round in the hall for 4 s. The light comes to you. Nobody has to turn anything.
- Sella says it without saying it: "Ask about for the warmest floor in town."
- Nobody’s ember was dark when 0.62 came. It begins with their next departing.

![Lit again, in the middle of the night](art/lighthouse/lit-again-at-night.jpg)

**Solo testing.** Everything here is on the development panel (**Shift+F12**). **A helper here**, pressed on the brass ring, leaves somebody at the glass, and it holds the glass as long as the gleam stays near them. **An hour on** skips an hour. **Seasons and weather…** holds a clear sky.

**Somebody from before 0.62.** Healers keep everything and hold an ember. A Traveller the spring had answered gets a coal from Sella that is awake already. A Traveller with Pip’s unbound stone has an ember, and only has to go to Sella.

### A playtest route

About 25 minutes, solo. Copy `clearing-v1.json` first, as [the status](project-status.md#062--the-lighthouse-small-needs-and-the-ember--24-december) says.

| | |
| --- | --- |
| ![The coal in the light](art/lighthouse/lighting-below.jpg) | ![At the glass](art/lighthouse/lighting-above.jpg) |
| ![From the pier, as a coal is lit](art/lighthouse/lit-from-the-pier.jpg) | ![A coal, nearly there, and an ember by night and by day](art/lighthouse/ember.jpg) |

1. Press **Sail in again** on the development panel (**Shift+F12**) for a new traveller, or play on with a Traveller you have. Ask Sella about the Healer.
2. Listen, ask about, and help five people. Look at the bottom of the satchel (**I**) now and then. After the fourth, ask Orris about Tovin.
3. When the coal is awake, ask Sella what it wants. Walk to the lighthouse. **An hour on** helps if it is night.
4. Talk to Cobb, ask him to hold the glass, and stand in the light. Walk with it.
5. Then the other job: climb to the gallery and walk round the brass ring with the gleam.
6. Go back to Sella and pledge. Heal somebody.
7. Find something that is too strong for you, fall, and return to the font. Look at your hand. Ask Sella, and get it lit again.

**To judge.** Would you have worked out where the coal had to go, and when? Was a minute and a half in the light too long? Is it clear up on the ring what to do? Does Cobb say too much? Is a dark ember a fair price for departing, or only a nuisance?

## Mab, and a Fighter's ember (0.80)

**A Fighter may carry an ember, and stays a Fighter.** They ask Sella ("Could I carry an ember, too?"), wake the coal by helping people, and light it in the lighthouse, as a Traveller does. Then it is theirs, with a Spirit bar. There is no pledge. A Traveller who had begun with Sella and becomes a Fighter keeps the coal, or the ember. All words are in ember.json (`sella`) and teachers.json (`halfway`).

**How bright it burns goes by what somebody has learned:** the part of it that is healing. Up to three in ten it is next to nothing, at half a quarter at most, and full from nineteen in twenty (`turning` in teachers.json, `from` and `to`). Until 2 January 2027 it was that part to the power of 0.8, and a Fighter could have 57% for Mab's lessons alone. Mab's two lessons count half and half. Endurance, Fitness and what belongs to nobody's path count for neither. What somebody once chose counts for six ranks. An ember that isn't full is amber and small, and everybody can see it.

| Somebody with | Burns at |
| --- | ---: |
| a Fighter: 200 ranks of fighting, 80 of Tending | 2% |
| a Fighter: only Mab's lessons, 80 or 300 of them | 16%, 21% |
| a Fighter: as much healing as fighting, 100 of each | 20% |
| a Fighter: two thirds of it healing | 55% |
| a Fighter: nine tenths of it healing | 96% |
| a Healer: a quarter of it fighting, 150 and 50 | 79% |
| a Healer: as much fighting as healing | 26% |
| a Healer: 300 of healing, 100 of Keeping watch | 97% |
| a Healer: only healing | 100% |
| a Fighter: no healing and nothing of Mab's | nothing. It mends nobody |

![Dark, 18, 30, 46 and 100%, by a full moon](art/lighthouse/embers-dim.jpg)

**What a dim one does.** It mends as much slower as it is dimmer, for as much Spirit each second, so each Health costs that much more. It mends anybody, somebody with an ember of their own too. From a third of full brightness it raises, and deeper than a light fall only as far as somebody is a healer. Below that it also lights nobody else's, keeps nothing off in the Blackspruce, and no fallen farmer waits for it. If a Fighter goes to ground it goes dark like a Healer's, and is lit again in the same ways.

**A Fighter's Spirit comes back as slowly as everybody's untrained,** 0.8 a second, unless they become a healer: it hurries by how much of what they know is healing, without Mab's lessons. [The creator's choice](decisions.md#25-december--mab-and-a-fighters-ember). Their own wounds cost them 1.5 Spirit for each Health at full brightness, where a Healer pays 0.8, and close at 1.6 a second and not 4 (`ember` in teachers.json, `own` and `own_spends`). A full pool closes 20 to 25 Health on somebody else and takes two minutes to fill.

### Three embers, or two Fighters and a Healer

**The rule:** nobody in between ever does better than a real Fighter or a real Healer in the same place. *Measured on 2 January 2027 with [embers.gd](../game/tests/embers.gd), bots, everybody with as many ranks. Learned in an hour by each, eight dens in a row, six tries. ± is one standard error. Three Fighters at 300 are from 25 December; nothing changed for them.*

| Who | 60 ranks, two holt hounds | 150, three holt hounds | 300, two black bristlebacks |
| --- | ---: | ---: | ---: |
| Two Fighters and a Healer | **12,800** ±410 | **14,800** ±470 | **17,700** ±180 |
| Three Fighters | 1,800 ±230 | 2,700 ±350 | 4,800 ±180 |
| Two, and a Healer with three in ten in fighting | 6,800 ±1,900 | 9,200 ±2,200 | 11,700 ±2,500 |
| Two, and a Healer half and half | 3,200 ±220 | 3,400 ±320 | |
| Two, and a Fighter half and half | 2,000 ±320 | 3,500 ±350 | 5,900 ±720 |
| Two, and a Fighter with seven in ten in healing | 2,500 ±280 | 5,300 ±780 | |
| Two, and one with Mab's Tending (35%) | 1,700 ±240 | 2,900 ±300 | |
| Three Fighters with three in ten in healing | 1,700 ±240 | 1,700 ±160 | |
| Three Fighters half and half | 1,600 ±90 | 1,600 ±90 | |
| Three Fighters with seven in ten in healing | 1,100 ±50 | 1,300 ±90 | 2,400 ±210 |
| Three Healers with three in ten in fighting | 200 ±60 | 300 ±40 | 300 ±80 |
| Three Healers half and half | 500 ±40 | 600 ±50 | |
| Three Fighters with nothing but Mab's lessons | 2,500 ±220 | 3,100 ±420 | |
| Two, and a Healer with three in ten of Keeping watch | 12,000 ±530 | 13,700 ±850 | |
| Three Healers with three in ten of Keeping watch | 1,200 ±200 | 1,400 ±160 | 1,400 ±280 |

- **One Healer makes the group.** An ember in a Fighter's hand is worth nothing that can be measured until most of what they know is healing, and by then they are missed in front.
- **Whichever people they are born to** it held as well under the older rule, which was kinder to embers. [Three Knotts came nearest](peoples.md#three-embers-or-two-fighters-and-a-healer). It hasn't been measured again.

### With a friend's lucid

*The creator, 2 January 2027: "we also need to consider a healer with a fighter, lucid, and vice versa. I feel like that's going to be the most common solo style. Much more so then being purely solo."*

Measured with [pairs.gd](../game/tests/pairs.gd): a real lucid in the real world, and a bot only for whoever plays. Learned in an hour by whoever plays, on the best hunt of four or five for their ranks. 25 seconds' walk between two dens, three minutes lost whenever one of them falls and isn't raised. Ten dens each, and 30 to 50 where it was close (*).

| Who plays, and whose lucid | 60 ranks | 150 | 300 |
| --- | ---: | ---: | ---: |
| **A Fighter, and a Healer's** | 8,700 | **14,300*** | **8,800** |
| **A Healer, and a Fighter's** | **9,400*** | 8,200 | 8,100 |
| A Fighter, and a Fighter's | 1,900 | 4,600 | 3,300 |
| A Healer, and a Healer's | 5,300 | 200 | 0 |
| A Fighter with three in ten in healing, and a Healer's | 5,700 | 9,500* | 3,300 |
| A Fighter half and half, and a Healer's | 4,100 | 7,400 | 1,600 |
| A Fighter with seven in ten in healing, and a Fighter's | 5,900 | 7,100 | 2,500 |
| A Healer with three in ten in fighting, and a Fighter's | 8,200* | 6,900 | 2,600 |
| A Healer half and half, and a Fighter's | 5,200 | 6,400 | |

- **Bring what you aren't.** A friend of the other side is worth two to five times one of your own, and to a Healer from 150 ranks on everything. Learning the other side yourself makes every such pair worse.
- **The two are worth about the same.** At 150 a Fighter finds one better hunt, five broodlings at once. A Healer learns from what they mend, and a lucid who fights leaves too little of those. On sows, on a warrior and on black bristlebacks the Healer is ahead.
- **On what bites back it is plainest.** One holt hound at 60 ranks: a Healer with a Fighter's lucid 6,200 an hour, one with three in ten in fighting 2,900.
- **A friend in between comes as one or the other.** With an ember that can raise they come to heal and strike nobody. With less than that they come with a sword, and hit as somebody does who has learned only so much of it.

### Keeping watch, and a Healer alone

**For the creator.** Mab's Keeping watch costs a Healer nothing, and since 0.80 it has made them good alone. With three in ten of their ranks in it at 150, a Healer by themselves learns 13,400 an hour from broodlings, and a Fighter by themselves 16,000. One with as much from Orla and Kest learns 300 there, and falls to them more often than not. Nothing has been taken from Mab. In a group or with a lucid it does no harm, see above. But it is the one way left for a Healer to fight nearly like a Fighter. Whether that is what Mab is for, "half a Fighter's basics", or too much, is the creator's to say. If it is too much, `grasp` could weigh her lesson as well, for Healers who exist too.

## The way over the lagoon

*By the creator, 24 December: “There’s some faint rocks under the water creating a path to Pip, but only when there’s some moonlight. You can’t cross the water there during the day, and you can’t cross during a new moon.”* Until then two people had to stand on two flat stones together.

**Seren and Pip live on an islet in Moonpool Basin,** and there is one way to it. Rocks lie under the water, from the south shore straight north, and they are only there while the Moon shines on them. Nothing says so.

| | |
| --- | --- |
| ![The rocks under a full moon](art/moonlight/way-over.jpg) | ![The same place by day](art/moonlight/way-over-by-day.jpg) |
| ![Under a thin moon, just before it sets](art/moonlight/way-over-thin.jpg) | ![On the rocks, with the pool’s light on them](art/moonlight/on-the-way-lit.jpg) |
| ![No moon, but a light of their own](art/moonlight/led.jpg) | |

- **When.** On 20 of 28 nights. The whole night round the full moon, about 37 minutes of play. Around the half moon some 18, before the middle of the night while the moon grows and after it while it shrinks. At the thinnest crescent that counts, five. Never by day, and never for the eight nights round the new moon.
- **The same for everybody.** The server goes by the hour and the moon.
- **Unless somebody brings a moon.** On any other night [a light of their own](#a-light-of-their-own) shows the rocks as well, as far as it reaches. They come up out of the dark ahead and sink again behind. They carry whoever has it, and everybody who keeps close. Whoever falls behind stands before water, and so does everybody when it goes out half way. The way back stays open as always. The pool’s light does nothing to the water. *The creator, 25 December: “Yes, show the rocks.”*
- **Seren notices.** To somebody she knows who was led over on a night without a moon she says, once: “There’s no moon. You brought one? Well. Wipe your feet.”
- **Clouds** make the rocks hard to see. They still carry.
- **Nobody is ever stranded.** Wading back to the south shore works at any hour, by day as well.
- **Whoever falls out there** lies on the rocks as long as there are any, and a Healer who walks out can raise them. When the moon has set, or the light that led them is gone, the water brings them to the south shore, where anybody can get to them. It takes half a minute at most. A light of one’s own goes out when one falls, so on a night without a moon whoever carried it drifts in at once, unless a second light is near.
- **A small light** ([the wisp](technical-architecture.md#getting-up-as-a-light)) is shown nothing of the rocks, nor of anybody’s moonlight on the lagoon, and whether a light elsewhere is somebody’s own it isn’t told. It can go to ground from out there as from anywhere.
- **They stay faint,** also under a full moon, and never stand out of the water. Whoever walks on them stands in it up to the ankles.
- **No ice.** The lagoon didn’t freeze over in three winters that were worked out, so nobody walks round the secret in the cold months.
- **The two old stones** on the shore are gone since 0.68.1, at the creator’s word. The well between them went with 0.64.

**Who talks about it.** Ula remembers the stones, and drew the lagoon once by day and once by night. Ena knows that people used to go over there at night. Tarn showed Vey some rocks that weren’t there. Seren says it to whoever has come: “You came over the water. Everybody does. Hardly anybody looks down.”

## The pool on the hill

**The biggest secret in the game so far. No page a player reads may give it away:** not What’s new, not the guide, no hint, no tooltip, no line in the log that explains. The way in has been in the game all along. At night Pip says: “Oh, you should see it from inside the pool. Don’t get in the pool.”

**So get in the pool.** At night, with nothing burning in your hands, and stand still. The eggs wake at once. After six seconds the blue begins at your feet, and both rise together until it is over your head and a wide ring runs out over the water and the grass. Then you walk out with moonlight on you.

| | |
| --- | --- |
| ![Asleep](art/moonlight/before.jpg) | ![The blue is up to the chest](art/moonlight/during.jpg) |
| ![It is on them](art/moonlight/after.jpg) | ![Down the hill](art/moonlight/hill.jpg) |
| ![With somebody who carries a torch](art/moonlight/torch.jpg) | ![The same walk once the moon has set](art/moonlight/hill-dark.jpg) |

| What it takes | Exactly |
| --- | --- |
| Night | as soon as it is really dark, about half past eight, until about five in the morning. Pip says that line in the same hours |
| A moon | any night but those of the new moon, which are three and a half of twenty-eight. It needn’t have risen, but without it nobody new gets over the water |
| In the water | anywhere in it, up to the rim |
| Empty hands | no torch, no ember, not even a dark one. In the satchel they don’t matter |
| Standing still | 40 seconds. Shifting your feet only holds it up. Walking out lets it sink, twice as fast as it came |
| Nobody’s light close by | a torch or a burning ember within 9 m makes it sink as well. The lantern beside the pool doesn’t, nor does the same light on somebody else. So two can stand in it together |
| None of it left on you | once it has worn off, get in again, as often as you like |

**It answers when it can’t.** Whoever stands still in it on such a night with a torch or an ember in hand, or beside somebody else’s, sees the eggs come up part of the way after three seconds and shrink back, every seven seconds. No words. By day and at new moon nothing happens, and nothing beside the water. *After the creator’s first tries, on 24 December: they knew the secret, stood in the pool, and saw nothing at all. And then: “I do see the stones glow, but my character certainly doesn’t.” Until then the blue only began once the stones were as bright as they get.*

| | |
| --- | --- |
| ![Every five seconds, and the ring at the end](art/moonlight/climbing.jpg) | ![It would like to, and doesn’t dare](art/moonlight/try.jpg) |

**What it gives.** A light of your own for 2 minutes that takes no hand. It reaches 9 m, where a torch reaches 12.5, and everybody near sees by it. For the last 15 seconds it sinks back down. Every step leaves a ring in the grass, as on water. It costs nothing.
- **The log says one thing:** “It’s cold, and it isn’t yours.”
- **Pip says one thing,** if you talk that same night, and once in a life: “I said don’t. … Well. It likes you. It doesn’t like everybody. It didn’t like the goose.”
- **Signing out** stops the clock. By the next day it’s gone.
- **By day** nothing of it shows, and nothing is left of it.

**Two small changes round it.** The grass used to grow through the pool, so that it could hardly be seen. Now it lies open, with a rim of stones, and whoever wades in stands in it up to their knees. And Pip used to wander about in it, which made the warning odd. Now they walk round it.

**Is this place lit by moonlight?** One question, `moonlit` in world.gd and coast.gd, for whatever is only ever to show in it. Nothing asks yet.

### The house on the hill

*The creator, 25 December, about Pip: “cast out by those who were already cast out. Maybe he has a small cabin near his moon pool”, built as they build theirs.* So there is one, ten metres north-west of the pool, a little below the crown and before the two spruces. Who they are is in the lore session’s notes and named nowhere here. Whoever finds them one day has seen such a house before.

| | |
| --- | --- |
| ![From the pool](art/moonlight/cabin-day.jpg) | ![Closer](art/moonlight/cabin-near.jpg) |
| ![The front, with a camera nobody has in play](art/moonlight/cabin-door.jpg) | ![The boat, likewise](art/moonlight/cabin-canoe.jpg) |
| ![At night](art/moonlight/cabin-night.jpg) | ![In snow](art/moonlight/cabin-snow.jpg) |
| ![From further off, as one plays](art/moonlight/cabin-play-zoom.jpg) | |

- **How they build.** Whole round logs with moss in the gaps, the ends crossed at the corners. A turf roof down to a traveller’s shoulders, with the hill’s own grass and flowers on it, and a white edge of birch bark under the turf. One low door and one window, to the south and never to the sunrise. *The creator: doors face “toward the south or east so players could see them”.*
- **What is missing.** Over the door is a pale place with two nail holes and a little rust, where a board has been. *The creator: “should be able to see that.”* Where he comes from there is one over every door. Who took his down is open, so nobody says anything about it.
- **A canoe,** of bark over ribs, lies upside down on two arms by the eaves, long dry. Nobody in Pebblewick builds such a thing. The paddle leans by the door.
- **Smoke** for an hour or two round noon and at no other time. No light in the window, ever.
- **Nobody can go in.** From the south one sees Pip and the pool first, and the house some five metres later.

**Two questions, for whoever has been in the pool.** To anybody else Pip doesn’t offer them.

| Asked | Pip says |
| --- | --- |
| “What an odd little house.” | “It’s the only way I know to build one.” |
| “Is that a boat?” | “It got me here. It was very good about it.” |

**A playtest route,** solo, about three minutes.

1. Open the development panel (**Shift+F12**), **Go to a place…**, Moonpool Basin. Press **An hour on** until it is night, walk over the water and up the hill. If the log says “New moon”, press **Next moon** until it says “Full moon”.
2. What do you see first, and when do you see the house? Walk round it, and try to walk into it and over the boat.
3. Stand still in the pool until it’s on you, without a torch. Then talk to Pip and ask both questions.
4. Press **An hour on** until noon and look at the pipe. Then once more until the evening.
5. Press **V** for the other two views.

*To judge:* would you know this house again at the other end of the world? Does it take anything away from the pool? Is the pale place over the door plain enough, or too plain? Does it run as smoothly there as before?

### Pip’s lesson

**Pip teaches whoever has been in the pool.** Before that Pip doesn’t let on, not even to a changed client: whatever it asks, it gets the same silence as for nonsense. The lesson is called **Moonlight** for now. That word is in one place, `titles` in [teachers.json](../game/data/teachers.json). The saves keep their own word for it, so it can be changed at any time.

- **For anybody,** Fighters, Healers and Travellers alike. Pip’s book holds four lessons at a time.
- **What each rank does, up to nine:** the pool’s light lasts 20 seconds longer, from 2 minutes to 5. It reaches no farther and looks no different.
- **With the tenth** they have [a light of their own](#a-light-of-their-own). The pool’s stays at 5 minutes.
- **Nobody hints that there might be more.** Not Pip, not the ledger. *The creator: “The first who train this may think that’s all it does, until they get the 10th rank and unlock the spell?”*
- **Where it stands,** for the day when trainers pull: 0.3 Earth, 0.3 Sun, 0.4 Moon. That is `place` in [moonlight.json](../game/data/moonlight.json), and nothing reads it yet.
- **Standing.** A rank counts 0.3 towards what creatures still have to teach, like Renewal. With nothing at all somebody could learn it for ever from the easiest creatures.
- **What Pip says** to “How am I doing?” changes at 1, 3, 6 and 9 ranks, and afterwards at 10, 17 and 30.

### A light of their own

**With the tenth lesson it is simply there:** on the sixth place of the bar, on the Abilities page, and with a Spirit bar for whoever had none. No line says so. Whoever hasn’t got it finds nothing of it anywhere, and that sixth place looks like any other empty one.

| | |
| --- | --- |
| ![Lit, with a sword in hand](art/moonlight/own.jpg) | ![The same place after it has gone out](art/moonlight/own-out.jpg) |
| ![In the yard in town](art/moonlight/own-town.jpg) | ![Mending and giving in moonlight, close by and at play zoom](art/moonlight/both.jpg) |

- **A key lights it, and the same key puts it out.** It isn’t aimed and takes no hand. Sword and torch, ember or bow stay where they are.
- **What it is like:** the pool’s light, on them, for others too. 8 m with ten lessons, 14 at the very most.
- **What it takes:** half a point of Spirit a second, and none comes back meanwhile. It sinks over the last 15 seconds and goes out with the last of it.
- **Then they are cold.** For ten minutes Spirit comes back at a fifth of a point a second, whatever they have learned, and the bar is pale. Lighting it again begins the ten minutes again. It never adds up. The cold is kept when they sign out and passes only while they are in the world. Falling and going home by the font don’t warm anybody.
- **So a Healer pays most for it,** because the cold holds back the Spirit they mend with.
- **What nobody says:** on a night without a moon it leads over [the lagoon](#the-way-over-the-lagoon), them and their friends.
- **When.** By night, and at any hour under the ground or a roof. Not while the pool’s is still on them. The day puts it out, and so do falling, signing out and having the lesson unpicked.
- **What the log says:** “Cold. It goes all the way in.”, to whoever was warm. Else “It’s too light for that.”, “It’s still on you.”, “There isn’t enough Spirit in you for that.” and, in the morning, “The day has it.”
- **More ranks** make it reach farther and take less, each time a little less than the time before.
- **Mending in moonlight** shows both: gold about them and at their edges, blue on them and on the ground. Whoever [gives of their own Health](economy.md#giving-of-yourself) is red and blue, and the colour still goes out of their face. Their own light goes out with the last of their Spirit, though, so red and blue only come together in the pool’s light.
- **In town** four people remark on it, once each: Nib, Kest, Orris and Hale. Never on the pool’s.

| How much of a night they have light for | |
| --- | --- |
| A Fighter with ten lessons | 30 to 34 % |
| A Fighter with forty | 32 to 36 % |
| A Fighter with three hundred | 38 to 43 % |
| A Healer of 150 ranks, ten of them Pip’s | 35 to 38 % |
| A Healer of 1,000 ranks | 53 to 71 % |

The lower number is for lighting it only with all their Spirit, the higher for lighting it again as soon as a third is back. No Fighter gets much beyond that, because nothing they learn gives them more Spirit. Only a Healer with hundreds of ranks of Tovin’s and Oda’s has light for most of a night, and has none left to mend with.

**The cold is felt** since 0.68 too, when Spirit began to come back at 0.8 a second and no longer at 4. Without it a Fighter with ten lessons would have light for 64 % of a night, and a Healer with ten of Ena’s for 90 %. A Fighter waits 500 seconds for all of their Spirit instead of 125, that Healer 500 instead of 20.

**Every number and word** is in [moonlight.json](../game/data/moonlight.json), and what a rank brings in [teachers.json](../game/data/teachers.json) under `Moonlight`.

### A playtest route for both

Solo, about five minutes.

1. Open the development panel (**Shift+F12**), press **Go to a place…** and choose Moonpool Basin. Walk north to the water. By day there is nothing there.
2. Press **An hour on** until it is night. If the log says “New moon” or a crescent, press **Next moon** until it says “Full moon”. Look at the water, and walk over.
3. Follow the lanterns up the hill to Pip. Put your torch out (**F**) or your ember away, step into the pool and stand still for forty seconds. Then try it with a torch in your hand.
4. Walk down the hill and back over the water. Light a torch on the way, put it out again, and compare. When the light has gone, get in once more.
5. Talk to Pip. Then press **An hour on** until morning and wade home.

**For the light of their own,** which takes ten lessons to earn: **The hill's light**, on the development panel, lends it to you until you press it again or quit. Solo only, and nothing of it is saved.

1. Look at the bar, then press **The hill's light** and look again.
2. By night, get in the pool and talk to Pip. Is the lesson on offer? Leave the light alone while the pool’s is still on you.
3. By night, press **6**. Walk about with a sword in hand. Press **6** again and watch the Spirit bar.
4. Light it and keep it until it goes out. Then try at once to light it again.
5. Walk through town with it: the tavern, the yard, the lane.
6. Press **Next moon** until the log says “New moon”, go to the lagoon’s south shore by night, and look at the water. Then press **6** and walk over. Watch what is behind you as well. Talk to Seren, twice if you haven’t met. Put it out and walk home. If you like, fall on the rocks (**Fall down**), get up (**Space**), and see where your body is after half a minute.

**For gold, red and blue together,** as a Healer: get the pool’s light, walk out, take the ember in hand and press **A hurt helper**. A helper stands there badly hurt, and your Spirit is out. Press into them, let go, and press again: red and blue. Rest for a quarter of a minute and press once more: gold and blue, for a second or two.

**To judge.** Did you find the rocks by yourself, or would you have given up? Are they too plain, or too faint? In the pool, did something begin before you would have stepped out? Are forty seconds too long, are two minutes of light too short? Is their own light worth the cold? Would you take it for a torch, an ember or the font, from far off? Does it stutter?

**Solo testing.** **A helper here**, on the development panel (**Shift+F12**) in solo play, leaves a helper standing where you are; again beside them sends them away. They can stand at the lighthouse’s glass and count as company for Oda. It never works online.

## Borrowing from next door

Since 0.95. *The idea, the ring of lenders, the prices and the healer's gift are the creator's ("like it! ship it!", 28 December). So is when: "i think this loan should only become available after like 500 total ranks, and then require a quest to unlock before those trainers will teach you". Who teaches it and the words are proposals.* Every number and word is in [loans.json](../game/data/loans.json).

| | A Fighter, from the Sun | A healer, from the Moon |
| --- | --- | --- |
| On the bar | Kindle | Flourish |
| Taught by | **Ena**, by the spring | **Seren**, on the islet. So whoever learns it has walked on moonlight already |
| For 15 seconds | every blow does half as much again | whoever they touch goes on mending at that healer's speed, without Spirit |
| For 120 seconds after | Balance comes back a quarter slower | the cold that follows moonlight, with 0.2 Spirit a second |

- **When:** at 500 ranks over every skill together, counted as at [the toll](../game/data/gates.json). Below that neither of them says a word about it, whatever a client asks.
- **Then a quest.** [A healer's](#what-a-healer-does-first) is in since 0.96 and [a Fighter's](#what-a-fighter-does-first) since 0.97. Whoever has the ranks and not the quest hears "Not yet. It's waiting for something." from Seren, and from Ena what she likes to be brought. `quest` in [loans.json](../game/data/loans.json), one for each, can shut either again. The question is asked in one place, `may_learn` in [loan.gd](../game/loan.gd): the quest has to put `earned kindle` or `earned flourish` among their visits.
- **Half of it, and half the debt,** for every Traveller, and for a Fighter or healer with less than two thirds of what they know of fighting and healing on their own side ([training.gd](../game/training.gd) `leaning`).
- **It is learned once and is no lesson.** It takes no place in the ledger and pulls towards nobody.
- **At the wrong door** a healer hears from Ena that they live there already, and a Fighter from Seren that they smell of noon. Once a session.
- **A Traveller** gets nothing from Seren: without an ember they can mend nobody. She says so before anything else: "You've nothing to put it in. Come back with a coal that's lit."
- **A touch is enough,** even when the healer has no Spirit left. Two healers' never add up, and the quicker counts. It raises nobody.
- **Against the Grafted** Kindle adds nothing near an ember, where a blow counts double already. The cold hides nobody from them.
- **Nobody says** what it's called when somebody owes all three. The Earth's door isn't in the game yet.
- **To try it alone:** **Borrowing**, on the development panel (**Shift+F12**). Once for a Fighter of 500 ranks, again for a healer with three friends who are hurt, and again for yourself. Nothing is saved in between.

### What a healer does first

Since 0.96. *The creator, 28 December: three short walks, "as long as it's clear where the healer needs to bring it". Words, places and the rules below are proposals.*

![One of the three by full moon, on the left, and without a moon, on the right](art/borrowing/lost-lights.jpg)

*In the upper right picture a tree hides the light itself.*

Everything the Moon lends is back by morning. Nearly everything. Three have got nearly home and don't know it, and Seren wants them brought to the water.

| It waits | It wants | On foot | Who notices, once for each healer |
| --- | --- | ---: | --- |
| outside the fort's east gate | the river, by the timber mill | 831 m | Brin steps aside. **Oswin:** "Thirty-nine." |
| at the broken shrine in Cedarhearth | the river, by Brannoch's camp | 1,088 m | **Brannoch:** "Sit down. It's still warm." |
| at the mouth of the hive, on the North Farms | the lagoon, where Seren is | 1,253 m | **Seren** counts, over the water |

- **Ask Seren,** at 500 ranks and with an ember. She names every place and its water, as often as somebody asks.
- **At night, with nothing lit,** stand still near it for a second or two. It comes, and the log names the water once more.
- **It goes ahead while you go the right way,** and when you stand still. When you go wrong it falls in behind you.
- **A torch or an ember hides it.** Put it out, and it is there again. Mending is allowed.
- **It can't be lost.** Falling, signing out and the morning send it back to where it waited. What is done is done.
- **Animals leave alone whoever it goes with,** within 60 metres of its way, unless they have hurt one. Not their friends. The Grafted make way for nobody.
- **Everybody near sees it,** and several healers can each have one.
- **After the third** Seren teaches [what she has to teach](#borrowing-from-next-door).
- **Nobody says whose they were.**

**Mac route, five minutes, solo.**
1. Quit Godot, get the version, open the project once, let the import finish and quit. Then start the game and play alone.
2. Press **Shift+F12** and **The errands.** You are a healer of 500 ranks outside the fort's east gate, at half past ten under a full moon, with nothing lit. A small light hangs close by.
3. Stand still for about two seconds. It comes, and the log says which water it wants.
4. Go after it, in by the gate and west through the fort. Try going wrong on purpose. Press **F** for a torch, and **F** again.
5. At the river it goes into the water, and out.
6. **The errands** again is the broken shrine, and a third time the hive. Then come [the Fighter's](#what-a-fighter-does-first) four, and the eighth time you are yourself again, where and when you were. Nothing is saved in between.
7. Whoever really has a healer of 500 ranks can go and ask Seren.

*To judge:* was it clear where to go, without any arrow? Is it a joy to be led like that, or a nuisance? Did you notice what the animals do?

### What a Fighter does first

Since 0.97. *All of it is a proposal, and so are the words.*

![Her fire on a torch and an ordinary one, and the kneeling company with the torch in the gap by day, and its fire burning by night](art/borrowing/suns-fire.jpg)

*Above: her fire on the left, an ordinary torch on the right. Below: in the gap, by day. The fire burning, by night.*

**Ena,** asked "Is that all I've got in me?": "You've got big. You've been living off the Earth since you could stand. She lends too, next door. But she likes to be brought something first."

**"Brought what?"** "Twelve of them sat on that bench once, on their way out past Fort Rostock. They said they'd keep a fire going. I can't feel it any more. Take them one. Follow the little suns on the stones. And not off my stove. It has to be hers."

1. **In the lighthouse,** by day and while the Sun is on the glass, step onto the pale round with a torch in your hand. After four seconds it goes out in the light and catches again. It's hers now. By night or under cloud Cobb says what he thinks of that. Nobody has to turn the glass.
2. **Carry it, alive,** to Fort Rostock, out by the east gate and along the stones. It is 6.4 km, about 17 minutes at a run. A torch lasts 36.
3. **The kneeling company** has room for one more. Stand in the gap for 20 seconds. Whoever goes away too soon begins those again, with the same flame.
4. **Then it burns for a quarter of an hour,** for everybody to see. After dark it is noticed.
5. **Back to Ena:** "You smell of smoke. No, don't tell me. Sit." And then she teaches [what she has to teach](#borrowing-from-next-door).

- **Her fire is pale gold and taller,** with more sparks, and lights a little more. The satchel says whose it is.
- **You are warned first:** "It's hers. Don't let it go out." That goes for F, the bow, emptying your hands and any weapon that leaves no hand for it. Only a second time within four seconds puts it out.
- **It goes out** when the torch is put away, when both hands are needed, or when it burns down. Then it begins again in the lighthouse. **F** lights the next from the last before that.
- **Rain does it no harm,** and the log says so once. Falling and signing out don't put it out either.
- **It can be lit from somebody else's.** Whoever Ena has sent holds a torch close to a friend's that burns so, for a second or two, and it counts for them. From the company's fire it can't be lit: that one has been given away.
- **Whoever has lit the fire has done it,** even if they fall on the way home.
- **An ordinary torch does nothing there.** "It won't take. It isn't hers."
- **The candle road leads there now.** It used to stop 400 metres short. Eight stones without candles go on from where it stopped, and on the last is the sun, over and over.
- **A Traveller** can do this too, and borrows half.

**Mac route, five minutes, solo.**
1. Quit Godot, get the version, open the project once, let the import finish and quit. Then start the game and play alone.
2. Press **Shift+F12** and **The errands four times,** waiting a moment each time. (The first three are the healer's.) You are a Fighter of 500 ranks in the lighthouse at noon, torch in hand. Step onto the pale round and wait.
3. **The errands:** noon, on the lane where the candles stop, with her fire on your torch. Follow the stones, about a minute, and stand in the gap until the fire has caught.
4. **The errands:** the same by night. Look about you once it burns.
5. **The errands:** you are with Ena, and have done it. Talk to her.
6. **The errands:** you are yourself again, where and when you were. Nothing is saved in between.

*To judge:* can you tell her fire from any other, by day too? Did the stones take you there without a doubt? Is it long enough in the gap to be frightening by night, or too long?
