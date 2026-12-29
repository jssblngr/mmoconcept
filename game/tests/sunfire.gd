# SPOILERS. The Sun's fire that a Fighter carries to the kneeling company (sunfire.gd): what
# their teacher says and when, that a torch catches in the lighthouse and only by day, what
# puts that flame out and what doesn't, that the stones lead there, that the dead fire
# catches, who comes to it by night, saves, what is sent, and the key.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/sunfire.gd [-- part ...]
extends "res://tests/loan.gd"

const Sunfire = preload("res://sunfire.gd")
const Sunglass = preload("res://sunglass.gd")
const Torch = preload("res://torch.gd")
const Coal = preload("res://coal.gd")
const OURS := ["asking","catching","flame","shared_","kept_","road","company","called","told","served","played"]
const ASK := "loan kindle"

func run_all():
	motion.index_map()
	var parts := OS.get_cmdline_user_args()
	for part in OURS:
		if parts.is_empty() or part in parts:
			await call(part)
	print("Sunfire: %d checks, failures %d" % [checks,failures])
	quit(1 if failures else 0)

# Somebody with 500 ranks who has been told, with a torch in the left hand.
func sent(hers:=false,role:="Fighter") -> Wardrobe:
	var b := book_of(role)
	b.visits.clear()
	ranked(b,"Fighter",500)
	b.bag["torch"] = 3
	b.hold("torch","Left")
	b.fire.asked = true
	b.fire.hers = hers
	return b

func said(b) -> String:
	return str(b.fight.events)

func asking():
	for role in ["Fighter","Traveller"]:
		var b := book_of(role)
		b.visits.clear()
		ranked(b,"Fighter",499)
		check(offered(b,"spring").is_empty() and not Sunfire.on(b),"%s: below 500 ranks not a word" % role)
		ranked(b,"Fighter",500)
		check(offered(b,"spring")==[ASK] and talk(b,"spring",[Sunfire.KEY])==[""],"then one question")
		check(talk(b,"spring",[ASK])==[Sunfire.WORDS.tells] and b.fire.asked,"she says that something has to be brought")
		check(offered(b,"spring")==[ASK,Sunfire.KEY],"and can be asked what")
		for i in 2:
			check(talk(b,"spring",[Sunfire.KEY])==[Sunfire.WORDS.where],"which she says as often as asked")
		check(talk(b,"spring",[ASK])==[Sunfire.WORDS.again],"and that she won’t have them empty handed")
		check(talk(b,"spring",[ASK,ASK+" yes"])[1]=="" and not Loan.learned(b,"kindle"),"nothing is taught yet")
		check(talk(b,"tidekeeper",[Sunfire.KEY])==[""],"nobody else knows of it")
	var h := healer()
	h.visits.clear()
	ranked(h,"Healer",500)
	talk(h,"spring",[ASK])
	check(not h.fire.asked and talk(h,"spring",[Sunfire.KEY])==[""],"a healer isn’t sent")
	Loan.ALL.kindle.quest = false
	check(not Sunfire.on(sent()),"and while the switch is off nobody is")
	Loan.ALL.kindle.quest = true

# So long in the hall of the lighthouse, on the pale round.
func in_hall(g,b,hour: float,covered: float,seconds: float) -> Array:
	var all := []
	for i in roundi(seconds*60):
		for e in g.advance(DT,hour,covered,[["Bo",g.centre+Vector2(.8,-.6),0,Sunglass.brings(b)]]):
			all.append(e[0])
			if e[0]=="torch":
				Sunfire.light(b)
	return all

