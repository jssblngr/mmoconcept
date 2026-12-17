extends SceneTree

# The lie of the land (0.41, "Verticality").
#
# Draws game/world/relief.png, the one picture that gives the whole west
# region its hills and valleys (world/ground.gd adds it to every tile's own
# height), and moves everything standing in the tiles up or down with the
# ground under it. The tiles' own pictures and layouts are not touched.
#
#   sh tools/west.sh --relief            draw the relief and re-seat the tiles
#   sh tools/west.sh --relief --lookout  also lay the Lookout hill's trail and
#                                        tower (once: it never adds them twice)
#
# Afterwards bake: cd game && godot --headless -s world/rebake.gd
#
# It can be run again after changing the plan below: things are moved by the
# difference between the old picture and the new one. Once the picture has
# been painted by hand, do not run it again (it would paint over that).
# (Things standing in the tiles do not follow a hand-painted change yet.)
#
# The plan (all prototype tuning, docs/decisions.md):
#   The sea is 0 m. A pond lies level, as low as the lowest land around
#   it; the river runs gently downhill from north to south. The ground
#   within 12 m of any water is level with it, so shores, bridges, piers
#   and the lagoon keep their shape. From there the land climbs to its own
#   height over about 80 m.
#   Tallowquay rises gently from the quay (the square about 3 m, the East
#   Gate about 6 m), the farms roll at 8 to 12 m, the Reedsward is a low wet
#   plain by the river, the Highsward a dry plateau some 10 m above it, the
#   Wend runs in a valley, Gloamholt climbs toward the east, and the land
#   rises to the cliffs that close the north, south and east.
#   The Lookout is a hill on the Highsward with a trail round it and a
#   tower with a stair on top. The green the test suites borrow, south of
#   it, is kept level.

const Ground = preload("res://world/ground.gd")
const TileScript = preload("res://world/tile.gd")
const N := 19
const M := 1216                 # the region in 1 m cells
const SIZE := 1216.0
const R := 304                  # relief pixels each way
const TILES := "res://world/tiles/"
const FLAT := 12.0              # level ground beside water
const JOIN := 30                # water this near (a ford, stepping stones, a pond by the river) is one body
const BLEND := 95.0             # where the land reaches its own height
const LOOKOUT := Vector2(800,800)
const HILL := 18.0
const HILL_TOP := 15.0
const HILL_FOOT := 80.0
const TOWER := 12.0
# The level green on the Highsward that the test suites borrow
# (tests/places.gd; the generator keeps it empty).
const GREEN := Rect2(730,650,62,88)

var water := PackedByteArray()
var sea_distance := PackedFloat32Array()
var bodies := []                # {level, x0, y0, w, h, d: PackedFloat32Array}
var old_relief := PackedFloat32Array()
var new_relief := PackedFloat32Array()

func _initialize():
	var args := OS.get_cmdline_user_args()
	var started := Time.get_ticks_msec()
	if FileAccess.file_exists(Ground.RELIEF):
		Ground.load_relief()
		old_relief = sample_all()
	read_water()
	find_bodies()
	draw()
	Ground.relief_reset()
	new_relief = sample_all()
	var moved := reseat()
	var extra := ""
	if "--lookout" in args:
		extra = " "+lookout()
	print("Relief: %d bodies of water, %d things re-seated in the tiles, %.1f s.%s Now bake: cd game && godot --headless -s world/rebake.gd" % [bodies.size(),moved,(Time.get_ticks_msec()-started)/1000.0,extra])
	quit(0)

static func smooth(a: float,b: float,x: float) -> float:
	return smoothstep(a,b,x) if a<b else 1.0-smoothstep(b,a,x)

func river_x(y: float) -> float:
	return 930.0+16.0*sin((y-608.0)/150.0)+6.0*sin(y/47.0)

# ------------------------------------------------------------ water

