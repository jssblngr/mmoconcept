extends SceneTree

# Tibb: somebody who goes his own way and mutters to himself
# (residents.json "apart", routines.json "stray", voices.json "when").
# godot --headless -s tests/tibb.gd
const World = preload("res://world.gd")
const Folk = preload("res://folk.gd")
const Clock = preload("res://clock.gd")
const Voices = preload("res://voices.gd")
const Residents = preload("res://residents.gd")
const Content = preload("res://content.gd")
const Encounter = preload("res://encounter.gd")
const Protocol = preload("res://protocol.gd")
const Muse = preload("res://muse.gd")
const WHO := "tibb"
# Where the pier runs.
const PIER := [1292.0,1319.0,3928.0]
# Everywhere he may ever be, the town and its beach: a child stays in it.
const TOWN := Rect2(1284,3878,186,112)
var failures := 0

func check(ok: bool,what: String):
	if not ok:
		failures += 1
		push_error("FAIL "+what)

func _initialize():
	run.call_deferred()

func run():
	words()
	boards()
	truth()
	flow()
	data()
	var motion = preload("res://motion.gd").new()
	motion.index_map()
	ground(motion)
	wandering(motion)
	unseen(motion)
	manners(motion)
	cost(motion)
	untouchable()
	together()
	await window()
	print("Tibb failures ",failures)
	quit(1 if failures else 0)

func lines() -> Array:
	return Voices.VOICES.asides[WHO]

static func said(one) -> String:
	return one if one is String else one.say

# ------------------------------------------------------------ what he says

# He says how many boards the pier has, and he is always right. Somebody will
# count them, so this does it first, as jetty.gd lays them.
class Tally extends RefCounted:
	var count := 0
	var rng := RandomNumberGenerator.new()
	var u_axis := Vector3.ZERO
	var v_axis := Vector3.ZERO
	func box(_at,size: Vector3,_colour=null,_turn=null,_a=null,_b=null):
		if size.x>3.9:     # not the battens to climb by
			count += 1

func boards():
	var tally := Tally.new()
	var tile := FileAccess.get_file_as_string("res://world/tiles/6_20.tscn")
	for part in ["WestPierDeck","WestPierLanding"]:
		var rows := tile.get_slice('name="%s"' % part,1).get_slice("[node",0)
		var number := func(key: String): return float(rows.get_slice("\n%s = " % key,1)) if "\n%s = " % key in rows else 0.0
		var long: float = number.call("length")
		check(long>0,"the pier still has its "+part)
		preload("res://world/pieces/jetty.gd").boards(tally,number.call("width"),long,long*.5-number.call("gangway"),number.call("above"))
	check(tally.count==154,"the pier has %d boards, and he says 154 (voices.json, and so does Tarn)" % tally.count)

func words():
	check(Residents.PEOPLE.has(WHO) and Residents.PEOPLE[WHO].apart,"he lives here, and keeps to himself")
	var never := RegEx.create_from_string("(?i)\\b(stars?|signs?|months?|zodiac|figures?|constellations?|clocks?|o.clock|minutes?|hours?|days|(mon|tues|wednes|thurs|fri|satur|sun)day|chum|bears?|swallows?|stones|queens?|arrows?|herons?|axes?|lanterns?|bells?|antlers?|wol(f|ves)|debts?|owes?)\\b|[0-9]")
	var font := ThemeDB.fallback_font
	var known := {}
	for one in lines():
		var line := said(one)
		check(never.search(line)==null,"he never says that: "+line)
		check(line.length()<=Content.SPOKEN and font.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_CENTER,254-24,16).y<=font.get_height(16)*3+1,"fits the bubble: "+line)
		check(not known.has(line),"written once: "+line)
		known[line] = true
	var label := RegEx.create_from_string("(?i)autis|spectrum|simple-?minded|touched in the head|slow in the head|non-?verbal|\\bmute\\b")
	for file in Content.FILES:
		var text := FileAccess.get_file_as_string("res://data/%s.json" % file)
		check(label.search(text)==null,"no label for anybody in %s.json" % file)
	for page in ["player-guide","whats-new","world-map","host-guide"]:
		var text := FileAccess.get_file_as_string("res://../docs/%s.md" % page)
		check(text!="" and label.search(text)==null,"nor in %s.md" % page)
	print("lines ",lines().size()," · any time ",lines().filter(func(one): return one is String).size())

