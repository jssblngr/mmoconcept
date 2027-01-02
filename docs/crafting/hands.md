# M0 · Hands, and how to add an activity

*Built 23 December 2026 from [the build spec](build.md#m0--hands). [Back to the overview](README.md).*

The seam that fishing, felling and the forge are built on. Nothing of it can be seen in the game yet: `data/making.json` is empty, and with it empty everything plays as before.

## Add an activity

You write three things and touch no others: `game/making/<kind>.gd` (the rules), `game/making/<kind>_view.gd` (how it looks), and your own block in `game/data/making.json`. Your suite and your page come on top.

This is a whole activity. `tests/hands.gd` takes it out of this page and runs it, so it works as written. [The post](../../game/tests/making/post.gd) is a fuller one, with Balance, a log that blocks the way, goods and harm.

**1. The rules**, `making/bell.gd`:

```gdscript
extends "res://making/work.gd"

# A bell. Pull as it swings back and it rings louder.
var swing := 0.0
var speed := 0.0
var rings := 0

func offer(_hand) -> String:
	return "Ring the bell"

func says(_hand) -> String:
	return "Pull"

func press(hand):
	# The cursor's distance is how hard.
	speed += tuning.pull*hand.heading.length()*(1.0 if speed>=0 else -.5)
	rings += 1
	if absf(speed)>tuning.loud:
		hand.say("The whole village hears it.")

func step(dt: float,_hands: Array,_air: Dictionary):
	speed += (-swing*9.0-speed*.4)*dt
	swing += speed*dt

func shown() -> Array:
	return [swing,rings]

func pose(hand) -> Array:
	return ["rope",.5+.4*hand.heading.length(),0.0]
```

**2. The view**, `making/bell_view.gd`:

```gdscript
extends "res://making/view.gd"

var bell: MeshInstance3D
var heard := 0

func build():
	bell = land.part(self,SphereMesh.new(),Vector3.UP*2,Vector3(.8,1,.8),"c9a24a")

func show_state(shown: Array,_mine: Array,_dt: float):
	bell.rotation.z = shown[0]
	if shown[1]!=heard:
		heard = shown[1]     # play the sound here

func tool(_name: String) -> Node3D:
	var rope := Node3D.new()
	land.part(rope,BoxMesh.new(),Vector3(0,0,-.5),Vector3(.03,.03,1.2),"d8c69a")
	return rope
```

**3. The block**, under `kinds` in `data/making.json`:

```json
"bell": {
	"about": "The bell on the green.",
	"reach": 3, "leash": 5, "sight": 40,
	"tuning": {"pull": 1.5, "loud": 2.0},
	"works": {
		"green_bell": {"at": [1656, 3940], "stand": [1654, 3940]}
	}
}
```

Then `godot -- --work=green_bell` starts solo play beside it. That is all.

### The calls

| Rules (`work.gd`) | When |
| --- | --- |
| `ready()` | Once. `at`, `tuning`, `rng`, `motion` and `works` are set |
| `away(point)` | Often. How far somebody there is from it. Decides who may begin, who has walked off and who sees it. A stretch of water answers with the distance to its bank |
| `offer(hand)` / `says(hand)` | The words after **E** for somebody near / at it. `""` offers nothing |
| `refuses(hand)` | On beginning. Why not, in words, or `""` |
| `join`, `press`, `swap`, `part(hand,why)` | They begin, press E, press Q (since 0.92, for something else ready in the hand), stop: `left`, `walked`, `threatened`, `fell`, `gone`, or `done` when you called `hand.done()` |
| `step(dt,hands,air)` | Every tick while anybody is in sight |
| `wake(seconds)` | Somebody came back after nobody was near for so long. Nothing was stepped meanwhile, so grow the tree here |
| `keeps(hand)` | True: they stand, steering only aims, and setting off ends it. False: they walk as usual |
| `solids()` | Circles that block walking. `row(from,to,thick)` makes a trunk or a log |
| `shown()`, `mine(hand)` | What everyone / only they are told |
| `pose(hand)` | `[tool, high, lean]`, both 0 to 1, for everyone to see |

**A hand** has `who`, `point`, `velocity`, `heading` (also while standing), `active` (walking), `torch`, `player` (Balance, Health), `book` (to look at, never to change), `delay` and `since`. It does things through `say`, `give`, `spend`, `hurt`, `turn`, `tell` (village gossip), `done` (there is nothing more for them to do here: they leave it within the tick, also straight from `join`), `tow` (being dragged, 3 m/s at most) and `patience(seconds)`, which is how long a moment stays open for this person's connection.

**`air`** has `hour`, `moon`, `tide`, `current.call(point)`, `water.call(point)` (depth in metres, 0 on land), `out.call(point)` (metres from the water's edge, below 0 on land) and `near.call(point,radius)`: hands for *everybody* living there, at a work or not. That is how a tree finds who is under it and how fish notice who is running on the bank.

### What to know before you start

- **Messages get lost.** Say how things are, and count what happens (`rings` above), so a missed message costs nothing.
- **Floats and vectors glide, everything else jumps.** Send an angle as a vector or it will spin the long way round. Send a whole number as an `int` if it must not glide.
- **What a person sees is old**: about 0.13 s of smoothing plus their connection. Judge a press with `hand.patience()`.
- **Send little.** A work should stay under 200 bytes, and one over 700 logs an error. A float costs 5 bytes, a vector 9, a small `int` 2. `PackedFloat32Array` costs 4 a number. Dictionaries can't be sent.
- **Solids are for things at rest.** They take hold about a second after `solids()` changes, on the same tick for everyone. Name the log as soon as its fall is certain. If it would cut off more than two square metres of ground it is not made solid at all, and people step over it. Residents don't walk round solids, so keep works off their paths.
- **What the cursor means is the view’s to say.** `steer(heading,offset)` turns where it is into the heading your rules get. While the cursor is needed for your work alone, have `pointing()` say so (since 0.120): then a stray left click doesn't set off walking. Esc always stops.
- **E belongs to the work while they are at it**, whoever strolls by. Before that, piles and residents come first.
- **Balance is saved** four times a second while it changes, as in a fight.
- **Numbers from JSON are floats.** `static func problems(tuning) -> Array` in your rules checks your own tuning, and the game won't start on a mistake.
- **News** needs its kind and words under `"news"` in your block, such as `{"landed": ["who","fish"]}`, and lines for it under `news` in `voices.json`.

## Measuring a game: the bench

`tests/making/bench.gd` runs works without a scene or a server, fast, with simulated players on a connection as slow as you like. A player is a function of what is on their screen.

```gdscript
var bench = Bench.new(7)                                  # the seed
var ann = bench.player("Ann",Vector2(1654,3940),careful,.15)   # 150 ms there and back
bench.run(60,func(): return ann.news.size()>0)            # seconds, or until
# ann.log, ann.goods, ann.news, ann.fight.player, bench.work("green_bell")

static func careful(sees: Dictionary) -> Array:           # [heading, walking, press]
	var pull: bool = not sees.at_it or sees.shown[1]==0 or sees.shown[0]>.2
	return [Vector2.RIGHT,false,pull]
```

`bench()` in `tests/hands.gd` has a careful, a careless and a hammering player to start from.

## Pictures

`tests/making/picture.gd` puts a view in any state and takes a picture at play zoom, without playing up to it. `tests/hands_views.gd` shows how. Five pictures take about 20 seconds with software rendering.

```sh
cd game && xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --rendering-driver opengl3 -s tests/hands_views.gd -- out=/tmp/pictures
```

| Offered | Held high | Falling, view turned |
| --- | --- | --- |
| ![](../art/making/hands_offered.jpg) | ![](../art/making/hands_high.jpg) | ![](../art/making/hands_falling.jpg) |

## Films

`tools/film.sh` films a simulated player at a work in the real game, through the real cursor and the **E** key, with the sounds. Always watch one before calling a view finished: the forge's film showed a white flash and text running out of its box, which no picture had. `mind` is a script in `game/tests/making/`, or a path to one anywhere.

```sh
sh tools/film.sh /tmp/forge.avi work=yard_anvil mind=smiths way=careful seconds=50
ffmpeg -i /tmp/forge.avi -vf "select='not(mod(n,12))',scale=480:-1,tile=5x6" -frames:v 1 /tmp/sheet.jpg   # one picture a second
```

## How it works

`hands.gd` keeps the works and the people at them. `world.gd` has one for shared play and `coast.gd` one for solo play. Solo packs and unpacks the same messages a client gets, so what works alone works together. `stage.gd` makes and frees the views and plays them a little behind the newest message.

**Solids and prediction.** A change is announced with the tick it takes hold on, half a second ahead. The client knows which tick the server will take each of its steps on, and replays each step against the circles of that tick. Both sides walk round the same log from the same step on. Whoever is inside a solid when it lands is not held: it lets them out any way they like.

**Shutting in.** Before a shape is laid, `passage.gd` walks round it, a few places a tick. If that way is blocked it looks over the ground within six metres, closes small nooks and gives up on shapes that cut off more.

**The wire.** `S_WORK` (110) goes on its own channel ten times a second, and at once when somebody begins or stops or a solid changes. It goes in a datagram of its own, whatever the snapshot takes: a person's own work always, then the nearest, then the rest by turns if there are more than one datagram holds.

## Changed in the contract

- `offer`, `says`, `away`, `keeps`, `pose`, `wake` and `ready` are new on a work, and `delay`, `torch`, `book`, `tow` and the calls above on a hand.
- `air` also has `out` and `near`.
- Once somebody is at a work, **E** is the work's before piles and residents. Otherwise Tarn walking past would lose you the fish.
- `solids()` takes hold a second late and may be turned down, as above.
- Works sleep with nobody in sight.

## Tested

On Linux, Godot 4.7.2, 23 December 2026.

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/hands.gd   # from game/. Parts: -- solids wire
sh tools/hands.sh                                  # a real server and two clients
NETEM="75 20 0.03" sh tools/hands.sh               # and over a poor connection
```

| | |
| --- | --- |
| Server time | Eight works with ten people at them add 0.22 to 0.28 ms a tick, messages included. Saving Balance as it changes costs about as much again, as it does in a fight |
| Message | 199 bytes with two works in sight and three people at them. The snapshot of ten people beside it is 1,195 at 0.74. Each is one datagram, which holds 1,363 (`Protocol.DATAGRAM` allows 1,350) |
| Walking round a falling post | No correction over 2 cm in 40 s at 80, 250 and 400 ms. At 150 ms with loss and jitter 224, and 235 on the same walk with no post |
| Real server and clients | Loopback, and 40 to 60 ms and 75 to 95 ms each way with 1% and 3% lost: every step passed, no correction at the log |
| Nobody shut in | 36 logs dropped against the houses of Pebblewick, 761 places tried: none shut in. Without the check, four were |
| The post, bench | Careful 36 felled, careless 16, hammering 4. At 150 ms: 36, 0, 4 |
| A view | The post draws 2 things and has no light |

Passed before and after: the seven core suites, `life.sh`, `content`, `lagoon`, `shared`, `shared.sh`, `online.sh`, `wire`, `accounts`, `sharing`, `chunking`, `folk`, `night`, `mayors_house`, `moonstone`, `water` and `ways`. `select` passed after. `relief` and `walls` fail with the same lines before and after, so they are not part of this.

**Not tested:** anything on a Mac, how it feels to a person, sound, real internet play, more than two real clients at once, and a full exported server (the water and data were read from an exported pack, run with the editor's binary).

## Mac route

There is nothing new to see, only things that should not have changed. Two minutes, solo, F5:

1. By the font at Pebblewick (East 1440, North 3935): **E** still rests, speaks to residents and picks up piles, as before.
2. **F** lights the torch, **Shift+F** changes hands. The code that holds the arm up was tidied, so look that it is still held up and ahead, standing and running.
3. **Next body**, on the development panel (**Shift+F12**), through a few bodies with the torch lit.
