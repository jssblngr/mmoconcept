extends SceneTree

# How safe the supply road is for Barrow (0.77): days on the road with a traveller
# walking beside him, in the server's own code, each in another world. The traveller is
# never hurt here and never fights, so all that is measured is what the road does to him.
# About a minute a day: run shares side by side with from=N.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/barrow.gd -- [days=N] [from=N]

const Haul = preload("res://haul.gd")
const Coach = preload("res://coach.gd")
const Clock = preload("res://clock.gd")
const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const DT := 1.0/60

func _initialize():
	run.call_deferred()

func run():
	var days := 1
	var from := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("days="): days = int(arg.trim_prefix("days="))
		if arg.begins_with("from="): from = int(arg.trim_prefix("from="))
	var fell := 0
	for n in days:
		var got := day_out(from+n)
		fell += int(got.fell)
		print("day %d (%s): %s, %.0f Health lost, %d times something went for him, %d for whoever walked with him" % [from+n,"out" if (from+n)%2==0 else "back","he fell %.0f m from the pier" % got.s if got.fell else "he got there",got.lost,got.stopped,got.other])
	print("Barrow fell on %d of %d days" % [fell,days])
	# Once in a while is as it should be.
	var failures := int(fell>maxi(1,days/6))
	print("Barrow failures ",failures)
	quit(failures)

func day_out(n: int) -> Dictionary:
	var w := World.new(Motion.new(),"user://barrow-test-%d" % n)
	w.clock.running = false
	w.coach.rng.seed = n
	w.habitat.spawn_rng.seed = 500+n
	w.habitat.rng.seed = n
	w.habitat.populate()
	var g = w.guest()
	g.who = "Mara"
	g.peer = 7
	w.people[g.who] = g
	var day: float = 100.0+n+(Haul.PLAN.leaves-.05)/24.0
	w.clock.day = day
	w.clock.hour = fposmod(day,1.0)*24.0
	w.folk.start(w.clock.hour)
	g.fight.invincible = true
	var out := {"fell":false,"lost":0.0,"stopped":0,"other":0,"s":0.0}
	var last := -1.0
	var after := {}
	while day<Haul.arrives(100.0+n)+.002:
		day += DT/Clock.DAY
		w.clock.day = day
		w.clock.hour = fposmod(day,1.0)*24.0
		var s: float = w.coach.s if w.coach.fight else Haul.when(day).s
		g.fight.motion.point = Haul.point(s)-Haul.ahead(s,n%2==0)*3.0+Haul.ahead(s,true).orthogonal()*2.0
		g.fight.motion.velocity = Vector2.ZERO
		g.active = false
		g.fight.player.health = g.fight.player.vitality
		w.step()
		if not w.coach.fight:
			continue
		var health: float = w.coach.fight.player.health
		if last>=0 and health<last:
			out.lost += last-health
		last = health
		for c in w.habitat.roster.list:
			if c.alert and c.health>0 and not after.has(c.id):
				after[c.id] = true
				out["stopped" if c.quarry==Coach.WHO else "other"] += 1
		if w.coach.lies():
			out.fell = true
			out.s = w.coach.s
			break
	return out
