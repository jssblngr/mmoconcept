@tool
extends "res://world/pieces/walk_in.gd"

# The school between Pebblewick and the pier (0.122). One room, one door, and a bell that
# nobody has to be told about twice. The ridge runs east and west, so the camera looks at
# the long side with the door in it. The books in it are stands of their own
# (reading_stand.gd) and the people are markers, so both can be moved in the editor.

const Forge = preload("res://world/pieces/forge.gd")
const HALF := Vector2(5.4,4.0)
const DOOR := .86
const EAVE := 2.75
const PITCH := .82           # how much the roof falls for every metre out
const RIDGE := 6.15
const OVER := .52            # how far it hangs over, on every side
const PANE := Vector2(.40,.62)   # half of one (lamps.gd SHAPES school)
const SILL := 1.56           # the middle of the windows
const PAIR := [2.72,3.64]    # metres from the door to each of a pair, and
const SIDE := [1.22,2.14]    # from the middle of the east and west walls
const BENCH := 3.95          # where the pupils sit, east and west
const DESK := 3.12
const ROW := [-2.25,.55]     # and from where to where
const SEATS := [[-1.95,-1.2,-.45,.3],[-1.35,-.25]]   # the places on each, south from the middle
const STOVE := Vector2(-4.55,2.35)
const LIME := Color("e4dac0")
const TIMBER := Color("4a3426")
const OAK := Color("7c5433")
const PALE := Color("b98c5a")
const STONE := Color("8d877b")
const TEAL := Color("2c6168")
const BRASS := Color("d8a648")
const IRON := Color("34363a")
const SLATE := Color("2b3b36")
const CHALK := Color("dfe4d6")
const GREEN := Color("6f9a4f")
const GOLD := Color("d9a441")
const NIGHT := Color("5f7891")

func ramp() -> Vector3:
	return Vector3(HALF.x,HALF.y,0)

func automatic() -> Array:
	var out := []
	row(out,Vector2(-HALF.x,-HALF.y),Vector2(HALF.x,-HALF.y))
	for side in [-1,1]:
		row(out,Vector2(side*HALF.x,-HALF.y),Vector2(side*HALF.x,HALF.y))
		row(out,Vector2(side*HALF.x,HALF.y),Vector2(side*DOOR,HALF.y))
		out.append(Vector3(side*1.34,5.35,.12))
		# A long desk on either side. Its bench is no obstacle: whoever has a place there has
		# to get to it (data/routines.json).
		row(out,Vector2(side*DESK,ROW[0]),Vector2(side*DESK,ROW[1]),.24)
	row(out,Vector2(-4.75,-3.62),Vector2(-2.75,-3.62),.26)
	out.append(Vector3(STOVE.x,STOVE.y,.42))
	out.append(Vector3(4.55,-3.1,.5))
	out.append(Vector3(4.6,2.9,.34))
	return out

func _ready():
	$Model.mesh = exterior()
	doors = [[Vector2(-DOOR,HALF.y),Vector2(DOOR,HALF.y)]]
	low = 3.5
	lintel = 2.2
	bar = .03
	thick = Vector3(.16,.16,EAVE)
	prepare(HALF,RIDGE+.2)
	if room:
		room.position.y = .012
		# The bell and the vane stand higher than the roof that is lifted.
		shell.material_override.set_shader_parameter("top",RIDGE+5.0)

func on_porch(local: Vector3,margin: float) -> bool:
	return absf(local.x)<1.6+margin and local.z>0 and local.z<5.9+margin

# ---------------------------------------------------------------- outside

func exterior() -> ArrayMesh:
	var f := Forge.new(122)
	footing(f)
	walls(f)
	roof(f)
	porch(f)
	turret(f)
	pipe(f,RIDGE-absf(STOVE.y)*PITCH-.3)
	return f.finish()

func footing(f):
	stones(f,HALF,0.0,1.2)

# Field stones, laid dry, all round but for the doorway in the south side.
static func stones(f,half: Vector2,door: float,wide: float):
	f.box(Vector3(0,-.2,0),Vector3(half.x*2+.12,.7,half.y*2+.12),STONE.darkened(.35))
	for wall in [[Vector3(-half.x,0,half.y+.06),Vector3.RIGHT,half.x*2],[Vector3(-half.x,0,-half.y-.06),Vector3.RIGHT,half.x*2],[Vector3(-half.x-.06,0,-half.y),Vector3.BACK,half.y*2],[Vector3(half.x+.06,0,-half.y),Vector3.BACK,half.y*2]]:
		for course in 2:
			var t := -.12*course
			while t<wall[2]:
				var w: float = f.rng.randf_range(.38,.74)
				var p: Vector3 = wall[0]+wall[1]*(t+w*.5)+Vector3.UP*(-.08+course*.27)
				var across: bool = wall[1]==Vector3.RIGHT
				if not (across and wall[0].z>0 and absf(p.x-door)<wide):
					f.box(p,Vector3(w-.03 if across else .2,.25,.2 if across else w-.03),STONE.lerp(Color("a39a80"),f.rng.randf()*.6),Basis(Vector3.UP,f.rng.randf_range(-.03,.03)),.2)
				t += w

