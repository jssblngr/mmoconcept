extends Node3D

const Soak = preload("res://soak.gd")
const Fallow = preload("res://fallow.gd")
const Reading = preload("res://reading.gd")
const Tone = preload("res://tone.gd")
const Touch = preload("res://touch.gd")
const Character = preload("res://character.gd")
const Encounter = preload("res://encounter.gd")
var motion = preload("res://motion.gd").new()
var fight = Encounter.new(motion)
var hud = preload("res://hud.gd").new()
# The creatures in sight, by their place in the roster, and the models that
# are waiting for the next one, by variant (0.48).
var creatures := {}
var stable := {}
var serving := false         # the host's own scene draws nothing
var land = preload("res://landscape.gd").new()
var camera := Camera3D.new()
var hero := preload("res://traveler.gd").new()
var streak := Node3D.new()
var following := false
var info := Label.new()
var hint := Label.new()
var debug := false
var surveying := false
var age := 0.0
var zoom := 18.0
# Rotate only presentation and steering. Saved positions and facing stay in world space.
const VIEWS := [0,30,45]
var swing := 0.0          # degrees the camera is turned besides, for a scene (voyage/voyage.gd)
var view_index := 1

const Wardrobe = preload("res://wardrobe.gd")
const Painted = preload("res://painted.gd")
const World = preload("res://world.gd")
const Vista = preload("res://vista.gd")
const Vault = preload("res://server/vault.gd")
const Draw = preload("res://server/draw.gd")
const Ground = preload("res://world/ground.gd")
const Hollow = preload("res://world/hollow.gd")
var book := Wardrobe.new()
var panel := preload("res://satchel.gd").new()   # the traveller's own window: character, satchel, key items
var windows := preload("res://windows.gd").new(panel)   # and all of them
var bundles := []
var tending := false
var save_clock := 0.0
var dirty := false
var save_path := ""
var action := Button.new()
const Bar = preload("res://bar.gd")
var bar := Bar.new()
var emotes := preload("res://emote_panel.gd").new()
var feelings := preload("res://feelings.gd").new(self)
var orders := preload("res://orders.gd").new()   # what whoever walks with them is to do
var dock := preload("res://dock.gd").new()
var system := preload("res://system.gd").new()   # settings and keys
var dev := preload("res://dev_panel.gd").new()   # Shift+F12: development, in one place (dev_list.gd)
var reader := preload("res://open_book.gd").new()   # a book that lies open somewhere in the world
var splash       # splash.gd, while the world is being built behind it
var touch        # touch.gd, fingers in place of a mouse and keys. Only where there are any.
var display      # display.gd, the window and how much is drawn in it. Not on the server.
var placing := 0.0   # shared play: what was just set down is about to appear
var reaching := 0.0  # seconds before another press counts at a rare find
var burden := 0      # spaces in use when last looked at
var pocketed := 0    # key items when last looked at (key_items.gd), and whether
var pocketing := false   # they have just done something that may bring one
var shown_keys := false  # once in a sitting they are told where it went

const Services = preload("res://services.gd")
const Tools = preload("res://tools.gd")
const Angling = preload("res://angling.gd")
const Content = preload("res://content.gd")
const Needs = preload("res://needs.gd")
const Coal = preload("res://coal.gd")
const Sunglass = preload("res://sunglass.gd")
const Moonlight = preload("res://moonlight.gd")
const Loan = preload("res://loan.gd")
const Grip = preload("res://grip.gd")
const Strays = preload("res://strays.gd")
const Beckon = preload("res://beckon.gd")
const Beckons = preload("res://beckons.gd")
const Wisp = preload("res://wisp.gd")
const KeyItems = preload("res://key_items.gd")
const Sunfire = preload("res://sunfire.gd")
const Upper = preload("res://upper.gd")
var upper := Upper.new()     # what answers round the Upper Lakes, playing alone
var upper_view               # upper_view.gd, how it looks. Not on the server.
var strays := Strays.new()   # solo play's (world.gd bring_home)
var sunfire := Sunfire.new() # and the kneeling company's fire (world.gd rekindle)
var hearth_view       # hearth_view.gd, that fire. Not on the server.
const Dragged = preload("res://dragged.gd")
const Deep = preload("res://deep.gd")
const Moonpool = preload("res://moonpool.gd")
const Residents = preload("res://residents.gd")
const Coach = preload("res://coach.gd")
const Ailing = preload("res://ailing.gd")
const Hearsay = preload("res://hearsay.gd")
const Dressing = preload("res://dressing.gd")
const SeaChest = preload("res://sea_chest.gd")
const Haul = preload("res://haul.gd")
const Named = preload("res://named.gd")
const Barley = preload("res://barley.gd")
var neighbors := preload("res://neighbors.gd").new()
# The way over the lagoon: solo play works it out, online the server says.
const Lagoon = preload("res://lagoon.gd")
const Torch = preload("res://torch.gd")
var lagoon
var lagoon_view
var pool_view         # moonpool_view.gd, the pool on the hill. Not on the server.
var needs_view        # needs_view.gd, what somebody is missing. Not on the server.
var lighthouse_view   # lighthouse_view.gd, its glass and its light. Not on the server.
# Development, solo only: a helper who stands where you leave them.
var helper_level := 0
var helper_at := Vector2.INF
var helper
var helper_state = preload("res://player.gd").new()
var helper_hurt             # their fight, once they are to be hurt
var talk := preload("res://conversation.gd").new()
var landmarks                    # the list of places (landmarks.gd); online only once it is opened
var sights       # archery_view.gd, a bow's line and everybody's arrows
var furrows = preload("res://furrows.gd").new()     # solo: where a body was dragged
var furrowed := []       # and what shows of it from here (furrows.gd about)
var furrow_view          # furrow_view.gd. Not on the server.
var passing              # passing.gd, how game masters come and go. Not on the server.
var drift        # wisp_view.gd, whoever gets up as a small light. Not on the server.
var friend       # friend.gd, solo development only: the helper follows such a light
var wood_show    # grafted_show.gd, solo development only: null unless the panel has begun it
var daze         # daze/daze.gd, solo development only: null unless the panel has begun it
var dazing       # daze/ready.gd, which makes that ready: null until it is first asked for
var blows        # blows.gd, what a blow that lands looks like
var canoe        # canoe/trip.gd, solo development only: null until the list of places brings one

var net
# Workshop tiles near the traveller (clients and solo; never the server).
var stream
var doorway      # what lies beyond one, drawn in its place (world/doorway.gd)
# The view from high ground (0.41): camera lift, far land, sky. Not on the server.
var vista
var farland      # farland.gd, woods and houses beyond the tiles, from the lighthouse. Not on the server.
var waymark      # waymark.gd, the card of a signpost close by. Not on the server.
# The hour (0.43): solo play keeps it here; online the server sends it.
var clock := preload("res://clock.gd").new()
# The weather (0.59): the same, solo play works it out and the server tells it.
var weather := preload("res://weather.gd").new()
var skies        # skies.gd, what the weather looks like. Not on the server.
var forecast     # forecast.gd: any weather at once. Solo play only.
var light        # daylight.gd, follows the hour. Not on the server.
var lamps        # lamps.gd, lit windows, fires and lanterns. Not on the server.
var meadow       # meadow.gd, plants underfoot. Not on the server.
var ambient      # ambient.gd, butterflies, falling leaves and fireflies. Not on the server.
var sea          # sea.gd, tide, swell and what floats. Not on the server.
# The residents' day (0.43): solo play runs it; a client only holds the
# places the server sends. The server has its own (world.gd).
var folk
var muse         # muse.gd, open questions in solo play. Online the server asks.
var coach        # coach.gd, Barrow. Solo only: online the server has him
var ailing       # ailing.gd, whoever lies hurt in the farms and the woods. Likewise
var beckon       # beckons.gd, the lights that fetch a Healer to them. Likewise
var named := Named.new()     # solo only: online the server keeps count
var hill := Barley.Toll.new()     # solo only: how many of the red ones have fallen today (barley.gd)
var murmurs      # murmurs.gd, what residents say aloud nearby. Not on the server.
# The passage from the mainland (0.58, voyage/voyage.gd): while a new traveller
# is aboard ship it stands in for everything below. Never on the server.
var voyage
# What people are doing nearby. Solo play runs the works (making/hands.gd); a
# client only shows what the server tells it. The stage is not on the server.
const Hands = preload("res://making/hands.gd")
const Protocol = preload("res://protocol.gd")
const Profile = preload("res://client/profile.gd")
var making
var stage
var steps := 0
# The region marker the development jump last went to.
var jumped := -1

func _ready():
	var args := OS.get_cmdline_user_args()
	# Exported games open the gate unless asked to serve. boot.gd sends
	# "admin" to the admin tool before this scene is built.
	# Server packages carry the server_package feature and serve by default.
	# On an iPhone or iPad they have been asked (client/way.gd).
	if OS.has_feature("template") and not ("server" in args or "client" in args) and not Touch.alone:
		args.append("server" if OS.has_feature("server_package") else "client")
	if "server" in args:
		net = preload("res://server/host.gd").new()
		net.name = "Host"
	elif "client" in args:
		net = preload("res://shared.gd").new()
		net.name = "Shared"
	# A scene built by a test keeps the clock's calm afternoon.
	if not net and get_tree().current_scene==self:
		clock.start(args+OS.get_cmdline_args())
		weather.start(clock,args+OS.get_cmdline_args())
		weather.new_stars.restore(Vault.read_json("user://"+weather.new_stars.FILE))
	if not (net and net.name=="Host"):
		motion.weather = weather
	# The world steps 60 times a second, but screens draw at their own rate
	# (70-80 on the creator's Mac), so a step could show for two frames and
	# look like a stutter. Players draw between the last two steps; the camera
	# follows the drawn character every frame. The server draws nothing.
	# Turn this on before building anything: scenery placed earlier keeps a
	# blank previous transform and is never drawn (the Kettlewick arch was).
	if not (net and net.name=="Host"):
		get_tree().physics_interpolation = true
		Engine.physics_jitter_fix = 0.0
		if get_tree().current_scene==self:
			splash = get_tree().root.get_node_or_null("Splash")
			display = get_tree().root.get_node_or_null("Display")
		if not display:
			display = preload("res://display.gd").new()
			display.name = "Display"
			add_child(display)
		display.coast = self
		recall_settings()
	add_child(land)
	land.build(motion)
	add_child(neighbors)
	serving = net!=null and net.name=="Host"
	neighbors.populate(land,not serving)
	told(.36)
	motion.index_map()
	lagoon = Lagoon.new(motion.map)
	glass = Sunglass.new(motion.map)
	pool = Moonpool.new(motion.map)
	motion.map.open_sites.erase(Lagoon.SITE)
	motion.map.bearers.clear()
	if not serving:
		folk = preload("res://folk.gd").new(motion)
		folk.clock = clock
		folk.weather = weather
		if not net and get_tree().current_scene==self:
			folk.start(clock.hour)
		if not net:
			coach = Coach.new(fight,folk,weather)
			fight.ward = coach
			ailing = Ailing.new(folk,motion)
			beckon = Beckons.new(folk,ailing)
			if get_tree().current_scene==self:
				coach.short = Haul.read(Vault.read_json("user://"+Coach.FILE))
				named.falls = Named.read(Vault.read_json("user://"+Named.FILE))
		murmurs = preload("res://murmurs.gd").new()
		add_child(murmurs)
		murmurs.build(self)
		if not net and get_tree().current_scene==self:
			muse = preload("res://muse.gd").new()
			add_child(muse)
			muse.report = func(line): push_warning(line)
			muse.configure("user://"+muse.FILE)
			talk.asking = muse.enabled
			if muse.problem:
				push_warning(muse.problem)
		lagoon_view = preload("res://lagoon_view.gd").new()
		add_child(lagoon_view)
		lagoon_view.build(motion.map,land)
		pool_view = preload("res://moonpool_view.gd").new()
		pool_view.name = "Pool"
		add_child(pool_view)
		pool_view.build(motion.map,land)
		hearth_view = preload("res://hearth_view.gd").new()
		hearth_view.name = "Hearth"
		add_child(hearth_view)
		hearth_view.build(land)
		upper_view = preload("res://upper_view.gd").new()
		upper_view.name = "Upper"
		add_child(upper_view)
		upper_view.build(self)
	if not net:
		making = Hands.new(motion)
		making.threat = func(_who): return threatened()
	if not serving:
		stage = preload("res://making/stage.gd").new()
		stage.name = "Making"
		add_child(stage)
		stage.build(self)
		stream = preload("res://world/stream.gd").new()
		stream.name = "Workshop"
		stream.coast = self
		add_child(stream)
		doorway = preload("res://world/doorway.gd").new()
		doorway.name = "Doorway"
		doorway.coast = self
		doorway.map = motion.map
		add_child(doorway)
		land.doorway = doorway
		told(.47)
	if get_tree().current_scene==self:
		fight.populate()
	add_child(hero)
	hero.pose(Vector2.ZERO,0,fight.player)
	hero.add_child(streak)
	streak.position = Vector3(0,1.18,0)
	for i in 12:
		var a := i*.085
		var glint = land.part(streak,BoxMesh.new(),Vector3(-sin(a)*1.07,0,-cos(a)*1.07),Vector3(.13,.012+i*.006,.012+i*.008),"fff2b4")
		glint.rotation.y = a
		glint.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	add_child(hud)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.fight = fight
	hud.tidings.build(self,hud)
	add_child(camera)
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.rotation_degrees = Vector3(-motion.PITCH,VIEWS[view_index],0)
	camera.fov = Vista.LENS
	light = preload("res://daylight.gd").kindle(self,camera)
	if not serving:
		vista = preload("res://vista.gd").new()
		vista.name = "Vista"
		add_child(vista)
		vista.build(self)
		told(.77)
		lamps = preload("res://lamps.gd").new()
		lamps.name = "Lamps"
		add_child(lamps)
		lamps.build(self)
		farland = preload("res://farland.gd").new()
		farland.name = "Farland"
		add_child(farland)
		farland.build(self)
		sea = preload("res://sea.gd").new()
		sea.name = "Sea"
		add_child(sea)
		sea.build(self)
		neighbors.sea = sea
		told(.89)
		meadow = preload("res://meadow.gd").new()
		meadow.name = "Meadow"
		meadow.ponds = pool_view.ponds
		add_child(meadow)
		meadow.build(self)
		skies = preload("res://skies.gd").new()
		skies.name = "Skies"
		add_child(skies)
		skies.build(self)
		told(.92)
		light.weather = skies
		lighthouse_view = preload("res://lighthouse_view.gd").new()
		lighthouse_view.name = "Lighthouse"
		add_child(lighthouse_view)
		lighthouse_view.build(self)
		needs_view = preload("res://needs_view.gd").new()
		needs_view.name = "Lost"
		add_child(needs_view)
		needs_view.build(self)
		told(.96)
		ambient = preload("res://ambient.gd").new()
		ambient.name = "Ambient"
		add_child(ambient)
		recall_looks()
	for label in [hint,info]:
		add_child(label)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_color_override("font_color",Color("fff1ce"))
		label.add_theme_constant_override("outline_size",5)
		label.add_theme_color_override("font_outline_color",Color("20241fd0"))
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.position.y -= 80
	info.position = Vector2(20,132)
	fight.defeated.connect(reward)
	fight.archery = preload("res://archery.gd").new()
	fight.archery.foreseen = net!=null
	sights = preload("res://archery_view.gd").new()
	sights.name = "Sights"
	add_child(sights)
	blows = preload("res://blows.gd").new()
	blows.coast = self
	add_child(blows)
	if not serving:
		furrow_view = preload("res://furrow_view.gd").new()
		furrow_view.coast = self
		add_child(furrow_view)
		passing = preload("res://passing.gd").new()
		passing.coast = self
		add_child(passing)
		drift = preload("res://wisp_view.gd").new()
		drift.name = "Drift"
		drift.coast = self
		add_child(drift)
		waymark = preload("res://waymark.gd").new()
		waymark.coast = self
		add_child(waymark)
	add_child(talk)
	talk.choose.connect(respond)
	talk.asked.connect(wonder)
	talk.hidden.connect(func():
		book.reviewing = ""
		if net and net.online:
			net.send("bye")
	)
	windows.chart.atlas.coast = self
	for window in windows.all:
		window.coast = self
		add_child(window)
		window.dismissed.connect(window.close)
	# A map that was left open lies under whatever else opens.
	move_child(windows.chart,talk.get_index())
	panel.changed.connect(equip)
	windows.skills.ledger_action.connect(manage_lesson)
	panel.request_hold.connect(take_torch)
	panel.request_blade.connect(draw_blade)
	if not net:
		list_places()
		forecast = preload("res://forecast.gd").new()
		forecast.coast = self
		add_child(forecast)
	panel.request_drop.connect(set_down)
	panel.request_use.connect(use_up)
	panel.request_tool.connect(take_tool)
	panel.request_stow.connect(func(id,every): move_across("stow",id,every))
	panel.request_fetch.connect(func(id,every): move_across("fetch",id,every))
	panel.request_stone.connect(toggle_stone)
	panel.request_outfit.connect(show_gear)
	system.coast = self
	add_child(system)
	dev.coast = self
	add_child(dev)
	add_child(bar)
	bar.build(self)
	bar.set_process(not serving)
	emotes.build(self)           # among what stands at the lower left (tidings.gd)
	emotes.set_process(not serving)
	add_child(orders)
	orders.build(self)
	orders.set_process(net!=null and not serving)
	add_child(dock)
	add_child(reader)            # over everything but the chat (net.gd)
	reader.ended.connect(read_through)
	dock.build(self)
	dock.open.connect(open_page)
	for window in windows.all:
		window.visibility_changed.connect(dock.queue_redraw)
		window.turned.connect(dock.queue_redraw)
	system.turned.connect(dock.queue_redraw)
	book.bind(fight)
	if not net and get_tree().current_scene == self:
		save_path = Wardrobe.SAVE
		if not book.restore(save_path):
			fight.log_event("Unreadable save. Saving off.")
		if motion.rescued:
			fight.log_event(motion.rescued)
		if "--ashore" in args+OS.get_cmdline_args():
			book.voyage = {}
		elif book.fresh:
			book.voyage = Wardrobe.embark()
		Services.hail(book,births())
		# Who they became on the way over (0.58).
		for figure in [hero,panel.actor]:
			figure.set_body(book.body)
			figure.set_guise(book.guise)
	hero.rotation.y = -atan2(fight.player.facing.x,fight.player.facing.y)
	# Development: start solo play in another body, for example -- --halfling_f.
	if not net:
		for body in Wardrobe.BODIES:
			if "--"+body in OS.get_cmdline_user_args():
				play_as.call_deferred(body)
				break
		# Development: start solo play at a region marker, -- --at=netting.
		for arg in OS.get_cmdline_user_args()+OS.get_cmdline_args():
			if arg.begins_with("--at="):
				jump.call_deferred(arg.trim_prefix("--at="))
			# Development: start at a work from data/making.json, -- --work=id.
			if arg.begins_with("--work="):
				visit.call_deferred(arg.trim_prefix("--work="))
	if fight.player.health<=0:
		hero.fallen = 1
	refresh()
	add_child(action)
	action.focus_mode = Control.FOCUS_NONE
	action.add_theme_color_override("font_color",hud.PAPER)
	action.add_theme_color_override("font_disabled_color",Color("b4b9a8"))
	for style in ["normal","hover","pressed","disabled"]:
		var edge := StyleBoxFlat.new()
		edge.bg_color = hud.INK if style in ["normal","disabled"] else Color("40503a")
		edge.border_color = hud.GOLD
		edge.set_border_width_all(1)
		edge.set_corner_radius_all(6)
		action.add_theme_stylebox_override(style,edge)
	action.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	action.size = Vector2(300,36)
	# Longer words widen it both ways (0.49.1).
	action.grow_horizontal = Control.GROW_DIRECTION_BOTH
	for style in ["normal","hover","pressed","disabled"]:
		var edge: StyleBox = action.get_theme_stylebox(style)
		edge.content_margin_left = 16
		edge.content_margin_right = 16
	action.position -= Vector2(150,108)   # clear of the bar
	orders.over(action)
	orders.over(hint)
	action.pressed.connect(interact)
	action.hide()
	sync_view()
	if net:
		add_child(net)
		net.start(args)
	elif book.voyage:
		sail(book.voyage)
	if Touch.here() and not serving:
		touch = Touch.new()
		add_child(touch)
		touch.build(self)
	told(1)
	if splash:
		splash.finish(self)

