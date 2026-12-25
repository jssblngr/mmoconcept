# Whether knowing what lies on each plot of ground (motion.gd plots) ever changes
# where a step ends. Two walkers take the same steps from the same places: one
# knows the plots, the other asks after everything at every step, as all did
# before. They must agree to the last bit. The places are the awkward ones: every
# doorway, way, gate, house, bridge, stair and font, the shores, and a
# scattering of dens, with and without snow and ice.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/plots.gd
# Parts to run side by side: -- summer, -- winter, -- spring (snow on the heights).
extends SceneTree

const Motion = preload("res://motion.gd")
const Weather = preload("res://weather.gd")
const Clock = preload("res://clock.gd")
const DT := 1.0/60
const STEPS := 240
var failures := 0
var walks := 0
var steps := 0
var quick := 0
var dice := RandomNumberGenerator.new()
var pair := []

func _initialize():
	var args := OS.get_cmdline_user_args()
	for season in ["summer","winter","spring"]:
		if args.is_empty() or season in args:
			walk_about(season)
	print("Plots: %d walks, %d steps, %.0f in 100 where nothing had to be asked. Failures %d" % [walks,steps,100.0*quick/maxi(1,steps),failures])
	quit(1 if failures or steps==0 else 0)

func places(map) -> Array:
	var out := []
	for s in map.seams:
		out.append_array([s.at,s.at-s["in"]*2])
	for w in map.ways:
		out.append_array([w.a,w.b,(w.a+w.b)*.5])
	for g in map.gates:
		out.append_array([g.at-g.along*2,g.at+g.along*2])
	for f in map.fonts:
		out.append(f.at+Vector2(0,-2))
	for a in map.arrivals:
		out.append(a.at)
	for t in map.targets:
		out.append(t.at)
	# The houses, bridges and stairs of the chunks about these.
	var near := {}
	for p in out.duplicate():
		near[map.key_at(p)] = true
	for key in near:
		var tile = map.ensure_chunk(key)
		if not tile:
			continue
		for plan in tile.buildings:
			out.append_array([plan.bounds.get_center(),plan.bounds.position-Vector2.ONE,plan.bounds.end+Vector2(.5,-1)])
		for which in ["decks","ramps"]:
			for d in tile.data.get(which,[]):
				out.append_array([Vector2(d[0],d[1]),Vector2(d[0],d[1])+Vector2(d[4],d[5])*d[7]])
	for i in range(0,map.dens.size(),23):
		out.append(map.dens[i].at)
	for id in map.residents:
		out.append(map.residents[id].at)
	return out

func walk_about(season: String):
	var knows := Motion.new()
	knows.index_map()
	var weather := Weather.new()
	var clock := Clock.new()
	clock.start(["hour=13","month=january" if season=="winter" else "month=april" if season=="spring" else "month=july"])
	weather.start(clock,["snow=60","cold=12"] if season=="winter" else ["snow=25"] if season=="spring" else [],3)
	knows.weather = weather
	print("%s: snow lies from %.1f degrees on" % [season,weather.least()])
	# Somebody stands about, and something has been set down, here and there.
	var asks := Motion.new()
	asks.share_map(knows)
	asks.plots = {}
	pair = [knows,asks]
	dice.seed = 77
	for spot in places(knows.map):
		for go in 3:
			# How they come by it, what they know and which floor they are on.
			var known := {}
			if go==1:
				for way in knows.map.ways:
					known[way.name] = true
				for gate in knows.map.gates:
					known["gate "+gate.gate] = true
			var start: Vector2 = spot+Vector2(dice.randf_range(-3,3),dice.randf_range(-3,3))
			var level := 0
			var plan = knows.map.building_at(start)
			if plan and go==2:
				level = plan.walls.keys()[dice.randi()%plan.walls.size()]
			knows.bodies.clear()
			knows.bodies.append(Vector3(start.x+2,start.y,.5))
			if go==0:
				for site in knows.map.SITES:
					knows.map.open_sites[site] = true
			else:
				knows.map.open_sites.clear()
			for m in [knows,asks]:
				m.point = start
				m.storey = level
				m.velocity = Vector2.ZERO
				m.passes = known
				m.crossed = false
			walk(season,go)

func walk(season: String,go: int):
	walks += 1
	var heading := Vector2.from_angle(dice.randf()*TAU)
	var beast: Vector2 = pair[0].point
	for i in STEPS:
		if i%40==0:
			heading = Vector2.from_angle(dice.randf()*TAU)*dice.randf_range(.3,1)
		var active := i%97<80
		var tow := Vector2.from_angle(i*.1)*.02 if i%60>50 else Vector2.ZERO
		for m in pair:
			m.step(heading,active,DT)
			m.carry(tow)
		steps += 1
		quick += int(pair[0].marks_at(pair[0].point)==Motion.SEEN)
		var a = pair[0]
		var b = pair[1]
		# And a creature's step from about the same place.
		var next: Vector2 = beast+heading*.08
		var one: Vector2 = a.constrain(beast,next,false)
		var other: Vector2 = b.constrain(beast,next,false)
		if a.point!=b.point or a.velocity!=b.velocity or a.storey!=b.storey or a.crossed!=b.crossed or one!=other or a.grade(a.point,heading,a.storey)!=b.grade(a.point,heading,a.storey):
			failures += 1
			if failures<8:
				printerr("FAIL %s, go %d, step %d: %s on %d and %s on %d (plot %d), a creature %s and %s" % [season,go,i,a.point,a.storey,b.point,b.storey,a.marks_at(a.point),one,other])
			return
		beast = one

