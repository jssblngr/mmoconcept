# The small things people in Pebblewick are missing (0.62, needs.gd): the day's
# lot, where things lie, two travellers doing the same good turn, what a client
# may not do, midnight, old and damaged saves, and that it all fits on screen.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/needs.gd
extends SceneTree

const Needs = preload("res://needs.gd")
const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Book = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Residents = preload("res://residents.gd")
const Services = preload("res://services.gd")
const Voices = preload("res://voices.gd")
const Protocol = preload("res://protocol.gd")
const FONT := Vector2(1440,3935)
var failures := 0
var n := 0
var w: World
var digits := RegEx.create_from_string("[0-9]")
var dice := RandomNumberGenerator.new()

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	w = World.new(Motion.new(),"user://needs/")
	w.habitat.only([])
	w.join("Mara",1)
	w.join("Thorn",2)
	lots()
	places()
	good_turn()
	junk()
	midnight()
	saves()
	aloud()
	await on_screen()
	print("Need failures ",failures)
	quit(1 if failures else 0)

# ------------------------------------------------------------ the lot

func lots():
	var people: Dictionary = Needs.DATA.residents
	var seen := {}
	var things := {}
	var before := {}
	for day in range(0,400):
		Needs._day = -1
		var all := Needs.today(day).duplicate(true)
		check(all.size()==Needs.DATA.each_day,"as many as there should be on day %d" % day)
		Needs.today(day+1)
		check(Needs.today(day)==all,"day %d comes out the same again" % day)
		for id in all:
			seen[id] = seen.get(id,0)+1
			things[all[id].thing] = true
			check(before.get(id,{}).get("thing","")!=all[id].thing,"%s isn’t missing the same thing two days running" % id)
			if all[id].has("from"):
				check(people.has(all[id].from),"somebody has it")
		before = all
	check(seen.size()==people.size(),"everybody has their turn")
	for id in seen:
		check(seen[id]>120,"%s is missing something often enough (%d days in 400)" % [id,seen[id]])
	check(things.size()==people.values().reduce(func(t,p): return t+p.needs.size(),0),"every thing turns up")
	check(not people.has("hospice"),"Tovin doesn’t ask")
	# Numbers are nobody's business.
	for id in people:
		for line in people[id].slips:
			check(not digits.search(line),"no figures: "+line)
			for word in ["shrine to the sun","sun shrine","sun’s shrine","temple"]:
				check(word not in line.to_lower(),"nobody says it outright: "+line)

# ------------------------------------------------------------ where things lie

# Ground anybody can walk to from the font, on a grid half a metre wide.
func reached(m,goals: Array) -> Dictionary:
	var spots := {}
	for g in goals:
		m.ensure_at(g)
	var start := Vector2i(FONT*2)
	var open := [start]
	var seen := {start:true}
	var i := 0
	var want := {}
	for g in goals:
		want[g] = true
	while i<open.size() and want.size():
		var at: Vector2i = open[i]
		i += 1
		var p := Vector2(at)*.5
		for g in want.keys():
			if p.distance_to(g)<Needs.REACH-.6:
				spots[g] = true
				want.erase(g)
		for step in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			var next: Vector2i = at+step
			if seen.has(next) or absi(next.x-start.x)>340 or absi(next.y-start.y)>200:
				continue
			seen[next] = true
			if m.clear_spot(Vector2(next)*.5):
				open.append(next)
	return spots

func places():
	var m = w.people.Mara.fight.motion
	var goals := []
	var names := {}
	for id in Needs.DATA.residents:
		for need in Needs.DATA.residents[id].needs:
			for place in need.get("places",[]):
				var at := Vector2(place[0],place[1])
				m.ensure_at(at)
				goals.append(at)
				names[at] = need.thing+": "+place[2]
				check(not m.map.blocked(at),"it lies on open ground, %s" % names[at])
				check(at.distance_to(Residents.PEOPLE[id].home)>6,"not at their own feet, %s" % names[at])
				for other in Residents.PEOPLE:
					check(at.distance_to(Residents.PEOPLE[other].home)>1.2,"nobody stands on it, %s" % names[at])
	var found := reached(m,goals)
	for g in goals:
		check(found.has(g),"it can be walked to, %s" % names[g])