func catching():
	var g := Sunglass.new(motion.map)
	check(g.present(),"there is a lighthouse")
	var b := sent()
	check(in_hall(g,b,23.0,0.0,12.0)==["call"] and not b.fire.hers,"by night nothing, and the keeper says so once")
	g = Sunglass.new(motion.map)
	check(in_hall(g,b,12.0,1.0,12.0)==["call"] and not b.fire.hers,"nor under cloud")
	b.burned = 900.0
	var got := in_hall(g,b,12.0,0.0,14.0)
	check("torch" in got and got.count("torch")==1 and b.fire.hers and b.burned==0.0 and Sunfire.WORDS.lit in said(b),"while the Sun is on the glass it catches: %s" % [got])
	check(b.torch_told()>=Torch.HERS and is_equal_approx(b.torch_gives(),1.0),"and can be told from any other")
	b.hold("torch","")
	check(Sunglass.brings(b)==-1,"with none in the hand there is nothing to light")
	for who in [book_of(),sent(false,"Healer")]:
		who.bag["torch"] = 1
		who.hold("torch","Left")
		check(Sunglass.brings(who)!=3,"nobody else’s does")
	var done := sent()
	done.fire.done = true
	check(Sunglass.brings(done)!=3,"nor that of somebody who is done")
	# A coal waits meanwhile.
	var both := sent()
	both.coal = Coal.enough()
	check(Sunglass.brings(both)==3,"with a coal as well, what is in the hand comes first")
	both.fire.hers = true
	check(Sunglass.brings(both)==1,"and then the coal")

func flame():
	var b := sent(true)
	b.hold("torch","Right")
	Sunfire.tend(b)
	check(Sunfire.hers(b) and not Sunfire.WORDS.out in said(b),"it changes hands")
	b.burned = Torch.BURNS*.7
	check(Torch.next(b) and Sunfire.hers(b) and b.burned==0 and not Sunfire.tend(b),"the next is lit from it")
	b.burned = Torch.BURNS-Torch.GUTTERS-.5
	check(Torch.burn(b,1.0)==Sunfire.WORDS.next,"which is said when it gutters, to whoever has another")
	b.burned = Torch.BURNS-.5
	Torch.burn(b,1.0)
	check(not b.fire.hers and Sunfire.tend(b) and Sunfire.WORDS.out in said(b),"one that burns out was the last of it")
	check(b.hold("torch","Left") and not b.fire.hers and b.torch_told()<Torch.HERS,"and the next from the belt is an ordinary one")
	# Put out and lit again at once, in every way there is.
	for how in ["out","sheathe"]:
		b = sent(true)
		match how:
			"out": b.hold("torch","")
			"sheathe":
				b.hold("torch","Right")
				b.sheathe(true)
		b.hold("torch","Left")
		check(b.holding("torch")=="Left" and not b.fire.hers,"put away and lit again it is ordinary: "+how)
	b = sent(true)
	b.fight.player.health = 0
	Sunfire.tend(b)
	check(Sunfire.hers(b),"whoever falls holds on to it")
	b = sent(true)
	b.add("torch")
	check(Sunfire.hers(b),"and another at the belt does nothing to it")

# Fire is there to be shared, with whoever has been told to bring some.
func shared_():
	var s := Sunfire.new()
	var a := sent(true)
	var b := sent()
	var c := sent()
	c.fire.asked = false
	for one in [a,b,c]:
		one.fight.motion = Motion.new()
		one.fight.motion.share_map(motion)
		put(one,Places.OPEN)
	b.fight.motion.point += Vector2(4,0)
	b.burned = 500.0
	for i in 6:
		s.pass_on([a,b,c])
	check(not b.fire.hers and not c.fire.hers,"not from four metres off, and not for somebody who was never asked")
	b.fight.motion.point = Places.OPEN+Vector2(1.2,0)
	check(s.pass_on([a,b,c]).is_empty() and s.pass_on([a,b,c]).is_empty() and s.pass_on([a,b,c])==[b],"close by it takes a moment")
	check(b.fire.hers and b.burned==500.0 and Sunfire.WORDS.takes in said(b) and Sunfire.WORDS.gives in said(a) and Sunfire.hers(a),"then both burn with it, and theirs is as far down as it was")
	check(not c.fire.hers and s.pass_on([a,b,c]).is_empty(),"and nobody else's")
	for i in 3:
		Sunfire.rained_on(a,.5)
		Sunfire.rained_on(c,.5)
	check(said(a).count(Sunfire.WORDS.rain)==1 and not Sunfire.WORDS.rain in said(c),"it doesn't mind the rain, which is said once")

