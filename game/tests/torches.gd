# A torch burns down (0.93, torch.gd): how long it lasts, what it gives meanwhile, the
# next one lit from the last, what is kept, what others are told, who gives one to
# whoever has none, what minds the light, and the key that hurries it.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/torches.gd [-- part ...]
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Torch = preload("res://torch.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Archive = preload("res://archive.gd")
const Services = preload("res://services.gd")
const Residents = preload("res://residents.gd")
const Encounter = preload("res://encounter.gd")
const Picture = preload("res://picture.gd")
const Album = preload("res://album.gd")
const Protocol = preload("res://protocol.gd")
const Clock = preload("res://clock.gd")
const Shun = preload("res://shun.gd")
const DT := 1.0/60
const NIGHT := {"hour":23.0}

var failures := 0
var checks := 0
var motion := Motion.new()

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run_all.call_deferred()

func run_all():
	motion.index_map()
	var parts := OS.get_cmdline_user_args()
	for part in ["curve","burning","afresh","records","older","spoilt","seen","belt","kindness","creatures","hurried","solo"]:
		if parts.is_empty() or part in parts:
			await call(part)
	print("Torches: %d checks, failures %d" % [checks,failures])
	quit(1 if failures else 0)

func book_of() -> Wardrobe:
	var b := Wardrobe.new()
	b.bind(Encounter.new(motion))
	return b

func world_of(names: Array,at:=Vector2.INF) -> World:
	var w := World.new(motion,"user://torches%d/" % checks)
	w.clock.running = false
	w.clock.hour = 23.0
	w.clock.moon = 0.0
	w.weather.fall = 0.0
	for i in names.size():
		w.join(names[i],i+2)
		w.people[names[i]].fight.motion.point = (motion.START if at==Vector2.INF else at)+Vector2(2*i,0)
	return w

# A second of the world for one torch, so often, without all the rest of it.
func pass_by(w,g,seconds: int) -> Array:
	var said := []
	for i in seconds:
		var before: int = g.fight.events.size()
		g.fight.events.clear()
		w.burned_down(g)
		said.append_array(g.fight.events)
	return said

func curve():
	check(Torch.gives(0)==1.0 and Torch.gives(Torch.BURNS*.55)==1.0,"full light for a bit more than half of it")
	var last := 1.0
	var steps := 0
	for s in int(Torch.BURNS):
		var g := Torch.gives(s)
		check(g<=last and last-g<.051,"it only ever sinks, and a little at a time (%d s, %.3f to %.3f)" % [s,last,g])
		steps += int(g!=last)
		check(Torch.guttering(g)==(s>=Torch.BURNS-Torch.GUTTERS),"who sees it sees it gutter in the last two minutes (%d s)" % s)
		check(is_equal_approx(Protocol.torch_byte(g)/Torch.STEPS,g),"and everybody is told exactly that")
		last = g
	check(steps<40,"it is told of seldom (%d times in all)" % steps)
	check(Torch.gives(Torch.BURNS-Torch.GUTTERS-1)<.5,"by then it reaches less than half as far")
	# The dark part of a night, by the clock everybody goes by.
	var dark := 0.0
	for i in 24000:
		dark += Clock.DAY/24000.0 if Clock.deep(i*.001)>.5 else 0.0
	check(Torch.BURNS>=dark and Torch.BURNS<dark*1.25,"it lasts about a night (%.0f min, and the night %.0f)" % [Torch.BURNS/60,dark/60])

func burning():
	var w := world_of(["Ada","Bo"])
	var a = w.people.Ada
	check(a.book.torches()==3 and a.book.holding("torch")=="","a new traveller has three")
	pass_by(w,a,600)
	check(a.book.burned==0,"at the belt it doesn't burn")
	w.action(a,1,"wear","torch","left")
	for i in 180:
		w.step()
	check(absf(a.book.burned-3)<=1,"in the hand it does, by itself (%.1f of 3 s)" % a.book.burned)
	w.action(a,2,"wear","torch","off")
	var held: float = a.book.burned
	pass_by(w,a,60)
	check(a.book.burned==held and a.book.torches()==3,"and not when it is put by")
	w.action(a,3,"wear","torch","left")
	var said := pass_by(w,a,int(Torch.BURNS-held-Torch.GUTTERS)-1)
	check(said.is_empty(),"nothing is said for a long time %s" % [said])
	said = pass_by(w,a,100)
	check(said==[Torch.GUTTERING],"then once that it gutters %s" % [said])
	a.peer = 0
	pass_by(w,a,500)
	check(a.book.holding("torch")=="Left","it doesn't burn while they are away")
	a.peer = 2
	said = pass_by(w,a,30)
	check(said==[Torch.OUT_MORE] and a.book.holding("torch")=="" and a.book.torches()==2,"then it is out, and there are two more %s" % [said])
	check(a.book.burned==0,"and those are fresh")
	for n in [1,0]:
		a.book.hold("torch","Right")
		said = pass_by(w,a,int(Torch.BURNS)+1)
		check(said==[Torch.GUTTERING,Torch.OUT_MORE if n else Torch.OUT],"the line for %d left %s" % [n,said])
	check(a.book.torches()==0 and not a.book.bag.has("torch"),"the last one leaves none")
	w.action(a,9,"wear","torch","left")
	check(a.book.holding("torch")=="","and none can be lit")
	# Rain puts it out and leaves what there is of it.
	var b = w.people.Bo
	b.book.hold("torch","Left")
	b.book.burned = 1000.0
	b.book.hold("torch","")
	check(b.book.burned==1000.0 and b.book.torches()==3,"put out by rain or water it is as far burned as before")
	b.book.hold("torch","Left")
	check(b.book.burned==1000.0,"and that is the one they light again")

# The next one from the last of this one.
func afresh():
	var w := world_of(["Ada","Bo"])
	var a = w.people.Ada
	w.action(a,1,"wear","torch","next")
	check(a.book.holding("torch")=="" and a.book.torches()==3,"nothing is lit from nothing")
	a.book.hold("torch","Right")
	w.action(a,2,"wear","torch","next")
	check(a.book.torches()==3 and a.book.burned==0,"nor from a fresh one, whatever a client says")
	a.book.burned = Torch.BURNS*.8
	w.weather.fall = 1.0
	w.action(a,3,"wear","torch","next")
	check(a.book.holding("torch")=="Right" and a.book.burned==0 and a.book.torches()==2,"low, the next is lit from it, in the same hand, and in the rain too")
	w.weather.fall = 0.0
	a.book.burned = Torch.BURNS-10
	var dark := [0]
	w.action(a,4,"wear","torch","next")
	for i in 60*12:
		w.step()
		dark[0] += int(a.book.torch_gives()==0)
	check(dark[0]==0 and a.book.torches()==1,"with no dark moment between (%d)" % dark[0])
	a.book.burned = Torch.BURNS-10
	w.action(a,5,"wear","torch","next")
	check(a.book.torches()==1 and a.book.burned>0,"with no other there is no next")
	for junk in ["Next","both","","99","burned"]:
		w.action(a,6,"wear","torch",junk)
	check(a.book.torches()==1 and a.book.burned>=Torch.BURNS-10,"and no other word does anything")

func records():
	var w := world_of(["Ada"])
	var a = w.people.Ada
	a.book.hold("torch","Left")
	a.dirty = false
	pass_by(w,a,Torch.KEEPS_COUNT)
	check(a.dirty,"it is saved every quarter of a minute")
	pass_by(w,a,900-Torch.KEEPS_COUNT)
	check(a.book.save(),"saved")
	# As after a crash: only the file is left.
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a.book.file))
	check(data.version==float(Archive.NEWEST) and data.burned==900.0 and data.bag.torch==2.0 and data.worn.Left=="torch","the file says so")
	check(Archive.new().valid(data,Wardrobe.ITEMS,Wardrobe.LESSONS),"and is a good one")
	var again := book_of()
	check(again.restore(a.book.file),"opens again")
	check(again.burned==900.0 and again.torches()==3 and again.holding("torch")=="Left","as far burned as it was, and no more of them")
	var from: String = a.book.file
	w.leave("Ada")
	for i in 500:
		w.step()
	check(w.join("Ada",5)=="" and w.people.Ada.book.burned==900.0,"signing out and in changes nothing (%s, %.0f)" % [from,w.people.Ada.book.burned])
	# The last few seconds of it as well.
	pass_by(w,w.people.Ada,7)
	w.people.Ada.dirty = false
	w.people.Ada.book.burned += 2.0
	var had: float = w.people.Ada.book.burned
	w.leave("Ada")
	check(JSON.parse_string(FileAccess.get_file_as_string(from)).burned==had,"to the second")
	var fresh := book_of()
	check(not fresh.record().has("burned"),"a fresh one takes no room in a save")

