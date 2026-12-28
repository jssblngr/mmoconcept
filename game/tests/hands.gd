# M0 Hands: the seam that activities are built on (docs/crafting/hands.md).
# One tiny work, a post that rocks (tests/making/post.gd), proves it: rules,
# requests nobody should trust, solids that come and go under prediction, what
# the wire carries and costs, solo play and the bench.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/hands.gd
# Name parts to run only those: -- rules strangers solids wire solo bench water
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Encounter = preload("res://encounter.gd")
const Prediction = preload("res://prediction.gd")
const Protocol = preload("res://protocol.gd")
const Content = preload("res://content.gd")
const Hands = preload("res://making/hands.gd")
const Work = preload("res://making/work.gd")
const Water = preload("res://making/water.gd")
const Passage = preload("res://making/passage.gd")
const Solids = preload("res://making/solids.gd")
const Stage = preload("res://making/stage.gd")
const Post = preload("res://tests/making/post.gd")
const Bench = preload("res://tests/making/bench.gd")
const Sea = preload("res://sea.gd")
const DT := 1.0/60
const AT := Vector2(1656,3940)

var failures := 0
var made_worlds := 0
var ground: Motion
var request := 0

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
	var wanted := OS.get_cmdline_user_args()
	for part in ["data","water","rules","strangers","solids","shut_in","wire","solo","bench","page"]:
		if wanted.is_empty() or part in wanted:
			var start := Time.get_ticks_msec()
			post()
			await call(part)
			print("  ",part," ",Time.get_ticks_msec()-start," ms")
	print("Hands failures ",failures)
	quit(1 if failures else 0)

# Put the post in the world, with some of its numbers changed.
func post(tuning:={}):
	var block: Dictionary = Post.BLOCK.duplicate(true)
	block.tuning.merge(tuning,true)
	var problems := Bench.use({"post":block})
	check(problems.is_empty(),"the example block is sound: %s" % [problems])

func world():
	made_worlds += 1
	if not ground:
		ground = Motion.new()
		ground.index_map()
	var m := Motion.new()
	m.share_map(ground)
	m.made = {}
	return World.new(m,"user://hands-%d" % made_worlds)

func join(w,who: String,at: Vector2):
	check(w.join(who,w.people.size()+2)=="","join "+who)
	var g = w.people[who]
	g.fight.motion.point = at
	g.halt()
	return g

func ask(w,g,id: String,key: String):
	request += 1
	return w.action(g,request,"work",id,key)

func steps(w,count: int,steering:={}):
	for i in count:
		for g in steering:
			w.steer(g,g.sequence+1,steering[g][0],steering[g][1])
		w.step()

func told(w,g) -> Dictionary:
	var bytes: PackedByteArray = w.making.message(g.who)
	return Protocol.decode_work(bytes,Hands.listed().map(func(p): return p.at)) if bytes else {}

func spare(w):
	for s in w.habitat.actors:
		if s.point.distance_to(AT)<120:
			s.health = 0
			s.dead_time = -1e6

# ---------------------------------------------------------------- the parts

func data():
	var shipped: Dictionary = Content.raw("making",{},[] as Array[String])
	check(shipped.has("kinds") and shipped.kinds.values().all(func(k): return not k.has("script")),"no test work is in the shipped data")
	var bad: Dictionary = Post.BLOCK.duplicate(true)
	bad.tuning.erase("turn")
	bad["raech"] = 2
	bad.works["near_post"].erase("at")
	var problems := Content.problems_in("making",{"kinds":{"post":bad,"nothing":{"works":{}}}})
	for words in [['"raech" is not a setting','Did you mean "reach"'],['work "near_post"','"at" is missing'],['work "far_post"','"turn"'],['kind "nothing"','making/nothing.gd']]:
		check(problems.any(func(line): return words.all(func(w): return w in line)),"a mistake in making.json is told: %s in %s" % [words,problems])
	var voices: Dictionary = Content.raw("voices",{},[] as Array[String]).duplicate(true)
	# Beside the activities the game ships, whose news voices.json has words for.
	var talk: Dictionary = {"kinds":shipped.kinds.merged({"post":{"news":{"felled":["who"]},"works":{}}})}
	check(Content.problems_in("voices",voices,{"making":talk}).any(func(line): return "felled" in line),"news an activity declares needs words in voices.json")
	voices.news["felled"] = ["{who} brought the old post down."]
	check(Content.problems_in("voices",voices,{"making":talk}).is_empty(),"and is sound once it has them")

# The same picture sea.gd draws from, read without a renderer.
func water():
	var sea := Sea.new()
	var wrong := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 4000:
		var p := Vector2(rng.randf_range(-200,7900),rng.randf_range(-200,10900))
		if Water.at(p)!=sea.chart_at(p):
			wrong += 1
	sea.free()
	check(wrong==0,"the chart reads as sea.gd reads it (%d places differ)" % wrong)
	check(Water.current(Vector2(2041,3720)).length()>.5,"the Wend runs in its narrows (%s)" % Water.current(Vector2(2041,3720)))
	check(Water.current(Vector2(1650,3936))==Vector2.ZERO and Water.depth(Vector2(1650,3936),1)==0,"no water on the meadow")
	var beach := Vector2(1310,3928)
	check(Water.depth(beach,1)>Water.depth(beach,0),"deeper at high water (%.2f, %.2f)" % [Water.depth(beach,0),Water.depth(beach,1)])
	check(Water.depth(Vector2(1100,3860),0)>2,"deep far out")

