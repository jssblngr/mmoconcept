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
	if way=="middling":
		return muddle(s,now)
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
	if way in ["sweeping","hottest","ramming"]:
		return [point(1.5 if way=="ramming" else end*.5,.6),false,hottest>.9 and press(now)]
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
		"ramming":
			if heat.max()<.5:
				finishing = trips>=5
				return [along,false,press(now)]
			return [point(end+1.4,1.0),false,press(now)]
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
	for i in tip(thick)+2:
		if i<=tip(thick) and heat[i]<.40:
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

# ---------------------------------------------------------------- the middling

# A person with the right idea and ordinary hands. They see everything half a
# second late, miss by a thumb's width now and then, hit too hard or too soft,
# and once a heat look away from the fire. They never try a blow out in their
# head as the careful one does: they strike what stands above the chalk. That
# metal runs to the brighter side they only know once they have seen it happen,
# or been told so by the last line about a head. Keep one for several bars.
const LATE := .5
var frames := []             # [when, shown]: what the eyes are still taking in
var knows := false
var fixed := false           # neither learns nor forgets, to compare
var noticed := 0             # times they saw it run to the brighter side
var watching := []           # the bar as it was before the blow just struck
var away := 9.0              # when they look away, seconds into the heat
var bars := 0
var sat := 0.0               # how long they mean to look at a finished head
var wary := 0                # what the last quench taught: 1 warm it more, -1 less
var warming := false         # the last heat, for the edge alone
var shortens := false        # knows that a blow on the end swells the bright part
var struck := 0              # blows this heat
var idle_heats := 0          # heats in which nothing was found to strike

var ears := []               # their log (bench.player().log)
var read := 0
var content := false         # told there is little left to do

# Whatever is written, they read.
func heard(line: String):
	if fixed:
		return
	if "runs that way" in line or "side bright" in line or "it swells" in line:
		knows = true
	content = content or "little to put right" in line
	if "strike the end" in line:
		shortens = true
	if "went in too cold" in line:
		wary = 1
	if "went in too hot" in line:
		wary = -1

func muddle(s: Array,now: float) -> Array:
	while read<ears.size():
		heard(ears[read])
		read += 1
	frames.append([now,s])
	while frames.size()>1 and frames[1][0]<=now-LATE:
		frames.pop_front()
	s = frames[0][1]
	var thick: Array = Forge.thickness(s[1])
	var heat: Array = Forge.heats_of(s[1])
	if s[0]!=state:
		state = s[0]
		entered = now
		struck = 0
		if state==Forge.FIRE:
			trips += 1
			away = rng.randf_range(1.0,4.5)
			goal = lay(thick)
		elif state==Forge.DONE:
			bars += 1
			trips = 0
			warming = false
			content = false
			idle_heats = 0
			watching = []
			sat = rng.randf_range(3,6)
	if state==Forge.DONE:
		return [facing*.5,false,now-entered>sat and press(now,1.0)]
	if state==Forge.FIRE:
		return tend(thick,heat,now)
	return beat(thick,heat,s,now)

# Where there is too much, and which way it should go: [piece, how much over, way].
func bump(thick: Array,heat: Array,least: float) -> Array:
	var flow := wanted(thick)
	var best := [-1,.09,0]
	for i in tip(thick)+1:
		var over: float = thick[i]-CHALK[i]
		if knows and least>0 and over<.4 and i>0 and i<Forge.PIECES-2:
			# It would run the wrong way: leave it for another heat.
			var beyond: float = heat[i+1] if thick[i+1]>.05 else heat[i]
			if (beyond-heat[i-1])*signf(flow[i])<-.08:
				continue
		if over>best[1] and heat[i]>least:
			best = [i,over,1 if flow[i]>=0 else -1]
	return best

# The part to heat: where they mean to strike, and once they know better, the
# side of it the metal should run to.
func lay(thick: Array) -> float:
	var end := tip(thick)
	if warming:
		return end-.5
	if short_of(thick):
		return 1.5
	var b := bump(thick,thick.map(func(_v): return 1.0),0)
	if b[0]<0:
		return end*.5
	return clampf(b[0]+(b[2]*1.3 if knows else 0.0),0,end)

