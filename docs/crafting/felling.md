# M2 · Felling and splitting

*Built 23 December 2026, made much simpler on 25 December after the creator played it. [Back to the overview](README.md). The new version hasn't been played on a Mac yet. How it was before is in Git, up to 0.71.0.*

**Creator direction, 25 December.** "definitely too complicated. Just let me chop the tree down lol."

Four ash trees stand in the meadow behind the tavern, about (1476, 4012), 85 m north-east of the font.

## How it plays

1. **E** at a tree. You chop by yourself, nine blows in about eleven seconds, and step round as you need to.
2. *Timber!* It falls away from you, to a side that is open. It hurts nobody.
3. **E** at the log. It splits in three seconds: *Two good billets of ash.*

The tree is back after a little over a minute. **Esc**, or clicking to walk, stops at any time, and the cut stays. Up to four people can chop at one tree, and it goes quicker.

**Gone:** aiming, the loose chip, the front and back cut, lean, wind, hollow trunks, a blade that sticks, hung-up trees, being hit, cracked logs, steering the split and the brushwood beds.

**Nothing goes in the satchel yet.** That was so before too. What wood is for comes with the first recipes.

## Tuning

Under `felling` in [`making.json`](../../game/data/making.json): `blows`, `rhythm` (seconds between them), `effort` (Balance), `split` (seconds), `lies` (how long a log waits) and `regrow`.

## Measured

A simulated player who presses E at a tree, waits, and presses E at the log felled and split 27 trees in ten minutes, with 54 presses. Pressing E all the time does no harm.

## Assets

The trees, axe work and split are made in code. The axe, maul, boughs and rocks are the repository's [CC0 props](../props.md), and the leaves its own spray atlas. [`tools/felling_sounds.py`](../../tools/felling_sounds.py) builds the eight sounds from two CC0 1.0 sources and checks their hashes: [tree chop fall thud](https://opengameart.org/content/tree-chop-fall-thud) by kheetor and [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx) by rubberduck, fetched 23 December 2026. The creaks and leaves are synthesised.

## Tested

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/felling.gd   # from game/
sh tools/film.sh /tmp/ash.avi work=ash_left mind=woodcutter way=plain seconds=30
```

**Not tested:** anything on a Mac, or a real hand.

## Mac route

Solo, F5, two minutes. **Shift+F12**, **Go to a place…**, to *Pebblewick, the font*, northeast past the tavern to (1473, 4011). **E** at a tree, **E** at the log, and on to the next. Is that simple enough? Is it too slow?
