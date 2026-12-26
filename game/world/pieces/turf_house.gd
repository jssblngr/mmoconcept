@tool
extends "res://world/prop.gd"

# SPOILERS (docs/teachers.md). A small low house of whole round logs with moss in
# the gaps, under a turf roof that comes down to a traveller's shoulders. The gable
# with the door and the one window is +z: leave that to the south, where the camera
# sees it (docs/look-review.md), and never turn it to the sunrise. Everything is made here from the few choices below, as one coloured mesh
# and one scatter of grass, so the next one can be longer or wider for no new
# model. The boat that belongs under the eaves is a piece of its own (canoe.gd).

const Forge = preload("res://world/pieces/forge.gd")
const Jetty = preload("res://world/pieces/jetty.gd")
const LOG := Color("a88f70")
const WORN := Color("bfb29d")       # where the weather gets at it
const PALE := Color("d9c39c")       # end grain, and wood that was covered
const DARK := Color("7a6249")
const HOLE := Color("120e0b")
const MOSS := [Color("7c8b3c"),Color("5f7431"),Color("93994a"),Color("4d6230")]
const TURF := [Color("74873a"),Color("8a9544"),Color("61752f")]
const SOIL := Color("6b5238")
const BARK := Color("e6dccb")       # birch bark, laid under the turf to keep the wet out
const STONE := Color("a5a196")
const R := .15                      # half a log
const ROW := R*1.86
const SLOPE := .64
const DEEP := .22                   # of turf
static var _made := {}
static var _green: ShaderMaterial

## Half the width of the gable, and half the length, to the middle of the logs.
@export var half := Vector2(1.8,2.4):
	set(value):
		half = value
		raise_logs()
## Logs to the eaves.
@export_range(4,9) var rows := 5:
	set(value):
		rows = value
		raise_logs()
## How far the roof hangs past the walls.
@export var over := .62:
	set(value):
		over = value
		raise_logs()
## Arms for a boat, on the +x side, which is seen as well.
@export var arms := true:
	set(value):
		arms = value
		raise_logs()
## A paddle leaning by the door.
@export var paddle := false:
	set(value):
		paddle = value
		raise_logs()
## Two nail holes and a paler patch over the door, where a board has been.
@export var board_gone := false:
	set(value):
		board_gone = value
		raise_logs()
@export var number := 1:
	set(value):
		number = value
		raise_logs()

var f
var noise := FastNoiseLite.new()

func automatic() -> Array:
	var out := []
	var r := .42
	for side in [-1,1]:
		row(out,Vector2(-half.x+.2,side*(half.y-.2)),Vector2(half.x-.2,side*(half.y-.2)),r)
		row(out,Vector2(side*(half.x-.2),-half.y+.2),Vector2(side*(half.x-.2),half.y-.2),r)
	if arms:
		row(out,Vector2(half.x+.75,-1.15),Vector2(half.x+.75,1.15),.42)
	return out

func row(out: Array,a: Vector2,b: Vector2,r: float):
	var steps := ceili(a.distance_to(b)/.6)
	for i in steps+1:
		var p := a.lerp(b,float(i)/steps)
		out.append(Vector3(p.x,p.y,r))

func _ready():
	raise_logs()
	super()

func raise_logs():
	if not is_inside_tree():
		return
	var key := [half,rows,over,arms,paddle,board_gone,number]
	if not _made.has(key):
		_made[key] = [build(),grass()]
	var walls: MeshInstance3D = get_node_or_null("Logs")
	if walls:
		walls.mesh = _made[key][0]
	var field: MultiMeshInstance3D = get_node_or_null("_Grass")
	if field:
		field.multimesh = _made[key][1]
		field.material_override = green()
		field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		field.visibility_range_end = 90.0
	var smoke: Node3D = get_node_or_null("_Smoke")
	if smoke:
		smoke.position = pipe_top()

static func green() -> ShaderMaterial:
	if not _green:
		_green = ShaderMaterial.new()
		_green.shader = preload("res://art/turf.gdshader")
		_green.set_shader_parameter("atlas",preload("res://art/flora/undergrowth.png"))
	return _green

