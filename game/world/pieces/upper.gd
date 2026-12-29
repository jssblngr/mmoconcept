@tool
extends "res://world/pieces/remains.gd"

# SPOILERS. What one comes upon round the Upper Lakes (docs/upper-lakes.md;
# tools/penobay/upper_marks.py says where). Like the remains of the deep forest: each
# kind is a function that makes one or two coloured meshes, kept for whoever asks again.
# The figures below are metres. A thing faces the camera (south) unturned.

const Enamel := Color("d9d8cf")
const BRASS := Color("b08d4a")
const GREEN := Color("2f5a48")
const RED := Color("7c3a2c")
const TURF := Color("5d6a35")
const MUD := Color("5a4833")
const STICK := Color("8b7a62")
const PEELED := Color("c9b48c")
const MOSS := Color("5b6936")
const GRANITE := Color("9a978d")

const RINGS := {
	"anvil":[[0,0,.36]],"bath":[[-.55,0,.42],[0,0,.42],[.55,0,.42]],"spinet":[[-.3,0,.34],[.25,0,.34]],
	"door":[[-.55,0,.16],[0,0,.14],[.55,0,.16]],"anchor":[[-.5,0,.2],[0,0,.25],[.5,0,.2]],"clock":[[0,0,.32]],
	"trunk_":[[-.3,0,.3],[.3,0,.3]],"stove":[[0,0,.45]],"bunk":[[0,-.7,.45],[0,0,.45],[0,.7,.45]],
	"fire_ring":[[0,0,.8]],"gnawed":[[0,0,.26]],"blank":[[0,0,.13]],"pile":[[0,0,.62]],"rubbed":[[0,0,.55]],
	"lodge":[[0,0,1.9],[-1.5,.4,1.0],[1.5,.3,1.0]],
	"greatstone":[[-.75,0,.8],[0,0,.95],[.75,0,.8]],"snout":[[0,0,1.25]]}

# What is cut in the beam of the Open Camp. Whoever stands by reads it on a card, as they
# would a signpost (waymark.gd), which asks for these two.
const RULE := "Leave it as you’d have liked to find it."
var arms: Array[String] = []
var note := ""

func set_up():
	super()
	if kind!="leanto" or not is_inside_tree() or has_node("_Rule"):
		return
	note = "Cut in the beam: “%s”" % RULE
	if not Engine.is_editor_hint():
		add_to_group("signposts")
	var cut := Label3D.new()
	cut.name = "_Rule"
	cut.text = RULE
	cut.font_size = 40
	cut.outline_size = 0
	cut.pixel_size = .0070
	cut.modulate = Color("241a10")
	cut.shaded = true
	cut.double_sided = false
	cut.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	cut.visibility_range_end = 40.0
	cut.position = Vector3(0,2.38,1.364)
	add_child(cut)

func automatic() -> Array:
	match kind:
		"leanto":
			# Open to the south: the back, and a post at either front corner.
			var out := []
			for i in 11:
				out.append(Vector3(-2.5+i*.5,-1.25,.2))
			for s in [-1.0,1.0]:
				for z in [-.75,-.25]:
					out.append(Vector3(s*2.5,z,.18))
				out.append(Vector3(s*2.5,1.25,.14))
			return out
		"bootwall":
			return range(13).map(func(i): return Vector3(-3.6+i*.6,0,.28))
		"lowwall":
			return range(int(size/.5)+1).map(func(i): return Vector3(-size*.5+i*.5,0,.22))
		"rails":
			return range(5).map(func(i): return Vector3(-1.0+i*.5,0,.12)) if pose!="flat" else []
	return RINGS.get(kind,[]).map(func(r): return Vector3(r[0],r[1],r[2])) if RINGS.has(kind) else super()

static var _rock: ShaderMaterial
static func rock() -> Material:
	return preload("res://props/stone.tres")

# ------------------------------------------------------------ the Put-Down

func anvil() -> Array:
	var f := Forge.new(301)
	f.grain = 1.0
	Jetty.grained(f,Vector3.UP)
	f.stick(Vector3(0,-.05,0),Vector3(0,.52,0),.33,.30,Jetty.tone(f,PLANK.darkened(.25)),10)
	var g := Forge.new(302)
	g.box(Vector3(0,.56,0),Vector3(.42,.09,.30),IRON.darkened(.2))
	g.box(Vector3(0,.68,0),Vector3(.20,.18,.16),IRON.darkened(.1))
	g.box(Vector3(.02,.83,0),Vector3(.52,.14,.22),IRON)
	g.stick(Vector3(-.24,.85,0),Vector3(-.56,.88,0),.085,.012,IRON.lightened(.06),8)
	g.box(Vector3(.05,.903,0),Vector3(.44,.012,.19),STEEL.darkened(.15))
	# And the hammer, as if he had only gone for a drink.
	g.stick(Vector3(-.05,.93,.05),Vector3(.30,.93,-.02),.016,.018,PEELED,6)
	g.box(Vector3(-.05,.945,.05),Vector3(.07,.07,.15),IRON,Basis(Vector3.UP,-.2))
	return [timber(f),plain(g)]

