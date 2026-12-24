# Can the land keep up with a wisp? The whole solo game, with somebody carried
# along a road at a given speed, and how long each frame's own work took. Not a
# check with a verdict: it prints numbers (docs/playtesting.md).
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/swift.gd -- --ashore speed=19.5 to=5520,4180 from=4640,3850
# Optional: from=, far=900 (metres), way=list for the markers of the regions.
extends SceneTree


class Last extends Node:
	var tree
	func _process(_dt):
		tree.over()

var coast
var began := 0
var spent := PackedFloat32Array()
var counting := false
var thought := 0

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	Engine.max_fps = 60
	run.call_deferred()

func option(key: String,other: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(key+"="):
			return arg.trim_prefix(key+"=")
	return other

func over():
	if counting and began:
		var took := (Time.get_ticks_usec()-began)/1000.0
		spent.append(took)
		if took>16.7:
			print("SWIFT %.0f ms at %s, %.0f of it before the picture, new models %s, tile %s" % [took,coast.motion.point.round(),(thought-began)/1000.0,coast.creatures.size()+coast.stable.values().reduce(func(n,l): return n+l.size(),0),coast.stream.maker.key if coast.stream.maker else "none"])
	began = 0

func run():
	change_scene_to_file("res://coast.tscn")
	await process_frame
	await process_frame
	coast = current_scene
	var last := Last.new()
	last.tree = self
	last.process_priority = 1000
	root.add_child(last)
	process_frame.connect(func(): thought = Time.get_ticks_usec())
	physics_frame.connect(func():
		if not began:
			began = Time.get_ticks_usec())
	var marks := {}
	for r in coast.motion.map.region_list():
		if not marks.has(r.region):
			marks[r.region] = r.at
	if option("way","")=="list":
		print(marks)
		quit()
		return
	var from: Vector2 = str_to_var("Vector2(%s)" % option("from","")) if option("from","") else coast.motion.point
	var to: Vector2 = str_to_var("Vector2(%s)" % option("to",""))
	coast.arrive(from)
	coast.fight.invincible = true
	for i in 240:
		await physics_frame
	var speed := float(option("speed","19.5"))
	var far := float(option("far","900"))
	var p: Vector2 = from
	var gone := 0.0
	var loads: int = coast.stream.loads
	counting = true
	while gone<far and p.distance_to(to)>.5:
		p = p.move_toward(to,speed/60)
		gone += speed/60
		coast.motion.point = p
		await physics_frame
	counting = false
	var sorted := Array(spent)
	sorted.sort()
	var lost := 0.0
	for ms in spent:
		lost += maxf(0,ms-16.7)
	print("SWIFT speed %.1f  metres %d  frames %d  tiles %d  middle %.1f  99th %.1f  longest %.1f ms  over 16.7: %d  over 33: %d  lost %.0f ms" % [speed,gone,spent.size(),coast.stream.loads-loads,sorted[sorted.size()/2],sorted[int(sorted.size()*.99)],sorted[-1],
		sorted.filter(func(ms): return ms>16.7).size(),sorted.filter(func(ms): return ms>33.3).size(),lost])
	print("SWIFT longest ones ",sorted.slice(-8).map(func(ms): return snappedf(ms,.1)))
	quit()
