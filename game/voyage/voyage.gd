extends Node3D

# The passage from the mainland (0.58): where every new traveller begins. They
# wake aboard the packet Marigold in a hooded cloak that hides who they are,
# find that out room by room, earn a dagger and a few glints, and step off at
# Pebblewick as themselves.
#
# It all happens on the player's own machine, in solo play and online alike:
# nobody else is aboard, so nobody else is in the way and the server runs
# nothing for it. The server is told how far they have come, as a bookmark, and
# at the end who they are; it checks that against the bodies there are and
# hands out the same dagger and the same pay to everyone (world.gd land).
#
# While this runs it stands in for the coast's map, creatures and prompts
# (coast.gd asks it first); disembarking puts them all back. How far someone has
# come is trip, the same four things as wardrobe.gd passage.

const Wardrobe = preload("res://wardrobe.gd")
const Content = preload("res://content.gd")
const Plan = preload("res://voyage/plan.gd")
const Ship = preload("res://voyage/ship.gd")
const Manners = preload("res://voyage/manners.gd")
const Parley = preload("res://voyage/parley.gd")
const Mirror = preload("res://voyage/mirror.gd")
const Guise = preload("res://guise.gd")
const Speech = preload("res://speech.gd")
const Motion = preload("res://motion.gd")
const Encounter = preload("res://encounter.gd")
const Traveler = preload("res://traveler.gd")
const Painted = preload("res://painted.gd")
const Services = preload("res://services.gd")
const Clock = preload("res://clock.gd")
const GOLD := Color("efcf92")
const PAPER := Color("fff1cc")

enum {WAKE,MESS,BARBER,CAPTAIN,RATS,REPORT,BUNK,PORT}

# Which doors are still shut at each stage. The gangway never simply opens:
# leaving is asked about.
const SHUT := [["mess","passage","barber","stair","stores"],["passage","barber","stair","stores"],["stair","stores"],["stores"],[],[],[],[]]
# Where someone finds themselves on coming back to it: place aboard.
const RESUME := [Vector2(-2.9,-17.2),Vector2(0,-10.4),Vector2(-1.6,1.9),Vector2(-.6,6.4),Vector2(.9,16.9),Vector2(.9,16.9),Vector2(0,-10.4),Vector2(-2.9,-17.2)]
# The hour at sea, by stage. The day goes by while they are down in the hold, so
# that they come up to the end of it (creator). In port it is the world's hour,
# whatever that is, and nobody aboard may promise one.
const HOURS := [7.4,7.9,8.8,10.0,11.2,18.9,20.4,0.0]
const LATE := 18.3           # with the last rat still to find
# Hours a second: on an ordinary stage, down in the hold, and at the rail.
const PACE := [.02,.25,.09]
# How long the captain and the traveller stand and look, and when she speaks.
const LOOKS := 17.0
const SPEAKS := [1.4,5.4,9.6,13.6]
const WEST := preload("res://daylight.gd").SETS+180.0  # where the camera turns to see it
# Metres shown below, and out on deck where there is something to see.
const COSY := 14.0
const OPEN := 18.0
# The mess at breakfast: where each stands, what they look at when nothing is
# going on (a person, or a place), and what they have in hand.
const TABLE := {
	"human": [Vector2(-2.75,-5.20),"elf","mug"],
	"elf": [Vector2(-2.75,-3.20),"human",""],
	"dwarf": [Vector2(2.75,-5.20),"zo","mug"],
	"zo": [Vector2(2.80,-3.05),"dwarf",""],
	"halfling": [Vector2(3.90,.55),"thoom","bread"],
	"thoom": [Vector2(2.05,.75),"halfling","mug"],
	"fen": [Vector2(-3.90,.95),Vector2(-.5,-3.2),"bread"],
}
const CHAIR := Vector2(3.9,7.15)
const WHEEL := Vector2(.0,-15.27)
const BEDSIDE := Vector2(-3.2,-18.2)
const REACH := 1.95          # how near you speak to somebody
const LEASH := 3.0           # and how much further off they still hear you
const SOLID := .50
# All down the hold, so that clearing it means crossing it.
const RATS_AT := [Vector2(1.0,6.0),Vector2(-2.6,2.4),Vector2(3.8,-1.6),Vector2(-3.8,-5.0),Vector2(2.8,-8.0),Vector2(-1.0,12.6),
	Vector2(-2.2,5.0),Vector2(.4,-4.6),Vector2(-2.4,-7.6),Vector2(2.6,2.4),Vector2(.2,9.0),Vector2(-3.8,8.8)]
const KNOTS := 2.4           # metres of water a second going by

# What was here before the ship, to be put back.
var coast
var home_motion
var home_fight
var home_zoom := 18.0

var says: Dictionary = Content.data("voyage")
var trip := {}
var plan: Plan
var ship: Ship
var motion: Motion
var fight: Encounter
var hour := 7.4
var clock := 0.0
var people := {}             # id -> {actor, at (aboard), storey, faces, manners}
var rats := {}               # place -> model
var stable := []
var parley := Parley.new()
var mirror := Mirror.new()
var first_look := false      # the mirror they sit down at as the hood comes off
var screen := CanvasLayer.new()
var veil := ColorRect.new()
var dream := Control.new()
var painting := TextureRect.new()   # of her, under way at night
var dreamt := VBoxContainer.new()   # and what is heard through it
var banner := Label.new()
var whisper := Label.new()   # what a shut door has to say
var bubbles := {}
var busy := false            # behind the curtain: nothing can be done
var speaking := ""           # who the window is about
var weighing := ""           # the people they are about to say they are
var reviewed := false
var cloaked := false         # back in the cloak after the barber
var next_words := 2.5
var turn := 0
var hushed := 0.0
var nudged := ""
var nap: Tween              # the sleep, while it lasts
var ended := false           # ashore: the ship is only scenery now
var greeted := false         # by the wind, the first time up
var looking := -1.0          # seconds into the sunset, or not at one
var given := COSY            # the zoom we chose, until they choose their own
var creaks := 6.0

func stage() -> int:
	return trip.stage

func revealed() -> bool:
	return trip.stage>=CAPTAIN

# Health and Balance are worth showing while there are rats about.
func armed() -> bool:
	return trip.stage>=RATS and trip.stage<=REPORT

