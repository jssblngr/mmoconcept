extends SceneTree

# Scripted check that each sound fires on the right event in the Penobay
# Reach. It plays a solo route headless with the soundscape forced on and
# records every trigger. Nothing is heard; this checks wiring, not the mix.
# Places come from the map's own markers, dens and villagers' spots where they
# can, so they move with the world.
# From game/:
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s audio/trace.gd
# With -- ice at the end, only the lake that breaks up (half a minute).
# A first pass confirms that without the force flag a headless run removes
# the soundscape, as the dedicated server and the test suites rely on.

const Soundscape = preload("res://audio/soundscape.gd")
const Places = preload("res://tests/places.gd")
const Ground = preload("res://world/ground.gd")
const Training = preload("res://training.gd")
const Services = preload("res://services.gd")
const Residents = preload("res://residents.gd")
const Content = preload("res://content.gd")
const Cave = preload("res://world/pieces/cave.gd")
const CAVE := Vector2(1400,4112)      # tests/night.gd
const DT := 1.0/60
var scene
var sound
var failures := 0

func check(ok: bool,label: String):
	print(("ok    " if ok else "FAIL  ")+label)
	if not ok:
		failures += 1

func _initialize():
	run.call_deferred()

func tick(direction: Vector2,active:=true):
	var p: Vector2 = scene.motion.point
	scene.fight.step(direction,active,DT)
	if scene.fight.care.self_active:
		scene.fight.care.press(scene.book,direction,active,[],DT)
	scene.recover(DT)
	scene.present(scene.motion.point-p,DT)
	sound.observe(DT)

func idle(n: int):
	for i in n:
		tick(Vector2.ZERO,false)

# Stand and listen. The engine clears finished sound requests only when a
# frame passes; without one now and then it takes minutes to quit.
func minute():
	for i in 6:
		await process_frame
		idle(600)

# The client judges the rock overhead as it draws; walks here pass no frames.
func overhead(rock: float):
	var until := Time.get_ticks_msec()+20000
	while scene.light.shelter!=rock and Time.get_ticks_msec()<until:
		await process_frame

# Along the streets (tests/places.gd), at full stride.
func walk(goal: Vector2) -> bool:
	var legs := Places.route(scene.motion,scene.motion.point,goal)
	if legs.is_empty():
		check(false,"a route to %s from %s" % [goal,scene.motion.point])
		return false
	for leg in legs:
		var budget := maxi(300,int(scene.motion.point.distance_to(leg)/6.5*60*1.5))
		for i in budget:
			if scene.motion.point.distance_to(leg)<.27:
				break
			tick(scene.motion.point.direction_to(leg))
	scene.stop()
	return scene.motion.point.distance_to(goal)<1.0

# A walk the next check depends on: a traveller who fell or got stuck on the
# way would hear the wrong place.
func arrive(goal: Vector2,where: String):
	check(walk(goal) and scene.fight.player.health>0,"walked to "+where)

func since(mark: int) -> Array:
	return sound.trace.filter(func(t): return t[0]>mark).map(func(t): return t[1])

# A frozen lake that breaks up (0.59, weather.gd), out on it and on an island.
func breaking():
	scene.clock.running = false
	scene.weather.start(scene.clock,[])
	for place in [Vector2(5300,6250),Vector2(5467,6206)]:
		var isle: bool = place.x>5400
		scene.motion.ensure_at(place)
		scene.motion.point = place
		scene.motion.crossed = true
		scene.forecast.break_up()
		scene.fight.player.health = scene.fight.player.vitality
		idle(90)
		scene.motion.creaking = 0
		var mark: int = sound.frame
		var counts := []
		var parts := [48,75,12]
		for part in 3:
			for s in parts[part]:
				scene.clock.skip(1.0/250.0)
				scene.weathered()
				idle(60)
				if s%20==0:
					await process_frame
			var heard := since(mark)
			mark = sound.frame
			counts.append(["ice_groan","ice_crack","ice_break"].map(func(id): return heard.count(id)))
		var where := "on an island" if isle else "out on the ice"
		print("a lake breaking up, ",where,": groans, cracks and the end, by turns ",counts)
		check(counts[0][0]>=3 and counts[0][1]==0,"it groans at first, "+where)
		check(counts[1][1]>=15 and counts[1][2]==0,"then it cracks")
		check(counts[2][2]==(0 if isle else 1) and counts[2][1]<=8,"and then it is over")

