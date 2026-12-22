extends Node3D

const Character = preload("res://character.gd")
const Encounter = preload("res://encounter.gd")
var motion = preload("res://motion.gd").new()
var fight = Encounter.new(motion)
var hud = preload("res://hud.gd").new()
# The creatures in sight, by their place in the roster, and the models that
# are waiting for the next one, by variant (0.46).
var creatures := {}
var stable := {}
var serving := false         # the host's own scene draws nothing
var land = preload("res://landscape.gd").new()
var camera := Camera3D.new()
var hero := preload("res://traveler.gd").new()
var streak := Node3D.new()
var following := false
var info := Label.new()
var hint := Label.new()
var debug := false
var surveying := false
var age := 0.0
var zoom := 18.0
# Rotate only presentation and steering. Saved positions and facing stay in world space.
const VIEWS := [0,30,45]
var view_index := 1

const Wardrobe = preload("res://wardrobe.gd")
const Painted = preload("res://painted.gd")
const World = preload("res://world.gd")
var book := Wardrobe.new()
var panel := preload("res://satchel.gd").new()
var bundles := []
var tending := false
var save_clock := 0.0
var dirty := false
var save_path := ""
var action := Button.new()
var mend := Button.new()
var stone := Button.new()
var bag_button := Button.new()

const Services = preload("res://services.gd")
const Content = preload("res://content.gd")
const Residents = preload("res://residents.gd")
var neighbors := preload("res://neighbors.gd").new()
# The lagoon (0.40): solo play runs it here; online the server sends it.
const Lagoon = preload("res://lagoon.gd")
var lagoon
var lagoon_view
# Development, solo only (F10): a helper who stands where you leave them.
var helper_level := 0
var helper_at := Vector2.INF
var helper
var helper_state = preload("res://player.gd").new()
var talk := preload("res://conversation.gd").new()
var landmarks                    # F9's list; solo play only (landmarks.gd)

var net
# Workshop tiles near the traveller (clients and solo; never the server).
var stream
# The view from high ground (0.41): camera lift, far land, sky. Not on the server.
var vista
# The hour (0.43): solo play keeps it here; online the server sends it.
var clock := preload("res://clock.gd").new()
var light        # daylight.gd, follows the hour. Not on the server.
var lamps        # lamps.gd, lit windows, fires and lanterns. Not on the server.
var meadow       # meadow.gd, plants underfoot. Not on the server.
var ambient      # ambient.gd, butterflies, falling leaves and fireflies. Not on the server.
var sea          # sea.gd, tide, swell and what floats. Not on the server.
# The residents' day (0.43): solo play runs it; a client only holds the
# places the server sends. The server has its own (world.gd).
var folk
var muse         # muse.gd, open questions in solo play. Online the server asks.
var murmurs      # murmurs.gd, what residents say aloud nearby. Not on the server.
# The region marker the development jump last went to.
var jumped := -1