func ported() -> bool:
	return trip.stage==PORT

# Whether the hood is up: all the way to the barber's chair, and again whenever
# they take the cloak back out of the closet to be somebody else.
func hooded() -> bool:
	return not revealed() or cloaked

func body() -> String:
	return Wardrobe.HOODED if hooded() else Wardrobe.choice(trip)

# ---------------------------------------------------------------- aboard

func begin(owner_coast,at: Dictionary):
	coast = owner_coast
	trip = at
	name = "Voyage"
	home_motion = coast.motion
	home_fight = coast.fight
	home_zoom = coast.zoom
	for place in coast.creatures.keys():
		coast.put_away(place)
	plan = Plan.new(Plan.IN_PORT if ported() else Plan.AT_SEA)
	motion = Motion.new()
	motion.map = plan
	motion.passes = {}
	fight = Encounter.new(motion,false)
	# No bow aboard, and no rod: whoever sails again puts theirs away.
	home_fight.player.tool = ""
	coast.hero.show_tool("")
	fight.archery = preload("res://archery.gd").new()
	if home_fight.archery:
		home_fight.archery.take_up(false)
		coast.hero.show_bow(false)
		coast.sights.lines.clear_surfaces()
	fight.defeated.connect(func(_kind,_at): caught())
	fight.player.facing = Vector2(0,1)
	coast.motion = motion
	coast.fight = fight
	coast.hud.fight = fight
	given = minf(coast.zoom,COSY)
	coast.zoom = given
	ship = Ship.new()
	add_child(ship)
	ship.build(plan)
	ship.set_way(0.0 if ported() else 1.0)
	ship.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hour = port_hour() if ported() else due()
	if coast.skies:
		coast.skies.calm()
	build_screen()
	motion.point = plan.place(RESUME[trip.stage])
	motion.storey = Plan.BELOW
	bar_doors(true)
	muster()
	show_self()
	coast.stream.update(motion.point)
	for thing in [coast.hint,coast.info,coast.bar]:
		thing.hide()
	coast.dock.fit()
	coast.dock.show()
	coast.waymark.hide()
	coast.hero.show()
	coast.hero.pose(Vector2.ZERO,0,fight.player)
	present(Vector2.ZERO,0.0)
	coast.hero.rotation.y = 0

func bar_doors(at_once:=false):
	plan.shut_only(SHUT[trip.stage]+["gangway"])
	for id in ship.doors:
		ship.open_door(id,false,at_once)
	for id in ship.barred:
		ship.open_door(id,not plan.shut.has(id))

# Everyone else aboard. They are who the traveller would be: the seven peoples,
# as a man or a woman, by what was seen in the washroom glass.
func muster():
	if trip.sex:
		for id in Wardrobe.PEOPLES:
			var spot: Array = TABLE[id]
			var body_: String = id+"_"+trip.sex
			if people.has(id) and people[id].body==body_:
				continue
			if people.has(id):
				people[id].actor.queue_free()
			place_person(id,says.people[id].look[trip.sex],spot[0],Plan.BELOW,spot[1],spot[2])
	if not people.has("barber"):
		place_person("barber",says.barber.look,CHAIR,Plan.BELOW,Vector2(3.4,4.6),"")
		place_person("captain",says.captain.look,WHEEL,Plan.ABOVE,Vector2(0,4),"")
	motion.bodies = []

func place_person(id: String,look: Dictionary,at: Vector2,storey: int,faces,holding: String):
	var actor := Traveler.new()
	var body_: String = look.body
	actor.play(look)
	add_child(actor)
	var manners := Manners.new()
	manners.time = hash(id)%100*.13
	manners.every = 6.0+hash(id)%5
	manners.give(actor,holding,Painted.CAST[body_].hand)
	actor.acting = manners
	if holding:
		actor.hold("Moonstone",true,true)
		actor.skeleton.get_node("Moonstone").hide()
	var p := plan.place(at)
	actor.position = Vector3(p.x,plan.height(p,storey),-p.y)
	actor.time = manners.time
	people[id] = {"actor":actor,"at":at,"storey":storey,"faces":faces,"manners":manners,"body":body_,"state":preload("res://player.gd").new()}
	var way := heading_of(id)
	actor.rotation.y = -atan2(way.x,way.y)

# Which way somebody faces with nobody bothering them.
func heading_of(id: String) -> Vector2:
	var faces = people[id].faces
	var to: Vector2 = TABLE[faces][0] if faces is String else faces
	return people[id].at.direction_to(to)

# Who they are shows in their own clothes, as it will ashore. Somebody sent round again
# who showed their people's outfit still does.
func in_clothes(actor):
	if not actor.is_node_ready():
		# Only once there is a figure to put them on.
		actor.ready.connect(in_clothes.bind(actor),CONNECT_ONE_SHOT)
		return
	var own: bool = coast.book.geared or not coast.paid_off()
	var w: Dictionary = coast.book.worn
	actor.wear_gear(own and actor.painted!=Wardrobe.HOODED)
	actor.dress(w.Mantle if own else "",w.Head if own else "",w.Shirt,w.Pants,w.Boots)

func show_self():
	var hero = coast.hero
	hero.set_body(body())
	hero.set_guise([] if hooded() else trip.guise)
	hero.arm("Dagger" if trip.stage>=RATS else "")
	take_after(trip.people)
	hero.show_torch("")
	hero.show_stone(false)
	in_clothes(hero)
	if hero.hood_cloth:
		hero.raise_hood(body()==Wardrobe.HOODED)
	ship.hang_cloak(not hooded())
	coast.hud.visible = armed() and not coast.surveying

# They fight in the hold as whoever they have said they are (0.82), so that a
# Knott finds out here what a Knott is.
func take_after(people_: String):
	var p = fight.player
	var had: float = p.vitality
	if coast.births() and people_:
		Wardrobe.Training.apply(p,"Traveller",{"Endurance":0,"Poise":0},Wardrobe.Training.PEOPLES.born[people_])
	Wardrobe.Weapons.apply(p,Wardrobe.Weapons.FIRST)
	if p.vitality!=had:
		p.health = p.vitality
		p.balance = p.capacity

# ---------------------------------------------------------------- the story

# On to the next part of it, never back.
func reach_stage(next: int):
	if next<=trip.stage:
		return
	trip.stage = next
	bar_doors()
	show_self()
	keep()