# The sky and the year worked out again here, from the bare day number, so that
# a mistake in clock.gd or voices.gd can't agree with itself.
class Aloft:
	var hour := 0.0
	var month := 0
	var season := 0
	var age := 0.0
	var clear := true
	var up := false
	var lit := 0.0
	func _init(day: float,clear_: bool):
		hour = (day-floorf(day))*24.0
		var in_year := fmod(day,336.0)
		month = int(in_year)/28
		season = month/3
		age = fmod(day,28.0)
		clear = clear_
		# Highest at noon when new, twelve twenty-eighths later each day.
		var off := absf(fposmod(hour-12.0-age*24.0/28.0+12.0,24.0)-12.0)
		up = off<6.2
		lit = .5-.5*cos(age/28.0*TAU)
	func night() -> bool:
		return hour>=19.5 or hour<=5.0

# What each kind of line claims, by a word in it. The first that is found counts.
static func claim(line: String,s: Aloft):
	match line:
		"Here she comes. Here she comes. Morning.": return s.hour>=5.0 and s.hour<7
		"Shadow’s under my boots.": return s.hour>11.5 and s.hour<13 and s.clear
		"Long legs. Look at my shadow. Long, long legs.": return s.hour>=16 and s.hour<18.5 and s.clear
		"There she goes. Night night.": return s.hour>18.5 and s.hour<20.5
		"Lamps. One, two. Lamps.": return s.hour>=20 and s.hour<22
		"This is the middle. This is the middle of it.": return s.hour>23.5 or s.hour<=.5
		"More night behind than in front.": return s.hour>=1 and s.hour<5
		"Nearly. Nearly light. Nearly.": return s.hour>4 and s.hour<=5.2
		"None of it tonight.","It’s having a night off.": return s.lit<.06 and s.night() and not s.up
		"Bit more. Bit more every time.": return s.up and s.night() and s.age>1 and s.age<13
		"There’s a bit of it. Thin bit.","Thin again. It doesn’t mind.": return s.up and s.night() and s.lit<.35
		"Half. Half’s plenty.","Half gone back. Half to go.": return s.up and s.night() and s.lit>.3 and s.lit<.7
		"Nearly all of it. Nearly.","Bit gone. Only a bit.": return s.up and s.night() and s.lit>.65 and s.lit<.97
		"All of it. Look.": return s.up and s.night() and s.lit>.95 and s.clear
		"It’s all there. Good evening.": return s.up and s.night() and s.lit>.95
		"It’s late. It’s always later.","Not up yet. Let it sleep.": return not s.up and s.night() and s.age>14 and s.age<27
		"Smells green.","Mud. Good mud.","New grass. Go round it.","Everything’s getting up.": return s.season==0
		"Coat off. Coat stays off.","Smells like hay. Hay and sea.","All the leaves are in. All of them.": return s.season==1
		"Bees. Busy, busy bees.": return s.season==1 and s.hour>=8 and s.hour<18.5
		"Leaves are going home.","Yellow. Yellow. That one’s red.","Crunch. That was a good one.","Coat on. Buttons and all.": return s.season==2
		"Gloves. Both. Both gloves.","Cold nose. Pockets.","Trees have gone thin.","By the fire. By the fire for a bit.": return s.season==3
	for k in DRAFTS.size():
		if line in DRAFTS[k]:
			return s.month==k
	if line in ["Morning, sea. Morning, duck.","First one up. Me. Then the duck.","New one. Brand new one."]:
		return s.hour>=5 and s.hour<8
	if line in ["Up she goes. Up, up.","Morning still. Plenty left."]:
		return s.hour>=8 and s.hour<11.5
	if line=="Top of the hill. All the way up.":
		return s.hour>11.5 and s.hour<13
	if line in ["Over the top now. Down she comes.","Slow bit, this. Good."]:
		return s.hour>=13 and s.hour<=18
	if line in ["In soon. Not yet. In soon.","Blue. Then bluer. Then dark."]:
		return s.hour>18.5 and s.hour<22
	if line in ["Quiet. Good and quiet.","Dark now. Nice dark."]:
		return s.hour>=21.4 or s.hour<4.4
	return null

