extends SceneTree

var failures := 0
var m
func check(ok: bool, description: String):
	if not ok:
		failures += 1
		printerr("FAIL ", description)

func walk(start: Vector2, direction: Vector2, ticks: int):
	m.point = start
	m.velocity = Vector2.ZERO
	for i in ticks:
		m.step(direction,true,1.0/60)

func _initialize():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	m = scene.motion
	var switch := InputEventKey.new()
	switch.keycode = KEY_F7
	switch.pressed = true
	var clothes: Array = scene.hero.attire.duplicate()
	for body in ["human_new","elf","dwarf_m","dwarf_f","halfling_m","halfling_f","elf_m","human"]:
		scene._unhandled_input(switch)
		check(scene.hero.body==body and scene.panel.actor.body==body,"F7 mirror "+body)
		if body=="human_new":
			var preview: MeshInstance3D = scene.hero.skeleton.get_node("Outfit")
			check(preview.mesh.get_surface_count()==2 and preview.mesh.surface_get_material(0) is StandardMaterial3D,"fixed outfit and prop")
			check(scene.panel.actor.skeleton.get_node("Outfit").mesh==preview.mesh,"preview in mirror")
		check(scene.hero.attire==clothes,"F7 keeps clothes")
		scene.hero.pose(Vector2.ZERO,0,scene.fight.player)
		var rig: Skeleton3D = scene.hero.skeleton
		var foot := rig.find_bone("BootR")
		check(absf(rig.get_bone_global_pose(foot).origin.y-rig.get_bone_global_rest(foot).origin.y)<.005,"F7 planted "+body)
	var center: Vector2 = scene.camera.unproject_position(scene.hero.position + Vector3.UP*.85)
	var heading: Vector2 = scene.screen_heading(Vector2(150,-150),720)
	var projected: Vector2 = scene.camera.unproject_position(scene.hero.position + Vector3.UP*.85 + Vector3(heading.x,0,-heading.y))
	check((projected-center).normalized().dot(Vector2(1,-1).normalized())>.999,"diagonal cursor alignment")
	var view_key := InputEventKey.new()
	view_key.keycode = KEY_V
	view_key.pressed = true
	check(scene.VIEWS[scene.view_index]==30,"default diagonal")
	for angle in [45,0,30]:
		scene.following = true
		scene._unhandled_input(view_key)
		check(scene.VIEWS[scene.view_index]==angle and not scene.following,"view selection and stop")
		for offset in [Vector2(0,-150),Vector2(110,80),Vector2(-145,0)]:
			var aim: Vector2 = scene.screen_heading(offset,720)
			var cursor = scene.camera.unproject_position(scene.hero.position+Vector3.UP*.85+Vector3(aim.x,0,-aim.y))
			check((cursor-center).normalized().dot(offset.normalized())>.999,"steering at %d degrees"%angle)
	check(scene.motion.point==scene.motion.START and scene.fight.player.facing==Vector2.DOWN,"view leaves character unchanged")
	# Stand north of the arch and a pine on the southern road.
	for spot in [Vector2(50,34),Vector2(42,23)]:
		m.point = spot
		for distance in [11.0,22.0]:
			scene.zoom = distance
			scene.sync_view()
			var anchor = scene.camera.unproject_position(scene.hero.position + Vector3.UP*.85)
			check(anchor.distance_to(center)<.1,"camera stays centered behind scenery")
			for item in scene.land.get_children():
				check(item.is_visible_in_tree(),"foreground stays visible at %s" % spot)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	scene._unhandled_input(click)
	check(scene.following,"toggle on")
	scene._unhandled_input(click)
	check(not scene.following,"toggle off")
	click.button_index = MOUSE_BUTTON_WHEEL_UP
	click.factor = 35
	scene._unhandled_input(click)
	check(scene.zoom==11,"near zoom limit")
	click.button_index = MOUSE_BUTTON_WHEEL_DOWN
	scene._unhandled_input(click)
	check(scene.zoom==22,"far zoom limit")
	scene.following = true
	m.velocity = Vector2.RIGHT
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not scene.following and m.velocity.is_zero_approx(),"focus safety")
	check(scene.land.ground(50,80)>2.9,"grove elevation")
	check(scene.land.ground(50,55)==0,"level crossing")
	check(m.steer(Vector2(3,0),720).is_zero_approx(),"dead zone")
	check(m.steer(Vector2(80,0),720).length()<1,"walk")
	check(m.steer(Vector2(0,-200),720)==Vector2.UP*-1,"north")
	for speed in [1.0,.4]:
		walk(Vector2(50,19),Vector2.DOWN*speed,int(545/speed))
		check(m.point.y>76,"arch and bridge north")
		walk(m.point,Vector2.UP*speed,int(545/speed))
		check(abs(m.point.y-19)<.1,"bridge south")
	walk(Vector2(40,45),Vector2.DOWN,140)
	check(m.point.y<51,"bank")
	walk(Vector2(50,55),Vector2.RIGHT,90)
	check(m.point.x<51.3,"rail")
	walk(Vector2(50,38),Vector2(.98,.2),110)
	check(m.point.x<57 and m.point.y>39,"slide")
	walk(Vector2(50,77),Vector2(-1,-.2).normalized(),195)
	walk(m.point,Vector2.LEFT,178)
	check(m.point.x<12,"overlook")
	var coast := 0.0
	for active in [false,true]:
		walk(Vector2(50,15),Vector2.DOWN,60)
		var start: float = m.point.y
		for i in 60:
			m.step(Vector2.ZERO,active,1.0/60)
		check(m.velocity.is_zero_approx(),"stop")
		if not active:
			coast = m.point.y-start
		else:
			check(m.point.y-start<coast and coast>1,"braking beats coasting")
	var old = scene.fight
	old.player.health = 0
	old.player.balance = 3
	old.spiders[0].health = 0
	old.spiders[1].alert = true
	old.log_event("You fall.")
	for i in 61:
		scene.present(Vector2.ZERO,1.0/60)
	var rig = scene.hero.skeleton
	var head = rig.find_bone("Head")
	check(rig.get_bone_global_pose(head).origin.y < .4,"head lowered after fall")
	check(not scene.creatures[0].visible and scene.hero.fallen == 1.0,"fallen pose and dead spider")
	scene.streak.visible = true
	scene.following = true
	m.velocity = Vector2.RIGHT
	var reset_key := InputEventKey.new()
	reset_key.keycode = KEY_R
	reset_key.pressed = true
	scene._unhandled_input(reset_key)
	check(scene.fight.player.health==100 and scene.hud.fight==scene.fight and m.point==Vector2(50,22),"reset after falling")
	check(scene.fight.player.balance==100 and scene.fight.events.is_empty(),"resources and messages reset")
	check(old.player.balance==3 and old.spiders[0].health==0,"reset leaves old actors independent")
	check(not scene.following and m.velocity.is_zero_approx(),"reset stops steering and motion")
	check(not scene.streak.visible and scene.hero.rotation.is_zero_approx(),"standing without swing")
	check(rig.get_bone_global_pose(head).origin.y > 1.4,"head restored after reset")
	check(scene.hero.position.is_equal_approx(scene.land.at(50,22)),"traveler back at spawn")
	for i in 2:
		var spider = scene.fight.spiders[i]
		var model = scene.creatures[i]
		check(spider.health==5 and not spider.alert and spider.point==scene.fight.HOMES[i],"fresh spider")
		check(model.visible and model.position.is_equal_approx(scene.land.at(spider.home.x,spider.home.y)),"model at home")
	print("Route checks, failures = ",failures)
	quit(failures)
