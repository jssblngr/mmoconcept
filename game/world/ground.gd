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
# Underground (0.49): tiles from column DEEP on lie far off to the side of the
# map and are the inside of a hive or a mine (world/hollow.gd draws them).
# Cliff there is solid earth and everything else is dug out, so painting earth
# digs a tunnel. No relief is added, and since tunnels go down a long way their
# height picture is read like relief.png: red is the coarse part and green the
# fine, black is 0 m and white is 64 m. Travellers cross to and from the
# surface, and from one depth to the next, at seam markers.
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
const DEEP := 64

# Whether a tile, or a place on the map, is under the ground.
static func deep(key: Vector2i) -> bool:
	return key.x>=DEEP

static func under(p: Vector2) -> bool:
	return p.x>=DEEP*TILE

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

static func elevations(image: Image,buried:=false) -> PackedFloat32Array:
	if buried:
		return relief_heights(image)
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
static func post(kinds: PackedByteArray,heights: PackedFloat32Array,i: int,j: int,rise:=CLIFF_RISE) -> float:
	var total := 0.0
	for row in [j*2-1,j*2]:
		for col in [i*2-1,i*2]:
			var index := clampi(row,0,PIXELS-1)*PIXELS+clampi(col,0,PIXELS-1)
			total += heights[index]
			if kinds[index]==WATER or kinds[index]==DECK:
				total -= WATER_DIP
			elif kinds[index]==CLIFF:
				total += rise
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
	var buried := deep(key)
	var rise := 0.0 if buried else CLIFF_RISE
	for j in POSTS:
		for i in POSTS:
			var total: float = post(own[0],own[1],i,j,rise)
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
					total += post(them[0],them[1],i-x*(POSTS-1),j+y*(POSTS-1),rise)
					count += 1
			var lie := 0.0 if buried else relief_at(key.x*TILE+i*POST_STEP,(key.y+1)*TILE-j*POST_STEP)
			out[j*POSTS+i] = snappedf(total/count+lie,.001)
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
# Where a patch's posts stand, row by row from its north-west corner.
static func sub_posts(posts_: PackedFloat32Array,sx: int,sy: int) -> PackedVector3Array:
	var i0 := sx*(SUB_POSTS-1)
	var j0 := sy*(SUB_POSTS-1)
	var out := PackedVector3Array()
	out.resize(SUB_POSTS*SUB_POSTS)
	var k := 0
	for j in range(j0,j0+SUB_POSTS):
		for i in range(i0,i0+SUB_POSTS):
			out[k] = Vector3(i*POST_STEP,posts_[j*POSTS+i],j*POST_STEP-TILE)
			k += 1
	return out

# What is the same for this patch in every tile: its uvs, and how its posts
# are joined, skirts included. Worked out once (0.54).
static var _weave := {}
static func weave(sx: int,sy: int) -> Array:
	var key := Vector2i(sx,sy)
	if _weave.has(key):
		return _weave[key]
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for lj in SUB_POSTS:
		for li in SUB_POSTS:
			uvs.append(Vector2((sx*(SUB_POSTS-1)+li)*POST_STEP,(sy*(SUB_POSTS-1)+lj)*POST_STEP))
	for lj in SUB_POSTS-1:
		for li in SUB_POSTS-1:
			var a := lj*SUB_POSTS+li
			var b := a+1
			var d := a+SUB_POSTS
			var c := d+1
			indices.append_array([a,b,c,a,c,d])
	# Skirts around the sub-patch outer edges.
	var rim := PackedInt32Array()
	for t in SUB_POSTS:
		rim.append(t)
	for t in SUB_POSTS:
		rim.append(t*SUB_POSTS+SUB_POSTS-1)
	for t in SUB_POSTS:
		rim.append((SUB_POSTS-1)*SUB_POSTS+SUB_POSTS-1-t)
	for t in SUB_POSTS:
		rim.append((SUB_POSTS-1-t)*SUB_POSTS)
	for r in rim.size():
		uvs.append(uvs[rim[r]])
		uvs.append(uvs[rim[r]])
		if r%SUB_POSTS<SUB_POSTS-1:
			var a := SUB_POSTS*SUB_POSTS+r*2
			indices.append_array([a,a+2,a+1,a+1,a+2,a+3])
	_weave[key] = [uvs,indices,rim]
	return _weave[key]

