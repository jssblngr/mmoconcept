# Standalone art review. Uses the same clothes, skeletons and pose driver as play.
extends Control

const Traveler = preload("res://traveler.gd")
const Character = preload("res://character.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Painted = preload("res://painted.gd")
const Looks = preload("res://looks.gd")
const Player = preload("res://player.gd")
const Map = preload("res://world/map.gd")
const Motion = preload("res://motion.gd")
const LABELS := {"Fern":"Human M","Tide":"Human F","Stars":"Elf M","Rust":"Elf F",
	"Bracken":"Dwarf M","Aster":"Dwarf F","Zo":"Zo M","Thoom":"Thoom M",
	"Cairn":"Zo F","Ripple":"Thoom F"}
const NAMES := {"Zo":"Flint","Thoom":"Reed"}
var studies := []
const ORIGINAL := {"elf":"Elf F","dwarf_m":"Dwarf M","dwarf_f":"Dwarf F",
	"halfling_m":"Halfling M","halfling_f":"Halfling F","elf_m":"Elf M"}
const ACTIONS := ["Idle","Walk","Run","Swing","Hit","Fall"]
const DT := 1.0/60.0
const GOLD := Color("efc584")
const PALE := Color("e1ebe8")
const DIM := Color("a5bcb9")
var actor: Traveler
var state := Player.new()
var viewport := SubViewport.new()
var stage := SubViewportContainer.new()
var camera := Camera3D.new()
var model := OptionButton.new()
var slots := {}
var hood := CheckBox.new()
var cuffs := CheckBox.new()
var shades := {"Skin": OptionButton.new(), "Hair": OptionButton.new(), "Face": OptionButton.new()}
var sword := CheckBox.new()
var stone := CheckBox.new()
var town := CheckBox.new()
var scenery: Node3D
var town_env: Environment
var studio_env: Environment
var studio_lights := Node3D.new()
var spin := CheckBox.new()
var clip := OptionButton.new()
var rate := OptionButton.new()
var play := Button.new()
var slider := HSlider.new()
var counter := Label.new()
var note := Label.new()
var status := Label.new()
var frame := 0
var length := 120
var clock := 0.0
var playing := true
var yaw := 0.0
var pitch := .11
var span := 2.23
var focus := Vector3.ZERO
var pan := Vector3.ZERO
var tracking := ""
var drag := 0
var current_view := "Full"
var study := 0
var fixed := false

func _ready():
	for i in range(1,Traveler.STYLES.size(),2):
		var key: String = Traveler.STYLES[i]
		studies.append(LABELS[key]+"  /  "+NAMES.get(key,key) if LABELS.has(key) else key)
	setup_stage()
	layout_controls()
	model.select(model.get_item_index(studies.find("Dwarf M  /  Bracken")))
	choose_model(model.selected)
	set_playing(true)

func setup_stage():
	stage.stretch = true
	stage.size_flags_horizontal = SIZE_EXPAND_FILL
	stage.size_flags_vertical = SIZE_EXPAND_FILL
	stage.mouse_default_cursor_shape = CURSOR_DRAG
	stage.gui_input.connect(stage_input)
	stage.add_child(viewport)
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.add_child(camera)
	camera.far = 300
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("27393c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d9e5ef")
	env.ambient_light_energy = .62
	studio_env = env
	camera.environment = env
	viewport.add_child(studio_lights)
	for spec in [[Vector3(-38,144,0),.88,"ffe5c3"],[Vector3(-13,-135,0),.5,"cde1ff"],[Vector3(-29,40,0),.8,"ffd59d"]]:
		var lamp := DirectionalLight3D.new()
		studio_lights.add_child(lamp)
		lamp.rotation_degrees = spec[0]
		lamp.light_energy = spec[1]
		lamp.light_color = Color(spec[2])

func toggle_town(on: bool):
	if on and not scenery:
		# Keep the rig near the origin for precise hand and face inspection.
		# Leave space for a swing and a clear view beside the Font.
		var point := Motion.START + Vector2(-3,-3)
		var key := Map.key_at(point)
		var scene := load(Map.scene_path(key)) as PackedScene
		if not scene:
			town.set_pressed_no_signal(false)
			note.text = "Town scenery unavailable."
			return
		var corner := Map.origin(key)
		scenery = scene.instantiate()
		scenery.position = Vector3(corner.x-point.x,-Map.shared().height(point),point.y-corner.y)
		viewport.add_child(scenery)
		preload("res://daylight.gd").build(scenery,camera)
		town_env = camera.environment
	if scenery:
		scenery.visible = on
		scenery.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	studio_lights.visible = not on
	camera.environment = town_env if on else studio_env

func style(color: Color, radius := 5) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = 11
	box.content_margin_right = 11
	box.content_margin_top = 7
	box.content_margin_bottom = 7
	return box

func box(parent: Control, vertical := false, gap := 7) -> BoxContainer:
	var group: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	group.add_theme_constant_override("separation",gap)
	parent.add_child(group)
	return group

func label(parent: Control, value: String, font_size := 15, color := DIM, node := Label.new()) -> Label:
	node.text = value
	node.add_theme_font_size_override("font_size",font_size)
	node.add_theme_color_override("font_color",color)
	parent.add_child(node)
	return node

func button(row: Control, title: String, action: Callable, node := Button.new()) -> Button:
	row.add_child(node)
	node.text = title
	node.pressed.connect(action)
	node.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	return node

func options(row: Control, node: OptionButton, values: Array, action: Callable):
	row.add_child(node)
	for value in values:
		node.add_item(value)
	node.item_selected.connect(action)
	node.mouse_default_cursor_shape = CURSOR_POINTING_HAND

func toggle(row: Control, node: CheckBox, title: String, enabled := false):
	node.text = title
	node.button_pressed = enabled
	row.add_child(node)
	node.toggled.connect(func(on):
		if playing and node in [sword,stone] and (actor.articulated_grip() or actor.painted):
			if node==sword:
				actor.preview_blade(not on)
			else:
				actor.show_stone(on)
		else:
			dress()
	)

func layout_controls():
	theme = Theme.new()
	theme.default_font_size = 15
	for kind in ["Button","OptionButton"]:
		for key in ["normal","hover","pressed","disabled"]:
			theme.set_stylebox(key,kind,style(Color({"normal":"25393e","hover":"365459","pressed":"486365","disabled":"1e3034"}[key])))
			theme.set_color("font_color",kind,PALE)
	var bg := ColorRect.new()
	bg.color = Color("122226")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var root := box(self,false,0)
	root.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	for edge in ["left","right","bottom","top"]:
		margin.add_theme_constant_override("margin_"+edge,18)
	root.add_child(margin)
	var left := box(margin,true,6)
	left.custom_minimum_size.x = 291
	label(left,"T H E   C L E A R I N G",12,GOLD)
	label(left,"Character studio",26,PALE)
	options(left,model,[],choose_model)
	# Keep the original item IDs when interleaving the two model catalogs.
	var titles := {}
	for id in studies.size():
		titles[id] = studies[id]
	for body in ORIGINAL:
		titles[studies.size()+ORIGINAL.keys().find(body)] = ORIGINAL[body]+"  /  Original"
	# Painted travellers take IDs after both catalogs, first within their race.
	var painted := {}
	for id in Painted.CAST:
		painted[studies.size()+ORIGINAL.size()+painted.size()] = Painted.CAST[id].title+"  /  Painted"
	painted.merge(titles)
	titles = painted
	var races := {}
	for id in titles:
		var race: String = titles[id].get_slice(" ",0)
		if not races.has(race):
			races[race] = []
		races[race].append(id)
	for race in races:
		for id in races[race]:
			model.add_item(titles[id],id)
	var arrows := box(left)
	for direction in [-1,1]:
		button(arrows,"Previous" if direction<0 else "Next",step_model.bind(direction)).size_flags_horizontal = SIZE_EXPAND_FILL
	left.add_child(HSeparator.new())
	label(left,"WARDROBE",13,GOLD)
	for slot in ["Mantle","Head","Shirt","Pants","Boots"]:
		var line := box(left)
		label(line,slot).custom_minimum_size.x = 64
		var field := OptionButton.new()
		slots[slot] = field
		field.size_flags_horizontal = SIZE_EXPAND_FILL
		options(line,field,[],func(_i): dress())
	var tones := box(left)
	label(tones,"Looks").custom_minimum_size.x = 64
	for part in shades:
		shades[part].size_flags_horizontal = SIZE_EXPAND_FILL
		shades[part].clip_text = true
		shades[part].tooltip_text = part
		options(tones,shades[part],[],func(_i): recolor())
	var head := box(left)
	toggle(head,hood,"Hood")
	toggle(head,cuffs,"Cuffs",true)
	button(head,"Reset outfit",reset_outfit).size_flags_horizontal = SIZE_EXPAND_FILL
	var items := box(left)
	toggle(items,sword,"Sword",true)
	toggle(items,stone,"Moonstone",true)
	left.add_child(HSeparator.new())
	label(left,"POSE STUDIES",13,GOLD)
	var poses := box(left)
	button(poses,"Stride",pose_at.bind(2,.22))
	button(poses,"Strike",pose_at.bind(3,.29))
	button(poses,"Fallen",pose_at.bind(5,.98))
	label(left,"",14,DIM,note).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var filler := Control.new()
	filler.size_flags_vertical = SIZE_EXPAND_FILL
	left.add_child(filler)
	var share := box(left)
	button(share,"Copy notes",copy_notes).size_flags_horizontal = SIZE_EXPAND_FILL
	var shot := button(share,"Save PNG",save_image)
	shot.tooltip_text = "Save a screenshot and copy its path"
	shot.size_flags_horizontal = SIZE_EXPAND_FILL
	label(left,"Local preview   /   No save changes",13,DIM)
	var inset := MarginContainer.new()
	inset.size_flags_horizontal = SIZE_EXPAND_FILL
	for edge in ["right","top","bottom"]:
		inset.add_theme_constant_override("margin_"+edge,12)
	root.add_child(inset)
	var right := box(inset,true,7)
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	var top := box(right)
	for title in ["Full","Face","Shoulders","Sword hand","Stone hand","Back","Game 18","Game 11"]:
		button(top,title,view.bind(title)).size_flags_horizontal = SIZE_EXPAND_FILL
	right.add_child(stage)
	var tools := box(right)
	label(tools,"Drag to orbit    ·    Right drag to pan    ·    Scroll to zoom",14,DIM).size_flags_horizontal = SIZE_EXPAND_FILL
	town.text = "Town"
	town.tooltip_text = "Show Pebblewick with in-game daylight and shadows"
	tools.add_child(town)
	town.toggled.connect(toggle_town)
	spin.text = "Turntable"
	tools.add_child(spin)
	button(tools,"−",zoom.bind(1.25))
	button(tools,"+",zoom.bind(.8))
	button(tools,"Reset view",view.bind("Full"))
	var transport := box(right)
	options(transport,clip,ACTIONS,choose_clip)
	button(transport,"Pause",toggle_play,play).custom_minimum_size.x = 74
	button(transport,"‹",step_frame.bind(-1)).tooltip_text = "Previous frame"
	button(transport,"›",step_frame.bind(1)).tooltip_text = "Next frame"
	transport.add_child(slider)
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	slider.step = 1
	slider.value_changed.connect(func(value): seek(int(value)))
	label(transport,"",14,PALE,counter).custom_minimum_size.x = 86
	options(transport,rate,["¼×","½×","1×","2×"],func(_i): clock=0.0)
	rate.select(2)
	label(right,"",13,DIM,status)

func step_model(direction: int):
	model.select(posmod(model.selected+direction,model.item_count))
	choose_model(model.selected)

func choice(slot: String) -> String:
	var field: OptionButton = slots[slot]
	return field.get_item_metadata(field.selected) if field.selected>=0 else ""

func add_choice(field: OptionButton, title: String, id: String, selected: String):
	field.add_item(title)
	field.set_item_metadata(field.item_count-1,id)
	if id==selected:
		field.select(field.item_count-1)

func choose_model(index: int):
	var changing := is_instance_valid(actor)
	var progress := float(frame)/maxi(1,length-1)
	var previous_span := span
	var previous_pan := pan
	var previous_pitch := pitch
	var previous_yaw := yaw
	var rotating := spin.button_pressed
	if changing:
		actor.free()
	actor = Traveler.new()
	viewport.add_child(actor)
	var model_id := model.get_item_id(index)
	study = model_id*2+1 if model_id<studies.size() else 0
	var figure := model_id-studies.size()-ORIGINAL.size()
	if figure>=0:
		actor.set_body(Painted.CAST.keys()[figure])
	elif study:
		actor.preview_fern(study)
	else:
		actor.set_body(ORIGINAL.keys()[model_id-studies.size()],true)
	# The hooded traveller has no other clothes.
	fixed = not Painted.LIGHT.has(actor.painted) if actor.painted else Character.FINE.has(actor.body)
	for part in shades:
		var field: OptionButton = shades[part]
		var kept := field.get_item_text(field.selected) if field.item_count else ""
		var names := []
		if actor.painted:
			names = Looks.choices(actor.painted,part)
		field.clear()
		for shade in [part]+names:
			field.add_item(shade)
			if shade==kept:
				field.select(field.item_count-1)
		field.disabled = names.is_empty()
	recolor()
	# Nothing chosen yet: a painted traveller opens in the outfit they were painted in.
	var plain := slots.keys().all(func(slot): return slots[slot].item_count==0 or choice(slot) in ["","concept"])
	for slot in slots:
		var field: OptionButton = slots[slot]
		var selected := choice(slot) if field.item_count and not (plain and actor.painted) else "concept"
		field.clear()
		if actor.painted:
			# The outfit in the painting, until any slot asks for gear.
			add_choice(field,"As painted","concept",selected)
		if slot=="Mantle" and study:
			add_choice(field,NAMES.get(Traveler.STYLES[study],Traveler.STYLES[study])+"  /  Concept","concept",selected)
			var other := actor.alternate_cloak()
			if other:
				add_choice(field,other+"  /  Alternate","other",selected)
		add_choice(field,"None" if slot in ["Head","Mantle"] else "Base layer","",selected)
		for id in Wardrobe.ITEMS:
			var item: Dictionary = Wardrobe.ITEMS[id]
			if item.slot==slot:
				add_choice(field,item.title,id,selected)
		field.disabled = fixed
	dress()
	choose_clip(clip.selected)
	view(current_view)
	if changing:
		# Compare bodies at the same angle, physical scale and point in the clip.
		span = previous_span
		yaw = previous_yaw
		pitch = previous_pitch
		pan = previous_pan
		spin.set_pressed_no_signal(rotating)
		if not playing:
			seek(roundi(progress*(length-1)))
		update_camera()

func recolor():
	if actor.painted:
		var names := []
		for part in shades:
			names.append(shades[part].get_item_text(shades[part].selected) if shades[part].selected>0 else "")
		actor.wear_shades(names[0],names[1])
		actor.wear_face(names[2])

func reset_outfit():
	for field in slots.values()+shades.values():
		if field.item_count:
			field.select(0)
	recolor()
	hood.set_pressed_no_signal(false)
	cuffs.set_pressed_no_signal(true)
	sword.set_pressed_no_signal(true)
	stone.set_pressed_no_signal(true)
	dress()

func dress():
	# A wardrobe change or paused inspection must settle a pending draw.
	if actor.drawing_blade or actor.finger_motion.has("R"):
		actor.drawing_blade = false
		actor.set_grip("Sword",sword.button_pressed,true)
	var cut := choice("Mantle")
	var concept := cut in ["concept","other"]
	if study:
		var mode := study if concept else study+1
		if actor.fern_preview!=mode:
			actor.preview_fern(mode)
		actor.select_alternate_cloak(cut=="other")
	if actor.painted:
		var gear := false
		for slot in slots:
			gear = gear or choice(slot)!="concept"
		actor.attire = []
		actor.wear_gear(gear)
	cuffs.visible = actor.zo_preview()
	actor.preview_cuffs = cuffs.button_pressed
	hood.disabled = not actor.hood_cloth if actor.painted else fixed or cut==""
	var raised := hood.button_pressed and not hood.disabled
	slots.Head.disabled = fixed or raised
	actor.blade_stowed = not sword.button_pressed
	actor.attire = []  # The cloak override and sword are outside the clothing cache key.
	actor.dress("" if concept else cut,worn("Head"),worn("Shirt"),worn("Pants"),worn("Boots"),raised,true)
	if actor.painted:
		actor.raise_hood(raised)
		actor.hold("Sword",sword.button_pressed,true)
		actor.stone_wanted = stone.button_pressed
		actor.hold("Moonstone",stone.button_pressed,true)
	elif Character.FINE.has(actor.body):
		actor.skeleton.get_node("Blade").visible = sword.button_pressed
	if not actor.painted:
		actor.show_stone(stone.button_pressed)
	if study:
		actor.set_grip("Moonstone",stone.button_pressed,true)
	note.text = ("The hooded traveler wears only the cloak." if actor.painted else "Fixed outfit on this original model.") if fixed else ("Lower the hood to view headwear." if raised else "As painted, until a slot is changed." if actor.painted and not actor.geared else "Switch models to compare the same gear.")
	if actor.is_inside_tree():
		sample_pose(0.0)
		update_camera()

# A slot left as painted puts nothing on.
func worn(slot: String) -> String:
	return "" if choice(slot)=="concept" else choice(slot)

func set_playing(on: bool):
	playing = on
	if not on and actor and not actor.finger_motion.is_empty():
		dress()
	play.text = "Pause" if on else "Play"

func toggle_play():
	set_playing(not playing)

func choose_clip(index: int):
	clip.select(index)
	var gait: Array = actor.strides()
	var seconds := actor.player.get_animation(ACTIONS[index]).length
	if index in [1,2]:
		seconds = gait[index-1]*actor.preview_scale()/stride_speed()
	elif index==3:
		seconds = state.INTERVAL
	elif index>=4:
		seconds = maxf(seconds,1.0)
	length = maxi(2,roundi(seconds/DT))
	slider.max_value = length-1
	reset_pose()

func stride_speed() -> float:
	return [0.0,1.4,5.0,0.0,0.0,0.0][clip.selected]

func reset_pose():
	frame = 0
	clock = 0
	state = Player.new()
	actor.drape.reset()
	actor.cape_yaw = PI
	actor.pose(Vector2.ZERO,0.0,state,false)
	actor.rotation.y = PI
	actor.speed = stride_speed()
	sample_pose(0.0)
	update_camera()

func sample_pose(dt: float):
	var t := frame*DT
	state.cooldown = maxf(0,state.INTERVAL-t) if clip.selected==3 else 0.0
	state.health = 0 if clip.selected==5 else state.MAX_HEALTH
	state.flash = .2 if clip.selected==4 and frame==0 else 0.0
	# A zero-duration update normally resets the traveller. Preserve the
	# current frame when changing clothes or stepping through a paused shot.
	var interval := maxf(dt,.000001)
	actor.pose(Vector2.DOWN*stride_speed()*interval,interval,state,false)
	slider.set_value_no_signal(frame)
	counter.text = "%03d / %03d" % [frame+1,length]

func seek(target: int):
	set_playing(false)
	reset_pose()
	for i in clampi(target,0,length-1):
		frame += 1
		sample_pose(DT)
	update_camera()

func step_frame(direction: int):
	seek(posmod(frame+direction,length))

func pose_at(index: int, amount: float):
	choose_clip(index)
	seek(roundi(amount*(length-1)))

func _process(delta: float):
	if not actor:
		return
	if spin.button_pressed:
		yaw += delta*.54
	if playing:
		clock += minf(delta,.12)*[.25,.5,1.,2.][rate.selected]
		while clock>=DT:
			clock -= DT
			frame += 1
			if frame>=length:
				if clip.selected>=3:
					reset_pose()
					continue
				frame = 0
			sample_pose(DT)
	if playing or spin.button_pressed:
		update_camera()

func view(preset: String):
	current_view = preset
	spin.set_pressed_no_signal(false)
	var scale_factor: float = actor.preview_scale()*actor.stature()
	var height := 1.78*scale_factor
	pan = Vector3.ZERO
	focus = Vector3.UP*height*.5
	yaw = 0.0
	pitch = .09
	span = 2.23
	tracking = ""
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	match preset:
		"Face","Shoulders":
			tracking = "Head"
			pan.y = (.092 if preset=="Face" else -.09)*scale_factor
			span = (.49 if preset=="Face" else 1.07)*scale_factor
		"Sword hand","Stone hand":
			tracking = "HandR" if preset=="Sword hand" else "HandL"
			pan.y = -.073*scale_factor
			span = .44*scale_factor
			yaw = -.48 if preset=="Sword hand" else .48
		"Back":
			yaw = PI
		"Game 18","Game 11":
			camera.projection = Camera3D.PROJECTION_PERSPECTIVE
			camera.fov = 25.0
			pitch = deg_to_rad(Motion.PITCH)
			span = 18.0 if preset=="Game 18" else 11.0
			focus.y = .85
	update_camera()

func update_camera():
	var target := focus+pan
	if tracking:
		var bone := actor.skeleton.find_bone(tracking)
		target = actor.skeleton.global_transform*actor.skeleton.get_bone_global_pose(bone).origin+pan
	var offset := Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
	camera.size = span
	var distance := span*.5/tan(deg_to_rad(camera.fov*.5)) if camera.projection==Camera3D.PROJECTION_PERSPECTIVE else 6.0
	# Keep perspective depth precision on overlapping clothes at Game 11/18.
	# Move the near plane back toward the eye on extreme close-ups.
	camera.near = clampf(distance*.05,.001,1.0) if camera.projection==Camera3D.PROJECTION_PERSPECTIVE else .001
	camera.position = target+offset*distance
	camera.look_at(target)
	status.text = "%s    ·    %s    ·    %.1f° orbit    ·    %.1f° elevation    ·    %.3f m in view" % [model.text,clip.text,wrapf(rad_to_deg(yaw),-180,180),rad_to_deg(pitch),span]

func zoom(factor: float, point := Vector2.INF):
	var before := span
	span = clampf(span*factor,.002,100.0)
	if point!=Vector2.INF:
		pan += screen_offset(point-stage.size*.5)*(before-span)
	update_camera()

func screen_offset(distance: Vector2) -> Vector3:
	return (camera.basis.x*distance.x-camera.basis.y*distance.y)/maxf(1.,stage.size.y)

func stage_input(event: InputEvent):
	if event is InputEventMouseButton:
		if event.button_index in [1,2,3]:
			drag = event.button_index if event.pressed else 0
			if event.double_click and event.pressed:
				view("Full")
		elif event.pressed and event.button_index in [4,5]:
			zoom(pow(1.16,event.factor*(-1 if event.button_index==4 else 1)),event.position)
	elif event is InputEventMouseMotion and drag:
		if drag==1 and not event.shift_pressed:
			spin.set_pressed_no_signal(false)
			yaw -= event.relative.x*.009
			pitch = clampf(pitch+event.relative.y*.009,-1.55,1.55)
		else:
			pan -= screen_offset(event.relative)*span
		update_camera()
	elif event is InputEventMagnifyGesture:
		zoom(1./event.factor,event.position)
	elif event is InputEventPanGesture:
		pan -= screen_offset(event.delta)*span*10.
		update_camera()

func _input(event: InputEvent):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE: toggle_play()
			KEY_LEFT: step_frame(-1)
			KEY_RIGHT: step_frame(1)
			KEY_HOME: view("Full")
			_: return
		get_viewport().set_input_as_handled()

func save_image():
	# Capture the controls as well as the stage so a screenshot records the outfit.
	await RenderingServer.frame_post_draw
	var stamp := Time.get_datetime_string_from_system().replace(":","-")
	var file := "user://studio-%s-%d.png" % [stamp,Time.get_ticks_msec()]
	var result := get_viewport().get_texture().get_image().save_png(file)
	if result==OK:
		DisplayServer.clipboard_set(ProjectSettings.globalize_path(file))
		note.text = "PNG saved. File path copied."
	else:
		note.text = "Could not write the image."

func copy_notes():
	var lines := PackedStringArray([status.text,current_view+" view","Frame "+counter.text,"Focus "+tracking+"   Pan "+str(pan)])
	for slot in slots:
		lines.append(slot+"  "+("Fixed" if fixed else slots[slot].text))
	for item in [town,hood,sword,stone,cuffs]:
		if not item.visible:
			continue
		lines.append(item.text+"  "+("on" if item.button_pressed and not item.disabled else "off"))
	DisplayServer.clipboard_set("\n".join(lines))
	note.text = "Review notes copied."
