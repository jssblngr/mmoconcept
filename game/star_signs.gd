extends Node3D

# The stars, and the figures of the year among them (0.59, data/zodiac.json).
# The first twelve figures were Clan Lord's and were taken out on 24 December 2026
# (docs/decisions.md). These are the creator's own (docs/lore.md, with spoilers).
#
# The sky turns as a real one does (creator decision: as accurate as we can
# make it). All of its stars are fixed to one sphere, which goes round a pole in
# the north, LATITUDE degrees up, about 15 degrees an hour, from west to east
# below the pole. It gains one whole turn on the sun in a year: YEAR+1 turns in
# YEAR days. So at the same hour each night everything has gone on by a little
# over one degree, each month by one twelfth of the way round, and after a year,
# to the hour, every star is back where it was. Nothing here is a cycle of its
# own: it all follows from the day of the world (clock.gd), so everybody sees the
# same sky, and it can be worked out for any night to come.
#
# The figures stand round that sphere in a ring, one twelfth of a turn apart. At
# midnight on the first night of a month, when the moon is new and the night at
# its darkest, that month's figure stands upright where the usual view looks,
# north-west and low. An hour later it has moved on toward the north, and by the
# end of the night three more have come down after it: like any real sky, it
# tells the month only to somebody who knows the hour. A full moon, which is
# highest at midnight, gives that.
#
# Nobody in the game says so: no page, no word on the screen, no name. That the
# stars make figures, that they turn and change, that the same one stands there
# when winter comes: a creator decision, left for a scholar to find.
#
# Their stars are a little brighter than the others, with a thread between them
# that shows only once the eye has had time to settle. Cloud hides them and a
# bright moon washes them out, as it does all stars.
#
# The other stars stay put as well (creator decision: "consistent and fixed so a
# new one could be observed"). Each has its place and brightness worked out from
# its number in whole-number sums, so every computer has the same sky, and no
# star depends on another. STARS, KEEP and lot() are that sky: change one and it
# is a different one for good. A star too near a figure's own is left out.

const Clock = preload("res://clock.gd")
const Daylight = preload("res://daylight.gd")
# How high the pole stands: as far north as a midsummer sun 55 degrees up at
# noon, which is how the world is painted (daylight.gd SUN), would have it.
const LATITUDE := 58.0
const FACES := -30.0         # degrees from north, west below 0: the usual view (coast.gd VIEWS)
const HIGH := 8.0            # degrees up, the middle of the month's figure at its hour
const WIDE := 4.4            # degrees from the middle of a figure to its edge
const STARS := 7760          # numbers dealt out, over the whole sphere
const CELL := 1/210.0        # the size of an ordinary star, radians across
const KEEP := .42            # the most a star is cut off its middle: more and it can't be seen
const NEAR := .8             # degrees round a figure's star that others keep out of
const NEW := Vector3(1.12,.98,.78)   # a new star: a little brighter than any of them, and warmer
const NEW_SIZE := 1.12
const MOONLIT := .65         # what a full moon at its highest leaves of a dark sky

var coast
var look: ShaderMaterial
var plain_look: ShaderMaterial
var figures: MeshInstance3D
var others: MeshInstance3D
var newest: MeshInstance3D   # new_stars.gd
var _new := []               # as they were last drawn
var settled := 0.0           # how long the eye has rested on the sky, 0 to 1
var shown := 0.0             # how plain they are to see just now, 0 to 1

func build(owner_):
	coast = owner_
	look = ShaderMaterial.new()
	look.shader = preload("res://art/star_signs.gdshader")
	plain_look = ShaderMaterial.new()
	plain_look.shader = preload("res://art/stars.gdshader")
	figures = hung("Figures",drawn(),look)
	others = hung("Stars",strewn(),plain_look)
	var new_look := ShaderMaterial.new()
	new_look.shader = plain_look.shader
	new_look.set_shader_parameter("tint",NEW)
	newest = hung("New",null,new_look)
	hide()

