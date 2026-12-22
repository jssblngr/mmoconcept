@tool
extends "res://world/prop.gd"

# A thatched cottage after the village map (docs/art/concepts/maps/
# pebblewick.jpg): stone footing, limewashed walls in a timber frame, small
# shuttered windows with flower boxes, and a chimney that smokes (0.44).
# Everything is made here from the few choices below, as one coloured mesh and
# one of ivy, so the next cottage can be a different size and colour for no
# new model. The door is on this node's +z side: turn it to the south.

const Forge = preload("res://world/pieces/forge.gd")
const EAVE := 2.85
const PITCH := .94        # rise of the roof for each metre in
const OVER := .46         # how far the thatch hangs past the walls
const STONE := Color("857f73")
const WALL := Color("cfbf9c")
const OAK := Color("5b3d29")
const STRAW := Color("c0a674")
const GLASS := Color("2b3238")
const BLOOMS := [Color("d9553f"),Color("e8b54a"),Color("c98ad6"),Color("f0e6d0")]
static var _made := {}

## Half the length of the front, and half the depth, in metres.
@export var half := Vector2(4.3,3.0):
	set(value):
		half = value
		raise_walls()
@export var shutters := Color("2f6d6a"):
	set(value):
		shutters = value
		raise_walls()
## A plank roof on posts against the +x end.
@export var lean_to := true:
	set(value):
		lean_to = value
		raise_walls()
## A small window in the front of the roof.
@export var dormer := true:
	set(value):
		dormer = value
		raise_walls()
@export var number := 1:
	set(value):
		number = value
		raise_walls()

var forge
var ivy: SurfaceTool

func automatic() -> Array:
	var out := []
	var r := .42
	for side in [-1,1]:
		row(out,Vector2(-half.x+r,side*(half.y-r)),Vector2(half.x-r,side*(half.y-r)),r)
		row(out,Vector2(side*(half.x-r),-half.y+r),Vector2(side*(half.x-r),half.y-r),r)
	# The chimney breast, the doorstep and the posts of the lean-to.
	row(out,Vector2(-half.x-.35,-.75),Vector2(-half.x-.35,.35),.42)
	if lean_to:
		for z in [-1.75,1.55]:
			out.append(Vector3(half.x+2.05,z,.12))
	return out

func row(out: Array,a: Vector2,b: Vector2,r: float):
	var steps := ceili(a.distance_to(b)/.6)
	for i in steps+1:
		var p := a.lerp(b,float(i)/steps)
		out.append(Vector3(p.x,p.y,r))

func _ready():
	raise_walls()
	super()

func raise_walls():
	if not is_inside_tree():
		return
	var key := [half,shutters,lean_to,dormer,number]
	if not _made.has(key):
		_made[key] = [build(),creeper()]
	for i in 2:
		var part: MeshInstance3D = get_node_or_null(["Walls","_Ivy"][i])
		if part:
			part.mesh = _made[key][i]
	var ivy_: MeshInstance3D = get_node_or_null("_Ivy")
	if ivy_:
		ivy_.material_override = leaves()
		ivy_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ivy_.visibility_range_end = 110.0
	var smoke: Node3D = get_node_or_null("_Smoke")
	if smoke:
		smoke.position = Vector3(-half.x-.12,ridge()+1.05,-.2)

static var _leaves: ShaderMaterial
static func leaves() -> ShaderMaterial:
	if not _leaves:
		_leaves = ShaderMaterial.new()
		_leaves.shader = preload("res://art/leaves.gdshader")
		_leaves.set_shader_parameter("atlas",preload("res://art/sprays.png"))
	return _leaves

func ridge() -> float:
	return EAVE+half.y*PITCH

# A wall's own frame: x along it seen from outside, y up, z out.
func face(side: String) -> Transform3D:
	match side:
		"front": return Transform3D(Basis.IDENTITY,Vector3(0,0,half.y))
		"back": return Transform3D(Basis(Vector3.UP,PI),Vector3(0,0,-half.y))
		"east": return Transform3D(Basis(Vector3.UP,PI*.5),Vector3(half.x,0,0))
	return Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(-half.x,0,0))