func walls(f):
	var y := (EAVE+.3)*.5
	for side in [-1.0,1.0]:
		f.box(Vector3(0,y,side*(HALF.y-.08)),Vector3(HALF.x*2-.1,EAVE-.3,.16),LIME,Basis.IDENTITY,.03)
		f.box(Vector3(side*(HALF.x-.08),y,0),Vector3(.16,EAVE-.3,HALF.y*2-.1),LIME,Basis.IDENTITY,.03)
		# The gable over it, with a little round of boards under the ridge.
		var x: float = side*HALF.x
		var up := RIDGE-.15
		f.plate(Vector3(x,EAVE,-HALF.y),Vector3(x,EAVE,HALF.y),Vector3(x,up,0),Vector3(x,up,0),Vector3(side,0,0),LIME)
		f.place = Transform3D(Basis(Vector3.UP,side*PI*.5),Vector3(x,0,0))
		beam(f,Vector3(-HALF.y,EAVE,.03),Vector3(HALF.y,EAVE,.03),.22)
		for p in [-2.0,0.0,2.0]:
			beam(f,Vector3(p,EAVE,.03),Vector3(p,RIDGE-.2-absf(p)*PITCH,.03),.17)
		for way in [-1.0,1.0]:
			beam(f,Vector3(way*.15,EAVE+.1,.035),Vector3(way*1.9,EAVE+1.45,.035),.13)
			beam(f,Vector3(way*(HALF.y+OVER),RIDGE-.03-(HALF.y+OVER)*PITCH,OVER),Vector3(0,RIDGE-.03,OVER),.24)
		frame_wall(f,HALF.y,[0.0],SIDE)
		f.place = Transform3D.IDENTITY
	for side in [1.0,-1.0]:
		f.place = Transform3D(Basis.IDENTITY if side>0 else Basis(Vector3.UP,PI),Vector3(0,0,side*HALF.y))
		frame_wall(f,HALF.x,[-1.75,1.75] if side>0 else [-1.8,1.8],PAIR if side>0 else [])
		if side>0:
			doorway(f)
		f.place = Transform3D.IDENTITY

# A squared timber lying on a wall's face, a little proud of it.
static func beam(f,a: Vector3,b: Vector3,w: float,tone:=TIMBER,deep:=.12):
	var along := b-a
	f.box((a+b)*.5,Vector3(along.length()+w*.3,w,deep),tone,Basis(Vector3.BACK,atan2(along.y,along.x)))

# One wall in its own terms: x along it, y up, z out. Posts, rails, braces and windows.
func frame_wall(f,half: float,posts: Array,glass: Array):
	for x in [-half+.06,half-.06]+posts:
		beam(f,Vector3(x,.3,.03),Vector3(x,EAVE,.03),.2)
	beam(f,Vector3(-half,.36,.03),Vector3(half,.36,.03),.18)
	beam(f,Vector3(-half,EAVE-.05,.03),Vector3(half,EAVE-.05,.03),.2)
	for way in [-1.0,1.0]:
		beam(f,Vector3(way*(half-.12),.95,.02),Vector3(way*(half-.95),.4,.02),.12)
		for at in glass:
			window(f,way*at)
		if glass:
			var middle: float = way*(glass[0]+glass[1])*.5
			var wide: float = glass[1]-glass[0]+PANE.x*2
			f.box(Vector3(middle,SILL+PANE.y+.1,.06),Vector3(wide+.3,.14,.2),TIMBER)
			f.box(Vector3(middle,SILL-PANE.y-.1,.12),Vector3(wide+.36,.09,.34),OAK)
			# Shutters, fastened back.
			for end in [-1.0,1.0]:
				var x: float = middle+end*(wide*.5+.25)
				f.box(Vector3(x,SILL,.07),Vector3(.36,PANE.y*2+.1,.06),TEAL)
				for h in [-.38,.38]:
					f.box(Vector3(x,SILL+h,.11),Vector3(.33,.07,.03),TEAL.darkened(.25))
			# And something in flower under the south ones.
			if half>HALF.y:
				f.box(Vector3(middle,SILL-PANE.y-.2,.26),Vector3(wide*.86,.2,.24),OAK.darkened(.15))
				for i in 16:
					var p := Vector3(middle+(f.rng.randf()-.5)*wide*.8,SILL-PANE.y-.04+f.rng.randf()*.1,.26+(f.rng.randf()-.5)*.16)
					f.box(p,Vector3.ONE*f.rng.randf_range(.07,.13),[GREEN.darkened(.2),GREEN,Color("c4574b"),Color("e7c65a"),Color("dcd6ea")][i%5],Basis(Vector3(1,1,0).normalized(),f.rng.randf()*3))

func window(f,x: float):
	f.box(Vector3(x,SILL,.02),Vector3(PANE.x*2+.14,PANE.y*2+.14,.12),TIMBER)
	f.box(Vector3(x,SILL,.045),Vector3(PANE.x*2,PANE.y*2,.10),Color("8fa7a6"),Basis.IDENTITY,.04)
	f.box(Vector3(x,SILL,.08),Vector3(.045,PANE.y*2,.06),PALE)
	for h in [-.21,.21]:
		f.box(Vector3(x,SILL+h,.08),Vector3(PANE.x*2,.04,.06),PALE)

