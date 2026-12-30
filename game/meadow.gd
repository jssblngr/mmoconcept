extends Node3D

# What grows on open ground around the traveller: turf and flowers in the
# meadows, ferns and saplings in broadleaf woods, moss and mushrooms under
# spruce, sedge and cattails in the marsh, heather on the heath, marram by the
# sea. Client only and only for show: nothing here blocks, hides loot or is
# known to the server. The same ground always grows the same plants.
#
# Plants are laid a cell at a time in the background, a few milliseconds a
# frame, and drawn as one batch per cell. Each plant is a tuft of up to three
# painted cards (art/flora/undergrowth.png, tools/flora/paint_undergrowth.py).
# Which region a place belongs to comes from world/biome.png, as in the
# ground's own shader.

const Ground = preload("res://world/ground.gd")
const Harvest = preload("res://world/harvest.gd")
const Deep = preload("res://deep.gd")
const Fallow = preload("res://fallow.gd")
const CELL := 16.0           # a twelfth of a tile, so a cell lies in one tile
const REACH := 60.0
const PER_CELL := 900        # places tried in each cell
const WORN := 9.0            # m round a den where creatures have trodden it down
const LOW := 16              # what plants lie down round, at once
const LOW_WIDE := 1.7        # m
const BUDGET := 2200         # microseconds a frame spent laying plants
const RUSH := 9000           # while the ground right here is still bare
const POSTS := 9             # heights along a cell, one every 2 m
# Each plant: column and row on the sheet, lowest and highest (m), width to
# height, how far its three cards spread (m, 0 for a single card), and how
# often it comes up beside its neighbours in the list.
const TURF := [[0,0,.34,.58,1.15,.34,6.0],[1,0,.28,.48,1.35,.38,6.0],[3,0,.16,.26,1.6,.26,.8]]
const FLOWERS := [[4,0,.46,.66,1.0,.30,1.0],[5,0,.52,.78,1.0,.26,1.0],[6,0,.42,.62,1.0,.30,1.0],[7,0,.50,.74,1.0,.28,1.0],[0,1,.44,.64,1.0,.28,1.0],[2,1,.36,.52,1.0,.30,1.0],[1,1,.46,.64,1.0,.24,1.0]]
const HAY := [[2,0,.60,.88,.95,.30,1.0]]
const BROADLEAF := [[3,1,.50,.92,1.35,.0,3.4],[4,1,.46,.86,1.35,.0,3.0],[5,1,.55,1.15,1.0,.0,1.7],[6,1,.24,.42,1.45,.22,2.4],[1,0,.22,.40,1.4,.36,4.6],[7,1,.20,.34,1.1,.0,.35],[4,0,.36,.50,1.0,.24,.5]]
const SPRUCE := [[0,2,.30,.52,2.0,.0,4.4],[1,2,.34,.50,1.7,.0,1.8],[3,1,.40,.74,1.35,.0,1.5],[2,2,.55,1.30,.82,.0,.55],[3,2,.18,.30,1.1,.0,.30],[7,1,.18,.32,1.1,.0,.40],[2,3,.30,.50,1.25,.22,1.3],[5,3,.22,.38,1.3,.30,1.0]]
const MARSH := [[4,2,.60,1.02,1.0,.38,5.4],[5,2,.44,.78,1.2,.42,4.2],[7,2,.52,.80,1.0,.30,.9],[6,0,.40,.58,1.0,.26,.35],[0,2,.26,.40,2.0,.0,.8]]
const REEDS := [[6,2,1.10,1.60,.80,.30,1.0],[4,2,.80,1.15,.9,.34,.7]]
const HEATH := [[0,3,.34,.58,1.35,.30,3.8],[1,3,.30,.50,1.35,.30,1.6],[2,3,.26,.44,1.3,.26,1.2],[5,3,.32,.54,1.2,.34,2.8],[7,3,.24,.36,1.6,.0,.5],[6,3,.48,.80,.95,.0,.18]]
const DUNE := [[3,3,.60,.98,1.0,.34,3.0],[4,3,.44,.74,1.15,.36,2.4]]
const LANE := [[1,0,.16,.30,1.5,.26,3.0],[3,0,.12,.20,1.6,.18,1.0],[7,3,.20,.32,1.6,.0,.6]]
# In the deep Blackspruce (deep.gd): cones among the needles, and dark cushions of moss.
const HUSHED := [[1,2,.30,.46,1.9,.22,1.6],[0,2,.24,.40,2.0,.0,.9]]
const STONY := [[7,3,.26,.42,1.6,.0,1.0]]

