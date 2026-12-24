extends SceneTree

# 0.59.2: summer thunderstorms and puddles. The server says how thundery it is,
# everybody sees the same strikes, a flash is soft and seldom, and puddles are
# looks and sound only. How they look and sound still needs eyes and ears
# (tests/weather_views.gd with flash= and wet=).
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/thunder.gd
const Thunder = preload("res://thunder.gd")
const Weather = preload("res://weather.gd")
const Clock = preload("res://clock.gd")
const Skies = preload("res://skies.gd")
const Daylight = preload("res://daylight.gd")
const Protocol = preload("res://protocol.gd")
const Soundscape = preload("res://audio/soundscape.gd")
const DT := 1.0/60
const ROAD := Vector2(1440,3876)
var failures := 0
var scene: Node

func check(ok: bool,what: String):
	if not ok:
		failures += 1
		push_error("FAIL "+what)

func _initialize():
	run.call_deferred()

func run():
	when()
	told()
	strikes()
	gentle()
	light()
	sums()
	Soundscape.force = true
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.set_process(false)
	scene.set_physics_process(false)
	seen_and_heard()
	puddles()
	underfoot()
	scene.queue_free()
	await process_frame
	print("Thunder failures ",failures)
	quit(1 if failures else 0)

# Which storms have it: some of summer's, and no others.
func when():
	var storms := 0
	var loud := 0
	var hours := 0
	for number in range(1,41):
		var w := Weather.new()
		w.number = number
		for slot in int(Clock.YEAR/Weather.SLOT):
			var storm := w.storm_in(slot)
			if storm.is_empty():
				continue
			var summer := Clock.season(storm.begins)=="summer"
			storms += int(summer)
			loud += int(storm.thunder)
			check(summer or not storm.thunder,"no thunder but in summer")
			if storm.thunder:
				for h in int(storm.lasts*24):
					var now := w.sky(storm.begins+h/24.0)
					hours += int(now.thunder>.3)
					check(now.thunder==0 or now.fall>0,"nor without rain")
	check(loud>storms*.2 and loud<storms*.7,"some of its storms, not all: %d of %d" % [loud,storms])
	print("In 40 summers %d storms, %d with thunder, %.1f hours of it in each" % [storms,loud,float(hours)/loud])

func told():
	var clock := Clock.new()
	clock.start(["hour=15","season=summer"])
	var w := Weather.new()
	w.start(clock,["weather=thunder"])
	check(w.thunder==1.0 and w.fall>.7,"a thunderstorm can be held to try it")
	check("thunder" in w.describe(),"and the server's window says so")
	var theirs := Weather.new()
	check(Protocol.read_weather(Protocol.weather_bytes(w),theirs) and theirs.thunder==1.0,"clients are told how thundery it is")
	w.held = "storm"
	w.follow(clock)
	check(w.thunder==0.0,"a plain storm has none")

func strikes():
	var last := -INF
	var many := 0
	var nearest := INF
	var furthest := 0.0
	var least := INF
	var p := Vector2(1474,3978)
	for n in range(163460000,163480000):
		if not Thunder.strikes(n,1.0):
			continue
		var at := Thunder.strikes_at(n)
		check(Thunder.stretch(at)==n,"each in its own stretch")
		least = minf(least,at-last)
		last = at
		many += 1
		var far := Thunder.metres(n,p)
		nearest = minf(nearest,far)
		furthest = maxf(furthest,far)
		check(absf(far-Thunder.metres(n,p+Vector2(6,0)))<=6.01,"two people together are as far from it")
	check(least>=Thunder.APART-.001 and least>=5.0,"never two within five seconds (%.2f)" % least)
	check(absf(many/20000.0-Thunder.OFTEN)<.02,"as often as it should")
	check(nearest>=Thunder.CLOSEST and furthest<=Thunder.SPAN*.7072,"never upon somebody and never out of hearing (%d to %d m)" % [nearest,furthest])
	check(not range(1000).any(func(n): return Thunder.strikes(n,0.0)),"none without thunder")
	check(absf(Thunder.delay(686)-2.0)<.001,"thunder takes three seconds to a kilometre")

