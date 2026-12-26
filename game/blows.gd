extends Node3D

# What a blow that lands looks like (0.58): the creature jolts as the blade gets
# to it, drops fly off the way the blade was going, and a few of them mark the
# ground for a while. Client only and only to look at: it watches the flash that
# solo play and the server both tell, decides nothing and sends nothing.
#
# The rules settle a swing the moment it begins, but the blade takes LANDS to
# come round to the front. Sight and sound both wait for it (landing, below, is
# also asked by audio/soundscape.gd), so a swing is heard, then the blow.
#
# How much Health a blow took is hidden from players (encounter.gd pack_into),
# so every blow looks alike but the last. Arrows are blunt and draw nothing.

const LANDS := .12            # seconds into a swing that the blade is in front (the Swing clip)
const Moves = preload("res://moves.gd")
const LATE := .15             # a swing older than this did not strike just now
const STRETCH := .6           # metres a blade's reach is stretched, for what is seen a little late
const DROPS := 160
const MARKS := 72
const EACH := 24              # drops to a blow, and to the last one
const LAST := 40
const STAY := 9.0             # seconds a mark lasts, the last of them fading
const FADE := 3.0
const RED := Color("8c100e")
# What is not red inside, by shape (data/creatures.json): spiders and crabs are
# blue-blooded, and show on grass and on mud. A marsh light has nothing to
# spill: it flares.
const OTHERS := {"weaver":Color("4488b8"),"crab":Color("4488b8"),"ant":Color("d48a22"),"wisp":null}

var coast
var drops: MultiMeshInstance3D
var marks: MultiMeshInstance3D
var rng := RandomNumberGenerator.new()   # its own: play never draws from it
var fight_id := 0
var seen := {}                # place -> its flash when last looked at
var coming := []              # blades on their way round
var flying := []              # [where, how fast, size, colour, leaves a mark]
var stains := []              # [transform, colour, age], the oldest first

func _init():
	name = "Blows"
	drops = batch(bead(),DROPS)
	marks = batch(splash(),MARKS)
	marks.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marks.material_override.render_priority = -50     # on the ground, under all else

func batch(mesh: Mesh,most: int) -> MultiMeshInstance3D:
	var many := MultiMeshInstance3D.new()
	many.multimesh = MultiMesh.new()
	many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	many.multimesh.use_colors = true
	many.multimesh.mesh = mesh
	many.multimesh.instance_count = most
	many.multimesh.visible_instance_count = 0
	# Somewhere about the traveller, wherever that is. Hidden when empty.
	many.custom_aabb = AABB(Vector3(-1e4,-1e3,-1e4),Vector3(2e4,2e3,2e4))
	many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	many.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = .9
	paint.metallic_specular = .2
	many.material_override = paint
	many.hide()
	add_child(many)
	return many

static func bead() -> Mesh:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 6
	ball.rings = 3
	return ball

# A ragged spot a metre across, lying flat, soft at its edge.
static func splash() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var ragged := [.44,.33,.48,.30,.38,.50,.29,.42,.34,.47,.31,.40]
	var n := ragged.size()
	for i in n:
		var a := Vector3(cos(TAU*i/n),0,sin(TAU*i/n))
		var b := Vector3(cos(TAU*(i+1)/n),0,sin(TAU*(i+1)/n))
		var ra: float = ragged[i]
		var rb: float = ragged[(i+1)%n]
		for corner in [[Vector3.ZERO,1.0],[a*ra*.7,1.0],[b*rb*.7,1.0],
				[a*ra*.7,1.0],[a*ra,0.0],[b*rb,0.0],[a*ra*.7,1.0],[b*rb,0.0],[b*rb*.7,1.0]]:
			tool.set_color(Color(1,1,1,corner[1]))
			tool.add_vertex(corner[0])
	return tool.commit()

# Whose blade has just struck this creature: where they stand, and how many
# seconds until it is seen to arrive. Empty if it was an arrow.
static func landing(scene,s) -> Dictionary:
	var player = scene.fight.player
	var reach: float = s.definition.reach+STRETCH
	var since: float = player.interval-player.cooldown
	if since<=player.lag+LATE and not scene.hero.bow and scene.motion.point.distance_to(s.point)<=reach:
		return {"from":scene.motion.point,"wait":maxf(0,Moves.lands(player.weapon)-since),"who":scene.hero}
	var found := {}
	if scene.net and scene.net.get("others"):
		for actor in scene.net.others.values():
			if not is_instance_valid(actor) or not actor.visible or actor.bow:
				continue
			var far: float = actor.point.distance_to(s.point)
			if far<=reach:
				reach = far
				# They are shown a moment ago (companion.gd animate), the creature now.
				var behind: float = actor.samples.back()[0]-actor.cursor if actor.samples else 0.0
				found = {"from":actor.point,"wait":Moves.lands(actor.state.weapon)+maxf(0,behind)/60,"who":actor}
	return found

# Before the creatures are drawn, so that none of them flinches too soon.
func advance(dt: float):
	watch()
	for blow in coming.duplicate():
		blow.wait -= dt
		if blow.wait<=0:
			coming.erase(blow)
			spill(blow)
	owed += dt
	if not Engine.is_in_physics_frame():
		fall()

# Where the drops have got to, once a picture, for as many steps as there were.
var owed := 0.0
func _process(_dt: float):
	fall()

