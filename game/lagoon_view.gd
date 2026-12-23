extends Node3D

# What the lagoon (lagoon.gd) looks like, grey-boxed from primitives (0.40):
# two flat stones that sink when pressed, a spring that glows when a
# Healer touches it and stays lit while the tide is set, foam that stirs
# round the islet when both stones are pressed, and a sandbar with stepping
# stones that rises as the water draws back. Driven only by the state the
# server (or solo game) sends.

const Lagoon = preload("res://lagoon.gd")
const STEPS := 9
const SUNK := 1.75           # how far the shut causeway lies under where it will stand

var land
var stones: Array[MeshInstance3D] = []
var stone_base: Array[float] = []
var spring: MeshInstance3D
var glow: OmniLight3D
var bar: MeshInstance3D
var foam: StandardMaterial3D
var clock := 0.0
var steps: Array[MeshInstance3D] = []
var step_base: Array[float] = []
var surface := 0.0
var shown := [0,0.0,false,false]
var lit := 0.0

func build(map,ground):
	land = ground
	var lagoon := Lagoon.new(map)
	if not lagoon.present():
		return false
	if map.residents.has("moonwright"):
		growing_pool(map.residents.moonwright.at+Vector2(1.75,.5))
	var rock := material(Color("8d8a7e"))
	for at in lagoon.stones:
		var stone := disc(at,1.15,.32,rock)
		stones.append(stone)
		stone_base.append(stone.position.y)
		# A ring of pale pebbles so the stone reads as placed, not natural.
		for k in 8:
			disc(at+Vector2.from_angle(k*TAU/8)*1.55,.16,.12,material(Color("c9c3ae")))
	spring = disc(lagoon.spring,.7,.22,material(Color("6f7f78")))
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(.35,.72,.78,.85)
	water.emission_enabled = true
	water.emission = Color(.2,.6,.7)
	water.emission_energy_multiplier = 0.0
	var well := MeshInstance3D.new()
	well.mesh = CylinderMesh.new()
	well.mesh.top_radius = .42
	well.mesh.bottom_radius = .42
	well.mesh.height = .08
	well.material_override = water
	well.position = Vector3(0,.13,0)
	spring.add_child(well)
	glow = OmniLight3D.new()
	glow.light_color = Color(.55,.95,1.0)
	glow.omni_range = 5.0
	glow.light_energy = 0.0
	glow.position = Vector3(0,1.0,0)
	spring.add_child(glow)
	# The causeway: the concealed way that belongs to the lagoon. Where it
	# crosses water a sandbar lies in the bed, with stepping stones on it, and
	# both rise as the water draws back. The water is clear (0.48), so while
	# the way is shut they are under the bed and not drawn: nobody should be
	# able to find it by looking down.
	for way in map.ways:
		if way.site!=Lagoon.SITE:
			continue
		var wet := []
		for i in 101:
			var p: Vector2 = way.a.lerp(way.b,i/100.0)
			if map.blocked(p):
				wet.append(p)
		if wet.is_empty():
			continue
		var from: Vector2 = wet[0]
		var to: Vector2 = wet[-1]
		var mid: Vector2 = (from+to)*.5
		surface = land.at(mid.x,mid.y).y
		bar = MeshInstance3D.new()
		bar.mesh = BoxMesh.new()
		bar.mesh.size = Vector3(way.r*2.2,.4,from.distance_to(to)+1.6)
		bar.material_override = material(Color("c9b48a"))
		bar.visible = false
		bar.position = Vector3(mid.x,surface-SUNK,-mid.y)
		bar.rotation.y = atan2(-(to.x-from.x),(to.y-from.y))
		add_child(bar)
		for i in STEPS:
			var p: Vector2 = from.lerp(to,(i+.5)/STEPS)
			var step := disc(p,.55,.25,rock)
			step.visible = false
			steps.append(step)
			step_base.append(step.position.y)
		# A ring of foam round the islet stirs when both stones are pressed.
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 6.0
		torus.outer_radius = 6.5
		torus.rings = 48
		ring.mesh = torus
		foam = StandardMaterial3D.new()
		foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		foam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		foam.albedo_color = Color(1,1,1,0)
		ring.material_override = foam
		ring.scale = Vector3(1,.06,1)
		var centre: Vector2 = lagoon.centre if lagoon.centre.is_finite() else way.b
		ring.position = land.at(centre.x,centre.y,.02)
		add_child(ring)
	return true

# A shallow spring on the summit. The traveller can wade up to Pip.
func growing_pool(at: Vector2):
	var rim := material(Color("655766"))
	var pale := material(Color("ad9e91"))
	var water := material(Color("2197ac"))
	water.emission_enabled = true
	water.emission = Color("0d6466")
	water.emission_energy_multiplier = .48
	var basin := disc(at,1.52,.18,rim)
	var level := basin.position.y+.115
	var surface := disc(at,1.38,.04,water)
	surface.position.y = level
	for i in 19:
		var offset := Vector2.from_angle(i*TAU/19)*1.48
		var rock := disc(at+offset,.27+.07*sin(i*13),.26,pale if i%3 else rim)
		rock.position.y = level-.08+.035*sin(i*5)
		rock.rotation.y = i*.85
	var bright := material(Color("ecfdfc"))
	bright.emission_enabled = true
	bright.emission = Color("a7edff")
	bright.emission_energy_multiplier = 1.1
	for i in 5:
		var p := at+Vector2.from_angle(i*2.4)*(.25+.17*i)
		var ring := disc(p,.24,.01,material(Color("71ded6")))
		ring.position.y = level+.025
		var gem := MeshInstance3D.new()
		var shape := PrismMesh.new()
		shape.size = Vector3(.28,.42,.26)
		gem.mesh = shape
		gem.material_override = bright
		gem.position = ring.position+Vector3.UP*.15
		gem.rotation = Vector3(.14,i*.9,.25*sin(i))
		add_child(gem)

func material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = .95
	return m

func disc(at: Vector2,radius: float,height: float,paint: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius*1.08
	mesh.height = height
	mesh.radial_segments = 14
	item.mesh = mesh
	item.material_override = paint
	item.position = land.at(at.x,at.y,height*.5-.04)
	add_child(item)
	return item

# state: [held bits, level 0 high .. 1 low, open, set] (lagoon.gd state()).
func show_state(state: Array,dt: float):
	if state.size()==4:
		shown = state
	var held: int = shown[0]
	var level: float = shown[1]
	for i in stones.size():
		var down := .2 if held&(1<<i) else 0.0
		stones[i].position.y = move_toward(stones[i].position.y,stone_base[i]-down,dt*.8)
	var want := 1.0 if shown[3] else (.7 if held&4 else 0.0)
	lit = move_toward(lit,want,dt*1.5)
	glow.light_energy = lit*2.2
	spring.get_child(0).material_override.emission_energy_multiplier = lit*2.0
	clock += dt
	if bar:
		# Bared by the water drawing back: the sandbar and stones rise.
		bar.visible = level>.001
		bar.position.y = surface-.02-(1.0-level)*SUNK
		for i in steps.size():
			steps[i].visible = level>.001
			steps[i].position.y = step_base[i]+.02-(1.0-level)*SUNK
		var stir := 0.0
		if held&3==3 or shown[2]:
			stir = .35+.25*sin(clock*3.0)
		foam.albedo_color.a = move_toward(foam.albedo_color.a,stir,dt*.8)