func _ready():
	var args := OS.get_cmdline_user_args()
	# Exported games open the gate unless asked to serve. boot.gd sends
	# "admin" to the admin tool before this scene is built.
	# Server packages carry the server_package feature and serve by default.
	if OS.has_feature("template") and not ("server" in args or "client" in args):
		args.append("server" if OS.has_feature("server_package") else "client")
	if "server" in args:
		net = preload("res://server/host.gd").new()
		net.name = "Host"
	elif "client" in args:
		net = preload("res://shared.gd").new()
		net.name = "Shared"
	# A scene built by a test keeps the clock's calm afternoon.
	if not net and get_tree().current_scene==self:
		clock.start(args+OS.get_cmdline_args())
	# The world steps 60 times a second, but screens draw at their own rate
	# (70-80 on the creator's Mac), so a step could show for two frames and
	# look like a stutter. Players draw between the last two steps; the camera
	# follows the drawn character every frame. The server draws nothing.
	# Turn this on before building anything: scenery placed earlier keeps a
	# blank previous transform and is never drawn (the Kettlewick arch was).
	if not (net and net.name=="Host"):
		get_tree().physics_interpolation = true
		Engine.physics_jitter_fix = 0.0
	add_child(land)
	land.build(motion)
	add_child(neighbors)
	serving = net!=null and net.name=="Host"
	neighbors.populate(land,not serving)
	motion.index_map()
	lagoon = Lagoon.new(motion.map)
	motion.map.open_sites.erase(Lagoon.SITE)
	if not serving:
		folk = preload("res://folk.gd").new(motion)
		if not net and get_tree().current_scene==self:
			folk.start(clock.hour)
		murmurs = preload("res://murmurs.gd").new()
		add_child(murmurs)
		murmurs.build(self)
		if not net and get_tree().current_scene==self:
			muse = preload("res://muse.gd").new()
			add_child(muse)
			muse.report = func(line): push_warning(line)
			muse.configure("user://"+muse.FILE)
			talk.asking = muse.enabled
			if muse.problem:
				push_warning(muse.problem)
		lagoon_view = preload("res://lagoon_view.gd").new()
		add_child(lagoon_view)
		lagoon_view.build(motion.map,land)
	if not serving:
		stream = preload("res://world/stream.gd").new()
		stream.name = "Workshop"
		stream.coast = self
		add_child(stream)
	if get_tree().current_scene==self:
		fight.populate()
	add_child(hero)
	hero.pose(Vector2.ZERO,0,fight.player)
	hero.add_child(streak)
	streak.position = Vector3(0,1.18,0)
	for i in 12:
		var a := i*.085
		var glint = land.part(streak,BoxMesh.new(),Vector3(-sin(a)*1.07,0,-cos(a)*1.07),Vector3(.13,.012+i*.006,.012+i*.008),"fff2b4")
		glint.rotation.y = a
		glint.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	add_child(hud)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.fight = fight
	add_child(camera)
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.rotation_degrees = Vector3(-motion.PITCH,VIEWS[view_index],0)
	camera.fov = 25.0
	light = preload("res://daylight.gd").kindle(self,camera)
	if not serving:
		vista = preload("res://vista.gd").new()
		vista.name = "Vista"
		add_child(vista)
		vista.build(self)
		lamps = preload("res://lamps.gd").new()
		lamps.name = "Lamps"
		add_child(lamps)
		lamps.build(self)
		sea = preload("res://sea.gd").new()
		sea.name = "Sea"
		add_child(sea)
		sea.build(self)
		meadow = preload("res://meadow.gd").new()
		meadow.name = "Meadow"
		add_child(meadow)
		meadow.build(self)
		ambient = preload("res://ambient.gd").new()
		ambient.name = "Ambient"
		add_child(ambient)
	for label in [hint,info]:
		add_child(label)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_color_override("font_color",Color("fff1ce"))
		label.add_theme_constant_override("outline_size",5)
		label.add_theme_color_override("font_outline_color",Color("20241fd0"))
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.position.y -= 76
	info.position = Vector2(20,132)
	fight.defeated.connect(reward)
	add_child(talk)
	talk.choose.connect(respond)
	talk.asked.connect(wonder)
	talk.hidden.connect(func():
		book.reviewing = ""
		if net and net.online:
			net.send("bye")
	)
	add_child(panel)
	panel.changed.connect(equip)
	panel.ledger_action.connect(manage_lesson)
	panel.dismissed.connect(panel.toggle)
	if not net:
		landmarks = preload("res://landmarks.gd").new()
		add_child(landmarks)
		landmarks.chosen.connect(visit)
	book.bind(fight)
	if not net and get_tree().current_scene == self:
		save_path = Wardrobe.SAVE
		if not book.restore(save_path):
			fight.log_event("Unreadable save. Saving off.")
	hero.rotation.y = -atan2(fight.player.facing.x,fight.player.facing.y)
	# Development: start solo play in another body, for example -- --halfling_f.
	if not net:
		for body in Character.BODIES:
			if "--"+body in OS.get_cmdline_user_args():
				play_as.call_deferred(body)
				break
		# Development: start solo play at a region marker, -- --at=netting.
		for arg in OS.get_cmdline_user_args()+OS.get_cmdline_args():
			if arg.begins_with("--at="):
				jump.call_deferred(arg.trim_prefix("--at="))
	if fight.player.health<=0:
		hero.fallen = 1
	refresh()
	for button in [action,bag_button,mend,stone]:
		add_child(button)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_color_override("font_color",hud.PAPER)
		button.add_theme_color_override("font_disabled_color",Color("b4b9a8"))
		for style in ["normal","hover","pressed","disabled"]:
			var edge := StyleBoxFlat.new()
			edge.bg_color = hud.INK if style in ["normal","disabled"] else Color("40503a")
			edge.border_color = hud.GOLD
			edge.set_border_width_all(1)
			edge.set_corner_radius_all(6)
			button.add_theme_stylebox_override(style,edge)
	mend.position = Vector2(174,125)
	mend.size = Vector2(126,32)
	mend.tooltip_text = "M · Mend until well or toggle off. Both heals together double Health drain."
	mend.pressed.connect(mend_self)
	stone.position = Vector2(306,125)
	stone.tooltip_text = "Keep Spirit above the notch to raise a lightly fallen companion"
	stone.size = Vector2(154,32)
	stone.pressed.connect(toggle_stone)
	mend.hide()
	stone.hide()
	bag_button.text = "I   ·   Satchel"
	bag_button.position = Vector2(20,93)
	bag_button.size = Vector2(142,32)
	bag_button.pressed.connect(open_bag)
	action.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	action.size = Vector2(300,36)
	action.position -= Vector2(150,100)
	action.pressed.connect(interact)
	action.hide()
	sync_view()
	if net:
		add_child(net)
		net.start(args)

