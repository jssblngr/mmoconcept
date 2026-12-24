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
- One function, `lean()`, says how far somebody leans to each side. The ember, the doors, the crafts and [whoever notices](classes.md#h-who-notices) all ask it, and nobody else works it out again.
- **Careful with the ember.** If every lesson counted, today's healers who learned from Grell or Seren would find theirs a tenth dimmer overnight, and new ones by far more. *Proposed:* for the ember only the tug between Earth and Sun counts, and hunting lore counts for neither. Then no healer who exists today loses anything. *Calculated.*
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
- **What the log says** when something goes: a word for what it was and never which side, as "Your sword arm feels a little further off." *Draft, for the lore session.* Once for each lesson, and not at all when only a part of a rank went.
- **The list of what you know gets shorter** when the last rank of something goes. That's right, and it should be seen.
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
| **Paid lessons pull as well** | One lesson would set off a landslide | Only lessons you earned pull |
| **`kept` is treated as saved practice** | All of it would pour into the new lessons at once | Keep the two apart |
| **Ommet forgets about `kept`** | A way round his price | He takes his part of it as well |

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

- `sh tools/pull.sh turn` and `sh tools/pull.sh random 1`, up to 4. They copy the game's scripts of 0.63.0 into a temporary folder. The lesson book is the game's own, and so is the check of the save.
- **Not tried:** anything in play, online, or on a Mac. The clamping of the bars is in the plan and not in the prototype, since there's nobody with bars in it.