static func sub_arrays(posts_: PackedFloat32Array,sx: int,sy: int,vertices: PackedVector3Array) -> Array:
	vertices = vertices.duplicate()   # the skirts below are this mesh's own
	var same := weave(sx,sy)
	var i0 := sx*(SUB_POSTS-1)
	var j0 := sy*(SUB_POSTS-1)
	var normals := PackedVector3Array()
	normals.resize(SUB_POSTS*SUB_POSTS)
	var k := 0
	for j in range(j0,j0+SUB_POSTS):
		var up := maxi(j-1,0)*POSTS
		var down := mini(j+1,POSTS-1)*POSTS
		for i in range(i0,i0+SUB_POSTS):
			normals[k] = Vector3(posts_[j*POSTS+maxi(i-1,0)]-posts_[j*POSTS+mini(i+1,POSTS-1)],2.0*POST_STEP,posts_[up+i]-posts_[down+i]).normalized()
			k += 1
	for r in same[2]:
		var top: Vector3 = vertices[r]
		vertices.append(top)
		vertices.append(Vector3(top.x,top.y-1.0,top.z))
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = same[0]
	arrays[Mesh.ARRAY_INDEX] = same[1]
	return arrays

static func made(arrays: Array) -> ArrayMesh:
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
static func picture(kinds: PackedByteArray) -> Image:
	var data := PackedByteArray()
	data.resize(kinds.size())
	for k in kinds.size():
		data[k] = kinds[k]*40
	return Image.create_from_data(PIXELS,PIXELS,false,Image.FORMAT_R8,data)

# The picture below for the whole region, at four metres a pixel (0.48).
static func water_far() -> Texture2D:
	if ResourceLoader.exists("res://world/water_far.png"):
		return load("res://world/water_far.png")
	return null

# How the water moves (tools/penobay/water.py). A world without the picture
# gets still ponds wherever water is painted.
static func water_map() -> Texture2D:
	if ResourceLoader.exists("res://world/water.png"):
		return load("res://world/water.png")
	var still := Image.create_empty(1,1,false,Image.FORMAT_RGBA8)
	still.set_pixel(0,0,Color8(128,128,0,128))
	return ImageTexture.create_from_image(still)

# What grows where: red broadleaf litter, green spruce needles, blue marsh,
# alpha heath, 8 m a pixel. A world without the picture is open meadow.
const STONY := Vector2(4150,6820)
const BIOME := "res://world/biome.png"
static func biome_map() -> Texture2D:
	if ResourceLoader.exists(BIOME):
		return load(BIOME)
	return ImageTexture.create_from_image(Image.create_empty(1,1,false,Image.FORMAT_RGBA8))

# The bare earth of a tile, blurred over about 3 m. The shader finds the
# middle of a lane in it, for wheel ruts and the grass between them.
static func lanes(kinds: PackedByteArray) -> Image:
	var data := PackedByteArray()
	data.resize(kinds.size())
	var at := kinds.find(EARTH)
	while at>=0:
		data[at] = 255
		at = kinds.find(EARTH,at+1)
	var image := Image.create_from_data(PIXELS,PIXELS,false,Image.FORMAT_R8,data)
	image.resize(PIXELS/3,PIXELS/3,Image.INTERPOLATE_LANCZOS)
	image.resize(PIXELS,PIXELS,Image.INTERPOLATE_CUBIC)
	return image

static var _material: ShaderMaterial
static var _surface: ShaderMaterial
static var _charts := []
static var _still: ImageTexture

# What every water shader reads. sea.gd paints the moving pictures; in the
# editor there is no sea, and the water lies level.
static func wet(mat: ShaderMaterial):
	if not _still:
		var level := Image.create_empty(1,1,false,Image.FORMAT_RGBA8)
		level.set_pixel(0,0,Color(.5,.5,.5,.5))
		_still = ImageTexture.create_from_image(level)
	mat.set_shader_parameter("water_map",water_map())
	mat.set_shader_parameter("water_far",water_far())
	mat.set_shader_parameter("foam",load("res://art/foam.png"))
	mat.set_shader_parameter("waves",_still)
	mat.set_shader_parameter("glare",_still)

# The one material of all water's surface (world/water.gdshader).
static func surface() -> ShaderMaterial:
	if not _surface:
		_surface = ShaderMaterial.new()
		_surface.shader = load("res://world/water.gdshader")
		# Under every other clear thing: flames, glows, contact shades.
		_surface.render_priority = -100
		wet(_surface)
	return _surface

# The moving pictures, for everything made from now on as well.
static func stir(waves: Texture2D,glare: Texture2D):
	material_base().set_shader_parameter("waves",waves)
	material_base().set_shader_parameter("glare",glare)
	surface().set_shader_parameter("waves",waves)

