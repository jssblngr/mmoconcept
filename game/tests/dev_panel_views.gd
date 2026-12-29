# Renders the development panel (dev_panel.gd): alone, pointed at, asking, with a run going
# on, taking turns with another page, aboard ship and on a private development server.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 1280x720x24" \
#     godot --audio-driver Dummy --rendering-driver opengl3 --resolution 1280x720 -s tests/dev_panel_views.gd
# Images go to user://views/.
extends SceneTree

var scene

class Net:
	extends Node
	var dev := true
	var online := true
	var others := {}
	var lobby := {"input":{"visible":false},"visible":true}

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared.") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	run.call_deferred()

func shot(label: String):
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://views")
	root.get_texture().get_image().save_png("user://views/"+label+".png")
	print("Saved ",ProjectSettings.globalize_path("user://views/"+label+".png"))

func settle():
	scene.refresh()
	for i in 40:
		scene.present(Vector2.ZERO,1./60)

func point(id: String):
	scene.dev.hover = scene.dev.controls.find_key(id).get_center()

func run():
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.zoom = 14
	scene.clock.start(["hour=15"])
	scene.weather.start(scene.clock,["weather=clear"])
	settle()
	scene.dev.toggle()
	await shot("alone")
	scene.dev.use("invincible")
	scene.dev.use("hour")
	point("errand")
	await shot("pointed")
	scene.dev.use("erase")
	await shot("asking")
	scene.dev.use("clothes")
	settle()
	await shot("clothes")
	scene.dev.toggle()
	await shot("back")
	point("clothes")
	await shot("back")
	scene.dev.use("clothes")
	scene.dev.use("places")
	await shot("places")
	scene.dev.toggle()
	scene.dev.use("weather")
	await shot("weather")
	scene.dev.hide()
	scene.forecast.hide()
	scene.open_page("system")
	scene.system.open("keys")
	await shot("keys")
	scene.dev.toggle()
	scene.net = Net.new()
	await shot("server")
	scene.net.free()
	scene.net = null
	scene.dev.hide()
	scene.dev.use("sail")
	scene.dev.toggle()
	for i in 3:
		scene._physics_process(1./60)      # the ship's own words make way
	await shot("aboard")
	quit()