# An oval of n points: half long, half wide, how high.
static func oval(n: int,a: float,b: float,y: float,at:=Vector3.ZERO) -> Array:
	return range(n).map(func(i): return at+Vector3(cos(i*TAU/n)*a,y,sin(i*TAU/n)*b))

static func between(g,low: Array,high: Array,c: Color,inward_:=false):
	for i in low.size():
		var j := (i+1)%low.size()
		var out: Vector3 = (low[i]+low[j]+high[i]+high[j])*Vector3(1,0,1)
		g.plate(low[i],low[j],high[j],high[i],-out if inward_ else out,g.shade(c,.05))

static func lid(g,ring_: Array,c: Color,up:=0.0):
	var mid := Vector3.ZERO
	for p in ring_:
		mid += p/ring_.size()
	mid.y += up
	for i in ring_.size():
		g.plate(ring_[i],ring_[(i+1)%ring_.size()],mid,mid,Vector3.UP,g.shade(c,.05))

func bath() -> Array:
	var g := Forge.new(303)
	var n := 20
	var foot := oval(n,.62,.24,.17)
	var waist := oval(n,.80,.36,.40)
	var rim := oval(n,.90,.43,.70)
	between(g,foot,waist,Enamel.darkened(.12))
	between(g,waist,rim,Enamel)
	between(g,oval(n,.94,.47,.68),oval(n,.94,.47,.73),Enamel.lightened(.1))
	for pair in [[.94,.47,.86,.39]]:
		var a := oval(n,pair[0],pair[1],.73)
		var b := oval(n,pair[2],pair[3],.73)
		for i in n:
			g.plate(a[i],a[(i+1)%n],b[(i+1)%n],b[i],Vector3.UP,Enamel.lightened(.12))
	between(g,oval(n,.74,.31,.45),oval(n,.86,.39,.73),Enamel.darkened(.05),true)
	# It has rained in it, and there are leaves.
	lid(g,oval(n,.78,.335,.52),Color("46605f"))
	for k in 5:
		var at := Vector3(g.rng.randf_range(-.5,.5),.526,g.rng.randf_range(-.18,.18))
		g.disc(at,Vector3.UP,.045,Color("a8762c") if k%2 else Color("8c5a26"),5)
	for x in [-.48,.48]:
		for z in [-.17,.17]:
			g.stick(Vector3(x,.20,z),Vector3(x*1.18,.06,z*1.25),.05,.035,IRON,6)
			g.stick(Vector3(x*1.18,.05,z*1.25),Vector3(x*1.18,0,z*1.25),.05,.06,IRON,6)
	g.stick(Vector3(.90,.70,0),Vector3(.90,.92,0),.022,.022,BRASS,6)
	g.stick(Vector3(.90,.92,0),Vector3(.72,.90,0),.022,.018,BRASS,6)
	return [plain(g)]

func spinet() -> Array:
	# Half of one. The other half may still be on its way.
	var f := Forge.new(305)
	f.grain = 1.0
	var tone_ := Color("6a3f28")
	Jetty.grained(f,Vector3.RIGHT)
	f.box(Vector3(-.05,.62,-.10),Vector3(1.0,.09,.62),Jetty.tone(f,tone_))
	f.box(Vector3(-.05,.95,-.32),Vector3(1.0,.62,.20),Jetty.tone(f,tone_.lightened(.04)))
	f.box(Vector3(-.05,1.28,-.31),Vector3(1.08,.05,.30),Jetty.tone(f,tone_.darkened(.15)))
	Jetty.grained(f,Vector3.UP)
	f.box(Vector3(-.57,.64,-.10),Vector3(.06,1.28,.66),Jetty.tone(f,tone_.darkened(.1)))
	f.stick(Vector3(-.50,0,.18),Vector3(-.50,.60,.18),.035,.055,Jetty.tone(f,tone_),8)
	# Where it was sawn it leans on a log.
	Jetty.grained(f,Vector3.BACK)
	f.stick(Vector3(.30,.13,-.46),Vector3(.30,.13,.34),.14,.13,Jetty.tone(f,LOGWOOD),9)
	f.stick(Vector3(.32,.36,-.42),Vector3(.32,.36,.26),.12,.11,Jetty.tone(f,LOGWOOD),9)
	f.stick(Vector3(.30,.54,-.40),Vector3(.30,.54,.24),.07,.07,Jetty.tone(f,LOGWOOD),8)
	var g := Forge.new(306)
	for i in 17:
		var x := -.50+i*.056
		g.box(Vector3(x,.69,.10-.03),Vector3(.052,.03,.26),Color("e2dccb"),Basis(Vector3.RIGHT,.05 if i==11 else 0.0))
		if i%7 in [0,1,3,4,5]:
			g.box(Vector3(x+.028,.715,.02),Vector3(.026,.03,.15),Color("262321"))
	# Strings, curled where they were cut.
	for i in 7:
		var y := .74+i*.07
		g.stick(Vector3(.45,y,-.32),Vector3(.56+.03*(i%3),y+.04,-.30),.005,.004,BRASS,3)
		g.stick(Vector3(.56+.03*(i%3),y+.04,-.30),Vector3(.55,y+.11,-.26),.004,.003,BRASS,3)
	g.box(Vector3(.452,.95,-.32),Vector3(.004,.56,.16),PEELED)
	return [timber(f),plain(g)]

