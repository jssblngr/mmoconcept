@tool
extends "res://world/pieces/heavy_timber.gd"

# The plain folk's buildings (0.46), in the same worked timber as the fort and
# mill: a log cabin, a reed-roofed hut on stilts, a lookout, two tents and a
# signpost. They take the place of six flat-coloured models from bought-in
# kits, name for name and in the same ground, so every one already standing in
# the world changed with them. The front is +z.

const REED := Color("b99f62")
const LINEN := Color("ece0c2")
const TARRED := Color("b5a878")
const STONE := Color("8d8a82")
const GLOW := Color("e8b25a")
# Where nobody walks: the same circles as the models before them, with the
# cabin's corners filled in.
const FEET := {
	"log_cabin":[Vector3(.02,0,2.32),Vector3(-1.75,-1.45,.72),Vector3(1.75,-1.45,.72),Vector3(-1.75,1.45,.72),Vector3(1.75,1.45,.72)],
	"hut":[Vector3(.19,.06,3.17)],
	"lookout":[Vector3(0,0,1.85),Vector3(-1.45,-1.45,.42),Vector3(1.45,-1.45,.42),Vector3(-1.45,1.45,.42),Vector3(1.45,1.45,.42)],
	"tent":[Vector3(-.95,-.80,.27),Vector3(-.94,-.46,.27),Vector3(-.93,-.12,.27),Vector3(-.92,.22,.27),Vector3(-.92,.56,.27),Vector3(-.91,.91,.27),
		Vector3(1.07,.93,.25),Vector3(1.07,.58,.25),Vector3(1.07,.23,.25),Vector3(1.07,-.12,.25),Vector3(1.07,-.47,.25),Vector3(1.07,-.82,.25)],
	"pavilion":[Vector3(0,.12,1.43),Vector3(-1.36,-1.01,.13),Vector3(-1.36,-.76,.13),Vector3(1.39,-1.01,.13),Vector3(1.39,-.76,.13),Vector3(-1.36,.99,.12),Vector3(1.39,.99,.12)],
	"sign":[Vector3(0,0,.15)],
}

func automatic() -> Array:
	return FEET.get(kind,[]).duplicate()

# ------------------------------------------------------------ parts

# A sheet of cloth from the edge a-b up to c-d, hanging a little between.
func canvas(a: Vector3,b: Vector3,c: Vector3,d: Vector3,sag: float,colour: Color,across:=5,up:=5):
	var out := (b-a).cross(c-a).normalized()
	f.u_axis = (c-a).normalized()
	f.v_axis = (b-a).normalized()
	var at := func(i: int,k: int) -> Vector3:
		var u := float(i)/across
		var v := float(k)/up
		var p := a.lerp(b,u).lerp(c.lerp(d,u),v)
		return p-out*sag*sin(u*PI)*sin(v*PI)-out*sag*.35*sin(v*PI)
	var seam: float = f.rng.randf()
	for i in across:
		# Each width of cloth is its own shade.
		var width: Color = colour.darkened(f.rng.randf()*.10)
		for k in up:
			var soiled := width.darkened(.14*pow(1.0-float(k)/up,2.0))
			soiled.a = seam
			var p: Vector3 = at.call(i,k)
			var q: Vector3 = at.call(i+1,k)
			var r: Vector3 = at.call(i+1,k+1)
			var s: Vector3 = at.call(i,k+1)
			f.plate(p,q,r,s,out,soiled)
			f.plate(p-out*.012,q-out*.012,r-out*.012,s-out*.012,-out,Color(soiled.darkened(.35),seam))

