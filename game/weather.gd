extends RefCounted

# The weather (0.59): seasons, storms, and what they leave lying. The server
# works all of it out and tells every client (protocol.gd S_WEATHER), so rain
# falls on everybody at once and nobody's own machine decides what is under
# their feet. Solo play works it out the same way.
#
# There is one weather for the whole land at a time. What differs from place to
# place is how cold it is, and that is one number, coldness(): the degrees by
# which a place is colder than the shore at Pebblewick. It grows northward from
# Saint Jonn's Bridge and with height, and it is nothing at all south of the
# bridge. The same rain that wets Pebblewick falls as snow at Crosswind, and
# somewhere between them lies the line, which moves with every storm.
#
# So the snow on the ground needs no map. It is kept for eight coldnesses
# (KNOTS of them, STEP degrees apart) and any place looks up its own between
# two of them. The shaders do the same sum (art/weather.gdshaderinc), so what is
# drawn is what is walked on. All eight, with the ice, fit in one small message.
#
# Nothing here is saved. Every storm follows from a seed and the day of the
# world, so after a restart the server plays the year again from midsummer,
# when there is never any snow, up to now (run), which takes well under a
# second. The seed is the server's own secret (server/vault.gd): whoever knew
# it could foretell the weather.
#
# Creator decisions: snow from a little north of the bridge, lying all winter
# from Crosswind north and on the heights, coming and going south of there; the
# northern lakes frozen across for a short while in the coldest weeks, Talon
# Bend and Keg Lake open; dry years and wet ones. All the numbers are prototype
# tuning (docs/decisions.md).

const Clock = preload("res://clock.gd")
const Ground = preload("res://world/ground.gd")
const Trails = preload("res://trails.gd")

# ------------------------------------------------------------ how cold it is

const KNOTS := 8
const STEP := 2.0                    # degrees between knots: 2, 4 ... 16
const BRIDGE := 5176.0               # Saint Jonn's Bridge: no snow lies south of it
const COLDER := [[5176.0,0.0],[5420.0,2.8],[7000.0,3.6],[7560.0,4.6],[7720.0,8.0],[8800.0,8.5],[10752.0,9.4]]
const LOW := 20.0                    # metres up from which height counts
const LAPSE := 1.0/14.0              # degrees for each metre above that

static func coldness(p: Vector2,height: float) -> float:
	if p.y<=COLDER[0][0]:
		return 0.0
	var c: float = COLDER[-1][1]
	for i in range(1,COLDER.size()):
		if p.y<COLDER[i][0]:
			c = remap(p.y,COLDER[i-1][0],COLDER[i][0],COLDER[i-1][1],COLDER[i][1])
			break
	return c+maxf(height-LOW,0.0)*LAPSE*smoothstep(COLDER[0][0],COLDER[1][0],p.y)

# Where the ground is warm, and nobody says why (docs/upper-lakes.md): the houses of
# Sinners Refuge and the Kettles. No snow lies there: east and north, how far it is bare,
# how far until there is as much as anywhere, and how much narrower it is north and south.
# art/weather.gdshaderinc has the same numbers.
const WARM := [[Vector2(6110,9640),58.0,92.0,1.1],[Vector2(5870,9783),17.0,34.0,1.0]]
static func bare_ground(p: Vector2) -> float:
	var out := 1.0
	for w in WARM:
		out *= smoothstep(w[1],w[2],((p-w[0])*Vector2(1,w[3])).length())
	return out

# A place's share of something kept by coldness.
static func look(kept: PackedFloat32Array,c: float) -> float:
	var x := c/STEP
	var i := floori(x)
	if i>=KNOTS:
		return kept[KNOTS-1]
	var below := kept[i-1] if i>0 else 0.0
	return lerpf(below,kept[i],x-i)

# How cold a place must be before any snow lies there now. Asked at every step,
# so kept until the snow is another.
var _least := 0.0
var _least_snow := PackedFloat32Array()
func least() -> float:
	if _least_snow!=snow:
		_least_snow = snow.duplicate()
		_least = INF
		for i in KNOTS:
			if snow[i]>0:
				_least = STEP*i
				break
	return _least

# ------------------------------------------------------------ what is told

