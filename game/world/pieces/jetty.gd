@tool
extends RefCounted

# A timber pier (0.45): boards laid across beams, on round piles that stand in
# the water, some tall enough to tie a boat to. One coloured mesh and one
# draw. deck.gd places it and says where its boards can be walked.
#
# Boards run along x, the pier along z. Its landward end is +z, where a
# gangway can slope down to the beach.

const Forge = preload("res://world/pieces/forge.gd")

const TOP := .30             # the boards' upper side, above the prop's origin
const BOARD := .30           # one board and its gap
const PILES := 3.5           # metres between pairs of piles
const HIGH_WATER := .14      # the tide's mark on the piles, above the beach
const LOW_WATER := -.45

const BOARDS := [Color("a3917a"),Color("94806a"),Color("ae9d85"),Color("8b7b68"),Color("9d8870")]
const FRESH := Color("b7a07f")
const BEAM := Color("6b5842")
const PILE := Color("9b8970")
const WET := Color("464434")
const WEED := Color("4a5530")
const ROPE := Color("b59d6c")

static var _look: ShaderMaterial
static func look() -> ShaderMaterial:
	if not _look:
		_look = ShaderMaterial.new()
		_look.shader = preload("res://art/timber.gdshader")
		_look.set_shader_parameter("grain",preload("res://world/grain.tres"))
	return _look

# tall: which sides have posts standing above the deck, roped: which have a
# rope slung between them. -1 is the left side (-x), 1 the right, 0 neither
# and 2 both. above: how high the boards stand over the beach and mean water.
static func build(w: float,l: float,above: float,gangway: float,tall: int,roped: int,ladder: bool) -> ArrayMesh:
	var f := Forge.new(int(w*100+l*10))
	f.grain = 1.0
	var flat := l*.5-gangway
	var foot := TOP-above
	boards(f,w,l,flat,above)
	beams(f,w,l,flat,above)
	var rows := maxi(2,roundi((flat+l*.5-.7)/PILES)+1)
	var along := []
	for i in rows:
		along.append(lerpf(-l*.5+.35,flat-.35,float(i)/(rows-1)))
	for side in [-1,1]:
		var stands: bool = tall==2 or tall==side
		var slung: bool = stands and (roped==2 or roped==side)
		var last := Vector3.INF
		for i in rows:
			var high: bool = stands and (i%2==0 or i==rows-1)
			var head := pile(f,Vector3(side*(w*.5+.16),0,along[i]),1.28+f.rng.randf()*.14 if high else .12+f.rng.randf()*.10,foot,high)
			if not high:
				continue
			if slung and last.is_finite():
				rope(f,last,head,.34)
			last = head
		if ladder and side==-1:
			steps(f,Vector3(-w*.5-.06,0,lerpf(along[0],along[1],.5)),foot)
		# Every other bay is braced, one leg high and the other at the water.
		if above>.9:
			for i in range(0,rows-1,2):
				brace(f,Vector3(side*(w*.5+.16),0,along[i]),Vector3(side*(w*.5+.16),0,along[i+1]),foot)
	for z in along:
		grained(f,Vector3.RIGHT)
		f.box(Vector3(0,-.09,z),Vector3(w+.62,.20,.20),tone(f,BEAM))
	return f.finish(look())

# Wood grain runs along the piece: which way that is, and a lot number in the
# colour's alpha so that no two boards show the same streaks.
static func grained(f,along: Vector3):
	f.u_axis = along
	f.v_axis = Vector3.FORWARD if absf(along.x)>.5 else Vector3.RIGHT

static func tone(f,colour: Color,most:=.14) -> Color:
	var c: Color = colour.darkened(f.rng.randf()*most)
	c.a = f.rng.randf()
	return c

