extends SceneTree

# 0.58: inside the tavern and the mayor's house the street is hidden, daylight
# comes in at the doors and windows, and nothing of it is left once outside. How it looks still needs
# eyes (tests/indoors_views.gd); this keeps the rules it goes by.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/indoors.gd
const CENTER := Vector2(1474,3978)
const NORTH := Vector2(.258819,.965926)
const EAST := Vector2(.965926,-.258819)
const WALL := 2.76*1.65
const MAYOR := Vector2(1424,3982)
const RUN := 6.5/60          # metres in a frame at a full run
const Map = preload("res://world/map.gd")
var failures := 0
var scene
var house

func check(ok: bool,what: String):
	if not ok:
		failures += 1
		push_error("FAIL "+what)

func _initialize():
	run.call_deferred()

# Stand somewhere and let everything that goes by it catch up.
func stand(p: Vector2,settle:=true):
	scene.motion.point = p
	house._process(1.0 if settle else 1/60.0)

func look(hour: float,seconds:=3.0):
	var at := Vector3(scene.motion.point.x,scene.motion.map.height(scene.motion.point),-scene.motion.point.y)
	for i in int(seconds*30):
		scene.light.housed = scene.stream.housed()
		scene.lamps.housed = scene.light.housed
		scene.lamps.house = scene.stream.house
		scene.light.advance(hour,1/30.0)
		scene.lamps.advance(hour,at,1/30.0)

func run():
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.set_process(false)
	scene.set_physics_process(false)
	scene.motion.point = CENTER+NORTH*12
	scene.motion.ensure_at(CENTER)
	for i in 400:
		scene.stream.update(CENTER,true)
		await process_frame
		if scene.stream.shown.has(Map.key_at(CENTER)) and i>20:
			break
	scene.lamps.gather()
	var found: Array = scene.stream.shown[Map.key_at(CENTER)].find_children("SaltAndLantern","Node3D",true,false)
	check(found.size()==1,"the tavern stands there")
	house = found[0]
	house.set_process(false)
	walking()
	street()
	light()
	others()
	storm()
	upstairs()
	await tower()
	await leaving()
	scene.queue_free()
	await process_frame
	print("Indoors failures ",failures)
	quit(1 if failures else 0)

func walking():
	stand(CENTER+NORTH*30)
	check(house.amount==0 and not house.opened and scene.stream.house==null,"shut and forgotten from afar")
	stand(CENTER)
	check(house.amount==1.0 and scene.stream.house==house and house.curtain.visible,"nothing but the room from the middle of it")
	for side in [-1,1]:
		var last := 0.0
		var steepest := 0.0
		stand(CENTER+NORTH*side*(WALL+4))
		check(house.amount==0,"nothing hidden from the street, side %d" % side)
		for i in int((WALL+4)/RUN):
			stand(CENTER+NORTH*side*(WALL+4-i*RUN),false)
			check(house.amount>=last-.0001,"it only closes in on the way in")
			steepest = maxf(steepest,house.amount-last)
			last = house.amount
		check(last==1.0,"closed by the middle")
		check(steepest<.06,"and never at a jump, even at a run (%.3f a frame)" % steepest)
		var doorway: Vector2 = CENTER+NORTH*side*WALL
		stand(doorway)
		var halfway: float = house.amount
		check(halfway>.1 and halfway<.6,"part closed in the doorway (%.2f)" % halfway)
		for i in 120:
			stand(doorway,false)
		check(is_equal_approx(house.amount,halfway),"and it stays so for whoever stands in it")
	# A roof that would hide a traveller behind it opens too, and that is all.
	var behind := 0
	for i in range(0,60):
		stand(CENTER+NORTH*(WALL+3.6+i*.1)+EAST*2)
		behind += int(house.opened)
		check(house.amount==0 and not house.curtain.visible,"nothing hidden behind the house")
	check(behind>5,"though it is open there (%d)" % behind)
	# Along the outside of a wall, away from its door.
	stand(CENTER+EAST*7)
	check(house.amount==0,"nor beside it")

func street():
	stand(CENTER)
	check(scene.stream.hides(CENTER-NORTH*12),"the street is out of sight")
	check(scene.stream.hides(CENTER+EAST*8),"and what is beyond a wall")
	for side in [-1,1]:
		check(not scene.stream.hides(CENTER+NORTH*side*(WALL+1.5)),"the doorstep is not")
	check(not scene.stream.hides(CENTER+EAST*4-NORTH*3),"nor any corner of the room")
	stand(CENTER-NORTH*WALL)
	check(not scene.stream.hides(CENTER-NORTH*12),"from the doorway the street shows")