# ------------------------------------------------------------ travellers

func act(g,verb: String,id:="",key:="") -> Dictionary:
	n += 1
	return w.action(g,n,verb,id,key)

func stand(g,at: Vector2):
	g.fight.motion.ensure_at(at)
	g.fight.motion.point = at
	g.fight.motion.storey = 0

func meet(g,id: String) -> Dictionary:
	act(g,"bye")
	var place: Vector2 = Residents.PEOPLE[id].place
	for offset in [Vector2(0,1.25),Vector2(0,-1.25),Vector2(1.25,0),Vector2(-1.25,0)]:
		stand(g,place+offset)
		if g.fight.motion.clear_spot(place+offset):
			break
	return act(g,"meet",id)

func keys(said: Dictionary) -> Array:
	return said.get("offers",[]).map(func(o): return o[0])

# A day on which somebody is missing something that lies about, and one on
# which somebody else has it.
func day_with(kind: String) -> Array:
	for day in range(floori(w.clock.day)+1,floori(w.clock.day)+400):
		var all := Needs.today(day)
		for id in all:
			if all[id].has(kind):
				return [day,id,all[id]]
	return []

func dawn(day: int):
	w.clock.day = day+.3
	w.clock.hour = 7.2
	for g in w.people.values():
		w.turned_over(g)

func good_turn():
	var a = w.people.Mara
	var b = w.people.Thorn
	for g in [a,b]:
		g.book.visits.append_array(Needs.DATA.residents.keys())
	var got := day_with("places")
	dawn(got[0])
	var id: String = got[1]
	var need: Dictionary = got[2]
	var at := Needs.at(need)
	# Something on their mind, once, and then other things.
	var hello := meet(a,id)
	check(need.mutters.any(func(m): return m in hello.message),"%s has it on their mind: %s" % [id,hello.message])
	check(not need.mutters.any(func(m): return m in meet(a,id).message),"and only the first time")
	check(Needs.ASK in keys(hello) and Needs.GIVE not in keys(hello),"you may ask, with nothing to give")
	var told := act(a,"answer",id,Needs.ASK)
	check(need.tell in told.message and need.place[2] in told.message,"they say what and where")
	# You needn’t have asked. Find it, but not from anywhere.
	stand(b,at+Vector2(Needs.REACH+.5,0))
	act(b,"find")
	check(b.book.errands.held.is_empty(),"not from further off")
	for g in [a,b]:
		var wealth := [g.book.glints,g.book.bag.duplicate(),g.book.practice,g.book.reserve]
		stand(g,at+Vector2(.6,.4))
		check(Needs.near(g.book,got[0],g.fight.motion.point,0).get("thing","")==need.thing,"it lies here for %s" % g.who)
		act(g,"find")
		check(g.book.errands.held.has(need.thing),"%s has it" % g.who)
		check(need.found in str(g.fight.events) if "events" in g.fight else true,"and is told so")
		check(Needs.lying(g.book,got[0]).all(func(p): return p[1].thing!=need.thing),"so it lies here no longer, for them")
		act(g,"find")
		check(g.book.errands.held.size()==1,"there is only one")
		var before := meet(g,id)
		check(Needs.GIVE in keys(before),"it can be handed over")
		var thanks := act(g,"answer",id,Needs.GIVE)
		check(need.thanks.any(func(t): return t in thanks.message),"thanks: "+str(thanks.get("message")))
		check(Needs.DATA.residents[id].slips[0] in thanks.message,"and the first odd thing slips out")
		check(g.book.errands.held.is_empty() and Needs.helped(g.book,id,got[0]),"done")
		check(wealth==[g.book.glints,g.book.bag,g.book.practice,g.book.reserve],"and nothing else to show for it")
		check(Needs.GIVE not in keys(thanks),"not twice")
		check(act(g,"answer",id,Needs.ASK).message in Needs.DATA.done,"nothing more is missing")
		stand(g,at)
		act(g,"find")
		check(g.book.errands.held.is_empty(),"nor is there another to find")
	# From somebody who has it.
	got = day_with("from")
	dawn(got[0])
	id = got[1]
	need = got[2]
	var fetch: String = Needs.FETCH+id
	check(fetch not in keys(meet(a,need.from)),"nobody asks for it before they know")
	act(a,"answer",need.from,fetch)
	check(a.book.errands.held.is_empty(),"and it isn’t handed over")
	meet(a,id)
	check(need.tell in act(a,"answer",id,Needs.ASK).message,"told")
	check(fetch in keys(meet(a,need.from)),"now you can ask for it")
	check(need.handed in act(a,"answer",need.from,fetch).message and a.book.errands.held.has(need.thing),"and have it")
	check(fetch not in keys(meet(a,need.from)),"once")
	check(need.title in Needs.pocket(a.book),"the satchel says so: "+Needs.pocket(a.book))
	meet(a,id)
	check(need.thanks.any(func(t): return t in act(a,"answer",id,Needs.GIVE).message),"and hand it on")
	check(b.book.errands.held.is_empty() and not Needs.helped(b.book,id,got[0]),"which is nothing to do with anybody else")

