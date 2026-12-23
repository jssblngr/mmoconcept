extends RefCounted

# Simulated smiths for measuring the forge (docs/crafting/forge.md): each only
# sees what is on the screen and answers with the cursor and E. A smith is a
# way of heating and a way of striking.
#
#   var smith = Smiths.new("careful",7)
#   bench.player("Ann",spot,smith.act,.15)

const Forge = preload("res://making/forge.gd")
const CHALK := Forge.CHALK

var way := "careful"
var rng := RandomNumberGenerator.new()
var tuning: Dictionary
var along: Vector2
var facing: Vector2
var pressed := -9.0          # when E was last pressed
var state := -1
var entered := 0.0           # when the bar was last seen to move
var goal := 4.0              # the part of the bar to heat
var old := []                # what a careless eye still thinks it sees
var trips := 0
var finishing := false
var next := 0.0

func _init(way_: String,seeded: int,tuning_: Dictionary):
	way = way_
	rng.seed = seeded
	tuning = tuning_
	slip = 0.0 if way=="master" else .35
	along = Vector2.from_angle(deg_to_rad(tuning.turn))
	facing = Vector2(along.y,-along.x)

func point(place: float,weight: float) -> Vector2:
	var angle := atan((place-Forge.CENTRE)*tuning.piece/tuning.stand)
	return (facing*cos(angle)+along*sin(angle))*(.08+.86*weight)

func act(sees: Dictionary) -> Array:
	if not sees.at_it:
		return [facing*.5,false,true]
	var s: Array = sees.shown
	var now: float = sees.time
	if s.is_empty():
		return [facing*.5,false,false]
	if s[0]!=state:
		state = s[0]
		entered = now
		if state==Forge.FIRE:
			trips += 1
	if way=="hammering":
		return [Vector2.from_angle(now*1.7),false,true]
	if way=="mashing":
		# Hammers at the bar without looking, but knows about the fire.
		if state==Forge.FIRE:
			return [point(4,.6),false,now-entered>5]
		if now-entered>9:
			return [(along if trips<5 else -along),false,true]
		return [point(rng.randf()*8,1.0),false,true]
	var thick: Array = Forge.thickness(s[1])
	var heat: Array = Forge.heats_of(s[1])
	if way=="careless":
		# Looks up once in a second and a half.
		if old.is_empty() or now>next:
			next = now+1.5
			old = [thick,heat]
		thick = old[0]
		heat = old[1]
	if state==Forge.DONE:
		return [facing*.5,false,false]
	if state==Forge.FIRE:
		return fire(thick,heat,now)
	return anvil(thick,heat,s,sees,now)

func tip(thick: Array) -> int:
	for i in range(Forge.PIECES-1,0,-1):
		if thick[i]>.06:
			return i
	return 0

# Which way metal has to go across each gap between pieces: above 0 toward the edge.
func wanted(thick: Array) -> Array:
	var out := []
	var sum := 0.0
	for i in Forge.PIECES:
		sum += thick[i]-CHALK[i]
		out.append(sum)
	return out

func off(thick: Array) -> float:
	return Forge.off(thick)

func press(now: float,gap:=.3) -> bool:
	if now-pressed<gap:
		return false
	pressed = now
	return true

func fire(thick: Array,heat: Array,now: float) -> Array:
	var end := tip(thick)
	var hottest: float = heat.max()
	if way in ["sweeping","hottest"]:
		return [point(end*.5,.6),false,hottest>.9 and press(now)]
	if way=="careless":
		return [point(end*.5,.75),false,hottest>.85 and press(now)]
	if finishing:
		var edge: float = (heat[end]+heat[end-1])*.5
		return [point(end-1,.15),false,edge>.54 and press(now)]
	# Think of the next blows, and heat for those.
	if now-entered<.1 or goal<0:
		goal = plan(thick,heat)
		return [point(4,.3),false,false]
	var ready_: float = heat[clampi(roundi(goal),0,end)]
	return [point(goal+slip*.5,.7 if ready_<.6 else .35),false,(ready_>.88 or hottest>.95 or now-entered>12) and press(now)]

