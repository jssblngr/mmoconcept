extends SceneTree

const Book = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
var failures := 0

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var b = scene.book
	var f = scene.fight
	var p = f.player
	b.collect("guard","Poise")
	check(not b.materials and not b.manage("Poise","train"),"Traveller refused")
	b.profession = "Fighter"
	b.collect("captain","Vanguard")
	b.collect("spring","Endurance")
	check(not b.materials,"prerequisite and wrong teacher")
	b.collect("guard","Footwork")
	b.collect("guard","Poise")
	b.collect("master","Fitness")
	b.collect("captain","Aim")
	check(not b.focus and b.materials.size()==3 and "Aim" not in b.materials,"capacity and no auto-study")
	scene.open_bag(true)
	var panel = scene.panel
	await process_frame
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(64,175)
	panel._gui_input(click)
	check(b.focus=="Footwork","ledger click")
	b.absorb(20)
	b.manage("Poise","train")
	check(b.percent("Poise")==0 and b.percent("Footwork")==50,"independent progress")
	b.absorb(40)
	b.manage("Footwork","train")
	check(b.percent(b.focus)==50 and p.capacity==106,"resume")
	if DisplayServer.get_name()!="headless":
		panel.queue_redraw()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/ledger.png")
	b.absorb(105)
	check(not b.focus and b.reserve==5 and b.level("Footwork")==2 and not b.manage("Footwork","train"),"exhaustion and overflow")
	b.collect("guard","Footwork")
	b.manage("Footwork","train")
	b.collect("guard","Footwork")
	check(b.lessons.Footwork==125 and b.materials.Footwork==4,"renew and no stacking")
	panel.queue_redraw()
	await process_frame
	click.position = Vector2(200,175)
	panel._gui_input(click)
	check("Footwork" in b.materials and panel.confirm=="Footwork","confirm before discarding")
	panel._gui_input(click)
	b.collect("guard","Footwork")
	check(b.lessons.Footwork==120 and not b.focus and b.reserve==0 and p.recovery>16,"only partial rank lost")
	for i in 2:
		b.collect("master","Fitness")
		b.manage("Fitness","train")
		b.absorb(120 if i==0 else 280)
	b.collect("master","Fitness")
	check(not b.manage("Fitness","train") and p.dodge>0 and p.bonus_hit>0 and p.miss<.08,"Fitness cap and benefits")
	b.manage("Fitness","remove")
	b.collect("captain","Vanguard")
	check(b.manage("Vanguard","train"),"permanent unlock")
	var h := Book.new()
	h.bind(Encounter.new())
	h.profession = "Healer"
	h.collect("hospice","Stewardship")
	h.manage("Stewardship","train")
	h.absorb(40)
	var q = h.fight.player
	check(is_equal_approx(q.spirit_max,102.8) and q.spirit_rate>4 and q.ally_speed>1 and q.vitality>101 and q.self_speed==1,"balanced care")
	h.collect("master","Renewal")
	h.manage("Renewal","train")
	h.absorb(41)
	q.health = 0
	h.fight.care.advance(q,60)
	check(q.health==0,"no passive raising")
	q.health = 50
	h.fight.care.advance(q,60)
	check(is_equal_approx(q.health,50.6) and q.spirit==q.spirit_max,"slow recovery")
	h.file = "user://ledger-%d.json"%Time.get_ticks_usec()
	var copy := Book.new()
	copy.bind(Encounter.new())
	check(h.save() and copy.restore(h.file) and copy.materials==h.materials and copy.lessons==h.lessons and copy.focus==h.focus and copy.fight.player.spirit>100,"ledger round trip")
	h.collect("hospice","Solace")
	h.manage("Solace","train")
	h.absorb(40)
	var before: float = q.health
	h.fight.care.mend_self(h.fight,1.0)
	check(is_equal_approx(q.health-before,3.24),"trained self care")
	p.health = 50
	h.fight.care.transfer(h.fight,f,1.0)
	check(is_equal_approx(p.health,55.08),"trained contact healing")
	var d = JSON.parse_string(FileAccess.get_file_as_string(h.file))
	d.materials.Renewal = 99.0
	check(not h.archive.valid(d,h.ITEMS,h.LESSONS),"reject counterfeit material")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(h.file))
	print("Training failures ",failures)
	quit(failures)
