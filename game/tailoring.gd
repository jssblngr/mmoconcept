extends RefCounted

# The Blender source (tools/traveler.py) bakes fold shading into each dye.
# Identify those dyes in bind space, before the skeleton moves. Preserve
# the placket, brass, seams, soles and the original bone weights.
const DYES := {
	"flax":Color("216267"), "rust":Color("c8391e"), "white":Color("fffef9"),
	"slate":Color("423939"), "oat":Color("edac48"),
	"hide":Color("673720"), "surf":Color("2966b5")
}
static var cache := {}

static func cloth(source: Mesh,cut,shirt,pants,boots) -> Mesh:
	var key := [cut,shirt,pants,boots]
	if key in cache:
		return cache[key]
	var data := source.surface_get_arrays(0)
	var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var top: Color = DYES.get(shirt,Color("8e7652"))
	var legs: Color = DYES.get(pants,Color("332723"))
	var shoes: Color = DYES.get(boots,Color("30241e"))
	for i in colors.size():
		var c := colors[i]
		var y := points[i].y
		if y>.72 and y<1.51 and c.b>.04:
			if cut=="tide":
				if absf(c.r/c.b-.62)<.06 and absf(c.g/c.b-.44)<.05:
					colors[i] = top*(c.b/.245)
			elif absf(c.g/c.b-.93)<.055 and absf(c.r/c.b-.195)<.04:
				colors[i] = top*(c.b/.274)
		elif y<.94 and absf(c.g-c.b)<.003 and absf(c.r-1.24*c.g)<.009:
			colors[i] = legs*(c.r/.143)
		if y<.43 and y>.035 and c.g>.07 and c.r<.55:
			colors[i] = shoes*(c.r/.31)
	data[Mesh.ARRAY_COLOR] = colors
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	# Bound retained meshes even after a long session of outfit changes.
	if cache.size()>=24:
		cache.erase(cache.keys()[0])
	cache[key] = result
	return result

# Open face, folded gold edge, extra room at the nape. Local to Head.
static func cowl(color: Color) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [
		[-.085,.224,.21,.32],[-.032,.176,.18,.55],[.085,.145,.166,.72],
		[.164,.15,.17,.73],[.209,.15,.18,.58],[.237,.143,.18,.0],
		[.273,.118,.137,.0],[.303,.063,.08,.0],[.316,.002,.002,.0]]
	for j in rows.size():
		var r = rows[j]
		for i in 33:
			var a: float = lerpf(r[3],TAU-r[3],i/32.)
			var fold := 1+.044*cos(a*7+j*.52)
			var edge := (i==0 or i==32) and j<=5
			tool.set_color(Color("f1ae53") if edge else color*(.84+.13*cos(a*7+j*.52)))
			tool.add_vertex(Vector3(r[1]*sin(a)*fold,r[0],.018-r[2]*cos(a)*fold))
			if i and j:
				var k := j*33+i
				for index in [k-34,k-1,k,k-34,k,k-33]:
					tool.add_index(index)
	tool.generate_normals()
	return tool.commit()
