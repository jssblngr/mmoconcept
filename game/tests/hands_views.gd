# Pictures of the example post, and of how somebody holds a tool, to show how
# activities take theirs (docs/crafting/hands.md). Needs a display:
#   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 -s tests/hands_views.gd
# They go to user://, or to a folder named by out=. Not a pass/fail suite.
extends SceneTree

const Picture = preload("res://tests/making/picture.gd")
const Bench = preload("res://tests/making/bench.gd")
const Post = preload("res://tests/making/post.gd")

func _initialize():
	run.call_deferred()

func run():
	Bench.use({"post":Post.BLOCK})
	var folder := "user://"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			folder = arg.trim_prefix("out=")+"/"
	var picture = await Picture.open(self,folder)
	var stand := Vector2(1654.6,3939.4)
	await picture.take("hands_offered","near_post",[0,Vector2(.05,0),0.0,Vector2.RIGHT,0],{"stand":stand,"words":"Rock the post","hud":true})
	await picture.take("hands_low","near_post",[0,Vector2(.28,0),.8,Vector2.RIGHT,3],{"stand":stand,"pose":["pole",0.0,.8],"zoom":12.0})
	await picture.take("hands_high","near_post",[0,Vector2(-.28,0),.8,Vector2.RIGHT,3],{"stand":stand,"pose":["pole",1.0,.2],"zoom":12.0})
	await picture.take("hands_falling","near_post",[1,Vector2(2.6,1.2),1.0,Vector2(.9,.4),4],{"stand":stand,"pose":["pole",.6,.5],"view":0})
	await picture.take("hands_lying_night","near_post",[2,Vector2(3.6,1.6),1.0,Vector2(.9,.4),4],{"stand":stand,"hour":22.0})
	await picture.close()
	quit()
