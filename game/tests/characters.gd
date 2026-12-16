# Character review renders. Run with a display after import:
#   godot --audio-driver Dummy --resolution 1280x720 -s tests/characters.gd -- <folder> [heads|bodies|dwarves|dwarf_reel]
# Saves frames into user://<folder>/ under the game's sun, sky and grading.
extends SceneTree

const Character = preload("res://character.gd")
var camera := Camera3D.new()
# Dye sets for review: the shirt families and each mantle's colours.
const PALETTES := {
	"tunic":{"shirt":"216267","shirt_trim":"173f43","pants":"423939","boots":"673720"},
	"linen":{"shirt":"f2ede0","shirt_trim":"c9bfa8","pants":"423939","boots":"673720"},
	"ember":{"shirt":"8e7652","pants":"332723","boots":"30241e","mantle":"d05a22","mantle_trim":"f0a848"},
	"fern":{"shirt":"edac48","pants":"332723","boots":"30241e","mantle":"365034","mantle_trim":"e8b357"},
	"dusk":{"shirt":"c8391e","pants":"423939","boots":"30241e","mantle":"4e3270","mantle_trim":"e8c886"},
	"tide":{"shirt":"8e7652","pants":"332723","boots":"2966b5","mantle":"247f8b","mantle_trim":"e3ad50"},
	"hood":{"shirt":"8e7652","pants":"332723","boots":"30241e","mantle":"365034","mantle_trim":"e8b357"},
	"circlet":{"shirt":"f2ede0","shirt_trim":"c9bfa8","pants":"423939","boots":"673720"},
}

func _initialize():
	run.call_deferred()

func figure(body: String, names: Array, palette := {}) -> Node3D:
	var model: Node3D = Character.BODIES["human"].instantiate()
	root.add_child(model)
	var skeleton: Skeleton3D = model.get_node("Traveler/Skeleton3D")
	for child in skeleton.get_children():
		child.free()
	var outfit := MeshInstance3D.new()
	outfit.name = "Outfit"
	skeleton.add_child(outfit)
	outfit.skeleton = NodePath("..")
	outfit.skin = Character.skin(body)
	outfit.mesh = Character.build(body,names.filter(func(n): return Character.has_piece(body,n)),palette)
	if body=="elf":
		model.scale = Vector3.ONE*1.035
	var player: AnimationPlayer = model.get_node_or_null("AnimationPlayer")
	if player:
		player.play("Idle")
		player.pause()
		player.seek(.4,true)
	return model

func light():
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-41,-67,0)
	sun.light_color = Color("ffdcae")
	sun.light_energy = 1.06
	sun.shadow_enabled = true
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2d3a3c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8fa9d4")
	env.ambient_light_energy = .5
	env.adjustment_enabled = true
	env.adjustment_saturation = .86
	env.adjustment_contrast = 1.08
	camera.environment = env

func shot(folder: String, label: String):
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://%s/%s.png" % [folder,label])

