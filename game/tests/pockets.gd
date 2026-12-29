# Which of the dens round the Upper Lakes stand by a pocket that nobody can walk to, so that one
# of theirs could turn up in it. For tools/penobay/upper_wild.py, before the land is built with
# them: it reads upper_dens.json, not the tiles. Whatever it names goes in POCKETS there.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/pockets.gd
extends "res://tests/reach.gd"

func run():
	map = Map.shared()
	read_land()
	motion = Motion.new()
	motion.index_map()
	for key in map.tiles: motion.index_chunk(key)
	lay_out()
	first_day()
	var e := Encounter.new(motion)
	var kinds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/creatures.json")).creatures
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../tools/penobay/upper_dens.json")))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var out := []
	for r in rows:
		var at := Vector2(r[1],r[2])
		if kinds[r[3]].habit in ["flock","wary","diver","builder","romp","torchmoth"]:
			if not near(at,.5) or not motion.clear_spot(at,0): print("DEN ",r)
			continue
		if not near(at,.5) or not motion.clear_spot(at,0):
			out.append(r); print("DEN ",r)
			continue
		var kind: Dictionary = kinds[r[3]]
		var worst := 0
		for i in int(r[5]):
			var h: Vector2 = e.den_ring({"at":at,"name":r[0]},kind,i,int(r[5]))
			if not near(h,3.0): worst += 100
			if not motion.clear_spot(h,0): h = at
			for k in 60:
				var p: Vector2 = h+Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*kind.spread
				if motion.clear_spot(p,0) and not near(p,3.0): worst += 1
		if worst: out.append(r); print("POCKET ",worst," ",r)
	print("LEFT ",JSON.stringify(out.map(func(r): return [r[1],r[2]])))
	quit()
