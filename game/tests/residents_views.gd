# The residents where they stand, through the game's own camera, and what they cost.
# Needs a display (Xvfb works). Somebody looks at the pictures and reads the numbers.
#   XDG_DATA_HOME=$(mktemp -d) xvfb-run -a -s "-screen 0 1280x720x24" godot --path game \
#     --rendering-driver opengl3 -s res://tests/residents_views.gd -- --ashore out=/tmp/folk care host:20:11 fort@2262,3672:12:18
# A shot is a resident, or name@east,north, then :hour, :zoom and :talk for the conversation window.
# host>behind the bar first puts somebody at one of the places of their day (data/routines.json).
# detail=low draws them as that graphics setting does (display.gd).
# With "cost" it only makes everybody and says how long that took and how much room it takes.
extends SceneTree

const Residents = preload("res://residents.gd")
const Neighbors = preload("res://neighbors.gd")
const Traveler = preload("res://traveler.gd")

func _initialize():
	run.call_deferred()

func megabytes() -> float:
	return Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	var words := Array(OS.get_cmdline_user_args())
	if "cost" in words:
		await cost()
		quit()
		return
	var out := "user://"
	var shots := []
	var detail := ""
	var put := {}
	for word in words:
		if word.begins_with("out="):
			out = word.trim_prefix("out=")
		elif word.begins_with("detail="):
			detail = word.trim_prefix("detail=")
		elif ">" in word:
			put[word.get_slice(">",0)] = word.get_slice(">",1)
		elif not word.begins_with("-"):
			shots.append(word.split(":"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var began := Time.get_ticks_msec()
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	print("The world came up in %d ms" % (Time.get_ticks_msec()-began))
	if detail:
		scene.display.set_level(detail)
	for i in 3:
		await process_frame
	var spots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/routines.json")).spots
	for id in put:
		var spot: Array = spots[put[id]]
		var person: Dictionary = Residents.PEOPLE[id]
		Residents.put(id,Vector2(spot[0],spot[1]))
		person.heading = person.place.direction_to(Vector2(spot[2],spot[3]))
		person.walking = false
	for shot in shots:
		var hour := float(shot[1]) if shot.size()>1 and shot[1] else 12.0
		scene.clock.hour = hour
		scene.zoom = float(shot[2]) if shot.size()>2 and shot[2] else 18.0
		var name: String = shot[0]
		var at: Vector2
		if "@" in name:
			var place := name.get_slice("@",1).split(",")
			at = Vector2(float(place[0]),float(place[1]))
			name = name.get_slice("@",0)
		else:
			# In front of them, so that they face the camera as they turn to whoever is there.
			at = Residents.PEOPLE[name].place+Vector2(-.5,-1.6)
		scene.motion.point = at
		scene.motion.velocity = Vector2.ZERO
		scene.motion.ensure_at(at)
		scene.stream.update(at,false)
		scene.neighbors.everybody(at)
		scene.sync_view()
		scene.vista.update(at,10.0)
		scene.vista.update(at,10.0)
		# Held where they were put, or they'd be on their way home.
		for i in 12:
			for id in put:
				Residents.put(id,Vector2(spots[put[id]][0],spots[put[id]][1]))
				Residents.PEOPLE[id].walking = false
			await process_frame
		if shot.size()>3 and shot[3]=="talk":
			scene.interact() if scene.has_method("interact") else null
			await create_timer(.8).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("%s-%d%s.png" % [name,int(scene.zoom),"-talk" if shot.size()>3 and shot[3]=="talk" else ""]))
		var seen: int = scene.neighbors.actors.values().filter(func(a): return a.visible).size()
		var spent := Time.get_ticks_usec()
		for i in 60:
			scene.neighbors.animate(at,1/60.0,null)
		spent = Time.get_ticks_usec()-spent
		# As it goes, for whoever is waiting.
		printerr("%s, hour %.1f: %d residents drawn, %d draw calls, %d thousand triangles, %.0f MB of pictures, %.2f ms a step to move them" % [name,hour,seen,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1000,megabytes(),spent/60000.0])
		if shot.size()>3 and shot[3]=="talk":
			scene.talk.hide()
	quit()

# Everybody at once, in an empty room: how long the first look at each takes, and how much room.
func cost():
	for i in 3:
		await process_frame
	var before := megabytes()
	var worst := [0,""]
	var began := Time.get_ticks_usec()
	var triangles := 0
	var surfaces := 0
	var held := []
	for id in Residents.PEOPLE:
		var from := Time.get_ticks_usec()
		var actor := Traveler.new()
		Neighbors.likeness(actor,id)
		root.add_child(actor)
		Neighbors.figure(actor,id)
		held.append(actor)
		var took := Time.get_ticks_usec()-from
		if took>worst[0]:
			worst = [took,id]
		for piece in actor.find_children("*","MeshInstance3D",true,false):
			if piece.is_visible_in_tree() and piece.mesh:
				surfaces += piece.mesh.get_surface_count()
				for s in piece.mesh.get_surface_count():
					var index = piece.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX]
					triangles += (index.size() if index else piece.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX].size())/3
	print("%d residents made in %.0f ms (counting them too), the slowest %s in %.0f ms" % [held.size(),(Time.get_ticks_usec()-began)/1000.0,worst[1],worst[0]/1000.0])
	print("Each has %.1f surfaces and %.1f thousand triangles" % [float(surfaces)/held.size(),triangles/1000.0/held.size()])
	for i in 3:
		await process_frame
	print("Their pictures take %.0f MB" % (megabytes()-before))
	var again := Time.get_ticks_usec()
	for id in ["care","host","hollow"]:
		var actor := Traveler.new()
		Neighbors.likeness(actor,id)
		root.add_child(actor)
		Neighbors.figure(actor,id)
	print("One more of somebody already here takes %.0f ms" % ((Time.get_ticks_usec()-again)/3000.0))
