extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
var failures := 0
var w
var a
var b

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func press(frames,active:=true):
	for i in frames:
		w.steer(a,a.sequence+1,Vector2.RIGHT,active)
		w.step()

func fall(f,guard):
	var p = f.player
	p.health = 3
	p.facing = Vector2.RIGHT
	p.balance = guard
	f.rng.seed = 123
	for i in 10:
		f.bite(f.spiders[0],Vector2.RIGHT)
		if p.health==0:
			return

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	w = World.new(Motion.new())
	w.join("June",2)
	w.join("May",3)
	a = w.people.June
	b = w.people.May
	var f = a.fight
	var p = f.player
	var q = b.fight.player
	f.motion.point = Vector2(30,20)
	b.fight.motion.point = Vector2(30.82,20)
	q.health = 80
	press(40)
	check(q.health==80,"unqualified")
	a.book.profession = "Healer"
	press(40)
	check(q.health==80,"no tool")
	w.action(a,1,"stone","","on")
	press(15)
	press(30,false)
	check(q.health==80,"passing and coast")
	press(12)
	b.fight.motion.point.x += 5
	press(3)
	f.motion.point = Vector2(30,20)
	b.fight.motion.point = Vector2(30.82,20)
	press(14)
	check(q.health==80,"break contact")
	press(12)
	check(q.health==92 and p.spirit==86 and p.health==97,"paid pulse")
	var copy = World.new(Motion.new())
	copy.join("June",4)
	var saved = copy.people.June.fight.player
	check(saved.health==97 and saved.pulse>0 and saved.spirit==86,"checkpoint during care")
	press(110)
	check(q.health==100 and p.health==95 and p.spirit==72,"only missing health")
	w.action(a,2,"mend","","")
	w.action(a,2,"mend","","")
	check(p.health==100 and p.spirit==50,"self care once")
	press(240,false)
	check(p.spirit>50,"spirit returns")
	fall(b.fight,0)
	check(q.health==0 and q.blow==16,"deep fall")
	press(30)
	check(q.health==0 and b.fight.events.back().contains("Deep"),"verdict")
	press(1,false)
	fall(b.fight,100)
	check(q.health==0 and q.blow==9,"light fall")
	press(30)
	check(q.health==20 and q.blow==0,"raised")
	p.health = 3
	press(60)
	check(p.health==3 and q.health==20,"preserve life")
	press(1,false)
	p.health = 80
	p.spirit = 0
	press(25)
	check(q.health==20,"exhaustion")
	p.spirit = 100
	press(1,false)
	press(15)
	w.pull(a)
	w.step()
	check(q.health==20 and not f.care.target,"swap breaks pressure")
	w.leave("May")
	press(30)
	check(q.health==20,"disconnect")
	w.action(a,3,"stone","","off")
	check(not a.book.stone,"stow")
	# A live spider bites May. June never swings and earns a single
	# diminishing award only by repairing substantial recent damage.
	w.join("May",5)
	b = w.people.May
	var s = w.habitat.spiders[0]
	s.home = Vector2(53.6,36)
	s.point = s.home
	b.fight.motion.point = s.point+Vector2.LEFT*1.25
	f.motion.point = b.fight.motion.point+Vector2.LEFT*.82
	b.fight.player.health = 100
	b.fight.rng.seed = 123
	b.fight.player.balance = 0
	s.alert = true
	s.quarry = "May"
	s.cooldown = 0
	a.book.stone = true
	press(25)
	check(s.contributors.has("June") and not s.bites.has("May"),"paid support")
	w.award(s,b)
	check(a.book.practice==40,"learn once")
	f.care.practice()
	f.motion.point = f.care.practice_patient.motion.point+Vector2.LEFT*.8
	f.motion.velocity = Vector2.ZERO
	p.pulse = 0
	for i in 24:
		f.care.press(a.book,Vector2.RIGHT,true,[f.care.practice_patient],w.DT)
	check(f.care.practice_patient.player.health==88 and a.book.practice==40,"solo practice")
	print("Care failures ",failures)
	quit(failures)