func rules():
	var w = world()
	spare(w)
	var hands = w.making
	var g = join(w,"Aster",AT+Vector2(-2,0))
	steps(w,20)
	var seen := told(w,g)
	check(seen and seen.words=="Rock the post" and not seen.at_it and seen.works.size()==2,"somebody near is offered it (%s)" % [seen])
	ask(w,g,"near_post","begin")
	steps(w,2)
	seen = told(w,g)
	check(seen.at_it and seen.words=="Push" and seen.mine.size()==1 and seen.works[0].people==[["Aster",seen.works[0].people[0][1]]],"and then is at it (%s)" % [seen])
	# Aim and strength reach a work from somebody who only stands and points.
	var spot: Vector2 = g.fight.motion.point
	steps(w,10,{g:[Vector2(.3,.4),false]})
	var hand = hands.people.Aster
	check(hand.heading.is_equal_approx(Vector2(.3,.4)) and g.fight.motion.point==spot and hand.active==false,"standing still, the cursor still tells (%s)" % hand.heading)
	check(g.idle_tick>=w.tick-12,"pointing at a work counts as being awake")
	check(g.fight.player.facing.is_equal_approx(Vector2.RIGHT),"a work turns them to face it")
	# Walking about is theirs.
	steps(w,30,{g:[Vector2.UP,true]})
	check(g.fight.motion.point.distance_to(spot)>1 and hands.busy("Aster"),"they may walk about while at it")
	steps(w,60,{g:[Vector2.UP,true]})
	check(not hands.busy("Aster"),"walking off ends it")
	# Esc.
	g.fight.motion.point = spot
	g.halt()
	steps(w,5)
	ask(w,g,"near_post","begin")
	steps(w,2)
	check(hands.busy("Aster"),"begun again")
	ask(w,g,"near_post","leave")
	check(not hands.busy("Aster") and hands.works.near_post.hands.is_empty(),"leaving is at once")
	# A fall, seen through: lines, goods, news, what lies there, who is under it.
	var b = join(w,"Briar",AT+Vector2(3,0))
	ask(w,g,"near_post","begin")
	steps(w,2,{g:[Vector2.RIGHT,false]})
	hands.works.near_post.loose = .99
	hands.works.near_post.clock = 1.0
	b.fight.player.health = 12
	ask(w,g,"near_post","press")
	steps(w,3,{g:[Vector2.RIGHT,false]})
	check(hands.works.near_post.state==Post.FALLING and g.book.bag.get("grain")==2,"pushed over, and paid in goods (%s)" % g.book.bag)
	check(w.news.any(func(n): return n.kind=="felled" and n.words.who=="Aster"),"and in gossip")
	steps(w,110)
	check(b.fight.player.health==5,"it hurts who is under it, and spares what it said it would (%s)" % b.fight.player.health)
	b.fight.player.health = 5
	hands.people.Briar.hurt(20,"Again.",5)
	steps(w,2)
	check(b.fight.player.health<=0 and b.last_health<=0 and b.fight.player.blow==20,"a work can fell somebody already badly hurt, as a bite does")
	# A full satchel spills.
	while g.book.room_for("grain"):
		g.book.add("grain")
	w.drops.clear()
	hands.people.Aster.give("grain",3)
	hands.people.Aster.give("silk")
	steps(w,1)
	check(w.drops.size()==1 and "silk" in w.drops.values()[0].items,"what does not fit lies at their feet (%s)" % [w.drops])
	# It sleeps with nobody by, and knows how long.
	for one in [g,b]:
		one.fight.motion.point = AT+Vector2(-300,0)
	steps(w,40)
	check(hands._awake.is_empty() and told(w,g).is_empty(),"nobody near: it sleeps and nothing is sent")
	var state: int = hands.works.near_post.state
	steps(w,60*21)
	check(hands.works.near_post.state==state,"asleep, nothing happens")
	g.fight.motion.point = spot
	steps(w,20)
	check(hands.works.near_post.state==Post.STANDING,"woken, it has caught up")
	# A work lets go of somebody it is through with, from join or from a press.
	for once in [1,2]:
		post({"once":once})
		w = world()
		spare(w)
		g = join(w,"Aster",AT+Vector2(-2,0))
		steps(w,20)
		ask(w,g,"near_post","begin")
		for i in 3:
			ask(w,g,"near_post","press")
		steps(w,1,{g:[Vector2.RIGHT,false]})
		var one = w.making.works.near_post
		check(not w.making.busy("Aster") and one.hands.is_empty() and one.parted==["done"] and one.pushes==once-1,"done: it lets them go within the tick, once (%s, %d)" % [one.parted,one.pushes])
		check(not told(w,g).at_it,"and they are told")
		ask(w,g,"near_post","begin")
		check(w.making.busy("Aster"),"and may begin again")
	# Held to the spot: aiming is free, setting off ends it.
	post({"keeps":true,"tow":9.0})
	w = world()
	spare(w)
	g = join(w,"Cress",AT+Vector2(-2,0))
	steps(w,20)
	ask(w,g,"near_post","begin")
	steps(w,3,{g:[Vector2.UP,true]})
	check(w.making.busy("Cress"),"steps still on their way when they began do not end it")
	steps(w,10,{g:[Vector2.UP,false]})
	check(w.making.busy("Cress"),"aiming does not end it")
	check(w.making.tow("Cress").length()<=Hands.TOW+.001 and w.making.tow("Cress").length()>1,"a tow is limited (%s)" % w.making.tow("Cress"))
	var from: Vector2 = g.fight.motion.point
	steps(w,6,{g:[Vector2.UP,false]})
	check(absf(g.fight.motion.point.distance_to(from)-.3)<.02,"and drags them along (%.2f m)" % g.fight.motion.point.distance_to(from))
	steps(w,2,{g:[Vector2.UP,true]})
	check(not w.making.busy("Cress") and w.making.tow("Cress")==Vector2.ZERO,"setting off does")

