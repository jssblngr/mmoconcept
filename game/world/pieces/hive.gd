@tool
extends "res://world/prop.gd"

# What stands about in the Redjaw Hive (0.49). kind says which; number turns
# one into another of the same. The models are sculpted by tools/hive_art.py
# and share one skin (art/hive_piece.gdshader). What shines lights the walls
# round it for nothing (world/hollow.gd GLOWS), is a lamp for whoever walks by
# (lamps.gd KINDS), and has a soft halo in the dusty air.
#
# What grows on a wall is turned to face away from the nearest one and set
# against it. That is looks only: none of it stands in anyone's way, and
# where the tile put it stays true for lamps, light and the server.

const Tone = preload("res://tone.gd")
const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const KINDS := ["glowworms","glowcaps","fungus_bed","resin","amber","eggs","larder","husk","spoil","pillar","roots","timbers","throne"]
@export_enum("glowworms","glowcaps","fungus_bed","resin","amber","eggs","larder","husk","spoil","pillar","roots","timbers","throne") var kind := "glowcaps":
	set(value):
		kind = value
		make()
@export var number := 1:
	set(value):
		number = value
		make()

# x, z, radius, for the kinds that stand in the way.
const FEET := {"eggs":[Vector3(0,0,.62)],"larder":[Vector3(0,0,.8)],"spoil":[Vector3(0,0,.75)],"pillar":[Vector3(0,0,.95)],
	"throne":[Vector3(0,-1.2,2.4),Vector3(-3.4,-.6,1.5),Vector3(3.4,-.6,1.5)]}
# How many of each were sculpted.
const MADE := {"eggs":4,"broodling":2,"amber":3,"patch":3,"throne":1,"resin":3,"drip":3,"glowcaps":3,"sprig":2,"fungus_bed":3,"glowworms":3,"roots":3,
	"rootfall":3,"spoil":2,"rubble":3,"spur":4,"pillar":3,"pebbles":2,"larder":3,"husk":3,"shards":2,"timbers":1,"find":1}
# The colour of its light, and of the air round it: how wide a halo, how
# strong, and how high it hangs.
const SHINE := {"amber":"ffb04a","patch":"ffb04a","throne":"ffb04a","eggs":"ffa648","broodling":"ffa648","find":"ffb040","resin":"ff5228","drip":"ff5228",
	"glowcaps":"58dccf","sprig":"58dccf","fungus_bed":"7ce6cc","glowworms":"cdf088"}
const HALO := {"amber":[3.6,.15,.9],"throne":[13.0,.17,2.6],"resin":[3.4,.16,.6],"glowcaps":[2.6,.17,.5],"fungus_bed":[3.4,.07,.4],"glowworms":[3.2,.13,1.9],"eggs":[2.0,.08,.4]}
# Grown on a wall: how far its back is from its middle.
const AGAINST := {"amber":.16,"resin":.36,"glowworms":.5,"roots":.52}
const REACH := 3.4
const VIEWS := [0.0,30.0,45.0]          # coast.gd

static var _meshes := {}
static var _skins := {}
static var _air := {}

func automatic() -> Array:
	return FEET.get(kind,[])

func _ready():
	make()
	super()

func make():
	if not is_inside_tree() or DisplayServer.get_name()=="headless" and not Engine.is_editor_hint():
		return
	var body: MeshInstance3D = get_node_or_null("_Body")
	if not body:
		body = MeshInstance3D.new()
		body.name = "_Body"
		add_child(body)
	body.mesh = model(kind,number)
	body.material_override = skin(kind,earth_here())
	body.transform = Transform3D.IDENTITY
	if AGAINST.has(kind) and not Engine.is_editor_hint():
		lean_back(body)
	var halo: MeshInstance3D = get_node_or_null("_Halo")
	if HALO.has(kind) and not Engine.is_editor_hint():
		if not halo:
			halo = MeshInstance3D.new()
			halo.name = "_Halo"
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(halo)
		halo.mesh = air(kind)
		halo.position = body.transform*Vector3(0,HALO[kind][2],.3)
	elif halo:
		halo.queue_free()

# Which deck it stands in decides the colour of its clay. (A prop with a
# deck() of its own is a bridge to world/bake.gd.)
func earth_here() -> String:
	var at := global_position
	return preload("res://world/hollow.gd").deck(Map.key_at(Vector2(at.x,-at.z))) if Ground.under(Vector2(at.x,-at.z)) else "runs"

