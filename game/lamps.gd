extends Node3D

# Lamplight after dark (0.43). Client only; nothing here is gameplay.
#
# Fires, lanterns, the font and people's windows come up as the light goes.
# They are found on the workshop tiles as those are placed, by the prop they
# belong to, so a lantern dropped into a tile lights itself. The renderer
# allows few lamps on one surface and the M1 Air should pay for few, so only
# the POOL nearest places hold a real light, eased in and out; every other
# window still shows its warm pane, which costs nothing to light.
#
# Fires (0.44) flicker, sway and throw shadows, but only the nearest one casts
# them: a shadowed lamp draws everything round it again. Torches are lit one
# by one at dusk and go out at dawn; a campfire burns all day.
#
# Torches in people's hands (0.46) are places that move. A traveller's own
# always has a lamp and comes first for shadows, so walking with one throws
# the grass and the trees about. With no torch and no moon there is only the
# eye: a faint pool round the traveller, a few steps wide, that no one else
# sees and that a torch, the moon or the day puts out.

const Tone = preload("res://tone.gd")
const Clock = preload("res://clock.gd")
const Weather = preload("res://weather.gd")
const Ground = preload("res://world/ground.gd")
const Flame = preload("res://world/pieces/flame.gd")
const Moonglow = preload("res://moonglow.gd")
const Torch = preload("res://torch.gd")
const POOL := 7          # and the eye makes the renderer's eight
const NEAR := 46.0
const EMBER := Color("ff9a4c")
const FLAME := Color("ffac5c")
const LAMP := Color("ffc478")
const SPRING := Color("7fe6ee")
const CASTS := 24.0        # m within which the nearest fire throws shadows
const CASTS_DARK := .12    # and how dark it must be to be worth it
const OWN := 2             # render layer of what a fire's own light ignores
# prop scene: lights [local place, colour, strength, reach in metres,
# flicker, share kept by day], and panes: the glass of each window as
# [side it faces, place along the wall, height, depth of the glass, shape].
const KINDS := {
	"res://props/village/lit_campfire.tscn":{"lights":[[Vector3(0,1.0,0),EMBER,6.4,15.0,.16,.12]],"fire":true},
	"res://props/village/torch.tscn":{"lights":[[Vector3(0,2.2,0),FLAME,7.2,13.0,.13,0.0]],"fire":true},
	"res://props/village/wall_torch.tscn":{"lights":[[Vector3(0,.62,.48),FLAME,3.6,10.0,.13,0.0]],"fire":true},
	"res://props/goods/lantern.tscn":{"lights":[[Vector3(0,.62,0),LAMP,2.9,8.5,.03,0.0]]},
	"res://props/buildings/tavern.tscn":{"lights":[
		[Vector3(1.5,1.2,-.9),EMBER,3.0,9.0,.10,.35],
		[Vector3(0,1.75,3.9),LAMP,4.2,12.0,.02,0.0],
		[Vector3(0,1.75,-3.9),LAMP,2.6,9.0,.02,0.0]],
		# Only for whoever is in the room (0.58): the candles on the tables.
		"within":[[Vector3(-.2,2.2,1.5),LAMP,2.3,8.0,.03,0.0]],
		"panes":[["+z",-2.34,4.7,2.582,"tall"],["+z",.045,4.7,2.582,"tall"],["+z",2.43,4.7,2.582,"tall"],
			["-z",2.44,4.7,2.582,"tall"],["-z",.045,4.7,2.582,"tall"],["-z",-2.34,4.7,2.582,"tall"],
			["+x",0.0,4.75,3.534,"round"],["-x",0.0,4.75,3.558,"round"]]},
	"res://props/buildings/cottage_a.tscn":{
		"lights":[[Vector3(0,1.7,3.2),LAMP,3.6,10.0,.02,0.0]],
		"panes":[["+x",.05,3.48,1.953,"arch"],["-x",.05,3.48,1.953,"arch"],["+x",.05,5.94,1.465,"dormer"],
			["-x",.05,5.94,1.465,"dormer"],["+z",0.0,5.64,2.459,"round"],["-z",0.0,5.64,2.397,"round"]]},
	"res://props/buildings/cottage_b.tscn":{
		"lights":[[Vector3(0,1.7,-3.2),LAMP,3.8,11.0,.02,0.0]],
		"panes":[["+z",.08,5.63,3.373,"round"],["-z",.1,5.63,3.676,"round"],["+x",1.96,6.0,1.518,"dormer"],
			["+x",-1.84,6.0,1.518,"dormer"],["-x",1.95,6.0,1.336,"dormer"],["-x",-1.84,6.0,1.336,"dormer"],
			["+x",1.0,3.45,2.018,"slim"],["+x",-.15,3.45,2.018,"slim"],["+x",-1.3,3.45,2.018,"slim"]]},
	"res://props/buildings/thatched_cottage.tscn":{
		"lights":[[Vector3(1.6,1.6,4.3),LAMP,3.0,9.0,.02,0.0]],
		"panes":[["+z",-2.75,1.52,3.03,"wide"],["+z",1.15,1.52,3.03,"wide"],["+z",2.95,1.52,3.03,"wide"],
			["-z",-1.7,1.52,3.03,"wide"],["-z",1.9,1.52,3.03,"wide"],["+x",0.0,3.8,4.33,"small"],["-x",1.75,1.5,4.33,"wide"],
			["+z",1.55,4.41,2.385,"small"]]},
	# Sinners Refuge (world/pieces/refuge.gd PANES, overdue_shell.gd).
	"res://props/refuge/cabin_1.tscn":{"lights":[[Vector3(0, 1.5, 2.4),LAMP,2.8,9.0,.03,0.0]],
		"panes":[["+z",-1.35,1.0,1.835,"small"],["+z",1.35,1.0,1.835,"small"],["-x",0.0,1.0,2.135,"small"]]},
	"res://props/refuge/cabin_2.tscn":{"lights":[[Vector3(0, 1.3, 2.5),LAMP,2.8,9.0,.03,0.0]],
		"panes":[["+z",-1.7,.95,1.585,"small"],["+z",1.35,1.02,1.585,"small"],["+x",0.0,1.0,2.835,"small"],["-x",0.0,1.0,2.835,"small"]]},
	"res://props/refuge/cabin_3.tscn":{"lights":[[Vector3(0, 1.5, 2.2),LAMP,2.8,9.0,.03,0.0]],
		"panes":[["+z",.0,2.75,1.535,"small"],["+x",.0,1.1,1.535,"small"],["+x",.2,3.0,1.535,"small"],["-x",.0,3.0,1.535,"small"]]},
	"res://props/refuge/cabin_4.tscn":{"lights":[[Vector3(0, 1.4, 2.3),LAMP,2.8,9.0,.03,0.0]],
		"panes":[["+z",-1.3,.95,1.635,"small"],["+z",1.3,1.05,1.635,"small"],["+x",.0,1.0,2.035,"small"]]},
	"res://props/refuge/cabin_5.tscn":{"lights":[[Vector3(2.4, 1.4, 0),LAMP,2.8,9.0,.03,0.0]],
		"panes":[["+x",.0,1.95,1.80,"small"],["-x",.0,1.0,1.835,"small"]]},
	"res://props/refuge/cabin_6.tscn":{"lights":[[Vector3(0, 1.5, 2.4),LAMP,2.8,9.0,.03,0.0]],
		"panes":[["+x",0.0,1.0,2.335,"small"],["-x",.0,1.0,2.335,"small"]]},
	"res://props/refuge/cabin_7.tscn":{"lights":[[Vector3(0, 1.5, 2.6),LAMP,2.8,9.0,.03,0.0]],
		"panes":[["+z",-1.12,.95,2.035,"small"],["+x",-.8,1.0,1.735,"small"],["+x",.8,1.0,1.735,"small"],["-x",.0,1.0,1.735,"small"]]},
	"res://props/refuge/overdue.tscn":{
		"lights":[[Vector3(-4.6,1.0,-.35),EMBER,4.4,12.0,.12,.55],[Vector3(-.8,1.15,1.2),LAMP,4.6,12.0,.03,.12]],
		"within":[[Vector3(2.6,1.5,-.4),LAMP,2.6,9.0,.03,.25]],
		"panes":[["+z",-4.85,.98,2.638,"small"],["+z",2.75,.98,2.638,"small"],["+z",5.35,.98,2.638,"small"],["+x",0.0,1.02,6.338,"small"],["-x",0.0,1.02,6.338,"small"]]},
	# The gaol (world/pieces/gaol.gd): its lantern and its hearth; then, for whoever is in
	# it, the two lanterns in the passage and the gaoler's candle.
	"res://props/buildings/gaol.tscn":{
		"lights":[[Vector3(10.7,1.6,-.8),LAMP,3.4,10.0,.03,0.0],[Vector3(7.9,.9,-3.7),EMBER,4.6,11.0,.12,.60]],
		"within":[[Vector3(-6.4,2.2,.3),LAMP,5.2,11.0,.03,.75],[Vector3(-.1,2.2,.3),LAMP,5.2,11.0,.03,.75],[Vector3(6.0,1.9,-1.2),LAMP,3.2,9.0,.03,.60]],
		"panes":[["+x",-2.9,1.45,10.01,"small"],["+x",3.2,1.45,10.01,"small"],["+z",5.2,1.45,5.21,"small"],["+z",7.8,1.45,5.21,"small"],["-x",0.35,1.55,10.01,"small"],
			["-z",-7.89,1.55,5.21,"small"],["-z",-4.66,1.55,5.21,"small"],["-z",-1.44,1.55,5.21,"small"],["-z",1.79,1.55,5.21,"small"],
			["+z",-8.43,1.55,5.21,"small"],["+z",-5.88,1.55,5.21,"small"],["+z",-3.32,1.55,5.21,"small"],["+z",-0.78,1.55,5.21,"small"]]},
	# Never lit, and smoke from its pipe round noon only.
	"res://props/buildings/turf_house.tscn":{"noon":true},
	"res://props/buildings/mayors_house.tscn":{
		"lights":[[Vector3(0,2.3,8.4),LAMP,3.8,11.0,.02,0.0],[Vector3(0,2.5,-1),LAMP,3.4,10.0,.02,0.0],
			[Vector3(0,5.7,-2),LAMP,3.4,10.0,.02,0.0],[Vector3(0,-.9,-3),LAMP,3.4,9.0,.03,0.0]],
		"panes":[
			["+z",-4.0,1.8,7.135,"leaded"],["+z",-4.0,4.8,7.135,"leaded"],["+z",4.0,1.8,7.135,"leaded"],["+z",4.0,4.8,7.135,"leaded"],["+x",-5.25,1.8,6.135,"leaded"],
			["+x",-5.25,4.8,6.135,"leaded"],["+x",-1.75,1.8,6.135,"leaded"],["+x",-1.75,4.8,6.135,"leaded"],["+x",1.75,1.8,6.135,"leaded"],["+x",1.75,4.8,6.135,"leaded"],
			["+x",5.25,1.8,6.135,"leaded"],["+x",5.25,4.8,6.135,"leaded"],["-z",-4.0,1.8,7.135,"leaded"],["-z",-4.0,4.8,7.135,"leaded"],["-z",4.0,1.8,7.135,"leaded"],
			["-z",4.0,4.8,7.135,"leaded"],["-x",-5.25,1.8,6.135,"leaded"],["-x",-5.25,4.8,6.135,"leaded"],["-x",-1.75,1.8,6.135,"leaded"],["-x",-1.75,4.8,6.135,"leaded"],
			["-x",1.75,1.8,6.135,"leaded"],["-x",1.75,4.8,6.135,"leaded"],["-x",5.25,1.8,6.135,"leaded"],["-x",5.25,4.8,6.135,"leaded"],["+z",0.0,5.0,7.135,"leaded"]]},
	# The stove, the lamp over the board and the one in the porch.
	"res://props/buildings/schoolhouse.tscn":{
		"lights":[[Vector3(-4.1,.6,2.8),EMBER,2.6,7.5,.10,.35],[Vector3(.3,2.1,-1.6),LAMP,3.2,10.0,.02,0.0],[Vector3(0,2.0,5.2),LAMP,3.0,9.0,.02,0.0]],
		"panes":[["+z",-2.72,1.56,4.09,"school"],["+z",2.72,1.56,4.09,"school"],["+z",-3.64,1.56,4.09,"school"],["+z",3.64,1.56,4.09,"school"],
			["+x",-1.22,1.56,5.49,"school"],["+x",1.22,1.56,5.49,"school"],["+x",-2.14,1.56,5.49,"school"],["+x",2.14,1.56,5.49,"school"],
			["-x",-1.22,1.56,5.49,"school"],["-x",1.22,1.56,5.49,"school"],["-x",-2.14,1.56,5.49,"school"],["-x",2.14,1.56,5.49,"school"]]},
	# One lamp, by the chair. The stove there is never lit, so it has no light and no smoke.
	"res://props/buildings/bunkhouse.tscn":{"lights":[[Vector3(2.4,.75,-.85),LAMP,2.4,7.5,.03,0.0]],
		"panes":[["+z",-1.35,1.38,2.89,"school"],["+x",-.46,1.38,3.29,"school"],["+x",.46,1.38,3.29,"school"]]},
	"res://props/buildings/lighthouse.tscn":{"lights":[[Vector3(1.86,2.05,7.0),LAMP,3.4,10.0,.02,0.0],
		[Vector3(-4.33,2.2,-2.50),LAMP,3.8,11.0,.03,0.0],
		[Vector3(-4.13,6.8,-2.02),LAMP,3.2,9.5,.03,0.0],
		[Vector3(-4.17,11.4,-1.04),LAMP,3.2,9.5,.03,0.0],
		[Vector3(-3.96,16.0,-0.84),LAMP,3.2,9.5,.03,0.0],
		[Vector3(-3.90,20.6,0.14),LAMP,3.2,9.5,.03,0.0]]},
	"res://props/buildings/cottage_c.tscn":{"lights":[[Vector3(0,1.9,2.9),LAMP,3.6,10.0,.02,0.0]]},
	"res://props/buildings/stilt_hut.tscn":{"lights":[[Vector3(0,1.8,1.6),LAMP,2.6,9.0,.02,0.0]]},
	# What shines in the hive (0.49) does so at every hour.
	"res://props/hive/glowworms.tscn":{"lights":[[Vector3(0,2.0,.5),Color("c4e88c"),1.5,8.0,.04,1.0]]},
	"res://props/hive/glowcaps.tscn":{"lights":[[Vector3(0,1.1,.3),Color("74e0d2"),1.6,7.5,.02,1.0]]},
	"res://props/hive/resin.tscn":{"lights":[[Vector3(0,1.4,.4),Color("ff6a48"),2.0,8.5,.06,1.0]]},
	"res://props/hive/amber.tscn":{"lights":[[Vector3(0,1.5,.7),Color("ffb858"),2.2,9.5,.02,1.0]]},
	"res://props/hive/throne.tscn":{"lights":[[Vector3(0,4.4,3.0),Color("ffbe60"),4.6,20.0,.03,1.0]]},
	"res://props/buildings/smithy.tscn":{"lights":[[Vector3(0,1.4,.6),EMBER,3.0,9.0,.12,.2]]},
}
# Half width, height below the middle, height above it, rounding.
const SHAPES := {"leaded":[.62,.74,.74,false],"arch":[.36,.37,.38,true],"dormer":[.38,.36,.33,true],"wide":[.38,.40,.40,false],"small":[.24,.28,.28,false],"slim":[.19,.38,.42,true],"tall":[.21,.34,.33,false],"round":[.31,.31,.31,true],"school":[.40,.62,.62,false]}
# In the hand: a little less than a standing torch, and a little by day.
const HELD := [Vector3.ZERO,FLAME,6.2,12.5,.11,.10]
# Burned down it is redder (torch.gd), and what is left of its strength.
const DYING := Color("ff5526")
const WEAK := .5
# The Sun's own fire, on a torch or at the kneeling company (sunfire.gd).
const HERS := Color("ffdc9a")
const HEARTH := [Vector3.ZERO,HERS,7.4,15.0,.12,.45]
const CAMP := [Vector3.ZERO,EMBER,6.4,15.0,.16,.12]      # the Open Camp's, when somebody has lit it (upper_view.gd)
# The Moon's light on somebody (moonglow.gd), which reaches as far as it is said
# to, and the eggs in the pool it comes from. The eye makes less of blue than of a
# torch's orange, so it lights less for all its strength. It neither flickers nor
# throws shadows.
const MOON := Color("869fff")
const LOST_REACH := 8.5
const MOONLIT := [Vector3.ZERO,MOON,9.5,9.0,.03,0.0]
const EGGS := [Vector3.ZERO,MOON,8.0,6.5,.03,0.0]
# What a game master's two hands throw on the ground about them, gold and blue together
# (handlight.gd): enough to be seen by, and much less than a torch.
const HANDS := [Vector3.ZERO,Color("ffe3bd"),2.6,6.5,.03,0.0]
# The eye: strength and reach under the open sky, and under rock.
const EYE := Color("a9b8dc")
const EYE_OPEN := [.70,8.0]
const EYE_UNDER := [1.0,3.8]
const FONT := [Vector3(0,1.5,0),SPRING,2.6,10.0,.05,0.0]

