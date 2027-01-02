# Editing the game's words and numbers

Since 0.38a the residents, teachers, items, creatures and names live in plain text files in [game/data](../game/data). Change one in any text editor, save it and press F5. No code is needed.

| File | What it holds |
| --- | --- |
| [names.json](../game/data/names.json) | Display names of places, the regions that rescue messages mention, the peoples and the creatures. Rename a place here and every line that uses it changes. |
| [residents.json](../game/data/residents.json) | Each resident's title, greeting, topics and answers, [who they are and what they wear](art/looks/npcs/README.md#changing-somebodys-look). Where they stand is set by resident markers on the world tiles. `"waiting": true` is for somebody who is made and not in the world yet: a title and a `look`, and nothing else. Take it out when they have a place and something to say. Every word of their name is kept from new travelers by itself. Somebody who plays under that name already keeps it, so look through the server's travelers before you name anybody new. |
| [books.json](../game/data/books.json) | Since 0.125, the books there are to read, on a stand or left lying: their titles, the colour of their boards, how they are held together (`bound`: `boards`, `sewn` or `loose`), how large they are printed (`print`), whether a scholar has to have read them (`scholar`), and every page with its words and pictures. Each page is a list of pieces: `title`, `by`, `head`, `text`, `big`, `part` and `aside` for a play, `reply`, `verse`, `hand` and `sign` for a letter, `item`, `warn`, `picture`, `figure`, `rule` or `space`. `*stars*` slant the words between them. The file begins with what each is for. A page has to fit: `godot --headless -s tests/books.gd` says which is too long, and by how much. |
| [weapons.json](../game/data/weapons.json) | Since 0.76, what is held to fight with: how hard, how often, what it costs, what training it asks for, and what is said of it. How it moves is code (moves.gd) |
| [earth.json](../game/data/earth.json) | Going to ground after a fall: the shrines, what it costs and for how long, and what is said |
| [wisp.json](../game/data/wisp.json) | Getting up as a light after a fall: how fast, how far it sees, how the mist holds it, and what is said |
| [teachers.json](../game/data/teachers.json) | Who teaches what, lessons per set, ledger slots, the Fitness cap, what one rank of each skill adds, (since 0.39) how combat standing is counted and how a kill's teaching fades, and (since 0.40) every teacher's remarks, conditions and caps, raising from a fall and untraining. See [Teachers, skills and remarks](#teachers-skills-and-remarks). |
| [items.json](../game/data/items.json) | Every item's name, slot (since 0.46 also `Hand`, for either hand, and since 0.113 `Tool`, for both, with `kit`, `lent` and `back`), note and colour, since 0.49.1 `"rare": true` for what is [drawn for](decisions.md#0491--the-draw) among those who fought instead of lying in the shared bundle, the starting clothes, `starting_bag` (what a new traveller carries, since 0.46 a torch), what each shop sells and for how much, what Nib pays for goods (including the creatures' drops), since 0.84.1 how many of a good that price is for where it isn’t for one (`lots`), and Orris's first wage. Since 0.47 also how many of a good share a space (`stack`), the bags (`bags`: name, note, spaces up to 30, who sells it, price and any goods it needs) and the first one (`first_bag`). Since 0.73 also the sea chest (`chest`: name, note, spaces up to 42, where it stands, and the ground it is opened from). Since 0.84 also `rods`: better rods than Tarn’s loan, each with its name, note, the `misses` it forgives beyond the loan, who sells it and the price. Since 0.93 also `torches`: who gives one after dark to whoever has none, by resident, and what they say with it. Since 0.92 also goods for a fishing hook (`"hook": true` on an item, `sold` for what the seller says, `stack` for how many share a space if not as many as everything else) and `by_the`: how many a shop hands over at a time for the price. |
| [named.json](../game/data/named.json) | **Spoilers.** Since 0.75, creatures with names: what one leaves and how likely it is, who makes something of it, for what, what that does, and every word said about it. The Bailiff also has his `road` there, as points of [east, north], and how long he `waits` at each end. |
| [creatures.json](../game/data/creatures.json) | Since 0.56, twenty-four kinds of creature (nine in 0.47), each with a habit, a shape, its numbers and two or three variants; and the log's words when one falls. Where they live is set by den markers on the world tiles (since 0.38c). See [Creatures](#creatures). |
| [needs.json](../game/data/needs.json) | Since 0.62, the small things people in Pebblewick are missing: who, what, where it lies or who has it, and every word said about it. See [Small needs](#small-needs). |
| [peoples.json](../game/data/peoples.json) | **Spoilers.** Since 0.82, what each people is born with (`born`), whether shared worlds have births (`online`, since 0.91), the line for a blow with nothing behind it, and what Tarn says about one more crossing. The game refuses the file unless everybody has 40 ranks of gifts and 20 of shortfalls, or 20 and none for a Human. [Measure](peoples.md#how-the-gap-closes) before changing a number. |
| [ember.json](../game/data/ember.json) | **Spoilers.** Since 0.62, how a Traveller becomes a Healer, and since 0.80 how a Fighter comes by an ember: what is said at every step of it, and by whom. `enough` is how many people have to be helped. |

| [loans.json](../game/data/loans.json) | **Spoilers.** Since 0.95, borrowing: how long somebody has it and how long they owe it, how much it is, how many ranks it takes, who teaches it and every word said. `quest`, one for each, says whether it can be earned yet. [What it is](teachers.md#borrowing-from-next-door) |
| [strays.json](../game/data/strays.json) | **Spoilers.** Since 0.96, what a healer does before that: three ways across the land, how near and how dark it has to be, and every word said on them. [What it is](teachers.md#what-a-healer-does-first) |
| [sunfire.json](../game/data/sunfire.json) | **Spoilers.** Since 0.97, the same for a Fighter: where it goes, for how long, and every word said on the way. [What it is](teachers.md#what-a-fighter-does-first) |
| [lucid.json](../game/data/lucid.json) | Since 0.101, friends who walk with you in their sleep: how many (`most`), which milestones open a place more, how long two must have travelled together, how much a friend learns in a day (`a_day`, and since 0.104 never more than `day_most`), how long one who fell stays away, since 0.102 how far off one waits for you and how long and how far one can be led, since 0.104 how long one stays once the friend has signed in (`wakes`, and `wakes_dev` on a development server) and how near the two may come to each other (`both`), and every word said. [What was decided](decisions.md#29-december--fast-asleep) |
| [fallow.json](../game/data/fallow.json) | Since 0.105, the Fallow, where nobody can be dreamt of: where it is (`at`, the same as `FALLOW` in [landscape.py](../tools/penobay/landscape.py)), how much of what somebody did settles while they lie there (`part`), how fast (`a_day`, as a part of what a lucid may learn in a day) and how much can wait for it (`keeps`, in days), how short a day is on a development server (`day_dev`), and every word said. `remarks` are what people say of it once. [What was decided](decisions.md#30-december--lying-fallow) |
| [barley.json](../game/data/barley.json) | **Spoilers.** Since 0.119, the lost barley: who would like the red ones to be fewer (`keeper`), which count and how many (`kind`, `many`), whom one can ask in the village and from how many ranks on they say where to go (`gossip`), and every word said. Since 0.122 also what Corrie asks about the floors (`floors`, each with its region) and about the one at the bottom (`bottom`, with how many lessons the thanks are worth). What the neighbours grumble stands in voices.json. [What was decided](decisions.md#2-january--there-was-a-whole-hill) |
| [ailing.json](../game/data/ailing.json) | **Spoilers.** Since 0.124, which farmers and hunters fall, so that a Healer has somebody to raise: for each of the `people` what Sella says of their light (`word`) and their `falls`, with where (`at`), what they say as they get up (`up`), what they tell of it afterwards (`tale`) and the `way` there from the font. Don't write the ways by hand: [tools/ailing_ways.gd](../tools/ailing_ways.gd) finds them, and has to be run again after changing `at`. `when` has how long a Healer waits (`gap`), how many can lie there at once (`most`), how long before the neighbours come (`stays`, `alone`) and how long the same one is safe (`rests`). `light` is the small light: where it drifts, how far ahead it goes, when it comes back, and its words. Only put somebody here whom nobody needs for anything. [What was decided](decisions.md#2-january--a-hand-in-the-barley) |
| [hearsay.json](../game/data/hearsay.json) | **Spoilers.** Since 0.122, what innkeepers have heard: where it is (`at`, `near`) or whom it is about (`who`), from how many ranks on it is told (`from`), and what each of them says who knows of it. With neither place nor person it is only talk. `kept` is how many stand among the key items. |
| [supper.json](../game/data/supper.json) | Since 0.122, what somebody would like for supper: a person from each of the `tables` every day, which `fish`, and every word said. |
| [classes.json](../game/data/classes.json) | **Spoilers.** Solo play only: [the chart in the ledger](decisions.md#25-december--the-chart-in-the-ledger). The classes, who tells about each and in what words, where their icons stand, what Orla and Tovin say to whoever leans, and how fast the marker moves. |

Each file starts with an `about` line that explains its fields.

## Rules that keep saves working

- The word on the left of each entry (`"quay"`, `"rust"`, `"rat"`) is an internal id. Saves and the server use it. Change the words on the right, never the id.
- Text goes in straight double quotes. Entries are separated by commas, and the last entry in a group has no comma.
- Positions are east and north in metres, as F3 shows them: `[300, 608]` is the font.
- To use a place name in someone's words, write its id from names.json in curly brackets: `Welcome to {tallowquay}.`
- Iri's topic "What makes that red?" starts the madder-root errand. Keep the question; change the answer freely.
- Residents are [eccentric, strange and unhinged on purpose](decisions.md#creator-direction-residents-are-unhinged-on-purpose). Keep prices, warnings and directions clear all the same.
- New skills, new habits, new creature shapes and new clothing styles need a programmer, because the game must be told what they do. The check says so if you try. A new creature kind or variant using an existing habit and shape needs no code (since 0.39).

## When something is wrong

The game won't start the world with a broken file. F5 shows a page that names the file, the entry and the problem, for example:

```
data/items.json, shop "quay" sells "rusty", but there is no item with that id. Did you mean "rust"?
```

The same lines appear in Godot's Errors panel. A server with a broken file prints them and stops instead of opening.

To run the check without starting the game, from the `game` folder:

```sh
godot --headless -s tests/content.gd
```

It ends with `Content failures 0` when every file is fine.

## Creatures

Since 0.39 everything that makes one creature different from another is in creatures.json. **This file is full of spoilers**; the [bestiary](bestiary.md) explains the current creatures for the creator.

Each kind (`"rat"`, `"hound"`, …) has:

| Field | Meaning |
| --- | --- |
| `habit` | How it behaves: `skittish`, `territorial`, `pack`, `ambusher`, `roamer` or `sentinel`, and since 0.48 `herd`, `flock`, `wary`, `prowler`, `guardian`, `stalker`, `lunger` or `lure`, since 0.49 `swarm` (the redjaws), and for the Upper Lakes `trek`, `diver`, `builder`, `romp` and `guest` ([lake_life.gd](../game/lake_life.gd)). `hillwalker`, `torchmoth`, `ashamed` and `bailiff` belong to the loggers' tales ([tall_tales.gd](../game/tall_tales.gd)). The file's `habits` section explains each one and lists its settings in plain words. |
| `shape` | How it is drawn: `rodent`, `weaver` (the bristleback), `hopper`, `crab`, `stoat`, `strider`, `hound` or `mossback`, the wild animals of 0.48, and since 0.77 `lynx`, `gulon`, `newt` or `beetle`, and up the lakes `caribou`, `loon`, `beaver`, `otter`, `camp_jay`, `slantback`, `candle_moth`, `sorry` and `bailiff`. |
| `health` | Hits it takes. |
| `radius`, `hold_off` | Its body for spacing, and how close a traveller can come. |
| `respawn`, `spread` | Seconds before it comes back after falling, and how far from its den. |
| `xp`, `lesson` | The experience a kill gives a fresh traveller, and how much it has to teach on the hidden standing scale ([what a kill teaches](economy.md#039--what-a-kill-teaches)). |
| `drops` | Chance of each item per kill, for example `{"hare_pelt": 0.2}`. |
| `underfoot`, `errand` | Optional. Small enough to slip past a standing traveller; counts for Orris's wage. |
| `range` | Since 0.77. How far from its marker a den may be. While nobody is near, a den moves ([country.gd](../game/country.gd)). 0 keeps it on the marker. |
| `run_speed`, `wind` | Since 0.77, for `territorial`, `pack` and `roamer`. How fast it runs at somebody from further off, and for how many seconds before it has to slow down for breath. `chase_speed` is for the last few steps. A traveller runs at 6.5. |
| `tempers` | Since 0.77. How often it has each temper, compared with the others: `{"steady": 2, "bold": 1}`. The tempers are described in the file's own `tempers` section, where `notice`, `follow`, `wait`, `run` and `wind` multiply the creature's numbers. A variant may have its own. |
| the habit's settings | For example `aggro_radius`, `chase_speed`, `give_up_distance`, `leash`, `damage`, `bite_interval`, `flee_radius`, `call_radius`, `loop_radius`, `watch_radius`. Every distance at which it notices or chases must be under 50 m. |
| `variants` | Two to five variants by id (the redjaws have nine, their castes). The first is the usual one. Each has `weight`, `tint` (a hex colour; `ffffff` leaves the coat alone) and `scale`, and may change any number above or any habit setting, and its drops. Leave a number out to keep the kind's. |

`kill_lines` holds what the log says when a creature falls: `defeat` while it still teaches, `little` when it barely does, `slaughter` when it teaches nothing. Each needs `{name}` and may not contain digits.

In teachers.json, `standing` holds how much each skill counts toward a traveller's hidden combat standing (`weights`, one for every skill), how the weighted ranks become a standing (`scale`, `knee`), how far ahead a friend can be before their blows stop teaching others (`blow_slack`), how saved experience counts (`unspent`, `unspent_split`), how fast teaching fades (`fade_over`), the bonus for creatures above you (`above_per_rank`, `above_most`), when the log says "little left to teach" (`little_below`) and how sharing fades for creatures far above a companion (`share_from`, `share_to`).

`helping` (0.48) holds what a traveller learns by helping in easier country: `part` of what their companion learned, within `near` metres, having mended within `lately` seconds, and the two log lines (no digits). See [who learns from a kill](economy.md#who-learns-from-a-kill).

`titles` (0.68) is what players see in place of a skill's id. Kindling is shown as Open Hand since 0.95. To rename a lesson, change it there and nowhere else: saves, pictures and the rest of the file go by the id.

`spirit` (0.68) holds how much Spirit `returns` a second to anybody untrained and how long it `waits` after use (three seconds at most). `mending` holds how a new Healer mends: `first` Health a second, `spends` Spirit a second until each Health is down to `cheapest`. `own` is the Health a second they mend themselves, before Solace, and `own_spends` the Spirit for each. The skill's numbers under `ranks` are Health a second, added to `first`.

`giving` (0.68) holds what a Healer can still do without Spirit: `least` Health a second for `cost` of their own each, a heartbeat for every `beat` Health that goes, twice as many below `pale` of all they have, and two log lines, `spent` when the hand lets go and `yours` when they begin (no digits). See [giving of yourself](economy.md#giving-of-yourself).

`ember` (0.80) holds how bright somebody's ember burns: the lessons in `halves` that count half as fighting and half as healing, and `raises_from`, the brightness from which it raises anybody. `own` and `own_spends` are a Fighter's numbers for their own wounds, where a Healer has those in `mending`. `faint` and `low` are log lines (no digits). Changing any of it, or Mab's lessons, can make three Fighters with embers better than two and a Healer. [Measure it again](teachers.md#three-embers-or-two-fighters-and-a-healer).

`turning` (after 0.125) holds what a lesson from the other side costs: `rate`, how many old ranks one in the far corner wears away; `from` and `to`, the share of healing at which somebody begins to be a healer and is one altogether, which ember and gifts both go by; `glimmer`, what an ember shows below that; `grasp`, how much of a rank from a Fighters' teacher counts for somebody who is no fighter; `vow`, how many ranks their choice counts for; `little`, the cost under which a lesson is said to wear only a little; and the `words`, without digits. How far apart two lessons are comes from `places`. A teacher of one side needs a line `pulls`, for somebody from the other. [How it works](technical-architecture.md#after-0125--turning)

`mending` also holds what a Healer learns by mending once the creature has fallen: `after`, the part of its lesson (at most 0.9, or it would pay to leave friends hurt), for `within` seconds, and the log line `learned` (no digits). See [mending after the fight](economy.md#what-mending-after-the-fight-teaches).

`landing` (0.48) holds how much harder a dangerous creature is to hit: what everyone starts with (`base`), a Fighter's head start (`fighter`), what a rank of `aim` and `force` adds, the curve (`scale`, `knee`), the gap that costs half of the worst (`half`) and the worst part of swings lost (`most`, at most 0.95). A creature's `lesson` decides how dangerous it is. The other way round, for creatures with a lesson of at most `easy`, a blow of the sword may count double once the hand is `sure_from` above it: half of `sure_most` when it is `sure_half` further on. For a hand weaker than a Fighter's on the first day, `half` is divided by 1 + `weak` × what is missing and `most` rises to `weak_most`, unless a better hand has struck at the creature within five seconds. Between `turns_from` and `turns_to` ranks of somebody who learns healing, what Fitness lends to the hand fades. Whose lesson is whose follows from the `role` of its teachers. What belongs to no path counts only beside healing. See [landing a blow](economy.md#landing-a-blow).

A variant may also have its own `respawn`, as the elder mossback does.

**Add a variant.** Under the kind's `variants`, copy an existing entry and give it a new id, for example `"marsh_hare"`. Change its `tint`, `scale` and any numbers. Add its name under `"creatures"` in names.json: `"marsh_hare": "marsh hare"`. Give it `"weight": 0` if it should appear only where a den asks for it. Press F5.

**Add a kind.** Copy a whole kind with the habit and shape you want, give it a new id and its own first variant (the first variant's id is usually the kind's), and name every variant in names.json. New drops need an entry in items.json first (and a price under Nib's `buys` to make it sellable).

**Dens of the open country** (0.77) are not placed by hand. [prowl.py](../tools/penobay/prowl.py) rolls 1,908 of them from its tables (`NEAR`, `FIRST`, `HUNTERS`, `QUIET`), and `python3 tools/penobay/prowl.py roll`, then `patch`, writes them into the tiles. Bake afterwards. Who suits which distance is in [hunting](hunting.md).

**Move a herd.** [herds.json](../game/data/herds.json) says where the caribou go: `round`, the way they graze about the hills and back to its first point; `way`, from there to the water's edge; `leaves`, the hour they set out; `stays`, how many hours they drink; and `pace`, metres a second. All in dry, open ground. Every caribou den within 900 m of a herd's way belongs to it.

**Add a den.** In a tile, drag in `world/markers/den.tscn` and choose the kind, how many and, optionally, a variant or a mix ([workshop](workshop.md#4-dens-residents-regions-ways-the-font-and-the-arrival-point)).

The check names mistakes in plain words, for example:

```
data/creatures.json, creature "hare": habit "skitish" is not one the game knows (skittish, territorial, pack, ambusher, roamer, sentinel). A new habit needs a programmer. Did you mean "skittish"?
world/tiles/9_8.tscn, den "Hares": variant "jak_hare" should be one of field_hare, dune_hare, jack_hare, or a mix such as "field_hare: 3, jack_hare: 1". Did you mean "jack_hare"?
```

## Teachers, skills and remarks

Since 0.40 teachers.json also holds every teacher's remarks, their condition for teaching, caps, raising and untraining. Spoilers for every teacher are on the creator's [teachers page](teachers.md).

**No code needed:**
- **A new teacher using existing skills.** Add an entry under `"teachers"` with `name`, `role` (`""` for everyone, `"Fighter"` or `"Healer"`), `lessons` per set, `skills` (each existing skill with a short description in their words), `remarks` and `lines`. Add a resident with the same id in residents.json (title, `hello`, `topics`, and a `look`: [how to write one](art/looks/npcs/README.md#changing-somebodys-look)) and drop a resident marker for them on a tile.
- **Remarks.** `remarks` is a list of `[ranks, "words"]`: the remark a traveller hears once they have completed that many ranks with this teacher. Start at 0, use at least four steps that are not all the same size, and never write digits. `lines.fresh` (fresh materials needed) and `lines.done` (nothing more for now) are added after the remark. `lines.gives` (0.80) is what they say as they hand over a set, in place of the usual sentence, and `calls` beside `lessons` is the heading over their lessons in place of "Training". `lines.asks_alone` and `lines.alone` go together: what a Fighter with an ember can ask them, and the answer.
- **Conditions.** `requires` can hold `company` (how many other travellers must stand within 6 m), `standing` (hidden combat standing), `carrying` (an item id that must be in the satchel), or `trained_with` (a teacher id) with `trained_ranks`. A teacher with a condition needs `lines.refuse`: what they say instead of teaching. Don't state the rule in it.
- **The champion (0.48).** `champion` in teachers.json names the resident who makes Fighters and holds his words: the `ranks` a Traveller completes first, `before` a first hunt, `not_yet` after it, the `terms`, the `welcome` and its log line `joined`, a line for a `healer`, `travellers`, a list of `[ranks completed, "words"]` ending at `ranks`, and `grown`, a list of `[combat standing, "words"]` from 0 up that he says to Fighters as they grow. No digits. The `joined` news in voices.json lets other residents mention a new Fighter. `wears` in residents.json dresses a resident in things from items.json; with a `Shirt` they carry a sword as travellers do.
- **Caps.** `caps` gives a skill's most ranks, for example `{"Pathfinding": 6}`.
- **Where a lesson stands.** `places` gives every lesson its shares of Earth, Sun and Moon, adding up to 1, for the [chart](decisions.md#25-december--the-chart-in-the-ledger). `[]` is the middle, for what belongs to everybody. Every lesson somebody teaches needs one.
- **Numbers of a skill.** Under `"ranks"`, what the first rank adds and, for most skills, the `_limit` that later ranks lean toward but never pass ([curve](economy.md#every-rank-helps-each-a-little-less)). Dodge, Force, Fury and Houndlore use their limits too. Aim’s `draw` is how much sooner a rank draws a bow ([trial](decisions.md#056--a-bow-to-try)): at a `draw_limit` of 1, never twice as fast. Under `"standing"`, its weight.
- **Raising and untraining.** `raising` (depths, how fast a fall gets deeper at first (`hurry_minutes`) and after (`then_slower`), Spirit cost, the words to Healer and fallen, and since 0.48 what a raise teaches: `learn_light` is the part of the creature's lesson for a blow no harder than `light`, all of it from `learn_whole`) and `untraining` (who unteaches, the share lost, the price, every line).
- **The ledger words.** The ledger's words (*Fresh materials, Begun, Well along, Last lesson, Spent, Mastered*) are in [wardrobe.gd](../game/wardrobe.gd) `BANDS`; changing how many there are needs a programmer.

**Needs code:** a new skill name (the game must be told what it does), a new kind of condition, a new kind of rank effect, and a new concealed way's behaviour beyond "passable with Pathfinding rank N" (a way marker on a tile needs no code).

**The check** refuses: a skill the game doesn't know, a remark list that doesn't start at 0, has fewer than four steps, has steps all the same size or contains digits, a missing `fresh`, `done` or (with a condition) `refuse` line, an unknown condition, item or teacher in `requires`, a skill with no standing weight, an `untraining` resident who isn't a resident, a missing untraining or raising line, a cap on a skill the teacher doesn't teach, and two teachers teaching the same skill to the same path (the progress words count ranks per teacher, so overlap goes through blends such as Stewardship, Wellspring and Tidewalking instead). Each message names the teacher and the field.

## Residents' days and voices

Since 0.43 two more files shape the residents. Both are checked at start like the rest.

- **routines.json** — `spots` names places as [east, north] in metres. Under `residents`, each person has a list of hours and where they go, earliest first. Leave someone out and they stay at home. A spot must be on open ground that can be walked to. `tests/folk.gd` walks every day and names any that fail. A last `"line"` after a spot's second point seats them there on a keg with a rod, and the float lies on that point. Someone with `stray` wanders with no errand: they end up within that many metres of a spot, stop on the way, change their mind and step round people. Give them many spots, 4 m or more from anybody a traveller talks to. A spot with a second point to look at is stood on exactly, and `"up"` after that point tips their head back. If a bridge lies between the spots, `over` names one in the middle of it.
- **voices.json** — `greetings` by resident, `asides` said to nobody, `exchanges` between two people, and `news` about recent events. A line may be limited to a time of day (dawn, day, dusk, night) or a mood. Spoken bubbles hold 80 characters and the talking panel 200. An aside that is only true at times is `{"say": "...", "when": {...}}`. The note at the top of the file lists what `when` can name, and all of it must be so before the line is said.
- **residents.json**, `"apart": true` — nobody can speak to them, and they don't look round at anyone. They need no `hello` or `topics`. `"sits": true` keeps somebody on the ground, facing what their spot looks at, and `"shivers": true` makes them look cold there. `tests/three.gd` checks the one who does both.

After changing any of them, run `tests/content.gd` and `tests/folk.gd`, and `tests/tibb.gd` for anyone who strays.

## Small needs

Since 0.62. [needs.json](../game/data/needs.json) holds what people in Pebblewick can be missing. **Spoilers.** Players should hear these words, not read them here.

Every day of the world, from midnight to midnight, a lot is drawn, the same for everybody. `each_day` of the people listed are each missing one thing. Nobody is told. They mutter about it, say it when you come by, or answer when asked `question`. There are fourteen people with two things each, so nobody is ever short of somebody to help.

Each person under `residents` has:

| Field | Meaning |
| --- | --- |
| `slips` | Odd things they let out once you have helped them, one each time, in this order, then again from the start. |
| `needs` | The things they can be missing. The two take turns. |

Each need has `thing` (an internal id, used once in the file), `title` (what the satchel calls it), `mutters`, `tell` (their answer when asked), `give` (what you say as you hand it over) and `thanks`. Then one of two kinds:

- **It lies somewhere.** `places`, each `[metres east, metres north, "what they say about where"]`, one of them drawn by lot; `look`, its shape; `color`; and `found`, the line in the log as you pick it up. Shapes: `lump`, `stool`, `spoon`, `cup`, `bundle`, `whistle`, `plumb`, `flag`, `arrow`, `letter`, `lace`, `stick`, `shears`, `pear`.
- **Somebody else has it.** `from`, their id; `ask`, what you say to them once you know; `handed`, what they answer.

`quiet` is Tovin, who never says that he needs anything. Once a traveller has helped people as many times as `after` says, somebody else (`from`) thinks of him. `sits` is how many seconds he sits down for.

The content check tells you when a line is too long to be read. After moving a place, run `tests/needs.gd` from the `game` folder: it walks there from the font, half a metre at a time. `tests/needs_views.gd` takes a picture of every one.

## Guarded gates

Since 0.70 **haul.json** holds Barrow's day: when he leaves, his pace and stops, how many passengers, what raising him teaches a Healer, what he and the others say, and `fort`, how much dearer Oswin gets. In **items.json**, `"use": true` marks a thing that is used up from the satchel.

Since 0.48 **gates.json** holds the bar at Chum's Toll. A gate marker on a tile says where the bar stands and names an entry here.

| Field | Meaning |
| --- | --- |
| `ranks` | How many ranks, over every skill together, a traveller needs to pass freely. Now 500. |
| `toll` | Glints for anyone else, good for one crossing. Now 12. Coming back out is always free. |
| `keeper`, `takes` | Who speaks when a traveller walks up, and which residents take the toll. |
| `judged` | The keeper's opinion of a traveller. Each line applies from that share of the ranks upward: `[0.5, "Better than most…"]` is said from half way. No digits are allowed, because players are never told their ranks. |
| `wave`, `halt`, `paid`, `used`, `ask`, `offer`, `thanks`, `poor` | What is said and shown at each step. `{toll}` becomes the price. |

The server reads its own copy and decides. Changing the file on a client only changes what that player reads.

## The passage

Since 0.58 **voyage.json** holds everything said aboard the Marigold, how many `rats` the captain wants (1 to 12) and what she `pay`s. The `about` line at its top explains each part. `{captain}`, `{rats}` and the like are filled in. Leave `<joke>`, `<people>` and `<who>` where they are: the game fills those. `people` needs all seven, because they are the choices a traveller has. The captain's `sunset` needs four lines, spoken in turn at the rail, and `deck` is the first breath of sea air. What she can be asked stands in three lists: `asks` always, `asks_at_sea` only until she has landed, `asks_in_port` only from then on. Nobody aboard should say what hour it will be on landing: that is the world's own, day or night.

`tests/content.gd` names anything missing. `tests/voyage.gd` plays the crossing.

## The landmark list

Since 0.48 **landmarks.json** is the list that **Go to a place…** on the development panel (Shift+F12) opens in solo play. Each stop is `["what the list says", metres east, metres north]`. Add, move or rename one there. `tests/landmarks.gd` visits every stop and names any that lands in water or against a wall.

## Maps

Since 0.55 **maps.json** holds the parts of the world map a traveller can own.

- **`charts`** — one entry per map: `title`, a short `note`, the `color` it has in `game/art/map/regions.png`, `handed`, what is said as it changes hands, and `ask`, the line under the map that says who has it. One of them has `"start": true`. The others have either a `seller` and a `price`, or `given_by`, the resident whose pay it comes with (only Orris pays anyone so far).
- **`labels`** — names written on the map: a `place` from names.json, `at` in pixels on the painting, and the `chart` it appears with.

**To change what a map uncovers,** repaint `game/art/map/regions.png` in that map’s colour with a hard-edged brush. Anything in no map’s colour stays fog. `python3 tools/atlas.py --regions` draws the whole picture again from the corners in that file, so if you repaint by hand, don’t run it.

**To add a map,** give it an entry with a colour of its own, paint its part in that colour, and write at least one name on it. Any resident can sell it. Nothing else needs changing but the version, because host and players need the same file.

**To move the land under the marker,** change the pairs of points in `tools/atlas.py` (metres east and north, then the pixel on the painting) and run it with Python. It leaves your `regions.png` alone. `tests/atlas.gd` says if the land folds over itself or a label is on the wrong map.

## Online

The server and every client read their own copy of these files. Change them on both sides together, or rebuild the downloads with `sh tools/package.sh` so they match. Back up `world-data` before changing a live server.

## Workshop tiles, regions and residents on tiles

Since 0.38c the whole world is built in Godot ([the world workshop](workshop.md)): the west region around Tallowquay. Three things in these files connect to it:

- **Regions.** A region marker on a tile chooses one entry under `"regions"` in names.json, for example `"kilnside": "in {kilnside}, east in {tallowquay}"`. Add a new one there first, then pick it in the marker's Inspector. Every point on the tiles takes the nearest region marker.
- **Places.** Every place name in the region (the town, its quarters, the farms, the field halves, the river and its crossings, the forest) is one line under `"places"` in names.json. Rename one there and the regions, residents' words and bearings follow.
- **Residents and dens.** A resident marker sets where that resident stands; residents.json entries need no `place` (a `place` is still allowed for someone without a marker). Den markers set where creatures live and how many.

The check also covers the tiles: an unknown creature, resident or region in a marker, a missing font or arrival, and a marker on water are reported with the tile file and the marker's name.

## Props

`game/props/props.json` lists every prop in `game/props`. The game writes it whenever it bakes (F5): one line per prop with

| Field | Meaning | Who writes it |
| --- | --- | --- |
| `id` | Folder and name, for example `rocks/boulder` | The game |
| `path` | The prop's scene or model, from `game/` | The game |
| `footprint` | Blocking circles in metres from the prop's centre: `x` east, `z` south, `r` radius, before the traveller's own width is added | The game, from the base of the model or the prop's Footprint children |
| `footprint_auto` | `true` when the game measured the footprint. `false` (or leaving it out, as a prop library would) keeps the `footprint` as written instead of measuring, for props that are a plain model or scene; a prop made from `props/_template.tscn` uses its Footprint children instead | The game, or a library |
| `walk_through` | Nothing blocks | The game, from the prop's Walk Through tick |
| `triangles` | Size of the model | The game |
| `source` | Where it came from (who made it, which file or pack) | You |
| `licence` | Its terms, for example `CC0` or "Original project work" | You |

The world won't start while a prop has an empty `source` or `licence`. A model dropped straight into `game/props` (a `.glb`) is listed too; giving it a scene (`props/_template.tscn` shows the pattern) lets you set its surface and footprint in the Inspector.

## What is still in code

The scripted replies that change something (choosing a profession, the madder root, Orris's wage, buying and selling), teacher messages from the ledger, and the profession curves for Fighters and Healers. The world itself is built in the [world workshop](workshop.md); the old code-built map was retired in 0.38c.
