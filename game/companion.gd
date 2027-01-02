extends "res://traveler.gd"

var state = preload("res://player.gd").new()
var point: Vector2
const Soak = preload("res://soak.gd")
const Mud = preload("res://mud.gd")
const Tools = preload("res://tools.gd")
var mud := 0.0
var samples := []
var cursor := 0.0
var name_tag := ""
var tag := Label3D.new()
var bar := Sprite3D.new()
var filled := -1
var clothing := []
var streak: Node3D
var selected := false
var ring: MeshInstance3D
var shot := -1              # the last of their arrows seen to leave (archery.gd)
var felt := -1              # and of what they did to show how they feel (feelings.gd)

func setup(who,row,me:=""):
	point = row[0]
	rotation.y = -atan2(row[2].x,row[2].y)
	# Somebody's lucid is called "Thorn~Mara" (server/lucid.gd) and is shown as Thorn.
	var real: String = who.get_slice("~",0)
	dye(real)
	add_child(tag)
	name_tag = real
	if real!=who:
		# More than one can dream of the same friend: whose this is, unless it is one's own.
		var of: String = who.get_slice("~",1)
		name_tag = real+"’s lucid"+("" if me in ["",of] else ", with "+of)
		dreamt()
	tag.text = name_tag
	tag.position.y = 2.15
	tag.font_size = 38
	tag.pixel_size = .009
	tag.modulate = Color("ffe5ac" if real==who else "c6d6f5")
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.hide()
	tag.add_child(bar)
	bar.pixel_size = tag.pixel_size
	bar.offset.y = 33
	bar.billboard = tag.billboard
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar.hide()

# every: in every how many rounds of telling this one is told of (picture.gd).
# The further behind they are shown, so that there is always a next place to go to.
const ROUND := 3
const STRIDE := .45              # nobody gets further than this in a round
var loose := 9.0                 # ticks behind the last word of them, at most
var patience := 9.0

func receive(row,tick,every:=1):
	if samples.is_empty() or point.distance_to(row[0])>3*every:
		samples.clear()
		cursor = tick-5
		point = row[0]
	elif tick-samples.back()[0]>every*ROUND and samples.back()[1][0].distance_to(row[0])<STRIDE*every:
		# They stood there until now, or it would have been said.
		samples.append([tick-every*ROUND,samples.back()[1]])
	loose = maxf(loose,every*ROUND+6.0)
	patience = every*ROUND+6.0
	samples.append([tick,row])
	if samples.size()>10:
		samples.pop_front()

# In company of a few everybody is shown as well as can be. In a crowd that is for
# the nearest (shared.gd); the others glide on every step like them, but are posed
# every other step when they walk and every third when they don't, with their
# cloth in one piece, as villagers are (neighbors.gd). Those the camera doesn't see
# are not posed at all.
var lively := true
var turn := 0                    # so that they are not all posed on the same step
var owed := 0.0                  # time and ground since they were last posed
var walked := Vector2.ZERO
var heard = null                 # the last that was told of them, and
var shown_row = null             # what they are dressed by
const OFF_SCREEN := 5.0          # metres beyond the edge, for their shadows

# Every step says where they are, and every picture what they look like there, for as
# many steps as there were since the last one (coast.gd pose_everybody). A computer that
# falls behind takes several steps to a picture, and nobody sees the poses in between.
func animate(coast,dt):
	move(coast,dt)
	take_shape(coast,coast.camera.get_frustum(),get_viewport().get_mouse_position())

var newest = null                # what they were last told to be,
var late := 0.0                  # how many ticks ago,
var shown_turn := 0              # and the turn they were last looked at for a picture
var at_once := false
var away := 0.0                  # s until they are to be seen, when somebody else stands there still (passing.gd)

