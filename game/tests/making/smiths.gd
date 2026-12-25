extends RefCounted

# Simulated smiths for measuring the forge (docs/crafting/forge.md): each only
# sees what is on the screen and answers with the cursor and E.
#
#   looks     warms what stands above the chalk, waits for yellow and strikes there
#   newcomer  the same idea with slow eyes and an unsteady hand
#   steady    never looks at the shape: warms the middle, strikes up and down the bar
#   mashing   E all the time, with the cursor on the middle of the bar
#   wild      E all the time, with the cursor going round
#
#   var smith = Smiths.new("looks",7,tuning)
#   bench.player("Ann",spot,smith.act,.15)

const Forge = preload("res://making/forge.gd")

var way := "looks"
var rng := RandomNumberGenerator.new()
var tuning: Dictionary
var along: Vector2
var facing: Vector2
var pressed := -9.0          # when E was last pressed
var state := -1
var entered := 0.0           # when the bar was last seen to move
var goal := 4.0              # the part of the bar to heat
var aimed := Vector2.ZERO
var frames := []             # [when, shown]: what slow eyes are still taking in
var ears := []               # their log (bench.player().log)
var heard := 0               # lines of it before this bar

func _init(way_: String,seeded: int,tuning_: Dictionary):
	way = way_
	rng.seed = seeded
	tuning = tuning_
	along = Vector2.from_angle(deg_to_rad(tuning.turn))
	facing = Vector2(along.y,-along.x)

func point(place: float,weight: float) -> Vector2:
	var angle := atan((place-Forge.CENTRE)*tuning.piece/tuning.stand)
	return (facing*cos(angle)+along*sin(angle))*(.08+.86*weight)

func press(now: float,gap: float) -> bool:
	if now-pressed<gap:
		return false
	pressed = now
	return true

func act(sees: Dictionary) -> Array:
	var now: float = sees.time
	if not sees.at_it:
		return [facing*.5,false,press(now,.5)]
	var s: Array = sees.shown
	if s.is_empty():
		return [facing*.5,false,false]
	if way=="wild":
		return [Vector2.from_angle(now*1.7),false,true]
	if way=="newcomer":
		frames.append([now,s])
		while frames.size()>1 and frames[1][0]<=now-.5:
			frames.pop_front()
		s = frames[0][1]
	var thick: Array = Forge.thickness(s[1])
	var heat: Array = Forge.heats_of(s[1])
	if s[0]!=state:
		state = s[0]
		entered = now
		if state==Forge.FIRE:
			goal = 4.0 if way in ["steady","mashing"] else high(thick)
	if state==Forge.DONE:
		heard = ears.size()
		return [facing*.5,false,now-entered>3.0 and press(now,1.0)]
	if state==Forge.FIRE:
		return [point(goal,.5),false,press(now,.2) if way=="mashing" else heat.max()>.85 and press(now,1.2)]
	# Done when the smith says so, or, without ears, when it looks so.
	if ears.slice(heard).any(func(l): return "axe head" in l) or not ears and Forge.off(thick)<.45:
		return [-along,false,press(now,1.0)]
	if way=="mashing":
		return [point(4,.8),false,press(now,.2)]
	if heat.max()<tuning.spent:
		return [point(4,.5),false,press(now,1.2)]
	if now-pressed<.95+(.5 if way=="newcomer" else 0.0):
		return [aimed,false,false]
	pressed = now
	if way=="steady":
		aimed = point(fposmod((now-entered)*1.3,7.0),.8)
	else:
		var slip := 1.2 if way=="newcomer" else .3
		aimed = point(high(thick)+rng.randf_range(-slip,slip),clampf(.8+rng.randf_range(-slip,slip)*.25,0,1))
	return [aimed,false,true]

# What stands highest above the chalk.
func high(thick: Array) -> float:
	var best := 0
	for i in Forge.PIECES:
		if thick[i]-Forge.CHALK[i]>thick[best]-Forge.CHALK[best]:
			best = i
	return best