# How much of the building is done, for the bar on the loading screen.
func told(share: float):
	if splash:
		splash.told(share)

# ---------------------------------------------------------------- the passage

# Aboard, however far they have come (wardrobe.gd passage).
func sail(trip: Dictionary):
	if voyage or serving:
		return
	if canoe:
		canoe.put_away()
	talk.hide()
	stop()
	system.hide()
	dev.hide()
	windows.clear()
	if landmarks:
		landmarks.hide()
	if forecast:
		forecast.hide()
	voyage = preload("res://voyage/voyage.gd").new()
	add_child(voyage)
	voyage.begin(self,trip)
	if touch:
		touch.arrange()

# How far they have come has changed. Solo it is saved; online the server is
# told, so they can come back to it.
func passage_changed(trip: Dictionary):
	if net:
		net.tell_passage(trip)
	else:
		book.voyage = trip
		persist()

func paid_off() -> bool:
	return book.sailed and not net

# Down the gangway. Online the server decides, and answers by letting them in.
func land_as(body: String,guise: Array):
	if net:
		net.land(body,guise)
		return
	if not book.land(body,guise,births()):
		return
	disembark()
	motion.storey = 0
	arrive(preload("res://voyage/plan.gd").ASHORE)
	folk.welcome()
	fight.player.facing = Vector2(1,0)
	hero.rotation.y = -atan2(1,0)
	refresh()
	persist()
	hud.show()
	dock.show()
	age = 0
	fight.log_event(Content.data("voyage").welcome)

# Off the ship by whatever way: the coast is itself again.
func disembark():
	if not voyage:
		return
	var ship = voyage
	voyage = null
	ship.put_back()
	hero.arm(book.wielded())
	# And the one in the satchel, who was somebody else until now.
	for figure in [hero,panel.actor]:
		figure.set_body(book.body)
		figure.set_guise(book.shown_guise())
		figure.outfit_from(book)
	windows.back()

func mend_self():
	# Not with a page to read. On the run the pages are glass, and may stay open. To
	# leave off again is always possible.
	var reading: bool = not fight.care.self_active and (talk.visible or windows.any() and not following)
	if Coal.dark(book) and not reading and fight.player.health>0:
		fight.log_event(Coal.DATA.again.cold)
		return
	if not fight.care.equipped(book) or reading or fight.player.health>=fight.player.vitality:
		return
	var enabled: bool = not fight.care.self_active
	tending = false
	if net:
		net.send("mend","","on" if enabled else "off")
	else:
		fight.care.self_care(book,enabled)

func toggle_stone():
	if not book.has_ember() or fight.player.health<=0:
		return
	free_hands()
	if net:
		net.send("stone","","off" if book.stone else "on")
	else:
		book.show_stone(not book.stone)
		refresh()
		persist()

# The sword in hand, or away (0.67). Online the server decides.
func draw_blade(out: bool):
	if fight.player.health<=0 or stage.tied():
		return
	if (crowded_out() if out else book.worn.Right==book.TORCH) and not surely():
		return
	if net:
		net.send("blade","","on" if out else "off")
	elif book.sheathe(not out):
		refresh()
		fight.log_event(book.blade_line())
		persist()

# The light somebody can call up themselves (moonlight.gd), once they have it.
func toggle_light():
	if fight.player.health<=0 or not book.own_light():
		return
	var out: bool = not book.lit_up()
	if net:
		net.send("light","","on" if out else "off")
		return
	var word := Moonlight.turn(book,out,Moonlight.dark_enough(motion,clock.hour))
	if word:
		fight.log_event(word)
	persist()

# Development, solo only: over from the mainland again, to choose again. What they
# have and know stays; they are paid once.
func sail_again():
	if net or voyage or fight.player.health<=0:
		return
	book.voyage = Wardrobe.embark()
	book.sailed = true
	persist()
	sail(book.voyage)

# Something from the next door along (loan.gd), once they have learned how to ask.
func borrow(id: String):
	if fight.player.health<=0:
		return
	if net:
		net.send("borrow",id)
		return
	var word := Loan.begin(book,id)
	if word:
		fight.log_event(word)
	persist()

# F lights the torch or puts it out; with Shift it goes to the other hand. The
# server decides online, as it does for clothes.
func toggle_torch(other: bool):
	if fight.player.health<=0:
		return
	var now: String = book.holding(book.TORCH)
	if not other and next_due():
		next_torch()
		return
	var hand: String = book.free_hand() if now=="" else ""
	if other:
		hand = "Right" if now=="Left" else "Left" if now=="Right" else "Right" if hand=="Left" else "Left"
	take_torch(hand)

# Whether F lights another from the one in their hand, where otherwise it puts it out.
func next_due() -> bool:
	return book.holding(book.TORCH)!="" and book.torch_stage()==Torch.STUB and book.bag.has(book.TORCH)

# The next one, lit from what is left of this one (torch.gd).
func next_torch():
	if net:
		net.send("wear",book.TORCH,"next")
	elif Torch.next(book):
		refresh()
		fight.log_event(book.torch_line())
		persist()

# What the one in their own hand gives. Online the server says it with every picture
# (shared.gd), and until it has, by how it looked at the belt.
func torch_gives() -> float:
	if not net:
		return book.torch_gives()
	return hero.torch.told if hero.torch else Torch.about(book.torch_stage())

# And as it is shown, with whose fire it is (torch.gd told).
func torch_told() -> float:
	return book.torch_told() if not net else hero.torch.said() if hero.torch else Torch.told(torch_gives(),book.Sunfire.hers(book))

# Development, solo only: a night of their torch in a minute (torch.gd hurry), and then
# their own torches back as they were.
func hurry_torch():
	Torch.hurry(book,book.hurried.is_empty())
	fight.log_event("Development · your torch burns a night in a minute. Again for your own torches as they were" if book.hurried else "Development · your own torches, as they were")
	refresh()
	persist()

# The Sun's own fire (sunfire.gd) is put out only when they ask twice. Whether to go on
# with something that would do it.
const SURE := 4000           # milliseconds between the two, at most
var _asked := -SURE
func surely() -> bool:
	if not Sunfire.hers(book):
		return true
	var now := Time.get_ticks_msec()
	if now-_asked>SURE:
		_asked = now
		fight.log_event(Sunfire.WORDS.flame)
		return false
	_asked = -SURE
	return true

# Whether a weapon in the right hand would leave none for the torch in it.
func crowded_out() -> bool:
	return book.worn.Right==book.TORCH and (book.worn.Left!="" or book.stone)

func take_torch(hand: String):
	if hand=="next":
		next_torch()
		return
	if hand=="" and not surely():
		return
	if net:
		net.send("wear",book.TORCH,hand.to_lower() if hand else "off")
		return
	var ready_: bool = book.stone
	if hand and book.holding(book.TORCH)=="" and weather.refuses(motion.rain(),randf()):
		fight.log_event(weather.HISSES)
		return
	if book.hold(book.TORCH,hand):
		if ready_ and not book.stone:
			free_hands()
		refresh()
		fight.log_event(book.torch_line())
		persist()

# Q takes up the practice bow, once Linnet has lent one (services.gd), or puts it
# away, and a place on the bar does the same for a rod.
func toggle_tool(kit: String):
	var held: String = book.in_hands()
	if Tools.kit(held)==kit:
		take_tool(held,false)
		return
	var id: String = Angling.rod(book) if kit==Tools.ROD else Tools.PRACTICE
	if book.bag.has(id):
		take_tool(id,true)
	elif fight.player.health>0 and not aboard():
		fight.log_event(Tools.wanting(book,kit))

# A rod or a bow in both hands, or back in the satchel (tools.gd). The server decides
# online, as it does for a torch.
func take_tool(id: String,out: bool):
	if fight.player.health<=0 or stage.tied() or aboard():
		return
	if out and not surely():
		return
	if net:
		net.send("tool",id,"on" if out else "off")
		return
	var ready_: bool = book.stone
	if book.take_tool(id) if out else book.in_hands()==id and book.put_by():
		if ready_ and not book.stone:
			free_hands()
		refresh()
		fight.log_event(Tools.line(id,out))
		persist()

# Another of their own weapons in hand (0.83). The server decides online.
func take_arm(id: String):
	if voyage or fight.player.health<=0 or stage.tied():
		return
	if id in book.arms and crowded_out() and not surely():
		return
	if net:
		net.send("arm","",id)
	elif book.draw(id):
		refresh()
		fight.log_event(book.Weapons.of(id).taken)
		persist()

# Development, solo only, until there is a way to come by them all: the weapons in
# turn, as somebody holds them who has the training for it. With other, the one in
# hand as they would hold it themselves, and back. It lasts until they leave.
func try_weapon(other: bool):
	if net or voyage or fight.player.health<=0 or stage.at_it:
		return
	var all: Array = book.Weapons.ALL.keys()
	var next: String = book.wielded() if other else all[(all.find(book.wielded())+1)%all.size()]
	var said: String = book.lend(next,not book.practised if other else true)
	free_hands()
	refresh()
	fight.log_event(said)
	fight.log_event("Development · %s, %s" % [book.Weapons.of(book.wielded()).title,"as if trained for it" if book.practised else "with your own training"])

# Development, solo only: experience for the asking, to try out a build. Unlike what
# is lent, it is theirs and is saved.
func cram(count: int):
	if net or voyage or fight.player.health<=0:
		return
	fight.log_event("Development · "+book.cram(count))
	refresh()
	persist()

