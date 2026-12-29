extends Node3D

# To look at them, and no part of the game: development, solo only (coast.gd
# look_at_them). Five of what lives in the Blackspruce, that do nothing to anybody
# and that nobody can hit. Every press asks them for something else. Loaded when
# asked for; nothing here is saved, sent or known to a server.

const Beast = preload("res://beast.gd")
const Pose = preload("res://pose.gd")
const Grafted = preload("res://grafted.gd")
const HERE := Vector2(5720,3908)      # open enough to see them, with a bare pine by
const PINE := Vector2(5714.6,3907.3)
const EDGE := 6.2        # metres from whoever they follow: where a torch gives out, in the open
const COUNT := 5
const FAR := 70.0        # metres round here in which everybody else is out of sight
const TOLD := ["They come, and keep to the edge of your light. Walk about.",
	"They fold up. Go on an hour or two to see them by day.",
	"They wake, and strike at nothing.",
	"They fall apart."]

class One:
	var point := Vector2.ZERO
	var facing := Vector2(0,1)
	var definition := {"shape":"grafted","id":"","tint":Color.WHITE,"scale":1.0,"habit":""}
	var health := 1
	var dead_time := 0.0
	var flash := 0.0
	var lunge := 0.0
	var clock := 0.0
	var alert := false
	var pose := 0
	var since := 0.0
	var pace := 0.0

var coast
var step := -1
var since := 0.0
var unseen := []
var guarded := false     # whether they were beyond harm already
var waiting := false     # until they are ready to be seen (grafted_ready.gd)
var all := []            # [model, state]

# Whether there is anything left to ask of them.
func next(scene) -> bool:
	if step<0 and not coast:
		coast = scene
		waiting = true
		var first := preload("res://grafted_ready.gd").new()
		add_child(first)
		first.begin(scene,func():
			waiting = false
			next(scene))
		return true
	step += 1
	since = 0
	if step==0:
		coast.arrive(HERE)
		# The wolves that do live there mustn't spoil it: out of sight, and
		# nobody can be hurt.
		guarded = coast.fight.invincible
		coast.fight.invincible = true
		coast.clock.hour = 23.4
		coast.weather.follow(coast.clock)
		for i in COUNT:
			var s := One.new()
			s.definition = s.definition.duplicate()
			s.definition.scale = [1.0,.92,1.08,.96,1.04][i]
			s.clock = i*3.7
			s.point = HERE+Vector2.from_angle(i*1.35)*13 if i else PINE+PINE.direction_to(HERE)*(.27+Grafted.OUT)
			s.facing = s.point.direction_to(HERE)
			s.pose = Pose.EASY if i else Pose.CLIMB
			var b := Beast.new()
			b.build(s.definition)
			add_child(b)
			all.append([b,s])
	if step>=TOLD.size():
		over()
		# And now the real ones, a little way off, if there are any.
		var near: Array = coast.motion.map.dens.filter(func(d): return d.creature=="grafted")
		near.sort_custom(func(a,b): return a.at.distance_to(HERE)<b.at.distance_to(HERE))
		if near:
			coast.arrive(near[0].at+Vector2(0,-24))
			coast.fight.log_event("Development · These were only to look at. The real ones lie just north of you, and they can hurt you.")
		return false
	coast.fight.log_event("Development · %s Again for %s." % [TOLD[step],"the next" if step<TOLD.size()-1 else "the real ones"])
	return true

# Everybody is drawn again and can be hurt again. It is thrown away only at the end of the
# frame: whatever it did until then would never be undone.
func over():
	set_process(false)
	if step>=0:
		coast.fight.invincible = guarded
	for animal in unseen:
		animal.hidden = false
	unseen.clear()
	step = -1

func _exit_tree():
	if coast:
		over()

func _process(dt: float):
	if waiting:
		return
	since += dt
	for animal in coast.in_sight():
		if not animal.hidden and animal.point.distance_to(HERE)<FAR:
			animal.hidden = true
			unseen.append(animal)
	var me: Vector2 = coast.motion.point
	for i in all.size():
		var s: One = all[i][1]
		s.clock += dt
		s.since += dt
		s.lunge = maxf(0,s.lunge-dt)
		var pace := 0.0
		match step:
			0: pace = follow(i,s,me,dt)
			1: s.pose = Pose.HIDE if since>i*.35 else s.pose
			2: strike(i,s,me)
			3:
				if since>i*.5 and s.health>0:
					s.health = 0
					s.flash = .16
		s.pace = pace
		if s.health<=0:
			s.dead_time += dt
		all[i][0].show_state(s,coast.land,dt)

# Round the light and never into it, each at its own time, with stops between.
func follow(i: int,s: One,me: Vector2,dt: float) -> float:
	if s.pose==Pose.CLIMB:
		if s.since<Grafted.DESCENT:
			return 0
		s.pose = Pose.WATCH
		s.since = 0
	var turn := TAU*i/COUNT+.35*sin(s.clock*.23+i*2)+s.clock*.05
	var goal := me+Vector2.from_angle(turn)*(EDGE+.6*sin(s.clock*.4+i))
	var way := goal-s.point
	var far := way.length()
	var pace := 0.0
	if s.point.distance_to(me)<EDGE-.9:
		pace = 3.2
	elif far>4:
		pace = 4.4
	elif far>.5 and fposmod(s.clock*.21+i*.37,1.0)<.62:
		pace = .85
	pace = lerpf(s.pace,pace,minf(1,dt*4))
	if pace>.1:
		s.point += way.normalized()*minf(far,pace*dt)
		s.pose = Pose.STALK if pace<1.6 else Pose.CHARGE
	else:
		s.pose = Pose.WATCH
	var look := way.normalized() if pace>1.6 else s.point.direction_to(me)
	s.facing = Vector2.from_angle(lerp_angle(s.facing.angle(),look.angle(),minf(1,dt*3)))
	return pace

func strike(i: int,s: One,me: Vector2):
	s.facing = s.point.direction_to(me)
	var beat := fposmod(since+i*.6,3.0)
	var was := fposmod(since-get_process_delta_time()+i*.6,3.0)
	s.pose = Pose.WARN if beat>1.2 and beat<2.2 else Pose.WATCH
	if was<2.2 and beat>=2.2:
		s.lunge = .28
