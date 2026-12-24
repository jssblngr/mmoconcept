# The lighthouse (0.62): up every stair and down again as the server walks it,
# round its gallery, what the walls and the well hold back, the way there from
# the beach, and which way the view looks from the rail.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/lighthouse.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Lighthouse = preload("res://world/pieces/lighthouse.gd")
const Vista = preload("res://vista.gd")
var failures := 0
var world
var guest
var walker
var centre: Vector2
var base := 0.0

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
	var m := Motion.new()
	m.index_map()
	world = World.new(m,"user://lighthouse")
	check(world.join("Finn",2)=="","join")
	guest = world.people.Finn
	walker = guest.fight.motion
	centre = m.map.sites.filter(func(s): return s.site=="lighthouse")[0].at
	var plan = m.map.building_at(centre)
	check(plan!=null and plan.open==Lighthouse.GALLERY,"the plan is baked, with its open floor")
	base = plan.base
	approach()
	climb()
	gallery()
	descend()
	outside()
	await view()
	print("Lighthouse failures ",failures)
	quit(1 if failures else 0)

# Real server steering, braking and all.
func walk(target: Vector2,near:=.1) -> bool:
	for i in 400:
		var before: float = walker.height_at(walker.point)
		var delta: Vector2 = target-walker.point
		if delta.length()<near:
			return true
		world.steer(guest,guest.sequence+1,(delta*1.6).limit_length(),true)
		world.step()
		check(absf(before-walker.height_at(walker.point))<.16,"a jump in height at %s, floor %d" % [walker.point-centre,walker.storey])
	check(false,"could not get to %s from %s on floor %d" % [target-centre,walker.point-centre,walker.storey])
	return false

func press(direction: Vector2,ticks: int):
	for i in ticks:
		world.steer(guest,guest.sequence+1,direction,true)
		world.step()

func on(level: int):
	check(walker.storey==level and absf(walker.height_at(walker.point)-base-level*Lighthouse.RISE)<.02,"on floor %d (%d, %.2f)" % [level,walker.storey,walker.height_at(walker.point)-base])

func again():
	var level: int = walker.storey
	var here: Vector2 = walker.point
	world.leave("Finn")
	check(world.join("Finn",2)=="","back in")
	guest = world.people.Finn
	walker = guest.fight.motion
	check(walker.storey==level and walker.point.distance_to(here)<.02,"wakes on floor %d where they slept" % level)

# By the path from the beach trail, in at the door.
func approach():
	walker.point = Vector2(1231,4266)
	walker.ensure_at(walker.point)
	# Crabs live beside the path, and now and then one stood in the way.
	for creature in world.habitat.actors:
		if creature.point.distance_to(walker.point)<200:
			creature.health = 0
			creature.dead_time = -1e6
	for p in [Vector2(1206,4256),Vector2(1176,4251),Vector2(1146,4256),Vector2(1118,4254),Vector2(1094,4260),Vector2(1076,4268),Vector2(1066,4274.6)]:
		walk(p,.8)
	walk(centre+Vector2(0,-4.0))
	on(0)
	for a in [150.0,90.0,20.0,330.0,270.0,210.0]:
		walk(centre+Lighthouse.way(a,2.6),.3)
	on(0)

# From a stair's end, round the room on the side that is clear, to the next.
func across(from: float,to: float,r: float):
	var way := from
	while absf(wrapf(to-way,-360.0,360.0))>18.0:
		way += 16.0*signf(to-way)
		walk(centre+Lighthouse.way(way,r),.3)

func climb():
	for k in Lighthouse.GALLERY:
		var f: Array = Lighthouse.flight(k)
		var along: Vector2 = (f[1]-f[0]).normalized()
		if k%2==0:
			across(210.0 if k==0 else 232.0,100.0,2.35 if k<4 else 2.0)
		else:
			across(368.0,336.0,3.3)
		walk(centre+f[0]-along*.55,.15)
		on(k)
		walk(centre+f[0].lerp(f[1],.4))
		check(walker.storey==k,"below the middle of stair %d" % k)
		walk(centre+f[0].lerp(f[1],.6))
		check(walker.storey==k+1,"over the middle of it")
		if k%2==0:
			again()
		walk(centre+f[0].lerp(f[1],.4))
		check(walker.storey==k,"and back down")
		walk(centre+f[1]+along*.5,.15)
		on(k+1)
	again()

