extends Node3D

# Out on a lake in a canoe, to find out whether that is any fun. Solo play only: coast.gd
# makes this when it is picked from the list of places, and nothing of it is read before that.
# Whoever jumps away, sets sail or starts over leaves it behind, and then it is gone.
#
# How it goes over the water is glide.gd, and how it feels are the numbers at its top.
# Here is only what is seen and heard, who sits in it, and how one gets in and out.

const Glide = preload("res://canoe/glide.gd")
const Mist = preload("res://canoe/mist.gd")
const Paddler = preload("res://canoe/paddler.gd")
const Motion = preload("res://motion.gd")
const Ground = preload("res://world/ground.gd")
const Tone = preload("res://tone.gd")
const Forge = preload("res://world/pieces/forge.gd")
const Soundscape = preload("res://audio/soundscape.gd")

# On the southern shore of Talon Bend, across from its islets: half on the bank, the bow
# to the water, and a place to stand beside it.
const LIES := Vector2(5662.8,5937.0)
const POINTS := 2.59         # radians, as Glide.heading
const BESIDE := Vector2(5665.2,5937.4)
# What the list of places may ask for (coast.gd go_see): where it lies, points, and one stands.
const PLACES := {"canoe":[LIES,POINTS,BESIDE],"river":[Vector2(5007.8,5463.2),.2,Vector2(5005.7,5464.8)],"narrows":[Vector2(5668.0,6524.6),-1.9,Vector2(5671.0,6526.4)],
	# Up the lakes (0.100).
	"crosswind":[Vector2(4744.1,8314.9),.39,Vector2(4742.2,8312.4)],"refuge":[Vector2(6040.0,9488.0),-1.57,Vector2(6038.4,9490.4)]}
const BEAM := .74
const DEEP := .075           # metres of it under the water
const FLOOR := .035          # from the keel to what they sit on
const SEAT := .62            # metres behind the middle
const REACH := 3.6           # how near one has to stand to get in
const STEP := 3.4            # and how far one can step out
const STANDS := .72          # and how close to the middle of it anybody walks
const SLIDES := 1.5          # metres a second it is pushed off with
const TORCH := Vector3(0,.34,-1.80)
const TAKEN := "The river takes the canoe."
const MIST := "The mist closes in ahead. You bring the canoe round."
const LET := "White water ahead. You hold the canoe back."
const JAMMED := "Logs, bank to bank. The canoe would have to go over on somebody’s back."
const HIGH := "Too high here."
const WOOD := "You'd never get it through those trees."
const FAR := "Too far from the shore to step out."
const RISES := .8            # metres a bank may stand over the lake's own shore
const THICK := 3             # trunks this near a place, and nobody gets a canoe in there
const AROUND := 4.0

var coast
var glide := Glide.new()
var afloat := false          # whether somebody sits in it
var beached := true          # half on the bank, as it was found
var boat: Node3D
var paddler
var light: Node3D            # a torch at the bow, while theirs is lit (carried.gd)
var _set_out := Vector2.ZERO # where they got in
var _home := Vector2.INF     # the shore nearest to them, for a save
var _home_from := Vector2.INF
var _pushing := 0.0          # seconds of pushing off left
var _from := Vector3.ZERO    # what is left of a step in or out
var _roll := 0.0
var _time := 0.0
var _shade := true
var _islet := false          # they stand on one, and it waits for them
var _told := 0.0
var _taken := false
var _ducks := 0.0
var _wet := 0.0              # seconds the blade drips on
var _runs := 0.0
var _dipped := false         # whether the blade is in the water
var _trail := 0
var mist: Node3D             # over Longreach (mist.gd)
var drips: CPUParticles3D
var voices := {}
var lap: AudioStreamPlayer3D
var roar: AudioStreamPlayer3D    # the river, where it runs

