# M1 · Fishing

*Built 23 December 2026, made much simpler on 25 December after the creator played it, and given the ring and eight directions on 2 January 2027. [Back to the overview](README.md). The creator has played it on a Mac as it was before that: left and right "felt good", and with skill and the rod "it's good enough to work on progression with". **The ring and the eight ways haven't been tried on a Mac yet.***

**Creator direction, 25 December.** "It's a neat system, but a little too clunky and cumbersome. I'd like some interaction, but simple. think FFXI (left, right, left, right, caught... and depends on your fishing skill if you catch the level of fish on your line), or even a stardew valley style system." And: "Both systems should depend on your fishing ability, and fishing gear could make a difference as well (rods, lures, or bait)". They will try left and right first. A Stardew-style meter stays open.

**Creator direction, 2 January.** "once you hook a fish, your cursor is usually outside of the center of your character. It's a quick thing to fix but feels off." So: "instead of pushing E to hook a fish, you had to put your cursor on top of your character, inside of a ring or something that would fill over a second or so that "hooks" the fish and then starts the mini game with your cursor in the correct position". And "more random directions to make it just marginally more challenging": "up, down, left, right, and diagonal, with the direction being random until the fish is caught".

![The ring fills, and then the fish pulls one of eight ways](../art/making/fishing_ring.jpg)

## How it plays

1. **Cast** with **E**. A ring shows where it lands. Pointed at dry land, it goes to the nearest water instead.
2. **Wait.** A fish comes over. The float shivers, then goes under and stays there: *Bite!*
3. **Hook it.** A ring stands round your middle. Put the cursor in it and keep it there. It fills in just under a second, and the fish is on. Slip out and it runs back. Leave it alone for two and a half seconds and the fish goes, but the float is still out for the next one.
4. **Follow the arrows.** An arrow stands up, down, left, right or in between. Move the cursor that way. The next pull is always another way, drawn by lot. A bead goes green for every one you answer.
5. **Caught.** It goes into the satchel by itself. **E** casts again.

- **The fish goes where the arrow points,** so you can watch the water instead.
- **Arrow keys** work as well, two at once for the slanting ones. With no key down you are in the ring.
- **A click doesn't walk you off** while a fish bites or is on the line. **Esc** stops.
- **A cursor that rests on you while you wait** hooks the fish by itself. It is the calm way to fish, and saves the third of a second it takes to notice.
- **Stirring in circles catches nothing.** You have to stop on the right way for a fifth of a second.

Miss a pull and the line frays. Three misses and the fish is gone.

| Fish | Pulls | Seconds for each |
| --- | --- | --- |
| Chub | 4 | 2.25 |
| Mackerel | 4 | 1.85 |
| Flounder (best on a rising tide) | 5 | 2.15 |
| Brook trout | 5 | 1.8 |
| Eel (at night) | 6 | 2.05 |
| Pollock (high water) | 7 | 1.85 |
| Old Arrears | 14, and four misses | 1.8 |

**Each pull stays open about half a second longer than it did.** One of eight takes longer to read than one of two, and the cursor has farther to go. With a quarter of a second more a slow simulated player still lost one fish in three, where it had been one in sixteen. That isn't "marginally". [Measured](#measured)

**Old Arrears** still lies off the pier head at high water and takes a small fish you have hooked there. He can only be let go.

**Gone:** pulling against tension, slack, posts and worn hooks, four kinds of bite, drawing the bait, fish that run from footsteps and torches, walking a heavy fish ashore, a friend lifting it out, and keeping or letting go.

## Skill, and a better rod

*Built 25 December 2026 for 0.84. Not yet played on a Mac.*

**Creator direction.** Left and right "felt good. hoping it scales well and curious how it works with fish you hook but can't catch". Shown the way below, with its table, they answered: "Build skill and rod".

**A fish above your skill wears your line at every pull, answered or not.** So one a little too strong can still be held by whoever makes no mistake, and one far too strong by nobody. There are no dice: what the line can stand is settled by the fish, your skill and your rod.

| The fish is | What you see |
| --- | --- |
| Your level | The fight above |
| A bit above | "It’s a strong one." The line reddens as you go, so there is less room for a mistake |
| Out of reach | "It’s heavier than anything you’ve held." The line parts part of the way, and the beads show how far you got |
| Well below | Fewer pulls, down to two |