func mend_self():
	if not fight.care.equipped(book) or panel.visible or talk.visible or fight.player.health>=fight.player.vitality:
		return
	var enabled: bool = not fight.care.self_active
	tending = false
	if net:
		net.send("mend","","on" if enabled else "off")
	else:
		fight.care.self_care(book,enabled)

func toggle_stone():
	stop()
	if net:
		net.send("stone","","off" if book.stone else "on")
	else:
		book.stone = not book.stone
		refresh()
		persist()

func stop():
	if net and net.online and fight.care.self_active:
		net.send("halt")
	fight.care.release()
	following = false
	motion.velocity = Vector2.ZERO
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if net and net.online:
			net.send("halt")
		stop()
		persist()

func _exit_tree():
	persist()

func _unhandled_input(event):
	if net and not net.online:
		return
	var typing: bool = net!=null and net.lobby.input.visible
	if talk.typing() and event is InputEventKey:
		if event.pressed and event.keycode==KEY_ESCAPE:
			talk.question.release_focus()
		return
	if typing and not event is InputEventMouseButton:
		return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				# Selection is separate from steering, striking and care.
				if net and event.is_command_or_control_pressed():
					net.select_at(event.position)
					return
				if talk.visible and not typing:
					talk.hide()
					return
				if landmarks and landmarks.visible:
					landmarks.hide()
					return
				var id := nearby_resident()
				if not typing and id and fight.player.health>0:
					var target: Vector2 = camera.unproject_position(neighbors.actors[id].position+Vector3.UP)
					if target.distance_to(event.position)<get_viewport().get_visible_rect().size.y*.85/zoom:
						converse(id)
						return
				following = not following and fight.player.health>0
				Input.set_default_cursor_shape(Input.CURSOR_CROSS if following else Input.CURSOR_ARROW)
			MOUSE_BUTTON_WHEEL_UP: zoom -= event.factor
			MOUSE_BUTTON_WHEEL_DOWN: zoom += event.factor
	if event is InputEventMagnifyGesture:
		zoom /= event.factor
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				talk.hide()
				stop()
				if panel.visible:
					panel.toggle()
				if landmarks:
					landmarks.hide()
			KEY_I: open_bag()
			KEY_L: open_bag(true)
			KEY_M: mend_self()
			KEY_E: interact()
			KEY_V:
				stop()
				view_index = (view_index+1)%VIEWS.size()
				camera.rotation_degrees = Vector3(-motion.PITCH,VIEWS[view_index],0)
				sync_view()
			KEY_F3: debug = not debug
			KEY_F4: survey(not surveying)
			KEY_H:
				if not net and hero.hood_cloth:
					var up: bool = not hero.hood_up
					for figure in [hero,panel.actor]:
						figure.raise_hood(up)
					fight.log_event("Hood raised" if up else "Hood lowered")
				elif not net and hero.concept_preview() and not book.worn.Mantle:
					var raised: bool = not hero.trial_hood
					hero.preview_hood(raised)
					panel.actor.preview_hood(raised)
			KEY_C:
				if not net and hero.paired_preview():
					hero.cycle_cloak_cut()
					panel.actor.cycle_cloak_cut()
					var pair: Array = hero.cloak_pair()
					fight.log_event(["Outfit cloak",pair[0]+" cloak",pair[1]+" cloak","No cloak"][hero.cloak_cut])
			KEY_G:
				if not net and (hero.fern_preview or hero.painted):
					var stow: bool = not hero.blade_stowed
					hero.preview_blade(stow)
					panel.actor.preview_blade(stow)
					fight.log_event("Sword hidden for preview" if stow else "Sword drawn")
			KEY_N:
				# Development, solo only: the painted travellers, then the standard human.
				if not net:
					var cast: Array = Painted.CAST.keys()+[""]
					var id: String = cast[posmod(cast.find(hero.painted)+(-1 if event.shift_pressed else 1),cast.size())]
					for figure in [hero,panel.actor]:
						if id:
							figure.preview_painted(id)
						else:
							figure.set_body("human")
					panel.refresh(book)
					fight.log_event(Painted.CAST[id].title+" • N next • G sword"+(" • H hood" if hero.hood_cloth else "") if id else "Standard human")
			KEY_F7:
				if event.shift_pressed and not net:
					var previews := ["Standard human","Fern • G sword • H hood","Fern human • equipped gear",
							"Tide • G sword • H hood","Tide human • equipped gear",
							"Zo • G sword • H hood","Zo • equipped gear",
							"Thoom • G sword • H hood","Thoom • equipped gear",
							"Male Elf • C cloak • G sword • H hood","Male Elf • equipped gear • C cloak",
							"Female Elf • C cloak • G sword • H hood","Female Elf • equipped gear • C cloak",
							"Male Dwarf • C cloak • G sword • H hood","Male Dwarf • equipped gear • C cloak",
							"Female Dwarf • C cloak • G sword • H hood","Female Dwarf • equipped gear • C cloak",
							"Female Zo • G sword • H hood","Female Zo • equipped gear",
							"Female Thoom • G sword • H hood","Female Thoom • equipped gear"]
					var mode: int = (hero.fern_preview+1)%previews.size()
					hero.preview_fern(mode)
					panel.actor.preview_fern(mode)
					panel.refresh(book)
					fight.log_event(previews[mode])
					return
				# Step to the next body. Solo: this session only, not saved.
				# Online: a request; the server keeps the choice with the
				# traveller and shows it to everyone once it agrees.
				var bodies: Array = Wardrobe.BODIES
				var next: String = bodies[(bodies.find(hero.body)+1)%bodies.size()]
				if net:
					net.send("body","",next)
				else:
					play_as(next)
			KEY_B: fight.log_event(bearing())
			KEY_F10:
				place_helper()
			KEY_K:
				if not net and not event.is_command_or_control_pressed() and fight.player.health>0:
					fight.invincible = not fight.invincible
					fight.log_event("Invincibility on · K to turn off" if fight.invincible else "Invincibility off")
			KEY_T:
				# Development, solo only: an hour on, or with Shift an hour back.
				if not net and not event.is_command_or_control_pressed():
					clock.skip(-1.0 if event.shift_pressed else 1.0)
					fight.log_event("Development · %s" % clock.describe(clock.hour).capitalize())
			KEY_F9:
				# Solo only: the landmark list. With Shift, the next named region.
				if event.shift_pressed:
					jump("")
				elif landmarks:
					open_landmarks()
			KEY_F6:
				if net:
					net.return_to_select()
			KEY_O:
				if net:
					net.roster.toggle()
			KEY_S, KEY_U:
				if net and not event.is_command_or_control_pressed():
					if net.selected:
						net.toggle_share(net.selected,event.keycode==KEY_S)
					else:
						fight.log_event("⌘/Ctrl-click a traveler first, or press O")
			KEY_R:
				if not net:
					reset(event.shift_pressed and event.ctrl_pressed)
			KEY_P:
				if net:
					stop()
					net.send("pull")
			KEY_EQUAL, KEY_PLUS: zoom -= 1
			KEY_MINUS: zoom += 1
			KEY_F11:
				stop()
				var win := get_window()
				win.mode = Window.MODE_FULLSCREEN if win.mode == Window.MODE_WINDOWED else Window.MODE_WINDOWED
	zoom = clampf(zoom,11,22)

