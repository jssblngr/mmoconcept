extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Places = preload("res://tests/places.gd")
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
		f.bite(f.at_den("ReedSouth"),Vector2.RIGHT)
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
	f.motion.point = Places.OPEN
	b.fight.motion.point = Places.OPEN+Vector2(.82,0)
	q.health = 80
	press(40)
	check(q.health==80,"unqualified")
	a.book.profession = "Healer"
	a.book.apply_training()
	press(40)
	check(q.health==80,"no tool")
	w.action(a,1,"stone","","on")
	press(15)
	press(30,false)
	check(q.health==80,"passing and coast")
	press(12)
	b.fight.motion.point.x += 5
	press(3)
	f.motion.point = Places.OPEN
	b.fight.motion.point = Places.OPEN+Vector2(.82,0)
	press(14)
	check(q.health==80,"break contact")
	press(8)
	var writes: int = w.writes
	for i in 60:
		press(1)
		check(is_equal_approx(q.health,80+(i+1)*2./60),"smooth ally transfer")
	check(is_equal_approx(p.spirit,94) and is_equal_approx(p.health,99.8),"one second costs")
	check(w.writes-writes<=10,"no per-frame saves")
	press(1,false)
	check(is_equal_approx(q.health,82),"coast stops flow")
	w.checkpoint(a)
	var copy = World.new(Motion.new())
	copy.join("June",4)
	var saved = copy.people.June.fight.player
	check(is_equal_approx(saved.health,99.8) and is_equal_approx(saved.spirit,94),"checkpoint during care")
	press(22+540)
	check(q.health==100 and is_equal_approx(p.health,98) and is_equal_approx(p.spirit,40),"only missing health")
	w.action(a,2,"mend","","on")
	w.action(a,2,"mend","","on")
	check(p.health<99,"no instant self healing")
	press(20,false)
	check(is_equal_approx(p.health,98+4/3.0) and is_equal_approx(p.spirit,40-3.2/3),"self care flow")
	w.action(a,3,"mend","","off")
	press(1)
	check(not f.care.self_active and is_equal_approx(p.health,98+4/3.0),"toggle off")
	press(240,false)
	check(is_equal_approx(p.spirit,40-3.2/3+.8*(1+1./60)),"spirit returns, slowly (%.3f)" % p.spirit)
	fall(b.fight,0)
	check(q.health==0 and q.blow==16,"deep fall")
	press(30)
	check(q.health==0 and b.fight.events.back()==preload("res://care.gd").RAISING.depart,"verdict")
	press(1,false)
	fall(b.fight,100)
	check(q.health==0 and q.blow==9,"light fall")
	press(23)
	check(q.health==20 and q.blow==0,"raised")
	p.health = 1
	press(60)
	check(p.health==1 and q.health==20,"preserve life")
	press(1,false)
	p.health = 80
	p.spirit = 0
	press(25)
	check(q.health==20 and not p.mending and not q.mending,"exhaustion ends glow")
	p.spirit = 100
	press(1,false)
	press(15)
	w.pull(a)
	w.step()
	check(q.health==20 and not f.care.target,"swap breaks pressure")
	w.leave("May")
	press(23)
	check(q.health==20,"disconnect")
	w.action(a,4,"stone","","off")
	check(not a.book.stone,"stow")
	# A live spider bites May. June never swings and earns a single
	# diminishing award only by repairing substantial recent damage.
	w.join("May",5)
	b = w.people.May
	var s = w.habitat.at_den("ReedSouth")
	s.home = Places.BEAST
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
	press(240)
	check(not s.contributors.has("June"),"minor aid still pending")
	for i in 60:
		if not s.contributors.has("June"):
			press(1)
	check(s.contributors.has("June") and not s.bites.has("May"),"paid support")
	# Since 0.39 a kill teaches by lesson level against standing; June is
	# fresh, so she learns this bristleback's full amount (plus the small
	# bonus for a creature above her), once.
	var taught: int = a.book.gain_for(s.definition)
	check(taught>=s.definition.xp,"fresh healer learns in full")
	w.award(s,b)
	check(a.book.practice==taught,"learn once")
	f.care.practice()
	f.motion.point = f.care.practice_patient.motion.point+Vector2.LEFT*.8
	f.motion.velocity = Vector2.ZERO
	f.care.release()
	for i in 82:
		f.care.press(a.book,Vector2.RIGHT,true,[f.care.practice_patient],w.DT)
	check(is_equal_approx(f.care.practice_patient.player.health,90) and a.book.practice==taught,"solo practice")
	check(w.snapshot()[4]>0,"Sella glows during practice")
	for i in 20:
		f.care.advance(p,w.DT)
	check(not w.snapshot()[4],"Sella glow fades")
	var services = preload("res://services.gd")
	p.health = 80
	services.recover(f,true,true,true,w.DT)
	check(not p.mending,"interrupted well")
	services.recover(f,true,false,true,w.DT)
	check(p.mending>0,"well glow")
	fall(f,0)
	check(not p.mending,"fall clears glow")
	for leading in [true,false]:
		formation(leading)
	simultaneous()
	try_roles()
	split_wound()
	combined()
	print("Care failures ",failures)
	quit(failures)

