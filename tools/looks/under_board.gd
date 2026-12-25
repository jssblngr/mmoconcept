# Run from game/ after import. Same light, camera and idle frame as gear_worn.gd.
# godot --audio-driver Dummy --rendering-driver opengl3 -s ../tools/looks/under_board.gd -- /tmp/bodies.png
extends SceneTree

const Traveler = preload("res://traveler.gd")
const Painted = preload("res://painted.gd")
const Guise = preload("res://guise.gd")
const Player = preload("res://player.gd")
const BODIES := ["elf_m","elf_f","dwarf_m","dwarf_f","halfling_m","halfling_f","zo_m","zo_f","human_m","human_f"]
const VIEWS := [[180,"",""],[90,"",""],[0,"",""],[154,"","slate"],[154,"rust",""]]
const CELL := Vector2i(310,460)

func _initialize():
	run.call_deferred()

func run():
	var args := OS.get_cmdline_user_args()
	var bodies := args.slice(1) if args.size()>1 else PackedStringArray(BODIES)
	var glass := SubViewport.new()
	glass.size = CELL
	glass.own_world_3d = true
	glass.msaa_3d = Viewport.MSAA_4X
	glass.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(glass)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("66737a")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("dfe6ee")
	air.environment.ambient_light_energy = .75
	glass.add_child(air)
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-35,25,0)
	lamp.light_energy = .9
	glass.add_child(lamp)
	var lens := Camera3D.new()
	lens.fov = 20
	glass.add_child(lens)
	var sheet := Image.create_empty(CELL.x*VIEWS.size(),CELL.y*bodies.size(),false,Image.FORMAT_RGB8)
	for row in bodies.size():
		var body := bodies[row]
		var player := Player.new()
		var actor := Traveler.new()
		actor.set_body(body)
		actor.geared = true
		glass.add_child(actor)
		actor.dress("","","","","")
		actor.arm("")
		actor.set_guise(Guise.plain(body))
		for i in 30:
			actor.pose(Vector2.ZERO,1.0/60,player,false)
		actor.rotation.y = 0
		var tall: float = Painted.CAST[body].height
		var mid := Vector3.UP*tall*.5
		var distance := 1.14*tall*.5/tan(deg_to_rad(lens.fov*.5))
		# Keep one live figure and change only the camera and clothes.
		for col in VIEWS.size():
			var view: Array = VIEWS[col]
			actor.dress("","",view[1],view[2],"")
			var turn := deg_to_rad(view[0])
			lens.position = mid + Vector3(sin(turn),0,cos(turn))*distance
			lens.look_at(mid)
			glass.render_target_update_mode = SubViewport.UPDATE_ONCE
			await process_frame
			await RenderingServer.frame_post_draw
			var picture := glass.get_texture().get_image()
			picture.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(picture,Rect2i(Vector2i.ZERO,CELL),Vector2i(col,row)*CELL)
		actor.free()
		print(body)
	quit(sheet.save_png(args[0]))
