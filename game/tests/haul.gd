extends SceneTree

# The carrier's day (haul.gd): one way a day by the clock alone, no jumps,
# along a road he and his cart fit on.
const Haul = preload("res://haul.gd")
const Clock = preload("res://clock.gd")
const Motion = preload("res://motion.gd")
const Toll = preload("res://toll.gd")
const Residents = preload("res://residents.gd")
var failures := 0

func check(ok: bool,what: String):
	if not ok:
		failures += 1
		printerr("FAIL ",what)

func _initialize():
	day_by_day()
	places()
	road()
	cost()
	print("Haul failures ",failures)
	quit(1 if failures else 0)

func day_by_day():
	var pace: float = Haul.PLAN.pace
	var step := 1.0/Clock.DAY
	var before := Haul.when(100.0)
	var fastest := 0.0
	var far := 0.0
	var turned := 0
	var stood := {}
	for i in range(1,int(Clock.DAY*4)):
		var now := Haul.when(100.0+i*step)
		fastest = maxf(fastest,absf(now.s-before.s))
		far = maxf(far,Haul.point(now.s).distance_to(Haul.point(before.s)))
		if now.out!=before.out:
			turned += 1
			check(not now.walking and now.s==before.s,"he wakes where he lay down")
		if now.stop:
			stood[now.stop] = stood.get(now.stop,0)+1
		check(not now.walking or (now.s>=before.s if now.out else now.s<=before.s),"he never turns round on the way")
		before = now
	check(fastest<=pace*1.001 and far<=pace*1.001,"nobody sees him jump: %.2f" % fastest)
	check(turned==3,"one way a day")
	for id in Haul.PLAN.stops:
		check(absf(stood.get(id,0)-4*Haul.PLAN.stops[id].seconds)<=8,"%s has him for as long as planned" % id)
	check(Haul.when(100.0).s==0 and Haul.when(100.99).s==Haul.LENGTH and Haul.when(101.99).s==0,"out on one day and back on the next")
	var hour := (Haul.arrives(100.0)-100.0)*24.0
	print("%.0f m, there at %.1f o'clock" % [Haul.LENGTH,hour])
	check(hour<22.5 and is_equal_approx(hour,(Haul.arrives(101.0)-101.0)*24.0),"in before the night is deep, both ways")
	check(Haul.when(-3.5).out==Haul.when(2.5-7.0+1.0).out and Haul.outward(-2.0) and not Haul.outward(-1.0),"days before the first spring too")
	var seen := {}
	for d in 40:
		var early := Haul.passengers(d+.1)
		check(early==Haul.passengers(d+.97),"as many in the evening as in the morning")
		check(early.n>=Haul.PLAN.passengers[0] and early.n<=Haul.PLAN.passengers[1],"about as many as planned")
		seen[early.n] = true
	check(seen.size()>3,"not the same number every day")

func places():
	for id in Haul.PLAN.stops:
		check(Residents.PEOPLE.has(id),"%s is somebody" % id)
		var near: Array = Haul.PLAN.stops[id].near
		var spot := Haul.point(Haul.nearest(Vector2(near[0],near[1])))
		check(spot.distance_to(Residents.PEOPLE[id].home)<18,"he stops where %s can see him" % id)
	check(Haul.point(0).distance_to(Residents.PEOPLE.quay.home)<8,"he starts beside Tarn")
	check(Haul.point(Haul.LENGTH).distance_to(Residents.PEOPLE.quartermaster.home)<12,"and ends beside Oswin")

func road():
	var m := Motion.new()
	m.index_map()
	for gate in m.map.gates:
		m.passes[Toll.key(gate.gate)] = true
	var tight := []
	var s := 0.0
	while s<=Haul.LENGTH:
		for out in [true,false]:
			var p := Haul.point(s)
			var way := Haul.ahead(s,out)
			var side := way.orthogonal()
			var bed := Haul.cart(s,out)
			var on := p.direction_to(bed)
			# Him, and the four corners of the cart.
			for q in [p,bed+on*1.5+side*.8,bed+on*1.5-side*.8,bed-on*1.5+side*.8,bed-on*1.5-side*.8]:
				if not m.clear_spot(q,0):
					tight.append([snappedf(s,1),q.round()])
		s += 1.0
	check(tight.is_empty(),"he and the cart fit everywhere: %d places, %s" % [tight.size(),str(tight.slice(0,12))])

func cost():
	var t := Time.get_ticks_usec()
	for i in 10000:
		var now := Haul.when(100.0+i*.0002)
		Haul.point(now.s)
	print("asking where he is: %.1f microseconds" % ((Time.get_ticks_usec()-t)/10000.0))
