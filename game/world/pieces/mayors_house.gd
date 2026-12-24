@tool
extends "res://world/pieces/stacked.gd"

# The west stair climbs north from the hall. The east stair descends
# north to the cellar. All three rooms share the same exterior walls.
const HALF := Vector2(6,7)
const DOOR := 1.35
const UPPER := 3.2
const EDGE := -2.5
const RUN := 5.0
const FLIGHT := 2.6
const INNER := HALF.x-FLIGHT
const OAK := "71452d"
const TRIM := "402922"
const WALL := "e2bd88"
const BRASS := "efb652"
const TEAL := "276567"
const STONE := "847267"

func floor_plan() -> Dictionary:
	var x := HALF.x-FLIGHT*.5
	# Flights [lower level, foot E/N, head E/N, width].
	# Walls [level, start E/N, end E/N, radius] include solid furniture.
	return {"half":[HALF.x,HALF.y],"rise":UPPER,"bottom":-1,"top":1,
		"stairs":[[0,-x,EDGE,-x,EDGE+RUN,FLIGHT],[-1,x,EDGE+RUN,x,EDGE,FLIGHT]],
		"walls":[[1,-1.15,4.2,1.15,4.2,.65],[1,-4.8,6.76,4.8,6.76,.29],
			[0,-2.25,4.3,-.65,4.3,.4],[0,.65,4.3,2.25,4.3,.4],
			[-1,-5.4,-1.75,-5.4,2.25,.52],[-1,-2.4,6.3,2.4,6.3,.56]]}

func ramps() -> Array:
	return [[Transform3D(Basis.IDENTITY,Vector3(0,-.16,HALF.y+.7)),Vector3(DOOR,.7,.16)]]

func automatic() -> Array:
	var out := []
	row(out,Vector2(-HALF.x,-HALF.y),Vector2(HALF.x,-HALF.y))
	for side in [-1,1]:
		var x: float = side*HALF.x
		row(out,Vector2(x,-HALF.y),Vector2(x,HALF.y))
		row(out,Vector2(x,HALF.y),Vector2(side*DOOR,HALF.y))
	return out

func on_porch(local: Vector3,margin: float) -> bool:
	return absf(local.x)<2+margin and local.z>0 and local.z<9.4+margin

func _ready():
	$Model.mesh = exterior()
	# Inside, the garden is hidden. From the cellar it looked as if the house slid.
	doors = [[Vector2(-DOOR,HALF.y),Vector2(DOOR,HALF.y)]]
	low = 3.9
	lintel = 2.75
	bar = .055
	thick = Vector3(.2,.2,6.6)
	prepare_levels(HALF,10.7,UPPER)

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

func build_level(level: int) -> ArrayMesh:
	start_mesh()
	var y := UPPER*level
	var cellar := level<0
	var tone := "736963" if cellar else WALL
	var wood := ["a97249","b07c53","9c6540"] if not cellar else ["675751","786860","837166"]
	# Omit only the well to the floor below. An upward flight sits on
	# this floor. At the landing the same steps meet the floor above.
	for i in 56:
		var z := 6.875-i*.25
		var hole := level>=0 and absf(z)<RUN*.5
		var x := (1 if level==1 else -1)*FLIGHT*.5 if hole else 0.0
		var w := HALF.x*2-(FLIGHT if hole else 0.0)
		box(x,y-.11,z,w,.21,.25,TRIM)
		box(x,y-.023,z,w,.046,.244,wood[i%3])
		if hole:
			box((1 if level==0 else -1)*(HALF.x-FLIGHT*.5),y-UPPER-.08,z,FLIGHT,.15,.25,TRIM)
	if level!=1:
		stairs(-1 if level==0 else 1,y)
	if level!=-1:
		downstairs(-1 if level==1 else 1,y)
	# Low walls on the camera side. The street door exists only at grade.
	for side in [-1,1]:
		var gap := DOOR if level==0 else 0.0
		var end_x: float = side*(HALF.x+gap)*.5
		box(end_x,y+.24,7,HALF.x-gap,.48,.22,tone)
		box(end_x,y+.5,7,HALF.x-gap,.1,.26,TRIM)
		var h := 2.32 if cellar and side<0 else .52
		box(side*6,y+h*.5,0,.22,h,14,tone)
		box(side*6,y+h+.03,0,.28,.12,14,OAK)
		for z in [-7,-2.5,2.5,7]:
			box(side*6,y+.32,z,.27,.64,.29,TRIM)
	if level==1:
		lower_exterior()
		study()
		box(0,y+.013,-2,5.7,.025,4.7,"7f3332")
		for side in [-1,1]:
			box(2.64*side,y+.03,-2,.06,.014,4.48,BRASS)
			box(2.4*side,y+.03,-2,.035,.014,4.48,BRASS)
		compass(y+.05,-2)
	else:
		box(0,y+1.16,-7,12,2.32,.22,tone)
		box(0,y+2.36,-7,12.16,.15,.26,TRIM)
		for x in [-5.9,-3,3,5.9]:
			box(x,y+1.19,-6.88,.19,2.38,.2,TRIM)
		if cellar:
			storeroom(y)
		else:
			porch()
			hall()
	return finish_mesh()

