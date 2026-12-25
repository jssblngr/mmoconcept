# Building the pull, in small steps

*Plan, 24 December 2026, asked for by the lore session. Nothing here is built. **Spoilers.** What the pull is and why: [Trainers that pull](lore.md#trainers-that-pull) and [part C of the class spec](classes.md#the-pull-exactly).*

## In two minutes

**The pull is the piece everything else stands on, and the only one that touches what people have earned.** So it has to be built so that a mistake can't cost anybody anything.

**The idea that makes it safe: the pull only ever moves experience. It never destroys any.** The game already keeps count of all the experience somebody has ever earned, and refuses a save whose lessons don't add up to it. So a mistake can't hide. If the sum is wrong, nothing is changed and the host gets a line in the log.

**It works.** I wrote the heart of it, about fifty lines, and tried it on the game's own lesson book outside the game. 960 made-up travellers did whatever came to mind: learned from everybody, dropped books, went to Ommet, died, signed out and in. In 350,000 lessons not one point of experience was made or lost, and every save would have opened again. *The first run found a trap that would have locked people out of their characters.* [All the traps](#traps)

**Eight steps, and the first three nobody notices.** After each one the game can stay as it is for as long as you like.

| | Step | What a player notices | Size |
| ---: | --- | --- | --- |
| 1 | Every lesson has its place between Earth, Sun and Moon | nothing | small |
| 2 | The save can hold what the pull needs | nothing | small |
| 3 | The pull itself, switched off. The host can rehearse it | nothing | small |
| 4 | **Switched on in solo play,** with everything the trainers say | Orla teaches a healer | middling |
| 5 | Switched on online | the same, for everybody | small |
| 6 | The doors | "Nearly. Come back when you're closer." | small |
| 7 | What Fighters get from their guild comes from how they lean | next to nothing | middling. It changes fights, so it has to be measured |
| 8 | The pledge is only a welcome | Varn and Sella say something else | small |

**It waits for** Spirit and [the first build](classes.md#the-first-build-mab-and-a-fighters-coal). **The creator tries it at step 4,** before anybody online can.

## How nobody ever loses a rank by mistake

1. **Nothing happens without two yeses.** Whoever would pull says so first, and only then hands over a book. The same two steps as at Ommet's and at the pledge today.
2. **It happens only when you finish a lesson in that book.** Not while you walk, rest, help somebody or study something else. Put the book away, and it stops.
3. **What goes is never gone.** The experience in it is kept, and pays for the new lessons that come with it. Whatever is left over pays for whatever you learn next, whoever teaches it.
4. **The sum is checked after every lesson.** If it's wrong, the lesson counts as if nothing had been pulled, and the host's log says so.
5. **There's a way back for accidents.** When somebody takes a pulling trainer's book, the save keeps a copy of what they knew. With one command the host can put it back. *What they've earned since isn't lost by that:* it becomes saved practice. Players can't do it themselves, or it would be Ommet for nothing.
6. **A copy of the world** is made just before step 5 goes live. The server makes one [every six hours](host-guide.md) anyway.

## The steps

### 1. A place for every lesson

- One line for each skill in `teachers.json`: its share of Earth, Sun and Moon. The places are [in part C](classes.md#everybody-who-teaches). `content.gd` checks that they add up to one.
- One function, `lean()`, says how far somebody leans to each side. The doors, the crafts, [the chart](classes.md#the-chart-in-the-ledger) and [whoever notices](classes.md#h-who-notices) all ask it, and nobody else works it out again.
- **Careful with the ember.** By the places alone, today's healers would find theirs a tenth dimmer overnight, some of them more. Even Reach and Surge stand a little towards the Earth. *So for the ember a lesson counts wholly for the Earth or for the Sun, whichever is nearer, and Mab's half for each.* That's how the first build does it. Hunting lore and the Moon's lessons count for neither. Then nothing a healer can learn today takes any light from them. *Agreed with the lore session.*
- **Tests:** the places add up. A healer of today shines as before, with every lesson they could have.

### 2. The save

- Two new numbers. `kept` is experience taken out and not yet used. `tug` is the part of a rank that's still to come, since one lesson pulls one and a third. And `before`, the copy for accidents.
- **Lessons, saved practice and `kept` together are all somebody ever earned.** That's the sum the archive checks.
- The archive stops refusing a Fighter who knows a healing lesson. *Today it would refuse the whole save.*
- It needs a new save number. An older game leaves such a save alone and doesn't open it, as always. **So steps 2 and 3 should be out for a while before anybody can use them.** Then the version before is still one that can read everything.
- **Tests:** every old save opens and says the same as before. A save with the new numbers survives being written and read.

### 3. The pull, switched off

- The two functions at the top of [tools/pull.gd](../tools/pull.gd) go into the game nearly as they are. They're called where a finished lesson is noted today, in `absorb()`.
- A switch in `teachers.json`, off. Off means that trainers teach whom they teach today.
- **A rehearsal for the host:** `admin rehearse NAME Mending 10` says what ten lessons would do to somebody, and changes nothing. That's how the creator can look at it with real characters before deciding.
- **Tests:** the random travellers above become a suite of the game. With the switch off everything is as before, to the last point.

### 4. On, in solo play

- The switch goes on for solo and development play only. Their saves are separate, so nothing can reach the server.
- **The words** come before the first book, only to somebody who has something to lose. They are [in part C](classes.md#what-they-say).
- **What the log says** when something goes: one quiet line that says how it feels, as "The sword's a little heavier than it was." The lore session has written one for each lesson that can go, under "What you notice when something goes" in [the lore](lore.md). Once for each lesson finished, and not at all when only a part of a rank went.
- **The list of what you know gets shorter** when the last rank of something goes: "You had the trick of that. You can't think how it went."
- **A playtest route:** the solo panel gives you a Fighter of 100. Ask Ena, hear the warning, say yes, finish three lessons. Look at your bars. Go back to Orla.

### 5. On, for everybody

- A copy of the world, then the switch. The host watches the log for the one line that must never come.
- **If something is wrong,** the switch goes off. Nobody gets a new book from the other side, and what people have stays as it is.

### 6. The doors

[As in part D.](classes.md#the-rule-exactly-1) They only ask `lean()`. Nothing is saved.

### 7. What a guild gives

A Fighter swings longer and gets their breath back sooner today, because they are a Fighter. A healer's swing gets heavier as they grow. Both should come from how far somebody leans.
- **By itself, and measured,** since it changes every fight. A pure Fighter and a pure healer must come out exactly as today, at every rank.
- *Still open:* whether somebody half and half may fight about three quarters as well. My recommendation is to leave it.

### 8. The pledge

Varn takes you in, Sella gives you a coal, and neither is for ever. The word "permanent" goes from everything they say. What people call you comes from [how you lean](classes.md#the-name).

## Brief for steps 1 to 3

*For the session that builds them. **Only when the creator says so,** after Mab and a Fighter's coal are on `main`. Three commits, one for each step, and all three may go out together. Nobody may notice anything.*

**Numbers.** On 25 December `claude/lore-spirit` stood at archive 24 and protocol 68, and it goes on. Take the next free one of each, and look first.

### Step 1, places

*Taken on 25 December by the session that builds [the chart in the ledger](classes.md#the-chart-in-the-ledger), on `claude/quirky-fermi-hwn15a`. Look there first. **Built there as a trial,** with the places in `teachers.json`, checked by `content.gd`, and the spot in `lean.gd`. A skill in the middle is written `[]`, and `Training.PLACES` holds only those that lean. *So whoever builds the pull has to read a missing skill as the middle.* `leaning()` is on `claude/lore-spirit` since 0.78 and answers for the ember. It keeps its name and what it says. `lean()` stands beside it, reads the places, and answers for everything else.*

| File | What |
| --- | --- |
| `data/teachers.json` | `"places"`: for each skill that's taught, three shares of Earth, Sun and Moon. Copy them from `PLACES` in [tools/pull.gd](../tools/pull.gd). Two or three sentences in `about` |
| `content.gd` | Every taught skill has a place, no other has one, no share is below nothing, and the three add up to 1 within a hundredth |
| `training.gd` | `places`, and `lean(xp)`: ranks for the Earth, for the Sun and for the Moon, and in all. `strength(on, by)` as in the prototype |
| `wardrobe.gd` | nothing. The ember goes on asking `leaning()` |

**For the ember** a skill counts one rank for whichever of Earth and Sun has the larger share, half for each if they're equal and larger than the Moon's, and nothing if all three are equal, if the Moon's is largest, or if it's in `LORE`. *Wellspring has as much Sun as Moon and counts for the Sun.* A lesson near the middle counts less: twice (1 − three times its smallest share), and never more than one. That changes nothing for today's lessons. It's for Drawing and Throwing, when they come, so that a healer's bow costs them little light.

**Done when** `ember()` gives the same as before for every save in the tests, and exactly 1 for a healer with any mix of what healers can learn today, Houndlore and Tidewalking included.

### Step 2, the save

| Field | What | Written | If it's wrong |
| --- | --- | --- | --- |
| `kept` | whole experience, 0 or more | only when more than 0 | the save is refused, as with `reserve` |
| `tug` | 0 up to, but not, 1 | only when more than 0 | the same |
| `before` | `{"lessons": …, "kept": …, "day": …}`, a copy | only when there is one | it's dropped, and never costs anybody their traveller |

- **The sum in `valid_ledger`** becomes lessons + `reserve` + `kept` = `practice`. For older saves `kept` is 0.
- **From this version on a skill is allowed if anybody teaches it.** Older versions are judged as today, by profession, melted Spirit and Flow included. `limit` and `batch` have to work without a profession as well. Endurance is taught by two people with books of 6 and 8, so allow 8.
- **In `wardrobe.gd`:** read and write the three. `unlearn()` counts `kept` in what it takes its share of, then empties it, `tug` and `before`. `standing()` and `yard_ranks()` count it with `reserve`.
- **Nothing goes to the client.** `view()` stays as it is, and `tests/wire.gd` says so.

**Done when**
- every old save in the tests opens, and written again and read again it says the same,
- a save with all three fields survives the same,
- a Fighter's save with Mending in it opens, and in version 18 is still refused,
- a save whose sum is off by one is refused, whichever part is wrong,
- a spoiled `before` disappears and the traveller stays,
- the game before this one leaves such a save alone and says so.

### Step 3, the pull, switched off

| File | What |
| --- | --- |
| `pull.gd` | new. `lesson_done`, `furthest` and `take` from the prototype |
| `data/teachers.json` | `"across": false`, and `"gone"`: a line for each skill that can go, and one for the last of anything |
| `training.gd` | `teacher(role, skill)` leaves out the role when `across` is on. *That one line is the lock* |
| `wardrobe.gd` | in `absorb()`, after the lesson has been noted: once for each lesson finished by this gain, and only when `across` is on |
| `server/admin.gd` | `rehearse NAME SKILL LESSONS` |

**In `absorb()`, in this order:**
1. Note `lessons`, `materials`, `starts`, `kept` and `tug`.
2. `lesson_done` for each lesson finished.
3. Add it all up. If it isn't `practice`, put back what you noted in 1, and write one line to the host's log: who, which lesson, how much it's off. The player's lesson counts.
4. Close the book if the paid lessons have finished it.
5. `apply_training()`, then cut Health, Balance and Spirit down to what there's room for now.

**What a rehearsal says,** for the host's eyes, so with numbers:

```
> rehearse Mara Mending 10
Mara, Fighter: 100 ranks. Ten lessons in Mending would
  take 13: Force 4, Vanguard 4, Fury 3, Aim 2
  give 13 more: Mending 0 -> 23
  leave 1,840 kept
Nothing was changed.
```

*The numbers in it are made up.* It works on a copy, and on somebody who isn't signed in as well.

**Done when**
- the random travellers of [tools/pull.gd](../tools/pull.gd) are a suite, `tests/pull.gd`, with `across` switched on inside the test only, seeds 1 to 4, in about a minute,
- a Fighter of 100 ends as a healer of 138 after 76 lessons, and one of 1,000 as 1,393 after 751,
- each [trap](#traps) has a test that fails without its remedy,
- with the switch off, a Fighter and a healer who are fed the same thousand kills before and after have the same record to the last point,
- after a rehearsal the record is the same as before,
- a sum made wrong on purpose changes nothing and writes the line.

**Run before and after:** the seven suites, `life.sh`, and `training`, `untraining`, `teachers`, `content`, `wire`, `toll`, `care`, `raising`, `satchel`, then accounts, sharing, select, `shared.sh` and `online.sh`, each with its own storage.

**Not in these three steps:** any word a player can read, any change to who teaches whom, doors, and what guilds give.

## Traps

*Found while trying it. Each needs a test of its own.*

| Trap | What would have happened | What helps |
| --- | --- | --- |
| **A finished book in something that's pulled** | Its lessons fall behind its first page, and the game refuses the whole save. *Found by the random travellers on their first run* | A finished book that has been forgotten back to its first page is thrown away |
| **An open book in something that's pulled** | The same | The book moves back with you. It has as many lessons left as before |
| **A lesson only half done** | A half lesson on top of a lower rank may be worth more than the whole rank | It goes into `kept` along with the rank |
| **The Spirit bar gets shorter** while it's full | More Spirit than there's room for, and the save is refused | Cut Health, Balance and Spirit down to size at once, as Ommet does |
| **`Endurance` and `Poise` fall to nothing** | The archive wants both to be there | They stay, at nothing |
| **One kill finishes two lessons** | Only one would pull | Count them |
| **Lessons everybody has** | Tidewalking stood a little towards the Moon. Every lesson in Force or Mending would have taken a third of a rank of it from people who have it today. *Found on 25 December, by asking where it belongs* | It stands in the middle now. **Before step 4 somebody has to go through every lesson that's taught to all** |
| **Tiny pulls** | Ten lessons of moonlight, worn away in fifty lessons of something else | Less than a quarter of a rank is nothing |
| **Paid lessons pull as well** | One lesson would set off a landslide | Only lessons you earned pull |
| **`kept` is treated as saved practice** | All of it would pour into the new lessons at once | Keep the two apart |
| **Ommet forgets about `kept`** | A way round his price | He takes his part of it as well |
| **Creatures don't see `kept`** | Whoever is turning looks weaker than they are, and everything teaches them more | It counts like saved practice when creatures judge somebody |

## What it does, in numbers

*From the prototype. Someone who trains only at the Sun's corner:*

| A Fighter of | Healing lessons to earn | Then a healer of | The same hours spent healing from the first day |
| ---: | ---: | ---: | --- |
| 100 | 76 | 138 | 135 to 140 |
| 300 | 226 | 417 | 415 to 420 |
| 600 | 451 | 835 | 835 to 840 |
| 1,000 | 751 | 1,393 | 1,390 to 1,395 |

Never ahead, never behind. *The [lore page](lore.md#trainers-that-pull) says 144, 432, 863 and 1,438. That was reckoned in fractions of a rank. This is what the game's own lesson book gives, 3 to 4% lower, and just as fair.*

- **Nobody is turned back at the toll for it.** The number of ranks somebody has grows while they turn and never falls below where they began. *Calculated.*
- **They walk more.** Half of the new lessons are paid for, and they use up the book too. So somebody who is turning needs a new book about twice as often. I'd leave that, and look at it in step 4.

## What I would challenge

- **Eight steps are slow.** Steps 1 to 3 could be one evening's work. I'd still put them out before step 4, and wait a week. It costs nothing, and it's the only way to be sure that every old character opens.
- **Step 7 is tempting to leave out.** Without it a "Fighter" who has turned healer keeps a Fighter's swing, and the pledge still means something in secret. That would be the lock again, only hidden.
- **The host's way back needs a rule for when it's used.** "I didn't read what she said" isn't an accident. *I'd say:* once for each traveller, within a week.

## How it was tried

- `sh tools/pull.sh turn` and `sh tools/pull.sh random 1`, up to 4. They copy the game's scripts into a temporary folder. Run on 0.63.0 and again on the Spirit branch, where Ena teaches Kindling. The lore session ran 720 more travellers. Run again on 25 December on `claude/lore-spirit` 0.78, with Mab's and Pip's lessons and the new places, 960 travellers. No faults. The lesson book is the game's own, and so is the check of the save.
- **Not tried:** anything in play, online, or on a Mac. The clamping of the bars is in the plan and not in the prototype, since there's nobody with bars in it.