const LOGWOOD := Color("8d7354")

func door() -> Array:
	# Standing in its own frame, shut, with nothing on either side.
	var f := Forge.new(307)
	f.grain = 1.0
	Jetty.grained(f,Vector3.UP)
	for s in [-1.0,1.0]:
		f.box(Vector3(s*.56,1.06,0),Vector3(.13,2.16,.18),Jetty.tone(f,Color("c9c2b0"),.05))
	Jetty.grained(f,Vector3.RIGHT)
	f.box(Vector3(0,2.20,0),Vector3(1.38,.15,.20),Jetty.tone(f,Color("c9c2b0"),.05))
	f.box(Vector3(0,2.30,0),Vector3(1.50,.06,.27),Jetty.tone(f,Color("c9c2b0"),.05))
	f.box(Vector3(0,.03,.02),Vector3(1.22,.08,.34),Jetty.tone(f,Color("8f8a80"),.05))
	var g := Forge.new(308)
	g.box(Vector3(0,1.09,0),Vector3(.99,2.06,.06),GREEN,Basis.IDENTITY,.04)
	for z in [-1.0,1.0]:
		for spot in [[-.23,1.62,.36,.70],[.23,1.62,.36,.70],[-.23,.62,.36,.74],[.23,.62,.36,.74]]:
			g.box(Vector3(spot[0],spot[1],z*.034),Vector3(spot[2],spot[3],.012),GREEN.darkened(.24),Basis.IDENTITY,.02)
			g.box(Vector3(spot[0],spot[1],z*.040),Vector3(spot[2]-.09,spot[3]-.09,.018),GREEN.lightened(.10),Basis.IDENTITY,.03)
		g.stick(Vector3(.40,1.06,z*.03),Vector3(.40,1.06,z*.10),.018,.030,BRASS,8)
		g.stick(Vector3(.40,1.06,z*.10),Vector3(.40,1.06,z*.14),.042,.030,BRASS.lightened(.15),10)
	g.box(Vector3(0,.14,.036),Vector3(.86,.15,.008),BRASS)
	# A knocker, in case.
	g.disc(Vector3(0,1.50,.036),Vector3.BACK,.055,BRASS,10)
	for k in 8:
		var a := k*TAU/8
		g.stick(Vector3(cos(a)*.055,1.43+sin(a)*.06,.055),Vector3(cos(a+TAU/8)*.055,1.43+sin(a+TAU/8)*.06,.055),.011,.011,BRASS.lightened(.1),5)
	return [timber(f),plain(g)]

func anchor() -> Array:
	var g := Forge.new(309)
	var rust := Color("6b4a3a")
	var a := Vector3(-.75,.16,.05)
	var b := Vector3(.72,.62,-.08)
	g.stick(a,b,.075,.055,rust,8)
	for s in [-1.0,1.0]:
		var last := a
		for k in range(1,6):
			var turn: float = k*.25
			var next := a+Vector3(sin(turn)*.10+.42*(1-cos(turn)),.03*k,s*sin(turn)*.72)
			g.stick(last,next,.07-.006*k,.064-.006*k,rust,7)
			last = next
		g.box(last,Vector3(.24,.03,.20),rust.darkened(.1),Basis(Vector3.UP,s*.7))
	Jetty.grained(g,Vector3.BACK)
	g.stick(b+Vector3(-.10,-.02,-.55),b+Vector3(-.10,-.02,.55),.05,.05,LOGWOOD,7)
	for k in 9:
		var t := k*TAU/9
		g.stick(b+Vector3(.09+cos(t)*.10,.03+sin(t)*.10,0),b+Vector3(.09+cos(t+TAU/9)*.10,.03+sin(t+TAU/9)*.10,0),.016,.016,rust,5)
	return [plain(g)]

