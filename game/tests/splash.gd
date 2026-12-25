# The loading screen (splash.gd), what is made ready behind it (firsts.gd) and
# when the world may be taken as in order without a look (world/checked.gd).
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/splash.gd
# What there is to be drawn for the first time in play is told by tools/firsts.sh.
extends SceneTree

const Splash = preload("res://splash.gd")
const Checked = preload("res://world/checked.gd")
var failures := 0

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		printerr("Give this test its own storage: XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX)")
		quit(2)
		return
	run.call_deferred()

func run():
	looks()
	changes()
	await behind()
	await given_up()
	await beside()
	print("splash: %d failures" % failures)
	quit(1 if failures else 0)

func looks():
	check(not Splash.wanted([]),"no loading screen without a screen")
	var version := str(ProjectSettings.get_setting("application/config/version"))
	check(version.begins_with(Splash.number().trim_prefix("v")),"it says which version this is: %s of %s" % [Splash.number(),version])
	# The game was called The Clearing until after 0.80, and everybody's travelers are in the folder of that name.
	check(OS.get_user_data_dir().ends_with("/godot/app_userdata/The Clearing") or OS.get_name()!="Linux","travelers are looked for where they always were: %s" % OS.get_user_data_dir())
	check(ProjectSettings.get_setting("application/config/custom_user_dir_name")=="Godot/app_userdata/The Clearing","and on a Mac and Windows too")
	check(ProjectSettings.get_setting("application/boot_splash/image")==Splash.PICTURE,"the engine shows the same picture while it starts")
	check(ProjectSettings.get_setting("application/boot_splash/bg_color").is_equal_approx(Splash.GROUND),"on the same ground")
	var picture: Image = load(Splash.PICTURE).get_image()
	for at in [Vector2i.ZERO,Vector2i(1919,0),Vector2i(0,1079),Vector2i(1919,1079),Vector2i(0,540),Vector2i(960,1079)]:
		var c := picture.get_pixelv(at)
		check(absf(c.r-Splash.GROUND.r)+absf(c.g-Splash.GROUND.g)+absf(c.b-Splash.GROUND.b)<.02,"the picture has no edge at %s: %s" % [at,c])
	for piece in Splash.PIECES:
		check(ResourceLoader.exists(piece[0]),"%s is there to be read" % piece[0])
	check(Splash.PIECES[-1][0]=="res://coast.tscn","the world itself comes last")
	var it = Splash.new()
	for share in [.2,.1,.6]:
		it.reach(share)
	check(is_equal_approx(it.part,.6),"the bar only goes forward")
	it.free()
	it = Splash.new()
	it.looked(1.0)
	var before: float = it.part
	it.reach(Splash.CHECKED)
	check(before<.5 and it.part>before,"after a look at everything there is still some way to go: %.2f, %.2f" % [before,it.part])
	it.reach(1.0)
	check(it.part==1.0,"and it gets there")
	it.free()

# Whatever was found in order is not looked at again until it changes.
func changes():
	var folder := "user://some/"
	DirAccess.make_dir_recursive_absolute(folder+"deep")
	put(folder+"a.json","{}")
	put(folder+"deep/b.gd","extends Node")
	var first := Checked.mark(folder)
	check(first==Checked.mark(folder),"the same files are the same")
	put(folder+"deep/b.gd","extends Nodf")
	var second := Checked.mark(folder)
	check(first!=second,"one letter in one file is a change")
	put(folder+"deep/b.gd","extends Node")
	check(first==Checked.mark(folder),"and put back it is not")
	put(folder+"deep/c.gd","")
	check(first!=Checked.mark(folder),"so is a new file")
	DirAccess.remove_absolute(folder+"deep/c.gd")
	DirAccess.remove_absolute(folder+"a.json")
	check(first!=Checked.mark(folder),"and one that is gone")
	check(not Checked.same(""),"nothing is not a mark")

func put(path: String,text: String):
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(text)
	file.close()

func open_world(also: Callable):
	var splash = Splash.new()
	root.add_child(splash)
	var coast = load("res://coast.tscn").instantiate()
	also.call(coast)
	# As boot.gd's change of scene does it: named first, then built.
	root.add_child.call_deferred(coast)
	current_scene = null
	coast.tree_entered.connect(func(): current_scene = coast,CONNECT_ONE_SHOT)
	return [splash,coast]

# Behind it nothing moves, and afterwards everything does.
func behind():
	var pair: Array = open_world(func(_coast): pass)
	var splash = pair[0]
	var coast = pair[1]
	check(root.disable_3d,"nothing of the world is drawn at first")
	var held := false
	var bar := 0.0
	var back := false
	for i in 3000:
		await process_frame
		if not is_instance_valid(splash) or splash._done:
			break
		back = back or splash.part<bar
		bar = splash.part
		if coast.is_node_ready() and bar<1.0:
			held = held or not coast.is_physics_processing()
			check(coast.is_physics_processing()==false or bar<=Splash.BUILT,"the world waits")
	check(held,"solo play waits until he is gone")
	check(bar>=Splash.SEEN and not back,"the bar went all the way, and only forward: %.2f" % bar)
	check(coast.is_physics_processing() and coast.stream.is_processing(),"then the world goes on")
	check(not root.disable_3d,"and is drawn")
	check(coast.stream.wanting(coast.stream.focus()).is_empty(),"with the ground there")
	check(is_equal_approx(root.scaling_3d_scale,1.0),"at its full size")
	for i in 2000:
		if not is_instance_valid(splash):
			break
		await process_frame
	check(not is_instance_valid(splash),"he goes")
	check(root.find_children("*","SubViewport",true,false).filter(func(v): return v.get_script()==load("res://firsts.gd")).is_empty(),"and takes the stage with him")
	coast.free()
	await process_frame

# Work that never ends does not leave a player with a picture for ever.
func given_up():
	var splash = Splash.new()
	root.add_child(splash)
	splash.reach(.3)
	for i in 5000:
		if not is_instance_valid(splash):
			break
		splash._process(.1)
		await process_frame
	check(not is_instance_valid(splash) and not root.disable_3d,"it gives up in the end")

# What is made ready for the hive can be made, and is all different.
func beside():
	var Firsts = load("res://firsts.gd")
	var known := {}
	for one in Firsts.hive():
		check(one.size()==5 and one[0] is Material and one[1] is Mesh and one[1].get_surface_count()>0,"a thing to draw: %s" % [one])
		check(one[3]|one[4]!=Firsts.NOT,"in some light or other")
		if one[0] is ShaderMaterial:
			check(one[0].shader!=null and one[0].shader.code!="","with a shader in it")
		var id: String = "%s %s" % [one[0].shader.get_rid() if one[0] is ShaderMaterial else one[0],one[2]]
		check(not known.has(id),"once only: %s" % id)
		known[id] = true
	var cut: Array = Firsts.Doorway.CUT
	for path in cut:
		check(Firsts.hive().any(func(one): return one[0] is ShaderMaterial and "#define DOORWAY" in one[0].shader.code and one[0].shader.code.length()>load(path).code.length() and one[0].shader==Firsts.Doorway._shaders[path]),"%s as it is at a doorway" % path)
	check(Firsts.next(1,5)==2 and Firsts.next(8,200)==1,"more at once only while it goes quickly")
	await process_frame