func gallery():
	check(guest.fight.motion.open_sky(),"the gallery is under the sky")
	for a in range(0,361,12):
		walk(centre+Lighthouse.way(a,4.9),.35)
	on(Lighthouse.GALLERY)
	for a in [300.0,240.0,130.0]:
		across(rad_to_deg(atan2(walker.point.x-centre.x,walker.point.y-centre.y)),a-360.0,4.7)
		press(Lighthouse.way(a),50)
		check(walker.point.distance_to(centre)<5.7 and walker.storey==Lighthouse.GALLERY,"the rail holds (%.2f)" % walker.point.distance_to(centre))
		press(-Lighthouse.way(a),90)
		check(walker.point.distance_to(centre)>1.75,"and so does the glass (%.2f)" % walker.point.distance_to(centre))
	across(130.0,368.0,4.6)

func descend():
	for k in range(Lighthouse.GALLERY-1,-1,-1):
		var f: Array = Lighthouse.flight(k)
		var along: Vector2 = (f[1]-f[0]).normalized()
		walk(centre+f[1]+along*.5,.15)
		walk(centre+f[0]-along*.55,.15)
		on(k)
		if k>0:
			# Nobody falls down the well.
			press(-(walker.point-centre).normalized(),70)
			check(walker.storey==k and walker.point.distance_to(centre)>Lighthouse.WELL[k],"the well has a rail on floor %d" % k)
			var a := fposmod(rad_to_deg(atan2(walker.point.x-centre.x,walker.point.y-centre.y)),360.0)
			if k%2==0:
				across(a,232.0,2.35 if k<4 else 2.0)
			else:
				across(a,366.0 if a>180 else 6.0,2.2 if a<180 else 3.3)
	across(96.0,178.0,2.6)
	walk(centre+Vector2(0,-9.5))
	check(walker.storey==0 and walker.map.building_at(walker.point)==null,"out again")

func outside():
	for a in range(0,360,30):
		var way := Lighthouse.way(a)
		if a==180:
			continue
		walker.point = centre+way*9.0
		walker.storey = 0
		walker.velocity = Vector2.ZERO
		press(-way,80)
		check(walker.point.distance_to(centre)>6.3 and walker.storey==0,"the wall holds from %d (%.2f)" % [a,walker.point.distance_to(centre)])

# On a player's computer: the view from the rail looks outward and goes round.
func view():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.set_process(false)
	scene.set_physics_process(false)
	var v = scene.vista
	var m = scene.motion
	m.storey = Lighthouse.GALLERY
	for a in [330.0,60.0,150.0,240.0]:
		m.point = centre+Lighthouse.way(a,5.3)
		m.ensure_at(m.point)
		for i in 400:
			v.update(m.point,1/60.0)
		check(absf(wrapf(scene.turn()+a,-180,180))<2.0,"looks out from the rail at %d (%.0f)" % [a,scene.turn()])
		check(v.lift>.97,"and up")
		scene.sync_view()
		# Round by the right hand is to the right on the screen, and the cursor
		# there steers that way.
		var size := root.get_visible_rect().size
		var side := Lighthouse.way(a+90.0)
		var feet: Vector3 = scene.hero.position
		var cursor: Vector2 = scene.camera.unproject_position(feet+Vector3(side.x,0,-side.y)*3.0)
		check(cursor.x>scene.camera.unproject_position(feet).x,"right is right at %d" % a)
		check(scene.screen_heading(cursor-size*.5,size.y).normalized().dot(side)>.99,"and steers right at %d" % a)
	m.point = centre+Lighthouse.way(150,2.7)
	for i in 400:
		v.update(m.point,1/60.0)
	check(is_equal_approx(scene.turn(),scene.usual()),"by the glass it is the usual view")
	m.storey = 3
	for i in 400:
		v.update(m.point,1/60.0)
	check(v.lift<.02,"indoors it stays where it is (%.2f)" % v.lift)
	m.storey = 0
	m.point = Vector2(1288.9,3928)
	m.ensure_at(m.point)
	for i in 500:
		v.update(m.point,1/60.0)
	check(v.lift>.97 and v.gaze()<3.0,"at the end of the pier the view rises to the lighthouse (%.2f)" % v.lift)
	scene.queue_free()
	await process_frame
