# M2 · Felling and splitting

*Built 23 December 2026 from [the design](play.md#felling-and-splitting) and [the spec](build.md#m2--felling-and-splitting). [Back to the overview](README.md). Nobody has played it with a mouse yet.*

Four ash trees stand in the meadow behind the tavern, about (1476, 4012), 85 m north-east of the font. Fell one, split it, and it grows back in ten minutes. Nothing is saved and nothing goes in the satchel.

![One tree, from first look to two billets](../art/making/felling_strip.jpg)

## How it plays

**Look first.** The tree leans. A rag on a pole shows the wind. Orange bracket fungus grows on a hollow side, and **E** knocks: sound wood rings, hollow wood doesn't. Each tree can reach a heap of brushwood. That is the best place to lay it, but open grass is good too. Rocks crack a log, and so does a log already lying there. The neighbouring trees catch it.

**Feet and axe.** **E** takes up the axe. Point at the trunk to swing, and beside it to step round it. Farther out is harder and quicker. Pull the cursor in close to rest. A click walks away.

**The loose chip.** Every blow leaves a big pale chip standing to one side. Step there and strike it, and it flies off with a deep bite. Miss it and the axe glances. The chips mostly cross and recross the notch, so your feet sway, but not always, so you have to look. Stepping into the blow costs about half the Balance. The same spot twice wedges the blade.

**Front, then back.** The deepest cut decides, and the last blows count for most. Lean, wind and a hollow side pull at it too. As the back cut goes in, the tree starts to rock. The cut gapes and closes: strike as it opens, breathe while it closes, or it grips the blade. Without a back cut the tree drags off toward its lean, and the trunk tears.

**It tells you.** A tick, a creak with the direction in words, a shivering crown, then it goes, slowly at first, and is down in a little over three seconds. The trunk takes 45 Health and the branches 20, but nobody with more than 10 falls below 10.

**Hung up.** Push the way the trunk is rolling and again as it comes back, and it swings wider until it rolls off to that side. Leaning flat out does nothing. Felling the tree that holds it works too. A neighbour already cut more than half through goes over with it.

**Splitting.** **E** opens the nearer end. Point along the log to drive the split, and to the side to lean it that way. It runs off toward the thinner side by itself. The dark line is the heart of the grain: follow it and the billets are *supple*, hold the middle and they are *stiff*, neither and they are *plain*.

**Company.** Two on one notch strike by turns and leave each other the chip, so neither has to step, and a blow in time bites a quarter deeper. Or one puts a shoulder to the trunk (**E**, once it is half cut): that holds the back cut open and pushes the fall. Two on a log each hold a half, and it lies steadier.

![Hung up in the next tree](../art/making/felling_hung.jpg)

## Changed from the design

| Design | Built | Why |
| --- | --- | --- |
| Steer into the trunk with ordinary walking | You stand at the tree, and pointing beside it shuffles you round | Walking into a round trunk slides you off it at 6.5 m/s |
| Step to one side and back | Step to the loose chip | Swaying by habit worked as well as looking. Now somebody who never looks needs more blows and misses the mark half the time |
| Same Balance cost as a sword | 22 instead of 31, and about half back for a good blow | At 31 the good rhythm stalled after four blows |
| – | Brushwood beds | Something to aim for, so the plan has a prize |
| – | The cut closes on the blade | The second half needed something moving |

**What you see at the cut.** Nearly everything about this game is in a cut half a metre wide, in the shade, half the time on the far side. So for whoever is cutting, and nobody else:

- the camera comes near, draws back by steps as the tree wakes, and all the way as it goes. It comes near again for the split;
- the trunk above the cut fades, so you look down on the face: pale where wood still holds, darker where your bites are. Higher up it stays faintly, for the lean;
- the loose chip is bright, and drawn over anybody standing in front of it;
- the crown throws no shade on the work, and neighbouring crowns and trunks thin when they stand in the way.

That goes against [opaque scenery](../movement.md#experimental-camera-and-terrain), for these four trees only.

## Measured

Simulated players, 24 trees each. "On the mark" is a sound log within 15° of where it was meant to lie.

| | Tree felled in | Off by | On the mark | Torn or cracked | Not down in 150 s | Split into two true |
| --- | --- | --- | --- | --- | --- | --- |
| Careful | 23 s | 8° | 21 | 0 | 0 | 24 |
| Careful, 150 ms | 22 s | 8° | 22 | 0 | 0 | 24 |
| Careless | 77 s | 38° | 2 | 0 | 3 | 2 |
| Hammering | 78 s | 45° | 0 | 20 | 4 | 0 |
| Sways by habit, never looks at the lean | 25 s | 46° | 12 | 1 | 0 | 23 |

Trees counted as not down in time are left out of the first two columns. Other lazy plans, 16 trees each: never moving took 60 s and tore every one, with four not down. Never walking round the back took 22 s, tore every one, and five were hit by their own tree. Two careful people took 18 s over 32 trees. These players react in a fixed way and never dawdle: expect a person to take two or three times as long.

Hung up: 12 s alone, 6 s with two. A fall takes 3.3 s from the first movement, and somebody under it who starts running 1.5 s late gets clear. Eight people at four trees: 0.16 ms a tick on average here, messages included. A tree with two people at it is 127 bytes, and the most anybody was sent at once was 464.

**Drawing.** The whole stand adds 40 to 50 draw calls and about 20,000 triangles, and no lights.

## Tuning

In the `felling` block of [making.json](../../game/data/making.json).

| | |
| --- | --- |
| `chip`, `bite`, `near` | How deep a good and a poor blow go, and how many degrees off the chip still counts |
| `turnabout` | How often the next chip is *not* on the other side. 0 is a steady sway |
| `shuffle`, `rhythm`, `effort` | Feet, seconds between blows, Balance |
| `lean`, `wind`, `hollow`, `push` | What else decides the fall |
| `stands`, `weight`, `sway` | How much cutting it takes, how fast it falls, the rocking |
| `wild`, `lever`, `run` | How the split runs away, how well you hold it, how fast it goes |

## Assets

The trees, axe work, chips, split and rag are made in code. The axe, maul, boughs and rocks are the repository's [CC0 props](../props.md), and the leaves its own spray atlas. `tools/felling_sounds.py` builds the 13 sounds from two CC0 1.0 sources and checks their hashes: [tree chop fall thud](https://opengameart.org/content/tree-chop-fall-thud) by kheetor and [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx) by rubberduck, fetched 23 December 2026. The creaks, knocks and leaves are synthesised.

## Tested

Linux, Godot 4.7.2.

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/felling.gd   # from game/. Parts: -- falls hangs behaves
godot --headless -s tests/felling.gd -- 24 careful:0 careful:150 blind:0               # only the table
```

Films, with the simulated player `tests/making/woodcutter.gd`. `:north` puts the front cut on the far side:

```sh
sh tools/film.sh /tmp/ash.avi work=ash_left mind=woodcutter way=careful:north seconds=40
```

The suite covers the table, harm and escape, hanging, dominoes, rocks, logs across logs, regrowth, walking off, dropping out and random input at every stage, and the view through every state. Before and after: the seven core suites, life, content and `shared.sh` passed, and `hands.sh` after.

- `shared.sh` failed once in three runs, on "authority patrols away from players". That check fails about 6 times in 400 on `main` without this package, because creatures wander at random.
- `tests/hands.gd` passes since the planning session's fix.

**Not tested:** anything on a Mac, anybody's hands, the sounds by ear, two real clients at one tree, an exported build.

## Mac route

Five minutes, solo, F5. Or go straight there with `godot -- --work=ash_left`.

1. From the font (1440, 3936), go past the tavern to (1473, 4011). Walk round the left-hand tree: lean, rag, fungus, rocks.
2. **E**, then **E** again to knock. Point at the trunk to swing, beside it to step. Chase the pale chip.
3. Cut about halfway in on the side it should fall, then walk round and cut the back. When it shivers, move the cursor aside and click.
4. Walk up to the log, **E**, and follow the dark line.
5. Drop the next one into its neighbour at (1480, 4013) on purpose and rock it free. **V** turns the view.

**The question:** you have felled ten trees. Would you fell an eleventh?