func doorway(f):
	f.box(Vector3(0,1.15,.0),Vector3(DOOR*2,2.3,.1),Color("1d1713"),Basis.IDENTITY,0)
	for side in [-1.0,1.0]:
		f.box(Vector3(side*(DOOR+.1),1.18,.06),Vector3(.2,2.36,.24),TIMBER)
	f.box(Vector3(0,2.36,.06),Vector3(DOOR*2+.5,.2,.26),TIMBER)
	# The door stands open against the wall. It has not been shut in years.
	f.box(Vector3(1.48,1.14,.24),Vector3(.9,2.16,.08),TEAL)
	for h in [.45,1.15,1.85]:
		f.box(Vector3(1.48,h,.30),Vector3(.84,.09,.04),IRON)
	f.box(Vector3(1.84,1.1,.33),Vector3(.07,.12,.06),BRASS)

func roof(f):
	shingles(f,HALF+Vector2.ONE*OVER,RIDGE,PITCH,13)

# Shingles in courses, the lower ones over the wall, with moss in the damp: half of it is out
# metres long, either side of a ridge from west to east.
static func shingles(f,out: Vector2,ridge: float,pitch: float,courses: int):
	for side in [-1.0,1.0]:
		f.plate(Vector3(-out.x,ridge-.1,0),Vector3(out.x,ridge-.1,0),Vector3(out.x,ridge-.1-out.y*pitch,side*out.y),Vector3(-out.x,ridge-.1-out.y*pitch,side*out.y),Vector3(0,-1,0),TIMBER)
		for i in courses:
			var a := out.y*i/courses
			var b := out.y*(i+1)/courses+.07
			var x: float = -out.x-f.rng.randf()*.3
			while x<out.x:
				var w: float = f.rng.randf_range(.36,.62)
				var l := maxf(x,-out.x)
				var r := minf(x+w-.025,out.x)
				x += w
				if r-l<.06:
					continue
				var tone: Color = Color(["7c4b38","87533b","6f4434","935f45","76503f"][f.rng.randi()%5])
				if f.rng.randf()<.10+.10*i/courses:
					tone = tone.lerp(Color("6f7f43"),f.rng.randf_range(.35,.8))
				var drop: float = f.rng.randf_range(-.02,.03)
				var top := Vector3(l,ridge-a*pitch,side*a)
				var end := Vector3(l,ridge+.055-(b+drop)*pitch,side*(b+drop))
				var wide := Vector3(r-l,0,0)
				f.plate(top,top+wide,end+wide,end,Vector3(0,1,side),tone)
				f.plate(end,end+wide,end+wide-Vector3(0,.085,0),end-Vector3(0,.085,0),Vector3(0,0,side),tone.darkened(.38))
		f.box(Vector3(0,ridge-.12-out.y*pitch,side*(out.y-.06)),Vector3(out.x*2,.16,.09),TIMBER)
	var many := roundi(out.x*2/.56)
	for i in many:
		f.box(Vector3((i+.5)*out.x*2/many-out.x,ridge+.03,0),Vector3(out.x*2/many-.02,.13,.34),Color("6b4133"),Basis.IDENTITY,.25)

func porch(f):
	# A flagged step, two posts and a small roof of its own.
	f.box(Vector3(0,-.13,4.86),Vector3(3.3,.26,1.75),STONE.darkened(.1))
	for i in 6:
		f.box(Vector3((i%3-1)*1.08,.004,4.42+(i/3)*.82),Vector3(1.03,.02,.78),STONE.lightened(.08),Basis.IDENTITY,.14)
	for side in [-1.0,1.0]:
		f.box(Vector3(side*1.34,.14,5.35),Vector3(.3,.28,.3),STONE)
		f.box(Vector3(side*1.34,1.28,5.35),Vector3(.17,2.2,.17),TIMBER)
		f.box(Vector3(side*1.34,2.36,4.66),Vector3(.16,.16,1.6),TIMBER)
		f.place = Transform3D(Basis.IDENTITY,Vector3(0,0,5.35))
		beam(f,Vector3(side*1.3,1.85,0),Vector3(side*.85,2.32,0),.11)
		f.place = Transform3D.IDENTITY
		for i in 5:
			var a := 1.78*i/5
			var b := 1.78*(i+1)/5+.05
			var z := 3.3
			while z<5.72:
				var d: float = f.rng.randf_range(.34,.55)
				var end := minf(z+d-.02,5.75)
				var tone := Color(["7c4b38","87533b","6f4434","935f45"][f.rng.randi()%4])
				f.plate(Vector3(side*a,3.5-a*.66,z),Vector3(side*a,3.5-a*.66,end),Vector3(side*b,3.54-b*.66,end),Vector3(side*b,3.54-b*.66,z),Vector3(side,1,0),tone)
				f.plate(Vector3(side*b,3.54-b*.66,z),Vector3(side*b,3.54-b*.66,end),Vector3(side*b,3.47-b*.66,end),Vector3(side*b,3.47-b*.66,z),Vector3(side,0,0),tone.darkened(.35))
				z += d
		f.place = Transform3D(Basis.IDENTITY,Vector3(0,0,5.62))
		beam(f,Vector3(side*1.8,2.27,0),Vector3(0,3.44,0),.17)
		f.place = Transform3D.IDENTITY
	f.box(Vector3(0,2.42,5.35),Vector3(2.85,.16,.18),TIMBER)
	f.plate(Vector3(-1.5,2.42,5.33),Vector3(1.5,2.42,5.33),Vector3(0,3.42,5.33),Vector3(0,3.42,5.33),Vector3(0,0,1),LIME)
	f.box(Vector3(0,3.53,4.5),Vector3(.2,.12,2.5),Color("6b4133"))
	# What is taught here, for those who can't read yet.
	f.place = Transform3D(Basis.IDENTITY,Vector3(0,2.82,5.38))
	sign_of_three(f,.30,TIMBER)
	f.place = Transform3D.IDENTITY