func build() -> ArrayMesh:
	forge = Forge.new(number)
	for side in ["front","back","east","west"]:
		forge.place = face(side)
		wall(half.x if side in ["front","back"] else half.y,side in ["east","west"])
	forge.place = face("front")
	door(-.55)
	window(-2.75,1.52,.84,.86,true)
	window(1.15,1.52,.80,.86,true)
	window(2.95,1.52,.80,.86,true)
	forge.place = face("back")
	window(-1.9,1.52,.8,.8,false)
	window(1.7,1.52,.8,.8,false)
	forge.place = face("east")
	window(0,EAVE+.95,.62,.66,true)
	if not lean_to:
		window(.2,1.52,.84,.86,true)
	forge.place = face("west")
	window(1.75,1.5,.7,.8,false)
	forge.place = Transform3D.IDENTITY
	chimney()
	if lean_to:
		shed()
	if dormer:
		gablet()
	var walls: ArrayMesh = forge.finish()
	# The straw is a second surface, for its texture.
	forge = Forge.new(number+20)
	forge.grain = 1.7
	thatch()
	if dormer:
		gablet_thatch()
	return forge.finish(straw(),walls)

static var _straw: StandardMaterial3D
static func straw() -> StandardMaterial3D:
	if not _straw:
		_straw = StandardMaterial3D.new()
		_straw.vertex_color_use_as_albedo = true
		_straw.vertex_color_is_srgb = true
		_straw.albedo_texture = preload("res://art/textures/thatch/color.jpg")
		_straw.albedo_color = Color(1.8,1.76,1.62)
		_straw.roughness = 1.0
	return _straw

# Footing of rough stones, limewash, and a frame of dark timber.
func wall(wide: float,gable: bool):
	var top := ridge()
	forge.plate(Vector3(-wide,.3,0),Vector3(wide,.3,0),Vector3(wide,EAVE,0),Vector3(-wide,EAVE,0),Vector3.BACK,WALL)
	# Damp and weather darken it toward the ground.
	for i in 7:
		var x := lerpf(-wide,wide,(i+.5)/7.0)
		var h: float = forge.rng.randf_range(.12,.42)
		forge.plate(Vector3(x-wide/7,.5,.008),Vector3(x+wide/7,.5,.008),Vector3(x+wide/9,.5+h,.008),Vector3(x-wide/9,.5+h*.7,.008),Vector3.BACK,WALL.darkened(.10).lerp(Color("b9a77c"),.3))
	var x := -wide-.06
	while x<wide:
		var w: float = forge.rng.randf_range(.34,.62)
		w = minf(w,wide+.06-x)
		var low: float = forge.rng.randf_range(.24,.32)
		if w>.05:
			forge.box(Vector3(x+w*.5,low*.5-.1,.02),Vector3(w-.03,low+.2,.20+forge.rng.randf()*.06),STONE.lerp(Color("9a907e"),forge.rng.randf()))
			forge.box(Vector3(x+w*.5+.12,low+.12,.0),Vector3(w-.03,.23,.18+forge.rng.randf()*.05),STONE.lerp(Color("85817b"),forge.rng.randf()))
		x += w
	var studs := [-wide+.10,-wide*.34,wide*.34,wide-.10] if gable else [-wide+.10,-wide*.42,wide*.10,wide*.48,wide-.10]
	for s in studs:
		forge.box(Vector3(s,1.5,.03),Vector3(.20,2.15,.13),OAK)
	for y in [.56,EAVE-.06]:
		forge.box(Vector3(0,y,.045),Vector3(wide*2+.12,.19,.15),OAK.lightened(.05))
	if gable:
		forge.batch.set_smooth_group(-1)
		forge.triangle(Vector3(-wide,EAVE,0),Vector3(wide,EAVE,0),Vector3(0,top,0),WALL)
		for way in [-1.0,1.0]:
			stave(Vector3(way*wide*.92,EAVE,.05),Vector3(0,top-.12,.05),.17)
			stave(Vector3(way*wide*.42,EAVE+.05,.04),Vector3(way*wide*.42,EAVE+wide*.58*PITCH-.1,.04),.14)
		forge.box(Vector3(0,EAVE+.42,.04),Vector3(wide*1.45,.15,.12),OAK)
	else:
		# Braces lean in from the corners.
		for way in [-1.0,1.0]:
			stave(Vector3(way*(wide-.14),EAVE-.15,.035),Vector3(way*(wide-.62),EAVE-1.05,.035),.13)