# Whoever has one already gets a fresh one and two more, once.
func older():
	var made := book_of()
	made.file = "user://older.json"
	made.save()
	for lit in [false,true]:
		var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://older.json"))
		old.version = 30.0
		old.bag = {} if lit else {"torch":1.0}
		old.worn.Left = "torch" if lit else ""
		check(Archive.new().valid(old,Wardrobe.ITEMS,Wardrobe.LESSONS),"a save of before still opens")
		var bad: Dictionary = old.duplicate(true)
		bad.bag = {"torch":3.0}
		check(not Archive.new().valid(bad,Wardrobe.ITEMS,Wardrobe.LESSONS),"one of before with three of them was never written")
		var b := book_of()
		b.restore_record(old)
		check(b.torches()==3 and b.burned==0 and (b.holding("torch")=="Left")==lit,"three of them, and the lit one stays lit (%d)" % b.torches())
		b.file = "user://older2.json"
		b.save()
		var c := book_of()
		c.restore("user://older2.json")
		check(c.torches()==3,"and only once (%d)" % c.torches())

func spoilt():
	for bad in ["soon",-5.0,1e9,NAN,INF,null,[],{},true]:
		var b := book_of()
		b.hold("torch","Left")
		var d: Dictionary = JSON.parse_string(JSON.stringify(b.as_they_stand()))
		d["burned"] = bad
		check(Archive.new().valid(d,Wardrobe.ITEMS,Wardrobe.LESSONS),"%s never loses anybody their traveller" % [bad])
		b.restore_record(d)
		check(b.burned>=0 and b.burned<Torch.BURNS,"and is read as something sensible (%s)" % b.burned)

