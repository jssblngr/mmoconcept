extends SceneTree

# 0.43: the hour, the residents' day, what they say, and how the server
# tells clients about all three. Another day than the usual one, by its number:
# godot --headless -s tests/folk.gd -- 8
const World = preload("res://world.gd")
const Folk = preload("res://folk.gd")
const Clock = preload("res://clock.gd")
const Voices = preload("res://voices.gd")
const Services = preload("res://services.gd")
const Residents = preload("res://residents.gd")
const Protocol = preload("res://protocol.gd")
const Content = preload("res://content.gd")
var failures := 0

func check(ok: bool,what: String):
	if not ok:
		failures += 1
		push_error("FAIL "+what)

func _initialize():
	hours()
	var motion = preload("res://motion.gd").new()
	motion.index_map()
	places(motion)
	twice(motion)
	corners(motion)
	ways(motion)
	day(motion)
	manners(motion)
	words()
	shared_play()
	print("Folk failures ",failures)
	quit(1 if failures else 0)

func hours():
	var c := Clock.new()
	c.advance()
	check(c.hour==Clock.CALM,"an unstarted clock keeps the calm afternoon")
	c.start(["hour=21.5"])
	c.advance()
	check(c.hour==21.5 and not c.running,"a held hour")
	c.skip(4)
	check(is_equal_approx(c.hour,1.5),"past midnight")
	check(is_equal_approx(Clock.at(0),0) and is_equal_approx(Clock.at(Clock.DAY*3.5),12),"hours from the server's clock")
	check(Clock.period(6)=="dawn" and Clock.period(12)=="day" and Clock.period(20)=="dusk" and Clock.period(2)=="night" and Clock.period(23)=="night","periods")
	check(Clock.dark(12)==0 and Clock.dark(0)==1 and Clock.dark(20)>0 and Clock.dark(20)<1,"darkness")
	# A regular evening at the same real hour should not meet the same light.
	var seen := {}
	for d in 7:
		seen[Clock.period(Clock.at(d*86400.0+72000))] = true
	check(seen.size()>=3,"a week of evenings sees different hours")

func places(motion):
	var folk := Folk.new(motion)
	# But for Barrow, who comes and goes with the clock (coach.gd).
	check(motion.bodies.size()==Residents.PEOPLE.size()-1,"everyone stands in the way before the day starts")
	for id in Residents.PEOPLE:
		check(Residents.PEOPLE[id].place==Residents.PEOPLE[id].home,"%s begins at home" % id)
	check(not folk.lives.care.hours,"Sella stays beside the font")
	for name in folk.spots:
		check(motion.clear_spot(folk.spots[name].at),"%s can be stood on" % name)
	for life in folk.lives.values():
		for h in life.hours:
			for a in h.spots:
				for b in h.spots:
					if a!=b and folk.at(a,life).distance_to(folk.at(b,life))<1.0:
						check(false,"%s and %s are too close together" % [a,b])
			# A teacher must be findable: within a short walk by day.
			if h["from"]>=8 and h["from"]<17:
				for a in h.spots:
					check(folk.at(a,life).distance_to(life.person.home)<45,"%s keeps near their ground by day (%s)" % [life.id,a])

# The same number is the same day, whatever was before it, or nothing that goes wrong
# could be looked at again.
func twice(motion):
	var days := []
	for i in 2:
		var folk := Folk.new(motion)
		folk.load_dice(4)
		# In which order they have their turns. It matters only when two throw the dice in
		# the same step, so it might take hours to show.
		var seen := [Residents.near(Vector2(1420,3925),Folk.WATCHED)]
		folk.start(6.0)
		for step in 3000:
			folk.step(1.0/15,6.0+step/3750.0,[Vector2(1420,3925)],{})
			if step%50==0:
				seen.append(folk.lives.values().map(func(life): return [life.person.place,life.quiet]))
		seen.append(folk.said)
		days.append(seen)
		folk.home()
		# Everybody away and back, the last one first.
		var ids: Array = folk.lives.keys()
		ids.reverse()
		for id in ids:
			var was: Vector2 = Residents.PEOPLE[id].place
			Residents.put(id,Vector2.ZERO)
			Residents.put(id,was)
	check(days[0]==days[1],"the same number makes the same day")

