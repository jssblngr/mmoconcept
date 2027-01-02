# A beard lies whole on whatever is worn, standing and with the head bent. Run after import:
#   godot --headless -s tests/beards.gd
# It looks at each man from the front as a camera would and counts how much of his beard is behind cloth or steel.
# A beard built anew (tools/looks/beard_build.py) has to be laid on clothes again (beard_lie.py), and this says so.
# tools/looks/beard_worn.py measures the same more finely, and from five sides.
extends SceneTree

const Traveler = preload("res://traveler.gd")
const Beard = preload("res://beard.gd")
const Manners = preload("res://voyage/manners.gd")
const Man = preload("res://player.gd")
const KINDS := ["Shirt","Mail","Plate","Tabard","TabardIn","Cloak"]
# Cut and shirt, as traveler.gd dress() takes them, and what kind of thing to lie on that is. None on a bare chest.
const ON := {"+flax":"Shirt","+fine_shirt":"Shirt","+":"","+mail_chest":"Mail","+plate_chest":"Plate","+requited_chest":"Plate",
	"sun_tabard+flax":"Tabard","sun_tabard+fine_shirt":"TabardIn","sun_tabard+plate_chest":"Tabard","ember+flax":"Cloak","tide+flax":"Cloak","nells_coat+plate_chest":"Cloak"}
const LONG := {"dwarf_m":[8,9,10,11,12,13,14],"zo_m":[8],"halfling_m":[8]}
# In hundredths of the beard. Before they were laid on clothes it was up to 45 standing and 80 bent.
const HIDDEN := [1.0,5.0]
const LOOSE := .045         # How far off what is below it a beard may hang, in the middle, in metres.
const DOT := .004
const WIDE := .24           # Of the square that is looked at, half.
const AWAY := ["Hair","FaceHair","Ornament","Torch","Beard","Face"]
var checks := 0
var failures := 0
var made := {}              # Each mesh's lists, kept.

func _initialize():
	run.call_deferred()