func kept_():
	var b := sent(true)
	var again := back(kept(b))
	check(again.fire.asked and Sunfire.hers(again) and not again.fire.done,"it is saved, and burns on")
	var out_ := kept(b)
	out_.worn.Left = ""
	out_.bag["torch"] = 3
	check(not back(out_).fire.hers,"but not without a torch in the hand")
	b.fire.hers = false
	b.fire.done = true
	check(back(kept(b)).fire.done,"what is done stays done")
	check(not kept(book_of()).has("fire"),"and nobody who was never asked is written down")
	for spoilt in ["x",3.0,null,[],{"hers":3,"done":"yes"}]:
		var got := Sunfire.read(spoilt,true)
		check(not got.hers and not got.done,"a spoilt one gives nothing: %s" % [spoilt])

# The stones lead there: from one the next is not far and can be walked to.
func road():
	var stones := []
	for key_ in motion.map.tile_keys:
		if key_.x<30 or key_.x>33 or key_.y<20 or key_.y>23:
			continue
		var scene: Node = load("res://world/tiles/%d_%d.tscn" % [key_.x,key_.y]).instantiate()
		for prop in scene.get_node("Props").get_children():
			if prop.scene_file_path.ends_with("deep/cairn.tscn"):
				stones.append([prop.number,Vector2(key_.x*192+prop.position.x,key_.y*192-prop.position.z),prop.pose])
			elif prop.scene_file_path.ends_with("deep/hearth.tscn") and String(prop.name)=="DeepHearth86":
				var at := Vector2(key_.x*192+prop.position.x,key_.y*192-prop.position.z)
				check(at.distance_to(Sunfire.hearth())<.1,"the fire is where the stones of it lie: %s" % at)
		scene.free()
	stones.sort()
	check(stones.size()==26 and stones[-1][2]=="over" and stones.filter(func(s): return s[2]=="over").size()==1,"%d stones, and on the last the sun over and over" % stones.size())
	var m := Motion.new()
	m.share_map(motion)
	var at := Vector2(5640,4186)
	var far := 0.0
	var widest := 0.0
	for s in stones+[[99,Sunfire.gap(),""]]:
		var way := walk(m,at,s[1],2.4 if s[0]<99 else .6)
		check(way>0,"from %s one can walk to stone %d at %s" % [at.round(),s[0],s[1].round()])
		far += way
		if s[0]>0:
			widest = maxf(widest,way)
		at = s[1]
	check(widest<100,"never more than %d m from one to the next" % widest)
	check(m.clear_spot(Sunfire.gap(),0),"and there is room for one more")
	print("From the fort's gate by the stones: %d m, %.0f s at a run" % [far,far/6.5])

# How far it is on foot, by the shortest way, or 0.
func walk(m,from: Vector2,to: Vector2,close: float) -> float:
	var g := AStarGrid2D.new()
	var box := Rect2(from,Vector2.ZERO).expand(to).grow(50)
	g.region = Rect2i(Vector2i(box.position),Vector2i(box.size))
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	for x in range(g.region.position.x,g.region.end.x):
		for y in range(g.region.position.y,g.region.end.y):
			var p := Vector2(x,y)
			g.set_point_solid(Vector2i(x,y),not m.clear_spot(p,0) and p.distance_to(from)>close)
	var best := g.get_point_path(Vector2i(from.round()),Vector2i(to.round()),true)
	if best.is_empty() or best[-1].distance_to(to)>close+1.0:
		return 0.0
	var far := 0.0
	for i in range(1,best.size()):
		far += best[i].distance_to(best[i-1])
	return maxf(far,.1)

func put(b,at: Vector2):
	b.fight.motion.ensure_at(at)
	b.fight.motion.storey = 0
	b.fight.motion.point = at
	b.fight.motion.velocity = Vector2.ZERO

func by_it(s,b,seconds: float,roster=null) -> Array:
	var all := []
	for i in roundi(seconds*60):
		all += s.step(DT,[["Bo",b]],roster)
	return all

