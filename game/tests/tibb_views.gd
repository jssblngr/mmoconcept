# Pictures of Tibb, and of Three by Mab's fire, at play zoom: xvfb-run -a -s "-screen 0 1920x1080x24"
#   godot --path game --rendering-driver opengl3 -s tests/tibb_views.gd -- out=/tmp/x [day] [night] [sky]
# sky raises the view as a hilltop would. Nobody sees that in the town.
extends SceneTree

const WHO := "tibb"
# name: spot, hour, moon, month, where the traveller stands from him, line.
const SHOTS := {
	"day": ["the good board",15.0,9.0,1,Vector2(-3.0,-1.2),"Good board."],
	"night": ["stars by the house",22.5,11.0,10,Vector2(-2.8,-1.2),"Kettle’s on. Everybody in."],
	"three-day": ["by Mab’s fire",13.0,9.0,10,Vector2(-2.4,-1.4),"Lovely fire. Don’t thank it. It’ll want to give you more."],
	"three-night": ["by Mab’s fire",23.0,16.0,10,Vector2(-2.4,-1.4),"One. Two. Three. Good."],
	"sky": ["stars on the path",.2,0.0,10,Vector2(-2.6,-2.0),""],
}

func _initialize():
	run.call_deferred()

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920,1080)
	var out := "user://"
	var wanted := []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		else:
			wanted.append(arg)
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	for shot in SHOTS:
		if wanted and shot not in wanted:
			continue
		var s: Array = SHOTS[shot]
		var who := "three" if shot.begins_with("three") else WHO
		var he: Dictionary = scene.Residents.PEOPLE[who]
		var spot: Dictionary = scene.folk.spots[s[0]]
		scene.clock.start(["hour=%s" % s[1],"moon=%s" % s[2],"month=%d" % s[3]])
		scene.weather.start(scene.clock,["weather=clear"])
		scene.Residents.put(who,spot.at)
		he.heading = spot.at.direction_to(spot.face)
		var at: Vector2 = spot.at+s[4]
		scene.motion.point = at
		scene.motion.velocity = Vector2.ZERO
		scene.motion.ensure_at(at)
		scene.stream.update(at,false)
		scene.zoom = 18.0
		if shot=="sky":
			scene.book.worn.Right = "torch"
			scene.refresh()
		scene.hud.visible = false
		scene.vista.update(at,10.0)
		for i in 9:
			if shot=="sky":
				scene.vista.lift = 1.0
				scene.vista.starward = 1.0
				scene.skies.signs.settled = 1.0
			if i==6 and s[5]:
				scene.murmurs.say(who,s[5])
				# Drawing in software takes longer than he speaks.
				scene.murmurs.bubbles[who].remaining = 60.0
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("%s.jpg" % (shot if who=="three" else "tibb-"+shot)),.9)
		print("Rendered ",shot)
	quit()