var coast
var places := []      # every light on the placed tiles: {at, look, slot}
var slots := []       # the POOL: {lamp, place, level}
var fires := []       # every flame on the placed tiles: {node, lit}
var caster            # the slot whose light throws shadows
var casts := true     # whether any may (display.gd)
var _told := -1.0
var pane_look: StandardMaterial3D
var panes := []
var _glass := {}
var dark := 0.0
var shelter := 0.0         # rock overhead, 0 to 1 (coast.gd)
var closed := 0.0          # needles overhead: a torch shows there by day (deep.gd)
var gloom := 0.0           # no moon either (clock.gd)
var housed := 0.0          # how far indoors, 0 to 1 (coast.gd)
var house: Node3D          # and in which house (world/stream.gd)
var carried := []          # places in travellers' hands: {at, look, fire, lit, by}
var eye: OmniLight3D
var _clock := 1.0
var _time := 0.0

func build(owner_):
	coast = owner_
	pane_look = StandardMaterial3D.new()
	pane_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pane_look.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in POOL:
		var lamp := OmniLight3D.new()
		lamp.visible = false
		lamp.shadow_enabled = false
		lamp.light_specular = .15
		lamp.omni_attenuation = 1.0
		lamp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		# The one kind of lamp shadow this renderer has.
		lamp.omni_shadow_mode = OmniLight3D.SHADOW_CUBE
		lamp.shadow_bias = .06
		lamp.shadow_normal_bias = 1.4
		lamp.shadow_blur = 1.6
		lamp.shadow_caster_mask = 0xFFFFF & ~OWN
		add_child(lamp)
		slots.append({"lamp":lamp,"place":null,"level":0.0})
	eye = OmniLight3D.new()
	eye.light_color = EYE
	eye.light_specular = 0.0
	eye.omni_attenuation = 1.0
	eye.shadow_enabled = false
	eye.visible = false
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(eye)
	if coast.stream:
		coast.stream.coverage_changed.connect(gather)
	gather()

