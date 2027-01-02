# Renders the 0.47 interface: the window's pages, conversations and the
# shared-play pages. Server replies are injected, so no network is needed.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -s "-screen 0 1280x720x24" \
#     godot --resolution 1280x720 -s tests/interface_views.gd -- client
# Images go to user://views/. Any screen size works: change both numbers.
extends SceneTree

var scene

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared.") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	run.call_deferred()

func shot(label: String):
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://views")
	root.get_texture().get_image().save_png("user://views/"+label+".png")
	print("Saved ",label)

func page(name: String,label:=""):
	scene.refresh()
	scene.windows.close()
	scene.open_page(name)
	scene.hint.hide()
	await shot(label if label else name)

func run():
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var net = scene.net
	net.set_physics_process(false)
	net.cancel()
	net.gate.show_credits()
	await shot("credits")
	net.on_packet(1,net.Protocol.message(net.Protocol.S_ENTERED,{"name":"Mara","motd":""}))
	var world = net.World.new(scene.motion)
	world.join("Mara",2)
	world.join("Thorn",3)
	world.people.Thorn.fight.motion.point = world.people.Mara.fight.motion.point+Vector2(1.6,0)
	net.snapshot(world.snapshot())
	scene.zoom = 12
	for i in 3:
		scene.present(Vector2.ZERO,1./60)
		net.others.Thorn.animate(scene,1./60)
		await process_frame
	var b = scene.book
	b.glints = 14
	b.practice = 900
	b.profession = "Healer"
	b.stone = true
	b.worn.Mantle = "ember"
	b.visits.append("pattern")
	b.pack = "canvas_pack"
	b.bag = {"grain":13,"shell":4,"hound_hide":2,"quill":3,"stoat_fur":2,"tide":1,"dusk":1,"fern":1,"torch":1}
	b.lessons.merge({"Mending":300,"Kindling":300,"Fitness":300,"Renewal":300},true)
	b.collect("hospice","Mending")
	b.collect("spring","Kindling")
	b.manage("Mending","train")
	scene.refresh()
	await shot("world")
	await page("character")
	b.hold("torch","Right")
	scene.panel.part = "Right hand"
	await page("character","character-hands")
	scene.panel.selected = "grain"
	await page("satchel")
	b.bag.merge({"silk":16,"scute":7,"hare_pelt":14,"crown":1,"surf":1,"slate":1},true)
	await page("satchel","satchel-over")
	# What is carried for somebody, and who wants what: by itself, then beside the map.
	var Needs = preload("res://needs.gd")
	var all: Dictionary = Needs.today(scene.today())
	var ids := all.keys()
	b.add("willow_rod")
	b.add("practice_bow")
	b.visits.append("weighted_hilt")
	for i in 3:
		b.errands.asked[ids[i]] = scene.today()
	for i in [1,3]:
		b.errands.held[all[ids[i]].thing] = scene.today()
	scene.panel.looked_at = all[ids[1]].thing
	await page("keys")
	scene.open_page("map")
	net.hear("Thorn","Did you find it?")
	net.hear("Mara","I did. Now whose was it?")
	scene.fight.log_event("You defeat the granary rat.")
	await shot("keys-map")
	# Left open on the run, they are glass.
	scene.following = true
	await shot("keys-map-running")
	scene.following = false
	scene.hud.tidings.turn("log")
	await shot("activity")
	scene.hud.tidings.turn("log")
	scene.hud.tidings.quiet()
	await page("ledger")
	await page("abilities")
	net.on_packet(1,net.Protocol.message(net.Protocol.S_ROSTER,{"names":["Ash","Fennel","Mara","Pike","Thorn","Wren"],"out":["Thorn"],"in":["Wren"],"friends":["Bracken","Thorn","Wren"]}))
	net.select("Thorn")
	await page("travelers")
	scene.system.open("settings")
	scene.windows.close()
	await shot("system-settings")
	scene.system.open("keys")
	await shot("system-keys")
	scene.system.hide()
	scene.hint.hide()
	b.bag = {"grain":23,"shell":4,"hound_hide":2,"quill":3,"silk":2}
	b.profession = "Traveller"
	for id in ["factor","quay","master","care","unweaver"]:
		scene.talk.begin(id,b)
		await shot("talk-"+id)
	scene.apply_answer(preload("res://services.gd").answer(b,"unweaver","unlearn",true))
	scene.talk.queue_redraw()
	await shot("talk-unweaver-warning")
	scene.talk.begin("care",b)
	scene.talk.review = "Fighter"
	scene.talk.message = "Fighters swing longer and recover Balance faster. No moonstone. Permanent even through untraining. Keep your training and gear."
	scene.talk.queue_redraw()
	await shot("talk-pledge")
	quit()
