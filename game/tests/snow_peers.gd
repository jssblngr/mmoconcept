# Snow, trodden paths and a frozen lake in shared play (0.59): a real server and
# two real clients (tools/snow.sh). Mara treads a path, Thorn stands by and is
# told of it, both walk through snow and over ice, and what each client foresees
# agrees with the server. Works over tools/netem.py as well.
extends SceneTree

const MOOR := Vector2(3900,6640)     # open heath by Cedarhearth
const ICE := Vector2(5400,6100)      # out on Lake Talon Bend
var coast
var net
var root_path := ""
var worst := 0.0
var steps := 0

func _initialize():
	root_path = OS.get_environment("XDG_DATA_HOME")
	if not root_path.begins_with("/tmp/shared.") or not OS.get_user_data_dir().begins_with(root_path+"/"):
		quit(2)
		return
	run.call_deferred()

func mark(label: String,words:=""):
	var f := FileAccess.open(root_path+"/"+label,FileAccess.WRITE)
	f.store_string(words)
	f.close()

func seen(label: String) -> bool:
	return FileAccess.file_exists(root_path+"/"+label)

func play(heading:=Vector2.ZERO):
	if net.online:
		net.play(heading,1./60)
		steps += 1
		worst = maxf(worst,net.prediction.correction)
	await physics_frame

func check(ok: bool,label: String):
	print("Pass " if ok else "FAIL ",label)
	if not ok:
		printerr("FAIL ",label)
		quit(1)

func until(test: Callable,label: String):
	for i in 1800:
		if test.call():
			print("Pass ",label)
			return
		if net.get("world"):
			await physics_frame
		else:
			await play()
	check(false,label+" at %s" % coast.motion.point)
	await process_frame

func run():
	change_scene_to_file("res://coast.tscn")
	await scene_changed
	coast = current_scene
	net = coast.net
	if net.world:
		await serve()
		return
	coast.set_physics_process(false)
	await until(func(): return net.online,"join")
	mark(net.who)
	await until(func(): return seen("moor") and coast.motion.point.distance_to(MOOR)<12,"out in the snow")
	await until(func(): return coast.weather.warmth<12 and coast.motion.snowed(coast.motion.point).x>25,"told of winter and %d cm of snow" % coast.motion.snowed(coast.motion.point).x)
	coast.following = true
	if net.who=="Mara":
		await mara()
	else:
		await thorn()
	await until(func(): return seen("lake") and coast.motion.point.distance_to(ICE)<12,"out on the lake")
	await until(func(): return coast.motion.frozen(coast.motion.point),"which is frozen")
	await smooth("over ice",[Vector2.UP,Vector2.DOWN,Vector2.RIGHT])
	mark(net.who+" done")
	quit()

# Round about, and how far the server ever had to put them right. A computer
# with too much to do skips steps, and each costs a sixtieth of a second's
# running, on grass as on ice. So the walk is tried up to three times: when the
# two sides really disagree, it shows in all of them.
func smooth(what: String,ways: Array):
	var told := ""
	for attempt in 3:
		for i in 30:
			await play()
		worst = 0.0
		var from: Vector2 = coast.motion.point
		var far := 0.0
		for way in ways:
			for i in 80:
				await play(way)
				far = maxf(far,coast.motion.point.distance_to(from))
		told = "%s they go %.1f m and are put right by %.3f m at most" % [what,far,worst]
		if far>3 and worst<.06:
			check(true,told)
			return
		print("Again: ",told)
	check(false,told)

func mara():
	await until(func(): return seen("watching"),"Thorn is watching")
	var from: Vector2 = coast.motion.point
	for turn in 10:
		var aim: Vector2 = from+Vector2(0 if turn%2 else 5,0)
		for i in 80:
			var on: Vector2 = coast.motion.point.direction_to(aim) if coast.motion.point.distance_to(aim)>.4 else Vector2.ZERO
			await play(on)
	var half := from+Vector2(2.5,0)
	await until(func(): return coast.weather.trails.at(half)>.6,"a path is trodden")
	mark("trodden","%.3f,%.3f" % [half.x,half.y])
	await until(func(): return seen("seen"),"and seen")
	await smooth("in deep snow",[Vector2.UP,Vector2.LEFT,Vector2.DOWN])
	mark("Mara ready")

func thorn():
	check(coast.weather.trails.patches.is_empty() or coast.weather.trails.at(coast.motion.point+Vector2(0,3))==0,"untrodden snow")
	mark("watching")
	await until(func(): return seen("trodden"),"Mara has walked")
	for i in 30:
		await play()
	var said := FileAccess.get_file_as_string(root_path+"/trodden").split_floats(",")
	var half := Vector2(said[0],said[1])
	check(coast.weather.trails.at(half)>.6,"Thorn has the path as well: %.2f" % coast.weather.trails.at(half))
	check(coast.motion.underfoot(half).x<coast.motion.snowed(half).x*.75,"and it is easier going")
	mark("seen")
	await smooth("in deep snow",[Vector2.UP,Vector2.LEFT,Vector2.DOWN])
	mark("Thorn ready")

func serve():
	await until(func(): return seen("Mara") and seen("Thorn"),"two joined")
	place(MOOR)
	mark("moor")
	await until(func(): return seen("trodden"),"a path on the server")
	await until(func(): return seen("Mara ready") and seen("Thorn ready"),"both have walked in the snow")
	place(ICE)
	mark("lake")
	for i in 3600:
		if seen("Mara done") and seen("Thorn done") or seen("stop"):
			break
		await physics_frame

func place(at: Vector2):
	var i := 0
	for who in ["Mara","Thorn"]:
		var g = net.world.people[who]
		g.halt()
		g.fight.motion.ensure_at(at)
		g.fight.motion.point = g.fight.motion.free_spot(at+Vector2(0,i*4))
		i += 1
