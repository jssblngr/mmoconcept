# What a traveller has chosen to look like (0.60): a hairstyle or a crown, colours,
# a coat's pattern, a Thoom's markings, something in the hair. Ten small whole numbers in the order of FIELDS, saved and
# sent together. 0 is "as they came", and there is no face 0 to choose: everyone from before
# has a new face. The colours are in data/guises.json. The server asks tidy() before it
# keeps a choice; the picture is painted_guise.gdshader over the masks and
# patterns that tools/looks makes. docs/looks.md has the whole of it.
extends RefCounted

const Tone = preload("res://tone.gd")
const Content = preload("res://content.gd")
const Face = preload("res://face.gd")
const Hair = preload("res://hair.gd")
const Ornament = preload("res://ornament.gd")
const Beard = preload("res://beard.gd")
const Tailoring = preload("res://tailoring.gd")
const FOLDER := "res://art/painted/"
const FIELDS := ["face","skin","hair","tone","beard","beard_tone","pattern","eyes","mark","ornament"]
const PLAIN := [0,0,0,0,0,0,0,0,0,0]
enum { FACE, SKIN, HAIR, TONE, BEARD, BEARD_TONE, PATTERN, EYES, MARK, ORNAMENT }
# Whose painted face has a beard to colour. The new faces of five peoples have a choice of them.
const BEARDED := ["dwarf_m"]
# The painted heads are set aside (docs/decisions.md, 24 December): nobody is offered face 0, and
# a traveller saved with one has a new face. Until they choose, it is the person of the painting
# made again: the first of the five, but for the Human man.
const FIRST := {"human_m": 4}
static var LISTS: Dictionary = Content.data("guises")
static var _painted := {}
static var _made := {}

# How each part is coloured in the paintings (tools/looks/masks.py). Only
# drawing asks: a server never has to.
static func painted() -> Dictionary:
	if _painted.is_empty():
		_painted = load(FOLDER+"looks.json").data
	return _painted

static func people(body: String) -> String:
	return body.get_slice("_",0)

# Which list a field picks from on this body, or "" if it has no such choice.
static func list_of(body: String,field: int) -> String:
	var who := people(body)
	if not LISTS.offers.has(who):
		return ""
	match field:
		# Each body has faces of its own, so nobody takes one along to another.
		FACE: return "faces_"+body if LISTS.faces.has(body) else ""
		SKIN: return {"thoom":"hides","fen":"coats"}.get(who,"skins")
		# Styles and crowns are listed in hair.gd, which knows whom each one fits.
		HAIR: return "styles" if Hair.styles(body).size()>1 else ""
		TONE: return {"thoom":"crests","fen":""}.get(who,"hairs")
		# As with hair, beard.gd knows whom each one fits.
		BEARD: return "beards" if Beard.styles(body).size()>1 else ""
		BEARD_TONE: return "hairs" if body in BEARDED or Beard.styles(body).size()>1 else ""
		PATTERN: return {"thoom":"hide_patterns","fen":"coat_patterns"}.get(who,"")
		EYES: return "eyes"
		MARK: return "markings" if who in ["thoom","fen"] else ""
		# What is worn in the hair, for the bodies it was made to fit.
		ORNAMENT: return "ornaments" if LISTS.adorned.has(body) else ""
	return ""

# The hairstyle really worn: the one chosen, or the one a new face comes with.
static func hair_on(body: String,guise: Array) -> int:
	return guise[HAIR] if guise[HAIR]>0 or guise[FACE]==0 else int(Face.known(body,guise[FACE]).get("style",0))

# Whether what covers the hair is cloth, which then takes the colour chosen for hair.
static func scarfed(body: String,guise: Array) -> bool:
	return not guise.is_empty() and hair_on(body,guise)==Hair.SCARF

# How this body looks until somebody chooses.
static func plain(body: String) -> Array:
	var out := PLAIN.duplicate()
	if LISTS.faces.has(body):
		out[FACE] = FIRST.get(body,1)
	return out

