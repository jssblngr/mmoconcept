# 0.68: renders of a Healer who has run out of Spirit and gives their own Health.
# Needs a display (Xvfb works). Not a pass/fail suite.
# XDG_DATA_HOME=$(mktemp -d) xvfb-run -a -s "-screen 0 1280x720x24" godot --path game \
#   --rendering-driver opengl3 --audio-driver Dummy -s tests/giving_views.gd -- out=/tmp/giving size=1280x720 give:noon:.5 give:night:.2
# give:hour:left[:zoom[:body[:rest|beat[:who]]]]  left is the part of their Health they still have; rest shows
#                                      the moment between two beats. hour: noon, dusk, night. who is a
#                                      number, and stands for somebody else
# mend:hour[:left[:zoom[:body]]]       the same two, while there is still Spirit
# none:, torch: and lit: the same two again, nobody mending, with a torch in place of the ember, and
#                                      with the Moon's light on whoever would mend
# at=east,north elsewhere than by the font   moon=0 to 30, 14 is full   bare: no onlookers and no words
# lit: the Moon's light on both of them besides, in every shot
extends SceneTree

const Guise = preload("res://guise.gd")
const HOURS := {"noon":12.0,"dusk":19.6,"night":0.0}

func person(scene,body: String,at: Vector2,facing: Vector2,seed_: int):
	var who = preload("res://traveler.gd").new()
	scene.add_child(who)
	who.set_body(body)
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_
	who.set_guise(Guise.chance(body,dice))
	who.position = scene.land.at(at.x,at.y)
	var state := preload("res://player.gd").new()
	state.facing = facing
	return [who,state]

func _initialize():
	run.call_deferred()

