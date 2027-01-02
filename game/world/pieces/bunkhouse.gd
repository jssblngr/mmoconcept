@tool
extends "res://world/pieces/walk_in.gd"

# Where four of the pupils live (0.125), across the yard from the school. One room with four
# cots in it. The big window is in the east end, and everything lies that way round.
#
# Nothing in here is explained anywhere a player reads. What it adds up to is in
# docs/lore.md, under the children at the school, which is spoilers.

const Forge = preload("res://world/pieces/forge.gd")
const School = preload("res://world/pieces/schoolhouse.gd")
const HALF := Vector2(3.2,2.8)
const DOOR_AT := 1.75
const DOOR := .82
const EAVE := 2.2
const PITCH := .78
const RIDGE := 4.62
const OVER := .42
const SILL := 1.38
const COTS := [-2.05,-.80,.45,1.70]   # south from the middle
const COT := Vector2(-2.28,.80)        # the middle of each from west to east, and its width
const LONG := 1.56
const CHAIR := Vector2(2.35,-1.55)
const TAR := Color("5b4a3a")
const WOOL := Color("8f8a78")
const LINEN := Color("ddd3bb")

func ramp() -> Vector3:
	return Vector3(HALF.x,HALF.y,0)

func automatic() -> Array:
	var out := []
	row(out,Vector2(-HALF.x,-HALF.y),Vector2(HALF.x,-HALF.y))
	row(out,Vector2(-HALF.x,-HALF.y),Vector2(-HALF.x,HALF.y))
	row(out,Vector2(HALF.x,-HALF.y),Vector2(HALF.x,HALF.y))
	row(out,Vector2(-HALF.x,HALF.y),Vector2(DOOR_AT-DOOR,HALF.y))
	row(out,Vector2(DOOR_AT+DOOR,HALF.y),Vector2(HALF.x,HALF.y))
	for z in COTS:
		row(out,Vector2(COT.x-.5,z),Vector2(COT.x+.65,z),.40)
	# Along the foot of them as well, or somebody squeezes in between two.
	row(out,Vector2(COT.x+.65,COTS[0]),Vector2(COT.x+.65,COTS[-1]),.40)
	out.append(Vector3(.45,-2.3,.34))
	return out

func _ready():
	$Model.mesh = exterior()
	doors = [[Vector2(DOOR_AT-DOOR,HALF.y),Vector2(DOOR_AT+DOOR,HALF.y)]]
	low = 2.9
	lintel = 2.05
	bar = .03
	thick = Vector3(.16,.16,EAVE)
	prepare(HALF,RIDGE+.2)
	if room:
		room.position.y = .012

func on_porch(local: Vector3,margin: float) -> bool:
	return absf(local.x-DOOR_AT)<1.2+margin and local.z>0 and local.z<4.3+margin

# Tarred boards on a stone footing. Somebody built it in a hurry, and well.
func exterior() -> ArrayMesh:
	var f := Forge.new(31)
	School.stones(f,HALF,DOOR_AT,1.0)
	f.box(Vector3(DOOR_AT,-.10,HALF.y+.42),Vector3(1.9,.22,.8),School.STONE)
	for side in [1.0,-1.0]:
		f.place = Transform3D(Basis.IDENTITY if side>0 else Basis(Vector3.UP,PI),Vector3(0,0,side*HALF.y))
		boarded(f,HALF.x,false)
		if side>0:
			window(f,-1.35)
			doorway(f)
		f.place = Transform3D(Basis(Vector3.UP,side*PI*.5),Vector3(side*HALF.x,0,0))
		boarded(f,HALF.y,true)
		if side>0:
			# The best window in the place. They were asked where they would like it.
			for x in [-.46,.46]:
				window(f,x,false)
			f.box(Vector3(0,SILL-.72,.10),Vector3(2.0,.08,.3),School.OAK)
			f.box(Vector3(0,SILL+.72,.06),Vector3(2.0,.13,.2),School.TIMBER)
		for way in [-1.0,1.0]:
			School.beam(f,Vector3(way*(HALF.y+OVER),RIDGE-.03-(HALF.y+OVER)*PITCH,OVER),Vector3(0,RIDGE-.03,OVER),.2)
		f.place = Transform3D.IDENTITY
	School.shingles(f,HALF+Vector2.ONE*OVER,RIDGE,PITCH,9)
	f.stick(Vector3(.45,RIDGE-2.3*PITCH-.3,-2.3),Vector3(.45,RIDGE+.35,-2.3),.09,.09,School.IRON,8)
	f.stick(Vector3(.45,RIDGE+.43,-2.3),Vector3(.45,RIDGE+.57,-2.3),.17,.03,School.IRON.lightened(.06),8)
	return f.finish()