# The year's twelve, written out again: a line moved to another month in the
# data, or a new one nobody has thought about, fails here.
const DRAFTS := [
	["She’s up. Doesn’t count, though.","Up she gets. Up she gets.","Slept and slept. Up now.","Hungry, I expect. Long sleep."],
	["On the day. Always on the day.","Back again. Same as before.","Knew they’d come. Knew they would.","One more warm one. Go on. One more."],
	["Two. Not one. Two.","One here. One over there. Good.","You hold that end. I’ll hold this end.","Not on your own. Takes two."],
	["All those. All hers.","Big family. Big, big family.","So many. She knows every one.","Mind the little ones. They’re hers."],
	["Still up there. Still up.","It’ll come. It’s only late.","Long way up. Long way back.","Not down yet. No hurry."],
	["Shh. He’s standing.","Still there. Good. Still there.","One leg. Same leg.","Quiet now. He’s busy."],
	["One in ten. Leave one in ten.","Not that one. That one stays.","Chop, chop. Then sweep up.","Nine for the pile. One for later."],
	["Leave it on. Leave it on for them.","They’ll want a light, coming home.","Not home yet. That’s all right.","So they can see their feet. Leave it on."],
	["Not for us, that one.","Ding. Not us. Ding.","That’s for somebody else. Let it ring.","Somebody ought to get that."],
	["Put them down, put them down. Bigger ones.","Old ones off. New ones after.","Bare heads. Poor cold heads.","They grow back. They always grow back."],
	["Kettle’s on. Everybody in.","One for you. One for you. One for you.","Room for one more. Shove up.","Tea. Then more tea."],
	["Wrong song. Nice, though.","Again. From the top. Again.","He does like that one.","Nearly the tune. Nearly."],
]

static func now_at(day: float,clear: bool) -> Dictionary:
	return {"hour":fposmod(day,1.0)*24.0,"day":day,"moon":fposmod(day,Clock.MONTH),"clear":clear}

# Every line he could say at every half hour of a whole year, under an open sky
# and a covered one.
func truth():
	var heard := {}
	var have := {}
	var wrong := {}
	var timed: Array = lines().filter(func(one): return one is Dictionary)
	for n in 336*48:
		var day := n/48.0+.0007
		for clear in [true,false]:
			var now := now_at(day,clear)
			var s := Aloft.new(day,clear)
			for one in timed:
				if not Voices.fits(one.when,now):
					continue
				heard[one.say] = true
				var ok = claim(one.say,s)
				if ok==null or not ok:
					wrong[one.say] = "%s at day %.2f" % ["nobody has said when this is true" if ok==null else "not true",day]
				var kind: String = Voices.about(one)
				# Under a covered sky too: whatever is only said in the clear doesn't count.
				if not clear:
					for key in {"month":["month %d" % s.month],"season":["season %d" % s.season],"hour":["time "+Clock.period(s.hour)],"moon":["moon "+Clock.phase(s.age)]}[kind]:
						have[key] = have.get(key,{})
						have[key][one.say] = true
	check(wrong.is_empty(),"everything he can say is true when he says it: %s" % [wrong])
	check(heard.size()==timed.size(),"and every line has its moment: %s" % [timed.map(said).filter(func(l): return not heard.has(l))])
	for m in 12:
		check(have.get("month %d" % m,{}).size()>=4,"month %d has lines" % m)
	for m in 4:
		check(have.get("season %d" % m,{}).size()>=3,"season %d has lines" % m)
	for p in Content.PERIODS:
		check(have.get("time "+p,{}).size()>=2,p+" has lines")
	for p in Clock.PHASES:
		check(have.get("moon "+p,{}).size()>=1,p+" has lines")
	# What he doesn't know he doesn't say.
	for one in timed:
		check(not Voices.fits(one.when,{}),"nothing is taken for granted")