func run():
	root.mode = Window.MODE_WINDOWED
	var out := "user://"
	var place := Vector2(1433.5,3926.5)
	var moon := 14.0
	var bare := false
	var lit := false
	var shots := []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		elif arg.begins_with("size="):
			root.size = Vector2i(int(arg.trim_prefix("size=").get_slice("x",0)),int(arg.get_slice("x",1)))
		elif arg.begins_with("at="):
			place = Vector2(float(arg.trim_prefix("at=").get_slice(",",0)),float(arg.get_slice(",",1)))
		elif arg.begins_with("moon="):
			moon = float(arg.trim_prefix("moon="))
		elif arg=="bare":
			bare = true
		elif arg=="lit":
			lit = true
		else:
			shots.append(arg)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	RenderingServer.render_loop_enabled = false
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.set_physics_process(false)
	scene.hint.modulate.a = 0.0
	if bare:
		scene.survey(true)
	var clock = scene.clock
	clock.running = false
	var at := place
	var there := at+Vector2(-.62,-.54)
	var p = scene.fight.player
	for shot in shots:
		RenderingServer.render_loop_enabled = false
		var part: PackedStringArray = shot.split(":")
		var ask := func(i: int,usual: String) -> String: return part[i] if part.size()>i and part[i] else usual
		var hour: float = HOURS.get(ask.call(1,"noon"),12.0)
		var own: bool = part[0]=="give"
		var body: String = ask.call(4,"human_f")
		scene.book.profession = "Healer"
		scene.book.stone = part[0]!="torch"
		scene.book.worn.Left = "torch" if part[0]=="torch" else ""
		scene.book.dark = false
		scene.play_as(body)
		scene.book.body = body
		var dice := RandomNumberGenerator.new()
		dice.seed = int(ask.call(6,"5"))
		scene.book.guise = Guise.chance(body,dice)
		p.vitality = 118.0
		p.health = p.vitality*float(ask.call(2,"1"))
		p.spirit = 0.0 if own else 46.0
		p.mending = .24 if part[0] in ["give","mend"] else 0.0
		p.giving = .24 if own else 0.0
		clock.hour = hour
		clock.moon = moon
		clock.day = floorf(clock.day)+hour/24.0
		scene.weather.held = "clear"
		if not scene.weather.running:
			scene.weather.start(clock,["weather=clear"])
		scene.weather.follow(clock)
		scene.motion.ensure_at(at)
		scene.motion.point = at
		scene.motion.storey = 0
		scene.motion.velocity = Vector2.ZERO
		scene.stream.update(at,false)
		scene.skies._begun = false
		scene.zoom = float(ask.call(3,"18"))
		scene.refresh()
		scene.sync_view()
		scene.skies.advance(1.0)
		scene.vista.lift = 0.0
		scene.vista.swung = 0.0
		for i in 120:
			scene.vista.update(at,.05)
		var stream = scene.stream
		for key in stream.map.tile_keys:
			if not stream.shown.has(key) and stream.reach(at,key)<stream.LOAD and not scene.Ground.deep(key):
				var path: String = stream.Map.scene_path(key)
				stream.place(key,ResourceLoader.load_threaded_get(path) if stream.asked.erase(key) else load(path))
		stream.coverage_changed.emit()
		scene.farland.advance(at,scene.vista.sees_far(at),.05)
		scene.farland.finish()
		scene.light.advance(hour,1.0)
		scene.lamps.advance(hour,scene.hero.position,3.0)
		scene.hold_out(true)
		if part[0]=="torch":
			scene.hero.show_torch("Left")
			scene.lamps.advance(hour,scene.hero.position,3.0)
		scene.hero.moonlit([1.0,preload("res://moonlight.gd").GIFT.reach] if lit or part[0]=="lit" else [])
		scene.hero.set_guise(scene.book.guise)
		scene.hero.hold("Moonstone",scene.hero.stone_wanted,true)
		p.facing = Vector2(-.75,-.66)
		for i in 60:
			scene.hero.pose(Vector2.ZERO,.05,p)
		var hurt: Array = person(scene,"dwarf_m",there,(at-there).normalized(),3)
		hurt[1].health = 40.0
		hurt[1].mending = p.mending
		if lit:
			hurt[0].moonlit([1.0,preload("res://moonlight.gd").GIFT.reach])
		# Two onlookers, one of them mended in the ordinary way.
		var by: Array = person(scene,"halfling_f",at+Vector2(2.4,-.9),Vector2(-1,.2),8)
		var far: Array = person(scene,"elf_m",at+Vector2(-3.2,2.2),Vector2(.7,-1),2)
		by[0].visible = not bare
		far[0].visible = not bare
		for one in [hurt,by,far]:
			for i in 30:
				one[0].pose(Vector2.ZERO,.05,one[1],true)
			one[0].reset_physics_interpolation()
		for i in 12:      # until the eye is used to the dark
			scene.lamps.advance(hour,scene.hero.position,3.0)
		scene.neighbors.animate(at,.1)
		if ask.call(5,"")!="rest":
			p.beats += 1
			scene.hero.pose(Vector2.ZERO,.012,p)
			scene.hud.throb()
		else:
			scene.hero._since = .55
			scene.hero.show_giving(p,.001)
		scene.fight.events.clear()
		if own:
			scene.fight.log_event(scene.fight.care.GIVING.spent)
			scene.fight.log_event(scene.fight.care.GIVING.yours)
		else:
			scene.fight.log_event("Sharing Health and Spirit.")
		scene.hud.fight = scene.fight
		scene.hud.healer = true
		scene.hud.queue_redraw()
		scene.hero.reset_physics_interpolation()
		await create_timer(.4).timeout
		if own and ask.call(5,"")!="rest":
			scene.hud.beat_at = Time.get_ticks_msec()-20
		scene.hud.queue_redraw()
		RenderingServer.render_loop_enabled = true
		for i in 2:
			if own and ask.call(5,"")!="rest":
				scene.hud.beat_at = Time.get_ticks_msec()-20
			scene.hud.queue_redraw()
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(shot.replace(":","_").replace(".","")+".png"))
		print("Rendered ",shot)
		for one in [hurt,by,far]:
			one[0].free()
	quit(0)
