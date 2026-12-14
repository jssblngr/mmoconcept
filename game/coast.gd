extends Node3D

const Encounter = preload("res://encounter.gd")
var motion = preload("res://motion.gd").new()
var fight = Encounter.new(motion)
var hud = preload("res://hud.gd").new()
var creatures := []
var land = preload("res://landscape.gd").new()
var camera := Camera3D.new()
var hero := Node3D.new()
var limbs := []
var streak := Node3D.new()
var following := false
var phase := 0.0
var info := Label.new()
var hint := Label.new()
var debug := false
var age := 0.0
var zoom := 18.0

func _ready():
	add_child(land)
	land.build(motion)
	add_child(hero)
	build_traveler()
	limbs[3].add_child(streak)
	streak.position = Vector3(0,-.54,0)
	streak.rotation.y = -.935
	for i in 12:
		var a := i*.085
		var glint = land.part(streak,BoxMesh.new(),Vector3(-sin(a)*1.07,0,-cos(a)*1.07),Vector3(.13,.012+i*.006,.012+i*.008),"fff2b4")
		glint.rotation.y = a
		glint.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for spider in fight.spiders:
		var model = preload("res://bristleback.gd").new()
		add_child(model)
		model.build(land)
		model.show_state(spider,land)
		creatures.append(model)
	add_child(hud)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.fight = fight
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.rotation_degrees.x = -motion.PITCH
	camera.fov = 25.0
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-41,-67,0)
	sun.light_color = Color("ffe4b5")
	sun.light_energy = .79
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 65
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("adc8ee")
	env.ambient_light_energy = .51
	camera.environment = env
	for label in [hint,info]:
		add_child(label)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_color_override("font_color",Color("fff1ce"))
		label.add_theme_constant_override("outline_size",5)
		label.add_theme_color_override("font_outline_color",Color("20241fd0"))
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.position.y -= 54
	info.position = Vector2(20,132)
	sync_view()

func build_traveler():
	land.part(hero,SphereMesh.new(),Vector3(0,1,0),Vector3(.65,.85,.46),"175059")
	land.part(hero,SphereMesh.new(),Vector3(0,1.58,0),Vector3(.41,.46,.43),"c88354")
	land.part(hero,SphereMesh.new(),Vector3(0,1.70,.054),Vector3(.48,.39,.5),"49251c")
	var cape := CylinderMesh.new()
	cape.top_radius = .23
	cape.bottom_radius = .46
	land.part(hero,cape,Vector3(0,1.15,.12),Vector3(1,.59,.86),"ee5919")
	land.part(hero,BoxMesh.new(),Vector3(.24,.81,.27),Vector3(.35,.31,.17),"87461c")
	for side in [-1,1]:
		var leg := Node3D.new()
		hero.add_child(leg)
		leg.position = Vector3(.16*side,.77,0)
		limbs.append(leg)
		land.part(leg,BoxMesh.new(),Vector3(0,-.31,0),Vector3(.215,.62,.25),"28353c")
		land.part(leg,BoxMesh.new(),Vector3(0,-.61,-.05),Vector3(.24,.31,.36),"4a291a")
		var arm := Node3D.new()
		hero.add_child(arm)
		arm.position = Vector3(.36*side,1.26,0)
		limbs.append(arm)
		if side==1:
			land.part(arm,BoxMesh.new(),Vector3(0,-.54,-.5),Vector3(.11,.08,1.15),"dfebf1")
			land.part(arm,BoxMesh.new(),Vector3(0,-.54,-.13),Vector3(.39,.1,.09),"d49635")
		land.part(arm,BoxMesh.new(),Vector3(0,-.25,0),Vector3(.18,.52,.21),"164046")
		land.part(arm,SphereMesh.new(),Vector3(0,-.54,0),Vector3(.2,.24,.22),"bc7845")

func stop():
	following = false
	motion.velocity = Vector2.ZERO
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		stop()

func _unhandled_input(event):
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				following = not following and fight.player.health>0
				Input.set_default_cursor_shape(Input.CURSOR_CROSS if following else Input.CURSOR_ARROW)
			MOUSE_BUTTON_WHEEL_UP: zoom -= event.factor
			MOUSE_BUTTON_WHEEL_DOWN: zoom += event.factor
	if event is InputEventMagnifyGesture:
		zoom /= event.factor
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: stop()
			KEY_F3: debug = not debug
			KEY_R:
				stop()
				motion.point = motion.START
				fight = Encounter.new(motion)
				hud.fight = fight
				hero.rotation = Vector3.ZERO
				for i in creatures.size():
					creatures[i].reset_stride()
				present(Vector2.ZERO,0.0)
			KEY_EQUAL, KEY_PLUS: zoom -= 1
			KEY_MINUS: zoom += 1
			KEY_F11:
				stop()
				var win := get_window()
				win.mode = Window.MODE_FULLSCREEN if win.mode == Window.MODE_WINDOWED else Window.MODE_WINDOWED
	zoom = clampf(zoom,11,22)

func _physics_process(dt: float):
	var viewport := get_viewport()
	var size := viewport.get_visible_rect().size
	var offset := viewport.get_mouse_position()-size*.5
	var before: Vector2 = motion.point
	var heading: Vector2 = motion.steer(offset,size.y)
	if fight.player.health>0:
		fight.step(heading,following,dt)
		if fight.player.health<=0:
			stop()
	present(motion.point-before,dt)

func present(travel: Vector2, dt: float):
	for i in creatures.size():
		creatures[i].show_state(fight.spiders[i],land)
	hud.queue_redraw()
	var speed := travel.length()/dt if dt>0 else 0.0
	age += dt
	phase += speed*dt*2.45
	if fight.player.cooldown>Encounter.Player.INTERVAL-.28:
		travel = fight.player.swing_direction
	if not travel.is_zero_approx():
		hero.rotation.y = lerp_angle(hero.rotation.y,-atan2(travel.x,travel.y),.32)
	var swing := sin(phase)*minf(.78,speed*.18)
	for i in 4:
		limbs[i].rotation.x = swing if i in [0,3] else -swing
	var elapsed: float = Encounter.Player.INTERVAL-fight.player.cooldown
	pose_swing(elapsed)
	hero.rotation.z = PI*.5 if fight.player.health<=0 else fight.player.flash
	sync_view()
	if fight.player.health<=0:
		hero.position.y += .4
	hero.position.y += abs(swing)*.09
	hero.scale.y = 1+.009*sin(age*3)
	info.visible = debug
	if debug:
		info.text = "%d FPS    %.1f m/s    East %.1f    North %.1f    Zoom %.1f" % [Engine.get_frames_per_second(),speed,motion.point.x,motion.point.y,zoom]
	hint.visible = age < 10 and not following
	hint.text = "Click to steer or coast     ·     Approach a spider beyond the arch to fight     ·     R resets"

func sync_view():
	hero.position = land.at(motion.point.x,motion.point.y)
	camera.position = hero.position + Vector3.UP*.85 + camera.basis.z * (zoom * .5 / tan(deg_to_rad(camera.fov * .5)))

# Sweep across the silhouette so even a miss reads at the far zoom limit.
func pose_swing(elapsed: float):
	var arm: Node3D = limbs[3]
	arm.rotation.y = 0
	streak.visible = elapsed>=.08 and elapsed<.25 and fight.player.health>0
	if elapsed>=.42 or fight.player.health<=0:
		return
	var lift := 1.0-smoothstep(.24,.42,elapsed)
	var sweep := smoothstep(.06,.26,elapsed)
	arm.rotation.x = .66*lift
	arm.rotation.y = lerpf(-1.15,1.42,sweep)*lift