# Written down: in the solo save, or as a bookmark with the server.
func keep():
	coast.passage_changed(trip)

# Whichever washroom they use is who they are, as often as they like until they
# go ashore (creator).
func wash(sex: String):
	become(sex,trip.people)
	muster()
	if trip.stage==WAKE:
		reach_stage(MESS)
	else:
		show_self()
		keep()

# Whatever colours still mean the same on who they are now come along.
func become(sex: String,people_: String):
	var before := Wardrobe.choice(trip)
	trip.sex = sex
	trip.people = people_
	trip.guise = Guise.carry(before,Wardrobe.choice(trip),trip.guise)

func settle_on(people_: String):
	become(trip.sex,people_)
	if trip.stage==MESS:
		reach_stage(BARBER)
	elif revealed():
		# The hood comes down on somebody new.
		curtain(func():
			cloaked = false
			show_self())
		keep()
	else:
		keep()

# In and out of the closet. Under the hood they are nobody again, and anybody in
# the mess may guess.
func wear(on: bool):
	if not revealed() or cloaked==on:
		return
	cloaked = on
	show_self()

func caught():
	if trip.stage!=RATS:
		return
	trip.rats = mini(trip.rats+1,says.rats)
	if trip.rats>=says.rats:
		reach_stage(REPORT)
	else:
		keep()

func release_rats():
	for i in range(trip.rats,says.rats):
		# The first few only run. One or two will turn and nip, if cornered.
		var kind: Dictionary = Encounter.FORMS["barn_rat" if i%3==2 else "rat"].duplicate()
		kind.respawn = 1e9
		# Fat ones, and pale enough to see against the planks.
		kind.scale *= 1.3
		kind.tint = ["efe6d8","dccdb6","e6ddd0"][i%3]
		var at := plan.place(RATS_AT[i%RATS_AT.size()])
		fight.add(Encounter.Creature.new(kind,at))

# Rats keep to the hold, whatever chases them: never up the stair.
func pen_rats():
	for s in fight.actors:
		var q := plan.local(s.point)
		if s.health>0 and Plan.HATCH.has_point(q):
			s.point = plan.place(Vector2(q.x,Plan.HATCH.position.y-.05))

func show_rats(dt: float):
	for s in fight.actors:
		var model = rats.get(s.place)
		if not model:
			model = preload("res://beast.gd").new()
			add_child(model)
			rats[s.place] = model
		model.show_state(s,self,dt)
		model.visible = model.visible and motion.storey==Plan.HOLD

# The floor under a rat, as landscape.gd would say it (beast.gd show_state).
func at(x: float,n: float,y:=0.0) -> Vector3:
	return Vector3(x,Plan.BILGE+.01+y,-n)

# Nobody is lost to a rat: they come round at the top of the stair.
func come_round():
	curtain(func():
		fight.player.health = fight.player.vitality
		fight.player.balance = fight.player.capacity
		fight.player.lain = 0.0
		fight.engaged = null
		put_at(RESUME[RATS],Plan.BELOW)
		coast.hero.pose(Vector2.ZERO,0,fight.player)
		fight.log_event("You sit down for a moment. Then you get up again."))

func put_at(q: Vector2,storey: int):
	motion.velocity = Vector2.ZERO
	motion.storey = storey
	motion.point = plan.place(q)

# Down in the bunk at sea, up again alongside the pier.
func sleep():
	coast.stop()
	busy = true
	parley.hide()
	speaking = ""
	var lines := []
	for line in says.sleep:
		var last: bool = line==says.sleep.back()
		var label := Label.new()
		label.text = line
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",34 if last else 22)
		label.add_theme_color_override("font_color",GOLD if last else PAPER)
		label.add_theme_color_override("font_outline_color",Color("0a1a22b0"))
		label.add_theme_constant_override("outline_size",6)
		label.modulate.a = 0
		dreamt.add_child(label)
		lines.append(label)
	dream.modulate.a = 0
	dream.show()
	nap = create_tween()
	var tween := nap
	tween.tween_property(veil,"color:a",1.0,.9)
	tween.tween_callback(berth)
	tween.tween_callback(drift)
	tween.tween_property(dream,"modulate:a",1.0,1.4)
	tween.tween_interval(.8)
	for label in lines:
		tween.tween_property(label,"modulate:a",1.0,.8)
		tween.tween_interval(1.0)
	tween.tween_interval(.6)
	tween.tween_property(dream,"modulate:a",0.0,.9)
	tween.tween_callback(func():
		dream.hide()
		for label in lines:
			label.queue_free()
		busy = false)
	tween.tween_property(veil,"color:a",0.0,1.3)

# Very slowly nearer to the land while they sleep. The sea under her keel stays
# where it is, so that she never comes down into the words.
func drift():
	painting.pivot_offset = painting.size*Vector2(.62,.80)
	painting.scale = Vector2.ONE
	painting.create_tween().tween_property(painting,"scale",Vector2.ONE*1.06,13.0)

# Alongside, while nobody is looking. The town's tiles load here.
func berth():
	reach_stage(PORT)
	plan.moor(Plan.IN_PORT)
	plan.shut = {}
	bar_doors(true)
	ship.place(plan)
	ship.set_way(0.0)
	for id in people:
		var who: Dictionary = people[id]
		var p := plan.place(who.at)
		who.actor.position = Vector3(p.x,plan.height(p,who.storey),-p.y)
		who.actor.reset_physics_interpolation()
	fight.clear()
	for place in rats:
		rats[place].queue_free()
	rats.clear()
	for id in bubbles:
		bubbles[id].queue_free()
	bubbles.clear()
	put_at(RESUME[PORT],Plan.BELOW)
	hour = port_hour()
	coast.stream.update(motion.point)
	cloaked = false
	show_self()
	present(Vector2.ZERO,0.0)

# The world's weather, from the pier on. Online the server tells it.
var _since := 1.0
func weather_ashore(dt: float):
	if not coast.skies:
		return
	_since += dt
	if _since>=1.0 and not coast.net:
		_since = 0.0
		coast.weather.follow(coast.clock)
	coast.skies.advance(dt,ship.closed)
	coast.lamps.rain = coast.skies.fall*(1.0-coast.skies.white)*coast.skies.open

