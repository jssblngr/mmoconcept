@tool
extends "res://world/prop.gd"

# A cresset torch (0.44): a rough post with an iron basket, or with On Wall
# ticked a bracket for a house wall, its back toward this node's -z. Built
# here as one coloured mesh. The fire is the Flame child; lamps.gd gives it
# its light, and lights it at dusk.

@export var on_wall := false:
	set(value):
		on_wall = value
		if is_inside_tree():
			fit()

const Forge = preload("res://world/pieces/forge.gd")
static var _made := {}
var forge

func automatic() -> Array:
	return [] if on_wall else [Vector3(0,0,.13)]

func _ready():
	fit()
	super()

func fit():
	var frame: MeshInstance3D = get_node_or_null("Frame")
	if not frame:
		return
	if not _made.has(on_wall):
		_made[on_wall] = bracket() if on_wall else post()
	frame.mesh = _made[on_wall]

const WOOD := Color("7a5236")
const IRON := Color("3a3836")
const PITCH := Color("2c2019")

func post() -> ArrayMesh:
	forge = Forge.new()
	forge.stick(Vector3(0,-.25,0),Vector3(.025,.95,.01),.085,.068,WOOD)
	forge.stick(Vector3(.025,.95,.01),Vector3(0,1.78,0),.068,.055,WOOD.lightened(.05))
	for y in [.42,1.62]:
		forge.stick(Vector3(.01,y,0),Vector3(.01,y+.055,0),.092-.02*y/1.6,.092-.02*y/1.6,IRON,8)
	# Three stones wedge the foot.
	for i in 4:
		var way := i*TAU/4+.5
		var at := Vector3(cos(way)*.14,.0,sin(way)*.14)
		forge.stick(at+Vector3(0,-.08,0),at+Vector3(.01,.075+.03*(i%2),0),.10,.055,Color("8f8a80"),5)
	basket(Vector3(0,1.76,0))
	return forge.finish()

func bracket() -> ArrayMesh:
	forge = Forge.new()
	forge.stick(Vector3(0,-.22,.0),Vector3(0,.20,.0),.055,.055,IRON,4)
	forge.stick(Vector3(0,-.12,.02),Vector3(0,-.02,.27),.024,.022,IRON,5)
	forge.stick(Vector3(0,.10,.02),Vector3(0,.06,.25),.02,.02,IRON,5)
	forge.stick(Vector3(0,-.34,.22),Vector3(0,.16,.30),.026,.04,WOOD)
	basket(Vector3(0,.14,.30),.72)
	return forge.finish()

# Six ribs open outward round a bundle of pitch-soaked wood.
func basket(at: Vector3,scale_:=1.0):
	for i in 6:
		var way := i*TAU/6
		var foot := Vector3(cos(way),0,sin(way))*.055*scale_
		var lip := Vector3(cos(way),0,sin(way))*.155*scale_+Vector3(0,.27*scale_,0)
		forge.stick(at+foot,at+lip,.014*scale_,.011*scale_,IRON,4)
		var next := Vector3(cos(way+TAU/6),0,sin(way+TAU/6))
		for ring in [[.095,.11],[.148,.25]]:
			forge.stick(at+Vector3(cos(way),0,sin(way))*ring[0]*scale_+Vector3(0,ring[1]*scale_,0),at+next*ring[0]*scale_+Vector3(0,ring[1]*scale_,0),.011*scale_,.011*scale_,IRON,4)
	for i in 5:
		var way := i*TAU/5+.3
		var lean := Vector3(cos(way),0,sin(way))*.05*scale_
		forge.stick(at+lean*.6+Vector3(0,.02,0),at-lean+Vector3(0,(.24+.03*(i%3))*scale_,0),.034*scale_,.026*scale_,PITCH.lerp(WOOD,.25*(i%2)),5)
