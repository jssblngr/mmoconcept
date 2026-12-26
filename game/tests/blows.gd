# What a blow that lands looks and sounds like (blows.gd, audio/soundscape.gd).
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/blows.gd
extends SceneTree

const Blows = preload("res://blows.gd")
const Player = preload("res://player.gd")
const Soundscape = preload("res://audio/soundscape.gd")
const Places = preload("res://tests/places.gd")
const DT := 1.0/60
var failures := 0
var scene
var ears
var f

# Another traveller, as companion.gd keeps them.
class Friend extends Node3D:
	var bow = null
	var point := Vector2.ZERO
	var samples := []
	var cursor := 0.0
	var phase := 0.0
	var speed := 0.0
	var state = preload("res://player.gd").new()

class Link extends Node:
	var online := true
	var others := {}

func check(ok: bool,label: String):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	Soundscape.force = true
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	if scene.voyage:
		scene.disembark()
		scene.motion.storey = 0
	ears = scene.get_node("Soundscape")
	ears.set_physics_process(false)
	f = scene.fight
	f.rng.seed = 3
	f.player.hand = 999.0
	swings()
	kinds()
	arrows()
	friends()
	passing()
	print("Blow failures ",failures)
	quit(1 if failures else 0)

func tick():
	scene.present(Vector2.ZERO,DT)
	ears.observe(DT)

# One of these, an arm's length east of the traveller, awake and going nowhere.
func bring(kind: String):
	var s = f.actors.filter(func(a): return a.definition.kind==kind)[0]
	scene.motion.storey = 0
	scene.motion.point = Places.OPEN
	f.roster.list.assign([s])
	s.asleep = false
	s.hidden = false
	s.point = Places.OPEN+Vector2(1.2,0)
	s.health = 5
	s.dead_time = 0.0
	s.flash = 0.0
	s.pose = 0
	f.player.cooldown = 0.0
	scene.blows.flying.clear()
	scene.blows.stains.clear()
	scene.blows.coming.clear()
	for i in 90: tick()
	ears.trace.clear()
	check(scene.creatures.has(s.place),"%s is in sight" % kind)
	return s

# As encounter.gd strike leaves things.
func swing(s,lands: bool,last:=false):
	f.player.cooldown = Player.INTERVAL
	if lands:
		s.flash = .16
		if last:
			s.health = 0

# Runs on, and says on which step things were first seen or heard.
func follow(s,steps: int) -> Dictionary:
	var first := {}
	var most := 0
	for i in steps:
		tick()
		var model = scene.creatures.get(s.place)
		for thing in [["drops",scene.blows.flying.size()>0],["mark",scene.blows.stains.size()>0],["flinch",model!=null and model.struck>.05]]:
			if thing[1] and not first.has(thing[0]):
				first[thing[0]] = i
		for t in ears.trace:
			if not first.has(t[1]):
				first[t[1]] = i
		most = maxi(most,scene.blows.flying.size())
		f.player.cooldown = maxf(0,f.player.cooldown-DT)
		if s.health>0:
			s.flash = maxf(0,s.flash-DT)
		else:
			s.dead_time += DT
	first.most = most
	return first

func swings():
	var due := roundi(Blows.LANDS*60)
	var s = bring("rat")
	swing(s,true)
	var seen := follow(s,60)
	check(seen.get("swing")==0,"the swing is heard as it begins: %s" % seen)
	for thing in ["drops","flinch","strike","rat_hurt"]:
		check(absi(seen.get(thing,-99)-due)<=1,"%s comes with the blade: %s" % [thing,seen])
	check(seen.get("mark",0)>due and not seen.has("miss") and not seen.has("hit"),"then marks on the ground: %s" % seen)
	var usual: int = seen.most
	s = bring("rat")
	swing(s,false)
	seen = follow(s,60)
	check(seen.has("miss") and not seen.has("strike") and not seen.has("swing"),"a miss sounds like one: %s" % seen)
	check(not seen.has("drops") and not seen.has("mark") and not seen.has("flinch"),"and shows nothing: %s" % seen)
	s = bring("rat")
	swing(s,true,true)
	seen = follow(s,60)
	check(seen.has("rat_die") and not seen.has("rat_hurt") and seen.most>usual,"the last blow is the biggest: %s" % seen)

