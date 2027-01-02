# Pictures of the reading screen, for review. Every opening of the books named, or of all of them, and
# with still= how far over the leaf is that turns there. Not pass or fail.
#   xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --rendering-driver opengl3 \
#     -s tests/books_views.gd -- out=/tmp/books [still=.3] [id ...]
extends SceneTree

const OpenBook = preload("res://open_book.gd")
const Content = preload("res://content.gd")

func _initialize():
	run.call_deferred()

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	RenderingServer.set_default_clear_color(Color("4d5b43"))
	var out := "user://"
	var still := 1.0
	var wanted := []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		elif arg.begins_with("still="):
			still = float(arg.trim_prefix("still="))
		else:
			wanted.append(arg)
	DirAccess.make_dir_recursive_absolute(out)
	var screen = OpenBook.new()
	root.add_child(screen)
	await process_frame
	for id in wanted if wanted else Content.data("books").keys():
		screen.begin(id)
		var opening := 1
		while true:
			screen.set_process(false)
			screen.gone = still if opening>1 else 1.0
			screen.queue_redraw()
			for i in 2:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%s_%d.png" % [id,opening]))
			opening += 1
			screen.gone = 1.0
			if not screen.turn(1):
				break
		screen.finish()
	quit(0)