# Everything below is what S_WEATHER carries, already rounded as it is sent, so
# that a client's prediction walks through exactly the server's snow.
var day := Clock.midsummer()
var cloud := 0.0                     # 0 a clear sky, 1 all of it covered
var fall := 0.0                      # how hard it rains or snows, 0 to 1
var warmth := 18.0                   # degrees by the shore at Pebblewick
var wind := Vector2(2,0)             # where it blows to, metres a second. Only looks.
var wet := 0.0                       # how wet the ground is
var thunder := 0.0                   # how much lightning there is, 0 to 1 (thunder.gd)
var snow := none()                   # centimetres lying
var drifts := none()                 # centimetres lying on a frozen lake
var ice := none()                    # centimetres of ice along a lake's shore
var bare := true                     # nothing lies and nothing is frozen anywhere
var new_stars := preload("res://new_stars.gd").new()   # told apart too, in S_SKY
var trails := Trails.new()           # where the snow is trodden down. Told apart, in S_TRAILS
# How the last of the sums went, for tests and the development panel.
var told := 0                        # counts up whenever anything changed

static func none() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(KNOTS)
	return out

func at(p: Vector2) -> float:
	return coldness(p,Ground.relief_at(p.x,p.y))

func warmth_at(p: Vector2,height: float) -> float:
	return warmth-coldness(p,height)

# How much of what falls is snow at a temperature: 1 all of it, 0 rain.
static func white(degrees: float) -> float:
	return 1.0-smoothstep(.2,1.8,degrees)

func rain_at(p: Vector2,height: float) -> float:
	return fall*(1.0-white(warmth_at(p,height))) if fall>0 else 0.0

func snowing_at(p: Vector2,height: float) -> float:
	return fall*white(warmth_at(p,height)) if fall>0 else 0.0

func snow_at(p: Vector2,height: float) -> float:
	return 0.0 if bare else look(snow,coldness(p,height))*bare_ground(p)

# A torch in the rain: LASTS seconds on average in the hardest there is, longer
# in less, and about as likely to spit and go out as to light. Snow is dry and
# does it no harm. roll is a fresh random number, 0 to 1.
const LASTS := 24.0
static func douses(rain: float,seconds: float,roll: float) -> bool:
	return rain>DAMP and roll<1.0-exp(-seconds*rain/LASTS)

static func refuses(rain: float,roll: float) -> bool:
	return rain>DAMP and roll<.2+.45*rain

# What is left of a torch's light and reach in this much rain.
static func dimmed(rain: float) -> float:
	return 1.0-.5*smoothstep(0.0,.6,rain)
const DAMP := .04
const DOUSED := "The rain puts out your torch."
const HISSES := "Your torch hisses in the rain and won’t catch. Try again, or find a roof."
# When a lake's ice goes under somebody (motion.gd ashore): a few strides from
# land they manage alone. Further out, and for those who were not in the world
# when it went, it is nobody's business to explain who brought them in.
const THAWED := "The ice gives way. You scramble ashore, cold and dripping."
const CHILLED := "The dark water takes you. Something unseen drags you ashore, half frozen."
const SAVED := "The dark water takes you. Something unseen carries you ashore, soaked to the skin."
const WASHED_UP := "The ice melted while you were away. You wake ashore, soaked. Who pulled you out?"
# The same for whoever stands dry on an island when the way back melts.
const MAROONED := "The ice is gone, and the way back with it. You blink, and you are on the far shore."
const CARRIED := "The ice melted while you were away. You wake on the mainland, and can’t say how."
const SCRAMBLE := 15.0          # metres
static func rescue(metres: float,warned:=false) -> String:
	return THAWED if metres<=SCRAMBLE else CHILLED if warned else SAVED
# What it says before that, on the ice and on an island in it (motion.gd listen).
# The words are also what a client goes by to let the ice be heard.
const GROANS := "The ice groans, long and low, from one shore to the other."
const CRACKS := "Cracks race across the ice. It won’t hold much longer."

# A lake bears once it is frozen from end to end. Until then its ice is a rim
# along the shore that nobody can stand on (RIM in art/weather.gdshaderinc).
const BEARS := 24.0
func bears(p: Vector2,height: float) -> bool:
	return not bare and look(ice,coldness(p,height))>=BEARS