static var _sod: StandardMaterial3D
static func sod() -> StandardMaterial3D:
	if not _sod:
		_sod = StandardMaterial3D.new()
		_sod.vertex_color_use_as_albedo = true
		_sod.vertex_color_is_srgb = true
		_sod.albedo_texture = preload("res://art/textures/meadow-grass/color.jpg")
		_sod.albedo_color = Color(1.9,1.9,1.9)
		_sod.roughness = 1.0
	return _sod

# ------------------------------------------------------------ the shape of it

func plate_top() -> float:
	return -.30+rows*ROW

# The top of the turf: a rounded ridge that has settled in the middle, and a
# gentler run past the walls.
func roof(x: float,z: float) -> float:
	var in_: float = minf(absf(x),half.x)
	var out_: float = maxf(0,absf(x)-half.x)
	var y: float = plate_top()+.27+half.x*SLOPE-(sqrt(in_*in_+.09)-.3)*SLOPE-out_*.34
	y -= .11*(1.0-pow(z/(half.y+.5),2.0))*(1.0-absf(x)/(half.x+over))
	return y+noise.get_noise_2d(x*60.0,z*60.0)*.07

func pipe_top() -> Vector3:
	return Vector3(-half.x*.30,roof(0,0)+.62,-half.y*.36)

func log_(a: Vector3,b: Vector3,ra: float,rb: float,colour:=LOG,sides:=9):
	f.u_axis = (b-a).normalized()
	f.v_axis = Vector3.UP if absf(f.u_axis.y)<.7 else Vector3(.7,0,.7)
	f.stick(a,b,ra,rb,Jetty.tone(f,colour),sides)

# A log with its two ends sawn, paler and ringed.
func whole(a: Vector3,b: Vector3,r: float,colour:=LOG):
	var way := (b-a).normalized()
	f.u_axis = way
	f.v_axis = Vector3.UP if absf(way.y)<.7 else Vector3(.7,0,.7)
	f.tube(a,b,r,r*.96,Jetty.tone(f,colour),8)
	for end in [[a,-way,r],[b,way,r*.96]]:
		var wood: Color = Jetty.tone(f,PALE.lerp(WORN,f.rng.randf_range(.3,.9)),.05)
		f.disc(end[0],end[1],end[2],wood,8)
		f.disc(end[0]+end[1]*.006,end[1],end[2]*.52,Color(wood.darkened(.22),wood.a),6)

func weathered(i: int) -> Color:
	# The lowest logs are the darkest, and drier under the eaves.
	return LOG.lerp(WORN,clampf(.12+.10*i+f.rng.randf()*.25,0,.8)).lerp(DARK,.35 if i==0 else 0.0)

func build() -> ArrayMesh:
	noise.seed = number
	noise.frequency = .02
	f = Forge.new(300+number)
	f.grain = 1.0
	walls()
	gable(-1)
	gable(1)
	front()
	footing()
	poles()
	pipe()
	rim_()
	if arms:
		brackets()
	if paddle:
		blade()
	var out: ArrayMesh = f.finish(Jetty.look())
	f = Forge.new(500+number)
	f.grain = 1.4
	moss()
	turf()
	return f.finish(sod(),out)

# Logs laid up in turn and notched, each course reaching a little farther than the
# one below, so that the last ones carry the eaves.
func walls():
	for i in rows:
		var y := -.30+R+i*ROW
		var far: float = .16+.055*i+f.rng.randf()*.06
		for s in [-1,1]:
			whole(Vector3(s*half.x,y+ROW*.5,-half.y-far),Vector3(s*half.x,y+ROW*.5,half.y+far),R*f.rng.randf_range(.95,1.05),weathered(i))
		# Sawn short on the side where a boat goes past them.
		var right: float = half.x+(.17 if arms else far)
		cross(-1,y,half.x+far,right,i)
		if y>1.22:
			cross(1,y,half.x+far,right,i)
		else:
			# Round the door.
			whole(Vector3(-half.x-far,y,half.y),Vector3(-1.02,y,half.y),R,weathered(i))
			whole(Vector3(-.12,y,half.y),Vector3(right,y,half.y),R,weathered(i))
	var h := rows*ROW
	for s in [-1,1]:
		f.box(Vector3(s*half.x,-.30+h*.5,0),Vector3(R*1.0,h,half.y*2),Color(DARK.darkened(.45),.3))
		f.box(Vector3(0,-.30+h*.5,s*half.y),Vector3(half.x*2,h,R*1.0),Color(DARK.darkened(.45),.3))