# A triangle with a disc at each corner: green, gold and pale.
static func sign_of_three(f,r: float,line: Color):
	var p := []
	for i in 3:
		var a := PI*.5+i*TAU/3
		p.append(Vector3(cos(a)*r,sin(a)*r,.02))
	for i in 3:
		beam(f,p[i],p[(i+1)%3],r*.10,line,.03)
	for i in 3:
		f.disc(p[i]+Vector3(0,0,.03),Vector3.BACK,r*.30,[NIGHT.lightened(.45),GREEN,GOLD][i],10)

func turret(f):
	var y := RIDGE-.45
	f.box(Vector3(0,y+.45,0),Vector3(1.0,1.0,1.0),LIME)
	for side in [-1.0,1.0]:
		for end in [-1.0,1.0]:
			f.box(Vector3(side*.45,y+1.1,end*.45),Vector3(.14,2.3,.14),TIMBER)
	for h in [.95,1.0]:
		f.box(Vector3(0,y+h,0),Vector3(1.16,.1,1.16),OAK)
	f.box(Vector3(0,y+2.12,0),Vector3(.12,.12,.98),TIMBER)
	# The bell hangs a little crooked.
	f.place = Transform3D(Basis(Vector3.BACK,.10),Vector3(0,y+2.08,0))
	f.stick(Vector3(0,0,0),Vector3(0,-.16,0),.05,.10,BRASS.darkened(.1),10)
	f.stick(Vector3(0,-.14,0),Vector3(0,-.46,0),.15,.20,BRASS,10)
	f.stick(Vector3(0,-.46,0),Vector3(0,-.58,0),.20,.29,BRASS.lightened(.1),10)
	f.stick(Vector3(0,-.5,0),Vector3(0,-.68,0),.035,.05,IRON,6)
	f.place = Transform3D.IDENTITY
	var top := y+2.3
	for i in 4:
		var turn := Basis(Vector3.UP,i*PI*.5)
		for k in 4:
			var a := .76*(1.0-k/4.0)
			var b := .76*(1.0-(k+1)/4.0)
			var low_ := top+k*.30
			f.plate(turn*Vector3(-a,low_,a),turn*Vector3(a,low_,a),turn*Vector3(b,low_+.33,b),turn*Vector3(-b,low_+.33,b),turn*Vector3(0,1,1),Color(["7c4b38","87533b","6f4434","8a5a44"][k]))
			f.plate(turn*Vector3(-a,low_,a),turn*Vector3(a,low_,a),turn*Vector3(a,low_-.06,a),turn*Vector3(-a,low_-.06,a),turn*Vector3(0,0,1),Color("4d2f26"))
	# A weathervane: the Moon running before the Sun, who gains on him every day.
	top += 1.2
	f.stick(Vector3(0,top-.1,0),Vector3(0,top+.9,0),.022,.016,IRON,6)
	f.box(Vector3(0,top+.55,0),Vector3(1.0,.035,.03),IRON)
	f.place = Transform3D(Basis.IDENTITY,Vector3(.42,top+.72,0))
	for way in [-1.0,1.0]:
		f.disc(Vector3(0,0,way*.015),Vector3(0,0,way),.15,BRASS,10)
	f.place = Transform3D(Basis.IDENTITY,Vector3(-.42,top+.72,0))
	for i in 7:
		var a := -.9+i*.3+PI
		f.box(Vector3(cos(a)*.13+.05,sin(a)*.13,0),Vector3(.03+.035*(1-absf(i-3)/3.5),.055,.03),CHALK.darkened(.1),Basis(Vector3.BACK,a))
	f.place = Transform3D.IDENTITY

# The stove's, out through the roof.
func pipe(f,from: float):
	f.stick(Vector3(STOVE.x,from,STOVE.y),Vector3(STOVE.x,from+1.35,STOVE.y),.11,.11,IRON,8)
	f.stick(Vector3(STOVE.x,from+1.45,STOVE.y),Vector3(STOVE.x,from+1.62,STOVE.y),.20,.03,IRON.lightened(.06),8)

# ---------------------------------------------------------------- the room