func read_water():
	water.resize(M*M)
	for ty in N:
		for tx in N:
			var image := TileScript.read("%s%d_%d_ground.png" % [TILES,tx,ty])
			if image==null:
				continue
			var kinds := Ground.classify(image)
			for r in 64:
				var y := ty*64+63-r
				for c in 64:
					var i := (r*2)*128+c*2
					if kinds[i]==Ground.WATER or kinds[i+1]==Ground.WATER or kinds[i+128]==Ground.WATER or kinds[i+129]==Ground.WATER:
						water[y*M+tx*64+c] = 1

# Distance in metres from the cells marked 1 in seeds, inside a window.
static func distances(seeds: PackedByteArray,w: int,h: int) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(w*h)
	for i in w*h:
		d[i] = 0.0 if seeds[i] else 1e9
	const DIAGONAL := 1.41421
	for y in h:
		for x in w:
			var i := y*w+x
			var best := d[i]
			if best==0.0:
				continue
			if x>0: best = minf(best,d[i-1]+1)
			if y>0:
				best = minf(best,d[i-w]+1)
				if x>0: best = minf(best,d[i-w-1]+DIAGONAL)
				if x<w-1: best = minf(best,d[i-w+1]+DIAGONAL)
			d[i] = best
	for y in range(h-1,-1,-1):
		for x in range(w-1,-1,-1):
			var i := y*w+x
			var best := d[i]
			if best==0.0:
				continue
			if x<w-1: best = minf(best,d[i+1]+1)
			if y<h-1:
				best = minf(best,d[i+w]+1)
				if x<w-1: best = minf(best,d[i+w+1]+DIAGONAL)
				if x>0: best = minf(best,d[i+w-1]+DIAGONAL)
			d[i] = best
	return d

func find_bodies():
	# Water a few metres apart counts as one body, so a river is not cut
	# in pieces by its ford and its stepping stones.
	var wide := PackedByteArray()
	wide.resize(M*M)
	var across := PackedByteArray()
	across.resize(M*M)
	for y in M:
		var last := -1000
		for x in M:
			if water[y*M+x]: last = x
			if x-last<=JOIN: across[y*M+x] = 1
		last = 100000
		for x in range(M-1,-1,-1):
			if water[y*M+x]: last = x
			if last-x<=JOIN: across[y*M+x] = 1
	for x in M:
		var last := -1000
		for y in M:
			if across[y*M+x]: last = y
			if y-last<=JOIN: wide[y*M+x] = 1
		last = 100000
		for y in range(M-1,-1,-1):
			if across[y*M+x]: last = y
			if last-y<=JOIN: wide[y*M+x] = 1
	var label := PackedInt32Array()
	label.resize(M*M)
	var found := []         # [x0, y0, x1, y1, touches the west edge]
	for start in M*M:
		if not wide[start] or label[start]:
			continue
		var id := found.size()+1
		var box := [M,M,0,0,false]
		var stack := PackedInt32Array([start])
		label[start] = id
		while stack.size():
			var i := stack[stack.size()-1]
			stack.resize(stack.size()-1)
			var x := i%M
			var y := i/M
			box[0] = mini(box[0],x); box[1] = mini(box[1],y); box[2] = maxi(box[2],x); box[3] = maxi(box[3],y)
			if x==0: box[4] = true
			for dy in [-1,0,1]:
				for dx in [-1,0,1]:
					var nx: int = x+dx
					var ny: int = y+dy
					if nx<0 or ny<0 or nx>=M or ny>=M:
						continue
					var j := ny*M+nx
					if wide[j] and not label[j]:
						label[j] = id
						stack.append(j)
		found.append(box)
	# The sea first: how far inland every cell is.
	var sea := PackedByteArray()
	sea.resize(M*M)
	for i in M*M:
		if label[i] and found[label[i]-1][4]:
			sea[i] = 1
	sea_distance = distances(sea,M,M)
	for id in range(1,found.size()+1):
		var box: Array = found[id-1]
		var margin := int(BLEND)+2
		var x0 := maxi(0,box[0]-margin)
		var y0 := maxi(0,box[1]-margin)
		var w := mini(M,box[2]+margin+1)-x0
		var h := mini(M,box[3]+margin+1)-y0
		var seeds := PackedByteArray()
		seeds.resize(w*h)
		for y in h:
			for x in w:
				var i := (y0+y)*M+x0+x
				if label[i]==id and water[i]:
					seeds[y*w+x] = 1
		var d := distances(seeds,w,h)
		# It lies as low as the lowest land around it, so nothing near it
		# is below it. The sea, and anything nearly as low, lies at 0.
		var level := 1e9
		if not box[4]:
			for y in range(0,h,2):
				for x in range(0,w,2):
					if d[y*w+x]<BLEND:
						level = minf(level,land(x0+x+.5,y0+y+.5))
		if box[4] or level<1.0:
			level = 0.0
		var body := {"level":snappedf(level,.01),"x0":x0,"y0":y0,"w":w,"h":h,"d":d}
		# A river (long from north to south) is not level: it runs downhill
		# southward, as low at each place as the lowest land beside it there.
		if not box[4] and box[3]-box[1]>300:
			var rows := PackedFloat32Array()
			rows.resize(h)
			var lowest := 1e9
			for y in range(h-1,-1,-1):
				for x in range(0,w,2):
					if d[y*w+x]<BLEND:
						lowest = minf(lowest,land(x0+x+.5,y0+y+.5))
				rows[y] = lowest
			# Eased over the 80 m downstream, so it never steps.
			var eased := PackedFloat32Array()
			eased.resize(h)
			for y in h:
				var total := 0.0
				for k in 80:
					total += rows[maxi(y-k,0)]
				eased[y] = total/80.0
			body["rows"] = eased
			body.level = snappedf(eased[0],.01)
			print("Relief: the river falls from %.1f m in the north to %.1f m in the south" % [eased[h-1],eased[0]])
		bodies.append(body)

