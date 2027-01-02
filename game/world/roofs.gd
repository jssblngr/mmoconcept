extends RefCounted

# What stands under a roof stays dry (0.59.2). Each box is a piece of a prop
# where neither rain nor snow comes: under a tent, an awning, a porch, or
# inside a house. The bake turns them into world places (a tile's "roofs"), so
# the server and every client agree on them:
#   - a torch there does not go out, no snow lies there to wade through, and
#     nobody leaves prints or a path (motion.gd open_sky, snowed)
#   - nothing falls through, the ground is bare and dry, and what stands on it
#     carries no snow (art/roofed.gdshaderinc)
#
# A box is [x, z, half width, half length, top] in the prop's own metres, before
# it is placed: x east and z south as in the editor, top the height below which
# it is dry. Keep the top under the roof itself, or its own snow goes as well.
# A slope takes two or three boxes, lower toward the eaves.
#
# tests/roofs.gd fails when a prop with room to stand under it is in neither
# list. Caves work their own out from what is dug (pieces/cave.gd dry_boxes).
const BOXES := {
	"village/tent_a":[[0,0,.98,1.1,.2],[0,0,.70,1.1,.6],[0,0,.35,1.1,1.25]],
	"village/tent_b":[[0,0,1.28,1.0,.6]],
	"village/market_stall":[[0,0,1.2,1.2,1.9]],
	"village/archery_range":[[0,-1.4,3.1,1.25,1.7]],
	"buildings/shrine_gazebo":[[0,0,1.25,1.5,1.8]],
	"buildings/tavern":[[0,0,3.1,2.85,5.0],[0,0,2.95,4.35,1.75]],
	"buildings/bunkhouse":[[0,0,3.3,1.5,3.0],[0,0,3.3,2.9,1.9]],
	"buildings/schoolhouse":[[0,0,5.5,2.2,3.9],[0,0,5.5,4.1,2.6],[0,4.95,1.55,.8,2.2]],
	"buildings/mayors_house":[[0,0,6.1,7.1,9.0],[0,7.85,2.35,.95,2.4]],
	"buildings/sawmill":[[1.3,0,1.1,2.9,2.9]],
	"buildings/lumber_mill":[[.2,0,8.1,3.9,3.3]],
	"buildings/smithy":[[-1.9,.1,.95,1.45,2.3]],
	"buildings/blockhouse":[[0,0,4.0,4.0,2.7]],
	"buildings/gaol":[[0,0,9.85,5.05,2.1]],
	"buildings/thatched_cottage":[[5.4,-.2,1.3,2.1,1.7]],
	"buildings/watchtower":[[0,0,1.4,1.4,3.6]],
	"upper/leanto":[[0,-.35,2.6,.95,1.5]],
	"refuge/overdue":[[0,0,6.25,2.55,1.95]],
	"refuge/boat_shed":[[0,0,3.1,2.1,2.0]],
	"refuge/heap":[[0,-.4,1.9,1.05,1.7]],
	"refuge/cabin_2":[[0,2.3,2.7,.75,1.2]],
	# Round, so three boxes across each other, up to the boards of the gallery.
	"buildings/lighthouse":[[0,0,5.5,2.3,22.6],[0,0,4.2,4.2,22.6],[0,0,2.3,5.5,22.6]],
}
# Room overhead, but only a strip along the eaves, a beam, a gateway, or leaves,
# which let the rain through like those of any tree.
const OPEN := ["buildings/cottage_a","buildings/cottage_b","buildings/stilt_hut","buildings/stockade_gate","buildings/turf_house",
	"coastal/log_landing","coastal/pier_section","refuge/cabin_1","refuge/cabin_3","refuge/cabin_4","refuge/cabin_5","refuge/cabin_6","refuge/cabin_7","refuge/gate","refuge/pool","refuge/shawl","ruins/arch","shrine/whole","upper/pine_bent_a","upper/pine_bent_b","upper/pine_bent_c","walls/stockade"]
const MOST := 24             # to a tile, and round a traveller (art/roofed.gdshaderinc)

static func id(path: String) -> String:
	return path.trim_prefix("res://props/").get_basename()

static func boxes(path: String,node: Node=null) -> Array:
	if BOXES.has(id(path)):
		return BOXES[id(path)]
	return node.dry_boxes() if node and node.has_method("dry_boxes") else []

# As the bake writes them: [east, north, its width axis (east, north), half
# width, half length, the height it is dry below]. t is in tile space.
static func placed(given: Array,t: Transform3D,corner: Vector2) -> Array:
	var out := []
	for b in given:
		var at: Vector3 = t*Vector3(b[0],b[4],b[1])
		var across := Basis(Vector3.UP,b[5] if b.size()>5 else 0.0)*Vector3.RIGHT
		var x := t.basis*across
		var wide := Vector2(x.x,-x.z)
		var way := wide.normalized()
		out.append([corner.x+at.x,corner.y-at.z,way.x,way.y,b[2]*wide.length(),b[3]*wide.length(),at.y].map(func(v): return snappedf(v,.001)))
	return out

static func over(given: Array,p: Vector2) -> bool:
	for b in given:
		var by := p-Vector2(b[0],b[1])
		if absf(by.x*b[2]+by.y*b[3])<=b[4] and absf(by.y*b[2]-by.x*b[3])<=b[5]:
			return true
	return false

# Tell a material that includes roofed.gdshaderinc about them.
static func tell(look: ShaderMaterial,given: Array):
	var at := PackedVector4Array()
	var way := PackedVector4Array()
	at.resize(MOST)
	way.resize(MOST)
	var n := mini(given.size(),MOST)
	for i in n:
		var b: Array = given[i]
		at[i] = Vector4(b[0],-b[1],b[4],b[5])
		way[i] = Vector4(b[2],-b[3],b[6],0)
	look.set_shader_parameter("roof_at",at)
	look.set_shader_parameter("roof_way",way)
	look.set_shader_parameter("roof_count",n)
