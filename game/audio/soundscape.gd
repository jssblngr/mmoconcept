extends Node

# Client-only sound for The Clearing. Added once as a child of the Clearing
# scene (coast.tscn). It reads res://audio/sounds.json, watches what the scene
# already shows (positions, stride, swings, creature flashes, the care glow,
# the satchel and ledger) and plays what it sees. It never writes game state,
# draws from no game random stream and sends nothing over the network, so
# gameplay, saves and the protocol do not depend on it. On a dedicated
# server, in headless runs and with the Dummy audio driver it removes itself.
#
# Keys: F8 sound on/off, F9 quieter, F10 louder. The choice is kept in
# user://client.cfg under [sound]. docs/sound.md explains the palette.

const MANIFEST := "res://audio/sounds.json"
const Encounter = preload("res://encounter.gd")
const PREFS := "user://client.cfg"
const SOUTH := -144.0
# Places with a settlement bed, as east/north rectangles like Motion.
const TOWNS := [Rect2(11,8,33,25), Rect2(15,SOUTH-54,65,50)]
# Occasional sounds tied to a place: a hammer somewhere in each town and the
# inn and shop signs. every: seconds between bursts; burst: strikes per burst.
const SPOTS := [
	{"id":"town_hammer","at":Vector2(15,30),"range":36.0,"every":[22.0,50.0],"burst":[2,4],"gap":[.55,.8]},
	{"id":"town_hammer","at":Vector2(60,SOUTH-40),"range":36.0,"every":[22.0,50.0],"burst":[2,4],"gap":[.55,.8]},
	{"id":"town_creak","at":Vector2(29.5,27.5),"range":24.0,"every":[8.0,20.0],"burst":[1,1],"gap":[0,0]},
	{"id":"town_creak","at":Vector2(43,SOUTH-16),"range":24.0,"every":[8.0,20.0],"burst":[1,1],"gap":[0,0]},
]
# Stride phase at which a foot lands (walk and run clips share phase).
const FOOTFALLS := [0.0, 0.5]

# audio/trace.gd sets this to run headless and record every trigger.
static var force := false

var coast
var library := {}
var rng := RandomNumberGenerator.new()
var listener: AudioListener3D
var voices: Array[AudioStreamPlayer3D] = []
var flats: Array[AudioStreamPlayer] = []
var beds := {}
var care: AudioStreamPlayer3D
var care_gain := 0.0
var volume_db := 0.0
var muted := false
var trace: Array = []
var frame := 0
var settle := 1.5
var bird_clock := 3.0
var spot_clocks: Array = []
var bursts: Array = []
var last_pick := {}

# What was seen last step, to notice changes.
var fight_id := 0
var book_id := 0
var lessons := 0
var walkers := {}
var animals := []
var swings := []
var bites := []
var panel_open := false
var panel_ledger := false
var talking := false
var anchor := Vector2.ZERO
var was_online := false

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
	for id in ["bed_country","bed_coast","bed_town"]:
		if library.has(id):
			var bed := AudioStreamPlayer.new()
			bed.stream = library[id].streams[0]
			bed.volume_db = -80
			add_child(bed)
			bed.play(rng.randf()*bed.stream.get_length())
			beds[id] = {"player":bed,"gain":0.0}
	if library.has("care"):
		care = AudioStreamPlayer3D.new()
		care.stream = library.care.streams[0]
		care.unit_size = 6.0
		care.max_distance = 40.0
		care.panning_strength = .4
		add_child(care)
	for spot in SPOTS:
		spot_clocks.append(rng.randf_range(spot.every[0]*.3,spot.every[1]))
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
	return found

# ------------------------------------------------------------ playback

func play(id: String, where = null, gain_db := 0.0):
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
	player.pitch_scale = pow(2.0,rng.randf_range(-entry.pitch,entry.pitch)/12.0)
	player.play()

func pick_player(pool: Array):
	var best = pool[0]
	for p in pool:
		if not p.playing:
			return p
		if p.get_playback_position()>best.get_playback_position():
			best = p
	return best

func at(p: Vector2, height := .4) -> Vector3:
	return coast.land.at(p.x,p.y,height)

# ------------------------------------------------------------ where am I

static func surface(p: Vector2) -> String:
	if absf(p.x-50)<1.9 and p.y>50.8 and p.y<59.4:
		return "wood"     # Kettlewick channel bridge
	if absf(p.x-179)<6.8 and absf(p.y-(SOUTH-11))<1.7:
		return "wood"     # the high span by the wind pump
	if absf(p.x-179)<6.8 and absf(p.y-(SOUTH-45))<1.7:
		return "stone"    # the low bridge by the split willow
	if absf(p.x-50)<2.0 and p.y>4 and p.y<50.8:
		return "stone"    # the paved road through the arch
	return "grass"