# How soon it will let go: 0 not for a while, 1 GROANING hours or less, 2
# CRACKING hours or less, 3 it has. This is no guess: whoever works the weather
# out knows the next hour of it, rounded as it will be. A client is not told.
const GROANING := 1.0                # hours of the world: 4 minutes 10
const CRACKING := .3                 # 75 seconds. From the middle of the widest lake is a minute's run
var ice_soon := none()
var ice_later := none()
func gives(p: Vector2,height: float) -> int:
	if not bears(p,height):
		return 3
	if not running:
		return 0
	var c := coldness(p,height)
	return 2 if look(ice_soon,c)<BEARS else 1 if look(ice_later,c)<BEARS else 0

const SIZE := 63
func pack() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(SIZE)
	out.encode_double(0,day)
	out[8] = roundi(clampf(cloud,0,1)*255)
	out[9] = roundi(clampf(fall,0,1)*255)
	out[10] = roundi(clampf(wet,0,1)*255)
	out.encode_s8(11,clampi(roundi((warmth-10.0)*4.0),-127,127))
	out.encode_s8(12,clampi(roundi(wind.x*8.0),-127,127))
	out.encode_s8(13,clampi(roundi(wind.y*8.0),-127,127))
	var i := 14
	for kept: PackedFloat32Array in [snow,drifts,ice]:
		for k in KNOTS:
			out.encode_u16(i,clampi(roundi(kept[k]*100.0),0,65535))
			i += 2
	out[i] = roundi(clampf(thunder,0,1)*255)
	return out

# False for bytes that are not a weather, which change nothing.
func take(data: PackedByteArray) -> bool:
	if data.size()!=SIZE or not is_finite(data.decode_double(0)):
		return false
	day = data.decode_double(0)
	cloud = data[8]/255.0
	fall = data[9]/255.0
	wet = data[10]/255.0
	warmth = data.decode_s8(11)/4.0+10.0
	wind = Vector2(data.decode_s8(12),data.decode_s8(13))/8.0
	var i := 14
	for kept in 3:
		var row := none()
		for k in KNOTS:
			row[k] = data.decode_u16(i)/100.0
			i += 2
		if kept==0: snow = row
		elif kept==1: drifts = row
		else: ice = row
	thunder = data[i]/255.0
	# Ice begins as a rim nobody stands on: only what holds or slows counts.
	bare = snow[KNOTS-1]<=0 and drifts[KNOTS-1]<=0 and ice[KNOTS-1]<BEARS and look(snow,7.0)<=0 and look(ice,7.0)<BEARS
	told += 1
	return true

# ------------------------------------------------------------ how it is worked out

# What falls comes in storms: at most one begins in each SLOT days, more often
# in a wet season than in a dry one. How wet a season is, it draws once.
const SLOT := 2.0
const STORMY := {"spring":.45,"summer":.34,"autumn":.45,"winter":.42}
# Some of the harder storms of summer are thunderstorms. The lightning comes and
# goes in them, an hour of the world at a time.
const THUNDERY := .6
const DRIEST := .3
const WETTEST := 1.55
const FALLS := 30.0                  # centimetres of snow in a day of the hardest storm
const SETTLES := .06                 # part of the snow lost each day to its own weight
const MELTS := 6.5                   # centimetres a day for each degree above THAW
const THAW := .3
const RAINED := 18.0                 # centimetres a day washed away by hard rain
# A lake's water follows the air slowly, and the season more than the weather.
# Below RIMMED its shore begins to freeze: HARDENS centimetres a degree.
const LAGS := 6.0                    # days
const RIMMED := 1.2
const HARDENS := 5.2

var running := false
var number := 1                      # the seed
var shift := 0.0                     # degrees warmer or colder than it should be (development)
var held := ""                       # the sky held at one of SKIES (development)
const SKIES := {"clear":[0.0,0.0],"fair":[.35,0.0],"cloudy":[.95,0.0],"drizzle":[.9,.3],"storm":[1.0,.95],"thunder":[1.0,.95]}
var _hour := -1                      # hours of the world worked out so far
var _before := {}
var _after := {}
var _later := {}                     # and an hour on from that, which is kept to
var _storms := {}

