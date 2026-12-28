# Whoever falls among the stones by night is dragged away (dragged.gd): only with nobody
# near, never into light, only so far, and always to where a friend can walk.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/dragged.gd
extends "res://tests/shun.gd"

const Dragged = preload("res://dragged.gd")
const Furrows = preload("res://furrows.gd")
const Services = preload("res://services.gd")
const Wisp = preload("res://wisp.gd")
const Protocol = preload("res://protocol.gd")

const Soundscape = preload("res://audio/soundscape.gd")

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	motion.index_map()
	everything = motion.map.dens
	var dens := everything.filter(func(d): return d.creature=="grafted")
	motion.map.dens = dens.slice(0,1)
	alone()
	somebody_near()
	by_a_light()
	by_day()
	away_home()
	drifting()
	shot_off()
	furrow()
	everywhere(dens)
	solo.call_deferred()

# Alone, in the game itself: the same, and one scrape for each pull.
func solo():
	Soundscape.force = true
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await physics_frame
	scene.set_physics_process(false)
	scene.clock.running = false
	scene.clock.hour = 23.5
	var at: Vector2 = scene.motion.map.dens.filter(func(d): return d.creature=="grafted")[0].at
	scene.motion.ensure_at(at)
	scene.motion.point = scene.motion.resume(at+Vector2(3,-7))
	scene.stream.update(scene.motion.point,false)
	scene.fight.populate()
	scene.fight.player.health = 0
	var from: Vector2 = scene.motion.point
	var ear = scene.get_node("Soundscape")
	var pulled := 0.0
	var scrapes := 0
	for i in 60*45:
		ear.trace.clear()
		scene._physics_process(DT)
		ear.observe(DT)
		scrapes += ear.trace.filter(func(t): return t[1]=="scrape").size()
		if scene.fight.hold and scene.fight.hold.held:
			pulled += DT
	check(scene.motion.point.distance_to(from)>8,"alone they are dragged as well (%.1f m)" % scene.motion.point.distance_to(from))
	check(absf(scrapes-pulled*Dragged.HEAVES/TAU)<=2,"a scrape for each pull (%d in %.0f s)" % [scrapes,pulled])
	check(scene.furrowed.size()>0,"and the furrow shows")
	Soundscape.force = false
	print("Dragged failures ",failures)
	quit(1 if failures else 0)

# Ada, fallen by the stones at night, and whoever else.
func down(who:=1,hour:=23.0) -> World:
	var w := fresh(hour,who)
	var a = w.people.Ada
	a.fight.motion.point = motion.resume(middle()+Vector2(3,-7))
	a.fight.player.health = 0
	for i in range(1,who):
		w.people[["Ada","Bo","Cy"][i]].fight.motion.point = motion.resume(middle()+Vector2(-20*i,-75))
	return w

func body(w) -> Vector2:
	return w.people.Ada.fight.motion.point

func hold(w):
	return w.people.Ada.fight.hold

# Whether somebody on foot gets from one place to another the way it was dragged.
func follows(from: Vector2,points: Array) -> bool:
	var walker := Motion.new()
	walker.map = motion.map
	walker.point = from
	var at := from
	for p in points:
		for k in 80:
			if at.distance_to(p)<.35:
				break
			at = motion.constrain(at,at.move_toward(p,.1),false)
		if at.distance_to(p)>1.2:
			return false
	return true