func clock() -> Array:
	# It stopped here as well.
	var f := Forge.new(311)
	f.grain = 1.0
	var tone_ := Color("70462b")
	Jetty.grained(f,Vector3.UP)
	f.box(Vector3(0,.22,0),Vector3(.52,.44,.32),Jetty.tone(f,tone_))
	f.box(Vector3(0,.94,0),Vector3(.38,1.06,.25),Jetty.tone(f,tone_.lightened(.03)))
	f.box(Vector3(0,1.70,0),Vector3(.50,.52,.31),Jetty.tone(f,tone_))
	Jetty.grained(f,Vector3.RIGHT)
	for y in [.46,1.45,1.98]:
		f.box(Vector3(0,y,0),Vector3(.57,.05,.36),Jetty.tone(f,tone_.darkened(.15)))
	f.box(Vector3(0,2.06,0),Vector3(.34,.12,.26),Jetty.tone(f,tone_))
	var g := Forge.new(312)
	g.disc(Vector3(0,1.71,.162),Vector3.BACK,.195,Color("e6dfc9"),18)
	g.box(Vector3(0,.95,.128),Vector3(.22,.78,.006),Color("1d1712"))
	g.stick(Vector3(.01,1.28,.135),Vector3(.03,.74,.135),.006,.006,BRASS,4)
	g.disc(Vector3(.03,.72,.142),Vector3.BACK,.062,BRASS,12)
	for k in 12:
		var a := k*TAU/12
		g.box(Vector3(sin(a)*.165,1.71+cos(a)*.165,.166),Vector3(.010,.030,.003),Color("2b241d"),Basis(Vector3.BACK,-a))
	g.stick(Vector3(0,1.71,.169),Vector3(-.055,1.79,.169),.009,.005,Color("2b241d"),4)
	g.stick(Vector3(0,1.71,.171),Vector3(.10,1.60,.171),.007,.004,Color("2b241d"),4)
	return [timber(f),plain(g)]

func trunk_() -> Array:
	var f := Forge.new(313+number)
	f.grain = 1.0
	Jetty.grained(f,Vector3.RIGHT)
	var c: Color = [Color("6b4a33"),Color("4b5648"),Color("6a3a30")][number%3]
	f.box(Vector3(0,.24,0),Vector3(.92,.46,.52),Jetty.tone(f,c))
	f.box(Vector3(0,.52,0),Vector3(.95,.10,.55),Jetty.tone(f,c.lightened(.05)))
	var g := Forge.new(314)
	for x in [-.32,.32]:
		g.box(Vector3(x,.29,0),Vector3(.06,.585,.565),Color("3b2d22"))
	g.box(Vector3(0,.45,.275),Vector3(.10,.12,.02),BRASS)
	for s in [-1.0,1.0]:
		g.stick(Vector3(s*.47,.34,-.09),Vector3(s*.51,.30,0),.015,.015,Color("3b2d22"),5)
		g.stick(Vector3(s*.51,.30,0),Vector3(s*.47,.34,.09),.015,.015,Color("3b2d22"),5)
	return [timber(f),plain(g)]

# ------------------------------------------------------------ the Argument

func cords() -> Array:
	# From one pine to the next, size metres on. pose: how much higher the far end is.
	var g := Forge.new(320+number)
	var rise := float(pose) if pose else 0.0
	for k in 3:
		var a := Vector3(-size*.5,1.55+k*.42-rise*.5,0)
		var b := Vector3(size*.5,1.75+k*.36+.12*sin(number*2.0+k)+rise*.5,0)
		var last := a
		for i in range(1,9):
			var t := i/8.0
			var next := a.lerp(b,t)-Vector3(0,(.10+.03*k)*4*t*(1-t),0)
			g.tube(last,next,.014,.014,Color("c9b98a").darkened(.12*(k%2)),4)
			last = next
		# Wound round the trunk a few times, and tied by somebody patient.
		for end in [a,b]:
			for w in 2:
				g.stick(end+Vector3(0,-.02+w*.05,0),end+Vector3(0,.02+w*.05,0),.17,.17,Color("8f7f55"),9)
	# What hangs in them: a bone, a bit of tin, a ring off something.
	for k in 2:
		var x := size*(-.18+.33*k)
		var y := 1.62+.05*k
		g.tube(Vector3(x,y,0),Vector3(x,y-.20,0),.005,.005,Color("a99a6d"),3)
		g.box(Vector3(x,y-.27,0),Vector3(.05,.14,.012),[BRASS,STEEL,PEELED][(number+k)%3],Basis(Vector3.UP,k*.9))
	return [plain(g)]

# ------------------------------------------------------------ the Open Camp