# F9's list (landmarks.gd). It stands alone: nothing else stays open under it.
func open_landmarks():
	if not landmarks.visible:
		talk.hide()
		if panel.visible:
			panel.toggle()
		stop()
	landmarks.toggle()

func visit(title: String,at: Vector2):
	if net or fight.player.health<=0:
		return
	arrive(at)
	fight.log_event("Landmark · "+title)

# Solo development jump to a region marker, for testing the world. Shift+F9
# goes to the next named region in turn; `-- --at=id`
# starts at the first marker of region id. Like R, it is not part of the
# game and does nothing online.
func jump(region: String):
	if net or fight.player.health<=0:
		return
	var list: Array = motion.map.region_list()
	if list.is_empty():
		fight.log_event("No tile has a region marker yet.")
		return
	var target := -1
	if region and region!="-":
		for i in list.size():
			if list[i].region==region:
				target = i
				break
		if target<0:
			fight.log_event("No region marker for “%s”." % region)
			return
	else:
		var step := -1 if region=="-" else 1
		var count := list.size()
		target = posmod(jumped+step,count) if jumped>=0 or step>0 else count-1
	jumped = target
	var mark: Dictionary = list[target]
	arrive(mark.at)
	fight.log_event("Development jump · %s · %s (Shift+F9 next)" % [Content.names().regions.get(mark.region,mark.region),mark.name])

func arrive(at: Vector2):
	talk.hide()
	stop()
	motion.ensure_at(at)
	motion.point = motion.resume(at)
	fight.engaged = null
	motion.velocity = Vector2.ZERO
	if stream:
		stream.update(motion.point)
	persist()
	present(Vector2.ZERO,0.0)

func survey(enabled: bool):
	surveying = enabled
	hud.visible = not enabled
	bag_button.visible = not enabled
	if net:
		net.lobby.visible = not enabled
	if enabled:
		talk.hide()
		if panel.visible:
			panel.toggle()

func bearing() -> String:
	var p: Vector2 = motion.point
	# Place names come from data/names.json; on the tiles, region markers.
	var area := ""
	var marked: String = motion.map.region_at(p) if motion.map else ""
	if marked:
		var words: String = Content.names().regions.get(marked,marked)
		area = words.left(1).to_upper()+words.substr(1)
	return area+(" · N up, E right" if view_index==0 else " · N upper right, E lower right")

