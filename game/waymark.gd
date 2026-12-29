extends "res://vellum.gd"

# The card of a signpost close by (0.55, world/pieces/fingerpost.gd). Its
# arrows are turned to the screen, so the way they point is the way to steer.

const Post = preload("res://world/pieces/fingerpost.gd")
const REACH := 9.0
const ROW := 25.0
const WIDE := 270.0
var coast
var sign_: Node3D
var showing := 0.0

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

static func spot(post: Node3D) -> Vector2:
	return Vector2(post.global_position.x,-post.global_position.z)

# The nearest signpost standing in the land about, or null.
func nearest(point: Vector2,within: float) -> Node3D:
	var best: Node3D
	for post in get_tree().get_nodes_in_group(Post.GROUP):
		var far := spot(post).distance_to(point)
		if far<within and post.is_visible_in_tree():
			best = post
			within = far
	return best

func advance(dt: float):
	var near: Node3D = nearest(coast.motion.point,REACH) if coast.motion.storey==0 else null
	var wanted: bool = near!=null and not coast.talk.visible and not coast.surveying and coast.fight.player.health>0
	if wanted:
		if sign_!=near:
			showing = 0.0
		sign_ = near
	if not is_instance_valid(sign_):
		sign_ = null
	showing = move_toward(showing,1.0 if wanted else 0.0,dt*5)
	visible = showing>0 and sign_!=null
	if visible:
		queue_redraw()

func _draw():
	if not sign_:
		return
	var arms := Post.read(sign_.arms)
	var tall := ROW*arms.size()+14
	var lines := 0
	if sign_.note:
		lines = ceili(measure(sign_.note,13)/(WIDE-30))
		tall += 17*lines+5
	var top: Vector2 = coast.camera.unproject_position(sign_.global_position+Vector3.UP*2.9*sign_.scale.y)
	var most := size.x-16-WIDE
	if coast.panel.visible:
		most = minf(most,coast.panel.position.x-(coast.panel.atlas.OVER if coast.panel.page=="map" else 0.0)-WIDE-12)
	elif coast.system.visible:
		most = minf(most,coast.system.position.x-WIDE-12)
	elif coast.dev.visible:
		most = minf(most,coast.dev.position.x-WIDE-12)
	var at := Vector2(clampf(top.x-WIDE*.5,16,maxf(16,most)),clampf(top.y-tall-8,100 if top.x<420 else 16,size.y-tall-150)).round()
	draw_set_transform(at)
	modulate.a = showing
	frame(Rect2(0,0,WIDE,tall),Color("152724ef"),Color("a98d58"))
	for i in arms.size():
		var arm: Dictionary = arms[i]
		var y := 8+ROW*i
		var tint := MUTED if arm.shut else GOLD
		pointer(Vector2(20,y+ROW*.5-1),on_screen(arm.turn),tint)
		snug(arm.words,Vector2(40,y+18),WIDE-40-86,15,MUTED if arm.shut else PAPER)
		var aside: String = "road shut" if arm.shut else "%d min" % arm.minutes if arm.minutes else "close by"
		words(aside,Vector2(WIDE-82,y+17),70,13,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	if lines:
		passage(sign_.note,Vector2(15,ROW*arms.size()+24),WIDE-30,13,MUTED)
	draw_set_transform(Vector2.ZERO)

# A heading in the world as a direction on the screen, looking down at PITCH.
func on_screen(turn: float) -> Vector2:
	var way: Vector2 = Post.heading(turn).rotated(-coast.camera.global_rotation.y)
	return Vector2(way.x,-way.y*sin(deg_to_rad(coast.motion.PITCH))).normalized()

func pointer(at: Vector2,way: Vector2,tint: Color):
	var side := way.orthogonal()
	draw_line(at-way*9,at+way*3,tint,2.5,true)
	draw_colored_polygon(PackedVector2Array([at+way*10,at+way*1+side*5.5,at+way*1-side*5.5]),tint)
