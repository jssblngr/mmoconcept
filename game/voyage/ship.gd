extends Node3D

# The packet Marigold (0.58), made in code from plan.gd's measures, so what is
# seen and what is walked on cannot drift apart. Timber is boards of their own
# colours (world/pieces/forge.gd); barrels, crates and chests are the world's
# own props.
#
# Three floors, one shown at a time. On deck the hull is whole, with masts and
# sails overhead that part round the traveller. Below, whatever is above them is
# lifted away as roofs are ashore, the walls between the eye and the room drop to
# knee height, and lamps do most of the lighting. show_from() decides, from where
# the traveller stands.
#
# Nobody below sees the water (creator): it is there to be come up to. The rooms
# are shut in by a dark as houses ashore are (world/pieces/walk_in.gd), and what
# daylight there is falls in at the portholes. The hold has none.

const Tone = preload("res://tone.gd")
const Plan = preload("res://voyage/plan.gd")
const Forge = preload("res://world/pieces/forge.gd")
const Jetty = preload("res://world/pieces/jetty.gd")
const SHIP := preload("res://voyage/ship.gdshader")
const SAIL := preload("res://voyage/sail.gdshader")
const GRAIN := preload("res://world/grain.tres")
const WalkIn = preload("res://world/pieces/walk_in.gd")

const DECK := Plan.DECK
const LOWER := Plan.LOWER
const BILGE := Plan.BILGE
const HIGH := DECK+Plan.POOP
const KEEL := -2.0
const KNEE := .84            # what is left standing of a wall in the way
const HEAD := 2.42           # how tall the walls below are
const RAIL := .98

const PLANKS := [Color("b09a7c"),Color("a28c6e"),Color("bba686"),Color("978163"),Color("ab9474")]
const FLOOR := [Color("80623f"),Color("745837"),Color("8a6b46"),Color("6b5031"),Color("795b3a")]
const TAR := Color("4c3a2c")
const PITCH := Color("2a1f17")
const WALE := Color("29282a")
const WEEDY := Color("46503f")
const BAND := Color("24595c")
const GILT := Color("c4963f")
const RED := Color("7c3527")
const OAK := Color("7a5a38")
const DARK := Color("4b3524")
const CREAM := Color("cdbf9d")
const ROPE := Color("b29a6a")
const IRON := Color("35373b")
const BRASS := Color("c39a48")
const LAMP := Color("ffc478")

var plan: Plan
var above := Node3D.new()    # seen only from the deck
var under := Node3D.new()    # the middle floor, where people live
var hold := Node3D.new()     # and the one under it
var skirt := Node3D.new()    # her sides as high as the middle floor
var upward := Node3D.new()   # the stair to the deck, seen from either end
var downward := Node3D.new() # and the one to the hold
var barred := {}             # id -> what lies across a stair that is shut
var sailing := Node3D.new()  # sails set, white water
var berthed := Node3D.new()  # sails furled, the gate open and the plank down
var walls := []              # {parts, look, along ("n" or "e"), at, cut, low}
var doors := {}              # id -> {hinge, open, turn}
var lamps := []              # [OmniLight3D, strength, floor]
var glows := []              # materials of what shines
var soft := []               # materials with a hole round the traveller
var wash: ShaderMaterial
var bell: Node3D
var wheel: Node3D
var way := 1.0               # 1 under way, 0 at her berth
var foam: MeshInstance3D
var closed := 0.0            # how far the water is hidden, 0 to 1
var lean := 0.0              # how far she rolls just now: the light slides about the floor
var curtain: MeshInstance3D
var roofing: MeshInstance3D  # her shut hull, drawn into the shadows only
var shafts: MeshInstance3D
var panes: StandardMaterial3D # the portholes from inside
var openings := []           # and where the light comes in at them

static func at(e: float,n: float,y: float) -> Vector3:
	return Vector3(e,y,-n)

func build(plan_: Plan):
	plan = plan_
	name = "Marigold"
	position = Vector3(plan.at.x,0,-plan.at.y)
	for part in [above,under,hold,skirt,upward,downward]:
		add_child(part)
	above.name = "Above"
	under.name = "Under"
	hold.name = "Hold"
	skirt.name = "Skirt"
	upward.name = "Upward"
	downward.name = "Downward"
	above.add_child(sailing)
	above.add_child(berthed)
	hull()
	decks()
	fittings()
	rig()
	below_decks()
	cabin()
	washrooms()
	mess()
	barber()
	stores()
	berths()
	hang_up()
	lights()
	shut_in()
	set_way(1.0)

func place(plan_: Plan):
	plan = plan_
	position = Vector3(plan.at.x,0,-plan.at.y)
	curtain.material_override.set_shader_parameter("to_house",Projection(Transform3D(Basis.IDENTITY,position).affine_inverse()))

# ---------------------------------------------------------------- small helpers