# How much smoke there is from a pipe that only smokes round noon: a cooking fire,
# lit before it and out again by three.
static func noon(hour: float) -> float:
	return smoothstep(10.75,11.5,hour)*smoothstep(14.5,13.25,hour)
var noons := []              # those in sight
var _smoked := -1.0

# Look over the placed tiles again: only when one is placed or freed.
func gather():
	places.clear()
	fires.clear()
	noons.clear()
	_told = -1.0
	panes = panes.filter(func(p): return is_instance_valid(p) and not p.is_queued_for_deletion())
	if not coast.stream:
		return
	for tile in coast.stream.shown.values():
		if tile.is_queued_for_deletion():
			continue
		for prop in props(tile):
			var kind: Dictionary = KINDS[prop.scene_file_path]
			var lit := 0.0
			var fire := bool(kind.get("fire",false))
			if fire:
				var flame = prop.get_node_or_null("_Flame")
				# Some hands are quicker than others at dusk.
				lit = .12+.45*fposmod(sin(prop.global_position.x*12.99+prop.global_position.z*78.23)*437.58,1.0) if flame and flame.by_night else 0.0
				if flame:
					fires.append({"node":flame,"lit":lit})
				var frame = prop.get_node_or_null("Frame")
				if frame:
					frame.layers = OWN
			if kind.get("noon",false):
				noons.append(prop.get_node("_Smoke"))
				_smoked = -1.0
			for look in kind.get("lights",[]):
				places.append({"at":prop.global_transform*look[0],"look":look,"fire":fire,"lit":lit,"under":Ground.deep(tile.key),"prop":prop})
			for look in kind.get("within",[]):
				places.append({"at":prop.global_transform*look[0],"look":look,"fire":false,"lit":0.0,"prop":prop,"within":true})
			if kind.has("panes") and not prop.has_meta("glazed"):
				prop.set_meta("glazed",true)
				glaze(prop,kind.panes)
	for f in coast.motion.map.fonts:
		var font: Vector2 = f.at
		if font.distance_to(coast.motion.point)>400:
			continue
		places.append({"at":coast.land.at(font.x,font.y)+FONT[0],"look":FONT,"fire":false,"lit":0.0})
	# A lamp whose place went with its tile goes out there and then.
	for slot in slots:
		if slot.place!=null and not slot.place.has("by"):
			var same := places.filter(func(p): return p.at.is_equal_approx(slot.place.at))
			slot.place = same[0] if same else null
			if not same:
				slot.level = 0.0
				slot.leaving = false
				slot.lamp.visible = false
	_clock = 1.0

