extends RefCounted

# Simulated anglers for making/fishing.gd, for tests/fishing.gd. Each one is a
# function of what is on their own screen (tests/making/bench.gd): the float,
# where the line enters the water, how it is bent and the few words. None of
# them can see anything the game does not show a person.

const Fishing = preload("res://making/fishing.gd")
const Fish = preload("res://making/fishing_fish.gd")

var style := "careful"
var work := ""
var at := Vector2.ZERO
var target := Vector2.INF    # where to cast, or at the nearest fish seen
var rng := RandomNumberGenerator.new()
var sea := Vector2.LEFT      # which way the water lies
var ashore := Vector2.INF    # the middle of the pier's landward end, to walk a big one to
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
var struck := 0
var notice := 0.0            # the reaction still running
var seen_way := Vector2.ZERO
var side := 1.0
var flat_since := -1.0
var dips := -1
var react := .28             # seconds a person takes to answer

func _init(style_: String,work_: String,at_: Vector2,seeded:=1):
	style = style_
	work = work_
	at = at_
	rng.seed = seeded

var queue := []              # what they saw, waiting for them to notice

func mind(sees: Dictionary) -> Array:
	if not sees.at_it:
		return [Vector2.ZERO,false,sees.id==work and sees.time>last_press+.5 and pressed(sees)]
	var now := Fishing.read(sees.shown,at)
	var mine: Array = sees.mine
	if mine.size()<2:
		return [Vector2.ZERO,false,false]
	var line := {}
	for l in now.lines:
		if l.slot==mine[0]:
			line = l
	if line.is_empty():
		return [Vector2.ZERO,false,false]
	line.word = mine[1]
	line.fish = now.fish
	line.time = sees.time
	line.words = sees.words
	line.balance = sees.balance
	line.point = sees.point
	if line.phase!=phase:
		change(line.phase,sees.time)
	# People answer what they saw a moment ago.
	queue.append(line)
	var late: float = {"careless":.75,"middling":.5}.get(style,react)
	while queue.size()>1 and queue[1].time<=sees.time-late:
		queue.pop_front()
	return call(style,queue[0],line)

func change(to: int,time: float):
	if phase==Fishing.FIGHT and to==Fishing.HOLDING:
		landed += 1
		fights.append(time-since)
	elif phase==Fishing.FIGHT and to!=Fishing.FIGHT:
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
	flat_since = -1
	settled = false
	dips = -1

func pressed(sees) -> bool:
	last_press = sees.time
	return true

# Where to cast: a little beyond the nearest fish that shows, or where told.
func aim(now: Dictionary) -> Vector2:
	var goal := target
	var best := 12.5
	if not goal.is_finite():
		goal = now.point+sea.rotated(rng.randf_range(-.8,.8))*rng.randf_range(6,10)
		for fish in now.fish:
			var d: float = fish.spot.distance_to(now.point)
			if d<best and d>3 and fish.shape!=3:
				best = d
				goal = fish.spot-fish.way*1.2+Vector2.from_angle(rng.randf()*TAU)*.8
	return cursor(goal-now.point)

static func cursor(to: Vector2) -> Vector2:
	return to.normalized()*clampf((to.length()-3.0)/10.0,.06,1.0)

func careful(saw: Dictionary,now: Dictionary) -> Array:
	match int(now.phase):
		Fishing.READY:
			var go: bool = now.time-since>.9 and now.time-last_press>.5
			return [aim(now),false,go and pressed(now)]
		Fishing.WAITING:
			return [cursor(now.spot-now.point),false,now.time-last_press>.4 and take(saw) and pressed(now)]
		Fishing.FIGHT:
			return fight(saw,now)
		Fishing.HOLDING:
			return [(now.point-now.spot) if now.point!=now.spot else Vector2.RIGHT*.0,false,now.time-since>1.6 and now.time-last_press>.5 and pressed(now)]
	return [Vector2.ZERO,false,false]

# Whether what they saw was the real thing: under and staying under, lying
# flat, or gliding off and not stopping.
func take(saw: Dictionary) -> bool:
	if saw.time-since<1.0:
		return false
	if not settled:
		# Where it came to rest after the cast.
		settled = true
		glide_from = saw.spot
		glide_start = saw.spot
		glide_time = saw.time-9
	if saw.sink>.8 or saw.sink<-.85:
		if flat_since<0:
			flat_since = saw.time
		return true
	flat_since = -1
	# Gliding: farther than a shuffle from where it lay.
	if glide_from.distance_to(saw.spot)>.004:
		if saw.time-glide_time>.25:
			glide_start = saw.spot
		glide_time = saw.time
	glide_from = saw.spot
	return still_water and glide_start.distance_to(saw.spot)>.52 and saw.time-glide_time<.15

var settled := false
var still_water := true
var glide_from := Vector2.ZERO
var glide_start := Vector2.ZERO
var glide_time := -9.0

