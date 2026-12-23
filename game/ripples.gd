extends Node

# Ripples that something made (0.54): a wading traveller, a boat riding a wave,
# a pile the swell washes round, a fish taking a fly. A small tank of water, 32
# metres across, goes with the traveller, and the graphics card works out how
# its surface moves (art/ripples.gdshader), so rings spread, cross and come back
# off the bank. Client only and only to look at, like all of sea.gd.
#
# Two pictures take turns: each step reads one and writes the other. A third
# turns them into slopes that world/water.gdshader adds to the wind's waves.

const Ground = preload("res://world/ground.gd")
const CELLS := 256
const ACROSS := 32.0
const CELL := ACROSS/CELLS
const PACE := 1.0/60          # seconds for one step of each picture
const DROPS := 16

var turns: Array[SubViewport] = []
var looks: Array[ShaderMaterial] = []
var view: SubViewport
var corner := Vector2i(1<<30,0)     # the tank's west and north corner, in cells
var waiting := []                   # drops for the next step
var idle := 9.0                     # seconds since anything stirred
var _clock := 0.0

func build():
	for i in 3:
		var paper := ColorRect.new()
		paper.size = Vector2(CELLS,CELLS)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://art/ripples.gdshader")
		mat.set_shader_parameter("water_map",Ground.water_map())
		mat.set_shader_parameter("water_far",Ground.water_far())
		mat.set_shader_parameter("cells",float(CELLS))
		mat.set_shader_parameter("showing",i==2)
		paper.material = mat
		var port := SubViewport.new()
		port.name = ["Odd","Even","Slopes"][i]
		port.size = Vector2i(CELLS,CELLS)
		port.disable_3d = true
		port.transparent_bg = true
		port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		port.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
		port.add_child(paper)
		add_child(port)
		looks.append(mat)
		if i<2:
			turns.append(port)
		else:
			view = port
	looks[0].set_shader_parameter("before",turns[1].get_texture())
	looks[1].set_shader_parameter("before",turns[0].get_texture())
	looks[2].set_shader_parameter("before",turns[1].get_texture())
	Ground.surface().set_shader_parameter("wake",view.get_texture())

# Something pushes the water at p (east, north): radius in metres, push up to
# about .2. The strongest are kept when there are too many.
func drop(p: Vector2,radius: float,push: float):
	if turns.is_empty() or absf(push)<.0005:
		return
	waiting.append([p,radius,push])

# Around the traveller. reach is how far the tide has brought the shore in.
func advance(p: Vector2,reach: float,dt: float):
	if turns.is_empty():
		return
	var inside := waiting.filter(func(d): return absf(d[0].x-p.x)<ACROSS*.46 and absf(d[0].y-p.y)<ACROSS*.46)
	idle = 0.0 if inside else idle+dt
	var on := idle<7.0
	Ground.surface().set_shader_parameter("wake_area",Vector4(corner.x*CELL,corner.y*CELL,ACROSS,1.0 if on else 0.0))
	if not on:
		waiting.clear()
		corner = Vector2i(1<<30,0)
		return
	_clock = minf(_clock+dt,PACE*2)
	if _clock<PACE:
		return
	_clock -= PACE
	waiting = inside
	var to := Vector2i(floori((p.x-ACROSS*.5)/CELL),floori((-p.y-ACROSS*.5)/CELL))
	var moved := to-corner
	if absi(moved.x)>=CELLS or absi(moved.y)>=CELLS:
		moved = Vector2i(CELLS*4,0)       # nothing of the old tank is left
	corner = to
	waiting.sort_custom(func(a,b): return absf(a[2])>absf(b[2]))
	var drops := PackedVector4Array()
	drops.resize(DROPS)
	for i in mini(waiting.size(),DROPS):
		var d: Array = waiting[i]
		drops[i] = Vector4((d[0].x/CELL-corner.x)/CELLS,(-d[0].y/CELL-corner.y)/CELLS,maxf(d[1]/CELL,1.6),d[2])
	waiting.clear()
	var area := Vector4(corner.x*CELL,corner.y*CELL,ACROSS,0)
	looks[0].set_shader_parameter("moved",Vector2(moved))
	looks[0].set_shader_parameter("drops",drops)
	for i in 2:
		looks[i].set_shader_parameter("area",area)
		looks[i].set_shader_parameter("tide_out",reach)
		turns[i].render_target_update_mode = SubViewport.UPDATE_ONCE
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	Ground.surface().set_shader_parameter("wake_area",Vector4(area.x,area.y,ACROSS,1.0))
