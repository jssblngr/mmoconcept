extends Node3D

# A torch in somebody's hand (0.46): an ash stick bound with iron, its head
# wrapped in pitch and rag, and a living flame (world/pieces/flame.gd). Made in
# code like the ones in the village. It lies along -z, as the sword does, with
# the grip at the origin. The light it throws belongs to lamps.gd.

const Forge = preload("res://world/pieces/forge.gd")
const Flame = preload("res://world/pieces/flame.gd")
const HEAD := .46          # from the grip to the top of the wrapping
static var _stick: ArrayMesh

var flame: MeshInstance3D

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