func formation(fighter_first):
	var world = World.new(Motion.new())
	for role in (["Fighter","Healer"] if fighter_first else ["Healer","Fighter"]):
		var guest = World.Guest.new()
		guest.who = role
		guest.peer = world.people.size()+2
		world.people[role] = guest
		guest.fight.actors = world.habitat.actors
		guest.fight.spiders = world.habitat.spiders
		guest.book.profession = role
		guest.book.stone = role=="Healer"
		if role=="Healer":
			# Quick enough to close a wound before it is over.
			guest.book.lessons.Mending = guest.book.Training.threshold(24)
		guest.book.bind(guest.fight)
	var lead = world.people.Fighter
	var rear = world.people.Healer
	var spider = world.habitat.at_den("ReedSouth")
	spider.point = Places.BEAST
	spider.home = spider.point
	lead.fight.motion.point = spider.point+Vector2.LEFT*1.25
	rear.fight.motion.point = lead.fight.motion.point+Vector2.LEFT*.82
	lead.fight.rng.seed = 123
	var taught: int = rear.book.gain_for(spider.definition)
	for i in 420:
		for g in [lead,rear]:
			world.steer(g,i+1,Vector2.RIGHT,true)
		world.step()
		if spider.health==0:
			break
	check(lead.fight.motion.point.x<spider.point.x and spider.health==0,"keep the front")
	check(rear.fight.player.balance==100 and rear.book.practice==taught and taught>=spider.definition.xp and rear.fight.player.spirit<100,"support only")

func simultaneous():
	var world = World.new(Motion.new())
	world.join("Sage",2)
	world.join("Rush",3)
	world.join("Reed",4)
	var left = world.people.Sage
	var right = world.people.Rush
	var middle = world.people.Reed
	middle.fight.motion.point = Places.OPEN
	middle.fight.player.health = 97
	for g in [left,right]:
		g.book.profession = "Healer"
		g.book.apply_training()
		g.book.stone = true
		g.fight.motion.point = middle.fight.motion.point+Vector2(.82 if g==right else -.82,0)
	var s = world.habitat.at_den("ReedSouth")
	s.point = Places.OPEN+Vector2(0,2)
	s.home = s.point
	s.alert = true
	s.quarry = middle.who
	s.cooldown = 10
	s.bites[middle.who] = {"tick":world.tick,"aid":{}}
	for i in 75:
		world.steer(left,i+1,Vector2.RIGHT,true)
		world.steer(right,i+1,Vector2.LEFT,true)
		world.step()
	check(middle.fight.player.health==100 and is_equal_approx(left.fight.player.spirit+right.fight.player.spirit,191),"one payment for last wound")
	check(s.contributors.is_empty(),"trivial aid")
	middle.fight.player.health = 50
	for i in 30:
		world.step()
	check(middle.fight.player.health==50,"steering timeout")
	for i in 20:
		world.steer(right,i+80,Vector2.LEFT,true)
		world.step()
	world.leave(middle.who)
	for i in 10:
		world.step()
	check(middle.fight.player.health==50 and not right.fight.care.target,"disconnect during windup")