# Too little in the eye, or too much past the chalk, and they know what to do about it.
func short_of(thick: Array) -> bool:
	var lacks := 0.0
	for i in 4:
		lacks += CHALK[i]-thick[i]
	return shortens and (lacks>.35 or lacks>.05 and thick[9]+thick[10]>.10)

func tend(thick: Array,heat: Array,now: float) -> Array:
	var t := now-entered
	var end := tip(thick)
	var there: float = heat[clampi(roundi(goal),0,end)]
	if t>away and t<away+1.0:
		return [aimed,false,false]
	aimed = point(goal,.55 if there<.6 else .3)
	var ready_ := there>.80
	if warming:
		ready_ = (heat[end]+heat[end-1])*.5>(.40 if wary<0 else .50)
	return [aimed,false,ready_ and press(now,1.6)]

func beat(thick: Array,heat: Array,s: Array,now: float) -> Array:
	var end := tip(thick)
	if watching:
		if now-watching[0]>LATE+.45:
			notice(watching,thick)
			watching = []
	if now-entered<.4 or now<next:
		return [aimed,false,false]
	if warming:
		return [-along,false,press(now,1.6)]
	# A seam they were told about, while it is bright enough to close.
	for i in end+1:
		if s[4]&(1<<i) and heat[i]>.82:
			return swing(i,.6,now,thick,heat)
	if short_of(thick) and maxf(heat[1],heat[2])>.60 and struck<12:
		return swing(end+1.4,.85,now,thick,heat)
	var b := bump(thick,heat,.50)
	if b[0]>=0 and (struck<12):
		return swing(b[0],clampf(.45+b[1]*1.0,.45,1),now,thick,heat)
	# Nothing hot stands high. Smooth the worst step if it still glows.
	var step_ := 0.0
	var where := 0
	for i in range(1,end):
		var rough: float = absf(thick[i]-CHALK[i]-thick[i+1]+CHALK[i+1])
		if rough>step_ and minf(heat[i],heat[i+1])>.42:
			step_ = rough
			where = i
	if step_>.17 and struck<12:
		return swing(where+.5,.22,now,thick,heat)
	if struck==0:
		idle_heats += 1
	var left := bump(thick,thick.map(func(_v): return 1.0),0)
	if short_of(thick):
		left[1] = .3
	if content or left[1]<.14 or idle_heats>=2 or trips>=7:
		# Good enough, or as good as it is going to get.
		var edge: float = (heat[end]+heat[end-1])*.5
		if bars>0 and wary!=0 and (edge<.40 or edge>.70) or edge<.30:
			warming = true
			return [along,false,press(now,1.6)]
		return [-along,false,press(now,1.6)]
	return [along,false,press(now,1.6)]

func swing(place: float,weight: float,now: float,thick: Array,heat: Array) -> Array:
	# Now and then a thumb's width out: a bit more than one piece.
	var miss := rng.randf_range(-.3,.3) if rng.randf()<.8 else (1.1 if rng.randf()<.5 else -1.1)
	weight = clampf(weight+rng.randf_range(-.18,.18),0,1)
	# The hand moves first and the hammer falls when the eye says it is there.
	aimed = point(place+miss,weight)
	next = now+LATE+lerpf(tuning.tap_rest,tuning.blow_rest,weight)
	pressed = now
	struck += 1
	if weight>.5:
		watching = [now,place+miss,thick,heat]
	return [aimed,false,true]

# Did it go to the brighter side? Only a difference anybody would see counts.
func notice(before: Array,thick: Array):
	if fixed:
		return
	var i := clampi(roundi(before[1]),0,Forge.PIECES-1)
	if i<1 or i>Forge.PIECES-3:
		return
	var a: float = thick[i-1]-before[2][i-1]
	var b: float = thick[i+1]-before[2][i+1]
	var brighter: float = before[3][i+1]-before[3][i-1] if before[2][i+1]>.05 else 0.0
	if absf(brighter)>.15 and absf(b-a)>.05 and signf(b-a)==signf(brighter):
		noticed += 1
		knows = knows or noticed>=3
