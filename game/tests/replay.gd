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
	# 6abc73e6…3915. In 0.39 they changed again, for two reasons only:
	# the engaged creature is now recorded by its place in the traced pair
	# rather than in the whole roster (which grew from 12 to 91), and the
	# second bristleback sleeps until the traveller comes within 60 m, so
	# its first patrol pause starts later. With sleeping switched off the
	# 0.39 code gives exactly what the 0.39 parity commit (7defe26) gives
	# with the same recording: legacy and wider are unchanged by sleeping.
	# 0.41 changed all three on purpose: the land has relief and slopes
	# change the pace (motion.gd), for travellers and creatures alike, so
	# 0.42 changed all three on purpose: the world moved to The Penobay Reach
	# (Stage 1) with new relief, 192 m tiles, and the traced bristleback pair
	# in SouthEdgeBeasts (tile 8_15). Verified identical across two runs.
	# The bow trial changed only the last, on purpose: bristlebacks notice
	# from 8.5 m rather than 6 (docs/decisions.md). The same code with the
	# earlier creatures.json gives all three as they were.
	# 0.72 changed the last two, on purpose: bristlebacks notice from further off,
	# follow further, walk wider rounds and run. The same code with the numbers of
	# 0.71 (notice 8.5, wake_leash 12, give up 11, leash 14, rounds 5.4 and no
	# run_speed) gives all three as they were.
	var legacy := replay(scene.motion,3.1)
	var wider := replay(scene.motion,5.25)
	var current := replay(scene.motion)
	if legacy!="0b4384d00aaae15bfd5fdbf5a9f9c57dbcd1ab0b5d69e28db76924072921753c" or current!="f7a18360845a7707ea2cc12db407b60a3d71439a78bba0627dec6d09ce14c926" or wider!="df1895793d6febad7ef29271bcb2f30a0bb74d32f687acff7e6d59cb0f20231d":
		printerr("Seeded traces changed. Legacy ",legacy," wider ",wider," current ",current)
		quit(1)
		return
	print("Seeded replays match 1440734, wider pursuit and patrol")
	quit()

func replay(world,historical_radius:=0.0) -> String:
	world.point = world.START
	world.velocity = Vector2.ZERO
	var fight := Encounter.new(world)
	# The traced pair: the two bristlebacks of the Gloamholt nests den (tile
	# 15_13), as the old town's two spiders were. Found by the den's name so
	# that other dens can come and go.
	var pair: Array = Encounter.from_den(fight.spiders,"SouthEdgeBeasts","8_15")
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
				pair.find(fight.engaged),fight.player.health,fight.player.balance,
				fight.player.cooldown,fight.player.exhausted,fight.player.swing_direction,fight.rng.state]))
			for s in pair:
				trace.append_array(var_to_bytes([s.point,s.health,s.alert,s.cooldown,s.lunge]))
	var hash_context := HashingContext.new()
	hash_context.start(HashingContext.HASH_SHA256)
	hash_context.update(trace)
	return hash_context.finish().hex_encode()
