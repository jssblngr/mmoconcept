extends SceneTree

# A star for whoever departs (new_stars.gd): where, how long, kept and told.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/new_stars.gd
const Clock = preload("res://clock.gd")
const Signs = preload("res://star_signs.gd")
const NewStars = preload("res://new_stars.gd")
const Weather = preload("res://weather.gd")
const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Protocol = preload("res://protocol.gd")
const Vault = preload("res://server/vault.gd")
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
	when()
	where()
	crowds()
	telling()
	departing()
	print("New star failures ",failures)
	quit(1 if failures else 0)

func apart(a: Vector3,b: Vector3) -> float:
	return rad_to_deg(a.angle_to(b))

func made(seed_: int) -> NewStars:
	var sky := NewStars.new()
	sky.chance.seed = seed_
	return sky

# Out at dusk, or soon after a departure by night, and gone two nights later.
func when():
	for hour in 24:
		var day := 5000.0+(hour+.5)/24.0
		var sky := made(hour)
		sky.light(day)
		var from: float = sky.lit[0][2]/1440.0
		var night: bool = hour<4 or hour>=19
		check(from>day,"it takes a moment, at %d" % hour)
		check((from-day)*1440<16 if night else absf(fposmod(from,1.0)*24-19)<.3,"soon by night and at dusk by day, at %d: %.3f" % [hour,fposmod(from,1.0)*24])
		check(sky.out(day).is_empty() and sky.pack(day).is_empty(),"nobody is told before it is out")
		var nights := 0
		var last := false
		var shone := 0.0
		for i in 24*60*4:
			var now := day+i/1440.0
			var seen: bool = not sky.out(now).is_empty() and Signs.clearness(fposmod(now,1.0)*24,0)>.5
			nights += int(seen and not last)
			shone += float(seen)/60
			if last and not seen:
				check(absf(fposmod(now,1.0)*24-5.6)<1.2,"it goes with the dawn, at %.1f" % (fposmod(now,1.0)*24))
			last = seen
		check(nights==2 and not last,"two nights and gone, from %d: %d" % [hour,nights])
		check(shone>8,"%.1f hours of them" % shone)
		sky.tidy(day+4)
		check(sky.lit.is_empty() and sky.changed,"and forgotten")
	# It comes out bit by bit.
	var slow := made(1)
	slow.light(5000.0)
	var at: float = slow.lit[0][2]/1440.0
	check(slow.shown(at-.001).is_empty() and slow.shown(at+2/1440.0)[0][1]<.5 and slow.shown(at+7/1440.0)[0][1]==1,"it comes out bit by bit")
	# A clock set back leaves nothing behind for years.
	slow.tidy(4000.0)
	check(slow.lit.is_empty(),"none waits for a day that a clock once showed")

# In the usual view for a good part of the night, whatever the month.
func where():
	for k in range(0,Clock.SIGNS.size()):
		for date in [0,13,27]:
			var day: float = Clock.YEAR*15+k*Clock.MONTH+date+.95
			var sky := made(k*31+date)
			var least := 99.0
			for i in 12:
				sky.light(day)
			for star in sky.lit:
				var hours := 0.0
				for m in range(0,24*12):
					var now: float = floorf(day)+.5+m/288.0
					var way: Vector3 = Signs.turned(now)*NewStars.way(star)
					var up := rad_to_deg(asin(way.y))
					var side := rad_to_deg(atan2(way.x,-way.z))
					if up>3.5 and up<18.5 and absf(side-Signs.FACES)<27 and Signs.clearness(fposmod(now,1.0)*24,0)>.6:
						hours += 1/12.0
				least = minf(least,hours)
				var middle: Vector3 = Signs.turned(floorf(day)+1).inverse()*(Signs.turned(0)*Signs.fixed(0)*Vector3.FORWARD)
				check(apart(NewStars.way(star),middle)<36,"near what the usual view shows at midnight")
			check(least>=1.4,"every one is in the usual view for a while, month %d, night %d: %.1f hours at least" % [k+1,date+1,least])

