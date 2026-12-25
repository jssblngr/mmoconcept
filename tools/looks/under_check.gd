# Exercise the removable layers on the live character, including swaps
# while the neck is exposed. Run from game with an isolated XDG_DATA_HOME.
extends SceneTree

const Guise = preload("res://guise.gd")
const Under = preload("res://under.gd")
const Painted = preload("res://painted.gd")
const Traveler = preload("res://traveler.gd")
const Tailoring = preload("res://tailoring.gd")

var failures := 0
var cases := 0

func _initialize():
	run.call_deferred()

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func check_body(body: String):
	var actor = Traveler.new()
	actor.set_body(body)
	actor.geared = true
	root.add_child(actor)
	actor.dress("", "", "", "", "")
	var rig: Skeleton3D = actor.skeleton
	var shades := Guise.offers(body, Guise.SKIN)
	var exposed := -1
	var faces := Guise.offers(body, Guise.FACE)
	check(faces.size() == 5, body + " face count")
	for face in faces:
		var look := Guise.plain(body)
		look[Guise.FACE] = face
		look[Guise.SKIN] = shades[1 + (face-1) % (shades.size()-1)]
		look[Guise.BEARD] = Guise.offers(body, Guise.BEARD).back()
		look[Guise.HAIR] = Guise.offers(body, Guise.HAIR).back()
		actor.dress("", "", "", "", "")
		actor.set_guise(look)
		var count: int = rig.get_node("Outfit").mesh.surface_get_array_index_len(0)
		if exposed < 0:
			exposed = count
		check(count == exposed, "%s face %d brought clothes back" % [body, face])
		var expected := Guise.ink(Guise.entry(body, Guise.SKIN, look[Guise.SKIN])[1])
		var beard := rig.get_node_or_null("Beard")
		var head := rig.get_node("Face")
		for mask in [0, 1, 3, 2, 6, 7, 5, 4]:
			cases += 1
			var label := "%s face %d mask %d" % [body, face, mask]
			actor.dress("", "", "rust" if mask & 1 else "", "slate" if mask & 2 else "", "hide" if mask & 4 else "")
			check(actor.skeleton == rig and head == rig.get_node("Face"), label + " identity")
			check(Guise.Face.worn(rig) == face and head.material_override.get_shader_parameter("skin") == expected, label + " face")
			check(beard == rig.get_node_or_null("Beard"), label + " beard")
			var layer: MeshInstance3D = rig.get_node_or_null("Under")
			var covered: bool = mask == 7 or (body in Under.BAREFOOT and mask == 3)
			check((layer == null) == covered, label + " layers")
			if layer:
				var paint: ShaderMaterial = layer.material_override
				check(paint.get_shader_parameter("skin") == expected, label + " skin")
				if mask & 2:
					check(paint.get_shader_parameter("trousers") == Tailoring.DYES.slate, label + " dye")
				var mesh: ArrayMesh = layer.mesh
				check(mesh.surface_get_array_index_len(0) > 0 and mesh.get_aabb().is_finite(), label + " mesh")
	actor.free()

func run():
	for body in Painted.LIGHT:
		if Under.made(body):
			check_body(body)
	check(cases >= 400, "all ten bodies")
	print("Underclothes combinations ", cases, ", failures ", failures)
	quit(1 if failures else 0)