# ------------------------------------------------------------ what a client may not do

func junk():
	var a = w.people.Mara
	var got := day_with("places")
	dawn(got[0])
	var id: String = got[1]
	var need: Dictionary = got[2]
	var before: Dictionary = a.book.errands.duplicate(true)
	meet(a,id)
	for key in [Needs.GIVE,Needs.FETCH,Needs.FETCH+id,Needs.FETCH+"nobody",Needs.FETCH+"care","fetch","give "+need.thing,Needs.FETCH+need.thing]:
		act(a,"answer",id,key)
	check(a.book.errands.held.is_empty() and a.book.errands.helped==before.helped,"nothing comes of asking for it all")
	# Up in a tower over it, dead, or giving it to the wrong person.
	stand(a,Needs.at(need))
	a.fight.motion.storey = 2
	act(a,"find")
	check(a.book.errands.held.is_empty(),"not from another floor")
	a.fight.motion.storey = 0
	var health: float = a.fight.player.health
	a.fight.player.health = 0
	act(a,"find")
	check(a.book.errands.held.is_empty(),"not when fallen")
	a.fight.player.health = health
	act(a,"find",need.thing,need.thing)
	check(a.book.errands.held.keys()==[need.thing],"words with it change nothing")
	for other in Needs.DATA.residents:
		if other!=id:
			check(Needs.GIVE not in keys(meet(a,other)),"not for %s" % other)
			act(a,"answer",other,Needs.GIVE)
	check(a.book.errands.held.size()==1,"nobody else takes it")
	stand(a,Needs.at(need))
	act(a,"answer",id,Needs.GIVE)
	check(a.book.errands.held.size()==1,"nor from afar")
	# What the client is told: which, never when, and nothing to count.
	var view: Dictionary = Protocol.read_message(Protocol.message(Protocol.S_RECORD,[a.book.view(),[],{},""]))[0]
	check(view.errands=={"held":[need.thing],"helped":[],"asked":a.book.errands.asked.keys()} and not view.has("slips"),"only what is of today: %s" % [view.errands])
	check(not digits.search(str(view.errands)),"without a figure in it")
	var client := Book.new()
	client.bind(Encounter.new())
	client.restore_view(view)
	check(Needs.lying(client,got[0])==Needs.lying(a.book,got[0]),"a client sees what the server knows")
	check(Needs.pocket(client)==Needs.pocket(a.book),"and what is in the pocket")
	meet(a,id)
	act(a,"answer",id,Needs.GIVE)
	client.restore_view(a.book.view())
	check(Needs.lying(client,got[0])==Needs.lying(a.book,got[0]) and Needs.pocket(client)=="","and what has been seen to")

# ------------------------------------------------------------ midnight