- **Skill is saved with the traveller,** from 0 to 100, and never shown as a number. It comes only from fishing: the first fish teach quickly, a fish at your level or above teaches most, one far below next to nothing. A lost fish teaches a little, by how far you got.
- **Tarn tells you how you are doing.** Ask "How’s my fishing?" once you have a rod. A line on the screen also says when you are ready for a new kind.
- **Tarn sells an ash rod and line** for 10 glints (40 in 0.84.0). It stands one more missed pull than the willow one they lend. It is yours for good and looks paler, with red thread. When there are woodworkers it is theirs to make ([catalogue](catalogue.md)).
- **Fishing skill is not combat standing.** Debt and untraining don't touch it.

| Fish | Level | Skill at which the willow rod can hold it | With the ash rod |
| --- | --- | --- | --- |
| Chub | 0 | 0 | 0 |
| Mackerel | 3 | 0 | 0 |
| Flounder | 8 | 0 | 0 |
| Brook trout | 20 | just above 0 | 0 |
| Eel | 30 | about 10 | about 4 |
| Pollock | 45 | about 25 | about 19 |
| Old Arrears | 85 | about 65 | about 60 |

Those are for somebody who makes no mistake. "Ready", as Tarn means it, leaves room for one or two.

*Prototype tuning, not the creator's:* every number here, the price and the words.