# Everything a client could send that it should not.
func strangers():
	var w = world()
	spare(w)
	var hands = w.making
	var g = join(w,"Aster",AT+Vector2(-40,0))
	steps(w,20)
	for id in ["near_post","","near_post ","../near_post","NEAR_POST","0","-1"]:
		for key in ["begin","press","leave","","join","step","part","😀"]:
			ask(w,g,id,key)
	steps(w,3)
	check(not hands.busy("Aster") and hands.works.near_post.pushes==0,"junk, and beginning from far away, do nothing")
	g.fight.motion.point = AT+Vector2(-2,0)
	steps(w,20)
	ask(w,g,"near_post","press")
	ask(w,g,"near_post","leave")
	steps(w,2,{g:[Vector2.RIGHT,false]})
	check(not hands.busy("Aster") and hands.works.near_post.pushes==0,"a press before beginning does nothing")
	# Two at once.
	ask(w,g,"near_post","begin")
	g.fight.motion.point = AT+Vector2(5.5,0)
	steps(w,1)
	hands.works.far_post.reach = 30
	ask(w,g,"far_post","begin")
	ask(w,g,"far_post","press")
	ask(w,g,"far_post","leave")
	check(hands.people.Aster.work==hands.works.near_post and hands.works.far_post.hands.is_empty(),"one work at a time")
	ask(w,g,"near_post","begin")
	check(hands.works.near_post.hands.size()==1,"beginning twice is beginning once")
	g.fight.motion.point = AT+Vector2(-2,0)
	# A flood of presses.
	var before: int = hands.works.near_post.pushes
	for i in 400:
		ask(w,g,"near_post","press")
	check(hands.people.Aster.presses<=Hands.QUEUE,"a flood is not kept")
	g.fight.player.balance = 100
	steps(w,1,{g:[Vector2.RIGHT,false]})
	check(hands.works.near_post.pushes-before<=1,"and one press counts each tick")
	# Numbers out of order, as a replayed packet would be.
	w.action(g,1,"work","near_post","leave")
	check(hands.busy("Aster"),"an old request is not taken twice")
	# Steering that is no steering.
	w.steer(g,g.sequence+1,Vector2(NAN,0),false)
	w.steer(g,g.sequence+1,Vector2(50,50),false)
	steps(w,3)
	check(hands.people.Aster.heading.length()<=1.001,"no strength beyond all of it")
	# A third is refused, in words.
	var others := [join(w,"Briar",AT+Vector2(0,2.2)),join(w,"Cress",AT+Vector2(0,-2.2))]
	steps(w,16)
	ask(w,others[0],"near_post","begin")
	ask(w,others[1],"near_post","begin")
	check(hands.works.near_post.hands.size()==2 and not hands.busy("Cress"),"the work decides how many")
	# Threatened: it ends, and cannot begin.
	var beast = w.habitat.at_den("ReedSouth")
	beast.health = beast.definition.health
	beast.point = AT+Vector2(-5,0)
	beast.home = beast.point
	beast.alert = true
	beast.quarry = "Aster"
	beast.asleep = false
	steps(w,8)
	check(not hands.busy("Aster"),"being attacked ends it")
	ask(w,g,"near_post","begin")
	check(not hands.busy("Aster"),"and nobody begins with that so near")
	check(told(w,g).words=="","nor is offered it")
	beast.health = 0
	beast.dead_time = -1e6
	beast.alert = false
	# A fall.
	ask(w,others[1],"near_post","begin")
	steps(w,2)
	check(hands.busy("Cress"),"there is room now")
	others[1].fight.player.health = 0
	steps(w,2)
	check(not hands.busy("Cress"),"falling ends it")
	ask(w,others[1],"near_post","begin")
	check(not hands.busy("Cress"),"the fallen begin nothing")
	# A dropped connection, and coming back.
	ask(w,others[0],"near_post","begin")
	check(hands.busy("Briar"),"one still at it")
	w.leave("Briar")
	check(not hands.people.has("Briar") and hands.works.near_post.hands.is_empty(),"leaving the world ends it")
	steps(w,5)
	join(w,"Briar",AT+Vector2(0,2.2))
	steps(w,5)
	check(not hands.busy("Briar"),"coming back, they are not at it")
	# Upstairs nobody reaches the street.
	g.fight.motion.point = AT+Vector2(-2,0)
	g.fight.motion.storey = 1
	steps(w,2)
	ask(w,g,"near_post","begin")
	check(not hands.busy("Aster"),"nobody begins from another floor")
	g.fight.motion.storey = 0
	# Talking and resting put it down.
	steps(w,2)
	ask(w,g,"near_post","begin")
	check(hands.busy("Aster"),"at it")
	hands.close()
	check(hands.people.values().all(func(h): return h.work==null),"a closing server ends everything")
	# And it all goes away again.
	var gone: WeakRef = weakref(hands)
	var post_gone: WeakRef = weakref(hands.works.near_post)
	hands = null
	w = null
	g = null
	others.clear()
	check(gone.get_ref()==null and post_gone.get_ref()==null,"nothing is left behind")

