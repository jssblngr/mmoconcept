# A measurement, not a pass/fail suite: how long a fresh solo traveller,
# played by a simple bot, takes to earn the experience for a first, second
# and third rank (40, 120 and 240). Written only against what 0.38 and 0.39
# share, so the same file runs on either to compare them.
#
# The bot walks straight at the nearest creature that still teaches it
# (moving on once a kind teaches less than half its full amount),
# swings until it falls, and goes back to the font's well to heal when hurt
# (the walk there and back is counted, not simulated). It never trains, so
# its saved experience counts toward standing just as trained ranks would.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/first_ranks.gd
extends SceneTree

const Motion = preload("res://motion.gd")
const Encounter = preload("res://encounter.gd")
const Book = preload("res://wardrobe.gd")
const DT := 1.0/60
const WALK := 5.0
const LIMIT := 90.0*60

var e: Encounter
var book: Book
var useless := {}
var banned := {}
var seconds := 0.0
var kills := {}
var falls := 0
var heals := 0

func _initialize():
	var motion := Motion.new()
	if motion.has_method("index_map"):
		motion.index_map()
	e = Encounter.new(motion)
	e.spawn_rng.seed = 7
	e.rng.seed = 7
	e.populate()
	book = Book.new()
	book.bind(e)
	e.defeated.connect(func(kind,_point):
		var got: int = book.learn(kind)
		kills[kind.name] = kills.get(kind.name,0)+1
		# A player moves on once a kind teaches noticeably less (in 0.38 it
		# taught all or nothing).
		if got<kind.xp/2.0:
			useless[kind.name] = true)
	var well: Vector2 = Motion.START
	var marks := [40,120,240]
	var reached := {}
	var target = null
	var progress := INF
	var since := 0.0
	while seconds<LIMIT and reached.size()<marks.size():
		for m in marks:
			if not reached.has(m) and book.practice>=m:
				reached[m] = seconds
		var p = e.player
		if p.health<=0 or (p.health<p.vitality*.4 and not threatened()):
			# Back to the well and out again.
			if p.health<=0:
				falls += 1
				seconds += 30.0
			heals += 1
			seconds += 2*e.motion.point.distance_to(well)/WALK+8.0
			p.health = p.vitality
			p.balance = p.capacity
			continue
		if target==null or target.health<=0 or useless.has(target.definition.name) or banned.get(target,-1.0)>seconds:
			target = choose()
			progress = INF
			since = 0.0
			if target==null:
				seconds += 1.0
				for s in e.actors:
					if s.health<=0:
						e.advance_respawn(s,1.0)
				continue
		var d: float = e.motion.point.distance_to(target.point)
		if d<progress-.5:
			progress = d
			since = 0.0
		since += DT
		if since>6.0:
			banned[target] = seconds+120.0
			target = null
			continue
		e.step(e.motion.point.direction_to(target.point),true,DT)
		seconds += DT
	print("First ranks (minutes of play): ",", ".join(marks.map(func(m): return "%d xp %s" % [m,("%.1f" % (reached[m]/60.0)) if reached.has(m) else "not reached"])))
	print("Kills ",kills," falls ",falls," trips to the well ",heals)
	quit()

func threatened() -> bool:
	for s in e.actors:
		if s.health>0 and s.alert and s.point.distance_to(e.motion.point)<8:
			return true
	return false

func choose():
	var best = null
	var nearest := INF
	for s in e.actors:
		if s.health<=0 or useless.has(s.definition.name) or banned.get(s,-1.0)>seconds:
			continue
		var d: float = s.point.distance_to(e.motion.point)
		if d<nearest:
			nearest = d
			best = s
	return best
