# M3 The forge (docs/crafting/forge.md): the metal, the smith's hands, company,
# strangers, what is sent, how it stands in the yard, and the game measured
# with simulated smiths.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/forge.gd
# Name parts to run only those: -- metal hands company strangers yard solo smiths learning
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Protocol = preload("res://protocol.gd")
const Hands = preload("res://making/hands.gd")
const Forge = preload("res://making/forge.gd")
const Bench = preload("res://tests/making/bench.gd")
const Smiths = preload("res://tests/making/smiths.gd")
const DT := 1.0/60
const ID := "yard_anvil"

var failures := 0
var request := 0
var made_worlds := 0
var ground: Motion
var tuning: Dictionary
var at: Vector2
var along: Vector2
var facing: Vector2

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	tuning = Hands.KINDS.forge.tuning
	at = Hands.KINDS.forge.works[ID].at
	along = Vector2.from_angle(deg_to_rad(tuning.turn))
	facing = Vector2(along.y,-along.x)
	var wanted := OS.get_cmdline_user_args()
	for part in ["metal","hands","company","strangers","yard","solo","smiths","learning"]:
		if wanted.is_empty() or part in wanted:
			var start := Time.get_ticks_msec()
			await call(part)
			print("  ",part," ",Time.get_ticks_msec()-start," ms")
	print("Forge failures ",failures)
	quit(1 if failures else 0)

func anvil(seeded:=1) -> Forge:
	var w := Forge.new()
	w.tuning = tuning
	w.at = at
	w.rng.seed = seeded
	w.ready()
	return w

# A plain bar, as hot as said all along.
func bar(warm: float) -> Forge:
	var w := anvil()
	for i in Forge.PIECES:
		w.thick[i] = 1.0 if i<7 else 0.0
		w.heat[i] = warm if i<7 else 0.0
		w.flaw[i] = 0.0
	return w

func world():
	made_worlds += 1
	if not ground:
		ground = Motion.new()
		ground.index_map()
	var m := Motion.new()
	m.share_map(ground)
	m.made = {}
	var w = World.new(m,"user://forge-%d" % made_worlds)
	for s in w.habitat.actors:
		s.health = 0
		s.dead_time = -1e6
	return w

func join(w,who: String,point: Vector2):
	check(w.join(who,w.people.size()+2)=="","join "+who)
	var g = w.people[who]
	g.fight.motion.point = point
	g.halt()
	return g

func ask(w,g,key: String):
	request += 1
	w.action(g,request,"work",ID,key)

func steps(w,count: int,steering:={}):
	for i in count:
		for g in steering:
			w.steer(g,g.sequence+1,steering[g],false)
		w.step()

func point(place: float,weight: float) -> Vector2:
	var angle := atan((place-Forge.CENTRE)*tuning.piece/tuning.stand)
	return (facing*cos(angle)+along*sin(angle))*(.08+.86*weight)

# ---------------------------------------------------------------- the parts