# The numbers this body may have for a field, in the order to show them. 0, as they
# came, comes first and is always allowed, but for a face. With
# a guise, only the ornaments that go with the hair it has (Ornament.goes()): tidy()
# and the mirror both ask here.
static func offers(body: String,field: int,guise := []) -> Array:
	var list := list_of(body,field)
	if list=="":
		return [0]
	if field==FACE:
		return range(1,LISTS.faces[body].size()+1)
	if field==HAIR:
		return Hair.styles(body)
	if field==BEARD:
		return Beard.styles(body)
	if field==ORNAMENT:
		var all: Array = [0]+LISTS.adorned[body]
		return all if guise.is_empty() else all.filter(func(n): return Ornament.goes(body,hair_on(body,guise),int(n)))
	var key: String = "tone" if field==BEARD_TONE else FIELDS[field]
	return [0]+LISTS.offers[people(body)].get(key,[])

# The fields a barber can do something about for this body, as the mirror shows
# them: the head first, then the skin. With a guise, only those that would show on
# it: a Frosk without a crown has none to colour.
static func choices(body: String,guise := []) -> Array:
	return [FACE,HAIR,TONE,ORNAMENT,BEARD,BEARD_TONE,SKIN,PATTERN,MARK,EYES].filter(func(field):
		if offers(body,field,guise).size()<2:
			return false
		if field in [BEARD,BEARD_TONE] and not guise.is_empty():
			return has_chin(body,guise[FACE],field) and (field==BEARD or guise[FACE]==0 or Beard.worn(body,guise[FACE],guise[BEARD])>Beard.SHAVEN)
		return field!=TONE or guise.is_empty() or crowned(body,guise))

# Beards are for the new faces. A painted one keeps what it was painted with, and on the
# Dwarf man that can still be coloured.
static func has_chin(body: String,face: int,field: int) -> bool:
	return face>0 or (field==BEARD_TONE and body in BEARDED)

# Whether there is any hair or crown on them to colour.
static func crowned(body: String,guise: Array) -> bool:
	var style: int = full(body,guise)[HAIR]
	if guise[FACE]>0:
		return people(body)!="thoom" or (style>0 and style!=Hair.NO_CREST)
	return Hair.coloured(body,style)

static func entry(body: String,field: int,value: int) -> Array:
	if value>0 and field==FACE:
		return LISTS.faces[body][value-1]
	if value>0 and field==HAIR:
		return [Hair.STYLES[value].title]
	if value>0 and field==BEARD:
		return [Beard.STYLES[value].title]
	return LISTS[list_of(body,field)][value-1] if value>0 else []

# As one line of text, because a client's message holds no lists
# (protocol.gd read_json).
static func spell(guise: Array) -> String:
	return " ".join(guise.map(func(n): return str(int(n))))

# And back, from somebody who may say anything. tidy() still has the last word.
static func read(text: String) -> Array:
	var parts := text.split(" ")
	if text.length()>40 or parts.size()!=FIELDS.size():
		return PLAIN.duplicate()
	for part in parts:
		if not part.is_valid_int():
			return PLAIN.duplicate()
	return Array(parts).map(func(part): return part.to_int())

# A choice with whatever this body could not have chosen left as painted. Asked
# of anything that comes from a client or a file.
static func tidy(body: String,guise) -> Array:
	var out := plain(body)
	# A look saved before there was anything to wear in the hair has nine.
	if guise is Array and guise.size()==FIELDS.size()-1:
		guise = guise+[0]
	if guise is Array and guise.size()==FIELDS.size():
		for field in FIELDS.size():
			var value = guise[field]
			if (value is int or value is float) and value==floorf(value) and int(value) in offers(body,field):
				out[field] = int(value)
		for field in [BEARD,BEARD_TONE]:
			if not has_chin(body,out[FACE],field):
				out[field] = 0
	# Last, because it hangs on the hair.
	if out[ORNAMENT]>0 and not Ornament.goes(body,hair_on(body,out),out[ORNAMENT]):
		out[ORNAMENT] = 0
	return out

