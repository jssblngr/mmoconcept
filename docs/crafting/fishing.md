# M1 · Fishing

*Built 23 December 2026, made much simpler on 25 December after the creator played it. [Back to the overview](README.md). The new version hasn't been played on a Mac yet. How it was before is in Git, up to 0.71.0.*

**Creator direction, 25 December.** "It's a neat system, but a little too clunky and cumbersome. I'd like some interaction, but simple. think FFXI (left, right, left, right, caught... and depends on your fishing skill if you catch the level of fish on your line), or even a stardew valley style system." And: "Both systems should depend on your fishing ability, and fishing gear could make a difference as well (rods, lures, or bait)". They will try left and right first. A Stardew-style meter stays open.

![A mackerel pulls left, and then right](../art/making/fishing_pull.jpg)

## How it plays

1. **Cast** with **E**. A ring shows where it lands. Pointed at dry land, it goes to the nearest water instead.
2. **Wait.** A fish comes over. The float shivers, then goes under and stays there: *Bite!*
3. **Hook it** with **E**, within about two seconds. Too early does no harm. Too late, and the float is still out for the next one.
4. **Follow the arrows.** An arrow stands to the left or right of you. Put the cursor on that side, or press **←** or **→**. A bead goes green for every pull you answer.
5. **Caught.** It goes into the satchel by itself. **E** casts again.

Miss a pull and the line frays. Three misses and the fish is gone.

| Fish | Pulls | Seconds for each |
| --- | --- | --- |
| Chub | 4 | 1.8 |
| Mackerel | 4 | 1.4 |
| Flounder (best on a rising tide) | 5 | 1.7 |
| Brook trout | 5 | 1.35 |
| Eel (at night) | 6 | 1.6 |
| Pollock (high water) | 7 | 1.4 |
| Old Arrears | 14, and four misses | 1.2 |

**Old Arrears** still lies off the pier head at high water and takes a small fish you have hooked there. He can only be let go.

**Gone:** pulling against tension, slack, posts and worn hooks, four kinds of bite, drawing the bait, fish that run from footsteps and torches, walking a heavy fish ashore, a friend lifting it out, and keeping or letting go.

## Not built yet: skill and gear

The creator wants both to decide what you can land. Neither exists: Tarn's rod is only a mark on the traveller. *Proposal:* skill and gear change the numbers in the table, and nothing else about the game. A fish above your level pulls more often and leaves you less time, and a better rod forgives another miss. Lures and bait decide what bites, and how soon. Both have to be saved with the character, so the archive version goes up.

## Tuning

Under `fishing` in [`making.json`](../../game/data/making.json). For each kind `pulls`, `window` (seconds) and `misses`. For all of them `soaks` (how soon something comes), `stays` (how long the float is under) and `lull` (the breath between pulls).

## Measured

Simulated anglers who see only what is on a screen (`tests/making/anglers.gd`), two minutes at a time, every kind.

| | Lands, of those hooked | Seconds from cast to hook | Seconds to land |
| --- | --- | --- | --- |
| Watches, answers after a third of a second | all, also with 150 ms of delay | 7 to 9 | 5 to 9 |
| New and slow: three quarters of a second, one in eight the wrong way | 97 in a hundred | 6 to 10 | 7 to 13 |
| Presses E all the time, but answers the pulls | all | 5 to 7 | 4 to 8 |
| Cursor always on one side | about one in eight | | |
| Does nothing | none | | |

One line out is 80 bytes in the middle of the range, four are 196. Six people fighting at once cost the server 0.14 to 0.19 ms a tick.

## Tested

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/fishing.gd   # from game/. Parts: -- pulls solo measure
sh tools/fishing.sh                                # a real server and two clients
sh tools/film.sh /tmp/fish.avi work=west_water mind=fishers way=plain fish=mackerel hour=15 view=0 seconds=22
```

Filmed and looked at: one mackerel by day from cast to satchel. **Not tested:** anything on a Mac, a real hand, night, and how it sounds.

## Mac route

Solo, F5, about five minutes. F3 shows the coordinates.

1. **Tarn** lends the rod. By day they are on the West Pier, about (1300, 3927). After seven in the evening they are in the tavern. **T** skips an hour.
2. **The beach** just north of the pier, about (1315, 3944). **E**, point at the water, **E**.
3. Catch three. Try the cursor for one and the arrow keys for another.
4. Would you do it a tenth time? Too easy, too slow, or about right?
