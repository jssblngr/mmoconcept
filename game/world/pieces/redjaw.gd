@tool
extends "res://world/prop.gd"

# A collapsed funnel of red clay. The final ring closes the surface.
const PROFILE := [Vector2(3.2,-.4), Vector2(2.4,.44), Vector2(1.55,1.1),
	Vector2(1.08,1.27), Vector2(.78,.98), Vector2(.57,.25), Vector2(0,.18)]
const BANDS := ["785035","a45d32","c17a3d","854826","421e14","170e0a"]
const SIDES := 23

func automatic() -> Array:
	return [Vector3(0,0,2.45)]

func rim(i: int, j: int) -> Vector3:
	var angle := TAU*(i%SIDES)/SIDES
	var ring: Vector2 = PROFILE[j]
	var radius := ring.x*(1+.083*sin(5*angle)+.071*cos(9*angle+j*.4))
	var rise := ring.y*(1+.14*sin(3*angle)+.064*cos(7*angle))
	return Vector3(radius*cos(angle),rise,radius*sin(angle))

func _ready():
	if not has_node("Clay"):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in BANDS.size():
			for i in SIDES:
				var a := rim(i,j)
				var b := rim(i+1,j)
				var c := rim(i+1,j+1)
				var d := rim(i,j+1)
				surface.set_color(Color(BANDS[j]).darkened(.075*(1+cos(i*7.1))))
				for point in [a,b,c]:
					surface.add_vertex(point)
				if j<BANDS.size()-1:
					for point in [a,c,d]:
						surface.add_vertex(point)
		surface.generate_normals()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		surface.set_material(mat)
		var clay := MeshInstance3D.new()
		clay.name = "Clay"
		clay.mesh = surface.commit()
		add_child(clay)
	super()
