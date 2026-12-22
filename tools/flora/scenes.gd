extends SceneTree

# Registers what tools/flora/trees.py grew with the world workshop, as the
# editor would. Run from game/, after opening or importing the project once:
#   godot --headless -s ../tools/flora/scenes.gd
#
# Writes game/props/<group>/<name>.tscn where there is none yet (an existing
# scene is never touched), pins each tree's footprint to its trunk with a
# Footprint child, then lets the game's own bake fill in props/props.json.

const Bake = preload("res://world/bake.gd")
const PropScript = preload("res://world/prop.gd")
const FootprintScene = preload("res://world/markers/footprint.tscn")
const LICENCE := "Original project work (docs/art.md). No third-party terms; no public licence granted."
const PHOTO := "Original project work (docs/art.md). The bark is regraded from CC0 1.0 photographs by Poly Haven (tools/flora_sources.json); credited in CREDITS.md as a courtesy."
# x east, z south, r. The first six stand in the old models' footprints.
const FEET := {
	"trees/birch_a":Vector3(.31,1.83,.44),
	"trees/spruce_a":Vector3(-.14,-.27,.82),
	"trees/spruce_b":Vector3(.31,.07,.74),
	"trees/spruce_c":Vector3(.39,.84,.84),
	"plants/shrub_b":Vector3(-.01,.17,.37),
	"plants/marsh_reeds":Vector3(.01,.03,.39),
	"trees/oak_a":Vector3(0,0,.62),
	"trees/oak_b":Vector3(0,0,.68),
	"trees/birch_b":Vector3(0,0,.42),
	"trees/birch_c":Vector3(0,0,.26),
	"trees/pine_tall_a":Vector3(0,0,.44),
	"trees/pine_tall_b":Vector3(0,0,.48),
	"trees/spruce_tall_a":Vector3(0,0,.50),
	"trees/spruce_tall_b":Vector3(0,0,.50),
	"trees/willow_a":Vector3(0,0,.72),
	"trees/alder_a":Vector3(0,0,.48),
	"trees/snag_a":Vector3(0,0,.44),
	"trees/snag_b":Vector3(0,0,.36),
	"trees/sapling_a":Vector3(0,0,.14),
	"wood/stump_mossy":Vector3(0,0,.55),
}
const OTHERS := ["wood/log_mossy_a","wood/log_mossy_b","rocks/glacial_a","rocks/glacial_b","rocks/scree_a",
	"plants/bracken_a","plants/bramble_a","plants/heather_a","plants/cattails_a","plants/sedge_a"]
const LOW := ["plants/marsh_reeds","plants/heather_a","plants/cattails_a","plants/sedge_a"]

func _initialize():
	run.call_deferred()

func run():
	var manifest: Dictionary = Bake.read_manifest()
	var entries := manifest.values()
	for id in FEET.keys()+OTHERS:
		var path := "res://props/%s.tscn" % id
		if not FileAccess.file_exists(path):
			write(id,path)
		var e: Dictionary = manifest.get(path,{"path":path.trim_prefix("res://")})
		if not manifest.has(path):
			entries.append(e)
		var bark: bool = "trees/" in id or "wood/" in id or id in ["plants/bramble_a","plants/shrub_b"]
		e.source = "Grown for this game by tools/flora/trees.py into art/props/%s.glb%s" % [id,"" if "rocks/" in id else ", with the sheet painted by tools/flora/%s." % ("paint_undergrowth.py" if id in LOW else "paint_leaves.py")]
		e.licence = PHOTO if bark else LICENCE
	FileAccess.open(Bake.MANIFEST,FileAccess.WRITE).store_string(JSON.stringify({"props":entries},"\t"))
	var problems: Array[String] = []
	var listed := Bake.refresh_manifest(problems)
	for line in problems:
		printerr(line)
	print("%d props listed, %d problems" % [listed.size(),problems.size()])
	quit(1 if problems else 0)

func write(id: String,path: String):
	var root := Node3D.new()
	root.name = id.get_file().to_pascal_case()
	root.set_script(PropScript)
	root.walk_through = "plants/" in id
	root.surface = load("res://props/stone.tres" if "rocks/" in id else "res://art/flora/undergrowth.tres" if id in LOW else "res://art/flora/trees.tres")
	var model: Node3D = load("res://art/props/%s.glb" % id).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	model.name = "Model"
	root.add_child(model)
	model.owner = root
	if FEET.has(id):
		var ring: Node3D = FootprintScene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		ring.name = "Footprint"
		ring.position = Vector3(FEET[id].x,0,FEET[id].y)
		ring.radius = FEET[id].z
		root.add_child(ring)
		ring.owner = root
	var packed := PackedScene.new()
	packed.pack(root)
	root.free()
	ResourceSaver.save(packed,path)
	# Name every dependency by its id as well, as the editor does.
	var out := []
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("[ext_resource ") and not " uid=" in line:
			var uid := ResourceLoader.get_resource_uid(line.get_slice('path="',1).get_slice('"',0))
			if uid!=ResourceUID.INVALID_ID:
				line = line.replace(' path="',' uid="%s" path="' % ResourceUID.id_to_text(uid))
		out.append(line)
	FileAccess.open(path,FileAccess.WRITE).store_string("\n".join(out))
	ResourceSaver.set_uid(path,ResourceUID.create_id())