# One slope of a reed roof: bundles laid from the eave up, ragged at the foot.
func reeds(a: Vector3,b: Vector3,c: Vector3,d: Vector3,courses: int):
	var up := (c-a).normalized()
	var out := (b-a).cross(c-a).normalized()
	if out.y<0:
		out = -out
	f.u_axis = up
	f.v_axis = (b-a).normalized()
	for i in courses:
		var t := float(i)/courses
		var t2 := minf(1,t+1.35/courses)
		var n := maxi(3,roundi(a.lerp(c,t).distance_to(b.lerp(d,t))/.17))
		for k in n:
			var p := a.lerp(c,t).lerp(b.lerp(d,t),float(k)/n)
			var q := a.lerp(c,t).lerp(b.lerp(d,t),(k+1.04)/n)
			var r := a.lerp(c,t2).lerp(b.lerp(d,t2),(k+1.04)/n)
			var s := a.lerp(c,t2).lerp(b.lerp(d,t2),float(k)/n)
			var lift: Vector3 = out*(.10+f.rng.randf()*.05)
			var ragged: Vector3 = -up*f.rng.randf()*.13
			var colour := Jetty.tone(f,REED.lerp(SHAKE,f.rng.randf()*.55),.26)
			f.plate(p+lift+ragged,q+lift+ragged,r+out*.03,s+out*.03,out,colour)
			f.plate(p+lift+ragged,q+lift+ragged,q+ragged-out*.02,p+ragged-out*.02,-up,Color(colour.darkened(.5),colour.a))
	f.plate(a,b,d,c,-out,Color(DARK.darkened(.45),.3))

func door(at: Vector3,wide: float,high: float,turn:=Basis.IDENTITY):
	for i in 3:
		beam(at+turn*Vector3((i-1)*wide/3,high*.5,0),Vector3(wide/3-.02,high,.08),LOG,turn)
	for y in [.22,.78]:
		beam(at+turn*Vector3(0,high*y,.05),Vector3(wide*.92,.11,.04),DARK,turn)
	f.box(at+turn*Vector3(wide*.36,high*.5,.08),Vector3(.05,.14,.05),Color(IRON,.2),turn)

# ------------------------------------------------------------ the buildings

func log_cabin():
	var x := 2.05
	var z := 1.75
	var r := .145
	cabin(x,z,-.25,9,r,1)
	var eave := -.25+9*r*1.86+.02
	var ridge := eave+1.75
	# Gables of boards, and the poles the roof lies on.
	for s in [-1,1]:
		var n := 9
		for i in n:
			var t := (i+.5)/n*2-1
			var h := (1-absf(t))*(ridge-eave)
			if h>.12:
				beam(Vector3(s*x,eave+h*.5-.04,t*z),Vector3(.08,h,2*z/n-.015),LOG)
		beam(Vector3(s*(x+.05),eave+.62,0),Vector3(.06,.42,.42),HOLE)
		for q in [-1,1]:
			beam(Vector3(s*(x+.09),eave+.62,q*.24),Vector3(.06,.52,.07),DARK)
	for t in [[0.0,0.0],[.5,.5],[1.0,1.0]]:
		for s in [-1,1]:
			var y := lerpf(ridge,eave,t[0])-.08
			timber(Vector3(-x-.5,y,s*z*t[1]),Vector3(x+.5,y,s*z*t[1]),.085,.075,DARK,7)
	for s in [-1,1]:
		var foot := eave-.24
		shakes(Vector3(-x-.55,foot,s*(z+.42)),Vector3(x+.55,foot,s*(z+.42)),Vector3(-x-.55,ridge+.05,0),Vector3(x+.55,ridge+.05,0),8)
	timber(Vector3(-x-.6,ridge+.13,0),Vector3(x+.6,ridge+.13,0),.09,.08,DARK,7)
	door(Vector3(0,-.02,z+.03),1.32,1.5)
	beam(Vector3(0,1.62,z+.10),Vector3(1.8,.2,.26))
	for s in [-1,1]:
		beam(Vector3(s*.76,.76,z+.08),Vector3(.16,1.6,.24))
	beam(Vector3(0,-.02,z+.46),Vector3(1.5,.16,.55),SHAKE)
	# A shuttered window either side, and one in each end.
	for s in [-1,1]:
		window(Vector3(s*1.42,1.0,z+.10),Basis.IDENTITY)
		window(Vector3(s*(x+.10),1.0,-.1),Basis(Vector3.UP,s*PI*.5))
	# Field stones for a chimney, up the back.
	for i in 9:
		var y := -.1+i*.42
		var w := lerpf(.62,.34,minf(1,i/5.0))
		for k in 2:
			f.box(Vector3(.95+(k-.5)*w*.94,y+f.rng.randf()*.03,-z-.28),Vector3(w*.94,.41,.56-.02*i)*f.rng.randf_range(.94,1.04),Color(STONE.darkened(f.rng.randf()*.35),f.rng.randf()),Basis(Vector3.UP,f.rng.randf_range(-.06,.06)))
	f.box(Vector3(.95,3.68,-z-.28),Vector3(.5,.10,.34),Color(HOLE,.3))
	# Split wood under the eave.
	for i in 16:
		var at := Vector3(-1.75+(i%6)*.22+(i/6)*.09,.05+(i/6)*.19,-z-.42)
		timber(at-Vector3(0,0,.24),at+Vector3(0,0,.22),.10,.10,LOG.lerp(PALE,f.rng.randf()),6)

