# Software renders of the Redjaw Hive (0.49) at play zoom, under Xvfb, into
# docs/art/hive/. Names after -- pick some of them.
# --out=<folder> puts them there instead, --torch lights one.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 -s tests/hive_views.gd -- egg_chamber
extends SceneTree

const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
# Name, where (or a den or seam and how far from it), zoom, view.
const SHOTS := [
	["mouth_outside",Vector2(1757,4946),20.0,0],["mouth_inside",Vector2(1755.5,4963.4),15.0,0],["mouth_hall",Vector2(1750.5,4969.0),17.0,0],["foragers","RedjawForage3",16.0,0],
	["corrie",Vector2(1735,4944.5),14.0,0],["crack_outside",Vector2(1846.5,2945.5),16.0,0],["crack_inside",Vector2(1846,2956.6),14.0,0],
	["threshold","RunsThreshold",18.0,0],["crossing","RunsCrossing",20.0,0],["root_hall","RunsRootHall",21.0,1],
	["way_down","RunsWestDrop",18.0,0],["terrace","GardensTerrace",20.0,0],["great_garden","GardensGreatGarden",22.0,0],
	["old_cut","OldCutShaft",16.0,0],["old_cut_end",Vector2(67*192+148,18*192+128),16.0,0],
	["barrack","WarrensLowBarrack",19.0,0],["muster","WarrensMuster",22.0,0],["moults","WarrensMoults",18.0,2],
	["cradle","BroodWestCradle",20.0,0],["egg_chamber","BroodEggChamber3",22.0,0],["queen","BroodQueensChamber",22.0,0],["queen_near","BroodQueensChamber",13.0,1],
]

func _initialize():
	run.call_deferred()

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	var wanted := OS.get_cmdline_user_args()
	var out := ProjectSettings.globalize_path("res://../docs/art/hive/")
	for word in wanted.duplicate():
		if word.begins_with("--out="):
			out = word.trim_prefix("--out=").path_join("")
			wanted.erase(word)
	DirAccess.make_dir_recursive_absolute(out)
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	if not scene.get("motion"):
		quit(1)
		return
	for i in 3:
		await process_frame
	var torch := "--torch" in wanted
	wanted.erase("--torch")
	for shot in SHOTS:
		if wanted and not shot[0] in wanted:
			continue
		var at: Vector2
		if shot[1] is Vector2:
			at = shot[1]
		else:
			var den: Array = scene.motion.map.dens.filter(func(d): return d.name==shot[1])
			at = scene.motion.resume(den[0].at+Vector2(0,-6.5))
		scene.motion.storey = 0
		scene.motion.point = at
		scene.motion.velocity = Vector2.ZERO
		scene.motion.ensure_at(at)
		scene.view_index = shot[3]
		scene.zoom = shot[2]
		scene.fight.player.health = 100
		scene.stream.update(at,false)
		scene.hero.show_torch("Right" if torch else "")
		if scene.vista:
			scene.vista.update(at,10.0)
		for tile in scene.stream.shown.values():
			for hollow in tile.get_children():
				if hollow.has_method("finish"):
					hollow.finish()
		scene.present(Vector2.ZERO,0.0)
		await create_timer(1.6).timeout
		scene.fight.player.health = 100
		for i in 2:
			await process_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		img.save_jpg(out+shot[0]+".jpg",.88)
		print("%-15s %s draws %d, triangles %d" % [shot[0],at,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	quit(0)