# Online the server says it (shared.gd), and the coast's clock keeps it.
func port_hour() -> float:
	return coast.clock.hour

# What hour it ought to be by now, at sea.
func due() -> float:
	return lerpf(HOURS[RATS],LATE,trip.rats/float(says.rats)) if trip.stage==RATS else HOURS[trip.stage]

# Black for a moment, while something is changed that should not be watched.
func curtain(change: Callable):
	coast.stop()
	busy = true
	var tween := create_tween()
	tween.tween_property(veil,"color:a",1.0,.32)
	tween.tween_callback(change)
	tween.tween_interval(.18)
	tween.tween_callback(func(): busy = false)
	tween.tween_property(veil,"color:a",0.0,.5)

func go_ashore():
	parley.hide()
	speaking = ""
	coast.stop()
	busy = true
	var tween := create_tween()
	tween.tween_property(veil,"color:a",1.0,.6)
	tween.tween_callback(func(): coast.land_as(Wardrobe.choice(trip),trip.guise))

# The server could not be asked just now. Nothing has been settled.
func stay():
	busy = false
	create_tween().tween_property(veil,"color:a",0.0,.5)
	tell(says.gangway.wait)

# Ashore. Everything is as it was before there was a ship, except that she lies
# at the pier until they have gone some way off.
func put_back():
	ended = true
	if nap:
		nap.kill()
	busy = false
	coast.motion = home_motion
	coast.fight = home_fight
	coast.hud.fight = home_fight
	coast.zoom = maxf(home_zoom,16.0)
	coast.sea.drift = 0.0
	coast.camera.rotation.z = 0
	looking = -1.0
	coast.swing = 0.0
	coast.vista.invited = 0.0
	coast.light.housed = 0.0
	for id in people:
		if people[id].storey!=Plan.ABOVE:
			people[id].actor.queue_free()
	for model in rats.values():
		model.queue_free()
	for thing in [parley,mirror,banner,whisper,dream]:
		thing.queue_free()
	for id in bubbles:
		bubbles[id].queue_free()
	bubbles.clear()
	coast.action.hide()
	coast.system.hide()
	coast.dev.hide()
	coast.dock.fit()
	coast.waymark.show()
	if ported():
		ship.show_from(Plan.ASHORE+Vector2(400,0),Plan.DECK,Plan.ABOVE,0.0,0.0)
	else:
		ship.queue_free()
		ship = null
	var tween := create_tween()
	tween.tween_interval(.25)
	tween.tween_property(veil,"color:a",0.0,1.1)
	tween.tween_callback(func(): screen.queue_free())

# ---------------------------------------------------------------- each step

func step(dt: float):
	if ended:
		return
	var size := get_viewport().get_visible_rect().size
	advance(coast.screen_heading(coast.pointer()-size*.5,size.y),dt)

func advance(heading: Vector2,dt: float):
	clock += dt
	var before: Vector2 = motion.point
	var free: bool = not busy
	var floor_: int = motion.storey
	fight.roster.hour = hour
	if trip.stage==RATS and fight.actors.is_empty():
		release_rats()
	stand_about()
	fight.step(heading if free else Vector2.ZERO,coast.following and free,dt)
	pen_rats()
	if fight.player.health<=0 and free and fight.player.lain>1.6:
		come_round()
	if ported():
		hour = port_hour()
	elif floor_==Plan.HOLD and motion.storey!=floor_:
		# Nobody saw it go, so it has gone.
		hour = maxf(hour,due())
	else:
		hour = move_toward(hour,due(),dt*PACE[1 if floor_==Plan.HOLD else 2 if trip.stage==BUNK else 0])
	look_out(dt)
	watch(dt)
	present(motion.point-before,dt)

# The bodies in the way are those on the traveller's own floor.
func stand_about():
	motion.bodies.clear()
	for id in people:
		if people[id].storey==motion.storey:
			var p := plan.place(people[id].at)
			motion.bodies.append(Vector3(p.x,p.y,SOLID))

func room() -> String:
	return plan.room(motion.point,motion.storey)

# Before bed the captain has them look at the end of the day (creator). It ends by
# itself, or as soon as they have seen enough. Nothing is written down for it:
# whoever leaves in the middle has only missed the view.
func watch_sunset():
	close()
	coast.stop()
	looking = 0.0
	busy = true

func look_out(dt: float):
	if looking<0:
		return
	var before := looking
	looking += dt
	var way := Vector2.from_angle(deg_to_rad(90.0+WEST))
	fight.player.facing = fight.player.facing.slerp(way,1.0-exp(-dt*2.5))
	for i in SPEAKS.size():
		if before<SPEAKS[i] and looking>=SPEAKS[i]:
			say("captain",says.captain.sunset[i])
	if looking>=LOOKS:
		look_away()

func look_away():
	looking = -1.0
	busy = false
	if bubbles.has("captain") and trip.stage==BUNK:
		bubbles.captain.remaining = minf(bubbles.captain.remaining,2.0)

# What the ship does about where they are.
func watch(dt: float):
	if parley.visible and speaking and not near(speaking,LEASH if people.has(speaking) else .8):
		close()
	if ported() and not reviewed and not busy and not engaged() and room()=="lobby":
		coast.stop()
		reviewed = true
		talk("review")
	# A shut door says why, once each time you come up to it.
	hushed = maxf(0,hushed-dt)
	var at_door := ""
	for id in plan.shut:
		if beside(id) and (id!="gangway" or not ported()):
			at_door = id
	if at_door and at_door!=nudged and not busy:
		tell(says.gangway.early if at_door=="gangway" else says.doors.get(at_door,""))
	# And the washrooms say whose they are.
	for id in Plan.WASHROOMS:
		if room()=="lobby" and beside(id):
			at_door = id
			if id!=nudged and not busy:
				tell(says.washroom[id])
	nudged = at_door
	whisper.modulate.a = minf(1,hushed*2)
	whisper.visible = hushed>0 and not engaged()
	for id in ship.doors:
		if id!="gangway":
			ship.open_door(id,not plan.shut.has(id) and opened_by(id))
	# The first of the open sea, once they have a face to feel it on.
	if trip.stage==CAPTAIN and not greeted and motion.storey==Plan.ABOVE and ship.closed<.5:
		greeted = true
		tell(says.deck)
	chatter(dt)