func kinds():
	for kind in ["boar","crab","bristleback","redjaw","mossback","gull"]:
		var s = bring(kind)
		swing(s,true)
		tick()
		var seen := follow(s,14)
		check(seen.has("strike") and seen.has("drops"),"%s: %s" % [kind,seen])
		var paint: Color = Blows.OTHERS.get(s.definition.shape,Blows.RED)
		check(scene.blows.flying.all(func(d): return absf(d[3].h-paint.h)<.03),"%s bleeds its own colour" % kind)
	var wisp = bring("wisp")
	swing(wisp,true)
	var lit := follow(wisp,40)
	check(lit.has("flinch") and lit.has("strike") and not lit.has("drops") and not lit.has("mark"),"a marsh light only flares: %s" % lit)
	# The largest there is, struck from as far off as a blade reaches it.
	for kind in ["bear","mossback","redjaw"]:
		var s = bring(kind)
		var usual: Dictionary = s.definition
		var forms: Array = f.KINDS[kind].forms
		s.definition = forms.reduce(func(a,b): return a if a.reach>b.reach else b)
		s.point = Places.OPEN+Vector2(s.definition.reach,0)
		for i in 5: tick()
		ears.trace.clear()
		swing(s,true)
		var seen := follow(s,30)
		check(seen.has("strike") and seen.has("swing") and not seen.has("miss"),"%s, %.1f m off: %s" % [s.definition.id,s.definition.reach,seen])
		s.definition = usual

func arrows():
	var s = bring("boar")
	s.flash = .16
	var seen := follow(s,30)
	check(seen.get("hit")==0 and seen.get("flinch")==0,"an arrow is there at once: %s" % seen)
	check(not seen.has("strike") and not seen.has("drops"),"and draws nothing: %s" % seen)

func friends():
	var link := Link.new()
	var friend := Friend.new()
	scene.add_child(friend)
	var s = bring("boar")
	scene.net = link
	link.others.Thorn = friend
	scene.motion.point = Places.OPEN+Vector2(-5,0)
	friend.point = Places.OPEN
	friend.position = scene.land.at(friend.point.x,friend.point.y)
	friend.samples = [[100,null]]
	friend.cursor = 93.0
	for i in 5: ears.observe(DT)
	ears.trace.clear()
	# The creature is seen struck now, and their swing seven steps later.
	s.flash = .16
	var by := Blows.landing(scene,s)
	check(by.get("who")==friend and absf(by.wait-Blows.LANDS-7*DT)<.001,"their blade, when it is seen to land: %s" % by)
	var first := {}
	for i in 40:
		if i==7:
			friend.state.cooldown = Player.INTERVAL
		scene.blows.advance(DT)
		ears.observe(DT)
		if scene.blows.flying and not first.has("drops"):
			first.drops = i
		for t in ears.trace:
			if not first.has(t[1]):
				first[t[1]] = i
		s.flash = maxf(0,s.flash-DT)
	check(first.get("swing")==7 and not first.has("miss"),"a friend's swing that lands is not a miss: %s" % first)
	check(absi(first.get("strike",-99)-14)<=1 and absi(first.get("drops",-99)-14)<=1,"and lands with their blade: %s" % first)
	friend.bow = self
	check(Blows.landing(scene,s).is_empty(),"unless they have a bow out")
	# Whoever strikes and is out of sight before it lands: the blow lands all the same, and
	# nobody's game stops over it (0.88.1).
	friend.bow = null
	scene.blows.flying.clear()
	s.flash = 0
	scene.blows.advance(DT)
	s.flash = .16
	scene.blows.advance(DT)
	check(scene.blows.coming.size()==1,"a blow is on its way")
	link.others.clear()
	friend.free()
	for i in 30:
		s.flash = maxf(0,s.flash-DT)
		scene.blows.advance(DT)
	check(scene.blows.coming.is_empty() and not scene.blows.flying.is_empty(),"and lands though they have gone")
	scene.net = null
	link.free()

# It costs nothing once it is over, and never grows.
func passing():
	var s = bring("boar")
	for i in 12:
		swing(s,true)
		follow(s,8)
		s.flash = 0
	check(scene.blows.flying.size()<=Blows.DROPS and scene.blows.stains.size()<=Blows.MARKS,"no more than there is room for")
	check(scene.blows.drops.visible and scene.blows.drops.multimesh.visible_instance_count==scene.blows.flying.size(),"all of them drawn")
	var place: Vector3 = scene.blows.stains[-1][0].origin
	check(absf(place.y-scene.land.at(place.x,-place.z).y)<.05,"marks lie on the ground")
	for i in roundi((Blows.STAY+2)*60): scene.blows.advance(DT)
	check(not scene.blows.drops.visible and not scene.blows.marks.visible and scene.blows.stains.is_empty(),"and then it is gone")
	# Whoever starts afresh is not shown what came before.
	swing(s,true)
	scene.reset(false)
	check(scene.blows.coming.is_empty(),"nothing left from another fight")