func cross(side: int,y: float,left: float,right: float,i: int):
	whole(Vector3(-left,y,side*half.y),Vector3(right,y,side*half.y),R*f.rng.randf_range(.95,1.05),weathered(i))

# The gables go on in logs, each shorter than the last.
func gable(side: int):
	var y := -.30+R+rows*ROW
	var i := rows
	while true:
		var room: float = (roof(0,side*half.y)-.30-y)/SLOPE
		if room<.24:
			break
		whole(Vector3(-room,y,side*half.y),Vector3(room,y,side*half.y),R,weathered(i))
		f.box(Vector3(0,y,side*half.y),Vector3(room*1.9,ROW,R),Color(DARK.darkened(.45),.3))
		y += ROW
		i += 1

# What the roof lies on, and what shows of it past the gables.
func poles():
	var reach := half.y+.46
	for x in [0.0,-half.x*.55,half.x*.55,-half.x-.02,half.x+.02]:
		var y: float = roof(x,half.y)-DEEP-.13-(.05 if x==0 else 0.0)
		whole(Vector3(x,y,-reach),Vector3(x,y,reach),.115,LOG.lerp(WORN,.3))
	# A pole along each eave on wooden hooks, and one up each verge, to hold the turf.
	for s in [-1,1]:
		var x: float = s*(half.x+over+.02)
		var y: float = roof(x,0)-.05
		whole(Vector3(x,y,-half.y-.52),Vector3(x,y,half.y+.52),.065,WORN)
		var n := 5
		for k in n:
			var z := lerpf(-half.y-.2,half.y+.2,float(k)/(n-1))
			log_(Vector3(s*half.x,y-.02,z),Vector3(x+s*.05,y-.16,z),.04,.045,DARK,6)
			log_(Vector3(x+s*.05,y-.19,z),Vector3(x+s*.10,y+.12,z),.04,.03,WORN,6)
		for q in [-1,1]:
			var z: float = q*(half.y+.50)
			var last := Vector3.ZERO
			for k in 6:
				var u := lerpf(half.x+over,0.0,k/5.0)
				var p := Vector3(s*u,roof(s*u,z)-.055,z)
				if k:
					log_(last,p,.06,.06,WORN,7)
				last = p

# Door, window and what is over the door. Nobody in Pebblewick hangs a door so low.
func front():
	var z := half.y
	var x := -.57
	for i in 4:
		f.u_axis = Vector3.UP
		f.v_axis = Vector3.RIGHT
		f.box(Vector3(x+(i-1.5)*.215,.46,z+.085),Vector3(.205,1.28,.07),Jetty.tone(f,LOG.lerp(WORN,.4)))
	for y in [.12,.88]:
		f.box(Vector3(x,y,z+.135),Vector3(.80,.10,.04),Jetty.tone(f,DARK))
	log_(Vector3(x+.30,.40,z+.165),Vector3(x+.30,.64,z+.165),.025,.025,PALE,6)
	for s in [-1,1]:
		log_(Vector3(x+s*.51,-.30,z+.05),Vector3(x+s*.51,1.14,z+.05),.105,.10,DARK)
	# The window: a frame, a skin rubbed with fat, and nothing behind it.
	var at := Vector3(.92,.82,z+.10)
	f.box(at,Vector3(.46,.40,.10),Color(Color("6b6250"),.4))
	f.box(at+Vector3(0,0,.02),Vector3(.38,.32,.10),Color(Color("a3966f"),.4))
	for s in [-1,1]:
		log_(at+Vector3(s*.25,-.28,.05),at+Vector3(s*.25,.28,.05),.045,.045,DARK,6)
		log_(at+Vector3(-.32,s*.23,.06),at+Vector3(.32,s*.23,.06),.045,.045,DARK,6)
	log_(at+Vector3(0,-.2,.075),at+Vector3(0,.2,.075),.018,.018,DARK,5)
	if board_gone:
		# Hewn flat for it across two logs. Under it the wood has stayed paler than all
		# the rest, and rust has run down from both nails.
		var spot := Vector3(x,1.375,z+R*.62)
		f.u_axis = Vector3.RIGHT
		f.v_axis = Vector3.UP
		for k in 2:
			f.box(spot+Vector3(0,(k-.5)*.15,0),Vector3(1.0,.148,R),Color(Color("d8bb8c").darkened(k*.05),.62+k*.2),Basis.IDENTITY,.03)
		for s in [-1,1]:
			var nail: Vector3 = spot+Vector3(s*.40,.05,R*.5+.004)
			f.box(nail,Vector3(.052,.052,.012),Color(HOLE,.1),Basis(Vector3.BACK,.5))
			for k in 3:
				var long: float = [.13,.07,.10][k]
				f.box(nail+Vector3((k-1)*.013,-.02-long*.5,-.004),Vector3(.014,long,.006),Color(Color("b98352"),.3))