# ------------------------------------------------------------ the land

func inland(x: float,y: float) -> float:
	return sea_distance[clampi(int(y),0,M-1)*M+clampi(int(x),0,M-1)]

# The height the land would have with no water near (metres above the sea).
func land(x: float,y: float) -> float:
	var ds := inland(x,y)
	var rx := river_x(y)
	# The coastal plain and the town, then the farms.
	var h := 6.0*smooth(0.0,300.0,ds)+6.0*smooth(250.0,650.0,ds)
	# Rolling ground outside the town.
	var open := smooth(420.0,520.0,x+absf(y-608.0)*.6)
	h += (1.6*sin(x/97.0+1.0)*sin(y/83.0)+.9*sin(x/41.0)*sin(y/37.0+2.0))*open
	# The east field: the Highsward a plateau, the Reedsward a low plain.
	var field := smooth(640.0,730.0,x)*(1.0-smooth(rx-60.0,rx-10.0,x))
	h += 10.0*smooth(600.0,652.0,y)*field
	h -= 4.0*(1.0-smooth(500.0,590.0,y))*field
	# (The valley of the Wend comes from the river itself: see relief.)
	# Gloamholt climbs to the east.
	h += 15.0*smooth(rx+20.0,1120.0,x)
	# The land rises to the cliffs that close it.
	var edge := minf(minf(y,SIZE-y),SIZE-x)
	h += 13.0*(1.0-smooth(20.0,150.0,edge))*smooth(60.0,200.0,ds)
	h += hill(x,y)
	# The green is level, and the ground eases onto it.
	var p := Vector2(x,y)
	var off := p.distance_to(p.clamp(GREEN.position,GREEN.end))
	if off<30.0:
		h = lerpf(22.5,h,smoothstep(0.0,30.0,off))
	return maxf(h,0.0)

static func hill(x: float,y: float) -> float:
	var r := Vector2(x,y).distance_to(LOOKOUT)
	return HILL*(1.0-smoothstep(HILL_TOP,HILL_FOOT,r))

