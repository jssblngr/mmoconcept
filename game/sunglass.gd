extends RefCounted

# What the glass on top of the lighthouse does by day (0.62): it takes the Sun
# in and sends it down through all the floors, to a spot of light that creeps
# along the brass line in the hall. A coal that is awake (coal.gd) and is held
# in that light for a minute or so is lit.
#
# Two jobs, two places, no words needed. Whoever walks the brass ring round the
# glass turns it with them. It has to face the Sun, and the ring shows where:
# there is a gleam on it, and the gleam wanders. Whoever is in the hall with
# the coal has to stay in the light. If either strays the coal cools. A cloud
# makes both wait, and nothing is lost by it. With nobody up there the keeper
# can turn the glass on a rope, which takes longer.
#
# Decided where the world lives: the server (world.gd) or the solo game
# (coast.gd), never a client. Its site is the marker "lighthouse" (world/
# markers/site.gd). Numbers are prototype tuning (docs/decisions.md 0.62).

const Lighthouse = preload("res://world/pieces/lighthouse.gd")
const Daylight = preload("res://daylight.gd")
const Coal = preload("res://coal.gd")
const Skies = preload("res://skies.gd")
const SITE := "lighthouse"
const RING := [1.9,3.9]      # standing this far from the middle holds the glass, m
const HALL := 5.6            # the room below
const AWAY := [98.0,342.0]    # the ring is open for the stair to the northeast
const FROM := 7.0            # the hours the Sun is high enough for it
const UNTIL := 19.5
const TRUE_ := 10.0          # degrees off the gleam: as bright as it gets
const LOST := 24.0           # and nothing at all
const LIGHT := .62           # how near the middle of the light the coal must be, m
const PACE := .13            # the light on the floor, m a second
const TOGETHER := 62.0       # seconds to light a coal, with somebody at the glass
const ALONE := 100.0         # and with the keeper on the rope
const COOLS := 30.0          # from all but lit to dull
const WAITS := 240.0         # how long the keeper stands ready with the rope
const AGAIN := 4.0           # seconds on the pale round to light one that burned before
const ROUND := 2.05          # which is this wide, from its middle, m
const SEEN := 600.0          # a coal being lit can be seen from here, m
const SPEAKS := 7.0          # seconds between one call and the next, at least

var centre := Vector2.INF
var sky := "night"           # night, cloud or fine
var clock := 0.0
var gleam := 180.0           # which way the Sun is on the ring, by the compass
var aim := 180.0             # which way the glass faces
var strength := 0.0          # of the light in the hall
var along := 0.0             # how far round the brass line it has come, 0 to 1
var heat := 0.0              # of the coal in it
var holder := ""             # whose that is
var turner := ""             # who has the glass, or "" for nobody or the keeper
var asked := ""              # for whom the keeper has the rope
var rope := 0.0              # seconds the keeper still waits
var flash := 0.0             # a coal has just been lit
var warming := {}            # whose dark ember has been on the pale round, and how long
var _murk := 0.0
var _quiet := 0.0
var _told := {}
var _was := ""

static var _line := PackedFloat32Array()

func _init(map):
	for s in map.sites:
		if s.site==SITE:
			centre = s.at

func present() -> bool:
	return centre.is_finite()

# ------------------------------------------------------------ sums

static func azimuth(hour: float) -> float:
	var yaw := deg_to_rad(Daylight.angle(clampf(hour,Daylight.SUN_UP,Daylight.SUN_DOWN-.01)).y)
	return fposmod(rad_to_deg(atan2(sin(yaw),-cos(yaw))),360.0)

# What somebody has in their hand that light could do something to: -1 nothing,
# 0 a coal that isn't awake, 1 one that is, 2 an ember that has gone dark, 3 a torch for
# whoever has been told to bring the Sun's own fire somewhere (sunfire.gd).
static func brings(book) -> int:
	return 3 if preload("res://sunfire.gd").wants(book) else 2 if Coal.dark(book) else int(Coal.awake(book)) if Coal.carried(book) else -1

# How much of the Sun is hidden over a place, 0 to 1. The same cloud that
# passes over the grass (skies.gd), worked out from the weather alone.
static func hidden(weather,p: Vector2) -> float:
	if not weather:
		return 0.0
	if weather.fall>.03:
		return 1.0
	var cover: float = weather.cloud
	var whole := smoothstep(.80,.92,cover)
	return maxf(whole,Skies.shade_over(p,cover,weather.day*preload("res://clock.gd").DAY)*Skies.edged(cover))

