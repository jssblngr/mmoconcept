extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var s = load("res://coast.tscn").instantiate()
	root.add_child(s)
	s.set_physics_process(false)
	s.survey(true)
	for shot in [["clifftop",20,-69,25],["ruin",51,-82,19],["fork",35,-29,22],["arrival",35,-153,22],["rats",57,22,9],["fields",141,-189,19]]:
		s.motion.point = Vector2(shot[1],shot[2])
		s.zoom = shot[3]
		s.present(Vector2.ZERO,0)
		for i in 3:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("user://"+shot[0]+".jpg",.92)
		print(shot[0])
	quit()
