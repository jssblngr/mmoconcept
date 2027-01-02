extends RefCounted

# The traveller's windows at the right (0.109). Until then they were one, with up to
# six tabs, and to look at the map was to put the satchel away. Each is a satchel.gd
# with the pages that belong together:
#   traveler   character, satchel and key items
#   skills     abilities and ledger
#   chart      the map (map_window.gd)
#   social     who is in the world (shared play)
# They stand side by side: the first to open keeps the edge of the screen, the next
# goes to its left, and when one closes the others move up. The gauges at the upper
# left are never covered. If there is no room for one more, the one that has been open
# longest closes, which on most screens leaves two.
#
# The map can be taken out of that row, to be kept in sight while running about. Then it
# is loose, and no longer one of opened: nothing makes room for it or closes it but M
# and its cross, and whatever asks whether anything is open isn't told of it.
#
# Those in the row can be left open on the run as well. They are glass then.

const Window_ = preload("res://satchel.gd")
const MapWindow = preload("res://map_window.gd")
const EDGE := 20.0           # from the edges of the screen
const GAP := 8.0             # between two of them
const GAUGES := 256.0        # what is kept clear at the left
var traveler: Window_
var skills := Window_.new(Window_.SKILLS)
var chart := MapWindow.new()
var social := Window_.new(Window_.SOCIAL)
var all: Array[Window_] = []     # in the order of their buttons (dock.gd)
var opened: Array[Window_] = []  # the one that has been open longest first
var large := 1.0              # on a phone, where there is room for one at a time (touch.gd)
var margin := EDGE           # and how far that one is from the edge of the screen
var kept := false            # a loose map was in sight when everything was put away

func _init(first: Window_):
	traveler = first
	all = [traveler,skills,chart,social]
	for window in all:
		window.visibility_changed.connect(changed.bind(window))
		# The sea chest makes the satchel wider.
		window.turned.connect(arrange)
	chart.loosened.connect(changed.bind(chart))

func changed(window: Window_):
	if not window.visible or window.loose:
		opened.erase(window)
	elif window not in opened:
		opened.append(window)
	arrange()

func arrange():
	if opened.is_empty() or not opened[0].is_inside_tree():
		return
	var room := opened[0].get_viewport_rect().size.x-2*EDGE-GAUGES
	while opened.size()>1 and (across()>room or large>1):
		opened[0].close()
	var from := margin
	for window in opened:
		window.stand(from)
		if large>1:
			# It grows from its upper right corner.
			window.pivot_offset = Vector2(window.size.x,0)
			window.scale = Vector2.ONE*large
			window.position.y = 10
		from += window.takes()+GAP

func across() -> float:
	return opened.reduce(func(sum,window): return sum+window.takes()+GAP,-GAP)

# ---------------------------------------------------------------- pages

# The window a page is in, or nothing: the travelers are only there in shared play.
func of(page: String) -> Window_:
	for window in all:
		if page in window.tabs():
			return window
	return null

func showing(page: String) -> bool:
	return all.any(func(window): return window.visible and window.page==page)

# The page showing closes its window. Any other opens, or is turned to.
func turn(page: String):
	if showing(page):
		of(page).close()
	else:
		of(page).open(page)

func close():
	for window in opened.duplicate():
		window.close()

func any() -> bool:
	return not opened.is_empty()

# A loose map as well, for a view with nothing in it or no world behind it.
func clear():
	kept = kept or (chart.loose and chart.visible)
	close()
	chart.close()

# And there it is again.
func back():
	if kept and chart.loose:
		chart.open("map")
	kept = false

# ---------------------------------------------------------------- all of them at once

func refresh(book):
	for window in all:
		window.refresh(book)

func redraw():
	for window in all:
		if window.visible:
			window.queue_redraw()

func typing() -> bool:
	return social.typing()

# What the pointer is on that could go on the bar (bar.gd), or "".
func pointed() -> String:
	for window in opened:
		if window.pointed():
			return window.pointed()
	return ""

# Whether the pointer has hold of a loose map, the one thing here that can be worked while
# running. All the others are glass then (satchel.gd give_way), and it steers through them.
func busy() -> bool:
	return chart.busy()

# How far to the right the rest of the screen is free.
func edge() -> float:
	return opened.reduce(func(least,window): return minf(least,window.get_global_rect().position.x-window.beside()*large),INF)
