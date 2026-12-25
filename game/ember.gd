extends RefCounted

# What a Healer holds (0.62): a sun ember, in the palm of the left hand. Gold
# and white, low and steady, with no flame, so that at play zoom nobody takes
# it for a torch. The same lump is black while it is still a coal (coal.gd)
# and reddens as it is lit in the lighthouse (sunglass.gd). Made in code, and
# set in the hand where the moonstones used to be. Only for show.

const LOOK := preload("res://art/ember.gdshader")
const GLOW := preload("res://art/ember_glow.gdshader")
const HALO := 7.0            # how much wider the glow is than the ember
static var _made := {}

# heat: 0 a black coal, 1 an ember. Returns [the lump's look, the glow's].
static func looks(heat:=1.0) -> Array:
	var lump := ShaderMaterial.new()
	lump.shader = LOOK
	var glow := ShaderMaterial.new()
	glow.shader = GLOW
	glow.render_priority = 1
	warm([lump,glow],heat)
	return [lump,glow]

# low: how far a lit ember is from burning full (training.gd bright). It goes
# from gold and white to a small amber, never to red: red is a coal being lit,
# or a Healer giving their own Health.
static func warm(both: Array,heat: float,low:=0.0):
	for look in both:
		look.set_shader_parameter("heat",heat)
		look.set_shader_parameter("low",low)

# A Healer who goes on with their own Health: how far it has turned from gold to
# deep red, and how much of the last heartbeat is left in it.
static func bleed(both: Array,own: float,pulse: float):
	for look in both:
		look.set_shader_parameter("own",own)
		look.set_shader_parameter("pulse",pulse)

# In place of a painted figure's moonstone, which is skinned to the hand.
static func put_in(stone: MeshInstance3D) -> Array:
	var both := looks()
	var old: Mesh = stone.mesh
	var key: String = old.resource_path+str(old.get_aabb())
	if not _made.has(key):
		var arrays := old.surface_get_arrays(0)
		var box := old.get_aabb()
		_made[key] = lump(box.get_center(),box.size.x*.59,arrays[Mesh.ARRAY_BONES],arrays[Mesh.ARRAY_WEIGHTS])
	stone.mesh = _made[key]
	stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 2:
		stone.set_surface_override_material(i,both[i])
	return both

# On its own, for the figures whose stone hangs on a bone.
static func bare(wide: float) -> Mesh:
	if not _made.has(wide):
		_made[wide] = lump(Vector3.ZERO,wide)
	return _made[wide]

# A rough lump and, as a second surface, the glow about it.
static func lump(at: Vector3,r: float,bones=null,weights=null) -> ArrayMesh:
	var out := ArrayMesh.new()
	var rows := 7
	var round_ := 11
	var draw := RandomNumberGenerator.new()
	draw.seed = 61
	var dents := []
	for i in 9:
		dents.append([Vector3(draw.randfn(),draw.randfn(),draw.randfn()).normalized(),draw.randf_range(.72,.90)])
	var spot := func(i: int,k: int) -> Vector3:
		var up := PI*(float(i)/rows-.5)
		var a := TAU*(k%round_)/round_
		var way := Vector3(cos(up)*cos(a),sin(up),cos(up)*sin(a))
		# Faces struck off it, as on real coal.
		var far := 1.0
		for d in dents:
			var facing: float = way.dot(d[0])
			if facing>d[1]:
				far = minf(far,d[1]/facing)
		return way*far*r*Vector3(1.08,.86,1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in rows:
		for k in round_:
			var p := [spot.call(i,k),spot.call(i,k+1),spot.call(i+1,k+1),spot.call(i+1,k)]
			for q in [0,2,1,0,3,2]:
				var v: Vector3 = p[q]
				st.set_uv(Vector2(v.x,v.y)/r)
				st.set_uv2(Vector2(v.z/r,0))
				skin(st,bones,weights)
				st.add_vertex(at+v)
	st.generate_normals()
	st.commit(out)
	st.clear()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[-1,-1],[1,-1],[1,1],[-1,-1],[1,1],[-1,1]]:
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(q[0],q[1]))
		st.set_uv2(Vector2(r*HALO,0))
		skin(st,bones,weights)
		st.add_vertex(at)
	st.commit(out)
	return out

static func skin(st: SurfaceTool,bones,weights):
	if bones:
		st.set_bones(PackedInt32Array([bones[0],bones[1],bones[2],bones[3]]))
		st.set_weights(PackedFloat32Array([weights[0],weights[1],weights[2],weights[3]]))
