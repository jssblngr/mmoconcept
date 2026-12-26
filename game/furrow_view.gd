extends MeshInstance3D

# Draws the furrows the coast has been told of (coast.gd furrowed, furrows.gd): one strip
# laid on the ground, built again only when they change. Client only.

const WIDE := .54            # metres to either side
const CLEAR := .035          # above the ground
const ENDS := 1.2            # metres over which either end thins out

var coast
var _drawn := []

func _ready():
	name = "Furrows"
	var look := ShaderMaterial.new()
	look.shader = preload("res://art/furrow.gdshader")
	material_override = look
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	visible = false

func advance():
	visible = not coast.furrowed.is_empty() and not coast.closed
	if coast.furrowed!=_drawn:
		_drawn = coast.furrowed
		mesh = build(_drawn) if _drawn else null

func build(pieces: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var tris := PackedInt32Array()
	position = coast.land.at(pieces[0][0].x,pieces[0][0].y)
	for piece: Array in pieces:
		var long := 0.0
		for k in range(1,piece.size()):
			long += Vector2(piece[k].x-piece[k-1].x,piece[k].y-piece[k-1].y).length()
		var along := 0.0
		for k in piece.size():
			var here := Vector2(piece[k].x,piece[k].y)
			var before: Vector3 = piece[maxi(0,k-1)]
			var after: Vector3 = piece[mini(piece.size()-1,k+1)]
			if k:
				along += here.distance_to(Vector2(before.x,before.y))
			var side := Vector2(after.x-before.x,after.y-before.y).normalized().orthogonal()
			var end := smoothstep(0,ENDS,along)*smoothstep(0,ENDS,long-along)
			# Where along the world, so that it doesn't crawl as it grows.
			for j in 5:
				var across := (j-2)*.5
				var p := here+side*across*WIDE
				v.append(coast.land.at(p.x,p.y)+Vector3.UP*CLEAR-position)
				n.append(Vector3.UP)
				t.append_array([side.x,0,-side.y,1])
				uv.append(Vector2(here.dot(Vector2(1,.37)),across))
				c.append(Color(piece[k].z,end,0))
			if k:
				var a := v.size()-10
				for j in 4:
					tris.append_array([a+j,a+j+5,a+j+1,a+j+1,a+j+5,a+j+6])
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = v
	parts[Mesh.ARRAY_NORMAL] = n
	parts[Mesh.ARRAY_TANGENT] = t
	parts[Mesh.ARRAY_COLOR] = c
	parts[Mesh.ARRAY_TEX_UV] = uv
	parts[Mesh.ARRAY_INDEX] = tris
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
	return m