static func near_rect(p: Vector2, r: Rect2, fade: float) -> float:
	var d := Vector2(maxf(maxf(r.position.x-p.x,0),p.x-r.end.x),maxf(maxf(r.position.y-p.y,0),p.y-r.end.y)).length()
	return 1.0-smoothstep(0.0,fade,d)

# 0..1 weights for the shore (the sea lies west of east 7 everywhere) and towns.
static func zones(p: Vector2) -> Dictionary:
	var town := 0.0
	for r in TOWNS:
		town = maxf(town,near_rect(p,r,9.0))
	return {"coast":1.0-smoothstep(9.0,30.0,p.x),"town":town}

static func bed_gains(p: Vector2) -> Dictionary:
	var z := zones(p)
	return {"bed_coast":z.coast,"bed_town":z.town*(1.0-.5*z.coast),
		"bed_country":(1.0-z.town)*(1.0-.65*z.coast)}

# ------------------------------------------------------------ watching

func travellers() -> Array:
	var list := [[coast.hero,coast.fight.player]]
	if coast.net and coast.net.get("others"):
		for actor in coast.net.others.values():
			if is_instance_valid(actor) and actor.visible:
				list.append([actor,actor.state])
	return list

func baseline():
	var f = coast.fight
	fight_id = f.get_instance_id()
	animals.clear()
	for s in f.actors:
		animals.append({"flash":s.flash,"lunge":s.lunge,"health":s.health,"alert":s.alert,"hidden":s.hidden})
	walkers.clear()
	for pair in travellers():
		remember(pair[0],pair[1])
	swings.clear()
	bites.clear()
	book_id = coast.book.get_instance_id()
	lessons = lesson_count()
	panel_open = coast.panel.visible
	panel_ledger = coast.panel.ledger
	talking = coast.talk.visible
	anchor = coast.motion.point

func remember(actor, state):
	walkers[actor.get_instance_id()] = {"phase":actor.phase,"cooldown":state.cooldown,"health":state.health,
		"flash":state.flash,"mending":state.mending,"rise":0}

func lesson_count() -> int:
	var total := 0
	for skill in coast.book.lessons:
		total += coast.book.level(skill)
	return total

func _physics_process(dt: float):
	observe(dt)

func _process(_dt: float):
	place_listener()

func place_listener():
	if listener and coast.camera:
		var focus: Vector3 = coast.hero.get_global_transform_interpolated().origin if coast.hero.is_inside_tree() else coast.hero.position
		listener.global_transform = Transform3D(coast.camera.global_transform.basis,focus+Vector3.UP*1.6)

func observe(dt: float):
	frame += 1
	var f = coast.fight
	var point: Vector2 = coast.motion.point
	var online: bool = coast.net==null or coast.net.online
	# A new encounter (solo reset), a new traveller record, signing in or a
	# long jump (respawn, travel) re-reads everything without playing it.
	if f.get_instance_id()!=fight_id or coast.book.get_instance_id()!=book_id or online!=was_online or point.distance_to(anchor)>6:
		baseline()
		settle = 1.0
	was_online = online
	anchor = point
	settle = maxf(0,settle-dt)
	update_beds(point,dt)
	if not online:
		return
	creatures(f)
	for pair in travellers():
		traveller(pair[0],pair[1],pair[0]==coast.hero)
	resolve(f)
	interface()
	update_care(dt)
	birds(point,dt)
	spots(point,dt)

func update_beds(point: Vector2,dt: float):
	var gains := bed_gains(point)
	for id in beds:
		var bed = beds[id]
		bed.gain = move_toward(bed.gain,gains[id],dt*.5)
		bed.player.volume_db = library[id].volume_db+linear_to_db(maxf(bed.gain,.0001))

func creatures(f):
	if animals.size()!=f.actors.size():
		baseline()
	for i in f.actors.size():
		var s = f.actors[i]
		var was: Dictionary = animals[i]
		var near: bool = not s.hidden and coast.motion.point.distance_to(s.point)<40
		if near and not was.hidden and settle<=0:
			var spot := at(s.point,.3)
			# Compare with the rat definition itself: its display name now lives
			# in data/names.json and may be renamed.
			var rat: bool = s.definition==Encounter.RAT
			if s.flash>was.flash+.05:
				play("hit",spot)
				was.struck = frame
				if s.health>0 and rat:
					play("rat_hurt",spot)
			if s.health<=0 and was.health>0:
				play("rat_die" if rat else "bristle_die",spot)
			if s.alert and not was.alert and not rat:
				play("bristle_stir",spot)
			if s.lunge>was.lunge+.1:
				play("bristle_bite",spot)
				# Compare with the hero's flash before this step: in solo play
				# the bite resolves in the same step as the lunge.
				var hero: Dictionary = walkers.get(coast.hero.get_instance_id(),{})
				bites.append({"from":s.point,"until":frame+3,"flash":hero.get("flash",coast.fight.player.flash)})
		was.flash = s.flash
		was.lunge = s.lunge
		was.health = s.health
		was.alert = s.alert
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

