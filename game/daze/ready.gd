extends Node

# Everything that the test of eyes that lie needs (daze.gd), made ready a little in each
# frame, so that nobody feels it: one file read at a time and on another thread, one part
# of a body made, one kind of paint drawn for the first time. A renderer only works a paint
# out when it first draws it, and all of them at once is most of a second. So each is
# drawn beforehand: on a figure two millimetres high, inside the traveller.
#
# coast.gd makes this when D is first pressed. Until then nothing of it is loaded. Whoever
# wants it sooner calls prepare() well before, and begin() when it is time. begin() without
# it prepares first and begins after. drop() lets go of what is held.

const Garb = preload("res://garb.gd")
const Painted = preload("res://painted.gd")
const Traveler = preload("res://traveler.gd")
const PARTS := ["res://daze/snag.gdshader","res://daze/screen.gdshader","res://daze/threads.gdshader","res://daze/feet.gdshader","res://daze/breath.gdshader","res://daze/daze.gd"]
# The friend's own look (coast.gd place_helper), and a stranger's.
const LOOKS := [{"body":"human_m","guise":[1,0,0,0,7,0,0,0,0,0],"cloth":{"outer":"4a4f58","under":"8a7b5e"}},
	{"body":"human_f","guise":[2,0,0,0,4,0,0,0,0,0],"cloth":{"outer":"4f5a44","under":"8a7b5e"}}]
const NOTHING := 1
const TINY := .002
const FAR := 13.0              # beyond the reach of a torch, where paints are worked out again

# What Shift+D goes through: what gives the false ones away, and how much of the
# swaying there is. 0 leaves the change of places and nothing that moves the view.
const KINDS := [["breath",1.0],["shadow",1.0],["breath",0.0],["shadow",0.0]]
const TOLD := {"breath":"the living have breath","shadow":"the false ones throw no shadow"}

var coast
var choice := 0
var wanted := false            # whether it is to begin as soon as it can
var next                       # daze.gd, made ready and not begun
var at_it := false
var steps: Array[Callable] = []
var unread := []
var reading := ""
var kept := {}                 # path -> what was read, held so that it is read once
var seen := {}                 # paints that have been drawn
# As in neighbors.gd: without a screen nothing is read on another thread.
var apart := DisplayServer.get_name()!="headless"

func _init():
	name = "DazeReady"

# Godot turns this on by itself for whoever has a _process.
func _ready():
	set_process(at_it)

# ---------------------------------------------------------------- the key

func key(other: bool):
	if other:
		choice = (choice+1)%KINDS.size()
	if coast.daze:
		if other:
			tell()
		else:
			coast.daze.clear()
	elif wanted and not other:
		wanted = false           # changed their mind before it began
	else:
		tell()
		begin()

func clue() -> String:
	return KINDS[choice][0]

func sway() -> float:
	return KINDS[choice][1]

func tell():
	coast.fight.log_event("Development · Dazed: %s, %s. Shift+D changes that, D clears it." % [TOLD[clue()],"swaying" if sway()>0 else "no swaying"])

# ---------------------------------------------------------------- making ready

func begin():
	wanted = true
	prepare()

func prepare():
	if next or at_it or coast.daze:
		return
	unread = []
	for path in PARTS+Garb.files(LOOKS[0])+Garb.files(LOOKS[1]):
		if not kept.has(path) and path not in unread:
			unread.append(path)
	steps = [make]
	at_it = true
	set_process(true)

func is_ready() -> bool:
	return next!=null and not at_it

func drop():
	settle()
	at_it = false
	set_process(false)
	unread.clear()
	steps.clear()
	wanted = false
	if next:
		next.free()
		next = null
	kept.clear()
	seen.clear()

func settle():
	if reading:
		ResourceLoader.load_threaded_get(reading)
		reading = ""

func _exit_tree():
	settle()