# Field stones under the lowest logs, more of them where the hill falls away.
func footing():
	for s in [-1,1]:
		var z := -half.y-.1
		while z<half.y+.2:
			var w: float = f.rng.randf_range(.30,.52)
			f.box(Vector3(s*(half.x+f.rng.randf()*.05),-.42,z+w*.5),Vector3(.44,.36,w-.03),Color(STONE.darkened(f.rng.randf()*.35),f.rng.randf()),Basis(Vector3.UP,f.rng.randf_range(-.1,.1)))
			z += w
		var x := -half.x-.1
		while x<half.x+.2:
			var w: float = f.rng.randf_range(.30,.52)
			f.box(Vector3(x+w*.5,-.42,s*(half.y+f.rng.randf()*.05)),Vector3(w-.03,.36,.44),Color(STONE.darkened(f.rng.randf()*.35),f.rng.randf()),Basis(Vector3.UP,f.rng.randf_range(-.1,.1)))
			x += w
	f.box(Vector3(-.57,-.26,half.y+.52),Vector3(.95,.16,.55),Color(STONE.lightened(.05),.4),Basis(Vector3.UP,.08))

# A pipe of burnt clay in a ring of stones, with a flat stone over it on pegs.
func pipe():
	var top := pipe_top()
	var foot := Vector3(top.x,roof(top.x,top.z)-.10,top.z)
	for i in 8:
		var a := i*TAU/8+.2
		f.box(foot+Vector3(cos(a)*.24,.10,sin(a)*.24),Vector3(.20,.20,.16),Color(STONE.darkened(f.rng.randf()*.35),f.rng.randf()),Basis(Vector3.UP,-a))
	f.stick(foot,top-Vector3(0,.16,0),.17,.14,Color(Color("b27a58"),.2),10)
	f.stick(top-Vector3(0,.19,0),top-Vector3(0,.13,0),.165,.165,Color(Color("c08a66"),.6),10)
	f.stick(top-Vector3(0,.13,0),top-Vector3(0,.125,0),.11,.11,Color(HOLE,.2),10)
	for s in [-1,1]:
		f.box(top+Vector3(s*.12,-.07,0),Vector3(.05,.14,.06),Color(STONE.darkened(.3),.2))
	f.box(top+Vector3(0,.02,0),Vector3(.42,.05,.36),Color(STONE.lightened(.05),.8),Basis(Vector3.UP,.3))

const ARM := .60              # how high a boat lies
func brackets():
	for z in [-1.15,1.15]:
		log_(Vector3(half.x-.05,ARM,z),Vector3(half.x+1.28,ARM+.05,z),.055,.045,WORN,7)
		log_(Vector3(half.x+1.28,ARM+.0,z),Vector3(half.x+1.30,ARM+.17,z),.035,.03,WORN,6)
		log_(Vector3(half.x+.08,ARM-.62,z),Vector3(half.x+.86,ARM+.02,z),.04,.04,DARK,6)

