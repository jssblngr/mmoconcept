@tool
extends RefCounted

# A log trestle (0.48): how the lumber towns cross a river too wide for a
# single span. Bents of round trunks stand in the water every few metres, the
# outer ones raked against the current and braced crosswise, and carry squared
# stringers, a deck of split planks and a heavy rail. One coloured mesh and
# one draw. deck.gd places it. The bridge runs along z.

const Forge = preload("res://world/pieces/forge.gd")
const Jetty = preload("res://world/pieces/jetty.gd")
const BENT := 6.0            # metres between bents
const DEEP := -3.4           # where the trunks go out of sight
const LOG := Color("9a8061")
const DARK := Color("6f5a43")
const RAIL := Color("a48a69")
const IRON := Color("3b3937")

static func build(w: float,l: float) -> ArrayMesh:
	var f := Forge.new(int(w*91+l*17))
	f.grain = 1.0
	Jetty.boards(f,w,l,l*.5,Jetty.TOP)
	# Stringers under the boards, and a kerb log along each side.
	for x in ([-w*.36,0.0,w*.36] if w>3 else [-w*.32,w*.32]):
		grain(f,Vector3.BACK)
		f.box(Vector3(x,Jetty.TOP-.29,0),Vector3(.3,.34,l-.02),Jetty.tone(f,DARK),Basis.IDENTITY)
	for s in [-1,1]:
		var from := -l*.5+.04
		while from<l*.5-.1:
			var to := minf(l*.5-.04,from+f.rng.randf_range(5.0,7.5))
			if l*.5-to<1.5: to = l*.5-.04
			log_(f,Vector3(s*(w*.5-.06),Jetty.TOP+.1,from),Vector3(s*(w*.5-.06),Jetty.TOP+.1,to),.14,.13,LOG)
			from = to
	bents(f,w,l)
	rails(f,w,l)
	return f.finish(Jetty.look())

static func grain(f,along: Vector3):
	f.u_axis = along
	f.v_axis = Vector3.UP if absf(along.y)<.7 else Vector3(.7,0,.7)

static func log_(f,a: Vector3,b: Vector3,ra: float,rb: float,colour: Color,sides:=8):
	grain(f,(b-a).normalized())
	f.stick(a,b,ra,rb,Jetty.tone(f,colour),sides)

static func bents(f,w: float,l: float):
	var rows := maxi(1,roundi(l/BENT))
	for i in rows:
		var z := -l*.5+(i+.5)*l/rows
		var out := w*.5+.34
		# The cap, notched over the heads of the trunks and proud of the deck.
		log_(f,Vector3(-out-.3,Jetty.TOP-.62,z),Vector3(out+.3,Jetty.TOP-.62,z),.21,.2,LOG)
		var feet := []
		for s in [-1,1]:
			# The head of each outer trunk stands up past the deck.
			var head := Vector3(s*(out-.06),Jetty.TOP+.34+f.rng.randf()*.1,z)
			var foot := Vector3(s*(out+.62),DEEP,z+.12*s)
			feet.append(foot)
			log_(f,foot,head,.25,.2,LOG,9)
			# The river's mark on it.
			var at := foot.lerp(head,(-.85-DEEP)/(head.y-DEEP))
			log_(f,foot,at,.275,.245,Jetty.WET,9)
			log_(f,at,foot.lerp(head,(-.62-DEEP)/(head.y-DEEP)),.25,.236,Jetty.WEED,9)
			f.box(head+Vector3(0,.0,0),Vector3(.44,.07,.44),IRON,Basis.IDENTITY)
		if w>3:
			log_(f,Vector3(0,DEEP,z),Vector3(0,Jetty.TOP-.5,z),.23,.2,LOG)
		# Braced both ways across the bent, on either face.
		for s in [-1,1]:
			log_(f,Vector3(-s*(out+.32),-1.7,z+s*.2),Vector3(s*(out+.02),Jetty.TOP-.72,z+s*.2),.1,.09,DARK,6)

static func rails(f,w: float,l: float):
	var many := maxi(2,roundi(l/3.0)+1)
	var x := w*.5-.02
	for s in [-1,1]:
		for i in many:
			var z := lerpf(-l*.5+.16,l*.5-.16,float(i)/(many-1))
			log_(f,Vector3(s*x,Jetty.TOP-.3,z),Vector3(s*(x+.03),Jetty.TOP+1.08+f.rng.randf()*.08,z),.1,.085,RAIL,7)
			# A strut against the shove of a crowd or a cart.
			if i%2==0:
				log_(f,Vector3(s*(x+.44),Jetty.TOP-.5,z),Vector3(s*(x+.03),Jetty.TOP+.72,z),.065,.055,DARK,6)
		for y in [.52,.98]:
			var from := -l*.5+.03
			while from<l*.5-.1:
				var to := minf(l*.5-.03,from+f.rng.randf_range(5.0,7.0))
				if l*.5-to<1.4: to = l*.5-.03
				log_(f,Vector3(s*x,Jetty.TOP+y+f.rng.randf_range(-.02,.02),from),Vector3(s*x,Jetty.TOP+y+f.rng.randf_range(-.02,.02),to),.085 if y>.8 else .065,.075 if y>.8 else .055,RAIL,7)
				from = to