func boarded(f,half: float,gable: bool):
	var many := roundi(half*2/.27)
	for i in many:
		var x := (i+.5)*half*2/many-half
		var top := EAVE if not gable else RIDGE-.16-absf(x)*PITCH
		f.box(Vector3(x,(top+.26)*.5,-.03),Vector3(half*2/many-.012,top-.26,.10),TAR.lerp(Color("77624b"),f.rng.randf()*.5),Basis.IDENTITY,.08)
	School.beam(f,Vector3(-half,.34,.03),Vector3(half,.34,.03),.16)
	School.beam(f,Vector3(-half,EAVE-.05,.03),Vector3(half,EAVE-.05,.03),.16)
	for x in [-half+.05,half-.05]:
		School.beam(f,Vector3(x,.3,.03),Vector3(x,EAVE,.03),.17)

func window(f,x: float,framed:=true):
	f.box(Vector3(x,SILL,.02),Vector3(.94,1.38,.12),School.TIMBER)
	f.box(Vector3(x,SILL,.05),Vector3(.80,1.24,.10),Color("8fa7a6"),Basis.IDENTITY,.04)
	f.box(Vector3(x,SILL,.08),Vector3(.045,1.24,.06),School.PALE)
	for h in [-.21,.21]:
		f.box(Vector3(x,SILL+h,.08),Vector3(.80,.04,.06),School.PALE)
	if framed:
		f.box(Vector3(x,SILL-.72,.10),Vector3(1.06,.08,.26),School.OAK)

func doorway(f):
	f.box(Vector3(DOOR_AT,1.03,0),Vector3(DOOR*2,2.06,.12),Color("1d1713"),Basis.IDENTITY,0)
	for side in [-1.0,1.0]:
		f.box(Vector3(DOOR_AT+side*(DOOR+.08),1.06,.06),Vector3(.16,2.12,.22),School.TIMBER)
	f.box(Vector3(DOOR_AT,2.11,.06),Vector3(DOOR*2+.4,.16,.24),School.TIMBER)
	f.box(Vector3(DOOR_AT-DOOR-.52,1.03,.22),Vector3(.86,1.96,.07),Color("7a6a3c"))
	for h in [.42,1.62]:
		f.box(Vector3(DOOR_AT-DOOR-.52,h,.27),Vector3(.80,.08,.04),School.IRON)

# ---------------------------------------------------------------- the room

func interior() -> ArrayMesh:
	var f := Forge.new(53)
	f.box(Vector3(0,-.23,0),Vector3(HALF.x*2+.3,.4,HALF.y*2+.3),School.STONE.darkened(.3))
	School.boards(f,HALF,20)
	var wall := Color("c9b994")
	School.room_wall(f,Vector3(0,0,-HALF.y),0,HALF.x,2.2,wall)
	School.room_wall(f,Vector3(-HALF.x,0,0),PI*.5,HALF.y,2.2,wall)
	School.room_wall(f,Vector3(HALF.x,0,0),-PI*.5,HALF.y,.46,wall)
	for part in [[-HALF.x,DOOR_AT-DOOR],[DOOR_AT+DOOR,HALF.x]]:
		var wide: float = part[1]-part[0]
		f.box(Vector3(part[0]+wide*.5,.2,HALF.y),Vector3(wide,.44,.2),wall)
		f.box(Vector3(part[0]+wide*.5,.45,HALF.y),Vector3(wide+.06,.07,.27),School.OAK)
	for side in [-1.0,1.0]:
		f.box(Vector3(DOOR_AT+side*DOOR,.3,HALF.y),Vector3(.18,.72,.3),School.TIMBER)
	f.box(Vector3(DOOR_AT,.004,HALF.y+.05),Vector3(DOOR*2,.03,.34),School.STONE.lightened(.1))
	for i in 4:
		cot(f,COTS[i],i)
	stove(f)
	pegs(f)
	drawing(f)
	chair(f)
	f.box(Vector3(.7,.014,.1),Vector3(1.5,.024,2.6),Color("7a6a55"),Basis.IDENTITY,.06)
	for z in [-1.05,1.25]:
		f.box(Vector3(.7,.028,z),Vector3(1.44,.012,.07),Color("b9a98a"))
	return f.finish()

