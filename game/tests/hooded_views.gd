# Pictures of the two hooded figures: the traveller everybody is aboard ship, and the
# one a game master wears. Not a test: somebody looks at them, under the hood above all.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) VIEWS=/tmp/hooded xvfb-run -a -s "-screen 0 1280x720x24" godot --path game \
#     --audio-driver Dummy --rendering-driver opengl3 -s res://tests/hooded_views.gd -- close town:13 town:23 [who=cloaked]
#   close   on a plain stage: the whole figure from four sides, and under the hood from five
#   town:H  in Pebblewick at hour H, both side by side, at play zoom and nearer
#   walk:H  the traveller who is played, as each of them, at a walk
#   pass:H  a game master who comes, and one who goes (passing.gd), at so many moments of it
#   film:H  the same as so many pictures, twenty to the second, for a film
#   pale:H  a game master on their own screen, seen and unseen
#   large   twice as large, and nothing on the screen but the world: for the documents
extends SceneTree

const Traveler = preload("res://traveler.gd")
const Painted = preload("res://painted.gd")
var folder := OS.get_environment("VIEWS") if OS.get_environment("VIEWS") else "user://views"
var who := ["cloaked","gamemaster"].filter(func(id): return Painted.has(id))
var scale := 1
var man = preload("res://player.gd").new()

func _init():
	run()

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await process_frame
	scale = 2 if "large" in OS.get_cmdline_user_args() else 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("who="):
			who = Array(arg.trim_prefix("who=").split(","))
	for arg in OS.get_cmdline_user_args():
		if arg=="close":
			await close()
		elif arg.begins_with("town:"):
			await town(float(arg.get_slice(":",1)))
		elif arg.begins_with("walk:"):
			await walk(float(arg.get_slice(":",1)))
		elif arg.begins_with("pass:"):
			await passing(float(arg.get_slice(":",1)))
		elif arg.begins_with("pale:"):
			await pale(float(arg.trim_prefix("pale:")))
		elif arg.begins_with("film:"):
			await film(float(arg.get_slice(":",1)))
	quit()

func shoot(from: Viewport,label: String):
	from.get_texture().get_image().save_png(folder+"/"+label+".png")
	print(label)

func still(actor,frames := 30):
	for i in frames:
		actor.pose(Vector2.ZERO,1.0/30,man)
		await process_frame

func close():
	var stage := SubViewport.new()
	stage.size = Vector2i(520,720)*scale
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var lens := Camera3D.new()
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color("66706c")
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("adc8ee")
	air.ambient_light_energy = .61
	lens.environment = air
	stage.add_child(lens)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32,152,0)
	sun.light_color = Color("ffe4b5")
	sun.light_energy = 1.1
	stage.add_child(sun)
	man.facing = Vector2.DOWN
	for id in who:
		var actor := Traveler.new()
		actor.set_body(id)
		stage.add_child(actor)
		actor.arm("")
		actor.show_stone(false)
		await still(actor)
		for shot in [["front",0,8,0.95,2.2],["side",70,8,.95,2.2],["back",180,8,.95,2.2],["above",-25,34,.95,2.2],
				["hood",0,4,1.66,.52],["hood_left",-40,4,1.66,.52],["hood_right",40,4,1.66,.52],["hood_low",12,-18,1.66,.52],["hood_high",-20,34,1.66,.52]]:
			var turn := deg_to_rad(shot[1])
			var pitch := deg_to_rad(shot[2])
			lens.fov = 20
			var far: float = shot[4]*.5/tan(deg_to_rad(10))
			var aim := Vector3(0,shot[3]*actor.stature(),0)
			lens.position = aim+Vector3(sin(turn+PI)*cos(pitch),sin(pitch),cos(turn+PI)*cos(pitch))*far
			lens.look_at(aim)
			for i in 2:
				await process_frame
			shoot(stage,id+"_"+shot[0])
		actor.free()
	stage.free()

func coast(hour: float):
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	root.size = Vector2i(1280,720)*scale
	if scale>1:
		for layer in scene.find_children("*","CanvasLayer",true,false):
			layer.visible = false
	for i in 6:
		await process_frame
	scene.set_physics_process(false)
	scene.age = 60
	scene.hint.modulate.a = 0
	scene.clock.running = false
	scene.clock.hour = hour
	return scene

func walk(hour: float):
	var scene = await coast(hour)
	var start: Vector2 = scene.motion.point
	for id in who:
		scene.play_as(id)
		scene.motion.point = start+Vector2(-5.5,-3.5)
		# Only what is photographed is drawn. Nothing here waits for a frame that was.
		RenderingServer.render_loop_enabled = false
		for i in 130:
			if i==126:
				RenderingServer.render_loop_enabled = true
			var step := Vector2(1,.12).normalized()*1.9/60
			scene.motion.point += step
			scene.fight.player.facing = step.normalized()
			scene.zoom = 9
			scene.present(step,1.0/60)
			await process_frame
		shoot(root,"walk_%02d_%s"%[int(hour),id])
	scene.free()