func interior() -> ArrayMesh:
	var f := Forge.new(37)
	f.box(Vector3(0,-.23,0),Vector3(HALF.x*2+.3,.4,HALF.y*2+.3),STONE.darkened(.3))
	boards(f,HALF,30)
	rug(f)
	# High behind, low before, as the camera looks from the south and the east.
	var high := 2.42
	room_wall(f,Vector3(0,0,-HALF.y),0,HALF.x,high,LIME)
	room_wall(f,Vector3(-HALF.x,0,0),PI*.5,HALF.y,high,LIME)
	room_wall(f,Vector3(HALF.x,0,0),-PI*.5,HALF.y,.46,LIME)
	for side in [-1.0,1.0]:
		var wide := HALF.x-DOOR
		f.box(Vector3(side*(DOOR+wide*.5),.2,HALF.y),Vector3(wide,.44,.2),LIME)
		f.box(Vector3(side*(DOOR+wide*.5),.45,HALF.y),Vector3(wide+.06,.07,.27),OAK)
		f.box(Vector3(side*DOOR,.3,HALF.y),Vector3(.2,.72,.3),TIMBER)
	f.box(Vector3(0,.004,HALF.y+.05),Vector3(DOOR*2,.03,.34),STONE.lightened(.1))
	blackboard(f)
	shelves(f)
	for side in [-1.0,1.0]:
		pupils(f,side)
	windows(f)
	stove(f)
	orrery(f)
	chart(f)
	corner(f)
	# What she stands on. She says it is for the children, so that they can see her.
	f.box(Vector3(.95,.16,-2.98),Vector3(.78,.32,.6),PALE)
	for x in [-.30,.30]:
		f.box(Vector3(.95+x,.17,-2.67),Vector3(.09,.33,.05),OAK)
	f.box(Vector3(.95,.335,-2.98),Vector3(.84,.03,.66),PALE.lightened(.08))
	return f.finish()

static func boards(f,half: Vector2,many: int):
	for i in many:
		var z := -half.y+(i+.5)*half.y*2/many
		var x: float = -half.x-f.rng.randf()*2.2
		while x<half.x:
			var w: float = f.rng.randf_range(1.9,3.3)
			var l := maxf(x,-half.x)
			var r := minf(x+w,half.x)
			x += w
			if r-l>.1:
				f.box(Vector3((l+r)*.5,-.03,z),Vector3(r-l-.014,.06,half.y*2/many-.012),PALE.darkened(f.rng.randf_range(.04,.24)),Basis.IDENTITY,.03)

# Round and worn, in the three colours, with everybody's path to the board across it.
func rug(f):
	var at := Vector3(0,.012,-.55)
	f.disc(at,Vector3.UP,1.72,Color("5b3a32"),36)
	f.disc(at+Vector3.UP*.010,Vector3.UP,1.62,Color("d9c69a"),36)
	for i in 36:
		var a := i*TAU/36
		var b := (i+1)*TAU/36
		var tone: Color = [Color("7f9460"),Color("c9a35a"),Color("6e8496")][(i/12+2)%3].darkened(f.rng.randf()*.10)
		f.plate(at+Vector3(cos(a)*.62,.020,sin(a)*.62),at+Vector3(cos(b)*.62,.020,sin(b)*.62),at+Vector3(cos(b)*1.5,.020,sin(b)*1.5),at+Vector3(cos(a)*1.5,.020,sin(a)*1.5),Vector3.UP,tone)
	f.disc(at+Vector3.UP*.030,Vector3.UP,.50,Color("7a4638"),28)
	f.disc(at+Vector3.UP*.040,Vector3.UP,.16,Color("d9c69a"),16)

# One wall from inside, turned to face the room: x along it, y up, z into the room.
static func room_wall(f,at: Vector3,turn: float,half: float,high: float,tone: Color):
	f.place = Transform3D(Basis(Vector3.UP,turn),at)
	f.box(Vector3(0,high*.5,0),Vector3(half*2+.2,high,.2),tone,Basis.IDENTITY,.04)
	f.box(Vector3(0,high+.03,0),Vector3(half*2+.3,.1,.28),OAK)
	if high>1:
		# Boarded to the height of a pupil with something in their hands.
		for i in int(half*2/.3):
			f.box(Vector3(-half+(i+.5)*.3,.42,.115),Vector3(.28,.84,.04),OAK.lightened(.06),Basis.IDENTITY,.16)
		f.box(Vector3(0,.87,.13),Vector3(half*2,.07,.08),TIMBER)
		for x in [-half+.1,half-.1]:
			f.box(Vector3(x,high*.5,.10),Vector3(.2,high,.08),TIMBER)
	f.place = Transform3D.IDENTITY