# A cot, made up as it was on the day they came. The blanket is at the foot, and folded.
func cot(f,z: float,i: int):
	var x := COT.x
	for end in [-1.0,1.0]:
		for side in [-1.0,1.0]:
			f.box(Vector3(x+end*(LONG*.5-.04),.27 if end<0 else .21,z+side*(COT.y*.5-.05)),Vector3(.07,.54 if end<0 else .42,.07),School.OAK)
	f.box(Vector3(x-LONG*.5+.03,.46,z),Vector3(.045,.20,COT.y-.1),School.OAK)
	f.box(Vector3(x,.24,z),Vector3(LONG,.09,COT.y-.08),School.PALE)
	f.box(Vector3(x,.33,z),Vector3(LONG-.08,.11,COT.y-.14),LINEN,Basis.IDENTITY,.05)
	f.box(Vector3(x-LONG*.5+.26,.415,z),Vector3(.30,.08,COT.y-.28),LINEN.lightened(.3),Basis(Vector3.UP,f.rng.randf_range(-.04,.04)))
	for k in 3:
		f.box(Vector3(x+LONG*.5+.16,.33+k*.045,z),Vector3(.24-.01*k,.042,COT.y-.26),WOOL.darkened(.05*k),Basis.IDENTITY,.05)
	f.box(Vector3(x+LONG*.5+.16,.15,z),Vector3(.27,.30,COT.y-.2),School.OAK.darkened(.1))
	# One keeps stones, one a wooden horse, one a candle end. The last has nothing out.
	var shelf := Vector3(-HALF.x+.2,.98,z)
	f.box(shelf,Vector3(.2,.035,.42),School.OAK)
	match i:
		0:
			for k in 4:
				School.ball(f,shelf+Vector3(0,.05,-.14+k*.095),.032+.008*(k%2),[Color("a59c8c"),Color("7c8790"),Color("c2b59a"),Color("8c6f5c")][k])
		1:
			f.box(shelf+Vector3(0,.12,0),Vector3(.05,.07,.16),School.PALE)
			f.box(shelf+Vector3(0,.18,.09),Vector3(.045,.10,.05),School.PALE,Basis(Vector3.RIGHT,.4))
			for k in [-.06,.06]:
				f.box(shelf+Vector3(0,.05,k),Vector3(.045,.08,.025),School.PALE)
		2:
			f.stick(shelf+Vector3(0,.02,0),shelf+Vector3(0,.04,0),.05,.05,School.BRASS,8)
			f.stick(shelf+Vector3(0,.04,0),shelf+Vector3(0,.10,0),.022,.02,LINEN.lightened(.4),6)

# Never lit. The wood beside it is still tied up as it was brought.
func stove(f):
	var at := Vector3(.45,0,-2.3)
	f.box(at+Vector3(0,.01,0),Vector3(.9,.05,.9),School.STONE)
	f.stick(at+Vector3(0,.05,0),at+Vector3(0,.68,0),.28,.26,School.IRON,10)
	f.stick(at+Vector3(0,.68,0),at+Vector3(0,.74,0),.31,.30,School.IRON.lightened(.05),10)
	f.box(at+Vector3(0,.38,.27),Vector3(.24,.20,.04),School.IRON.lightened(.09))
	f.box(at+Vector3(.07,.38,.30),Vector3(.03,.05,.03),School.BRASS.darkened(.3))
	f.stick(at+Vector3(0,.73,-.06),at+Vector3(0,2.2,-.06),.07,.07,School.IRON,8)
	for i in 9:
		var p := at+Vector3(-.78+(i%3)*.12+.03*(i/3),.07+(i/3)*.11,-.12)
		f.stick(p,p+Vector3(0,0,.5),.055,.055,Color("94724e"),6)
	f.box(at+Vector3(-.64,.19,.13),Vector3(.44,.36,.03),Color("b9a98a"))

