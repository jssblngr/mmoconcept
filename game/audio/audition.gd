extends Control

# Listening room. Open audio/audition.tscn in the editor and press F6 (Run
# Current Scene). Click a sound to hear its next take; click a bed or the care
# loop again to stop it. Volumes and pitch spread are the ones the game uses.

const MANIFEST := "res://audio/sounds.json"
var players := {}
var takes := {}
var rng := RandomNumberGenerator.new()
var note := Label.new()

func _ready():
	rng.randomize()
	var manifest = load(MANIFEST)
	var sounds: Array = manifest.data.sounds if manifest is JSON else []
	var backdrop := ColorRect.new()
	backdrop.color = Color("1d2320")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 24
	scroll.offset_top = 20
	scroll.offset_right = -24
	scroll.offset_bottom = -90
	add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	var title := Label.new()
	title.text = "The Clearing · listening room   (%d sounds)" % sounds.size()
	title.add_theme_font_size_override("font_size",22)
	column.add_child(title)
	var stop := Button.new()
	stop.text = "Stop everything"
	stop.pressed.connect(func():
		for p in players.values():
			p.stop())
	column.add_child(stop)
	var kind := ""
	for entry in sounds:
		if entry.kind!=kind:
			kind = entry.kind
			var heading := Label.new()
			heading.text = "\n"+kind.capitalize()
			heading.add_theme_color_override("font_color",Color("e6ad50"))
			column.add_child(heading)
		var button := Button.new()
		var count: int = entry.files.size()
		button.text = "%s   ·   %s%s" % [entry.id,entry.describe,"   (%d takes)"%count if count>1 else ""]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.tooltip_text = "\n".join(entry.provenance.map(func(p): return "%s by %s, %s" % [p.title,p.author,p.licence]))+"\n"+entry.changes
		button.pressed.connect(audition.bind(entry))
		column.add_child(button)
	add_child(note)
	note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	note.offset_top = -84
	note.offset_left = 24
	note.offset_right = -24
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override("font_color",Color("cfd6c8"))
	note.text = "Hover a sound for its source and licence. Beds and the care loop keep playing until clicked again."

func audition(entry: Dictionary):
	var player: AudioStreamPlayer = players.get(entry.id)
	if not player:
		player = AudioStreamPlayer.new()
		add_child(player)
		players[entry.id] = player
	if entry.loop and player.playing:
		player.stop()
		note.text = entry.id+" stopped."
		return
	var take: int = takes.get(entry.id,-1)+1
	take %= entry.files.size()
	takes[entry.id] = take
	var stream = load(entry.files[take])
	stream.loop = bool(entry.loop)
	player.stream = stream
	player.volume_db = float(entry.volume_db)
	var spread := float(entry.pitch_semitones)
	player.pitch_scale = pow(2.0,rng.randf_range(-spread,spread)/12.0)
	player.play()
	var p = entry.provenance[0]
	note.text = "%s  ·  take %d of %d  ·  %.1f dB  ·  %s by %s (%s)\n%s" % [entry.id,take+1,entry.files.size(),
		float(entry.volume_db),p.title,p.author,p.licence,entry.changes]
