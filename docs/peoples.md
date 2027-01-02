# The peoples · creator's spoiler page (0.82, shared worlds since 0.91)

**Spoilers.** What it means to be born a Knott or a Halfling, with the numbers. Players hear it in words, from the seven aboard the Marigold, before they choose.

The numbers live in [peoples.json](../game/data/peoples.json), the seven answers in [voyage.json](../game/data/voyage.json) (`good`). [Decided by the creator](decisions.md#25-december--the-peoples). [How it is built](technical-architecture.md#082--born-to-a-people).

## The rule

1. **Born ranks work like trained ones** and lie on top of them. A Knott with no lessons in Endurance has the Health of somebody with 14.
2. **A shortfall is ranks below nothing.** A Halfling starts eight ranks of Endurance short.
3. **Everybody has as much:** 40 ranks of gifts and 20 of shortfalls, or 20 and none for a Human.
4. **They are outgrown and never taken away.** Every later rank gives a little less, so the gap closes by itself. Nobody's numbers go down by learning.
5. **They never change** what a lesson costs, how creatures judge somebody, what a creature teaches, how sure a hand is against dangerous ones, which way somebody leans or how bright their ember burns.
6. **Quick Spirit is a Healer's own.** Born Flow counts for Healers only, as learned Flow does. So a Minou Fighter has ten ranks that do nothing until they turn.
7. **Less than no Force** means that some blows land and do nothing: "It hardly noticed." Such a blow teaches nothing, but the creature turns on whoever struck it.

## The seven

| | In the files | Gifts | Shortfalls | What they say they're good at |
| --- | --- | --- | --- | --- |
| **Human** | human | 2 each in ten things | none | "A bit of everything. Nobody's ever shouted, 'Quick, fetch a human!' But nobody's ever sent one back." |
| **Halfling** | halfling | Dodge 26, Poise 10, Footwork 4 | Endurance 8, Force 8, Aim 4 | "Not being there when it lands. Don't ask us to knock anything down. And don't get hit. I mean that kindly." |
| **Dwarf** | dwarf | Poise 15, Footwork 15, Endurance 10 | Dodge 14, Spirit 6 | "Standing. You'd be amazed how much of a fight is only standing there longer. We don't duck. It never comes up." |
| **Alder** | elf | Aim 14, Spirit 14, Poise 7, Footwork 3, Mending 2 | Endurance 7, Solace 7, Force 6 | "Seeing it first, and mending it after. We're not made for being hit. We remember every bruise, and who." |
| **Knott** | zo | Force 16, Endurance 14, Renewal 10 | Spirit 12, Dodge 5, Aim 3 | "Lifting. Being hit. Hitting it back. There was a fourth. It is not healing." |
| **Minou** | fen | Dodge 14, Aim 10, Flow 10, Footwork 6 | Endurance 6, Poise 6, Force 4, Solace 4 | "Short bursts. Then a lie-down. I don't miss. I also don't stay." |
| **Frosk** | thoom | Spirit 24, Dodge 10, Renewal 6 | Solace 6, Force 5, Endurance 5, Flow 4 | "Holding a great deal, very still. It takes an age to fill. We're no use in a scuffle." |

## Who is born, and who isn't

**Whoever is here already stays exactly as they are,** to the last number, whatever they look like. *Checked: 1,200 mixtures of training and seventeen travellers of the 0.62 game, each in seven bodies.*

- **Newcomers** are born to their people as they come down the gangway. In the hold, where falling to five rats costs nothing, they fight as whoever they have said they are.
- **Anybody from before** hears once that the Marigold is in. Then they may ask Tarn at the pier: "Could I sail with her again?" He says what it means, and it counts only straight after that. They are aboard, in port, with every door open, and come ashore as whoever they choose, born to that people.

| One more crossing | |
| --- | --- |
| **Keeps** | lessons, materials, practice, path, ember or coal, glints, everything carried, worn and in the sea chest, maps, debts, friends |
| **Changes** | people, face and colours, if they like, and what they are born with. They land rested, at the pier |
| **How often** | once. The captain doesn't pay twice |
| **Who gets weaker by it** | in Health an Alder, a Minou, a Halfling and a Frosk: 15 to 25 on the first day, less the more they have learned |

**In shared worlds since 0.91.** `online` in peoples.json is `true`. With `false`, for the server and every player, nobody new would be born with anything there, the seven wouldn't be asked and Tarn would have nothing to say. Whoever is born by then keeps it.

**The host's `sail NAME`** puts somebody back aboard as often as the host likes. They come ashore born as well, and Tarn doesn't warn them first, so the host should.

**N in solo play** does the same for whoever plays alone.

## A newcomer

*Measured with [peoples.gd](../game/tests/peoples.gd), bots who stand and press, with the captain's dagger, sixty tries.*

| | Health | Balance | Spirit | Blows that count | that count double | One mill rat | Two at once | A bristleback |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| *Born with nothing* | 100 | 100 | 100 | 92% | 0 | 100% | 63% | 100% |
| Human | 106 | 104 | 107 | 93% | 2% | 100% | 97% | 98% |
| Halfling | 75 | 119 | 100 | 77% | 0 | 93% | 20% | 80% |
| Dwarf | 128 | 127 | 78 | 92% | 0 | 100% | 93% | 100% |
| Alder | 78 | 113 | 146 | 89% | 0 | 97% | 23% | 92% |
| Knott | 139 | 100 | 56 | 89% | 16% | 100% | 97% | 100% |
| Minou | 81 | 88 | 100 | 91% | 0 | 100% | 20% | 82% |
| Frosk | 85 | 100 | 177 | 86% | 0 | 98% | 23% | 88% |

## How the gap closes

Fighting alone, ranks spread evenly, beside a Human with the same training. *Three either way is chance, five at 1,000.*

| Ranks trained | Born with nothing | Halfling | Dwarf | Alder | Knott | Minou | Frosk |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | 91% | 71% | 118% | 79% | 122% | 76% | 76% |
| 50 | 94% | 89% | 114% | 88% | 109% | 87% | 87% |
| 300 | 98% | 96% | 110% | 95% | 113% | 96% | 96% |
| 1,000 | 100% | 100% | 99% | 97% | 102% | 101% | 100% |

**The one thing that doesn't close is what somebody never trains.** A Halfling who heals for a year and never touches Force still swings like a Halfling on the first day.

## In company

Two Fighters born with nothing and one of these. How often all came home, of 36 tries. *One time in twelve either way is chance.*

| | As the Healer, four holt hounds, 20 ranks each | As the Healer, three black bristlebacks, 60 | As the third Fighter, the hounds |
| --- | ---: | ---: | ---: |
| *Born with nothing* | 72% | 31% | 64% |
| Human | 78% | 42% | 64% |
| Halfling | 69% | 22% | 50% |
| Dwarf | 72% | 31% | 64% |
| Alder | 81% | **53%** | 50% |
| Knott | 67% | 33% | 61% |
| Minou | 72% | 19% | 50% |
| Frosk | 72% | **47%** | 56% |

**No people is a burden to a group,** and an Alder or a Frosk makes the better Healer in a hard fight.

## Three embers, or two Fighters and a Healer

**[The rule](teachers.md#three-embers-or-two-fighters-and-a-healer) holds for each people:** three Fighters with embers never do better than two and a Healer. *Measured with [embers.gd](../game/tests/embers.gd) `born=zo`, bots, all three of one people and with as many ranks. Learned in an hour by each, twelve dens in a row, twelve tries at 60 ranks and eight at 150. The embers have half their ranks in Tending, or 35% where that did better.*

| All three are | 60 ranks: with a Healer | three embers | 150 ranks: with a Healer | three embers |
| --- | ---: | ---: | ---: | ---: |
| Human | 12,700 ±300 | 3,700 ±220 | 13,900 ±1,010 | 3,300 ±190 |
| Halfling | 12,000 ±590 | 2,900 ±210 | 13,900 ±1,000 | 2,800 ±190 |
| Dwarf | 11,700 ±630 | 3,500 ±200 | 13,800 ±1,000 | 3,100 ±80 |
| Alder | 12,600 ±470 | 3,800 ±170 | 13,900 ±1,010 | 3,100 ±130 |
| **Knott** | 12,600 ±270 | **9,200** ±430 | 13,600 ±1,010 | **5,800** ±430 |
| Minou | 12,000 ±630 | 3,000 ±230 | 13,400 ±1,040 | 2,900 ±190 |
| Frosk | 12,700 ±240 | 5,900 ±400 | 13,700 ±980 | 3,800 ±260 |

- **These are from before 2 January 2027.** An ember that lives on Mab's lessons [does less now](teachers.md#mab-and-a-fighters-ember-080), so they can only have come down. They haven't been measured again.
- **Three Knotts come nearest.** They heal a little by themselves, the embers do the rest, and they hardly ever have to walk home. With their ranks in Tending and Keeping watch, half and half, they learn 10,000 ±410 at 60 ranks and 7,600 ±780 at 150. At 300, against two black bristlebacks, it is 10,600 ±730 against 17,700 ±80, and three without embers learn as much.
- **In a hard fight** from full, three Knotts with embers all came home 24, 12 and 16 times of thirty (60, 150 and 300 ranks), two and a Healer 25, 28 and 30.
- If Knotts turn out too good in play, look at their ten ranks of Renewal first.

## The first evenings, alone

Minutes of hunting until so many ranks. *Bots, one run each. A second run for somebody born with nothing was three minutes off at 60 ranks.*

| | Healer, 20 ranks | 40 | 60 | Fighter, 20 ranks | 40 | 60 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| *Born with nothing* | 24 | 69 | 154 | 38 | 93 | 161 |
| Human | 24 | 67 | 150 | 35 | 86 | 147 |
| Halfling | 25 | 70 | 159 | 39 | 105 | 179 |
| Dwarf | 24 | 68 | 151 | 31 | 77 | 134 |
| Alder | 24 | 69 | 147 | 39 | 102 | 176 |
| Knott | 23 | 66 | 146 | **23** | **62** | **115** |
| Minou | 25 | 70 | 158 | 38 | 102 | 169 |
| Frosk | 25 | 70 | 157 | 38 | 102 | 173 |

- **For a Healer alone it hardly matters** which people they are. They mend themselves cheaply, and choose what they hunt.
- **For a Fighter alone it does.** A Knott reaches 60 ranks in two thirds of a Halfling's time. That is the largest difference anywhere here, and the first thing to look at if it feels unfair. Four ranks less of Force and more of something else would be the smallest change.
- **By the hour it is gone later:** at 1,000 ranks nobody fights more than three in a hundred better or worse than a Human.