func fall():
	if owed<=0:
		return
	if flying or drops.visible:
		fly(owed)
	if stains or marks.visible:
		settle(owed)
	owed = 0.0

func watch():
	var fight = coast.fight
	if fight.get_instance_id()!=fight_id:
		# Somebody else's fight, or a fresh one: nothing that came before counts.
		fight_id = fight.get_instance_id()
		seen.clear()
		coming.clear()
	var here := {}
	for s in fight.roster.list:
		if s.hidden:
			continue
		here[s.place] = s.flash
		if s.flash>seen.get(s.place,INF)+.05:
			var by := landing(coast,s)
			if by:
				var model = model_of(s.place)
				if model:
					model.brace(by.wait,s.health<=0,Moves.JOLTS.get(by.who.get("weapon"),1.0))
				# Only the number of who it was: they may be gone from sight before it lands,
				# and asking somebody who is gone brings the whole game down.
				coming.append({"wait":by.wait,"creature":s,"from":by.from,"by":by.who.get_instance_id(),"mess":Moves.MESS.get(by.who.get("weapon"),1.0),"last":s.health<=0})
	seen = here

func model_of(place: int):
	return (coast.voyage.rats if coast.voyage else coast.creatures).get(place)

# The hold of a ship has a floor of its own.
func ground(p: Vector2,above:=0.0) -> Vector3:
	return (coast.voyage if coast.voyage else coast.land).at(p.x,p.y,above)

func spill(blow: Dictionary):
	var s = blow.creature
	var paint = OTHERS.get(s.definition.get("shape",""),RED)
	if paint==null:
		return
	var way: Vector2 = blow.from.direction_to(s.point)
	# The blade comes from their right and leaves by their left.
	var across := way.rotated(PI/2)
	var size: float = s.definition.scale
	var model = model_of(s.place)
	var tall := clampf(model.rig.leg*size,.16,1.15) if model and model.rig else .3
	var from := ground(s.point-way*minf(.35,s.definition.radius*.6),tall)
	var big := clampf(.75+tall*.45,.8,1.25)
	for i in roundi((LAST if blow.last else EACH)*blow.mess):
		var flat := (way*rng.randf_range(.1,1.0)+across*rng.randf_range(-.25,1.25)).normalized()*rng.randf_range(.5,3.0)
		var speed := Vector3(flat.x,rng.randf_range(1.0,3.6),-flat.y)
		var shade: Color = paint.darkened(rng.randf()*.3)
		flying.append([from+Vector3(rng.randf_range(-.08,.08),rng.randf_range(-.08,.08),rng.randf_range(-.08,.08)),
			speed,lerpf(.016,.055,pow(rng.randf(),2.2))*big,shade,i%2==0])
	if blow.last:
		# It lies where it fell.
		stain(s.point,rng.randf_range(.5,.65)*big,paint.darkened(.25))
	if flying.size()>DROPS:
		flying = flying.slice(flying.size()-DROPS)

func fly(dt: float):
	var left := []
	for d in flying:
		d[1].y -= 9.8*dt
		d[0] += d[1]*dt
		var under := Vector2(d[0].x,-d[0].z)
		if d[1].y<0 and d[0].y<=ground(under).y+.02:
			if d[4]:
				stain(under,.05+d[2]*rng.randf_range(3.0,5.0),d[3].darkened(.2),Vector2(d[1].x,-d[1].z))
		else:
			left.append(d)
	flying = left
	for i in flying.size():
		var d: Array = flying[i]
		# Drawn out along its way while it is quick.
		var along: Vector3 = d[1].normalized()
		var side := along.cross(Vector3(.31,.2,.93)).normalized()
		drops.multimesh.set_instance_transform(i,Transform3D(Basis(side*d[2],along*d[2]*(1.2+d[1].length()*.8),side.cross(along)*d[2]),d[0]))
		drops.multimesh.set_instance_color(i,d[3])
	drops.multimesh.visible_instance_count = flying.size()
	drops.visible = not flying.is_empty()

# On the ground, tilted with it. Water keeps no mark.
func stain(p: Vector2,wide: float,shade: Color,way:=Vector2.ZERO):
	if not coast.voyage and coast.motion.map.kind_at(p)==preload("res://world/ground.gd").WATER:
		return
	var here := ground(p)
	var east := ground(p+Vector2(.15,0))-here
	var north := ground(p+Vector2(0,.15))-here
	var up := east.cross(north).normalized()
	var ahead := Vector3(way.x,0,-way.y) if way.length()>.2 else Vector3.FORWARD.rotated(Vector3.UP,rng.randf()*TAU)
	ahead = ahead.slide(up).normalized()
	# A drop that comes in low leaves a longer mark.
	var long := wide*(1.0+minf(.9,way.length()*.3))
	stains.append([Transform3D(Basis(up.cross(ahead)*wide,up,ahead*long),here+up*rng.randf_range(.018,.03)),shade,0.0])
	if stains.size()>MARKS:
		stains.pop_front()

func settle(dt: float):
	while stains and stains[0][2]>=STAY:
		stains.pop_front()
	for i in stains.size():
		var m: Array = stains[i]
		m[2] += dt
		marks.multimesh.set_instance_transform(i,m[0])
		marks.multimesh.set_instance_color(i,Color(m[1],.88*clampf((STAY-m[2])/FADE,0,1)))
	marks.multimesh.visible_instance_count = stains.size()
	marks.visible = not stains.is_empty()
