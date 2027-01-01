extends Node3D

# How a game master comes and goes (docs/lore.md, the Evenfolk). It gets dark about one
# spot, the ground there opens on a night sky, and they come up out of it with the Sun's
# light and the Moon's winding round them. Going, they sink into it, it shuts over them,
# and a few motes of both stay in the air.
#
# Only for show, and only the client's. Nothing is sent for it: everybody within 50 m is
# always in what one is told (picture.gd), and nobody walks 15 m between two words of it.
# So a game master who is suddenly there has come, and one who is suddenly not has gone,
# or has been set down somewhere else. What the server does with them is over in a
# moment, as ever, and they can be met, spoken to and hit from that moment on. Going
# unseen is going too: nobody is told of them any more.

const Wardrobe = preload("res://wardrobe.gd")
const Moonglow = preload("res://moonglow.gd")

const COMING := 3.0          # s from first to last of it
const GOING := 4.4
const FAR := 40.0            # m from who looks, beyond which there is nothing to show
const LEAP := 8.0            # m in one word of somebody, further than they can have walked,
const RUNS := 8.0            # and how much further for each second without one
const SPOT := 2.0            # m within which somebody takes the place of who goes
const CALM := 1.5            # s after one has come oneself, when everybody there is news
const MANY := 6              # at once
const MOTES := 36
const BOX := Vector3(11,5,11)     # what it gets dark in (passing.gdshader)

var coast
var acts := []               # see begin
var _calm := CALM
var _was := false            # whether the traveller who is played is one,
var _at := Vector2.INF       # and where they were

static var _motes: ArrayMesh
static var _box: BoxMesh

func _init():
	name = "Passing"

static func is_one(row: Array) -> bool:
	return row.size()>25 and row[25]==Wardrobe.MASTER

# Whether somebody told of twice, so many ticks apart, is no longer where or what they
# were: then the one has gone, and the other has come (shared.gd).
static func elsewhere(last: Array,now: Array,ticks: int) -> bool:
	if not is_one(last) and not is_one(now):
		return false
	return is_one(last)!=is_one(now) or last[0].distance_to(now[0])>LEAP+RUNS*ticks/60.0

# Whoever is about from now on was there already.
func settle():
	_calm = CALM

# They are seen for the first time: a companion (companion.gd), just made.
func greet(actor,row: Array,lucid: bool):
	if is_one(row):
		if _calm<=0 and not lucid and near(row[0]):
			comes(actor,row[0],row[26])
		return
	for act in acts:
		# Whoever it was under the hood stands there once it has shut.
		if not act.comes and act.at.distance_to(row[0])<SPOT and act.t<shut(act):
			actor.away = shut(act)-act.t

# They are not there any more. Keeps the figure until it has sunk, or says no.
func keep(actor,lucid: bool) -> bool:
	if _calm>0 or lucid or not actor.shining or not actor.visible or not near(actor.point):
		return false
	goes(actor,actor.point,actor.samples.back()[1][26])
	return true

func near(p: Vector2) -> bool:
	return coast.motion.point.distance_to(p)<FAR

func comes(actor,at: Vector2,storey:=0):
	for act in acts:
		if act.comes and is_same(act.actor,actor):
			end(act)
			break
	begin(actor,at,storey,true)
	actor.sunk = deep(actor)
	ring(at,storey,.5)

# actor: whose figure it is, to be let go of once it is under, or nobody's.
func goes(actor,at: Vector2,storey:=0):
	if actor:
		actor.set_selected(false)
		actor.tag.hide()
	begin(actor,at,storey,false)
	ring(at,storey,.4)

static func deep(actor) -> float:
	return 2.0*actor.stature()

func begin(actor,at: Vector2,storey: int,coming: bool):
	while acts.size()>=MANY:
		end(acts[0])
	var spot := Vector3(at.x,coast.motion.map.height(at,storey),-at.y)
	if coast.sea and storey==0:
		spot.y += coast.sea.footing(at,spot.y)
	var act := {"actor":actor,"at":at,"spot":spot,"storey":storey,"comes":coming,"t":0.0,"from":actor.sunk if actor else 0.0,
		"right":Vector2.RIGHT.rotated(-actor.rotation.y) if actor else Vector2.RIGHT}
	act.ground = part(box(),preload("res://art/passing.gdshader"),AABB(),-1)
	act.ground.position = spot
	act.ground.scale = BOX
	act.air = part(motes(),preload("res://art/passing_motes.gdshader"),AABB(Vector3(-3,-1,-3),Vector3(6,6,6)),2)
	act.air.position = spot
	for thing in [act.ground,act.air]:
		thing.material_override.set_shader_parameter("stands",spot)
		thing.material_override.set_shader_parameter("right",act.right)
	act.air.material_override.set_shader_parameter("going",0.0 if coming else 1.0)
	acts.append(act)
	show_act(act)

func part(mesh: Mesh,shader: Shader,bounds: AABB,order: int) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = ShaderMaterial.new()
	out.material_override.shader = shader
	out.material_override.render_priority = order
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.custom_aabb = bounds
	add_child(out)
	return out

static func box() -> BoxMesh:
	if not _box:
		_box = BoxMesh.new()
	return _box