# Development, solo only: a trunk with every garment there is, on the character
# page. Nothing of it is theirs, and what they really wear comes back with the lid.
func try_clothes():
	if net or voyage or fight.player.health<=0 or stage.at_it:
		return
	book.try_on(not book.trying)
	book.shown_body = hero.body
	refresh()
	fight.log_event("Development · Every garment there is. All clothes again on the panel for your own" if book.trying else "Development · Back in your own clothes")
	if book.trying and not (panel.visible and panel.page=="character"):
		open_page("character")

func steer(on: bool):
	following = on
	Input.set_default_cursor_shape(Input.CURSOR_CROSS if on else Input.CURSOR_ARROW)

# The right button or Space, held: stop dead and turn away from the cursor.
# Steering stays on, so whoever was running runs on when it is let go.
func take_aim():
	if aboard() or (net and not net.online) or orders.leading() or fight.player.health<=0 or stage.at_it or talk.visible or system.visible or (landmarks and landmarks.visible) or (forecast and forecast.visible):
		return
	tending = false
	fight.care.release()
	fight.archery.begin(fight)

func let_go():
	if fight.archery:
		fight.archery.release(fight)

# Whatever the hands are at ends: a bow held up, an ember. The feet go on.
# Opening a page, picking something up and speaking to somebody come here and
# not to stop(), so that nobody who is running is ever stopped by a key (0.59.1).
func free_hands():
	if fight.archery:
		fight.archery.lower()
	if net and net.online and fight.care.self_active:
		net.send("mend","","off")
	fight.care.release()

# Dead still. For Esc, for what is done standing (resting, a work, the System
# window), and for being put somewhere else.
func stop():
	if net and net.online and fight.care.self_active:
		net.send("halt")
		fight.care.release()
	free_hands()
	following = false
	motion.velocity = Vector2.ZERO
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func under_way() -> bool:
	if aboard():
		return following
	return following or fight.care.self_active or motion.velocity.length()>.3 or (fight.archery!=null and fight.archery.aiming)

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if net and net.online:
			net.send("halt")
		stop()
		persist()

func _exit_tree():
	persist()
	Reading.close()

func _unhandled_input(event):
	if voyage:
		voyage.input(event)
		return
	if net and not net.online:
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			net.give_up()
		return
	var typing: bool = net!=null and net.lobby.input.visible
	var writing: LineEdit = talk.question if talk.typing() else net.roster.find if net and windows.typing() else null
	if writing:
		if event is InputEventKey:
			if event.pressed and event.keycode==KEY_ESCAPE:
				writing.release_focus()
			return
		if event is InputEventMouseButton and event.pressed:
			writing.release_focus()
	if typing and not event is InputEventMouseButton:
		return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				# Selection is separate from steering, striking and care.
				if net and event.is_command_or_control_pressed():
					net.select_at(event.position)
					return
				if talk.visible and not typing:
					# Still running: the click stops you, and they go on talking.
					if following:
						steer(false)
					else:
						talk.hide()
					return
				if landmarks and landmarks.visible:
					landmarks.hide()
					return
				if forecast and forecast.visible:
					forecast.hide()
					return
				var id := "" if stage.at_it or orders.leading() else nearby_resident()
				if not typing and id and fight.player.health>0:
					var target: Vector2 = camera.unproject_position(neighbors.somebody(id).position+Vector3.UP)
					if target.distance_to(event.position)<get_viewport().get_visible_rect().size.y*.85/zoom:
						# A click always ends a run, on somebody or not. E does not.
						stop()
						converse(id)
						return
				var stand = null if typing or stage.at_it or orders.leading() else reading_here()
				if stand and camera.unproject_position(stand.global_position+Vector3.UP*stand.TOP).distance_to(event.position)<get_viewport().get_visible_rect().size.y*.7/zoom:
					stop()
					read_book(stand.book)
					return
				# A fish on the line is played with the cursor, and nobody walks off by a click.
				if following or not stage.pointing():
					steer(not following and (fight.player.health>0 or drift.out()))
			MOUSE_BUTTON_RIGHT: take_aim()
			MOUSE_BUTTON_WHEEL_UP: zoom -= event.factor
			MOUSE_BUTTON_WHEEL_DOWN: zoom += event.factor
	if (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT or event is InputEventKey and event.keycode==KEY_SPACE) and not event.pressed:
		let_go()
	if event is InputEventKey and event.keycode==KEY_T and not event.pressed:
		emotes.hold(false)
	if event is InputEventMagnifyGesture:
		zoom /= event.factor
	if event is InputEventKey and event.pressed and not event.echo:
		if reader.key(event.keycode):
			return
		match event.keycode:
			KEY_ESCAPE:
				# First whatever is open closes, and whoever is running runs
				# on. Then it stops you. With nothing left to end, it is the
				# way to the System window.
				if drift.not_yet():
					pass
				elif emotes.open or talk.visible or windows.any() or system.visible or dev.visible or (landmarks and landmarks.visible) or (forecast and forecast.visible):
					emotes.put(false)
					talk.hide()
					windows.close()
					if landmarks:
						landmarks.hide()
					if forecast:
						forecast.hide()
					system.hide()
					dev.hide()
				elif orders.leading():
					orders.let_go()
				elif stage.at_it or under_way():
					if stage.at_it:
						work("leave")
					stop()
				else:
					open_page("system")
			KEY_I: open_page("satchel")
			KEY_K:
				if not event.shift_pressed and not event.is_command_or_control_pressed():
					open_page("keys")
			KEY_L:
				if not event.shift_pressed:
					open_page("ledger")
			KEY_M:
				if not event.is_command_or_control_pressed():
					open_page("map")
			KEY_0, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
				# Answers in a conversation, and the bar at any other time (bar.gd). After
				# it come the orders for whoever walks with them (orders.gd).
				# With T held they are neither (emote_panel.gd).
				if emotes.held:
					emotes.number(event.keycode-KEY_0,event.shift_pressed)
				elif talk.visible:
					talk.pick(event.keycode-KEY_0)
				elif not event.is_command_or_control_pressed():
					bar.number(event.keycode-KEY_0,event.shift_pressed)
					orders.number(event.keycode-KEY_0)
			KEY_A:
				if not event.is_command_or_control_pressed():
					open_page("abilities")
			KEY_E:
				if not event.shift_pressed:
					interact()
			KEY_SPACE:
				if fight.player.health<=0:
					drift.ask()
				else:
					take_aim()
			KEY_T:
				if not event.is_command_or_control_pressed():
					emotes.hold(true)
			KEY_Q:
				if event.is_command_or_control_pressed():
					pass
				elif stage.at_it and fight.player.health>0:
					# At a work the hands are full, and it changes what is in them.
					work("swap")
				else:
					toggle_tool(Tools.BOW)
			KEY_V: turn_view()
			KEY_F:
				if not event.is_command_or_control_pressed():
					toggle_torch(event.shift_pressed)
			KEY_F3: set_readout(not debug)
			KEY_F4: survey(not surveying)
			KEY_C:
				if not event.shift_pressed and not event.is_command_or_control_pressed():
					open_page("character")
			KEY_G:
				if event.shift_pressed:
					show_gear(not book.geared)
			KEY_B:
				if not event.shift_pressed:
					fight.log_event(bearing())
			KEY_F12:
				# Everything for development, which had a key each until 0.103.
				if event.shift_pressed:
					dev.toggle()
			KEY_F6:
				if net:
					net.return_to_select()
			KEY_O:
				open_page("travelers")
			KEY_S, KEY_U:
				if net and not event.is_command_or_control_pressed():
					if net.selected:
						net.toggle_share(net.selected,event.keycode==KEY_S)
					else:
						fight.log_event("⌘/Ctrl-click a traveler first, or press O")
			KEY_P:
				# Past whoever is in the way without breaking stride (world.gd).
				if net:
					net.send("pull")
			KEY_EQUAL, KEY_PLUS: zoom -= 1
			KEY_MINUS: zoom += 1
			KEY_F11:
				toggle_fullscreen()
	zoom = clampf(zoom,11,22)

# ---------------------------------------------------------------- settings
# From the keys above and the System window, which must agree. Kept on this
# computer beside the sound's, for solo and online play alike, and never by a
# test's own scene.

func turn_view():
	set_view((view_index+1)%VIEWS.size())

func toggle_fullscreen():
	stop()
	display.toggle()

# Which way the camera looks, in degrees west of north: as chosen, or round the
# lighthouse gallery with whoever walks there (vista.gd).
func usual() -> float:
	return VIEWS[view_index]

func turn() -> float:
	return vista.facing if vista and vista.swung>0 else usual()

func set_view(index: int):
	view_index = index
	camera.rotation_degrees = Vector3(-motion.PITCH,turn(),0)
	sync_view()
	keep_setting("view",VIEWS[view_index])

func set_readout(on: bool):
	debug = on
	keep_setting("readout",on)

func set_lightning(on: bool):
	skies.flashes = on
	keep_setting("lightning",on)

func keep_setting(key: String,value):
	if get_tree().current_scene==self:
		Profile.keep(net,"picture",{key:value})

func recall_settings():
	if get_tree().current_scene!=self:
		return
	var file := ConfigFile.new()
	file.load(Profile.FILE)
	view_index = maxi(0,VIEWS.find(file.get_value("picture","view",VIEWS[view_index])))
	debug = str(file.get_value("picture","readout",false))=="true"
	if not display.recalled:
		display.recall(file)
	recall_looks()

# What has to wait until there is a sky and a meadow to tell it to.
func recall_looks():
	if get_tree().current_scene!=self or not skies:
		return
	var file := ConfigFile.new()
	file.load(Profile.FILE)
	skies.flashes = str(file.get_value("picture","lightning",true))!="false"
	display.dress()

func quit():
	persist()
	get_tree().quit()

# Whatever is open closes, for something that stands alone.
func make_way():
	survey(false)
	talk.hide()
	if voyage and voyage.parley.visible:
		voyage.close()
	system.hide()
	dev.hide()
	if landmarks:
		landmarks.hide()
	if forecast:
		forecast.hide()
	windows.close()

# The list of places (landmarks.gd), from the development panel. whom: a game master
# sends somebody there, or everybody near them, and stays where they are.
func open_landmarks(whom:=""):
	if not landmarks:
		list_places()
	landmarks.whom = whom
	make_way()
	stop()
	landmarks.toggle()

func list_places():
	landmarks = preload("res://landmarks.gd").new()
	landmarks.shared = net!=null
	add_child(landmarks)
	landmarks.chosen.connect(go_see)

# Any weather at once (forecast.gd), likewise.
func open_forecast():
	make_way()
	stop()
	forecast.toggle()

func go_see(title: String,at: Vector2,what:="",id:=""):
	if fight.player.health<=0:
		return
	if net and landmarks and landmarks.whom:
		net.master("send",id+" "+landmarks.whom)
		return
	if net:
		# The server moves them, if it allows that at all (world.gd go_at_once).
		talk.hide()
		stop()
		net.send("goto",id)
		return
	arrive(at)
	fight.log_event("Landmark · "+title)
	if what in ["canoe","river","narrows","crosswind","refuge"]:
		bring_canoe(what)

# Development, solo only: a canoe on the shore, to try out (canoe/trip.gd). Loaded here,
# so that there is nothing of it anywhere before it is asked for.
func bring_canoe(place:="canoe"):
	canoe = load("res://canoe/trip.gd").new()
	add_child(canoe)
	canoe.begin(self)
	arrive_at(canoe.put_out(place))

# Whether they sit in it, with both hands on the paddle.
func aboard() -> bool:
	return canoe!=null and canoe.afloat

# Solo development jump to a region marker, for testing the world. The panel
# goes to the next named region in turn; `-- --at=id`
# starts at the first marker of region id. It is not part of the
# game and does nothing online.
func jump(region: String):
	if net or fight.player.health<=0:
		return
	var list: Array = motion.map.region_list()
	if list.is_empty():
		fight.log_event("No tile has a region marker yet.")
		return
	var target := -1
	if region and region!="-":
		for i in list.size():
			if list[i].region==region:
				target = i
				break
		if target<0:
			fight.log_event("No region marker for “%s”." % region)
			return
	else:
		var step := -1 if region=="-" else 1
		var count := list.size()
		target = posmod(jumped+step,count) if jumped>=0 or step>0 else count-1
	jumped = target
	var mark: Dictionary = list[target]
	arrive(mark.at)
	fight.log_event("Development · %s · %s" % [Content.names().regions.get(mark.region,mark.region),mark.name])

func arrive(at: Vector2):
	if canoe:
		canoe.put_away()
	arrive_at(at)

func arrive_at(at: Vector2):
	talk.hide()
	stop()
	motion.ensure_at(at)
	motion.point = motion.resume(at)
	fight.engaged = null
	motion.velocity = Vector2.ZERO
	if stream:
		stream.update(motion.point)
	persist()
	present(Vector2.ZERO,0.0)

# Development, solo only: to a work by its id.
func visit(id: String):
	var found: Array = stage.places.filter(func(p): return p.id==id)
	if net or found.is_empty() or fight.player.health<=0:
		fight.log_event("No work called “%s” in making.json." % id)
		return
	arrive(found[0].stand)

func survey(enabled: bool):
	var was := surveying
	surveying = enabled
	hud.visible = not enabled and (not voyage or voyage.armed())
	dock.visible = not enabled
	if net:
		net.lobby.visible = not enabled
	if enabled:
		reader.finish()
		talk.hide()
		system.hide()
		dev.hide()
		windows.clear()
	elif was:
		windows.back()

# Where this is, in words. Place names come from data/names.json; on the
# tiles, region markers.
func whereabouts() -> String:
	var marked: String = motion.map.region_at(motion.point) if motion.map else ""
	var words: String = Content.names().regions.get(marked,marked)
	return words.left(1).to_upper()+words.substr(1)

func bearing() -> String:
	return whereabouts()+signpost()+(" · N up, E right" if view_index==0 else " · N upper right, E lower right")

# Which way the nearest signpost is, when one stands in the land about.
const POINTS := ["north","north-east","east","south-east","south","south-west","west","north-west"]
func signpost() -> String:
	var post: Node3D = waymark.nearest(motion.point,420.0) if waymark and motion.storey==0 else null
	if not post:
		return ""
	var way: Vector2 = waymark.spot(post)-motion.point
	if way.length()<waymark.REACH:
		return ""
	var turn := posmod(roundi((PI*.5-way.angle())/(TAU/8)),8)
	return " · A signpost %d m %s" % [maxi(1,roundi(way.length()/10))*10,POINTS[turn]]