func check(ok: bool, what: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAILED ",what)

func run():
	await told()
	for body in LONG:
		whole(body)
	print("Beards on clothes: %d checks, failures %d" % [checks,failures])
	quit(1 if failures else 0)

func dressed(actor: Traveler,on: String):
	actor.dress(on.get_slice("+",0),"",on.get_slice("+",1),"slate","hide")

# What a beard is told it lies on, whichever comes first, the beard or the clothes.
func told():
	var actor := Traveler.new()
	actor.set_body("dwarf_m")
	actor.geared = true
	root.add_child(actor)
	var lies := func() -> Array:
		var beard: MeshInstance3D = actor.skeleton.get_node("Beard")
		return KINDS.filter(func(kind): return beard.get_blend_shape_value(beard.find_blend_shape_by_name(kind))==1.0)
	var none := func() -> bool:
		var beard: MeshInstance3D = actor.skeleton.get_node("Beard")
		return KINDS.all(func(kind): return beard.get_blend_shape_value(beard.find_blend_shape_by_name(kind))==0.0 and beard.get_blend_shape_value(beard.find_blend_shape_by_name(kind+"Nod"))==0.0)
	for style in LONG.dwarf_m:
		actor.set_guise([1,0,0,0,style,0,0,0,0,0])
		var beard: MeshInstance3D = actor.skeleton.get_node("Beard")
		for kind in KINDS:
			check(beard.find_blend_shape_by_name(kind)>=0 and beard.find_blend_shape_by_name(kind+"Nod")>=0,"beard %d was laid on this: %s (tools/looks/beard_lie.py)" % [style,kind])
	if failures:
		actor.free()
		return
	for on in ON:
		dressed(actor,on)
		check(none.call() if ON[on]=="" else lies.call()==[ON[on]],"%s, and the beard lies on %s" % [on,lies.call()])
	dressed(actor,"sun_tabard+flax")
	actor.set_guise([1,0,0,0,1,0,0,0,0,0])
	check(not actor.skeleton.has_node("Beard"),"shaved")
	actor.set_guise([3,0,0,0,0,0,0,0,0,0])
	check(lies.call()==["Tabard"],"a beard grown while the tabard is on")
	dressed(actor,"+flax")
	check(lies.call()==["Shirt"],"and the tabard taken off again")
	actor.wear_gear(false)
	dressed(actor,"+flax")
	await process_frame
	check(none.call(),"in the outfit they were painted in a beard lies as it was made")
	actor.wear_gear(true)
	dressed(actor,"sun_tabard+flax")
	await process_frame
	check(lies.call()==["Tabard"],"and back in the tabard")
	actor.free()

func whole(body: String):
	var worst := {}
	for on in ON:
		var actor := Traveler.new()
		actor.set_body(body)
		actor.geared = true
		root.add_child(actor)
		dressed(actor,on)
		actor.arm("")
		# Every beard on one face, and on the tabard everybody with the one they come with.
		var guises: Array = LONG[body].map(func(style): return [1,style])
		if on=="sun_tabard+flax":
			for i in Beard.COMES.get(body,[]).size():
				if Beard.worn(body,i+1,0) in LONG[body]:
					guises.append([i+1,0])
		var man := Man.new()
		for bent in 2:
			if bent:
				actor.acting = Manners.new()
				actor.acting.gaze = Vector3(0,-2,-3)
				for i in 70:
					actor.pose(Vector2.ZERO,1/60.,man,false)
			else:
				actor.pose(Vector2.ZERO,1/60.,man,false)
			var rig: Skeleton3D = actor.skeleton
			var mid := rig.get_bone_global_pose(rig.find_bone("Head")).origin+Vector3(0,-WIDE*.8,0)
			mid.x = 0
			var cloth := sheet()
			for piece: MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
				if not String(piece.name) in AWAY and piece.is_visible_in_tree() and piece.skin and piece.mesh and piece.mesh.get_surface_count():
					drawn(piece,rig,mid,cloth,sheet())
			for guise in guises:
				actor.set_guise([guise[0],0,0,0,guise[1],0,0,0,0,0])
				var front := sheet()
				var back := sheet()
				back.fill(-9.0)
				drawn(rig.get_node("Beard"),rig,mid,front,back)
				var seen := 0
				var behind := 0
				var off := []
				for i in front.size():
					if front[i]<9:
						seen += 1
						behind += int(cloth[i]<front[i]-.0005)
						if cloth[i]<9:
							off.append(cloth[i]-back[i])
				off.sort()
				var much := 100.0*behind/maxi(seen,1)
				var loose: float = off[off.size()/2]
				var name := "%s_%d, beard %d, on %s%s" % [body,guise[0],Beard.worn(body,guise[0],guise[1]),on," with the head bent" if bent else ""]
				check(seen>400 and much<=HIDDEN[bent],"%s: %.1f in a hundred of it is hidden" % [name,much])
				# A cloak's clasp holds it off the shirt.
				check(ON[on]=="Cloak" or loose<LOOSE,"%s: it hangs %.0f mm off" % [name,loose*1000])
				if "--all" in OS.get_cmdline_user_args():
					print("%s: %.1f hidden, %.0f mm off" % [name,much,loose*1000])
				worst[bent] = maxf(worst.get(bent,0.0),much)
		actor.free()
	print("%-11s at most %.1f in a hundred of a long beard hidden, and %.1f with the head bent" % [body,worst[0],worst[1]])

func sheet() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(2*WIDE/DOT)**2)
	out.fill(9.0)
	return out