# ---------------------------------------------------------------- in the way

# A traveller walks at, round and along a post that falls and stands up again,
# over a slow connection that loses and shuffles. Their own prediction must
# hold the same circles on the same steps.
func solids():
	for ms in [80,250,400]:
		check(walk_round(ms,"even")==0,"over a slow but even connection of %d ms, never once corrected" % ms)
	# A client that is never told is corrected at every fall.
	var blind := walk_round(80,"untold")
	check(blind>20,"the walk does meet the post (%d corrections when never told)" % blind)
	# On a shaky one every lost step costs a little, post or no post.
	var bare := walk_round(150,"bare")
	var shaky := walk_round(150,"shaky")
	check(shaky<=bare*1.15+5,"over a shaky one the post adds nothing (%d, and %d without it)" % [shaky,bare])
	# Someone inside when it lands walks out, whichever way they go.
	var m := Motion.new()
	m.share_map(ground)
	var circles: Array = Solids.snapped_to(Work.row(AT,AT+Vector2(4,0),.2),AT)
	var laid := Solids.new()
	laid.lay("log",circles,1)
	m.made = laid.on(1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var stuck := 0
	var entered := 0
	for i in 600:
		var inside: bool = i<200
		var spot := AT+(Vector2(rng.randf_range(0,4),rng.randf_range(-.5,.5)) if inside else Vector2(rng.randf_range(-3,7),rng.randf_range(-3,3)))
		var within: bool = circles.any(func(o): return spot.distance_to(Vector2(o.x,o.y))<o.z)
		if inside!=within:
			continue
		m.point = spot
		m.velocity = Vector2.ZERO
		var way := Vector2.from_angle(rng.randf()*TAU)
		for t in 90:
			m.step(way if inside else m.point.direction_to(AT+Vector2(2,0)),true,DT)
			if not inside and circles.any(func(o): return m.point.distance_to(Vector2(o.x,o.y))<o.z-Motion.SUNK):
				entered += 1
				break
		if inside and m.point.distance_to(spot)<3:
			stuck += 1
	check(stuck==0,"whoever is under a log walks out any way they like (%d held)" % stuck)
	check(entered==0,"and nobody outside gets in (%d did)" % entered)
	# Along the side of a log, at a slant: it slides like a wall.
	m.point = AT+Vector2(-.9,1.2)
	m.velocity = Vector2.ZERO
	var held := 0
	for t in 150:
		var was: Vector2 = m.point
		m.step(Vector2(1,-.6).normalized(),true,DT)
		held += int(m.point==was)
	check(held==0 and m.point.x>AT.x+4,"steering into it at a slant slides along (%d ticks held, at %s)" % [held,m.point-AT])

# ms is there and back. even: nothing lost or shuffled. shaky: three in a
# hundred lost, the rest up to 40 ms out. bare: shaky, with no post there at
# all. untold: even, but no word of the post. Returns the corrections over 2 cm.
func walk_round(ms: int,how: String) -> int:
	var bare := how=="bare"
	var shaky := how in ["bare","shaky"]
	post({"lies":2.5})
	var w = world()
	spare(w)
	if bare:
		w.making.works.near_post.reach = 0
		w.making.order[1].set_script(preload("res://making/work.gd"))
	var g = join(w,"Trial",AT+Vector2(-2.5,1.5))
	var f = Encounter.new(Motion.new())
	f.motion.share_map(w.habitat.motion)
	f.motion.made = {}
	f.motion.point = g.fight.motion.point
	var pred = Prediction.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 90+ms
	var up: Array = []
	var down := []
	var spots: Array = Hands.listed().map(func(p): return p.at)
	var corrections := 0
	var worst := 0.0
	var falls := 0
	var bumped := 0
	var late := func() -> int: return maxi(0,roundi(ms*.03+(rng.randf_range(-1.2,1.2) if shaky else 0.0)))
	for t in 60*40:
		# To and fro across where it lies and stands.
		var goal := AT+Vector2(2+4.2*sin(t*.021),1.7*sin(t*.047+1))
		var heading: Vector2 = f.motion.point.direction_to(goal)
		pred.predict(f,heading,true)
		up.append([t+late.call(),pred.sequence,heading])
		for packet in up.duplicate():
			if packet[0]<=t:
				w.steer(g,packet[1],packet[2],true)
				up.erase(packet)
		var thing = w.making.works.near_post
		if not bare and thing.state==Post.STANDING and t%300==299:
			thing.state = Post.FALLING
			thing.way = Vector2.RIGHT
			thing.clock = 0
			falls += 1
		g.fight.player.health = 100
		var before: Vector2 = g.fight.motion.point
		w.step()
		if g.fight.motion.point.distance_to(before)<.04 and g.fight.motion.velocity.length()>5:
			bumped += 1
		if t%3==0:
			if not shaky or rng.randf()>.03:
				down.append([t+late.call(),w.snapshot(g)])
			if (t%6==0 or w.making.hurried) and how!="untold" and (not shaky or rng.randf()>.03):
				down.append([t+late.call(),w.making.message("Trial")])
			w.making.hurried = false
		for packet in down.duplicate():
			if packet[0]>t:
				continue
			down.erase(packet)
			if packet[1] is PackedByteArray:
				var frame := Protocol.decode_work(packet[1],spots)
				if frame:
					pred.learn(frame)
			elif pred.accept(f,packet[1],"Trial") and t>120:
				worst = maxf(worst,pred.correction)
				corrections += int(pred.correction>.02)
	print("Round a falling post at ",ms," ms, ",how,": ",falls," falls, ",bumped," ticks held up, corrections over 2 cm ",corrections,", worst ",snappedf(worst,.001)," m")
	check(bare or (falls>=5 and bumped>30),"the walk meets the post (%d falls, %d ticks)" % [falls,bumped])
	return corrections

# Laid across the only way, or against a wall.
func shut_in():
	var judged := func(circles: Array) -> Array:
		var p := Passage.new(ground,circles,[])
		while not p.work():
			pass
		return p.answer
	if not ground:
		ground = Motion.new()
		ground.index_map()
	var open := Work.row(AT,AT+Vector2(8,0),.3)
	check(judged.call(open)==open,"on open grass a log is laid as it is")
	# Across the West Pier: everything beyond would be cut off.
	var pier := Work.row(Vector2(1300,3920),Vector2(1300,3936),.3)
	check(judged.call(pier)==[],"across a pier it is left to be stepped over")
	# Logs come down hard against the houses and fences of Pebblewick. Whoever
	# stands anywhere near one can still walk off.
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var held := []
	var filled := 0
	var left := 0
	var tried := 0
	var laid_down := 0
	var unlooked := 0
	while laid_down<36:
		var centre := Vector2(1469+rng.randf_range(-40,40),3964+rng.randf_range(-36,36))
		var along := Vector2.from_angle(rng.randf()*TAU)
		if not ground.clear_spot(centre,0) or ground.clear_spot(centre+along.orthogonal()*1.3,0):
			continue
		laid_down += 1
		var log := Work.row(centre-along*3,centre+along*3,.3)
		var answer: Array = judged.call(log)
		filled += int(answer.size()>log.size())
		left += int(answer.is_empty())
		var laid := Solids.new()
		laid.lay("log",Solids.snapped_to(answer,centre),0)
		var m := Motion.new()
		m.share_map(ground)
		m.made = laid.on(0)
		# As it would be with nobody looking it over first.
		laid = Solids.new()
		laid.lay("log",log,0)
		var plain := Motion.new()
		plain.share_map(ground)
		plain.made = laid.on(0)
		# All over, and in the very nooks that were found.
		var spots: Array = answer.slice(log.size()).map(func(o): return Vector2(o.x,o.y))
		for i in 24:
			spots.append(centre+along*rng.randf_range(-4,4)+along.orthogonal()*rng.randf_range(-2.5,2.5))
		for spot in spots:
			if not ground.clear_spot(spot,0) or ground.map.building_at(spot):
				continue
			tried += 1
			if not gets_away(m,spot):
				held.append(spot)
			if answer!=log:
				unlooked += int(not gets_away(plain,spot))
	print("Logs against houses: ",laid_down," laid, ",filled," with a nook closed off, ",left," left to step over, ",tried," places tried, ",held.size()," shut in (",unlooked," had nobody looked)")
	check(filled+left>3 and unlooked>0,"some of them do close something off")
	check(held.is_empty(),"nobody is shut in between a log and the houses (%s)" % [held])

# As far as they could get without it, or a few metres, whichever is less.
func gets_away(m: Motion,from: Vector2) -> bool:
	var laid: Dictionary = m.made
	m.made = {}
	var could := wander(m,from)
	m.made = laid
	return wander(m,from)>=minf(could,2.0)-.3

func wander(m: Motion,from: Vector2) -> float:
	var far := 0.0
	for turn in 16:
		m.point = from
		m.velocity = Vector2.ZERO
		var way := Vector2.from_angle(turn*TAU/16)
		for t in 90:
			var was: Vector2 = m.point
			m.step(way,true,DT)
			if m.point==was and t>10:
				way = way.rotated(.7)
			far = maxf(far,m.point.distance_to(from))
		if far>2.5:
			break
	return far

# ---------------------------------------------------------------- the wire

func wire():
	var values := [0,255,256,-1,-40000,1<<40,true,false,null,"ash ☀","",1.5,Vector2(1656.25,-3),Vector3(1,2,3),[],[[1,[2.5]],"x"]]
	var s := StreamPeerBuffer.new()
	Protocol.put_value(s,values)
	s.seek(0)
	check(Protocol.get_value(s)==values and s.get_position()==s.get_size(),"lists come back as they went")
	var w = world()
	spare(w)
	var spots: Array = Hands.listed().map(func(p): return p.at)
	var crowd := []
	for i in 10:
		crowd.append(join(w,"Wanda"+"abcdefghij"[i],AT+Vector2(-2,0).rotated(i*.6)*(1+.04*i)))
	steps(w,60)
	for g in crowd.slice(0,2):
		ask(w,g,"near_post","begin")
	crowd[2].fight.motion.point = AT+Vector2(12,0)
	steps(w,1)
	ask(w,crowd[2],"far_post","begin")
	steps(w,60)
	# Whole, and in every way cut short.
	var bytes: PackedByteArray = w.making.message(crowd[0].who)
	var whole := Protocol.decode_work(bytes,spots)
	check(whole.works.size()==2 and whole.works[0].people.size()==2,"a message comes back whole")
	check(whole.works.all(func(x): return x.shapes==w.making.solids.shapes[w.making.order[x.place].id]),"with the very same circles")
	var fooled := 0
	for n in range(1,bytes.size()):
		fooled += int(not Protocol.decode_work(bytes.slice(0,n),spots).is_empty())
	check(fooled==0,"a message cut short is not read (%d were)" % fooled)
	check(Protocol.decode_work(bytes,[]).is_empty(),"nor one about works this client does not know")
	# What one is told is theirs alone.
	check(Protocol.decode_work(w.making.message(crowd[5].who),spots).mine==[],"nobody hears what is only another's")
	var snapshot := Protocol.encode_snapshot(w.snapshot(crowd[0]),w.habitat.actors)
	print("Ten together: snapshot ",snapshot.size()," bytes, works ",bytes.size()," (",whole.works.size()," works, 3 people at them), each of ",Protocol.DATAGRAM)
	check(snapshot.size()<=Protocol.DATAGRAM,"a busy snapshot is one datagram (%d bytes)" % snapshot.size())
	check(bytes.size()<=Protocol.DATAGRAM,"and so are the works beside it (%d bytes)" % bytes.size())
	await datagrams(snapshot,bytes)
	# More than fits: one's own always, the others by turns.
	var tight := {}
	for i in 8:
		steps(w,6)
		var frame := Protocol.decode_work(w.making.message(crowd[0].who,0),spots)
		for x in frame.works:
			tight[x.place] = tight.get(x.place,0)+1
	check(tight.size()==2,"with little room every work still gets its turn (%s)" % tight)
	cost()

# The same two on their way to a real client, sent as host.gd sends them, and
# counted as they leave. A message that was cut up is lost with any part of it.
# The game also encrypts, which wraps each datagram and changes no count.
func datagrams(snapshot: PackedByteArray,works: PackedByteArray):
	var from := ENetMultiplayerPeer.new()
	var to := ENetMultiplayerPeer.new()
	check(from.create_server(0,1)==OK and to.create_client("127.0.0.1",from.host.get_local_port())==OK,"a server and a client")
	var server := SceneMultiplayer.new()
	var client := SceneMultiplayer.new()
	for side in [[server,from],[client,to]]:
		side[0].root_path = ^"/root"
		side[0].multiplayer_peer = side[1]
	var arrived := []
	client.peer_packet.connect(func(_from,b): arrived.append(b))
	for i in 300:
		server.poll()
		client.poll()
		if client.get_peers() and server.get_peers():
			break
		await create_timer(.01).timeout
	if not server.get_peers() or not client.get_peers():
		check(false,"the client is let in")
		return
	# Datagrams for these messages, sent one straight after the other.
	var sent := func(messages: Array) -> int:
		server.poll()
		from.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_PACKETS)
		for m in messages:
			server.send_bytes(m[0],server.get_peers()[0],MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED,m[1])
		return int(from.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_PACKETS))
	var filled := func(size: int) -> Array:
		var b := PackedByteArray()
		b.resize(size)
		return [[b,Protocol.CH_SNAPSHOT]]
	check(sent.call([[snapshot,Protocol.CH_SNAPSHOT]])==1,"a busy snapshot leaves as one datagram")
	check(sent.call([[works,Protocol.CH_WORK]])==1,"and the works as another")
	check(sent.call([[snapshot.slice(0,300),Protocol.CH_SNAPSHOT],[works,Protocol.CH_WORK]])==2,"which they never share, however small")
	check(sent.call(filled.call(Protocol.DATAGRAM))==1,"the most a message may hold is not cut up")
	check(sent.call(filled.call(Protocol.DATAGRAM+20))==2,"and a longer one is, so the count can tell")
	for i in 100:
		client.poll()
		if arrived.size()>=6:
			break
		await create_timer(.01).timeout
	check(arrived.size()==6 and arrived[0]==snapshot and arrived[1]==works,"and they arrive as they were sent (%d of 6)" % arrived.size())
	to.close()
	from.close()