func run():
	var args := OS.get_cmdline_user_args()
	var folder: String = args[0] if args.size() else "characters"
	var mode: String = args[1] if args.size()>1 else "heads"
	DirAccess.make_dir_recursive_absolute("user://"+folder)
	root.add_child(camera)
	light()
	if mode=="dwarf_reel":
		await dwarf_reel(folder)
		quit()
		return
	var everything := ["Skin","Hands","Eyes","Lashes","Brows","Hair"]
	var people := [figure("human",everything),figure("elf",everything,{"hair":"aaa49a","skin":"d9a98a"})]
	var views := {"front":PI,"three":PI*.78,"side":PI/2,"back":0.0,"rear":-PI*.25,"above":PI*.85}
	if mode=="dwarves":
		for p in people:
			p.free()
		var Traveler = load("res://traveler.gd")
		var row := []
		for body in ["human","dwarf_m","dwarf_f","elf"]:
			var t = Traveler.new()
			root.add_child(t)
			t.set_body(body)
			t.dress("","","flax","slate","hide")
			t.pose(Vector2.ZERO,0,load("res://player.gd").new())
			t.tree.active = false
			t.player.play("Idle")
			t.player.pause()
			t.player.seek(.4,true)
			t.position.x = (row.size()-1.5)*.78
			t.rotation.y = PI*.9
			row.append(t)
		camera.fov = 25
		camera.position = Vector3(0,1.04,5.34)
		camera.look_at(Vector3(0,.9,0))
		await shot(folder,"line")
		row.pop_back().free()
		row.pop_front().free()
		for i in 2:
			var p = row[i]
			p.dress("fern" if i==0 else "dusk","","flax" if i==0 else "white","slate","hide")
		for view in ["front","three","side","back"]:
			for i in 2:
				row[i].position.x = (i-.5)*.99
				row[i].rotation.y = views[view]
			camera.position = Vector3(0,.94,3.77)
			camera.look_at(Vector3(0,.68,0))
			await shot(folder,"pair_"+view)
			for i in 2:
				row[i].position.x = (i-.5)*.48
			camera.position = Vector3(0,1.25,1.61)
			camera.look_at(Vector3(0,1.15,0))
			await shot(folder,"portrait_"+view)
		for i in 2:
			row[i].dress("ember","crown","white","oat","hide",true)
			row[i].rotation.y = PI*.89
		await shot(folder,"hood")
	if mode=="heads":
		camera.fov = 11
		for who in people.size():
			for i in people.size():
				people[i].visible = i==who
			for view in views:
				people[who].rotation.y = views[view]
				camera.position = Vector3(0,1.68,2.4)
				camera.rotation = Vector3(-.03,0,0)
				if view=="above":
					camera.position = Vector3(0,3.1,2.2)
					camera.look_at(Vector3(0,1.62,0))
				await shot(folder,"head_%s_%s"%[["human","elf"][who],view])
	if mode=="bodies":
		# Each look alone, front, three-quarter, side and back, close and at play zoom.
		for p in people:
			p.free()
		var looks := {
			"tunic":["Tunic","Belt","Breeches","Boots"],
			"linen":["Linen","Belt","Breeches","Boots"],
			"ember":["Tunic","Belt","Breeches","Boots","Ember"],
			"fern":["Tunic","Belt","Breeches","Boots","Fern"],
			"dusk":["Tunic","Belt","Breeches","Boots","Dusk"],
			"tide":["Tunic","Belt","Breeches","Boots","Tide"],
			"hood":["Tunic","Belt","Breeches","Boots","Fern","Hood"],
			"circlet":["Linen","Belt","Breeches","Boots","Circlet"],
		}
		var only: String = args[2] if args.size()>2 else ""
		for look in looks:
			if only!="" and not look in only.split(","):
				continue
			for who in ["human","elf"]:
				var names: Array = everything + looks[look]
				if "Hood" in names:
					names.erase("Hair")
				var palette: Dictionary = PALETTES[look].duplicate()
				if who=="elf":
					palette.merge({"hair":"aaa49a","skin":"d9a98a"})
				var p := figure(who,names,palette)
				camera.fov = 25
				for view in ["front","three","side","back"]:
					p.rotation.y = views[view]
					camera.position = Vector3(0,.95,5.2)
					camera.rotation = Vector3(-.01,0,0)
					await shot(folder,"body_%s_%s_%s"%[look,who,view])
				# Close range: the weave, the leather and the hood's shadow.
				for close in [["chest",1.3,9.0],["face",1.6,5.5],["feet",.3,7.0]]:
					p.rotation.y = views["three"]
					camera.fov = close[2]
					camera.position = Vector3(0,close[1]+.25,5.2)
					camera.look_at(Vector3(0,close[1],0))
					await shot(folder,"body_%s_%s_%s"%[look,who,close[0]])
				camera.fov = 25
				# Play camera: 34 degrees down, 25 degree field, 40 px per metre.
				p.rotation.y = views["three"]
				camera.position = Vector3(0,.9,0)+Vector3(0,sin(deg_to_rad(34)),cos(deg_to_rad(34)))*40.6
				camera.look_at(Vector3(0,.9,0))
				await shot(folder,"body_%s_%s_play"%[look,who])
				p.free()
	if mode=="lineup" or mode=="healer":
		# The old traveller beside the new human and elf, at close range and play zoom.
		for p in people:
			p.free()
		var Traveler = load("res://traveler.gd")
		var row := []
		# The old traveller (art/traveler.glb, before 0.37) can be restored from Git
		# history for a fresh comparison; docs/art/characters/lineup.jpg keeps one.
		if mode=="lineup" and ResourceLoader.exists("res://art/traveler.glb"):
			var old: Node3D = load("res://art/traveler.glb").instantiate()
			root.add_child(old)
			row.append(old)
		for body in ["human","elf"]:
			var t = Traveler.new()
			root.add_child(t)
			t.set_body(body)
			if mode=="lineup":
				t.dress("ember","","flax","slate","hide")
			else:
				t.dress("","","white","slate","hide")
			t.show_stone(true)
			row.append(t)
		for i in row.size():
			row[i].position.x = (i-(row.size()-1)/2.0)*.95
		camera.fov = 25
		for view in ["front","three","side","back"]:
			for r in row:
				r.rotation.y = views[view]
			camera.position = Vector3(0,.95,6.2)
			camera.rotation = Vector3(-.01,0,0)
			await shot(folder,"%s_%s"%[mode,view])
		for zoom: float in [18.0,11.0]:
			for r in row:
				r.rotation.y = views["three"]
			var distance: float = 40.6*zoom/18.0
			camera.position = Vector3(0,.9,0)+Vector3(0,sin(deg_to_rad(34)),cos(deg_to_rad(34)))*distance
			camera.look_at(Vector3(0,.9,0))
			await shot(folder,"%s_play%d"%[mode,int(zoom)])
	if mode=="residents":
		# Everyone in Kettlewick as the village dresses them, hats included.
		for p in people:
			p.free()
		var village = load("res://neighbors.gd").new()
		root.add_child(village)
		village.populate(load("res://tests/stand_in_land.gd").new())
		var row: Array = village.actors.values()
		for i in row.size():
			row[i].position.x = (i-(row.size()-1)/2.0)*.95
		camera.fov = 25
		for view in ["front","three","back"]:
			for r in row:
				r.rotation.y = views[view]
			camera.position = Vector3(0,.95,9.5)
			camera.rotation = Vector3(-.01,0,0)
			await shot(folder,"residents_%s"%view)
	if mode=="motion":
		# Clip frames for clipping checks: every look that hangs, on both bodies.
		for p in people:
			p.free()
		var looks := {"ember":["Tunic","Belt","Breeches","Boots","Ember"],
			"dusk":["Tunic","Belt","Breeches","Boots","Dusk"],
			"linen":["Linen","Belt","Breeches","Boots","Fern","Hood"]}
		var only: String = args[2] if args.size()>2 else ""
		for look in looks:
			if only!="" and not look in only.split(","):
				continue
			for who in ["human","elf"]:
				var names: Array = everything + looks[look]
				if "Hood" in names:
					names.erase("Hair")
				var palette: Dictionary = PALETTES[look].duplicate()
				if who=="elf":
					palette.merge({"hair":"aaa49a","skin":"d9a98a"})
				var p := figure(who,names,palette)
				var player: AnimationPlayer = p.get_node("AnimationPlayer")
				camera.fov = 25
				for clip in ["Walk","Run","Swing","Fall"]:
					var length := player.get_animation(clip).length
					for i in 4:
						player.play(clip)
						player.seek(length*(i+.5)/4.0,true)
						player.pause()
						for view in ["three","back"]:
							p.rotation.y = views[view] if view!="three" else PI*.7
							camera.position = Vector3(0,.95,5.2)
							camera.rotation = Vector3(-.01,0,0)
							await shot(folder,"move_%s_%s_%s%d_%s"%[look,who,clip,i,view])
				p.free()
	print(ProjectSettings.globalize_path("user://"+folder))
	quit()

# Both dwarf fits in the same light. Stretch short clips for review at 24 fps.
func dwarf_reel(folder: String):
	var row := []
	for body in ["dwarf_m","dwarf_f"]:
		var t = load("res://traveler.gd").new()
		root.add_child(t)
		t.set_body(body)
		t.tree.active = false
		if row.is_empty():
			t.dress("fern","","flax","slate","hide")
		else:
			t.dress("dusk","crown","white","slate","hide")
		t.position.x = (row.size()-.5)*1.47
		t.rotation.y = PI*.82
		row.append(t)
	camera.fov = 25
	camera.position = Vector3(-.14,1.25,4.97)
	camera.look_at(Vector3(-.14,.67,0))
	var frame := 0
	for section in [["Idle",24,1],["Walk",30,2],["Run",20,3],["Swing",20,1],["Hit",13,1],["Fall",36,1]]:
		var clip: String = section[0]
		for t in row:
			t.player.play(clip)
			t.player.pause()
		for i in section[1]*section[2]:
			for t in row:
				var duration: float = t.player.get_animation(clip).length
				t.player.seek(duration*(i%section[1])/section[1],true)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://%s/frame%03d.png" % [folder,frame])
			frame += 1
