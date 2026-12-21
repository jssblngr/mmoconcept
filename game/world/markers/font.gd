@tool
extends "res://world/marker.gd"

## The font: the shared heart of the world. Travellers rest and are healed
## within 2.75 m of it, and those who choose to return come back beside it
## (at the arrival marker, which must stand within 2.5 m). Keep exactly one.
## Unlike other markers it is drawn in play: a low mosaic, a pool and a
## hovering brass ring.

## Fit the water and brass inlay to the stone basin at Pebblewick.
@export var raised_basin := false

func _init():
	tint = Color("4fe0d0")

func _ready():
	super()
	build()

func caption() -> String:
	return "Font · rest and return here"

func build():
	if get_node_or_null("_Font"):
		return
	var holder := Node3D.new()
	holder.name = "_Font"
	var radius := 1.37 if raised_basin else .74
	var segments := 20 if raised_basin else 12
	if raised_basin:
		holder.position.y = .56
	for i in segments:
		var a := TAU*i/segments
		part(holder,BoxMesh.new(),Vector3(sin(a)*radius,.017,cos(a)*radius),Vector3(.36,.053,.16),"b79a66").rotation.y = a
	var pool := CylinderMesh.new()
	pool.height = 1
	var width := 2.35 if raised_basin else 1.36
	var water := part(holder,pool,Vector3.UP*.018,Vector3(width,.031,width),"278e80")
	if raised_basin:
		water.material_override.emission_enabled = true
		water.material_override.emission = Color("26cbbc")
		water.material_override.emission_energy_multiplier = .7
	var halo := TorusMesh.new()
	halo.inner_radius = .315
	halo.outer_radius = .382
	halo.rings = 30
	halo.ring_segments = 8
	part(holder,halo,Vector3.UP*.79,Vector3.ONE,"e6b146").rotation.x = PI*.5
	var light := part(holder,SphereMesh.new(),Vector3.UP*.79,Vector3.ONE*.27,"85ffeb")
	light.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	add_child(holder)
	if not Engine.is_editor_hint():
		# Markers hide in play; the font itself stays.
		visible = true
		for child in get_children():
			if child!=holder:
				child.visible = false

static func part(parent: Node3D,mesh: Mesh,at: Vector3,dims: Vector3,paint: String) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.position = at
	item.scale = dims
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(paint)
	item.material_override = mat
	parent.add_child(item)
	return item