func begin(owner_):
	coast = owner_
	name = "Canoe"
	boat = Node3D.new()
	boat.name = "Boat"
	add_child(boat)
	var hull: Node3D = load("res://props/coastal/canoe.tscn").instantiate()
	hull.beam = BEAM
	hull.length = Glide.LENGTH
	hull.aged = .45
	hull.number = 4
	boat.add_child(hull)
	var over := MeshInstance3D.new()
	over.name = "Opening"
	over.mesh = opening(hull)
	var nothing := ShaderMaterial.new()
	nothing.shader = load("res://canoe/opening.gdshader")
	nothing.render_priority = -105       # after what lies under the water, before the water
	over.material_override = nothing
	over.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	boat.add_child(over)
	drip_from()
	if Soundscape.audible():
		for id in ["stroke_1","stroke_2","stroke_3","stroke_4","out_1","out_2","bump"]:
			voices[id] = load("res://audio/canoe/%s.ogg" % id)
		lap = AudioStreamPlayer3D.new()
		lap.stream = load("res://audio/canoe/glide.ogg")
		lap.stream.loop = true
		lap.unit_size = 14
		lap.volume_db = -80
		boat.add_child(lap)
		roar = AudioStreamPlayer3D.new()
		roar.stream = load("res://audio/canoe/river.ogg")
		roar.stream.loop = true
		roar.unit_size = 16
		roar.volume_db = -80
		boat.add_child(roar)

# To the shore with it, and whoever asked beside it.
func put_out(place:="canoe") -> Vector2:
	leave(false)
	glide = Glide.new()
	glide.at = PLACES[place][0]
	glide.heading = PLACES[place][1]
	beached = true
	_islet = false
	float_there(0.0)
	boat.reset_physics_interpolation()
	return PLACES[place][2]

# From rim to rim, a little under the edge.
func opening(hull: Node3D) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 20
	for i in n:
		var t0 := lerpf(-.95,.95,float(i)/n)
		var t1 := lerpf(-.95,.95,float(i+1)/n)
		var a: Vector3 = hull.skin(t0,-1)
		var b: Vector3 = hull.skin(t0,1)
		var c: Vector3 = hull.skin(t1,1)
		var d: Vector3 = hull.skin(t1,-1)
		for p: Vector3 in [a,b,c,a,c,d]:
			st.add_vertex(p-Vector3(0,.02,0))
	return st.commit()

func drip_from():
	drips = CPUParticles3D.new()
	drips.name = "Drips"
	drips.emitting = false
	drips.amount = 14
	drips.lifetime = .5
	drips.local_coords = false
	drips.direction = Vector3.DOWN
	drips.spread = 12.0
	drips.initial_velocity_min = .05
	drips.initial_velocity_max = .3
	drips.gravity = Vector3(0,-5,0)
	drips.scale_amount_min = .5
	drips.scale_amount_max = 1.0
	drips.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var bead := QuadMesh.new()
	bead.size = Vector2(.022,.034)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.albedo_color = Color(.86,.93,.95,.75)
	bead.material = look
	drips.mesh = bead
	add_child(drips)

# ---------------------------------------------------------------- in and out

# How far from any part of it.
func away(p: Vector2) -> float:
	var arm := glide.ahead()*2.0
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p,glide.at-arm,glide.at+arm))

# It is solid. Whoever walks into it goes round, and whoever is already too close, having
# just stepped out, is only let go further off.
func block(before: Vector2):
	var motion = coast.motion
	if afloat or motion.storey!=0 or motion.point==before or away(motion.point)>=STANDS:
		return
	if away(before)<STANDS-.02 and away(motion.point)>away(before):
		return
	var arm := glide.ahead()*2.0
	var on := Geometry2D.get_closest_point_to_segment(motion.point,glide.at-arm,glide.at+arm)
	var off: Vector2 = motion.point-on
	var round_it: Vector2 = motion.constrain(before,on+off.normalized()*STANDS) if off!=Vector2.ZERO else before
	motion.move_to(round_it if away(round_it)>=STANDS-.02 else before)

func frozen() -> bool:
	return coast.motion.frozen(glide.at+glide.ahead()*1.5) or coast.motion.frozen(glide.at)

