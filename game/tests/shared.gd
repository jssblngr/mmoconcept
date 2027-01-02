extends SceneTree
const World = preload("res://world.gd")
const Prediction = preload("res://prediction.gd")
const Protocol = preload("res://protocol.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Motion = preload("res://motion.gd")
const Places = preload("res://tests/places.gd")
const Residents = preload("res://residents.gd")
var failures := 0
var map = Motion.new()
# The middle of Pebblewick's West Pier deck over the bay.
const DECK := Vector2(1308,3928)

# Where to stand to talk to a resident; for Sella, inside the font's ring,
# as the old (48, 22) was.
func beside(id: String) -> Vector2:
	var place: Vector2 = Residents.PEOPLE[id].place
	if id=="care":
		return place+Vector2(1.45,-.7)
	for offset in [Vector2(0,1.25),Vector2(0,-1.25),Vector2(1.25,0),Vector2(-1.25,0)]:
		if map.clear_spot(place+offset):
			return place+offset
	return map.resume(place+Vector2(0,1.25))

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func run():
	var land = preload("res://landscape.gd").new()
	root.add_child(land)
	land.build(map)
	map.index_map()
	var w = World.new(map)
	check(w.join("Mara",2)=="" and w.join("Thorn",3)=="" and w.join("Finn",4)=="","arrival")
	check(w.join("Mara",5)!="" and w.join("../",5)!="","reject duplicate and invalid")
	var a = w.people.Mara
	var private_world = World.new(map,true)
	check(private_world.join("Mara",2)=="" and private_world.people.Mara.book.file!=a.book.file,"friend archive isolated")
	var scout = private_world.habitat.at_den("HighNorth")
	# Since 0.39 a creature far from every traveller sleeps (encounter.gd
	# SLEEP): it keeps still while Mara is at the font...
	private_world.people.Mara.fight.motion.point = map.map.font_point()
	var still: Vector2 = scout.point
	for i in 60:
		private_world.advance(scout)
	check(scout.asleep and scout.point==still,"a creature far from everyone sleeps")
	# ...and patrols on its own once she is near, though not near enough to
	# be noticed (30 m; 0.38 patrolled with her anywhere).
	private_world.people.Mara.fight.motion.point = map.resume(scout.home+Vector2(30,0))
	# Twenty seconds: one in two hundred has gone under 3 m in the first ten.
	var extent := 0.0
	for i in 1200:
		private_world.advance(scout)
		extent = maxf(extent,scout.point.distance_to(scout.home))
		check(map.clear_spot(scout.point),"patrol on open ground")
	check(extent>3 and extent<=scout.definition.patrol_reach+.01,"authority patrols away from players (%.1f m of %.1f)" % [extent,scout.definition.patrol_reach])
	var b = w.people.Thorn
	var c = w.people.Finn
	var m = a.fight.motion
	var n = b.fight.motion
	m.point = DECK
	n.point = DECK+Vector2(1,0)
	for i in 45:
		w.steer(a,i+1,Vector2.RIGHT,true)
		w.step()
	check(m.point.x<DECK.x+.23 and m.point.x>DECK.x,"block on bridge")
	var start: Vector2 = m.point
	w.pull(a)
	check(m.point.x==DECK.x+1 and n.point==start,"swap")
	w.pull(b)
	check(n.point==start,"swap cooldown")
	a.pulled = -200
	b.pulled = -200
	m.walls.append(Rect2(DECK.x+.5,DECK.y-1,.1,2))
	w.pull(a)
	check(n.point==start,"no swap across obstruction")
	m.walls.pop_back()
	a.book.profession = "Fighter"
	m.point = beside("captain")
	w.action(a,1,"meet","captain","")
	w.action(a,2,"answer","captain","Endurance")
	check(not a.book.focus,"pickup does not activate")
	w.action(a,3,"ledger","Endurance","train")
	check(a.book.focus=="Endurance","instruction")
	m.point = beside("factor")
	n.point = map.resume(m.point+Vector2(1,0))
	w.drops[90] = {"point":m.point,"items":["grain","grain"],"until":999}
	w.action(a,4,"gather","","")
	w.action(b,1,"gather","","")
	w.action(a,5,"meet","factor","")
	for i in 2:
		w.action(a,6,"answer","factor","grain")
	check(a.book.glints==2 and a.book.bag.grain==1 and b.book.bag=={"torch":3},"atomic pickup and retry")
	a.book.rats = 3
	m.point = beside("host")
	w.action(a,7,"meet","host","")
	w.action(a,8,"answer","host","pay")
	w.action(a,9,"answer","host","pay")
	m.point = beside("loom")
	w.action(a,10,"meet","loom","")
	w.action(a,11,"answer","loom","fern")
	check(a.book.glints==5 and not a.book.bag.has("fern"),"nobody sells a mantle")
	a.book.add("fern")
	w.action(a,12,"wear","fern","on")
	check(w.snapshot()[1].Mara[9]=="fern","wages and equipment")
	w.action(a,13,"body","","halfling_f")
	check(a.book.body==Wardrobe.PERSON,"who you are is settled aboard ship, not here")
	w.dev = true
	w.action(a,14,"body","","halfling_f")
	w.action(a,15,"body","","giant")
	var row: Array = w.snapshot()[1].Mara
	var wire: Array = Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(),w.habitat.actors),w.habitat.actors)
	check(a.book.body=="halfling_f" and row[25]=="halfling_f" and wire[1].Mara[25]=="halfling_f","body chosen, unknown refused, sent")
	var figures: Array = preload("res://painted.gd").CAST.keys()
	check(Wardrobe.BODIES.all(func(id): return id in figures) and figures.size()==Wardrobe.BODIES.size(),"server body list matches the models")
	var copy := Wardrobe.new()
	copy.restore_record(a.book.public_record())
	check(copy.body=="halfling_f","body kept in the record")
	var legacy: Dictionary = a.book.public_record()
	legacy.erase("body")
	copy.restore_record(legacy)
	check(copy.body=="human_m","older records are human")
	for old in Wardrobe.FORMER:
		legacy.body = old
		copy.restore_record(legacy)
		check(copy.body==Wardrobe.FORMER[old],"a body no longer made finds its nearest: "+old)
	w.action(a,16,"body","","human_m")
	w.dev = false
	m.point = beside("care")
	a.fight.player.health = 40
	w.action(a,17,"rest","","")
	for i in 60:
		w.step()
	check(abs(a.fight.player.health-50)<.01,"care")
	var spider = w.habitat.at_den("ReedSouth")
	spider.point = Places.BEAST
	spider.home = spider.point
	m.point = spider.point+Vector2.LEFT*1.25
	n.point = spider.point+Vector2.RIGHT*1.25
	c.fight.motion.point = spider.point+Vector2(0,-2)
	a.fight.rng.seed = 123
	b.fight.rng.seed = 456
	for i in 400:
		w.steer(a,i+100,m.point.direction_to(spider.point),true)
		w.steer(b,i+100,n.point.direction_to(spider.point),true)
		w.step()
		if not spider.health:
			break
	# 0.39: what a bristleback teaches a fresh traveller (40, and the capped
	# bonus for a creature above them: 50).
	var fresh_gain: int = Wardrobe.new().gain_for(spider.definition)
	check(not spider.health and a.book.practice==fresh_gain and b.book.practice==fresh_gain and c.book.practice==0,"contributors")
	check(a.book.lessons.Endurance==fresh_gain and absf(a.fight.player.vitality-102.98)<.01,"advancement")
	w.leave("Mara")
	var path = a.book.file
	var saved = FileAccess.get_file_as_string(path)
	var file = FileAccess.open(path+".new",FileAccess.WRITE)
	file.store_string("{")
	file.close()
	w = World.new(map)
	check(w.join("Mara",8)=="" and w.people.Mara.book.practice==fresh_gain and w.people.Mara.book.paid,"recover after restart")
	a = w.people.Mara
	# A bristleback at home beside her (the old town's first den was close).
	var near = w.habitat.at_den("ReedSouth")
	near.point = a.fight.motion.point+Vector2.RIGHT*1.25
	near.home = near.point
	near.den = near.point
	near.habitat = near.point
	w.step()
	w.leave("Mara")
	check(w.people.has("Mara") and not a.peer,"danger grace")
	check(w.join("Mara",9)=="" and w.people.Mara==a,"resume same body")
	a.fight.player.health = 0
	w.action(a,2,"return","","")
	check(a.fight.player.health==25 and a.fight.motion.point.distance_to(preload("res://earth.gd").lap(preload("res://earth.gd").STATUES[0]))<1.5,"wounded return")
	w.leave("Mara")
	# Every fortieth of the region's thousands (0.48).
	var fallen: Array = range(0,w.habitat.actors.size(),40).map(func(i): return w.habitat.actors[i])
	for s in fallen:
		s.health = 0
		# The Queen's timer runs over by up to its spread (0.49).
		s.dead_time = s.definition.respawn*(1+s.definition.get("respawn_spread",0.0))-.01
	w.step()
	check(fallen.size()>50 and fallen.all(func(s):return s.health>0),"empty world respawns")
	for ms in [0,50,100,150,225]:
		latency(ms)
	for population in [2,5,10,20,50,100]:
		load_sample(population)
	print("Shared failures ",failures)
	quit(1 if failures else 0)