func anvil(thick: Array,heat: Array,s: Array,sees: Dictionary,now: float) -> Array:
	var end := tip(thick)
	if now-entered<.25:
		return [point(4,.3),false,false]
	if finishing:
		return [-along,false,press(now)]
	match way:
		"sweeping","hottest":
			var place := float(end)
			if way=="sweeping":
				place = fposmod((now-entered)*1.1,end+1.0)
			else:
				for i in end:
					if heat[i]>heat[roundi(place)]:
						place = i
			if heat.max()<.42:
				if trips>=4:
					finishing = true
				return [along,false,press(now)]
			return [point(place,1.0),false,press(now)]
		"greedy","careless":
			# Whatever stands farthest above the line, as hard as it goes.
			var best := 0
			for i in end+1:
				if thick[i]-CHALK[i]>thick[best]-CHALK[best]:
					best = i
			if heat[best]<(.42 if way=="greedy" else .30):
				if trips>=(4 if way=="greedy" else 5) or off(thick)<.8:
					if way=="greedy":
						finishing = true
						return [along,false,press(now)]
					return [-along,false,press(now)]
				return [along,false,press(now)]
			var wild := rng.randf_range(-.9,.9) if way=="careless" else 0.0
			return [point(best+wild,1.0),false,press(now)]
	# Careful: the best of the blows a person would think of, struck with a
	# person's hand. It ends when nothing in it is worth another heat.
	var far := cost(thick)
	if far<.9 or trips>=6:
		finishing = true
	if finishing:
		var edge: float = (heat[end]+heat[end-1])*.5
		return [along,false,press(now)] if edge<.40 or edge>.72 else [-along,false,press(now)]
	if now<next:
		return [aimed,false,false]
	var best := think(thick,heat)
	if best[0]<(.045 if trips<4 else .03):
		goal = -1
		if trips>=3 and plan_gain(thick,heat)<.10:
			finishing = true
		return [along,false,press(now)]
	aimed = point(best[1]+rng.randf_range(-slip,slip),clampf(best[2]+rng.randf_range(-slip,slip)*.3,0,1))
	next = now+lerpf(tuning.tap_rest,tuning.blow_rest,best[2])+.05
	pressed = now
	return [aimed,false,true]

var aimed := Vector2.ZERO
var slip := .35
var mind_: Forge

# What a head still asks for: how far off the line, and how far metal has to go.
func cost(thick: Array) -> float:
	var sum := off(thick)
	for v in wanted(thick):
		sum += absf(v)*.5
	return sum

func model(thick: Array,heat: Array) -> Forge:
	if not mind_:
		mind_ = Forge.new()
		mind_.tuning = tuning
	mind_.thick = thick.duplicate()
	mind_.heat = heat.duplicate()
	mind_.flaw = thick.map(func(_v): return 0.0)
	return mind_

# The best next blow: [what it gains, place, weight].
func think(thick: Array,heat: Array) -> Array:
	var from := cost(thick)
	var best := [0.0,0.0,0.0]
	for i in tip(thick)+1:
		if heat[i]<.40:
			continue
		for weight in [.25,.6,.8,1.0]:
			var m := model(thick,heat)
			m.hit(i,weight)
			var gain := from-cost(m.thick)
			if gain>best[0]:
				best = [gain,i,weight]
	return best

# Where to lay it in the fire, by what could be done with it afterwards.
func plan(thick: Array,heat: Array) -> float:
	var best := -1.0
	var where := 4.0
	for i in range(1,tip(thick)+1):
		var gain := worth(thick,heat,i)
		if gain>best:
			best = gain
			where = i
	return where

func plan_gain(thick: Array,heat: Array) -> float:
	return worth(thick,heat,plan(thick,heat))

func worth(thick: Array,heat: Array,heart: float) -> float:
	var m := model(thick,heat)
	m.draught = .5
	for k in 24:
		m.soak(.25,heart)
		if m.heat[roundi(heart)]>.88:
			break
	thick = m.thick
	heat = m.heat
	var sum := 0.0
	for k in 3:
		var b := think(thick,heat)
		if b[0]<=0:
			break
		sum += b[0]
		m = model(thick,heat)
		m.hit(b[1],b[2])
		thick = m.thick.duplicate()
		heat = m.heat.duplicate()
	return sum