# On the command line, solo or on a development server: weather=storm (or any
# of SKIES) holds the sky, cold=6 makes the whole land that much colder, and
# snow=30 lays that many centimetres where snow lies at all. With
# season=winter (clock.gd) that is any weather there is.
func start(clock,args: Array,seed_:=1):
	number = seed_
	running = true
	_hour = -1
	_storms.clear()
	trails.clear()
	var deep := 0.0
	for arg in args:
		var word := str(arg).trim_prefix("--")
		var said := word.get_slice("=",1)
		if word.begins_with("weather="):
			held = said if SKIES.has(said) else ""
		elif word.begins_with("cold="):
			shift = -clampf(float(said),-25,25)
		elif word.begins_with("snow="):
			deep = clampf(float(said),0,150)
	follow(clock)
	if deep>0:
		lay(deep)

func follow(clock):
	if running:
		run(clock.day)

# Bring it up to a moment. Going back, or far ahead, plays the year again.
func run(when: float):
	var hour := floori(when*24.0)
	if _hour<0 or hour<_hour-1 or hour-_hour>240:
		var from := (floorf(when/Clock.YEAR-.375)+.375)*Clock.YEAR
		_hour = floori(from*24.0)
		_after = {"snow":none(),"drifts":none(),"chill":none(),"wet":0.0}
		for k in KNOTS:
			_after.chill[k] = 12.0
		_before = _after
		_later = {}
	while _hour<=hour:
		_before = _after
		_after = _later if _later else _next(_before,(_hour+.5)/24.0)
		_later = {}
		_hour += 1
	if not _later:
		_later = _next(_after,(_hour+.5)/24.0)
	tell(when)

# An hour more of snow, thaw and frost on each of the coldnesses.
func _next(from: Dictionary,when: float) -> Dictionary:
	var now := sky(when)
	var part := 1.0/24.0
	var to := {"snow":from.snow.duplicate(),"drifts":from.drifts.duplicate(),"chill":from.chill.duplicate()}
	var usual := season_warmth(when)+shift
	for k in KNOTS:
		var c := (k+1)*STEP
		var degrees: float = now.warmth-c
		var flakes: float = now.fall*white(degrees)
		var gone: float = (MELTS*maxf(degrees-THAW,0.0)+RAINED*(now.fall-flakes))*part
		var lies: float = (from.snow[k]+flakes*FALLS*part-gone)*(1.0-SETTLES*part)
		to.snow[k] = lies if lies>.05 else 0.0
		to.chill[k] += (lerpf(usual,now.warmth,.25)-c-from.chill[k])*part/LAGS
		# Snow stays on a lake only once there is a whole floor of ice under it.
		var on: float = (from.drifts[k]+flakes*FALLS*part-gone)*(1.0-SETTLES*part) if hardness(to.chill[k])>=BEARS else 0.0
		to.drifts[k] = on if on>.05 else 0.0
	to.wet = clampf(from.wet*.80+now.fall*(1.0-white(now.warmth))*1.4,0.0,1.0)
	return to

static func hardness(chill: float) -> float:
	return clampf((RIMMED-chill)*HARDENS,0.0,60.0)

# Round everything off as it will be sent, and hold that.
func tell(when: float):
	var now := sky(when)
	var f := clampf(when*24.0-(_hour-1),0.0,1.0)
	day = when
	cloud = now.cloud
	fall = now.fall
	thunder = now.thunder
	warmth = now.warmth
	wind = now.wind
	wet = lerpf(_before.wet,_after.wet,f)
	for k in KNOTS:
		snow[k] = lerpf(_before.snow[k],_after.snow[k],f)
		drifts[k] = lerpf(_before.drifts[k],_after.drifts[k],f)
		ice[k] = hardness(lerpf(_before.chill[k],_after.chill[k],f))
	take(pack())
	ice_soon = _ice_at(f+CRACKING)
	ice_later = _ice_at(f+GROANING)

