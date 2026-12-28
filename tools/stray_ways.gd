extends SceneTree
# SPOILERS. Finds the ways that the lost lights show (game/data/strays.json, game/strays.gd):
# on foot, over trodden ground where there is any, clear of walls, and wide of whatever
# bites. Prints them for the file. Run it again after the land or the dens have changed:
#   cd game && XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s ../tools/stray_ways.gd -- [fort broken hive]
# From where to near which water. The last step is the nearest shore to that.
const WAYS := {
	"fort":[Vector2(5585,4197),Vector2(4850,3935)],
	"broken":[Vector2(3834,6692),Vector2(4660,6150)],
	"hive":[Vector2(1757,4940),Vector2(1440,5998)],
}
const BITES := {"wolf":46.0,"hound":42.0,"grafted":50.0,"bear":45.0,"moose":22.0,"mossback":75.0,"gulon":30.0,"lynx":30.0,"boar":24.0,"bristleback":26.0,"redjaw":16.0,"beetle":18.0,"stoat":18.0,"strider":18.0}
const ROOM := {"hive":330.0,"broken":220.0}
const WATER := 4

func _initialize():
	run.call_deferred()

func run():
	var m = load("res://motion.gd").new()
	m.index_map()
	for id in OS.get_cmdline_user_args() if OS.get_cmdline_user_args() else WAYS.keys():
		var began := Time.get_ticks_msec()
		var ends: Array = WAYS[id]
		var box := Rect2(ends[0],Vector2.ZERO).expand(ends[1]).grow(ROOM.get(id,130.0))
		var from := Vector2i(box.position.floor())
		var size := Vector2i(box.size.ceil())
		var key0: Vector2i = m.map.key_at(box.position)
		var key1: Vector2i = m.map.key_at(box.end)
		for x in range(key0.x,key1.x+1):
			for y in range(key0.y,key1.y+1):
				if m.map.has_chunk(Vector2i(x,y)):
					m.index_chunk(Vector2i(x,y))
		var open := PackedByteArray()
		open.resize(size.x*size.y)
		var grid := AStarGrid2D.new()
		grid.region = Rect2i(from,size)
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()
		var kinds := PackedByteArray()
		kinds.resize(size.x*size.y)
		for y in size.y:
			for x in size.x:
				var p := Vector2(from+Vector2i(x,y))
				var ok: bool = m.clear_spot(p)
				open[y*size.x+x] = int(ok)
				kinds[y*size.x+x] = m.map.kind_at(p)
				if not ok:
					grid.set_point_solid(from+Vector2i(x,y))
		for y in range(1,size.y-1):
			for x in range(1,size.x-1):
				var i := y*size.x+x
				if not open[i]:
					continue
				var tight: bool = not (open[i-1] and open[i+1] and open[i-size.x] and open[i+size.x])
				grid.set_point_weight_scale(from+Vector2i(x,y),(1.0 if kinds[i] in [1,2,6] else 1.25)*(2.5 if tight else 1.0))
		for d in m.map.dens:
			var far: float = BITES.get(d.creature,0.0)
			if far<=0 or not box.grow(far).has_point(d.at):
				continue
			for y in range(-int(far),int(far)+1):
				for x in range(-int(far),int(far)+1):
					var c := Vector2i(d.at)+Vector2i(x,y)
					if Vector2(x,y).length()<far and grid.is_in_boundsv(c):
						grid.set_point_weight_scale(c,grid.get_point_weight_scale(c)+8.0*(1.0-Vector2(x,y).length()/far))
		var start := nearest(grid,Vector2i(ends[0]))
		# Everywhere one can walk to from there, and of that the shore nearest to where it is meant to go.
		var reached := PackedByteArray()
		reached.resize(size.x*size.y)
		var edge := PackedInt32Array([(start.y-from.y)*size.x+start.x-from.x])
		reached[edge[0]] = 1
		var extent := Rect2i(start,Vector2i.ONE)
		var best := start
		var away := INF
		while edge:
			var next := PackedInt32Array()
			for i in edge:
				var x := i%size.x
				var y := i/size.x
				if x<4 or y<4 or x>=size.x-4 or y>=size.y-4:
					continue
				var c := from+Vector2i(x,y)
				extent = extent.expand(c)
				var d := Vector2(c).distance_to(ends[1])
				if d<away and [i-3,i+3,i-3*size.x,i+3*size.x].any(func(j): return kinds[j]==WATER):
					away = d
					best = c
				for j in [i-1,i+1,i-size.x,i+size.x]:
					if open[j] and not reached[j]:
						reached[j] = 1
						next.append(j)
			edge = next
		print("%s: from %s on foot as far as %s" % [id,start,extent])
		var cells := grid.get_id_path(start,best)
		var way := [Vector2(cells[0])]
		var i := 0
		while i<cells.size()-1:
			var j := mini(cells.size()-1,i+24)
			while j>i+1 and not straight(grid,cells[i],cells[j]):
				j -= 1
			way.append(Vector2(cells[j]))
			i = j
		var long := 0.0
		for k in range(1,way.size()):
			long += way[k].distance_to(way[k-1])
		print("%s: %d m, %d points, from %s to %s (%d m from where it was meant), %d ms" % [id,long,way.size(),way[0],way[-1],away,Time.get_ticks_msec()-began])
		print(JSON.stringify(way.map(func(p): return [int(p.x),int(p.y)])))
	quit()

func nearest(grid: AStarGrid2D,c: Vector2i) -> Vector2i:
	for r in 12:
		for y in range(-r,r+1):
			for x in range(-r,r+1):
				if grid.is_in_boundsv(c+Vector2i(x,y)) and not grid.is_point_solid(c+Vector2i(x,y)):
					return c+Vector2i(x,y)
	return c

# Clear all the way, with a step to spare on both sides, and never through worse
# ground than the way itself.
func straight(grid: AStarGrid2D,a: Vector2i,b: Vector2i) -> bool:
	var from := Vector2(a)
	var to := Vector2(b)
	var n := ceili(from.distance_to(to)*2)
	var side := (to-from).normalized().orthogonal()*.7
	for i in n+1:
		var p := from.lerp(to,float(i)/n)
		for q in [p,p+side,p-side]:
			if grid.is_point_solid(Vector2i(q.round())):
				return false
	return true
