# Who the residents are and what they wear. A resident is made of what a traveller
# can choose at the barber's (guise.gd), in one of the fourteen painted outfits, dyed in
# colours of their own: the outer cloth (cloak, shawl, plaid, or the Frosk man's shirt),
# the one under it (tunic or dress) and the third (breeches, or the Minou man's sash). A
# colour left out stays as painted, and so do leather, metal, thread, linen sleeves and
# fur. "hands" is for whoever has theirs in a dye vat or a charcoal heap all day, "apron"
# gives them one, "scars" are Varn's, "stains" and "mends" are the two brothers', and "hat" is a kind of
# headgear.gd's, its colour and its band's.
#
# There are 47 of them and hardly two have a picture in common, so theirs are half the
# size of a traveller's (tools/looks/folk_small.py). Nobody sees them closer than across a
# lane, or in a portrait of 82 dots. That is why this dresses them by itself, piece by
# piece as Guise.wear() does, and never has a new head's or a figure's large picture read.
#
# Who wears what is in data/residents.json. Only pictures: a server never asks.
extends RefCounted

const Guise = preload("res://guise.gd")
const Face = preload("res://face.gd")
const Hair = preload("res://hair.gd")
const Beard = preload("res://beard.gd")
const Ornament = preload("res://ornament.gd")
const Headgear = preload("res://headgear.gd")
const Painted = preload("res://painted.gd")
const FOLK := "res://art/painted/folk/"
const CLOTHS := ["outer","under","third"]
# Heads made for one person, which the barber doesn't have (tools/looks/people/folk_m.py): the family
# of faces each is in, its number there, and the number of its own hair (hair_brothers.py).
# content.gd HEADS says whose body it goes on.
# The monk by Mab's fire has a shaved head growing out, which is the Human man's Cropped.
const HEADS := {"chum": ["folk_m",1,1], "tibb": ["child_m",1,2], "three": ["monk_m",1,0]}
const CROPPED := 1
static var _was := {}
static var _made := {}

# What colour each cloth is in the painting (tools/looks/cloth_masks.py).
static func painted() -> Dictionary:
	if _was.is_empty():
		_was = load(FOLK+"cloth.json").data
	return _was

# Somebody with a new face, their hair, beard and all, in cloth of their own.
static func wear(skeleton: Skeleton3D,body: String,guise: Array,cloth: Dictionary):
	# The child's clothes, hair and colours are the Human man's.
	body = Painted.clothes(body)
	var face: int = guise[Guise.FACE]
	var all := Guise.full(body,guise)
	var ink := func(field: int): return Guise.ink(Guise.entry(body,field,guise[field])[1]) if guise[field]>0 else null
	# Whose face it is. Hair and all else stay the body's.
	var own: Array = HEADS.get(cloth.get("head",""),[body,face])
	Face.swap(skeleton,own[0],own[1])
	var head: MeshInstance3D = skeleton.get_node("Face")
	var scarf = null
	if Guise.kind_of(body):
		head.material_override = hide(body,all)
		var crown := Hair.fitting(body,all[Guise.HAIR])
		if crown==0 or crown==Hair.NO_CREST:
			Face.drop(skeleton,"Hair")
		else:
			# It goes with the hide until it is given a colour.
			var tint: Color = Color(Guise.entry(body,Guise.TONE,all[Guise.TONE])[1]) if all[Guise.TONE]>0 else Color(Guise.entry(body,Guise.SKIN,all[Guise.SKIN])[2]) if all[Guise.SKIN]>0 else Hair.NATURAL[body]
			Face.top(skeleton,body,face,crown,tint)
	else:
		var tone = ink.call(Guise.TONE)
		if Guise.scarfed(body,guise):
			# The colour is the scarf's. Her hair and brows are her own.
			scarf = Color(tone.x,tone.y,tone.z) if tone!=null else null
			tone = null
		var chin = ink.call(Guise.BEARD_TONE)
		var beard := Beard.worn(body,face,guise[Guise.BEARD])
		var dye: Color = Face.tint(own[0],own[1],tone if chin==null else chin)
		head.material_override = skin(own[0],own[1],[ink.call(Guise.SKIN),tone,ink.call(Guise.EYES)],beard,dye)
		if cloth.has("head"):
			crop(skeleton,body,own,guise[Guise.HAIR],dye)
		else:
			Face.groom(skeleton,body,face,tone,guise[Guise.HAIR])
		Beard.wear(skeleton,body,face,beard,dye,Beard.depth(Guise.hair_on(body,guise)) if chin==null else Beard.depth(-1))
	Hair.dye(skeleton,scarf)
	Ornament.wear(skeleton,body,Guise.hair_on(body,guise),guise[Guise.ORNAMENT],face,func(s): return Face.fitted(s,Face.known(body,face).get("hang",[])))
	for bead in ["Fen_Eye0","Fen_Eye1","Fen_Whiskers"]:
		if skeleton.has_node(bead):
			skeleton.get_node(bead).hide()
	var paint := outfit(body,all,cloth)
	var figure: MeshInstance3D = skeleton.get_node("Outfit")
	figure.set_surface_override_material(0,paint)
	figure.material_override = null
	if skeleton.has_node("Mend"):
		skeleton.get_node("Mend").material_override = paint
	# The cloth made good under a lifted plait is all cloak (face.gd mend()).
	if skeleton.has_node("Back") and cloth.has("outer"):
		skeleton.get_node("Back").material_override = behind(body,cloth.outer)
	apron(skeleton,body,cloth.get("apron",""))
	if cloth.has("blankets"):
		bundle(skeleton,body)
	if cloth.has("hat") and not skeleton.has_node("Headgear"):
		Headgear.wear(skeleton,body,cloth.hat[0],cloth.hat.slice(1))