# The ice so many hours after _before, rounded as pack() will round it.
func _ice_at(hours: float) -> PackedFloat32Array:
	var out := none()
	for k in KNOTS:
		var chill: float = lerpf(_before.chill[k],_after.chill[k],hours) if hours<1 else lerpf(_after.chill[k],_later.chill[k],minf(hours-1,1))
		out[k] = roundi(hardness(chill)*100.0)/100.0
	return out

# Snow to try things on, or none at all with lay(0) (development).
func lay(deep: float):
	if not running:
		return
	for state in [_before,_after,_later]:
		for k in KNOTS:
			state.snow[k] = maxf(state.snow[k],deep*smoothstep(0.0,4.0,(k+1)*STEP)) if deep>0 else 0.0
			state.drifts[k] = state.snow[k] if hardness(state.chill[k])>=BEARS else 0.0
	tell(day)

# As wet as this sky would leave the ground in an hour or two, at once
# (development). It dries in its own time.
func soak():
	if not running:
		return
	# The hour ahead was worked out under another sky. Ice that is breaking up goes on.
	var chill: PackedFloat32Array = _later.chill
	_later = _next(_after,(_hour+.5)/24.0)
	_later.chill = chill
	for state in [_before,_after,_later]:
		state.wet = maxf(state.wet,clampf(sky(day).fall*(1.0-white(warmth))*1.6,0.0,1.0))
	tell(day)

# Freeze or thaw every lake at once, as after weeks of it (development).
func still_waters():
	if not running:
		return
	for state in [_before,_after]:
		for k in KNOTS:
			state.chill[k] = season_warmth(day)+shift-(k+1)*STEP
	_later = _next(_after,(_hour+.5)/24.0)
	tell(day)

# Or have every lake frozen, and break up this many hours from now, 1 at most.
func break_up(hours: float):
	if not running:
		return
	var f := clampf(day*24.0-(_hour-1),0.0,1.0)
	_later = _next(_after,(_hour+.5)/24.0)
	for i in 3:
		for k in KNOTS:
			[_before,_after,_later][i].chill[k] = RIMMED-BEARS/HARDENS+.5*(i-f-hours)
	tell(day)

# ------------------------------------------------------------ the sky at a moment

func sky(when: float) -> Dictionary:
	var damp := dampness(when)
	var fair := smoothstep(.30,.98,.5+.5*wander(1,when/1.3)+(damp-1.0)*.15+.12*wander(2,when/9.0))*.85
	var over := 0.0
	var falls := 0.0
	var turn := 0.0
	var blow := 0.0
	var cracks := 0.0
	var slot := floori(when/SLOT)
	for k in [slot-1,slot,slot+1]:
		var storm := storm_in(k)
		if storm.is_empty():
			continue
		var x: float = when-storm.begins
		var close := smoothstep(-.30,.02,x)*(1.0-smoothstep(storm.lasts-.05,storm.lasts+.35,x))
		if close<=0:
			continue
		over = maxf(over,close*lerpf(.88,1.0,storm.strength))
		turn += close*lerpf(-1.2,storm.turn,clampf(x/storm.lasts,0.0,1.0))
		var here := smoothstep(0.0,.10,x)*(1.0-smoothstep(storm.lasts-.16,storm.lasts,x))
		blow = maxf(blow,close*storm.strength)
		falls = maxf(falls,here*storm.strength*(.78+.22*wander(3,when*22.0)))
		if storm.thunder:
			cracks = maxf(cracks,here*smoothstep(-.5,.4,wander(16,when*24.0)))
	var cover := maxf(fair,over)
	if held:
		cover = SKIES[held][0]
		falls = SKIES[held][1]*(.88+.12*wander(3,when*22.0))
		blow = maxf(blow,falls)
		cracks = 1.0 if held=="thunder" else 0.0
	var degrees := season_warmth(when)+shift+year_warmth(when)+3.2*wander(4,when/6.0)+1.6*wander(5,when/2.1)+turn
	degrees += 1.8*cos((fposmod(when,1.0)*24.0-15.0)/24.0*TAU)*(1.0-.6*cover)
	var way := PI*.2+wander(6,when/3.0)*2.4
	var speed := 1.2+2.4*absf(wander(7,when/.7))+5.5*blow
	return {"cloud":cover,"fall":falls if falls>.02 else 0.0,"warmth":degrees,"wind":Vector2.from_angle(way)*speed,"thunder":cracks}

