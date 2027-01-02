extends RefCounted

# Turns each tile the creator builds (world/tiles/<gx>_<gy>.tscn and its
# two pictures) into the plain data file the game and the server read
# (world/baked/<gx>_<gy>.json). Runs by itself when the game starts from the
# editor (F5) for any tile whose scene, pictures or props changed, and from
# the command line with `godot --headless -s world/rebake.gd`. Editor builds
# only: exported games and servers read the baked files as they are.
#
# Also keeps props/props.json, the list of placeable props, up to date.

const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const Shape = preload("res://world/shape.gd")
const Footprint = preload("res://world/footprint.gd")
const TileScript = preload("res://world/tile.gd")
const Roofs = preload("res://world/roofs.gd")
const ReadingStand = preload("res://world/pieces/reading_stand.gd")
const VERSION := 8
# What each tile's last bake read (file checksums), so F5 rebakes only the
# tiles that changed. Kept beside the editor's own caches, out of Git, so a
# committed bake changes only when its gameplay data does.
const CACHE := "res://.godot/world-bake-inputs.json"
const PROPS := "res://props/"
const MANIFEST := "res://props/props.json"
const MARKERS := {
	"res://world/markers/den.gd":"den",
	"res://world/markers/resident.gd":"resident",
	"res://world/markers/region.gd":"region",
	"res://world/markers/arrival.gd":"arrival",
	"res://world/markers/font.gd":"font",
	"res://world/markers/way.gd":"way",
	"res://world/markers/site.gd":"site",
	"res://world/markers/seam.gd":"seam",
	"res://world/markers/gate.gd":"gate",
	"res://world/markers/target.gd":"target",
}
const ABOUT := "Written by the game from world/tiles/%s.tscn and its pictures whenever they change. Do not edit: change the tile and press F5."

static func tile_keys() -> Array[Vector2i]:
	var keys: Array[Vector2i] = []
	for file in DirAccess.get_files_at(Map.SOURCES):
		if file.get_extension()!="tscn":
			continue
		var key = Map.parse_name(file)
		if key!=null:
			keys.append(key)
	keys.sort_custom(func(a,b): return a.y<b.y or (a.y==b.y and a.x<b.x))
	return keys

# Tile scenes whose names are not a grid place, so they would be ignored.
static func strays() -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(Map.SOURCES):
		if file.get_extension()=="tscn" and Map.parse_name(file)==null:
			found.append("world/tiles/%s: a tile's name must be its place on the grid, like 8_9.tscn (east, then north). Rename it, or move it out of world/tiles." % file)
	return found

# Kinds and pixel heights for a tile, with problems for wrong pictures.
static func source(key: Vector2i,problems: Array[String],folder:=Map.SOURCES) -> Array:
	var out := TileScript.source_blank()
	for which in ["ground","height"]:
		var path: String = folder+Map.tile_name(key)+"_"+which+".png"
		if not FileAccess.file_exists(path):
			continue
		var image := TileScript.read(path)
		if image==null:
			problems.append("world/tiles/%s_%s.png could not be opened. Save it again as a PNG." % [Map.tile_name(key),which])
			continue
		if image.get_width()!=Ground.PIXELS or image.get_height()!=Ground.PIXELS:
			problems.append("world/tiles/%s_%s.png is %d × %d pixels. It must be %d × %d (one pixel is one metre). Start from world/tiles/blank_%s.png." % [Map.tile_name(key),which,image.get_width(),image.get_height(),Ground.PIXELS,Ground.PIXELS,which])
			continue
		if which=="ground":
			out[0] = Ground.classify(image)
		else:
			out[1] = Ground.elevations(image,Ground.deep(key))
	return out

static func sources(keys: Array,problems: Array[String]) -> Dictionary:
	var out := {}
	for key in keys:
		out[key] = source(key,problems)
	return out

# ------------------------------------------------------------ props list

static func prop_files(folder:=PROPS) -> Array[String]:
	var found: Array[String] = []
	for dir in DirAccess.get_directories_at(folder):
		found.append_array(prop_files(folder+dir+"/"))
	for file in DirAccess.get_files_at(folder):
		if file.begins_with("_"):
			continue
		if file.get_extension() in ["tscn","glb","gltf"]:
			found.append(folder+file)
	found.sort()
	return found

static func read_manifest() -> Dictionary:
	var by_path := {}
	if not FileAccess.file_exists(MANIFEST):
		return by_path
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(MANIFEST))!=OK:
		return by_path
	var entries = parser.data
	if entries is Dictionary and entries.get("props") is Array:
		entries = entries.props
	elif entries is Dictionary:
		var listed := []
		for id in entries:
			if entries[id] is Dictionary:
				var e: Dictionary = entries[id].duplicate()
				e["id"] = e.get("id",id)
				listed.append(e)
		entries = listed
	if not entries is Array:
		return by_path
	for e in entries:
		if e is Dictionary and e.get("path") is String:
			var path: String = e.path
			if not path.begins_with("res://"):
				path = "res://"+path.trim_prefix("game/")
			by_path[path] = e
	return by_path

