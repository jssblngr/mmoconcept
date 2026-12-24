extends RefCounted

# The hour of the world's day (0.43). A full day passes in DAY real seconds.
# The server works the hour out from its own clock, so it needs no save and
# carries on through a restart; clients are told it in each snapshot. Solo
# play works it out the same way.
#
# A day is 100 minutes, the creator's number (it was 50). That does not divide
# evenly into a real day, so friends who always meet at eight in the evening
# see a different hour each time, nearly ten hours further on. Keep that if
# this changes: 90, 96 and 120 divide it. The moon would jump, too.
#
# The moon (0.46) goes round once in MONTH of those days, 0 when new and 14
# when full, and is worked out from the same clock: every machine agrees on
# it, nobody has to save it, and it can never be lost or set back. The server
# is the one that knows; anything in the world may ask it (moonlight below,
# world.gd's context). One cycle takes a little under two real days.
#
# A clock that has not been started stands at CALM: the late-afternoon light
# the world was painted in, with a full moon to come. Test fixtures rely on
# that.

const DAY := 6000.0
const MONTH := 28.0
const CALM := 16.0
const NEW := 0.0
const FULL := 14.0
# The eight names people use, each for the days nearest its middle.
const PHASES := ["new moon","waxing crescent","first quarter","waxing gibbous","full moon","waning gibbous","last quarter","waning crescent"]
const UP := 6.2       # hours either side of its highest that the moon is up

var hour := CALM
var moon := FULL      # days since the last new moon
var running := false
var ahead := 0.0      # seconds skipped forward (development, solo only)

# On the command line (development): hour=21.5 holds the world at that hour,
# with the moon full unless moon=0 to 28, moon=new or moon=quarter says
# otherwise. moon= alone holds only the moon's place and leaves the day moving.
func start(args: Array):
	var held := false
	var wanted := -1.0
	for arg in args:
		var word := str(arg).trim_prefix("--")
		if word.begins_with("hour="):
			hour = fposmod(float(word.trim_prefix("hour=")),24.0)
			held = true
		elif word.begins_with("moon="):
			var said := word.trim_prefix("moon=")
			wanted = {"new":NEW,"crescent":3.5,"quarter":7.0,"full":FULL}.get(said,fposmod(float(said),MONTH))
	running = not held
	if held:
		moon = wanted if wanted>=0 else FULL
		return
	if wanted>=0:
		# Whole days, so the hour stays true.
		ahead = roundf(fposmod(wanted-moon_at(Time.get_unix_time_from_system()),MONTH))*DAY
	advance()

func advance():
	if running:
		var now := Time.get_unix_time_from_system()+ahead
		hour = at(now)
		moon = moon_at(now)

# Keep time with another machine's clock, which has just said what hour it is and
# how old the moon (0.58). The moon's age has the hour in it. Where the two do
# not agree, that clock is being held, and so is this one.
func follow(h: float,age: float):
	var told := fposmod(age,1.0)*24.0
	running = absf(fposmod(h-told+12.0,24.0)-12.0)<.1
	hour = h
	moon = age
	if running:
		ahead = fposmod(age-moon_at(Time.get_unix_time_from_system()),MONTH)*DAY
		advance()

func skip(hours: float):
	if running:
		ahead += hours/24.0*DAY
		advance()
	else:
		hour = fposmod(hour+hours,24.0)
		moon = fposmod(moon+hours/24.0,MONTH)

# On to the next of the moon's named phases, or back to the last, by whole
# days so that the hour stays put (development, solo only).
func next_phase(back:=false):
	var step := MONTH/PHASES.size()
	var place := moon/step
	var goal := (ceilf(place-.8)-1.0 if back else floorf(place+.8)+1.0)*step
	if running:
		ahead += roundf(goal-moon)*DAY
		advance()
	else:
		moon = fposmod(goal,MONTH)

static func at(unix: float) -> float:
	return fposmod(unix/DAY,1.0)*24.0

# ------------------------------------------------------------ the moon

static func moon_at(unix: float) -> float:
	return fposmod(unix/DAY,MONTH)

static func phase(age: float) -> String:
	return PHASES[int(roundf(fposmod(age,MONTH)/MONTH*8.0))%8]

# How much of its face is lit: 0 new, a half at the quarters, 1 full.
static func lit_face(age: float) -> float:
	return .5-.5*cos(age/MONTH*TAU)

# Hours since the moon stood highest, -12 to 12. A new moon keeps company with
# the sun, a full moon is highest at midnight, and each day it comes later.
static func moon_angle(h: float,age: float) -> float:
	return fposmod(h-12.0-fposmod(age,MONTH)/MONTH*24.0+12.0,24.0)-12.0

static func moon_up(h: float,age: float) -> bool:
	return absf(moon_angle(h,age))<UP

# How much light the moon throws on the world now: 0 when it is new or below
# the horizon, 1 with a full moon well up. A half moon gives a good deal less
# than half, as a real one does, but not so little that it hardly counts.
static func moonlight(h: float,age: float) -> float:
	var height := cos(moon_angle(h,age)/24.0*TAU)
	return pow(lit_face(age),1.35)*smoothstep(-.05,.30,height)

# 0 while there is light to see by, 1 in a night with no moon at all.
static func gloom(h: float,age: float) -> float:
	return deep(h)*(1.0-moonlight(h,age))

# When the last of the sun has gone: later and slower than dark(), so the
# afterglow is still there while the lamps are being lit.
static func deep(h: float) -> float:
	return clampf(smoothstep(20.2,22.0,h)+1.0-smoothstep(4.0,5.4,h),0.0,1.0)

# Said once as night falls (coast.gd).
static func nightfall(age: float) -> String:
	match phase(age):
		"new moon": return "Night falls with no moon. Carry a light."
		"waxing crescent": return "Night falls. A sliver of moon is already going down."
		"first quarter": return "Night falls under a half moon. It will set around midnight."
		"waxing gibbous": return "Night falls under a moon nearly full."
		"full moon": return "Night falls under a full moon."
		"waning gibbous": return "Night falls. The moon will be up before long."
		"last quarter": return "Night falls dark. A half moon will rise around midnight."
	return "Night falls dark. A thin moon will rise ahead of the sun."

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