# How loud a sound is at the traveller's ear, as the engine works it out.
func loudness(t: Array,ear: Vector3) -> float:
	var voice: AudioStreamPlayer3D = sound.voices[0]
	return minf(sound.library[t[1]].volume_db+linear_to_db(voice.unit_size/maxf(ear.distance_to(t[2]),.1)),voice.max_db)

func voiced(ids: Array) -> Array:
	return ids.filter(func(id): return not id.begins_with("step") and id!="bird" and not id.begins_with("town"))

# The first point within reach of `around` whose painted ground is `kind`
# and that a traveller can stand on.
func ground_near(around: Vector2,kind: int,reach: float) -> Vector2:
	var map = scene.motion.map
	for r in range(0,int(reach)):
		for k in 24:
			var p := around+Vector2.from_angle(TAU*k/24)*r
			if map.kind_at(p)==kind and scene.motion.clear_spot(p):
				return p
	return Vector2.INF

# Places by the names the map and the villagers' day give them.
func marked(list: Array,key: String,name: String) -> Vector2:
	for m in list:
		if m[key]==name:
			return m.at
	check(false,"%s is on the map" % name)
	return Vector2.INF

func near_water(p: Vector2,reach: float) -> bool:
	for r in range(1,int(reach)+1):
		for k in 24:
			if scene.motion.map.kind_at(p+Vector2.from_angle(TAU*k/24)*r)==Ground.WATER:
				return true
	return false

func spot(name: String) -> Vector2:
	return Content.data("routines").spots[name].at

# Walk up to one creature and strike until it falls. True if it did. held
# keeps the traveller on their feet against one that outfights a newcomer:
# this listens to the fight rather than judging it.
func hunt(animal,held := false) -> bool:
	for t in 900:
		if held:
			scene.fight.player.health = 100
		tick(scene.motion.point.direction_to(animal.point))
		if animal.health==0:
			break
	idle(20)
	return animal.health==0

