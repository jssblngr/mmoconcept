# One skinned mesh per character, merged from named pieces and dyed by palette.
# tools/characters.py builds the pieces. Each vertex carries its colour slot
# and a shade in UV2, so skin, hair and every dye are separate colours.
extends RefCounted

const SLOTS := {"fixed":0,"skin":1,"hair":2,"eyes":3,"shirt":4,"shirt_trim":5,"pants":6,
	"boots":7,"mantle":8,"mantle_trim":9,"metal":10,"leather":11,"dark":12,"accent":13}
# The order is also the order F7 steps through in solo play.
const BODIES := {"human":preload("res://art/character/human.glb"),"human_new":preload("res://art/character/human_new.glb"),"elf":preload("res://art/character/elf.glb"),
	"dwarf_m":preload("res://art/character/dwarf_m.glb"),"dwarf_f":preload("res://art/character/dwarf_f.glb"),
	"halfling_m":preload("res://art/character/halfling_m.glb"),"halfling_f":preload("res://art/character/halfling_f.glb"),
	"elf_m":preload("res://art/character/fine/elf_m.glb")}
# The fine-detail trial (tools/fine.py): a body that is one fixed outfit with
# its own painted maps instead of dyed pieces. Colour, then normal/roughness/metal.
const FINE := {"elf_m":[preload("res://art/character/fine/elf_m_albedo.png"),preload("res://art/character/fine/elf_m_normal.png")]}
const FINE_SHADER := preload("res://art/character_fine.gdshader")
const SKINS := {"human":preload("res://art/character/human_skin.png"),"elf":preload("res://art/character/elf_skin.png"),
	"dwarf_m":preload("res://art/character/dwarf_m_skin.png"),"dwarf_f":preload("res://art/character/dwarf_f_skin.png"),
	"halfling_m":preload("res://art/character/halfling_m_skin.png"),"halfling_f":preload("res://art/character/halfling_f_skin.png")}
# Each body is bound to a skeleton, and the body named here carries its clips.
const RIGS := {"human":"human","human_new":"human","elf":"human","dwarf_m":"dwarf_m","dwarf_f":"dwarf_m",
	"halfling_m":"halfling_m","halfling_f":"halfling_m","elf_m":"human"}
# Drawn size against the body that defines the skeleton.
const DRAW := {"human":1.0,"human_new":1.0,"elf":1.035,"dwarf_m":1.0,"dwarf_f":1.0,"halfling_m":1.0,"halfling_f":.955,"elf_m":1.06}
# Height against the human, for what is drawn around a character.
const STATURE := {"human":1.0,"human_new":1.0,"elf":1.0,"dwarf_m":.78,"dwarf_f":.78,"halfling_m":.64,"halfling_f":.61,"elf_m":1.0}
# Ground covered by one walk and one run cycle, as tools/characters.py baked
# them and at the size the body is drawn, and the speeds between which the
# walk hands over to the run.
const GAIT := {"human":[1.38,3.15,1.85,4.6],"human_new":[1.38,3.15,1.85,4.6],"elf":[1.428,3.26,1.85,4.6],
	"dwarf_m":[1.04,2.32,1.85,4.6],"dwarf_f":[1.04,2.32,1.85,4.6],
	"halfling_m":[.9,2.54,1.5,3.9],"halfling_f":[.86,2.425,1.5,3.9],"elf_m":[1.463,3.339,1.85,4.6]}
# By skeleton: the sword's point in the right hand's space, and the reach of
# the swing against the human's.
const TIP := {"human":Vector3(0,-.051,-.79),"dwarf_m":Vector3(0,-.051,-.79),"halfling_m":Vector3(0,-.041,-.526)}
const REACH := {"human":1.0,"dwarf_m":.935,"halfling_m":.685}
# By skeleton: the size of the hand against the human's.
const HAND := {"human":1.0,"dwarf_m":1.0,"halfling_m":.8}
# Defaults for any slot a palette leaves out.
const BASE := {"fixed":"ffffff","skin":"c98a68","hair":"3b2a20","eyes":"ffffff","shirt":"8e7652",
	"shirt_trim":"6b5a40","pants":"332723","boots":"30241e","mantle":"5a4a3c","mantle_trim":"b08a4a",
	"metal":"c99a4e","leather":"4a3322","dark":"2a1e19","accent":"e05328"}
