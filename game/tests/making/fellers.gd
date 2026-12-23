extends RefCounted

# People who fell trees, for tests/felling.gd: careful, middling, careless,
# hammering and a few lazier plans. Middling has the right idea and slow hands. Each is given only what a player could see (bench.gd) and
# answers with [heading, walking, press].

const Felling = preload("res://making/felling.gd")

var plan := "careful"
var id := ""
var at := Vector2.ZERO
var bed := Vector2.ZERO
var want := Vector2.ZERO     # where it should fall
var follow := true           # split with the grain, or down the middle
var memory := []             # what a slow player acts on
var mean := 0.0
var before := 0.0
var phase := 0
var swaying := 1.0
var turned := 0
var pressed := 0.0
var runs := 0.0
var seen_blows := 0
var split_only := false
var fell_only := false
var rng := RandomNumberGenerator.new()
var slip := 0.0              # middling: how far off it points just now, radians
var slips := 0.0             # and until when
var rest := 0.0              # until when it dawdles
var forgets := false
var side := 1.0              # company: which side of the notch is mine

func _init(plan_: String,id_: String,want_:=Vector2.ZERO):
	plan = plan_
	id = id_
	var place: Dictionary = preload("res://making/hands.gd").listed().filter(func(p): return p.id==id_)[0]
	at = place.at
	want = want_
	bed = (Vector2(place.tuning.bed[0],place.tuning.bed[1])-at).normalized()

# Walk round it first: which way is clear, and near enough to the way it leans?
# The bed is worth going some way against the lean for.
func choose(tilt: Vector2) -> Vector2:
	var best := -INF
	var found := bed
	for i in 49:
		var way := bed if i==48 else Vector2.from_angle(i*TAU/48)
		var clear := INF
		for p in preload("res://making/hands.gd").listed():
			if p.kind=="felling":
				if p.id!=id:
					clear = minf(clear,room(p.at,way,8.3)-1.3)
				for r in p.tuning.get("rocks",[]):
					clear = minf(clear,room(Vector2(r[0],r[1]),way,5.6)-r[2])
		var good := minf(clear,1.2)*2.0+1.2*tilt.normalized().dot(way)*tilt.length()/.5+(.8 if i==48 else 0.0)
		if clear>.3 and good>best:
			best = good
			found = way
	return found

func room(p: Vector2,way: Vector2,far: float) -> float:
	return (p-at).length()*absf(sin(way.angle_to(p-at))) if (p-at).dot(way)>0 and (p-at).dot(way)<far else INF

func mind(sees: Dictionary) -> Array:
	var s: Dictionary = sees.duplicate()
	if plan=="careless":
		# Answers half a second late.
		memory.append(s)
		if memory.size()<30:
			return [Vector2.ZERO,false,false]
		var old: Dictionary = memory.pop_front()
		old.at_it = s.at_it
		old.id = s.id
		s = old
	if plan=="middling":
		# Sees all of it half a second late, and points beside what it means.
		memory.append(s)
		if memory.size()<30:
			return [Vector2.ZERO,false,false]
		var old: Dictionary = memory.pop_front()
		for key in ["at_it","id","words","time"]:
			old[key] = s[key]
		sees = old
		s = old
		if s.time>slips:
			slips = s.time+rng.randf_range(.7,1.6)
			slip = deg_to_rad(rng.randf_range(10,20))*(1.0 if rng.randf()<.5 else -1.0)
	var answer := answer_to(sees,s)
	if plan=="middling":
		answer[0] = answer[0].rotated(slip)
	return answer