# Four coats of one cloth, cut down from something larger.
func pegs(f):
	f.place = Transform3D(Basis.IDENTITY,Vector3(-1.35,0,-HALF.y+.13))
	f.box(Vector3(0,1.5,.02),Vector3(1.9,.10,.05),School.OAK)
	for i in 4:
		var x := -.69+i*.46
		f.stick(Vector3(x,1.5,.03),Vector3(x,1.53,.13),.018,.018,School.OAK,5)
		f.stick(Vector3(x,1.47,.11),Vector3(x,.86-(i%2)*.05,.10),.06,.16,WOOL.darkened(.12+.04*(i%3)),7)
		f.box(Vector3(x,1.18,.235),Vector3(.02,.44,.012),WOOL.darkened(.4))
	f.place = Transform3D.IDENTITY

# In chalk and brick dust, by more than one of them: hills, the sun half up behind them,
# and a row of people walking that way.
func drawing(f):
	f.place = Transform3D(Basis.IDENTITY,Vector3(1.75,1.42,-HALF.y+.13))
	f.box(Vector3.ZERO,Vector3(1.5,.86,.02),Color("e9dfc4"),Basis.IDENTITY,.02)
	f.disc(Vector3(.36,.06,.016),Vector3.BACK,.19,Color("e3a63c"),14)
	for i in 7:
		var a := i*PI/6
		School.beam(f,Vector3(.36+cos(a)*.23,.06+sin(a)*.23,.018),Vector3(.36+cos(a)*.33,.06+sin(a)*.33,.018),.02,Color("d98b33"),.006)
	for hill in [[-.1,.0,.30],[.16,.02,.26],[.46,.0,.30],[.66,-.02,.16]]:
		f.plate(Vector3(hill[0]-hill[2]*.8,-.14,.022),Vector3(hill[0]+hill[2]*.8,-.14,.022),Vector3(hill[0],-.14+hill[2]*.9,.022),Vector3(hill[0],-.14+hill[2]*.9,.022),Vector3.BACK,Color("7d8a78").darkened(.12*absf(hill[0])))
	for i in 9:
		var x := -.64+i*.105
		f.box(Vector3(x,-.245+.006*i,.024),Vector3(.026,.085-.004*i,.006),Color("5d4a3c"))
		f.disc(Vector3(x,-.185+.004*i,.026),Vector3.BACK,.019-.0008*i,Color("5d4a3c"),7)
	for i in 4:
		# And four short ones, at the other end, who aren't.
		f.box(Vector3(.36+i*.085,-.36,.024),Vector3(.026,.055,.006),Color("a2553a"))
		f.disc(Vector3(.36+i*.085,-.318,.026),Vector3.BACK,.018,Color("a2553a"),7)
	f.place = Transform3D.IDENTITY

# For whoever sits up with them.
func chair(f):
	var at := Vector3(CHAIR.x,0,CHAIR.y)
	f.box(at+Vector3(0,.42,0),Vector3(.52,.06,.56),School.OAK)
	for x in [-.21,.21]:
		for z in [-.23,.23]:
			f.box(at+Vector3(x,.2 if x<0 else .55,z),Vector3(.06,.42 if x<0 else 1.1,.06),School.OAK)
	for h in [.72,.98]:
		f.box(at+Vector3(.21,h,0),Vector3(.04,.12,.5),School.PALE)
	f.stick(at+Vector3(.1,0,.62),at+Vector3(.1,.46,.62),.16,.18,School.PALE,8)
	f.box(at+Vector3(.1,.50,.60),Vector3(.24,.05,.17),Color("5c2530"))
	f.stick(at+Vector3(.02,.47,.72),at+Vector3(.02,.57,.72),.04,.035,School.BRASS,6)