func screen_heading(offset: Vector2,height: float) -> Vector2:
	var heading: Vector2 = motion.steer(offset,height)
	if view_index!=0:
		heading = heading.rotated(deg_to_rad(VIEWS[view_index]))
	# With the camera lifted the traveller is no longer mid-screen and the
	# ground is seen at a shallower angle: steer by where the cursor points.
	if vista and vista.lift>0:
		var size := get_viewport().get_visible_rect().size
		var lifted: Vector2 = vista.heading(offset+size*.5,hero.position,height)
		var blend := smoothstep(0.0,.08,vista.lift)
		var length := lerpf(heading.length(),lifted.length(),blend)
		if not heading.is_zero_approx() and not lifted.is_zero_approx():
			heading = Vector2.from_angle(lerp_angle(heading.angle(),lifted.angle(),blend))*length
		elif blend>=.5:
			heading = lifted
	return heading

func _physics_process(dt: float):
	var viewport := get_viewport()
	var size := viewport.get_visible_rect().size
	var offset := viewport.get_mouse_position()-size*.5
	var before: Vector2 = motion.point
	var heading := screen_heading(offset,size.y)
	if net:
		net.play(heading,dt)
		return
	fight.roster.hour = clock.hour
	if fight.player.health>0:
		var spirit: float = fight.player.spirit
		var hp: float = fight.player.health
		var balance: float = fight.player.balance
		var facing: Vector2 = fight.player.facing
		fight.step(heading,following,dt)
		if motion.map.gates and motion.point!=before and book.Toll.watch(book):
			persist()
		var damaged: bool = hp>fight.player.health
		if fight.care.self_active or fight.care.practice_patient:
			var patient = fight.care.practice_patient
			fight.care.press(book,heading,following,[patient] if patient else [],dt)
		recover(dt)
		save_clock += dt
		dirty = dirty or spirit!=fight.player.spirit or before!=motion.point or hp!=fight.player.health or balance!=fight.player.balance or facing!=fight.player.facing
		if damaged or balance>fight.player.balance or (save_clock>=.25 and dirty):
			persist()
		if fight.player.health<=0:
			stop()
	else:
		fight.step(Vector2.ZERO,false,dt)
	tide(heading,dt)
	live(dt)
	present(motion.point-before,dt)

# Solo: the residents go about their day, and stop for whoever speaks.
func live(dt: float):
	if not folk or not folk.active:
		return
	folk.step(dt,clock.hour,[motion.point] if fight.player.health>0 and motion.storey==0 else [],{talk.speaker:motion.point} if talk.visible else {})
	for line in folk.said:
		murmurs.say(line[0],line[1])
	folk.said.clear()

# Online: where the server says the residents near us are. One who should be
# in sight here but was not sent has gone somewhere out of sight.
func settle_folk(rows: Array):
	var seen := {}
	motion.bodies.clear()
	for r in rows:
		var person: Dictionary = Residents.PEOPLE.get(r[0],{})
		if person.is_empty():
			continue
		seen[r[0]] = true
		person.place = r[1]
		person.heading = r[2]
		person.walking = r[3]
		person.solid = r[4]
		if r[4]:
			motion.bodies.append(Vector3(r[1].x,r[1].y,folk.SOLID))
	for id in Residents.PEOPLE:
		if not seen.has(id) and Residents.PEOPLE[id].place.distance_to(motion.point)<World.INTEREST-5:
			Residents.PEOPLE[id].place = folk.AWAY
			Residents.PEOPLE[id].walking = false

# Solo: the hero (and the development helper) at the lagoon.
func tide(heading: Vector2,dt: float):
	if not lagoon.present():
		return
	var near := []
	if fight.player.health>0:
		near.append([motion.point,Lagoon.touching(fight.care.equipped(book),following,motion.point,heading,lagoon.spring)])
	if helper_at.is_finite():
		near.append([helper_at,false])
	lagoon.advance(dt,near)
	set_tide(lagoon.state())

# The lagoon's state, from the solo game or the server's snapshot: the way
# opens for prediction as it does on the server, and the place shows it.
func set_tide(state: Array):
	if state.size()!=4:
		return
	if state[2]:
		motion.map.open_sites[Lagoon.SITE] = true
	else:
		motion.map.open_sites.erase(Lagoon.SITE)
	if lagoon_view:
		lagoon_view.show_state(state,get_physics_process_delta_time())

# Development, solo only: F10 leaves a helper standing where you are, or
# moves them there; F10 beside them sends them away. They press whatever
# they stand on and count as company. Never online.
func place_helper():
	if net:
		return
	if helper_at.is_finite() and helper_level==motion.storey and motion.point.distance_to(helper_at)<1.6:
		helper_at = Vector2.INF
		if helper:
			helper.queue_free()
			helper = null
		fight.log_event("The helper wanders off.")
		return
	helper_level = motion.storey
	helper_at = motion.point
	if not helper:
		helper = preload("res://traveler.gd").new()
		add_child(helper)
		helper.dress("guard","")
	helper.position = Vector3(helper_at.x,motion.height_at(helper_at),-helper_at.y)
	fight.log_event("A helper waits here. F10 beside them sends them away.")

