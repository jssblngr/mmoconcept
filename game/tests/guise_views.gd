# Pictures of the barber's mirror (0.60, voyage/mirror.gd) and of travellers in
# colours of their own, at play zoom. Not a test: somebody looks at them.
#   XDG_DATA_HOME=$(mktemp -d) xvfb-run -a godot --path game -s res://tests/guise_views.gd
# Images go to user://views/, or to the folder in VIEWS. ONLY=mirror or =deck.
extends SceneTree

const Guise = preload("res://guise.gd")
const Plan = preload("res://voyage/plan.gd")
const Traveler = preload("res://traveler.gd")
const SEATS := {"human_m":[3,0,43,0,0,0,0,0,0,0],"human_f":[4,0,24,0,0,0,0,0,0,1],"dwarf_m":[2,4,55,7,7,9,0,6,0,0],"elf_m":[2,13,50,16,0,0,0,10,0,0],"zo_f":[2,0,63,0,0,0,0,0,0,12],
	"dwarf_f":[1,0,52,0,0,0,0,0,0,10],"elf_f":[1,0,48,0,0,0,0,0,0,9],"halfling_m":[1,0,60,0,0,0,0,0,0,0],"halfling_f":[2,0,58,0,0,0,0,0,0,11],
	"thoom_m":[0,6,32,1,0,0,5,11,0,0],"thoom_f":[2,2,68,10,0,0,8,18,0,0],"fen_m":[0,12,0,0,0,0,5,9,0,0],"fen_f":[0,9,0,0,0,0,3,11,0,0]}
var folder := OS.get_environment("VIEWS") if OS.get_environment("VIEWS") else "user://views"
var only := OS.get_environment("ONLY")
var scene

func _init():
	run()

func shoot(label: String,frames:=5):
	for i in frames:
		await process_frame
	root.get_texture().get_image().save_png(folder+"/"+label+".png")
	print(label," ",Time.get_ticks_msec())

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	change_scene_to_file("res://coast.tscn")
	await scene_changed
	scene = current_scene
	root.size = Vector2i(1280,720)
	var v = scene.voyage
	v.trip.stage = v.BARBER
	v.become("f","human")
	v.reach_stage(v.CAPTAIN)
	v.put_at(Vector2(2.4,6.2),Plan.BELOW)
	for i in 6:
		await process_frame
	v.veil.color.a = 0
	print("aboard ",Time.get_ticks_msec())
	if only!="deck":
		for who in SEATS:
			if OS.get_environment("WHO") and not who in OS.get_environment("WHO").split(","):
				continue
			v.become(who.right(1),who.left(-2))
			v.show_self()
			v.sit_down(true)
			await shoot("mirror-%s-came" % who) if who in ["human_f","fen_m"] else null
			v.mirror.guise = SEATS[who].duplicate()
			v.mirror.settle()
			v.mirror.step_back = who in ["fen_m","thoom_f"]
			if who=="fen_m":
				v.mirror.turn = .6
			v.mirror.away = 1.0 if v.mirror.step_back else 0.0
			await shoot("mirror-"+who)
			if v.mirror.pages().size()>1:
				v.mirror.turn_to(1)
				await shoot("mirror-"+who+"-skin")
			v.mirror.close()
			if who=="dwarf_m":
				await shoot("after-"+who)
			v.close()
	if only!="mirror":
		# Everybody on deck, as they would be met.
		v.reach_stage(v.REPORT)
		v.put_at(Vector2(0,1.5),Plan.ABOVE)
		var dice := RandomNumberGenerator.new()
		dice.seed = 12
		var cast: Array = v.Wardrobe.BODIES.slice(0,14)
		for i in cast.size():
			var actor := Traveler.new()
			actor.set_body(cast[i])
			actor.guise = Guise.chance(cast[i],dice)
			v.add_child(actor)
			actor.dress("","","flax")
			var p: Vector2 = v.plan.place(Vector2(-4.2+1.4*(i%7),-1.0-2.2*(i/7)))
			actor.position = Vector3(p.x,v.plan.height(p,Plan.ABOVE),-p.y)
			actor.rotation.y = 2.9
			actor.pose(Vector2.ZERO,0,preload("res://player.gd").new(),false)
		for zoom in [18.0,11.0]:
			scene.zoom = zoom
			await shoot("deck-%d" % zoom)
	quit()