# What E would do here, or nothing.
func prompt() -> String:
	var hero = coast.fight.player
	if hero.health<=0:
		return ""
	if afloat:
		return "E    Step ashore" if ashore_from_here().is_finite() else ""
	if coast.motion.storey!=0 or away(coast.motion.point)>REACH or coast.threatened():
		return ""
	return "The lake is frozen. The canoe has to wait." if frozen() else "E    Get into the canoe"

# Whether E was for the canoe.
func press() -> bool:
	if afloat:
		_spot_at = -9.0          # as it is now, not as it was a moment ago
		var shore := ashore_from_here()
		if shore.is_finite():
			leave(true,shore)
		elif coast.fight.player.health>0:
			coast.fight.log_event(_refused)
		return true
	if not prompt():
		return false
	if not frozen():
		get_in()
	return true

# The nearest dry place a step from the canoe where one can bring it in. An islet will
# do. Asked again only once it has moved or a little time has gone.
var _refused := ""           # why there is none
var _spot := Vector2.INF
var _spot_from := Vector3.INF
var _spot_at := -9.0
func ashore_from_here() -> Vector2:
	var here := Vector3(glide.at.x,glide.at.y,glide.heading)
	var since := _time-_spot_at
	if since<0 or since>.6 or _spot_from.distance_to(here)>2.0 or since>.15 and _spot_from.distance_to(here)>.15:
		_spot_from = here
		_spot_at = _time
		_spot = look_for_a_landing()
	return _spot

func look_for_a_landing() -> Vector2:
	var motion = coast.motion
	_refused = FAR
	if Ground.from_shore(glide.at.x,glide.at.y)>14.0:
		return Vector2.INF
	var trunks := trunks_about(motion,glide.at,2.0+STEP+AROUND)
	for ring in range(2,int(STEP/.4)+1):
		var best := Vector2.INF
		for rib: float in [1.95,0.0,-1.95]:
			for i in 14:
				var p: Vector2 = glide.at+glide.ahead()*rib+Vector2.from_angle(i*TAU/14)*ring*.4
				if not motion.map.covers(p):
					continue
				var kind: int = motion.map.kind_at(p)
				if kind==Ground.WATER or kind==Ground.DECK:
					continue
				if kind==Ground.CLIFF:
					_refused = HIGH
				elif away(p)>=STANDS and (not best.is_finite() or p.distance_squared_to(glide.at)<best.distance_squared_to(glide.at)):
					var why := refuses(motion,p,p-glide.at,trunks)
					if why:
						_refused = why
					elif motion.clear_spot(p,0):
						best = p
		if best.is_finite():
			_refused = ""
			return best
	return Vector2.INF

static func trunks_about(motion: Motion,p: Vector2,reach: float) -> Array:
	var found := {}
	var lo := motion.cell_at(p-Vector2.ONE*reach)
	var hi := motion.cell_at(p+Vector2.ONE*reach)
	for x in range(lo.x,hi.x+1):
		for y in range(lo.y,hi.y+1):
			for o: Vector3 in motion.props.get(Vector2i(x,y),[]):
				if p.distance_to(Vector2(o.x,o.y))<reach:
					found[o] = true
	return found.keys()

# Why nobody lands at p, coming from the water that way, or nothing. It goes by the
# land as it is: a bank that stands high, or trunks too close to get through.
static func refuses(motion: Motion,p: Vector2,inland: Vector2,trunks:=[]) -> String:
	var close := 0
	for o: Vector3 in trunks:
		if p.distance_to(Vector2(o.x,o.y))<AROUND+o.z*.5:
			close += 1
			if close>=THICK:
				return WOOD
	var way := inland.normalized()
	for far: float in [0.0,1.5,3.0]:
		var q := p+way*far
		if motion.map.kind_at(q)==Ground.CLIFF or motion.map.kind_at(q)!=Ground.WATER and motion.map.height(q)>RISES:
			return HIGH
	return ""