# What a walker is told about a straight way, against a look every five millimetres.
func corners(motion):
	var folk := Folk.new(motion)
	var dice := RandomNumberGenerator.new()
	dice.seed = 1
	for middle: Vector2 in [Vector2(1440,3940),Vector2(1418,3975),Vector2(1473,3980),Vector2(1300,3928),Vector2(6150,9640)]:
		var open := 0
		var shut := 0
		while open+shut<120:
			var a := middle+Vector2.from_angle(dice.randf()*TAU)*dice.randf()*20
			var b: Vector2 = a+Vector2.from_angle(dice.randf()*TAU)*[.75,1.06,3.0,8.0][dice.randi()%4]
			if not motion.clear_spot(a,0) or not motion.clear_spot(b,0):
				continue
			var n := ceili(a.distance_to(b)/.005)
			var met := range(n).any(func(i): return not motion.clear_spot(a.lerp(b,float(i)/n),0))
			var said: bool = folk.clear_line(a,b)
			check(not (said and met),"%s to %s is not clear" % [a,b])
			# Less than five millimetres of a corner may lie between two looks.
			if not said and not met:
				n *= 20
				check(range(n).any(func(i): return not motion.clear_spot(a.lerp(b,float(i)/n),0)),"%s to %s is clear" % [a,b])
			open += int(said)
			shut += int(not said)
		check(open>20 and shut>2,"both kinds about %s (%d, %d)" % [middle,open,shut])
	# The guard's way home from the tavern, with somebody standing in the road. Both
	# of these posts are clear, and so is halfway, but not the corner past it.
	var a := Vector2(1453.05,3945.6)
	var b := Vector2(1452.3,3944.85)
	check(motion.clear_spot(a,0) and motion.clear_spot(b,0) and motion.clear_spot((a+b)*.5,0) and not motion.clear_way(a,b),"a corner between two posts")
	# And three millimetres of Vey's loom, which two looks 12 cm apart step over.
	a = Vector2(1435.6,3885.25)
	b = Vector2(1435.6,3886.75)
	check(motion.clear_spot(a,0) and motion.clear_spot(b,0) and not motion.clear_way(a,b),"a corner between two looks")
	var life = folk.lives.guard
	for stands: Vector2 in [Vector2(1462,3951.6),Vector2(1456.2,3946.1),Vector2(1459.7,3949.6)]:
		motion.bodies = [Vector3(stands.x,stands.y,Folk.SOLID)]
		stroll(folk,life,"tavern step","south lane")
	folk.home()

# Everybody's ways from spot to spot, walked as the server walks them.
func ways(motion):
	var folk := Folk.new(motion)
	# What stands across the edge of a tile is only known once that one is there. The
	# server has all those round a traveller.
	for life in folk.lives.values():
		for x in [-1,0,1]:
			for y in [-1,0,1]:
				motion.ensure_at(life.person.home+Vector2(x,y)*192)
	var known := {}
	for life in folk.lives.values():
		for part in life.hours:
			for a in part.spots:
				for b in part.spots:
					# Who strays finds ways of their own (tibb.gd).
					if a==b or part.stray or known.has([life.id,a,b]):
						continue
					known[[life.id,a,b]] = true
					motion.bodies = []
					stroll(folk,life,a,b)
	check(known.size()>200,"%d ways" % known.size())
	folk.home()

func stroll(folk,life,a: String,b: String):
	var start: Vector2 = folk.at(a,life)
	var s = folk.begin(life.id,start,folk.at(b,life))
	var state := 0
	while state==0:
		state = folk.advance(s,Folk.EFFORT)
	check(state==1,"%s finds a way from %s to %s" % [life.id,a,b])
	if state!=1:
		return
	folk.settle(life,start,Vector2.DOWN)
	folk.depart(life,folk.trace(s))
	while life.path:
		folk.walk(life,[],1.0/60)
		if folk.within(life.person.place):
			check(false,"%s walks through something from %s to %s, at %s" % [life.id,a,b,life.person.place])
			break
	folk.settle(life,life.person.home,Vector2.DOWN)

