extends "res://vellum.gd"
# Preview of the icon library on the satchel's own colours and socket size.
# Open icons/sheet.tscn and press F6, or capture it from the command line:
#   godot --path game --resolution 1280x1960 res://icons/sheet.tscn -- capture=/tmp/icons.png
# The top band puts each current procedural satchel icon (vellum.gd) beside the
# library icon suggested for the same item, both at satchel size.

const SOCKET := Vector2(44,48)
const ICON := 32.0
const CELL := Vector2(84,66)
const COLUMNS := 15
const GROUP_TINT := {"hud":GOLD,"care":GOLD,"skills":PAPER,"professions":PAPER}
var icons: Array = []
var textures := {}

func _ready():
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://icons/icons.json"))
	icons = data.icons
	for entry in icons:
		textures[entry.id] = load(entry.path)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	queue_redraw()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("capture="):
			capture(arg.trim_prefix("capture="))

func capture(path: String):
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ",path)
	get_tree().quit()

func tint_for(entry) -> Color:
	for id in entry.suggested_for:
		if Wardrobe.ITEMS.has(id):
			return Color(Wardrobe.ITEMS[id].color)
	return GROUP_TINT.get(entry.group,PAPER)

func library_icon(id: String, center: Vector2, color: Color, size := ICON):
	draw_texture_rect(textures[id],Rect2(center-Vector2(size,size)/2,Vector2(size,size)),false,color)

func socket_frame(pos: Vector2, highlight := false):
	frame(Rect2(pos,SOCKET),Color("354334") if highlight else DARK,GOLD if highlight else Color("786440"))

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),INK)
	var w := int(size.x)
	title("The Clearing · icon library · %d icons from game-icons.net (see CREDITS.md)" % icons.size(),26,17,GOLD,0,w)
	# Current satchel drawing against the suggested library icon, item by item.
	title("Satchel items: current drawing (left) and library suggestion (right), 44 × 48 sockets",54,13,MUTED,0,w)
	var x := 12.0
	for id in Wardrobe.ITEMS:
		var found := ""
		for entry in icons:
			if id in entry.suggested_for:
				found = entry.id
		socket_frame(Vector2(x,64))
		icon(id,Vector2(x,64)+SOCKET/2)
		socket_frame(Vector2(x+46,64),true)
		if found:
			library_icon(found,Vector2(x+46,64)+SOCKET/2,Color(Wardrobe.ITEMS[id].color))
		title(id,128,11,MUTED,int(x),90)
		x += 84
	# Every icon, grouped, at satchel size with its id.
	var y := 150.0
	var group := ""
	var column := 0
	for entry in icons:
		if entry.group!=group:
			group = entry.group
			if column:
				y += CELL.y
			column = 0
			title(group.to_upper(),int(y)+14,12,GOLD,10,140)
			y += 20
		var pos := Vector2(10+column*CELL.x,y)
		var center := pos+Vector2(CELL.x/2,SOCKET.y/2)
		socket_frame(center-SOCKET/2)
		library_icon(entry.id,center,tint_for(entry))
		title(entry.id,int(pos.y+SOCKET.y+13),11,PAPER,int(pos.x),int(CELL.x))
		column += 1
		if column==COLUMNS:
			column = 0
			y += CELL.y
	# A strip at other likely sizes: 16 px HUD hint, 24 px log line, 64 px window.
	y += CELL.y+24
	title("Same icons at 16, 24, 48 and 64 px on parchment",int(y),13,MUTED,0,w)
	y += 12
	draw_rect(Rect2(10,y,w-20,84),PAPER)
	var px := 20.0
	for id in ["health","balance","spirit","satchel","ledger","share","fallen","rat","glints","shirt"]:
		for s in [16,24,48,64]:
			library_icon(id,Vector2(px+s/2.0,y+42),Color("3a2f21"),s)
			px += s+6
		px += 10
		if px>w-160:
			break