# One swell and one fading: nothing that flickers. In no second does the light
# turn more than twice, where three full flashes are held to be the danger.
func gentle():
	for far in [90.0,900.0,2100.0]:
		var turns := 0
		var before := 0.0
		var rising := true
		var most := 0.0
		var peak := 0.0
		for i in 240:
			var now := Thunder.glow(i*DT,far)
			most = maxf(most,now-before)
			if rising!=(now>=before) and now>0:
				turns += 1
				rising = not rising
			peak = maxf(peak,now)
			before = now
		check(turns==1,"up once and down once from %d m" % far)
		check(peak<=1.0 and most<.3,"and not all in one frame (%.2f)" % most)
	check(Thunder.glow(Thunder.SWELLS,2000)<Thunder.glow(Thunder.SWELLS,200)*.5,"a far one is fainter")
	check(Thunder.glow(3.1,200)==0 and Thunder.glow(-1,200)==0,"and it ends")

func light():
	var dark := Daylight.under(0,0)
	var lit := Daylight.struck(Daylight.under(0,0),1.0)
	check(lit.energy>dark.energy+.2 and lit.energy<Daylight.under(12,14).energy*.5 and lit.fill_energy>dark.fill_energy,"it lights the night, and not like day")
	check(Daylight.struck(Daylight.under(0,0),0.0)==dark,"and nothing is changed without one")
	var room := Daylight.inside(Daylight.struck(Daylight.under(0,0),1.0),1.0)
	var quiet := Daylight.inside(Daylight.under(0,0),1.0)
	check(room.energy>quiet.energy+.2 and room.fill_energy<=Daylight.ROOFED[4],"in a house it comes by the windows")
	check(Daylight.beneath(Daylight.struck(Daylight.under(0,0),1.0),1.0).energy==0,"and under rock not at all")

# Drawn and walked in by the same sums.
func sums():
	var text := FileAccess.get_file_as_string("res://art/weather.gdshaderinc")
	for line in ["p = vec2(xz.x * .82 + xz.y * .57, xz.y * .82 - xz.x * .57)","cloud_noise(p / 2.9) * .52 + cloud_noise(p / 1.3 + 31.) * .20 + cloud_noise(p / 26. + 7.) * .28","mix(.84, .635, pow(clamp(wet_ * 1.06 - .06, 0., 1.), .6))"]:
		check(line in text,"the shader still has: "+line)
	var q := Vector2(1000*.82-3000*.57,-3000*.82-1000*.57)
	check(absf(Skies.puddle_bed(Vector2(1000,3000))-(Skies.noise(q/2.9)*.52+Skies.noise(q/1.3+Vector2(31,31))*.20+Skies.noise(q/26.0+Vector2(7,7))*.28))<1e-6,"and so has skies.gd")
	var before := INF
	for wet in [0.0,.1,.25,.5,.75,1.0]:
		check(Skies.puddle_edge(wet)<=before,"the wetter the more")
		before = Skies.puddle_edge(wet)
	check(absf(Skies.puddle_edge(0)-.84)<1e-6 and absf(Skies.puddle_edge(1)-.635)<1e-6,"between the same marks")

func hold(which: String):
	scene.clock.running = false
	# Always the same day, or the strikes would differ with the real date.
	scene.clock.day = Clock.YEAR*80+Clock.YEAR*.3+.6
	scene.clock.hour = fposmod(scene.clock.day,1.0)*24.0
	scene.weather.start(scene.clock,["weather="+which])
	scene.weather.soak()
	scene.skies._begun = false
	scene.skies._bolt.age = INF
	scene.skies._claps.clear()
	scene.skies.advance(.01)

func place(p: Vector2):
	scene.motion.ensure_at(p)
	scene.motion.point = p
	scene.motion.storey = 0
	scene.stream.update(p,false)