func screen_heading(offset: Vector2,height: float) -> Vector2:
	var heading: Vector2 = motion.steer(offset,height)
	if turn()!=0:
		heading = heading.rotated(deg_to_rad(turn()))
	# With the camera lifted the traveller is no longer mid-screen and the
	# ground is seen at a shallower angle: steer by where the cursor points.
	if vista and vista.lift>0:
		var size := get_viewport().get_visible_rect().size
		var lifted: Vector2 = vista.heading(offset+size*.5,hero.position,height)
		var blend := smoothstep(0.0,.08,vista.lift)
		var length := lerpf(heading.length(),lifted.length(),blend)
		if not heading.is_zero_approx() and not lifted.is_zero_approx():
			heading = Vector2.from_angle(lerp_angle(heading.angle(),lifted.angle(),blend))*length
		elif blend>=.5:
			heading = lifted
	return heading

# Which way the cursor is from them on the ground, for somebody who points (feelings.gd).
func pointed_at() -> Vector2:
	var size := get_viewport().get_visible_rect().size
	return screen_heading(cursor()-size*.5,size.y)

# Pointing at whoever is beside you is pressing on them, and not only pointing past them
# (grip.gd): what you fight, whoever your hand is on, and with an ember in hand somebody
# hurt. spot: where the cursor is, in metres from their feet, or nowhere. It only ever turns
# or firms a way that they steer. A thumb's stick says a way and no place, so it counts as a
# cursor far out on that side.
const BEYOND := 9.0
func bear_on(heading: Vector2,spot: Vector2) -> Vector2:
	if not following or fight.player.health<=0 or aboard() or fight.archery.bow or orders.leading():
		return heading
	var near := beside()
	if near.is_empty() or not spot.is_finite():
		return heading
	var them: Vector2 = near[0]
	for other: Vector2 in near:
		if spot.distance_squared_to(other)<spot.distance_squared_to(them):
			them = other
	return Grip.press(heading,spot,them)

# What of the land lies under a spot on the screen, at the height of their middle.
func under(at: Vector2) -> Vector2:
	var eye = Plane(Vector3.UP,hero.position.y+.85).intersects_ray(camera.project_ray_origin(at),camera.project_ray_normal(at))
	return Vector2(eye.x-hero.position.x,hero.position.z-eye.z) if eye!=null else Vector2.INF   # above the horizon, from high ground

# From one's own feet to each of them.
func beside() -> Array:
	var out := []
	var here: Vector2 = motion.point
	if fight.engaged and fight.engaged.health>0:
		out.append(fight.engaged.point-here)
	if fight.care.at.is_finite():
		out.append(fight.care.at-here)
	elif fight.care.equipped(book):
		var hurt: Array = net.prediction.hurt(motion,Grip.NEAR) if net else patients().filter(func(one): return one.player.health<one.player.vitality and one.motion.point.distance_to(here)<Grip.NEAR and motion.shares_space(one.motion)).map(func(one): return one.motion.point)
		# And whoever works the land and lies there (ailing.gd), or Barrow.
		if net and motion.storey==0:
			for id in Residents.near(here,Grip.NEAR):
				# Not somebody a Healer who has had theirs today passes over.
				if Residents.PEOPLE[id].get("hurt",false) and not (Ailing.row(id) and Ailing.learned(book,today())):
					hurt.append(Residents.PEOPLE[id].place)
		for p: Vector2 in hurt:
			out.append(p-here)
	return out

# A headless window has no cursor of its own, so tests answer for it.
func cursor() -> Vector2:
	return touch.cursor() if touch else get_viewport().get_mouse_position()

# What the button for E says, or nothing. There is no E on a touch screen.
func say(prompt: String):
	action.text = Touch.plain(prompt) if touch else prompt

# On a phone an open window takes up the room of everything else.
func crowded() -> bool:
	return touch!=null and touch.covers()

# Where the cursor steers from. In a conversation or among the emotes it is picking
# something, not pointing the way: whoever runs holds the course they were on GLANCE ticks
# before it got there, which is about when it set off. So they do while they
# have hold of the map. The windows are glass while running, and it steers
# through them (windows.gd).
const GLANCE := 20
var trail: Array[Vector2] = []

func pointer() -> Vector2:
	var at := cursor()
	if not following or (fight.archery and fight.archery.aiming):
		trail.clear()
		return at
	if trail and over_window(at):
		return trail[0]
	trail.append(at)
	if trail.size()>GLANCE:
		trail.pop_front()
	return at

func over_window(at: Vector2) -> bool:
	if windows.busy():
		return true
	for window in [talk,dev,emotes,voyage.parley if voyage else null]:
		if window and window.visible and window.get_global_rect().has_point(at):
			return true
	return false

# How far the cursor is from the traveller on the screen. They stand at its
# middle, except where the view is lifted (vista.gd).
func from_hero() -> float:
	if touch and touch.aims():
		return touch.pull()*get_viewport().get_visible_rect().size.y
	return cursor().distance_to(camera.unproject_position(hero.position+Vector3.UP*.85))

# Which way whoever steers is to go: toward the cursor, or as a thumb says.
# firm: and onto whoever is beside them (bear_on).
func wanted(firm:=false) -> Vector2:
	if touch and following:
		var way: Vector2 = touch.heading()
		return bear_on(way,way.normalized()*BEYOND) if firm else way
	var size := get_viewport().get_visible_rect().size
	var at := pointer()
	var heading := screen_heading(at-size*.5,size.y)
	return bear_on(heading,under(at)) if firm else heading

func _physics_process(dt: float):
	if voyage:
		voyage.step(dt)
		return
	var viewport := get_viewport()
	var size := viewport.get_visible_rect().size
	if drift and drift.own and fight.player.health>0:
		drift.end()
	if aboard() and fight.player.health<=0:
		canoe.spill()
	var before: Vector2 = motion.point
	var heading := wanted(true)
	if touch and touch.aims():
		heading = -touch.shot().normalized()
	if stage and not following:
		heading = stage.steer(heading,cursor()-size*.5)
	if net:
		net.play(heading,dt)
		return
	steps += 1
	making.settle(steps)
	if book.moon.on and Moonlight.burn(book,dt):
		persist()
	if book.loan.on and Loan.run(book,dt):
		persist()
	fight.roster.hour = clock.hour
	fight.roster.sight.look(clock.hour,clock.moonlight(clock.hour,clock.moon),fight.roster.clock,[[motion.point,fight.player.facing,book.torch_gives(),fight.care.shines(book),motion.rain(),preload("res://shun.gd").blue(Moonlight.shown(book))]] if fight.player.health>0 and motion.storey==0 else [])
	sunfire.shine(fight.roster.sight)
	if fight.player.health>0:
		var spirit: float = fight.player.spirit
		var hp: float = fight.player.health
		var balance: float = fight.player.balance
		var facing: Vector2 = fight.player.facing
		if fight.archery.aiming:
			fight.archery.point(fight,heading,from_hero()/size.y)
			heading = Vector2.ZERO
		if named.sure:
			for s in fight.roster.list:
				if Named.CREATURES.has(s.definition.id):
					s.health = mini(s.health,1)
		if aboard():
			# The world goes on round them. Their own way is the canoe's.
			motion.velocity = Vector2.ZERO
			fight.step(Vector2.ZERO,false,dt)
			canoe.step(heading,following,dt)
			heading = Vector2.ZERO
		else:
			fight.step(heading,following,dt)
			if canoe:
				canoe.block(before)
		if helper_hurt and helper_level==motion.storey:
			motion.block(before,[helper_at])
		if hurt_friends:
			motion.block(before,hurt_friends.places())
		motion.carry(making.tow("")*dt)
		make(heading)
		if motion.map.gates and motion.point!=before and book.Toll.watch(book):
			persist()
		if motion.point!=before and not aboard():
			book.walks.tread(motion.point)
		var damaged: bool = hp>fight.player.health
		if fight.care.self_active or fight.care.target or patients():
			tend(heading,following and not aboard(),dt)
		if helper_hurt:
			helper_hurt.care.advance(helper_state,dt)
			Loan.grow(helper_hurt,dt)
		if hurt_friends:
			hurt_friends.step(dt)
		recover(dt)
		save_clock += dt
		dirty = dirty or spirit!=fight.player.spirit or before!=motion.point or hp!=fight.player.health or balance!=fight.player.balance or facing!=fight.player.facing
		if damaged or balance>fight.player.balance or (save_clock>=.25 and dirty):
			persist()
		if fight.player.health<=0:
			stop()
	else:
		fight.step(Vector2.ZERO,false,dt)
		make(Vector2.ZERO)
		var body: Vector2 = drift.own.home if drift.own else motion.point
		var lies: Vector2 = lagoon.bring(motion,body,dt) if (drift.own.level if drift.own else motion.storey)==0 else body
		if (drift.own.level if drift.own else motion.storey)==0:
			lies = Dragged.advance(fight,lies,[],dt)
			for cry in fight.cries:
				if cry[2]!=Dragged.DRAGGED:
					fight.log_event(cry[2])
			fight.cries.clear()
			if fight.hold and fight.hold.held:
				book.walks.tread(lies)
				furrows.press("",lies,fight.roster.clock)
		if lies!=body:
			if drift.own:
				drift.own.home = lies
			else:
				motion.point = lies
			dirty = true
		if drift.own:
			drift.drift(heading,following,dt)
			save_clock += dt
	if fight.player.health>0 and fight.hold:
		Dragged.over(fight)
	if steps%30==0:
		if furrows.lines:
			furrows.tidy(fight.roster.clock)
		furrowed = [] if drift and drift.out() else furrows.about(motion.point,fight.roster.clock,fight.roster.sight)
	if friend:
		friend.advance(dt)
	if daze:
		daze.advance(before,heading,following,dt)
	tide()
	shine(dt)
	steep(dt)
	live(dt)
	if fight.player.health>0 and not weather.bare and not aboard():
		weather.trails.walk("",motion.point,motion)
	weather.trails.settle(weather,steps)
	if steps%World.WEATHER_TICKS==0:
		weathered()
	present(motion.point-before,dt)

var below_field := false     # solo: whether they are in the Fallow (fallow.gd)
# Solo: once a second, what the weather does to a traveller (world.gd rained_on
# and thawed do the same on the server).
func weathered():
	weather.follow(clock)
	var over := Needs.tidy(book,today())
	if over[1]:
		fight.log_event(over[1])
	if Services.grounded(book,World.WEATHER_TICKS*World.DT,motion.velocity.length()>.1 or fight.engaged!=null or stage.at_it) or over[0]:
		persist()
	var heard := Hearsay.found(book,motion.point) if fight.player.health>0 else ""
	if heard:
		fight.log_event(heard)
		persist()
	if not Moonlight.idle(book):
		if Moonlight.pass_by(book,World.WEATHER_TICKS*World.DT,clock.hour,clock.day):
			persist()
		var said := Moonlight.noticed(book)
		if said:
			murmurs.say(said[0],said[1])
	if get_tree().current_scene==self:
		weather.new_stars.tidy(weather.day)
		if weather.new_stars.changed:
			weather.new_stars.changed = not Vault.write_json("user://"+weather.new_stars.FILE,weather.new_stars.record())
	if Loan.pay(book,World.WEATHER_TICKS*World.DT):
		persist()
	var was_below := below_field
	below_field = Fallow.holds(motion)
	if below_field:
		if not was_below:
			fight.log_event(Fallow.line("in"))
		var out := Fallow.dims(book)
		if out:
			fight.log_event(out)
			refresh()
			persist()
	Sunfire.rained_on(book,motion.rain())
	if Sunfire.tend(book):
		refresh()
		persist()
	if fight.player.health>0 and book.holding(book.TORCH) and not book.fire.hers and weather.douses(motion.rain(),World.WEATHER_TICKS*World.DT,randf()) and book.hold(book.TORCH,""):
		refresh()
		fight.log_event(weather.DOUSED)
		persist()
	if book.holding(book.TORCH):
		# Their torch burns down (torch.gd; world.gd burned_down on the server).
		var was: int = book.torch_stage()
		var word := Torch.burn(book,World.WEATHER_TICKS*World.DT*Torch.haste(book)*fight.Tales.thirst(fight.roster,motion.point))
		if word:
			fight.log_event(word)
		if word or book.torch_stage()!=was:
			refresh()
			persist()
		else:
			if aboard():
				canoe.burn()         # theirs stands at the bow
			else:
				hero.show_torch(book.holding(book.TORCH),book.torch_told())
			dirty = dirty or fposmod(book.burned,Torch.KEEPS_COUNT)<1.0
	var from: Vector2 = motion.point
	var line := "" if canoe and canoe.minds() else Services.ice(book,fight.engaged!=null)
	if line:
		fight.log_event(line)
	if motion.point!=from:
		stop()
		if stream:
			stream.update(motion.point)
		refresh()
		persist()

# Solo: whatever the hero has their hands on. Told to the stage as a client
# would be told, so what works here works there.
func make(heading: Vector2):
	if making.works.is_empty():
		return
	making.know("",fight,book,heading,following)
	making.step(Hands.DT,{"hour":clock.hour,"moon":clock.moon,"tide":preload("res://sea.gd").tide_at(clock.hour)})
	making.gossip("")
	if making.settle_up("",func(items): mark_bundle(motion.point,items)):
		refresh()
		persist()
	if steps%Hands.EVERY==0 or making.hurried:
		making.hurried = false
		var told: PackedByteArray = making.message("")
		if told:
			stage.receive(Protocol.decode_work(told,stage.spots))

# E, Q or Esc at a work: begin, press, swap or leave.
func work(key: String):
	if key=="press":
		stage.pressed()
	# A torch is put out for it, and one kind asks twice.
	if key=="begin" and stage.takes_hands() and not surely():
		return
	if net:
		net.send("work",stage.id(),key)
	elif making.ask("",stage.id(),key):
		tending = false
		refresh()
		persist()

# Solo: the residents go about their day, and stop for whoever speaks.
func live(dt: float):
	bring_home(dt)
	rekindle(dt)
	look_up(dt)
	if not folk or not folk.active:
		return
	var near := [motion.point] if fight.player.health>0 and motion.storey==0 else []
	var held := {talk.speaker:motion.point} if talk.visible else {}
	folk.step(dt,clock.hour,near,held)
	coach.step(dt,clock.day,near,held)
	if coach.fight:
		Loan.grow(coach.fight,dt)
	ailing.step(dt,clock.day,near,func(): return {"you":book})
	beckon.step(dt,near,func(_who): return book)
	if ailing.changed:
		ailing.changed.clear()
		refresh()
	if coach.changed and get_tree().current_scene==self:
		coach.changed = not Vault.write_json("user://"+Coach.FILE,coach.short)
	for line in folk.said:
		if not Needs.settled(book,line,today()):
			murmurs.say(line[0],line[1])
	folk.said.clear()

# The kneeling company's fire (sunfire.gd), playing alone.
func rekindle(dt: float):
	var by: bool = fight.player.health>0 and motion.storey==0 and motion.point.distance_to(Sunfire.hearth())<World.INTEREST
	if (by or sunfire.busy()) and sunfire.step(dt,[["you",book]] if by else [],fight.roster):
		refresh()
		persist()
	hearth_view.high = sunfire.high

