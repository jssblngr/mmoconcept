extends RefCounted

# Client scenery only. The 1 m mask selects a crop for each planted strip.
# Align with the same north-up rows as the ground map. Batch in 48 m
# patches so the renderer can cull most of a field at walking distance.
const Ground = preload("res://world/ground.gd")
const ORIGIN := Vector2i(6,14)
const PATCH := 48
const COLORS := [Color("f0cf86"), Color("aebb6c"), Color("e2a860")]
# Not sown, and not mown either: the field over the Fallow (0.105). meadow.gd lets it grow.
const LONG := 4
static var mask: Image
# Standing corn is drawn like the meadow's plants (art/meadow.gdshader): it
# faces the camera, stirs in the wind and parts for whoever walks through.
# meadow.gd keeps this material told where the traveller is.
static var look: ShaderMaterial

# Whether corn may stand on a tile, with the mask made ready for sow(). On the
# main thread.
static func fields(key: Vector2i) -> bool:
	if not Rect2i(ORIGIN,Vector2i(5,12)).has_point(key) or DisplayServer.get_name()=="headless":
		return false
	if not mask:
		mask = Image.new()
		if mask.load_png_from_buffer(FileAccess.get_file_as_bytes("res://world/crops.png"))!=OK:
			mask = null
			push_error("Missing Penobay crop mask")
			return false
		look = ShaderMaterial.new()
		look.shader = preload("res://art/meadow.gdshader")
		look.set_shader_parameter("atlas",load("res://art/flora/trees.png"))
		look.set_shader_parameter("reach",105.0)
	return true

# Where each sheaf stands, one list for every 48 m square that has any. Any
# thread, once fields() has said yes (0.63).
static func sow(key: Vector2i,posts: PackedFloat32Array,kinds: PackedByteArray) -> Array:
	var beds := []
	var corner := (key-ORIGIN)*Ground.PIXELS
	var rng := RandomNumberGenerator.new()
	rng.seed = key.y*100+key.x
	for i in range(0,Ground.PIXELS,PATCH):
		for j in range(0,Ground.PIXELS,PATCH):
			var sheaves := PackedFloat32Array()
			for n in range(j,j+PATCH):
				for x in range(i,i+PATCH):
					if kinds[(Ground.PIXELS-1-n)*Ground.PIXELS+x]!=Ground.GRASS:
						continue
					var crop := mask.get_pixel(corner.x+x,mask.get_height()-1-corner.y-n).r8
					if crop==0 or crop>COLORS.size():
						continue
					var e := x+rng.randf_range(.28,.72)
					var y := n+rng.randf_range(.28,.72)
					var point := Vector3(e,Ground.height(posts,e,y)-.08,-y)
					var tall := rng.randf_range(.86,1.18)
					var tint: Color = COLORS[crop-1].darkened(rng.randf()*.16)
					# As in meadow.gd: size, tint, then which card and its spread.
					sheaves.append_array([tall*.86,0,0,point.x, 0,tall,0,point.y, 0,0,0,point.z,
						tint.r,tint.g,tint.b,1, 7,2.0 if rng.randf()<.5 else 3.0,-1.0 if rng.randf()<.5 else 1.0,.34])
			if not sheaves.is_empty():
				beds.append(sheaves)
	return beds

static func plant(tile: Node3D,beds: Array):
	for sheaves in beds:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.use_custom_data = true
		batch.mesh = load("res://meadow.gd").tuft()
		batch.instance_count = sheaves.size()/20
		batch.buffer = sheaves
		var patch := MultiMeshInstance3D.new()
		patch.multimesh = batch
		patch.material_override = look
		patch.extra_cull_margin = 1.5
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		patch.visibility_range_end = 105
		patch.visibility_range_end_margin = 8
		tile.add_child(patch)

# Which crop stands at a place east and north, or 0.
static func crop_at(p: Vector2) -> int:
	if not mask:
		return 0
	var x := int(p.x)-ORIGIN.x*Ground.PIXELS
	var y := mask.get_height()-1-(int(p.y)-ORIGIN.y*Ground.PIXELS)
	return mask.get_pixel(x,y).r8 if x>=0 and y>=0 and x<mask.get_width() and y<mask.get_height() else 0
