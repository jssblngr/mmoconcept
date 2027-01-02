extends Node

# Client-only sound for Thrice Owed. Added once as a child of the Clearing
# scene (coast.tscn). It reads res://audio/sounds.json, watches what the scene
# already shows (positions, stride, swings, creature flashes, the care glow,
# the satchel and ledger, the message log) and plays what it sees. It never
# writes game state, draws from no game random stream and sends nothing over
# the network, so gameplay, saves and the protocol do not depend on it. On a
# dedicated server, in headless runs and with the Dummy audio driver it
# removes itself.
#
# Where you are comes from the Reach's own data, as the client already has it:
# the region markers (world/map.gd), the painted ground under your feet
# (cobbles, decks, grass, earth, sand), the water chart (sea.gd), Moonpool's
# centre marker and the villagers' named spots (data/routines.json).
#
# Keys: F8 sound on/off, F1 quieter, F2 louder, or the System window. The choice is
# kept in user://client.cfg under [sound]. docs/sound.md explains the palette.

const MANIFEST := "res://audio/sounds.json"
const Ground = preload("res://world/ground.gd")
const Content = preload("res://content.gd")
const Profile = preload("res://client/profile.gd")
const Moves = preload("res://moves.gd")
const Blows = preload("res://blows.gd")
# Regions (data/names.json) with a sound of their own; the rest is open
# country. Markers stand far apart in the Reach and the nearest one to a
# meadow can be a village 400 m away, so a settlement reaches only so far from
# its marker: [all of it within, none of it beyond], in metres.
const TOWN := {"square":[70.0,130.0]}
const HARBOUR := {"netting":[45.0,90.0]}
const FOREST := ["frontier_e","frontier_ne","frontier_se"]
# Surf: full within SURF_NEAR metres of water the ocean reaches, gone by
# SURF_FAR. The chart's openness is above OCEAN only on such water.
const SURF_NEAR := 16.0
const SURF_FAR := 48.0
const OCEAN := .02
# Fewer birds call inside this ring round Moonpool's centre marker.
const LAGOON_RING := 34.0
# Occasional sounds tied to a place: a hammer at the anvil in the Fighter's
# Yard, a sign creaking by the font, ropes and boats creaking at the West
# Pier. The place is a villagers' spot (data/routines.json) or the middle of
# a region's markers. every: seconds between bursts; burst: strikes per
# burst; hours: when it is heard, if not always (Orla and Hale leave the
# anvil in the evening).
const SPOTS := [
	{"id":"town_hammer","spot":"anvil","range":40.0,"hours":[6.0,19.0],"every":[22.0,50.0],"burst":[2,4],"gap":[.55,.8]},
	{"id":"town_creak","region":"square","range":26.0,"every":[8.0,20.0],"burst":[1,1],"gap":[0,0]},
	{"id":"town_creak","spot":"pier middle","range":30.0,"every":[8.0,20.0],"burst":[1,1],"gap":[0,0]},
]
# Creature voices by kind (the "kind" of data/creatures.json, whatever the
# variant or its display name). Small creatures squeal when struck and when
# they fall; the large ones hiss when they notice you, snarl as they lunge
# and groan as they fall. Bears are recordings of bears. Those with nothing
# beside them have no voice that fits in the library, only the blows: better
# silent than wrong. Every kind is listed, so that a new one is noticed
# (audio/trace.gd).
const VOICES := {
	"rat":{"hurt":"rat_hurt","die":"rat_die"},
	"mill_rat":{"hurt":"rat_hurt","die":"rat_die"},
	"hare":{"hurt":"rat_hurt","die":"rat_die"},
	"stoat":{"hurt":"rat_hurt","die":"rat_die"},
	"crab":{},
	"strider":{"stir":"bristle_stir","bite":"bristle_bite","die":"bristle_die"},
	"bristleback":{"stir":"bristle_stir","bite":"bristle_bite","die":"bristle_die"},
	"hound":{"stir":"bristle_stir","bite":"bristle_bite","die":"bristle_die"},
	"mossback":{"stir":"bristle_stir","bite":"bristle_bite","die":"bristle_die"},
	"wolf":{"stir":"bristle_stir","bite":"bristle_bite","die":"bristle_die"},
	"bear":{"stir":"bear_growl","bite":"bear_growl","die":"bear_die"},
	"fox":{"hurt":"rat_hurt","die":"rat_die"},
	"marmot":{"hurt":"rat_hurt","die":"rat_die"},
	"lynx":{"stir":"bristle_stir","bite":"bristle_bite","die":"bristle_die"},
	"gulon":{"stir":"bear_growl","bite":"bristle_bite","die":"bristle_die"},
	"beetle":{},"newt":{},"grafted":{},
	"redjaw":{},"boar":{},"deer":{},"moose":{},"seal":{},"toad":{},
	"grouse":{},"piper":{},"gull":{},"heron":{},"wisp":{},
	"caribou":{},"loon":{},"beaver":{},"otter":{},"camp_jay":{},
	# From the loggers' tales (tall_tales.gd)
	"slantback":{"stir":"bear_growl","bite":"bristle_bite","die":"bear_die"},
	"candle_moth":{},"sorry":{},
	"bailiff":{"stir":"bear_growl","bite":"bear_growl","die":"bear_die"},
}
# Log lines (fight.log_event, solo and from the server) that carry a cue.
const LESSON_LINE := " lesson completed."
# Stride phase at which a foot lands (walk and run clips share phase).
const FOOTFALLS := [0.0, 0.5]

