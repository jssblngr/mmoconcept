# 0.125 the school between Pebblewick and the pier, and the bunkhouse beside it: in and out
# by the doors as the server steers it, up to every book and everybody, and a whole day of
# those who live there.
#
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/school.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Folk = preload("res://folk.gd")
const Residents = preload("res://residents.gd")
const Content = preload("res://content.gd")
const Garb = preload("res://garb.gd")
const Clock = preload("res://clock.gd")
const Settled = preload("res://settled.gd")
const SCHOOL := Vector2(1363,3949.5)
const BUNKS := Vector2(1377.5,3951)
const STANDS := {"manual":Vector2(1361.05,3952.05),"ties":Vector2(1366.2,3952.1),"doors":Vector2(1359.9,3946.85)}
const FOUR := ["pupil_ilse","pupil_osbert","pupil_hew","pupil_mina"]
const TWO := ["pupil_dot","pupil_fitch"]
const TEACHERS := ["schoolmistress","usher"]
var failures := 0
var world
var guest
var walker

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
	var motion := Motion.new()
	motion.index_map()
	the_people()
	the_rooms(motion)
	the_day(motion)
	print("School failures ",failures)
	quit(1 if failures else 0)

func the_people():
	for id in TEACHERS+FOUR+TWO:
		check(Residents.PEOPLE.has(id),id+" is here")
		if not Residents.PEOPLE.has(id):
			quit(1)
			return
	# Three faces go round the seven children there are.
	var wearing := {"tibb":["tibb"]}
	for id in FOUR+TWO:
		var look: Dictionary = Residents.PEOPLE[id].look
		check(look.body=="child_m",id+" is a child, of the size of Tibb")
		var face: String = look.cloth.head
		check(Content.HEADS.get(face,"")=="child_m",id+" has a child's face")
		wearing[face] = wearing.get(face,[])+[id]
	check(wearing.size()==3 and wearing.values().all(func(who): return who.size()<=3),"no more than three share a face: %s" % wearing)
	var places := {}
	for face in wearing:
		var own: Array = Garb.HEADS[face]
		places["%s_%d" % [own[0],own[1]]] = true
	check(places.size()==3,"and they are three faces, not one by three names: %s" % [places.keys()])
	for id in TEACHERS:
		check(Residents.PEOPLE[id].topics.size()>=5,id+" can be asked about things")
	# What somebody new is told has the keys that the game has.
	var told := " ".join(TEACHERS.map(func(id): return " ".join(Residents.PEOPLE[id].topics.values())))
	for words in ["press E","Press L","M is your map","B is for","F lights","I is your satchel","Q is a bow"]:
		check(words in told,"somebody says: "+words)
	# Where the four come from is never said here, only that it was the fort (docs/lore.md).
	var voices: Dictionary = Content.data("voices")
	for id in TEACHERS+FOUR+TWO:
		var all: String = (str(Residents.PEOPLE[id].hello)+str(Residents.PEOPLE[id].topics)+str(voices.greetings[id])+str(voices.asides[id])).to_lower()
		for word in ["requi","orphan","dead","died","blackspruce","knight","wisp"]:
			check(not word in all,"%s never says \"%s\"" % [id,word])
	what_others_say(voices)

