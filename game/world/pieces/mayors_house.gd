@tool
extends "res://world/pieces/walk_in.gd"

# Local +z is south, toward the green. Two flights flank the public hall.
# The upstairs map room sits over closed archives. Each point has one
# walkable height, including along the two continuous stair slopes.
const HALF := Vector2(6,7)
const DOOR := 1.35
const UPPER := 3.2
const EDGE := -1.5
const RUN := 5.0
const FLIGHT := 2.6
const INNER := HALF.x-FLIGHT
const OAK := "71452d"
const TRIM := "402922"
const WALL := "e2bd88"
const BRASS := "efb652"
const TEAL := "276567"
const STONE := "847267"

func surface_at(x: float,y: float,z: float,w: float,d: float,rise:=0.0) -> Array:
	return [Transform3D(Basis.IDENTITY,Vector3(x,y,z)),Vector3(w*.5,d*.5,rise)]

func ramps() -> Array:
	var out := [
		surface_at(0,-.16,HALF.y+.7,DOOR*2,1.4,.16),
		surface_at(0,UPPER,(EDGE-HALF.y)*.5,HALF.x*2,HALF.y+EDGE),
		surface_at(0,0,EDGE+RUN*.5,INNER*2,RUN),
		surface_at(0,0,(HALF.y+EDGE+RUN)*.5,HALF.x*2,HALF.y-EDGE-RUN),
	]
	for side in [-1,1]:
		out.append(surface_at(side*(HALF.x-FLIGHT*.5),0,EDGE+RUN*.5,FLIGHT,RUN,UPPER))
	return out

func automatic() -> Array:
	var out := []
	row(out,Vector2(-HALF.x,-HALF.y),Vector2(HALF.x,-HALF.y))
	row(out,Vector2(-INNER,EDGE),Vector2(INNER,EDGE))
	for side in [-1,1]:
		var x: float = side*HALF.x
		row(out,Vector2(x,-HALF.y),Vector2(x,HALF.y))
		row(out,Vector2(x,HALF.y),Vector2(side*DOOR,HALF.y))
		row(out,Vector2(side*INNER,EDGE),Vector2(side*INNER,EDGE+RUN))
	# Map table and bookcases.
	row(out,Vector2(-1.15,-4.2),Vector2(1.15,-4.2),.65)
	row(out,Vector2(-4.8,-6.76),Vector2(4.8,-6.76),.29)
	return out

func on_porch(local: Vector3,margin: float) -> bool:
	return absf(local.x)<2+margin and local.z>0 and local.z<9.4+margin

func _ready():
	$Model.mesh = exterior()
	prepare(HALF,10.7)
	if room:
		var sight := ShaderMaterial.new()
		sight.shader = preload("res://world/pieces/interior.gdshader")
		room.material_override = sight

func _process(dt: float):
	super(dt)
	if room and room.visible and room.material_override:
		var p: Vector2 = stream.focus()
		room.material_override.set_shader_parameter("feet",Vector3(p.x,stream.map.height(p),-p.y))

func porch():
	for i in 3:
		box(0,-.23-i*.054,7.23+i*.46,DOOR*2,.4,.46,STONE)

# Timber frame, leaded windows and a tiled roof with a small front gable.
func exterior() -> ArrayMesh:
	start_mesh()
	box(0,-.24,0,12.35,.65,14.35,STONE)
	porch()
	box(0,3.2,0,11.96,6.4,13.96,WALL)
	for y in [.35,UPPER,6.3]:
		box(0,y,0,12.26,.26,14.26,TRIM)
	for side in [-1,1]:
		for x in [-6,-2,2,6]:
			box(x,3.25,side*7,.24,6.5,.25,OAK)
		for z in [-3.5,0,3.5]:
			box(6*side,3.25,z,.25,6.5,.24,OAK)
		for y in [1.8,4.8]:
			window(side*4,y,7.04,0)
			window(side*4,y,-7.04,PI)
			for z in [-5.25,-1.75,1.75,5.25]:
				window(side*6.04,y,z,side*PI/2)
		# Two sloping planes with staggered courses and an oak verge.
		var tilt := Basis(Vector3.BACK,-side*.5)
		for i in 13:
			var x := .26+i*.52
			box(side*x,10.01-x*tan(.5),0,.66,.23,15.3,["694333","7e5039","774832"][i%3],tilt)
		for end in [-1,1]:
			box(side*3.35,8.1,end*7.65,7.8,.26,.19,TRIM,tilt)
		box(side*6.64,6.21,0,.24,.36,15.5,TRIM)
		box(side*1.4,1.45,7.13,.24,2.9,.32,TRIM)
		box(side*.93,1.38,7.22,.74,2.76,.12,TEAL)
		box(side*1.8,2.18,7.18,.26,.52,.32,BRASS)
		box(side*1.06,3.12,7.71,2.55,.24,1.94,OAK,tilt)
	for i in 23:
		var x := (i-11)*.5
		var h := 3.55-absf(x)*tan(.5)
		box(x,6.4+h*.5,0,.5,h,14,OAK if i%4==3 else WALL)
	box(0,10.11,0,.38,.32,15.6,TRIM)
	box(-3.8,8.94,-3.4,1.18,3.4,1.32,STONE)
	box(-3.8,10.54,-3.4,1.41,.3,1.56,TRIM)
	box(0,1.42,7.04,2.7,2.85,.1,"231916")
	box(0,2.82,7.15,3.2,.22,.36,TRIM)
	window(0,5,7.04,0)
	return finish_mesh()

