extends Node

# Makes what lives in the Blackspruce ready before anybody meets it, one small
# thing in a frame, so that the first of them doesn't stutter (as daze/ready.gd
# does). The model is read on another thread. Then one is drawn, two millimetres
# high, near the traveller and beyond any torch, with a shadow and without: a
# renderer works each of those out when it first draws it.
#
# begin() does it once in a run of the game and calls then() when all is done.

const MODEL := "res://art/fauna/grafted.glb"
const TINY := .002
const FAR := 13.0
static var done := false
static var kept             # the model, held so that it is read once

class Still:
	var point := Vector2.ZERO
	var facing := Vector2(0,1)
	var definition := {"shape":"grafted","id":"","tint":Color.WHITE,"scale":TINY,"habit":""}
	var health := 1
	var dead_time := 0.0
	var flash := 0.0
	var lunge := 0.0
	var clock := 0.0
	var alert := false
	var pose := 0

var coast
var then := Callable()
var beast
var still := Still.new()
var frame := -1
var asked := false

func begin(scene,after: Callable):
	coast = scene
	then = after
	if done:
		finish()
		return
	# Without a screen nothing is read on another thread (neighbors.gd).
	asked = DisplayServer.get_name()!="headless" and ResourceLoader.load_threaded_request(MODEL)==OK

func _process(dt: float):
	if done:
		return
	if frame<0:
		if asked and ResourceLoader.load_threaded_get_status(MODEL)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		kept = ResourceLoader.load_threaded_get(MODEL) if asked else load(MODEL)
		asked = false
		frame = 0
	elif frame==0:
		beast = load("res://beast.gd").new()
		beast.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		beast.build(still.definition)
		coast.add_child(beast)
		frame = 1
	elif frame<=6:
		# The body, near and far, then the thread by itself.
		beast.skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if frame%2 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		still.point = coast.motion.point+Vector2(0,FAR if frame in [3,4,6] else 0.0).rotated(deg_to_rad(coast.turn()))
		beast.show_state(still,coast.land,dt)
		beast.position.y += 1.0
		beast.skin.visible = frame<5
		beast.puppet.thread.visible = frame>4
		frame += 1
	else:
		beast.free()
		beast = null
		done = true
		finish()

func finish():
	set_process(false)
	if then.is_valid():
		then.call()

func _exit_tree():
	if asked:
		ResourceLoader.load_threaded_get(MODEL)
	if beast:
		beast.queue_free()
