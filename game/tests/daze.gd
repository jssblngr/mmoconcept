# D, the test of eyes that lie (daze/daze.gd): that there is nothing of it before the
# key and nothing after, that it never takes the controls or anybody's Health, and that
# standing still is the wrong answer.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/daze.gd
extends SceneTree

const DT := 1.0/60
const ROAD := Vector2(1570,4180)
class Pointed extends "res://coast.gd":
	var hand := Vector2.INF
	func cursor() -> Vector2:
		return hand if hand.is_finite() else get_viewport().get_visible_rect().size*.5

var failures := 0
var scene

func check(ok,label: String):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func key(code: int,shift:=false,ctrl:=false):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	event.shift_pressed = shift
	event.ctrl_pressed = ctrl
	scene._unhandled_input(event)

func looks(who) -> Array:
	return who.find_children("*","MeshInstance3D",true,false).map(func(p): return [p.name,p.material_override]+range(p.mesh.get_surface_count() if p.mesh else 0).map(func(i): return p.get_surface_override_material(i)))

# The panel's button, and what has to be made ready first: a little in each frame.
func press(shift:=false) -> int:
	scene.dev.use("daze_kind" if shift else "daze")
	var frames := 0
	while not scene.daze and frames<1000:
		scene.dazing._process(DT)
		frames += 1
	return frames

func steer(way: Vector2):
	var size: Vector2 = scene.get_viewport().get_visible_rect().size
	scene.following = way!=Vector2.ZERO
	var turned := way.rotated(-deg_to_rad(scene.turn()))
	scene.hand = size*.5+Vector2(turned.x,-turned.y)*size.y*.3

# Until it is over. each is asked before every step and may steer. Returns the seconds.
func play(most: float,each := Callable()) -> float:
	var time := 0.0
	while scene.daze and time<most:
		if each.is_valid():
			each.call(scene.daze,time)
		scene._physics_process(DT)
		if scene.daze:
			scene.daze._process(DT)
		time += DT
	steer(Vector2.ZERO)
	return time

func fresh():
	scene.arrive(ROAD)
	scene.fight.only([])
	scene.fight.player.health = scene.fight.player.vitality
	scene.fight.player.balance = scene.fight.player.capacity
	scene.dazing.choice = 0

