extends Node

# Walking from one floor of the hive to the next (0.54). The floors lie far
# apart in the world and a step over a seam (map.gd) moves a traveller from
# one to the other. This hides the move without hiding anything else: near a
# doorway the floor beyond it is drawn where the tunnel goes on to, this one
# only as far as the line, and what stands or walks beyond is drawn there too.
# So the way on is seen from this side, the way back from the other, and in
# the step across nothing on the screen changes place.
#
# Looks only. Nothing here moves anybody or is asked who can reach whom. The
# crack in the South Farms leads from the open air straight into the dark:
# there the one view melts into the other.

const Tone = preload("res://tone.gd")
const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const Hollow = preload("res://world/hollow.gd")
const NEAR := 24.0      # metres from the line at which it is made ready
const DROP := 29.0      # and at which it is put away again
const ABOUT := 46.0     # how much of the far floor is drawn
const OPENS := 1.8      # a second, how fast the end of the tunnel gives way
const MELTS := .5       # seconds one view takes to melt into the other
const MOUTH_EARTH := ["9a5f3c","4a2a1c","a89878",.42]   # as art/cave.gdshader has it (hollow.gd EARTHS)
const CUT := ["res://art/hive.gdshader","res://art/cave.gdshader","res://art/hive_piece.gdshader"]

var coast
var map
var seam = null             # the doorway close by, as it is on this side
var off := Vector3.ZERO     # from where a thing beyond it is to where it is drawn
var opened := 0.0
var cave = null             # the cave one side of it lies in, if one does
var last := Vector2.INF
var veil: TextureRect
var ribs: Node3D
var _tiles := {}            # tile -> [is it the far floor, children of its ground seen to]
var _kept := []             # [node, what it was] to put back
var _seen_to := {}
var _skins := {}            # material -> [near, far]
static var _shaders := {}

# Whether the two sides can be drawn as one place.
static func joins(s: Dictionary) -> bool:
	return not "Crack" in s.name

# ------------------------------------------------------------ where things are drawn

# Whether a place is on the far floor, past the line, as things stand.
func past(p: Vector2) -> bool:
	if seam==null or not joins(seam):
		return false
	var from: Vector2 = p-seam.at-seam.shift
	return from.length_squared()<ABOUT*ABOUT and from.dot(seam["in"])>-.5

# A place on the map as it is seen from here.
func seen(p: Vector2) -> Vector2:
	return p-seam.shift if past(p) else p

# What to add to where a thing is to draw it.
func lift(p: Vector2) -> Vector3:
	return off if past(p) else Vector3.ZERO

# ------------------------------------------------------------ every step

# Called as soon as the traveller has moved, before anyone is drawn.
func look(p: Vector2):
	var crossed := last.is_finite() and last.distance_squared_to(p)>9.0
	var before = seam
	var found = nearest(p)
	if (found==null)!=(seam==null) or found!=null and found.name!=seam.name:
		var ready: bool = opened>=1.0
		put_away()
		seam = found
		var over: bool = crossed and before!=null and found!=null and found.name==before.to
		if over and joins(found) and ready:
			opened = 1.0
			coast.lamps.carry(Vector3(before.shift.x,-off_y(before),-before.shift.y))
		else:
			opened = 0.0
			if crossed and before!=null and last.distance_to(before.at)<4.0:
				melt()
		take_up()
		coast.door_moved()
	last = p
	if seam!=null:
		see_to()

func nearest(p: Vector2):
	var best = null
	var most := NEAR
	for s in map.seams:
		if s.shift==Vector2.ZERO:
			continue
		var d := p.distance_to(s.at)
		if seam!=null and s.name==seam.name:
			d -= DROP-NEAR
		if d<most and (p-s.at).dot(s["in"])<1.0 and ready_side(s,p):
			most = d
			best = s
	return best