func company():
	var s := Sunfire.new()
	var b := sent()
	put(b,Sunfire.gap())
	check(by_it(s,b,30.0)==[] and not b.fire.done and said(b).count(Sunfire.WORDS.cold)==1 and not s.busy(),"an ordinary flame does nothing, and that is said once")
	b = sent(true)
	put(b,Sunfire.gap()+Vector2(-6,2))
	check(by_it(s,b,30.0)==[] and not s.busy(),"nor hers from anywhere but the gap")
	put(b,Sunfire.gap())
	check(by_it(s,b,Sunfire.DATA.catches*.6)==[] and s.high>.1 and Sunfire.WORDS.taking in said(b),"there it begins to smoke")
	put(b,Sunfire.gap()+Vector2(0,-9))
	by_it(s,b,Sunfire.DATA.catches*.4)
	check(not s.busy() and not b.fire.done,"whoever goes away too soon begins again, with the same flame")
	check(b.fire.hers,"which still burns")
	put(b,Sunfire.gap())
	var done := by_it(s,b,Sunfire.DATA.catches+.1)
	check(done==["Bo"] and b.fire.done and not b.fire.hers and Sunfire.WORDS.caught in said(b),"and whoever stays has done it")
	check(b.holding("torch")!="" and not Sunfire.tend(b),"their torch burns on, like any other")
	by_it(s,b,3.0)
	check(s.high==1.0,"it stands high")
	put(b,Vector2(5640,4186))
	for i in roundi(Sunfire.DATA.burns*60/10.0)-60*3:
		s.step(DT*10,[],null)
	check(s.high>0 and s.burns<60,"for a quarter of an hour, whoever has gone")
	for i in 60*20:
		s.step(DT*10,[],null)
	check(not s.busy(),"and then it is out")
	# One lights it, and another comes while it burns.
	var c := sent(true)
	s.burns = 100.0
	put(c,Sunfire.gap())
	check(by_it(s,c,Sunfire.DATA.catches+.1)==["Bo"] and s.burns>800,"whoever brings theirs to one that burns has done it as well")
	var gone := sent(true)
	put(gone,Sunfire.gap())
	gone.fight.motion.storey = -1
	check(by_it(Sunfire.new(),gone,30.0)==[],"nobody does it from below")

func a_world(hour: float):
	var w = World.new(motion,"user://sunfire%d/" % randi())
	w.clock.running = false
	w.clock.hour = hour
	w.weather.start(w.clock,["weather=clear"])
	return w

func a_guest(w,who: String,b_at: Vector2,hers: bool):
	w.join(who,w.people.size()+2)
	var g = w.people[who]
	g.book.profession = "Fighter"
	ranked(g.book,"Fighter",500)
	g.book.visits.clear()
	g.book.bag["torch"] = 3
	g.book.hold("torch","Left")
	g.book.fire.asked = true
	g.book.fire.hers = hers
	put(g.book,b_at)
	g.fight.player.health = g.fight.player.vitality
	return g

# By night the nearest of them come to it, and by day nobody does.
func called():
	for hour in [12.0,23.0]:
		var w = a_world(hour)
		w.habitat.populate()
		var g = a_guest(w,"Bo",Sunfire.gap(),true)
		var near_ := 0
		var before := INF
		for i in 60*50:
			g.fight.player.health = g.fight.player.vitality
			put(g.book,Sunfire.gap())
			w.step()
			if g.book.fire.done and before==INF:
				before = i*DT
			var out_here := 0
			for s in w.habitat.roster.list:
				if Shun.is_one(s) and not s.unseen and not s.decoy and s.point.distance_to(Sunfire.hearth())<20:
					out_here += 1
			near_ = maxi(near_,out_here)
		check(g.book.fire.done and absf(before-Sunfire.DATA.catches)<1.5,"at %d o'clock it catches after %.0f s" % [hour,before])
		check(near_==0 if hour<20 else near_>=2,"%d of them come to it at %d" % [near_,hour])
		check(w.sunfire.high==1.0 and (hour<20 or w.habitat.roster.sight.fires.size()==2),"and it is a light to them like any other")

