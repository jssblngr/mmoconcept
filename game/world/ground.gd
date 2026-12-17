@tool
extends RefCounted

# Ground of one 64 m tile, shared by the bake (editor), the tile preview
# (editor) and the drawn ground in play.
#
# The creator paints two 128 x 128 pictures per tile, so one pixel is half a
# metre. The top of each picture is north, as in Godot's Top view.
#   <gx>_<gy>_ground.png  colours from the palette below. Water and cliff
#                         block movement; the other four are walkable.
#   <gx>_<gy>_height.png  grey: black is 0 m, white is 4 m. Gentle slopes.
# Height is kept on a 1 m grid of posts (65 x 65 per tile). A post on a
# tile edge is the average of the tiles that share it, so neighbours meet
# without a step. Water lowers the ground a little and cliff raises it.

const TILE := 64.0
const PIXELS := 128
const PIXEL := TILE/PIXELS
const POSTS := 65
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
# Soft brush edges fall to whichever colour they are closest to. Each
# distinct colour is worked out once.
static func classify(image: Image) -> PackedByteArray:
	var kinds := PackedByteArray()
	kinds.resize(PIXELS*PIXELS)
	var picture := rgba(image)
	var bytes := picture.get_data()
	var known := {}
	for row in PIXELS:
		for col in PIXELS:
			var at := (row*PIXELS+col)*4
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
			kinds[row*PIXELS+col] = known[code]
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
# edge, both 0..64): the four pixels around it, clamped at the edge.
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
			# Neighbours that share this post (east +x, south +y in rows).
			var dx := [0]
			var dy := [0]
			if i==0: dx.append(-1)
			if i==POSTS-1: dx.append(1)
			if j==0: dy.append(1)    # north edge: the tile to the north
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
			out[j*POSTS+i] = snappedf(total/count,.001)
	return out

# Height inside a tile from its posts. lx east and ln north of the tile's
# south-west corner. Follows the same two triangles per square as the mesh.
static func height(posts_: PackedFloat32Array,lx: float,ln: float) -> float:
	var u := clampf(lx,0,TILE)
	var v := clampf(TILE-ln,0,TILE)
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

# The visible ground: one square per metre, in tile space (x east, z south
# of the north edge is negative: the tile spans x 0..64, z 0..-64), with a
# one metre skirt so a raised edge never shows the sky beneath it.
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
			vertices[k] = Vector3(i,posts_[k],j-TILE)
			uvs[k] = Vector2(i,j)
			var west := posts_[j*POSTS+maxi(i-1,0)]
			var east := posts_[j*POSTS+mini(i+1,POSTS-1)]
			var north := posts_[maxi(j-1,0)*POSTS+i]
			var south := posts_[mini(j+1,POSTS-1)*POSTS+i]
			normals[k] = Vector3(west-east,2.0,north-south).normalized()
	for j in POSTS-1:
		for i in POSTS-1:
			var a := j*POSTS+i
			var b := a+1
			var d := a+POSTS
			var c := d+1
			indices.append_array([a,b,c,a,c,d])
	# Skirts: drop each edge a metre, facing outward.
	var edges := [[],[],[],[]]
	for t in POSTS:
		edges[0].append(t)                       # north, west to east
		edges[1].append(t*POSTS+POSTS-1)         # east, north to south
		edges[2].append((POSTS-1)*POSTS+POSTS-1-t) # south, east to west
		edges[3].append((POSTS-1-t)*POSTS)       # west, south to north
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

# Ground kinds as a small texture the shader reads pixel by pixel.
static func texture(kinds: PackedByteArray) -> ImageTexture:
	var data := PackedByteArray()
	data.resize(kinds.size())
	for k in kinds.size():
		data[k] = kinds[k]*40
	return ImageTexture.create_from_image(Image.create_from_data(PIXELS,PIXELS,false,Image.FORMAT_R8,data))

static var _material: ShaderMaterial

static func material(kinds: PackedByteArray,dim:=1.0) -> ShaderMaterial:
	if not _material:
		_material = ShaderMaterial.new()
		_material.shader = load("res://world/ground.gdshader")
		_material.set_shader_parameter("causeway",load("res://art/causeway.png"))
		_material.set_shader_parameter("grain",load("res://world/grain.tres"))
	var mat := _material.duplicate() as ShaderMaterial
	mat.set_shader_parameter("kinds",texture(kinds))
	mat.set_shader_parameter("dim",dim)
	return mat

static func node(posts_: PackedFloat32Array,kinds: PackedByteArray,dim:=1.0) -> MeshInstance3D:
	var land := MeshInstance3D.new()
	land.name = "Ground"
	land.mesh = mesh(posts_)
	land.material_override = material(kinds,dim)
	return land

# Baked rows of letters, north row first, back to kinds.
static func read_rows(rows: Array) -> PackedByteArray:
	return decode(rows)[0]

# Open pixels as bits, three words per row: columns 0-42, 43-85, 86-127.
# The shore scan (world/map.gd) works on these instead of single pixels.
const WORD := 43
const FULL := [(1<<43)-1,(1<<43)-1,(1<<42)-1]
static var _uniform := {}
static var _table := PackedByteArray()
static var _rows := []

# Kinds and open bits from baked rows. Rows of one kind (sea, cliff, plain
# grass) are common and taken whole.
static func decode(rows: Array) -> Array:
	if _table.is_empty():
		_table.resize(256)
		for k in LETTERS.length():
			_table[LETTERS.unicode_at(k)] = k
			_uniform[LETTERS[k].repeat(PIXELS)] = k
			var same := PackedByteArray()
			same.resize(PIXELS)
			same.fill(k)
			_rows.append(same)
	var kinds := PackedByteArray()
	var open := PackedInt64Array()
	open.resize(PIXELS*3)
	for row in PIXELS:
		var line: String = rows[row]
		var u = _uniform.get(line)
		if u!=null:
			kinds.append_array(_rows[u])
			if not blocking(u):
				open[row*3] = FULL[0]
				open[row*3+1] = FULL[1]
				open[row*3+2] = FULL[2]
			continue
		var bytes := line.to_ascii_buffer()
		var words := [0,0,0]
		for w in 3:
			var bits := 0
			for col in range(w*WORD,mini(w*WORD+WORD,PIXELS)):
				var k := _table[bytes[col]]
				bytes[col] = k
				if k!=WATER and k!=CLIFF:
					bits |= 1<<(col-w*WORD)
			open[row*3+w] = bits
		kinds.append_array(bytes)
	return [kinds,open]

static func write_rows(kinds: PackedByteArray) -> Array:
	var rows := []
	for row in PIXELS:
		var line := ""
		for col in PIXELS:
			line += LETTERS[kinds[row*PIXELS+col]]
		rows.append(line)
	return rows