func metal():
	# Nothing is ever made, wherever and however it is struck.
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var drift := 0.0
	var least := 0.0
	for round_ in 20:
		var w := anvil(round_)
		for i in Forge.PIECES:
			w.heat[i] = rng.randf_range(0,1.1) if w.thick[i]>0 else 0.0
		var before := w.metal()
		for blow in 60:
			w.hit(rng.randf_range(0,11),rng.randf(),rng.randf_range(1,1.3))
			least = minf(least,w.thick.min())
			if w.heat.any(func(v): return v<0 or v>1.2 or not is_finite(v)):
				drift = 99
		drift = maxf(drift,absf(w.metal()-before))
	check(drift<1e-6 and least>-1e-9,"a blow never makes or loses metal (%s, least %s)" % [drift,least])
	# Hot moves, dull hardly, and the brighter side takes more.
	var took := []
	for warm in [.2,.45,.65,.9]:
		var w := bar(warm)
		w.hit(3,1)
		took.append(1-w.thick[3])
	check(took[0]<.01 and took[1]<took[2]*.5 and took[2]<took[3] and took[3]>.25,"the brighter the farther it goes (%s)" % [took])
	var w := bar(.5)
	for i in range(4,7):
		w.heat[i] = .9
	w.heat[3] = .7
	w.hit(3,1)
	var right: float = w.thick[4]+w.thick[5]-2.0
	var left: float = w.thick[1]+w.thick[2]-2.0
	check(right>left*3,"it runs to the brighter side (%.3f against %.3f)" % [right,left])
	w = bar(.85)
	w.hit(6,1)
	check(w.thick[7]>.05 and w.heat[7]>.7,"and out past the end, still hot")
	w = bar(.9)
	w.hit(0,1)
	check(w.thick[0]<1 and absf(w.metal()-7)<1e-6,"nothing leaves by the eye")
	# Light evens, heavy leaves a dent. Both are needed.
	w = bar(.7)
	w.hit(3,1)
	var dent: float = w.thick[4]-w.thick[3]
	for i in 4:
		w.hit(3.5,.2)
	check(w.thick[4]-w.thick[3]<dent*.6,"light blows take a dent out (%.2f to %.2f)" % [dent,w.thick[4]-w.thick[3]])
	w = bar(.7)
	var before_ := Forge.off(w.thick)
	for i in 30:
		w.hit(i%7,.2)
	check(Forge.off(w.thick)>before_*.8,"but can't shape a bar on their own (%.2f off)" % Forge.off(w.thick))
	# Struck on the end it gets shorter, and swells where it is brightest.
	w = bar(0)
	w.heat[1] = .9
	w.heat[2] = .9
	check(w.on_end(8) and not w.on_end(6.4),"past the end is the end")
	for i in 3:
		w.hit(8,1)
	check(w.thick[1]+w.thick[2]>2.4 and w.thick[4]<1.05 and absf(w.metal()-7)<1e-6 and w.thick[6]<.6,"a blow on the end swells the bright part, whatever the end is like (%s)" % [w.thick])
	w = bar(.1)
	for i in 6:
		w.hit(9,1)
	check(not w.cracked() and w.last[2]!=Forge.CRACK and absf(w.thick[6]-1)<.01,"cold all through it only clanks")
	# Cold iron cracks, a seam closes bright.
	w = bar(.1)
	var fell := []
	for i in 6:
		fell.append(w.hit(3,1))
	check(fell[0]==Forge.DULL and Forge.CRACK in fell and fell.find(Forge.CRACK)>=1 and w.cracked(),"cold iron warns, then cracks (%s)" % [fell])
	w = bar(.1)
	for i in 20:
		w.hit(3,.2)
	check(not w.cracked(),"tapping it cold does no harm")
	w = bar(.9)
	w.flaw[4] = .5
	check(w.hit(4,.6)==Forge.CLOSED and w.flaw[4]==0,"a seam is closed at yellow")
	w = bar(.4)
	w.flaw[4] = .5
	for i in 3:
		w.hit(4,1)
	check(w.cracked(),"and opens when struck dull")
	# The fire.
	w = bar(0)
	for i in 60*30:
		w.draught = 0
		w.soak(DT,3)
	check(w.heat.max()<1 and w.heat.max()>.8 and w.burnt==0,"blown gently it can be left and never burns (%.2f)" % w.heat.max())
	check(w.heat[3]>w.heat[6]*1.4 and w.heat[6]>.1,"the heat is where it was laid, and creeps")
	w = bar(0)
	w.thick[6] = .3
	var first := -1
	var seconds := 0.0
	while seconds<20 and first<0:
		w.draught = 1
		w.soak(DT,4)
		seconds += DT
		for i in 7:
			if w.heat[i]>1 and first<0:
				first = i
	check(seconds>2.0 and seconds<9,"blown hard it burns, but not before there is time to see it (%.1f s)" % seconds)
	for i in 60*6:
		w.soak(DT,4)
	check(w.burnt>.1 and w.metal()<6,"and is eaten")
	var thin := bar(.8)
	thin.thick[6] = .25
	thin.heat[5] = .8
	for i in 60*5:
		thin.cool(DT)
	check(thin.heat[6]<thin.heat[2]-.05 and thin.heat[2]>.5,"thin metal goes dark first, and a heat lasts (%.2f, %.2f)" % [thin.heat[6],thin.heat[2]])
	# Colours are words, and the words change where the picture does.
	check([.1,.4,.65,.9,1.05].map(func(v): return Forge.colour(v))==["dark","red","orange","yellow","white"],"every colour has its word")
	for v in range(0,110):
		w = bar(v*.01)
		w.plunge()
		check((w.quench==Forge.SOFT)==(Forge.colour(v*.01)=="dark") and (w.quench==Forge.GOOD)==(Forge.colour(v*.01) in ["red","orange"]),"the quench goes by the colour the line showed (%d)" % v)
	# The quench, three ways, and words that come only from the shape.
	for ending in [[.2,Forge.SOFT],[.5,Forge.GOOD],[.9,Forge.HARD]]:
		w = bar(ending[0])
		w.plunge()
		check(w.quench==ending[1] and w.state==Forge.DONE,"quenched at %s (%d)" % ending)
	var seen := {}
	for shape in [[Forge.CHALK,"keen"],[[1.3,1.35,1.4,1.1,.7,.5,.4,.3,.15,0,0],"heavy"],[[.9,1.0,1.0,.95,.95,.85,.7,.5,.45,0,0],"stout"],[[.9,1.0,1.0,.95,.95,.85,.7,.5,.45,0,0],"light"]]:
		w = bar(.5)
		w.thick = shape[0].duplicate()
		check(shape[1] in w.leanings() and w.leanings().size()<=2,"%s is told from the shape (%s)" % [shape[1],w.leanings()])
		w.plunge()
		seen[w.verdict] = true
		check(w.verdict.length()<110 and not RegEx.create_from_string("[0-9%]").search(w.verdict+w.lesson()),"in words: "+w.verdict)
	check(seen.size()>=3,"and different shapes read differently")
	w = bar(.5)
	w.thick = Forge.CHALK.duplicate()
	check(w.nearness()>.99 and bar(.5).nearness()<.5,"the chalk is the best there is")
	# No two bars alike, all with the same metal, some with a seam.
	var kinds := {}
	var seams := 0
	for i in 40:
		w = anvil(i)
		kinds[str(w.thick)] = true
		seams += int(w.flaw.max()>0)
		check(absf(w.metal()-Forge.total(Forge.CHALK)*tuning.spare)<.001,"every bar holds enough")
	check(kinds.size()==40 and seams>8 and seams<32,"no two bars alike (%d seams)" % seams)