# Somebody has become someone else: what means the same on both comes along.
static func carry(from: String,to: String,guise: Array) -> Array:
	var out := guise.duplicate()
	for field in FIELDS.size():
		if list_of(from,field)!=list_of(to,field):
			out[field] = 0
	return tidy(to,out)

# What is really worn. A Thoom's or a Fen's new face comes with a hide or coat, its
# markings, eyes and perhaps a crown (Face.known().comes), and the whole of them wears
# those wherever nothing else was chosen, so that head, hands and tail agree. The
# marking colour that came goes only with the hide it came on.
static func full(body: String,guise: Array) -> Array:
	var out := guise.duplicate()
	if guise.is_empty() or guise[FACE]==0:
		return out
	var comes: Dictionary = Face.known(body,guise[FACE]).get("comes",{})
	for field in FIELDS.size():
		if out[field]==0 and not (field==MARK and guise[SKIN]>0):
			out[field] = int(comes.get(FIELDS[field],0))
	return out

# What the mirror calls each choice, and each choice's name.
static func title(body: String,field: int,guise := []) -> String:
	var who := people(body)
	match field:
		FACE: return "Face"
		SKIN: return "Coat" if who=="fen" else "Skin"
		HAIR: return "Crown" if who=="thoom" else "Hair"
		TONE: return "Crown colour" if who=="thoom" else "Scarf colour" if scarfed(body,guise) else "Hair colour"
		BEARD: return "Beard"
		BEARD_TONE: return "Beard colour"
		PATTERN: return "Markings" if who=="thoom" else "Pattern"
		EYES: return "Eyes"
		MARK: return "Marking colour"
		ORNAMENT: return "In the hair"
	return ""

static func named(body: String,field: int,value: int,guise := []) -> String:
	if value>0:
		return entry(body,field,value)[0]
	if field==TONE and scarfed(body,guise):
		return "Madder"
	return "Like the hair" if field==BEARD_TONE else "To match" if field==MARK or (field==TONE and people(body)=="thoom") else "Nothing" if field==ORNAMENT else "As you came"

static func chance(body: String,dice: RandomNumberGenerator) -> Array:
	var out := plain(body)
	for field in choices(body):
		var among := offers(body,field,out if field==ORNAMENT else [])
		out[field] = among[dice.randi_range(0,among.size()-1)]
	# Beards mostly match, and markings mostly go with the skin they are on.
	if dice.randf()<.7:
		out[BEARD_TONE] = 0
	if dice.randf()<.55:
		out[MARK] = 0
	if dice.randf()<.6:
		out[ORNAMENT] = 0
	return tidy(body,out)

static func colour(parts: Array) -> Vector3:
	return Vector3(parts[0],parts[1],parts[2])

static func ink(hex: String) -> Vector3:
	var c := Color(hex)
	return Vector3(c.r,c.g,c.b)

