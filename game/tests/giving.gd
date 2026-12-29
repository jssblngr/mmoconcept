# A Healer who goes on with their own Health once Spirit is out (0.68, care.gd):
# always a choice, never the last of it, and what others are told of it.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/giving.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Care = preload("res://care.gd")
const Training = preload("res://training.gd")
const Protocol = preload("res://protocol.gd")
const Prediction = preload("res://prediction.gd")
const Places = preload("res://tests/places.gd")

var failures := 0
var w
var healer
var friend
var other
var scene_no := 0

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	never_slides()
	chosen()
	to_the_end()
	one_choice()
	raising()
	spirit_first()
	not_for_ever()
	not_everybody()
	told()
	cheats()
	teaches()
	stopped()
	alone.call_deferred()

# A Healer with this much Spirit west of a hurt friend, and another friend north.
func scene(spirit: float,ranks:={}):
	scene_no += 1
	w = World.new(Motion.new(),"user://giving")
	var names := ["Sage","Reed","Moss"].map(func(n): return n+"abcdefghijklmnopqrstuvwxyz"[scene_no])
	for i in 3:
		check(w.join(names[i],i+2)=="","joined")
	healer = w.people[names[0]]
	friend = w.people[names[1]]
	other = w.people[names[2]]
	healer.book.profession = "Healer"
	healer.book.stone = true
	for skill in ranks:
		healer.book.lessons[skill] = Training.threshold(ranks[skill])
	healer.book.apply_training()
	healer.fight.player.spirit = spirit
	healer.fight.player.health = healer.fight.player.vitality
	healer.fight.motion.point = Places.OPEN
	friend.fight.motion.point = Places.OPEN+Vector2(.82,0)
	other.fight.motion.point = Places.OPEN+Vector2(0,.82)
	friend.fight.player.health = 30
	healer.fight.events.clear()

func press(seconds: float,active:=true,way:=Vector2.RIGHT):
	for i in roundi(seconds*60):
		w.steer(healer,healer.sequence+1,way,active)
		w.step()

func said(line: String) -> int:
	return healer.fight.events.count(line)

# Until the hand lets go by itself.
func run_dry():
	for i in 60*60:
		press(1.0/60)
		if healer.fight.care.blocked:
			return

func never_slides():
	scene(12)
	run_dry()
	var p = healer.fight.player
	check(p.spirit<.01 and friend.fight.player.health>33.9,"twelve Spirit is four Health")
	check(said(Training.GIVING.spent)==1,"the hand lets go and says so")
	var hp: float = p.health
	press(2)
	check(p.health==hp and p.beats==0 and p.giving==0,"going on pressing changes nothing")
	# Pushed apart and together again, with the hand still pressing.
	for i in 6:
		friend.fight.motion.point += Vector2(1.5,0)
		press(.2)
		friend.fight.motion.point = healer.fight.motion.point+Vector2(.82,0)
		p.spirit = 0
		press(.8)
	# The little Spirit that comes back meanwhile takes its tenth, as ever.
	check(hp-p.health<.2 and p.beats==0,"nor does being jostled")
	# A line that drops for a moment: the server lets go for them.
	for i in 30:
		w.step()
	check(not healer.active,"nothing heard for half a second")
	p.spirit = 0
	press(1.5)
	check(hp-p.health<.2 and p.beats==0,"nor a bad connection")
	# The cursor over their own feet is not letting go.
	press(.3,true,Vector2(.05,0))
	p.spirit = 0
	press(1.5)
	check(hp-p.health<.2 and p.beats==0,"nor a hand that wavers")

func chosen():
	scene(6)
	run_dry()
	var p = healer.fight.player
	press(.2,false)
	var hp: float = p.health
	var had: float = friend.fight.player.health
	press(Care.WINDUP+.02)
	press(2)
	var given: float = friend.fight.player.health-had
	check(absf(given-10)<.5,"let go and pressed again: five Health a second (%.1f in two)" % given)
	check(absf((hp-p.health)-given*Training.GIVING.cost)<.01,"for one and a half of their own (%.2f)" % (hp-p.health))
	check(p.spirit<.01 and p.giving>0 and p.mending>0,"Spirit stays out while it lasts")
	check(said(Training.GIVING.yours)==1 and said("Sharing Health and Spirit.")==1,"said once")
	check(p.beats==ceili((hp-p.health)/Training.GIVING.beat),"a heartbeat for every five (%d for %.1f)" % [p.beats,hp-p.health])
	hp = p.health
	press(.5,false)
	check(p.health==hp and p.giving==0,"it stops when they let go")
	press(1)
	check(p.health<hp and said(Training.GIVING.yours)==2,"and begins again at a press, said again")
	# A trained hand gives as fast as it mends.
	scene(0,{"Mending":60})
	run_dry()
	press(.1,false)
	had = friend.fight.player.health
	press(1.5)
	check(friend.fight.player.health-had>8,"a trained hand gives at its own pace (%.1f)" % (friend.fight.player.health-had))