func run():
	# Pass 1: without the flag a headless scene drops its soundscape.
	Soundscape.force = false
	var quiet = load("res://coast.tscn").instantiate()
	root.add_child(quiet)
	await process_frame
	await process_frame
	var leftover = quiet.get_node_or_null("Soundscape")
	check(leftover==null or leftover.is_queued_for_deletion(),"headless run removes the soundscape")
	quiet.free()
	await process_frame

	# Pass 2: forced on, solo route.
	Soundscape.force = true
	scene = load("res://coast.tscn").instantiate()
	sound = scene.get_node_or_null("Soundscape")
	check(sound!=null,"coast.tscn carries the soundscape")
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	sound.set_physics_process(false)
	sound.rng.seed = 5
	scene.book.file = "user://trace-%s.json"%Time.get_ticks_usec()
	scene.fight.rng.seed = 123
	check(not sound.library.is_empty(),"manifest and streams load (%d sounds)"%sound.library.size())
	for id in ["bed_country","bed_coast","bed_town","bird","step_grass","step_stone","step_wood","swing","miss","strike","hit",
			"glance","fall","rat_hurt","rat_die","bristle_stir","bristle_bite","bristle_die","bear_growl","bear_die","care","raise","lesson",
			"ui_satchel","ui_ledger_open","ui_ledger_close","ui_page","town_hammer","town_creak",
			"bed_rain","bed_blow","step_snow","ice_groan","ice_crack","ice_break"]:
		check(sound.library.has(id),"library has "+id)
	check(sound.library.bed_country.streams[0].loop and not sound.library.swing.streams[0].loop,"loop flags applied")
	var map = scene.motion.map
	if "ice" in OS.get_cmdline_user_args():
		await breaking()
		print("Trace failures ",failures)
		scene.free()
		quit(failures)
		return

	# Every creature kind has a voice entry, and every voice is in the library.
	var kinds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/creatures.json")).creatures
	for kind in kinds:
		check(Soundscape.VOICES.has(kind),"a voice entry for "+kind)
	for kind in Soundscape.VOICES:
		for event in Soundscape.VOICES[kind]:
			check(sound.library.has(Soundscape.VOICES[kind][event]),"%s %s voice is in the library" % [kind,event])
	var kinds_heard := {}
	for s in scene.fight.actors:
		kinds_heard[s.definition.get("kind","")] = true
	check(kinds_heard.size()==kinds.size(),"every creature in the Reach has a kind (%s)" % [kinds_heard.keys()])

	# Everything the soundscape names is on the map: a region or spot that has
	# gone leaves its sound with nowhere to play.
	var marks := {}
	for r in map.regions:
		marks[r.region] = true
	for region in Soundscape.TOWN.keys()+Soundscape.HARBOUR.keys()+Soundscape.FOREST:
		check(marks.has(region),"region %s is on the map" % region)
	for i in Soundscape.SPOTS.size():
		var place: Vector2 = sound.spot_places[i]
		check(place.is_finite() and map.covers(place),"%s has somewhere to play: %s" % [Soundscape.SPOTS[i].id,place])

	# Beds at real places in the Reach.
	var meadow: Vector2 = Places.OPEN
	var places := {
		"the font":map.font_point(),
		"the north shore":marked(map.dens,"name","ShingleCrabs"),
		"the lagoon":sound.lagoon,
		"Moonpool's beach":marked(map.regions,"region","moonpool"),
		"the east meadow":meadow,
		"the Wend bank":Vector2(2013,3768),
		"the Aroo bank":Vector2(1854,5576),
		"the east frontier":marked(map.regions,"region","frontier_e"),
		"North Farms":marked(map.regions,"region","north_farms"),
		"North Beach, 190 m from the pier":marked(map.dens,"name","NorthTide188"),
	}
	var g := {}
	for name in places:
		g[name] = sound.bed_gains(places[name])
		print("  beds at %s %s: %s, region %s, sea %.1f m" % [name,places[name],g[name],map.region_at(places[name]),sound.sea_distance(places[name])])
	check(sound.lagoon.is_finite(),"the lagoon's centre marker is found")
	check(g["the font"].bed_town>.9 and g["the font"].bed_coast<.05,"the font: town bed, no surf")
	for name in ["tavern step","notice board","yard middle","fire south","well","market stall"]:
		check(sound.bed_gains(spot(name)).bed_town>.9,"Pebblewick, the %s: town bed" % name)
	check(g["the north shore"].bed_coast>.9 and g["the north shore"].bed_town<.05,"the north shore: surf leads")
	check(g["the lagoon"].bed_coast<g["the north shore"].bed_coast*.5,"the lagoon is sheltered: surf drops")
	check(g["Moonpool's beach"].bed_coast<.01,"Moonpool's beach: no surf on still water")
	check(g["the east meadow"].bed_country>.99,"the meadow east of Pebblewick: open country")
	check(g["the Wend bank"].bed_country>.99 and g["the Wend bank"].bed_coast<.01,"the Wend brings no surf")
	check(g["the Aroo bank"].bed_country>.99 and g["the Aroo bank"].bed_coast<.01,"the Aroo brings no surf")
	for name in ["the Wend bank","the Aroo bank","Moonpool's beach"]:
		check(scene.motion.clear_spot(places[name]) and near_water(places[name],16),"%s is dry ground beside water" % name)
	check(g["the east frontier"].bed_country>.99 and sound.zones(places["the east frontier"]).forest==1.0,"the east frontier: forest")
	check(g["North Farms"].bed_country>.99,"North Farms: open country")
	check(g["North Beach, 190 m from the pier"].bed_town<.01,"North Beach: the town is left behind")
	var quay := spot("pier end")
	check(map.region_at(quay)=="netting" and sound.sea_distance(quay)<8 and scene.motion.clear_spot(quay),"the West Pier's end is over the harbour water")
	var harbour: Dictionary = sound.bed_gains(quay)
	print("  beds on the pier %s: %s" % [quay,harbour])
	check(harbour.bed_coast>.9 and harbour.bed_town>.1,"the West Pier: surf with the town behind it")

	# Surfaces from the painted ground.
	var cobbles := ground_near(map.font_point(),Ground.COBBLES,40)
	var deck := ground_near(marked(map.regions,"region","netting"),Ground.DECK,30)
	check(cobbles.is_finite() and sound.surface(cobbles)=="stone","cobbles ring as stone")
	check(deck.is_finite() and sound.surface(deck)=="wood","the West Pier's boards sound as wood")
	check(sound.surface(meadow)=="grass","the meadow is soft ground")
	idle(120)

	# Across the cobbled green. It is the only paving in Pebblewick: the lanes
	# are earth and stay soft.
	arrive(Vector2(1431,3935),"the west side of the green")
	var mark: int = sound.frame
	walk(Vector2(1453,3944))
	var walked := since(mark)
	print("across the green: ",walked.count("step_stone")," stone, ",walked.count("step_grass")," grass, ",walked.count("step_wood")," wood")
	check(walked.count("step_stone")>=6,"the cobbled green gives stone footfalls")

	# Rats in the malt yard: swing, hit and the rat's voice by kind.
	var rats: Array = scene.fight.actors.filter(func(s): return s.definition.get("kind","")=="rat")
	rats.sort_custom(func(a,b): return a.habitat.distance_to(scene.motion.START)<b.habitat.distance_to(scene.motion.START))
	rats = rats.filter(func(s): return s.habitat.distance_to(rats[0].habitat)<6)
	mark = sound.frame
	arrive(rats[0].home,"the malt yard")
	var hunt_mark := mark
	for rat in rats:
		var before: int = sound.frame
		hunt(rat)
		print("  rat health ",rat.health," heard ",voiced(since(before)))
		scene.interact()
	var heard := since(hunt_mark)
	print("rat hunt: ",voiced(heard))
	check(heard.count("rat_die")==rats.size(),"%d rats, %d death squeaks" % [rats.size(),heard.count("rat_die")])
	check(heard.count("strike")>=rats.size() and not heard.has("hit"),"each kill is heard as a blade going in")
	check(heard.count("swing")+heard.count("miss")>=rats.size(),"each attack swings")
	check(not heard.has("bristle_die") and not heard.has("bristle_stir"),"rats never sound like bristlebacks")
	# The swing first, then the blow as the blade comes round (blows.gd LANDS).
	var struck: Array = sound.trace.filter(func(t): return t[0]>hunt_mark and t[1]=="strike")
	var late: Array = struck.map(func(b): return b[0]-sound.trace.filter(func(t): return t[1]=="swing" and t[0]<=b[0])[-1][0])
	check(struck.size()>0 and late.all(func(n): return n in [7,8]),"each blow follows its swing as the blade does: %s steps" % [late])
	# And is the louder of the two by far. Every file is as loud as the next, so
	# what counts is its volume and how near it is.
	for b in struck:
		var swung: Array = sound.trace.filter(func(t): return t[1]=="swing" and t[0]<=b[0])[-1]
		var ear: Vector3 = swung[2]+Vector3.UP*.5     # soundscape.gd resolve, place_listener
		check(loudness(b,ear)>loudness(swung,ear)+4,"a blow stands out from its swing: %.1f dB against %.1f" % [loudness(b,ear),loudness(swung,ear)])

	# A mill rat from the burrow by the grain sheds has the rats' voice.
	var burrow := marked(map.dens,"name","EastMillBurrow")
	var millers: Array = scene.fight.actors.filter(func(s): return s.definition.get("kind","")=="mill_rat" and s.habitat.distance_to(burrow)<1)
	check(millers.size()==1,"one mill rat in the burrow")
	mark = sound.frame
	var felled := hunt(millers[0],true)
	heard = since(mark)
	print("mill rat: ",voiced(heard))
	check(felled and heard.count("rat_hurt")>=1 and heard.count("rat_die")==1,"a mill rat squeals when struck and when it falls")
	scene.reset(false)      # away from its neighbours, who have woken
	idle(80)

	# A minute in the Fighter's Yard: the hammer at the anvil.
	arrive(spot("yard middle"),"the Fighter's Yard")
	mark = sound.frame
	await minute()
	heard = since(mark)
	print("a minute in the Fighter's Yard: ",heard.count("bird")," birds, ",heard.count("town_hammer")," hammer, ",heard.count("town_creak")," creaks")
	check(heard.count("town_hammer")>=2,"the hammer is heard in the Fighter's Yard")
	check(heard.count("bird")<=2,"birds thin out in town")
	var hour: float = scene.clock.hour
	scene.clock.hour = 23.0
	idle(180)
	mark = sound.frame
	await minute()
	check(not since(mark).has("town_hammer"),"nobody hammers at eleven at night")
	scene.clock.hour = hour

	# Satchel, ledger and a conversation with Sella.
	mark = sound.frame
	scene.open_bag()
	idle(2)
	scene.open_bag()
	idle(2)
	scene.open_bag(true)
	idle(2)
	scene.open_bag(true)
	idle(2)
	heard = since(mark)
	print("satchel and ledger: ",heard)
	check(heard==["ui_satchel","ui_satchel","ui_ledger_open","ui_ledger_close"],"satchel and ledger sounds")
	arrive(scene.motion.resume(Residents.PEOPLE["care"].place+Vector2(0,-1.2)),"Sella by the font")
	mark = sound.frame
	scene.converse("care")
	idle(2)
	check(since(mark).has("ui_page"),"a conversation opens with a page")
	scene.talk.hide()
	idle(2)

	# A minute by the font: the square's sign, no hammer, few birds.
	mark = sound.frame
	await minute()
	heard = since(mark)
	print("a minute by the font: ",heard.count("bird")," birds, ",heard.count("town_hammer")," hammer, ",heard.count("town_creak")," creaks")
	check(heard.count("town_creak")>=1 and heard.count("town_hammer")==0,"by the font: a sign creaks, no hammer")

	# A lesson completes in solo play: the ledger's own line in the log.
	var book = scene.book
	var rank: int = book.level("Endurance")
	book.debt = 0
	book.exhausted = ""
	book.materials["Endurance"] = rank+3
	book.starts["Endurance"] = rank
	book.focus = "Endurance"
	mark = sound.frame
	book.learn({},Training.threshold(rank+1)-int(book.lessons["Endurance"]))
	idle(2)
	check(scene.fight.events.has("Endurance lesson completed.") and since(mark).count("lesson")==1,"one soft cue when a lesson completes")
	# Online, the server's line arrives the same way (shared.gd calls
	# fight.log_event); the same line twice in a row is still two lessons.
	mark = sound.frame
	scene.fight.log_event("Poise lesson completed.")
	idle(30)
	scene.fight.log_event("Poise lesson completed.")
	idle(2)
	scene.fight.log_event("Hale has nothing more to teach you.")
	idle(2)
	check(since(mark).count("lesson")==2,"a lesson line from the server cues too, once per line")

	# Self-care: the care loop swells and fades.
	book.profession = "Healer"
	book.stone = true
	scene.fight.player.health = 60
	mark = sound.frame
	scene.fight.care.self_care(book,true)
	idle(30)
	check(since(mark).has("care") and sound.care.playing and sound.care.gain>.9,"care loop plays while mending")
	scene.fight.care.release()
	idle(90)
	check(since(mark).has("care_end") and not sound.care.playing,"care loop fades out when the glow ends")

	# A Healer giving their own Health (0.64): a heartbeat for each the server
	# counts, louder as they grow pale, softer for whoever has it, and nothing
	# for anybody else. None of it is the sound of being hurt.
	var p = scene.fight.player
	mark = sound.frame
	for i in 5:
		p.health = 60-i*5
		p.giving = .24
		p.beats += 1
		idle(12)
	check(since(mark).count("heart")==5,"a heartbeat for each (%d)" % since(mark).count("heart"))
	check(not since(mark).has("hit") and not since(mark).has("glance"),"and no blow with it")
	p.giving = 0
	idle(30)
	check(since(mark).count("heart")==5,"silent once they let go")
	var giver := {"state":preload("res://player.gd").new()}
	giver.state.health = 50
	for mine in [true,false]:
		sound.traveller(scene.hero,giver.state,false)
		idle(1)
		mark = sound.frame-1
		giver.state.giving = .24
		giver.state.for_me = mine
		giver.state.beats += 1
		sound.traveller(scene.hero,giver.state,false)
		check(int(since(mark).has("heart"))==int(mine),"from somebody else it is heard by whoever has it" if mine else "and by nobody else")
		giver.state.giving = 0
	idle(4)

	# An ember in the hand is silent, and so is the lighthouse, until something
	# is being lit there (0.62).
	mark = sound.frame
	scene.hold_out(true)
	idle(240)
	check(not since(mark).has("care") and not since(mark).has("warm_spot"),"an ember in the hand is silent")
	var stood: Vector2 = scene.motion.point
	scene.motion.ensure_at(scene.glass.centre)
	scene.motion.point = scene.glass.centre+Vector2(.4,.2)
	idle(120)
	mark = sound.frame
	scene.set_glass([1.0,180.0,180.0,.2,0.0,0.0])
	idle(120)
	check(not since(mark).has("warm_spot"),"light on the floor alone makes no sound")
	scene.set_glass([1.0,180.0,180.0,.2,.4,0.0])
	idle(240)
	check(since(mark).has("warm_spot") and sound.warm_spot.playing and sound.warm_spot.gain>.6,"the warm spot hums while a coal is being lit")
	check(sound.warm_spot.volume_db<sound.library.care.volume_db-8,"and far more quietly than mending does")
	scene.motion.point = scene.glass.centre+Vector2(0,-12)
	idle(240)
	check(since(mark).has("warm_spot_end") and not sound.warm_spot.playing,"and isn’t heard outside")
	scene.set_glass([])
	scene.motion.point = stood
	idle(120)

	# Untraining (0.40): Ommet unpicks every lesson and the font calls you
	# home. Nothing chimes, nothing falls, no footfalls from the jump.
	book.glints = 1000
	scene.fight.player.health = 100
	var U: Dictionary = Training.UNTRAINING
	mark = sound.frame
	Services.unpick(book,"unlearn")
	var done: Dictionary = Services.unpick(book,"unlearn confirm")
	idle(60)
	heard = since(mark)
	print("untraining: ",done.get("message","")==U.done," heard ",heard)
	check(done.get("message","")==U.done and scene.motion.point==scene.motion.START,"unpicked and home at the font")
	check(not heard.has("lesson") and not heard.has("fall") and not heard.any(func(id): return id.begins_with("step")),"untraining plays no lesson, fall or footfall")
	book.profession = "Healer"

	# A bristleback: it stirs as you come, bites, the hero is struck and
	# (starting weak) falls. Walking up steers, so blows are traded too.
	scene.fight.player.health = 30
	var beast = Places.first_beast(scene.fight)
	mark = sound.frame
	walk(scene.motion.resume(beast.home+Vector2(-3.6,0)))
	for i in 2400:
		tick(Vector2.ZERO,false)
		if scene.fight.player.health<=0 or beast.health<=0:
			break
	idle(10)
	heard = since(mark)
	print("bristleback: ",voiced(heard))
	check(heard.has("bristle_stir"),"bristleback stirs with a hiss")
	check(heard.count("bristle_bite")>=2,"bites are voiced")
	check(heard.has("hit") or heard.has("glance"),"bites land or are evaded audibly")
	check(heard.count("fall")+heard.count("bristle_die")==1,"the fight ends with one fall or one groan")
	check(not heard.has("rat_hurt") and not heard.has("rat_die"),"a bristleback never squeaks")

	# Raising (0.40): first a Healer who cannot reach (the "nearly" lines:
	# Healers raising together), then the hand that completes it.
	if scene.fight.player.health>0:
		scene.fight.player.health = 0
		idle(10)
	mark = sound.frame
	scene.fight.log_event(Training.RAISING.wait)
	idle(30)
	check(not since(mark).has("raise"),"nothing rises while a fall is beyond reach")
	scene.fight.player.health = 20
	scene.fight.player.glow()
	idle(3)
	check(since(mark).count("raise")==1,"rising while the glow is on plays the raise once")
	scene.reset(false)
	idle(80)

	# Out along the West Pier: wood underfoot, and the ropes creak.
	arrive(marked(map.regions,"region","netting"),"the foot of the pier")
	mark = sound.frame
	arrive(quay,"the pier's end")
	heard = since(mark)
	print("along the pier: ",heard.count("step_wood")," wood, ",heard.count("step_grass")," grass, ",heard.count("step_stone")," stone")
	check(heard.count("step_wood")>=3,"the West Pier gives wooden footfalls")
	mark = sound.frame
	await minute()
	heard = since(mark)
	print("a minute at the pier's end: ",heard.count("bird")," birds, ",heard.count("town_hammer")," hammer, ",heard.count("town_creak")," creaks")
	check(heard.count("town_creak")>=1 and heard.count("town_hammer")==0,"at the pier's end: ropes creak, no hammer")
	check(sound.beds.bed_coast.gain>.9,"and the surf has come up")

	# Into the Wickless: the wind stays at the mouth and no bird calls in the
	# rock. The rock overhead comes from the client's own picture of the cave.
	arrive(marked(map.regions,"region","wickless"),"the path by the Wickless")
	idle(120)
	check(sound.beds.bed_country.gain>.9,"open wind outside the Wickless")
	var far: Array = Cave.ROOMS.back()
	arrive(CAVE+Vector2(far[0],-far[1]),"the Wickless' far chamber")
	await overhead(1.0)
	check(scene.light.shelter==1.0,"there is rock overhead")
	idle(180)
	mark = sound.frame
	await minute()
	heard = since(mark)
	var loudest := 0.0
	for id in sound.beds:
		loudest = maxf(loudest,sound.beds[id].gain)
	print("a minute in the Wickless: ",heard.count("bird")," birds, loudest bed %.2f" % loudest)
	check(loudest<.15,"the wind is left at the cave's mouth")
	check(not heard.has("bird"),"no bird calls inside the rock")
	arrive(marked(map.regions,"region","wickless"),"the path by the Wickless again")
	print("  rock overhead on stepping out %.2f" % scene.light.shelter)
	await overhead(0.0)
	check(scene.light.shelter==0.0,"and the sky is overhead again")

	# Open country, 210 m east of the font.
	arrive(meadow,"the meadow")
	mark = sound.frame
	arrive(meadow+Vector2(0,20),"and on through it")
	var steps: Array = sound.trace.filter(func(t): return t[0]>mark and t[1]=="step_grass").map(func(t): return t[0])
	var gaps := []
	for i in range(1,steps.size()):
		gaps.append(steps[i]-steps[i-1])
	print("frames between grass footfalls ",gaps)
	check(gaps.size()>2 and gaps.min()>=12 and gaps.max()<=40,"footfalls are evenly spaced")

	# A minute in the meadow: birds, no surf, no town.
	mark = sound.frame
	await minute()
	heard = since(mark)
	print("a minute in the meadow: ",heard.count("bird")," birds")
	check(heard.count("bird")>=1 and heard.count("bird")<=14 and heard.count("town_hammer")==0,"sparse birds in the fields")
	check(sound.beds.bed_coast.gain<.01 and sound.beds.bed_country.gain>.95,"the beds have settled on open country")
	await breaking()
	print("Trace failures ",failures)
	scene.free()
	quit(failures)