func leanto() -> Array:
	var f := Forge.new(330)
	f.grain = 1.0
	var bark := Color("7b654c")
	Jetty.grained(f,Vector3.UP)
	for s in [-1.0,1.0]:
		f.stick(Vector3(s*2.5,-.2,1.25),Vector3(s*2.5,2.30,1.25),.13,.11,Jetty.tone(f,bark),8)
	# The back and the two ends, of logs.
	Jetty.grained(f,Vector3.RIGHT)
	for i in 5:
		f.stick(Vector3(-2.75,.13+i*.23,-1.25),Vector3(2.75,.13+i*.23,-1.25),.125,.115,Jetty.tone(f,bark),7)
	Jetty.grained(f,Vector3.BACK)
	for s in [-1.0,1.0]:
		for i in 6:
			f.stick(Vector3(s*2.5,.13+i*.23,-1.5),Vector3(s*2.5,.13+i*.23,.55-i*.12),.12,.11,Jetty.tone(f,bark),7)
	# The beam. What is cut in it faces whoever is at the fire.
	Jetty.grained(f,Vector3.RIGHT)
	f.box(Vector3(0,2.38,1.25),Vector3(5.7,.30,.22),Jetty.tone(f,Color("a48a69"),.05))
	for x in range(8):
		Jetty.grained(f,Vector3(0,.5,1).normalized())
		var a := -2.7+x*.771
		f.stick(Vector3(a,1.16,-1.55),Vector3(a,2.44,1.18),.055,.05,Jetty.tone(f,bark),6)
	var g := Forge.new(331)
	# Bark in sheets, laid like slates, and moss where nobody has been up to see.
	for row in 6:
		for k in 8:
			var t := row/6.0
			var y := lerpf(1.24,2.60,t)
			var z := lerpf(-1.60,1.25,t)
			var x := -2.72+k*.74+.10*sin(row*2.1+k)
			var slope := Basis(Vector3.RIGHT,-atan2(1.36,2.85))
			g.box(Vector3(x+.2,y+.09+.012*(k%2),z+.2),Vector3(.80,.022,.66),(Color("6f5c49") if (row*3+k)%4 else MOSS.darkened(.1)).darkened(.06*((row+k)%3)),slope*Basis(Vector3.UP,.05*sin(k*3.0+row)),.12)
	# A bed of boughs, trodden flat, with a blanket somebody left.
	g.box(Vector3(0,.10,-.45),Vector3(4.7,.18,1.35),Color("4a4e30"),Basis.IDENTITY,.2)
	for k in 60:
		var at := Vector3(g.rng.randf_range(-2.3,2.3),.19,g.rng.randf_range(-1.08,.24))
		var way := Vector3.RIGHT.rotated(Vector3.UP,g.rng.randf()*TAU)*g.rng.randf_range(.12,.32)
		var side := way.cross(Vector3.UP).normalized()*.045
		g.quad(at-side,at+side,at+way+side*.2+Vector3(0,.03,0),at+way-side*.2+Vector3(0,.03,0),g.shade(Color("5b6238"),.4))
	g.box(Vector3(1.45,.24,-.45),Vector3(.95,.10,1.1),Color("7d4436"),Basis(Vector3.UP,.08))
	g.box(Vector3(1.45,.295,-.45),Vector3(.95,.01,.16),Color("c5a96a"),Basis(Vector3.UP,.08))
	return [timber(f),plain(g)]

func fire_ring() -> Array:
	# Only the stones. What lies in them is upper_view.gd's.
	var g := Forge.new(99)
	for i in 11:
		var a := i*TAU/11+.2
		stone(g,Vector3(cos(a)*.74,.07,sin(a)*.74),.24)
	for i in 10:
		var a := i*TAU/10
		g.plate(Vector3.UP*.03,Vector3(cos(a)*.62,.02,sin(a)*.62),Vector3(cos(a+TAU/10)*.62,.02,sin(a+TAU/10)*.62),Vector3.UP*.03,Vector3.UP,Color("2b2825").lightened(.06*g.rng.randf()))
	return [plain(g)]

# ------------------------------------------------------------ Lodge Flats

func lodge() -> Array:
	var g := Forge.new(340+number)
	# The mud under it.
	var n := 14
	var rings := []
	for r in 5:
		var t := r/4.0
		rings.append(range(n).map(func(i):
			var a: float = i*TAU/n
			var far: float = 2.35*cos(t*PI*.5)*(1.0+.09*sin(i*2.7+number))+.02
			return Vector3(cos(a)*far*1.12,1.62*sin(t*PI*.5)-.25,sin(a)*far)))
	for r in 4:
		between(g,rings[r],rings[r+1],MUD.darkened(.35+.12*(r%2)))
	# Sticks, peeled and grey, any way at all but mostly down.
	for k in 230:
		var a := g.rng.randf()*TAU
		var t := pow(g.rng.randf(),1.7)
		var far := 2.45*cos(t*PI*.5)
		var y := 1.66*sin(t*PI*.5)-.20
		var at := Vector3(cos(a)*far*1.12,y,sin(a)*far)
		var out := Vector3(cos(a),0,sin(a))
		var along := (Vector3.UP*.75-out*.55).rotated(out,g.rng.randf_range(-1.35,1.35)).normalized()
		var long := g.rng.randf_range(.45,1.25)
		var c: Color = [STICK,PEELED,GREY,STICK.darkened(.25)][k%4]
		var thick := g.rng.randf_range(.022,.052)
		g.tube(at-along*long*.5+out*.05,at+along*long*.5+out*.05,thick,thick*.6,c,4)
	return [plain(g)]

func gnawed() -> Array:
	# Down to a point, and then they thought better of it.
	var f := Forge.new(350+number)
	f.grain = 1.0
	Jetty.grained(f,Vector3.UP)
	var h := .42+.12*(number%3)
	f.stick(Vector3(0,-.1,0),Vector3(0,h,0),.24,.20,Jetty.tone(f,Color("6f5f4c")),10)
	f.stick(Vector3(0,h,0),Vector3(.01,h+.30,0),.20,.035,Jetty.tone(f,PEELED),10)
	var g := Forge.new(351+number)
	for k in 26:
		var a := g.rng.randf()*TAU
		var far := g.rng.randf_range(.26,.75)
		g.box(Vector3(cos(a)*far,.015,sin(a)*far),Vector3(.07,.012,.035),PEELED,Basis(Vector3.UP,g.rng.randf()*TAU))
	return [timber(f),plain(g)]