func window(at: Vector3,turn: Basis):
	f.box(at,Vector3(.5,.52,.06),Color(HOLE,.4),turn)
	beam(at+turn*Vector3(0,.32,.02),Vector3(.68,.10,.12),DARK,turn)
	beam(at+turn*Vector3(0,-.31,.03),Vector3(.72,.08,.18),DARK,turn)
	for s in [-1,1]:
		beam(at+turn*Vector3(s*.38,0,.05),Vector3(.27,.56,.05),LOG,turn*Basis(Vector3.UP,-s*.25))

func hut():
	var x := 1.95
	var back := -2.55
	var front := 1.05
	var deck := .78
	for px in [-2.1,0.0,2.1]:
		for pz in [-2.7,-.9,1.1,2.9]:
			timber(Vector3(px*1.04,-1.9,pz),Vector3(px,deck-.1,pz),.13,.11,DARK,7)
	for pz in [-2.7,-.9,1.1,2.9]:
		timber(Vector3(-2.35,deck-.16,pz),Vector3(2.35,deck-.16,pz),.10,.10,DARK,7)
	f.u_axis = Vector3.RIGHT
	f.v_axis = Vector3.UP
	for i in 24:
		var z := -2.98+i*.257
		var over: float = f.rng.randf_range(-.03,.10)
		f.box(Vector3(over*.3,deck,z),Vector3(4.75+over,.07,.238),Jetty.tone(f,SHAKE,.22))
	# Upright boards, tarred at the foot, with battens over the joins.
	var high := 1.85
	for s in [-1,1]:
		for i in 14:
			beam(Vector3(s*x,deck+high*.5,lerpf(back,front,(i+.5)/14)),Vector3(.07,high,.25),LOG.lerp(SHAKE,f.rng.randf()*.8))
	for i in 15:
		var px := lerpf(-x,x,(i+.5)/15)
		beam(Vector3(px,deck+high*.5+(1.0-absf(px)/x)*.62,back),Vector3(.25,high+(1.0-absf(px)/x)*1.24,.07),LOG.lerp(SHAKE,f.rng.randf()*.8))
		if absf(px)>.62:
			beam(Vector3(px,deck+high*.5+(1.0-absf(px)/x)*.62,front),Vector3(.25,high+(1.0-absf(px)/x)*1.24,.07),LOG.lerp(SHAKE,f.rng.randf()*.8))
		else:
			beam(Vector3(px,deck+high+.42,front),Vector3(.25,1.1,.07),LOG.lerp(SHAKE,f.rng.randf()*.8))
	door(Vector3(0,deck+.02,front+.02),1.2,1.72)
	for s in [-1,1]:
		beam(Vector3(s*.66,deck+.9,front+.06),Vector3(.12,1.86,.12))
		timber(Vector3(s*x,deck,front),Vector3(s*x,deck+high+.1,front),.10,.09,DARK,7)
		timber(Vector3(s*x,deck,back),Vector3(s*x,deck+high+.1,back),.10,.09,DARK,7)
		# The porch: posts, a rail, and a rope of floats along it.
		timber(Vector3(s*2.05,deck,2.72),Vector3(s*2.05,deck+high+.05,2.72),.085,.075,DARK,7)
		timber(Vector3(s*2.05,deck+.78,front),Vector3(s*2.05,deck+.78,2.72),.05,.05,LOG,6)
		timber(Vector3(s*2.05,deck+.78,2.72),Vector3(s*.72,deck+.78,2.72),.05,.05,LOG,6)
		timber(Vector3(s*.72,deck,2.72),Vector3(s*.72,deck+.86,2.72),.06,.055,DARK,6)
		timber(Vector3(s*2.12,deck+high+.05,back-.35),Vector3(s*2.12,deck+high+.05,3.1),.09,.085,DARK,7)
		window(Vector3(s*(x+.06),deck+1.05,-.8),Basis(Vector3.UP,s*PI*.5))
		Jetty.rope(f,Vector3(s*2.05,deck+.74,1.2),Vector3(s*2.05,deck+.74,2.6),.22)
	for i in 5:
		var at := Vector3(2.09,deck+.60-.13*sin((i+1)*PI/6),1.35+i*.27)
		f.box(at,Vector3(.12,.16,.12),Color(CLOTH.lerp(LINEN,f.rng.randf()),.6),Basis(Vector3.UP,f.rng.randf()))
	var eave := deck+high-.10
	for s in [-1,1]:
		reeds(Vector3(s*2.62,eave-.12,back-.5),Vector3(s*2.62,eave-.12,3.22),Vector3(0,4.05,back-.5),Vector3(0,4.05,3.22),8)
	for i in 13:
		var z := lerpf(back-.45,3.15,i/12.0)
		for s in [-1,1]:
			timber(Vector3(s*.30,3.86,z-.05),Vector3(-s*.12,4.30,z+.05),.045,.02,REED.lerp(DARK,.35),5)
	timber(Vector3(0,4.12,back-.6),Vector3(0,4.12,3.3),.08,.08,DARK,7)
	# A lantern under the porch (lamps.gd lights it).
	timber(Vector3(0,3.6,1.6),Vector3(0,2.0,1.6),.012,.012,Jetty.ROPE,4)
	f.box(Vector3(0,1.86,1.6),Vector3(.16,.22,.16),Color(GLOW,.2))
	f.box(Vector3(0,2.0,1.6),Vector3(.21,.05,.21),Color(IRON,.2))
	f.box(Vector3(0,1.73,1.6),Vector3(.20,.04,.20),Color(IRON,.2))
	# Steps up from the bank or the walk.
	for i in 3:
		beam(Vector3(0,.14+i*.23,3.62-i*.2),Vector3(1.3,.07,.26),SHAKE)
	for s in [-1,1]:
		timber(Vector3(s*.6,-.4,3.75),Vector3(s*.6,deck-.05,3.0),.06,.06,DARK,6)

