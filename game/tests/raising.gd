# 0.40 raising: how deep a fall is, how deep a Healer reaches, Healers
# together, what the fallen are told, and that a raise costs them nothing.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/raising.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Care = preload("res://care.gd")
const Training = preload("res://training.gd")
const Places = preload("res://tests/places.gd")

var failures := 0
var w
var scene_no := 0
var digits := RegEx.create_from_string("[0-9]")

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	depth()
	alone()
	trained()
	together()
	deepening()
	deepest()
	told()
	saved()
	print("Raising failures ",failures)
	quit(1 if failures else 0)

# A world with a fallen traveller at OPEN and Healers placed west of them,
# each pressing east into the fallen.
func scene(healers: Array,blow: float):
	# Fresh names each time: joining loads a saved character.
	scene_no += 1
	w = World.new(Motion.new())
	var said: String = w.join(fallen(),2)
	if said!="": printerr(said)
	var down = w.people[fallen()]
	down.fight.motion.point = Places.OPEN
	var offsets := [Vector2(-.82,0),Vector2(.82,0),Vector2(0,.82),Vector2(0,-.82)]
	var headings := [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]
	for i in healers.size():
		var who := "Healer"+tag(scene_no)+tag(i)
		w.join(who,3+i)
		var g = w.people[who]
		g.book.profession = "Healer"
		g.book.stone = true
		for skill in healers[i]:
			g.book.lessons[skill] = Training.threshold(healers[i][skill])
		g.book.apply_training()
		g.fight.motion.point = Places.OPEN+offsets[i]
		g.set_meta("heading",headings[i])
	var p = down.fight.player
	p.health = 0
	p.blow = blow
	p.lain = 0
	p.hands.clear()
	return down

func press(hands: Array,frames: int):
	for i in frames:
		for g in hands:
			w.steer(g,g.sequence+1,g.get_meta("heading"),true)
		w.step()

# Press until the fallen rise (or the frames run out), so what is measured
# is the raise alone and not the ordinary healing after it.
func lift(hands: Array,frames: int,down) -> bool:
	for i in frames:
		press(hands,1)
		if down.fight.player.health>0:
			return true
	return false

func healer(i: int):
	return w.people["Healer"+tag(scene_no)+tag(i)]

func fallen() -> String:
	return "Fallen"+tag(scene_no)

func tag(n: int) -> String:
	return "abcdefghijklmnop"[n]

# Depth is the felling blow, deepening the longer the fallen lie.
func depth():
	var p = preload("res://player.gd").new()
	p.health = 0
	p.blow = 9
	check(is_equal_approx(Care.depth(p),9),"a fresh fall is as deep as its blow")
	p.lain = 30
	check(is_equal_approx(Care.depth(p),9+Training.RAISING.deepen_per_minute*.5),"half a minute lain deepens it")
	p.lain = 4*3600
	check(is_equal_approx(Care.depth(p),Training.RAISING.deepest),"no deeper than the deepest")
	p.health = 10
	check(Care.depth(p)==0,"standing is no fall")
	check(is_equal_approx(Care.combined([14.0,14.0]),14*(1+Training.RAISING.helpers)),"a second hand adds its share")
	check(is_equal_approx(Care.combined([10.0,30.0,14.0]),30+Training.RAISING.helpers*24),"the strongest leads")

# A fresh Healer raises a hound's bite but not a bristleback's, and says so.
func alone():
	var down = scene([{}],12)
	check(lift([healer(0)],40,down),"a fresh Healer raises a light fall")
	check(healer(0).fight.player.spirit<100-Training.RAISING.cost+1e-6,"at the usual price")
	down = scene([{}],16)
	press([healer(0)],200)
	var h = healer(0).fight
	check(down.fight.player.health==0,"a deep fall is beyond a fresh Healer")
	check(Training.RAISING.beyond in h.events,"the Healer is told in words")
	check(Training.RAISING.depart in down.fight.events,"and so is the fallen")
	check(is_equal_approx(h.player.spirit,100),"a failed reach costs nothing")
	check(h.care.blocked,"the Healer stops trying")

# Raising lessons reach deeper, at a higher price.
func trained():
	var down = scene([{"Raising":1}],16)
	check(healer(0).fight.player.raise_depth>=18,"one rank of Raising reaches deeper")
	check(lift([healer(0)],40,down),"and raises the bristleback's fall")
	var spent: float = 100-healer(0).fight.player.spirit
	check(spent>Training.RAISING.cost and spent<Training.RAISING.cost+Training.RAISING.cost_per_depth*3,"a deeper raise costs a little more Spirit (%.1f)" % spent)
	var hesk = scene([{"Raising":8,"Mending":4}],30)
	check(healer(0).fight.player.raise_depth>=30,"a trained raiser reaches a mossback's fall")
	check(lift([healer(0)],40,hesk),"and raises it alone")