# Blade up, where the wall is dry.
func blade():
	var foot := Vector3(-half.x+.34,-.06,half.y+.46)
	var top := Vector3(-half.x+.46,1.36,half.y+R+.03)
	var wood := PALE.lerp(WORN,.25)
	var up := (top-foot).normalized()
	log_(foot+up*.03,foot.lerp(top,.72),.022,.022,wood,5)
	log_(foot-Vector3(.07,0,0),foot+Vector3(.07,.01,0),.024,.024,wood,5)
	f.u_axis = up
	f.v_axis = Vector3.RIGHT
	var wide := [.025,.09,.115,.10,.035]
	var out := up.cross(Vector3.LEFT).normalized()
	if out.z<0:
		out = -out
	var tone_: Color = Jetty.tone(f,wood.lightened(.1),.04)
	for i in 4:
		var a := foot.lerp(top,.66+i*.085)
		var b := foot.lerp(top,.66+(i+1)*.085)
		for s in [-1,1]:
			var p := Vector3(s*wide[i],0,0)
			var q := Vector3(s*wide[i+1],0,0)
			f.plate(a+out*.022,b+out*.022,b+q,a+p,out,tone_.darkened(.10*float(s>0)))
			f.plate(a-out*.01,b-out*.01,b+q,a+p,-out,tone_.darkened(.3))

# ------------------------------------------------------------ what grows on it

func moss():
	for i in rows:
		var y := -.30+R+i*ROW
		for s in [-1,1]:
			stuffed(Vector3(s*(half.x+R*.60),y+ROW,-half.y),Vector3(s*(half.x+R*.60),y+ROW,half.y),Vector3(s,0,0))
			if s<0 or y+ROW*.5>1.22:
				stuffed(Vector3(-half.x,y+ROW*.5,s*(half.y+R*.60)),Vector3(half.x,y+ROW*.5,s*(half.y+R*.60)),Vector3(0,0,s))
			else:
				stuffed(Vector3(-half.x,y+ROW*.5,half.y+R*.60),Vector3(-1.10,y+ROW*.5,half.y+R*.60),Vector3.BACK)
				stuffed(Vector3(-.02,y+ROW*.5,half.y+R*.60),Vector3(half.x,y+ROW*.5,half.y+R*.60),Vector3.BACK)
	for side in [-1,1]:
		var y := -.30+R+rows*ROW+ROW*.5
		while true:
			var room: float = (roof(0,side*half.y)-.34-y)/SLOPE
			if room<.2:
				break
			if side>0 and board_gone and y<1.6:
				stuffed(Vector3(-room,y,half.y+R*.60),Vector3(-1.05,y,half.y+R*.60),Vector3.BACK)
				stuffed(Vector3(-.08,y,half.y+R*.60),Vector3(room,y,half.y+R*.60),Vector3.BACK)
			else:
				stuffed(Vector3(-room,y,side*(half.y+R*.60)),Vector3(room,y,side*(half.y+R*.60)),Vector3(0,0,side))
			y += ROW

# Moss pushed into the gap from a to b: a fat uneven line, spilling here and there.
func stuffed(a: Vector3,b: Vector3,out: Vector3):
	var n := maxi(1,roundi(a.distance_to(b)/.34))
	var last := .05
	for k in n:
		var p := a.lerp(b,float(k)/n)
		var q := a.lerp(b,(k+1.04)/n)
		var next: float = f.rng.randf_range(.030,.076)
		var green_: Color = MOSS[f.rng.randi()%MOSS.size()].darkened(f.rng.randf()*.15)
		f.u_axis = (b-a).normalized()
		f.v_axis = Vector3.UP
		f.tube(p,q,last,next,green_,5)
		last = next
		if f.rng.randf()<.13:
			var c := p.lerp(q,f.rng.randf())+out*.02
			f.stick(c,c+Vector3(0,-f.rng.randf_range(.05,.11),0)+out*.03,.058,.045,green_.lightened(.06),4)

const ACROSS := 22
const ALONG := 20
func sheet() -> Array:
	var wide := half.x+over
	var long := half.y+.46
	var at := []
	for i in ACROSS+1:
		var x := lerpf(-wide,wide,float(i)/ACROSS)
		var line := []
		for k in ALONG+1:
			var z := lerpf(-long,long,float(k)/ALONG)
			var y := roof(x,z)
			# Its edges have slumped and rounded.
			var edge: float = minf(wide-absf(x),long-absf(z))
			line.append(Vector3(x,y-.09*pow(1.0-clampf(edge/.22,0,1),2.0),z))
		at.append(line)
	return at