func lookout():
	var stage := 3.95
	for sx in [-1,1]:
		for sz in [-1,1]:
			timber(Vector3(sx*1.55,-.5,sz*1.55),Vector3(sx*1.12,stage+.1,sz*1.12),.15,.125,LOG,8)
			timber(Vector3(sx*1.18,stage,sz*1.18),Vector3(sx*1.14,stage+1.72,sz*1.14),.085,.075,DARK,7)
	for y in [1.35,2.75]:
		var w := lerpf(1.55,1.12,(y+.5)/(stage+.6))+.10
		for s in [-1,1]:
			timber(Vector3(-w-.2,y,s*w),Vector3(w+.2,y,s*w),.075,.07,DARK,6)
			timber(Vector3(s*w,y+.12,-w-.2),Vector3(s*w,y+.12,w+.2),.075,.07,DARK,6)
	for s in [-1,1]:
		for q in [-1,1]:
			timber(Vector3(q*1.52,.0,s*1.58),Vector3(-q*1.3,2.7,s*1.36),.055,.05,DARK,6)
			if s<0 or q<0:
				timber(Vector3(s*1.58,.05,q*1.5),Vector3(s*1.36,2.8,-q*1.3),.055,.05,DARK,6)
	for i in 5:
		timber(Vector3(-1.55,stage-.02,-1.3+i*.65),Vector3(1.55,stage-.02,-1.3+i*.65),.09,.09,DARK,6)
	f.u_axis = Vector3.BACK
	f.v_axis = Vector3.UP
	for i in 12:
		f.box(Vector3(-1.49+i*.271,stage+.11,0),Vector3(.25,.07,3.15+f.rng.randf()*.14),Jetty.tone(f,SHAKE,.22))
	# Breast-high boards, with a gap where the ladder comes up.
	for s in [-1,1]:
		for y in [.38,.72]:
			beam(Vector3(0,stage+y,-1.36 if s<0 else 1.36),Vector3(2.8,.24,.06),LOG) if s<0 else beam(Vector3(-.62,stage+y,1.36),Vector3(1.55,.24,.06),LOG)
			beam(Vector3(s*1.36,stage+y,0),Vector3(.06,.24,2.8),LOG)
	for x in [.42,.92]:
		timber(Vector3(x,-.2,2.35),Vector3(x,stage+.95,1.42),.05,.045,LOG,6)
	for i in 14:
		var t := (i+.6)/14.0
		timber(Vector3(.38,-.2+(stage+.6)*t,lerpf(2.35,1.49,t)),Vector3(.96,-.2+(stage+.6)*t,lerpf(2.35,1.49,t)),.026,.026,PALE.darkened(.25),5)
	var eave := stage+1.72
	var o := 1.72
	var ring := [Vector3(-o,eave,o),Vector3(o,eave,o),Vector3(o,eave,-o),Vector3(-o,eave,-o)]
	for i in 4:
		shakes(ring[i],ring[(i+1)%4],Vector3(0,eave+1.05,0),Vector3(0,eave+1.05,0),6)
		timber(ring[i]+Vector3.UP*.10,Vector3(0,eave+1.13,0),.05,.05,DARK,6)
	timber(Vector3(0,eave+.8,0),Vector3(0,eave+2.0,0),.045,.03,DARK,6)
	canvas(Vector3(.04,eave+1.45,0),Vector3(.75,eave+1.52,.06),Vector3(.04,eave+1.92,0),Vector3(.70,eave+1.72,.04),.03,CLOTH,3,2)
	# A horn to blow, and a bucket of pitch for the beacon.
	timber(Vector3(-1.2,stage+.95,-1.05),Vector3(-1.05,stage+.78,-1.25),.03,.07,PALE,6)
	timber(Vector3(-1.0,stage+.14,.9),Vector3(-1.0,stage+.46,.9),.15,.18,DARK,8)