# A whole day in the village, walked in coarse steps with someone watching.
func day(motion):
	var words := OS.get_cmdline_user_args()
	var number := int(words[0]) if words else 7
	var folk := Folk.new(motion)
	folk.load_dice(number)
	folk.start(6.0)
	var watcher := Vector2(1420,3925)
	var been := {}
	var walked := {}
	var stuck := {}
	var spoken := 0
	var worst := 0
	var steps := int(Clock.DAY*15)
	for i in steps:
		var hour := fposmod(6.0+24.0*i/steps,24.0)
		var before := {}
		if i%5==0:
			for id in folk.lives:
				before[id] = Residents.PEOPLE[id].place
		var t := Time.get_ticks_usec()
		folk.step(1.0/15,hour,[watcher],{})
		if i>10:
			worst = maxi(worst,Time.get_ticks_usec()-t)
		spoken += folk.said.size()
		for line in folk.said:
			check(Residents.PEOPLE[line[0]].place.distance_to(watcher)<30,"only heard nearby")
		folk.said.clear()
		# At every step: a corner is cut in a quarter of a second.
		for id in folk.awake:
			if folk.lives[id].path and folk.within(Residents.PEOPLE[id].place):
				stuck[id] = Residents.PEOPLE[id].place
		if i%5:
			continue
		for id in folk.lives:
			var person: Dictionary = Residents.PEOPLE[id]
			var life = folk.lives[id]
			if person.home.distance_to(watcher)>109:
				continue
			walked[id] = walked.get(id,0.0)+person.place.distance_to(before[id])
			check(person.place.distance_to(before[id])<Folk.PACE*.1+.01 or before[id].distance_to(watcher)>100,"%s never jumps in view" % id)
			if not life.path:
				if folk.within(person.place):
					stuck[id] = person.place
				been[id] = been.get(id,{})
				been[id][life.spot] = true
			check(not (person.walking and person.solid),"walkers are never in the way")
	check(stuck.is_empty(),"nobody walks through anything on day %d: %s" % [number,stuck])
	var movers := been.keys().filter(func(id): return folk.lives[id].hours.size()>1)
	check(movers.size()>=12,"the village has %d people about" % movers.size())
	for id in movers:
		# Chum goes to one place, and home again.
		var spots := {}
		for entry in folk.lives[id].hours:
			for name in entry.spots:
				spots[name] = true
		check(been[id].size()>=mini(3,spots.size()),"%s goes places (%s)" % [id,been[id].keys()])
		check(walked[id]>20,"%s walks (%d m)" % [id,walked[id]])
	check(walked.care==0,"Sella has not moved")
	check(spoken>20,"%d lines overheard in a day" % spoken)
	print("day ",number," · lines ",spoken," · worst step ",worst," us · walked ",walked.values().map(func(v): return roundi(v)))

func manners(motion):
	var folk := Folk.new(motion)
	folk.load_dice(3)
	folk.start(12)
	var tarn: Dictionary = Residents.PEOPLE.quay
	var life = folk.lives.quay
	# Spoken to: they stop, turn and stay.
	var me: Vector2 = tarn.place+Vector2(1.5,0)
	life.rest = 0
	for i in 600:
		folk.step(1.0/60,12,[me],{"quay":me})
	check(tarn.place.distance_to(me)<1.51 and tarn.heading.dot(Vector2.RIGHT)>.99,"someone spoken to stays and faces you")
	# Afterwards they go, and stop for a conversation on the way.
	var far := me+Vector2(0,20)
	for i in 1200:
		folk.step(1.0/60,12,[far],{})
		if tarn.walking:
			break
	check(tarn.walking and not tarn.solid,"then goes about their day")
	for i in 60:
		folk.step(1.0/60,12,[far],{})
	var here: Vector2 = tarn.place
	folk.step(1.0/60,12,[here+Vector2(1,0)],{"quay":here+Vector2(1,0)})
	check(not tarn.walking and tarn.place==here,"a walker stops when hailed")
	for i in 240:
		folk.step(1.0/60,12,[far],{})
	check(tarn.place!=here,"and carries on after")
	# Nobody becomes solid on top of a traveller.
	for i in 6000:
		folk.step(1.0/60,12,[life.path[-1] if life.path else tarn.place],{})
		for b: Vector3 in motion.bodies:
			if life.path.is_empty() and Vector2(b.x,b.y)==tarn.place:
				check(false,"solid on top of a traveller")
				return
		if life.path.is_empty() and not tarn.walking and tarn.place!=here:
			break
	# Out of sight, they are simply where the hour puts them.
	folk.step(1.0/60,21,[Vector2(300,300)],{})
	check(folk.lives.host.spot in ["behind the bar","bar end"],"Orris is at the bar at nine")
	# A closed door does not cost the rest of the village their thoughts.
	var q = folk.begin("quay",tarn.home,Vector2(-500,-500))
	var state := 0
	var turns := 0
	while state==0 and turns<2000:
		state = folk.advance(q,Folk.EFFORT)
		turns += 1
	check(state==-1,"an impossible walk is given up")
	folk.home()
	check(motion.bodies.size()==Residents.PEOPLE.size()-1 and tarn.place==tarn.home,"home again")