func beside(id: String) -> bool:
	return motion.storey==(Plan.ABOVE if id=="gangway" else Plan.BELOW) and plan.beside(motion.point,id,1.25)

func opened_by(id: String) -> bool:
	return motion.storey==Plan.BELOW and plan.beside(motion.point,id,2.0)

# Somebody, or something, has their attention.
func engaged() -> bool:
	return parley.visible or mirror.visible

func tell(line: String):
	whisper.text = line
	hushed = clampf(line.length()*.07,3,7)

# Breakfast talk, and what they make of the stranger in the hood.
func chatter(dt: float):
	if room()!="mess" or engaged() or busy or trip.sex=="":
		return
	next_words -= dt
	if next_words>0:
		return
	next_words = 4.6
	var list: Array = Wardrobe.PEOPLES
	for i in list.size()*2:
		var id: String = list[(turn+i)%list.size()]
		var line: int = (turn+i)/list.size()%2
		turn += i+3
		# Once the hood is down there is nothing left to guess, only to remark on.
		say(id,says.people[id].talk[line] if line or hooded() else remark(says.people[id]))
		return

# What somebody makes of how tall they turned out to be, against the cloak.
func remark(who: Dictionary) -> String:
	return who.jokes[says.people[trip.people].build]

func say(id: String,line: String):
	if not bubbles.has(id):
		var bubble := Speech.new()
		screen.add_child(bubble)
		screen.move_child(bubble,0)
		var edge := StyleBoxFlat.new()
		edge.bg_color = Color("1a2a22d8")
		edge.set_corner_radius_all(6)
		edge.content_margin_left = 12
		edge.content_margin_right = 12
		edge.content_margin_top = 5
		edge.content_margin_bottom = 6
		bubble.add_theme_stylebox_override("normal",edge)
		bubble.add_theme_color_override("font_color",Color("e9dfc4"))
		bubble.add_theme_font_size_override("font_size",16)
		bubble.tail.color = Color("1a2a22d8")
		bubbles[id] = bubble
	bubbles[id].speak(line)

func present(travel: Vector2,dt: float):
	var hero = coast.hero
	var floor_ := plan.height(motion.point,motion.storey)
	var spot := Vector3(motion.point.x,floor_,-motion.point.y)
	var jumped: bool = hero.position.distance_squared_to(spot)>2.25
	hero.position = spot
	if jumped:
		hero.reset_physics_interpolation()
	hero.pose(travel,dt,fight.player)
	hero.show_arc(coast.streak,fight.player)
	ship.show_from(motion.point,floor_,motion.storey,Clock.dark(hour),dt)
	show_people(dt)
	coast.blows.advance(dt)
	show_rats(dt)
	coast.neighbors.animate(motion.point,dt)
	if ported() and coast.folk and coast.folk.active and not coast.net:
		coast.folk.step(dt,hour,[],{})
		coast.folk.said.clear()
	coast.hud.queue_redraw()
	var word := prompt()
	coast.action.visible = word!="" and not engaged() and not busy and not coast.surveying
	coast.action.text = "E    "+word
	banner.text = "Aboard the %s\n%s" % [says.ship,errand()]
	banner.visible = not coast.surveying and not engaged() and not busy and not coast.system.visible and not coast.dev.visible
	coast.info.visible = coast.debug
	if coast.debug:
		var at := plan.local(motion.point)
		coast.info.position.y = 112
		coast.info.text = "%s    Aboard %.1f, %.1f    %s    Zoom %.1f    %05.2f h" % [coast.display.reading(),at.x,at.y,room(),coast.zoom,hour]
	coast.place_camera(hero.position)

func errand() -> String:
	var line: String = says.steps[Wardrobe.STAGES[trip.stage]]
	if cloaked:
		return says.steps.cloaked
	return line+("   %d of %d" % [trip.rats,says.rats] if trip.stage==RATS else "")

# They look up when you come near, and bend to see under the hood when you
# stop to talk.
func show_people(dt: float):
	var here := plan.local(motion.point)
	for id in people:
		var who: Dictionary = people[id]
		var actor = who.actor
		actor.visible = who.storey==motion.storey
		if not actor.visible:
			continue
		var m: Manners = who.manners
		var away: float = here.distance_to(who.at)
		var talking: bool = speaking==id and engaged()
		var curious: bool = away<(4.2 if id in ["captain","barber"] else 3.4)
		var face: Vector2 = heading_of(id)
		if looking>=0 and id=="captain":
			who.state.facing = Vector2.from_angle(deg_to_rad(90.0+WEST))
			m.gaze = actor.position+Vector3(who.state.facing.x*60,4,-who.state.facing.y*60)
			m.lean = 0.0
			actor.pose(Vector2.ZERO,dt,who.state)
			continue
		if talking or (curious and id in ["captain","barber"]):
			face = who.at.direction_to(here)
		who.state.facing = face
		if talking or curious:
			var eyes: float = 1.52*coast.hero.stature()
			m.gaze = coast.hero.position+Vector3.UP*eyes
		elif who.faces is String:
			var other: Dictionary = people[who.faces]
			m.gaze = other.actor.position+Vector3.UP*1.55*other.actor.stature()
		else:
			m.gaze = null
		m.lean = (.20 if hooded() and id in Wardrobe.PEOPLES else .06) if talking else 0.0
		actor.pose(Vector2.ZERO,dt,who.state)

# ---------------------------------------------------------------- each frame

# Scenery until they are well away.
func _process(dt: float):
	if not ended:
		return
	if ship==null or home_motion.point.distance_to(Plan.ASHORE)>95:
		if not is_instance_valid(screen):
			queue_free()
		return
	ship.show_from(Plan.ASHORE+Vector2(400,0),Plan.DECK,Plan.ABOVE,Clock.dark(coast.clock.hour),dt)

