# M1 · Fishing

*Built 23 December 2026 from [the design](play.md#fishing) and [the build spec](build.md#m1--fishing). Not played by the creator yet. **Spoilers.** [Back to the overview](README.md).*

Six kinds of fish, one old one, three waters. Tarn lends the rod, Nib buys the fish.

![A mackerel from cast to landing](../art/making/fishing_catch.jpg)

| At night, an eel | Something enormous wants your fish | Seen from 17 metres away |
| --- | --- | --- |
| ![](../art/making/fishing_night.jpg) | ![](../art/making/fishing_old.jpg) | ![](../art/making/fishing_far.jpg) |

## How it plays

**One rule: the fish goes where you pull, and you can only pull.** Pointing at the fish gives it line. Everything else follows from that.

1. **Look.** Dark shapes are fish that can be caught. Walk up to them: running, wading and torchlight frighten them off for half a minute or more, and a float on the head does too.
2. **Cast.** A small ring shows where the line would land. **E.** It never lands where the pier would hide it.
3. **Wait, but not idly.** The fish comes over where you can see it. Pointing back toward yourself draws the bait along: mackerel, pollock and flounder like that, trout and eels turn away.
4. **Strike** with **E** when the float does the one thing it can't take back (below).
5. **Fight.**
   - *It's coming:* point back and pull it in.
   - *It's about to run:* a white wave swells at its nose, on the side it is going to. You have about a second.
   - *It's running:* **point across its path.** It comes round with a swirl, tires, and is easy to lead for a moment.
   - Straight against a run is the wrong answer three times over: the line frays and parts, the hook works loose, and your Balance goes.
   - Brought near, a fresh fish bolts. A tired one lies there, and **E** lands it.
   - *It can't come any nearer:* the sand or the boards hold it. Go to it. Pulling costs nothing meanwhile.
6. **Land it** with **E**, then point inland to keep it or at the water to let it go. A fish you let go is back in half a minute. One you keep is missed for a minute or two.

Whenever a fish is lost, one line says why.

### Who does what

| Kind | A false sign | The real one | How it fights |
| --- | --- | --- | --- |
| **Chub** | The float trembles, two to four times, and stops | It goes under and stays | Short tugs. Forgives nearly everything |
| **Eel** (dark) | The same, slowly | It sinks slowly and stays | Heavy, slow heaves toward a hole in the bank |
| **Mackerel** | The float rocks: something went by | Gone at once | Short darts. Now and then straight at you, and the line goes slack |
| **Pollock** (high water) | The same | Gone at once | Long runs, for open water and then for the nearest post or boat |
| **Flounder** (best on a rising tide) | It shuffles and stops | It sets off and keeps going | Dead weight. Brought near it dives and lies flat on the bottom until pulled from the side, usually twice |
| **Brook trout** (behind the rocks) | A ring rises under it | It lifts and lies flat | Upstream, and it jumps. Ease off while it is in the air |

A strike hooks for at least 1.3 s after the real sign, plus the person's delay. It is never chance: `tests/fishing.gd` strikes 144 times at the right and wrong moments and gets the right answer every time.

**On the pier** nothing over about two and a half pounds can be swung up. Walk it along the boards and down to the sand, or a friend standing below presses **E** to lift it out. They need no rod, and the fish stays yours.

**Caught on a post?** The words say so. Give it line for a second and it slips off, or walk until the line is clear.

**Old Arrears** lies off the pier head while the tide is more than a third in. It never takes bread. It takes a small fish you have already hooked there. When it has seen who has it, it **goes**: 7 to 9 m straight out to open water, the line near its end and the angler dragged after it. There is no turning that, only leaning across it. Then it has to be won back, with a spell flat on the bottom or a try for a post on the way, and brought near it goes again, two or three times in all. A simulated careful angler takes 2 to 3 minutes, the walk to the sand included. A careless one loses it on the first run. It can only be let go, and the village talks about it.

## Changed from the design

| Design | Built | Why |
| --- | --- | --- |
| Three waters, three places | Pier and beach are one work | Walking a fish from pier to sand would have counted as walking off, and a friend below couldn't have reached it |
| River at about (2058, 3750) | The **west** bank at (2015, 3764) | On the east bank the nearest rock is over 20 m out. On the west there are three within a cast, and it is 742 m from the start on foot, not 978 |
| Too tight too long, and it parts | Also: holding straight against runs works the hook loose, and turning the fish sets it again | Without it the best plan was dull. Half strength straight back landed five kinds of six. Setting it again forgives somebody who was slow but got there |
| The strain passes when you ease | A frayed line stays frayed a while | Easing off just in time, every time, was as good as turning the fish |
| Pollock goes under the pier | It goes for the posts along the edge, never beneath | Nobody could see the fight. For the same reason fish keep out of the strip the boards hide |
| Around a post: walk round | Or give it line, and it slips off | The words said *ease off* and easing lost the fish |
| A fish is brought in and landed | Brought near it bolts, or it is tired enough to land | Films showed a flounder lying at the angler's feet for eight seconds while the words said *pull it in* and Balance ran out |
| The old one takes three minutes and pulls you down the beach | Runs look for open water first | The old one circled within 3 m of the boards and its runs often ended against them |
| Too tight, and it parts | The reel slips first | There is always a second or two to let go in, and longest when the old one sets off |
| Bait is bread | The old one takes small fish instead | It gives it a habit to find out, with no new item |

## Tuning

Everything is under `fishing` in [`making.json`](../../game/data/making.json), explained in its `about`. What to reach for first:

| If | Change |
| --- | --- |
| Fights are too long or short | `turning` (what being turned costs a fish) and `tires`, per kind |
| Fish are too hard to turn | `turns` |
| Lines break too easily | `power` |
| Holding on is too forgiving | `loosens` up, or `sets` down |
| Bites take too long | `senses` and `comes` |
| Striking feels unfair | `stays` |
| You get out of breath | `effort` |

## Measured

Simulated anglers who see only what is on a screen (`tests/making/anglers.gd`), 800 s a row. *Careful* reads and answers after 0.28 s. *Careless* answers after 0.75 s, pulls straight back with everything, and jumps at a third of the false signs. *Hammering* presses E and pulls without looking.

| Landed (casts) | Careful | Careful, 150 ms | Middling | Middling, 150 ms | Careless | Careless, 150 ms | Cast to hook, s | Fight, careful and middling, s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Chub | 28 (36) | 27 (34) | 23 (32) | 24 (33) | 11 (64) | 14 (60) | 12 | 7, 9 |
| Mackerel | 27 (30) | 25 (28) | 18 (30) | 16 (30) | 10 (48) | 12 (42) | 15 | 11, 13 |
| Flounder | 23 (27) | 23 (26) | 20 (24) | 20 (24) | 12 (38) | 13 (33) | 16 | 12, 15 |
| Pollock | 8 (10) | 6 (10) | 4 (10) | 5 (9) | 0 (48) | 0 (42) | 10 | 69, 113, walk ashore included |
| Brook trout | 15 (30) | 15 (28) | 9 (28) | 8 (27) | 2 (40) | 6 (39) | 11 | 16, 23 |
| Eel | 12 (30) | 11 (29) | 12 (25) | 9 (27) | 3 (46) | 2 (48) | 11 | 20, 26 |
| **All** | **113** | **107** | **86** | **82** | **38** | **47** | | |

*Middling* is the best guess at somebody's first evening: the right idea, answered after half a second, up to 25 degrees off, and surprised by every run for a second. Of those hooked and played out it lands 88% of the chub, 69% of the mackerel, 100% of the flounder, 67% of the pollock, 69% of the trout and 100% of the eels. It lands Old Arrears too, eight times in eight.

Hammering lands nothing, because it never lets a bait lie. Careful lands 3 times as many as careless, 2.3 times when both have the delay, and loses 5% at 150 ms. The narrowest is flounder, 1.8 times. **Pollock misses the target of losing no more than a tenth:** 8 to 6 here. None that were played out got away, but each took longer. Careful hands land every fish they hook here because they never misread the screen. A person will. These rows have only one kind in the water. In the real water, at five hours of the day, a careful angler hooks something 9 to 12 s after the cast, 20 at the longest.

**Trying to beat it**, 800 s each, with careful hands for everything but the fight. Landed of those played out:

| | Straight back, half strength | Straight back, letting go when it sings | Halfway across |
| --- | --- | --- | --- |
| Chub | 24 of 28 | 27 of 29 | 27 of 29 |
| Mackerel | 11 of 27 | 21 of 28 | 19 of 30 |
| Flounder | 16 of 16 | 20 of 20 | 22 of 22 |
| Pollock | 0 of 12 | 0 of 14 | 0 of 24 |
| Brook trout | 8 of 14 | 3 of 17 | 3 of 19 |
| Eel | 0 of 14 | 3 of 14 | 5 of 11 |

Always across and never pulling land nothing. Dull pulling works on **chub** and **flounder** on purpose: they are the fish for a first evening. With a flounder it takes up to twice as long as careful hands do. Pulling with everything and letting go as the line sings is close to playing properly, and lands three mackerel in four. Striking at every twitch hooks no chub, eel, mackerel or flounder. It costs little with pollock and trout, which often give no false sign.

**The words are true.** In over a hundred fights by three sorts of angler no fish lay within reach, not to be landed, while the words said *pull it in* or *it's tiring* for more than 0.3 s (`-- feet` in the suite, which fails at 2 s).

| | |
| --- | --- |
| Message | Bytes in the middle of the range, and at most, with eleven fish showing: one line out 80 and 107, two 126 and 153, three 159 to 168 and 195, four 205 to 214 and 241 |
| Server | 0.18 to 0.30 ms a tick with six people fighting in one water at once (0.43 at the worst 95th percentile). With two, 0.09 to 0.14 ms (0.12 to 0.21), where the example post with two at it takes 0.003. Most of that is the fish and the line against the posts |
| Drawing | 3 to 5 extra draw calls with a line out, 0.12 to 0.23 ms of script a frame on the machine here. No lights, no shadows |

## Tested

Linux, Godot 4.7.2.

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/fishing.gd   # from game/. Parts: -- takes feet old measure cheats
sh tools/fishing.sh                                # a real server and two clients
NETEM="75 20 0.03" sh tools/fishing.sh             # and over a poor connection
```

To watch a catch, by a simulated hand on the real cursor and **E**, with sound ([films](hands.md#films)). `fish` leaves one kind in the water, and `fish=old` puts a mackerel on for the old one to take:

```sh
sh tools/film.sh /tmp/trout.avi work=aroo_rocks mind=fishers fish=trout hour=15 view=0 seconds=44
```

| | |
| --- | --- |
| On `main` at 0.53.0 merged in | The seven core suites, `content`, `hands` with `SLOW=1`, `folk`, `satchel`, `training`, `life.sh`, `shared.sh`, `fishing.sh`, and `fishing.sh` with 75 to 95 ms each way and 3% lost: passed |
| After that | One line of words and the prompt for a fish too heavy to lift changed. `tests/fishing.gd` without its tables, `content` and `fishing.sh` passed again |
| Films, a frame a second looked at | By day a flounder from cast to landing, a mackerel lost and another hooked by the middling angler, the old one from the theft to the sand (a frame each three seconds). By night an eel to its landing. Earlier, chub and trout by day |
| With the new water | An earlier state, merged in a scratch copy with `claude/awesome-heisenberg-bcl8bh` at 528ca61 and photographed: float, line, fish and wakes read as well or better. No suites were run on that merge |

`tests/folk.gd` had a check that assumed no activity has news of its own. It now allows for it.

**Not tested:** anything on a Mac. Whether it is fun. A real hand on a trackpad. The sounds, which nobody has heard: they were made in code and only checked for running. More than two real clients at once.

## Missing, or weak

- **The pier is the hardest water to read.** Posts, boats and rope share the screen with the fight. The beach is the place to start.
- **The far side of the pier** is a little detached: the fish keeps 2.5 m off so that the boards don't hide it.
- Old Arrears "a little wiser each time" isn't built. It is the same fish every time.
- Crossing lines do nothing to each other, so that nobody can spoil a stranger's fish.
- Two shoals of decoration drawn by the new water (`fish.gd` on its branch) live in these waters too. They are much smaller and lighter, and can be told apart. `Fishing.fished(point)` says where to leave room.

## Mac route

Solo, F5, about eight minutes, two more for the river. F3 shows the coordinates. On foot from the font at (1440, 3936) the pier is due **west**: straight along to its foot at (1328, 3928), about 110 m. The beach is on your right as you reach it.

1. **Tarn**, by the pier at (1333, 3930) or walking up and down it. *May I borrow a rod?* Ask *What's biting?* as well.
2. **The beach**, about (1315, 3944), just north of the pier. Walk the last ten metres slowly. Can you see fish before you cast? **E**, point at the water, **E**.
3. Land **one flounder or mackerel**. Try pulling across a run, then on the next one pull straight against it. Is the difference obvious?
4. **The pier**, (1300, 3926), best near three o'clock on the world's clock. Hook a pollock on the south side and walk it back to the sand.
5. **The pier head**, (1289, 3930), at the same hour. Hook something small there and see what comes.
6. Turn the view with **V** during a fight. Can you still tell where it is going?
7. **At night**, if you have time: the river at (2015, 3764), for eels. On foot from the font it is about 740 m: east along the road past (1800, 3938), then southeast by (1920, 3858) and (1980, 3798) to the bank. `godot -- --work=aroo_rocks hour=22` starts there, but ask Tarn for the rod first.

The question that matters: **would you do it a tenth time if you didn't need the fish?**
