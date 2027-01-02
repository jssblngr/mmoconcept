extends Node3D

# What a wisp looks like (wisp.gd): to whoever is one, the mist, the warm things
# in it and the thread back to the body; to everybody else a small light like
# those in the marsh, without a name. Client and solo play only. Everything is
# made the first time it is needed, and until then nothing here runs.

const Tone = preload("res://tone.gd")
const Wisp = preload("res://wisp.gd")
const Beckon = preload("res://beckon.gd")
const Walks = preload("res://walks.gd")
const Encounter = preload("res://encounter.gd")
const Ground = preload("res://world/ground.gd")
const Residents = preload("res://residents.gd")
const Clock = preload("res://clock.gd")
const Earth = preload("res://earth.gd")
const Touch = preload("res://touch.gd")
const Mud = preload("res://mud.gd")
const WARMS := 24
const FINE := 8               # points of the map of known ground to a square
const LONG := 24.0            # metres of the thread that are drawn
const GLOW := 17.0            # metres off that the glow of a settlement hangs
const SEGMENTS := 72
const MOTES := 34
const MIST := 100             # drawn after everything else,
const OVER := 110             # and these after the mist
const SOIL := [Color("2a1b11"),Color("4b3422")]
const GREAT := 1.8            # how much larger one of the lost lights is (strays.gd)
const UPWARD := 2.2           # and for the earth to fall away from somebody who comes up
const HOMEWARD := 1.1         # seconds for the mist to go again
# By night and by day.
const THIN := [Color("1b2740"),Color("7d8da3")]
const THICK := [Color("33435f"),Color("a9b6c6")]

var coast
var own                       # solo play's light. Online it is prediction.gd's.
var light:
	get:
		if not coast.net:
			return own
		var guess = coast.net.get("prediction")
		return guess.light if guess else null
var mist: MeshInstance3D
var thread: MeshInstance3D
var glim                      # one's own light, as others see it
var told := []                # the residents the server last told of
var others := {}              # number -> a light and where it was lately
var amount := 0.0
var down := 0.0               # seconds they have been seen to lie there
var home := 0.0               # seconds since coming back, while it still shows
var _was = null
var _lay := Vector2.ZERO      # where they lie, or last lay
var risen := 0.0              # seconds until they are all the way up out of the ground
var earthy := false           # whether there is any earth on them,
var muddy := 0.0              # and how much of it still shows
var soiled := false           # whether what clears is earth and not mist
var _mid := Vector2i(1<<30,0)
var _bits := PackedByteArray()
var _map: ImageTexture
var _calls := {}              # settlement -> [direction, how bright], easing
var _lit := []                # the lamps near enough to show
var _clock := 1.0
var _time := 0.0

func out() -> bool:
	return light!=null

# ------------------------------------------------------------ what one can do

func prompt() -> String:
	# On a touch screen what isn't for E has a button of its own (touch.gd).
	if question:
		return question+"      "+(Touch.plain(Earth.WORDS.yes) if coast.touch else Earth.WORDS.yes+"      ·      "+Earth.WORDS.no)
	if down<Wisp.DATA.catches_breath:
		return ""
	return (other()+"      ·      " if other() and not coast.touch else "")+Earth.WORDS.offer

# What Space would do.
func other() -> String:
	if question or down<Wisp.DATA.catches_breath or out() and not light.at_home():
		return ""
	return Wisp.WORDS.lie if out() else Wisp.WORDS.rise

# E, for whoever has fallen. What he'll want is told first, and only a second E
# is the choice (earth.gd).
var question := ""
var asked := 0.0              # seconds since it was put to them
func ground():
	if question:
		if asked<.5:
			return
		question = ""
		if coast.net:
			coast.net.send("return")
		else:
			coast.go_to_ground()
	elif down>=Wisp.DATA.catches_breath:
		if coast.net:
			coast.net.send("ground")
		else:
			put(Earth.ask(coast.book,coast.weather.day))

func put(line: String):
	if coast.fight.player.health<=0:
		question = line
		asked = 0.0

func not_yet() -> bool:
	var was := question!=""
	question = ""
	return was

# Space, for whoever has fallen.
func ask():
	if coast.fight.player.health>0 or down<Wisp.DATA.catches_breath:
		return
	if coast.net:
		coast.net.send("wisp","","off" if out() else "on")
	elif not out():
		own = Wisp.new(coast.motion.point,coast.motion.storey,coast.book.walks)
		own.look_for_help(coast.motion.map)
		coast.motion.storey = 0
		coast.fight.log_event(Wisp.WORDS.risen)
	elif own.at_home():
		end()
		coast.fight.log_event(Wisp.WORDS.lain)