var coast
var cells := {}              # Vector2i -> MultiMeshInstance3D
var waiting: Array[Vector2i] = []
var job := {}
var look := ShaderMaterial.new()
var card := tuft()
var drift := FastNoiseLite.new()
var patchy := FastNoiseLite.new()
var biome: Image             # which region each 8 m belongs to
var trees: ShaderMaterial    # thins whatever stands before the traveller
var near_by := []            # creatures close enough to clear plants for
var ponds: Array[Vector3] = []   # small water laid on the grass: east, north, radius (lagoon_view.gd)
var _look_again := 0
var rooms := []              # building footprints: [inverse transform, half size]
var idle := DisplayServer.get_name()=="headless"    # nothing to see; tests wake it
var _here := Vector2i(1<<20,0)
# How much of it is laid (display.gd). Always the first plants of each cell, so
# fewer of the same ones in the same places. Laid afresh when it changes.
var share := 1.0:
	set(value):
		if is_equal_approx(share,value):
			return
		share = value
		for node in cells.values():
			if node:
				node.queue_free()
		cells.clear()
		waiting.clear()
		job = {}
		_here = Vector2i(1<<20,0)
var _odds := {}

func build(owner_coast):
	coast = owner_coast
	look.shader = preload("res://art/meadow.gdshader")
	look.set_shader_parameter("atlas",preload("res://art/flora/undergrowth.png"))
	look.set_shader_parameter("reach",REACH-3.0)
	for list in [HUSHED,TURF,FLOWERS,HAY,BROADLEAF,SPRUCE,MARSH,REEDS,HEATH,DUNE,LANE,STONY]:
		var total := 0.0
		for plant in list:
			total += plant[6]
		_odds[list] = total
	drift.seed = 41
	drift.frequency = .035
	patchy.seed = 97
	patchy.frequency = .11
	coast.stream.coverage_changed.connect(gather)
	gather()

# Three cards, each standing on its lower edge. UV2 tells them apart.
static var _tuft: ArrayMesh
static func tuft() -> ArrayMesh:
	if _tuft:
		return _tuft
	_tuft = ArrayMesh.new()
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var which := PackedVector2Array()
	var index := PackedInt32Array()
	for k in 3:
		for corner: Vector2 in [Vector2(-.5,0),Vector2(.5,0),Vector2(.5,1),Vector2(-.5,1)]:
			points.append(Vector3(corner.x,corner.y,0))
			uvs.append(Vector2(corner.x+.5,1.0-corner.y))
			which.append(Vector2(k,0))
		for i in [0,1,2,0,2,3]:
			index.append(k*4+i)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = which
	arrays[Mesh.ARRAY_INDEX] = index
	_tuft.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return _tuft

# What only a seen meadow needs, read when it first grows.
func wake():
	biome = Ground.biome_map().get_image()
	if biome.is_compressed():
		biome.decompress()
	trees = load("res://art/flora/trees.tres")

# Where floors are laid, so nothing grows through them.
func gather():
	rooms.clear()
	for tile in coast.stream.shown.values():
		if not tile.is_queued_for_deletion():
			floors(tile)

func floors(node: Node):
	for child in node.get_children():
		var path: String = child.scene_file_path
		if "/buildings/" in path or "/tent_" in path or "/fountain" in path or "/market_stall" in path:
			var box := AABB()
			for m in child.find_children("*","MeshInstance3D",true,false):
				if not String(m.name).begins_with("_") and m.mesh:
					box = box.merge(child.global_transform.affine_inverse()*m.global_transform*m.mesh.get_aabb())
			rooms.append([child.global_transform.affine_inverse(),box.grow(-.35)])
		elif path=="" and not child is GeometryInstance3D:
			floors(child)