# The weather (0.59), made by tools/weather_sounds.py (steps in puddles by
# tools/puddle_sounds.py) and not in the manifest:
# [files, loudness, how far a pitch may wander, kind].
const WEATHER := {
	"bed_rain":[["bed_rain"],-17.0,0.0,"bed"],
	"bed_blow":[["bed_blow"],-19.0,0.0,"bed"],
	"step_snow":[["step_snow_1","step_snow_2","step_snow_3","step_snow_4"],-22.0,1.2,"step"],
	"step_wet":[["step_wet_1","step_wet_2","step_wet_3","step_wet_4","step_wet_5","step_wet_6"],-21.0,1.0,"step"],
	"thunder_near":[["thunder_near_1","thunder_near_2"],-5.0,1.0,"spot"],
	"thunder_far":[["thunder_far_1","thunder_far_2","thunder_far_3"],-9.0,1.5,"spot"],
	"ice_groan":[["ice_groan_1","ice_groan_2","ice_groan_3"],-16.0,1.5,"place"],
	"ice_crack":[["ice_crack_1","ice_crack_2","ice_crack_3","ice_crack_4"],-14.0,2.0,"place"],
	"ice_break":[["ice_break"],-13.0,0.0,"place"],
	# Something on bark, above (tools/bark_sounds.py).
	"patter":[["patter_1","patter_2","patter_3"],-11.0,1.2,"place"],
	"scrape":[["scrape_1","scrape_2","scrape_3"],-17.0,1.0,"place"],
	# The Upper Lakes (tools/lake_sounds.py).
	"loon_wail":[["loon_wail_1","loon_wail_2","loon_wail_3"],-15.0,.7,"place"],
	"loon_wail_far":[["loon_wail_far_1","loon_wail_far_2","loon_wail_far_3"],-15.0,.7,"place"],
	"loon_laugh":[["loon_laugh_1","loon_laugh_2"],-17.0,.8,"place"],
	"loon_laugh_far":[["loon_laugh_far_1","loon_laugh_far_2"],-17.0,.8,"place"],
	"slap":[["slap_1","slap_2"],-9.0,1.0,"place"],
	"jay":[["jay_1","jay_2","jay_3"],-20.0,1.5,"place"],
	# Somebody who would rather not be heard (tools/weeping_sounds.py).
	"weep":[["weep_1","weep_2","weep_3","weep_4"],-19.0,.3,"place"],
}
# A Healer giving their own Health (0.68, care.gd): a heartbeat for every so much
# of it that goes, made by tools/heart_sound.py. They hear it themselves, louder
# as they grow pale, and whoever they give to hears it softer. Nobody else does.
const HEART := [["heart_1","heart_2"],-15.0,.35,"voice"]
const HEARTS := [-5.0,3.0,-7.0]     # dB: in full health, near the end, and for the other
const UNDER := .1                   # what is left of the ember’s hum beneath it, itself a slow, low beat
const CLOSE := 700.0        # metres within which thunder cracks before it rolls
# A lake's ice before it goes. The server's words start it (weather.gd GROANS and
# CRACKS): only it knows. [seconds it goes on for, between one sound and the next]
const Weather = preload("res://weather.gd")
const ICE := [[],[260.0,6.0,15.0],[90.0,.7,2.8]]
const SNOWY := 2.0          # centimetres underfoot from which a step creaks

# audio/trace.gd sets this to run headless and record every trigger.
static var force := false

const Hum = preload("res://audio/hum.gd")
const Wild = preload("res://wild.gd")
const Pose = preload("res://pose.gd")
const Dragged = preload("res://dragged.gd")
const Deep = preload("res://deep.gd")
var coast
var map
var library := {}
var rng := RandomNumberGenerator.new()
var listener: AudioListener3D
var voices: Array[AudioStreamPlayer3D] = []
var flats: Array[AudioStreamPlayer] = []
var beds := {}
var care: Hum
var warm_spot: Hum
var afar: Hum               # a light that hums (wild.gd hums)
var somebody: Hum            # a person humming to himself (murmurs.gd)
var hums := [null,0.0]       # who, and for how much longer
var volume_db := 0.0
var muted := false
var trace: Array = []
var frame := 0
var settle := 1.5
var bird_clock := 3.0
var spot_clocks: Array = []
var spot_places: Array = []
var bursts: Array = []
var last_pick := {}
var lagoon := Vector2.INF
var zone_clock := 0.0
var zone := {"coast":0.0,"town":0.0,"harbour":0.0,"forest":0.0,"lagoon":0.0}

# What was seen last step, to notice changes.
var fight_id := 0
var book_id := 0
var heard: Array = []
var heard_time := 0.0
var walkers := {}
var animals := {}
var swings := []
var blows := []          # blades on their way round to a creature
var bites := []
var pages_open := {}      # the windows that are open -> the page each shows (windows.gd)
var talking := false
var leaf := -1                # where the book they read lies open, or -1 (open_book.gd)
var anchor := Vector2.ZERO
var was_online := false
var ice := 0             # 1 groaning, 2 cracking
var ice_left := 0.0
var ice_clock := 0.0

static func audible() -> bool:
	if OS.has_feature("dedicated_server") or OS.has_feature("server_package") or "server" in OS.get_cmdline_user_args():
		return false
	if force:
		return true
	return DisplayServer.get_name()!="headless" and AudioServer.get_driver_name()!="Dummy"

func _ready():
	coast = get_parent()
	set_physics_process(false)
	set_process(false)
	if not audible() or not coast or not ("fight" in coast and "hero" in coast):
		queue_free()
		return
	if coast.is_node_ready():
		start()
	else:
		coast.ready.connect(start,CONNECT_ONE_SHOT)