# Models only for the creatures in sight: the region holds thousands. Beyond
# the farthest corner at full zoom they go on living without being posed.
const SIGHT := 46.0
func show_creatures(dt: float):
	if serving:
		return
	var seen := {}
	for animal in fight.roster.list if net else fight.rouse([motion.point]):
		if animal.hidden or motion.point.distance_squared_to(animal.point)>SIGHT*SIGHT or (motion.storey!=0 and motion.map.building_at(animal.point)!=null):
			continue
		if animal.health<=0 and animal.dead_time>=1.0:
			continue
		var model = creatures.get(animal.place)
		# A new one of its kind may have come back in its place.
		if model and model.get_meta("form")!=animal.definition.id:
			put_away(animal.place)
			model = null
		if not model:
			var idle: Array = stable.get_or_add(animal.definition.id,[])
			model = idle.pop_back() if idle else null
			if not model:
				model = preload("res://beast.gd").new()
				model.set_meta("form",animal.definition.id)
				add_child(model)
			creatures[animal.place] = model
		seen[animal.place] = true
		model.show_state(animal,land,dt)
	for place in creatures.keys():
		if not seen.has(place):
			put_away(place)

func put_away(place: int):
	var model = creatures[place]
	model.visible = false
	model.reset_stride()
	creatures.erase(place)
	stable[model.get_meta("form")].append(model)

# The bar at a guarded gate lifts for whoever may pass, and for anyone it is
# already letting through (toll.gd). Only a picture of the rule.
func work_bars(dt: float):
	for bar in get_tree().get_nodes_in_group("toll_bars"):
		var at := Vector2(bar.global_position.x,-bar.global_position.z)
		if at.distance_to(motion.point)>70:
			continue
		var wanted := false
		for gate in motion.map.gates:
			if gate.at.distance_to(at)<4:
				var ahead: float = (motion.point-gate.at).dot(gate.along)
				wanted = at.distance_to(motion.point)<8 and (ahead>-.2 or motion.passes.has(Wardrobe.Toll.key(gate.gate)))
		if net and not wanted:
			wanted = net.others.values().any(func(o): return Vector2(o.position.x,-o.position.z).distance_to(at)<1.8)
		bar.lift(wanted,dt)

func present(travel: Vector2, dt: float):
	if not net:
		var patient = fight.care.practice_patient
		neighbors.sella_glow = patient.player.mending if patient else 0.0
	neighbors.animate(motion.point,dt)
	for b in bundles:
		b.marker.visible = motion.storey==0
	if helper:
		helper.visible = helper_level==motion.storey
		helper.pose(Vector2.ZERO,dt,helper_state,false)
	update_actions(dt)
	show_creatures(dt)
	if motion.map.gates:
		work_bars(dt)
	hud.queue_redraw()
	var speed := travel.length()/dt if dt>0 else 0.0
	age += dt
	hero.pose(travel,dt,fight.player)
	hero.show_arc(streak,fight.player)
	sync_view()
	if surveying:
		for control in [hint,info,action,mend,stone]:
			control.hide()
		return
	info.visible = debug
	if debug:
		info.text = "%d FPS    %.1f m/s    East %.1f    North %.1f    Height %.1f    Zoom %.1f    View %d°" % [Engine.get_frames_per_second(),speed,motion.point.x,motion.point.y,hero.position.y,zoom,VIEWS[view_index]]
		info.text += "    Floor %d" % motion.storey
		if vista:
			info.text += "    Above the land around %.1f m" % vista.prominence
	hint.visible = (age < 12 or (book.profession=="Traveller" and age<25)) and not following and not panel.visible and not talk.visible and fight.player.health>0
	hint.text = "Click to steer or coast    ·    Press toward a foe to swing    ·    Watch your Balance"
	if hud.healer:
		hint.text = "Press toward a hurt companion   ·   The Spirit notch marks a light rescue" if book.stone else "Equip your moonstone to offer care"
	if action.visible or (net and (net.lobby.input.visible or net.lobby.expanded or net.lobby.linger>0)):
		hint.hide()
	if book.profession=="Traveller":
		hint.text = book.quest_hint() if book.quest_hint() else (Content.hint("choose_path") if book.learned() else Content.hint("first_steps"))

func sync_view():
	var point: Vector2 = motion.point
	if net and net.get("prediction"):
		point += net.prediction.offset
	var ground: float = motion.height_at(point)
	var spot := Vector3(point.x,ground,-point.y)
	if sea and motion.storey==0:
		# Up with the water where a known way crosses it (sea.gd).
		spot.y += sea.footing(point,ground)
		sea.wade(hero,point,ground)
	var jumped := hero.position.distance_squared_to(spot)>2.25
	hero.position = spot
	if jumped:
		# Arriving, respawning or travelling: appear there rather than slide.
		hero.reset_physics_interpolation()
	place_camera(hero.position)