func relief(x: float,y: float) -> float:
	var h := land(x,y)
	for body in bodies:
		var bx := int(x)-int(body.x0)
		var by := int(y)-int(body.y0)
		if bx<0 or by<0 or bx>=body.w or by>=body.h:
			continue
		var d: float = body.d[by*body.w+bx]
		if d>=BLEND:
			continue
		var level: float = body.rows[by] if body.has("rows") else body.level
		if h>level:
			h = minf(h,level+smoothstep(FLAT,BLEND,d)*(h-level))
	# Where two waters at different levels lie near each other, the ground
	# beside the higher one stays level with it and falls away gently.
	for body in bodies:
		var bx := int(x)-int(body.x0)
		var by := int(y)-int(body.y0)
		if bx<0 or by<0 or bx>=body.w or by>=body.h:
			continue
		var d: float = body.d[by*body.w+bx]
		var level: float = body.rows[by] if body.has("rows") else body.level
		h = maxf(h,level-.25*maxf(d-FLAT,0.0))
	return h

func draw():
	var bytes := PackedByteArray()
	bytes.resize(R*R*3)
	var highest := 0.0
	for row in R:
		var y := SIZE-(row+.5)*Ground.RELIEF_STEP
		for col in R:
			var h := relief((col+.5)*Ground.RELIEF_STEP,y)
			highest = maxf(highest,h)
			var v := Ground.relief_bytes(h)
			var o := (row*R+col)*3
			bytes[o] = v.x
			bytes[o+1] = v.y
			bytes[o+2] = v.z
	Image.create_from_data(R,R,false,Image.FORMAT_RGB8,bytes).save_png(Ground.RELIEF)
	if not FileAccess.file_exists(Ground.RELIEF+".import"):
		var f := FileAccess.open(Ground.RELIEF+".import",FileAccess.WRITE)
		f.store_string('[remap]\n\nimporter="keep"\n')
		f.close()
	var levels := []
	for body in bodies:
		if body.level>0:
			levels.append(body.level)
	levels.sort()
	print("Relief: highest land %.1f m; water above the sea at %s m" % [highest,str(levels)])

# ------------------------------------------------------------ what stands on it

# The relief on a 2 m grid, for looking up the old and the new alike.
func sample_all() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(609*609)
	for j in 609:
		for i in 609:
			out[j*609+i] = Ground.relief_at(i*2.0,j*2.0)
	return out

static func sampled(grid: PackedFloat32Array,x: float,y: float) -> float:
	if grid.is_empty():
		return 0.0
	var fx := clampf(x/2.0,0,607.999)
	var fy := clampf(y/2.0,0,607.999)
	var i := int(fx)
	var j := int(fy)
	var a := lerpf(grid[j*609+i],grid[j*609+i+1],fx-i)
	var b := lerpf(grid[(j+1)*609+i],grid[(j+1)*609+i+1],fx-i)
	return lerpf(a,b,fy-j)

# Every prop and marker moves by as much as the ground under it did. Only
# the height in each node's transform line changes.
func reseat() -> int:
	var moved := 0
	for ty in N:
		for tx in N:
			var path := "%s%d_%d.tscn" % [TILES,tx,ty]
			if not FileAccess.file_exists(path):
				continue
			var lines := FileAccess.get_file_as_string(path).split("\n")
			var placed := false
			var changed := false
			for k in lines.size():
				var line := lines[k]
				if line.begins_with("[node"):
					placed = line.contains('parent="Props"') or line.contains('parent="Markers"')
				elif placed and line.begins_with("transform = Transform3D("):
					var parts := line.trim_prefix("transform = Transform3D(").trim_suffix(")").split(", ")
					if parts.size()!=12:
						continue
					var x := tx*64.0+float(parts[9])
					var y := ty*64.0-float(parts[11])
					var shift := sampled(new_relief,x,y)-sampled(old_relief,x,y)
					if absf(shift)<.005:
						continue
					parts[10] = String.num(snappedf(float(parts[10])+shift,.01))
					lines[k] = "transform = Transform3D("+", ".join(parts)+")"
					changed = true
					moved += 1
			if changed:
				var f := FileAccess.open(path,FileAccess.WRITE)
				f.store_string("\n".join(lines))
				f.close()
	return moved

