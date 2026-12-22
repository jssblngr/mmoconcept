# Renders the 0.36 gate, character selection, player list and social
# notices through the real client UI. Server replies are injected so the
# captures need no network. Run on a display:
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -s "-screen 0 1280x720x24" \
#     godot --resolution 1280x720 -s tests/online_views.gd -- client
# Images go to user://views/.
extends SceneTree

var scene
var net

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
	print("Saved ",label)

func run():
	root.size = Vector2i(1280,720)
	# A remembered server, as a bundled connect.cfg would provide.
	var cfg := ConfigFile.new()
	cfg.set_value("server","address","play.example.org")
	cfg.set_value("server","port",32732)
	cfg.set_value("server","name","Kettlewick")
	cfg.set_value("account","remember",true)
	cfg.set_value("account","name","mara")
	cfg.save("user://client.cfg")
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	net = scene.net
	net.cancel()
	net.gate.show_login()
	await shot("login")
	net.gate.registration = "invite"
	net.gate.show_register()
	await shot("register")
	net.gate.show_server()
	await shot("server")
	net.gate.show_login("Kettlewick isn’t answering at play.example.org. The server may be offline, or the address may have changed. Check with your host.",true)
	await shot("unavailable")
	net.gate.show_login("This game is version 0.35.0 but the server runs 0.36.0. Ask your host for the matching download.",true)
	await shot("version")
	net.phase = "select"
	net.on_packet(1,net.Protocol.message(net.Protocol.S_CHARACTERS,{"account":"Mara","server":"Kettlewick","limit":4,"characters":[
		{"name":"Mara","profession":"Fighter","worn":{"Mantle":"ember","Shirt":"rust","Pants":"slate","Boots":"hide"},"hood":false},
		{"name":"Wren","profession":"Healer","worn":{"Shirt":"white","Pants":"oat","Boots":"hide"},"hood":true},
		{"name":"Pip","profession":"Traveller","worn":{"Shirt":"flax","Pants":"oat"},"hood":false}]}))
	await shot("characters")
	# Enter the world with a companion nearby and the list open.
	net.on_packet(1,net.Protocol.message(net.Protocol.S_ENTERED,{"name":"Mara","motd":"Welcome back to Kettlewick."}))
	var world = net.World.new(scene.motion)
	world.join("Mara",2)
	world.join("Thorn",3)
	world.people.Thorn.book.profession = "Healer"
	world.people.Thorn.book.worn.Shirt = "white"
	world.people.Mara.fight.motion.point = Vector2(47,21.6)
	world.people.Thorn.fight.motion.point = Vector2(48.6,21.1)
	for i in 30:
		world.step()
		net.snapshot(world.snapshot())
		await physics_frame
	scene.zoom = 9
	net.select("Thorn")
	net.on_packet(1,net.Protocol.message(net.Protocol.S_ROSTER,{"names":["Ash","Mara","Thorn","Wren"],"out":["Thorn"],"in":["Thorn"],"friends":["Bracken","Thorn"]}))
	net.roster.toggle()
	for line in ["✦ Thorn is sharing experience with you.","✦ You share experience with Thorn."]:
		net.on_packet(1,net.Protocol.message(net.Protocol.S_NOTICE,["social",line]))
	await shot("world")
	scene.panel.hide()
	for line in ["✦ Thorn has fallen.","✦ You sense Thorn lies out in the eastern fields."]:
		net.on_packet(1,net.Protocol.message(net.Protocol.S_NOTICE,["alert",line]))
	net.lobby.expanded = true
	net.lobby.redraw()
	await shot("fallen")
	quit()