func alone():
	var w := down()
	var from := body(w)
	var path := [from]
	var most := [0.0]
	var last := [from]
	var held := [0.0]
	run(w,8.0)
	check(body(w)==from,"nobody is taken in the first moments")
	run(w,150.0,func():
		var p := body(w)
		most[0] = maxf(most[0],p.distance_to(last[0]))
		last[0] = p
		if hold(w) and hold(w).held:
			held[0] += DT
			w.people.Ada.fight.log_event("")
		if p.distance_to(path[-1])>.5:
			path.append(p))
	var far := body(w).distance_to(from)
	check(far>25,"they are dragged (%.1f m)" % far)
	check(body(w).x>from.x+20,"east (%.1f)" % (body(w).x-from.x))
	check(hold(w).gone<=Dragged.FAR+.1,"no further than so far (%.1f)" % hold(w).gone)
	check(most[0]<.04,"slowly, and never at a jump (%.3f m in a step)" % most[0])
	check(motion.clear_spot(body(w),0),"to ground that is clear")
	check(follows(from,path),"and a friend can walk after them")
	var one = w.habitat.actors.filter(func(s): return s.mood==Shun.HAUL)
	run(w,60.0)
	check(hold(w).done==false or hold(w).by==null,"then it lets go")
	var there := body(w)
	run(w,60.0)
	if hold(w).done:
		check(body(w)==there,"for good")
	check(w.habitat.actors.all(func(s): return s.decoy or s.unseen or s.mood in [Shun.HAUL,Shun.STONE]),"and nobody stands about (%s)" % [w.habitat.actors.filter(func(s): return not s.decoy and not s.unseen).map(func(s): return s.mood)])
	check(w.people.Ada.fight.player.health==0,"they are hurt no further")

func somebody_near():
	var w := down(2)
	var b = w.people.Bo.fight.motion
	b.point = motion.resume(body(w)+Vector2(-3,2))
	var from := body(w)
	run(w,40.0,func(): b.point = motion.resume(from+Vector2(-3,2)))
	check(body(w)==from,"nobody is taken from beside a friend")
	b.point = motion.resume(middle()+Vector2(-20,-75))
	run(w,45.0,func(): b.point = motion.resume(middle()+Vector2(-20,-75)))
	check(body(w)!=from and hold(w).held,"but they are when the friend has gone")
	var one = hold(w).by
	from = body(w)
	b.point = motion.resume(from+Vector2(-8,0))
	w.step()
	w.step()
	check(hold(w).by==null and one.mood!=Shun.HAUL,"and are let go when somebody comes")
	var lies := body(w)
	run(w,8.0,func(): b.point = motion.resume(lies+Vector2(-8,0)))
	check(body(w)==lies,"and lie still")

func by_a_light():
	var w := down(2)
	var b = w.people.Bo
	torch(b)
	run(w,40.0,func(): b.fight.motion.point = motion.resume(middle()+Vector2(-20,-75)))
	check(hold(w).held,"somebody with a torch far off changes nothing")
	# The light falls on them from further than anybody has to come.
	var was := body(w)
	var sight = w.habitat.roster.sight
	sight.fires.append([was+Vector2(0,1),Shun.TORCH,false,1.0])
	var after := Dragged.advance(w.people.Ada.fight,was,[],DT)
	check(after==was and hold(w).by==null,"any light that falls on them, and it lets go")
	check(not Dragged.may(w.people.Ada.fight,null,was+Vector2(3,0)),"and never into light")

func by_day():
	var w := down(1,12.0)
	var from := body(w)
	run(w,40.0)
	check(body(w)==from and hold(w)==null,"by day a stone is a stone")
	w = down()
	run(w,30.0)
	check(hold(w).held,"dragged")
	w.clock.hour = 9.0
	w.step()
	from = body(w)
	w.step()
	check(hold(w).by==null and body(w)==from,"until the morning")

func away_home():
	var w := down()
	run(w,30.0)
	check(hold(w).held,"dragged")
	var one = hold(w).by
	Services.depart(w.people.Ada.book)
	w.step()
	w.step()
	check(w.people.Ada.fight.player.health>0 and body(w).distance_to(middle())>150,"to ground at any moment")
	check(hold(w)==null and one.mood!=Shun.HAUL,"and it is left with nothing")

