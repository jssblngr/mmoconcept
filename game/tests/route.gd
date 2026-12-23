extends SceneTree

const Places = preload("res://tests/places.gd")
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
	var bodies: Array = scene.Wardrobe.BODIES
	check(scene.hero.body==bodies[0] and scene.hero.painted==bodies[0],"a painted figure from the start")
	for body in bodies.slice(1)+[bodies[0]]:
		scene._unhandled_input(switch)
		check(scene.hero.body==body and scene.panel.actor.body==body,"F7 mirror "+body)
		check(scene.panel.actor.skeleton.get_node("Outfit").mesh==scene.hero.skeleton.get_node("Outfit").mesh,"preview in mirror "+body)
		check(scene.hero.attire==clothes,"F7 keeps clothes")
		scene.hero.pose(Vector2.ZERO,0,scene.fight.player)
		var rig: Skeleton3D = scene.hero.skeleton
		var foot := rig.find_bone("BootR")
		check(absf(rig.get_bone_global_pose(foot).origin.y-rig.get_bone_global_rest(foot).origin.y)<.006,"F7 planted "+body+" %.4f"%(rig.get_bone_global_pose(foot).origin.y-rig.get_bone_global_rest(foot).origin.y))
	switch.keycode = KEY_J
	for id in bodies.slice(1)+[bodies[0],bodies[-1]]:
		switch.shift_pressed = id==bodies[-1] and scene.hero.painted==bodies[0]
		scene._unhandled_input(switch)
		check(scene.hero.painted==id and scene.panel.actor.painted==id,"J mirror "+id)
		if scene.hero.hood_cloth:
			var lift := InputEventKey.new()
			lift.keycode = KEY_H
			lift.pressed = true
			for up in [true,false]:
				scene._unhandled_input(lift)
				for figure in [scene.hero,scene.panel.actor]:
					check(figure.hood_up==up and figure.hood_cloth.piece.visible==up,"H hood %s %s"%[id,up])
		if id in ["dwarf_f","fen_m"]:
			# Shift+G swaps to equipped gear, [ ] and \\ try skin, hair and face, all
			# in the mirror too. A body only tried on leaves the traveller's own look.
			for figure in [scene.hero,scene.panel.actor]:
				check(not figure.geared and figure.skin_shade=="","painted look first "+id)
			press(scene,KEY_G,true)
			press(scene,KEY_BRACKETLEFT)
			press(scene,KEY_BRACKETRIGHT)
			press(scene,KEY_BACKSLASH)
			for figure in [scene.hero,scene.panel.actor]:
				check(figure.geared and figure.skin_shade!="","gear and skin "+id)
				check(figure.face_shape!="" and figure.skeleton.get_node("Outfit").mesh!=figure.skeleton.get_node("Outfit").get_meta("painted_face"),"face "+id)
				check((figure.hair_shade!="")==(not scene.Looks.choices(id,"Hair").is_empty()),"hair "+id)
			check(scene.book.look.is_empty(),"only tried on "+id)
			press(scene,KEY_G,true)
			check(not scene.hero.geared and not scene.panel.actor.geared,"Shift+G returns to the painted outfit "+id)
		check(scene.hero.attire==clothes and scene.hero.body==id,"J keeps clothes "+id)
	switch.shift_pressed = false
	scene._unhandled_input(switch)
	check(scene.hero.painted==bodies[0],"J comes round to the first")
	# Their own body: what is chosen is theirs, and comes back with them.
	press(scene,KEY_BRACKETLEFT)
	press(scene,KEY_BACKSLASH)
	press(scene,KEY_G,true)
	var own: Dictionary = scene.book.look.duplicate()
	check(own.size()==2 and scene.book.geared and scene.hero.skin_shade==own.Skin and scene.panel.actor.face_shape==own.Face,"their own look")
	press(scene,KEY_J)
	check(scene.hero.skin_shade=="" and scene.hero.face_shape=="","another body starts as painted")
	press(scene,KEY_J,true)
	check(scene.hero.skin_shade==own.Skin and scene.hero.face_shape==own.Face and scene.panel.actor.skin_shade==own.Skin,"and theirs is as they left it")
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
	# Stand in front of the inn and beside the temple's bell tower (the old
	# map used its arch and a pine on the southern road).
	for spot in [Vector2(281,618),Vector2(281,702)]:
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
	# The Highsward rises above the town; Tollboard Bridge's planks are level
	# with both banks (the old map tested its grove hill and road bridge).
	# (Since 0.41 the whole land has relief: the town stands a little above
	# the quay and the Highsward some 20 m above the town.)
	# North Bluff rises above Pebblewick; West Pier planks are level.
	check(scene.land.ground(1460,5260)>scene.land.ground(1440,3936)+6.0 and scene.land.ground(1440,3936)<6.0,"grove elevation")
	var deck: float = scene.land.ground(1308,3928)
	check(absf(deck-scene.land.ground(1300,3928))<.25 and absf(deck-scene.land.ground(1316,3928))<.25,"level crossing")
	check(m.steer(Vector2(3,0),720).is_zero_approx(),"dead zone")
	check(m.steer(Vector2(80,0),720).length()<1,"walk")
	check(m.steer(Vector2(0,-200),720)==Vector2.UP*-1,"north")
	# West out along Pebblewick's West Pier and back at full and slow speed.
	for speed in [1.0,.4]:
		walk(Vector2(1322,3928),Vector2.LEFT*speed,int(240/speed))
		check(m.point.x<1300,"arch and bridge north")
		var back := 0
		m.velocity = Vector2.ZERO
		while m.point.x<1322 and back<int(320/speed):
			m.step(Vector2.RIGHT*speed,true,1.0/60)
			back += 1
		check(m.point.x>=1322 and absf(m.point.y-3928)<.35,"bridge south")
	# The coastal creek's bank stops a walk; the pier's edge is a rail.
	var bank := 2005.0
	while not m.map.blocked(Vector2(bank,3720)) and bank<2060.0: bank += .25
	walk(Vector2(bank-10,3720),Vector2.RIGHT,140)
	check(m.point.x<bank,"bank")
	walk(Vector2(1308,3928),Vector2.DOWN,90)
	check(m.point.y<3931.5 and m.point.y>3924.5,"rail")
	# Glancing off the eastern mountains slides along them.
	walk(Vector2(5841,1800),Vector2(.98,.2),110)
	check(m.point.x<5852 and m.point.y>1801,"slide")
	# Out to the end of Pebblewick's West Pier overlooking the sea.
	walk(Vector2(1332,3928),Vector2.LEFT,400)
	check(m.point.x<1296 and not m.map.blocked(m.point),"overlook")
	var coast := 0.0
	for active in [false,true]:
		walk(Places.OPEN,Vector2.DOWN,60)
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
	old.at_den("FarmEdge").health = 0
	old.at_den("SouthEdgeBeasts").alert = true
	old.log_event("You fall.")
	for i in 61:
		scene.present(Vector2.ZERO,1.0/60)
	var rig = scene.hero.skeleton
	var head = rig.find_bone("Head")
	check(rig.get_bone_global_pose(head).origin.y < .4,"head lowered after fall")
	check(not scene.creatures.has(old.at_den("FarmEdge").place) and scene.hero.fallen == 1.0,"fallen pose and dead spider")
	scene.streak.visible = true
	scene.following = true
	m.velocity = Vector2.RIGHT
	var reset_key := InputEventKey.new()
	reset_key.keycode = KEY_R
	reset_key.pressed = true
	scene._unhandled_input(reset_key)
	check(scene.fight.player.health==100 and scene.hud.fight==scene.fight and m.point==m.START,"reset after falling")
	check(scene.fight.player.balance==100 and scene.fight.events.is_empty(),"resources and messages reset")
	check(old.player.balance==3 and old.at_den("FarmEdge").health==0,"reset leaves old actors independent")
	check(not scene.following and m.velocity.is_zero_approx(),"reset stops steering and motion")
	check(not scene.streak.visible and scene.hero.rotation.is_zero_approx(),"standing without swing")
	check(rig.get_bone_global_pose(head).origin.y > 1.4,"head restored after reset")
	check(scene.hero.position.is_equal_approx(scene.land.at(m.START.x,m.START.y)),"traveler back at spawn")
	for i in 2:
		var spider = scene.fight.at_den(["FarmEdge","SouthEdgeBeasts"][i])
		# Den homes vary within the den's spread (the old town's two were fixed).
		check(spider.health==5 and not spider.alert and spider.point==spider.home and spider.home.distance_to(spider.habitat)<=spider.definition.spread+.0001,"fresh spider")
		# Models are posed only within 42 m: stand beside the den to look.
		m.point = m.resume(spider.home+Vector2(-3.6,0))
		scene.present(Vector2.ZERO,1.0/60)
		var model = scene.creatures.get(spider.place)
		check(model.visible and model.position.is_equal_approx(scene.land.at(spider.home.x,spider.home.y)),"model at home")
	check_invincibility(scene)
	check_hill_view(scene)
	print("Route checks, failures = ",failures)
	quit(failures)