# The brass line, walked at an even pace: how far along to a place in the hall,
# from the middle of the tower, east and north.
static func spot_at(part: float) -> Vector2:
	if _line.is_empty():
		var far := 0.0
		_line.append(0.0)
		for i in 96:
			far += Lighthouse.eight(i/96.0).distance_to(Lighthouse.eight((i+1)/96.0))
			_line.append(far)
	var want: float = fposmod(part,1.0)*_line[96]
	var i := clampi(_line.bsearch(want)-1,0,95)
	return Lighthouse.eight((i+(want-_line[i])/maxf(_line[i+1]-_line[i],.0001))/96.0)

static func off(a: float,b: float) -> float:
	return absf(wrapf(a-b,-180.0,180.0))

# Where the light lies on the floor now, from the middle of the tower. A glass
# turned a little wrong throws it a little to the side.
func spot() -> Vector2:
	return cast_at(along,aim,gleam)

static func cast_at(part: float,faces: float,sun: float) -> Vector2:
	var astray := clampf(wrapf(faces-sun,-180.0,180.0)/LOST,-1.0,1.0)
	return spot_at(part)+Lighthouse.way(sun+90.0,astray*.5)

# ------------------------------------------------------------ every step

# hour and hidden: the Sun. people: [who, where, storey, coal] for everyone
# alive and connected near the tower; coal as in brings().
# Returns what has just happened: [what, who], for others to say and do.
func advance(dt: float,hour: float,covered: float,people: Array) -> Array:
	var out := []
	flash = maxf(0.0,flash-dt/4.0)
	_quiet = maxf(0.0,_quiet-dt)
	if people.is_empty() and heat<=0 and strength<=0:
		asked = ""
		turner = ""
		holder = ""
		_told.clear()
		warming.clear()
		sky = "night" if hour<FROM or hour>UNTIL else "cloud" if covered>.5 else "fine"
		return out
	clock += dt
	_murk = move_toward(_murk,covered,dt/2.0)
	sky = "night" if hour<FROM or hour>UNTIL else "cloud" if _murk>(.35 if _was=="cloud" else .6) else "fine"
	gleam = clampf(azimuth(hour)+15.0*sin(clock*TAU/41.0)+9.0*sin(clock*TAU/26.0+1.0),AWAY[0],AWAY[1])
	find_people(people)
	var working := turner!="" or asked!=""
	turn(dt,people)
	rope = maxf(0.0,rope-dt)
	if rope<=0:
		asked = ""
	var want := 0.0
	if working and sky!="night":
		want = 1.0-smoothstep(TRUE_,LOST,off(aim,gleam))
		if sky=="cloud":
			want *= .12
	if again(dt,people,out) and not working:
		want = .9
	strength = move_toward(strength,want,dt*1.1)
	var on := working and sky=="fine"
	if on and strength>.3:
		along = fposmod(along+PACE*dt/_line[96] if _line else along,1.0)
	hold(dt,people,working,on,out)
	if working and holder:
		if _was=="fine" and sky=="cloud":
			call_out(out,"cloud",true)
		elif _was=="cloud" and sky=="fine":
			call_out(out,"clear",true)
		elif _was!="night" and sky=="night":
			call_out(out,"night",true)
	_was = sky
	return out

# An ember that burned before needs no Sun of its own and nobody at the glass:
# the lamp has been drinking it all day. The light comes to wherever they
# stand on the pale round.
func again(dt: float,people: Array,out: Array) -> bool:
	var still := {}
	for p in people:
		if p[3] in [2,3] and p[2]==0 and p[1].distance_to(centre)<ROUND:
			if p[3]==3 and sky!="fine":
				# That needs the Sun itself.
				still[p[0]] = 0.0
				if warming.get(p[0],1.0)>0:
					call_out(out,sky,true)
				continue
			still[p[0]] = warming.get(p[0],0.0)+dt
			if turner=="" and asked=="":
				var best := INF
				for i in 32:
					var d: float = p[1].distance_squared_to(centre+spot_at(i/32.0))
					if d<best:
						best = d
						along = i/32.0
			if still[p[0]]>=AGAIN:
				still.erase(p[0])
				out.append(["torch" if p[3]==3 else "lamp",p[0]])
				flash = maxf(flash,.5)
	warming = still
	return still.values().any(func(t): return t>0)

