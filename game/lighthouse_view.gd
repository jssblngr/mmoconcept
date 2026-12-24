extends Node3D

# What moves and shines at the lighthouse (0.61): the glass, the lamp at night
# and its two beams, the light it lets in by day, and the whole tower from so
# far away that its tile isn't there. Client only. It shows what lighthouse.gd
# says and decides nothing.

const Lighthouse = preload("res://world/pieces/lighthouse.gd")
const SITE := "lighthouse"
const LAMP := Lighthouse.RISE*Lighthouse.GALLERY+2.35      # how high the glass is
const ROUND := 26.0          # seconds for a beam to come round again
const LONG := 260.0          # metres of beam to be seen
const DUSK := .35            # how dark it is when the lamp is lit

var coast
var centre := Vector2.INF
var base := 0.0
var tower: MeshInstance3D    # as seen from afar
var glass: Node3D
var lens: ShaderMaterial
var halo: MeshInstance3D
var beams: Node3D
var beam_look: ShaderMaterial
var lit := 0.0               # the lamp, 0 to 1
var _time := 0.0

func build(owner_) -> bool:
	coast = owner_
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var map = coast.motion.map
	for s in map.sites:
		if s.site==SITE:
			centre = s.at
	if not centre.is_finite():
		return false
	var plan = map.building_at(centre)
	base = plan.base if plan else map.height(centre)
	position = Vector3(centre.x,base,-centre.y)
	tower = MeshInstance3D.new()
	tower.name = "Tower"
	tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tower.visible = false
	add_child(tower)
	build_glass()
	build_light()
	if coast.stream:
		coast.stream.coverage_changed.connect(stand_in)
		stand_in()
	return true

# Its own tile draws the tower when it is there.
func stand_in():
	var here: bool = coast.stream.shown.has(coast.stream.Map.key_at(centre))
	tower.visible = not here
	if tower.visible and not tower.mesh:
		var maker = preload("res://props/buildings/lighthouse.tscn").instantiate()
		tower.mesh = maker.exterior()
		tower.material_override = Lighthouse.skin()
		maker.free()

# A great lens in a brass hoop, hung in a fork. Any other lighthouse's would
# stand on edge and look out to sea.
func build_glass():
	glass = Node3D.new()
	glass.name = "Glass"
	glass.position.y = LAMP
	add_child(glass)
	lens = ShaderMaterial.new()
	lens.shader = preload("res://art/lens.gdshader")
	var tilted := Node3D.new()
	tilted.name = "Tilt"
	glass.add_child(tilted)
	var disc := MeshInstance3D.new()
	disc.mesh = lens_mesh()
	disc.material_override = lens
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tilted.add_child(disc)
	var maker = preload("res://props/buildings/lighthouse.tscn").instantiate()
	maker.begin(7)
	maker.loop(1.28,0,.075,Lighthouse.BRASS_,Lighthouse.METAL,28)
	for s in [-1,1]:
		maker.bar(Vector3(s*1.28,0,0),Vector3(s*1.42,0,0),.09,.09,Lighthouse.BRASS_)
	var hoop := MeshInstance3D.new()
	hoop.mesh = maker.finish_mesh()
	hoop.material_override = Lighthouse.skin()
	tilted.add_child(hoop)
	maker.begin(8)
	for s in [-1,1]:
		maker.bar(Vector3(s*1.42,.10,0),Vector3(s*1.42,-.75,0),.07,.08,Lighthouse.IRON)
		maker.bar(Vector3(s*1.42,-.75,0),Vector3(s*.95,-1.22,0),.08,.09,Lighthouse.IRON)
	maker.loop(1.05,-1.20,.07,Lighthouse.IRON,Lighthouse.METAL,20)
	var fork := MeshInstance3D.new()
	fork.name = "Fork"
	fork.mesh = maker.finish_mesh()
	fork.material_override = Lighthouse.skin()
	glass.add_child(fork)
	maker.free()

