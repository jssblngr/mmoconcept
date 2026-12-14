extends SceneTree

const DT := 1.0/60
const Encounter = preload("res://encounter.gd")

func _initialize():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	var world = scene.motion
	var fight = scene.fight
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
			for s in fight.spiders:
				trace.append_array(var_to_bytes([s.point,s.health,s.alert,s.cooldown,s.lunge]))
	var hash_context := HashingContext.new()
	hash_context.start(HashingContext.HASH_SHA256)
	hash_context.update(trace)
	# Captured from 1440734 with Godot 4.7.2 Linux x86_64.
	var digest := hash_context.finish().hex_encode()
	if digest != "e6c1ac2c4b845b6268650b8bad50ad52ae57fbc7ab49f61078433ea0e59e7203":
		printerr("Seeded trace changed: ",digest)
		quit(1)
		return
	print("Seeded replay matches 1440734")
	quit()
