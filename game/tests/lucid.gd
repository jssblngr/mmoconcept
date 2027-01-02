# Friends who walk along in their sleep (server/lucid.gd), on the authoritative world
# without a network: who may come, how strong they are, what they do, what they learn,
# and that they count for nobody and never touch a save.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/lucid.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Training = preload("res://training.gd")
const Encounter = preload("res://encounter.gd")
const Lucid = preload("res://server/lucid.gd")
const Turning = preload("res://turning.gd")
const Balance = preload("res://tests/balance.gd")
const DT := 1.0/60

var failures := 0
var w
var field: Vector2           # open ground, with nothing about
var number := 0

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	for part in ["measure","manners","sleep","nobody","learning","walking","below","mending","fighting","waiting","close","leading","astray","waking","company","many","milestones","kept"]:
		var began := Time.get_ticks_msec()
		w = fresh()
		call(part)
		print("%-10s %.1f s" % [part,(Time.get_ticks_msec()-began)/1000.0])
	print("Lucid failures ",failures)
	quit(1 if failures else 0)

# A world with nothing in it but what a test puts there.
func fresh():
	number += 1
	var motion := Motion.new()
	motion.index_map()
	for d in motion.map.dens:
		if d.name=="HoltEast":
			field = d.at
	# One of each, far from everybody. beast() fetches them.
	motion.map.dens = []
	for id in ["holt_hound","old_marrow","redjaw_queen"]:
		for kind in Encounter.KINDS:
			if Encounter.KINDS[kind].forms.any(func(f): return f.id==id):
				motion.map.dens.append({"tile":motion.map.key_at(field),"name":"Trial "+id,"creature":kind,"count":1,"variant":id,"at":field+Vector2(0,150)})
	var world = World.new(motion,"user://lucid-%d" % number)
	world.dev = true
	world.lucids.date = 100
	return world

# Somebody on an account of their own, with some training, on the open ground.
func come(who: String,role: String,ranks: Dictionary,at:=Vector2.ZERO):
	check(w.join(who,w.people.size()+2,"")=="","%s comes" % who)
	var g = w.people[who]
	g.book.owner = "account of "+who
	g.book.profession = role
	g.book.stone = role=="Healer"
	for skill in ranks:
		g.book.lessons[skill] = Training.threshold(int(ranks[skill]))
	g.book.practice = Lucid.worth(g.book.lessons)
	g.book.apply_training()
	hale(g)
	g.fight.motion.point = g.fight.motion.resume(field+at)
	g.dirty = true
	w.checkpoint(g)
	return g

func hale(g):
	var p = g.fight.player
	p.health = p.vitality
	p.spirit = p.spirit_max
	p.balance = p.capacity

func away(who: String):
	w.leave(who)
	w.people.erase(who)

func steps(count: int,each:=Callable()):
	for i in count:
		if each:
			each.call()
		w.step()

func know(a: String,b: String):
	w.lucids.met[Lucid.pair(a,b)] = 1e6

func heard(who: String) -> Array:
	return w.notices.filter(func(n): return n[0]==who).map(func(n): return n[1])

func said(key: String,more:={}) -> String:
	return w.Sharing.MARK+Lucid.line(key,"Thorn",more)

# Mara awake and Thorn signed out, who know each other.
func two(mine:=60,theirs:=60,me:="Fighter",them:="Healer") -> Array:
	come("Thorn",them,Balance.spread(them,"even",theirs),Vector2(1.5,0))
	var mara = come("Mara",me,Balance.spread(me,"even",mine))
	know("Mara","Thorn")
	away("Thorn")
	var said: String = w.lucids.call_for(mara,"Thorn","account of Thorn")
	check(said==Lucid.line("comes","Thorn"),"Thorn comes: "+said)
	return [mara,w.people.get("Thorn~Mara")]

# ------------------------------------------------------------ how strong

func price(lessons: Dictionary) -> int:
	return Lucid.worth(lessons)

func measure():
	var mine := 0
	for skill in Balance.spread("Fighter","even",150).values():
		mine += Training.threshold(skill)
	for one in [["veteran","Healer",1000],["equal","Healer",150],["newcomer","Healer",20],["fighter","Fighter",700]]:
		var own := {}
		var ranks: Dictionary = Balance.spread(one[1],"even",one[2])
		for skill in ranks:
			own[skill] = Training.threshold(int(ranks[skill]))
		var got: Dictionary = Lucid.measured(own,mine)
		check(price(got)<=mine and price(got)>mine*.9,"%s is brought to the measure: %d of %d" % [one[0],price(got),mine])
		check(got.keys().all(func(skill): return own.get(skill,0)>0 or got[skill]==0),"%s learns nothing they never trained" % one[0])
		for skill in got:
			var cap: int = Training.cap(skill)
			check(cap<=0 or Training.rank(got[skill])<=cap,"%s keeps to the cap of %s" % [one[0],skill])
			check(got[skill]==Training.threshold(Training.rank(got[skill])),"%s has whole ranks in %s" % [one[0],skill])
		if one[0]=="veteran":
			check(Training.rank(got.Raising)==int(ranks.Raising),"a veteran's Raising comes along whole")
			check(Training.rank(got.Mending)<int(ranks.Mending),"and their Mending doesn't")
			# Their shape stays: whatever they had more of they still have more of.
			for a in own:
				for b in own:
					if a not in Lucid.DATA.whole and b not in Lucid.DATA.whole and Training.cap(a)<=0 and Training.cap(b)<=0 and own[a]>own[b]:
						check(got[a]>=got[b],"%s stays above %s" % [a,b])
	var none: Dictionary = Lucid.measured({"Endurance":0,"Poise":0},mine)
	check(price(none)<=mine and price(none)>mine*.8,"somebody who never trained anything comes with the plainest skills")
	check(price(Lucid.measured({"Endurance":Training.threshold(30)},0))==0,"nobody is more than somebody with nothing")
	var tiny: Dictionary = Lucid.measured({"Raising":Training.threshold(10),"Mending":Training.threshold(100)},600)
	check(price(tiny)<=600 and tiny.Raising<=300 and tiny.Mending>0,"what comes along whole leaves room for the rest")

# ------------------------------------------------------------ who may come

