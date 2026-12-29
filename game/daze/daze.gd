extends Node3D

# A test, and no part of the game: development, solo only (D in coast.gd). For about
# twelve seconds the eyes are not to be trusted. A friend is seen as a dead tree that
# walks (snag.gd), and two such trees are seen as friends. It never takes the controls.
#
# Whoever is here has two bodies in the same place, the one they have and the one
# they are taken for. One is lost grain by grain as the other comes, and the second
# outline that lies over everything (screen.gdshader) hides the grain.
#
# ready.gd makes this a little in each frame and then begins it. coast.gd forgets it when
# it is over. Nothing here is saved, sent or known to a server.

const Snag = preload("res://daze/snag.gd")
const Player = preload("res://player.gd")
const Motion = preload("res://motion.gd")
const Moves = preload("res://moves.gd")
const Clock = preload("res://clock.gd")

# Seconds. It comes in to WHOLE, they change places from TURNS to TURNED, and back
# from BACK to RIGHT. It is over at GONE, and the trees stay until LEAVES.
const WHOLE := 3.8
const TURNS := 3.0
const TURNED := 5.6
const BACK := 8.8
const RIGHT := 11.0
const FADES := 9.6
const GONE := 12.2
const LEAVES := 17.0
const LEFT := 19.0
# How fast the middle of it goes by for somebody who walks, and who stands.
const WALKS := 1.8
const STANDS := .35
const STILL := 2.2             # seconds of standing before the threads take hold
const DRAG := .60              # the most of a step they keep
const PULL := 11.0             # Balance a second, beyond what comes back
const LEAST := 15.0            # and never below this
const COMES := 13.0            # metres off that the trees begin
const NEAR := 1.7
const REACH := 1.55            # metres at which a press is a blow
const BLOW := 40.0             # Balance it costs whoever is struck
const BREATHS := 2.3           # seconds from one to the next
const PUFF := 1.8              # and that each can be seen

class One:
	var friend := false
	var brought := false       # and whether they have only just come
	var at := Vector2.ZERO
	var level := 0
	var motion
	var facing := Vector2.DOWN
	var state                  # player.gd, for whichever body is a traveller's
	var body: Node3D           # the one they have
	var guise: Node3D          # the one they are taken for
	var looks := {}            # node -> [materials that can lose their grain]
	var lie := 0.0
	var here := 0.0            # 0 not there at all, 1 whole
	var moved := Vector2.ZERO
	var pressed := 0.0
	var due := -1.0            # seconds until a blow gets there
	var from := Vector2.ZERO
	var reels := 0.0
	var stuck := 0.0
	var round_ := 0.0
	var side := 1.0
	var steps := 0.0           # phase when last looked at

var coast
var given                      # ready.gd
var others := []               # the two false bodies, as ready.gd made them
var trees := []
var ones: Array[One] = []
var age := 0.0                 # on the timeline above, which does not run evenly
var beat := 0.0
var strength := 0.0
var change := 0.0
var held := 0.0
var still := 0.0
var struck := false            # whether the friend has been
var over := false
var last := Vector2.INF         # where the traveller was after the step before
var puffs := []                # [node, who breathes, how far into it they are]
var thinner := {}              # piece -> its materials that can lose their grain
var undo := []                 # [piece, surface, material], as it was on the friend
var veil := CanvasLayer.new()
var screen := ColorRect.new()
var threads := MeshInstance2D.new()
var feet := MeshInstance3D.new()
static var _skins := {}

# What it is all made of, but for the friend. Nothing of it shows yet.
func build():
	name = "Daze"
	add_child(veil)
	veil.layer = -1             # over the world and under every word
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.material = paint("res://daze/screen.gdshader")
	veil.add_child(screen)
	threads.mesh = ribbons(30,30,5)
	threads.material = paint("res://daze/threads.gdshader")
	veil.add_child(threads)
	RenderingServer.canvas_item_set_custom_rect(threads.get_canvas_item(),true,Rect2(-1e4,-1e4,2e4,2e4))
	feet.mesh = ribbons(16,26,9)
	feet.material_override = paint("res://daze/feet.gdshader")
	feet.custom_aabb = AABB(Vector3(-3,-1,-3),Vector3(6,4,6))
	feet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	feet.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	feet.visible = false
	add_child(feet)
	for i in 3:
		var tree := Snag.new(3 if i==0 else i)
		tree.visible = false
		add_child(tree)
		trees.append(tree)
	for i in 2:
		var puff := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(2,2)
		puff.mesh = quad
		puff.material_override = paint("res://daze/breath.gdshader")
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		puff.custom_aabb = AABB(Vector3(-1,-1,-1),Vector3(2,2,2))
		add_child(puff)
		puff.visible = false
		puffs.append([puff,"you",.9*i])
	for sheet in [screen,threads]:
		sheet.visible = false