func crowds():
	var sky := made(3)
	var own := []
	for k in Clock.SIGNS.size():
		for star in Clock.SIGNS[k].stars:
			own.append(Signs.toward(Signs.fixed(k),Vector2(star[0],star[1])*Signs.WIDE))
	var usual: Array = Signs.ordinary()
	var started := Time.get_ticks_usec()
	var worst := 0
	for i in 300:
		var t := Time.get_ticks_usec()
		sky.light(5000.9)
		worst = maxi(worst,Time.get_ticks_usec()-t)
	print("300 stars in %.0f ms, the slowest %.1f" % [(Time.get_ticks_usec()-started)/1000.0,worst/1000.0])
	check(sky.lit.size()==300,"room for hundreds")
	var closest := [99.0,99.0,99.0]
	var ways: Array = sky.lit.map(NewStars.way)
	for i in ways.size():
		for j in i:
			closest[0] = minf(closest[0],apart(ways[i],ways[j]))
			if i<50:
				closest[1] = minf(closest[1],apart(ways[i],ways[j]))
		for other in own:
			closest[2] = minf(closest[2],apart(ways[i],other))
	check(closest[1]>=1.49,"fifty are well apart: %.2f degrees" % closest[1])
	check(closest[0]>=.59,"and three hundred can be told apart: %.2f" % closest[0])
	check(closest[2]>=1.19,"none on a figure's star: %.2f" % closest[2])
	for i in 6:
		check(usual.all(func(s): return apart(s[0],ways[i])>=.49),"nor on an ordinary one")
	for i in 150:
		sky.light(5001.4)
	check(sky.lit.size()==NewStars.MOST and sky.lit.filter(func(s): return s[2]<5001*1440).size()==250,"the oldest go first when there are too many")

func telling():
	var weather := Weather.new()
	weather.day = 5000.9
	weather.new_stars.chance.seed = 5
	for i in 40:
		weather.new_stars.light(weather.day)
	weather.new_stars.light(weather.day+.02)
	weather.day += .015
	var bytes := Protocol.sky_bytes(weather)
	check(bytes.size()==1+40*8,"places and times, eight bytes a star, and none before it is out")
	var one := NewStars.new()
	var two := NewStars.new()
	check(one.take(bytes.slice(1)) and two.take(bytes.slice(1)),"a list can be read")
	check(one.lit==two.lit and one.shown(weather.day)==weather.new_stars.shown(weather.day),"everybody has the same stars as the server")
	check(one.lit!=weather.new_stars.lit.slice(0,40),"in an order that doesn't say who was first")
	var before := one.lit.duplicate(true)
	for wrong in [bytes,bytes.slice(1,20),PackedByteArray([1]),filled(8*401)]:
		check(not one.take(wrong) and one.lit==before,"%d bad bytes change nothing" % wrong.size())
	check(one.take(PackedByteArray()) and one.lit.is_empty(),"an empty sky is a sky")
	one.take(filled(800))
	check(one.shown(weather.day).is_empty(),"nonsense that can be read draws nothing")
	# To the disk and back.
	var file := "user://sky.json"
	check(Vault.write_json(file,weather.new_stars.record()),"written down")
	var back := NewStars.new()
	back.restore(Vault.read_json(file))
	check(back.lit==weather.new_stars.lit and back.pack(weather.day)==weather.new_stars.pack(weather.day),"the same after a restart")
	for wrong in [null,{},{"stars":3},{"stars":[1,[1,2],[1,2,"x"],[-1,2,3],[70000,2,3],[1,2,1e30],{}]}]:
		back.restore(wrong)
		check(back.lit.is_empty(),"a damaged file leaves an empty sky")
	back.restore({"stars":[[1,2,3],"x"]})
	check(back.lit==[[1,2,3]],"and what is whole in it is kept")

func filled(size: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(size)
	out.fill(255)
	return out

# Going back to the font does it, being raised doesn't, and nobody is told.
func departing():
	var w := World.new(Motion.new(),"user://new-stars/")
	check(w.join("June",2)=="" and w.join("May",3)=="","join")
	var sky = w.weather.new_stars
	var g = w.people.June
	check(w.action(g,1,"return","","").is_empty() or sky.lit.is_empty(),"no star for the living")
	g.fight.player.health = 0
	var before: int = g.fight.events.size()
	w.notices.clear()
	w.action(g,2,"return","","")
	check(g.fight.player.health>0 and sky.lit.size()==1 and sky.changed,"whoever departs has one: %d" % sky.lit.size())
	check(w.notices.is_empty(),"nobody else hears of it")
	var words := " ".join(g.fight.events.slice(before)+w.people.May.fight.events).to_lower()
	check(not "star" in words and not "sky" in words,"and no word is said: "+words)
	check(not "june" in JSON.stringify(sky.record()).to_lower(),"nor written down whose it is")
	var book := JSON.stringify(g.book.record())+JSON.stringify(g.book.view())
	check(not "star" in book.to_lower().replace("start",""),"nor in their own record")
