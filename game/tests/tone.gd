extends SceneTree

# The same colours whichever renderer draws: Macs draw by Metal, all others by OpenGL
# (tone.gd, art/tone.gdshaderinc). What goes wrong here is only ever seen on a Mac.
# And files read so that a Mac can't come to a stand over them (reading.gd).
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/tone.gd
const Tone = preload("res://tone.gd")
const Daylight = preload("res://daylight.gd")
const Reading = preload("res://reading.gd")
var failures := 0
var shaders := 0

func check(ok: bool,what: String):
	if not ok:
		failures += 1
		push_error("FAIL "+what)

func _initialize():
	files("res://")
	check(shaders>70,"%d shaders looked at" % shaders)
	lights()
	await reads()
	print("Tone failures ",failures," · ",shaders," shaders")
	quit(1 if failures else 0)

func files(folder: String):
	for inner in DirAccess.get_directories_at(folder):
		if not inner.begins_with(".") and folder.path_join(inner)!="res://tests":
			files(folder.path_join(inner))
	for file in DirAccess.get_files_at(folder):
		var path := folder.path_join(file)
		if file.ends_with(".gdshader") or file.ends_with(".gdshaderinc"):
			shader(path,bare(FileAccess.get_file_as_string(path)))
		elif file.ends_with(".gd"):
			script_(path,FileAccess.get_file_as_string(path))

static func bare(text: String) -> String:
	return RegEx.create_from_string("(?<!res:)//[^\n]*").sub(text,"",true)

func shader(path: String,text: String):
	var file := path.get_file()
	if "shader_type canvas_item" in text:
		return
	check(not "source_color" in text and not "OUTPUT_IS_SRGB" in text,file+" paints as the eye sees it")
	if not RegEx.create_from_string("shader_type\\s+spatial").search(text):
		return
	shaders += 1
	check("#include \"res://art/tone.gdshaderinc\"" in text,file+" knows the words")
	var from := text.find("void fragment()")
	var body := text.substr(from,text.find("\n}",from)-from)
	check(not RegEx.create_from_string("\\breturn\\b").search(body),file+" never leaves fragment() before the end")
	var said := []
	for line in body.split("\n"):
		var word: String = line.strip_edges()
		if word.begins_with("TONE_"):
			said.append(word)
		elif not said.is_empty() and word!="":
			check(false,file+" paints on after "+said[-1])
	var wants := "TONE_PAINTED"
	if "blend_add" in text:
		wants = "TONE_ADDED"
	elif "blend_mul" in text:
		wants = "TONE_SHADED"
	elif "blend_premul_alpha" in text:
		wants = "TONE_MELTED"
	elif RegEx.create_from_string("\\bALPHA\\b\\s*[*+]?=").search(body) and not "ALPHA_SCISSOR" in body:
		wants = "TONE_LAID" if "unshaded" in text else "TONE_LAID_LIT"
	check(said.has(wants),"%s ends with %s: %s" % [file,wants,said])
	check(said.has("TONE_SHONE")==(RegEx.create_from_string("\\bEMISSION\\b\\s*[*+]?=").search(body)!=null),file+" says what shines")

# A Color is turned into light on its way to a shader, a vector isn't.
func script_(path: String,text: String):
	if path!="res://reading.gd":
		check(not "load_threaded_" in text,path+" reads its files through reading.gd")
	var lines := text.split("\n")
	for i in lines.size():
		var line := lines[i]
		if "_shader_parameter(" in line and "Color(" in line:
			check("ink" in line,"%s:%d hands a shader its colour with Tone.ink" % [path,i+1])
		var plain := RegEx.create_from_string("(\\w+)\\.vertex_color_use_as_albedo = true").search(line)
		if plain and path!="res://firsts.gd":
			check(plain.get_string(1)+".vertex_color_is_srgb = true" in "\n".join(lines.slice(maxi(0,i-8),i+9)),"%s:%d says what its mesh's colours are" % [path,i+1])