const SHADER := preload("res://art/character.gdshader")
const DETAIL := preload("res://art/character/fabric.png")
# Surface kinds in character.gdshader, by slot. Pieces can refine it below.
# Fixed is the eyes' painted texture (and the sword blade, below); accent is gems.
const KINDS := {"skin":0,"eyes":8,"dark":0,"hair":6,"shirt":2,"shirt_trim":2,"pants":3,
	"boots":4,"leather":4,"mantle":1,"mantle_trim":1,"metal":5,"fixed":8,"accent":8}
static var parts := {}
static var meshes := {}
static var materials := {}

static func pieces(body: String) -> Dictionary:
	if not parts.has(body):
		var scene: Node = BODIES[body].instantiate()
		var found := {}
		for child in scene.get_node("Traveler/Skeleton3D").get_children():
			if child is MeshInstance3D:
				found[String(child.name)] = child.mesh.surface_get_arrays(0)
				found["@skin"] = child.skin
		preload("res://hands.gd").mend(found,found["@skin"],scene.get_node("Traveler/Skeleton3D"))
		if found.has("Skin") and found.has("Hood"):
			var fit := {"skin":found["@skin"],"parts":{"Face":found.Skin,"Hood":found.Hood}}
			preload("res://hood_motion.gd").prepare(fit,false,.015,body)
			if fit.has("hood_skin"):
				found.Hood = fit.parts.Hood
				if fit.has("tucked"):
					found["@tucked"] = fit.tucked
				found["@hood_skin"] = fit.hood_skin
		parts[body] = found
		scene.free()
	return parts[body]

static func has_piece(body: String, piece: String) -> bool:
	return pieces(body).has(piece)

# Where the fist closes, from the wrist, in the right hand's space. The left
# hand is its mirror image.
static func grip(body: String) -> Vector3:
	return pieces(body).get("@grip",Vector3(0,-.051,0)*float(HAND[RIGS[body]]))

static func skin(body: String, raised := false) -> Skin:
	var library := pieces(body)
	return library.get("@hood_skin",library["@skin"]) if raised else library["@skin"]

static func material(body: String) -> ShaderMaterial:
	if not materials.has(body):
		var m := ShaderMaterial.new()
		m.resource_name = "Character"
		if FINE.has(body):
			m.shader = FINE_SHADER
			m.set_shader_parameter("albedo",FINE[body][0])
			m.set_shader_parameter("detail",FINE[body][1])
		else:
			m.shader = SHADER
			m.set_shader_parameter("atlas",SKINS[body])
			m.set_shader_parameter("detail",DETAIL)
		materials[body] = m
	return materials[body]

# A fine-detail body's own mesh, whole ("Outfit") or its sword, as imported.
static func fine(body: String, piece := "Outfit") -> ArrayMesh:
	var key := [body,piece]
	if not meshes.has(key):
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,pieces(body)[piece])
		mesh.surface_set_material(0,material(body))
		meshes[key] = mesh
	return meshes[key]

# Under a hood the brim shades the brow and eyes. Heights in the bind pose.
static func hood_shade(p: Vector3, brow: float) -> float:
	if absf(p.x)>.075:
		return 1.0
	return 1.0-.58*clampf((p.y-(brow-.15))/.14,0.0,1.0)