# ------------------------------------------------------------ the Last Bench

func blank() -> Array:
	# A fingerpost with one arm, which points over the water. There is nothing on it.
	var f := Forge.new(360)
	f.grain = 1.0
	Jetty.grained(f,Vector3.UP)
	f.stick(Vector3(0,-.3,0),Vector3(.02,2.44,.01),.088,.066,Jetty.tone(f,Color("7a5236")),8)
	f.stick(Vector3(.02,2.42,.01),Vector3(.02,2.56,.01),.085,.012,Jetty.tone(f,Color("5d3f2a")),6)
	Jetty.grained(f,Vector3.RIGHT)
	var h := .13
	var tone_: Color = Jetty.tone(f,Color("c9a877"),.02)
	var shape := [Vector2(-.18,-h),Vector2(1.10,-h),Vector2(1.26,0),Vector2(1.10,h),Vector2(-.18,h)]
	for z in [-1.0,1.0]:
		var face := shape.map(func(p): return Vector3(p.x,p.y+2.22,z*.03))
		f.plate(face[0],face[1],face[3],face[4],Vector3(0,0,z),tone_)
		f.plate(face[1],face[2],face[3],face[3],Vector3(0,0,z),tone_)
	for i in 5:
		var p: Vector2 = shape[i]
		var q: Vector2 = shape[(i+1)%5]
		var mid := (p+q)*.5-Vector2(.45,0)
		f.plate(Vector3(p.x,p.y+2.22,-.03),Vector3(q.x,q.y+2.22,-.03),Vector3(q.x,q.y+2.22,.03),Vector3(p.x,p.y+2.22,.03),Vector3(mid.x,mid.y*4,0),tone_.darkened(.3))
	return [timber(f)]

# ------------------------------------------------------------ the drive camp

func bootwall() -> Array:
	var f := Forge.new(370)
	f.grain = 1.0
	var bark := Color("7d6850")
	Jetty.grained(f,Vector3.RIGHT)
	for i in 10:
		f.stick(Vector3(-3.95,.14+i*.25,-.18),Vector3(3.95+.12*sin(i*2.0),.14+i*.25,-.18),.135,.125,Jetty.tone(f,bark),7)
	Jetty.grained(f,Vector3.UP)
	for x in [-3.75,0.0,3.75]:
		f.stick(Vector3(x,0,.0),Vector3(x,2.45,.0),.07,.06,Jetty.tone(f,PLANK),6)
	Jetty.grained(f,Vector3.RIGHT)
	for y in [.42,1.02,1.62]:
		f.box(Vector3(0,y,.10),Vector3(7.6,.05,.32),Jetty.tone(f,PLANK))
	var g := Forge.new(371)
	# Every pair has its own place, toes out. One shelf ends a pair short.
	for row in 4:
		var y: float = [.0,.445,1.045,1.645][row]
		for k in 17:
			if row==2 and k==11:
				continue
			var x := -3.55+k*.443+.02*sin(k*3.0+row)
			var c: Color = [Color("6d5034"),Color("4a3a2c"),Color("7a5f42"),Color("3e3a35"),Color("5b4a30")][(k*3+row*2)%5]
			var tall := .24+.10*((k*5+row)%3)*.5
			for s in [-1.0,1.0]:
				var at := Vector3(x+s*.085,y,.10+.02*s)
				g.box(at+Vector3(0,.05,.03),Vector3(.095,.09,.25),c)
				g.tube(at+Vector3(0,.07,-.05),at+Vector3(.01*s,.09+tall,-.05),.052,.062,c.lightened(.04),6)
				g.disc(at+Vector3(.01*s,.075+tall,-.05),Vector3.UP,.055,Color("1d1916"),6)
	return [timber(f),plain(g)]

func lowwall() -> Array:
	# What is left of the rest of the house, size metres of it.
	var f := Forge.new(int(372+size*3)+number)
	f.grain = 1.0
	Jetty.grained(f,Vector3.RIGHT)
	for i in 2:
		f.stick(Vector3(-size*.5-.1,.14+i*.24,0),Vector3(size*.5+.1-i*.7*(1+number%2),.14+i*.24,0),.135,.12,Jetty.tone(f,Color("7d6850")),7)
	return [timber(f)]

