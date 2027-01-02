extends RefCounted

# Simulated anglers for making/fishing.gd, for tests/fishing.gd. Each one is a
# function of what is on their own screen (tests/making/bench.gd): the float,
# the ring, the arrow and the words. None of them can see anything the game does
# not show a person, and their cursor takes its time to get anywhere.
#
#   plain     watches, and answers after a third of a second
#   newcomer  answers after half a second to a whole one, and one time in eight the wrong way
#   mashing   presses E all the time, and answers as plain does
#   leaning   keeps the cursor on one side, whatever the fish does
#   circling  drives it round and round and looks at nothing. circling:.3 does
#             so that many times a second
#   asleep    leaves it on themselves, which hooks it, and then does nothing at all

const Fishing = preload("res://making/fishing.gd")

var style := "plain"
var work := ""
var at := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var sea := Vector2.LEFT      # which way the water lies
var phase := -1
var since := 0.0             # when this phase began
var casts := 0
var last_press := -9.0
var cast_at := -1.0
var bites := []              # seconds from cast to the hook going in
var fights := []             # seconds each fight took
var hooked := 0
var landed := 0
var lost := 0
var queue := []              # what they saw, waiting for them to notice
var hand := Vector2.ZERO     # where their cursor is: off themselves, 1 as far as an arrow
var moved := 0.0             # when it was last moved
var pull := [0,-1]           # the pull they are answering
var wrong := false
var late := .33              # how long they take to notice, this time
var turns := 1.0

func _init(style_: String,work_: String,at_: Vector2,seeded:=1):
	style = style_.get_slice(":",0)
	if ":" in style_:
		turns = float(style_.get_slice(":",1))
	work = work_
	at = at_
	rng.seed = seeded

func mind(sees: Dictionary) -> Array:
	if not sees.at_it:
		return [Vector2.ZERO,false,sees.id==work and press(sees.time,.5)]
	var mine: Array = sees.mine
	var line := {}
	for l in Fishing.read(sees.shown,at).lines:
		if mine.size()>1 and l.slot==mine[0]:
			line = l
	if line.is_empty():
		return [Vector2.ZERO,false,false]
	line.time = sees.time
	line.word = mine[1]
	if line.phase!=phase:
		change(line.phase,sees.time)
	# People answer what they saw a moment ago.
	queue.append(line)
	while queue.size()>1 and queue[1].time<=sees.time-late:
		queue.pop_front()
	var saw: Dictionary = queue[0]
	var dt := clampf(sees.time-moved,0,.05)
	moved = sees.time
	match phase:
		Fishing.READY:
			return [hand,false,press(sees.time,.15 if style=="mashing" else 1.0)]
		Fishing.WAITING:
			# Where it pointed for the cast, until they have seen the bite.
			if saw.word==Fishing.BITE or style=="asleep":
				reach(Vector2.ZERO,dt)
		Fishing.FIGHT:
			if style=="leaning":
				reach(Vector2.RIGHT,dt)
			elif style=="circling":
				hand = Vector2.from_angle(sees.time*TAU*turns)
			elif style!="asleep" and saw.pull and saw.phase==Fishing.FIGHT:
				if pull!=[saw.pull,saw.done]:
					pull = [saw.pull,saw.done]
					wrong = style=="newcomer" and rng.randf()<.125
					notice()
				reach(Fishing.course(saw.pull)*(-1 if wrong else 1),dt)
	return [hand,false,style=="mashing" and press(sees.time,.15)]

# From one arrow to the one across takes them 0.4 seconds, and a slow one 0.7.
func reach(to: Vector2,dt: float):
	hand = hand.move_toward(to,dt*(3.0 if style=="newcomer" else 5.0))

func press(time: float,gap: float) -> bool:
	if time-last_press<gap or time-since<gap:
		return false
	last_press = time
	return true

func change(to: int,time: float):
	if phase==Fishing.FIGHT:
		if to==Fishing.HOLDING:
			landed += 1
			fights.append(time-since)
		else:
			lost += 1
	if to==Fishing.READY:
		hand = sea.rotated(rng.randf_range(-.8,.8))*rng.randf_range(.3,.8)
	if to==Fishing.FLYING:
		cast_at = time
		casts += 1
	if to==Fishing.FIGHT:
		hooked += 1
		bites.append(time-cast_at)
	phase = to
	since = time
	queue.clear()
	pull = [0,-1]
	notice()

func notice():
	late = rng.randf_range(.5,1.0) if style=="newcomer" else .33