func latency(ms):
	var w = World.new(map)
	w.habitat.spawn_rng.seed = 328
	w.habitat.populate()
	w.join("Trial",1)
	var g = w.people.Trial
	g.book.file = ""
	g.fight.rng.seed = 123
	# On the Highsward green with the first bristleback where the old town's
	# stood from its well: 3.6 m east and 14 m north.
	g.fight.motion.point = Places.OPEN
	var beast = w.habitat.at_den("ReedSouth")
	beast.point = Places.OPEN+Vector2(3.6,14)
	beast.home = beast.point
	beast.den = beast.point
	beast.habitat = beast.point
	beast.reset_patrol()
	var f = preload("res://encounter.gd").new()
	f.motion.share_map(map)
	var pred = Prediction.new()
	pred.accept(f,w.snapshot(g),"Trial")
	var rng = RandomNumberGenerator.new()
	rng.seed = 44
	var packets := []
	var errors := []
	var distances := []
	var corrections := 0
	var gaps := []
	var previous := 0
	for t in 720:
		var heading := Vector2.ZERO
		if t<117:
			heading = Vector2.DOWN
		elif t<146:
			heading = Vector2.ZERO
		elif f.at_den("ReedSouth").health:
			heading = f.motion.point.direction_to(f.at_den("ReedSouth").point)
		pred.predict(f,heading,true)
		if ms==0 or rng.randf()>.03:
			packets.append([t+delay(ms,rng),t+1,heading])
		for packet in packets.duplicate():
			if packet.size()==3 and packet[0]<=t:
				w.steer(g,packet[1],packet[2],true)
				packets.erase(packet)
		w.step()
		if t%3==0 and (ms==0 or rng.randf()>.03):
			packets.append([t+delay(ms,rng),w.snapshot(g)])
		for packet in packets.duplicate():
			if packet.size()==2 and packet[0]<=t:
				if pred.accept(f,packet[1],"Trial"):
					errors.append(pred.correction)
					if pred.correction>.02:
						corrections += 1
					gaps.append(t-previous)
					previous = t
				packets.erase(packet)
		distances.append(f.motion.point.distance_to(g.fight.motion.point))
	errors.sort()
	distances.sort()
	print("RTT ",ms," frames ",errors.size()," >2cm ",corrections," p95/max ",errors[int(errors.size()*.95)]," ",errors.back()," disagreement95 ",distances[684]," gap ticks ",gaps.max()," hp ",g.fight.player.health)
	if ms==0:
		# With nothing on the way, the client is where the server puts it,
		# in a fight as much as on the road (0.56).
		check(corrections<=5,"the client walks as the server does (%d of %d frames off)" % [corrections,errors.size()])
	check(w.habitat.at_den("ReedSouth").health==0 and g.book.practice==Wardrobe.new().gain_for(w.habitat.at_den("ReedSouth").definition) and distances.back()<2,"latency "+str(ms))

