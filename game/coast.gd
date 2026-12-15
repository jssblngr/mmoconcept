extends Node3D

const Encounter = preload("res://encounter.gd")
var motion = preload("res://motion.gd").new()
var fight = Encounter.new(motion)
var hud = preload("res://hud.gd").new()
var creatures := []
var land = preload("res://landscape.gd").new()
var camera := Camera3D.new()
var hero := preload("res://traveler.gd").new()
var streak := Node3D.new()
var following := false
var info := Label.new()
var hint := Label.new()
var debug := false
var age := 0.0
var zoom := 18.0

func _ready():
	add_child(land)
	land.build(motion)
	add_child(hero)
	hero.pose(Vector2.ZERO,0,fight.player)
	hero.add_child(streak)
	streak.position = Vector3(0,1.18,0)
	for i in 12:
		var a := i*.085
		var glint = land.part(streak,BoxMesh.new(),Vector3(-sin(a)*1.07,0,-cos(a)*1.07),Vector3(.13,.012+i*.006,.012+i*.008),"fff2b4")
		glint.rotation.y = a
		glint.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for spider in fight.actors:
		var model = preload("res://beast.gd").new()
		add_child(model)
		model.build(spider.definition == Encounter.RAT)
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
		creatures[i].show_state(fight.actors[i],land,dt)
	hud.queue_redraw()
	var speed := travel.length()/dt if dt>0 else 0.0
	age += dt
	hero.pose(travel,dt,fight.player)
	var elapsed: float = Encounter.Player.INTERVAL-fight.player.cooldown
	streak.visible = elapsed>=.08 and elapsed<.25 and fight.player.health>0
	if streak.visible:
		var tip := hero.arc_anchor()
		streak.position.y = tip.y
		streak.rotation.y = atan2(-tip.x,-tip.z)-.935
	sync_view()
	info.visible = debug
	if debug:
		info.text = "%d FPS    %.1f m/s    East %.1f    North %.1f    Zoom %.1f" % [Engine.get_frames_per_second(),speed,motion.point.x,motion.point.y,zoom]
	hint.visible = age < 10 and not following
	hint.text = "Click to steer or coast     ·     Approach a spider beyond the arch to fight     ·     R resets"

func sync_view():
	hero.position = land.at(motion.point.x,motion.point.y)
	camera.position = hero.position + Vector3.UP*.85 + camera.basis.z * (zoom * .5 / tan(deg_to_rad(camera.fov * .5)))
