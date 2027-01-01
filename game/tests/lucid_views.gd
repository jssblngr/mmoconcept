# Pictures of a friend who walks along in their sleep, beside whoever dreams them, by
# day and by night, and of the Travelers page. Server replies are injected.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -s "-screen 0 1280x720x24" \
#     godot --fixed-fps 60 --resolution 1280x720 -s tests/lucid_views.gd -- client
# With "near" only the first, with "two" somebody else's lucid of the same friend beside it, with "orders" only the row above the bar (orders.gd), with
# "waking" how they grow pale once their friend has signed in, and with "locks" as well one
# whose hair belongs to the face, all but gone.
# Images go to user://views/.
extends SceneTree

var scene
var net
var world

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared.") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	run.call_deferred()

func shot(label: String):
	# Nothing is drawn but the pictures (run with --fixed-fps 60): it all takes long here.
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://views")
	root.get_texture().get_image().save_png("user://views/"+label+".png")
	RenderingServer.render_loop_enabled = false
	print("Saved ",ProjectSettings.globalize_path("user://views/"+label+".png"))

func show_world():
	net.snapshot(world.snapshot())
	for i in 4:
		scene.present(Vector2.ZERO,1./60)
		for other in net.others.values():
			other.animate(scene,1./60)
		await process_frame

# The row above the bar: as they see fit, waiting with something to pick up, and led.
func orders():
	var row = scene.orders
	var tell := func(order: String,led: float,rest: float):
		net.on_packet(1,net.Protocol.message(net.Protocol.S_ORDERS,[["Thorn~Mara","Thorn",order,led,rest,world.lucids.ORDERS,-1.0,300.0]]))
	scene.zoom = 14
	tell.call("free",0.0,0.0)
	await show_world()
	await shot("orders-free")
	tell.call("wait",0.0,21.0)
	scene.action.text = "Pick up  ·  E"
	scene.action.show()
	await shot("orders-wait")
	scene.action.hide()
	world.people["Thorn~Mara"].fight.motion.point += Vector2(4,7)
	tell.call("wait",14.0,0.0)
	row.lean = 1.0
	await show_world()
	for i in 12:
		await show_world()
	await shot("orders-lead")
	tell.call("free",0.0,0.0)
	scene.open_page("satchel")
	await shot("orders-page")
	scene.windows.close()
	scene.system.open("keys")
	await shot("keys")
	scene.system.hide()

# Fast asleep, half of the time gone, and all but gone, by day and by night.
func waking():
	scene.zoom = 7
	var locks: bool = "locks" in OS.get_cmdline_user_args()
	if locks:
		world.people["Thorn~Mara"].book.guise[0] = 1
	for hour in ([12.0] if locks else [12.0,0.5]):
		world.clock.hour = hour
		scene.clock.hour = hour
		for left in ([5.0] if locks or hour<1 else [-1.0,150.0,5.0]):
			net.on_packet(1,net.Protocol.message(net.Protocol.S_ORDERS,[["Thorn~Mara","Thorn","free",0.0,0.0,world.lucids.ORDERS,left,300.0]]))
			for i in (12 if left<0 or hour<1 else 2):
				await show_world()
			scene.orders._process(0)
			await shot("waking-%s-%d" % ["locks" if locks else "day" if hour>1 else "night",maxi(0,int(left))])

func run():
	RenderingServer.render_loop_enabled = false
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	net = scene.net
	net.set_physics_process(false)
	net.cancel()
	net.on_packet(1,net.Protocol.message(net.Protocol.S_ENTERED,{"name":"Mara","motd":""}))
	world = net.World.new(scene.motion,"user://views-world")
	world.dev = true
	for who in ["Mara","Thorn","Wren"]:
		world.join(who,world.people.size()+2)
		var g = world.people[who]
		g.book.owner = who
		g.book.profession = "Fighter" if who=="Mara" else "Healer"
		g.book.stone = who!="Mara"
		g.book.worn.Mantle = "ember"
		g.dirty = true
		world.checkpoint(g)
	var at: Vector2 = world.people.Mara.fight.motion.point
	world.leave("Thorn")
	world.people.erase("Thorn")
	world.lucids.met["Mara Thorn"] = 1e6
	print(world.lucids.call_for(world.people.Mara,"Thorn","Thorn"))
	if not world.people.has("Thorn~Mara"):
		quit(1)
		return
	world.people["Thorn~Mara"].fight.motion.point = at+Vector2(1.3,0)
	world.people.Wren.fight.motion.point = at+Vector2(-1.3,0)
	for g in world.people.values():
		g.fight.player.facing = Vector2(0,-1)
	if "waking" in OS.get_cmdline_user_args():
		await waking()
		quit()
		return
	if "orders" in OS.get_cmdline_user_args():
		await orders()
		quit()
		return
	scene.zoom = 7
	if "two" in OS.get_cmdline_user_args():
		world.lucids.met["Thorn Wren"] = 1e6
		print(world.lucids.call_for(world.people.Wren,"Thorn","Thorn"))
		world.people["Thorn~Wren"].fight.motion.point = at+Vector2(-2.9,.6)
		world.people["Thorn~Wren"].fight.player.facing = Vector2(0,-1)
		await show_world()
		for who in ["Thorn~Mara","Thorn~Wren"]:
			net.others[who].tag.show()
		scene.hint.hide()
		await shot("two")
		quit()
		return
	await show_world()
	net.others["Thorn~Mara"].tag.show()
	net.others.Wren.tag.show()
	scene.hint.hide()
	await shot("near")
	if "near" in OS.get_cmdline_user_args():
		quit()
		return
	scene.zoom = 14
	await show_world()
	await shot("play")
	net.on_packet(1,net.Protocol.message(net.Protocol.S_ROSTER,{"names":["Ash","Fennel","Mara","Wren"],"out":[],"in":[],"friends":["Bracken","Thorn","Wren"]}))
	net.select("Bracken")
	scene.open_page("travelers")
	await shot("page-away")
	net.select("Thorn")
	await shot("page-with")
	net.select("Wren")
	await shot("page-here")
	scene.windows.close()
	world.clock.hour = 0.5
	scene.clock.hour = 0.5
	await show_world()
	for i in 40:
		scene.present(Vector2.ZERO,1./60)
		await process_frame
	await shot("night")
	quit()