# ------------------------------------------------------------ the Lookout

# The trail: from the foot of the hill on its south side, east about and
# up, to the top at the north-east, where the stair begins. Painted as
# earth on grass only.
func trail() -> Array:
	var points := []
	for k in 61:
		var t := k/60.0
		var angle := deg_to_rad(-90.0+130.0*t)
		var r := lerpf(HILL_FOOT+6.0,HILL_TOP-2.0,t)
		# South of the hill the trail runs beside the green, not over it.
		if k==0:
			points.append(Vector2(LOOKOUT.x+10.0,LOOKOUT.y-r-8.0))
		points.append(LOOKOUT+Vector2.from_angle(angle)*r)
	return points

func lookout() -> String:
	var points := trail()
	# A path down to the East Road.
	points.push_front(Vector2(LOOKOUT.x+10.0,612.0))
	var touched := {}
	for ty in N:
		for tx in N:
			# (Any tile a stretch of the trail comes near, not only those
			# that hold one of its points.)
			var centre := Vector2(tx*64.0+32.0,ty*64.0+32.0)
			var near := false
			for k in points.size()-1:
				if Geometry2D.get_closest_point_to_segment(centre,points[k],points[k+1]).distance_to(centre)<48.0:
					near = true
					break
			if not near:
				continue
			var file := "%s%d_%d_ground.png" % [TILES,tx,ty]
			var image := TileScript.read(file)
			if image==null:
				continue
			image.convert(Image.FORMAT_RGB8)
			var kinds := Ground.classify(image)
			var painted := 0
			for row in 128:
				for col in 128:
					if kinds[row*128+col]!=Ground.GRASS:
						continue
					var p := Vector2(tx*64.0+(col+.5)*.5,ty*64.0+64.0-(row+.5)*.5)
					# On a tile's edge, judge by the point on the edge itself, so
					# the pixel across it is painted alike and the trail never
					# stops at an edge.
					if col==0: p.x = tx*64.0
					elif col==127: p.x = tx*64.0+64.0
					if row==0: p.y = ty*64.0+64.0
					elif row==127: p.y = ty*64.0
					for k in points.size()-1:
						if Geometry2D.get_closest_point_to_segment(p,points[k],points[k+1]).distance_to(p)<=1.5:
							image.set_pixel(col,row,Ground.PALETTE[Ground.EARTH])
							painted += 1
							break
			if painted:
				image.save_png(file)
				touched["%d_%d" % [tx,ty]] = painted
	# The tower and its stair, in the tile that holds the top of the hill.
	var key := Vector2i(int(LOOKOUT.x/64),int(LOOKOUT.y/64))
	var path := "%s%d_%d.tscn" % [TILES,key.x,key.y]
	var text := FileAccess.get_file_as_string(path)
	if text.contains('name="LookoutTower"'):
		return "The Lookout: trail on %s; the tower is already there." % str(touched.keys())
	var local := Vector2(LOOKOUT.x-key.x*64,-(LOOKOUT.y-key.y*64))    # x, z in the tile
	# The ground at the stair's foot: the relief and the tile's own picture.
	var own := 0.0
	var picture := TileScript.read("%s%d_%d_height.png" % [TILES,key.x,key.y])
	if picture:
		own = Ground.elevations(picture)[clampi(int((64.0+local.y-4.5)*2),0,127)*128+clampi(int(local.x*2+12),0,127)]
	var ground := snappedf(sampled(new_relief,LOOKOUT.x,LOOKOUT.y)+own,.01)
	const HALF := 4.5      # half the tower's width
	const WIDE := 3.0      # the stair's width
	var mid := HALF+WIDE*.5
	var flight := TOWER/3.0
	var tower_id := "90_tower"
	var stair_id := "91_stair"
	var ext := ['[ext_resource type="PackedScene" uid="uid://tw05mmkq1lpf" path="res://props/grey/tower.tscn" id="%s"]' % tower_id,
		'[ext_resource type="PackedScene" uid="uid://ciu4ph2lqapod" path="res://props/grey/stair.tscn" id="%s"]' % stair_id]
	var nodes := []
	var node := func(name: String,id: String,basis: String,at: Vector3,props: Array):
		var lines := ['[node name="%s" type="Node3D" parent="Props" unique_id=%d instance=ExtResource("%s")]' % [name,maxi(1,hash(path+name)&0x7FFFFFFF),id],
			"transform = Transform3D(%s, %s, %s, %s)" % [basis,String.num(snappedf(local.x+at.x,.01)),String.num(snappedf(ground+at.y,.01)),String.num(snappedf(local.y+at.z,.01))]]
		lines.append_array(props)
		nodes.append("\n".join(lines))
	# Turned so each flight climbs the way you walk round: down the east
	# side going south, along the south side going west, up the west side
	# going north. The hidden north side is left for the top.
	const NORTH := "1, 0, 0, 0, 1, 0, 0, 0, 1"         # climbs north
	const SOUTH := "-1, 0, 0, 0, 1, 0, 0, 0, -1"       # climbs south
	const WEST := "0, 0, 1, 0, 1, 0, -1, 0, 0"         # climbs west
	node.call("LookoutTower",tower_id,NORTH,Vector3(0,0,0),["width = 9.0","depth = 9.0","height = %s" % String.num(TOWER),"shade = 2"])
	# East flight: low end at the north-east, railed on the outside (its left, going south).
	node.call("LookoutStairEast",stair_id,SOUTH,Vector3(mid,0,0),["length = 9.0","width = 3.0","rise = %s" % String.num(flight),"rail_right = false","shade = 2"])
	node.call("LookoutLandingSouthEast",stair_id,SOUTH,Vector3(mid,flight,mid),["length = 3.0","width = 3.0","rise = 0.0","foundation = %s" % String.num(flight+.4),"rail_right = false","rail_high_end = true","shade = 2"])
	node.call("LookoutStairSouth",stair_id,WEST,Vector3(0,flight,mid),["length = 9.0","width = 3.0","rise = %s" % String.num(flight),"foundation = %s" % String.num(flight+.4),"rail_right = false","shade = 2"])
	node.call("LookoutLandingSouthWest",stair_id,WEST,Vector3(-mid,flight*2,mid),["length = 3.0","width = 3.0","rise = 0.0","foundation = %s" % String.num(flight*2+.4),"rail_right = false","rail_high_end = true","shade = 2"])
	node.call("LookoutStairWest",stair_id,NORTH,Vector3(-mid,flight*2,0),["length = 9.0","width = 3.0","rise = %s" % String.num(flight),"foundation = %s" % String.num(flight*2+.4),"rail_right = false","shade = 2"])
	# The top: a platform along the north side, level with the tower's head.
	node.call("LookoutTop",stair_id,WEST,Vector3(-3.0,TOWER,-mid),["length = 9.0","width = 3.0","rise = 0.0","foundation = %s" % String.num(TOWER+.4),"rail_left = false","rail_low_end = true","rail_high_end = true","shade = 2"])
	var at := text.find('[node name="Tile"')
	text = text.substr(0,at).strip_edges(false,true)+"\n"+"\n".join(ext)+"\n\n"+text.substr(at)
	var markers := text.find('[node name="Markers"')
	text = text.substr(0,markers)+"\n\n".join(nodes)+"\n\n"+text.substr(markers)
	var f := FileAccess.open(path,FileAccess.WRITE)
	f.store_string(text)
	f.close()
	return "The Lookout: trail on %s, tower and stair in %s." % [str(touched.keys()),path]