# A flat timber from a to b on the wall's face.
func stave(a: Vector3,b: Vector3,w: float):
	var way := (b-a).normalized()
	forge.box((a+b)*.5,Vector3(w,a.distance_to(b),.11),OAK,Basis(Vector3(way.y,-way.x,0),way,Vector3.BACK))

func window(x: float,y: float,w: float,h: float,boxed: bool):
	forge.plate(Vector3(x-w*.5,y-h*.5,.025),Vector3(x+w*.5,y-h*.5,.025),Vector3(x+w*.5,y+h*.5,.025),Vector3(x-w*.5,y+h*.5,.025),Vector3.BACK,GLASS)
	var trim := OAK.lightened(.12)
	for way in [-1.0,1.0]:
		forge.box(Vector3(x+way*(w*.5+.04),y,.07),Vector3(.09,h+.10,.13),trim)
	forge.box(Vector3(x,y+h*.5+.07,.09),Vector3(w+.36,.15,.18),OAK)
	forge.box(Vector3(x,y-h*.5-.05,.11),Vector3(w+.28,.09,.22),trim)
	forge.box(Vector3(x,y,.055),Vector3(.045,h,.05),trim)
	forge.box(Vector3(x,y+h*.06,.055),Vector3(w,.045,.05),trim)
	# Shutters of three boards, folded back not quite flat.
	for way in [-1.0,1.0]:
		var leaf := w*.52
		var turn := Basis(Vector3.UP,-way*.16)
		var hinge := Vector3(x+way*(w*.5+.10),y,.08)
		for i in 3:
			forge.box(hinge+turn*Vector3(way*leaf*(i+.5)/3.0,0,.02),Vector3(leaf/3.0-.012,h+.04+.02*(i%2),.045),shutters.lerp(shutters.lightened(.25),forge.rng.randf()*.5),turn)
		for v in [-.3,.3]:
			forge.box(hinge+turn*Vector3(way*leaf*.5,h*v,.052),Vector3(leaf*.94,.075,.03),shutters.darkened(.28),turn)
	if boxed:
		flowers(Vector3(x,y-h*.5-.22,.20),w+.16)

func flowers(at: Vector3,wide: float):
	forge.box(at,Vector3(wide,.21,.24),OAK.lightened(.20))
	forge.box(at+Vector3(0,.09,.01),Vector3(wide-.05,.05,.20),Color("33251a"))
	for i in int(wide*15):
		var p := at+Vector3((forge.rng.randf()-.5)*(wide-.06),.10,(forge.rng.randf()-.35)*.20)
		var lean := Vector3(forge.rng.randf()-.5,forge.rng.randf_range(.5,1.1),forge.rng.randf()*.9)*.24
		# Some of it trails over the front.
		if i%4==0:
			lean = Vector3(forge.rng.randf()-.5,-.55,.55)*.26
			p.z = at.z+.10
		var side := lean.cross(Vector3.BACK if i%2 else Vector3.RIGHT).normalized()*.055
		var green := Color("5d7f34").lerp(Color("86a14a"),forge.rng.randf())
		forge.triangle(p-side,p+side,p+lean,green)
		forge.triangle(p+side,p-side,p+lean,green.darkened(.15))
		if i%2==0:
			var bloom: Color = BLOOMS[(i/2+int(at.x*3.0))%BLOOMS.size()]
			forge.box(p+lean,Vector3.ONE*.075,bloom,Basis(Vector3(1,.6,.2).normalized(),forge.rng.randf()*TAU),.2)

