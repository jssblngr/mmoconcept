extends RefCounted

# Where and when lightning strikes in a thunderstorm (0.59.2). Client only, and
# it harms nobody. The server says how thundery it is (weather.gd thunder) and
# nothing else: every strike follows from the shared clock, so people standing
# together see the same flash and hear it at the same moment.
#
# Flashing light can bring on a seizure in some people. So a flash is one soft
# swell, never a flicker, and two are never less than APART seconds from each
# other. System has a switch that leaves only the sound. Keep it so:
# tests/weather.gd counts them.
const EVERY := 11.0          # seconds: at most one strike begins in each
const EARLY := .5            # of them, the part in which it may come
const APART := EVERY*(1.0-EARLY)
const REST := 5.0           # and none is shown sooner than this, whatever the clock does
const OFTEN := .62           # how many of them have one, at the height of it
const SPAN := 3000.0         # metres after which the strikes repeat, so one is always about
const SOUND := 343.0         # metres a second
const CLOSEST := 90.0        # nobody is struck, or nearly
const SWELLS := .11          # seconds a flash takes to come
const FADES := .34           # and to go to a third

# The nth stretch of the world's time, the same draw for everyone.
static func draw(n: int,kind: int) -> float:
	var x := (n*0x9E3779B1)^(kind*0xC2B2AE3D)
	x = (x^(x>>32))&0xFFFFFFFF
	for turn in 2:
		x = ((x^(x>>16))*0x45D9F3B)&0xFFFFFFFF
	return (x^(x>>16))/4294967296.0

static func stretch(seconds: float) -> int:
	return floori(seconds/EVERY)

static func strikes_at(n: int) -> float:
	return (n+draw(n,1)*EARLY)*EVERY

static func strikes(n: int,thunder: float) -> bool:
	return draw(n,2)<thunder*OFTEN

# How far off the nearest of them is from somebody at p.
static func metres(n: int,p: Vector2) -> float:
	var by := Vector2(draw(n,3),draw(n,4))*SPAN-p
	by = Vector2(fposmod(by.x+SPAN*.5,SPAN),fposmod(by.y+SPAN*.5,SPAN))-Vector2.ONE*SPAN*.5
	return maxf(by.length(),CLOSEST)

static func delay(far: float) -> float:
	return far/SOUND

# 0 to 1, by its age in seconds and how far off it is.
static func glow(age: float,far: float) -> float:
	if age<0.0 or age>3.0:
		return 0.0
	var swell := smoothstep(0.0,SWELLS,age)*exp(-maxf(age-SWELLS,0.0)/FADES)
	return swell*lerpf(1.0,.38,smoothstep(200.0,2000.0,far))*(1.0-smoothstep(1.6,3.0,age))
