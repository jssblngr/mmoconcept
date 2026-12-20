extends SceneTree

var failures := 0

func _initialize():
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func run():
	var studio = preload("res://character_studio.tscn").instantiate()
	root.add_child(studio)
	await process_frame
	check(studio.model.item_count==studio.studies.size()+studio.Wardrobe.BODIES.size(),"model list")
	for index in studio.model.item_count:
		studio.model.select(index)
		studio.choose_model(index)
		studio.reset_outfit()
		var actor = studio.actor
		print(studio.model.text)
		for slot in studio.slots:
			var field: OptionButton = studio.slots[slot]
			if field.disabled:
				continue
			for i in field.item_count:
				field.select(i)
				studio.dress()
				check(actor.skeleton.get_node("Outfit").mesh.get_surface_count()>0,"mesh "+field.text)
				if slot=="Mantle" and not studio.hood.disabled:
					studio.hood.button_pressed = true
					check(actor.hooded,"hood "+field.text)
					studio.hood.button_pressed = false
		for item in [studio.sword,studio.stone]:
			item.button_pressed = false
			item.button_pressed = true
		check(actor.stone_hand.visible,"stone restored")
		for i in studio.ACTIONS.size():
			studio.pose_at(i,.44)
			check(not studio.playing and studio.frame>0,"pose "+studio.clip.text)
			var before: int = studio.frame
			studio.step_frame(-1)
			check(studio.frame==before-1,"previous frame")
			studio.step_frame(1)
			check(studio.frame==before,"next frame")
			check(actor.arc_anchor().is_finite(),"posed hand")
		for title in ["Full","Face","Shoulders","Sword hand","Stone hand","Back","Game 18","Game 11"]:
			studio.view(title)
			studio.zoom(.08)
			check(studio.camera.transform.is_finite(),"camera "+title)
	studio.view("Shoulders")
	studio.pose_at(2,.4)
	studio.yaw = .6
	studio.zoom(.4)
	var span: float = studio.span
	studio.step_model(1)
	check(is_equal_approx(studio.yaw,.6) and is_equal_approx(studio.span,span),"camera retained")
	check(not studio.playing and studio.frame>0,"pose retained")
	print("Studio failures ",failures)
	quit(1 if failures else 0)