func hands():
	# From wherever they begin they are walked to their place, round the anvil.
	var w = world()
	var g = join(w,"Aster",at-facing*2)
	steps(w,90)
	for i in 12:
		var from := at+Vector2.from_angle(i*TAU/12)*2.6
		if not g.fight.motion.clear_spot(from,0):
			from = at+Vector2.from_angle(i*TAU/12)*2.95
		if not g.fight.motion.clear_spot(from,0):
			continue
		g.fight.motion.point = from
		g.halt()
		steps(w,8)
		ask(w,g,"begin")
		steps(w,2)
		if not w.making.busy("Aster"):
			check(false,"begun from %d degrees" % (i*30))
			continue
		steps(w,60*7,{g:point(4,.3)})
		var post_: Vector2 = w.making.works[ID].post(true,false)
		check(g.fight.motion.point.distance_to(post_)<.15,"from %d degrees they come to stand where the smith stands (%.2f m off)" % [i*30,g.fight.motion.point.distance_to(post_)])
		ask(w,g,"leave")
		w.making.works[ID].fresh()
	var had: Dictionary = g.book.bag.duplicate()
	var said: int = w.news.size()
	# One round by hand: lift, strike, back, quench, another.
	var forge = w.making.works[ID]
	g.fight.motion.point = at-facing*1.1
	g.halt()
	steps(w,8)
	ask(w,g,"begin")
	var end: int = forge.tip()
	steps(w,60*5,{g:point(end,.6)})
	check(forge.state==Forge.FIRE and forge.heats==1 and forge.heat[end]>.75 and forge.heat[0]<.3,"the bar warms where they point (%s)" % [forge.heat])
	ask(w,g,"press")
	steps(w,30,{g:along})
	check(forge.state==Forge.ANVIL,"lifted out")
	steps(w,2,{g:-along})
	check(forge.says(w.making.people.Aster)=="","nothing is quenched before it was ever struck")
	ask(w,g,"press")
	steps(w,3,{g:-along})
	check(forge.state==Forge.ANVIL,"nor by pressing")
	var balance: float = g.fight.player.balance
	steps(w,2,{g:point(5.5,1)})
	check(forge.says(w.making.people.Aster).begins_with("Strike hard"),"the line says what the hand means (%s)" % forge.says(w.making.people.Aster))
	ask(w,g,"press")
	steps(w,3,{g:point(5.5,1)})
	check(forge.worked==1 and balance-g.fight.player.balance>18,"a full blow costs Balance as a sword's does (%.0f)" % (balance-g.fight.player.balance))
	balance = g.fight.player.balance
	steps(w,60,{g:point(5.5,0)})
	ask(w,g,"press")
	steps(w,3,{g:point(5.5,.1)})
	check(forge.worked==2 and g.fight.player.balance>balance,"a light one hardly any")
	# Weight and place reach the server from the cursor alone.
	check(absf(forge.last[0]-5.5)<.1 and forge.last[1]<.15,"it falls where they point (%s)" % [forge.last])
	g.fight.player.balance = 1
	steps(w,40,{g:point(3,1)})
	g.fight.player.balance = 1
	ask(w,g,"press")
	steps(w,3,{g:point(3,1)})
	check(forge.worked==3 and forge.last[1]<.3,"a spent arm strikes lightly (%.2f)" % forge.last[1])
	steps(w,3,{g:along})
	ask(w,g,"press")
	steps(w,3,{g:along})
	check(forge.state==Forge.FIRE and forge.heats==2,"pointed at the fire, back it goes")
	steps(w,60*3,{g:point(6,.5)})
	ask(w,g,"press")
	steps(w,10,{g:-along})
	ask(w,g,"press")
	steps(w,3,{g:-along})
	check(forge.state==Forge.DONE and forge.racked.size()==1,"pointed at the trough, it is quenched")
	check(g.fight.events.any(func(l): return l.begins_with("An axe head")),"and they are told what they made")
	check(g.book.bag==had and w.news.size()==said,"nothing is kept, and nothing goes in the satchel")
	steps(w,100,{g:-along})
	ask(w,g,"press")
	steps(w,3,{g:-along})
	check(forge.state==Forge.FIRE and forge.heats==1 and forge.worked==0,"then another bar")
	# Set down, it waits a while for whoever comes, then is put away.
	ask(w,g,"leave")
	steps(w,60*5)
	check(forge.heats==1 and w.making.works[ID].offer(null)=="Take up the iron","left, it waits")
	steps(w,60*45)
	check(forge.heats==0,"but not for ever")