# What comes out: mixed, never the same twice running, and seldom soon again.
func flow():
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var recent := []
	var log := []
	var own := 0
	var plain := {}
	for one in lines():
		if one is String:
			plain[one] = true
	var day := 0.0
	for n in 20000:
		day += 64.0/Clock.DAY
		var line := Voices.aside(WHO,now_at(day,n%3>0),recent,rng)
		check(line!="","he always has something")
		log.append(line)
		own += int(plain.has(line))
	var soonest := 999
	var last := {}
	for n in log.size():
		if last.has(log[n]):
			soonest = mini(soonest,n-last[log[n]])
		last[log[n]] = n
	check(soonest>=10,"no line comes again within %d others" % soonest)
	var share := own/float(log.size())
	check(share>.4 and share<.6,"about half is his own small things (%.2f)" % share)
	print("flow · own %.2f · soonest again after %d" % [share,soonest])

func data():
	var good := {"soon":["Hm."],"unsure":["Hm."],"greetings":{},"topics":{},"exchanges":[],"news":{}}
	var tell := func(asides):
		var with: Dictionary = good.duplicate()
		with.asides = {"host":asides}
		return Content.problems_in("voices",with).filter(func(l): return "asides" in l)
	check(tell.call(["Hm.",{"say":"Tea.","when":{"month":["The Kettle"],"hours":[21,4],"up":true,"season":["winter"],"time":["dusk"],"moon":["full moon"],"clear":false}}]).is_empty(),"anybody may have lines for certain moments")
	for bad in [{"month":["The Boot"]},{"hours":[21]},{"hours":[21,30]},{"season":"winter"},{"up":"yes"},{"moon":["fat moon"]},{"tide":["high"]},{}]:
		check(tell.call([{"say":"Tea.","when":bad}]).size()>=1,"a mistake is explained: %s" % [bad])
	check(tell.call([{"say":"x".repeat(90),"when":{"up":true}}]).size()==1,"too long for the bubble")
	var person := {"title":"A  ·  B","cut":"","size":[1,1,1],"place":[1,2],"apart":true,"hello":"Hello."}
	check(Content.problems_in("residents",{"residents":{"zz":person}}).any(func(l): return "apart" in l),"nothing to answer for someone apart")

# ------------------------------------------------------------ where he goes

func alone(motion) -> Folk:
	var folk := Folk.new(motion)
	folk.rng.seed = 11
	return folk

func mine(folk):
	return folk.lives[WHO]

static func on_pier(p: Vector2) -> bool:
	return p.x>PIER[0] and p.x<PIER[1] and absf(p.y-PIER[2])<4

func ground(motion):
	var folk := alone(motion)
	var spots := {}
	for h in mine(folk).hours:
		for name in h.spots:
			spots[name] = folk.at(name,mine(folk))
	check(spots.size()>=20,"%d places to go" % spots.size())
	for name in spots:
		var p: Vector2 = spots[name]
		check(TOWN.has_point(p),"%s is on his own ground" % name)
		check(motion.clear_spot(p,0),"%s can be stood on" % name)
		for id in Residents.PEOPLE:
			if id!=WHO:
				# A step short of him on the far side, nobody else's prompt.
				check(Residents.PEOPLE[id].home.distance_to(p)>Residents.REACH+1.0,"%s is well away from %s" % [name,id])
		for other in folk.lives.values():
			for h in other.hours:
				for at in h.spots:
					check(other==mine(folk) or folk.at(at,other).distance_to(p)>Residents.REACH+1.0,"%s is well away from %s (%s)" % [name,at,other.id])
	# Nothing that bites can ever come to where he is, nor to whoever is with him.
	var fight = Encounter.new(motion)
	fight.populate()
	var near := INF
	for s in fight.actors:
		if not s.definition.bites:
			continue
		for name in spots:
			var room: float = s.den.distance_to(spots[name])-Encounter.ground(s)
			if room<near:
				near = room
			check(room>10,"%s: a %s could come within %.0f m" % [name,s.definition.name,room])
	print("spots ",spots.size()," · nothing that bites comes nearer than %.0f m" % near)