# Pebblewick is sorry for the four and doesn't know why they came. The fort does, and says it
# in pencil. Nobody puts the two together for anybody.
func what_others_say(voices: Dictionary):
	var four := RegEx.create_from_string("orphan|[Tt]hose four|[Tt]he four (in|from)|four short ones|, small")
	var lines := {}
	for id in Residents.PEOPLE:
		if id in TEACHERS+FOUR+TWO:
			continue
		var person: Dictionary = Residents.PEOPLE[id]
		var all: Array = person.topics.keys()+person.topics.values()+[person.hello]
		for more in voices.greetings.get(id,{}).values()+voices.topics.get(id,{}).values():
			all.append_array(more)
		lines[id] = all
	for one in voices.exchanges:
		for said in one.lines:
			if lines.has(said[0]):
				lines[said[0]].append(said[1])
	var sorry := []
	for id in lines:
		for line in lines[id]:
			if four.search(line)==null:
				continue
			if id not in sorry:
				sorry.append(id)
			for word in ["requi","dead","died","blackspruce","knight","wisp"]:
				check(not word in line.to_lower(),"%s doesn't give it away: %s" % [id,line])
	for id in ["care","host","loom","hollow","quay","factor"]:
		check(id in sorry,id+" has something to say of the four")
	var list: String = Residents.PEOPLE.quartermaster.topics["What’s the pencil for?"]
	check(list.count("one, small")*1+list.count("two, small")*2==FOUR.size(),"the pencil on Oswin's list comes to four")
	check("four" in Residents.PEOPLE.fortshield.topics["Does anybody wait here?"],"and Brin remembers as many")

# Walking as the server has it, braking and all.
func walk(target: Vector2,near:=.10):
	for i in 420:
		var delta: Vector2 = target-walker.point
		world.steer(guest,guest.sequence+1,delta.limit_length(),true)
		world.step()
		if walker.point.distance_to(target)<near:
			return
	check(false,"blocked on the way to %s, at %s" % [target,walker.point])

func push(way: Vector2,ticks: int):
	for i in ticks:
		world.steer(guest,guest.sequence+1,way,true)
		world.step()

func the_rooms(motion):
	world = World.new(motion,"user://school")
	check(world.join("Finn",2)=="","join")
	guest = world.people.Finn
	walker = guest.fight.motion
	# From the road up the path and in.
	walker.point = Vector2(1361.3,3931)
	for stop in [Vector2(1362.2,3938),Vector2(1363,3942),Vector2(1363,3947)]:
		walk(stop)
	check(walker.map.covers(walker.point) and absf(walker.height_at(walker.point)-2.52)<.06,"on the floor of the school (%.2f)" % walker.height_at(walker.point))
	# Up to each book, by the aisle.
	for id in STANDS:
		walk(Vector2(1363,3949.4))
		var aisle := Vector2(1361.2,3950.9) if id=="manual" else Vector2(1365.0,3951.3) if id=="ties" else Vector2(1361.2,3947.4)
		walk(aisle)
		check(walker.point.distance_to(STANDS[id])<1.55,"within reach of the %s (%.2f m)" % [id,walker.point.distance_to(STANDS[id])])
		push(walker.point.direction_to(STANDS[id]),50)
		check(walker.point.distance_to(STANDS[id])>.27,"nobody walks through the stand of the "+id)
	# And along the desks, to be spoken to one after another.
	walk(Vector2(1363,3949.4))
	for id in FOUR+TWO:
		var sits: Vector2 = Residents.PEOPLE[id].home
		walk(Vector2(1360.6 if id in FOUR else 1365.4,sits.y))
		check(Residents.nearest(walker.point)==id,"%s can be spoken to across the desk (%s)" % [id,Residents.nearest(walker.point)])
		if id==FOUR[-1]:
			walk(Vector2(1363,3949.4))
	# Nobody gets out through a wall.
	for way in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN]:
		walk(Vector2(1363,3949.4))
		push(way,90)
		var local: Vector2 = walker.point-SCHOOL
		check(absf(local.x)<5.4 and absf(local.y)<4.0,"held by the walls going %s (%s)" % [way,local])
		walker.point = Vector2(1363,3949.4)
	walk(Vector2(1363,3945))
	walk(Vector2(1363,3942))
	# Across the yard and into the other house.
	for stop in [Vector2(1371,3942.6),Vector2(1376.6,3944),Vector2(1379.2,3946),Vector2(1379.25,3949.6),Vector2(1378.6,3951)]:
		walk(stop)
	check(absf(walker.height_at(walker.point)-3.07)<.06,"on the floor of the bunkhouse (%.2f)" % walker.height_at(walker.point))
	push(Vector2.LEFT,70)
	check(walker.point.x>BUNKS.x-1.5,"nobody walks onto a bed (%s)" % walker.point)
	walk(Vector2(1379.25,3949.8))
	walk(Vector2(1379.25,3946))
	# Everybody can be spoken to where they spend their hours.
	var spots: Dictionary = Folk.ROUTINES.spots
	for id in TEACHERS+FOUR+TWO:
		var held := 0
		for part in Folk.ROUTINES.residents[id]:
			for name in part.spots:
				var p: Vector2 = Residents.PEOPLE[id].home if name=="home" else spots[name].at
				var beside := range(24).any(func(i):
					var q := p+Vector2.from_angle(i*TAU/24)*1.5
					return motion.clear_spot(q,0) and (motion.map.building_at(q)==null)==(motion.map.building_at(p)==null))
				check(beside,"there is room beside %s at %s" % [id,name])
				held += 1
		check(held>0,id+" has a day")
	world.leave("Finn")

