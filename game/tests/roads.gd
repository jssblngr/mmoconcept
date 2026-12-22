extends SceneTree

# Walk every road, trail and bridge past the old frontier from end to end
# (0.48), with a traveller's own feet and collision. tests/roads.json is
# written by tools/penobay/build_world.py with the roads it paints.
#   -- name [name ...]   only those

const Motion = preload("res://motion.gd")
const Toll = preload("res://toll.gd")
var failures := 0

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	var roads: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/roads.json"))
	var only := OS.get_cmdline_user_args()
	var m := Motion.new()
	m.index_map()
	for gate in m.map.gates:
		m.passes[Toll.key(gate.gate)] = true
	# And as someone who has learned the crossing of water, for the Shallows.
	for way in m.map.ways:
		m.passes[way.name] = true
	var total := 0.0
	for name in roads:
		if only and name not in only:
			continue
		var line: Array = roads[name].map(func(p): return Vector2(p[0],p[1]))
		for back in [false,true]:
			if back:
				line.reverse()
			var seconds := walk(m,line,name+(" back" if back else ""))
			total += seconds
			if not back:
				print("%s: %.1f minutes" % [name,seconds/60])
	print("Walked %.0f minutes. Road failures %d" % [total/60,failures])
	quit(1 if failures else 0)

# Heads for each point in turn, a little to one side after bumping into
# something, as anyone would. Stuck is ten seconds without getting nearer.
func walk(m: Motion,line: Array,name: String) -> float:
	m.point = m.free_spot(line[0])
	m.velocity = Vector2.ZERO
	const DT := 1.0/30
	var seconds := 0.0
	for i in range(1,line.size()):
		var goal: Vector2 = line[i]
		var best := INF
		var waited := 0.0
		while m.point.distance_to(goal)>3.0:
			var away := m.point.distance_to(goal)
			if away<best-.2:
				best = away
				waited = 0.0
			waited += DT
			if waited>10.0:
				check(false,"%s: stuck at %s on the way to %s" % [name,m.point.snappedf(.1),goal])
				m.point = m.free_spot(goal)
				break
			var side := 0.0 if waited<.5 else sin(waited*2.4)*1.35
			m.step(m.point.direction_to(goal).rotated(side),true,DT)
			seconds += DT
	return seconds