# What eight busy works and ten people add to a tick. A world with them and one
# without take turns, tick by tick, so that a slow second of this machine falls
# on both. One after the other, the same code read -107 to 423 us.
func cost():
	var sides := []
	for many in [false,true]:
		var block: Dictionary = Post.BLOCK.duplicate(true)
		block.works = {}
		for i in (8 if many else 0):
			block.works["post_%d" % i] = {"at":[1650+i*4,3940]}
		Bench.use({"post":block})
		var w = world()
		spare(w)
		var crowd := []
		for i in 10:
			crowd.append(join(w,"Wanda"+"abcdefghij"[i],Vector2(1650+(i%8)*4,3940)+Vector2(-1.5,0).rotated(i*.9)))
		steps(w,400)
		for i in crowd.size():
			ask(w,crowd[i],"post_%d" % (i%8),"begin")
		sides.append({"world":w,"crowd":crowd,"ticks":[],"sends":[],"saves":0})
	for t in 1200:
		# Neither is always first.
		for k in [t%2,1-t%2]:
			var side: Dictionary = sides[k]
			var w = side.world
			var crowd: Array = side.crowd
			for i in crowd.size():
				w.steer(crowd[i],crowd[i].sequence+1,Vector2.from_angle(t*.05+i),false)
				crowd[i].fight.player.health = 100.0
				if t%30==i:
					ask(w,crowd[i],"post_%d" % (i%8),"press")
			# Balance and goods are saved as they change, as in a fight today.
			# That is timed on its own.
			var start := Time.get_ticks_usec()
			var saved: int = w.write_usec
			w.step()
			side.ticks.append(Time.get_ticks_usec()-start-(w.write_usec-saved))
			side.saves += w.write_usec-saved
			if t%6==0:
				start = Time.get_ticks_usec()
				for g in crowd:
					w.making.message(g.who)
				side.sends.append(Time.get_ticks_usec()-start)
	var busy: Dictionary = sides[1]
	var most: int = busy.crowd.map(func(g): return busy.world.making.message(g.who).size()).max()
	check(most<=Protocol.DATAGRAM and told(busy.world,busy.crowd[0]).works.size()==8,"eight works in sight are all told, in one datagram (%d bytes)" % most)
	var times := {}
	for many in [false,true]:
		var side: Dictionary = sides[int(many)]
		side.ticks.sort()
		side.sends.sort()
		times[many] = [side.ticks[600],side.ticks[1140],side.sends[100],side.ticks[-1],side.saves/1200]
	var added: float = times[true][0]-times[false][0]+(times[true][2]-times[false][2])/6.0
	print("Tick with ten people, us median/p95: no works ",times[false][0],"/",times[false][1],", eight works ",times[true][0],"/",times[true][1],", messages to all ",times[true][2]," every sixth tick. Added ",roundi(added)," us a tick. Slowest ",times[false][3]," and ",times[true][3],". Saving what changed, on average ",times[false][4]," and ",times[true][4])
	# 0.3 ms where the same ten people without works take 0.215. A slower machine
	# is slower at both, so it is allowed as much more, up to twice.
	var allowed: float = 300*clampf(times[false][0]/215.0,1,2)
	check(added<allowed or OS.has_environment("SLOW"),"a busy scene adds under 0.3 ms a tick, or as much more as this machine is slower (%d us of %d)" % [added,allowed])

