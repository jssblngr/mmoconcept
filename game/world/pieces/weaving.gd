@tool
extends "res://world/prop.gd"

# The tools of Vey's trade (0.44): a standing loom with a length half woven,
# and a line of dyed cloth drying in the wind. Made here in code.

const Forge = preload("res://world/pieces/forge.gd")
const OAK := Color("6b4a30")
const DYES := [Color("a8322b"),Color("d49a3a"),Color("2f6f74"),Color("e4d8bd"),Color("6a4a86"),Color("b5532c"),Color("3f5f9a")]

@export_enum("loom","line") var kind := "loom":
	set(value):
		kind = value
		set_up()
static var _made := {}

func automatic() -> Array:
	if kind=="loom":
		return [Vector3(-.62,0,.24),Vector3(0,0,.24),Vector3(.62,0,.24)]
	return [Vector3(-2.7,0,.12),Vector3(2.7,0,.12)]

func _ready():
	set_up()
	super()

func set_up():
	if not is_inside_tree():
		return
	if not _made.has(kind):
		_made[kind] = [loom(),null] if kind=="loom" else line()
	var frame: MeshInstance3D = get_node_or_null("Frame")
	if frame:
		frame.mesh = _made[kind][0]
	var cloth: MeshInstance3D = get_node_or_null("_Cloth")
	if cloth:
		cloth.mesh = _made[kind][1]
		cloth.visible = cloth.mesh!=null

func loom() -> ArrayMesh:
	var forge = Forge.new(5)
	for x in [-.68,.68]:
		forge.stick(Vector3(x,0,.16),Vector3(x*.97,1.95,-.10),.062,.05,OAK)
		forge.stick(Vector3(x,0,-.52),Vector3(x*.97,1.62,-.08),.05,.04,OAK)
		forge.box(Vector3(x,.05,-.16),Vector3(.13,.12,.95),OAK.darkened(.15))
	forge.stick(Vector3(-.84,1.80,-.05),Vector3(.84,1.80,-.05),.07,.07,OAK.lightened(.1),8)
	forge.stick(Vector3(-.80,.42,.13),Vector3(.80,.42,.13),.065,.065,OAK.lightened(.1),8)
	var face := func(y: float) -> float:
		return lerpf(.21,.03,(y-.42)/1.38)
	# Pale warp above, and below it the red mantle cloth with its border.
	for i in 22:
		var x := -.56+i*.0533
		forge.plate(Vector3(x,1.02,face.call(1.02)),Vector3(x+.022,1.02,face.call(1.02)),Vector3(x+.022,1.78,face.call(1.78)),Vector3(x,1.78,face.call(1.78)),Vector3.BACK,Color("e9dfc6"))
	var y := .46
	var bands := [DYES[0],DYES[0],DYES[1],DYES[0],DYES[2],DYES[0],DYES[0],DYES[0],DYES[1],DYES[0]]
	for i in bands.size():
		var next := y+.058
		forge.plate(Vector3(-.58,y,face.call(y)+.015),Vector3(.58,y,face.call(y)+.015),Vector3(.58,next,face.call(next)+.015),Vector3(-.58,next,face.call(next)+.015),Vector3.BACK,forge.shade(bands[i],.14))
		y = next
	forge.box(Vector3(0,1.10,.14),Vector3(1.30,.07,.05),OAK.lightened(.18))
	forge.box(Vector3(0,1.40,.09),Vector3(1.34,.05,.05),OAK.lightened(.18))
	# A basket of wool by the foot of it.
	forge.stick(Vector3(.98,0,.42),Vector3(.98,.27,.42),.17,.23,Color("a47b48"),9)
	for i in 5:
		var way := i*TAU/5
		forge.box(Vector3(.98+cos(way)*.11,.30,.42+sin(way)*.11),Vector3.ONE*.16,DYES[i],Basis(Vector3(1,.7,.3).normalized(),i*1.1))
	return forge.finish()

func line() -> Array:
	var forge = Forge.new(9)
	for way in [-1.0,1.0]:
		forge.stick(Vector3(way*2.7,-.2,0),Vector3(way*2.62,2.25,0),.075,.055,OAK)
		forge.stick(Vector3(way*2.63,2.05,-.42),Vector3(way*2.63,2.05,.42),.04,.04,OAK,5)
		forge.stick(Vector3(way*3.25,-.1,0),Vector3(way*2.66,1.5,0),.035,.03,OAK,4)
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var number := 0
	for row_ in [[.36,[[-2.35,.95,1.45,0],[-1.25,.80,1.25,1],[-.30,1.10,1.55,2],[.95,.70,1.05,3],[1.75,.72,1.35,5]]],
			[-.36,[[-2.10,1.10,1.30,6],[-.80,.75,1.45,3],[.10,1.00,1.20,4],[1.35,.95,1.50,0]]]]:
		var z: float = row_[0]
		var sag := func(x: float) -> float:
			return 2.04-.13*(1.0-pow(x/2.63,2.0))
		var last := Vector3(-2.63,2.05,z)
		for i in 8:
			var x := -2.63+(i+1)*2.63/4.0
			var next := Vector3(x,sag.call(x),z)
			forge.stick(last,next,.013,.013,Color("c9b58c"),4)
			last = next
		for sheet in row_[1]:
			number += 1
			var wide: float = sheet[1]
			var long: float = sheet[2]
			var tone: Color = DYES[sheet[3]].srgb_to_linear()
			tone.a = fposmod(number*.377,1.0)
			for i in 6:
				for j in 7:
					for corner in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
						var u: float = (i+corner[0])/6.0
						var v: float = (j+corner[1])/7.0
						var x: float = sheet[0]+u*wide
						# A darker band near the hem.
						var band := tone.darkened(.35) if j==5 else tone
						band.a = tone.a
						cloth.set_color(band)
						cloth.set_normal(Vector3.BACK)
						cloth.set_uv(Vector2(u*wide,v*long))
						cloth.add_vertex(Vector3(x,sag.call(x)-v*long+.01,z))
			for u in [.06,.94]:
				var x: float = sheet[0]+wide*u
				forge.box(Vector3(x,sag.call(x)+.02,z),Vector3(.03,.10,.05),Color("d9c49a"))
	var look := ShaderMaterial.new()
	look.shader = preload("res://art/cloth.gdshader")
	cloth.set_material(look)
	return [forge.finish(),cloth.commit()]