func move(coast,dt):
	var last: int = samples.back()[0]
	# Told of more often again: catch up little by little.
	loose = maxf(patience,loose-dt*15)
	cursor = clampf(cursor+dt*60,last-loose,last)
	while samples.size()>1 and samples[1][0]<=cursor:
		samples.pop_front()
	var row = samples[0][1]
	var before := point
	point = row[0]
	var elapsed: float = maxf(0,cursor-samples[0][0])
	if samples.size()>1:
		point = point.lerp(samples[1][1][0],elapsed/(samples[1][0]-samples[0][0]))
	var storey: int = row[26]
	var place: Vector2 = coast.doorway.seen(point) if coast.doorway else point
	visible = place.distance_to(coast.motion.point)<35 and coast.motion.map.connected(point,storey,coast.motion.point,coast.motion.storey)
	if coast.stream and coast.stream.hides(point):
		visible = false
	if away>0:
		away -= dt
		visible = false
	if not visible:
		felt = -1
		heard = null
		owed = 0.0
		walked = Vector2.ZERO
		return
	if not is_same(row,heard):
		heard = row
		if row.size()>=33:
			follow_shot(coast,row[32],storey)
		if row.size()>47:
			coast.feelings.heed(self,row[47],name_tag)
	walked += point-before
	owed += dt
	Soak.into(self,point,point!=before,dt)
	turn += 1
	newest = row
	late = elapsed
	if lively or not posed or point!=before or sunk>0 or turn%pace()==0:
		var spot := Vector3(point.x,coast.motion.map.height(point,storey),-point.y)
		if coast.sea and storey==0:
			var ground := spot.y
			spot.y += coast.sea.footing(point,ground)-coast.pool_view.depth(point)
			coast.sea.wade(self,point,ground)
		if coast.doorway:
			spot += coast.doorway.lift(point)
		spot.y -= sunk
		var jumped := position.distance_squared_to(spot)>2.25
		position = spot
		if jumped:
			reset_physics_interpolation()
			at_once = true

# How many steps there are from one pose to the next, for those farther off in a crowd.
func pace() -> int:
	return 2 if walked.length_squared()>1e-8 else 3

# view: the camera's frustum, and pointer the mouse, the same for everybody.
func take_shape(coast,view: Array,pointer: Vector2):
	if not visible or newest==null or turn==shown_turn:
		return
	var due := lively or not posed or at_once or turn/pace()!=shown_turn/pace()
	shown_turn = turn
	if not due or not lively and posed and not in_view(view):
		return
	var row = newest
	at_once = false
	posed = true
	if distant==lively:
		distant = not lively
		cast()
	if not is_same(row,shown_row):
		shown_row = row
		preload("res://prediction.gd").pose(state,row)
		appear(row)
	if holds_coal(row):
		warm_ember(coast.coal_heat(point))
	state.cooldown = maxf(0,row[5]-late/60)
	if row.size()>39:
		mud = Mud.fade(mud,row[39],owed)
		Mud.advance(self,mud)
	# Again when they have changed their clothes, which here is only once.
	if veil and Guise.Face.parts(skeleton).any(func(part): return part.material_overlay==null):
		overlay()
	if fallen and state.health>0:
		pose(Vector2.ZERO,0,state)
	pose(walked,owed,state)
	owed = 0.0
	walked = Vector2.ZERO
	if not streak and state.cooldown>state.interval*.65:
		streak = coast.streak.duplicate()
		add_child(streak)
	if streak:
		show_arc(streak,state)
	var screen = coast.camera.unproject_position(position+Vector3.UP)
	tag.visible = not coast.surveying and (selected or (bar.visible and point.distance_to(coast.motion.point)<8) or screen.distance_to(pointer)<44)

var posed := false

func in_view(view: Array) -> bool:
	for plane in view:
		if plane.distance_to(position)>OFF_SCREEN:
			return false
	return true

# In a crowd what they carry throws no shadow of its own, and neither does a beard:
# half of what there was to draw of somebody was that. Everything else does.
const SHADELESS := ["Sword","Beard","Mend"]
func cast():
	for part in SHADELESS:
		var piece = skeleton.get_node_or_null(part)
		if piece is GeometryInstance3D:
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if distant else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