func midnight():
	var a = w.people.Mara
	var got := day_with("places")
	dawn(got[0])
	var id: String = got[1]
	stand(a,Needs.at(got[2]))
	act(a,"find")
	dawn(got[0]+1)
	check(a.book.errands.held.size()==1,"midnight takes nothing out of a pocket")
	check(Needs.GIVE in keys(meet(a,id)),"and it is still wanted")
	var again: Dictionary = a.book.errands.duplicate(true)
	act(a,"answer",id,Needs.GIVE)
	check(a.book.errands.helped.has(id) and a.book.errands.held.is_empty(),"late is not too late")
	a.book.errands = again
	dawn(got[0]+2)
	check(a.book.errands==Needs.blank(),"two days is")
	check(not Needs.helped(a.book,id,got[0]+2),"and a new day is a new day")
	# A clock put back, by an admin or a restored world, sticks nobody.
	a.book.errands.helped[id] = got[0]+90
	w.turned_over(a)
	check(a.book.errands==Needs.blank(),"nor does a day that hasn’t come")
	# Solo and online agree on the day.
	check(w.today()==floori(w.clock.day) and w.context(a).day==w.today(),"the world says which day it is")

# ------------------------------------------------------------ saves

func saves():
	var book := Book.new()
	book.bind(Encounter.new())
	check(not book.record().has("errands") and not book.record().has("slips"),"somebody who has done nothing saves nothing about it")
	book.errands = {"asked":{"quay":12},"held":{"wax":12},"helped":{"care":11}}
	book.slips = {"quay":3}
	book.file = "user://needs-save.json"
	check(book.save(),"saved")
	var again := Book.new()
	again.bind(Encounter.new())
	again.file = book.file
	again.restore_record(JSON.parse_string(FileAccess.get_file_as_string(book.file)))
	check(again.errands==book.errands and again.slips==book.slips,"and read back: %s" % [again.errands])
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(book.file))
	check(data.version==float(preload("res://archive.gd").NEWEST),"the newest archive")
	var old := data.duplicate(true)
	old.version = 16.0
	preload("res://tests/places.gd").before_neck(old)
	old.erase("errands")
	old.erase("slips")
	var from_old := Book.new()
	from_old.bind(Encounter.new())
	from_old.restore_record(old)
	check(from_old.errands==Needs.blank() and from_old.slips=={},"an older traveller has nothing in hand")
	for spoiled in [{"errands":{"held":{"nonsense":12,"wax":"x"},"asked":[],"helped":{"nobody":12}}},{"errands":{}},{"slips":{"quay":-4,"care":1e12,"nobody":2}}]:
		var d := data.duplicate(true)
		d.merge(spoiled,true)
		var hurt := Book.new()
		hurt.bind(Encounter.new())
		hurt.restore_record(d)
		Needs.pocket(hurt)
		Needs.lying(hurt,12)
		for id in Needs.DATA.residents:
			Needs.offers(hurt,id,12)
			Needs.reply(hurt,id,Needs.ASK,12,dice)
			Needs.reply(hurt,id,Needs.GIVE,12,dice)
			Needs.slip(hurt,id)
		Needs.tidy(hurt,14)
		check(hurt.errands==Needs.blank(),"a damaged pocket empties itself")

# ------------------------------------------------------------ said aloud

func aloud():
	var got := day_with("places")
	dawn(got[0])
	var id: String = got[1]
	var lines := Needs.mutters(id,got[0])
	var heard := 0
	for i in 200:
		for line in Voices.exchange(id,[],12.0,dice,lines):
			if line[1] in lines:
				heard += 1
	check(heard>60 and heard<180,"often on their lips, and not always (%d in 200)" % heard)
	var a = w.people.Mara
	check(not Needs.settled(a.book,[id,lines[0]],got[0]),"worth saying to somebody who hasn’t helped")
	stand(a,Needs.at(got[2]))
	act(a,"find")
	check(Needs.settled(a.book,[id,lines[0]],got[0]) and not Needs.settled(w.people.Thorn.book,[id,lines[0]],got[0]),"and not to somebody who has")
	check(not Needs.settled(a.book,[id,"Nice day."],got[0]),"who still hears the rest")
	# Nothing is said elsewhere as if it were always so.
	var voices := FileAccess.get_file_as_string("res://data/voices.json")
	for who in Needs.DATA.residents:
		for need in Needs.DATA.residents[who].needs:
			for line in need.mutters:
				check(line not in voices,"only said when it is true: "+line)