func indoors(p: Vector3) -> bool:
	for room in rooms:
		var q: Vector3 = room[0]*p
		var box: AABB = room[1]
		if q.x>box.position.x and q.x<box.end.x and q.z>box.position.z and q.z<box.end.z:
			return true
	return false

func advance(point: Vector2,standing: Vector3):
	if idle:
		return
	if not biome:
		wake()
	look.set_shader_parameter("walker",standing)
	trees.set_shader_parameter("walker",standing)
	if Harvest.look:
		Harvest.look.set_shader_parameter("walker",standing)
	lie_low(point)
	var here := Vector2i((point/CELL).floor())
	if here!=_here:
		_here = here
		plan(point)
	var budget := RUSH if not cells.has(here) else BUDGET
	var start := Time.get_ticks_usec()
	while Time.get_ticks_usec()-start<budget:
		if job.is_empty():
			var next := ready_cell()
			if next<0:
				return
			begin(waiting.pop_at(next))
		if lay(40):
			finish()

# Nothing worth seeing may hide in the grass: it lies down round creatures,
# dropped goods and what somebody is missing (needs_view.gd), nearest first. Not round
# anybody who isn't drawn: up a tree (shun.gd), or not to be seen from here.
func lie_low(point: Vector2):
	_look_again -= 1
	if _look_again<=0:
		_look_again = 15
		near_by = coast.fight.roster.list.filter(func(c): return not c.unseen and not c.hidden and c.point.distance_squared_to(point)<900.0 and (c.health>0 or c.dead_time<4.0))
		near_by.sort_custom(func(a,b): return a.point.distance_squared_to(point)<b.point.distance_squared_to(point))
	var spots := PackedVector4Array()
	for b in coast.bundles:
		if spots.size()<LOW/2:
			spots.append(Vector4(b.point.x,-b.point.y,LOW_WIDE*.7,0))
	for lost in coast.needs_view.things.values() if coast.needs_view else []:
		if spots.size()<LOW-4 and Vector2(lost.position.x,-lost.position.z).distance_squared_to(point)<900.0:
			spots.append(Vector4(lost.position.x,lost.position.z,LOW_WIDE*.7,0))
	for c in near_by:
		if spots.size()<LOW and not c.unseen and not c.hidden:
			spots.append(Vector4(c.point.x,-c.point.y,LOW_WIDE,0))
	spots.resize(LOW)
	look.set_shader_parameter("low",spots)
	if Harvest.look:
		Harvest.look.set_shader_parameter("low",spots)

# The nearest waiting cell whose tiles are placed: before that there is no
# telling where its houses stand.
func ready_cell() -> int:
	for i in waiting.size():
		var placed := true
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
			var key: Vector2i = coast.motion.map.key_at((Vector2(waiting[i])+corner)*CELL)
			if coast.motion.map.tile_keys.has(key) and not coast.stream.shown.has(key):
				placed = false
		if placed:
			return i
	return -1

# Cells wanted now, nearest first; the rest are let go.
func plan(point: Vector2):
	waiting.clear()
	var span := ceili(REACH/CELL)
	for y in range(-span,span+1):
		for x in range(-span,span+1):
			var cell := _here+Vector2i(x,y)
			if away(point,cell)<REACH and not cells.has(cell) and job.get("cell")!=cell:
				waiting.append(cell)
	waiting.sort_custom(func(a,b): return away(point,a)<away(point,b))
	for cell in cells.keys():
		if away(point,cell)>REACH+CELL:
			if cells[cell]:
				cells[cell].queue_free()
			cells.erase(cell)

static func away(point: Vector2,cell: Vector2i) -> float:
	var area := Rect2(Vector2(cell)*CELL,Vector2.ONE*CELL)
	return point.distance_to(point.clamp(area.position,area.end))