# Two beside each other see the same torch, and nobody learns more than there is to see.
func seen():
	var w := world_of(["Ada","Bo"])
	var a = w.people.Ada
	var b = w.people.Bo
	a.book.hold("torch","Left")
	b.book.hold("torch","Right")
	b.book.stone = false
	var places := {}
	for i in w.habitat.actors.size():
		places[w.habitat.actors[i].id] = i
	var albums := {"Ada":Album.new(),"Bo":Album.new()}
	for burned in [0.0,Torch.BURNS*.4,Torch.BURNS*.7,Torch.BURNS*.9,Torch.BURNS-100.0,Torch.BURNS-5.0]:
		a.book.burned = burned
		var rows := {}
		for i in 90:
			w.step()
			if w.tick%Picture.ROUND:
				continue
			var board = Picture.board(w)
			for who in albums:
				var g = w.people[who]
				var told: Array = w.picture(g,board)
				for part in w.introductions(g):
					albums[who].learn(part)
				for part in told:
					var frame: Array = albums[who].take(part,places,who)
					if frame:
						rows[who] = frame[1]
		var gives: float = a.book.torch_gives()
		check(rows.Ada.Ada[44]==rows.Bo.Ada[44] and is_equal_approx(rows.Bo.Ada[44],gives),"both see Ada's give %.3f (%s, %s)" % [gives,rows.Ada.Ada[44],rows.Bo.Ada[44]])
		check(rows.Ada.Bo[44]==1.0 and rows.Bo.Bo[44]==1.0,"and Bo's burn as before")
		var long := StreamPeerBuffer.new()
		Protocol.put_row(long,w.row_of("Ada"),w.habitat.actors)
		check(Picture.own_row(w,a)==long.data_array,"one's own row is the same written either way")
		long.seek(0)
		check(is_equal_approx(Protocol.get_row(long,places)[44],gives),"and read back")
		var view := JSON.stringify(a.book.view())
		check(a.book.view().torch==Torch.WORDS[Torch.stage(a.book.burned)] and not view.contains('"burned"') and (burned<100 or not view.contains(str(int(burned)))),"their own client is told how it looks, and not how long it has")
	# Two that both give all they can are told alike, however far burned.
	a.book.burned = 0.0
	var one := Picture.look_of(a)
	a.book.burned = Torch.BURNS*.5
	check(Picture.look_of(a)==one,"nobody can tell a fresh one from one that is half burned and as bright")
	var other := Wardrobe.new()
	a.book.burned = Torch.BURNS-30
	other.restore_view(a.book.view())
	check(other.torch_stage()==Torch.STUB and other.torches()==3,"a client knows when to light the next")
	a.book.hold("torch","")
	check(Picture.look_of(a).size()==one.size()-1 and w.row_of("Ada")[44]==0.0,"and with none in hand nothing is said of it")

