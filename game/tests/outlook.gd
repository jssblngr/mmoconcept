extends SceneTree

# 0.43: what the world shows. The view that opens at a cliff's edge and only
# there, the sky inside the camera's reach, the hour's light, and the meadow
# underfoot. Pictures still need eyes; this keeps the parts that broke
# silently before (the sky was never drawn until 0.43).
const Ground = preload("res://world/ground.gd")
const Vista = preload("res://vista.gd")
const Daylight = preload("res://daylight.gd")
const CLIFF := Vector2(932,5164)
var failures := 0

func check(ok: bool,what: String):
	if not ok:
		failures += 1
		push_error("FAIL "+what)

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.set_process(false)
	scene.set_physics_process(false)
	view(scene)
	sky(scene)
	hours(scene)
	meadow(scene)
	low(scene)
	scene.queue_free()
	await process_frame
	print("Outlook failures ",failures)
	quit(1 if failures else 0)

func stand(scene,p: Vector2,seconds: float):
	scene.motion.point = p
	scene.motion.ensure_at(p)
	for i in int(seconds*60):
		scene.vista.update(p,1/60.0)

func view(scene):
	var v = scene.vista
	scene.motion.velocity = Vector2.ZERO
	for p in [Vector2(1441,3932.5),Vector2(1488,3926),Vector2(1494,4334),Vector2(1322,3928)]:
		stand(scene,p,6)
		check(v.lift<.02,"the camera stays put in town and on the flat (%s: %.2f)" % [p,v.lift])
	v.rested = 0.0
	stand(scene,CLIFF,Vista.PAUSE*.8)
	check(v.lift<.05+smoothstep(Vista.RISE_FROM,Vista.RISE_FULL,v.prominence),"not before a pause")
	stand(scene,CLIFF,6)
	check(v.lift>.95,"resting at the cliff opens the view (%.2f, the sea %.1f m below)" % [v.lift,v.fall])
	check(v.gaze()<scene.camera.fov*.5-3.0,"with sky above the horizon")
	scene.motion.velocity = Vector2(3,0)
	stand(scene,CLIFF,4)
	check(v.lift<.25,"setting off closes it (%.2f)" % v.lift)
	scene.motion.velocity = Vector2.ZERO
	stand(scene,CLIFF,6)
	scene.fight.engaged = scene.fight.actors[0]
	stand(scene,CLIFF,4)
	check(v.lift<.25,"and so does a fight (%.2f)" % v.lift)
	scene.fight.engaged = null

func sky(scene):
	var dome: MeshInstance3D = scene.camera.get_node("Sky")
	check(dome.mesh.radius<scene.camera.far,"the sky is nearer than where the camera stops drawing")
	check(dome.mesh.radius*cos(PI/dome.mesh.radial_segments)>scene.camera.environment.fog_depth_end,"and beyond the haze")

func hours(scene):
	var seen: Vector3 = -scene.camera.basis.z
	seen.y = 0
	for h in [18.8,19.4,20.2]:
		var sun: Vector3 = Daylight.toward(Daylight.track(Daylight.SUN,h),h)
		check(rad_to_deg(seen.angle_to(Vector3(sun.x,0,sun.z)))<20.0,"the sun goes down inside the view at %.1f" % h)
		check(sun.y>-.02 and (h<19.3 or sun.y<sin(deg_to_rad(6.0))),"near the horizon at %.1f (%.3f)" % [h,sun.y])
	for i in 96:
		var now: Dictionary = Daylight.sample(i*.25)
		# Under a full moon, that is. Darker moons need a torch (night.gd).
		check(now.energy+now.fill_energy>=.75,"never too dark to play at %.2f (%.2f)" % [i*.25,now.energy+now.fill_energy])

func meadow(scene):
	var field = scene.meadow
	var green := Vector2(1441,3932.5)
	scene.motion.point = green
	scene.motion.ensure_at(green)
	scene.stream.update(green,false)
	field.gather()
	field.advance(green,Vector3.ZERO)
	check(field.cells.is_empty(),"a server or a test grows nothing")
	field.idle = false
	var worst := 0
	var steps := 0
	while steps<4000 and (steps==0 or field.waiting.size() or field.job.size()):
		var start := Time.get_ticks_usec()
		field.advance(green,Vector3.ZERO)
		if steps>0:
			worst = maxi(worst,Time.get_ticks_usec()-start)
		steps += 1
	check(field.waiting.is_empty() and field.job.is_empty(),"the meadow finishes (%d steps)" % steps)
	var total := 0
	var astray := 0
	var map = scene.motion.map
	for cell in field.cells:
		var node = field.cells[cell]
		if not node:
			continue
		total += node.multimesh.instance_count
		for i in range(0,node.multimesh.instance_count,7):
			var at: Vector3 = node.multimesh.get_instance_transform(i).origin
			var p := Vector2(at.x,-at.z)
			if map.kind_at(p) in [Ground.EARTH,Ground.COBBLES,Ground.WATER,Ground.DECK] or field.indoors(at):
				astray += 1
	check(total>3000,"plants around the green (%d)" % total)
	check(astray==0,"none on roads, water or floors (%d)" % astray)
	print("Meadow: %d plants, %d cells, %d frames to lay, worst %.1f ms" % [total,field.cells.size(),steps,worst/1000.0])
	# The same ground grows the same plants again.
	var cell := Vector2i((green/field.CELL).floor())
	var before: int = field.cells[cell].multimesh.instance_count
	var first: Transform3D = field.cells[cell].multimesh.get_instance_transform(0)
	field.advance(green+Vector2(400,0),Vector3.ZERO)
	check(not field.cells.has(cell),"left behind, it is let go")
	field._here = Vector2i.ZERO
	field.advance(green,Vector3.ZERO)
	steps = 0
	while not field.cells.has(cell) and steps<500:
		field.advance(green,Vector3.ZERO)
		steps += 1
	check(field.cells.has(cell) and field.cells[cell] and field.cells[cell].multimesh.instance_count==before and field.cells[cell].multimesh.get_instance_transform(0)==first,"and grows back the same")

# Nothing worth seeing may hide in the grass.
func low(scene):
	var field = scene.meadow
	var den: Vector2 = scene.motion.map.dens[0].at
	var c = scene.fight.actors[0]
	scene.fight.waken([c.point])
	field._look_again = 0
	field.lie_low(c.point)
	var spots: PackedVector4Array = field.look.get_shader_parameter("low")
	check(spots.size()==field.LOW and Vector2(spots[0].x,-spots[0].y).distance_to(c.point)<.01,"plants lie down round the nearest creature")
	field.begin(Vector2i((den/field.CELL).floor()))
	check(field.job.worn.size()>0,"and dens are trodden down")
	field.job = {}
