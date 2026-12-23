# Renders the satchel with graded goods and made things, the character page
# with crafts, and Nib's stall. Like tests/interface_views.gd.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -s "-screen 0 1280x720x24" \
#     godot --resolution 1280x720 -s tests/goods_views.gd
# Images go to user://views/. Any screen size works: change both numbers.
extends SceneTree

const Things = preload("res://things.gd")
var scene

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared.") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	run.call_deferred()

func shot(label: String):
	scene.hint.hide()
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://views")
	root.get_texture().get_image().save_png("user://views/"+label+".png")
	print("Saved ",label)

func look_at(id: String,label: String,page:="satchel"):
	scene.panel.selected = id
	scene.refresh()
	if not scene.panel.visible or scene.panel.page!=page:
		scene.open_page(page)
	await shot(label)

func run():
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.zoom = 12
	scene.present(Vector2.ZERO,1./60)
	var b = scene.book
	b.glints = 14
	b.visits.append("pattern")
	b.bag = {"torch":1}
	b.sample()
	await look_at(b.SAMPLES[0],"goods-axe")
	await look_at(b.SAMPLES[1],"goods-singular")
	await look_at("silk-","goods-rough")
	# The most a card has to hold: many hands and long words.
	var hands := []
	for who in ["Bartholomew","Christabella","Evangelina","Maximiliana"]:
		hands.append({"who":who,"account":"","part":"head" if hands.is_empty() else "fittings" if hands.size()==2 else "haft","craft":"Tailoring","owed":0})
	b.made.append({"id":"#00000000000a","pattern":"axe","grade":"+","leanings":["lasting","supple"],"care":"tired","name":"The Mayor’s Second Best","makers":hands})
	b.pack = "hide_pack"
	b.bag = {"grain+":6,"grain":13,"grain-":7,"silk+":2,"shell":4,"shell-":1,"hound_hide":2,"ember":1,"rust":1,"torch":1}
	await look_at("#00000000000a","goods-full")
	b.practice = 900
	b.lessons.merge({"Fitness":300,"Renewal":300,"Aim":200,"Force":200,"Footwork":300,"Dodge":200},true)
	await look_at("grain","goods-crafts","character")
	for craft in Things.CRAFTS:
		b.crafts[craft] = b.Training.threshold([4,16,3,95,215,20,2][Things.CRAFTS.find(craft)])
	await look_at("grain","goods-all-crafts","character")
	scene.panel.hide()
	scene.talk.begin("factor",b)
	await shot("goods-nib")
	quit()