func window(x: float,y: float,z: float,angle: float):
	var turn := Basis(Vector3.UP,angle)
	box(x,y,z,1.55,1.8,.15,TRIM,turn)
	box(x,y,z,1.27,1.52,.19,"e9ae60",turn)
	box(x,y,z,.11,1.6,.22,OAK,turn)
	box(x,y+.16,z,1.4,.11,.22,OAK,turn)
	box(x,y-.91,z,1.82,.14,.42,OAK,turn)

func interior() -> ArrayMesh:
	start_mesh()
	porch()
	box(0,-.32,0,12.25,.5,14.25,STONE)
	box(0,UPPER*.5-.08,-4.25,12,UPPER,5.5,TRIM)
	for i in 56:
		var z := 6.875-i*.25
		var y := UPPER if z<EDGE else 0.0
		box(0,y-.05,z,12,.1,.246,["a97249","b07c53","9c6540"][i%3])
	# The closed archive wall and gallery balustrade.
	box(0,1.56,EDGE+.03,INNER*2,3.12,.12,WALL)
	for i in range(-5,6):
		box(i*.62,UPPER+.4,EDGE,.09,.8,.1,OAK)
	for h in [UPPER,UPPER+.82]:
		box(0,h,EDGE,INNER*2,.14,.2,TRIM)
	for side in [-1,1]:
		box(side*3.68,.24,7,4.65,.48,.22,WALL)
		box(side*3.68,.5,7,4.7,.1,.26,TRIM)
		box(side*6,UPPER+.27,-4.25,.22,.54,5.5,WALL)
		box(side*6,UPPER+.57,-4.25,.28,.1,5.5,OAK)
		box(side*6,.25,2.75,.22,.5,8.5,WALL)
		box(side*6,.54,2.75,.28,.1,8.5,OAK)
		box(side*2.75,1.6,EDGE+.1,.22,3.2,.2,OAK)
		stairs(side)
	# A pinned charter above the sea-green entry runner.
	box(0,1.72,EDGE+.12,3.2,1.92,.09,OAK)
	box(0,1.72,EDGE+.19,2.89,1.66,.07,"ffe1a2")
	for i in 5:
		box(-.22,2.19-i*.21,EDGE+.24,1.6+.29*(i%2),.055,.03,"966439")
	box(.98,1.22,EDGE+.25,.34,.34,.04,"993931",Basis(Vector3.BACK,.78))
	box(0,.012,2.82,2.48,.024,8.32,TEAL)
	for side in [-1,1]:
		box(side*1.09,.03,2.82,.07,.015,8.24,BRASS)
		for i in 5:
			box(side*.21,.032,.1+1.42*i,.62,.015,.1,BRASS,Basis(Vector3.UP,side*.64))
	study()
	return finish_mesh()

func stairs(side: int):
	var x := side*(HALF.x-FLIGHT*.5)
	var pitch := atan(UPPER/RUN)
	for i in 16:
		var fraction := (i+.5)/16
		var top := UPPER*fraction
		var z := EDGE+RUN*(1-fraction)
		box(x,(top-.07)*.5,z,FLIGHT,top+.07,RUN/16,OAK)
		box(x,top-.04,z,FLIGHT,.08,RUN/16+.04,"d2975d")
		if i%4==0:
			box(side*INNER,top+.37,z,.13,.85,.13,TRIM)
	for edge in [INNER,HALF.x]:
		box(side*edge,UPPER*.5+.83,EDGE+RUN*.5,.14,.14,Vector2(RUN,UPPER).length(),OAK,Basis(Vector3.RIGHT,pitch))
		for i in 2:
			var y := i*UPPER
			var z := EDGE+(1-i)*RUN
			box(side*edge,y+.44,z,.21,.96,.21,TRIM)
			box(side*edge,y+.98,z,.25,.16,.25,BRASS)

func study():
	box(0,UPPER+.98,-6.96,12.16,1.96,.2,WALL)
	box(0,UPPER+1.99,-6.96,12.28,.14,.28,OAK)
	for h in [0,.6,1.2,1.8]:
		box(0,UPPER+h,-6.68,9.9,.09,.53,TRIM)
	for i in range(-3,4):
		box(i*1.64,UPPER+.91,-6.68,.11,1.82,.53,TRIM)
	for i in 3:
		for j in 48:
			if (j+i*7)%8==0:
				continue
			var h := .29+.062*((i+j*7)%4)
			var colour: String = [TEAL,"883c32","b78040","456261","613444"][(j+i*2)%5]
			box((j-23.5)*.205,UPPER+.05+i*.6+h*.5,-6.65,.18,h,.34,colour)
	box(0,UPPER+.01,-4.2,4.8,.02,3.83,"944438")
	for side in [-1,1]:
		box(side*1.24,UPPER+.42,-4.2,.22,.84,1.25,TRIM)
	box(0,UPPER+.89,-4.2,3.5,.16,1.56,OAK)
	box(0,UPPER+.99,-4.2,2.28,.04,1.23,"ffe0a0")
	for i in 7:
		box(-.12+sin(i)*.26,UPPER+1.02,-4.68+i*.16,.27,.02,.16,"55918c")
	for side in [-1,1]:
		box(side*1.43,UPPER+1.11,-4.2,.18,.28,.18,BRASS)
