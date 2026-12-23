extends RefCounted

# Takes a picture of a work in any state at play zoom, without playing up to it
# (docs/crafting/hands.md). Needs a display; xvfb-run works.
#
#   var picture = await Picture.open(self,"res://../docs/art/making/")
#   await picture.take("post_loose","post",[0,Vector2(.3,0),1.0,Vector2.RIGHT,3],
#       {"mine":[60.0],"stand":Vector2(1650,3934),"pose":["pole",.7,.5],"hour":21.0})
#   picture.close()
#
# shown and mine are what the work would have told. Options: stand (where the
# traveller is), facing, pose, mine, hour, moon, zoom (11 near to 22 far, 18
# when left out), view (0, 1 or 2, as V turns it), words (the line for E),
# hud (true to leave the log, bars and prompt in), and settle (steps before it).

const Protocol = preload("res://protocol.gd")
const Hands = preload("res://making/hands.gd")
var tree: SceneTree
var scene
var folder := "user://"
var tick := 0

static func open(tree_: SceneTree,folder_:="user://"):
	var p = new()
	p.tree = tree_
	p.folder = folder_
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder_))
	tree_.root.mode = Window.MODE_WINDOWED
	tree_.root.size = Vector2i(1280,720)
	p.scene = load("res://coast.tscn").instantiate()
	tree_.root.add_child(p.scene)
	p.scene.set_physics_process(false)
	for i in 3:
		await tree_.process_frame
	return p

func take(name: String,id: String,shown: Array,options:={}):
	var places: Array = scene.stage.places
	var place := -1
	for i in places.size():
		if places[i].id==id:
			place = i
	if place<0:
		push_error("No work called %s." % id)
		return
	var stand: Vector2 = options.get("stand",places[place].stand)
	var facing: Vector2 = options.get("facing",places[place].at-stand)
	scene.stage.clear()
	scene.motion.storey = 0
	scene.motion.point = stand
	scene.motion.velocity = Vector2.ZERO
	scene.motion.ensure_at(stand)
	scene.stream.update(stand,false)
	scene.zoom = options.get("zoom",18.0)
	scene.view_index = options.get("view",1)
	scene.clock.hour = options.get("hour",14.0)
	scene.clock.moon = options.get("moon",14.0)
	scene.age = 60
	scene.hud.visible = options.get("hud",false)
	scene.dock.visible = options.get("hud",false)
	if not facing.is_zero_approx():
		scene.fight.player.facing = facing.normalized()
	scene.vista.update(stand,10.0)
	var people := [["",options.pose]] if options.has("pose") else []
	for i in options.get("settle",50):
		tick += 1
		if tick%Hands.EVERY==0:
			var head := Protocol.work_head(tick,place,options.has("pose"),options.get("words",""),Vector2.ZERO,options.get("mine",[]))
			head.append(1)
			head.append_array(Protocol.work_block(place,places[place].at,[[0,[]]],people,shown))
			head.append(Protocol.WHOLE)
			scene.stage.receive(Protocol.decode_work(head,scene.stage.spots))
		scene.present(Vector2.ZERO,1.0/60)
		scene.action.visible = scene.action.visible and options.get("hud",false)
		scene.hint.hide()
	# Only these are drawn: a frame takes about a second without a graphics card.
	for i in 3:
		await tree.process_frame
	await RenderingServer.frame_post_draw
	var path := folder+name+".jpg"
	if tree.root.get_texture().get_image().save_jpg(path,.9)!=OK:
		push_error("Could not save "+path)
	print("%s  draws %d  primitives %d" % [path,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])

func close():
	scene.queue_free()
	await tree.process_frame
