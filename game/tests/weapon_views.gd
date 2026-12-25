# How each weapon is carried and swung, for looking at (moves.gd).
# xvfb-run -a godot --resolution 1500x900 -s tests/weapon_views.gd -- FOLDER [body ...]
extends SceneTree

const Moves = preload("res://moves.gd")
const Weapons = preload("res://weapons.gd")
const AT := {"Short":[-1.0,.05,.10,.16,.24,.36],"Dagger":[-1.0,.04,.08,.14,.22,.35],"Sword":[-1.0,.05,.12,.18,.28,.4],"Maul":[-1.0,.15,.28,.36,.42,.52,.85,1.1]}

func _initialize():
	run.call_deferred()

func run():
	var words := OS.get_cmdline_user_args()
	var folder: String = words[0] if words else "/tmp"
	var bodies: Array = Array(words).slice(1) if words.size()>1 else ["human_m"]
	var world := Node3D.new()
	root.add_child(world)
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("5c7550")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cfdcee")
	env.ambient_light_energy = .7
	camera.environment = env
	var sun := DirectionalLight3D.new()
	world.add_child(sun)
	sun.rotation_degrees = Vector3(-48,-35,0)
	for body in bodies:
		var row := 0
		var cast := []
		for id in AT:
			for i in AT[id].size():
				var a = preload("res://traveler.gd").new()
				world.add_child(a)
				a.set_body(body)
				a.arm(id)
				a.dress("","","flax")
				a.position = Vector3(i*2.2,0,row*2.4)
				cast.append([a,id,AT[id][i]])
			row += 1
		for frame in 30:
			for c in cast:
				var p = preload("res://player.gd").new()
				Weapons.show(p,c[1])
				# Facing right and a little toward whoever looks.
				p.facing = Vector2(1,-.35).normalized()
				p.swing_direction = p.facing
				p.cooldown = p.interval-c[2] if c[2]>=0 else 0.0
				c[0].pose(Vector2(.02,0) if false else Vector2.ZERO,1.0/60,p)
			await process_frame
		for view in [["side",Vector3(0,3.2,9)],["play",Vector3(0,9,7)]]:
			var middle := Vector3(7.7,.9,2.9)
			camera.position = middle+view[1]
			camera.look_at(middle)
			camera.size = 9.6 if view[0]=="side" else 10.5
			await process_frame
			await process_frame
			root.get_texture().get_image().save_png("%s/%s_%s.png" % [folder,body,view[0]])
		for c in cast:
			c[0].queue_free()
		await process_frame
	quit()