static func crossed(before: float, after: float, landing: float) -> bool:
	if after>=before:
		return before<landing and landing<=after
	return landing>before or landing<=after   # wrapped past 1.0

# A swing becomes "swing" (it met a creature this step or the next three) or
# "miss" (it met only air). A bite that draws no flash on the hero is evaded.
func resolve(f):
	for swing in swings.duplicate():
		var actor = swing.actor
		if not is_instance_valid(actor):
			swings.erase(swing)
			continue
		var landed := false
		for i in f.actors.size():
			if animals[i].get("struck",-99)>=swing.at-1 and f.actors[i].point.distance_to(position_of(actor))<2.4:
				landed = true
		if landed or frame>=swing.until:
			play("swing" if landed else "miss",actor.global_position+Vector3.UP*1.1,0.0 if actor==coast.hero else -4.0)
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

func interface():
	var panel = coast.panel
	if panel.visible!=panel_open:
		if settle<=0:
			if panel.visible:
				play("ui_ledger_open" if panel.ledger else "ui_satchel")
			else:
				play("ui_ledger_close" if panel_ledger else "ui_satchel")
		panel_open = panel.visible
	panel_ledger = panel.ledger if panel.visible else panel_ledger
	if coast.talk.visible and not talking and settle<=0:
		play("ui_page")
	talking = coast.talk.visible
	var count := lesson_count()
	if count>lessons and settle<=0:
		play("lesson")
	lessons = count

# Moonstone care: one soft loop that swells while anyone close is glowing.
func update_care(dt: float):
	if not care:
		return
	var glowing = null
	if coast.fight.player.mending>0:
		glowing = coast.hero
	else:
		for pair in travellers():
			if pair[1].mending>0 and coast.motion.point.distance_to(position_of(pair[0]))<14:
				glowing = pair[0]
				break
	if glowing:
		care.global_position = glowing.global_position+Vector3.UP*1.0
		if not care.playing:
			care.play()
			trace.append([frame,"care",care.global_position])
	care_gain = move_toward(care_gain,1.0 if glowing else 0.0,dt/(.35 if glowing else .8))
	care.volume_db = library.care.volume_db+linear_to_db(maxf(care_gain,.0001))
	if care_gain<=0 and care.playing:
		care.stop()
		trace.append([frame,"care_end",null])

func birds(point: Vector2,dt: float):
	var z := zones(point)
	var density: float = (1.0-z.town)*(1.0-.85*z.coast)
	bird_clock -= dt
	if bird_clock>0:
		return
	bird_clock = rng.randf_range(6.0,15.0)/maxf(density,.25)
	if density<.2 or rng.randf()>density:
		return
	var away := Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(9.0,22.0)
	play("bird",at(point+away,rng.randf_range(3.0,7.0)))

func spots(point: Vector2,dt: float):
	for i in SPOTS.size():
		var spot: Dictionary = SPOTS[i]
		spot_clocks[i] -= dt
		if spot_clocks[i]>0:
			continue
		spot_clocks[i] = rng.randf_range(spot.every[0],spot.every[1])
		if point.distance_to(spot.at)>spot.range:
			continue
		var t := 0.0
		for strike in rng.randi_range(spot.burst[0],spot.burst[1]):
			bursts.append({"id":spot.id,"at":spot.at,"in":t})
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
	match event.keycode:
		KEY_F8:
			muted = not muted
			say("Sound off" if muted else "Sound on")
		KEY_F9:
			volume_db = maxf(-30.0,volume_db-3.0)
			muted = false
			say("Sound quieter")
		KEY_F10:
			volume_db = minf(6.0,volume_db+3.0)
			muted = false
			say("Sound louder")
		_:
			return
	apply_prefs()
	save_prefs()
	get_viewport().set_input_as_handled()

func say(text: String):
	coast.fight.log_event(text)

func load_prefs():
	var cfg := ConfigFile.new()
	cfg.load(PREFS)
	volume_db = clampf(float(cfg.get_value("sound","volume_db",0.0)),-30.0,6.0)
	muted = bool(cfg.get_value("sound","muted",false))
	apply_prefs()

func apply_prefs():
	AudioServer.set_bus_volume_db(0,volume_db)
	AudioServer.set_bus_mute(0,muted)

func save_prefs():
	var cfg := ConfigFile.new()
	cfg.load(PREFS)
	cfg.set_value("sound","volume_db",volume_db)
	cfg.set_value("sound","muted",muted)
	cfg.save(PREFS)
	# The client profile keeps its own copy of this file and saves it later;
	# give it the same values so that save does not undo this one.
	if coast.net and coast.net.get("profile"):
		coast.net.profile.cfg.set_value("sound","volume_db",volume_db)
		coast.net.profile.cfg.set_value("sound","muted",muted)