func fight(saw: Dictionary,now: Dictionary) -> Array:
	var toward: Vector2 = (now.point-now.spot).normalized()
	var press: bool = now.words in ["Land it"] and now.time-last_press>.5
	var pull := toward*.85
	var walk := false
	match int(saw.mode):
		Fish.GATHER, Fish.RUN:
			# Across its path, on whichever side is nearer to bringing it in.
			var way: Vector2 = saw.way
			var across := way.orthogonal()
			if across.dot(toward)<-.05 or (absf(across.dot(toward))<=.05 and side<0):
				across = -across
			pull = across*.95
			if way.dot(toward)>.5:
				pull = toward
			if saw.mode==Fish.GATHER:
				pull = across*.45
		Fish.LEAP:
			pull = -toward*.1
		Fish.STUCK:
			pull = toward.orthogonal()*side*.95
		Fish.HELD:
			pull = -toward*.1
	if saw.word==Fishing.SINGING:
		pull *= .3
	if saw.word==Fishing.ROUND:
		pull = -toward*.1
	if saw.word==Fishing.SLACK:
		pull = toward
	if saw.word==Fishing.ARMS:
		pull = pull*.5
	if ashore.is_finite() and saw.mode==Fish.SPENT and now.point.distance_to(now.spot)<14:
		# Down the gangway, and round to the sand on the fish's side.
		var side_of := Vector2(ashore.x,ashore.y+(5.5 if now.spot.y>ashore.y else -5.5))
		var foot := Vector2(1327.5,ashore.y)
		if now.point.x<ashore.x-29.5 and absf(now.point.y-ashore.y)>1.2:
			# Off the pier's head first.
			pull = Vector2(0,signf(ashore.y-now.point.y))*.5
			walk = true
		elif absf(now.point.y-ashore.y)<2.6 and now.point.x<1326.8:
			pull = (foot-now.point).normalized()*.5
			walk = true
		elif now.point.distance_to(side_of)>1.0:
			pull = (side_of-now.point).normalized()*.5
			walk = true
	return [pull,walk,press and pressed(now)]

# Somebody on their first evening: has the right idea and reads the screen, but
# answers after half a second, aims up to 25 degrees off, and is surprised by
# every run: holds on at half strength for a second before leaning across.
var mood := -1
var mood_since := 0.0
var astray := 0.0
func middling(saw: Dictionary,now: Dictionary) -> Array:
	var act := careful(saw,now)
	if now.phase!=Fishing.FIGHT:
		return act
	if saw.mode!=mood:
		mood = saw.mode
		mood_since = now.time
		astray = deg_to_rad(rng.randf_range(-25,25))
	if saw.mode==Fish.GATHER or saw.mode==Fish.RUN and now.time-mood_since<1.0:
		act[0] = (now.point-now.spot).normalized()*.5
	if not act[1]:
		act[0] = act[0].rotated(astray)
	return act

# Answers late, pulls with everything and only ever backwards, and strikes at
# the first thing that moves about half the time.
func careless(saw: Dictionary,now: Dictionary) -> Array:
	match int(now.phase):
		Fishing.READY:
			return [aim(now),false,now.time-since>.6 and now.time-last_press>.5 and pressed(now)]
		Fishing.WAITING:
			var moved: bool = saw.dips+saw.rocks*8!=dips
			if dips<0:
				moved = false
			dips = saw.dips+saw.rocks*8
			var jumpy: bool = moved and rng.randf()<.35
			return [cursor(now.spot-now.point),false,now.time-last_press>.4 and (jumpy or take(saw)) and pressed(now)]
		Fishing.FIGHT:
			var toward: Vector2 = (now.point-now.spot).normalized()
			var pull := toward
			if saw.mode==Fish.RUN and rng.randf()<.5:
				pull = toward
			if saw.word==Fishing.SINGING:
				pull = toward*.6
			return [pull,false,now.words=="Land it" and now.time-last_press>.5 and pressed(now)]
	return [Vector2.ZERO,false,now.phase==Fishing.HOLDING and now.time-last_press>.5 and pressed(now)]

func hammering(_saw: Dictionary,now: Dictionary) -> Array:
	var press: bool = now.time-last_press>.15 and pressed(now)
	if now.phase in [Fishing.READY,Fishing.WAITING,Fishing.FLYING]:
		return [aim(now) if now.phase==Fishing.READY else cursor(now.spot-now.point),false,press]
	return [(now.point-now.spot).normalized(),false,press]

# ---- cleverer cheats, each with a careful hand at everything else

# Always across, whatever it is doing.
func across(saw: Dictionary,now: Dictionary) -> Array:
	if now.phase!=Fishing.FIGHT:
		return careful(saw,now)
	var toward: Vector2 = (now.point-now.spot).normalized()
	return [toward.orthogonal(),false,now.words=="Land it" and now.time-last_press>.5 and pressed(now)]

# Never pulls: lets it tire itself out.
func never(saw: Dictionary,now: Dictionary) -> Array:
	if now.phase!=Fishing.FIGHT:
		return careful(saw,now)
	return [(now.spot-now.point).normalized()*.1,false,now.words=="Land it" and now.time-last_press>.5 and pressed(now)]

# Half strength straight back, always: not enough to break anything.
func steady(saw: Dictionary,now: Dictionary) -> Array:
	if now.phase!=Fishing.FIGHT:
		return careful(saw,now)
	return [(now.point-now.spot).normalized()*.55,false,now.words=="Land it" and now.time-last_press>.5 and pressed(now)]

# Straight back with everything, and lets go when the line sings.
func seesaw(saw: Dictionary,now: Dictionary) -> Array:
	if now.phase!=Fishing.FIGHT:
		return careful(saw,now)
	return [(now.point-now.spot).normalized()*(.12 if now.word==Fishing.SINGING else 1.0),false,now.words=="Land it" and now.time-last_press>.5 and pressed(now)]

# Halfway between back and across, at full strength, always.
func slant(saw: Dictionary,now: Dictionary) -> Array:
	if now.phase!=Fishing.FIGHT:
		return careful(saw,now)
	return [(now.point-now.spot).normalized().rotated(.8),false,now.words=="Land it" and now.time-last_press>.5 and pressed(now)]

# Strikes at every twitch.
func twitchy(saw: Dictionary,now: Dictionary) -> Array:
	if now.phase!=Fishing.WAITING:
		return careful(saw,now)
	var moved: bool = dips>=0 and saw.dips+saw.rocks*8!=dips
	dips = saw.dips+saw.rocks*8
	return [cursor(now.spot-now.point),false,(moved or take(saw)) and now.time-last_press>.4 and pressed(now)]