func to_the_end():
	scene(0,{"Endurance":4})
	friend.fight.player.vitality = 400
	run_dry()
	press(.1,false)
	var p = healer.fight.player
	var whole: float = p.vitality
	var before := 0
	var at_quarter := 0
	for i in 60*40:
		press(1.0/60)
		if p.health>whole*.25:
			before = p.beats
		check(p.health>=1,"never the last one")
		if healer.fight.care.blocked:
			break
	at_quarter = p.beats-before
	check(is_equal_approx(p.health,1) and said("Too weak. Seek Sella.")==1,"down to one, and no further (%.2f)" % p.health)
	check(absf(before-whole*.75/5)<=1.01,"one beat for five (%d)" % before)
	check(at_quarter>=floori((whole*.25-1)/2.5)-1,"and double from a quarter down (%d)" % at_quarter)
	check(absf(friend.fight.player.health-30-(whole-1)/1.5)<.1,"what it came to (%.1f)" % (friend.fight.player.health-30))
	press(.2,false)
	press(1)
	check(is_equal_approx(p.health,1),"nothing left to give")
	# And whoever is that pale falls to the next bite, as anybody would.
	healer.fight.bite(healer.fight.at_den("ReedSouth"),Vector2.RIGHT)
	for i in 30:
		if p.health>0:
			healer.fight.bite(healer.fight.at_den("ReedSouth"),Vector2.RIGHT)
	check(p.health==0 and p.giving==0 or p.health==0,"it is their life")

func one_choice():
	scene(0)
	run_dry()
	press(.1,false)
	press(1)
	var p = healer.fight.player
	check(p.beats>0,"giving to one")
	other.fight.player.health = 20
	var hp: float = p.health
	press(1.5,true,Vector2.DOWN)
	check(other.fight.player.health==20 and p.health==hp,"never to the next without another choice")
	press(.1,false)
	press(1,true,Vector2.DOWN)
	check(other.fight.player.health>20,"who can have it for the asking")

func raising():
	scene(10)
	var down = friend.fight.player
	down.health = 0
	down.blow = 10
	friend.last_health = 0
	var p = healer.fight.player
	p.quiet = 3
	press(2)
	check(down.health==0 and is_equal_approx(p.spirit,10) and p.health==100 and said(Training.GIVING.spent)==1,"too little Spirit to raise them")
	press(.1,false)
	press(Care.WINDUP+.05)
	check(down.health==20 and p.spirit==0 and absf(p.health-(100-5-22))<.2,"let go and pressed again, their own Health makes up the rest (%.1f)" % p.health)
	check(said(Training.GIVING.yours)==1 and p.beats==1,"with a heartbeat")
	check(w.snapshot(friend)[1][healer.who][37]==2 and w.snapshot(other)[1][healer.who][37]==1,"which is heard by whoever it raised")
	var hp: float = p.health
	press(2)
	check(p.health==hp and down.health==20,"and the hand lets go there")
	press(.1,false)
	press(1)
	check(p.health<hp and down.health>20,"until they choose again")
	# Not enough of either.
	scene(3)
	friend.fight.player.health = 0
	friend.fight.player.blow = 10
	friend.last_health = 0
	healer.fight.player.health = 20
	press(1)
	press(.1,false)
	press(1)
	check(friend.fight.player.health==0 and healer.fight.player.health==20 and said(Training.GIVING.spent)==0,"nobody dies of raising, or is asked to")

func spirit_first():
	scene(0,{"Kindling":10})
	run_dry()
	press(5,false)
	var p = healer.fight.player
	check(p.spirit>4,"some has come back (%.1f)" % p.spirit)
	var hp: float = p.health
	run_dry()
	check(hp-p.health<2 and p.beats==0 and said(Training.GIVING.spent)==2,"Spirit goes first, and then they are asked again (%.2f)" % (hp-p.health))