# As a light: the body goes, the thread leads to it, and there is a way back to it.
func drifting():
	var w := down()
	var a = w.people.Ada
	a.book.walks.tread(body(w))
	run(w,2.0)
	w.act(a,"wisp","on") if w.has_method("act") else Wisp.ask(w,a,"on")
	check(a.light!=null,"up as a light")
	var from := body(w)
	run(w,110.0)
	check(body(w).distance_to(from)>20,"dragged without them")
	check(a.light.home==body(w),"the thread leads to where they lie now")
	check(a.light.may(body(w)),"and they may go there")
	var way := from
	var open := true
	while way.distance_to(body(w))>1:
		way = way.move_toward(body(w),1.0)
		open = open and a.light.may(way)
	check(open,"all the way")

func shot_off():
	var w := down()
	run(w,30.0)
	var one = hold(w).by
	Shun.shot(w.people.Ada.fight,one)
	var from := body(w)
	run(w,1.0)
	check(hold(w).by!=one and body(w)==from,"an arrow makes it let go")

func furrow():
	var w := down()
	run(w,60.0)
	var f = w.furrows
	var now: float = w.habitat.roster.clock
	var sight = w.habitat.roster.sight
	check(f.lines.size()==1 and f.lines[0].points.size()>15,"a furrow in the needles")
	var on := body(w)
	var shows: Array = f.about(on,now,sight)
	check(shows and shows.all(func(piece): return piece.all(func(q): return Vector2(q.x,q.y).distance_to(on)<=Shun.DARK_SIGHT)),"in the dark no more of it is told than is seen")
	check(f.about(on+Vector2(-60,0),now,sight).is_empty(),"and from afar nothing")
	var day := Shun.Sight.new()
	day.look(12.0,0.0,now,[])
	check(f.about(on,now,day)[0].size()>shows[0].size(),"by day all of it")
	var back: Array = Furrows.unpack(Furrows.pack(f.about(on,now,day)))
	var off := 0.0
	for k in back[0].size():
		off = maxf(off,Vector2(back[0][k].x,back[0][k].y).distance_to(Vector2(f.about(on,now,day)[0][k].x,f.about(on,now,day)[0][k].y)))
	check(off<.05,"it crosses the network in one piece (%.3f m off)" % off)
	check(Furrows.pack(f.about(on,now,day)).size()<400,"and is small (%d bytes)" % Furrows.pack(f.about(on,now,day)).size())
	f.tidy(now+Furrows.LASTS+70)
	check(f.lines.is_empty(),"and after some minutes it is gone")

# From every den, from all round it: whoever is dragged ends where a friend can walk.
func everywhere(dens: Array):
	var e := Encounter.new(motion)
	var ways := []
	for d in dens:
		motion.ensure_at(d.at)
		for i in 12:
			var from := motion.resume(d.at+Vector2.from_angle(i*TAU/12)*(6+5*(i%4)))
			var sight = e.roster.sight
			sight.look(23.0,0.0,1.0,[])
			var h := Dragged.Hold.new()
			var s := Encounter.Creature.new(Encounter.KINDS.grafted.forms[0],from+Vector2(Dragged.ROPE,0))
			s.den = d.at
			s.sight = sight
			h.by = s
			h.held = true
			e.hold = h
			var p := from
			var path := [from]
			for t in 60*110:
				if h.by==null:
					break
				p = Dragged.pull(e,h,s,p,DT)
				h.since += DT
				if p.distance_to(path[-1])>.5:
					path.append(p)
			ways.append(h.gone)
			check(h.gone<=Dragged.FAR+.1 and p.distance_to(d.at)<=Dragged.LEASH+2,"%s %d: only so far" % [d.name,i])
			check(motion.clear_spot(p,0) and follows(from,path),"%s %d: a friend can follow" % [d.name,i])
	ways.sort()
	print("Dragged from %d places: %.0f m at least, %.0f in the middle, %.0f at most" % [ways.size(),ways[0],ways[ways.size()/2],ways[-1]])
	check(ways[ways.size()/2]>30,"mostly a good way")
