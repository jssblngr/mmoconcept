@tool
extends "res://world/marker.gd"

## A training target (0.57): a round of straw on two legs, drawn in play. Its
## painted face looks along the marker's blue (south) arrow, so turn that
## toward whoever will be shooting. Arrows from any side find the straw. Keep
## it within 9 m of the spot people shoot from: no bow reaches further.

const Forge = preload("res://world/pieces/forge.gd")
const GROUP := "targets"
const HEART := 1.12          # how high its middle is (archery.gd HEART)
const WIDE := .5             # and how far its straw goes to either side
const FOOT := .3             # how much ground it stands on
const SHAKE := .55           # seconds it trembles after an arrow
var shaken := 0.0
var straw: Node3D

func _init():
	tint = Color("e8c15a")

func _ready():
	super()
	build()

func caption() -> String:
	return "Training target"

func build():
	if get_node_or_null("_Target"):
		return
	# Made for each: kept in a static, they would hold on to every script when
	# the game closes.
	var made := {"legs":legs(),"butt":butt()}
	var holder := Node3D.new()
	holder.name = "_Target"
	for part in ["legs","butt"]:
		var piece := MeshInstance3D.new()
		piece.mesh = made[part]
		piece.visibility_range_end = 90.0
		piece.visibility_range_end_margin = 10.0
		holder.add_child(piece)
		if part=="butt":
			piece.position.y = HEART
			piece.rotation.x = -.10          # leaning back a little
			straw = piece
	add_child(holder)
	set_process(false)
	if not Engine.is_editor_hint():
		add_to_group(GROUP)
		# Markers hide in play; the target itself stays.
		visible = true
		for child in get_children():
			if child!=holder:
				child.visible = false

# An arrow has just gone into it.
func struck():
	shaken = SHAKE
	set_process(true)

func _process(dt: float):
	shaken = maxf(0,shaken-dt)
	var left := shaken/SHAKE
	straw.rotation = Vector3(-.10-.09*left*left*cos(shaken*34),.05*left*left*sin(shaken*41),0)
	if shaken<=0:
		set_process(false)

# Two legs in front and one behind, tied where they cross.
static func legs() -> ArrayMesh:
	var f := Forge.new(57)
	var wood := Color("8a6a45")
	for side in [-1,1]:
		f.stick(Vector3(.46*side,-.12,.10),Vector3(.10*side,1.78,-.10),.040,.032,f.shade(wood))
	f.stick(Vector3(0,-.12,-.72),Vector3(0,1.72,-.12),.038,.030,f.shade(wood))
	f.stick(Vector3(-.40,.55,.06),Vector3(.40,.55,.06),.030,.030,f.shade(wood))
	f.stick(Vector3(-.09,1.62,-.11),Vector3(.09,1.62,-.11),.058,.058,Color("cdb98d"),7)
	return f.finish()

# A thick round of coiled straw, with rings painted on its face (along +z).
static func butt() -> ArrayMesh:
	var f := Forge.new(58)
	var gold := Color("d9b763")
	var back := -.09
	var face := .09
	var sides := 22
	# The rim: three coils of straw, each a little rounded.
	for coil in 3:
		var z0 := lerpf(back,face,coil/3.0)
		var z1 := lerpf(back,face,(coil+1)/3.0)
		var zm := (z0+z1)*.5
		for i in sides:
			var a := around(i,sides)
			var b := around(i+1,sides)
			var tone := f.shade(gold,.20)
			f.plate(a*WIDE+Vector3(0,0,z0),b*WIDE+Vector3(0,0,z0),b*(WIDE+.025)+Vector3(0,0,zm),a*(WIDE+.025)+Vector3(0,0,zm),a+b,tone)
			f.plate(a*(WIDE+.025)+Vector3(0,0,zm),b*(WIDE+.025)+Vector3(0,0,zm),b*WIDE+Vector3(0,0,z1),a*WIDE+Vector3(0,0,z1),a+b,tone.darkened(.08))
	# Straw at the back, and the rings in front from the outside in.
	for band in [[0.0,WIDE,back,gold.darkened(.18),-1],[.40,WIDE,face,gold,1],[.27,.40,face,Color("efe6cf"),1],[.13,.27,face,Color("b8402f"),1],[0.0,.13,face,Color("f0c23f"),1]]:
		for i in sides:
			var a := around(i,sides)
			var b := around(i+1,sides)
			var z := Vector3(0,0,band[2])
			var out := Vector3(0,0,band[4])
			var tone := f.shade(band[3],.10)
			if band[0]>0:
				f.plate(a*band[0]+z,a*band[1]+z,b*band[1]+z,b*band[0]+z,out,tone)
			elif (a*band[1]).cross(b*band[1]).dot(out)>0:
				f.triangle(z,a*band[1]+z,b*band[1]+z,tone)
			else:
				f.triangle(z,b*band[1]+z,a*band[1]+z,tone)
	# Straw ends sticking out here and there.
	for i in 16:
		var a := around(i*7%sides,sides).rotated(Vector3.BACK,f.rng.randf()*.3)
		f.stick(a*(WIDE-.02)+Vector3(0,0,f.rng.randf_range(back,face)),a*(WIDE+f.rng.randf_range(.05,.11))+Vector3(0,f.rng.randf_range(-.03,.03),f.rng.randf_range(back,face)),.006,.003,gold.lightened(.15),3)
	return f.finish()

static func around(i: int,sides: int) -> Vector3:
	return Vector3(cos(i*TAU/sides),sin(i*TAU/sides),0)