# Pieces must exist for this body. Palette maps slot names to colours.
static func build(body: String, names: Array, palette: Dictionary) -> ArrayMesh:
	var key := [body,names,palette]
	if meshes.has(key):
		return meshes[key]
	var colors := []
	var kinds := []
	for slot in SLOTS:
		colors.append(Color(palette.get(slot,BASE[slot])))
		kinds.append(KINDS[slot])
	var hooded := "Hood" in names
	var brow := 0.0
	if hooded:
		for p in pieces(body)["Eyes"][Mesh.ARRAY_VERTEX]:
			brow = maxf(brow,p.y+.012)
	var vertex := PackedVector3Array()
	var normal := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var color := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var index := PackedInt32Array()
	var source := pieces(body)
	for name in names:
		var a: Array = source[name]
		var base := vertex.size()
		var shade: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		if hooded and name=="Skin" and source.has("@tucked"):
			points = source["@tucked"]
		var atlas: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var face: bool = hooded and name in ["Skin","Eyes","Lashes","Brows"]
		var fine: bool = name=="Linen"
		var blade: bool = name=="Sword"
		var mantle: bool = name in ["Ember","Dusk","Fern","Tide"]
		vertex.append_array(points)
		normal.append_array(a[Mesh.ARRAY_NORMAL])
		bones.append_array(a[Mesh.ARRAY_BONES])
		weights.append_array(a[Mesh.ARRAY_WEIGHTS])
		for i in shade.size():
			var slot := clampi(int(shade[i].x),0,colors.size()-1)
			var c: Color = colors[slot]
			var v: float = shade[i].y
			if mantle:
				# Shape and shade folds once, on the outfit copy. The rolled
				# collar stays pinned. The same weights carry cloth and trim.
				var p := points[i]/float(STATURE[body])
				var back := smoothstep(.04,.15,p.z)*smoothstep(1.48,1.29,p.y)
				var gathered := smoothstep(.86,1.28,p.y)
				var drop := p.y-1.65*p.x*p.x+.028*p.x
				var pleat := cos(atan2(p.x,p.z)*10.0+1.2*p.y)
				var fold := lerpf(pleat,cos(36.*drop),gathered)
				vertex[base+i].z += back*(.010+.009*fold)*STATURE[body]
				v *= 1.+back*(.155*fold-.035)
			if face:
				v *= hood_shade(points[i],brow)
			var mask := preload("res://mantle_motion.gd").mask(vertex[base+i]/float(STATURE[body])) if mantle else 1.0
			color.append(Color(c.r*v,c.g*v,c.b*v,mask))
			var kind: int = kinds[slot]
			if fine and kind==2:
				kind = 7
			elif blade and kind==8:
				kind = 5
			if kind==0 or kind==8:
				uv.append(atlas[i])
				uv2.append(Vector2(0,kind))
			else:
				# Bind-pose position: the shader's weave and grain stay put.
				var p := vertex[base+i]
				uv.append(Vector2(p.x,p.y))
				uv2.append(Vector2(p.z,kind))
		for i in a[Mesh.ARRAY_INDEX]:
			index.append(base+i)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertex
	arrays[Mesh.ARRAY_NORMAL] = normal
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = color
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,material(body))
	# Bound retained meshes across a long session of outfit changes.
	if meshes.size()>=32:
		meshes.erase(meshes.keys()[0])
	meshes[key] = mesh
	return mesh

# Solo preview. The conversion uses the human bind order, including the hand prop.
static var fixed_mesh: ArrayMesh

static func fixed_human() -> ArrayMesh:
	if fixed_mesh == null:
		var scene: Node = BODIES["human_new"].instantiate()
		var source: MeshInstance3D = scene.get_node("Traveler/Skeleton3D/HumanNew")
		fixed_mesh = source.mesh.duplicate()
		scene.free()
		var cloth := StandardMaterial3D.new()
		cloth.albedo_texture = load("res://art/character/human_new.png")
		cloth.roughness = .92
		fixed_mesh.surface_set_material(0,cloth)
		var prop := build("human",["Sword"],{})
		fixed_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,prop.surface_get_arrays(0))
		fixed_mesh.surface_set_material(1,prop.surface_get_material(0))
	return fixed_mesh
