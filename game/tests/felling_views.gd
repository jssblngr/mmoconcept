# Pictures of an ash from first cut to split log, taken from states a careful
# simulated player really came to. Needs a display:
#   xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --rendering-driver opengl3 -s tests/felling_views.gd -- out=/tmp/pictures [names]
# Not a pass/fail suite.
extends SceneTree

const Picture = preload("res://tests/making/picture.gd")
const Bench = preload("res://tests/making/bench.gd")
const Felling = preload("res://making/felling.gd")
const Fellers = preload("res://tests/making/fellers.gd")
var kept := {}

# The rest of the stand is in the picture too.
class Stand extends "res://tests/making/picture.gd":
	static func open(tree_: SceneTree,folder_:="user://"):
		var p = await Picture.open(tree_,folder_)
		var s := new()
		s.tree = p.tree
		s.scene = p.scene
		s.folder = p.folder
		return s

	func take(name: String,id: String,shown: Array,options:={}):
		var o: Dictionary = options.duplicate()
		var others: Array = o.get("others",[])
		await shoot(name,id,shown,o,others)

	func shoot(name: String,id: String,shown: Array,options: Dictionary,others: Array):
		var places: Array = scene.stage.places
		var find := func(which): return places.find_custom(func(p): return p.id==which)
		var place: int = find.call(id)
		var stand: Vector2 = options.stand
		scene.stage.clear()
		scene.motion.storey = 0
		scene.motion.point = stand
		scene.motion.velocity = Vector2.ZERO
		scene.motion.ensure_at(stand)
		scene.stream.update(stand,false)
		scene.zoom = options.get("zoom",18.0)
		scene.view_index = options.get("view",1)
		scene.clock.hour = options.get("hour",14.0)
		scene.clock.moon = 14.0
		scene.age = 60
		scene.hud.visible = options.get("hud",false)
		scene.dock.visible = options.get("hud",false)
		scene.fight.player.facing = options.facing
		scene.vista.update(stand,10.0)
		var people := [["",options.pose]] if options.has("pose") else []
		for i in 110:
			tick += 1
			if tick%Hands.EVERY==0:
				var head := Protocol.work_head(tick,place,options.has("pose"),options.get("words",""),Vector2.ZERO,options.get("mine",[]))
				head.append(1+others.size())
				head.append_array(Protocol.work_block(place,places[place].at,[[0,[]]],people,shown))
				for other in others:
					var k: int = find.call(other[0])
					head.append_array(Protocol.work_block(k,places[k].at,[[0,[]]],[],other[1]))
				head.append(Protocol.WHOLE)
				scene.stage.receive(Protocol.decode_work(head,scene.stage.spots))
			scene.present(Vector2.ZERO,1.0/60)
			scene.action.visible = scene.action.visible and options.get("hud",false)
			scene.hint.hide()
		for i in 3:
			await tree.process_frame
		await RenderingServer.frame_post_draw
		tree.root.get_texture().get_image().save_jpg(folder+name+".jpg",.88)
		print("%s  draws %d  primitives %d" % [name,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])

func _initialize():
	run.call_deferred()

func keep(name: String,w,p,extra:={}):
	if kept.has(name):
		return
	var hand = w.hands[0] if w.hands else null
	var others := []
	for o in w.works.values():
		if o!=w:
			others.append([o.id,o.shown()])
	kept[name] = [w.id,w.shown(),{"stand":p.fight.motion.point,"facing":p.fight.player.facing,"mine":w.mine(hand) if hand else [],"words":w.says(hand) if hand else "","others":others}.merged(extra,true)]
	if hand and w.pose(hand)[0]!="" and w.pose(hand).size()==3:
		kept[name][2]["pose"] = w.pose(hand)

func play(id: String,seeded: int,plan: String,note: Callable):
	var b = Bench.new(seeded)
	b.hour = 12.0
	var w = b.work(id)
	var f := Fellers.new(plan,id)
	var p = b.player("Ann",w.stand,f.mind)
	b.run(110,func():
		note.call(w,p)
		return w.state==Felling.SPLIT and w.clock>1)

func hung_up():
	var b = Bench.new(5)
	b.hour = 12.0
	var w = b.work("ash_left")
	var f := Fellers.new("careful","ash_left",(b.work("ash_right").at-w.at).normalized())
	f.fell_only = true
	var p = b.player("Ann",w.stand,f.mind)
	b.run(90,func():
		if w.state==Felling.HUNG and absf(w.roll)>.5:
			keep("8_hung",w,p)
			keep("8_hung_turned",w,p,{"view":0})
		return w.state==Felling.LYING)

func run():
	var folder := "user://"
	var only := []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			folder = arg.trim_prefix("out=")+"/"
		else:
			only.append(arg)
	play("ash_west",5,"careful",func(w,p):
		match w.state:
			Felling.STANDING:
				if w.hands: keep("1_look",w,p)
				if w.blows==5: keep("2_notch",w,p)
				if w.blows==5: keep("2_notch_near",w,p,{"zoom":11.0})
				if w.blows==5: keep("2_notch_night",w,p,{"hour":23.0})
				if w.alarm>=2: keep("3_back",w,p)
				if w.alarm>=2: keep("3_back_near",w,p,{"zoom":11.0})
				if w.alarm>=2: keep("3_back_night",w,p,{"hour":23.0})
				if w.alarm>=2: keep("3_back_turned",w,p,{"view":0})
			Felling.FALLING:
				if w.angle>.35: keep("4_going",w,p)
				if w.angle>.95: keep("4_falling",w,p)
				if w.angle>.95: keep("4_falling_night",w,p,{"hour":23.0})
			Felling.LYING:
				if w.clock>.2 and not w.opened: keep("5_down",w,p)
				if w.along>.5: keep("6_split",w,p)
				if w.along>.5: keep("6_split_near",w,p,{"zoom":11.0})
			Felling.SPLIT:
				keep("7_done",w,p)
	)
	hung_up()
	# Splitting behind the next tree.
	var c = Bench.new(3)
	c.hour = 12.0
	var log_ = c.work("ash_right")
	var g := Fellers.new("careful","ash_right",Vector2(-.45,.9).normalized())
	var h = c.player("Ann",log_.stand,g.mind)
	c.run(80,func():
		if log_.along>.6:
			var there: Dictionary = {"stand":log_.works["ash_east"].at+Vector2(-1.1,2.0),}
			keep("6_behind",log_,h,there)
		return log_.state==Felling.SPLIT)
	# With the front cut on the far side, and on the near one.
	for side in ["north","south"]:
		var b = Bench.new(8)
		b.hour = 12.0
		var w = b.work("ash_left")
		var f := Fellers.new("careful","ash_left",Vector2(0,1) if side=="north" else Vector2(0,-1))
		var p = b.player("Ann",w.stand,f.mind)
		b.run(40,func():
			if w.blows==6: keep("9_%s_front" % side,w,p)
			if w.alarm==2 and w.blows>8: keep("9_%s_back" % side,w,p)
			if w.alarm==2 and w.blows>8: keep("9_%s_back_night" % side,w,p,{"hour":23.0})
			return w.state==Felling.FALLING)
	var picture = await Stand.open(self,folder)
	for name in kept:
		if only.is_empty() or name in only:
			await picture.take(name,kept[name][0],kept[name][1],kept[name][2])
	await picture.close()
	quit()
