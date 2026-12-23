extends "res://making/work.gd"

# The forge: one bar, a fire, an anvil and a trough (docs/crafting/forge.md).
#
# The bar is a row of pieces. Each has a thickness and a heat, and everything
# else follows from those: how it looks, how it moves and what it becomes. A
# heavy blow thins one place and drives what it took to either side, more of it
# to the BRIGHTER side. A light one only evens a place out. Nothing is ever
# made: what a blow takes from one piece it puts in another, and only the fire
# eats any of it.
#
# The smith stands and points. The way they point is the place on the bar, how
# far is the weight of the blow, or the draught while it is in the fire. Well
# to one side is the fire, well to the other the trough.

const PIECES := 11
const CENTRE := 4.0          # the piece over the middle of the anvil
# The chalk: thick at the eye, thin at the edge, held by the eye. The last two
# are past the end of it.
const CHALK := [1.0,1.25,1.3,1.06,.80,.62,.46,.32,.19,0.0,0.0]

const FIRE := 0              # where the bar is
const ANVIL := 1
const DONE := 2              # quenched, and lying there to be looked at

# Colours, and what they are called. The last is spitting.
const COLOURS := [[.28,"dark"],[.52,"red"],[.76,"orange"],[1.0,"yellow"],[99.0,"white"]]

# How the last blow fell, for everyone to hear.
const TAP := 0
const DRIVE := 1
const DULL := 2              # struck cold
const CRACK := 3
const CLOSED := 4            # a flaw hammered shut

# How the quench went.
const SOFT := 1
const GOOD := 2
const HARD := 3

var state := FIRE
var clock := 0.0             # seconds since the bar was last moved
var idle := 0.0              # seconds with nobody at it
var thick := []
var heat := []
var flaw := []               # 0 whole, above 0 a seam, 1 and more a crack
var first := []              # as it came, to measure how much was gained
var heats := 0               # times it has been laid in the fire
var burnt := 0.0             # metal lost to a white heat
var dull := 0                # blows struck cold
var draught := 0.0           # how hard the fire is blown, eased
var puff := 0.0              # what a friend on the bellows adds
var pumps := 0
var blows := 0
var last := [0.0,0.0,TAP]    # the last blow: place, weight, how it fell
var together := 0            # blows in a row that fell between a friend's
var _struck := ""            # who struck last
var _since := 9.0            # seconds since any blow
var reached := 0.0           # how near it was when last laid in the fire
var advised := false
var worked := 0              # blows this bar has had
var quench := 0
var verdict := ""
var racked := []             # the last heads made here, newest first: thicknesses
var along := Vector2.RIGHT   # the way the bar lies, eye to edge
var facing := Vector2.DOWN   # from the smith to the anvil
var told := {}               # who -> the words they have had before, so they are said once
var arms := {}               # who -> {rest, wants, blow, weight}

func ready():
	along = Vector2.from_angle(deg_to_rad(tuning.turn))
	facing = Vector2(along.y,-along.x)
	fresh()

# A new bar, cold. No two come alike, and all of it can be seen. Nobody is
# handed a lean one, or one with a seam, before they have ever beaten a bar.
func fresh(first_ever:=false):
	state = FIRE
	clock = 0
	heats = 0
	burnt = 0
	dull = 0
	worked = 0
	reached = 0
	advised = false
	quench = 0
	verdict = ""
	thick = []
	heat = []
	flaw = []
	for i in PIECES:
		thick.append(0.0)
		heat.append(0.0)
		flaw.append(0.0)
	# Short and stout or long and lean, and lumpy either way.
	var long := 7 if first_ever else rng.randi_range(6,8)
	for i in long:
		thick[i] = rng.randf_range(.78,1.22)
	var lump := rng.randi_range(0,long-1)
	thick[lump] += .35
	var all := metal()
	for i in long:
		thick[i] *= total(CHALK)*tuning.spare/all
	if rng.randf()<.5 and not first_ever:
		flaw[rng.randi_range(2,long-2)] = .5
	first = thick.duplicate()

static func total(list: Array) -> float:
	var sum := 0.0
	for v in list:
		sum += v
	return sum

func metal() -> float:
	return total(thick)

