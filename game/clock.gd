extends RefCounted

# The hour of the world's day (0.43). A full day passes in DAY real seconds.
# The server works the hour out from its own clock, so it needs no save and
# carries on through a restart; clients are told it in each snapshot. Solo
# play works it out the same way.
#
# 100 minutes does not divide evenly into a real day, so friends who always
# meet at eight in the evening see a different hour each time, nearly
# ten hours further on. Keep that if this changes: 90, 96 and 120 divide it.
#
# A clock that has not been started stands at CALM: the late-afternoon light
# the world was painted in. Test fixtures rely on that.

const DAY := 6000.0
const CALM := 16.0

var hour := CALM
var running := false
var ahead := 0.0      # seconds skipped forward (development, solo only)

# hour=21.5 on the command line holds the world at that hour (development).
func start(args: Array):
	for arg in args:
		var word := str(arg).trim_prefix("--")
		if word.begins_with("hour="):
			hour = fposmod(float(word.trim_prefix("hour=")),24.0)
			running = false
			return
	running = true
	advance()

func advance():
	if running:
		hour = at(Time.get_unix_time_from_system()+ahead)

func skip(hours: float):
	if running:
		ahead += hours/24.0*DAY
		advance()
	else:
		hour = fposmod(hour+hours,24.0)

static func at(unix: float) -> float:
	return fposmod(unix/DAY,1.0)*24.0

static func period(h: float) -> String:
	if h>=5.0 and h<8.0:
		return "dawn"
	if h>=8.0 and h<18.5:
		return "day"
	if h>=18.5 and h<21.0:
		return "dusk"
	return "night"

# 0 by day, 1 in full night, easing through dusk and dawn.
static func dark(h: float) -> float:
	return clampf(smoothstep(18.8,20.8,h)+1.0-smoothstep(4.9,6.6,h),0.0,1.0)

# Hours from one time of day forward to another, 0 to 24.
static func until(from: float,to: float) -> float:
	return fposmod(to-from,24.0)

static func describe(h: float) -> String:
	if h<1.0 or h>=23.5: return "midnight"
	if h<4.5: return "the small hours"
	if h<6.5: return "first light"
	if h<9.0: return "early morning"
	if h<11.5: return "morning"
	if h<13.5: return "midday"
	if h<17.0: return "afternoon"
	if h<19.0: return "early evening"
	if h<20.8: return "sundown"
	return "night"
