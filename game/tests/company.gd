# What a crowd costs a player's own game, apart from drawing: the real client, told
# by a world in the same process as a server would tell it.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/company.gd -- client
extends SceneTree

const DT := 1.0/60

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 5:
		await process_frame
	scene.set_physics_process(false)
	scene.set_process(false)
	var net = scene.net
	net.set_physics_process(false)
	net.set_process(false)
	net.cancel()
	net.on_packet(1,net.Protocol.message(net.Protocol.S_ENTERED,{"name":"Mara","motd":""}))
	var World = net.World
	var world = World.new(load("res://motion.gd").new(),"user://w")
	world.join("Mara",2)
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	for many in [0,12,49,99]:
		while world.people.size()<many+1:
			var i: int = world.people.size()
			var who := "Bot"+char(97+i/26)+char(97+i%26)
			world.join(who,i+2)
			var g = world.people[who]
			g.book.body = net.Protocol.BODIES[i%8]
			g.book.guise = load("res://guise.gd").chance(g.book.body,dice)
			g.fight.motion.point = g.fight.motion.resume(world.Encounter.Motion.START+Vector2.from_angle(i*2.4)*(2+1.1*sqrt(i)))
		var hear := []
		var step := []
		var show := []
		var worst := 0
		for t in 240:
			var n := 0
			for g in world.people.values():
				n += 1
				var walks: bool = n%2==0
				world.steer(g,g.sequence+1,Vector2.RIGHT.rotated(t*.03+n) if walks and n>1 else Vector2.ZERO,walks and n>1)
			world.step()
			var a := Time.get_ticks_usec()
			if world.tick%3==0:
				var board = world.board()
				var me = world.people.Mara
				var parts = world.picture(me,board)
				a = Time.get_ticks_usec()
				for b in world.introductions(me)+parts:
					net.on_packet(1,b)
				hear.append(Time.get_ticks_usec()-a)
				for g in world.people.values():
					g.fight.events.clear()
					g.changed = false
			var b0 := Time.get_ticks_usec()
			scene._physics_process(DT)
			net._physics_process(DT)
			var c := Time.get_ticks_usec()
			scene._process(DT)
			net._process(DT)
			var d := Time.get_ticks_usec()
			worst = maxi(worst,d-a)
			if t>=120:
				step.append(c-b0)
				show.append(d-c)
			await process_frame
		for list in [hear,step,show]:
			list.sort()
		print("%d others (%d made): hearing a round %.2f ms (worst %.1f), a step %.2f (95 in 100 under %.2f), a frame besides %.2f, worst step while they came %.1f" % [many,net.others.size(),hear[hear.size()/2]/1000.0,hear[-1]/1000.0,step[60]/1000.0,step[114]/1000.0,show[60]/1000.0,worst/1000.0])
	var made: bool = net.others.size()==99 and net.others.values().filter(func(o): return o.lively).size()==net.LIVELY
	print("Company %s" % ("ok" if made else "FAIL: not everybody is there, or not a dozen shown in full"))
	quit(0 if made else 1)
