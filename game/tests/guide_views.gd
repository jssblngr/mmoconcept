# The pictures in docs/beta-guide.md: a friends' world as players see it, and nothing in it
# that gives anything away. Server replies are injected, so no network is needed.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 1600x900x24" \
#     godot --fixed-fps 60 --resolution 1600x900 --rendering-driver opengl3 --audio-driver Dummy \
#     -s tests/guide_views.gd -- client out=/tmp/guide only=town,lucid
# Without only: town, ledger, hunt, lucid and fallow. tools/guide.py makes the page's
# pictures of them. Not a pass/fail suite.
extends SceneTree

const Guise = preload("res://guise.gd")
const Residents = preload("res://residents.gd")
const Training = preload("res://training.gd")
# Who they are: people, which dice made their face, path, what they wear and have learned.
const CAST := {
	"Mara":["human_f",5,"Fighter",{"Shirt":"fine_shirt_woad","Pants":"slate","Boots":"hide"},{"Fitness":7,"Force":12,"Aim":9,"Poise":8,"Endurance":8}],
	"Thorn":["elf_m",2,"Healer",{"Shirt":"white","Pants":"oat","Boots":"hide"},{"Fitness":7,"Kindling":12,"Mending":12,"Solace":5}],
	"Wren":["dwarf_m",9,"Fighter",{"Shirt":"quilted_coat_madder","Pants":"slate","Boots":"hide"},{"Fitness":7,"Force":8}],
}
var scene
var net
var world
var out := "user://views"
var only := []

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared.") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	run.call_deferred()

func shot(label: String):
	# Nothing is drawn but the pictures (run with --fixed-fps 60): it all takes long here.
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(label+".png"))
	RenderingServer.render_loop_enabled = false
	print("Saved ",label)

func wanted(label: String) -> bool:
	return only.is_empty() or label in only

func me():
	return world.people.Mara

func tell_record():
	net.on_packet(1,net.Protocol.message(net.Protocol.S_RECORD,[me().book.view(),[],{},""]))

# One step of the world, and what Mara sees of it.
func live(steps: int):
	for i in steps:
		world.step()
		var before: Vector2 = scene.motion.point
		net.snapshot(world.snapshot())
		scene.present(scene.motion.point-before,1./60)
		for other in net.others.values():
			other.animate(scene,1./60)
		if i%6==0:
			await process_frame

# Everybody where they belong, with the land round about them read.
func put(at: Vector2,where: Dictionary,hour:=10.5):
	world.clock.running = false
	scene.clock.running = false
	world.clock.hour = hour
	scene.clock.hour = hour
	for who in world.people:
		var g = world.people[who]
		var p: Vector2 = at+where.get(who,Vector2(0,60))
		g.fight.motion.ensure_at(p)
		g.fight.motion.point = p
		g.fight.motion.velocity = Vector2.ZERO
		world.steer(g,g.sequence+1,Vector2.ZERO,false)
	scene.motion.ensure_at(at)
	scene.motion.point = at+where.get("Mara",Vector2.ZERO)
	var stream = scene.stream
	stream.update(at,false)
	for key in stream.map.tile_keys:
		if not stream.shown.has(key) and stream.reach(at,key)<stream.LOAD and not scene.Ground.deep(key):
			var path: String = stream.Map.scene_path(key)
			stream.place(key,preload("res://reading.gd").take(path) if stream.asked.erase(key) else load(path))
	stream.coverage_changed.emit()
	await live(40)
	var began := Time.get_ticks_msec()
	while not scene.neighbors._wanted.is_empty() and Time.get_ticks_msec()-began<15000:
		await process_frame
	scene.neighbors.everybody(at)
	for i in 40:
		scene.lamps.advance(hour,scene.hero.position,.25)
		scene.neighbors.animate(at,1/60.)

func look(who: String,toward: Vector2):
	world.people[who].fight.player.facing = toward.normalized()

