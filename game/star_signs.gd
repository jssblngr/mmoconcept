extends Node3D

# The stars, and the figures of the year among them (0.59, data/zodiac.json).
# There are no figures now. The first twelve were taken out on 24 December 2026
# (docs/decisions.md), and what follows about them waits for the creator's own.
# The other stars are the sky's (sky.gdshader) and turn as they did.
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

const Clock = preload("res://clock.gd")
# How high the pole stands: as far north as a midsummer sun 55 degrees up at
# noon, which is how the world is painted (daylight.gd SUN), would have it.
const LATITUDE := 58.0
const FACES := -30.0         # degrees from north, west below 0: the usual view (coast.gd VIEWS)
const HIGH := 8.0            # degrees up, the middle of the month's figure at its hour
const WIDE := 4.4            # degrees from the middle of a figure to its edge

var coast
var look: ShaderMaterial
var settled := 0.0           # how long the eye has rested on the sky, 0 to 1
var shown := 0.0             # how plain they are to see just now, 0 to 1

func build(owner_):
	coast = owner_
	look = ShaderMaterial.new()
	look.shader = preload("res://art/star_signs.gdshader")
	look.render_priority = 1
	var figures := MeshInstance3D.new()
	figures.name = "Figures"
	figures.mesh = drawn()
	figures.material_override = look
	figures.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	figures.custom_aabb = AABB(Vector3(-2e4,-2e4,-2e4),Vector3(4e4,4e4,4e4))
	add_child(figures)
	hide()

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

static func square(st: SurfaceTool,at: Basis,n: int,places: Array,corners: Array,what: Vector2) -> int:
	for i in 4:
		st.set_uv(corners[i])
		st.set_uv2(what)
		st.add_vertex((at*Vector3(tan(deg_to_rad(places[i].x)),tan(deg_to_rad(places[i].y)),-1)).normalized())
	for k in [0,1,2,0,2,3]:
		st.add_index(n+k)
	return n+4

# How plain the stars are: dark, clear, and not outshone.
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
	visible = shown>.01 and lift>.05
	settled = move_toward(settled,1.0 if visible and lift>.7 else 0.0,dt/9.0)
	if Clock.dark(hour)<=0 or lift<=0:
		return
	var way := turned(moment(coast.weather.day,hour))
	# The loose stars of the sky itself hang on the same sphere.
	if coast.light and coast.light.sky:
		coast.light.sky.set_shader_parameter("heavens",way.inverse())
	if visible:
		transform = Transform3D(way,Vector3.ZERO)
		look.set_shader_parameter("shown",shown)
		look.set_shader_parameter("threads",shown*settled*settled)