static func circles_from_entry(e: Dictionary) -> Array:
	var out := []
	var given = e.get("footprint")
	if given is Array:
		for c in given:
			if c is Dictionary:
				out.append(Vector3(float(c.get("x",0)),float(c.get("z",0)),float(c.get("r",0))))
	return out

# A library may give its own footprint (footprint_auto false or missing);
# otherwise it is measured from the model.
static func keeps_footprint(e: Dictionary) -> bool:
	return e.get("footprint") is Array and e.get("footprint_auto",false)!=true

static func refresh_manifest(problems: Array[String]) -> Dictionary:
	var old := read_manifest()
	var entries := []
	var by_path := {}
	for path in prop_files():
		var e: Dictionary = old.get(path,{}).duplicate()
		var scene = load(path)
		if not scene is PackedScene:
			problems.append("%s could not be opened as a prop." % path.trim_prefix("res://"))
			continue
		var node: Node = scene.instantiate()
		# In the tree for a moment, so props the game builds in code exist.
		var tree := Engine.get_main_loop() as SceneTree
		if tree:
			tree.root.add_child(node)
		var walk: bool = node.get("walk_through") if node.get("walk_through")!=null else bool(e.get("walk_through",false))
		var circles: Array
		if node.has_method("circles"):
			circles = node.circles()
		elif keeps_footprint(e):
			circles = circles_from_entry(e)
		else:
			circles = Shape.footprint(node)
		var listed := []
		for c in circles:
			listed.append({"x":snappedf(c.x,.01),"z":snappedf(c.y,.01),"r":snappedf(c.z,.01)})
		var entry := {
			"id":e.get("id",path.trim_prefix(PROPS).get_basename()),
			"path":path.trim_prefix("res://"),
			"footprint":listed,
			"footprint_auto":not keeps_footprint(e) or node.has_method("circles"),
			"walk_through":walk,
			"triangles":Shape.triangles(node),
			"source":str(e.get("source","")),
			"licence":str(e.get("licence",e.get("license",""))),
		}
		node.free()
		for key in e:
			if not entry.has(key) and key!="license":
				entry[key] = e[key]
		if entry.source.strip_edges()=="" or entry.licence.strip_edges()=="":
			problems.append('props/props.json, prop "%s": write where it came from in "source" and its licence in "licence" (for your own work, for example "made for this game" and "ours").' % entry.id)
		entries.append(entry)
		by_path[path] = entry
	# Nothing found means the folder could not be read here: keep the list.
	if entries.is_empty():
		return by_path
	var lines := ["{",
		'\t"about": "Every placeable prop under props/. The game fills in id, path, footprint (circles in metres: x east, z south, r radius, measured from the base of the model unless footprint_auto is false), walk_through and triangles. Whoever adds a prop writes source and licence.",',
		'\t"props": [']
	for k in entries.size():
		lines.append("\t\t"+JSON.stringify(entries[k],"",false)+("," if k<entries.size()-1 else ""))
	lines.append("\t]")
	lines.append("}")
	write_if_changed(MANIFEST,"\n".join(lines)+"\n")
	return by_path

# ------------------------------------------------------------ scripts

# Scripts that tiles, props and markers run while being baked. One with a
# mistake (a typo Godot cannot read) loads as an empty script: a bridge then
# bakes as plain water and a building as nothing at all, without a word. So
# every such script is checked first, and a broken one stops the bake.
# Includes the scripts the prop and marker scenes name directly.
static func script_files() -> Array[String]:
	var found: Array[String] = []
	for folder in ["res://world/","res://props/"]:
		found.append_array(files_under(folder,["gd"]))
	var scenes: Array[String] = prop_files()
	scenes.append_array(files_under("res://world/markers/",["tscn"]))
	for scene in scenes:
		for dep in ResourceLoader.get_dependencies(scene):
			var file: String = dep.get_slice("::",dep.get_slice_count("::")-1)
			if file.get_extension()=="gd" and not file in found:
				found.append(file)
	found.sort()
	return found

static func files_under(folder: String,extensions: Array) -> Array[String]:
	var found: Array[String] = []
	for dir in DirAccess.get_directories_at(folder):
		if not dir.begins_with("."):
			found.append_array(files_under(folder+dir+"/",extensions))
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() in extensions:
			found.append(folder+file)
	return found

# Plain-words problems for scripts that cannot be loaded. Empty when all load.
static func broken_scripts(files: Array[String] = script_files()) -> Array[String]:
	var found: Array[String] = []
	for path in files:
		var script = ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_REUSE)
		if not script is Script or not script.can_instantiate():
			found.append("%s has a mistake and could not be loaded (Godot's Output panel names the line). Tiles, props and markers use it, so nothing was baked: fix it and press F5 again." % path.trim_prefix("res://"))
	return found

static func write_if_changed(path: String,text: String) -> bool:
	if FileAccess.file_exists(path) and FileAccess.get_file_as_string(path)==text:
		return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var temp := path+".new"
	var f := FileAccess.open(temp,FileAccess.WRITE)
	if not f:
		return false
	f.store_string(text)
	f.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))==OK

# ------------------------------------------------------------ one tile