# What to show for a choice on the page: one colour, or a hide's or coat's
# three, markings first. guise says what the rest is, for whatever matches it.
static func swatch(body: String,field: int,value: int,guise: Array) -> Array:
	if value>0:
		return entry(body,field,value).slice(1).map(func(hex): return Color(hex))
	if field==TONE and scarfed(body,guise):
		return [Hair.MADDER]
	var was: Dictionary = painted()[body]
	# As they came means as the face came.
	if guise[FACE]>0 and field in [SKIN,TONE,BEARD_TONE,EYES,MARK]:
		was = Face.known(body,guise[FACE])
		var as_is := guise.duplicate()
		as_is[field] = 0
		var brought: int = full(body,as_is)[field]
		if brought>0:
			return swatch(body,field,brought,guise)
	var plain := func(part: String): return Color(was[part][0],was[part][1],was[part][2])
	match field:
		SKIN: return ["mark","skin","pale"].map(plain) if was.has("mark") else [plain.call("skin")]
		TONE:
			if guise[FACE]==0 and (guise[HAIR]>0 or body=="thoom_m"):
				return [Hair.NATURAL[body]]
			if people(body)=="thoom" and guise[FACE]>0:
				return [swatch(body,SKIN,guise[SKIN],guise)[1]]
			return [Color(was.tint) if was.has("tint") else plain.call("hair")]
		BEARD_TONE: return swatch(body,TONE,guise[TONE],guise) if guise[TONE]>0 or not was.has("beard") else [plain.call("beard")]
		MARK: return [swatch(body,SKIN,guise[SKIN],guise)[0]]
	return [plain.call("eyes")]

# The figure's own paint, as chosen. Null when everything is as painted, which
# costs nothing. One material for everybody who looks the same.
static func material(body: String,guise: Array) -> ShaderMaterial:
	if guise.is_empty() or not painted().has(body):
		return null
	var all := full(body,guise)
	# Something in the hair is no paint, and asks for none.
	all[ORNAMENT] = 0
	if all==PLAIN:
		return null
	# The hands go with a person's face. A Thoom or a Fen wears what theirs brought.
	var kind := kind_of(body)
	if kind and all.slice(1)==PLAIN.slice(1):
		return null
	return dyed(FOLDER+body,FOLDER+body,painted()[body],body,all)

# Only drawing asks for the figures: a server never loads them.
static func figures() -> GDScript:
	return load("res://painted.gd")

# How the skin beside the clothes is coloured as made.
static func bare(body: String) -> Dictionary:
	var was: Dictionary = painted()[body]
	var Painted := figures()
	if Painted.BARE.has(body):
		var skin: Vector3 = Painted.BARE[body]
		return {"skin": [skin.x,skin.y,skin.z], "hair": was.hair, "eyes": was.eyes}
	return was

static func Under() -> GDScript:
	return load("res://under.gd")

# The same for the figure in the clothes they wear: gear is Painted.dye()'s, and the dyes
# and the skin beside them are one material.
static func geared(body: String,guise: Array,gear: Array) -> ShaderMaterial:
	var all := full(body,guise)
	all[ORNAMENT] = 0
	# The Minou man's two bodies are laid out alike, so his markings serve both.
	return dyed(FOLDER+body+"_gear",FOLDER+body+("" if body=="fen_m" else "_gear"),bare(body),body,all,gear)

# A Thoom's or a Fen's new head, in the same colours by the same shader as the
# figure it is on. Its own pictures are beside it, and its markings are shared by
# every face of that body. Null when it is just as made.
static func hide(body: String,guise: Array) -> ShaderMaterial:
	var all := full(body,guise)
	if all.slice(1)==PLAIN.slice(1):
		return null
	var m := dyed("%s%s_%d" % [Face.FACES,body,all[FACE]],Face.FACES+body+"_face",Face.known(body,all[FACE]),body,all)
	m.set_shader_parameter("sheen",0.0)
	return m

# 0 people with hair, 1 Thoom, 2 Fen, as painted_guise.gdshader knows them.
static func kind_of(body: String) -> int:
	return {"thoom":1,"fen":2}.get(people(body),0)