# Rings of glass, each a step thicker than the one outside it.
static func lens_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [0.0,.30,.55,.55,.80,.80,1.03,1.03,1.24]
	var highs := [.34,.30,.20,.30,.17,.25,.12,.18,.04]
	for side in [1.0,-1.0]:
		for k in rings.size()-1:
			for i in 28:
				var a: Vector3 = Vector3(sin(i*TAU/28),0,cos(i*TAU/28))
				var b: Vector3 = Vector3(sin((i+1)*TAU/28),0,cos((i+1)*TAU/28))
				var p := [a*rings[k]+Vector3.UP*highs[k]*side,b*rings[k]+Vector3.UP*highs[k]*side,
					b*rings[k+1]+Vector3.UP*highs[k+1]*side,a*rings[k+1]+Vector3.UP*highs[k+1]*side]
				var n: Vector3 = (p[2]-p[1]).cross(p[0]-p[1])
				if n.length()<1e-6:
					n = (p[3]-p[2]).cross(p[1]-p[2])
				n = n.normalized()*side*signf(n.y*side if absf(n.y)>1e-4 else 1.0)*side
				if n.y*side<0 and absf(n.y)>1e-4:
					n = -n
				for q in ([0,1,2,0,2,3] if side<0 else [0,2,1,0,3,2]):
					st.set_normal(n)
					st.set_uv(Vector2(rings[k if q in [0,1] else k+1]/1.24,float(i+(1 if q in [1,2] else 0))/28))
					st.add_vertex(p[q])
	return st.commit()

func build_light():
	halo = MeshInstance3D.new()
	halo.name = "Halo"
	var dot := QuadMesh.new()
	dot.size = Vector2.ONE
	halo.mesh = dot
	var look := ShaderMaterial.new()
	look.shader = preload("res://art/glint.gdshader")
	look.set_shader_parameter("tint",Color("ffe0a0"))
	look.set_shader_parameter("wide",20.0)
	look.set_shader_parameter("least",.082)
	look.render_priority = 2      # after the sky and its stars
	halo.material_override = look
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.custom_aabb = AABB(Vector3(-60,-60,-60),Vector3(120,120,120))
	halo.position.y = LAMP
	add_child(halo)
	beams = Node3D.new()
	beams.name = "Beams"
	beams.position.y = LAMP+.2
	add_child(beams)
	beam_look = ShaderMaterial.new()
	beam_look.shader = preload("res://art/beam.gdshader")
	beam_look.render_priority = 2
	for s in [0.0,PI]:
		var beam := MeshInstance3D.new()
		beam.mesh = cone(.75,15.0,LONG)
		beam.material_override = beam_look
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.rotation = Vector3(deg_to_rad(-1.4),s,0)
		beams.add_child(beam)

# Along -z, from near to far. UV.x round it, UV.y along it.
static func cone(near: float,far: float,long: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lean := (far-near)/long
	for j in 6:
		var t := pow(j/6.0,1.6)
		var u := pow((j+1)/6.0,1.6)
		for i in 16:
			for q in [[0,0],[0,1],[1,1],[0,0],[1,1],[1,0]]:
				var a: float = (i+q[1])*TAU/16
				var along: float = u if q[0] else t
				var out := Vector3(cos(a),sin(a),0)
				st.set_normal((out+Vector3(0,0,lean)).normalized())
				st.set_uv(Vector2((i+q[1])/16.0,along))
				st.add_vertex(out*lerpf(near,far,along)+Vector3(0,0,-long*along))
	return st.commit()

func advance(dt: float):
	if not glass:
		return
	_time += dt
	var dark: float = coast.lamps.dark if coast.lamps else 0.0
	lit = move_toward(lit,smoothstep(DUSK,DUSK+.3,dark),dt*.35)
	var within: bool = coast.motion.point.distance_to(centre)<Lighthouse.HALF
	var there: bool = within and coast.motion.storey==Lighthouse.GALLERY
	var down := 0.0
	if there:
		down = Lighthouse.lowered(Lighthouse.GALLERY,coast.motion.point.distance_to(centre))
	# From the rail nothing of the lamp comes between you and the stars.
	var glare := lit*(0.0 if there else 1.0)
	halo.visible = glare>.01
	halo.material_override.set_shader_parameter("dark",glare)
	beams.visible = glare>.01
	beams.rotation.y = -_time*TAU/ROUND
	beam_look.set_shader_parameter("strength",glare)
	lens.set_shader_parameter("lamp",lit)
	lens.set_shader_parameter("lowered",down)
	# In the rooms below, the roof over you is lifted off, and the glass with it.
	glass.visible = down<.98 and (there or not within)
	for node in [glass.get_node("Fork"),glass.get_node("Tilt").get_child(1)]:
		node.material_override.set_shader_parameter("lowered",down)
		if there:
			node.material_override.set_shader_parameter("feet",Vector3(coast.motion.point.x,base+Lighthouse.RISE*Lighthouse.GALLERY,-coast.motion.point.y))
	# Left to itself it looks up, a little to the south.
	glass.rotation.y = 0.0
	glass.get_node("Tilt").rotation.x = deg_to_rad(24.0)
	if tower.visible:
		tower.material_override.set_shader_parameter("lit",dark)