func door(x: float):
	var w := 1.0
	var h := 1.98
	var leaf := Color("8a5a34")
	for i in 5:
		forge.box(Vector3(x+(i-2)*w/5.0,.34+h*.5,.05),Vector3(w/5.0-.012,h,.07),leaf.lerp(Color("a1703f"),forge.rng.randf()))
	for y in [.75,1.35,2.0]:
		forge.box(Vector3(x-.04,y,.092),Vector3(w*.86,.07,.03),Color("35322f"))
	forge.box(Vector3(x+.34,1.33,.12),Vector3(.07,.14,.07),Color("c9a25a"))
	for way in [-1.0,1.0]:
		forge.box(Vector3(x+way*(w*.5+.10),1.36,.07),Vector3(.21,2.16,.20),OAK)
	forge.box(Vector3(x,2.42,.08),Vector3(w+.62,.22,.24),OAK)
	# Two worn steps and a boot scraper of a stone.
	forge.box(Vector3(x,.13,.42),Vector3(1.55,.36,.62),STONE.lightened(.10))
	forge.box(Vector3(x+.04,.0,.86),Vector3(1.9,.24,.52),STONE.lightened(.03))
	# A plank hood on brackets.
	var slope := Basis(Vector3.RIGHT,.52)
	for i in 6:
		forge.box(Vector3(x+(i-2.5)*.29,2.70,.52),Vector3(.275,.06,1.06+.05*(i%2)),Color("7c5a3c").lerp(Color("957048"),forge.rng.randf()),slope)
	for way in [-1.0,1.0]:
		forge.stick(Vector3(x+way*.70,2.02,.06),Vector3(x+way*.70,2.52,.72),.05,.05,OAK,4)
	# A sprig of dried lavender over the lintel.
	forge.stick(Vector3(x-.18,2.36,.23),Vector3(x+.18,2.28,.24),.055,.02,Color("8b78b8"),5)

func chimney():
	var x := -half.x-.12
	var top := ridge()+.95
	var y := -.1
	var level := 0
	while y<top:
		var h: float = forge.rng.randf_range(.24,.34)
		# A broad breast against the gable, stepping in above the hearth.
		var t := smoothstep(1.7,2.7,y)
		var wide := lerpf(1.55,.86,t)
		var deep := lerpf(1.05,.80,t)
		var cx := x-lerpf(.22,.0,t)
		var count := 3 if t<.5 else 2
		for i in count:
			var shift := .10 if level%2 else -.10
			var part := wide/count
			forge.box(Vector3(cx,y+h*.5,-.2+(i-(count-1)*.5)*part+shift*.4),Vector3(deep+forge.rng.randf()*.07,h-.02,part-.02),STONE.lerp([Color("9b9384"),Color("736d66"),Color("8f7f6c")][forge.rng.randi()%3],forge.rng.randf()))
		y += h
		level += 1
	forge.box(Vector3(x,top+.05,-.2),Vector3(1.0,.13,1.08),STONE.lightened(.12))
	forge.box(Vector3(x,top+.125,-.2),Vector3(.52,.03,.56),Color("1b1816"))
	for way in [-1.0,1.0]:
		forge.stick(Vector3(x,top+.08,-.2+way*.25),Vector3(x,top+.42,-.2+way*.25),.15,.115,Color("a8603f"),7)

