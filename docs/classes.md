# Classes without a lock · the spec

*Started 24 December 2026, version 0.60.1. **Spoilers:** this page is for the creator and whoever builds it. Don't link it from anything players read.*

*It works out [the creator's direction](decisions.md#24-december--classes-without-a-lock) and rests on [Trainers that pull](lore.md#trainers-that-pull). **Nothing here is built.** Building starts part by part, when the creator has said yes to one.*

| Part | What it settles | State |
| --- | --- | --- |
| [A. The peoples](#a-the-peoples) | What it means to be born a Knott or a Halfling | **Accepted by the creator, 24 December.** To be built after Spirit |
| [B. Spirit](#b-spirit) | The Sun's way and the Moon's way, and what a new healer does all evening | **Accepted by the creator, 24 December.** **On `main`** |
| [C. Trainers](#c-trainers) | Who teaches what, and how hard they pull | **Moth, Posy and Osric accepted by the creator, 24 December.** The rest drafted, two new skills measured |
| [D. When they open](#d-when-they-open) | Doors along the way | **The first build,** Mab and a Fighter's ember, **is on `main`** since 0.80. The doors are drafted |
| [E. Abilities on the number keys](#e-abilities-on-the-number-keys) | One, two or none. More for scholars | **More than two for scholars decided by the creator, 28 December.** For the rest drafted: mostly none |
| [F. First steps to the Moon](#f-first-steps-to-the-moon) | The pool, moonlight, sitting still | **The pool, the way to it and ten lessons decided by the creator, 24 December.** **All of that is on `main`** since 0.69. The rest drafted |
| [G. Crafts](#g-crafts) | How many, how far and how long | **The creator's direction, 24 December.** Worked out, with one question open |
| [H. Who notices](#h-who-notices) | When the remarks come | **Cobb and Seren decided by the creator, 24 December.** Not built. The rest drafted |
| [What it takes to carry it](arms.md) | Which training weapons and armour ask for, and what a newcomer starts with. A page of its own, for the equipment session | Planned |

**All eight parts are written.** What comes next, in this order: Spirit *(on `main`)*, [Mab and a Fighter's coal](#the-first-build-mab-and-a-fighters-coal) *(on `main` since 0.80)*, the peoples *(accepted, [planned in steps](peoples.md))*, then [the pull](#the-pull-exactly), which is the big one and has [a plan of its own](pull.md), and the doors after it. Two small things need nobody to wait for them: [Cobb and Seren](#who), and one hour with [the forge that's there](#g-crafts).

**Open with the creator**
1. [Crafts:](#g-crafts) may the work go on by itself for a while after a good piece by hand? Otherwise a grind like RuneScape's means thousands of bars beaten one by one.
2. Fighters keep [only the plain lessons](#what-stays-in-pebblewick) in Pebblewick. Do the healers' later lessons move out as well?

**Settled on 25 December:** [a chart in the ledger](#the-chart-in-the-ledger) shows everybody where they lean, with the moon in the fog. **On the 24th:** the forge goes to Fort Rostock. Pip's pool is a secret, and in the game. Cobb and Seren may begin to notice.

Three words are used strictly here. **Decided** is the creator's. **Proposed** is mine, or another session's where it says so. For numbers, **measured** comes from fights in the game's own code, **calculated** from its formulas, and **guessed** means nobody has checked.

---

# A. The peoples

## In two minutes

**One rule.** Every people is born with a few ranks already, and lacks a few in other things. Everybody gets the same number: 40 ranks of gifts, 20 of shortfalls. The Human gets 20 spread evenly and lacks nothing.

**What a first evening feels like**

| | You notice | Health | Alone, beside a Human | Suits early |
| --- | --- | ---: | ---: | --- |
| **Human** | Nothing in particular. That's the point | 106 | 100% | Anything |
| **Halfling** | Hard to hit, slow to tire. Blows are light and often miss | 75 | 77% | Dodgers, throwers |
| **Dwarf** | Can keep swinging. Never gets out of the way | 128 | 115% | Holding a line |
| **Alder** | Upright and sure of aim, with Spirit to spare. Bruises | 78 | 82% | Bows, healing, scholars |
| **Knott** | Hits hard, takes a beating. Next to no Spirit | 139 | 119% | Hard hitters, holding a line |
| **Minou** | Quick, sure, gone again. Short of breath | 81 | 77% | Dodgers, bows, the Sun's way of healing |
| **Frosk** | A deep pond of Spirit that fills slowly. Light blows | 85 | 79% | Healing, scholars |

**It closes by itself,** because every later rank gives a little less. The strongest and the weakest people, fighting alone:

| Ranks trained | 0 | 50 | 100 | 300 | 1,000 |
| --- | ---: | ---: | ---: | ---: | ---: |
| The best, beside the worst | 1.55 times | 1.35 | 1.35 | 1.17 | 1.05, hardly more than the error of the measurement |

**By these numbers nobody's first evening is miserable.** Alone, all seven beat one mill rat (98 to 100%), and a bristleback 78 to 100% of the time. After two hours everybody has 29 to 33 ranks.

**What follows from it**
- Your people stays final once you step ashore, as it is today. The mirror only changes looks.
- Whoever arrived before this existed stays exactly as they are, and may sail in once more if they like.
- The seven aboard the Marigold tell a newcomer what they're good at, before anything is settled.

**Accepted by the creator on 24 December,** passed on by the lore session: "Yes, I agree with that scaling." Half as strong and hardly anybody would notice. Half as strong again and a Halfling loses to one vicious rat nearly every third time, and to a bristleback every second.

**[For whoever builds it](#for-whoever-builds-it)**

## The rule, exactly

*Accepted. The first version came from the lore session: the same small number of ranks for everybody, laid in different skills.*

1. **Born ranks work like trained ones,** and count on top of them. A Knott with no lessons in Endurance has the Health of somebody with 14.
2. **A shortfall is ranks below nothing.** A Halfling starts eight ranks of Endurance short, and is level with today's newcomer after eight lessons. The same formula simply runs on below zero.
3. **They never make a lesson dearer.** A Knott's first lesson in Force costs what everybody's costs. If it counted as the seventeenth, a people would be worst at learning what it's best at.
4. **Creatures don't see them.** How they judge you, and how sure your hand is against dangerous ones far from home, depends only on what you have trained. So nobody is judged for how they were born, and nobody outgrows the rats sooner.
5. **They don't move you.** They count neither as Earth nor as Sun nor as Moon. They open no trainer's door, no trainer can pull them out, and Ommet can't spoon them out either.

**Why a shortfall as well as a gift.** Gifts alone don't make a Halfling "very low" in anything. Everybody would start at least as strong as today, and one lucky blow in six isn't felt when most things near home fall in two or three. With shortfalls, Health runs from 75 to 139, and the Knott does a third more damage a blow than the Halfling. That is felt.

**In the lore it's the same sentence as everything else.** Everyone is born in debt, and the three didn't lend everybody the same. The Earth was generous to the Knott and careful with the Halfling. *Nobody in the game needs to say it.*

## The seven

*The gifts of the Halfling and the Spirit of Frosk and Knott are the creator's. The rest is proposed, out of what they say of themselves aboard the Marigold.*

| | Gifts | Shortfalls | Why |
| --- | --- | --- | --- |
| **Human** | 2 each in Endurance, Poise, Footwork, Aim, Dodge, Force, Spirit, Flow, Mending, Solace | none | "Nobody expects anything in particular of us, and that's the best part" |
| **Halfling** | Dodge 26, Poise 10, Footwork 4 | Endurance 8, Force 8, Aim 4 | *Creator.* "Small, quick and hard to keep out of a kitchen" |
| **Dwarf** | Poise 15, Footwork 15, Endurance 10 | Dodge 14, Spirit 6 | "We finish things. We can't sleep otherwise" |
| **Alder** | Aim 14, Spirit 14, Poise 7, Footwork 3, Mending 2 | Endurance 7, Solace 7, Force 6 | "Patient, until we aren't. We're not as tall as we stand" |
| **Knott** | Force 16, Endurance 14, Renewal 10 | Spirit 12, Dodge 5, Aim 3 | *Creator, for the Spirit and the strength.* "Large. We walk a long way and carry the ones who can't" |
| **Minou** | Dodge 14, Aim 10, Flow 10, Footwork 6 | Endurance 6, Poise 6, Force 4, Solace 4 | "Quiet, warm, and nobody's." On the docks the word means weak, "and we kept the claws" |
| **Frosk** | Spirit 24, Dodge 10, Renewal 6 | Solace 6, Force 5, Endurance 5, Flow 4 | *Creator, for the Spirit.* "We like the edge of things. Banks, dusk, the end of a pier" |

The numbers are in [peoples.json](../tools/peoples.json), so that both tools read the same ones.

**A newcomer's body,** measured in the game's code. *Today* is what everybody gets now.

| | Health | Balance | It returns, a second | Blows that count | Blows that count double | Bites that miss you | Spirit | It returns, a second |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| *Today* | 100 | 100 | 12.0 | 92% | 0 | 9% | 100 | 4.0 |
| Human | 106 | 104 | 12.2 | 93% | 2% | 11% | 107 | 4.2 |
| Halfling | 75 | 119 | 12.5 | 77% | 0 | 18% | 100 | 4.0 |
| Dwarf | 128 | 127 | 13.6 | 92% | 0 | 3% | 78 | 4.0 |
| Alder | 78 | 113 | 12.4 | 89% | 0 | 9% | 146 | 4.0 |
| Knott | 139 | 100 | 12.0 | 89% | 16% | 8% | 56 | 4.0 |
| Minou | 81 | 88 | 12.7 | 91% | 0 | 15% | 100 | 4.9 |
| Frosk | 85 | 100 | 12.0 | 86% | 0 | 13% | 177 | 3.6 |

*The last two columns are today's rules. Under [part B](#b-spirit) everybody starts with a return of 0.8 a second: a Frosk with about 0.4, a Minou with 1.7.*

**The Frosk and the Minou are the two ways of Spirit in small.** A Frosk is born with the Moon's: a lot, slow to fill. A Minou is born with the Sun's: not much, soon back. A cat lying in the sun needs no explaining.

## The first evening, measured

Sixty fights each, no training, standing and pressing, alone. *Won, and Health left on average.*

| | One mill rat | Two mill rats | A vicious rat | A bristleback | A Holt hound |
| --- | ---: | ---: | ---: | ---: | ---: |
| *Today* | 100%, 74% | 85%, 25% | 100%, 66% | 100%, 51% | 15% |
| Human | 100%, 74% | 82%, 28% | 100%, 71% | 100%, 64% | 23% |
| Halfling | 100%, 64% | 58%, 13% | 95%, 49% | 78%, 37% | 5% |
| Dwarf | 100%, 79% | 100%, 43% | 100%, 74% | 100%, 75% | 43% |
| Alder | 100%, 66% | 57%, 15% | 100%, 57% | 90%, 50% | 10% |
| Knott | 100%, 84% | 87%, 46% | 100%, 81% | 100%, 73% | 52% |
| Minou | 98%, 68% | 57%, 14% | 95%, 59% | 90%, 37% | 8% |
| Frosk | 100%, 68% | 47%, 14% | 92%, 56% | 90%, 42% | 3% |

So a small people learns on the first evening not to take on two at once, and a large one learns it a day later. That seems a fair difference and not a wall. These bots never step back. A person who does will manage better, and it helps the frail ones most.

**Ranks after the first two hours.** Same reckoning as [the projection](economy.md#ranks-over-years-of-play), but only with dens within 1,300 m of the font. That makes every number lower than there (31 instead of 55 for a Fighter alone), so compare within this table only.

| | Fighter alone | Healer alone | Fighter in a three | Healer in a three |
| --- | ---: | ---: | ---: | ---: |
| *Today* | 31 | 31 | 51 | 9 |
| Human | 32 | 32 | 52 | 9 |
| Halfling | 29 | 30 | 46 | 7 |
| Dwarf | 33 | 33 | 52 | 9 |
| Alder | 30 | 30 | 50 | 9 |
| Knott | 33 | 32 | 51 | 9 |
| Minou | 30 | 30 | 51 | 10 |
| Frosk | 30 | 29 | 47 | 9 |

**The healer alone is the one to look at,** since [that's how a healer's first evening goes](#everybody-begins-with-rats): they strike for themselves and mend themselves. *Measured again with the accepted Spirit rules, experience in an hour of hunting. Twelve dens each, so a fifth either way is chance.*

| | From the start | At 20 ranks | At 50 |
| --- | ---: | ---: | ---: |
| *A Fighter alone, today* | 2,500 | 3,700 | 4,000 |
| Human healer | 3,500 | 4,300 | 4,700 |
| Halfling | 2,700 | 4,300 | 4,300 |
| Dwarf | 3,300 | 4,500 | 5,400 |
| Alder | 3,800 | 5,500 | 5,800 |
| Knott | 3,700 | 4,300 | 4,500 |
| Minou | 5,700 | 5,900 | 5,900 |
| Frosk | 3,700 | 4,100 | 4,200 |

- **Healers of every people stay ahead of a Fighter,** as the creator wants it.
- **The Minou is the best at it,** because they're hard to hit *and* their Spirit comes back fast. If that turns out to be more than chance in play, take four ranks of their Flow away.
- **A Frosk's deep pond helps them less here** than one might think. Alone it's the return that counts. In company they're [among the best](#in-company).

*The last column of the table above is a healer who goes in a company from the very first evening. They learn a fifth of what the Fighters do, whoever they are, and [part B](#what-really-holds-a-new-healer-back) mends that. But nobody has to begin that way.*

## In company

Two Human Fighters and one of each people, 36 fights a row at the edge of what they can do. *How often everyone came home.* One time in twelve either way is chance.

| | As the healer, against four Holt hounds, 20 ranks each | As the healer, against three black bristlebacks, 60 ranks each | As the third Fighter, against the hounds |
| --- | ---: | ---: | ---: |
| *Today* | 53% | 61% | 42% |
| Human | 56% | 61% | 50% |
| Halfling | 47% | 56% | 47% |
| Dwarf | 58% | 56% | 53% |
| Alder | 72% | 61% | 47% |
| Knott | 53% | 58% | 58% |
| Minou | 50% | 56% | 47% |
| Frosk | 83% | 67% | 47% |

- **No people is a burden to a group.** The largest step down from today is within chance.
- **A Frosk or an Alder is plainly the better healer early,** and by 60 ranks hardly anybody could tell. As a Fighter in company, people matter least of all.
- **A Knott can heal.** Their Spirit runs dry first, so it's a stubborn choice, not a foolish one.
- **[Part B](#b-spirit) makes this gap smaller, not larger.** Against the hounds, 48 tries each, groups come home with a Halfling healer 58% of the time and with a Frosk 77%. Under today's rules the same bots give 58 and 88%.
- **Everybody learns the same.** A healer's part of what the Fighters learn is 56 to 66% in the first fight and 88 to 94% in the second, whatever their people.

## How the gap closes

Fighting alone, ranks spread evenly, beside a Human with the same training. Measured: at least 120 long fights a figure below 100 ranks, 48 at 100 and 300, 18 at 1,000. At 1,000 read 3% either way as nothing.

| Ranks trained | Halfling | Dwarf | Alder | Knott | Minou | Frosk |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | 77% | 115% | 82% | 119% | 77% | 79% |
| 20 | 80% | 118% | 84% | 124% | 81% | 80% |
| 50 | 88% | 113% | 90% | 116% | 86% | 86% |
| 100 | 86% | 109% | 86% | 113% | 86% | 86% |
| 300 | 96% | 104% | 94% | 109% | 94% | 93% |
| 1,000 | 99% | 103% | 99% | 103% | 98% | 99% |

Health, calculated:

| Ranks trained | Human | Halfling | Dwarf | Alder | Knott | Minou | Frosk |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | 106 | 75 | 128 | 78 | 139 | 81 | 85 |
| 50 | 129 | 101 | 150 | 104 | 159 | 107 | 110 |
| 300 | 219 | 201 | 232 | 203 | 239 | 204 | 206 |
| 1,000 | 351 | 344 | 357 | 345 | 360 | 345 | 346 |

**A Halfling Mauler works.** At 1,000 ranks of a striker's training, a Halfling measures 104% of somebody born with nothing, and a Knott 105%.

**The one thing that doesn't close: what you never train.** A Halfling who heals for a year and never touches Force or Aim still swings like a Halfling on the first day. I think that's right. It's also cheap to mend, since the first few lessons are the cheapest there are.

## Which people for which role, early

At least three for every area, and the Human for all of them.

| Area | Early, it comes easily to | And hard to |
| --- | --- | --- |
| Holding the line | Dwarf, Knott, Human | Minou, Alder |
| Hitting hard | Knott, Dwarf, Human | Halfling, Frosk |
| Dodging and flanking | Halfling, Minou, Human | Dwarf |
| Bows, darts, things thrown | Alder, Minou, Halfling | Knott |
| Healing | Frosk, Alder, Minou, Human | Knott |
| The Moon's things | Frosk, Alder, Human | Knott |

**Why a Halfling throws well.** [An arrow is aimed by hand](decisions.md#056--a-bow-to-try) and doesn't roll to miss, so a poor Aim only slows the draw, by a tenth. Every shot costs Balance, and a Halfling has plenty. *Calculated, not tried.* It should be measured once darts exist (part C).

## The strongest build a min-maxer would find

- **The best birth for a fighter is a Knott.** All the gifts help, and the largest shortfall is Spirit, which a fighter never uses. That's 32 useful ranks, against 20 for a Halfling and 6 for a Frosk.
- **What it's worth for good:** about 17 hours of the 260 that 1,000 ranks take. The Frosk gets 3. So choosing a people for its numbers saves at most 14 hours once in a year of play, about 5%. *Calculated.*
- **What stops it from mattering more:** born ranks are few, they sit at the steep beginning where everyone else catches up cheaply, and nothing multiplies them.
- **No way round it.** You can't change your people ashore, you can't sell them, forget them, or have them pulled into something else. An account may hold four travellers, so some will make one of each. That's fine.

## What follows from it

**Until now a people was only a look.** That was said on purpose in [0.60](decisions.md#060--plashs-mirror): "They change nothing a traveller can do." This replaces it for the people. Colours, hair and the choice between man and woman still change nothing.

**Can it be changed?**

| | Today | Proposed |
| --- | --- | --- |
| Aboard, before the gangway | As often as you like: put the cloak back on and speak to somebody else | The same |
| At Plash's mirror | Hair, colours and faces, never the people | The same |
| Ashore | No. "This is who you are, for good" | The same |
| The host's `sail NAME` | Puts somebody back aboard | The same, sparingly |

**Travellers who already exist** stay exactly as they are. They chose a face, not a fate, so it would be unfair to hand them a shortfall unasked. *Proposed:* they may ask Tarn at the pier for one more crossing, with everything they own and know, and come ashore as one of the born. Or they never ask. [How](peoples.md#5-one-more-crossing)

**Next to nothing has to be saved.** What a traveller is born with follows from the people already in their record. Only one mark is needed, that they were born at all.

**How a newcomer finds out, without a number.** Three things, in this order:

1. **They're told, before it's settled.** Every one of the seven already answers "What are your people like?" Each gets one more question. *Words settled with the lore session, not yet seen by the creator:*

| | "What are we good at?" |
| --- | --- |
| Wren, Human | "A bit of everything. Nobody's ever shouted, 'Quick, fetch a human!' But nobody's ever sent one back." |
| Tansy, Halfling | "Not being there when it lands. Don't ask us to knock anything down. And don't get hit. I mean that kindly." |
| Keth, Dwarf | "Standing. You'd be amazed how much of a fight is only standing there longer. We don't duck. It never comes up." |
| Ilen, Alder | "Seeing it first, and mending it after. We're not made for being hit. We remember every bruise, and who." |
| Oru, Knott | "Lifting. Being hit. Hitting it back. There was a fourth. It is not healing." |
| Rill, Frosk | "Holding a great deal, very still. It takes an age to fill. We're no use in a scuffle." |
| Sedge, Minou | "Short bursts. Then a lie-down. I don't miss. I also don't stay." |

2. **They feel it in the hold.** Five rats, and falling to them costs nothing. A Halfling's blow that lands and does nothing needs its own words, so that it doesn't read as a miss: "It hardly noticed."
3. **They could see it, if you like.** All three bars have the same length for everybody today, so a Knott's 139 Health looks exactly like a Halfling's 75. *Small experiment:* let a bar grow a little with what it holds. No number, and it would show training as well. It changes the interface for everybody, so it's a choice of its own.

## What it costs to build

**Small.** One table in the data files, about 20 lines where training is applied, the words above, and tests. The bars and everything else read the results already, so nothing new crosses the network, but the rules change, so client and server need a new version together. It touches `training.gd` and `wardrobe.gd`, and the second is in use on the ember's branch, so it waits for that to land.

**The smallest experiment,** once it's built: solo play, where **F7** steps through the bodies. Five minutes at the mill as a Knott, then as a Halfling, would tell you more than this page.

## For whoever builds it

*Start from `main` once the Spirit rules are in: the last points below depend on them.*

**The numbers** are in [peoples.json](../tools/peoples.json). In the game's own words Alder are `elf`, Knott `zo`, Minou `fen` and Frosk `thoom`. Somebody aboard who hasn't chosen yet, and the hooded figure of a game master, are born with nothing. For a cloaked one, look at who is `under` it.

**What a born rank does**
1. Add it to the *effective* ranks in `Training.apply` and `raise_depth`, after Fitness and the blends. Never to `lessons`.
2. The formula for what a rank gives, `limit × step × ranks ÷ (limit + step × ranks)`, simply runs on below nothing. `mellow` cuts off at 0 today, so it needs to stop doing that.
3. **Below nothing in Force:** that part of the blows that land does nothing. It has its own line, "It hardly noticed." It must not count as a miss, nor as a hit that teaches.
4. **Floors:** Renewal never below 0. The return of Spirit never below 0.3 a second. Where Aim divides something (`evade` in `miss_chance`), use at least 0.
5. **Leave alone:** `hand`, `standing`, `ranks_in`, `ranks_with`, the toll, what a rank costs, what Ommet takes, and later the pull, the lean and the doors.

**Two traps**
- **The archive** refuses more Spirit than `Training.spirit_max(lessons)`. A Frosk has more. It has to know the people.
- **`apply_training`** runs again at every lesson, at the toll and on loading. Birth has to be in there and nowhere else, or it's lost at the first lesson or laid on twice.

**With the new Spirit rules** a rank of Mending or of return is worth several times what it was. The table is made for them: an Alder starts with 2.4 Health a second where others have 2, a Minou gets 1.7 Spirit a second and a Frosk 0.4, where others have 0.8. If the Spirit build changes what one rank of Flow or Mending gives, tell the class session, and the table changes with it.

**Travellers who exist** stay as they are until they ask to sail once more. [The plan, step by step](peoples.md), says how, and what has to be saved. It replaces what stood here.

**The words aboard:** [the seven lines above](#what-follows-from-it) go under `asks` in `voyage.json`, as "What are we good at?" for one's own people and "What are your people good at?" for everybody else.

**Tests**
- Somebody born with nothing is exactly as before, in all 15 values (`sure` in [peoples.gd](../tools/peoples.gd) shows how).
- All seven beat one mill rat nearly always and a bristleback at least seven times in ten, untrained.
- At 1,000 ranks nobody is more than a tenth ahead of anybody.
- Two travellers with the same lessons and different peoples learn the same from the same creature.
- A save of a Frosk with full Spirit opens again. An old save opens with the same values as before.
- Balance, pace and training suites as before.

## What I would challenge

- **People choose by looks.** Somebody who falls in love with a Minou and wants to stand in front has a harder first month. That's the price of a people that matters. It's why the shortfall can't be larger, and why Sedge should say it aloud first.
- **"Measurable" and "not noticeable after 1,000" pull against each other in the middle.** At 300 ranks, about five weeks for somebody in a regular group of three, a Knott is still 17% ahead of the weakest. I think that's what you described. If it should go sooner, fewer born ranks do it, at the price of a duller first evening.
- **Running speed stays the same for everybody.** I left it out on purpose. A Halfling who could outrun hounds, or a Knott who couldn't keep up with friends, would change every fight and every journey, and it would never fade.

## How it was measured

- **Fights:** [peoples.gd](../tools/peoples.gd), the game's own combat, server, healing and learning code, with a birth laid on top. How to run it is at its head. For somebody born with nothing it gives exactly what the game gives today, checked for 15 values in 12 builds.
- **Arithmetic:** `python3 tools/classes.py born`.
- **Guessed:** that people play about as well as the bots do beside each other, and that a difference of a fifth is felt. **Nobody has played it,** and nothing was tried on a Mac.

---

# B. Spirit

## In two minutes

**Two ways that don't mix**

| | The Sun's way, healers | The Moon's way, scholars |
| --- | --- | --- |
| **How much** | A small pool | A large one, up to four times the size |
| **How it comes back** | By itself, fast. Empty to full in about a quarter of a minute | Hardly at all while you walk about, some 5 to 13 minutes |
| **How to hurry it** | You don't | Sit still with your eyes shut. That's a little faster, 4 to 11 minutes, and it works though you're cold. Anything that finds you there bites hard |
| **What it suits** | Short bursts, again and again | One long, steady thing |

**Somebody new has neither.** Empty to full takes two minutes, five times as long as today.

**The creator's idea works.** A new healer's first trainer teaches one combined lesson that is mostly return. After one lesson the wait is down from 125 seconds to 73, after four to 35, after seven it's the 25 of today. The first costs a rat or two. So a new healer is slow for minutes and feels each lesson. Nobody else gets out of being slow.

**But Spirit was never what held new healers back.** Today, two Fighters and a healer at the mill: the healer learns *nothing*. The rats die before the first eight Health are mended, and what is mended afterwards doesn't count. So I propose two small rules besides:

1. **Mending after the fight counts too,** for two thirds of the lesson, if the creature that left the wound has fallen. Raising works that way already.
2. **Out of Spirit, a healer can press on with their own Health.** Let go and press again: that is the choice. One and a half of yours for each one of theirs. It works for raising as well.

*This is about a healer who goes in a company from the very first evening. Hardly anybody will: [alone they learn faster](#everybody-begins-with-rats), and faster than a Fighter.*

| Two Fighters and a new healer | Today | Slow and weak, nothing else | With the lesson and both rules |
| --- | ---: | ---: | ---: |
| Healer's ranks after two hours | 10 | 4 | **15** |
| Fighters' ranks after two hours | 42 | 36 | 36 |
| Everyone came home from four Holt hounds, 20 ranks each | 69% | 37% | **71%** |

**What keeps the two ways apart** is the creator's idea: a Moon art, such as the blue light, leaves you **cold**. For a good while your Spirit comes back as if you had never learned to call it. It doesn't add up, and there are lessons against it. So a healer *can* learn the light. Using it is the choice.

**The big rescue stays, and gets a price.** A small pool can't save two friends at once any more. The healer's own Health can. That's a better moment than a full blue bar: you see somebody grow pale for you.

**What has to give:** a company that brings a *new* healer hunts between half and two thirds as fast as today at first, and waits more.

**Accepted by the creator on 24 December,** all of it. Going on with your own Health needs feedback, such as a sound. [How that could be](#hearing-and-seeing-it)

## What the creator said

- "Healers learn spirit/mana regen that happens naturally and much faster, but have a small total pool."
- Scholars get "more on total mana and maybe teach a recovery technique where you can meditate to regain mana slightly faster, but you have to sit still and it opens you up to attacks".
- "Spirit/mana should regen incredibly slow for new players (race impacts this also)."
- "What if the first healer trainer available to them is a combo trainer that contains a high amount of spirit regen?" *(Passed on by the lore session.)*
- [A new healer is fairly limited](lore.md#trainers-that-pull), above all with somebody who has trained their Health.
- On keeping healers "useful and powerful": scholar skills such as the light could "cause a debuff to the caster that makes their mana regen very slowly after use", for a long time. "The debuff doesn't stack from multiple uses, and maybe there's a trainer that makes you more resistant to that debuff? Though a scholar would never regen mana like a healer would."

Everything below was proposed by me and accepted as a whole on 24 December. The numbers are still for tuning.

## What really holds a new healer back

*Read this with the creator's later word in mind: new healers will mostly [fight rats alone](#everybody-begins-with-rats) for their first few dozen ranks, and [that goes better than for Fighters](#everybody-begins-with-rats). What follows is only about those who go in a group from the first evening.*

I let the same three hunt den after den, at every quarter whatever taught the three most, with one rule changed at a time.

| Rules | Healer's ranks after two hours | Fighters' | In the hardest fight at 20 ranks all came home |
| --- | ---: | ---: | ---: |
| Today | 10 | 42 | 69% |
| Slower return and weaker first mending | 4 | 36 | 37% |
| ... and the combined lesson | 3 | 36 | 44% |
| ... and mending after the fight counts, two thirds | 15 | 36 | 44% |
| ... and own Health when Spirit is out | **15** | 36 | **71%** |

*Hardest fight: four Holt hounds, 48 tries, so 7 points either way are chance.*

- **The combined lesson fixes the waiting, not the learning.** What teaches a healer is a wound closed, and near home the fights are over before one is.
- **Why it still matters:** at the mill a new healer stands beside a hurt friend, unable to help, for about 15 seconds a den. That's down to 11 by the end of the evening and to 4 at 20 ranks. Without the lesson it stays at 16, and is 36 at 20 ranks.
- **The peoples don't change it much.** Frosk 16 ranks, Minou 13, Knott and Halfling 11, measured with the payment at one half.

## The rules, exactly

1. **Spirit returns 0.8 a second for everybody untrained,** where it's 4 today. As now, it waits three seconds after you last used it.
2. **Kindling** *(working name)*: the healers' first lesson. A rank is worth 6 ranks of today's Flow, 0.4 of Mending and 0.2 of Solace. It leans toward the same limit as Flow does today, so it slows down by itself.
3. **A new healer mends 2 Health a second** instead of 5, and pays 3 Spirit for each instead of 1.2. From about 60 ranks of Mending on it's as today. *From [the lore page](lore.md#trainers-that-pull), taken over unchanged.*
4. **The size of the pool leaves the healers' trainers** and goes to the Moon's.
5. **Mending after the fight** pays two thirds of what the creature would have taught, at most one lesson of each creature, within a minute.
6. **Giving of yourself.** At least 5 Health a second, for one and a half of your own. Raising takes what's missing of its Spirit as Health, one for one. You can't give the last one.
7. **A dim ember wastes Spirit.** The lore page dims a mixed healer's ember, so that they mend more slowly. It should also give less for the same Spirit: it draws as much each second as a bright one.
8. **A Moon art leaves you cold.** *The creator's idea.* [In full below.](#the-cold)

**Why rule 7 is needed.** I found this by checking the creator's idea, and it was a hole in my own rules. A healer with a small pool has to stop and wait. Somebody half and half mends at half the pace, never has to stop, and so in a fight of a minute got 65 to 100% as much done as a pure healer. That broke the decision that a mix heals about half as well. With rule 7 it's half again, however long the fight:

| Beside a pure healer of the same hours, 1,000 ranks | In ten seconds | In a minute | In three |
| --- | ---: | ---: | ---: |
| Half fighter, half healer, without rule 7 | 53% | 70% | 70% |
| **with it** | **53%** | **48%** | **50%** |
| Half scholar, half healer, without rule 7 | 55% | 100% | 95% |
| **with it** | **55%** | **79%** | **70%** |
| **with it, just after a Moon art** | 55% | 79% | **33%** |

Half scholar and half healer is still a little more than half, thanks to the large pool. I'd leave that. It lasts only as long as they never do anything a scholar does.

**A healer over the years,** calculated.

| Ranks | | The pool | Empty to full | Health a second | Mended with one full pool | In a fight of a minute |
| ---: | --- | ---: | ---: | ---: | ---: | ---: |
| 0 | today | 100 | 25 s | 5.0 | 83 | 139 |
| | proposed | 100 | 125 s | 2.0 | 33 | 33 |
| 20 | today | 114 | 26 s | 5.2 | 95 | 159 |
| | proposed | 103 | 31 s | 3.1 | 52 | 87 |
| 60 | today | 146 | 28 s | 5.6 | 122 | 197 |
| | proposed | 110 | 16 s | 4.9 | 90 | 171 |
| 150 | today | 208 | 30 s | 6.3 | 173 | 232 |
| | proposed | 124 | 12 s | 7.4 | 103 | 233 |
| 400 | today | 353 | 36 s | 8.2 | 294 | 369 |
| | proposed | 165 | 13 s | 10.5 | 137 | 322 |
| 1,000 | today | 551 | 42 s | 10.8 | 459 | 465 |
| | proposed | 250 | 18 s | 12.5 | 208 | 412 |

So a grown healer mends about as much in a minute as today, but in more and smaller breaths. A new one mends a quarter to a half as much, and that is meant.

**Older healers and the Queen,** measured. *16 tries for the first three, so 12 points either way are chance. Three for the Queen, so read those as "about the same".*

| | Today | Proposed |
| --- | ---: | ---: |
| 60 ranks, three black bristlebacks: came home | 56% | 63% |
| 150 ranks, three gloam hounds | 81% | 88% |
| 400 ranks, three lichen mossbacks | 19% | 31% |
| The Queen, five Fighters and three healers of 550 | won 3 of 3 | won 3 of 3 |
| The Queen, four Fighters and one healer of 600 | won 1 of 3 | won 2 of 3 |
| The Queen, three Fighters and two healers of 400 | won 0 of 3 | won 0 of 3 |

Nothing got plainly harder for them, and nothing became easy.

**Learning, a healer's part of what a Fighter learns in the same hours**

| Ranks | 20 | 60 | 150 | 400 |
| --- | ---: | ---: | ---: | ---: |
| Today | 27% | 70% | 103% | 83% |
| Proposed | 51% | 93% | 110% | 111% |

At the full lesson instead of two thirds it would be 121% at 400 ranks. At one half, 11 ranks on the first evening instead of 15. Two thirds keeps the two paths level.

## The big rescue

A new healer has 33 Health to give out of Spirit. If a friend is still going down, they press again and give their own: 40 Health in eight seconds, and are down to 40 themselves. Together that's 73, against 83 today. A raise costs 32 Spirit. With 10 left it takes the 10, and 22 of your Health.

- **It's always a choice.** The hand lets go when Spirit runs out, as it does today. Pressing again is the decision.
- **It's dangerous in the right way.** Whoever gives until they're pale falls to the next bite, and then nobody is left to raise anybody.
- **It's our story without a word of it.** Your warmth is on loan from the Sun, and here you hand some on. *The Requited would find it beautiful. That should worry people.*

### Hearing and seeing it

*Decided: it needs feedback, "such as a sound indicating they're taking damage". How is proposed.*

- **The healer hears a heartbeat.** One low beat for every five of their own Health that goes, so about one and a half a second, and each a little louder as they grow pale. It stops the moment they let go. It isn't the sound of being bitten, or they'd look round for the creature.
- **Their ember turns** from gold to a deep red while it lasts, and the Health bar flashes with each beat. The mark on the Spirit bar is empty all the while.
- **The one being mended hears it too,** softer. They should know what it costs.
- **Everybody near sees it:** the red light, and the healer's face growing pale. Ten metres away you should be able to tell that somebody is doing something foolish and kind.
- **One line in the log,** once each time: "That warmth is your own."
- **At a quarter of your Health** the beats come double. That's the only warning there is.

**In the Blackspruce,** where an ember [mustn't be held for long](lore.md): at 150 ranks five seconds are 37 Health, at 400 they're 52, and with all of Maud's Surge a friend near death gets about 85 in three seconds, which is the whole pool. Then the hand goes away and Spirit is back within a quarter of a minute. So short breaths work, and a small pool that fills fast is just the thing for it. *Calculated.*

## The cold

*The creator's idea, worked out. How cold it is was decided on 24 December: "Yes, make it colder." The other numbers are proposed.*

1. **Whoever uses a Moon art is cold,** for as long as it lasts and for ten minutes after. That's a tenth of a day.
2. **While you're cold, what you learned about calling Spirit back does nothing.** It returns 0.2 a second, a quarter of what it was on your first day. *Decided at 0.25, built at 0.2. It was 0.8 at first, and then somebody who never learned to call Spirit would have lost nothing. [Why](#moonlight)* The three seconds' wait stays.
3. **It never adds up.** Using an art again only starts the ten minutes over.
4. **Lessons against it make it shorter,** never weaker: 9½ minutes after the first, about 6½ after 15, 4½ after 50, and never less than three. If they made it weaker, a mix would have its fast return back.
5. **Sitting still works through it,** as if there were no cold. That's the Moon's own way back.
6. **It's yours alone.** Standing in somebody's blue light makes nobody else cold. Otherwise one scholar could ruin every healer in the tavern.

**What it means for a healer.** The pool you have is still yours. So one fight goes as well as ever, and then you're dry.

| A healer who lit the light a moment ago | |
| --- | --- |
| Four hard fights, each begun with a full pool | At 60 and 150 ranks as many groups come home as before (63 and 88%). At 20 ranks 56% instead of 71, at 400 13% instead of 31. Without any healer: 0 to 6%. *Measured at 0.8. At 0.25 it came out the same, but for one fight in sixteen* |
| Hunting den after den | A company of 20 ranks learns less than half as fast, one of 400 a third slower. At 60 and 150 there's no difference, since they rest that long anyway |
| Somebody hurt and nothing left to give | 48 to 75 seconds a den instead of 2 to 12 |
| Mended over the ten minutes, calculated | about 14% of the usual at 20 ranks, 11% at 400 |

So it hurts and doesn't cripple, and nobody is sent home for it. A whole evening lost would be too much, and ten minutes aren't that. *Smallest experiment:* the number of minutes sits in the data files. Try five, ten and twenty.

**For a scholar it changes nothing.** They never had a fast return to lose, and they sit. That is how "a scholar would never regen mana like a healer would" comes true without another rule: a scholar with a few healing lessons is cold all day.

**In the Blackspruce it decides who must come along.** Down there the blue light is the only safe one, and whoever makes it is cold. So a healer can't do both, and a company needs a scholar *and* a healer. That's the best thing about the idea, I think.

**Whose lessons against it?** A pure scholar doesn't need them and a pure healer never gets cold. They're for whoever is both. So they belong halfway between Sun and Moon, and that's **Oda**. *To be settled in part C.*

**How a player learns it,** without a number. The trainer says it before the first lesson: "It'll leave you cold. I don't mean a little." The log says "Cold. It goes all the way in." While it lasts the Spirit bar is pale. *Drafts.*

**What stops the obvious way round it:** signing out. The time left has to be kept with the traveller, and count only while they're in the world.

## The Moon's way

- **The pool** grows as Spirit does today: 134 after ten lessons, 247 after 50, 432 after 150, 648 after 400.
- **Walking about it hardly returns,** 0.8 a second for ever, and 0.2 while cold. 432 takes nine minutes, or 16 just after a light, since the cold ends after ten.
- **Sitting still.** You stop, sit down and shut your eyes. After three seconds it returns a little faster: a twentieth faster after the first lesson, a quarter faster at the most. 432 takes a little over seven minutes instead of nine. *The creator, 28 December: "slightly faster. Not much, but marginally", and then: "I'd go even less than that. Maybe 25% faster as a cap to begin. Just enough to make it worth doing." It was two to four times here before. The twentieth is proposed.*
- **What makes it worth doing is the cold.** It doesn't count while you sit. A scholar who has just used the light gets 0.2 a second walking about and four to five times that sitting. Over the whole pool it's two to four times as fast, because the cold ends after ten minutes anyway. *Proposed, and the skill depends on it:* without that rule nobody would sit down for a quarter. It also means that the first lesson brings most of the good, and a few more are enough.
- **What it costs.** Your screen goes dark but for what you can hear. You have no guard, so a bite lands as if from behind. It wakes you, and you begin again.
- **Together beats alone.** Somebody has to stand by a scholar who sits. That's a reason to bring one along, and a reason to be nice to them.

What the pool is for belongs to part F. A Moon's way that also mended would be the strongest thing in the game, so nothing the Moon teaches should ever mend.

## Who teaches it

- **Ena** teaches Kindling in place of Flow and Spirit, and Endurance as now. Her manner is breathing out, not holding.
- **Whoever wants a deeper well** gets her old answer about [a spring above the lagoon](../game/data/residents.json). She thinks she's talking about water.
- **Seren** at Moonpool would teach the pool. **Sitting still** has a teacher of its own, far on: [part F](#sitting-still).
- **Oda** stands between Sun and Moon. Her Wellspring gives a little of both today, and is the one lesson that may. The lessons against the cold would suit her too.
- **Tovin's** Stewardship gives a little pool as well. I left it in the numbers above. That is why a healer's pool still grows from 100 to 250 over the years. If that feels too large, take it there.

## The strongest build a min-maxer would find

| Tried | What it gives | What stops it |
| --- | --- | --- |
| **A large pool and a fast return,** half Sun, half Moon | A third more Spirit for a minute's fight than either pure way, 794 against 601 | They can't mend with it faster than their dim ember lets them, and it's wasteful (rule 7). For the Moon's arts it's gone at the first use (rule 8) |
| **Nine tenths healer, a tenth Moon, for the pool alone** | At 1,000 ranks 6% more than a pure healer in a minute, 5% less in three. In ten seconds a fifth less | Nothing, and nothing needs to |
| **A fighter of 1,000 takes seven cheap lessons** | 4 Spirit a second | Their ember burns at 2% |
| **A healer keeps the light for when it's dark anyway** | The light, and ten minutes without return | That is the choice we want |
| **Give your Health, mend yourself, give again** | For the first few lessons of Mending a fifth cheaper than mending straight away, afterwards dearer | The price of one and a half |
| **Leave a friend hurt until the fight is over** | Nothing. It pays two thirds of what mending in the fight would, and never both | Rule 5 |
| **Let a weak creature bite somebody for an hour** | One lesson of one creature | The creature pays, never the wound, as since 0.48 |
| **A stout healer as a second pool** | True: a healer with a lot of Endurance can give more. It costs lessons that don't mend | Fair enough. That's a kind of healer I'd like to meet |

## What follows

- **Healers who exist already** have ranks in Spirit and Flow. *Proposed:* both turn into Kindling, for exactly what they cost. Nothing is lost.
- **A healer alone** is slowed at first and still ahead of a Fighter: 3,300 an hour against 2,500 on the first evening, 4,600 against 4,000 at 50 ranks. [All of it](#everybody-begins-with-rats)
- **Only healers see a Spirit bar today.** Somebody the Moon has taught needs one too, and for everybody else it stays hidden. So a Frosk who fights never learns how deep their pond is, unless somebody tells them. I rather like that.

## What it costs to build

**Middling.** The numbers and the lesson are data. Rules 5 to 8 are small changes in the server's healing and learning code. All but 7 already exist as an experiment ([trial.patch](../tools/trial.patch)). What takes work: turning old ranks into Kindling safely (a new save version), the words, the pose of somebody giving, and the tests. Sitting still is separate and can wait for part F. It touches `care.gd` and `world.gd`, which the ember's branch is changing just now, so it comes after that.

**The smallest experiment:** rule 5 alone. It's a few lines, it helps every healer in today's game, and nothing else has to change with it. If only one thing is built from this page, I'd build that one.

## What I would challenge

- **Three things make a new healer weaker at once:** slower Spirit, slower mending, dearer mending. Together they cost the Fighters beside them a seventh of their first evening, and a den takes nearly twice as long. If that annoys people, soften the mending first (3 Health a second instead of 2), and keep the slow Spirit, since that's what the first lesson is there to mend.
- **Sitting may turn out too long.** With a quarter at most, a scholar's pool takes 3 to 11 minutes of sitting in the dark. *The creator set the quarter "as a cap to begin", 28 December.* If nobody does it twice, that one number is what to raise.
- **The cold is a waiting time in disguise.** A healer who lit the light would rather rest than fight. If that turns out to be all it does, make it shorter before making it weaker.
- **One Spirit for two trades.** If the Moon's arts and the Sun's draw on the same pool, a half-and-half will always feel short. That's intended. It should still be said kindly by whoever teaches both.

## How it was measured

- **Fights and evenings:** `sh tools/trial.sh today evening`, or `proposed`, with `edge` or `outing`. `cold` is a healer just after a Moon art. It lays the experiment on a copy of the game and runs it there. The game itself is untouched. The Queen: the hive's own test with the same rules, three fights each.
- **Arithmetic:** `python3 tools/classes.py spirit`.
- **These evenings aren't part A's.** There the healer waited beside the font's nearest dens only, and nobody mended after a fight. Compare within a table.
- **Guessed:** that a healer presses on with their own Health below 45% of a friend's, and stops at a third of their own. That a company goes on when everybody has three quarters of their Health. The bots never step back.
- **Not checked:** three healers together, giving to each other in the hive, long journeys, a slow connection. **Nobody has played it,** and nothing was tried on a Mac.

---

# C. Trainers

## In two minutes

![The trainers between Earth, Sun and Moon. Three new people, eight who are here already and would teach something new](art/classes/trainers.jpg)

**Three new people are enough for now.** Everybody else is on the island already and only waits to be asked.

| New | Who | What they give |
| --- | --- | --- |
| **Moth** | A Minou in Cedarhearth, asleep wherever the sun is. The first Minou ashore | *Answer*: a bite that misses you is an opening. *Flank*: hit what looks the other way. For everybody who dodges |
| **Posy** | A Halfling in the Copper Kettle who throws darts at a beam and never looks | *Throwing*, as soon as there are darts |
| **Osric** | The one old knight of the Requited, by Fort Rostock's east gate | *Amber*, for Paladins, as soon as there is amber to wear |

| Here already | Would teach |
| --- | --- |
| **Mab** at the Halfway fire | *Keeping watch* and *Tending*: the fighting a healer can do, and the healing a fighter can. **She is the way to be both.** "Halfway to anywhere, this is," she says today |
| **Linnet** in the Fighter's Yard | *Drawing* a bow sooner |
| **Nettie** in Tamarak, who knows toads | *Venom*, as soon as there are darts or daggers to put it on |
| **Corrie** at the hive's mouth, who counts the red ones | How a Redjaw thinks, as Grell teaches hounds |
| **Ena** | *Kindling*, [accepted with part B](#b-spirit) |
| **Oda** | Lessons against the cold |
| **Pip,** who keeps the moon eggs | Moonlight. [Part F](#f-first-steps-to-the-moon) |
| **Seren** | The deep pool. Part F as well |

**One rule for the pull: a trainer takes only from what has little in common with their own lesson.** It turns out that every class can then train everything it needs and loses nothing. Only somebody who wants the purest of two sides at once pays for it.

**Halfway works.** Somebody who trains only with Mab fights about 70% as well as a fighter of the same hours and heals about 40% as well as a healer.

**What can be built first:** Mab's two lessons and Linnet's Drawing. They need no new items. [How exactly](#the-first-build-mab-and-a-fighters-coal), since a Fighter needs an ember to do any healing at all. Moth's Answer waits for light weapons: measured again, it would otherwise be a must for everybody.

**The three new people are accepted by the creator,** 24 December: "Yes those new trainers sound good."

## The pull, exactly

*How to build it in small steps, and how nobody ever loses a rank by mistake: [a page of its own](pull.md).*

*Decided: the further out, the harder they pull. The purest takes one and a third. Halfway between two sides leaves both alone. What is forgotten pays only what it cost. Proposed: how that works for every lesson, and not only for the three corners.*

1. **Every lesson has a place** between Earth, Sun and Moon. It belongs to the lesson, not to the person: Orla and Ena both teach Endurance, and it stands in the middle whoever teaches it. **Its place is what it gives, not how advanced it is.** *The creator, 25 December:* "a healer combo trainer that trains recovery and healing speed would be teaching pure healing skills, right?"
2. **A lesson takes old ranks only from skills that stand far from it.** The less two have in common, the more it takes, up to one and a third. What stands furthest goes first. **Less than a quarter of a rank is nothing at all.** *Added on 25 December: otherwise every lesson in Force or Mending would have nibbled a fifth of a rank off somebody's moonlight, and ten lessons of it would be gone after fifty.*
3. **What a rank counts for your lean** is where it stands. A rank of Force counts for the Earth, one of Keeping watch half for the Earth and half for the Sun, one of Fitness or Endurance for nobody.
4. **They say it first,** before the first lesson, and only to somebody who has something to lose.

**Why not simply by corners,** as I first did it. A Viper knows venom, which is half the Moon's. With pull by corners a hundred lessons with Orla in plain hitting would have wiped it out. Now Orla and Nettie have enough in common to leave each other's work alone.

**Who can train what, without losing anything.** *Calculated, one lesson in each of everything the class needs.*

| Class | Leans to Earth, Sun, Moon | Loses |
| --- | --- | --- |
| Anchor, Mauler, Fencer, Strider, Ranger | 66 to 95%, 0 to 9%, 0 to 5% | nothing |
| Viper, Warden | 73 and 55%, 0 and 9%, 22 and 11% | nothing |
| Paladin, with Osric, Hale and Mab | 46%, 34%, 0 | nothing |
| **A Paladin who wants Orla's Force and Tovin's Mending as well** | 57%, 43%, 0 | **1.33 of one for each lesson of the other** |
| Wayfarer, with Mab, Maud and Seren | 26%, 34%, 10% | nothing |
| A healer who trains the bow with Linnet | 16%, 73%, 0 | nothing |
| Lifecaller, Beacon | 7%, 85 to 93%, 0 to 7% | nothing |
| Conduit, with Oda and Ena | 0, 68%, 32% | nothing |

*So the healer with a bow, whom the creator asked for, can stay one for good.*

## Everybody begins with rats

*Direction from the creator, passed on by the lore session:* "New healers will probably fight and kill rats or low level creatures that they can still hit in order to get their first few dozen ranks anyway, so they should keep up with fighters in early game while they can still fight." Only after they outgrow the lowest creatures do they need a group.

*And on being shown that healers alone are ahead at first, 24 December:* "I'm actually ok with that. It makes healers a little better to start, but the fighters have a longer landing strip for their ability to solo, especially depending how they train, etc. By around 100-150 total ranks, both should start meeting resistance that encourages them to start grouping up to make gaining experience more viable."

- **What you need against rats counts for no side.** Fitness, Renewal and Endurance are Bram's and Ena's, stand in the middle, are never pulled and dim no ember. Nothing near home is harder to hit for somebody without Force and Aim. **A healer alone is even a little ahead:** they strike for themselves and mend themselves between fights, where a Fighter walks back to the well. Measured by the lore session on today's game: 50 ranks after about 100 minutes of hunting, and 160 for a Fighter.
- **Whoever went to the yard first** and then turns to healing has a dim ember for an evening or so, not for months. *Calculated:*

| Lessons taken in the yard first | The ember after 5 healing lessons | After 10 | After 20 |
| ---: | ---: | ---: | ---: |
| none | 100% | 100% | 100% |
| 10 | 75% | 100% | 100% |
| 20 | 50% | 76% | 100% |
| 40 | 31% | 51% | 76% |

- **Company begins to pay at 100 to 150 ranks,** for both, as the creator wants it. *Measured with the accepted Spirit rules: experience in an hour of hunting, for each person.*

| Ranks | A Fighter alone | A healer alone | Each in a company of three |
| ---: | ---: | ---: | ---: |
| 0 | 2,500 | 3,300 | 2,200 |
| 20 | 3,700 | 4,300 | 2,600 |
| 50 | 4,000 | 4,600 | 3,600 |
| 75 | 3,200 to 3,700 | 3,800 | 2,500 |
| **100** | **1,800** | **2,000** | **2,400** |
| **150** | 2,200 | 2,100 | **5,200** |
| 200 | 2,600 | 1,100 | 4,500 |

  *Each figure is twelve dens of the best prey, so a fifth either way is chance. The redjaws are left out: two scouts on an empty field are easy, and at home nine others come.*

  - **Until 75 ranks everybody is better off alone.** What lives near home is enough for one and too little for three.
  - **At 100 the good prey runs dry.** At 150 a company learns more than twice as much.
  - **A Fighter can go on alone longer,** if they've learned Renewal from Bram. By 200 they learn more than twice what a healer alone does. Without Renewal they walk home after every fight and get half as much from 100 on. *So somebody should tell a Fighter about Renewal.*
  - **A new healer stays ahead with the new Spirit rules,** by a third on the first evening and by 15% at 50 ranks. So Spirit needs no change for this.
- **For scholars the same goes.** They begin with rats too, and nothing they learned from Bram stands in their way.
- **Somebody should say it,** to a healer and to a Fighter, at about 110 ranks. [The words are in part D.](#how-a-player-learns-that-a-door-is-near)

## Everybody who teaches

*The places are a proposal. "Takes" is how many old ranks of the purest skill of a side one lesson takes, at most.*

| Trainer | Where | Lessons | Stands | Takes | In a book | Asks for | State |
| --- | --- | --- | --- | --- | ---: | --- | --- |
| **Bram** | Pebblewick | Fitness, Renewal | the middle | nothing | 7 | nothing | as today |
| **Wick** | hidden cove | Pathfinding | the middle | nothing | 3 | finding him | as today |
| **Orla** | Pebblewick | Force, Vanguard, Endurance, Aim | the Earth's corner. Endurance: the middle | Sun and Moon 1.33 | 8 | nothing | no longer only for Fighters |
| **Kest** | Pebblewick | Poise, Footwork, Dodge | well out to the Earth | Sun and Moon 0.73 | 8 | nothing | the same |
| **Hale** | Pebblewick | Challenge | Earth, a third towards the Sun | Moon 1.13 | 5 | nothing | leaves healing alone |
| **Linnet** | Pebblewick | **Drawing** | near the middle | Moon 0.37 | 6 | having borrowed her bow | begins to teach |
| **Ena** | Pebblewick | **Kindling**, Endurance | the Sun's corner. Endurance: the middle | Earth and Moon 1.33 | 8 | a lit ember | in place of Flow and Spirit |
| **Tovin** | Pebblewick | Mending, Solace, Stewardship | the Sun's corner | Earth and Moon 1.33 | 9 | a lit ember | as today |
| **Maud** | Pebblewick | Reach, Surge | Sun, a third towards the Earth | Moon 1.13, Earth 0.13 | 6 | a lit ember | as today |
| **Posy** *(new)* | Pebblewick, the tavern | **Throwing** | between Earth and Moon, near the middle | Sun 0.53 | 6 | nothing | with the first darts |
| **Hesk** | the broken arch, 700 m | Raising | the Sun's corner | Earth and Moon 1.33 | 4 | having learned from Tovin | as today |
| **Grell** | Gloamholt, 900 m | Houndlore | between Earth and Moon | Sun 0.93 | 4 | a hound hide | as today |
| **Corrie** | the hive's mouth, 1.1 km | **Redjawlore** | the same | Sun 0.93 | 4 | something of theirs | begins to teach |
| **Brunna** | the Reedsward, 1.2 km | Fury | the Earth's corner | Sun and Moon 1.33 | 4 | Varn's word | as today |
| **Oda** | the stone ring, 1.3 km | Circle, Wellspring, **against the cold** | Sun, towards the Moon | Earth 1.13 to 1.33 | 5 | a companion | one lesson more |
| **Seren** | the lagoon's islet, 2.1 km | Tidewalking, **the deep pool** | Tidewalking: the middle, since it gives what everybody uses. The deep pool: the Moon's corner | nothing, or Earth and Sun 1.33 | 5 | the way over the water, on a night with a moon | one lesson more |
| **Pip** | the lagoon's islet, 2.1 km | **Moonlight** | close to the middle, a little towards the Moon | nothing | 4 | having been in the pool | begins to teach. *The creator's word* |
| **Mab** | the Halfway fire, 2.3 km | **Keeping watch, Tending** | halfway, Earth and Sun | Moon 1.33 | 8 | nothing | begins to teach |
| **Moth** *(new)* | Cedarhearth, 3.7 km | **Answer, Flank** | well out to the Earth | Sun 1.13, Moon 0.73 | 5 | coming up behind her unheard | |
| **Nettie** | Tamarak, 3.7 km | **Venom** | between Earth and Moon | Sun 1.13 | 5 | a toad's gland | with darts |
| **Osric** *(new)* | Fort Rostock, 4.1 km | **Amber** | Earth, a third towards the Sun | Moon 1.33 | 4 | wearing amber | with the Requited |

Later, when there is something to hold: **Gil** at the toll for the pike ("It's heavier than it looks and it looks heavy"), **Wen** for long shots, and somebody with a fiddle for the Herald. The Blightblade's trainer stays hidden and unwritten.

**Books.** Those in town hold a little more than today. At three hundred ranks a lesson takes some ten minutes of play, so a book of five is gone within the hour, and nobody wants to run back that often. The further out somebody lives, the thinner the book. You've come all that way to see *them*.

**What becomes of "for Fighters" and "for Healers".** With the lock gone, a healer may ask Orla. She warns them, and teaches. Healing lessons still ask for a lit ember, since there's nothing to practise with otherwise.

## What stays in Pebblewick

*Decided, 24 December: "Just the most basic of fighter training in Pebblewick." Which lessons those are, and where the others go, is proposed.*

**The five plain lessons are enough for as long as people stay there.** Fighters who may only learn Health, Balance, its return, aim and force, beside an even Fighter of the same hours, alone. *Measured:*

| Hours of a Fighter with | Only the five plain ones | and Dodge | and Vanguard |
| ---: | ---: | ---: | ---: |
| 50 ranks | 95% | 93% | 98% |
| 100 | 98% | 97% | 101% |
| 200 | 91% | 90% | 94% |
| 400 | 86% | 89% | 90% |

Up to about 100 ranks nobody misses anything. After that it begins to matter, and that's just when [company begins to pay](#everybody-begins-with-rats) and people set out anyway.

| | Teaches | Where |
| --- | --- | --- |
| **Bram** | Fitness, Renewal | stays |
| **Orla** | Force, Aim, Endurance | stays |
| **Kest** | Poise, Footwork | stays |
| **Linnet** | lends a bow to anybody | stays |
| **Varn** | takes people into his guild, and points the way | stays |
| **Dodge** | goes from Kest to **Moth**, who teaches everything about not being there | Cedarhearth |
| **Hale** | Challenge, and Vanguard from Orla | **Chum's Toll, on the near side of the bar,** among the soldiers |
| **Drawing** | goes to **Lorne** | Fort Rostock |

- **Why Hale at the toll and not at the fort.** The fort lets nobody in free below 500 ranks, and the lesson he has is for a company of 150. "Anyone can swing. I teach you to be the one they swing at." The soldiers there have heard it before.
- **Whoever has these lessons keeps them.** They only fetch the next book somewhere else.
- **It could pull companies apart.** If the Fighters' books are at the toll and the healers' in Pebblewick, one of them is always walking the wrong way. *So the same should go for healers:* Ena and Tovin stay with Kindling, Mending and Solace. Maud goes where Hale goes, with Reach, Surge and Stewardship. **To be settled with the creator.**

## What makes each area feel like itself

One thing each, and most of it exists. *Exists* means in the game today.

| Area | What you do that others don't | Lesson | State | To build |
| --- | --- | --- | --- | --- |
| **Anchor** | They bite you and not your friends | Challenge | exists | |
| **Mauler** | The worse you're hurt, the harder you hit | Fury | exists | later, with an axe: a hard blow makes them miss a beat |
| **Fencer** | They miss, and you've already hit back | Answer | new | small, once there are light blades |
| **Strider** | You're never where they look | Flank | new | small |
| **Ranger** | The first arrow comes sooner | Drawing | hidden inside Aim today | small. Real bows are the work |
| **Viper** | You throw, you wait, it slows down | Throwing, Venom | new | Throwing small once bows are items. Venom middling |
| **Warden** | You know how it thinks | Houndlore, Redjawlore | half exists | next to nothing |
| **Lancer** | You strike from the second row | none yet | waits for a pike | |
| **Paladin** | Each bite you take for a friend warms you | Amber | new | middling, and needs plate and amber |
| **Wayfarer** | A bit of both, anywhere | Keeping watch, Tending | new blends | data only |
| **Lifecaller** | Nobody is too far down | Raising, Surge | exists | |
| **Beacon** | Your warmth spills over | Circle, Reach | exists | |
| **Conduit** | Neither quite the Sun's nor quite the Moon's | Wellspring, against the cold | half exists | small |
| **Herald, Geomancer, Blightblade** | | none yet | wait for instruments, cairns, the Queen's amber | |
| **Scholar** | | part F | | |

## The new lessons

**Keeping watch and Tending** *(Mab)*. Two blends, like Vanguard and Stewardship today. One rank of Keeping watch is worth 0.4 of Force, 0.4 of Footwork, 0.35 of Poise and 0.15 of Endurance. One of Tending is 0.65 of Mending, 4 of Flow, 0.4 of Solace and 0.1 of Endurance. *Calculated,* for somebody who trains only these two and Endurance, beside specialists of the same hours:

| Hours of a fighter with | Hits | Stands | Heals, in a minute | Lifts |
| ---: | ---: | ---: | ---: | --- |
| 50 ranks | 77% | 104% | 39% | a longsword |
| 300 | 68% | 101% | 42% | a longsword, a hauberk badly |
| 1,000 | 69% | 88% | 36% | [a battle axe, plate](arms.md) |

I first made it one blend. That healed a quarter as well as a healer, because everything went into a single skill, and ranks get dear. Two lessons fix it.

**Answer** *(Moth)*. When a bite misses you, your next blow comes at once and costs less Balance, if you give it before you've drawn breath twice. **Only with a light blade in your hand.** The first rank takes 3% off, and it leans towards 60%. Alone, in the game's own fights, beside an even Fighter of the same hours:

| Hours of a fighter with | One who trains dodging, without Answer | with it | An even Fighter who adds it |
| ---: | ---: | ---: | ---: |
| 50 ranks | 94% | 98% | |
| 300 | 89% | 91% | 100 to 101% |
| 1,000 | 86% | 94% | 109 to 112% |

Today a dodger is weaker than everybody else, and this brings them most of the way back. That gives Halflings and Minou the area they're born for.

**Why it needs a light blade.** The last column is the trouble. I tried three strengths, up to 80 and 40%. Strong enough to help a dodger, it makes *every* Fighter of 1,000 ranks up to a quarter stronger, and then everybody must have it. Weak enough to be harmless, it's no use to a dodger either. No number solves that. What you hold does: **a light blade for Answer, something heavy for the Mauler's art, a shield for the Anchor's, a bow for the archer's.** Each art belongs to a thing in your hand, so nobody can have them all at once, and you can see what somebody is. [It fits what the creator decided about weapons.](arms.md)

**Flank** *(Moth)*. More second blows at something that isn't looking at you, 3% for the first rank, leaning towards 90%. In a group of three Fighters and a healer, one who holds and two who go round:

| | Three even Fighters | One holds, two flank |
| --- | ---: | ---: |
| 60 ranks, four black bristlebacks: came home | 50% | 44% |
| 150 ranks, four gloam hounds | 94% | 88% |
| 300 ranks, three lichen mossbacks | 81%, in 42 s | 56%, in 33 s |

*16 tries a row, so 12 points either way are chance.* It's faster and riskier, and no better on the whole. Bots are bad at going round things, and two people who talk to each other are not. **I can't settle this one with bots.** Leave it until two people are there to try it.

**Drawing** *(Linnet)*. Today Aim makes you draw sooner. It becomes a lesson of its own, as [suggested with the bow](decisions.md#057--the-archery-yard), so that being an archer is a choice. The range never grows: that's decided.

**Throwing** *(Posy)* and **Venom** *(Nettie)*. A dart is aimed like an arrow and flies half as far, from one hand, so the other is free. *Guessed:* a third of a blow, drawn in half a second. That's a little more damage a minute than a bow at a much worse distance. Venom adds a lasting wound: about one blow in eight seconds, twice, never adding up. It's worth nothing against rats and a good deal against bears, where it's needed. The first venom could be [the toads'](crafting/goods.md), whose glands Nib buys today for want of anybody better.

**Amber** *(Osric)*. Wearing it, you get a little Health back for each bite you take while a friend stands within a few steps. Nothing happens to a Paladin alone. *Not calculated yet.* It waits for the Requited, plate and the equipment session.

**Redjawlore** *(Corrie)*. As Houndlore, for the hive. One line of code and her words.

## What they say

*Drafts, for the lore session to put right. No numbers, no clocks.*

**Before they take something from you**
- **Orla:** "You've soft hands from all that mending. They'll harden. You may miss them."
- **Kest:** "Something will have to make room. It's usually whatever you learned sitting down."
- **Tovin:** "Every kind thing you learn here, you'll hit a little softer. Most people don't mind. I thought I should say."
- **Ena:** "Breathe out. You're holding on to something. It's a sword, isn't it? It mostly is."
- **Brunna:** "There's something soft in you. I'll have that out."

**The ones who leave you as you are**
- **Mab:** "You can stay halfway as long as you like. People think you have to arrive." *She would never call it training. She just has a kettle on, and you find you can do more afterwards.*
- **Hale:** "Come as you are. I only need you to stand there."
- **Linnet:** "It's for anybody, a bow. Healers hold their breath better, as it happens."

**The new ones**
- **Moth,** if she hears you come: "I heard you from the road. Go away and come back properly." If she doesn't: "… Oh. How long have you been there? No, don't tell me. Sit down."
- **Moth,** on Answer: "It lunges, you aren't there, and now it's *behind* its own teeth. I don't know what more you want."
- **Posy:** "Don't aim. Aiming's for people with a bow. Have a look at the ceiling and let go."
- **Nettie,** without a gland: "The toads don't know you yet. Go and be known."
- **Corrie,** without anything of theirs: "You've not been down. There's none of it on you."
- **Osric:** "Keep your blanket on. Don't tell them I said so." *He never says what the blanket is about, says nothing about where the others went, and has at most one such line a visit.*

## The strongest build a min-maxer would find

| Tried | What it gives | What stops it |
| --- | --- | --- |
| **Put the fighting half into skills that count little for the Earth,** and keep a bright ember | In my first version Dodge and Poise counted only half. A half-and-half could have healed 70% as well instead of 50 | Every rank now counts a whole one, wherever it stands outside the middle |
| **Endurance counts for nobody.** So half of everything into Health, the rest into healing | At 1,000 ranks 15% more Health than a healer, and a tenth less mending | Nothing. A stout healer is a choice, not a trick |
| **Only trainers who take nothing** | Everything Mab, Linnet, Hale and Maud teach. Fights at 70%, heals at 40% | That's what halfway is |
| **Learn Orla's part first, then Tovin's with a trainer who doesn't pull** | There's none. Mending only grows with Tovin and Mab | Whoever builds a new trainer has to keep it so: **pure lessons only from pure trainers** |

## What I would challenge

- **Mab is six minutes' run from the font, and she's the only one of her kind.** Everybody who wants to be both has to walk to her. I like that. If it turns out that nobody does, put a second halfway trainer in Fort Rostock before moving her.
- **Moth sleeps wherever the sun is.** So you have to look for her, and at night she isn't there. It's charming once. After the tenth book it's a chore, so she stays on one wall, and moves only along it. *Agreed with the lore session.*
- **Twenty-one people teach.** That's plenty for one island. I'd rather give the next area to somebody who's already there, as with Mab, than invent another.

## What it costs to build

| Piece | Cost | Waits for |
| --- | --- | --- |
| The pull, a place for every lesson, and the lean | **The largest part,** in [eight small steps](pull.md). The heart of it is written and tried outside the game | Spirit and the first build |
| Keeping watch, Tending, Redjawlore | next to nothing | their words. They work in today's game too |
| Drawing | small | |
| Answer | small. About ten lines, tried in [trial.patch](../tools/trial.patch) | light weapons, and Moth, who needs a Minou's body among the residents |
| Flank | small | two people to try it |
| Throwing, Venom, Amber | middling | items |

**The smallest experiment:** Mab's two lessons, and a Fighter who may carry an ember. *Corrected:* I first wrote that her lessons alone would do. The lore session saw the catch: a Fighter who learns Tending has nothing to tend with as long as only Healers' embers are lit. [The first build](#the-first-build-mab-and-a-fighters-coal)

## How it was measured

- **Answer and Flank:** `sh tools/trial.sh today answer`, `today flank` and `today collect`, on a copy of the game. The strength of Answer is `answer_limit` in the rules.
- **The rest:** `python3 tools/classes.py places`, calculated. The picture: `python3 tools/classes.py map`.
- **Guessed:** every place on the map, darts, venom and amber. **Nobody has played it,** and nothing was tried on a Mac.

---

# D. When they open

## In two minutes

**You come closer to a trainer by what you've done, not by how much you know in all.** Who is far out takes only those who already stand near them. Everybody else hears "No", or "Nearly. Come back when you're closer."

**There's a new door every few evenings at first, then every few weeks, up to about 600 ranks.** After that it's a long way to the last one.

| | A Fighter | A healer | Somebody halfway |
| --- | --- | --- | --- |
| **From the start** | Orla, Kest, Linnet | Ena, Tovin | Mab |
| **About 50 ranks** *(first evening)* | Hale. Brunna | Maud. Hesk | Hale. Maud |
| **About 100** *(two evenings)* | Moth: Answer | Tovin's second book. Oda | |
| **About 200** *(three or four weeks)* | Moth: Flank, at 270 | Maud: Surge. Hesk: the deep falls | Mab's second book. Osric |
| **300 to 350** *(six weeks)* | Osric | | |
| **500** *(three months)* | Captain Edda lets you over the river, for nothing. That exists today | the same | the same |
| **500 to 600** *(three to four months)* | A late door in each area | the same | the same, sooner |
| **900 to 1,100** *(about a year)* | **The last door.** People start calling you a Mauler | They start calling you a Lifecaller | |

*Weeks at five hours each, in a regular group of three. Alone it takes several times as long.*

**Nobody has to guess.** Whoever you fetch your books from says, a little before, that there's somebody you'll want to meet. You come back for a new book all the time anyway.

**It can't be cheated by collecting cheap first lessons.** The doors count the hours that lie in a direction, and not the ranks.

**The first thing to build is small, and it's the first piece of a world without the lock:** Mab's two lessons, and a Fighter who may carry an ember. [Below.](#the-first-build-mab-and-a-fighters-coal)

**Decided by the creator, 24 December:** "Yes, build that first." The Spirit session builds it, after Spirit and before the peoples.

## What the creator said

- "We need to figure out when and how those advanced trainers open up - should be gated by ranks in that direction in order to open up specialized and powerful trainers."
- [Decided](decisions.md#creator-decision-disciplines-open-at-1000-to-1500-ranks): disciplines open at about 1,000 to 1,500 ranks, and the pace over the years stays as it is.
- New healers [begin with rats](#everybody-begins-with-rats). Both paths should want company from about 100 to 150 ranks on.

## The rule, exactly

1. **Closeness.** Every lesson you've had counts towards a trainer as far as the two have something in common. It's the same measure that decides [who pulls on what](#the-pull-exactly). Force counts wholly towards Brunna and about half towards Moth. Fitness and Endurance count towards nobody.
2. **Hours, not ranks.** It adds up what the lessons cost you, and says it as the ranks an even Fighter would have for the same hours.
3. **How much, and how much of you.** A door asks for both. The first ones want a third of all that counts to lie in their direction, the middle ones half, the late ones two thirds. So a healer who takes a few lessons in hitting opens nothing, and somebody halfway opens Mab's and not Brunna's.
4. **A door can close again.** Whoever turns away hears: "You've gone gentle. It suits you. I've nothing for gentle." What they've learned stays until another trainer pulls it out.
5. **Some doors ask for something else instead,** as today: a hound's hide, a companion, coming up unheard. Those are the ones I like best. Don't put a number where a deed will do.

**A Traveller's doors are places.** Whoever stays in the middle leans nowhere, so nothing opens by leaning. Wick is found, Seren is reached, Linnet lends to anybody, the guild halls take whoever walks in, and the captain at the toll counts everything you know. That suits them.

## All the doors

*Ranks in all and hours of play, calculated for somebody who trains evenly in their direction.*

| Door | Behind it | Asks for | An even Fighter | A healer | Halfway |
| --- | --- | ---: | --- | --- | --- |
| **Hale** | Challenge | 25 towards him | 47 ranks, 1 h | | 29 |
| **Brunna** | Fury | 40 | 62, 1 h. Today it's about 50 | | |
| **Moth** | Answer | 80 | 112, 5 h | | |
| **Moth,** second | Flank | 200 | 268, 22 h | | |
| **Osric** | Amber | 220, and amber to wear | 335, 32 h | | 189, 12 h |
| **Brunna, Lorne, Hale at the late door** | one more thing for each area, below | 500 | 587, 91 h | | |
| **The Earth's last doors** | a name, and the art of the area (part E) | 950 | 1,108, 320 h | | |
| **Maud** | Reach | 25 | | 40, 1 h | 30 |
| **Hesk** | Raising | 40 | | 50, 1 h | |
| **Tovin,** second | Stewardship | 80 | | 91, 3 h | |
| **Oda** | Circle, Wellspring | 65 and a third of it, and a companion | | 99, 4 h | |
| **Maud,** second | Surge | 150 | | 193, 13 h | 138, 7 h |
| **Hesk,** second | Raising beyond four ranks | 220 | | 236, 18 h | |
| **The Sun's late doors** | one more thing, below | 500 | | 481, 62 h | |
| **The Sun's last doors** | a name, and the art | 950 | | 907, 213 h | |
| **Mab,** second | the thicker half of her two lessons | 200 | | | 153, 9 h |
| **Mab,** late and last | below | 500 and 950 | | | 369 and 694 |

- **Up to 300 ranks nothing new has to be invented.** Surge, Stewardship, Circle and the deeper half of Raising exist, and simply move behind a door. *Healers who have them keep them.*
- **The late doors need five new lessons,** and that's the real work of this part. My suggestions, all small:

| | At the late door | What it is |
| --- | --- | --- |
| **Brunna,** Mauler | *Knock* | A hard blow with something heavy makes them miss a beat |
| **Hale,** Anchor | *Lean in* | With a shield: whoever stands close behind you is hurt less |
| **Lorne** at the fort, Ranger | *The long look* | The first arrow at something that hasn't noticed you counts double |
| **Hesk,** Lifecaller, Beacon | *Afterglow* | Your mending goes on for a breath or two after you let go. Made for the Blackspruce, where an ember mustn't be held for long |
| **Mab,** Wayfarer | *Up you get* | Somebody you raise stands up with more in them |

- **Between 600 and 1,100 ranks nothing opens,** and that's most of a year. It belongs to places and deeds rather than lessons. The lore session makes the proposals for that stretch.
- **The name at the last door** is first used by people who weren't told, one after the other, and never by the trainer first.

## How a player learns that a door is near

No numbers and no marks on the map. [The chart in the ledger](#the-chart-in-the-ledger) shows where somebody stands, and never that a door is near. Four voices say that:

1. **Somebody you know sends you.** A little before a door opens, the trainer you fetch your books from says so. *Drafts:*
   - **Bram,** early: "One at a time. They don't queue, so you'll have to."
   - **Sella,** to a healer at about 110 ranks, when [company begins to pay](#everybody-begins-with-rats): "The rats have started to look relieved when they see you. That's not a good sign. Go and find somebody who's bigger than you, and keep them standing." *(The lore session's.)*
   - **Varn,** to a Fighter at about the same time: "You've beaten everything round here that's any good at losing! Take two people and go further. One of them should be able to put you back together." *Draft.*
   - **Bram,** to a Fighter who keeps walking back to the well: "You could learn to mend on your feet, you know. It's slow. So's walking." *Draft. That's Renewal.*
   - **Kest,** of Moth: "There's a Minou up in Cedarhearth who sleeps all day. Things keep missing her. It's annoying. Go and see how it's done." *(Corrected by the lore session: Kest never praises.)*
   - **Tovin,** of Hesk: he already says that somebody under a broken arch reaches deeper.
   - **Ena,** of Oda: "There's a ring of stones up on the Highsward, and a woman who won't talk to one person. Take somebody."
   - **Varn,** before the toll: "Captain Edda's been asking about you. I said nice things. Most of them were true."
2. **The trainer has two ways to say no.** Far off: Moth, without opening an eye, "No." Near: "You nearly got here. I nearly heard nothing. Come back when you're closer."
3. **The next book is on the shelf.** Tovin: "The thick one? Yes, I've seen you looking. Soon."
4. **Others notice how you lean.** That's part H.

## The strongest build a min-maxer would find

| Tried | What it gives | What stops it |
| --- | --- | --- |
| **Collect cheap first lessons in everything the Earth teaches,** to reach the last door early | If doors counted ranks: with ten skills for 60% of the hours, with fourteen for 43% | They count hours. Then it's 100% for everybody |
| **A healer of 1,000 fetches Moth's art and goes home** | It takes about 400 lessons with Orla and Kest before half of what they are lies that way, and about as many healing ranks are gone | The second half of rule 3, and the pull |
| **Learn an art, then turn away, and keep it** | You keep it until some trainer pulls it out, and it stands far out, so it goes first | The pull |
| **One art from each area of the same side** | All of the Earth's, by and by. Nothing pulls between them | What you hold decides which art works. One at a time |
| **Have Ommet take everything out and start again** | All doors shut | That's his price, on top of the one he asks |

## The first build: Mab, and a Fighter's coal

***Decided by the creator, 24 December.*** *Asked for by the lore session. The first real piece of a world without the lock, small enough to try in an evening, and it leaves every other lock where it is.*

**What a player notices**
- **Mab, at the Halfway fire, teaches everybody.** She'd never call it that. *Keeping watch* for the fighting, *Tending* for the healing.
- **A Fighter may ask Sella for a coal,** wake it by helping people in Pebblewick, and light it in the lighthouse. Just as a Traveller does. They stay a Fighter.
- **Their ember is dim.** It burns as bright as they lean to the Sun, and at first that's hardly at all. Every lesson of Tending makes it a little brighter, and everybody can see it.

**What a Fighter with an ember can do**

| | |
| --- | --- |
| **Mend others and themselves** | Yes, as well as their ember burns. With 200 fighting ranks and 80 of Tending it's at a fifth |
| **Raise the fallen** | Only once it burns at a third or more, and then only light falls. *Otherwise three Fighters with embers wouldn't need a healer* |
| **Have a Spirit bar** | Yes, from the day the ember is lit |
| **Learn from Ena, Tovin, Maud, Hesk, Oda** | Not yet. Pure lessons need the pull first, or they'd have both halves for nothing |
| **Lose the ember's fire by going to ground** | Yes, like anybody |

**And a healer?** Keeping watch works for them at once. It doesn't dim their ember much: a hundred ranks of watch beside 300 of healing leave it at 90%.

**What happens to the pledge.** It stays, but it stops being for ever. It says who takes you in and what people call you. Two lines are no longer true and need new words. *These are the lore session's, to be used as they stand:*
- **Varn** says today: "No moonstone. Permanent even through untraining." *Now:* "Fighters swing longer and get their breath back sooner! And if you want to carry a coal about as well, that's between you and Sella. She'll be nicer about it than I am."
- **Sella,** to a Fighter who asks for one: "You? Well. You've had your hands on enough people. Here. It's cold, and it won't like you at first. It didn't like me."
- **Sella,** when it's lit: "It's not much of a light, is it? No. Give it something to do. They grow." *Somebody has to say that it can get brighter. There's no pledge at the font for them. They were never asked to be a healer.*

**For whoever builds it.** Start from `main`, after the Spirit session has landed.
1. Two blends in `teachers.json`, taught by Mab (`halfway`) to everybody. The numbers are [above](#the-new-lessons).
2. `book.stone` decides who has an ember, instead of `profession=="Healer"`. There are some fifteen such places, in `care.gd`, `coal.gd`, `services.gd`, `wardrobe.gd`, `satchel.gd`, `coast.gd` and `world.gd`. Most mean "has an ember". Four mean "is a Healer" and stay: Healer linen, the pledge, who teaches whom, and the news.
3. `ember()` in `wardrobe.gd` returns the lean to the power of 0.8 instead of 1. **For now only today's Fighter lessons count for the Earth and only today's Healer lessons for the Sun, one each, and Mab's half and half.** So no healer who exists today grows any dimmer.
4. Care multiplies its speed by `ember()` and divides what a point of Spirit gives by the same. That's [rule 7 of part B](#the-rules-exactly).
5. The archive refuses an ember on anybody but a Healer today. That needs a new save version.
6. **Tests:** a Fighter without Tending can't mend. A healer of today mends exactly as before. Three Fighters with embers never do better than two and a healer, at 60, 150 and 300 ranks. Going to ground puts out a Fighter's ember. Old saves open.

**What it answers:** whether anybody wants to be halfway, and whether a dim ember reads as "I'm not much of a healer" without a word being said.

**What it can't answer yet:** the pull. That comes next, and is the big one.

## What it costs to build

- **The first build:** small to middling, an evening's work for one session, tests included. *Guessed.*
- **The doors themselves:** small. One function and a line or two of data for each trainer. But they rest on the places of part C, and those on the pull.
- **The late doors' five lessons:** small each, and most of them wait for weapons.

## What I would challenge

- **Healers reach their last door sooner,** at about 900 ranks instead of 1,100, because their hours lie in fewer and deeper lessons. In hours of play it's 213 against 320. If a year should be a year for both, ask more of healers there.
- **Doors make people compare.** "Has she let you in yet?" is lovely between friends and dreary as homework. That's why I'd keep them few, let somebody announce each one, and never show a list.

## How it was measured

- `python3 tools/classes.py doors` for ranks, hours and the cheap way round, calculated.
- The hours come from [the projection](economy.md#ranks-over-years-of-play), for a Fighter in a regular three. A healer's are taken as the same.
- **Guessed:** what each door asks for. **Nobody has played it.**

---

# E. Abilities on the number keys

## In two minutes

**Most classes need none, and I'd leave it at that.** What makes them feel different happens in the steering: whom you press against, where you stand, when you stop. A key you press whenever it lights up again takes the eyes off all that.

**Scholars may have more than two.** *The creator, 28 December: "yes, scholars can have more than two on keys. They can't do much else, and even what they can do is limited."* Three for now: the light, the veil and sitting still. One day perhaps a hole in the rain. Everybody else stays at one or two at most.

**Two more are worth trying one day,** behind the last doors, for people who have played for a year: the Anchor's shout and the Beacon's flare. One key each, never more.

| | On a key |
| --- | --- |
| Everybody | What you hold: sword, torch, ember, bow. *Being built by another session* |
| Healers | Mend yourself, as today |
| Scholars | The light. The veil. Sitting still |
| Anchor, Beacon, at the last door | One art each, to be tried |
| Mauler, Fencer, Strider, Ranger, Viper, Warden, Paladin, Lifecaller, Wayfarer, Conduit | None |
| Travellers | None |

**Changing what's in your hand should take a moment:** about as long as half a swing. Putting something away takes none. Otherwise a torch costs nobody a hand any more, and the scholar's light loses most of its worth.

**The creator said** "one or two maybe at best, if any at all". This keeps to it.

## What an art on a key has to be

Five questions. If one answer is no, it isn't a key.

1. **Would a good player sometimes leave it alone,** though it's ready? If not, the game may as well do it by itself.
2. **Does it cost something you have to earn back,** Balance, Spirit or Health? No waiting times. A clock that runs down in the corner is a rotation with extra steps.
3. **Does it go where you're already steering?** The mouse is busy.
4. **Can everybody near see it?** Then friends can answer to it.
5. **Is it worth a place on six keys** that already hold sword, torch, ember and bow?

## Each area

| Area | Why no key |
| --- | --- |
| **Mauler** | Fury asks whether you dare to stay hurt. That's the decision, and it lasts the whole fight |
| **Fencer** | Answer comes when they miss. Your part is to press at the right moment |
| **Strider** | It's all in where you go |
| **Ranger, Viper** | Aiming is an action already, with the right button. Darts are taken in hand like a bow |
| **Warden** | Knowing isn't doing |
| **Paladin** | Where you stand decides |
| **Lifecaller** | Letting go and pressing again, with your own Health, is the strongest decision in the game. It needs no key |
| **Wayfarer, Conduit** | A bit of this, a bit of that, and no more buttons than others |

**The two to try at the last door**

| | What happens | What it costs | Why somebody would leave it alone |
| --- | --- | --- | --- |
| **The Anchor's shout** | Everything within eight steps turns to you, whoever it was after, for a few breaths | Two swings' worth of Balance, so you stand there with little guard | You get all of it at once |
| **The Beacon's flare** | The whole pool in one burst of warmth, shared among all who stand close | Everything. Your ember is low for a few breaths | Nothing is left for whoever falls next. And in the Blackspruce it can be seen from far away |

*Both are guessed, not measured.* They're a year of play away from anybody, so there's time to try them with real people.

## Taking something in hand

*For the bar on keys 1 to 6, which another session is building. Proposed.*

- **Taking up takes a moment,** 0.6 seconds, in which you don't strike and don't mend. That's about two thirds of a swing. Whoever flicks from sword to torch and back twice in a fight of ten seconds gives away about a quarter of their blows. *Calculated.*
- **Putting away takes none.** An ember has to be gone at once when something comes that is drawn by warmth.
- **Today nothing takes any time,** and it matters little, because a torch in the right hand only puts the sword away in the picture. It starts to matter with real weapons, so it belongs to that build.
- **The light needs no hand and no moment.** That's its worth.
- **Giving up the bow for a second art** is everybody's own choice. Every slot can be changed.

## The strongest build a min-maxer would find

- **A program that presses the key whenever it's ready.** Nothing to gain. What an art costs has to be earned back, and spending it at the wrong moment is worse than not spending it.
- **All the arts of all the areas on six keys.** There are at most four in the game, and [what you hold decides which one works](#the-new-lessons).
- **Flicking weapons for each blow,** the heavy one for the opening and the light one after. The moment of 0.6 seconds costs more than the opening brings. To be checked when weapons exist.

## What it costs to build

- **The bar and the page** are being built by the hotkey session. An entry there asks: does somebody have it, is it on, can it be used now and if not why, and what does pressing do. An art fits in as one more entry and one more order to the server.
- **The moment for changing hands:** a few lines, with the weapons.
- **The light and sitting still:** part F.
- **Shout and flare:** small to middling, not before somebody stands at the last door.

---

# F. First steps to the Moon

*More of a spoiler than anything else on this page. **No page a player reads may explain it.** Not the guide, not What's new, not a tooltip, and not a commit message either.*

## In two minutes

**The way in is Pip's pool, and nobody says so.** Pip keeps moon eggs in it, and says at night: "Look! Look at them! Oh, you should see it from inside the pool. Don't get in the pool."

1. **The way over is made of moonlight.** Faint rocks lie under the water, and only while the moon shines on it. Not by day, not under a new moon. You can go alone.
2. **So you get in the pool,** stand still, and the blue climbs up you. When you step out, you glow for a couple of minutes. When it has worn off you may get in again.
3. **Pip teaches.** Each lesson makes the pool's glow last longer, up to five minutes. Whoever learns this will think that's all there is to it.
4. **With the tenth lesson it's yours.** You light it yourself, anywhere, from a key. The creator calls it **moonlight.**

**It's for anybody who commits to it.** The lesson stands close to the middle and takes nothing away. The price is the [cold](#the-cold).

| | A torch | A Fighter's moonlight, ten lessons | A scholar's, 150 ranks for the Moon |
| --- | --- | --- | --- |
| **Reaches** | 12½ metres | 8 | 11 |
| **Lasts** | for ever | a little over 3 minutes, then about 8 in the dark | 11 minutes, then between 4 and 5 of sitting |
| **Of a night, it's lit** | all of it, unless it rains | three tenths | seven tenths |
| **Hands** | one | none | none |
| **Leaves you** | as you were | cold | cold, and it doesn't matter to them |

*To come, by the creator's word of 24 December: torches will run out after a while, and the Requited will hand out lamps that never do. Beside such a lamp moonlight keeps three things: both hands free, nothing is drawn by it, and it shows what's written in blue. More in [the lore](lore.md), "The free lamps".*

**So torches stay.** And a scholar is somebody else altogether: a deep pool, the art of sitting still, a light that lasts, and eyes for what's written in it.

**For that the cold had to get colder.** *Decided by the creator, 24 December: "Yes, make it colder."* At first it gave you back the Spirit of your first day. Whoever never learned to call Spirit loses nothing by that, and would have light for more than half of every night. Now it's a fifth of a point a second instead of 0.8. *(A quarter was decided, a fifth is built.)*

**On `main`** since then: the way over the water, the pool and Pip's lessons, and moonlight with its cold (0.69). The rocks answer to somebody's own moonlight as well, and carry friends who walk in it (0.74).

## What the creator said

*24 December. Most of it said to the lore session and passed on.*

- "The moonwell might be for a trainer that teaches you to glow blue in dark places, making a torch unnecessary. This will need to go into a spell or ability book that you can assign to hotkeys. But it costs spirit/mana and runs out."
- "Lets spin up a new session to start that with pip's pool. He's the first scholar focused trainer, but creating a scholar light (moonlight?) is pretty close to the center of our class venn diagram, but should require a good 10 ranks or so in order to learn the spell, so something a fighter or healer would have to commit to doing, even if it doesn't pull much ranks the other way. however, it does have the spirit debuff we discussed."
- "We should rebuild that bridge. No need for cooperative platforms. But it requires moonlight... There's some faint rocks under the water creating a path to Pip, but only when there's some moonlight. You can't cross the water there during the day, and you can't cross during a new moon. The rocks remain faint, even during a full moon, but are visible for exploring players."
- "A max of maybe 5 minutes total for the pool effect? The first who train this may think that's all it does, until they get the 10th rank and unlock the spell?"
- **Pip's pool is a secret.** Asked here, and yes.
- Using a scholar's skill leaves the caster [cold](#the-cold). *Accepted with part B.*
- In the Blackspruce the cold light is the only one that doesn't draw what mustn't be named. *Passed on by the lore session.*

Everything else below is proposed.

## Where it is

**Moonpool,** two kilometres up the north beach. Pip and Seren are both on the islet. The two flat stones that used to lie on the shore are gone, as the creator wished (0.68.1).

**The signposts are people, and most of them stand already.**
- Ena, asked where the water comes from: "There's a spring above the lagoon that tastes the same."
- Seren: "If you hear humming, that's Pip, on the hill. Follow the lanterns north. Don't hum back."
- Ula: "I drew the lagoon by day and there was nothing in it. I drew it by night and had to start again." *The lore session's.*
- Pip, at night, as above. And: "When the moon's on the water I can't tell which ones I grew and which ones just came to visit."

**I wouldn't add a single hint.** If in a month nobody has got in, give one line to somebody who saw it happen once: "There was a girl who used to come down from there in the dark without a lamp. You could see her for miles."

## The pool

- **How:** wade in, no torch and no ember in the hand, and stand still for about as long as it takes to get bored. Around twenty breaths. A light somebody else holds nearby spoils it.
- **What you see:** the eggs brighten first. Then the blue comes up from your knees.
- **What you're told:** in the log, "It's cold, and it isn't yours." From Pip, the next time you talk: "I *said* don't. … Well. It likes you. It doesn't like everybody. It didn't like the goose."
- **How long:** two minutes untaught, and twenty seconds more for each lesson, so five after nine. It costs no Spirit and leaves nobody cold.
- **How often:** again as soon as it has worn off.

## Ten lessons

- **Where the lesson stands:** close to the middle, a little towards the Moon. It takes nothing from anybody, and nothing takes it away. It counts for a third of a Moon rank.
- **What it costs:** as much experience as a Fighter of 100 ranks gathers in a quarter of an hour in good company, or in an hour alone. *That's no commitment by itself.*
- **What makes it one is the way.** With four lessons in a book, ten take three visits, and each visit needs a night with a moon. So it's three evenings, on purpose, for something you believe is only a nicer bath. **Keep the book thin.**
- **Nobody says what the tenth will do.** Pip, after the second book: "It stays on you longer. It's getting used to you. I don't know what happens after that. I never needed to know." *Draft.*

## Moonlight

1. **You light it yourself,** a soft blue all round you, from a key. No hand, no moment to take it up, nothing carried.
2. **It works only in the dark.** By day and beside a fire you'd see nothing of it, and it doesn't come.
3. **It spends half a point of Spirit a second** and nothing returns meanwhile. When Spirit is out, it goes out. It takes at least ten to light.
4. **It reaches everybody near.** Friends see by it as they would by a torch. It makes only its owner cold.
5. **It's as bright for a Fighter as for anybody** with the same lessons. *Changed: it used to burn only as bright as you lean.* 8 metres with ten, 10 with 40, 12 with 100, and a torch's 12½ only after about 150. *As built.*
6. **Rain doesn't touch it,** and it draws nothing in the Blackspruce.

**What the cold has to be.** *Calculated for a full pool of 100, which is what everybody has who never trained it.*

| Spirit comes back, while cold | Light | Then dark | Of a night, lit |
| --- | ---: | ---: | ---: |
| 0.8 a second, as it was at first | 3.3 min | 2.1 min | 62% |
| 0.4 | 3.3 | 4.2 | 44% |
| **0.2, as built** *(0.25 was decided)* | 3.3 | 8.3 | **29%** |

With 62% every company would learn it and forget what a torch is. With three tenths it's what you use when both hands are full, when it pours, or when something is out there that you'd rather not light a fire for.

**For a healer** it hardly matters in the next hard fight: begun with a full pool, as many companies come home as with the accepted cold. *Measured, 16 fights each: 44, 63, 75 and 13% at 20, 60, 150 and 400 ranks, against 44, 63, 88 and 13%.* It matters afterwards. In the ten minutes a new healer's 100 Spirit gets 150 more instead of 480, so they have less than half as much to give. That's a real price, and it's meant to be one.

**Three Fighters with ten lessons each** can light a whole night, one after the other. Good. That's three people who came to the pool on three nights each.

## What makes a scholar, then

*Everybody can have moonlight. These four are the scholar's.*

| | Whose lesson | What it does |
| --- | --- | --- |
| **The deep pool** | Seren | Up to four times the Spirit, so 11 minutes of light after 150 ranks and 30 after 1,000 |
| **Sitting still** | somebody new, on the island in the lake by the Refuge | The pool back in 3 to 11 minutes, straight through the cold. Walking about it takes two to four times as long, 11 to 21 minutes. A Fighter who's cold waits eight for 100 points |
| **A wider light** | more from Pip | As far as a torch's after about 150 lessons, never past 14 metres. *As built* |
| **Reading** | nobody | [What's written in it](#what-earns-a-scholar-their-ranks) teaches only somebody who studies the Moon |

The deep pool and sitting still stand at the Moon's corner and pull hard, more than a rank for each. **The path really parts at Seren's,** and not at Pip's.

## The rooms behind the hallway

*The creator, 25 December:* people "deeply devoted to the moon" live in hidden cabins round Longreach and "study in secret", with moon pools all over the place and a leader who glows blue all the time. **Sinners' Refuge.** The story is in [the lore](lore.md), under that name. The land isn't built.

- **The Moon's deepest lessons belong there.** Pip is the door, Seren the hallway, these are the rooms. So no more trainers for the Moon's corner in town, until the creator has said who teaches what there. Seren's deep pool is enough to live on until then. **A session of its own works out the Refuge and the scholars' skills,** on `claude/lore-refuge`, in `docs/longreach.md`.
- **It gives scholars what they lacked:** somewhere to go by day, and people who are awake at night.
- **What scholars learn beyond the light,** *decided by the creator, 28 December. The rules and the places on the chart are proposed:*

| | What it is | Stands at, Earth, Sun, Moon | Who can keep it beside their own |
| --- | --- | --- | --- |
| **Looking at a creature** | Stand still and learn its manner, strength and weaknesses. More with training | .15 .15 .70 | anybody but a pure Fighter or healer |
| **Lending the light** | To one friend, far on to everybody near. It leaves them warm. Only after Pip's tenth | .15 .15 .70 | the same |
| **Finding the fallen** | Your own thread points to their body, faint at first | 0 .50 .50 | **healers as well.** Nobody will want it more |
| **Weather, moon, tides, stars** | A deep path. Perhaps, far on, a hole in the rain | .05 .05 .90 | scholars |
| **Moonveil** | Creatures notice you only from closer by, strong ones care less. It ends when you strike or are bitten, and there's no light under it. Much later one or two friends, never a whole group | .05 .05 .90 | scholars, and whoever stays in the middle |

  **Why the veil stands so far out:** its price is Spirit and the cold, and neither hurts a Fighter. Nearer the middle every Mauler would carry it, to walk past whatever they don't want to meet. Here a lesson takes 1.13 ranks from a pure Fighter or healer and .93 from somebody halfway between them, and nothing from a Traveller. *Whoever is veiled when a creature falls learns nothing from it: decided with the rest, 28 December.*

  *Still open with the creator: hidden luck, and seeing from afar.* All of it in `docs/longreach.md` on `claude/lore-refuge`.
- **Canoes,** "it requires 25 ranks (?) in order to use one". **That lesson stands in the middle of the chart,** a Traveller's skill like finding ways and wading, since anybody may want to cross a lake. *Decided by the creator, 27 December.* So it pulls on nothing, and nothing takes it away. In one skill 25 lessons cost what a Fighter of 200 ranks gathers in about an hour of play in good company.

## The book

The creator wants a book of what you've learned, from which you put things on a key. **The hotkey session has built that page:** it lists what you have and nothing you don't. Moonlight and sitting still are two more entries. The page never says that there might be more.

## Sitting still

[As in part B.](#the-moons-way) From a key and only from a key, so that standing still to look at something never puts you to sleep. You sit, your eyes close, and the screen goes dark but for what you can hear. Any step or bite ends it.

- **Marginally faster,** by the creator's word of 28 December. So it's a rest and not a second healer's way: somebody of 150 ranks sits between 4 and 5 minutes for 11 of light.
- **From somebody new,** "who's on the island in the lake near Sinners Refuge". *Decided by the creator, 28 December.* So it comes late, by canoe or over the ice. *"Yes, late is fine."* Seren doesn't teach it.
- **Until then a scholar has no quick rest.** At 150 ranks they still have light for not quite half of the night:

  | Ranks for the Moon | The light lasts | Then, without sitting | Of a night, lit | Then, sitting | Of a night, lit |
  | ---: | ---: | ---: | ---: | ---: | ---: |
  | 50 | 6 min | 11 min | 35% | 3 min | 67% |
  | 150 | 11 | 13 | **45%** | 4½ | **70%** |
  | 300 | 17 | 15 | 52% | 6½ | 72% |
  | 1,000 | 30 | 21 | 59% | 11 | 73% |

  *Calculated, as the light and the cold are built: ten minutes at 0.2 a second, then 0.8.*
- **It's better with company.** Somebody has to watch. That's worth something to them, too: guarding a sitting scholar could count as [helping](economy.md#who-learns-from-a-kill) does today.

## What earns a scholar their ranks

**1. Rats.** The first few dozen, like everybody. What you need for that counts for no side.

**2. Lighting the way.** When a creature falls in the dark, whoever held the moonlight over the fight learns from it, two thirds of what it would teach them, once for each creature, and never more than one whole lesson together with what they did in the fight. It's the healers' rule for [mending after a fight](#the-rules-exactly), with light for warmth.

- It pays only at night, in caves and under the Blackspruce, only while the light is lit, and only for creatures that still have something to teach.
- **What it comes to,** in the same company and the same hours: *calculated*

| Of the time, it's dark | After 25 hours | After 50 | After 260, a year |
| --- | ---: | ---: | ---: |
| a third: ordinary nights | 122 ranks, a fighter 288 | 182, 427 | 429, 1,002 |
| half: caves, the Blackspruce | 151 | 225 | 529 |
| always | 215 | 319 | 748 |

**3. Finds.** *The lore session has found where, in the story every child knows: "The Moon said nothing. But there was a mark on it that hadn't been there the night before."* There are marks here too, on stones, in cold dots joined by thin lines. They show only in moonlight that somebody carries, and nobody ever says who makes them. More in [the lore](lore.md), "Where it's written down".

- **The first twelve** are the twelve figures of the sky, star for star, each near whoever talks about it without knowing. They can be drawn from the same data as the sky.
- **Each is worth one whole lesson, whatever you know already,** once for each traveller, **and only towards what Pip and Seren teach.** Otherwise a Fighter of 500 with ten lessons of moonlight could pick up twelve dear lessons in a night. Somebody who studies with neither gets the sight and the line in the log.
- **A light spoils it.** The Lantern stands on the stone under Hesk's lamp, and she keeps that one lit. So somebody has to ask her to turn it down.
- **The Two Stones are two marks and one find,** a dot on each of the two tall stones on the islet. Somebody who comes down from the pool with its light still on them walks between them. *That may well be the first one anybody sees.*
- **No list, no count,** not even on the page of abilities.

**4. Not sitting.** Sitting still teaches nothing, or scholars would be found asleep in every tavern.

## Keeping it a discovery

- **The moon is on the chart,** in its corner, with fog before it. *The creator's decision, 25 December.* It has no name there, nothing happens when you point at it, and nothing says how to get there. The pool itself stays a secret.
- **Nothing says "scholar".** Not the ledger, not Bram, not the page of abilities. The first person to use the word is somebody else's friend.
- **Lessons have plain names** in the ledger. They sound like manners.
- **It isn't locked, only unsaid.**
- **Moonlight will become known,** and that's fine. By then it hides something better: that it's only the beginning.

## The strongest build a min-maxer would find

| Tried | What it gives | What stops it |
| --- | --- | --- |
| **Every Fighter takes ten lessons** | Light for a third of a night, both hands free | Nothing, and nothing has to. Torches reach half as far again and never go out |
| **Ten lessons and Seren's deep pool** | Longer light | She pulls more than a rank of fighting for each lesson. And a deeper pool takes longer to fill |
| **Stand in the dark beside a company, lit, and do nothing** | Two thirds of each lesson | You do pay for it in Spirit and in sitting. A healer who only mends does the same. *Watch it* |
| **Two scholars take turns,** one sits while the other shines | Light all night | Nothing. Bravo |
| **A healer with moonlight** | Both, for one fight | The cold |
| **A Fighter who collects the finds** | Twelve lessons of light at most | They count only towards Pip's and Seren's |
| **Sign out to get warm** | | The time left is kept with the traveller |

## What it costs to build

| Piece | Cost | Waits for |
| --- | --- | --- |
| **The rocks, the pool, Pip's lessons** | **Built** | |
| Moonlight on a key, with Spirit and cold | **Built.** The cold gives back 0.2 a second there, where 0.25 was decided: 29% of a night instead of 33 | |
| Seren's deep pool, and sitting still | small to middling: a pose, the dark screen, the return. The second needs the island and a way to it | the Spirit rules, and [the pull](#the-pull-exactly) |
| Learning by lighting | small | moonlight |
| Finds | small for the rule, steady work for the marks | moonlight |

**What the first piece mustn't give away:** that there's a tenth lesson to wait for. If moonlight isn't ready when somebody gets there, Pip has only nine to teach for now.

## What I would challenge

- **A fifth of a point a second is slow.** Somebody who lights it by mistake is without Spirit for ten minutes. For a Fighter that's nothing. For a healer it's an evening's lesson, and Pip has to say so first: "It'll leave you cold. I don't mean a little."
- **Nights are a third of the time.** A scholar by day is a poor fighter with a deep blue bar. [Crafts](#g-crafts) are one answer, all seven of them to a Maker's depth, old stones and maps another.
- **A slow class in a game with few people** may simply have nobody in it. That would be sad and not a failure. The light is still worth meeting.

## How it was measured

- `python3 tools/classes.py moon`, calculated, with the hours of a fighter in a regular three. Nights from `daylight.gd`, a torch from `lamps.gd`.
- **Guessed:** every number of the light. **Nobody has played it.**

---

# G. Crafts

*Written anew on 24 December, around the creator's direction of that evening. It replaces lessons, books and the slower third craft of the first two versions.*

## In two minutes

**The creator's plan holds.** Everybody can learn every craft. You name two as your own, and only those go all the way.

| | Your two | The other five |
| --- | --- | --- |
| Fighters and healers | to **Master** | to a **Hand** |
| Scholars, Travellers and those halfway | to **Master** | to a **Maker**, three quarters of the way |
| A Traveller who becomes a Mauler | stay as they are | go down to a Hand. Nothing is forgotten, and it comes back if they do |

**You get better by doing it.** No lessons, no ledger, nothing from combat. Now and then a line says that something went better than it used to. At a Hand and at a Maker you stop getting better until you've shown a teacher one good piece.

**Not in Pebblewick.** Crafts begin in the further settlements, and not before about 100 ranks.

**How long, if it's to be a grind:** *proposed*

| | Steps of a hundred | Hours of making | At three hours a week | At ten |
| --- | ---: | ---: | --- | --- |
| **Hand** | 50 | 3 | a week | the first evenings |
| **Maker** | 75 | 25 | two months | three weeks |
| **Master** | 100 | 250 | a year and a half | half a year |

So "75%" is three quarters of the *steps* and a tenth of the *work*. RuneScape does the same: its level 75 is 9% of the way to 99.

**The one thing that worries me.** RuneScape's grind works because you click once, and then you chat. Ours are games you play with your hands: a bar takes about a minute of real attention. A Master smith would beat **13,600 bars** that way. Nobody's wrist survives that.

**So I'd do this:** you make one piece by hand, as well as you can. **Then the work goes on by itself for about three minutes,** each piece as good as the one you showed. You stand there and talk. Then you do another by hand. That leaves about 30 pieces by hand in an evening instead of 110, and it keeps both things you asked for: the game in your hands, and the grind.

**The question:** may the work go on by itself for a while after a good piece by hand?

## What the creator said

*24 December, in the evening.*

- "When someone turns toward a specific path, they should lose access to high level crafting except for with two specific crafts they master in."
- "Everyone can learn every craft, but they specify in the interface somehow (2) crafts that are their focus. They can take those crafts to a master level. All other crafts can only be leveled to a journeyman level."
- "For a scholar or middle-aligned traveller, they can take all crafts to an artisan (75%?) level, and 100% for their (2) specified master crafts. If that traveller becomes a mauler after months of training, their artisan crafts are now only accessable at the journeyman level? This impacts recipes, etc."
- "Leveling crafting skills should be grindy and help support the economy somehow, but not from combat ranks. Instead, you increase crafting skills by doing it. No trainers or training ledger, but a vague skill up that you've increased in skill."
- "Maybe after reaching certain thresholds, you do need to visit a trainer to unlock the neck level of crafting for that specific craft, ala world of warcraft. We shouldn't copy their artisan/journeyman lingo exact, etc."
- "Crafting shouldn't be available until players can access the further settlements, definitely not in Pebblewick. Maybe a total rank cap also before they can begin training. After that, it should be GRINDDDYYY. think runescape grindy."
- The day before: build engaging mechanics wherever possible, ["such as a fishing mechanic that's engaging"](crafting/play.md).

Everything below that isn't in these words is proposed.

## The rule, exactly

1. **A craft has a hundred steps, and nobody ever sees them.** Each asks for more work than the last, twice as much every seven or eight steps.
2. **The four names** are those the [crafting plan](crafting/making.md#learning-a-craft) has already, so we need nobody else's: *new to it*, a **Hand** from step 50, a **Maker** from 75, a **Master** at 100.
3. **Your two.** You name them on a page of the interface. Nobody has to choose before it matters: that's when a first craft can go no further.
4. **The other five end where you stand.** At a Maker's 75 for whoever has Earth and Sun about even, and the Moon doesn't count. At a Hand's 50 for whoever leans half or more to one of them. **In between it slides,** so nobody loses a craft overnight. A Warden, who stands a little nearer the middle than other Fighters, gets a few steps more.
5. **Losing it means:** you can't *begin* anything above your ceiling. The recipe stays in your book and looks pale. What's on the bench may be finished, what you've made stays yours, and all of it is back on the day you are.
6. **Changing one of your two** costs a steep fee and four weeks, [as decided on 20 December](crafting-and-equipment.md#focus-rules--traveller-advantage). Without that, anybody could be a Master of seven crafts, two at a time.
7. **Nothing else touches a craft.** It pulls on nothing, dims no ember, and Ommet leaves it alone.

*Calculated: how far the other five go.*

| | At 150 ranks |
| --- | --- |
| Even Fighter, Mauler, Anchor, Ranger, Viper, healer, Beacon, Conduit, a healer with a bow | a Hand, 50 |
| Warden | 54 |
| Paladin, halfway with Mab, Traveller, scholar | a Maker, 75 |

## Getting better

**By making things near your own measure.** What has become easy stops teaching, as with creatures. So a smith doesn't get to Master on nails.

**Half when you finish it, half when it leaves your hands:** when somebody buys it or uses it, a town takes it in, or it goes into a great work. *That was [agreed on 23 December](crafting/README.md#decisions), and it's the answer to "support the economy somehow".* Nobody gets better by filling a chest.

**What you're told.** Never a number, and no bar that fills.
- Early on a line every few minutes. Later about once an evening, or the last steps would be silent for weeks: the hundredth alone is 22 hours.
- **The lines are written,** by the lore session: ten for any craft, two for each of the seven, and those for the thresholds. They're in [the lore](lore.md), "What you notice when you get better at a craft". Beside them: "That went better. You couldn't say why." · "You reached for the right one without looking." · "You've stopped counting." · "Somebody's watching your hands."

**At a Hand and at a Maker you have to go and see somebody.** "You've got as far as you'll get by yourself." The teacher wants **one piece, made by your own hand while they look on.** That's what a masterpiece used to be. If it isn't good enough, you've lost the iron and an evening.

## Grinding that doesn't hurt

*The figures are from the forge and the ash trees as they are built, for the [middling player](crafting/forge.md): a bar in a little over a minute, a tree in fifty seconds.*

| Until Master, one craft | Pieces by hand | In an evening of two hours |
| --- | ---: | ---: |
| Every piece by hand | 13,600 | 110 |
| **One by hand, then three minutes by itself** | 3,700 | **29** |

- **The piece by hand sets the rest.** A fine one gives a run of fine ones, a cracked one gives nothing. So it's worth doing well, and somebody good is quicker without a single bonus.
- **It ends** when you walk off, when the iron runs out, or after three minutes. So nobody gets rich asleep, and a program that presses one key gets nowhere.
- **It's when people talk.** Three smiths at three anvils, for an hour. That may be the best thing about it.
- **It goes with what's agreed:** [the plan](crafting/making.md#keeping-it-from-becoming-a-chore) has batches of five and ten once a pattern is easy. This is the same thought from the first day on.

## What it does for the economy

**More than half of what's made has nowhere to go.** By [the plan's own budget](crafting/trade.md#a-first-budget) the field uses up 31% of all work and the towns 14%. The rest was meant for tools and gear that lasts. With a grind far more is made, and nobody needs four hundred axe heads. So:

1. **Practice is made of things the island eats:** nails, boards, charcoal, rope, salt, soap, lamp oil. Not daggers. Each craft needs one such thing at every depth.
2. **Great works are the big mouth.** In a world of 20 people about 20 hours of work a week are left over. A pier, a road, a palisade can swallow 160 hours in two months, and then it stands there with everybody's name on it. *A grind that builds something.* **A first one waits in the lore,** from the creator's own story: hauling wood to keep Cobb's old fire burning, once the free lamps go dark.
3. **The town's shelf pays less as it fills,** so nobody lives off selling nails to a resident.
4. **Whoever buys their wood gets there sooner.** So somebody who only fells trees can live off those who want to be Masters.

**And there must be enough trees.** The four behind the tavern grow back in ten minutes, which is 24 an hour. That keeps half a woodcutter busy. Cedarhearth will need some forty.

## Who will be a Master, and when

*Simulated: a third of the people make things, chosen without a plan. Of seven crafts, how many have nobody:*

| | No Maker after a year | No Master after a year | after two | after three |
| --- | ---: | ---: | ---: | ---: |
| 10 people, 3 hours a week | 1.3 | 7 | 5.6 | 4.0 |
| 20 people, 3 hours a week | 0.1 | 7 | 4.2 | 1.9 |
| 20 people, 6 hours a week | 0.1 | 4.2 | 1.2 | 0.7 |
| 50 people, 3 hours a week | 0 | 7 | 2.0 | 0.3 |

- **In the first year hardly anybody is a Master,** unless they do little else. Then the first one is somebody everybody knows. I think that's what you want.
- **So nothing the game needs may ask for a Master.** Plate and instruments may. A hauberk and a longbow should need a Maker.

## Where and when it begins

- **Cedarhearth** for wood and stone, **Tamarak** for leather, cloth and the strange jars, **Fort Rostock** for iron. As planned.
- **From about 100 ranks.** That's when [home runs dry and people set out](#everybody-begins-with-rats), and it keeps a second character from being a maker on the first evening. Whoever asks too soon hears, never why: "You've not been anywhere yet. Go and be somewhere, and then come and hold this." *Draft.*
- **What stands in Pebblewick today moves out:** the forge to the fort, *decided,* and the ash trees to Cedarhearth, *as I read "definitely not in Pebblewick".* **Fishing stays,** since it isn't one of the seven and teaches nothing.
- **The cooks** have their guild in Pebblewick's tavern on paper. They keep quiet until somebody has eaten elsewhere, or they move to where the hungry are, the fort. *To be settled when cooking comes up.*

**Until crafts are built, leave all three where they are.** The creator hasn't tried them yet, and they're easier to try near the font. *There's no mine yet.*

## The page

One page in the interface, beside the abilities. Seven rows, and for each a name, a word (*new to it, Hand, Maker, Master*) and a sentence that changes: "There's a good deal you don't see yet." Two places at the top, *Yours*, empty until you fill them. No numbers, no bars. A recipe above your ceiling is there and pale, and says why: "You know how. Your hands are full of something else."

## The strongest build a min-maxer would find

| Tried | What it gives | What stops it |
| --- | --- | --- |
| **All seven to Maker in the middle, then turn Mauler** | Two crafts, like any Mauler | It goes by where you stand today |
| **Change your two every week** | Master of everything, in 1,750 hours | The fee, and four weeks each time |
| **A second character who makes** | Two more crafts | 100 ranks first, 250 hours for each, and [three accounts](crafting/README.md#decisions) behind everything that lasts. *Some will. Let them* |
| **Nails for ever** | Nothing past the first evening | Easy work stops teaching |
| **Give your work to your own second character** for the second half | Half a skill, for free | Only another account counts, or a town |
| **A program that plays** | The three minutes | The piece by hand is different every time, and the server judges it |

## What it costs to build

| Piece | Cost | When |
| --- | --- | --- |
| Skill by doing: a hundred steps, the lines, what teaches | small | with the first real craft |
| **The work goes on by itself** | small to middling, for each craft | the first thing to try |
| The page, and your two | small | with the third craft. Two crafts can't show it |
| Ceilings by where you stand | small. It needs the lean from [the pull](pull.md) | after the pull |
| Teachers and their piece | small, and words | with the first real craft |
| **Things the island eats, and great works** | **the real work.** Without them a grind only makes heaps | before the grind, not after |

**The smallest experiment** costs an hour. When you try the forge, don't stop at one bar. **Make ten.** Then ask yourself whether you'd make fifty more tonight if a friend stood beside you. If the answer is no, the grind has to come from somewhere else than the hands.

## What I would challenge

- **The grind and the hands pull against each other.** Yesterday you asked for crafts that are a game in themselves, today for RuneScape. Both can be had, but only if the hands rest most of the time.
- **250 hours is a guess, and a dial.** One number changes it for everybody. If in doubt begin too long: making it shorter takes nothing from anybody, and making it longer does.
- **Losing five crafts will sting.** A Traveller with months in them turns Mauler and can't begin a cloak any more. So the trainer who pulls should say that as well, before the first lesson: "And you'll put down that needle. I'm not asking."

## How it was measured

- `python3 tools/classes.py crafts`. The hours follow from two numbers there, 250 and 7.6. The worlds are simulated 1,500 times each, seven in ten leaning far out. The split is guessed.
- **Measured before, by those who built them:** a minute for a bar and 50 seconds for a tree, with a simulated middling player.
- **Guessed:** 3, 25 and 250 hours, three minutes, 100 ranks. **Nobody has played it.**

---

# H. Who notices

## In two minutes

**Seven or eight people remark on how you lean, each a few times in a year of play, and always as if it had just struck them.** Since 25 December they aren't the only mirror any more: [the chart](#the-chart-in-the-ledger) shows the place, and they say what it's like to stand there.

**When.** *Hours in a regular group of three.*

| | Somebody of that side notices | Others notice | What it's like |
| --- | --- | --- | --- |
| **First** | in the first hour, about 20 ranks | after about 1 hour, 40 to 50 | "Something's different about you" |
| **Second** | after about 2 hours, 60 to 80 | after 6 to 11, 130 to 170 | They're sure now |
| **Third** | after 12 to 17, 190 to 230 | after 50 to 75, 430 to 540 | They treat you as one |
| **Fourth** | after 80 to 120, 550 to 680 | after 420 to 670, 1,270 to 1,570 | A little in awe, or a little worried |
| **A name** | at the [last door](#all-the-doors) | | "There goes the Mauler" |

**Three rules for what people say:**
1. **You're only told about a side you already lean to.** So nobody is told what's in the fog.
2. **They notice at different times.** Whoever belongs to a side sees it early, the others late. So two people seldom agree, and nobody can count ranks by them.
3. **Once each, and then it's only one of the things they say.** The first time it goes before the gossip. After that it comes up now and then.

**Whoever stands between two sides hears both,** and they contradict each other. Cobb sees a back for carrying wood. Seren asks you to be bright over there. That's right.

**The smallest experiment needs nothing new:** Cobb and Seren, for today's Fighters and healers, three remarks each. Both are in the game, and residents can already say different things to a Fighter and to a healer.

**Decided by the creator, 24 December: yes, Cobb and Seren may begin.** Not built yet.

## The chart in the ledger

*The creator's idea and decision, 25 December. **On `main` since 0.81.** It changes no rule.*

> "How do you feel about having the triangle venn diagram visible inside your training ledger, with an indicator of where you currently reside based on your training."

- **Everybody sees where they lean** "and where they could potentially go. That's not number mini maxing." A page of the ledger, with no numbers.
- **A small triangle beside each lesson,** with the lesson's place in it and yours. *Proposed:* once the pull is there, the further apart the two, the more it takes.
- **The Moon is on it:** "maybe some fog of war or something obscuring it? A clear moon at it's corner though."
- **Class icons only as they're found:** "one of the NPCs who represents that class teaches you about their class."
- **Under a trainer's name** stands what they're an expression of, and pure trainers speak to you by where you stand. *Proposed:* nothing under Pip's and Seren's names that says scholar.
- **The Earth is green.**
- **Six elements lie on the same chart.** The creator's idea, 28 December: [worked out on a page of its own](elements.md). *The chart is decided: "Keep this chart." How it plays isn't.*

**How your spot is worked out.** *Proposed.* By hours, as the doors count them, or the page and the doors would contradict each other. With the weight of 60 ranks in the middle, so that a first lesson doesn't throw anybody into a corner. Without the lessons that belong to nobody: otherwise somebody who trains Health would seem to walk back to the middle, and an Anchor would never get further out than 37% of the way. Without them it's 63%.

**Where the icons go,** as shares of Earth, Sun and Moon. *Calculated with today's caps. Moved a little where three would lie on top of each other.*

| | Earth | Sun | Moon | Who tells you |
| --- | ---: | ---: | ---: | --- |
| Traveller | .33 | .33 | .33 | |
| Fighter | .62 | .19 | .19 | |
| Healer | .19 | .62 | .19 | |
| Mauler | .91 | .05 | .04 | Brunna |
| Anchor | .73 | .17 | .10 | Hale |
| Lifecaller | .05 | .91 | .04 | Hesk |
| Beacon | .04 | .80 | .16 | Oda |
| Wayfarer | .49 | .49 | .02 | Mab |

## What the creator said

- "Training more fully towards one side" changes what some residents say, those who pay attention to the shrines. "A moon shrine attendant might comment about how bright and bolsterous you are as a pure healer." [Decided on 24 December.](decisions.md#24-december--classes-without-a-lock)
- No numbers are ever shown.
- "They don't have clocks or watches, probably."

The words are [the lore session's](lore.md#who-notices-how-you-lean), and those for Cobb, Seren, Marra and Aldous are written, step by step. This part only says when they come and how they are kept.

## The rule, exactly

1. **How far** is what [the doors](#the-rule-exactly-1) measure already: the hours that lie in a direction, and how much of everything that counts lies there. Nothing new has to be worked out.
2. **Four steps:** 25 ranks towards a side and a third of all that counts, 100 and half, 320 and two thirds, 950 and two thirds. *Uneven on purpose.*
3. **Everybody has their own eye.** Whoever belongs to that side notices at 0.6 of the step, everybody else at 1.4.
4. **In the middle** stands somebody who knows as much as a Fighter of 60 ranks, with no more than a quarter of it on any one side. A second step comes at 300. Somebody who has learned next to nothing hears nothing. Nobody looks twice at a newcomer.
5. **It follows you back.** Whoever turns away hears the lower remark again, or the other side's. No memory is needed for that, they simply say what they see. *What a trainer says to somebody who has turned away is [in part D](#the-rule-exactly-1).*
6. **It has to fit the body.** *The creator, about Marra and boots:* "Have to make sure she doesn't do that to a halfling or frock :)" Halflings and Frosk go barefoot, everybody else wears boots. So a line may say whose feet it is for, and there's another for the rest. It goes by the people, never by what's in the satchel: every newcomer is given hide boots there, a Halfling as well. The same goes for hair, beards and tails.
7. **What goes first when you walk up:** that you're badly hurt, that you were here a moment ago, then a new remark about you, then gossip, then anything else.

## Who

*Not everybody. If the whole town said it, it would be a meter after all.*

| Who | Belongs to | State |
| --- | --- | --- |
| **Cobb,** the lighthouse keeper | the Sun | here |
| **Seren,** by the lagoon | the Moon | here |
| **Whoever sweeps the Earth's statue** | the Earth | comes with [going to ground](lore.md#when-nobody-comes) |
| **The Sun's followers** | the Sun | come with their story |
| **Mab,** at the Halfway fire | the middle | here, with the first build |
| **Two who belong to nobody:** Marra, who looks at people's feet, and Aldous, who watches them cross his bridge | none, so the middle eye | here. Their words are written |

- **Trainers aren't among them.** They already say how you're coming along with *them*.
- **Never Pip.** Pip is the way in, and has to know nothing about it.
- **Only when you talk to them, never aloud.** What a resident mutters into the air is heard by everybody nearby, and one remark about the Moon would give it away.

## The name

*Decided so far: people simply start calling you a Mauler. The lore session's rule: people who weren't told say it first, one after the other, and never the trainer.*

1. **Which name.** The [area](#what-makes-each-area-feel-like-itself) whose own art you have put the most hours into. Somebody with no such art is a Fighter, a healer or a Traveller, and that's a fine thing to be.
2. **The first to say it** is whoever you happen to talk to, of those who notice. Then a second, somewhere else. Only after the third does it become gossip that others hear.
3. **The trainer last,** and only when asked: "Is that what they're calling you? I didn't tell them."
4. **It can change.** A Mauler who takes up the shield is called a Mauler for a good while yet. People are slow. *That needs one word in the save: what they call you.*

## A mirror without words

*A suggestion, for later.* The sides could show without anybody saying a thing.
- **The Sun:** your ember burns as bright as you lean. Everybody sees it.
- **The Moon:** nothing, since [moonlight](#moonlight) is for everybody now. A scholar shows by how long it lasts, and that's enough.
- **The Earth has nothing.** It could be your step: a little heavier and duller underfoot the further you go. "You land heavily," says Seren, and she'd be right. It costs one number for each player on the way to the others, and an evening with the footstep sounds.

## The strongest build a min-maxer would find

| Tried | What it gives | What stops it |
| --- | --- | --- |
| **Use the remarks as a meter,** to see whether a door is near | They'd know roughly that they're far out | Each person sees it at a different time, and doors are announced anyway |
| **Read all the lines in the game's files** | The words, but not the Moon's way in: none of them says how | The lines are in the files, like everything residents say. *Whoever digs there has given up being surprised* |
| **Ask a friend who leans to the Moon what they hear** | "You look rested. How? When?" | Nothing. I hope they do |

## For whoever builds it

1. **The words** go into `voices.json`, beside what a resident says to a Fighter or to a healer today:

```json
"greetings": {
  "keeper": {
    "any": ["…"],
    "leaning": {
      "eye": "Sun",
      "Earth": [["…"], ["…"], ["…"], ["…"]],
      "Sun": [["…"], ["…"], ["…"], ["…"]],
      "Moon": [["…"], ["…"]],
      "middle": [["…"], ["…"]]
    }
  }
}
```

   A list for each step, with one line or several. Whoever has fewer steps goes on saying the last one. A line that only fits some is written as `{"for": ["halfling", "thoom"], "say": "…"}`, with the peoples' ids as they are in the files.
2. **One function** beside `ember()` in `wardrobe.gd` says how far somebody leans to each side. The first build and the doors need the same one. The steps stand in `teachers.json`.
3. **`Voices.greeting`** gets some fifteen lines. What has been heard is kept for the session, like everything residents say. So nothing is added to the save except the name.
4. **It is decided on the server.** The client gets the finished sentence, and for the chart one rounded spot, its own.
5. **`content.gd` checks** what it checks for teachers: no digits, and at least one line for each step. *Besides:* no o'clock.
6. **Tests:** a newcomer hears none. Somebody who leans to one side never hears a line about another. A remark comes once before it joins the rest. Nothing is sent to a client but the sentence. Old lines are still said. Nobody barefoot hears about boots, for every people, and `content.gd` refuses a step with nothing left to say to one of them.

**The first experiment, without the pull:** a Fighter counts as leaning to the Earth and a healer to the Sun, with the ranks they have today. No line for the Moon goes in yet, not even in the file.

## What it costs to build

- **The code:** small. A few hours with tests. *Guessed.*
- **The words are the work.** About ten lines for each person: four for their own side, two for each of the others, two for the middle. Eight people make eighty lines, and about half are written. The experiment needs sixteen, four each for a Fighter and a healer from Cobb and from Seren, and they are there.
- **The name:** small, and one more thing in the save. It can wait a year, until somebody gets there.

## What I would challenge

- **Four steps may be one too many.** The last comes after some months. If words are dear, write three, and let the name be the fourth.
- **Is anybody listening?** Most players talk to Cobb once and never again. If nobody has noticed after a few weeks, the remark has to come to the player: somebody calls it out as you pass. For the Moon that can't be done.
- **It mustn't flatter.** Every line should be a little rude or a little puzzled, as they are in the lore's table. The moment they praise you it's a level-up.

## How it was measured

- `python3 tools/classes.py notices`, calculated, with the hours of a fighter in a regular three. A scholar's hours are surely longer: [they learn more slowly](#what-earns-a-scholar-their-ranks).
- **Guessed:** the steps, and the two eyes. **Nobody has played it.**
