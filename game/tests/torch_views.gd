extends SceneTree
# A torch burning down, to look at (torch.gd). Not a pass/fail suite.
#   xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --rendering-driver opengl3 --fixed-fps 60 \
#     -s tests/torch_views.gd -- out=/tmp/torches night two smoke pages
# And as Macs draw it, with a Vulkan driver: --rendering-method mobile instead of opengl3.

const Torch = preload("res://torch.gd")
const HERE := Vector2(1500,4030)          # among trees, north-east of Pebblewick
const STATES := [["fresh",0.0],["half",.74],["low",.90],["guttering",.985],["out",-1.0]]
var scene
var out := "user://"

func _initialize():
	run.call_deferred()

func run():
	var parts := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		else: parts.append(a)
	DirAccess.make_dir_recursive_absolute(out)
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	scene.clock.running = false
	scene.clock.hour = 23.5
	scene.clock.moon = 0.0
	scene.weather.fall = 0.0
	scene.weather.cloud = 0.0
	scene.streak.hide()          # which only the first step would
	scene.zoom = 17
	stand(HERE)
	scene.fight.player.facing = Vector2(.5,-.8).normalized()
	scene.hero.rotation.y = -atan2(.5,-.8)
	await settle(30)
	for part in parts if parts else ["night","two","smoke","pages"]:
		await call(part)
	quit()

func stand(at: Vector2):
	scene.motion.point = scene.motion.resume(at)
	scene.motion.velocity = Vector2.ZERO
	scene.motion.ensure_at(scene.motion.point)
	scene.stream.update(scene.motion.point,false)
	scene.sync_view()

func burnt(part: float):
	var b = scene.book
	b.bag["torch"] = 2
	b.worn.Left = "torch" if part>=0 else ""
	b.burned = maxf(part,0)*Torch.BURNS
	scene.hero.show_torch("")
	scene.refresh()

# Nothing is drawn while it waits: that needs --fixed-fps, and is all the time it takes
# without a graphics card.
func settle(frames: int):
	RenderingServer.render_loop_enabled = false
	for i in frames:
		scene.hero.pose(Vector2.ZERO,1.0/60,scene.fight.player)
		scene.lamps.advance(scene.clock.hour,scene.hero.position,1.0/60)
		await process_frame

func shoot(label: String):
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(label+".png"))
	print(label)

func night():
	root.canvas_cull_mask = 0
	for s in STATES:
		burnt(s[1])
		await settle(100)
		if s[0]=="guttering":
			# Between two dips.
			for i in 200:
				await settle(1)
				if scene.hero.torch.flick>.97:
					break
		await shoot("night_"+s[0])
	root.canvas_cull_mask = 0xFFFFF

# Hers is all but gone, and theirs is fresh.
func two():
	root.canvas_cull_mask = 0
	var other = preload("res://traveler.gd").new()
	scene.add_child(other)
	other.set_body("elf_f")
	burnt(.9)
	var at: Vector2 = scene.motion.point+Vector2(9,1)
	for gives in [1.0,Torch.gives(.9*Torch.BURNS)]:
		other.show_torch("")
		other.show_torch("Left",gives)
		other.position = scene.land.at(at.x,at.y)
		for i in 60:
			other.pose(Vector2.ZERO,1.0/60,scene.fight.player)
			await settle(1)
		await shoot("two_%d" % int(gives*100))
	other.queue_free()
	root.canvas_cull_mask = 0xFFFFF

# Going out, a moment at a time, from close by.
func smoke():
	root.canvas_cull_mask = 0
	var was: float = scene.zoom
	scene.zoom = 11
	scene.sync_view()
	var close := Camera3D.new()
	close.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	scene.add_child(close)
	close.global_transform = scene.camera.global_transform
	close.fov = scene.camera.fov*.4
	close.look_at(scene.hero.position+Vector3(0,1.6,0))
	close.current = true
	for s in [["close_fresh",0.0],["close_half",.74],["close_low",.9],["close_guttering",.985]]:
		burnt(s[1])
		await settle(90)
		await shoot(s[0])
	burnt(.999)
	await settle(60)
	Torch.burn(scene.book,60)
	scene.refresh()
	for i in 4:
		await settle([12,50,80,120][i])
		await shoot("close_out%d" % i)
	scene.zoom = was
	scene.camera.current = true
	close.queue_free()
	scene.sync_view()
	root.canvas_cull_mask = 0xFFFFF

func pages():
	burnt(.5)
	scene.open_page("satchel")
	scene.panel.selected = "torch"
	for part in [.5,.9]:
		burnt(part)
		scene.panel.queue_redraw()
		await settle(20)
		await shoot("satchel_%d" % int(part*100))
	scene.windows.close()
	scene.converse("factor")
	scene.talk.begin("factor",scene.book,scene.context())
	await settle(20)
	await shoot("nib")
	scene.book.bag.erase("torch")
	scene.book.worn.Left = ""
	scene.talk.begin("host",scene.book,scene.context())
	await settle(20)
	await shoot("orris")