func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		elif arg.begins_with("only="):
			only = Array(arg.trim_prefix("only=").split(","))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	RenderingServer.render_loop_enabled = false
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	net = scene.net
	net.set_physics_process(false)
	net.cancel()
	net.on_packet(1,net.Protocol.message(net.Protocol.S_ENTERED,{"name":"Mara","motd":""}))
	world = net.World.new(scene.motion,"user://views-world")
	world.dev = true
	world.early = 25
	for who in CAST:
		world.join(who,world.people.size()+2)
		var g = world.people[who]
		var b = g.book
		var is_: Array = CAST[who]
		var dice := RandomNumberGenerator.new()
		dice.seed = is_[1]
		b.owner = who
		b.body = is_[0]
		b.guise = Guise.chance(is_[0],dice)
		b.geared = true
		b.profession = is_[2]
		b.stone = is_[2]=="Healer"
		b.worn.merge(is_[3],true)
		for skill in is_[4]:
			b.lessons[skill] = Training.threshold(is_[4][skill])
			b.practice += b.lessons[skill]
		b.apply_training()
		g.fight.player.health = g.fight.player.vitality
		g.dirty = true
	tell_record()
	var font: Vector2 = Residents.PEOPLE.care.place
	if wanted("town"):
		me().book.profession = "Traveller"
		tell_record()
		await put(font+Vector2(-3,-5),{"Mara":Vector2.ZERO,"Thorn":Vector2(-2.2,-.6),"Wren":Vector2(-1.2,1.6)})
		scene.zoom = 15
		await live(20)
		await shot("town")
		me().book.profession = "Fighter"
		tell_record()
	if wanted("ledger"):
		# A Fighter who thinks of learning to heal: the ledger says what it takes.
		var b = me().book
		b.visits.append_array(["captain","hospice","guard","spring"])
		b.visits.append(preload("res://coal.gd").LIT)
		for lesson in [["hospice","Mending"],["captain","Force"],["guard","Poise"]]:
			b.collect(lesson[0],lesson[1])
		b.manage("Force","train")
		await put(font+Vector2(3,-7),{"Mara":Vector2.ZERO})
		tell_record()
		scene.zoom = 11
		await live(20)
		scene.hint.hide()
		scene.open_page("ledger")
		scene.windows.skills.act(["Mending","train"])
		scene.windows.skills.queue_redraw()
		await shot("ledger")
		scene.windows.close()
	if wanted("hunt"):
		await hunt()
	if wanted("fallow"):
		await put(preload("res://fallow.gd").AT,{"Mara":Vector2(8,-18)},11.0)
		look("Mara",Vector2(-.5,1))
		await live(20)
		scene.zoom = 15
		await live(4)
		scene.hint.hide()
		await shot("fallow")
	if wanted("lucid"):
		await lucid(font+Vector2(-3,-5))
	quit()

# A Fighter at the old sheds with a Healer behind them, as it goes when two press.
func hunt():
	await put(Vector2(1517.5,3997.5),{"Mara":Vector2.ZERO,"Thorn":Vector2(-1.2,-.4)},11.0)
	scene.zoom = 8
	var m = me()
	var t = world.people.Thorn
	m.fight.player.health = m.fight.player.vitality*.5
	var struck := 0
	for i in 240:
		var near = null
		for s in m.fight.actors:
			if s.health>0 and (near==null or s.point.distance_to(m.fight.motion.point)<near.point.distance_to(m.fight.motion.point)):
				near = s
		world.steer(m,m.sequence+1,m.fight.motion.point.direction_to(near.point),true)
		world.steer(t,t.sequence+1,t.fight.motion.point.direction_to(m.fight.motion.point),true)
		m.fight.player.health = clampf(m.fight.player.health,m.fight.player.vitality*.4,m.fight.player.vitality*.6)
		near.health = 2.0
		await live(1)
		struck = struck+1 if m.fight.player.cooldown>0 and m.fight.player.mending>0 else 0
		if struck==5:
			break
	scene.hint.hide()
	net.others.Thorn.tag.hide()
	await shot("hunt")

# Thorn has signed out, and walks beside Mara in their sleep.
func lucid(at: Vector2):
	await put(at,{"Mara":Vector2.ZERO,"Wren":Vector2(-40,60)})
	world.checkpoint(world.people.Thorn)
	world.leave("Thorn")
	world.people.erase("Thorn")
	world.lucids.met["Mara Thorn"] = 1e6
	print(world.lucids.call_for(me(),"Thorn","Thorn"))
	world.people["Thorn~Mara"].fight.motion.point = scene.motion.point+Vector2(1.3,.5)
	await live(12)
	for who in ["Mara","Thorn~Mara"]:
		look(who,Vector2(.3,-1))
	net.on_packet(1,net.Protocol.message(net.Protocol.S_ORDERS,[["Thorn~Mara","Thorn","free",0.0,0.0,world.lucids.ORDERS,-1.0,300.0]]))
	tell_record()
	scene.zoom = 8
	await live(8)
	net.others["Thorn~Mara"].tag.show()
	scene.hint.hide()
	scene.orders._process(0)
	await shot("lucid")