# The bake of one tile from its node tree. sources holds kinds and heights
# for this tile and any neighbours (edge heights are shared).
static func describe(key: Vector2i,root: Node,sources: Dictionary,manifest: Dictionary,ready:={}) -> Dictionary:
	var problems: Array[String] = []
	var data := {"format":Map.FORMAT,"tile":[key.x,key.y]}
	var found := {"circles":[],"groups":[],"dens":[],"residents":[],"regions":[],"arrivals":[],"fonts":[],"decks":[],"ramps":[],"buildings":[],"ways":[],"sites":[],"seams":[],"gates":[],"targets":[],"books":[],"roofs":[],"used":[]}
	found.kinds = sources.get(key,TileScript.source_blank())[0]
	walk(key,root,root,manifest,found,problems)
	var own: Array = sources.get(key,TileScript.source_blank())
	# Bridges and piers make the water under them walkable deck.
	if found.decks:
		own = [lay_decks(own[0],found.decks),own[1]]
	# ready: rows and heights worked out beforehand on other threads (refresh).
	# A deck changes the rows, and where a bridge lies the heights too.
	if ready and not found.decks:
		data["ground"] = ready.ground
		data["heights"] = ready.heights
	else:
		data["ground"] = Ground.write_rows(own[0])
		var all := sources.duplicate()
		all[key] = own
		data["heights"] = Ground.write_heights(Ground.posts(key,all))
	for group in ["circles","groups","dens","residents","regions","arrivals","fonts"]:
		data[group] = found[group]
	if found.buildings:
		data["buildings"] = found.buildings
	# Concealed ways (0.40): written only on tiles that have one.
	if found.ways:
		data["ways"] = found.ways
	if found.gates:
		data["gates"] = found.gates
	if found.targets:
		data["targets"] = found.targets
	# What can be read, and where (well_read.gd): only on tiles that have a book.
	if found.books:
		data["books"] = found.books
	if found.sites:
		data["sites"] = found.sites
	# Ways down and back up (0.49): written only on tiles that have one.
	if found.seams:
		data["seams"] = found.seams
	# Where a traveller walks on a deck, they stand on its planks, not on the
	# water's floor: [east, north, its width axis (east, north), its length
	# axis (east, north), half width, half length, top height] for each.
	if found.decks:
		data["decks"] = []
		var corner := Map.origin(key)
		for deck in found.decks:
			var t: Transform3D = deck[0]
			var across := Vector2(t.basis.x.x,-t.basis.x.z)
			var along := Vector2(t.basis.z.x,-t.basis.z.z)
			var entry := [corner.x+t.origin.x,corner.y-t.origin.z,across.normalized().x,across.normalized().y,
				along.normalized().x,along.normalized().y,deck[1]*across.length(),deck[2]*along.length(),t.origin.y+deck[3]*t.basis.y.length()]
			data.decks.append(entry.map(func(v): return snappedf(v,.001)))
	# Stairs and platforms (0.41): where a traveller stands on one, their
	# feet follow it instead of the ground. [east, north, its width axis
	# (east, north), its length axis toward the low end (east, north), half
	# width, half length, height of the low end, rise to the high end].
	if found.ramps:
		data["ramps"] = []
		var corner := Map.origin(key)
		for ramp in found.ramps:
			var t: Transform3D = ramp[0]
			var across := Vector2(t.basis.x.x,-t.basis.x.z)
			var along := Vector2(t.basis.z.x,-t.basis.z.z)
			var entry := [corner.x+t.origin.x,corner.y-t.origin.z,across.normalized().x,across.normalized().y,
				along.normalized().x,along.normalized().y,ramp[1]*across.length(),ramp[2]*along.length(),t.origin.y,ramp[3]*t.basis.y.length()]
			data.ramps.append(entry.map(func(v): return snappedf(v,.001)))
	# Where neither rain nor snow comes (0.59.2, roofs.gd).
	if found.roofs:
		data["roofs"] = found.roofs
	return {"data":data,"problems":problems,"used":found.used}

# Water pixels whose centre lies on a deck become deck. Each deck is
# [transform in tile space, half width east-west, half length north-south]
# before the prop is turned.
static func lay_decks(kinds: PackedByteArray,decks: Array) -> PackedByteArray:
	var out := kinds.duplicate()
	var n := Ground.PIXELS
	for deck in decks:
		var t: Transform3D = deck[0]
		var inverse := t.affine_inverse()
		for row in n:
			for col in n:
				var k := row*n+col
				if out[k]!=Ground.WATER:
					continue
				var local := inverse*Vector3((col+.5)*Ground.PIXEL,0,-(Ground.TILE-(row+.5)*Ground.PIXEL))
				if absf(local.x)<=deck[1] and absf(local.z)<=deck[2]:
					out[k] = Ground.DECK
	return out

