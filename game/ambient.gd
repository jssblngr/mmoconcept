extends Node3D
# Small life in the air round the traveller: butterflies over the meadow by
# day, dragonflies over the marsh, leaves coming down in the broadleaf woods,
# and fireflies at dusk by the marsh and along the edges of the woods. The
# painted regions (world/biome.png) decide which. Scenery only: a server
# keeps none, nothing here is shared, and nothing can be struck or picked up.
# Two draws at most: winged things and leaves in one, lights in the other.
const Ground = preload("res://world/ground.gd")
const Deep = preload("res://deep.gd")
const REACH := 17.0
const NEAREST := 2.0
const TRIES := 3          # places looked at in a frame
enum {BUTTERFLY,DRAGONFLY,LEAF,FIREFLY}
const MOST := [18,9,26,34]
const WINGS := [Color("f4efdd"),Color("ecd95a"),Color("d97a2c"),Color("7d9fdc")]
const DARTERS := [Color("3f93a8"),Color("5c9c4a"),Color("a8483a")]
const LEAVES := [Color("a88a34"),Color("8f5a26"),Color("7f8a36"),Color("b4702c")]

class Mote:
	var kind := 0
	var home: Vector3
	var at: Vector3
	var phase := 0.0
	var age := 0.0
	var life := 1.0
	var shade: Color
	var yaw := 0.0

var motes: Array[Mote] = []
var many := [0,0,0,0]
var winged: MultiMesh
var lights: MultiMesh
var idle := DisplayServer.get_name()=="headless"
var map
var biome: Image
var chance := RandomNumberGenerator.new()

func _init():
	if idle:
		return
	map = preload("res://world/map.gd").shared()
	biome = Ground.biome_map().get_image()
	winged = flock(preload("res://art/ambient.gdshader"),MOST[BUTTERFLY]+MOST[DRAGONFLY]+MOST[LEAF])
	lights = flock(preload("res://art/firefly.gdshader"),MOST[FIREFLY])

func flock(shader: Shader,count: int) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = pair()
	batch.instance_count = count
	batch.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	# Moved every drawn frame, not every physics step.
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.multimesh = batch
	node.material_override = ShaderMaterial.new()
	node.material_override.shader = shader
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Always about the traveller, wherever that is.
	node.custom_aabb = AABB(Vector3.ONE*-20000,Vector3.ONE*40000)
	node.top_level = true
	add_child(node)
	return batch

# Two halves hinged along the middle, facing up, a metre across.
static func pair() -> ArrayMesh:
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	var up := PackedVector3Array()
	for side: float in [-1.0,1.0]:
		for c: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			at.append(Vector3(c.x*side*.5,0,c.y-.5))
			uv.append(Vector2(.5+c.x*side*.5,c.y))
			up.append(Vector3.UP)
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = at
	surface[Mesh.ARRAY_TEX_UV] = uv
	surface[Mesh.ARRAY_NORMAL] = up
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
	return mesh

func region_at(p: Vector2) -> Color:
	return biome.get_pixel(clampi(int(p.x/8.0),0,biome.get_width()-1),clampi(biome.get_height()-1-int(p.y/8.0),0,biome.get_height()-1))

# What might be in the air at a place and hour, or -1. Rare where a region
# only begins, so that the woods and the meadow run into each other.
# By the season (0.59, skies.gd): nothing flies in the cold, the leaves come down
# in autumn and all but stop once the trees are bare.
var turned := Vector2.ZERO     # weather.gd leaves()
var cold := false              # or raining
func native(p: Vector2,hour: float) -> int:
	var r := region_at(p)
	var woods := r.r+r.g
	if hour>19.2 and hour<23.6:
		if cold:
			return -1
		var edge := r.b>.25 or (woods>.12 and woods<.75)
		return FIREFLY if edge or chance.randf()<.04 else -1
	if hour<6.5 or hour>18.8:
		return -1
	if r.b>.3:
		return -1 if cold else DRAGONFLY
	if r.r>.35:
		return LEAF if chance.randf()<clampf(.18+turned.x*1.2-turned.y*1.15,.0,1.0) else -1
	if not cold and woods<.3 and chance.randf()<.5:
		return BUTTERFLY
	return -1

func hatch(centre: Vector2,hour: float):
	if Deep.hush(centre)>.3:
		return
	var p := centre+Vector2.from_angle(chance.randf()*TAU)*sqrt(chance.randf_range(NEAREST*NEAREST,REACH*REACH))
	var kind := native(p,hour)
	if kind<0 or many[kind]>=MOST[kind]:
		return
	if map.kind_at(p)!=Ground.GRASS or map.building_at(p):
		return
	var m := Mote.new()
	m.kind = kind
	m.phase = chance.randf()*40.0
	m.life = chance.randf_range(12,30)
	var lift := chance.randf_range(.5,1.1)
	match kind:
		BUTTERFLY:
			m.shade = WINGS[chance.randi()%WINGS.size()]
		DRAGONFLY:
			m.shade = DARTERS[chance.randi()%DARTERS.size()]
			lift = chance.randf_range(.8,1.5)
		LEAF:
			m.shade = LEAVES[chance.randi()%LEAVES.size()]
			lift = chance.randf_range(3.5,6.5)
			m.life = lift/.62+3.0
		FIREFLY:
			m.shade = Color(.80,.98,.36)
			lift = chance.randf_range(.3,1.7)
	m.home = Vector3(p.x,map.height(p)+lift,-p.y)
	m.at = m.home
	many[kind] += 1
	motes.append(m)

