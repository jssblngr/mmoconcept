# SPOILERS for who teaches it. Borrowing and paying it back (loan.gd): how long, how much
# heavier a blow gets, what is owed, that nothing gets round owing it, spoilt and older
# saves, whom it is no use to, the thing in the Blackspruce, the bar, and the key that
# lends it for a try.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/loan.gd [-- part ...]
extends SceneTree

const Motion = preload("res://motion.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Archive = preload("res://archive.gd")
const Loan = preload("res://loan.gd")
const Shun = preload("res://shun.gd")
const Bar = preload("res://bar.gd")
const Services = preload("res://services.gd")
const World = preload("res://world.gd")
const Protocol = preload("res://protocol.gd")
const Picture = preload("res://picture.gd")
const Album = preload("res://album.gd")
const Places = preload("res://tests/places.gd")
const DT := 1.0/60
const PARTS := ["kindle","blows","arrows","ember","balance","falling","whose","records","flourish","two_healers","cold","teachers","shared","bars","solo"]

var failures := 0
var checks := 0
var motion := Motion.new()

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run_all.call_deferred()

func run_all():
	motion.index_map()
	var parts := OS.get_cmdline_user_args()
	for part in PARTS:
		if parts.is_empty() or part in parts:
			await call(part)
	print("Loans: %d checks, failures %d" % [checks,failures])
	quit(1 if failures else 0)

func book_of(role:="Fighter",id:="kindle") -> Wardrobe:
	var b := Wardrobe.new()
	b.profession = role
	b.bind(Encounter.new(motion,false))
	Loan.learn(b,id)
	return b

func near(a: float,b: float,by:=1e-3) -> bool:
	return absf(a-b)<=by

# Until it ends, in steps. How long that took.
func out(b) -> float:
	var steps := 0
	while b.loan.on and steps<60*300:
		Loan.run(b,DT)
		steps += 1
	return steps*DT

func kindle():
	var b := book_of()
	var p = b.fight.player
	check(p.kindled==1.0 and p.low==1.0,"nobody begins with any")
	check(Loan.begin(b,"kindle")==Loan.ALL.kindle.begins and b.borrowed()=="kindle","they knock and have it")
	check(near(p.kindled,1.5),"half as heavy again")
	check(Loan.begin(b,"kindle")==Loan.DATA.busy and near(b.loan.left,Loan.DATA.lasts),"asking again meanwhile gives nothing more")
	check(near(out(b),Loan.DATA.lasts,.05),"for fifteen seconds")
	check(p.kindled==1.0 and near(p.low,.75) and b.owing("kindle") and b.loan.sun==Loan.DATA.owes,"then all of it is owed")
	check(Loan.ALL.kindle.over in b.fight.events.back(),"and they are told")
	check(Loan.begin(b,"kindle")==Loan.ALL.kindle.again and b.borrowed()=="","that door doesn't open twice")
	var seconds := 0
	while not Loan.pay(b,1.0) and seconds<999:
		seconds += 1
	check(seconds+1==int(Loan.DATA.owes) and p.low==1.0 and not b.owing("kindle"),"two minutes later they are even: %d" % seconds)
	check(Loan.begin(b,"kindle")==Loan.ALL.kindle.begins,"and may knock again")

# One of these, that never falls and can't be missed.
func dummy(f,kind:="rat"):
	var s := Encounter.Creature.new(Encounter.FORMS.values().filter(func(d): return d.kind==kind)[0].duplicate(),f.motion.point)
	s.definition.bites = false
	s.definition.elusive = 0.0
	s.health = 1000000
	s.point = f.motion.point+Vector2(1,0)
	f.player.hand = 999.0
	f.player.miss = 0.0
	return s

# Health taken by so many blows.
func struck(b,s,blows: int) -> float:
	var before: float = s.health-s.pierced
	for i in blows:
		b.fight.blow(s,false,"",0)
	return (before-(s.health-s.pierced))/blows

func blows():
	for id in ["Sword","Dagger","Short"]:
		var b := book_of()
		b.arms = [id]
		b.blade = id
		b.apply_training()
		var s = dummy(b.fight)
		b.fight.rng.seed = 7
		var plain := struck(b,s,3000)
		b.fight.rng.seed = 7
		Loan.begin(b,"kindle")
		var warm := struck(b,s,3000)
		check(plain>0 and near(warm/plain,1.5,.01),"every blow of a %s does half as much again: %.3f, %.3f" % [id,plain,warm])

func arrows():
	for force: float in [.05,1.0]:
		var b := book_of()
		var s = dummy(b.fight)
		var before: float = s.health
		for i in 400:
			b.fight.pierce(s,force)
		var plain: float = before-s.health+s.pierced
		s.pierced = 0.0
		before = s.health
		Loan.begin(b,"kindle")
		var dealt := 0
		for i in 400:
			dealt += b.fight.pierce(s,force)
		check(near((before-s.health+s.pierced)/plain,1.5,.08),"and every arrow: %.2f of %.2f" % [before-s.health+s.pierced,plain])
		check(dealt==before-s.health and s.pierced<1.0,"and none of it waits in the wound for later")

# The creator chose their strength: near an ember a blow counts double, and no more.
func ember():
	var b := book_of()
	var f = b.fight
	var kind: Dictionary = Encounter.FORMS.values().filter(func(d): return Shun.is_one({"definition":d}))[0]
	var s = dummy(f,kind.kind)
	s.definition = kind.duplicate()
	s.definition.bites = false
	f.player.hand = 999.0
	var got := {}
	for lit_ in [false,true]:
		f.roster.sight.fires = [[s.point,1.0,true,1.0]] if lit_ else []
		for warm in [1.0,1.5]:
			f.player.kindled = warm
			s.pierced = 0.0
			s.health = 1000000
			f.rng.seed = 11
			for i in 2000:
				# The blow by itself: rung and struck have more to do with how it takes it.
				var soft: float = Shun.softened(f,s)
				s.pierced += soft*Loan.force(f.player,soft>=Shun.SOFT[1])
			got[[lit_,warm]] = s.pierced/2000.0
	check(near(got[[false,1.0]],1.0) and near(got[[false,1.5]],1.5),"away from an ember it is worth as much as anywhere: %s" % got)
	check(near(got[[true,1.0]],2.0) and near(got[[true,1.5]],2.0),"near one it adds nothing: %s" % got)

func balance():
	var b := book_of()
	var p = b.fight.player
	var times := []
	for owes in [false,true]:
		b.loan.sun = 60.0 if owes else 0.0
		Loan.settle(b)
		p.balance = 0.0
		var steps := 0
		while p.balance<p.capacity and steps<10000:
			p.steady(DT)
			steps += 1
		times.append(steps*DT)
	check(near(times[1]/times[0],1/.75,.01),"Balance comes back a quarter slower while they owe: %s" % [times])
	b.loan.sun = 60.0
	b.apply_training()
	check(near(p.low,.75),"and no lesson learned meanwhile makes that good")

func falling():
	var b := book_of()
	Loan.begin(b,"kindle")
	b.fight.player.health = 0.0
	check(Loan.run(b,DT) and b.loan.on=="" and b.loan.sun==Loan.DATA.owes,"it ends when they fall, and all of it is owed")
	check(Loan.begin(b,"kindle")=="" and b.loan.on=="","and nobody who lies there gets any")

func whose():
	var b := book_of("Traveller")
	Loan.begin(b,"kindle")
	check(near(b.fight.player.kindled,1.25),"a Traveller gets half of it")
	out(b)
	check(near(b.fight.player.low,.75) and b.loan.sun==Loan.DATA.owes_half,"and pays for half as long")
	b = book_of()
	b.lessons.Force = b.Training.threshold(65)
	b.lessons.Mending = b.Training.threshold(35)
	check(Loan.part(b,"kindle")==.5 and Loan.debt(b,"kindle")==Loan.DATA.owes_half,"so does a Fighter who stands between")
	b.lessons.Force = b.Training.threshold(70)
	b.lessons.Mending = b.Training.threshold(30)
	check(Loan.part(b,"kindle")==1.0 and Loan.debt(b,"kindle")==Loan.DATA.owes,"and not one who has two thirds on their own side")
	b = book_of("Healer")
	check(not Loan.has(b,"kindle") and Loan.begin(b,"kindle")=="" and b.fight.player.kindled==1.0,"nobody borrows at home")
	b = book_of()
	b.visits.clear()
	check(not Loan.has(b,"kindle") and Loan.begin(b,"kindle")=="","nor anybody who has not learned how")

func kept(b) -> Dictionary:
	return JSON.parse_string(JSON.stringify(b.as_they_stand()))

func back(data) -> Wardrobe:
	var b := Wardrobe.new()
	b.bind(Encounter.new(motion,false))
	b.restore_record(data)
	return b

func records():
	var archive := Archive.new()
	var b := book_of()
	check(not kept(b).has("sun"),"nobody who owes nothing is written down")
	Loan.begin(b,"kindle")
	Loan.run(b,3.0)
	var saved := kept(b)
	check(archive.valid(saved,Wardrobe.ITEMS,Wardrobe.LESSONS),"a save with it is a good one")
	var again := back(saved)
	check(again.loan.on=="" and again.loan.sun==Loan.DATA.owes and near(again.fight.player.low,.75) and again.fight.player.kindled==1.0,"whoever leaves while they have it comes back owing all of it")
	b.loan = {"on":"","left":0.0,"sun":47.0}
	check(back(kept(b)).loan.sun==47.0,"and whoever leaves owing comes back owing as much")
	var older := kept(b)
	older.erase("sun")
	check(back(older).loan==Loan.blank(),"a save from before is nobody owing anything")
	for spoilt in ["much",-3.0,1e9,[],{},true,null,NAN,INF]:
		check(Loan.read(spoilt)==Loan.blank(),"nor is a spoilt one: %s" % [spoilt])

# A healer with their hand on somebody, for so many seconds, or off them.
func press(b,patients: Array,on: bool,seconds: float):
	for i in roundi(seconds/DT):
		b.fight.care.advance(b.fight.player,DT)
		b.fight.care.press(b,b.fight.motion.point.direction_to(patients[0].motion.point) if on else Vector2.ZERO,on,patients,DT)
		for one in patients:
			Loan.grow(one,DT)
		if b.loan.on:
			Loan.run(b,DT)

func healer(ranks:=15) -> Wardrobe:
	var b := book_of("Healer","flourish")
	b.fight.motion = Motion.new()
	b.fight.motion.share_map(motion)
	b.fight.motion.point = Places.OPEN
	for skill in ["Mending","Kindling"]:
		b.lessons[skill] = b.Training.threshold(ranks)
	b.stone = true
	b.apply_training()
	b.fight.player.spirit = b.fight.player.spirit_max
	return b

func hurt(at: Vector2,health:=5.0):
	var f = Encounter.new(Motion.new(),false)
	f.motion.share_map(motion)
	f.motion.point = at
	f.player.vitality = 400.0
	f.player.health = health
	return f

func flourish():
	var b := healer()
	var p = b.fight.player
	var a = hurt(Places.OPEN+Vector2(.8,0))
	press(b,[a],true,2.0)
	check(a.player.grows.is_empty(),"without it nothing goes on")
	check(Loan.begin(b,"flourish")==Loan.ALL.flourish.begins,"a healer knocks at the Moon's")
	press(b,[a],true,1.0)
	check(Loan.ALL.flourish.mended in a.events,"whoever is touched feels it")
	var before: float = a.player.health
	var spirit: float = p.spirit
	var own: float = p.health
	press(b,[a],false,2.0)
	check(near(a.player.health-before,2*p.ally_rate*p.ember,.05),"and goes on at the healer's own speed: %.2f of %.2f" % [a.player.health-before,2*p.ally_rate])
	check(p.spirit>=spirit and p.health>=own,"which costs them nothing more")
	before = a.player.health
	press(b,[a],true,1.38)
	check(near(a.player.health-before,(1.38+1.0)*p.ally_rate*p.ember,.4),"touched and held is both together: %.2f" % (a.player.health-before))
	# Out of Spirit, and a touch is still a touch.
	var c = hurt(Places.OPEN+Vector2(0,.8))
	p.spirit = 0.0
	press(b,[c],true,.5)
	check(not c.player.grows.is_empty(),"a hand that has no Spirit left still starts it")
	c.player.health = 0.0
	press(b,[c],false,.1)
	check(c.player.health==0 and c.player.grows.is_empty(),"it raises nobody, and ends when they fall")
	press(b,[c],true,.5)
	check(c.player.grows.is_empty(),"nor does it take on somebody who lies there")
	var left: float = b.loan.left
	press(b,[a],false,left+.1)
	check(b.loan.on=="" and a.player.grows.is_empty(),"all of it ends with the fifteen seconds")
	before = a.player.health
	press(b,[a],false,2.0)
	check(a.player.health==before,"and nobody goes on after that")
	b = healer()
	a.player.health = 5.0
	Loan.begin(b,"flourish")
	press(b,[a],true,1.0)
	b.fight.player.health = 0.0
	Loan.run(b,DT)
	check(a.player.grows.is_empty(),"nor when the healer falls")
	b = healer()
	b.stone = false
	check(Loan.begin(b,"flourish")==Loan.ALL.flourish.hand and b.loan.on=="","it takes a hand with the ember in it")
	b = book_of("Traveller","flourish")
	check(not Loan.has(b,"flourish"),"and is nothing to somebody without one")

func two_healers():
	var a = hurt(Places.OPEN+Vector2(.8,0))
	var quick := healer(40)
	var slow := healer(5)
	for b in [slow,quick]:
		Loan.begin(b,"flourish")
		Loan.plant(b.fight,a)
	var before: float = a.player.health
	for i in 60:
		Loan.grow(a,DT)
	check(near(a.player.health-before,quick.fight.player.ally_rate*quick.fight.player.ember,.01),"two healers' never add up, and the quicker counts")
	var one := Loan.grow(a,DT)
	check(one[0]==quick.fight.get_instance_id(),"and it is that one's work")
	Loan.end(quick)
	before = a.player.health
	for i in 60:
		Loan.grow(a,DT)
	check(near(a.player.health-before,slow.fight.player.ally_rate*slow.fight.player.ember,.01),"until theirs is over")

func cold():
	var Moonlight = b_moon()
	var b := healer()
	Loan.begin(b,"flourish")
	Loan.run(b,1.0)
	var saved := kept(b)
	check(saved.moon.cold==Loan.DATA.owes and back(saved).fight.player.cold,"a healer who leaves with it comes back cold, though they were never in the pool")
	check(not Moonlight.been(back(saved)),"and nobody takes them for somebody who was")
	b.fight.events.clear()
	out(b)
	check(b.moon.cold==Loan.DATA.owes and b.fight.player.cold and Moonlight.COLD.feels in str(b.fight.events.back()),"over: cold for two minutes, in the same words as after moonlight")
	check(Loan.begin(b,"flourish")==Loan.ALL.flourish.again,"and nothing happens while they are")
	for i in int(Loan.DATA.owes):
		Moonlight.pass_by(b,1.0,23.0,1.0)
	check(not b.fight.player.cold and Loan.begin(b,"flourish")==Loan.ALL.flourish.begins,"until they are warm again")
	b = healer()
	b.moon.cold = 500.0
	check(Loan.begin(b,"flourish")==Loan.ALL.flourish.again,"nor may whoever is cold from their own light")
	b = healer()
	Loan.begin(b,"flourish")
	b.moon.on = true
	b.moon.cold = 600.0
	out(b)
	check(b.moon.cold==600.0,"and a short cold never cuts a long one off")
	var older := kept(healer())
	check(not older.has("moon"),"nobody who is warm is written down")

func b_moon():
	return load("res://moonlight.gd")

# Everything they answer, one after another, as the game or the server asks for it.
func talk(b,id: String,keys: Array) -> Array:
	var said := []
	for k in keys:
		said.append(Services.answer(b,id,k,true,{}).get("message",""))
	return said

func offered(b,id: String) -> Array:
	return Services.errands(b,id,{}).map(func(o): return o[0])

func teachers():
	var far := book_of()
	far.visits.assign([Loan.EARNED+"kindle"])
	ranked(far,"Fighter",2000)
	check(Loan.ALL.kindle.quest and Loan.ALL.flourish.quest,"both can be earned")
	Loan.ALL.kindle.quest = false
	check(offered(far,"spring").is_empty() and talk(far,"spring",[Loan.MARK+"kindle",Loan.MARK+"kindle yes"])==["",""] and not Loan.learned(far,"kindle"),"while that is shut the question comes up for nobody")
	Loan.ALL.kindle.quest = true
	for kind in Loan.ALL:
		var words: Dictionary = Loan.ALL[kind]
		var id: String = words.teacher
		var ask: String = Loan.MARK+kind
		var b := book_of(words.role)
		b.visits.clear()
		check(offered(b,id).is_empty(),"%s: nobody thinks of asking on their first day" % kind)
		check(talk(b,id,[ask,ask+" yes"])==["",""] and not Loan.learned(b,kind),"nor gets it by asking all the same")
		ranked(b,words.role,499)
		check(offered(b,id).is_empty() and talk(b,id,[ask,ask+" yes"])==["",""],"with 499 ranks nobody lets on that there is anything")
		ranked(b,words.role,500)
		check(b.ranks()==500 and offered(b,id)==[ask] and talk(b,id,[ask])[0].begins_with(words.soon if kind=="flourish" else b.Sunfire.WORDS.tells) and talk(b,id,[ask+" yes"])==[""] and not Loan.learned(b,kind),"with five hundred they are told not yet")
		b.visits.append(Loan.EARNED+kind)
		check(talk(b,id,[ask+" yes"])==[""] and not Loan.learned(b,kind),"and with the rest done nobody has it without having asked")
		var held: Dictionary = b.lessons.duplicate()
		check(talk(b,id,[ask])==[words.says] and offered(b,id)==[ask+" yes"],"but they are told how")
		check(talk(b,"quay",[ask+" yes"])==[""] or not Loan.learned(b,kind),"by nobody else")
		check(talk(b,id,[ask,ask+" yes"])==[words.says,words.learned] and Loan.has(b,kind),"and learn it")
		check(b.lessons==held and offered(b,id).is_empty(),"once, and it pulls at nothing")
		check(archive_ok(b),"and it is kept")
	var h := healer(250)
	h.visits.clear()
	check(talk(h,"spring",[Loan.MARK+"kindle"])==[Loan.ALL.kindle.wrong] and offered(h,"spring").is_empty(),"a healer lives there already, and hears it once")
	var f := book_of()
	f.visits.clear()
	ranked(f,"Fighter",500)
	check(talk(f,"tidekeeper",[Loan.MARK+"flourish"])==[Loan.ALL.flourish.wrong] and not Loan.learned(f,"flourish"),"and a Fighter smells of noon")
	var t := book_of("Traveller")
	t.visits.clear()
	t.lessons.Watch = t.Training.threshold(250)
	t.lessons.Tending = t.Training.threshold(250)
	t.visits.append(Loan.EARNED+"kindle")
	t.visits.append(Loan.EARNED+"flourish")
	var both: Array = talk(t,"spring",[Loan.MARK+"kindle",Loan.MARK+"kindle yes"])
	check(both[1]==Loan.ALL.kindle.learned+" "+Loan.ALL.kindle.halfway and Loan.has(t,"kindle"),"a Traveller gets what they can carry")
	check(talk(t,"tidekeeper",[Loan.MARK+"flourish",Loan.MARK+"flourish yes"])==[Loan.ALL.flourish.halfway,""] and not Loan.learned(t,"flourish"),"and nothing from the Moon, without an ember")
	t.visits.clear()
	t.heard.clear()
	check(talk(t,"tidekeeper",[Loan.MARK+"flourish"])==[Loan.ALL.flourish.halfway] and offered(t,"tidekeeper").is_empty() and not t.strays.asked,"which is said before they are sent for anything")
	check(book_of().Training.title("Kindling")=="Open Hand","Ena's first lesson has another name")

func ranked(b,role: String,many: int):
	var ranks := Loan.even(role,many)
	b.lessons = {"Endurance":0,"Poise":0}
	for skill in ranks:
		b.lessons[skill] = b.Training.threshold(ranks[skill])

func archive_ok(b) -> bool:
	b.practice = b.lessons.values().reduce(func(sum,xp): return sum+xp,0)
	return Archive.new().valid(kept(b),Wardrobe.ITEMS,Wardrobe.LESSONS)

var asked := 0
func act(w,g,verb: String,id:="",k:=""):
	asked += 1
	return w.action(g,asked,verb,id,k)

# On the server: who gets what, what is told and to whom, what mending teaches, and
# that signing out is no way round it.
func shared():
	var w = World.new(motion,"user://loans/")
	w.habitat.only([])
	w.clock.running = false
	w.clock.hour = 13.0
	w.weather.start(w.clock,["weather=clear"])
	for who in ["Mara","Thorn","Kit"]:
		check(w.join(who,w.people.size()+2)=="","join "+who)
	var m = w.people.Mara
	var t = w.people.Thorn
	var k = w.people.Kit
	for g in [m,t,k]:
		g.fight.motion.point = Places.OPEN+Vector2([m,t,k].find(g)*.8,0)
	t.book.profession = "Fighter"
	k.book.profession = "Fighter"
	m.book.profession = "Healer"
	m.book.lessons["Mending"] = m.book.Training.threshold(20)
	m.book.stone = true
	for g in [m,t,k]:
		g.book.apply_training()
	# Whoever has not learned it asks for nothing, whatever they call it.
	for id in ["kindle","flourish","","sun","loan kindle"]:
		check(act(w,t,"borrow",id,"on").is_empty() and t.book.loan.on=="" and t.fight.player.kindled==1.0,"asking gives nobody “%s”" % id)
	check(not t.book.view().has("loan"),"nor tells them of anything")
	Loan.learn(t.book,"kindle")
	Loan.learn(m.book,"flourish")
	act(w,t,"borrow","flourish")
	check(t.book.loan.on=="","nor somebody else's")
	act(w,t,"borrow","kindle")
	check(t.book.loan.on=="kindle" and near(t.fight.player.kindled,1.5) and t.book.view().loan==["kindle",[]],"whoever has learned it does")
	act(w,m,"borrow","flourish")
	t.fight.player.vitality = 400.0
	t.fight.player.health = 40.0
	t.sores = [{"kind":Encounter.FORMS.sow,"taught":1.0,"had":{},"aid":{},"tick":w.tick}]
	for i in 40:
		w.steer(m,i+1,Vector2(1,0),true)
		w.step()
	check(Loan.shown(m.book)==Loan.HANDS and Loan.shown(t.book)==Loan.WARM|Loan.GROWS,"the Moon's at her hands, and both on him")
	w.steer(m,41,Vector2.ZERO,false)
	for i in 3:
		w.step()
	var health: float = t.fight.player.health
	var spirit: float = m.fight.player.spirit
	var aid: float = m.mended.get("Thorn",[0,0.0])[1]
	for i in 60:
		w.step()
	check(near(t.fight.player.health-health,m.fight.player.ally_rate,.1),"he goes on when she has let go: %.2f of %.2f" % [t.fight.player.health-health,m.fight.player.ally_rate])
	check(m.fight.player.spirit>=spirit and near(m.mended.Thorn[1]-aid,t.fight.player.health-health,1.2),"at no cost, and it counts as hers: %.2f" % (m.mended.Thorn[1]-aid))
	var learned: int = m.book.practice
	for i in 240:
		w.step()
	check(m.book.practice>learned,"and teaches her as if she had held on")
	# What goes over the wire: to Kit, who only looks on, and to each of them.
	var stream := StreamPeerBuffer.new()
	stream.data_array = Picture.person_row(w,t,Vector2.ZERO).slice(2)
	check(w.row_of("Thorn")[45]==Loan.shown(t.book) and w.row_seen("Thorn")[45]==Loan.shown(t.book),"it is in his row")
	stream.data_array = Picture.person_row(w,t,Places.OPEN-Vector2(8,8))
	stream.get_u16()
	check(Album.read_person(stream,Places.OPEN-Vector2(8,8))[45]==Loan.WARM|Loan.GROWS,"and as others are told it")
	stream = StreamPeerBuffer.new()
	Protocol.put_row(stream,w.row_of("Mara"),w.habitat.actors)
	stream.seek(0)
	check(Protocol.get_row(stream,{})[45]==Loan.HANDS and stream.get_available_bytes()==0,"and in the older form")
	# And away.
	w.leave("Thorn")
	check(t.book.loan.on=="" and t.book.loan.sun==Loan.DATA.owes and t.fight.player.kindled==1.0,"signing out ends it, and all of it is owed")
	w.leave("Mara")
	check(m.book.moon.cold==Loan.DATA.owes and t.fight.player.grows.is_empty(),"hers too, and what goes on by it")
	var owed: float = t.book.loan.sun
	for i in 300:
		w.step()
	check(t.book.loan.sun==owed and w.join("Thorn",9)=="" and w.people.Thorn.book.loan.sun==owed,"none of which is paid by staying away")
	t = w.people.Thorn
	for i in 180:
		w.step()
	check(owed-t.book.loan.sun>=2 and t.fight.player.low<1 and t.book.view().loan==["",["kindle"]],"only by being here")
	act(w,t,"borrow","kindle")
	check(t.book.loan.on=="" and Loan.ALL.kindle.again in str(t.fight.events.back()),"and the door stays shut for whoever asks again")

func bars():
	check("kindle" in Bar.later("sword,torch,stone,bow,mend,still|",Bar.FIRST),"a bar from before will have it once it is learned")
	check(Bar.later("sword,torch,stone,bow,mend,still||2",Bar.FIRST)==["rod"],"and one it was taken off will not, and has only the rod to come (0.113)")
	check("still" in Bar.later("sword,torch,stone,bow,mend,",["sword","torch","stone","bow","mend",""]),"and the oldest still wait for the light")

func key(code: int,shift:=false):
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	event.shift_pressed = shift
	root.push_input(event)

func solo():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	if scene.voyage:
		scene.disembark()
	scene.motion.storey = 0
	scene.motion.point = Places.OPEN
	var book = scene.book
	book.file = "user://try.json"
	book.profession = "Healer"
	book.glints = 7
	book.apply_training()
	check(book.save(),"kept")
	var disk := FileAccess.get_file_as_string(book.file)
	var before := kept(book)
	for i in 3:
		await process_frame
	check(scene.bar.key_of("kindle")==0,"nobody sees it who hasn't got it")
	scene.dev.use("loan")
	for i in 3:
		await process_frame
	check(book.profession=="Fighter" and Loan.has(book,"kindle") and book.ranks()==500 and Loan.part(book,"kindle")==1.0,"borrowing: a Fighter of 500 ranks who has learned it")
	var slot: int = scene.bar.key_of("kindle")
	check(slot>0,"and finds it on their bar")
	key(KEY_0+slot)
	check(book.borrowed()=="kindle" and near(book.fight.player.kindled,1.5),"one key, and they have it")
	for i in 30:
		scene._physics_process(DT)
	check(scene.hero.loan and scene.hero.loan.visible and scene.hero.loan.level>.99,"and it is to be seen")
	for i in 60*15:
		scene._physics_process(DT)
	check(book.borrowed()=="" and book.owing("kindle") and scene.fight.player.low<1,"until they have burned low")
	for i in 60:
		scene._physics_process(DT)
	check(not scene.hero.loan.visible,"and then nothing is")
	var owed: float = book.loan.sun
	for i in 600:
		scene._physics_process(DT)
	check(near(owed-book.loan.sun,10.0,1.01),"it is paid by the second: %.1f" % (owed-book.loan.sun))
	key(KEY_0+slot)
	check(book.borrowed()=="" and Loan.ALL.kindle.again in str(scene.fight.events.back()),"and the door stays shut")
	scene.persist()
	check(FileAccess.get_file_as_string(book.file)==disk,"nothing of the try is saved")
	scene.fight.player.health = 0.0
	scene.dev.use("restart")
	await process_frame
	check(book.ranks()==500 and book.profession=="Fighter" and Loan.has(book,"kindle") and book.loan==Loan.blank() and scene.fight.player.low==1.0 and scene.fight.player.health==scene.fight.player.vitality,"a new start after a fall: well, owing nothing, and still the Fighter of the try")
	check(FileAccess.get_file_as_string(book.file)==disk,"and nothing of that is saved either")
	scene.motion.point = Places.OPEN
	scene.dev.use("loan")
	for i in 3:
		await process_frame
	check(book.profession=="Healer" and Loan.has(book,"flourish") and book.stone and scene.hurt_friends.friends.size()==3,"borrowing again: a healer, with three friends who are hurt")
	check(book.ranks()==500 and not scene.fight.player.low<1,"of 500 ranks, who owes nobody")
	slot = scene.bar.key_of("flourish")
	check(slot>0,"with it on their bar")
	key(KEY_0+slot)
	var friend = scene.hurt_friends.friends[1]
	for i in 60:
		scene.tend(scene.motion.point.direction_to(friend[0].motion.point),true,DT)
	scene.motion.point = friend[0].motion.point-scene.fight.player.facing*.8
	for i in 60:
		scene.tend(scene.fight.player.facing,true,DT)
	for i in 60:
		scene._physics_process(DT)
	check(friend[1].loan and friend[1].loan.covers() and scene.hero.loan.hands.level>.9,"it is to be seen on whoever goes on mending, and at the hands")
	scene.persist()
	check(FileAccess.get_file_as_string(book.file)==disk,"and nothing of that is saved either")
	scene.dev.use("loan")
	await process_frame
	check(scene.hurt_friends==null,"the friends go with the try")
	var after := kept(book)
	for data in [before,after]:
		data.erase("state")
	check(after==before and not scene.fight.player.low<1,"borrowing again: exactly as they were")
	if after!=before:
		for k in before:
			if after.get(k)!=before[k]:
				printerr("   ",k,": ",before[k]," is now ",after.get(k))
	check(FileAccess.get_file_as_string(book.file)!="" and book.save(),"and they are saved again from now on")
	scene.queue_free()
	await process_frame
