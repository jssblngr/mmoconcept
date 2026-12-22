@tool
extends RefCounted

# Ground of one 192 m authoring tile (0.42 Penobay Reach), shared by the bake
# (editor), the tile preview (editor) and the drawn ground in play.
#
# The creator paints two 192 x 192 pictures per tile (1.0 m per pixel).
# The top of each picture is north, as in Godot's Top view.
#   <gx>_<gy>_ground.png  colours from the palette below. Water and cliff
#                         block movement; the other four are walkable.
#   <gx>_<gy>_height.png  grey: black is 0 m, white is 4 m. Gentle slopes.
# Height is kept on a 2 m grid of posts (97 x 97 per tile). A post on a
# tile edge is the average of the tiles that share it, so neighbours meet
# without a step. Water lowers the ground a little and cliff raises it.
#
# The lie of the whole land is one regional picture, world/relief.png:
# one pixel is 8 m, the bottom-left corner is the south-west corner of tile
# 0_0, black is 0 m (the sea) and white is 64 m. It is added to every tile's
# own height, so the tile pictures keep their small detail and hills/valleys
# are painted once at regional scale.
#
# Client rendering splits each 192 m tile into a 3 x 3 grid of 64 m x 64 m
# sub-meshes so Godot frustum-culls offscreen patches cleanly on the M1 Air.

const TILE := 192.0
const PIXELS := 192
const PIXEL := TILE/PIXELS
const POST_STEP := 2.0
const POSTS := 97
const SUB_TILES := 3
const SUB_POSTS := 33
const HIGHEST := 4.0
const WATER_DIP := .45
const CLIFF_RISE := 1.4
# Letters used in baked files, in palette order. Deck is never painted: the
# bake lays it where a bridge or pier prop spans water, so travellers and
# creatures can cross. It is drawn as the water beneath.
const LETTERS := "gecswxd"
const NAMES := ["grass","earth","cobbles","sand","water","cliff","deck"]
const PALETTE := [Color8(90,140,50),Color8(140,95,55),Color8(160,160,160),
	Color8(230,210,140),Color8(40,80,200),Color8(60,55,50)]
const GRASS := 0
const EARTH := 1
const COBBLES := 2
const SAND := 3
const WATER := 4
const CLIFF := 5
const DECK := 6

static func blocking(kind: int) -> bool:
	return kind==WATER or kind==CLIFF

# Nearest palette colour for every pixel, row by row from the north edge.
static func classify(image: Image) -> PackedByteArray:
	var w := image.get_width()
	var h := image.get_height()
	var kinds := PackedByteArray()
	kinds.resize(w*h)
	var picture := rgba(image)
	var bytes := picture.get_data()
	var known := {}
	for row in h:
		for col in w:
			var at := (row*w+col)*4
			var code := bytes.decode_u32(at)
			if not known.has(code):
				var c := picture.get_pixel(col,row)
				var best := 0
				if c.a>=.5:
					var nearest := INF
					for k in PALETTE.size():
						var p: Color = PALETTE[k]
						var d := (c.r-p.r)*(c.r-p.r)+(c.g-p.g)*(c.g-p.g)+(c.b-p.b)*(c.b-p.b)
						if d<nearest:
							nearest = d
							best = k
				known[code] = best
			kinds[row*w+col] = known[code]
	return kinds

static func rgba(image: Image) -> Image:
	var picture := image.duplicate() as Image
	if picture.is_compressed():
		picture.decompress()
	picture.convert(Image.FORMAT_RGBA8)
	return picture

static func elevations(image: Image) -> PackedFloat32Array:
	var heights := PackedFloat32Array()
	heights.resize(PIXELS*PIXELS)
	var picture := rgba(image)
	var bytes := picture.get_data()
	var known := {}
	for row in PIXELS:
		for col in PIXELS:
			var code := bytes.decode_u32((row*PIXELS+col)*4) & 0xFFFFFF
			if not known.has(code):
				var c := picture.get_pixel(col,row)
				known[code] = (c.r+c.g+c.b)/3.0*HIGHEST
			heights[row*PIXELS+col] = known[code]
	return heights