func check_invincibility(scene):
	var key := InputEventKey.new()
	key.keycode = KEY_K
	key.pressed = true
	var fight = scene.fight
	var beast = fight.at_den("FarmEdge")
	check(not fight.invincible,"ordinary damage by default")
	scene.net = {"online":true,"lobby":{"input":{"visible":false}}}
	scene._unhandled_input(key)
	scene.net = null
	check(not fight.invincible,"shared play ignores K")
	scene._unhandled_input(key)
	key.echo = true
	scene._unhandled_input(key)
	key.echo = false
	check(fight.invincible,"K toggles once per press")
	fight.player.health = 1
	fight.player.dodge = -1
	fight.bite(beast,Vector2.RIGHT)
	check(fight.player.health==1 and beast.lunge>0 and beast.cooldown>0,"protected bite still animates and cools down")
	scene._unhandled_input(key)
	fight.bite(beast,Vector2.RIGHT)
	check(not fight.invincible and fight.player.health==0,"second press restores lethal damage")
	fight.player.health = fight.player.vitality
	scene._unhandled_input(key)
	scene.reset(false)
	check(not scene.fight.invincible,"solo reset clears protection")

func check_hill_view(scene):
	var hill := Vector2(1039.5,4213.4)
	var beach := Vector2(990,4270)
	var mask: Image = scene.vista._coverage
	var key := preload("res://world/map.gd").key_at(beach)
	var row := mask.get_height()-1-key.y
	scene.stream.update(hill)
	check(hill.distance_to(beach)>66 and scene.stream.shown.has(key),"beach beyond the old cut-off is loaded")
	check(mask.get_pixel(key.x,row).r==1,"detailed beach hides distant terrain")
	check(scene.vista._edges.mesh!=null,"streamed perimeter meets distant ground")
	scene.stream.update(Vector2(1440,3936))
	check(not scene.stream.shown.has(key) and mask.get_pixel(key.x,row).r==0,"evicted beach returns to distant terrain")

func press(scene, code: int, shifted := false):
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	key.shift_pressed = shifted
	scene._unhandled_input(key)
