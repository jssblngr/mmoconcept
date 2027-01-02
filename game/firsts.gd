extends SubViewport

# What would otherwise be drawn for the first time in the middle of play (0.66).
#
# The renderer works out how to draw a kind of thing when it is first drawn, in
# one go that cannot be cut up or done elsewhere, and once for every sort of
# light it is drawn in. At the mouth of the hive some ninety of those came due
# within ten steps: two seconds of standing still on the creator's Mac. The
# engine keeps none of them from one run to the next.
#
# So each is drawn once behind the loading screen (splash.gd), on a small stage
# out of sight, in the light it will be seen in: by day near a lamp, and under
# the ground with a lamp and without. tools/firsts.sh walks in and tells what still comes as new: ask
# it after adding a shader to the hive.

const Doorway = preload("res://world/doorway.gd")
const Hollow = preload("res://world/hollow.gd")
const Hive = preload("res://world/pieces/hive.gd")
const Cave = preload("res://world/pieces/cave.gd")
const Forge = preload("res://world/pieces/forge.gd")
const Motes = preload("res://world/motes.gd")
const Passing = preload("res://passing.gd")
const AT := {LAMP:Vector3(-4,0,0),BARE:Vector3(4,0,0)}
# In what light a thing is seen: near a lamp, away from any, or both.
const NOT := 0
const LAMP := 1
const BARE := 2
const BOTH := 3
const SMOOTH := 30                   # milliseconds a frame may take before fewer are drawn in one

var _sun := DirectionalLight3D.new()
var _lamp := OmniLight3D.new()
var _lens := Camera3D.new()
var _warm := preload("res://borrowed.gd").new()

# How a thing is drawn, as far as working it out goes: the shader or what a
# plain material is set to, and whether it is one or many.
static func kind(thing: GeometryInstance3D) -> String:
	var many := "many " if thing is MultiMeshInstance3D or thing is GPUParticles3D else "one "
	var names := []
	for material in materials(thing):
		if material is ShaderMaterial:
			names.append(str(material.shader.get_rid().get_id()) if material.shader else "")
		elif material is BaseMaterial3D:
			names.append("%d.%d.%d.%d.%d.%s.%s.%s" % [material.transparency,material.shading_mode,material.blend_mode,material.cull_mode,
				material.billboard_mode,material.vertex_color_use_as_albedo,material.normal_enabled,material.emission_enabled])
	return many+" ".join(names)

static func materials(thing: GeometryInstance3D) -> Array:
	if thing.material_override:
		return [thing.material_override]
	var found := []
	if thing is MeshInstance3D and thing.mesh:
		for i in thing.mesh.get_surface_count():
			found.append(thing.get_active_material(i))
	elif thing is MultiMeshInstance3D and thing.multimesh and thing.multimesh.mesh:
		for i in thing.multimesh.mesh.get_surface_count():
			found.append(thing.multimesh.mesh.surface_get_material(i))
	return found.filter(func(material): return material!=null)

# Residents who between them have on everything that any of them has: whoever comes along
# later is drawn like one of these (tests/crowd.gd).
const PEOPLE := ["sergeant","guard","herbwife","keeper","unweaver","moonwright","eelcatcher"]

# More at once while it goes quickly, as it does when this computer has kept
# what it worked out before.
static func next(many: int,took: int) -> int:
	return mini(many*2,16) if took<SMOOTH else 1

# What the hive is drawn with: [what it is painted with, a mesh, whether there
# are many in one, in what light by day, and in what light without the sun]. The
# driver goes by how a mesh lies in memory as well, so these are the real ones,
# or a scrap laid out like one that is made in play. The sun takes a moment to
# go as one steps in (coast.gd), so what is at the doorway is seen by both.
static func hive() -> Array:
	var walls: ShaderMaterial = Hollow.look(Vector2i(preload("res://world/ground.gd").DEEP,20))
	var clay: ShaderMaterial = Hive.skin("spur")
	var rock: ShaderMaterial = Cave.rock_look(Cave.BURROW)
	var spur: Mesh = Hive.model("spur",1)
	var halo: QuadMesh = Hive.air("amber")
	var curtain := ShaderMaterial.new()
	curtain.shader = preload("res://art/cave_curtain.gdshader")
	return [
		[walls,scrap(true),false,NOT,BOTH],[Doorway.cut(walls),scrap(true),false,LAMP,BOTH],
		[clay,spur,false,LAMP,BOTH],[clay,spur,true,NOT,BOTH],
		[Doorway.cut(clay),spur,false,LAMP,LAMP],[Doorway.cut(clay),spur,true,BOTH,BOTH],
		[rock,scrap(false),false,LAMP,LAMP],[Doorway.cut(rock),scrap(false),false,LAMP,LAMP],
		[Cave.glow(),scrap(false),false,LAMP,LAMP],[halo.material,halo,false,LAMP,BOTH],
		[curtain,QuadMesh.new(),false,LAMP,LAMP],[Cave.hill_look(Cave.BURROW),scrap(false),false,LAMP,NOT],
		[Forge.paint(),scrap(false),false,NOT,LAMP]]