func start():
	if coast.net and coast.net.name=="Host":
		queue_free()
		return
	library = load_library()
	if library.is_empty():
		queue_free()
		return
	rng.randomize()
	map = coast.motion.map
	for site in map.sites:
		if site.site=="lagoon" and site.part=="centre":
			lagoon = site.at
	listener = AudioListener3D.new()
	add_child(listener)
	listener.make_current()
	for i in 18:
		var voice := AudioStreamPlayer3D.new()
		voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		voice.unit_size = 5.0
		voice.max_distance = 48.0
		voice.panning_strength = .6
		voice.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		add_child(voice)
		voices.append(voice)
	for i in 6:
		var flat := AudioStreamPlayer.new()
		add_child(flat)
		flats.append(flat)
	for id in ["bed_country","bed_coast","bed_town","bed_rain","bed_blow"]:
		if library.has(id):
			var bed := AudioStreamPlayer.new()
			bed.stream = library[id].streams[0]
			bed.volume_db = -80
			add_child(bed)
			bed.play(rng.randf()*bed.stream.get_length())
			beds[id] = {"player":bed,"gain":0.0}
	if library.has("care"):
		care = Hum.new()
		care.voice(library.care)
		add_child(care)
		warm_spot = Hum.new()
		warm_spot.voice(library.care,6.0,.84,16.0)
		warm_spot.rises = 2.5
		warm_spot.fades = 2.0
		add_child(warm_spot)
		afar = Hum.new()
		afar.voice(library.care,5.0,.84,22.0)
		afar.rises = 1.5
		afar.fades = 1.5
		add_child(afar)
		somebody = Hum.new()
		somebody.voice(library.care,9.0,1.35,14.0)
		somebody.rises = .9
		somebody.fades = .25
		add_child(somebody)
	for spot in SPOTS:
		spot_clocks.append(rng.randf_range(spot.every[0]*.3,spot.every[1]))
		spot_places.append(place_of(spot))
	load_prefs()
	baseline()
	set_physics_process(true)
	set_process(true)

static func load_library() -> Dictionary:
	var found := {}
	if not ResourceLoader.exists(MANIFEST):
		return found
	var manifest = load(MANIFEST)
	var data = manifest.data if manifest is JSON else null
	if not data is Dictionary:
		return found
	for entry in data.get("sounds",[]):
		var streams := []
		for path in entry.files:
			var stream = load(path)
			if stream is AudioStreamOggVorbis:
				stream.loop = bool(entry.loop)
				streams.append(stream)
		if streams:
			found[entry.id] = {"streams":streams,"volume_db":float(entry.volume_db),
				"pitch":float(entry.pitch_semitones),"kind":entry.kind,"loop":entry.loop,"describe":entry.describe}
	var hearts := HEART[0].map(func(n): return load("res://audio/%s.ogg" % n))
	found["heart"] = {"streams":hearts,"volume_db":HEART[1],"pitch":HEART[2],"kind":HEART[3],"loop":false,"describe":"Made by tools/heart_sound.py."}
	for id in WEATHER:
		var made: Array = WEATHER[id]
		var streams := []
		for name_ in made[0]:
			var stream = load("res://audio/weather/%s.ogg" % name_)
			if stream is AudioStreamOggVorbis:
				stream.loop = made[3]=="bed"
				streams.append(stream)
		if streams:
			found[id] = {"streams":streams,"volume_db":made[1],"pitch":made[2],"kind":made[3],"loop":made[3]=="bed","describe":"Made by tools/weather_sounds.py."}
	return found

# ------------------------------------------------------------ playback

# tone: how much higher or lower than recorded.
func play(id: String, where = null, gain_db := 0.0, tone := 1.0):
	trace.append([frame,id,where])
	if force and OS.is_stdout_verbose():
		print("sound ",frame," ",id," ",where)
	var entry = library.get(id)
	if not entry:
		return
	var count: int = entry.streams.size()
	var pick := rng.randi()%count
	if count>1 and pick==last_pick.get(id,-1):
		pick = (pick+1+rng.randi()%(count-1))%count
	last_pick[id] = pick
	var player
	if where==null:
		player = pick_player(flats)
	else:
		player = pick_player(voices)
		player.global_position = where
	player.stream = entry.streams[pick]
	player.volume_db = entry.volume_db+gain_db
	player.pitch_scale = pow(2.0,rng.randf_range(-entry.pitch,entry.pitch)/12.0)*tone
	player.play()

func pick_player(pool: Array):
	var best = pool[0]
	for p in pool:
		if not p.playing:
			return p
		if p.get_playback_position()>best.get_playback_position():
			best = p
	return best

# The hold of a ship has a floor of its own, metres above the bed of the sea.
func at(p: Vector2, height := .4) -> Vector3:
	return (coast.voyage if coast.voyage else coast.land).at(p.x,p.y,height)

# ------------------------------------------------------------ where am I

# Where a place sound comes from, or nowhere if the map no longer has it.
func place_of(spot: Dictionary) -> Vector2:
	if spot.has("region"):
		return middle(spot.region)
	return Content.data("routines").spots.get(spot.spot,{}).get("at",Vector2.INF)

# The middle of a region's markers, or nowhere if the region has none.
func middle(region: String) -> Vector2:
	var sum := Vector2.ZERO
	var count := 0
	for r in map.regions:
		if r.region==region:
			sum += r.at
			count += 1
	return sum/count if count else Vector2.INF

