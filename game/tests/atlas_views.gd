# Renders the traveller's map (0.55) as it is bought and earned, and signposts.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -s "-screen 0 1280x720x24" \
#     godot --resolution 1280x720 -s tests/atlas_views.gd -- [names of shots]
# Images go to user://views/, or to the folder in VIEWS.
extends SceneTree

const SHOTS := {
	# name: [where, maps owned, zoom (0 the whole painting), page]
	"new": [Vector2(1440,3932),[],1.05],
	"whole": [Vector2(1440,3932),[],0.0],
	"farms": [Vector2(1655,4560),["north_farms"],1.05],
	"south": [Vector2(1560,3300),["north_farms","south_farms"],1.6],
	"beach": [Vector2(960,5600),["north_farms","moonpool"],1.05],
	"all": [Vector2(1890,3916),["north_farms","south_farms","moonpool"],0.0],
	# 0.107: all ten, and the far country.
	"reach": [Vector2(3767,3882),["north_farms","south_farms","moonpool","east_road","cedarhearth","tamarak","south_wood","north_wood","longreach"],0.0],
	"east": [Vector2(4645,3858),["east_road"],1.9],
	"marsh": [Vector2(4400,1764),["south_farms","tamarak","south_wood"],1.6],
	"north": [Vector2(5365,8799),["cedarhearth","north_wood","longreach"],1.9],
	"fogged": [Vector2(1200,5000),[],1.05],
	"lifting": [Vector2(1440,3932),["north_farms"],1.05],
	"below": [Vector2(12486,3860),["north_farms"],1.05],
}
# name: [where the traveller stands, hour, zoom]
const SIGNS := {
	"sign-green": [Vector2(1438,3950),14.0,12.0],
	"sign-farms": [Vector2(1560,4342),14.0,14.0],
	"sign-redjaw": [Vector2(1722,4919),19.3,13.0],
	"sign-east": [Vector2(2388,3903),14.0,16.0],
	"sign-night": [Vector2(1131,4473),23.5,12.0],
	"sign-last": [Vector2(1036,2460),11.0,16.0],
}
# name: [where the window is put, or nowhere, how strong it is, zoom]
const LOOSE := {
	"row": [Rect2(),1.0,1.05],
	"row-faint": [Rect2(),.5,1.05],
	"loose-corner": [Rect2(20,110,330,300),.7,1.0],
	"loose-large": [Rect2(190,60,900,560),.35,1.2],
	"loose-least": [Rect2(1020,20,250,230),1.0,1.0],
	"loose-satchel": [Rect2(560,120,520,460),.6,1.05],
}
var scene

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared.") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	run.call_deferred()

func shot(label: String):
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var folder := OS.get_environment("VIEWS") if OS.get_environment("VIEWS") else "user://views"
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder+"/map-"+label+".png")
	print("Saved ",label)

func run():
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var wanted := OS.get_cmdline_user_args()
	var atlas = scene.windows.chart.atlas
	for label in SHOTS:
		if wanted and label not in wanted:
			continue
		var how: Array = SHOTS[label]
		scene.motion.point = how[0]
		scene.stream.update(how[0])
		scene.fight.player.facing = Vector2(.4,.9).normalized()
		scene.book.charts = how[1].duplicate()
		atlas.shown = [] if label=="lifting" else scene.book.owned_charts()
		scene.windows.close()
		scene.open_page("map")
		scene.present(Vector2.ZERO,0.0)
		scene.hint.hide()
		if label=="lifting":
			atlas.lifting = .42
			atlas.fog.set_shader_parameter("lift",.42)
		atlas.zoom = how[2]
		atlas.settle()
		await shot(label)
	for label in SIGNS:
		if wanted and label not in wanted:
			continue
		var how: Array = SIGNS[label]
		scene.windows.close()
		scene.motion.point = how[0]
		scene.zoom = how[2]
		scene.clock.skip(how[1]-scene.clock.hour)
		if label=="sign-night":
			scene.book.hold("torch","Left")
			scene.refresh()
		for i in 9:
			scene.stream.update(how[0])
			scene.present(Vector2.ZERO,.1)
			await process_frame
		scene.hint.hide()
		await shot(label)
		print(scene.bearing())
	if wanted.is_empty() or "shop" in wanted:
		scene.windows.close()
		scene.motion.point = Vector2(1339,3857)
		scene.stream.update(scene.motion.point)
		scene.present(Vector2.ZERO,0.0)
		scene.book.glints = 5
		scene.book.charts = ["moonpool"]
		for who in ["reed","quay","host"]:
			scene.book.paid = true
			scene.book.charts = [] if who=="host" else ["moonpool"]
			scene.talk.begin(who,scene.book,{})
			await shot("shop-"+who)
	# Kept in sight while running about (map_window.gd).
	for label in LOOSE:
		if wanted and label not in wanted:
			continue
		var chart = scene.windows.chart
		scene.windows.close()
		scene.book.charts = ["north_farms","south_farms","moonpool"]
		scene.motion.point = Vector2(1560,4300)
		scene.stream.update(scene.motion.point)
		scene.zoom = 12
		scene.refresh()
		if not chart.visible:
			scene.open_page("map")
		if LOOSE[label][0].has_area():
			chart.settle_at(LOOSE[label][0])
		chart.fade(LOOSE[label][1])
		atlas.zoom = LOOSE[label][2]
		atlas.following = true
		atlas.lifting = 1.0
		atlas.fog.set_shader_parameter("lift",1.0)
		if label=="loose-satchel":
			scene.open_page("satchel")
		for i in 8:
			scene.present(Vector2.ZERO,1.0/30)
			await process_frame
		scene.hint.hide()
		await shot(label)
	if wanted.is_empty() or "far-shop" in wanted:
		scene.windows.close()
		scene.book.glints = 12
		scene.book.charts = []
		for who in ["halfway","bridgewarden","eelcatcher","collier","watchman","marl"]:
			scene.motion.point = scene.motion.map.residents[who].at+Vector2(1.4,0)
			scene.stream.update(scene.motion.point)
			scene.present(Vector2.ZERO,0.0)
			scene.talk.begin(who,scene.book,{})
			await shot("shop-"+who)
	quit()
