extends RefCounted

# A star for whoever departs (services.gd depart), for two nights of the world.
# Creator decision, 24 December 2026: everybody sees the same one in the same
# place, and nobody ever says so. No line in any log, no resident, no page a
# player reads. It is there for somebody to notice.
#
# The server lights them, keeps them through a restart (sky.json) and tells each
# client places and times, and never whose one is. A client hears of a star only
# once it is out. So whoever departs by day has theirs at dusk, along with any
# others of that day. By night it comes out a little later, at a time drawn by
# lot, and slowly enough to be watched. Solo play does the same by itself.
#
# A star is three whole numbers: where it is on the sphere of the sky
# (star_signs.gd), as how far up and how far round it, and the minute of the
# world it comes out. Whole numbers, so that they are the same to everyone.

const Clock = preload("res://clock.gd")
const Signs = preload("res://star_signs.gd")
const FILE := "sky.json"
const MOST := 400            # at once. One more, and the oldest goes out
const MINUTES := 1440.0
const DUSK := 19.0           # hours: before any star can be seen
const DAWN := 7.0            # and after the last has gone
const LATE := 4.0            # a night with less than this left of it doesn't count
const SOON := [5,14]         # minutes of the world, about 20 to 60 seconds
const COMES := 6.0           # and as many to come out in full, 25 seconds
# Where: anywhere that crosses the usual view, at one of these heights, within
# HOURS of the month's own figure. By the month's end the figure is there two
# hours earlier, soon after dark, so nothing is put ahead of it any more and some
# a little further behind. So each is easy to see for a while, in every month.
const LOW := 5.0             # degrees up, as it crosses the middle of that view
const HIGH := 17.5
const HOURS := 2.0           # before the figure or after it
const APART := [1.5,1.0,.6]  # degrees from one another: closer when it is crowded
const TRIES := 60            # for each of those
const OWN := 1.2             # degrees from a figure's stars
const OTHERS := .5           # and from the ordinary ones

var lit := []                # [up, round, minute], up and round 0 to 65535
var changed := false         # since it was last written down
var chance := RandomNumberGenerator.new()
static var _fixed := []      # the way to every star that is always there: the figures' and the others

static func minute(day: float) -> int:
	return floori(day*MINUTES)

# When a star lit now comes out.
static func out_at(day: float,wait: int) -> int:
	var hour := fposmod(day,1.0)*24.0
	if hour>=LATE and hour<DUSK:
		return minute(floorf(day)+DUSK/24.0)+wait
	return minute(day)+wait

# When it is gone: at the dawn after the second night it was out.
static func gone_at(from: int) -> int:
	var night := floori((from/MINUTES)-.5)
	return minute(night+2+DAWN/24.0)

func light(day: float):
	tidy(day)
	var star := place(day)
	star.append(out_at(day,chance.randi_range(SOON[0],SOON[1])))
	lit.append(star)
	while lit.size()>MOST:
		var oldest: int = lit.map(func(s): return s[2]).min()
		lit.remove_at(lit.find_custom(func(s): return s[2]==oldest))
	changed = true

# Forget what has gone out, and what no clock that runs forward could have left.
func tidy(day: float):
	var now := minute(day)
	var left := lit.filter(func(s): return gone_at(s[2])>now and s[2]<now+MINUTES)
	if left.size()<lit.size():
		lit = left
		changed = true

# Those that are out, in an order that says nothing.
func out(day: float) -> Array:
	var now := minute(day)
	var there := lit.filter(func(s): return s[2]<=now and gone_at(s[2])>now)
	there.sort()
	return there

# ------------------------------------------------------------ where

static func way(star: Array) -> Vector3:
	var up: float = star[0]/32767.5-1.0
	var turn: float = star[1]/65536.0*TAU
	return Vector3(sqrt(1.0-up*up)*cos(turn),up,sqrt(1.0-up*up)*sin(turn))

static func near(a: Vector3,ways,degrees: float) -> bool:
	var close := cos(deg_to_rad(degrees))
	for b: Vector3 in ways:
		if a.dot(b)>close:
			return true
	return false

func place(day: float) -> Array:
	if _fixed.is_empty():
		var own := PackedVector3Array()
		for k in Clock.SIGNS.size():
			for star in Clock.SIGNS[k].stars:
				own.append(Signs.toward(Signs.fixed(k),Vector2(star[0],star[1])*Signs.WIDE))
		_fixed = [own,PackedVector3Array(Signs.ordinary().map(func(s): return s[0]))]
	var there := lit.map(way)
	var star := []
	for apart in APART:
		for i in TRIES:
			star = somewhere(day)
			var at := way(star)
			if not near(at,there,apart) and not near(at,_fixed[0],OWN) and not near(at,_fixed[1],OTHERS):
				return star
	return star

# The month's figure stands in the usual view at midnight on its first night.
# That view, a while before or after.
func somewhere(day: float) -> Array:
	var gone := fposmod(day,Clock.MONTH)/Clock.MONTH
	var when := Clock.month_of(day)*Clock.MONTH+chance.randf_range(HOURS*(gone-1.0),HOURS+gone)/24.0
	var view := Basis.from_euler(Vector3(deg_to_rad(chance.randf_range(LOW,HIGH)),deg_to_rad(-Signs.FACES),0))*Vector3.FORWARD
	var at: Vector3 = Signs.turned(when).inverse()*view
	return [clampi(roundi((at.y+1.0)*32767.5),0,65535),posmod(roundi(atan2(at.z,at.x)/TAU*65536.0),65536)]

# ------------------------------------------------------------ kept and told

func record() -> Dictionary:
	return {"stars":lit}

# From a file somebody may have damaged: whatever isn't a star is left out.
func restore(data):
	lit = []
	if data is Dictionary and data.get("stars") is Array:
		for star in data.stars.slice(0,MOST):
			if star is Array and star.size()==3 and star.all(func(n): return (n is float or n is int) and is_finite(n) and n>=0 and n<=0xffffffff):
				if star[0]<=65535 and star[1]<=65535:
					lit.append(star.map(func(n): return int(n)))
	changed = false

const SIZE := 8
func pack(day: float) -> PackedByteArray:
	var there := out(day)
	var bytes := PackedByteArray()
	bytes.resize(there.size()*SIZE)
	for i in there.size():
		bytes.encode_u16(i*SIZE,there[i][0])
		bytes.encode_u16(i*SIZE+2,there[i][1])
		bytes.encode_u32(i*SIZE+4,there[i][2])
	return bytes

# False for bytes that are not a list of stars, which change nothing.
func take(bytes: PackedByteArray) -> bool:
	if bytes.size()%SIZE or bytes.size()>MOST*SIZE:
		return false
	lit = []
	for i in range(0,bytes.size(),SIZE):
		lit.append([bytes.decode_u16(i),bytes.decode_u16(i+2),bytes.decode_u32(i+4)])
	return true

# ------------------------------------------------------------ to draw

# As star_signs.gd lays them, each as far out as it has come by now.
func shown(day: float) -> Array:
	return out(day).map(func(s): return [way(s),clampf((day*MINUTES-s[2])/COMES,0,1),0.0])