# Solo: one step of it. The view goes with the light; the body stays.
func drift(heading: Vector2,active: bool,dt: float):
	own.drift(coast.motion.map,heading,active,dt)
	coast.motion.point = own.point
	coast.motion.velocity = own.velocity

# Solo: whatever the reason, back where they lie.
func end():
	if own:
		coast.motion.point = own.home
		coast.motion.storey = own.level
		coast.motion.velocity = Vector2.ZERO
		own = null
		coast.stop()

# Where their save says they are: with the body, always.
func at_the_body(save: Callable):
	if not own:
		return save.call()
	var m = coast.motion
	var was := [m.point,m.storey,m.velocity]
	m.point = own.home
	m.storey = own.level
	var ok = save.call()
	m.point = was[0]
	m.storey = was[1]
	m.velocity = was[2]
	return ok

# ------------------------------------------------------------ lights

# One light: the very one the marsh has (beast.gd), on a creature that is
# nothing but where it is.
func make_light() -> Dictionary:
	var lift := Node3D.new()
	add_child(lift)
	var beast = preload("res://beast.gd").new()
	lift.add_child(beast)
	var body = Encounter.Creature.new(Encounter.FORMS.marsh_wisp,Vector2.ZERO)
	body.health = 1
	return {"lift":lift,"beast":beast,"body":body,"y":INF,"told":[],"cursor":0.0}

func show_light(l: Dictionary,p: Vector2,dt: float):
	var ground: float = coast.motion.map.height(p,0)
	var y := ground
	if coast.sea:
		y += coast.sea.footing(p,ground)
	# Over a cliff it rises and sinks like a breath, not like a stair.
	l.y = y if l.y==INF or absf(l.y-y)>30 else lerpf(l.y,y,1.0-exp(-dt*5.0))
	if l.body.point!=p and p.distance_to(l.body.point)>.002:
		l.body.facing = l.body.point.direction_to(p)
	l.body.point = p
	l.body.clock += dt
	l.beast.show_state(l.body,coast.land,dt)
	l.lift.position.y = l.y-coast.land.at(p.x,p.y).y

func focus() -> Vector3:
	var at: Vector3 = glim.beast.get_global_transform_interpolated().origin if glim.beast.is_inside_tree() else glim.beast.position
	return at

# Online: the lights the server tells of.
func receive(lights: Array,tick: int):
	var told := {}
	for l in lights:
		# Each of those at the font is the same light, whatever it is about (beckon.gd).
		var n: int = Beckon.which(l[0]) if l[0]>=Wisp.OURS and l[0]<Wisp.LOST else l[0]
		told[n] = true
		var here = others.get(n)
		if not here:
			here = make_light()
			if l[0]>=Wisp.LOST:
				here.beast.scale = Vector3.ONE*GREAT
			here.cursor = tick-5
			others[n] = here
		here["number"] = l[0]
		if here.told and here.told.back()[1].distance_to(l[1])>12:
			here.told.clear()
		here.told.append([tick,l[1]])
		if here.told.size()>10:
			here.told.pop_front()
	for n in others.keys():
		if not told.has(n):
			others[n].lift.queue_free()
			others.erase(n)

func follow(dt: float):
	for here in others.values():
		var last: int = here.told.back()[0]
		here.cursor = clampf(here.cursor+dt*60,last-9,last)
		while here.told.size()>1 and here.told[1][0]<=here.cursor:
			here.told.pop_front()
		var p: Vector2 = here.told[0][1]
		if here.told.size()>1:
			p = p.lerp(here.told[1][1],clampf((here.cursor-here.told[0][0])/(here.told[1][0]-here.told[0][0]),0,1))
		show_light(here,p,dt)
		here.lift.visible = not (coast.stream and coast.stream.hides(p))
		if out():
			above(here)

func clear():
	for here in others.values():
		here.lift.queue_free()
	others.clear()
	own = null
	home = 0.0
	settle()

# ------------------------------------------------------------ every step