# What lies over the world, to be drawn once before it is wanted (ready.gd). As it is
# before it begins, none of it changes anything that is seen.
func sheets() -> Array:
	threads.material.set_shader_parameter("grown",0.0)
	return [screen,threads,feet,puffs[0][0]]

func begin():
	bring_friend()
	# Out of the dark at the top of the view, one from either side.
	var taken: Array[Vector2] = []
	for turn in [48.0,-55.0]:
		var at := somewhere(turn,taken)
		taken.append(at)
		bring_tree(at,taken.size())
	puffs[1][1] = ones[0]

static func paint(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m

# D again: it clears now, as it would have by itself.
func clear():
	if age<BACK:
		age = BACK
	elif age>=GONE:
		over = true

# ---------------------------------------------------------------- who is here

func bring_friend():
	var one := One.new()
	one.friend = true
	if not coast.helper or not coast.helper_at.is_finite() or coast.helper_level!=coast.motion.storey or coast.helper_at.distance_to(coast.motion.point)>9.0:
		var here: Vector2 = coast.motion.point
		var spot := here
		for i in 16:
			var there: Vector2 = here+Vector2(1.9,0).rotated(deg_to_rad(coast.turn()-20.0+22.5*i))
			if coast.motion.clear_spot(there):
				spot = there
				break
		# The panel puts them where the traveller is (coast.gd hurt_helper does the same).
		coast.helper_at = Vector2.INF
		coast.motion.point = spot
		coast.place_helper()
		coast.motion.point = here
		one.brought = true
	one.at = coast.helper_at
	one.level = coast.helper_level
	one.state = coast.helper_state
	one.facing = one.at.direction_to(coast.motion.point)
	one.body = coast.helper
	one.guise = trees[0]
	one.here = 0.0 if one.brought else 1.0
	grain(one,one.body,true)
	grain(one,one.guise,false)
	join(one)

# One takes the friend's own face, the other a stranger's.
func bring_tree(at: Vector2,number: int):
	var one := One.new()
	one.at = at
	one.level = coast.motion.storey
	one.state = Player.new()
	one.facing = at.direction_to(coast.motion.point)
	one.body = trees[number]
	one.guise = others[number-1]
	grain(one,one.body,false)
	grain(one,one.guise,false)
	join(one)

func join(one: One):
	one.motion = Motion.new()
	one.motion.share_map(coast.motion)
	one.motion.weather = coast.motion.weather
	one.motion.storey = one.level
	one.state.facing = one.facing
	ones.append(one)
	place(one)
	for body in [one.body,one.guise]:
		body.visible = true
		pose(one,body,0.0)
		body.reset_physics_interpolation()
	show_one(one)

func somewhere(turn: float,taken: Array[Vector2]) -> Vector2:
	var here: Vector2 = coast.motion.point
	for far in [COMES,COMES-3.0,COMES-6.0,COMES-9.0]:
		for i in 11:
			var aside := turn+(i+1)/2*14.0*(1 if i%2 else -1)
			var spot := here+Vector2(0,far).rotated(deg_to_rad(coast.turn()+aside))
			if taken.all(func(t): return t.distance_to(spot)>3.0) and coast.motion.clear_spot(spot) and absf(coast.motion.height_at(spot)-coast.motion.height_at(here))<3.0:
				return spot
	return here+Vector2(0,2.5).rotated(deg_to_rad(coast.turn()+turn))

# ---------------------------------------------------------------- grain by grain

# A body that can be lost a grain at a time. Its own shaders are kept word for word,
# with one line before the rest. borrowed: it is given back as it was (finish), unless
# they were brought here for this: nobody has seen them in other paint, and to work that
# out as it ends would be felt.
func grain(one: One,body: Node3D,borrowed: bool):
	var mats := []
	for piece in body.find_children("*","MeshInstance3D",true,false):
		if piece!=body.get("shade") and piece.mesh:
			if borrowed and not one.brought:
				for i in piece.mesh.get_surface_count():
					undo.append([piece,i,piece.get_surface_override_material(i),piece.material_override])
			mats.append_array(thin(piece))
	one.looks[body] = mats

# Once for each piece: ready.gd has seen to most of them by the time they are wanted.
func thin(piece: MeshInstance3D) -> Array:
	if thinner.has(piece):
		return thinner[piece]
	var mats := []
	for i in piece.mesh.get_surface_count():
		var was: Material = piece.get_active_material(i)
		if was:
			mats.append(was if was.has_meta("thin") else thinned(was))
			mats[-1].set_meta("thin",true)
			piece.set_surface_override_material(i,mats[-1])
	piece.material_override = null
	thinner[piece] = mats
	return mats

const LINE := """
	if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(.06711056, .00583715)))) %s daze_there) discard;
"""

static func thinned(was: Material) -> Material:
	if was is ShaderMaterial and was.shader:
		var now: ShaderMaterial = was.duplicate()
		var key: String = was.shader.resource_path if was.shader.resource_path else str(was.shader.get_instance_id())
		if not _skins.has(key):
			var code := unfolded(was.shader.code)
			var head := code.find("void fragment()")
			var from := code.find("{",head)+1
			var skin := Shader.new()
			skin.code = code.substr(0,head)+"uniform float daze_there = 1.;\n"+code.substr(head,from-head)+LINE % ">="+code.substr(from)
			_skins[key] = skin
		now.shader = _skins[key]
		return now
	var plain := was.duplicate()
	if plain is BaseMaterial3D and plain.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED:
		plain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
	return plain

# With what it includes written out, since the line goes into what may lie there.
static func unfolded(code: String) -> String:
	var asks := RegEx.create_from_string("#include\\s+\"([^\"]+)\"")
	for i in 20:
		var hit := asks.search(code)
		if not hit:
			break
		code = code.substr(0,hit.get_start())+load(hit.get_string(1)).code+code.substr(hit.get_end())
	return code

func show_body(one: One,body: Node3D,there: float,shaded: bool):
	for m in one.looks[body]:
		if m is ShaderMaterial:
			m.set_shader_parameter("daze_there",there)
		else:
			m.albedo_color.a = there
	# Drawn in the first second though nothing of it shows, so that whatever has to be
	# made ready for it is ready long before it is wanted. After that, only if it shows.
	var drawn: Node3D = body if body is Snag else body.model
	drawn.visible = there>.004 or age<1.0
	var shade: MeshInstance3D = body.shade
	if not body.has_meta("shade"):
		body.set_meta("shade",shade.scale)
	shade.scale = body.get_meta("shade")*maxf(.01,there if shaded else 0.0)
	if body.get_meta("casts",true)!=shaded:
		body.set_meta("casts",shaded)
		for piece in body.find_children("*","MeshInstance3D",true,false):
			if piece!=shade:
				piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shaded else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func show_one(one: One):
	# Each is more than half there in the middle: a gap would show the ground.
	var on: float = one.here*smoothstep(.05,.88,one.lie)
	var off: float = one.here*(1.0-smoothstep(.12,.95,one.lie))
	show_body(one,one.body,off,true)
	show_body(one,one.guise,on,one.friend or given.clue()!="shadow")

# ---------------------------------------------------------------- as time goes

# Every step of the world, after the traveller has moved (coast.gd). heading and
# pressing are what the player asked for, and are never changed here.
func advance(before: Vector2,heading: Vector2,pressing: bool,dt: float):
	var p = coast.fight.player
	if over or p.health<=0 or not coast.helper or coast.helper!=ones[0].body or not coast.helper_at.is_finite() \
			or coast.motion.storey!=ones[0].level or coast.motion.point.distance_to(last if last.is_finite() else before)>4.0:
		finish()       # or they have gone somewhere else at once
		return
	var pace: float = coast.motion.point.distance_to(before)/dt
	still = still+dt if pace<.5 else 0.0
	var rate := 1.0
	if age>TURNED and age<BACK:
		rate = WALKS if pace>1.0 else lerpf(1.0,STANDS,smoothstep(.4,STILL,still))
	age += dt*rate
	# Slowly at first: nobody should be able to say when it began.
	strength = pow(smoothstep(0.0,WHOLE,age),1.5)*(1.0-smoothstep(FADES,GONE,age))
	change = smoothstep(TURNS,TURNED,age)*(1.0-smoothstep(BACK,RIGHT,age))
	var truth := lit(coast.motion.point)
	held = move_toward(held,1.0 if still>STILL and strength>.6 and truth<.5 else 0.0,dt*(.8 if still>STILL else 1.1))
	if held>0:
		if pace>.05:
			coast.motion.carry((before-coast.motion.point)*DRAG*held)
		if p.balance>LEAST:
			p.balance = maxf(LEAST,p.balance-(p.recovery+PULL)*held*dt)
	# Round whoever is in the way, as round a creature (encounter.gd contact), so that
	# nobody is hemmed in where standing still is punished.
	for one in ones:
		var there: Vector2 = one.at-coast.motion.point
		if one.here>.5 and there.length()<Motion.BODY and not there.is_zero_approx():
			coast.motion.move_to(coast.motion.constrain(coast.motion.point,one.at-there.normalized()*Motion.BODY))
	for one in ones:
		var leaves := 1.0 if one.friend else 1.0-smoothstep(LEAVES,LEFT,age)
		one.here = minf(1.0 if one.friend and not one.brought else smoothstep(0.0,1.6,age),leaves)
		one.lie = change*(1.0-lit(one.at))
		move(one,dt)
		strike(one,heading,pressing,dt)
		place(one)
		if not one.friend:
			pose(one,one.body,dt)
		pose(one,one.guise,dt)
		show_one(one)
		listen(one)
	coast.helper_at = ones[0].at
	last = coast.motion.point
	if age>=LEFT:
		finish()

# How well the traveller's own moonlight shows what is there, 0 to 1. It lies the way
# the light itself does (moonglow.gd).
func lit(p: Vector2) -> float:
	var moon = coast.hero.moon
	if not moon or moon.level<=0:
		return 0.0
	return smoothstep(.0,.45,moon.level)*smoothstep(moon.reach+.3,moon.reach-1.2,p.distance_to(coast.motion.point))

func move(one: One,dt: float):
	var was := one.at
	one.motion.point = one.at
	var you: Vector2 = coast.motion.point
	var away := one.at.distance_to(you)
	var pace := 0.0
	if one.reels>0:
		one.reels -= dt
		one.motion.velocity = Vector2.ZERO
		one.motion.carry(one.from*dt*2.2*maxf(0.0,one.reels-.55))
	elif one.friend:
		# Keeps beside the traveller, at their pace.
		if away>(2.4 if one.moved!=Vector2.ZERO else 3.2):
			pace = clampf((away-1.6)*1.9,1.5,6.5)
	elif age<GONE and away>NEAR:
		# Calmly, and no slower than would keep them in sight.
		pace = clampf(away*.30,1.0,5.0)
	var way := one.at.direction_to(you)
	for other in ones:
		if other!=one and other.at.distance_to(one.at)<1.5:
			way = (way+other.at.direction_to(one.at)*.8).normalized()
	if one.round_>0:
		one.round_ -= dt
		way = way.rotated(one.side*1.35)
	if one.reels<=0:
		one.motion.step(way*pace/one.motion.max_speed if pace>0 else Vector2.ZERO,true,dt)
	one.at = one.motion.point
	one.moved = one.at-was
	if one.moved.length()<.02*dt:
		one.moved = Vector2.ZERO
	one.stuck = one.stuck+dt if pace>0 and one.moved.length()<.4*pace*dt else 0.0
	if one.stuck>.6 and one.round_<=0:
		one.stuck = 0.0
		one.round_ = 1.4
		one.side = -one.side
	if one.reels<=0:
		one.facing = (one.moved.normalized() if one.moved.length()>.6*dt else one.at.direction_to(you))
		one.state.facing = one.facing

# A press toward somebody, as toward any foe. What looks like a foe is struck at once.
# Whoever looks like a friend only if they are leant on, so that nobody is struck in
# passing. Nobody loses Health by it.
func strike(one: One,heading: Vector2,pressing: bool,dt: float):
	var p = coast.fight.player
	if not coast.helper_hurt or not one.friend:
		one.state.flash = maxf(0.0,one.state.flash-dt)
	if one.due>=0:
		one.due -= dt
		if one.due<0:
			one.reels = .95
			one.state.flash = .2
			one.state.balance = maxf(0.0,one.state.balance-BLOW)
			for body in [one.body,one.guise]:
				if body is Snag:
					body.struck = 0.0
			sound("hit",one.at,-2.0)
			struck = struck or one.friend
	else:
		one.state.balance = minf(one.state.capacity,one.state.balance+dt*12.0)
	var there: Vector2 = one.at-coast.motion.point
	var toward: bool = pressing and there.length()<REACH and not heading.is_zero_approx() and heading.normalized().dot(there.normalized())>.8
	one.pressed = one.pressed+dt if toward else 0.0
	var foe := one.lie>.5 if one.friend else one.lie<.5
	if not toward or one.here<.9 or (one.friend and one.lie<.5) or (not foe and one.pressed<.4) or one.reels>0 or one.due>=0:
		return
	if p.cooldown>0 or p.drawing>0 or p.raised or coast.fight.engaged or p.balance<p.swing_cost or (coast.fight.archery and coast.fight.archery.bow):
		return
	p.swing_direction = there.normalized()
	p.balance -= p.swing_cost
	p.cooldown = p.interval
	one.from = there.normalized()
	one.due = Moves.lands(p.weapon)

func place(one: One):
	var spot := Vector3(one.at.x,coast.motion.map.height(one.at,one.level),-one.at.y)
	one.body.position = spot
	one.guise.position = spot

func pose(one: One,body: Node3D,dt: float):
	if body is Snag:
		body.pose(one.moved,dt,one.facing)
	else:
		body.pose(one.moved,dt,one.state)

# The friend, drawn by this instead of coast.gd present.
func walks(dt: float) -> bool:
	if over or not ones or coast.helper!=ones[0].body:
		return false
	place(ones[0])
	pose(ones[0],coast.helper,dt)
	return true

# Steps, and from the wrong side of the traveller for as long as the eyes lie.
func listen(one: One):
	var now: float = one.guise.phase if one.guise is Snag else one.body.phase
	var was := one.steps
	one.steps = now
	if one.here<.5 or one.moved==Vector2.ZERO:
		return
	if (was<.5)!=(now<.5):
		var at: Vector2 = one.at if one.lie<.5 else coast.motion.point*2.0-one.at
		sound("step",at,-4.0)

func sound(id: String,at: Vector2,gain: float):
	var ears = coast.get_node_or_null("Soundscape")
	if ears:
		ears.play("step_"+ears.surface(one_side(at)) if id=="step" else id,ears.at(at),gain)

# Ground there is to tread on: beyond a wall or a shore it is the traveller's own.
func one_side(at: Vector2) -> Vector2:
	return at if coast.motion.clear_spot(at) else coast.motion.point

# ---------------------------------------------------------------- what is seen

func _process(dt: float):
	if over or not ones:
		return
	if coast.voyage:
		finish()
		return
	beat += dt
	var size := get_viewport().get_visible_rect().size
	var turning := maxf(sin(PI*smoothstep(TURNS-.4,TURNED+.4,age)),sin(PI*smoothstep(BACK-.4,RIGHT+.4,age)))
	var twice := strength*lerpf(.42,1.0,turning)
	var rocks: float = strength*given.sway()
	var look: ShaderMaterial = screen.material
	look.set_shader_parameter("strength",strength)
	look.set_shader_parameter("twice",twice)
	look.set_shader_parameter("soft",1.6*maxf(turning,.25)*strength*maxf(1.0,size.y/900.0))
	# Without the swaying the second outline only goes out and comes back, to one side.
	var way := Vector2.from_angle(.5+(.9*sin(beat*.37) if given.sway()>0 else 0.0))
	look.set_shader_parameter("slide",way*strength*(.008+.030*turning+.006*given.sway()*sin(beat*.71)))
	look.set_shader_parameter("roll",rocks*(.024*sin(beat*.80)+.010*sin(beat*1.31)))
	look.set_shader_parameter("swell",Vector2(.007,.006)*rocks)
	look.set_shader_parameter("over",.088*rocks)
	look.set_shader_parameter("beat",beat)
	var bright := lerpf(1.0,.55,coast.lamps.dark if coast.lamps else 0.0)
	var strands: ShaderMaterial = threads.material
	strands.set_shader_parameter("grown",strength)
	strands.set_shader_parameter("beat",beat if given.sway()>0 else beat*.5)
	strands.set_shader_parameter("view",size)
	strands.set_shader_parameter("light",bright)
	threads.visible = strength>.01
	screen.visible = strength>.001
	# The ground that the Moon's light covers, as it lies on the screen.
	var hero: Vector3 = coast.hero.get_global_transform_interpolated().origin
	var moon = coast.hero.moon
	var shines: float = lit(coast.motion.point)
	if shines>0:
		var camera: Camera3D = coast.camera
		var centre := camera.unproject_position(hero)
		var flat := Vector3(camera.global_basis.z.x,0,camera.global_basis.z.z).normalized()
		var spans := Vector2(camera.unproject_position(hero+camera.global_basis.x*moon.reach).distance_to(centre)/size.x,
			camera.unproject_position(hero-flat*moon.reach).distance_to(centre)/size.y)
		for m in [look,strands]:
			m.set_shader_parameter("heart",centre/size)
			m.set_shader_parameter("span",spans)
	for m in [look,strands]:
		m.set_shader_parameter("moon",shines)
	feet.visible = held>.01
	if feet.visible:
		feet.global_position = hero
		feet.material_override.set_shader_parameter("held",held)
		feet.material_override.set_shader_parameter("beat",beat)
		feet.material_override.set_shader_parameter("light",bright)
	breathe(dt,bright)

func breathe(dt: float,bright: float):
	for puff in puffs:
		var it: MeshInstance3D = puff[0]
		var was: float = puff[2]
		puff[2] = fposmod(was+dt,BREATHS)
		it.visible = given.clue()=="breath" and age<GONE+1.5 and puff[2]<PUFF
		if not it.visible:
			continue
		var who: Node3D = coast.hero if puff[1] is String else (puff[1].guise if puff[1].lie>.5 else puff[1].body)
		var ahead: Vector3 = -who.global_basis.z
		if puff[2]<was or not it.has_meta("from"):
			# It hangs in the air where it was breathed out.
			it.set_meta("from",mouth(who))
			it.set_meta("way",ahead)
			it.material_override.set_shader_parameter("seed",randf()*40.0)
		var part: float = puff[2]/PUFF
		it.global_position = it.get_meta("from")+it.get_meta("way")*(.10+.55*sqrt(part))+Vector3.UP*.16*part
		it.material_override.set_shader_parameter("age",part)
		it.material_override.set_shader_parameter("light",bright*1.25)

func mouth(who: Node3D) -> Vector3:
	if who is Snag:
		return who.mouth()
	var head: int = who.skeleton.find_bone("Head")
	return who.skeleton.global_transform*who.skeleton.get_bone_global_pose(head).origin+Vector3.UP*.05-who.global_basis.z*.12

# ---------------------------------------------------------------- the end of it

func finish():
	if over and is_queued_for_deletion():
		return
	over = true
	for row in undo:
		if is_instance_valid(row[0]):
			row[0].set_surface_override_material(row[1],row[2])
			row[0].material_override = row[3]
	var friend = ones[0].body
	if is_instance_valid(friend):
		show_body(ones[0],friend,1.0,true)
		friend.model.visible = true
		friend.shade.scale = friend.get_meta("shade",friend.shade.scale)
		friend.reset_physics_interpolation()
	if struck:
		coast.fight.log_event("It was your friend you struck.")
	coast.daze = null
	queue_free()

func _exit_tree():
	# The world is going, or somebody took this away.
	for one in ones:
		one.looks.clear()
	thinner.clear()

# ---------------------------------------------------------------- ribbons

# Many thin strips in one mesh: x along, y to either side, and four numbers of its
# own in the colour. The shaders bend them.
static func ribbons(many: int,lengths: int,seed_: int) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in many:
		st.set_color(Color((i+dice.randf())/many,dice.randf(),dice.randf(),dice.randf()))
		for k in lengths:
			var a := float(k)/lengths
			var b := float(k+1)/lengths
			for c in [Vector3(a,-1,0),Vector3(a,1,0),Vector3(b,1,0),Vector3(a,-1,0),Vector3(b,1,0),Vector3(b,-1,0)]:
				st.add_vertex(c)
	return st.commit()
