# Pictures of travellers in the clothes they wear (0.66), in the town at play zoom.
# Not a test: somebody looks at them. clothes.gd says what they cost to pose.
#   XDG_DATA_HOME=$(mktemp -d) VIEWS=/tmp/pictures xvfb-run -a godot --path game --rendering-driver opengl3 -s res://tests/clothes_views.gd -- --ashore hour=13 season=summer weather=clear
extends SceneTree

const Guise = preload("res://guise.gd")
const Traveler = preload("res://traveler.gd")
const WHO := [["human_m",["fern","","rust","slate","hide"]],["elf_f",["ember","","flax","oat","hide"]],["dwarf_m",["dusk","","surf","slate","hide"]],
	["halfling_f",["tide","","slate","oat",""]],["zo_f",["","","rust","slate","hide"]],["thoom_m",["ember","","flax","oat",""]],["fen_f",["dusk","crown","surf","slate","hide"]]]
var folder := OS.get_environment("VIEWS") if OS.get_environment("VIEWS") else "user://views"
var scene

func _init():
	run()

func shoot(label: String,frames := 5):
	for i in frames:
		await process_frame
	root.get_texture().get_image().save_png(folder+"/"+label+".png")
	print(label)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	change_scene_to_file("res://coast.tscn")
	await scene_changed
	scene = current_scene
	root.size = Vector2i(1280,720)
	for i in 6:
		await process_frame
	scene.set_physics_process(false)
	scene.age = 60
	scene.hint.modulate.a = 0
	for i in 40:
		scene.present(Vector2.ZERO,1.0/60)
	var man = preload("res://player.gd").new()
	man.facing = Vector2.DOWN
	var here: Vector2 = scene.motion.point+Vector2(-1,-2)
	var figures := []
	for i in WHO.size():
		var p := here+Vector2(-4.5+i*1.5,-1.6-.5*(i%2))
		var s := Traveler.new()
		s.set_body(WHO[i][0])
		s.set_guise(Guise.plain(WHO[i][0]))
		scene.add_child(s)
		s.position = Vector3(p.x,scene.motion.map.height(p,0),-p.y)
		s.callv("dress",WHO[i][1])
		s.arm("")
		figures.append(s)
	for look in [] if OS.get_environment("ONLY")=="pages" else ["painted","clothes"]:
		for k in figures.size():
			var s = figures[k]
			s.wear_gear(look=="clothes")
			man.facing = Vector2.UP if k%3==1 else Vector2(.5 if k%2 else -.5,-1).normalized()
			for i in 40:
				s.pose(Vector2.ZERO,1.0/60,man)
		for zoom in [18,11]:
			scene.zoom = zoom
			await shoot("%s_%d" % [look,zoom],3)
	# The pages: everything on, then the sword and the ember put away.
	scene.book.worn.Mantle = "fern"
	scene.book.profession = "Healer"
	scene.book.stone = true
	scene.show_gear(true)
	for away in [false,true]:
		if away:
			scene.draw_blade(false)
			scene.toggle_stone()
		for page in ["character","satchel"]:
			scene.panel.part = "Left hand" if away else "Mantle"
			scene.panel.selected = "sword"
			scene.open_page(page)
			if not scene.panel.visible:
				scene.open_page(page)
			await shoot("%s%s" % [page,"-away" if away else ""],6)
	quit()
