extends SceneTree

const DT := 1.0/60
const Encounter = preload("res://encounter.gd")

func _initialize():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	# The old 1440734 trace isolates changes to contact, movement and bite timing.
	var legacy := replay(scene.motion,3.1)
	var wider := replay(scene.motion,5.25)
	var current := replay(scene.motion)
	if legacy!="e6c1ac2c4b845b6268650b8bad50ad52ae57fbc7ab49f61078433ea0e59e7203" or current!="59ac5777a904587a6851532e608b8859e32de041a1e5785c0e2f0f969144d7ac" or wider!="6abc73e60991b9f53cc50cfac8fdc59ebbe855004a7bd2a75fbd6379bb8d3915":
		printerr("Seeded traces changed. Legacy ",legacy," wider ",wider," current ",current)
		quit(1)
		return
	print("Seeded replays match 1440734, wider pursuit and patrol")
	quit()

func replay(world,historical_radius:=0.0) -> String:
	world.point = world.START
	world.velocity = Vector2.ZERO
	var fight := Encounter.new(world)
	# Isolate the two historical contact traces from the new idle behavior.
	if historical_radius:
		for s in fight.spiders.slice(0,2):
			s.definition = s.definition.duplicate()
			s.definition.erase("patrol_speed")
			s.definition.aggro_radius = historical_radius
	fight.rng.seed = 123
	var trace := PackedByteArray()
	# Walk up the road, press east, drift, coast, brake and withdraw.
	var legs := [[Vector2.DOWN,true,119],[Vector2.RIGHT,true,90],
			[Vector2.RIGHT.rotated(.18),true,220],[Vector2.ZERO,false,18],
			[Vector2.ZERO,true,40],[Vector2.LEFT,true,130]]
	for index in legs.size():
		var leg: Array = legs[index]
		# Start the contact portion squarely against the first spider.
		if index == 1:
			world.point = fight.spiders[0].home - Vector2.RIGHT*Encounter.CONTACT
			world.velocity = Vector2.ZERO
		for i in leg[2]:
			fight.step(leg[0],leg[1],DT)
			trace.append_array(var_to_bytes([world.point,world.velocity,
				fight.spiders.find(fight.engaged),fight.player.health,fight.player.balance,
				fight.player.cooldown,fight.player.exhausted,fight.player.swing_direction,fight.rng.state]))
			for s in fight.spiders.slice(0,2):
				trace.append_array(var_to_bytes([s.point,s.health,s.alert,s.cooldown,s.lunge]))
	var hash_context := HashingContext.new()
	hash_context.start(HashingContext.HASH_SHA256)
	hash_context.update(trace)
	return hash_context.finish().hex_encode()