func belt():
	var b := book_of()
	b.glints = 20
	check(Wardrobe.STOCK.factor.torch==1,"Nib sells them for a glint")
	for i in 3:
		check(b.trade("factor","torch"),"a fourth, a fifth and a sixth")
	b.hold("torch","Left")
	check(not b.trade("factor","torch") and b.glints==17 and b.torches()==Torch.AT_BELT,"six is all a belt will hold, the lit one too")
	check(Services.reply(b,"factor","torch",true,{}).message.begins_with("Six"),"and he says so")
	b.glints = 0
	Torch.use_up(b)
	check(Services.reply(b,"factor","torch",true,{}).message.contains("short"),"nor for nothing")
	b.glints = 1
	check(not Services.reply(b,"factor","torch",true,{}).message.contains("Try it on") and b.glints==0,"he sells one")
	check(b.used()==0,"they take no room in the satchel")
	b.fight.log_event("")
	check(b.gather(["torch","torch"]).left.size()==2,"and nobody picks up more than that")

# After dark, in every place where people live, somebody gives one to whoever has none.
func kindness():
	var givers: Dictionary = preload("res://content.gd").data("items").torches
	var lives := {"Pebblewick":Vector2(1440,3936),"the halfway fire":Vector2(3768,3885),"Chum's Toll":Vector2(4648,3850),"Fort Rostock":Vector2(5514,4174),
		"Saint Jonn's Bridge":Vector2(3090,5176),"Cedarhearth":Vector2(3860,6712),"the logging camp":Vector2(4640,6166),"Tamarak":Vector2(4412,1776),"Smuggler's Rest":Vector2(914,2038)}
	for town in lives:
		check(givers.keys().any(func(id): return Residents.PEOPLE[id].home.distance_to(lives[town])<90),"somebody does in %s" % town)
	for id in givers:
		check(not Residents.PEOPLE[id].apart,"%s can be spoken to" % id)
		var b := book_of()
		b.fight.log_event("")
		var hello: Dictionary = Services.greet(b,id,NIGHT)
		check(b.torches()==3 and hello.message!=givers[id],"%s keeps them for whoever has none" % id)
		b.bag.erase("torch")
		Services.greet(b,id,{"hour":13.0})
		check(b.torches()==0,"nor by day")
		hello = Services.greet(b,id,NIGHT)
		check(b.torches()==1 and hello.message==givers[id] and b.burned==0,"%s gives one: %s" % [id,hello.message])
		check(b.fight.events.back().ends_with("hands you a torch. F lights it."),"and the log says so")
		Services.greet(b,id,NIGHT)
		check(b.torches()==1,"one, and not one each time")
		b.hold("torch","Left")
		Services.greet(b,id,NIGHT)
		check(b.torches()==1,"nor to whoever has theirs lit")
	# Asked over the network, where only the server's word counts.
	var w := world_of(["Ada"])
	var a = w.people.Ada
	a.book.bag.erase("torch")
	a.fight.motion.point = Residents.PEOPLE.host.place+Vector2(1,0)
	w.action(a,1,"meet","host","")
	check(a.book.torches()==1,"in shared play as well")

