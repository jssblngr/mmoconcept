extends Node3D

# The works a player can see (making/view.gd), made, fed and freed as they come
# and go. The same for solo and shared play: receive() gets what
# protocol.gd decode_work read, ten times a second, and advance() runs each
# step. Between messages it plays a little behind the newest, so that what
# moves, moves evenly.

const Hands = preload("res://making/hands.gd")
const BEHIND := 8            # ticks drawn behind the newest message
const KEPT := 8              # messages kept
const GONE := 90             # ticks without a word before a view goes
const EDGE := 6.0            # metres beyond sight

var coast
var places := []             # Hands.listed()
var spots := []
var views := {}              # place -> [view, samples, tick last heard]
var words := ""
var about := -1
var at_it := false
var tick := -1
var silence := 0             # steps since the last message
var cursor := 0.0
var mine := []               # [tick, mine], newest last
var _wielding := {}          # who -> [the actor, the name of the tool]

func build(owner_):
	coast = owner_
	places = Hands.listed()
	spots = places.map(func(p): return p.at)

func clear():
	for place in views.keys():
		drop(place)
	for who in _wielding.keys():
		let_go(who)
	words = ""
	about = -1
	at_it = false
	tick = -1
	mine.clear()

# The work this player is at or could begin, by its id, or "".
func id() -> String:
	return places[about].id if about>=0 and about<places.size() else ""

# At something that their hands can't be taken off. With a rod in them they can: whatever
# they take up instead, they are through fishing (hands.gd tied).
func tied() -> bool:
	return at_it and not coast.book.in_hands()

# Whether what they could begin here takes both hands.
func takes_hands() -> bool:
	return about>=0 and places[about].kind=="fishing"

func offered() -> bool:
	return about>=0 and not at_it and words!=""

func receive(frame: Dictionary):
	if frame.is_empty() or frame.tick<tick:
		return
	if tick<0 or frame.tick-cursor>60:
		cursor = frame.tick-BEHIND
	tick = frame.tick
	silence = 0
	about = frame.about
	at_it = frame.at_it
	words = frame.words
	mine.append([tick,frame.mine])
	if mine.size()>KEPT:
		mine.pop_front()
	for w in frame.works:
		if not views.has(w.place):
			var view = raise(w.place)
			if not view:
				continue
			views[w.place] = [view,[],tick]
		var entry: Array = views[w.place]
		entry[0].latest = w.shown
		entry[1].append([tick,w.shown,w.people])
		if entry[1].size()>KEPT:
			entry[1].pop_front()
		entry[2] = tick

func raise(place: int):
	var p: Dictionary = places[place]
	var view = load(p.script+"_view.gd").new()
	view.id = p.id
	view.kind = p.kind
	view.at = p.at
	view.tuning = p.tuning
	view.coast = coast
	view.land = coast.land
	add_child(view)
	view.position = coast.land.at(p.at.x,p.at.y)
	view.build()
	view.reset_physics_interpolation()
	return view

func drop(place: int):
	views[place][0].queue_free()
	views.erase(place)

func pressed():
	if at_it and views.has(about):
		views[about][0].pressed()

func steer(heading: Vector2,offset: Vector2) -> Vector2:
	return views[about][0].steer(heading,offset) if at_it and views.has(about) else heading

func pointing() -> bool:
	return at_it and views.has(about) and views[about][0].pointing()

func advance(dt: float):
	if tick<0:
		return
	silence += 1
	if silence>GONE:
		clear()
		return
	# Keep near BEHIND: a little faster or slower rather than a jump.
	cursor += dt*60*clampf(1.0+(tick-BEHIND-cursor)*.02,.8,1.25)
	cursor = minf(cursor,tick)
	var held := {}
	var here: Vector2 = coast.motion.point
	for place in views.keys():
		var entry: Array = views[place]
		if tick-entry[2]>GONE or here.distance_to(places[place].at)>places[place].sight+EDGE+60.0:
			drop(place)
			continue
		var pair := between(entry[1])
		var own := between(mine) if at_it and place==about else []
		entry[0].show_state(blend(pair[0][1],pair[1][1],pair[2]),blend(own[0][1],own[1][1],own[2]) if own else [],dt)
		for person in pair[0][2]:
			var next: Array = pair[1][2].filter(func(o): return o[0]==person[0])
			held[person[0]] = [entry[0],blend(person[1],next[0][1],pair[2]) if next else person[1]]
	for who in _wielding.keys():
		if not held.has(who) or held[who][1].is_empty():
			let_go(who)
	for who in held:
		if held[who][1].size()==3:
			wield(who,held[who][0],held[who][1])

# The messages either side of the cursor, and how far between them it is.
func between(samples: Array) -> Array:
	while samples.size()>1 and samples[1][0]<=cursor:
		samples.pop_front()
	var a: Array = samples[0]
	if samples.size()<2 or a[0]>=cursor:
		return [a,a,0.0]
	return [a,samples[1],(cursor-a[0])/(samples[1][0]-a[0])]

# Floats and vectors move evenly. Everything else changes when it changes.
static func blend(a,b,t: float):
	if t<=0 or typeof(a)!=typeof(b):
		return a
	match typeof(a):
		TYPE_FLOAT, TYPE_VECTOR2, TYPE_VECTOR3:
			return lerp(a,b,t)
		TYPE_ARRAY, TYPE_PACKED_FLOAT32_ARRAY:
			if a.size()!=b.size():
				return a
			var out = a.duplicate()
			for i in a.size():
				out[i] = blend(a[i],b[i],t)
			return out
	return a

# ---------------------------------------------------------------- in hand

func actor(who: String):
	if coast.net:
		return coast.hero if who==coast.net.who else coast.net.others.get(who)
	return coast.hero

func wield(who: String,view,pose: Array):
	var one = actor(who)
	if not one:
		return
	var now: Array = _wielding.get(who,[null,""])
	if now[0]!=one or now[1]!=str(pose[0]) or not one.tool:
		let_go(who)
		var thing: Node3D = view.tool(str(pose[0]))
		if not thing:
			return
		one.wield(thing)
		_wielding[who] = [one,str(pose[0])]
	one.tool_pose = Vector2(clampf(pose[1],0,1),clampf(pose[2],0,1))

func let_go(who: String):
	if _wielding.has(who):
		if is_instance_valid(_wielding[who][0]):
			_wielding[who][0].wield(null)
		_wielding.erase(who)