static func walk(key: Vector2i,root: Node,node: Node,manifest: Dictionary,found: Dictionary,problems: Array[String]):
	var corner := Map.origin(key)
	for child in node.get_children():
		if String(child.name).begins_with("_"):
			continue
		var script = child.get_script()
		var path: String = script.resource_path if script else ""
		var t := Shape.relative(child,root)
		var at := corner+Vector2(t.origin.x,-t.origin.z)
		var inside := t.origin.x>=0 and t.origin.x<=Map.TILE and t.origin.z<=0 and t.origin.z>=-Map.TILE
		var name := String(child.name)
		if MARKERS.has(path):
			var kind: String = MARKERS[path]
			if not inside:
				problems.append('%s, %s marker "%s" is outside the tile. Move it back inside the 192 m square.' % [Map.label(key),kind,name])
				continue
			var spot := [snappedf(at.x,.001),snappedf(at.y,.001)]
			match kind:
				"den":
					var den := {"name":name,"creature":str(child.creature),"count":int(child.count),"at":spot}
					# Written only when set, so a den without one bakes as before.
					if str(child.variant).strip_edges()!="":
						den["variant"] = str(child.variant)
					found.dens.append(den)
				"resident":
					found.residents.append({"name":name,"resident":str(child.resident),"at":spot})
					# Not solid here since 0.43: residents walk about, and are
					# solid where they stand at the time (folk.gd, motion.gd).
				"region": found.regions.append({"name":name,"region":str(child.region),"at":spot})
				"arrival": found.arrivals.append({"name":name,"at":spot})
				"font": found.fonts.append({"name":name,"at":spot})
				"way":
					var along := Vector2(t.basis.x.x,-t.basis.x.z).normalized()*float(child.length)*.5
					var way := {"name":name,"rank":int(child.rank),"a":[snappedf(at.x-along.x,.001),snappedf(at.y-along.y,.001)],
						"b":[snappedf(at.x+along.x,.001),snappedf(at.y+along.y,.001)],"r":snappedf(float(child.width)*.5,.001)}
					if str(child.site)!="":
						way["site"] = str(child.site)
					found.ways.append(way)
				"site": found.sites.append({"name":name,"site":str(child.site),"part":str(child.part),"at":spot})
				"seam":
					var into := Vector2(-t.basis.z.x,t.basis.z.z).normalized()
					found.seams.append({"name":name,"to":str(child.to),"at":spot,"in":[snappedf(into.x,.0001),snappedf(into.y,.0001)],"r":snappedf(float(child.width)*.5,.001)})
				"gate":
					var ahead := Vector2(t.basis.x.x,-t.basis.x.z).normalized()
					found.gates.append({"name":name,"gate":str(child.gate),"at":spot,"along":[snappedf(ahead.x,.0001),snappedf(ahead.y,.0001)],"half":snappedf(float(child.width)*.5,.001)})
				"target":
					found.targets.append({"name":name,"at":spot})
					add_circles(found,corner,t,[Vector3(0,0,child.FOOT)])
			continue
		if script==Footprint:
			add_circles(found,corner,t,[Vector3(0,0,child.radius)])
			continue
		if child.scene_file_path:
			prop(key,root,child,t,inside,manifest,found,problems)
			continue
		walk(key,root,child,manifest,found,problems)

static func prop(key: Vector2i,root: Node,node: Node,t: Transform3D,inside: bool,manifest: Dictionary,found: Dictionary,problems: Array[String]):
	var path := node.scene_file_path
	if not path in found.used:
		found.used.append(path)
	if not inside:
		problems.append('%s, prop "%s" is outside the tile (%.1f m east, %.1f m north of its south-west corner). Move it back inside the 192 m square, or cut it and paste it into the neighbouring tile.' % [Map.label(key),node.name,t.origin.x,-t.origin.z])
		return
	found.roofs.append_array(Roofs.placed(Roofs.boxes(path,node),t,Map.origin(key)))
	var entry: Dictionary = manifest.get(path,{})
	if node is ReadingStand:
		var lies := {"book":str(node.book),"at":[snappedf(Map.origin(key).x+t.origin.x,.001),snappedf(Map.origin(key).y-t.origin.z,.001)]}
		if node.storey!=0:
			lies["storey"] = int(node.storey)
		found.books.append(lies)
	if node.has_method("scattered"):
		stand(node,t,manifest,found,Map.origin(key))
		return
	if node.has_method("deck"):
		var size: Vector2 = node.deck()
		var corners := [t*Vector3(size.x,0,size.y),t*Vector3(-size.x,0,size.y),t*Vector3(size.x,0,-size.y),t*Vector3(-size.x,0,-size.y)]
		if corners.any(func(c): return c.x<0 or c.x>Map.TILE or c.z>0 or c.z<-Map.TILE):
			problems.append('%s, prop "%s" reaches past the edge of the tile. A bridge or pier only carries travellers inside its own tile: move it so all of it is inside the 192 m square.' % [Map.label(key),node.name])
		else:
			found.decks.append([t,size.x,size.y,node.deck_top()])
	if node.has_method("floor_plan"):
		var plan: Dictionary = node.floor_plan()
		var issue := Map.FloorPlan.problem(plan)
		if issue:
			problems.append("%s: %s. %s" % [Map.label(key),node.name,issue])
			return
		var half := Vector2(plan.half[0],plan.half[1])
		var local := Vector2(t.origin.x,-t.origin.z)
		if not t.basis.is_equal_approx(Basis.IDENTITY) or not Rect2(half,Vector2.ONE*Map.TILE-half*2).has_point(local):
			problems.append("%s: %s needs unit scale, north alignment and room inside one tile." % [Map.label(key),node.name])
			return
		var centre := Map.origin(key)+local
		plan.at = [centre.x,centre.y,snappedf(t.origin.y,.001)]
		found.buildings.append(plan)
	if node.has_method("ramp") or node.has_method("ramps"):
		# A building can group platforms and flights under one cutaway.
		var surfaces: Array = node.ramps() if node.has_method("ramps") else [[Transform3D.IDENTITY,node.ramp()]]
		for surface in surfaces:
			var at: Transform3D = t*surface[0]
			var size: Vector3 = surface[1]
			var corners := [at*Vector3(size.x,0,size.y),at*Vector3(-size.x,0,size.y),at*Vector3(size.x,0,-size.y),at*Vector3(-size.x,0,-size.y)]
			if corners.any(func(c): return c.x<0 or c.x>Map.TILE or c.z>0 or c.z<-Map.TILE):
				problems.append('%s, prop "%s" reaches past the edge of the tile. A stair or platform only carries travellers inside its own tile: move it so all of it is inside the 192 m square.' % [Map.label(key),node.name])
			else:
				found.ramps.append([at,size.x,size.y,size.z])
		# Its rails block; a stair without rails blocks nothing.
		add_circles(found,Map.origin(key),t,node.circles())
		return
	var walk_through = node.get("walk_through")
	if walk_through==null:
		walk_through = bool(entry.get("walk_through",false))
	if walk_through:
		return
	var circles := []
	for f in node.find_children("*","Node3D",true,false):
		if f.get_script()==Footprint:
			var ft := Shape.relative(f,node)
			var s := maxf(absf(ft.basis.get_scale().x),absf(ft.basis.get_scale().z))
			circles.append(Vector3(ft.origin.x,ft.origin.z,f.radius*s))
	if circles.is_empty():
		if node.has_method("circles"):
			circles = node.circles()
		elif keeps_footprint(entry):
			circles = circles_from_entry(entry)
		else:
			circles = Shape.cached(path,node)
	if circles.is_empty():
		problems.append('%s, prop "%s" has no footprint (its model has no base the game can measure). Add a Footprint circle to it, or tick Walk Through.' % [Map.label(key),node.name])
	add_circles(found,Map.origin(key),t,circles)

