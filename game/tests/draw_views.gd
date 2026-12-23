# Software renders of a rare find being drawn for (0.49.1): the real client
# shown a real server's snapshots, in the Queen's Chamber. Into user://views/.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 1280x720x24" \
#     godot --path . --rendering-driver opengl3 -s tests/draw_views.gd -- client
extends SceneTree

const Encounter = preload("res://encounter.gd")
var scene
var net
var w
var g

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared.") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	run.call_deferred()

func shot(label: String,zoom: float,torch:=""):
	scene.zoom = zoom
	scene.hero.show_torch(torch)
	for i in 50:
		w.step()
		if i%3==0:
			for note in w.notices:
				if note[0]=="Mara":
					net.on_packet(1,net.Protocol.message(net.Protocol.S_NOTICE,["alert" if note[2] else "social",note[1]]))
			w.notices.clear()
			net.snapshot(w.snapshot(g))
		await physics_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://views")
	root.get_texture().get_image().save_jpg("user://views/"+label+".jpg",.88)
	print(label,"  prompt: ",scene.action.text if scene.action.visible else "(none)")

func run():
	root.size = Vector2i(1280,720)
	Encounter.FORMS.redjaw_queen.drops.queens_amber = 1.0
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	net = scene.net
	net.cancel()
	net.phase = "select"
	net.on_packet(1,net.Protocol.message(net.Protocol.S_ENTERED,{"name":"Mara","motd":""}))
	w = net.World.new(scene.motion)
	var her = w.habitat.at_den("BroodQueensChamber")
	for s in w.habitat.actors:
		if s!=her and s.point.distance_to(her.point)<60:
			s.health = 0
			s.dead_time = -1e9
	var names := ["Mara","Thorn","Wren","Ash","Sedge"]
	for i in names.size():
		w.join(names[i],i+2)
		w.people[names[i]].fight.motion.point = w.habitat.motion.resume(her.point+Vector2.from_angle(-1.9+i*.75)*2.7)
	w.people.Wren.book.profession = "Healer"
	g = w.people.Mara
	her.alert = true
	for k in 6:
		w.tick += 300
		for who in ["Mara","Thorn","Wren","Ash"]:
			w.draw.note(who,her.point)
	her.contributors["Mara"] = w.tick
	her.health = 0
	w.award(her,g)
	her.dead_time = -1e9
	scene.motion.point = g.fight.motion.point
	scene.motion.ensure_at(g.fight.motion.point)
	scene.stream.update(g.fight.motion.point,false)
	net.snapshot(w.snapshot(g))
	for tile in scene.stream.shown.values():
		for hollow in tile.get_children():
			if hollow.has_method("finish"):
				hollow.finish()
	await create_timer(1.0).timeout
	await shot("1_bundle_first",13.0)
	w.action(g,g.request+1,"gather","","")
	await shot("2_may_reach",13.0)
	var n: String = str(w.drops.keys().filter(func(k): return w.drops[k].has("draw"))[0])
	for who in ["Mara","Thorn","Wren"]:
		w.people[who].fight.motion.point = w.habitat.motion.resume(w.drops[int(n)].point+(w.people[who].fight.motion.point-w.drops[int(n)].point).limit_length(2.2))
		w.action(w.people[who],w.people[who].request+1,"reach",n,"on")
	await shot("3_reaching",9.0)
	await shot("4_far",22.0,"Right")
	w.drops[int(n)].until = w.tick+1
	await shot("5_drawn",13.0)
	quit(0)