func blackboard(f):
	f.place = Transform3D(Basis.IDENTITY,Vector3(0,1.62,-HALF.y+.14))
	f.box(Vector3.ZERO,Vector3(3.0,1.36,.06),OAK)
	f.box(Vector3(0,0,.035),Vector3(2.78,1.14,.03),SLATE,Basis.IDENTITY,.02)
	f.box(Vector3(0,-.70,.09),Vector3(2.9,.05,.16),PALE)
	for i in 4:
		f.box(Vector3(-.9+i*.22,-.66,.11),Vector3(.11,.03,.03),[CHALK,GOLD.lightened(.3),CHALK,GREEN.lightened(.3)][i])
	f.place.origin.z += .056
	# The figure from the manual, by a practised hand.
	var c := Vector3(-.62,-.06,0)
	var p := [c+Vector3(0,.42,0),c+Vector3(-.46,-.36,0),c+Vector3(.46,-.36,0)]
	for i in 3:
		beam(f,p[i],p[(i+1)%3],.028,CHALK,.008)
	f.disc(p[0]+Vector3(0,.0,.01),Vector3.BACK,.085,CHALK,12)
	f.disc(p[1]+Vector3(0,.0,.01),Vector3.BACK,.085,GREEN.lightened(.25),12)
	f.disc(p[2]+Vector3(0,.0,.01),Vector3.BACK,.085,GOLD.lightened(.2),12)
	f.disc(c+Vector3(0,-.1,.01),Vector3.BACK,.035,CHALK,8)
	beam(f,c+Vector3(.06,-.13,0),c+Vector3(.26,-.25,0),.022,CHALK,.008)
	# Lines of writing beside it, and a place where somebody has rubbed something out.
	for i in 5:
		if i==2:
			continue
		var x := .22
		while x<1.2-(.3 if i==4 else 0.0):
			var w: float = f.rng.randf_range(.06,.20)
			f.box(Vector3(x+w*.5,.38-i*.18,0),Vector3(w,.035,.008),CHALK.darkened(.12))
			x += w+.05
	f.box(Vector3(.66,.02,-.002),Vector3(.95,.15,.006),SLATE.lightened(.13),Basis(Vector3.BACK,.04),.02)
	f.place = Transform3D.IDENTITY

func shelves(f):
	f.place = Transform3D(Basis.IDENTITY,Vector3(-3.75,0,-HALF.y+.34))
	for x in [-1.1,0.0,1.1]:
		f.box(Vector3(x,1.02,0),Vector3(.07,2.04,.4),OAK)
	f.box(Vector3(0,1.02,-.17),Vector3(2.2,2.0,.04),TIMBER)
	for h in [.08,.56,1.04,1.52,2.04]:
		f.box(Vector3(0,h,0),Vector3(2.3,.05,.42),OAK)
	for shelf in 4:
		for bay in [-1.0,1.0]:
			var x: float = bay*.55-.48
			while x<bay*.55+.42:
				var w: float = f.rng.randf_range(.05,.10)
				if f.rng.randf()<.14:
					x += .12
					continue
				var h: float = f.rng.randf_range(.24,.37)
				f.box(Vector3(x+w*.5,.11+shelf*.48+h*.5,.03),Vector3(w-.008,h,.27),Color(["2c6168","6b4a33","5c2530","7a6a3c","3d4a63","87543b","586b46"][f.rng.randi()%7]),Basis(Vector3.BACK,f.rng.randf_range(-.06,.06)))
				x += w
	# On top: a globe that is mostly sea, and a fish somebody is proud of.
	f.stick(Vector3(-.6,2.07,0),Vector3(-.6,2.16,0),.10,.03,OAK,8)
	ball(f,Vector3(-.6,2.31,0),.17,Color("6f9aa3"),GREEN)
	f.stick(Vector3(.35,2.16,.02),Vector3(.75,2.2,.02),.03,.09,Color("8fa0a0"),7)
	f.stick(Vector3(.75,2.2,.02),Vector3(.98,2.17,.02),.09,.02,Color("8fa0a0"),7)
	f.place = Transform3D.IDENTITY

# A faceted ball, here and there in a second colour.
static func ball(f,at: Vector3,r: float,tone: Color,spots:=Color.TRANSPARENT):
	for i in 5:
		for k in 9:
			var corners := []
			for step in [[i,k],[i,k+1],[i+1,k+1],[i+1,k]]:
				var up: float = -PI*.5+step[0]*PI/5
				var round_: float = step[1]*TAU/9
				corners.append(at+Vector3(cos(up)*cos(round_),sin(up),cos(up)*sin(round_))*r)
			var shade := tone if spots.a<.5 or f.rng.randf()<.7 else spots
			f.plate(corners[0],corners[1],corners[2],corners[3],(corners[0]+corners[2])*.5-at,shade.darkened(f.rng.randf()*.14))