func lists(mesh: Mesh) -> Dictionary:
	if not made.has(mesh):
		var a := mesh.surface_get_arrays(0)
		var n: int = a[Mesh.ARRAY_VERTEX].size()
		made[mesh] = {"at":a[Mesh.ARRAY_VERTEX],"way":a[Mesh.ARRAY_NORMAL],"tris":a[Mesh.ARRAY_INDEX],"bones":a[Mesh.ARRAY_BONES],"weights":a[Mesh.ARRAY_WEIGHTS],
			"each":a[Mesh.ARRAY_BONES].size()/n,"uv2":a[Mesh.ARRAY_TEX_UV2],"colour":a[Mesh.ARRAY_COLOR],"shapes":mesh.surface_get_blend_shape_arrays(0) if mesh.get_blend_shape_count() else []}
	return made[mesh]

# A piece as it is on the figure now, on a sheet of dots seen from the front: what is nearest on each, and what is furthest.
func drawn(piece: MeshInstance3D,rig: Skeleton3D,mid: Vector3,near: PackedFloat32Array,far: PackedFloat32Array):
	var m := lists(piece.mesh)
	var at: PackedVector3Array = m.at.duplicate()
	if piece.name=="Beard":
		for i in m.shapes.size():
			var much := piece.get_blend_shape_value(i)
			if much:
				var to: PackedVector3Array = m.shapes[i][Mesh.ARRAY_VERTEX]
				for k in at.size():
					at[k] += much*(to[k]-m.at[k] if piece.mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED else to[k])
	var paint := piece.material_override as ShaderMaterial
	var deep := 0.0
	var tuck := 0.0
	if paint and String(piece.name).begins_with("Worn"):
		deep = paint.get_shader_parameter("deep") if paint.get_shader_parameter("deep")!=null else 0.0
		tuck = paint.get_shader_parameter("tuck") if paint.get_shader_parameter("tuck")!=null else 0.0
	var moves := []
	for i in piece.skin.get_bind_count():
		var b := piece.skin.get_bind_bone(i)
		moves.append(rig.get_bone_global_pose(b if b>=0 else rig.find_bone(piece.skin.get_bind_name(i)))*piece.skin.get_bind_pose(i))
	var each: int = m.each
	var wide := int(2*WIDE/DOT)
	for k in at.size():
		var p := at[k]
		if deep or tuck:          # painted_worn.gdshader
			p -= m.way[k]*maxf(maxf(deep,0)*fmod(m.uv2[k].x,2),maxf(-deep*(m.colour[k].r if m.colour else 0.0),tuck*fmod(m.uv2[k].y,2)))
		var q := Vector3.ZERO
		for i in range(k*each,k*each+each):
			if m.weights[i]>0:
				q += m.weights[i]*(moves[m.bones[i]]*p)
		at[k] = Vector3((q.x-mid.x+WIDE)/DOT-.5,(q.y-mid.y+WIDE)/DOT-.5,q.z)
	var tris: PackedInt32Array = m.tris
	for t in range(0,tris.size(),3):
		var a := at[tris[t]]
		var b := at[tris[t+1]]
		var c := at[tris[t+2]]
		var d := (b.x-a.x)*(c.y-a.y)-(c.x-a.x)*(b.y-a.y)
		if absf(d)<1e-9:
			continue
		for y in range(maxi(ceili(minf(a.y,minf(b.y,c.y))),0),mini(floori(maxf(a.y,maxf(b.y,c.y)))+1,wide)):
			for x in range(maxi(ceili(minf(a.x,minf(b.x,c.x))),0),mini(floori(maxf(a.x,maxf(b.x,c.x)))+1,wide)):
				var v := ((x-a.x)*(c.y-a.y)-(c.x-a.x)*(y-a.y))/d
				var w := ((b.x-a.x)*(y-a.y)-(x-a.x)*(b.y-a.y))/d
				if v>=0 and w>=0 and v+w<=1:
					var z := a.z*(1-v-w)+b.z*v+c.z*w
					var i := y*wide+x
					near[i] = minf(near[i],z)
					far[i] = maxf(far[i],z)
