extends CanvasLayer

# Residents speaking aloud to each other or to themselves (0.43), as small
# speech bubbles over their heads. The words come from folk.gd in solo play
# and from the server online. Never kept in the conversation history.

const Speech = preload("res://speech.gd")
const NEAR := 17.0
var coast
var bubbles := {}

func build(owner_coast):
	coast = owner_coast
	layer = -1      # over the world, under the panels

func say(id: String,line: String):
	if not coast.neighbors.actors.has(id):
		return
	# Called up through the floors of the lighthouse (sunglass.gd).
	if coast.motion.storey>0 and id==coast.Coal.DATA.keeper.resident:
		coast.fight.log_event("From below: “%s”" % line)
		return
	if not bubbles.has(id):
		var bubble := Speech.new()
		add_child(bubble)
		var edge := StyleBoxFlat.new()
		edge.bg_color = Color("1a2a22d8")
		edge.set_corner_radius_all(6)
		edge.content_margin_left = 12
		edge.content_margin_right = 12
		edge.content_margin_top = 5
		edge.content_margin_bottom = 6
		bubble.add_theme_stylebox_override("normal",edge)
		bubble.add_theme_color_override("font_color",Color("e9dfc4"))
		bubble.add_theme_font_size_override("font_size",16)
		bubble.tail.color = Color("1a2a22d8")
		bubbles[id] = bubble
	bubbles[id].speak(line)

func clear():
	for bubble in bubbles.values():
		bubble.queue_free()
	bubbles.clear()

func _process(dt):
	if bubbles.is_empty():
		return
	var occupied := []
	for id in bubbles.keys():
		var bubble = bubbles[id]
		bubble.remaining -= dt
		if bubble.remaining<=0:
			bubbles.erase(id)
			bubble.queue_free()
			continue
		var actor = coast.neighbors.actors[id]
		var near: bool = coast.motion.point.distance_to(coast.Residents.PEOPLE[id].place)<NEAR
		bubble.follow(actor if near and not (coast.talk.visible and coast.talk.speaker==id) else null,coast.camera,occupied)