func place_camera(focus: Vector3):
	var back := zoom * .5 / tan(deg_to_rad(camera.fov * .5))
	if vista and vista.lift>0:
		# On high ground the camera sits lower behind the traveller and
		# looks further up, toward the horizon (vista.gd).
		camera.rotation_degrees = Vector3(-vista.gaze(),VIEWS[view_index],0)
		var boom := Basis.from_euler(Vector3(deg_to_rad(-vista.boom()),deg_to_rad(VIEWS[view_index]),0))
		camera.position = focus + Vector3.UP*.85 + boom.z * back * vista.pull()
	else:
		camera.rotation_degrees = Vector3(-motion.PITCH,VIEWS[view_index],0)
		camera.position = focus + Vector3.UP*.85 + camera.basis.z * back

func _process(dt: float):
	if light and not (net and net.name=="Host"):
		if not net:
			clock.advance()
		light.advance(clock.hour,dt)
		lamps.advance(clock.hour,hero.position,dt)
		meadow.advance(motion.point,hero.get_global_transform_interpolated().origin)
		ambient.advance(motion.point,clock.hour,dt)
		sea.advance(clock.hour,dt)
	if vista:
		var at: Vector2 = motion.point
		if net and net.get("prediction"):
			at += net.prediction.offset
		vista.update(at,dt)
	place_camera(hero.get_global_transform_interpolated().origin)

func play_as(body: String):
	hero.set_body(body)
	panel.actor.set_body(body)
	panel.refresh(book)
	if body=="human_new":
		fight.log_event("Human New • fixed outfit. F7 switches models.")
		return
	fight.log_event("Playing as the %s. F7 switches%s." % [Content.names().peoples[body],"" if net else " (development)"])

func refresh():
	if net and book.body!=hero.body:
		play_as(book.body)
	hero.show_stone(book.stone)
	hero.outfit_from(book)
	panel.refresh(book)

func persist():
	save_clock = 0
	dirty = false
	if not book.save():
		dirty = true
		fight.log_event("Could not save your journey.")

func equip():
	refresh()
	fight.log_event("Changed your attire.")
	persist()

func manage_lesson(skill: String,verb: String):
	if fight.player.health<=0:
		return
	if net:
		net.send("ledger",skill,verb)
	elif book.manage(skill,verb):
		refresh()
		persist()

func open_bag(training:=false):
	survey(false)
	if landmarks:
		landmarks.hide()
	talk.hide()
	stop()
	if panel.visible and panel.ledger!=training:
		panel.toggle()
	panel.toggle(training)

func reset(wipe: bool):
	talk.hide()
	stop()
	if panel.visible:
		panel.toggle()
	for b in bundles:
		b.marker.queue_free()
	bundles.clear()
	motion.storey = 0
	motion.point = motion.START
	fight = Encounter.new(motion)
	if get_tree().current_scene==self:
		fight.populate()
	fight.defeated.connect(reward)
	hud.fight = fight
	tending = false
	age = 0
	for place in creatures.keys():
		put_away(place)
	if wipe:
		var path := book.file if book.file else save_path
		book = Wardrobe.new()
		book.bind(fight)
		book.file = path
		refresh()
		persist()
		if path and not dirty:
			# Replace even a pre-reset recovery copy.
			persist()
		fight.log_event("Fresh traveler.")
	else:
		book.bind(fight)
		fight.player.health = fight.player.vitality
		fight.player.balance = fight.player.capacity
		persist()
	present(Vector2.ZERO,0.0)

func reward(kind: Dictionary, point: Vector2):
	var first := book.practice==0
	if book.learn(kind)>0 and not book.exhausted:
		fight.log_event("Visit Sella to choose a path." if first else "You learn from the hunt.")
	panel.queue_redraw()
	var items := book.spoils(kind)
	persist()
	if items.is_empty():
		return
	mark_bundle(point,items)

func mark_bundle(point,items):
	var marker := Node3D.new()
	add_child(marker)
	marker.position = land.at(point.x,point.y)
	land.part(marker,SphereMesh.new(),Vector3.UP*.16,Vector3(.43,.32,.43),"ae6035")
	land.part(marker,BoxMesh.new(),Vector3.UP*.29,Vector3(.21,.095,.21),"e3af58")
	var glint = land.part(marker,BoxMesh.new(),Vector3.UP*.6,Vector3(.12,.12,.12),"ffe890")
	glint.rotation.z = PI*.25
	glint.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bundles.append({"marker":marker,"point":point,"items":items,"life":90.0})

func nearby_resident() -> String:
	return Residents.nearest(motion.point) if motion.storey==0 else ""

# Still near enough to whoever is speaking, though they may shift about.
func in_talk(id: String) -> bool:
	return motion.storey==0 and Residents.within(motion.point,id)

func nearby(b) -> bool:
	return motion.storey==0 and motion.point.distance_to(b.point)<4.75