func frame(dt: float):
	coast.light.moon = coast.clock.moon
	coast.light.shelter = 0.0
	coast.light.housed = ship.closed*.8
	coast.lamps.shelter = 0.0
	coast.lamps.housed = 0.0
	coast.lamps.house = null
	coast.go_under(false)
	coast.light.advance(hour,dt)
	coast.lamps.gloom = coast.light.now.get("gloom",0.0)
	coast.lamps.advance(hour,coast.hero.position,dt)
	if ported():
		# Grass and birds ask the ground ashore, not the deck.
		coast.motion = home_motion
		weather_ashore(dt)
		coast.meadow.advance(motion.point,coast.hero.get_global_transform_interpolated().origin)
		coast.ambient.advance(motion.point,hour,dt)
		coast.motion = motion
	else:
		coast.sea.drift += KNOTS*dt
	coast.sea.advance(hour,dt)
	ship.glaze(coast.light.now.haze,Clock.dark(hour))
	make_room(dt)
	coast.vista.update(motion.point,dt)
	coast.place_camera(coast.hero.get_global_transform_interpolated().origin)
	if not ported():
		# The least of a roll. Below, where there is no water to see, a little
		# more, with the light sliding about and her timbers working: it is how
		# they know they are at sea.
		var roll := sin(clock*.62)
		coast.camera.rotation.z = lerpf(.0055,.0090,ship.closed)*roll
		ship.lean = .035*roll
		creaks -= dt
		if creaks<=0:
			creaks = randf_range(6.0,14.0)
			if ship.closed>.5 and coast.has_node("Soundscape"):
				var away := Vector2.from_angle(randf()*TAU)*4.0
				coast.get_node("Soundscape").play("town_creak",coast.hero.position+Vector3(away.x,2.0,away.y))
	else:
		ship.lean = 0.0
	var occupied := []
	for id in bubbles.keys():
		bubbles[id].remaining -= dt
		if bubbles[id].remaining<=0:
			bubbles[id].queue_free()
			bubbles.erase(id)
			continue
		bubbles[id].follow(people[id].actor if not parley.visible else null,coast.camera,occupied)

# On deck the camera stands back and lets the sea in, and comes close again below,
# unless they have set it themselves. At the rail it turns to the sun.
func make_room(dt: float):
	if is_equal_approx(coast.zoom,given):
		given = lerpf(given,OPEN if motion.storey==Plan.ABOVE and ship.closed<.6 else minf(COSY,home_zoom),1.0-exp(-dt*.9))
		coast.zoom = given
	else:
		given = -1.0
	coast.vista.invited = 1.0 if looking>=0 else 0.0
	var turn_: float = WEST-coast.VIEWS[coast.view_index] if looking>=0 else 0.0
	coast.swing = lerpf(coast.swing,turn_,1.0-exp(-dt*1.4))
	if absf(coast.swing-turn_)<.01:
		coast.swing = turn_

# ---------------------------------------------------------------- what is at hand

func near(id: String,extra:=0.0) -> bool:
	match id:
		"men", "women": return room()==id and plan.local(motion.point).distance_to(Plan.basin(id))<1.35+extra
		"closet": return room()=="cabin" and plan.local(motion.point).distance_to(Plan.CLOSET.get_center())<1.6+extra
		"bunk": return room()=="cabin" and plan.local(motion.point).distance_to(BEDSIDE)<1.45+extra
		"gangway": return motion.storey==Plan.ABOVE and plan.beside(motion.point,"gangway",1.7+extra)
		"review": return room() in ["lobby","cabin","men","women"]
	return people.has(id) and people[id].storey==motion.storey and plan.local(motion.point).distance_to(people[id].at)<REACH+extra

# The one thing E would do here.
func at_hand() -> String:
	if fight.player.health<=0 or (trip.stage==RATS and room()=="stores"):
		return ""
	for id in Plan.WASHROOMS:
		if near(id):
			return id
	if near("closet"):
		return "closet"
	if near("bunk") and trip.stage==BUNK:
		return "bunk"
	if near("gangway") and ported():
		return "gangway"
	var best := REACH
	var found := ""
	for id in people:
		if near(id) and plan.local(motion.point).distance_to(people[id].at)<best:
			# Not through a wall.
			if id in Wardrobe.PEOPLES and room()!="mess" or id=="barber" and room()!="barber":
				continue
			best = plan.local(motion.point).distance_to(people[id].at)
			found = id
	return found

# Whoever was clicked on, near enough to speak to, though another may be nearer.
func clicked(where: Vector2) -> String:
	if not people.has(at_hand()):
		return ""
	var best: float = get_viewport().get_visible_rect().size.y*.85/coast.zoom
	var found := ""
	for id in people:
		if not near(id,.4) or not people[id].actor.visible:
			continue
		var off: float = coast.camera.unproject_position(people[id].actor.position+Vector3.UP).distance_to(where)
		if off<best:
			best = off
			found = id
	return found

func prompt() -> String:
	var id := at_hand()
	match id:
		"": return ""
		"men", "women": return "Look in the glass" if trip.sex==Plan.WASHROOMS[id] else "Freshen up"
		"closet": return "Look in the closet" if not revealed() else "Hang the cloak up" if cloaked else "Put your cloak back on"
		"bunk": return "Go to sleep"
		"gangway": return "Go ashore"
	return "Speak to "+named(id)

func named(id: String) -> String:
	return says[id].name if says.has(id) else says.people[id].name

func interact():
	if looking>=0 and not ended:
		look_away()
		return
	if busy or ended:
		return
	if mirror.visible:
		mirror.close()
		return
	if parley.visible:
		close()
		return
	var id := at_hand()
	if id:
		talk(id)

func close():
	parley.hide()
	speaking = ""
	weighing = ""

# ---------------------------------------------------------------- talk

static func row(key: String,label: String,art:="speak",aside:="",vow:=false) -> Dictionary:
	return {"key":key,"label":label,"art":art,"aside":aside,"vow":vow}

# What they can be asked, and the answers. Nobody asks when she lands once she has.
func questions(d: Dictionary) -> Dictionary:
	return d.get("asks_in_port" if ported() else "asks_at_sea",{}).merged(d.get("asks",{}))

func asks(d: Dictionary) -> Array:
	return questions(d).keys().map(func(q): return row("ask "+q,q))

# Someone, or something, has their attention. text is what has just been said.
func talk(id: String,text:=""):
	speaking = id
	coast.system.hide()
	coast.dev.hide()
	for speaker in bubbles:
		bubbles[speaker].remaining = 0.0
	match id:
		"men", "women": at_the_glass(id,text)
		"closet": at_the_closet()
		"bunk": at_the_bunk()
		"gangway": at_the_gangway()
		"review": in_the_mirror(text)
		"barber": with_barber(text)
		"captain": with_captain(text)
		_: with_one_of(id,text)