func book():
	var b = preload("res://wardrobe.gd").new()
	b.bind(preload("res://encounter.gd").new(preload("res://motion.gd").new(),false))
	return b

func words():
	Services.chance.seed = 11
	var b = book()
	var quay: Dictionary = Residents.PEOPLE.quay
	var context := {"hour":12.0,"health":1.0,"news":[],"me":"Mara"}
	check(Services.greet(b,"quay",context).message==quay.hello,"the first meeting is as written")
	var seen := {}
	var last := ""
	for i in 24:
		b.greeted.erase("quay")
		var line: String = Services.greet(b,"quay",context).message
		check(line!=last,"never the same greeting twice running")
		check(line!=quay.hello,"the introduction is not repeated")
		last = line
		seen[line] = true
	check(seen.size()==Voices.VOICES.greetings.quay.any.size()+Voices.VOICES.greetings.quay.day.size(),"every fitting line is used (%d)" % seen.size())
	check(not Voices.VOICES.greetings.quay.night.any(func(l): return seen.has(l)),"no night lines by day")
	context.health = .2
	b.greeted.clear()
	check(Services.greet(b,"quay",context).message in Voices.VOICES.greetings.quay.hurt,"they notice you are hurt")
	context.health = 1.0
	# News is passed on once, and never to the person it is about.
	context.news = [{"id":1,"kind":"raised","words":{"who":"Bo","helper":"Mara"},"tick":0}]
	for i in 30:
		b.greeted.clear()
		check(not "Bo" in Services.greet(b,"quay",context).message,"not told about yourself")
	context.me = "Ada"
	var told := 0
	for i in 60:
		b.greeted.clear()
		var line: String = Services.greet(b,"quay",context).message
		if "Bo" in line and "Mara" in line:
			told += 1
			check(not "{" in line,"names filled in")
	check(told==1,"news is told once (%d)" % told)
	# Questions: the full answer first, always available again.
	var question: String = quay.topics.keys()[0]
	check(Services.answer(b,"quay",question,false,context).message==quay.topics[question],"the full answer first")
	check(Services.answer(b,"quay",question,false,context).message!=quay.topics[question],"then another way of putting it")
	var again := false
	for i in 4:
		again = again or Services.answer(b,"quay",question,false,context).message==quay.topics[question]
	check(again,"and the full answer comes round again")
	# Guidance a traveller still needs is never replaced.
	Services.greet(b,"care",context)
	check(Services.greet(b,"care",context).message=="Welcome back. "+Content.hint("sella_first_hunt"),"Sella still sends you hunting")
	check("I teach Healers" in Services.greet(b,"hospice",context).message,"a wrong teacher says so")
	check(not "I teach Healers" in Services.greet(b,"hospice",context).message,"once")
	var fresh = book()
	check(fresh.heard.is_empty() and fresh.told.is_empty(),"what was said is never shared")
	for i in 200:
		var lines: Array = Voices.exchange("host",["factor","quay"],22.0,Services.chance)
		for l in lines:
			check(l[0] in ["host","factor","quay"],"only those present speak")
	for id in Residents.PEOPLE:
		check(Voices.VOICES.greetings.has(id)!=Residents.PEOPLE[id].apart,"%s has more to say" % id)
	var bad := Content.problems_in("voices",{"soon":["Hm."],"unsure":["Hm."],"greetings":{"qauy":{"any":["Hello."]}},"topics":{},"asides":{"host":["x".repeat(90)]},"exchanges":[],"news":{"raised":["{whom}"],"fell":["a"],"hunt":["a"],"pledge":["a"],"joined":["a"]}})
	# What activities have to tell (making.json news) is not this fixture's business.
	bad = bad.filter(func(l): return not "is missing" in l)
	check(bad.size()==3 and bad.any(func(l): return "quay" in l) and bad.any(func(l): return "too long" in l),"mistakes are explained: %s" % [bad])
	bad = Content.problems_in("routines",{"spots":{"well":[1,2]},"residents":{"host":[{"from":9,"at":["wel"]},{"from":8,"at":["home"]}]}})
	check(bad.size()==2 and bad.any(func(l): return 'mean "well"' in l),"routine mistakes too: %s" % [bad])

