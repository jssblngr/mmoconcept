extends Node3D

# The small things people in Pebblewick are missing (needs.gd), where they lie.
# Made in code from a few sticks and plates each, somewhat larger than life so
# they can be made out at play zoom, and in a colour that isn't the grass's.
# There is no marker and nothing glimmers: they lie there like anything else
# somebody put down. Each traveller sees their own, since what one has picked
# up still lies there for the next.

const Needs = preload("res://needs.gd")
const Forge = preload("res://world/pieces/forge.gd")
const SIGHT := 60.0          # drawn within this, m
# How much larger than drawn below: the smallest would be lost at play zoom.
const LARGER := {"pear":1.5,"whistle":1.35,"plumb":1.35,"letter":1.35,"shears":1.3,"stick":1.25,"lace":1.25,"lump":1.2,"cup":1.15,"bundle":1.15,"arrow":1.2}
const WOOD := Color("8a6040")

var coast
var things := {}             # what and where -> its node

func build(host):
	coast = host

func advance(_dt: float):
	var p: Vector2 = coast.motion.point
	var wanted := {}
	for pair in Needs.lying(coast.book,coast.today()):
		if p.distance_to(Needs.at(pair[1]))<SIGHT:
			wanted[pair[1].thing+str(pair[1].place)] = pair[1]
	for thing in things.keys():
		if not wanted.has(thing):
			things[thing].queue_free()
			things.erase(thing)
	for thing in wanted:
		if not things.has(thing):
			things[thing] = lay(wanted[thing])
		things[thing].visible = coast.motion.storey==0

func lay(need: Dictionary) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.name = need.thing.capitalize().replace(" ","")
	out.mesh = shape(need.look,Color(need.color))
	out.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var at := Needs.at(need)
	out.position = coast.land.at(at.x,at.y)
	out.rotation.y = at.x*1.7
	# The slope it lies on, so that nothing long sinks in at one end.
	var here: float = out.position.y
	var east: float = coast.land.at(at.x+.4,at.y).y-here
	var north: float = coast.land.at(at.x,at.y+.4).y-here
	var up := Vector3(-east,.4,north).normalized()
	out.basis = Basis(Quaternion(Vector3.UP,up))*out.basis*Basis.from_scale(Vector3.ONE*LARGER.get(need.look,1.0))
	add_child(out)
	return out