# The last piece with anything worth calling metal in it.
func tip() -> int:
	for i in range(PIECES-1,0,-1):
		if thick[i]>.06:
			return i
	return 0

static func colour(warmth: float) -> String:
	for c in COLOURS:
		if warmth<c[0]:
			return c[1]
	return "white"

# ---------------------------------------------------------------- who is here

func smith():
	return hands[0] if hands else null

func offer(_hand) -> String:
	if hands:
		return "Lend a hand at the forge"
	return "Work the iron" if state==FIRE and heats==0 else "Take up the iron"

func refuses(_hand) -> String:
	return "Two are at it. There is no room for a third." if hands.size()>=2 else ""

func join(hand):
	arms[hand.who] = {"rest":0.0,"wants":0.0,"blow":9.0,"weight":0.0}
	idle = 0
	if hands.size()>1:
		hand.say("You take the second hammer. Let yours fall between theirs. While it is in the fire, blow.")
		return
	if heats==0 and not told.has(hand.who):
		fresh(true)
	once(hand,"Point at the part to heat. Farther off, the bellows blow harder.")
	if state==DONE:
		fresh()
	if heats==0:
		hand.say(seen())
		lay_in()
	else:
		hand.say("You take the bar as it was left.")

func once(hand,line: String):
	if not told.has(hand.who):
		if told.size()>200:
			told.clear()
		told[hand.who] = []
	if not line in told[hand.who]:
		told[hand.who].append(line)
		hand.say(line)

# What there is to notice about this bar.
func seen() -> String:
	var line := "A long, lean bar, with little in the eye." if thick[7]>0 else ("A short, stout bar." if thick[6]<=0 else "A bar of iron.")
	if flaw.any(func(f): return f>0):
		line += " There is a seam in it: struck dull it will open, struck yellow it will close."
	return line

func part(hand,why: String):
	arms.erase(hand.who)
	if why=="threatened":
		hand.say("You drop the hammer.")

func keeps(_hand) -> bool:
	return true

func wake(seconds: float):
	if hands.is_empty() and seconds>tuning.left:
		fresh()

# ---------------------------------------------------------------- pointing

# Where somebody points: ["bar", place, weight], ["fire"], ["trough"] or [].
func aim(hand) -> Array:
	var at_ := point_of(hand.heading,tuning,state==ANVIL and hand==smith())
	return [["","bar","fire","trough"][at_[0]],at_[1],at_[2]] if at_[0] else []

# The same for the server and for the chalk hammer on somebody's own screen:
# [0 nothing, 1 the bar, 2 the fire, 3 the trough; place; weight].
static func point_of(h: Vector2,tuning_: Dictionary,sides: bool) -> Array:
	var way := Vector2.from_angle(deg_to_rad(tuning_.turn))
	var angle := atan2(h.dot(way),h.dot(Vector2(way.y,-way.x)))
	var edge := deg_to_rad(tuning_.sweep)
	if sides and absf(angle)>edge:
		if absf(angle)>deg_to_rad(155) or h.length()<.08:
			return [0,0.0,0.0]
		return [2 if angle>0 else 3,0.0,0.0]
	var place: float = CENTRE+tan(clampf(angle,-edge,edge))*tuning_.stand/tuning_.piece
	return [1,clampf(place,0,PIECES),clampf((h.length()-.08)/.86,0,1)]

# Pointed past the end of the bar, the blow falls on the end itself.
func on_end(place: float) -> bool:
	return place>tip()+.75

func warmth(place: float) -> float:
	if on_end(place):
		return heat.max()
	place = clampf(place,0,PIECES-1)
	var i := clampi(floori(place),0,PIECES-2)
	return lerpf(heat[i],heat[i+1] if thick[i+1]>.02 else heat[i],place-i)