# A piece of wild country (0.48, pieces/stand.gd): every tree is a group of
# its own, so that a wood never bakes into walls, and what already grows on
# cliff or in water needs no circle.
static func stand(node: Node,t: Transform3D,manifest: Dictionary,found: Dictionary,corner: Vector2):
	var solid := []
	for path in node.paths():
		if not path in found.used:
			found.used.append(path)
		var e: Dictionary = manifest.get(path,{})
		solid.append([] if e.get("walk_through",false) else circles_from_entry(e))
	var n := Ground.PIXELS
	for c in node.circles(solid):
		var p := t*Vector3(c.x,0,c.y)
		var kind: int = found.kinds[clampi(n-1-int(-p.z/Ground.PIXEL),0,n-1)*n+clampi(int(p.x/Ground.PIXEL),0,n-1)]
		if kind!=Ground.CLIFF and kind!=Ground.WATER:
			add_circles(found,corner,t,[c])

# One group of circles per prop, in order, so the game can tell a house's
# outline or a wall's row from its neighbour's (map.gd, straight runs).
static func add_circles(found: Dictionary,corner: Vector2,t: Transform3D,circles: Array):
	if circles.is_empty():
		return
	found.groups.append(circles.size())
	var s := maxf(absf(t.basis.get_scale().x),absf(t.basis.get_scale().z))
	for c in circles:
		var p := t*Vector3(c.x,0,c.y)
		found.circles.append([snappedf(corner.x+p.x,.001),snappedf(corner.y-p.z,.001),snappedf(c.z*s+Map.BODY,.001)])

# Files whose change means the tile must be baked again.
static func inputs(key: Vector2i,used: Array,manifest: Dictionary,sums:={}) -> Dictionary:
	var out := {"bake":VERSION}
	var files := surroundings(key)
	for path in used:
		files.append(path)
		files.append_array(needs(path,sums))
		if manifest.has(path):
			out["props.json "+manifest[path].id] = JSON.stringify(manifest[path].footprint).md5_text()
		if Roofs.boxes(path):
			out["roofs "+Roofs.id(path)] = JSON.stringify(Roofs.boxes(path)).md5_text()
	for file in files:
		var short: String = file.trim_prefix("res://")
		if FileAccess.file_exists(file):
			out[short] = expected(key,file,sums)
	return out

# The files a prop is made of, looked up once a run.
static func needs(path: String,sums: Dictionary) -> Array:
	var key := "needs "+path
	if not sums.has(key):
		var out := []
		for dep in ResourceLoader.get_dependencies(path):
			var file: String = dep.get_slice("::",dep.get_slice_count("::")-1)
			if file.get_extension() in ["tscn","scn","glb","gltf","gd"]:
				out.append(file)
		sums[key] = out
	return sums[key]

# Only whether a neighbour exists matters, not its contents.
static func expected(key: Vector2i,file: String,sums: Dictionary) -> String:
	if file.get_extension()=="tscn" and file!=Map.scene_path(key) and file.begins_with(Map.SOURCES):
		return "yes"
	if not sums.has(file):
		sums[file] = FileAccess.get_md5(file)
	return sums[file]

