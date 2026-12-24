# Hairstyles for the painted travellers and crests for the Thoom.
#
# Style 0 is the figure exactly as painted: nothing here is loaded for it. Every
# other style takes the bald figure (the painted one with a clean skull under its
# hair) and hangs one piece on its skeleton. Files load when a style is worn and
# are released with it. Made by tools/looks/hair*.py; see docs/art/looks/hair.
extends RefCounted

const FOLDER := "res://art/painted/"
const PIECES := "res://art/painted/hair/"
const SCALP := Color(0,0,1)      # The scalp's mask: all skin.

# Append only: the number is what is saved.
const STYLES := {
	1: {"title": "Cropped", "length": "short", "bodies": ["human_m"]},
	2: {"title": "Tousled", "length": "short", "bodies": []},
	3: {"title": "Swept back", "length": "short", "bodies": ["human_m"]},
	4: {"title": "Shaved sides", "length": "short", "bodies": ["human_m"]},
	5: {"title": "Bob", "length": "medium", "bodies": []},
	6: {"title": "Loose waves", "length": "medium", "bodies": ["human_m"]},
	7: {"title": "Long and loose", "length": "long", "bodies": ["human_m"]},
	8: {"title": "Tied tail", "length": "long", "bodies": ["human_m"]},
	9: {"title": "Topknot", "length": "medium", "bodies": []},
	10: {"title": "Tight coils", "length": "medium", "bodies": ["human_m"]},
	11: {"title": "Locs", "length": "long", "bodies": ["human_m"]},
	12: {"title": "Plait crown", "length": "long", "bodies": []},
	13: {"title": "Two plaits", "length": "long", "bodies": []},
	14: {"title": "Cornrows", "length": "long", "bodies": ["human_m"]},
}

# The styles a body can choose, in the order to offer them. 0 is always first.
static func styles(body: String) -> Array:
	var out := [0]
	for id in STYLES:
		if body in STYLES[id].bodies:
			out.append(id)
	return out

# What a saved choice means on this body: itself, or 0 where it is not offered.
static func fitting(body: String, style: int) -> int:
	return style if STYLES.has(style) and body in STYLES[style].bodies else 0

# The figure with its hair off. mesh and skin replace those of its Outfit. The
# mesh has two surfaces: the painted figure with its own pictures, and the scalp
# and ears, which are skin all over (mask SCALP) and have no relief.
static func bald(body: String) -> Dictionary:
	var source: Node3D = load(PIECES+body+"_bald.glb").instantiate()
	var outfit: MeshInstance3D = source.find_child("Outfit",true,false)
	var out := {"mesh": outfit.mesh, "skin": outfit.skin, "scalp": PIECES+body+"_scalp.jpg"}
	source.free()
	return out

# The hair itself, ready to hang under the figure's Skeleton3D.
static func piece(body: String, style: int, color: Color) -> MeshInstance3D:
	var source: Node3D = load(PIECES+"%s_%d.glb"%[body,style]).instantiate()
	var found: MeshInstance3D = source.find_children("*","MeshInstance3D",true,false)[0]
	var hair := MeshInstance3D.new()
	hair.name = "Hair"
	hair.mesh = found.mesh
	hair.skin = found.skin
	source.free()
	var paint := ShaderMaterial.new()
	paint.shader = load(PIECES+"hair.gdshader")
	paint.set_shader_parameter("sheet",load(PIECES+"locks.png"))
	paint.set_shader_parameter("tint",color)
	hair.set_surface_override_material(0,paint)
	hair.skeleton = NodePath("..")
	return hair

# Under a raised hood or a helm the hair draws in close and the length goes inside
# the collar, as the painted hair does.
static func tuck(rig: Skeleton3D, away: bool):
	var hair: MeshInstance3D = rig.get_node_or_null("Hair")
	if hair:
		hair.set_blend_shape_value(0,1.0 if away else 0.0)

# Loose ends lag behind the head, once a frame after the clip is sampled. travel is
# the step taken in the world, as drape_cloth.gd has it. One spring for the whole
# head of hair: every strand feels as much of it as its freedom in the mesh.
const STIFF := 95.0
const DAMP := 9.0
const REACH := 0.055

static func move(rig: Skeleton3D, travel: Vector2, yaw: float, dt: float):
	var hair: MeshInstance3D = rig.get_node_or_null("Hair")
	if hair==null:
		return
	var was: Dictionary = hair.get_meta("motion",{})
	var at := rig.get_bone_global_pose(rig.find_bone("Head"))*Vector3(0,.05,.08)
	if was.is_empty() or dt<=0. or dt>.16 or travel.length()>dt*12. or hair.get_blend_shape_value(0)>.5:
		hair.set_meta("motion",{"at": at, "yaw": yaw, "speed": Vector3.ZERO, "off": Vector3.ZERO, "rate": Vector3.ZERO})
		hair.set_instance_shader_parameter("swing",Vector3.ZERO)
		return
	var turn := clampf(angle_difference(was.yaw,yaw)/dt,-7.,7.)
	var speed: Vector3 = Vector3(travel.x,0,-travel.y).rotated(Vector3.UP,-yaw)/dt+(at-was.at)/dt+Vector3(at.z,0,-at.x)*turn
	speed = was.speed.lerp(speed,1.-exp(-dt*24.))
	var pull: Vector3 = (((speed-was.speed)/dt).limit_length(22.)*.55+speed*1.1)*Vector3(1,.35,1)
	var off: Vector3 = was.off
	var rate: Vector3 = was.rate
	var steps := ceili(dt*120.)
	for i in steps:
		rate += (-pull-off*STIFF-rate*DAMP)*(dt/steps)
		off = (off+rate*(dt/steps)).limit_length(REACH)
	# It may fly back, and barely forward into the face or down into the neck.
	off.z = maxf(off.z,-.012)
	hair.set_meta("motion",{"at": at, "yaw": yaw, "speed": speed, "off": off, "rate": rate})
	hair.set_instance_shader_parameter("swing",off)