# Three days and nights with somebody always in sight of him. The same ones every time, or
# others with a number: -- 7. In one set out of fifty (it is 12) he changes his mind twice on
# his way home and is out on the pier until midnight, which is more than is allowed below.
func wandering(motion):
	var folk := alone(motion)
	var words := OS.get_cmdline_user_args()
	folk.load_dice(int(words[0]) if words else 11)
	folk.clock = Clock.new()
	folk.weather = preload("res://weather.gd").new()
	# The whole town goes about its day round him.
	for id in folk.lives.keys():
		if Residents.PEOPLE[id].home.distance_to(Vector2(1390,3930))>150:
			folk.lives.erase(id)
	folk.start(6.0)
	var watchers := [Vector2(1270,3980),Vector2(1270,3870),Vector2(1370,3990),Vector2(1370,3870),Vector2(1460,4040),Vector2(1500,3860)]
	var life = mine(folk)
	var person: Dictionary = life.person
	var dt := 1.0/12
	var steps := int(Clock.DAY*3/dt)
	var been := {}
	var still := 0.0
	var longest := 0.0
	var time := {"pier":0,"beach":0,"town":0}
	var night := 0
	var home_at_night := 0
	var stops := 0
	var spoken := 0
	var walked := 0.0
	var faults := {}
	var was_solid := false
	for i in steps:
		var hour := fposmod(6.0+24.0*i*dt/Clock.DAY,24.0)
		var before: Vector2 = person.place
		folk.step(dt,hour,watchers,{})
		var p: Vector2 = person.place
		# A long walk may take him past one of the watchers, who then hears him.
		var heard: bool = watchers.any(func(w): return w.distance_to(p)<Folk.EARSHOT)
		if not heard:
			spoken += folk.said.filter(func(l): return l[0]==WHO).size()
		folk.said.clear()
		var went := p.distance_to(before)
		walked += went
		if went>Folk.PACE*dt+.01:
			faults["jumped"] = [before,p]
		still = still+dt if went==0 else 0.0
		longest = maxf(longest,still)
		if went and not motion.clear_spot(p,0) and not range(8).any(func(k): return motion.clear_spot(p+Vector2.from_angle(k*TAU/8)*.02,0)):
			faults["walked through something"] = p
		if not TOWN.has_point(p):
			faults["left his ground"] = p
		if person.walking and person.solid:
			faults["solid on the move"] = p
		if person.solid and not was_solid:
			stops += 1
			if on_pier(p):
				# Open deck beside him for two to pass, on one side at least.
				var clear := 0.0
				for way in [1.0,-1.0]:
					var y := 0.0
					while motion.clear_spot(p+Vector2(0,way*y),0) and y<6:
						y += .1
					clear = maxf(clear,y-Folk.SOLID)
				if clear<1.0:
					faults["blocks the pier"] = [p,clear]
			for id in folk.lives:
				if id!=WHO and not Residents.PEOPLE[id].walking and life.rest>4 and life.path.is_empty() and folk.spots.get(life.spot,{"at":person.home}).at.distance_to(p)<7 and Residents.PEOPLE[id].place.distance_to(p)<Folk.ASIDE-.01:
					faults["stood beside "+id] = p
		was_solid = person.solid
		if not life.path:
			been[life.spot] = been.get(life.spot,0)+1
		if hour>22.5 or hour<5:
			night += 1
			home_at_night += int(p.distance_to(person.home)<45)
		time["pier" if p.x<1318 and absf(p.y-3928)<5 else "beach" if p.x<1335 else "town"] += 1
	for what in faults:
		check(false,"he %s %s" % [what,faults[what]])
	check(longest<200,"never stuck (%.0f s in one place at most)" % longest)
	check(been.size()>=20,"been to %d places %s" % [been.size(),been.keys()])
	# He goes as he pleases: 1.7 to 4.7% of six runs were on the pier.
	check(time.pier>steps*.005 and time.beach>steps*.02 and time.town>steps*.3,"on the pier, the beach and in the town (%s)" % time)
	check(home_at_night>night*.93,"near the house at night (%.2f)" % [home_at_night/float(night)])
	check(walked>4000,"he does wander (%d m)" % walked)
	check(spoken==0,"mutterings nobody could hear are not sent (%d)" % spoken)
	check(not life.recent.is_empty(),"though he mutters all the same")
	print("three days · %d m · stops %d · longest stand %.0f s · near home at night %.2f · time %s" % [walked,stops,longest,home_at_night/float(night),time])
	folk.home()

