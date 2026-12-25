extends RefCounted

# Simulated anglers for making/fishing.gd, for tests/fishing.gd. Each one is a
# function of what is on their own screen (tests/making/bench.gd): the float,
# the arrow and the words. None of them can see anything the game does not show
# a person.
#
#   plain     watches, and answers after a third of a second
#   newcomer  answers after three quarters, and one time in eight the wrong way
#   mashing   presses E all the time, and answers as plain does
#   leaning   keeps the cursor on one side, whatever the fish does
#   asleep    hooks it, and then does nothing at all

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
var leans := 0               # the way they are pointing
var pull := [0,-1]           # the pull they are answering
var wrong := false

func _init(style_: String,work_: String,at_: Vector2,seeded:=1):
	style = style_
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
	line.words = sees.words
	if line.phase!=phase:
		change(line.phase,sees.time)
	# People answer what they saw a moment ago.
	queue.append(line)
	while queue.size()>1 and queue[1].time<=sees.time-(.75 if style=="newcomer" else .33):
		queue.pop_front()
	var saw: Dictionary = queue[0]
	match phase:
		Fishing.READY:
			leans = 0
			return [sea.rotated(rng.randf_range(-.8,.8))*rng.randf_range(.3,.8),false,press(sees.time,.15 if style=="mashing" else 1.0)]
		Fishing.WAITING:
			return [Vector2.ZERO,false,press(sees.time,.15) if style=="mashing" else saw.words=="Hook it" and press(sees.time,.6)]
		Fishing.FIGHT:
			if style=="leaning":
				leans = 1
			elif style!="asleep" and saw.side and saw.phase==Fishing.FIGHT:
				if pull!=[saw.side,saw.done]:
					pull = [saw.side,saw.done]
					wrong = style=="newcomer" and rng.randf()<.125
				leans = -saw.side if wrong else saw.side
			return [Vector2(leans,0),false,style=="mashing" and press(sees.time,.15)]
	return [Vector2.ZERO,false,style=="mashing" and press(sees.time,.15)]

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