# ------------------------------------------------------------ on screen

func on_screen():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var talk = scene.talk
	var tight := []
	for day in range(1,60):
		Needs.today(day)
		for id in Residents.PEOPLE:
			if day>1 and not Needs.offers(scene.book,id,day).any(func(o): return o[0]!=Needs.ASK) and not Needs.today(day).has(id):
				continue
			scene.book.errands = Needs.blank()
			for other in Needs.today(day):
				scene.book.errands.asked[other] = day
			if Needs.today(day).has(id):
				scene.book.errands.held[Needs.today(day)[id].thing] = day
			talk.begin(id,scene.book,{"day":day})
			if talk.height(talk.groups())>talk.MOST:
				tight.append("%s %d" % [id,talk.height(talk.groups())-talk.MOST])
			# Every question can be got to, some of them on a further page.
			var shown := []
			for page in 5:
				talk.ask_page = page
				for group in talk.groups():
					for r in group[1]:
						shown.append(r.key)
			for topic in Residents.PEOPLE[id].topics:
				if topic not in shown:
					tight.append(id+" without "+topic)
			for o in Needs.offers(scene.book,id,day):
				if o[0] not in shown:
					tight.append(id+" without "+o[0])
	check(tight.is_empty(),"everything fits in the window %s" % [tight])
	# The longest thing anybody says about it can be read.
	var font := ThemeDB.fallback_font
	for id in Needs.DATA.residents:
		var person: Dictionary = Needs.DATA.residents[id]
		var said := []
		for need in person.needs:
			for t in need.thanks:
				for s in person.slips:
					said.append(t+" "+s)
			for place in need.get("places",[]):
				said.append(need.tell+" "+place[2])
		for words in said:
			check(font.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,talk.ROW-36,13).y<=84,"there is room to say: "+words)
	# A new traveller can still ask Sella and Varn about the two paths.
	scene.book.errands = Needs.blank()
	for pair in [["care","Healer"],["hollow","Fighter"]]:
		talk.begin(pair[0],scene.book,{"day":1})
		check(talk.groups().any(func(group): return group[1].any(func(r): return r.key==pair[1])),"%s still speaks of the %s" % pair)
	# Solo: press E beside it, and it is no longer drawn.
	talk.hide()
	scene.clock.running = true
	var day: int = scene.today()
	while not Needs.today(day).values().any(func(x): return x.has("place")):
		day += 1
	scene.clock.day = day+.5
	scene.weather.follow(scene.clock)
	var need: Dictionary = Needs.today(day).values().filter(func(x): return x.has("place"))[0]
	scene.motion.ensure_at(Needs.at(need))
	scene.motion.point = Needs.at(need)+Vector2(.5,.5)
	scene.needs_view.advance(.1)
	check(scene.needs_view.things.keys().any(func(k): return k.begins_with(need.thing)),"it is drawn")
	scene.update_actions(.1)
	check(need.title in scene.action.text,"and there is a word on how to pick it up: "+scene.action.text)
	scene.interact()
	scene.needs_view.advance(.1)
	check(scene.book.errands.held.has(need.thing) and not scene.needs_view.things.keys().any(func(k): return k.begins_with(need.thing)),"and then it is in your pocket")
	for look in Needs.Content.LOOKS:
		var made: ArrayMesh = scene.needs_view.shape(look,Color.WHITE)
		check(made.get_surface_count()==1 and made.get_aabb().size.length()>.2 and made.get_aabb().size.length()<1.2 and made.get_aabb().position.y>-.05,"%s has a shape of a fit size %s" % [look,made.get_aabb()])
	scene.queue_free()
	await process_frame