# Quick check before baking: the files the last bake used are unchanged and
# no neighbour appeared or vanished. given is what the last bake recorded.
static func unchanged(key: Vector2i,given: Dictionary,manifest: Dictionary,sums:={},ids:={}) -> bool:
	if given.is_empty() or given.get("bake")!=float(VERSION) or not FileAccess.file_exists(baked_path(key)):
		return false
	if ids.is_empty():
		for path in manifest:
			ids[manifest[path].id] = manifest[path]
	for k in given:
		if k=="bake":
			continue
		if k.begins_with("props.json "):
			var e = ids.get(k.trim_prefix("props.json "))
			if e==null or JSON.stringify(e.footprint).md5_text()!=given[k]:
				return false
			continue
		if k.begins_with("roofs "):
			if JSON.stringify(Roofs.boxes(k.trim_prefix("roofs "))).md5_text()!=given[k]:
				return false
			continue
		if Roofs.boxes(k.trim_prefix("props/")) and not given.has("roofs "+Roofs.id(k.trim_prefix("props/"))):
			return false
		var file: String = "res://"+k
		if not FileAccess.file_exists(file) or given[k]!=expected(key,file,sums):
			return false
	for file in surroundings(key):
		if not given.has(file.trim_prefix("res://")) and FileAccess.file_exists(file):
			return false
	return true

# Each tile's ground rows and heights, which are only arithmetic, on every
# core at once. The scenes themselves are read afterwards, one by one.
static func heights_and_rows(todo: Array[Vector2i],all_sources: Dictionary) -> Array:
	var out := []
	out.resize(todo.size())
	Ground.relief_at(0,0)      # its picture is opened once, on this thread
	var work := func(i: int):
		var own: Array = all_sources.get(todo[i],TileScript.source_blank())
		out[i] = {"ground":Ground.write_rows(own[0]),"heights":Ground.write_heights(Ground.posts(todo[i],all_sources))}
	if todo.size()<4:
		for i in todo.size():
			work.call(i)
	else:
		var task := WorkerThreadPool.add_group_task(work,todo.size())
		WorkerThreadPool.wait_for_group_task_completion(task)
	return out

# What each committed bake was made from (0.48), in one line a tile: the
# props it uses, and one checksum over everything its bake read. A fresh
# checkout has no cache, and would otherwise bake the whole region again on
# its first start to arrive at the files it already has.
const STAMPS := "res://world/baked/stamps.json"

static func seal(inputs_: Dictionary) -> String:
	return JSON.stringify(inputs_,"",true).md5_text()

static func read_stamps() -> Dictionary:
	if not FileAccess.file_exists(STAMPS):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(STAMPS))
	return parsed if parsed is Dictionary else {}

static func write_stamps(stamps: Dictionary):
	var lines := []
	var names := stamps.keys()
	names.sort()
	for tile in names:
		lines.append("%s: %s" % [JSON.stringify(tile),JSON.stringify(stamps[tile],"",true)])
	write_if_changed(STAMPS,"{\n"+",\n".join(lines)+"\n}\n")

# Whether the committed bake is what this checkout would make. If so, the
# cache learns what it was made from, as if it had just been baked here.
static func vouched(key: Vector2i,stamps: Dictionary,manifest: Dictionary,sums: Dictionary,cache: Dictionary) -> bool:
	var stamp = stamps.get(Map.tile_name(key))
	if not stamp is Dictionary or not FileAccess.file_exists(baked_path(key)):
		return false
	# The bake itself too: a tile may have been put back and its bake forgotten.
	if stamp.get("baked","")!=FileAccess.get_md5(baked_path(key)):
		return false
	var given := inputs(key,stamp.props.map(func(p): return PROPS+p),manifest,sums)
	if seal(given)!=stamp.sum:
		return false
	given.bake = float(VERSION)     # as it reads back from JSON
	cache[Map.tile_name(key)] = given
	return true

static func read_cache() -> Dictionary:
	if not FileAccess.file_exists(CACHE):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(CACHE))
	return parsed if parsed is Dictionary else {}

static func write_cache(cache: Dictionary):
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CACHE.get_base_dir()))
	var f := FileAccess.open(CACHE,FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(cache))
		f.close()

static func surroundings(key: Vector2i) -> Array:
	# The lie of the whole land is added to every tile's heights.
	var files := [Map.scene_path(key),Ground.RELIEF]
	for dy in [-1,0,1]:
		for dx in [-1,0,1]:
			for which in ["ground","height"]:
				files.append(Map.SOURCES+Map.tile_name(key+Vector2i(dx,dy))+"_"+which+".png")
			if dx!=0 or dy!=0:
				files.append(Map.scene_path(key+Vector2i(dx,dy)))
	return files