func hung(name_: String,mesh: Mesh,with: ShaderMaterial) -> MeshInstance3D:
	var it := MeshInstance3D.new()
	it.name = name_
	it.mesh = mesh
	with.render_priority = 1
	it.material_override = with
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.custom_aabb = AABB(Vector3(-2e4,-2e4,-2e4),Vector3(4e4,4e4,4e4))
	add_child(it)
	return it

# ------------------------------------------------------------ how the sky turns

# Whole turns of the sphere since the first spring. In turns and not in degrees,
# so that nothing is lost over the years.
static func turns(day: float) -> float:
	return day+day/Clock.YEAR

# From the sphere (as it lay on the first midnight of all) to the world: x
# east, y up, z south. Looking north, it goes round against the clock.
static func turned(day: float) -> Basis:
	var pole := Vector3(0,sin(deg_to_rad(LATITUDE)),-cos(deg_to_rad(LATITUDE)))
	return Basis(pole,-fposmod(turns(day),1.0)*TAU)

# Where a figure is fixed on the sphere: ahead of it is -z, and y its own up.
static func fixed(sign_: int) -> Basis:
	return turned(sign_*Clock.MONTH).inverse()*Basis.from_euler(Vector3(deg_to_rad(HIGH),deg_to_rad(-FACES),0))

# Where the middle of a figure stands in the sky: degrees from north (east of it
# above 0) and degrees up.
static func stands(sign_: int,day: float) -> Vector2:
	var way := turned(day)*fixed(sign_)*Vector3.FORWARD
	return Vector2(rad_to_deg(atan2(way.x,-way.z)),rad_to_deg(asin(clampf(way.y,-1,1))))

# ------------------------------------------------------------ the figures

# All of them, laid on the sphere. A star is a square, a thread a strip between
# two of them, each corner a direction.
static func drawn() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for k in Clock.SIGNS.size():
		var sign_: Dictionary = Clock.SIGNS[k]
		var at := fixed(k)
		for line in sign_.lines:
			var a := Vector2(sign_.stars[line[0]][0],sign_.stars[line[0]][1])*WIDE
			var b := Vector2(sign_.stars[line[1]][0],sign_.stars[line[1]][1])*WIDE
			var side := (b-a).orthogonal().normalized()*.036
			var gap := (b-a).normalized()*.24
			n = square(st,at,n,[a+gap-side,a+gap+side,b-gap+side,b-gap-side],[Vector2(-1,0),Vector2(1,0),Vector2(1,0),Vector2(-1,0)],Vector2(0,1))
		for star in sign_.stars:
			var size: float = lerpf(.15,.27,star[2])
			var corners := [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,-1)]
			n = square(st,at,n,corners.map(func(c): return Vector2(star[0],star[1])*WIDE+c*size),corners,Vector2(star[2],0))
	return st.commit()

# So many degrees across and up from the middle of a figure.
static func toward(at: Basis,off: Vector2) -> Vector3:
	return (at*Vector3(tan(deg_to_rad(off.x)),tan(deg_to_rad(off.y)),-1)).normalized()

static func square(st: SurfaceTool,at: Basis,n: int,places: Array,corners: Array,what: Vector2) -> int:
	for i in 4:
		st.set_uv(corners[i])
		st.set_uv2(what)
		st.add_vertex(toward(at,places[i]))
	for k in [0,1,2,0,2,3]:
		st.add_index(n+k)
	return n+4

# ------------------------------------------------------------ the other stars

# A number from 0 to 4294967295 for each n, always the same one.
static func lot(n: int) -> int:
	n = ((n^(n>>16))*0x45d9f3b)&0xffffffff
	n = ((n^(n>>16))*0x45d9f3b)&0xffffffff
	return n^(n>>16)

# Every ordinary star there is: [where on the sphere, how bright 0 to 1, how far
# off its middle it is cut, which makes it smaller].
static func ordinary() -> Array:
	var kept := []
	for k in Clock.SIGNS.size():
		var at := fixed(k)
		kept.append([at*Vector3.FORWARD,Clock.SIGNS[k].stars.map(func(s): return toward(at,Vector2(s[0],s[1])*WIDE))])
	var out := []
	for i in STARS:
		var cut := absf(lot(i*4+3)/4294967296.0-.5)
		if cut>KEEP:
			continue
		var up := 1.0-lot(i*4+1)/2147483648.0
		var round_ := lot(i*4+2)/4294967296.0*TAU
		var way := Vector3(sqrt(1.0-up*up)*cos(round_),up,sqrt(1.0-up*up)*sin(round_))
		if crowds(way,kept):
			continue
		out.append([way,(.4+.6*lot(i*4+4)/4294967296.0)*(1.0-smoothstep(.1,.5,cut)),cut])
	return out