# The traveller stepped through a doorway (world/doorway.gd) and all that is
# drawn went along: the lamps that are lit go too, and stay lit.
func carry(by: Vector3):
	for slot in slots:
		slot.lamp.global_position += by
		if slot.place!=null and not slot.place.has("by"):
			slot.place = slot.place.duplicate()
			slot.place.at += by

# Props stand on the tile itself or in the plain folders under it.
func props(node: Node) -> Array:
	var out := []
	for child in node.get_children():
		if KINDS.has(child.scene_file_path):
			out.append(child)
		elif child.scene_file_path=="" and not child is GeometryInstance3D:
			out.append_array(props(child))
	return out

func glaze(prop: Node3D,list: Array):
	var glass := MeshInstance3D.new()
	glass.name = "_Panes"
	if not _glass.has(list):
		_glass[list] = panes_mesh(list)
	glass.mesh = _glass[list]
	glass.material_override = pane_look
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.visible = dark>.02
	prop.add_child(glass)
	# The tavern's walls open when you step inside; its windows go with them.
	var shell = prop.get("shell")
	if shell is Node3D:
		glass.reparent(shell)
	panes.append(glass)

# All the lit glass of one building as a single flat mesh, a hair in front of
# the model's own grey glass and behind its frames and bars.
static func panes_mesh(list: Array) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pane in list:
		var shape: Array = SHAPES[pane[4]]
		var outline := PackedVector2Array()
		if pane[4]=="round":
			for i in 12:
				outline.append(Vector2.from_angle(i*TAU/12)*shape[0])
		else:
			outline = [Vector2(-shape[0],-shape[1]),Vector2(shape[0],-shape[1])]
			var spring: float = shape[2]-shape[0]*.9 if shape[3] else shape[2]
			outline.append(Vector2(shape[0],spring))
			if shape[3]:
				for i in range(1,6):
					outline.append(Vector2(cos(i*PI/6)*shape[0],spring+sin(i*PI/6)*shape[0]*.9))
			outline.append(Vector2(-shape[0],spring))
		var side: float = -1.0 if pane[0][0]=="-" else 1.0
		for i in range(1,outline.size()-1):
			for corner in [outline[0],outline[i],outline[i+1]]:
				var along: float = pane[1]+corner.x
				var depth: float = (pane[3]+.012)*side
				var at := Vector3(depth,pane[2]+corner.y,along) if pane[0].ends_with("x") else Vector3(along,pane[2]+corner.y,depth)
				mesh.add_vertex(at)
	return mesh.commit()