# ---------------------------------------------------------------- solo play

func key(scene,code: int):
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	scene._unhandled_input(e)

func solo():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var stage = scene.stage
	var go := func(count: int,heading:=Vector2.ZERO):
		for i in count:
			scene.steps += 1
			scene.making.settle(scene.steps)
			scene.fight.step(heading,scene.following,DT)
			scene.motion.carry(scene.making.tow("")*DT)
			scene.make(heading)
			scene.present(Vector2.ZERO,DT)
	go.call(30)
	check(stage.views.is_empty() and not stage.offered(),"far from any work nothing is drawn or offered")
	scene.visit("near_post")
	check(scene.motion.point.distance_to(AT)<3,"-- --work=near_post goes there")
	go.call(40)
	check(stage.views.size()==2 and scene.action.visible and scene.action.text=="E    Rock the post","two are in sight and one is offered (%s)" % scene.action.text)
	# Piles come first, residents next, as they always did.
	scene.mark_bundle(scene.motion.point,["silk"])
	go.call(1)
	check(scene.action.text=="E    Gather what lies here","a pile comes first")
	key(scene,KEY_E)
	go.call(12)
	check(scene.book.bag.get("silk")==1 and not stage.at_it,"and E takes it")
	var care: Dictionary = preload("res://residents.gd").PEOPLE.care
	var home: Vector2 = care.place
	preload("res://residents.gd").put("care",scene.motion.point+Vector2(1,0))
	go.call(1)
	check(scene.action.text.begins_with("E    Speak to"),"then whoever stands there (%s)" % scene.action.text)
	preload("res://residents.gd").put("care",home)
	go.call(12)
	key(scene,KEY_E)
	go.call(20)
	check(stage.at_it and scene.action.text=="E    Push","E begins, and then does what the work says (%s)" % scene.action.text)
	preload("res://residents.gd").put("care",scene.motion.point+Vector2(1,0))
	go.call(1)
	check(scene.action.text=="E    Push","at a work E is the work's, whoever strolls by")
	preload("res://residents.gd").put("care",home)
	check(scene.hero.tool!=null and scene.hero.tool.get_parent() is BoneAttachment3D and not blade_out(scene.hero),"what they hold is in their hand, and the blade is not")
	var view = stage.views.values()[0][0] if stage.views.values()[0][0].id=="near_post" else stage.views.values()[1][0]
	scene.following = true
	key(scene,KEY_E)
	go.call(3,Vector2.RIGHT*.01)
	check(view.taps==1 and scene.following,"E at a work does not stop somebody walking, and the view hears it at once")
	scene.following = false
	go.call(20,Vector2.RIGHT)
	check(view.drawn.size()==5 and view.own.size()==1,"the view is told what is shown and what is theirs")
	# Smooth between messages.
	var jumps := 0.0
	var moves := 0
	var last: Vector2 = view.drawn[1]
	for i in 120:
		go.call(1)
		moves += int(view.drawn[1]!=last)
		jumps = maxf(jumps,view.drawn[1].distance_to(last))
		last = view.drawn[1]
	check(moves>110 and jumps<.02,"it moves every step, evenly (%d of 120, most %.3f m)" % [moves,jumps])
	key(scene,KEY_ESCAPE)
	go.call(20)
	check(not stage.at_it and not scene.making.busy("") and scene.hero.tool==null and blade_out(scene.hero),"Esc stops, and the blade is back")
	# Another's work, seen by somebody only standing by, in shared play.
	var actor = preload("res://companion.gd").new()
	scene.add_child(actor)
	actor.setup("Briar",[AT,Vector2.ZERO,Vector2.RIGHT])
	var crowd := Node.new()
	crowd.set_script(load("res://tests/making/others.gd"))
	crowd.others["Briar"] = actor
	scene.net = crowd
	stage.clear()
	var frame := Protocol.work_head(5000,-1,false,"",Vector2.ZERO,[])
	frame.append(1)
	frame.append_array(Protocol.work_block(1,AT,[[0,[]]],[["Briar",["pole",.5,.5]],["Nobody",["pole",.5,.5]]],[0,Vector2.ZERO,0.0,Vector2.RIGHT,0]))
	frame.append(Protocol.WHOLE)
	stage.receive(Protocol.decode_work(frame,stage.spots))
	stage.advance(DT)
	stage.advance(DT)
	check(actor.tool!=null and stage.views.size()==1,"a companion at work is seen with it in hand")
	check(not blade_out(actor),"and nothing else in that hand")
	actor.set_body("dwarf_f")
	check(actor.tool!=null and actor.tool.is_inside_tree(),"in whatever body")
	actor.queue_free()
	await process_frame
	stage.advance(DT)
	for i in 200:
		stage.advance(DT)
	check(stage.views.is_empty(),"no word for a while and it is gone")
	scene.net = null
	crowd.free()
	scene.queue_free()
	await process_frame
	await process_frame