# Footfalls follow the painted ground: cobbles ring as stone, bridges, piers
# and other decks as wood, everything soft (grass, earth, sand) as grass.
func surface(p: Vector2) -> String:
	if coast.motion.underfoot(p,coast.motion.storey).x>=SNOWY:
		return "snow"
	if map.on_boards(p):
		return "wood"
	if coast.get("skies") and coast.skies.puddle_at(p,coast.motion.storey)>0:
		return "wet"
	match map.kind_at(p):
		Ground.COBBLES: return "stone"
		Ground.DECK: return "wood"
	return "grass"

# Metres to the nearest water the ocean reaches, up to SURF_FAR. Rivers,
# ponds and Moonpool bring no surf.
func sea_distance(p: Vector2) -> float:
	var best := INF
	for k in 12:
		var dir := Vector2.from_angle(TAU*k/12)
		var r := 2.0
		while r<=SURF_FAR and r<best:
			var water: Vector4 = coast.sea.chart_at(p+dir*r)
			if water.z>0 and water.w>OCEAN:
				best = r
				break
			r += 2.0
	return best

# 0..1: how far inside the nearest of these places p is.
func within(p: Vector2,places: Dictionary) -> float:
	var most := 0.0
	for r in map.regions:
		if places.has(r.region):
			var reach: Array = places[r.region]
			most = maxf(most,1.0-smoothstep(reach[0],reach[1],p.distance_to(r.at)))
	return most

# 0..1 weights for where the listener is. The town and harbour fade with
# distance from their markers, the surf with distance from the sea; forest is
# the nearest region marker's; the lagoon comes from its centre marker.
func zones(p: Vector2) -> Dictionary:
	var harbour := within(p,HARBOUR)
	var pool := 1.0-smoothstep(LAGOON_RING*.6,LAGOON_RING,p.distance_to(lagoon)) if lagoon.is_finite() else 0.0
	return {"coast":1.0-smoothstep(SURF_NEAR,SURF_FAR,sea_distance(p)),"town":maxf(within(p,TOWN),.6*harbour),
		"harbour":harbour,"forest":1.0 if map.region_at(p) in FOREST else 0.0,"lagoon":pool}

static func gains_for(z: Dictionary) -> Dictionary:
	return {"bed_coast":z.coast,"bed_town":z.town*(1.0-.5*z.coast),
		"bed_country":(1.0-z.town)*(1.0-.65*z.coast)}

func bed_gains(p: Vector2) -> Dictionary:
	return muffled(weathered(gains_for(zones(p))))

# Rain over everything, a harder wind in a storm, and the hush of falling snow.
# Under a roof the rain is still heard on it.
func weathered(gains: Dictionary) -> Dictionary:
	var skies = coast.get("skies")
	var rain := 0.0
	var snow := 0.0
	if skies:
		rain = skies.fall*(1.0-skies.white)
		snow = skies.fall*skies.white
	gains.bed_rain = pow(rain,.7)*(lerpf(.4,1.0,skies.open) if skies else 1.0)
	gains.bed_blow = smoothstep(.35,.95,maxf(rain,snow))*(lerpf(.3,1.0,skies.open) if skies else 1.0)
	gains.bed_country *= 1.0-.5*snow
	# Deep in the Blackspruce there is nothing to hear but oneself.
	var hushed := Deep.hush(coast.motion.point)
	gains.bed_country *= 1.0-hushed
	gains.bed_blow *= 1.0-.8*hushed
	gains.bed_rain *= 1.0-.45*hushed
	return gains

# Thunder, when it gets here: less the farther off it struck, and less again
# through walls, below deck and under rock.
func thunder():
	if not coast.get("skies"):
		return
	for far in coast.skies.claps():
		var walls: float = 6.0*(1.0-coast.skies.open)+22.0*under_rock()+(7.0 if coast.motion.storey<0 else 0.0)
		play("thunder_near" if far<CLOSE else "thunder_far",null,-11.0*clampf((far-100.0)/2000.0,0,1)-walls)

# Under rock the open country is left at the mouth, and most of the sea on deck.
func muffled(gains: Dictionary) -> Dictionary:
	for id in gains:
		gains[id] *= 1.0-.9*under_rock()
		if coast.voyage and coast.voyage.ship:
			gains[id] *= 1.0-.65*coast.voyage.ship.closed
	return gains

# How much rock is over the listener, 0 to 1.
func under_rock() -> float:
	return coast.light.shelter if coast.light else 0.0

# ------------------------------------------------------------ watching

func travellers() -> Array:
	var list := [[coast.hero,coast.fight.player]]
	if coast.net and coast.net.get("others"):
		for actor in coast.net.others.values():
			if is_instance_valid(actor) and actor.visible:
				list.append([actor,actor.state])
	return list

func notice(s) -> Dictionary:
	return {"flash":s.flash,"lunge":s.lunge,"health":s.health,"alert":s.alert,"hidden":s.hidden,"pose":s.pose}

func baseline():
	var f = coast.fight
	fight_id = f.get_instance_id()
	animals.clear()
	for s in f.roster.list:
		animals[s.place] = notice(s)
	walkers.clear()
	for pair in travellers():
		remember(pair[0],pair[1])
	swings.clear()
	blows.clear()
	bites.clear()
	book_id = coast.book.get_instance_id()
	heard = f.events.duplicate()
	heard_time = f.message_time
	pages_open = open_pages()
	talking = coast.talk.visible
	anchor = coast.motion.point