# How hard it rains here (skies.gd): a torch in the hand gives little in it and
# spits, a standing fire suffers less (0.59).
var rain := 0.0

func advance(hour: float,point: Vector3,dt: float):
	_time += dt
	_clock += dt
	var before := dark
	dark = maxf(Clock.dark(hour),closed)
	if dark!=before:
		# Unlit panes are the black voids of the model itself.
		pane_look.albedo_color = Color("1a120c").lerp(Color("ffcf86"),dark)
		if (dark>.02)!=(before>.02):
			for holder in panes:
				if is_instance_valid(holder):
					holder.visible = dark>.02
	# Under rock a flame shows as it does at night, whatever the hour.
	# So does one on a hearth, for whoever is in the room with it.
	var gloomy := maxf(maxf(dark,shelter),housed*.7)
	Moonglow.dark = maxf(dark,shelter)
	if absf(gloomy-_told)>.004:
		_told = gloomy
		for fire in fires:
			if is_instance_valid(fire.node):
				fire.node.burn(burning(fire.lit))
		if Flame.look:
			Flame.look.set_shader_parameter("dark",_told)
	if noons:
		var smoking := noon(hour)
		if absf(smoking-_smoked)>.01:
			_smoked = smoking
			for pipe in noons:
				if is_instance_valid(pipe):
					pipe.burn(smoking)
	follow()
	if _clock>=.5:
		_clock = 0.0
		choose(point)
	look_about(point,dt)
	for slot in slots:
		var place = slot.place
		var goal := 0.0
		if place!=null and not slot.get("leaving",false):
			goal = burning(place.lit) if place.lit>0 else maxf(dark,place.look[5])
			# Under the ground a lantern is lit at noon as well.
			if place.has("by") or place.get("under",false):
				goal = maxf(goal,shelter)
			if housed>0 and is_same(place.get("prop"),house):
				goal = maxf(goal,housed)
			elif place.get("within",false):
				goal = 0.0
			goal *= place.get("level",1.0)
		slot.level = move_toward(slot.level,goal,dt*1.6)
		var lamp: OmniLight3D = slot.lamp
		if slot.level<=.004:
			lamp.visible = false
			if slot.get("leaving",false):
				slot.place = null
				slot.leaving = false
			continue
		lamp.visible = true
		if place.has("level"):
			lamp.global_position = place.at
		var sway: float = place.look[4]
		var wobble := sin(_time*9.1+place.at.x)*.6+sin(_time*15.7+place.at.z)*.4
		if place.fire:
			# A slow swell under the flutter, and a light that shifts, so the
			# shadows it throws lean and dance.
			wobble = wobble*.6+sin(_time*3.3+place.at.z*1.7)*.4+sin(_time*23.0+place.at.x*2.1)*.25
			lamp.global_position = place.at+Vector3(sin(_time*4.7+place.at.x),sin(_time*6.1)*.6,cos(_time*3.9+place.at.z))*.055
		var drowned := 1.0
		if place.fire and rain>0 and not place.get("under",false):
			drowned = Weather.dimmed(rain*(1.0 if place.has("by") else .35))
			sway *= 1.0+rain*1.5
		lamp.light_energy = place.look[2]*slot.level*drowned*(1.0+sway*wobble)
		lamp.omni_range = place.look[3]*lerpf(.55,1.0,drowned)
		if place.has("gives"):
			# A torch in the hand burns down, and gutters at the end.
			lamp.light_color = place.tint
			lamp.light_energy *= lerpf(WEAK,1.0,place.gives)*place.flick
			lamp.omni_range *= place.gives
	throw_shadows(point,dt)
	if Tone.sums():
		var all := slots.map(func(s): return s.lamp)
		for slot in slots:
			if slot.place!=null and slot.lamp.visible:
				Tone.fire(slot.lamp,slot.place.get("tint",slot.place.look[1]),coast.light.env,all)

