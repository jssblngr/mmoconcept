extends Node3D

# SPOILERS. The kneeling company's fire (sunfire.gd), when it burns. How high it stands
# comes from the server or the solo game. Client only and only for show: its light is in
# lamps.gd, and the ring of stones it burns in is world/pieces/remains.gd.

const Sunfire = preload("res://sunfire.gd")
const Flame = preload("res://world/pieces/flame.gd")
const Soundscape = preload("res://audio/soundscape.gd")
const SEEN := 80.0

var high := 0.0               # as told
var glow := 0.0               # and as it shows
var flame: MeshInstance3D
var _voice: AudioStreamPlayer3D

func build(land):
	var at: Vector2 = Sunfire.hearth()
	position = Vector3(at.x,land.at(at.x,at.y).y,-at.y)
	flame = Flame.new()
	flame.name = "_Flame"
	flame.bed = .46
	flame.tongues = 6
	flame.embers = 14
	flame.smoke = 5
	flame.position.y = .07
	add_child(flame)
	flame.burn(0.0)
	flame.gild(.75)

func light_point() -> Vector3:
	return global_position+Vector3.UP*(.5+.6*glow)

func advance(point: Vector2,dt: float):
	if high<=0 and glow<=0:
		return
	var near := point.distance_to(Vector2(position.x,-position.z))<SEEN
	glow = move_toward(glow,high,dt*.5) if near else high
	flame.scale = Vector3.ONE*lerpf(.45,1.0,glow)
	flame.burn(glow)
	if glow>.1 and near:
		if not _voice and Soundscape.audible():
			_voice = AudioStreamPlayer3D.new()
			_voice.stream = preload("res://making/forge/fire.ogg").duplicate()
			_voice.stream.loop = true
			_voice.unit_size = 5.0
			_voice.max_distance = 34.0
			add_child(_voice)
			_voice.play()
		if _voice:
			_voice.volume_db = lerpf(-14.0,0.0,glow)
	elif _voice:
		_voice.queue_free()
		_voice = null
