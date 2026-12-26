extends Node3D

# Development, solo only (daze.gd): a dead spruce that walks. A narrow, crooked,
# broken trunk that leans, with a top torn higher on one side, one long branch for an
# arm and the stump of another, and two roots to walk on. No head. Made in code, once, and only to look at.

const Daylight = preload("res://daylight.gd")
const STRIDE := 1.25          # metres to a pair of steps
static var _made := {}

var trunk := Node3D.new()
var arms := []
var legs := []
var shade: MeshInstance3D
var phase := 0.0
var time := 0.0
var walking := 0.0
var struck := 9.0             # seconds since it was last hit
var speed := 0.0

func _init(seed_:=0):
	if not _made:
		_made = {"trunk":wood(0),"arm":wood(1),"stump":wood(3),"leg":wood(2)}
	time = seed_*1.7
	add_child(trunk)
	trunk.position.y = .62
	piece(trunk,"trunk")
	for side in [-1.0,1.0]:
		var arm := Node3D.new()
		trunk.add_child(arm)
		arm.position = Vector3(.13*side,.98-.10*side,0)
		piece(arm,"arm" if side<0 else "stump").scale.x = side
		arms.append(arm)
		var leg := Node3D.new()
		add_child(leg)
		leg.position = Vector3(.10*side,.72,0)
		piece(leg,"leg").scale.x = side
		legs.append(leg)
	shade = Daylight.footing(self,.95)

func piece(on: Node3D,which: String) -> MeshInstance3D:
	var it := MeshInstance3D.new()
	it.mesh = _made[which]
	var look := ShaderMaterial.new()
	look.shader = load("res://daze/snag.gdshader")
	it.set_surface_override_material(0,look)
	on.add_child(it)
	return it

func mouth() -> Vector3:
	return trunk.to_global(Vector3(.02,1.12,-.18))

func pose(travel: Vector2,dt: float,facing: Vector2):
	time += dt
	struck += dt
	speed = move_toward(speed,travel.length()/dt if dt>0 else 0.0,dt*20)
	walking = move_toward(walking,clampf(speed/1.0,0,1),dt*3)
	phase = fposmod(phase+travel.length()/STRIDE,1.0)
	if not facing.is_zero_approx():
		rotation.y = lerp_angle(rotation.y,-atan2(facing.x,facing.y),.12 if dt>0 else 1.0)
	var step := sin(phase*TAU)
	var hurt := exp(-struck*3.2)*sin(minf(struck*14.0,PI))
	# It rocks from root to root, and creaks a little when it stands.
	trunk.rotation = Vector3(-.10*walking+.03*sin(time*.9)+.55*hurt,.10*step*walking,.12+.09*cos(phase*TAU)*walking+.03*sin(time*.63))
	trunk.position.y = .62+.035*absf(step)*walking
	for i in 2:
		var side := -1.0 if i==0 else 1.0
		legs[i].rotation = Vector3(.62*step*side*walking,0,0)
		arms[i].rotation = Vector3(.10+.24*sin(phase*TAU+PI*i)*walking+.05*sin(time*1.1+i)+.6*hurt,0,.05*sin(time*.8+i*2))

# ---------------------------------------------------------------- the wood