# With nobody by there is nothing to work out. When somebody comes he is
# somewhere else, and never appears out of thin air.
func unseen(motion):
	var folk := alone(motion)
	folk.start(12.0)
	var life = mine(folk)
	var places := {}
	# From here every place of his is within WATCHED. Once he stood beyond it,
	# nobody would be near, and he would rightly stay for good.
	var away := Vector2(1377,3935)
	for name in folk.spots_now(life):
		check(folk.at(name,life).distance_to(away)<Folk.WATCHED-4,"whoever comes is near enough to "+name)
	for i in 40:
		var was: Vector2 = life.person.place
		for k in 200:
			folk.step(.25,12.0,[Vector2(4640,3850)],{})
			check(life.person.place==was,"nobody near, nothing done")
		folk.step(.25,12.0,[away],{})
		places[life.person.place] = true
		check(life.person.place==was or life.person.place.distance_to(away)>=Folk.UNSEEN,"never out of thin air")
	check(places.size()>8,"he is somewhere else by then (%d)" % places.size())
	# An empty world stands still, and the day is caught up with.
	for i in 4000:
		folk.step(.25,fposmod(12.0+i*.003,24.0),[],{})
	folk.step(.25,0.0,[Vector2(1440,3936)],{})
	check(folk.lives.host.spot in ["home","behind the bar","bar end","tavern hearth side"] and folk.lives.host.hour_entry==Folk.entry(folk.lives.host,0.0),"Orris is where midnight has him (%s)" % folk.lives.host.spot)
	folk.home()