# After the figures are posed (coast.gd present).
func advance(dt: float):
	if coast.fight.player.health<=0:
		down += dt
		asked += dt
		if asked>15:
			question = ""
		_lay = light.home if out() else coast.motion.point
	else:
		question = ""
		if down>0:
			# On their feet again, whoever or whatever put them there.
			coast.hero.pose(Vector2.ZERO,0,coast.fight.player)
		if down>0 and coast.motion.point.distance_to(_lay)>5:
			come_up()
		down = 0.0
	if not coast.net:
		earthy = coast.book.earth.mud>0
	muddy = Mud.fade(muddy,earthy,dt)
	Mud.advance(coast.hero,muddy)
	risen = maxf(0,risen-dt)
	if others:
		follow(dt)
	if out():
		if _was==null:
			rise()
		var p: Vector2 = coast.seen_at()
		show_light(glim,p,dt)
		if coast.sights:
			coast.sights.visible = false
	elif _was!=null:
		come_home()
	_was = light
	if amount<=0 and home<=0:
		return
	_time += dt
	if out():
		amount = move_toward(amount,1.0,dt/.9)
		home = 0.0
	elif home>0:
		home += dt
		if home>=(UPWARD if soiled else HOMEWARD):
			home = 0.0
			amount = 0.0
			settle()
			return
	draw(dt)

func rise():
	if not mist:
		build()
	if not glim:
		glim = make_light()
	glim.y = INF
	glim.lift.visible = true
	mist.visible = true
	thread.visible = true
	home = 0.0
	_calls.clear()
	amount = maxf(amount,.01)
	_mid = Vector2i(1<<30,0)
	above(glim)
	hide_all(true)

# Somewhere else entirely, by the Earth's leave: dark at first, and then the
# soil falls away.
func come_up():
	if not mist:
		build()
	if glim:
		glim.lift.visible = false
	thread.visible = false
	mist.visible = true
	amount = 1.0
	home = .001
	soiled = true
	risen = UPWARD*.75
	if _was!=null:
		hide_all(false)
		_was = null

# How far below where they stand they are still seen, in metres.
func sunk() -> float:
	return smoothstep(0.0,UPWARD*.75,risen)*1.0

# Back in the body: at once, and with a wave of warmth going out from it.
func come_home():
	soiled = false
	if glim:
		glim.lift.visible = false
	thread.visible = false
	home = .001
	hide_all(false)

func settle():
	if mist:
		mist.visible = false
		thread.visible = false
	if glim:
		glim.lift.visible = false
	if _was!=null:
		hide_all(false)
		_was = null
	amount = 0.0

# What has no warmth is not there: beasts, grass, weather, what lies about.
func hide_all(gone: bool):
	for thing in [coast.meadow,coast.ambient,coast.skies]:
		if thing:
			thing.visible = not gone and not coast.closed
	for thing in [coast.needs_view,coast.sights]:
		if thing:
			thing.visible = not gone
	if gone:
		for place in coast.creatures.keys():
			coast.put_away(place)
	for actor in coast.net.others.values() if coast.net else []:
		tag(actor)
	coast.hero.visible = true

func tag(actor):
	actor.tag.render_priority = OVER+2 if out() else 0
	actor.tag.outline_render_priority = OVER+1 if out() else -1
	actor.bar.render_priority = OVER+2 if out() else 0

func above(l: Dictionary):
	if l.beast.glow and l.beast.glow.material_override.render_priority!=OVER:
		l.beast.glow.material_override = l.beast.glow.material_override.duplicate()
		l.beast.glow.material_override.render_priority = OVER

# ------------------------------------------------------------ the mist

func build():
	mist = MeshInstance3D.new()
	mist.name = "Mist"
	mist.mesh = QuadMesh.new()
	mist.mesh.size = Vector2(2,2)
	mist.material_override = ShaderMaterial.new()
	mist.material_override.shader = preload("res://art/wisp_mist.gdshader")
	mist.material_override.render_priority = MIST
	thread = MeshInstance3D.new()
	thread.name = "Thread"
	thread.mesh = strands()
	thread.material_override = ShaderMaterial.new()
	thread.material_override.shader = preload("res://art/wisp_thread.gdshader")
	thread.material_override.render_priority = OVER
	for part in [mist,thread]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		part.custom_aabb = AABB(Vector3.ONE*-20000,Vector3.ONE*40000)
		part.visible = false
		add_child(part)

static func strands() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for strand in 3:
		for i in SEGMENTS:
			for q in [Vector2(0,-1),Vector2(1,-1),Vector2(1,1),Vector2(0,-1),Vector2(1,1),Vector2(0,1)]:
				st.set_uv(Vector2((i+q.x)/SEGMENTS,q.y))
				st.set_uv2(Vector2(strand,0))
				st.add_vertex(Vector3.ZERO)
	for i in MOTES:
		for q in [Vector2(0,-1),Vector2(1,-1),Vector2(1,1),Vector2(0,-1),Vector2(1,1),Vector2(0,1)]:
			st.set_uv(q)
			st.set_uv2(Vector2(8+i,0))
			st.add_vertex(Vector3.ZERO)
	return st.commit()

