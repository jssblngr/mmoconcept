extends Node3D

# The pool on the hill above the lagoon: its rim, its water and the eggs in it.
# Was growing_pool in lagoon_view.gd. How bright it is comes from the server or
# the solo game (moonpool.gd). With nobody near, nothing here is worked out.
# Client only and only for show.

const Moonpool = preload("res://moonpool.gd")
const Moonglow = preload("res://moonglow.gd")
const WIDE := 1.46           # of the water, from the middle
const BANK := 2.05           # and to where its bank meets the grass
const DEEP := .30            # how much lower somebody stands in the middle of it
const SEEN := 60.0
# Where each egg lies: east and north of the middle, how large, and its lean.
const EGGS := [[-.92,.62,1.15,1.1],[-.62,.92,.85,-.7],[-1.05,.27,.78,1.3],[1.04,.40,1.0,-1.0],[.52,-.98,1.2,.9],[.86,-.80,.80,-1.2],[.24,1.10,.72,.8]]

var land
var centre := Vector2.INF
var ponds: Array[Vector3] = []    # where nothing may grow (meadow.gd)
var level := 0.0                  # the height of the water
var eggs := 0.0                   # how bright they should be
var glow := 0.0                   # and how bright they are
var water := MeshInstance3D.new()
var clutch := MeshInstance3D.new()
var _told := Vector2(-1,-1)
var _stirred := 0.0

func build(map,ground) -> bool:
	land = ground
	centre = Moonpool.place(map)
	if not centre.is_finite():
		return false
	ponds = [Vector3(centre.x,centre.y,BANK+.1)]
	# As high as the highest ground under it, or the hill would stick out.
	for i in 16:
		level = maxf(level,land.at(centre.x+cos(i*TAU/16)*WIDE,centre.y+sin(i*TAU/16)*WIDE).y)
	level += .07
	position = Vector3(centre.x,level,-centre.y)
	var paper := CylinderMesh.new()
	paper.top_radius = WIDE
	paper.bottom_radius = WIDE
	paper.height = .02
	paper.radial_segments = 40
	paper.rings = 0
	water.mesh = paper
	water.material_override = ShaderMaterial.new()
	water.material_override.shader = preload("res://art/moonpool.gdshader")
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	clutch.mesh = lay()
	clutch.material_override = ShaderMaterial.new()
	clutch.material_override.shader = preload("res://art/moonegg.gdshader")
	clutch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(clutch)
	var rim := MeshInstance3D.new()
	rim.mesh = shore()
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = true
	stone.vertex_color_is_srgb = true
	stone.roughness = .92
	rim.material_override = stone
	add_child(rim)
	return true

# The bank of earth, and the stones on it, in one piece.
func shore() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var draw := RandomNumberGenerator.new()
	draw.seed = 1440
	var earth := Color("4b4a34")
	var wet := Color("33352c")
	var spot := func(i: int,far: float,high: float) -> Vector3:
		var a := i*TAU/36
		var p := centre+Vector2.from_angle(a)*far
		return Vector3(cos(a)*far,high if is_finite(high) else land.at(p.x,p.y).y-level-.03,-sin(a)*far)
	for i in 36:
		for strip in [[WIDE-.06,-.02,wet,WIDE+.20,.035,earth],[WIDE+.20,.035,earth,BANK,INF,Color("5b6236")]]:
			var q := [[i,strip[0],strip[1],strip[2]],[i+1,strip[0],strip[1],strip[2]],[i+1,strip[3],strip[4],strip[5]],[i,strip[3],strip[4],strip[5]]]
			for k in [0,2,1,0,3,2]:
				st.set_color(q[k][3])
				st.set_smooth_group(0)
				st.add_vertex(spot.call(q[k][0],q[k][1],q[k][2]))
	for i in 25:
		var a := (i+draw.randf_range(-.28,.28))*TAU/25
		var size := draw.randf_range(.13,.27)
		var far := WIDE+.10+draw.randf_range(-.03,.12)
		var tone := Color("6d6570").lerp(Color("a49a90"),draw.randf()) if draw.randf()<.8 else Color("5a5266")
		pebble(st,Vector3(cos(a)*far,size*.10,-sin(a)*far),Vector3(size*draw.randf_range(.9,1.5),size*draw.randf_range(.55,.85),size),draw.randf()*TAU,tone,draw)
	st.generate_normals()
	return st.commit()