func manners(motion):
	var folk := alone(motion)
	folk.start(12.0)
	var life = mine(folk)
	var person: Dictionary = life.person
	# Somebody plants themselves in the middle of the pier, or the lane, just ahead.
	for lane in [[Vector2(1297,3928),Vector2(1316,3928)],[Vector2(1316,3928.6),Vector2(1297,3928.6)],[Vector2(1385,3930),Vector2(1365,3930)]]:
		for off in [0.0,.4,-.4]:
			var way: Vector2 = lane[0].direction_to(lane[1])
			var me: Vector2 = lane[0].lerp(lane[1],.5)+way.orthogonal()*off
			folk.settle(life,lane[0],way)
			life.pause = 0
			life.rest = 0
			life.spot = "west road"
			folk.depart(life,PackedVector2Array([lane[1]]))
			life.stroll = 1e6
			var close := INF
			var time := 0.0
			var paused := 0.0
			while life.path and time<60:
				var was: Vector2 = person.place
				folk.step(1.0/60,12.0,[me],{})
				time += 1.0/60
				close = minf(close,person.place.distance_to(me))
				if person.place==was:
					paused += 1.0/60
			check(person.place.distance_to(lane[1])<.1 and time<22,"round somebody in his way (%.1f s)" % time)
			check(close>Folk.BERTH-.05,"without brushing past them (%.2f m)" % close)
			check(paused<1,"or stopping (%.1f s)" % paused)
	# They stand on the very place he was going to: near enough.
	folk.settle(life,Vector2(1300,3928),Vector2.RIGHT)
	folk.depart(life,PackedVector2Array([Vector2(1310,3928)]))
	life.stroll = 1e6
	for i in 1200:
		folk.step(1.0/60,12.0,[Vector2(1310,3928)],{})
		if not life.path:
			break
	check(not life.path and person.place.distance_to(Vector2(1310,3928))>.9,"stops short of somebody on his spot")
	# A crowd from rail to rail doesn't hold him for ever.
	var crowd := []
	for y in 7:
		crowd.append(Vector2(1310,3925.2+y*.95))
	folk.settle(life,Vector2(1304,3928),Vector2.RIGHT)
	folk.depart(life,PackedVector2Array([Vector2(1316,3928)]))
	life.stroll = 1e6
	for i in 60*60:
		folk.step(1.0/60,12.0,crowd,{})
		if not life.path:
			break
	check(person.place.x>1312,"past a whole crowd in the end")
	# Beside his way with a corner of a wall between, and somebody by whom he has waited
	# for long enough: through people if he must, but never through the wall.
	# And the same when he doesn't know that he is beside it: somebody stood on the last
	# bend, and near it was near enough.
	for ends in [[Vector2(1417,3976),Vector2(1417,3973.6),true],[Vector2(1417.2,3973.6),Vector2(1417.2,3976),true],
			[Vector2(1417,3976),Vector2(1417,3973.6),false],[Vector2(1417.2,3973.6),Vector2(1417.2,3976),false]]:
		check(motion.clear_spot(ends[0],0) and motion.clear_spot(ends[1],0) and not folk.clear_line(ends[0],ends[1]),"a corner in his way")
		folk.settle(life,ends[0],ends[0].direction_to(ends[1]))
		life.pause = 0
		life.rest = 0
		life.spot = "west road"
		folk.depart(life,PackedVector2Array([ends[1]]))
		life.stroll = 1e6
		life.off = ends[2]
		life.waiting = Folk.PATIENCE
		var inside := 0
		var by: Vector2 = ends[0]+Vector2(-1.6,0)
		for i in 60*40:
			folk.step(1.0/60,12.0,[by],{})
			# By a hair doesn't count, as in wandering.
			if folk.within(person.place):
				inside += 1
			if person.place.distance_to(ends[1])<.1:
				break
		check(inside==0,"never through a corner on his way back from a step aside (%d steps)" % inside)
		check(person.place.distance_to(ends[0])>.3,"and not stuck behind it: "+str(person.place))
	folk.home()

# His step against another walker's, each alone in the world with somebody by.
func cost(motion):
	var spent := {}
	for who in [WHO,"guard","quay","host"]:
		var folk := alone(motion)
		for id in folk.lives.keys():
			if id!=who:
				folk.lives.erase(id)
		folk.start(12.0)
		var person: Dictionary = folk.lives[who].person
		var times := []
		# He learns his ways as he goes, so not from his first morning.
		for i in 60000:
			folk.step(.1,12.0,[person.place+Vector2(0,30)],{})
		for i in 60*1200:
			var by := person.place as Vector2+Vector2(0,30)
			var t := Time.get_ticks_usec()
			folk.step(1.0/60,12.0,[by],{})
			times.append(Time.get_ticks_usec()-t)
		times.sort()
		spent[who] = [times.reduce(func(a,b): return a+b)/float(times.size()),times[int(times.size()*.99)],times[-1]]
		folk.home()
	print("cost, us a step [mean, 99th, worst] ",spent)
	var most := 0.0
	for who in spent:
		if who!=WHO:
			most = maxf(most,spent[who][0])
	check(spent[WHO][0]<=most*1.35+3,"he costs no more than another resident (%.1f against %.1f us)" % [spent[WHO][0],most])

# ------------------------------------------------------------ nobody speaks to him