# What answers round the Upper Lakes (upper.gd), playing alone.
func look_up(dt: float):
	var here := [[motion.point,motion.velocity.length()]] if fight.player.health>0 and motion.storey==0 else []
	if upper.busy() or here and here[0][0].distance_to(Upper.island())<Upper.SEEN:
		upper.step(dt,clock.hour,here)
	upper_view.told(motion.point,upper.told(motion.point))

# To the fire at the Open Camp: light it, or lay it for whoever is next.
func tend_fire(what: String):
	free_hands()
	if net:
		net.send(Upper.VERB,"",what)
		return
	var word := upper.tend(motion.point,motion.storey,what)
	if word:
		fight.log_event(word)

func fire_here() -> String:
	return upper_view.offer(motion) if upper_view and not threatened() else ""

# The lost lights (strays.gd), playing alone. Drawn like anybody's (wisp_view.gd).
func bring_home(dt: float):
	var here := [["you",book]] if book.strays.asked else []
	if here and steps%30==0:
		strays.look_round(clock.hour,here,[])
	if strays.busy() and strays.step(dt,clock.hour,here,folk.said):
		persist()
	if drift and steps%3==0 and (strays.out or beckon and beckon.out() or drift.others):
		var lights: Array = strays.about(motion.point,World.INTEREST)+(beckon.about("you",motion.point,World.INTEREST) if beckon else [])
		drift.receive(lights.map(func(l): return [l[0],motion.point+l[1]]),steps)

# Online: where the server says the residents near us are. One who should be
# in sight here but was not sent has gone somewhere out of sight.
func settle_folk(rows: Array):
	if drift:
		drift.told = rows.map(func(r): return r[0])
	var seen := {}
	motion.bodies.clear()
	for r in rows:
		var person: Dictionary = Residents.PEOPLE.get(r[0],{})
		if person.is_empty():
			continue
		seen[r[0]] = true
		Residents.put(r[0],r[1])
		person.heading = r[2]
		person.walking = r[3]
		person.solid = r[4]
		person["seated"] = r.size()>5 and r[5]
		person["hurt"] = r.size()>7 and r[7]
		person["mending"] = r.size()>8 and r[8]
		if person.drives:
			person["fallen"] = r.size()>6 and r[6]
			if r[4]:
				motion.bodies.append_array(Haul.bulk(r[1],r[2],person.fallen))
		elif r[4]:
			motion.bodies.append(Vector3(r[1].x,r[1].y,folk.SOLID))
	for id in Residents.near(motion.point,World.INTEREST-5):
		if not seen.has(id):
			Residents.put(id,folk.AWAY)
			Residents.PEOPLE[id].walking = false

# Solo: the glass on the lighthouse (0.62, sunglass.gd; world.gd shine does
# the same on the server). The development helper can stand at it too.
var glass
func shine(dt: float):
	if not glass.present():
		return
	var near := []
	if fight.player.health>0 and motion.point.distance_to(glass.centre)<World.TOWER:
		near.append(["you",motion.point,motion.storey,Sunglass.brings(book)])
	if helper_at.is_finite() and helper_at.distance_to(glass.centre)<World.TOWER:
		near.append(["helper",helper_at,helper_level,-1])
	for event in glass.advance(dt,clock.hour,Sunglass.hidden(weather,glass.centre),near):
		if event[0]=="call":
			var lines: Array = Coal.DATA.keeper.calls[event[1]]
			murmurs.say(Coal.DATA.keeper.resident,lines[randi()%lines.size()])
		elif event[1]=="you":
			if event[0]=="lit":
				Coal.light(book)
				persist()
			elif event[0]=="lamp":
				Coal.rekindle(book,"lamp")
				persist()
			elif event[0]=="torch":
				Sunfire.light(book)
				persist()
			else:
				fight.log_event(Coal.DATA[event[0]])
			refresh()
	set_glass(glass.state() if glass.busy() else [])

# Solo: the pool on the hill (moonpool.gd; world.gd steep does the same on the
# server), and what the traveller has of its light.
var pool
func steep(dt: float):
	if pool.busy() or steps%World.LOOK_ROUND==0 and pool.within(motion.point,Moonlight.POOL.near):
		var may: bool = fight.player.health>0 and Moonlight.due(book)
		if pool.advance(dt,Moonlight.moonlit_night(clock.hour,clock.moon),[["you",motion.point,may,Moonlight.warm(book),Moonlight.empty_handed(book)]] if motion.storey==0 else []):
			Moonlight.give(book,clock.day)
			persist()
	set_moonlight(Moonlight.shown(book,pool.climbed("you")),pool.eggs)

# How far up the traveller the blue stands and how bright the eggs are, from the
# solo game or the server's snapshot.
func set_moonlight(shown: Array,eggs: float):
	hero.moonlit(shown)
	if pool_view:
		pool_view.eggs = eggs

# Whether a place is lit by moonlight, for whatever only shows in it.
func moonlit(p: Vector2,storey:=0) -> bool:
	var bearers := []
	for actor in [hero]+(net.others.values() if net else []):
		if actor==hero and drift and drift.out():
			continue             # it stays with the body, not with the light
		if actor.moon and motion.map.connected(p,storey,motion.point if actor==hero else actor.point,motion.storey):
			bearers.append([motion.point if actor==hero else actor.point,actor.moon.shown])
	return Moonlight.falls_on(p,bearers)

# A Healer's ember in the palm. In the hall of the lighthouse a Traveller's
# coal is out as well, as warm as it is by now.
func hold_out(anyhow:=false):
	var coal: bool = book.coal_title()!="" and in_the_hall(motion.point,motion.storey)
	if book.has_ember() and not (book.dark and book.profession=="Fighter"):
		hero.warm_ember(float(not book.dark),1.0 if book.dark else book.ember())
	else:
		hero.warm_ember(coal_heat(motion.point))
	if anyhow or hero.holding_stone()!=(book.stone or coal):
		hero.show_stone(book.stone or coal)

func in_the_hall(p: Vector2,level: int) -> bool:
	return glass.present() and level==0 and p.distance_to(glass.centre)<Sunglass.HALL

# The one in the light glows with what the glass has given it.
func coal_heat(p: Vector2) -> float:
	if lighthouse_view and lighthouse_view.glass_state.size()==6 and p.distance_to(lighthouse_view.centre+lighthouse_view.light_at())<1.6:
		return lerpf(.10,.95,lighthouse_view.heat)
	return .10

# What the glass is doing, from the solo game or the server's snapshot.
func set_glass(state: Array):
	if lighthouse_view:
		lighthouse_view.glass_state = state

# Solo: whether there is a way over the lagoon (world.gd tide).
func tide():
	if steps%World.LOOK_ROUND==0:
		lagoon.look(motion.map,clock.hour,clock.moon)
		if motion.lit>0 and not lagoon.open and Lagoon.on_rocks(motion) and Lagoon.moonless(clock.hour,clock.moon):
			book.led = Moonlight.night_of(clock.day)

# Whoever is about with a light of their own, for the rocks it shows (lagoon.gd):
# east, south, how far, and how strong it is by now.
func lights_of_their_own() -> Array:
	var out := []
	for actor in [hero]+(net.others.values() if net else []):
		if actor.moon and actor.moon.own and actor.moon.level>0:
			var at: Vector3 = actor.global_position
			out.append(Vector4(at.x,at.z,actor.moon.reach,smoothstep(0.0,.12,actor.moon.level)*lerpf(.4,1.0,actor.moon.level)))
	return out

# Development, solo only: lends them what ten lessons on the hill would
# bring, until it is pressed again or the game is closed. SPOILERS: moonlight.gd.
func lend_light():
	if net:
		return
	if Moonlight.lent:
		Moonlight.put_out(book)
	Moonlight.lent = not Moonlight.lent
	refresh()
	fight.log_event("Development · the hill’s light is lent to you until you quit" if Moonlight.lent else "Development · the hill’s light is given back")

# Development, solo only: makes them a Fighter of 500 ranks who can borrow
# from the Sun, pressed again a healer who can from the Moon, with three friends who
# are hurt, and then whoever they were. Nothing is saved in between.
var hurt_friends             # hurt_friends.gd
func try_loan():
	if net or voyage or aboard() or fight.player.health<=0 or stage.at_it:
		return
	if book.lent or book.trying or errand:
		fight.log_event("Development · first give back the clothes, the weapon or the errand you are trying")
		return
	free_hands()
	if hurt_friends:
		hurt_friends.queue_free()
		hurt_friends = null
		Loan.give_back(book)
		fight.log_event("Development · you are yourself again, and owe nothing for the try")
		persist()
	elif book.before:
		Loan.end(book)
		Loan.try_on(book,Loan.FLOURISH)
		hurt_friends = load("res://hurt_friends.gd").new()
		hurt_friends.coast = self
		add_child(hurt_friends)
		hurt_friends.gather()
		fight.log_event("Development · a healer who can borrow from the Moon. Press into your friends. Again for yourself")
	else:
		Loan.try_on(book,Loan.KINDLE)
		fight.log_event("Development · a Fighter who can borrow from the Sun. Nothing is saved. Again for a healer")
	refresh()

# Development, solo only: goes through what comes before borrowing (strays.gd,
# sunfire.gd). First a healer of 500 ranks at each of the lost lights, by night with nothing
# lit, then a Fighter in the lighthouse at noon, and near the kneeling company at noon, there
# by night, and with their teacher. The sky is clear. After the last they are back where they
# stood, as they were, at the hour it was. Nothing is saved in between.
var errand := {}             # the hour and the place before, and which is being tried
const ERRANDS := ["glass","noon","night","told"]
func try_errand():
	if net or voyage or aboard() or fight.player.health<=0 or stage.at_it:
		return
	if book.lent or book.trying or book.before and errand.is_empty():
		fight.log_event("Development · first give back the clothes, the weapon or the borrowing you are trying")
		return
	free_hands()
	strays.out.clear()
	sunfire = Sunfire.new()
	fight.led = false
	var lights: int = Strays.LIGHTS.size()
	var all := lights+ERRANDS.size()
	if errand.is_empty():
		errand = {"at":motion.point,"hour":clock.hour,"moon":clock.moon,"held":weather.held,"next":0}
		weather.held = "clear"
		try_as(Loan.FLOURISH)
		book.strays = Strays.blank()
		book.strays.asked = true
	elif errand.next>=all:
		Loan.give_back(book)
		clock.hour = errand.hour
		clock.moon = errand.moon
		weather.held = errand.held
		weather.follow(clock)
		var back: Vector2 = errand.at
		errand = {}
		arrive(back)
		refresh()
		fight.log_event("Development · you are yourself again, where and when you were")
		persist()
		return
	var n: int = errand.next
	errand.next += 1
	var line := ""
	if n<lights:
		var light: Dictionary = Strays.LIGHTS[n]
		book.strays.done.erase(light.id)
		book.show_stone(false)
		book.hold(book.TORCH,"")
		turn_to(22.5)
		arrive(light.way[0]+light.way[1].direction_to(light.way[0]).rotated(.9)*9.0)
		line = "Stand still in the dark."
	else:
		if n==lights:
			Loan.give_back(book)
			try_as(Loan.KINDLE)
		var step: String = ERRANDS[n-lights]
		book.fire = Sunfire.blank()
		book.fire.asked = true
		if step!="told":
			if book.torches()<2:
				book.add(book.TORCH)
				book.add(book.TORCH)
			if book.holding(book.TORCH)=="":
				book.hold(book.TORCH,"Left")
			book.burned = 0.0
		if step=="glass":
			turn_to(12.0)
			arrive(glass.centre+Vector2(0,-Sunglass.HALL+1.4))
			line = "Take your torch to the pale round."
		elif step=="told":
			book.hold(book.TORCH,"")
			book.fire.done = true
			turn_to(12.0)
			arrive(Residents.PEOPLE[Loan.ALL.kindle.teacher].place+Vector2(0,-2.0))
			line = "Talk to %s." % Residents.PEOPLE[Loan.ALL.kindle.teacher].title.get_slice(" ",0)
		else:
			book.fire.hers = true
			turn_to(12.0 if step=="noon" else 23.0)
			arrive(Sunfire.TRY)
			line = "Follow the stones to the fire that is out, and stand in the gap."
	refresh()
	fight.log_event("Development · %d of %d. %s Again for %s" % [errand.next,all,line,"the next" if errand.next<all else "yourself"])

# Somebody who could borrow this, and hasn't learned how.
func try_as(id: String):
	Loan.try_on(book,id)
	book.visits.erase(Loan.MARK+id)
	book.visits.erase(Loan.EARNED+id)

func turn_to(hour: float):
	clock.hour = hour
	clock.moon = 14.0
	weather.follow(clock)

# Development, solo only: leaves a helper standing where you are, or
# moves them there; asked for beside them, sends them away. They press whatever
# they stand on and count as company. Never online.
func place_helper():
	if net or fight.player.health<=0 or aboard():
		return
	if helper_at.is_finite() and helper_level==motion.storey and motion.point.distance_to(helper_at)<1.6:
		helper_at = Vector2.INF
		if helper:
			helper.queue_free()
			helper = null
		helper_hurt = null
		fight.log_event("The helper wanders off.")
		return
	helper_level = motion.storey
	helper_at = motion.point
	if not helper:
		helper = preload("res://traveler.gd").new()
		helper.play({"body":"human_m","guise":[1,0,0,0,7,0,0,0,0,0],"cloth":{"outer":"4a4f58","under":"8a7b5e"}})
		add_child(helper)
	helper.position = Vector3(helper_at.x,motion.height_at(helper_at),-helper_at.y)
	friend_here().stay()
	fight.log_event("A helper waits here, and will follow a wandering light. Again beside them sends them away.")

func friend_here():
	if not friend:
		friend = preload("res://friend.gd").new()
		friend.coast = self
	return friend

func look_at_them():
	if not wood_show:
		wood_show = load("res://grafted_show.gd").new()
		add_child(wood_show)
	if wood_show.waiting:
		return
	if not wood_show.next(self):
		wood_show.queue_free()
		wood_show = null

# Development, solo only: begins about twelve seconds in which the eyes are not to
# be trusted, and clears them again, or changes what kind (daze/daze.gd). Loaded
# here, so that there is nothing of it anywhere before it is asked for.
func be_dazed(other: bool):
	if net or voyage or fight.player.health<=0 or aboard():
		return
	if not dazing:
		dazing = load("res://daze/ready.gd").new()
		dazing.coast = self
		add_child(dazing)
	dazing.key(other)

