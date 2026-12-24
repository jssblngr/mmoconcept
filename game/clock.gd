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
# The year (0.59). A month is one turn of the moon, from new moon to new moon,
# and may have a figure in the sky (data/zodiac.json, star_signs.gd). The year is
# as many months as that file lists, with or without stars: twelve, 336 days, a
# little over twenty-three real ones. Its quarters are the seasons, spring first. The day
# of the year comes from the same clock as the hour, so nobody saves it either.
# FIRST only says which month the year began on: whole months, so that the moon
# and the calendar never part. The world's first winter starts with the new
# moon of 24 December 2026, at 09:20 UTC.
#
# A clock that has not been started stands at CALM: the late-afternoon light
# the world was painted in, with a full moon to come, at midsummer. Test
# fixtures rely on that.

const DAY := 6000.0
const MONTH := 28.0
const CALM := 16.0
const NEW := 0.0
const FULL := 14.0
# The eight names people use, each for the days nearest its middle.
const PHASES := ["new moon","waxing crescent","first quarter","waxing gibbous","full moon","waning gibbous","last quarter","waning crescent"]
const UP := 6.2       # hours either side of its highest that the moon is up
const FIRST := -56.0  # added to the days since 1970: two whole months
const SEASONS := ["spring","summer","autumn","winter"]
static var SIGNS: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/zodiac.json")).signs
static var YEAR: float = MONTH*SIGNS.size()

var hour := CALM
var moon := FULL      # days since the last new moon
var day := midsummer()  # days since the first spring, the hour in its fraction
var running := false
var ahead := 0.0      # seconds skipped forward (development, solo only)

# On the command line (development): hour=21.5 holds the world at that hour,
# with the moon full unless moon=0 to 28, moon=new or moon=quarter says
# otherwise. moon= alone holds only the moon's place and leaves the day moving.
# season=winter moves the year on to the middle month of that season, and
# month=9 to that month, the first of spring being 0. Neither moves the moon.
func start(args: Array):
	var held := false
	var wanted := -1.0
	var month := -1
	for arg in args:
		var word := str(arg).trim_prefix("--")
		if word.begins_with("hour="):
			hour = fposmod(float(word.trim_prefix("hour=")),24.0)
			held = true
		elif word.begins_with("moon="):
			var said := word.trim_prefix("moon=")
			wanted = {"new":NEW,"crescent":3.5,"quarter":7.0,"full":FULL}.get(said,fposmod(float(said),MONTH))
		elif word.begins_with("season=") or word.begins_with("month="):
			month = month_named(word.get_slice("=",1))
	running = not held
	if held:
		moon = wanted if wanted>=0 else FULL
		day = floorf(day_at(Time.get_unix_time_from_system())/MONTH)*MONTH+floorf(moon)+hour/24.0
	elif wanted>=0:
		# Whole days, so the hour stays true.
		ahead = roundf(fposmod(wanted-moon_at(Time.get_unix_time_from_system()),MONTH))*DAY
	advance()
	if month>=0:
		go_to(month)

func advance():
	if running:
		var now := Time.get_unix_time_from_system()+ahead
		hour = at(now)
		moon = moon_at(now)
		day = day_at(now)

# Keep time with another machine's clock, which has just said what hour it is and
# how old the moon (0.58). The moon's age has the hour in it. Where the two do
# not agree, that clock is being held, and so is this one.
func follow(h: float,age: float):
	var told := fposmod(age,1.0)*24.0
	running = absf(fposmod(h-told+12.0,24.0)-12.0)<.1
	hour = h
	moon = age
	if running:
		# The nearest way round: a second behind is not a month ahead.
		ahead = wrapf(age-moon_at(Time.get_unix_time_from_system()),-MONTH*.5,MONTH*.5)*DAY
		advance()

func skip(hours: float):
	if running:
		ahead += hours/24.0*DAY
		advance()
	else:
		hour = fposmod(hour+hours,24.0)
		moon = fposmod(moon+hours/24.0,MONTH)
		day += hours/24.0

# On to a month of the year (0 the first of spring), this year or next, by
# whole months: the moon and the hour stay put (development, solo only).
func go_to(month: int):
	var on := fposmod(month-month_of(day),SIGNS.size())*MONTH
	if running:
		ahead += on*DAY
		advance()
	else:
		day += on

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
		day += roundf(goal-moon)
		moon = fposmod(goal,MONTH)

static func at(unix: float) -> float:
	return fposmod(unix/DAY,1.0)*24.0

# ------------------------------------------------------------ the year

static func day_at(unix: float) -> float:
	return unix/DAY+FIRST

static func midsummer() -> float:
	return YEAR*.375+CALM/24.0

# How far into the year a day is, 0 to 1, spring first.
static func season_place(when: float) -> float:
	return fposmod(when,YEAR)/YEAR

static func month_of(when: float) -> int:
	return int(fposmod(when,YEAR)/MONTH)

static func season(when: float) -> String:
	return SEASONS[mini(3,int(season_place(when)*4.0))]

# A month by number, or the middle one of a season by name. -1 for neither.
static func month_named(said: String) -> int:
	var quarter := SEASONS.find(said)
	if quarter>=0:
		return floori((quarter+.5)*SIGNS.size()/4.0)
	return posmod(int(said),SIGNS.size()) if said.is_valid_int() else -1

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