# A bench along the wall and a long desk before it, with what they are at.
func pupils(f,side: float):
	var z: float = (ROW[0]+ROW[1])*.5
	var long: float = ROW[1]-ROW[0]+.35
	f.box(Vector3(side*BENCH,.33,z),Vector3(.38,.06,long),OAK)
	f.box(Vector3(side*DESK,.60,z),Vector3(.52,.05,long),PALE,Basis(Vector3.BACK,side*.10))
	f.box(Vector3(side*(DESK-.23),.38,z),Vector3(.04,.40,long-.1),OAK.darkened(.08))
	for end in [-1.0,0.0,1.0]:
		f.box(Vector3(side*DESK,.28,z+end*(long*.5-.1)),Vector3(.36,.56,.07),OAK)
		f.box(Vector3(side*BENCH,.15,z+end*(long*.5-.1)),Vector3(.30,.30,.07),OAK)
	# Two sit with their backs to the sun. Four asked for the other side, where you look at the
	# windows it comes up in.
	for i in (4 if side<0 else 2):
		var at := Vector3(side*DESK,.645,SEATS[0 if side<0 else 1][i])
		var turn := Basis(Vector3.BACK,side*.10)
		if i%2==0:
			# A slate with a sum that hasn't come out.
			f.box(at,Vector3(.28,.02,.34),OAK,turn)
			f.box(at+Vector3(0,.008,0),Vector3(.23,.02,.28),SLATE,turn,.02)
			for k in 3:
				f.box(at+Vector3((k-1)*.06,.02,-.02),Vector3(.014,.006,.16-.04*k),CHALK,turn)
		else:
			for way in [-1.0,1.0]:
				f.box(at+Vector3(0,.012,way*.10),Vector3(.26,.02,.19),Color("eadfc0"),turn*Basis(Vector3.RIGHT,-way*.12))
		f.stick(at+Vector3(side*-.14,.0,.24),at+Vector3(side*-.14,.08,.24),.032,.028,NIGHT,6)
	if side>0:
		# Somebody's dinner, and somebody's frog.
		ball(f,Vector3(DESK+.05,.69,.28),.055,Color("a5452f"))
		f.box(Vector3(DESK-.02,.67,-.80),Vector3(.10,.06,.09),Color("5f8a3c"))

func windows(f):
	f.place = Transform3D(Basis(Vector3.UP,PI*.5),Vector3(-HALF.x,0,0))
	for way in [-1.0,1.0]:
		for at in SIDE:
			f.box(Vector3(way*at,SILL,.06),Vector3(PANE.x*2+.16,PANE.y*2+.16,.12),OAK)
			f.box(Vector3(way*at,SILL,.085),Vector3(PANE.x*2,PANE.y*2,.10),Color("c9d8cf"),Basis.IDENTITY,.03)
			f.box(Vector3(way*at,SILL,.12),Vector3(.04,PANE.y*2,.06),PALE)
			for h in [-.21,.21]:
				f.box(Vector3(way*at,SILL+h,.12),Vector3(PANE.x*2,.035,.06),PALE)
		f.box(Vector3(way*(SIDE[0]+SIDE[1])*.5,SILL-PANE.y-.1,.17),Vector3(2.0,.06,.24),PALE)
	# Jars on the sill, each with something in it that was asked about.
	for i in 5:
		var x := 1.05+i*.28
		f.stick(Vector3(x,SILL-PANE.y-.07,.2),Vector3(x,SILL-PANE.y+.12,.2),.07,.065,[Color("9fb7a4"),Color("c7a15a"),Color("8aa3b8"),Color("b9836c"),Color("9fb7a4")][i],7)
		f.stick(Vector3(x,SILL-PANE.y+.12,.2),Vector3(x,SILL-PANE.y+.15,.2),.055,.055,OAK,7)
	f.place = Transform3D.IDENTITY

func stove(f):
	var at := Vector3(STOVE.x,0,STOVE.y)
	f.box(at+Vector3(0,.01,0),Vector3(1.2,.05,1.2),STONE)
	for x in [-.24,.24]:
		for z in [-.2,.2]:
			f.box(at+Vector3(x,.1,z),Vector3(.07,.18,.07),IRON)
	f.stick(at+Vector3(0,.17,0),at+Vector3(0,.78,0),.36,.33,IRON,12)
	f.stick(at+Vector3(0,.78,0),at+Vector3(0,.86,0),.40,.38,IRON.lightened(.05),12)
	f.stick(at+Vector3(0,.3,0),at+Vector3(0,.34,0),.375,.375,IRON.lightened(.12),12)
	# The fire door looks into the room, where the camera and the cold feet are.
	f.box(at+Vector3(.26,.45,.24),Vector3(.30,.26,.05),Color("f0913a"),Basis(Vector3.UP,PI*.25),.06)
	for k in [-.07,0.0,.07]:
		f.box(at+Vector3(.275+k*.7,.45,.255-k*.7),Vector3(.028,.28,.05),IRON,Basis(Vector3.UP,PI*.25))
	f.stick(at+Vector3(-.1,.84,-.06),at+Vector3(-.1,2.42,-.06),.085,.085,IRON,8)
	# A kettle, and mittens.
	f.stick(at+Vector3(.14,.87,.06),at+Vector3(.14,1.02,.06),.12,.09,Color("8b4a2c"),8)
	f.stick(at+Vector3(.24,.95,.06),at+Vector3(.33,1.03,.06),.025,.018,Color("8b4a2c"),5)
	f.stick(at+Vector3(.14,1.02,.06),at+Vector3(.14,1.06,.06),.05,.02,BRASS,6)
	for i in 7:
		f.stick(Vector3(STOVE.x-.30+f.rng.randf()*.12,.07+(i%3)*.12,STOVE.y+.72+(i/3)*.11),Vector3(STOVE.x+.32,.07+(i%3)*.12,STOVE.y+.72+(i/3)*.11),.055,.055,Color("8a6a4a"),6)

