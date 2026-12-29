extends Node3D

# A torch in somebody's hand (0.46): an ash stick bound with iron, its head
# wrapped in pitch and rag, and a living flame (world/pieces/flame.gd). Made in
# code like the ones in the village. It lies along -z, as the sword does, with
# the grip at the origin. The light it throws belongs to lamps.gd.

const Forge = preload("res://world/pieces/forge.gd")
const Flame = preload("res://world/pieces/flame.gd")
const Torch = preload("res://torch.gd")
const Soundscape = preload("res://audio/soundscape.gd")
const HEAD := .46          # from the grip to the top of the wrapping
static var _stick: ArrayMesh

var flame: MeshInstance3D
# What it gives (torch.gd): as last told, and as it shows, which follows slowly.
var told := 1.0
var gives := 1.0
# Whether it burns with the Sun's own fire (sunfire.gd): pale gold, taller, with more
# sparks, and it lights more. How far that has come over it follows as well.
var hers := false
var gold := 0.0
# Guttering: 1, and less for a moment when it all but goes out. The flame and its
# light (lamps.gd) dip together.
var flick := 1.0
var _time := randf()*20.0
var _dip := 0.0              # seconds of this one still to come
var _next := .4              # and until the next
var _voice: AudioStreamPlayer3D

# As it is when it is lit or first seen.
func start(gives_: float):
	told = Torch.plain(gives_)
	hers = gives_>=Torch.HERS
	gives = told
	gold = float(hers)
	set_process(told<1.0)

# As somebody else has to be told it.
func said() -> float:
	return Torch.told(told,hers)

func burn(gives_: float):
	if said()==gives_:
		return
	told = Torch.plain(gives_)
	hers = gives_>=Torch.HERS
	set_process(true)

func _process(dt):
	# Slowly down, and at once up: then it is another one, lit from this.
	gives = move_toward(gives,told,dt*(.04 if told<gives else 2.5))
	gold = move_toward(gold,float(hers),dt*1.4)
	_time += dt
	var guttering := Torch.guttering(told)
	if guttering:
		_dip -= dt
		_next -= dt
		if _next<=0:
			_dip = randf_range(.06,.22)
			_next = randf_range(.25,1.5)
		var goal := randf_range(.25,.5) if _dip>0 else .92+.08*sin(_time*31.0)
		flick = move_toward(flick,goal,dt*(9.0 if goal<flick else 4.0))
	else:
		flick = move_toward(flick,1.0,dt*4.0)
	flame.burn(flick)
	flame.sink(clampf((1.0-gives)/(1.0-Torch.LAST),0,1))
	flame.gild(gold)
	crackle(guttering)
	if told==1.0 and gives==1.0 and flick==1.0 and gold==float(hers):
		set_process(false)

func crackle(on: bool):
	if not on:
		if _voice:
			_voice.queue_free()
			_voice = null
		return
	if not _voice and Soundscape.audible():
		_voice = AudioStreamPlayer3D.new()
		_voice.stream = preload("res://making/forge/fire.ogg").duplicate()
		_voice.stream.loop = true
		_voice.unit_size = 3.0
		_voice.max_distance = 18.0
		_voice.pitch_scale = 1.5
		add_child(_voice)
		_voice.play()
	if _voice:
		# Louder where it dips.
		_voice.volume_db = lerpf(2.0,-9.0,flick)

# One that was all but gone leaves a thread of smoke where it was. Whoever puts out a
# good one leaves none.
func go_out(where: Node):
	if not Torch.guttering(told) or not flame or not flame.is_inside_tree() or not where:
		return
	var thread := Flame.new()
	thread.name = "Smoke"
	thread.tongues = 0
	thread.embers = 0
	thread.smoke = 10
	thread.bed = .22
	where.add_child(thread)
	thread.global_transform = Transform3D(Basis.IDENTITY,flame.global_position)
	thread.sink(1.0)
	thread.burn(1.0)
	var fading := thread.create_tween()
	fading.tween_interval(2.5)
	fading.tween_method(thread.burn,1.0,0.0,5.0)
	fading.tween_callback(thread.queue_free)

func _ready():
	if not _stick:
		_stick = build()
	var stick := MeshInstance3D.new()
	stick.name = "Stick"
	stick.mesh = _stick
	stick.layers = preload("res://lamps.gd").OWN
	add_child(stick)
	flame = Flame.new()
	flame.name = "_Flame"
	flame.bed = .15
	flame.tongues = 4
	flame.embers = 5
	flame.smoke = 2
	flame.position.z = -HEAD+.05
	add_child(flame)
	if gives<1.0 or gold>0:
		_process(0.0)

# Where the light is, in the world.
func light_point() -> Vector3:
	return flame.global_position+Vector3.UP*.22 if flame and is_inside_tree() else global_position

static func build() -> ArrayMesh:
	var forge = Forge.new(5)
	forge.stick(Vector3(0,0,.17),Vector3(0,0,-.07),.0155,.0165,Color("8a6040"),8)
	forge.stick(Vector3(0,0,-.07),Vector3(.004,.003,-HEAD+.14),.0165,.023,Color("8a6040"),8)
	forge.stick(Vector3(0,0,.185),Vector3(0,0,.15),.021,.021,Color("3a3836"),8)
	forge.stick(Vector3(.004,.003,-HEAD+.17),Vector3(.004,.003,-HEAD+.135),.030,.030,Color("3a3836"),8)
	# Rag wound round and round, darker where it has burned.
	var wraps := [["6b5238",.040],["4a382a",.047],["2f241d",.050],["211a16",.044]]
	for i in 4:
		var z := -HEAD+.14-.038*i
		forge.stick(Vector3(.004,.003,z),Vector3(.004,.003,z-.044),wraps[i][1],wraps[i][1]*.92,Color(wraps[i][0]),7)
	return forge.finish()
