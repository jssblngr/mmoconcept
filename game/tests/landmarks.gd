# 0.48: the list of landmarks in solo play, from the development panel. Every stop is on open ground and
# close to where it says, the list opens, goes and closes, and in shared play it only
# asks the server (tests/teleport.gd).
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/landmarks.gd
extends SceneTree

const Content = preload("res://content.gd")
class Net extends Node:
	var online := true
	var sent := []
	func send(verb: String,id:="",key:=""): sent.append([verb,id,key])
var failures := 0

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func key(scene,code: int,shift:=false):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	event.shift_pressed = shift
	scene._unhandled_input(event)

func click(list,rect: Rect2):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = rect.get_center()
	list._gui_input(event)

func run():
	var good = JSON.parse_string(FileAccess.get_file_as_string("res://data/landmarks.json"))
	check(Content.problems_in("landmarks",good).is_empty(),"the landmark file is sound")
	var bad: Dictionary = good.duplicate(true)
	bad.groups[0].stops[0] = ["Nowhere",12.0]
	check(Content.problems_in("landmarks",bad).size()==1,"a stop without a place is named")
	bad = good.duplicate(true)
	bad.groups[0].stops[0][0] = "{atlantis}"
	check(not Content.problems_in("landmarks",bad).is_empty(),"and so is a name nobody knows")

	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_physics_process(false)
	var list = scene.landmarks
	check(list and not list.visible,"the list starts closed")
	check(scene.dev.use("places") and list.visible,"the development panel opens it")
	key(scene,KEY_ESCAPE)
	check(not list.visible,"so does Escape")
	scene.dev.use("places")
	key(scene,KEY_I)
	check(not list.visible and scene.panel.visible,"the satchel takes its place")
	scene.dev.use("places")
	check(list.visible and not scene.panel.visible,"and gives it back")

	check(list.size.x<=1280 and 360+list.size.y*.5<=720-20-44-4,"it fits 1280 × 720, clear of the bar (%s)" % list.size)

	var seen := {}
	var stops := 0
	for group in list.groups:
		for stop in group.stops:
			stops += 1
			check(not seen.has(stop[0]),"%s is listed once" % stop[0])
			seen[stop[0]] = true
			check(not "{" in stop[0],"%s has its name" % stop[0])
			scene.go_see(stop[0],stop[1])
			var short: float = scene.motion.point.distance_to(stop[1])
			check(short<4.0,"%s lands where it says (%.1f m off)" % [stop[0],short])
			var clear := 0
			for i in 8:
				if scene.motion.clear_spot(scene.motion.point+Vector2.from_angle(TAU*i/8)*1.5):
					clear += 1
			check(clear>=4,"%s has room to walk off (%d of 8 ways)" % [stop[0],clear])
	check(stops>=25,"there is plenty to choose from (%d)" % stops)

	# A click on a row goes there and closes the list. The rows are laid out
	# as they are drawn, so draw them once by hand when nothing is on screen.
	scene.dev.use("places")
	if list.choices.is_empty():
		for i in list.groups.size():
			for k in list.groups[i].stops.size():
				list.choices[Rect2(20+list.COLUMN*i,list.TOP+list.ROW*k,list.COLUMN-12,list.ROW-4)] = list.groups[i].stops[k]
	var rect: Rect2 = list.choices.keys()[2]
	var target: Array = list.choices[rect]
	click(list,rect)
	check(not list.visible and scene.motion.point.distance_to(target[1])<4,"a click goes there")
	# The fallen stay where they are.
	var here: Vector2 = scene.motion.point
	scene.fight.player.health = 0
	scene.go_see("elsewhere",Vector2(1438,3934))
	check(scene.motion.point==here,"nobody travels while down")
	scene.fight.player.health = scene.fight.player.vitality
	# Shared play: a client has a net, and moves nobody by itself.
	scene.net = Net.new()
	scene.go_see("elsewhere",Vector2(1438,3934),"","3:0")
	check(scene.motion.point==here and scene.net.sent==[["goto","3:0",""]],"in shared play the server is asked, and nobody moves before it says so")
	scene.net.free()
	scene.net = null
	print("Landmark failures ",failures)
	quit(1 if failures else 0)