func begin(cell: Vector2i):
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cell)
	var centre := (Vector2(cell)+Vector2.ONE*.5)*CELL
	var worn: Array = coast.motion.map.dens.map(func(d): return d.at).filter(func(at): return at.distance_to(centre)<CELL+WORN)
	var key: Vector2i = coast.motion.map.key_at(centre)
	var tile = coast.motion.map.ensure_chunk(key)
	# Heights every 2 m; between them the ground is as good as flat.
	var heights := PackedFloat32Array()
	if tile:
		for y in POSTS:
			for x in POSTS:
				heights.append(coast.land.ground((cell.x*CELL)+x*2.0,(cell.y*CELL)+y*2.0))
	job = {"cell":cell,"rng":rng,"tried":0 if tile else PER_CELL,"plants":PackedFloat32Array(),"worn":worn,"heights":heights,
		"kinds":tile.kinds if tile else PackedByteArray(),"corner":coast.motion.map.origin(key),"shut":shut(cell,tile) if tile else PackedByteArray(),"wild":false,"tidal":false}
	# Most cells are plain meadow or well inland, and need not ask each time.
	for y in 5:
		for x in 5:
			var p := Vector2(cell)*CELL+Vector2(x,y)*4.0
			if x%2==0 and y%2==0 and region_at(p)!=Color(0,0,0,0):
				job.wild = true
			if not job.tidal and coast.sea and coast.sea.floods(p):
				job.tidal = true

# Where something solid stands in a cell, half a metre to a byte, so that
# laying a plant takes one look instead of a search.
const SHUT := 32
func shut(cell: Vector2i,tile) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(SHUT*SHUT)
	var motion = coast.motion
	var corner := Vector2(cell)*CELL
	motion.ensure_at(corner+Vector2.ONE)
	var seen := {}
	var span := 4.0
	for y in range(0,int(CELL/span)+1):
		for x in range(0,int(CELL/span)+1):
			var p := corner+Vector2(x,y)*span
			for o: Vector3 in motion.near(p):
				seen[o] = Rect2(o.x-o.z,o.y-o.z,o.z*2,o.z*2)
			for s: AABB in motion.lines.get(motion.cell_at(p),[]):
				var a := Vector2(s.position.x,s.position.y)
				seen[s] = Rect2(a,Vector2.ZERO).expand(Vector2(s.size.x,s.size.y)).grow(s.position.z)
	for wall: Rect2 in motion.walls:
		if wall.intersects(Rect2(corner,Vector2.ONE*CELL)):
			seen[wall] = wall
	for o in ponds:
		seen[o] = Rect2(o.x-o.z,o.y-o.z,o.z*2,o.z*2)
	for plan in tile.buildings:
		if plan.bounds.intersects(Rect2(corner,Vector2.ONE*CELL)):
			seen[plan] = plan.bounds
	for thing in seen:
		var area: Rect2 = seen[thing]
		var lo := ((area.position-corner)*2.0).floor()
		var hi := ((area.end-corner)*2.0).floor()
		for y in range(maxi(int(lo.y),0),mini(int(hi.y),SHUT-1)+1):
			for x in range(maxi(int(lo.x),0),mini(int(hi.x),SHUT-1)+1):
				var p := corner+Vector2(x+.5,y+.5)*.5
				var hit := true
				if thing is Vector3:
					hit = p.distance_squared_to(Vector2(thing.x,thing.y))<thing.z*thing.z
				elif thing is AABB:
					hit = p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2(thing.position.x,thing.position.y),Vector2(thing.size.x,thing.size.y)))<thing.position.z
				elif not thing is Rect2:
					hit = not thing.clear(p,0)
				if hit:
					out[y*SHUT+x] = 1
	return out

func region_at(p: Vector2) -> Color:
	return biome.get_pixel(clampi(int(p.x/8.0),0,biome.get_width()-1),clampi(biome.get_height()-1-int(p.y/8.0),0,biome.get_height()-1))

# The region at a place, with a soft edge: near a border some plants belong
# to one side and some to the other.
func region(p: Vector2,rng: RandomNumberGenerator) -> Color:
	return region_at(p+Vector2(rng.randf_range(-7,7),rng.randf_range(-7,7)))

func pick(list: Array,roll: float) -> Array:
	var left: float = roll*_odds[list]
	for plant in list:
		left -= plant[6]
		if left<=0:
			return plant
	return list[0]

