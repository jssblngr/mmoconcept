# Renders the bar and the Abilities page, alone and in shared play.
# Server replies are injected, so no network is needed.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -s "-screen 0 1280x720x24" \
#     godot --audio-driver Dummy --resolution 1280x720 -s tests/bar_views.gd [-- client]
# Images go to user://views/.
extends SceneTree

var scene

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared.") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	run.call_deferred()

func shot(label: String):
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://views")
	root.get_texture().get_image().save_png("user://views/"+label+".png")
	print("Saved ",ProjectSettings.globalize_path("user://views/"+label+".png"))

func settle():
	scene.refresh()
	for i in 40:
		scene.present(Vector2.ZERO,1./60)

func run():
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var net = scene.net
	if net:
		net.set_physics_process(false)
		net.cancel()
		net.on_packet(1,net.Protocol.message(net.Protocol.S_ENTERED,{"name":"Mara","motd":""}))
		var world = net.World.new(scene.motion)
		world.join("Mara",2)
		net.snapshot(world.snapshot())
	scene.zoom = 12
	await settle()
	await shot("bar-new")
	var b = scene.book
	b.profession = "Healer"
	b.stone = true
	b.visits.append(scene.fight.archery.LOAN)
	scene.fight.player.health = 60
	scene.fight.events.clear()
	settle()
	await shot("bar-healer")
	b.hold(b.TORCH,"Right")
	scene.fight.log_event(b.torch_line())
	settle()
	await shot("bar-torch")
	scene.open_page("abilities")
	scene.bar.hover = 5
	var at: Rect2 = scene.windows.skills.sources.find_key("where") if scene.windows.skills.sources.find_key("where") else Rect2(18,380,300,50)
	scene.windows.skills.hover = at.get_center()
	scene.windows.skills.queue_redraw()
	await shot("abilities")
	b.take_bow(true)
	settle()
	await shot("abilities-bow")
	b.take_bow(false)
	b.dark = true
	settle()
	await shot("abilities-dark")
	quit()