# Development, solo only: puts the helper badly hurt before a Healer who has
# no Spirit left, to try by oneself what otherwise takes two (0.68, care.gd).
func hurt_helper():
	if net or aboard() or not fight.care.equipped(book):
		return
	if not helper_hurt:
		helper_hurt = Encounter.new(preload("res://motion.gd").new(),false)
	var facing: Vector2 = fight.player.facing
	var here: Vector2 = motion.point
	helper_at = Vector2.INF
	for i in 16:
		var spot: Vector2 = here+facing.rotated((i+1)/2*TAU/16*(1 if i%2 else -1))*1.5
		if motion.clear_spot(spot):
			motion.point = spot
			break
	place_helper()
	motion.point = here
	helper_hurt.motion.storey = helper_level
	helper_hurt.motion.point = helper_at
	helper_state = helper_hurt.player
	helper_state.facing = helper_at.direction_to(here)
	helper_state.health = 20.0
	fight.player.spirit = 0.0
	fight.player.quiet = Wardrobe.Training.SPIRIT.waits
	fight.care.release()
	fight.log_event("The helper is badly hurt, and your Spirit is out.")

# Whom a Healer can press into in solo play.
func patients() -> Array:
	return ([fight.care.practice_patient,helper_hurt,coach.fight if coach else null]+(ailing.bodies().map(func(b): return b.fight) if ailing and not Ailing.learned(book,today()) else [])+(hurt_friends.fights() if hurt_friends else [])).filter(func(one): return one!=null)

# Models only for the creatures in sight: the region holds thousands. Beyond
# the farthest corner at full zoom they go on living without being posed.
const SIGHT := 46.0
func show_creatures(dt: float):
	if serving or drift and drift.out():
		return
	var moonlit := []
	for actor in [hero]+(net.others.values() if net else []):
		if actor.moon and actor.moon.level>.5:
			moonlit.append([actor.global_position,actor.moon.reach,actor.moon.level])
	preload("res://grafted.gd").look_round(lamps.slots,motion.point,fight.player.facing,moonlit)
	var seen := {}
	for animal in in_sight():
		if animal.hidden or animal.unseen or stream and stream.hides(animal.point) or motion.point.distance_squared_to(doorway.seen(animal.point) if doorway else animal.point)>SIGHT*SIGHT or (motion.storey!=0 and motion.map.building_at(animal.point)!=null):
			continue
		if animal.health<=0 and animal.dead_time>=preload("res://beast.gd").FORMS.get(animal.definition.shape,{}).get("linger",1.0):
			continue
		var model = creatures.get(animal.place)
		# A new one of its kind may have come back in its place.
		if model and model.get_meta("form")!=animal.definition.id:
			put_away(animal.place)
			model = null
		if not model:
			var idle: Array = stable.get_or_add(animal.definition.id,[])
			model = idle.pop_back() if idle else null
			if not model:
				model = preload("res://beast.gd").new()
				model.set_meta("form",animal.definition.id)
				add_child(model)
			creatures[animal.place] = model
		seen[animal.place] = true
		model.swims = model.look.has("draught") and motion.map.kind_at(animal.point)==Ground.WATER and not motion.frozen(animal.point)
		model.move(animal,land,dt)
	for place in creatures.keys():
		if not seen.has(place):
			put_away(place)

# What people and creatures look like is worked out once for every picture, not on
# every step: it is most of what a crowd takes. A step asked for by hand, outside the
# game's own, is shown at once.
func pose_everybody():
	if serving:
		return
	var view := camera.get_frustum()
	if net and net.get("others"):
		var pointer := cursor()
		for other in net.others.values():
			other.take_shape(self,view,pointer)
	for model in creatures.values():
		model.take_shape(land,view)

# Online the server tells of all there is to see. In solo play whoever stands
# beyond a doorway of the hive is seen too, though nobody is near enough to
# wake them (world/doorway.gd).
func in_sight() -> Array:
	if net:
		return fight.roster.list
	var near: Array = fight.waken([motion.point])
	if not doorway or doorway.seam==null or not doorway.joins(doorway.seam):
		return near
	var all := near.duplicate()
	for place in fight.about(doorway.seam.at+doorway.seam.shift,doorway.ABOUT):
		var animal = fight.actors[place]
		if animal.bedded:
			fight.settle(animal)
			all.append(animal)
	return all

func put_away(place: int):
	var model = creatures[place]
	model.visible = false
	model.reset_stride()
	creatures.erase(place)
	stable[model.get_meta("form")].append(model)

# The bar at a guarded gate lifts for whoever may pass, and for anyone it is
# already letting through (toll.gd). Only a picture of the rule.
func work_bars(dt: float):
	for bar in get_tree().get_nodes_in_group("toll_bars"):
		var at := Vector2(bar.global_position.x,-bar.global_position.z)
		if at.distance_to(motion.point)>70:
			continue
		var wanted := false
		for gate in motion.map.gates:
			if gate.at.distance_to(at)<4:
				var ahead: float = (motion.point-gate.at).dot(gate.along)
				wanted = at.distance_to(motion.point)<8 and (ahead>-.2 or motion.passes.has(Wardrobe.Toll.key(gate.gate)))
		if net and not wanted:
			wanted = net.others.values().any(func(o): return Vector2(o.position.x,-o.position.z).distance_to(at)<1.8)
		bar.lift(wanted,dt)

# Where the traveller is seen to be: online, on the way to where they are.
func seen_at() -> Vector2:
	return motion.point+net.prediction.offset if net and net.get("prediction") else motion.point

# Another floor of the hive has come to be drawn elsewhere (world/doorway.gd).
func door_moved():
	for b in bundles:
		b.marker.position = land.at(b.point.x,b.point.y)

# What is in the right hand of both pictures of them. A blow brings the sword out.
func arm_self():
	for figure in [panel.actor] if voyage else [hero,panel.actor]:
		var now: String = "" if book.sheathed else book.wielded()
		if figure.weapon!=now:
			figure.arm(now)
			panel.queue_redraw()
		# A blow puts a rod away, too.
		if figure.carried!=fight.player.tool:
			figure.show_tool(fight.player.tool)
			panel.queue_redraw()

func present(travel: Vector2, dt: float):
	if not voyage:
		arm_self()
	if doorway and light:
		doorway.look(seen_at())
	neighbors.dark = clock.dark(clock.hour)
	neighbors.day = clock.day
	if not net:
		var patient = fight.care.practice_patient
		neighbors.sella_glow = patient.player.mending if patient else 0.0
	neighbors.animate(motion.point,dt,stream)
	for b in bundles:
		b.marker.visible = motion.storey==0
	if hurt_friends:
		hurt_friends.show_them(dt)
	if helper:
		helper.visible = helper_level==motion.storey and drift.shows(helper_at)
		helper.borrow(Loan.growing(helper_hurt))
		if not (daze and daze.walks(dt)) and not (friend and friend.walks(dt)):
			helper.pose(Vector2.ZERO,dt,helper_state,false)
	update_actions(dt)
	blows.advance(dt)
	show_creatures(dt)
	if not Engine.is_in_physics_frame():
		pose_everybody()
	if motion.map.gates:
		work_bars(dt)
	hud.adrift = drift!=null and drift.out()
	hud.queue_redraw()
	if waymark:
		waymark.advance(dt)
		if motion.point.distance_to(lighthouse_view.centre)<20:
			hold_out()
	if needs_view:
		needs_view.advance(dt)
	if pool_view:
		pool_view.advance(motion.point,dt)
		hearth_view.advance(motion.point,dt)
		upper_view.advance(dt)
		lagoon_view.visible = drift==null or not drift.out()     # nothing of it in the mist
		lagoon_view.advance(motion.point,lagoon.open,Lagoon.shine(clock.hour,clock.moon),skies.cloud if skies else 0.0,dt,lights_of_their_own)
	if dt>0:
		stage.advance(dt)
	var speed := travel.length()/dt if dt>0 else 0.0
	age += dt
	hero.bow_drawn = fight.archery.shown()
	hero.bow_loaded = fight.archery.arrows>0
	hero.from_water = tending
	if canoe:
		canoe.advance(dt)
	if not net:
		hero.borrow(Loan.shown(book))
	Soak.into(hero,motion.point,travel!=Vector2.ZERO,dt,fight.player.health>0 and not aboard())
	if passing:
		passing.advance(dt)
	hero.pose(Vector2.ZERO if drift and drift.out() or aboard() else travel,dt,fight.player)
	hero.show_arc(streak,fight.player)
	if furrow_view:
		furrow_view.advance()
	if drift:
		drift.advance(dt)
	sync_view()
	if surveying:
		for control in [hint,info,action]:
			control.hide()
		return
	info.visible = debug
	if debug:
		info.text = "%s    %.1f m/s    East %.1f    North %.1f    Height %.1f    Zoom %.1f    View %d°" % [display.reading() if display else "",speed,motion.point.x,motion.point.y,hero.position.y,zoom,roundi(turn())]
		info.text += "    Floor %d" % motion.storey
		info.text += "\n%05.2f h    Moon %.1f of 28, %s    Moonlight %d%%    Overhead %d%%" % [clock.hour,clock.moon,clock.phase(clock.moon),roundi(clock.moonlight(clock.hour,clock.moon)*100),roundi(light.shelter*100) if light else 0]
		if vista:
			info.text += "    Above the land around %.1f m" % vista.prominence
		if net and net.has_method("reading"):
			info.text += "\n"+net.reading()
	# A newcomer's first direction stays until it has been of use (0.122): until they have
	# something to learn from, or have learned it. Nothing else they are told is as needed.
	var lost: bool = book.profession=="Traveller" and not book.learned() and not book.quest_hint()
	hint.visible = (age < 12 or (book.profession=="Traveller" and age<25) or lost) and (lost or not following) and not windows.any() and not talk.visible and not system.visible and fight.player.health>0
	hint.text = "Click to steer or coast    ·    Press toward a foe to swing    ·    Watch your Balance"
	if hud.healer:
		hint.text = book.quest_hint() if book.dark else "Press toward a hurt companion"+("   ·   The Spirit notch marks a light rescue" if fight.player.raise_depth>0 else "") if book.stone else "Hold your ember to offer care"
	if action.visible or (net and net.lobby.input.visible) or hud.tidings.over(hint.get_global_rect()):
		hint.hide()
	if book.profession=="Traveller":
		hint.text = book.quest_hint() if book.quest_hint() else (Content.hint("choose_path") if book.learned() else Content.hint("first_steps"))
	if touch:
		hint.text = Touch.plain(hint.text)

func sync_view():
	if drift and drift.out():
		lie_there()
		place_camera(drift.focus())
		return
	hero.visible = true
	var point: Vector2 = motion.point
	if net and net.get("prediction"):
		point += net.prediction.offset
	var ground: float = motion.height_at(point)
	var spot := Vector3(point.x,ground,-point.y)
	if sea and motion.storey==0:
		# Up with the water where a known way crosses it (sea.gd).
		spot.y += sea.footing(point,ground)-pool_view.depth(point)
		if not aboard():
			sea.wade(hero,point,ground)
	spot.y -= hero.sunk
	var jumped := hero.position.distance_squared_to(spot)>2.25
	if drift:
		spot.y -= drift.sunk()
	hero.position = spot
	if canoe:
		canoe.hold()
		jumped = jumped and not canoe.carries()
	if jumped:
		# Arriving, respawning or travelling: appear there rather than slide.
		hero.reset_physics_interpolation()
	place_camera(orders.view(hero.position+Vector3.UP*hero.sunk))
	if sights:
		sights.advance(fight,camera,zoom)

# The body, while whoever it belongs to is a light somewhere else.
func lie_there():
	var at: Vector2 = drift.light.home
	hero.visible = at.distance_to(motion.point)<60 and Ground.under(at)==Ground.under(motion.point)
	if not hero.visible:
		return
	var ground: float = motion.map.height(at,drift.light.level)
	var spot := Vector3(at.x,ground+(sea.footing(at,ground) if sea and drift.light.level==0 else 0.0),-at.y)
	var jumped := hero.position.distance_squared_to(spot)>.01
	hero.position = spot
	if jumped:
		hero.reset_physics_interpolation()

# Where the view and the sound are.
func centre_stage() -> Vector3:
	return drift.focus() if drift and drift.out() and drift.glim else orders.view(hero.get_global_transform_interpolated().origin)

func centre_ground() -> Vector2:
	var p := centre_stage()
	return Vector2(p.x,-p.z)

# A word as the last light goes, so a dark night is no surprise.
const NIGHTFALL := 20.4
var told_hour := -1.0

func tell_nightfall():
	var before := told_hour
	told_hour = clock.hour
	if before>=0 and before<NIGHTFALL and clock.hour>=NIGHTFALL and clock.hour-before<.5 and DisplayServer.get_name()!="headless":
		fight.log_event(nightfall())

func nightfall() -> String:
	var line: String = clock.nightfall(clock.moon)
	if book.holding(book.TORCH)=="" and clock.gloom(22.0,clock.moon)>.4:
		line += " F lights your torch."
	return line

func place_camera(focus: Vector3):
	var back := zoom * .5 / tan(deg_to_rad(Vista.LENS * .5))
	camera.fov = vista.lens() if vista and vista.lift>0 else Vista.LENS
	if light:
		light.back = back*(vista.pull() if vista and vista.lift>0 else 1.0)
	if vista and vista.lift>0:
		# On high ground the camera sits lower behind the traveller and
		# looks further up, toward the horizon (vista.gd).
		camera.rotation_degrees = Vector3(-vista.gaze(),turn()+swing,0)
		var boom := Basis.from_euler(Vector3(deg_to_rad(-vista.boom()),deg_to_rad(turn()+swing),0))
		camera.position = focus + Vector3.UP*.85 + boom.z * back * vista.pull()
	else:
		camera.rotation_degrees = Vector3(-motion.PITCH,turn()+swing,0)
		camera.position = focus + Vector3.UP*.85 + camera.basis.z * back

func _process(dt: float):
	if voyage:
		# Online nobody at sea is told the hour as others are. They were told it
		# once, as they came aboard, and keep their own count of it.
		clock.advance()
		voyage.frame(dt)
		if voyage and skies:
			skies.signs.advance(voyage.hour,clock.moon,skies.cloud,skies.fall,vista.lift,dt)
		return
	pose_everybody()
	if light and not (net and net.name=="Host"):
		if not net:
			clock.advance()
		light.moon = clock.moon
		tell_nightfall()
		var roof := 0.0
		if stream:
			for deep in stream.roofs.values():
				roof = maxf(roof,deep)
		below = Ground.under(motion.point)
		go_under(below or doorway!=null and doorway.cave!=null)
		if below:
			roof = 1.0
			light.shelter = 1.0
		light.shelter = move_toward(light.shelter,roof,dt*1.5)
		lamps.shelter = light.shelter
		var under_trees := 0.0 if below else Deep.closed(centre_ground())
		light.closed = move_toward(light.closed,under_trees,dt*.5)
		light.pale = move_toward(light.pale,0.0 if below else Deep.pale(centre_ground()),dt*.5)
		lamps.closed = light.closed*.72
		light.housed = stream.housed() if stream else 0.0
		lamps.housed = light.housed
		lamps.house = stream.house if stream else null
		skies.advance(dt)
		skies.signs.advance(clock.hour,clock.moon,skies.cloud,skies.fall,vista.lift if not below else 0.0,dt)
		light.advance(clock.hour,dt)
		hang_about(dt)
		if below:
			motes.advance(hero.position,Hollow.deck(motion.map.key_at(motion.point)),dt)
		lamps.gloom = light.now.get("gloom",0.0)
		lamps.rain = skies.fall*(1.0-skies.white)*skies.open if skies else 0.0
		lamps.advance(clock.hour,centre_stage() if drift.out() else hero.position,dt)
		lighthouse_view.visible = not closed
		if not closed:
			lighthouse_view.advance(dt)
			if not drift.out():
				meadow.advance(motion.point,hero.get_global_transform_interpolated().origin)
			ambient.house = lamps.house
			ambient.turned = weather.leaves(weather.day)
			ambient.cold = weather.warmth<9.0 or skies.fall>.05
			ambient.advance(motion.point,clock.hour,dt)
			sea.advance(clock.hour,dt)
	if vista:
		var at: Vector2 = motion.point
		if net and net.get("prediction"):
			at += net.prediction.offset
		vista.update(at,dt)
		farland.advance(at,vista.sees_far(at),dt)
	place_camera(centre_stage())