**A rod is a thing in the satchel since 0.113,** at the creator’s word. It takes one space and both hands, so there is no torch while you fish. [What was decided](../decisions.md#1-january--both-hands)

## Bait and lures

*Built 28 December 2026 for 0.92. Not yet played on a Mac.*

**Creator direction, 28 December.** Of fishing as it was in 0.84.1: "it's good enough to work on progression with". Bait and lures were [their idea](../decisions.md#25-december--making-things-simpler) and next in the plan.

**What is on the hook decides who comes.** The fight is as it was.

| On the hook | Brings | Costs | Is gone when |
| --- | --- | --- | --- |
| **Bread** | Whoever is nearest | Nothing, always there | Never |
| **Bait** | What lives on the bottom: flounder, eels | 10 glints for 20 (1 until 0.115.1) | A fish takes it, hooked or not |
| **Lure** | What hunts: trout, pollock | 1 glint | A fish gets away with it. Land every one and it lasts for ever |

- **Q changes it,** at the water, before a cast. The words at the foot of the screen say what is on and how many are left: *E Cast, with bait (12 left) · Q Change*. Somebody with neither sees only *Cast*, as before.
- **Or choose it in the satchel and press Use,** or under **Ammo** on the character page (0.113). In the middle of a cast that counts from the next one.
- **It begins with bread,** so nothing is used up that nobody asked for. What you had on last is on again the next time, also after you have left the game.
- **A fish that likes it** comes from two and a half to three times as far, takes it without looking twice, and others of its kind come back to those waters sooner. The rest come only when there is nothing else. Hours and tides hold: no bait brings an eel by day.
- **Everybody near can see it:** the cap of the float is red for bread, green for bait and violet for a lure.
- **Tarn sells both,** to whoever has a rod. They won't sell a lure until you are ready for trout. Before that it only brings pollock that take it: a simulated beginner lost 63 in twenty minutes. Their answers to "How's my fishing?" say what to use.
- **Tarn sells them only until** cooks can make bait and smiths lures ([catalogue](catalogue.md)).

**What it is for.** With bread you fish for glints. With the right thing on the hook you fish for one kind, and learn faster.

| Twenty minutes by a new and slow bot that never stops | Bread | The right hook | Learned |
| --- | --- | --- | --- |
| Beach, skill 5, with bait | 23 flounder, 25 fish lost | 50 flounder, 9 lost | a sixth more |
| River at night, skill 30, with bait | 18 eels | 32 eels | a sixth more |
| River by day, skill 20, with a lure | 28 trout | 47 trout | a third more |
| Pier at high water, skill 45, with a lure | 24 pollock | 35 pollock | a third more |

*Measured before the ring. Everything takes a little longer now, with any hook.*

| Glints in an hour, what was used up taken off | Bread | Bait | Lure |
| --- | ---: | ---: | ---: |
| Beach, skill 5 | 14 | −66 | *Tarn won't sell one yet* |
| River by day, skill 20 | 21 | −56 | 8 |
| River at night, skill 30 | 23 | −57 | 9 |
| Pier, skill 28, only just able to hold a pollock | 17 | −68 | −58 |
| Pier, skill 45 | 26 | −76 | 17 |

*Measured again in 0.119, by the new and slow bot. In 0.116.1 bread brought 15, 25, 29, 26 and 33, and a lure 23, 25, −71 and 39.*

**Dearer bait didn’t make fishing pay less,** because bread is free. It made bait a way to spend glints on learning. What Nib pays (`lots`) did, in 0.116.1. A lure is worth its glint now only to somebody who loses very few. Since the ring the slow bot is better off with bread everywhere.

**A lure is a gamble with a fish you can only just hold.** At skill 28 the slow bot lost 31 lures to pollock in twenty minutes. A person would stop after two. It isn't a trap, because the line reddens and Tarn says what a lost line costs, but it is the first thing to ask after a playtest. *One run each, so a few fish either way are chance.*

*Prototype tuning, not the creator's:* the key, the prices, how many you get, how strongly each draws, and all the words.

**Next, not built.** The ice fishers' traps from the far north, which never bring in anything as good as you could land yourself. `angling.gd` can already say what somebody could hold.

## Tuning

Under `fishing` in [`making.json`](../../game/data/making.json). For each kind `pulls`, `window` (seconds), `misses` and `level`, and Tarn’s words in `next` and `ready`. `hooks` holds what bread, bait and a lure draw: a number above 1 for a kind counts it as that much nearer, `others` is for every kind not named, and `calls` is how much sooner its own kind comes back. `gone` is `eaten` or `lost`, and `asks` the fish somebody has to be ready for before Tarn sells it. `skill` holds how fast it is learned and how far above you a fish can be. The rods are under `rods` in [`items.json`](../../game/data/items.json), and the rules in [`angling.gd`](../../game/angling.gd). For all of them `soaks` (how soon something comes), `stays` (how long the float is under while the cursor is elsewhere), `fills` (how long the ring takes) and `lull` (the breath between pulls).

## Measured

Simulated anglers who see only what is on a screen (`tests/making/anglers.gd`), two minutes at a time, every kind, each as good as the fish asks. Their cursor glides, as a hand does, and starts from wherever the last arrow left it.

| | Lands, of those hooked | Seconds from cast to hook | Seconds to land |
| --- | --- | --- | --- |
| Watches, answers after a third of a second | all, also with 150 ms of delay | 6 to 9 | 6 to 12 |
| New and slow: half a second to a second, one in eight the wrong way | 89 to 95 in a hundred | 7 to 10 | 10 to 19 |
| Presses E all the time, but answers the arrows | all | 6 to 7 | 6 to 11 |
| Cursor always on one side | none | | |
| Cursor going round and round, fast | none | | |
| The same at a crawl, six seconds a round | about one in eleven | | |
| Does nothing, with the cursor on themselves | none, though the fish hook themselves | | |

**How much harder it is.** The same slow bot, in eight runs of every kind: 94 in a hundred landed with left and right, 89 now. Whoever watches still lands everything. Old Arrears: whoever watches lands it 40 times in 40, the slow one 21, where it was 8 in 10 before.

| Longer for each pull by | The slow bot lands |
| --- | ---: |
| 0.25 s | 64% |
| 0.35 s | 79% |
| **0.45 s, as built** | **89%** |
| 0.55 s | 96% |

**A pollock above whoever has it on the line,** 50 fights each by the new and slow one (`-- bands`). The one who watches lands every fish that can be held at all.

| The pollock is above them by | Willow rod | Ash rod |
| --- | ---: | ---: |
| 0 | 86% | 96% |
| 12 | 70% | 86% |
| 18 | 48% | 62% |
| 22 | 0% | 42% |
| 40 | 0% | 0% |

**Two hours by somebody new, never stopping,** from the beach by the pier (`-- evening`), who watches and doesn't err:

| After | Landed | Lost | Glints | Newly ready for |
| --- | ---: | ---: | ---: | --- |
| 10 to 15 minutes | 33 to 49 | 2 to 3 | 3 to 4 | brook trout |
| 35 minutes | 104 | 19 | 10 | eel |
| 1 hour | 172 | 44 | 16 | |
| 1 hour 50 | 349 | 51 | 39 | |
| 2 hours | 386 | 51 | 42 | not yet for a pollock |

The slow one has landed 121 after an hour and 267 after two, and is ready for eels after 50 minutes. With the ash rod it is 132 and 300, and eels after 30. Before the ring somebody who never stopped was ready for pollock after 1 hour 50. That now takes more than two.

**What fish are worth, 0.116.1.** *Creator:* "lower what Nib pays for fish", after "fishing is too profitable". Nib and Marl give half of what they did. How much less is the prototype's, chosen so that fishing stays within what a newcomer's hunting brings.

| For one glint | Until 0.116.1 | Now |
| --- | ---: | ---: |
| Chub, mackerel, flounder | 5 | 10, which is one full space |
| Brook trout, eel, cusk | 3 | 6 |
| Pollock, landlocked salmon | 2 | 4 |
| Togue | 1 | 2 |

What is left over stays in the satchel. *Selling by the so many began in 0.84.1, when the creator first said "Lower fish prices".*

| Bots, never stopping | Glints in an hour, 0.116.1 | Now |
| --- | ---: | ---: |
| Somebody new, first hour | 15 to 17 | 11 to 16 |
| The same, second hour | 32 | 15 to 26 |
| Somebody skilled, at the pier (45 of 100) | 33 to 34 | 26 |
| [Hunting](weapons.md#what-a-bought-one-costs), somebody new | 10 to 35 | as before |
| Hunting, 50 ranks | 20 to 59 | as before |
| Hunting, 200 ranks | 33 to 108 | as before |

From 0.84.1 to 0.116.0 it was 30 to 35 in the first hour and 70 to 74 for somebody skilled. Before that, fishing brought 338 to 399 glints an hour in 0.83, where every fish could be landed, and 225 to 264 in the first hour of 0.84.0.

**So fishing pays somewhat less,** because every fish takes a few seconds longer. Nib’s prices were left alone.

One line out is 80 bytes in the middle of the range, four are 205. Six people fighting at once cost the server about 0.11 ms a tick.

## Tested

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/fishing.gd   # from game/. Parts: -- pulls solo measure
sh tools/fishing.sh                                # a real server and two clients
sh tools/film.sh /tmp/fish.avi work=west_water mind=fishers way=plain fish=mackerel hour=15 view=0 seconds=22
```

Filmed and looked at: a mackerel by day from cast to satchel with a real cursor (the ring, and five arrows), and the ring by day and by night from all three views (`tests/fishing_views.gd -- ring arrows`). Before that a pollock lost by somebody not ready for it, both rods, and Tarn's window. In the game itself the test catches one from cast to satchel, and answers all eight ways in each view, with the cursor and with the arrow keys. **Not tested:** the ring and the slanting arrows under a real hand, on a mouse or a trackpad, and how any of it sounds.

![A pollock too strong for the line, the ash rod, and Tarn's answer](../art/making/fishing_skill.jpg)

## Mac route

Solo, F5, about ten minutes. F3 shows the coordinates.

1. **Tarn** lends the rod. By day they are on the West Pier, about (1300, 3927). After seven in the evening they are in the tavern. **An hour on**, on the development panel (**Shift+F12**), skips an hour.
2. **The beach** just north of the pier, about (1315, 3944). Catch a few mackerel. Everything there can be landed from the first day.
   - **The ring:** do you see at once what it wants? Is a second too long, too short, or right? When the first arrow comes, is your cursor where it should be?
   - **The eight ways:** can you tell up from up and right without thinking? A little harder, or too much? If it's too much, is it the reading or the reaching?
   - **Leave the cursor on yourself** while you wait. The fish hooks itself. Is that restful, or does it take something away?
   - **Turn the view** and do it again. On a trackpad too, if you have one.
3. **The end of the pier at high water** (three o'clock, day or night). Hook a pollock. Is it clear at once that it is too strong? Is losing it a reason to come back, or only annoying?
4. **Ask Tarn "How's my fishing?"** and see what the ash rod costs. With 10 glints, buy it and look at it in your hands.
5. **Buy bait** from Tarn, 10 glints for twenty. Back at the beach press **E** to begin and **Q** once: the words should say *with bait (20 left)* and the cap of the float turn green. Do flounder come now instead of mackerel?
6. **Ask for a lure.** As a beginner you should be refused, kindly. Once you are ready for trout, take one to Aroo's River by day. Does losing it sting too much, or is that what makes it a lure?
7. After a quarter of an hour a line should say you are ready for a brook trout. Too soon, too late, or about right?