func delay(ms,rng):
	return maxi(0,roundi(ms*.03+rng.randf_range(-1.2,1.2))) if ms else 0

func load_sample(count):
	var w = World.new(map)
	for i in count:
		var g = World.Guest.new()
		g.fight.motion.share_map(map)
		g.fight.motion.point = Places.OPEN+Vector2(i%10*2,floori(i/10.)*2)
		g.fight.actors = w.habitat.actors
		g.fight.spiders = w.habitat.spiders
		g.book.bind(g.fight)
		g.peer = i+1
		g.dirty = false
		w.people["Guest"+str(i)] = g
	var samples := []
	var wire := []
	var bytes := 0
	for i in 90:
		for g in w.people.values():
			w.steer(g,i+1,Vector2.RIGHT,true)
		var start := Time.get_ticks_usec()
		w.step()
		samples.append(Time.get_ticks_usec()-start)
		if i%3==0:
			start = Time.get_ticks_usec()
			bytes = var_to_bytes(w.snapshot()).size()
			wire.append(Time.get_ticks_usec()-start)
	# Since 0.36 a viewer is sent only what lies within 50 m, packed by
	# protocol.gd, so the budget applies to that. The in-process frame above
	# keeps a slot for every creature in the world, grows with the number of
	# dens (0.39) and is only timed.
	if count==2:
		var viewed := Protocol.encode_snapshot(w.snapshot(w.people.values()[0]),w.habitat.actors).size()
		check(viewed<=1300,"two-player snapshot budget (%d bytes sent to one viewer)" % viewed)
	samples.sort()
	wire.sort()
	print("Synthetic ",count," tick median/p95 us ",samples[45],"/",samples[85]," snapshot median us ",wire[15]," bytes ",bytes)
	# 0.36 wire format: one packed snapshot per viewer, limited to 50 m.
	for layout in ["clustered","spread"]:
		if layout=="spread":
			var k := 0
			for g in w.people.values():
				g.fight.motion.point = Vector2(250+(k*37)%200,700-(k*53)%190)
				k += 1
		var sizes := []
		var start := Time.get_ticks_usec()
		for g in w.people.values():
			sizes.append(Protocol.encode_snapshot(w.snapshot(g),w.habitat.actors).size())
		var round_us := Time.get_ticks_usec()-start
		sizes.sort()
		var largest: int = sizes.back()
		if count<=10:
			check(largest<=1350,"packed snapshot fits one datagram with %d %s" % [count,layout])
		print("Packed ",count," ",layout," bytes median/max ",sizes[sizes.size()/2],"/",largest," all viewers us ",round_us," per-client kB/s ",snappedf(sizes[sizes.size()/2]*20/1024.0,.1)," fragments ",ceili(largest/1350.0))