static func material(kinds: Image,lanes_: Image,dim:=1.0) -> ShaderMaterial:
	var mat := material_base().duplicate() as ShaderMaterial
	mat.set_shader_parameter("kinds",ImageTexture.create_from_image(kinds))
	mat.set_shader_parameter("lanes",ImageTexture.create_from_image(lanes_))
	mat.set_shader_parameter("dim",dim)
	mat.set_shader_parameter("pixel_size",PIXEL)
	return mat

static func material_base() -> ShaderMaterial:
	if not _material:
		_material = ShaderMaterial.new()
		_material.shader = load("res://world/ground.gdshader")
		_material.set_shader_parameter("causeway",load("res://art/causeway.png"))
		_material.set_shader_parameter("grain",load("res://world/grain.tres"))
		_material.set_shader_parameter("shingle",load("res://art/textures/shingle/color.jpg"))
		_material.set_shader_parameter("biome",biome_map())
		# Where the rivers' landings are, 8 m to a pixel from STONY's north-west (tools/penobay/banks.py).
		var stony: Texture2D = load("res://world/shingle.png")
		_material.set_shader_parameter("stony",stony)
		_material.set_shader_parameter("stony_box",Vector4(STONY.x,STONY.y,stony.get_width()*8,stony.get_height()*8))
		_material.set_shader_parameter("floors",load("res://art/flora/floors.webp"))
		wet(_material)
	return _material

# The ground each picture of the water covers, the finer one first.
const NEAR := Rect2(384,1728,2112,4800)
const FAR := Rect2(0,0,7680,10752)
const SEAM := 12.0            # they trade places this far inside the finer one

# x, y the current (east, north, metres a second), z metres out from the shore
# (land is negative), w how open to the ocean, or below 0 how broken the river
# is. water_at in art/water.gdshaderinc reads the same pictures the same way.
static func water_here(p: Vector2) -> Vector4:
	if _charts.is_empty():
		for picture in [water_map(),water_far()]:
			var image: Image = picture.get_image() if picture else null
			if image and image.get_width()>1:
				if image.is_compressed():
					image.decompress()
				image.convert(Image.FORMAT_RGBA8)
			else:
				image = null
			_charts.append(image)
	var fine: bool = _charts[0]!=null and NEAR.grow(-SEAM if _charts[1] else 0.0).has_point(p)
	var chart: Image = _charts[0 if fine else 1]
	var over := NEAR if fine else FAR
	if not chart or not over.has_point(p):
		return Vector4(0,0,47,1.0 if p.x<(FAR if _charts[1] else NEAR).position.x else 0.0)
	# The southern edge itself belongs to the last row.
	var c := chart.get_pixel(int((p.x-over.position.x)/over.size.x*chart.get_width()),mini(int((over.end.y-p.y)/over.size.y*chart.get_height()),chart.get_height()-1))
	return Vector4((c.r8-128)*.0315,(c.g8-128)*.0315,c.b8*.25-16.0,(c.a8-128)/127.0)

# Metres from the shore at a place (land is negative). Off the map to the west
# is the ocean; off it anywhere else, only what is painted counts.
static func from_shore(east: float,north: float) -> float:
	var here := water_here(Vector2(east,north))
	var charted: bool = _charts[0]!=null and (FAR if _charts[1] else NEAR).has_point(Vector2(east,north))
	return here.z if charted or here.w>0 else -16.0

# The water's surface over one patch, or null where it is dry. Only squares
# that water, tide or surf can reach, so dry land pays nothing for it.
const REACH := 13.0
static var _squares := []
static var _paint := PackedColorArray()
static func _init_water():
	var step := SUB_POSTS-1
	if _squares.is_empty():
		# The posts of each square four metres wide, and each kind's colour.
		for j in range(0,step,2):
			for i in range(0,step,2):
				var square := PackedInt32Array()
				for corner in [0,1,SUB_POSTS,SUB_POSTS+1]:
					var a: int = j*SUB_POSTS+i+corner
					square.append_array([a,a+1,a+SUB_POSTS+1,a,a+SUB_POSTS+1,a+SUB_POSTS])
				_squares.append(square)
		for kind in NAMES.size():
			_paint.append(Color(1.0 if kind==WATER or kind==DECK else 0.0,1.0 if kind==CLIFF else 0.0,0))