# The height this tile alone gives a post (i east, j south from the north
# edge, both 0..96): the four pixels around it (2 pixels per post), clamped.
static func post(kinds: PackedByteArray,heights: PackedFloat32Array,i: int,j: int) -> float:
	var total := 0.0
	for row in [j*2-1,j*2]:
		for col in [i*2-1,i*2]:
			var index := clampi(row,0,PIXELS-1)*PIXELS+clampi(col,0,PIXELS-1)
			total += heights[index]
			if kinds[index]==WATER or kinds[index]==DECK:
				total -= WATER_DIP
			elif kinds[index]==CLIFF:
				total += CLIFF_RISE
	return total*.25

# ------------------------------------------------------------ the lie of the land

const RELIEF := "res://world/relief.png"
const RELIEF_STEP := 8.0
const RELIEF_HIGHEST := 64.0
const MACRO_GROUND := "res://world/macro_ground.png"
const MACRO_STEP := 4.0
static var _relief := PackedFloat32Array()
static var _relief_size := Vector2i.ZERO
static var _relief_read := false

static func relief_reset():
	_relief_read = false

static func relief_heights(image: Image) -> PackedFloat32Array:
	var picture := rgba(image)
	var bytes := picture.get_data()
	var out := PackedFloat32Array()
	out.resize(picture.get_width()*picture.get_height())
	for k in out.size():
		out[k] = (bytes[k*4]*256+bytes[k*4+1])/65535.0*RELIEF_HIGHEST
	return out

static func relief_bytes(h: float) -> Vector3i:
	var v := clampi(roundi(h/RELIEF_HIGHEST*65535.0),0,65535)
	return Vector3i(v>>8,v&0xFF,v>>8)

static func load_relief():
	_relief_read = true
	_relief = PackedFloat32Array()
	_relief_size = Vector2i.ZERO
	if not FileAccess.file_exists(RELIEF):
		return
	var image := Image.new()
	if image.load(ProjectSettings.globalize_path(RELIEF))!=OK:
		return
	_relief_size = image.get_size()
	_relief = relief_heights(image)

static func relief_size() -> Vector2i:
	if not _relief_read:
		load_relief()
	return _relief_size

static func relief_extent() -> Rect2:
	var sz := relief_size()
	if sz==Vector2i.ZERO:
		return Rect2()
	return Rect2(Vector2.ZERO,Vector2(sz)*RELIEF_STEP)

# The relief x metres east and n metres north of the world's south-west
# corner. Smooth between pixels (cubic B-spline).
static func relief_at(x: float,n: float) -> float:
	if not _relief_read:
		load_relief()
	if _relief.is_empty():
		return 0.0
	var w := _relief_size.x
	var h := _relief_size.y
	var fx := x/RELIEF_STEP-.5
	var fy := (h*RELIEF_STEP-n)/RELIEF_STEP-.5
	var ix := floori(fx)
	var iy := floori(fy)
	var tx := fx-ix
	var ty := fy-iy
	var wx := [(1-tx)*(1-tx)*(1-tx)/6.0,(3*tx*tx*tx-6*tx*tx+4)/6.0,(-3*tx*tx*tx+3*tx*tx+3*tx+1)/6.0,tx*tx*tx/6.0]
	var wy := [(1-ty)*(1-ty)*(1-ty)/6.0,(3*ty*ty*ty-6*ty*ty+4)/6.0,(-3*ty*ty*ty+3*ty*ty+3*ty+1)/6.0,ty*ty*ty/6.0]
	var total := 0.0
	for b in 4:
		var row := clampi(iy-1+b,0,h-1)*w
		var line := 0.0
		for a in 4:
			line += _relief[row+clampi(ix-1+a,0,w-1)]*wx[a]
		total += line*wy[b]
	return total

# Posts for one tile. sources maps a tile key to [kinds, heights] for every
# tile that has pictures, so edge posts can be shared with neighbours.
static func posts(key: Vector2i,sources: Dictionary) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(POSTS*POSTS)
	var own: Array = sources[key]
	for j in POSTS:
		for i in POSTS:
			var total: float = post(own[0],own[1],i,j)
			var count := 1
			var dx := [0]
			var dy := [0]
			if i==0: dx.append(-1)
			if i==POSTS-1: dx.append(1)
			if j==0: dy.append(1)
			if j==POSTS-1: dy.append(-1)
			for x in dx:
				for y in dy:
					if x==0 and y==0:
						continue
					var other := key+Vector2i(x,y)
					if not sources.has(other):
						continue
					var them: Array = sources[other]
					total += post(them[0],them[1],i-x*(POSTS-1),j+y*(POSTS-1))
					count += 1
			out[j*POSTS+i] = snappedf(total/count+relief_at(key.x*TILE+i*POST_STEP,(key.y+1)*TILE-j*POST_STEP),.001)
	return out

