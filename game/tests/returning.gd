# A player whose server goes away and comes back: closed and started again, and then
# killed and started again. The real client, which nobody touches meanwhile.
# Run by tools/returning.sh.
extends SceneTree

var net
var failures := 0

func check(ok,what: String):
	if ok:
		print("Pass ",what)
	else:
		printerr("FAIL ",what)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func seen(what: String) -> bool:
	return FileAccess.file_exists(OS.get_environment("XDG_DATA_HOME")+"/"+what)

func mark(what: String):
	FileAccess.open(OS.get_environment("XDG_DATA_HOME")+"/"+what,FileAccess.WRITE).close()

func until(test: Callable,seconds: float) -> bool:
	var end := Time.get_ticks_msec()+seconds*1000
	while Time.get_ticks_msec()<end:
		if test.call():
			return true
		await physics_frame
	return false

func run():
	change_scene_to_file("res://coast.tscn")
	await scene_changed
	net = current_scene.net
	check(await until(func(): return net.online,60),"in the world")
	var token: String = net.token
	for time in ["closed","killed"]:
		mark("in-"+time)
		check(await until(func(): return net.phase=="lost",60),"the server is "+time)
		var line: String = net.lobby.banner.text
		check(net.lobby.banner.visible and ("If it opens again soon" in line)==(time=="closed"),"the player is told: "+line)
		var asked := [false]
		var since := Time.get_ticks_msec()
		check(await until(func():
			asked[0] = asked[0] or net.phase=="gate"
			return net.online and net.phase=="world",120),"back in the world")
		check(not asked[0] and net.token==token and net.who=="Mara","by themselves, with nothing to type")
		check(not net.lobby.banner.visible,"and nothing more is said of it")
		print("  %.0f s after it went" % ((Time.get_ticks_msec()-since)/1000.0))
	# And one who doesn't care to wait.
	mark("in-done")
	check(await until(func(): return net.phase=="lost",60),"it is closed for good")
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	root.push_input(key)
	await process_frame
	check(net.phase=="gate" and net.gate.screen=="login" and net.token=="" and not net.lobby.banner.visible,"Escape goes back to signing in")
	quit(1 if failures else 0)
