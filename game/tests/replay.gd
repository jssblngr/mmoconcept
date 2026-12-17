extends SceneTree

const DT := 1.0/60
const Encounter = preload("res://encounter.gd")

func _initialize():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	# The old 1440734 trace isolates changes to contact, movement and bite timing.
	# The digests changed once, in 0.38c, because the world itself changed
	# (docs/playtesting.md): with the old map still present the 0.38c code
	# gave the old three exactly, e6c1ac2c…7203, 59ac5777…d7ac and
	# 6abc73e6…3915.
	var legacy := replay(scene.motion,3.1)
	var wider := replay(scene.motion,5.25)
	var current := replay(scene.motion)
	if legacy!="18d1c6e19b8e04118dafa3f4f71ecb1e17cb1bada5d1ba5f61ca2cb6f0904c65" or current!="8b0356c196a99b809240b0d66d343eafa9e6c81da5aa9c3f61007c2bdefe1204" or wider!="5770ccb7cfbee147f33eecea607033ee241366deda423c79c9a7e4dbd7173404":
		printerr("Seeded traces changed. Legacy ",legacy," wider ",wider," current ",current)
		quit(1)
		return
	print("Seeded replays match 1440734, wider pursuit and patrol")
	quit()

func replay(world,historical_radius:=0.0) -> String:
	world.point = world.START
	world.velocity = Vector2.ZERO
	var fight := Encounter.new(world)
	# The traced pair: the first two bristlebacks sharing a den (in the west
	# region, the Gloamholt nests), as the old town's two spiders were.
	var pair := []
	for a in fight.spiders:
		for b in fight.spiders:
			if pair.is_empty() and a!=b and a.habitat.distance_to(b.habitat)<10:
				pair = [a,b]
	# The second stands 8.5 m north-west of the first, so the withdrawal
	# passes it between the historical and the wider radius: the wider trace
	# includes a pursuit, as the old town's did.
	var second: Vector2 = world.resume(pair[0].home+Vector2(-7.2,4.5))
	pair[1].home = second
	pair[1].den = second
	pair[1].habitat = second
	pair[1].point = second
	pair[1].reset_patrol()
	# Isolate the two historical contact traces from the new idle behavior.
	if historical_radius:
		for s in pair:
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
			world.point = pair[0].home - Vector2.RIGHT*Encounter.CONTACT
			world.velocity = Vector2.ZERO
		for i in leg[2]:
			fight.step(leg[0],leg[1],DT)
			trace.append_array(var_to_bytes([world.point,world.velocity,
				fight.spiders.find(fight.engaged),fight.player.health,fight.player.balance,
				fight.player.cooldown,fight.player.exhausted,fight.player.swing_direction,fight.rng.state]))
			for s in pair:
				trace.append_array(var_to_bytes([s.point,s.health,s.alert,s.cooldown,s.lunge]))
	var hash_context := HashingContext.new()
	hash_context.start(HashingContext.HASH_SHA256)
	hash_context.update(trace)
	return hash_context.finish().hex_encode()