func company():
	var w = world()
	var a = join(w,"Aster",at-facing*1.6)
	var b = join(w,"Briar",at-facing*1.6+along*.8)
	var c = join(w,"Cress",at-facing*2.2)
	steps(w,90)
	ask(w,a,"begin")
	steps(w,2)
	ask(w,b,"begin")
	ask(w,c,"begin")
	steps(w,2)
	var forge = w.making.works[ID]
	check(forge.hands.size()==2 and not w.making.busy("Cress"),"two, and no third")
	steps(w,60*3,{a:point(5,.3),b:Vector2.ZERO})
	var calm: float = forge.draught
	ask(w,b,"press")
	steps(w,12,{a:point(5,.3)})
	check(forge.draught>calm+.15 and forge.state==Forge.FIRE,"the friend blows the fire, and can't lift the bar")
	steps(w,60*3,{a:point(5,.3)})
	ask(w,a,"press")
	steps(w,40,{a:point(5,.8),b:-along})
	ask(w,b,"press")
	steps(w,3,{b:-along})
	check(forge.state==Forge.ANVIL,"nor quench it")
	# Blow and answer.
	steps(w,90,{a:point(5,.8),b:point(4,.8)})
	for i in 3:
		ask(w,a,"press")
		steps(w,28,{a:point(5,.8),b:point(4,.8)})
		ask(w,b,"press")
		steps(w,28,{a:point(5,.8),b:point(4,.8)})
	check(forge.worked>=5 and forge.together>=4,"blows that answer each other are counted (%d of %d)" % [forge.together,forge.worked])
	var size: int = w.making.block(forge).size()
	check(size<200,"with two at it, what is sent stays small (%d bytes)" % size)
	print("Two at the forge: ",size," bytes")
	# The smith goes. The friend has the bar.
	w.leave("Aster")
	steps(w,3)
	check(forge.smith().who=="Briar" and forge.state==Forge.ANVIL,"the smith gone, the friend is the smith")
	steps(w,3,{b:along})
	ask(w,b,"press")
	steps(w,3,{b:along})
	check(forge.state==Forge.FIRE,"and can go back to the fire")
	# Together in time it goes farther than one after the other.
	var one := bar(.8)
	one.hit(3,.9,1.0)
	var two := bar(.8)
	two.hit(3,.9,tuning.company)
	check(two.thick[3]<one.thick[3]-.03,"in time, a blow goes farther")

