# M3 · The forge

*Built 23 December 2026 from [the game in each craft](play.md#the-forge) and [the build spec](build.md#m3--the-forge). **Spoilers.** [Back to the overview](README.md).*

One iron bar, one shape, an axe head. A fire, an anvil and a trough in the Fighter's Yard in Pebblewick. Nothing is saved and nothing goes in the satchel.

![One bar: warming, drawn out, the eye filled, cherry red, quenched, and beside its chalk](../art/making/forge_strip.jpg)

## How it plays

| | Point | How far off | E |
| --- | --- | --- | --- |
| **Fire** | At the part of the bar to heat | How hard the bellows blow | Lifts it out |
| **Anvil** | Along the bar | The weight of the blow | Strikes |
| | Well to the right, at the fire | – | Back into the fire |
| | Well to the left, at the trough | – | Quenches it |

A white chalk line on the bar is the shape you want. A chalk hammer hangs over the place your own would fall, higher and larger the harder you mean it. The line at the bottom says the same in words, with the colour: *Strike hard · orange*.

**The one idea that makes it a game: metal runs to the brighter side.** So where you heat decides where your blows send the iron. Heat the end and strike beside it, and the blade grows. Turn the heat round to the other side and the same blows fill the eye. Nobody is told this. The picture shows it, and the last words about a head hint at it.

The rest follows from thickness and heat:

- A **heavy** blow takes from one place and piles it on both sides. A **light** one evens a place out and does little else. Heavy alone leaves ridges, light alone never makes a shape.
- **Thin metal** loses its colour first and burns first. The edge you just made is the first thing to lose.
- **Blown gently** the fire can never burn the bar. Blown hard it is more than twice as quick, and spits white if you look away.
- **Struck dark** it clanks and hardly moves. Two or three hard blows like that and it cracks.
- About half the bars have a **seam**, a thin dark line. A blow at yellow closes it. Struck dull, or quenched too hot, it opens.
- **Every heat eats a little.** There is iron to spare for about five. After ten the chalk can't be filled.
- **The quench** is judged by the colour of the edge: a clear ringing hiss at red to orange, a scream and ticking at yellow, a dull gurgle when dark.

Then two lines, from nothing but the bar. *An axe head, keen and light. Near the chalk, and sound.* And the one thing that would have helped most: *The edge never got its metal. Heat the edge side, and it runs that way.* The last two heads lie on the plank by the hearth, so the second can be held against the first.

**Company.** A second person takes the sledge. In the fire, their E is the bellows. On the anvil, a blow that falls between the smith's goes a quarter farther, and the two hammers climb a scale. They can't lift, reheat or quench. If the smith leaves, they are the smith. A third is turned away.

![A blow at night](../art/making/forge_blow.jpg)
![From across the yard](../art/making/forge_night.jpg)

## Changed from the plan, and why

| Plan | Built | Why |
| --- | --- | --- |
| Move along the anvil | **The smith stands still** and is walked to their place | I tried both. The same careful player who had to walk to each spot got in 10 blows over 7 heats and finished no bar in 150 s, against 26 blows over 5 to 6. The cursor's distance would also have meant speed and weight at once. It was a rough trial, but not a close one |
| The anvil that is there | **A new forge at (1496.5, 3921.5)**, 11 m east of the old bench | Residents cross at the old anvil all day. A whole simulated day showed them walking through the hearth and the trough. Nobody goes to the open half of the yard. The old bench is untouched |
| Chalk on the block beside you | **Chalk on the bar itself** | Judged rather than tried: across a gap a small difference in thickness would be hard to see. The bar's near face is flat and the chalk lies on the same plane, so where they part on screen is where they part |
| E takes it out of the fire | E does what you point at | Strike, reheat and quench needed one key. A bar nobody has struck can't be quenched, so a slip costs nothing |
| – | **The camera comes near** while you work, and goes back after | At the usual distance a full blow moves the outline by about three pixels on a 1280 × 720 screen. It is the same angle, so the cursor means what it meant. The view only sets `coast.zoom` |
| – | **The smith works on the far side**, facing you | From the near side their back hid the iron |

## Measured

`tests/making/smiths.gd`, 20 bars each. Near: 1 is on the chalk, 0 no closer than the bar began.

| Smith | Delay | Near | Heats | Cracked | Seconds |
| --- | --- | --- | --- | --- | --- |
| **Careful**: thinks one blow ahead, with an unsteady hand | 0 | **0.79** | 5.7 | 0 of 20 | 39 |
| | 150 ms | **0.79** | 5.5 | 3 | 41 |
| **Careless**: looks every 1.5 s, always full weight | 0 | 0.27 | 5.0 | 13 | 106, five unfinished |
| | 150 ms | 0.23 | 5.0 | 15 | 79 |
| **Hammering**: E held down, cursor going round | 0 and 150 ms | 0.00 | 5.0 | 0 | 5 |

Then lazier plans, to beat it:

| Plan | Near |
| --- | --- |
| Full weight on whatever stands highest above the chalk | 0.53 |
| Knows the fire, strikes anywhere | 0.29 |
| Full weight, end to end and round again | 0.07 |
| Full weight on the hottest spot | 0.00 |

The first of those is what most people will do on their first bar. The step from there to 0.79 is learning which way metal runs.

**What that found and fixed.** Someone hammering used to quench the raw bar within two seconds. The gentle fire used to stop at orange and take 14 seconds. It now takes about five to reach yellow.

**With a friend** (12 bars, both 80 ms): as near (0.77 against 0.79), 32 seconds against 38, the same number of heats. The friend in the test does not plan with the smith. Two people talking should do better.

**Cost.** 0.04 ms a tick on the server with two at it. 176 bytes with two short names. The view adds 14 draws, 5,000 primitives, one light without shadows while somebody works, and 0.2 ms a step here. After dark that light is one more than the eight `lamps.gd` allows for, so on some surfaces one distant lamp may give way to it.

## Tuning

All in the `forge` block of `game/data/making.json`, which explains each number. The ones to try first:

- `cool`: how long a heat lasts. Lower gives more blows to a heat and less hurry.
- `drive` and `even`: what heavy and light blows move.
- `spare`: iron to lose. Lower makes each heat dearer.
- `CLOSE` in `forge_view.gd`: how near the camera comes.
- `CHALK` in `forge.gd` is the shape. Another list is another tool.

## Sounds and models

All original, made in code. `tools/forge_sounds.py` writes the nine sounds in `game/making/forge/` (172 KB) from sines and noise. The anvil, hearth, trough and tools are built in `forge_view.gd`. Nothing was downloaded, so there is nobody to credit. F8, F1 and F2 work on them as on the rest.

## Tested

Linux, Godot 4.7.2, software rendering.

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/forge.gd   # from game/. Parts: -- metal hands company strangers yard solo smiths
sh tools/forge.sh                                  # a real server and two clients at one bar
NETEM="75 20 0.03" sh tools/forge.sh               # and over a poor connection
xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --rendering-driver opengl3 -s tests/forge_views.gd -- out=/tmp/pictures   # from game/
```

- The seven core suites, `life.sh`, `content`, `hands`, `folk` and `shared.sh` pass before and after.
- 20 bars struck 60 times each at random: no metal made or lost.
- From every side they are walked to their place. Residents through a day: none enters it.
- The real clients passed on loopback and with 75 ms each way, 20 ms of jitter and 3% lost, with the smith's line dropping in the middle.

**Not tested.** Whether it is fun. Any person's hands on a real mouse or trackpad. The sounds: nobody has heard them. The Mac, its frame rate, and moving pictures of any kind. An exported build.

## The weakest part

The simulated smith plans; a person has to see it. If the first two bars feel like chasing bumps, the rule about the brighter side is not showing clearly enough, and that is the thing to work on, not the numbers. After that:

- Three or four heats was the aim. The careful smith takes five or six, one of them only to warm the edge for the quench.
- A true head is nearly always *keen* or *plain*, because the chalk is keen. *Stout* and *heavy* are there for those who leave the chalk on purpose, and nothing says so yet.
- The arm has one gesture, so the hammer in the hand and the place it lands only roughly agree. The chalk hammer is the honest one.

## Mac route

Five minutes, solo, F5, then **F3**.

1. Go to East 1496, North 3922: the open side of the Fighter's Yard, east of the font, past the grindstone. Or start there with `-- --work=yard_anvil`.
2. Press **E**. The camera comes in. Point at the right half of the bar, middling far, and wait for yellow. **E**.
3. Point where it stands above the chalk, far out, and press **E** a few times. Then near, and hear and see the difference.
4. When it goes red, point right and **E**. This time heat the left half, and watch which way the same blows send it.
5. When you like it, warm the right end to orange, lift it, point left and **E**.
6. Press **E** for another. **Did you want to?** Is the second better, and do you know why?
7. Try to spoil one: blow hard and wait for white, or beat it dark.
8. **T** until night, and walk away to look at it from the fence. **V** while working, and the wheel. **Esc** gives your own zoom back.

Watch for: the camera coming in, whether the cursor lands where you expect with light blows, sound levels, and the frame rate at night.
