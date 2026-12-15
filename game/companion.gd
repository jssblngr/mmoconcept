extends "res://traveler.gd"

var state = preload("res://player.gd").new()
var point: Vector2
var samples := []
var cursor := 0.0
var tag := Label3D.new()
var clothing := []
var streak: Node3D

func setup(who,row):
	point = row[0]
	rotation.y = -atan2(row[2].x,row[2].y)
	dye(who)
	add_child(tag)
	tag.text = who
	tag.position.y = 2.15
	tag.font_size = 38
	tag.pixel_size = .009
	tag.modulate = Color("ffe5ac")
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.hide()

func receive(row,tick):
	if samples.is_empty() or point.distance_to(row[0])>3:
		samples.clear()
		cursor = tick-5
		point = row[0]
	samples.append([tick,row])
	if samples.size()>10:
		samples.pop_front()

func animate(coast,dt):
	var last: int = samples.back()[0]
	cursor = clampf(cursor+dt*60,last-9,last)
	while samples.size()>1 and samples[1][0]<=cursor:
		samples.pop_front()
	var row = samples[0][1]
	var before := point
	point = row[0]
	var elapsed: float = maxf(0,cursor-samples[0][0])
	if samples.size()>1:
		point = point.lerp(samples[1][1][0],elapsed/(samples[1][0]-samples[0][0]))
	visible = point.distance_to(coast.motion.point)<35
	if not visible:
		return
	position = coast.land.at(point.x,point.y)
	preload("res://prediction.gd").pose(state,row)
	state.cooldown = maxf(0,state.cooldown-elapsed/60)
	if clothing!=[row[9],row[10]]:
		clothing = [row[9],row[10]]
		dress(row[9],row[10])
	if fallen and state.health>0:
		pose(Vector2.ZERO,0,state)
	pose(point-before,dt,state)
	if not streak and state.cooldown>.55:
		streak = coast.streak.duplicate()
		add_child(streak)
	if streak:
		show_arc(streak,state)
	if point==before and state.cooldown<.55 and state.health>0:
		rotation.y = lerp_angle(rotation.y,-atan2(state.facing.x,state.facing.y),.25)
	var screen = coast.camera.unproject_position(position+Vector3.UP)
	tag.visible = screen.distance_to(get_viewport().get_mouse_position())<44
