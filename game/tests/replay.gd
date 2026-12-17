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
	# the same recording walks a slightly different line. The new values
	# were the same on two runs.
	var legacy := replay(scene.motion,3.1)
	var wider := replay(scene.motion,5.25)
	var current := replay(scene.motion)
	if legacy!="f42bb9be2afe96c7fdaac4d99390af2b6c76e7a242db1658bc933b7f32f41291" or current!="4810d280bf27121f2584f7aafad70d2234cd794f8d5ac38efc974301be25a6c1" or wider!="0ed3fdf073ec0e9d685959b57a4b921a7c4a12da69ba4b50073df77116b323d6":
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
	var pair: Array = Encounter.from_den(fight.spiders,"HoltNests","15_13")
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
