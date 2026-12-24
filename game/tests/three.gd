extends SceneTree

# The man in three blankets by Mab's fire: he sits, shivers and talks.
# godot --headless -s tests/three.gd
const World = preload("res://world.gd")
const Folk = preload("res://folk.gd")
const Voices = preload("res://voices.gd")
const Residents = preload("res://residents.gd")
const Services = preload("res://services.gd")
const Training = preload("res://training.gd")
const Content = preload("res://content.gd")
const Protocol = preload("res://protocol.gd")
const WHO := "three"
const MAB := "halfway"
var failures := 0

func check(ok: bool,what: String):
	if not ok:
		failures += 1
		push_error("FAIL "+what)

func _initialize():
	run.call_deferred()

func run():
	words()
	var motion = preload("res://motion.gd").new()
	motion.index_map()
	place(motion)
	evening(motion)
	talk(motion)
	await window()
	print("Three failures ",failures)
	quit(1 if failures else 0)

# Everything he may ever say, and what he never does.
func words():
	var he: Dictionary = Residents.PEOPLE[WHO]
	var said: Array = [he.hello]+he.topics.values()
	for mood in Voices.VOICES.greetings[WHO].values():
		said += mood
	for question in Voices.VOICES.topics[WHO].values():
		said += question
	var aloud: Array = Voices.VOICES.asides[WHO].map(func(one): return one if one is String else one.say)
	for e in Voices.VOICES.exchanges:
		for l in e.lines:
			if l[0]==WHO:
				aloud.append(l[1])
	var never := RegEx.create_from_string("(?i)wisp|forest|wood\\b|woods|spruce|\\blights?\\b|glow|others\\b|my pages|my book|about me\\b|brothers|sisters|o.clock|\\bhours?\\b|[0-9]|monday|sunday")
	for line in said+aloud:
		check(never.search(line)==null,"he never says that: "+line)
	var font := ThemeDB.fallback_font
	for line in aloud:
		check(line.length()<=Content.SPOKEN and font.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_CENTER,230,16).y<=font.get_height(16)*3+1,"fits the bubble: "+line)
	for line in said:
		check(line.length()<=Content.LINE,"fits the panel: "+line)
	check(aloud.size()>=18,"%d things to mutter" % aloud.size())
	check(not Training.COURSES.has(WHO) and not preload("res://wardrobe.gd").STOCK.has(WHO) and not preload("res://needs.gd").DATA.residents.has(WHO),"no trainer, no trader, no errand")
	print("lines · to you ",said.size()," · aloud ",aloud.size())

func place(motion):
	var folk := Folk.new(motion)
	var he: Dictionary = Residents.PEOPLE[WHO]
	var mab: Dictionary = Residents.PEOPLE[MAB]
	check(folk.spots["by Mab’s fire"].at==he.home and motion.clear_spot(he.home,0),"his place is one place, and open ground")
	var apart: float = he.home.distance_to(mab.home)
	check(apart>Residents.REACH and apart<4.2,"near enough to Mab to talk, far enough to be spoken to apart from her (%.1f m)" % apart)
	var fire := Vector2(3764,3876)
	check(he.home.distance_to(fire)<3.5 and he.home.distance_to(fire)>1.5,"by the fire and not in it")

# A day and a night beside the two of them, and somebody speaking to him.
func evening(motion):
	var folk := Folk.new(motion)
	folk.rng.seed = 2
	folk.clock = preload("res://clock.gd").new()
	for id in folk.lives.keys():
		if id not in [WHO,MAB]:
			folk.lives.erase(id)
	folk.start(12.0)
	var he: Dictionary = Residents.PEOPLE[WHO]
	var fire: Vector2 = he.home.direction_to(Vector2(3764,3876))
	var me: Vector2 = he.home+Vector2(-2,-1)
	var heard := {}
	var last := ""
	var mine := 0
	var twice := 0
	var both := 0
	for i in 60000:
		folk.step(.1,fposmod(12.0+i*.1/250.0,24.0),[me],{WHO:me} if i%600<100 else {})
		check(he.seated and he.place==he.home and not he.walking and he.heading.dot(fire)>.99,"he stays sitting, facing the fire")
		if failures:
			return
		for line in folk.said:
			if line[0]==WHO:
				mine += 1
				twice += int(line[1]==last)
				last = line[1]
			heard[line[1]] = true
		folk.said.clear()
	for e in Voices.VOICES.exchanges:
		if e.lines.any(func(l): return l[0]==WHO):
			both += int(e.lines.all(func(l): return heard.has(l[1])))
	check(both==3,"all three talks with Mab are heard (%d)" % both)
	check(mine>40 and heard.size()>18,"he talks to himself (%d, %d different)" % [mine,heard.size()])
	print("day and night · ",mine," lines of his, ",heard.size()," different, the same twice running ",twice)
	folk.home()
	check(he.seated,"sitting in a world that hasn't begun, too")