# Courses of straw from the eaves up, each bundle its own length and shade,
# over a roof that has settled a little in the middle.
func thatch():
	var top := ridge()+.30
	var long := half.x+.50
	var foot := half.y+OVER
	for way in [-1.0,1.0]:
		var down := Vector3(0,-(top-(EAVE-OVER*PITCH*.72)),way*foot)
		var length := down.length()
		var out := Vector3(0,foot,way*-down.y).normalized()
		var start := func(x: float) -> Vector3:
			return Vector3(x,top-.15*(1.0-(x/long)*(x/long)),0)
		# Boards beneath, so no daylight shows under the eaves.
		forge.plate(start.call(-long)-out*.05,start.call(long)-out*.05,start.call(long)+down-out*.05,start.call(-long)+down-out*.05,-out,Color("4a3524"))
		var courses := 8
		forge.v_axis = down.normalized()
		for c in range(courses-1,-1,-1):
			var from := maxf(float(c)/courses-.05,0.0)
			var to := float(c+1)/courses
			var x := -long
			while x<long-.01:
				var w: float = minf(forge.rng.randf_range(.09,.19),long-x)
				var ragged: float = forge.rng.randf_range(-.018,.026)
				var a: Vector3 = start.call(x)+down*from+out*.05
				var b: Vector3 = start.call(x+w)+down*from+out*.05
				var lift: float = .13+forge.rng.randf()*.035
				var d: Vector3 = start.call(x)+down*(to+ragged)+out*lift
				var e: Vector3 = start.call(x+w)+down*(to+ragged)+out*lift
				var tone := STRAW.lerp(Color("a5814c"),forge.rng.randf()*.55).lerp(Color("cdb07a"),.30*forge.rng.randf())
				# Moss creeps up from the shaded eaves on the far side.
				var damp := .5 if way<0 else .16
				if forge.rng.randf()<damp*to:
					tone = tone.lerp(Color("76833f"),forge.rng.randf_range(.25,.6))
				forge.plate(a,b,e,d,out,tone)
				var under := -out*(.11 if c<courses-1 else .26)
				forge.plate(d,e,e+under,d+under,down,tone.darkened(.36))
				x += w
		# The cut ends over each gable.
		for end in [-1.0,1.0]:
			var p: Vector3 = start.call(end*long)
			for i in 9:
				var t0 := i/9.0
				var t1 := (i+1)/9.0
				forge.plate(p+down*t0+out*.17,p+down*t1+out*.17,p+down*t1-out*.10,p+down*t0-out*.10,Vector3(end,0,0),forge.shade(STRAW.darkened(.12),.2))
		# Ridge cap: a scalloped collar pinned with hazel rods.
		var steps := int(long*2/.52)
		for i in steps:
			var x0 := -long+i*long*2/steps
			var x1 := x0+long*2/steps
			var mid := (x0+x1)*.5
			var r0: Vector3 = start.call(x0)+Vector3(0,.16,0)
			var r1: Vector3 = start.call(x1)+Vector3(0,.16,0)
			var tone: Color = forge.shade(Color("a98648"),.16)
			var hang := down.normalized()
			var l0: Vector3 = r0+hang*.52+out*.11
			var l1: Vector3 = r1+hang*.52+out*.11
			var tip: Vector3 = start.call(mid)+Vector3(0,.16,0)+hang*.86+out*.11
			forge.plate(r0,r1,l1,l0,out,tone)
			if (l1-l0).cross(tip-l0).dot(out)<0:
				forge.triangle(l1,l0,tip,tone.darkened(.05))
			else:
				forge.triangle(l0,l1,tip,tone.darkened(.05))
			for h in [.16,.50]:
				forge.stick(r0+hang*h+out*.13,r1+hang*h+out*.13,.021,.021,Color("6d4a2c"),4)
			forge.stick(r0+hang*.16+out*.14,r1+hang*.50+out*.14,.016,.016,Color("7d5836"),4)

# A window peeping out of the front slope, under a little roof of its own.
const DORMER := 1.55      # along the front
const DORMER_UP := 1.12   # its sill above the eaves
func gablet():
	var z := (ridge()+.30-(EAVE+DORMER_UP-.1))/PITCH
	forge.place = Transform3D(Basis.IDENTITY,Vector3(DORMER,EAVE+DORMER_UP,z))
	forge.box(Vector3(0,.40,-.55),Vector3(1.24,1.10,1.30),WALL)
	forge.triangle(Vector3(-.62,.95,.10),Vector3(.62,.95,.10),Vector3(0,1.50,.10),WALL)
	for way in [-1.0,1.0]:
		forge.box(Vector3(way*.58,.40,.11),Vector3(.13,1.12,.10),OAK)
		stave(Vector3(way*.62,.92,.13),Vector3(0,1.46,.13),.12)
	forge.place = forge.place*Transform3D(Basis.IDENTITY,Vector3(0,0,.10))
	window(0,.44,.52,.62,false)
	forge.place = Transform3D.IDENTITY