func says(hand) -> String:
	if hand!=smith():
		return "Blow the fire" if state==FIRE else ("Strike" if state==ANVIL else "")
	if state==FIRE:
		return "Lift it out  ·  %s" % colour(heat.max())
	if state==DONE:
		return "Take another bar" if clock>1.5 else ""
	var at_ := aim(hand)
	if at_.is_empty():
		return ""
	if at_[0]=="fire":
		return "Back into the fire"
	if at_[0]=="trough":
		if worked==0:
			return ""
		return "Quench it  ·  the edge is %s" % colour(edge_heat())
	var name := colour(warmth(at_[1]))
	if on_end(at_[1]):
		return "Strike the end  ·  too cold to swell" if name=="dark" else "Strike the end  ·  the %s swells" % name
	return "Strike %s  ·  %s%s" % ["lightly" if at_[2]<.4 else ("hard" if at_[2]>.7 else "firmly"),name,", too cold" if name=="dark" else (", barely moves" if name=="red" and at_[2]>=.4 else "")]

# ---------------------------------------------------------------- E

func press(hand):
	if not arms.has(hand.who):
		return
	if hand!=smith():
		if state==FIRE:
			if arms[hand.who].rest<=0:
				arms[hand.who] = {"rest":.7,"wants":0.0,"blow":0.0,"weight":.5}
				puff = 1
				pumps = (pumps+1)%256
		elif state==ANVIL:
			arms[hand.who].wants = .35
		return
	if state==FIRE:
		# Long enough that pressing twice to put it in doesn't take it out again.
		if clock>.9:
			state = ANVIL
			clock = 0
			once(hand,"Point along the bar to choose where the hammer falls. Near is light and smooths. Far is heavy and drives. The chalk is the shape you want.")
	elif state==DONE:
		if clock>1.5:
			fresh()
			hand.say(seen())
			lay_in()
	else:
		var at_ := aim(hand)
		if at_ and at_[0]=="fire":
			lay_in()
		elif at_ and at_[0]=="trough":
			# Never by a slip of the hand before it has been touched.
			if worked>0:
				plunge()
		elif at_:
			# Pressed while the hammer is still coming up: it falls when it can.
			arms[hand.who].wants = .35

func lay_in():
	look_over()
	state = FIRE
	clock = 0
	heats += 1

# A heat that gained nothing: say what stands in the way, while there is still
# time to do something about it. What to do is said over the finished head.
# Once for each bar.
func look_over():
	var now := nearness()
	if heats>=2 and not advised and now-reached<.025:
		advised = true
		for hand in hands:
			hand.say("You turn it over. "+fault()[0])
	reached = now

# ---------------------------------------------------------------- the metal

# How willingly it moves: hardly at red, well at orange, freely at yellow.
static func give(warmth_: float) -> float:
	return smoothstep(.30,.86,warmth_)

func strike(hand,place: float,weight: float):
	var arm: Dictionary = arms[hand.who]
	# As a sword's swing. A tired arm hits as hard as it can.
	var cost: float = lerpf(tuning.tap_cost,tuning.blow_cost,weight*weight)
	if hand.player.balance<cost:
		weight = sqrt(clampf(inverse_lerp(tuning.tap_cost,tuning.blow_cost,hand.player.balance),0,1))
		cost = minf(hand.player.balance,lerpf(tuning.tap_cost,tuning.blow_cost,weight*weight))
		if arm.get("tired",0.0)<=0:
			hand.say("Your arm is spent. Let it rest.")
		arm.tired = 6.0
	hand.spend(cost)
	# Between a friend's blows it goes farther.
	var paired: bool = _struck!="" and _struck!=hand.who and _since>.18 and _since<.85
	together = mini(together+1,250) if paired else 0
	_struck = hand.who
	_since = 0
	arm.rest = lerpf(tuning.tap_rest,tuning.blow_rest,weight)
	arm.blow = 0.0
	arm.weight = weight
	var fell := hit(place,weight,tuning.company if paired else 1.0)
	if fell==CRACK:
		hand.say("It cracks.")
	elif fell==CLOSED:
		hand.say("The seam closes.")
	elif fell==DULL and dull==1:
		hand.say("It hardly marks. The iron is too cold for that.")
	blows = (blows+1)%256
	worked += 1
	last = [place,weight,fell]