func told():
	var b := sent()
	check(Sunfire.welcome(b,"spring")=="","nobody has smelled of anything yet")
	b.fire.done = true
	b.fight.player.health = 0.0
	b = back(kept(b))
	Services.depart(b)
	check(b.fire.done,"whoever falls on the way home has still done it")
	check(Sunfire.welcome(b,"tidekeeper")=="","and nobody else notices")
	var hello: Dictionary = Services.greet(b,"spring",{"hour":12.0})
	check(hello.message==Sunfire.WORDS.smoke and Loan.EARNED+"kindle" in b.visits,"she does")
	check(Services.greet(b,"spring",{"hour":12.0}).message!=Sunfire.WORDS.smoke,"once")
	check(offered(b,"spring")==[ASK] and talk(b,"spring",[ASK,ASK+" yes"])==[Loan.ALL.kindle.says,Loan.ALL.kindle.learned] and Loan.learned(b,"kindle"),"and then she teaches it")
	check(offered(b,"spring").is_empty(),"and that is that")

func served():
	var w = a_world(12.0)
	w.habitat.only([])
	var a = a_guest(w,"Ada",Sunfire.gap()+Vector2(0,-20),false)
	var b = a_guest(w,"Bo",Sunfire.gap()+Vector2(0,-14),true)
	for verb in ["sunfire","fire","light","torch","rekindle"]:
		act(w,a,verb,"torch","hers")
	act(w,a,"wear","torch","hers")
	act(w,a,"answer","spring",Sunfire.KEY)
	act(w,a,"meet","spring")
	check(not a.book.fire.hers and not a.book.fire.done and Loan.EARNED+"kindle" not in a.book.visits,"nobody has it by saying so")
	w.step()
	for g in [a,b]:
		check(w.row_of(g.who)[44]==(3.0 if g==b else 1.0),"what a torch burns with goes with what it gives")
	check(b.book.view().get("hers")==true and not a.book.view().has("hers") and not b.book.view().has("fire"),"its owner is told, and no more than that")
	for gives in [1.0,.5,Torch.LAST]:
		for hers in [true,false]:
			check(absf(Protocol.torch_from(Protocol.torch_byte(Torch.told(gives,hers)))-Torch.told(gives,hers))<.02,"and it goes over the wire: %.2f %s" % [gives,hers])
	put(b.book,Sunfire.gap())
	for i in 60*24:
		w.step()
	check(b.book.fire.done and not a.book.fire.done,"on the server it catches for whoever brought it")
	for g in [a,b]:
		check(w.snapshot(g)[14].get("hearth",0.0)==1.0,"and both see it burn")
	var s := StreamPeerBuffer.new()
	Protocol.put_glass(s,[],0.0,.5)
	s.seek(0)
	check(absf(Protocol.get_glass(s)[2]-.5)<.01,"as is said on the wire")
	put(a.book,Places.OPEN)
	w.step()
	check(not w.snapshot(a)[14].has("hearth"),"whoever is far away is told nothing of it")
	# A bow takes both hands.
	b.book.fire.done = false
	b.book.fire.hers = true
	b.book.visits.append(b.fight.archery.LOAN)
	check(b.book.take_bow(true) and b.book.take_bow(false) and b.book.hold("torch","Left") and not b.book.fire.hers,"whoever takes up a bow has put it out")
	# Rain puts out an ordinary one.
	put(b.book,Places.OPEN+Vector2(3,0))
	w.weather.start(w.clock,["weather=storm"])
	b.book.fire.hers = true
	a.book.hold("torch","Left")
	for i in 60*240:
		w.step()
	check(a.book.holding("torch")=="" and Sunfire.hers(b.book),"rain puts out any but hers")
	w.leave("Bo")
	check(back(kept(b.book)).fire.hers,"and it burns when they come back")

