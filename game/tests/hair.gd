# Every hairstyle and crest loads, fits its figure and stays in budget. Run after import:
#   godot --headless -s tests/hair.gd
# Pictures are judged by eye: see docs/art/looks/hair.
extends SceneTree

const Hair = preload("res://hair.gd")
const Painted = preload("res://painted.gd")
const Guise = preload("res://guise.gd")
const BODIES := ["human_m","human_f","elf_m","elf_f","dwarf_m","dwarf_f","halfling_m","halfling_f","zo_m","zo_f","thoom_m","thoom_f"]
const MENDED := ["human_f","elf_m","elf_f","dwarf_f","halfling_f","zo_f"]     # Cloth was made good under their painted hair.
const UNEVEN := ["dwarf_m","zo_m","zo_f","halfling_m","human_f","elf_f","dwarf_f","thoom_f"]     # Painted heads too lopsided for their hair to fit a new face as it is.
# Triangles in one piece. Long hair is some two hundred locks laid over each other, and it is one draw. All of them are
# drawn at any distance: Godot makes simpler meshes on import but finds them too rough to use as near as the game looks.
const MOST := 9000
# Strands that lie in a painted beard's shadow are put away on a bare cheek, so these do change shape (hair_groom.py evened()).
const TIDIED := {"dwarf_m": [2]}
const CLEAR := .018         # How far off the skull hair may stand, in metres, with anything on the head: what a hat must clear.
const FAR := {"short": .30, "medium": .50, "long": .95, "waist": .95, "none": 0.}     # How far below the head it may reach, in metres.
var checks := 0
var failures := 0

# A colour a shader was given, which it gets as plain numbers (tone.gd).
static func hue(paint: ShaderMaterial,what: String) -> Color:
	var v = paint.get_shader_parameter(what)
	return Color(v.x,v.y,v.z,v.w if v is Vector4 else 1.0)

func _initialize():
	run.call_deferred()