func remember(actor, state):
	walkers[actor.get_instance_id()] = {"phase":actor.phase,"cooldown":state.cooldown,"health":state.health,
		"flash":state.flash,"mending":state.mending,"rise":0,"giving":state.giving,"beats":state.beats}

# Lines added to the message log since the last step. Solo play and the
# server both report through fight.log_event, which keeps the last three
# and restarts message_time; a restart with the same three lines still
# means one new line.
func new_lines(f) -> Array:
	var now: Array = f.events
	var fresh := []
	if now!=heard:
		var k: int = mini(heard.size(),now.size())
		while k>0 and heard.slice(heard.size()-k)!=now.slice(0,k):
			k -= 1
		fresh = now.slice(k)
	elif f.message_time>heard_time+.01 and now:
		fresh = [now[-1]]
	heard = now.duplicate()
	heard_time = f.message_time
	return fresh

func _physics_process(dt: float):
	observe(dt)

func _process(_dt: float):
	place_listener()

func place_listener():
	if listener and coast.camera:
		var focus: Vector3 = coast.centre_stage() if coast.hero.is_inside_tree() else coast.hero.position
		listener.global_transform = Transform3D(coast.camera.global_transform.basis,focus+Vector3.UP*1.6)

# Somewhere there is anything to hear: in the world, or at sea. Online whoever is at
# sea isn't in the shared world yet (voyage.gd), and until 0.114 heard nothing there.
func about() -> bool:
	return coast.net==null or coast.net.online or coast.voyage!=null

func observe(dt: float):
	frame += 1
	thunder()
	var f = coast.fight
	# The ship's while aboard, the world's once ashore (voyage.gd swaps them).
	map = coast.motion.map
	var point: Vector2 = coast.motion.point
	var online := about()
	# A new encounter (solo reset), a new traveller record, signing in or a
	# long jump (respawn, travel) re-reads everything without playing it.
	if f.get_instance_id()!=fight_id or coast.book.get_instance_id()!=book_id or online!=was_online or point.distance_to(anchor)>6:
		# A lake that throws somebody out is heard, though they are far off by then.
		if f.get_instance_id()==fight_id:
			ice_cues(new_lines(f))
		ice = 0
		baseline()
		settle = 1.0
	was_online = online
	anchor = point
	settle = maxf(0,settle-dt)
	zone_clock -= dt
	if zone_clock<=0:
		zone_clock = .25
		zone = zones(point)
	update_beds(dt)
	if not online:
		return
	log_cues(f)
	cracking(point,dt)
	creatures(f)
	drag_cues(dt)
	weeping()
	for pair in travellers():
		traveller(pair[0],pair[1],pair[0]==coast.hero)
	arrows(f)
	resolve(f)
	arrive(dt)
	interface()
	update_care(dt)
	birds(point,dt)
	spots(point,dt)
	loons(f,point)

func update_beds(dt: float):
	var gains := muffled(weathered(gains_for(zone)))
	for id in beds:
		var bed = beds[id]
		bed.gain = move_toward(bed.gain,gains[id],dt*.5)
		bed.player.volume_db = library[id].volume_db+linear_to_db(maxf(bed.gain,.0001))

# A string let go, and an arrow going into straw (archery.gd noise).
func arrows(f):
	if settle<=0:
		for sound in f.archery.noises:
			if sound[0]=="loose":
				play("miss",at(sound[1],1.1))
			else:
				play("hit",at(sound[1],1.1),-9.0)
	f.archery.noises.clear()

func creatures(f):
	# Only those that are up (0.48). One that has just come in sight makes no
	# sound for what it did before.
	var here := {}
	for s in f.roster.list:
		here[s.place] = true
		if not animals.has(s.place):
			animals[s.place] = notice(s)
			animals[s.place].hidden = true
	for place in animals.keys():
		if not here.has(place):
			animals.erase(place)
	for s in f.roster.list:
		var was: Dictionary = animals[s.place]
		var near: bool = not s.hidden and coast.motion.point.distance_to(s.point)<40
		if near and not was.hidden and settle<=0:
			var spot := at(s.point,.3)
			# By kind, not by name or variant: names live in data/names.json.
			var voice: Dictionary = VOICES.get(s.definition.get("kind",""),{})
			var cry: String = ""
			if s.health<=0 and was.health>0:
				cry = voice.get("die","")
			elif s.flash>was.flash+.05 and s.health>0:
				cry = voice.get("hurt","")
			if s.flash>was.flash+.05:
				# The blade is heard when it is seen to get there (blows.gd),
				# and the creature cries out then. An arrow is there already.
				var by: Dictionary = Blows.landing(coast,s)
				if by:
					blows.append({"in":by.wait,"at":meeting(by.from,s.point),"spot":spot,"cry":cry,"gain":(0.0 if by.who==coast.hero else -4.0)+Moves.tone(by.who)[1],"tone":Moves.tone(by.who)[0]})
					was.struck = frame
					was.by = by.who
					cry = ""
				else:
					play("hit",spot)
			if cry:
				play(cry,spot)
			if s.pose==Pose.CALL and was.get("pose",Pose.CALL)!=Pose.CALL and CALLS.has(s.definition.get("kind","")):
				play(CALLS[s.definition.kind],spot)
			if s.alert and not was.alert and voice.has("stir"):
				play(voice.stir,spot)
			if s.lunge>was.lunge+.1:
				if voice.has("bite"):
					play(voice.bite,spot)
				# Compare with the hero's flash before this step: in solo play
				# the bite resolves in the same step as the lunge.
				var hero: Dictionary = walkers.get(coast.hero.get_instance_id(),{})
				bites.append({"from":s.point,"until":frame+3,"flash":hero.get("flash",coast.fight.player.flash)})
		was.flash = s.flash
		was.lunge = s.lunge
		was.health = s.health
		was.alert = s.alert
		was.pose = s.pose
		was.hidden = s.hidden or not near