func answer_to(sees: Dictionary,s: Dictionary) -> Array:
	var shown: Array = sees.works.get(id,[])
	if shown.is_empty():
		return [Vector2.ZERO,false,false]
	var state: int = shown[0]
	if want==Vector2.ZERO and state==Felling.STANDING:
		want = bed if plan=="blind" else choose(Vector2.ZERO if plan=="middling" else shown[2])
	var press := false
	if sees.time-pressed>.6 and sees.words!="" and sees.id==id and not sees.at_it:
		press = state==Felling.STANDING or state==Felling.HUNG or (state==Felling.LYING and not fell_only)
	if press:
		pressed = sees.time
	var look: Array = s.works.get(id,shown)
	match state:
		Felling.STANDING:
			if not sees.at_it:
				var to: Vector2 = at-sees.point
				return [to.normalized()*.4,to.length()>2.0,press]
			return chop(s,look) if look[0]==state else [Vector2.ZERO,false,false]
		Felling.FALLING:
			var across: Vector2 = shown[2].rotated(PI*.5)
			var gone: float = across.dot(sees.point-at)
			if plan=="hammering" or plan=="one side" or absf(gone)>4:
				return [Vector2.ZERO,false,false]
			return [across*(1.0 if gone>=0 else -1.0)-shown[2]*.5,true,false]
		Felling.HUNG:
			if not sees.at_it:
				var to: Vector2 = at-sees.point
				return [to.normalized()*.5,to.length()>2.2,press]
			return rock(sees,look)
		Felling.LYING:
			return cleave(sees,look,press)
	return [Vector2.ZERO,false,false]

func toward(point: Vector2,goal: float,strength: float) -> Vector2:
	# Round the tree to stand at this angle, or strike if already there.
	var out := point-at
	var e := angle_difference(out.angle(),goal)
	if absf(e)<deg_to_rad(8):
		return -out.normalized()*strength
	if plan=="middling":
		# Eases up as it comes near, knowing how late its eyes are.
		return (-out.normalized()).rotated(-signf(e)*clampf(absf(e)*1.3,deg_to_rad(22),deg_to_rad(70)))
	return (-out.normalized()).rotated(-signf(e)*clampf(absf(e)*2.0,deg_to_rad(34),deg_to_rad(75)))

func chop(s: Dictionary,shown: Array) -> Array:
	var point: Vector2 = s.point
	var theta := (point-at).angle()
	var tilt: Vector2 = shown[2]
	var ring := Felling.unpack(shown.slice(4,8))
	var loose: float = NAN if shown[8]<0 else shown[8]/256.0*TAU
	var blows: int = shown[9]
	var w := want.angle()
	match plan:
		"hammering":
			return [(at-point).normalized(),false,fmod(s.time,.2)<.02]
		"one spot":
			# As patient as can be, but never moves.
			return [(at-point).normalized()*(.7 if s.balance>30 else .1),false,false]
		"one side":
			# Reads the chips and never walks round the back.
			return [toward(point,loose if not is_nan(loose) else theta,.8 if s.balance>25 else .1),false,false]
		"careless","blind":
			# To and fro by habit, not by looking; then round the back.
			if blows!=seen_blows:
				seen_blows = blows
				swaying = -swaying
			if phase==0 and (blows>=9 if plan=="blind" else depth(ring,w)>.5):
				phase = 1
			var base := w if phase==0 else w+PI
			var swing := deg_to_rad(18)*swaying
			return [toward(point,base+swing,1.0),false,false]
	# careful, and the two halves of a pair.
	if phase==0 and depth(ring,w)>=.56:
		phase = 1
	var err := angle_difference(w,tilt.angle())
	if plan=="middling":
		if shown[12]<2:
			err = 0.0
		if blows!=seen_blows:
			seen_blows = blows
			rest = s.time+rng.randf_range(.2,1.1)
			forgets = rng.randf()<.25
	var lean_by := clampf(tilt.length()/1.2,0,1)
	var base := w-clampf(err*.8*lean_by,-.6,.6) if phase==0 else w+PI+clampf(err*1.6,-.6,.6)
	var goal := base
	# The last blows count for most. Late on, leave a chip that would pull it
	# the wrong way, and strike where the tree needs it instead.
	var strays := angle_difference(base,loose) if not is_nan(loose) else PI
	var room_ := deg_to_rad(62) if depth(ring,base)<.4 and phase==0 else deg_to_rad(30)
	if absf(strays)<room_:
		goal = loose
	if plan=="pair":
		# Each keeps to their own side of the notch, and leaves the other's chip alone.
		if not is_nan(loose) and absf(angle_difference(loose,base))<deg_to_rad(62) and signf(angle_difference(base,loose))!=side:
			return [toward(point,base+side*deg_to_rad(16),.1),false,false]
	# Breathe when tired, and while the cut is closing.
	var lean_out := tilt.dot(want)
	mean = lerpf(mean,lean_out,.01)
	var going := lean_out-before
	before = lerpf(before,lean_out,.2)
	var strength := .8
	if s.balance<24 or (phase==1 and shown[12]>=1 and lean_out+going*4.0<mean and not forgets):
		strength = .1
	if plan=="middling" and s.time<rest:
		return [(at-point).normalized()*.1,false,false]
	return [toward(point,goal,strength),false,false]