# Hair on a head that is not one of the body's own, as Face.top() has it: what it comes with, or
# another style cut for the body.
static func crop(skeleton: Skeleton3D,body: String,own: Array,style: int,tint: Color):
	var was := Face.known(own[0],own[1])
	style = Hair.fitting(body,style)
	for piece in ["FaceHair","Hair"]:
		Face.drop(skeleton,piece)
	var hair := Hair.piece("folk_m",own[2],tint) if style==0 and own[2]>0 else Hair.piece(body,maxi(style,CROPPED),tint)
	hair.set_meta("style",style)
	hair.layers = skeleton.get_node("Outfit").layers
	hair.skin = Face.fitted(hair.skin,was.hang)
	skeleton.add_child(hair)
	Hair.tuck(skeleton,skeleton.get_meta("hooded",false))

# Tucked under the belt (tools/looks/aprons.py).
static func apron(skeleton: Skeleton3D,body: String,colour: String):
	if skeleton.has_node("Apron") or colour=="":
		return
	Face.hang(skeleton,FOLK+body+"_apron","Apron")
	var piece: MeshInstance3D = skeleton.get_node("Apron")
	piece.material_override = Headgear.paint()
	piece.set_instance_shader_parameter("dye",Color(colour))

# Three of them, over the head, round the shoulders and over the legs, for somebody who sits by a
# fire (tools/looks/blankets.py). They were draped on him as sitting.gd has him, so standing up he
# would trip.
static func bundle(skeleton: Skeleton3D,body: String):
	if skeleton.has_node("Blankets"):
		return
	var path := FOLK+body+"_blankets"
	Face.hang(skeleton,path,"Blankets")
	var wool := StandardMaterial3D.new()
	wool.albedo_texture = load(path+"_color.jpg")
	wool.roughness = .95
	wool.metallic_specular = .1
	wool.cull_mode = BaseMaterial3D.CULL_DISABLED
	skeleton.get_node("Blankets").material_override = wool

static func kept(key: Array) -> ShaderMaterial:
	var old: WeakRef = _made.get(key)
	return old.get_ref() if old else null

static func keep(key: Array,m: ShaderMaterial) -> ShaderMaterial:
	_made[key] = weakref(m)
	return m