func traveller(actor, state, hero: bool):
	var key: int = actor.get_instance_id()
	if not walkers.has(key):
		remember(actor,state)
		return
	var was: Dictionary = walkers[key]
	var spot: Vector3 = actor.global_position+Vector3.UP*.3
	if settle<=0:
		# Footfalls: the stride phase passing a landing point.
		if state.health>0 and actor.speed>.45:
			for landing in FOOTFALLS:
				if crossed(was.phase,actor.phase,landing):
					var run := clampf((actor.speed-1.4)/4.5,0,1)
					var where: Vector2 = coast.motion.point if hero else actor.point
					play("step_"+surface(where),spot,lerpf(-3.0,1.0,run)+(0.0 if hero else -6.0))
		if state.cooldown>was.cooldown+.3:
			# What takes its time is heard on its way down, whatever it meets.
			var lag: float = Moves.Weapons.lag(state.weapon)
			if lag>0:
				swings.append({"actor":actor,"at":frame,"until":frame+roundi((lag-.17)*60),"slow":true})
			else:
				swings.append({"actor":actor,"at":frame,"until":frame+3})
		if state.flash>was.flash+.05:
			play("hit",spot,-2.0)
		if state.health<=0 and was.health>0:
			play("fall",spot,0.0 if hero else -3.0)
		if state.health>0 and was.health<=0:
			was.rise = frame
		if was.rise and frame-was.rise<20 and state.mending>0:
			play("raise",spot,0.0 if hero else -2.0)
			was.rise = 0
	was.phase = actor.phase
	was.cooldown = state.cooldown
	was.health = state.health
	was.flash = state.flash
	was.mending = state.mending
	if state.giving>0 and (was.giving<=0 or state.beats!=was.beats) and settle<=0 and (hero or state.for_me):
		var part := clampf(state.health/state.vitality,0,1)
		play("heart",actor.global_position+Vector3.UP,lerpf(HEARTS[1],HEARTS[0],part)+(0.0 if hero else HEARTS[2]))
	was.giving = state.giving
	was.beats = state.beats

static func crossed(before: float, after: float, landing: float) -> bool:
	if after>=before:
		return before<landing and landing<=after
	return landing>before or landing<=after   # wrapped past 1.0

# Where a blade and a creature meet: within arm's length, and at that height. At
# the creature's own feet a blow was lost under the swing, which is made beside
# the listener's ear (0.58).
func meeting(from: Vector2,to: Vector2) -> Vector3:
	return at(from.move_toward(to,1.0),1.0)

# Blades that have come round.
func arrive(dt: float):
	for blow in blows.duplicate():
		blow.in -= dt
		if blow.in<=0:
			play("strike",blow.at,blow.gain,blow.tone)
			if blow.cry:
				play(blow.cry,blow.spot)
			blows.erase(blow)

# A swing becomes "swing" (it met a creature this step or the next three) or
# "miss" (it met only air). Others are drawn a moment behind the creatures
# (companion.gd), so theirs may have met it a little before it is seen to start.
# A bite that draws no flash on the hero is evaded.
const BEHIND := 15
func resolve(f):
	for swing in swings.duplicate():
		var actor = swing.actor
		if not is_instance_valid(actor):
			swings.erase(swing)
			continue
		var loud: float = (0.0 if actor==coast.hero else -4.0)+Moves.tone(actor)[1]
		if swing.has("slow"):
			if frame>=swing.until:
				play("swing",actor.global_position+Vector3.UP*1.1,loud,Moves.tone(actor)[0])
				swings.erase(swing)
			continue
		var landed := false
		for i in animals:
			if animals[i].get("struck",-99)>=swing.at-(1 if actor==coast.hero else BEHIND) and is_same(animals[i].by,actor):
				landed = true
		if landed or frame>=swing.until:
			play("swing" if landed else "miss",actor.global_position+Vector3.UP*1.1,loud,Moves.tone(actor)[0])
			swings.erase(swing)
	for bite in bites.duplicate():
		if f.player.flash>bite.flash+.05:
			bites.erase(bite)
		elif frame>=bite.until:
			if f.player.health>0 and coast.motion.point.distance_to(bite.from)<2.2:
				play("glance",coast.hero.global_position+Vector3.UP*.8)
			bites.erase(bite)

func position_of(actor) -> Vector2:
	return coast.motion.point if actor==coast.hero else actor.point

func open_pages() -> Dictionary:
	var out := {}
	for window in coast.windows.opened:
		out[window] = window.page
	return out

# One sound, also when one window makes room for another or all of them close.
func interface():
	var now := open_pages()
	if settle<=0:
		var come: Array = now.keys().filter(func(w): return not pages_open.has(w))
		var gone: Array = pages_open.keys().filter(func(w): return not now.has(w))
		if come:
			play("ui_ledger_open" if now[come[0]]=="ledger" else "ui_satchel")
		elif gone:
			play("ui_ledger_close" if gone.any(func(w): return pages_open[w]=="ledger") else "ui_satchel")
	pages_open = now
	if coast.talk.visible and not talking and settle<=0:
		play("ui_page")
	talking = coast.talk.visible
	var open_at: int = coast.reader.at if coast.reader.visible else -1
	if open_at!=leaf and settle<=0:
		play("ui_ledger_open" if leaf<0 else "ui_ledger_close" if open_at<0 else "ui_page")
	leaf = open_at

