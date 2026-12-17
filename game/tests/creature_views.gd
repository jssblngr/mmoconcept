# Run with a graphical display, after project import. Saves to user://.
# A contact sheet of every creature variant on grass at play zoom (18 and
# 22), then views of three places where creatures live, with draw calls and
# primitives, including the busiest creature area in the region.
#   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 -s tests/creature_views.gd
extends SceneTree

const Encounter = preload("res://encounter.gd")
const Beast = preload("res://beast.gd")
const Places = preload("res://tests/places.gd")
const STEP := Vector2(3.9,3.7)

func _initialize():
	capture.call_deferred()

func save_frame(label: String):
	var path := "user://%s.png" % label
	if root.get_texture().get_image().save_png(path)!=OK:
		push_error("Cannot write "+path)
		quit(1)

func measure(label: String):
	await RenderingServer.frame_post_draw
	var calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var prims := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	print("%s: draw calls %d, primitives %d" % [label,calls,prims])
	save_frame(label)

func settle(scene,frames := 20):
	scene.sync_view()
	for i in frames:
		await RenderingServer.frame_post_draw

func capture():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	await settle(scene,12)
	scene.set_physics_process(false)
	# The sheet: one kind to a row, its variants across, in two blocks of
	# four kinds, on the green the suites borrow, with a traveller between
	# the blocks for scale.
	var centre: Vector2 = Places.OPEN+Vector2(14,10)
	scene.motion.point = centre
	scene.stream.update(scene.motion.point)
	scene.hud.hide()
	scene.hint.hide()
	scene.info.hide()
	for model in scene.creatures:
		if model:
			model.visible = false
	var models := []
	var kinds: Array = Encounter.KINDS.keys()
	for k in kinds.size():
		var forms: Array = Encounter.KINDS[kinds[k]].forms
		for j in forms.size():
			var form: Dictionary = forms[j]
			var column: float = j+(3.6 if k>=4 else 0.0)
			var at: Vector2 = centre+Vector2((column-2.8)*STEP.x,(1.5-k%4)*STEP.y)
			var s := Encounter.Creature.new(form,at)
			s.facing = Vector2(-.6,-.8).normalized()
			s.clock = (k*3+j)*.7
			var model := Beast.new()
			model.build(form)
			scene.add_child(model)
			var label := Label3D.new()
			label.text = form.name
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.font_size = 40
			label.pixel_size = .011
			label.outline_size = 10
			label.no_depth_test = true
			scene.add_child(label)
			var ground: Vector3 = scene.land.at(at.x,at.y)
			label.position = ground+Vector3(0,.05,1.3)
			models.append([model,s])
	var person: Vector2 = centre+Vector2((3.1-2.8)*STEP.x,-1.5*STEP.y)
	for zoom in [18.0,22.0]:
		scene.zoom = zoom
		for k in 30:
			for pair in models:
				pair[0].show_state(pair[1],scene.land,1.0/60)
			scene.sync_view()
			scene.hero.position = scene.land.at(person.x,person.y)
			scene.hero.rotation.y = PI*.8
			await RenderingServer.frame_post_draw
		await measure("creatures-sheet-zoom%d" % zoom)
	for pair in models:
		pair[0].queue_free()
	for node in scene.get_children():
		if node is Label3D:
			node.queue_free()
	scene.hud.show()
	scene.hint.show()
	# Places where creatures live, posed by the solo simulation.
	var busiest := busiest_spot(scene.fight)
	print("Busiest creature area: %s with %d creatures within 40 m" % [busiest[0],busiest[1]])
	var spots := {"forest-hounds":Vector2(1052.0,914.0),"north-coves":Vector2(206.0,104.0),"east-field-striders":Vector2(738.0,930.0),"busiest":busiest[0]}
	for label in spots:
		scene.motion.point = scene.motion.resume(spots[label])
		scene.stream.update(scene.motion.point)
		scene.fight.events.clear()
		for i in 240:
			scene.fight.player.health = scene.fight.player.vitality
			scene.fight.step(Vector2.ZERO,false,1.0/60)
			scene.present(Vector2.ZERO,1.0/60)
		for zoom in [18.0,22.0]:
			scene.zoom = zoom
			for k in 20:
				scene.present(Vector2.ZERO,1.0/60)
				scene.sync_view()
				await RenderingServer.frame_post_draw
			await measure("%s-zoom%d" % [label,zoom])
	print(ProjectSettings.globalize_path("user://"))
	quit()

# The den with the most creatures within 40 m of it (about what play zoom shows).
func busiest_spot(fight) -> Array:
	var best := Vector2.ZERO
	var most := 0
	for s in fight.actors:
		var n := 0
		for o in fight.actors:
			if o.habitat.distance_to(s.habitat)<40:
				n += 1
		if n>most:
			most = n
			best = s.habitat
	return [best,most]