static func water_arrays(vertices: PackedVector3Array,kinds: PackedByteArray,key: Vector2i,sx: int,sy: int) -> Array:
	var step := SUB_POSTS-1
	var west := key.x*TILE+sx*step*POST_STEP
	var north := (key.y+1)*TILE-sy*step*POST_STEP
	var indices := PackedInt32Array()
	var n := 0
	for j in range(0,step,2):
		for i in range(0,step,2):
			var reached := from_shore(west+i*2+2,north-j*2-2)>-REACH
			if not reached:
				var at := ((sy*step+j)*2+2)*PIXELS+(sx*step+i)*2
				for d in 4:
					var k := kinds[at-PIXELS*(d&1)+d]
					reached = reached or k==WATER or k==DECK
			if reached:
				indices.append_array(_squares[n])
			n += 1
	if indices.is_empty():
		return []
	var colours := PackedColorArray()
	colours.resize(vertices.size())
	n = 0
	for b in SUB_POSTS:
		var row := mini((sy*step+b)*2,PIXELS-1)*PIXELS
		for a in SUB_POSTS:
			colours[n] = _paint[kinds[row+mini((sx*step+a)*2,PIXELS-1)]]
			n += 1
	vertices = level_at_rock(vertices,colours)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays

# The surface lies on the ground's posts, so a rock face by a river would draw the water up
# after it (0.98). Posts of rock beside a post of water, and clearly over it, get the
# water's height instead and count as water: it runs level into the rock, which hides it.
# So does a post of water that the rock next to it has lifted.
const CLEAR := .6
const LIFTED := .1
static func level_at_rock(vertices: PackedVector3Array,colours: PackedColorArray) -> PackedVector3Array:
	var was := colours.duplicate()
	var level := vertices.duplicate()      # the ground's own mesh uses these too
	for rock in [false,true]:              # the lifted water first, then the rock beside it
		for n in was.size():
			if was[n].g<.5 if rock else was[n].r<.5 or vertices[n].y<LIFTED:
				continue
			var a := n%SUB_POSTS
			var b := n/SUB_POSTS
			var low := INF
			for q in range(maxi(b-1,0),mini(b+2,SUB_POSTS)):
				for p in range(maxi(a-1,0),mini(a+2,SUB_POSTS)):
					var k := q*SUB_POSTS+p
					if was[k].r>.5:
						low = minf(low,level[k].y)
			if low<vertices[n].y-(CLEAR if rock else LIFTED):
				level[n].y = low
				colours[n] = _paint[WATER]
	return level

# What survey() and Map.read_chunk() look up, made once and only read from
# then on. On the main thread, before another is asked to do either.
static func prime():
	_init_tables()
	_init_water()
	for sy in SUB_TILES:
		for sx in SUB_TILES:
			weave(sx,sy)
	if _charts.is_empty():
		water_here(Vector2.ZERO)
	if not _relief_read:
		load_relief()

# A tile's ground as far as it is only reckoning, which any thread can do
# (0.63): the 3 x 3 grid of 64 m x 64 m patches, the water's surface over those
# that have any, and the two pictures the shader reads.
static func survey(posts_: PackedFloat32Array,kinds: PackedByteArray,key:=Vector2i(-1,-1)) -> Dictionary:
	var patches := []
	for sy in SUB_TILES:
		for sx in SUB_TILES:
			var stand := sub_posts(posts_,sx,sy)
			var water := water_arrays(stand,kinds,key,sx,sy)
			patches.append({"at":"%d_%d" % [sx,sy],"land":made(sub_arrays(posts_,sx,sy,stand)),"water":made(water) if water else null})
	return {"patches":patches,"kinds":picture(kinds),"lanes":lanes(kinds)}

# And the Node3D that holds it. Main thread.
static func raise(land: Dictionary,dim:=1.0) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Ground"
	var mat := material(land.kinds,land.lanes,dim)
	for part in land.patches:
		var patch := MeshInstance3D.new()
		patch.name = "Patch_"+part.at
		patch.mesh = part.land
		patch.material_override = mat
		# The shader lowers the sea bed, which a high deck looks down on from
		# further off than the mesh says it can be seen.
		patch.extra_cull_margin = 5.0
		holder.add_child(patch)
		if part.water:
			var skin := MeshInstance3D.new()
			skin.name = "Water_"+part.at
			skin.mesh = part.water
			skin.material_override = surface()
			skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(skin)
	return holder

# Both, here and now.
static func node(posts_: PackedFloat32Array,kinds: PackedByteArray,dim:=1.0,key:=Vector2i(-1,-1)) -> Node3D:
	prime()
	return raise(survey(posts_,kinds,key),dim)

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