# files are the pictures to colour, marks the start of the names of its markings,
# and was how it is coloured as made.
static func dyed(files: String,marks: String,was: Dictionary,body: String,guise: Array,gear := [],hose = null) -> ShaderMaterial:
	var key := [files]+guise+gear+[hose]
	var kept: WeakRef = _made.get(key)
	if kept and kept.get_ref():
		return kept.get_ref()
	var m := ShaderMaterial.new()
	m.shader = load("res://art/painted_gear.gdshader" if gear else "res://art/painted_guise.gdshader")
	if hose!=null:
		# The body under the clothes, with whatever trousers are worn over it, and the edges of the rest.
		m.shader = load("res://art/painted_under.gdshader")
		for i in 3:
			if Tailoring.DYES.has(hose[i]):
				m.set_shader_parameter(["shirt","trousers","boots"][i],Tone.ink4(Tailoring.DYES[hose[i]]))
		m.set_shader_parameter("usual",figures().LIGHT[body])
	if gear:
		var Painted := figures()
		m.set_shader_parameter("garments",load(files+"_dye.png"))
		m.set_shader_parameter("usual",Painted.LIGHT[body])
		m.set_shader_parameter("tuck",.028*Painted.stature(body) if gear[3] else 0.0)
		for i in 3:
			if Tailoring.DYES.has(gear[i]):
				m.set_shader_parameter(["shirt","trousers","boots"][i],Tone.ink4(Tailoring.DYES[gear[i]]))
	m.set_shader_parameter("picture",load(files+"_color.jpg"))
	m.set_shader_parameter("relief",load(files+"_relief.jpg"))
	m.set_shader_parameter("look",load(files+"_look.png"))
	var kind := kind_of(body)
	m.set_shader_parameter("kind",kind)
	m.set_shader_parameter("bearded",body in BEARDED)
	for part in ["hair","skin","eyes","beard"]:
		m.set_shader_parameter(part+"_was",colour(was.get(part,was.get("hair",[0,0,0]))))
	if guise[SKIN]>0:
		var row := entry(body,SKIN,guise[SKIN])
		m.set_shader_parameter("own_skin",true)
		m.set_shader_parameter("skin",ink(row[2 if kind else 1]))
		if kind:
			m.set_shader_parameter("mark",ink(row[1]))
			m.set_shader_parameter("pale",ink(row[3]))
	elif guise[FACE]>0 and not kind:
		# The hands go with the face.
		m.set_shader_parameter("own_skin",true)
		m.set_shader_parameter("skin",colour(Face.known(body,guise[FACE]).hands))
	if kind:
		if kind==2:
			m.set_shader_parameter("tones",Vector3(was.tones[0],was.tones[1],was.tones[2]))
		else:
			m.set_shader_parameter("tones",Vector3(was.shade,0,0))
		if guise[SKIN]==0 and (guise[PATTERN]>0 or guise[MARK]>0):
			# Other markings on the skin they were painted with.
			m.set_shader_parameter("own_skin",true)
			m.set_shader_parameter("skin",colour(was.skin))
			m.set_shader_parameter("mark",colour(was.mark))
			m.set_shader_parameter("pale",colour(was.pale))
		if guise[MARK]>0:
			m.set_shader_parameter("mark",ink(entry(body,MARK,guise[MARK])[1]))
		if guise[PATTERN]>0:
			m.set_shader_parameter("patterned",true)
			m.set_shader_parameter("pattern",load(marks+"_"+entry(body,PATTERN,guise[PATTERN])[1]+".jpg"))
	# Under a new face there is no painted hair left on the figure to dye, only cloth that lay beneath it.
	if guise[TONE]>0 and guise[FACE]==0:
		m.set_shader_parameter("own_hair",true)
		m.set_shader_parameter("hair_even",was.get("even",1.0))
		m.set_shader_parameter("hair",ink(entry(body,TONE,guise[TONE])[1]))
	# A beard goes with the hair until it is given a colour of its own.
	var chin: int = guise[BEARD_TONE] if guise[BEARD_TONE]>0 else guise[TONE]
	if chin>0 and body in BEARDED and guise[FACE]==0:
		m.set_shader_parameter("own_beard",true)
		m.set_shader_parameter("beard",ink(LISTS.hairs[chin-1][1]))
	if guise[EYES]>0:
		m.set_shader_parameter("own_eyes",true)
		m.set_shader_parameter("eyes",ink(entry(body,EYES,guise[EYES])[1]))
	_made[key] = weakref(m)
	return m

