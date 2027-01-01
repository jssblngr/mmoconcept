# 0.48, from the development panel. A list of places to go to at once, for looking the
# world over without walking it. The places are in data/landmarks.json. In shared play
# it opens only where the server allows it (0.106, world.gd teleports), and only asks:
# the server looks the place up by its id and moves them, or doesn't.
extends "res://vellum.gd"

signal chosen(title: String,at: Vector2,what: String,id: String)   # what waits there, or nothing
const Content = preload("res://content.gd")
const Protocol = preload("res://protocol.gd")
# Five columns, and the longest of them, have to fit 1280 × 720 clear of the bar.
const COLUMN := 244
const ROW := 29
const TOP := 98
var groups: Array = []
var shared := false        # with others: without the canoes, which are for solo play
var whom := ""             # who is sent there instead of oneself, by a game master (server/gm.gd)
var choices := {}
var hover := Vector2.ZERO

func _ready():
	var all: Array = Content.data("landmarks").get("groups",[])
	for i in all.size():
		var stops := []
		for k in all[i].stops.size():
			if not shared or not all[i].stops[k][2]:
				stops.append(all[i].stops[k]+["%d:%d" % [i,k]])
		groups.append({"title":all[i].title,"stops":stops})
	var most := 0
	for group in groups:
		most = maxi(most,group.stops.size())
	size = Vector2(28+COLUMN*groups.size(),TOP+ROW*most+22)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	mouse_exited.connect(func(): hover = Vector2.ZERO; queue_redraw())
	hide()

func toggle():
	visible = not visible
	queue_redraw()

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = event.position
		queue_redraw()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		for rect in choices:
			if rect.has_point(event.position):
				hide()
				var stop: Array = choices[rect]
				chosen.emit(stop[0],stop[1],stop[2],stop[3])
				return

func _draw():
	choices.clear()
	frame(Rect2(Vector2.ZERO,size),INK,GOLD)
	frame(Rect2(6,6,size.x-12,size.y-12),Color.TRANSPARENT,Color("615638"))
	title("Go to a landmark" if not whom else "Send everybody near you to…" if whom==Protocol.NEAR_ME else "Send %s to…" % whom,38,22,GOLD,0,int(size.x))
	title("Esc to close" if shared else "Solo play only   ·   Esc to close",60,13,MUTED,0,int(size.x))
	for i in groups.size():
		var x := 14+COLUMN*i
		title(groups[i].title,TOP-13,16,GOLD,x,COLUMN)
		for k in groups[i].stops.size():
			var stop: Array = groups[i].stops[k]
			var rect := Rect2(x+6,TOP+ROW*k,COLUMN-12,ROW-4)
			var over := rect.has_point(hover)
			choices[rect] = stop
			frame(rect,Color("384934") if over else Color("1d332e"),GOLD if over else Color("796844"))
			# A long name is written smaller rather than cut off.
			var fits := 14
			while fits>10 and measure(stop[0],fits)>rect.size.x-8:
				fits -= 1
			title(stop[0],int(rect.position.y)+18,fits,PAPER,int(rect.position.x),int(rect.size.x))