# One blow on the bar. Only this, the fire and nothing else changes its shape.
func hit(place: float,weight: float,more:=1.0) -> int:
	var end := on_end(place)
	var i := tip() if end else clampi(roundi(place),0,PIECES-1)
	var hot := warmth(place)
	var push := clampf((weight-.35)/.65,0,1)
	var fell := DRIVE if push>.12 else TAP
	if push>.12 and hot<tuning.cold:
		fell = DULL
		dull += 1
		if not end:
			flaw[i] += tuning.brittle*push*(1.0-hot/tuning.cold)*(1.6 if thick[i]<.5 else 1.0)
	if flaw[i]>0 and flaw[i]<1 and fell!=DULL and not end:
		if hot>.80:
			flaw[i] = 0.0
			fell = CLOSED
		elif hot<.5 and push>.12:
			flaw[i] += .35*push
	if flaw[i]>=1 and flaw[i]<9:
		flaw[i] = 9.0
		fell = CRACK
	if end:
		knock_back(maxf(push,.12)*tuning.ram*more)
		return fell
	if push>0:
		drive(place,push*tuning.drive*more)
	even(place,(1.0-smoothstep(.35,.65,weight))*tuning.even*more*smoothstep(0,.12,weight))
	return fell

# Take from under the hammer, and set down on either side. The brighter side
# takes more of it. The eye is in the tongs: nothing leaves by that end.
func drive(place: float,force: float):
	var went := 0.0
	var warm := 0.0
	for i in PIECES:
		var under := maxf(0,1.0-absf(i-place)/1.05)
		if under<=0 or thick[i]<=.02:
			continue
		var took: float = minf(force*under*give(heat[i])*minf(1,thick[i]/.55),thick[i]*.40)
		thick[i] -= took
		went += took
		warm += took*heat[i]
	if went<=0:
		return
	warm /= went
	var left := roundi(place)-1
	var right := roundi(place)+1
	var a := ease_of(left,-1,warm)
	var b := ease_of(right,1,warm)
	var share := b/(a+b) if a+b>0 else .5
	for part_ in [[left,-1,1.0-share],[right,1,share]]:
		if part_[2]<=0:
			continue
		set_down(part_[0],went*part_[2]*.68,warm)
		set_down(part_[0]+part_[1],went*part_[2]*.32,warm)

# Struck on its end the bar gets shorter, and swells where it is brightest: all
# that lies beyond the bright part is driven up into it. The end itself may be
# dark. So a thin eye is filled by heating the eye alone.
func knock_back(force: float):
	var end := tip()
	var up_to := []
	var sum := 0.0
	for i in end+1:
		sum += pow(give(heat[i]),2)*(1.0 if i<end else 0.0)
		up_to.append(sum)
	if sum<.02:
		return
	var far: float = force*give(heat.max())
	var moved := []
	for i in end:
		moved.append(far*thick[i+1]*up_to[i]/sum)
	for i in end:
		var warm: float = heat[i+1]
		thick[i+1] -= moved[i]
		set_down(i,moved[i],warm)
	if thick[end]<.06 and end>1:
		var rest: float = thick[end]
		thick[end] = 0.0
		set_down(end-1,rest,heat[end])

# How easily metal runs that way, by the heat of what it runs into.
func ease_of(from: int,way: int,warm: float) -> float:
	if from<0 or from>=PIECES:
		return 0.0
	var sum := 0.0
	for k in 2:
		var i := clampi(from+way*k,0,PIECES-1)
		# Off the end there is only air, and it goes as readily as it is hot.
		sum += .5*pow(maxf(.02,give(heat[i] if thick[i]>.02 else warm)),tuning.pull)
	return sum

func set_down(i: int,amount: float,warm: float):
	i = clampi(i,0,PIECES-1)
	# It doesn't skip a gap: the end grows from the end.
	while i>0 and thick[i-1]<=.06:
		i -= 1
	heat[i] = (heat[i]*thick[i]+warm*amount)/(thick[i]+amount)
	thick[i] += amount

# A light blow takes from what stands up and fills what lies beside it.
func even(place: float,force: float):
	if force<=0:
		return
	var moved := []
	for i in PIECES-1:
		var under := maxf(0,1.0-absf(i+.5-place)/2.1)
		var step_: float = thick[i]-thick[i+1]
		if under<=0 or thick[i]<=.06 or thick[i+1]<=.06:
			moved.append(0.0)
			continue
		moved.append(step_*force*under*smoothstep(.24,.56,minf(heat[i],heat[i+1])))
	for i in PIECES-1:
		thick[i] -= moved[i]
		thick[i+1] += moved[i]