# Above ground only from inside the cave, once the world outside is gone.
func ready_side(s: Dictionary,p: Vector2) -> bool:
	if Ground.under(p) or not joins(s):
		return true
	var here = cave_at(s.at)
	return here!=null and (here.reveal>=1.0 or here.door!=null) and here.holds(Vector3(p.x,0,-p.y)+lift(p))

func cave_at(p: Vector2):
	for tile in coast.stream.shown.values():
		if tile.key==Map.key_at(p) and tile.has_node("Props"):
			for prop in tile.get_node("Props").get_children():
				if prop.get("dug")!=null:
					return prop
	return null

func off_y(s: Dictionary) -> float:
	return map.height(s.at)-map.height(s.at+s.shift)

func _process(dt: float):
	if seam!=null and joins(seam) and opened<1.0 and far_is_dug():
		opened = minf(1.0,opened+dt*OPENS)
		for pair in _skins.values():
			for skin in pair:
				skin.set_shader_parameter("opened",opened)
		for kept in _kept:
			if kept.size()>2 and is_instance_valid(kept[0]):
				kept[0].visible = (opened>=.5)==kept[2]
	if veil:
		veil.modulate.a -= dt/MELTS
		if veil.modulate.a<=0:
			veil.get_parent().queue_free()
			veil = null

func far_is_dug() -> bool:
	var there := false
	for tile in _tiles:
		if is_instance_valid(tile) and _tiles[tile][0]:
			there = true
			var ground = tile.get_node_or_null("Ground")
			if ground and ground.has_method("dug") and not ground.dug():
				return false
	return there

# ------------------------------------------------------------ putting it together

func take_up():
	if seam==null:
		return
	off = Vector3(-seam.shift.x,off_y(seam),seam.shift.y)
	cave = null
	if joins(seam):
		for place in [seam.at,seam.at+seam.shift]:
			if not Ground.under(place):
				cave = cave_at(place)
		buttress()
	see_to()

# The walls of two floors never quite meet. Where they do not, on the side
# that can be seen, stands a rib of clay with its foot in the rubble: the
# same one from both sides, and a mark to know a doorway by.
func buttress():
	var Piece = load("res://world/pieces/hive.gd")
	var on: Vector2 = seam["in"]
	var aside := Vector2(-1,0) if absf(on.x)<absf(on.y) else Vector2(0,1)
	var wide := []
	var deep_side := Vector2.INF
	for side in [[seam.at,-.5],[seam.at+seam.shift,.5]]:
		if not Ground.under(side[0]):
			continue
		deep_side = side[0] if not deep_side.is_finite() or seam.name<seam.to else deep_side
		var d := 1.0
		while d<6.0 and map.kind_at(side[0]+on*side[1]+aside*d)!=Ground.CLIFF:
			d += .1
		wide.append(d)
	if wide.is_empty():
		return
	var first: String = seam.name if seam.name<seam.to else seam.to
	# Half of the one clay and half of the other, and damp.
	var clay: ShaderMaterial = Piece.skin("spur",Hollow.deck(Map.key_at(deep_side))).duplicate()
	clay.set_shader_parameter("earth",Tone.ink(Color(earth_at(seam.at)[0]).lerp(Color(earth_at(seam.at+seam.shift)[0]),.5).darkened(.28)))
	ribs = Node3D.new()
	add_child(ribs)
	for i in 3:
		var rib := MeshInstance3D.new()
		rib.mesh = Piece.model("spur",[3,1,2][i])
		rib.material_override = clay
		var spot: Vector2 = seam.at+aside*(wide.max()+[.10,.0,.05][i])+(on if first==seam.name else -on)*[.0,.75,-.7][i]
		var tall: float = [1.52,1.15,1.2][i]
		rib.transform = Transform3D(Basis(Vector3.UP,atan2(-aside.x,aside.y)+[.1,.5,-.4][i]).scaled(Vector3(1.25,tall,1.0)*[1.0,.9,.9][i]),Vector3(spot.x,map.height(seam.at)-.05,-spot.y))
		ribs.add_child(rib)