# A bent, tapering length of it round the points of a line: [where, how thick].
static func limb(st: SurfaceTool,line: Array,sides: int,dice: RandomNumberGenerator,broken := false):
	var rings := []
	for i in line.size():
		var at: Vector3 = line[i][0]
		var way: Vector3 = (line[mini(i+1,line.size()-1)][0]-line[maxi(i-1,0)][0]).normalized()
		var out := way.cross(Vector3.FORWARD if absf(way.z)<.9 else Vector3.UP).normalized()
		var up := out.cross(way)
		var ring := []
		for k in sides:
			var a := TAU*k/sides
			# The same ridges all the way up, so that it looks split and not lumpy.
			var ridge := 1.0+.26*sin(a*3.0+1.0)+.14*sin(a*5.0+at.y*1.5)+dice.randf_range(-.07,.07)
			var p: Vector3 = at+(out*cos(a)+up*sin(a))*line[i][1]*ridge
			var torn := 0.0
			if broken and i==line.size()-1:
				p += way*([.16,.02,.10,.0,.20,.04,.01,.13,.03][k%9]+.27*pow(maxf(0.0,-p.x/.13),1.4))
				torn = 1.0
			ring.append([p,Color(torn,clampf((1.0-ridge)*1.6,0,1),0)])
		rings.append(ring)
	for i in rings.size()-1:
		for k in sides:
			var n := (k+1)%sides
			for c in [rings[i][k],rings[i+1][k],rings[i+1][n],rings[i][k],rings[i+1][n],rings[i][n]]:
				st.set_color(c[1])
				st.add_vertex(c[0])
	# The end of it, dark inside where it is broken.
	var last: Array = rings[-1]
	var middle: Vector3 = line[-1][0]-(Vector3.UP*.12 if broken else Vector3.ZERO)
	for k in sides:
		for c in [last[k],[middle,Color(0,1,0)],last[(k+1)%sides]]:
			st.set_color(c[1])
			st.add_vertex(c[0])

static func wood(which: int) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11+which
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match which:
		0:
			limb(st,[[Vector3(0,-.08,0),.135],[Vector3(.03,.14,.01),.10],[Vector3(-.05,.40,.05),.115],[Vector3(-.02,.66,.0),.155],[Vector3(.05,.92,-.05),.165],[Vector3(.03,1.14,-.04),.145],[Vector3(-.01,1.30,0),.12]],9,dice,true)
			# Stubs of old branches.
			for stub in [[Vector3(.10,.30,.02),Vector3(.30,.40,.05)],[Vector3(-.10,.52,.06),Vector3(-.25,.68,.16)],[Vector3(.02,.98,.05),Vector3(.12,1.12,.24)],[Vector3(-.05,.10,.10),Vector3(-.13,.17,.27)]]:
				limb(st,[[stub[0],.035],[stub[0].lerp(stub[1],.6)+Vector3(0,-.02,0),.022],[stub[1],.006]],5,dice)
		1:
			# Out, and then hanging almost to the ground, with twigs along it.
			limb(st,[[Vector3(-.04,.02,0),.070],[Vector3(.16,.02,-.03),.052],[Vector3(.34,-.24,-.07),.040],[Vector3(.40,-.60,-.12),.032],[Vector3(.36,-.94,-.20),.024],[Vector3(.42,-1.20,-.30),.012]],6,dice)
			for twig in [[Vector3(.25,-.11,-.05),Vector3(.44,.02,.02)],[Vector3(.36,-.36,-.09),Vector3(.24,-.56,-.20)],[Vector3(.40,-.58,-.12),Vector3(.58,-.72,-.10)],
					[Vector3(.37,-.90,-.19),Vector3(.24,-1.16,-.32)],[Vector3(.37,-.94,-.20),Vector3(.52,-1.22,-.20)]]:
				limb(st,[[twig[0],.018],[twig[0].lerp(twig[1],.55)+Vector3(.02,.02,0),.012],[twig[1],.003]],4,dice)
		3:
			limb(st,[[Vector3(-.04,-.02,0),.062],[Vector3(.14,.05,-.04),.050],[Vector3(.25,.07,-.07),.044]],6,dice)
			for splinter in [Vector3(.36,.11,-.10),Vector3(.33,.03,-.05),Vector3(.32,.14,-.04)]:
				limb(st,[[Vector3(.23,.07,-.06),.024],[splinter,.004]],4,dice)
		2:
			limb(st,[[Vector3(-.03,.04,0),.105],[Vector3(.05,-.20,-.05),.082],[Vector3(.045,-.44,.02),.062],[Vector3(.06,-.64,-.02),.055],[Vector3(.08,-.70,-.10),.036]],7,dice)
			for tip in [Vector3(.02,-.715,-.33),Vector3(.21,-.715,-.27),Vector3(.15,-.71,.14),Vector3(-.07,-.71,.05)]:
				limb(st,[[Vector3(.065,-.62,-.03),.040],[Vector3(.065,-.66,-.03).lerp(tip,.5),.027],[tip,.005]],5,dice)
	st.generate_normals()
	return st.commit()
