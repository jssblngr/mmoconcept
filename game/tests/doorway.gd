# 0.54 The doorways of the hive as they are seen: the floor beyond one is
# drawn where the way goes on to, nothing changes place in the step across,
# all of it is put back afterwards, and friends beyond are sent and drawn.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/doorway.gd
# With a display (Xvfb works) it also checks that what is cut at the line is
# made whole again. How it looks is for hive_views.gd.
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const Doorway = preload("res://world/doorway.gd")

var failures := 0
var map
var scene

var beyond := 0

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
	map = Map.shared()
	sent()
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.fight.player.vitality = 1e6
	for s in map.seams:
		await through(s)
	check(beyond>=10,"creatures live within sight of the doorways (%d)" % beyond)
	await put_back()
	await out_again()
	print("Doorway failures ",failures)
	quit(1 if failures else 0)

func seam(name: String) -> Dictionary:
	return map.seams.filter(func(s): return s.name==name)[0]

func stand(at: Vector2):
	scene.motion.storey = 0
	scene.motion.point = at
	scene.motion.velocity = Vector2.ZERO
	scene.motion.ensure_at(at)
	scene.fight.player.health = 1e6
	scene.stream.update(at,false)

# A whole step of the game, and all that is drawn after it.
func beat():
	for i in 2:
		await physics_frame
		await process_frame

# Everything dug and opened, however long that takes.
func settle():
	await beat()
	for i in 200:
		for tile in scene.stream.shown.values():
			var ground = tile.get_node_or_null("Ground")
			if ground and ground.has_method("finish"):
				ground.finish()
		await process_frame
		if scene.doorway.seam!=null and (scene.doorway.opened>=1.0 or not Doorway.joins(scene.doorway.seam)):
			return

# Where a tile is drawn from where the traveller stands.
func lies(key: Vector2i) -> Vector3:
	var tile = scene.stream.shown.get(key)
	return tile.position-scene.hero.position if tile else Vector3.INF

func through(s: Dictionary):
	var on: Vector2 = s["in"]
	stand(s.at-on*2.0)
	await settle()
	var door = scene.doorway
	check(door.seam!=null and door.seam.name==s.name,"%s is seen coming (%s)" % [s.name,door.seam.name if door.seam else "nothing"])
	check(is_equal_approx(scene.light.env.adjustment_brightness,1.0),"%s: and it does not go dark" % s.name)
	if not Doorway.joins(s) or door.seam==null:
		return
	check(door.opened>=1.0,"%s stands open" % s.name)
	# What is six metres in is drawn six metres on, at the height of the way.
	var there: Vector2 = s.at+s.shift+on*6
	var here: Vector2 = s.at+on*6
	check(door.seen(there).distance_to(here)<.01,"%s: a place beyond it is seen further on" % s.name)
	var drawn: Vector3 = scene.land.at(there.x,there.y)
	check(Vector2(drawn.x,-drawn.z).distance_to(here)<.01 and absf(drawn.y-map.height(s.at))<1.5,"%s: and drawn there (%s)" % [s.name,drawn])
	check(door.seen(s.at-on*6)==s.at-on*6,"%s: what is on this side stays" % s.name)
	# Nobody is near enough to wake whoever lives beyond, and still they are
	# seen: in their places, and drawn this side of the jump (0.56).
	for animal in scene.fight.actors:
		if animal.health<=0 or animal.hidden or not door.past(animal.point) or door.seen(animal.point).distance_to(scene.motion.point)>40:
			continue
		beyond += 1
		var model = scene.creatures.get(animal.place)
		check(animal.settled and not animal.unplaced and model!=null and model.visible and Vector2(model.position.x,-model.position.z).distance_to(door.seen(animal.point))<2,"%s: %s is seen beyond it" % [s.name,animal.id])
	# The step across.
	stand(s.at-on*.02)
	await beat()
	var near_key: Vector2i = Map.key_at(s.at-on*2)
	var far_key: Vector2i = Map.key_at(there)
	var before := [lies(near_key),lies(far_key)]
	check(before[0].is_finite() and before[1].is_finite(),"%s: both sides are drawn" % s.name)
	scene.motion.point = s.at+s.shift+on*.02
	await beat()
	var after := [lies(near_key),lies(far_key)]
	check(door.seam!=null and door.seam.name==s.to and door.opened>=1.0,"%s: %s is open behind you at once" % [s.name,s.to])
	for i in 2:
		check(before[i].distance_to(after[i])<.12,"%s: nothing changes place in the step across (%.2f m)" % [s.name,before[i].distance_to(after[i])])