# A place to dart to, new every beat.
func perch(m: Mote,beat: float) -> Vector3:
	var a := fposmod(sin(beat*12.9898+m.phase*78.233)*43758.5453,1.0)
	var b := fposmod(sin(beat*39.346+m.phase*11.135)*24634.6345,1.0)
	return Vector3(cos(a*TAU)*2.6*b,(b-.5)*.7,sin(a*TAU)*2.6*b)

func fly(m: Mote,walker: Vector3,dt: float):
	var t := m.age+m.phase
	var was := m.at
	match m.kind:
		BUTTERFLY:
			# Up and away from whoever comes close.
			var off := m.at-walker
			if Vector2(off.x,off.z).length()<1.6:
				m.home += Vector3(off.x,.0,off.z).normalized()*dt*2.4
			m.at = m.home+Vector3(sin(t*.53)*1.5+sin(t*1.7)*.35,sin(t*2.9)*.16+sin(t*.9)*.22,cos(t*.41)*1.5+sin(t*1.3)*.4)
		DRAGONFLY:
			var beat := floorf(t/1.5)
			m.at = m.home+perch(m,beat).lerp(perch(m,beat+1.0),smoothstep(.62,1.0,fposmod(t/1.5,1.0)))
		LEAF:
			var fall := minf(m.age*.62,m.life*.62-1.9)
			var loose := 1.0 if m.age<m.life-3.05 else 0.0
			if loose>0:
				m.at = m.home+Vector3(sin(t*1.1)*.5+m.age*.10,-fall,cos(t*.83)*.4)
			return
		FIREFLY:
			m.at = m.home+Vector3(sin(t*.31)*1.1,sin(t*.47)*.35,cos(t*.27)*1.1)
	var step := m.at-was
	if Vector2(step.x,step.z).length()>.002:
		m.yaw = lerp_angle(m.yaw,atan2(-step.x,-step.z),minf(dt*6.0,1.0))

# Whoever is indoors sees no butterflies in the room: with the walls closed
# they were never in it (world/pieces/walk_in.gd).
var house: Node3D

func advance(centre: Vector2, hour: float, dt: float):
	if idle:
		return
	dt = minf(dt,.1)
	for i in TRIES:
		hatch(centre,hour)
	var walker := Vector3(centre.x,0,-centre.y)
	var sheets := [PackedFloat32Array(),PackedFloat32Array()]
	var i := 0
	while i<motes.size():
		var m := motes[i]
		m.age += dt
		var gap := Vector2(m.at.x-centre.x,-m.at.z-centre.y).length()
		# Out of sight, or out of its hour: let it go in its own time.
		if gap>REACH+4.0:
			m.age = m.life
		elif m.life-m.age>1.0 and (m.kind==FIREFLY)!=(hour>19.2 and hour<23.6):
			m.life = m.age+1.0
		if m.age>=m.life:
			many[m.kind] -= 1
			motes[i] = motes[-1]
			motes.pop_back()
			continue
		fly(m,walker,dt)
		var size: float = [.30,.38,.23,.46][m.kind]*smoothstep(0.0,.8,m.age)*smoothstep(0.0,.8,m.life-m.age)
		if is_instance_valid(house) and house.holds(m.at):
			size *= 1.0-house.amount
		var turn := Basis(Vector3.UP,m.yaw)
		if m.kind==LEAF:
			# Rocking as it falls, flat once it is down.
			var loose := 1.0 if m.age<m.life-3.05 else 0.0
			turn = Basis(Vector3.UP,m.phase+m.age*.7*loose)*Basis(Vector3.RIGHT,sin(m.age*2.3+m.phase)*1.0*loose+.1)
		turn = turn.scaled(Vector3.ONE*size)
		sheets[1 if m.kind==FIREFLY else 0].append_array([turn.x.x,turn.y.x,turn.z.x,m.at.x, turn.x.y,turn.y.y,turn.z.y,m.at.y, turn.x.z,turn.y.z,turn.z.z,m.at.z,
			m.shade.r,m.shade.g,m.shade.b,1, m.kind,m.phase,0,0])
		i += 1
	lay(winged,sheets[0])
	lay(lights,sheets[1])

func lay(batch: MultiMesh,sheet: PackedFloat32Array):
	batch.visible_instance_count = sheet.size()/20
	if sheet.is_empty():
		return
	sheet.resize(batch.instance_count*20)
	batch.buffer = sheet