# A game master beside the traveller who is played: [the figure, where they are].
func beside(scene) -> Array:
	var other = preload("res://companion.gd").new()
	scene.add_child(other)
	var there: Vector2 = scene.motion.point+Vector2(-1.9,-.3)
	var row := []
	row.resize(47)
	row[0] = there
	row[2] = Vector2(.5,-1).normalized()
	row[26] = 0
	other.setup("Farthing",row)
	other.receive(row,0)
	other.set_body("gamemaster")
	other.state.facing = row[2]
	other.position = Vector3(there.x,scene.motion.map.height(there,0),-there.y)
	scene.fight.player.facing = Vector2(-1,-.2).normalized()
	return [other,there]

func film(hour: float):
	var scene = await coast(hour)
	scene.hud.hide()
	scene.dock.hide()
	scene.motion.point += Vector2(1.9,-2.5)
	scene.zoom = 8
	for i in 120:
		scene.present(Vector2.ZERO,1.0/60)
	var one := beside(scene)
	var ground: float = one[0].position.y
	scene.passing.comes(one[0],one[1])
	for step in roundi(7.4*60):
		if step==roundi(3.7*60):
			scene.passing.goes(one[0],one[1])
		if step<roundi(3.7*60):
			one[0].position.y = ground-one[0].sunk
			one[0].pose(Vector2.ZERO,1.0/60,one[0].state)
		scene.present(Vector2.ZERO,1.0/60)
		# One picture for three steps, and only those are drawn.
		RenderingServer.render_loop_enabled = step%3==0
		await process_frame
		if step%3==0:
			shoot(root,"film_%02d_%03d"%[int(hour),step/3])
	RenderingServer.render_loop_enabled = true
	scene.free()

func passing(hour: float):
	for coming in [true,false]:
		var scene = await coast(hour)
		scene.hud.hide()
		scene.dock.hide()
		scene.motion.point += Vector2(1.9,-2.5)
		for i in 40:
			scene.present(Vector2.ZERO,1.0/60)
		if coming:
			scene.play_as("gamemaster")
			scene.fight.player.facing = Vector2(.3,-1).normalized()
			scene.hero.rotation.y = -atan2(.3,-1)
		else:
			# Somebody stands by and watches.
			var one := beside(scene)
			for i in 20:
				one[0].pose(Vector2.ZERO,1.0/30,one[0].state)
			scene.passing.goes(one[0],one[1])
		RenderingServer.render_loop_enabled = false
		var step := 0
		for at in [.35,.75,1.0,1.3,1.6,2.1,2.7]:
			while step<roundi(at*60):
				step += 1
				if step>=roundi(at*60)-2:
					RenderingServer.render_loop_enabled = true
				scene.zoom = 8
				scene.present(Vector2.ZERO,1.0/60)
				await process_frame
			shoot(root,"%s_%02d_%03d"%["come" if coming else "go",int(hour),roundi(at*100)])
			RenderingServer.render_loop_enabled = false
		RenderingServer.render_loop_enabled = true
		scene.free()

# As pale as a game master is on their own screen while nobody else sees them.
func pale(hour: float):
	var scene = await coast(hour)
	scene.hud.hide()
	scene.dock.hide()
	scene.play_as("gamemaster")
	scene.zoom = 6
	for on in [false,true]:
		scene.fight.unseen = on
		scene.hero.seem(on)
		for i in 300:
			scene.present(Vector2.ZERO,1.0/60)
		for i in 3:
			await process_frame
		shoot(root,"%s_%02d"%["unseen" if on else "seen",int(hour)])
	scene.free()

func town(hour: float):
	var scene = await coast(hour)
	for i in 40:
		scene.present(Vector2.ZERO,1.0/60)
	var here: Vector2 = scene.motion.point+Vector2(-.4,-2.4)
	var figures := []
	for i in who.size()*2:
		var actor := Traveler.new()
		actor.set_body(who[i%who.size()])
		scene.add_child(actor)
		var p := here+Vector2(-2.4+i*1.7,-.5*(i%2))
		actor.position = Vector3(p.x,scene.motion.map.height(p,0),-p.y)
		actor.arm("")
		actor.show_stone(false)
		figures.append(actor)
	for zoom in [18,7]:
		scene.zoom = zoom
		for k in figures.size():
			man.facing = Vector2.UP if k>=who.size() else Vector2(.25,-1).normalized()
			for i in 30:
				figures[k].pose(Vector2.ZERO,1.0/30,man)
		for i in 40:
			scene.present(Vector2.ZERO,1.0/60)
		for i in 3:
			await process_frame
		shoot(root,"town_%02d_%d"%[int(hour),zoom])
	scene.free()
