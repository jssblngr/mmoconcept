extends Node3D

# What moves and shines at the lighthouse (0.62): the glass, the lamp at night
# and its two beams, the light it lets in by day, and the whole tower from so
# far away that its tile isn't there. Client only. It shows what lighthouse.gd
# says and decides nothing.

const Tone = preload("res://tone.gd")
const Lighthouse = preload("res://world/pieces/lighthouse.gd")
const Sunglass = preload("res://sunglass.gd")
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
# By day: what the glass is doing (sunglass.gd state), from the server or the
# solo game, or nothing while nobody is at it.
var glass_state := []
var shaft: MeshInstance3D    # sunlight coming down through the floors
var pool: MeshInstance3D     # and where it lies in the hall
var gleam: MeshInstance3D    # on the brass ring round the glass
var finger: MeshInstance3D   # and the light that makes it, from the glass
var warmth: OmniLight3D
var strength := 0.0
var aim := 180.0
var heat := 0.0
var flash := 0.0
var _along := 0.0
var _gleam := -1.0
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
	build_day()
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
		maker.rod(Vector3(s*1.28,0,0),Vector3(s*1.42,0,0),.09,.09,Lighthouse.BRASS_)
	var hoop := MeshInstance3D.new()
	hoop.mesh = maker.finish_mesh()
	hoop.material_override = Lighthouse.skin()
	tilted.add_child(hoop)
	maker.begin(8)
	for s in [-1,1]:
		maker.rod(Vector3(s*1.42,.10,0),Vector3(s*1.42,-.75,0),.07,.08,Lighthouse.IRON)
		maker.rod(Vector3(s*1.42,-.75,0),Vector3(s*.95,-1.22,0),.08,.09,Lighthouse.IRON)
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
	look.set_shader_parameter("tint",Tone.ink(Color("ffe0a0")))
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

# The day's side of it. All of it is light on light, so that it costs little:
# one lamp without shadows, and only while somebody is at the glass.
func build_day():
	shaft = MeshInstance3D.new()
	shaft.name = "Shaft"
	shaft.mesh = cone(.62,.50,1.0)
	var air := ShaderMaterial.new()
	air.shader = preload("res://art/beam.gdshader")
	air.render_priority = 2
	air.set_shader_parameter("tint",Tone.ink(Color("ffd894")))
	shaft.material_override = air
	pool = patch(.95,1.0)
	pool.name = "Pool"
	gleam = arc(2.22,3.20,13.0)
	finger = MeshInstance3D.new()
	finger.name = "Finger"
	finger.mesh = cone(.10,.42,1.0)
	finger.material_override = air.duplicate()
	gleam.name = "Gleam"
	gleam.position.y = Lighthouse.RISE*Lighthouse.GALLERY+.035
	warmth = OmniLight3D.new()
	warmth.name = "Warmth"
	warmth.light_color = Color("ffd08a")
	warmth.omni_range = 6.5
	warmth.shadow_enabled = false
	warmth.position.y = 1.3
	for node in [shaft,pool,gleam,finger,warmth]:
		node.visible = false
		if node is GeometryInstance3D:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

func shining(rings: float) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = preload("res://art/sunspot.gdshader")
	out.set_shader_parameter("rings",rings)
	out.render_priority = 1
	return out

func patch(r: float,rings: float) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[-1,-1],[1,1],[1,-1],[-1,-1],[-1,1],[1,1]]:
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(q[0],q[1]))
		st.add_vertex(Vector3(q[0]*r,0,q[1]*r))
	out.mesh = st.commit()
	out.material_override = shining(rings)
	return out

# A piece of a ring, to the north, half as many degrees to each side.
func arc(r0: float,r1: float,wide: float) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var a := lerpf(-1.0,1.0,i/10.0)
		var b := lerpf(-1.0,1.0,(i+1)/10.0)
		for q in [[a,0],[a,1],[b,1],[a,0],[b,1],[b,0]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(q[0],q[1]*1.2-.6))
			st.add_vertex(Lighthouse.spot(q[0]*wide,r1 if q[1] else r0))
	out.mesh = st.commit()
	out.material_override = shining(0.0)
	return out

# Where the light lies in the hall now, from the middle of the tower.
func light_at() -> Vector2:
	return Sunglass.cast_at(_along,aim,_gleam if _gleam>=0 else aim)

