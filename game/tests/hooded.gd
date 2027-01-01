extends SceneTree

# The two figures whose face nobody sees: the traveller everybody is aboard ship, and a
# game master's, whose hands shine (handlight.gd, docs/lore.md).
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless --path game -s tests/hooded.gd

const Traveler = preload("res://traveler.gd")
const Painted = preload("res://painted.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Hands = preload("res://handlight.gd")
const Lamps = preload("res://lamps.gd")
var man = preload("res://player.gd").new()
var failures := 0

func check(ok: bool,what: String):
	if not ok:
		failures += 1
		print("FAIL ",what)

func _init():
	run()

func run():
	await process_frame
	dark()
	shining()
	trailing()
	lit()
	print("hooded: %d failures" % failures)
	quit(1 if failures else 0)

func stand(id: String) -> Node3D:
	var actor := Traveler.new()
	actor.set_body(id)
	root.add_child(actor)
	actor.pose(Vector2.ZERO,0,man)
	return actor

# No light shows anything under the hood, and nothing that shines on them lies on it.
func dark():
	for id in Wardrobe.VEILED:
		var actor := stand(id)
		var hole: MeshInstance3D = actor.skeleton.get_node_or_null("Void")
		check(hole!=null,id+" has a curtain under the hood")
		if hole:
			var look := hole.material_override
			check(look is StandardMaterial3D and look.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED and look.albedo_color.get_luminance()<.02
				or look is ShaderMaterial and "unshaded" in look.shader.code,id+": and no light falls on it")
			check(hole.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,id+": nor does it throw a shadow")
			check(hole not in actor.Guise.Face.parts(actor.skeleton),id+": nor does moonlight or mending lie on it")
			# In the hood, not in front of it.
			var box := hole.mesh.get_aabb()
			check(box.position.y>1.45 and box.end.y<1.9 and box.size.x<.34,id+": it is as large as the hood %s" % box)
		check(actor.cape_cloth!=null and actor.mantle_cloth!=null,id+" has a cloak and a mantle that hang")
		actor.free()
	check(stand_and_ask("human_m")==null,"nobody else has one")

func stand_and_ask(id: String):
	var actor := stand(id)
	var found = actor.skeleton.get_node_or_null("Void")
	actor.free()
	return found

# Only a game master shines, and stops when the look comes off.
func shining():
	for id in Painted.CAST:
		check(Painted.shines(id)==(id==Wardrobe.MASTER),"who shines: "+id)
	var actor := stand("human_m")
	check(actor.shining==null,"nobody's hands shine by themselves")
	actor.set_body(Wardrobe.MASTER)
	check(actor.shining!=null and actor.shining.hands.size()==2,"two hands")
	var cloth: StandardMaterial3D = actor.skeleton.get_node("Outfit").get_surface_override_material(0)
	check(cloth.emission_enabled and cloth.emission_texture!=null,"and the thread shines")
	actor.set_body(Wardrobe.HOODED)
	check(actor.shining==null,"and not a newcomer's")
	cloth = actor.skeleton.get_node("Outfit").get_surface_override_material(0)
	check(not cloth.emission_enabled,"nor their thread")
	check(actor.get_children().filter(func(n): return n.get_script()==Hands).is_empty(),"nothing is left behind")
	actor.free()

func places(actor,i: int) -> PackedVector3Array:
	return actor.shining.hands[i][0].material_override.get_shader_parameter("path")

# The light is at the hands, and what falls from it stays where they were.
func trailing():
	var actor := stand(Wardrobe.MASTER)
	var bones: Skeleton3D = actor.skeleton
	var hand := func(side): return bones.global_transform*bones.get_bone_global_pose(bones.find_bone(side)).origin
	for i in 2:
		check(actor.shining.hands[i][1]==["HandR","HandL"][i],"the Sun's on the right")
		check(Array(places(actor,i)).all(func(p): return p.distance_to(places(actor,i)[0])<.001),"nothing trails from somebody who has only come")
	man.facing = Vector2(1,0)
	for i in 120:
		actor.position.x += 1.9/60
		actor.pose(Vector2(1.9/60,0),1.0/60,man)
	for i in 2:
		var path := places(actor,i)
		check(path.size()==Hands.PAST,"as many places as the shader has")
		check(path[0].distance_to(hand.call(actor.shining.hands[i][1]))<.12,"the light is at the hand")
		var back := true
		for k in range(1,path.size()):
			back = back and path[k].x<path[k-1].x+.12
		check(back and path[0].x-path[-1].x>1.9*Hands.EVERY*(Hands.PAST-3),"and the rest lies along the way they came: %s" % path)
	# Moved by the server, they leave no line of light across the land.
	actor.position += Vector3(400,0,90)
	actor.pose(Vector2.ZERO,1.0/60,man)
	for i in 2:
		check(Array(places(actor,i)).all(func(p): return p.distance_to(places(actor,i)[0])<.001),"nothing trails from one place to another far off")
	var code: String = load("res://art/handlight.gdshader").code
	check("PAST = %d;" % Hands.PAST in code,"the shader remembers as many places")
	man.facing = Vector2(0,1)
	actor.free()

# At night they can be seen by it, for less than a torch gives.
func lit():
	check(Lamps.HANDS[2]<Lamps.HELD[2]*.5 and Lamps.HANDS[3]<Lamps.HELD[3],"a small light")
	check(Lamps.HANDS[5]==0.0,"and none by day")