# Height inside a tile from its posts. lx east and ln north of the tile's
# south-west corner. Follows the same two triangles per square as the mesh.
static func height(posts_: PackedFloat32Array,lx: float,ln: float) -> float:
	var u := clampf(lx/POST_STEP,0,POSTS-1)
	var v := clampf((TILE-ln)/POST_STEP,0,POSTS-1)
	var i := mini(int(u),POSTS-2)
	var j := mini(int(v),POSTS-2)
	var fu := u-i
	var fv := v-j
	var a := posts_[j*POSTS+i]
	var b := posts_[j*POSTS+i+1]
	var c := posts_[(j+1)*POSTS+i+1]
	var d := posts_[(j+1)*POSTS+i]
	if fu>=fv:
		return a+(b-a)*fu+(c-b)*fv
	return a+(d-a)*fv+(c-d)*fu

# One 64 m x 64 m sub-mesh of a 192 m tile (sx, sy in 0..2), with a 1 m skirt
# so neighbouring patches never show sky cracks and Godot frustum-culls cleanly.
static func sub_mesh(posts_: PackedFloat32Array,sx: int,sy: int) -> ArrayMesh:
	var step := SUB_POSTS-1
	var i0 := sx*step
	var j0 := sy*step
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	vertices.resize(SUB_POSTS*SUB_POSTS)
	normals.resize(SUB_POSTS*SUB_POSTS)
	uvs.resize(SUB_POSTS*SUB_POSTS)
	for lj in SUB_POSTS:
		var j := j0+lj
		for li in SUB_POSTS:
			var i := i0+li
			var k := lj*SUB_POSTS+li
			var px := i*POST_STEP
			var pz := j*POST_STEP
			vertices[k] = Vector3(px,posts_[j*POSTS+i],pz-TILE)
			uvs[k] = Vector2(px,pz)
			var west := posts_[j*POSTS+maxi(i-1,0)]
			var east := posts_[j*POSTS+mini(i+1,POSTS-1)]
			var north := posts_[maxi(j-1,0)*POSTS+i]
			var south := posts_[mini(j+1,POSTS-1)*POSTS+i]
			normals[k] = Vector3(west-east,2.0*POST_STEP,north-south).normalized()
	for lj in SUB_POSTS-1:
		for li in SUB_POSTS-1:
			var a := lj*SUB_POSTS+li
			var b := a+1
			var d := a+SUB_POSTS
			var c := d+1
			indices.append_array([a,b,c,a,c,d])
	# Skirts around the sub-patch outer edges.
	var edges := [[],[],[],[]]
	for t in SUB_POSTS:
		edges[0].append(t)
		edges[1].append(t*SUB_POSTS+SUB_POSTS-1)
		edges[2].append((SUB_POSTS-1)*SUB_POSTS+SUB_POSTS-1-t)
		edges[3].append((SUB_POSTS-1-t)*SUB_POSTS)
	for edge in edges:
		var start := vertices.size()
		for k in edge:
			var top: Vector3 = vertices[k]
			vertices.append(top)
			vertices.append(Vector3(top.x,top.y-1.0,top.z))
			normals.append(Vector3.UP)
			normals.append(Vector3.UP)
			uvs.append(uvs[k])
			uvs.append(uvs[k])
		for t in edge.size()-1:
			var a: int = start+t*2
			indices.append_array([a,a+2,a+1,a+1,a+2,a+3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return out

# Full tile mesh (used by editor preview collision snapping).
static func mesh(posts_: PackedFloat32Array) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	vertices.resize(POSTS*POSTS)
	normals.resize(POSTS*POSTS)
	uvs.resize(POSTS*POSTS)
	for j in POSTS:
		for i in POSTS:
			var k := j*POSTS+i
			var px := i*POST_STEP
			var pz := j*POST_STEP
			vertices[k] = Vector3(px,posts_[k],pz-TILE)
			uvs[k] = Vector2(px,pz)
			var west := posts_[j*POSTS+maxi(i-1,0)]
			var east := posts_[j*POSTS+mini(i+1,POSTS-1)]
			var north := posts_[maxi(j-1,0)*POSTS+i]
			var south := posts_[mini(j+1,POSTS-1)*POSTS+i]
			normals[k] = Vector3(west-east,2.0*POST_STEP,north-south).normalized()
	for j in POSTS-1:
		for i in POSTS-1:
			var a := j*POSTS+i
			var b := a+1
			var d := a+POSTS
			var c := d+1
			indices.append_array([a,b,c,a,c,d])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return out

# Ground kinds as a small texture the shader reads pixel by pixel.
static func texture(kinds: PackedByteArray) -> ImageTexture:
	var data := PackedByteArray()
	data.resize(kinds.size())
	for k in kinds.size():
		data[k] = kinds[k]*40
	return ImageTexture.create_from_image(Image.create_from_data(PIXELS,PIXELS,false,Image.FORMAT_R8,data))

# How the water moves (tools/penobay/water.py). A world without the picture
# gets still ponds wherever water is painted.
# The same for the whole region at four metres a pixel (0.48).
static func water_far() -> Texture2D:
	if ResourceLoader.exists("res://world/water_far.png"):
		return load("res://world/water_far.png")
	return null

static func water_map() -> Texture2D:
	if ResourceLoader.exists("res://world/water.png"):
		return load("res://world/water.png")
	var still := Image.create_empty(1,1,false,Image.FORMAT_RGBA8)
	still.set_pixel(0,0,Color8(128,128,0,128))
	return ImageTexture.create_from_image(still)

# What grows where: red broadleaf litter, green spruce needles, blue marsh,
# alpha heath, 8 m a pixel. A world without the picture is open meadow.
const BIOME := "res://world/biome.png"
static func biome_map() -> Texture2D:
	if ResourceLoader.exists(BIOME):
		return load(BIOME)
	return ImageTexture.create_from_image(Image.create_empty(1,1,false,Image.FORMAT_RGBA8))

# The bare earth of a tile, blurred over about 3 m. The shader finds the
# middle of a lane in it, for wheel ruts and the grass between them.
static func lanes(kinds: PackedByteArray) -> ImageTexture:
	var data := PackedByteArray()
	data.resize(kinds.size())
	var at := kinds.find(EARTH)
	while at>=0:
		data[at] = 255
		at = kinds.find(EARTH,at+1)
	var image := Image.create_from_data(PIXELS,PIXELS,false,Image.FORMAT_R8,data)
	image.resize(PIXELS/3,PIXELS/3,Image.INTERPOLATE_LANCZOS)
	image.resize(PIXELS,PIXELS,Image.INTERPOLATE_CUBIC)
	return ImageTexture.create_from_image(image)

static var _material: ShaderMaterial

static func material(kinds: PackedByteArray,dim:=1.0) -> ShaderMaterial:
	if not _material:
		_material = ShaderMaterial.new()
		_material.shader = load("res://world/ground.gdshader")
		_material.set_shader_parameter("causeway",load("res://art/causeway.png"))
		_material.set_shader_parameter("grain",load("res://world/grain.tres"))
		_material.set_shader_parameter("water_map",water_map())
		_material.set_shader_parameter("water_far",water_far())
		_material.set_shader_parameter("biome",biome_map())
		_material.set_shader_parameter("floors",load("res://art/flora/floors.webp"))
	var mat := _material.duplicate() as ShaderMaterial
	mat.set_shader_parameter("kinds",texture(kinds))
	mat.set_shader_parameter("lanes",lanes(kinds))
	mat.set_shader_parameter("dim",dim)
	mat.set_shader_parameter("pixel_size",PIXEL)
	return mat

# Returns a Node3D holding a 3 x 3 grid of 64 m x 64 m ground sub-meshes.
static func node(posts_: PackedFloat32Array,kinds: PackedByteArray,dim:=1.0) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Ground"
	var mat := material(kinds,dim)
	for sy in SUB_TILES:
		for sx in SUB_TILES:
			var patch := MeshInstance3D.new()
			patch.name = "Patch_%d_%d" % [sx,sy]
			patch.mesh = sub_mesh(posts_,sx,sy)
			patch.material_override = mat
			holder.add_child(patch)
	return holder

# Baked rows of letters, north row first, back to kinds.
static func read_rows(rows: Array) -> PackedByteArray:
	return decode(rows)[0]

# Open pixels as bits, four words of 48 bits per row (4 * 48 = 192 exact).
const WORDS := 4
const WORD := 48
const FULL := [(1<<48)-1,(1<<48)-1,(1<<48)-1,(1<<48)-1]
static var _uniform := {}
static var _table := PackedByteArray()
static var _rows := []

static func _init_tables():
	if not _table.is_empty():
		return
	_table.resize(256)
	for k in LETTERS.length():
		_table[LETTERS.unicode_at(k)] = k
		_uniform[LETTERS[k].repeat(PIXELS)] = k
		_uniform["%d%s" % [PIXELS,LETTERS[k]]] = k
		var same := PackedByteArray()
		same.resize(PIXELS)
		same.fill(k)
		_rows.append(same)

# Expand one RLE ground row (e.g. "40w12s140g") or raw 192-char row into bytes.
static func _expand_row(line: String) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(PIXELS)
	if line.length()==PIXELS and not (line.unicode_at(0)>=48 and line.unicode_at(0)<=57):
		var raw := line.to_ascii_buffer()
		for c in PIXELS:
			out[c] = _table[raw[c]]
		return out
	var pos := 0
	var col := 0
	var n := line.length()
	while pos<n and col<PIXELS:
		var count := 0
		while pos<n:
			var ch := line.unicode_at(pos)
			if ch>=48 and ch<=57:
				count = count*10+(ch-48)
				pos += 1
			else:
				break
		if pos>=n:
			break
		if count==0:
			count = 1
		var k := _table[line.unicode_at(pos)]
		pos += 1
		var limit := mini(col+count,PIXELS)
		for c in range(col,limit):
			out[c] = k
		col = limit
	return out

# Kinds and open bits from baked rows (supports both RLE and raw strings).
static func decode(rows: Array) -> Array:
	_init_tables()
	var kinds := PackedByteArray()
	var open := PackedInt64Array()
	open.resize(PIXELS*WORDS)
	for row in PIXELS:
		var line: String = rows[row]
		var u = _uniform.get(line)
		if u!=null:
			kinds.append_array(_rows[u])
			if not blocking(u):
				for w in WORDS:
					open[row*WORDS+w] = FULL[w]
			continue
		var bytes := _expand_row(line)
		for w in WORDS:
			var bits := 0
			var base := w*WORD
			for b in WORD:
				var k := bytes[base+b]
				if k!=WATER and k!=CLIFF:
					bits |= 1<<b
			open[row*WORDS+w] = bits
		kinds.append_array(bytes)
	return [kinds,open]

# Compact deterministic RLE ground rows: e.g. "192g" or "40w12s140g".
static func write_rows(kinds: PackedByteArray) -> Array:
	var rows := []
	for row in PIXELS:
		var parts := PackedStringArray()
		var base := row*PIXELS
		var col := 0
		while col<PIXELS:
			var k := kinds[base+col]
			var run := 1
			while col+run<PIXELS and kinds[base+col+run]==k:
				run += 1
			parts.append(("%d%s" % [run,LETTERS[k]]) if run>1 else LETTERS[k])
			col += run
		rows.append("".join(parts))
	return rows

# Compact deterministic delta + RLE heights (centimetres): "400,0*96".
static func write_heights(posts_: PackedFloat32Array) -> Array:
	var rows := []
	for j in POSTS:
		var base := j*POSTS
		var prev := int(round(posts_[base]*100.0))
		var parts := PackedStringArray([str(prev)])
		var i := 1
		while i<POSTS:
			var cur := int(round(posts_[base+i]*100.0))
			var d := cur-prev
			prev = cur
			var run := 1
			while i+run<POSTS:
				var nxt := int(round(posts_[base+i+run]*100.0))
				if nxt-prev!=d:
					break
				prev = nxt
				run += 1
			parts.append(("%d*%d" % [d,run]) if run>1 else str(d))
			i += run
		rows.append(",".join(parts))
	return rows

# Decode either compact delta+RLE strings or legacy int arrays into posts.
static func decode_heights(rows: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(POSTS*POSTS)
	for j in POSTS:
		var base := j*POSTS
		var r = rows[j]
		if r is Array:
			for i in POSTS:
				out[base+i] = float(r[i])/100.0
			continue
		var parts := String(r).split(",")
		var val := int(parts[0])
		out[base] = float(val)/100.0
		var i := 1
		for p in range(1,parts.size()):
			var tok: String = parts[p]
			var star := tok.find("*")
			if star>=0:
				var d := int(tok.substr(0,star))
				var run := int(tok.substr(star+1))
				for _k in run:
					if i>=POSTS:
						break
					val += d
					out[base+i] = float(val)/100.0
					i += 1
			else:
				if i>=POSTS:
					break
				val += int(tok)
				out[base+i] = float(val)/100.0
				i += 1
	return out