# Where a torch is and what it still gives (carried.gd), for its light.
func burning_down(place: Dictionary,torch: Node3D):
	place.at = torch.light_point()
	place.gives = torch.gives
	place.flick = torch.flick
	place.tint = FLAME.lerp(DYING,clampf((1.0-place.gives)/(1.0-Torch.LAST),0,1)).lerp(HERS,torch.gold)
	place.flick *= 1.0+.35*torch.gold

# Torches in hand: found on the travellers themselves, so an actor who goes
# away takes the light along.
func follow():
	var bearers := [coast.hero]
	if coast.net and coast.net.get("others"):
		bearers.append_array(coast.net.others.values())
	if coast.passing:
		bearers.append_array(coast.passing.figures())
	var held := []
	for actor in bearers:
		if not is_instance_valid(actor) or not actor.torch or not actor.visible:
			continue
		var known := carried.filter(func(p): return p.by==actor.get_instance_id())
		var place: Dictionary = known[0] if known else {"look":HELD,"fire":true,"lit":0.0,"by":actor.get_instance_id(),"own":actor==coast.hero}
		if not known:
			_clock = 1.0
		burning_down(place,actor.torch)
		held.append(place)
	for actor in bearers:
		if is_instance_valid(actor) and actor.moon and actor.moon.level>0 and actor.visible:
			held.append(cold(-actor.get_instance_id(),MOONLIT,actor.moon.reach,actor.moon.light_point(),actor.moon.level,actor==coast.hero))
	for actor in bearers:
		if is_instance_valid(actor) and actor.shining and actor.visible:
			# By another number than the Moon's, which may stand on them as well.
			held.append(cold(-actor.shining.get_instance_id(),HANDS,HANDS[3],actor.shining.light_point(),actor.shining.level,actor==coast.hero))
	if coast.pool_view and coast.pool_view.glow>0:
		held.append(cold(-coast.pool_view.get_instance_id(),EGGS,EGGS[3],coast.pool_view.light_point(),coast.pool_view.glow,false))
	if coast.hearth_view and coast.hearth_view.glow>.02:
		var fire := cold(-coast.hearth_view.get_instance_id(),HEARTH,HEARTH[3],coast.hearth_view.light_point(),coast.hearth_view.glow,false)
		fire.fire = true
		held.append(fire)
	if coast.upper_view and coast.upper_view.glow>.02:
		var fire := cold(-coast.upper_view.get_instance_id(),CAMP,CAMP[3],coast.upper_view.light_point(),coast.upper_view.glow,false)
		fire.fire = true
		held.append(fire)
	# The lost lights that healers bring home throw a little on the ground (strays.gd), or
	# nobody could follow one on a night without a moon.
	if coast.drift:
		for n in coast.drift.others:
			var it: Dictionary = coast.drift.others[n]
			if n>=coast.drift.Wisp.LOST and it.lift.visible and it.y!=INF:
				held.append(cold(-it.lift.get_instance_id(),MOONLIT,LOST_REACH,Vector3(it.body.point.x,it.y+1.6,-it.body.point.y),.8,false))
	# The torch at the bow, in place of the one in their hand (canoe/trip.gd).
	if coast.canoe and coast.canoe.light:
		var by: int = coast.canoe.light.get_instance_id()
		var known := carried.filter(func(p): return p.by==by)
		if not known:
			_clock = 1.0
		var place: Dictionary = known[0] if known else {"look":HELD,"fire":true,"lit":0.0,"by":by,"own":true}
		burning_down(place,coast.canoe.light)
		held.append(place)
	# The lantern on Barrow's coach (carriage.gd).
	for cart in coast.neighbors.carts.values():
		if not cart.visible:
			continue
		var by: int = cart.get_instance_id()
		var known := carried.filter(func(p): return p.by==by)
		if not known:
			_clock = 1.0
		var place: Dictionary = known[0] if known else {"look":[Vector3.ZERO,LAMP,2.9,8.5,.03,0.0],"fire":false,"lit":0.0,"by":by,"own":false,"level":1.0}
		place.at = cart.light_point()
		held.append(place)
	# Something rare lying on the ground gives its own light (0.49.1).
	for b in coast.bundles:
		if not b.marker.has_meta("glow"):
			continue
		var known := carried.filter(func(p): return p.by==b.marker.get_instance_id())
		if not known:
			_clock = 1.0
		held.append(known[0] if known else {"look":[Vector3.ZERO,b.marker.get_meta("glow"),2.3,7.0,.02,1.0],"fire":false,"lit":0.0,
			"by":b.marker.get_instance_id(),"own":false,"at":b.marker.global_position+Vector3(0,1.1,0)})
	for slot in slots:
		if slot.place!=null and slot.place.has("by") and not held.any(func(p): return is_same(p,slot.place)):
			slot.leaving = true
	carried = held