func gablet_thatch():
	var z := (ridge()+.30-(EAVE+DORMER_UP-.1))/PITCH
	var at := Vector3(DORMER,EAVE+DORMER_UP,z)
	forge.u_axis = Vector3.BACK
	for way in [-1.0,1.0]:
		var top := at+Vector3(0,1.74,0)
		var down := Vector3(way*.92,-.86,0)
		var out := Vector3(.86*way,.92,0).normalized()
		forge.v_axis = down.normalized()
		for c in range(2,-1,-1):
			var depth := -1.9
			while depth<.44:
				var w: float = minf(forge.rng.randf_range(.09,.17),.45-depth)
				var ragged: float = forge.rng.randf_range(-.02,.03)
				var a := top+Vector3(0,0,depth)+down*(c/3.0)+out*.02
				var b := a+Vector3(0,0,w)
				var d := top+Vector3(0,0,depth)+down*((c+1)/3.0+ragged)+out*.12
				var e := d+Vector3(0,0,w)
				var tone := STRAW.lerp(Color("a5814c"),forge.rng.randf()*.6)
				forge.plate(a,b,e,d,out,tone)
				forge.plate(d,e,e-out*.12,d-out*.12,down,tone.darkened(.36))
				depth += w
		forge.plate(top+Vector3(0,.05,.45),top+down+Vector3(0,.02,.45)+out*.1,top+down-out*.10+Vector3(0,0,.45),top-Vector3(0,.16,-.45),Vector3.BACK,STRAW.darkened(.2))
		forge.plate(top+Vector3(0,.12,-1.6),top+Vector3(0,.12,.48),top+Vector3(0,.12,.48)+down*.34+out*.09,top+Vector3(0,.12,-1.6)+down*.34+out*.09,out,Color("a98648"))
	forge.u_axis = Vector3.RIGHT

# Boards on posts against the gable: somewhere dry to work.
func shed():
	var near := half.x+.02
	var far := half.x+2.35
	for z in [-1.75,1.55]:
		forge.box(Vector3(half.x+2.05,.85,z),Vector3(.17,1.9,.17),OAK.lightened(.08))
		forge.stick(Vector3(half.x+2.05,1.25,z),Vector3(half.x+1.45,1.86,z),.05,.05,OAK,4)
		forge.box(Vector3((near+far)*.5,1.98,z),Vector3(far-near,.13,.13),OAK,Basis(Vector3.BACK,-.22))
	forge.box(Vector3(half.x+2.05,1.80,-.1),Vector3(.15,.15,3.7),OAK)
	var tilt := Basis(Vector3.BACK,-.22)
	for i in 14:
		forge.box(Vector3((near+far)*.5+.04,2.09,-2.15+i*.31),Vector3(far-near+.25+.10*(i%3),.055,.295),Color("7d6249").lerp(Color("9a7c5b"),forge.rng.randf()),tilt,.16)
	# Flagstones underfoot.
	for i in 5:
		for j in 3:
			forge.box(Vector3(half.x+.45+j*.72,-.02,-1.6+i*.76),Vector3(.66,.12,.70),STONE.lerp(Color("968e7e"),forge.rng.randf()))

# Ivy up the front corner by the chimney and along under the eaves.
func creeper() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = number+40
	ivy = SurfaceTool.new()
	ivy.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 46:
		var t := rng.randf()
		var climb := pow(rng.randf(),.8)*2.35
		var along := -half.x+.05+pow(t,1.7)*(1.35-climb*.18)
		if i%5==0:
			climb = EAVE-.20-rng.randf()*.25
			along = -half.x+rng.randf()*2.1
		spray(rng,Vector3(along,.15+climb,half.y+.13),Vector3.BACK,.62-.10*climb)
	for i in 26:
		var climb := rng.randf()*2.9
		spray(rng,Vector3(-half.x-.06-rng.randf()*.25,.15+climb,half.y-.05-rng.randf()*(1.9-climb*.4)),Vector3.LEFT,.62-.07*climb)
	return ivy.commit()

func spray(rng: RandomNumberGenerator,at: Vector3,out: Vector3,size: float):
	var tilt := Basis(out,rng.randf()*TAU)*Basis(out.cross(Vector3.UP),rng.randf_range(-.35,.35))
	var side := tilt*out.cross(Vector3.UP)*size*.5
	var up := tilt*Vector3.UP*size*.5
	var cell := Vector2(1,1) if rng.randf()<.75 else Vector2(3,1)
	var tone := Color(.15,.25,.075).lerp(Color(.27,.36,.12),rng.randf())
	for k in [0,1,2,0,2,3]:
		var c: Vector2 = [Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)][k]
		ivy.set_color(tone)
		ivy.set_normal((out+Vector3.UP*.5).normalized())
		ivy.set_uv((Vector2(c.x*.5+.5,.5-c.y*.5)*.96+Vector2.ONE*.02+cell)/Vector2(4,2))
		ivy.add_vertex(at+out*rng.randf()*.05+side*c.x+up*c.y)
