# M3 · The forge

*Built 23 December 2026, made easier on 25 December after the creator played it. **Spoilers.** [Back to the overview](README.md). The new version hasn't been played on a Mac yet. How it was before is in Git, up to 0.71.0.*

**Creator direction, 25 December.** "a bit too difficult to get just right. should take some skill, but not a lot. MMO players want to mindlessly grind some thing. Especially if it's building materials for later crafting steps. I do like warming and striking though!!"

One iron bar, one shape, an axe head. A fire, an anvil and a trough in the Fighter's Yard in Pebblewick. Nothing is saved and nothing goes in the satchel.

## How it plays

| | Point | How far off | E |
| --- | --- | --- | --- |
| **Fire** | At the part of the bar to heat | How hard the bellows blow | Lifts it out, once it is orange |
| **Anvil** | Along the bar | The weight of the blow | Strikes |
| | Well to the right, at the fire | – | Back into the fire |
| | Well to the left, at the trough | – | Quenches it |
| **Gone cold** | Anywhere | – | Back into the fire |

A white chalk line on the bar is the shape you want.

- **Every blow on hot iron helps.** Whatever you strike, the metal moves toward the chalk, most of all under the hammer. Looking where it stands too high is quicker. Never looking gets there too.
- **The nearer it is, the less a blow can spoil it.**
- **The smith tells you when it is done:** *That’s an axe head. Point left, at the trough, and press E to quench it.*
- **The quench** is good at red, orange and yellow. Only dark is too soft, and only white too hard.
- **Company.** A second person takes the sledge, or blows the bellows. In time with the smith's, their blows go farther.

**Gone:** cracks, seams, and bars that couldn't be saved.

## Measured

`tests/making/smiths.gd`, 12 bars each. Near: 1 is on the chalk, 0 no closer than the bar began.

| Smith | Finished, and sound | Near | Heats | Seconds |
| --- | --- | --- | --- | --- |
| Looks, and strikes what stands highest | 12 of 12 | 0.83 | 2.1 | 25 |
| The same, 150 ms of delay | 12 of 12 | 0.83 | 2.1 | 26 |
| New: slow eyes, unsteady hand | 12 of 12 | 0.83 | 2.2 | 31 |
| Never looks, strikes up and down the bar | 12 of 12 | 0.81 | 2.8 | 37 |
| E held down on the middle of the bar | 12 of 12 | 0.81 | 3.3 | 25 |
| E held down, cursor going round | quenches it at once | 0.26 | 2.0 | 5 |

So holding E is as quick as looking, though it takes another heat. That is on purpose for now: it is for making materials. If a good head should be worth more, this is where it would show.

## Tuning

Under `forge` in [`making.json`](../../game/data/making.json). First `guide`, how much of the way a blow brings it, then `ready` and `spent`, how hot it has to be to lift out and how cold it is when it goes back.

## Sounds and models

All original, made in code. `tools/forge_sounds.py` writes the eight sounds in `game/making/forge/` (160 KB) from sines and noise. The anvil, hearth, trough and tools are built in `forge_view.gd`. Nothing was downloaded, so there is nobody to credit. F8, F1 and F2 work on them as on the rest.

## Tested

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/forge.gd   # from game/. Parts: -- metal smiths solo
sh tools/forge.sh                                  # a real server and two clients
```

Pictures looked at: in the fire, half beaten, ready and quenched. **Not tested:** anything on a Mac, or a real hand.

## Mac route

Solo, F5, two minutes. **Shift+F12**, **Go to a place…**, to *the Fighter's Yard, beside Linnet*, a few steps to (1496, 3922), and **E**.

1. Point at the bar in the fire, wait for yellow, **E**.
2. **E** on whatever stands above the chalk. When it goes cold, just **E** again.
3. When the smith says so, point left and **E**.
4. Do three. Is there enough left to do, or is it too easy now?