# Keep the street-facing walls below the study so it reads as upstairs.
func lower_exterior():
	porch()
	box(0,1.44,6.97,12,3.32,.17,WALL)
	box(0,1.39,7.08,2.7,2.84,.1,"231916")
	box(0,2.86,7.15,3.2,.22,.36,TRIM)
	for side in [-1,1]:
		box(side*5.98,1.44,0,.17,3.32,14,WALL)
		box(side*5.99,1.52,7,.25,3.23,.25,TRIM)
		box(side*1.42,1.49,7.09,.22,3,.22,TRIM)
		box(side*.98,1.38,7.18,.74,2.76,.12,TEAL)
		window(side*4,1.65,7.11,0)
		for z in [-5.25,-1.75,1.75,5.25]:
			window(side*6.1,1.65,z,side*PI/2)

func compass(y: float,z: float):
	for i in 8:
		var turn := Basis(Vector3.UP,PI*i/4)
		var d := turn*Vector3.BACK
		var length := 1.36 if i%2==0 else .92
		box(d.x*length*.5,y,z+d.z*length*.5,.13,.02,length,BRASS,turn)
		box(d.x*length,y+.01,z+d.z*length,.21,.02,.21,"ffe3ac",turn*Basis(Vector3.UP,.785))
	box(0,y+.03,z,.65,.04,.65,"fff1c0",Basis(Vector3.UP,.785))
	box(0,y+.06,z,.34,.025,.34,TEAL,Basis(Vector3.UP,.785))

func hall():
	# Village charter and two benches, with a path behind them.
	box(0,1.3,-6.8,3.2,1.9,.12,OAK)
	box(0,1.3,-6.72,2.89,1.66,.07,"ffe1a2")
	for i in 5:
		box(-.22,1.79-i*.21,-6.67,1.6+.29*(i%2),.055,.03,"966439")
	box(.98,.88,-6.66,.34,.34,.04,"993931",Basis(Vector3.BACK,.78))
	# Pale thresholds mark the two open mouths of the stairwells.
	for side in [-1,1]:
		box(side*4.7,.018,3.32,2.23,.036,1.57,TEAL if side<0 else "893e33")
		for edge in [-1,1]:
			box(side*4.7+.96*edge,.041,3.32,.055,.015,1.55,BRASS)
			for i in 2:
				box(side*4.7+.21*edge,.041,3.04+.5*i,.6,.014,.08,BRASS,Basis(Vector3.UP,-edge*.62))
	box(0,.012,1.8,2.48,.024,10.38,TEAL)
	for side in [-1,1]:
		box(side*1.45,.44,-4.3,2.22,.13,.71,OAK)
		for leg in [-.77,.77]:
			box(side*1.45+leg,.2,-4.3,.18,.4,.58,TRIM)
		box(side*1.09,.03,1.8,.07,.015,10.32,BRASS)
		for i in 7:
			box(side*.21,.032,-2.65+1.42*i,.62,.015,.1,BRASS,Basis(Vector3.UP,side*.64))