# Heat fades, faster from what is thin, and creeps along the bar.
func cool(dt: float):
	var flow := []
	for i in PIECES-1:
		var way: float = minf(thick[i],thick[i+1])
		flow.append((heat[i]-heat[i+1])*way*tuning.creep*dt if way>.02 else 0.0)
	for i in PIECES:
		if thick[i]<=.02:
			heat[i] = 0.0
			continue
		var into: float = (flow[i-1] if i>0 else 0.0)-(flow[i] if i<PIECES-1 else 0.0)
		heat[i] += into/thick[i]
		heat[i] = maxf(0,heat[i]-heat[i]*tuning.cool*pow(maxf(thick[i],.12),-.4)*dt)

# The heart of the fire is over one place on the bar. Blown gently it can never
# burn. Blown hard it is quick, and the thin end burns first.
func soak(dt: float,heart: float):
	var top := lerpf(1.0,1.38,draught)
	cool(dt*.4)
	for i in PIECES:
		if thick[i]<=.02:
			continue
		var near := exp(-pow((i-heart)/tuning.wide,2))
		var goal := top*near
		if goal>heat[i]:
			# Under the coals nothing cools. What sticks out does.
			heat[i] += (goal-heat[i])*minf(1,tuning.soak*lerpf(.62,1.5,draught)*pow(maxf(thick[i],.12),-.4)*dt)
		var lost := 0.0
		if heat[i]>.55:
			lost = thick[i]*tuning.scale*heat[i]*dt
		if heat[i]>1:
			var gone: float = thick[i]*tuning.burn*(heat[i]-1)*10*dt
			burnt += gone
			lost += gone
		thick[i] -= minf(lost,thick[i])

# ---------------------------------------------------------------- the tick

func step(dt: float,at_it: Array,_air: Dictionary):
	clock += dt
	_since += dt
	puff = move_toward(puff,0,dt*.7)
	if at_it.is_empty():
		draught = move_toward(draught,0,dt)
		idle += dt
		if idle>tuning.left and (heats>0 or state==DONE):
			fresh()
		if state==FIRE and heats>0:
			# Nobody lets good iron burn: it is drawn to the side.
			cool(dt)
		elif state==ANVIL:
			cool(dt)
		return
	idle = 0
	var chief = smith()
	for hand in at_it:
		var arm = arms.get(hand.who)
		if arm==null:
			continue
		arm.rest = maxf(0,arm.rest-dt)
		arm.blow += dt
		arm.tired = maxf(0,arm.get("tired",0.0)-dt)
		stand_well(hand,hand==chief,at_it.size())
		if arm.wants>0:
			arm.wants -= dt
			if state==ANVIL and arm.rest<=0:
				arm.wants = 0.0
				var at_ := aim(hand)
				if at_ and at_[0]=="bar":
					strike(hand,at_[1],at_[2])
	if state==FIRE:
		var at_ := aim(chief)
		draught = move_toward(draught,clampf(at_[2]*.85+puff*.35,0,1),dt*2.5)
		soak(dt,at_[1])
	else:
		draught = move_toward(draught,0,dt)
		if state==ANVIL:
			cool(dt)
			if heat.max()<.5:
				once(chief,"The colour is going. The fire is to the right of you, and the trough to the left for when the shape is done.")

# Where each stands, and which way they look. They are walked there gently, so
# the way they point is the way to the bar.
func post(chief: bool,company: bool) -> Vector2:
	if not chief:
		return at+along*1.02-facing*.62
	return at-facing*tuning.stand+(along*(.3 if company else .75) if state==FIRE else Vector2.ZERO)

# From the near side they go round the horn of the anvil, not through it, and
# from between anvil and hearth, or beyond the bellows, straight across.
func path(from: Vector2,to: Vector2) -> Vector2:
	var x := from.dot(along)
	var z := from.dot(facing)
	if z<-.55:
		return to-from
	if x>tuning.hearth+.2 and x<tuning.hearth+1.0 and z<1.2:
		return along
	if x<-1.03 or x>tuning.hearth+.98 or (z<.3 and x>.75 and x<1.35):
		return -facing
	return -along if z>1.45 else facing