func get_in():
	coast.talk.hide()
	if coast.daze:
		coast.daze.clear()
	if coast.panel.by_chest:
		coast.panel.unlock(false)
	coast.tending = false
	coast.free_hands()
	coast.steer(false)
	_set_out = coast.motion.point
	_home = _set_out
	_home_from = glide.at
	var hero = coast.hero
	afloat = true
	_islet = false
	if beached:
		_pushing = 3.0
		glide.velocity = glide.ahead()*SLIDES
		sound("bump",-7.0)
	beached = false
	coast.motion.velocity = Vector2.ZERO
	coast.motion.point = glide.at
	_shade = hero.shade.visible
	hero.shade.visible = false
	if paddler:
		paddler.leave(hero)
	paddler = Paddler.new()
	paddler.glide = glide
	paddler.half = BEAM*.5
	paddler.water = DEEP-FLOOR
	paddler.begin(hero)
	dress()
	float_there(0.0)
	_from = hero.position-seat()
	hold()
	hero.reset_physics_interpolation()

# Out of it. Theirs is a place on land from here on, whatever happens.
func leave(seen: bool,shore:=Vector2.INF):
	if not afloat:
		drop_all()
		return
	var hero = coast.hero
	var motion = coast.motion
	afloat = false
	glide.velocity = Vector2.ZERO
	glide.spin = 0.0
	glide.paddling = false
	glide.holding = false
	glide.stroke = 0.0
	glide.carried = Vector2.ZERO
	if not shore.is_finite():
		shore = nearest_shore()
	motion.land(shore)
	motion.storey = 0
	_islet = not motion.mainland(shore)
	# Whoever quits on an islet has no canoe tomorrow: they wake on the far shore, as
	# whoever is left there by the ice does (motion.gd marooned).
	motion.crossed = _islet
	var was: Vector3 = hero.position
	hero.rotation = Vector3(0,hero.rotation.y,0)
	hero.scale = Vector3.ONE
	hero.shade.visible = _shade
	coast.steer(false)
	if light:
		light.queue_free()
		light = null
	hero.wield(null)
	coast.refresh()
	coast.persist()
	if seen and paddler:
		paddler.rise()
		_from = was-coast.land.at(shore.x,shore.y)
		hero.reset_physics_interpolation()
	else:
		drop_all()

func drop_all():
	_from = Vector3.ZERO
	if paddler:
		paddler.leave(coast.hero)
		paddler = null

# Gone for good, and nothing left of it.
func put_away():
	leave(false)
	coast.canoe = null
	queue_free()

# Somebody has fallen out there. They lie on the shore, not under the water.
func spill():
	leave(false)

func nearest_shore() -> Vector2:
	var shore: Vector2 = coast.motion.ashore(glide.at)
	return shore if shore.distance_to(glide.at)<900.0 else _set_out

# Whoever leaves the game out there wakes on the shore: a save never says otherwise.
# Worked out again only every so often, since it takes a few thousandths of a second.
func at_the_shore(save: Callable):
	if not afloat:
		return save.call()
	if _home_from.distance_to(glide.at)>25.0:
		_home = nearest_shore()
		_home_from = glide.at
	var m = coast.motion
	var was := [m.point,m.velocity,m.crossed]
	m.point = _home
	m.velocity = Vector2.ZERO
	m.crossed = false
	var ok = save.call()
	m.point = was[0]
	m.velocity = was[1]
	m.crossed = was[2]
	return ok

# The lake's own way of giving people back (motion.gd thaw) leaves them alone while they
# sit in it, and on an islet where it lies.
func minds() -> bool:
	if afloat:
		return true
	if _islet and (coast.motion.mainland(coast.motion.point) or coast.motion.point.distance_to(glide.at)>260.0):
		_islet = false
	return _islet

# What they hold is laid down in the boat, and a torch is set up at the bow.
func dress():
	if not afloat:
		return
	var hero = coast.hero
	hero.show_torch("")
	hero.show_bow(false)
	coast.fight.player.tool = ""
	hero.show_tool("")
	hero.show_stone(false)
	if not hero.tool:
		hero.wield(Node3D.new())     # so that the right hand closes
	var lit: bool = coast.book.holding(coast.book.TORCH)!=""
	if lit and not light:
		light = preload("res://carried.gd").new()
		light.position = TORCH
		light.rotation.x = PI*.5+.16
		boat.add_child(light)
		light.start(coast.torch_told())
		light.reset_physics_interpolation()
	elif not lit and light:
		light.go_out(self)
		light.queue_free()
		light = null
	burn()