# How far along whatever is being lit in the hall is, 0 when nothing is, and
# where that is in the world. The warm spot hums then (audio/soundscape.gd).
func being_lit() -> float:
	return maxf(glass_state[4],glass_state[5]) if glass_state.size()==6 else 0.0

func spot_place() -> Vector3:
	var at := light_at()
	return Vector3(centre.x+at.x,base+.2,-centre.y-at.y)

func by_day(dt: float,there: bool,within: bool):
	var told := glass_state.size()==6
	strength = move_toward(strength,glass_state[0] if told else 0.0,dt*1.6)
	heat = move_toward(heat,glass_state[4] if told else 0.0,dt*.6)
	flash = maxf(glass_state[5] if told else 0.0,flash-dt*.4)
	if told:
		_along = lerpf(_along,glass_state[3],1.0-exp(-dt*8.0)) if absf(_along-glass_state[3])<.2 else glass_state[3]
		aim = Sunglass.go_round(aim,glass_state[1],maxf(20.0,Sunglass.off(aim,glass_state[1])*6.0)*dt)
		_gleam = glass_state[2]
	else:
		# Nobody at it: left to itself, and the Sun on the ring all the same.
		aim = Sunglass.go_round(aim,180.0,8.0*dt)
		var up: bool = coast.clock.hour>=Sunglass.FROM and coast.clock.hour<=Sunglass.UNTIL
		_gleam = clampf(Sunglass.azimuth(coast.clock.hour),Sunglass.AWAY[0],Sunglass.AWAY[1]) if up else -1.0
	var clear := 1.0-Sunglass.hidden(coast.weather,centre) if _gleam>=0 else 0.0
	gleam.visible = there and clear>.05
	finger.visible = gleam.visible
	if gleam.visible:
		gleam.rotation.y = -deg_to_rad(_gleam)
		gleam.material_override.set_shader_parameter("strength",clear*(2.1+.3*sin(_time*2.1)))
		gleam.material_override.set_shader_parameter("heat",heat)
		var falls := Lighthouse.spot(_gleam,2.71,gleam.position.y)
		var glint := Lighthouse.spot(_gleam,1.15,LAMP+.15)
		finger.transform = Transform3D(Basis.looking_at((falls-glint).normalized()),glint)
		finger.scale = Vector3(1,1,falls.distance_to(glint)*1.06)
		finger.material_override.set_shader_parameter("strength",clear*(.9+.8*strength))
	var level: int = coast.motion.storey
	var seen := within and not there and strength>.01
	shaft.visible = seen
	pool.visible = seen and level==0
	warmth.visible = pool.visible
	if seen:
		var at := light_at()
		var foot := Vector3(at.x,.04,-at.y)
		# Down the well from as high as can be seen. In the hall the floors
		# above are lifted off, and the light fades out over the traveller.
		var top := Vector3(0,Lighthouse.RISE*minf(level+1.75,Lighthouse.GALLERY),0)
		var from := foot.lerp(Vector3(0,Lighthouse.RISE*Lighthouse.GALLERY,0),top.y/(Lighthouse.RISE*Lighthouse.GALLERY))
		shaft.transform = Transform3D(Basis.looking_at((from-foot).normalized(),Vector3.RIGHT),foot)
		shaft.scale = Vector3(1,1,from.distance_to(foot))
		shaft.material_override.set_shader_parameter("strength",strength*(1.15+1.4*flash))
		pool.position = foot
		pool.material_override.set_shader_parameter("strength",strength*(1.0+1.2*flash))
		pool.material_override.set_shader_parameter("heat",heat)
		warmth.position = foot+Vector3.UP*1.3
		warmth.light_energy = strength*(.22+.55*heat+2.0*flash)
	lens.set_shader_parameter("sun",maxf(strength,flash))
	glass.rotation.y = -deg_to_rad(aim-180.0)
	glass.get_node("Tilt").rotation.x = deg_to_rad(lerpf(24.0,46.0,strength))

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
	by_day(dt,there,within)
	# A coal has just been lit: the whole glass flares, for all the bay to see.
	if flash>.01:
		halo.visible = not there
		halo.material_override.set_shader_parameter("dark",maxf(glare,flash))
	if tower.visible:
		tower.material_override.set_shader_parameter("lit",dark)
