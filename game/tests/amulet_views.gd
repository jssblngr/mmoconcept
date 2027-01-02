# The moonstone amulet (amulet.gd) in the satchel, working and as a keepsake, and the ledger
# while it works. Needs a display. Not a pass/fail suite.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 1280x720x24" godot --path game \
#   --rendering-driver opengl3 --audio-driver Dummy -s tests/amulet_views.gd -- out=/tmp/amulet
extends SceneTree

const T = preload("res://training.gd")
const Amulet = preload("res://amulet.gd")
var scene
var out := "user://"

func _initialize():
	run.call_deferred()

func shot(page: String,label: String):
	var panel = scene.windows.skills if page=="ledger" else scene.panel
	scene.panel.close()
	panel.open(page)
	panel.selected = Amulet.ITEM
	panel.worn = scene.book.worn.Neck==Amulet.ITEM
	panel.leaning = false
	panel.queue_redraw()
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+"/"+label+".png")
	print("Saved ",label)

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.set_physics_process(false)
	scene.hint.hide()
	# Only the windows: the world behind them takes most of the time.
	root.disable_3d = true
	var b = scene.book
	b.profession = "Fighter"
	b.bag.merge({"marrows_claw":1,"grain":7})
	b.early = 25
	Amulet.give(b)
	await shot("satchel","worn")
	scene.panel.part = "Neck"
	await shot("character","character")
	b.change(Amulet.ITEM,true)
	await shot("satchel","off")
	b.early = 1
	await shot("satchel","keepsake")
	for skill in ["Poise","Force","Endurance"]:
		b.collect(T.teacher("Fighter",skill),skill)
	b.manage("Force","train")
	b.absorb(100000)
	b.early = 25
	b.change(Amulet.ITEM,false)
	await shot("ledger","spent")
	b.absorb(3)
	await shot("ledger","going_on")
	quit()
