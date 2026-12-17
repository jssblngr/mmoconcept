# A measurement, not a pass/fail suite: the server's world tick (world.gd
# step, all creatures and travellers, no network) with nobody in the world
# and with four travellers walking in circles in different parts of the
# region. Written only against what 0.38 and 0.39 share, so the same file
# runs on either. Also prints the process's resident memory.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/server_cost.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")

func _initialize():
	var motion := Motion.new()
	var w := World.new(motion)
	print("Creatures ",w.habitat.actors.size())
	print("Idle world, median/p95 us per tick: ",sample(w,[]))
	# The font, the malt yard street, the Highsward green and the Gloamholt.
	var spots := [Motion.START,Vector2(394,602),Vector2(745,700),Vector2(994,836)]
	var guests := []
	for i in spots.size():
		var who: String = ["Ash","Bryn","Cole","Dara"][i]
		w.join(who,i+2)
		var g = w.people[who]
		g.fight.motion.point = g.fight.motion.resume(spots[i])
		guests.append(g)
	print("Four travellers, median/p95 us per tick: ",sample(w,guests))
	print("Resident memory MB ",OS.get_static_memory_usage()/1048576.0," (static), process ",rss())
	quit()

func sample(w,guests: Array) -> String:
	var times := []
	for i in 3600+120:
		for n in guests.size():
			var g = guests[n]
			w.steer(g,i+1,Vector2.RIGHT.rotated(i*.01+n),true)
			g.fight.player.health = g.fight.player.vitality
		var t := Time.get_ticks_usec()
		w.step()
		if i>=120:
			times.append(Time.get_ticks_usec()-t)
	times.sort()
	return "%d / %d (%.1f%% of one core at 60 Hz)" % [times[times.size()/2],times[int(times.size()*.95)],times[times.size()/2]*60/10000.0]

func rss() -> String:
	var f := FileAccess.open("/proc/self/status",FileAccess.READ)
	if not f:
		return "unknown"
	for line in f.get_as_text().split("\n"):
		if line.begins_with("VmRSS"):
			return line.get_slice(":",1).strip_edges()
	return "unknown"