# The tiles come and are dug out in their own time, so this looks again
# every step, and does next to nothing when there is nothing new.
func see_to():
	var fresh := false
	for tile in coast.stream.shown.values():
		if tile.is_queued_for_deletion():
			continue
		if not _tiles.has(tile):
			var area := Rect2(Map.origin(tile.key),Vector2.ONE*Map.TILE)
			var far: bool = joins(seam) and distance(area,seam.at+seam.shift)<ABOUT
			if not far and distance(area,seam.at)>=ABOUT:
				continue
			_tiles[tile] = [far,0]
			fresh = true
			if far:
				tile.position += off
			if not Ground.deep(tile.key):
				if cave!=null and cave.get_parent().get_parent()==tile:
					only_the_cave(tile,far)
				elif joins(seam):
					put_out(tile)
				continue
			if tile.has_node("Props"):
				for node in tile.get_node("Props").find_children("*","GeometryInstance3D",true,false):
					see_to_node(node,far)
		var state: Array = _tiles[tile]
		var ground = tile.get_node_or_null("Ground")
		if ground and Ground.deep(tile.key):
			while state[1]<ground.get_child_count():
				see_to_node(ground.get_child(state[1]),state[0])
				state[1] += 1
	if fresh:
		coast.lamps.gather()

static func distance(area: Rect2,p: Vector2) -> float:
	return p.distance_to(p.clamp(area.position,area.end))

# From a cave the hive is the only thing beyond, and from the hive the cave:
# the hill, the fields and the sky are left out altogether.
func only_the_cave(tile: Node3D,far: bool):
	for child in tile.get_children():
		if child.name!="Props":
			if child is Node3D:
				put_out(child)
			continue
		for prop in child.get_children():
			if prop==cave:
				continue
			if prop.scene_file_path.begins_with("res://props/hive/") and prop.global_position.distance_to(cave.global_position)<24:
				for node in prop.find_children("*","GeometryInstance3D",true,false):
					see_to_node(node,far)
			elif prop is Node3D:
				put_out(prop)
	cave.show_through({"at":Vector2(seam.at.x,-seam.at.y),"in":Vector2(seam["in"].x,-seam["in"].y)*(1.0 if far else -1.0)})
	see_to_node(cave.room,far)

func put_out(node: Node3D):
	if node.visible:
		_kept.append([node,{"visible":true}])
		node.visible = false

func see_to_node(node: Node,far: bool):
	if not node is GeometryInstance3D or _seen_to.has(node) or not node.is_inside_tree():
		return
	_seen_to[node] = true
	var box: AABB = node.global_transform*node.get_aabb()
	var on := Vector3(seam["in"].x,0,-seam["in"].y)
	var line := Vector3(seam.at.x,0,-seam.at.y)
	var middle: float = (box.get_center()-line).dot(on)
	var half: float = absf(box.size.x*on.x)*.5+absf(box.size.z*on.z)*.5
	var crosses := absf(middle)<half+.6
	if far:
		var flat := Vector2(box.get_center().x,box.get_center().z).distance_to(Vector2(line.x,line.z))
		if middle<-half-.6 or flat-Vector2(box.size.x,box.size.z).length()*.5>ABOUT:
			put_out(node)
			return
	elif not crosses and middle<0:
		return
	var skins := []
	if node.material_override is ShaderMaterial:
		skins.append([-1,node.material_override])
	elif node is MeshInstance3D and node.mesh and not node.material_override:
		for i in node.mesh.get_surface_count():
			if node.get_surface_override_material(i)==null and node.mesh.surface_get_material(i) is ShaderMaterial:
				skins.append([i,node.mesh.surface_get_material(i)])
	var was := {}
	for pair in skins:
		if not pair[1].shader.resource_path in CUT:
			continue
		var new := skin(pair[1],far)
		if pair[0]<0:
			was.skin = pair[1]
			node.material_override = new
		else:
			was[pair[0]] = null
			node.set_surface_override_material(pair[0],new)
	if was:
		_kept.append([node,was])
	elif joins(seam) and node.visible:
		# Halos, lanterns and the like are there or not.
		if far:
			_kept.append([node,{"visible":true},true])
			node.visible = opened>=.5
		elif middle>0:
			_kept.append([node,{"visible":true},false])
			node.visible = opened<.5