func find_people(people: Array):
	turner = ""
	var nearest := INF
	var there := false
	for p in people:
		var local: Vector2 = p[1]-centre
		if p[2]==Lighthouse.GALLERY and local.length()>=RING[0] and local.length()<=RING[1]:
			var astray := off(rad_to_deg(atan2(local.x,local.y)),gleam)
			if astray<nearest:
				nearest = astray
				turner = p[0]
		if p[2]==0 and local.length()<HALL and p[0]==asked:
			there = true
	if not there:
		asked = ""

func turn(dt: float,people: Array):
	if turner:
		for p in people:
			if p[0]==turner:
				var local: Vector2 = p[1]-centre
				aim = go_round(aim,rad_to_deg(atan2(local.x,local.y)),70.0*dt)
	elif asked:
		aim = go_round(aim,gleam,16.0*dt)
	else:
		aim = go_round(aim,180.0,8.0*dt)

static func go_round(from: float,to: float,most: float) -> float:
	return fposmod(from+clampf(wrapf(to-from,-180.0,180.0),-most,most),360.0)

# The coal in the light.
func hold(dt: float,people: Array,working: bool,on: bool,out: Array):
	var light := centre+spot()
	var mine := {}
	var next := []
	for p in people:
		if p[3] in [0,1] and p[2]==0 and p[1].distance_to(centre)<HALL:
			if p[0]==holder:
				mine = {"at":p[1],"coal":p[3]}
			elif p[1].distance_to(light)<LIGHT:
				next.append(p)
	# One coal at a time. Whoever began goes on until they leave the hall.
	if mine.is_empty() or heat<=0 and mine.at.distance_to(light)>=LIGHT and next:
		if holder and heat>0:
			out.append(["dulled",holder])
		holder = ""
		heat = 0.0
		_told.clear()
		if next and strength>.3:
			holder = next[0][0]
			mine = {"at":next[0][1],"coal":next[0][3]}
			if mine.coal>0:
				call_out(out,"begin",true)
	if holder=="" or mine.is_empty():
		return
	if mine.coal<=0:
		if on and not _told.has("cold"):
			_told.cold = true
			call_out(out,"cold",true)
		return
	if working and sky=="cloud":
		return
	var inside: bool = mine.at.distance_to(light)<LIGHT
	if on and strength>.6 and inside:
		heat += dt/(TOGETHER if turner else ALONE)
		for mark in [["half",.5],["nearly",.85]]:
			if heat>=mark[1] and not _told.has(mark[0]):
				_told[mark[0]] = true
				call_out(out,mark[0],true)
		if heat>=1:
			out.append(["lit",holder])
			if turner:
				out.append(["helped",turner])
			call_out(out,"lit",true)
			heat = 0.0
			flash = 1.0
			holder = ""
			asked = ""
			_told.clear()
		return
	var before := heat
	heat = maxf(0.0,heat-dt/COOLS)
	if before>0 and heat<=0:
		out.append(["dulled",holder])
		_told.clear()
	if on and not inside:
		call_out(out,"down")
	elif turner and strength<=.6:
		call_out(out,"up")

# What the keeper calls out. Not everything, and not all at once.
func call_out(out: Array,what: String,now:=false):
	if now or _quiet<=0:
		_quiet = SPEAKS
		out.append(["call",what])

# Somebody has asked the keeper to take the rope.
func ask(who: String):
	asked = who
	rope = WAITS

# What the keeper makes of the sky, for whoever asks.
func outlook() -> String:
	return "busy" if turner and sky=="fine" else sky

func busy() -> bool:
	return strength>0 or heat>0 or flash>0 or turner!="" or asked!="" or not warming.is_empty()

# What a client is shown: strength, which way the glass faces and which way
# the gleam is, where the light lies, how hot the coal is, and the flash.
# A client is told nothing at all while nothing is going on.
func state() -> Array:
	var again: float = warming.values().max()/AGAIN if warming else 0.0
	return [strength,aim,gleam if sky!="night" else -1.0,along,maxf(heat,clampf(again,0.0,1.0)),flash]
