# Character review renders. Run with a display after import:
#   godot --audio-driver Dummy --resolution 1280x720 -s tests/characters.gd -- <folder> <mode> [looks] [who=a,b]
# Modes: heads, bodies, motion, lineup, healer, residents. `who` names the bodies,
# human and elf unless given, for example who=halfling_m,halfling_f. The camera
# frames each body by its own height. tools/sheet.py tiles the frames.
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

# Review looks: skin and hair as the game dresses each body.
const LOOKS := {"human":{},"elf":{"hair":"aaa49a","skin":"d9a98a"},
	"halfling_m":{"hair":"7a4a26","skin":"d39a76"},"halfling_f":{"hair":"a8552a","skin":"e0ab8c"}}
# Standing height in the game, for framing.
const TALL := {"human":1.76,"elf":1.82,"halfling_m":1.12,"halfling_f":1.07}
var who: Array = ["human","elf"]

func figure(body: String, names: Array, palette := {}) -> Node3D:
	var model: Node3D = Character.BODIES[Character.RIGS[body]].instantiate()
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
	model.scale = Vector3.ONE*Character.DRAW[body]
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
	var args := Array(OS.get_cmdline_user_args())
	for a in args.duplicate():
		if a.begins_with("who="):
			who = Array(a.trim_prefix("who=").split(","))
			args.erase(a)
	var folder: String = args[0] if args.size() else "characters"
	var mode: String = args[1] if args.size()>1 else "heads"
	DirAccess.make_dir_recursive_absolute("user://"+folder)
	root.add_child(camera)
	light()
	var everything := ["Skin","Hands","Eyes","Lashes","Brows","Hair"]
	var people := []
	for body in who:
		people.append(figure(body,everything,LOOKS[body]))
	var views := {"front":PI,"three":PI*.78,"side":PI/2,"back":0.0,"rear":-PI*.25,"above":PI*.85}
	if mode=="heads":
		camera.fov = 11
		for who in people.size():
			for i in people.size():
				people[i].visible = i==who
			for view in views:
				people[who].rotation.y = views[view]
				var top: float = minf(TALL[self.who[who]],1.76)
				camera.position = Vector3(0,top-.08,2.4)
				camera.rotation = Vector3(-.03,0,0)
				if view=="above":
					camera.position = Vector3(0,top+1.34,2.2)
					camera.look_at(Vector3(0,top-.14,0))
				await shot(folder,"head_%s_%s"%[self.who[who],view])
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
			for who in self.who:
				var names: Array = everything + looks[look]
				if "Hood" in names:
					names.erase("Hair")
				var palette: Dictionary = PALETTES[look].duplicate()
				palette.merge(LOOKS[who])
				var p := figure(who,names,palette)
				# Frame by height: a halfling fills the frame as a human does.
				var k: float = TALL[who]/1.76 if TALL[who]<1.76 else 1.0
				camera.fov = 25
				for view in ["front","three","side","back"]:
					p.rotation.y = views[view]
					camera.position = Vector3(0,.95*k,5.2*k)
					camera.rotation = Vector3(-.01,0,0)
					await shot(folder,"body_%s_%s_%s"%[look,who,view])
				# Close range: the weave, the leather and the hood's shadow.
				for close in [["chest",1.3,9.0],["face",1.6,5.5],["feet",.3,7.0]]:
					p.rotation.y = views["three"]
					camera.fov = close[2]
					var at: float = close[1]*k if close[0]!="face" else minf(TALL[who],1.76)-.16
					camera.position = Vector3(0,at+.25,5.2)
					camera.look_at(Vector3(0,at,0))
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
		for body in who:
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
			for who in self.who:
				var names: Array = everything + looks[look]
				if "Hood" in names:
					names.erase("Hair")
				var palette: Dictionary = PALETTES[look].duplicate()
				palette.merge(LOOKS[who])
				var p := figure(who,names,palette)
				var player: AnimationPlayer = p.get_node("AnimationPlayer")
				var k: float = TALL[who]/1.76 if TALL[who]<1.76 else 1.0
				camera.fov = 25
				for clip in ["Walk","Run","Swing","Fall"]:
					var length := player.get_animation(clip).length
					for i in 4:
						player.play(clip)
						player.seek(length*(i+.5)/4.0,true)
						player.pause()
						for view in ["three","back"]:
							p.rotation.y = views[view] if view!="three" else PI*.7
							camera.position = Vector3(0,.95*k,5.2*k)
							camera.rotation = Vector3(-.01,0,0)
							await shot(folder,"move_%s_%s_%s%d_%s"%[look,who,clip,i,view])
				p.free()
	print(ProjectSettings.globalize_path("user://"+folder))
	quit()