# A light of the Moon's: where it is and how much of it there is, 0 to 1.
func cold(by: int,look: Array,reach: float,at: Vector3,level: float,own: bool) -> Dictionary:
	var known := carried.filter(func(p): return p.by==by)
	var place: Dictionary = known[0] if known else {"look":look.duplicate(),"fire":false,"lit":0.0,"by":by,"own":own}
	if not known:
		_clock = 1.0
	place.look[3] = reach
	place.at = at
	place.level = level
	return place

# How much of their own light the traveller sees by, 0 to 1.
func mine() -> float:
	var most := 0.0
	for s in slots:
		if s.place!=null and s.place.get("own",false) and not s.get("leaving",false):
			most = maxf(most,s.place.get("level",1.0)*s.place.get("gives",1.0))
	return most

func look_about(point: Vector3,dt: float):
	var open: float = EYE_OPEN[0]*gloom*(1.0-shelter)
	var goal := lerpf(open,EYE_UNDER[0],shelter)*(1.0-mine())
	eye.light_energy = move_toward(eye.light_energy,goal,dt*.5)
	eye.omni_range = lerpf(EYE_OPEN[1],EYE_UNDER[1],shelter)
	eye.visible = eye.light_energy>.004
	eye.global_position = point+Vector3(0,2.3,0)

