# A big battle to stand in and watch, and what drawing it costs this computer. Two
# programs, as in real play: a development server whose people are bots, and the game
# itself, which signs in and is set down in the middle. "Battle Kettlewick.command" starts
# both. tests/battle.gd is the same battle without a window, for what it costs the server.
#
#   godot --headless -s tests/battlefield.gd -- server dev data=/tmp/somewhere port=N many=100 foes=100
#   godot --resolution 1280x720 -s tests/battlefield.gd -- client name=Mara address=127.0.0.1 port=N many=100 foes=100
#
# many=, foes=, creature=, variant=, ranks= and seed= are as in tests/battle.gd, and have to
#            be the same for both, because each works out by itself which creatures there are
# measure    looks by itself: open ground, then the battle at each level of detail, and closes
# nearest    with measure: on Max, with only the nearest 100, 60, 40 or none of them drawn, for how
#            many figures this computer can draw. Both programs need measure, only the client this
# views=     a folder for a picture of each of those
# blind      draws nothing but those pictures: for a computer without a graphics chip
#
# Nobody falls for long, whoever is watching included. A fallen creature lies there for a
# moment, and another comes running from outside.
#
# Lines for the Terminal begin with "Battle". The game is as the player has set it, size and
# detail too, and what they change there is kept as ever. No server is remembered.
extends "res://tests/battle.gd"

