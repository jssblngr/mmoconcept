# Moonpool, since nobody needs it to become a Healer (0.62): the two stones,
# the tide, the causeway and Pip's hill are all still there, and nothing on
# them makes anybody anything. The way to the ember is in tests/ember.gd.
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
	var spring: Vector2 = w.lagoon.spring
	var pool: Vector2 = Residents.PEOPLE.moonwright.place+Vector2(0,-1.5)
	check(w.join("Pearl",2)=="","a traveller")
	g = w.people.Pearl
	g.book.absorb(12)
	check(w.join("Mica",3)=="" and w.join("Jet",4)=="","two friends")
	var a = w.people.Mica
	var b = w.people.Jet
	var before: Array = g.book.visits.duplicate()
	a.fight.motion.point = w.lagoon.stones[0]
	b.fight.motion.point = w.lagoon.stones[0]+Vector2(0,1)
	g.fight.motion.point = spring
	for i in 135:
		w.step()
	check(not w.lagoon.open,"two people on one stone open nothing")
	b.fight.motion.point = w.lagoon.stones[1]
	for i in 200:
		w.step()
	check(w.lagoon.open,"two people on two stones do")
	check(g.book.visits==before and not g.book.quest_hint(),"and the spring calls nobody any more")
	check(w.lagoon.set_left==0,"nor does a Traveller’s hand set the tide")
	# A Healer's still does, ember in hand.
	a.book.profession = "Healer"
	a.book.show_stone(true)
	w.join("Flint",5)
	var c = w.people.Flint
	c.fight.motion.point = w.lagoon.stones[0]
	a.fight.motion.point = spring+Vector2(0,-1.0)
	for i in 60:
		w.steer(a,a.sequence+1,a.fight.motion.point.direction_to(spring),true)
		w.step()
	check(w.lagoon.set_left>80,"a Healer’s hand on the spring holds the sea back (%.0f)" % w.lagoon.set_left)
	for who in ["Jet","Mica","Flint"]:
		w.leave(who)
	walk(Vector2(1440,6042))
	uphill(pool)
	var met := act("moonwright")
	check(met.offers.is_empty() and "note" not in met.message,"Pip is at home, and has nothing to give away")
	for key in ["harvest","Healer","pledge Healer"]:
		act("moonwright",key)
	check(g.book.visits.filter(func(v): return v!="moonwright")==before and g.book.profession=="Traveller" and not g.book.stone,"whatever a client says")
	uphill(Vector2(1440,6042))
	walk(spring)
	check(g.fight.motion.point.distance_to(spring)<1,"and there is a way back")
	print("Moonstone failures ",failures)
	quit(1 if failures else 0)