# They mind the light that is really there.
func creatures():
	var all: Array = motion.map.dens
	motion.map.dens = all.filter(func(d): return d.creature=="grafted").slice(0,1)
	var den: Vector2 = motion.map.dens[0].at
	var was := INF
	for burned in [0.0,Torch.BURNS*.55,Torch.BURNS*.75,Torch.BURNS*.93,Torch.BURNS-60.0]:
		seed(4)
		var w := world_of(["Ada"],motion.resume(den+Vector2(0,-14)))
		w.habitat.rng.seed = 4
		w.habitat.spawn_rng.seed = 4
		w.habitat.roster.secret = 4
		w.habitat.populate()
		var g = w.people.Ada
		g.fight.player.vitality = 1e6
		g.fight.player.health = 1e6
		g.book.hold("torch","Left")
		var near := []
		for t in 60*50:
			g.book.burned = burned
			w.step()
			if t>60*15:
				for s in w.habitat.actors:
					if not s.decoy and not s.unseen and s.health>0 and s.mood==Shun.GATHER and s.since>3.0:
						near.append(s.point.distance_to(g.fight.motion.point))
		near.sort()
		var stands: float = near[near.size()/2] if near else INF
		var fire: Array = w.habitat.roster.sight.fires[0]
		var gives := Torch.gives(burned)
		check(is_equal_approx(fire[1],Shun.TORCH*gives),"the light keeps them off as far as it reaches (%.2f)" % fire[1])
		check(gives<1.0 or fire[1]==Shun.TORCH and fire[3]==1.0,"a fresh one exactly as before")
		print("gives %.3f · keeps them off at %.1f m · they stand at %.1f m · called from %.0f m" % [gives,fire[1],stands,maxf(Encounter.KINDS.grafted.forms[0].watch_radius,Encounter.KINDS.grafted.forms[0].torch_radius*gives)])
		check(gives==1.0 and (was==INF or absf(stands-was)<.6) or gives<1.0 and stands<was-.2,"and as it burns down they stand nearer (%.1f, before %.1f)" % [stands,was])
		was = stands
	motion.map.dens = all

# The key that hurries it leaves nothing behind.
func hurried():
	for held in [0.0,700.0]:
		var b := book_of()
		b.file = "user://hurried.json"
		b.burned = held
		b.hold("torch","Left")
		b.save()
		var before: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(b.file))
		Torch.hurry(b,true)
		var seconds := 0
		while b.holding("torch") and seconds<200:
			seconds += 1
			Torch.burn(b,Torch.haste(b))
		check(seconds<90 and b.torches()==2,"a night in about a minute (%d s)" % seconds)
		b.hold("torch","Left")
		b.burned = Torch.BURNS-5
		Torch.next(b)
		check(b.torches()==1,"the next one too")
		b.save()
		var amid: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(b.file))
		check(amid.bag.get("torch",0)+float("torch" in amid.worn.values())==3 and amid.get("burned",0.0)==held and Archive.new().valid(amid,Wardrobe.ITEMS,Wardrobe.LESSONS),"quit in the middle of it and all three are there (%s)" % amid.bag)
		Torch.hurry(b,false)
		b.save()
		var after: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(b.file))
		check(b.torches()==3 and b.burned==held and Torch.haste(b)==1.0 and before.get("burned")==after.get("burned") and before.bag==after.bag and before.worn==after.worn,"and stopped it is as if it had never been")