static func boards(f,w: float,l: float,flat: float,drop: float):
	grained(f,Vector3.RIGHT)
	var z := -l*.5+BOARD*.5
	var slope := atan2(drop,l*.5-flat) if flat<l*.5 else 0.0
	while z<l*.5:
		var down := maxf(z-flat,0.0)
		var y := TOP-.035-(down*drop/(l*.5-flat) if down>0 else 0.0)
		var left: float = w*.5+f.rng.randf_range(-.03,.13)
		var right: float = w*.5+f.rng.randf_range(-.03,.13)
		var wood: Color = FRESH if f.rng.randf()<.035 else BOARDS[f.rng.randi()%BOARDS.size()]
		var turn := Basis(Vector3.RIGHT,slope if down>0 else 0.0)*Basis(Vector3.UP,f.rng.randf_range(-.008,.008))
		f.box(Vector3((right-left)*.5,y+f.rng.randf_range(-.008,.006),z),Vector3(left+right,.07,BOARD-f.rng.randf_range(.030,.050)),tone(f,wood,.10),turn,.05)
		# Battens to climb by.
		if down>.2 and int(down/BOARD)%3==1:
			f.box(Vector3(0,y+.05,z),Vector3(w*.72,.035,.07),tone(f,BEAM.lightened(.12)),turn)
		z += BOARD

static func beams(f,w: float,l: float,flat: float,drop: float):
	f.u_axis = Vector3.BACK
	f.v_axis = Vector3.UP
	for x in [-w*.5+.24,0.0,w*.5-.24]:
		var a := -l*.5+.04
		# In lengths, as timber comes.
		while a<flat-.1:
			var b := minf(a+5.6,flat)
			f.box(Vector3(x,.115,(a+b)*.5),Vector3(.15,.23,b-a-.02),tone(f,BEAM))
			a = b
		if flat<l*.5:
			var run := l*.5-flat
			f.box(Vector3(x,.115-drop*.5,flat+run*.5),Vector3(.15,.2,Vector2(run,drop).length()),tone(f,BEAM),Basis(Vector3.RIGHT,atan2(drop,run)))

# A round pile: dark and weedy as far as the tide reaches, dry above. Returns
# where a rope would be tied.
static func pile(f,at: Vector3,top: float,foot: float,high: bool) -> Vector3:
	f.u_axis = Vector3.UP
	f.v_axis = Vector3(.7,0,.7)
	var r: float = .155+f.rng.randf()*.03
	var lean := Vector3(f.rng.randf_range(-.03,.03),0,f.rng.randf_range(-.03,.03))
	var low := at+Vector3(0,foot+LOW_WATER,0)
	var high_water := at+Vector3(0,foot+HIGH_WATER+f.rng.randf()*.05,0)
	f.stick(low-lean+Vector3(0,-1.4,0),low,r*1.16,r*1.12,tone(f,WET),8)
	f.stick(low,at+Vector3(0,foot-.10,0),r*1.22,r*1.16,tone(f,WEED),8)
	f.stick(at+Vector3(0,foot-.10,0),high_water,r*1.10,r*1.06,tone(f,WET),8)
	f.stick(high_water,at+lean+Vector3(0,top,0),r*1.05,r*.92,tone(f,PILE),8)
	if high:
		for y in [.70,.755,.81]:
			f.stick(at+lean*.6+Vector3(0,y,0),at+lean*.6+Vector3(0,y+.05,0),r*1.17,r*1.17,tone(f,ROPE),8)
	return at+lean*.6+Vector3(0,.76,0)

static func rope(f,a: Vector3,b: Vector3,sag: float):
	var last := a
	for i in range(1,9):
		var t := i/8.0
		var next := a.lerp(b,t)+Vector3.DOWN*sag*4.0*t*(1.0-t)
		f.stick(last,next,.028,.028,ROPE.darkened(f.rng.randf()*.12),5)
		last = next

static func brace(f,a: Vector3,b: Vector3,foot: float):
	f.u_axis = (b-a).normalized()
	f.v_axis = Vector3.UP
	f.stick(a+Vector3(0,-.12,0),b+Vector3(0,foot+.02,0),.065,.065,tone(f,BEAM),6)
	f.stick(b+Vector3(0,-.12,0),a+Vector3(0,foot+.02,0),.065,.065,tone(f,BEAM),6)

static func steps(f,at: Vector3,foot: float):
	var bottom := foot+LOW_WATER-.5
	for z in [-.24,.24]:
		f.stick(at+Vector3(-.05,bottom,z),at+Vector3(0,.62,z),.04,.04,tone(f,PILE),6)
	var y := bottom+.2
	while y<.4:
		f.stick(at+Vector3(-.04,y,-.24),at+Vector3(-.04,y,.24),.03,.03,tone(f,BEAM),5)
		y += .29
