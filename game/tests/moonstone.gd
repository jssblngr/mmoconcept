# Isolated authoritative three-person trial, including the real bridge and hill.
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
	var sella: Vector2 = Residents.PEOPLE.care.place+Vector2(1.45,-.7)
	check(w.join("Pearl",2)=="","candidate")
	g = w.people.Pearl
	g.book.absorb(12)
	g.fight.motion.point = sella
	act("care")
	check(act("care","Healer").review=="trial","Sella explains trial")
	act("care","pledge Healer")
	check(g.book.profession=="Traveller" and not g.book.stone,"no shortcut")
	g.fight.motion.point = pool
	check(act("moonwright").offers.is_empty(),"visiting alone cannot harvest")
	act("moonwright","harvest")
	check(not g.book.quest_hint(),"forged harvest refused")
	g.fight.motion.point = spring
	check(w.join("Mica",3)=="" and w.join("Jet",4)=="","two friends")
	var a = w.people.Mica
	var b = w.people.Jet
	a.fight.motion.point = w.lagoon.stones[0]
	b.fight.motion.point = w.lagoon.stones[0]+Vector2(0,1)
	for i in 135:
		w.step()
	check(not g.book.quest_hint(),"two people on the same stone")
	b.fight.motion.point = w.lagoon.stones[1]
	g.fight.motion.point = spring+Vector2(4,0)
	for i in 135:
		w.step()
	check(w.lagoon.open and not g.book.quest_hint(),"bystanders do not qualify")
	g.fight.motion.point = spring
	for i in 75:
		w.step()
	w.leave("Jet")
	for i in 75:
		w.step()
	check(not g.book.quest_hint(),"a disconnect interrupts the trial even while open")
	check(w.join("Jet",5)=="","friend returns")
	b = w.people.Jet
	b.fight.motion.point = w.lagoon.stones[1]
	b.fight.player.health = 0
	for i in 130:
		w.step()
	check(not g.book.quest_hint(),"a fallen helper cannot witness")
	b.fight.player.health = 100
	for i in 125:
		w.step()
	check(g.book.CALLED in g.book.visits and w.lagoon.set_left>85,"three voices set the tide")
	check(not a.book.quest_hint() and not b.book.quest_hint(),"only the spring candidate qualifies")
	w.leave("Jet")
	w.leave("Mica")
	act("moonwright","harvest")
	check(g.book.RAW_STONE not in g.book.visits,"no pickup from shore")
	walk(Vector2(1440,6042))
	uphill(pool)
	check(act("moonwright").offers.size()==1,"Pip offers a stone")
	act("moonwright","harvest")
	act("moonwright","harvest")
	check(g.book.visits.count(g.book.RAW_STONE)==1 and not g.book.stone,"unique unbound stone")
	w.leave("Pearl")
	for i in 481:
		w.step()
	check(not w.people.has("Pearl"),"session expired before loading from disk")
	check(w.join("Pearl",6)=="","rejoin with raw stone")
	g = w.people.Pearl
	check(g.book.RAW_STONE in g.book.visits and not g.book.stone,"saved but unusable")
	uphill(Vector2(1440,6042))
	walk(spring)
	g.fight.motion.point = sella
	act("care")
	act("care","pledge Healer")
	check(not g.book.stone,"still needs explicit review")
	check(act("care","Healer").review=="Healer","Sella offers binding")
	act("care","pledge Healer")
	check(g.book.profession=="Healer" and g.book.stone and not g.book.quest_hint(),"bound after returning")
	w.leave("Pearl")
	for i in 481:
		w.step()
	check(not w.people.has("Pearl"),"session expired before loading from disk")
	w.join("Pearl",7)
	check(w.people.Pearl.book.stone and w.people.Pearl.book.profession=="Healer","pledge survives rejoin")
	print("Moonstone failures ",failures)
	quit(1 if failures else 0)