func run():
	scene = Pointed.new()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.set_process(false)
	await process_frame
	scene.clock.running = false
	scene.clock.hour = 23.0
	scene.weather.held = "clear"
	scene.arrive(ROAD)
	scene.fight.only([])
	for i in 5:
		scene._physics_process(DT)
	check(scene.daze==null and not ResourceLoader.has_cached("res://daze/ready.gd") and not ResourceLoader.has_cached("res://daze/screen.gdshader"),"nothing of it is loaded before the key")

	# With somebody else's world it does nothing at all.
	var other := Node.new()
	scene.net = other
	scene.be_dazed(false)
	scene.be_dazed(true)
	scene.net = null
	other.free()
	check(scene.daze==null and not ResourceLoader.has_cached("res://daze/ready.gd"),"never in shared play")
	key(KEY_D)
	check(scene.daze==null and scene.dazing==null,"nor by a key of its own")

	# Standing.
	scene.place_helper()
	scene.motion.point = scene.helper_at+Vector2(2,0)
	var before := looks(scene.helper)
	var p = scene.fight.player
	var health: float = p.health
	press()
	var things: int = scene.get_child_count()-1
	check(scene.daze!=null and scene.daze.ones.size()==3,"D begins it, with a friend and two trees")
	var seen := {"low":p.balance,"held":0.0,"lies":0.0,"jump":0.0,"was":[0.0,0.0,0.0],"near":INF,"spent":[]}
	var stood := play(40.0,func(d,_t):
		var from := Time.get_ticks_usec()
		if d.age>d.TURNED and d.age<d.BACK:
			seen.near = minf(seen.near,d.ones[1].at.distance_to(scene.motion.point))
		seen.low = minf(seen.low,p.balance)
		seen.held = maxf(seen.held,d.held)
		for i in 3:
			seen.lies = maxf(seen.lies,d.ones[i].lie)
			seen.jump = maxf(seen.jump,absf(d.ones[i].lie-seen.was[i]))
			seen.was[i] = d.ones[i].lie
		seen.spent.append(from))
	check(scene.daze==null,"it ends by itself (%.1f s)" % stood)
	await process_frame
	await process_frame
	check(scene.get_child_count()==things,"nothing of it is left")
	check(looks(scene.helper)==before,"the friend is drawn just as before")
	check(p.health==health and scene.helper_state.health==scene.helper_state.vitality,"nobody lost Health")
	check(seen.lies>.99 and seen.jump<.02,"they change places all the way and never at once (%.3f a step)" % seen.jump)
	check(seen.held>.99 and seen.low<40,"threads take whoever stands: Balance down to %.0f" % seen.low)
	check(seen.near<2.2,"the false ones come up to you (%.1f m)" % seen.near)

	# Walking.
	fresh()
	press()
	var went := {"low":100.0,"held":0.0,"far":0.0,"off":0.0}
	var walked := play(40.0,func(d,t):
		var way := Vector2.from_angle(t*.4)
		steer(way)
		if t>1.0:
			went.off = maxf(went.off,absf(scene.motion.velocity.angle_to(way)))
		went.low = minf(went.low,p.balance)
		went.held = maxf(went.held,d.held))
	# The same walk with nothing the matter.
	fresh()
	scene.daze = null
	var plain := 0.0
	for i in 600:
		var way := Vector2.from_angle(i*DT*.4)
		steer(way)
		scene._physics_process(DT)
		if i>60:
			plain = maxf(plain,absf(scene.motion.velocity.angle_to(way)))
	steer(Vector2.ZERO)
	print("standing %.1f s, walking %.1f s" % [stood,walked])
	check(walked<stood-3.0,"walking is over sooner")
	check(went.held==0 and went.low>99,"and nothing takes hold of whoever walks")
	check(went.off<plain+.06,"the feet go where they are told (%.2f off, %.2f without it)" % [went.off,plain])

	# Again, with the friend it brought along.
	check(scene.helper.find_children("*","MeshInstance3D",true,false).all(func(m): return m==scene.helper.shade or m.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON or not m.visible),"whoever was brought along throws a shadow after it")

	# Asked for well before, as by something still far off, it is there at once.
	fresh()
	scene.dazing.prepare()
	for i in 1000:
		if scene.dazing.is_ready():
			break
		scene.dazing._process(DT)
	check(scene.dazing.is_ready() and scene.daze==null,"it can be made ready and not begun")
	check(press()==1,"and then begins at once")
	play(3.0)
	scene.daze.finish()
	await process_frame
	scene.dazing.prepare()
	scene.dazing._process(DT)
	scene.dazing.drop()
	check(scene.dazing.kept.is_empty() and scene.dazing.next==null,"and can be let go of")
	scene.dev.use("daze")
	scene.dev.use("daze")
	for i in 300:
		scene.dazing._process(DT) if scene.dazing.at_it else null
	check(scene.daze==null,"twice, before it has begun, is nothing at all")

	# Hemmed in, and out again past somebody.
	fresh()
	press()
	play(6.5)
	var at: Vector2 = scene.motion.point
	var past: Vector2 = at.direction_to(scene.daze.ones[1].at).rotated(.45)
	play(2.5,func(_d,_t): steer(past))
	check(scene.motion.point.distance_to(at)>5.0,"nobody is hemmed in (%.1f m)" % scene.motion.point.distance_to(at))
	play(30.0)

	# Their own moonlight.
	fresh()
	press()
	play(6.0)
	check(scene.daze.ones.all(func(o): return o.lie>.9),"it is at its strongest")
	scene.lend_light()
	p.spirit = 100.0
	scene.toggle_light()
	play(1.5)
	check(scene.book.moon.on and scene.daze.ones.all(func(o): return o.lie<.01),"their own moonlight shows who is who")
	scene.toggle_light()
	scene.lend_light()
	scene.dev.use("daze")
	check(scene.daze.age>=scene.daze.BACK,"again clears it")
	play(20.0)
	check(scene.daze==null,"to the end")

	# A blow at what looks like a foe.
	fresh()
	press()
	play(5.4)
	var staggers := {"swings":0,"reels":0.0,"was":0.0,"least":999.0}
	play(3.5,func(d,_t):
		steer(scene.motion.point.direction_to(d.ones[0].at))
		staggers.swings += int(p.cooldown>staggers.was+.3)
		staggers.was = p.cooldown
		staggers.reels = maxf(staggers.reels,d.ones[0].reels)
		staggers.least = minf(staggers.least,scene.helper_state.health))
	check(staggers.swings>0 and staggers.reels>.5,"the friend is struck and staggers (%d swings)" % staggers.swings)
	check(staggers.least==scene.helper_state.vitality,"and loses no Health")
	play(20.0)

	# Whatever else happens, it lets go.
	for what in ["the helper gone","a new start","a fall","another place"]:
		fresh()
		press()
		play(5.0)
		check(scene.daze!=null,"begun before "+what)
		match what:
			"the helper gone": scene.motion.point = scene.helper_at; scene.dev.use("helper")
			"a new start": scene.dev.use("restart")
			"a fall": scene.dev.use("fall")
			"another place": scene.arrive(ROAD+Vector2(300,60))
		for i in 3:
			scene._physics_process(DT)
		check(scene.daze==null,"over after "+what)
		await process_frame
	fresh()
	var frames := press(true)
	print("made ready again in %d frames" % frames)
	check(scene.dazing.choice==1 and scene.daze,"another kind is the next kind")
	play(5.0)
	check(scene.daze.ones[1].guise.find_children("*","MeshInstance3D",true,false).all(func(m): return m.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF),"in which the false ones throw no shadow")

	# What a step of the world costs with it and without.
	var times := [[],[]]
	for i in 240:
		if scene.daze and i==120:
			scene.daze.finish()
			await process_frame
		var from := Time.get_ticks_usec()
		scene._physics_process(DT)
		times[int(i>=120)].append(Time.get_ticks_usec()-from)
	for list in times:
		list.sort()
	print("a step of the world: %.2f ms with it, %.2f ms without" % [times[0][60]*.001,times[1][60]*.001])
	print("Daze failures ",failures)
	scene.free()
	quit(1 if failures else 0)
