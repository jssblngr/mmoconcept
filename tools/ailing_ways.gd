extends SceneTree
# Finds the ways that the lights from the font show (game/data/ailing.json, game/beckon.gd): from the
# font to where each farmer or hunter falls, on foot, over trodden ground where there is any, clear of
# walls and wide of whatever bites, since a Healer with very few ranks walks there alone. Writes them
# into the file. Run it again after the land, the dens or where they fall have changed:
#   cd game && XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s ../tools/ailing_ways.gd
# With "look" after -- it only says what it finds, and writes nothing.
const FILE := "res://data/ailing.json"
const BITES := {"wolf":46.0,"hound":46.0,"grafted":50.0,"bear":45.0,"moose":22.0,"mossback":75.0,"gulon":30.0,"lynx":30.0,"boar":28.0,"bristleback":44.0,"redjaw":30.0,"beetle":22.0,"stoat":38.0,"strider":22.0,"mill_rat":14.0,"rat":14.0,"newt":10.0,"crab":10.0,"fox":10.0}
const ROOM := 90.0
const STEP := 2              # metres between the points looked at
var ours := []               # those who fall

func _initialize():
	run.call_deferred()

func run():
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	var font := Vector2(source.light.about[0],source.light.about[1])
	var m = load("res://motion.gd").new()
	m.index_map()
	ours = source.people.map(func(row): return row.who)
	# The north and the south each at once.
	for side in [1,-1]:
		var ends := []
		for row in source.people:
			for fall in row.falls:
				var at := Vector2(fall.at[0],fall.at[1])
				if (at.y>font.y)==(side==1):
					ends.append([row.who,fall,at])
		if ends:
			find(m,font,ends)
	if "look" in OS.get_cmdline_user_args():
		quit()
		return
	# As the file is written: the short lists on one line each.
	var text := FileAccess.get_file_as_string(FILE)
	for row in source.people:
		for fall in row.falls:
			var mark := '"at": [%d, %d]' % fall.at
			var from := text.find(mark)
			var begin := text.find('"way": [',from)
			var end := text.find("]]",begin)
			if from<0 or begin<0 or begin-from>900:
				printerr("no room for a way at ",mark,": write \"way\": [[0, 0]] there first")
				quit(1)
				return
			text = text.substr(0,begin)+'"way": '+JSON.stringify(fall.way.map(func(p): return [int(p.x),int(p.y)])).replace(",",", ").replace("], [","], [")+text.substr(end+2)
	FileAccess.open(FILE,FileAccess.WRITE).store_string(text)
	quit()

func find(m,font: Vector2,ends: Array):
	var began := Time.get_ticks_msec()
	var box := Rect2(font,Vector2.ZERO)
	for one in ends:
		box = box.expand(one[2])
	box = box.grow(ROOM)
	var from := Vector2i((box.position/STEP).floor())
	var size := Vector2i((box.size/STEP).ceil())
	var key0: Vector2i = m.map.key_at(box.position)
	var key1: Vector2i = m.map.key_at(box.end)
	for x in range(key0.x,key1.x+1):
		for y in range(key0.y,key1.y+1):
			if m.map.has_chunk(Vector2i(x,y)):
				m.index_chunk(Vector2i(x,y))
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(from,size)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in size.y:
		for x in size.x:
			var c := from+Vector2i(x,y)
			var p := Vector2(c*STEP)
			if not m.clear_spot(p) or not m.clear_spot(p+Vector2(.8,0)) or not m.clear_spot(p-Vector2(.8,0)) or not m.clear_spot(p+Vector2(0,.8)) or not m.clear_spot(p-Vector2(0,.8)):
				grid.set_point_solid(c)
			else:
				grid.set_point_weight_scale(c,1.0 if m.map.kind_at(p) in [1,2,6] else 1.3)
	# Nor through anybody who stands there most of the day.
	var People = load("res://residents.gd")
	for id in People.PEOPLE:
		if id in ours:
			continue
		var stands: Vector2 = People.PEOPLE[id].home
		for y in range(-1,2):
			for x in range(-1,2):
				var c := Vector2i((stands/STEP).round())+Vector2i(x,y)
				if grid.is_in_boundsv(c) and Vector2(c*STEP).distance_to(stands)<1.9:
					grid.set_point_solid(c)
	for d in m.map.dens:
		var far: float = BITES.get(d.creature,0.0)/STEP
		var middle := Vector2i((d.at/STEP).round())
		for y in range(-int(far),int(far)+1):
			for x in range(-int(far),int(far)+1):
				var c := middle+Vector2i(x,y)
				if Vector2(x,y).length()<far and grid.is_in_boundsv(c):
					grid.set_point_weight_scale(c,grid.get_point_weight_scale(c)+12.0*(1.0-Vector2(x,y).length()/far))
	for one in ends:
		var start := nearest(grid,Vector2i((font/STEP).round())+Vector2i(1,1))
		var cells := grid.get_id_path(start,nearest(grid,Vector2i((one[2]/STEP).round())))
		if cells.is_empty():
			printerr("no way to ",one[0]," at ",one[2])
			one[1]["way"] = []
			continue
		var way := [Vector2(cells[0]*STEP)]
		var i := 0
		while i<cells.size()-1:
			var j := mini(cells.size()-1,i+14)
			while j>i+1 and not straight(m,Vector2(cells[i]*STEP),Vector2(cells[j]*STEP)):
				j -= 1
			way.append(Vector2(cells[j]*STEP))
			i = j
		if way.size()>1 and straight(m,way[-2],one[2]):
			way.pop_back()
		if way[-1]!=one[2]:
			way.append(one[2])
		var long := 0.0
		for k in range(1,way.size()):
			long += way[k].distance_to(way[k-1])
		var nears := []
		for d in m.map.dens:
			if BITES.has(d.creature):
				var least := INF
				for k in range(1,way.size()):
					least = minf(least,Geometry2D.get_closest_point_to_segment(d.at,way[k-1],way[k]).distance_to(d.at))
				if least<32:
					nears.append("%s %d" % [d.creature,least])
		print("%s %s: %d m, %d points, by %s" % [one[0],one[2],long,way.size(),", ".join(nears)])
		one[1]["way"] = way
	print("%d ms" % (Time.get_ticks_msec()-began))

func nearest(grid: AStarGrid2D,c: Vector2i) -> Vector2i:
	for r in 8:
		for y in range(-r,r+1):
			for x in range(-r,r+1):
				if grid.is_in_boundsv(c+Vector2i(x,y)) and not grid.is_point_solid(c+Vector2i(x,y)):
					return c+Vector2i(x,y)
	return c

# Clear all the way, with a step to spare on both sides, and past nobody too closely.
func straight(m,a: Vector2,b: Vector2) -> bool:
	var People = load("res://residents.gd")
	for id in People.near((a+b)/2,a.distance_to(b)/2+2):
		if Geometry2D.get_closest_point_to_segment(People.PEOPLE[id].home,a,b).distance_to(People.PEOPLE[id].home)<1.5 and id not in ours:
			return false
	var n := ceili(a.distance_to(b)*2)
	var side := (b-a).normalized().orthogonal()*.7
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		if not (m.clear_spot(p) and m.clear_spot(p+side) and m.clear_spot(p-side)):
			return false
	return true