# One thing in a frame, and no more.
func _process(_dt: float):
	if reading:
		if ResourceLoader.load_threaded_get_status(reading)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		kept[reading] = ResourceLoader.load_threaded_get(reading)
		reading = ""
	while unread and ResourceLoader.has_cached(unread[0]):
		var known: String = unread.pop_front()
		kept[known] = load(known)
	if unread:
		var path: String = unread.pop_front()
		if apart and ResourceLoader.load_threaded_request(path)==OK:
			reading = path
		else:
			kept[path] = load(path)
	elif steps:
		# What turns out to have nothing to do takes no frame.
		while steps:
			var said = steps.pop_front().call()
			if not (said is int and said==NOTHING):
				break
	else:
		at_it = false
		set_process(false)
		if wanted:
			go()

func go():
	wanted = false
	if coast.net or coast.voyage or coast.fight.player.health<=0:
		return
	var d = next
	next = null
	coast.daze = d
	d.begin()

func make():
	next = kept["res://daze/daze.gd"].new()
	next.coast = coast
	next.given = self
	coast.add_child(next)
	next.build()
	for i in LOOKS.size():
		steps.append(body.bind(i))
		steps.append(clothe.bind(i))
	steps.append(try_all)

func body(i: int):
	var it := Traveler.new()
	it.play(LOOKS[i])
	it.bare = true
	it.visible = false
	next.add_child(it)
	next.others.append(it)

func clothe(i: int):
	next.others[i].bare = false
	next.others[i].colour_in()

# ---------------------------------------------------------------- the first time

# Every paint that can be lost grain by grain, once. Near a torch, throwing a shadow, and
# far from any light: each of the three is worked out by itself. What they are painted
# with otherwise is not needed here (daze.gd finish).
func try_all():
	for thing in next.sheets():
		steps.append(func(): thing.visible = true)
		steps.append(func(): thing.visible = false)
	for who in next.others+[next.trees[0]]:
		var pieces := []
		for piece in who.find_children("*","MeshInstance3D",true,false):
			if piece!=who.shade and piece.mesh and piece.visible:
				pieces.append(piece)
		steps.append(func():
			who.scale = Vector3.ONE*TINY
			who.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			who.shade.visible = false
			for p in pieces:
				p.visible = false
			who.visible = true)
		for piece in pieces:
			steps.append(next.thin.bind(piece))
			steps.append(try_piece.bind(who,piece))
		steps.append(func():
			who.visible = false
			who.scale = Vector3.ONE
			who.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
			who.shade.visible = true
			for p in pieces:
				p.visible = true)

func try_piece(who: Node3D,piece: MeshInstance3D) -> int:
	var fresh := false
	for i in piece.mesh.get_surface_count():
		var paint: Material = piece.get_active_material(i)
		if paint and not seen.has(kind(paint)):
			seen[kind(paint)] = true
			fresh = true
	if not fresh:
		return NOTHING
	var casts := piece.cast_shadow
	var there := [stand.bind(who,0.0,piece,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF),
		stand.bind(who,0.0,piece,GeometryInstance3D.SHADOW_CASTING_SETTING_ON),
		stand.bind(who,FAR,piece,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF),
		func():
			piece.visible = false
			piece.cast_shadow = casts]
	for i in there.size():
		steps.insert(i,there[i])
	return NOTHING

# Two materials with the same shader share what is worked out.
static func kind(paint: Material) -> String:
	if paint is ShaderMaterial:
		return str(paint.shader.get_rid()) if paint.shader else ""
	return str([paint.transparency,paint.cull_mode,paint.normal_enabled,paint.shading_mode,paint.emission_enabled,paint.vertex_color_use_as_albedo,paint.metallic_texture!=null,paint.roughness_texture!=null,paint.ao_enabled])

func stand(who: Node3D,off: float,piece: MeshInstance3D,casts: int):
	var at: Vector2 = coast.motion.point+Vector2(0,off).rotated(deg_to_rad(coast.turn()))
	who.position = Vector3(at.x,coast.motion.map.height(at,coast.motion.storey)+1.0,-at.y)
	piece.cast_shadow = casts
	piece.visible = true