func combined():
	w = World.new(Motion.new())
	w.join("Elm",2)
	w.join("Ash",3)
	a = w.people.Elm
	b = w.people.Ash
	a.book.profession = "Healer"
	a.book.apply_training()
	a.book.stone = true
	a.fight.motion.point = Places.OPEN
	b.fight.motion.point = Places.OPEN+Vector2(.82,0)
	var p = a.fight.player
	var q = b.fight.player
	p.health = 60
	q.health = 70
	press(22)
	w.action(a,1,"mend","","on")
	press(60)
	check(is_equal_approx(p.health,63.6) and is_equal_approx(q.health,72),"combined double toll")
	check(is_equal_approx(p.spirit,90.8),"additive Spirit cost")
	w.action(a,2,"mend","","off")
	press(60)
	check(is_equal_approx(p.health,63.4) and is_equal_approx(q.health,74),"switch without losing contact")
	w.action(a,3,"mend","","on")
	press(60,false)
	check(is_equal_approx(p.health,67.4) and is_equal_approx(q.health,74),"self only on release")
	p.health = 99.99
	press(1,false)
	check(p.health==100 and not a.fight.care.self_active,"stop at full")
	p.health = 50
	press(22)
	p.spirit = .14
	w.action(a,4,"mend","","on")
	press(2)
	check(is_zero_approx(p.spirit) and is_equal_approx(q.health,74+2./60),"partial last tick")
	check(is_equal_approx(p.health,50-.2/60+3.8/80),"partial overlap")

func try_roles():
	var services = preload("res://services.gd")
	var novice := preload("res://wardrobe.gd").new()
	var scene := preload("res://encounter.gd").new()
	novice.bind(scene)
	novice.absorb(5)
	novice.lessons.Endurance = novice.Training.threshold(int(novice.Training.CHAMPION.ranks))
	services.answer(novice,"hollow","Fighter",true)
	var drill: Dictionary = services.answer(novice,"hollow","drill",true)
	check(drill.offers.size()==2 and not novice.choose("Fighter"),"drill cancels pledge")
	services.answer(novice,"care","Healer",true)
	services.answer(novice,"care","practice",true)
	var hand = scene.care.practice_patient
	scene.motion.point = hand.motion.point+Vector2.LEFT*.8
	var hurt := preload("res://encounter.gd").new()
	hurt.motion.point = hand.motion.point
	hurt.player.health = 40
	for i in 80:
		scene.care.press(novice,Vector2.RIGHT,true,[hurt,hand],w.DT)
	check(hand.player.health>hand.player.vitality-hand.care.PRACTICE and hurt.player.health==40,"only Sella can be helped before pledging")
	check(novice.practice==5 and not novice.stone and not novice.choose("Healer"),"no reward or pledge after trial")

func split_wound():
	var world := World.new(Motion.new(),"user://wounds")
	world.join("Sage",2)
	world.join("Rush",3)
	world.join("Reed",4)
	var left = world.people.Sage
	var right = world.people.Rush
	var middle = world.people.Reed
	middle.fight.player.health = 80
	var first = world.habitat.spiders[0]
	var second = world.habitat.spiders[1]
	# Only creatures that are up can have bitten anyone (0.48).
	world.habitat.waken([first.point,second.point])
	for s in [first,second]:
		s.alert = true
		s.bites[middle.who] = {"tick":world.tick,"aid":{}}
	world.credit_aid(left,middle,4)
	world.credit_aid(right,middle,4)
	check(first.contributors.has_all(["Sage","Rush"]),"split support")
	check(second.bites[middle.who].aid.is_empty(),"same aid not counted again")
	left.book.profession = "Healer"
	left.book.apply_training()
	left.book.stone = true
	left.fight.player.circle_radius = 2
	left.fight.player.circle_share = .5
	left.fight.motion.point = Places.OPEN
	right.fight.motion.point = Places.OPEN+Vector2(.82,0)
	right.fight.player.health = 60
	middle.fight.motion.point = Places.OPEN+Vector2(.82,.9)
	left.direction = Vector2.RIGHT
	left.active = true
	for i in 520:
		world.offer(left)
	check(second.contributors.has("Sage"),"Circle counted for its secondary patient")