# Each deck of the hive has its own light about it (world/hollow.gd). The eye
# goes from one to the next in the time it takes to walk through a doorway.
var hanging := [Color.BLACK,0.0]
var deep := 0.0
func hang_about(dt: float):
	if not light.now:
		return
	if below:
		var earth: Array = Hollow.EARTHS[Hollow.deck(motion.map.key_at(motion.point))]
		var part := 1.0-exp(-dt*3.0) if deep>0 else 1.0
		hanging = [hanging[0].lerp(Color(earth[2]),part),lerpf(hanging[1],earth[3]*1.15,part)]
	elif deep<=0:
		return
	deep = move_toward(deep,1.0 if below else 0.0,dt*1.2)
	light.env.ambient_light_color = light.now.fill.lerp(hanging[0],deep)
	light.env.ambient_light_energy = lerpf(light.now.fill_energy,hanging[1],deep)
	light.reach(light.back+light.now.near,light.back+lerpf(light.now.far,42.0,deep))

# Under the ground there is no sky, sea or grass, only what is dug out. In the
# mouth of the hive, near the way down, it is the same.
var below := false
var closed := false
var motes: Node3D            # the dust in the air down there
func go_under(now: bool):
	if now==closed:
		return
	closed = now
	light.hour = -1.0
	for thing in [vista,meadow,skies,ambient,camera.get_node_or_null("Sky")]:
		if thing:
			thing.visible = not now
	light.env.background_mode = Environment.BG_COLOR if now else Environment.BG_CLEAR_COLOR
	light.env.background_color = Color.BLACK
	if now and not motes:
		motes = preload("res://world/motes.gd").new()
		add_child(motes)
	if motes:
		motes.visible = now

# The clothes they wear, or the outfit their people are painted in. Anyone may
# choose, and others see it.
func show_gear(on: bool):
	if voyage:
		return
	if net:
		net.send("outfit","","gear" if on else "painted")
		return
	book.geared = on
	refresh()
	persist()
	fight.log_event(Wardrobe.outfit_line(on))

func play_as(body: String):
	for figure in [hero,panel.actor]:
		figure.set_guise(Wardrobe.Guise.plain(body))
		figure.set_body(body)
		if body==book.body:
			figure.set_guise(book.shown_guise())
	book.shown_body = body
	windows.refresh(book)
	if dev_bodies():
		fight.log_event("Development · playing as the %s" % Content.names().peoples[body])

# Somebody born to their people fights as one of those, until they learn a lesson or
# come back another day (0.82). Who they are in their save stays as it is.
func try_birth(body: String):
	if Wardrobe.Training.BORN in book.visits and Wardrobe.chosen(body):
		var own: String = book.body
		book.body = body
		book.apply_training()
		book.body = own
		fight.player.health = fight.player.vitality

# Who you are is settled aboard ship. Only solo play and a development server
# let the development panel change it.
func dev_bodies() -> bool:
	return not net or net.dev

func refresh():
	if net and book.body!=hero.body:
		play_as(book.body)
	# A body tried on for a look looks as it would on arrival. Aboard, the voyage knows.
	for figure in [panel.actor] if voyage else [hero,panel.actor]:
		figure.set_guise(book.shown_guise() if figure.body==book.body else Wardrobe.Guise.plain(figure.body))
	hold_out(true)
	arm_self()
	hero.outfit_from(book)
	hero.show_torch(book.holding(book.TORCH),torch_told())
	hero.show_bow(fight.archery.bow)
	panel.actor.show_bow(fight.archery.bow)
	if canoe:
		canoe.dress()
	windows.refresh(book)
	dock.queue_redraw()
	var keys: int = KeyItems.count(book)+KeyItems.tools(book).size()
	if keys>pocketed and pocketing and not shown_keys:
		shown_keys = true
		# After the line that says what it is, which in shared play is yet to come.
		fight.log_event.call_deferred("It’s with your key items. K shows them.")
	if keys!=pocketed:
		pocketing = false
	pocketed = keys
	# Room again: what was left behind may be worth another try.
	if book.used()<burden and book.used()<book.spaces():
		for b in bundles:
			if not b.mine:
				b.passed = false
	burden = book.used()

# A Healer's hand, playing alone. Online it is world.gd offer.
func tend(heading: Vector2,active: bool,dt: float):
	var patient = fight.care.press(book,heading,active,patients(),dt)
	if patient and fight.care.raised and coach and patient==coach.fight:
		coach.teach("",book)
		dirty = true
	if ailing and ailing.beds:
		for bed in ailing.bodies():
			if bed.fight==patient and fight.care.raised:
				ailing.raised(bed,{"you":book},clock.day)
				refresh()
				persist()
		if active and fight.care.equipped(book) and Ailing.learned(book,today()):
			ailing.enough(book,motion.point,heading,today())

func persist():
	save_clock = 0
	dirty = false
	var save: Callable = canoe.at_the_shore.bind(book.save) if canoe else book.save
	if not (drift.at_the_body(save) if drift else save.call()):
		dirty = true
		fight.log_event("Could not save your journey.")

func equip():
	refresh()
	fight.log_event("Changed your attire.")
	persist()

func manage_lesson(skill: String,verb: String):
	if fight.player.health<=0:
		return
	if net:
		net.send("ledger",skill,verb)
	elif book.manage(skill,verb):
		refresh()
		persist()

# The traveller's windows (windows.gd). The page already showing closes its own. The
# System window (system.gd) takes their place, and gives it back.
func open_page(page: String):
	if page!="system" and (voyage or not windows.of(page)):
		return
	# A map that stands by itself comes and goes, and nothing else has to make way.
	if page=="map" and windows.chart.loose and not surveying:
		reader.finish()
		system.hide()
		windows.turn(page)
		return
	var there: bool = page=="map" and surveying and windows.kept
	survey(false)
	reader.finish()
	if landmarks:
		landmarks.hide()
	if forecast:
		forecast.hide()
	talk.hide()
	dev.hide()
	if there:
		return
	if page=="system":
		stop()
		windows.close()
		if system.visible:
			system.hide()
		else:
			system.open()
		return
	system.hide()
	if page not in ["map","travelers","keys"]:
		free_hands()
	windows.turn(page)

func open_bag(training:=false):
	open_page("ledger" if training else "satchel")

func reset(wipe: bool):
	disembark()
	if canoe:
		canoe.put_away()
	drift.end()
	drift.down = 0.0
	talk.hide()
	stop()
	system.hide()
	windows.close()
	for b in bundles:
		b.marker.queue_free()
	bundles.clear()
	motion.storey = 0
	motion.point = motion.START
	var archery = fight.archery
	fight = Encounter.new(motion)
	archery.drop()
	archery.spent.clear()
	archery.fill()
	fight.archery = archery
	if get_tree().current_scene==self:
		fight.populate()
	fight.defeated.connect(reward)
	if coach:
		coach.among(fight)
		fight.ward = coach
	hud.fight = fight
	tending = false
	age = 0
	book.loan = Loan.blank()       # at full strength is owing nobody
	for place in creatures.keys():
		put_away(place)
	if wipe:
		var path := book.file if book.file else save_path
		book.put_by()
		book = Wardrobe.new()
		book.bind(fight)
		book.file = path
		refresh()
		persist()
		if get_tree().current_scene==self:
			book.voyage = Wardrobe.embark()
			persist()
		if path and not dirty:
			# Replace even a pre-reset recovery copy.
			persist()
		fight.log_event("Fresh traveler.")
	else:
		book.bind(fight)
		fight.player.health = fight.player.vitality
		fight.player.balance = fight.player.capacity
		persist()
	present(Vector2.ZERO,0.0)
	if book.voyage:
		sail(book.voyage)

func reward(kind: Dictionary, point: Vector2):
	var first := book.practice==0
	var part := named.fell(kind.get("id",""),book.gain_for(kind)>0,today())
	if named.changed and get_tree().current_scene==self:
		named.changed = not Vault.write_json("user://"+Named.FILE,named.falls)
	hill.fell(kind,today())
	book.Barley.slew(book,kind)
	if book.learn(kind)>0 and not book.exhausted:
		fight.log_event(Content.hint("satchel_choose_path")+"." if first else "You learn from the hunt.")
	windows.redraw()
	var items := book.spoils(kind)
	persist()
	# By itself, a step to the side, as in shared play (server/draw.gd).
	if part:
		fight.log_event(Named.CREATURES[kind.id].found)
		mark_bundle(motion.resume(point+Vector2(1.1,0)) if items else point,[part])
	if items.is_empty():
		return
	mark_bundle(point,items)

func mark_bundle(point,items):
	if items.any(Draw.rare):
		mark_find(point,items,items.filter(Draw.rare)[0])
		return
	var marker := Node3D.new()
	add_child(marker)
	marker.position = land.at(point.x,point.y)
	land.part(marker,SphereMesh.new(),Vector3.UP*.16,Vector3(.43,.32,.43),"ae6035")
	land.part(marker,BoxMesh.new(),Vector3.UP*.29,Vector3(.21,.095,.21),"e3af58")
	var glint = land.part(marker,BoxMesh.new(),Vector3.UP*.6,Vector3(.12,.12,.12),"ffe890")
	glint.rotation.z = PI*.25
	glint.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bundles.append({"marker":marker,"point":point,"items":items,"life":90.0,"mine":false,"passed":false,"find":[]})

# Something rare lies by itself and gives its own light (lamps.gd).
func mark_find(point,items,id: String):
	var paint: String = Wardrobe.ITEMS[id].color
	var marker := Node3D.new()
	add_child(marker)
	marker.position = land.at(point.x,point.y)
	# A clear lump, broken clean on one side, with something dark held in it
	# that turns over slowly (art/hive_piece.gdshader).
	var Piece = preload("res://world/pieces/hive.gd")
	var lump := MeshInstance3D.new()
	lump.name = "Lump"
	if id=="old_claw":
		var Claw = preload("res://world/pieces/claw.gd")
		lump.mesh = Claw.model()
		lump.material_override = Claw.skin()
		lump.position.y = .06
	else:
		lump.mesh = Piece.model("find",1)
		var look: ShaderMaterial = Piece.skin("find").duplicate()
		look.set_shader_parameter("shine",Tone.ink(Color(paint)))
		look.set_shader_parameter("held",Vector4(0,.33,.02,.13))
		lump.material_override = look
	marker.add_child(lump)
	var glint = land.part(marker,BoxMesh.new(),Vector3.UP*.95,Vector3(.13,.13,.13),"fff2c0")
	glint.rotation.z = PI*.25
	glint.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.set_meta("glow",Color(paint))
	bundles.append({"marker":marker,"point":point,"items":items,"life":90.0,"mine":false,"passed":false,"find":[]})

# What the server says of each rare find in sight (server/draw.gd shown).
func settle_finds(finds: Dictionary):
	for b in bundles.duplicate():
		var told: Array = finds.get(b.get("serial",-1),[])
		if told and not b.marker.has_meta("glow"):
			# A pile is first drawn before it is known for what it is.
			b.marker.queue_free()
			bundles.erase(b)
			mark_find(b.point,b.items,told[0])
			bundles.back().serial = b.serial
			b = bundles.back()
		b.find = told

# The find at hand that is still being drawn for, or null.
func find_here():
	for b in bundles:
		if nearby(b) and b.find and b.find[1]!=Draw.YOURS:
			return b
	return null

func find_prompt(b) -> String:
	var title: String = Wardrobe.ITEMS[b.find[0]].title
	var hands: int = b.find[3]
	var count := "%d reaching   ·   " % hands if hands else ""
	match b.find[1]:
		Draw.MAY: return "E    Reach for %s   ·   %s%d s" % [title,count,b.find[2]]
		Draw.REACHING: return "E    Step back   ·   %s%d s" % [count,b.find[2]]
		Draw.KEPT: return "%s   ·   it waits for whoever it came to" % title
	return "%s   ·   for those who fought   ·   %d s" % [title,b.find[2]]

func nearby_resident() -> String:
	var id := Residents.nearest(motion.point) if motion.storey==0 else ""
	# Nobody indoors speaks to someone hidden behind the wall.
	return "" if id and stream and stream.hides(Residents.PEOPLE[id].place) else id

# Still near enough to whoever is speaking (residents.gd LEASH). Further off
# than that, the conversation closes by itself and you go on your way.
func in_talk(id: String) -> bool:
	if id==Beckon.WHO:
		# It drifts on while one is thinking.
		return not small_light(Beckon.REACH+2.0).is_empty()
	return motion.storey==0 and Residents.within(motion.point,id)

# The nearest of the small lights at the font that they can ask, this near (beckon.gd): the one
# that leads them, and while one does no other. {} if there is none.
func small_light(reach: float) -> Dictionary:
	var best := {}
	if not drift or voyage or motion.storey!=0 or fight.player.health<=0 or not Beckon.wants(book,today()):
		return best
	for n in drift.others:
		if n<Wisp.OURS or n>=Wisp.LOST:
			continue
		var it: Dictionary = drift.others[n]
		var says := Beckon.says(it.number)
		var far: float = it.body.point.distance_to(motion.point)
		if says==Beckon.YOURS:
			return it if far<=reach else {}
		if says==Beckon.FREE and far<=reach:
			best = it
			reach = far
	return best

# Whether there is one here, nearer than anybody who could be spoken to.
func light_here() -> bool:
	var it := small_light(Beckon.REACH)
	var id := nearby_resident() if it else ""
	return not it.is_empty() and (not id or Residents.PEOPLE[id].place.distance_to(motion.point)>it.body.point.distance_to(motion.point))

func ask_light():
	survey(false)
	free_hands()
	windows.close()
	system.hide()
	var it := small_light(Beckon.REACH+2.0)
	talk.meet_light(book,not it.is_empty() and Beckon.says(it.number)==Beckon.YOURS)

func nearby(b) -> bool:
	return motion.storey==0 and motion.point.distance_to(b.point)<4.75