func tent():
	# Hides and linen thrown over a ridge pole, open at both ends.
	var peak := 1.92
	for z in [-1.08,1.08]:
		for s in [-1,1]:
			timber(Vector3(s*1.12,-.15,z),Vector3(-s*.13,peak+.22,z*.98),.045,.035,LOG,6)
	timber(Vector3(0,peak+.02,-1.3),Vector3(0,peak+.06,1.3),.045,.04,LOG,6)
	for s in [-1,1]:
		var foot := Vector3(s*1.10,.03,0)
		canvas(foot+Vector3(0,0,-s*1.12)*-1,foot+Vector3(0,0,-s*1.12),Vector3(0,peak+.07,s*1.16),Vector3(0,peak+.07,-s*1.16),.10,LINEN)
		for z in [-.95,0.0,.95]:
			timber(Vector3(s*1.20,-.1,z),Vector3(s*1.10,.16,z),.025,.02,DARK,5)
		# A patch of another cloth, and a hide against the wind.
		var a := Vector3(s*.74,.68,-.62*s)
		canvas(a+Vector3(s*.025,.015,.44*s),a+Vector3(s*.025,.015,0),a+Vector3(-s*.28+s*.025,.52,.42*s),a+Vector3(-s*.28+s*.025,.50,.03*s),.0,TARRED.darkened(.1),2,2)
	# Bedding inside: a straw tick and a rolled blanket.
	f.box(Vector3(-.35,.10,0),Vector3(.62,.16,1.7),Color(REED.darkened(.1),.4))
	f.box(Vector3(-.35,.20,.25),Vector3(.64,.06,1.1),Color(CLOTH,.7),Basis(Vector3.UP,.03))
	timber(Vector3(-.62,.25,-.72),Vector3(-.08,.25,-.72),.10,.10,LINEN.darkened(.15),8)