# A completed lesson (solo or reported by the server: since 0.40 an online
# client is not told its lesson counts, only the line in the log). Losing
# lessons to the unteacher plays nothing.
func log_cues(f):
	var lines := new_lines(f)
	ice_cues(lines)
	for line in lines:
		if String(line).ends_with(LESSON_LINE) and settle<=0:
			play("lesson")
		if String(line)==preload("res://shun.gd").PATTER and settle<=0:
			# From somewhere up behind them. Where it really is they aren't told.
			var back: Vector2 = -coast.fight.player.facing.rotated(rng.randf_range(-.9,.9))*rng.randf_range(4.0,7.0)
			play("patter",at(coast.motion.point+back,5.0))

# Whoever is dragged through the needles (dragged.gd), once for each pull. Only for one
# that this client is told of.
const LEVEL := 7.0
var pulls := {}              # place -> seconds until the next
func drag_cues(dt: float):
	for place in coast.creatures:
		var s = coast.fight.actors[place]
		if s.pose!=Pose.HAUL or s.health<=0 or s.hidden:
			continue
		pulls[place] = pulls.get(place,0.0)-dt
		if pulls[place]<=0:
			pulls[place] = TAU/Dragged.HEAVES
			# Beside whoever is dragged as loud as from LEVEL metres, and never above the patter.
			var far: float = maxf(1.0,s.point.distance_to(coast.motion.point))
			play("scrape",at(s.point,.2),minf(0.0,20.0*log(far/LEVEL)/log(10.0)))
	for place in pulls.keys():
		if not coast.creatures.has(place) or coast.fight.actors[place].pose!=Pose.HAUL:
			pulls.erase(place)

# Those that weep by night (tall_tales.gd), in time with their shoulders. Each has a voice
# of its own. It is only just heard from where they mind who is about, and never above that.
const Beast = preload("res://beast.gd")
var sobs := {}               # place -> how far on it was
func weeping():
	for place in coast.creatures:
		var s = coast.fight.actors[place]
		if s.pose!=Pose.CALL or s.hidden or s.definition.get("kind","")!="sorry":
			sobs.erase(place)
			continue
		var now := fposmod(s.clock+s.id*1.37,Beast.WEEPS)
		if sobs.has(place) and now<sobs[place]:
			play("weep",at(s.point,.3),0.0,lerpf(.90,1.12,fposmod(s.id*.6180339,1.0)))
		sobs[place] = now

func ice_cues(lines: Array):
	for line in lines:
		if line in [Weather.GROANS,Weather.CRACKS]:
			ice = 1 if line==Weather.GROANS else 2
			ice_left = ICE[ice][0]
			ice_clock = 0
		elif line in [Weather.THAWED,Weather.SAVED,Weather.CHILLED]:
			ice = 0
			play("ice_break")
		elif line==Weather.MAROONED:
			ice = 0

# From here and there on the lake. It carries: whoever is on an island in it
# hears it from the side the ice is on, a little fainter.
func cracking(point: Vector2,dt: float):
	if ice==0:
		return
	ice_left -= dt
	ice_clock -= dt
	if ice_left<=0:
		ice = 0
	elif ice_clock<=0:
		ice_clock = rng.randf_range(ICE[ice][1],ICE[ice][2])
		for i in 16:
			var off := rng.randf_range(3,14+i*6)
			var way := Vector2.from_angle(rng.randf()*TAU)
			if coast.motion.frozen(point+way*off):
				play("ice_groan" if ice==1 or rng.randf()<.15 else "ice_crack",at(point+way*minf(off,14)),-maxf(off-14,0)*.08)
				return

# An ember hums while it mends anybody close by, and is silent otherwise.
func update_care(dt: float):
	if not care:
		return
	var glowing = null
	var part := 1.0
	if coast.fight.player.mending>0:
		glowing = coast.hero
	else:
		for pair in travellers():
			if pair[1].mending>0 and coast.motion.point.distance_to(position_of(pair[0]))<14:
				glowing = pair[0]
				break
	if coast.fight.player.giving>0 or travellers().any(func(pair): return pair[1].giving>0 and pair[1].for_me):
		part = UNDER
	note("care",care.at(glowing.global_position+Vector3.UP*1.0 if glowing else null,part,dt),care)
	# The warm spot in the lighthouse, for whoever is in the hall with it,
	# while something is being lit there. A little lower, and barely.
	var tower = coast.lighthouse_view
	var heat: float = tower.being_lit() if tower else 0.0
	var inside: bool = heat>0 and coast.in_the_hall(coast.motion.point,coast.motion.storey)
	note("warm_spot",warm_spot.at(tower.spot_place() if inside else null,.45+.55*heat,dt),warm_spot)

	note("afar",afar.at(humming(),1.0,dt),afar)
	hums[1] = maxf(0.0,hums[1]-dt)
	note("somebody",somebody.at(hums[0].global_position+Vector3.UP*.8 if hums[1]>0 and is_instance_valid(hums[0]) else null,1.0,dt),somebody)

# The nearest light that hums, or null.
func humming():
	var found = null
	var near := 16.0
	for place in coast.creatures:
		var s = coast.fight.actors[place]
		if s.definition.get("hums",0.0)>0 and Wild.hums(s):
			var d: float = coast.motion.point.distance_to(s.point)
			if d<near:
				near = d
				found = coast.creatures[place].global_position+Vector3.UP
	return found

func hum_to_himself(who: Node3D,seconds: float):
	hums = [who,seconds]