func draw(dt: float):
	var look: ShaderMaterial = mist.material_override
	var at: Vector3 = focus() if out() else coast.hero.position
	look.set_shader_parameter("at",at)
	look.set_shader_parameter("amount",amount)
	var night: float = Clock.dark(coast.clock.hour)
	if coast.below:
		night = 1.0
	look.set_shader_parameter("thin",Tone.ink(THIN[1].lerp(THIN[0],night)))
	look.set_shader_parameter("thick",Tone.ink(THICK[1].lerp(THICK[0],night)))
	if not out():
		var t := home/(UPWARD if soiled else HOMEWARD)
		if soiled:
			look.set_shader_parameter("thin",Tone.ink(SOIL[0]))
			look.set_shader_parameter("thick",Tone.ink(SOIL[1]))
			look.set_shader_parameter("dense",1.0)
			look.set_shader_parameter("opened",.01+maxf(0,t-.18)*maxf(0,t-.18)*60.0)
			look.set_shader_parameter("gold",0.0)
			look.set_shader_parameter("warms",0)
			look.set_shader_parameter("calls",0)
			return
		look.set_shader_parameter("opened",.01+t*t*70.0)
		look.set_shader_parameter("gold",pow(1.0-t,1.5))
		return
	look.set_shader_parameter("dense",0.0)
	look.set_shader_parameter("opened",0.0)
	look.set_shader_parameter("gold",0.0)
	chart(look)
	_clock += dt
	if _clock>=.25:
		_clock = 0.0
		_lit = lit_places(at)
	var warm := PackedVector4Array()
	for p in people(at):
		warm.append(Vector4(p.x,p.y,p.z,1.0))
	for l in _lit:
		warm.append(l)
	warm = warm.slice(0,WARMS)
	look.set_shader_parameter("warms",warm.size())
	warm.resize(WARMS)
	look.set_shader_parameter("warm",warm)
	call_out(at,dt,look)
	wind(at)

# A warm glow in the mist for each settlement they have been to, the nearest one
# the brightest, on the way they know (wisp_way.gd).
func call_out(at: Vector3,dt: float,look: ShaderMaterial):
	var told := {}
	for g in light.glows:
		told[g[0]] = g
		if not _calls.has(g[0]):
			_calls[g[0]] = [g[1],0.0]
	var out_ := PackedVector4Array()
	for id in _calls.keys():
		var c: Array = _calls[id]
		if told.has(id):
			c[0] = Vector2.from_angle(lerp_angle(c[0].angle(),told[id][1].angle(),1.0-exp(-dt*2.2)))
		c[1] = move_toward(c[1],told[id][2] if told.has(id) else 0.0,dt*.5)
		if c[1]<=0 and not told.has(id):
			_calls.erase(id)
			continue
		out_.append(Vector4(at.x+c[0].x*GLOW,-at.z+c[0].y*GLOW,c[1]*(.86+.14*sin(_time*1.3+id*2.1)),0))
	look.set_shader_parameter("calls",mini(out_.size(),8))
	out_.resize(8)
	look.set_shader_parameter("calling",out_)