func bunk() -> Array:
	var f := Forge.new(374+number)
	f.grain = 1.0
	Jetty.grained(f,Vector3.UP)
	for x in [-.43,.43]:
		for z in [-1.0,1.0]:
			f.stick(Vector3(x,0,z),Vector3(x,1.62,z),.045,.04,Jetty.tone(f,PLANK),6)
	Jetty.grained(f,Vector3.BACK)
	for y in [.38,1.20]:
		for s in [-1.0,1.0]:
			f.box(Vector3(s*.43,y+.05,0),Vector3(.05,.16,2.0),Jetty.tone(f,PLANK))
		for k in 5:
			f.box(Vector3(-.34+k*.17,y,0),Vector3(.15,.03,1.96),Jetty.tone(f,PLANK.darkened(.15)))
	var g := Forge.new(375+number)
	for lie in 2:
		var y: float = [.44,1.26][lie]
		if (number+lie)%3==2:
			# He took his with him.
			continue
		var c: Color = COATS[(number*2+lie)%COATS.size()].lightened(.12)
		g.box(Vector3(0,y+.03,.12),Vector3(.78,.09,1.62),c)
		g.box(Vector3(0,y+.085,-.45),Vector3(.80,.05,.30),c.lightened(.12))
		g.box(Vector3(0,y+.05,-.80),Vector3(.52,.11,.28),LINEN)
	return [timber(f),plain(g)]

func stove() -> Array:
	var g := Forge.new(377)
	for x in [-.24,.24]:
		for z in [-.30,.30]:
			g.stick(Vector3(x,0,z),Vector3(x*.9,.20,z*.9),.03,.04,IRON.darkened(.3),5)
	g.box(Vector3(0,.50,0),Vector3(.62,.60,.80),IRON.darkened(.28))
	g.box(Vector3(0,.82,0),Vector3(.72,.05,.90),IRON.darkened(.1))
	g.box(Vector3(0,.50,.405),Vector3(.36,.30,.03),IRON)
	g.box(Vector3(.14,.50,.43),Vector3(.04,.10,.03),BRASS.darkened(.3))
	for z in [-.18,.20]:
		g.disc(Vector3(0,.848,z),Vector3.UP,.14,IRON.darkened(.35),12)
	# The pipe goes up to where there was a roof.
	g.stick(Vector3(0,.82,-.32),Vector3(0,2.20,-.32),.085,.085,IRON.darkened(.15),9)
	g.stick(Vector3(0,2.18,-.32),Vector3(.10,2.62,-.36),.085,.08,Color("6b4a3a"),9)
	# And the coffee is on it.
	g.tube(Vector3(.02,.85,.20),Vector3(.02,1.07,.20),.105,.075,Color("4f6a76"),10)
	g.disc(Vector3(.02,1.07,.20),Vector3.UP,.075,Color("40565f"),10)
	g.stick(Vector3(.10,.93,.20),Vector3(.20,1.05,.20),.02,.012,Color("4f6a76"),5)
	return [plain(g)]

# ------------------------------------------------------------ the Three Rounds

func pile() -> Array:
	var g := Forge.new(380+number)
	var y := 0.0
	for layer in 7:
		var many: int = [9,8,6,5,4,2,1][layer]
		var r: float = [.50,.42,.33,.24,.16,.07,0.0][layer]
		for i in many:
			var a: float = i*TAU/many+layer*.5+number
			var s: float = g.rng.randf_range(.24,.33)-.012*layer
			stone(g,Vector3(cos(a)*r,y+s*.4,sin(a)*r),s,STONE.lightened(.14) if (i+layer)%3 else MOSS.darkened(.1))
		y += .185-.008*layer
	return [plain(g)]

func rails() -> Array:
	# A length of fence across the way. "flat": it was, and now goes the way they go.
	var f := Forge.new(384+number)
	f.grain = 1.0
	var down := pose=="flat"
	for x in [-1.25,1.25]:
		Jetty.grained(f,Vector3.UP)
		if down:
			f.stick(Vector3(x,-.05,0),Vector3(x+.10,.16,1.05+.1*sin(x)),.07,.06,Jetty.tone(f,PLANK),6)
			f.stick(Vector3(x,-.1,0),Vector3(x+.02,.24,.05),.075,.06,Jetty.tone(f,PLANK.darkened(.1)),6)
		else:
			f.stick(Vector3(x,-.2,0),Vector3(x+.05*sin(number+x),1.12,.10*sin(number*2+x)),.075,.06,Jetty.tone(f,PLANK),6)
	Jetty.grained(f,Vector3.RIGHT)
	for i in 3:
		if down:
			f.stick(Vector3(-1.45+.2*i,.09+.03*i,.30+.33*i),Vector3(1.40-.35*(i%2),.07+.02*i,.42+.28*i),.045,.04,Jetty.tone(f,PLANK),6)
		else:
			f.stick(Vector3(-1.4,.36+.30*i,.03),Vector3(1.4,.38+.28*i,.03),.045,.04,Jetty.tone(f,PLANK),6)
	return [timber(f)]

func rubbed() -> Array:
	# A boulder on the uphill side of the path, polished at one height, with wool on it.
	var g := Forge.new(388+number)
	for i in 7:
		var a := i*2.4
		var at := Vector3(.50*cos(.7+.16*(i-3)),.72+.10*sin(a*2),.50*sin(.7+.16*(i-3)))
		g.stick(at,at+Vector3(.03*sin(a),-.13,.04),.030,.006,Color("cfc7b2"),4)
	return [[boulder(.62,.95,388+number,GRANITE,Vector3(.75,0,.66),.72),rock()],plain(g)]

