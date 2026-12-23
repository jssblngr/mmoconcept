extends RefCounted

# Distance for the grown trees (tools/flora). Each model carries two meshes:
# Near, with every spray, and Far, a tenth of the triangles. Close by the Far
# one also stands in for the tree in the sun's shadow map, where nobody could
# tell them apart, so a wood casts its shade for little.

const NEAR := 62.0
const FAR := 260.0

static func dress(prop: Node3D):
	if DisplayServer.get_name()=="headless" or prop.has_node("_Shade"):
		return
	var near: MeshInstance3D = prop.find_child("Near",true,false)
	var far: MeshInstance3D = prop.find_child("Far",true,false)
	if not near or not far:
		return
	near.visibility_range_end = NEAR
	near.visibility_range_end_margin = 3.0
	near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far.visibility_range_begin = NEAR
	far.visibility_range_begin_margin = 3.0
	far.visibility_range_end = FAR
	far.visibility_range_end_margin = 10.0
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shade := MeshInstance3D.new()
	shade.name = "_Shade"
	shade.mesh = far.mesh
	shade.material_override = far.material_override
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shade.visibility_range_end = NEAR+12.0
	far.get_parent().add_child(shade)
	shade.transform = far.transform