func check(ok: bool, what: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAILED ",what)

func triangles(mesh: Mesh) -> int:
	var n := 0
	for i in mesh.get_surface_count():
		n += mesh.surface_get_array_index_len(i)/3
	return n

func fits(skin: Skin, rig: Skeleton3D) -> bool:
	for i in skin.get_bind_count():
		var bone := rig.find_bone(skin.get_bind_name(i)) if skin.get_bind_name(i) else skin.get_bind_bone(i)
		if bone<0 or bone>=rig.get_bone_count():
			return false
	return skin.get_bind_count()>0

func run():
	catalogue()
	var pieces := 0
	var most := 0
	var tallest := 0.0
	for body in BODIES:
		var figure: Node3D = Painted.figure(body)
		root.add_child(figure)
		var rig: Skeleton3D = figure.find_children("*","Skeleton3D",true,false)[0]
		var outfit: MeshInstance3D = rig.get_node("Outfit")
		var before := triangles(outfit.mesh)
		var bare := Hair.bald(body)
		if body=="thoom_m":
			check(bare.is_empty(),"the Thoom man has nothing to take off")
		else:
			check(bare.mesh.get_surface_count()==2,body+" bald is the figure and its scalp")
			check(fits(bare.skin,rig),body+" bald fits its skeleton")
			check(ResourceLoader.exists(bare.scalp),body+" has a scalp picture")
			check(bare.mesh.get_blend_shape_count()==outfit.mesh.get_blend_shape_count(),body+" bald keeps its hood shape")
			# Same person, same size: only the head has changed.
			var was := outfit.mesh.get_aabb()
			var now: AABB = bare.mesh.get_aabb()
			check(absf(was.position.y-now.position.y)<.01 and absf(was.size.x-now.size.x)<.02,body+" bald stands where it stood")
			check(now.end.y<was.end.y+.01 and now.end.y>was.end.y-.16*was.size.y,body+" bald is no taller")
			told(body,bare)
			print("%-11s painted %5d triangles, bald %5d"%[body,before,triangles(bare.mesh)])
		var offered := Hair.styles(body)
		check(offered[0]==0,body+" is offered as painted first")
		check(offered.size()-1>=4 or body=="thoom_m",body+" has a real choice")
		var with_faces := Hair.STYLES.keys().filter(func(id): return body in Hair.STYLES[id].get("faces",[]))
		for style in offered.slice(1)+with_faces:
			var name := "%s %s"%[body,Hair.STYLES[style].title]
			var hair := Hair.piece(body,style,Hair.NATURAL[body])
			if style==Hair.NO_CREST:
				check(hair==null,name+" hangs nothing")
				continue
			rig.add_child(hair)
			pieces += 1
			var n := triangles(hair.mesh)
			most = maxi(most,n)
			check(n>=60 and n<=MOST,"%s has %d triangles"%[name,n])
			check(hair.mesh.get_surface_count()==1,name+" is one draw")
			check(fits(hair.skin,rig),name+" fits its skeleton")
			check(hair.mesh.get_blend_shape_name(0)=="HoodTuck",name+" can tuck")
			var even := hair.find_blend_shape_by_name("Even")
			check((even>=0)==(body in UNEVEN) and (even<0 or hair.get_blend_shape_value(even)==1.),name+" lies on an even skull where the painted one is not")
			check(hair.get_node_or_null(hair.skeleton)==rig,name+" hangs on the figure")
			var box := hair.mesh.get_aabb()
			var head := (rig.get_bone_global_rest(rig.find_bone("Head"))).origin
			check(box.end.y>head.y and box.end.y<head.y+.45,name+" sits on the head")
			check(box.position.y>head.y-FAR[Hair.STYLES[style].length],"%s hangs %.2f m"%[name,head.y-box.position.y])
			var paint: ShaderMaterial = hair.get_surface_override_material(0)
			check(paint and paint.get_shader_parameter("sheet") is Texture2D and hue(paint,"tint")==Hair.NATURAL[body],name+" is tinted")
			whole(hair.mesh,name)
			round_plaits(hair.mesh,name)
			if not style in Hair.CRESTS:
				combed(hair.mesh,name)
				if not style in TIDIED.get(body,[]):
					unstretched(hair.mesh,name)
			Hair.tuck(rig,true)
			check(hair.get_blend_shape_value(0)==1.,name+" tucks")
			if not style in Hair.CRESTS:
				var stands := covered(hair.mesh,bare.mesh)
				tallest = maxf(tallest,stands)
				check(stands<CLEAR,"%s stands %.0f mm off the skull under a hood or a hat"%[name,stands*1000])
			Hair.tuck(rig,false)
			swings(rig,hair,name)
			hair.free()
		dressed(rig,body,offered)
		figure.free()
	print("Hair: %d pieces, at most %d triangles. %d checks, %d failures"%[pieces,most,checks,failures])
	print("With anything on the head, no hair stands more than %.0f mm off the skull"%(tallest*1000))
	quit(1 if failures else 0)

# How far hair stands off the bald head when it is drawn in, where a hat would sit:
# straight out from the middle of the head, above the brow and the ears.
func covered(hair: ArrayMesh, bald: ArrayMesh) -> float:
	if not heads.has(bald):
		var scalp := Array(bald.surface_get_arrays(1)[Mesh.ARRAY_VERTEX])
		var top: float = scalp.map(func(p): return p.y).max()
		var crown := scalp.filter(func(p): return p.y>top-.06)
		var middle: Vector3 = crown.reduce(func(sum,p): return sum+p,Vector3.ZERO)/crown.size()
		heads[bald] = [bald.generate_triangle_mesh(),Vector3(middle.x,top-.115,middle.z)]
	var head: TriangleMesh = heads[bald][0]
	var mid: Vector3 = heads[bald][1]
	check(hair.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED,"a tuck says where each point goes")
	var drawn: PackedVector3Array = hair.surface_get_blend_shape_arrays(0)[0][Mesh.ARRAY_VERTEX]
	var out := 0.0
	for i in range(0,drawn.size(),2):
		var p := drawn[i]
		if p.y<mid.y+.03:
			continue
		# Three looks close together: one alone can slip in at the seam along the hairline.
		var skull := 0.0
		for aside in [Vector3.ZERO,Vector3(.003,.003,0),Vector3(-.003,.003,.003)]:
			var way: Vector3 = (p+aside-mid).normalized()
			var hit: Dictionary = head.intersect_ray(mid+way,-way)
			if hit:
				skull = maxf(skull,Vector3(hit.position).distance_to(mid))
		out = maxf(out,p.distance_to(mid)-skull)
	return out

var heads := {}

func catalogue():
	for style in Hair.STYLES:
		var entry: Dictionary = Hair.STYLES[style]
		check(style>0 and entry.title!="" and entry.length in FAR,"style %d is described"%style)
		for body in entry.get("faces",[]):
			check(not style in Hair.styles(body) and Hair.fitting(body,style)==style,"%s is not offered %d, but a face may come with it"%[body,style])
		for body in entry.bodies:
			check(body in BODIES,"style %d is for a real body"%style)
			check(Hair.fitting(body,style)==style,"%s may wear %d"%[body,style])
	for body in BODIES:
		check(Hair.fitting(body,0)==0 and Hair.fitting(body,999)==0 and Hair.fitting(body,-1)==0,body+" falls back to as painted")
	check(Hair.fitting("zo_m",19)==0 and Hair.fitting("human_m",32)==0,"no one wears another people's style")

# Numbers a graphics card can take: nothing missing, nothing unweighted.
func whole(mesh: ArrayMesh, name: String):
	var arrays := mesh.surface_get_arrays(0)
	var fine := true
	for p in arrays[Mesh.ARRAY_VERTEX]:
		fine = fine and p.is_finite()
	for n in arrays[Mesh.ARRAY_NORMAL]:
		fine = fine and n.is_finite() and n.length()>.5
	check(fine,name+" has whole numbers")
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var points: int = arrays[Mesh.ARRAY_VERTEX].size()
	var per := weights.size()/points
	var held := true
	for i in points:
		var sum := 0.
		for k in per:
			sum += weights[i*per+k]
		held = held and absf(sum-1.)<.02
	check(held,name+" is held everywhere")
	check(arrays[Mesh.ARRAY_COLOR]!=null and arrays[Mesh.ARRAY_COLOR].size()==points,name+" carries its shade")

# The scalp's map says what is skin and what is cloth made good where painted hair
# was lifted off it. Skin is on the head and neck. Cloth never takes a skin's colour.
func told(body: String, bare: Dictionary):
	var guise := Guise.PLAIN.duplicate()
	guise[Guise.SKIN] = 2
	var paint: ShaderMaterial = Hair.scalp(Guise.material(body,guise),bare.scalp)
	var look: Texture2D = paint.get_shader_parameter("look")
	check(look!=null and look.resource_path==bare.scalp.replace(".jpg","_look.png"),body+" scalp has a map of its own")
	var map := Image.load_from_file(ProjectSettings.globalize_path(look.resource_path))
	var arrays: Array = bare.mesh.surface_get_arrays(1)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each := bones.size()/uv.size()
	var cloth := 0
	var wrong := 0
	var dark := 0
	for i in uv.size():
		var head := 0.0
		for k in each:
			var bone: int = bones[i*each+k]
			if String(bare.skin.get_bind_name(bone)) in ["Head","Neck"]:
				head += weights[i*each+k]
		var texel := map.get_pixelv(Vector2i((uv[i]*Vector2(map.get_size())).clamp(Vector2.ZERO,Vector2(map.get_size())-Vector2.ONE)))
		cloth += int(texel.g<.5)
		wrong += int(texel.g<.5 and head>.9)
		dark += int(body.begins_with("thoom") and texel.a<.2)
	check(wrong==0,"%s: %d places on the head are called cloth" % [body,wrong])
	check((cloth>20)==(body in MENDED),"%s: %d places are cloth" % [body,cloth])
	check(dark==0,"%s: %d places on the skull would go black in another skin" % [body,dark])
	if Guise.PATTERN in Guise.choices(body):
		for pattern in Guise.offers(body,Guise.PATTERN).slice(1):
			guise[Guise.PATTERN] = pattern
			var own: ShaderMaterial = Guise.material(body,guise)
			var marks: Texture2D = Hair.scalp(own,bare.scalp).get_shader_parameter("pattern")
			check(marks!=null and marks!=own.get_shader_parameter("pattern"),"%s: marking %d runs on over the skull" % [body,pattern])
	if ResourceLoader.exists("res://art/painted/"+body+"_mask.png"):
		check(ResourceLoader.exists(bare.scalp.replace(".jpg","_mask.png")),body+" and one for the residents' colours")

# Plaits and locs are tubes: rings of points, joined. Where something has squashed or
# dragged one, a ring is far wider than the rest. As cut, and as fitted to an even head.
func round_plaits(mesh: ArrayMesh, name: String):
	var arrays := mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var shapes := [arrays[Mesh.ARRAY_VERTEX]]
	var even := range(mesh.get_blend_shape_count()).filter(func(i): return mesh.get_blend_shape_name(i)=="Even")
	if even:
		var moved: PackedVector3Array = mesh.surface_get_blend_shape_arrays(0)[even[0]][Mesh.ARRAY_VERTEX]
		if mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_RELATIVE:
			for i in moved.size():
				moved[i] += shapes[0][i]
		shapes.append(moved)
	# Each against itself: a knot is wound of thicker ones than the twist that hangs beside it.
	var rings := {}          # which tube: its edges across
	var of := range(uv.size())
	var root_of := func(p: int) -> int:
		while of[p]!=p:
			of[p] = of[of[p]]
			p = of[p]
		return p
	var tubes := []
	for i in range(0,index.size(),3):
		var three := [index[i],index[i+1],index[i+2]]
		# Where loc, plait and twist are on the sheet (tools/looks/hair_strands.py).
		if three.any(func(p): return uv[p].x<832./1024. or uv[p].y>641./1024.):
			continue
		tubes.append(three)
		for k in 2:
			of[root_of.call(three[k])] = root_of.call(three[k+1])
	for three in tubes:
		for k in 3:
			var a: int = three[k]
			var b: int = three[(k+1)%3]
			if absf(uv[a].y-uv[b].y)<.0001:
				rings.get_or_add(root_of.call(a),[]).append([a,b])
	if rings.is_empty():
		return
	for points in shapes:
		var worst := 0.0
		for tube in rings.values():
			var across: Array = tube.map(func(e): return points[e[0]].distance_to(points[e[1]]))
			across.sort()
			worst = maxf(worst,across[-1]/maxf(across[across.size()/2],.0001))
		check(worst<2.,"%s: its plaits stay round, widest %.1f times the usual"%[name,worst])

# Light runs along the hairs, so each point says which way they lie: flat on the surface and a unit long.
func combed(mesh: ArrayMesh, name: String):
	var arrays := mesh.surface_get_arrays(0)
	var along = arrays[Mesh.ARRAY_TANGENT]
	var out: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var fine: bool = along!=null and along.size()==out.size()*4
	if fine:
		for i in out.size():
			var way := Vector3(along[i*4],along[i*4+1],along[i*4+2])
			fine = fine and absf(way.length()-1.)<.05 and absf(way.dot(out[i]))<.3
	check(fine,name+" says which way its hairs run")
	# And says it a second time, folded into UV2, for the renderer that loses the first (hair.gdshader).
	var folded = arrays[Mesh.ARRAY_TEX_UV2]
	var same: bool = fine and folded!=null and folded.size()==out.size()
	if same:
		for i in out.size():
			var f: Vector2 = folded[i]*2.-Vector2.ONE
			var way := Vector3(f.x,f.y,1.-absf(f.x)-absf(f.y))
			var turn := maxf(-way.z,0.)
			way.x += -turn if way.x>=0. else turn
			way.y += -turn if way.y>=0. else turn
			same = same and way.normalized().dot(Vector3(along[i*4],along[i*4+1],along[i*4+2]))>.99
	check(same,name+" says the same in both places")

# Fitted to an even head, no lock and no braid is dragged long. The worst is a quarter longer.
func unstretched(mesh: ArrayMesh, name: String):
	var even := range(mesh.get_blend_shape_count()).filter(func(i): return mesh.get_blend_shape_name(i)=="Even")
	if even.is_empty():
		return
	var arrays := mesh.surface_get_arrays(0)
	var was: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var now: PackedVector3Array = mesh.surface_get_blend_shape_arrays(0)[even[0]][Mesh.ARRAY_VERTEX]
	var by := 0 if mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED else 1
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var worst := 0.0
	for i in index.size():
		var a := index[i]
		var b := index[i+1 if i%3<2 else i-2]
		var long := was[a].distance_to(was[b])
		if long>.003:
			worst = maxf(worst,(now[a]+was[a]*by).distance_to(now[b]+was[b]*by)/long)
	check(worst<1.5,"%s: on an even head a lock is %.1f times as long"%[name,worst])

# The spring stays small, settles, and rests while tucked away.
func swings(rig: Skeleton3D, hair: MeshInstance3D, name: String):
	var far := 0.
	for i in 90:
		Hair.move(rig,Vector2(0,-4.6/60.),0.,1./60.)
		far = maxf(far,(hair.get_meta("motion").off as Vector3).length())
	check(far>.004 and far<=Hair.REACH+.001,"%s swings %.3f m"%[name,far])
	for i in 180:
		Hair.move(rig,Vector2.ZERO,0.,1./60.)
	check((hair.get_meta("motion").off as Vector3).length()<.002,name+" comes to rest")
	Hair.tuck(rig,true)
	Hair.move(rig,Vector2(0,-4.6/60.),0.,1./60.)
	check(hair.get_meta("motion").off==Vector3.ZERO,name+" is still under a hood")
	Hair.tuck(rig,false)

# The one call the game makes: from as painted to a style, to another, on one figure.
func dressed(rig: Skeleton3D, body: String, offered: Array):
	var outfit: MeshInstance3D = rig.get_node("Outfit")
	var mesh := outfit.mesh
	var own := outfit.get_surface_override_material(0)
	check(Hair.wear(rig,body,0,Color.RED)==null and outfit.mesh==mesh and rig.get_node_or_null("Hair")==null,body+" as painted is left alone")
	check(Hair.wear(rig,body,999,Color.RED)==null and outfit.mesh==mesh,body+" ignores a style it has not got")
	if offered.size()<2:
		return
	for style in [offered[1],offered[-1]]:
		var hair := Hair.wear(rig,body,style,Color("336699"))
		check((hair==null)==(style==Hair.NO_CREST),"%s wears %d"%[body,style])
		check(rig.find_children("Hair*","MeshInstance3D",true,false).size()==(0 if hair==null else 1),"%s wears one at a time"%body)
		var even := hair.find_blend_shape_by_name("Even") if hair else -1
		check(even<0 or hair.get_blend_shape_value(even)==0.,"%s wears it as the painted skull has it"%body)
	check(outfit.get_surface_override_material(0)==own,body+" keeps its own colours")
	var other := StandardMaterial3D.new()
	Hair.wear(rig,body,offered[1],Color.RED,other)
	check(outfit.get_surface_override_material(0)==other,body+" takes another paint")
	if body!="thoom_m":
		var skin: Material = outfit.get_surface_override_material(1)
		check(skin!=null and skin!=own,body+" has skin on its skull")
	Hair.bare(rig)
	check(outfit.mesh==mesh and outfit.get_surface_override_material(0)==own and rig.get_node_or_null("Hair")==null,body+" has the painted head back")
