# SPOILERS. What one comes upon round the Upper Lakes (upper.gd, tools/penobay/upper_marks.py):
# the fire at the Open Camp, the two stones, what lies in Mudpool and when it looks, how that
# is told, and that every place can be walked to and the Jam and the dams walked over.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/upper_marks.gd
extends SceneTree

const Upper = preload("res://upper.gd")
const View = preload("res://upper_view.gd")
const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Residents = preload("res://residents.gd")
const Protocol = preload("res://protocol.gd")
const Ground = preload("res://world/ground.gd")
const Marks = preload("res://world/pieces/upper.gd")
const Content = preload("res://content.gd")
const Bench = preload("res://tests/making/bench.gd")
const Fishing = preload("res://making/fishing.gd")
const Angling = preload("res://angling.gd")
var motion
var checks := 0
var failures := 0

func check(ok: bool,what: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",what)

func _initialize():
	run.call_deferred()

func run():
	motion = Motion.new()
	motion.index_map()
	fire()
	stones()
	island()
	told()
	places()
	drury()
	fish()
	print("Upper marks: %d checks, failures %d" % [checks,failures])
	quit(1 if failures else 0)

func pass_(u,seconds: float,hour:=12.0,people:=[]):
	for i in roundi(seconds*10):
		u.step(.1,hour,people)

func fire():
	var u := Upper.new()
	var at := Upper.camp()
	check(u.fire()==0 and not u.busy(),"a new world finds it laid")
	check(Upper.offer(at+Vector2(0,2),0,u.fire())=="light" and Upper.offer(at+Vector2(0,3),0,0)=="" and Upper.offer(at,-1,0)=="","to be lit by whoever stands at it")
	check(u.tend(at,0,"lay")=="" and u.tend(at+Vector2(9,0),0,"light")=="" and u.tend(at,0,"")=="" and u.tend(at,0,"burn")=="" and u.fire()==0,"and by nobody else, nor any other way")
	check(u.tend(at,0,"light") in Upper.DATA.camp.lit,"it catches")
	pass_(u,5)
	check(u.fire()>.95 and Upper.offer(at,0,u.fire())=="" and u.tend(at,0,"light")=="" and u.tend(at,0,"lay")=="","and while it burns there is nothing to do but sit")
	pass_(u,Upper.DATA.camp.burns)
	check(u.fire()==Upper.ASHES and not u.busy() and Upper.offer(at,0,u.fire())=="lay" and u.tend(at,0,"light")=="","burned down it has to be laid first")
	check(u.tend(at,0,"lay") in Upper.DATA.camp.laid and u.fire()==0 and u.tend(at,0,"lay")=="","by whoever cares to")

func stones():
	var a: Vector2 = Upper.DATA.stones.at[0]
	var b: Vector2 = Upper.DATA.stones.at[1]
	check(a.distance_to(b)>500,"six hundred metres apart")
	check(Upper.across(a+Vector2(0,-3),0)==b and Upper.across(b+Vector2(2,-2),0)==a,"what is said at one comes out at the other")
	check(not Upper.across(a+Vector2(0,-6),0).is_finite() and not Upper.across(a,1).is_finite() and not Upper.across((a+b)/2,0).is_finite(),"and nowhere else")
	check(Upper.hears(b+Vector2(0,-8),b) and not Upper.hears((a+b)/2,b) and not Upper.hears(b,Vector2.INF),"for whoever is standing there")
	check(not World.valid_name(Upper.STONE),"nobody can be called that")

func island():
	var u := Upper.new()
	var at := Upper.island()
	var by := [[at+Vector2(-20,0),0.0]]
	pass_(u,60,12.0,by)
	check(u.eye==0,"by day it is a stone")
	pass_(u,60,0.0,[])
	check(u.eye==0,"and with nobody there")
	pass_(u,60,23.8,[[at+Vector2(-20,0),5.0]])
	check(u.eye==0,"and when somebody runs about")
	pass_(u,Upper.DATA.island.waits-1,23.9,by)
	check(u.eye==0,"it takes its time")
	pass_(u,8,.1,by+[[at+Vector2(300,0),6.0]])
	check(u.eye==1,"round midnight, when it is quiet, it looks (%.2f)" % u.eye)
	pass_(u,1,.1,by+[[at+Vector2(10,0),6.0]])
	check(u.eye==0,"until somebody runs")
	pass_(u,Upper.DATA.island.waits+6,.1,by)
	check(u.eye==1,"it looks again")
	pass_(u,Upper.DATA.island.looks+8,.1,by)
	check(u.eye==0,"and has seen enough")
	pass_(u,120,.1,by)
	check(u.eye==0,"for the time being")

func told():
	var w = World.new(motion,"user://upper%d/" % randi())
	w.clock.running = false
	w.clock.hour = 12.0
	w.habitat.only([])
	w.join("Bo",2)
	var g = w.people.Bo
	g.fight.motion.point = Upper.camp()+Vector2(1,-1)
	var ask := func(key: String):
		g.request += 1
		w.action(g,g.request+1,Upper.VERB,"",key)
	var heard := func() -> float:
		return w.extras(g,null,true)[5]
	check(heard.call()==0,"laid, there is nothing to tell")
	ask.call("lay")
	check(w.upper.fire()==0,"the server says what can be done")
	ask.call("light")
	check(w.upper.fire()>Upper.ALIGHT and heard.call()==w.upper.fire(),"lit, whoever is near is told")
	for i in 30:
		w.step()
	check(w.upper.high>.1,"and it burns up as the world goes on")
	g.fight.motion.point = Upper.camp()+Vector2(200,0)
	check(heard.call()==0,"and nobody else")
	# One byte carries it, and what it says survives the way.
	for value in [Upper.ASHES,Upper.ALIGHT+.01,.5,1.0]:
		var s := StreamPeerBuffer.new()
		Protocol.put_glass(s,[],0.0,value)
		s.seek(0)
		var back: float = Protocol.get_glass(s)[2]
		check(Upper.offer(Upper.camp(),0,back)==Upper.offer(Upper.camp(),0,value) and absf(back-value)<.005,"%.2f comes out as %.3f" % [value,back])
	var hum: AudioStreamWAV = View.drone()
	check(hum.data.size()==44100 and hum.loop_end==22050,"the cords have a tone that meets itself")
	check(View.note(.95,0)<View.note(.1,0)-.2,"the cords hum lower before it rains")

func open(p: Vector2) -> bool:
	return not motion.map.blocked(p)

func places():
	var map = motion.map
	for spot in [["the Put-Down",Vector2(4690,7545)],["the Argument",Vector2(4639,8329)],["the Open Camp",Upper.camp()+Vector2(0,-2)],["the Last Bench",Vector2(5562,10334)],
			["the drive camp",Vector2(6050,8688)],["Say",Upper.DATA.stones.at[0]+Vector2(0,-3)],["Pardon",Upper.DATA.stones.at[1]+Vector2(0,-3)],["Lodge Flats",Vector2(5085,9195)]]:
		check(open(spot[1]),"one can stand at %s" % spot[0])
	# Over the Jam from shore to shore, down the middle and along either edge.
	for n in [8800.0,8798.2,8801.6]:
		var shut := []
		for x in range(5326,5430):
			if map.blocked(Vector2(x+.5,n)):
				shut.append(x)
		check(shut.is_empty(),"the Jam can be walked at %.1f (%s)" % [n,shut])
	check(map.kind_at(Vector2(5378.5,8800))==Ground.DECK,"over water")
	for ends in DAMS:
		var a: Vector2 = ends[0]
		var b: Vector2 = ends[1]
		var wet := 0
		var shut := 0
		for i in 201:
			var p := a.lerp(b,i/200.0)
			wet += int(map.kind_at(p)==Ground.DECK)
			shut += int(map.blocked(p))
		check(shut==0 and wet>90,"the dam from %s can be walked (%d shut, %d over water)" % [a,shut,wet])
	for id in Content.data("residents"):
		check(id!="drury" or Residents.PEOPLE.has(id),"Drury has somewhere to stand")

# As upper_marks.py has them.
const DAMS := [[Vector2(5086,9203),Vector2(5086,9249)],[Vector2(5086,9249),Vector2(5106,9301)],[Vector2(5179,9238),Vector2(5174,9296)],[Vector2(5019,9196),Vector2(5012,9161)],[Vector2(5226,9192),Vector2(5262,9192)]]

# The beach at the Last Bench. The fish of the lakes are data (data/making.json): each goes by
# the name of one that behaves as it does.
func fish():
	var bench := Bench.new(3)
	var w = bench.work("longreach")
	check(bench.motion.clear_spot(w.stand,0) and w.away(w.stand)<=w.reach,"one can stand there and cast")
	for from in [w.stand,Vector2(5552,10350),Vector2(5590,10351.5)]:
		for k in 16:
			check(w.water(Fishing.lands(from,Vector2.from_angle(k*TAU/16)*.6,w.tuning,w.water)),"a cast from %s finds water" % from)
	var kinds: Dictionary = w.tuning.kinds
	check(kinds.trout.item=="landlocked_salmon" and kinds.eel.item=="cusk" and kinds.pollock.item=="togue" and kinds.old.title=="Old Interest","salmon, cusk, togue and him")
	check(bench.work("west_water").tuning.kinds.trout.item=="brook_trout" and bench.work("west_water").tuning.kinds.old.title=="Old Arrears" and kinds.chub.item=="chub","and nobody else's fish have changed")
	for fish in w.shoal:
		check(w.water(w.place_of(fish.entry,0,3.0)),"%s lives in the water" % fish.spec.title)
	var spare := Angling.best_spare()
	check(Angling.fight(kinds.pollock,20.0,spare,w.tuning).beyond and not Angling.fight(kinds.pollock,60.0,0,w.tuning).beyond,"a togue wants somebody who can fish")
	check(Angling.fight(kinds.old,80.0,0,w.tuning).beyond and not Angling.ready(kinds.old,85.0,0,w.tuning) and not Angling.fight(kinds.old,100.0,spare,w.tuning).beyond,"and he the best there is")

func drury():
	var man: Dictionary = Residents.PEOPLE.drury
	check(motion.map.kind_at(man.home)==Ground.DECK,"he lives on the Jam")
	var spots: Dictionary = Content.data("routines").spots
	for name in spots:
		if String(name).begins_with("jam "):
			var at = spots[name]
			var p: Vector2 = Vector2(at[0],at[1]) if at is Array else at.at if at is Dictionary else at
			check(open(p),"and can get to %s" % name)
	for kind in Marks.RINGS:
		check(FileAccess.file_exists("res://props/upper/%s.tscn" % String(kind).trim_suffix("_")),"%s is a prop" % kind)