func light():
	stand(CENTER+NORTH*30)
	look(12.0)
	var fill: float = scene.light.env.ambient_light_energy
	var sun: float = scene.light.sun.light_energy
	var candles: Array = scene.lamps.places.filter(func(p): return p.get("within",false))
	check(candles.size()>=1,"candles in the tavern")
	var lit := func(): return scene.lamps.slots.filter(func(s): return s.place!=null and s.place.get("within",false) and s.lamp.visible)
	stand(CENTER-NORTH*8)
	look(22.0)
	check(lit.call().is_empty(),"that nobody outside is lit by, even at night")
	stand(CENTER)
	look(12.0)
	check(scene.light.env.ambient_light_energy<fill*.8,"dimmer indoors")
	check(is_equal_approx(scene.light.sun.light_energy,sun),"with the sun as it was: the roof is what stops it")
	check(lit.call().size()==1,"and the candles lit at noon")
	check(scene.lamps.slots.filter(func(s): return s.lamp.visible).size()<=scene.lamps.POOL,"within the pool")
	check(house.roofing.visible and house.roofing.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,"by a roof only its shadow shows")
	check(house.panes()[0].size()==8,"with the model's eight windows")
	look(0.0)
	var night: float = scene.light.env.ambient_light_energy
	check(night>0 and night<fill*.8,"a room at night can still be seen in")
	stand(CENTER+NORTH*30)
	look(12.0)
	check(is_equal_approx(scene.light.env.ambient_light_energy,fill),"and the day is as it was outside")
	check(lit.call().is_empty(),"with the candles out")
	check(not house.roofing.visible and not house.shafts.visible and not house.curtain.visible,"and nothing left over")

func others():
	var orris = scene.neighbors.actors.values()[0]
	var id = scene.neighbors.actors.keys()[0]
	var person: Dictionary = scene.neighbors.Residents.PEOPLE[id]
	var home: Vector2 = person.place
	var seen := func(at: Vector2,from: Vector2) -> bool:
		scene.neighbors.Residents.put(id,at)
		stand(from)
		scene.neighbors.animate(from,1/60.0,scene.stream)
		return orris.visible
	check(seen.call(CENTER-NORTH*9,CENTER-NORTH*6.5),"someone in the street is seen from the street")
	check(not seen.call(CENTER-NORTH*9,CENTER),"and not from the room")
	check(seen.call(CENTER-NORTH*(WALL+1.2),CENTER),"someone on the doorstep is")
	check(seen.call(CENTER+NORTH*2,CENTER),"and someone in the room")
	# Against the west wall, with somebody close on the other side of it.
	var wall: Vector2 = CENTER-EAST*4.4
	scene.neighbors.Residents.put(id,CENTER-EAST*6.2)
	stand(wall)
	check(scene.neighbors.Residents.nearest(wall)==id and scene.nearby_resident()=="","nobody talks through the wall")
	scene.neighbors.Residents.put(id,CENTER-EAST*3)
	check(scene.nearby_resident()==id,"but to someone in the room they do")
	scene.neighbors.Residents.put(id,home)

# The mayor's house has a cellar, a hall and a study. From the cellar the garden
# used to show all round, level with the floor, and the house seemed to slide.
func upstairs():
	var tavern = house
	var found: Array = scene.stream.shown[Map.key_at(MAYOR)].find_children("MayorsHouse","Node3D",true,false)
	check(found.size()==1,"the mayor's house stands there")
	house = found[0]
	house.set_process(false)
	var on := func(p: Vector2,storey:=0):
		scene.motion.storey = storey
		stand(MAYOR+p)
		# The other house lets go of the street.
		tavern._process(1.0)
	var lit := func() -> Array: return Array(house.roofing.material_override.get_shader_parameter("window_at")).slice(0,house.roofing.material_override.get_shader_parameter("windows"))
	on.call(Vector2(0,-12))
	check(house.amount==0 and scene.stream.house==null,"nothing hidden from the garden path")
	var last := 0.0
	var steepest := 0.0
	for i in int(12/RUN):
		stand(MAYOR+Vector2(0,-12+i*RUN),false)
		check(house.amount>=last-.0001,"the hall only closes in on the way in")
		steepest = maxf(steepest,house.amount-last)
		last = house.amount
	check(last==1.0 and steepest<.06,"smoothly, at a run (%.3f a frame)" % steepest)
	check(not scene.stream.hides(MAYOR+Vector2(0,-8.5)) and scene.stream.hides(MAYOR+Vector2(9,0)),"with the doorstep in sight, and no garden")
	on.call(Vector2(0,0))
	var hall: Array = lit.call()
	check(hall.size()>=8 and hall.all(func(w): return w.y<3.2),"the hall's own windows light it (%d)" % hall.size())
	check(house.curtain.material_override.get_shader_parameter("whole")==0.0,"and nothing hides the hall itself")
	# Down the stair on foot, and it never opens on the way.
	var darkest := 0.0
	for i in 40:
		stand(MAYOR+Vector2(4.7,-2.5+i*.1),false)
		check(house.amount==1.0,"nothing opens on the stair")
		darkest = maxf(darkest,house.curtain.material_override.get_shader_parameter("whole"))
	check(darkest>.95,"where it is dark as one floor gives way to the next (%.2f)" % darkest)
	on.call(Vector2(0,2),-1)
	check(house.amount==1.0 and scene.stream.house==house,"nor in the cellar")
	check(lit.call().is_empty() and house.lid.visible and house.shafts.mesh==null,"where no daylight comes")
	check(scene.stream.hides(MAYOR+Vector2(0,-8.5)),"and the doorstep is out of sight as well")
	on.call(Vector2(0,-6.4),-1)
	check(house.amount==1.0,"even right under the door")
	on.call(Vector2(0,-1),1)
	var study: Array = lit.call()
	check(house.amount==1.0 and study.size()>=8 and study.all(func(w): return w.y>3.2) and not house.lid.visible,"the study has its own windows (%d)" % study.size())
	check(study.size()+hall.size()==house.panes()[0].size(),"and between them that is all there are")
	var garden: Array = house.put_away.filter(func(t): return t!=house)
	check(garden.size()>3 and garden.all(func(t): return not t.visible),"what stands in the garden is put away (%d)" % garden.size())
	on.call(Vector2(0,-14))
	check(house.amount==0 and not house.curtain.visible and not house.roofing.visible and scene.stream.house==null,"and outside nothing is left of it")
	check(garden.all(func(t): return t.visible) and house.put_away.is_empty(),"and the garden is back")
	on.call(Vector2(0,10))
	check(house.amount==0,"nothing hidden behind it")
	house.set_process(true)
	house = tavern