func played():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	if scene.voyage:
		scene.disembark()
	scene.motion.storey = 0
	scene.motion.point = Places.OPEN
	scene.clock.hour = 13.0
	var book = scene.book
	book.file = "user://try.json"
	book.save()
	var disk := FileAccess.get_file_as_string(book.file)
	var before := kept(book)
	for i in 4:
		scene.dev.use("errand")
		await process_frame
	check(scene.motion.point.distance_to(scene.glass.centre)<Sunglass.HALL and Sunfire.wants(book) and scene.clock.hour==12.0,"the errands, the fourth time: in the lighthouse at noon, torch in hand")
	scene.motion.point = scene.glass.centre+Vector2(.6,.4)
	for i in 60*7:
		scene._physics_process(DT)
	check(Sunfire.hers(book) and scene.hero.torch.hers,"it catches, to be seen")
	scene.toggle_torch(false)
	check(Sunfire.hers(book) and Sunfire.WORDS.flame in said(book),"F only warns the first time")
	scene.toggle_torch(false)
	check(book.holding("torch")=="" and not Sunfire.hers(book),"and puts it out the second")
	scene.toggle_torch(false)
	scene.toggle_torch(false)
	check(book.holding("torch")=="","an ordinary one goes out at once")
	scene.toggle_torch(false)
	Sunfire.light(book)
	scene.toggle_torch(false)
	scene._asked -= scene.SURE+1
	scene.toggle_torch(false)
	check(Sunfire.hers(book),"and whoever asks again much later is warned again")
	# Everything else that would do it, by a key or a click.
	book.visits.append(scene.fight.archery.LOAN)
	book.visits.append("unbound_moonstone")
	for what in ["bow","empty hand","sword beside an ember","weapon beside an ember"]:
		scene._asked = -scene.SURE
		scene.fight.archery.take_up(false)
		book.show_stone(false)
		scene.fight.player.sheathed = false
		book.bag["torch"] = 3
		book.hold("torch","Left" if what=="bow" else "Right")
		if "ember" in what:
			check(book.show_stone(true) and book.holding("torch")=="Right","an ember in the left")
		Sunfire.light(book)
		scene.fight.events.clear()
		var act_ := func():
			match what:
				"bow": scene.toggle_bow()
				"empty hand": scene.draw_blade(false)
				"sword beside an ember": scene.draw_blade(true)
				_: scene.take_arm(book.wielded())
		act_.call()
		check(Sunfire.hers(book) and Sunfire.WORDS.flame in said(book),"%s: warned" % what)
		act_.call()
		check(not Sunfire.hers(book) and book.holding("torch")=="","%s: and then done" % what)
	book.show_stone(false)
	scene.fight.archery.take_up(false)
	book.hold("torch","Right")
	Sunfire.light(book)
	scene.draw_blade(true)
	check(Sunfire.hers(book) and book.holding("torch")=="Left","where there is a hand left for it nobody is warned")
	for hour in [12.0,23.0]:
		scene.dev.use("errand")
		await process_frame
		check(Sunfire.hers(book) and scene.clock.hour==hour and scene.motion.point.distance_to(Sunfire.TRY)<4,"then on the lane by the last candles, at %d" % hour)
	put(book,Sunfire.gap())
	for i in 60*24:
		scene.fight.player.health = scene.fight.player.vitality
		put(book,Sunfire.gap())
		scene._physics_process(DT)
		scene.hearth_view.advance(scene.motion.point,DT)
	check(book.fire.done and scene.hearth_view.glow>.9 and scene.hearth_view.flame.visible,"it burns")
	scene.dev.use("errand")
	await process_frame
	check(Services.greet(book,"spring",{"hour":12.0}).message==Sunfire.WORDS.smoke and scene.motion.point.distance_to(scene.Residents.PEOPLE.spring.place)<5,"then their teacher")
	check(FileAccess.get_file_as_string(book.file)==disk,"nothing is written meanwhile")
	scene.dev.use("errand")
	await process_frame
	var after := kept(book)
	for data in [before,after]:
		data.erase("state")
	check(after==before and scene.motion.point.distance_to(Places.OPEN)<1 and absf(scene.clock.hour-13.0)<.1,"and then back, as they were, where and when they were")
	scene.queue_free()
	await process_frame