func shared_play():
	var motion = preload("res://motion.gd").new()
	motion.index_map()
	var w = World.new(motion,"user://folk-test/")
	check(w.join("Mara",1)=="" and w.join("Bo",2)=="","two travellers")
	var a = w.people.Mara
	var b = w.people.Bo
	w.clock.start(["hour=20"])
	w.folk.load_dice(5)
	w.folk.start(20.0)
	var orris: Dictionary = Residents.PEOPLE.host
	check(orris.place.distance_to(orris.home)>5,"Orris is indoors in the evening")
	a.fight.motion.point = orris.place+Vector2(1.2,0)
	b.fight.motion.point = Vector2(1000,3000)
	w.step()
	var frame := Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(a),w.habitat.actors),w.habitat.actors)
	check(is_equal_approx(frame[7],20.0),"clients are told the hour")
	var row: Array = frame[8].filter(func(r): return r[0]=="host")[0]
	check(row[1].distance_to(orris.place)<.001 and row[2].angle_to(orris.heading)<.03 and row[3]==orris.walking and row[4]==orris.solid,"and where people are")
	check(frame[8].size()<Residents.PEOPLE.size() and frame[8].all(func(r): return r[1].distance_to(a.fight.motion.point)<=World.INTEREST),"but only those nearby")
	check(w.snapshot(b)[8].is_empty(),"nobody out in the fields")
	# A conversation where he stands now, not at his marker.
	check(w.action(a,1,"meet","host","").has("message") and a.speaker=="host","he can be spoken to there")
	a.fight.motion.point = orris.home
	check(w.action(a,2,"meet","host","").is_empty(),"and not where he usually is")
	w.step()
	check(a.speaker=="","walking off ends it")
	# Upstairs and in the cellar nobody meets the people of the street.
	var hall := Vector2(1424,3982)
	var m = a.fight.motion
	Residents.put("host",hall)
	m.point = hall+Vector2(1.2,0)
	for level in [-1,0,1]:
		m.storey = level
		m.bodies = [Vector3(hall.x,hall.y,.5)]
		check(m.clear_spot(m.point),"room to stand on floor %d" % level)
		check((m.constrain(hall+Vector2(.6,0),hall+Vector2(.2,0)).distance_to(hall)<.45)==(level!=0),"a resident is in the way on the ground floor only, not on %d" % level)
		check(w.action(a,3+level+1,"meet","host","").has("message")==(level==0),"and is spoken to from the ground floor only, not from %d" % level)
	m.storey = 1
	w.step()
	check(a.speaker=="","climbing the stairs ends a conversation")
	m.storey = 0
	# Deeds worth repeating.
	w.remember("hunt",{"who":"Mara","beast":"gloam hound"})
	w.remember("hunt",{"who":"Mara","beast":"gloam hound"})
	check(w.news.size()==1,"a deed is remembered once")
	check(w.context(b).news.size()==1 and w.context(b).me=="Bo","and passed to the residents")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a.book.file))
	check(not JSON.stringify(saved).contains("heard") and not JSON.stringify(saved).contains("told"),"none of it is saved")
	var t := Time.get_ticks_usec()
	for i in 600:
		w.folk.step(1.0/60,20,[a.fight.motion.point],{})
	print("folk step ",(Time.get_ticks_usec()-t)/600," us · snapshot ",Protocol.encode_snapshot(w.snapshot(a),w.habitat.actors).size()," bytes")