# A day of theirs, with somebody looking on from the yard.
func the_day(motion):
	motion.bodies = []
	var folk := Folk.new(motion)
	folk.load_dice(5)
	folk.start(4.0)
	var watcher := Vector2(1373,3944)
	var at := {}
	var wrong := {}
	var longest := {}
	var steps := int(Clock.DAY*15)
	for i in steps:
		var hour := fposmod(4.0+24.0*i/steps,24.0)
		folk.step(1.0/15,hour,[watcher],{})
		for id in TEACHERS+FOUR+TWO:
			var life = folk.lives[id]
			if life.path and folk.within(Residents.PEOPLE[id].place):
				wrong[id] = Residents.PEOPLE[id].place
			if i%15==0 and life.path.is_empty() and not Residents.PEOPLE[id].walking:
				var key := "%s %d" % [id,int(hour)]
				at[key] = life.spot
			longest[id] = maxf(longest.get(id,0.0),life.baffled)
	check(wrong.is_empty(),"nobody walks through anything: %s" % wrong)
	for id in FOUR:
		var n: String = Residents.PEOPLE[id].title.split(" ")[0]
		for hour in [1,3,21,23]:
			check(at.get("%s %d" % [id,hour],"")==n+"’s bed","%s is in bed at %d (%s)" % [n,hour,at.get("%s %d" % [id,hour],"")])
		check(at.get(id+" 6","")==n+", early","%s is out before breakfast (%s)" % [n,at.get(id+" 6","")])
	for id in FOUR+TWO:
		var n: String = Residents.PEOPLE[id].title.split(" ")[0]
		for hour in [9,11,14]:
			check(at.get("%s %d" % [id,hour],"")==n+"’s place","%s is in school at %d (%s)" % [n,hour,at.get("%s %d" % [id,hour],"")])
	check(at.get("pupil_dot 22","")=="fire west" and at.get("pupil_fitch 22","")=="pier crates","two of them go home (%s, %s)" % [at.get("pupil_dot 22",""),at.get("pupil_fitch 22","")])
	check(at.get("usher 23","")=="bunkhouse chair" and at.get("schoolmistress 23","")=="school stove","and somebody sits up")
	# At night as by day there is somebody in the school to ask.
	for hour in 24:
		check(at.get("schoolmistress %d" % hour,"x") in ["home","school board","school stove","school aisle",""],"a teacher at %d" % hour)
	# A bench, a chair and a bed are known for what they are, and face the right way.
	for id in FOUR:
		var n: String = Residents.PEOPLE[id].title.split(" ")[0]
		var seat: Dictionary = Folk.manner(Folk.ROUTINES.spots[n+"’s place"].at)
		check(seat.get("manner","")=="bench" and seat.at.direction_to(seat.face).x>.99,n+" looks east in class")
		check(Folk.manner(Folk.ROUTINES.spots[n+"’s bed"].at).get("manner","")=="bed",n+" has a bed")
	check(Folk.ROUTINES.spots.values().all(func(s): return s.get("manner","") in ["","up","line","still"]+Settled.KINDS),"every manner is one that somebody draws")
	folk.home()