# Whether what they have in their hand, if anything, is a coal that can be lit: a
# Traveller's, a Fighter's that has gone dark, or one on its way to being theirs. A
# Fighter's own ember never burns in full, so one that says nothing is no ember yet.
static func holds_coal(row) -> bool:
	return row.size()>=21 and (row[15]=="Traveller" or row[15]=="Fighter" and (row.size()<=40 or row[35] or row[40]>=1.0))

# As dress() has it.
static func clothes_of(row) -> Array:
	var out := [row[9],row[10]]
	if row.size()>=25:
		out.append_array(row.slice(21,25))
	if row.size()>43:
		out.append_array([false,row[43]])
	return out

# What they are told to look like, whenever there is something new to go by.
func appear(row):
	if row.size()>=21:
		if not holds_coal(row):
			warm_ember(float(not (row.size()>35 and row[35])),row[40] if row.size()>40 else 1.0)
		show_stone(row[16])
		from_water = row[13]
		var condition := ""
		if state.health<=0:
			condition = " · Can be raised" if state.fall==1 else " · Deep fall"
		tag.text = name_tag+" · "+row[15]+condition
		update_health_bar()
	if row.size()>43 and (row[25]!=body or row[41]!=geared):
		clothing = clothes_of(row)
		become(row[25],row[34],row[41],clothing)
		tag.position.y = 2.15*lerpf(stature(),1,.25)
		if distant:
			cast()
	elif row.size()>=26 and row[25]!=body:
		set_body(row[25])
		tag.position.y = 2.15*lerpf(stature(),1,.25)
	if row.size()>=34:
		arm("" if state.sheathed else Moves.Weapons.at(row[33]))
	if row.size()>=35 and row[34]!=guise:
		set_guise(row[34])
		if distant:
			cast()
	var outfit := clothes_of(row)
	if clothing!=outfit:
		clothing = outfit
		dress.callv(outfit)
		if distant:
			cast()
	if row.size()>=29:
		show_torch("Left" if row[27]=="torch" else "Right" if row[28]=="torch" else "",row[44] if row.size()>44 else 1.0)
	if row.size()>=37:
		moonlit(row[36])
	if row.size()>=46:
		borrow(row[45])
	if row.size()>=33:
		show_bow(row[29])
		bow_drawn = row[30]
		bow_loaded = row[31]>0
	if row.size()>=47:
		show_tool(Tools.at(row[46]))

# The server tells where an arrow left from, which way and how far it was sent.
# Where it goes from there is worked out here, as for one's own.
func follow_shot(coast,told: Array,storey: int):
	if told.is_empty() or told[0]==shot:
		return
	shot = told[0]
	var archery = coast.fight.archery
	if archery and storey==coast.motion.storey:
		archery.launch(archery.trace(coast.motion,told[1],told[2],told[3]),"%s %d" % [name_tag,shot])

# A quiet ring at the feet. Selection never steers, strikes or heals.
func set_selected(enabled: bool):
	selected = enabled
	if enabled and not ring:
		ring = MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = .5
		torus.outer_radius = .56
		torus.rings = 32
		torus.ring_segments = 4
		ring.mesh = torus
		ring.scale = Vector3(1,.06,1)
		ring.position.y = .03
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(1,.86,.52,.62)
		ring.material_override = material
		add_child(ring)
	if ring:
		ring.visible = enabled

func update_health_bar():
	bar.visible = state.health<state.vitality
	if not bar.visible:
		return
	const WIDTH := 114
	var next := ceili(WIDTH*state.health/state.vitality)
	if next==filled:
		return
	filled = next
	var strip := Image.create(WIDTH+4,14,false,Image.FORMAT_RGBA8)
	strip.fill(Color("261916"))
	if filled>0:
		strip.fill_rect(Rect2i(2,2,filled,10),Color("ed483c"))
		strip.fill_rect(Rect2i(2,2,filled,2),Color("ff8770"))
	if bar.texture:
		bar.texture.update(strip)
	else:
		bar.texture = ImageTexture.create_from_image(strip)