# The Sun in the middle of a table, for the sake of the argument. The book beside it puts
# an island there.
func orrery(f):
	var at := Vector3(4.55,0,-3.1)
	f.stick(at,at+Vector3(0,.07,0),.34,.30,OAK,8)
	f.stick(at+Vector3(0,.07,0),at+Vector3(0,.66,0),.07,.09,OAK,8)
	f.stick(at+Vector3(0,.66,0),at+Vector3(0,.72,0),.50,.52,PALE,14)
	var top := at+Vector3(0,.72,0)
	f.stick(top,top+Vector3(0,.08,0),.15,.11,BRASS.darkened(.15),10)
	f.stick(top+Vector3(0,.08,0),top+Vector3(0,.62,0),.02,.016,BRASS,6)
	ball(f,top+Vector3(0,.42,0),.12,Color("6f9aa3"),GREEN)
	for ring in [[.30,.30,.16],[.46,.50,-.2]]:
		var tilt := Basis(Vector3.BACK,ring[2])
		for i in 20:
			var a := i*TAU/20
			var b := (i+1)*TAU/20
			f.tube(top+Vector3(0,.42,0)+tilt*Vector3(cos(a)*ring[0],0,sin(a)*ring[0]),top+Vector3(0,.42,0)+tilt*Vector3(cos(b)*ring[0],0,sin(b)*ring[0]),.012,.012,BRASS,4)
	ball(f,top+Vector3(0,.42,0)+Basis(Vector3.BACK,.16)*Vector3(.21,0,.21),.055,CHALK)
	ball(f,top+Vector3(0,.42,0)+Basis(Vector3.BACK,-.2)*Vector3(-.38,0,.26),.10,Color("f2c14e"))

# The islands, as far as anybody here has rowed.
func chart(f):
	f.place = Transform3D(Basis.IDENTITY,Vector3(3.35,1.62,-HALF.y+.14))
	f.box(Vector3.ZERO,Vector3(2.5,1.3,.03),Color("e7d7ae"),Basis.IDENTITY,.03)
	for h in [-.66,.66]:
		f.stick(Vector3(-1.32,h,.02),Vector3(1.32,h,.02),.035,.035,OAK,6)
	f.box(Vector3(0,0,.018),Vector3(2.3,1.1,.01),Color("a9c0b6"),Basis.IDENTITY,.03)
	for land in [[-.75,.12,.34],[-.48,.28,.22],[-.25,-.18,.16],[.15,.1,.12],[.42,-.26,.2],[.72,.2,.28],[.95,-.05,.15],[-.9,-.32,.13]]:
		f.disc(Vector3(land[0],land[1],.027),Vector3.BACK,land[2],Color("c9b67c").lerp(GREEN,f.rng.randf()*.5),7)
	for i in 9:
		f.box(Vector3(-.5+i*.14,.02+sin(i*.9)*.16,.033),Vector3(.07,.016,.006),Color("8e3b2e"),Basis(Vector3.BACK,cos(i*.9)*.7))
	f.place = Transform3D.IDENTITY

# What they came in with: coats, boots, and a boat.
func corner(f):
	var at := Vector3(4.6,0,2.9)
	f.stick(at,at+Vector3(0,.06,0),.30,.26,OAK,8)
	f.stick(at+Vector3(0,.06,0),at+Vector3(0,1.5,0),.045,.035,OAK,7)
	for i in 4:
		var turn := Basis(Vector3.UP,.5+i*PI*.5)
		f.stick(at+Vector3(0,1.38,0),at+turn*Vector3(.20,1.48,0),.02,.02,OAK,5)
		if i<3:
			var tone: Color = [Color("7b4a3a"),Color("4f6672"),Color("8a7d4c")][i]
			f.stick(at+turn*Vector3(.18,1.44,0),at+turn*Vector3(.24,.72,0),.07,.17,tone,7)
	for i in 4:
		for foot in [0.0,.13]:
			f.box(Vector3(2.6+i*.42+foot,.09,3.68),Vector3(.10,.17,.12),Color("5a3d2a").lightened(.05*i),Basis.IDENTITY,.2)
			f.box(Vector3(2.6+i*.42+foot,.045,3.60),Vector3(.10,.08,.15),Color("4a3222").lightened(.05*i))
	f.place = Transform3D(Basis(Vector3.UP,.5),Vector3(3.6,.0,2.75))
	f.box(Vector3(0,.07,0),Vector3(.5,.10,.17),Color("8b4a2c"))
	f.stick(Vector3(0,.1,0),Vector3(0,.5,0),.014,.010,OAK,5)
	f.plate(Vector3(.02,.46,0),Vector3(.02,.16,0),Vector3(.24,.17,.02),Vector3(.24,.17,.02),Vector3(0,0,1),CHALK)
	f.plate(Vector3(.02,.46,0),Vector3(.02,.16,0),Vector3(.24,.17,.02),Vector3(.24,.17,.02),Vector3(0,0,-1),CHALK)
	f.place = Transform3D.IDENTITY