func stand_well(hand,chief: bool,count: int):
	var way := path(hand.point-at,post(chief,count>1)-at)
	hand.tow = way.normalized()*minf(2.2,way.length()*4) if way.length()>.06 else Vector2.ZERO
	var look: Vector2 = facing
	if state==FIRE:
		look = at+along*tuning.hearth-hand.point
	elif state==ANVIL:
		var at_ := aim(hand)
		if at_.is_empty():
			look = facing
		elif at_[0]=="fire":
			look = along
		elif at_[0]=="trough":
			look = -along
		else:
			look = at+along*(at_[1]-CENTRE)*tuning.piece-hand.point
	hand.turn(look)

# ---------------------------------------------------------------- the end

# The heat of what will be the edge.
func edge_heat() -> float:
	var end := tip()
	return (heat[end]+heat[maxi(0,end-1)])*.5

func plunge():
	var hot := edge_heat()
	state = DONE
	clock = 0
	# By the word the line showed: dark is too cold and yellow too hot.
	quench = {"dark":SOFT,"red":GOOD,"orange":GOOD}.get(colour(hot),HARD)
	if quench==HARD:
		# The thinnest hot place gives, if there is a flaw for it to start from.
		for i in PIECES:
			if flaw[i]>0 and flaw[i]<9:
				flaw[i] = 9.0
	for i in PIECES:
		heat[i] = 0.0
	verdict = judge()
	for hand in hands:
		hand.say(verdict)
		hand.say(lesson())
	racked.push_front(thick.slice(0,tip()+1).map(func(v): return clampi(roundi(v*100),0,255)))
	racked = racked.slice(0,2)

# How near the chalk: 1 on the line, 0 no nearer than the bar it came from.
func nearness() -> float:
	return clampf(1.0-off(thick)/maxf(off(first),.5),0,1)

static func off(shape: Array) -> float:
	var sum := 0.0
	for i in PIECES:
		sum += absf(shape[i]-CHALK[i])
	return sum

func cracked() -> bool:
	return flaw.any(func(f): return f>=1)

# All of it from the shape and how it was treated. No numbers, and nobody
# picked any of it.
func leanings() -> Array:
	var out := []
	var end := tip()
	var edge: float = (thick[end]+thick[maxi(0,end-1)])*.5
	if end>=6 and edge<=.27:
		out.append("keen")
	elif edge>=.42:
		out.append("stout")
	var head: float = thick[0]+thick[1]+thick[2]+thick[3]
	if head>4.85:
		out.append("heavy")
	elif head<4.2:
		out.append("light")
	return out

func judge() -> String:
	var near := nearness()
	var close := "True to the chalk" if near>=.84 else ("Near the chalk" if near>=.68 else ("Some way off the chalk" if near>=.4 else "Nothing like the chalk"))
	var lean := leanings()
	var how := "sound"
	if cracked():
		how = "cracked"
	elif quench==HARD:
		how = "brittle: it went in too hot"
	elif quench==SOFT:
		how = "soft: it went in too cold"
	elif burnt>.12:
		how = "burnt in places"
	return "An axe head, %s. %s, and %s." % [" and ".join(lean) if lean else "plain",close,how]

# The one thing that would have helped most, read off the bar.
func lesson() -> String:
	return " ".join(fault())