func strangers():
	var w = world()
	var g = join(w,"Aster",at-facing*20)
	steps(w,60)
	for key in ["begin","press","leave","quench",""]:
		ask(w,g,key)
	steps(w,3)
	check(w.making.works[ID].heats==0,"nothing from afar")
	g.fight.motion.point = at-facing*1.1
	g.halt()
	steps(w,8)
	for key in ["press","quench","leave"]:
		ask(w,g,key)
	steps(w,3)
	check(w.making.works[ID].heats==0,"nor before beginning")
	ask(w,g,"begin")
	steps(w,60*4,{g:point(4,.5)})
	# Presses flat out: no faster than an arm can go.
	var forge = w.making.works[ID]
	for i in 60*6:
		ask(w,g,"press")
		steps(w,1,{g:point(4,1)})
	check(forge.worked<=9 and forge.worked>=4,"a flood of presses strikes no faster (%d in 6 s)" % forge.worked)
	for wild in [Vector2(INF,0),Vector2(NAN,NAN),Vector2(900,-900),Vector2.ZERO]:
		w.steer(g,g.sequence+1,wild,false)
		ask(w,g,"press")
		steps(w,2)
	check(forge.thick.all(func(v): return is_finite(v) and v>=0 and v<9),"no steering breaks the bar")
	var health: float = g.fight.player.health
	w.leave("Aster")
	steps(w,3)
	check(forge.hands.is_empty() and forge.arms.is_empty() and health>0,"gone, their hammer goes too")

# It stands in the yard without getting in anybody's way.
func yard():
	var w = world()
	var g = join(w,"Aster",at-facing*2.6)
	steps(w,200)
	var laid: Array = w.making.solids.coming(ID)
	check(laid.size()==w.making.works[ID].solids().size(),"anvil, hearth, trough and plank are solid (%d circles)" % laid.size())
	var spots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/routines.json")).spots
	for name in spots:
		var p := Vector2(spots[name][0],spots[name][1])
		for o in laid:
			check(p.distance_to(Vector2(o.x,o.y))>o.z,"%s is not under the forge" % name)
	# The residents go about a whole day and never through it.
	var through := {}
	var walked := 0
	w.folk.active = true
	for i in 60*60*5:
		if i%600==0:
			w.clock.skip(.45)
		w.folk.step(DT,w.clock.hour,[at],{})
		if i%6==0:
			for id in w.folk.lives:
				var p: Vector2 = w.folk.lives[id].person.place
				if p.distance_to(at)<14:
					walked += 1
					for o in laid:
						if p.distance_to(Vector2(o.x,o.y))<o.z-.4:
							through[id] = through.get(id,0)+1
	print("Residents near the forge ",walked," times, inside it ",through)
	check(walked>0 and through.is_empty(),"nobody walks through it (%s)" % [through])

func solo():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var go := func(count: int,heading:=Vector2.ZERO):
		for i in count:
			scene.steps += 1
			scene.making.settle(scene.steps)
			scene.fight.step(heading,scene.following,DT)
			scene.motion.carry(scene.making.tow("")*DT)
			scene.make(heading)
			scene.present(Vector2.ZERO,DT)
	for s in scene.fight.actors:
		s.health = 0
	scene.visit(ID)
	go.call(40)
	check(scene.stage.views.size()==1 and scene.action.text=="E    Work the iron","offered at the anvil (%s)" % scene.action.text)
	scene.zoom = 17.0
	scene.work("begin")
	go.call(100,point(5,.6))
	var view = scene.stage.views.values()[0][0]
	check(scene.zoom<5,"the camera comes near (%.1f)" % scene.zoom)
	scene.zoom = 11.0
	view._process(0)
	check(scene.zoom<5,"and a turn of the wheel does not throw it out")
	go.call(200,point(5,.6))
	scene.work("press")
	go.call(40,point(5,.9))
	scene.work("press")
	go.call(30,point(5,.9))
	check(view.blows==1 and view.specks.size()>0,"a blow is seen (%d, %d sparks)" % [view.blows,view.specks.size()])
	var start := Time.get_ticks_usec()
	go.call(120,point(5,.9))
	var busy := Time.get_ticks_usec()-start
	start = Time.get_ticks_usec()
	for i in 120:
		view.show_state(view.latest,[1,5.0,.9],DT)
	print("The view takes ",(Time.get_ticks_usec()-start)/120000.0," ms a step here, of ",busy/120000.0)
	# In play the chalk hammer is drawn from the cursor, as the server will read it.
	scene.set_physics_process(true)
	var size: Vector2 = scene.get_viewport().get_visible_rect().size
	var cursor: Vector2 = scene.screen_heading(scene.get_viewport().get_mouse_position()-size*.5,size.y)
	var meant: Array = view.intent([1,0.0,0.0])
	scene.set_physics_process(false)
	scene.making.people[""].heading = cursor
	check(meant==Forge.point_of(cursor,tuning,true) and is_equal_approx(meant[1],scene.making.works[ID].mine(scene.making.people[""])[1] if meant[0]==1 else meant[1]),"the chalk hammer and the server agree where the cursor points (%s)" % [meant])
	scene.work("leave")
	go.call(100)
	check(absf(scene.zoom-17)<.01,"their own zoom comes back (%.1f)" % scene.zoom)
	scene.zoom = 13.0
	go.call(10)
	check(scene.zoom==13,"and is theirs again")
	scene.queue_free()
	await process_frame