static func soft_look(peep: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHIP
	m.set_shader_parameter("grain",GRAIN)
	m.set_shader_parameter("peep",peep)
	return m

static func cloth_look(peep: float,dye:="d9cfb6",flutter:=0.0,mark:=0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SAIL
	m.set_shader_parameter("grain",GRAIN)
	m.set_shader_parameter("peep",peep)
	m.set_shader_parameter("dye",Tone.ink(Color(dye)))
	m.set_shader_parameter("flutter",flutter)
	m.set_shader_parameter("mark",mark)
	return m

func forge(seed_: int):
	var f := Forge.new(seed_)
	f.grain = 1.0
	return f

func put(f,parent: Node3D,look: Material=null,label:="Part") -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = label
	m.mesh = f.finish(look if look else Jetty.look())
	parent.add_child(m,true)
	return m

static func tone(f,colour: Color,most:=.14) -> Color:
	# The grain darkens dark wood most, so that is given some back.
	var lift := lerpf(.60,1.0,clampf(colour.get_luminance()*1.5,0,1))
	return Jetty.tone(f,Color(pow(colour.r,lift),pow(colour.g,lift),pow(colour.b,lift)),most)

static func along(f,way_: Vector3):
	f.u_axis = way_
	f.v_axis = Vector3.UP if absf(way_.y)<.5 else Vector3(.7,0,.7)

static func beam(f,a: Vector3,b: Vector3,w: float,h: float,colour: Color):
	var d := b-a
	along(f,d.normalized())
	f.box((a+b)*.5,Vector3(w,h,d.length()),tone(f,colour),Basis.looking_at(d.normalized(),Vector3.UP if absf(d.normalized().y)<.95 else Vector3.RIGHT),.10)

static func line(f,a: Vector3,b: Vector3,r:=.018,colour:=ROPE):
	along(f,(b-a).normalized())
	f.stick(a,b,r,r,tone(f,colour,.2),4)

# Boards standing side by side from a to b, seen from out.
static func boards(f,a: Vector3,b: Vector3,low: float,high: float,out: Vector3,colours: Array,wide:=.21):
	f.u_axis = Vector3.UP
	f.v_axis = (b-a).normalized()
	var length := a.distance_to(b)
	var count := maxi(1,roundi(length/wide))
	for i in count:
		var p := a.lerp(b,float(i)/count)
		var q := a.lerp(b,(i+.94)/count)
		p.y = 0
		q.y = 0
		var push: Vector3 = out*float(f.rng.randf()*.012)
		f.plate(p+push+Vector3.UP*low,q+push+Vector3.UP*low,q+push+Vector3.UP*high,p+push+Vector3.UP*high,out,tone(f,colours[f.rng.randi()%colours.size()],.10))

func prop(path: String,e: float,n: float,y: float,turn:=0.0,parent: Node3D=null,size:=1.0) -> Node3D:
	var thing: Node3D = load("res://props/%s.tscn"%path).instantiate()
	thing.position = at(e,n,y)
	thing.rotation.y = turn
	thing.scale = Vector3.ONE*size
	(parent if parent else under).add_child(thing)
	return thing

# Deck boards run fore and aft, in lengths, and leave the holes open.
static func planking(f,y: float,from: float,to: float,inset: float,holes: Array,colours: Array,wide:=.27):
	along(f,Vector3.FORWARD)
	f.v_axis = Vector3.RIGHT
	var e := -Plan.BEAM+wide*.5
	while e<Plan.BEAM:
		var n: float = from-f.rng.randf()*3.0
		while n<to:
			var far: float = minf(n+3.2+f.rng.randf()*2.2,to)
			var near := maxf(n,from)
			n = far
			# Cut where she narrows, and round the holes.
			var bits := [Vector2(near,far-.012)]
			for hole in holes:
				if e+wide*.5<hole.position.x or e-wide*.5>hole.end.x:
					continue
				var kept := []
				for bit in bits:
					if bit.y<=hole.position.y or bit.x>=hole.end.y:
						kept.append(bit)
						continue
					if bit.x<hole.position.y:
						kept.append(Vector2(bit.x,hole.position.y))
					if bit.y>hole.end.y:
						kept.append(Vector2(hole.end.y,bit.y))
				bits = kept
			for bit in bits:
				var colour := tone(f,colours[f.rng.randi()%colours.size()],.08)
				var last: float = bit.x
				while last<bit.y-.001:
					var next: float = minf(last+1.0,bit.y)
					var a := inner(last,y)+inset
					var b := inner(next,y)+inset
					var l := e-wide*.5+.008
					var r := e+wide*.5-.008
					if minf(absf(l),absf(r))<maxf(a,b):
						# Pitch between the boards, or the sea shows through.
						f.plate(at(clampf(l-.02,-a,a),last-.02,y-.02),at(clampf(r+.02,-a,a),last-.02,y-.02),at(clampf(r+.02,-b,b),next+.02,y-.02),at(clampf(l-.02,-b,b),next+.02,y-.02),Vector3.UP,PITCH)
						f.plate(at(clampf(l,-a,a),last,y),at(clampf(r,-a,a),last,y),at(clampf(r,-b,b),next,y),at(clampf(l,-b,b),next,y),Vector3.UP,colour)
					last = next
		e += wide

# ---------------------------------------------------------------- the hull

# Half her width outside, at a height: round in the bilge, fine at the ends.
static func side(n: float,y: float) -> float:
	var t := clampf((y-KEEL)/(DECK-KEEL),0,1)
	var rake := 2.6*(1.0-t)*smoothstep(6,22,n)
	# As wide at the floor of the hold as at the deck.
	var bilge := lerpf(.45,1.0,pow(clampf((y-KEEL)/(BILGE-KEEL),0,1),.45))
	var run := lerpf(1.0,lerpf(.42,1.0,pow(clampf((y-KEEL)/(LOWER-KEEL),0,1),.8)),smoothstep(-10,-21,n))
	return (Plan.half(minf(n+rake,Plan.BOW+.6))+.17)*bilge*run+maxf(y-DECK,0)*.05

# How high her bulwarks stand along her length.
static func top(n: float) -> float:
	if n<Plan.BREAK+.02:
		return HIGH+RAIL-.10+.30*smoothstep(-15,-21,n)
	return DECK+RAIL+.55*smoothstep(12,24,n)

# Half her width at a floor, for what lines her.
static func inner(n: float,floor_: float) -> float:
	return minf(Plan.half(n),side(n,floor_+.3)-.10)

const STATIONS := 60

func hull():
	var low = forge(11)
	var mid_ = forge(13)
	var high = forge(12)
	# Which part of her a plank at this height belongs to: what shows from the
	# hold, from the middle floor as well, or only from the deck.
	var part := func(y: float): return low if y<BILGE+.42 else mid_ if y<LOWER+.42 else high
	var ends := [Plan.STERN,Plan.BOW+.6]
	for which in [-1,1]:
		for i in STATIONS:
			var a := lerpf(ends[0],ends[1],float(i)/STATIONS)
			var b := lerpf(ends[0],ends[1],float(i+1)/STATIONS)
			var y := KEEL
			while y<DECK-.01:
				var to := minf(y+.27,DECK)
				strake(part.call(y),which,a,b,y,to,colour_at((y+to)*.5))
				y = to
			# The bulwark, with its red inner face. The gate is a piece of its own.
			var gate: Array = Plan.DOORS.gangway
			var mid := (a+b)*.5
			if which==1 and absf(mid-gate[0].y)<gate[1]:
				continue
			var up := top(mid)
			strake(high,which,a,b,DECK,DECK+.12,GILT)
			strake(high,which,a,b,DECK+.12,up-.10,TAR.lightened(.10))
			strake(high,which,a,b,up-.10,up,BAND)
			var e0: float = which*(side(a,DECK)-.13)
			var e1: float = which*(side(b,DECK)-.13)
			var base := DECK if a>=Plan.BREAK-.3 else HIGH-.02
			along(high,Vector3.FORWARD)
			high.plate(at(e0,a,base),at(e1,b,base),at(e1,b,up),at(e0,a,up),Vector3(-which,0,0),tone(high,RED))
			beam(high,at(which*(side(a,up)-.06),a,up+.03),at(which*(side(b,up)-.06),b,up+.03),.30,.075,OAK)
			if i%3==0 and mid>Plan.BREAK:
				beam(high,at(e0-which*.05,a,DECK),at(e0-which*.05,a,up),.10,.12,OAK.darkened(.15))
	# The stem and the head under the bowsprit.
	for y in range(0,ceili((DECK+.5-KEEL)/.44)):
		var h := KEEL+y*.44
		var n := bow_at(h)
		beam(part.call(h),at(0,n-.05,h),at(0,bow_at(h+.44)-.05,h+.46),.24,.34,DARK)
	stern(part,high)
	# Her portholes from outside, a row on either side of the middle floor.
	var eyes = forge(15)
	eyes.grain = 0.0
	for which in [-1,1]:
		for i in 11:
			var n := -17.6+i*3.2
			porthole(high,eyes,Vector3(which*(side(n,LOWER+1.5)+.02),LOWER+1.5,-n),Vector3.RIGHT*which)
	put(eyes,above,shine(LAMP,.45),"Eyes")
	put(low,self,null,"HullLow")
	put(mid_,skirt,null,"HullMiddle")
	put(high,above,null,"HullHigh")
	white_water()

# How far forward she reaches at a height.
static func bow_at(y: float) -> float:
	var t := clampf((y-KEEL)/(DECK-KEEL),0,1.25)
	return Plan.BOW+.6-2.6*(1.0-t)

static func colour_at(y: float) -> Color:
	if y<.25:
		return WEEDY
	if y<3.45:
		return TAR
	if y<3.80:
		return WALE
	if y<3.96:
		return GILT.darkened(.1)
	if y<5.42:
		return BAND
	return WALE

static func strake(f,which: int,a: float,b: float,y0: float,y1: float,colour: Color):
	along(f,Vector3.FORWARD)
	f.plate(at(which*side(a,y0),a,y0),at(which*side(b,y0),b,y0),at(which*side(b,y1),b,y1),at(which*side(a,y1),a,y1),Vector3(which,.1,0),tone(f,colour,.12))

# Her stern: tarred planks, a row of lit windows, and her name.
func stern(part: Callable,high):
	var n := Plan.STERN
	var y := KEEL
	while y<DECK-.05:
		var to := minf(y+.27,DECK)
		var f = part.call(y)
		along(f,Vector3.RIGHT)
		f.plate(at(-side(n,y),n,y),at(side(n,y),n,y),at(side(n,to),n,to),at(-side(n,to),n,to),Vector3(0,0,1),tone(f,colour_at((y+to)*.5),.1))
		y = to
	var wide := side(n,DECK)
	along(high,Vector3.RIGHT)
	high.plate(at(-wide,n,DECK),at(wide,n,DECK),at(wide,n,top(n)),at(-wide,n,top(n)),Vector3(0,0,1),tone(high,BAND))
	high.plate(at(-wide,n+.12,HIGH),at(wide,n+.12,HIGH),at(wide,n+.12,top(n)),at(-wide,n+.12,top(n)),Vector3(0,0,-1),tone(high,RED))
	beam(high,at(-wide-.05,n,top(n)+.04),at(wide+.05,n,top(n)+.04),.30,.11,GILT)
	beam(high,at(-wide-.04,n-.03,DECK-.02),at(wide+.04,n-.03,DECK-.02),.13,.10,GILT)
	beam(high,at(-wide-.02,n-.03,LOWER+.94),at(wide+.02,n-.03,LOWER+.94),.13,.10,GILT)
	var glass = forge(14)
	glass.grain = 0.0
	for i in 5:
		var e := (i-2)*1.72
		var a := e-.56
		var b := e+.56
		var sill := LOWER+1.20
		glass.plate(at(a,n-.05,sill),at(b,n-.05,sill),at(b,n-.05,sill+1.05),at(a,n-.05,sill+1.05),Vector3(0,0,1),LAMP)
		for x in [a,e,b]:
			beam(high,at(x,n-.07,sill-.06),at(x,n-.07,sill+1.11),.05 if x==e else .09,.05,GILT.darkened(.18) if x!=e else DARK)
		for h in 3:
			var up := sill-.04+h*.56
			beam(high,at(a-.04,n-.07,up),at(b+.04,n-.07,up),.05,.05 if h==1 else .09,GILT.darkened(.18) if h!=1 else DARK)
	put(glass,above,shine(LAMP,.75),"SternLights")
	var board := Label3D.new()
	board.text = "MARIGOLD"
	board.font_size = 96
	board.pixel_size = .0084
	board.outline_size = 10
	board.modulate = Color("e6bd62")
	board.outline_modulate = Color("1c2a2c")
	board.shaded = true
	board.position = at(0,n-.10,DECK+.74)
	board.rotation.y = 0
	above.add_child(board)

func shine(colour: Color,strength: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour.darkened(.45)
	m.emission_enabled = true
	m.emission = colour
	m.emission_energy_multiplier = strength
	m.roughness = .5
	glows.append([m,strength])
	return m

func white_water():
	var f := SurfaceTool.new()
	f.begin(Mesh.PRIMITIVE_TRIANGLES)
	var strip := func(which: int,a: float,b: float,wide_a: float,wide_b: float,much_a: float,much_b: float):
		var y := .06
		var ea := which*maxf(side(minf(a,Plan.BOW),y)-.08,0.0) if a>=Plan.STERN and wide_a<5.0 else 0.0
		var eb := which*maxf(side(minf(b,Plan.BOW),y)-.08,0.0) if b>=Plan.STERN else 0.0
		var quad := [[ea,a,0.0,much_a],[ea+which*wide_a,a,1.0,much_a],[eb+which*wide_b,b,1.0,much_b],[ea,a,0.0,much_a],[eb+which*wide_b,b,1.0,much_b],[eb,b,0.0,much_b]]
		for v in quad:
			f.set_color(Color(v[3],0,0))
			f.set_uv(Vector2(v[2],Plan.BOW-v[1]))
			f.add_vertex(at(v[0],v[1],0))
	for which in [-1,1]:
		var steps := 22
		for i in steps:
			var a := lerpf(bow_at(.1)+.35,Plan.STERN,float(i)/steps)
			var b := lerpf(bow_at(.1)+.35,Plan.STERN,float(i+1)/steps)
			var along_a := float(i)/steps
			var along_b := float(i+1)/steps
			strip.call(which,a,b,.6+2.4*sin(minf(along_a*2.2,1.57)),.6+2.4*sin(minf(along_b*2.2,1.57)),lerpf(1.25,.72,pow(along_a,.6)),lerpf(1.25,.72,pow(along_b,.6)))
		for i in 12:
			var a := Plan.STERN-i*2.6
			strip.call(which,a+(1.4 if i==0 else 0.0),a-2.6,5.4+i*.34,5.4+(i+1)*.34,1.0*(1.0-i/12.0),1.0*(1.0-(i+1)/12.0))
	wash = ShaderMaterial.new()
	wash.shader = load("res://voyage/wash.gdshader")
	wash.set_shader_parameter("foam",load("res://art/%s"%FOAM))
	wash.render_priority = 1
	var m := MeshInstance3D.new()
	m.name = "WhiteWater"
	foam = m
	m.mesh = f.commit()
	m.material_override = wash
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

const FOAM := "foam.png"

# ---------------------------------------------------------------- on deck

func decks():
	var f = forge(21)
	var hatch := Plan.MAIN_HATCH
	var well := Plan.STAIR.grow(.02)
	planking(f,DECK,Plan.BREAK-.2,Plan.BOW-.2,.02,[well],PLANKS)
	planking(f,HIGH,Plan.STERN+.1,Plan.BREAK,.02,[],PLANKS)
	# The front of the quarterdeck: panelled, with a door to the captain's room.
	var x := -Plan.half(Plan.BREAK)
	for ladder in Plan.LADDERS+[99.0]:
		var to: float = minf(ladder-Plan.LADDER,Plan.half(Plan.BREAK))
		boards(f,at(x,Plan.BREAK+.02,0),at(to,Plan.BREAK+.02,0),DECK,HIGH-.06,Vector3(0,0,-1),[BAND,BAND.lightened(.05)])
		x = ladder+Plan.LADDER
	beam(f,at(-Plan.half(Plan.BREAK),Plan.BREAK+.02,HIGH-.02),at(Plan.half(Plan.BREAK),Plan.BREAK+.02,HIGH-.02),.16,.13,GILT)
	# A rail along its edge, open at the ladders.
	x = -Plan.half(Plan.BREAK)+.1
	for ladder in Plan.LADDERS+[99.0]:
		var to: float = minf(ladder-Plan.LADDER,Plan.half(Plan.BREAK)-.1)
		balusters(f,at(x,Plan.BREAK-.10,HIGH),at(to,Plan.BREAK-.10,HIGH),.86)
		x = ladder+Plan.LADDER
	for ladder in Plan.LADDERS:
		var steps := 5
		for i in steps:
			var t := (i+.5)/steps
			along(f,Vector3.RIGHT)
			f.box(at(ladder,Plan.BREAK+Plan.STEPS*(1.0-t),DECK+Plan.POOP*(i+1.0)/steps-.03),Vector3(Plan.LADDER*2-.1,.06,.34),tone(f,PLANKS[i%5]))
		for side_ in [-1,1]:
			var e: float = ladder+side_*Plan.LADDER
			beam(f,at(e,Plan.BREAK+Plan.STEPS+.05,DECK+.05),at(e,Plan.BREAK,HIGH),.07,.24,OAK)
			beam(f,at(e,Plan.BREAK+Plan.STEPS,DECK+.86),at(e,Plan.BREAK,HIGH+.86),.07,.06,OAK.lightened(.1))
			beam(f,at(e,Plan.BREAK+Plan.STEPS,DECK),at(e,Plan.BREAK+Plan.STEPS,DECK+.92),.09,.09,OAK)
	# The main hatch, battened down.
	var c := hatch.get_center()
	for side_ in [-1,1]:
		beam(f,at(c.x+side_*hatch.size.x*.5,hatch.position.y,DECK+.18),at(c.x+side_*hatch.size.x*.5,hatch.end.y,DECK+.18),.14,.36,OAK)
		beam(f,at(hatch.position.x,c.y+side_*hatch.size.y*.5,DECK+.18),at(hatch.end.x,c.y+side_*hatch.size.y*.5,DECK+.18),.14,.36,OAK)
	along(f,Vector3.RIGHT)
	for i in 10:
		f.box(at(c.x,hatch.position.y+.18+i*.325,DECK+.35),Vector3(hatch.size.x-.1,.05,.30),tone(f,PLANKS[(i*2)%5].darkened(.12)))
	for e in [-.95,.95]:
		beam(f,at(c.x+e,hatch.position.y,DECK+.40),at(c.x+e,hatch.end.y,DECK+.40),.10,.05,IRON)
	# The way below: a coaming on three sides, and its own handrail.
	var r := Plan.STAIR
	beam(f,at(r.position.x,r.position.y,DECK+.09),at(r.end.x,r.position.y,DECK+.09),.12,.18,OAK)
	for e in [r.position.x,r.end.x]:
		beam(f,at(e,r.position.y,DECK+.09),at(e,r.end.y,DECK+.09),.12,.18,OAK)
	balusters(f,at(r.end.x,r.position.y,DECK),at(r.end.x,r.end.y-.1,DECK),.88)
	balusters(f,at(r.position.x,r.position.y,DECK),at(r.end.x,r.position.y,DECK),.88)
	for e in [r.position.x,r.end.x]:
		boards(f,at(e,r.position.y,0),at(e,r.end.y,0),DECK-.9,DECK,Vector3(signf(r.get_center().x-e),0,0),[DARK,OAK.darkened(.3)])
	boards(f,at(r.position.x,r.position.y,0),at(r.end.x,r.position.y,0),DECK-.5,DECK,Vector3(0,0,-1),[DARK])
	put(f,above,null,"Deck")

static func balusters(f,a: Vector3,b: Vector3,high: float):
	var count := maxi(1,roundi(a.distance_to(b)/.34))
	for i in count+1:
		var p := a.lerp(b,float(i)/count)
		f.u_axis = Vector3.UP
		f.v_axis = Vector3(.7,0,.7)
		var end: bool = i==0 or i==count
		if end:
			f.box(p+Vector3.UP*high*.52,Vector3(.10,high*1.04,.10),tone(f,OAK))
		else:
			f.stick(p,p+Vector3.UP*high*.45,.030,.044,tone(f,OAK.lightened(.06)),6)
			f.stick(p+Vector3.UP*high*.45,p+Vector3.UP*high,.044,.026,tone(f,OAK.lightened(.06)),6)
	beam(f,a+Vector3.UP*high,b+Vector3.UP*high,.12,.07,OAK.lightened(.10))

func fittings():
	var f = forge(31)
	# The binnacle and the post the wheel turns on.
	var h := Plan.HELM
	beam(f,at(h.x,h.y+.12,HIGH),at(h.x,h.y+.12,HIGH+1.02),.24,.20,OAK)
	along(f,Vector3.UP)
	f.box(at(h.x,h.y+.95,HIGH+.45),Vector3(.42,.90,.36),tone(f,OAK.darkened(.1)))
	f.box(at(h.x,h.y+.95,HIGH+.93),Vector3(.50,.07,.44),tone(f,BRASS))
	f.stick(at(h.x,h.y+.95,HIGH+.96),at(h.x,h.y+.95,HIGH+1.12),.13,.07,tone(f,BRASS),8)
	# The windlass and its cable, forward.
	var lass := Plan.WINDLASS.get_center().y
	for e in [-.80,.80]:
		beam(f,at(e,lass,DECK),at(e,lass,DECK+.90),.18,.26,OAK)
	along(f,Vector3.RIGHT)
	f.stick(at(-1.2,lass,DECK+.58),at(1.2,lass,DECK+.58),.23,.23,tone(f,OAK.lightened(.06)),8)
	for i in 5:
		f.stick(at(-.44+i*.11,lass,DECK+.58),at(-.35+i*.11,lass,DECK+.58),.28,.28,tone(f,ROPE),9)
	for a in 4:
		var spoke := Vector3(0,sin(a*PI*.5+.4),cos(a*PI*.5+.4))*.55
		line(f,at(1.1,lass,DECK+.58),at(1.1,lass,DECK+.58)+spoke,.028,OAK)
	# Coils of rope by the masts and the rails, and pins along the rails.
	for c in [Vector3(-5.5,.8,.28),Vector3(5.5,-3.6,.26),Vector3(1.0,-2.9,.26),Vector3(-1.2,12.2,.28),Vector3(2.6,19.2,.24),Vector3(-3.0,-11.6,.24),Vector3(5.2,10.4,.26)]:
		var y := HIGH if c.y<Plan.BREAK else DECK
		for i in 4:
			coil(f,at(c.x,c.y,y+.04+i*.05),c.z-(i%2)*.03)
	for which in [-1,1]:
		for i in 9:
			var n: float = [-4.8,-4.5,-4.2,-3.9,7.6,7.9,8.2,10.2,10.5][i]
			var e: float = which*(side(n,DECK)-.24)
			line(f,at(e,n,DECK+.66),at(e,n,DECK+.96),.022,OAK.lightened(.2))
	# A deck bell under its little gallows at the break of the quarterdeck.
	for e in [-.24,.24]:
		beam(f,at(e,Plan.BREAK-.10,HIGH+.8),at(e,Plan.BREAK-.10,HIGH+1.36),.07,.07,OAK)
	beam(f,at(-.34,Plan.BREAK-.10,HIGH+1.38),at(.34,Plan.BREAK-.10,HIGH+1.38),.13,.07,OAK)
	put(f,above,null,"Fittings")
	var b = forge(32)
	b.grain = 0.0
	b.stick(Vector3(0,-.30,0),Vector3(0,-.24,0),.17,.135,BRASS,12)
	b.stick(Vector3(0,-.24,0),Vector3(0,-.06,0),.135,.085,BRASS.lightened(.05),12)
	b.stick(Vector3(0,-.06,0),Vector3(0,0,0),.085,.02,BRASS,12)
	b.stick(Vector3(0,-.36,0),Vector3(0,-.28,0),.03,.03,IRON,6)
	bell = Node3D.new()
	bell.position = at(0,Plan.BREAK-.10,HIGH+1.36)
	above.add_child(bell)
	var metal := StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.vertex_color_is_srgb = true
	metal.metallic = .55
	metal.roughness = .38
	put(b,bell,metal,"Bell")
	# Her wheel.
	var w = forge(33)
	for i in 8:
		var a := i*TAU/8
		var out := Vector3(cos(a),sin(a),0)
		along(w,out)
		w.stick(out*.08,out*.52,.022,.026,tone(w,OAK.lightened(.12)),6)
		w.stick(out*.52,out*.74,.020,.030,tone(w,OAK.lightened(.2)),6)
		for r in [.50]:
			var next := Vector3(cos(a+TAU/8),sin(a+TAU/8),0)
			var mid := Vector3(cos(a+TAU/16),sin(a+TAU/16),0)
			beam(w,out*r,mid*r,.07,.075,OAK)
			beam(w,mid*r,next*r,.07,.075,OAK)
	w.stick(Vector3(0,0,-.07),Vector3(0,0,.07),.10,.10,tone(w,BRASS),10)
	wheel = Node3D.new()
	wheel.position = at(h.x,h.y-.06,HIGH+1.02)
	above.add_child(wheel)
	put(w,wheel,null,"Wheel")
	# What is lashed on deck.
	for i in Plan.LASHED.size():
		var c: Vector3 = Plan.LASHED[i]
		prop(["goods/barrel_a","goods/barrel_b","goods/crate_b","goods/wine_barrel","goods/barrel_a"][i],c.x,c.y,DECK,i*1.3,above)
	prop("goods/bucket_a",-2.4,.6,DECK,.4,above)
	prop("goods/bucket_b",2.6,-8.4,DECK,.4,above)
	# The gate in the rail: shut under way, swung in at her berth, with a plank.
	var gate: Array = Plan.DOORS.gangway
	var n: float = gate[0].y
	var out := side(n,DECK)
	var g = forge(34)
	boards(g,at(out-.10,n-gate[1],0),at(out-.10,n+gate[1],0),DECK+.02,DECK+RAIL-.04,Vector3(-1,0,0),[RED])
	boards(g,at(out,n-gate[1],0),at(out,n+gate[1],0),DECK-.02,DECK+RAIL-.04,Vector3(1,0,0),[TAR.lightened(.1)])
	beam(g,at(out-.05,n-gate[1],DECK+RAIL),at(out-.05,n+gate[1],DECK+RAIL),.26,.075,OAK)
	put(g,sailing,null,"Gate")
	var p = forge(35)
	beam(p,at(out-.02,n-gate[1],DECK),at(out-.02,n-gate[1],DECK+RAIL+.1),.14,.14,OAK)
	beam(p,at(out-.02,n+gate[1],DECK),at(out-.02,n+gate[1],DECK+RAIL+.1),.14,.14,OAK)
	# She stands high out of the water, so her way ashore is a flight of steps
	# down her side: a landing at the gate, then north to the pier.
	var near := out-.10
	var far := near+1.45
	for i in 6:
		beam(p,at(near,n-.70+i*.28,DECK-.05),at(far,n-.70+i*.28,DECK-.05),.26,.06,PLANKS[i%5])
	for e in [near+.75,far-.05]:
		beam(p,at(e,n-.80,DECK-.13),at(e,n+.80,DECK-.13),.12,.14,OAK)
	var top_ := Vector2(n+.80,DECK-.02)
	var foot := Vector2(n+7.0,1.36)
	var steps := 17
	var mid := (near+.35+far)*.5
	for i in steps:
		var t := (i+.5)/steps
		along(p,Vector3.RIGHT)
		p.box(at(mid,lerpf(top_.x,foot.x,t),lerpf(top_.y,foot.y,t)),Vector3(1.05,.055,.34),tone(p,PLANKS[i%5]))
	for e in [mid-.56,mid+.56]:
		beam(p,at(e,top_.x-.1,top_.y-.10),at(e,foot.x,foot.y-.04),.07,.24,OAK)
		var last := at(e,n-.75,DECK)+Vector3.UP*.92
		if e>mid:
			beam(p,at(e,n-.75,DECK-.05),last,.07,.07,OAK)
		for i in 5:
			var t := i/4.0
			var stand := at(e,lerpf(top_.x,foot.x,t),lerpf(top_.y,foot.y,t))
			beam(p,stand,stand+Vector3.UP*.95,.07,.07,OAK)
			if i or e>mid:
				Jetty.rope(p,last,stand+Vector3.UP*.90,.10)
			last = stand+Vector3.UP*.90
	# Her lines to the pier: [where aboard, where on the pier].
	for l in [[19.0,3.6],[9.5,2.6],[-9.4,-6.4],[-18.5,-6.9]]:
		Jetty.rope(p,at(side(l[0],DECK)-.05,l[0],DECK+.85),at(7.6,l[1],1.75),.8)
	put(p,berthed,null,"Plank")

static func coil(f,c: Vector3,r: float):
	for i in 9:
		var a := i*TAU/9
		var b := (i+1)*TAU/9
		line(f,c+Vector3(cos(a),0,sin(a))*r,c+Vector3(cos(b),0,sin(b))*r,.028)

# ---------------------------------------------------------------- masts, sails and lines

const R := 1.34              # how much taller than a small brig's
const COURSE := 5.3*R        # her yards' heights above the deck
const TOPSAIL := 10.4*R
const TRUCK := 14.2*R

func rig():
	var wood := soft_look(3.4)
	soft.append(wood)
	var f = forge(41)
	for i in 2:
		var m: Vector2 = Plan.MASTS[i]
		var tall := TRUCK-i*.9
		f.u_axis = Vector3.UP
		f.v_axis = Vector3(.7,0,.7)
		f.stick(at(m.x,m.y,DECK),at(m.x,m.y,DECK+7.2*R),.25,.20,tone(f,PLANKS[0]),10)
		f.stick(at(m.x,m.y+.12,DECK+6.6*R),at(m.x,m.y+.12,DECK+tall),.15,.06,tone(f,PLANKS[2]),8)
		for y in [.0,.9,1.0,4.6*R,6.5*R,6.75*R]:
			f.stick(at(m.x,m.y,DECK+y),at(m.x,m.y,DECK+y+.10),.275,.275,tone(f,IRON if y else OAK),10)
		# The top: a small platform where the two halves of the mast meet.
		f.box(at(m.x,m.y,DECK+6.72*R),Vector3(2.3,.09,1.6),tone(f,OAK))
		for y in [COURSE,TOPSAIL-i*.6]:
			var reach: float = 6.0 if y==COURSE else 4.1
			along(f,Vector3.RIGHT)
			for e in [-1,1]:
				f.stick(at(0,m.y+.30,DECK+y),at(e*reach,m.y+.30,DECK+y),.13,.07,tone(f,OAK.lightened(.05)),7)
				line(f,at(0,m.y+.12,DECK+y+1.8),at(e*reach*.94,m.y+.30,DECK+y+.05),.014)
		# Shrouds on either side with ratlines across, and stays to the ends.
		for which in [-1,1]:
			var feet := []
			for k in 4:
				var n: float = m.y+.6+k*.62 if i==0 else m.y-1.3-k*.62
				feet.append(at(which*(side(n,DECK)+.03),n,DECK+.95))
			var head := at(m.x+which*.12,m.y-.05,DECK+6.7*R)
			for foot in feet:
				line(f,foot,head,.020,DARK)
			for k in range(1,19):
				var t := k/20.0
				line(f,feet[0].lerp(head,t),feet[3].lerp(head,t),.010,ROPE)
	var bow := at(0,Plan.BOW+6.6,DECK+2.9)
	along(f,Vector3.FORWARD)
	f.stick(at(0,Plan.BOW-1.8,DECK+.80),bow,.21,.09,tone(f,PLANKS[0]),8)
	var fore: Vector2 = Plan.MASTS[1]
	var main: Vector2 = Plan.MASTS[0]
	line(f,bow,at(0,fore.y,DECK+12.4*R),.016,DARK)
	line(f,bow.lerp(at(0,Plan.BOW-1.8,DECK+.80),.35),at(0,fore.y,DECK+6.8*R),.018,DARK)
	line(f,at(0,fore.y,DECK+.8),at(0,main.y,DECK+6.8*R),.018,DARK)
	line(f,at(0,fore.y,DECK+7.0*R),at(0,main.y,DECK+13.0*R),.014,DARK)
	for which in [-1,1]:
		line(f,at(which*(side(-15,DECK)-.02),-15,HIGH+.9),at(0,main.y,DECK+13.0*R),.014,DARK)
		line(f,at(which*(side(-9.6,DECK)-.02),-9.6,DECK+.95),at(0,main.y,DECK+12.0*R),.014,DARK)
	put(f,above,wood,"Masts")
	# Sails: set and full of a south wind, or rolled along the yards.
	# They open wide: whoever is learning to walk needs to see where to.
	var plain := cloth_look(6.0)
	var fancy := cloth_look(6.0,"d9cfb6",0.0,1.25)
	soft.append_array([plain,fancy])
	for i in 2:
		var m: Vector2 = Plan.MASTS[i]
		var high := TOPSAIL-i*.6
		sail(Vector2(-5.5,5.5),Vector2(-5.25,5.25),m.y+.34,DECK+COURSE-.06,DECK+2.7+i*.3,1.45,plain)
		sail(Vector2(-3.75,3.75),Vector2(-5.15,5.15),m.y+.34,DECK+high-.06,DECK+COURSE+.7,1.55,fancy if i==0 else plain)
		var r = forge(44+i)
		for y in [COURSE,high]:
			var reach: float = 5.6 if y==COURSE else 3.8
			for k in 14:
				var a := lerpf(-reach,reach,k/14.0)
				var b := lerpf(-reach,reach,(k+1)/14.0)
				var fat := .19+.08*sin(k*2.4)
				along(r,Vector3.RIGHT)
				r.stick(at(a,m.y+.36,DECK+y+.05),at(b,m.y+.36,DECK+y+.05),fat,.19+.08*sin((k+1)*2.4),tone(r,CREAM,.1),8)
				if k%2:
					r.stick(at(a,m.y+.36,DECK+y+.04),at(a+.05,m.y+.36,DECK+y+.04),fat+.025,fat+.025,tone(r,ROPE),8)
		put(r,berthed,wood,"Furled")
	jib(at(0,Plan.BOW+6.0,DECK+3.0),at(0,fore.y+1.1,DECK+10.6*R),at(.5,fore.y+4.0,DECK+3.1),plain)
	# A pennant at the main truck and her owner's flag at the stern.
	flag(at(0,main.y+.12,DECK+TRUCK),3.4,.52,"8c3a28",true)
	var staff = forge(47)
	staff.stick(at(0,Plan.STERN+.05,HIGH+.6),at(0,Plan.STERN-1.1,HIGH+4.2),.06,.035,tone(staff,OAK),7)
	put(staff,above,null,"Staff")
	flag(at(0,Plan.STERN-1.06,HIGH+4.1),2.5,1.5,"24595c",false)

# Corners by half width at the head and foot; belly forward, to the north.
func sail(head: Vector2,foot: Vector2,n: float,high: float,low: float,belly: float,look: Material):
	var f := SurfaceTool.new()
	f.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := 14
	var rows := 9
	for j in rows+1:
		for i in cols+1:
			var u := float(i)/cols
			var v := float(j)/rows
			var span := head.lerp(foot,v)
			var full := pow(sin(u*PI),.75)*sin((v*.86+.07)*PI)
			f.set_uv(Vector2(u,v))
			f.set_uv2(Vector2(lerpf(span.x,span.y,u),v*(high-low)))
			f.add_vertex(at(lerpf(span.x,span.y,u)*(1.0-.05*sin(v*PI)),n+belly*full,lerpf(high,low+.42*sin(u*PI)*v,v)))
	grid_faces(f,cols,rows)
	f.generate_normals()
	hang(f,look,sailing,"Sail")

static func grid_faces(f: SurfaceTool,cols: int,rows: int):
	for j in rows:
		for i in cols:
			var a := j*(cols+1)+i
			for k in [a,a+1,a+cols+2,a,a+cols+2,a+cols+1]:
				f.add_index(k)

func hang(f: SurfaceTool,look: Material,parent: Node3D,label: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = label
	m.mesh = f.commit()
	m.material_override = look
	parent.add_child(m,true)
	return m

func jib(tack: Vector3,peak: Vector3,clew: Vector3,look: Material):
	var f := SurfaceTool.new()
	f.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 9:
		for i in 9:
			var u := i/8.0
			var v := j/8.0
			var luff := peak.lerp(tack,v)
			var leech := peak.lerp(clew,v)
			f.set_uv(Vector2(u,v))
			f.set_uv2(Vector2(u*v*5.0,v*8.0))
			f.add_vertex(luff.lerp(leech,u)+Vector3(.75*sin(u*PI)*sin(v*PI*.9),0,0))
	grid_faces(f,8,8)
	f.generate_normals()
	hang(f,look,sailing,"Jib")

func flag(top_: Vector3,length: float,high: float,dye: String,pointed: bool):
	var f := SurfaceTool.new()
	f.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 4:
		for i in 13:
			var u := i/12.0
			var v := j/3.0
			var narrow := high*(1.0-u*.85 if pointed else 1.0)
			f.set_uv(Vector2(u,v))
			f.set_uv2(Vector2(u*length,v*high))
			f.add_vertex(top_+Vector3(.25*u,-v*narrow-(high-narrow)*.5-.12*u*u*length,-u*length))
	grid_faces(f,12,3)
	f.generate_normals()
	var look := cloth_look(2.6,dye,1.0)
	soft.append(look)
	hang(f,look,above,"Flag")

# ---------------------------------------------------------------- below decks

const TEAL := [Color("3f6a69"),Color("456f6c"),Color("3a6362")]
const PALE := [Color("c3bca6"),Color("bab39d"),Color("cbc4ae")]
const OCHRE := [Color("a4824c"),Color("9b7a47"),Color("ab8953")]
const BARE := [Color("86663f"),Color("7c5d39"),Color("8f6e46")]
const STRIPE := [Color("cdbf9d"),Color("8c3a2c")]
const ROUGH := [Color("675037"),Color("5e4931"),Color("70583d")]
const SLATE := [Color("6f8494"),Color("677b8b"),Color("788d9c")]
const ROSE := [Color("c49a88"),Color("bb917f"),Color("cda593")]
# The two washrooms are told apart by their doors, their mats and their walls.
const LEAVES := {"men": Color("2c5068"), "women": Color("8a4660")}

# How far along her the portholes of the middle floor are, seen from inside.
const PORTHOLES := [-18.2,-14.6,-10.2,-6.4,-3.4,-.4,11.6,15.0]

func below_decks():
	# From stern to bow on the middle floor: how each space is lined.
	var spaces := [[Plan.AFT,Plan.CABINS,TEAL],[Plan.CABINS,Plan.LOBBY,BARE],[Plan.LOBBY,Plan.MESS,OCHRE],[Plan.MESS,Plan.FORE,BARE]]
	line_with(spaces,LOWER,under,PORTHOLES,[Plan.HATCH])
	line_with([[Plan.HOLD_AFT,-.5,ROUGH],[-.5,9.0,ROUGH],[9.0,Plan.FORE,ROUGH]],BILGE,hold,[],[])
	# Each wall across, by what its south face looks into.
	wall("aft","n",Plan.AFT,[],[[-5.1,5.1,ROUGH]])
	wall("cabins","n",Plan.CABINS,["cabin","men","women"],[[-5.85,Plan.SIDES[0],TEAL],[Plan.SIDES[0],Plan.SIDES[1],SLATE],[Plan.SIDES[1],5.85,ROSE]])
	wall("lobby","n",Plan.LOBBY,["mess"],[[-6.15,6.15,BARE]])
	wall("mess","n",Plan.MESS,["passage"],[[-6.15,6.15,OCHRE]])
	wall("fore","n",Plan.FORE,[],[[-4.3,4.3,BARE]])
	wall("men","e",Plan.SIDES[0],[],[[Plan.AFT,Plan.CABINS,SLATE]])
	wall("women","e",Plan.SIDES[1],[],[[Plan.AFT,Plan.CABINS,ROSE]])
	wall("shop","e",Plan.SHOP.x,["barber"],[[Plan.MESS,Plan.SHOP.y,STRIPE]])
	wall("shop_n","n",Plan.SHOP.y,[],[[Plan.SHOP.x,6.0,STRIPE]])
	into = hold
	ground = BILGE
	wall("hold_aft","n",Plan.HOLD_AFT,[],[[-6.0,6.0,ROUGH]])
	wall("hold_fore","n",Plan.FORE,[],[[-4.0,4.0,ROUGH]])
	into = under
	ground = LOWER
	flight(upward,Plan.STAIR,LOWER,DECK,false,"stair")
	flight(downward,Plan.HATCH,BILGE,LOWER,true,"stores")
	# Where the masts come down through her.
	for level in [[LOWER,under],[BILGE,hold]]:
		var post = forge(57)
		for m in Plan.MASTS:
			post.u_axis = Vector3.UP
			post.v_axis = Vector3(.7,0,.7)
			post.stick(at(m.x,m.y,level[0]),at(m.x,m.y,level[0]+HEAD+.05),.26,.25,tone(post,PLANKS[1]),10)
			for y in [.05,1.5,1.62]:
				post.stick(at(m.x,m.y,level[0]+y),at(m.x,m.y,level[0]+y+.09),.28,.28,tone(post,IRON),10)
		put(post,level[1],null,"MastFeet")

# Floor, far side and near side of one floor, a mesh to each space so that no
# lamp has the whole length of her to light.
func line_with(spaces: Array,floor_: float,parent: Node3D,holes: Array,wells: Array):
	var lit = forge(53)
	lit.grain = 0.0
	var first: float = spaces[0][0]
	for s in spaces:
		var f = forge(51+int(s[0]))
		# On past the last walls, to both ends of her.
		planking(f,floor_,Plan.STERN+.1 if s[0]==first else s[0],Plan.BOW-.9 if s==spaces.back() else s[1],-.04,wells,FLOOR,.31)
		put(f,parent,null,"Floor")
		# The far side of the hull, lined, with portholes on the middle floor.
		var lining = forge(52+int(s[1]))
		var n: float = s[0]
		while n<s[1]-.01:
			var to: float = minf(n+.8,s[1])
			var a := -inner(n,floor_)
			var b := -inner(to,floor_)
			boards(lining,at(a+.05,n,0),at(b+.05,to,0),floor_,floor_+KNEE,Vector3(1,0,0),ROUGH if s[2]==ROUGH else BARE)
			boards(lining,at(a+.04,n,0),at(b+.04,to,0),floor_+KNEE,floor_+HEAD,Vector3(1,0,0),s[2])
			beam(lining,at(a-.02,n,floor_+HEAD*.5),at(b-.02,to,floor_+HEAD*.5),.03,HEAD,PITCH)
			beam(lining,at(a+.07,n,floor_+KNEE),at(b+.07,to,floor_+KNEE),.07,.09,OAK)
			beam(lining,at(a-.04,n,floor_+HEAD),at(b-.04,to,floor_+HEAD),.24,.10,DARK)
			beam(lining,at(a+.10,n,floor_),at(a+.10,n,floor_+HEAD),.13,.15,DARK)
			n = to
		for hole in holes:
			if hole>s[0] and hole<s[1]:
				porthole(lining,lit,Vector3(-inner(hole,floor_)+.09,floor_+1.52,-hole),Vector3.RIGHT)
		put(lining,parent,null,"Lining")
	if holes:
		panes = shine(Color("bfe3ea"),.62)
		put(lit,parent,panes,"Portholes")
	# The near side of the hull is only ever seen cut down.
	var near = forge(54)
	var last: float = spaces.back()[1]
	for i in 44:
		var n := lerpf(first,last,i/44.0)
		var to := lerpf(first,last,(i+1)/44.0)
		boards(near,at(inner(n,floor_)-.04,n,0),at(inner(to,floor_)-.04,to,0),floor_,floor_+.44,Vector3(-1,0,0),BARE)
		beam(near,at(inner(n,floor_)+.06,n,floor_+.46),at(inner(to,floor_)+.06,to,floor_+.46),.24,.08,DARK)
	put(near,parent,null,"NearSide")

# A stair between two floors, with a handrail, and what bars it while it is shut.
# Both climb to the north, so that their treads face the eye. down: the way in is
# from above, through a hatch.
func flight(parent: Node3D,r: Rect2,low: float,high: float,down: bool,id: String):
	var t = forge(55)
	var steps := 11
	var foot := r.position.y
	var head := r.end.y
	for i in steps:
		var up: float = low+(high-low)*(i+1.0)/steps
		var n := lerpf(foot,head,(i+.5)/steps)
		along(t,Vector3.RIGHT)
		t.box(at(r.get_center().x,n,up-.04),Vector3(r.size.x-.16,.07,r.size.y/steps+.05),tone(t,FLOOR[i%5].lightened(.10)))
	for e in [r.position.x+.05,r.end.x-.05]:
		beam(t,at(e,foot,low+.05),at(e,head,high-.10),.08,.30,DARK)
	put(t,parent,null,"Stair")
	var rail = forge(56)
	for e in ([r.position.x,r.end.x] if down else [r.end.x]):
		beam(rail,at(e,foot,low+.95),at(e,head-.6,high-.25),.07,.06,OAK.lightened(.1))
		beam(rail,at(e,foot,low),at(e,foot,low+1.02),.11,.11,OAK)
	put(rail,parent if not down else hold,null,"Handrail")
	var c := r.get_center().x
	var bar := Node3D.new()
	bar.name = "Barred_"+id
	under.add_child(bar)
	barred[id] = bar
	var b = forge(58)
	if down:
		# A coaming and a rail round the hatch, and a grating over it.
		var f = forge(59)
		for e in [r.position.x,r.end.x]:
			beam(f,at(e,r.position.y,high+.07),at(e,r.end.y,high+.07),.12,.14,OAK)
			balusters(f,at(e,r.position.y,high),at(e,r.end.y,high),.88)
			boards(f,at(e,r.position.y,0),at(e,r.end.y,0),high-.9,high,Vector3(signf(c-e),0,0),[DARK,OAK.darkened(.3)])
		beam(f,at(r.position.x,foot,high+.07),at(r.end.x,foot,high+.07),.12,.14,OAK)
		balusters(f,at(r.position.x,foot,high),at(r.end.x,foot,high),.88)
		put(f,under,null,"Coaming")
		for i in 10:
			beam(b,at(r.position.x+.08,r.position.y+.2+i*.46,high+.05),at(r.end.x-.08,r.position.y+.2+i*.46,high+.05),.13,.07,OAK)
		for i in 6:
			beam(b,at(r.position.x+.2+i*.38,r.position.y+.05,high+.09),at(r.position.x+.2+i*.38,r.end.y-.05,high+.09),.10,.05,OAK.lightened(.06))
		beam(b,at(c-.35,head-.32,high+.14),at(c+.35,head-.32,high+.14),.08,.05,IRON)
	else:
		# A rope from post to post.
		for e in [r.position.x+.10,r.end.x]:
			beam(b,at(e,foot-.06,low),at(e,foot-.06,low+.98),.09,.09,OAK)
		Jetty.rope(b,at(r.position.x+.10,foot-.06,low+.88),at(r.end.x,foot-.06,low+.88),.14)
	put(b,bar,null,"Bar")

static func porthole(f,glass,c: Vector3,out: Vector3):
	var u := Vector3.UP.cross(out).normalized()
	for i in 10:
		var a := i*TAU/10
		var b := (i+1)*TAU/10
		var p := c+(u*cos(a)+Vector3.UP*sin(a))*.23
		var q := c+(u*cos(b)+Vector3.UP*sin(b))*.23
		beam(f,p,q,.06,.07,BRASS)
		glass.plate(c,c,c+(q-c)*.95-out*.01,c+(p-c)*.95-out*.01,out,Color("bfe3ea"))

# A partition: knee-high for good, the rest on a look of its own that fades
# away when it stands between the eye and the room.
var into: Node3D = under     # the floor being fitted out
var ground := LOWER

func wall(id: String,runs: String,level: float,openings: Array,faces: Array):
	var span := [faces[0][0],faces.back()[1]]
	var look := soft_look(0.0)
	var low = forge(id.hash()%977)
	var high = forge(id.hash()%977+1)
	var across := runs=="n"
	var spot := func(along_: float,off:=0.0) -> Vector3: return at(along_,level+off,0) if across else at(level+off,along_,0)
	var out := Vector3(0,0,1) if across else Vector3(1,0,0)
	var back := -.055 if across else .055
	var gaps := []
	for door in openings:
		var d: Array = Plan.DOORS[door]
		var c: float = d[0].x if across else d[0].y
		gaps.append([c-d[1],c+d[1]])
	for face in faces:
		var from: float = face[0]
		for gap in gaps+[[face[1],face[1]]]:
			if gap[1]<=face[0] or gap[0]>face[1]:
				continue
			var to: float = minf(gap[0],face[1])
			if to-from>.02:
				var wood: Array = BARE if face[2] not in [ROUGH] else ROUGH
				for which in [1,-1]:
					var off: float = back*which
					boards(low,spot.call(from,off),spot.call(to,off),ground,ground+KNEE,out*which,wood)
					boards(high,spot.call(from,off),spot.call(to,off),ground+KNEE,ground+HEAD,out*which,face[2] if which==1 else BARE,.14 if face[2]==STRIPE else .21)
				# Something solid between the two skins.
				beam(low,spot.call(from)+Vector3.UP*(ground+KNEE*.5),spot.call(to)+Vector3.UP*(ground+KNEE*.5),.03,KNEE,PITCH)
				beam(high,spot.call(from)+Vector3.UP*(ground+(KNEE+HEAD)*.5),spot.call(to)+Vector3.UP*(ground+(KNEE+HEAD)*.5),.03,HEAD-KNEE,PITCH)
				beam(low,spot.call(from)+Vector3.UP*(ground+KNEE),spot.call(to)+Vector3.UP*(ground+KNEE),.18,.07,OAK)
				beam(low,spot.call(from,back*1.4)+Vector3.UP*(ground+.08),spot.call(to,back*1.4)+Vector3.UP*(ground+.08),.05,.16,DARK)
			from = maxf(from,gap[1])
	for gap in gaps:
		for e in gap:
			beam(low,spot.call(e)+Vector3.UP*ground,spot.call(e)+Vector3.UP*(ground+KNEE+.04),.17,.12,DARK)
			beam(high,spot.call(e)+Vector3.UP*(ground+KNEE),spot.call(e)+Vector3.UP*(ground+2.12),.17,.12,DARK)
		beam(high,spot.call(gap[0]-.1)+Vector3.UP*(ground+2.10),spot.call(gap[1]+.1)+Vector3.UP*(ground+2.10),.19,.13,DARK)
		for which in [1,-1]:
			boards(high,spot.call(gap[0],back*which),spot.call(gap[1],back*which),ground+2.12,ground+HEAD,out*which,BARE)
	beam(high,spot.call(span[0])+Vector3.UP*(ground+HEAD),spot.call(span[1])+Vector3.UP*(ground+HEAD),.20,.12,DARK)
	put(low,into,null,"Low_"+id)
	var part := {"id":id,"look":look,"runs":runs,"at":level,"span":span,"cut":0.0,"high":[put(high,into,look,"High_"+id)]}
	walls.append(part)
	for door in openings:
		leaf(door,part,across)

# What hangs on a wall goes when the wall does: [timber, what shines].
var hung := {}
func on_wall(id: String) -> Array:
	if not hung.has(id):
		var glow = forge(id.hash()%907)
		glow.grain = 0.0
		hung[id] = [forge(id.hash()%907+1),glow]
	return hung[id]

func hang_up():
	for part in walls:
		if hung.has(part.id):
			part.high.append(put(hung[part.id][0],under,null,"Hung_"+part.id))
			part.high.append(put(hung[part.id][1],under,vivid(),"Shine_"+part.id))

# A door hangs on its far or left post and stands open until it is shut.
func leaf(id: String,part: Dictionary,across: bool):
	var d: Array = Plan.DOORS[id]
	var wide: float = d[1]*2-.08
	var hinge := Node3D.new()
	hinge.name = "Door_"+id
	hinge.position = at(d[0].x-d[1]+.04,d[0].y,LOWER) if across else at(d[0].x,d[0].y-d[1]+.04,LOWER)
	hinge.rotation.y = 0.0 if across else PI*.5
	under.add_child(hinge)
	var paint: Color = LEAVES.get(id,RED)
	for half_ in 2:
		var f = forge(id.hash()%911+half_)
		var low := .03 if half_==0 else KNEE
		var high := KNEE if half_==0 else 2.02
		for side_ in [-1,1]:
			boards(f,Vector3(0,0,side_*.028),Vector3(wide,0,side_*.028),low,high,Vector3(0,0,side_),[paint.lightened(.04),paint],.19)
		along(f,Vector3.RIGHT)
		for y in ([.28] if half_==0 else [1.25,1.80]):
			f.box(Vector3(wide*.5,y,0),Vector3(wide-.02,.11,.095),tone(f,DARK))
		if half_==1:
			f.stick(Vector3(wide-.12,1.02,-.09),Vector3(wide-.12,1.02,.09),.030,.030,tone(f,BRASS),8)
		var m := put(f,hinge,part.look if half_==1 else null,"Leaf")
		if half_==1:
			part.high.append(m)
	# Whose washroom it is, painted on the lower half: the door is seen from the
	# lobby over a wall cut down to its knees, and a sign any higher would go with it.
	if LEAVES.has(id):
		var f = forge(67)
		f.grain = 0.0
		pictogram(f,Vector3(wide*.5,.045,.058),.75,id=="women")
		put(f,hinge,null,"Sign")
	var rest := hinge.rotation.y
	doors[id] = {"hinge":hinge,"rest":rest,"open":0.0,"turn":1.62 if across else -1.62}

# The figure on a washroom door (creator, in place of the words): plain, or in a
# dress. p is between the feet, high how tall it is.
static func pictogram(f,p: Vector3,high: float,dress: bool):
	var paint := CREAM.lightened(.45)
	var flat := func(points: Array):
		var c: Array = points.map(func(q): return p+Vector3(q[0],q[1],0)*high)
		f.plate(c[0],c[1],c[2],c[3],Vector3(0,0,1),paint)
	var head := Vector2(0,.90)
	for i in 14:
		var a := i*TAU/14
		var b := (i+1)*TAU/14
		flat.call([[head.x,head.y],[head.x,head.y],[head.x+cos(a)*.098,head.y+sin(a)*.098],[head.x+cos(b)*.098,head.y+sin(b)*.098]])
	for s in [-1,1]:
		if dress:
			flat.call([[0,.30],[s*.30,.30],[s*.10,.78],[0,.78]])
			flat.call([[s*.335,.44],[s*.395,.47],[s*.185,.78],[s*.125,.78]])
			flat.call([[s*.035,0],[s*.115,0],[s*.115,.31],[s*.035,.31]])
		else:
			flat.call([[0,.42],[s*.135,.42],[s*.135,.78],[0,.78]])
			flat.call([[s*.170,.42],[s*.235,.42],[s*.235,.74],[s*.170,.78]])
			flat.call([[s*.130,.70],[s*.200,.70],[s*.200,.78],[s*.130,.78]])
			flat.call([[s*.020,0],[s*.125,0],[s*.125,.43],[s*.020,.43]])

# ---------------------------------------------------------------- rooms

static func cloth_box(f,c: Vector3,size: Vector3,colour: Color):
	along(f,Vector3.RIGHT)
	f.box(c,size,tone(f,colour,.05),Basis.IDENTITY,.12)

static func candle(f,glow,p: Vector3,high:=.16):
	f.stick(p,p+Vector3.UP*.02,.055,.06,tone(f,BRASS),8)
	f.stick(p,p+Vector3.UP*high,.020,.018,tone(f,CREAM.lightened(.2),.03),6)
	glow.stick(p+Vector3.UP*high,p+Vector3.UP*(high+.045),.016,.018,LAMP,5)
	glow.stick(p+Vector3.UP*(high+.045),p+Vector3.UP*(high+.10),.018,.001,LAMP,5)

# A ship's lantern hung on a short chain: returns nothing, lights() adds its lamp.
static func lantern(f,glow,p: Vector3,drop:=.35):
	line(f,p+Vector3.UP*drop,p+Vector3.UP*.22,.012,IRON)
	f.stick(p+Vector3.UP*.15,p+Vector3.UP*.24,.12,.03,tone(f,IRON),6)
	f.stick(p-Vector3.UP*.17,p-Vector3.UP*.13,.115,.115,tone(f,IRON),6)
	glow.stick(p-Vector3.UP*.13,p+Vector3.UP*.15,.085,.085,LAMP,6)
	for i in 6:
		var a := i*TAU/6
		var o := Vector3(cos(a),0,sin(a))*.10
		line(f,p+o-Vector3.UP*.15,p+o+Vector3.UP*.16,.010,IRON)

func rug(f,c: Vector2,w: float,l: float,colour: Color,trim: Color):
	along(f,Vector3.RIGHT)
	f.v_axis = Vector3.FORWARD
	f.box(at(c.x,c.y,LOWER+.012),Vector3(w,.02,l),tone(f,trim,.03))
	f.box(at(c.x,c.y,LOWER+.018),Vector3(w-.18,.02,l-.18),tone(f,colour,.03))
	for i in 5:
		f.box(at(c.x,c.y+(i-2)*(l-.4)/5,LOWER+.022),Vector3(w-.42,.02,.06),tone(f,trim,.03))

func cabin():
	var f = forge(61)
	var glow = forge(62)
	glow.grain = 0.0
	var r := Plan.BUNK
	var c := r.get_center()
	# The bunk: a boxed berth with drawers under it, and a quilt half thrown back.
	beam(f,at(r.end.x,r.position.y,LOWER+.30),at(r.end.x,r.end.y,LOWER+.30),.07,.60,OAK)
	for n in [r.position.y,r.end.y]:
		beam(f,at(r.position.x,n,LOWER+.44),at(r.end.x,n,LOWER+.44),.07,.88,OAK)
	for i in 2:
		var n := lerpf(r.position.y,r.end.y,.27+i*.46)
		along(f,Vector3.FORWARD)
		f.box(at(r.end.x+.035,n,LOWER+.26),Vector3(.03,.34,.84),tone(f,OAK.lightened(.08)))
		f.stick(at(r.end.x+.04,n,LOWER+.28),at(r.end.x+.09,n,LOWER+.28),.03,.03,tone(f,BRASS),8)
	cloth_box(f,at(c.x,c.y,LOWER+.55),Vector3(r.size.x-.08,.16,r.size.y-.08),CREAM)
	cloth_box(f,at(c.x,r.position.y+.36,LOWER+.69),Vector3(r.size.x-.34,.15,.42),CREAM.lightened(.12))
	var patch := [BAND,Color("8c3a2c"),Color("b98a3c"),Color("3f5f46")]
	for i in 4:
		for j in 4:
			cloth_box(f,at(r.position.x+.19+i*.323,r.position.y+1.02+j*.36,LOWER+.655+.012*((i+j)%2)),Vector3(.325,.07,.365),patch[(i+j*3)%4].darkened(.08))
	cloth_box(f,at(c.x,r.position.y+.79,LOWER+.70),Vector3(r.size.x-.06,.09,.16),CREAM.darkened(.05))
	# A desk with a chart and a candle.
	table(f,Plan.DESK,.76)
	var d := Plan.DESK.get_center()
	along(f,Vector3.RIGHT)
	f.box(at(d.x+.05,d.y,LOWER+.785),Vector3(.56,.012,.40),tone(f,Color("d8c69a"),.03),Basis(Vector3.UP,.12))
	f.box(at(d.x-.36,d.y+.06,LOWER+.80),Vector3(.13,.05,.18),tone(f,RED),Basis(Vector3.UP,.5))
	candle(f,glow,at(d.x+.46,d.y+.05,LOWER+.76))
	rug(f,Vector2(-2.9,-15.6),1.8,2.7,Color("6e3226"),GILT)
	closet(f)
	lantern(f,glow,at(-2.9,-16.2,LOWER+2.08))
	put(f,under,null,"Cabin")
	put(glow,under,shine(LAMP,1.6),"CabinLights")
	prop("goods/chest",Plan.CHEST.x,Plan.CHEST.y,LOWER,PI*.5,null,.9)
	prop("village/stool",d.x-.05,d.y+.72,LOWER,.3)

# A closet with no doors on it, and the travelling cloak on its peg. The top of it
# goes with the wall behind, or it would hide the lobby.
var cloak := Node3D.new()

func closet(f):
	var r := Plan.CLOSET
	var c := r.get_center()
	var high = on_wall("cabins")[0]
	var parts := [[f,.05,KNEE],[high,KNEE,1.98]]
	for part in parts:
		var g = part[0]
		for e in [r.position.x+.03,r.end.x-.03]:
			beam(g,at(e,c.y,LOWER+part[1]),at(e,c.y,LOWER+part[2]),.06,r.size.y,OAK)
		boards(g,at(r.position.x,r.end.y-.03,0),at(r.end.x,r.end.y-.03,0),LOWER+part[1],LOWER+part[2],Vector3(0,0,1),[DARK.lightened(.10),DARK.lightened(.06)],.15)
	along(f,Vector3.RIGHT)
	f.box(at(c.x,c.y,LOWER+.07),Vector3(r.size.x,.10,r.size.y),tone(f,OAK))
	along(high,Vector3.RIGHT)
	high.box(at(c.x,c.y,LOWER+2.00),Vector3(r.size.x+.10,.07,r.size.y+.08),tone(high,OAK.lightened(.08)))
	line(high,at(r.position.x+.05,c.y,LOWER+1.80),at(r.end.x-.05,c.y,LOWER+1.80),.018,BRASS)
	# The cloak: shoulders, a fall of folds to the hem, and the hood sunk forward.
	under.add_child(cloak)
	cloak.name = "Cloak"
	var wool := Color("56707f")
	for half_ in 2:
		var g = forge(65+half_)
		if half_==1:
			g.stick(at(c.x,c.y,LOWER+1.80),at(c.x,c.y,LOWER+1.62),.012,.012,tone(g,BRASS),6)
			g.stick(at(c.x,c.y-.02,LOWER+1.60),at(c.x,c.y-.02,LOWER+1.42),.06,.20,tone(g,wool.lightened(.05),.04),12)
			g.stick(at(c.x,c.y-.12,LOWER+1.60),at(c.x,c.y-.15,LOWER+1.38),.05,.12,tone(g,wool.lightened(.09),.04),10)
		for i in 7:
			var x := (i-3)*.085
			var deep := .035*(i%2)
			var top_ := 1.44-.02*absf(i-3)*absf(i-3)*.35
			var low := .30 if half_==0 else KNEE
			var up: float = KNEE if half_==0 else top_
			var spread := func(y: float) -> float: return x*(1.0+.10*(top_-y)/top_)
			g.stick(at(c.x+spread.call(up),c.y-.05-deep,LOWER+up),at(c.x+spread.call(low),c.y-.05-deep,LOWER+low),.075,.085,tone(g,wool.darkened(.10*(i%2)),.05),7)
			if half_==0:
				g.stick(at(c.x+spread.call(low+.05),c.y-.05-deep,LOWER+low+.06),at(c.x+spread.call(low),c.y-.05-deep,LOWER+low),.090,.091,tone(g,GILT,.05),7)
		var m := put(g,cloak,null,"Wool")
		if half_==1:
			part_of("cabins").high.append(m)

func part_of(id: String) -> Dictionary:
	return walls.filter(func(w): return w.id==id)[0]

static func table(f,r: Rect2,high: float,colour:=OAK):
	var c := r.get_center()
	along(f,Vector3.RIGHT if r.size.x>r.size.y else Vector3.FORWARD)
	var across := r.size.x<=r.size.y
	var count := maxi(2,roundi((r.size.x if across else r.size.y)/.24))
	for i in count:
		var t := (i+.5)/count-.5
		var p := at(c.x+(t*r.size.x if across else 0.0),c.y+(0.0 if across else t*r.size.y),LOWER+high)
		f.box(p,Vector3(r.size.x/count-.012 if across else r.size.x,.055,r.size.y if across else r.size.y/count-.012),tone(f,colour.lightened(.08)))
	for e in [r.position.x+.09,r.end.x-.09]:
		for n in [r.position.y+.10,r.end.y-.10]:
			beam(f,at(e,n,LOWER),at(e,n,LOWER+high-.02),.08,.08,colour.darkened(.15))

# One for men and one for women, with the same things in each.
func washrooms():
	for id in Plan.WASHROOMS:
		washroom(id)

func washroom(id: String):
	var f = forge(63+id.length()*7)
	var glow = forge(64)
	glow.grain = 0.0
	var west: float = Plan.west_of(id)
	var r := Plan.washstand(id)
	var c := r.get_center()
	table(f,r,.80)
	# A basin and jug, soap, folded towels, and a round glass on the wall.
	var b := at(c.x,c.y,LOWER+.83)
	f.stick(b,b+Vector3.UP*.12,.13,.22,tone(f,CREAM.lightened(.15),.03),14)
	glow.stick(b+Vector3.UP*.105,b+Vector3.UP*.108,.195,.195,Color("6fb3b8"),14)
	f.stick(b+Vector3(0,0,-.46),b+Vector3(0,.20,-.46),.085,.10,tone(f,LEAVES[id].lightened(.2),.03),10)
	f.stick(b+Vector3(0,.20,-.46),b+Vector3(0,.30,-.46),.06,.075,tone(f,LEAVES[id].lightened(.2),.03),10)
	f.box(b+Vector3(.03,.02,.36),Vector3(.12,.04,.08),tone(f,Color("d6c78f"),.03))
	for i in 3:
		cloth_box(f,b+Vector3(-.02,.03+i*.05,.62),Vector3(.32,.045,.24),[CREAM,PALE[0],LEAVES[id].lightened(.25)][i])
	var frame := on_wall(id)
	var glass := at(west+.075,c.y,LOWER+1.60)
	for i in 14:
		var a0 := i*TAU/14
		var a1 := (i+1)*TAU/14
		var p := glass+Vector3(.02,sin(a0)*.34,cos(a0)*.27)
		var q := glass+Vector3(.02,sin(a1)*.34,cos(a1)*.27)
		beam(frame[0],p,q,.06,.07,GILT)
		frame[1].plate(glass+Vector3(.02,0,0),glass+Vector3(.02,0,0),q,p,Vector3.RIGHT,Color("a9c6cc"))
	# In the corner behind a half partition, the seat of ease.
	var s := Plan.closet_seat(id)
	var at_seat := s.get_center()
	along(f,Vector3.RIGHT)
	f.box(at(at_seat.x,at_seat.y,LOWER+.24),Vector3(s.size.x,.48,s.size.y),tone(f,OAK))
	f.stick(at(at_seat.x,at_seat.y,LOWER+.48),at(at_seat.x,at_seat.y,LOWER+.52),.20,.19,tone(f,DARK),12)
	rug(f,Vector2(west+1.25,c.y),1.0,1.7,PALE[0].darkened(.08),LEAVES[id])
	lantern(f,glow,at(west+1.6,-16.0,LOWER+2.08))
	# A tub, for those with the time.
	var t := at(Plan.tub(id).x,Plan.tub(id).y,LOWER)
	for i in 16:
		var a := i*TAU/16
		var out := Vector3(cos(a),0,sin(a))
		f.u_axis = Vector3.UP
		f.v_axis = Vector3(-out.z,0,out.x)
		f.box(t+out*.50+Vector3.UP*.31,Vector3(.055,.62,.205),tone(f,OAK.lightened(.10)),Basis(Vector3.UP,-a))
	for y in [.14,.48]:
		f.stick(t+Vector3.UP*y,t+Vector3.UP*(y+.05),.545,.545,tone(f,IRON),18)
	f.stick(t+Vector3.UP*.02,t+Vector3.UP*.44,.47,.47,tone(f,DARK),16)
	glow.stick(t+Vector3.UP*.44,t+Vector3.UP*.445,.47,.47,Color("5fa3aa"),18)
	cloth_box(f,t+Vector3(-.50,.64,.10),Vector3(.16,.035,.42),LEAVES[id].lightened(.25))
	put(f,under,null,"Washroom_"+id)
	put(glow,under,vivid(),"WashroomLights_"+id)
	prop("goods/bucket_a",west+2.75,-13.55,LOWER,.8)
	# A mat outside its door, in its own colour.
	var d: Array = Plan.DOORS[id]
	var mat = forge(66)
	along(mat,Vector3.RIGHT)
	mat.v_axis = Vector3.FORWARD
	mat.box(at(d[0].x,d[0].y+.62,LOWER+.012),Vector3(1.34,.02,.72),tone(mat,GILT,.03))
	mat.box(at(d[0].x,d[0].y+.62,LOWER+.018),Vector3(1.22,.02,.60),tone(mat,LEAVES[id],.03))
	put(mat,under,null,"Mat_"+id)

# Things that shine in more than one colour take it from the mesh.
func vivid(strength:=1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(strength,strength,strength)
	return m

func mess():
	var f = forge(65)
	var glow = forge(66)
	glow.grain = 0.0
	for r in Plan.TABLES:
		table(f,r,.76)
		for side_ in [-1,1]:
			var e: float = r.get_center().x+side_*(r.size.x*.5+.30)
			beam(f,at(e,r.position.y+.15,LOWER+.43),at(e,r.end.y-.15,LOWER+.43),.26,.06,OAK.lightened(.05))
			for n in [r.position.y+.4,r.get_center().y,r.end.y-.4]:
				beam(f,at(e,n,LOWER),at(e,n,LOWER+.42),.20,.07,DARK)
		# Supper: trenchers, mugs, a loaf, a cheese and something from the pot.
		for i in 8:
			var n: float = r.position.y+.36+i*.555
			for side_ in [-1,1]:
				var p := at(r.get_center().x+side_*.27,n+f.rng.randf_range(-.06,.06),LOWER+.79)
				if f.rng.randf()<.82:
					f.stick(p,p+Vector3.UP*.022,.10,.125,tone(f,[CREAM,OAK.lightened(.2),Color("7d8d92")][f.rng.randi()%3]),10)
					meal(f,p+Vector3.UP*.025)
				if f.rng.randf()<.8:
					mug(f,p+Vector3(-side_*.10,0,.17))
		for off in [-1.35,.30,1.55]:
			loaf(f,at(r.get_center().x+.02,r.get_center().y+off,LOWER+.80))
		candle(f,glow,at(r.get_center().x,r.position.y+.32,LOWER+.79),.12)
		candle(f,glow,at(r.get_center().x,r.get_center().y-.30,LOWER+.79),.14)
		candle(f,glow,at(r.get_center().x,r.end.y-.32,LOWER+.79),.10)
	var wheel_ := at(Plan.TABLES[1].get_center().x,-4.35,LOWER+.79)
	f.stick(wheel_,wheel_+Vector3.UP*.10,.15,.15,tone(f,Color("d2a13f"),.04),14)
	# The galley: a counter, a stove with its pot, pans and strings on the wall.
	var c := Plan.COUNTER
	along(f,Vector3.RIGHT)
	f.box(at(c.get_center().x-.45,c.get_center().y,LOWER+.44),Vector3(c.size.x-.9,.88,c.size.y-.06),tone(f,OAK))
	f.box(at(c.get_center().x-.45,c.get_center().y,LOWER+.90),Vector3(c.size.x-.82,.06,c.size.y),tone(f,PLANKS[2]))
	f.box(at(c.end.x-.38,c.get_center().y,LOWER+.40),Vector3(.76,.80,c.size.y),tone(f,IRON,.05))
	f.stick(at(c.end.x-.38,c.get_center().y,LOWER+.80),at(c.end.x-.38,c.get_center().y,LOWER+1.08),.20,.24,tone(f,IRON.lightened(.05),.05),12)
	glow.stick(at(c.end.x-.38,c.get_center().y,LOWER+1.055),at(c.end.x-.38,c.get_center().y,LOWER+1.06),.21,.21,Color("a8622c"),12)
	glow.box(at(c.end.x-.38,c.position.y-.005,LOWER+.34),Vector3(.34,.20,.02),Color("ff8a3c"))
	f.stick(at(c.end.x-.12,c.end.y-.1,LOWER+.8),at(c.end.x-.12,c.end.y-.1,LOWER+2.6),.07,.07,tone(f,IRON),8)
	loaf(f,at(c.position.x+.35,c.get_center().y,LOWER+.94))
	loaf(f,at(c.position.x+1.65,c.get_center().y+.1,LOWER+.94))
	mug(f,at(c.position.x+.8,c.get_center().y-.1,LOWER+.93))
	mug(f,at(c.position.x+.98,c.get_center().y+.06,LOWER+.93))
	var pans = on_wall("mess")[0]
	for i in 5:
		var p := at(2.7+i*.52,Plan.MESS-.10,LOWER+1.62-.05*(i%2))
		line(pans,p+Vector3.UP*.34,p,.012,IRON)
		if i%2:
			pans.stick(p+Vector3(0,-.12,.03),p+Vector3(0,-.12,.07),.13,.14,tone(pans,Color("a0613a"),.05),12)
		else:
			for k in 4:
				pans.stick(p+Vector3(0,-.05*k,.04),p+Vector3(.03,-.05*k-.05,.05),.035,.03,tone(pans,Color("c9b48c") if i%4 else Color("8c3a2c"),.1),6)
	beam(pans,at(2.45,Plan.MESS-.08,LOWER+1.98),at(5.1,Plan.MESS-.08,LOWER+1.98),.06,.05,DARK)
	for e in [-4.22,4.22]:
		for n in [-4.9,-2.5]:
			lantern(f,glow,at(e,n,LOWER+2.12))
	for e in [-2.9,2.9]:
		lantern(f,glow,at(e,-10.2,LOWER+2.10))
	# A painted chart of the Reach in the lobby.
	var chart = on_wall("lobby")[0]
	along(chart,Vector3.RIGHT)
	chart.box(at(-3.1,Plan.LOBBY-.10,LOWER+1.55),Vector3(1.30,.84,.04),tone(chart,DARK))
	chart.box(at(-3.1,Plan.LOBBY-.125,LOWER+1.55),Vector3(1.18,.72,.03),tone(chart,Color("c9b27f"),.03))
	for blot in [[-.28,.08,.24,.17],[.02,-.10,.17,.12],[.30,.12,.14,.20],[.24,-.20,.10,.07],[-.10,.24,.09,.05]]:
		chart.box(at(-3.1+blot[0],Plan.LOBBY-.143,LOWER+1.55+blot[1]),Vector3(blot[2],blot[3],.012),tone(chart,Color("6f7a4c"),.05),Basis(Vector3.BACK,blot[0]))
	put(f,under,null,"Mess")
	put(glow,under,vivid(1.35),"MessLights")
	for i in Plan.STOOD.size():
		var s: Vector3 = Plan.STOOD[i]
		prop(["goods/wine_barrel","goods/barrel_a","goods/basket_lidded"][i],s.x,s.y,LOWER,.4+i)

static func meal(f,p: Vector3):
	match f.rng.randi()%3:
		0:
			for i in 3:
				f.box(p+Vector3(f.rng.randf_range(-.05,.05),.02,f.rng.randf_range(-.05,.05)),Vector3(.05,.04,.045),tone(f,[Color("c98a3c"),Color("7d9a4a"),Color("a4552f")][i]),Basis(Vector3.UP,i))
		1:
			f.stick(p+Vector3(-.07,.02,0),p+Vector3(.06,.02,.01),.028,.012,tone(f,Color("9fb0b4")),6)
		2:
			f.stick(p,p+Vector3.UP*.03,.07,.05,tone(f,Color("8a5a34")),8)

static func mug(f,p: Vector3):
	f.stick(p,p+Vector3.UP*.12,.050,.046,tone(f,OAK.lightened(.12)),8)
	f.stick(p+Vector3.UP*.12,p+Vector3.UP*.135,.046,.030,tone(f,CREAM.lightened(.2),.03),8)

static func loaf(f,p: Vector3):
	f.stick(p+Vector3(-.17,.03,0),p+Vector3(-.10,.05,0),.03,.075,tone(f,Color("b07a3c")),8)
	f.stick(p+Vector3(-.10,.05,0),p+Vector3(.10,.05,0),.075,.075,tone(f,Color("b98444")),8)
	f.stick(p+Vector3(.10,.05,0),p+Vector3(.17,.03,0),.075,.03,tone(f,Color("b07a3c")),8)

func barber():
	var f = forge(67)
	var glow = forge(68)
	glow.grain = 0.0
	# The chair: iron foot, red leather, a rest for the head.
	var c := at(Plan.CHAIR.x,Plan.CHAIR.y,LOWER)
	f.stick(c,c+Vector3.UP*.06,.30,.28,tone(f,IRON),12)
	f.stick(c+Vector3.UP*.06,c+Vector3.UP*.40,.07,.06,tone(f,BRASS),8)
	cloth_box(f,c+Vector3(0,.47,0),Vector3(.58,.14,.56),RED.lightened(.05))
	f.box(c+Vector3(.26,.86,0),Vector3(.12,.72,.52),tone(f,RED),Basis(Vector3.BACK,-.16))
	f.box(c+Vector3(.34,1.30,0),Vector3(.10,.18,.28),tone(f,RED.lightened(.1)),Basis(Vector3.BACK,-.16))
	for s in [-1,1]:
		beam(f,c+Vector3(-.22,.72,s*.31),c+Vector3(.24,.72,s*.31),.07,.06,OAK)
		beam(f,c+Vector3(-.20,.44,s*.31),c+Vector3(-.20,.72,s*.31),.05,.05,BRASS)
	# A long glass on the wall with a shelf of bottles beneath it.
	var long := on_wall("shop")
	var g := at(Plan.SHOP.x+.09,4.55,LOWER+1.60)
	long[1].box(g,Vector3(.02,.92,1.05),Color("a5c2c8"))
	for z in [-.55,.55]:
		beam(long[0],g+Vector3(.02,-.50,z),g+Vector3(.02,.50,z),.07,.07,GILT)
	for y in [-.49,.49]:
		beam(long[0],g+Vector3(.02,y,-.58),g+Vector3(.02,y,.58),.07,.07,GILT)
	beam(long[0],g+Vector3(.10,-.60,-.62),g+Vector3(.10,-.60,.62),.24,.05,OAK)
	var tints := [Color("3f7f86"),Color("a8562f"),Color("c9a24a"),Color("5c6f3a"),Color("7a4a7c"),Color("b9c7c0")]
	for i in 6:
		bottle(long[0],g+Vector3(.10,-.575,-.48+i*.19),tints[i],.12+.03*(i%3))
	# Shelves along the wall with towels, combs, shears and wigs on blocks.
	var r := Plan.SHELVES
	table(f,r,.82)
	for i in 4:
		cloth_box(f,at(r.position.x+.28,r.get_center().y,LOWER+.88+i*.05),Vector3(.36,.045,.28),[CREAM,Color("a9523c"),CREAM,BAND][i])
	for i in 3:
		var p := at(r.position.x+.85+i*.42,r.get_center().y,LOWER+.85)
		f.stick(p,p+Vector3.UP*.14,.07,.045,tone(f,OAK),8)
		f.stick(p+Vector3.UP*.14,p+Vector3.UP*.28,.085,.10,tone(f,PLANKS[2]),10)
		f.stick(p+Vector3.UP*.26,p+Vector3.UP*.40,.125,.05,tone(f,[Color("8a4a22"),Color("d9cfb0"),Color("2b221d")][i]),10)
		f.stick(p+Vector3(0,.12,-.05),p+Vector3(0,.30,-.05),.10,.12,tone(f,[Color("8a4a22"),Color("d9cfb0"),Color("2b221d")][i]),10)
	rug(f,Vector2(Plan.CHAIR.x-.1,Plan.CHAIR.y),2.4,2.3,Color("2f5a5b"),GILT)
	# The pole by the door, striped.
	for i in 9:
		var p := at(Plan.SHOP.x-.16,7.42,LOWER+1.20+i*.10)
		long[0].stick(p,p+Vector3.UP*.10,.055,.055,tone(long[0],[CREAM.lightened(.1),Color("a5392c"),BAND][i%3],.03),10)
	long[0].stick(at(Plan.SHOP.x-.16,7.42,LOWER+2.10),at(Plan.SHOP.x-.16,7.42,LOWER+2.20),.075,.03,tone(long[0],BRASS),10)
	lantern(f,glow,at(3.9,5.0,LOWER+2.10))
	lantern(f,glow,at(-1.3,6.6,LOWER+2.10))
	put(f,under,null,"Barber")
	put(glow,under,vivid(1.2),"BarberLights")
	prop("goods/bucket_b",5.7,3.7,LOWER,.2)

static func bottle(f,p: Vector3,colour: Color,high: float):
	f.stick(p,p+Vector3.UP*high,.040,.036,tone(f,colour,.05),8)
	f.stick(p+Vector3.UP*high,p+Vector3.UP*(high+.05),.036,.012,tone(f,colour,.05),8)
	f.stick(p+Vector3.UP*(high+.05),p+Vector3.UP*(high+.09),.014,.016,tone(f,OAK),6)

# Where a lamp hangs in the hold.
const LANTERNS := [Vector2(-1.5,-6.6),Vector2(1.6,-.6),Vector2(-1.9,4.4),Vector2(2.2,8.6),Vector2(-.6,15.0)]

# The hold: one long open floor under everything, with the food along her sides
# and room to run in the middle (creator).
func stores():
	var f = forge(69)
	var glow = forge(70)
	glow.grain = 0.0
	# Sacks of meal in heaps, some of them gnawed open.
	for s in [Vector3(-5.2,-3.6,0),Vector3(-4.9,-4.1,.9),Vector3(-5.15,-3.8,2.2),Vector3(5.2,.2,.4),Vector3(5.0,.8,1.9),Vector3(5.15,.5,1.1),
			Vector3(-5.2,2.9,.3),Vector3(-5.0,3.5,1.2),Vector3(4.5,12.9,.4),Vector3(4.4,13.5,2.0),Vector3(-1.9,17.6,.2),Vector3(-1.2,17.9,1.0)]:
		var y := .34 if s.z in [2.2,1.1] else 0.0
		sack(f,at(s.x,s.y,BILGE+y),s.z)
	for spot in [Vector2(-4.0,-3.4),Vector2(4.0,.9),Vector2(-1.4,9.4)]:
		var spill := at(spot.x,spot.y,BILGE)
		for i in 46:
			var a: float = f.rng.randf()*TAU
			var far: float = pow(f.rng.randf(),.6)*.6
			f.box(spill+Vector3(cos(a)*far,.012,sin(a)*far*.8),Vector3(.035,.02,.03),tone(f,Color("d0b06a"),.2),Basis(Vector3.UP,a))
	# What holds the floor above up: a double row of posts, a beam from each to
	# her far side with a ham hung from it out of reach, or so the cook believed.
	for p in Plan.POSTS:
		beam(f,at(p.x,p.y,BILGE),at(p.x,p.y,BILGE+HEAD),.22,.22,DARK.lightened(.06))
		beam(f,at(p.x-.20,p.y,BILGE+.10),at(p.x+.20,p.y,BILGE+.10),.34,.16,DARK)
		if p.x<0:
			beam(f,at(-inner(p.y,BILGE),p.y,BILGE+HEAD),at(p.x+.35,p.y,BILGE+HEAD),.22,.24,DARK)
			beam(f,at(p.x-.05,p.y,BILGE+HEAD-.85),at(p.x-.75,p.y,BILGE+HEAD-.08),.14,.14,DARK)
			for i in 2:
				var h := at(p.x-1.15-i*.7,p.y,BILGE+1.82)
				line(f,h+Vector3.UP*.55,h,.012,ROPE)
				f.stick(h-Vector3.UP*.16,h,.10,.05,tone(f,Color("9c5238")),8)
				f.stick(h-Vector3.UP*.30,h-Vector3.UP*.16,.05,.10,tone(f,Color("a55b3e")),8)
	for l in LANTERNS:
		lantern(f,glow,at(l.x,l.y,BILGE+2.10))
	put(f,hold,null,"Stores")
	put(glow,hold,vivid(1.2),"StoresLights")
	var kinds := ["goods/barrel_a","goods/crate_a","goods/barrel_b","goods/wine_barrel","goods/crate_a"]
	for i in Plan.CARGO.size():
		var c: Vector3 = Plan.CARGO[i]
		var kind: String = kinds[i%kinds.size()]
		prop(kind,c.x,c.y,BILGE,i*.9,hold)
		if kind=="goods/crate_a":
			prop(kind,c.x+.03,c.y,BILGE+.366,i*.9+.2,hold)

	# Aft of the bulkhead, where nobody goes: spare casks and rolled canvas.
	for i in 7:
		var n := -11.4-i*1.15
		var e := (i%3-1)*(2.6-.18*i)
		prop(["goods/wine_barrel","goods/crate_b","goods/barrel_b"][i%3],e,n,BILGE,i*1.7,hold)

# Where the crew sleep, forward of the barber, over the hold.
func berths():
	var f = forge(73)
	var glow = forge(74)
	glow.grain = 0.0
	for i in Plan.HAMMOCKS.size():
		var r: Rect2 = Plan.HAMMOCKS[i]
		var c := r.get_center()
		for n in [r.position.y,r.end.y]:
			beam(f,at(c.x,n,LOWER),at(c.x,n,LOWER+1.72),.13,.13,DARK)
		# Canvas slung between them, sagging, with a blanket bundled at one end.
		var dye: Color = [CREAM.darkened(.12),BAND.lightened(.22)][i]
		for k in 13:
			var u := (k+1)/13.0
			var here := lerpf(r.position.y+.12,r.end.y-.12,u-1.0/13)
			var next := lerpf(r.position.y+.12,r.end.y-.12,u)
			var sag := .52*sin((u-1.0/13)*PI)
			var sag_ := .52*sin(u*PI)
			var wide := .07+.33*sin((u-1.0/13)*PI)
			var wide_ := .07+.33*sin(u*PI)
			for s in [-1,1]:
				f.plate(at(c.x,here,LOWER+1.36-sag),at(c.x+s*wide,here,LOWER+1.50-sag*.82),at(c.x+s*wide_,next,LOWER+1.50-sag_*.82),at(c.x,next,LOWER+1.36-sag_),Vector3(-s*.5,.9,0).normalized(),tone(f,dye,.05))
				f.plate(at(c.x,here,LOWER+1.35-sag),at(c.x+s*wide,here,LOWER+1.49-sag*.82),at(c.x+s*wide_,next,LOWER+1.49-sag_*.82),at(c.x,next,LOWER+1.35-sag_),Vector3(s*.5,-.9,0).normalized(),tone(f,dye.darkened(.15),.05))
		cloth_box(f,at(c.x,r.position.y+.72,LOWER+1.13),Vector3(.42,.13,.34),CREAM.lightened(.1))
		cloth_box(f,at(c.x,c.y+.30,LOWER+1.02),Vector3(.56,.13,.90),[RED,Color("b98a3c")][i])
	lantern(f,glow,at(-1.4,13.6,LOWER+2.10))
	put(f,under,null,"Berths")
	put(glow,under,vivid(1.2),"BerthLights")
	for i in Plan.TRUNKS.size():
		var c: Vector3 = Plan.TRUNKS[i]
		prop(["goods/chest","goods/crate_b"][i],c.x,c.y,LOWER,[.3,1.1][i],null,.9)

static func sack(f,p: Vector3,turn: float):
	var b := Basis(Vector3.UP,turn)
	var cloth := Color("a8916a")
	f.stick(p+b*Vector3(-.26,.14,0),p+b*Vector3(-.10,.18,0),.10,.20,tone(f,cloth,.05),9)
	f.stick(p+b*Vector3(-.10,.18,0),p+b*Vector3(.16,.18,0),.20,.19,tone(f,cloth,.05),9)
	f.stick(p+b*Vector3(.16,.18,0),p+b*Vector3(.28,.16,0),.19,.05,tone(f,cloth,.05),9)
	f.stick(p+b*Vector3(.28,.16,0),p+b*Vector3(.36,.18,0),.05,.09,tone(f,cloth,.05),8)

# ---------------------------------------------------------------- lamps

# The lamps that light a room hang higher than its lanterns, so that nobody
# standing under one has a white face.
func lights():
	for l in [[-2.9,-16.2,2.5,8.0],[.6,-16.0,2.4,7.4],[3.9,-16.0,2.4,7.4],[-2.9,-10.2,1.9,6.8],[2.9,-10.2,1.9,6.8],
			[-4.0,-3.6,2.5,8.2],[4.0,-3.6,2.5,8.2],[0,1.0,2.0,7.6],[3.9,5.6,2.5,7.6],[-1.3,6.6,2.0,7.6],[-1.4,13.6,2.3,8.6]]:
		lamp(at(l[0],l[1],LOWER+3.2),l[2]*1.15,l[3]+.6,Plan.BELOW)
	for l in LANTERNS:
		lamp(at(l.x,l.y,BILGE+3.5),3.3,11.0,Plan.HOLD)
	# Two lanterns over her stern and one on the main mast, for the dark.
	var f = forge(71)
	var glow = forge(72)
	glow.grain = 0.0
	for e in [-4.1,4.1]:
		beam(f,at(e,Plan.STERN,HIGH+1.0),at(e,Plan.STERN-.1,HIGH+1.75),.07,.07,IRON)
		lantern(f,glow,at(e,Plan.STERN-.1,HIGH+1.95),.24)
		lamp(at(e,Plan.STERN+.5,HIGH+1.9),2.2,9.0,Plan.ABOVE)
	for m in Plan.MASTS:
		lantern(f,glow,at(.0,m.y-.48,DECK+2.05),.24)
		line(f,at(0,m.y-.2,DECK+2.30),at(0,m.y-.48,DECK+2.29),.02,IRON)
		lamp(at(0,m.y-.8,DECK+2.0),2.4,11.0,Plan.ABOVE)
	put(f,above,null,"Lanterns")
	put(glow,above,shine(LAMP,1.4),"LanternGlass")

func lamp(p: Vector3,strength: float,reach: float,floor_: int):
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = LAMP
	l.light_energy = strength
	l.omni_range = reach
	l.omni_attenuation = 1.0
	l.light_specular = .15
	l.shadow_enabled = false
	add_child(l)
	lamps.append([l,strength,floor_])

# ---------------------------------------------------------------- shut in

# A plain hull with its deck on, for the sun to be kept out by: whatever stands
# between the light and a porthole is left out of it (roofing.gdshader).
func shut_in():
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(a: Vector3,b: Vector3,c: Vector3,d: Vector3):
		for p in [a,b,c,a,c,d]:
			mesh.add_vertex(p)
	var rim := func(n: float,y: float) -> float: return side(n,y)+.06
	var top_ := DECK+.05
	for i in 40:
		var a := lerpf(Plan.STERN-.1,Plan.BOW+.6,i/40.0)
		var b := lerpf(Plan.STERN-.1,Plan.BOW+.6,(i+1)/40.0)
		quad.call(at(-rim.call(a,top_),a,top_),at(-rim.call(b,top_),b,top_),at(rim.call(b,top_),b,top_),at(rim.call(a,top_),a,top_))
		for which in [-1,1]:
			for h in [[-.5,LOWER],[LOWER,top_]]:
				quad.call(at(which*rim.call(a,h[0]),a,h[0]),at(which*rim.call(b,h[0]),b,h[0]),at(which*rim.call(b,h[1]),b,h[1]),at(which*rim.call(a,h[1]),a,h[1]))
	var aft := Plan.STERN-.1
	quad.call(at(-rim.call(aft,LOWER),aft,-.5),at(rim.call(aft,LOWER),aft,-.5),at(rim.call(aft,LOWER),aft,top_),at(-rim.call(aft,LOWER),aft,top_))
	var places := PackedVector4Array()
	var sizes := PackedVector4Array()
	for which in [-1,1]:
		# One for the barber as well, who has a wall of glass where the others are.
		for n in PORTHOLES+([6.0] if which==1 else []):
			places.append(Vector4(which*(side(n,LOWER+1.5)+.06),LOWER+1.52,-n,1))
			# Drawn a little larger than life, or they would hardly tell.
			sizes.append(Vector4(.32,.32,.32,1))
	for i in 5:
		places.append(Vector4((i-2)*1.72,LOWER+1.72,-aft,0))
		sizes.append(Vector4(.50,.48,.48,0))
	openings = [places,sizes]
	roofing = MeshInstance3D.new()
	roofing.name = "Roofing"
	roofing.mesh = mesh.commit()
	roofing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	roofing.material_override = WalkIn.made("res://world/pieces/roofing.gdshader",{"window_at":places,"window_size":sizes,"bar":.0,"thick":Vector3(0,0,-1000)})
	add_child(roofing)
	shafts = MeshInstance3D.new()
	shafts.name = "Shafts"
	shafts.mesh = WalkIn.shaft_mesh(openings,LOWER)
	shafts.position.y = LOWER
	shafts.material_override = WalkIn.made("res://world/pieces/shafts.gdshader",{"inside":Vector2(Plan.BEAM,-Plan.STERN),"gain":.26,"amount":1.0})
	shafts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shafts.custom_aabb = AABB(Vector3(-8,0,-24),Vector3(16,4,48))
	add_child(shafts)
	curtain = MeshInstance3D.new()
	curtain.name = "Curtain"
	curtain.mesh = QuadMesh.new()
	curtain.mesh.size = Vector2(2,2)
	curtain.custom_aabb = AABB(Vector3.ONE*-200,Vector3.ONE*400)
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	curtain.material_override = WalkIn.made("res://world/pieces/house_curtain.gdshader",{"hull":Vector4(Plan.STERN,Plan.BOW+.6,Plan.BEAM,6.0),"inside":Vector2(.15,.10),"door_count":0,"ajar":0.0})
	curtain.material_override.render_priority = 127
	add_child(curtain)
	place(plan)

# How far the water is hidden from someone on this floor, whose feet are this
# high. It opens over the last steps of the stair, as they climb out into it.
static func shut(storey: int,height: float) -> float:
	return smoothstep(DECK-.12,DECK-Plan.RISE*.5,height) if storey==Plan.ABOVE else 1.0

# From a dim room to a deck in the sun in one step would be a flash (walk_in.gd
# dip). From the middle floor to the hold it is only one dim room to another, but
# goes the same way.
static func dip(height: float) -> float:
	return WalkIn.dip(clampf((height-(LOWER if height>LOWER else BILGE))/Plan.RISE,0.0,1.0))

func shade(storey: int,height: float,at_: Vector2):
	closed = shut(storey,height)
	curtain.visible = closed>0
	foam.visible = closed<1
	roofing.visible = storey!=Plan.ABOVE
	shafts.visible = storey==Plan.BELOW
	var veil: ShaderMaterial = curtain.material_override
	veil.set_shader_parameter("amount",closed)
	veil.set_shader_parameter("whole",dip(height))
	veil.set_shader_parameter("stands",Vector3(at_.x,height+.9,-at_.y))
	veil.set_shader_parameter("feet",height)
	veil.set_shader_parameter("base",[BILGE,LOWER,DECK][storey])
	roofing.material_override.set_shader_parameter("windows",openings[0].size() if storey==Plan.BELOW else 0)
	for look in [roofing.material_override,shafts.material_override]:
		look.set_shader_parameter("sway",Vector2(lean,0))

# The portholes show the sky there is, and none at night.
func glaze(sky: Color,dark: float):
	panes.emission = sky.lerp(Color("bfe3ea"),.35*(1.0-dark))
	panes.albedo_color = panes.emission.darkened(.45)
	panes.emission_energy_multiplier = lerpf(.62,.22,dark)

# ---------------------------------------------------------------- each frame

func hang_cloak(there: bool):
	cloak.visible = there

func set_way(amount: float):
	way = amount
	sailing.visible = amount>0
	berthed.visible = amount<=0
	if wash:
		wash.set_shader_parameter("way",amount)

func open_door(id: String,open: bool,at_once:=false):
	if barred.has(id):
		barred[id].visible = not open
	if not doors.has(id):
		return
	doors[id].open = 1.0 if open else 0.0
	if at_once:
		var d: Dictionary = doors[id]
		d.hinge.rotation.y = d.rest+d.turn*d.open

# p is where the traveller stands (world), height their feet, storey which of
# Plan's three floors they are on.
func show_from(p: Vector2,height: float,storey: int,dark: float,dt: float):
	var q := plan.local(p)
	above.visible = storey==Plan.ABOVE
	skirt.visible = storey!=Plan.HOLD
	upward.visible = storey!=Plan.HOLD
	under.visible = storey==Plan.BELOW
	downward.visible = storey!=Plan.ABOVE
	# Seen down the hatch by whoever is near it.
	hold.visible = storey==Plan.HOLD or storey==Plan.BELOW and q.y>Plan.MESS
	shade(storey,height,q)
	var down := storey!=Plan.ABOVE
	var feet := Vector3(p.x,height,-p.y)
	for look in soft:
		look.set_shader_parameter("feet",feet)
	for w in walls:
		# A wall is in the way when it stands south or east of the traveller.
		var hides := false
		if w.runs=="n":
			hides = w.at<q.y+.12
		else:
			hides = q.x<w.at+.05 and q.y>w.span[0]-3.0 and q.y<w.span[1]+.5 or q.y>=w.span[1] and q.y<w.span[1]+2.2
		var goal := 1.0 if hides else 0.0
		w.cut = goal if dt<=0 else move_toward(w.cut,goal,dt*4.5)
		w.look.set_shader_parameter("cut",w.cut)
		for m in w.high:
			m.visible = w.cut<1.0
	for id in doors:
		var d: Dictionary = doors[id]
		d.hinge.rotation.y = lerp_angle(d.hinge.rotation.y,d.rest+d.turn*d.open,minf(1.0,dt*4.0))
	for l in lamps:
		l[0].visible = l[2]==storey and (down or dark>.03)
		if l[0].visible:
			l[0].light_energy = l[1]*(1.3 if down else dark)*(1.0+.04*sin(Time.get_ticks_msec()*.004+l[0].position.z*3.0))
	var t := Time.get_ticks_msec()*.001
	bell.rotation.z = .10*sin(t*1.1)*way
	wheel.rotation.z = (.35*sin(t*.31)+.16*sin(t*.83))*way