# An old yes is worth nothing to the next one who needs something.
func not_for_ever():
	for case in ["at once","later","a long walk"]:
		scene(0)
		run_dry()
		press(.1,false)
		var p = healer.fight.player
		var down = other.fight.player
		down.health = 0
		down.blow = 10
		other.last_health = 0
		p.quiet = 3
		match case:
			"later":
				press(Care.ASKED,false)
			"a long walk":
				# One press all the way, over open ground, back to where they were.
				for way in [Vector2.LEFT,Vector2.RIGHT]:
					for i in 160:
						w.steer(healer,healer.sequence+1,way*.5,true)
						healer.fight.motion.point.y = Places.OPEN.y-2
						w.step()
				healer.fight.motion.point = Places.OPEN
		p.spirit = 20
		healer.fight.events.clear()
		var hp: float = p.health
		press(1,true,Vector2.DOWN)
		if case=="at once":
			check(down.health>0 and p.beats>0,"asked and answered: it goes to whoever needs it most")
		else:
			check(down.health==0 and p.health==hp and p.beats==0 and said(Training.GIVING.spent)==1,"asked again: %s" % case)

func not_everybody():
	# Sella's hand is only for practice.
	scene(0)
	healer.fight.care.practice()
	var hand = healer.fight.care.practice_patient
	healer.fight.motion.point = hand.motion.point+Vector2.LEFT*.8
	press(1)
	press(.1,false)
	press(1)
	check(healer.fight.player.beats==0 and healer.fight.player.health>99.8 and said(Training.GIVING.spent)==0,"nobody bleeds for practice")
	# A dark ember gives nothing, and neither does anybody without one.
	for case in ["dark","stowed","Fighter","Traveller"]:
		scene(0)
		match case:
			"dark": healer.book.dark = true
			"stowed": healer.book.stone = false
			_: healer.book.profession = case
		press(1)
		press(.1,false)
		press(2)
		check(healer.fight.player.health==100 and friend.fight.player.health==30 and healer.fight.player.beats==0,"not with a %s hand" % case)
	# Circle spills Spirit, never somebody's own Health.
	scene(0,{"Circle":5})
	other.fight.motion.point = friend.fight.motion.point+Vector2(0,.9)
	other.fight.player.health = 30
	press(1)
	press(.1,false)
	press(1.5)
	check(friend.fight.player.health>33 and other.fight.player.health<30.2,"nothing spills over")

# What clients see, and that it crosses the wire and back.
func told():
	scene(0)
	var roster: Array = w.habitat.actors
	press(1)
	var plain := Protocol.encode_snapshot(w.snapshot(other),roster).size()
	var row: Array = w.snapshot(other)[1][healer.who]
	check(row[37]==0 and row[38]==0,"nothing to tell")
	press(.1,false)
	press(1)
	var p = healer.fight.player
	for viewer in [[healer,1],[friend,2],[other,1]]:
		var bytes := Protocol.encode_snapshot(w.snapshot(viewer[0]),roster)
		var back := Protocol.decode_snapshot(bytes,roster)
		check(back.size()>0,"decoded")
		var seen: Array = back[1][healer.who]
		check(seen[37]==viewer[1] and seen[38]==p.beats,"whose warmth it is: %s" % viewer[0].who)
		check(seen[9]==healer.book.worn.Mantle and seen[10]==healer.book.worn.Head and seen[15]=="Healer","and their clothes are still theirs")
		check(back[1][friend.who][37]==0,"nobody else gives")
		var state = preload("res://player.gd").new()
		Prediction.pose(state,seen)
		check(state.giving>0 and state.for_me==(viewer[1]==2) and state.beats==p.beats,"as their screen has it")
	check(Protocol.encode_snapshot(w.snapshot(other),roster).size()<=plain+1,"one byte more")
	# With a mantle and a crown on, which share those bytes.
	healer.book.worn.Mantle = "ember"
	healer.book.worn.Head = "crown"
	var back := Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(friend),roster),roster)
	check(back[1][healer.who][9]=="ember" and back[1][healer.who][10]=="crown" and back[1][healer.who][37]==2,"dressed or not")
	# And with the Moon's light on them, which has a bit and two bytes of its own.
	for shines in [[1.0,9.0,false],[1.0,8.0,true]]:
		var lit: Array = w.snapshot(friend)
		lit[1][healer.who][36] = shines
		back = Protocol.decode_snapshot(Protocol.encode_snapshot(lit,roster),roster)
		var both: Array = back[1][healer.who]
		check(both[36]==shines and both[37]==2 and both[38]==p.beats and both[9]=="ember" and both[10]=="crown","moonlit or not, and whosever it is (%s)" % [both[36]])
	press(.5,false)
	check(w.snapshot(other)[1][healer.who][37]==0,"and it ends when they let go")