# By the shore at Pebblewick: warmest at midsummer, coldest a little after
# midwinter, with a few weeks in the depth of it that are colder still.
static func season_warmth(when: float) -> float:
	var place := Clock.season_place(when)
	var off := fposmod(place-COLDEST+.5,1.0)-.5
	return 11.9-7.0*cos(off*TAU)-1.4*exp(-pow(off*336.0/12.0,2.0))
const COLDEST := .893                # of the year: six days into the last month but one

# A hard winter or a mild one.
func year_warmth(when: float) -> float:
	var year := floori(when/Clock.YEAR-.375)
	return lerpf(-1.2,1.2,chance(8,year))

# How wet this season is, this year: 1 is the ordinary.
func dampness(when: float) -> float:
	return lerpf(DRIEST,WETTEST,chance(9,floori(when/(Clock.YEAR*.25))))

func storm_in(slot: int) -> Dictionary:
	if _storms.has(slot):
		return _storms[slot]
	if _storms.size()>400:
		_storms.clear()
	var at_ := slot*SLOT
	var storm := {}
	if chance(10,slot)<STORMY[Clock.season(at_)]*dampness(at_):
		storm = {"begins":at_+chance(11,slot)*SLOT*.85,"lasts":.30+1.05*chance(12,slot),
			"strength":.35+.65*chance(13,slot),"turn":lerpf(-2.4,3.4,chance(14,slot))}
		storm.thunder = Clock.season(storm.begins)=="summer" and storm.strength>.5 and chance(15,slot)<THUNDERY
	_storms[slot] = storm
	return storm

# The nth draw of a kind, 0 to 1: always the same for the same seed.
func chance(kind: int,n: int) -> float:
	var x := (number*0x9E3779B1)^(n*0x85EBCA77)^(kind*0xC2B2AE3D)
	x = (x^(x>>32))&0xFFFFFFFF
	for turn in 2:
		x = ((x^(x>>16))*0x45D9F3B)&0xFFFFFFFF
	return (x^(x>>16))/4294967296.0

# Draws joined into something that wanders, -1 to 1, one draw to each whole t.
func wander(kind: int,t: float) -> float:
	var n := floori(t)
	var f := t-n
	return lerpf(chance(kind,n),chance(kind,n+1),f*f*(3.0-2.0*f))*2.0-1.0

# ------------------------------------------------------------ leaves and grass

# How far the leaves have turned, and how many are gone, both 0 to 1. Trees
# everywhere turn in autumn and stand bare all winter, snow or no snow. In
# spring the second goes back to 0 in sixty even days: only buds for the first
# month, small leaves in the second, all of them by the third (flora.gdshader).
static func leaves(when: float) -> Vector2:
	var x := Clock.season_place(when)
	if x<.3:
		return Vector2(0,1.0-clampf(x*Clock.YEAR/60.0,0,1))
	return Vector2(smoothstep(.49,.63,x),smoothstep(.57,.77,x))

# How far the grass has gone over, 0 green to 1 the straw of winter.
static func faded(when: float) -> float:
	var x := Clock.season_place(when)
	return 1.0-smoothstep(.02,.12,x) if x<.3 else smoothstep(.52,.78,x)

# For the development panel and the server's own console, never for players. The
# months are numbered: only the panel gives this one's name (forecast.gd).
func describe(month:="") -> String:
	var words := "%s, day %d of %s" % [Clock.season(day),int(fposmod(day,Clock.MONTH))+1,month if month else "month %d" % (Clock.month_of(day)+1)]
	words += " · %d° at Pebblewick, %d° at Crosswind" % [roundi(warmth),roundi(warmth-8.4)]
	words += " · cloud %d%%" % roundi(cloud*100)
	if fall>0:
		words += ", falling %d%%" % roundi(fall*100)
	if thunder>0:
		words += ", thunder"
	return words+" · snow %d cm at Cedarhearth, %d cm at Crosswind" % [roundi(look(snow,4.8)),roundi(look(snow,8.4))]
