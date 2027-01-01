# The log, lower left (0.109, tidings.gd): what shows by itself and for how long, the
# tab and what has gone before, and that it stays out of the way of everything else.
# The chat beside it is tested in chat.gd.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/tidings.gd
extends SceneTree

const Tidings = preload("res://tidings.gd")
var failures := 0
var scene
var tidings

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	tidings = scene.hud.tidings
	tidings.set_process(false)
	words()
	await alone()
	print("Tidings failures ",failures)
	quit(1 if failures else 0)

func wait(seconds: float):
	tidings._process(seconds)
	for i in 2:
		await process_frame

func shown(sheet) -> String:
	return "\n".join(sheet.rows.map(func(row): return row[0])) if sheet.visible else ""

func words():
	for line in ["One two three","word ".repeat(60).strip_edges(),"x".repeat(200),"a\nb","Go to https://example.org/"+"deep/".repeat(40)+" now",""]:
		var rows := Tidings.wrapped(line,210)
		check(rows.all(func(row): return Tidings.broad(row)<=210),"no row is too broad: "+line.left(20))
		check("".join(rows).replace(" ","")==line.replace(" ","").replace("\n",""),"and no letter is lost: "+line.left(20))

func wheel(up: bool):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
	event.pressed = true
	event.position = tidings.past.get_global_rect().get_center()
	event.global_position = event.position
	root.push_input(event,true)

func alone():
	await wait(20)
	tidings.quiet()
	check(not tidings.fresh.visible and not tidings.past.visible,"nothing to begin with")
	check(not tidings.buttons.chat.visible and tidings.buttons.log.visible and not tidings.hint.visible,"alone there is only what happens")
	var f = scene.fight
	f.log_event("You are out of breath.")
	await wait(.1)
	check(shown(tidings.fresh)=="You are out of breath." and f.unread==0,"what happens shows by itself (%s)" % [tidings.fresh.rows])
	f.log_event("You are out of breath.")
	await wait(3.5)
	check(tidings.fresh.rows.size()==2,"twice when it happens twice")
	await wait(1)
	check(tidings.fresh.rows.size()==1,"and each goes in its own time")
	await wait(4)
	check(not tidings.fresh.visible,"until none is left")
	for i in 7:
		f.log_event("Line %d" % i)
		await wait(.01)
	check(shown(tidings.fresh)=="Line 4\nLine 5\nLine 6","three at once")
	# Everything is above the edge of the screen and left of the bar.
	var at: Rect2 = tidings.fresh.get_global_rect()
	var bottom: float = root.get_visible_rect().end.y
	check(absf(tidings.tabs.get_global_rect().end.y-bottom+20)<1 and at.end.y<=tidings.tabs.get_global_rect().position.y,"at the lower left")
	check(at.end.x<scene.bar.global_position.x and at.position.y>240,"clear of the bar and of the gauges (%s)" % at)
	# The hint in the middle doesn't run across it.
	scene.age = 1.0
	for i in 2:
		scene.present(Vector2.ZERO,.01)
		await process_frame
	check(not scene.hint.visible or not scene.hint.get_global_rect().intersects(at),"no hint runs across it (%s)" % scene.hint.get_global_rect())
	tidings.quiet()
	for i in 2:
		scene.present(Vector2.ZERO,.01)
		await process_frame
	check(scene.hint.visible,"and it is back after")
	for i in 3:
		tidings.told[-3+i].until = tidings.now+9
	tidings.redraw()
	# What has gone before.
	tidings.buttons.log.pressed.emit()
	await wait(.01)
	check(shown(tidings.past)=="You are out of breath.\nYou are out of breath.\nLine 0\nLine 1\nLine 2\nLine 3\nLine 4\nLine 5\nLine 6" and not tidings.fresh.visible,"the tab opens what has gone before")
	for i in 40:
		f.log_event("Later %d" % i)
		await wait(.01)
	check(tidings.past.rows.size()==Tidings.OPEN and tidings.past.rows[-1][0]=="Later 39" and not tidings.fresh.visible,"the newest at the bottom")
	check(tidings.past.get_global_rect().position.y>240,"still clear of the gauges")
	wheel(true)
	await wait(.01)
	check(tidings.past.rows[-1][0]=="Later 36","the wheel turns it back (%s)" % [tidings.past.rows[-1]])
	var zoom: float = scene.zoom
	wheel(true)
	check(scene.zoom==zoom,"and leaves the camera alone")
	await wait(.01)
	f.log_event("And another")
	await wait(.01)
	check(tidings.past.rows[-1][0]=="Later 33","whoever reads isn't pushed along (%s)" % [tidings.past.rows[-1]])
	for i in 60:
		wheel(true)
	check(tidings.past.rows[0][0]=="You are out of breath.","back to the first")
	for i in 60:
		wheel(false)
	check(tidings.past.rows[-1][0]=="And another","and on to the last")
	# A click on it is a click on the world.
	scene.stop()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = tidings.past.get_global_rect().get_center()
	root.push_input(click,true)
	check(scene.following,"a click goes through to the world")
	click.pressed = false
	root.push_input(click,true)
	scene.stop()
	for i in 200:
		tidings.tell("log","Old %d" % i,0)
	check(tidings.said("log").size()==Tidings.KEPT and tidings.said("log")[-1]=="Old 199","and only so much is kept")
	# Two windows side by side leave it less room.
	scene.open_page("keys")
	scene.open_page("map")
	await wait(.1)
	check(scene.windows.opened.size()==2 and tidings.past.get_global_rect().end.x<scene.windows.edge() and tidings.wide>=Tidings.LEAST,"it makes room for two windows (%s, %s)" % [tidings.past.get_global_rect(),scene.windows.edge()])
	check(tidings.buttons.log.get_global_rect().end.x<scene.windows.edge(),"its tabs too")
	scene.windows.close()
	await wait(.1)
	check(tidings.wide==Tidings.WIDE,"and takes it again")
	tidings.buttons.log.pressed.emit()
	await wait(.1)
	check(not tidings.past.visible,"the tab folds it")
	# It goes with the rest of the display, and keeps up meanwhile.
	scene.survey(true)
	check(not tidings.is_visible_in_tree(),"F4 hides it")
	f.log_event("Unseen")
	await wait(.1)
	scene.survey(false)
	check(tidings.is_visible_in_tree() and "Unseen" in shown(tidings.fresh),"nothing is missed by it")
	# A new encounter speaks here too.
	scene.reset(false)
	scene.fight.log_event("From the new one")
	await wait(.1)
	check("From the new one" in shown(tidings.fresh),"a new encounter as well")