static func text(key: Vector2i,data: Dictionary) -> String:
	var lines := ["{"]
	lines.append('\t"about": %s,' % JSON.stringify(ABOUT % Map.tile_name(key)))
	lines.append('\t"format": %d,' % Map.FORMAT)
	lines.append('\t"tile": %s,' % JSON.stringify(data.tile))
	var groups := ["ground","heights","circles","groups","dens","residents","regions","arrivals","fonts"]
	# Only tiles with a bridge or pier carry decks, so the rest stay as they were.
	if data.get("decks"):
		groups.append("decks")
	if data.get("ramps"):
		groups.append("ramps")
	if data.get("buildings"):
		groups.append("buildings")
	if data.get("ways"):
		groups.append("ways")
	if data.get("sites"):
		groups.append("sites")
	if data.get("seams"):
		groups.append("seams")
	if data.get("gates"):
		groups.append("gates")
	if data.get("targets"):
		groups.append("targets")
	if data.get("books"):
		groups.append("books")
	if data.get("roofs"):
		groups.append("roofs")
	for g in groups.size():
		var group: String = groups[g]
		var items: Array = data[group]
		var end := "," if g<groups.size()-1 else ""
		if items.is_empty():
			lines.append('\t"%s": []%s' % [group,end])
			continue
		if group=="groups":
			lines.append('\t"groups": %s%s' % [JSON.stringify(items),end])
			continue
		lines.append('\t"%s": [' % group)
		for k in items.size():
			lines.append("\t\t"+JSON.stringify(items[k],"",false)+("," if k<items.size()-1 else ""))
		lines.append("\t]"+end)
	lines.append("}")
	return "\n".join(lines)+"\n"

static func baked_path(key: Vector2i) -> String:
	return Map.BAKED+Map.tile_name(key)+".json"

static func committed(key: Vector2i) -> Dictionary:
	var path := baked_path(key)
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path))!=OK or not parser.data is Dictionary:
		return {}
	return parser.data

# Bake one tile from its files. Returns {text, data, inputs, problems}.
static func bake(key: Vector2i,manifest: Dictionary,all_sources: Dictionary,sums:={},ready:={}) -> Dictionary:
	var problems: Array[String] = []
	var scene = ResourceLoader.load(Map.scene_path(key),"",ResourceLoader.CACHE_MODE_REPLACE)
	if not scene is PackedScene or not scene.can_instantiate():
		problems.append("%s could not be opened. Open it in the editor to see why." % Map.label(key))
		return {"problems":problems}
	var root: Node = scene.instantiate()
	var result := describe(key,root,all_sources,manifest,ready)
	root.free()
	problems.append_array(result.problems)
	var given := inputs(key,result.used,manifest,sums)
	return {"text":text(key,result.data),"data":result.data,"inputs":given,"used":result.used,"problems":problems}

static func same_gameplay(a: Dictionary,b: Dictionary) -> bool:
	return JSON.stringify(Map.gameplay(a))==JSON.stringify(Map.gameplay(b))

static func parse(text_: String) -> Dictionary:
	var parser := JSON.new()
	return parser.data if parser.parse(text_)==OK and parser.data is Dictionary else {}

# Bake every tile that changed (all when forced), remove bakes of deleted
# tiles and read the world again. Returns problems in plain words. Only the
# changed tiles and their neighbours' pictures are read, so a start with
# nothing changed stays quick however large the world grows. told, if given, is
# called with how much of it is done, 0 to 1 (boot.gd).
static func refresh(force:=false,told:=Callable()) -> Array[String]:
	var problems: Array[String] = []
	# Only in a source checkout: an exported game has project.binary instead
	# (and an exported pack run from inside a checkout must not write to it).
	if not FileAccess.file_exists("res://project.godot") or "--main-pack" in OS.get_cmdline_args():
		return problems
	# A broken script would bake wrong data without a word: stop first.
	problems.append_array(broken_scripts())
	if problems:
		return problems
	if told:
		told.call(.3)
	problems.append_array(strays())
	var manifest := refresh_manifest(problems)
	if told:
		told.call(.6)
	var keys := tile_keys()
	var cache := read_cache()
	var sums := {}
	var ids := {}
	var stamps := read_stamps()
	var todo: Array[Vector2i] = []
	var learned := false
	for key in keys:
		var tile := Map.tile_name(key)
		if not force and not cache.has(tile) and vouched(key,stamps,manifest,sums,cache):
			continue
		var given = cache.get(tile,{})
		if force or not given is Dictionary or not unchanged(key,given,manifest,sums,ids):
			# Changed since this computer last baked it, but pulled together
			# with its bake: there is nothing to do.
			if not force and vouched(key,stamps,manifest,sums,cache):
				learned = true
				continue
			todo.append(key)
	if todo:
		var present := {}
		for key in keys:
			present[key] = true
		var needed := {}
		for key in todo:
			for dy in [-1,0,1]:
				for dx in [-1,0,1]:
					var k: Vector2i = key+Vector2i(dx,dy)
					if present.has(k):
						needed[k] = true
		var all_sources := sources(needed.keys(),problems)
		var ready := heights_and_rows(todo,all_sources)
		for i in todo.size():
			var key := todo[i]
			var result := bake(key,manifest,all_sources,sums,ready[i])
			problems.append_array(result.problems)
			if result.problems:
				continue
			write_if_changed(baked_path(key),result.text)
			cache[Map.tile_name(key)] = result.inputs
			stamps[Map.tile_name(key)] = {"props":result.used.map(func(p): return p.trim_prefix(PROPS)),"sum":seal(result.inputs),"baked":result.text.md5_text()}
	# A deleted tile's bake goes too (never all of them at once: an empty
	# list more likely means the folder could not be read).
	if keys:
		for key in Map.baked_files(Map.BAKED):
			if not key in keys and not FileAccess.file_exists(Map.scene_path(key)):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(baked_path(key)))
				cache.erase(Map.tile_name(key))
				stamps.erase(Map.tile_name(key))
	if todo:
		write_stamps(stamps)
	if todo or learned or FileAccess.file_exists(STAMPS) and not FileAccess.file_exists(CACHE):
		write_cache(cache)
	if told:
		told.call(.8)
	write_index()
	Map.reread()
	return problems