# Try the next few places. True when the cell is done.
func lay(count: int) -> bool:
	var rng: RandomNumberGenerator = job.rng
	var corner := Vector2(job.cell)*CELL
	var kinds: PackedByteArray = job.kinds
	var heights: PackedFloat32Array = job.heights
	var inset: Vector2 = corner-job.corner
	var wide := Ground.PIXELS
	var taken: PackedByteArray = job.shut
	var wild: bool = job.wild
	var tidal: bool = job.tidal
	var middle: Vector2 = corner+Vector2.ONE*CELL*.5
	var hushed := Deep.depth(middle)>0.0
	var pale := Deep.pale(middle)
	for i in count:
		if job.tried>=PER_CELL*share:
			return true
		job.tried += 1
		var spot := Vector2(rng.randf(),rng.randf())*CELL
		var p := corner+spot
		var dice := rng.randf()
		var roll := rng.randf()
		var size := rng.randf()
		var tone := rng.randf()
		var col := int(inset.x+spot.x)
		var row := wide-1-int(inset.y+spot.y)
		var kind: int = kinds[row*wide+col]
		if kind!=Ground.GRASS and kind!=Ground.SAND and kind!=Ground.CLIFF and kind!=Ground.EARTH:
			continue
		# Nothing grows in the dark under the field.
		if kind==Ground.EARTH and Fallow.inside(p):
			continue
		# Nothing roots where the tide comes in.
		if tidal and kind!=Ground.CLIFF and coast.sea.floods(p):
			continue
		if taken[int(spot.y*2.0)*SHUT+int(spot.x*2.0)] and kind!=Ground.CLIFF:
			continue
		var trodden := 0.0
		for at: Vector2 in job.worn:
			trodden = maxf(trodden,1.0-smoothstep(WORN*.55,WORN,at.distance_to(p)))
		if dice<trodden*.8:
			continue
		var broad := drift.get_noise_2dv(p)
		var close := patchy.get_noise_2dv(p)
		var plant: Array
		var grown := 1.0
		var light := lerpf(.84,1.10,tone)
		var tint := Color(light,light,light)
		var hush := gone_at(p) if hushed else 0.0
		if hush>0 and tone<hush:
			if kind==Ground.EARTH or dice>.13*(1.25-pale)+close*.12:
				continue
			plant = pick(HUSHED,roll)
			tint = Color(light*.92,light*.90,light*.84)
		elif kind==Ground.GRASS:
			var b := region(p,rng) if wild else Color(0,0,0,0)
			var side := rng.randf()
			# A sown strip keeps only a few weeds and poppies, and one that nobody has sown
			# for years stands as high as it likes.
			var sown := Harvest.crop_at(p) if Harvest.mask else 0
			if sown>0 and sown!=Harvest.LONG and dice>.10:
				continue
			# Thicker along a path or a wall, where feet and scythes miss.
			var verge := beside(kinds,col,row)
			if side<b.r:
				if dice>.44+close*.9+(.2 if verge else 0.0):
					continue
				plant = pick(BROADLEAF,roll)
				tint = Color(light*.84,light*.80,light*.78)
			elif side<b.r+b.g:
				if dice>.30+close*.7+(.15 if verge else 0.0):
					continue
				plant = pick(SPRUCE,roll)
				tint = Color(light*.84,light*.78,light*.76)
			elif side<b.r+b.g+b.b:
				if dice>.72+close*.8:
					continue
				plant = pick(REEDS if broad>.16 and close>-.05 else MARSH,roll)
			elif side<b.r+b.g+b.b+b.a:
				if dice>.58+close*1.0:
					continue
				plant = pick(HEATH,roll)
			else:
				if sown!=Harvest.LONG and dice>clampf(.66+close*.8+(.3 if verge else 0.0),.10,1.0):
					continue
				# Flowers come in drifts of one or two kinds, hay in swathes.
				var bloom := drift.get_noise_2d(p.x*1.7+900,p.y*1.7)
				if hushed:
					# Under the one hole in the roof of needles: short grass, and yellow flowers.
					plant = FLOWERS[2] if roll<.10 else TURF[1]
					grown = .85
				elif roll<.045+maxf(0.0,bloom-.08)*.95:
					plant = FLOWERS[(int(absf(drift.get_noise_2d(p.x*.35+400,p.y*.35))*17.0)+(1 if tone>.72 else 0))%FLOWERS.size()]
				elif roll>1.0-maxf(0.0,-broad-.10)*1.1:
					plant = HAY[0]
				else:
					plant = pick(TURF,rng.randf())
					grown = 1.0+clampf(close,-.35,.45)+(.18 if verge else 0.0)
				if sown==Harvest.LONG:
					if roll>.72:
						plant = HAY[0]
					grown *= 1.45
				tint = Color(light*lerpf(.94,1.12,clampf(.5-broad,0,1)),light,light*.95)
		elif kind==Ground.SAND:
			# Dune grass where sand meets turf.
			if dice<(.42 if near(p,Ground.GRASS,2.5) else .010+maxf(0.0,close-.28)*.5):
				plant = pick(DUNE,roll)
			elif dice>.994:
				plant = STONY[0]
			else:
				continue
		elif kind==Ground.EARTH:
			# A lane frays into the grass beside it.
			if dice>(.26 if beside(kinds,col,row,Ground.GRASS,Ground.GRASS) else .006):
				continue
			plant = pick(LANE,roll)
		elif dice>.16:
			continue
		else:
			plant = pick(HEATH,roll)
		var gx := mini(int(spot.x*.5),POSTS-2)
		var gy := mini(int(spot.y*.5),POSTS-2)
		var tx := spot.x*.5-gx
		var ty := spot.y*.5-gy
		var a := gy*POSTS+gx
		var west := lerpf(heights[a],heights[a+POSTS],ty)
		var east := lerpf(heights[a+1],heights[a+POSTS+1],ty)
		var up := lerpf(west,east,tx)-.02
		var at := Vector3(p.x,up,-p.y)
		if indoors(at):
			continue
		var tall: float = lerpf(plant[2],plant[3],size)*grown
		if trodden>0:
			tall *= 1.0-.45*trodden
		# The third column of the transform carries the slope to the shader,
		# so the outer cards of a tuft stand on the ground too.
		var rise := (east-west)*.5
		var climb := (lerpf(heights[a+POSTS],heights[a+POSTS+1],tx)-lerpf(heights[a],heights[a+1],tx))*.5
		job.plants.append_array([tall*plant[4],0,rise,at.x, 0,tall,0,at.y, 0,0,-climb,at.z,
			tint.r,tint.g,tint.b,1, plant[0],plant[1],-1.0 if rng.randf()<.5 else 1.0,plant[5]])
	return false