# It burns down there as in the hand (torch.gd).
func burn():
	if light:
		light.burn(coast.torch_told())

# ---------------------------------------------------------------- a step

func step(heading: Vector2,active: bool,dt: float):
	var motion = coast.motion
	if _pushing>0:
		# Off the bank, to where all of it is on the water.
		_pushing -= dt
		glide.at += glide.ahead()*SLIDES*dt
		glide.velocity = glide.ahead()*SLIDES
		if Glide.lies_free(motion,glide.at,glide.heading):
			_pushing = 0.0
	elif frozen():
		# It froze under them. The ice bears, so they get out onto it.
		coast.fight.log_event("The lake freezes over. You climb out onto the ice.")
		var out := glide.at+glide.right()*.9
		leave(true,out)
		motion.crossed = true
		_islet = false
		return
	else:
		var before := glide.velocity
		glide.step(motion,heading,active,dt)
		bow_down(dt)
		if before.length()>.5 and glide.velocity.length()<before.length()-.25:
			sound("bump",-12.0)
	motion.point = glide.at
	motion.velocity = glide.velocity+glide.carried
	coast.fight.player.facing = glide.ahead()
	_told -= dt
	if glide.turned_back>.35 and _told<=0:
		_told = 40.0
		coast.fight.log_event(MIST if Glide.to_the_mist(glide.at)<200.0 else JAMMED if Glide.JAM.grow(100.0).has_point(glide.at) else LET)
	elif glide.carried.length()>1.5 and not _taken:
		_taken = true
		coast.fight.log_event(TAKEN)

# There is little room under a bridge: the paddle down, the head down, and the torch.
func bow_down(dt: float):
	var way: Vector2 = (glide.velocity+glide.carried)*.45
	var under: bool = Glide.boards(coast.motion,glide.at+way) or Glide.boards(coast.motion,glide.at) or Glide.boards(coast.motion,glide.at-glide.ahead()*1.6)
	_ducks = move_toward(_ducks,1.0 if under else 0.0,dt*(3.2 if under else 1.8))
	paddler.duck = smoothstep(0.0,1.0,_ducks)
	if light:
		light.rotation.x = lerpf(PI*.5+.16,.12,paddler.duck)

# Every step, afloat or not (coast.gd present).
func advance(dt: float):
	_time += dt
	if paddler and paddler.done():
		drop_all()
	_from = _from*exp(-dt*9.0) if _from.length()>.01 else Vector3.ZERO
	float_there(dt)
	veil()
	if dt>0:
		stir(dt)

# Mist where Longreach goes on and the land doesn't.
func veil():
	var wanted: bool = Mist.wanted(glide.at)
	if wanted and not mist:
		mist = Mist.new()
		add_child(mist)
	elif not wanted and mist:
		mist.queue_free()
		mist = null
	if mist:
		mist.about(glide.at,light!=null)

func float_there(dt: float):
	var ground: float = coast.motion.map.height(glide.at)
	var at := Vector3(glide.at.x,0,-glide.at.y)
	var ahead := glide.ahead()
	if beached or _pushing>0:
		# One end on the bank and the other on the water.
		var rise := []
		for k: float in [1.7,-1.7]:
			var p := glide.at+ahead*k
			rise.append(maxf(coast.motion.map.height(p),coast.sea.LOW-DEEP) if coast.motion.map.covers(p) else ground)
		at.y = (rise[0]+rise[1])*.5+.02
		boat.transform = Transform3D(Basis.from_euler(Vector3(atan2(rise[0]-rise[1],3.4),glide.heading-PI*.5,.07 if beached else 0.0)),at)
		return
	at.y = coast.sea.LOW+.015-DEEP+.008*sin(_time*1.3)
	# It leans into a turn, and a little to where the paddle pulls.
	var pulls := glide.side*.022*sin(clampf((glide.stroke-Glide.IN)/(Glide.OUT-Glide.IN),0,1)*PI)
	var goal := glide.spin*clampf(glide.velocity.length(),0,4)*.045-pulls+.012*sin(_time*1.9)
	_roll = lerpf(_roll,clampf(goal,-.14,.14),1.0-exp(-dt*4.0))
	boat.transform = Transform3D(Basis.from_euler(Vector3(.010*sin(_time*1.1),glide.heading-PI*.5,_roll)),at)