# Away from every doorway all is where it was, and made of what it was.
func put_back():
	var s := seam("WestFall")
	stand(s.at-s["in"]*2)
	await settle()
	# Without a display nothing is dug out to be seen (hollow.gd).
	check(cut()>0 or DisplayServer.get_name()=="headless","by a doorway some of it is cut at the line")
	stand(s.at-s["in"]*34)
	await beat()
	check(scene.doorway.seam==null,"thirty metres off there is no doorway")
	check(cut()==0,"and nothing is cut any more (%d)" % cut())
	for tile in scene.stream.shown.values():
		var corner := Map.origin(tile.key)
		check(tile.position.is_equal_approx(Vector3(corner.x,0,-corner.y)),"tile %s is back in its place" % tile.key)

# Out of the mouth and into the fields: the hill closes and the world is
# there again as soon as the traveller is out from under it.
func out_again():
	var s := seam("MouthAbove")
	var cave
	stand(s.at-s["in"]*2)
	await settle()
	cave = scene.doorway.cave
	check(cave!=null and scene.closed,"in the mouth there is only the cave")
	if cave==null:
		return
	var left := INF
	for i in 34:
		stand(s.at.lerp(Vector2(1757,4940),i/33.0))
		await beat()
		var at: Vector2 = scene.motion.point
		if not cave.holds(Vector3(at.x,0,-at.y)):
			left = minf(left,s.at.distance_to(at))
			check(scene.doorway.seam==null and not scene.closed and not cave.opened,"out at %s the fields are there" % at)
	check(left<34,"and there is a way out (%.0f m)" % left)

func cut() -> int:
	var count := 0
	for tile in scene.stream.shown.values():
		for node in tile.find_children("*","GeometryInstance3D",true,false):
			var mats := [node.material_override]
			if node is MeshInstance3D and node.mesh:
				for i in node.mesh.get_surface_count():
					mats.append(node.get_surface_override_material(i))
			count += int(mats.any(func(m): return m is ShaderMaterial and "#define DOORWAY" in m.shader.code))
	return count

# On a server: whoever stands just beyond a doorway is sent to those just
# before it, and to nobody else.
func sent():
	var server := Motion.new()
	server.index_map()
	var w := World.new(server,"user://doorway-shared")
	w.join("Mara",2)
	w.join("Tam",3)
	var s := seam("WestFall")
	var mara = w.people.Mara
	var tam = w.people.Tam
	tam.fight.motion.point = s.at+s.shift+s["in"]*6
	mara.fight.motion.point = s.at-s["in"]*8
	check(w.snapshot(mara)[1].has("Tam"),"a friend just beyond the doorway is sent")
	check(w.snapshot(tam)[1].has("Mara"),"and the other way about")
	var told: PackedByteArray = w.snapshot(mara)[5]
	var near := 0
	for i in w.habitat.actors.size():
		if w.habitat.actors[i].point.distance_to(mara.fight.motion.point+s.shift)<World.INTEREST:
			near += 1
			check(told[i]==1 and w.habitat.actors[i].settled,"and %s, in its place" % w.habitat.actors[i].id)
	check(near>0,"creatures live beyond that doorway")
	mara.fight.motion.point = s.at-s["in"]*(World.DOORWAY+2)
	check(not w.snapshot(mara)[1].has("Tam"),"but not to someone further off")
	mara.fight.motion.point = s.at-s["in"]*8
	tam.fight.motion.point = s.at+s.shift+s["in"]*(World.INTEREST+2)
	check(not w.snapshot(mara)[1].has("Tam"),"nor someone deep inside")
