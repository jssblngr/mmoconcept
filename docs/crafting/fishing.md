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
6. **Land it** with **E**, then point inland to keep it or at the water to let it go. A fish you let go is back in half a minute. One you keep is missed for a minute or two.

Whenever a fish is lost, one line says why.

### Who does what

| Kind | A false sign | The real one | How it fights |
| --- | --- | --- | --- |
| **Chub** | The float trembles, two to four times, and stops | It goes under and stays | Short tugs. Forgives nearly everything |
| **Eel** (dark) | The same, slowly | It sinks slowly and stays | Heavy, slow heaves toward a hole in the bank |
| **Mackerel** | The float rocks: something went by | Gone at once | Short darts. Now and then straight at you, and the line goes slack |
| **Pollock** (high water) | The same | Gone at once | Long runs for the nearest post or boat |
| **Flounder** (best on a rising tide) | It shuffles and stops | It sets off and keeps going | Dead weight, one dive, then flat on the bottom until pulled from the side |
| **Brook trout** (behind the rocks) | A ring rises under it | It lifts and lies flat | Upstream, and it jumps. Ease off while it is in the air |

A strike hooks for at least 1.3 s after the real sign, plus the person's delay. It is never chance: `tests/fishing.gd` strikes 144 times at the right and wrong moments and gets the right answer every time.

**On the pier** nothing over about two and a half pounds can be swung up. Walk it along the boards and down to the sand, or a friend standing below presses **E** to lift it out. They need no rod, and the fish stays yours.

**Caught on a post?** The words say so. Give it line for a second and it slips off, or walk until the line is clear.

**Old Arrears** lies off the pier head while the tide is more than a third in. It never takes bread. It takes a small fish you have already hooked there. About two and a half minutes for a simulated angler, runs, sulks and posts included. It can only be let go, and the village talks about it.

## Changed from the design

| Design | Built | Why |
| --- | --- | --- |
| Three waters, three places | Pier and beach are one work | Walking a fish from pier to sand would have counted as walking off, and a friend below couldn't have reached it |
| River at about (2058, 3750) | The **west** bank at (2015, 3764) | On the east bank the nearest rock is over 20 m out. On the west there are three within a cast, and it is 742 m from the start on foot, not 978 |
| Too tight too long, and it parts | Also: holding straight against runs works the hook loose | Without it the best plan was dull. Half strength straight back landed five kinds of six |
| The strain passes when you ease | A frayed line stays frayed a while | Easing off just in time, every time, was as good as turning the fish |
| Pollock goes under the pier | It goes for the posts along the edge, never beneath | Nobody could see the fight. For the same reason fish keep out of the strip the boards hide |
| Around a post: walk round | Or give it line, and it slips off | The words said *ease off* and easing lost the fish |
| Bait is bread | The old one takes small fish instead | It gives it a habit to find out, with no new item |

## Tuning

Everything is under `fishing` in [`making.json`](../../game/data/making.json), explained in its `about`. What to reach for first:

| If | Change |
| --- | --- |
| Fights are too long or short | `turning` (what being turned costs a fish) and `tires`, per kind |
| Fish are too hard to turn | `turns` |
| Lines break too easily | `power` |
| Holding on is too forgiving | `loosens` |
| Bites take too long | `senses` and `comes` |
| Striking feels unfair | `stays` |
| You get out of breath | `effort` |

## Measured

Simulated anglers who see only what is on a screen (`tests/making/anglers.gd`), 800 s a row. *Careful* reads and answers after 0.28 s. *Careless* answers after 0.75 s, pulls straight back with everything, and jumps at a third of the false signs. *Hammering* presses E and pulls without looking.