# Whether bare or paved ground (or `low` to `high`) lies within a metre.
static func beside(kinds: PackedByteArray,col: int,row: int,low:=Ground.EARTH,high:=Ground.COBBLES) -> bool:
	var last := Ground.PIXELS-1
	var k := kinds[row*Ground.PIXELS+mini(col+1,last)]
	if k>=low and k<=high:
		return true
	k = kinds[row*Ground.PIXELS+maxi(col-1,0)]
	if k>=low and k<=high:
		return true
	k = kinds[mini(row+1,last)*Ground.PIXELS+col]
	if k>=low and k<=high:
		return true
	k = kinds[maxi(row-1,0)*Ground.PIXELS+col]
	return k>=low and k<=high

# As the ground is painted (art/deep.gdshaderinc).
static func gone_at(p: Vector2) -> float:
	return Deep.hush(p)*smoothstep(9.0,15.0,p.distance_to(Vector2(Deep.NOON.x,Deep.NOON.y)))

func near(p: Vector2,kind: int,reach: float) -> bool:
	for i in 6:
		if coast.motion.map.kind_at(p+Vector2.from_angle(i*TAU/6)*reach)==kind:
			return true
	return false

func finish():
	var plants: PackedFloat32Array = job.plants
	var cell: Vector2i = job.cell
	job = {}
	cells[cell] = null
	if plants.is_empty():
		return
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.use_colors = true
	field.use_custom_data = true
	field.mesh = card
	field.instance_count = plants.size()/20
	field.buffer = plants
	var node := MultiMeshInstance3D.new()
	node.multimesh = field
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.extra_cull_margin = 1.5
	add_child(node)
	cells[cell] = node
