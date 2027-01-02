# Renders of fishing gear (docs/crafting/fishing.md): Tarn's window with the ash rod
# for sale, Nib buying fish, and what they say of somebody's fishing, both rods in the hand, the ring
# that hooks a fish and the arrows that say where it pulls, by day and by night. Look
# at them, there is nothing here to pass. Needs xvfb.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 1280x720x24" \
#     godot --audio-driver Dummy --fixed-fps 60 --resolution 1280x720 -s tests/fishing_views.gd [-- rods | shop | nib | hooks | ring | arrows]
# Images go to user://views/.
extends SceneTree

const Angling = preload("res://angling.gd")
const Residents = preload("res://residents.gd")
var scene

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared.") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	run.call_deferred()

# Only what is kept is drawn: run it with --fixed-fps 60, and waiting costs next to nothing.
func shot(label: String):
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://views")
	root.get_texture().get_image().save_png("user://views/"+label+".png")
	RenderingServer.render_loop_enabled = false
	print("Saved ",ProjectSettings.globalize_path("user://views/"+label+".png"))

func wait(frames: int):
	for i in frames:
		await physics_frame

func run():
	RenderingServer.render_loop_enabled = false
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	await wait(4)
	scene.clock.hour = 12.0
	scene.zoom = 12
	scene.book.add(Angling.LOAN)
	scene.book.glints = 52
	scene.book.practise(Angling.CRAFT,4200)
	var wanted := OS.get_cmdline_user_args()
	if wanted.is_empty() or "shop" in wanted:
		scene.arrive(Residents.PEOPLE.quay.place+Vector2(1.2,0))
		await wait(20)
		scene.converse("quay")
		await wait(10)
		await shot("tarn")
		scene.talk.take(Angling.CRAFT)
		await wait(10)
		await shot("tarn-asked")
		scene.book.add("ash_rod")
		scene.talk.begin("quay",scene.book,scene.context())
		await wait(10)
		await shot("tarn-again")
		scene.book.spend("ash_rod",1)
		scene.talk.hide()
	if wanted.is_empty() or "nib" in wanted:
		scene.book.bag.merge({"mackerel":13,"flounder":3,"pollock":4,"grain":2},true)
		scene.arrive(Residents.PEOPLE.factor.place+Vector2(1.2,0))
		await wait(20)
		scene.converse("factor")
		await wait(10)
		await shot("nib")
		scene.talk.hide()
	if wanted.is_empty() or "hooks" in wanted:
		# What is on the hook: the words at the water, the float of each, and the satchel.
		scene.book.bag = {"willow_rod":1,"torch":1,"bait":37,"lure":3,"mackerel":10,"flounder":4}
		scene.zoom = 14
		scene.arrive(Vector2(1303,3927))
		await wait(30)
		scene.interact()
		await wait(60)
		for hook in ["bread","bait","lure"]:
			await shot("hook-"+hook)
			var line = scene.making.works.west_water.lines.values()[0]
			line.to = Vector2(1296,3934.5)
			scene.making.works.west_water.splash(line)
			await wait(30)
			await shot("float-"+hook)
			scene.making.works.west_water.go(line,0)
			await wait(30)
			scene.work("swap")
			await wait(20)
		scene.work("leave")
		await wait(20)
		scene.open_page("satchel")
		scene.panel.selected = "bait"
		scene.panel.queue_redraw()
		await wait(20)
		await shot("satchel")
		scene.panel.toggle()
	if wanted.is_empty() or "ring" in wanted or "arrows" in wanted:
		await fight(wanted)
	if wanted.is_empty() or "rods" in wanted:
		for rod in ["willow","ash"]:
			if rod=="ash":
				scene.book.add("ash_rod")
				# Away from the water, so that they take it up anew.
				scene.arrive(Vector2(1330,3950))
				await wait(20)
			scene.arrive(Vector2(1303,3927))
			await wait(30)
			scene.interact()
			await wait(50)
			await shot("rod-"+rod)
	quit()

# A line out from the beach, in each view: the ring empty, filling and full, and every arrow.
func fight(wanted: Array):
	const Fish = preload("res://making/fishing_fish.gd")
	var size: Vector2 = root.get_visible_rect().size
	var w = scene.making.works.west_water
	for row in [[12.0,18,1],[12.0,11,0],[23.0,22,2]]:
		scene.clock.hour = row[0]
		scene.zoom = row[1]
		scene.set_view(row[2])
		scene.arrive(Vector2(1315,3944))
		await wait(40)
		scene.interact()
		await wait(60)
		var line = w.lines.values()[0]
		line.to = Vector2(1307,3944)
		w.splash(line)
		line.fish = w.shoal.filter(func(f): return f.kind=="mackerel")[0]
		line.fish.arrive(line.to,line.to)
		line.fish.state = Fish.TAKING
		line.wait = 0
		line.left = 0
		var name_ := "%d-view%d" % [int(row[0]),row[2]]
		root.warp_mouse(size*Vector2(.3,.4))
		await wait(40)
		if wanted.is_empty() or "ring" in wanted:
			await shot("ring-%s-empty" % name_)
		root.warp_mouse(size*.5+Vector2(6,-4))
		await wait(38)
		if wanted.is_empty() or "ring" in wanted:
			await shot("ring-%s-filling" % name_)
		await wait(30)
		# It took, and then each way it can pull.
		for pull in range(1,9):
			line.pull = pull
			line.time = 9.0
			line.done = mini(pull-1,line.needs)
			await wait(40)
			if wanted.is_empty() or "arrows" in wanted:
				await shot("arrow-%s-%d" % [name_,pull])
		scene.work("leave")
		await wait(30)
