extends RefCounted

const Training = preload("res://training.gd")
const MAX_HEALTH := 100.0
const MAX_BALANCE := 100.0
const INTERVAL := .85
const COST := 31.0
const REGEN := 12.0
const MISS_CHANCE := .08

# What is in the hand (weapons.gd apply). As it stands here: the plain sword.
var weapon := "Sword"
var interval := INTERVAL  # seconds from one swing to the next
var force := 1.0          # how much of a blow each does
var awry := 0.0           # how many more go wide, in a hand that has too little training for it
var lag := 0.0            # seconds before a heavy blow gets there, and is decided
var better_on := {}       # what it does more to
var heavy := false        # whether their blows are heavy ones, whatever makes them so
var hilt := false         # Bram's heavy one: the opening blow counts double
var ready := .6           # seconds to take it in hand
var drawing := 0.0        # seconds until what was just taken in hand can strike
var raised                # the creature that a blow is on its way down to
var due := 0.0            # and how long until it is there
var precision := 0.0
# How dangerous a creature they strike as surely as any other (0.48).
var hand: float = Training.hand()
var swing_cost := COST
var shot_cost := COST     # and an arrow, which is the same whatever hangs at the hip
var recovery := REGEN
var health := MAX_HEALTH
var balance := MAX_BALANCE
var facing := Vector2.DOWN
var cooldown := 0.0
var flash := 0.0
var exhausted := false
# The sword is put away and the hand is empty. It comes out by itself for the first blow, so
# nobody is ever caught without it. Not saved.
var sheathed := false
# What is in both hands instead of it, by its id, but for a bow (tools.gd, archery.gd).
var tool := ""
var swing_direction := Vector2.DOWN
var capacity := MAX_BALANCE
var vitality := MAX_HEALTH
var miss := MISS_CHANCE
var dodge := 0.0
var bonus_hit := 0.0
var feeble := 0.0         # the part of the blows that land and do nothing, by birth
var quick := 0.0          # how much sooner than anyone they draw a bow (archery.gd)
var regen := 0.0
var spirit_max := 100.0
var spirit_rate: float = Training.SPIRIT.returns
var cold := false         # Spirit hardly comes back (moonlight.gd)
var kindled := 1.0        # how much more each blow does on borrowed warmth (loan.gd),
var planting := 0.0       # how much of a healer's mending goes on by itself where they touch
var grows := {}           # whoever does that here: healer's fight -> [Health a second, seconds]
var low := 1.0            # and how much of their Balance comes back while they pay for it
# Health a second they give somebody else, and the Spirit for each.
var ally_rate: float = Training.MENDING.first
var ally_cost: float = Training.MENDING.spends/Training.MENDING.first
var self_speed := 1.0
var self_rate: float = Training.MENDING.own         # their own Health a second, before self_speed
var self_cost: float = Training.MENDING.own_spends  # and the Spirit for each
var spirit := 100.0
var mending := 0.0
var quiet := 0.0
# How bright their ember burns, 0 to 1 (training.gd bright). A dim one mends that
# much slower, and gives as much less for the same Spirit.
var ember := 1.0
# Giving of oneself (care.gd): how long it still shows, as with mending, and
# how many heartbeats it has taken, which others are told so that they hear
# the same ones.
var giving := 0.0
var given_to := 0         # whom it was for, as long as it shows
var beats := 0
var for_me := false       # on a client: this one gives to whoever is at it
var drawn := 0.0          # Health given since the last beat
var blow := 0.0
# 0.40 raising: seconds lain since falling; Healers' hands on the fallen
# (instance id -> [lain when pressed, their reach]); help is the combined
# reach of the Healers near (server); fall is the band a client is shown.
var lain := 0.0
var dressed := false         # a bandage on, and their Health a moment ago (dressing.gd)
var dressed_at := 0.0
var sinks := true         # whether a fall grows deeper the longer they lie (not coach.gd)
var hands := {}
var help := 0.0
var fall := 0
# 0.40 skills (training.gd apply). Zero until trained.
var reach := 0.0          # extra metres a Healer's touch carries
var surge := 0.0          # extra healing speed on a badly hurt companion
var surge_below := 0.4
var surge_spirit := 0.0   # extra Spirit per Health while surging
var circle_radius := 0.0  # others this near the patient share the healing
var circle_share := 0.0
var challenge := 0.0      # metres nearer creatures count you when choosing
var taunt := 0.0          # creatures this near you turn to you
var fury := 0.0           # extra chance of a double blow when badly hurt
var fury_below := 0.35
var lore := {}            # creature kind -> [evasion, extra double-blow chance]
var raise_depth := 14.0   # the deepest fall this Healer can raise alone

# A moment passes: what fades, fades, and what comes back, comes back. chilled:
# how fast Spirit returns to somebody whom the Moon has made cold (care.gd).
func rest(dt: float,chilled: float):
	mending = maxf(0,mending-dt)
	giving = maxf(0,giving-dt)
	quiet = maxf(0,quiet-dt)
	if health>0 and regen>0:
		health = minf(vitality,health+regen*dt)
	if health>0 and quiet<=0:
		spirit = minf(spirit_max,spirit+(minf(spirit_rate,chilled) if cold else spirit_rate)*dt)

# And the breath and the arm (encounter.gd prepare).
func steady(dt: float):
	flash = maxf(0,flash-dt)
	cooldown = maxf(0,cooldown-dt)
	drawing = maxf(0,drawing-dt)
	due = maxf(0,due-dt)
	balance = minf(capacity,balance+recovery*low*dt)

# Long enough to bridge consecutive snapshots and fade on release.
func glow():
	mending = .24