# 0.59 brought weather. None of it comes in.
func storm():
	var skies = scene.skies
	var tile = scene.stream.shown[Map.key_at(CENTER)]
	skies.cover_up(tile,true)
	var white: Array = tile.find_children("*","GeometryInstance3D",true,false).filter(func(n): return n.material_overlay==skies.coat_for(tile))
	check(house.room.mesh!=null and not white.is_empty() and not white.any(func(n): return house.is_ancestor_of(n)),"no snow on the tables")
	skies.cover_up(tile,false)
	check(house.room.position.y*house.unit>.015,"nor ground over the boards")
	skies.cloud = 1.0
	skies.fall = .9
	skies.white = 1.0
	stand(CENTER+NORTH*12)
	look(12.0)
	check(scene.light.now.far<120,"snow closes in the distance (%.0f)" % scene.light.now.far)
	skies._look = 0.0
	skies.coat(.1)
	check(skies._look>0,"and is laid on what stands about")
	stand(CENTER)
	look(12.0)
	check(scene.light.now.far>250,"but does not hang in the room (%.0f)" % scene.light.now.far)
	skies._look = 0.0
	skies.coat(.1)
	check(skies._look<=0,"and waits with what is put away")
	skies.cloud = 0.0
	skies.fall = 0.0
	skies.white = 0.0

# The lighthouse is round, has five rooms and a stair out onto a gallery.
func tower():
	var map = scene.motion.map
	var middle: Vector2 = scene.glass.centre
	stand(CENTER+NORTH*30)
	scene.motion.ensure_at(middle)
	scene.motion.point = middle+Vector2(0,-30)
	for i in 400:
		scene.stream.update(middle,true)
		await process_frame
		if scene.stream.shown.has(Map.key_at(middle)) and i>20:
			break
	var found: Array = scene.stream.shown[Map.key_at(middle)].find_children("Lighthouse","Node3D",true,false)
	check(found.size()==1,"the lighthouse stands there")
	house = found[0]
	house.set_process(false)
	scene.motion.storey = 0
	stand(middle+Vector2(0,-30))
	check(house.amount==0 and scene.stream.house==null,"nothing hidden from outside it")
	for level in 5:
		scene.motion.storey = level
		stand(middle+Vector2(0,-3))
		check(house.amount==1.0 and scene.stream.house==house and house.curtain.visible,"nothing but the room on floor %d" % level)
	scene.motion.storey = 5
	stand(middle+Vector2(0,-4.5))
	check(house.amount==0 and scene.stream.house==null and not house.curtain.visible,"everything from the gallery")
	check(house.put_away.is_empty(),"and it is all back")
	scene.motion.storey = 0
	stand(middle+Vector2(0,-30))
	check(house.amount==0,"nor from outside again")
	house.set_process(true)
	scene.motion.ensure_at(CENTER)
	scene.motion.point = CENTER+NORTH*30
	for i in 400:
		scene.stream.update(CENTER,true)
		await process_frame
		if scene.stream.shown.has(Map.key_at(CENTER)) and i>20:
			break
	house = scene.stream.shown[Map.key_at(CENTER)].find_children("SaltAndLantern","Node3D",true,false)[0]
	house.set_process(false)

func leaving():
	# The ground it stands on may be freed with the traveller still counted in it.
	stand(CENTER)
	check(scene.stream.housed()==1.0,"inside")
	house.get_parent().remove_child(house)
	check(scene.stream.house==null and scene.stream.housed()==0.0,"not once the house is gone")
	house.free()
	await process_frame
	check(scene.stream.housed()==0.0 and not scene.stream.hides(CENTER),"nor after")