# The figure itself. One material for the street and the conversation window.
static func outfit(body: String,all: Array,cloth: Dictionary) -> ShaderMaterial:
	var key := ["outfit",body,all,cloth]
	var had := kept(key)
	if had:
		return had
	var m := Guise.dyed(FOLK+body,FOLK+body,Guise.painted()[body],body,all)
	m = m.duplicate()
	m.shader = load("res://art/painted_garb.gdshader")
	m.set_shader_parameter("cloth",load(FOLK+body+"_cloth.png"))
	if cloth.has("scars"):
		m.set_shader_parameter("scars",load(FOLK+body+"_scars.png"))
	for wear in ["stains","mends"]:
		if cloth.has(wear):
			m.set_shader_parameter("wear",load(FOLK+body+"_"+wear+".png"))
	if cloth.has("head"):
		# Their hands go with the head they have.
		var own: Array = HEADS[cloth.head]
		m.set_shader_parameter("skin",Guise.colour(Face.known(own[0],own[1]).hands))
	dye(m,body,cloth)
	return keep(key,m)

static func dye(m: ShaderMaterial,body: String,cloth: Dictionary):
	var was: Array = painted()[body]
	m.set_shader_parameter("dyed",Vector3(float(cloth.has("outer")),float(cloth.has("under")),float(cloth.has("third"))))
	for i in CLOTHS.size():
		m.set_shader_parameter(CLOTHS[i]+"_was",Guise.colour(was[i]))
		if cloth.has(CLOTHS[i]):
			m.set_shader_parameter(CLOTHS[i],Guise.ink(cloth[CLOTHS[i]]))
	if cloth.has("hands"):
		var c := Color(cloth.hands)
		m.set_shader_parameter("stain",Vector4(c.r,c.g,c.b,.78))

# The mended cloth has a picture of its own, and is dyed all over.
static func behind(body: String,colour: String) -> ShaderMaterial:
	var key := ["behind",body,colour]
	var had := kept(key)
	if had:
		return had
	var m := ShaderMaterial.new()
	m.shader = load("res://art/painted_garb.gdshader")
	m.set_shader_parameter("picture",load(Hair.PIECES+body+"_scalp.jpg"))
	m.set_shader_parameter("cloth",preload("res://art/all_outer.tres"))
	dye(m,body,{"outer":colour})
	return keep(key,m)

# A Frosk's or a Minou's head, as Guise.hide() has it.
static func hide(body: String,all: Array) -> ShaderMaterial:
	var face: int = all[Guise.FACE]
	var m := Guise.dyed("%s%s_%d" % [FOLK,body,face],FOLK+body+"_face",Face.known(body,face),body,all)
	m.set_shader_parameter("sheen",0.0)
	return m

# Anybody else's, as Face.paint() has it, without the relief. inks are for skin, hair and eyes,
# or null for as made. beard is what grows there, and hair its colour.
static func skin(body: String,face: int,inks: Array,beard: int,hair: Color) -> ShaderMaterial:
	var key := ["skin",body,face,beard,hair]+inks
	var had := kept(key)
	if had:
		return had
	var was := Face.known(body,face)
	var name := "%s%s_%d" % [FOLK,body,face]
	var m := ShaderMaterial.new()
	m.shader = load("res://art/painted_face.gdshader")
	m.set_shader_parameter("picture",load(name+"_color.jpg"))
	m.set_shader_parameter("look",load(name+"_look.png"))
	for i in 3:
		var part: String = ["skin","hair","eyes"][i]
		m.set_shader_parameter(part+"_was",Guise.colour(was[part]))
		if inks[i]!=null:
			m.set_shader_parameter("own_"+part,true)
			m.set_shader_parameter(part,inks[i])
	if beard>0:
		var under: Color = Beard.STYLES[beard].under
		m.set_shader_parameter("under",Vector4(under.r,under.g,under.b,under.a))
		m.set_shader_parameter("undergrowth",load(Beard.PIECES+"undergrowth.png"))
		m.set_shader_parameter("stubble",Vector3(hair.r,hair.g,hair.b)*.8)
	elif was.has("stubble"):
		m.set_shader_parameter("bristly",1.0)
		m.set_shader_parameter("stubble",Guise.colour(was.stubble))
	return keep(key,m)
