# Sample the same centre lines as landscape.gd. Keep a runner on the trail
# at full pace, facing forward, with full Balance. No attacks, body blocking
# or steering corrections. Measure the threat even after a lethal bite.
extends SceneTree

const Survey = preload("res://tests/landscape.gd")
const Encounter = preload("res://encounter.gd")
const Motion = preload("res://motion.gd")
const DT := 1.0/60
var failures := 0

func _initialize():
	var m := Motion.new()
	m.index_map()
	for route in Survey.ROUTES:
		for roll in [7,41,97]:
			run(m,route,roll)
	print("Danger failures ",failures)
	quit(1 if failures else 0)

func run(m: Motion,route: String,roll: int):
	var f := Encounter.new(m)
	f.spawn_rng.seed = roll
	f.rng.seed = roll
	f.populate()
	var path: Array = Survey.ROUTES[route]
	var dens := {}
	var damage := 0.0
	var near := 0
	var far := 0
	var near_metres := 0.0
	var far_metres := 0.0
	var worst_gap := 0.0
	var gap := 0.0
	for i in range(1,path.size()):
		var a := Vector2(path[i-1][0],path[i-1][1])
		var b := Vector2(path[i][0],path[i][1])
		var direction := a.direction_to(b)
		f.player.facing = direction
		var local := f.actors.filter(func(s):
			return s.alert or s.returning or s.point.distance_to(Geometry2D.get_closest_point_to_segment(s.point,a,b))<=Encounter.SLEEP)
		var walked := 0.0
		while walked<a.distance_to(b):
			m.point = a+direction*walked
			var step := m.max_speed*DT*Motion.pace(m.grade(m.point,direction))
			walked += step
			gap += step
			var close := m.point.distance_to(m.START)<600
			if close:
				near_metres += step
			else:
				far_metres += step
			for s in local:
				if Encounter.sleeps(s,m.point.distance_to(s.point)):
					continue
				f.advance_creature(s,DT)
				if not s.alert:
					continue
				var den: String = s.origin.get_slice("/",1)
				if not dens.has(den):
					dens[den] = true
					if close:
						near += 1
					else:
						far += 1
					worst_gap = maxf(gap,worst_gap)
					gap = 0
				if s.cooldown<=0 and m.point.distance_to(s.point)<s.definition.hold_off+.12:
					f.bite(s,m.point.direction_to(s.point))
					damage += f.player.vitality-f.player.health
					f.player.health = f.player.vitality
	worst_gap = maxf(gap,worst_gap)
	var nearby_rate := 1000*near/near_metres
	var distant_rate := 1000*far/far_metres
	print("%s seed %d: %d near, %d farther (%.1f vs %.1f dens/km), longest gap %.0fm, damage %.1f" % [route,roll,near,far,nearby_rate,distant_rate,worst_gap,damage])
	if distant_rate<nearby_rate*1.5 or worst_gap>500 or far<4 or damage<10:
		printerr("FAIL ",route," ",roll," ",dens.keys())
		failures += 1
