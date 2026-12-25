extends RefCounted

# Somebody who chops wood without thinking about it, for tests/felling.gd and
# tests/making/film.gd: E at a tree, wait, E at the log, and on to the next one.
# way "plain" does that. "mashing" presses E all the time and lets the cursor
# go round. Given only what a player could see (bench.gd), and answers with
# [heading, walking, press].

const Felling = preload("res://making/felling.gd")
const Hands = preload("res://making/hands.gd")

var way := "plain"
var rng := RandomNumberGenerator.new()
var trees: Array = Hands.listed().filter(func(p): return p.kind=="felling")
var going := ""              # the tree they mean to have next
var ready_at := 0.0          # a person looks up before they press again
var pressed := 0             # how often they pressed E

func _init(way_: String,seeded:=1,_tuning:={}):
	way = way_
	rng.seed = seeded

func place(id: String) -> Vector2:
	return trees.filter(func(p): return p.id==id)[0].at

func act(sees: Dictionary) -> Array:
	if way=="mashing":
		return [Vector2.from_angle(sees.time*1.7)*.5,false,fmod(sees.time,.2)<.02]
	if sees.at_it:
		ready_at = sees.time+.7
		return [Vector2.from_angle(sees.time)*.3,false,false]
	# A log that lies there first, then the nearest tree that stands.
	var log_ := func(id): return sees.works.has(id) and sees.works[id][0]==Felling.LYING
	var up := func(id): return sees.works.has(id) and sees.works[id][0]==Felling.STANDING
	var falling := func(id): return sees.works.has(id) and sees.works[id][0]==Felling.FALLING
	if going=="" or not (log_.call(going) or up.call(going) or falling.call(going)):
		going = ""
		var near := INF
		for p in trees:
			var far: float = p.at.distance_to(sees.point)-(50.0 if log_.call(p.id) else 0.0)
			if (log_.call(p.id) or up.call(p.id)) and far<near:
				near = far
				going = p.id
	if going=="" or falling.call(going):
		ready_at = sees.time+.7
		return [Vector2.ZERO,false,false]
	if sees.id==going and sees.words!="":
		if sees.time<ready_at:
			return [Vector2.ZERO,false,false]
		ready_at = sees.time+1.0
		pressed += 1
		return [Vector2.ZERO,false,true]
	var to: Vector2 = place(going)-sees.point
	# Round whatever stands in the way, as people do.
	if fmod(sees.time,4.0)>3.0:
		to = to.rotated(.9)
	return [to.normalized()*.8,true,false]