# A pile here that has not been tried since there was last room for it. One
# that was, or that you set down yourself, waits behind anything else E does.
func waiting(b) -> bool:
	return loose(b) and not b.passed

# Here, and nothing that has to be drawn for first.
func loose(b) -> bool:
	return nearby(b) and (b.find.is_empty() or b.find[1]==Draw.YOURS)

func collect():
	var haul := {}
	var full := false
	for b in bundles.duplicate():
		if nearby(b):
			var got: Dictionary = book.gather(b.items)
			for id in got.taken:
				haul[id] = haul.get(id,0)+got.taken[id]
			full = full or got.left.any(func(id): return not book.room_for(id))
			b.items = got.left
			b.passed = true
			if b.items.is_empty():
				b.marker.queue_free()
				bundles.erase(b)
	for id in haul:
		fight.log_event("+ %d  %s"%[haul[id],Wardrobe.ITEMS[id].title])
	if full:
		book.warn_full()
	refresh()
	persist()

# Something that is gone once it has been used (dressing.gd), or goes on a hook (tools.gd).
func use_up(id: String):
	if net:
		net.send("use",id)
	elif Tools.baits(id) or id==Tools.BREAD:
		var word := Tools.put_on(book,id)
		if word:
			fight.log_event(word)
			refresh()
			persist()
	elif id==Dressing.ITEM and Dressing.apply(book,threatened()):
		refresh()
		persist()

# Their sea chest, when they stand beside it (sea_chest.gd). Somebody nearer than it
# is comes first, so that nobody has to be asked to step aside for a word.
func chest_here() -> bool:
	if voyage or fight.player.health<=0 or not SeaChest.beside(motion) or threatened():
		return false
	var id := nearby_resident()
	return not id or motion.point.distance_to(SeaChest.DATA.at)<motion.point.distance_to(Residents.PEOPLE[id].place)

# The stand with a book on it that they are at, or null (world/pieces/reading_stand.gd), or a
# book that was left lying (left_book.gd). Somebody nearer than it comes first here too.
func reading_here():
	if voyage or fight.player.health<=0 or threatened():
		return null
	var best = null
	var near := INF
	for stand in get_tree().get_nodes_in_group("reading"):
		var far: float = stand.spot().distance_to(motion.point)
		if far<minf(near,stand.REACH) and stand.storey==motion.storey and reader.known(stand.book) and not (stream and stream.hides(stand.spot())):
			near = far
			best = stand
	var id := nearby_resident() if best else ""
	return null if id and motion.point.distance_to(Residents.PEOPLE[id].place)<near else best

# The screen is open_book.gd. What is sent is only that they have come to the end.
func read_book(id: String):
	steer(false)
	survey(false)
	free_hands()
	talk.hide()
	windows.close()
	system.hide()
	dev.hide()
	if landmarks:
		landmarks.hide()
	if forecast:
		forecast.hide()
	reader.begin(id)

# That they have read it is kept and never said (well_read.gd). Online the server keeps it.
func read_through(id: String):
	if net:
		net.send(book.WellRead.VERB,id)
	elif book.WellRead.note(book,id):
		persist()

# Done standing, as resting and the crafts are, so a runner slows to a halt. Running
# on, they would be past it before it was open.
func open_chest():
	if not panel.by_chest:
		steer(false)
		survey(false)
		free_hands()
		talk.hide()
		system.hide()
		if landmarks:
			landmarks.hide()
		if forecast:
			forecast.hide()
	panel.unlock(not panel.by_chest)

func move_across(verb: String,id: String,every: bool):
	if not panel.by_chest or not SeaChest.beside(motion) or threatened() or fight.player.health<=0:
		return
	if net:
		net.send(verb,id,"all" if every else "one")
	elif SeaChest.put(book,id,every) if verb=="stow" else SeaChest.take(book,id,every):
		refresh()
		persist()

# Goods left on the ground: to make room, or for somebody else (world.gd).
func set_down(id: String,every: bool):
	if fight.player.health<=0:
		return
	if net:
		placing = 1.5
		net.send("drop",id,"all" if every else "one")
		return
	if motion.storey!=0:
		fight.log_event("Set things down outside.")
		return
	# Alone, nobody could ever pick it up again.
	if Wardrobe.ITEMS.has(id) and Named.precious(Wardrobe.ITEMS[id]):
		fight.log_event(Content.hint("keep_it"))
		return
	var items: Array = book.set_down(id,every)
	if items.is_empty():
		return
	free_hands()
	var beside: Array = bundles.filter(func(b): return b.mine and b.point.distance_to(motion.point)<1.5)
	if beside:
		beside[0].items = beside[0].items+items
		beside[0].life = 90.0
	else:
		mark_bundle(motion.point,items)
		bundles.back().mine = true
		bundles.back().passed = true
	fight.log_event("Set down %d  %s" % [items.size(),Wardrobe.ITEMS[id].title])
	refresh()
	persist()

# Online, a pile that appears underfoot just after setting something down.
func placed(b: Dictionary):
	if placing>0 and motion.point.distance_to(b.point)<1.2:
		b.mine = true
		b.passed = true

func safe() -> bool:
	return motion.storey==0 and motion.point.distance_to(motion.map.near_font(motion.point))<=World.REST and not threatened()

func interact():
	if voyage:
		voyage.interact()
		return
	if net:
		if not net.online or net.lobby.input.visible:
			return
		if stage.at_it and fight.player.health>0 and not talk.visible:
			work("press")
			return
		if fight.player.health<=0:
			drift.ground()
		elif talk.visible:
			talk.hide()
		elif panel.by_chest:
			open_chest()
		elif bundles.any(waiting):
			gather()
		elif lost_here():
			pick_up()
		elif find_here():
			# A second press just after the first would take the hand back.
			var b = find_here()
			if b.find[1] in [Draw.MAY,Draw.REACHING] and reaching<=0:
				reaching = 1.0
				net.send("reach",str(b.serial),"on" if b.find[1]==Draw.MAY else "off")
		elif chest_here():
			open_chest()
		elif reading_here():
			read_book(reading_here().book)
		elif bundles.any(loose) and not nearby_resident() and not stage.offered():
			gather()
		elif light_here() and not threatened():
			ask_light()
		elif nearby_resident():
			converse(nearby_resident())
		elif stage.offered():
			stop()
			work("begin")
		elif fire_here():
			tend_fire(fire_here())
		elif safe() and fight.player.health<fight.player.vitality:
			stop()
			net.send("rest")
		return
	if stage.at_it and fight.player.health>0 and not talk.visible:
		work("press")
		return
	if fight.player.health<=0:
		drift.ground()
	elif talk.visible:
		talk.hide()
	elif canoe and canoe.press():
		pass
	elif panel.by_chest:
		open_chest()
	elif bundles.any(waiting) or (bundles.any(nearby) and not nearby_resident() and not stage.offered() and not chest_here() and not reading_here()):
		free_hands()
		collect()
	elif lost_here():
		pick_up()
	elif chest_here():
		open_chest()
	elif reading_here():
		read_book(reading_here().book)
	elif light_here() and not threatened():
		ask_light()
	elif nearby_resident():
		converse(nearby_resident())
	elif stage.offered():
		stop()
		work("begin")
	elif fire_here():
		tend_fire(fire_here())
	elif safe() and fight.player.health<fight.player.vitality:
		stop()
		tending = true

# Solo: the choice is made (wisp_view.gd ground).
func go_to_ground():
	stop()
	drift.end()
	Services.depart(book)
	fight.engaged = null
	if stream:
		stream.update(motion.point)
	refresh()
	persist()

func gather():
	free_hands()
	net.send("gather")
	for b in bundles:
		b.passed = b.passed or loose(b)

func recover(dt: float):
	tending = Services.recover(fight,tending,following,safe(),dt)
	if fight.player.dressed:
		Dressing.step(fight,following,threatened(),dt)

func update_actions(dt: float):
	placing = maxf(0,placing-dt)
	reaching = maxf(0,reaching-dt)
	hud.healer = book.has_ember()
	hud.raises = fight.player.ember>=fight.care.EMBER.raises_from
	hud.lender = book.own_light()
	hud.hook = Tools.loaded(book)
	info.position.y = (146 if hud.healer or hud.lender else 112)*hud.scale.y
	for b in bundles.duplicate():
		b.life -= dt
		if b.passed and not nearby(b):
			b.passed = false
		var glint: Node3D = b.marker.get_child(-1)
		glint.position.y = (.95 if b.marker.has_node("Lump") else .59)+.082*sin(age*4)
		if b.life<=0:
			b.marker.queue_free()
			bundles.erase(b)
	var id := nearby_resident()
	if talk.visible and (not in_talk(talk.speaker) or fight.player.health<=0 or threatened()):
		talk.hide()
	if panel.by_chest and (not SeaChest.beside(motion) or fight.player.health<=0 or threatened()):
		panel.unlock(false)
	var stand = reading_here()
	if reader.visible and (not stand or stand.book!=reader.id):
		reader.finish()
	var prompt := ""
	if fight.player.health<=0:
		prompt = drift.prompt()
	elif stage.at_it:
		prompt = "E    "+stage.words if stage.words else "" if touch else "Esc    Stop"
	elif canoe and (aboard() or canoe.prompt()):
		prompt = canoe.prompt()
	elif panel.by_chest:
		prompt = "E    Close your sea chest"
	elif bundles.any(waiting):
		prompt = "E    Gather what lies here"
	elif lost_here():
		prompt = "E    Pick up "+lost_here().title
	elif find_here():
		prompt = find_prompt(find_here())
	elif chest_here():
		prompt = "E    Open your sea chest"
	elif stand:
		prompt = "E    Read “%s”" % Content.data("books")[stand.book].short
	elif light_here() and not threatened():
		prompt = "E    "+Beckon.DATA.title
	elif id and not tending and not threatened():
		prompt = "E    Speak to "+Residents.PEOPLE[id].title.split("  ·")[0]
	elif stage.offered():
		prompt = "E    "+stage.words
	elif fire_here():
		prompt = "E    "+Upper.DATA.camp[fire_here()]
	elif down_here():
		prompt = down_here()
	elif bundles.any(loose):
		prompt = "E    Gather what lies here"
	elif safe() and fight.player.health<fight.player.vitality:
		prompt = "Resting at the font…" if tending else "E    Rest at the font"
	say(prompt)
	action.visible = action.text!="" and not talk.visible and not reader.visible and not crowded()

# Beside Barrow, when he can't go on by himself.
func down_here() -> String:
	var man: Dictionary = Residents.PEOPLE[Coach.ID]
	if not man.fallen or motion.storey!=0 or motion.point.distance_to(man.place)>4.0:
		return ""
	return "Press into Barrow to raise him" if hud.healer and hud.raises else "Barrow is down. A Healer could raise him."

func threatened() -> bool:
	return motion.storey==0 and fight.roster.list.any(func(s): return s.health>0 and s.alert and s.definition.bites and motion.point.distance_to(s.point)<(8 if net else 40))

func converse(id: String):
	survey(false)
	reader.finish()
	if not id or nearby_resident()!=id or threatened() or fight.player.health<=0:
		return
	free_hands()
	windows.close()
	system.hide()
	talk.begin(id,book,context())
	if net:
		net.send("meet",id)
	persist()

# Solo play: who stands near, for residents who care (services.gd allowed).
func context() -> Dictionary:
	# The solo helper counts as company.
	var near := 1 if helper_at.is_finite() and helper_level==motion.storey and motion.point.distance_to(helper_at)<=World.COMPANY else 0
	return {"company":near,"hour":clock.hour,"moon":clock.moon,"health":fight.player.health/fight.player.vitality,"day":today(),"glass":glass.outlook(),"coach":coach.report() if coach else {},"births":births(),"fewer":hill.so_far(today()),"ailing":ailing.report(clock.day) if ailing else {},"gone":not net and book.Barley.gone(fight.roster),
		# The chart in the ledger (lean.gd) is on trial, and only here.
		"chart":net==null}

# Whether whoever lands here is born to their people (0.82, peoples.json).
func births() -> bool:
	return not net or Wardrobe.Training.ABROAD

# The day of the world. Online the day comes with the weather and the hour with
# every snapshot, so round midnight the hour decides (star_signs.gd moment).
func today() -> int:
	return floori(preload("res://star_signs.gd").moment(weather.day,clock.hour)) if net else floori(clock.day)

# Something lying at hand that somebody in Pebblewick is missing (needs.gd).
func lost_here() -> Dictionary:
	return Needs.near(book,today(),motion.point,motion.storey)

func pick_up():
	free_hands()
	pocketing = true
	if net:
		net.send("find")
		return
	var line := Needs.find(book,today(),motion.point,motion.storey)
	if line:
		fight.log_event(line)
		refresh()
		persist()

func respond(key: String):
	var id := talk.speaker
	if id==Beckon.WHO:
		if talk.visible and key in ["follow","leave it"] and in_talk(id) and not threatened() and fight.player.health>0:
			if net:
				net.send(Beckon.VERB,"",key.get_slice(" ",0))
			else:
				beckon.ask("you",book,key.get_slice(" ",0))
				persist()
		talk.hide()
		return
	if not talk.visible or key=="leave" or not in_talk(id) or threatened() or fight.player.health<=0:
		talk.hide()
		return
	# A bow or a weapon that somebody puts into their hands.
	if (id==Services.ARCHER and key==Services.BOW_TOPIC and not book.owns(Tools.PRACTICE) or crowded_out() and key in book.Weapons.sold_by(id) and key not in book.arms) and not surely():
		return
	if key=="aid":
		# Having your wounds tended is done sitting down.
		stop()
	pocketing = true
	if net:
		net.send("answer",id,key)
		return
	var result := Services.answer(book,id,key,safe(),context())
	if result.erase("sails"):
		# One more crossing: aboard, in port, with everything they have.
		if book.sail_again():
			persist()
			sail(book.voyage)
		return
	if result.erase("turn"):
		glass.ask("you")
	if result.has("sits"):
		folk.sit(id,result.sits)
	apply_answer(result)
	refresh()
	persist()
	talk.queue_redraw()

# A question in the traveller's own words (muse.gd), where it is offered.
func wonder(question: String):
	var id := talk.speaker
	question = preload("res://muse.gd").tidy(question)
	if not question or not in_talk(id) or fight.player.health<=0:
		return
	if net:
		net.send("ask",id,question)
	elif muse:
		muse.ask("",id,question,clock.hour,[],func(line):
			if talk.visible and talk.speaker==id:
				apply_answer({"message":line if line else Services.Voices.shrug(book,Services.chance)}))

func apply_answer(result):
	if result.has("review"):
		talk.review = result.review
	if result.has("message"):
		talk.message = result.message
	if result.has("offers"):
		talk.offers = result.offers
	talk.dearer = int(result.get("dearer",talk.dearer))
	if result.has("selected"):
		panel.selected = result.selected
	if result.has("tending"):
		tending = true
	if result.has("close"):
		talk.hide()
	talk.queue_redraw()