static func motes() -> ArrayMesh:
	if not _motes:
		_motes = Moonglow.quads(MOTES)
	return _motes

func end(act: Dictionary):
	acts.erase(act)
	act.ground.queue_free()
	act.air.queue_free()
	if act.comes:
		if is_instance_valid(act.actor):
			act.actor.sunk = 0.0
			light(act.actor,1.0)
	elif act.actor and is_instance_valid(act.actor):
		act.actor.queue_free()
		act.actor = null

# Nobody is left of it, as when the world goes.
func clear():
	while acts:
		end(acts[0])
	_was = false
	_at = Vector2.INF
	_calm = CALM

# Whoever is seen only here, for the light they throw (lamps.gd).
func figures() -> Array:
	return acts.filter(func(act): return not act.comes and act.actor).map(func(act): return act.actor)

# Every step, before anybody is put where they stand.
func advance(dt: float):
	_calm = maxf(0,_calm-dt)
	# Not before the world goes on, and not before one is in it.
	if (dt>0 or _at.is_finite()) and not (coast.net and not coast.net.online):
		watch()
	for act in acts.duplicate():
		act.t += dt
		if act.comes and not is_instance_valid(act.actor) or act.t>=(COMING if act.comes else GOING):
			end(act)
			continue
		move(act,dt)
		show_act(act)

# The traveller who is played, alone and in company alike: whether they have become one,
# are one no longer, or have been set down somewhere else.
func watch():
	var hero = coast.hero
	# Nobody sees a game master who is unseen (server/gm.gd), so to the others they have gone.
	var one: bool = hero.shining!=null and not coast.fight.unseen and not coast.aboard()
	var at: Vector2 = coast.motion.point
	var here := _at.is_finite() and _at.distance_to(at)<LEAP
	if one and not (_was and here) and not (coast.drift and coast.drift.out()):
		comes(hero,at,coast.motion.storey)
	elif _was and not one and here:
		hero.sunk = 0.0
		goes(null,at,coast.motion.storey)
	_was = one
	_at = at

# 0 to 1 and no further, from one moment to another.
static func run(t: float,from: float,to: float) -> float:
	return clampf((t-from)/(to-from),0,1)

const OPENS := .5            # s until it stands open
const RISES := [.35,1.45]    # and while they come up out of it,
const SINKS := [.35,1.15]    # or go down
static func shut(act: Dictionary) -> float:
	return 2.1 if act.comes else 1.5

func move(act: Dictionary,dt: float):
	var actor = act.actor
	if not actor or not is_instance_valid(actor):
		return
	if act.comes:
		# Somebody who walks off has their feet on the ground sooner.
		var off: float = (coast.motion.point if actor==coast.hero else actor.point).distance_to(act.at)
		actor.sunk = deep(actor)*pow(1.0-run(act.t,RISES[0],RISES[1]),2.2)*(1.0-run(off,.3,1.4))
		light(actor,1.0+1.6*run(act.t,.2,.7)*(1.0-run(act.t,1.2,2.6)))
		return
	var down := pow(run(act.t,SINKS[0],SINKS[1]),2.0)
	actor.sunk = lerpf(act.from,deep(actor),down)
	if down>=1:
		actor.queue_free()
		act.actor = null
		return
	light(actor,1.0+1.6*run(act.t,0,.4))
	actor.position = act.spot+Vector3.DOWN*actor.sunk
	actor.pose(Vector2.ZERO,dt,actor.state)

func light(actor,level: float):
	if actor.shining:
		actor.shining.level = level

# What of it is to be seen just now.
func show_act(act: Dictionary):
	var t: float = act.t
	var open := smoothstep(0,1,run(t,0.05,OPENS))
	var closes := shut(act)
	var hole := open*(1.0-smoothstep(0,1,run(t,closes-.45,closes)))
	var look: ShaderMaterial = act.ground.material_override
	act.ground.visible = Moonglow.ripples     # not where the computer is set to do little
	if act.ground.visible:
		look.set_shader_parameter("clock",t)
		look.set_shader_parameter("dusk",smoothstep(0,1,run(t,0,.45))*(1.0-smoothstep(0,1,run(t,closes-.3,closes+.8))))
		look.set_shader_parameter("hole",hole)
		# The three rings go out from it as it shuts, or come in to it.
		var rings := run(t,closes-.7,COMING) if act.comes else run(t,0,closes)
		look.set_shader_parameter("rings",lerpf(.45,1.9,1.0-pow(1.0-rings,2.0)) if act.comes else lerpf(1.7,.10,rings*rings))
		look.set_shader_parameter("lines",sin(PI*pow(rings,.6 if act.comes else 1.2)))
		look.set_shader_parameter("flash",exp(-pow((t-closes+.05)/.16,2.0)))
	look = act.air.material_override
	look.set_shader_parameter("clock",t)
	look.set_shader_parameter("hole",hole)
	look.set_shader_parameter("shut",closes)

func ring(at: Vector2,storey: int,tone: float):
	var sounds = coast.get_node_or_null("Soundscape")
	if sounds and storey==coast.motion.storey:
		sounds.play("lesson",sounds.at(at,.4),4.0,tone)