# A rough round stone.
static func pebble(st: SurfaceTool,at: Vector3,size: Vector3,turn: float,tone: Color,draw: RandomNumberGenerator):
	var rows := 5
	var round_ := 8
	var dents := []
	for i in 7:
		dents.append([Vector3(draw.randfn(),draw.randfn(),draw.randfn()).normalized(),draw.randf_range(.70,.90)])
	var lean := Basis(Vector3.UP,turn)
	var spot := func(i: int,k: int) -> Vector3:
		var up := PI*(float(i)/rows-.5)
		var a := TAU*(k%round_)/round_
		var way := Vector3(cos(up)*cos(a),sin(up),cos(up)*sin(a))
		var far := 1.0
		for d in dents:
			var facing: float = way.dot(d[0])
			if facing>d[1]:
				far = minf(far,d[1]/facing)
		return at+lean*(way*far*size)
	st.set_smooth_group(-1)
	for i in rows:
		for k in round_:
			var p := [spot.call(i,k),spot.call(i,k+1),spot.call(i+1,k+1),spot.call(i+1,k)]
			for q in [0,2,1,0,3,2]:
				st.set_color(tone.darkened(.25*(1.0-float(i)/rows)))
				st.add_vertex(p[q])

# The eggs, half in the water, in one piece. The colour says which is which.
static func lay() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var rows := 8
	var round_ := 12
	for n in EGGS.size():
		var egg: Array = EGGS[n]
		var lean := Basis.from_euler(Vector3(egg[3],n*1.3,egg[3]*.8))
		var spot := func(i: int,k: int) -> Vector3:
			var up := PI*(float(i)/rows-.5)
			var a := TAU*k/round_
			# Slimmer towards the top.
			var girth := cos(up)*(1.0-.22*sin(up))
			return Vector3(egg[0],.075,-egg[1])+lean*(Vector3(girth*cos(a)*.165,sin(up)*.225,girth*sin(a)*.165)*egg[2])
		for i in rows:
			for k in round_:
				var p := [[i,k],[i,k+1],[i+1,k+1],[i+1,k]]
				for q in [0,2,1,0,3,2]:
					st.set_color(Color((n+.5)/7.0,float(p[q][0])/rows,0))
					st.set_uv(Vector2(float(p[q][1])/round_,float(p[q][0])/rows))
					st.add_vertex(spot.call(p[q][0],p[q][1]))
	st.generate_normals()
	return st.commit()

# How much lower somebody is drawn who stands in it (coast.gd, companion.gd).
func depth(p: Vector2) -> float:
	var far := p.distance_squared_to(centre)
	return DEEP*smoothstep(WIDE+.05,WIDE-.45,sqrt(far)) if far<WIDE*WIDE else 0.0

func light_point() -> Vector3:
	return global_position+Vector3.UP*.75

# Each egg wakes in its turn.
static func woken(n: int,by: float) -> float:
	return smoothstep(n*.085,n*.085+.49,by)

func advance(point: Vector2,dt: float):
	if not centre.is_finite() or point.distance_squared_to(centre)>SEEN*SEEN:
		glow = 0.0
		return
	glow = move_toward(glow,eggs,dt*.6)
	var stirs := depth(point)/DEEP
	_stirred = move_toward(_stirred,stirs,dt*2.0)
	if _stirred>0:
		water.material_override.set_shader_parameter("wader",Vector4(point.x-centre.x,centre.y-point.y,_stirred,0))
	var now := Vector2(glow,Moonglow.dark)
	if (now-_told).abs()<Vector2(.002,.002) and glow!=0.0 or now==_told:
		return
	_told = now
	var lit := PackedFloat32Array()
	var spots := PackedVector4Array()
	for n in EGGS.size():
		lit.append(woken(n,glow))
		spots.append(Vector4(EGGS[n][0],-EGGS[n][1],lit[n],0))
	water.material_override.set_shader_parameter("bright",smoothstep(.15,1.0,glow))
	water.material_override.set_shader_parameter("night",Moonglow.dark)
	water.material_override.set_shader_parameter("eggs",spots)
	clutch.material_override.set_shader_parameter("lit",lit)
	clutch.material_override.set_shader_parameter("night",Moonglow.dark)
