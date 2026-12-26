# Which squares of a piece of country a traveller can get to on foot from one place
# in it (stones.py): godot --headless --path game -s ../tools/penobay/stones_reach.gd -- west south east north fromx fromy out.json
extends SceneTree
const STEP := 6.0

func _initialize():
	var a := OS.get_cmdline_user_args()
	var land := Rect2(float(a[0]),float(a[1]),float(a[2])-float(a[0]),float(a[3])-float(a[1]))
	var m = load("res://motion.gd").new()
	m.index_map()
	var first := Vector2i((Vector2(float(a[4]),float(a[5]))/STEP).floor())
	var seen := {first:true}
	var next := [first]
	while next:
		var at: Vector2i = next.pop_back()
		for way in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var to: Vector2i = at+way
			if seen.has(to) or not land.has_point(Vector2(to)*STEP):
				continue
			var from := Vector2(at)*STEP
			var there := Vector2(to)*STEP
			var on: int = m.map.kind_at(there)
			if on==m.map.Ground.CLIFF or on==m.map.Ground.WATER or absf(m.map.height(there)-m.map.height(from))>STEP*.9:
				continue
			# Past a single tree is always possible, past a cliff never.
			if m.map.kind_at((from+there)*.5) in [m.map.Ground.CLIFF,m.map.Ground.WATER]:
				continue
			seen[to] = true
			next.append(to)
	var file := FileAccess.open(a[6],FileAccess.WRITE)
	file.store_string(JSON.stringify(seen.keys().map(func(c): return [c.x,c.y])))
	print("%d squares" % seen.size())
	quit()
