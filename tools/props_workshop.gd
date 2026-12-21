extends SceneTree

# Registers the Poly Haven props built by tools/props.py with the world
# workshop, exactly like a prop the creator adds by hand. Run from game/:
#   godot --headless -s ../tools/props_workshop.gd
# (python3 tools/props.py workshop does the same.)
#
# For every prop in tools/props_sources.json:
# - writes game/props/<group>/<name>.tscn if it does not exist yet: a
#   world/prop.gd node holding the model from game/art/props/<group>/, with
#   Walk Through ticked for ground cover and, where the prop is marked
#   "footprint": "measured", Footprint circles from tools/props.py. An
#   existing scene is never touched, so footprints or settings changed in
#   the editor are kept.
# - writes its source and licence into props/props.json.
# Then the game's own bake (world/bake.gd) fills in id, footprint,
# walk_through and triangles, as F5 does.

const Bake = preload("res://world/bake.gd")
const PropScript = preload("res://world/prop.gd")
const FootprintScene = preload("res://world/markers/footprint.tscn")

func _initialize():
	run.call_deferred()

func run():
	var path := ProjectSettings.globalize_path("res://").path_join("../tools/props_sources.json")
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		printerr("Cannot read ", path)
		quit(1)
		return
	var lines := {}
	var made := 0
	for prop in data.props:
		var scene_path: String = "res://props/%s/%s.tscn" % [prop.group,prop.name]
		var model_path: String = "res://art/props/%s/%s.glb" % [prop.group,prop.name]
		if not ResourceLoader.exists(model_path):
			printerr("Missing model ",model_path,": build it with tools/props.py and open the project in Godot once.")
			quit(1)
			return
		if not FileAccess.file_exists(scene_path):
			if write_scene(scene_path,model_path,prop)!=OK:
				printerr("Cannot write ",scene_path)
				quit(1)
				return
			made += 1
		var asset: Dictionary = data.assets[prop.asset]
		var provider: String = asset.get("provider", "Poly Haven")
		var lic_url: String = asset.get("licence_url", "https://polyhaven.com/license")
		lines[scene_path] = {
			"source":"%s, %s by %s: %s. Reduced and regraded for this game by tools/props.py into art/props/%s/%s.glb (changes listed in tools/props_sources.json)." % [
				provider,asset.name,", ".join(asset.authors),asset.page,prop.group,prop.name],
			"licence":"%s (public domain dedication, %s). No credit required; credited in CREDITS.md as a courtesy." % [asset.licence,lic_url],
		}
	# Source and licence are the lines a person writes; the bake keeps them
	# and fills in the rest.
	var manifest: Dictionary = Bake.read_manifest()
	var entries := []
	for p in manifest:
		entries.append(manifest[p])
	for p in lines:
		var e: Dictionary = manifest.get(p,{"path":p.trim_prefix("res://")})
		if not manifest.has(p):
			entries.append(e)
		e.merge(lines[p],true)
	FileAccess.open(Bake.MANIFEST,FileAccess.WRITE).store_string(JSON.stringify({"props":entries},"\t"))
	var problems: Array[String] = []
	var listed: Dictionary = Bake.refresh_manifest(problems)
	for line in problems:
		printerr(line)
	print("Workshop props: %d scenes written, %d listed in props/props.json, problems %d" % [made,listed.size(),problems.size()])
	quit(1 if problems else 0)

func write_scene(scene_path: String,model_path: String,prop: Dictionary) -> Error:
	var root := Node3D.new()
	root.name = prop.name.to_pascal_case()
	root.set_script(PropScript)
	root.walk_through = bool(prop.get("walk_through",false))
	var model: Node3D = load(model_path).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	model.name = "Model"
	root.add_child(model)
	model.owner = root
	# "footprint": "measured": the automatic footprint (a 25 cm grid at the
	# base of the model) reaches more than 20 cm past the model, so the
	# circles tools/props.py measured from its vertices are drawn instead,
	# as Footprint children (orange rings in the editor).
	if prop.get("footprint")=="measured":
		var k := 0
		for c in prop.built.shelf_footprint:
			var ring: Node3D = FootprintScene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
			k += 1
			ring.name = "Footprint%d" % k if prop.built.shelf_footprint.size()>1 else "Footprint"
			ring.position = Vector3(float(c.x),0,float(c.z))
			ring.radius = float(c.r)
			root.add_child(ring)
			ring.owner = root
	var packed := PackedScene.new()
	var result := packed.pack(root)
	root.free()
	if result!=OK:
		return result
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(scene_path.get_base_dir()))
	result = ResourceSaver.save(packed,scene_path)
	if result!=OK:
		return result
	# Saved from a script, the scene names its script and model by path only.
	# Add their ids and one for the scene, as the editor writes them, so
	# opening the scene in the editor changes nothing.
	var text := FileAccess.get_file_as_string(scene_path)
	var out := []
	for line in text.split("\n"):
		if line.begins_with("[ext_resource ") and not " uid=" in line:
			var dep := line.get_slice('path="',1).get_slice('"',0)
			var uid := ResourceLoader.get_resource_uid(dep)
			if uid!=ResourceUID.INVALID_ID:
				line = line.replace(' path="',' uid="%s" path="' % ResourceUID.id_to_text(uid))
		out.append(line)
	var file := FileAccess.open(scene_path,FileAccess.WRITE)
	file.store_string("\n".join(out))
	file.close()
	return ResourceSaver.set_uid(scene_path,ResourceUID.create_id())