static func crowds(way: Vector3,kept: Array) -> bool:
	for one in kept:
		if way.dot(one[0])>cos(deg_to_rad(WIDE*1.5+NEAR)):
			for star in one[1]:
				if way.dot(star)>cos(deg_to_rad(NEAR)):
					return true
	return false

static func strewn() -> ArrayMesh:
	return laid(ordinary(),CELL)

static func laid(stars: Array,cell: float) -> ArrayMesh:
	var places := PackedVector3Array()
	var corners := PackedVector2Array()
	var own := PackedVector2Array()
	var order := PackedInt32Array()
	for star in stars:
		var way: Vector3 = star[0]
		var side := way.cross(Vector3.UP if absf(way.y)<.9 else Vector3.RIGHT).normalized()
		var up := side.cross(way)
		var wide := sqrt(.25-star[2]*star[2])
		var n := places.size()
		for c in [Vector2(-wide,-wide),Vector2(-wide,wide),Vector2(wide,wide),Vector2(wide,-wide)]:
			places.append((way+(side*c.x+up*c.y)*cell).normalized())
			corners.append(c)
			own.append(Vector2(star[1],star[2]))
		for k in [0,1,2,0,2,3]:
			order.append(n+k)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = places
	arrays[Mesh.ARRAY_TEX_UV] = corners
	arrays[Mesh.ARRAY_TEX_UV2] = own
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

# How dark the sky is for them, before haze and cloud: 1 in a moonless night.
static func clearness(hour: float,moon: float) -> float:
	return Daylight.night(hour)*(1.0-(1.0-MOONLIT)*Clock.moonlight(hour,moon))

# ------------------------------------------------------------ how they show

# How plain the figures are: dark, clear, and not outshone.
static func plain(hour: float,moon: float,cloud: float) -> float:
	return smoothstep(.55,.95,Clock.dark(hour))*(1.0-smoothstep(.22,.62,cloud))*(1.0-.55*Clock.moonlight(hour,moon))

# Whether there is something up there to stop and look at (vista.gd).
func worth_a_look() -> bool:
	return shown>.12

# The day of the world at the hour that is shown. In shared play the hour comes
# with every snapshot and the day only with the weather, so the hour decides,
# also in the moments round midnight when only one of them has turned over.
static func moment(day: float,hour: float) -> float:
	return day+fposmod(hour/24.0-fposmod(day,1.0)+.5,1.0)-.5

func advance(hour: float,moon: float,cloud: float,fall: float,lift: float,dt: float):
	shown = plain(hour,moon,cloud)*(1.0-smoothstep(.02,.15,fall))
	var clear := clearness(hour,moon)
	visible = clear>.01 and lift>.05
	figures.visible = shown>.01
	settled = move_toward(settled,1.0 if visible and shown>.01 and lift>.7 else 0.0,dt/9.0)
	if not visible:
		return
	var now := moment(coast.weather.day,hour)
	transform = Transform3D(turned(now),Vector3.ZERO)
	show_new(coast.weather.new_stars.shown(now))
	var disc := Daylight.moon_seen(Clock.moon_angle(hour,moon))
	look.set_shader_parameter("shown",shown)
	look.set_shader_parameter("threads",shown*settled*settled)
	look.set_shader_parameter("moon",disc)
	for of in [plain_look,newest.material_override]:
		of.set_shader_parameter("clear",clear)
		of.set_shader_parameter("cover",cloud)
		of.set_shader_parameter("moon",disc)

# Few, and seldom any different: laid again only while one is coming out.
func show_new(stars: Array):
	if stars==_new:
		return
	_new = stars
	newest.mesh = laid(stars,CELL*NEW_SIZE) if stars else null