func manners():
	var mara = come("Mara","Fighter",Balance.spread("Fighter","even",40))
	var thorn = come("Thorn","Healer",Balance.spread("Healer","even",40),Vector2(1.5,0))
	come("Oak","Fighter",Balance.spread("Fighter","even",40),Vector2(-1.5,0))
	var ask := func(who): return w.lucids.call_for(mara,who,"account of "+who)
	check(ask.call("Thorn")==Lucid.line("awake","Thorn"),"nobody comes who is here")
	w.lucids.met.clear()
	steps(660)
	check(w.lucids.acquainted("Mara","Thorn") and w.lucids.acquainted("Thorn","Mara"),"ten seconds together are enough on a development server")
	w.dev = false
	check(not w.lucids.acquainted("Mara","Thorn"),"and not on any other")
	w.dev = true
	away("Thorn")
	check(w.lucids.call_for(mara,"Mara","account of Mara")==Lucid.line("own","Mara"),"nobody dreams of themselves")
	check(w.lucids.call_for(mara,"Thorn","account of Mara")==Lucid.line("own","Thorn"),"or of anybody on their own account")
	check(w.lucids.call_for(mara,"Nobody","")==Lucid.line("new","Nobody"),"or of a stranger")
	know("Mara","Nobody")
	w.lucids.met.erase(Lucid.pair("Mara","Thorn"))
	check(ask.call("Thorn")==Lucid.line("new","Thorn"),"they must have travelled together")
	know("Mara","Thorn")
	check(w.lucids.call_for(mara,"Nobody","")==Lucid.line("lost","Nobody") and w.lucids.out.is_empty(),"somebody without a record doesn't come")
	check(w.lucids.call_for(mara,"Thorn","somebody else")==Lucid.line("lost","Thorn"),"nor with the wrong account")
	check(ask.call("Thorn")==Lucid.line("comes","Thorn"),"Thorn comes")
	var l = w.people["Thorn~Mara"]
	check(l.fight.motion.point.distance_to(mara.fight.motion.point)<2,"beside her")
	check(ask.call("Thorn")==Lucid.line("already","Thorn"),"once")
	know("Mara","Oak")
	away("Oak")
	check(ask.call("Oak")==Lucid.line("full","Oak"),"and one at a time")
	check(w.lucids.let_go("Mara")==Lucid.line("goes","Thorn") and not w.people.has("Thorn~Mara"),"she lets them go")
	check(w.lucids.let_go("Mara")==Lucid.line("none"),"there is nobody left to let go")
	check(ask.call("Oak")==Lucid.line("comes","Oak"),"and then another may come")
	check(not World.valid_name("Thorn~Mara"),"no traveller can have a lucid's name")
	mara.fight.player.health = 0
	check(ask.call("Thorn")==Lucid.line("down","Thorn"),"nobody comes to somebody who lies there")
	hale(mara)
	# Somebody else can dream of the same friend, at their own measure.
	var pell = come("Pell","Fighter",Balance.spread("Fighter","even",10),Vector2(3,0))
	know("Pell","Oak")
	check(w.lucids.call_for(pell,"Oak","account of Oak")==Lucid.line("comes","Oak"),"two can dream of the same friend")
	check(Lucid.worth(w.people["Oak~Pell"].book.lessons)<Lucid.worth(w.people["Oak~Mara"].book.lessons),"each at their own measure")
	away("Pell")
	check(not w.people.has("Oak~Pell") and w.people.has("Oak~Mara"),"they go with whoever dreams them")
	check(w.join("Oak",9)=="" and not w.people.has("Oak~Mara"),"and when they wake")
	check(Lucid.line("near","Oak") in heard("Mara").map(func(l_): return l_.trim_prefix("✦ ")),"she is told")
	w.people.Oak.peer = 0
	w.people.Oak.expires = w.tick+480
	check(ask.call("Oak")==Lucid.line("awake","Oak"),"and they don't come while they are still leaving")

# ------------------------------------------------------------ nothing of them is kept

func sleep():
	come("Thorn","Healer",Balance.spread("Healer","even",400),Vector2(1.5,0))
	var mara = come("Mara","Fighter",Balance.spread("Fighter","even",60))
	know("Mara","Thorn")
	w.people.Thorn.book.bag["bread"] = 3
	w.people.Thorn.dirty = true
	away("Thorn")
	var path: String = w.path_for("Thorn")
	var was := FileAccess.get_file_as_string(path)
	w.lucids.call_for(mara,"Thorn")
	var l = w.people["Thorn~Mara"]
	check(l.book.bag.is_empty() and l.book.glints==0,"they bring nothing they own")
	check(l.book.file=="" and l.dream.real.file=="","neither record knows where it was saved")
	check(Lucid.worth(l.book.lessons)<=Lucid.worth(mara.book.lessons),"no more than Mara")
	l.dirty = true
	l.fight.player.health = 12
	steps(90)
	w.checkpoint(l)
	for g in w.people.values():
		g.dirty = true
		w.checkpoint(g)
	check(FileAccess.get_file_as_string(path)==was,"the friend's save is what it was, to the letter")
	check(not FileAccess.file_exists(w.path_for("Thorn~Mara")) and DirAccess.get_files_at(w.storage).size()<=4,"and a lucid has none")
	check(l.fight.motion.passes==mara.fight.motion.passes,"barred ways are open to them as to her")

# ------------------------------------------------------------ they count for nobody

func nobody():
	var both := two(60,60,"Fighter","Fighter")
	var mara = both[0]
	var l = both[1]
	steps(5)
	check(w.context(mara).company==0,"they are no company for a teacher")
	check(not w.sharing.online(l.who) and w.sharing.share("Mara",l.who).ends_with("not in the world."),"nobody shares with them")
	check(w.action(l,1,"gather","","").is_empty(),"nobody acts in their name")
	l.told_to(w,[[1,Vector2.RIGHT,true,[]]])
	check(l.sequence==0,"or steers them")
	# Alone they earn nobody anything, and with her only her.
	var s = beast("holt_hound",Vector2(3,0))
	s.efforts = {l.who:40}
	s.contributors = {l.who:w.tick}
	var before: int = mara.book.practice
	w.award(s,l)
	check(l.book.practice==Lucid.worth(l.book.lessons) and mara.book.practice==before,"a lucid learns nothing, and Mara nothing for watching")
	check(w.news.is_empty() or w.news.all(func(n): return not str(n.words).contains("~")),"nobody hears of them")
	var marrow = beast("old_marrow",Vector2(3,0))
	w.draw.keepers.append(marrow)
	marrow.alert = true
	w.draw.note(l.who,marrow.point)
	check(marrow.part.is_empty(),"they take no part in what is drawn for")
	w.draw.note("Mara",marrow.point)
	check(marrow.part.has("Mara"),"and Mara does")
	marrow.efforts = {l.who:40,"Mara":4}
	marrow.contributors = {"Mara":w.tick}
	w.award(marrow,l)
	check(w.news.any(func(n): return n.words.get("who")=="Mara"),"what they brought down she did")
	check(w.news.all(func(n): return not str(n.words).contains("~")),"and nobody hears of a lucid")
	# On the wire they are a name like any other, and one's own is no obstacle.
	var card: PackedByteArray = preload("res://picture.gd").card(l)
	check(card[2]=="Thorn~Mara".length(),"their name goes on a card")
	mara.fight.motion.point = field
	l.fight.motion.point = field+Vector2(.5,0)
	w.elbows.follow(mara,field)
	w.elbows.follow(l,field)
	check(w.bodies(mara).is_empty() and w.bodies(l).size()==1,"she walks through her own lucid, which doesn't walk through her")

func beast(id: String,off: Vector2):
	var s = w.habitat.at_den("Trial "+id)
	check(s and s.definition.id==id,"a "+id)
	s.health = s.definition.health
	s.home = field+off
	s.point = field+off
	s.alert = false
	return s

# ------------------------------------------------------------ what they learn