func untouchable():
	var motion = preload("res://motion.gd").new()
	motion.index_map()
	var w = World.new(motion,"user://tibb-test/")
	check(w.join("Mara",1)=="","a traveller")
	var g = w.people.Mara
	w.clock.start(["hour=12"])
	var he: Dictionary = Residents.PEOPLE[WHO]
	Residents.put(WHO,Vector2(1396,3929))
	g.fight.motion.point = he.place+Vector2(.8,0)
	check(Residents.nearest(g.fight.motion.point)=="" and not Residents.within(g.fight.motion.point,WHO),"nobody to speak to")
	var n := 1
	for verb in ["meet","answer","ask","bye"]:
		for key in ["","leave","What can I learn?","gate pay","aid","progress"]:
			var answer: Dictionary = w.action(g,n,verb,WHO,key)
			n += 1
			check(not answer.has("message") and not answer.has("offers") and g.speaker=="","a changed client gets nothing with %s %s (%s)" % [verb,key,answer])
	# Between a traveller and Vey he hides nobody.
	var vey: Dictionary = Residents.PEOPLE.loom
	Residents.put(WHO,vey.place+Vector2(1.2,0))
	g.fight.motion.point = vey.place+Vector2(1.9,0)
	check(Residents.nearest(g.fight.motion.point)=="loom","Vey is still there to speak to")
	check(w.action(g,n,"meet","loom","").has("message") and g.speaker=="loom","and answers")
	for id in Residents.PEOPLE:
		check(not "Tibb (" in Muse.character(id,12.0),"nobody is sent to him with a question (%s)" % id)
	check(preload("res://server/vault.gd").reserved(he.title.split(" ")[0]),"and nobody can take his name")
	Residents.put(WHO,he.home)

# Two travellers beside him see him in the same place, and hear the same.
func together():
	var motion = preload("res://motion.gd").new()
	motion.index_map()
	var w = World.new(motion,"user://tibb-test/")
	w.join("Mara",1)
	w.join("Bo",2)
	w.clock.start(["hour=12"])
	w.folk.start(12.0)
	check(w.folk.clock==w.clock and w.folk.weather==w.weather,"he goes by the world's own clock and sky")
	var life = mine(w.folk)
	var here: Vector2 = life.person.place
	w.people.Mara.fight.motion.point = here+Vector2(2,0)
	w.people.Bo.fight.motion.point = here+Vector2(-2,1)
	life.quiet = 0
	w.live()
	var line: Array = w.folk.said.filter(func(l): return l[0]==WHO).front()
	check(line!=null and lines().any(func(one): return said(one)==line[1]),"muttered with company or without")
	var rows := []
	for who in ["Mara","Bo"]:
		var frame := Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(w.people[who]),w.habitat.actors),w.habitat.actors)
		rows.append(frame[8].filter(func(r): return r[0]==WHO))
	check(rows[0].size()==1 and rows[0]==rows[1],"both see him in one place")
	w.folk.home()

# In the window: no prompt beside him, and he doesn't look round. Others do.
func window():
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var he: Dictionary = Residents.PEOPLE[WHO]
	var vey: Dictionary = Residents.PEOPLE.loom
	for who in [WHO,"loom"]:
		var person: Dictionary = Residents.PEOPLE[who]
		person.heading = Vector2.UP
		scene.motion.point = person.place+Vector2(1.4,0)
		scene.motion.ensure_at(scene.motion.point)
		scene.update_actions(.1)
		check(scene.action.visible==(who!=WHO),"a prompt beside Vey only (%s: %s)" % [who,scene.action.text])
		if who==WHO:
			scene.converse(who)
			check(not scene.talk.visible,"and no window opens")
		var most := 0.0
		for i in 900:
			scene.neighbors.animate(scene.motion.point,1.0/30)
			most = maxf(most,absf(angle_difference(scene.neighbors.somebody(who).rotation.y,-atan2(person.heading.x,person.heading.y))))
		check(most<.4 if who==WHO else most>1,"%s %s (%.2f)" % [who,"goes on looking where he was" if who==WHO else "turns to you",most])
	check(scene.neighbors.somebody(WHO)!=null and he.place==he.home and vey.place==vey.home,"standing at home")
	check(Folk.manner(Folk.ROUTINES.spots["stars on the path"].at).get("manner","")=="up" and Folk.manner(he.home).is_empty(),"he has places to look up from")
	scene.queue_free()
	await process_frame