# The ground its owner knows, round about, as the mist reads it.
func chart(look: ShaderMaterial):
	var mid := Walks.square(light.point)
	var bits: PackedByteArray = light.squares()
	if mid==_mid and bits==_bits:
		return
	_mid = mid
	_bits = bits
	var wide: int = Wisp.WIDE*FINE
	var image := Image.create_empty(wide,wide,false,Image.FORMAT_L8)
	var known := func(x: int,y: int) -> bool:
		if x<0 or y<0 or x>=Wisp.WIDE or y>=Wisp.WIDE:
			return true
		var i: int = y*Wisp.WIDE+x
		return bits[i>>3]>>(i&7)&1==1
	var step := Walks.SIDE/FINE
	var close := range(Walks.UNFOUND.size()).filter(func(i): return light.walks.found>>i&1==0 and Vector2(Walks.UNFOUND[i].x,Walks.UNFOUND[i].y).distance_to(light.point)<Walks.UNFOUND[i].z+200)
	for sy in Wisp.WIDE:
		for sx in Wisp.WIDE:
			if not known.call(sx,sy):
				continue
			var shut := []
			for dy in [-1,0,1]:
				for dx in [-1,0,1]:
					if not known.call(sx+dx,sy+dy):
						shut.append(Vector2(dx,dy))
			for fy in FINE:
				for fx in FINE:
					var p := (Vector2(fx,fy)+Vector2(.5,.5))*step
					var near := 12.0
					var there := Vector2(mid+Vector2i(sx-Wisp.ROUND,sy-Wisp.ROUND))*Walks.SIDE+p
					for i in close:
						var o: Vector3 = Walks.UNFOUND[i]
						near = clampf(there.distance_to(Vector2(o.x,o.y))-minf(o.z,light.home.distance_to(Vector2(o.x,o.y))),0,near)
					for s: Vector2 in shut:
						var gap := Vector2(0.0 if s.x==0 else p.x if s.x<0 else Walks.SIDE-p.x,0.0 if s.y==0 else p.y if s.y<0 else Walks.SIDE-p.y)
						near = minf(near,gap.length())
					image.set_pixel(sx*FINE+fx,sy*FINE+fy,Color.WHITE*(near/12.0))
	if _map:
		_map.update(image)
	else:
		_map = ImageTexture.create_from_image(image)
	var corner := Vector2(mid-Vector2i.ONE*Wisp.ROUND)*Walks.SIDE
	look.set_shader_parameter("known",_map)
	look.set_shader_parameter("box",Vector4(corner.x,-corner.y,Wisp.WIDE*Walks.SIDE,0))

func lit_places(at: Vector3) -> Array:
	var out_ := []
	if not coast.lamps:
		return out_
	for place in coast.lamps.places:
		if place.at.distance_squared_to(at)>42.0*42.0 or place.get("within",false):
			continue
		var level: float = coast.lamps.burning(place.lit) if place.lit>0 else maxf(coast.lamps.dark,place.look[5])
		if level>.05:
			out_.append(Vector4(place.at.x,place.at.y,place.at.z,level*1.1))
	out_.sort_custom(func(a,b): return Vector3(a.x,a.y,a.z).distance_squared_to(at)<Vector3(b.x,b.y,b.z).distance_squared_to(at))
	return out_

# Everybody warm who can be seen.
func people(at: Vector3) -> Array:
	var out_ := []
	# Online only those of whom one was just told: where the others were last seen
	# they may no longer be. Whoever lies there is warm too, lower down.
	for id in told if coast.net else Residents.near(light.point if out() else coast.motion.point,Wisp.DATA.sees):
		var p: Vector2 = Residents.PEOPLE[id].place
		if shows(p):
			out_.append(coast.land.at(p.x,p.y)+Vector3.UP*(.35 if Residents.PEOPLE[id].fallen else .95))
	for actor in coast.net.others.values() if coast.net else []:
		if actor.visible and actor.state.health>0:
			out_.append(actor.global_position+Vector3.UP*.95)
	if coast.helper and coast.helper.visible and shows(coast.helper_at):
		out_.append(coast.helper.global_position+Vector3.UP*.95)
	out_.sort_custom(func(a,b): return a.distance_squared_to(at)<b.distance_squared_to(at))
	return out_

# The rule the server keeps online (wisp.gd veil), for solo play.
func shows(p: Vector2) -> bool:
	return not out() or p.distance_squared_to(light.point)<=Wisp.DATA.sees*Wisp.DATA.sees and light.may(p)

# ------------------------------------------------------------ the thread

func wind(at: Vector3):
	var from := Vector2(at.x,-at.z)
	var goal: Vector2 = Wisp.lead(coast.motion.map,from,light.home)
	var ends: bool = goal==light.home
	var far := from.distance_to(goal)
	var to := goal if far<=LONG else from+from.direction_to(goal)*LONG
	var high := PackedFloat32Array()
	for i in 13:
		var p := from.lerp(to,i/12.0)
		var ground: float = coast.motion.map.height(p,0)
		high.append(ground+(coast.sea.footing(p,ground) if coast.sea else 0.0))
	high[0] = at.y
	var look: ShaderMaterial = thread.material_override
	look.set_shader_parameter("from",at)
	look.set_shader_parameter("to",Vector3(to.x,high[12],-to.y))
	look.set_shader_parameter("high",high)
	look.set_shader_parameter("reaches",1.0-smoothstep(LONG*.8,LONG,far) if ends else 0.0)
	look.set_shader_parameter("shown",smoothstep(.1,.9,amount)*smoothstep(.6,3.0,far))