# The cut edge: roots and soil, over a fringe of birch bark.
func rim_():
	var at := sheet()
	var rim := []
	for i in ACROSS+1:
		rim.append(at[i][0])
	for k in range(1,ALONG+1):
		rim.append(at[ACROSS][k])
	for i in range(ACROSS-1,-1,-1):
		rim.append(at[i][ALONG])
	for k in range(ALONG-1,-1,-1):
		rim.append(at[0][k])
	for i in rim.size()-1:
		var a: Vector3 = rim[i]
		var b: Vector3 = rim[i+1]
		if a.distance_to(b)<.01:
			continue
		var out := (b-a).cross(Vector3.UP).normalized()
		if out.dot(a+b)<0:
			out = -out
		f.u_axis = (b-a).normalized()
		f.v_axis = Vector3.UP
		var drop := Vector3(0,DEEP-.07,0)
		var earth: Color = SOIL.lerp(TURF[2],f.rng.randf()*.45)
		f.plate(a,b,b-drop-out*.02,a-drop-out*.02,out,earth)
		for k in 2:
			var p := a.lerp(b,k*.5)-drop-out*.05
			var q := a.lerp(b,k*.5+.52)-drop-out*.05
			var curl: float = f.rng.randf_range(.02,.09)
			f.plate(p,q,q+out*(.06+curl)-Vector3(0,.03+curl*.4,0),p+out*(.06+curl)-Vector3(0,.03+curl*.4,0),Vector3.UP,BARK.lerp(WORN,f.rng.randf()*.5))

func turf():
	var wide := half.x+over
	var long := half.y+.46
	var at := sheet()
	f.u_axis = Vector3.RIGHT
	f.v_axis = Vector3.BACK
	f.batch.set_smooth_group(0)
	for i in ACROSS:
		for k in ALONG:
			var tone := func(p: Vector3) -> Color:
				var n: float = noise.get_noise_2d(p.x*45.0+300.0,p.z*45.0)*.5+.5
				return TURF[0].lerp(TURF[1],smoothstep(.45,.8,n)).lerp(TURF[2],smoothstep(.55,.2,n)).lerp(SOIL,.25*(1.0-clampf(minf(wide-absf(p.x),long-absf(p.z))/.12,0,1)))
			var c := [at[i][k],at[i+1][k],at[i+1][k+1],at[i][k+1]]
			for t in [0,1,2,0,2,3]:
				var p: Vector3 = c[t]
				f.batch.set_color(tone.call(p))
				f.batch.set_uv(Vector2(p.x,p.z)/f.grain)
				f.batch.add_vertex(p)
	# And the underside, so no daylight shows.
	for i in ACROSS:
		for k in ALONG:
			var under := Vector3(0,DEEP,0)
			f.plate(at[i][k]-under,at[i+1][k]-under,at[i+1][k+1]-under,at[i][k+1]-under,Vector3.DOWN,DARK.darkened(.5))

# Grass as it stands on the hill, a few flowers in it, thicker along the ridge.
func grass() -> MultiMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 700+number
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.use_colors = true
	field.use_custom_data = true
	field.mesh = preload("res://meadow.gd").tuft()
	var wide := half.x+over-.06
	var long := half.y+.42
	var spots := []
	var x := -wide
	while x<=wide:
		var z := -long
		while z<=long:
			spots.append(Vector2(x+rng.randf_range(-.12,.12),z+rng.randf_range(-.12,.12)))
			z += .30
		x += .30
	field.instance_count = spots.size()
	var pipe_ := pipe_top()
	for i in spots.size():
		var p: Vector2 = spots[i]
		p = Vector2(clampf(p.x,-wide,wide),clampf(p.y,-long,long))
		var kind := Vector2([0,1,1,0,1][i%5],0)
		var high := rng.randf_range(.20,.36)
		var dice := rng.randf()
		if dice<.05:
			kind = [Vector2(4,0),Vector2(7,0),Vector2(2,1)][rng.randi()%3]
			high = .40
		elif dice<.10:
			kind = Vector2(2,0)
			high = .46
		if Vector2(pipe_.x,pipe_.z).distance_to(p)<.42:
			high = 0.0
		var t := Transform3D(Basis.from_scale(Vector3(high*1.35,high,1)),Vector3(p.x,roof(p.x,p.y)-.05,p.y))
		field.set_instance_transform(i,t)
		field.set_instance_color(i,Color.WHITE)
		field.set_instance_custom_data(i,Color(kind.x,kind.y,1,.16))
	return field