func pavilion():
	# A closed tent of tarred cloth with a door flap, guyed at the corners.
	var peak := 1.86
	var w := 1.32
	var d := 1.02
	for z in [-d,d]:
		timber(Vector3(0,-.1,z*1.02),Vector3(0,peak+.14,z*1.02),.045,.04,LOG,6)
	timber(Vector3(0,peak,-d-.12),Vector3(0,peak,d+.12),.04,.04,LOG,6)
	var knee := .72
	for s in [-1,1]:
		var side := Vector3(s*w,0,0)
		canvas(side+Vector3(0,.0,s*d),side+Vector3(0,.0,-s*d),side*.96+Vector3(0,knee,s*d),side*.96+Vector3(0,knee,-s*d),.04,TARRED,4,2)
		canvas(side*1.06+Vector3(0,knee-.10,s*(d+.10)),side*1.06+Vector3(0,knee-.10,-s*(d+.10)),Vector3(0,peak+.05,s*(d+.10)),Vector3(0,peak+.05,-s*(d+.10)),.08,TARRED.lerp(LINEN,.25))
		for z in [-1,1]:
			Jetty.rope(f,Vector3(s*w*.98,knee-.02,z*d),Vector3(s*1.48,.02,z*1.10),.0)
			timber(Vector3(s*1.44,-.12,z*1.08),Vector3(s*1.52,.14,z*1.12),.025,.02,DARK,5)
	# The ends: a wall behind, and in front two flaps with one tied back.
	canvas(Vector3(w,0,-d),Vector3(-w,0,-d),Vector3(w*.96,knee,-d),Vector3(-w*.96,knee,-d),.03,TARRED,4,2)
	canvas(Vector3(w*.96,knee,-d),Vector3(-w*.96,knee,-d),Vector3(.02,peak,-d),Vector3(-.02,peak,-d),.02,TARRED,4,3)
	canvas(Vector3(-w,0,d),Vector3(-.30,0,d),Vector3(-w*.96,knee,d),Vector3(-.22,knee,d),.03,TARRED,2,2)
	canvas(Vector3(.12,0,d+.02),Vector3(w,0,d),Vector3(.06,knee,d+.02),Vector3(w*.96,knee,d),.03,TARRED,2,2)
	canvas(Vector3(-w*.96,knee,d),Vector3(-.22,knee,d),Vector3(-.03,peak,d),Vector3(-.01,peak,d),.0,TARRED,2,3)
	canvas(Vector3(.06,knee,d+.02),Vector3(w*.96,knee,d),Vector3(.01,peak,d+.02),Vector3(.03,peak,d),.0,TARRED,2,3)
	f.plate(Vector3(-.32,0,d-.06),Vector3(.14,0,d-.06),Vector3(.02,peak-.1,d-.06),Vector3(-.02,peak-.1,d-.06),Vector3.BACK,Color(HOLE,.3))

func sign():
	timber(Vector3(0,-.3,0),Vector3(.03,1.86,0),.085,.07,DARK,8)
	timber(Vector3(.03,1.86,0),Vector3(.03,1.97,0),.07,.02,PALE.darkened(.3),8)
	for i in 5:
		var a := i*TAU/5+.3
		f.box(Vector3(cos(a)*.17,.03,sin(a)*.15),Vector3(.17,.15,.15),Color(STONE.darkened(f.rng.randf()*.3),f.rng.randf()),Basis(Vector3.UP,a))
	for q in [[1.56,1,-.03],[1.20,-1,.05]]:
		var turn := Basis(Vector3.BACK,q[2])
		var way: int = q[1]
		beam(Vector3(way*.04,q[0],.095),Vector3(.76,.25,.05),LOG,turn)
		# The point of the board, and two strokes of carving on it.
		f.u_axis = Vector3.RIGHT
		f.v_axis = Vector3.UP
		var tip := Vector3(way*.04,q[0],.095)+turn*Vector3(way*.55,0,0)
		var root := Vector3(way*.04,q[0],.095)+turn*Vector3(way*.38,0,0)
		var wood := Jetty.tone(f,LOG)
		for z in [-.025,.025]:
			f.plate(root+turn*Vector3(0,.125,z),root+turn*Vector3(0,-.125,z),tip+Vector3(0,0,z),tip+Vector3(0,0,z),Vector3(0,0,signf(z)),wood)
		for y in [.125,-.125]:
			f.plate(root+turn*Vector3(0,y,-.025),root+turn*Vector3(0,y,.025),tip+Vector3(0,0,.025),tip+Vector3(0,0,-.025),Vector3(0,signf(y),0),wood)
		for y in [.045,-.045]:
			f.box(Vector3(-way*.02,q[0]+y,.122),Vector3(.46-absf(y)*2,.028,.01),Color(HOLE.lightened(.12),.5),turn)
	for y in [1.32,1.68]:
		f.box(Vector3(.02,y,.0),Vector3(.18,.035,.18),Color(IRON,.3))