func show_page(id: String,title: String,under: String,text: String,rows: Array,leave: String,figure: Callable,likeness: String,warning:=""):
	parley.open({"id":id,"title":title,"under":under,"text":text,"rows":rows,"leave":leave,"figure":figure,"likeness":likeness,"warning":warning})

func own_face(actor):
	actor.set_body(body())
	if actor.painted==Wardrobe.HOODED:
		actor.hood_up = true
	else:
		actor.set_guise(trip.guise)
		in_clothes(actor)

# Which picture that is: a new one whenever they look any different.
func likeness() -> String:
	return "self "+body()+str(trip.guise)

# Which washroom it is says the rest. The other one is always next door.
func at_the_glass(id: String,text: String):
	var d: Dictionary = says.washroom
	var mine: bool = trip.sex==Plan.WASHROOMS[id]
	var rows := [] if mine else [row("wash",d.wash,"character")]
	show_page(id,d[id],"",text if text else d.again if mine else d.other if trip.sex else d.hello,rows,d.leave,own_face,likeness())

func at_the_closet():
	var d: Dictionary = says.closet
	var rows := [] if not revealed() else [row("hang",d.hang,"character")] if cloaked else [row("wear",d.wear,"character")]
	show_page("closet",d.title,"",d.empty if not revealed() else d.worn if cloaked else d.hello,rows,d.leave,own_face,likeness())

func at_the_bunk():
	var d: Dictionary = says.bunk
	show_page("bunk",d.title,"",d.hello,[row("sleep",d.sleep,"leave")],d.stay,own_face,likeness())

func who_am_i() -> String:
	var title: String = Content.names().peoples[Wardrobe.choice(trip)]
	return ("an " if title[0].to_lower() in "aeiou" else "a ")+title

func in_the_mirror(text: String):
	var d: Dictionary = says.review
	var rows := [row("yes",d.yes,"character"),row("change",d.change,"ledger")] if not text else []
	show_page("review",d.title,upper(who_am_i()),text if text else d.hello,rows,"Go on",own_face,likeness())

static func upper(line: String) -> String:
	return line.left(1).to_upper()+line.substr(1)

func at_the_gangway():
	var d: Dictionary = says.gangway
	# The cloak stays with the ship: it is who they are underneath that lands.
	show_page("gangway",d.title,upper(who_am_i()),d.hello,[row("yes",d.yes.replace("<who>",who_am_i()),"character","",true)],d.no,
		func(a):
			a.set_body(Wardrobe.choice(trip))
			a.set_guise(trip.guise)
			in_clothes(a),"ashore "+likeness(),d.warning)

func with_barber(text: String):
	var d: Dictionary = says.barber
	var rows := []
	if cloaked and not text:
		text = d.hooded
	if trip.stage==BARBER:
		rows.append(row("trim",d.trim,"character"))
	elif revealed() and not cloaked:
		rows.append(row("style",d.style,"character"))
	rows.append_array(asks(d))
	var known: String = d.fresh if trip.guise==Guise.plain(Wardrobe.choice(trip)) else d.again
	show_page("barber",d.name,d.title,text if text else d.hello if trip.stage==BARBER else known if revealed() else d.early,rows,says.choices.bye,
		func(a): a.play(d.look),"barber")

# In the chair, in front of the glass. What they pick shows at once and is
# written down when they get up.
func sit_down(first:=false):
	coast.stop()
	speaking = "barber"
	first_look = first
	var who := Wardrobe.choice(trip)
	var kind := Guise.people(who)
	parley.hide()
	coast.dock.hide()
	mirror.dressed = in_clothes
	mirror.open(who,trip.guise,says.barber.mirror[kind if says.barber.mirror.has(kind) else "hair"])

func dressed(next: Array):
	trip.guise = next
	coast.hero.set_guise(next)

func get_up():
	coast.dock.show()
	keep()
	var d: Dictionary = says.barber
	talk("barber",d.done.replace("<joke>",remark(d)) if first_look else d.suits)

func with_captain(text: String):
	var d: Dictionary = says.captain
	var said: String = text
	var rows := []
	# She does business with faces.
	if cloaked and not text:
		said = d.hooded
	else: match trip.stage:
		CAPTAIN:
			said = said if said else d.task.replace("<joke>",remark(d))
			rows = [row("yes",d.yes,"sword"),row("how",d.how)]
		RATS: said = said if said else d.waiting
		REPORT:
			said = said if said else d.done
			rows = [row("thanks",d.thanks,"glints","+ "+Services.glints(says.pay) if not coast.paid_off() else "")]
		BUNK: said = said if said else d.rest
		PORT: said = said if said else d.port
		_: said = said if said else d.early
	rows.append_array(asks(d))
	show_page("captain",d.name,d.title,said,rows,says.choices.bye,func(a): a.play(d.look),"captain")

# One of the seven at breakfast. Who you say you are is asked twice.
func with_one_of(id: String,text: String):
	var d: Dictionary = says.people[id]
	var words: Dictionary = says.choices
	var one: String = d.one
	var rows := []
	var mine: bool = trip.people==id
	# Nobody can be talked round to your face. It takes the hood (creator).
	if weighing==id:
		rows = [row("sure",words.sure,"character","",true),row("unsure",words.unsure)]
	elif cloaked or not revealed() and not mine:
		rows.append(row("claim",(words["switch"] if trip.people and not cloaked else words.yes).replace("<people>",one),"character"))
	elif revealed() and not mine:
		rows.append(row("cloak",words.wonder))
	if weighing!=id:
		rows.append_array(asks(d))
		if coast.births():
			var ask: String = words.ours if mine else words.theirs
			rows.append(row("good",ask))
	var said := text
	if not said:
		if not hooded():
			said = d.again if mine else remark(d)+" "+d.wish
		else:
			said = d.back if cloaked else d.knew if mine else d.hello
	var body_: String = id+"_"+trip.sex
	show_page(id,d.name,"%s  ·  %s" % [upper(Content.names().peoples[body_]),d.title],said,rows,words.bye,func(a): a.play(d.look[trip.sex]),body_)

