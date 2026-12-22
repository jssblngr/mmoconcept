extends Node3D

# Grass, flowers and leafy sprigs on the open ground around the traveller
# (0.43). Client only and only for show: nothing here blocks, hides loot or
# is known to the server. The same ground always grows the same plants.
#
# Plants are laid a cell at a time in the background, a few milliseconds a
# frame, and drawn as one batch per cell: a dozen or so in view. They use the painted sprays the pines around the old
# Kettlewick used (art/sprays.png).

const Ground = preload("res://world/ground.gd")
const CELL := 20.0
const REACH := 60.0
const PER_CELL := 760        # places tried in each cell
const WORN := 9.0            # m round a den where creatures have trodden it down
const LOW := 16              # what plants lie down round, at once
const LOW_WIDE := 1.7        # m
const BUDGET := 2200         # microseconds a frame spent laying plants
const RUSH := 9000           # while the ground right here is still bare
# Atlas columns and rows (art.md): blades, white, violet and gold flowers;
# then russet and bright leaves (the ivy and dark ones read as holes here).
const BLADES := Vector2i(0,0)
const FLOWERS := [Vector2i(1,0),Vector2i(2,0),Vector2i(3,0)]
const LEAVES := [Vector2i(2,1),Vector2i(0,1),Vector2i(2,1)]

var coast
var cells := {}              # Vector2i -> MultiMeshInstance3D
var waiting: Array[Vector2i] = []
var job := {}
var look := ShaderMaterial.new()
var card := ArrayMesh.new()
var drift := FastNoiseLite.new()
var patchy := FastNoiseLite.new()
var near_by := []            # creatures close enough to clear plants for
var _look_again := 0
var rooms := []              # building footprints: [inverse transform, half size]
var idle := DisplayServer.get_name()=="headless"    # nothing to see; tests wake it
var _here := Vector2i(1<<20,0)

func build(owner_coast):
	coast = owner_coast
	look.shader = preload("res://art/meadow.gdshader")
	look.set_shader_parameter("atlas",preload("res://art/sprays.png"))
	look.set_shader_parameter("reach",REACH-3.0)
	# A card standing on its lower edge.
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-.5,0,0),Vector3(.5,0,0),Vector3(.5,1,0),Vector3(-.5,1,0)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0,.94),Vector2(1,.94),Vector2(1,0),Vector2(0,0)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0,1,2,0,2,3])
	card.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	drift.seed = 41
	drift.frequency = .035
	patchy.seed = 97
	patchy.frequency = .11
	coast.stream.coverage_changed.connect(gather)
	gather()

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
	look.set_shader_parameter("walker",standing)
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

# Nothing worth seeing may hide in the grass: it lies down round creatures
# and dropped goods, nearest first.
func lie_low(point: Vector2):
	_look_again -= 1
	if _look_again<=0:
		_look_again = 15
		near_by = coast.fight.roster.list.filter(func(c): return c.point.distance_squared_to(point)<900.0 and (c.health>0 or c.dead_time<4.0))
		near_by.sort_custom(func(a,b): return a.point.distance_squared_to(point)<b.point.distance_squared_to(point))
	var spots := PackedVector4Array()
	for b in coast.bundles:
		if spots.size()<LOW/2:
			spots.append(Vector4(b.point.x,-b.point.y,LOW_WIDE*.7,0))
	for c in near_by:
		if spots.size()<LOW:
			spots.append(Vector4(c.point.x,-c.point.y,LOW_WIDE,0))
	spots.resize(LOW)
	look.set_shader_parameter("low",spots)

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
	job = {"cell":cell,"rng":rng,"tried":0,"plants":[],"worn":worn}

# Try the next few places. True when the cell is done.
func lay(count: int) -> bool:
	var rng: RandomNumberGenerator = job.rng
	var corner := Vector2(job.cell)*CELL
	for i in count:
		if job.tried>=PER_CELL:
			return true
		job.tried += 1
		var p := corner+Vector2(rng.randf(),rng.randf())*CELL
		var dice := rng.randf()
		var size := rng.randf()
		var tone := rng.randf()
		var kind: int = coast.motion.map.kind_at(p)
		if kind not in [Ground.GRASS,Ground.SAND,Ground.CLIFF]:
			continue
		# Nothing roots where the tide comes in.
		if kind!=Ground.CLIFF and coast.sea and coast.sea.floods(p):
			continue
		var trodden := 0.0
		for at: Vector2 in job.worn:
			trodden = maxf(trodden,1.0-smoothstep(WORN*.55,WORN,at.distance_to(p)))
		if dice<trodden*.8:
			continue
		var broad := drift.get_noise_2dv(p)
		var close := patchy.get_noise_2dv(p)
		var cell := BLADES
		var tall := lerpf(.40,.74,size*size)*(1.0+clampf(close,-.3,.4))
		var wide := tall*1.3
		var light := lerpf(.80,1.06,tone)
		var tint := Color(light*1.22,light*1.55,light*1.25)
		if kind==Ground.GRASS:
			# Thicker along a path or a wall, where feet and scythes miss.
			var verge := edge(p)
			if dice>clampf(.34+close*1.7+(.45 if verge else 0.0),.04,.95):
				continue
			if verge:
				tall *= 1.2
			elif dice<.055+maxf(0.0,broad-.12)*.42 and close>-.1:
				cell = FLOWERS[int(absf(drift.get_noise_2d(p.x*.4+900,p.y*.4))*9.0)%3]
				tall = lerpf(.60,.85,size)
				wide = tall*1.1
				tint = Color(light*1.3,light*1.35,light*1.4)
			elif dice<.085+maxf(0.0,-broad-.2)*.25:
				cell = LEAVES[int(tone*3)%3]
				tall = lerpf(.42,.66,size)
				wide = tall*1.3
				tint = Color(light*1.5,light*1.6,light*1.3)
		elif kind==Ground.SAND:
			# Dune grass where sand meets turf.
			if dice>(.5 if near(p,Ground.GRASS,2.5) else .012):
				continue
			tint = Color(light*1.6,light*1.6,light*1.4)
			tall *= 1.15
		elif dice>.10:
			continue
		else:
			cell = LEAVES[int(tone*3)%3]
		if not coast.motion.clear_spot(p,0):
			if kind!=Ground.CLIFF:
				continue
		var at: Vector3 = coast.land.at(p.x,p.y,-.02)
		if indoors(at):
			continue
		if trodden>0:
			tall *= 1.0-.45*trodden
		job.plants.append([Transform3D(Basis.from_scale(Vector3(wide,tall,1)),at),tint,Color(cell.x,cell.y,-1.0 if rng.randf()<.5 else 1.0)])
	return false

func edge(p: Vector2) -> bool:
	for way: Vector2 in [Vector2(.9,0),Vector2(-.9,0),Vector2(0,.9),Vector2(0,-.9)]:
		if coast.motion.map.kind_at(p+way) in [Ground.EARTH,Ground.COBBLES]:
			return true
	return false

func near(p: Vector2,kind: int,reach: float) -> bool:
	for i in 6:
		if coast.motion.map.kind_at(p+Vector2.from_angle(i*TAU/6)*reach)==kind:
			return true
	return false

func finish():
	var plants: Array = job.plants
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
	field.instance_count = plants.size()
	for i in plants.size():
		field.set_instance_transform(i,plants[i][0])
		field.set_instance_color(i,plants[i][1])
		field.set_instance_custom_data(i,plants[i][2])
	var node := MultiMeshInstance3D.new()
	node.multimesh = field
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.extra_cull_margin = 1.0
	add_child(node)
	cells[cell] = node