# Lay a guise over a painted figure's own surfaces. No guise at all is the figure as it was painted,
# head and all, which only the residents and shipmates still are. The Frosk have no such head.
static func wear(skeleton: Skeleton3D,body: String,guise: Array):
	var gear: Array = skeleton.get_meta("gear",[])
	# Nobody wears the clothes of today on a painted head.
	guise = PLAIN.duplicate() if guise.is_empty() and people(body)!="thoom" and not gear else tidy(body,guise)
	# With a headscarf on, the colour chosen is the cloth's, and the hair and brows are her own.
	var cloth = null
	if scarfed(body,guise):
		cloth = Color(entry(body,TONE,guise[TONE])[1]) if guise[TONE]>0 else null
		guise[TONE] = 0
	var all := full(body,guise)
	var inks := [SKIN,TONE,EYES].map(func(field): return ink(entry(body,field,guise[field])[1]) if guise[field]>0 else null)
	var paint := geared(body,guise,gear) if gear else material(body,guise)
	var style: int = guise[HAIR] if guise[FACE]==0 else 0
	# A new face takes the painted head away, so that goes back first.
	if style==0:
		Hair.bare(skeleton)
	if guise[FACE]>0 and kind_of(body):
		# A crown goes with the hide until it is given a colour.
		var crown: Color = Color(entry(body,TONE,all[TONE])[1]) if all[TONE]>0 else Color(entry(body,SKIN,all[SKIN])[2]) if people(body)=="thoom" and all[SKIN]>0 else Hair.NATURAL.get(body,Color.WHITE)
		Face.beast(skeleton,body,guise[FACE],hide(body,guise),all[HAIR],crown)
	else:
		Face.wear(skeleton,body,guise[FACE],inks,guise[HAIR],guise[BEARD],ink(entry(body,BEARD_TONE,guise[BEARD_TONE])[1]) if guise[BEARD_TONE]>0 else null)
	# With another hairstyle the painted head is in two parts, each with its paint.
	skeleton.get_node("Outfit").material_override = paint if style==0 else null
	if gear:
		Under().wear(skeleton,body,guise[FACE],gear,func():
			var all_ := full(body,guise)
			all_[ORNAMENT] = 0
			# A Frosk's or a Minou's is coloured as made as the first of their heads is.
			return dyed(FOLDER+"under/"+body,FOLDER+"under/"+body,Face.known(body,1) if kind_of(body) else bare(body),body,all_,[],gear))
	if skeleton.has_node("Mend"):
		skeleton.get_node("Mend").material_override = paint
	if style:
		Hair.wear(skeleton,body,style,Color(entry(body,TONE,guise[TONE])[1]) if guise[TONE]>0 else Hair.NATURAL[body],paint)
	Hair.dye(skeleton,cloth)
	Ornament.wear(skeleton,body,hair_on(body,guise),guise[ORNAMENT],guise[FACE],func(skin): return Face.fitted(skin,Face.known(body,guise[FACE]).get("hang",[])) if guise[FACE]>0 else skin)
	# The Fen man's eyes are two glass beads with a picture of their own. A new
	# head has eyes and whiskers itself.
	for bead in ["Fen_Eye0","Fen_Eye1","Fen_Whiskers"]:
		var eye: MeshInstance3D = skeleton.get_node_or_null(bead)
		if not eye:
			continue
		eye.visible = guise[FACE]==0
		if bead=="Fen_Whiskers":
			continue
		if guise[EYES]==0:
			eye.material_override = null
			continue
		var glass: StandardMaterial3D = eye.mesh.surface_get_material(0).duplicate()
		var c := Color(entry(body,EYES,guise[EYES])[1])
		glass.albedo_color = Color(c.r/.50,c.g/.52,c.b/.27)
		eye.material_override = glass