# Lightweight world index (0.42): lets server and clients boot from index.json
# and load/evict individual 192 m chunks on demand.
static func write_index(folder:=Map.BAKED):
	var keys := Map.baked_files(folder)
	if keys.is_empty():
		return
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	var tiles_arr := []
	var dens := []
	var residents := []
	var regions := []
	var arrivals := []
	var fonts := []
	var ways := []
	var sites := []
	var seams := []
	var gates := []
	var targets := []
	var books := []
	var ext := Rect2()
	var first := true
	for key in keys:
		var path: String = folder+Map.tile_name(key)+".json"
		var raw := FileAccess.get_file_as_string(path)
		hashing.update(Map.tile_name(key).to_utf8_buffer())
		hashing.update(raw.replace("\r\n","\n").to_utf8_buffer())
		var data := parse(raw)
		if data.is_empty():
			continue
		var tk := [key.x,key.y]
		tiles_arr.append(tk)
		# The extent is the land's: what is under it lies off to one side.
		if not Ground.deep(key):
			var area := Rect2(Map.origin(key),Vector2.ONE*Map.TILE)
			ext = area if first else ext.merge(area)
			first = false
		for d in data.get("dens",[]):
			var e: Dictionary = d.duplicate()
			e["tile"] = tk
			dens.append(e)
		for d in data.get("residents",[]):
			var e: Dictionary = d.duplicate()
			e["tile"] = tk
			residents.append(e)
		for d in data.get("regions",[]):
			var e: Dictionary = d.duplicate()
			e["tile"] = tk
			regions.append(e)
		for d in data.get("arrivals",[]):
			var e: Dictionary = d.duplicate()
			e["tile"] = tk
			arrivals.append(e)
		for d in data.get("fonts",[]):
			var e: Dictionary = d.duplicate()
			e["tile"] = tk
			fonts.append(e)
		for d in data.get("ways",[]):
			var e: Dictionary = d.duplicate()
			e["tile"] = tk
			ways.append(e)
		for d in data.get("sites",[]):
			var e: Dictionary = d.duplicate()
			e["tile"] = tk
			sites.append(e)
		for d in data.get("seams",[]):
			var e: Dictionary = d.duplicate()
			e["tile"] = tk
			seams.append(e)
		for d in data.get("gates",[]):
			var e: Dictionary = d.duplicate()
			e["tile"] = tk
			gates.append(e)
		for d in data.get("targets",[]):
			var e: Dictionary = d.duplicate()
			e["tile"] = tk
			targets.append(e)
		for d in data.get("books",[]):
			var e: Dictionary = d.duplicate()
			e["tile"] = tk
			books.append(e)
	var idx := {
		"format":Map.FORMAT,
		"digest":hashing.finish().hex_encode(),
		"extent":[ext.position.x,ext.position.y,ext.size.x,ext.size.y],
		"tiles":tiles_arr,
		"dens":dens,
		"residents":residents,
		"regions":regions,
		"arrivals":arrivals,
		"fonts":fonts,
		"ways":ways,
		"sites":sites,
		"seams":seams,
		"gates":gates,
		"targets":targets,
		"books":books,
	}
	write_if_changed(folder+Map.INDEX,JSON.stringify(idx,"\t")+"\n")

# For the workshop suite: every committed bake matches a fresh bake of its
# tile, and every tile has one. Nothing is written.
static func stale() -> Array[String]:
	var found: Array[String] = broken_scripts()
	if found:
		return found
	var problems: Array[String] = []
	var manifest := read_manifest()
	var keys := tile_keys()
	var all_sources := sources(keys,problems)
	var sums := {}
	for key in keys:
		var old := committed(key)
		if old.is_empty():
			found.append("%s has no baked file in world/baked. Press F5 in the editor." % Map.label(key))
			continue
		var result := bake(key,manifest,all_sources,sums)
		found.append_array(result.problems)
		if result.problems:
			continue
		if not same_gameplay(old,parse(result.text)):
			found.append("world/baked/%s.json is out of date with %s. Press F5 in the editor (or run world/rebake.gd) and commit the result." % [Map.tile_name(key),Map.label(key)])
	for key in Map.baked_files(Map.BAKED):
		if not key in keys:
			found.append("world/baked/%s.json has no tile scene. Delete it, or press F5 in the editor." % Map.tile_name(key))
	found.append_array(problems)
	return found