# Turned from the nearest wall and set against it, down in the hive or in a
# cave above it.
func lean_back(body: MeshInstance3D):
	var here := Vector2(global_position.x,-global_position.z)
	var map = Map.shared()
	var solid := func(p: Vector2) -> bool: return map.kind_at(p)==Ground.CLIFF
	if not Ground.under(here):
		var cave = null
		for other in get_parent().get_children():
			if other.get("dug")!=null and other.global_position.distance_to(global_position)<24:
				cave = other
		if not cave:
			return
		solid = func(p: Vector2) -> bool:
			var at: Vector3 = cave.to_local(Vector3(p.x,cave.global_position.y,-p.y))
			return cave.open_space(Vector2(at.x,at.z),cave.plan())>0
	var hangs := kind in ["glowworms","roots"]
	var wall := nearest_wall(solid,here,hangs)
	var big := global_basis.get_scale()
	if hangs and wall==Vector3.ZERO:
		# Every wall here is cut low: it hangs from the rim instead.
		wall = nearest_wall(solid,here)
		big *= .42
	if wall==Vector3.ZERO:
		return
	var out := Vector3(-wall.x,0,wall.y)
	var spot: Vector3 = global_position-out*(wall.z-AGAINST[kind]*big.x)
	var foot := Vector2(spot.x,-spot.z)
	if not solid.call(foot):
		spot.y = map.height(foot)
	body.global_transform = Transform3D(Basis(Vector3.UP,atan2(out.x,out.z)).scaled(big),spot)

# Which way the nearest wall is (map's x and north) and how far, or nought.
# If it must stand tall, one that is cut away for the camera will not do.
static func nearest_wall(solid: Callable,here: Vector2,tall:=false) -> Vector3:
	var pull := Vector2.ZERO
	var near := INF
	for i in 24:
		var way := Vector2.from_angle(i*TAU/24)
		var d := .2
		while d<REACH and not solid.call(here+way*d):
			d += .2
		if d<REACH and tall:
			for v in VIEWS:
				var beyond := Vector2(-sin(deg_to_rad(v)),cos(deg_to_rad(v)))
				for step in range(1,9):
					if not solid.call(here+way*(d+.3)+beyond*step*.8):
						d = REACH
		if d<REACH:
			near = minf(near,d)
			pull += way/(d*d)
	if pull.length_squared()<.0001:
		return Vector3.ZERO
	pull = pull.normalized()
	var d := .1
	while d<REACH and not solid.call(here+pull*d):
		d += .1
	return Vector3(pull.x,pull.y,d if d<REACH else near)

static func name_of(what: String,which: int) -> String:
	return "%s_%d" % [what,posmod(which-1,MADE[what])]

# What has to be loaded before this can stand (world/tile_maker.gd).
func wants() -> Array:
	var id := name_of(kind,number)
	return [] if _meshes.has(id) or DisplayServer.get_name()=="headless" else ["res://art/hive/%s.glb" % id]

static func model(what: String,which: int) -> Mesh:
	var id := name_of(what,which)
	if not _meshes.has(id):
		var scene: Node = load("res://art/hive/%s.glb" % id).instantiate()
		_meshes[id] = scene.find_children("*","MeshInstance3D",true,false)[0].mesh
		scene.free()
	return _meshes[id]

# One skin for each light in each clay.
static func skin(what: String,where:="runs") -> ShaderMaterial:
	var light: String = SHINE.get(what,"ffb04a")
	var id := light+where
	if not _skins.has(id):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://art/hive_piece.gdshader")
		mat.set_shader_parameter("relief",preload("res://art/hive/wall.png"))
		mat.set_shader_parameter("shine",Tone.ink(Color(light)))
		mat.set_shader_parameter("earth",Tone.ink(Color(preload("res://world/hollow.gd").EARTHS[where][0])))
		_skins[id] = mat
	return _skins[id]

static func air(what: String) -> QuadMesh:
	if not _air.has(what):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://art/hive_halo.gdshader")
		var light := Color(SHINE[what])
		mat.set_shader_parameter("light",Tone.ink(light))
		mat.set_shader_parameter("strength",HALO[what][1])
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE*HALO[what][0]*2
		quad.material = mat
		_air[what] = quad
	return _air[what]
