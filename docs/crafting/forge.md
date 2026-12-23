# M3 · The forge

*Built 23 December 2026 from [the game in each craft](play.md#the-forge) and [the build spec](build.md#m3--the-forge). **Spoilers.** [Back to the overview](README.md).*

One iron bar, one shape, an axe head. A fire, an anvil and a trough in the Fighter's Yard in Pebblewick. Nothing is saved and nothing goes in the satchel.

![One bar: warming, drawn out, the eye filled, cherry red, quenched, and beside its chalk](../art/making/forge_strip.jpg)

## How it plays

| | Point | How far off | E |
| --- | --- | --- | --- |
| **Fire** | At the part of the bar to heat | How hard the bellows blow | Lifts it out |
| **Anvil** | Along the bar | The weight of the blow | Strikes |
| | Just past the end of the bar | The weight of the blow | Strikes the end, and the bar swells where it is brightest |
| | Well to the right, at the fire | – | Back into the fire |
| | Well to the left, at the trough | – | Quenches it |

A white chalk line on the bar is the shape you want. A chalk hammer hangs over the place your own would fall, higher and larger the harder you mean it. The line at the bottom says the same in words, with the colour: *Strike hard · orange*.

**The one idea that makes it a game: metal runs to the brighter side.** So where you heat decides where your blows send the iron. Heat the end and strike beside it, and the blade grows. Turn the heat round to the other side and the same blows fill the eye. Heat the eye alone and strike the *end*, and the whole bar is driven up into it. Nobody is told this beforehand. The picture shows it, and the last words about a head say what to do next time.

The rest follows from thickness and heat:

- A **heavy** blow takes from one place and piles it on both sides. A **light** one evens a place out and does little else. Heavy alone leaves ridges, light alone never makes a shape.
- **Thin metal** loses its colour first and burns first. The edge you just made is the first thing to lose.
- **Blown gently** the fire can never burn the bar. Blown hard it is more than twice as quick, and spits white if you look away.
- **Struck dark** it clanks and hardly moves. Two or three hard blows like that and it cracks.
- About half the bars have a **seam**, a thin dark line. A blow at yellow closes it. Struck dull, or quenched too hot, it opens.
- **Every heat eats a little.** There is iron to spare for about five. After ten the chalk can't be filled.
- **The quench** is judged by the colour of the edge, by the very word on the line: a clear ringing hiss at red and orange, a scream and ticking at yellow, a dull gurgle when dark.
- **No two bars are alike**, from short and stout to long and lean with little in the eye. Nobody's first is a lean one, or has a seam.

Then two lines, from nothing but the bar. *An axe head, keen and light. Near the chalk, and sound.* And the one thing that would have helped most: *The edge never got its metal. Heat the edge side, and it runs that way.* If a heat gained nothing, the smith turns the bar over and sees the first half of that, what is wrong, while there is time to do something about it. What to do comes with the finished head. The last two heads lie on the plank by the hearth, so the second can be held against the first.

![A lean bar: the eye bright, before and after three blows on the end](../art/making/forge_end.jpg)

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

`tests/making/smiths.gd`, 20 bars each, of every kind. Near: 1 is on the chalk, 0 no closer than the bar began. These are the numbers after the changes below.

| Smith | Delay | Near | Heats | Cracked | Seconds |
| --- | --- | --- | --- | --- | --- |
| **Careful**: thinks one blow ahead, with an unsteady hand | 0 | **0.85**, worst 0.79 | 5.0 | 1 of 20 | 35 |
| | 150 ms | **0.86**, worst 0.77 | 5.0 | 2 | 36 |
| **Careless**: looks every 1.5 s, always full weight | 0 | 0.32 | 5.0 | 14 | 110, five unfinished |
| | 150 ms | 0.29 | 5.0 | 15 | 80 |
| **Hammering**: E held down, cursor going round | 0 and 150 ms | 0.00 | 3.0 | 0 | 5 |

Then lazier plans, to beat it:

| Plan | Near |
| --- | --- |
| Full weight on whatever stands highest above the chalk | 0.45 |
| Knows the fire, strikes anywhere | 0.31 |
| Full weight, end to end and round again | 0.10 |
| Full weight on the hottest spot | 0.00 |
| Heat the eye and strike the end, always | 0.00 |

Someone hammering used to quench the raw bar within two seconds, and the gentle fire used to stop at orange and take 14 seconds. It now takes about five to reach yellow.

### Somebody ordinary

The careful smith tries every blow on a copy of the rules, and the careless one hardly looks. Neither is a person. So there is a third, **middling**: the right idea, everything seen half a second late, a thumb's width off one time in five, a bit too hard or too soft, and a second's look away in every heat. They strike what stands above the chalk. That metal runs to the brighter side they only know after seeing it happen three times or being told by the last line, and the same smith beats three bars.

64 people, three bars each, at 80 ms:

| | First bar | Second | Third |
| --- | --- | --- | --- |
| **Near** | **0.64** | **0.72** | **0.74** |
| Worst of the 64 | 0.42 | 0.34 | 0.25 |
| Something like an axe head (0.4 and more) | 64 | 62 | 63 |
| Seconds | 77 | 72 | 68 |
| Heats | 5.7 | 5.7 | 5.4 |
| Cracked, burnt | 0, 0 | 1, 0 | 2, 0 |
| Quenched too cold | 17 | 10 | 17 |
| Two or more heats that gained nothing | 38 | 27 | 27 |

The same hands with nothing learnt, 32 people: 0.62, 0.60, 0.57. The bars get harder after the first, so the third is 0.17 better for what was learnt.

**What they found, and what was done.** On the first build they got to 0.60 on the first bar and 0.57 on the third. They learnt, and it gained them nothing.

| Found | Done |
| --- | --- |
| Lean bars ended at 0.25 to 0.56 whatever was tried. What they lack is metal in the eye, six pieces from where it lies, and no blow could bring it there | **A blow on the end**, with only the eye bright. It is how a smith does it, and it is the same idea again |
| Two or more heats that gained nothing, on 21 first bars of 30, with the advice only after the quench | What is wrong is said once in the middle. Saying the cure there too was tried and taken out: the first bar rose to 0.71 and the third had nothing left to teach |
| The last line said the metal *ran down to the blade* when it had never been in the eye, and *the edge is too thick* when it had run past the chalk | Each fault is named for what it is, with what to do |
| A quarter of first bars were nothing like an axe head, all lean ones | Nobody's first bar is lean |
| The line said *the edge is red*, and the quench then said *too cold* | The quench goes by the same words |
| Pressing twice to put the bar in took it out again | It stays in for most of a second |
| Hard blows on red iron, for nothing | The line says *red, barely moves* |

A stronger pull to the brighter side was tried as well, two and three times what it is. It changed nothing worth having, so `pull` is where it was.

**With a friend** (12 bars, both 80 ms, on the first build): as near (0.77 against 0.79), 32 seconds against 38, the same number of heats. The friend in the test does not plan with the smith. Two people talking should do better.

**Cost.** 0.04 ms a tick on the server with two at it. 176 bytes with two short names. The view adds 14 draws, 5,000 primitives, one light without shadows while somebody works, and 0.2 ms a step here. After dark that light is one more than the eight `lamps.gd` allows for, so on some surfaces one distant lamp may give way to it.

## Tuning

All in the `forge` block of `game/data/making.json`, which explains each number. The ones to try first:

- `cool`: how long a heat lasts. Lower gives more blows to a heat and less hurry.
- `drive` and `even`: what heavy and light blows move.
- `ram`: how much a blow on the end shortens the bar.
- `spare`: iron to lose. Lower makes each heat dearer.
- `CLOSE` in `forge_view.gd`: how near the camera comes.
- `CHALK` in `forge.gd` is the shape. Another list is another tool.

## Sounds and models

All original, made in code. `tools/forge_sounds.py` writes the nine sounds in `game/making/forge/` (172 KB) from sines and noise. The anvil, hearth, trough and tools are built in `forge_view.gd`. Nothing was downloaded, so there is nobody to credit. F8, F1 and F2 work on them as on the rest.

## Tested

Linux, Godot 4.7.2, software rendering.

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/forge.gd   # from game/. Parts: -- metal hands company strangers yard solo smiths learning
sh tools/forge.sh                                  # a real server and two clients at one bar
NETEM="75 20 0.03" sh tools/forge.sh               # and over a poor connection
xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --rendering-driver opengl3 -s tests/forge_views.gd -- out=/tmp/pictures   # from game/
```

- The seven core suites, `life.sh`, `content`, `hands`, `folk` and `shared.sh` pass before and after.
- 20 bars struck 60 times each at random, on the end too: no metal made or lost.
- From every side they are walked to their place. Residents through a day: none enters it.
- The real clients passed on loopback and with 75 ms each way, 20 ms of jitter and 3% lost, with the smith's line dropping in the middle.

**Not tested.** Whether it is fun, or whether a person learns as the middling smith does: their habits are guesses. Any person's hands on a real mouse or trackpad. The sounds: nobody has heard them. The Mac, its frame rate, and moving pictures of any kind. An exported build.

## The weakest part

The blow on the end is what a lean bar needs, and a person who never points past the end only hears of it from the last line about a head. If the second bar feels as hopeless as a lean one did, say it sooner. After that:

- Three or four heats was the aim. The careful smith takes five and the middling five or six, one of them often only to warm the edge for the quench.
- Even on a third bar, two in five of the middling smiths spend two heats that gain nothing, polishing what their hand can't polish. *There is little to put right in it* is meant to tell them to stop.
- A true head is nearly always *keen* or *plain*, because the chalk is keen. *Stout* and *heavy* are there for those who leave the chalk on purpose, and nothing says so yet.
- The arm has one gesture, so the hammer in the hand and the place it lands only roughly agree. The chalk hammer is the honest one.

## Mac route

Five minutes, solo, F5, then **F3**.

1. Go to East 1496, North 3922: the open side of the Fighter's Yard, east of the font, past the grindstone. Or start there with `-- --work=yard_anvil`.
2. Press **E**. The camera comes in. Point at the right half of the bar, middling far, and wait for yellow. **E**.
3. Point where it stands above the chalk, far out, and press **E** a few times. Then near, and hear and see the difference.
4. When it goes red, point right and **E**. This time heat the left half, and watch which way the same blows send it.
5. On a long, lean bar: heat only the eye, at the left, then point just past the right end, far out, and **E**.
6. When you like it, warm the right end to orange, lift it, point left and **E**.
7. Press **E** for another. **Did you want to?** Is the second better, and do you know why?
8. Try to spoil one: blow hard and wait for white, or beat it dark.
9. **T** until night, and walk away to look at it from the fence. **V** while working, and the wheel. **Esc** gives your own zoom back.

Watch for: the camera coming in, whether the cursor lands where you expect with light blows, sound levels, and the frame rate at night.