# Whether a sword or a dagger is to be seen in their hand, whichever kind of body.
static func blade_out(actor) -> bool:
	if not actor.painted:
		return "Sword" in actor.wearing
	return actor.skeleton.get_node("Sword").visible or (is_instance_valid(actor.made) and actor.made.visible)

# ---------------------------------------------------------------- the bench

# Careful pushes with the swing, careless late and too often, hammering always.
static func careful(sees: Dictionary) -> Array:
	if not sees.at_it:
		return [Vector2.RIGHT*.05,false,sees.words!=""]
	var lean: Vector2 = sees.shown[1] if sees.shown else Vector2.ZERO
	var most: float = .05+.25*sees.shown[2]
	return [Vector2(signf(lean.x),0),false,absf(lean.x)>most*.93 and sees.time-sees.get("last",-9.0)>1.2 and mark(sees)]

static func careless(sees: Dictionary) -> Array:
	if not sees.at_it:
		return [Vector2.RIGHT*.05,false,sees.words!=""]
	var lean: Vector2 = sees.shown[1] if sees.shown else Vector2.ZERO
	return [Vector2(signf(sees.get("old",0.0)),0),false,note(sees,lean.x) and sees.time-sees.get("last",-9.0)>1.0 and mark(sees)]

static func hammering(sees: Dictionary) -> Array:
	return [Vector2.RIGHT,false,true]