func learning():
	var both := two(60,60)
	var mara = both[0]
	var l = both[1]
	var kind: Dictionary = Encounter.FORMS.holt_hound
	check(l.dream.real.share_of(kind)>.9,"a hound still teaches Thorn")
	var kept := 0
	var given := 0
	for i in 5:
		kept += w.sharing.divert("Mara",kind,37)
		given += 37
	var note: Dictionary = w.lucids.asleep.Thorn
	check(note.gain>0 and kept+note.gain==given,"nothing is made and nothing lost: %d and %d of %d" % [kept,note.gain,given])
	check(absf(note.gain-given*.1)<=1.5,"a tenth, as with a share")
	# A day has its measure.
	for i in 400:
		w.sharing.divert("Mara",kind,60)
	var most := Lucid.allowance(l.dream.real)
	check(note.gain<=most and note.gain>most*.9,"no more than a lesson in a day: %d of %d" % [note.gain,most])
	check(w.sharing.divert("Mara",kind,60)==60,"and what they can't take stays with Mara")
	var so_far: int = note.gain
	w.lucids.date += 1
	w.sharing.divert("Mara",kind,60)
	check(note.gain>so_far,"the next day they can learn again")
	# A friend with a share as well has both, and neither from nothing.
	come("Ivy","Fighter",Balance.spread("Fighter","even",60),Vector2(2,2))
	w.sharing.share("Mara","Ivy")
	so_far = note.gain
	var ivy: int = w.people.Ivy.book.practice
	kept = 0
	for i in 10:
		kept += w.sharing.divert("Mara",kind,50)
	check(kept+note.gain-so_far+w.people.Ivy.book.practice-ivy==500,"with a share besides, it still comes to the same")
	# Awake again.
	w.notices.clear()
	var was: int = JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Thorn"))).practice
	var due: int = note.gain
	check(w.join("Thorn",20)=="","Thorn wakes")
	check(w.people.Thorn.book.practice==was+due,"what they dreamt is theirs: %d and %d" % [was,due])
	check(int(JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Thorn"))).practice)==was+due,"and saved")
	check(heard("Thorn")==[said("dreamt",{"with":"Mara"}),said("learned")],"they remember a face, and that they learned: "+str(heard("Thorn")))
	check(heard("Thorn").all(func(line): return RegEx.create_from_string("[0-9]").search(line)==null),"without a number")
	check(note.gain==0 and note.today>0,"it is given once, and the day goes on")
	away("Thorn")
	w.notices.clear()
	w.join("Thorn",21)
	check(heard("Thorn").is_empty(),"a night without dreams is told of by nobody")
	check(w.people.Thorn.book.practice==was+due,"and brings nothing")
	# Whoever learns from the other side forgets nothing for it in their sleep (turning.gd).
	var ash = come("Ash","Healer",{"Fitness":7,"Mending":30,"Kindling":25,"Solace":20},Vector2(2,1))
	ash.book.collect("captain","Force")
	check(ash.book.manage("Force","train") and Training.wears(Training.levels(ash.book.lessons),"Force").has("Mending"),"Ash learns to fight, which costs them something")
	ash.dirty = true
	w.checkpoint(ash)
	know("Mara","Ash")
	away("Ash")
	w.lucids.let_go("Mara")
	w.lucids.call_for(mara,"Ash","account of Ash")
	for day in 6:
		w.lucids.date += 1
		for i in 60:
			w.sharing.divert("Mara",kind,60)
	due = w.lucids.asleep.Ash.gain
	check(w.people["Ash~Mara"].dream.real.level("Force")==0 and due>Training.threshold(1),"six nights of it finish no such lesson (%d)" % due)
	w.join("Ash",22)
	ash = w.people.Ash
	check(ash.book.reserve==due and ash.book.level("Mending")==30 and ash.book.level("Force")==0 and ash.book.focus=="Force","it is saved for when they are awake")
	check(ash.book.turning==Turning.blank(),"and nothing has faded")
	ash.book.absorb(1)
	check(ash.book.level("Force")>0 and ash.book.reserve==0 and not ash.book.turning.waning.is_empty(),"and goes into it with the first they learn awake")
	away("Ash")
	w.lucids.let_go("Mara")
	# Whoever has outgrown a creature learns nothing from it, however they came.
	away("Thorn")
	var old = come("Pell","Healer",Balance.spread("Healer","even",900),Vector2(3,0))
	know("Mara","Pell")
	away("Pell")
	w.lucids.call_for(mara,"Pell","account of Pell")
	check(w.people.has("Pell~Mara") and old!=null,"a veteran comes too")
	check(w.sharing.divert("Mara",kind,60)>=54 and w.lucids.asleep.Pell.gain==0,"and learns nothing from hounds")

# ------------------------------------------------------------ walking along

func walking():
	var both := two(60,60,"Fighter","Fighter")
	var mara = both[0]
	var l = both[1]
	var worst := [0.0]
	var jumps := [0]
	var last := [l.fight.motion.point]
	var look := func():
		worst[0] = maxf(worst[0],l.fight.motion.point.distance_to(mara.fight.motion.point))
		if last[0].distance_to(l.fight.motion.point)>1:
			jumps[0] += 1
		last[0] = l.fight.motion.point
	# A minute across country and back, round whatever stands there.
	for leg in [Vector2.RIGHT,Vector2(1,1).normalized(),Vector2.UP,Vector2.LEFT,Vector2(-1,-1).normalized(),Vector2.DOWN]:
		for i in 300:
			w.steer(mara,mara.sequence+1,leg,true)
			w.step()
			look.call()
	check(worst[0]<8 and jumps[0]==0,"they keep up: %.1f m at most, %d jumps" % [worst[0],jumps[0]])
	w.steer(mara,mara.sequence+1,Vector2.ZERO,false)
	steps(180)
	check(not l.active and l.fight.motion.point.distance_to(mara.fight.motion.point)<4.2,"and stand when she stands")
	check(l.fight.motion.point.distance_to(mara.fight.motion.point)>.7,"not on her feet")
	# Through a town, by the ways people walk: from the font in and out of houses.
	var ways: int = 0
	for plan in houses(mara.fight.motion):
		mara.fight.motion.point = plan[0]
		w.lucids.appear(l,mara)
		last[0] = l.fight.motion.point
		steps(20)
		last[0] = l.fight.motion.point
		var inside := false
		for goal in plan:
			for i in 420:
				var m = mara.fight.motion
				if m.point.distance_to(goal)<.4:
					break
				w.steer(mara,mara.sequence+1,m.point.direction_to(goal),true)
				w.step()
				look.call()
			w.steer(mara,mara.sequence+1,Vector2.ZERO,false)
			steps(200,look)
			inside = inside or l.fight.motion.map.building_at(l.fight.motion.point)!=null
		ways += int(inside)
		check(l.fight.motion.point.distance_to(mara.fight.motion.point)<6 and l.fight.motion.storey==mara.fight.motion.storey,"in and out of a house after her")
	check(ways>0,"they have been in a house: %d" % ways)
	print("  after her through houses with %d jumps" % jumps[0])
	# Suddenly somewhere else, they are there as well.
	mara.fight.motion.point = mara.fight.motion.resume(World.FONT)
	steps(3)
	mara.fight.motion.point = field
	steps(3)
	check(l.fight.motion.point.distance_to(field)<3,"wherever she is, there they are")
	# At the font they rest by themselves.
	mara.fight.motion.point = mara.fight.motion.resume(World.FONT+Vector2(2.5,0))
	w.lucids.appear(l,mara)
	l.fight.player.health = l.fight.player.vitality*.5
	steps(1200)
	check(l.fight.player.health==l.fight.player.vitality,"they rest at the font: %.0f" % l.fight.player.health)

# Through all twenty doorways of the hive, where a step comes out somewhere else.
func below():
	var both := two(60,60,"Fighter","Fighter")
	var mara = both[0]
	var l = both[1]
	var m = mara.fight.motion
	var lagged := []
	for s in m.map.seams:
		m.ensure_at(s.at)
		m.point = s.at-s["in"]*2.5
		m.storey = 0
		m.passes = {"HiveCrack":true,"OldCutFall":true}
		w.lucids.appear(l,mara)
		var worst := 0
		var leaps := 0
		for i in 240:
			var before: Vector2 = l.fight.motion.point
			w.steer(mara,mara.sequence+1,s["in"],i<150)
			m.passes = {"HiveCrack":true,"OldCutFall":true}
			w.step()
			var far: float = before.distance_to(l.fight.motion.point)
			# Through the doorway is no leap: that one is exactly as long as the doorway is.
			leaps += int(far>1 and absf(far-s.shift.length())>1)
			worst = maxi(worst,0 if l.fight.motion.point.distance_to(m.point)<9 else worst+1)
		if m.point.distance_to(s.at+s.shift)>20:
			print("  Mara didn't get through ",s.name)
		check(l.fight.motion.point.distance_to(m.point)<9,"%s: they are with her after it" % s.name)
		if leaps:
			lagged.append(s.name)
	check(lagged.is_empty(),"on their own feet: %s" % [lagged])
	# Up every flight of stairs there is, and down again.
	for tile in [Vector2i(5,22),Vector2i(7,20)]:
		m.map.ensure_chunk(tile)
	var flights := 0
	lagged.clear()
	for tile in m.map.tiles.values():
		for plan in tile.buildings:
			for flight in plan.stairs:
				var way: Vector2 = flight.run.normalized()
				var head: Vector2 = flight.foot+flight.run
				if not m.clear_spot(flight.foot-way*.6,flight.low) or not m.clear_spot(head+way*.6,flight.low+1):
					continue
				flights += 1
				for up in [true,false]:
					m.storey = flight.low if up else flight.low+1
					m.point = flight.foot-way*.6 if up else head+way*.6
					w.lucids.appear(l,mara)
					var goal: Vector2 = head+way*.6 if up else flight.foot-way*.6
					var leaps := 0
					for i in 420:
						var before: Vector2 = l.fight.motion.point
						w.steer(mara,mara.sequence+1,m.point.direction_to(goal),m.point.distance_to(goal)>.2 and i<240)
						w.step()
						leaps += int(before.distance_to(l.fight.motion.point)>1)
					check(m.storey==(flight.low+1 if up else flight.low),"Mara is up or down")
					check(l.fight.motion.point.distance_to(m.point)<9 and l.fight.motion.shares_space(m),"and they with her: %.1f m, %d and %d" % [l.fight.motion.point.distance_to(m.point),l.fight.motion.storey,m.storey])
					if leaps:
						lagged.append([plan.centre,flight.low,up])
	check(flights>=5,"there are houses with stairs")
	print("  over %d flights of stairs, and by simply being there: %s" % [flights,lagged])

# Doors of houses: before the door, inside it, and before it again.
func houses(m) -> Array:
	var out := []
	m.map.ensure_chunk(m.map.key_at(World.FONT))
	m.ensure_at(World.FONT)
	for tile in m.map.tiles.values():
		for plan in tile.buildings:
			for k in 72:
				var middle: Vector2 = plan.bounds.get_center()
				var way := Vector2.from_angle(TAU*k/72)
				var far: float = plan.bounds.size.length()/2+2.0
				if out.size()<3 and range(0,int(far/.25)).all(func(i): return m.clear_spot(middle+way*(far-i*.25),0)):
					out.append([middle+way*far,middle+way*.5,middle+way*far])
					break
	return out

# ------------------------------------------------------------ mending

func mending():
	var both := two(80,80)
	var mara = both[0]
	var l = both[1]
	mara.fight.player.health = mara.fight.player.vitality*.4
	steps(900)
	check(mara.fight.player.health>mara.fight.player.vitality*.8,"they mend her: %.0f" % mara.fight.player.health)
	hale(l)
	mara.fight.player.blow = 5
	mara.fight.player.health = 0
	var up := false
	for i in 1200:
		w.step()
		up = up or mara.fight.player.health>0
	check(up,"and put her back on her feet")
	check(w.news.is_empty(),"which is nobody's news")
	# And she them, which teaches her as with anybody (credit_raise).
	var other = fresh()
	w = other
	both = two(80,80,"Healer","Fighter")
	mara = both[0]
	l = both[1]
	var s = beast("holt_hound",Vector2(30,0))
	s.felled = {l.who:10.0}
	l.fight.player.blow = 5
	l.fight.player.health = 0
	steps(5)
	for i in 600:
		var m = mara.fight.motion
		w.steer(mara,mara.sequence+1,m.point.direction_to(l.fight.motion.point),true)
		w.step()
		if l.fight.player.health>0:
			break
	check(l.fight.player.health>0 and s.raisers.has("Mara"),"a lucid can be raised, and it teaches")
	var weak: float = l.fight.player.health
	for i in 240:
		w.steer(mara,mara.sequence+1,mara.fight.motion.point.direction_to(l.fight.motion.point),true)
		w.step()
	check(l.fight.player.health>weak+10,"and mended by leaning on them, as anybody: %.0f and %.0f" % [weak,l.fight.player.health])
	# One whom nobody can raise fades, and sleeps a while.
	mara.fight.motion.point += Vector2(60,0)
	l.fight.motion.point = field
	l.fight.player.blow = 100
	l.fight.player.health = 0
	mara.book.stone = false
	for i in int(Lucid.DATA.stays*60)+120:
		w.step()
	check(not w.people.has("Thorn~Mara"),"one whom nobody can raise fades")
	check(w.lucids.call_for(mara,"Thorn","account of Thorn")==Lucid.line("tired","Thorn"),"and doesn't come again at once")
	w.tick += int(Lucid.DATA.rest*60)
	check(w.lucids.call_for(mara,"Thorn","account of Thorn")==Lucid.line("comes","Thorn"),"but in a while")

# ------------------------------------------------------------ fighting

func fighting():
	var both := two(80,80,"Fighter","Fighter")
	var mara = both[0]
	var l = both[1]
	var s = beast("holt_hound",Vector2(30,0))
	steps(240)
	check(not s.alert and s.health==s.definition.health and l.dream.mind.target==null,"they start nothing by themselves")
	check(l.fight.motion.point.distance_to(mara.fight.motion.point)<5,"and stay with her")
	s = beast("holt_hound",Vector2(7,0))
	var bit := false
	for i in 1800:
		if s.health<=0:
			break
		var m = mara.fight.motion
		w.steer(mara,mara.sequence+1,m.point.direction_to(s.point),true)
		w.step()
		bit = bit or s.efforts.has(l.who)
	check(s.health<=0 and bit,"they fight beside her")
	check(mara.book.practice>Lucid.worth(mara.book.lessons)-1 and mara.book.reserve>0,"and she learns from it")
	check(w.lucids.asleep.Thorn.gain>0 and w.lucids.asleep.Thorn["with"]=="Mara","and so do they")

# ------------------------------------------------------------ doing as they are told

func apart(l,g) -> float:
	return l.fight.motion.point.distance_to(g.fight.motion.point)

func walk(g,way: Vector2,ticks: int,each:=Callable()):
	for i in ticks:
		w.steer(g,g.sequence+1,way,way!=Vector2.ZERO)
		w.step()
		if each:
			each.call()

func events(g) -> Array:
	return g.fight.events

func waiting():
	var both := two(80,80,"Fighter","Fighter")
	var mara = both[0]
	var l = both[1]
	steps(60)
	w.lucids.stirred.clear()
	check(w.lucids.order(mara,"dance")=="" and l.dream.mind.order=="free" and not w.lucids.stirred,"an order nobody knows is none")
	check(w.lucids.order(come("Wren","Fighter",{},Vector2(4,4)),"wait")=="" and l.dream.mind.order=="free","and nobody else gives any")
	w.lucids.order(mara,"wait")
	check(w.lucids.stirred.has("Mara") and w.lucids.told("Mara")[0].slice(0,3)==["Thorn~Mara","Thorn","wait"],"her client hears that they wait")
	var post: Vector2 = l.fight.motion.point
	walk(mara,Vector2.RIGHT,300)
	check(l.fight.motion.point.distance_to(post)<.1 and apart(l,mara)>12,"they wait: %.1f m away" % apart(l,mara))
	# What she fights is no business of theirs, but what is at them is.
	var s = beast("holt_hound",Vector2.ZERO)
	s.point = mara.fight.motion.point+Vector2(-7,0)
	s.home = s.point
	s.alert = true
	s.quarry = "Mara"
	s.efforts = {"Mara":5.0}
	walk(mara,Vector2.ZERO,60)
	check(s.efforts.has("Mara") and l.fight.motion.point.distance_to(post)<.1 and l.dream.mind.target==null,"they don't leave their place for a fight of hers")
	s.point = post+Vector2(-1.4,0)
	s.home = s.point
	s.quarry = l.who
	s.efforts = {}
	var furthest := 0.0
	var bit := false
	for i in 1500:
		if s.health<=0:
			break
		hale(l)
		w.step()
		bit = bit or s.efforts.has(l.who)
		furthest = maxf(furthest,l.fight.motion.point.distance_to(post))
	check(bit and s.health<=0 and furthest<4,"what comes to them they fight, and stay about there: %.1f m" % furthest)
	s.health = 0
	steps(240)
	check(l.fight.motion.point.distance_to(post)<.8,"and then stand there again: %.2f" % l.fight.motion.point.distance_to(post))
	# Called, they come the way she went, on their own feet.
	var jumps := 0
	var last: Vector2 = l.fight.motion.point
	w.lucids.order(mara,"free")
	for i in 420:
		w.step()
		jumps += int(last.distance_to(l.fight.motion.point)>1)
		last = l.fight.motion.point
	check(apart(l,mara)<5 and jumps==0,"called, they walk over: %.1f m, %d jumps" % [apart(l,mara),jumps])
	# Too far off they come by themselves, wherever she is by then.
	w.lucids.order(mara,"wait")
	w.lucids.stirred.clear()
	mara.fight.events.clear()
	mara.fight.motion.point = mara.fight.motion.resume(World.FONT)
	steps(5)
	check(apart(l,mara)<3 and l.dream.mind.order=="free" and w.lucids.stirred.has("Mara"),"nobody waits for good")
	check(events(mara)==[Lucid.line("behind","Thorn")],"and she hears of it: %s" % [events(mara)])

func close():
	var both := two(80,80,"Fighter","Fighter")
	var mara = both[0]
	var l = both[1]
	w.lucids.order(mara,"close")
	var most := [0.0]
	walk(mara,Vector2.RIGHT,60)
	walk(mara,Vector2.UP,300,func(): most[0] = maxf(most[0],apart(l,mara)))
	walk(mara,Vector2.ZERO,180)
	check(most[0]<4 and apart(l,mara)<2.3,"right behind her: %.1f m at most, then %.1f" % [most[0],apart(l,mara)])
	var s = beast("holt_hound",Vector2.ZERO)
	s.health = 100000
	s.point = mara.fight.motion.point+Vector2(3,0)
	s.home = s.point
	for i in 900:
		hale(l)
		hale(mara)
		w.steer(mara,mara.sequence+1,mara.fight.motion.point.direction_to(s.point),true)
		w.step()
	check(s.efforts.has("Mara") and not s.efforts.has(l.who),"she fights and they don't, whatever is about: %s" % [s.efforts])
	s.quarry = l.who
	l.fight.motion.point = l.fight.motion.resume(s.point+Vector2(0,1.2))
	for i in 300:
		hale(l)
		hale(mara)
		w.step()
	check(not s.efforts.has(l.who),"nor when it is at them")
	w.lucids.order(mara,"free")
	for i in 600:
		hale(l)
		hale(mara)
		w.steer(mara,mara.sequence+1,mara.fight.motion.point.direction_to(s.point),true)
		w.step()
	check(s.efforts.has(l.who),"as they see fit, they join in again")
	# A Healer who keeps close mends all the same.
	w = fresh()
	both = two(80,80)
	mara = both[0]
	l = both[1]
	w.lucids.order(mara,"close")
	mara.fight.player.health = mara.fight.player.vitality*.4
	steps(900)
	check(mara.fight.player.health>mara.fight.player.vitality*.8,"a Healer mends her from there: %.0f" % mara.fight.player.health)

# As her client does it: the way they are to go, marked as theirs.
func hand(g,way: Vector2,ticks: int,each:=Callable()):
	for i in ticks:
		w.steer(g,g.sequence+1,way,way!=Vector2.ZERO,[],true)
		w.step()
		if each:
			each.call()

func leading():
	var both := two(80,80,"Fighter","Fighter")
	var mara = both[0]
	var l = both[1]
	steps(60)
	var mind = l.dream.mind
	# Asking for it without leave does nothing but stand.
	var stood: Vector2 = mara.fight.motion.point
	var theirs: Vector2 = l.fight.motion.point
	hand(mara,Vector2.RIGHT,60)
	check(mara.fight.motion.point.distance_to(stood)<.05 and l.fight.motion.point.distance_to(theirs)<.05,"who says that they lead, and doesn't, only stands there")
	check(w.lucids.order(mara,"lead")==Lucid.line("leads","Thorn") and mind.led==Lucid.DATA.lead,"she leads them")
	check(w.lucids.told("Mara")[0][3]>0,"and her client hears it")
	hand(mara,Vector2.RIGHT,120)
	check(mara.fight.motion.point.distance_to(stood)<.05,"she stands still herself")
	check(l.fight.motion.point.x-theirs.x>6,"and they go where she says: %.1f m" % (l.fight.motion.point.x-theirs.x))
	var most := [0.0]
	hand(mara,Vector2.RIGHT,400,func(): most[0] = maxf(most[0],apart(l,mara)))
	check(most[0]>Lucid.DATA.reach-2 and most[0]<Lucid.DATA.reach+1 and mind.led>0,"as far as they can go: %.1f m" % most[0])
	hand(mara,Vector2.UP,200,func(): most[0] = maxf(most[0],apart(l,mara)))
	check(most[0]<Lucid.DATA.reach+1 and mind.led>0,"and along the edge of it")
	check(w.lucids.order(mara,"lead")=="","once is enough")
	w.lucids.stirred.clear()
	mara.fight.events.clear()
	hand(mara,Vector2.ZERO,int(Lucid.DATA.lead*60)-715)
	check(mind.led<=0 and events(mara)==[Lucid.line("opens","Thorn")] and w.lucids.stirred.has("Mara"),"for a short while: %s" % [events(mara)])
	var jumps := 0
	var last: Vector2 = l.fight.motion.point
	for i in 480:
		w.step()
		jumps += int(last.distance_to(l.fight.motion.point)>1)
		last = l.fight.motion.point
	check(apart(l,mara)<5 and jumps==0,"then they walk back: %.1f m, %d jumps" % [apart(l,mara),jumps])
	check(w.lucids.order(mara,"lead")==Lucid.line("sleepy","Thorn"),"and not again at once")
	w.tick += int(Lucid.DATA.lead_rest*60)
	# A blow opens her eyes, and so does her own hand.
	w.lucids.order(mara,"lead")
	hand(mara,Vector2.LEFT,30)
	mara.fight.player.health -= 1
	hand(mara,Vector2.LEFT,2)
	check(mind.led<=0 and Lucid.line("start","Thorn") in events(mara),"a blow opens her eyes")
	w.tick += int(Lucid.DATA.lead_rest*60)
	w.lucids.order(mara,"lead")
	w.action(mara,mara.request+1,"blade","","off")
	check(mind.led<=0,"and so does whatever she does herself")
	# What they are led to, they fight, for her.
	w.tick += int(Lucid.DATA.lead_rest*60)
	steps(300)
	var s = beast("holt_hound",Vector2.ZERO)
	s.point = mara.fight.motion.point+Vector2(9,0)
	s.home = s.point
	var bit := false
	w.lucids.order(mara,"wait")
	w.lucids.order(mara,"lead")
	for i in 900:
		if mind.led<=0 or s.health<=0:
			break
		hale(l)
		hand(mara,l.fight.motion.point.direction_to(s.point),1)
		bit = bit or s.efforts.has(l.who)
	check(bit and s.health<=0 and mind.led>0,"led to a hound, they fight it")
	# Left where they are if that is what they were told before.
	s.health = 0
	var at: Vector2 = l.fight.motion.point
	w.lucids.order(mara,"wait")
	check(mind.led<=0,"any other order lets go")
	steps(200)
	check(l.fight.motion.point.distance_to(at)<1 and mind.post==at,"and there they wait: %.2f" % l.fight.motion.point.distance_to(at))
	# Nobody is led from the ground, from another floor or by somebody at work.
	w.tick += int(Lucid.DATA.lead_rest*60)
	mara.fight.motion.point += Vector2(-Lucid.DATA.reach-4,0)
	check(w.lucids.order(mara,"lead")==Lucid.line("apart","Thorn"),"nor from too far away")
	mara.fight.motion.point = at+Vector2(2,0)
	mara.fight.player.health = 0
	check(w.lucids.order(mara,"lead")==Lucid.line("down","Thorn"),"nor from the ground")
	w.lucids.order(mara,"free")
	check(mind.order=="free","from where one can still call them")
	# Their own fall lets go as well.
	hale(mara)
	check(w.lucids.order(mara,"lead")==Lucid.line("leads","Thorn"),"once more")
	l.fight.player.health = 0
	steps(2)
	check(mind.led<=0,"nobody leads who lies there")

# Sent somewhere awkward, told to wait there and called from far off: on their feet as
# long as there is a way, and never gone for good. Then the same without a call.
func astray():
	var both := two(80,80,"Fighter","Fighter")
	var mara = both[0]
	var l = both[1]
	var m = mara.fight.motion
	var lm = l.fight.motion
	var mind = l.dream.mind
	seed(7)
	var tally := {}
	var slowest := 0.0
	var places := [["town",World.FONT,0]]
	for plan in houses(m):
		places.append(["house",plan[1],0])
	for tile in m.map.tiles.values():
		for plan in tile.buildings:
			for flight in plan.stairs.slice(0,1):
				var head: Vector2 = flight.foot+flight.run+flight.run.normalized()*.6
				if places.size()<7 and flight.low==0 and m.clear_spot(head,1):
					places.append(["upstairs",head,1])
	for s in m.map.seams.slice(0,4):
		places.append(["hive",s.at-s["in"]*2.5,0])
	for place in places:
		for go in 6:
			m.ensure_at(place[1])
			m.velocity = Vector2.ZERO
			m.storey = place[2]
			m.point = m.resume(place[1]) if place[2]==0 else place[1]
			w.lucids.order(mara,"free")
			w.lucids.appear(l,mara)
			l.dream.again = 0
			hale(l)
			hale(mara)
			steps(5)
			w.lucids.order(mara,"lead")
			var way := Vector2.from_angle(randf()*TAU)
			for i in 14:
				if mind.led<=0:
					break
				way = way.rotated(randf_range(-1,1))
				hand(mara,way,45)
			w.lucids.order(mara,"wait")
			# She goes off the other way as far as she gets, round corners too.
			way = -way
			var post: Vector2 = lm.point
			for i in 12:
				if m.point.distance_to(post)>31:
					break
				walk(mara,way,30)
				if m.velocity.length()<1:
					way = way.rotated(randf_range(1,2.5))
			walk(mara,Vector2.ZERO,40)
			var from := apart(l,mara)
			var gave_up: bool = mind.order=="free"
			w.lucids.order(mara,"free")
			var leapt := false
			var time := 0
			while time<2400 and (apart(l,mara)>5 or not lm.shares_space(m)):
				var before: Vector2 = lm.point
				w.step()
				time += 1
				# A doorway of the hive is no leap (below).
				if before.distance_to(lm.point)>1 and not m.map.seams.any(func(s): return absf(before.distance_to(lm.point)-s.shift.length())<1):
					leapt = true
			check(time<2400,"%s: they are with her again, from %.0f m" % [place[0],from])
			slowest = maxf(slowest,time/60.0)
			var row: Array = tally.get_or_add(place[0],[0,0,0,0.0])
			row[0] += int(not leapt and not gave_up)
			row[1] += int(leapt)
			row[2] += int(gave_up)
			row[3] = maxf(row[3],from)
	for place in tally:
		print("  %s: on foot %d, simply there %d (of those too far off already %d), from up to %.0f m" % ([place]+tally[place]))
	print("  %.0f s at most" % slowest)
	check(slowest<21,"it never takes long: %.0f s" % slowest)
	# Without a call: past the limit they come, a little before it they don't.
	m.storey = 0
	m.point = field
	w.lucids.order(mara,"free")
	w.lucids.appear(l,mara)
	w.lucids.order(mara,"wait")
	var spot: Vector2 = lm.point
	while mind.order=="wait" and m.point.distance_to(spot)<60:
		walk(mara,Vector2.RIGHT,5)
	check(absf(m.point.distance_to(spot)-Lucid.DATA.waits)<2,"as far as she can see them: %.0f m" % m.point.distance_to(spot))
	walk(mara,Vector2.ZERO,600)
	check(apart(l,mara)<5 and mind.order=="free","and then they are with her, as ever")
	# Fallen and left behind, they don't keep their place for good.
	l.fight.player.blow = 1
	l.fight.player.health = 0
	come("Ash","Healer",{"Raising":10,"Mending":50},lm.point-field+Vector2(3,0))
	walk(mara,Vector2.LEFT,480)
	check(apart(l,mara)>Lucid.DATA.waits and w.people.has(l.who) and l.fight.player.fall==1,"she leaves them lying beside a Healer who does nothing")
	walk(mara,Vector2.ZERO,int(Lucid.DATA.stays*60)+60)
	check(not w.people.has(l.who),"and they fade")

# ------------------------------------------------------------ more than one

# Their friend signs in while they walk with somebody.
func waking():
	var kind: Dictionary = Encounter.FORMS.holt_hound
	var never: float = Lucid.DATA.both
	check(never>=2*World.INTEREST,"nobody is shown two who are that far apart")
	var both := two(60,60)
	var mara = both[0]
	var l = both[1]
	var d = l.dream
	var there: Vector2 = mara.fight.motion.point
	var off := func(metres: float):
		mara.fight.motion.point = mara.fight.motion.resume(there-Vector2(0,metres))
		w.lucids.appear(l,mara)
	w.sharing.divert("Mara",kind,100)
	off.call(never+60)
	steps(5)
	# On no account by anybody who may not come in.
	w.notices.clear()
	w.people.Mara.book.owner = "account of Mara"
	check(w.join("Thorn",20,"somebody else")!="" and d.up.is_empty() and heard("Mara").is_empty(),"whoever is turned away at the door wakes nobody")
	# Far off: they stay a while.
	check(w.join("Thorn",20,"account of Thorn")=="","Thorn signs in")
	check(w.people.has("Thorn~Mara") and heard("Mara")==[said("stirs")],"and their lucid is still there: "+str(heard("Mara")))
	check(heard("Thorn")==[said("dreamt",{"with":"Mara"}),said("learned")],"Thorn knows whose face it was")
	var row: Array = w.lucids.told("Mara")[0]
	check(row[6]==Lucid.DATA.wakes_dev and row[7]==row[6] and "Mara" in w.lucids.stirred,"Mara's client is told how long")
	check(w.lucids.call_for(mara,"Thorn","account of Thorn")==Lucid.line("already","Thorn"),"nobody comes twice")
	# Nobody learns in two places at once.
	var note: Dictionary = w.lucids.asleep.Thorn
	check(w.sharing.divert("Mara",kind,100)==100 and note.gain==0 and note["with"]=="","nothing is learned asleep any more, and Mara keeps it")
	# A lost connection is no new beginning.
	steps(600)
	w.people.Thorn.peer = 0
	w.people.Thorn.expires = w.tick+480
	steps(60)
	w.notices.clear()
	check(w.join("Thorn",21,"account of Thorn")=="" and absf(d.left-(Lucid.DATA.wakes_dev-11))<.1 and heard("Mara").is_empty(),"back from a lost connection, it goes on as it was: %.1f s left" % d.left)
	# Signed out again, the dream holds, by what they are now.
	w.people.Thorn.book.lessons["Endurance"] += 5000
	var ranks: int = w.people.Thorn.book.lessons["Endurance"]
	w.leave("Thorn")
	check(not w.people.has("Thorn") and d.up.is_empty() and heard("Mara")==[said("settles")] and w.lucids.told("Mara")[0][6]<0,"asleep again, and all is as it was")
	check(d.real.lessons["Endurance"]==ranks and d.real.file=="","by what they know now")
	w.sharing.divert("Mara",kind,100)
	var saved = JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Thorn")))
	check(note.gain>0 and int(saved.lessons["Endurance"])==ranks and int(saved.practice)+note.gain==d.real.practice,"they learn again, and their save knows nothing of it")
	steps(int(Lucid.DATA.wakes_dev*60)+100)
	check(w.people.has("Thorn~Mara"),"and nobody goes")
	# The time runs out.
	w.join("Thorn",22,"account of Thorn")
	w.notices.clear()
	var whole := int(Lucid.DATA.wakes_dev*60)
	steps(int(whole*(1-Lucid.DATA.almost))-30)
	check(heard("Mara").is_empty(),"not a word meanwhile")
	steps(60)
	check(heard("Mara")==[said("almost")],"then that it is nearly over")
	steps(int(whole*Lucid.DATA.almost)-60)
	check(w.people.has("Thorn~Mara"),"to the end")
	steps(40)
	check(not w.people.has("Thorn~Mara") and heard("Mara")==[said("almost"),said("woke")] and w.people.has("Thorn"),"and they are gone")
	check(w.lucids.call_for(mara,"Thorn","account of Thorn")==Lucid.line("awake","Thorn"),"nobody dreams of somebody awake")
	# Not from the middle of a fight, but not for ever either.
	w.leave("Thorn")
	w.lucids.call_for(mara,"Thorn","account of Thorn")
	l = w.people["Thorn~Mara"]
	w.join("Thorn",23,"account of Thorn")
	var s = beast("holt_hound",mara.fight.motion.point-field+Vector2(-3,0))
	var fight := func():
		s.health = s.definition.health
		s.alert = true
		s.point = mara.fight.motion.point+Vector2(-2,0)
		hale(mara)
		hale(l)
	l.dream.left = .2
	steps(int(Lucid.DATA.over*30),fight)
	check(w.people.has("Thorn~Mara") and l.dream.left<-1,"they see a fight through")
	s.health = 0
	s.alert = false
	steps(20)
	check(not w.people.has("Thorn~Mara"),"and go when it is won")
	w.leave("Thorn")
	w.lucids.call_for(mara,"Thorn","account of Thorn")
	l = w.people.get("Thorn~Mara")
	check(l!=null,"once more")
	if l==null:
		return
	w.join("Thorn",24,"account of Thorn")
	l.dream.left = .2
	steps(int(Lucid.DATA.over*60)-30,fight)
	check(w.people.has("Thorn~Mara"),"a long one for a while")
	steps(60,fight)
	check(not w.people.has("Thorn~Mara"),"and no longer")
	s.health = 0
	s.alert = false
	# Somebody who lies there isn't left by whoever is raising them.
	steps(10)
	w.leave("Thorn")
	w.lucids.call_for(mara,"Thorn","account of Thorn")
	l = w.people["Thorn~Mara"]
	w.join("Thorn",25,"account of Thorn")
	l.dream.left = .2
	steps(60,func(): mara.fight.player.health = 0)
	check(w.people.has("Thorn~Mara"),"nor is Mara left where she lies")
	hale(mara)
	steps(20)
	check(not w.people.has("Thorn~Mara"),"but once she stands")

# Nobody is in one place with their own lucid, nor two lucids of one friend.
func company():
	var never: float = Lucid.DATA.both
	var both := two(60,60)
	var mara = both[0]
	var there: Vector2 = mara.fight.motion.point
	w.notices.clear()
	# Where they signed out, and Mara is still about.
	check(w.join("Thorn",20,"account of Thorn")=="" and not w.people.has("Thorn~Mara") and heard("Mara")==[said("near")],"near Mara they wake up, and the dream lets go at once: "+str(heard("Mara")))
	check(w.lucids.told("Mara").is_empty() and "Mara" in w.lucids.stirred,"which her client hears")
	# They meet later on: not for one tick are both to be seen by anybody.
	var far := Vector2.INF
	for i in 32:
		var way := Vector2.from_angle(i*TAU/32)
		mara.fight.motion.ensure_at(there+way*(never+40))
		if range(0,int(never)+41).all(func(k): return mara.fight.motion.clear_spot(there+way*k)):
			far = there+way*(never+40)
			break
	check(far.is_finite(),"there is a straight way")
	var again := func():
		if w.people.has("Thorn"):
			w.leave("Thorn")
		mara.fight.motion.point = there
		w.lucids.call_for(mara,"Thorn","account of Thorn")
		mara.fight.motion.point = far
		w.lucids.appear(w.people["Thorn~Mara"],mara)
		w.notices.clear()
	again.call()
	w.join("Thorn",21,"account of Thorn")
	check(w.people.has("Thorn~Mara"),"far off they are both there")
	var closest := INF
	for i in 1500:
		if not w.people.has("Thorn~Mara"):
			break
		# As fast as anybody runs, whatever stands in the way.
		var tm = w.people.Thorn.fight.motion
		tm.point = tm.point.move_toward(mara.fight.motion.point,tm.max_speed*DT)
		w.step()
		if w.people.has("Thorn~Mara"):
			closest = minf(closest,apart(w.people["Thorn~Mara"],w.people.Thorn))
	check(not w.people.has("Thorn~Mara") and closest>=never and heard("Mara")==[said("stirs"),said("near")],"Thorn comes, and they are gone in time: never nearer than %.1f m" % closest)
	# Simply there from one tick to the next, as from a font.
	again.call()
	w.join("Thorn",22,"account of Thorn")
	w.people.Thorn.fight.motion.point = mara.fight.motion.point+Vector2(3,0)
	w.step()
	check(not w.people.has("Thorn~Mara"),"nor when they are suddenly there")
	# Another traveller of the same account.
	again.call()
	var rue = come("Rue","Fighter",Balance.spread("Fighter","even",60))
	w.leave("Rue")
	w.people.erase("Rue")
	rue.book.owner = "account of Thorn"
	rue.book.save()
	w.notices.clear()
	check(w.join("Rue",23,"account of Thorn")=="" and w.people["Thorn~Mara"].dream.up==["Rue"] and heard("Mara")==[said("stirs")],"nobody plays one and dreams as another for long")
	check(heard("Rue").is_empty(),"and it isn't Rue who dreamt")
	w.leave("Rue")
	check(w.people["Thorn~Mara"].dream.up.is_empty(),"until they have left")
	w.join("Rue",24,"account of Thorn")
	w.people.Rue.fight.motion.point = mara.fight.motion.point+Vector2(3,0)
	w.notices.clear()
	w.step()
	check(not w.people.has("Thorn~Mara") and heard("Mara")==[said("woke")],"nor near them")
	w.leave("Rue")
	# Somebody else's lucid is nobody's business.
	again.call()
	come("Pell","Healer",Balance.spread("Healer","even",60),mara.fight.motion.point-field+Vector2(3,0))
	steps(5)
	check(w.people.has("Thorn~Mara"),"whoever else comes by changes nothing")

# Twenty people dream of one friend, side by side, and hunt all day long.
func many():
	var kind: Dictionary = Encounter.FORMS.holt_hound
	var learns := func(crowd: int,ranks: int) -> Dictionary:
		w = fresh()
		come("Thorn","Healer",Balance.spread("Healer","even",ranks),Vector2(1.5,0))
		away("Thorn")
		var before: int = JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Thorn"))).practice
		var all := []
		for i in crowd:
			var who := "Friend"+String.chr(97+i)
			var g = come(who,"Fighter",Balance.spread("Fighter","even",ranks),Vector2(i%5,-2-i/5))
			know(who,"Thorn")
			check(w.lucids.call_for(g,"Thorn","account of Thorn")==Lucid.line("comes","Thorn"),"%s brings Thorn" % who)
			all.append(who)
		steps(5)
		check(w.lucids.out.size()==crowd,"all %d of them are there, side by side" % crowd)
		# Whatever teaches Thorn most.
		var best: Dictionary = kind
		for id in Encounter.FORMS:
			if w.people["Thorn~Frienda"].dream.real.share_of(Encounter.FORMS[id])>w.people["Thorn~Frienda"].dream.real.share_of(best):
				best = Encounter.FORMS[id]
		var kept := 0
		for hunt in 400:
			for who in all:
				kept += w.sharing.divert(who,best,150)
		var note: Dictionary = w.lucids.asleep.Thorn
		check(kept+note.gain==400*crowd*150,"nothing comes from nowhere")
		var real = w.people["Thorn~Frienda"].dream.real
		check(note.gain>0 and note.gain<=Lucid.allowance(real) and note.gain<=Lucid.DATA.day_most,"%d dream of a Thorn of %d ranks, who learns %d of %d in a day" % [crowd,ranks,note.gain,Lucid.allowance(real)])
		print("  %2d dream of somebody of %4d ranks: %d learned in a day, and the next lesson takes %d" % [crowd,ranks,note.gain,real.next_lesson()])
		return {"gain":note.gain,"note":note,"before":before}
	var one: Dictionary = learns.call(1,60)
	var twenty: Dictionary = learns.call(20,60)
	check(absi(one.gain-twenty.gain)<=40,"twenty teach no more than one: %d and %d" % [one.gain,twenty.gain])
	# Neither signing in and out again, nor somebody new, begins another day.
	check(w.join("Thorn",60,"account of Thorn")=="" and w.people.Thorn.book.practice==twenty.before+twenty.gain,"all of it is theirs once")
	check(w.lucids.out.is_empty(),"and all of them are gone at once")
	check(heard("Thorn")[0].begins_with(w.Sharing.MARK+Lucid.line("crowd").get_slice("{",0).left(40)) and heard("Thorn")[1]==said("learned"),"they remember many: "+str(heard("Thorn")))
	w.leave("Thorn")
	var g = come("Una","Fighter",Balance.spread("Fighter","even",60),Vector2(0,3))
	know("Una","Thorn")
	w.lucids.call_for(g,"Thorn","account of Thorn")
	for hunt in 100:
		w.sharing.divert("Una",kind,150)
	check(twenty.note.gain<=40,"no second helping on the same day: %d" % twenty.note.gain)
	# A veteran's lessons take ever more, and a day asleep doesn't.
	var old: Dictionary = learns.call(20,1000)
	check(old.gain==Lucid.DATA.day_most,"nor does it grow with somebody's years")

func milestones():
	var both := two(60,60)
	var mara = both[0]
	check(Lucid.DATA.most==1 and Lucid.places(mara.book)==1,"one for now")
	var ivy = come("Ivy","Fighter",Balance.spread("Fighter","even",60),Vector2(0,2))
	for m in Lucid.DATA.milestones:
		var s = beast(m.falls,Vector2(4,0))
		w.draw.keepers = [s]
		s.alert = true
		w.draw.note("Mara",s.point)
		w.draw.note("Thorn~Mara",s.point)
		w.award(s,mara)
		check(Lucid.DEED+m.falls not in mara.book.visits,"alone with a lucid %s is no milestone" % m.falls)
		s.alert = true
		var there := [mara,ivy]
		if m.people>2:
			w.draw.note("Mara",s.point)
			w.draw.note("Ivy",s.point)
			w.award(s,mara)
			check(Lucid.DEED+m.falls not in mara.book.visits,"nor for too few")
			if not w.people.has("Oak"):
				come("Oak","Healer",Balance.spread("Healer","even",60),Vector2(0,-2))
			there.append(w.people.Oak)
			s.alert = true
		for g in there:
			w.draw.note(g.who,s.point)
		w.award(s,ivy)
		check(there.all(func(g): return Lucid.DEED+m.falls in g.book.visits),"with real friends %s is, for each of them" % m.falls)
	check(Lucid.places(mara.book)==1,"and while there may be only one, one it stays")
	var most: int = Lucid.DATA.most
	Lucid.DATA.most = 3
	check(Lucid.places(mara.book)==1+Lucid.DATA.milestones.size() and Lucid.places(ivy.book)==Lucid.places(mara.book),"once there may be more, each milestone counts")
	come("Pell","Healer",Balance.spread("Healer","even",60),Vector2(3,0))
	know("Mara","Pell")
	away("Pell")
	check(w.lucids.call_for(mara,"Pell","account of Pell")==Lucid.line("comes","Pell") and w.lucids.with("Mara").size()==2,"and a second friend comes")
	steps(120)
	Lucid.DATA.most = most
	# It is in her save, as everything she has done.
	w.checkpoint(mara)
	var saved = JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Mara")))
	check(saved.visits.has(Lucid.DEED+Lucid.DATA.milestones[0].falls),"and it is kept")

# ------------------------------------------------------------ over a restart

func kept():
	check(preload("res://server/vault.gd").backed_up("lucid.json"),"and it is in every backup")
	two(60,60)
	w.sharing.divert("Mara",Encounter.FORMS.holt_hound,200)
	var words := JSON.stringify(w.lucids.record())
	var again = fresh()
	again.lucids.restore(JSON.parse_string(words))
	check(again.lucids.acquainted("Mara","Thorn") and again.lucids.asleep.Thorn.gain==w.lucids.asleep.Thorn.gain and again.lucids.asleep.Thorn.gain>0,"what they know and dreamt outlasts the server")
	again.lucids.restore({"met":{"A B":"x","C D":-4,"E F":INF},"asleep":{"Oak":{"gain":-5},"Pell":7,"Ivy":{"gain":3,"day":1,"today":1,"with":4,"beast":""}}})
	check(not again.lucids.met.has("A B") and not again.lucids.met.has("C D") and not again.lucids.asleep.has("Oak") and not again.lucids.asleep.has("Pell") and not again.lucids.asleep.has("Ivy"),"nothing spoilt is believed")
	again.lucids.restore({"asleep":{"Una":{"gain":3,"day":1,"today":1,"with":"Mara","beast":"holt hound"}}})
	check(again.lucids.asleep.Una.gain==3,"what was written before 0.104 is still theirs")
	again.lucids.restore(null)
	again.lucids.restore([])
	again.lucids.date = 105
	again.lucids.asleep["Rue"] = {"gain":0,"day":100,"today":9,"with":""}
	check(not again.lucids.record().asleep.has("Rue"),"what is over is forgotten")
	again.lucids.forget("Thorn")
	check(not again.lucids.asleep.has("Thorn") and not again.lucids.acquainted("Mara","Thorn"),"and somebody new with an old name begins with nothing")
