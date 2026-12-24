extends SceneTree

# 0.59: months and seasons, a sky that turns as a real one does, weather that
# everybody shares, and what snow, ice and rain do to whoever walks in them.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/weather.gd
const Clock = preload("res://clock.gd")
const Weather = preload("res://weather.gd")
const Signs = preload("res://star_signs.gd")
const Skies = preload("res://skies.gd")
const Motion = preload("res://motion.gd")
const Encounter = preload("res://encounter.gd")
const World = preload("res://world.gd")
const Protocol = preload("res://protocol.gd")
const Trails = preload("res://trails.gd")
const Ground = preload("res://world/ground.gd")
const Daylight = preload("res://daylight.gd")
const DT := 1.0/60
# Places by what they are for.
const TOWN := Vector2(1438.5,3934.5)       # Pebblewick
const CEDAR := Vector2(3860,6712)          # Cedarhearth
const MOOR := Vector2(3900,6640)           # open heath beside it
const ICE := Vector2(5400,6100)            # out on Lake Talon Bend, where it is still
const CROSSWIND := 8.4                     # how much colder it is there
const SUM := 1902970673                    # of the numbers the sky is made from
var failures := 0

func check(ok: bool,what: String):
	if not ok:
		failures += 1
		push_error("FAIL "+what)

func _initialize():
	run.call_deferred()

func run():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		printerr("Set XDG_DATA_HOME to a new /tmp/shared. folder first.")
		quit(2)
		return
	calendar()
	stars()
	loose_stars()
	places()
	years()
	telling()
	shading()
	walking()
	slopes()
	lakes()
	trodden()
	creatures()
	torches()
	shared_play()
	print("Weather failures ",failures)
	quit(1 if failures else 0)

# ------------------------------------------------------------ time

func unix(said: String) -> float:
	return Time.get_unix_time_from_datetime_string(said)

func calendar():
	check(Clock.SIGNS.size()>=4 and Clock.SIGNS.size()%4==0,"the months divide into four seasons")
	check(Clock.YEAR==Clock.MONTH*Clock.SIGNS.size(),"a year is every month once")
	var drawn := 0
	for sign_ in Clock.SIGNS:
		# A month without a figure has no stars and no lines.
		if sign_.stars.is_empty():
			check(sign_.lines.is_empty(),sign_.name+" has no lines without stars")
			continue
		drawn += 1
		var joined := {}
		for line in sign_.lines:
			joined[int(line[0])] = true
			joined[int(line[1])] = true
		check(joined.size()==sign_.stars.size() and joined.keys().max()==sign_.stars.size()-1,sign_.name+" has every star on a line")
		check(sign_.stars.all(func(s): return absf(s[0])<=1 and absf(s[1])<=1 and s[2]>=0 and s[2]<=1),sign_.name+" keeps inside its box")
	check(Signs.drawn().get_surface_count()==(1 if drawn else 0),"only the figures there are get drawn")
	check(Clock.season(0)=="spring" and Clock.season(Clock.YEAR*.3)=="summer" and Clock.season(Clock.YEAR*.6)=="autumn" and Clock.season(Clock.YEAR-1)=="winter","four seasons, spring first")
	# The months keep to the moon for good.
	for n in [0,7,500,9000]:
		var when: float = n*Clock.MONTH*Clock.DAY
		check(absf(fposmod(Clock.day_at(when)+.5,Clock.MONTH)-.5)<.001 and Clock.moon_at(when)<.001,"each month begins with a new moon")
	if Clock.SIGNS.size()==12:
		var first := unix("2026-12-24T09:20:00")
		check(Clock.month_of(Clock.day_at(first+1))==9 and Clock.month_of(Clock.day_at(first-1))==8,"the world's first winter begins at 09:20 UTC on 24 December 2026")
	# Moving the season on leaves the hour and the moon alone.
	var clock := Clock.new()
	clock.start([])
	var hour: float = clock.hour
	var moon: float = clock.moon
	clock.go_to(Clock.month_named("winter"))
	check(Clock.season(clock.day)=="winter" and absf(clock.moon-moon)<.01 and absf(clock.hour-hour)<.01,"to winter by whole months")
	var held := Clock.new()
	held.start(["hour=0","moon=3","season=autumn"])
	check(Clock.season(held.day)=="autumn" and held.hour==0 and held.moon==3,"a held hour takes a season too")

# ------------------------------------------------------------ the stars

func apart(a: Vector3,b: Vector3) -> float:
	return rad_to_deg(a.angle_to(b))

func stars():
	var year := Clock.YEAR
	var months := Clock.SIGNS.size()
	var pole := Vector3(0,sin(deg_to_rad(Signs.LATITUDE)),-cos(deg_to_rad(Signs.LATITUDE)))
	var star := Vector3(.3,-.2,.9).normalized()
	var night := 5000.0
	var then: Vector3 = Signs.turned(night)*star
	check(apart(Signs.turned(night+.37)*(Signs.turned(night).inverse()*pole),pole)<.001,"the pole of the sky stands still")
	# All the way round and a little more in a day; back to the hair in a year.
	var way := apart((Signs.turned(night+1)*star).slide(pole),then.slide(pole))
	check(absf(way-360.0/year)<.01,"a night later at the same hour it is %.3f degrees further on" % (360.0/year))
	check(absf(apart((Signs.turned(night+Clock.MONTH)*star).slide(pole),then.slide(pole))-360.0/months)<.01,"a month later one figure further on")
	for years_ in [1,3,40]:
		check(apart(Signs.turned(night+year*years_)*star,then)<.001,"after %d years it is where it was" % years_)
	var hour_ := apart((Signs.turned(night+1/24.0)*star).slide(pole),then.slide(pole))
	check(absf(hour_-15.0*(1.0+1.0/year))<.01,"15 degrees an hour round the pole, and the year's share")
	# Low in the north they go from west to east, as north of the equator.
	var low: Vector3 = Signs.turned(night).inverse()*Vector3(0,sin(.1),-cos(.1))
	check((Signs.turned(night+.01)*low).x>0,"below the pole the stars go eastward")
	for k in months:
		var first := k*Clock.MONTH+year*7
		var there := Signs.stands(k,first)
		check(there.distance_to(Vector2(Signs.FACES,Signs.HIGH))<.01,"figure %d stands in the usual view at midnight on its first night" % k)
		check((Signs.turned(first)*Signs.fixed(k)*Vector3.UP).y>.98,"and stands upright")
		check(absf(apart((Signs.fixed(k)*Vector3.FORWARD).slide(Signs.turned(0).inverse()*pole),(Signs.fixed((k+1)%months)*Vector3.FORWARD).slide(Signs.turned(0).inverse()*pole))-360.0/months)<.01,"the figures are evenly spaced")
		check(Signs.stands(k,first+2/24.0).x>there.x+15 and Signs.stands(k,first-2/24.0).x<there.x-15,"it comes from the west and goes toward the north")
		check(Signs.stands((k+1)%months,first+(2.0-1.0/12)/24.0).x<-24,"with the next behind it")
	# The same one, every winter, at the same hour.
	var winter := year*.75
	for y in range(1,20):
		check(Signs.stands(months*3/4,winter+y*year).distance_to(Vector2(Signs.FACES,Signs.HIGH))<.01,"one figure always opens the winter")
	check(Signs.plain(0,Clock.NEW,0)>.95 and Signs.plain(12,Clock.NEW,0)==0,"seen at night and not by day")
	check(Signs.plain(0,Clock.NEW,.9)==0,"nor through cloud")
	check(Signs.plain(0,Clock.FULL,0)<.6,"a full moon washes them out")
	# The hour comes with every snapshot and the day only now and then.
	check(absf(Signs.moment(99.9999,.01)-100.0004)<.001 and absf(Signs.moment(100.0001,23.99)-99.9996)<.001 and Signs.moment(50.5,12)==50.5,"midnight never throws the sky back a day")