# The game itself, with its keys, its light and its smoke.
func solo():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	scene.clock.running = false
	scene.clock.hour = 23.0
	scene.clock.moon = 0.0
	scene.weather.fall = 0.0
	scene.book.file = ""
	var press := func(key: int,shift:=false):
		var event := InputEventKey.new()
		event.keycode = key
		event.shift_pressed = shift
		event.pressed = true
		scene._unhandled_input(event)
	var settle := func(seconds: float):
		for i in int(seconds*30):
			scene.lamps.advance(23.0,scene.hero.position,1.0/30)
			if scene.hero.torch and scene.hero.torch.is_processing():
				scene.hero.torch._process(1.0/30)
			scene.hero.pose(Vector2.ZERO,1.0/30,scene.fight.player)
	var second := func(): 
		scene.fight.events.clear()
		scene.weathered()
	var mine := func(): return scene.lamps.slots.filter(func(s): return s.place!=null and s.place.get("own",false))[0].lamp
	press.call(KEY_F)
	settle.call(2.0)
	check(scene.book.holding("torch")=="Left" and scene.hero.torch.gives==1.0,"solo: F lights it")
	check(is_equal_approx(mine.call().omni_range,12.5) and mine.call().light_color.is_equal_approx(scene.lamps.FLAME) or Engine.get_main_loop()==null,"solo: a fresh one as before (%.2f m)" % mine.call().omni_range)
	check(scene.lamps.mine()==1.0 and not scene.hero.torch.is_processing(),"solo: which costs nothing")
	second.call()
	check(scene.book.burned==1.0,"solo: a second is a second")
	scene.book.burned = Torch.BURNS*.88
	second.call()
	settle.call(60.0)
	var reach: float = mine.call().omni_range
	check(reach<12.5*.6 and reach>12.5*.4 and mine.call().light_color.g<scene.lamps.FLAME.g,"solo: low, it reaches less far, and is redder (%.1f m)" % reach)
	check(scene.lamps.mine()<.6,"solo: and the eye begins to help again")
	press.call(KEY_F)
	check(scene.book.holding("torch")=="" and scene.book.torches()==3,"solo: F puts by one that is only low")
	press.call(KEY_F)
	scene.book.burned = Torch.BURNS-Torch.GUTTERS-.5
	second.call()
	check(scene.fight.events.has(Torch.GUTTERING),"solo: it gutters")
	var dips := []
	for i in 300:
		settle.call(1.0/30)
		dips.append(scene.hero.torch.flick)
	check(dips.min()<.6 and dips.max()>.95,"solo: and flickers (%.2f to %.2f)" % [dips.min(),dips.max()])
	press.call(KEY_F)
	check(scene.book.holding("torch")=="Left" and scene.book.torches()==2 and scene.book.burned==0,"solo: F lights the next from it")
	# The small torch on the bar, for one hand only, does the same.
	scene.book.burned = Torch.BURNS-20
	preload("res://abilities.gd").use(scene,"torch:Left")
	check(scene.book.holding("torch")=="Left" and scene.book.torches()==1 and scene.book.burned==0,"solo: so does the bar")
	scene.book.bag["torch"] = 1
	settle.call(2.0)
	check(is_equal_approx(scene.hero.torch.gives,1.0) and scene.hero.torch.flick==1.0,"solo: at once")
	scene.book.burned = Torch.BURNS-.5
	scene.hero.show_torch("Left",Torch.gives(scene.book.burned))
	second.call()
	check(scene.fight.events.has(Torch.OUT_MORE) and scene.hero.torch==null,"solo: it goes out")
	check(root.find_children("Smoke*","MeshInstance3D",true,false).size()==1,"solo: with a thread of smoke")
	press.call(KEY_F)
	press.call(KEY_F)
	check(root.find_children("Smoke*","MeshInstance3D",true,false).size()==1,"solo: which one put by never leaves")
	# The key that hurries it, and the game after it.
	var before := [scene.book.torches(),scene.book.burned]
	press.call(KEY_L,true)
	press.call(KEY_F)
	for i in 90:
		second.call()
	check(scene.book.torches()<before[0],"solo: Shift+L burns a night in a minute")
	press.call(KEY_F)
	press.call(KEY_L,true)
	check([scene.book.torches(),scene.book.burned]==before and scene.book.hurried.is_empty(),"solo: and again, it was never so (%d, %.0f)" % [scene.book.torches(),scene.book.burned])
	second.call()
	check(scene.book.burned-before[1]<=1.0,"solo: a second is a second again")
	var smoke := root.find_children("Smoke*","MeshInstance3D",true,false).size()
	scene.hero.show_torch("Left",.5)
	scene.hero.set_body("elf_f")
	check(scene.hero.torch and scene.hero.torch.told==.5,"solo: another body holds the same torch")
	check(root.find_children("Smoke*","MeshInstance3D",true,false).size()==smoke,"solo: and nothing went out")
	scene.queue_free()
	await process_frame
