# Moonpool, since nobody needs it to become a Healer (0.62): the old stones, the
# way over by night (tests/lagoon.gd), Seren and Pip are all there, and nobody
# is made anything by them. The way to the ember is in tests/ember.gd.
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Residents = preload("res://residents.gd")
const Places = preload("res://tests/places.gd")
var w
var g
var failures := 0
var number := 0

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func act(id: String,key:="") -> Dictionary:
	number += 1
	return w.action(g,number,"answer" if key else "meet",id,key)

func walk(to: Vector2):
	var m = g.fight.motion
	for i in 2400:
		if m.point.distance_to(to)<.35:
			g.halt()
			return
		w.steer(g,g.sequence+1,m.point.direction_to(to),true)
		w.step()
	check(false,"stopped at %s on way to %s" % [m.point,to])

func uphill(to: Vector2):
	var m = g.fight.motion
	var path := Places.route(m,m.point,to)
	check(not path.is_empty(),"open hillside")
	for p in path:
		walk(p)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	var m := Motion.new()
	m.index_map()
	w = World.new(m,"user://trial")
	w.clock.hour = 23.0
	w.clock.moon = 14.0
	var beach := Vector2(1440,5998.5)
	var pool: Vector2 = Residents.PEOPLE.moonwright.place+Vector2(0,-1.5)
	check(w.join("Pearl",2)=="","a traveller")
	g = w.people.Pearl
	g.book.absorb(12)
	g.fight.motion.point = beach
	for i in 31:
		w.step()
	check(w.join("Mica",3)=="","and a Healer on the shore")
	var a = w.people.Mica
	a.book.profession = "Healer"
	a.book.show_stone(true)
	a.fight.motion.point = w.lagoon.stones[0]
	var before: Array = g.book.visits.duplicate()
	walk(Vector2(1440,6042))
	check(g.book.visits==before and not g.book.quest_hint(),"nobody is called by anything on the way over")
	uphill(pool)
	var met := act("moonwright")
	check(met.offers.is_empty() and "note" not in met.message,"Pip is at home, and has nothing to give away")
	for key in ["harvest","Healer","pledge Healer"]:
		act("moonwright",key)
	check(g.book.visits.filter(func(v): return v!="moonwright")==before and g.book.profession=="Traveller" and not g.book.stone,"whatever a client says")
	uphill(Vector2(1440,6042))
	w.clock.hour = 12.0
	walk(beach)
	check(g.fight.motion.point.distance_to(beach)<1,"and there is a way back, by day as well")
	print("Moonstone failures ",failures)
	quit(1 if failures else 0)