# The other stars: the same for everybody, for good, and only ever dimmed.
func loose_stars():
	# The numbers every place and brightness come from. If this fails, everybody's
	# sky has changed: only ever do that on purpose.
	var sum := 0
	for n in Signs.STARS*4+1:
		sum = (sum*31+Signs.lot(n))&0xffffffff
	check(sum==SUM,"the same numbers on every computer: %d" % sum)
	var all: Array = Signs.ordinary()
	check(all.size()>6300 and all.size()<6600,"about as many stars as there were: %d" % all.size())
	check(all==Signs.ordinary(),"and the same ones each time")
	var eighths := [0,0,0,0,0,0,0,0]
	var fair := true
	var nearest := 180.0
	var kept := []
	for k in Clock.SIGNS.size():
		for star in Clock.SIGNS[k].stars:
			kept.append(Signs.toward(Signs.fixed(k),Vector2(star[0],star[1])*Signs.WIDE))
	for star in all:
		var way: Vector3 = star[0]
		eighths[int(way.x>0)+2*int(way.y>0)+4*int(way.z>0)] += 1
		fair = fair and way.is_normalized() and star[1]>0 and star[1]<=1 and star[2]<=Signs.KEEP
		for own in kept:
			nearest = minf(nearest,rad_to_deg(acos(clampf(way.dot(own),-1,1))))
	check(fair,"each on the sphere, with a brightness")
	check(eighths.min()>all.size()/8.0*.88 and eighths.max()<all.size()/8.0*1.12,"spread evenly: %s" % [eighths])
	check(nearest>=Signs.NEAR-.01,"none stands on a figure's own star: %.2f degrees" % nearest)
	check(Signs.strewn().surface_get_array_len(0)==all.size()*4,"every one is drawn")
	# Nothing in the drawing may choose between stars: they can only grow dim.
	var drawing := code("res://art/stars.gdshader")
	check(not "speck(" in drawing and not "fract(" in drawing,"no star's place or brightness is left to the graphics chip")
	check(not " step(" in drawing and not "(step(" in drawing and not "if (" in drawing and not "discard" in drawing,"and none goes out by a jump")
	check(not "star" in code("res://art/sky.gdshader").to_lower(),"the sky behind has no stars of its own")
	# Dusk, dawn and the moon come on evenly.
	check(Signs.clearness(0,Clock.NEW)==1 and Signs.clearness(12,Clock.NEW)==0,"clear at a dark midnight, gone at noon")
	check(absf(Signs.clearness(0,Clock.FULL)-Signs.MOONLIT)<.001,"a full moon dims them")
	var jump := 0.0
	for age in range(0,28):
		var last := Signs.clearness(0,age)
		for minute in range(1,1441):
			var now := Signs.clearness(minute/60.0,age+minute/1440.0)
			jump = maxf(jump,absf(now-last))
			last = now
	check(jump<.03,"never by more than a little a minute: %.4f" % jump)

# A shader without its remarks.
func code(path: String) -> String:
	var lines := []
	for line in FileAccess.get_file_as_string(path).split("\n"):
		lines.append(line.get_slice("//",0) if not line.begins_with("#include") else "")
	return "\n".join(lines)

# ------------------------------------------------------------ the land