func seen_and_heard():
	var skies = scene.skies
	place(ROAD)
	hold("thunder")
	var ear = scene.get_node("Soundscape")
	var flashes := 0
	var was := 0.0
	var due := []
	var claps := 0
	for i in 60*240:
		skies.advance(DT)
		if skies.flash>0 and was==0:
			flashes += 1
			due.append(i*DT+Thunder.delay(skies._bolt.far))
		was = skies.flash
		var before: int = ear.trace.size()
		ear.thunder()
		for said in ear.trace.slice(before):
			check(said[1] in ["thunder_near","thunder_far"],"it thunders")
			check(due.any(func(at): return absf(at-i*DT)<.05),"when the sound has had time to come")
			claps += 1
	check(flashes>=8 and flashes<=22,"four minutes of it: %d flashes" % flashes)
	check(claps>=flashes-1 and claps<=flashes,"and as many claps: %d" % claps)
	# However the clock is put right or moved on, no two come close together.
	var since := INF
	var closest := INF
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	was = 0.0
	for i in 60*120:
		if i%20==0:
			skies._seconds += rng.randf_range(-6,6)
		skies.advance(DT)
		since += DT
		if skies.flash>0 and was==0:
			closest = minf(closest,since)
			since = 0.0
		was = skies.flash
	check(closest>=Thunder.REST-.05 and closest<INF,"never two within five seconds, even with the clock moved about (%.2f)" % closest)
	hold("thunder")
	# For whoever turned the flashes off there is only the sound.
	scene.set_lightning(false)
	claps = 0
	var bright := 0.0
	for i in 60*90:
		skies.advance(DT)
		bright = maxf(bright,skies.flash)
		claps += skies.claps().size()
	check(bright==0 and claps>0,"switched off it still thunders and never flashes")
	scene.set_lightning(true)
	hold("thunder")
	skies._bolt = {"age":Thunder.SWELLS,"far":100.0}
	skies.lightning(0.0,ROAD)
	check(skies.flash>.9,"a near one is seen")
	scene.motion.storey = -1
	skies.lightning(0.0,ROAD)
	check(skies.flash==0,"but not in a cellar")
	scene.motion.storey = 0
	hold("storm")
	bright = 0.0
	for i in 60*60:
		skies.advance(DT)
		bright = maxf(bright,skies.flash)
	check(bright==0,"an ordinary storm has no lightning")
	hold("thunder")
	skies._bolt = {"age":.1,"far":100.0}
	skies.calm()
	check(skies.flash==0 and skies.claps().is_empty(),"nor has the sea on the way over")

func share(from: Vector2,test: Callable) -> Vector2:
	var all := 0
	var wet := 0
	for x in 60:
		for y in 60:
			var p := from+Vector2(x-30,y-30)*.8
			if test.call(p):
				all += 1
				wet += int(scene.skies.puddle_at(p)>0)
	return Vector2(wet,all)

func puddles():
	var skies = scene.skies
	var map = scene.motion.map
	place(ROAD)
	hold("storm")
	check(skies.wet>.95,"a storm soaks the ground")
	var road := share(ROAD,func(p): return map.kind_at(p)==1)
	var turf := share(ROAD,func(p): return map.kind_at(p)==0)
	check(road.x>road.y*.03 and road.x<road.y*.35,"some of the road is puddles: %d of %d" % [road.x,road.y])
	check(turf.x/turf.y<road.x/road.y*.6,"and less of the turf: %d of %d" % [turf.x,turf.y])
	skies.wet = .4
	var less := share(ROAD,func(p): return map.kind_at(p)==1)
	check(less.x<road.x and less.x>0,"they shrink as it dries: %d" % less.x)
	skies.wet = .05
	check(share(ROAD,func(p): return true).x==0,"and are gone")
	skies.wet = 1.0
	for roof in [Vector2(1474,3978),Vector2(1451,3944),Vector2(1424,3982)]:
		place(roof)
		check(share(roof,func(p): return map.roofed(p) or map.building_at(p)!=null).x==0,"none under a roof at %s" % roof)
	check(share(Vector2(1250,3950),func(p): return map.kind_at(p) in [3,4,5,6]).x==0,"nor on sand, water, rock or boards")

func underfoot():
	var skies = scene.skies
	var motion = scene.motion
	place(ROAD)
	hold("storm")
	var spot := Vector2.INF
	for x in 200:
		for y in 40:
			var p := ROAD+Vector2(x-100,y-20)*.4
			if skies.puddle_at(p)>.9 and motion.clear_spot(p,0):
				spot = p
				break
		if spot.is_finite():
			break
	check(spot.is_finite(),"there is one to step in")
	check(scene.get_node("Soundscape").surface(spot)=="wet" and scene.get_node("Soundscape").library.has("step_wet"),"it splashes")
	check(motion.footing(spot,Vector2.RIGHT,0.0,0).is_empty(),"and slows nobody")
	var before: int = skies._ring
	skies._strides.clear()
	for i in 4:
		skies.tread("me",spot+Vector2((i%2)*.9-.45,0),0,.34,false)
	check(skies._ring>before,"with rings to see")
	skies.wet = 0.0
	check(scene.get_node("Soundscape").surface(spot)!="wet","but not when it is dry")