| Landed (casts) | Careful | Careful, 150 ms | Careless | Careless, 150 ms | Hammering | Cast to hook, s | Fight, s |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Chub | 24 (35) | 28 (36) | 14 (61) | 16 (59) | 0 | 12 | 7 |
| Mackerel | 27 (30) | 24 (28) | 7 (51) | 10 (39) | 0 | 15 | 11 |
| Flounder | 16 (20) | 15 (19) | 7 (35) | 4 (36) | 0 | 16 | 22 |
| Pollock | 8 (12) | 7 (11) | 0 (17) | 0 (8) | 0 | 9 | 92, walk ashore included |
| Brook trout | 13 (28) | 12 (29) | 0 (40) | 0 (43) | 0 | 13 | 20 |
| Eel | 11 (27) | 10 (24) | 1 (53) | 3 (46) | 0 | 11 | 27 |
| **All** | **99** | **96** | **29** | **33** | **0** | | |

Careful lands 3.4 times as many as careless and loses 3% at 150 ms. One kind at a time is 1.7 times at the least (chub) and at 150 ms at most 13% down (pollock, one fish of eight; mackerel 11%). Careful hands land every fish they hook here because they never misread the screen. A person will. These rows have only one kind in the water. In the real water, at five hours of the day, a careful angler hooks something 9 to 12 s after the cast, 20 at the longest.

**Trying to beat it**, 600 s each, with careful hands for everything but the fight. Landed of those hooked:

| | Straight back, half strength | Straight back, letting go when it sings | Halfway across |
| --- | --- | --- | --- |
| Chub | 19 of 19 | 20 of 21 | 19 of 20 |
| Mackerel | 8 of 22 | 3 of 24 | 9 of 25 |
| Flounder | 8 of 12 | 7 of 14 | 12 of 12 |
| Pollock | 0 of 13 | 0 of 12 | 0 of 5 |
| Brook trout | 2 of 12 | 0 of 14 | 5 of 11 |
| Eel | 0 of 13 | 1 of 15 | 1 of 15 |

Always across and never pulling land nothing. Dull pulling still works on **chub**, on purpose, as it's everybody's first fish, and mostly on **flounder**, which hardly run, though it takes a third longer. Striking at every twitch hooks no chub, eel, mackerel or flounder. It costs little with pollock and trout, which often give no false sign.

| | |
| --- | --- |
| Message | Bytes in the middle of the range, and at most, with eleven fish showing: one line out 80 and 107, two 126 and 153, three 168 and 195, four 205 and 241 |
| Server | 0.18 to 0.27 ms a tick with six people fighting in one water at once. With two, 0.13 ms (0.19 at the 95th percentile), where the example post with two at it takes 0.003. Most of that is the fish and the line against the posts |
| Drawing | 3 to 5 extra draw calls with a line out, 0.12 to 0.23 ms of script a frame on the machine here. No lights, no shadows |

## Tested

Linux, Godot 4.7.2.

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/fishing.gd   # from game/. Parts: -- takes old measure cheats
sh tools/fishing.sh                                # a real server and two clients
NETEM="75 20 0.03" sh tools/fishing.sh             # and over a poor connection
```

To watch a catch, by a simulated hand on the real cursor and **E**, with sound ([films](hands.md#films)). `fish` leaves one kind in the water, and `fish=old` puts a mackerel on for the old one to take:

```sh
sh tools/film.sh /tmp/trout.avi work=aroo_rocks mind=fishers fish=trout hour=15 view=0 seconds=44
```

| | |
| --- | --- |
| Before and after | The seven core suites, `content`, `life.sh`, `shared.sh`: passed |
| After | `tests/fishing.gd`, `hands` with `SLOW=1`, `folk`, `satchel`, `training`, `fishing.sh`, and `fishing.sh` with 75 to 95 ms each way and 3% lost: passed |
| `tests/hands.gd` | Passes but for *under 0.3 ms a tick*, which fails on this machine without fishing too (0.59 ms before, 0.39 after). `SLOW=1` lets it pass |
| With the new water | Merged in a scratch copy with `claude/awesome-heisenberg-bcl8bh` at 528ca61 and filmed: float, line, fish and wakes read as well or better. No suites were run on that merge |

`tests/hands.gd` and `tests/folk.gd` each had a check that assumed no activity has news of its own. Both now allow for it.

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