func places():
	check(Weather.coldness(TOWN,20)==0 and Weather.coldness(Vector2(3090,Weather.BRIDGE),60)==0,"no colder south of Saint Jonn's Bridge, however high")
	var last := 0.0
	for n in range(int(Weather.BRIDGE),10700,40):
		var c := Weather.coldness(Vector2(3000,n),20)
		check(c>=last,"colder all the way north")
		last = c
	check(Weather.coldness(MOOR,60)>Weather.coldness(MOOR,20)+2,"and colder on the hills")
	# What is drawn is what is walked on: the shaders carry the same numbers.
	var shader := FileAccess.get_file_as_string("res://art/weather.gdshaderinc")
	for column in 2:
		var row := shader.get_slice("const float COLDER_%s[7] = float[7](" % ["N","C"][column],1).get_slice(")",0).split_floats(",")
		for i in Weather.COLDER.size():
			check(absf(row[i]-Weather.COLDER[i][column])<.001,"the shader's coldness is the world's")
	# Whatever adds its light to what is behind it lays its own haze, or in driving
	# snow its clear parts show: a campfire was once a white square.
	for folder in ["res://art","res://world","res://making","res://voyage"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gdshader"):
				var said := FileAccess.get_file_as_string(folder+"/"+file)
				if "blend_add" in said or "blend_premul_alpha" in said:
					check("fog_disabled" in said or "FOG = misted(" in said,file+" lays its own haze")
	check("max(high_ - 20., 0.) / 14." in shader and Weather.LOW==20 and is_equal_approx(Weather.LAPSE,1/14.0),"and its hills")

# Winters over a dozen years, by three worlds. The bounds are wide: they hold
# the shape the creator asked for, not the tuning.
func years():
	var lying := []           # days of snow at Cedarhearth, each winter
	var spells := []
	var clock := Clock.new()
	clock.start(["hour=0"])
	for seed_ in [1,77,4242]:
		var w := Weather.new()
		w.start(clock,[],seed_)
		for y in range(3,7):
			var days := {"south":0,"cedar":0,"cross":0,"winter":0,"north_ice":0,"talon":0,"keg":0,"summer":0}
			var was := false
			var often := 0
			for d in int(Clock.YEAR):
				var when: float = (y+.375)*Clock.YEAR+d
				w.run(when)
				var cedar := Weather.look(w.snow,4.8)>1
				days.south += int(Weather.look(w.snow,0)>0)
				days.cedar += int(cedar)
				often += int(cedar and not was)
				was = cedar
				var season := Clock.season(when)
				if season=="winter":
					days.winter += 1
					days.cross += int(Weather.look(w.snow,CROSSWIND)>1)
				if season=="summer":
					days.summer += int(Weather.look(w.snow,9.4)>0)
				days.north_ice += int(Weather.look(w.ice,CROSSWIND)>=Weather.BEARS)
				days.talon += int(Weather.look(w.ice,3.2)>=Weather.BEARS)
				days.keg += int(Weather.look(w.ice,3.9)>=Weather.BEARS)
			lying.append(days.cedar)
			spells.append(often)
			check(days.south==0,"it never lies south of the bridge")
			check(days.summer==0,"nor anywhere in summer")
			check(days.cross>=days.winter*.75,"it lies all winter from Crosswind north: %d of %d days" % [days.cross,days.winter])
			check(days.north_ice>0 and days.north_ice<90,"the northern lakes bear for a short time: %d days" % days.north_ice)
			check(days.talon==0 and days.keg==0,"Talon Bend and Keg Lake never freeze over")
	check(lying.max()>lying.min()*1.6,"some winters bring little snow and some a great deal: %s" % [lying])
	check(spells.max()>=3,"and between the bridge and Crosswind it comes and goes: %s" % [spells])
	# Rain clears it, on top of the thaw.
	var w := Weather.new()
	clock.start(["hour=12","season=winter"])
	w.start(clock,["weather=clear"])
	var state := {"snow":Weather.none(),"drifts":Weather.none(),"chill":Weather.none(),"wet":0.0}
	for k in Weather.KNOTS:
		state.snow[k] = 20.0
	w.shift = 6.0
	var dry := w._next(state,clock.day)
	w.held = "storm"
	var rained := w._next(state,clock.day)
	check(rained.snow[0]<dry.snow[0]-.3,"rain washes snow away faster than the thaw alone")
	w.shift = -6.0
	check(w._next(state,clock.day).snow[0]>20.5,"and a cold storm lays more")
	var leaf := Weather.leaves(Clock.YEAR*.4)
	check(leaf==Vector2.ZERO and Weather.leaves(Clock.YEAR*.6).x>.5 and Weather.leaves(Clock.YEAR*.9)==Vector2.ONE and Weather.leaves(Clock.YEAR*.2)==Vector2.ZERO,"leaves turn, fall and come again")
	# flora.gdshader reads spring as leaves gone that never turned, and opens
	# the first of them when half are back.
	var first := Weather.leaves(Clock.MONTH*.98)
	check(first.x==0 and first.y>.5 and Weather.leaves(Clock.MONTH*1.9).y<.2,"trees are only in bud all the first month of spring")

# ------------------------------------------------------------ one weather for all

func same(a,b) -> bool:
	return a.pack()==b.pack()

func telling():
	var clock := Clock.new()
	clock.start(["hour=7","season=winter"])
	var a := Weather.new()
	var b := Weather.new()
	a.start(clock,[],9)
	# Whoever comes to a day step by step or all at once finds the same one.
	b.start(clock,[],9)
	for i in 400:
		clock.day += 1/60.0
		a.follow(clock)
	b.follow(clock)
	check(same(a,b),"the same seed gives the same weather, step by step or at once")
	# The server's log and console say this. Only the solo panel names a month.
	for sign_ in Clock.SIGNS:
		check(not sign_.name.trim_prefix("The ") in a.describe(),"the server's own words don't name the month")
	check("of month 11" in a.describe(),"it has a number: "+a.describe())
	var other := Weather.new()
	other.start(clock,[],10)
	var differ := 0
	for i in 60:
		clock.day += 1
		b.follow(clock)
		other.follow(clock)
		differ += int(not same(b,other))
	check(differ>30,"and another world has other weather")
	var told := Weather.new()
	b.lay(33)
	var bytes := Protocol.weather_bytes(b)
	check(Protocol.read_weather(bytes,told) and same(told,b) and told.snow==b.snow and told.ice==b.ice,"a client holds exactly what the server holds")
	var before := told.pack()
	for wrong in [PackedByteArray(),bytes.slice(0,20),bytes+PackedByteArray([1]),PackedByteArray([Protocol.S_WEATHER])]:
		check(not Protocol.read_weather(wrong,told) and told.pack()==before,"and is not moved by bytes that are none")
	var broken := bytes.duplicate()
	broken.encode_double(1,NAN)
	check(not Protocol.read_weather(broken,told) and told.pack()==before,"nor by a day that is no number")
	# A weather nobody started stays fine, and nothing can be laid in it.
	var idle := Weather.new()
	idle.lay(50)
	idle.follow(clock)
	check(idle.bare and idle.fall==0,"a world without weather is fine and bare")

# The shadow of a cloud under the traveller is worked out twice: here for the
# sun, and in the shader for the ground. Both use whole numbers a graphics card
# keeps exactly.
func shading():
	for x in [0,3,288,289,-1,4095]:
		var value := Skies.draw(x,x*3+1)
		check(value>=0 and value<1,"the pattern stays between 0 and 1")
	check(Skies.draw(5,7)==Skies.draw(5+289,7-289),"and repeats")
	check(34*288*288+288<1<<24,"in numbers that a graphics card keeps exactly")
	var skies := Skies.new()
	for want in [.2,.35,.5,.7]:
		skies.cloud = want
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		var dark := 0.0
		for i in 4000:
			dark += skies.shade_at(Vector2(rng.randf_range(0,9000),rng.randf_range(0,9000)))/4000.0
		check(absf(dark-want*.9)<.12,"%d%% of cloud shades about that much of the ground: %d%%" % [want*100,dark*100])
	skies.free()
	var clear := Daylight.clouded(Daylight.under(12,14),0,0,0,0)
	var grey := Daylight.clouded(Daylight.under(12,14),1,0,0,0)
	var shaded := Daylight.clouded(Daylight.under(12,14),.35,.6,0,0)
	check(clear.energy==Daylight.under(12,14).energy and grey.energy<clear.energy*.4 and shaded.energy<clear.energy*.5,"cloud takes the sun")

# ------------------------------------------------------------ on foot

func winter(args:=[]) -> Array:
	var clock := Clock.new()
	clock.start(["hour=12","season=winter"])
	var w := Weather.new()
	w.start(clock,["weather=clear"]+args)
	return [clock,w]

func walker(w,at: Vector2):
	var m := Motion.new()
	m.weather = w
	m.ensure_at(at)
	m.point = m.free_spot(at)
	m.velocity = Vector2.ZERO
	return m

# Metres gone in a second at full pace, and in letting go after it.
func dash(m,way: Vector2) -> Vector2:
	for i in 120:
		m.step(way,true,DT)
	var from: Vector2 = m.point
	for i in 60:
		m.step(way,true,DT)
	var pace: float = m.point.distance_to(from)
	from = m.point
	for i in 240:
		m.step(Vector2.ZERO,false,DT)
	return Vector2(pace,m.point.distance_to(from))

func level_way(m) -> Vector2:
	var best := Vector2.RIGHT
	var least := INF
	for k in 16:
		var way := Vector2.from_angle(k*TAU/16)
		var rough := 0.0
		for r in range(1,24):
			var p: Vector2 = m.point+way*r
			rough += absf(m.map.height(p)-m.map.height(m.point))+(1000.0 if m.map.blocked(p) or not m.clear_spot(p) else 0.0)
		if rough<least:
			least = rough
			best = way
	return best

func walking():
	var made := winter()
	var w = made[1]
	var went := []
	var way := level_way(walker(w,MOOR))
	for deep in [0.0,10.0,30.0,60.0]:
		w.lay(0)
		w.lay(deep)
		went.append(dash(walker(w,MOOR),way))
	check(went[0].x>went[1].x and went[1].x>went[2].x and went[2].x>went[3].x,"deeper snow is slower: %s" % [went])
	check(went[2].x<went[0].x*.85 and went[3].x>went[0].x*.4,"plainly, but nobody is stuck in it")
	check(went[2].y>went[0].y*1.25,"and whoever lets go slides on")
	# The first steps come harder too.
	var starts := []
	for deep in [0.0,30.0]:
		w.lay(0)
		w.lay(deep)
		var m = walker(w,MOOR)
		for i in 12:
			m.step(way,true,DT)
		starts.append(m.velocity.length()/went[0 if deep==0 else 2].x)
	check(starts[1]<starts[0]*.9,"it takes longer to get going: %s" % [starts])
	# South of the bridge nothing changes, to the bit.
	w.lay(60)
	var a = walker(w,TOWN)
	var b = walker(null,TOWN)
	for i in 300:
		var turn := Vector2.from_angle(i*.02)
		a.step(turn,i%90<70,DT)
		b.step(turn,i%90<70,DT)
	check(a.point==b.point and a.velocity==b.velocity,"nothing changes where no snow lies")
	# Roads are trodden.
	var m = walker(w,CEDAR)
	var road := Vector2.INF
	for ring in range(0,60):
		for k in 16:
			var p: Vector2 = CEDAR+Vector2.from_angle(k*TAU/16)*ring*2.0
			if not road.is_finite() and m.map.kind_at(p)==Ground.EARTH and not m.map.building_at(p):
				road = p
	check(road.is_finite() and m.underfoot(road).x<=m.TRACK and m.underfoot(MOOR).x>50,"a road is never deep: %s" % [m.underfoot(road)])

func slopes():
	var made := winter(["snow=40"])
	var w = made[1]
	var m = walker(w,MOOR)
	var steep := Vector2.INF
	var how := 0.0
	# The steepest wild slope that can be stood on, near by.
	for j in range(0,70):
		for i in range(0,70):
			var p := Vector2(4600,6390)+Vector2(i,j)*2.0
			if i%12==0:
				m.ensure_at(p)
			if not m.map.covers(p) or m.map.kind_at(p) in [Ground.EARTH,Ground.COBBLES,Ground.WATER,Ground.DECK] or m.map.blocked(p):
				continue
			var tilt: Vector2 = m.slope_at(p)
			var above: Vector2 = p+tilt.normalized()*2.0
			var below: Vector2 = p*2.0-above
			if tilt.length()>how and m.slope_at(above).length()>.3 and m.slope_at(below).length()>.3 and m.clear_spot(p) and m.clear_spot(above) and m.clear_spot(below) and not m.map.blocked(below):
				how = tilt.length()
				steep = p
	check(how>.3,"there is a slope to try: %.2f" % how)
	var results := []
	for snow in [false,true]:
		var c := Motion.new()
		c.weather = w if snow else null
		c.ensure_at(steep)
		c.point = steep
		c.velocity = Vector2.ZERO
		var up: Vector2 = c.slope_at(steep).normalized()
		var from: float = c.map.height(c.point)
		for i in 60:
			c.step(up,true,DT)
		results.append(c.map.height(c.point)-from)
	check(results[0]>.3,"in summer it is climbed: %s" % [results])
	check(results[1]<=0.02,"under snow it is not")
	var s = walker(w,steep)
	s.point = steep
	var high: float = s.map.height(steep)
	for i in 90:
		s.step(Vector2.ZERO,false,DT)
	check(s.map.height(s.point)<high-.25,"and whoever stands there slides down: %s to %s, %.2f m" % [steep,s.point,s.map.height(s.point)-high])

func lakes():
	var made := winter()
	var clock = made[0]
	var w = made[1]
	var m = walker(w,CEDAR)
	m.ensure_at(ICE)
	check(m.map.kind_at(ICE)==Ground.WATER and not m.frozen(ICE),"an ordinary winter leaves Talon Bend open")
	w.shift = -12.0
	w.follow(clock)
	w.still_waters()
	check(m.frozen(ICE),"a hard enough one would freeze it")
	m.point = ICE
	m.velocity = Vector2.ZERO
	check(not m.adrift(),"and it bears")
	var way := Vector2.UP
	var bare: Vector2 = dash(m,way)
	check(bare.x>3,"it is walked on: %s" % [bare])
	check(bare.y>8,"and whoever lets go there slides a long way: %.1f m" % bare.y)
	w.lay(0)
	w.lay(20)
	check(m.underfoot(ICE).x>15,"snow lies on it")
	# From the shore out and back again.
	var shore: Vector2 = m.ashore(ICE)
	check(Ground.from_shore(shore.x,shore.y)<0 and m.clear_spot(shore,0),"there is a shore")
	var out = walker(w,shore)
	var goal: Vector2 = shore.direction_to(ICE)
	for i in 600:
		out.step(goal,true,DT)
	check(m.map.kind_at(out.point)==Ground.WATER,"out onto the ice from the shore")
	# The thaw.
	w.shift = 0.0
	w.still_waters()
	check(out.adrift() and not out.frozen(out.point),"and then it goes")
	var safe: Vector2 = out.ashore(out.point)
	check(out.map.kind_at(safe)!=Ground.WATER and safe.distance_to(out.point)<200,"to the nearest shore")
	rescues(w)
	foretold()
	warnings(w)
	# Penobay's causeway, shut behind somebody, is a way to wade back along
	# and no broken ice.
	var way_ = m.map.ways.filter(func(x): return x.site!="")[0]
	var wader = walker(w,TOWN)
	wader.ensure_at(way_.a.lerp(way_.b,.5))
	wader.point = way_.a.lerp(way_.b,.5)
	check(wader.map.kind_at(wader.point)==Ground.WATER and not wader.adrift(),"nobody is swept off a causeway")
	# A river stays a river, and the sea the sea.
	w.shift = -25.0
	w.still_waters()
	var rivers := 0
	for k in 400:
		var p := Vector2(3000+k*3,5200)
		m.ensure_at(p)
		if m.map.kind_at(p)==Ground.WATER and not m.still(p):
			rivers += 1
			check(not m.frozen(p),"moving water never freezes")
	check(rivers>0,"there is a river to look at")

# From all over the two wide lakes, and never onto an islet.
func rescues(w):
	var m = walker(w,CEDAR)
	var tried := 0
	var widest := 0.0
	var slowest := 0
	var islets := 0
	for over in [Rect2(4850,5450,1150,900),Rect2(5250,6500,750,650)]:
		for n in range(int(over.position.y),int(over.end.y),75):
			for e in range(int(over.position.x),int(over.end.x),75):
				var p := Vector2(e,n)
				if not m.open_lake(p) or Ground.from_shore(p.x,p.y)<4:
					islets += int(m.map.covers(p) and Ground.from_shore(p.x,p.y)<0 and not m.mainland(p))
					continue
				tried += 1
				var began := Time.get_ticks_usec()
				var shore: Vector2 = m.ashore(p)
				slowest = maxi(slowest,Time.get_ticks_usec()-began)
				widest = maxf(widest,shore.distance_to(p))
				check(m.map.kind_at(shore)!=Ground.WATER and m.clear_spot(shore,0) and m.mainland(shore),"%s is brought to land that leads somewhere, %s" % [p,shore])
				if tried%12==0:
					# Nobody nearer: every place on a ring a little closer in.
					var near: float = shore.distance_to(p)*.94-6.0
					for i in 180:
						var q := p+Vector2.from_angle(i*TAU/180)*near
						check(near<=0 or not m.map.covers(q) or not m.clear_spot(q,0) or not m.mainland(q),"%s has no nearer shore than %s: %s" % [p,shore,q])
	print("Rescues from %d places, up to %.0f m, %.1f ms at most, %d on islets" % [tried,widest,slowest/1000.0,islets])
	check(tried>60 and widest>150,"far out on wide lakes")
	check(Weather.rescue(6)==Weather.THAWED and Weather.rescue(180)==Weather.SAVED,"a few strides are scrambled, a long way is a mystery")
	# Lying down on the ice and waking after the thaw, or before it.
	var deep := Vector2(5064,6260)
	check(m.open_lake(deep),"the middle of Talon Bend")
	var stood: Vector2 = m.point
	var woke: Vector2 = m.resume(deep)
	check(m.point==stood,"asking where somebody would wake moves nobody")
	check(m.rescued==Weather.WASHED_UP and m.map.kind_at(woke)!=Ground.WATER and woke.distance_to(deep)>50,"who slept on the ice wakes on the shore, %.0f m off" % woke.distance_to(deep))
	w.shift = -12.0
	w.still_waters()
	check(m.resume(deep)==deep and m.rescued=="","or where they lay, if it still bears")
	w.shift = 0.0
	w.still_waters()
	check(m.resume(CEDAR).distance_to(CEDAR)<8 and m.rescued=="","and nobody else is moved")
	stranded(w)

# The ice never cries wolf. A whole winter by the northern lakes, and every time
# one of them lets go: what it said before that, second by second.
func foretold():
	var w = Weather.new()
	w.number = 7
	w.running = true
	var lake := Vector2(3000,8800)
	var from := (floorf(Clock.midsummer()/Clock.YEAR)+1)*Clock.YEAR-100.0
	var held := false
	var went := 0
	for h in range(0,150*24):
		w.run(from+h/24.0)
		var holds: bool = w.bears(lake,20)
		if held and not holds:
			went += 1
			var first := INF
			var second := INF
			var gone := INF
			var one := 1.0/250.0         # an hour of the world is 250 seconds
			var start := h-3.0
			for s in 250*3+2:
				w.run(from+(start+s*one)/24.0)
				var says: int = w.gives(lake,20)
				if says==0:
					first = INF
					second = INF
				elif says==3:
					if first<INF or second<INF:
						gone = s
						break
				elif says==2:
					second = minf(second,s)
				else:
					first = minf(first,s)
			check(gone<INF and gone-first>=248 and gone-first<=252 and gone-second>=73 and gone-second<=77,"it groans 250 s before it goes and cracks 75 s before: %s, %s" % [gone-first,gone-second])
			w.run(from+h/24.0)
		held = holds
	check(went>0,"a lake thaws in that winter")
	print("The ice went %d times in a winter, and said so each time" % went)
	# A client is told the ice and not what will become of it.
	var told = Weather.new()
	told.take(w.pack())
	check(told.gives(lake,20) in [0,3],"nobody's own machine can foretell it")

# Out in the widest place, from the first groan.
const FAR_OUT := Vector2(5064,6260)
const Services = preload("res://services.gd")
const Book = preload("res://wardrobe.gd")
func warnings(w):
	var lines := func(m,seconds: int,stay: bool,shore: Vector2) -> Array:
		var said := []
		for s in seconds:
			if not stay:
				for i in 60:
					if m.map.kind_at(m.point)==Ground.WATER:
						m.step(m.point.direction_to(shore),true,DT)
			w.run(w.day+1.0/6000.0)
			var line: String = m.thaw()
			if line=="":
				line = m.listen()
			if line:
				said.append([s,line])
			if m.map.kind_at(m.point)!=Ground.WATER and not stay:
				said.append([s,"ashore"])
				break
		return said
	var day: float = w.day
	for deep in [0.0,40.0]:
		var m = walker(w,CEDAR)
		var shore: Vector2 = m.ashore(FAR_OUT)
		w.break_up(1.0)
		w.lay(deep)
		m.point = FAR_OUT
		check(m.frozen(m.point),"out on the ice")
		var told: Array = lines.call(m,300,false,shore)
		check(told.size()==2 and told[0]==[0,Weather.GROANS] and told[1][1]=="ashore" and told[1][0]<175,"from the first groan there is time to walk %.0f m in %.0f cm of snow: %s" % [shore.distance_to(FAR_OUT),deep,told])
		w.run(day)
		# Whoever waits for the cracks can still run for it, if there is no snow.
		w.break_up(.3)
		w.lay(0)
		m.point = FAR_OUT
		m.creaking = 0
		told = lines.call(m,100,false,shore)
		check(told.size()==2 and told[0]==[0,Weather.CRACKS] and told[1][1]=="ashore","and from the cracks, only just: %s" % [told])
		w.run(day)
	# Broken up at any minute of the hour, it goes when it said it would.
	for n in 6:
		w.run(day+n/144.0)
		w.break_up(.5)
		w.run(w.day+.45/24.0)
		check(w.gives(FAR_OUT,20)==2,"still there after 112 seconds")
		w.run(w.day+.08/24.0)
		check(w.gives(FAR_OUT,20)==3,"and gone after 133")
	w.run(day)
	# Whichever way they run, no bank is too slippery to get up.
	w.shift = -12.0
	w.still_waters()
	w.lay(60)
	for n in 24:
		var m = walker(w,CEDAR)
		m.ensure_at(FAR_OUT)
		m.point = FAR_OUT
		for i in 60*240:
			m.step(Vector2.from_angle(n*TAU/24),true,DT)
			if m.map.kind_at(m.point)!=Ground.WATER:
				break
		check(m.map.kind_at(m.point)!=Ground.WATER or Ground.from_shore(m.point.x,m.point.y)>20,"up the bank at %s" % m.point)
	w.shift = 0.0
	w.lay(0)
	w.run(day)
	# Whoever stays gets what the lake gives them.
	var hero = walker(w,CEDAR)
	w.break_up(.5)
	hero.point = FAR_OUT
	var heard: Array = lines.call(hero,140,true,Vector2.ZERO)
	check(heard.size()==3 and heard[0]==[0,Weather.GROANS] and heard[1][1]==Weather.CRACKS and absi(heard[1][0]-50)<=2 and heard[2][1]==Weather.CHILLED and absi(heard[2][0]-125)<=2,"it groans, cracks and goes: %s" % [heard])
	check(hero.mainland(hero.point) and hero.creaking==0 and hero.warned==0,"and that is that")
	w.run(day)
	# From an island they are warned as well, and come away dry.
	w.break_up(.5)
	hero.point = hero.free_spot(ISLAND)
	hero.crossed = true
	heard = lines.call(hero,140,true,Vector2.ZERO)
	check(heard.size()==3 and heard[0][1]==Weather.GROANS and heard[1][1]==Weather.CRACKS and heard[2][1]==Weather.MAROONED and hero.swept==0,"on an island too: %s" % [heard])
	w.run(day)
	# On the shore it is nobody's concern.
	w.break_up(.5)
	hero.point = hero.ashore(FAR_OUT)
	hero.crossed = false
	heard = lines.call(hero,140,true,Vector2.ZERO)
	check(heard.is_empty(),"and nobody on dry land is told anything: %s at %s" % [heard,hero.point])
	w.run(day)
	# The price.
	w.shift = 0.0
	w.still_waters()
	var takes := func(at: Vector2,dared: bool,health: float) -> Array:
		var book = Book.new()
		book.bind(Encounter.new())
		var f = book.fight
		f.motion.weather = w
		f.motion.ensure_at(at)
		f.motion.point = at
		f.motion.warned = 60 if dared else 3
		f.player.health = health
		book.bag[book.TORCH] = 1
		book.hold(book.TORCH,"Left")
		check(book.holding(book.TORCH)!="","a torch in hand")
		var line: String = Services.ice(book,false)
		check(book.holding(book.TORCH)=="","no torch burns under water")
		return [roundi(f.player.health),f.player.balance>0,line]
	var edge := Vector2.INF
	for r in range(10,400):
		var q: Vector2 = FAR_OUT.move_toward(hero.ashore(FAR_OUT),r)
		if hero.open_lake(q) and hero.ashore(q).distance_to(q)<12:
			edge = q
			break
	check(takes.call(FAR_OUT,true,100.0)==[50,false,Weather.CHILLED],"far out it takes half: %s" % [takes.call(FAR_OUT,true,100.0)])
	check(takes.call(FAR_OUT,false,100.0)==[100,true,Weather.SAVED],"but nothing from whoever had no warning")
	var by: Array = takes.call(edge,true,100.0)
	check(by[0]>=85 and by[0]<=90 and by[2]==Weather.THAWED,"by the shore it takes little: %s" % [by])
	check(takes.call(FAR_OUT,true,45.0)[0]==20 and takes.call(FAR_OUT,true,12.0)[0]==12,"and never the last of it")
	check(takes.call(FAR_OUT,true,0.0)[0]==0,"the fallen are only carried")

# Walk out to an island in Talon Bend over the ice, and have it melt.
const ISLAND := Vector2(5467,6206)
const POOL := Vector2(1440,6120)           # the grower's island by Pebblewick, with its causeway
func stranded(w):
	w.shift = -12.0
	w.still_waters()
	var m = walker(w,ISLAND)
	var isle: Vector2 = m.point
	check(not m.mainland(isle) and Ground.from_shore(isle.x,isle.y)<0,"an island at %s" % isle)
	var shore: Vector2 = m.ashore(isle)
	check(m.mainland(shore),"and the mainland, %.0f m from it" % shore.distance_to(isle))
	# Out from the mainland, over the ice and up onto it.
	m.point = shore
	check(not m.crossed and m.thaw()=="","nobody has crossed anything yet")
	var landed := false
	for i in 9000:
		m.step(m.point.direction_to(isle),true,DT)
		if i%60==0:
			check(m.thaw()=="","nobody is moved while it bears")
		if m.crossed and Ground.from_shore(m.point.x,m.point.y)<-2 and not m.mainland(m.point):
			landed = true
			break
	check(landed,"over the ice to the island: %s" % m.point)
	var out: Vector2 = m.point
	check(m.crossed and not m.marooned() and m.thaw()=="","where they may stay as long as the ice does")
	check(m.resume(out,0,true)==out and m.rescued=="" and m.crossed,"and sleep")
	w.shift = 0.0
	w.still_waters()
	var home: Vector2 = m.resume(out,0,true)
	check(m.rescued==Weather.CARRIED and m.mainland(home) and m.clear_spot(home,0) and not m.crossed,"who sleeps through the thaw there wakes on the mainland")
	m.point = out
	m.crossed = true
	check(m.marooned() and m.thaw()==Weather.MAROONED and m.mainland(m.point) and not m.crossed,"and who is awake for it is brought there")
	check(m.thaw()=="","once")
	# Any other way onto an island is a way off it.
	m.point = out
	check(not m.marooned() and m.resume(out).distance_to(out)<1 and m.rescued=="","whoever never crossed any ice is left where they are")
	for seam in m.map.seams:
		if seam.shift!=Vector2.ZERO:
			m.point = seam.at-seam["in"]*.1
			m.crossed = true
			m.move_to(seam.at+seam["in"]*.1)
			check(not m.crossed,"nor whoever came by a door, which leads back")
			break
	m.crossed = false
	var pool = walker(w,POOL)
	check(not pool.mainland(pool.point) and pool.thaw()=="" and pool.resume(pool.point)==pool.point,"such as everyone on Moonpool's island")

# Seconds to walk so far along a line at full pace, leaving a trail.
func along(m,from: Vector2,way: Vector2,metres: float,who:="Mara") -> float:
	m.point = from
	m.velocity = Vector2.ZERO
	m.weather.trails.forget(who)
	var ticks := 0
	while (m.point-from).dot(way)<metres and ticks<1200:
		m.step(way,true,DT)
		m.weather.trails.walk(who,m.point,m)
		ticks += 1
	return ticks*DT

func trodden():
	var made := winter(["snow=40"])
	var w = made[1]
	var trails = w.trails
	var m = walker(w,MOOR)
	var way := level_way(m)
	var from: Vector2 = m.point
	var took := []
	for i in 12:
		took.append(along(m,from,way,16))
	check(took[1]<took[0] and took[3]<took[1] and took[11]<took[3],"each crossing packs the snow and the next is quicker: %s" % [took])
	check(took[11]<took[0]*.92 and took[11]>took[0]*.75,"by a little, not as if it were summer")
	var half: Vector2 = from+way*8
	check(trails.at(half)>.85 and trails.at(half+way.orthogonal()*4)==0,"where they walked and not beside it")
	check(m.underfoot(half).y==m.snowed(half).y and m.underfoot(half).x<m.snowed(half).x*.6,"it is easier going and no better hold")
	# The other way across, and by anybody, creatures too: it is one world.
	var other = walker(w,MOOR)
	check(other.underfoot(half)==m.underfoot(half),"the same path for everyone")
	# Neither roads, floors, the south nor a leap leave any.
	var before: int = trails.told
	for spot in [TOWN,Vector2(1520,3995)]:
		var s = walker(w,spot)
		along(s,s.point,Vector2.RIGHT,3)
	trails.walk("Bo",MOOR+way.orthogonal()*20,m)
	trails.walk("Bo",MOOR-way.orthogonal()*20,m)
	check(trails.told==before,"no path in the south, and none from a leap")
	# A client is told, in few bytes, and then walks on exactly the same.
	var theirs = Weather.new()
	check(Protocol.read_weather(Protocol.weather_bytes(w),theirs),"")
	var known := {}
	var bytes := 0
	var words := 0
	while true:
		var about: Array = trails.news(half,known)
		if about.is_empty():
			break
		var data: PackedByteArray = trails.pack(about)
		bytes += data.size()
		words += 1
		check(theirs.trails.take(data),"trails can be read")
	check(words>0 and bytes<700,"a path of 16 m is told in %d bytes" % bytes)
	var client = walker(theirs,MOOR)
	var same_ := true
	for i in 200:
		var p: Vector2 = from+way*(i*.1-2)+way.orthogonal()*(i%7-3)*.4
		same_ = same_ and client.underfoot(p)==m.underfoot(p)
	check(same_,"and underfoot it is the same to the bit")
	var good: PackedByteArray = trails.pack(trails.news(half,{}))
	var kept: float = theirs.trails.at(half)
	for wrong in [PackedByteArray(),PackedByteArray([200]),good.slice(0,good.size()-1),good+PackedByteArray([0]),PackedByteArray([1,0,0,0,0,255,255])]:
		check(not theirs.trails.take(wrong) and theirs.trails.at(half)==kept,"bytes that are none change nothing")
	# Walking away, a client is told to let go; coming back, told again.
	var far: Vector2 = half+Vector2(200,0)
	for i in 4:
		theirs.trails.take(trails.pack(trails.news(far,known)))
	check(theirs.trails.patches.is_empty() and known.is_empty(),"what is far off is let go")
	for i in 4:
		theirs.trails.take(trails.pack(trails.news(half,known)))
	check(theirs.trails.at(half)==trails.at(half),"and told again on the way back")
	# Time and new snow fill it. A thaw takes it.
	var hard: float = trails.at(half)
	for i in 60*60*10:
		trails.settle(w,i)
	var calm: float = trails.at(half)
	check(calm<hard and calm>hard*.8,"ten quiet minutes later it is still there: %.2f of %.2f" % [calm,hard])
	w.held = "storm"
	w.shift = -6.0
	w.tell(w.day)
	for i in 60*60*20:
		trails.settle(w,i)
	check(trails.at(half)<calm*.5,"twenty minutes of heavy snow fill most of it: %.2f" % trails.at(half))
	w.lay(0)
	for i in 60:
		trails.settle(w,i)
	check(trails.patches.is_empty() and trails.at(half)==0,"and it goes with the snow")
	for i in 4:
		theirs.trails.take(trails.pack(trails.news(half,known)))
	check(theirs.trails.patches.is_empty(),"on every screen")
	# There is an end to how many are kept.
	w.lay(40)
	for i in Trails.MOST+40:
		trails.press(Vector2(3000+(i%200)*16,6000+(i/200)*16),1.0,w)
	check(trails.patches.size()<=Trails.MOST and trails.at(Vector2(3000,6000))==0,"the oldest go first")

func creatures():
	var made := winter()
	var w = made[1]
	var m = walker(w,MOOR)
	var fight := Encounter.new(m)
	var kind: Dictionary = Encounter.KINDS[Encounter.KINDS.keys()[0]].forms[0].duplicate()
	kind.underfoot = false
	var way := level_way(m)
	var ran := []
	for deep in [0.0,30.0]:
		w.lay(0)
		w.lay(deep)
		var s := Encounter.Creature.new(kind,m.point)
		s.near = []
		s.point = m.point
		for i in 90:
			fight.roster.clock += DT
			fight.move_creature(s,s.point+way*5,.08)
		var from: Vector2 = s.point
		# Its quarry steps aside: how far does it run on the old way?
		var most := 0.0
		for i in 60:
			fight.roster.clock += DT
			fight.move_creature(s,from+way.orthogonal()*6,.08)
			most = maxf(most,(s.point-from).dot(way))
		ran.append([from.distance_to(m.point),most])
	check(ran[1][0]<ran[0][0]*.85,"a creature wades as well: %s" % [ran])
	check(ran[0][1]<.05 and ran[1][1]>.12,"and slides past whoever steps aside")

# ------------------------------------------------------------ torches

func torches():
	var minute := 0
	for i in 2000:
		var burns := true
		for s in 60:
			burns = burns and not Weather.douses(.95,1.0,randf())
		minute += int(burns)
	check(minute<400,"hard rain puts a torch out within a minute, mostly: %d of 2000 last" % minute)
	check(not Weather.douses(0,1000,0) and not Weather.refuses(0,0),"nothing else does")
	var lit := 0
	for i in 2000:
		lit += int(not Weather.refuses(.95,randf()))
	check(lit>300 and lit<1400,"and it is hard to light: %d of 2000" % lit)
	check(Weather.dimmed(0)==1 and Weather.dimmed(1)<=.6,"and gives less light")
	# Snow is not rain, and neither falls under a roof.
	var made := winter()
	var w = made[1]
	w.held = "storm"
	w.tell(w.day)
	var there = walker(w,CEDAR)
	var south = walker(w,TOWN)
	check(w.snowing_at(there.point,there.height_at(there.point))>.5 and there.rain()<.04,"a winter storm is snow at Cedarhearth")
	check(south.rain()>.5,"and rain in Pebblewick")
	south.storey = 1
	check(south.rain()==0,"but not under a roof")

func shared_play():
	var motion := Motion.new()
	motion.index_map()
	var w := World.new(motion,"user://weather-test/")
	w.join("Mara",1)
	w.join("Bo",2)
	var a = w.people.Mara
	var b = w.people.Bo
	check(a.fight.motion.weather==w.weather and b.fight.motion.weather==w.weather and w.habitat.motion.weather==w.weather,"one weather for everyone in the world")
	w.clock.start(["hour=12","season=winter"])
	w.weather.start(w.clock,["weather=clear"])
	w.action(a,1,"wear","torch","right")
	check(a.book.worn.Right=="torch","a torch lit in the dry")
	w.weather.held = "storm"
	w.weather.tell(w.weather.day)
	b.fight.motion.ensure_at(CEDAR)
	b.fight.motion.point = b.fight.motion.free_spot(CEDAR)
	b.book.hold("torch","Right")
	check(b.book.worn.Right=="torch" and a.fight.motion.rain()>.5 and b.fight.motion.rain()<.04,"rain on one and snow on the other")
	for i in 600:
		w.rained_on(a)
		w.rained_on(b)
	check(a.book.holding("torch")=="","the server puts out the one in the rain")
	check(b.book.worn.Right=="torch","and leaves the one in the snow")
	var tries := 0
	var n := 2
	while a.book.holding("torch")=="" and tries<200:
		w.action(a,n,"wear","torch","right")
		tries += 1
		n += 1
	check(a.book.holding("torch")!="","it will catch again, if you keep at it")
	# Out on the ice when it goes.
	b.fight.motion.ensure_at(ICE)
	b.fight.motion.point = ICE
	w.thawed(b)
	check(b.fight.motion.map.kind_at(b.fight.motion.point)!=Ground.WATER,"nobody is left out on open water")
	check(Weather.SAVED in b.fight.events,"and is told as much as anyone knows")
	# Somebody leaves the world out there and comes back after the thaw.
	b.fight.motion.point = ICE
	b.dirty = true
	w.checkpoint(b)
	w.people.erase(b.who)
	check(w.join(b.who,77)=="","back again")
	var back = w.people[b.who]
	check(back.fight.motion.map.kind_at(back.fight.motion.point)!=Ground.WATER and back.fight.motion.point.distance_to(ICE)>50,"on the shore")
	check(Weather.WASHED_UP in back.fight.events,"with something to wonder about")
	w.checkpoint(back)
	w.people.erase(b.who)
	check(w.join(b.who,77)=="" and w.people[b.who].fight.events.is_empty(),"and only once")
	b = w.people[b.who]
	# The same from an island, which is remembered in the save.
	b.fight.motion.point = ISLAND
	b.fight.motion.point = b.fight.motion.free_spot(ISLAND)
	b.fight.motion.crossed = true
	b.dirty = true
	w.checkpoint(b)
	w.people.erase(b.who)
	check(w.join(b.who,77)=="","back to the island")
	b = w.people[b.who]
	check(Weather.CARRIED in b.fight.events and b.fight.motion.mainland(b.fight.motion.point),"and carried off it")
	b.fight.motion.point = b.fight.motion.free_spot(ISLAND)
	b.fight.motion.crossed = true
	b.fight.events.clear()
	w.thawed(b)
	check(Weather.MAROONED in b.fight.events and b.fight.motion.mainland(b.fight.motion.point),"awake or asleep")
	# Two walk one after the other: the server packs the snow and tells them both.
	w.weather.held = "clear"
	w.weather.lay(0)
	w.weather.lay(40)
	for g in [a,b]:
		g.fight.motion.ensure_at(MOOR)
		g.fight.motion.point = g.fight.motion.free_spot(MOOR)
	var way := level_way(a.fight.motion)
	for i in 90:
		n += 1
		w.steer(a,n,way,true)
		w.step()
	var trod: Vector2 = a.fight.motion.point-way*2
	check(w.weather.trails.at(trod)>.1,"steering through snow leaves a path on the server: %.2f" % w.weather.trails.at(trod))
	for g in [a,b]:
		var about: Array = w.weather.trails.news(g.fight.motion.point,g.paths)
		check(not about.is_empty() and w.weather.trails.news(g.fight.motion.point,g.paths).is_empty(),"each is told of it once")
	for i in World.WEATHER_TICKS*2:
		w.step()
	check(absf(w.weather.day-w.clock.day)<.01,"and the world's clock drives it")
	# A lake that breaks up under one of them, second by second on the server.
	a.fight.motion.ensure_at(FAR_OUT)
	a.fight.motion.point = FAR_OUT
	w.weather.shift = 0.0
	w.weather.break_up(.5)
	a.fight.player.health = 100
	var said := []
	for s in 140:
		w.clock.skip(1.0/250.0)
		w.weather.follow(w.clock)
		a.fight.events.clear()
		w.thawed(a)
		w.thawed(b)
		said.append_array(a.fight.events)
	check(said==[Weather.GROANS,Weather.CRACKS,Weather.CHILLED],"the server lets them hear it coming: %s" % [said])
	check(a.fight.player.health<65 and a.changed and a.dirty and a.fight.motion.mainland(a.fight.motion.point),"and sees to the rest: %.0f health" % a.fight.player.health)