func talk(motion):
	var w = World.new(motion,"user://three-test/")
	check(w.join("Mara",1)=="" and w.join("Bo",2)=="","two travellers")
	var g = w.people.Mara
	w.clock.start(["hour=12"])
	w.folk.start(12.0)
	var he: Dictionary = Residents.PEOPLE[WHO]
	g.fight.motion.point = he.place+Vector2(-1.5,0)
	w.people.Bo.fight.motion.point = he.place+Vector2(-1.5,-2)
	check(w.action(g,1,"meet",WHO,"").message==he.hello,"first words")
	check(w.action(g,2,"meet",WHO,"").get("offers",[]).is_empty(),"nothing to buy, learn or do")
	var n := 3
	for question in he.topics:
		check(w.action(g,n,"answer",WHO,question).message==he.topics[question],question)
		n += 1
	check(w.action(g,n,"answer",WHO,"Were you one of the Requited?").message.begins_with("How strange?"),"and the next time, How strange?")
	var strange := 0
	for i in 200:
		strange += int("How strange" in Services.greet(g.book,WHO,{"hour":12.0}).message)
	check(strange==0,"never unasked")
	for viewer in w.people.values():
		var frame := Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(viewer),w.habitat.actors),w.habitat.actors)
		var row: Array = frame[8].filter(func(r): return r[0]==WHO)
		check(row.size()==1 and row[0][5] and row[0][1].distance_to(he.home)<.001,"everybody sees him sitting")
	g.fight.motion.point = Residents.PEOPLE[MAB].home+Vector2(1.2,0)
	check(Residents.nearest(g.fight.motion.point)==MAB,"Mab is spoken to beside him")
	check(w.action(g,n+1,"meet",MAB,"").has("message") and "Three" in w.action(g,n+2,"answer",MAB,"Who’s that in the blankets?").message,"and says who he is")

# As it is drawn: on the ground at once, shivering, and it is his head that turns.
func window():
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var he: Dictionary = Residents.PEOPLE[WHO]
	he.heading = he.home.direction_to(Vector2(3764,3876))
	scene.motion.point = he.place+Vector2(-1.5,0)
	scene.motion.ensure_at(scene.motion.point)
	scene.update_actions(.1)
	check("Three" in scene.action.text,"a prompt: "+scene.action.text)
	var actor = scene.neighbors.somebody(WHO)
	scene.neighbors.animate(scene.motion.point,1.0/60)
	var rig: Skeleton3D = actor.skeleton
	var hips := rig.find_bone("Hips")
	var head := rig.find_bone("Head")
	check(actor.acting!=null and rig.get_bone_pose_position(hips).y<.2,"sitting from the first moment (%.2f)" % rig.get_bone_pose_position(hips).y)
	var least := INF
	var most := -INF
	var jump := 0.0
	var before := rig.get_bone_global_pose(head)
	var turned := 0.0
	for i in 600:
		scene.neighbors.animate(scene.motion.point,1.0/60)
		var now := rig.get_bone_global_pose(head)
		if i>120:
			least = minf(least,now.origin.x)
			most = maxf(most,now.origin.x)
			jump = maxf(jump,now.origin.distance_to(before.origin))
		before = now
		turned = maxf(turned,absf(angle_difference(actor.rotation.y,-atan2(he.heading.x,he.heading.y))))
	check(jump>.0005 and jump<.02,"he shivers, a little (%.4f m a step)" % jump)
	check(turned<.02,"without spinning round to look at you (%.2f)" % turned)
	check(actor.acting.gaze!=null and absf(actor.acting._yaw)>.2,"though his head turns (%.2f)" % actor.acting._yaw)
	# He hums, then stops himself.
	scene.murmurs.say(WHO,"Mm-mm-mm. No. Stop that.")
	check(not scene.murmurs.bubbles.has(WHO),"first only the humming")
	scene.murmurs._process(scene.murmurs.HUMMED+.1)
	check(scene.murmurs.bubbles.has(WHO),"then the words")
	scene.murmurs.clear()
	scene.queue_free()
	await process_frame