static func mark(sees: Dictionary) -> bool:
	sees.last = sees.time
	return true

# What was there most of a second ago.
static func note(sees: Dictionary,x: float) -> bool:
	if not sees.has("past"):
		sees.past = []
	sees.past.append(x)
	sees.old = sees.past.pop_front() if sees.past.size()>50 else 0.0
	return true

func bench():
	post({"lies":2.0,"fall":1.0})
	var felled := {}
	for mind in ["careful","careless","hammering"]:
		for ms in [0,150]:
			var total := 0
			for seeded in 4:
				var b = Bench.new(seeded+1)
				var p = b.player("Ann",AT+Vector2(-1.5,1),Callable(get_script(),mind),ms/1000.0)
				b.run(90)
				total += p.news.size()
			felled["%s %d" % [mind,ms]] = total
	print("Bench, posts felled in six minutes: ",felled)
	check(felled["careful 0"]>=1.5*maxi(felled["careless 0"],felled["hammering 0"]) and felled["careful 0"]>4,"the bench tells careful hands from quick ones")
	check(felled["careful 150"]>=.9*felled["careful 0"],"and shows what a slow connection costs")
	# The same seed, the same game.
	var ends := []
	for i in 2:
		var b = Bench.new(9)
		b.player("Ann",AT+Vector2(-1.5,1),careful,.08)
		b.run(20)
		ends.append([b.work("near_post").pushes,b.work("near_post").loose])
	check(ends[0]==ends[1],"a seed repeats")

# The example in docs/crafting/hands.md, taken out of the page and run.
func page():
	var text := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/crafting/hands.md"))
	var code := []
	for block in text.split("```").slice(1):
		if block.begins_with("gdscript\n") or block.begins_with("json\n"):
			code.append(block.substr(block.find("\n")+1))
	check(not text.is_empty(),"docs/crafting/hands.md is there to read: run this from a whole checkout, not a copy of game/ alone")
	check(code.size()>=3,"the page has its example")
	if code.size()<3:
		return
	for part in [["bell.gd",0],["bell_view.gd",1]]:
		FileAccess.open("user://"+part[0],FileAccess.WRITE).store_string(code[part[1]])
	var kinds: Dictionary = JSON.parse_string("{"+code[2]+"}")
	kinds.bell["script"] = "user://bell"
	var problems := Bench.use(kinds)
	check(problems.is_empty(),"its block is sound: %s" % [problems])
	var b = Bench.new(1)
	var ann = b.player("Ann",Vector2(1654,3940),func(sees): return [Vector2.RIGHT,false,not sees.at_it or sees.shown[1]==0 or sees.shown[0]>.2],.15)
	b.run(10)
	check(b.work("green_bell").rings>2 and ann.log.any(func(line): return "village" in line),"it rings (%d times)" % b.work("green_bell").rings)
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	scene.visit("green_bell")
	for i in 40:
		scene._physics_process(DT)
	key(scene,KEY_E)
	for i in 40:
		scene._physics_process(DT)
	check(scene.stage.at_it and scene.stage.views.size()==1 and scene.hero.tool!=null,"and is seen in play, rope in hand")
	scene.queue_free()
	await process_frame
	await process_frame