# The game, measured. Everyone sees the screen and has a cursor and E.
func smiths():
	var made := {}
	for way in ["careful","careless","hammering","mashing","greedy","sweeping","hottest","ramming"]:
		for delay in ([0.0,.15] if way in ["careful","careless","hammering"] else [0.0]):
			var near := 0.0
			var heats := 0
			var cracks := 0
			var seconds := 0.0
			var rounds := 10
			for r in rounds:
				var bench = Bench.new(100+r)
				var smith := Smiths.new(way,r,tuning)
				bench.player("Ann",at-facing*1.1,smith.act,delay)
				var w = bench.work(ID)
				# No newcomer: every kind of bar, the lean ones and the seams too.
				w.told["Ann"] = []
				seconds += bench.run(120,func(): return w.state==Forge.DONE)
				near += w.nearness()
				heats += w.heats
				cracks += int(w.cracked())
			made[[way,delay]] = near/rounds
			print("%-10s %3d ms  near %.2f  heats %.1f  cracked %2d of %d  %3.0f s" % [way,delay*1000,near/rounds,float(heats)/rounds,cracks,rounds,seconds/rounds])
	var best: float = made[["careful",0.0]]
	for key in made:
		if key[0]!="careful":
			check(best>=made[key]*(1.5 if key[0] in ["careless","hammering","mashing"] else 1.3),"careful beats %s (%.2f against %.2f)" % [key[0],best,made[key]])
	check(made[["careful",.15]]>=best*.9,"a slow connection costs a careful smith little (%.2f, %.2f)" % [best,made[["careful",.15]]])

# Somebody with the right idea, slow eyes and an unsteady hand, who has to find
# out how iron behaves. Their first head should look like one, and the third be
# clearly better, because of what they were told and saw.
func learning():
	var near := {true:[0.0,0.0,0.0],false:[0.0,0.0,0.0]}
	var least := 1.0
	var spoilt := 0
	var seconds := 0.0
	var people := 14
	for learns in [true,false]:
		for r in people:
			var bench = Bench.new(300+r)
			var smith := Smiths.new("middling",r,tuning)
			smith.fixed = not learns
			var ann = bench.player("Ann",at-facing*1.1,smith.act,.08)
			smith.ears = ann.log
			var w = bench.work(ID)
			for b in 3:
				seconds += bench.run(200,func(): return w.state==Forge.DONE)
				check(w.state==Forge.DONE,"they finish it")
				near[learns][b] += w.nearness()/people
				if learns:
					spoilt += int(w.cracked() or w.burnt>.12)
					if b==0:
						least = minf(least,w.nearness())
				bench.run(12,func(): return w.state!=Forge.DONE)
	print("Middling: first %.2f (worst %.2f)  second %.2f  third %.2f  spoilt %d of %d  %.0f s a bar.  Never learning: %.2f %.2f %.2f" % [near[true][0],least,near[true][1],near[true][2],spoilt,people*3,seconds/people/6,near[false][0],near[false][1],near[false][2]])
	check(least>=.4,"every first bar ends as something like an axe head (%.2f)" % least)
	check(near[true][2]>=near[true][0]+.05,"the third is better than the first (%.2f, %.2f)" % [near[true][0],near[true][2]])
	check(near[true][2]>=near[false][2]+.10,"because of what was learnt (%.2f against %.2f)" % [near[true][2],near[false][2]])
	check(spoilt<=people*3/10,"and few are cracked or burnt (%d)" % spoilt)