# At north-up and close zoom the camera can see the inside of the
# near retaining walls. Draw their inner faces only, so an outside
# camera can still look over the low cutaway.
func retaining_wall(a: Vector3,b: Vector3):
	var up := Vector3.UP*2.34
	batch.set_color(Color("544c49"))
	batch.set_normal((b-a).cross(up).normalized())
	for v in [a,b+up,b,a,a+up,b+up]:
		batch.add_vertex(v)

func storeroom(y: float):
	retaining_wall(Vector3(6,y,-7),Vector3(6,y,7))
	retaining_wall(Vector3(6,y,7),Vector3(-6,y,7))
	# Stone cellar, rows of banded crates and a stack of sealed records.
	for i in 5:
		var z := -1.98+i*.92
		for j in 1+i%2:
			var h := y+.43+j*.86
			box(-5.31,h,z,1.03,.85,.86,OAK)
			for band in [-.29,.29]:
				box(-5.31,h,z+band,1.08,.89,.08,TRIM)
			box(-4.78,h,z,.04,.21,.24,BRASS)
	for i in 5:
		var x := (i-2)*1.15
		box(x,y+.58,-6.29,1.09,1.16,1.09,"663e2c")
		for h in [.2,.87,1.14]:
			box(x,y+h,-6.29,1.13,.085,1.13,TRIM)
		box(x,y+.61,-5.73,.48,.29,.035,"f1d196")
	for x in [-4,4]:
		box(x,y+1.45,-6.7,.5,.85,.4,TRIM)
		box(x,y+1.45,-6.64,.42,.62,.45,"ffb949")
	for i in 3:
		box(0,y+.012,-3+i*3,2.7,.024,2.4,"4c5554")
		for side in [-1,1]:
			box(side*1.15,y+.029,-3+i*3,.06,.014,2.32,"af8946")

# side -1 is the west flight, which rises north. The east one rises south.
func stairs(side: int,y: float):
	var x := side*(HALF.x-FLIGHT*.5)
	for i in 16:
		var t := (i+.5)/16
		var h := UPPER*t
		var z := side*RUN*(t-.5)
		box(x,y+(h-.07)*.5,z,FLIGHT,h+.07,RUN/16,OAK)
		box(x,y+h-.04,z,FLIGHT,.08,RUN/16+.04,"d2975d")
		if side>0:
			box(x,y+h+.008,z-RUN/32+.02,FLIGHT-.2,.016,.055,"ffe9a5")
		if i%4==0:
			box(side*INNER,y+h+.37,z,.13,.85,.13,TRIM)
	for edge in [INNER,HALF.x]:
		var pitch := Basis(Vector3.RIGHT,-side*atan(UPPER/RUN))
		box(side*edge,y+UPPER*.5+.83,0,.14,.14,Vector2(RUN,UPPER).length(),OAK,pitch)
		for i in 2:
			post(side*edge,y+i*UPPER,side*RUN*(i-.5))

func post(x: float,y: float,z: float):
	box(x,y+.44,z,.21,.96,.21,TRIM)
	box(x,y+.98,z,.25,.16,.25,BRASS)

func downstairs(side: int,y: float):
	# Retain the sloping treads in the well when viewing from above.
	stairs(side,y-UPPER)
	var x := side*(HALF.x-FLIGHT*.5)
	var z := -side*RUN*.5
	if side>0:
		for i in 3:
			var tread := -1.85+i*1.25
			var h := y+UPPER*(tread/RUN-.5)+.54
			box(INNER+.17,h,tread,.22,.38,.29,"ffe9a5")
	box(x,y-UPPER*.5,z,FLIGHT,UPPER,.12,TRIM)
	box(side*INNER,y-UPPER*.5,0,.1,UPPER,RUN,TRIM)
	for h in [.13,.8]:
		box(x,y+h,z,FLIGHT,.1,.13,OAK)
		box(side*INNER,y+h,0,.13,.1,RUN,OAK)
	for i in 8:
		box(side*INNER,y+.42,(i-3.5)*RUN/8,.09,.8,.09,TRIM)
	for i in 4:
		box(x+(i-1.5)*.6,y+.42,z,.09,.8,.09,TRIM)
	post(side*INNER,y,z)
	post(side*HALF.x,y,z)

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