func answer(key: String):
	var id := speaking
	if key=="leave":
		close()
		return
	# Only what is on the page can be answered.
	if busy or not parley.visible or not key in parley.live():
		return
	if key.begins_with("ask "):
		var d: Dictionary = says[id] if says.has(id) else says.people[id]
		talk(id,questions(d).get(key.trim_prefix("ask "),""))
		return
	match [id,key]:
		["men","wash"],["women","wash"]:
			# Eyes shut and a face full of cold water.
			close()
			curtain(func():
				wash(Plan.WASHROOMS[id])
				talk(id,says.washroom.done))
		["closet","wear"],["closet","hang"]:
			close()
			curtain(func():
				wear(key=="wear")
				tell(says.closet.on if cloaked else says.closet.off))
		["bunk","sleep"]:
			if trip.stage==BUNK:
				sleep()
		["review","yes"]:
			close()
		["review","change"]:
			talk(id,says.review.how)
		["gangway","yes"]:
			if ported():
				go_ashore()
		["barber","trim"]:
			if trip.stage==BARBER:
				close()
				curtain(func():
					reach_stage(CAPTAIN)
					sit_down(true))
		["barber","style"]:
			sit_down()
		["captain","how"]:
			talk(id,says.captain.learn)
		["captain","yes"]:
			if trip.stage==CAPTAIN:
				reach_stage(RATS)
				fight.log_event("You are given a dagger.")
				talk(id,says.captain.given)
		["captain","thanks"]:
			if trip.stage==REPORT:
				reach_stage(BUNK)
				watch_sunset()
		_:
			match key:
				"cloak":
					talk(id,says.choices.closet)
				"good":
					talk(id,says.people[id].good)
				"claim":
					# They hear what that people is good at before it is settled.
					weighing = id
					talk(id,says.people[id].sure+("\n\n"+says.people[id].good if coast.births() else ""))
				"unsure":
					weighing = ""
					talk(id)
				"sure":
					if weighing==id:
						weighing = ""
						settle_on(id)
						talk(id,says.people[id].knew if stage()==BARBER else says.people[id].again)

# ---------------------------------------------------------------- keys

# Everything pressed or clicked while aboard comes here first (coast.gd).
func input(event):
	if ended:
		return
	if mirror.visible:
		# Everything belongs to the mirror until they get up.
		if event is InputEventKey and event.pressed and not busy:
			if event.keycode==KEY_F11 and not event.echo:
				coast.toggle_fullscreen()
			elif not event.echo or event.keycode in [KEY_LEFT,KEY_RIGHT]:
				mirror.key(event.keycode)
		return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if looking>=0:
					look_away()
					return
				if busy:
					return
				# As ashore: a click ends a run first, and then a conversation.
				if parley.visible:
					if coast.following:
						coast.steer(false)
					else:
						close()
					return
				var id := clicked(event.position)
				if id:
					coast.stop()
					talk(id)
					return
				coast.steer(not coast.following)
			MOUSE_BUTTON_WHEEL_UP: coast.zoom -= event.factor
			MOUSE_BUTTON_WHEEL_DOWN: coast.zoom += event.factor
	if event is InputEventMagnifyGesture:
		coast.zoom /= event.factor
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				if looking>=0:
					look_away()
					return
				# As ashore: what is open closes, then you stop, then System.
				if parley.visible or coast.system.visible or coast.dev.visible:
					close()
					coast.system.hide()
					coast.dev.hide()
				elif coast.under_way():
					coast.stop()
				elif not busy:
					coast.open_page("system")
			KEY_E: interact()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
				if not busy:
					parley.pick(event.keycode-KEY_0)
			KEY_V:
				coast.turn_view()
			KEY_F12:
				if event.shift_pressed:
					coast.dev.toggle()
			KEY_F3: coast.set_readout(not coast.debug)
			KEY_F4: coast.survey(not coast.surveying)
			KEY_F6:
				if coast.net:
					coast.net.return_to_select()
			KEY_EQUAL, KEY_PLUS: coast.zoom -= 1
			KEY_MINUS: coast.zoom += 1
			KEY_F11: coast.toggle_fullscreen()
	coast.zoom = clampf(coast.zoom,11,22)

# Development: on to the next part of the story, or ashore from the last.
func skip():
	close()
	coast.stop()
	match trip.stage:
		WAKE: wash("f")
		MESS: settle_on("human")
		RATS:
			trip.rats = says.rats
			for s in fight.actors:
				s.health = 0
			reach_stage(REPORT)
		BUNK: sleep()
		PORT: go_ashore()
		_: reach_stage(trip.stage+1)

# ---------------------------------------------------------------- what is drawn over it

func build_screen():
	add_child(screen)
	screen.layer = 4
	for label in [banner,whisper]:
		screen.add_child(label)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color",PAPER)
		label.add_theme_color_override("font_outline_color",Color("20241fd0"))
		label.add_theme_constant_override("outline_size",6)
		label.add_theme_font_size_override("font_size",18)
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.position.y += 18
	whisper.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	whisper.grow_horizontal = Control.GROW_DIRECTION_BOTH
	whisper.position.y -= 150
	whisper.hide()
	screen.add_child(parley)
	parley.picked.connect(answer)
	screen.add_child(mirror)
	mirror.changed.connect(dressed)
	mirror.finished.connect(get_up)
	for sheet in [veil,dream]:
		screen.add_child(sheet)
		sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.color = Color(.02,.04,.05,1.0)
	# Loaded for whoever sails, and let go again with the ship: it is a large one.
	painting.texture = load("res://art/landfall.jpg")
	painting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	painting.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	painting.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# The words lie on the dark water below her, and the water darkens under them.
	var shade := TextureRect.new()
	var falls := Gradient.new()
	falls.set_color(0,Color(.02,.06,.08,0.0))
	falls.set_color(1,Color(.02,.06,.08,.80))
	shade.texture = GradientTexture2D.new()
	shade.texture.gradient = falls
	shade.texture.fill_from = Vector2(0,.68)
	shade.texture.fill_to = Vector2(0,1)
	for sheet in [painting,shade]:
		dream.add_child(sheet)
		sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dream.add_child(dreamt)
	dreamt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dreamt.offset_bottom = -26
	dreamt.alignment = BoxContainer.ALIGNMENT_END
	dreamt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dreamt.add_theme_constant_override("separation",5)
	dream.hide()
	create_tween().tween_property(veil,"color:a",0.0,1.4)