func note(id: String,said: String,from: Node3D):
	if said=="begins":
		trace.append([frame,id,from.global_position])
	elif said=="ends":
		trace.append([frame,id+"_end",null])

func birds(point: Vector2,dt: float):
	var z := zone
	var density: float = (1.0-z.town)*(1.0-.85*z.coast)*(1.0-.5*z.lagoon)*(1.0 if z.forest>0 else .8)
	# Loud at first light, all but silent after dark (0.43).
	density *= (1.0-.94*coast.clock.dark(coast.clock.hour))*(1.5 if coast.clock.period(coast.clock.hour)=="dawn" else 1.0)
	density *= (1.0-under_rock())*(1.0-Deep.hush(point))
	# Most fly off for the winter, and the rest sit out the rain (0.59).
	density *= lerpf(.4,1.0,smoothstep(2.0,11.0,coast.weather.warmth_at(point,20.0)))*(1.0-.9*smoothstep(.05,.4,coast.weather.fall))
	bird_clock -= dt
	if bird_clock>0:
		return
	bird_clock = rng.randf_range(6.0,15.0)/maxf(density,.25)
	if density<.2 or rng.randf()>density:
		return
	var away := Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(9.0,22.0)
	play("bird",at(point+away,rng.randf_range(3.0,7.0)))

# Who is heard when they hold their head up, or their tail (pose.gd CALL).
const CALLS := {"beaver":"slap","camp_jay":"jay"}
# Loons call to each other from lake to lake, much further than anybody is told of a bird.
# Who and when is worked out here as the server works it out (lake_life.gd calls), and the
# sound put a little way off in that direction, softer and more echo than voice from afar.
const LakeLife = preload("res://lake_life.gd")
const LOONS := 900.0         # metres
const NEARBY := 170.0
var loon_dens := []
var loon_calls := []
var loon_stretch := -1
var loons_of := 0

func loons(f,point: Vector2):
	if f.get_instance_id()!=loons_of:
		loons_of = f.get_instance_id()
		loon_dens = LakeLife.lakes(f.actors)
		loon_stretch = -1
	if loon_dens.is_empty():
		return
	var now: float = coast.clock.hour*LakeLife.HOUR
	var n := LakeLife.stretch(coast.clock.hour)
	if n!=loon_stretch:
		loon_stretch = n
		loon_calls = LakeLife.calls(loon_dens,n).filter(func(c): return c[1]>now-1)
	for c in loon_calls.duplicate():
		if now<c[1]:
			continue
		loon_calls.erase(c)
		var s = f.actors[loon_dens[c[0]][2]]
		var there: Vector2 = s.point if coast.creatures.has(s.place) else LakeLife.berth(f,s,4.0)
		var d := point.distance_to(there)
		if now-c[1]>3 or d>LOONS or under_rock()>.5 or not LakeLife.wet(f,there):
			continue
		var quiet: float = maxf(0,d-60)*.013+12.0*smoothstep(.1,.6,coast.weather.fall)+(5.0 if coast.motion.storey!=0 else 0.0)
		play(("loon_laugh" if c[2] else "loon_wail")+("_far" if d>NEARBY else ""),at(point+(there-point).limit_length(15.0),1.0),-quiet)

func spots(point: Vector2,dt: float):
	for i in SPOTS.size():
		var spot: Dictionary = SPOTS[i]
		spot_clocks[i] -= dt
		if spot_clocks[i]>0:
			continue
		spot_clocks[i] = rng.randf_range(spot.every[0],spot.every[1])
		var place: Vector2 = spot_places[i]
		if not place.is_finite() or point.distance_to(place)>spot.range:
			continue
		if spot.has("hours") and (coast.clock.hour<spot.hours[0] or coast.clock.hour>=spot.hours[1]):
			continue
		var t := 0.0
		for strike in rng.randi_range(spot.burst[0],spot.burst[1]):
			bursts.append({"id":spot.id,"at":place,"in":t})
			t += rng.randf_range(spot.gap[0],spot.gap[1])
	for b in bursts.duplicate():
		b.in -= dt
		if b.in<=0:
			play(b.id,at(b.at,1.6))
			bursts.erase(b)

# ------------------------------------------------------------ settings

func _unhandled_input(event):
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if not about() or coast.net and coast.net.lobby.input.visible:
		return
	match event.keycode:
		KEY_F8:
			set_muted(not muted)
			say("Sound off" if muted else "Sound on")
		KEY_F1:
			set_volume(volume_db-3.0)
			say("Sound quieter")
		KEY_F2:
			set_volume(volume_db+3.0)
			say("Sound louder")
		_:
			return
	get_viewport().set_input_as_handled()

# From the keys above and the System window (system.gd).
func set_muted(on: bool):
	muted = on
	apply_prefs()
	save_prefs()

func set_volume(db: float):
	db = clampf(db,-30.0,6.0)
	if db==volume_db and not muted:
		return
	volume_db = db
	set_muted(false)

func say(text: String):
	coast.fight.log_event(text)

func load_prefs():
	var cfg := ConfigFile.new()
	cfg.load(Profile.FILE)
	volume_db = clampf(float(cfg.get_value("sound","volume_db",0.0)),-30.0,6.0)
	muted = bool(cfg.get_value("sound","muted",false))
	apply_prefs()

func apply_prefs():
	AudioServer.set_bus_volume_db(0,volume_db)
	AudioServer.set_bus_mute(0,muted)

func save_prefs():
	Profile.keep(coast.net,"sound",{"volume_db":volume_db,"muted":muted})