const Map = preload("res://world/map.gd")
const Guise = preload("res://guise.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Profile = preload("res://client/profile.gd")
const AWAY := Vector2(-140,0)     # open ground out of sight of it, to compare with
const STAYS := 16.0               # seconds whoever is measuring stays there first
const LIES := 2.5                 # and a fallen creature where it fell
const FROM := 17.0                # metres off, where the next one comes from
const STAYS_IN := 9.0             # and how far from the middle a bot goes after one
const EACH := 10.0                # seconds a line is about
const ALL := 1000000
const LIMITS := [ALL,100,60,40,0,ALL]   # the last is the first again: a computer that grew hot is slower then
const CLOTHES := [["fine_shirt","slate","hide","","","fern"],["quilted_coat_woad","slate","ankle_wraps","felt_hat","",""],
	["leather_chest","leather_legs","leather_boots","","leather_gloves",""],["mail_chest","mail_legs","mail_boots","mail_coif","mail_gloves","ember"],
	["plate_chest","plate_legs","plate_boots","","plate_gloves",""],["requited_chest","requited_legs","requited_boots","","plate_gloves","sun_tabard"],
	["flax","skirt_long_madder","hide","","",""],["fine_shirt_madder","skirt_short_woad","hide","","","tide"]]
const FIRST := ["Bram","Cor","Dag","El","Fen","Gar","Hal","Is","Jor","Kel","Lor","Mor","Nor","Os","Per","Quil","Ros","Sten","Tor","Ul","Ven","Wil","Yor","Zan","Ar","Bel"]
const LAST := ["a","ric","wen","o","is","ild","or","ette","in","ulf","ara","ek","una","by","ander","y","ena","ost","iel","ak","ora","im","essa","ud","ine","eth"]

var coast
var net
var args: PackedStringArray
var ground := Vector2.ZERO
var giant := false

func _initialize():
	args = OS.get_cmdline_user_args()
	for arg in args:
		if "=" in arg:
			given[arg.get_slice("=",0)] = arg.get_slice("=",1)
	# The game would go to whichever server was last joined from this computer.
	if "client" in args and not given.has("address"):
		print("Battle · say which server: address=127.0.0.1")
		quit(2)
		return
	run.call_deferred()

func run():
	var many := clampi(int(given.many),0,400)
	var foes := clampi(int(given.foes),1,400)
	giant = foes==1
	var map = Map.shared()
	for d in map.dens:
		if d.name==FIELD:
			ground = d.at
	map.dens = camp(map,ground,foes,given.creature if given.creature else "mossback" if giant else "hound")
	change_scene_to_file("res://coast.tscn")
	await scene_changed
	coast = current_scene
	net = coast.net
	if "server" in args:
		serve(many)
	else:
		# Nothing about this server is worth remembering.
		net.profile = Forgetful.new()
		watch(many,foes)

class Forgetful extends Profile:
	func save():
		pass

# ---------------------------------------------------------------- the server

var world
var bots
var people := []                  # the bots,
var guests := {}                  # and whoever has come to look -> the tick they came
var side := 0
var ticks := 0

func serve(many: int):
	while not net.started:
		await process_frame
	world = net.world
	net.settings.values.idle_minutes = 100000
	side = ceili(sqrt(world.habitat.actors.size()/3.0))
	bots = Party.new()
	bots.motion = world.habitat.motion
	# They stay where the camp is, and don't look for another place first.
	for s in world.habitat.actors:
		s.fresh = false
	var dice := RandomNumberGenerator.new()
	dice.seed = int(given.seed)
	for i in many:
		# A number for a connection nobody has: what is sent to it goes nowhere.
		var g = soldier(world,world.habitat.motion,i,ground,4.0 if giant else 8.0+side*1.3)
		clothe(g,i,dice)
		people.append(g)
	print("Battle field ready: %d people, %d creatures" % [many,world.habitat.actors.size()])

static func called(i: int) -> String:
	return FIRST[i%26]+LAST[(i*7+i/26)%26]

func clothe(g,i: int,dice: RandomNumberGenerator):
	var book = g.book
	var bodies: Array = Wardrobe.BODIES.filter(func(b): return Wardrobe.chosen(b))
	book.body = bodies[i%bodies.size()]
	book.guise = Guise.chance(book.body,dice)
	var on: Array = CLOTHES[(i+i/8)%CLOTHES.size()]
	var slots := ["Shirt","Pants","Boots","Head","Gloves","Mantle"]
	for k in slots.size():
		if on[k] and not Wardrobe.barred(on[k],book.body):
			book.worn[slots[k]] = on[k]
	book.geared = i%4!=1             # some keep their people's painted outfit
	g.changed = true

# Before the server's own step.
func _physics_process(_dt: float):
	if not world:
		return false
	ticks += 1
	var all: Array = world.habitat.actors
	for who in world.people.keys():
		var g = world.people[who]
		if not guests.has(who) and g not in people:
			guests[who] = ticks
			receive(g)
	for who in guests.keys():
		if not world.people.has(who):
			guests.erase(who)
		elif "measure" in args and ticks-guests[who]==int(STAYS*60):
			put(world.people[who],ground+Vector2(6 if giant else 0,0))
	stand(world,people+guests.keys().map(func(who): return world.people[who]),all,giant)
	steer(world,bots,people,all,ticks)
	return false

# The battle would wander off after the last of them, and leave whoever is watching behind.
func called_back(g) -> Vector2:
	var here: Vector2 = g.fight.motion.point
	var far := here.distance_to(ground)
	g.set_meta("back",far>STAYS_IN or g.get_meta("back",false) and far>STAYS_IN*.6)
	return here.direction_to(ground) if g.get_meta("back") else Vector2.ZERO

# Somebody real. They are as practised as the rest, and set down where it is thickest.
func receive(g):
	arm(g,1)
	put(g,ground+(AWAY if "measure" in args else Vector2(6 if giant else 0,0)))

func put(g,at: Vector2):
	g.halt()
	g.fight.motion.ensure_at(at)
	g.fight.motion.point = g.fight.motion.free_spot(at)
	g.changed = true

func stand(world_,everybody: Array,all: Array,huge: bool):
	for g in everybody:
		if g.has_meta("gone"):
			g.remove_meta("gone")
			g.fight.player.health = g.fight.player.vitality
			put(g,ground+Vector2.from_angle(ticks)*FROM)
	super(world_,everybody,[] if not huge else all,huge)
	if huge:
		return
	for s in all:
		if s.health<=0 and s.dead_time>LIES and not s.unplaced:
			world_.habitat.place_creature(s)
			s.point = world_.habitat.motion.free_spot(ground+Vector2.from_angle(s.id*2.4)*FROM)

# ---------------------------------------------------------------- the window

# The first and the last to be asked in every step and every frame, so that what lies
# between is what everybody else took.
class Watch extends Node:
	var began := 0
	func _init(first: bool):
		process_priority = -1000000 if first else 1000000
		process_physics_priority = process_priority
	var steps := 0               # sixty a second, however often it is drawn
	var stepping := 0            # microseconds of those in all,
	var framing := 0             # of what is done for each picture,
	var reading := 0             # of taking in what the server tells,
	var settling := 0            # of what Godot puts off until everybody is done: joints, above all,
	var painting := 0            # and of its drawing, with any waiting for the graphics chip
	var other: Watch
	func _ready():
		if other:
			RenderingServer.frame_pre_draw.connect(func(): began = Time.get_ticks_usec())
			RenderingServer.frame_post_draw.connect(func(): painting += Time.get_ticks_usec()-began)
	func settled():
		settling += Time.get_ticks_usec()-began
	func _physics_process(_dt):
		if other:
			stepping += Time.get_ticks_usec()-other.began
			steps += 1
			settled.call_deferred()
		began = Time.get_ticks_usec()
	func _process(_dt):
		if other:
			framing += Time.get_ticks_usec()-other.began
			settled.call_deferred()
		else:
			# Godot does this itself just before, where nobody can time it (watch).
			began = Time.get_ticks_usec()
			multiplayer.poll()
			reading += Time.get_ticks_usec()-began
		began = Time.get_ticks_usec()

# Only so many figures are shown, the nearest to the traveller. The others are neither posed nor
# drawn. They are still told of, move, bite and stand in the way, as they would if something
# cheaper were drawn in their place. Only here: nothing in the game does this.
class Nearest extends Node:
	const LOOK := 10             # steps between one look round and the next
	var coast
	var most := ALL
	var left_out := {}           # figure -> what of it was put out of sight
	var beasts := {}             # which of them are creatures
	var steps := 0
	func _init():
		process_physics_priority = 999999     # when everybody has moved
	func _physics_process(_dt):
		if steps%LOOK==0:
			look_round()
		steps += 1
		for figure in left_out:
			if not is_instance_valid(figure):
				continue
			# As if it had just been posed (take_shape in companion.gd and beast.gd).
			if beasts.has(figure):
				figure.moved = false
			else:
				figure.shown_turn = figure.turn
	func look_round():
		var ranks := []
		var here: Vector3 = coast.hero.position
		beasts.clear()
		for model in coast.creatures.values():
			beasts[model] = true
			ranks.append([model.stood.distance_squared_to(here),model])
		for other in coast.net.others.values():
			if other.visible:
				ranks.append([other.position.distance_squared_to(here),other])
		ranks.sort_custom(func(a,b): return a[0]<b[0])
		var out := {}
		for i in range(most,ranks.size()):
			out[ranks[i][1]] = true
		for figure in left_out.keys():
			if not is_instance_valid(figure):
				left_out.erase(figure)
			elif not out.has(figure):
				for part in left_out[figure]:
					if is_instance_valid(part):
						part.visible = true
				left_out.erase(figure)
		for figure in out:
			var parts: Array = left_out.get_or_add(figure,[])
			for part in figure.get_children():
				if part is Node3D and part.visible:
					part.visible = false
					parts.append(part)

var clock: Watch
var before: Watch
var nearest: Nearest
var table := []                   # what each limit came to
var frames := PackedFloat64Array()
var last := 0
var watching := false
var lost := false                 # the server, while measuring
var drawing := 0.0
var chip := 0.0
var words := Label.new()

func watch(many: int,foes: int):
	RenderingServer.render_loop_enabled = not "blind" in args
	before = Watch.new(true)
	clock = Watch.new(false)
	clock.other = before
	root.add_child(before)
	root.add_child(clock)
	multiplayer_poll = false
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	# The first start on a Mac can stand still for a minute while Metal gets ready. Only time in
	# which somebody could have answered counts.
	var waited := 0.0
	var told := false
	while not net.online:
		var began := Time.get_ticks_msec()
		await process_frame
		waited += minf(Time.get_ticks_msec()-began,200)
		if waited>30000 and not told:
			told = true
			print("Battle · nobody answers at %s:%d. Close the window, and send world.log from the folder named above." % [net.target.address,net.target.port])
	# Not slower because the Terminal is in front.
	coast.display.eases = false
	coast.display.slacken()
	words.position = Vector2(20,162)
	words.add_theme_constant_override("outline_size",5)
	words.add_theme_color_override("font_outline_color",Color("20241fd0"))
	coast.info.add_sibling(words)
	coast.debug = true
	print("Battle: %d people against %d %s. %s" % [many,foes,"giant" if giant else "creatures",computer()])
	if "measure" in args:
		await by_itself()
		quit()
		return
	coast.fight.log_event("You can’t fall here. Walk about, fight, zoom out.")
	await seconds(6)
	while true:
		await look("")

static func computer() -> String:
	return "%s, %s by %s, Godot %s" % [OS.get_processor_name(),RenderingServer.get_video_adapter_name(),RenderingServer.get_current_rendering_driver_name(),Engine.get_version_info().string]

func by_itself():
	# As often as it can be drawn, or a fast computer would only say how often its screen changes.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	coast.zoom = 22
	while coast.motion.point.distance_to(ground)<60 or coast.motion.point.distance_to(ground)>400:
		await process_frame
	await seconds(4)
	if "nearest" in args:
		await how_many()
		return
	await look("open ground")
	for level in ["max","high","medium","low"]:
		coast.display.level = level
		coast.display.dress()
		# Once more if the server was lost meanwhile, as when a computer stands still for long.
		for again in 3:
			await gathered()
			await look(level)
			if not lost:
				break
			print("Battle · the server was lost for a moment, so that one doesn't count")

# How many figures this computer can draw.
func how_many():
	coast.display.level = "max"
	coast.display.dress()
	await look("open ground")
	nearest = Nearest.new()
	nearest.coast = coast
	root.add_child(nearest)
	for most in LIMITS:
		if most<ALL and most>=clampi(int(given.many),0,400)+clampi(int(given.foes),1,400):
			continue
		nearest.most = most
		for again in 3:
			await gathered()
			await look("everybody drawn" if most==ALL else "nobody drawn" if most==0 else "only the nearest %d drawn" % most)
			if not lost:
				break
			table.pop_back()
			print("Battle · the server was lost for a moment, so that one doesn't count")
	print("Battle · for one picture, in ms:")
	print("Battle     %-27s %8s %7s %9s %8s %6s %6s %6s %6s %8s %6s" % ["","a second","people","creatures","picture","steps","told","poses","joints","drawing","rest"])
	for row in table:
		print("Battle     %-27s %8.0f %7d %9d %8.1f %6.1f %6.1f %6.1f %6.1f %8.1f %6.1f" % row)

# Until everybody is there to be seen, and has been for a little.
func gathered():
	var until := Time.get_ticks_msec()+40000
	while Time.get_ticks_msec()<until and (not net.online or coast.motion.point.distance_to(ground)>60 or net.others.size()<clampi(int(given.many),0,400)*.9):
		await process_frame
	await seconds(3)

func seconds(many: float):
	var until := Time.get_ticks_msec()+many*1000
	while Time.get_ticks_msec()<until:
		await process_frame

func _process(_dt: float):
	var now := Time.get_ticks_usec()
	if watching:
		lost = lost or not net.online
		frames.append((now-last)/1000.0)
		var view := root.get_viewport_rid()
		drawing += RenderingServer.viewport_get_measured_render_time_cpu(view)+RenderingServer.get_frame_setup_time_cpu()
		chip += RenderingServer.viewport_get_measured_render_time_gpu(view)
	last = now
	return false

# One line, about the next EACH seconds.
func look(what: String):
	frames.clear()
	drawing = 0
	chip = 0
	clock.steps = 0
	clock.stepping = 0
	clock.framing = 0
	clock.settling = 0
	clock.painting = 0
	before.reading = 0
	lost = false
	var from: int = net.about_tick
	var since := Time.get_ticks_usec()
	watching = true
	var seen := Vector2i.ZERO
	var looks := 0
	for i in 10:
		await seconds(EACH/10)
		seen += in_view()
		looks += 1
	watching = false
	var took := (Time.get_ticks_usec()-since)/1000000.0
	var many := frames.size()
	frames.sort()
	var pace := "%.0f frames a second, 95 in 100 within %.0f ms, the longest %.0f" % [many/took,frames[many*95/100],frames[-1]]
	var there := "%d people and %d creatures in view · the world at %.0f of 60" % [seen.x/looks,seen.y/looks,minf(60,(net.about_tick-from)/took)]
	var size: Vector2i = coast.display.drawn()
	if "blind" in args:
		drawing = 0
		chip = 0
	var costs := "%.1f ms of %.1f to move everybody, %.1f to draw them%s, %.1f to hear of them · %d draw calls, %.1f million triangles · %d × %d %s, zoom %.0f" % [
		clock.stepping/1000.0/maxi(1,clock.steps),STEP,(drawing+clock.framing/1000.0)/many,", %.1f on the graphics chip" % (chip/many) if chip>0 else "",before.reading/1000.0/many,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1e6,
		size.x,size.y,coast.display.LEVELS[coast.display.level].name,coast.zoom]
	print("Battle%s · %s · %s" % [" · "+what if what else "",pace,there])
	print("Battle     ",costs)
	words.text = pace+"\n"+there
	var parts := [clock.stepping,before.reading,clock.framing,clock.settling,clock.painting].map(func(all): return all/1000.0/many)
	table.append([what,many/took,seen.x/looks,seen.y/looks,took*1000/many]+parts+[took*1000/many-parts.reduce(func(a,b): return a+b)])
	if given.has("views"):
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(given.views.path_join("battle-%s.png" % (what.replace(" ","-") if what else str(Time.get_ticks_msec()))))
		RenderingServer.render_loop_enabled = not "blind" in args

func shown(figure) -> bool:
	return not nearest or not nearest.left_out.has(figure)

func in_view() -> Vector2i:
	var out := Vector2i.ZERO
	for one in net.others.values():
		out.x += int(one.visible and shown(one) and coast.camera.is_position_in_frustum(one.position+Vector3.UP))
	for one in coast.creatures.values():
		out.y += int(one.visible and shown(one) and coast.camera.is_position_in_frustum(one.position+Vector3.UP*.5))
	return out