# The sun over level ground and a fire near and far look as they do where the lamp is
# laid on top.
func lights():
	Tone._sums = 1
	for h in [6.5,9.0,12.0,16.0,19.0,21.0,0.0,3.0]:
		var now := Daylight.under(h,14.0)
		var env := Environment.new()
		var sun := DirectionalLight3D.new()
		sun.shadow_enabled = true
		sun.rotation_degrees = Daylight.angle(h,14.0)
		sun.light_color = now.light
		sun.light_energy = now.energy
		env.ambient_light_color = now.fill
		env.ambient_light_energy = now.fill_energy
		var fill := Tone.fill(env)
		var slant := sin(-sun.rotation.x)
		var before := Tone.full(sun.light_color,sun.light_energy*slant)
		Tone.sun(sun,env)
		var after := Tone.full(sun.light_color,sun.light_energy*slant)
		if before.y<=0 or slant<.2:
			continue
		for i in 3:
			var want := Tone.eye(Tone.GROUND[i]*fill[i])+Tone.eye(Tone.GROUND[i]*before[i])
			var got := Tone.eye(Tone.GROUND[i]*(fill[i]+after[i]))
			check(absf(want-got)<.004,"at %.1f the ground looks the same: %.3f %.3f" % [h,want,got])
		var lamp := OmniLight3D.new()
		lamp.shadow_enabled = true
		lamp.light_energy = 4.0
		lamp.omni_range = 9.0
		var fire := Color("ff9a48")
		Tone.fire(lamp,fire,env,[lamp])
		for away in [Tone.NEAR,Tone.FAR]:
			var had: float = Tone.full(fire,4.0*.5).x*Tone.ends(away,9.0)/away
			var has: float = Tone.full(lamp.light_color,lamp.light_energy*.5).x*Tone.ends(away,9.0)/pow(away,lamp.omni_attenuation)
			check(absf(Tone.eye(Tone.GROUND.x*fill.x)+Tone.eye(Tone.GROUND.x*had)-Tone.eye(Tone.GROUND.x*(fill.x+has)))<.006,"at %.1f a fire %.1f m off looks the same" % [h,away])
		lamp.free()
		sun.free()
	Tone._sums = 0
	var alone := DirectionalLight3D.new()
	alone.shadow_enabled = true
	alone.light_energy = .9
	Tone.sun(alone,Environment.new())
	check(alone.light_energy==float(PackedFloat32Array([.9])[0]),"with OpenGL nothing is changed")
	alone.free()

# Few at a time where that matters, all of them in the end, and as often as asked for.
func reads():
	var paths := []
	for file in ResourceLoader.list_directory("res://art"):
		if file.ends_with(".gdshader") and paths.size()<9:
			paths.append("res://art/"+file)
	check(paths.size()==9,"there are files to read")
	for sums in [1,0]:
		Tone._sums = sums
		for path in paths:
			check(Reading.ask(path)==OK,"asked for "+path)
		Reading.ask(paths[0])
		check(Reading.ask("res://art/no_such.gdshader")!=OK,"what isn't there can't be asked for")
		check(Reading._reading.size()==(Reading.FEW if sums else paths.size()),"%d read at once" % Reading._reading.size())
		# One of them can't wait, though its turn hasn't come.
		check(Reading.take(paths[8]) is Shader,"what can't wait is there at once")
		var frames := 0
		while frames<600 and not paths.slice(0,8).all(func(path): return Reading.is_read(path)):
			check(Reading._reading.size()<=Reading.most(),"never more at once")
			frames += 1
			await process_frame
		for path in paths.slice(0,8):
			check(Reading.is_read(path) and Reading.take(path) is Shader,path+" is read")
		check(Reading._files.size()==1 and Reading.take(paths[0]) is Shader,"what two asked for is there for both")
		check(Reading._files.is_empty() and Reading._reading.is_empty() and Reading._waiting.is_empty(),"nothing is kept after that")
		Reading.ask(paths[1])
		Reading.ask(paths[2])
		Reading.close()
		check(Reading._files.is_empty(),"nor when the game closes")
