# Renders of fishing gear (docs/crafting/fishing.md): Tarn's window with the ash rod
# for sale, Nib buying fish, and what they say of somebody's fishing, and both rods in the hand. Look
# at them, there is nothing here to pass. Needs xvfb.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 1280x720x24" \
#     godot --audio-driver Dummy --fixed-fps 60 --resolution 1280x720 -s tests/fishing_views.gd [-- rods | shop | nib | hooks]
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
	scene.book.visits.append(Angling.LOAN)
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
		scene.book.visits.append("ash_rod")
		scene.talk.begin("quay",scene.book,scene.context())
		await wait(10)
		await shot("tarn-again")
		scene.book.visits.erase("ash_rod")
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
		scene.book.bag = {"torch":1,"bait":37,"lure":3,"mackerel":10,"flounder":4}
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
	if wanted.is_empty() or "rods" in wanted:
		for rod in ["willow","ash"]:
			if rod=="ash":
				scene.book.visits.append("ash_rod")
				# Away from the water, so that they take it up anew.
				scene.arrive(Vector2(1330,3950))
				await wait(20)
			scene.arrive(Vector2(1303,3927))
			await wait(30)
			scene.interact()
			await wait(50)
			await shot("rod-"+rod)
	quit()