func collect():
	var haul := {}
	for b in bundles.duplicate():
		if nearby(b):
			for id in b.items:
				book.add(id)
				haul[id] = haul.get(id,0)+1
			b.marker.queue_free()
			bundles.erase(b)
	for id in haul:
		fight.log_event("+ %d  %s"%[haul[id],Wardrobe.ITEMS[id].title])
	refresh()
	persist()

func safe() -> bool:
	return motion.storey==0 and motion.point.distance_to(motion.map.near_font(motion.point))<=World.REST and not threatened()

func interact():
	if net:
		if not net.online or net.lobby.input.visible:
			return
		stop()
		if fight.player.health<=0:
			net.send("return")
		elif bundles.any(nearby):
			net.send("gather")
		elif talk.visible:
			talk.hide()
		elif nearby_resident():
			converse(nearby_resident())
		else:
			net.send("rest")
		return
	if fight.player.health<=0:
		stop()
		Services.depart(book)
		persist()
		fight.engaged = null
		present(Vector2.ZERO,0)
	elif bundles.any(nearby):
		stop()
		collect()
	elif talk.visible:
		talk.hide()
	elif nearby_resident():
		converse(nearby_resident())
	elif safe() and fight.player.health<fight.player.vitality:
		stop()
		tending = true

func recover(dt: float):
	tending = Services.recover(fight,tending,following,safe(),dt)

func update_actions(dt: float):
	hud.healer = book.profession=="Healer"
	bag_button.position.y = 125 if hud.healer else 93
	info.position.y = 208 if hud.healer else 132
	stone.visible = hud.healer and fight.player.health>0 and not panel.visible and not talk.visible
	mend.visible = stone.visible and book.stone
	mend.text = "M · Stop" if fight.care.self_active else "M · Mend self"
	mend.disabled = fight.player.health>=fight.player.vitality
	stone.text = "Stow stone" if book.stone else "Equip moonstone"
	for b in bundles.duplicate():
		b.life -= dt
		b.marker.get_child(2).position.y = .59+.082*sin(age*4)
		if b.life<=0:
			b.marker.queue_free()
			bundles.erase(b)
	var id := nearby_resident()
	if talk.visible and (not in_talk(talk.speaker) or fight.player.health<=0 or threatened()):
		talk.hide()
	var prompt := ""
	if fight.player.health<=0:
		prompt = "E    Return to the font"
	elif bundles.any(nearby):
		prompt = "E    Gather spoils nearby"
	elif id and not tending and not threatened():
		prompt = "E    Speak to "+Residents.PEOPLE[id].title.split("  ·")[0]
	elif safe() and fight.player.health<fight.player.vitality:
		prompt = "Resting at the font…" if tending else "E    Rest at the font"
	action.visible = prompt!="" and not talk.visible
	action.text = prompt

func threatened() -> bool:
	return motion.storey==0 and fight.roster.list.any(func(s): return s.health>0 and s.alert and s.definition.bites and motion.point.distance_to(s.point)<(8 if net else 40))

func converse(id: String):
	survey(false)
	if not id or nearby_resident()!=id or threatened() or fight.player.health<=0:
		return
	stop()
	if panel.visible:
		panel.toggle()
	talk.begin(id,book,context())
	if net:
		net.send("meet",id)
	persist()

# Solo play: who stands near, for residents who care (services.gd allowed).
func context() -> Dictionary:
	# The solo helper (F10) counts as company.
	var near := 1 if helper_at.is_finite() and helper_level==motion.storey and motion.point.distance_to(helper_at)<=World.COMPANY else 0
	return {"company":near,"hour":clock.hour,"health":fight.player.health/fight.player.vitality}

func respond(key: String):
	var id := talk.speaker
	if not talk.visible or key=="leave" or not in_talk(id) or threatened() or fight.player.health<=0:
		talk.hide()
		return
	if net:
		net.send("answer",id,key)
		return
	var result := Services.answer(book,id,key,safe(),context())
	apply_answer(result)
	refresh()
	persist()
	talk.queue_redraw()

# A question in the traveller's own words (muse.gd), where it is offered.
func wonder(question: String):
	var id := talk.speaker
	question = preload("res://muse.gd").tidy(question)
	if not question or not in_talk(id) or fight.player.health<=0:
		return
	if net:
		net.send("ask",id,question)
	elif muse:
		muse.ask("",id,question,clock.hour,[],func(line):
			if talk.visible and talk.speaker==id:
				apply_answer({"message":line if line else Services.Voices.shrug(book,Services.chance)}))

func apply_answer(result):
	if result.has("review"):
		talk.review = result.review
	if result.has("message"):
		talk.message = result.message
	if result.has("offers"):
		talk.offers = result.offers
	if result.has("selected"):
		panel.selected = result.selected
	if result.has("tending"):
		tending = true
	if result.has("close"):
		talk.hide()
	talk.queue_redraw()