func depth(ring: PackedFloat32Array,theta: float) -> float:
	var i := roundi(fposmod(theta,TAU)/Felling.STEP)
	return maxf(ring[i%24],maxf(ring[(i+1)%24],ring[(i+23)%24]))

var last_roll := 0.0
func rock(_sees: Dictionary,shown: Array) -> Array:
	var across: Vector2 = shown[2].rotated(PI*.5)
	var r: float = shown[9]
	var going := r-last_roll
	last_roll = lerpf(last_roll,r,.35)
	match plan:
		"hammering","one spot":
			return [across,false,true]
		"careless","blind":
			return [across*(1.0 if fmod(_sees.time,3.4)<1.7 else -1.0),false,false]
	if absf(going)<.002 and absf(r)<.05:
		going = 1.0
	return [across*signf(going),false,false]

func cleave(sees: Dictionary,shown: Array,press: bool) -> Array:
	var way: Vector2 = shown[2]
	var a := at+way*Felling.BUTT
	var b := at+way*Felling.TRUNK
	if fell_only:
		return [Vector2.ZERO,false,false]
	if not sees.at_it:
		var near := a+way*.8
		var across := way.rotated(PI*.5)
		var spot := near+across*1.2*(1.0 if across.dot(sees.point-at)>=0 else -1.0)
		var to: Vector2 = spot-sees.point
		return [to.normalized()*.6,to.length()>.9,press and to.length()<1.6]
	if sees.words!="" and shown[10]<=0.0:
		# Still holding the axe from the felling: walk up and open the log.
		var q := Geometry2D.get_closest_point_to_segment(sees.point,a,b)
		var again: bool = sees.time-pressed>.6 and sees.point.distance_to(q)<2.0
		if again:
			pressed = sees.time
		return [(q-sees.point).normalized()*.6,sees.point.distance_to(q)>1.4,again]
	if shown[10]<=0.0:
		return [Vector2.ZERO,false,false]
	var ahead := -way if shown[17] else way
	var left := ahead.rotated(PI*.5)
	var off: float = shown[11]
	var x: float = shown[10]
	match plan:
		"hammering","one spot","one side":
			return [ahead,false,true]
		"careless","blind":
			return [(ahead*.9-left*signf(off)*.9).limit_length(),false,false]
	var goal := Felling.grain(shown[1],minf(x+.05,1)) if follow else 0.0
	if plan=="middling":
		# Late, and too far each time.
		return [(ahead*.6+left*clampf((goal-off)*6.0,-1.0,1.0)).limit_length(),false,false]
	if absf(goal)>.6:
		goal = signf(goal)*.6
	return [(ahead*.55+left*clampf((goal-off)*3.2-(1.1*off if follow else .9*off),-.85,.85)).limit_length(),false,false]