# One fire at a time throws shadows. A nearer fire takes over only once it is
# clearly nearer, and the old shadows fade before the new ones come up.
func throw_shadows(point: Vector3,dt: float):
	var best = null
	for slot in slots:
		if slot.place!=null and slot.place.fire and slot.level>.05 and not slot.get("leaving",false):
			var away: float = -1.0 if slot.place.get("own",false) else slot.place.at.distance_to(point)-(3.0 if slot==caster else 0.0)
			if away<CASTS and (best==null or away<best[0]):
				best = [away,slot]
	var wanted = best[1] if casts and best and maxf(dark,shelter)>CASTS_DARK else null
	if caster!=null:
		var lamp: OmniLight3D = caster.lamp
		lamp.shadow_opacity = move_toward(lamp.shadow_opacity,.85 if caster==wanted else 0.0,dt*2.5)
		if lamp.shadow_opacity<=.01 or not lamp.visible:
			lamp.shadow_enabled = false
			caster = null
	if caster==null and wanted!=null:
		caster = wanted
		caster.lamp.shadow_opacity = .02
		caster.lamp.shadow_enabled = true

# How well something lit at dusk burns, by how dark it is.
func burning(lit: float) -> float:
	return smoothstep(lit,lit+.14,dark) if lit>0 else 1.0

func choose(point: Vector3):
	# Nor do the lamps of the street shine in through the walls.
	var shut: bool = housed>.98 and is_instance_valid(house)
	var ranked := places.filter(func(p): return p.at.distance_to(point)<NEAR and not (shut and p.has("prop") and not is_same(p.prop,house) and not house.holds(p.at)) and (not p.get("within",false) or housed>0 and is_same(p.prop,house)) and (p.get("under",false) or housed>0 and is_same(p.get("prop"),house) or (burning(p.lit) if p.lit>0 else maxf(dark,p.look[5]))>.01))
	ranked.append_array(carried.filter(func(p): return not p.own and p.at.distance_to(point)<NEAR))
	ranked.sort_custom(func(a,b): return a.at.distance_squared_to(point)<b.at.distance_squared_to(point))
	ranked = carried.filter(func(p): return p.own)+ranked
	ranked = ranked.slice(0,POOL)
	for slot in slots:
		slot.leaving = slot.place!=null and not ranked.any(func(p): return is_same(p,slot.place))
	for place in ranked:
		if slots.any(func(s): return s.place!=null and is_same(s.place,place)):
			continue
		for slot in slots:
			if slot.place==null:
				slot.place = place
				slot.leaving = false
				var lamp: OmniLight3D = slot.lamp
				lamp.global_position = place.at
				lamp.light_color = place.look[1]
				lamp.omni_range = place.look[3]
				break
