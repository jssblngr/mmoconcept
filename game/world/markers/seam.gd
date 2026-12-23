@tool
extends "res://world/marker.gd"

## A way down, or back up (0.49): a line across a tunnel, width metres wide.
## A traveller who walks over it in the direction of the marker's arrow (north
## when unturned) comes out at the seam it leads to, still walking, and by
## walking back over that one returns here. The two are the same doorway seen
## from its two sides, so they must be equally wide and turned opposite ways.
## Near one, each floor is drawn where the other leaves off, so the tunnel is
## seen to go on (world/doorway.gd, 0.54). Keep it straight, level and equally
## wide for eight metres on either side of the line, and dig on beyond it, or
## the walls will not meet. No creature ever crosses, so a seam is a way to
## safety.

## The name of the seam marker this one leads to, on whichever tile it is.
@export var to := "":
	set(value):
		to = value
		show_marker()
@export_range(1.0,12.0) var width := 5.0:
	set(value):
		width = value
		show_marker()

func _init():
	tint = Color("3a2a5c")

func caption() -> String:
	return "Seam · to %s" % (to if to else "?")

func show_marker():
	super()
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	var look := get_node_or_null("_Look")
	if not look:
		return
	for part in [[Vector3(width,.08,.3),Vector3(0,.1,0)],[Vector3(.3,.08,2.0),Vector3(0,.1,-1.0)],[Vector3(.9,.08,.3),Vector3(0,.1,-2.0)]]:
		var strip := MeshInstance3D.new()
		strip.mesh = BoxMesh.new()
		strip.mesh.size = part[0]
		strip.position = part[1]
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(tint,.7)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		strip.material_override = mat
		look.add_child(strip)