# One face, as hollow.gd makes the walls of the hive or as forge.gd does everything else.
static func scrap(dug: bool) -> ArrayMesh:
	var face := []
	face.resize(Mesh.ARRAY_MAX)
	face[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-.5,-.5,0),Vector3(0,.5,0),Vector3(.5,-.5,0)])
	face[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK,Vector3.BACK,Vector3.BACK])
	face[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE,Color.WHITE,Color.WHITE])
	var also := 0
	if dug:
		face[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
		face[Mesh.ARRAY_TEX_UV2] = PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
		face[Mesh.ARRAY_CUSTOM0] = PackedFloat32Array([0,0,0,0,0,0,0,0,0])
		also = Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,face,[],{},also)
	return mesh

func _init():
	size = Vector2i(32,32)
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	_lens.size = 14
	_lens.position = Vector3(0,0,10)
	add_child(_lens)
	_lamp.omni_range = 3.0
	_lamp.position = AT[LAMP]+Vector3(0,0,1.5)
	add_child(_lamp)
	add_child(_sun)

# One at a time, first by day and then without the sun. told: how far it has come.
func show_all(coast,tell: Callable):
	# The very same air as in the world, haze and all.
	_lens.environment = coast.light.env
	_sun.shadow_enabled = coast.light.sun.shadow_enabled
	_sun.directional_shadow_mode = coast.light.sun.directional_shadow_mode
	_sun.directional_shadow_max_distance = coast.light.sun.directional_shadow_max_distance
	_sun.rotation_degrees = Vector3(-40,20,0)
	msaa_3d = get_tree().root.msaa_3d
	# And who goes down there: the traveller, with whatever they may take in
	# hand. What can be seen of them now is seen to by splash.gd.
	var things := hive()
	var known := {}
	add_child(_warm)
	for thing in coast.hero.find_children("*","MeshInstance3D",true,false):
		var like := kind(thing)
		if not known.has(like) and thing.mesh:
			known[like] = true
			for material in materials(thing):
				things.append([material,thing.mesh,false,NOT if thing.is_visible_in_tree() else LAMP,LAMP])
			# And the light that comes over them when they borrow (borrowed.gd).
			things.append([_warm.skin,thing.mesh,false,BOTH,LAMP])
	things.append([_warm.air.material_override,_warm.air.mesh,false,BOTH,LAMP])
	# Somebody may come up out of the ground at any time (passing.gd).
	for part in [["res://art/passing.gdshader",Passing.box()],["res://art/passing_motes.gdshader",Passing.motes()]]:
		var look := ShaderMaterial.new()
		look.shader = load(part[0])
		things.append([look,part[1],false,LAMP,NOT])
	# The residents come and go in play (neighbors.gd). By day and by night there are lamps about.
	for id in PEOPLE:
		var actor = coast.neighbors.somebody(id)
		for thing in actor.find_children("*","MeshInstance3D",true,false):
			var like := kind(thing)
			if not known.has(like) and thing.mesh and thing.mesh.get_surface_count()>0:
				known[like] = true
				for i in thing.mesh.get_surface_count():
					things.append([thing.material_override if thing.material_override else thing.get_active_material(i),thing.mesh,false,BOTH,LAMP])
		await get_tree().process_frame
	var all := []
	for day in [true,false]:
		for one in things:
			var lights: int = one[3] if day else one[4]
			if lights!=NOT:
				all.append([one[0],one[1],one[2],day,lights])
	all.append([null,null,true,false,BARE])     # the dust in the air (world/motes.gd)
	var many := 1
	var done := 0
	while done<all.size():
		var from := Time.get_ticks_msec()
		var up := []
		_sun.visible = all[done][3]
		while up.size()<many and done<all.size() and all[done][3]==_sun.visible:
			up.append(put(all[done]))
			done += 1
		# Drawn by the next one. If nobody can see the window nothing is, and
		# this goes on all the same.
		await get_tree().process_frame
		for one in up:
			one.queue_free()
		tell.call(float(done)/all.size())
		many = next(many,Time.get_ticks_msec()-from)

# One by the lamp, one away from it, or both.
func put(what: Array) -> Node3D:
	var pair := Node3D.new()
	add_child(pair)
	for light in AT:
		if not what[4]&light:
			continue
		if what[0]==null:
			pair.add_child(Motes.new())
			continue
		var thing: GeometryInstance3D
		if what[2]:
			thing = MultiMeshInstance3D.new()
			thing.multimesh = MultiMesh.new()
			thing.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			thing.multimesh.use_colors = true      # as hollow.gd lays its litter
			thing.multimesh.use_custom_data = true
			thing.multimesh.mesh = what[1]
			thing.multimesh.instance_count = 1
			thing.multimesh.set_instance_transform(0,Transform3D.IDENTITY)
			thing.multimesh.set_instance_color(0,Color.WHITE)
		else:
			thing = MeshInstance3D.new()
			thing.mesh = what[1]
		thing.material_override = what[0]
		thing.position = AT[light]
		thing.custom_aabb = AABB(Vector3.ONE*-.6,Vector3.ONE*1.2)
		pair.add_child(thing)
	return pair