# Each lies with its middle at the origin, on y = 0.
static func shape(look: String,colour: Color) -> ArrayMesh:
	var f = Forge.new(look.hash())
	match look:
		"lump":
			ball(f,Vector3(0,.10,0),.17,.12,colour)
			ball(f,Vector3(.09,.17,.02),.09,.06,colour.lightened(.12))
		"pear":
			ball(f,Vector3(0,.11,0),.13,.12,colour)
			f.stick(Vector3(.04,.15,0),Vector3(.19,.13,.02),.095,.05,colour.lightened(.06),9)
			f.stick(Vector3(.19,.13,.02),Vector3(.27,.17,.03),.014,.010,WOOD,5)
		"stool":
			f.stick(Vector3(0,.33,0),Vector3(0,.39,0),.23,.23,colour,12)
			for i in 3:
				var out := Vector3(cos(i*TAU/3),0,sin(i*TAU/3))
				f.stick(out*.12+Vector3.UP*.34,out*.20,.030,.024,colour.darkened(.25),6)
		"spoon":
			f.stick(Vector3(-.42,.05,0),Vector3(.22,.06,0),.022,.026,colour,7)
			ball(f,Vector3(.34,.06,0),.15,.05,colour.lightened(.05),.72)
			ball(f,Vector3(.34,.09,0),.10,.028,colour.darkened(.35),.72)
		"cup":
			f.stick(Vector3(0,0,0),Vector3(0,.24,0),.10,.13,colour,12)
			f.stick(Vector3(0,.236,0),Vector3(0,.246,0),.108,.108,Color("cfe2ea"),12)
			for i in 5:
				var a := -1.2+i*.6
				var b := a+.6
				f.stick(Vector3(.12+cos(a)*.08,.13+sin(a)*.08,0),Vector3(.12+cos(b)*.08,.13+sin(b)*.08,0),.017,.017,colour.darkened(.08),5)
		"bundle":
			ball(f,Vector3(0,.12,0),.20,.13,colour)
			for i in 4:
				var out := Vector3(cos(i*TAU/4+.4),.7,sin(i*TAU/4+.4))
				f.stick(Vector3(0,.23,0),Vector3(0,.23,0)+out*.13,.030,.052,colour.lightened(.12),5)
			for i in 6:
				var a := i*TAU/6
				f.box(Vector3(cos(a)*.155,.16,sin(a)*.155),Vector3(.05,.05,.05),Color("efe6d2"))
		"whistle":
			f.stick(Vector3(-.17,.05,0),Vector3(.10,.05,0),.040,.046,colour,9)
			ball(f,Vector3(.13,.07,0),.085,.07,colour.lightened(.1))
			f.box(Vector3(-.02,.092,0),Vector3(.05,.02,.05),Color("2a2c30"))
			cord(f,[Vector3(.2,.03,.03),Vector3(.31,.02,.12),Vector3(.26,.02,.24),Vector3(.12,.02,.2)],.012,Color("a8503a"))
		"plumb":
			f.stick(Vector3(0,.07,0),Vector3(.20,.05,0),.075,.012,colour,9)
			f.stick(Vector3(-.05,.075,0),Vector3(0,.07,0),.035,.075,colour.lightened(.12),9)
			cord(f,[Vector3(-.05,.075,0),Vector3(-.2,.02,.06),Vector3(-.3,.02,-.04),Vector3(-.42,.02,.08),Vector3(-.33,.02,.2),Vector3(-.18,.02,.18)],.012,Color("e8dcc0"))
		"flag":
			f.stick(Vector3(-.38,.03,0),Vector3(.36,.05,0),.017,.017,WOOD.lightened(.15),6)
			for i in 4:
				var x := .32-.09*i
				f.box(Vector3(x,.055+.018*(i%2),-.15),Vector3(.092,.016,.27),colour.darkened(.1*(i%2)))
		"arrow":
			f.stick(Vector3(-.40,.04,.05),Vector3(0,.07,-.03),.013,.013,Color("d9c79a"),6)
			f.stick(Vector3(0,.07,-.03),Vector3(.40,.04,.06),.013,.013,Color("d9c79a"),6)
			f.stick(Vector3(.40,.04,.06),Vector3(.51,.035,.085),.030,.002,Color("8d949c"),5)
			for i in 3:
				var out := Vector3(0,sin(i*TAU/3+.5),cos(i*TAU/3+.5))
				f.box(Vector3(-.33,.047,.037)+out*.035,Vector3(.16,.012+absf(out.y)*.06,.012+absf(out.z)*.06),colour)
		"letter":
			f.box(Vector3(-.09,.028,0),Vector3(.19,.014,.27),colour,Basis(Vector3.BACK,.10),.03)
			f.box(Vector3(.09,.028,0),Vector3(.19,.014,.27),colour.darkened(.05),Basis(Vector3.BACK,-.10),.03)
			for i in 5:
				f.box(Vector3(-.09,.040,-.09+.04*i),Vector3(.11 if i%2 else .13,.004,.012),Color("6a5a4a"),Basis(Vector3.BACK,.10),0)
			f.stick(Vector3(.12,.030,.07),Vector3(.12,.046,.07),.026,.026,Color("a83a2e"),8)
		"lace":
			var at := []
			for i in 11:
				at.append(Vector3(-.36+.072*i,.025+.012*(i%2),.12*sin(i*1.15)))
			cord(f,at,.016,colour)
			if colour.b>colour.g:
				for i in [2,5,8]:
					ball(f,at[i],.032,.03,colour.lightened(.25))
		"stick":
			f.stick(Vector3(-.30,.05,0),Vector3(.30,.05,.02),.036,.032,colour,7)
			for i in 9:
				f.box(Vector3(-.24+.058*i,.083,.002*i),Vector3(.016,.016,.05),Color("4a3520"),Basis.IDENTITY,0)
		"shears":
			f.stick(Vector3(-.05,.04,.03),Vector3(.33,.03,-.05),.026,.006,colour,5)
			f.stick(Vector3(-.05,.04,-.03),Vector3(.33,.03,.05),.026,.006,colour.darkened(.12),5)
			for s in [-1,1]:
				for i in 7:
					var a: float = i*TAU/7
					var b: float = (i+1)*TAU/7
					var mid := Vector3(-.14,.035,.085*s)
					f.stick(mid+Vector3(cos(a)*.075,0,sin(a)*.055),mid+Vector3(cos(b)*.075,0,sin(b)*.055),.014,.014,Color("5a4636"),5)
			ball(f,Vector3(.02,.055,0),.022,.02,Color("d8dde2"))
	return f.finish()

# A rounded lump, long along x by long times its width.
static func ball(f,at: Vector3,wide: float,high: float,tone: Color,narrow:=1.0):
	var rows := 5
	var round_ := 10
	var spot := func(i: int,k: int) -> Vector3:
		var up := PI*(float(i)/rows-.5)
		var a := TAU*k/round_
		return at+Vector3(cos(up)*cos(a)*wide,sin(up)*high,cos(up)*sin(a)*wide*narrow)
	for i in rows:
		for k in round_:
			var a: Vector3 = spot.call(i,k)
			var b: Vector3 = spot.call(i,k+1)
			var c: Vector3 = spot.call(i+1,k+1)
			var d: Vector3 = spot.call(i+1,k)
			f.plate(a,b,c,d,(a+b+c+d)*.25-at,tone)

static func cord(f,at: Array,thick: float,tone: Color):
	for i in at.size()-1:
		f.stick(at[i],at[i+1],thick,thick,tone,5)