# How high the lake stands.
func at_rest() -> float:
	return coast.sea.LOW+.015

func seat() -> Vector3:
	return boat.transform*Vector3(0,FLOOR,SEAT)

# Where the hero is drawn (coast.gd sync_view).
func hold():
	var hero = coast.hero
	if afloat:
		hero.position = seat()+_from
		hero.basis = boat.basis
		if paddler:
			paddler.tuck(hero,SEAT,Glide.LENGTH)
	elif _from!=Vector3.ZERO:
		hero.position += _from

# Whether they are on the way in or out, and are not to appear at once.
func carries() -> bool:
	return afloat or _from!=Vector3.ZERO

# The wake, the rings where the blade goes in, what drips from it, and the sounds.
func stir(dt: float):
	var ripples = coast.sea.ripples
	var speed := glide.velocity.length()
	var ahead := glide.ahead()
	if ripples and speed>.25 and _pushing<=0 and not beached:
		var push := clampf(speed*.0021,0,.0085)      # more, and it foams like a motorboat
		var side := glide.right()*(.24 if _trail%2 else -.24)
		_trail += 1
		ripples.drop(glide.at+ahead*1.75+side,.30,push)
		ripples.drop(glide.at-ahead*1.9-side*.6,.34,-push*.7)
	var phase := glide.stroke
	if afloat and paddler:
		var tip: Vector3 = paddler.blade
		var p := Vector2(tip.x,-tip.z)
		drips.position = tip
		var under: bool = tip.y<at_rest()-.03 and not paddler.across()
		if under and not _dipped:
			sound("stroke_%d" % (1+randi()%4),-9.0,tip)
			if ripples:
				ripples.drop(p,.24,.026)
		elif under and ripples:
			ripples.drop(p,.20,.006)
		if _dipped and not under:
			sound("out_%d" % (1+randi()%2),-15.0,tip)
			_wet = 1.7
			if ripples:
				ripples.drop(p,.22,-.022)
		elif ripples and _wet>0 and randf()<dt*7.0*_wet:
			ripples.drop(p,.10,.016)
		_dipped = under
	_wet = maxf(0,_wet-dt)
	drips.emitting = afloat and _wet>0 and not _dipped
	# White by day, and hardly to be seen by night.
	drips.mesh.material.albedo_color = Color(.86,.93,.95,.75)*lerpf(1.0,.34,coast.lamps.dark if coast.lamps else 0.0)
	if roar:
		var runs := smoothstep(.4,3.8,glide.carried.length()) if afloat else 0.0
		_runs = lerpf(_runs,runs,1.0-exp(-dt*1.5))
		roar.volume_db = linear_to_db(maxf(_runs*.42,.0001))
		if _runs>.01 and not roar.playing:
			roar.play()
		elif _runs<=.01 and roar.playing:
			roar.stop()
	if lap:
		var loud := smoothstep(.3,4.0,speed) if afloat else 0.0
		lap.volume_db = linear_to_db(maxf(loud*.30,.0001))
		lap.pitch_scale = lerpf(.85,1.08,loud)
		if loud>.01 and not lap.playing:
			lap.play()
		elif loud<=.01 and lap.playing:
			lap.stop()

func sound(id: String,db: float,at:=Vector3.INF):
	if not voices.has(id):
		return
	var voice := AudioStreamPlayer3D.new()
	voice.stream = voices[id]
	voice.volume_db = db
	voice.pitch_scale = randf_range(.93,1.07)
	voice.unit_size = 14
	voice.max_distance = 48
	voice.finished.connect(voice.queue_free)
	add_child(voice)
	voice.global_position = at if at.is_finite() else boat.global_position
	voice.play()