# What is wrong with it, and what to do about it another time.
func fault() -> Array:
	const SWELL := "Heat the eye alone and strike the end of the bar: it swells where it is brightest."
	if cracked() and dull>0:
		return ["It was struck after the colour had gone.","Go back to the fire sooner."]
	if cracked():
		return ["The seam was never closed.","Strike it while it is yellow."]
	if burnt>.25:
		return ["The fire had the thin end before you did.","Blow gently once it is thin."]
	if heats>=8:
		return ["So many heats eat the iron.","Do more with each."]
	if thick[9]+thick[10]>.10:
		return ["It has run out past the chalk.",SWELL]
	# The part farthest from the line, and which way.
	var worst := 0.0
	var out := ["There is little to put right in it."]
	for p in [[0,2,["The eye wants more metal.",SWELL],["There is too much in the eye.","Strike there, with the blade side bright."]],
			[3,4,["The neck was driven too thin.","Strike beside it, with the neck bright."],["There is too much in the neck.","Drive it on, with the edge side bright."]],
			[5,6,["The blade is starved in the middle.","Strike the neck, with the blade side bright."],["The blade is thick in the middle.","Draw it out toward the edge."]],
			[7,10,["The edge never got its metal.","Heat the edge side, and it runs that way."],["The edge is too thick.","It wanted another pass."]]]:
		var gap := 0.0
		for i in range(p[0],p[1]+1):
			gap += thick[i]-CHALK[i]
		if absf(gap)>maxf(worst,.22):
			worst = absf(gap)
			out = p[3] if gap>0 else p[2]
	return out

# ---------------------------------------------------------------- what is told

# The anvil, the hearth, the trough and the plank.
func solids() -> Array:
	return row(at-along*.42,at+along*.42,.26)+row(at+along*(tuning.hearth-.16),at+along*(tuning.hearth+.16),.36)+row(trough(),trough(),.28)\
		+row(at+along*1.12+facing*.8,at+along*1.88+facing*.8,.12)

func trough() -> Vector2:
	return at-facing*(tuning.stand+.35)-along*1.5

# One number for each piece as far as there is metal: its thickness in
# sixtieths and its heat in two hundredths. The view takes them apart again.
func packed() -> Array:
	var out := []
	for i in tip()+1:
		out.append(clampi(roundi(thick[i]*60),0,127)*256+clampi(roundi(heat[i]*200),0,255))
	return out

static func thickness(list: Array) -> Array:
	return spread(list).map(func(v): return (v>>8)/60.0)

static func heats_of(list: Array) -> Array:
	return spread(list).map(func(v): return (v&255)*.005)

static func spread(list: Array) -> Array:
	var out := list.duplicate()
	while out.size()<PIECES:
		out.append(0)
	return out

func shown() -> Array:
	var seams := 0
	var cracks := 0
	for i in PIECES:
		if flaw[i]>=1:
			cracks |= 1<<i
		elif flaw[i]>0:
			seams |= 1<<i
	var heart := CENTRE
	if state==FIRE and hands:
		heart = aim(smith())[1]
	return [state,packed(),roundi(heart*20),roundi(draught*100),seams,cracks,
		blows,roundi(last[0]*10),roundi(last[1]*100),last[2],together,pumps,quench,heats,racked]

# Where their own hammer would fall now, and how hard: [aim, place, weight].
func mine(hand) -> Array:
	var at_ := aim(hand)
	if state==DONE or at_.is_empty():
		return [0,0.0,0.0]
	if at_[0]!="bar":
		return [2 if at_[0]=="fire" else 3,0.0,0.0]
	return [1,snappedf(at_[1],.02),snappedf(at_[2],.02)]

func pose(hand) -> Array:
	var arm = arms.get(hand.who)
	if arm==null:
		return []
	if state==DONE:
		return ["tongs",.3,.9]
	var at_ := aim(hand)
	if state==FIRE:
		if hand==smith():
			return ["tongs",.30,.95]
		return ["pole",.75 if arm.blow>.35 else .2,.5]
	if at_.is_empty() or at_[0]!="bar":
		return ["tongs",.35,.9]
	# Down where it fell, then up as high as the next is meant.
	var up: float = smoothstep(.12,maxf(.3,arm.rest+.12),arm.blow)
	var high: float = lerpf(.40,1.0,at_[2])
	return ["hammer" if hand==smith() else "sledge",snappedf(lerpf(.12,high,up),.02),snappedf(lerpf(1.0,.45-.35*at_[2],up),.02)]

static func problems(tuning_: Dictionary) -> Array:
	var out := []
	for key in ["turn","sweep","stand","piece","hearth","spare","left","tap_cost","blow_cost","tap_rest","blow_rest",
			"company","cold","brittle","drive","ram","pull","even","cool","creep","soak","wide","scale","burn"]:
		if not tuning_.get(key) is float and not tuning_.get(key) is int:
			out.append('tuning "%s" should be a number.' % key)
	return out
