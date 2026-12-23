# Pictures of the forge (docs/crafting/forge.md): one bar from the fire to the
# trough, beaten by the careful smith of tests/making/smiths.gd, so every shape
# in them is one the rules made. Needs a display:
#   xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --rendering-driver opengl3 -s tests/forge_views.gd -- out=/tmp/pictures
# Name pictures to take only those. Not a pass/fail suite.
extends SceneTree

const Picture = preload("res://tests/making/picture.gd")
const Bench = preload("res://tests/making/bench.gd")
const Smiths = preload("res://tests/making/smiths.gd")
const Hands = preload("res://making/hands.gd")
const SPOT := Vector2(1496,3922.4)

func _initialize():
	run.call_deferred()

func run():
	var folder := "user://"
	var wanted := []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			folder = arg.trim_prefix("out=")+"/"
		else:
			wanted.append(arg)
	var moments := play()
	print(moments.keys())
	var picture = await Picture.open(self,folder)
	for name in moments:
		if wanted.is_empty() or name in wanted:
			var m: Dictionary = moments[name]
			var options := {"stand":m.stand,"mine":m.mine,"pose":m.pose,"words":m.words,"facing":m.facing,"hud":true,"zoom":18.0,"settle":80}
			options.merge(m.get("more",{}),true)
			if options.pose.is_empty():
				options.erase("pose")
			await picture.take(name,"yard_anvil",m.shown,options)
	# What only shows as it happens: a blow landing, and the quench.
	for name in ["forge_blow","forge_steam"]:
		if wanted.is_empty() or name in wanted:
			await happen(picture,name,moments["forge_4_eye" if name=="forge_blow" else "forge_5_quench"])
	await picture.close()
	quit()

func happen(picture,name: String,m: Dictionary):
	var shown: Array = m.shown.duplicate(true)
	var options := {"stand":m.stand,"mine":m.mine,"pose":["hammer",.12,1.0] if name=="forge_blow" else m.pose,"facing":m.facing,"zoom":18.0,"settle":70,"hour":21.0 if name=="forge_blow" else 14.0}
	if name=="forge_steam":
		shown[0] = 1
	await picture.take(name,"yard_anvil",shown,options)
	var view = picture.scene.stage.views.values()[0][0]
	shown[0] = m.shown[0]
	if name=="forge_blow":
		shown[6] += 1
		shown[7] = 45
		shown[8] = 100
		shown[9] = 1
	for i in (9 if name=="forge_blow" else 46):
		view.show_state(shown,m.mine,1.0/60)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(picture.folder+name+".jpg",.9)

# Play one bar on the bench and keep the moments worth looking at.
func play() -> Dictionary:
	# A bar without a seam, that came out well.
	var seeded := 0
	while seeded<60:
		seeded += 1
		var trial = Bench.new(seeded)
		if trial.work("yard_anvil").flaw.max()>0:
			continue
		var hand := Smiths.new("master",seeded,Hands.KINDS.forge.tuning)
		trial.player("Ann",SPOT,hand.act,0.0)
		var made = trial.work("yard_anvil")
		trial.run(70,func(): return made.state==2)
		if made.state==2 and made.nearness()>.86 and made.quench==2 and made.heats<=5:
			print("Bar ",seeded,": ",made.verdict," ",made.heats," heats")
			break
	var out := {}
	var bench = Bench.new(seeded)
	var smith = Smiths.new("master",seeded,Hands.KINDS.forge.tuning)
	var ann = bench.player("Ann",SPOT,smith.act,0.0)
	var w = bench.work("yard_anvil")
	var keep := func(name: String,more:={}):
		var hand = bench.making.people.Ann
		out[name] = {"shown":w.shown().duplicate(true),"mine":w.mine(hand),"pose":w.pose(hand),"words":w.says(hand),
			"stand":hand.point,"facing":hand.player.facing,"more":more}
	bench.run(.3)
	keep.call("forge_0_idle",{"mine":[],"pose":[],"words":"Work the iron"})
	bench.run(3.0)
	keep.call("forge_1_fire")
	bench.run(60,func(): return w.state==1)
	bench.run(.35)
	keep.call("forge_2_lifted")
	bench.run(60,func(): return w.blows>=3)
	bench.run(.35)
	keep.call("forge_3_drawn")
	bench.run(60,func(): return w.heats>=2 and w.state==1 and w.blows>=8)
	bench.run(.3)
	keep.call("forge_4_eye")
	keep.call("forge_4_night",{"hour":22.0})
	keep.call("forge_4_far",{"hour":22.0,"mine":[],"stand":Vector2(1491.5,3925.5),"facing":Vector2(1,-1)})
	keep.call("forge_4_north",{"view":0})
	bench.run(90,func(): return w.state==1 and smith.finishing)
	bench.run(.1)
	keep.call("forge_5_cherry")
	bench.run(60,func(): return w.state==2)
	bench.run(.1)
	keep.call("forge_5_quench",{"settle":38})
	bench.run(2.0)
	keep.call("forge_6_done",{"settle":130})
	return out