# A client can only steer. Whatever it does with that, it pays the same.
func cheats():
	scene(0)
	run_dry()
	var p = healer.fight.player
	# Letting go and pressing on every other tick.
	for i in 60*5:
		w.steer(healer,healer.sequence+1,Vector2.RIGHT,i%2==0)
		w.step()
	check(p.beats==0 and p.health>99.5 and friend.fight.player.health<32,"a flickering hand gives nothing of their own")
	# Several inputs in one tick count once.
	press(1)
	press(.2,false)
	p.spirit = 0
	var hp: float = p.health
	var had: float = friend.fight.player.health
	for i in 60*2:
		for k in 5:
			w.steer(healer,healer.sequence+1,Vector2.RIGHT,true)
		w.step()
	var given: float = friend.fight.player.health-had
	check(given>5 and given<=2*Training.GIVING.least+.2 and hp-p.health>1.5*given-1,"nor does a hurried one get more (%.1f)" % given)
	# No request gives anybody else's.
	hp = friend.fight.player.health
	for verb in ["give","giving","mend"]:
		w.action(friend,scene_no*100+hash(verb)%50,verb,healer.who,"on")
	check(friend.fight.player.health>=hp and friend.fight.player.beats==0,"there is nothing to ask for")

# It closes a wound as mending does, and the creature pays one lesson for it.
func teaches():
	scene(0)
	run_dry()
	press(.1,false)
	var form: Dictionary = healer.fight.FORMS.bristleback
	friend.sores = [{"kind":form,"taught":1.0,"had":{},"aid":{},"tick":w.tick}]
	var before: int = healer.book.practice
	var whole: int = healer.book.gain_for(form)
	press(3)
	var got: int = healer.book.practice-before
	check(got==roundi(whole*Training.MENDING.after),"giving teaches as mending does (%d)" % got)
	press(3)
	check(healer.book.practice-before==got,"once")

# Signed out in the middle, or moved from under their hand.
func stopped():
	scene(0)
	run_dry()
	press(.1,false)
	press(1.5)
	var hp: float = healer.fight.player.health
	check(hp<95,"giving")
	w.pull(healer)
	press(1)
	check(healer.fight.player.health==hp,"swapped away, they are asked again")
	press(.1,false)
	w.checkpoint(healer)
	var who: String = healer.who
	w.leave(who)
	for i in 500:
		w.step()
	check(w.join(who,7)=="","signs in again")
	healer = w.people[who]
	healer.fight.player.spirit = 0
	healer.fight.motion.point = friend.fight.motion.point+Vector2(-.82,0)
	hp = healer.fight.player.health
	press(1.5)
	check(healer.fight.player.health==hp and hp>1,"as pale as they left, and nothing goes on by itself")

# Solo, with the development helper (a hurt helper).
func alone():
	var coast = load("res://coast.tscn").instantiate()
	root.add_child(coast)
	coast.set_physics_process(false)
	var f = coast.fight
	coast.motion.ensure_at(Places.OPEN)
	coast.motion.point = Places.OPEN
	coast.hurt_helper()
	check(coast.helper==null,"only for a Healer")
	coast.book.profession = "Healer"
	coast.book.show_stone(true)
	coast.hurt_helper()
	check(coast.patients().size()==1 and coast.helper_at.distance_to(coast.motion.point)>1.2 and f.player.spirit==0,"a hurt helper in front, and no Spirit")
	var go := func(seconds: float,active: bool):
		for i in roundi(seconds*60):
			var before: Vector2 = coast.motion.point
			var way: Vector2 = before.direction_to(coast.helper_at)
			f.step(way if active else Vector2.ZERO,active,1.0/60)
			coast.motion.block(before,[coast.helper_at])
			f.care.press(coast.book,way,active,coast.patients(),1.0/60)
			coast.helper_hurt.care.advance(coast.helper_state,1.0/60)
	go.call(2.0,true)
	check(f.player.beats==0 and Training.GIVING.spent in f.events,"the hand lets go")
	go.call(.2,false)
	go.call(2.0,true)
	check(f.player.beats>=2 and coast.helper_state.health>25 and coast.helper_state.mending>0,"pressed again, it goes on (%d beats)" % f.player.beats)
	coast.place_helper()
	check(coast.helper==null and coast.patients().is_empty(),"asked for again beside them sends them away, as ever")
	print("Giving failures ",failures)
	quit(1 if failures else 0)