# Two fresh Healers raise what neither could alone; a lone one never does.
func together():
	var down = scene([{},{}],20)
	press([healer(0)],600)
	check(down.fight.player.health==0,"one of two fresh Healers cannot raise alone, however long")
	check(Training.RAISING.almost in healer(0).fight.events,"but is told another hand would do")
	check(healer(0).fight.care.target==down.fight.get_instance_id(),"and keeps pressing")
	check(down.fight.player.fall==1,"the fallen are told help near could raise them")
	# Pressing for ten seconds deepened the fall; both now press together.
	check(lift([healer(0),healer(1)],40,down),"two fresh Healers together raise it")
	var paid := [100-healer(0).fight.player.spirit,100-healer(1).fight.player.spirit]
	check(paid.max()>=Training.RAISING.cost and paid.min()==0,"the hand that completes the raise pays for it (%s)" % [paid])
	# Three reach deeper than two.
	down = scene([{},{},{}],27)
	press([healer(0),healer(1)],60)
	check(down.fight.player.health==0,"two cannot reach a fall this deep")
	check(lift([healer(0),healer(1),healer(2)],40,down),"three can")

# A light fall left lying grows too deep for a fresh Healer.
func deepening():
	var down = scene([{}],12)
	healer(0).fight.motion.point = Places.OPEN+Vector2(-10,0)
	w.step()
	check(down.fight.player.fall==1,"a Healer near could reach a light fall")
	for i in 60*40:
		w.step()
	check(down.fight.player.fall==2,"after lying long, no one near could")
	check(Training.RAISING.alone in down.fight.events,"and the fallen are told so")
	healer(0).fight.motion.point = Places.OPEN+Vector2(-.82,0)
	press([healer(0)],60)
	check(down.fight.player.health==0,"the fresh Healer can no longer raise them")
	w.action(down,1,"return","","")
	check(down.fight.player.health>0 and down.fight.player.fall==0,"returning is always open")

# Nothing lies deeper than the deepest; a strong raiser with help reaches it.
func deepest():
	var down = scene([{"Raising":10,"Mending":5},{}],200)
	press([healer(0)],60)
	check(down.fight.player.health==0,"the deepest fall is beyond even a fully trained raiser alone")
	check(lift([healer(0),healer(1)],60,down),"with a second Healer it can be reached")

# Snapshots carry the band, never the blow; lines carry no numbers.
func told():
	var down = scene([{}],12.5)
	w.step()
	var row: Array = w.snapshot(healer(0))[1][fallen()]
	check(row[19] is int and row[19]==1,"others see only whether the fall can be reached")
	check(w.snapshot(down)[1][fallen()][19]==1,"the fallen too")
	for key in ["beyond","almost","wait","alone","depart"]:
		check(Training.RAISING[key] is String and Training.RAISING[key]!="" and not digits.search(Training.RAISING[key]),"%s is words" % key)
	var view: Dictionary = down.book.view()
	check(not JSON.stringify(view).contains("blow"),"the record says nothing of the blow")

# A server restart keeps how deep the fall had become; raising costs nothing.
func saved():
	var down = scene([{}],10)
	down.book.lessons["Fitness"] = Training.threshold(3)
	down.book.reserve = 30
	down.book.practice = Training.threshold(3)+30
	down.book.glints = 5
	for i in 60*30:
		w.step()
	w.checkpoint(down)
	var copy = World.new(Motion.new())
	var said: String = copy.join(fallen(),9)
	check(said=="","rejoin "+said)
	var again = copy.people[fallen()].fight.player
	# Saved a whole point at a time, so at most one point shallower.
	var lay: float = 10+Training.RAISING.deepen_per_minute*.5
	check(again.health==0 and Care.depth(again)>lay-1.01 and Care.depth(again)<=lay+1e-6 and Care.depth(again)>10.9,"a fall keeps its depth across a restart (%.2f)" % Care.depth(again))
	w = copy
	var h
	w.join("Later",3)
	h = w.people.Later
	h.book.profession = "Healer"
	h.book.stone = true
	h.book.apply_training()
	h.fight.motion.point = w.people[fallen()].fight.motion.point+Vector2(-.82,0)
	h.set_meta("heading",Vector2.RIGHT)
	var risen = w.people[fallen()]
	check(lift([h],40,risen),"raised after the restart")
	check(risen.book.practice==Training.threshold(3)+30 and risen.book.reserve==30 and risen.book.lessons.Fitness==Training.threshold(3) and risen.book.glints==5,"raised loses nothing")