# ------------------------------------------------------------ stone

# A great rounded stone: how wide, how high. hollow: the side on which something has worn it,
# and at what height.
static func boulder(wide: float,high: float,seed_: int,c: Color,hollow:=Vector3.ZERO,at:=0.0,flat:=1.0,moss:=.5) -> ArrayMesh:
	var rough := FastNoiseLite.new()
	rough.seed = seed_
	rough.frequency = .55/maxf(wide,.4)
	var fine := FastNoiseLite.new()
	fine.seed = seed_+1
	fine.frequency = 1.6/maxf(wide,.4)
	fine.noise_type = FastNoiseLite.TYPE_CELLULAR
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COLS := 44
	const ROWS := 30
	for j in ROWS+1:
		var t := float(j)/ROWS
		for i in COLS+1:
			var a := (i%COLS)*TAU/COLS
			var up := -.25+1.25*t
			var fat := pow(maxf(0.0,1.0-pow(absf(up-.18)/.82,2.5)),.46) if up>.18 else 1.0-.10*pow((.18-up)/.43,2)
			var out := Vector3(cos(a),0,sin(a))
			var n := rough.get_noise_3d(out.x*wide,up*high,out.z*wide)
			var broken := fine.get_noise_3d(out.x*wide,up*high*.6,out.z*wide)
			var r := wide*fat*(1.0+.42*n+.10*broken)
			# Rain has run down it, and there are maps of lichen.
			var tone := c.darkened(.30*smoothstep(.0,.6,rough.get_noise_2d(i%COLS*.8,3.0))).lerp(Color("b9b795"),.55*smoothstep(-.32,-.18,broken)*smoothstep(-.1,.3,n))
			if hollow!=Vector3.ZERO:
				var worn := exp(-pow((up*high-at)/(.17*high),2))*pow(maxf(0.0,out.dot(hollow.normalized())),6)
				r -= wide*.17*worn
				tone = tone.lightened(.30*worn)
			var grown := smoothstep(.10,.75,up+.9*rough.get_noise_3d(out.x*3+9,up*3,out.z*3))*moss
			tone = tone.lerp(MOSS,grown*smoothstep(.55,1.0,up))
			st.set_color(tone.darkened(.10*absf(n)))
			st.set_uv(Vector2(i/float(COLS),t))
			st.set_smooth_group(0)
			st.add_vertex(Vector3(out.x*r,up*high*(1.0+.05*n),out.z*r*flat))
	for j in ROWS:
		for i in COLS:
			var k := j*(COLS+1)+i
			for v in [k,k+COLS+2,k+COLS+1,k,k+1,k+COLS+2]:
				st.add_index(v)
	st.generate_normals()
	return st.commit()

func greatstone() -> Array:
	# Say, and Pardon. Worn hollow at the height of a mouth, on the side where one stands.
	return [[boulder(1.45,3.7,403+number*4,Color("6e6c66") if number==0 else Color("625f5d"),Vector3(.25,0,1),1.42,.70,.9),rock()]]

func snout() -> Array:
	# Two of these, side by side. Round, wet, and only stones.
	return [[boulder(1.35,1.25,410+number,Color("6f7263"),Vector3(0,0,1),.62,1.15,1.0),rock()]]

# Half a stone, hollow, that turns about its middle: the upper half (1) or the lower (-1).
static func dome(wide: float,half: float) -> ArrayMesh:
	var rough := FastNoiseLite.new()
	rough.seed = 433
	rough.frequency = .8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COLS := 32
	const ROWS := 12
	for j in ROWS+1:
		for i in COLS+1:
			var a := (i%COLS)*TAU/COLS
			var b := float(j)/ROWS*PI*.5
			var v := Vector3(cos(a)*cos(b),half*sin(b),sin(a)*cos(b))
			var n := rough.get_noise_3dv(v*1.6)
			# Wrinkled along the edge that opens.
			var fold := .035*sin(j*2.4)*smoothstep(.0,.5,v.z)*(1.0-float(j)/ROWS)
			var c := Color("6f7263").lerp(MOSS,smoothstep(.35,.9,half*v.y+.5*n))
			st.set_color(c.darkened(.12*absf(n)))
			st.set_uv(Vector2(i/float(COLS),b))
			st.set_smooth_group(0)
			st.add_vertex(v*wide*(1.0+.12*n+fold)*Vector3(1.12,.92,1.0))
	for j in ROWS:
		for i in COLS:
			var k := j*(COLS+1)+i
			var order := [k,k+COLS+2,k+COLS+1,k,k+1,k+COLS+2] if half>0 else [k,k+COLS+1,k+COLS+2,k,k+COLS+2,k+1]
			for v in order:
				st.add_index(v)
	st.generate_normals()
	return st.commit()