# The same stuff, but only on its own side of the line.
func skin(from: ShaderMaterial,far: bool) -> ShaderMaterial:
	if not _skins.has(from):
		_skins[from] = [cut(from),cut(from)]
	var mat: ShaderMaterial = _skins[from][int(far)]
	# Both sides must measure from the same one.
	var first: bool = seam.name<seam.to
	var on := Vector2(seam["in"].x,-seam["in"].y)*(1.0 if first else -1.0)
	mat.set_shader_parameter("door",Vector4(seam.at.x,-seam.at.y,on.x,on.y))
	mat.set_shader_parameter("leads",1.0 if first else -1.0)
	mat.set_shader_parameter("beyond",float(far))
	mat.set_shader_parameter("dims",float(not joins(seam)))
	mat.set_shader_parameter("opened",opened)
	mat.set_shader_parameter("moved",-off if far else Vector3.ZERO)
	# What the clay on the other side of the line is like.
	var other: Vector2 = seam.at if far else seam.at+seam.shift
	var earth := earth_at(other)
	mat.set_shader_parameter("meets_clay",Tone.ink(Color(earth[0])))
	mat.set_shader_parameter("meets_dark",Tone.ink(Color(earth[1])))
	mat.set_shader_parameter("meets_about",Tone.ink(Color(earth[2])*earth[3]))
	for word in ["mouth","way_out"]:
		if from.get_shader_parameter(word)!=null:
			mat.set_shader_parameter(word,from.get_shader_parameter(word))
	return mat

static func earth_at(p: Vector2) -> Array:
	return Hollow.EARTHS[Hollow.deck(Map.key_at(p))] if Ground.under(p) else MOUTH_EARTH

static func cut(from: ShaderMaterial) -> ShaderMaterial:
	var path := from.shader.resource_path
	if not _shaders.has(path):
		var with := Shader.new()
		with.code = from.shader.code.replace("shader_type spatial;","shader_type spatial;\n#define DOORWAY")
		_shaders[path] = with
	var mat := ShaderMaterial.new()
	mat.shader = _shaders[path]
	mat.render_priority = from.render_priority
	for one in from.shader.get_shader_uniform_list():
		mat.set_shader_parameter(one.name,from.get_shader_parameter(one.name))
	return mat

func put_away():
	if ribs:
		ribs.queue_free()
		ribs = null
	for kept in _kept:
		var node = kept[0]
		if not is_instance_valid(node):
			continue
		for what in kept[1]:
			if what is int:
				node.set_surface_override_material(what,null)
			elif what=="skin":
				node.material_override = kept[1].skin
			else:
				node.visible = true
	_kept.clear()
	_seen_to.clear()
	for tile in _tiles:
		if is_instance_valid(tile) and _tiles[tile][0]:
			var corner := Map.origin(tile.key)
			tile.position = Vector3(corner.x,0,-corner.y)
	_tiles.clear()
	if cave!=null and is_instance_valid(cave):
		cave.show_through({})
	cave = null
	seam = null
	off = Vector3.ZERO

# ------------------------------------------------------------ the crack

# Hold the last picture over the new view and let it go.
func melt():
	if DisplayServer.get_name()=="headless":
		return
	var picture := get_viewport().get_texture().get_image()
	if not picture or picture.is_empty():
		return
	if veil:
		veil.get_parent().queue_free()
	var over := CanvasLayer.new()
	over.layer = -1
	veil = TextureRect.new()
	veil.texture = ImageTexture.create_from_image(picture)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(veil)
	add_child(over)
